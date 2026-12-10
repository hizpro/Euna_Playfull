# EUNA SAFE WORLD

**EUNA / SAFE WORLD / by hezekiahteam.com**

> Little moments. A safer little world.

EUNA SAFE WORLD is a child-friendly, parent-controlled video player for Android.
Children watch only content curated by Hezekiah Team and enabled by their parents.
The app has two modes:

- **Child Mode** - calm, playful video player with large touch targets, character-led
  UI (EUNA, Kiku the firefly, Turtle), no open search, no outbound links.
- **Parent Mode** - PIN-protected dashboard for catalog / sync / downloads /
  updates / contacts / screen-time / settings.

This repository contains the **Flutter source code** for the Android APK. It is
intended to be opened in Android Studio and built with the Flutter SDK.

---

## 1. Prerequisites

- **Flutter SDK** >= 3.27 (stable channel; Dart >= 3.6) - the app uses
  `Color.withValues`, `WidgetState`, and `CardThemeData` which require this.
- **Android Studio** (Hedgehog / Koala or newer) with the Flutter & Dart plugins
- **Android SDK** with:
  - Platform `android-35` (Android 15)
  - Build Tools `35.x`
  - Command-line tools
- **JDK 17** (Android Studio bundles a compatible JDK; verify with
  `flutter doctor -v` -> "Java binary at ...")
- A physical Android device or emulator running API 24+ for testing

Verify your environment:

```bash
flutter doctor -v
flutter --version
```

---

## 2. Project setup

From the project root:

```bash
# 1. Fetch dependencies
flutter pub get

# 2. Generate Drift (and any other) source files.
#    This is REQUIRED before building - the project will not compile without it.
dart run build_runner build --delete-conflicting-outputs

# 3. (Optional) Watch mode during development
dart run build_runner watch --delete-conflicting-outputs
```

### API configuration

The backend API base URL is set in
[`lib/core/config/app_config.dart`](lib/core/config/app_config.dart). The default
is the production endpoint:

```
https://api.hezekiahteam.com/euna/v1
```

You may override it for staging / local development by editing `app_config.dart`
or by supplying a build-time `--dart-define`:

```bash
flutter build apk --release \
  --dart-define=EUNA_API_BASE_URL=https://staging-api.hezekiahteam.com/euna/v1
```

### Assets (characters, audio, fonts)

The app **draws EUNA, Kiku and Turtle entirely with `CustomPainter`** - no PNG
assets are required for the characters to render. The `assets/` directories are
included for optional supplementary art (PNG portraits, ambient audio, Lottie
animations, the Nunito font).

If you want to ship the **Nunito** font locally, drop the following files into
`assets/fonts/`:

```
Nunito-Regular.ttf
Nunito-Bold.ttf
Nunito-Italic.ttf
```

If the font files are missing, `google_fonts` will fetch Nunito from Google Fonts
at runtime (requires internet on first launch), and the `pubspec.yaml` font
section will simply resolve to the system fallback. To make the build fully
offline, either add the font files or remove the `fonts:` block from
`pubspec.yaml` and rely on `google_fonts`.

The empty `assets/*/.gitkeep` files exist only so the directories are tracked.

### Signing keystore (release builds)

For a signed release APK you need a keystore. Generate one (one-time):

```bash
keytool -genkey -v -keystore android/keystore/release.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias euna-release
```

Then expose the keystore to the Gradle build via environment variables (the
`android/app/build.gradle.kts` reads these):

```bash
export KEYSTORE_PATH=$PWD/android/keystore/release.jks
export KEYSTORE_PASSWORD=********
export KEY_ALIAS=euna-release
export KEY_PASSWORD=********
```

If these are not set, the release build falls back to the debug signing config
(so `flutter build apk --release` still produces an APK, but it is signed with
the debug key - suitable only for internal testing).

---

## 3. Build commands

