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
        val sleep = readSleepSchedule()
        val sleepBlocked = isSleepBlocked(pkg, sleep)
        if (limitMinutes <= 0 && !sleepBlocked) return

        val usedSeconds = if (sleepBlocked) 0L else todayUsageSeconds(pkg)
        val limitSeconds = limitMinutes * 60L
        if (!sleepBlocked && usedSeconds < limitSeconds) return

        val now = System.currentTimeMillis()
        if (pkg == lastBlockedPkg && now - lastBlockedAt < 1500L) return
        lastBlockedPkg = pkg
        lastBlockedAt = now

        val intent = Intent(this, LockActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            putExtra("package", pkg)
            putExtra("used", usedSeconds)
            putExtra("limit", limitSeconds)
            putExtra("sleep", sleepBlocked)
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

    private fun readSleepSchedule(): JSONObject {
        val prefs = getSharedPreferences("apk_blocker", Context.MODE_PRIVATE)
        val raw = prefs.getString("sleep_schedule", "{}") ?: "{}"
        return try {
            JSONObject(raw)
        } catch (e: Exception) {
            JSONObject()
        }
    }

    private fun isSleepBlocked(pkg: String, schedule: JSONObject): Boolean {
        if (!schedule.optBoolean("enabled", false)) return false
        val apps = schedule.optJSONArray("packages") ?: return false
        var selected = false
        for (i in 0 until apps.length()) {
            if (apps.optString(i) == pkg) {
                selected = true
                break
            }
        }
        if (!selected) return false

        val start = schedule.optInt("startMinutes", 22 * 60)
        val end = schedule.optInt("endMinutes", 6 * 60)
        val now = Calendar.getInstance()
        val minute = now.get(Calendar.HOUR_OF_DAY) * 60 + now.get(Calendar.MINUTE)
        return if (start < end) minute >= start && minute < end
        else minute >= start || minute < end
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
