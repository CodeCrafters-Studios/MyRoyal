package com.myroyal

import android.app.NotificationChannel
import android.content.Intent
import android.content.IntentSender
import android.app.NotificationManager
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterFragmentActivity() {
    private val iconSwitchGate = IconSwitchGate()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createNotificationChannel()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Festive launcher icon: Dart says which icon it wants and whether the
        // current screen is safe to leave on; we apply it in onStop.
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
                    "setSwitchAllowed" -> {
                        iconSwitchGate.onScreenSafetyChanged(call.argument<Boolean>("allowed") == true)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onStop() {
        super.onStop()
        if (iconSwitchGate.shouldApplyOnStop(isChangingConfigurations)) {
            AppIconController.applyIfNeeded(applicationContext)
        }
    }

    // A picker/camera opened for a result also stops this activity; hold the
    // icon switch until the result is back (see IconSwitchGate).
    // requestCode < 0 is a plain startActivity, which expects no result.
    @Deprecated("Tracks pending results for IconSwitchGate")
    override fun startActivityForResult(intent: Intent, requestCode: Int, options: Bundle?) {
        if (requestCode >= 0) iconSwitchGate.onStartForResult()
        super.startActivityForResult(intent, requestCode, options)
    }

    @Deprecated("Tracks pending results for IconSwitchGate")
    override fun startIntentSenderForResult(
        intent: IntentSender,
        requestCode: Int,
        fillInIntent: Intent?,
        flagsMask: Int,
        flagsValues: Int,
        extraFlags: Int,
        options: Bundle?
    ) {
        if (requestCode >= 0) iconSwitchGate.onStartForResult()
        super.startIntentSenderForResult(
            intent, requestCode, fillInIntent, flagsMask, flagsValues, extraFlags, options
        )
    }

    @Deprecated("Tracks pending results for IconSwitchGate")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        iconSwitchGate.onResult()
        super.onActivityResult(requestCode, resultCode, data)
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
