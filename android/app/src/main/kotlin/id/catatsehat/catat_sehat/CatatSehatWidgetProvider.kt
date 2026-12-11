package id.catatsehat.catat_sehat

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject

class CatatSehatWidgetProvider : AppWidgetProvider() {

    companion object {
        const val PREFS_NAME = "catat_sehat_widget_prefs"
        const val ACTION_MARK_MED_TAKEN = "id.catatsehat.ACTION_MARK_MED_TAKEN"

        const val KEY_PROFILE_NAME = "profile_name"
        const val KEY_MED_LABEL = "med_label"
        const val KEY_MED_VALUE = "med_value"
        const val KEY_MED_HAS_DUE = "med_has_due"
        const val KEY_MED_SCHEDULE_ID = "med_schedule_id"
        const val KEY_MED_SCHEDULED_TIME = "med_scheduled_time"
        const val KEY_MED_DATE_KEY = "med_date_key"
        const val KEY_BP_VALUE = "bp_value"
        const val KEY_BS_VALUE = "bs_value"
        const val KEY_PENDING_TOGGLES = "pending_med_toggles"

        fun saveSnapshotAndRefresh(context: Context, args: Map<*, *>) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit()
                .putString(KEY_PROFILE_NAME, (args["profileName"] as? String) ?: "")
                .putString(KEY_MED_LABEL, (args["medLabel"] as? String) ?: "Obat Berikutnya")
                .putString(
                    KEY_MED_VALUE,
                    (args["medValue"] as? String) ?: "Belum ada jadwal obat aktif"
                )
                .putBoolean(KEY_MED_HAS_DUE, (args["hasDueMed"] as? Boolean) ?: false)
                .putInt(KEY_MED_SCHEDULE_ID, (args["scheduleId"] as? Number)?.toInt() ?: -1)
                .putString(KEY_MED_SCHEDULED_TIME, (args["scheduledTime"] as? String) ?: "")
                .putString(KEY_MED_DATE_KEY, (args["dateKey"] as? String) ?: "")
                .putString(KEY_BP_VALUE, (args["bpValue"] as? String) ?: "-")
                .putString(KEY_BS_VALUE, (args["bsValue"] as? String) ?: "-")
                .apply()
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

        private fun updateSingleWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val views = RemoteViews(context.packageName, R.layout.catat_sehat_widget)

            views.setTextViewText(
                R.id.widget_profile_name,
                prefs.getString(KEY_PROFILE_NAME, "") ?: ""
            )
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
                prefs.edit()
                    .putString(KEY_PENDING_TOGGLES, arr.toString())
                    .putBoolean(KEY_MED_HAS_DUE, false)
                    .putString(KEY_MED_LABEL, "Tercatat dari Widget")
                    .putString(KEY_MED_VALUE, "Obat $schedTime sudah dicentang")
                    .apply()
                refreshAllWidgets(context)
            }
        }
    }
}
