package com.focushq.focus_hq

import android.app.admin.DeviceAdminReceiver
import android.content.Context
import android.content.Intent
import android.widget.Toast

/**
 * DeviceAdminReceiver to prevent accidental uninstallation during Strict Mode.
 * Users can deactivate Device Admin from Settings when no Strict Mode session is active.
 */
class FocusDeviceAdminReceiver : DeviceAdminReceiver() {
    override fun onEnabled(context: Context, intent: Intent) {
        Toast.makeText(context, "FOCUS HQ Strict Uninstall Protection enabled", Toast.LENGTH_SHORT).show()
    }

    override fun onDisableRequested(context: Context, intent: Intent): CharSequence {
        val prefs = context.getSharedPreferences("focushq_rules", Context.MODE_PRIVATE)
        val strictMode = prefs.getBoolean("strict_mode", false)
        return if (strictMode) {
            "Strict Mode is currently active in FOCUS HQ. Deactivating Device Admin will interrupt your locked focus session."
        } else {
            "Deactivating FOCUS HQ uninstall protection."
        }
    }

    override fun onDisabled(context: Context, intent: Intent) {
        Toast.makeText(context, "FOCUS HQ Device Admin disabled", Toast.LENGTH_SHORT).show()
    }
}
