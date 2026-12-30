package id.catatsehat.catat_sehat.ui.screens

import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Color as AndroidColor
import android.graphics.pdf.PdfRenderer
import android.net.Uri
import android.os.ParcelFileDescriptor
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.gestures.detectTransformGestures
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.ArrowBack
import androidx.compose.material.icons.outlined.Download
import androidx.compose.material.icons.outlined.Share
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material.icons.rounded.ZoomIn
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import androidx.core.content.FileProvider
import id.catatsehat.catat_sehat.data.PdfPeriodSpec
import id.catatsehat.catat_sehat.data.PdfReportService
import id.catatsehat.catat_sehat.ui.components.OuraPrimaryButton
import id.catatsehat.catat_sehat.ui.components.OuraSecondaryButton
import id.catatsehat.catat_sehat.ui.theme.LocalOuraPalette
import id.catatsehat.catat_sehat.ui.theme.OuraText
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

private data class RenderedPdfPreview(
    val pdfBytes: ByteArray,
    val cacheFile: File,
    val pages: List<Bitmap>
)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun PdfPreviewScreen(
    period: PdfPeriodSpec,
    onBack: () -> Unit,
    onMessage: (String) -> Unit
) {
    val ctx = LocalContext.current
    val p = LocalOuraPalette.current
    val scope = rememberCoroutineScope()

    var loading by remember { mutableStateOf(true) }
    var errorMsg by remember { mutableStateOf<String?>(null) }
    var preview by remember { mutableStateOf<RenderedPdfPreview?>(null) }
    var zoomedPageIndex by remember { mutableStateOf<Int?>(null) }

    val stamp = remember { SimpleDateFormat("yyyyMMdd", Locale.US).format(Date()) }

    LaunchedEffect(period) {
        loading = true
        errorMsg = null
        runCatching {
            withContext(Dispatchers.IO) {
                val bytes = PdfReportService.generateSummaryPdf(ctx, period)
                val dir = File(ctx.cacheDir, "pdf_preview").apply { mkdirs() }
                dir.listFiles()?.filter { it.name.endsWith(".pdf") }?.forEach { runCatching { it.delete() } }
                val file = File(dir, "ringkasan_catat_sehat_$stamp.pdf")
                file.writeBytes(bytes)

                val bitmaps = mutableListOf<Bitmap>()
                ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY).use { pfd ->
                    PdfRenderer(pfd).use { renderer ->
                        val targetWidth = 1190
                        for (i in 0 until renderer.pageCount) {
                            renderer.openPage(i).use { page ->
                                val scale = targetWidth.toFloat() / page.width.coerceAtLeast(1)
                                val bmpW = targetWidth
                                val bmpH = (page.height * scale).toInt().coerceAtLeast(1)
                                val bmp = Bitmap.createBitmap(bmpW, bmpH, Bitmap.Config.ARGB_8888)
                                bmp.eraseColor(AndroidColor.WHITE)
                                page.render(bmp, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                                bitmaps += bmp
                            }
                        }
                    }
                }
                RenderedPdfPreview(pdfBytes = bytes, cacheFile = file, pages = bitmaps)
            }
        }.onSuccess { rendered ->
            preview = rendered
            loading = false
        }.onFailure { err ->
            errorMsg = err.message ?: "Gagal menyiapkan pratinjau PDF."
            loading = false
        }
    }

    val pdfSaver = rememberLauncherForActivityResult(ActivityResultContracts.CreateDocument("application/pdf")) { uri: Uri? ->
        val data = preview?.pdfBytes ?: return@rememberLauncherForActivityResult
        if (uri != null) {
            scope.launch {
                runCatching {
                    withContext(Dispatchers.IO) {
                        ctx.contentResolver.openOutputStream(uri)?.use { it.write(data) }
                    }
                    onMessage("Ringkasan PDF dokter berhasil disimpan.")
                }.onFailure { onMessage("Gagal menyimpan PDF: ${it.message}") }
            }
        }
    }

    fun sharePdf() {
        val file = preview?.cacheFile ?: return
        runCatching {
            val uri = FileProvider.getUriForFile(ctx, "${ctx.packageName}.fileprovider", file)
            val intent = Intent(Intent.ACTION_SEND).apply {
                type = "application/pdf"
                putExtra(Intent.EXTRA_STREAM, uri)
                putExtra(Intent.EXTRA_SUBJECT, "Ringkasan Kesehatan Catat Sehat (${period.label})")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            ctx.startActivity(Intent.createChooser(intent, "Bagikan Ringkasan PDF"))
        }.onFailure {
            onMessage("Gagal membagikan PDF: ${it.message}")
        }
    }

    Scaffold(
        containerColor = p.canvas,
        topBar = {
            TopAppBar(
                title = {
                    Column {
                        Text("Pratinjau Laporan PDF", style = OuraText.editorial(p.textPrimary, 19.sp))
                        val countLabel = preview?.let { " · ${it.pages.size} halaman" }.orEmpty()
                        Text(
                            "${period.label}$countLabel",
                            fontSize = 12.sp,
                            color = p.textMuted
                        )
                    }
                },
                navigationIcon = {
                    IconButton(onClick = onBack) {
                        Icon(Icons.AutoMirrored.Rounded.ArrowBack, "Kembali", tint = p.textPrimary)
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(containerColor = p.canvas)
            )
        },
        bottomBar = {
            if (!loading && preview != null) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .background(p.card)
                        .navigationBarsPadding()
                ) {
                    HorizontalDivider(color = p.border, thickness = p.borderWidth)
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(horizontal = 16.dp, vertical = 12.dp),
                        horizontalArrangement = Arrangement.spacedBy(10.dp)
                    ) {
                        OuraSecondaryButton(
                            text = "Bagikan",
                            icon = Icons.Outlined.Share,
                            onClick = ::sharePdf,
                            modifier = Modifier.weight(1f)
                        )
                        OuraPrimaryButton(
                            text = "Simpan PDF",
                            icon = Icons.Outlined.Download,
                            onClick = { pdfSaver.launch("ringkasan_catat_sehat_$stamp.pdf") },
                            modifier = Modifier.weight(1.3f)
                        )
                    }
                }
            }
        }
    ) { inner ->
        Box(
            modifier = Modifier
                .fillMaxSize()
                .background(p.canvas)
                .padding(inner)
        ) {
            when {
                loading -> {
                    Column(
                        modifier = Modifier.align(Alignment.Center),
                        horizontalAlignment = Alignment.CenterHorizontally,
                        verticalArrangement = Arrangement.spacedBy(12.dp)
                    ) {
                        CircularProgressIndicator(color = p.primary, strokeWidth = 3.dp)
                        Text("Menyiapkan pratinjau PDF...", fontSize = 13.5.sp, color = p.textSecondary)
                    }
                }

                errorMsg != null -> {
                    Column(
                        modifier = Modifier
                            .align(Alignment.Center)
                            .padding(24.dp),
                        horizontalAlignment = Alignment.CenterHorizontally,
                        verticalArrangement = Arrangement.spacedBy(10.dp)
                    ) {
                        Text(errorMsg ?: "Gagal memuat pratinjau.", fontSize = 14.sp, color = p.highFg, fontWeight = FontWeight.SemiBold)
                        OuraSecondaryButton(text = "Kembali", onClick = onBack)
                    }
                }

                preview != null -> {
                    val pages = preview!!.pages
                    LazyColumn(
                        modifier = Modifier.fillMaxSize(),
                        contentPadding = PaddingValues(16.dp),
                        verticalArrangement = Arrangement.spacedBy(16.dp)
                    ) {
                        item {
                            Row(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .clip(RoundedCornerShape(12.dp))
                                    .background(p.surfaceAlt)
                                    .padding(horizontal = 12.dp, vertical = 9.dp),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(8.dp)
                            ) {
                                Icon(Icons.Rounded.ZoomIn, contentDescription = null, tint = p.stone, modifier = Modifier.size(17.dp))
                                Text(
                                    "Ketuk halaman mana saja untuk memperbesar atau melihat lebih dekat.",
                                    fontSize = 12.sp,
                                    color = p.textSecondary
                                )
                            }
                        }

                        itemsIndexed(pages) { index, bmp ->
                            Column(
                                modifier = Modifier.fillMaxWidth(),
                                verticalArrangement = Arrangement.spacedBy(6.dp)
                            ) {
                                Text(
                                    "HALAMAN ${index + 1} DARI ${pages.size}",
                                    style = OuraText.eyebrow(p.textMuted),
                                    modifier = Modifier.padding(horizontal = 4.dp)
                                )
                                Box(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .clip(RoundedCornerShape(14.dp))
                                        .background(Color.White)
                                        .border(p.borderWidth, p.border, RoundedCornerShape(14.dp))
                                        .clickable { zoomedPageIndex = index }
                                ) {
                                    Image(
                                        bitmap = bmp.asImageBitmap(),
                                        contentDescription = "Halaman PDF ${index + 1}",
                                        contentScale = ContentScale.FillWidth,
                                        modifier = Modifier.fillMaxWidth()
                                    )
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Full-screen pinch-to-zoom & pan dialog for selected PDF page
    val zoomIdx = zoomedPageIndex
    val zoomBmp = if (zoomIdx != null) preview?.pages?.getOrNull(zoomIdx) else null
    if (zoomIdx != null && zoomBmp != null) {
        var scale by remember(zoomIdx) { mutableStateOf(1f) }
        var offset by remember(zoomIdx) { mutableStateOf(Offset.Zero) }

        Dialog(
            onDismissRequest = { zoomedPageIndex = null },
            properties = DialogProperties(usePlatformDefaultWidth = false)
        ) {
            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .background(Color(0xF2101012))
            ) {
                Image(
                    bitmap = zoomBmp.asImageBitmap(),
                    contentDescription = "Perbesar halaman PDF ${zoomIdx + 1}",
                    contentScale = ContentScale.Fit,
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(horizontal = 12.dp, vertical = 68.dp)
                        .graphicsLayer(
                            scaleX = scale,
                            scaleY = scale,
                            translationX = offset.x,
                            translationY = offset.y
                        )
                        .pointerInput(zoomIdx) {
                            detectTapGestures(
                                onDoubleTap = {
                                    if (scale > 1.05f) {
                                        scale = 1f
                                        offset = Offset.Zero
                                    } else {
                                        scale = 2.2f
                                    }
                                }
                            )
                        }
                        .pointerInput(zoomIdx) {
                            detectTransformGestures { _, pan, zoom, _ ->
                                val nextScale = (scale * zoom).coerceIn(1f, 4f)
                                scale = nextScale
                                offset = if (nextScale <= 1f) Offset.Zero else offset + pan
                            }
                        }
                )

                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .statusBarsPadding()
                        .padding(horizontal = 16.dp, vertical = 12.dp)
                        .align(Alignment.TopCenter),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        "Halaman ${zoomIdx + 1} dari ${preview?.pages?.size ?: 1} · Cubit atau ketuk 2x",
                        color = Color.White,
                        fontSize = 13.sp,
                        fontWeight = FontWeight.SemiBold
                    )
                    IconButton(
                        onClick = { zoomedPageIndex = null },
                        modifier = Modifier
                            .clip(CircleShape)
                            .background(Color.White.copy(alpha = 0.16f))
                    ) {
                        Icon(Icons.Rounded.Close, "Tutup pratinjau zoom", tint = Color.White)
                    }
                }
            }
        }
    }
}
