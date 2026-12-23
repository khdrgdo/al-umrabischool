package sd.alumrabi.parent_flutter

import android.app.Activity
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import android.security.keystore.KeyProperties
import android.util.AtomicFile
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.security.MessageDigest
import java.util.concurrent.Executors
import javax.crypto.Cipher
import javax.crypto.spec.GCMParameterSpec

/** The picker strips metadata. Portrait copies stay in encrypted, non-backed-up app storage. */
class LocalPhotos(private val activity: Activity) {
    private val io = Executors.newSingleThreadExecutor()
    private data class Pick(val scope: String, val student: String, val result: MethodChannel.Result)
    private var pending: Pick? = null
    private val root get() = File(activity.noBackupFilesDir, "portraits-v1")
    private fun run(result: MethodChannel.Result, action: () -> Any?) {
        io.execute {
            try { val data = action(); activity.runOnUiThread { result.success(data) } }
            catch (_: Exception) { activity.runOnUiThread { result.error("photo_unavailable", "Local portrait unavailable", null) } }
        }
    }
    private fun aad(scope: String, id: String) = "alumrabi:portrait:v1:$scope:$id".toByteArray(Charsets.UTF_8)
    private fun path(scope: String, id: String): AtomicFile {
        val name = MessageDigest.getInstance("SHA-256").digest(aad(scope, id)).joinToString("") { "%02x".format(it.toInt() and 255) }
        return AtomicFile(File(root, "$name.bin"))
    }
    private fun key() = DeviceKeys.key("alumrabi-portraits-v1", KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT, KeyProperties.KEY_ALGORITHM_AES, aes = true)
    private fun saved(scope: String, student: String, bytes: ByteArray) {
        if (!root.isDirectory) check(root.mkdirs())
        val cipher = Cipher.getInstance("AES/GCM/NoPadding").apply { init(Cipher.ENCRYPT_MODE, key()); updateAAD(aad(scope, student)) }
        val iv = cipher.iv
        check(iv.size == 12)
        val sealed = cipher.doFinal(bytes)
        val file = path(scope, student)
        val out = file.startWrite()
        try { out.write(iv); out.write(sealed); file.finishWrite(out) }
        catch (e: Exception) { file.failWrite(out); throw e }
    }
    private fun read(scope: String, id: String): ByteArray? {
        val f = path(scope, id)
        if (!f.baseFile.exists() && !File("${f.baseFile.path}.bak").exists()) return null
        require(f.baseFile.length() <= 4_000_000)
        val wire = f.readFully()
        require(wire.size in 29..4_000_000)
        return Cipher.getInstance("AES/GCM/NoPadding").run {
            init(Cipher.DECRYPT_MODE, key(), GCMParameterSpec(128, wire, 0, 12)); updateAAD(aad(scope, id))
            doFinal(wire, 12, wire.size - 12)
        }
    }
    fun attach(channel: MethodChannel) {
        channel.setMethodCallHandler { call, result ->
            val scope = call.argument<String>("scope")
            if (!safeId(scope)) { result.error("scope", "Invalid local account", null); return@setMethodCallHandler }
            val student = call.argument<String>("student")
            when (call.method) {
                "read" -> {
                    val ids = call.argument<List<String>>("students").orEmpty().filter { safeId(it) }.distinct().take(25)
                    run(result) { ids.mapNotNull { id -> try { read(scope!!, id)?.let { id to it } } catch (_: Exception) { null } }.toMap() }
                }
                "remove" -> {
                    if (!safeId(student)) result.error("scope", "Invalid local pupil", null)
                    else run(result) { val file = path(scope!!, student!!); file.delete(); !file.baseFile.exists() }
                }
                "choose" -> {
                    if (!safeId(student)) result.error("scope", "Invalid local pupil", null)
                    else if (pending != null) result.error("busy", "An image picker is already open", null)
                    else try {
                        pending = Pick(scope!!, student!!, result)
                        @Suppress("DEPRECATION")
                        activity.startActivityForResult(Intent(Intent.ACTION_GET_CONTENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "image/*"
                            putExtra(Intent.EXTRA_LOCAL_ONLY, true)
                        }, REQUEST)
                    } catch (_: Exception) { pending = null; result.error("missing_picker", "No image picker is available", null) }
                }
                else -> result.notImplemented()
            }
        }
    }
    fun onResult(code: Int, resultCode: Int, data: Intent?): Boolean {
        if (code != REQUEST) return false
        val job = pending ?: return true
        pending = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) job.result.success(null)
        else run(job.result) { decode(uri).also { saved(job.scope, job.student, it) } }
        return true
    }
    private fun decode(uri: Uri): ByteArray {
        require(uri.scheme == "content")
        val open = { activity.contentResolver.openInputStream(uri) ?: throw java.io.IOException("Missing local photo") }
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        open().use { BitmapFactory.decodeStream(it, null, bounds) }
        require(bounds.outWidth in 1..16384 && bounds.outHeight in 1..16384 && bounds.outMimeType?.startsWith("image/") == true)
        var sampling = 1
        while (maxOf(bounds.outWidth, bounds.outHeight) / sampling > 768) sampling *= 2
        val bitmap = open().use { BitmapFactory.decodeStream(it, null, BitmapFactory.Options().apply { inSampleSize = sampling; inPreferredConfig = Bitmap.Config.ARGB_8888 }) }
            ?: throw java.io.IOException("Unusable local photo")
        try {
            return ByteArrayOutputStream().use { stream ->
                check(bitmap.compress(Bitmap.CompressFormat.JPEG, 84, stream))
                stream.toByteArray()
            }
        } finally { bitmap.recycle() }
    }
    companion object { private const val REQUEST = 2461 }
}
