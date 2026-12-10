package com.hezekiahteam.euna.kiosk

import android.app.admin.DeviceAdminReceiver
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log

/**
 * Wraps Android Lock Task / Device Owner functionality for kiosk mode.
 *
 * Full kiosk requires the app to be Device Owner, which can only be set on a
 * factory-reset device (or one with no accounts) via QR provisioning or ADB:
 *
 *   adb shell dpm set-device-owner com.hezekiahteam.euna/.kiosk.EunaDeviceAdminReceiver
 *
 * Without Device Owner the app still runs as a normal app; [setKioskMode] is
 * a no-op in that case.
 */
class KioskManager(private val context: Context) {

    companion object {
        private const val TAG = "EunaKiosk"

        /**
         * Packages allowed to run during Lock Task Mode. Only EUNA itself by
         * default; the parent can extend this in a future version (e.g. the
         * system Phone app for the approved emergency-call shortcut).
         */
        private val ALLOWED_PACKAGES = arrayOf("com.hezekiahteam.euna")

        fun adminComponent(context: Context): ComponentName =
            ComponentName(context, EunaDeviceAdminReceiver::class.java)
    }

    /**
     * Returns true if this app is the Device Owner of the device.
     */
    fun isDeviceOwner(): Boolean {
        return try {
            val dpm = devicePolicyManager()
            dpm.isDeviceOwnerApp(context.packageName)
        } catch (e: Exception) {
            Log.w(TAG, "isDeviceOwner failed: ${e.message}")
            false
        }
    }

    /**
     * Returns true if the device is currently in Lock Task Mode.
     */
    @Suppress("DEPRECATION")
    fun isInLockTaskMode(): Boolean {
        return try {
            val am = context.getSystemService(Context.ACTIVITY_SERVICE)
                    as android.app.ActivityManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                am.lockTaskModeState != android.app.ActivityManager.LOCK_TASK_MODE_NONE
            } else {
                am.isInLockTaskMode
            }
        } catch (e: Exception) {
            false
        }
    }

    /**
     * Enables / disables kiosk (Lock Task) mode. When enabling, the
     * allow-listed packages are set first so the user cannot escape to other
     * apps.
     *
     * Requires Device Owner.
     */
    fun setKioskMode(activity: android.app.Activity, enabled: Boolean) {
        if (!isDeviceOwner()) {
            Log.w(TAG, "setKioskMode ignored - app is not Device Owner.")
            return
        }
        val dpm = devicePolicyManager()
        val admin = adminComponent(context)
        if (enabled) {
            try {
                dpm.setLockTaskPackages(admin, ALLOWED_PACKAGES)
                activity.startLockTask()
            } catch (e: Exception) {
                Log.e(TAG, "startLockTask failed: ${e.message}")
            }
        } else {
            try {
                activity.stopLockTask()
                dpm.setLockTaskPackages(admin, emptyArray())
            } catch (e: Exception) {
                Log.e(TAG, "stopLockTask failed: ${e.message}")
            }
        }
    }

    private fun devicePolicyManager(): android.app.admin.DevicePolicyManager =
        context.getSystemService(Context.DEVICE_POLICY_SERVICE)
                as android.app.admin.DevicePolicyManager
}

/**
 * DeviceAdminReceiver required for Device Owner provisioning and Lock Task
 * allow-listing. Declared in AndroidManifest.xml under
 * `.kiosk.EunaDeviceAdminReceiver`.
 */
class EunaDeviceAdminReceiver : DeviceAdminReceiver() {
    companion object {
        private const val TAG = "EunaDeviceAdmin"
    }

    override fun onEnabled(context: Context, intent: Intent) {
        Log.i(TAG, "Device admin enabled.")
    }

    override fun onDisabled(context: Context, intent: Intent) {
        Log.i(TAG, "Device admin disabled.")
    }
}

/**
 * Boot receiver that relaunches EUNA after a reboot when the app is the
 * Device Owner (kiosk recovery). Declared in AndroidManifest.xml under
 * `.kiosk.EunaBootReceiver`.
 */
class EunaBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED) return
        val kiosk = KioskManager(context)
        if (!kiosk.isDeviceOwner()) return
        val launch = Intent(context, com.hezekiahteam.euna.MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        context.startActivity(launch)
    }
}
