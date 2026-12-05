#!/usr/bin/env bash
# Called only on the CI runner. Credentials are provided as environment
# variables, never echoed or written to repository files or artifacts.
set -euo pipefail
mkdir -p "$HOME/.config/godot" "$RUNNER_TEMP/tester"
keystore="$RUNNER_TEMP/host-test.p12"
if [ -n "${HOST_KEYSTORE_B64:-}" ] && [ -n "${HOST_KEYSTORE_PASSWORD:-}" ]; then
  printf '%s' "$HOST_KEYSTORE_B64" | base64 --decode > "$keystore"
  host_password="$HOST_KEYSTORE_PASSWORD"
  echo "Repository-provided stable test-host signing key" > "$RUNNER_TEMP/tester/signing-mode.txt"
elif [ -z "${HOST_KEYSTORE_B64:-}" ] && [ -z "${HOST_KEYSTORE_PASSWORD:-}" ]; then
  host_password="$(openssl rand -hex 24)"
  keytool -genkeypair -keystore "$keystore" -storetype PKCS12 -storepass "$host_password" -keypass "$host_password" -alias kyrventester -keyalg RSA -keysize 2048 -validity 30 -dname "CN=Kyrven Experimental Test Host" >/dev/null 2>&1
  echo "Disposable signing key; uninstall required before switching host builds" > "$RUNNER_TEMP/tester/signing-mode.txt"
else
  echo "::error::Configure both test-host signing secrets or neither."
  exit 1
fi
keytool -list -keystore "$keystore" -storetype PKCS12 -storepass "$host_password" -alias kyrventester >/dev/null
cat > "$HOME/.config/godot/editor_settings-4.4.tres" <<SETTINGS
[gd_resource type="EditorSettings" format=3]
[resource]
export/android/java_sdk_path = "$JAVA_HOME"
export/android/android_sdk_path = "$ANDROID_HOME"
export/android/debug_keystore = "$keystore"
export/android/debug_keystore_user = "kyrventester"
export/android/debug_keystore_pass = "$host_password"
SETTINGS
