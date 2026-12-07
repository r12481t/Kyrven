# Experimental reusable Android test host

The launcher and packs are **experimental**, not a production credential store or finished game. For full current state, decisions, known risks and test evidence, start with [PROJECT_HANDOVER.md](../PROJECT_HANDOVER.md).

## What it does

The Godot 4.4.1 Android host presents portrait Account, Home, Builds and Recovery pages. It can use GitHub App device sign-in for authorized collaborators, list successful owner-triggered test-pack runs, prefetch/verify an eligible latest pack, and launch a selected pack only when the user chooses Play. A local pack picker is experimental. It switches to landscape before launching the game. Restart the host before loading a different PCK; Godot cannot safely unload a mounted PCK in-process.

A GitHub App was created/installed and its public **client ID** was configured by the user; an earlier sign-in issue was followed by the user's “Okay works.” The exact configuration and full end-to-end behavior across other collaborators remain unverified. Device flow uses the public client ID, **not** a client secret or personal access token embedded in the app. The launcher does not trigger builds. Never put credentials in the repository, screenshots, logs or chat.

The user also reported earlier that launcher buttons did not respond, without identifying the buttons. `test_host_input.gd` tests simulated GUI touches and navigation with touch-to-mouse emulation; this does not prove the issue is fixed on Android. Reproduce on the phone before claiming a fix.

## Builds, access and trust

`.github/workflows/test-pack.yml` builds owner-triggered experimental packs and Android artifacts. It filters by owner actor and successful run, but these checks do not replace server-side branch protection or control of who can modify workflows and code. Artifacts require authorized repository/Actions access and expire. The launcher lists a bounded set of recent eligible runs; an older run may not have a matching Android pack.

The host checks artifact metadata, download sizes, revision and SHA-256 and does not forward bearer tokens to redirected artifact storage. These checks are not proof of authenticity against a malicious authorized build. **A PCK runs scripts with host app privileges and shares its process**: run only trusted packs. Encrypted credentials do not sandbox an untrusted game pack.

The installed host's engine version, Compatibility renderer, permissions and native plugin must match the pack. A pack cannot update those host-level components. Check the relevant run and artifact names rather than assuming a historical artifact still exists. The latest tested run is linked from the handover.

## Stable signing — already provisioned

The user personally completed phone-only creation of a permanent PKCS#12 launcher key and reported an independent backup and configuration of repository secrets `KYRVEN_HOST_KEYSTORE_B64` and `KYRVEN_HOST_KEYSTORE_PASSWORD`. The key alias is `kyrventester`. A stable-signed build passed CI. **Do not generate, replace, disclose or commit the key or password.** The trigger file is `NOT ARMED`; do not rearm it as a routine step.

[PHONE_SIGNING_SETUP.md](PHONE_SIGNING_SETUP.md) documents the completed phone-only procedure; [SIGNING_SETUP.md](SIGNING_SETUP.md) is the alternative computer-based procedure and recovery guidance, not an instruction to start over. The password-protected setup artifact is accessible to authorized Actions viewers and expires; the owner must retain a separate protected backup of both key and password. If an existing APK has another signing key, Android will not update it in place; uninstalling may erase app data.

When stable signing is configured, CI publishes an updater artifact. The launcher checks for updates while open, validates package/version/signing identity and requests Android installation approval. An in-place compatible update is intended to retain app data, but the full installer workflow has **not been validated end-to-end on a physical Android device**.

## Session, encrypted recovery and limitations

`android_native/org/kyrven/testhost/SecureSessionPlugin.java` uses Android Keystore-backed session storage and SAF recovery-file/installer operations. `session_vault.gd` implements an encrypted recovery envelope. Automated tests exist, but the custom cryptographic implementation and Android integrations have not been independently reviewed or comprehensively tested on a physical device; do not treat them as production-safe.

Uninstall removes app-private data and the local Keystore key. The experimental recovery flow requires an independently saved encrypted document and recovery phrase; it attempts to update the document after GitHub rotates tokens. A provider may not preserve read/write grants or write atomically. Old backups can become stale, and interruption, a failed write, revocation or token expiry can make recovery fail and require sign-in again. Do not promise guaranteed login recovery after uninstall.

Flight/game resources, world and cloud rendering, touch input, native storage, recovery, updater and package trust all require actual device validation. See [DEBUG_COMMANDS.md](../godot/docs/DEBUG_COMMANDS.md) for the game and cloud-lab test controls.
