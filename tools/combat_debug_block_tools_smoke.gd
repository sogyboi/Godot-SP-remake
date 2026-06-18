extends SceneTree

const BattleScene := preload("res://scenes/battlescene.tscn")

const BASIC_KINDS: Array[String] = ["red", "blue", "green", "yellow"]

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
	_check_basic_tile_sprites(battle)
	_check_debug_panel_buttons(battle)
	_check_all_special_specs(battle)
	_check_all_gimmick_specs(battle)
	_check_guarded_replacement_paths(battle)

	battle.queue_free()
	await process_frame
	_restore_debug_tools()

	if _failures.is_empty():
		print("COMBAT_DEBUG_BLOCK_TOOLS_SMOKE_OK")
		quit(0)
		return

	print("COMBAT_DEBUG_BLOCK_TOOLS_SMOKE_FAIL")
	for failure in _failures:
		push_error(failure)
	quit(1)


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
			{"name": "Debug Target", "max_health": 10000, "health": 10000, "damage": 100, "timer": 3, "weakness": 0, "monster_id": 1},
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


func _check_debug_panel_buttons(battle: Node) -> void:
	battle.call("_debug_build_combat_panel")
	var panel := battle.get("debug_combat_panel") as Control
	if panel == null or not is_instance_valid(panel):
		_fail("Combat debug panel was not created.")
		return
	var scroll := panel.find_child("DebugActionScroll", true, false) as ScrollContainer
	if scroll == null:
		_fail("Combat debug panel does not use a scrollable action area.")
	var button_texts := _collect_button_texts(panel)
	for spec in battle.call("_debug_special_block_specs"):
		var label := String((spec as Dictionary).get("label", ""))
		if not button_texts.has(label):
			_fail("Combat debug panel is missing special button %s." % label)
	for spec in battle.call("_debug_gimmick_block_specs"):
		var label := String((spec as Dictionary).get("label", ""))
		if not button_texts.has(label):
			_fail("Combat debug panel is missing gimmick button %s." % label)
	battle.call("_debug_close_combat_debug_panel")


func _collect_button_texts(node: Node) -> Dictionary:
	var result := {}
	if node is Button:
		result[String((node as Button).text)] = true
	for child in node.get_children():
		var child_texts := _collect_button_texts(child)
		for key in child_texts.keys():
			result[key] = true
	return result


func _check_all_special_specs(battle: Node) -> void:
	var specs: Array = battle.call("_debug_special_block_specs")
	if specs.size() != 13:
		_fail("Expected 13 special debug specs, got %d." % specs.size())
	for index in specs.size():
		var spec := specs[index] as Dictionary
		_force_basic_board(battle)
		battle.rng.seed = 1000 + index
		var before := _board_signature(battle)
		battle.call("_debug_spawn_special_from_spec", spec)
		var changed_slots := _changed_slots(before, _board_signature(battle))
		if changed_slots.size() != 1:
			_fail("Special %s changed %d slots, expected exactly one." % [String(spec.get("label", "")), changed_slots.size()])
			continue
		var tile := _tile_at(battle, changed_slots[0])
		if tile.is_empty():
			_fail("Special %s changed an invalid slot." % String(spec.get("label", "")))
			continue
		var display_kind := String(battle.call("_display_kind_for_tile", tile))
		var expected_display := String(spec.get("display", spec.get("kind", "")))
		if display_kind != expected_display:
			_fail("Special %s displayed %s, expected %s." % [String(spec.get("label", "")), display_kind, expected_display])
		if bool(tile.get("special_powered", false)) != bool(spec.get("powered", false)):
			_fail("Special %s powered state was %s, expected %s." % [String(spec.get("label", "")), str(tile.get("special_powered", false)), str(spec.get("powered", false))])
		if int(tile.get("gimmick_type", 0)) != 0:
			_fail("Special %s added a gimmick unexpectedly." % String(spec.get("label", "")))
		_assert_tile_has_visible_sprite(tile, "Special %s" % String(spec.get("label", "")))


func _check_all_gimmick_specs(battle: Node) -> void:
	var specs: Array = battle.call("_debug_gimmick_block_specs")
	if specs.size() != 9:
		_fail("Expected 9 gimmick debug specs, got %d." % specs.size())
	for index in specs.size():
		var spec := specs[index] as Dictionary
		_force_basic_board(battle)
		battle.rng.seed = 2000 + index
		var before := _board_signature(battle)
		battle.call("_debug_spawn_gimmick_from_spec", spec)
		var changed_slots := _changed_slots(before, _board_signature(battle))
		if changed_slots.size() != 1:
			_fail("Gimmick %s changed %d slots, expected exactly one." % [String(spec.get("label", "")), changed_slots.size()])
			continue
		var tile := _tile_at(battle, changed_slots[0])
		if tile.is_empty():
			_fail("Gimmick %s changed an invalid slot." % String(spec.get("label", "")))
			continue
		if int(tile.get("gimmick_type", 0)) != int(spec.get("type", 0)):
			_fail("Gimmick %s applied type %d, expected %d." % [String(spec.get("label", "")), int(tile.get("gimmick_type", 0)), int(spec.get("type", 0))])
		if not BASIC_KINDS.has(String(tile.get("kind", ""))):
			_fail("Gimmick %s replaced the tile kind instead of adding a gimmick." % String(spec.get("label", "")))
		_assert_tile_has_visible_sprite(tile, "Gimmick %s" % String(spec.get("label", "")))


