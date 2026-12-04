# Kyrven world map reference

`../../docs/kyrven-world-map-reference.png` is the user's supplied map. Match its coastlines and biomes as closely as practical; terrain must not depend on the settlement seed. The picture is an illustration, not a georeferenced heightmap or an unambiguous spherical projection. The unseen side is mostly ocean; do not claim a faithful reconstruction without review.

- Intended in-game diameter: approximately 12,740 km. Turbo for shorter travel is planned by the user, but its rules and speed are still being drafted.
- Labels name regions, not automatically handmade areas. The user is developing reserved zones and story details; do not invent them. The approximate Draxen sandbox spawn is not a story location.
- Structure placement depends on a per-playthrough seed; fixed areas must be excluded. Assisted landing is player-triggered and must reject obstructed ground.

## Prototype status

`godot/tools/derive_map_prototype.py` creates `assets/world/map-prototype.png` from the artwork using Pillow, image-color thresholds and an assumed rectangular projection onto one hemisphere. Labels and shadows cause errors; the method misses some snow and land, and the illustrated brightness is **not measured elevation**. Heights, detail and biome colors are provisional. This requires manual correction and review before it can be called the fixed final map. The image-derived sampler is independent of the settlement seed.

`world_test_menu.tscn` and `world_test.tscn` are opt-in experimental scenes, not the default game. They connect the sampler to coarse spherical tile meshes, rudimentary local-origin rebasing, conservative building collisions, simple seed-based placeholder settlement silhouettes, a landing assist, and geographic placements of the original faceted clouds. The menu stores a seed, generator version and terrain version per slot; Save & Exit also stores the prototype flight state. It does not save story or campaign state, and progress since the last explicit save can be lost on interruption. `data/reserved_areas.json` is intentionally empty; the sandbox refuses to place structures if the file is invalid. Coordinates and placement formulas are prototypes.

`planet_model.gd` is an older isolated 2,000-unit mathematical prototype, not the 12,740 km world. The newer coordinate and tile code uses the intended full radius. Terrain vertex sampling is spread across frames but remains on the main thread, and final mesh uploads and settlement generation are synchronous. Angular tiles converge at the poles despite reflected neighbor addressing and footprint preloading, meshes have no distance-aware LOD, and coarse mesh contact/obstacle tests do not establish full physics safety. The collision/landing system has not been validated on a phone or with human flight testing. No completed map fidelity, real-device performance, or production-ready APK is claimed.

Cloud streaming now adds two experimental sparse outer tiers using lower-facet versions of the original cloud generator. At the equator they extend roughly 4 km and 20 km, subject to the camera far plane and planetary horizon; actual visible range depends on altitude. Streamed cloud instances fade in and out over time, but LOD transitions, transparency sorting and polar density are not yet fully resolved; mobile performance and visual quality require device testing. The original near meshes are unchanged.

Clouds now use three provisional altitude bands with larger faceted clusters, including in the standalone flight test. Placement remains fixed geographically. The broad batch bounds reduce whole-batch frustum-culling pops during rotation, but tile/LOD changes can still pop and the cloudscape is not physically simulated. Sizes, altitude, visibility and performance require visual review and mobile profiling.


Near the aircraft, draft ground uses fixed-geography visual rock and shrub clusters plus multi-scale color variation to help convey scale. These are cosmetic, have no collision or effect on landing, and are not authoritative biome artwork. They are limited to a small area, do not cover the poles correctly, and remain subject to map corrections, visual review, and phone performance tests.

Manual ground contact uses trial limits of 5 degrees slope and attitude, 2 m/s downward and 3 m/s horizontal speed, plus clear land and a sampled footprint. A failed contact freezes the prototype craft and shows Restart Flight; the tests use approximate coarse terrain and conservative obstacles rather than production craft physics. Ground-distance HUD and warnings were removed on request; cosmetic terrain details remain non-colliding.

Streamed terrain tiles, decorative details, placeholder buildings and clouds now fade in/out rather than being removed or inserted at full opacity. Retiring terrain and buildings stop contributing to collision/readiness while their visuals fade, and newly loaded terrain/buildings must become visible before the aircraft may enter. This reduces streaming pops but does not guarantee zero popping or stutter: CPU work, transparency sorting, LOD and polar coverage still need real-device testing.
