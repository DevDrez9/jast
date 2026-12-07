package devdrez.jota_store

import android.os.Handler
import android.os.Looper
import com.cloudwebrtc.webrtc.FlutterWebRTCPlugin
import com.cloudwebrtc.webrtc.video.LocalVideoTrack
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import org.webrtc.JavaI420Buffer
import org.webrtc.VideoFrame
import java.nio.ByteBuffer
import java.util.concurrent.ArrayBlockingQueue
import java.util.WeakHashMap
import kotlin.math.abs

internal object LiveCameraFilters {
    fun register(messenger: BinaryMessenger) {
        val processors = WeakHashMap<LocalVideoTrack, CameraFilterProcessor>()
        MethodChannel(messenger, "devdrez.jota_store/live_camera_filter")
            .setMethodCallHandler { call, result ->
                if (call.method != "setFilter") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val id = call.argument<String>("trackId")
                val name = call.argument<String>("filter")
                val filter = CameraFilter.values().firstOrNull { it.name == name }
                val track = id?.let {
                    FlutterWebRTCPlugin.sharedSingleton?.getLocalTrack(it) as? LocalVideoTrack
                }
                if (track == null || filter == null) {
                    result.success(false)
                    return@setMethodCallHandler
                }
                val processor = processors[track]
                if (processor != null) {
                    processor.filter = filter
                } else if (filter != CameraFilter.normal) {
                    processors[track] = CameraFilterProcessor(filter).also(track::addProcessor)
                }
                result.success(true)
            }
    }
}

private enum class CameraFilter(luma: Int = 0, u: Int = 0, v: Int = 0, desaturate: Boolean = false) {
    normal,
    beauty(luma = 7),
    bright(luma = 18),
    warm(luma = 2, u = -8, v = 9),
    cool(u = 10, v = -7),
    monochrome(desaturate = true);

    val yTable = makeTable(luma)
    val uTable = makeTable(u, desaturate)
    val vTable = makeTable(v, desaturate)

    private fun makeTable(offset: Int, desaturate: Boolean = false): ByteArray? {
        if (offset == 0 && !desaturate) return null
        return ByteArray(256) {
            if (desaturate) 128.toByte() else (it + offset).coerceIn(0, 255).toByte()
        }
    }
}

