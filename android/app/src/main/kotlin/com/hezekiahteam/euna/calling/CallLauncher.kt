package com.hezekiahteam.euna.calling

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.widget.Toast
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat

/**
 * Launches an outbound phone call to a parent-approved number.
 *
 * Note: the Android system call UI may briefly surface - we cannot fully hide
 * it. We prefer ACTION_CALL when the CALL_PHONE permission has been granted
 * (parent-enabled the emergency-call shortcut at runtime); otherwise we fall
 * back to ACTION_DIAL which shows the dialer without placing the call.
 */
class CallLauncher(private val activity: Activity) {

    companion object {
        private const val REQUEST_CALL_PHONE = 9001
    }

    fun launch(phoneNumber: String) {
        val normalized = phoneNumber.trim()
        if (normalized.isEmpty()) {
            Toast.makeText(activity, "Nomor tidak valid", Toast.LENGTH_SHORT).show()
            return
        }

        val hasPermission = ContextCompat.checkSelfPermission(
            activity, Manifest.permission.CALL_PHONE
        ) == PackageManager.PERMISSION_GRANTED

        val intent = if (hasPermission) {
            Intent(Intent.ACTION_CALL, Uri.parse("tel:$normalized"))
        } else {
            Intent(Intent.ACTION_DIAL, Uri.parse("tel:$normalized"))
        }
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)

        if (intent.resolveActivity(activity.packageManager) != null) {
            activity.startActivity(intent)
        } else {
            Toast.makeText(activity, "Tidak ada aplikasi telepon", Toast.LENGTH_SHORT).show()
        }
    }

    /**
     * Convenience: request the runtime CALL_PHONE permission. The parent
     * screen is responsible for invoking this only after the parent has
     * enabled the emergency-call shortcut.
     */
    fun requestCallPermission() {
        ActivityCompat.requestPermissions(
            activity,
            arrayOf(Manifest.permission.CALL_PHONE),
            REQUEST_CALL_PHONE,
        )
    }
}
