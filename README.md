# Nummi

Personal finance app for Android (Flutter): accounts, categories, recurring and planned
operations, transfers, reports, encrypted backups and CSV. Everything stays on the phone,
encrypted (see `MECHANICS.md` for the rules and the security model, `branding/` for the logo).

## Build

The toolchain installed by CraftAnything is not on the PATH; in Git Bash:

```sh
export JAVA_HOME="$USERPROFILE/dev/jdk-17.0.21+9"
export ANDROID_SDK="$LOCALAPPDATA/Android/Sdk"
export PATH="$JAVA_HOME/bin:$USERPROFILE/dev/flutter/bin:$ANDROID_SDK/platform-tools:$ANDROID_SDK/emulator:$PATH"

flutter analyze && flutter test
flutter build apk --release        # build/app/outputs/flutter-apk/app-release.apk

emulator -list-avds                # e.g. Pixel_3_API_29, Nexus_6P_7_1
emulator -avd Pixel_3_API_29 &     # start an emulator
adb devices                        # find the target serial
adb -s emulator-5554 install -r build/app/outputs/flutter-apk/app-release.apk
```

A phone may be connected over USB at the same time, so always pick the target device:
pass the serial to `adb -s <serial>` and `flutter run -d <serial>`. Emulator serials start with
`emulator-`; anything else is a physical device.

Release builds are currently signed with this PC's debug key: keep `~/.android/debug.keystore`,
or updates will not install over the existing app.