```bash
# Debug (install to a connected device / emulator)
flutter run

# Release APK (single universal APK)
flutter build apk --release

# Release App Bundle (for Play Store style distribution)
flutter build appbundle --release

# Split per ABI (smaller per-architecture APKs)
flutter build apk --release --split-per-abi
```

Built artifacts land in `build/app/outputs/flutter-apk/` (APK) or
`build/app/outputs/bundle/release/` (AAB).

---

## 4. Architecture summary

The project follows the layered structure from the product blueprint
(Section 13):

```
lib/
  app/           - MaterialApp, GoRouter, theme
  core/          - config, database (Drift), errors, platform channels,
                   security (PIN hashing, secure storage), theme tokens,
                   utilities
  features/      - one folder per user-facing feature, each with a screen,
                   optional controller (Riverpod provider), and helper widgets
  services/      - api (Dio), media (download manager + storage), sync,
                   notifications
  widgets/       - shared widgets: the three CustomPainter characters, brand
                   lockup, large buttons / cards / toggles
  main.dart      - bootstrap (WorkManager, Drift, secure storage, device
                   registration) then runApp(ProviderScope(EunaApp()))
```

State management: **Riverpod** (`flutter_riverpod`), with manual
`final fooProvider = Provider(...)` / `StateNotifierProvider` / `FutureProvider`
declarations. Navigation: **GoRouter** with a `ShellRoute` for the parent shell.
Local persistence: **Drift / SQLite** for catalog + usage + jobs; secure storage
for the device token; salted SHA-256 hash in `AppSettings` for the parent PIN.

### Platform channels

| Channel                                  | Purpose                                           |
|------------------------------------------|---------------------------------------------------|
| `com.hezekiahteam.euna/kiosk`            | start/stop Lock Task, device-owner check          |
| `com.hezekiahteam.euna/device_policy`    | DevicePolicyManager wrappers + restrictions       |
| `com.hezekiahteam.euna/biometric`        | BiometricPrompt for parent auth                   |
| `com.hezekiahteam.euna/calling`          | launch approved phone call                        |
| `com.hezekiahteam.euna/updater`          | download + verify + install APK update            |
| `com.hezekiahteam.euna/secure_window`    | set FLAG_SECURE on the player activity            |
| `com.hezekiahteam.euna/storage`          | query free storage bytes                          |

Kotlin handlers live under
`android/app/src/main/kotlin/com/hezekiahteam/euna/`.

---

## 5. Native integrations

### Kiosk mode (Device Owner)

Full kiosk (Lock Task Mode, no system UI, no other apps) requires the app to be
the **Device Owner** of the device. Device Owner can only be set on a
factory-reset device with no accounts, typically via QR provisioning or ADB:

```bash
# After `adb install`-ing the debug APK on a freshly-reset device:
adb shell dpm set-device-owner com.hezekiahteam.euna/.kiosk.EunaDeviceAdminReceiver
```

Then in **Parent Mode -> Settings** enable "Kiosk Mode" (calls
`setLockTaskPackages` + `startLockTask`). A `BOOT_COMPLETED` receiver relaunches
the app on reboot. Without Device Owner, the app still runs as a normal app;
kiosk-specific toggles are simply disabled.

### Biometric authentication

Parent authentication uses `BiometricPrompt` (Android 10+) via the
`com.hezekiahteam.euna/biometric` channel, with a 4-digit PIN fallback
(`pin_gate_screen.dart`). The PIN is stored as a salted SHA-256 hash in
`AppSettings` (keys `parent_pin_hash`, `parent_pin_salt`). The default PIN
during first-run setup is `1234` and the parent is required to change it.

### In-app updates

`/parent/updates` calls `GET /app/latest`, compares to the installed version
(`package_info_plus`), and on demand downloads the APK to app cache, verifies
SHA-256, and triggers `PackageInstaller` via the `updater` channel.
`REQUEST_INSTALL_PACKAGES` permission is declared in the manifest.

### Secure window (screenshots)

Toggling "Block screenshots on player" in Settings (default ON) sets
`FLAG_SECURE` on the player activity through the `secure_window` channel. This
prevents screenshots and screen recording of video content.

