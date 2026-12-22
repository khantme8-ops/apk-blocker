package com.khant.apkblocker

import android.accessibilityservice.AccessibilityService
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.view.accessibility.AccessibilityEvent
import org.json.JSONObject
import java.util.Calendar

class BlockerAccessibilityService : AccessibilityService() {

    private var lastBlockedPkg: String? = null
    private var lastBlockedAt: Long = 0L

    override fun onServiceConnected() {
        super.onServiceConnected()
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return
        if (event.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) return
        val pkg = event.packageName?.toString() ?: return
        if (pkg == packageName) return
        if (pkg == "com.android.systemui") return

        val limits = readLimits()
        val limitMinutes = limits.optInt(pkg, 0)
        if (limitMinutes <= 0) return

        val usedSeconds = todayUsageSeconds(pkg)
        val limitSeconds = limitMinutes * 60L
        if (usedSeconds < limitSeconds) return

        val now = System.currentTimeMillis()
        if (pkg == lastBlockedPkg && now - lastBlockedAt < 1500L) return
        lastBlockedPkg = pkg
        lastBlockedAt = now

        val intent = Intent(this, LockActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            putExtra("package", pkg)
            putExtra("used", usedSeconds)
            putExtra("limit", limitSeconds)
        }
        startActivity(intent)
    }

    override fun onInterrupt() {}

    private fun readLimits(): JSONObject {
        val prefs = getSharedPreferences("apk_blocker", Context.MODE_PRIVATE)
        val raw = prefs.getString("limits", "{}") ?: "{}"
        return try {
            JSONObject(raw)
        } catch (e: Exception) {
            JSONObject()
        }
    }

    private fun todayUsageSeconds(pkg: String): Long {
        val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val cal = Calendar.getInstance()
        cal.set(Calendar.HOUR_OF_DAY, 0)
        cal.set(Calendar.MINUTE, 0)
        cal.set(Calendar.SECOND, 0)
        cal.set(Calendar.MILLISECOND, 0)
        val start = cal.timeInMillis
        val now = System.currentTimeMillis()
        val stats = usm.queryUsageStats(UsageStatsManager.INTERVAL_DAILY, start, now)
        var total = 0L
        for (s in stats) {
            if (s.packageName == pkg) total += s.totalTimeInForeground
        }
        return total / 1000L
    }
}
