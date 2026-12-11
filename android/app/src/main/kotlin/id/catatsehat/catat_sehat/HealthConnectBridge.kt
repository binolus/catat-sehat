package id.catatsehat.catat_sehat

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.activity.result.ActivityResultLauncher
import androidx.health.connect.client.HealthConnectClient
import androidx.health.connect.client.PermissionController
import androidx.health.connect.client.permission.HealthPermission
import androidx.health.connect.client.records.HeartRateRecord
import androidx.health.connect.client.records.OxygenSaturationRecord
import androidx.health.connect.client.records.SleepSessionRecord
import androidx.health.connect.client.request.ReadRecordsRequest
import androidx.health.connect.client.time.TimeRangeFilter
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import java.time.Duration
import java.time.Instant
import java.time.temporal.ChronoUnit

class HealthConnectBridge(private val activity: FlutterFragmentActivity) {
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private val mainHandler = Handler(Looper.getMainLooper())
    private var pendingPermResult: MethodChannel.Result? = null

    private val requiredPermissions: Set<String> = setOf(
        HealthPermission.getReadPermission(HeartRateRecord::class),
        HealthPermission.getReadPermission(OxygenSaturationRecord::class),
        HealthPermission.getReadPermission(SleepSessionRecord::class),
    )

    private var permissionLauncher: ActivityResultLauncher<Set<String>>? = null

    fun registerLauncher() {
        permissionLauncher = activity.registerForActivityResult(
            PermissionController.createRequestPermissionResultContract()
        ) { granted ->
            val ok = granted.containsAll(requiredPermissions)
            val res = pendingPermResult
            pendingPermResult = null
            res?.success(ok)
        }
    }

    fun dispose() {
        scope.cancel()
    }

    fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getStatus" -> handleGetStatus(result)
            "hasPermissions" -> handleHasPermissions(result)
            "requestPermissions" -> handleRequestPermissions(result)
            "openHealthConnectSettings" -> handleOpenSettings(result)
            "readHealthData" -> handleReadHealthData(call.arguments, result)
            else -> result.notImplemented()
        }
    }

    private fun handleGetStatus(result: MethodChannel.Result) {
        try {
            val status = HealthConnectClient.getSdkStatus(activity)
            val statusStr = when (status) {
                HealthConnectClient.SDK_AVAILABLE -> "available"
                HealthConnectClient.SDK_UNAVAILABLE_PROVIDER_UPDATE_REQUIRED -> "update_required"
                else -> "unavailable"
            }
            result.success(
                mapOf(
                    "status" to statusStr,
                    "sdkInt" to Build.VERSION.SDK_INT
                )
            )
        } catch (e: Exception) {
            result.success(
                mapOf(
                    "status" to "unavailable",
                    "sdkInt" to Build.VERSION.SDK_INT,
                    "error" to (e.message ?: "")
                )
            )
        }
    }

    private fun handleHasPermissions(result: MethodChannel.Result) {
        if (HealthConnectClient.getSdkStatus(activity) != HealthConnectClient.SDK_AVAILABLE) {
            result.success(false)
            return
        }
        scope.launch {
            try {
                val client = HealthConnectClient.getOrCreate(activity)
                val granted = client.permissionController.getGrantedPermissions()
                val ok = granted.containsAll(requiredPermissions)
                mainHandler.post { result.success(ok) }
            } catch (e: Exception) {
                mainHandler.post { result.success(false) }
            }
        }
    }

    private fun handleRequestPermissions(result: MethodChannel.Result) {
        if (HealthConnectClient.getSdkStatus(activity) != HealthConnectClient.SDK_AVAILABLE) {
            result.success(false)
            return
        }
        val launcher = permissionLauncher
        if (launcher == null) {
            result.error("LAUNCHER_NOT_READY", "Health Connect launcher belum siap.", null)
            return
        }
        if (pendingPermResult != null) {
            result.error("IN_PROGRESS", "Permintaan izin sedang berlangsung.", null)
            return
        }
        pendingPermResult = result
        try {
            launcher.launch(requiredPermissions)
        } catch (e: Exception) {
            pendingPermResult = null
            result.error("PERMISSION_ERROR", e.message, null)
        }
    }

    private fun handleOpenSettings(result: MethodChannel.Result) {
        try {
            val status = HealthConnectClient.getSdkStatus(activity)
            if (status == HealthConnectClient.SDK_UNAVAILABLE_PROVIDER_UPDATE_REQUIRED) {
                val uri = Uri.parse(
                    "market://details?id=com.google.android.apps.healthdata&url=healthconnect%3A%2F%2Fonboarding"
                )
                activity.startActivity(Intent(Intent.ACTION_VIEW, uri).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                })
            } else {
                val intent = Intent(HealthConnectClient.ACTION_HEALTH_CONNECT_SETTINGS).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                activity.startActivity(intent)
            }
            result.success(true)
        } catch (e: Exception) {
            result.error("SETTINGS_ERROR", e.message, null)
        }
    }

    private fun handleReadHealthData(arguments: Any?, result: MethodChannel.Result) {
        if (HealthConnectClient.getSdkStatus(activity) != HealthConnectClient.SDK_AVAILABLE) {
            result.error("UNAVAILABLE", "Android Health Connect tidak tersedia di perangkat ini.", null)
            return
        }
        val args = arguments as? Map<*, *>
        val days = ((args?.get("days") as? Number)?.toInt() ?: 14).coerceIn(1, 90)

        scope.launch {
            try {
                val client = HealthConnectClient.getOrCreate(activity)
                val end = Instant.now()
                val start = end.minus(days.toLong(), ChronoUnit.DAYS)
                val range = TimeRangeFilter.between(start, end)

                val spo2List = mutableListOf<Map<String, Any>>()
                val spo2Res = client.readRecords(
                    ReadRecordsRequest(
                        recordType = OxygenSaturationRecord::class,
                        timeRangeFilter = range
                    )
                )
                for (rec in spo2Res.records) {
                    spo2List.add(
                        mapOf(
                            "percentage" to rec.percentage.value,
                            "timeMs" to rec.time.toEpochMilli()
                        )
                    )
                }

                val sleepList = mutableListOf<Map<String, Any>>()
                val sleepRes = client.readRecords(
                    ReadRecordsRequest(
                        recordType = SleepSessionRecord::class,
                        timeRangeFilter = range
                    )
                )
                for (rec in sleepRes.records) {
                    val mins = Duration.between(rec.startTime, rec.endTime).toMinutes()
                    if (mins >= 15) {
                        sleepList.add(
                            mapOf(
                                "durationMinutes" to mins,
                                "startTimeMs" to rec.startTime.toEpochMilli(),
                                "endTimeMs" to rec.endTime.toEpochMilli()
                            )
                        )
                    }
                }

                val hrList = mutableListOf<Map<String, Any>>()
                val hrRes = client.readRecords(
                    ReadRecordsRequest(
                        recordType = HeartRateRecord::class,
                        timeRangeFilter = range
                    )
                )
                for (rec in hrRes.records) {
                    if (rec.samples.isNotEmpty()) {
                        val avgBpm = rec.samples.map { it.beatsPerMinute }.average().toInt()
                        val latestSample = rec.samples.maxByOrNull { it.time }
                        hrList.add(
                            mapOf(
                                "bpm" to avgBpm,
                                "timeMs" to (latestSample?.time ?: rec.endTime).toEpochMilli()
                            )
                        )
                    }
                }

                mainHandler.post {
                    result.success(
                        mapOf(
                            "spo2" to spo2List,
                            "sleep" to sleepList,
                            "heartRate" to hrList
                        )
                    )
                }
            } catch (e: Exception) {
                mainHandler.post {
                    result.error("READ_ERROR", e.message ?: "Gagal membaca data Health Connect.", null)
                }
            }
        }
    }
}
