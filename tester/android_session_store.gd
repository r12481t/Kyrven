extends RefCounted
## Adapter for the Android Keystore plugin. No plaintext fallback.
var _native: Object
var _backup := {}
var _latest := {}

func _init(native: Object) -> void:
	_native = native

func write_session(record: Dictionary) -> bool:
	if _native == null:
		return false
	_latest = record.duplicate(true)
	var stored := _latest.duplicate(true)
	if not _backup.is_empty():
		stored["recovery"] = _backup.duplicate(true)
	return bool(_native.saveSession(JSON.stringify(stored)))

func read_session() -> Dictionary:
	if _native == null:
		return {}
	var raw: String = _native.readSession()
	if raw.is_empty() or raw.length() > 32768:
		return {}
	var parsed: Variant = JSON.parse_string(raw)
	if not parsed is Dictionary:
		return {}
	_backup = {}
	var recovery = parsed.get("recovery", {})
	if recovery is Dictionary and recovery.get("phrase") is String and recovery.get("uri") is String:
		_backup = recovery.duplicate(true)
	parsed.erase("recovery")
	_latest = parsed.duplicate(true)
	return parsed

func set_recovery(uri: String, phrase: String) -> bool:
	if not uri.begins_with("content://") or phrase.length() < 16 or phrase.length() > 256 or _latest.is_empty():
		return false
	var previous := _backup
	_backup = {"uri": uri, "phrase": phrase}
	if not write_session(_latest):
		_backup = previous
		return false
	return true

func recovery() -> Dictionary:
	return _backup.duplicate(true)

func clear_session() -> bool:
	_backup = {}
	_latest = {}
	return bool(_native.clearSession()) if _native != null else false
