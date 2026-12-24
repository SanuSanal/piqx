package com.piqx.piqx

import android.Manifest
import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import androidx.core.app.NotificationChannelCompat
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import org.json.JSONObject

/**
 * Match reminders: a notification [LEAD_MS] before the start. Each one is an alarm, with a copy
 * kept on the device because Android forgets alarms on a restart or a force stop.
 */
object Reminders {
    private const val PREFS = "piqx_reminders"
    private const val CHANNEL = "match_reminders"
    private const val LEAD_MS = 10 * 60_000L

    /** Later than this after the start, a reminder is dropped instead of shown. */
    private const val STALE_MS = 15 * 60_000L

    private fun prefs(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    /** Match id to start time (ms since epoch) of every reminder still to come. */
    fun all(context: Context): Map<String, Long> =
        prefs(context).all.mapNotNull { (id, json) -> parse(json)?.let { id to it.getLong("start") } }.toMap()

    fun set(context: Context, id: String, title: String, league: String, start: Long) {
        val json = JSONObject().put("title", title).put("league", league).put("start", start)
        prefs(context).edit().putString(id, json.toString()).commit()
        schedule(context, id, start)
    }

    fun cancel(context: Context, id: String) {
        prefs(context).edit().remove(id).commit()
        context.getSystemService(AlarmManager::class.java).cancel(alarmIntent(context, id))
    }

    /** Sets every alarm again and drops reminders whose match is long under way. */
    fun rescheduleAll(context: Context) {
        val now = System.currentTimeMillis()
        for ((id, start) in all(context)) {
            if (now > start + STALE_MS) cancel(context, id) else schedule(context, id, start)
        }
    }

    /** Shows the reminder for [id], if it is still wanted, and forgets it. */
    fun fire(context: Context, id: String) {
        val reminder = parse(prefs(context).all[id]) ?: return
        cancel(context, id)
        val left = reminder.getLong("start") - System.currentTimeMillis()
        if (left < -STALE_MS || !canNotify(context)) return

        // Worked out now, not when it was set: the alarm can be late.
        val minutes = Math.round(left / 60_000.0)
        val whenText = when {
            minutes > 1 -> "Starts in $minutes minutes"
            minutes == 1L -> "Starts in 1 minute"
            else -> "Starting now"
        }
        val manager = NotificationManagerCompat.from(context)
        manager.createNotificationChannel(
            NotificationChannelCompat.Builder(CHANNEL, NotificationManagerCompat.IMPORTANCE_HIGH)
                .setName("Match reminders")
                .setDescription("Tells you when a match you set a reminder for is about to start")
                .build()
        )
        val open = PendingIntent.getActivity(
            context,
            0,
            // The launcher's own intent, so a running app comes forward as it was.
            context.packageManager.getLaunchIntentForPackage(context.packageName),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val notification = NotificationCompat.Builder(context, CHANNEL)
            .setSmallIcon(R.drawable.ic_notification)
            .setColor(ContextCompat.getColor(context, R.color.notification_accent))
            .setContentTitle(reminder.getString("title"))
            .setContentText("$whenText • ${reminder.getString("league")}")
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setContentIntent(open)
            .setAutoCancel(true)
            .build()
        try {
            manager.notify(id, 0, notification)
        } catch (_: SecurityException) {
            // Permission taken away since the check.
        }
    }

    /** False when Android would hide PiqX's notifications. */
    fun canNotify(context: Context): Boolean =
        hasPermission(context) && NotificationManagerCompat.from(context).areNotificationsEnabled()

    fun hasPermission(context: Context): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
            ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED

    private fun schedule(context: Context, id: String, start: Long) {
        val alarms = context.getSystemService(AlarmManager::class.java)
        val now = System.currentTimeMillis()
        // Inside the last ten minutes, the start itself is the next useful moment.
        val at = if (start - LEAD_MS > now) start - LEAD_MS else start
        val intent = alarmIntent(context, id)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarms.canScheduleExactAlarms()) {
            alarms.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, intent)
        } else {
            alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, intent)
        }
    }

    // The match id is in the address, so each match has its own alarm.
    private fun alarmIntent(context: Context, id: String): PendingIntent =
        PendingIntent.getBroadcast(
            context,
            0,
            Intent(context, ReminderReceiver::class.java).setData(Uri.fromParts("piqx-reminder", id, null)),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )

    private fun parse(json: Any?): JSONObject? =
        try {
            (json as? String)?.let(::JSONObject)
        } catch (_: org.json.JSONException) {
            null
        }
}

/** Shows a reminder when its alarm goes off. */
class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        intent.data?.schemeSpecificPart?.let { Reminders.fire(context, it) }
    }
}

/** Sets the alarms again after a restart or an app update. */
class ReminderRestoreReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED || intent.action == Intent.ACTION_MY_PACKAGE_REPLACED) {
            Reminders.rescheduleAll(context)
        }
    }
}
