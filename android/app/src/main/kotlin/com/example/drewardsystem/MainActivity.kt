package com.example.drewardsystem

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import java.io.ByteArrayOutputStream
import android.provider.Settings
import android.view.accessibility.AccessibilityManager
import android.accessibilityservice.AccessibilityServiceInfo

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, "habit/zen/icons", io.flutter.plugin.common.StandardMethodCodec.INSTANCE,
            messenger.makeBackgroundTaskQueue()).setMethodCallHandler { call, result ->
            if (call.method != "icon") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val bytes = runCatching {
                val icon = packageManager.getApplicationIcon(call.arguments as String).mutate()
                val bitmap = Bitmap.createBitmap(108, 108, Bitmap.Config.ARGB_8888)
                icon.setBounds(0, 0, bitmap.width, bitmap.height)
                icon.draw(Canvas(bitmap))
                ByteArrayOutputStream().use { output ->
                    bitmap.compress(Bitmap.CompressFormat.PNG, 100, output)
                    output.toByteArray()
                }
            }.getOrNull()
            result.success(bytes)
        }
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
                            .filter { it.activityInfo.packageName != packageName }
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
