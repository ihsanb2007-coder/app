package com.focushq.focus_hq

import android.accessibilityservice.AccessibilityService
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import android.widget.Toast
import java.util.Calendar

/**
 * Policy-compliant AccessibilityService for user-authorized app detection,
 * warning overlays, daily UsageStats quota enforcement, browser domain blocking,
 * and YouTube Shorts / Instagram Reels detection.
 * Runs 100% locally in memory; no screen text leaves the device.
 */
class FocusAccessibilityService : AccessibilityService() {

    private var lastTriggerMs = 0L
    private var lastToastPkg = ""
    private var lastToastMs = 0L

    private val emergencyPackages = setOf(
        "com.android.dialer",
        "com.google.android.dialer",
        "com.android.emergency",
        "com.focushq.focus_hq",
        "com.android.systemui",
        "com.android.settings"
    )

    private val monitoredSocialPackages = mapOf(
        "com.google.android.youtube" to "YouTube",
        "com.instagram.android" to "Instagram",
        "com.zhiliaoapp.musically" to "TikTok",
        "com.twitter.android" to "X"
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

        // 1. Whole-app block check
        if (blockedPackages.contains(pkg)) {
            showBlockScreen(
                title = "${monitoredSocialPackages[pkg] ?: pkg} Blocked",
                message = "This app is currently blocked by your FOCUS HQ profile."
            )
            return
        }

        // 2. Daily UsageStats quota enforcement
        val dailyLimitMinutes = prefs.getInt("limit_$pkg", -1)
        if (dailyLimitMinutes > 0) {
            val usedMinutes = getTodayUsageMinutes(pkg)
            if (usedMinutes >= dailyLimitMinutes) {
                showBlockScreen(
                    title = "Daily Limit Reached",
                    message = "You used ${monitoredSocialPackages[pkg] ?: pkg} for $usedMinutes min (limit: $dailyLimitMinutes min/day)."
                )
                return
            }
        }

        // 3. Gentle warning toast when opening monitored apps with an active limit or Reels guard
        if (event.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED &&
            monitoredSocialPackages.containsKey(pkg)
        ) {
            val now = System.currentTimeMillis()
            if (pkg != lastToastPkg || now - lastToastMs > 15_000L) {
                lastToastPkg = pkg
                lastToastMs = now
                val appName = monitoredSocialPackages[pkg] ?: pkg
                val limitNote = if (dailyLimitMinutes > 0) " (Limit: ${dailyLimitMinutes}m/day)" else ""
                val reelsNote = if (reelsBlockedPackages.contains(pkg)) " • Reels/Shorts Guard ON" else ""
                Toast.makeText(
                    applicationContext,
                    "FOCUS HQ: $appName detected$limitNote$reelsNote",
                    Toast.LENGTH_SHORT
                ).show()
            }
        }

        val root = rootInActiveWindow ?: return

        // 4. Browser domain blocking
        val urlBarId = browserUrlBarIds[pkg]
        if (urlBarId != null && deniedDomains.isNotEmpty()) {
            val urlNodes = root.findAccessibilityNodeInfosByViewId(urlBarId)
            val currentUrl = urlNodes.firstOrNull()?.text?.toString()?.lowercase() ?: ""
            if (currentUrl.isNotEmpty() && deniedDomains.any { currentUrl.contains(it.lowercase()) }) {
                performGlobalAction(GLOBAL_ACTION_BACK)
                showBlockScreen(
                    title = "Website Blocked",
                    message = "FOCUS HQ blocked access to a restricted domain."
                )
                return
            }
        }

        // 5. YouTube Shorts / Instagram Reels / TikTok feed detection
        if (reelsBlockedPackages.contains(pkg) && isShortFormFeedVisible(pkg, root, event)) {
            performGlobalAction(GLOBAL_ACTION_BACK)
            showBlockScreen(
                title = "${monitoredSocialPackages[pkg] ?: "Short-Form"} Feed Blocked",
                message = "FOCUS HQ detected ${if (pkg.contains("youtube")) "YouTube Shorts" else "Reels"} and stepped back to protect your focus."
            )
        }
    }

    private fun showBlockScreen(title: String, message: String) {
        val now = System.currentTimeMillis()
        if (now - lastTriggerMs < 1500L) return
        lastTriggerMs = now

        val intent = Intent(this, BlockOverlayActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            putExtra("title", title)
            putExtra("message", message)
        }
        startActivity(intent)
    }

    private fun getTodayUsageMinutes(pkg: String): Int {
        val usm = getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager ?: return 0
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
        ) ?: return 0
        val totalMs = stats.filter { it.packageName == pkg }.sumOf { it.totalTimeInForeground }
        return (totalMs / 60_000L).toInt()
    }

    private fun isShortFormFeedVisible(
        pkg: String,
        root: AccessibilityNodeInfo,
        event: AccessibilityEvent
    ): Boolean {
        // Check if user tapped a Shorts / Reels tab or button directly
        val eventText = event.text.joinToString(" ").lowercase()
        val eventDesc = event.contentDescription?.toString()?.lowercase() ?: ""
        if (pkg == "com.google.android.youtube" &&
            (eventText.contains("shorts") || eventDesc.contains("shorts"))
        ) {
            return true
        }
        if (pkg == "com.instagram.android" &&
            (eventText.contains("reels") || eventDesc.contains("reels"))
        ) {
            return true
        }

        // Check active player view IDs
        val viewIds = when (pkg) {
            "com.google.android.youtube" -> listOf(
                "com.google.android.youtube:id/reel_recycler",
                "com.google.android.youtube:id/reel_player_page_container",
                "com.google.android.youtube:id/reel_watch_fragment_root"
            )
            "com.instagram.android" -> listOf(
                "com.instagram.android:id/clips_viewer_view_pager"
            )
            else -> emptyList()
        }
        if (viewIds.any { root.findAccessibilityNodeInfosByViewId(it).isNotEmpty() }) {
            return true
        }

        return false
    }

    override fun onInterrupt() {
        // No-op
    }
}
