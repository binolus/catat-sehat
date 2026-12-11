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
import org.json.JSONArray
import org.json.JSONObject

class CatatSehatWidgetProvider : AppWidgetProvider() {

    companion object {
        const val PREFS_NAME = "catat_sehat_widget_prefs"
        const val ACTION_MARK_MED_TAKEN = "id.catatsehat.ACTION_MARK_MED_TAKEN"

        const val KEY_PROFILE_NAME = "profile_name"
        const val KEY_THEME_MODE = "theme_mode" // "light", "dark", "system"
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

        fun saveSnapshotAndRefresh(context: Context, args: Map<*, *>) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val slotsJson = JSONArray()
            val rawSlots = args["remainingSlots"] as? List<*>
            if (rawSlots != null) {
                for (item in rawSlots) {
                    val m = item as? Map<*, *> ?: continue
                    val obj = JSONObject().apply {
                        put("scheduleId", (m["scheduleId"] as? Number)?.toInt() ?: -1)
                        put("scheduledTime", (m["scheduledTime"] as? String) ?: "")
                        put("title", (m["title"] as? String) ?: "")
                    }
                    slotsJson.put(obj)
                }
            }

            prefs.edit()
                .putString(KEY_PROFILE_NAME, (args["profileName"] as? String) ?: "")
                .putString(KEY_THEME_MODE, (args["themeMode"] as? String) ?: "system")
                .putString(KEY_MED_LABEL, (args["medLabel"] as? String) ?: "Obat Berikutnya")
                .putString(
                    KEY_MED_VALUE,
                    (args["medValue"] as? String) ?: "Belum ada jadwal obat aktif"
                )
                .putBoolean(KEY_MED_HAS_DUE, (args["hasDueMed"] as? Boolean) ?: false)
                .putBoolean(KEY_MED_ALL_DONE, (args["allDone"] as? Boolean) ?: false)
                .putInt(KEY_MED_SCHEDULE_ID, (args["scheduleId"] as? Number)?.toInt() ?: -1)
                .putString(KEY_MED_SCHEDULED_TIME, (args["scheduledTime"] as? String) ?: "")
                .putString(KEY_MED_DATE_KEY, (args["dateKey"] as? String) ?: "")
                .putInt(KEY_TOTAL_SLOTS, (args["totalSlots"] as? Number)?.toInt() ?: 0)
                .putInt(KEY_TAKEN_COUNT, (args["takenCount"] as? Number)?.toInt() ?: 0)
                .putString(KEY_REMAINING_SLOTS, slotsJson.toString())
                .putString(KEY_BP_VALUE, (args["bpValue"] as? String) ?: "-")
                .putString(KEY_BP_STATUS, (args["bpStatus"] as? String) ?: "")
                .putString(KEY_BP_STATUS_LEVEL, (args["bpStatusLevel"] as? String) ?: "")
                .putString(KEY_BS_VALUE, (args["bsValue"] as? String) ?: "-")
                .putString(KEY_BS_STATUS, (args["bsStatus"] as? String) ?: "")
                .putString(KEY_BS_STATUS_LEVEL, (args["bsStatusLevel"] as? String) ?: "")
                .apply()
            refreshAllWidgets(context)
        }

