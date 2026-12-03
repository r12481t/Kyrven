extends RefCounted
## Unreviewed map extraction, NOT an authoritative cartographic projection.
## Independent of settlement seed. Back hemisphere and polar margins are ocean.
const MAP_TEXTURE = preload("res://assets/world/map-prototype.png")
const Geo = preload("res://scripts/planet_coordinates.gd")
var image: Image = MAP_TEXTURE.get_image()
var terrain_noise := FastNoiseLite.new()
var regional_noise := FastNoiseLite.new()

func _init() -> void:
	# Fixed world detail, deliberately unrelated to settlement save seeds.
	terrain_noise.seed = 19281
	terrain_noise.frequency = 0.35
	regional_noise.seed = 78131
	regional_noise.frequency = 0.08

# Bilinear interpolation with longitude wrap and latitude clamp.
func _sample(latitude: float, longitude: float) -> Color:
	var u := fposmod(longitude + PI, TAU) / TAU * float(image.get_width())
	var v := (0.5 - clampf(latitude, -PI / 2.0, PI / 2.0) / PI) * float(image.get_height() - 1)
	var x0 := posmod(floori(u), image.get_width())
	var x1 := posmod(x0 + 1, image.get_width())
	var y0 := clampi(floori(v), 0, image.get_height() - 1)
	var y1 := mini(y0 + 1, image.get_height() - 1)
	var fx := u - floorf(u)
	var fy := v - floorf(v)
	return image.get_pixel(x0, y0).lerp(image.get_pixel(x1, y0), fx).lerp(image.get_pixel(x0, y1).lerp(image.get_pixel(x1, y1), fx), fy)

func height(latitude: float, longitude: float) -> float:
	var pixel := _sample(latitude, longitude)
	# Illustration brightness is not measured elevation. Fixed spherical
	# detail uses planet-centered scalar coordinates in kilometers; the shape
	# does not depend on the settlement seed and wraps continuously.
	var land_weight := smoothstep(0.2, 0.8, pixel.g)
	if land_weight <= 0.0:
		return 0.0
	var scale := Geo.RADIUS_METERS / 1000.0
	var x := scale * cos(latitude) * cos(longitude)
	var y := scale * sin(latitude)
	var z := scale * cos(latitude) * sin(longitude)
	var detail := terrain_noise.get_noise_3d(x, y, z) * 35.0
	# The illustration provides no height data. These broad, fixed landforms
	# are explicitly provisional; photo-derived color is only a rough cue.
	var green_or_rock := smoothstep(0.35, 0.62, pixel.b)
	var pale_highlands := smoothstep(0.70, 0.94, pixel.b)
	var amplitude := 300.0 + 1300.0 * green_or_rock + 1400.0 * pale_highlands
	var regional := (0.5 + 0.5 * regional_noise.get_noise_3d(x, y, z)) * amplitude
	return maxf(0.0, (80.0 + pixel.r * 1100.0 + regional + detail) * land_weight)

# A ground query only needs the land flag. Avoid calculating four extra
# height samples and a slope when the visible triangle already supplies its
# collision normal.
func is_land(latitude: float, longitude: float) -> bool:
	return _sample(latitude, longitude).g >= 0.5

func sample(latitude: float, longitude: float) -> Dictionary:
	var pixel := _sample(latitude, longitude)
	var offset := 100.0 / Geo.RADIUS_METERS
	var ns := (height(latitude + offset, longitude) - height(latitude - offset, longitude)) / 200.0
	var cos_lat := maxf(0.01, absf(cos(latitude)))
	var ew := (height(latitude, longitude + offset / cos_lat) - height(latitude, longitude - offset / cos_lat)) / 200.0
	return {"height": height(latitude, longitude), "land": pixel.g >= 0.5, "slope_degrees": rad_to_deg(atan(sqrt(ns * ns + ew * ew)))}

# Surface normal in the supplied local frame, based on nearby fixed heights.
func normal(latitude: float, longitude: float, origin_lat: float, origin_lon: float, origin_height: float) -> Vector3:
	var dlat := 30.0 / Geo.RADIUS_METERS
	var dlon := dlat / maxf(0.01, absf(cos(latitude)))
	var south := Geo.to_local(latitude - dlat, longitude, height(latitude - dlat, longitude), origin_lat, origin_lon, origin_height)
	var north := Geo.to_local(latitude + dlat, longitude, height(latitude + dlat, longitude), origin_lat, origin_lon, origin_height)
	var west := Geo.to_local(latitude, longitude - dlon, height(latitude, longitude - dlon), origin_lat, origin_lon, origin_height)
	var east := Geo.to_local(latitude, longitude + dlon, height(latitude, longitude + dlon), origin_lat, origin_lon, origin_height)
	return (east - west).cross(north - south).normalized()

# Temporary visualization only; biome artwork has not yet been authored.
func color(latitude: float, longitude: float) -> Color:
	var pixel := _sample(latitude, longitude)
	var sea := Color(0.08, 0.17, 0.25)
	var arid := Color(0.49, 0.36, 0.20)
	var green := Color(0.25, 0.30, 0.19)
	var snow := Color(0.67, 0.70, 0.68)
	var land := arid.lerp(green, smoothstep(0.25, 0.60, pixel.b))
	land = land.lerp(snow, smoothstep(0.66, 0.94, pixel.b))
	return sea.lerp(land, smoothstep(0.2, 0.8, pixel.g))
