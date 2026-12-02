# Kyrven Godot foundation

This is the beginning of the new Godot 4.4.1 / GDScript game, a basic playable flight test scene, not an Android build or a finished game. Its grid and markers are temporary reference visuals; there are no enemies. The existing cockpit, ships, faceted clouds and sky have not yet been ported. Keyboard, gamepad and touch mappings are implemented but need device testing and tuning.

Run locally with Godot 4.4.1:

```sh
godot --headless --path godot --editor --import
godot --headless --path godot --script res://tests/test_flight.gd
godot --path godot
```

GitHub Actions runs these checks on all branches. GitHub Actions also exports a debug Android APK after the checks pass, for each branch and pull request. Download the `kyrven-flight-test-*` artifact from the workflow run. The APK contains the Godot flight test only, not the old HTML game. It is debug-signed with a temporary key, for testing only; reinstalls from different runs may require uninstalling the prior build. The test APK targets ARM64 Android devices; x86_64 emulators and 32-bit devices are not included. The package ID is provisional. Mobile controls still require physical-device playtesting.
