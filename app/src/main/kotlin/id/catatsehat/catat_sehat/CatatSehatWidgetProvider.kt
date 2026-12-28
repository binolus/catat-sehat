package id.catatsehat.catat_sehat

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Color
import android.view.View
import android.widget.RemoteViews
import id.catatsehat.catat_sehat.data.DatabaseHelper
import id.catatsehat.catat_sehat.domain.HealthClassifier
import id.catatsehat.catat_sehat.models.StatusLevel
import org.json.JSONArray
import org.json.JSONObject

class CatatSehatWidgetProvider : AppWidgetProvider() {

    companion object {
        const val PREFS_NAME = "catat_sehat_widget_prefs"
        const val ACTION_MARK_MED_TAKEN = "id.catatsehat.ACTION_MARK_MED_TAKEN"

        const val KEY_PROFILE_NAME = "profile_name"
        const val KEY_THEME_MODE = "theme_mode"
        const val KEY_MED_LABEL = "med_label"
        const val KEY_MED_VALUE = "med_value"
        const val KEY_MED_HAS_DUE = "med_has_due"
        const val KEY_MED_ALL_DONE = "med_all_done"
        const val KEY_MED_SCHEDULE_ID = "med_schedule_id"
        const val KEY_MED_SCHEDULED_TIME = "med_scheduled_time"
        const val KEY_MED_DATE_KEY = "med_date_key"
        const val KEY_TOTAL_SLOTS = "total_slots"
        const val KEY_TAKEN_COUNT = "taken_count"
        const val KEY_REMAINING_SLOTS = "remaining_slots"
        const val KEY_BP_VALUE = "bp_value"
        const val KEY_BP_STATUS = "bp_status"
        const val KEY_BP_STATUS_LEVEL = "bp_status_level"
        const val KEY_BS_VALUE = "bs_value"
        const val KEY_BS_STATUS = "bs_status"
        const val KEY_BS_STATUS_LEVEL = "bs_status_level"
        const val KEY_PENDING_TOGGLES = "pending_med_toggles"

        fun syncPendingTogglesToDb(context: Context) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val raw = prefs.getString(KEY_PENDING_TOGGLES, null) ?: return
            prefs.edit().remove(KEY_PENDING_TOGGLES).apply()
            val db = DatabaseHelper.getInstance(context)
            val schedules = db.getMedicationSchedules().associateBy { it.id }
            runCatching {
                val arr = JSONArray(raw)
                for (i in 0 until arr.length()) {
                    val obj = arr.optJSONObject(i) ?: continue
                    val sid = obj.optInt("scheduleId", -1)
                    val time = obj.optString("scheduledTime", "")
                    val dateKey = obj.optString("dateKey", DatabaseHelper.formatDateKey())
                    val takenAt = obj.optLong("takenAtMs", System.currentTimeMillis())
                    val sched = schedules[sid] ?: continue
                    val already = db.getMedicationLogs(dateKey).any {
                        it.scheduleId == sid && it.scheduledTime == time
                    }
                    if (!already) {
                        db.toggleMedicationTaken(sched, time, dateKey, takenAt)
                    }
                }
            }
        }

