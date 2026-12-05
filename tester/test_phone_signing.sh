#!/usr/bin/env bash
# Fixture keys/passwords only. Does not read the real Actions secrets.
set -euo pipefail
root="${RUNNER_TEMP:?}/phone-signing-fixtures"
mkdir -p "$root"
printf 'NOT ARMED\n' > "$root/trigger"
HOST_KEYSTORE_B64='' KYRVEN_SIGNING_PASSWORD='' bash tester/create_signing_backup.sh "$root/trigger" "$root/unarmed"
test ! -e "$root/unarmed/kyrven-host.p12"
printf 'GENERATE ONCE\n' > "$root/trigger"
if HOST_KEYSTORE_B64='already-configured' KYRVEN_SIGNING_PASSWORD='fixture-long-password-123456' bash tester/create_signing_backup.sh "$root/trigger" "$root/existing" >/dev/null 2>&1; then
  echo 'Must refuse to replace configured signing secret' >&2; exit 1
fi
if HOST_KEYSTORE_B64='' KYRVEN_SIGNING_PASSWORD='too-short' bash tester/create_signing_backup.sh "$root/trigger" "$root/short" >/dev/null 2>&1; then
  echo 'Must reject short password' >&2; exit 1
fi
export KYRVEN_SIGNING_PASSWORD='fixture-only-password-123456789'
HOST_KEYSTORE_B64='' bash tester/create_signing_backup.sh "$root/trigger" "$root/good"
base64 --decode "$root/good/signing-key-base64.txt" > "$root/decoded.p12"
cmp "$root/good/kyrven-host.p12" "$root/decoded.p12"
keytool -list -keystore "$root/decoded.p12" -storetype PKCS12 -storepass:env KYRVEN_SIGNING_PASSWORD -alias kyrventester >/dev/null 2>&1
if HOST_KEYSTORE_B64='' bash tester/create_signing_backup.sh "$root/trigger" "$root/good" >/dev/null 2>&1; then
  echo 'Must refuse to overwrite a backup file' >&2; exit 1
fi
unset KYRVEN_SIGNING_PASSWORD
echo 'Phone signing setup fixture tests passed'
