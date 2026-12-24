package com.focusguard.focus_guard

import android.Manifest
import android.app.AppOpsManager
import android.app.NotificationManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Process
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * The `focusguard/blocking` channel.
 *
 * Dart calls `syncBlocking` whenever Focus Mode or the effective blocklist
 * changes, `checkPermissions` when the permission screen needs the truth, and
 * one of the `open…Settings` helpers behind each glass button.
 */
object BlockingChannel {

    const val CHANNEL_NAME = "focusguard/blocking"

    fun attach(context: Context, messenger: BinaryMessenger) {
        val appContext: Context = context.applicationContext
        val store = BlockingStore(appContext)

        MethodChannel(messenger, CHANNEL_NAME).setMethodCallHandler { call, result ->
            when (call.method) {
                "isSupported" -> result.success(true)

                "checkPermissions" -> result.success(permissions(appContext))

                "syncBlocking" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    val packages = call.argument<List<String>>("packages")
                        .orEmpty()
                        .filter { it.isNotBlank() }
                    val waitMinutes = call.argument<Int>("emergencyWaitMinutes") ?: 2
                    store.focusEnabled = enabled
                    store.blockedPackages = packages.toSet()
                    store.emergencyWaitMinutes = waitMinutes
                    result.success(null)
                }

                "openAccessibilitySettings" -> {
                    open(appContext, Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                    result.success(null)
                }

                "openUsageAccessSettings" -> {
                    open(appContext, Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
                    result.success(null)
                }

                "openOverlaySettings" -> {
                    open(
                        appContext,
                        Intent(
                            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            Uri.parse("package:" + appContext.packageName)
                        )
                    )
                    result.success(null)
                }

                "openNotificationSettings" -> {
                    open(appContext, notificationSettingsIntent(appContext))
                    result.success(null)
                }

                else -> result.notImplemented()
            }
        }
    }

    /** The four states the Flutter permission screen renders. */
    private fun permissions(context: Context): Map<String, Boolean> = mapOf(
        "accessibility" to isAccessibilityEnabled(context),
        "usageAccess" to hasUsageAccess(context),
        "overlay" to Settings.canDrawOverlays(context),
        "notifications" to notificationsEnabled(context)
    )

    /** Whether [FocusAccessibilityService] is ticked in the system settings. */
    private fun isAccessibilityEnabled(context: Context): Boolean {
        val enabled = Settings.Secure.getString(
            context.contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
        ) ?: return false

        for (entry in enabled.split(':')) {
            val component = ComponentName.unflattenFromString(entry) ?: continue
            if (component.packageName == context.packageName &&
                component.className == FocusAccessibilityService::class.java.name
            ) {
                return true
            }
        }
        return false
    }

    /** Usage Access, granted by the user in a system screen. */
    @Suppress("DEPRECATION")
    private fun hasUsageAccess(context: Context): Boolean {
        val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as? AppOpsManager
            ?: return false
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                context.packageName
            )
        } else {
            appOps.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                context.packageName
            )
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    /** Whether the blocker may post its foreground notification. */
    private fun notificationsEnabled(context: Context): Boolean {
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            ?: return false
        if (!manager.areNotificationsEnabled()) {
            return false
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            return context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
                PackageManager.PERMISSION_GRANTED
        }
        return true
    }

    private fun open(context: Context, intent: Intent) {
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            context.startActivity(intent)
        } catch (error: Exception) {
            // A few OEM builds hide or rename a settings screen. Falling back
            // to the app's own page still lets the user grant the permission.
            try {
                context.startActivity(appDetailsIntent(context))
            } catch (ignored: Exception) {
                // Nothing else to try; the permission screen simply stays red.
            }
        }
    }

    private fun appDetailsIntent(context: Context): Intent =
        Intent(
            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
            Uri.parse("package:" + context.packageName)
        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)

    private fun notificationSettingsIntent(context: Context): Intent =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                .putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
        } else {
            appDetailsIntent(context)
        }
}
