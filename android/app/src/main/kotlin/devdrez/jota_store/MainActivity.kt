package devdrez.jota_store

import android.os.Build
import android.view.WindowInsets
import android.view.WindowInsetsController
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var liveImmersive = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "devdrez.jota_store/live_system_bars"
        ).setMethodCallHandler { call, result ->
            if (call.method == "setImmersive") {
                liveImmersive = call.arguments == true
                applyLiveSystemBars()
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus && liveImmersive) applyLiveSystemBars()
    }

    // Android 16 exige edge-to-edge, pero permite ocultar las barras de la ventana.
    private fun applyLiveSystemBars() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return
        val insets = window.insetsController ?: return
        if (liveImmersive) {
            insets.systemBarsBehavior =
                WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
            insets.hide(WindowInsets.Type.systemBars())
        } else {
            insets.systemBarsBehavior = WindowInsetsController.BEHAVIOR_DEFAULT
            insets.show(WindowInsets.Type.systemBars())
        }
    }
}
