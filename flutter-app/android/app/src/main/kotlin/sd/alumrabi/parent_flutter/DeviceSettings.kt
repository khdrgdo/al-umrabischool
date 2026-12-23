package sd.alumrabi.parent_flutter

import android.app.Activity
import android.content.Context
import android.content.SharedPreferences
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.os.Build
import android.os.CancellationSignal
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.nio.charset.StandardCharsets
import java.security.KeyStore
import java.security.MessageDigest
import java.security.SecureRandom
import java.util.concurrent.Executors
import javax.crypto.Cipher
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.KeyGenerator
import javax.crypto.Mac
import javax.crypto.SecretKey
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.PBEKeySpec

internal fun safeId(input: String?) = input != null && input.matches(Regex("[A-Za-z0-9_-]{1,120}"))

internal object DeviceKeys {
    @Synchronized
    fun key(alias: String, purpose: Int, algorithm: String, aes: Boolean = false): SecretKey {
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        val existing = store.getKey(alias, null)
        if (existing is SecretKey) return existing
        val params = KeyGenParameterSpec.Builder(alias, purpose)
        if (aes) params.setBlockModes(KeyProperties.BLOCK_MODE_GCM).setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
        params.setKeySize(256)
        return KeyGenerator.getInstance(algorithm, "AndroidKeyStore").apply { init(params.build()) }.generateKey()
    }
}

class DeviceSettings(private val activity: Activity) {
    private val io = Executors.newSingleThreadExecutor()
    private val prefs: SharedPreferences = activity.getSharedPreferences("portal_settings_v1", Context.MODE_PRIVATE)
    private val random = SecureRandom()
    private var promptCancel: CancellationSignal? = null
    private val pinPattern = Regex("[0-9]{4}")
    private fun b64(v: ByteArray) = Base64.encodeToString(v, Base64.NO_WRAP)
    private fun fromB64(v: String) = Base64.decode(v, Base64.NO_WRAP)
    private fun pinKey(scope: String) = "$scope/pin"
    private fun bioKey(scope: String) = "$scope/bio"
    private fun pinEnabled(scope: String) = prefs.contains(pinKey(scope))
    private fun bioAvailable(): Boolean {
        if (Build.VERSION.SDK_INT < 30) return false
        val manager = activity.getSystemService(BiometricManager::class.java) ?: return false
        return manager.canAuthenticate(BiometricManager.Authenticators.BIOMETRIC_STRONG) == BiometricManager.BIOMETRIC_SUCCESS
    }
    private fun state(scope: String) = mapOf(
        "ready" to true, "pin" to pinEnabled(scope),
        "biometric" to (pinEnabled(scope) && prefs.getBoolean(bioKey(scope), false)),
        "biometricAvailable" to bioAvailable(), "badge" to prefs.getBoolean("$scope/badge", true),
        "read" to (prefs.getStringSet("$scope/read", emptySet()) ?: emptySet()).toList()
    )

    // Only a scope and refresh token are stored. No password, child records or access token.
    private val sessionKey = "school_session_v1"
    private fun sessionCipher() = Cipher.getInstance("AES/GCM/NoPadding")
    private fun sessionSecret() = DeviceKeys.key(
        "alumrabi-session-v1", KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
        KeyProperties.KEY_ALGORITHM_AES, aes = true
    )
    private fun sessionWork(call: MethodCall): Any? = when (call.method) {
        "saveSession" -> {
            val scope = requireNotNull(call.argument<String>("scope"))
            val refresh = requireNotNull(call.argument<String>("refresh"))
            require(safeId(scope) && refresh.length in 1..8192 && !refresh.contains('\n'))
            val cipher = sessionCipher().apply { init(Cipher.ENCRYPT_MODE, sessionSecret()) }
            val raw = "$scope\n$refresh".toByteArray(Charsets.UTF_8)
            val sealed = try { cipher.doFinal(raw) } finally { raw.fill(0) }
            prefs.edit().putString(sessionKey, "${b64(cipher.iv)}:${b64(sealed)}").commit()
        }
        "loadSession" -> prefs.getString(sessionKey, null)?.let { entry ->
            val (iv, sealed) = entry.split(':', limit = 2)
            val cipher = sessionCipher().apply {
                init(Cipher.DECRYPT_MODE, sessionSecret(), GCMParameterSpec(128, fromB64(iv)))
            }
            val raw = cipher.doFinal(fromB64(sealed))
            val (scope, refresh) = try { raw.toString(Charsets.UTF_8).split('\n', limit = 2) }
                finally { raw.fill(0) }
            require(safeId(scope) && refresh.length in 1..8192)
            mapOf("scope" to scope, "refresh" to refresh)
        }
        "clearSession" -> prefs.edit().remove(sessionKey).commit()
        else -> error("unknown session method")
    }

