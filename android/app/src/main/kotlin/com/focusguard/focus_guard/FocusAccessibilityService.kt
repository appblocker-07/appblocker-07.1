package com.focusguard.focus_guard

import android.accessibilityservice.AccessibilityService
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import android.view.accessibility.AccessibilityEvent

/**
 * Watches the foreground app while Focus Mode is ON.
 *
 * A one second poll through [UsageStatsManager] is the source of truth (it is
 * why Usage Access is requested); window-state accessibility events are also
 * used so the glass overlay appears the moment an app takes over instead of up
 * to a second later.
 *
 * Nothing is read from the screen: the service only needs package names.
 */
class FocusAccessibilityService : AccessibilityService() {

    private val handler = Handler(Looper.getMainLooper())
    private val store: BlockingStore by lazy { BlockingStore(this) }

    private var lastBlockedPackage: String? = null
    private var lastBlockedAt = 0L

    private val poll = object : Runnable {
        override fun run() {
            val foreground = foregroundPackage()
            if (foreground != null) {
                handleForeground(foreground)
            }
            handler.postDelayed(this, CHECK_INTERVAL_MS)
        }
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        startAsForeground()
        handler.removeCallbacks(poll)
        handler.post(poll)
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null || event.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
            return
        }
        val packageName = event.packageName?.toString() ?: return
        handleForeground(packageName)
    }

    override fun onInterrupt() {
        // The poll loop is passive; there is nothing to interrupt.
    }

    override fun onUnbind(intent: Intent?): Boolean {
        handler.removeCallbacks(poll)
        return super.onUnbind(intent)
    }

    override fun onDestroy() {
        handler.removeCallbacks(poll)
        super.onDestroy()
    }

    /** Raised for every package that reaches the front, however we learned it. */
    private fun handleForeground(foreground: String) {
        if (foreground == packageName) {
            return
        }
        if (!store.focusEnabled || store.isEmergencyUnlocked()) {
            return
        }
        if (!store.blockedPackages.contains(foreground)) {
            return
        }

        val now = SystemClock.elapsedRealtime()
        if (foreground == lastBlockedPackage && now - lastBlockedAt < OVERLAY_DEBOUNCE_MS) {
            return
        }
        lastBlockedPackage = foreground
        lastBlockedAt = now
        showOverlay(foreground)
    }

    private fun showOverlay(blockedPackage: String) {
        val intent = Intent(this, FocusOverlayActivity::class.java).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            )
            putExtra(FocusOverlayActivity.EXTRA_BLOCKED_PACKAGE, blockedPackage)
        }
        try {
            startActivity(intent)
        } catch (error: Exception) {
            // Background activity starts can be refused without overlay
            // permission; the permission screen walks the user through it.
            Log.w(TAG, "Could not raise the focus overlay", error)
        }
    }

    /**
     * The most recently used package, which is the app in front on every
     * Android version that matters here.
     */
    private fun foregroundPackage(): String? {
        val manager = getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager
            ?: return null
        val now = System.currentTimeMillis()
        val stats = manager.queryUsageStats(
            UsageStatsManager.INTERVAL_DAILY,
            now - LOOKBACK_MS,
            now
        ) ?: return null
        return stats.maxByOrNull { it.lastTimeUsed }?.packageName
    }

    /**
     * An accessibility service is already long lived, but a low-priority
     * foreground notification makes it far less likely to be frozen by an
     * aggressive battery manager.
     */
    @Suppress("DEPRECATION")
    private fun startAsForeground() {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
        if (manager == null) {
            return
        }

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                getString(R.string.blocker_notification_channel),
                NotificationManager.IMPORTANCE_LOW
            )
            channel.setShowBadge(false)
            manager.createNotificationChannel(channel)
            Notification.Builder(this, CHANNEL_ID)
        } else {
            Notification.Builder(this)
        }

        val notification = builder
            .setContentTitle(getString(R.string.blocker_notification_title))
            .setContentText(getString(R.string.blocker_notification_text))
            .setSmallIcon(R.drawable.ic_stat_guard)
            .setOngoing(true)
            .build()

        try {
            startForeground(NOTIFICATION_ID, notification)
        } catch (error: Exception) {
            // Optional nicety: polling still works without the notification.
            Log.w(TAG, "startForeground was refused", error)
        }
    }

    companion object {
        private const val TAG = "FocusBlocker"
        private const val CHECK_INTERVAL_MS = 1_000L
        private const val OVERLAY_DEBOUNCE_MS = 1_500L
        private const val LOOKBACK_MS = 10_000L
        private const val NOTIFICATION_ID = 4801
        private const val CHANNEL_ID = "focus_guard_blocker"
    }
}
