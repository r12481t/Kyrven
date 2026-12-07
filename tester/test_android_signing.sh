#!/usr/bin/env bash
# Uses throwaway CI-only fixtures; never consumes the real repository secrets.
set -euo pipefail
root="$RUNNER_TEMP/signing-fixtures"
mkdir -p "$root" "$root/stable" "$root/disposable" "$root/partial" "$root/home-stable" "$root/home-disposable" "$root/home-partial"
password="ci-fixture-only"
keytool -genkeypair -keystore "$root/fixture.p12" -storetype PKCS12 -storepass "$password" -keypass "$password" -alias kyrventester -keyalg RSA -keysize 2048 -validity 1 -dname "CN=Disposable CI fixture" >/dev/null 2>&1
fixture_b64="$(base64 -w 0 "$root/fixture.p12")"
HOME="$root/home-stable" RUNNER_TEMP="$root/stable" HOST_KEYSTORE_B64="$fixture_b64" HOST_KEYSTORE_PASSWORD="$password" bash tester/configure_android_signing.sh
original=$(keytool -exportcert -keystore "$root/fixture.p12" -storetype PKCS12 -storepass "$password" -alias kyrventester | sha256sum | cut -d' ' -f1)
copied=$(keytool -exportcert -keystore "$root/stable/host-test.p12" -storetype PKCS12 -storepass "$password" -alias kyrventester | sha256sum | cut -d' ' -f1)
test "$original" = "$copied"
grep -q '^Repository-provided stable' "$root/stable/tester/signing-mode.txt"
HOME="$root/home-disposable" RUNNER_TEMP="$root/disposable" HOST_KEYSTORE_B64='' HOST_KEYSTORE_PASSWORD='' bash tester/configure_android_signing.sh
grep -q '^Disposable' "$root/disposable/tester/signing-mode.txt"
if HOME="$root/home-partial" RUNNER_TEMP="$root/partial" HOST_KEYSTORE_B64="$fixture_b64" HOST_KEYSTORE_PASSWORD='' bash tester/configure_android_signing.sh > /dev/null 2>&1; then
  echo 'Partial signing configuration should fail' >&2
  exit 1
fi
echo 'Android host signing configuration tests passed'