    private fun pinVerifier(scope: String, pin: String, salt: ByteArray): ByteArray {
        val secret = pin.toCharArray()
        val spec = PBEKeySpec(secret, salt, 210_000, 256)
        val derived = try { SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).encoded }
            finally { spec.clearPassword(); secret.fill('\u0000') }
        return try {
            Mac.getInstance("HmacSHA256").apply {
                init(DeviceKeys.key("alumrabi-pin-v1", KeyProperties.PURPOSE_SIGN, KeyProperties.KEY_ALGORITHM_HMAC_SHA256))
                update(scope.toByteArray(StandardCharsets.UTF_8))
                update(0.toByte())
            }.doFinal(derived)
        } finally { derived.fill(0) }
    }

    private fun checkPin(scope: String, pin: String?): String {
        val raw = prefs.getString(pinKey(scope), null) ?: return "missing"
        if (pin == null || !pinPattern.matches(pin)) return "wrong"
        val until = prefs.getLong("$scope/retry", 0)
        val now = System.currentTimeMillis()
        if (until > now) return "paused"
        val stored = raw.split(':', limit = 2)
        if (stored.size != 2) return "error"
        val ok = MessageDigest.isEqual(fromB64(stored[1]), pinVerifier(scope, pin, fromB64(stored[0])))
        if (ok) {
            check(prefs.edit().remove("$scope/fail").remove("$scope/retry").commit())
            return "ok"
        }
        val count = prefs.getInt("$scope/fail", 0) + 1
        val edit = prefs.edit()
        if (count >= 5) edit.putLong("$scope/retry", now + 60_000).putInt("$scope/fail", 0)
        else edit.putInt("$scope/fail", count)
        check(edit.commit())
        return if (count >= 5) "paused" else "wrong"
    }

    private fun doWork(call: MethodCall, scope: String): Any? = when (call.method) {
        "profile" -> state(scope)
        "verifyPin" -> checkPin(scope, call.argument("pin"))
        "setPin" -> {
            val newPin = call.argument<String>("pin")
            val oldCheck = if (pinEnabled(scope)) checkPin(scope, call.argument("current")) else "ok"
            if (oldCheck != "ok") oldCheck
            else if (newPin == null || !pinPattern.matches(newPin)) "invalid"
            else {
                val salt = ByteArray(16).also(random::nextBytes)
                check(prefs.edit().putString(pinKey(scope), "${b64(salt)}:${b64(pinVerifier(scope, newPin, salt))}")
                    .remove(bioKey(scope)).remove("$scope/fail").remove("$scope/retry").commit())
                "ok"
            }
        }
        "removePin" -> {
            val checked = checkPin(scope, call.argument("pin"))
            if (checked == "ok") check(prefs.edit().remove(pinKey(scope)).remove(bioKey(scope)).commit())
            checked
        }
        "setBiometric" -> {
            val enabled = call.argument<Boolean>("enabled") == true
            if (enabled && !bioAvailable()) "unsupported"
            else {
                val checked = checkPin(scope, call.argument("pin"))
                if (checked == "ok") check(prefs.edit().putBoolean(bioKey(scope), enabled).commit())
                checked
            }
        }
        "setBadge" -> prefs.edit().putBoolean("$scope/badge", call.argument<Boolean>("enabled") != false).commit()
        "addReads" -> {
            val requested = call.argument<List<String>>("ids").orEmpty().filter { safeId(it) }.take(150)
            val combined = (prefs.getStringSet("$scope/read", emptySet()).orEmpty() + requested).takeLastList(500)
            prefs.edit().putStringSet("$scope/read", combined).commit()
        }
        else -> null
    }

    fun attach(channel: MethodChannel) {
        channel.setMethodCallHandler { call, result ->
            if (call.method in setOf("loadSession", "saveSession", "clearSession")) {
                io.execute {
                    try {
                        val value = sessionWork(call)
                        activity.runOnUiThread { result.success(value) }
                    } catch (_: Exception) {
                        activity.runOnUiThread { result.error("session_storage", "Secure session storage unavailable", null) }
                    }
                }
                return@setMethodCallHandler
            }
            if (call.method == "getTheme") {
                result.success(prefs.getString("theme", null)); return@setMethodCallHandler
            }
            if (call.method == "setTheme") {
                val mode = call.argument<String>("mode")
                if (mode !in listOf("light", "dark", "system")) result.success(false)
                else io.execute {
                    val ok = prefs.edit().putString("theme", mode).commit()
                    activity.runOnUiThread { result.success(ok) }
                }
                return@setMethodCallHandler
            }
            val scope = call.argument<String>("scope")
            if (!safeId(scope)) { result.error("scope", "Invalid local account", null); return@setMethodCallHandler }
            if (call.method == "verifyBiometric") { biometric(scope!!, result); return@setMethodCallHandler }
            if (call.method == "cancelBiometric") { promptCancel?.cancel(); result.success(null); return@setMethodCallHandler }
            if (call.method !in setOf("profile", "verifyPin", "setPin", "removePin", "setBiometric", "setBadge", "addReads")) {
                result.notImplemented(); return@setMethodCallHandler
            }
            io.execute {
                try {
                    val value = doWork(call, scope!!)
                    activity.runOnUiThread { result.success(value) }
                } catch (_: Exception) {
                    activity.runOnUiThread { result.error("device", "Local setting unavailable", null) }
                }
            }
        }
    }

    private fun biometric(scope: String, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < 30 || !bioAvailable() || !pinEnabled(scope) || !prefs.getBoolean(bioKey(scope), false)) {
            result.success("unsupported"); return
        }
        if (promptCancel != null) { result.success("busy"); return }
        val cancel = CancellationSignal()
        promptCancel = cancel
        var finished = false
        fun finish(value: String) {
            if (finished) return
            finished = true
            if (promptCancel === cancel) promptCancel = null
            result.success(value)
        }
        try {
            val prompt = BiometricPrompt.Builder(activity)
                .setTitle("افتح العمرابي")
                .setSubtitle("استخدم البصمة أو طريقة القياس الحيوي المسجّلة على جهازك")
                .setAllowedAuthenticators(BiometricManager.Authenticators.BIOMETRIC_STRONG)
                .setNegativeButton("استخدم الرمز", activity.mainExecutor) { _, _ -> finish("cancelled") }
                .build()
            prompt.authenticate(cancel, activity.mainExecutor, object : BiometricPrompt.AuthenticationCallback() {
                override fun onAuthenticationSucceeded(value: BiometricPrompt.AuthenticationResult?) { finish("ok") }
                override fun onAuthenticationError(code: Int, message: CharSequence?) { finish("cancelled") }
            })
        } catch (_: Exception) { finish("unsupported") }
    }
}

private fun Set<String>.takeLastList(size: Int): Set<String> = toList().takeLast(size).toSet()
