# Kyrven Godot foundation

The default Godot 4.4.1 scene is the earlier free-flight test: original cockpit and cloud meshes, a temporary course and sky work in progress, with no enemies. Keyboard, controller and touch mappings need physical-device testing and tuning.

GitHub Actions tests branches containing the workflow and exports debug Android APKs. Push builds publish direct ARM64 and ARMv7 APKs in a per-commit pre-release; PRs also retain a ZIP artifact. Builds use temporary debug signing keys, so installing a different build may require uninstalling the previous one. These are **not finished-game releases**. No phone installation or playtesting is established.

## World sandbox (incomplete and separate from default game)

From the flight test, select **WORLD PROTOTYPE** to choose or create a prototype seed slot and enter the experimental map-based sandbox. Locally, it can also be opened directly with `godot --path godot res://world_test_menu.tscn`. A slot persists its structure seed, generator version and prototype flight state when **Save & Exit** is used; it does not save campaign state. An app interruption before saving can lose flight progress. The original sandbox can also be run as `godot --path godot res://world_test.tscn`; set `KYRVEN_MAP_PROTOTYPE=1` to enable the draft map and `KYRVEN_WORLD_SLOT=<name>` to select a slot without the menu.

The prototype has streamed coarse planet tiles, local-origin rebasing that preserves loaded tiles, seed-generated placeholder buildings, sampled terrain sweeps and conservative swept building checks, and assisted landing with keyboard L, controller B or a touch button. Landing checks terrain, nearby generated tiles, slope and obstacles; pilot input cancels assistance. The reserved-area data file is empty until the author supplies main-area locations. Existing generation versions are preserved for prototype seed slots.

This **is not the finished world or main game**: the map is an unreviewed image-derived approximation with synthetic heights, biome colors and an approximate Draxen test spawn. Its projection, terrain detail, water, buildings, streaming/LOD and collisions need substantial work. Landings use approximations rather than a full physics swept-volume test. Mobile performance, device input and flight feel are untested. Story, authored areas, turbo, and campaign saves are not implemented. See `docs/WORLD_MAP_NOTES.md` for details and provenance.
