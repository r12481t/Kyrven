# Permanent launcher key using only a phone

> **Already completed for this project:** The owner generated and backed up the permanent launcher key and configured its secrets; a stable-signed build passed. Do **not** repeat generation, arm the trigger, or replace the key as a routine handoff step. See [tester/README.md](README.md) and [PROJECT_HANDOVER.md](../PROJECT_HANDOVER.md) for current status.

Do this in a browser while signed in as the repository owner. No password or key
should be sent in chat. The workflow is deliberately limited to owner pushes and
won't replace an existing `KYRVEN_HOST_KEYSTORE_B64` secret.

**Security:** the downloadable artifact contains a password-protected private
signing key. Anyone with access to repository Actions artifacts can download
it, and a weak password can be guessed. Use a **random, unique password of at
least 24 characters** (a password manager can generate and save one). Keep an
independent backup of both the encrypted key file and password; losing either
means existing installs cannot receive future updates. Do not commit the key or
password to the repository. Delete the GitHub Actions artifact after you've
saved and verified your own backup.

1. Open GitHub in your phone browser and sign in. If controls are hidden, use
   the browser's **Desktop site** option.
2. Open [the repository Actions secrets page](https://github.com/r12481t/Kyrven/settings/secrets/actions), then tap **New repository secret**. Set the name to `KYRVEN_HOST_KEYSTORE_PASSWORD`
   and the value to your new password. Save the same password in your password
   manager. It is never sent to this chat.
3. Tell the assistant **"password saved"**, without sharing the password. The
   assistant can arm the signing trigger and push the change to the working
   branch, starting **Phone signing-key setup**. Alternatively, edit [the trigger
   on the working branch](https://github.com/r12481t/Kyrven/blob/arena/637bd429-kyrven/tester/SIGNING_TRIGGER.txt), replace `NOT ARMED` with exactly
   `GENERATE ONCE`, and commit to that same branch. Do not re-run the workflow or
   create another key. The main host build may fail temporarily because only one
   of the two secrets has been supplied; that's expected until step 5 is complete.
4. Open [Actions](https://github.com/r12481t/Kyrven/actions), choose **Phone signing-key setup**, select the run created by your edit, and wait for it to succeed. Download `kyrven-private-signing-backup`
   from the run's artifacts. Android's Files app can unzip it. Save
   `kyrven-host.p12` in a private, independently backed-up location; keep it
   separate from the password. The artifact expires after seven days.
5. Open `signing-key-base64.txt` from the downloaded ZIP in a text viewer,
   select and copy **all** of its single line, then create a second GitHub
   repository Actions secret named `KYRVEN_HOST_KEYSTORE_B64` and paste the
   whole line into its value. Do not paste it into an issue, file, or chat.
   Clear the phone's clipboard afterwards if your keyboard offers that option.
6. Verify both secret **names** appear in the Actions secrets list (GitHub does
   not display their values). Delete the downloadable signing-backup artifact
   from GitHub after securely saving and checking your own backup. Never delete
   your only backup. Then let the assistant know setup is complete, so a new
   host build can be started and its signing mode verified.

If the workflow reports that a key secret already exists, **stop**: do not
replace it with a new key. Existing APKs signed by another key need a one-time
uninstall before installing the stable-key build, which removes app-local data.
Subsequent compatible releases must always use this same key. Android normally
requires you to approve installation of each launcher update.

The workflow is triggered by a change to `tester/SIGNING_TRIGGER.txt` rather
than a manual-run button, because GitHub only enables manual dispatch for a
workflow present on the default branch. The workflow and trigger are currently
on the working branch; do not switch branches during this setup.
