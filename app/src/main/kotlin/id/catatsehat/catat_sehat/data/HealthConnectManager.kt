package id.catatsehat.catat_sehat.data

import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.health.connect.client.HealthConnectClient
import androidx.health.connect.client.permission.HealthPermission
import androidx.health.connect.client.records.HeartRateRecord
import androidx.health.connect.client.records.OxygenSaturationRecord
import androidx.health.connect.client.records.SleepSessionRecord
import androidx.health.connect.client.request.ReadRecordsRequest
import androidx.health.connect.client.time.TimeRangeFilter
import id.catatsehat.catat_sehat.models.SleepRecord
import id.catatsehat.catat_sehat.models.Spo2TempRecord
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.time.Duration
import java.time.Instant
import java.time.temporal.ChronoUnit

enum class HealthConnectStatus { AVAILABLE, UPDATE_REQUIRED, UNAVAILABLE }

data class HealthConnectSyncResult(
    val importedSpo2: Int,
    val importedSleep: Int,
    val avgHeartRateBpm: Int?
)

object HealthConnectManager {
    val requiredPermissions: Set<String> = setOf(
        HealthPermission.getReadPermission(HeartRateRecord::class),
        HealthPermission.getReadPermission(OxygenSaturationRecord::class),
        HealthPermission.getReadPermission(SleepSessionRecord::class)
    )

    fun getStatus(context: Context): HealthConnectStatus {
        return runCatching {
            when (HealthConnectClient.getSdkStatus(context)) {
                HealthConnectClient.SDK_AVAILABLE -> HealthConnectStatus.AVAILABLE
                HealthConnectClient.SDK_UNAVAILABLE_PROVIDER_UPDATE_REQUIRED -> HealthConnectStatus.UPDATE_REQUIRED
                else -> HealthConnectStatus.UNAVAILABLE
            }
        }.getOrDefault(HealthConnectStatus.UNAVAILABLE)
    }

    suspend fun hasPermissions(context: Context): Boolean = withContext(Dispatchers.IO) {
        if (getStatus(context) != HealthConnectStatus.AVAILABLE) return@withContext false
        runCatching {
            val client = HealthConnectClient.getOrCreate(context)
            client.permissionController.getGrantedPermissions().containsAll(requiredPermissions)
        }.getOrDefault(false)
    }

    fun openSettings(context: Context) {
        runCatching {
            val status = HealthConnectClient.getSdkStatus(context)
            val intent = if (status == HealthConnectClient.SDK_UNAVAILABLE_PROVIDER_UPDATE_REQUIRED) {
                Intent(
                    Intent.ACTION_VIEW,
                    Uri.parse("market://details?id=com.google.android.apps.healthdata&url=healthconnect%3A%2F%2Fonboarding")
                )
            } else {
                Intent(HealthConnectClient.ACTION_HEALTH_CONNECT_SETTINGS)
            }.apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) }
            context.startActivity(intent)
        }
    }

    suspend fun syncRecentData(context: Context, days: Int = 14): HealthConnectSyncResult =
        withContext(Dispatchers.IO) {
            val client = HealthConnectClient.getOrCreate(context)
            val db = DatabaseHelper.getInstance(context)
            val end = Instant.now()
            val start = end.minus(days.toLong(), ChronoUnit.DAYS)
            val range = TimeRangeFilter.between(start, end)

            val existingSpo2 = db.getSpo2TempRecords().map { it.recordedAtMs }.toMutableSet()
            var spo2Count = 0
            val spo2Res = client.readRecords(ReadRecordsRequest(OxygenSaturationRecord::class, range))
            for (rec in spo2Res.records) {
                val ts = rec.time.toEpochMilli()
                if (ts !in existingSpo2) {
                    db.saveSpo2TempRecord(
                        Spo2TempRecord(
                            spo2Percent = rec.percentage.value,
                            recordedAtMs = ts,
                            notes = "Impor Health Connect"
                        )
                    )
                    existingSpo2 += ts
                    spo2Count++
                }
            }

            val existingSleep = db.getSleepRecords().map { it.recordedAtMs }.toMutableSet()
            var sleepCount = 0
            val sleepRes = client.readRecords(ReadRecordsRequest(SleepSessionRecord::class, range))
            for (rec in sleepRes.records) {
                val mins = Duration.between(rec.startTime, rec.endTime).toMinutes().toInt()
                val ts = rec.endTime.toEpochMilli()
                if (mins >= 15 && ts !in existingSleep) {
                    db.saveSleepRecord(
                        SleepRecord(
                            durationMinutes = mins,
                            quality = 3,
                            recordedAtMs = ts,
                            notes = "Impor Health Connect"
                        )
                    )
                    existingSleep += ts
                    sleepCount++
                }
            }

            val hrRes = client.readRecords(ReadRecordsRequest(HeartRateRecord::class, range))
            val allBpm = hrRes.records.flatMap { it.samples }.map { it.beatsPerMinute }
            val avgHr = if (allBpm.isNotEmpty()) allBpm.average().toInt() else null

            db.setHealthConnectLastSyncMs(System.currentTimeMillis())
            HealthConnectSyncResult(spo2Count, sleepCount, avgHr)
        }
}
