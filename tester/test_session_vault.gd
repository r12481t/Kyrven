extends SceneTree
const Vault = preload("res://session_vault.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var password_bytes := "password".to_utf8_buffer()
	var salt := "salt".to_utf8_buffer()
	if Vault._pbkdf2(password_bytes, salt, 1).hex_encode() != "120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b" or Vault._pbkdf2(password_bytes, salt, 2).hex_encode() != "ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43":
		printerr("FAIL: PBKDF2-SHA256 known vectors")
		quit(1)
		return
	var phrase := "test recovery phrase only"
	var source := {"client_id": "public-client-id", "refresh_token": "fixture-not-a-real-token"}
	var sealed: Dictionary = Vault.seal(phrase, source)
	if not sealed.ok or sealed.bytes.get_string_from_utf8().contains(source.refresh_token):
		printerr("FAIL: seal did not produce a private envelope")
		quit(1)
		return
	var opened: Dictionary = Vault.open(phrase, sealed.bytes)
	if not opened.ok or opened.record != source:
		printerr("FAIL: recovery envelope round trip")
		quit(1)
		return
	var corrupted: PackedByteArray = sealed.bytes.duplicate()
	corrupted[40] ^= 1
	if Vault.open(phrase, corrupted).ok or Vault.open("wrong recovery phrase", sealed.bytes).ok:
		printerr("FAIL: incorrect or tampered recovery must be rejected")
		quit(1)
		return
	if Vault.seal("short", source).ok or Vault.open(phrase, PackedByteArray([1, 2, 3])).ok:
		printerr("FAIL: invalid recovery material accepted")
		quit(1)
		return
	print("Recovery envelope known-vector and tamper tests passed")
	quit(0)
