# Kyrven world map reference

`../../docs/kyrven-world-map-reference.png` is the map supplied by the user. Treat the depicted coastlines and biomes as closely as practical as the fixed world geography, independent of settlement seed. The image is an illustration, not a georeferenced heightmap or unambiguous complete globe projection; its hidden or unspecified side is mostly ocean. Do not claim a faithful spherical reconstruction until the projection and approximation have been reviewed.

- The intended planet diameter is approximately 12,740 km in-game. The user plans a turbo mode for shorter long-distance travel; its design is still being drafted. Do not invent its rules or speed.
- Named labels denote regions; they are not automatically individual fixed, handmade main areas. The user is still developing reserved zones and world story details. Do not invent their locations or story.
- The free-flight test spawn should be in the Draxen region. This is not a story spawn or a reserved zone.
- Settlements and other structures are generated from a per-playthrough seed; terrain is the same across playthroughs. Assisted landing is player-triggered and must reject ground obstructed by buildings.
- Existing `planet_model.gd` is an isolated, deliberately temporary math prototype. Its 2,000-unit radius, abstract height function and seed storage do not implement the above planet, map or save requirements and are not connected to flight. A planet-scale coordinate/precision and streaming design will be needed; do not simply switch its radius and claim full-scale world support.

## Full-scale foundation

`planet_coordinates.gd` converts double-precision scalar latitude, longitude and altitude to a small local render frame using the intended radius. `terrain_tiles.gd` defines wrapped geographic tile addresses only; it does not stream, load or render terrain. Neither module is wired to the flight scene. Godot Vector3 is normally single precision, so local-origin rebasing and bounded local coordinates remain necessary. At the poles, tile rows are clipped rather than providing a complete neighborhood topology; a distance-aware streaming/LOD strategy and map projection remain open.

`terrain_mesh.gd` and `terrain_stream.gd` provide an opt-in, synchronous tile-mesh prototype around a local origin. It renders a featureless sea-level sphere, not the supplied map, and is not connected to the flight scene. Tile boundaries and load/unload planning have automated tests. It has no collision, LOD, automatic origin rebasing, threaded generation, globe horizon view or device performance validation.

`settlement_generator.gd` now supplies versioned, per-tile seed-dependent building candidates to an injected terrain sampler and reservation predicate. `landing_assist.gd` supplies a bounded local-frame descent with slope, speed, altitude and repeated obstruction checks. Both are standalone foundation modules, not connected to gameplay, the map or physics; their numerical settings and architecture are temporary. A real implementation must supply accurate land/elevation/normal data, test the craft's full swept volume against obstacles, wire up inputs and physics, generate actual buildings, persist a seed per save, and validate gameplay and performance.
