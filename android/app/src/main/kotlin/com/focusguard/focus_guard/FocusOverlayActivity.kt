package com.focusguard.focus_guard

import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.os.CountDownTimer
import android.os.Handler
import android.os.Looper
import android.view.View
import android.view.WindowManager
import android.widget.TextView

/**
 * The fullscreen Liquid Glass wall raised over a blocked app.
 *
 * Same material as the Flutter screens: the window itself is blurred on
 * Android 12+ (everything behind it, i.e. the blocked app), a translucent dark
 * scrim with two drifting-looking blobs sits on top, and the message lives in
 * a glass card with a specular sheen along its top edge.
 */
class FocusOverlayActivity : Activity() {

    private val store: BlockingStore by lazy { BlockingStore(this) }
    private val handler = Handler(Looper.getMainLooper())

    private lateinit var unlockButton: TextView
    private var countdown: CountDownTimer? = null

    /**
     * The session can end, or the emergency unlock can be granted, while this
     * wall is up: both mean the overlay should get out of the way.
     */
    private val sessionWatch = object : Runnable {
        override fun run() {
            if (!store.focusEnabled || store.isEmergencyUnlocked()) {
                finish()
                return
            }
            handler.postDelayed(this, WATCH_INTERVAL_MS)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        goFullscreen()
        applyBackdropBlur()
        setContentView(R.layout.activity_overlay)

        unlockButton = findViewById(R.id.overlay_unlock)
        unlockButton.text = getString(
            R.string.overlay_emergency_unlock_minutes,
            waitMinutes()
        )
        val blocked = intent.getStringExtra(EXTRA_BLOCKED_PACKAGE)

        findViewById<TextView>(R.id.overlay_message).text =
            getString(R.string.overlay_message, appLabel(blocked))

        findViewById<View>(R.id.overlay_back).setOnClickListener { goHome() }
        unlockButton.setOnClickListener { startEmergencyCountdown() }

        handler.postDelayed(sessionWatch, WATCH_INTERVAL_MS)
    }

    override fun onDestroy() {
        countdown?.cancel()
        countdown = null
        handler.removeCallbacks(sessionWatch)
        super.onDestroy()
    }

    /** Back is not an escape hatch: it goes home like "Wapas Jao". */
    @Suppress("DEPRECATION")
    override fun onBackPressed() {
        goHome()
    }

    /** The delay chosen in Settings › Emergency unlock, in minutes. */
    private fun waitMinutes(): Int = store.emergencyWaitMinutes

    private fun startEmergencyCountdown() {
        if (countdown != null) {
            return
        }
        unlockButton.isEnabled = false
        val waitMs = waitMinutes() * 60_000L
        countdown = object : CountDownTimer(waitMs, 1_000L) {
            override fun onTick(millisUntilFinished: Long) {
                val seconds = (millisUntilFinished / 1_000L).toInt()
                unlockButton.text = getString(
                    R.string.overlay_emergency_waiting,
                    seconds / 60,
                    seconds % 60
                )
            }

            override fun onFinish() {
                store.grantEmergencyUnlock(EMERGENCY_GRACE_MINUTES)
                finish()
            }
        }.start()
    }

    private fun goHome() {
        val home = Intent(Intent.ACTION_MAIN)
            .addCategory(Intent.CATEGORY_HOME)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        startActivity(home)
        finish()
    }

    @Suppress("DEPRECATION")
    private fun goFullscreen() {
        window.decorView.systemUiVisibility =
            View.SYSTEM_UI_FLAG_LAYOUT_STABLE or
                View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN or
                View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION or
                View.SYSTEM_UI_FLAG_FULLSCREEN or
                View.SYSTEM_UI_FLAG_HIDE_NAVIGATION or
                View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
    }

    /**
     * Real backdrop blur where the platform supports it. Below Android 12 the
     * translucent scrim still reads as glass, it simply is not blurred.
     */
    @Suppress("DEPRECATION")
    private fun applyBackdropBlur() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            return
        }
        try {
            window.addFlags(WindowManager.LayoutParams.FLAG_BLUR_BEHIND)
            window.setBackgroundBlurRadius(BLUR_RADIUS)
        } catch (error: Exception) {
            // Not fatal: the gradient scrim under the card does the job.
        }
    }

    private fun appLabel(blockedPackage: String?): String {
        if (blockedPackage.isNullOrEmpty()) {
            return getString(R.string.overlay_default_app)
        }
        return try {
            val info = packageManager.getApplicationInfo(blockedPackage, 0)
            packageManager.getApplicationLabel(info).toString()
        } catch (error: PackageManager.NameNotFoundException) {
            blockedPackage
        }
    }

    companion object {
        const val EXTRA_BLOCKED_PACKAGE = "extra_blocked_package"
        private const val BLUR_RADIUS = 64
        private const val EMERGENCY_GRACE_MINUTES = 5
        private const val WATCH_INTERVAL_MS = 1_000L
    }
}