        fun updateThemeModeAndRefresh(context: Context, themeMode: String) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit().putString(KEY_THEME_MODE, themeMode).apply()
            refreshAllWidgets(context)
        }

        fun consumePendingToggles(context: Context): List<Map<String, Any>> {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val raw = prefs.getString(KEY_PENDING_TOGGLES, null) ?: return emptyList()
            prefs.edit().remove(KEY_PENDING_TOGGLES).apply()
            val out = mutableListOf<Map<String, Any>>()
            try {
                val arr = JSONArray(raw)
                for (i in 0 until arr.length()) {
                    val obj = arr.optJSONObject(i) ?: continue
                    out.add(
                        mapOf(
                            "scheduleId" to obj.optInt("scheduleId", -1),
                            "scheduledTime" to obj.optString("scheduledTime", ""),
                            "dateKey" to obj.optString("dateKey", ""),
                            "takenAtMs" to obj.optLong("takenAtMs", System.currentTimeMillis())
                        )
                    )
                }
            } catch (_: Exception) {}
            return out
        }

        fun refreshAllWidgets(context: Context) {
            val mgr = AppWidgetManager.getInstance(context)
            val comp = ComponentName(context, CatatSehatWidgetProvider::class.java)
            val ids = mgr.getAppWidgetIds(comp)
            for (id in ids) {
                updateSingleWidget(context, mgr, id)
            }
        }

        private fun isDarkMode(context: Context, themeMode: String): Boolean {
            return when (themeMode) {
                "dark" -> true
                "light" -> false
                else -> {
                    val mask = context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK
                    mask == Configuration.UI_MODE_NIGHT_YES
                }
            }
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
                "high" -> if (dark) {
                    R.drawable.widget_status_high_dark to Color.parseColor("#FCA5A5")
                } else {
                    R.drawable.widget_status_high_light to Color.parseColor("#B91C1C")
                }
                "warn" -> if (dark) {
                    R.drawable.widget_status_warn_dark to Color.parseColor("#FCD34D")
                } else {
                    R.drawable.widget_status_warn_light to Color.parseColor("#B45309")
                }
                else -> if (dark) {
                    R.drawable.widget_status_ok_dark to Color.parseColor("#86EFAC")
                } else {
                    R.drawable.widget_status_ok_light to Color.parseColor("#15803D")
                }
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
            val themeMode = prefs.getString(KEY_THEME_MODE, "system") ?: "system"
            val dark = isDarkMode(context, themeMode)
            val views = RemoteViews(context.packageName, R.layout.catat_sehat_widget)

            // Apply theme surfaces & colors
            views.setInt(
                R.id.widget_root,
                "setBackgroundResource",
                if (dark) R.drawable.widget_bg_dark else R.drawable.widget_bg_light
            )
            views.setInt(
                R.id.widget_header_bar,
                "setBackgroundResource",
                if (dark) R.drawable.widget_header_dark else R.drawable.widget_header_light
            )
            views.setInt(
                R.id.widget_divider,
                "setBackgroundColor",
                Color.parseColor(if (dark) "#243248" else "#E2E8F0")
            )
            views.setInt(
                R.id.widget_med_take_btn,
                "setBackgroundResource",
                if (dark) R.drawable.widget_btn_dark else R.drawable.widget_btn_light
            )
            views.setTextColor(
                R.id.widget_med_take_btn,
                Color.parseColor(if (dark) "#7DD3FC" else "#0E7490")
            )

            val primaryText = Color.parseColor(if (dark) "#F8FAFC" else "#0F172A")
            val mutedText = Color.parseColor(if (dark) "#94A3B8" else "#64748B")
            val allDone = prefs.getBoolean(KEY_MED_ALL_DONE, false)
            val kickerColor = if (allDone) {
                Color.parseColor(if (dark) "#4ADE80" else "#15803D")
            } else {
                Color.parseColor(if (dark) "#38BDF8" else "#0E7490")
            }

            views.setTextColor(R.id.widget_med_label, kickerColor)
            views.setTextColor(R.id.widget_med_value, primaryText)
            views.setTextColor(R.id.widget_bp_label, mutedText)
            views.setTextColor(R.id.widget_bp_value, primaryText)
            views.setTextColor(R.id.widget_bs_label, mutedText)
            views.setTextColor(R.id.widget_bs_value, primaryText)

            val profileName = prefs.getString(KEY_PROFILE_NAME, "") ?: ""
            val headerTitle = if (profileName.isNotBlank()) "Catat Sehat • $profileName" else "Catat Sehat"
            views.setTextViewText(R.id.widget_app_title, headerTitle)

            val totalSlots = prefs.getInt(KEY_TOTAL_SLOTS, 0)
            val takenCount = prefs.getInt(KEY_TAKEN_COUNT, 0)
            val progressText = when {
                totalSlots <= 0 -> "Belum ada jadwal"
                takenCount >= totalSlots -> "$takenCount/$totalSlots selesai"
                else -> "$takenCount/$totalSlots obat"
            }
            views.setTextViewText(R.id.widget_progress_badge, progressText)

            views.setTextViewText(
                R.id.widget_med_label,
                prefs.getString(KEY_MED_LABEL, "Obat Berikutnya") ?: "Obat Berikutnya"
            )
            views.setTextViewText(
                R.id.widget_med_value,
                prefs.getString(KEY_MED_VALUE, "Belum ada jadwal obat aktif")
                    ?: "Belum ada jadwal obat aktif"
            )
            views.setTextViewText(
                R.id.widget_bp_value,
                prefs.getString(KEY_BP_VALUE, "-") ?: "-"
            )
            views.setTextViewText(
                R.id.widget_bs_value,
                prefs.getString(KEY_BS_VALUE, "-") ?: "-"
            )

            applyStatusBadge(
                views,
                R.id.widget_bp_status,
                prefs.getString(KEY_BP_STATUS, "") ?: "",
                prefs.getString(KEY_BP_STATUS_LEVEL, "") ?: "",
                dark
            )
            applyStatusBadge(
                views,
                R.id.widget_bs_status,
                prefs.getString(KEY_BS_STATUS, "") ?: "",
                prefs.getString(KEY_BS_STATUS_LEVEL, "") ?: "",
                dark
            )

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val openPi = PendingIntent.getActivity(
                context,
                1001,
                launchIntent,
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
                    context,
                    1002,
                    takeIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                views.setOnClickPendingIntent(R.id.widget_med_take_btn, takePi)
            } else {
                views.setViewVisibility(R.id.widget_med_take_btn, View.GONE)
            }

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (id in appWidgetIds) {
            updateSingleWidget(context, appWidgetManager, id)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_MARK_MED_TAKEN) {
            val schedId = intent.getIntExtra(KEY_MED_SCHEDULE_ID, -1)
            val schedTime = intent.getStringExtra(KEY_MED_SCHEDULED_TIME) ?: ""
            val dateKey = intent.getStringExtra(KEY_MED_DATE_KEY) ?: ""
            if (schedId > 0 && schedTime.isNotEmpty() && dateKey.isNotEmpty()) {
                val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                val existing = prefs.getString(KEY_PENDING_TOGGLES, null)
                val arr = try {
                    if (existing != null) JSONArray(existing) else JSONArray()
                } catch (_: Exception) {
                    JSONArray()
                }
                val obj = JSONObject().apply {
                    put("scheduleId", schedId)
                    put("scheduledTime", schedTime)
                    put("dateKey", dateKey)
                    put("takenAtMs", System.currentTimeMillis())
                }
                arr.put(obj)

                // Advance immediately to the next remaining slot for today
                val rawSlots = prefs.getString(KEY_REMAINING_SLOTS, null)
                val nextSlots = JSONArray()
                var removedOne = false
                if (rawSlots != null) {
                    try {
                        val currentArr = JSONArray(rawSlots)
                        for (i in 0 until currentArr.length()) {
                            val s = currentArr.optJSONObject(i) ?: continue
                            if (!removedOne &&
                                s.optInt("scheduleId", -1) == schedId &&
                                s.optString("scheduledTime", "") == schedTime
                            ) {
                                removedOne = true
                                continue
                            }
                            nextSlots.put(s)
                        }
                    } catch (_: Exception) {}
                }

                val totalSlots = prefs.getInt(KEY_TOTAL_SLOTS, 0)
                val newTaken = (prefs.getInt(KEY_TAKEN_COUNT, 0) + 1)
                    .coerceAtMost(if (totalSlots > 0) totalSlots else 999)

                val editor = prefs.edit()
                    .putString(KEY_PENDING_TOGGLES, arr.toString())
                    .putString(KEY_REMAINING_SLOTS, nextSlots.toString())
                    .putInt(KEY_TAKEN_COUNT, newTaken)

                if (nextSlots.length() > 0) {
                    val next = nextSlots.getJSONObject(0)
                    val nextId = next.optInt("scheduleId", -1)
                    val nextTime = next.optString("scheduledTime", "")
                    val nextTitle = next.optString("title", "")
                    editor
                        .putBoolean(KEY_MED_HAS_DUE, true)
                        .putBoolean(KEY_MED_ALL_DONE, false)
                        .putInt(KEY_MED_SCHEDULE_ID, nextId)
                        .putString(KEY_MED_SCHEDULED_TIME, nextTime)
                        .putString(KEY_MED_LABEL, "Obat Berikutnya • $nextTime")
                        .putString(KEY_MED_VALUE, nextTitle)
                } else {
                    editor
                        .putBoolean(KEY_MED_HAS_DUE, false)
                        .putBoolean(KEY_MED_ALL_DONE, true)
                        .putInt(KEY_MED_SCHEDULE_ID, -1)
                        .putString(KEY_MED_SCHEDULED_TIME, "")
                        .putString(KEY_MED_LABEL, "✓ Obat Rutin Hari Ini")
                        .putString(
                            KEY_MED_VALUE,
                            if (totalSlots > 0) "Semua dosis selesai ($newTaken/$totalSlots)"
                            else "Obat $schedTime sudah dicentang"
                        )
                }

                editor.apply()
                refreshAllWidgets(context)
            }
        }
    }
}
