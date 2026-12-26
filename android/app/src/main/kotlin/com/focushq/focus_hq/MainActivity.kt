package com.focushq.focus_hq

import android.content.Intent
import android.net.Uri
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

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
                                "platformName" to "Android (Sideload Build)",
                                "usageAccessGranted" to false,
                                "accessibilityOrScreenTimeGranted" to false,
                                "overlayOrShieldSupported" to false,
                                "notificationTriageSupported" to false,
                                "notificationTriageGranted" to false,
                                "reelsFeedBlockingSupported" to false,
                            )
                        )
                    }
                    "applyBlockingRules" -> {
                        result.success(true)
                    }
                    "openPermissionSettings" -> {
                        startActivity(
                            Intent(Settings.ACTION_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        )
                        result.success(null)
                    }
                    "downloadAndInstallApk" -> {
                        val urlStr = call.argument<String>("url")
                        if (urlStr.isNullOrBlank()) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(urlStr))
                            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
