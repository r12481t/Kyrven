extends RefCounted
## Deterministic candidate buildings for one geographic tile. World positions are
## latitude/longitude/height dictionaries, not planet-centered Vector3 values.
## The caller supplies fixed terrain and exclusion tests. This is not yet wired
## to gameplay or the authored map. Generation parameters are provisional.
const Tiles = preload("res://scripts/terrain_tiles.gd")
const Geo = preload("res://scripts/planet_coordinates.gd")
const GENERATOR_VERSION := 3

# The integer mixing here is deliberately defined rather than using hash(), so
# results do not depend on dictionary iteration order or the global RNG state.
static func _tile_seed(world_seed: int, tile: Vector2i, version: int = GENERATOR_VERSION) -> int:
	var seed_bits := (world_seed & 0x7fffffff) if version == 1 else world_seed
	var mixed := seed_bits ^ (tile.x * 73856093) ^ (tile.y * 19349663) ^ (version * 83492791)
	return (mixed & 0x7fffffff) if version == 1 else mixed

# sample_terrain(lat, lon) => {"height": float, "slope_degrees": float,
# "land": bool}; is_reserved(lat, lon, radius_m) => bool.
# A tile owns its buildings and maintains a margin to avoid cross-tile overlap.
static func generate(world_seed: int, tile: Vector2i, sample_terrain: Callable, is_reserved: Callable, version: int = GENERATOR_VERSION) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if version < 1 or version > GENERATOR_VERSION:
		return result
	if tile.y < 0 or tile.y >= Tiles.LAT_ROWS:
		return result
	var rng := RandomNumberGenerator.new()
	rng.seed = _tile_seed(world_seed, Vector2i(posmod(tile.x, Tiles.LON_COLUMNS), tile.y), version)
	# Sparse settlement chance per tile. This is not an authored settlement map.
	if rng.randf() >= 0.18:
		return result
	var center_x := rng.randf_range(0.2, 0.8)
	var center_y := rng.randf_range(0.2, 0.8)
	var centers: Array[Vector2] = []
	for attempt in 80:
		if result.size() >= 8:
			break
		# Version 3 groups buildings into a more compact settlement; earlier
		# generators keep their original distribution for existing saves.
		var spread := 0.01 if version >= 3 else 0.08
		var x := center_x + rng.randf_range(-spread, spread)
		var y := center_y + rng.randf_range(-spread, spread)
		var latitude := -PI / 2.0 + PI * (float(tile.y) + y) / float(Tiles.LAT_ROWS)
		var longitude := Geo.wrap_longitude(-PI + TAU * (float(posmod(tile.x, Tiles.LON_COLUMNS)) + x) / float(Tiles.LON_COLUMNS))
		# Avoid polar convergence until an alternative tile scheme is implemented.
		if absf(latitude) > deg_to_rad(80.0):
			continue
		var sample: Dictionary = sample_terrain.call(latitude, longitude)
		if not sample.get("land", false) or float(sample.get("slope_degrees", 90.0)) > 8.0:
			continue
		var footprint := rng.randf_range(8.0, 14.0)
		if is_reserved.call(latitude, longitude, footprint):
			continue
		var local := Vector2(x * 11117.0 * cos(latitude), y * 11117.0)
		var clear := true
		for prior in centers:
			if local.distance_to(prior) < 35.0:
				clear = false
				break
		if not clear:
			continue
		centers.append(local)
		var building := {"latitude": latitude, "longitude": longitude, "height": float(sample.get("height", 0.0)), "radius": footprint, "building_height": rng.randf_range(7.0, 22.0), "rotation": rng.randf_range(0.0, TAU)}
		if version >= 3:
			# A separate RNG prevents appearance decisions from perturbing the
			# placement stream for subsequent buildings.
			var appearance := RandomNumberGenerator.new()
			appearance.seed = _tile_seed(world_seed, tile, version) ^ (attempt * 2654435761)
			building["variant"] = appearance.randi_range(0, 2)
		result.append(building)
	return result
