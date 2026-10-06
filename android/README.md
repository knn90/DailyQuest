# DailyQuest Android

The Gradle project arrives with the first Android issue. Until then this folder holds the docs: [`CLAUDE.md`](CLAUDE.md), [`DESIGN.md`](DESIGN.md).

## Emulators on the Host

The loop's Sandbox runs no emulator; manual checks happen on the Host.

Needs Android Studio (`brew install --cask android-studio`), which puts the SDK at `~/Library/Android/sdk`. The commands below assume:

```bash
export ANDROID_HOME=~/Library/Android/sdk
export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools:$PATH"
```

`cmdline-tools` is not installed by default: Android Studio → Settings → Languages & Frameworks → Android SDK → SDK Tools → "Android SDK Command-line Tools (latest)".

Two emulators cover the supported range:

| Emulator | Android | For |
|---|---|---|
| `DailyQuest_API_26` | 8.0, the minimum | slices 1–2, Onboarding, Reminders, Widget |
| `Pixel_9a` | 17 (API 37), the latest | every slice |

Create them:

```bash
sdkmanager "system-images;android-26;google_apis;arm64-v8a" "system-images;android-37.0;google_apis_playstore_ps16k;arm64-v8a"
avdmanager create avd -n DailyQuest_API_26 -k "system-images;android-26;google_apis;arm64-v8a" -d pixel_2
avdmanager create avd -n Pixel_9a -k "system-images;android-37.0;google_apis_playstore_ps16k;arm64-v8a" -d pixel_9a
```

Run one and install a debug build:

```bash
emulator -avd DailyQuest_API_26 &
adb wait-for-device
(cd android && ./gradlew assembleDebug)
adb install -r android/app/build/outputs/apk/debug/app-debug.apk
```

With both running, pick one with `adb -s <serial> install …` (`adb devices` lists the serials).
