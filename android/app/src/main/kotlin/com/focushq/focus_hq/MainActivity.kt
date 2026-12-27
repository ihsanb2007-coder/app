package com.focushq.focus_hq

import android.app.AppOpsManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.admin.DevicePolicyManager
import android.app.usage.UsageStatsManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.os.Process
import android.provider.Settings
import androidx.core.app.NotificationCompat
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import java.util.Calendar

class MainActivity : FlutterActivity() {
    private val channelName = "com.focushq.app/wellbeing"
    private val progressChannelName = "com.focushq.app/update_progress"
    private var progressSink: EventChannel.EventSink? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, progressChannelName)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    progressSink = events
                }

                override fun onCancel(arguments: Any?) {
                    progressSink = null
                }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "checkPermissions" -> {
                        result.success(
                            mapOf(
                                "platformName" to "Android",
                                "usageAccessGranted" to hasUsageStatsPermission(),
                                "accessibilityOrScreenTimeGranted" to isAccessibilityEnabled(),
                                "overlayOrShieldSupported" to true,
                                "overlayGranted" to hasOverlayPermission(),
                                "batteryOptimizationExempt" to isBatteryOptimizationExempt(),
                                "deviceAdminEnabled" to isDeviceAdminEnabled(),
                                "notificationTriageSupported" to true,
                                "notificationTriageGranted" to isNotificationListenerEnabled(),
                                "reelsFeedBlockingSupported" to true,
                            )
                        )
                    }
                    "applyBlockingRules" -> {
                        val prefs = getSharedPreferences("focushq_rules", Context.MODE_PRIVATE)
                        val blocked = call.argument<List<String>>("blockedPackages") ?: emptyList()
                        val reelsBlocked = call.argument<List<String>>("reelsBlockedPackages") ?: emptyList()
                        val deniedDomains = call.argument<List<String>>("deniedDomains") ?: emptyList()
                        val dailyLimits = call.argument<Map<String, Int>>("dailyLimits") ?: emptyMap()
                        val strictMode = call.argument<Boolean>("strictMode") ?: false

                        val editor = prefs.edit()
                        editor.putStringSet("blocked_packages", blocked.toSet())
                        editor.putStringSet("reels_blocked_packages", reelsBlocked.toSet())
                        editor.putStringSet("denied_domains", deniedDomains.toSet())
                        editor.putBoolean("strict_mode", strictMode)
                        for ((pkg, limit) in dailyLimits) {
                            editor.putInt("limit_$pkg", limit)
                        }
                        editor.apply()

                        val guardIntent = Intent(this, FocusGuardService::class.java)
                        if (strictMode) {
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                startForegroundService(guardIntent)
                            } else {
                                startService(guardIntent)
                            }
                        } else {
                            stopService(guardIntent)
                        }
                        result.success(true)
                    }
                    "openPermissionSettings" -> {
                        when (call.argument<String>("permissionType")) {
                            "usage" -> startActivity(
                                Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            )
                            "accessibility" -> startActivity(
                                Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            )
                            "overlay" -> {
                                val intent = Intent(
                                    Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                    Uri.parse("package:$packageName")
                                ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                startActivity(intent)
                            }
                            "battery" -> {
                                val intent = Intent(
                                    Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                                    Uri.parse("package:$packageName")
                                ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                startActivity(intent)
                            }
                            "device_admin" -> {
                                val adminComponent = ComponentName(this, FocusDeviceAdminReceiver::class.java)
                                val intent = Intent(DevicePolicyManager.ACTION_ADD_DEVICE_ADMIN).apply {
                                    putExtra(DevicePolicyManager.EXTRA_DEVICE_ADMIN, adminComponent)
                                    putExtra(
                                        DevicePolicyManager.EXTRA_ADD_EXPLANATION,
                                        "Protects FOCUS HQ from being uninstalled during Strict Mode."
                                    )
                                }
                                startActivity(intent)
                            }
                            "notification" -> startActivity(
                                Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            )
                            else -> startActivity(
                                Intent(Settings.ACTION_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            )
                        }
                        result.success(null)
                    }
                    "downloadAndInstallApk" -> {
                        val urlStr = call.argument<String>("url")
                        if (urlStr.isNullOrBlank()) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        downloadAndInstall(urlStr, result)
                    }
                    "getRealAppUsage" -> {
                        result.success(queryTodayAppUsage())
                    }
                    "getInstalledApps" -> {
                        result.success(queryInstalledLauncherApps())
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun emitProgress(progress: Int, downloadedBytes: Long, totalBytes: Long, status: String) {
        runOnUiThread {
            progressSink?.success(
                mapOf(
                    "progress" to progress,
                    "downloadedBytes" to downloadedBytes,
                    "totalBytes" to totalBytes,
                    "status" to status,
                )
            )
        }
    }

    private fun downloadAndInstall(urlStr: String, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && !packageManager.canRequestPackageInstalls()) {
            val intent = Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:$packageName")
            ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
            result.success(false)
            return
        }

        val notifManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val channelId = "focushq_updates"
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                channelId,
                "App Updates",
                NotificationManager.IMPORTANCE_LOW
            )
            notifManager.createNotificationChannel(channel)
        }

        Thread {
            try {
                emitProgress(0, 0L, 0L, "downloading")
                val url = URL(urlStr)
                val conn = url.openConnection() as HttpURLConnection
                conn.instanceFollowRedirects = true
                conn.connectTimeout = 15000
                conn.readTimeout = 60000
                conn.connect()

                val totalBytes = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                    conn.contentLengthLong
                } else {
                    conn.contentLength.toLong()
                }

                val outFile = File(cacheDir, "focushq-update.apk")
                val buffer = ByteArray(16 * 1024)
                var downloaded = 0L
                var lastPct = -1

                conn.inputStream.use { input ->
                    outFile.outputStream().use { output ->
                        while (true) {
                            val read = input.read(buffer)
                            if (read == -1) break
                            output.write(buffer, 0, read)
                            downloaded += read
                            val pct = if (totalBytes > 0) ((downloaded * 100) / totalBytes).toInt().coerceIn(0, 100) else 0
                            if (pct != lastPct) {
                                lastPct = pct
                                emitProgress(pct, downloaded, totalBytes, "downloading")
                                val notif = NotificationCompat.Builder(this, channelId)
                                    .setSmallIcon(android.R.drawable.stat_sys_download)
                                    .setContentTitle("Downloading FOCUS HQ Update")
                                    .setContentText("$pct% complete")
                                    .setProgress(100, pct, totalBytes <= 0)
                                    .setOngoing(true)
                                    .build()
                                notifManager.notify(4001, notif)
                            }
                        }
                    }
                }

                notifManager.cancel(4001)
                emitProgress(100, downloaded, totalBytes, "installing")

                val apkUri = FileProvider.getUriForFile(
                    this,
                    "$packageName.fileprovider",
                    outFile
                )
                val installIntent = Intent(Intent.ACTION_VIEW).apply {
                    setDataAndType(apkUri, "application/vnd.android.package-archive")
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                runOnUiThread {
                    startActivity(installIntent)
                    result.success(true)
                }
            } catch (_: Exception) {
                notifManager.cancel(4001)
                emitProgress(0, 0L, 0L, "error")
                runOnUiThread { result.success(false) }
            }
        }.start()
    }

    private fun hasUsageStatsPermission(): Boolean {
        val appOps = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = appOps.unsafeCheckOpNoThrow(
            AppOpsManager.OPSTR_GET_USAGE_STATS,
            Process.myUid(),
            packageName
        )
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun isAccessibilityEnabled(): Boolean {
        val enabled = Settings.Secure.getString(
            contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
        ) ?: return false
        return enabled.contains(packageName)
    }

    private fun isNotificationListenerEnabled(): Boolean {
        val enabled = Settings.Secure.getString(
            contentResolver,
            "enabled_notification_listeners"
        ) ?: return false
        return enabled.contains(packageName)
    }

    private fun hasOverlayPermission(): Boolean {
        return Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(this)
    }

    private fun isBatteryOptimizationExempt(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return false
        return pm.isIgnoringBatteryOptimizations(packageName)
    }

    private fun isDeviceAdminEnabled(): Boolean {
        val dpm = getSystemService(Context.DEVICE_POLICY_SERVICE) as? DevicePolicyManager ?: return false
        val adminComponent = ComponentName(this, FocusDeviceAdminReceiver::class.java)
        return dpm.isAdminActive(adminComponent)
    }

    private fun queryTodayAppUsage(): List<Map<String, Any>> {
        if (!hasUsageStatsPermission()) return emptyList()
        val usm = getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager ?: return emptyList()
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
        ) ?: return emptyList()

        val pm = packageManager
        val aggregated = mutableMapOf<String, Long>()
        for (s in stats) {
            if (s.totalTimeInForeground >= 60_000L && s.packageName != packageName) {
                aggregated[s.packageName] = (aggregated[s.packageName] ?: 0L) + s.totalTimeInForeground
            }
        }

        return aggregated.entries
            .sortedByDescending { it.value }
            .take(25)
            .map { (pkg, ms) ->
                val label = try {
                    val info = pm.getApplicationInfo(pkg, 0)
                    pm.getApplicationLabel(info).toString()
                } catch (_: Exception) {
                    pkg
                }
                mapOf(
                    "packageName" to pkg,
                    "displayName" to label,
                    "usageMinutes" to (ms / 60_000L).toInt(),
                )
            }
    }

    private fun queryInstalledLauncherApps(): List<Map<String, String>> {
        val pm = packageManager
        val intent = Intent(Intent.ACTION_MAIN, null).apply {
            addCategory(Intent.CATEGORY_LAUNCHER)
        }
        val resolved = pm.queryIntentActivities(intent, 0)
        return resolved
            .mapNotNull { ri ->
                val pkg = ri.activityInfo?.packageName ?: return@mapNotNull null
                if (pkg == packageName) return@mapNotNull null
                val label = ri.loadLabel(pm).toString()
                mapOf("packageName" to pkg, "displayName" to label)
            }
            .distinctBy { it["packageName"] }
            .sortedBy { it["displayName"]?.lowercase() }
            .take(60)
    }
}
