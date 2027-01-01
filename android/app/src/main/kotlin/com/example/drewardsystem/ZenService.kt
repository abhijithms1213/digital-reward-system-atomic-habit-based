package com.example.drewardsystem

import android.accessibilityservice.AccessibilityService
import android.view.accessibility.AccessibilityEvent

class ZenService : AccessibilityService() {
    override fun onAccessibilityEvent(event: AccessibilityEvent) {
        if (event.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) return
        val prefs = getSharedPreferences("zen", MODE_PRIVATE)
        val packages = prefs.getStringSet("packages", emptySet()) ?: emptySet()
        if (packages.contains(event.packageName?.toString()) &&
            prefs.getBoolean("enabled", false) &&
            System.currentTimeMillis() < prefs.getLong("end", 0L)) {
            performGlobalAction(GLOBAL_ACTION_HOME)
        }
    }

    override fun onInterrupt() {}
}
