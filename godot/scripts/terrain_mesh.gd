extends RefCounted
## Temporary sea-level sphere tiles. No map heights, materials or collision yet.
## Vertices are generated in a shared nearby local origin, never planet-centered.
const Geo = preload("res://scripts/planet_coordinates.gd")
const Tiles = preload("res://scripts/terrain_tiles.gd")
const SUBDIVISIONS := 16

static func build(tile: Vector2i, origin_lat: float, origin_lon: float, origin_height: float = 0.0, terrain = null) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var stride := SUBDIVISIONS + 1
	for y in stride:
		# Integer lattice indices make shared edges evaluate identically.
		var lat := -PI / 2.0 + PI * float(tile.y * SUBDIVISIONS + y) / float(Tiles.LAT_ROWS * SUBDIVISIONS)
		for x in stride:
			var longitude_index := posmod(tile.x * SUBDIVISIONS + x, Tiles.LON_COLUMNS * SUBDIVISIONS)
			var lon := -PI + TAU * float(longitude_index) / float(Tiles.LON_COLUMNS * SUBDIVISIONS)
			var surface_height: float = terrain.height(lat, lon) if terrain != null else 0.0
			vertices.append(Geo.to_local(lat, lon, surface_height, origin_lat, origin_lon, origin_height))
			var dlon := Geo.wrap_longitude(lon - origin_lon)
			var east := cos(lat) * sin(dlon)
			var north := cos(origin_lat) * sin(lat) - sin(origin_lat) * cos(lat) * cos(dlon)
			var up := sin(origin_lat) * sin(lat) + cos(origin_lat) * cos(lat) * cos(dlon)
			normals.append(terrain.normal(lat, lon, origin_lat, origin_lon, origin_height) if terrain != null else Vector3(east, up, -north).normalized())
	for y in SUBDIVISIONS:
		for x in SUBDIVISIONS:
			var a := y * stride + x
			var b := a + 1
			var c := a + stride
			var d := c + 1
			# Godot uses clockwise front faces. Order faces outward.
			indices.append_array(PackedInt32Array([a, c, b, b, c, d]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
