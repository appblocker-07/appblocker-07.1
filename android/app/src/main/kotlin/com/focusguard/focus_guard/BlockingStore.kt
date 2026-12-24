package com.focusguard.focus_guard

import android.content.Context

/**
 * The native half of the blocklist.
 *
 * Hive lives inside the Flutter isolate and is a binary format only Dart can
 * read, so the accessibility service cannot open it. Instead Flutter mirrors
 * the packages that are actually in effect here (see
 * `lib/services/blocking_sync.dart`) whenever Focus Mode or the blocklist
 * changes. SharedPreferences keeps that copy alive even after the Flutter
 * process has been killed, which is exactly when blocking matters most.
 */
class BlockingStore(context: Context) {

    private val prefs = context.applicationContext
        .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    /** Whether a focus session is running right now. */
    var focusEnabled: Boolean
        get() = prefs.getBoolean(KEY_FOCUS_ENABLED, false)
        set(value) {
            prefs.edit().putBoolean(KEY_FOCUS_ENABLED, value).apply()
        }

    /** The Android packages the current profile holds back. */
    var blockedPackages: Set<String>
        get() = prefs.getStringSet(KEY_BLOCKED_PACKAGES, emptySet())?.toSet() ?: emptySet()
        set(value) {
            prefs.edit().putStringSet(KEY_BLOCKED_PACKAGES, value.toSet()).apply()
        }

    /** How long the emergency unlock makes the user wait, in minutes. */
    var emergencyWaitMinutes: Int
        get() = prefs.getInt(KEY_EMERGENCY_WAIT, 2).coerceIn(1, 15)
        set(value) {
            prefs.edit().putInt(KEY_EMERGENCY_WAIT, value.coerceIn(1, 15)).apply()
        }

    /** Wall clock time until which the emergency unlock lasts. */
    fun emergencyUnlockUntil(): Long = prefs.getLong(KEY_EMERGENCY_UNTIL, 0L)

    fun isEmergencyUnlocked(): Boolean = emergencyUnlockUntil() > System.currentTimeMillis()

    fun grantEmergencyUnlock(minutes: Int) {
        val until = System.currentTimeMillis() + minutes * 60_000L
        prefs.edit().putLong(KEY_EMERGENCY_UNTIL, until).apply()
    }

    fun clearEmergencyUnlock() {
        prefs.edit().remove(KEY_EMERGENCY_UNTIL).apply()
    }

    companion object {
        private const val PREFS_NAME = "focus_guard_blocking"
        private const val KEY_FOCUS_ENABLED = "focus_enabled"
        private const val KEY_BLOCKED_PACKAGES = "blocked_packages"
        private const val KEY_EMERGENCY_UNTIL = "emergency_unlock_until"
        private const val KEY_EMERGENCY_WAIT = "emergency_wait_minutes"
    }
}
