package com.myroyal

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.PowerManager

/**
 * Turns the screen on for a few seconds whenever an FCM push arrives, so the
 * notification is visible on the lock screen.
 *
 * Listens to the same broadcast as FlutterFirebaseMessagingReceiver, so it
 * runs for every push (topic or token, notification or data) even when the
 * app is in the background or closed. It does not consume the message.
 */
class PushWakeReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val powerManager = context.getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return
        if (powerManager.isInteractive) return // screen already on

        @Suppress("DEPRECATION")
        val wakeLock = powerManager.newWakeLock(
            PowerManager.SCREEN_BRIGHT_WAKE_LOCK or
                PowerManager.ACQUIRE_CAUSES_WAKEUP or
                PowerManager.ON_AFTER_RELEASE,
            "MyRoyal:PushWake"
        )
        // Released automatically after the timeout.
        wakeLock.acquire(WAKE_DURATION_MS)
    }

    companion object {
        private const val WAKE_DURATION_MS = 5_000L
    }
}
