extends SceneTree

const BattleScene := preload("res://scenes/battlescene.tscn")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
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
	await _settle_frames(10)
	battle.call("_rebuild_board", false, "", 0.0)
	await _settle_frames(4)

	var boss_popup := battle.get("boss_dialog_popup") as Control
	var discovery_popup := battle.get("first_monster_discovery_popup") as Control
	_expect(boss_popup != null, "boss dialog popup attaches to the battle HUD")
	_expect(discovery_popup != null, "first monster discovery popup remains available")
	_expect(_safe_bool(battle.call("_current_stage_is_boss")), "smoke stage is recognized as a boss stage")
	_expect(_safe_bool(battle.call("_boss_dialog_popups_enabled")), "forced boss dialog gate is enabled in visual-capture smoke")

	var queued_discoveries: Array = battle.get("first_monster_discovery_queue")
	_expect(queued_discoveries == [6], "boss monster still queues the first-meet reward popup")

	battle.call("_play_stage_intro_quotes_if_needed")
	if not await _wait_for_popup_kind(boss_popup, "encounter", 240):
		_fail("boss encounter popup opens during stage intro")
	_expect(discovery_popup == null or not discovery_popup.visible, "first-meet gold popup waits behind the boss encounter popup")
	_expect(_safe_bool(battle.get("boss_dialog_active")), "boss encounter popup locks battle input while showing")

	if boss_popup != null:
		boss_popup.call("dismiss_current_dialog")
	await create_timer(0.3).timeout
	await _settle_frames(4)
	_expect(not _safe_bool(battle.get("boss_dialog_active")), "boss encounter popup clears its input lock after dismissal")
	_expect(not _safe_bool(game_state.call("is_monster_discovered", 6)), "boss encounter popup does not claim first-meet gold")
	_expect(_safe_int(game_state.player_profile.get("gold", 0), 0) == 25, "gold is unchanged after boss encounter dismissal")

	battle.call("_play_pending_first_monster_discoveries")
	await _settle_frames(4)
	_expect(discovery_popup != null and discovery_popup.visible, "first-meet gold popup opens after boss encounter dismissal")
	if discovery_popup != null:
		await create_timer(0.55).timeout
		discovery_popup.call("claim_current_discovery")
		await create_timer(0.7).timeout
	_expect(_safe_bool(game_state.call("is_monster_discovered", 6)), "first-meet popup claim marks the boss monster discovered")
	_expect(_safe_int(game_state.player_profile.get("gold", 0), 0) == 1025, "first-meet popup grants boss discovery gold before battle clear rewards")

	battle.set("battle_state", 3)
	battle.set("reward_sequence_played", true)
	battle.call("_show_end_screen", true)
	await _settle_frames(4)
	_expect(boss_popup != null and boss_popup.visible and _safe_bool(boss_popup.call("is_showing_kind", "clear")), "boss clear popup opens before victory rewards apply")
	_expect(not _safe_bool(battle.get("end_rewards_applied")), "first-clear reward commit waits for boss clear dismissal")
	_expect(_safe_int(game_state.player_profile.get("gold", 0), 0) == 1025, "first-clear gold is not paid while boss clear popup is visible")

	if boss_popup != null:
		boss_popup.call("dismiss_current_dialog")
	if not await _wait_for_rewards_applied(battle, 180):
		_fail("Victory rewards did not apply after boss clear dismissal.")
	_expect(_safe_bool(battle.get("end_first_clear_bonus")), "boss victory records the first-clear bonus after clear popup dismissal")
	_expect(_safe_int(game_state.player_profile.get("gold", 0), 0) == 1425, "boss first-clear gold pays after the boss clear popup")

	boss_popup = null
	discovery_popup = null
	battle.queue_free()
	battle = null
	await _settle_frames(24)
	_finish()


func _battle_config() -> Dictionary:
	return {
		"mode_tag": "quest",
		"use_legacy_random_chests": false,
		"force_boss_dialog_popups": true,
		"force_monster_discovery_popups": true,
		"boss_stage_index": 0,
		"progression": {
			"stage_id": "codex_boss_dialog_smoke",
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


func _wait_for_rewards_applied(battle: Node, max_frames: int) -> bool:
	for _i in range(max_frames):
		if _safe_bool(battle.get("end_rewards_applied")):
			return true
		await process_frame
	return false


func _wait_for_popup_kind(popup: Control, kind: String, max_frames: int) -> bool:
	for _i in range(max_frames):
		if popup != null and popup.visible and _safe_bool(popup.call("is_showing_kind", kind)):
			return true
		await process_frame
	return false


func _finish() -> void:
	if _failures.is_empty():
		print("BATTLE_BOSS_ENCOUNTER_DIALOG_SMOKE_OK")
		quit(0)
		return
	for failure: String in _failures:
		push_error(failure)
	print("BATTLE_BOSS_ENCOUNTER_DIALOG_SMOKE_FAIL")
	quit(1)


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("[OK] ", message)
	else:
		_fail(message)


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)


func _settle_frames(count: int) -> void:
	for _i in range(count):
		await process_frame


func _safe_int(value: Variant, fallback := 0) -> int:
	if value is int:
		return value
	if value is float:
		return int(value)
	if value is bool:
		return 1 if value else 0
	var text := str(value)
	return text.to_int() if text.is_valid_int() else fallback


func _safe_bool(value: Variant) -> bool:
	if value is bool:
		return value
	if value is int or value is float:
		return value != 0
	var lowered := str(value).strip_edges().to_lower()
	return not (lowered == "" or lowered == "0" or lowered == "false" or lowered == "no")
