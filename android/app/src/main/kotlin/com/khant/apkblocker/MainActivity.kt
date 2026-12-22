package com.khant.apkblocker

import android.app.AppOpsManager
import android.app.usage.UsageStats
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.os.Build
import android.os.Process
import android.provider.Settings
import android.util.Base64
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.Calendar

class MainActivity : FlutterActivity() {

    private val channelName = "apk_blocker/native"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "getApps" -> result.success(getApps())
                        "getUsage" -> {
                            val days = call.argument<Int>("days") ?: 7
                            result.success(getUsage(days))
                        }
                        "hasUsageAccess" -> result.success(hasUsageAccess())
                        "openUsageAccess" -> {
                            startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
                            result.success(true)
                        }
                        "isAccessibilityOn" -> result.success(isAccessibilityOn())
                        "openAccessibility" -> {
                            startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                            result.success(true)
                        }
                        "getLimits" -> result.success(getLimits())
                        "setLimits" -> {
                            val json = call.argument<String>("json") ?: "{}"
                            setLimits(json)
                            result.success(true)
                        }
                        "getSleepSchedule" -> result.success(getSleepSchedule())
                        "setSleepSchedule" -> {
                            val json = call.argument<String>("json") ?: "{}"
                            setSleepSchedule(json)
                            result.success(true)
                        }
                        "getTodayUsage" -> {
                            val pkg = call.argument<String>("package") ?: ""
                            result.success(todayUsageSeconds(pkg))
                        }
                        "getAppLabel" -> {
                            val pkg = call.argument<String>("package") ?: ""
                            result.success(labelFor(pkg))
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("ERROR", e.message, null)
                }
            }
    }

    private fun hasUsageAccess(): Boolean {
        val appOps = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(), packageName
            )
        } else {
            appOps.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(), packageName
            )
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun isAccessibilityOn(): Boolean {
        val enabled = Settings.Secure.getString(
            contentResolver, Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
        ) ?: return false
        return enabled.contains("$packageName/${BlockerAccessibilityService::class.java.name}") ||
            enabled.contains("$packageName/.BlockerAccessibilityService")
    }

    private fun getLimits(): String {
        val prefs = getSharedPreferences("apk_blocker", Context.MODE_PRIVATE)
        return prefs.getString("limits", "{}") ?: "{}"
    }

    private fun setLimits(json: String) {
        val prefs = getSharedPreferences("apk_blocker", Context.MODE_PRIVATE)
        prefs.edit().putString("limits", json).apply()
    }

    private fun getSleepSchedule(): String {
        val prefs = getSharedPreferences("apk_blocker", Context.MODE_PRIVATE)
        return prefs.getString("sleep_schedule", "{}") ?: "{}"
    }

    private fun setSleepSchedule(json: String) {
        val prefs = getSharedPreferences("apk_blocker", Context.MODE_PRIVATE)
        prefs.edit().putString("sleep_schedule", json).apply()
    }

    private fun labelFor(pkg: String): String {
        return try {
            val pm = packageManager
            pm.getApplicationLabel(pm.getApplicationInfo(pkg, 0)).toString()
        } catch (e: Exception) {
            pkg
        }
    }

    private fun getApps(): List<Map<String, Any?>> {
        val pm = packageManager
        val intent = Intent(Intent.ACTION_MAIN, null)
        intent.addCategory(Intent.CATEGORY_LAUNCHER)
        val resolved = pm.queryIntentActivities(intent, 0)
        val seen = HashSet<String>()
        val out = ArrayList<Map<String, Any?>>()
        for (ri in resolved) {
            val pkg = ri.activityInfo.packageName
            if (pkg == packageName) continue
            if (!seen.add(pkg)) continue
            val label = try {
                ri.loadLabel(pm).toString()
            } catch (e: Exception) {
                pkg
            }
            var iconB64: String? = null
            try {
                val drawable = ri.loadIcon(pm)
                iconB64 = drawableToBase64(drawable)
            } catch (e: Exception) {
                // ignore
            }
            out.add(mapOf("package" to pkg, "label" to label, "icon" to iconB64))
        }
        out.sortBy { (it["label"] as String).lowercase() }
        return out
    }

    private fun drawableToBase64(drawable: Drawable): String? {
        val bmp = when (drawable) {
            is BitmapDrawable -> drawable.bitmap
            else -> {
                val size = 96
                val b = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
                val c = Canvas(b)
                drawable.setBounds(0, 0, size, size)
                drawable.draw(c)
                b
            }
        }
        val scaled = Bitmap.createScaledBitmap(bmp, 96, 96, true)
        val baos = ByteArrayOutputStream()
        scaled.compress(Bitmap.CompressFormat.PNG, 90, baos)
        return Base64.encodeToString(baos.toByteArray(), Base64.NO_WRAP)
    }

    private fun getUsage(days: Int): Map<String, List<Long>> {
        val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val result = HashMap<String, MutableList<Long>>()
        val cal = Calendar.getInstance()
        cal.set(Calendar.HOUR_OF_DAY, 0)
        cal.set(Calendar.MINUTE, 0)
        cal.set(Calendar.SECOND, 0)
        cal.set(Calendar.MILLISECOND, 0)
        val todayStart = cal.timeInMillis
        val dayMs = 24L * 60L * 60L * 1000L

        for (d in 0 until days) {
            val end = todayStart + dayMs - d * dayMs
            val start = end - dayMs
            val stats: List<UsageStats> = usm.queryUsageStats(
                UsageStatsManager.INTERVAL_DAILY, start, end
            )
            val perPkg = HashMap<String, Long>()
            for (s in stats) {
                val t = s.totalTimeInForeground
                if (t > 0) {
                    perPkg[s.packageName] = (perPkg[s.packageName] ?: 0L) + t
                }
            }
            for ((pkg, ms) in perPkg) {
                val list = result.getOrPut(pkg) { MutableList(days) { 0L } }
                list[d] = ms / 1000L
            }
        }
        return result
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
