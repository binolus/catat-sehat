package id.catatsehat.catat_sehat.data

import android.content.Context
import android.content.Intent
import androidx.core.content.FileProvider
import id.catatsehat.catat_sehat.BuildConfig
import id.catatsehat.catat_sehat.models.UpdateInfo
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.net.HttpURLConnection
import java.net.URL

data class ReleaseItem(
    val version: String,
    val publishedAtIso: String,
    val htmlUrl: String,
    val downloadUrl: String?,
    val apkSizeBytes: Long,
    val features: List<String>,
    val fixes: List<String>,
    val optimizations: List<String>
) {
    val totalChanges: Int get() = features.size + fixes.size + optimizations.size
}

data class ReleaseBundle(
    val currentVersion: String,
    val latestVersion: String,
    val hasUpdate: Boolean,
    val releases: List<ReleaseItem>
) {
    val newerReleases: List<ReleaseItem>
        get() = releases.filter { UpdateService.compareVersions(currentVersion, it.version) > 0 }
    val displayReleases: List<ReleaseItem>
        get() = newerReleases.ifEmpty { releases.take(3) }
    val totalFeatures: Int get() = displayReleases.sumOf { it.features.size }
    val totalFixes: Int get() = displayReleases.sumOf { it.fixes.size }
    val totalOptimizations: Int get() = displayReleases.sumOf { it.optimizations.size }
}

object UpdateService {
    private const val RELEASES_LIST_API = "https://api.github.com/repos/binolus/catat-sehat/releases?per_page=8"
    private const val RELEASES_LATEST_API = "https://api.github.com/repos/binolus/catat-sehat/releases/latest"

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

    fun parseReleaseBody(body: String): Triple<List<String>, List<String>, List<String>> {
        val features = mutableListOf<String>()
        val fixes = mutableListOf<String>()
        val optimizations = mutableListOf<String>()

        var currentSection = ""
        for (rawLine in body.lines()) {
            val line = rawLine.trim()
            if (line.startsWith("#")) {
                currentSection = line.lowercase()
                continue
            }
            if (currentSection.contains("sha-256") || currentSection.contains("unduhan") || currentSection.contains("integritas")) {
                continue
            }
            val bullet = when {
                line.startsWith("- ") -> line.removePrefix("- ").trim()
                line.startsWith("* ") -> line.removePrefix("* ").trim()
                else -> null
            } ?: continue
            if (bullet.isBlank() || bullet.startsWith("`catat-sehat-")) continue

            val clean = bullet
                .replace(Regex("\\*\\*([^*]+)\\*\\*"), "$1")
                .replace(Regex("\\*([^*]+)\\*"), "$1")
                .replace("`", "")
                .trim()
            val lower = clean.lowercase()
            when {
                lower.contains("optimasi") || lower.contains("ringan") || lower.contains("ukuran apk") ||
                    lower.contains("performa") || lower.contains("kecepatan") || lower.contains("hemat") ||
                    currentSection.contains("optimasi") || currentSection.contains("performa") ->
                    optimizations += clean
                lower.contains("perbaik") || lower.contains("fix") || lower.contains("bug") ||
                    lower.contains("error") || lower.contains("hapus") || lower.contains("koreksi") ||
                    currentSection.contains("perbaikan") || currentSection.contains("fix") ->
                    fixes += clean
                else -> features += clean
            }
        }
        return Triple(features, fixes, optimizations)
    }

