extends SceneTree

const GameStateScript = preload("res://scripts/game_state.gd")
const MapScene = preload("res://scenes/MapScene.tscn")

const SAVE_DATA_PATH := "user://player_state.json"

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var original_save_bytes := FileAccess.get_file_as_bytes(SAVE_DATA_PATH) if FileAccess.file_exists(SAVE_DATA_PATH) else PackedByteArray()
	var game_state := _get_or_create_game_state()
	await process_frame
	await process_frame

	if game_state.has_method("reset_session_from_seed"):
		game_state.reset_session_from_seed()
	if not _lands_locked_without_debug(game_state):
		_fail("fresh seed did not show any locked quest lands")

	var map := MapScene.instantiate()
	map.name = "MapUnlockProbeMap"
	root.add_child(map)
	await process_frame
	await process_frame

	var lysis_button := map.get_node_or_null("Screen/LandButtons/LandButton2") as BaseButton
	if lysis_button == null:
		_fail("unable to find Lysis land button")
	elif not lysis_button.disabled:
		_fail("Lysis land button was not locked before debug")

	if game_state.has_method("set_debug_tools_enabled"):
		game_state.set_debug_tools_enabled(true)
	await process_frame
	await process_frame

	if lysis_button != null and lysis_button.disabled:
		_fail("Lysis land button stayed disabled after debug unlock")

	if map.has_method("refresh_unlock_state"):
		map.call("refresh_unlock_state")
		await process_frame
		if lysis_button != null and lysis_button.disabled:
			_fail("Lysis land button stayed disabled after explicit map refresh")

	if map != null and is_instance_valid(map):
		map.queue_free()
	if not original_save_bytes.is_empty():
		_restore_save_bytes(original_save_bytes)

	if _failures.is_empty():
		print("MAP_UNLOCK_PROBE_OK")
		quit(0)
	else:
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


func _lands_locked_without_debug(game_state: Node) -> bool:
	if game_state == null or not game_state.has_method("is_quest_land_unlocked"):
		return false
	var lysis_locked := not bool(game_state.is_quest_land_unlocked("land2"))
	var trial_locked := not bool(game_state.is_quest_land_unlocked("land3"))
	return lysis_locked or trial_locked


func _restore_save_bytes(bytes: PackedByteArray) -> void:
	var file := FileAccess.open(SAVE_DATA_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_buffer(bytes)
	file.close()


func _fail(message: String) -> void:
	_failures.append(message)
