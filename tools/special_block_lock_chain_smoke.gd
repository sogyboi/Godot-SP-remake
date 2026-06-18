extends SceneTree

const BattleScene := preload("res://scenes/battlescene.tscn")

const GIMMICK_LOCK := 1
const BASIC_KINDS: Array[String] = ["red", "blue", "green", "yellow"]
const LOCK_REGION := Rect2(650, 113, 106, 93)

var _failures: Array[String] = []
var _fake_game_state: Node = null
var _existing_game_state: Node = null
var _original_profile: Dictionary = {}


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_enable_debug_tools()

	var battle := BattleScene.instantiate()
	battle.configure_embedded_preview(_debug_block_test_config())
	root.add_child(battle)
	await process_frame
	await process_frame

	battle.set("battle_state", 0)
	_force_basic_board(battle)
	_check_registry_mapping(battle)
	await _check_lock_visual_states_and_hits(battle)

	battle.queue_free()
	await process_frame
	_restore_debug_tools()

	if _failures.is_empty():
		print("SPECIAL_BLOCK_LOCK_CHAIN_SMOKE_OK")
		quit(0)
		return

	print("SPECIAL_BLOCK_LOCK_CHAIN_SMOKE_FAIL")
	for failure in _failures:
		push_error(failure)
	quit(1)


func _check_registry_mapping(battle: Node) -> void:
	_expect(battle.has_method("debug_gimmick_runtime_registry_state"), "BattleScene exposes debug_gimmick_runtime_registry_state.")
	if not battle.has_method("debug_gimmick_runtime_registry_state"):
		return
	var state := battle.call("debug_gimmick_runtime_registry_state", GIMMICK_LOCK) as Dictionary
	_expect(str(state.get("registry_id", "")) == "stage_lock_chain", "Lock maps to stage_lock_chain.")
	_expect(str(state.get("art_key", "")) == "lock_chain", "Lock maps to lock_chain art key.")
	_expect(str(state.get("implementation_status", "")) == "implemented_runtime_visual_adapter", "Lock registry status marks runtime visual adapter.")
	var states: Array = state.get("states", [])
	for required_state in ["idle", "damaged"]:
		_expect(states.has(required_state), "Lock runtime art exposes %s state." % required_state)


func _check_lock_visual_states_and_hits(battle: Node) -> void:
	battle.call("_set_tile_gimmick", 0, {"type": GIMMICK_LOCK, "label": "Lock smoke"})
	var tile := _tile_at(battle, 0)
	_expect(int(tile.get("gimmick_type", 0)) == GIMMICK_LOCK, "Lock gimmick applies to source tile.")
	_expect(bool(tile.get("gimmick_blocks_link", false)), "Lock remains a blocking gimmick.")
	_expect(int(tile.get("gimmick_hits_remaining", 0)) == 2, "Lock keeps current two-hit behavior.")
	_expect(_tile_gimmick_region(tile) == LOCK_REGION, "Lock idle state uses chain overlay art.")
	_expect(_tile_gimmick_label(tile) == "2", "Lock idle badge shows two hits remaining.")

	var hit_once: Array[int] = [0]
	battle.call("_apply_gimmick_hits", hit_once)
	await process_frame
	tile = _tile_at(battle, 0)
	_expect(int(tile.get("gimmick_type", 0)) == GIMMICK_LOCK, "Lock remains after first hit.")
	_expect(bool(tile.get("gimmick_blocks_link", false)), "Lock still blocks after first hit.")
	_expect(int(tile.get("gimmick_hits_remaining", 0)) == 1, "Lock decrements to one hit.")
	_expect(_tile_gimmick_region(tile) == LOCK_REGION, "Lock damaged state keeps chain overlay art.")
	_expect(_tile_gimmick_label(tile) == "1", "Lock damaged badge shows one hit remaining.")

	var hit_twice: Array[int] = [0]
	battle.call("_apply_gimmick_hits", hit_twice)
	await process_frame
	tile = _tile_at(battle, 0)
	_expect(int(tile.get("gimmick_type", 0)) == 0, "Lock clears after second hit.")
	_expect(not bool(tile.get("gimmick_blocks_link", true)), "Lock no longer blocks after clear.")
	_expect(_tile_gimmick_sprite_visible(tile) == false, "Lock overlay hides after clear.")


func _tile_gimmick_region(tile: Dictionary) -> Rect2:
	var sprite := tile.get("gimmick_sprite") as Sprite2D
	if sprite == null or not is_instance_valid(sprite):
		return Rect2()
	var atlas := sprite.texture as AtlasTexture
	if atlas == null:
		return Rect2()
	return atlas.region


func _tile_gimmick_label(tile: Dictionary) -> String:
	var label := tile.get("gimmick_label") as Label
	if label == null or not is_instance_valid(label):
		return ""
	return label.text


func _tile_gimmick_sprite_visible(tile: Dictionary) -> bool:
	var sprite := tile.get("gimmick_sprite") as Sprite2D
	return sprite != null and is_instance_valid(sprite) and sprite.visible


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


func _tile_at(battle: Node, slot_index: int) -> Dictionary:
	var slots: Array = battle.get("slot_tiles")
	if slot_index < 0 or slot_index >= slots.size():
		return {}
	if slots[slot_index] is Dictionary:
		return slots[slot_index] as Dictionary
	return {}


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
			{"name": "Lock Smoke Target", "max_health": 10000, "health": 10000, "damage": 100, "timer": 3, "weakness": 0, "monster_id": 1},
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
	_existing_game_state = root.get_node_or_null("GameState")
	if _existing_game_state != null:
		var profile_variant: Variant = _existing_game_state.get("player_profile")
		if profile_variant is Dictionary:
			_original_profile = (profile_variant as Dictionary).duplicate(true)
			var enabled_profile := _original_profile.duplicate(true)
			enabled_profile["debug_tools_enabled"] = true
			_existing_game_state.set("player_profile", enabled_profile)
		return
	_fake_game_state = _SmokeGameState.new()
	_fake_game_state.name = "GameState"
	root.add_child(_fake_game_state)


func _restore_debug_tools() -> void:
	if _existing_game_state != null and not _original_profile.is_empty():
		_existing_game_state.set("player_profile", _original_profile)
	if _fake_game_state != null and is_instance_valid(_fake_game_state):
		_fake_game_state.queue_free()


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


class _SmokeGameState:
	extends Node

	var player_profile := {"debug_tools_enabled": true}

	func is_debug_tools_enabled() -> bool:
		return true

	func get_active_battle_items() -> Array:
		return []
