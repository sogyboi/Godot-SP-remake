extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")
const MapScene := preload("res://scenes/MapScene.tscn")
const LandMapScene := preload("res://scenes/LandMapScene.tscn")
const QuestStageScene := preload("res://scenes/QuestStageScene.tscn")

const SAVE_DATA_PATH := "user://player_state.json"
const TEST_MUSIC_VOLUME := 0.25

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
	_set_test_music_profile(game_state)

	await _check_scene_keeps_profile_volume(MapScene.instantiate(), game_state, "MapScene")
	await _check_scene_keeps_profile_volume(LandMapScene.instantiate(), game_state, "LandMapScene")
	game_state.set_pending_quest_nav_context({
		"land_id": "land1",
		"location_number": 1,
		"dungeon_index": 0,
		"selected_marker_name": "Shrubland",
	})
	await _check_scene_keeps_profile_volume(QuestStageScene.instantiate(), game_state, "QuestStageScene")

	_restore_original_save()
	if is_instance_valid(game_state):
		root.remove_child(game_state)
		game_state.queue_free()
	await process_frame

	if _failures.is_empty():
		print("MENU_BGM_VOLUME_PROFILE_SMOKE_OK")
		quit(0)
		return
	for failure: String in _failures:
		push_error(failure)
	print("MENU_BGM_VOLUME_PROFILE_SMOKE_FAIL")
	quit(1)


func _set_test_music_profile(game_state: Node) -> void:
	var profile: Dictionary = game_state.get_player_profile_snapshot()
	profile["music_enabled"] = true
	profile["music_volume"] = TEST_MUSIC_VOLUME
	game_state.set("player_profile", profile)
	game_state.ensure_menu_bgm(preload("res://audio/ui_bgm.mp3"), _expected_volume_db(), "Master")


func _check_scene_keeps_profile_volume(scene: Node, game_state: Node, label: String) -> void:
	root.add_child(scene)
	await process_frame
	await process_frame
	var player := game_state.get("menu_bgm_player") as AudioStreamPlayer
	if player == null:
		_failures.append("%s did not leave a GameState menu BGM player." % label)
	elif absf(player.volume_db - _expected_volume_db()) > 0.05:
		_failures.append("%s changed menu BGM volume to %.2f dB; expected %.2f dB." % [label, player.volume_db, _expected_volume_db()])
	if is_instance_valid(scene):
		root.remove_child(scene)
		scene.queue_free()
	await process_frame


func _expected_volume_db() -> float:
	return -6.0 + linear_to_db(TEST_MUSIC_VOLUME)


func _restore_original_save() -> void:
	if _original_save_bytes.is_empty():
		if FileAccess.file_exists(SAVE_DATA_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_DATA_PATH))
		return
	var file := FileAccess.open(SAVE_DATA_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_buffer(_original_save_bytes)
	file.close()
