extends SceneTree

const GameStateScript = preload("res://scripts/game_state.gd")
const MapScene = preload("res://scenes/MapScene.tscn")
const QuestCampaignCatalogScript = preload("res://scripts/quest_campaign_catalog.gd")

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
	var return_context := {
		"land_id": QuestCampaignCatalogScript.LAND_ID_BRIKEAZ,
		"selected_marker_name": "Shrubland",
		"location_number": 1,
		"dungeon_index": 0,
		"location_name": "Normal Forest",
		"dungeon_name": "Windy Forest",
	}
	if game_state.has_method("set_pending_quest_return_context"):
		game_state.set_pending_quest_return_context(return_context)

	var map := MapScene.instantiate()
	map.name = "QuestReturnBackFlowProbeMap"
	root.add_child(map)
	await process_frame
	await process_frame
	await process_frame

	var mission_runtime := map.get_node_or_null("MissionMenuRuntime") as CanvasItem
	if mission_runtime == null:
		_fail("MissionMenuRuntime was not recreated from the pending battle return context.")
	elif not mission_runtime.visible:
		_fail("MissionMenuRuntime was not visible after battle-return restoration.")

	if map.has_method("_on_mission_exit_requested"):
		map.call("_on_mission_exit_requested")
	await process_frame
	await process_frame

	var land_runtime := map.get_node_or_null("LandMapRuntime") as CanvasItem
	var screen_root := map.get_node_or_null("Screen") as CanvasItem
	var area_panel := map.get_node_or_null("Screen/AreaMissionPanel") as CanvasItem
	mission_runtime = map.get_node_or_null("MissionMenuRuntime") as CanvasItem
	if land_runtime == null:
		_fail("Mission back did not create LandMapRuntime after a battle scene return.")
	elif not land_runtime.visible:
		_fail("Mission back did not show LandMapRuntime after a battle scene return.")
	if mission_runtime != null and mission_runtime.visible:
		_fail("MissionMenuRuntime stayed visible after mission back.")
	if screen_root != null and screen_root.visible:
		_fail("Map Screen root became visible, exposing the old area UI under the land screen.")
	if area_panel != null and area_panel.visible:
		_fail("AreaMissionPanel became visible instead of returning to LandMapScene.")

	if map != null and is_instance_valid(map):
		map.queue_free()
	await process_frame
	if not original_save_bytes.is_empty():
		_restore_save_bytes(original_save_bytes)

	if _failures.is_empty():
		print("QUEST_RETURN_BACK_FLOW_PROBE_OK")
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


func _restore_save_bytes(bytes: PackedByteArray) -> void:
	var file := FileAccess.open(SAVE_DATA_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_buffer(bytes)
	file.close()


func _fail(message: String) -> void:
	_failures.append(message)
