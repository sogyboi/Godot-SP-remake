extends SceneTree

const GameStateScript = preload("res://scripts/game_state.gd")
const SAVE_DATA_PATH := "user://player_state.json"

var _failures: Array[String] = []
var _original_save_bytes := PackedByteArray()


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	if FileAccess.file_exists(SAVE_DATA_PATH):
		_original_save_bytes = FileAccess.get_file_as_bytes(SAVE_DATA_PATH)

	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	root.add_child(game_state)
	await process_frame
	await process_frame

	var context := {
		"land_id": "land1",
		"location_number": 1,
		"dungeon_index": 0,
		"selected_marker_name": "Shrubland",
	}
	game_state.set_pending_quest_return_context(context)
	game_state.set_pending_quest_nav_context(context)

	if game_state.peek_pending_quest_return_context().is_empty():
		_failures.append("pending return context was not kept in session memory")
	if game_state.peek_pending_quest_nav_context().is_empty():
		_failures.append("pending nav context was not kept in session memory")

	var snapshot: Dictionary = game_state.get_save_state_snapshot()
	var progress: Dictionary = snapshot.get("quest_progress", {})
	if not (progress.get("pending_return_context", {}) as Dictionary).is_empty():
		_failures.append("pending return context leaked into save snapshot")
	if not (progress.get("pending_nav_context", {}) as Dictionary).is_empty():
		_failures.append("pending nav context leaked into save snapshot")

	var consumed_return: Dictionary = game_state.consume_pending_quest_return_context()
	var consumed_nav: Dictionary = game_state.consume_pending_quest_nav_context()
	if consumed_return.is_empty() or consumed_nav.is_empty():
		_failures.append("pending contexts were not consumable after staying session-only")
	if not game_state.peek_pending_quest_return_context().is_empty():
		_failures.append("pending return context remained after consume")
	if not game_state.peek_pending_quest_nav_context().is_empty():
		_failures.append("pending nav context remained after consume")

	_check_failed_stamina_entry_stays_session_clean(game_state, context)

	_restore_original_save()
	if _failures.is_empty():
		print("QUEST_PENDING_CONTEXT_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	quit(1)


func _check_failed_stamina_entry_stays_session_clean(game_state: Node, context: Dictionary) -> void:
	var profile: Dictionary = game_state.get("player_profile")
	var now := int(Time.get_unix_time_from_system())
	profile["level"] = 1
	profile["stamina_state"] = {
		"schema_version": 1,
		"quest": {"current": 0, "max": 30, "baseline": 0, "last_update_unix": now},
		"battle": {"current": 5, "max": 5, "baseline": 5, "last_update_unix": now},
		"hell": {"current": 5, "max": 5, "baseline": 5, "last_update_unix": now},
	}
	game_state.set("player_profile", profile)
	var result: Dictionary = game_state.call("prepare_quest_battle_entry", context, 1)
	if bool(result.get("ok", false)):
		_failures.append("quest entry unexpectedly succeeded with zero EN")
	var pending_config: Dictionary = game_state.call("get_pending_battle_config")
	if not pending_config.is_empty():
		_failures.append("failed stamina entry leaked a pending battle config")
	if not game_state.peek_pending_quest_return_context().is_empty():
		_failures.append("failed stamina entry leaked pending return context")
	if not game_state.peek_pending_quest_nav_context().is_empty():
		_failures.append("failed stamina entry leaked pending nav context")


func _restore_original_save() -> void:
	if _original_save_bytes.is_empty():
		if FileAccess.file_exists(SAVE_DATA_PATH):
			DirAccess.remove_absolute(SAVE_DATA_PATH)
		return
	var file := FileAccess.open(SAVE_DATA_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_buffer(_original_save_bytes)
	file.close()
