extends RefCounted
## A deliberately separate prototype seed file; campaign saves are not designed yet.
const PATH := "user://world_seed_v1.cfg"

func load_or_create(path: String = PATH) -> Dictionary:
	var config := ConfigFile.new()
	var error := config.load(path)
	if error == OK:
		var value = config.get_value("world", "seed", null)
		if typeof(value) != TYPE_INT:
			return {"ok": false, "error": "Invalid saved world seed"}
		return {"ok": true, "seed": value}
	if error != ERR_FILE_NOT_FOUND:
		return {"ok": false, "error": "Could not read world seed: %s" % error_string(error)}
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var value := rng.randi()
	config.set_value("world", "seed", value)
	error = config.save(path)
	if error != OK:
		return {"ok": false, "error": "Could not save world seed: %s" % error_string(error)}
	return {"ok": true, "seed": value}
