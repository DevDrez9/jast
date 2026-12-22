package devdrez.jota_store

import android.content.ContentResolver
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.View
import android.view.ViewGroup
import android.view.WindowInsets
import android.view.WindowInsetsController
import android.view.inputmethod.InputMethodManager
import android.webkit.MimeTypeMap
import android.widget.Toast
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.android.FlutterView
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.util.UUID
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private companion object {
        const val SHARED_VIDEO_CONSUMED = "devdrez.jota_store.SHARED_VIDEO_CONSUMED"
        const val MAX_SHARED_VIDEO_BYTES = 300L * 1024 * 1024
        val videoCopies = Executors.newSingleThreadExecutor()
        val mainHandler = Handler(Looper.getMainLooper())

        // La copia puede acabar mientras se está recreando la actividad.
        var pendingVideo: File? = null
        var videoReceiver: MethodChannel? = null
        var clearedPreviousProcessCopies = false // Solo se usa en videoCopies.
    }

    private var liveImmersive = false
    private var sharedVideoChannel: MethodChannel? = null
    private var sharedVideoReady = false

    override fun onCreate(savedInstanceState: Bundle?) {
        if (savedInstanceState?.getBoolean(SHARED_VIDEO_CONSUMED) == true) {
            intent.putExtra(SHARED_VIDEO_CONSUMED, true)
        }
        clearSharedVideoDeepLink(intent)
        super.onCreate(savedInstanceState)
        receiveSharedVideo(intent)
    }

    override fun onNewIntent(intent: Intent) {
        clearSharedVideoDeepLink(intent)
        receiveSharedVideo(intent)
        super.onNewIntent(intent)
    }

    override fun onResume() {
        super.onResume()
        val channel = sharedVideoChannel ?: return
        if (!sharedVideoReady) return
        videoReceiver = channel
        pendingVideo?.let { video ->
            pendingVideo = null
            channel.invokeMethod("received", video.absolutePath)
        }
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putBoolean(SHARED_VIDEO_CONSUMED, intent.getBooleanExtra(SHARED_VIDEO_CONSUMED, false))
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        LiveCameraFilters.register(flutterEngine.dartExecutor.binaryMessenger)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "jast/shared_video")
        videoReceiver = null
        sharedVideoChannel = channel
        channel.setMethodCallHandler { call, result ->
            if (call.method == "takeInitial") {
                sharedVideoReady = true
                videoReceiver = channel
                val initial = pendingVideo
                pendingVideo = null
                result.success(initial?.absolutePath)
            } else {
                result.notImplemented()
            }
        }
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
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "devdrez.jota_store/ime"
        ).setMethodCallHandler { call, result ->
            if (call.method == "restartInput") {
                findFlutterView(window.decorView)?.let { view ->
                    getSystemService(InputMethodManager::class.java)?.restartInput(view)
                }
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        if (videoReceiver === sharedVideoChannel) videoReceiver = null
        sharedVideoChannel?.setMethodCallHandler(null)
        sharedVideoChannel = null
        sharedVideoReady = false
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun clearSharedVideoDeepLink(intent: Intent) {
        val type = intent.type ?: return
        if (intent.action == Intent.ACTION_SEND && type.startsWith("video/")) {
            // Flutter interpreta Intent.data como enlace. El archivo llega por EXTRA_STREAM.
            intent.setDataAndType(null, type)
        }
    }

    @Suppress("DEPRECATION")
    private fun receiveSharedVideo(intent: Intent) {
        val type = intent.type ?: return
        if (intent.action != Intent.ACTION_SEND || !type.startsWith("video/")) return
        if (intent.getBooleanExtra(SHARED_VIDEO_CONSUMED, false)) return
        intent.putExtra(SHARED_VIDEO_CONSUMED, true)

        val uri = try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
            } else {
                intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)
            }
        } catch (_: RuntimeException) {
            null
        }
        if (uri == null || uri.scheme != ContentResolver.SCHEME_CONTENT) return
        val app = applicationContext
        videoCopies.execute {
            val directory = File(app.cacheDir, "shared_video")
            if (!clearedPreviousProcessCopies) {
                directory.listFiles()?.forEach { it.delete() }
                clearedPreviousProcessCopies = true
            }
            directory.mkdirs()
            val extension = MimeTypeMap.getSingleton().getExtensionFromMimeType(type) ?: "mp4"
            val copy = File(directory, "${UUID.randomUUID()}.$extension")
            try {
                val input = app.contentResolver.openInputStream(uri) ?: throw IOException()
                input.use { source ->
                    copy.outputStream().use { destination ->
                        val buffer = ByteArray(DEFAULT_BUFFER_SIZE)
                        var total = 0L
                        while (true) {
                            val read = source.read(buffer)
                            if (read == -1) break
                            total += read
                            if (total > MAX_SHARED_VIDEO_BYTES) throw SharedVideoTooLarge()
                            destination.write(buffer, 0, read)
                        }
                    }
                }
            } catch (error: Exception) {
                copy.delete()
                mainHandler.post {
                    val message = if (error is SharedVideoTooLarge) "El video pesa demasiado."
                        else "No pudimos leer el video compartido."
                    Toast.makeText(app, message, Toast.LENGTH_SHORT).show()
                }
                return@execute
            }
            mainHandler.post {
                val receiver = videoReceiver
                if (receiver == null) {
                    pendingVideo?.delete()
                    pendingVideo = copy
                } else {
                    receiver.invokeMethod("received", copy.absolutePath)
                }
            }
        }
    }

    private class SharedVideoTooLarge : IOException()

    private fun findFlutterView(view: View): FlutterView? {
        if (view is FlutterView) return view
        if (view is ViewGroup) {
            for (index in 0 until view.childCount) {
                findFlutterView(view.getChildAt(index))?.let { return it }
            }
        }
        return null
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
