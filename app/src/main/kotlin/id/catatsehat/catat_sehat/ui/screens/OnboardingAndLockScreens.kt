package id.catatsehat.catat_sehat.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Fingerprint
import androidx.compose.material.icons.outlined.Lock
import androidx.compose.material.icons.rounded.Restore
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import id.catatsehat.catat_sehat.models.Gender
import id.catatsehat.catat_sehat.models.UserProfile
import id.catatsehat.catat_sehat.ui.components.OuraCard
import id.catatsehat.catat_sehat.ui.components.OuraPrimaryButton
import id.catatsehat.catat_sehat.ui.components.OuraSecondaryButton
import id.catatsehat.catat_sehat.ui.theme.LocalOuraPalette
import id.catatsehat.catat_sehat.ui.theme.OuraText

@Composable
fun AppLockScreen(
    authenticating: Boolean,
    onUnlockClick: () -> Unit
) {
    val p = LocalOuraPalette.current
    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(p.canvas)
            .padding(28.dp),
        contentAlignment = Alignment.Center
    ) {
        Column(
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(14.dp)
        ) {
            Box(
                modifier = Modifier
                    .size(78.dp)
                    .clip(CircleShape)
                    .background(p.surfaceAlt)
                    .border(p.borderWidth, p.border, CircleShape),
                contentAlignment = Alignment.Center
            ) {
                Icon(Icons.Outlined.Lock, contentDescription = null, tint = p.stone, modifier = Modifier.size(34.dp))
            }
            Text("Catat Sehat Terkunci", style = OuraText.editorial(p.textPrimary, 24.sp), textAlign = TextAlign.Center)
            Text(
                "Gunakan sidik jari, wajah, atau PIN perangkat untuk membuka catatan kesehatan Anda.",
                fontSize = 14.sp,
                color = p.textSecondary,
                textAlign = TextAlign.Center,
                lineHeight = 20.sp
            )
            Spacer(Modifier.height(8.dp))
            OuraPrimaryButton(
                text = if (authenticating) "Memverifikasi..." else "Buka Kunci",
                enabled = !authenticating,
                icon = Icons.Outlined.Fingerprint,
                onClick = onUnlockClick,
                modifier = Modifier.fillMaxWidth()
            )
        }
    }
}

@Composable
fun OnboardingScreen(
    initialProfile: UserProfile,
    onCompleted: (UserProfile) -> Unit,
    onRestoreBackupClick: () -> Unit
) {
    val p = LocalOuraPalette.current
    var name by remember {
        mutableStateOf(if (initialProfile.name.equals("pengguna", true)) "" else initialProfile.name)
    }
    var gender by remember { mutableStateOf(initialProfile.gender) }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(p.canvas)
            .statusBarsPadding()
            .imePadding()
            .navigationBarsPadding()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 22.dp, vertical = 28.dp),
        verticalArrangement = Arrangement.spacedBy(18.dp)
    ) {
        Text("CATAT SEHAT", style = OuraText.eyebrow(p.textMuted))
        Text(
            "Jurnal kesehatan pribadi yang tenang dan 100% offline.",
            style = OuraText.editorial(p.textPrimary, 28.sp)
        )
        Text(
            "Tanpa akun, tanpa NIK, tanpa server. Seluruh catatan kesehatan Anda tersimpan aman di perangkat ini.",
            fontSize = 14.sp,
            color = p.textSecondary,
            lineHeight = 21.sp
        )

        OuraCard(modifier = Modifier.fillMaxWidth()) {
            Text("Profil Awal", style = OuraText.editorial(p.textPrimary, 19.sp))
            Spacer(Modifier.height(14.dp))
            OutlinedTextField(
                value = name,
                onValueChange = { name = it },
                label = { Text("Nama Panggilan") },
                placeholder = { Text("Misal: Budi, Ibu, Ayah") },
                singleLine = true,
                shape = RoundedCornerShape(12.dp),
                colors = OutlinedTextFieldDefaults.colors(
                    focusedBorderColor = p.stone,
                    unfocusedBorderColor = p.border
                ),
                modifier = Modifier.fillMaxWidth()
            )
            Spacer(Modifier.height(14.dp))
            Text(
                "Jenis Kelamin (untuk acuan nilai lab seperti Asam Urat, HDL, SGOT/SGPT, Kreatinin)",
                fontSize = 12.sp,
                color = p.textSecondary,
                lineHeight = 17.sp
            )
            Spacer(Modifier.height(8.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                Gender.entries.forEach { g ->
                    val sel = g == gender
                    Box(
                        modifier = Modifier
                            .weight(1f)
                            .clip(CircleShape)
                            .background(if (sel) p.stone else p.surfaceAlt)
                            .border(p.borderWidth, if (sel) p.stone else p.border, CircleShape)
                            .clickable { gender = g }
                            .padding(vertical = 12.dp),
                        contentAlignment = Alignment.Center
                    ) {
                        Text(
                            g.label,
                            fontSize = 13.5.sp,
                            fontWeight = if (sel) FontWeight.Bold else FontWeight.Medium,
                            color = if (sel) p.card else p.textPrimary
                        )
                    }
                }
            }
        }

        OuraPrimaryButton(
            text = "Mulai Catat Sehat",
            onClick = {
                onCompleted(
                    initialProfile.copy(
                        name = name.trim().ifEmpty { "Pengguna" },
                        gender = gender,
                        onboardingCompleted = true
                    )
                )
            },
            modifier = Modifier.fillMaxWidth()
        )

        OuraSecondaryButton(
            text = "Pulihkan dari Cadangan .catatsehat",
            icon = Icons.Rounded.Restore,
            onClick = onRestoreBackupClick,
            modifier = Modifier.fillMaxWidth()
        )
    }
}
