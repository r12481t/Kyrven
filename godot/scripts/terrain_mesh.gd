extends RefCounted
## Temporary sea-level sphere tiles. No map heights, materials or collision yet.
## Vertices are generated in a shared nearby local origin, never planet-centered.
const Geo = preload("res://scripts/planet_coordinates.gd")
const Tiles = preload("res://scripts/terrain_tiles.gd")
const SUBDIVISIONS := 32

# Vertex work may be spread across frames. This bounds the number of sampled
# rows, not wall-clock time: mesh upload/indices remain synchronous.
class BuildJob extends RefCounted:
	var tile: Vector2i
	var origin_lat: float
	var origin_lon: float
	var origin_height: float
	var terrain
	var next_row := 0
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var result: ArrayMesh

	func _init(key: Vector2i, latitude: float, longitude: float, height: float, source) -> void:
		tile = key
		origin_lat = latitude
		origin_lon = longitude
		origin_height = height
		terrain = source

	func advance(row_budget: int) -> bool:
		if result != null:
			return true
		var end_row := mini(SUBDIVISIONS + 1, next_row + maxi(0, row_budget))
		for y in range(next_row, end_row):
			var lat := -PI / 2.0 + PI * float(tile.y * SUBDIVISIONS + y) / float(Tiles.LAT_ROWS * SUBDIVISIONS)
			for x in SUBDIVISIONS + 1:
				var longitude_index := posmod(tile.x * SUBDIVISIONS + x, Tiles.LON_COLUMNS * SUBDIVISIONS)
				var lon := -PI + TAU * float(longitude_index) / float(Tiles.LON_COLUMNS * SUBDIVISIONS)
				var surface_height: float = terrain.height(lat, lon) if terrain != null else 0.0
				vertices.append(Geo.to_local(lat, lon, surface_height, origin_lat, origin_lon, origin_height))
				var dlon := Geo.wrap_longitude(lon - origin_lon)
				var east := cos(lat) * sin(dlon)
				var north := cos(origin_lat) * sin(lat) - sin(origin_lat) * cos(lat) * cos(dlon)
				var up := sin(origin_lat) * sin(lat) + cos(origin_lat) * cos(lat) * cos(dlon)
				normals.append(terrain.normal(lat, lon, origin_lat, origin_lon, origin_height) if terrain != null else Vector3(east, up, -north).normalized())
				if terrain != null:
					colors.append(terrain.color(lat, lon))
					uvs.append(Vector2(float(tile.x * SUBDIVISIONS + x) / float(Tiles.LON_COLUMNS * SUBDIVISIONS), float(tile.y * SUBDIVISIONS + y) / float(Tiles.LAT_ROWS * SUBDIVISIONS)))
		next_row = end_row
		if next_row <= SUBDIVISIONS:
			return false
		var indices := PackedInt32Array()
		var stride := SUBDIVISIONS + 1
		for y in SUBDIVISIONS:
			for x in SUBDIVISIONS:
				var a := y * stride + x
				var b := a + 1
				var c := a + stride
				var d := c + 1
				indices.append_array(PackedInt32Array([a, c, b, b, c, d]))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		if terrain != null:
			arrays[Mesh.ARRAY_COLOR] = colors
			arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = indices
		result = ArrayMesh.new()
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return true

static func build(tile: Vector2i, origin_lat: float, origin_lon: float, origin_height: float = 0.0, terrain = null) -> ArrayMesh:
	var job := BuildJob.new(tile, origin_lat, origin_lon, origin_height, terrain)
	job.advance(SUBDIVISIONS + 1)
	return job.result

# Query the same coarse triangle that is drawn, rather than the underlying
# height function between its vertices. This keeps the craft and buildings on
# the visible mesh. Coordinates and materials remain prototype quality.
static func sample_surface(latitude: float, longitude: float, origin_lat: float, origin_lon: float, origin_height: float, terrain = null) -> Dictionary:
	var columns := Tiles.LON_COLUMNS * SUBDIVISIONS
	var rows := Tiles.LAT_ROWS * SUBDIVISIONS
	var gx := fposmod(longitude + PI, TAU) / TAU * float(columns)
	var gy := clampf((latitude + PI / 2.0) / PI * float(rows), 0.0, float(rows) - 0.000001)
	var ix := floori(gx)
	var iy := floori(gy)
	var fx := gx - float(ix)
	var fy := gy - float(iy)
	var corners: Array[Vector2i]
	var weights: Array[float]
	if fx + fy <= 1.0:
		corners = [Vector2i(ix, iy), Vector2i(ix, iy + 1), Vector2i(ix + 1, iy)]
		weights = [1.0 - fx - fy, fy, fx]
	else:
		corners = [Vector2i(ix + 1, iy), Vector2i(ix, iy + 1), Vector2i(ix + 1, iy + 1)]
		weights = [1.0 - fy, 1.0 - fx, fx + fy - 1.0]
	var points: Array[Vector3] = []
	var point := Vector3.ZERO
	for i in 3:
		var lat := -PI / 2.0 + PI * float(corners[i].y) / float(rows)
		var lon := -PI + TAU * float(posmod(corners[i].x, columns)) / float(columns)
		var h: float = terrain.height(lat, lon) if terrain != null else 0.0
		var vertex: Vector3 = Geo.to_local(lat, lon, h, origin_lat, origin_lon, origin_height)
		points.append(vertex)
		point += vertex * weights[i]
	var normal := -(points[1] - points[0]).cross(points[2] - points[0]).normalized()
	return {"point": point, "normal": normal}
