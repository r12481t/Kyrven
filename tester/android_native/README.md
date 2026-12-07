# Android native bridge — experimental

`org/kyrven/testhost/SecureSessionPlugin.java` implements the native bridge packaged by the experimental host: Keystore-backed encrypted app-local session storage, Android Storage Access Framework document selection/read/write for encrypted recovery files, and launcher installer checks/actions. The launcher and `session_vault.gd` provide the surrounding recovery and update flows.

These mechanisms have automated coverage but have **not been independently security-reviewed or validated end-to-end on a physical Android device**. Android uninstall removes app-private data and the associated Keystore key. The separate recovery document and phrase, token rotation, provider grants/non-atomic writes, and revocation all have failure modes; do not promise guaranteed session recovery or production safety. A game PCK shares the host process and privileges and is not sandboxed.

See [tester/README.md](../README.md), [PROJECT_HANDOVER.md](../../PROJECT_HANDOVER.md), and the actual Java/GDScript sources for current behavior and risks.
