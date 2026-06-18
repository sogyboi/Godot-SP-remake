extends SceneTree

const BattleSceneScript = preload("res://scripts/battle_scene.gd")

const BASIC_KINDS: Array[String] = ["red", "blue", "green", "yellow"]
const SUPER_REWARD_KINDS: Array[String] = ["dynamite", "triple_arrow", "potion_advanced", "double_sword"]
const SUPER_STAGE_KINDS: Array[String] = ["hammer", "dynamite", "triple_arrow", "double_sword", "potion_advanced"]
const NORMAL_STAGE_KINDS: Array[String] = ["potion", "bomb", "arrow", "sword"]

var _failures: Array[String] = []


func _init() -> void:
	_run()


func _run() -> void:
	var battle := _new_battle()
	_check_combo_reward_thresholds(battle)
	_check_dynamite_columns(battle)
	_check_special_family_link_rules(battle)
	_check_rainbow_link_rules(battle)
	_check_super_blocks_are_combo_only(battle)
	_check_source_guards()

	if _failures.is_empty():
		print("SPECIAL_BLOCK_SMOKE_OK")
		print("COMBAT_BOARD_RULES_SMOKE_OK")
		_cleanup_battle(battle)
		quit(0)
		return

	for failure in _failures:
		push_error(failure)
	_cleanup_battle(battle)
	quit(1)


func _new_battle() -> Node:
	var battle := BattleSceneScript.new()
	battle.status_label = Label.new()
	battle.embedded_preview_mode = true
	battle.current_stage_random_specials_enabled = true
	battle.current_stage_special_kinds = []
	battle.bonus_bomb_spawn_count = 0
	battle.bonus_special_spawn_count = 0
	battle.rng.seed = 12345
	_configure_test_board(battle, 5, 5)
	return battle


func _cleanup_battle(battle: Node) -> void:
	if battle == null:
		return
	var status_label: Label = battle.status_label
	if status_label != null and is_instance_valid(status_label):
		status_label.free()
	battle.status_label = null
	battle.free()


func _configure_test_board(battle: Node, column_count: int, row_count: int) -> void:
	var board_slots: Array[Vector2] = []
	var columns: Array[Array] = []
	var slot_to_column: Dictionary = {}
	var slot_to_row: Dictionary = {}
	var slot_tiles: Array = []
	for column_index in range(column_count):
		var column_slots: Array[int] = []
		for row_index in range(row_count):
			var slot_index := board_slots.size()
			board_slots.append(Vector2(float(column_index) * 72.0, float(row_index) * 72.0))
			slot_to_column[slot_index] = column_index
			slot_to_row[slot_index] = row_index
			slot_tiles.append(_tile("red", slot_index))
			column_slots.append(slot_index)
		columns.append(column_slots)
	battle.board_slots = board_slots
	battle.columns = columns
	battle.slot_to_column = slot_to_column
	battle.slot_to_row = slot_to_row
	battle.slot_tiles = slot_tiles


func _tile(kind: String, slot_index: int, powered: bool = false) -> Dictionary:
	return {
		"kind": kind,
		"sprite": null,
		"slot_index": slot_index,
		"armed": false,
		"source_color": "",
		"special_powered": powered,
		"special_timer": 0,
		"special_label": null,
		"prepared_targets": [],
		"gimmick_type": 0,
		"gimmick_hits_remaining": 0,
		"gimmick_timer": 0,
		"gimmick_blocks_link": false,
		"gimmick_sprite": null,
		"gimmick_label": null,
	}


func _check_combo_reward_thresholds(battle: Node) -> void:
	var before := _board_signature(battle)
	if battle._award_special_combo_reward(0):
		_fail("combo 0 should not award a special block")
	if battle._award_special_combo_reward(2):
		_fail("combo 2 should not award a special block")
	if _board_signature(battle) != before:
		_fail("combo <3 should leave the board unchanged")

	var seen_combo_three_rewards: Dictionary = {}
	for seed in range(40):
		battle.rng.seed = seed
		var reward_kind := String(battle._combo_three_reward_kind())
		seen_combo_three_rewards[reward_kind] = true
		if not ["dynamite", "triple_arrow", "potion", "double_sword"].has(reward_kind):
			_fail("combo 3-4 reward pool returned unexpected kind %s" % reward_kind)
	for expected_kind in ["dynamite", "triple_arrow", "potion", "double_sword"]:
		if not seen_combo_three_rewards.has(expected_kind):
			_fail("combo 3-4 reward pool did not produce %s during deterministic coverage" % expected_kind)

	for combo_count in [3, 4]:
		for seed in range(12):
			_configure_test_board(battle, 5, 5)
			battle.rng.seed = seed
			if not battle._award_special_combo_reward(combo_count):
				_fail("combo %d should insert a powered non-hammer reward" % combo_count)
				continue
			var reward_tiles := _non_basic_tiles(battle)
			if reward_tiles.size() != 1:
				_fail("combo %d should insert exactly one special reward, got %d" % [combo_count, reward_tiles.size()])
				continue
			var tile: Dictionary = reward_tiles[0]
			var display_kind := String(battle._display_kind_for_tile(tile))
			if not SUPER_REWARD_KINDS.has(display_kind):
				_fail("combo %d inserted %s, expected only dynamite/triple_arrow/potion_advanced/double_sword" % [combo_count, display_kind])
			if not bool(tile.get("special_powered", false)):
				_fail("combo %d inserted an unpowered reward %s" % [combo_count, display_kind])
			if display_kind == "hammer":
				_fail("combo %d should not insert hammer" % combo_count)

	for combo_count in [5, 8]:
		_configure_test_board(battle, 5, 5)
		if not battle._award_special_combo_reward(combo_count):
			_fail("combo %d should insert a hammer" % combo_count)
			continue
		var reward_tiles := _non_basic_tiles(battle)
		if reward_tiles.size() != 1:
			_fail("combo %d should insert exactly one hammer, got %d" % [combo_count, reward_tiles.size()])
			continue
		var tile: Dictionary = reward_tiles[0]
		if String(tile.get("kind", "")) != "hammer":
			_fail("combo %d inserted %s instead of hammer" % [combo_count, String(tile.get("kind", ""))])
		if bool(tile.get("special_powered", false)):
			_fail("combo %d hammer reward should not be powered" % combo_count)


