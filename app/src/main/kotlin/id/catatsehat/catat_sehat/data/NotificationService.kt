package id.catatsehat.catat_sehat.data

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import id.catatsehat.catat_sehat.MainActivity
import id.catatsehat.catat_sehat.R
import id.catatsehat.catat_sehat.models.BpReminderMode
import id.catatsehat.catat_sehat.models.MedicationSchedule
import java.time.ZoneId
import java.util.Calendar

data class NotificationDiagnosticStatus(
    val timeZoneName: String,
    val scheduledCount: Int,
    val notificationsEnabled: Boolean,
    val exactAlarmsAllowed: Boolean,
    val ignoringBatteryOptimizations: Boolean
)

object NotificationService {
    const val CHANNEL_MEDS = "catat_sehat_meds"
    const val CHANNEL_REMINDERS = "catat_sehat_reminders"
    const val EXTRA_TITLE = "notif_title"
    const val EXTRA_BODY = "notif_body"
    const val EXTRA_ID = "notif_id"

    fun ensureChannels(context: Context) {
        val mgr = context.getSystemService(NotificationManager::class.java) ?: return
        mgr.createNotificationChannel(
            NotificationChannel(CHANNEL_MEDS, "Pengingat Minum Obat", NotificationManager.IMPORTANCE_HIGH).apply {
                description = "Notifikasi jadwal minum obat harian & peringatan stok menipis"
            }
        )
        mgr.createNotificationChannel(
            NotificationChannel(CHANNEL_REMINDERS, "Pengingat Kontrol & Tensi", NotificationManager.IMPORTANCE_DEFAULT).apply {
                description = "Pengingat ukur tensi HBPM, jadwal kontrol dokter/lab, dan cadangan"
            }
        )
    }

    fun showImmediate(context: Context, id: Int, title: String, body: String, channelId: String = CHANNEL_MEDS) {
        ensureChannels(context)
        val mgr = context.getSystemService(NotificationManager::class.java) ?: return
        val tapIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pi = PendingIntent.getActivity(
            context, id, tapIntent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val notif = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .setContentIntent(pi)
            .build()
        runCatching { mgr.notify(id, notif) }
    }

    fun getDiagnosticStatus(context: Context): NotificationDiagnosticStatus {
        val db = DatabaseHelper.getInstance(context)
        val profile = db.getProfile()
        val medSlots = if (profile.medReminderEnabled) {
            db.getMedicationSchedules(allProfiles = true).filter { it.isActiveOnDate() }.sumOf { it.times.size }
        } else 0
        val bpCfg = db.getBpReminderSetting()
        val bpSlots = if (bpCfg.enabled) (if (bpCfg.mode == BpReminderMode.HBPM_7D) 2 else 1) else 0
        val now = System.currentTimeMillis()
        val checkupSlots = db.getCheckupReminders(allProfiles = true).count { it.active && (it.reminderTriggerAtMs > now || it.nextDateMs > now) }

        val notifEnabled = runCatching { NotificationManagerCompat.from(context).areNotificationsEnabled() }.getOrDefault(false)
        val alarmMgr = context.getSystemService(AlarmManager::class.java)
        val exactAllowed = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            runCatching { alarmMgr?.canScheduleExactAlarms() == true }.getOrDefault(false)
        } else true
        val pm = context.getSystemService(PowerManager::class.java)
        val ignoreBattery = runCatching { pm?.isIgnoringBatteryOptimizations(context.packageName) == true }.getOrDefault(false)

        return NotificationDiagnosticStatus(
            timeZoneName = ZoneId.systemDefault().id,
            scheduledCount = medSlots + bpSlots + checkupSlots,
            notificationsEnabled = notifEnabled,
            exactAlarmsAllowed = exactAllowed,
            ignoringBatteryOptimizations = ignoreBattery
        )
    }

    fun sendTestNotification(context: Context) {
        showImmediate(
            context = context,
            id = 99001,
            title = "Tes Notifikasi Catat Sehat",
            body = "Notifikasi pengingat minum obat dan kontrol aktif di perangkat Anda.",
            channelId = CHANNEL_MEDS
        )
    }

    fun openSystemNotificationSettings(context: Context) {
        runCatching {
            val intent = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
        }
    }

