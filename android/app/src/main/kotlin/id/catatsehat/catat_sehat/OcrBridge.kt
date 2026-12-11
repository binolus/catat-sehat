package id.catatsehat.catat_sehat

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.ExifInterface
import com.google.mlkit.common.sdkinternal.MlKitContext
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

class OcrBridge(context: Context) {
    private val appContext: Context = context.applicationContext

    fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "recognizeTextFromImage" -> handleRecognize(call.arguments, result)
            else -> result.notImplemented()
        }
    }

    private fun decodeScaledBitmap(filePath: String, maxDim: Int = 1600): Bitmap? {
        val opts = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(filePath, opts)
        if (opts.outWidth <= 0 || opts.outHeight <= 0) {
            return BitmapFactory.decodeFile(filePath)
        }
        var sampleSize = 1
        while (opts.outWidth / sampleSize > maxDim || opts.outHeight / sampleSize > maxDim) {
            sampleSize *= 2
        }
        val decodeOpts = BitmapFactory.Options().apply {
            inSampleSize = sampleSize
            inPreferredConfig = Bitmap.Config.ARGB_8888
        }
        return BitmapFactory.decodeFile(filePath, decodeOpts)
    }

    private fun readExifRotationDegrees(filePath: String): Int {
        return try {
            val exif = ExifInterface(filePath)
            when (exif.getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)) {
                ExifInterface.ORIENTATION_ROTATE_90 -> 90
                ExifInterface.ORIENTATION_ROTATE_180 -> 180
                ExifInterface.ORIENTATION_ROTATE_270 -> 270
                else -> 0
            }
        } catch (_: Exception) {
            0
        }
    }

    private fun handleRecognize(arguments: Any?, result: MethodChannel.Result) {
        val args = arguments as? Map<*, *>
        val filePath = args?.get("filePath") as? String
        if (filePath.isNullOrBlank()) {
            result.error("INVALID_ARGS", "Path gambar kosong.", null)
            return
        }
        val file = File(filePath)
        if (!file.exists()) {
            result.error("FILE_NOT_FOUND", "File gambar tidak ditemukan.", null)
            return
        }

        try {
            try {
                MlKitContext.initializeIfNeeded(appContext)
            } catch (_: Exception) {}

            val bitmap = decodeScaledBitmap(file.absolutePath)
            if (bitmap == null) {
                result.error("DECODE_ERROR", "Format foto tidak dapat dibaca sebagai gambar.", null)
                return
            }
            val rotation = readExifRotationDegrees(file.absolutePath)
            val image = InputImage.fromBitmap(bitmap, rotation)
            val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)

            recognizer.process(image)
                .addOnSuccessListener { visionText ->
                    val lines = mutableListOf<String>()
                    for (block in visionText.textBlocks) {
                        for (line in block.lines) {
                            lines.add(line.text)
                        }
                    }
                    try {
                        bitmap.recycle()
                    } catch (_: Exception) {}
                    try {
                        recognizer.close()
                    } catch (_: Exception) {}
                    result.success(
                        mapOf(
                            "fullText" to visionText.text,
                            "lines" to lines
                        )
                    )
                }
                .addOnFailureListener { e ->
                    try {
                        bitmap.recycle()
                    } catch (_: Exception) {}
                    try {
                        recognizer.close()
                    } catch (_: Exception) {}
                    result.error(
                        "OCR_FAILED",
                        e.message ?: "Gagal membaca teks dari foto.",
                        null
                    )
                }
        } catch (e: Exception) {
            result.error("OCR_ERROR", e.message ?: "Kesalahan saat membuka gambar.", null)
        }
    }
}
