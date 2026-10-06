#!/bin/sh
# PROTOTYPE. Boots an emulator if no device is attached, installs and opens the app.
set -e
cd "$(dirname "$0")"
SDK="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
JBR="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
[ -d "$JBR" ] && export JAVA_HOME="$JBR"
ADB="$SDK/platform-tools/adb"
if ! "$ADB" devices | grep -q 'device$'; then
  AVD="${AVD:-$("$SDK/emulator/emulator" -list-avds | grep -m1 Pixel)}"
  "$SDK/emulator/emulator" -avd "$AVD" >/dev/null 2>&1 &
  "$ADB" wait-for-device
  until [ "$("$ADB" shell getprop sys.boot_completed | tr -d '\r')" = "1" ]; do sleep 2; done
fi
./gradlew -q installDebug
"$ADB" shell am start -n co.kndev.dailyquest.prototype/.MainActivity
