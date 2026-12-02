extends RefCounted
## Geographic address scheme for future streamed terrain data, not terrain meshes.
## Lat/lon cells are angular, so their physical width decreases towards the poles.
## No tile contains authored map data yet. Keys are independent of structure seed.
const LAT_ROWS := 1800
const LON_COLUMNS := 3600

static func tile_for(latitude: float, longitude: float) -> Vector2i:
	var lat := clampf(latitude, -PI / 2.0, PI / 2.0)
	var lon := fposmod(longitude + PI, TAU) - PI
	var row := mini(LAT_ROWS - 1, floori((lat + PI / 2.0) / PI * LAT_ROWS))
	var column := posmod(floori((lon + PI) / TAU * LON_COLUMNS), LON_COLUMNS)
	return Vector2i(column, row)

# Rectangular neighborhood with east/west wrap and polar row clipping. This is
# addressing only, not a distance-aware LOD or a complete pole topology.
static func neighborhood(center: Vector2i, radius: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var r := clampi(radius, 0, 32)
	for y in range(maxi(0, center.y - r), mini(LAT_ROWS - 1, center.y + r) + 1):
		for x in range(center.x - r, center.x + r + 1):
			result.append(Vector2i(posmod(x, LON_COLUMNS), y))
	return result
