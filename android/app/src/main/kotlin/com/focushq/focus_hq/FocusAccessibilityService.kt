package com.focushq.focus_hq

import android.accessibilityservice.AccessibilityService
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.os.Build
import android.provider.Settings
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import android.widget.Toast
import java.util.Calendar

/**
 * Policy-compliant AccessibilityService for user-authorized app blocking,
 * daily UsageStats quota enforcement, browser domain blocking, Reels/Shorts blocking,
 * and System Alert Window full-screen overlays.
 * Runs 100% locally in memory; no screen text leaves the device.
 */
class FocusAccessibilityService : AccessibilityService() {

    private var lastTriggerMs = 0L
    private var lastToastPkg = ""
    private var lastToastMs = 0L
    private var overlayView: View? = null

    private val emergencyPackages = setOf(
        "com.android.dialer",
        "com.google.android.dialer",
        "com.android.emergency",
        "com.focushq.focus_hq",
        "com.android.systemui"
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
        val strictMode = prefs.getBoolean("strict_mode", false)

        // Strict Mode guard: warn/block Settings uninstall/force-stop screen for FOCUS HQ
        if (strictMode && pkg == "com.android.settings") {
            val root = rootInActiveWindow
            if (root != null &&
                root.findAccessibilityNodeInfosByText("FOCUS HQ").isNotEmpty() &&
                (root.findAccessibilityNodeInfosByText("Uninstall").isNotEmpty() ||
                    root.findAccessibilityNodeInfosByText("Force stop").isNotEmpty())
            ) {
                performGlobalAction(GLOBAL_ACTION_HOME)
                showBlockScreen(
                    title = "Strict Mode Active",
                    message = "FOCUS HQ cannot be stopped or uninstalled while a Strict Mode session is active."
                )
                return
            }
        }

        if (pkg == "com.android.settings") return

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

        // 3. Gentle warning toast when opening monitored apps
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

        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(this)) {
            showSystemOverlay(title, message)
        } else {
            val intent = Intent(this, BlockOverlayActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                putExtra("title", title)
                putExtra("message", message)
            }
            startActivity(intent)
        }
    }

    private fun showSystemOverlay(titleText: String, messageText: String) {
        removeOverlay()
        val wm = getSystemService(Context.WINDOW_SERVICE) as WindowManager
        val overlayType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            overlayType,
            WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                WindowManager.LayoutParams.FLAG_WATCH_OUTSIDE_TOUCH,
            PixelFormat.TRANSLUCENT
        )

        val container = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(Color.parseColor("#F50B0F19"))
            setPadding(64, 64, 64, 64)
        }

        val badge = TextView(this).apply {
            text = "FOCUS HQ • SYSTEM OVERLAY"
            setTextColor(Color.parseColor("#818CF8"))
            textSize = 13f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
        }

        val title = TextView(this).apply {
            text = titleText
            setTextColor(Color.WHITE)
            textSize = 24f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(0, 24, 0, 16)
        }

        val message = TextView(this).apply {
            text = messageText
            setTextColor(Color.parseColor("#D1D5DB"))
            textSize = 15f
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, 48)
        }

        val backBtn = Button(this).apply {
            text = "Return to Focus"
            setBackgroundColor(Color.parseColor("#4F46E5"))
            setTextColor(Color.WHITE)
            setPadding(48, 24, 48, 24)
            setOnClickListener {
                removeOverlay()
                performGlobalAction(GLOBAL_ACTION_HOME)
            }
        }

        container.addView(badge)
        container.addView(title)
        container.addView(message)
        container.addView(backBtn)

        try {
            wm.addView(container, params)
            overlayView = container
        } catch (_: Exception) {
            // Fallback to Activity if WindowManager rejects
            val intent = Intent(this, BlockOverlayActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                putExtra("title", titleText)
                putExtra("message", messageText)
            }
            startActivity(intent)
        }
    }

    private fun removeOverlay() {
        val view = overlayView ?: return
        try {
            val wm = getSystemService(Context.WINDOW_SERVICE) as WindowManager
            wm.removeView(view)
        } catch (_: Exception) {
        } finally {
            overlayView = null
        }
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
        return viewIds.any { root.findAccessibilityNodeInfosByViewId(it).isNotEmpty() }
    }

    override fun onDestroy() {
        removeOverlay()
        super.onDestroy()
    }

    override fun onInterrupt() {
        removeOverlay()
    }
}
