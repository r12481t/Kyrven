extends RefCounted
## Adapter for the Android Keystore plugin. No plaintext fallback.
var _native: Object

func _init(native: Object) -> void:
	_native = native

func write_session(record: Dictionary) -> bool:
	if _native == null:
		return false
	return bool(_native.saveSession(JSON.stringify(record)))

func read_session() -> Dictionary:
	if _native == null:
		return {}
	var raw: String = _native.readSession()
	if raw.is_empty() or raw.length() > 32768:
		return {}
	var parsed: Variant = JSON.parse_string(raw)
	return parsed if parsed is Dictionary else {}

func clear_session() -> bool:
	return bool(_native.clearSession()) if _native != null else false
