package id.catatsehat.catat_sehat

import android.content.Context
import android.net.Uri
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

class OcrBridge(private val context: Context) {
    private val recognizer by lazy {
        TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
    }

    fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "recognizeTextFromImage" -> handleRecognize(call.arguments, result)
            else -> result.notImplemented()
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
            val image = InputImage.fromFilePath(context, Uri.fromFile(file))
            recognizer.process(image)
                .addOnSuccessListener { visionText ->
                    val lines = mutableListOf<String>()
                    for (block in visionText.textBlocks) {
                        for (line in block.lines) {
                            lines.add(line.text)
                        }
                    }
                    result.success(
                        mapOf(
                            "fullText" to visionText.text,
                            "lines" to lines
                        )
                    )
                }
                .addOnFailureListener { e ->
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
