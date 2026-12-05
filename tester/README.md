# Experimental reusable test host

This is an unfinished test host, not a production testing solution. A reusable Android app can sign in with GitHub's device flow, list successful owner-triggered test-pack runs, and attempt to download and load the Android pack for a selected revision. An experimental local pack picker is also available. An automated private-artifact download test passes using the workflow identity, but actual GitHub App sign-in, collaborator permissions, Android file access and phone launches have not yet been validated end to end. Only install and run trusted test builds: their scripts execute with the host app's privileges.

## Private access setup (not yet provisioned)

A repository administrator must create a GitHub App with device flow enabled, install it on this private repository, grant it repository Actions read access and any minimum metadata permission GitHub requires, and authorize each approved collaborator. The tester uses the App's **client ID**, which is public, not a client secret or personal access token. Experimental Android host builds attempt to store sign-in tokens in Android Keystore-backed authenticated encryption and restore them at startup; memory credentials are cleared before launching a pack. This path is not yet validated on a phone or independently reviewed. Never put credentials into the repository, app configuration, screenshots or issue reports. Fine-grained GitHub App access and this permission combination still need live verification; installation/user authorization policies can restrict access further. The app does not trigger builds.

The test-pack workflow runs for pushes by the repository owner and supports owner-triggered manual dispatch; it builds a pack and publishes private Actions artifacts for 14 days. A workflow must exist on the repository default branch for GitHub's manual dispatch UI, and the selected ref must contain compatible workflow and game files. The list currently shows up to 100 recent successful owner-triggered runs, not every repository branch. Selecting an older run without the Android pack artifact reports that it is unavailable. GitHub's branch permissions remain the real security boundary: a collaborator who can change workflows or code can affect what an owner builds.

The host checks the run actor and commit, limits download/archive sizes, checks the artifact filename, revision and SHA-256, and never forwards the GitHub bearer token to the signed Azure storage download. These checks detect common mistakes and corruption, not a malicious authorized build or compromised GitHub account. Game scripts are not sandboxed; signed storage URLs and tokens must not be logged. Each download uses an in-memory token. The experimental Android bridge also stores an encrypted session in app-private, non-backed-up storage; the public client ID is saved separately. Desktop/headless runs have no secure-storage fallback.

## Limitations

Host and pack must use compatible Godot and native plugin versions. A pack cannot change the installed Android package, native code, plugins, permissions, engine, or initial project configuration; those require a host update or separate installed app. Resource collisions, project settings, relaunch/switching, save isolation, rendering, touch behavior, GitHub permissions and Android storage/network behavior still need actual device validation. Restart the host before switching packs. Unless stable signing is explicitly configured, the experimental host APK uses a new, private, short-lived signing key for each CI run. Those builds cannot update each other in place, so changing builds requires uninstalling the old host and may erase its local data. A securely managed stable release key and a trusted distribution process are still required before real tester credentials or production use.

Both portable and Android-targeted packs have launched in headless Linux smoke tests, and an Android host APK was exported and signature-checked. Wider QA features such as build requests, crash reports, performance monitoring and feedback are not implemented. This project does not claim full production fidelity or unlimited capabilities.

## Optional stable signing (not yet configured)

Owner setup instructions: [SIGNING_SETUP.md](SIGNING_SETUP.md).

The Android-host job can use a privately managed PKCS#12 key supplied through the repository's encrypted Actions secrets named `KYRVEN_HOST_KEYSTORE_B64` and `KYRVEN_HOST_KEYSTORE_PASSWORD`. The key alias must be `kyrventester`, and the key and store password must match. If neither secret is present, the job continues to use a new disposable key per run; if only one is present, it fails instead of silently changing keys. The artifact includes a non-secret `signing-mode.txt` indicating which mode was used. Creating and safeguarding a key and an independent offline recovery backup is an owner decision; never paste key material or passwords into chat or source control. An existing installation signed with a different key must be uninstalled before switching, which may erase data. Stable signing enables compatible in-place host updates but **does not** preserve app data or credentials across uninstall.

## Login persistence status

The Android launcher now includes an experimental Keystore-backed storage bridge and session restoration hooks, but they have **not been validated on a physical Android device or independently security-reviewed**. Do not rely on the current build for production credentials. GitHub App device-flow refresh does not require an embedded client secret, but refresh tokens can expire or be revoked; rotation can also fail between GitHub issuing a token and storage being updated. The user may then need to sign in again.

The recovery envelope has unit tests but is not integrated with file selection, backup updates, or restore. Android uninstall deletes local app data and its Keystore keys. The agreed encrypted recovery file therefore remains unfinished. Stable signing makes in-place updates possible, but is not yet configured. Do not put tokens in plain preferences or unencrypted cloud backups.

A pack runs in the same process and with the same Android permissions as the host, so encrypted storage does not isolate a saved session from malicious game scripts. Only trusted packs should be run.

## Launcher self-update groundwork

The host does **not** yet download or install its own APK. The Android-host CI job now derives a rising Android version code from this workflow's GitHub Actions run number and checks the exported APK's version. The number is only monotonic while this workflow's run-number sequence is retained; replacing/resetting the workflow or distributing a higher version from another pipeline requires an explicit version migration. This is groundwork, not a secure updater or a distribution channel.

An in-place launcher update additionally needs the same stable signing identity, a trusted authenticated source, version/downgrade and integrity checks, and Android package-installer approval where required. The default disposable CI keys cannot support updates. A new signing identity requires uninstalling the old launcher, which removes its local data. Even with in-place updates, persistent login storage is not implemented and GitHub may expire or revoke an authorization.
