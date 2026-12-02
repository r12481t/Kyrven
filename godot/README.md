# Kyrven Godot foundation

This is the beginning of the new Godot 4.4.1 / GDScript game, a basic playable flight test scene, not an Android build or a finished game. Its grid and markers are temporary reference visuals; there are no enemies. The existing cockpit, ships, faceted clouds and sky have not yet been ported. Keyboard, gamepad and touch mappings are implemented but need device testing and tuning.

Run locally with Godot 4.4.1:

```sh
godot --headless --path godot --editor --import
godot --headless --path godot --script res://tests/test_flight.gd
godot --path godot
```

GitHub Actions runs these checks on all branches. The requested downloadable Android APK workflow is intentionally deferred until a playable free-flight scene, device controls, Android export configuration, and debug signing are in place. Do not use the old HTML game as a substitute APK. The eventual Android artifact is for testing, not a signed production release.