---

## 6. Permissions

Declared in `AndroidManifest.xml`:

| Permission                        | Why                                                          |
|-----------------------------------|--------------------------------------------------------------|
| `INTERNET`                        | Catalog sync, downloads, health check, update check          |
| `ACCESS_NETWORK_STATE`            | Wi-Fi-only enforcement, connectivity gating                  |
| `USE_BIOMETRIC` / `USE_FINGERPRINT` | Parent biometric auth                                      |
| `CALL_PHONE`                      | Parent-approved emergency call shortcut (runtime-gated)      |
| `RECEIVE_BOOT_COMPLETED`          | Kiosk recovery: relaunch app after reboot                    |
| `REQUEST_INSTALL_PACKAGES`        | In-app APK updates                                           |
| `POST_NOTIFICATIONS`              | Android 13+ notification posting (download / sync / update)  |
| `WAKE_LOCK` / `FOREGROUND_SERVICE`| Background downloads while device is idle                    |

`android.hardware.telephony` is declared with `android:required="false"` so the
app installs on tablets / Wi-Fi-only devices.

`allowBackup="false"`, `fullBackupContent="false"`, and
`dataExtractionRules` deny all backup / migration - no local data leaves the
device via Auto Backup.

---

## 7. Distribution

1. Build the release APK / AAB (Section 3).
2. Compute the SHA-256 of the artifact:
   ```bash
   shasum -a 256 build/app/outputs/flutter-apk/app-release.apk
   ```
3. Publish the APK + its SHA-256 + the signing certificate fingerprint on
   https://hezekiahteam.com alongside the version notes from
   `GET /app/latest`.
4. The signing certificate fingerprint:
   ```bash
   keytool -list -v -keystore android/keystore/release.jks -alias euna-release
   ```

---

## 8. Known limitations

- **YouTube content**: `source_type: "youtube"` videos are embedded via the
  YouTube IFrame Player in a WebView. They cannot be downloaded (the backend
  refuses them with `youtube_not_downloadable`), require internet at play time,
  and the system may briefly surface YouTube branding. We pass
  `&rel=0&modestbranding=1&playsinline=1` to keep it minimal.
- **No DRM**: CDN videos are served from signed URLs (30-minute TTL) verified by
  SHA-256 on download. There is no per-stream DRM; FLAG_SECURE is the only
  anti-capture measure.
- **Kiosk requires Device Owner provisioning** on a factory-reset device.
- **Drift code generation is mandatory** - run
  `dart run build_runner build --delete-conflicting-outputs` before the first
  build, otherwise `lib/core/database/database.g.dart` (and the per-DAO
  `.g.dart` files) will be missing and the project will not compile.
- **Localization**: UI strings are currently hardcoded in Indonesian (primary)
  with English subtitles where helpful. Migrating to `intl` / `.arb` files is a
  future enhancement.
- **Boot receiver**: `EunaBootReceiver` is declared but the receiver class file
  is provided as a stub in `KioskManager.kt`; complete kiosk recovery wiring
  requires the receiver to be registered in the manifest (already declared) and
  the app to be Device Owner.

---

## 9. Companion backend

The Flutter app talks to the EUNA backend at the configured base URL (default
`https://api.hezekiahteam.com/euna/v1`). See the companion backend repository
for the API contract (`/devices/register`, `/catalog`, `/downloads/request`,
`/downloads/complete`, `/app/latest`, `/health`).

---

## 10. Repository layout

```
euna-safe-world-flutter/
  android/      Gradle + Kotlin + manifest + platform channel handlers
  assets/       Optional supplementary art / audio / fonts (.gitkeep placeholders)
  integration_test/
  lib/          Flutter Dart source (app, core, features, services, widgets)
  test/         Widget smoke tests
  pubspec.yaml
  analysis_options.yaml
  README.md     (this file)
```

For the full product specification (modes, screens, characters, API contract,
security model) refer to the EUNA SAFE WORLD product blueprint.
