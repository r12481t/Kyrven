extends RefCounted
## Prototype save-slot seed records, separate from campaign/story persistence.
## Never silently regenerate an existing or unreadable seed.
const FORMAT_VERSION := 1
const GENERATOR_VERSION := 3
const TERRAIN_VERSION := 1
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
	return {"ok": true, "seed": seed_value, "generator": generator_version, "terrain": terrain_version}
