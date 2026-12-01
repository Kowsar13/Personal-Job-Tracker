# Personal Job Tracker

Offline-first Flutter (Android) job application tracker with a pixel-art personality.
SQLite storage (sqflite) · local notifications · no network, accounts or cloud.

## Build & run

```bash
# 1. create a fresh Android project shell
flutter create --platforms=android --org com.kowsar personal_job_tracker

# 2. copy THIS folder's contents on top of it (overwrite pubspec.yaml, lib/, assets/, tools/)

cd personal_job_tracker
python3 tools/patch_android.py        # manifest permissions + desugaring + app name
flutter pub get
dart run flutter_launcher_icons       # pixel-art launcher icon
dart run flutter_native_splash:create # pixel-art launch screen
flutter analyze
flutter run                           # with your phone connected (USB debugging on)
```

If `patch_android.py` can't find the `compileOptions` block, add this by hand to `android/app/build.gradle(.kts)`:

```
// inside android { compileOptions { ... } }
coreLibraryDesugaringEnabled true            // Groovy
isCoreLibraryDesugaringEnabled = true        // Kotlin DSL
// at file bottom
dependencies { coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4' }
```

Release APK: `flutter build apk --release` → `build/app/outputs/flutter-apk/app-release.apk`

## Notes
- Reminders are scheduled with *inexact* alarms (no special exact-alarm permission), so they can arrive a few minutes late.
- Notifications are re-scheduled every time data changes and on app start.
- Passwords are stored unencrypted in the app's private DB and included in exports.

## No local setup? Build the APK in the cloud (free)
1. Create a new GitHub repo and upload everything in this folder (keep `.github/workflows/build-apk.yml`).
2. Open the repo's **Actions** tab, then **Build APK**, then **Run workflow**.
3. When it finishes (about 5-8 min), download the **PersonalJobTracker-apk** artifact, unzip it, and install `app-release.apk` on your phone (allow "install unknown apps").
