package com.hezekiahteam.euna.device_policy

import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.os.Build
import android.os.UserManager
import android.util.Log

import com.hezekiahteam.euna.kiosk.KioskManager

/**
 * Wraps [DevicePolicyManager] for Device Owner provisioning + user
 * restrictions. Only effective when the app is the Device Owner of the
 * device (see [KioskManager.isDeviceOwner]).
 */
class DevicePolicyController(private val context: Context) {

    companion object {
        private const val TAG = "EunaDevicePolicy"
    }

    private val dpm: DevicePolicyManager =
        context.getSystemService(Context.DEVICE_POLICY_SERVICE)
                as DevicePolicyManager

    private val admin: ComponentName = KioskManager.adminComponent(context)

    /**
     * Notes about Device Owner provisioning. Real provisioning must be done
     * out-of-band (QR code at setup wizard, or `dpm set-device-owner` from
     * ADB on a factory-reset device with no accounts). This method will
     * succeed only when invoked by the setup wizard action
     * [DevicePolicyManager.ACTION_PROVISION_MANAGED_DEVICE] - not callable
     * from a running app.
     */
    fun provisionDeviceOwner(adminComponent: String) {
        Log.i(TAG, "provisionDeviceOwner requested for $adminComponent.")
        Log.i(
            TAG,
            "Run: adb shell dpm set-device-owner " +
                "com.hezekiahteam.euna/.kiosk.EunaDeviceAdminReceiver"
        )
        // Intentionally a no-op: provisioning is performed before app first
        // launch, not at runtime.
    }

    /**
     * Sets / clears a user restriction (e.g. DISALLOW_INSTALL_UNKNOWN_SOURCES)
     * when the app is Device Owner.
     */
    fun setUserRestriction(key: String, enabled: Boolean) {
        if (!dpm.isDeviceOwnerApp(context.packageName)) {
            Log.w(TAG, "setUserRestriction ignored - not Device Owner.")
            return
        }
        try {
            if (enabled) {
                dpm.addUserRestriction(admin, key)
            } else {
                dpm.clearUserRestriction(admin, key)
            }
        } catch (e: Exception) {
            Log.e(TAG, "setUserRestriction failed: ${e.message}")
        }
    }

    /**
     * Applies the default set of restrictions for a child kiosk. Should be
     * called once after Device Owner provisioning.
     */
    fun applyDefaultRestrictions() {
        val restrictions = listOf(
            UserManager.DISALLOW_INSTALL_UNKNOWN_SOURCES,
            UserManager.DISALLOW_UNINSTALL_APPS,
            UserManager.DISALLOW_CONFIG_TETHERING,
            UserManager.DISALLOW_CONFIG_VPN,
            UserManager.DISALLOW_CONFIG_WIFI,
            UserManager.DISALLOW_FACTORY_RESET,
            UserManager.DISALLOW_ADD_USER,
        )
        for (r in restrictions) {
            setUserRestriction(r, true)
        }
        Log.i(TAG, "Applied ${restrictions.size} default restrictions.")
    }

    /**
     * Removes the app as Device Owner (only works from the app itself when it
     * is the Device Owner). Useful for development.
     */
    @Suppress("unused")
    fun clearDeviceOwner() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            try {
                dpm.clearDeviceOwnerApp(context.packageName)
                Log.i(TAG, "Cleared device owner.")
            } catch (e: Exception) {
                Log.e(TAG, "clearDeviceOwnerApp failed: ${e.message}")
            }
        }
    }
}
