package com.myroyal

/**
 * Decides whether MainActivity.onStop may switch the launcher icon.
 *
 * onStop also fires when the app opens a picker, camera or other screen for
 * a result. Switching the launcher entry mid-flow risks some launchers
 * closing the task and losing that result, so we wait until every pending
 * result is back; the next real trip to the background applies the switch.
 */
class IconSwitchGate {
    private var pendingResults = 0

    fun onStartForResult() {
        pendingResults++
    }

    fun onResult() {
        if (pendingResults > 0) pendingResults--
    }

    fun shouldApplyOnStop(isChangingConfigurations: Boolean): Boolean =
        !isChangingConfigurations && pendingResults == 0
}
