package com.hezekiahteam.euna.updater

import android.app.Activity
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.IntentSender
import android.content.pm.PackageInstaller
import android.net.Uri
import android.util.Log
import androidx.core.content.FileProvider
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream
import java.security.MessageDigest

/**
 * In-app APK updater.
 *
 * Flow:
 *  1. The Flutter side downloads the APK to `cacheDir/updates/` via Dio
 *     (handled in Dart). This Kotlin helper receives the local file path.
 *  2. [installApk] verifies the file's SHA-256 against [expectedSha256].
 *  3. On match, it launches a [PackageInstaller] session and surfaces the
 *     system install confirmation dialog to the user.
 *
 * Requires the `REQUEST_INSTALL_PACKAGES` permission (declared in the
 * manifest).
 */
class ApkUpdater(private val activity: Activity) {

    companion object {
        private const val TAG = "EunaApkUpdater"
        private const val INSTALL_REQUEST_CODE = 7701
    }

    /**
     * Verifies [path]'s SHA-256 and triggers a system install session.
     * Resolves [result] on success or failure.
     */
    fun installApk(path: String, expectedSha256: String, result: MethodChannel.Result) {
        try {
            val file = File(path)
            if (!file.exists()) {
                // If `path` is actually a remote URL, the Flutter side should
                // download it first. Here we surface a clear error.
                if (path.startsWith("http")) {
                    result.error(
                        "update_remote_url",
                        "Path must be a local file. Download the APK first.",
                        null,
                    )
                    return
                }
                result.error("update_missing", "APK file not found: $path", null)
                return
            }

            if (expectedSha256.isNotEmpty()) {
                val actual = sha256(file)
                if (!actual.equals(expectedSha256, ignoreCase = true)) {
                    Log.e(TAG, "SHA-256 mismatch: expected=$expectedSha256 actual=$actual")
                    result.error(
                        "update_checksum",
                        "APK checksum mismatch - refusing to install.",
                        null,
                    )
                    return
                }
            }

            val uri = FileProvider.getUriForFile(
                activity,
                "${activity.packageName}.fileprovider",
                file,
            )

            // Try PackageInstaller first (cleaner UX). Fall back to the legacy
            // ACTION_VIEW intent if PackageInstaller is unavailable.
            if (!tryPackageInstaller(uri)) {
                legacyViewInstall(uri)
            }
            result.success(true)
        } catch (e: Exception) {
            Log.e(TAG, "installApk failed: ${e.message}")
            result.error("update_error", e.message, null)
        }
    }

    private fun tryPackageInstaller(uri: Uri): Boolean {
        return try {
            val installer = activity.packageManager.packageInstaller
            val params = PackageInstaller.SessionParams(
                PackageInstaller.SessionParams.MODE_FULL_INSTALL
            )
            val sessionId = installer.createSession(params)
            val session = installer.openSession(sessionId)

            activity.contentResolver.openInputStream(uri)?.use { input ->
                session.openWrite("euna-update.apk", 0, -1).use { out ->
                    input.copyTo(out)
                    session.fsync(out)
                }
            } ?: return false

            val intent = Intent(activity, activity.javaClass)
            val sender: PendingIntent = PendingIntent.getActivity(
                activity,
                INSTALL_REQUEST_CODE,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or
                    PendingIntent.FLAG_MUTABLE,
            )
            session.commit(sender.intentSender)
            true
        } catch (e: Exception) {
            Log.w(TAG, "PackageInstaller path failed: ${e.message}")
            false
        }
    }

    private fun legacyViewInstall(uri: Uri) {
        val intent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(uri, "application/vnd.android.package-archive")
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        activity.startActivity(intent)
    }

    private fun sha256(file: File): String {
        val md = MessageDigest.getInstance("SHA-256")
        FileInputStream(file).use { fis ->
            val buf = ByteArray(8 * 1024)
            while (true) {
                val n = fis.read(buf)
                if (n <= 0) break
                md.update(buf, 0, n)
            }
        }
        return md.digest().joinToString("") { "%02x".format(it) }
    }
}
