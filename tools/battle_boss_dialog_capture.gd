extends SceneTree

const BattleScene := preload("res://scenes/battlescene.tscn")
const OUT_DIR := "res://artifacts/screenshots/boss_dialog"

var _failures: Array[String] = []
var _captures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(640, 1136))
	root.size = Vector2i(640, 1136)

	var game_state := root.get_node_or_null("GameState")
	if game_state == null:
		_fail("GameState autoload was not available.")
		_finish()
		return

	game_state.set_meta("codex_disable_persistence", true)
	game_state.player_profile = game_state.call("_sanitize_player_profile", {})
	game_state.player_profile["gold"] = 25
	game_state.player_profile["music_enabled"] = false
	game_state.player_profile["sound_enabled"] = false
	game_state.quest_progress = game_state.call("_sanitize_quest_progress", {})
	game_state.call("set_pending_battle_config", _battle_config())

	var battle := BattleScene.instantiate()
	battle.configure_visual_capture_mode(true)
	root.add_child(battle)
	await _settle_frames(12)
	battle.call("_rebuild_board", false, "", 0.0)
	await _settle_frames(4)

	var boss_popup := battle.get("boss_dialog_popup") as Control
	var discovery_popup := battle.get("first_monster_discovery_popup") as Control
	if boss_popup == null:
		_fail("Boss dialog popup was not available.")
		_finish()
		return

	battle.call("_play_stage_intro_quotes_if_needed")
	if await _wait_for_popup_kind(boss_popup, "encounter", 240):
		await _settle_frames(30)
		_capture_viewport("01_boss_encounter_dialog.png")
	else:
		_fail("Boss encounter dialog did not open for capture.")

	boss_popup.call("dismiss_current_dialog")
	await create_timer(0.3).timeout
	await _settle_frames(4)
	battle.call("_play_pending_first_monster_discoveries")
	if await _wait_for_visible(discovery_popup, 120):
		await _settle_frames(30)
		_capture_viewport("02_first_meet_gold_after_boss.png")
	else:
		_fail("First-meet popup did not open after boss encounter.")

	if discovery_popup != null:
		await create_timer(0.55).timeout
		discovery_popup.call("claim_current_discovery")
		await create_timer(0.7).timeout

	battle.set("battle_state", 3)
	battle.set("reward_sequence_played", true)
	battle.call("_show_end_screen", true)
	if await _wait_for_popup_kind(boss_popup, "clear", 240):
		await _settle_frames(30)
		_capture_viewport("03_boss_clear_before_rewards.png")
	else:
		_fail("Boss clear dialog did not open for capture.")

	boss_popup.call("dismiss_current_dialog")
	await _settle_frames(24)
	battle.queue_free()
	await _settle_frames(4)
	_finish()


func _battle_config() -> Dictionary:
	return {
		"mode_tag": "quest",
		"use_legacy_random_chests": false,
		"force_boss_dialog_popups": true,
		"force_monster_discovery_popups": true,
		"boss_stage_index": 0,
		"progression": {
			"stage_id": "codex_boss_dialog_capture",
		},
		"rewards": {
			"exp": 0,
			"gold": 40,
			"gold_first_clear": 400,
		},
		"stage_layouts": [
			{
				"boss_stage": true,
				"timeline": {
					"boss_intro_quote": "The gate opens for a final trial.",
					"defeat_quote": "The gate falls silent.",
				},
			},
		],
		"stages": [[
			{
				"id": 6,
				"monster_id": 6,
				"card_id": 6,
				"name": "Boss Dialog Smoke",
				"max_health": 50,
				"health": 50,
				"damage": 1,
				"timer": 9,
				"weakness": 0,
				"size": 3,
				"is_boss": true,
				"intro_quote": "The gate opens for a final trial.",
				"defeat_quote": "The gate falls silent.",
				"texture_path": "res://ref/sprites/monster_006.png",
			},
		]],
	}


func _capture_viewport(file_name: String) -> void:
	var output_path := "%s/%s" % [OUT_DIR, file_name]
	var absolute_path := ProjectSettings.globalize_path(output_path)
	var directory := absolute_path.get_base_dir()
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		_fail("Unable to create capture directory: %s" % directory)
		return
	var viewport := root.get_viewport()
	if viewport == null:
		_fail("Viewport unavailable for capture.")
		return
	var image := viewport.get_texture().get_image()
	if image == null:
		_fail("Viewport image capture failed.")
		return
	if image.save_png(absolute_path) != OK:
		_fail("Unable to save capture: %s" % absolute_path)
		return
	_captures.append(absolute_path)


func _wait_for_popup_kind(popup: Control, kind: String, max_frames: int) -> bool:
	for _i in range(max_frames):
		if popup != null and popup.visible and bool(popup.call("is_showing_kind", kind)):
			return true
		await process_frame
	return false


func _wait_for_visible(node: CanvasItem, max_frames: int) -> bool:
	for _i in range(max_frames):
		if node != null and node.visible:
			return true
		await process_frame
	return false


func _settle_frames(count: int) -> void:
	for _i in range(count):
		await process_frame


func _finish() -> void:
	if _failures.is_empty():
		for capture_path in _captures:
			print("BOSS_DIALOG_CAPTURE %s" % capture_path)
		print("BATTLE_BOSS_DIALOG_CAPTURE_OK")
		quit(0)
		return
	for failure: String in _failures:
		push_error(failure)
	print("BATTLE_BOSS_DIALOG_CAPTURE_FAIL")
	quit(1)


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)
