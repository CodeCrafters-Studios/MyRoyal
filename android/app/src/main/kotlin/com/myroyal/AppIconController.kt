package com.myroyal

import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import android.util.Log

/**
 * Switches the launcher icon between the `activity-alias` entries in
 * AndroidManifest.xml. Flutter only records the wanted icon
 * ([setDesired]); [applyIfNeeded] runs from MainActivity.onStop so the
 * switch never happens while the user is in the app (some launchers close
 * the app or drop its shortcut when the enabled launcher entry changes).
 *
 * Keys mirror FestiveIconKey in lib/base/festive/festive_config.dart.
 * Alias names are permanent once shipped.
 */
object AppIconController {
    private const val TAG = "AppIcon"
    private const val PREFS = "festive_icon"
    private const val KEY_DESIRED = "desired"
    private const val DEFAULT_KEY = "default"

    val aliasByKey: Map<String, String> = mapOf(
        DEFAULT_KEY to "com.myroyal.LauncherDefault",
        "tahun_baru" to "com.myroyal.LauncherTahunBaru",
        "imlek" to "com.myroyal.LauncherImlek",
        "lebaran" to "com.myroyal.LauncherLebaran",
        "hut_ri" to "com.myroyal.LauncherHutRi",
        "natal" to "com.myroyal.LauncherNatal",
    )

    private val defaultAlias = aliasByKey.getValue(DEFAULT_KEY)

    fun setDesired(context: Context, key: String) {
        val alias = aliasByKey[key] ?: defaultAlias
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_DESIRED, alias)
            .apply()
    }

    fun applyIfNeeded(context: Context) {
        try {
            val desired = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .getString(KEY_DESIRED, null) ?: return
            if (desired !in aliasByKey.values) return

            val pm = context.packageManager
            val enabled = aliasByKey.values.filter { isEnabled(pm, context, it) }
            if (enabled == listOf(desired)) return

            // Enable the new entry before disabling the old one, so the app
            // never has zero launcher entries.
            setState(pm, context, desired, PackageManager.COMPONENT_ENABLED_STATE_ENABLED)
            aliasByKey.values.filter { it != desired }.forEach {
                setState(pm, context, it, PackageManager.COMPONENT_ENABLED_STATE_DISABLED)
            }
            Log.i(TAG, "launcher icon -> $desired")
        } catch (e: Exception) {
            Log.w(TAG, "icon switch failed", e)
        }
    }

    private fun isEnabled(pm: PackageManager, context: Context, alias: String): Boolean =
        when (pm.getComponentEnabledSetting(ComponentName(context, alias))) {
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED -> true
            PackageManager.COMPONENT_ENABLED_STATE_DEFAULT -> alias == defaultAlias
            else -> false
        }

    private fun setState(pm: PackageManager, context: Context, alias: String, state: Int) {
        val component = ComponentName(context, alias)
        if (pm.getComponentEnabledSetting(component) == state) return
        pm.setComponentEnabledSetting(component, state, PackageManager.DONT_KILL_APP)
    }
}
