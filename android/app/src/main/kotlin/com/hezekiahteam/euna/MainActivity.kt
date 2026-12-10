package com.hezekiahteam.euna

import android.content.Context
import android.os.Build
import android.os.StatFs
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

import com.hezekiahteam.euna.authentication.BiometricHelper
import com.hezekiahteam.euna.calling.CallLauncher
import com.hezekiahteam.euna.device_policy.DevicePolicyController
import com.hezekiahteam.euna.kiosk.KioskManager
import com.hezekiahteam.euna.updater.ApkUpdater

/**
 * EUNA SAFE WORLD main activity.
 *
 * Hosts the Flutter UI and wires up all platform channels in
 * [configureFlutterEngine]. Each channel is implemented by a dedicated
 * Kotlin helper class.
 *
 * Channel names are kept in sync with lib/core/config/app_config.dart.
 */
class MainActivity : FlutterActivity() {

    companion object {
        private const val CHANNEL_KIOSK = "com.hezekiahteam.euna/kiosk"
        private const val CHANNEL_DEVICE_POLICY = "com.hezekiahteam.euna/device_policy"
        private const val CHANNEL_BIOMETRIC = "com.hezekiahteam.euna/biometric"
        private const val CHANNEL_CALLING = "com.hezekiahteam.euna/calling"
        private const val CHANNEL_UPDATER = "com.hezekiahteam.euna/updater"
        private const val CHANNEL_SECURE_WINDOW = "com.hezekiahteam.euna/secure_window"
        private const val CHANNEL_STORAGE = "com.hezekiahteam.euna/storage"
    }

    private var secureFlagEnabled: Boolean = true

    private lateinit var kiosk: KioskManager
    private lateinit var devicePolicy: DevicePolicyController
    private lateinit var biometric: BiometricHelper
    private lateinit var callLauncher: CallLauncher
    private lateinit var apkUpdater: ApkUpdater

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val context: Context = this
        kiosk = KioskManager(context)
        devicePolicy = DevicePolicyController(context)
        biometric = BiometricHelper(this)
        callLauncher = CallLauncher(this)
        apkUpdater = ApkUpdater(this)

        // ---- Kiosk -------------------------------------------------------
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_KIOSK)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setKioskMode" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        try {
                            kiosk.setKioskMode(this, enabled)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("kiosk_error", e.message, null)
                        }
                    }
                    "isDeviceOwner" -> result.success(kiosk.isDeviceOwner())
                    "isInLockTaskMode" -> result.success(kiosk.isInLockTaskMode())
                    else -> result.notImplemented()
                }
            }

        // ---- Device policy ----------------------------------------------
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_DEVICE_POLICY)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "provisionDeviceOwner" -> {
                        val admin = call.argument<String>("admin_component")
                        try {
                            devicePolicy.provisionDeviceOwner(admin ?: "")
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("provision_error", e.message, null)
                        }
                    }
                    "setUserRestriction" -> {
                        val key = call.argument<String>("key") ?: ""
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        try {
                            devicePolicy.setUserRestriction(key, enabled)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("restriction_error", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        // ---- Biometric --------------------------------------------------
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_BIOMETRIC)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "authenticate" -> biometric.authenticate(result)
                    "isAvailable" -> result.success(biometric.isAvailable())
                    else -> result.notImplemented()
                }
            }

        // ---- Calling ----------------------------------------------------
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_CALLING)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "launchCall" -> {
                        val phone = call.argument<String>("phone") ?: ""
                        try {
                            callLauncher.launch(phone)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("call_error", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        // ---- Updater ----------------------------------------------------
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_UPDATER)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "installApk" -> {
                        val path = call.argument<String>("path") ?: ""
                        val sha = call.argument<String>("sha256") ?: ""
                        try {
                            apkUpdater.installApk(path, sha, result)
                        } catch (e: Exception) {
                            result.error("update_error", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        // ---- Secure window (FLAG_SECURE) -------------------------------
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_SECURE_WINDOW)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setSecureFlag" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: true
                        secureFlagEnabled = enabled
                        applySecureFlag()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        // ---- Storage ----------------------------------------------------
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_STORAGE)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getFreeStorageBytes" -> result.success(getFreeStorageBytes())
                    else -> result.notImplemented()
                }
            }

        applySecureFlag()
    }

    override fun onResume() {
        super.onResume()
        applySecureFlag()
    }

    /**
     * Applies FLAG_SECURE to the activity window when [secureFlagEnabled] is
     * true. This blocks screenshots and screen recording of video content.
     */
    private fun applySecureFlag() {
        runOnUiThread {
            if (secureFlagEnabled) {
                window.setFlags(
                    android.view.WindowManager.LayoutParams.FLAG_SECURE,
                    android.view.WindowManager.LayoutParams.FLAG_SECURE,
                )
            } else {
                window.clearFlags(
                    android.view.WindowManager.LayoutParams.FLAG_SECURE,
                )
            }
        }
    }

    /**
     * Returns the free bytes on the app's internal data partition.
     */
    @Suppress("DEPRECATION")
    private fun getFreeStorageBytes(): Long {
        return try {
            val stat = StatFs(filesDir.absolutePath)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                stat.availableBytes
            } else {
                stat.availableBlocksLong * stat.blockSizeLong
            }
        } catch (e: Exception) {
            0L
        }
    }
}
