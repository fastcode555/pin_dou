package com.pindou.pin_dou

import android.content.Context
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.tensorflow.lite.Interpreter
import org.tensorflow.lite.TensorFlowLite
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.Executors
import kotlin.math.min
import kotlin.math.roundToInt

/** U²-Net-P input and output handling, as its model card and rembg describe. */
object U2Net {
    const val SIZE = 320
    private val MEAN = floatArrayOf(0.485f, 0.456f, 0.406f)
    private val STD = floatArrayOf(0.229f, 0.224f, 0.225f)

    /**
     * [rgba] ([width]×[height], straight alpha) as the model's input: composited on white,
     * resized bilinearly to 320×320, divided by its brightest value, normalised per channel.
     */
    fun preprocess(rgba: ByteArray, width: Int, height: Int): FloatArray {
        val out = FloatArray(SIZE * SIZE * 3)
        val sx = width.toFloat() / SIZE
        val sy = height.toFloat() / SIZE

        fun at(x: Int, y: Int, c: Int): Float {
            val i = (y * width + x) * 4
            val a = (rgba[i + 3].toInt() and 0xFF) / 255f
            return (rgba[i + c].toInt() and 0xFF) * a + 255f * (1 - a)
        }

        var brightest = 0f
        for (oy in 0 until SIZE) {
            val fy = ((oy + 0.5f) * sy - 0.5f).coerceIn(0f, (height - 1).toFloat())
            val y0 = fy.toInt()
            val y1 = min(y0 + 1, height - 1)
            val ty = fy - y0
            for (ox in 0 until SIZE) {
                val fx = ((ox + 0.5f) * sx - 0.5f).coerceIn(0f, (width - 1).toFloat())
                val x0 = fx.toInt()
                val x1 = min(x0 + 1, width - 1)
                val tx = fx - x0
                for (c in 0 until 3) {
                    val top = at(x0, y0, c) * (1 - tx) + at(x1, y0, c) * tx
                    val bottom = at(x0, y1, c) * (1 - tx) + at(x1, y1, c) * tx
                    val v = top * (1 - ty) + bottom * ty
                    out[(oy * SIZE + ox) * 3 + c] = v
                    if (v > brightest) brightest = v
                }
            }
        }
        val scale = if (brightest > 0f) 1f / brightest else 1f
        for (i in out.indices) {
            val c = i % 3
            out[i] = (out[i] * scale - MEAN[c]) / STD[c]
        }
        return out
    }

    /** The output scaled to 0..255 between its lowest and highest value; all 0 when it is flat. */
    fun toMask(output: FloatArray): ByteArray {
        var lo = Float.MAX_VALUE
        var hi = -Float.MAX_VALUE
        for (v in output) {
            if (v < lo) lo = v
            if (v > hi) hi = v
        }
        val mask = ByteArray(output.size)
        if (hi - lo < 1e-6f) return mask
        for (i in output.indices) mask[i] = ((output[i] - lo) / (hi - lo) * 255f).roundToInt().toByte()
        return mask
    }
}

/** A loaded U²-Net-P: one 320×320 input in, the fused mask's raw output back. */
interface MaskModel : AutoCloseable {
    fun run(input: FloatArray): FloatArray
}

/**
 * One mask per request, from a model [load]ed for it and closed straight after: loaded, U²-Net-P holds
 * about 300 MB of native memory, which a page left open (or never asked for a mask) should not keep.
 */
class Segmentation(private val load: () -> MaskModel) {
    fun mask(rgba: ByteArray, width: Int, height: Int): ByteArray {
        val input = U2Net.preprocess(rgba, width, height)
        val model = load()
        try {
            return U2Net.toMask(model.run(input))
        } finally {
            model.close()
        }
    }
}

/**
 * Platform side of the `pindou/segmenter` channel on Android: U²-Net-P (bundled in assets)
 * on LiteRT, run on one worker thread. Replies come back on the main thread.
 */
class SubjectSegmenter(private val context: Context) : MethodChannel.MethodCallHandler {
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private val segmentation = Segmentation { LiteRtModel.load(context) }

    fun register(messenger: BinaryMessenger) = MethodChannel(messenger, CHANNEL).setMethodCallHandler(this)

    /** Stops the worker once the engine goes away; a request already running closes its own model. */
    fun close() = worker.shutdown()

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (worker.isShutdown) {
            result.error("unavailable", "the segmenter was closed", null)
            return
        }
        when (call.method) {
            // Cheap on purpose (no interpreter): every visit to the background page asks.
            "available" -> worker.execute {
                val ok = runCatching {
                    TensorFlowLite.init()
                    context.assets.open(MODEL).close()
                }.isSuccess
                main.post { result.success(ok) }
            }
            "mask" -> {
                val width = call.argument<Int>("width")
                val height = call.argument<Int>("height")
                val rgba = call.argument<ByteArray>("rgba")
                if (width == null || height == null || rgba == null || rgba.size != width * height * 4) {
                    result.error("bad_args", "width, height and rgba do not match", null)
                    return
                }
                worker.execute {
                    try {
                        val mask = segmentation.mask(rgba, width, height)
                        main.post { result.success(mapOf("width" to U2Net.SIZE, "height" to U2Net.SIZE, "mask" to mask)) }
                    } catch (e: Throwable) {
                        main.post { result.error("segment_failed", e.message, null) }
                    }
                }
            }
            else -> result.notImplemented()
        }
    }

    companion object {
        const val CHANNEL = "pindou/segmenter"
        const val MODEL = "u2netp.tflite"
    }
}

/** U²-Net-P on a LiteRT interpreter. */
private class LiteRtModel(private val interpreter: Interpreter) : MaskModel {
    override fun run(input: FloatArray): FloatArray {
        val inputBuffer = ByteBuffer.allocateDirect(input.size * 4).order(ByteOrder.nativeOrder())
        inputBuffer.asFloatBuffer().put(input)
        val output = ByteBuffer.allocateDirect(U2Net.SIZE * U2Net.SIZE * 4).order(ByteOrder.nativeOrder())
        val outputs = interpreter.getSignatureOutputs(SIGNATURE)
        val outputName = if (FUSED in outputs) FUSED else outputs.first()
        val inputName = interpreter.getSignatureInputs(SIGNATURE).first()
        interpreter.runSignature(mapOf(inputName to inputBuffer), mapOf(outputName to output), SIGNATURE)
        output.rewind()
        return FloatArray(U2Net.SIZE * U2Net.SIZE).also { output.asFloatBuffer().get(it) }
    }

    override fun close() = interpreter.close()

    companion object {
        private const val SIGNATURE = "serving_default"

        /** The fused mask among the model's seven outputs. */
        private const val FUSED = "1959"

        /** The model is read into a direct buffer, so it may be stored compressed. */
        fun load(context: Context): LiteRtModel {
            val bytes = context.assets.open(SubjectSegmenter.MODEL).use { it.readBytes() }
            val buffer = ByteBuffer.allocateDirect(bytes.size).order(ByteOrder.nativeOrder())
            buffer.put(bytes).rewind()
            return LiteRtModel(Interpreter(buffer, Interpreter.Options().setNumThreads(4)))
        }
    }
}
