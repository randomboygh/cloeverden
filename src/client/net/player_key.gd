extends RefCounted
## The key pair of this device, by which every server knows the player (Seal; decision 245), whatever its address: made once,
## before the first server is joined, and kept in `user://player.key` for good. Servers are told its public half; the
## private one goes nowhere but the player's own file of saves (SavesFile). Without the file the player is a new one
## everywhere.

const Seal := preload("res://src/shared/net/seal.gd")
const WorldStore := preload("res://src/shared/world/world_store.gd")
const Journal := preload("res://src/shared/log/journal.gd")

## In a browser the page makes the pair in the background (WebCrypto; only an https page or one of this computer has it):
## the game itself would freeze a phone's page for seconds. Asked again it answers "wait", then once the private half
## (PKCS#8, base64), or "none" when it cannot. Strict, no `arguments` (CLAUDE.md).
const PAGE := """
(function () {
	'use strict';
	var me = window.cloeverden_key;
	if (!me) {
		me = { said: 'wait' };
		window.cloeverden_key = me;
		var subtle = window.crypto && window.crypto.subtle;
		if (!subtle) {
			me.said = 'none';
		} else {
			subtle.generateKey({ name: 'RSASSA-PKCS1-v1_5', modulusLength: %d,
				publicExponent: new Uint8Array([1, 0, 1]), hash: 'SHA-256' }, true, ['sign', 'verify'])
				.then(function (pair) { return subtle.exportKey('pkcs8', pair.privateKey); })
				.then(function (key) {
					var bytes = new Uint8Array(key);
					var text = '';
					for (var i = 0; i < bytes.length; i++) {
						text += String.fromCharCode(bytes[i]);
					}
					me.said = window.btoa(text);
				})
				.catch(function () { me.said = 'none'; });
		}
	}
	var said = me.said;
	if (said !== 'wait') {
		window.cloeverden_key = null;
	}
	return said;
})()
""" % Seal.BITS

## The file; a test points it elsewhere.
static var path := "user://player.key"
## The pair made while the game runs: the player stays the same one where the file could not be written.
static var _made: CryptoKey
## The task of the worker thread making the pair (prepare), -1 for none, and what it made.
static var _task := -1
static var _coming: CryptoKey


## The device's key pair, made when there is none yet; null while the browser is making it (ask again the next frame).
static func mine() -> CryptoKey:
	var key := _read()
	if key != null:
		return key
	if _made != null:
		return _made
	var began := Time.get_ticks_msec()
	if OS.has_feature("web"):
		var said := str(JavaScriptBridge.eval(PAGE, true))
		if said == "wait":
			return null
		if said != "none":
			key = of_text("-----BEGIN PRIVATE KEY-----\n%s\n-----END PRIVATE KEY-----\n" % said)
	if key == null and _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		key = _coming
		_coming = null
	if key == null:
		key = Seal.make_key()
	_made = key
	Journal.info("net", "this device's key was made (%d ms)" % (Time.get_ticks_msec() - began))
	if not _write(key):
		Journal.error("net", "this device's key could not be written: servers will take the player for a new one after a restart")
	return key


## The device's key pair when it has one already, null when none was made yet.
static func known() -> CryptoKey:
	var key := _read()
	return key if key != null else _made


## Has the pair made by a worker thread when there is none yet, for a game that will want it (SaveGame); asked again it is
## taken once made. Whether the device has it. A browser's page only makes it for a server joined (mine).
static func prepare() -> bool:
	if known() != null:
		return true
	if OS.has_feature("web"):
		return false
	if _task < 0:
		# With a Crypto of its own: Seal's may be at work on the main thread.
		_task = WorkerThreadPool.add_task(func() -> void: _coming = Crypto.new().generate_rsa(Seal.BITS), false, "the device's key")
		return false
	return WorkerThreadPool.is_task_completed(_task) and mine() != null


## Forgets the pair made while the game runs: its file was wiped (PlayerCode.forget).
static func forget() -> void:
	_made = null


## Puts the pair written in `text` (PEM) in the place of this device's: the one a character set aside, or of a file of saves,
## came with (PlayerCode).
static func put(text: String) -> void:
	var key := of_text(text)
	if key != null:
		_made = key
		_write(key)


static func _read() -> CryptoKey:
	if not FileAccess.file_exists(path):
		return null
	var key := of_text(FileAccess.get_file_as_string(path))
	if key == null:
		# Set aside, not written over: it may still be put right by hand.
		Journal.error("net", "this device's key cannot be read: it is put aside as %s.bad and a new one is made" % path.get_file())
		DirAccess.rename_absolute(path, path + ".bad")
	return key


## The key pair written in `text` (PEM), null when it is none.
static func of_text(text: String) -> CryptoKey:
	var key := CryptoKey.new()
	if not text.contains("PRIVATE KEY") or key.load_from_string(text) != OK or Seal.public_of(key).is_empty():
		return null
	return key


## Written beside its place and moved there, so a write cut off leaves no half of a key; only the player reads it.
static func _write(key: CryptoKey) -> bool:
	if not WorldStore.write_text_beside(path, key.save_to_string()):
		return false
	FileAccess.set_unix_permissions(path + ".tmp", FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER)
	return DirAccess.rename_absolute(path + ".tmp", path) == OK
