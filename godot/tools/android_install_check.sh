#!/usr/bin/env bash
# Emulator-only x86_64 sandbox launch. Does not validate either ARM APK or a
# physical device; push builds continue to publish the separate ARM packages.
set -euo pipefail
adb wait-for-device
adb logcat -c
adb install -r "$RUNNER_TEMP/kyrven-sandbox-emulator.apk"
adb shell monkey -p org.kyrven.flighttest 1
# Give the Godot renderer time to initialize before checking process liveness.
sleep 15
if ! adb shell pidof org.kyrven.flighttest; then
  adb logcat -d | tail -300
  echo "::error::Sandbox process did not remain alive on the emulator"
  exit 1
fi
adb shell screencap -p /sdcard/kyrven-sandbox.png
adb pull /sdcard/kyrven-sandbox.png "$RUNNER_TEMP/sandbox-emulator.png"
test -s "$RUNNER_TEMP/sandbox-emulator.png"
echo 'x86_64 Android emulator installed and launched the sandbox menu.'
