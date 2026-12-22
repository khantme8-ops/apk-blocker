package com.khant.apkblocker

import android.app.Activity
import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.view.Gravity
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView

class LockActivity : Activity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val pkg = intent.getStringExtra("package") ?: ""
        val used = intent.getLongExtra("used", 0L)
        val limit = intent.getLongExtra("limit", 0L)
        val sleep = intent.getBooleanExtra("sleep", false)
        val label = try {
            val pm = packageManager
            pm.getApplicationLabel(pm.getApplicationInfo(pkg, 0)).toString()
        } catch (e: Exception) {
            pkg
        }

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(Color.WHITE)
            setPadding(64, 64, 64, 64)
        }

        val badge = TextView(this).apply {
            text = if (sleep) "SLEEP MODE" else "TIME'S UP"
            textSize = 13f
            setTextColor(Color.parseColor("#0284C7"))
            setTypeface(typeface, Typeface.BOLD)
            letterSpacing = 0.15f
            gravity = Gravity.CENTER
            val bg = GradientDrawable()
            bg.shape = GradientDrawable.RECTANGLE
            bg.cornerRadius = 40f
            bg.setColor(Color.parseColor("#E0F2FE"))
            background = bg
            setPadding(36, 16, 36, 16)
        }
        root.addView(badge)

        val title = TextView(this).apply {
            text = "$label is locked"
            textSize = 26f
            setTextColor(Color.parseColor("#0F172A"))
            setTypeface(typeface, Typeface.BOLD)
            gravity = Gravity.CENTER
            setPadding(0, 40, 0, 0)
        }
        root.addView(title)

        val msg = TextView(this).apply {
            text = if (sleep) {
                "This app is paused during your sleep schedule.\nYour rest comes first."
            } else {
                "You have used today's limit of ${formatDuration(limit)}.\nUsed: ${formatDuration(used)}"
            }
            textSize = 16f
            setTextColor(Color.parseColor("#475569"))
            gravity = Gravity.CENTER
            setLineSpacing(6f, 1f)
            setPadding(0, 24, 0, 0)
        }
        root.addView(msg)

        val hint = TextView(this).apply {
            text = if (sleep) {
                "Social apps will be available again when Sleep Mode ends."
            } else {
                "Come back tomorrow, or raise the limit in APK Blocker."
            }
            textSize = 14f
            setTextColor(Color.parseColor("#94A3B8"))
            gravity = Gravity.CENTER
            setPadding(0, 16, 0, 0)
        }
        root.addView(hint)

        val closeBtn = Button(this).apply {
            text = "Close app"
            textSize = 16f
            setTextColor(Color.WHITE)
            setTypeface(typeface, Typeface.BOLD)
            val bg = GradientDrawable()
            bg.shape = GradientDrawable.RECTANGLE
            bg.cornerRadius = 28f
            bg.setColor(Color.parseColor("#0EA5E9"))
            background = bg
            setPadding(48, 28, 48, 28)
            setOnClickListener { goHome() }
        }
        val lp = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            LinearLayout.LayoutParams.WRAP_CONTENT
        )
        lp.topMargin = 56
        root.addView(closeBtn, lp)

        val openBtn = Button(this).apply {
            text = "Open APK Blocker"
            textSize = 15f
            setTextColor(Color.parseColor("#0284C7"))
            background = null
            setOnClickListener {
                val i = Intent(this@LockActivity, MainActivity::class.java)
                i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                startActivity(i)
                finish()
            }
        }
        val lp2 = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            LinearLayout.LayoutParams.WRAP_CONTENT
        )
        lp2.topMargin = 8
        root.addView(openBtn, lp2)

        setContentView(root)
    }

    private fun goHome() {
        val home = Intent(Intent.ACTION_MAIN).apply {
            addCategory(Intent.CATEGORY_HOME)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK
        }
        startActivity(home)
        finish()
    }

    override fun onBackPressed() {
        goHome()
    }

    private fun formatDuration(seconds: Long): String {
        val h = seconds / 3600
        val m = (seconds % 3600) / 60
        return if (h > 0) "${h}h ${m}m" else "${m}m"
    }
}
