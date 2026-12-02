# Kyrven Godot foundation

This is the beginning of the new Godot 4.4.1 / GDScript game, a basic playable flight test scene, not an Android build or a finished game. Its grid and four-gate course are temporary reference visuals; there are no enemies. Fly through each gate in order, then use Reset to try again. The original cockpit geometry and faceted cloud meshes have been imported; cloud lighting, full sky effects and ship assets are not yet ported. The base sky gradient uses the original first-chapter colors; the sky and lighting remain incomplete and need visual comparison. Keyboard, gamepad and touch mappings are implemented but need device testing and tuning.

Run locally with Godot 4.4.1:

```sh
godot --headless --path godot --editor --import
godot --headless --path godot --script res://tests/test_flight.gd
godot --path godot
```

GitHub Actions runs these checks on all branches. GitHub Actions also exports a debug Android APK after the checks pass, for each branch and pull request. For push builds, download the APK directly from the corresponding GitHub pre-release; pull-request runs also retain a ZIP artifact. The APK contains the Godot flight test only, not the old HTML game. It is debug-signed with a temporary key, for testing only; reinstalls from different runs may require uninstalling the prior build. Separate ARM64 and 32-bit ARM (ARMv7) test APKs are provided; x86 emulators are not included. The package ID is provisional. Mobile controls still require physical-device playtesting.

## Planet foundation (not playable yet)

An experimental planet math module supplies a seed-independent spherical height function, surface normals, seed-dependent settlement center candidates, reserved-area exclusion, and preliminary landing eligibility checks. Its radius, terrain shape and thresholds are placeholders, not a final map or approved visual direction. A separate prototype seed file persists one seed; it is not a campaign save or multiple save slots. The flight scene does not yet render or collide with the planet, generate buildings, use the seed, or execute landing. Reservation locations are intentionally not specified. Further work must connect these systems, handle obstacle clearance, design save slots and validate scale, visuals and controls on devices. Run `godot --headless --path godot --script res://tests/test_planet.gd` for foundation checks.

## Experimental world sandbox

Run `godot --path godot res://world_test.tscn` to try a separate, unpolished integration sandbox; it is not the main game or the final APK. It renders a featureless sphere and prototype seeded box buildings, uses a single prototype seed file and conservative swept building collision, supports L (keyboard), B (controller), or the touch button to request/cancel assisted landing, and has a simple ground clamp. The supplied map, Draxen spawn, proper land and water, multiple save slots, complete collision and swept-volume clearance, automatic rebasing, and mobile performance are not implemented. Landing and building dimensions, controls and visual treatment are placeholders. Do not interpret this sandbox as a completed map or approved art direction.

A separate `world_slots.gd` prototype stores one seed per slot and rejects overwrites and invalid formats. It is tested but is not connected to the sandbox, save UI or campaign.

For an experimental image-derived terrain in the sandbox, set `KYRVEN_MAP_PROTOTYPE=1` before running `res://world_test.tscn`. It is an unreviewed, approximate extraction with synthetic elevations; see `docs/WORLD_MAP_NOTES.md`. It is not the final map or the default game.
