# Deployment

`reminder_app` is a fully offline app — there's no backend or environment
config to provision. Deployment is just building and distributing the
Android/iOS binaries below.

## Prerequisites

- Flutter SDK matching the `environment.sdk` constraint in `pubspec.yaml`
  (`^3.12.0`).
- Android: Android Studio / command-line SDK tools, a configured
  `android/local.properties`. The build uses Gradle 9.5, Android Gradle Plugin
  9.3 and compile SDK 37; the app runs on Android 7.0 (API 24) and newer.
- iOS: Xcode + CocoaPods, on macOS, with a valid Apple signing
  identity/provisioning profile for anything beyond a simulator build.

Before any build:

```bash
flutter pub get
flutter analyze   # optional but recommended — should report no issues
flutter test
```

## Android — APK

```bash
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`.

**Signing**: `android/app/build.gradle.kts` reads the release key from
`android/key.properties` (not in git):

```properties
storePassword=<password>
keyPassword=<password>
keyAlias=remindly
storeFile=/absolute/path/to/remindly-release.jks
```

Without that file, release builds are signed with the computer's **debug** key.
Such a build can't update an app signed with the release key, and the Play
Store refuses it. Keep a backup of the `.jks` and its password: updates to an
installed app must be signed with the same key.

Check which key signed an APK:

```bash
apksigner verify --print-certs build/app/outputs/flutter-apk/app-release.apk
```

### Android App Bundle (for Play Store)

```bash
flutter build appbundle --release
```

Output: `build/app/outputs/bundle/release/app-release.aab`. Requires the
same release key as above.

### Versioning

`pubspec.yaml`'s `version:` field (such as `1.1.0+6`) maps to Android's
`versionName+versionCode` and iOS's `CFBundleShortVersionString` /
`CFBundleVersion` automatically. Bump it before each release build, or pass
`--build-name`/`--build-number` to override without editing the file:

```bash
flutter build apk --release --build-name=1.2.0 --build-number=7
```

## iOS — IPA

```bash
flutter build ios --release          # unsigned build, or
open ios/Runner.xcworkspace           # then Product > Archive in Xcode
```

`flutter build ipa --release` produces a distributable `.ipa` once a signing
team/provisioning profile is configured in Xcode
(`ios/Runner.xcodeproj` → Signing & Capabilities). There is no CI/fastlane
config in this repo yet — distribution today is manual via Xcode Archive →
Distribute App (TestFlight or ad-hoc).

## Local notifications on release builds

Both platforms need the reminder feature's runtime permissions granted by
the user at first launch (handled by `NotificationService.requestPermissions()`
in `lib/core/services/notification_service.dart`):

- **Android**: notifications (`POST_NOTIFICATIONS`) and exact alarms
  (`SCHEDULE_EXACT_ALARM`, `USE_EXACT_ALARM`)
  (declared in `android/app/src/main/AndroidManifest.xml`).
- **iOS**: alert/badge/sound permission, requested via the plugin's Darwin
  API.

No extra release-build configuration is needed for these beyond what's
already in the manifest — just confirm the permission prompt isn't denied
during manual testing before shipping a release build.
