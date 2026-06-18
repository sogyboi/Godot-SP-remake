extends SceneTree

const GameStateScript = preload("res://scripts/game_state.gd")

const SAVE_DATA_PATH := "user://player_state.json"

var _failures: Array[String] = []
var _original_save_bytes := PackedByteArray()
var _had_original_save := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_backup_save()
	_delete_save()

	var game_state := _get_or_create_game_state()
	await process_frame
	await process_frame

	_expect_profile("fresh_start", game_state.get_player_profile_snapshot())

	if game_state.has_method("reset_session_from_seed"):
		game_state.reset_session_from_seed()
		await process_frame
		await process_frame
	_expect_profile("reset_account", game_state.get_player_profile_snapshot())

	_restore_save()

	if _failures.is_empty():
		print("STARTER_PROFILE_PROBE_OK")
		quit(0)
		return

	for failure in _failures:
		push_error(failure)
	quit(1)


func _get_or_create_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		return existing
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	root.add_child(game_state)
	return game_state


func _expect_profile(label: String, profile: Dictionary) -> void:
	var level := int(profile.get("level", -1))
	var exp := int(profile.get("exp", -1))
	var gold := int(profile.get("gold", -1))
	var setup_complete := bool(profile.get("profile_setup_complete", true))
	if level != 1:
		_fail("%s level was %d instead of 1" % [label, level])
	if exp != 0:
		_fail("%s exp was %d instead of 0" % [label, exp])
	if gold != 0:
		_fail("%s gold was %d instead of 0" % [label, gold])
	if setup_complete:
		_fail("%s profile_setup_complete was true instead of false" % label)


func _backup_save() -> void:
	_had_original_save = FileAccess.file_exists(SAVE_DATA_PATH)
	if _had_original_save:
		_original_save_bytes = FileAccess.get_file_as_bytes(SAVE_DATA_PATH)


func _restore_save() -> void:
	if _had_original_save:
		var file := FileAccess.open(SAVE_DATA_PATH, FileAccess.WRITE)
		if file != null:
			file.store_buffer(_original_save_bytes)
			file.close()
		return
	_delete_save()


func _delete_save() -> void:
	if not FileAccess.file_exists(SAVE_DATA_PATH):
		return
	var absolute_path := ProjectSettings.globalize_path(SAVE_DATA_PATH)
	var remove_error := DirAccess.remove_absolute(absolute_path)
	if remove_error != OK and FileAccess.file_exists(SAVE_DATA_PATH):
		_fail("unable to delete probe save at %s (err=%d)" % [absolute_path, remove_error])


func _fail(message: String) -> void:
	_failures.append(message)