func _board_signature(battle: Node) -> Array[String]:
	var result: Array[String] = []
	for tile in battle.slot_tiles:
		if tile == null:
			result.append("<null>")
			continue
		result.append("%s:%s" % [String(tile.get("kind", "")), str(bool(tile.get("special_powered", false)))])
	return result


func _non_basic_tiles(battle: Node) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for tile in battle.slot_tiles:
		if tile == null:
			continue
		if not BASIC_KINDS.has(String(tile.get("kind", ""))):
			result.append(tile)
	return result


func _check_dynamite_columns(battle: Node) -> void:
	_configure_test_board(battle, 5, 5)
	_assert_slots(battle._dynamite_slots(12), _expected_columns(battle, [1, 2, 3]), "center dynamite clears three columns")
	_assert_slots(battle._dynamite_slots(2), _expected_columns(battle, [0, 1]), "left-edge dynamite clears two columns")
	_assert_slots(battle._dynamite_slots(22), _expected_columns(battle, [3, 4]), "right-edge dynamite clears two columns")
	_assert_slots(battle._dynamite_column_center_slots(12), [7, 12, 17], "center dynamite chooses column-center targets")
	_assert_slots(battle._dynamite_column_center_slots(2), [2, 7], "left-edge dynamite chooses edge column-center targets")

	var dynamite_tile := _tile("bomb", 12, true)
	_assert_slots(battle._special_targets_for_tile(dynamite_tile), _expected_columns(battle, [1, 2, 3]), "powered bomb/dynamite targets columns")


func _check_special_family_link_rules(battle: Node) -> void:
	_assert_link_rule(battle, ["sword", "red", "red", "red", "double_sword"], true, "sword chains to double sword")
	_assert_link_rule(battle, ["bomb", "red", "red", "red", "dynamite"], true, "bomb chains to dynamite")
	_assert_link_rule(battle, ["arrow", "red", "red", "red", "triple_arrow"], true, "arrow chains to triple arrow")
	_assert_link_rule(battle, ["potion", "red", "red", "red", "potion_advanced"], true, "potion chains to advanced potion")
	_assert_link_rule(battle, ["red", "red", "red", "bomb"], true, "basic color chain can end on first special")
	_assert_link_rule(battle, ["bomb", "dynamite", "bomb"], true, "bomb-only family chain is valid")
	_assert_link_rule(battle, ["arrow", "red", "red", "red", "bomb"], false, "arrow chain rejects bomb")
	_assert_link_rule(battle, ["sword", "red", "red", "red", "bomb"], false, "sword chain rejects bomb")
	_assert_link_rule(battle, ["bomb", "red", "red", "red", "sword"], false, "bomb chain rejects sword")
	_assert_link_rule(battle, ["potion", "red", "red", "red", "arrow"], false, "potion chain rejects arrow")
	_assert_link_rule(battle, ["bomb", "dynamite", "sword"], false, "special-only chain rejects mixed families")


