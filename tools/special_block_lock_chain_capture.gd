extends SceneTree

const BattleScene := preload("res://scenes/battlescene.tscn")

const VIEW_SIZE := Vector2i(640, 1136)
const OUTPUT_DIR := "res://artifacts/og_special_block_runtime_animation/phase_3_lock_chain"
const GIMMICK_LOCK := 1
const LOCK_CAPTURE_SLOT := 12
const BASIC_KINDS: Array[String] = ["red", "blue", "green", "yellow"]

var _battle: Node = null
var _captures: Array[String] = []
var _failures: Array[String] = []
var _fake_game_state: Node = null


func _initialize() -> void:
	DisplayServer.window_set_size(VIEW_SIZE)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_size = VIEW_SIZE
	root.size = VIEW_SIZE
	call_deferred("_run")


func _run() -> void:
	_enable_debug_tools()
	_battle = BattleScene.instantiate()
	_battle.configure_embedded_preview(_debug_block_test_config())
	root.add_child(_battle)
	await _settle_frames(8)
	_battle.set("battle_state", 0)
	_force_basic_board(_battle)
	_battle.call("_set_tile_gimmick", LOCK_CAPTURE_SLOT, {"type": GIMMICK_LOCK, "label": "Lock capture"})
	await _settle_frames(4)
	_capture("01_lock_chain_locked_2_hits.png")
	var first_hit: Array[int] = [LOCK_CAPTURE_SLOT]
	_battle.call("_apply_gimmick_hits", first_hit)
	await _settle_frames(4)
	_capture("02_lock_chain_damaged_1_hit.png")
	var second_hit: Array[int] = [LOCK_CAPTURE_SLOT]
	_battle.call("_apply_gimmick_hits", second_hit)
	await _settle_frames(2)
	_capture("03_lock_chain_cleared_break.png")
	await _wait_seconds(1.0)
	_capture("04_lock_chain_clear_settled.png")
	_write_manifest()
	if _battle != null and is_instance_valid(_battle):
		root.remove_child(_battle)
		_battle.queue_free()
	if _fake_game_state != null and is_instance_valid(_fake_game_state):
		_fake_game_state.queue_free()
	await _settle_frames(1)
	_finish()


func _capture(file_name: String) -> void:
	var directory := ProjectSettings.globalize_path(OUTPUT_DIR)
	var dir_error := DirAccess.make_dir_recursive_absolute(directory)
	if dir_error != OK:
		_fail("Could not create capture directory %s: %s" % [directory, error_string(dir_error)])
		return
	var image := root.get_texture().get_image()
	if image == null or image.is_empty():
		_fail("Viewport image unavailable for %s." % file_name)
		return
	var full_path := directory.path_join(file_name)
	var save_error := image.save_png(full_path)
	if save_error != OK:
		_fail("Could not save lock capture %s: %s" % [file_name, error_string(save_error)])
		return
	_captures.append(full_path)
	print("LOCK_CHAIN_CAPTURE %s" % full_path)


func _write_manifest() -> void:
	var directory := ProjectSettings.globalize_path(OUTPUT_DIR)
	DirAccess.make_dir_recursive_absolute(directory)
	var file := FileAccess.open(OUTPUT_DIR.path_join("manifest.json"), FileAccess.WRITE)
	if file == null:
		_fail("Could not write lock capture manifest.")
		return
	file.store_string(JSON.stringify({
		"captures": _captures,
		"states": ["locked_2_hits", "damaged_1_hit", "cleared_break", "clear_settled"],
		"registry_id": "stage_lock_chain",
		"art_key": "lock_chain",
		"notes": "Runtime visual adapter uses lock_block_0.png and preserves the current two-hit lock behavior.",
	}, "\t"))


func _force_basic_board(battle: Node) -> void:
	var slots: Array = battle.get("slot_tiles")
	for index in slots.size():
		var tile = slots[index]
		if tile is not Dictionary:
			continue
		battle.call("_set_tile_kind", tile, BASIC_KINDS[index % BASIC_KINDS.size()], false)
		if int((tile as Dictionary).get("gimmick_type", 0)) != 0:
			battle.call("_clear_tile_gimmick", tile)
	battle.set("active_shift_slot", -1)
	battle.set("active_hammer_slot", -1)
	battle.set("is_dragging", false)
	var selection: Array = battle.get("selected_path")
	selection.clear()
	battle.call("_refresh_tile_visuals")


func _debug_block_test_config() -> Dictionary:
	return {
		"preview_overlay": {"enabled": false},
		"use_legacy_random_chests": false,
		"party_payload": {
			"max_health": 4000,
			"attacks": {"red": 100, "blue": 120, "green": 140, "yellow": 160},
			"names": {"red": "Red", "blue": "Blue", "green": "Green", "yellow": "Yellow"},
			"cards": [
				_test_card(1, "Red", "red", 100, 1000),
				_test_card(2, "Blue", "blue", 120, 1000),
				_test_card(3, "Green", "green", 140, 1000),
				_test_card(4, "Yellow", "yellow", 160, 1000),
			],
		},
		"stages": [[
			{"name": "Lock Capture Target", "max_health": 10000, "health": 10000, "damage": 100, "timer": 3, "weakness": 0, "monster_id": 1},
		]],
	}


func _test_card(catalog_id: int, card_name: String, color: String, atk: int, hp: int) -> Dictionary:
	return {
		"id": catalog_id,
		"catalog_id": catalog_id,
		"asset_id": catalog_id,
		"name": card_name,
		"rarity": "R",
		"class": "warrior",
		"color": color,
		"atk": atk,
		"hp": hp,
		"cost": 1,
		"battle_attack": atk,
		"battle_health": hp,
		"active_skill_id": 0,
		"active_skill_turns": 0,
		"passive_effects": [],
	}


func _enable_debug_tools() -> void:
	if root.get_node_or_null("GameState") != null:
		return
	_fake_game_state = _SmokeGameState.new()
	_fake_game_state.name = "GameState"
	root.add_child(_fake_game_state)


func _settle_frames(count: int) -> void:
	for _index in count:
		await process_frame


func _wait_seconds(seconds: float) -> void:
	await create_timer(seconds).timeout


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)


func _finish() -> void:
	if _failures.is_empty():
		print("SPECIAL_BLOCK_LOCK_CHAIN_CAPTURE_OK captures=%d output=%s" % [_captures.size(), ProjectSettings.globalize_path(OUTPUT_DIR)])
		quit(0)
		return
	print("SPECIAL_BLOCK_LOCK_CHAIN_CAPTURE_FAIL")
	for failure in _failures:
		push_error(failure)
	quit(1)


class _SmokeGameState:
	extends Node

	var player_profile := {"debug_tools_enabled": true}

	func is_debug_tools_enabled() -> bool:
		return true

	func get_active_battle_items() -> Array:
		return []