    fun openExactAlarmSettings(context: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            runCatching {
                val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                    data = Uri.parse("package:${context.packageName}")
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                context.startActivity(intent)
                return
            }
        }
        openSystemNotificationSettings(context)
    }

    fun openBatteryOptimizationSettings(context: Context) {
        runCatching {
            val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                data = Uri.parse("package:${context.packageName}")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
        }.onFailure {
            runCatching {
                val fallback = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                context.startActivity(fallback)
            }
        }
    }

    fun syncAllReminders(context: Context) {
        ensureChannels(context)
        val db = DatabaseHelper.getInstance(context)
        val profile = db.getProfile()
        val alarmMgr = context.getSystemService(AlarmManager::class.java) ?: return

        // 1. Medication reminders
        if (profile.medReminderEnabled) {
            val schedules = db.getMedicationSchedules(allProfiles = true).filter { it.isActiveOnDate() }
            var reqCode = 10000
            for (s in schedules) {
                for (timeStr in s.times) {
                    val parts = timeStr.split(":")
                    val hour = parts.getOrNull(0)?.toIntOrNull() ?: continue
                    val minute = parts.getOrNull(1)?.toIntOrNull() ?: 0
                    scheduleDaily(
                        context, alarmMgr, reqCode++, hour, minute,
                        "Waktunya Minum Obat",
                        "${s.name} ${s.dosage} (${s.rule})"
                    )
                }
            }
        }

        // 2. BP / HBPM reminders
        val bpCfg = db.getBpReminderSetting()
        if (bpCfg.enabled) {
            val mParts = bpCfg.morningTime.split(":")
            scheduleDaily(
                context, alarmMgr, 20001,
                mParts.getOrNull(0)?.toIntOrNull() ?: 7,
                mParts.getOrNull(1)?.toIntOrNull() ?: 0,
                "Pengingat Ukur Tekanan Darah",
                "Saatnya catat tekanan darah pagi Anda di Catat Sehat."
            )
            if (bpCfg.mode == BpReminderMode.HBPM_7D) {
                val eParts = bpCfg.eveningTime.split(":")
                scheduleDaily(
                    context, alarmMgr, 20002,
                    eParts.getOrNull(0)?.toIntOrNull() ?: 20,
                    eParts.getOrNull(1)?.toIntOrNull() ?: 0,
                    "Pengingat Ukur Tekanan Darah",
                    "Saatnya catat tekanan darah malam Anda di Catat Sehat."
                )
            }
        }

        // 3. Checkup reminders
        val checkups = db.getCheckupReminders(allProfiles = true).filter { it.active }
        var checkCode = 30000
        val now = System.currentTimeMillis()
        val timeFmt = java.text.SimpleDateFormat("HH:mm", java.util.Locale.forLanguageTag("id-ID"))
        for (c in checkups) {
            val triggerMs = if (c.reminderTriggerAtMs > now) c.reminderTriggerAtMs else c.nextDateMs
            if (triggerMs > now) {
                val timeStr = timeFmt.format(java.util.Date(c.nextDateMs))
                val lead = if (c.remindBeforeMinutes > 0 && c.reminderTriggerAtMs > now) {
                    " (${c.remindBeforeLabel()})"
                } else ""
                scheduleOneShot(
                    context, alarmMgr, checkCode++, triggerMs,
                    "Pengingat ${c.category.label}",
                    "${c.title} pukul $timeStr$lead${c.location?.let { " · $it" }.orEmpty()}"
                )
            }
        }
    }

    fun showLowStockAlert(context: Context, schedule: MedicationSchedule, remaining: Int) {
        val unit = schedule.form.lowercase()
        val msg = if (remaining <= 0) {
            "Stok ${schedule.name} habis (0 $unit). Segera siapkan persediaan baru."
        } else {
            "Stok ${schedule.name} menipis: sisa $remaining $unit."
        }
        showImmediate(context, 40000 + (schedule.id ?: 1), "Peringatan Stok Obat", msg)
    }

    private fun scheduleDaily(
        context: Context,
        alarmMgr: AlarmManager,
        reqCode: Int,
        hour: Int,
        minute: Int,
        title: String,
        body: String
    ) {
        val cal = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, hour)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
            if (timeInMillis <= System.currentTimeMillis()) add(Calendar.DAY_OF_YEAR, 1)
        }
        val pi = buildPendingIntent(context, reqCode, title, body)
        runCatching {
            alarmMgr.setInexactRepeating(
                AlarmManager.RTC_WAKEUP,
                cal.timeInMillis,
                AlarmManager.INTERVAL_DAY,
                pi
            )
        }
    }

    private fun scheduleOneShot(
        context: Context,
        alarmMgr: AlarmManager,
        reqCode: Int,
        triggerMs: Long,
        title: String,
        body: String
    ) {
        val pi = buildPendingIntent(context, reqCode, title, body)
        runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && alarmMgr.canScheduleExactAlarms()) {
                alarmMgr.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerMs, pi)
            } else {
                alarmMgr.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerMs, pi)
            }
        }
    }

    private fun buildPendingIntent(context: Context, reqCode: Int, title: String, body: String): PendingIntent {
        val intent = Intent(context, ReminderReceiver::class.java).apply {
            putExtra(EXTRA_ID, reqCode)
            putExtra(EXTRA_TITLE, title)
            putExtra(EXTRA_BODY, body)
        }
        return PendingIntent.getBroadcast(
            context, reqCode, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }
}

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.getIntExtra(NotificationService.EXTRA_ID, 1001)
        val title = intent.getStringExtra(NotificationService.EXTRA_TITLE) ?: "Catat Sehat"
        val body = intent.getStringExtra(NotificationService.EXTRA_BODY) ?: "Ada pengingat kesehatan Anda."
        NotificationService.showImmediate(context, id, title, body)
    }
}

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED ||
            intent.action == Intent.ACTION_MY_PACKAGE_REPLACED
        ) {
            NotificationService.syncAllReminders(context)
        }
    }
}
