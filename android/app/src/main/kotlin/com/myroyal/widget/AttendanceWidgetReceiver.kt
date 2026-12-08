package com.myroyal.widget

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.glance.appwidget.updateAll
import es.antonborri.home_widget.HomeWidgetGlanceWidgetReceiver
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

/**
 * Registered in AndroidManifest.xml. The Flutter side refreshes it through
 * `HomeWidget.updateWidget(qualifiedAndroidName: 'com.myroyal.widget.AttendanceWidgetReceiver')`.
 */
class AttendanceWidgetReceiver : HomeWidgetGlanceWidgetReceiver<AttendanceGlanceWidget>() {

    override val glanceAppWidget = AttendanceGlanceWidget()

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == AttendanceWidgetScheduler.ACTION_REFRESH ||
            intent.action == AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED
        ) {
            // Scheduled state change (midnight → stale, break allowance over),
            // or exact alarms just allowed: re-render and reschedule.
            val pending = goAsync()
            CoroutineScope(Dispatchers.Default).launch {
                try {
                    glanceAppWidget.updateAll(context)
                } finally {
                    pending.finish()
                }
            }
            return
        }
        super.onReceive(context, intent)
    }

    override fun onDisabled(context: Context) {
        super.onDisabled(context)
        AttendanceWidgetScheduler.schedule(context, null)
    }
}

/**
 * One alarm for the next time the widget's displayed state changes without
 * new data. A widget Chronometer cannot stop at zero, so the break countdown
 * only stays non-negative if this alarm re-renders the widget in time:
 *  - wake-up + allow-while-idle, so it is not held back while the screen is
 *    off or the device dozes (a plain RTC alarm waits for the next wake);
 *  - exact at `exactAtMs` when the app may schedule exact alarms (always
 *    before Android 12, on 12/13 by default, on 14+ once the user allows
 *    "Alarms & reminders"), otherwise inexact at `atMs` (halving steps).
 */
object AttendanceWidgetScheduler {
    const val ACTION_REFRESH = "com.myroyal.widget.action.ATTENDANCE_REFRESH"

    fun schedule(context: Context, atMs: Long?, exactAtMs: Long? = null) {
        val alarmManager = context.getSystemService(AlarmManager::class.java) ?: return
        val intent = Intent(context, AttendanceWidgetReceiver::class.java).setAction(ACTION_REFRESH)
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            0,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        if (exactAtMs != null && canScheduleExact(alarmManager)) {
            try {
                alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, exactAtMs, pendingIntent)
                return
            } catch (e: SecurityException) {
                // Permission revoked between the check and the call: fall back.
            }
        }
        val at = atMs ?: exactAtMs
        if (at == null) {
            alarmManager.cancel(pendingIntent)
        } else {
            alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pendingIntent)
        }
    }

    private fun canScheduleExact(alarmManager: AlarmManager): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarmManager.canScheduleExactAlarms()
}
