extends RefCounted
## Portable recovery envelope. Tokens are never placed in unencrypted files.
## PBKDF2-HMAC-SHA256 + AES-256-CBC + encrypt-then-HMAC-SHA256. Authenticate
## before decryption. This implementation needs independent review and Android
## testing before handling sensitive/production credentials.
const MAGIC := "KYRVLT01"
const ITERATIONS := 600000
const SALT_BYTES := 16
const IV_BYTES := 16
const TAG_BYTES := 32
const MAX_BYTES := 32768

static func _pbkdf2(password: PackedByteArray, salt: PackedByteArray, iterations: int) -> PackedByteArray:
	var crypto := Crypto.new()
	var block := salt.duplicate()
	block.append_array(PackedByteArray([0, 0, 0, 1]))
	var u := crypto.hmac_digest(HashingContext.HASH_SHA256, password, block)
	var result := u.duplicate()
	for i in range(1, iterations):
		u = crypto.hmac_digest(HashingContext.HASH_SHA256, password, u)
		for j in 32:
			result[j] ^= u[j]
	return result

static func _keys(passphrase: String, salt: PackedByteArray) -> Array:
	var root := _pbkdf2(passphrase.to_utf8_buffer(), salt, ITERATIONS)
	var crypto := Crypto.new()
	var enc := crypto.hmac_digest(HashingContext.HASH_SHA256, root, "kyrven vault encryption v1".to_utf8_buffer())
	var mac := crypto.hmac_digest(HashingContext.HASH_SHA256, root, "kyrven vault authentication v1".to_utf8_buffer())
	return [enc, mac]

static func seal(passphrase: String, record: Dictionary) -> Dictionary:
	if passphrase.length() < 16 or passphrase.length() > 256:
		return {"ok": false, "error": "Use a recovery phrase of at least 16 characters."}
	if not _valid_record(record):
		return {"ok": false, "error": "No eligible GitHub session to save."}
	var crypto := Crypto.new()
	var salt := crypto.generate_random_bytes(SALT_BYTES)
	var iv := crypto.generate_random_bytes(IV_BYTES)
	if salt.size() != SALT_BYTES or iv.size() != IV_BYTES:
		return {"ok": false, "error": "Secure randomness unavailable."}
	var keys := _keys(passphrase, salt)
	var plain := JSON.stringify(record).to_utf8_buffer()
	var pad := 16 - plain.size() % 16
	for i in pad:
		plain.append(pad)
	var aes := AESContext.new()
	if aes.start(AESContext.MODE_CBC_ENCRYPT, keys[0], iv) != OK:
		return {"ok": false, "error": "Encryption unavailable."}
	var ciphertext := aes.update(plain)
	aes.finish()
	var envelope := MAGIC.to_ascii_buffer()
	envelope.append_array(salt)
	envelope.append_array(iv)
	envelope.append_array(ciphertext)
	envelope.append_array(crypto.hmac_digest(HashingContext.HASH_SHA256, keys[1], envelope))
	return {"ok": true, "bytes": envelope}

static func open(passphrase: String, envelope: PackedByteArray) -> Dictionary:
	var header_len := MAGIC.length() + SALT_BYTES + IV_BYTES
	if passphrase.length() < 16 or passphrase.length() > 256 or envelope.size() < header_len + 16 + TAG_BYTES or envelope.size() > MAX_BYTES:
		return {"ok": false, "error": "Cannot unlock this recovery file."}
	if envelope.slice(0, MAGIC.length()) != MAGIC.to_ascii_buffer():
		return {"ok": false, "error": "Cannot unlock this recovery file."}
	var cipher_end := envelope.size() - TAG_BYTES
	if (cipher_end - header_len) % 16 != 0:
		return {"ok": false, "error": "Cannot unlock this recovery file."}
	var salt := envelope.slice(MAGIC.length(), MAGIC.length() + SALT_BYTES)
	var iv := envelope.slice(MAGIC.length() + SALT_BYTES, header_len)
	var keys := _keys(passphrase, salt)
	var crypto := Crypto.new()
	var expected := crypto.hmac_digest(HashingContext.HASH_SHA256, keys[1], envelope.slice(0, cipher_end))
	if not crypto.constant_time_compare(expected, envelope.slice(cipher_end)):
		return {"ok": false, "error": "Cannot unlock this recovery file."}
	var aes := AESContext.new()
	if aes.start(AESContext.MODE_CBC_DECRYPT, keys[0], iv) != OK:
		return {"ok": false, "error": "Cannot unlock this recovery file."}
	var plain := aes.update(envelope.slice(header_len, cipher_end))
	aes.finish()
	if plain.is_empty():
		return {"ok": false, "error": "Cannot unlock this recovery file."}
	var pad := int(plain[plain.size() - 1])
	if pad < 1 or pad > 16 or pad > plain.size():
		return {"ok": false, "error": "Cannot unlock this recovery file."}
	for i in range(plain.size() - pad, plain.size()):
		if plain[i] != pad:
			return {"ok": false, "error": "Cannot unlock this recovery file."}
	var record = JSON.parse_string(plain.slice(0, plain.size() - pad).get_string_from_utf8())
	if not record is Dictionary or not _valid_record(record):
		return {"ok": false, "error": "Cannot unlock this recovery file."}
	return {"ok": true, "record": record}

static func _valid_record(record: Dictionary) -> bool:
	if record.keys().size() != 2:
		return false
	var client_id = record.get("client_id", null)
	var refresh = record.get("refresh_token", null)
	if not client_id is String or not refresh is String:
		return false
	if client_id.length() < 8 or client_id.length() > 100 or refresh.is_empty() or refresh.length() > 2048:
		return false
	var pattern := RegEx.new()
	pattern.compile("^[A-Za-z0-9_.-]{8,100}$")
	return pattern.search(client_id) != null
