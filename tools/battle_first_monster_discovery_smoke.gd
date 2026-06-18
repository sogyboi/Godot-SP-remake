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

	var startup_battle := await _create_startup_battle()
	_expect(_board_shadow_visible(startup_battle), "battle start keeps tile-shaped board shadows before player input")
	_expect(_board_guard_is_transparent(startup_battle), "battle start lock does not draw a rectangular dimmer")
	startup_battle.queue_free()
	await _settle_frames(8)

	var first_battle := await _create_battle()
	var first_queue: Array = first_battle.get("first_monster_discovery_queue")
	_expect(first_queue == [1, 2], "first unseen enemies queue unique discovery popups")
	var popup := first_battle.get("first_monster_discovery_popup") as Control
	var found_label := popup.get_node("Canvas/PopupRow/FoundLabel") as Label if popup != null else null
	_expect(popup != null, "discovery popup attaches to HudLayer")
	if popup != null:
		_expect(not popup.visible, "discovery popup waits for the turn gate")
		_expect(not _board_shadow_visible(first_battle), "board shadow stays hidden while the capture battle is playable")
		var player_input_state: int = int(first_battle.get("battle_state"))
		first_battle.call("_play_pending_first_monster_discoveries")
		await _settle_frames(2)
		_expect(popup.visible, "queued discovery popup opens when the gate runs")
		_expect(_board_shadow_visible(first_battle), "discovery popup keeps tile-shaped board shadows while input is paused")
		_expect(_board_guard_is_transparent(first_battle), "discovery popup lock does not draw a rectangular dimmer")
		_expect(int(first_battle.get("battle_state")) != player_input_state, "discovery popup pauses player input")
		await create_timer(0.55).timeout
		popup.call("claim_current_discovery")
		await create_timer(0.35).timeout
		_expect(_safe_bool(game_state.call("is_monster_discovered", 1)), "first queued claim marks first enemy discovered")
		_expect(not _safe_bool(game_state.call("is_monster_discovered", 2)), "second queued enemy waits for its own popup claim")
		_expect(popup.visible, "second queued popup opens after first row exits")
		if found_label != null:
			_expect(found_label.text.contains("Second Discovery Smoke"), "second queued popup shows the next enemy")
		await create_timer(0.55).timeout
		popup.call("claim_current_discovery")
		await create_timer(0.9).timeout
		_expect(not popup.visible, "discovery popup hides after final row exit")
		_expect(int(first_battle.get("battle_state")) == player_input_state, "discovery popup restores player input after dismissal")
		_expect(not _board_shadow_visible(first_battle), "board shadow clears after the discovery queue finishes")
	_expect(_safe_bool(game_state.call("is_monster_discovered", 1)), "claim marks first battle enemy discovered")
	_expect(_safe_bool(game_state.call("is_monster_discovered", 2)), "claim marks second battle enemy discovered")
	_expect(_safe_int(game_state.player_profile.get("gold", 0), 0) == 2025, "queued claims grant discovery gold once per enemy")

	first_battle.queue_free()
	await _settle_frames(8)

	var replay_battle := await _create_battle()
	var replay_queue: Array = replay_battle.get("first_monster_discovery_queue")
	_expect(replay_queue.is_empty(), "replaying the same battle does not queue an already discovered monster")
	replay_battle.queue_free()
	await _settle_frames(8)

	_finish()


func _create_battle() -> Node:
	var battle := BattleScene.instantiate()
	battle.configure_visual_capture_mode(true)
	battle.configure_embedded_preview(_battle_config())
	root.add_child(battle)
	await _settle_frames(8)
	battle.call("_rebuild_board", false, "", 0.0)
	await _settle_frames(2)
	return battle


func _create_startup_battle() -> Node:
	var battle := BattleScene.instantiate()
	var config := _battle_config()
	config["force_monster_discovery_popups"] = false
	config["disable_monster_discovery_popups"] = true
	battle.configure_embedded_preview(config)
	root.add_child(battle)
	await _settle_frames(4)
	return battle


func _battle_config() -> Dictionary:
	return {
		"mode_tag": "battle",
		"use_legacy_random_chests": false,
		"force_monster_discovery_popups": true,
		"preview_overlay": {"enabled": false},
		"stages": [[
			{
				"id": 1,
				"monster_id": 1,
				"name": "Discovery Smoke Monster",
				"max_health": 50,
				"health": 50,
				"damage": 1,
				"timer": 9,
				"weakness": 0,
				"texture_path": "res://ref/sprites/monster_001.png",
			},
			{
				"id": 2,
				"monster_id": 2,
				"name": "Second Discovery Smoke",
				"max_health": 50,
				"health": 50,
				"damage": 1,
				"timer": 9,
				"weakness": 0,
				"texture_path": "res://ref/sprites/monster_002.png",
			},
		]],
	}


func _finish() -> void:
	if _failures.is_empty():
		print("BATTLE_FIRST_MONSTER_DISCOVERY_SMOKE_OK")
		quit(0)
		return
	for failure: String in _failures:
		push_error(failure)
	print("BATTLE_FIRST_MONSTER_DISCOVERY_SMOKE_FAIL")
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


func _board_shadow_visible(battle: Node) -> bool:
	var shadow_layer := battle.get("board_input_lock_shadow_layer") as Node2D
	if shadow_layer == null or not shadow_layer.visible:
		return false
	for child in shadow_layer.get_children():
		var shadow := child as Sprite2D
		if shadow != null and shadow.visible and shadow.texture != null and shadow.modulate.a > 0.0:
			return true
	return false


func _board_guard_is_transparent(battle: Node) -> bool:
	var dimmer := battle.get("board_input_lock_dimmer") as ColorRect
	return dimmer != null and dimmer.visible and dimmer.color.a <= 0.01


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
