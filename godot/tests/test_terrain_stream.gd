extends SceneTree
const Tiles = preload("res://scripts/terrain_tiles.gd")
const MeshBuilder = preload("res://scripts/terrain_mesh.gd")
const Stream = preload("res://scripts/terrain_stream.gd")
const Geo = preload("res://scripts/planet_coordinates.gd")
var failed := false

func _initialize() -> void:
	var lat := 0.0
	var lon := 0.0
	var tile := Tiles.tile_for(lat, lon)
	var mesh: ArrayMesh = MeshBuilder.build(tile, lat, lon)
	var arrays := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var n: int = MeshBuilder.SUBDIVISIONS
	_check(vertices.size() == (n + 1) * (n + 1), "mesh vertex count")
	_check(indices.size() == n * n * 6, "mesh triangle count")
	var face_normal := (vertices[indices[1]] - vertices[indices[0]]).cross(vertices[indices[2]] - vertices[indices[0]])
	_check(face_normal.dot(normals[indices[0]]) < 0.0, "clockwise faces point outward")
	var point: Dictionary = MeshBuilder.sample_surface(lat, lon, lat, lon, 0.0)
	_check(point.point.length() < 0.01 and point.normal.dot(Vector3.UP) > 0.99, "surface query follows mesh at origin")
	var next: ArrayMesh = MeshBuilder.build(Vector2i(tile.x + 1, tile.y), lat, lon)
	var next_vertices: PackedVector3Array = next.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for y in n + 1:
		_check(vertices[y * (n + 1) + n].distance_to(next_vertices[y * (n + 1)]) < 0.001, "neighbor seams match")
	var edge: ArrayMesh = MeshBuilder.build(Vector2i(Tiles.LON_COLUMNS - 1, tile.y), lat, PI)
	var wrap: ArrayMesh = MeshBuilder.build(Vector2i(0, tile.y), lat, PI)
	var ev: PackedVector3Array = edge.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var wv: PackedVector3Array = wrap.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for y in n + 1:
		_check(ev[y * (n + 1) + n].distance_to(wv[y * (n + 1)]) < 0.001, "dateline seams match")
	var job = MeshBuilder.BuildJob.new(tile, lat, lon, 0.0, null)
	_check(not job.advance(4) and job.next_row == 4, "partial tile generation obeys row budget")
	while not job.advance(4):
		pass
	_check(job.result.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] == vertices, "incremental and synchronous mesh vertices match")
	_check(job.result.surface_get_arrays(0)[Mesh.ARRAY_INDEX] == indices, "incremental and synchronous mesh indices match")
	var staged = Stream.new()
	staged.set_origin(lat, lon)
	staged.plan(lat, lon)
	_check(staged.build_incremental(4) == 0 and staged.active_job.next_row == 4, "stream advances partial tile")
	var new_origin_lat := deg_to_rad(0.01)
	var new_origin_lon := deg_to_rad(0.02)
	var frame: Basis = Geo.frame_rotation(lat, lon, new_origin_lat, new_origin_lon)
	var offset: Vector3 = Geo.to_local(lat, lon, 0.0, new_origin_lat, new_origin_lon, 50.0)
	staged.rebase(new_origin_lat, new_origin_lon, 50.0, frame, offset)
	while staged.active_job != null:
		staged.build_incremental(4)
	var staged_node = staged.loaded[tile]
	_check((staged_node.transform * vertices[0]).distance_to(offset) < 0.02, "partially built tile survives origin rebase")
	staged.plan(lat, lon)
	staged.build_incremental(4)
	_check(staged.active_job != null, "next partial tile started")
	staged.plan(lat, deg_to_rad(1.0))
	_check(staged.active_job == null, "unwanted partial tile is canceled")
	staged.free()
	var stream = Stream.new()
	stream.material = StandardMaterial3D.new()
	stream.set_origin(lat, lon)
	stream.plan(lat, lon)
	_check(stream.pending.size() == 9 and stream.pending[0] == tile, "plan prioritizes center")
	_check(stream.build_pending(2) == 2 and stream.loaded.size() == 2, "build budget")
	var kept = stream.loaded[tile]
	_check(stream.visuals[tile] == 0.0, "new terrain starts faded out")
	stream.advance_fades(0.5)
	_check(absf(stream.visuals[tile] - 0.5) < 0.001, "terrain gradually fades in")
	stream.advance_fades(0.5)
	_check(absf(stream.visuals[tile] - 1.0) < 0.001, "terrain becomes fully visible")
	_check(kept.material_override == stream.material, "fully visible terrain uses opaque material")
	var original_vertex: Vector3 = kept.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX][0]
	var new_lat := deg_to_rad(0.01)
	var new_lon := deg_to_rad(0.02)
	var rotation: Basis = Geo.frame_rotation(lat, lon, new_lat, new_lon)
	var shift: Vector3 = Geo.to_local(lat, lon, 0.0, new_lat, new_lon, 50.0)
	stream.rebase(new_lat, new_lon, 50.0, rotation, shift)
	var rebased_vertex: Vector3 = kept.transform * original_vertex
	var expected_vertex: Vector3 = Geo.to_local(lat, lon, 0.0, new_lat, new_lon, 50.0)
	_check(rebased_vertex.distance_to(expected_vertex) < 0.02, "rebased terrain vertex agrees with geographic position")
	_check(stream.loaded[tile] == kept, "rebase retains terrain mesh")
	# A tile built after rebasing must share an edge with the retained tile.
	var adjacent: ArrayMesh = MeshBuilder.build(Vector2i(tile.x + 1, tile.y), new_lat, new_lon, 50.0)
	var new_vertices: PackedVector3Array = adjacent.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var old_vertices: PackedVector3Array = kept.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for y in n + 1:
		_check((kept.transform * old_vertices[y * (n + 1) + n]).distance_to(new_vertices[y * (n + 1)]) < 0.02, "rebased and new tile edges meet")
	stream.plan(lat, lon)
	_check(stream.pending.size() == 7, "replanning retains loaded tiles")
	stream.plan(lat, deg_to_rad(1.0))
	_check(stream.loaded.is_empty() and stream.pending.size() == 9, "unloads distant tiles from readiness")
	_check(stream.retiring.has(tile), "retired terrain remains visible during fade out")
	stream.advance_fades(0.5)
	_check(absf(stream.visuals[tile] - 0.5) < 0.001, "terrain fades out gradually")
	_check(kept.material_override != stream.material, "fading terrain uses a separate transparent material")
	stream.plan(lat, lon)
	_check(stream.loaded[tile] == kept and absf(stream.visuals[tile] - 0.5) < 0.001, "returning revives fading terrain without a pop")
	stream.plan(lat, deg_to_rad(1.0))
	stream.advance_fades(1.0)
	_check(not stream.retiring.has(tile), "fully faded terrain is removed")
	stream.build_pending(1)
	stream.set_origin(lat, lon)
	_check(stream.loaded.is_empty() and stream.pending.is_empty(), "rebasing clears old tiles")
	stream.free()
	if not failed:
		print("Terrain mesh and streaming tests passed")
	quit(1 if failed else 0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failed = true
