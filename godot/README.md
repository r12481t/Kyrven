# Kyrven Godot foundation

This is the beginning of the new Godot 4.4.1 / GDScript game, a basic playable flight test scene, not an Android build or a finished game. Its grid and four-gate course are temporary reference visuals; there are no enemies. Fly through each gate in order, then use Reset to try again. The original cockpit geometry and faceted cloud meshes have been imported; original cockpit procedural finish textures, cloud lighting, full sky effects and ship assets are not yet ported. The base sky gradient uses the original first-chapter colors; the sky and lighting remain incomplete and need visual comparison. Keyboard, gamepad and touch mappings are implemented but need device testing and tuning.

Run locally with Godot 4.4.1:

```sh
godot --headless --path godot --editor --import
godot --headless --path godot --script res://tests/test_flight.gd
godot --path godot
```

GitHub Actions runs these checks on all branches. GitHub Actions also exports a debug Android APK after the checks pass, for each branch and pull request. For push builds, download the APK directly from the corresponding GitHub pre-release; pull-request runs also retain a ZIP artifact. The APK contains the Godot flight test only, not the old HTML game. It is debug-signed with a temporary key, for testing only; reinstalls from different runs may require uninstalling the prior build. Separate ARM64 and 32-bit ARM (ARMv7) test APKs are provided; x86 emulators are not included. The package ID is provisional. Mobile controls still require physical-device playtesting.
