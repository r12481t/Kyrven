extends RefCounted
## Prototype save-slot seed records, separate from campaign/story persistence.
## Never silently regenerate an existing or unreadable seed.
const FORMAT_VERSION := 1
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
	err = file.save(path)
	if err != OK:
		return {"ok": false, "error": "Cannot save slot: %s" % error_string(err)}
	return {"ok": true, "seed": seed_value}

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
	var seed_value = file.get_value("world", "seed", null)
	if typeof(seed_value) != TYPE_INT:
		return {"ok": false, "error": "Invalid world seed"}
	return {"ok": true, "seed": seed_value}
