#!/usr/bin/env bash
set -euo pipefail
adb wait-for-device
for file in "$RUNNER_TEMP/apk/kyrven-flight-test-arm64.apk" "$RUNNER_TEMP/apk/kyrven-flight-test-armv7.apk"; do
  set +e
  result=$(adb install -r "$file" 2>&1)
  status=$?
  set -e
  echo "$(basename "$file"): $result"
  if [ "$status" -ne 0 ] && ! grep -q 'INSTALL_FAILED_NO_MATCHING_ABIS' <<<"$result"; then
    echo "::error::Android emulator rejected $(basename "$file"): $result"
    exit 1
  fi
  if [ "$status" -eq 0 ]; then
    adb uninstall org.kyrven.flighttest >/dev/null
  fi
done
