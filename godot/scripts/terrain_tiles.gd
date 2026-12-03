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

# Reflect over each pole and rotate longitude by 180 degrees. This addresses
# immediately adjacent geographic cells; dense polar sampling and visual LOD
# still require a dedicated polar strategy.
static func offset_tile(center: Vector2i, dx: int, dy: int) -> Vector2i:
	var x := center.x + dx
	var y := center.y + dy
	if y < 0:
		y = -y - 1
		x += LON_COLUMNS / 2
	elif y >= LAT_ROWS:
		y = 2 * LAT_ROWS - y - 1
		x += LON_COLUMNS / 2
	return Vector2i(posmod(x, LON_COLUMNS), clampi(y, 0, LAT_ROWS - 1))

static func neighborhood(center: Vector2i, radius: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var r := clampi(radius, 0, 32)
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var key := offset_tile(center, dx, dy)
			if not result.has(key):
				result.append(key)
	return result
