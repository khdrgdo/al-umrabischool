package sd.alumrabi.parent_flutter

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val localPhotos by lazy { LocalPhotos(this) }
    private val deviceSettings by lazy { DeviceSettings(this) }

    override fun onCreate(savedInstanceState: Bundle?) {
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        super.onCreate(savedInstanceState)
    }

    @Deprecated("On Android this still receives the local picker result")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (!localPhotos.onResult(requestCode, resultCode, data)) super.onActivityResult(requestCode, resultCode, data)
    }

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        val messenger = engine.dartExecutor.binaryMessenger
        localPhotos.attach(MethodChannel(messenger, "sd.alumrabi.parent/photos"))
        deviceSettings.attach(MethodChannel(messenger, "sd.alumrabi.parent/device-settings"))
        MethodChannel(messenger, "sd.alumrabi.parent/contacts").setMethodCallHandler { call, result ->
            if (call.method != "open") { result.notImplemented(); return@setMethodCallHandler }
            val uri = call.argument<String>("url")?.let(Uri::parse)
            val allowed = when (uri?.host) {
                "wa.me" -> uri.encodedPath?.matches(Regex("/[1-9][0-9]{7,14}")) == true && uri.query == null
                "facebook.com", "www.facebook.com", "m.facebook.com" -> uri.pathSegments.isNotEmpty()
                else -> false
            }
            if (!allowed || uri?.scheme != "https" || uri.encodedUserInfo != null || uri.port != -1) {
                result.success(false); return@setMethodCallHandler
            }
            try {
                startActivity(Intent(Intent.ACTION_VIEW, uri).addCategory(Intent.CATEGORY_BROWSABLE))
                result.success(true)
            } catch (_: android.content.ActivityNotFoundException) { result.success(false) }
        }
    }
}
