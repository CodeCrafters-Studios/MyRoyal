package com.myroyal

import android.app.NotificationChannel
import android.app.NotificationManager
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createNotificationChannel()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Festive launcher icon: Dart says which icon it wants; we apply it in onStop.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "myroyal/app_icon")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setDesiredIcon" -> {
                        val key = call.argument<String>("key")
                        if (key == null) {
                            result.error("bad_args", "key is required", null)
                        } else {
                            AppIconController.setDesired(applicationContext, key)
                            result.success(null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onStop() {
        super.onStop()
        if (!isChangingConfigurations) {
            AppIconController.applyIfNeeded(applicationContext)
        }
    }

    // Keep in sync with pushNotificationChannel in
    // lib/base/initialization/firebase_messaging_callbacks.dart and
    // default_notification_channel_id in AndroidManifest.xml.
    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val notificationManager: NotificationManager =
                getSystemService(NOTIFICATION_SERVICE) as NotificationManager

            // Channel settings can't change after creation, so drop the old
            // channel (created without explicit sound/vibration).
            notificationManager.deleteNotificationChannel("high_importance_channel")

            val audioAttributes = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()

            val channel = NotificationChannel(
                "push_notifications_channel",
                "Push Notifications",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Notifications with sound and vibration."
                setSound(
                    RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION),
                    audioAttributes
                )
                enableVibration(true)
                vibrationPattern = longArrayOf(0, 400, 200, 400)
            }
            notificationManager.createNotificationChannel(channel)
        }
    }
}
