# Nummi — notes for Claude

Personal finance Android app built with Flutter (package `nummi`). All data stays on the phone,
encrypted.

* Rules, data model and security model: `MECHANICS.md` (read it before touching the logic).
* Logo and brand colours: `branding/`; palette in `lib/theme.dart` / `lib/brand.dart`.
* Code: `lib/` (`model.dart`, `state.dart`, `vault.dart` for encryption, `screens/`); tests in `test/`.
* Google Drive backup: `drive.dart` (REST), `google_auth.dart` (sign-in), `auto_backup.dart`
  (rules), `drive_backup.dart` (service); Google Cloud setup in `docs/google-drive-setup.md`.
* Google Play: listing texts, graphics and Play Console declarations in `store/` (see its README);
  privacy policy in `docs/privacy-policy.html`, served by GitHub Pages.

## Agent guidelines

- Code comments, logs, docs and identifiers must be in English. The only exception is user-facing app text, which is translated (see Localization).
- Reply to the user in the language they write in.
- Ask for confirmation before running any git command that is not read-only.
- Never add Claude or Claude Code as author or co-author of a git commit.
- Keep code comments short and useful to someone new to the code. No historical comments
  describing what changed compared with earlier versions.

## Localization

The app is translated into **English** and **Italian** with Flutter's gen-l10n.

- Texts: `lib/l10n/app_en.arb` (template) and `lib/l10n/app_it.arb`. `app_localizations*.dart`
  are generated from them (`flutter gen-l10n`, also run by `flutter pub get` and builds): never
  edit them by hand, regenerate and commit them with the ARB files.
- Every user-facing string goes in both ARB files with the same key (a test checks it). No
  hardcoded UI text, including texts sent to the Android side (fingerprint prompt).
- In widgets use `context.l10n.key`; in code without a `BuildContext` (model, state, formatting)
  use `appText.key` (`lib/l10n/l10n.dart`).
- Language: Settings › Language (phone language, English, Italian); unsupported phone languages
  fall back to English. The choice is kept in secure storage, outside the encrypted data, so the
  lock screen uses it too.
- Numbers follow the language (`lib/format.dart`): `1.234,56 €` in Italian, `€1,234.56` in English.
- Default categories and demo data are created in the current language; after that they are user
  data and are not translated. Built-in categories (transfer, opening balance, adjustment) are
  always shown in the current language.

## Building, running and testing

- **Allowed without asking:** `flutter analyze`, `flutter test`, building debug or release APKs,
  starting an Android emulator (AVD) on this PC, and installing, running and testing the app on it.
- **Ask first:** installing, running or testing anything on a physical device (the phone
  connected over USB).
- The phone may be connected while you work, so never run `adb` or `flutter run` without choosing
  the target device. Check with `adb devices`: emulators have a serial starting with `emulator-`
  (e.g. `emulator-5554`); anything else is a physical device. Always pass the emulator serial
  (`adb -s emulator-5554 ...`, `flutter run -d emulator-5554`).
- Available AVDs: `emulator -list-avds` (currently `Pixel_10a_API_37`, `Pixel_3_API_29`,
  `Nexus_6P_7_1`). Prefer `Pixel_10a_API_37` (Android 17, 2 GB RAM; this PC has only 8 GB, so
  the first boot is slow and later boots use Quick Boot).
- Release builds set `FLAG_SECURE`, so `adb screencap` returns a black image. To capture
  screens, build and install a debug APK instead.

## Toolchain (not on the PATH)

In Git Bash:

```sh
export JAVA_HOME="$USERPROFILE/dev/jdk-17.0.21+9"
export ANDROID_SDK="$LOCALAPPDATA/Android/Sdk"
export PATH="$JAVA_HOME/bin:$USERPROFILE/dev/flutter/bin:$ANDROID_SDK/platform-tools:$ANDROID_SDK/emulator:$PATH"

flutter analyze && flutter test
flutter build apk --release        # build/app/outputs/flutter-apk/app-release.apk

emulator -avd Pixel_3_API_29 &     # start the emulator
adb devices                        # find its serial, e.g. emulator-5554
adb -s emulator-5554 install -r build/app/outputs/flutter-apk/app-release.apk
```

Signing (details in `docs/development.md` › Signing): release APKs are signed with the app signing
key `../nummi-signing.jks`, the same key Google Play signs with, so release APKs install over
the Play copy and vice versa. App Bundles (`flutter build appbundle`, for Play Console) are signed
with the upload key `../nummi-upload.jks`. Paths and passwords are in `android/key.properties`:
ignored by git, never commit it or print the passwords. Raise the `+N` build number in
`pubspec.yaml` for every Play upload. Phones still running an older build signed with the debug
key must back up, uninstall and restore once.