func _check_rainbow_link_rules(battle: Node) -> void:
	_assert_link_rule(battle, ["rainbow", "green", "green"], true, "rainbow can start a green chain")
	_assert_link_rule(battle, ["green", "rainbow", "blue"], true, "rainbow can bridge into another basic color")
	_assert_link_rule(battle, ["green", "rainbow", "potion"], true, "rainbow can bridge from a basic color into an ability special")
	_assert_link_rule(battle, ["potion", "rainbow", "green"], true, "rainbow can bridge from an ability special into a basic color")
	_assert_link_rule(battle, ["green", "rainbow", "blue", "rainbow", "yellow"], true, "multiple rainbows can bridge color changes")
	_assert_link_rule(battle, ["green", "blue"], false, "basic color changes still require a rainbow bridge")

	_configure_test_board(battle, 5, 5)
	battle.slot_tiles[0] = _tile("green", 0)
	battle.slot_tiles[1] = _tile("rainbow", 1)
	battle.slot_tiles[2] = _tile("blue", 2)
	battle.slot_tiles[3] = _tile("potion", 3)
	battle.selected_path.clear()
	battle.selected_path.append(0)
	battle.selected_path.append(1)
	var preview_after_rainbow: Dictionary = battle._path_preview_state()
	if not bool(preview_after_rainbow.get("show_all", false)):
		_fail("rainbow preview should allow choosing another color or special after the rainbow")
	var preview_kinds: Array[String] = battle._preview_highlight_kinds()
	for expected_kind in ["red", "blue", "green", "yellow", "rainbow", "potion"]:
		if not preview_kinds.has(expected_kind):
			_fail("rainbow preview is missing %s as an allowed next kind" % expected_kind)

	battle.selected_path.append(2)
	var preview_after_color: Dictionary = battle._path_preview_state()
	if bool(preview_after_color.get("show_all", false)):
		_fail("rainbow preview should return to color-locked mode after selecting the next color")
	if String(preview_after_color.get("current_color", "")) != "blue":
		_fail("rainbow preview should update current color to blue after the bridged tile")


func _assert_link_rule(battle: Node, kinds: Array[String], expected: bool, label: String) -> void:
	_configure_test_board(battle, 5, 5)
	var path: Array[int] = []
	for index in kinds.size():
		path.append(index)
		battle.slot_tiles[index] = _tile(kinds[index], index)
	var live_valid := bool(battle._path_is_valid(path))
	if live_valid != expected:
		_fail("%s live validator expected %s got %s" % [label, str(expected), str(live_valid)])
	var sim_valid := bool(battle._pvp_duel_ai_sim_path_is_valid(battle.slot_tiles, path))
	if sim_valid != expected:
		_fail("%s PvP sim validator expected %s got %s" % [label, str(expected), str(sim_valid)])


func _expected_columns(battle: Node, column_indices: Array[int]) -> Array[int]:
	var result: Array[int] = []
	for column_index in column_indices:
		for slot_index in battle.columns[column_index]:
			result.append(int(slot_index))
	result.sort()
	return result


func _assert_slots(actual_variant: Variant, expected: Array[int], label: String) -> void:
	var actual: Array[int] = []
	if actual_variant is Array:
		for slot_index in actual_variant:
			actual.append(int(slot_index))
	actual.sort()
	expected.sort()
	if actual != expected:
		_fail("%s expected %s got %s" % [label, str(expected), str(actual)])


func _check_super_blocks_are_combo_only(battle: Node) -> void:
	for super_kind in SUPER_STAGE_KINDS:
		if String(battle._random_spawnable_board_kind(super_kind)) != "":
			_fail("%s should not be eligible for random board spawning" % super_kind)
		if int(battle._special_spawn_weight(super_kind)) != 0:
			_fail("%s should have zero random spawn weight" % super_kind)

	for normal_kind in NORMAL_STAGE_KINDS:
		if String(battle._random_spawnable_board_kind(normal_kind)) != normal_kind:
			_fail("%s should remain eligible for normal random board spawning" % normal_kind)
		if int(battle._special_spawn_weight(normal_kind)) <= 0:
			_fail("%s should retain positive random spawn weight" % normal_kind)

	battle.current_stage_random_specials_enabled = true
	battle.current_stage_special_kinds = SUPER_STAGE_KINDS.duplicate()
	for seed in range(50):
		battle.rng.seed = seed
		var spawned_kind := String(battle._random_tile_kind())
		if SUPER_STAGE_KINDS.has(spawned_kind):
			_fail("random board spawn produced combo-only super block %s" % spawned_kind)
		if not BASIC_KINDS.has(spawned_kind):
			_fail("random board spawn with only super specials should fall back to basic tiles, got %s" % spawned_kind)


func _check_source_guards() -> void:
	var source := FileAccess.get_file_as_string("res://scripts/battle_scene.gd")
	_assert_source_contains(source, "var awarded_combo_reward := _award_special_combo_reward(int(cycle_state.get(\"combo_wave_bonus\", 0))) if advance_enemy_turn else false", "combo reward is gated to player-turn cycle continuation")
	_assert_source_contains(source, "if not awarded_combo_reward:", "board-reset fallback does not double-insert combo rewards")

	var award_index := source.find("var awarded_combo_reward := _award_special_combo_reward")
	var actions_index := source.find("await _resolve_cycle_actions(cycle_state)", award_index)
	var tick_index := source.find("_tick_party_skill_cooldowns()", actions_index)
	var enemy_index := source.find("await _advance_enemy_turns()", tick_index)
	if award_index == -1 or actions_index == -1 or tick_index == -1 or enemy_index == -1:
		_fail("reward insertion source guard could not find the cycle continuation sequence")
	elif not (award_index < actions_index and actions_index < tick_index and tick_index < enemy_index):
		_fail("combo reward insertion should occur before enemy turn continuation")


func _assert_source_contains(source: String, needle: String, label: String) -> void:
	if not source.contains(needle):
		_fail("%s missing source guard: %s" % [label, needle])


func _fail(message: String) -> void:
	_failures.append(message)
