package com.focushq.focus_hq

import android.accessibilityservice.AccessibilityService
import android.app.usage.UsageStatsManager
import android.content.Context
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import java.util.Calendar

/**
 * Policy-compliant AccessibilityService for user-authorized app blocking,
 * daily UsageStats quota enforcement, browser domain blocking, and Reels/Shorts blocking.
 * Runs 100% locally in memory; no screen text leaves the device.
 */
class FocusAccessibilityService : AccessibilityService() {

    private val emergencyPackages = setOf(
        "com.android.dialer",
        "com.google.android.dialer",
        "com.android.emergency",
        "com.focushq.focus_hq"
    )

    private val browserUrlBarIds = mapOf(
        "com.android.chrome" to "com.android.chrome:id/url_bar",
        "com.brave.browser" to "com.brave.browser:id/url_bar",
        "com.microsoft.emmx" to "com.microsoft.emmx:id/url_bar",
        "org.mozilla.firefox" to "org.mozilla.firefox:id/mozac_browser_toolbar_url_view"
    )

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        val pkg = event?.packageName?.toString() ?: return
        if (emergencyPackages.contains(pkg)) return

        val prefs = getSharedPreferences("focushq_rules", Context.MODE_PRIVATE)
        val blockedPackages = prefs.getStringSet("blocked_packages", emptySet()) ?: emptySet()
        val reelsBlockedPackages = prefs.getStringSet("reels_blocked_packages", emptySet()) ?: emptySet()
        val deniedDomains = prefs.getStringSet("denied_domains", emptySet()) ?: emptySet()

        if (blockedPackages.contains(pkg)) {
            performGlobalAction(GLOBAL_ACTION_HOME)
            return
        }

        // Enforce daily app time limits using UsageStatsManager
        val dailyLimitMinutes = prefs.getInt("limit_$pkg", -1)
        if (dailyLimitMinutes > 0 && isDailyQuotaExceeded(pkg, dailyLimitMinutes)) {
            performGlobalAction(GLOBAL_ACTION_HOME)
            return
        }

        val root = rootInActiveWindow ?: return

        val urlBarId = browserUrlBarIds[pkg]
        if (urlBarId != null && deniedDomains.isNotEmpty()) {
            val urlNodes = root.findAccessibilityNodeInfosByViewId(urlBarId)
            val currentUrl = urlNodes.firstOrNull()?.text?.toString()?.lowercase() ?: ""
            if (currentUrl.isNotEmpty() && deniedDomains.any { currentUrl.contains(it.lowercase()) }) {
                performGlobalAction(GLOBAL_ACTION_BACK)
                return
            }
        }

        if (reelsBlockedPackages.contains(pkg) && isShortFormFeedVisible(pkg, root)) {
            performGlobalAction(GLOBAL_ACTION_BACK)
        }
    }

    private fun isDailyQuotaExceeded(pkg: String, limitMinutes: Int): Boolean {
        val usm = getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager ?: return false
        val cal = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val stats = usm.queryUsageStats(
            UsageStatsManager.INTERVAL_DAILY,
            cal.timeInMillis,
            System.currentTimeMillis()
        ) ?: return false

        val totalMs = stats.filter { it.packageName == pkg }.sumOf { it.totalTimeInForeground }
        return totalMs >= limitMinutes * 60_000L
    }

    private fun isShortFormFeedVisible(pkg: String, root: AccessibilityNodeInfo): Boolean {
        val viewIds = when (pkg) {
            "com.google.android.youtube" -> listOf(
                "com.google.android.youtube:id/reel_recycler",
                "com.google.android.youtube:id/reel_player_page_container"
            )
            "com.instagram.android" -> listOf(
                "com.instagram.android:id/clips_viewer_view_pager"
            )
            else -> emptyList()
        }
        if (viewIds.any { root.findAccessibilityNodeInfosByViewId(it).isNotEmpty() }) {
            return true
        }

        val markers = when (pkg) {
            "com.google.android.youtube" -> listOf("Shorts")
            "com.instagram.android" -> listOf("Reels")
            "com.zhiliaoapp.musically" -> listOf("For You")
            else -> emptyList()
        }
        return markers.any { marker ->
            root.findAccessibilityNodeInfosByText(marker).isNotEmpty()
        }
    }

    override fun onInterrupt() {
        // No-op
    }
}
