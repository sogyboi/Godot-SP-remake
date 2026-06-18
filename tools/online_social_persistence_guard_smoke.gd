extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")
const TEST_DISABLE_SAVE_META := "codex_disable_persistence"
const TEST_ONLINE_SOCIAL_MOCK_META := "codex_mock_online_social"
const ONLINE_SOCIAL_AUTH_PATH := "user://online_social_auth.json"
const ONLINE_SOCIAL_AUTH_BACKUP_PATH := "user://online_social_auth.backup.json"
const ONLINE_SOCIAL_CACHE_PATH := "user://online_social_cache.json"

var _failures: Array[String] = []
var _backups: Dictionary = {}
var _sentinel_texts: Dictionary = {}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_capture_files()
	_write_sentinel_files()
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta(TEST_DISABLE_SAVE_META, true)
	state.set_meta(TEST_ONLINE_SOCIAL_MOCK_META, true)
	root.add_child(state)
	await process_frame
	await process_frame

	state.call("disable_social_online", true)
	await process_frame
	state.call("enable_social_online")
	for _index in range(12):
		await process_frame

	_expect(_file_text(ONLINE_SOCIAL_AUTH_PATH) == str(_sentinel_texts[ONLINE_SOCIAL_AUTH_PATH]), "codex-disable preserves primary online auth file")
	_expect(_file_text(ONLINE_SOCIAL_AUTH_BACKUP_PATH) == str(_sentinel_texts[ONLINE_SOCIAL_AUTH_BACKUP_PATH]), "codex-disable preserves mirrored online auth file")
	_expect(_file_text(ONLINE_SOCIAL_CACHE_PATH) == str(_sentinel_texts[ONLINE_SOCIAL_CACHE_PATH]), "codex-disable preserves online cache file")

	state.queue_free()
	await process_frame
	_restore_files()
	if _failures.is_empty():
		print("ONLINE_SOCIAL_PERSISTENCE_GUARD_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("ONLINE_SOCIAL_PERSISTENCE_GUARD_SMOKE_FAIL")
	quit(1)


func _write_sentinel_files() -> void:
	_sentinel_texts[ONLINE_SOCIAL_AUTH_PATH] = JSON.stringify({"auth_token": "codex-sentinel-primary"}, "\t")
	_sentinel_texts[ONLINE_SOCIAL_AUTH_BACKUP_PATH] = JSON.stringify({"auth_token": "codex-sentinel-backup"}, "\t")
	_sentinel_texts[ONLINE_SOCIAL_CACHE_PATH] = JSON.stringify({
		"schema_version": 3,
		"enabled": true,
		"configured": true,
		"last_status": "online",
		"player": {"friend_code": "SS-SENTINEL"},
	}, "\t")
	for path_variant: Variant in _sentinel_texts.keys():
		_write_text(str(path_variant), str(_sentinel_texts[path_variant]))


func _capture_files() -> void:
	for path in [ONLINE_SOCIAL_AUTH_PATH, ONLINE_SOCIAL_AUTH_BACKUP_PATH, ONLINE_SOCIAL_CACHE_PATH]:
		_backups[path] = {
			"had": FileAccess.file_exists(path),
			"bytes": FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray(),
		}


func _restore_files() -> void:
	for path_variant: Variant in _backups.keys():
		var path := str(path_variant)
		var backup := _as_dictionary(_backups.get(path, {}))
		if bool(backup.get("had", false)):
			var file := FileAccess.open(path, FileAccess.WRITE)
			if file != null:
				file.store_buffer(backup.get("bytes", PackedByteArray()))
		else:
			_remove_file(path)


func _write_text(path: String, text: String) -> void:
	var resolved := ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(resolved.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(text)


func _file_text(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	return FileAccess.get_file_as_string(path)


func _remove_file(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _as_dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


func _expect(condition: bool, message: String) -> void:
	if not condition and not _failures.has(message):
		_failures.append(message)