        fun pushSnapshotFromDb(context: Context) {
            val db = DatabaseHelper.getInstance(context)
            val profile = db.getProfile()
            val todayKey = DatabaseHelper.formatDateKey()
            val schedules = db.getMedicationSchedules().filter { it.isActiveOnDate() }
            val todayLogs = db.getMedicationLogs(todayKey)
            val takenKeys = todayLogs.map { "${it.scheduleId}|${it.scheduledTime}" }.toSet()

            val allSlots = schedules.flatMap { s -> s.times.map { t -> s to t } }.sortedBy { it.second }
            val remaining = allSlots.filter { "${it.first.id}|${it.second}" !in takenKeys }
            val slotsJson = JSONArray()
            for ((s, t) in remaining) {
                slotsJson.put(JSONObject().apply {
                    put("scheduleId", s.id ?: -1)
                    put("scheduledTime", t)
                    put("title", "${s.name} ${s.dosage}")
                })
            }

            val latestBp = db.getBloodPressureRecords(1).firstOrNull()
            val bpSt = latestBp?.let {
                HealthClassifier.classifyBloodPressure(it.systolic, it.diastolic, profile.bpStandard)
            }
            val latestBs = db.getBloodSugarRecords(1).firstOrNull()
            val bsSt = latestBs?.let {
                HealthClassifier.classifyBloodSugar(it.valueMgDl, it.type, profile.bloodSugarStandard)
            }

            fun levelStr(lvl: StatusLevel?): String = when (lvl) {
                StatusLevel.HIGH -> "high"
                StatusLevel.RISK, StatusLevel.LOW -> "warn"
                else -> "ok"
            }

            val next = remaining.firstOrNull()
            val allDone = allSlots.isNotEmpty() && remaining.isEmpty()

            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).edit()
                .putString(KEY_PROFILE_NAME, profile.name)
                .putString(KEY_THEME_MODE, profile.themeMode.key)
                .putString(
                    KEY_MED_LABEL,
                    when {
                        allDone -> "Obat Rutin Hari Ini"
                        next != null -> "Obat Berikutnya • ${next.second}"
                        else -> "Obat Berikutnya"
                    }
                )
                .putString(
                    KEY_MED_VALUE,
                    when {
                        allDone -> "Semua dosis selesai (${allSlots.size}/${allSlots.size})"
                        next != null -> "${next.first.name} ${next.first.dosage}"
                        else -> "Belum ada jadwal obat aktif"
                    }
                )
                .putBoolean(KEY_MED_HAS_DUE, next != null)
                .putBoolean(KEY_MED_ALL_DONE, allDone)
                .putInt(KEY_MED_SCHEDULE_ID, next?.first?.id ?: -1)
                .putString(KEY_MED_SCHEDULED_TIME, next?.second ?: "")
                .putString(KEY_MED_DATE_KEY, todayKey)
                .putInt(KEY_TOTAL_SLOTS, allSlots.size)
                .putInt(KEY_TAKEN_COUNT, allSlots.size - remaining.size)
                .putString(KEY_REMAINING_SLOTS, slotsJson.toString())
                .putString(KEY_BP_VALUE, latestBp?.let { "${it.systolic}/${it.diastolic}" } ?: "-")
                .putString(KEY_BP_STATUS, bpSt?.label ?: "")
                .putString(KEY_BP_STATUS_LEVEL, levelStr(bpSt?.level))
                .putString(KEY_BS_VALUE, latestBs?.let { "${it.valueMgDl.toInt()} mg/dL" } ?: "-")
                .putString(KEY_BS_STATUS, bsSt?.label ?: "")
                .putString(KEY_BS_STATUS_LEVEL, levelStr(bsSt?.level))
                .apply()

