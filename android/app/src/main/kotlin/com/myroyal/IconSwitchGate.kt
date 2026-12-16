package com.myroyal

/**
 * Decides whether MainActivity.onStop may switch the launcher icon.
 *
 * Switching closes the task that was opened from the old icon, so the next
 * tap restarts the app from splash. We only switch when that loses nothing:
 * - Dart has reported a "safe" screen (Home tab with nothing on top, or
 *   splash/login/onboarding) via [onScreenSafetyChanged]. Until it does, we
 *   don't switch.
 * - No picker, camera or other screen opened for a result is pending.
 * The next qualifying trip to the background applies the switch.
 */
class IconSwitchGate {
    private var pendingResults = 0
    private var screenSafe = false

    fun onScreenSafetyChanged(safe: Boolean) {
        screenSafe = safe
    }

    fun onStartForResult() {
        pendingResults++
    }

    fun onResult() {
        if (pendingResults > 0) pendingResults--
    }

    fun shouldApplyOnStop(isChangingConfigurations: Boolean): Boolean =
        screenSafe && !isChangingConfigurations && pendingResults == 0
}