private class CameraFilterProcessor(@Volatile var filter: CameraFilter) :
    LocalVideoTrack.ExternalVideoFrameProcessing {
    private var pool: CameraBufferPool? = null
    private var releaseHandler: Handler? = null
    private var row = ByteArray(0)
    private var skinU = ByteArray(0)
    private var skinV = ByteArray(0)

    override fun onFrame(frame: VideoFrame): VideoFrame {
        val effect = filter
        if (effect == CameraFilter.normal) return frame
        val looper = Looper.myLooper() ?: return frame
        val handler = releaseHandler?.takeIf { it.looper === looper }
            ?: Handler(looper).also { releaseHandler = it }
        val width = frame.buffer.width
        val height = frame.buffer.height
        val buffers = pool?.takeIf { it.width == width && it.height == height }
            ?: CameraBufferPool(width, height).also { pool = it }
        val output = buffers.available.poll() ?: return frame
        var wrapped: JavaI420Buffer? = null
        var releaseQueued = false
        try {
            val source = frame.buffer.toI420() ?: return frame
            try {
                if (source.width != width || source.height != height) return frame
                filterPlanes(source, buffers, output, effect)
            } finally {
                source.release()
            }
            val buffer = JavaI420Buffer.wrap(
                width, height, output.y, width, output.u, buffers.chromaWidth,
                output.v, buffers.chromaWidth,
            ) { buffers.available.add(output) }
            wrapped = buffer
            val filtered = VideoFrame(buffer, frame.rotation, frame.timestampNs)
            // flutter_webrtc 1.3.0 forwards the frame synchronously and leaves
            // its initial reference to us. Release it after the sink returns.
            releaseQueued = handler.post { filtered.release() }
            return if (releaseQueued) filtered else frame
        } finally {
            if (!releaseQueued) {
                if (wrapped == null) buffers.available.add(output) else wrapped.release()
            }
        }
    }

    private fun filterPlanes(
        source: VideoFrame.I420Buffer,
        buffers: CameraBufferPool,
        output: CameraBufferPool.Planes,
        effect: CameraFilter,
    ) {
        val width = buffers.width
        val height = buffers.height
        val chromaWidth = buffers.chromaWidth
        val chromaHeight = buffers.chromaHeight
        if (row.size < width) row = ByteArray(width)
        if (skinU.size < chromaWidth) {
            skinU = ByteArray(chromaWidth)
            skinV = ByteArray(chromaWidth)
        }

        val y = output.y
        val u = output.u
        val v = output.v
        y.clear()
        u.clear()
        v.clear()

        val inputY = source.dataY
        val inputU = source.dataU
        val inputV = source.dataV
        val lumaTable = effect.yTable
        for (line in 0 until height) {
            inputY.position(line * source.strideY)
            inputY.get(row, 0, width)
            if (lumaTable != null && effect == CameraFilter.beauty) {
                if (line % 2 == 0) {
                    inputU.position(line / 2 * source.strideU)
                    inputV.position(line / 2 * source.strideV)
                    inputU.get(skinU, 0, chromaWidth)
                    inputV.get(skinV, 0, chromaWidth)
                }
                softenSkin(width, lumaTable)
            } else if (lumaTable != null) {
                mapRow(width, lumaTable)
            }
            y.put(row, 0, width)
        }
        writeChroma(inputU, source.strideU, u, chromaWidth, chromaHeight, effect.uTable)
        writeChroma(inputV, source.strideV, v, chromaWidth, chromaHeight, effect.vTable)

        y.rewind()
        u.rewind()
        v.rewind()
    }

    private fun mapRow(width: Int, table: ByteArray) {
        for (x in 0 until width) row[x] = table[row[x].toInt() and 255]
    }

    private fun softenSkin(width: Int, table: ByteArray) {
        var previous = row[0].toInt() and 255
        for (x in 0 until width) {
            val center = row[x].toInt() and 255
            val next = row[minOf(x + 1, width - 1)].toInt() and 255
            val u = skinU[x / 2].toInt() and 255
            val v = skinV[x / 2].toInt() and 255
            val skin = u in 78..126 && v in 133..181
            val similar = abs(center - previous) < 18 && abs(center - next) < 18
            row[x] = table[if (skin && similar) (previous + 6 * center + next) / 8 else center]
            previous = center
        }
    }

    private fun writeChroma(
        input: ByteBuffer,
        stride: Int,
        output: ByteBuffer,
        width: Int,
        height: Int,
        table: ByteArray?,
    ) {
        for (line in 0 until height) {
            input.position(line * stride)
            input.get(row, 0, width)
            if (table != null) mapRow(width, table)
            output.put(row, 0, width)
        }
    }
}

private class CameraBufferPool(val width: Int, val height: Int) {
    val chromaWidth = (width + 1) / 2
    val chromaHeight = (height + 1) / 2
    val available = ArrayBlockingQueue<Planes>(4).apply {
        repeat(4) { add(Planes(width * height, chromaWidth * chromaHeight)) }
    }

    class Planes(lumaSize: Int, chromaSize: Int) {
        private val storage = ByteBuffer.allocateDirect(lumaSize + 2 * chromaSize)
        val y = plane(0, lumaSize)
        val u = plane(lumaSize, chromaSize)
        val v = plane(lumaSize + chromaSize, chromaSize)

        private fun plane(offset: Int, size: Int): ByteBuffer {
            val view = storage.duplicate()
            view.position(offset)
            view.limit(offset + size)
            return view.slice()
        }
    }
}