            refreshAllWidgets(context)
        }

        fun refreshAllWidgets(context: Context) {
            val mgr = AppWidgetManager.getInstance(context)
            val comp = ComponentName(context, CatatSehatWidgetProvider::class.java)
            val ids = mgr.getAppWidgetIds(comp)
            for (id in ids) updateSingleWidget(context, mgr, id)
        }

        private fun isDarkMode(context: Context, themeMode: String): Boolean = when (themeMode) {
            "dark" -> true
            "light" -> false
            else -> (context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES
        }

        private fun applyStatusBadge(
            views: RemoteViews,
            viewId: Int,
            label: String,
            level: String,
            dark: Boolean
        ) {
            if (label.isBlank()) {
                views.setViewVisibility(viewId, View.GONE)
                return
            }
            views.setViewVisibility(viewId, View.VISIBLE)
            views.setTextViewText(viewId, label)
            val (bgRes, textColor) = when (level) {
                "high" -> if (dark) R.drawable.widget_status_high_dark to Color.parseColor("#F26B63")
                else R.drawable.widget_status_high_light to Color.parseColor("#C43429")
                "warn" -> if (dark) R.drawable.widget_status_warn_dark to Color.parseColor("#F0A24B")
                else R.drawable.widget_status_warn_light to Color.parseColor("#B3620C")
                else -> if (dark) R.drawable.widget_status_ok_dark to Color.parseColor("#52C783")
                else R.drawable.widget_status_ok_light to Color.parseColor("#1F6E43")
            }
            views.setInt(viewId, "setBackgroundResource", bgRes)
            views.setTextColor(viewId, textColor)
        }

        private fun updateSingleWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val dark = isDarkMode(context, prefs.getString(KEY_THEME_MODE, "system") ?: "system")
            val views = RemoteViews(context.packageName, R.layout.catat_sehat_widget)

            views.setInt(R.id.widget_root, "setBackgroundResource", if (dark) R.drawable.widget_bg_dark else R.drawable.widget_bg_light)
            views.setInt(R.id.widget_header_bar, "setBackgroundResource", if (dark) R.drawable.widget_header_dark else R.drawable.widget_header_light)
            views.setInt(R.id.widget_divider, "setBackgroundColor", Color.parseColor(if (dark) "#2E2D32" else "#E1DCD3"))
            views.setInt(R.id.widget_med_take_btn, "setBackgroundResource", if (dark) R.drawable.widget_btn_dark else R.drawable.widget_btn_light)
            views.setTextColor(R.id.widget_med_take_btn, Color.parseColor(if (dark) "#6AA3FF" else "#2A72DE"))

            val primaryText = Color.parseColor(if (dark) "#F7F1E8" else "#1C1B1A")
            val mutedText = Color.parseColor(if (dark) "#9A948A" else "#66625C")
            val allDone = prefs.getBoolean(KEY_MED_ALL_DONE, false)
            val kickerColor = if (allDone) {
                Color.parseColor(if (dark) "#52C783" else "#1F6E43")
            } else {
                Color.parseColor(if (dark) "#C9C3B8" else "#4A4741")
            }

            views.setTextColor(R.id.widget_med_label, kickerColor)
            views.setTextColor(R.id.widget_med_value, primaryText)
            views.setTextColor(R.id.widget_bp_label, mutedText)
            views.setTextColor(R.id.widget_bp_value, primaryText)
            views.setTextColor(R.id.widget_bs_label, mutedText)
            views.setTextColor(R.id.widget_bs_value, primaryText)

            val profileName = prefs.getString(KEY_PROFILE_NAME, "") ?: ""
            views.setTextViewText(R.id.widget_app_title, if (profileName.isNotBlank()) "Catat Sehat • $profileName" else "Catat Sehat")

            val totalSlots = prefs.getInt(KEY_TOTAL_SLOTS, 0)
            val takenCount = prefs.getInt(KEY_TAKEN_COUNT, 0)
            views.setTextViewText(
                R.id.widget_progress_badge,
                when {
                    totalSlots <= 0 -> "Belum ada jadwal"
                    takenCount >= totalSlots -> "$takenCount/$totalSlots selesai"
                    else -> "$takenCount/$totalSlots obat"
                }
            )
            views.setTextViewText(R.id.widget_med_label, prefs.getString(KEY_MED_LABEL, "Obat Berikutnya") ?: "Obat Berikutnya")
            views.setTextViewText(R.id.widget_med_value, prefs.getString(KEY_MED_VALUE, "Belum ada jadwal obat aktif") ?: "Belum ada jadwal obat aktif")
            views.setTextViewText(R.id.widget_bp_value, prefs.getString(KEY_BP_VALUE, "-") ?: "-")
            views.setTextViewText(R.id.widget_bs_value, prefs.getString(KEY_BS_VALUE, "-") ?: "-")

            applyStatusBadge(views, R.id.widget_bp_status, prefs.getString(KEY_BP_STATUS, "") ?: "", prefs.getString(KEY_BP_STATUS_LEVEL, "") ?: "", dark)
            applyStatusBadge(views, R.id.widget_bs_status, prefs.getString(KEY_BS_STATUS, "") ?: "", prefs.getString(KEY_BS_STATUS_LEVEL, "") ?: "", dark)

            val openPi = PendingIntent.getActivity(
                context, 1001,
                Intent(context, MainActivity::class.java).apply { flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP },
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_root, openPi)

            val hasDue = prefs.getBoolean(KEY_MED_HAS_DUE, false)
            val schedId = prefs.getInt(KEY_MED_SCHEDULE_ID, -1)
            val schedTime = prefs.getString(KEY_MED_SCHEDULED_TIME, "") ?: ""
            val dateKey = prefs.getString(KEY_MED_DATE_KEY, "") ?: ""

            if (hasDue && schedId > 0 && schedTime.isNotEmpty() && dateKey.isNotEmpty()) {
                views.setViewVisibility(R.id.widget_med_take_btn, View.VISIBLE)
                val takeIntent = Intent(context, CatatSehatWidgetProvider::class.java).apply {
                    action = ACTION_MARK_MED_TAKEN
                    putExtra(KEY_MED_SCHEDULE_ID, schedId)
                    putExtra(KEY_MED_SCHEDULED_TIME, schedTime)
                    putExtra(KEY_MED_DATE_KEY, dateKey)
                }
                val takePi = PendingIntent.getBroadcast(
                    context, 1002, takeIntent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                views.setOnClickPendingIntent(R.id.widget_med_take_btn, takePi)
            } else {
                views.setViewVisibility(R.id.widget_med_take_btn, View.GONE)
            }
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (id in appWidgetIds) updateSingleWidget(context, appWidgetManager, id)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_MARK_MED_TAKEN) {
            val schedId = intent.getIntExtra(KEY_MED_SCHEDULE_ID, -1)
            val schedTime = intent.getStringExtra(KEY_MED_SCHEDULED_TIME) ?: ""
            val dateKey = intent.getStringExtra(KEY_MED_DATE_KEY) ?: ""
            if (schedId > 0 && schedTime.isNotEmpty() && dateKey.isNotEmpty()) {
                val db = DatabaseHelper.getInstance(context)
                val sched = db.getMedicationSchedules().firstOrNull { it.id == schedId }
                if (sched != null) {
                    db.toggleMedicationTaken(sched, schedTime, dateKey)
                }
                pushSnapshotFromDb(context)
            }
        }
    }
}
