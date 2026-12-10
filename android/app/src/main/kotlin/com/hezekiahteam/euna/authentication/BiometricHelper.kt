package com.hezekiahteam.euna.authentication

import android.util.Log
import androidx.biometric.BiometricManager
import androidx.biometric.BiometricPrompt
import androidx.fragment.app.FragmentActivity
import io.flutter.plugin.common.MethodChannel

/**
 * Wraps [BiometricPrompt] for parent authentication. Returns the
 * success/failure result to Flutter via the [MethodChannel.Result] passed
 * into [authenticate].
 *
 * The host activity MUST be a [FragmentActivity] (FlutterActivity is, in the
 * Flutter embedding v2, via `io.flutter.embedding.android.FlutterActivity`
 * which extends `Activity`, NOT FragmentActivity). For BiometricPrompt to
 * work we use the FragmentActivity variant: the project's MainActivity
 * extends FlutterActivity which itself extends FragmentActivity in the
 * Android embedding used here.
 */
class BiometricHelper(private val activity: FragmentActivity) {

    companion object {
        private const val TAG = "EunaBiometric"
    }

    /**
     * Returns true if at least one biometric or device credential is
     * available.
     */
    fun isAvailable(): Boolean {
        val bm = BiometricManager.from(activity)
        val authenticators = BiometricManager.Authenticators.BIOMETRIC_WEAK or
            BiometricManager.Authenticators.DEVICE_CREDENTIAL
        return bm.canAuthenticate(authenticators) ==
            BiometricManager.BIOMETRIC_SUCCESS
    }

    /**
     * Prompts for biometric authentication and resolves [result] on the
     * Flutter side with true/false (or error).
     */
    fun authenticate(result: MethodChannel.Result) {
        if (!isAvailable()) {
            result.error("biometric_unavailable", "No biometric available", null)
            return
        }

        val executor: java.util.concurrent.Executor =
            androidx.core.content.ContextCompat.getMainExecutor(activity)

        val callback = object : BiometricPrompt.AuthenticationCallback() {
            override fun onAuthenticationSucceeded(
                e: BiometricPrompt.AuthenticationResult,
            ) {
                result.success(true)
            }

            override fun onAuthenticationError(
                errorCode: Int,
                errString: CharSequence,
            ) {
                Log.w(TAG, "auth error $errorCode: $errString")
                result.success(false)
            }

            override fun onAuthenticationFailed() {
                // A single fingerprint mismatch; do NOT resolve here - let the
                // user retry within the prompt.
            }
        }

        val prompt = BiometricPrompt(activity, executor, callback)
        val info = BiometricPrompt.PromptInfo.Builder()
            .setTitle("Parent authentication")
            .setSubtitle("Use fingerprint or device PIN")
            .setAllowedAuthenticators(
                BiometricManager.Authenticators.BIOMETRIC_WEAK or
                    BiometricManager.Authenticators.DEVICE_CREDENTIAL
            )
            .setNegativeButtonText("Batal")
            .build()
        // Note: when DEVICE_CREDENTIAL is allowed, negative button text is
        // ignored; the system uses "Use PIN". The builder will throw if both
        // are set together on some API levels. The try/catch below guards.

        try {
            prompt.authenticate(info)
        } catch (e: Exception) {
            // Retry with BIOMETRIC_WEAK only as a fallback.
            try {
                val weakInfo = BiometricPrompt.PromptInfo.Builder()
                    .setTitle("Parent authentication")
                    .setSubtitle("Use fingerprint or device PIN")
                    .setNegativeButtonText("Batal")
                    .setAllowedAuthenticators(
                        BiometricManager.Authenticators.BIOMETRIC_WEAK
                    )
                    .build()
                prompt.authenticate(weakInfo)
            } catch (e2: Exception) {
                result.error("biometric_error", e2.message, null)
            }
        }
    }
}
