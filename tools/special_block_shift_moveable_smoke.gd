extends SceneTree

const BattleScene := preload("res://scenes/battlescene.tscn")

const GIMMICK_SHIFT := 25
const BASIC_KINDS: Array[String] = ["red", "blue", "green", "yellow"]
const SHIFT_IDLE_REGION := Rect2(173, 229, 61, 60)
const SHIFT_SELECTED_REGION := Rect2(243, 4, 74, 68)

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
	await _check_shift_visual_states_and_swap(battle)

	battle.queue_free()
	await process_frame
	_restore_debug_tools()

	if _failures.is_empty():
		print("SPECIAL_BLOCK_SHIFT_MOVEABLE_SMOKE_OK")
		quit(0)
		return

	print("SPECIAL_BLOCK_SHIFT_MOVEABLE_SMOKE_FAIL")
	for failure in _failures:
		push_error(failure)
	quit(1)


func _check_registry_mapping(battle: Node) -> void:
	_expect(battle.has_method("debug_gimmick_runtime_registry_state"), "BattleScene exposes debug_gimmick_runtime_registry_state.")
	if not battle.has_method("debug_gimmick_runtime_registry_state"):
		return
	var state := battle.call("debug_gimmick_runtime_registry_state", GIMMICK_SHIFT) as Dictionary
	_expect(str(state.get("registry_id", "")) == "stage_shift_moveable", "Shift maps to stage_shift_moveable.")
	_expect(str(state.get("art_key", "")) == "shift_moveable", "Shift maps to shift_moveable art key.")
	_expect(str(state.get("implementation_status", "")) == "implemented_runtime_visual_adapter", "Shift registry status marks runtime visual adapter.")
	var states: Array = state.get("states", [])
	for required_state in ["idle", "selected", "activated"]:
		_expect(states.has(required_state), "Shift runtime art exposes %s state." % required_state)


func _check_shift_visual_states_and_swap(battle: Node) -> void:
	battle.call("_set_tile_gimmick", 0, {"type": GIMMICK_SHIFT, "label": "Shift smoke"})
	var source_tile := _tile_at(battle, 0)
	_expect(int(source_tile.get("gimmick_type", 0)) == GIMMICK_SHIFT, "Shift gimmick applies to source tile.")
	_expect(not bool(source_tile.get("gimmick_blocks_link", true)), "Shift remains a manual-selection gimmick, not a link blocker.")
	_expect(_tile_gimmick_region(source_tile) == SHIFT_IDLE_REGION, "Shift idle state uses block_move_off art.")

	battle.call("_enter_shift_selection", 0)
	await process_frame
	source_tile = _tile_at(battle, 0)
	_expect(int(battle.get("active_shift_slot")) == 0, "Shift selection activates the source slot.")
	_expect(_tile_gimmick_region(source_tile) == SHIFT_SELECTED_REGION, "Shift selected state uses block_move_on art.")
	var targets: Array = battle.get("shift_target_slots")
	_expect(not targets.is_empty(), "Shift selection exposes at least one normal target.")
	if targets.is_empty():
		return
	var target_slot := int(targets[0])
	var source_kind := String(source_tile.get("kind", ""))
	var target_before := _tile_at(battle, target_slot)
	var target_kind := String(target_before.get("kind", ""))

	battle.call("_resolve_shift_swap", target_slot)
	await process_frame

	var source_after := _tile_at(battle, 0)
	var target_after := _tile_at(battle, target_slot)
	_expect(int(battle.get("active_shift_slot")) == -1, "Shift selection clears after swap.")
	_expect(int(source_after.get("gimmick_type", 0)) == 0, "Shift gimmick leaves original source slot after swap.")
	_expect(String(source_after.get("kind", "")) == target_kind, "Source slot receives target payload kind.")
	_expect(int(target_after.get("gimmick_type", 0)) == GIMMICK_SHIFT, "Shift gimmick moves to target slot with payload.")
	_expect(String(target_after.get("kind", "")) == source_kind, "Target slot receives source payload kind.")
	_expect(_tile_gimmick_region(target_after) == SHIFT_IDLE_REGION, "Shift returns to idle art after swap.")


func _tile_gimmick_region(tile: Dictionary) -> Rect2:
	var sprite := tile.get("gimmick_sprite") as Sprite2D
	if sprite == null or not is_instance_valid(sprite):
		return Rect2()
	var atlas := sprite.texture as AtlasTexture
	if atlas == null:
		return Rect2()
	return atlas.region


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
			{"name": "Shift Smoke Target", "max_health": 10000, "health": 10000, "damage": 100, "timer": 3, "weakness": 0, "monster_id": 1},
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