func _check_basic_tile_sprites(battle: Node) -> void:
	_force_basic_board(battle)
	var slots: Array = battle.get("slot_tiles")
	for index in BASIC_KINDS.size():
		if index >= slots.size() or slots[index] is not Dictionary:
			_fail("Basic tile %s was not available for sprite verification." % BASIC_KINDS[index])
			continue
		_assert_tile_has_visible_sprite(slots[index] as Dictionary, "Basic tile %s" % BASIC_KINDS[index])


func _assert_tile_has_visible_sprite(tile: Dictionary, label: String) -> void:
	var sprite := tile.get("sprite") as Sprite2D
	if sprite == null or not is_instance_valid(sprite):
		_fail("%s has no live sprite." % label)
		return
	if sprite.texture == null:
		_fail("%s has an empty sprite texture." % label)
		return
	var texture_size := sprite.texture.get_size()
	if texture_size.x <= 0.0 or texture_size.y <= 0.0:
		_fail("%s has a zero-size sprite texture." % label)
	if is_zero_approx(sprite.scale.x) or is_zero_approx(sprite.scale.y):
		_fail("%s has zero sprite scale." % label)


func _check_guarded_replacement_paths(battle: Node) -> void:
	var special_spec := (battle.call("_debug_special_block_specs") as Array)[0] as Dictionary
	var gimmick_spec := (battle.call("_debug_gimmick_block_specs") as Array)[0] as Dictionary

	_force_basic_board(battle)
	var active_selection: Array = battle.get("selected_path")
	active_selection.clear()
	active_selection.append(0)
	var before_selection := _board_signature(battle)
	battle.call("_debug_spawn_special_from_spec", special_spec)
	if _board_signature(battle) != before_selection:
		_fail("Special debug replacement ignored the active selection guard.")
	_clear_selection_state(battle)

	_force_basic_board(battle)
	var slots: Array = battle.get("slot_tiles")
	for tile in slots:
		if tile is Dictionary:
			battle.call("_set_tile_kind", tile, "hammer", false)
	var before_no_basic := _board_signature(battle)
	battle.call("_debug_spawn_special_from_spec", special_spec)
	if _board_signature(battle) != before_no_basic:
		_fail("Special debug replacement overwrote a board with no safe basic slots.")
	battle.call("_debug_spawn_gimmick_from_spec", gimmick_spec)
	if _board_signature(battle) != before_no_basic:
		_fail("Gimmick debug replacement overwrote a board with no safe basic slots.")


func _force_basic_board(battle: Node) -> void:
	var slots: Array = battle.get("slot_tiles")
	for index in slots.size():
		var tile = slots[index]
		if tile is not Dictionary:
			continue
		battle.call("_set_tile_kind", tile, BASIC_KINDS[index % BASIC_KINDS.size()], false)
		if int((tile as Dictionary).get("gimmick_type", 0)) != 0:
			battle.call("_clear_tile_gimmick", tile)
	_clear_selection_state(battle)
	battle.call("_refresh_tile_visuals")


func _clear_selection_state(battle: Node) -> void:
	var selection: Array = battle.get("selected_path")
	selection.clear()
	battle.set("active_shift_slot", -1)
	battle.set("active_hammer_slot", -1)
	battle.set("is_dragging", false)


func _tile_at(battle: Node, slot_index: int) -> Dictionary:
	var slots: Array = battle.get("slot_tiles")
	if slot_index < 0 or slot_index >= slots.size():
		return {}
	if slots[slot_index] is Dictionary:
		return slots[slot_index] as Dictionary
	return {}


func _board_signature(battle: Node) -> Array[String]:
	var result: Array[String] = []
	for tile in battle.get("slot_tiles"):
		if tile is not Dictionary:
			result.append("<null>")
			continue
		var data := tile as Dictionary
		result.append("%s:%s:%d" % [
			String(data.get("kind", "")),
			str(bool(data.get("special_powered", false))),
			int(data.get("gimmick_type", 0)),
		])
	return result


func _changed_slots(before: Array[String], after: Array[String]) -> Array[int]:
	var result: Array[int] = []
	var count := mini(before.size(), after.size())
	for index in count:
		if before[index] != after[index]:
			result.append(index)
	if before.size() != after.size():
		for index in range(count, maxi(before.size(), after.size())):
			result.append(index)
	return result


func _fail(message: String) -> void:
	_failures.append(message)


class _SmokeGameState:
	extends Node

	var player_profile := {"debug_tools_enabled": true}

	func is_debug_tools_enabled() -> bool:
		return true
