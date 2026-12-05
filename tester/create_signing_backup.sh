#!/usr/bin/env bash
# Run only in an owner-triggered private GitHub Actions job. Never enable shell
# tracing here; password and repository secret values must not enter logs.
set -euo pipefail
trigger=${1:?trigger file required}
output=${2:?output directory required}

# The tracked file must be explicitly armed by the repository owner. The
# initial commit and subsequent unrelated pushes cannot generate a key.
if [ "$(cat "$trigger")" != 'GENERATE ONCE' ]; then
  echo 'Signing setup is not armed; no key was generated.'
  exit 0
fi
if [ -n "${HOST_KEYSTORE_B64:-}" ]; then
  echo '::error::A signing-key secret is already configured. Refusing to replace it.' >&2
  exit 1
fi
unset HOST_KEYSTORE_B64
if [ -z "${KYRVEN_SIGNING_PASSWORD:-}" ]; then
  echo '::error::The repository Actions signing password secret is missing or empty.' >&2
  exit 1
fi
if [ "${#KYRVEN_SIGNING_PASSWORD}" -lt 24 ]; then
  echo '::error::The repository Actions signing password is shorter than 24 characters.' >&2
  exit 1
fi
case "$KYRVEN_SIGNING_PASSWORD" in
  *$'\n'*|*$'\r'*) echo '::error::The signing password must be a single line.' >&2; exit 1 ;;
esac
umask 077
mkdir -p "$output"
if [ -e "$output/kyrven-host.p12" ] || [ -e "$output/signing-key-base64.txt" ]; then
  echo '::error::Backup destination is not empty. Refusing to overwrite a key.' >&2
  exit 1
fi
export KYRVEN_SIGNING_PASSWORD
if ! keytool -genkeypair -storetype PKCS12 -keystore "$output/kyrven-host.p12" \
  -storepass:env KYRVEN_SIGNING_PASSWORD -keypass:env KYRVEN_SIGNING_PASSWORD \
  -alias kyrventester -keyalg RSA -keysize 3072 -validity 10000 \
  -dname 'CN=Kyrven Test Host' >/dev/null 2>&1; then
  echo '::error::Key generation failed. No backup will be published.' >&2
  exit 1
fi
if ! keytool -list -keystore "$output/kyrven-host.p12" -storetype PKCS12 \
  -storepass:env KYRVEN_SIGNING_PASSWORD -alias kyrventester >/dev/null 2>&1; then
  echo '::error::Generated signing key could not be verified; no backup was published.' >&2
  exit 1
fi
base64 < "$output/kyrven-host.p12" | tr -d '\n' > "$output/signing-key-base64.txt"
printf '\n' >> "$output/signing-key-base64.txt"
# The artifact contains the password-protected PKCS#12 and the same bytes as
# base64. Neither is a substitute for keeping the password separately.
chmod 600 "$output/kyrven-host.p12" "$output/signing-key-base64.txt"
if [ -n "${GITHUB_OUTPUT:-}" ]; then
  echo 'generated=true' >> "$GITHUB_OUTPUT"
fi
echo 'Encrypted signing backup generated; download and protect it promptly.'