    private fun parseReleaseJson(json: JSONObject): ReleaseItem {
        val tag = json.optString("tag_name", "0.0.0").removePrefix("v")
        val published = json.optString("published_at", "")
        val htmlUrl = json.optString("html_url", "https://github.com/binolus/catat-sehat/releases")
        val body = json.optString("body", "")
        var apkUrl: String? = null
        var apkSize = 0L
        val assets = json.optJSONArray("assets")
        if (assets != null) {
            for (i in 0 until assets.length()) {
                val a = assets.optJSONObject(i) ?: continue
                val name = a.optString("name", "")
                if (name.endsWith(".apk")) {
                    apkUrl = a.optString("browser_download_url")
                    apkSize = a.optLong("size", 0L)
                    if (name.contains("universal") || name.contains("arm64")) break
                }
            }
        }
        val (feats, fixes, opts) = parseReleaseBody(body)
        return ReleaseItem(
            version = tag,
            publishedAtIso = published,
            htmlUrl = htmlUrl,
            downloadUrl = apkUrl,
            apkSizeBytes = apkSize,
            features = feats,
            fixes = fixes,
            optimizations = opts
        )
    }

    suspend fun fetchReleaseBundle(): ReleaseBundle = withContext(Dispatchers.IO) {
        val current = BuildConfig.VERSION_NAME
        val conn = (URL(RELEASES_LIST_API).openConnection() as HttpURLConnection).apply {
            requestMethod = "GET"
            connectTimeout = 9000
            readTimeout = 9000
            setRequestProperty("Accept", "application/vnd.github+json")
            setRequestProperty("User-Agent", "CatatSehat/$current")
        }
        try {
            val body = conn.inputStream.bufferedReader().use { it.readText() }
            val arr = JSONArray(body)
            val list = mutableListOf<ReleaseItem>()
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                if (obj.optBoolean("draft", false)) continue
                list += parseReleaseJson(obj)
            }
            val latest = list.firstOrNull()?.version ?: current
            ReleaseBundle(
                currentVersion = current,
                latestVersion = latest,
                hasUpdate = compareVersions(current, latest) > 0,
                releases = list
            )
        } finally {
            conn.disconnect()
        }
    }

    suspend fun checkForUpdate(): UpdateInfo = withContext(Dispatchers.IO) {
        val current = BuildConfig.VERSION_NAME
        val conn = (URL(RELEASES_LATEST_API).openConnection() as HttpURLConnection).apply {
            requestMethod = "GET"
            connectTimeout = 8000
            readTimeout = 8000
            setRequestProperty("Accept", "application/vnd.github+json")
            setRequestProperty("User-Agent", "CatatSehat/$current")
        }
        try {
            val body = conn.inputStream.bufferedReader().use { it.readText() }
            val json = JSONObject(body)
            val item = parseReleaseJson(json)
            UpdateInfo(
                currentVersion = current,
                latestVersion = item.version,
                hasUpdate = compareVersions(current, item.version) > 0,
                releaseNotes = json.optString("body", ""),
                downloadUrl = item.downloadUrl,
                htmlUrl = item.htmlUrl
            )
        } finally {
            conn.disconnect()
        }
    }

    suspend fun downloadAndInstallApk(
        context: Context,
        url: String,
        version: String,
        onProgress: (downloaded: Long, total: Long) -> Unit = { _, _ -> }
    ): Boolean = withContext(Dispatchers.IO) {
        val dir = File(context.cacheDir, "updates").apply { mkdirs() }
        dir.listFiles()?.filter { it.name.endsWith(".apk") }?.forEach { runCatching { it.delete() } }
        val file = File(dir, "catat-sehat-v$version.apk")
        val conn = (URL(url).openConnection() as HttpURLConnection).apply {
            connectTimeout = 15000
            readTimeout = 45000
            instanceFollowRedirects = true
        }
        try {
            val total = conn.contentLengthLong
            var downloaded = 0L
            var lastEmitMs = 0L
            conn.inputStream.use { input ->
                file.outputStream().use { output ->
                    val buf = ByteArray(16 * 1024)
                    while (true) {
                        val read = input.read(buf)
                        if (read <= 0) break
                        output.write(buf, 0, read)
                        downloaded += read
                        val now = System.currentTimeMillis()
                        if (now - lastEmitMs >= 80L || (total > 0 && downloaded >= total)) {
                            lastEmitMs = now
                            val snapDl = downloaded
                            withContext(Dispatchers.Main) {
                                onProgress(snapDl, total)
                            }
                        }
                    }
                }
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
