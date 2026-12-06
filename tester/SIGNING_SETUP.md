# Setting up the permanent Android launcher signing key

> **Already completed for this project:** The owner generated and backed up the permanent launcher key and configured its secrets; a stable-signed build passed. Do **not** repeat generation, arm the trigger, or replace the key as a routine handoff step. See [tester/README.md](README.md) and [PROJECT_HANDOVER.md](../PROJECT_HANDOVER.md) for current status.

**Phone-only setup:** See [PHONE_SIGNING_SETUP.md](PHONE_SIGNING_SETUP.md) for the owner-triggered GitHub Actions process. The instructions below are the alternative for a trusted computer.

The owner should do this **on a trusted computer**, outside the repository.
The key is what lets Android accept an update over the existing launcher. Keep
an independent, access-controlled backup of the keystore **and password**:
losing the key means future launcher builds cannot update installations signed
with it. Never commit them or paste them in chat.

Prerequisites: Java 17 (`keytool`), GitHub CLI (`gh`) signed in as an administrator
of `r12481t/Kyrven`, and permission to manage Actions secrets. The commands below
use a Unix-like shell. Choose a strong unique password and store it in your
password manager; the computer-based Java command accepts six characters, but use a random unique password of at least 24 characters as required by the phone-only workflow. The key and
keystore use the same password because Godot's Android exporter expects that.

```sh
umask 077
mkdir -p "$HOME/kyrven-signing"
cd "$HOME/kyrven-signing"
# Do not overwrite an existing key. Reuse and back up the existing one instead.
test ! -e kyrven-host.p12 || { echo 'Keystore already exists; stop.'; exit 1; }
read -r -s -p 'New keystore password: ' KYRVEN_SIGNING_PASSWORD; echo
export KYRVEN_SIGNING_PASSWORD
keytool -genkeypair -storetype PKCS12 -keystore kyrven-host.p12 \
  -storepass:env KYRVEN_SIGNING_PASSWORD -keypass:env KYRVEN_SIGNING_PASSWORD \
  -alias kyrventester -keyalg RSA -keysize 3072 -validity 10000 \
  -dname 'CN=Kyrven Test Host'
```

Back up the file and password independently before continuing. Then upload the
key and password directly to encrypted repository secrets, without displaying
them:

```sh
base64 < kyrven-host.p12 | gh secret set KYRVEN_HOST_KEYSTORE_B64 --repo r12481t/Kyrven
printf %s "$KYRVEN_SIGNING_PASSWORD" | gh secret set KYRVEN_HOST_KEYSTORE_PASSWORD --repo r12481t/Kyrven
unset KYRVEN_SIGNING_PASSWORD
```

If you open a new shell before uploading, enter the password again with the
`read` and `export` commands above. Do not continue if either secret upload
fails. Re-run the host workflow after setting both secrets and verify its
`signing-mode.txt` says it used the repository-provided stable key. Testers who
currently have an APK signed with a disposable key must uninstall that old APK
once before installing the new stable-key APK; this removes its local data. All
subsequent compatible APKs must use the **same key and package ID**, and Android
will normally require installation approval. A key alone does not implement
self-updating or persistent sign-in; those features are still under development.
