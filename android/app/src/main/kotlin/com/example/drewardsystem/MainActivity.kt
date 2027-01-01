package com.example.drewardsystem

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.content.Intent
import android.provider.Settings
import android.view.accessibility.AccessibilityManager
import android.accessibilityservice.AccessibilityServiceInfo

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val prefs = getSharedPreferences("zen", MODE_PRIVATE)
        val manager = getSystemService(ACCESSIBILITY_SERVICE) as AccessibilityManager
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "habit/zen")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "status", "enable" -> {
                        val granted = manager.getEnabledAccessibilityServiceList(
                            AccessibilityServiceInfo.FEEDBACK_ALL_MASK
                        ).any { it.resolveInfo.serviceInfo.name == ZenService::class.java.name }
                        if (call.method == "enable") {
                            prefs.edit().putBoolean("enabled", true).apply()
                            if (!granted) startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                        }
                        result.success(granted && prefs.getBoolean("enabled", false))
                    }
                    "disable" -> {
                        prefs.edit().putBoolean("enabled", false).remove("end").apply()
                        result.success(null)
                    }
                    "deadline" -> {
                        prefs.edit().putLong("end", (call.arguments as? Number)?.toLong() ?: 0L).apply()
                        result.success(null)
                    }
                    "packages" -> {
                        val values = (call.arguments as? List<*>)?.filterIsInstance<String>()?.toSet() ?: emptySet()
                        prefs.edit().putStringSet("packages", values).apply()
                        result.success(null)
                    }
                    "installedApps" -> {
                        val launcher = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
                        val apps = packageManager.queryIntentActivities(launcher, 0)
                            .map { mapOf("label" to it.loadLabel(packageManager).toString(), "package" to it.activityInfo.packageName) }
                            .distinctBy { it["package"] }
                            .sortedBy { it["label"].toString().lowercase() }
                        result.success(apps)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
