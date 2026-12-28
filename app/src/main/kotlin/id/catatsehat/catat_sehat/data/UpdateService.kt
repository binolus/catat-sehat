package id.catatsehat.catat_sehat.data

import android.content.Context
import android.content.Intent
import androidx.core.content.FileProvider
import id.catatsehat.catat_sehat.BuildConfig
import id.catatsehat.catat_sehat.models.UpdateInfo
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.io.File
import java.net.HttpURLConnection
import java.net.URL

object UpdateService {
    private const val RELEASES_API = "https://api.github.com/repos/binolus/catat-sehat/releases/latest"

    fun compareVersions(current: String, latest: String): Int {
        fun parse(raw: String): List<Int> {
            val cleaned = raw.trim().removePrefix("v").substringBefore("+").substringBefore("-")
            return cleaned.split(".").map { it.toIntOrNull() ?: 0 }
        }
        val a = parse(current)
        val b = parse(latest)
        val n = maxOf(a.size, b.size)
        for (i in 0 until n) {
            val av = a.getOrElse(i) { 0 }
            val bv = b.getOrElse(i) { 0 }
            if (bv != av) return bv.compareTo(av)
        }
        return 0
    }

    suspend fun checkForUpdate(): UpdateInfo = withContext(Dispatchers.IO) {
        val current = BuildConfig.VERSION_NAME
        val conn = (URL(RELEASES_API).openConnection() as HttpURLConnection).apply {
            requestMethod = "GET"
            connectTimeout = 8000
            readTimeout = 8000
            setRequestProperty("Accept", "application/vnd.github+json")
            setRequestProperty("User-Agent", "CatatSehat/$current")
        }
        try {
            val body = conn.inputStream.bufferedReader().use { it.readText() }
            val json = JSONObject(body)
            val tag = json.optString("tag_name", current).removePrefix("v")
            val notes = json.optString("body", "")
            val htmlUrl = json.optString("html_url", "https://github.com/binolus/catat-sehat/releases/latest")
            var apkUrl: String? = null
            val assets = json.optJSONArray("assets")
            if (assets != null) {
                for (i in 0 until assets.length()) {
                    val a = assets.optJSONObject(i) ?: continue
                    val name = a.optString("name", "")
                    if (name.endsWith(".apk")) {
                        apkUrl = a.optString("browser_download_url")
                        if (name.contains("arm64") || !name.contains("universal")) break
                    }
                }
            }
            UpdateInfo(
                currentVersion = current,
                latestVersion = tag,
                hasUpdate = compareVersions(current, tag) > 0,
                releaseNotes = notes,
                downloadUrl = apkUrl,
                htmlUrl = htmlUrl
            )
        } finally {
            conn.disconnect()
        }
    }

    suspend fun downloadAndInstallApk(context: Context, url: String, version: String): Boolean =
        withContext(Dispatchers.IO) {
            val dir = File(context.cacheDir, "updates").apply { mkdirs() }
            val file = File(dir, "catat-sehat-v$version.apk")
            val conn = (URL(url).openConnection() as HttpURLConnection).apply {
                connectTimeout = 15000
                readTimeout = 30000
                instanceFollowRedirects = true
            }
            try {
                conn.inputStream.use { input ->
                    file.outputStream().use { output -> input.copyTo(output) }
                }
            } finally {
                conn.disconnect()
            }
            val uri = FileProvider.getUriForFile(context, "${context.packageName}.fileprovider", file)
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            context.startActivity(intent)
            true
        }
}
