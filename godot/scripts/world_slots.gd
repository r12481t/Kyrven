extends RefCounted
## Prototype save-slot seed records, separate from campaign/story persistence.
## Never silently regenerate an existing or unreadable seed.
const FORMAT_VERSION := 1
const GENERATOR_VERSION := 3
const TERRAIN_VERSION := 1
const Geo = preload("res://scripts/planet_coordinates.gd")
var directory := "user://world_slots"

func _valid_slot(slot: String) -> bool:
	if slot.is_empty() or slot.length() > 32:
		return false
	for c in slot:
		if not (c >= "a" and c <= "z") and not (c >= "0" and c <= "9") and c != "_" and c != "-":
			return false
	return true

func _path(slot: String) -> String:
	return directory.path_join(slot + ".cfg")

func create(slot: String, seed_value: int) -> Dictionary:
	if not _valid_slot(slot):
		return {"ok": false, "error": "Invalid slot name"}
	var path := _path(slot)
	if FileAccess.file_exists(path):
		return {"ok": false, "error": "Slot already exists"}
	var err := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	if err != OK:
		return {"ok": false, "error": "Cannot create save directory: %s" % error_string(err)}
	var file := ConfigFile.new()
	file.set_value("world", "format", FORMAT_VERSION)
	file.set_value("world", "seed", seed_value)
	file.set_value("world", "generator", GENERATOR_VERSION)
	file.set_value("world", "terrain", TERRAIN_VERSION)
	# Write a temporary file first so a crash during serialization cannot leave
	# a partially written slot that appears to be valid. This assumes one
	# game process manages slots; it is not a multi-process locking protocol.
	var temporary := path + ".pending-" + str(Time.get_ticks_usec())
	err = file.save(temporary)
	if err != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary))
		return {"ok": false, "error": "Cannot save slot: %s" % error_string(err)}
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary))
		return {"ok": false, "error": "Slot already exists"}
	err = DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary), ProjectSettings.globalize_path(path))
	if err != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary))
		return {"ok": false, "error": "Cannot finalize slot: %s" % error_string(err)}
	return {"ok": true, "seed": seed_value, "generator": GENERATOR_VERSION, "terrain": TERRAIN_VERSION}

func create_random(slot: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return create(slot, rng.randi())

func load_slot(slot: String) -> Dictionary:
	if not _valid_slot(slot):
		return {"ok": false, "error": "Invalid slot name"}
	var file := ConfigFile.new()
	var err := file.load(_path(slot))
	if err != OK:
		return {"ok": false, "error": "Cannot read slot: %s" % error_string(err)}
	if file.get_value("world", "format", null) != FORMAT_VERSION:
		return {"ok": false, "error": "Unsupported save format"}
	# Records written before this field existed used version 1 as well.
	var generator_version = file.get_value("world", "generator", 1)
	if typeof(generator_version) != TYPE_INT or generator_version < 1 or generator_version > GENERATOR_VERSION:
		return {"ok": false, "error": "Unsupported world generator version"}
	var terrain_version = file.get_value("world", "terrain", 1)
	if typeof(terrain_version) != TYPE_INT or terrain_version != TERRAIN_VERSION:
		return {"ok": false, "error": "Unsupported terrain version"}
	var seed_value = file.get_value("world", "seed", null)
	if typeof(seed_value) != TYPE_INT:
		return {"ok": false, "error": "Invalid world seed"}
	var result := {"ok": true, "seed": seed_value, "generator": generator_version, "terrain": terrain_version}
	if file.has_section_key("flight", "state"):
		var flight = file.get_value("flight", "state")
		if typeof(flight) != TYPE_DICTIONARY:
			return {"ok": false, "error": "Invalid flight state"}
		flight = flight.duplicate()
		# ConfigFile's normal numeric formatter can truncate geographic floats
		# enough to shift the craft metres. New records use precise strings;
		# accept earlier numeric prototype records for compatibility.
		for key in ["latitude", "longitude", "height"]:
			if typeof(flight.get(key)) == TYPE_STRING:
				if not flight[key].is_valid_float():
					return {"ok": false, "error": "Invalid flight coordinate"}
				flight[key] = float(flight[key])
		if not _valid_flight(flight):
			return {"ok": false, "error": "Invalid flight state"}
		result["flight"] = flight
	return result

# Flight state is optional and distinct from the undetermined campaign save.
# Coordinates use the craft's local geographic frame, not a single-precision
# planet-centered vector. Invalid data is rejected rather than silently reset.
func _valid_flight(state) -> bool:
	if typeof(state) != TYPE_DICTIONARY:
		return false
	for key in ["latitude", "longitude", "height", "throttle"]:
		var value = state.get(key)
		if typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT:
			return false
		if not is_finite(float(value)):
			return false
	if absf(float(state.latitude)) > PI / 2.0 or absf(float(state.longitude)) > PI:
		return false
	# Reject positions inside the planet center and absurd/corrupt magnitudes
	# that would overflow the coordinate calculations. This is a safety bound,
	# not a gameplay limit for the user's future orbit/turbo design.
	if float(state.height) <= -Geo.RADIUS_METERS or float(state.height) > 1.0e12:
		return false
	if float(state.throttle) < 0.0 or float(state.throttle) > 1.0:
		return false
	var velocity = state.get("velocity")
	var orientation = state.get("orientation")
	if typeof(velocity) != TYPE_VECTOR3 or not velocity.is_finite() or typeof(orientation) != TYPE_QUATERNION:
		return false
	if not is_finite(orientation.x) or not is_finite(orientation.y) or not is_finite(orientation.z) or not is_finite(orientation.w):
		return false
	return absf(orientation.length() - 1.0) < 0.01

func save_flight(slot: String, state: Dictionary) -> Dictionary:
	if not _valid_flight(state):
		return {"ok": false, "error": "Invalid flight state"}
	var existing := load_slot(slot)
	if not existing.ok:
		return existing
	var path := _path(slot)
	var file := ConfigFile.new()
	var err := file.load(path)
	if err != OK:
		return {"ok": false, "error": "Cannot read slot: %s" % error_string(err)}
	var encoded := state.duplicate()
	for key in ["latitude", "longitude", "height"]:
		encoded[key] = String.num(float(state[key]), 15)
	file.set_value("flight", "state", encoded)
	var temporary := path + ".pending-" + str(Time.get_ticks_usec())
	err = file.save(temporary)
	if err == OK:
		err = DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary), ProjectSettings.globalize_path(path))
	if err != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary))
		return {"ok": false, "error": "Cannot save flight: %s" % error_string(err)}
	return {"ok": true}
