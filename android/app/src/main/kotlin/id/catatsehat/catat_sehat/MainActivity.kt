package id.catatsehat.catat_sehat

import android.app.DownloadManager
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.media.AudioManager
import android.media.RingtoneManager
import android.media.ToneGenerator
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.os.ParcelFileDescriptor
import android.os.PowerManager
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.TimeZone

class MainActivity : FlutterFragmentActivity() {
    private val channelName = "id.catatsehat/updater"
    private val systemChannelName = "id.catatsehat/system"
    private val healthConnectChannelName = "id.catatsehat/health_connect"
    private val widgetChannelName = "id.catatsehat/widget"

    private lateinit var healthConnectBridge: HealthConnectBridge

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        healthConnectBridge = HealthConnectBridge(this)
        healthConnectBridge.registerLauncher()
    }

    override fun onDestroy() {
        if (::healthConnectBridge.isInitialized) {
            healthConnectBridge.dispose()
        }
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getSupportedAbis" -> result.success(Build.SUPPORTED_ABIS.toList())
                    "startDownload" -> handleStartDownload(call.arguments, result)
                    "getDownloadStatus" -> handleGetDownloadStatus(call.arguments, result)
                    "cancelDownload" -> handleCancelDownload(call.arguments, result)
                    "installApk" -> handleInstallApk(call.arguments, result)
                    "cleanupOldApks" -> handleCleanupOldApks(call.arguments, result)
                    "getDisplayRefreshRate" -> result.success(handleGetDisplayRefreshRate())
                    "getSupportedModes" -> result.success(handleGetSupportedModes())
                    "setRefreshRate" -> handleSetRefreshRate(call.arguments, result)
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, systemChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getTimeZoneName" -> result.success(TimeZone.getDefault().id)
                    "getDisplayRefreshRate" -> result.success(handleGetDisplayRefreshRate())
                    "getSupportedModes" -> result.success(handleGetSupportedModes())
                    "setRefreshRate" -> handleSetRefreshRate(call.arguments, result)
                    "isIgnoringBatteryOptimizations" -> {
                        val ignoring = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                            pm.isIgnoringBatteryOptimizations(packageName)
                        } else {
                            true
                        }
                        result.success(ignoring)
                    }
                    "requestIgnoreBatteryOptimizations" -> {
                        handleRequestIgnoreBatteryOptimizations(result)
                    }
                    "renderPdfPages" -> handleRenderPdfPages(call.arguments, result)
                    "playTimerDoneSound" -> {
                        handlePlayTimerDoneSound()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, healthConnectChannelName)
            .setMethodCallHandler { call, result ->
                healthConnectBridge.onMethodCall(call, result)
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, widgetChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "updateWidgetSnapshot" -> {
                        val args = call.arguments as? Map<*, *>
                        if (args != null) {
                            CatatSehatWidgetProvider.saveSnapshotAndRefresh(this, args)
                        }
                        result.success(true)
                    }
                    "updateWidgetTheme" -> {
                        val args = call.arguments as? Map<*, *>
                        val mode = (args?.get("themeMode") as? String) ?: "system"
                        CatatSehatWidgetProvider.updateThemeModeAndRefresh(this, mode)
                        result.success(true)
                    }
                    "consumePendingMedToggles" -> {
                        result.success(CatatSehatWidgetProvider.consumePendingToggles(this))
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun handlePlayTimerDoneSound() {
        try {
            val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
            if (uri != null) {
                val ringtone = RingtoneManager.getRingtone(applicationContext, uri)
                if (ringtone != null) {
                    ringtone.play()
                    return
                }
            }
        } catch (_: Exception) {}
        try {
            val tg = ToneGenerator(AudioManager.STREAM_NOTIFICATION, 90)
            tg.startTone(ToneGenerator.TONE_PROP_BEEP2, 500)
        } catch (_: Exception) {}
    }

    private fun handleRequestIgnoreBatteryOptimizations(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            result.success(true)
            return
        }
        try {
            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
            if (!pm.isIgnoringBatteryOptimizations(packageName)) {
                val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                    data = Uri.parse("package:$packageName")
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(intent)
            } else {
                val intent = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(intent)
            }
            result.success(true)
        } catch (_: Exception) {
            try {
                val fallback = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(fallback)
                result.success(true)
            } catch (e: Exception) {
                result.error("BATTERY_SETTINGS_ERROR", e.message, null)
            }
        }
    }

    private fun handleStartDownload(arguments: Any?, result: MethodChannel.Result) {
        val args = arguments as? Map<*, *>
        val url = args?.get("url") as? String
        val fileName = args?.get("fileName") as? String
        val title = (args?.get("title") as? String) ?: "Memperbarui Catat Sehat"
        val description = (args?.get("description") as? String) ?: "Mengunduh pembaruan aplikasi..."

        if (url.isNullOrBlank() || fileName.isNullOrBlank()) {
            result.error("INVALID_ARGS", "URL atau nama file APK kosong.", null)
            return
        }

        try {
            val dir = getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS)
            if (dir == null) {
                result.error("STORAGE_UNAVAILABLE", "Direktori unduhan tidak tersedia.", null)
                return
            }
            if (!dir.exists()) {
                dir.mkdirs()
            }
            val targetFile = File(dir, fileName)
            if (targetFile.exists()) {
                targetFile.delete()
            }

            val dm = getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
            val request = DownloadManager.Request(Uri.parse(url)).apply {
                setTitle(title)
                setDescription(description)
                setMimeType("application/vnd.android.package-archive")
                setNotificationVisibility(
                    DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED
                )
                setDestinationInExternalFilesDir(
                    this@MainActivity,
                    Environment.DIRECTORY_DOWNLOADS,
                    fileName
                )
                setAllowedOverMetered(true)
                setAllowedOverRoaming(true)
            }

            val downloadId = dm.enqueue(request)
            result.success(
                mapOf(
                    "downloadId" to downloadId,
                    "filePath" to targetFile.absolutePath
                )
            )
        } catch (e: Exception) {
            result.error("DOWNLOAD_START_ERROR", e.message ?: "Gagal memulai unduhan.", null)
        }
    }

    private fun handleGetDownloadStatus(arguments: Any?, result: MethodChannel.Result) {
        val args = arguments as? Map<*, *>
        val rawId = args?.get("downloadId")
        val downloadId = when (rawId) {
            is Number -> rawId.toLong()
            else -> -1L
        }
        if (downloadId <= 0L) {
            result.error("INVALID_ID", "ID unduhan tidak valid.", null)
            return
        }

        try {
            val dm = getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
            val query = DownloadManager.Query().setFilterById(downloadId)
            val cursor = dm.query(query)
            cursor.use { c ->
                if (c == null || !c.moveToFirst()) {
                    result.success(
                        mapOf(
                            "status" to "unknown",
                            "downloadedBytes" to 0L,
                            "totalBytes" to 0L,
                            "reason" to 0
                        )
                    )
                    return
                }
                val statusInt = c.getInt(c.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS))
                val downloaded = c.getLong(
                    c.getColumnIndexOrThrow(DownloadManager.COLUMN_BYTES_DOWNLOADED_SO_FAR)
                )
                val total = c.getLong(
                    c.getColumnIndexOrThrow(DownloadManager.COLUMN_TOTAL_SIZE_BYTES)
                )
                val reason = c.getInt(c.getColumnIndexOrThrow(DownloadManager.COLUMN_REASON))
                val statusStr = when (statusInt) {
                    DownloadManager.STATUS_PENDING -> "pending"
                    DownloadManager.STATUS_RUNNING -> "running"
                    DownloadManager.STATUS_PAUSED -> "paused"
                    DownloadManager.STATUS_SUCCESSFUL -> "successful"
                    DownloadManager.STATUS_FAILED -> "failed"
                    else -> "unknown"
                }
                result.success(
                    mapOf(
                        "status" to statusStr,
                        "downloadedBytes" to downloaded,
                        "totalBytes" to total,
                        "reason" to reason
                    )
                )
            }
        } catch (e: Exception) {
            result.error("DOWNLOAD_STATUS_ERROR", e.message, null)
        }
    }

    private fun handleCancelDownload(arguments: Any?, result: MethodChannel.Result) {
        val args = arguments as? Map<*, *>
        val rawId = args?.get("downloadId")
        val downloadId = when (rawId) {
            is Number -> rawId.toLong()
            else -> -1L
        }
        if (downloadId <= 0L) {
            result.success(false)
            return
        }
        try {
            val dm = getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
            dm.remove(downloadId)
            result.success(true)
        } catch (e: Exception) {
            result.error("CANCEL_ERROR", e.message, null)
        }
    }

    private fun handleGetDisplayRefreshRate(): Float {
        val display = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            display
        } else {
            @Suppress("DEPRECATION")
            windowManager.defaultDisplay
        }
        return display?.refreshRate ?: 60f
    }

    private fun handleGetSupportedModes(): List<Map<String, Any?>> {
        val display = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            display
        } else {
            @Suppress("DEPRECATION")
            windowManager.defaultDisplay
        } ?: return emptyList()
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return emptyList()
        return display.supportedModes.map { mode ->
            mapOf(
                "modeId" to mode.modeId,
                "width" to mode.physicalWidth,
                "height" to mode.physicalHeight,
                "refreshRate" to mode.refreshRate
            )
        }
    }

    private fun handleSetRefreshRate(arguments: Any?, result: MethodChannel.Result) {
        val args = arguments as? Map<*, *>
        val rate = (args?.get("rate") as? Number)?.toFloat() ?: 60f
        val modeId = (args?.get("modeId") as? Number)?.toInt() ?: -1

        val display = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            display
        } else {
            @Suppress("DEPRECATION")
            windowManager.defaultDisplay
        }

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && display != null) {
                // Use preferredDisplayModeId: ColorOS / Realme UI honor this
                // where preferredRefreshRate alone is ignored.
                if (modeId >= 0) {
                    val params = window.attributes
                    params.preferredDisplayModeId = modeId
                    window.attributes = params
                    result.success(true)
                    return
                }

                // Find a mode matching the requested refresh rate (closest).
                val modes = display.supportedModes
                val best = modes.minByOrNull { m -> Math.abs(m.refreshRate - rate) }
                if (best != null) {
                    val params = window.attributes
                    params.preferredDisplayModeId = best.modeId
                    params.preferredRefreshRate = best.refreshRate
                    window.attributes = params
                    result.success(true)
                } else {
                    val params = window.attributes
                    params.preferredRefreshRate = rate
                    window.attributes = params
                    result.success(true)
                }
            } else {
                result.success(false)
            }
        } catch (e: Exception) {
            result.error("REFRESH_RATE_ERROR", e.message, null)
        }
    }

    private fun handleInstallApk(arguments: Any?, result: MethodChannel.Result) {
        val args = arguments as? Map<*, *>
        val path = args?.get("path") as? String
        if (path.isNullOrEmpty()) {
            result.error("INVALID_PATH", "Path APK kosong.", null)
            return
        }
        try {
            val file = File(path)
            if (!file.exists()) {
                result.error("NOT_FOUND", "File APK tidak ditemukan.", null)
                return
            }
            val uri = FileProvider.getUriForFile(
                this,
                "${applicationContext.packageName}.fileprovider",
                file
            )
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            startActivity(intent)
            result.success(true)
        } catch (e: Exception) {
            result.error("INSTALL_ERROR", e.message, null)
        }
    }

    private fun handleCleanupOldApks(arguments: Any?, result: MethodChannel.Result) {
        val args = arguments as? Map<*, *>
        val keepLower = (args?.get("keepFileName") as? String)?.lowercase()
        var deleted = 0
        try {
            val dir = getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS)
            dir?.listFiles()?.forEach { file ->
                val lower = file.name.lowercase()
                if (file.isFile && lower.endsWith(".apk") && (keepLower == null || lower != keepLower)) {
                    if (file.delete()) deleted++
                }
            }
            result.success(deleted)
        } catch (_: Exception) {
            result.success(deleted)
        }
    }

    private fun handleRenderPdfPages(arguments: Any?, result: MethodChannel.Result) {
        val args = arguments as? Map<*, *>
        val path = args?.get("path") as? String
        val scale = ((args?.get("scale") as? Number)?.toDouble() ?: 2.0).coerceIn(1.0, 3.0)
        if (path.isNullOrBlank()) {
            result.error("INVALID_ARGS", "Path PDF kosong.", null)
            return
        }
        val file = File(path)
        if (!file.exists()) {
            result.error("NOT_FOUND", "File PDF tidak ditemukan.", null)
            return
        }
        var pfd: ParcelFileDescriptor? = null
        var renderer: PdfRenderer? = null
        try {
            pfd = ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY)
            renderer = PdfRenderer(pfd)
            val pages = ArrayList<ByteArray>(renderer.pageCount)
            for (i in 0 until renderer.pageCount) {
                val page = renderer.openPage(i)
                try {
                    val width = (page.width * scale).toInt().coerceAtLeast(1)
                    val height = (page.height * scale).toInt().coerceAtLeast(1)
                    val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                    val canvas = Canvas(bitmap)
                    canvas.drawColor(Color.WHITE)
                    page.render(bitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                    val out = ByteArrayOutputStream()
                    bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
                    bitmap.recycle()
                    pages.add(out.toByteArray())
                } finally {
                    page.close()
                }
            }
            result.success(pages)
        } catch (e: Exception) {
            result.error("PDF_RENDER_ERROR", e.message ?: "Gagal merender PDF.", null)
        } finally {
            try { renderer?.close() } catch (_: Exception) {}
            try { pfd?.close() } catch (_: Exception) {}
        }
    }
}
