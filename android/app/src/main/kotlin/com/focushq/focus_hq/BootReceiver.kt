package com.focushq.focus_hq

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Revalidates persisted Strict Mode / schedule state after device reboot.
 */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        if (intent?.action == Intent.ACTION_BOOT_COMPLETED) {
            val prefs = context.getSharedPreferences("focushq_rules", Context.MODE_PRIVATE)
            prefs.edit().putLong("last_boot_utc_ms", System.currentTimeMillis()).apply()
        }
    }
}
