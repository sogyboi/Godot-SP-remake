extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")
const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const BattleRewardSequenceScene := preload("res://scenes/BattleRewardSequence.tscn")

const VIEWPORT_SIZE := Vector2i(640, 1136)
const OUT_DIR := "res://artifacts/screenshots/card_face_avatar_surfaces"
const TEST_DISABLE_SAVE_META := "codex_disable_persistence"

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(VIEWPORT_SIZE)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_size = VIEWPORT_SIZE
	root.size = VIEWPORT_SIZE
	await _capture_myinfo_picker()
	await _capture_reward_banner()
	if _failures.is_empty():
		print("CARD_FACE_AVATAR_SURFACES_CAPTURE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("CARD_FACE_AVATAR_SURFACES_CAPTURE_FAIL")
	quit(1)


func _capture_myinfo_picker() -> void:
	await _dispose_existing_game_state()
	var state := _make_game_state()
	state.call("reset_session_from_seed")
	await _settle_frames(4)
	var owned_cards: Array = state.call("get_owned_cards_snapshot")
	if not owned_cards.is_empty():
		var card := owned_cards[0] as Dictionary
		state.call("complete_profile_setup", "Player", "res://ref/sprites/qb_t_288.png", int(card.get("id", -1)), int(card.get("catalog_id", card.get("asset_id", card.get("id", 0)))))
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(10)
	if menu.has_method("debug_open_visual_target"):
		menu.call("debug_open_visual_target", "myinfo")
	await _settle_frames(8)
	if menu.has_method("_open_myinfo_avatar_picker"):
		menu.call("_open_myinfo_avatar_picker")
	await _settle_frames(8)
	_capture("myinfo_card_avatar_picker.png")
	menu.queue_free()
	state.queue_free()
	await _settle_frames(4)


func _capture_reward_banner() -> void:
	var sequence := BattleRewardSequenceScene.instantiate()
	sequence.set("auto_play", false)
	sequence.set("result_hold_seconds", 2.0)
	root.add_child(sequence)
	sequence.visible = true
	await process_frame
	sequence.call("play_reward_sequence", {
		"stage_exp_reward": 7,
		"leader_card": {"id": 101, "catalog_id": 101, "asset_id": 101, "name": "Leader", "rarity": "R", "level": 5, "art_path": "res://ref/sprites/card_101.jpg"},
		"reward_steps": [],
		"result_text": "YOU WON\nEXP +7        GOLD +9\nNo sealed rewards found.",
		"show_result_layer": true,
		"click_to_advance_result": false,
	})
	await _settle_frames(8)
	_capture("battle_reward_leader_exp_face_banner.png")
	sequence.queue_free()
	await _settle_frames(4)


func _make_game_state() -> Node:
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta(TEST_DISABLE_SAVE_META, true)
	root.add_child(state)
	return state


func _dispose_existing_game_state() -> void:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.queue_free()
		await _settle_frames(2)


func _capture(file_name: String) -> void:
	var output_dir := ProjectSettings.globalize_path(OUT_DIR)
	var err := DirAccess.make_dir_recursive_absolute(output_dir)
	if err != OK:
		_failures.append("Could not create capture directory: %s" % error_string(err))
		return
	var image := root.get_texture().get_image()
	var full_path := output_dir.path_join(file_name)
	err = image.save_png(full_path)
	if err != OK:
		_failures.append("Could not write capture %s: %s" % [file_name, error_string(err)])
	else:
		print("CAPTURE=%s" % full_path)


func _settle_frames(count: int) -> void:
	for _index in range(count):
		await process_frame
