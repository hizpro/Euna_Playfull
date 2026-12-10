# ProGuard rules for EUNA SAFE WORLD release builds.

# Keep Flutter's reflection-heavy classes.
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }

# Drift / SQLite (codegen creates classes accessed by name).
-keep class * extends com.squareup.moshi.JsonClass { *; }
-keep class com.hezekiahteam.euna.** { *; }

# WorkManager
-keep class androidx.work.** { *; }
-keep class * extends androidx.work.Worker { *; }

# Secure storage / crypto
-keep class com.it_nomads.fluttersecurestorage.** { *; }

# BiometricPrompt
-keep class androidx.biometric.** { *; }
