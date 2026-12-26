package com.focushq.focus_hq

import android.app.AppOpsManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Process
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.net.HttpURLConnection
import java.net.URL

class MainActivity : FlutterActivity() {
    private val channelName = "com.focushq.app/wellbeing"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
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
                        result.success(true)
                    }
                    "openPermissionSettings" -> {
                        val type = call.argument<String>("permissionType")
                        val action = when (type) {
                            "usage" -> Settings.ACTION_USAGE_ACCESS_SETTINGS
                            "accessibility" -> Settings.ACTION_ACCESSIBILITY_SETTINGS
                            "notification" -> Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS
                            else -> Settings.ACTION_SETTINGS
                        }
                        startActivity(Intent(action).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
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
                    else -> result.notImplemented()
                }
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

        Thread {
            try {
                val url = URL(urlStr)
                val conn = url.openConnection() as HttpURLConnection
                conn.instanceFollowRedirects = true
                conn.connectTimeout = 15000
                conn.readTimeout = 30000
                conn.connect()

                val outFile = File(cacheDir, "focushq-update.apk")
                conn.inputStream.use { input ->
                    outFile.outputStream().use { output ->
                        input.copyTo(output)
                    }
                }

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
}
