extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")

const SAVE_PATH := "user://player_state.json"
const BACKUP_PATH := "user://player_state.backup.json"
const EXPORT_PATH := "user://save_exports/owned_card_extreme_stress_export.json"
const TEST_DISABLE_SAVE_META := "codex_disable_persistence"
const COMPACT_SAVE_SHAPE := "owned_card_compact_v1"
const STACK_SAVE_SHAPE := "owned_card_stack_v1"
const TARGET_OWNED_CARD_COUNT := 5000
const STACK_EXPANSION_COUNT := 1200
const SELL_STRESS_COUNT := 777
const ENCHANT_MATERIAL_COUNT := 10

var _failures: Array[String] = []
var _had_save := false
var _had_backup := false
var _save_bytes := PackedByteArray()
var _backup_bytes := PackedByteArray()
var _metrics: Dictionary = {}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_capture_original_files()
	_remove_file(SAVE_PATH)
	_remove_file(BACKUP_PATH)
	_remove_file(EXPORT_PATH)

	var state := _new_state_with_cards(TARGET_OWNED_CARD_COUNT, true)
	var full_cards: Array = state.call("get_owned_cards_snapshot")
	_phase("large_snapshot")
	var stacked_snapshot := _check_large_snapshot(state, full_cards)
	_phase("direct_stacked_reload")
	_check_direct_stacked_reload(stacked_snapshot, full_cards)
	_dispose_state(state)

	_phase("disk_save_load_export")
	_check_disk_save_load_and_export()
	_phase("stack_only_expansion")
	_check_stack_only_save_expansion()
	_phase("corrupted_stack_repair")
	_check_corrupted_stack_repair()
	_phase("duplicate_equipment_uid_repair")
	_check_duplicate_equipment_uid_repair()
	_phase("duplicate_owned_id_repair")
	_check_duplicate_owned_id_repair()
	_phase("large_inventory_mutations")
	_check_large_inventory_mutations()

	_remove_file(EXPORT_PATH)
	_restore_original_files()

	if _failures.is_empty():
		print("OWNED_CARD_EXTREME_STRESS_SMOKE_OK %s" % JSON.stringify(_metrics))
		quit(0)
		return

	for failure in _failures:
		push_error(failure)
	print("OWNED_CARD_EXTREME_STRESS_SMOKE_FAIL %s" % JSON.stringify(_metrics))
	quit(1)


func _phase(label: String) -> void:
	print("owned_card_extreme_stress phase=%s" % label)


func _check_large_snapshot(state: Node, full_cards: Array) -> Dictionary:
	var full_bytes := JSON.stringify({"owned_cards": full_cards}, "\t").to_utf8_buffer().size()
	var start_msec := Time.get_ticks_msec()
	var save_state: Dictionary = state.call("_build_save_state_snapshot")
	var snapshot_ms := Time.get_ticks_msec() - start_msec
	var rows := _array_from(save_state.get("owned_cards", []))
	var compact_bytes := JSON.stringify({"owned_cards": rows}, "\t").to_utf8_buffer().size()
	_metrics["snapshot_ms"] = snapshot_ms
	_metrics["full_owned_bytes"] = full_bytes
	_metrics["stress_owned_bytes"] = compact_bytes
	_metrics["stress_row_count"] = rows.size()
	_metrics["stress_expanded_count"] = _expanded_save_row_count(rows)
	_metrics["stack_row_count"] = _stack_row_count(rows)

	_expect(full_cards.size() == TARGET_OWNED_CARD_COUNT, "stress fixture should have target owned-card count")
	_expect(_expanded_save_row_count(rows) == full_cards.size(), "stacked snapshot preserves expanded owned-card count")
	_expect(_save_rows_are_sparse(rows), "stacked snapshot uses sparse save rows")
	_expect(_stack_row_count(rows) >= 1, "stacked snapshot writes at least one duplicate stack")
	_expect(rows.size() < int(float(full_cards.size()) * 0.10), "stacked snapshot row count stays below 10 percent of owned-card count")
	_expect(compact_bytes < int(float(maxi(full_bytes, 1)) * 0.15), "stacked snapshot is less than 15 percent of full owned-card JSON")
	_expect(snapshot_ms < 2500, "large stacked snapshot should build under 2500 ms")
	return save_state


func _check_direct_stacked_reload(save_state: Dictionary, full_cards: Array) -> void:
	var state := _new_blank_state()
	state.call("_apply_save_metadata", save_state, int(save_state.get("version", 0)))
	var start_msec := Time.get_ticks_msec()
	state.call("_apply_state_data", save_state)
	var reload_ms := Time.get_ticks_msec() - start_msec
	_metrics["direct_reload_ms"] = reload_ms
	var reloaded_cards: Array = state.call("get_owned_cards_snapshot")
	_expect(reloaded_cards.size() == full_cards.size(), "direct stacked reload preserves owned-card count")
	_expect(not bool(state.get("_loaded_save_needs_resave")), "clean stacked reload does not request repeat repair")
	_expect(_owned_ids_are_unique_positive(reloaded_cards), "direct stacked reload keeps owned ids unique")
	for index in [0, 4, 177, 2048, TARGET_OWNED_CARD_COUNT - 1]:
		var expected := _dict_from(full_cards[index])
		var owned_id := int(expected.get("id", -1))
		var actual := state.call("get_owned_card_by_id", owned_id) as Dictionary
		_expect(not actual.is_empty(), "direct stacked reload keeps sample owned id %d" % owned_id)
		_expect(int(actual.get("catalog_id", -1)) == int(expected.get("catalog_id", -1)), "direct stacked reload keeps sample catalog id %d" % owned_id)
	_dispose_state(state)


func _check_disk_save_load_and_export() -> void:
	var state := _new_state_with_cards(TARGET_OWNED_CARD_COUNT, false)
	var cards: Array = state.call("get_owned_cards_snapshot")
	var start_save := Time.get_ticks_msec()
	state.save_game()
	var save_ms := Time.get_ticks_msec() - start_save
	_metrics["disk_save_ms"] = save_ms
	var live_save := _read_json(SAVE_PATH)
	var live_rows := _array_from(live_save.get("owned_cards", []))
	_expect(_expanded_save_row_count(live_rows) == TARGET_OWNED_CARD_COUNT, "disk save preserves expanded owned-card count")
	_expect(_save_rows_are_sparse(live_rows), "disk save writes sparse stacked rows")
	_expect(_stack_row_count(live_rows) >= 1, "disk save writes stacked duplicate rows")

	var reload_state := _new_blank_state(false)
	var start_load := Time.get_ticks_msec()
	reload_state.load_persistent_state()
	var load_ms := Time.get_ticks_msec() - start_load
	_metrics["disk_load_ms"] = load_ms
	var reloaded_cards: Array = reload_state.call("get_owned_cards_snapshot")
	_expect(reloaded_cards.size() == cards.size(), "disk reload preserves large owned-card count")
	_expect(_owned_ids_are_unique_positive(reloaded_cards), "disk reload keeps large owned-card ids unique")
	_expect(save_ms < 3500, "large disk save should finish under 3500 ms")
	_expect(load_ms < 5000, "large disk load should finish under 5000 ms")

	var export_result: Dictionary = reload_state.export_save_to_path(EXPORT_PATH)
	_expect(bool(export_result.get("ok", false)), "large save export should succeed")
	var import_state := _new_blank_state(true)
	var import_result: Dictionary = import_state.import_save_from_path(EXPORT_PATH)
	_expect(bool(import_result.get("ok", false)), "large save import should succeed")
	var imported_cards: Array = import_state.call("get_owned_cards_snapshot")
	_expect(imported_cards.size() == cards.size(), "large save import preserves owned-card count")
	_dispose_state(import_state)
	_dispose_state(reload_state)
	_dispose_state(state)


func _check_stack_only_save_expansion() -> void:
	var fixture := _new_state_with_cards(8, true)
	var source_cards: Array = fixture.call("get_owned_cards_snapshot")
	var source := _dict_from(source_cards[0])
	_dispose_state(fixture)
	var ids: Array = []
	for offset in range(STACK_EXPANSION_COUNT):
		ids.append(900000 + offset)
	var stack_save := {
		"version": 14,
		"player_profile": {
			"username": "StackStress",
			"profile_setup_complete": true,
			"profile_avatar_owned_id": ids[0],
			"profile_avatar_catalog_id": int(source.get("catalog_id", source.get("asset_id", -1))),
		},
		"owned_cards": [
			{
				"save_shape": STACK_SAVE_SHAPE,
				"catalog_id": int(source.get("catalog_id", source.get("asset_id", -1))),
				"asset_id": int(source.get("asset_id", source.get("catalog_id", -1))),
				"count": ids.size(),
				"ids": ids,
			},
		],
		"active_party": [ids[0], -1, -1, -1],
	}
	var state := _new_blank_state()
	state.call("_apply_save_metadata", stack_save, 14)
	state.call("_apply_state_data", stack_save)
	var cards: Array = state.call("get_owned_cards_snapshot")
	_expect(cards.size() == STACK_EXPANSION_COUNT, "stack-only save expands every stacked owned id")
	_expect(not bool(state.get("_loaded_save_needs_resave")), "stack-only clean save does not request repeat repair")
	_expect(_owned_ids_are_unique_positive(cards), "stack-only save expands unique positive ids")
	_dispose_state(state)


func _check_corrupted_stack_repair() -> void:
	var fixture := _new_state_with_cards(8, true)
	var source_cards: Array = fixture.call("get_owned_cards_snapshot")
	var source := _dict_from(source_cards[0])
	_dispose_state(fixture)
	var stack_save := {
		"version": 14,
		"player_profile": {
			"username": "CorruptStackStress",
			"profile_setup_complete": true,
		},
		"owned_cards": [
			{
				"save_shape": STACK_SAVE_SHAPE,
				"catalog_id": int(source.get("catalog_id", source.get("asset_id", -1))),
				"asset_id": int(source.get("asset_id", source.get("catalog_id", -1))),
				"count": 5,
				"ids": [880001, 880002, 880002, -7],
			},
		],
		"active_party": [880001, -1, -1, -1],
	}
	var state := _new_blank_state()
	state.call("_apply_save_metadata", stack_save, 14)
	state.call("_apply_state_data", stack_save)
	var cards: Array = state.call("get_owned_cards_snapshot")
	_expect(cards.size() == 2, "corrupted stack keeps only valid unique ids")
	_expect(bool(state.get("_loaded_save_needs_resave")), "corrupted stack requests repair rewrite")
	var repaired_save: Dictionary = state.call("_build_save_state_snapshot")
	var repaired_rows := _array_from(repaired_save.get("owned_cards", []))
	_expect(_expanded_save_row_count(repaired_rows) == cards.size(), "corrupted stack rewrite preserves repaired expanded count")
	_expect(_save_rows_are_sparse(repaired_rows), "corrupted stack rewrite stays sparse")
	_dispose_state(state)


func _check_duplicate_equipment_uid_repair() -> void:
	var state := _new_state_with_cards(12, true)
	var cards: Array = state.call("get_owned_cards_snapshot")
	var test_save: Dictionary = state.call("_build_save_state_snapshot")
	_dispose_state(state)
	test_save["owned_cards"] = _duplicate_card_array(cards)
	test_save["owned_equipment"] = [
		{"uid": 42, "item_id": 1},
		{"uid": 42, "item_id": 2},
		{"uid": -5, "item_id": 3},
	]
	test_save["equipped_items"] = {
		str(int(_dict_from(cards[0]).get("id", -1))): [42, -1],
	}
	var repair_state := _new_blank_state()
	repair_state.call("_apply_save_metadata", test_save, 14)
	repair_state.call("_apply_state_data", test_save)
	var equipment: Array = repair_state.call("get_owned_equipment_entries")
	_expect(equipment.size() == 3, "duplicate equipment UID repair keeps valid equipment rows")
	_expect(_equipment_uids_are_unique_positive(equipment), "duplicate equipment UID repair assigns unique positive UIDs")
	_expect(bool(repair_state.get("_loaded_save_needs_resave")), "duplicate equipment UID repair requests save rewrite")
	_dispose_state(repair_state)


func _check_duplicate_owned_id_repair() -> void:
	var sell_state := _new_state_with_cards(TARGET_OWNED_CARD_COUNT, true)
	var sell_before := _owned_cards(sell_state).size()
	var duplicated_id := _inject_duplicate_owned_id(sell_state, 1234)
	var sale_total := int(sell_state.sell_owned_cards([duplicated_id]))
	_expect(sale_total > 0, "duplicate-owned-id sale grants gold after repair")
	_expect(_owned_cards(sell_state).size() == sell_before - 1, "duplicate-owned-id sale removes exactly one card")
	_expect(_owned_ids_are_unique_positive(_owned_cards(sell_state)), "duplicate-owned-id sale repairs remaining owned ids")
	_dispose_state(sell_state)

	var snapshot_state := _new_state_with_cards(TARGET_OWNED_CARD_COUNT, true)
	var snapshot_duplicate_id := _inject_duplicate_owned_id(snapshot_state, 2345)
	var snapshot: Dictionary = snapshot_state.call("_build_save_state_snapshot")
	var snapshot_rows := _array_from(snapshot.get("owned_cards", []))
	var repaired_cards := _owned_cards(snapshot_state)
	_expect(repaired_cards.size() == TARGET_OWNED_CARD_COUNT, "duplicate-owned-id snapshot repair keeps live card count")
	_expect(_owned_ids_are_unique_positive(repaired_cards), "duplicate-owned-id snapshot repair leaves live ids unique")
	_expect(_owned_id_occurrence_count(repaired_cards, snapshot_duplicate_id) == 1, "duplicate-owned-id snapshot repair keeps one original id")
	_expect(_expanded_save_row_count(snapshot_rows) == TARGET_OWNED_CARD_COUNT, "duplicate-owned-id snapshot preserves expanded save count")
	_expect(_save_rows_are_sparse(snapshot_rows), "duplicate-owned-id snapshot remains sparse")

	var reload_state := _new_blank_state()
	reload_state.call("_apply_save_metadata", snapshot, int(snapshot.get("version", 0)))
	reload_state.call("_apply_state_data", snapshot)
	var reloaded_cards := _owned_cards(reload_state)
	_expect(reloaded_cards.size() == TARGET_OWNED_CARD_COUNT, "duplicate-owned-id repaired snapshot reload keeps card count")
	_expect(_owned_ids_are_unique_positive(reloaded_cards), "duplicate-owned-id repaired snapshot reload keeps ids unique")
	_expect(not bool(reload_state.get("_loaded_save_needs_resave")), "duplicate-owned-id repaired snapshot reload does not request repeat repair")
	_dispose_state(reload_state)
	_dispose_state(snapshot_state)


func _check_large_inventory_mutations() -> void:
	var state := _new_state_with_cards(TARGET_OWNED_CARD_COUNT, true)
	var before_count := _owned_cards(state).size()
	var sale_ids := _first_sellable_ids(state, SELL_STRESS_COUNT)
	_expect(sale_ids.size() == SELL_STRESS_COUNT, "stress sale should find requested sellable card count")
	if not sale_ids.is_empty():
		state.mark_owned_card_as_new(int(sale_ids[0]))
	var sale_total := int(state.sell_owned_cards(sale_ids))
	_expect(sale_total > 0, "stress sale should grant gold")
	_expect(_owned_cards(state).size() == before_count - sale_ids.size(), "stress sale removes exact card count")
	if not sale_ids.is_empty():
		_expect(not bool(state.is_owned_card_marked_new(int(sale_ids[0]))), "stress sale clears new marker for sold card")
	_expect(_owned_ids_are_unique_positive(_owned_cards(state)), "stress sale keeps owned ids unique")

	var profile: Dictionary = state.get("player_profile")
	profile["gold"] = 999999999
	state.set("player_profile", profile)
	var enchant_target := _first_sellable_ids(state, 1)
	var material_ids := _first_sellable_ids_excluding(state, ENCHANT_MATERIAL_COUNT, enchant_target)
	_expect(enchant_target.size() == 1 and material_ids.size() == ENCHANT_MATERIAL_COUNT, "stress enchant should find target and materials")
	if enchant_target.size() == 1 and material_ids.size() == ENCHANT_MATERIAL_COUNT:
		var count_before_enchant := _owned_cards(state).size()
		var result: Dictionary = state.enchant_owned_cards(int(enchant_target[0]), material_ids)
		_expect(not result.is_empty(), "stress enchant should succeed")
		_expect(_owned_cards(state).size() == count_before_enchant - material_ids.size(), "stress enchant removes exact material count")
		_expect(not state.get_owned_card_by_id(int(enchant_target[0])).is_empty(), "stress enchant keeps target owned id")
		_expect(_owned_ids_are_unique_positive(_owned_cards(state)), "stress enchant keeps owned ids unique")

	var final_snapshot: Dictionary = state.call("_build_save_state_snapshot")
	var final_rows := _array_from(final_snapshot.get("owned_cards", []))
	_expect(_expanded_save_row_count(final_rows) == _owned_cards(state).size(), "post-mutation snapshot preserves expanded count")
	_expect(_save_rows_are_sparse(final_rows), "post-mutation snapshot remains sparse")
	_dispose_state(state)


func _new_state_with_cards(target_count: int, disable_persistence: bool) -> Node:
	var state := _new_blank_state(disable_persistence)
	state.call("_apply_save_metadata", {}, 0)
	var starter: Dictionary = state.call("_load_starter_state")
	state.call("_apply_state_data", starter)
	var cards := _expanded_owned_cards(state, target_count)
	state.set("owned_cards", _duplicate_card_array(cards))
	state.set("active_party", [
		_dict_from(cards[0]).duplicate(true),
		_dict_from(cards[1]).duplicate(true),
		_dict_from(cards[2]).duplicate(true),
		_dict_from(cards[3]).duplicate(true),
	])
	return state


func _inject_duplicate_owned_id(state: Node, duplicate_index: int) -> int:
	var cards := _duplicate_card_array(state.call("get_owned_cards_snapshot"))
	_expect(cards.size() > duplicate_index, "duplicate-owned-id stress fixture has requested index")
	if cards.size() <= duplicate_index:
		return -1
	var source_id := -1
	var sellable_ids := _first_sellable_ids(state, 1)
	if not sellable_ids.is_empty():
		source_id = int(sellable_ids[0])
	var source := {}
	for card_variant in cards:
		var card := _dict_from(card_variant)
		if int(card.get("id", -1)) == source_id:
			source = card
			break
	_expect(source_id > 0 and not source.is_empty(), "duplicate-owned-id stress fixture finds sellable source")
	if source_id <= 0 or source.is_empty():
		return -1
	var duplicate := _dict_from(cards[duplicate_index]).duplicate(true)
	var duplicated_id := int(source.get("id", -1))
	duplicate["id"] = duplicated_id
	cards[duplicate_index] = duplicate
	state.set("owned_cards", cards)
	return duplicated_id


func _new_blank_state(disable_persistence: bool = true) -> Node:
	var state := GameStateScript.new()
	if disable_persistence:
		state.set_meta(TEST_DISABLE_SAVE_META, true)
	return state


func _dispose_state(state: Node) -> void:
	if state == null:
		return
	var catalog: Variant = state.get("card_catalog")
	if catalog != null and catalog.has_method("clear_runtime_caches"):
		catalog.call("clear_runtime_caches")
	state.free()


func _expanded_owned_cards(state: Node, target_count: int) -> Array:
	var cards: Array = state.call("get_owned_cards_snapshot")
	_expect(not cards.is_empty(), "starter state provides seed owned cards")
	if cards.is_empty():
		return []
	var source_cards := _duplicate_card_array(cards)
	var next_id := 1
	for card_variant in cards:
		var card := _dict_from(card_variant)
		next_id = maxi(next_id, int(card.get("id", 0)) + 1)
	var source_index := 0
	while cards.size() < target_count:
		var source := _dict_from(source_cards[source_index % source_cards.size()])
		var clone := source.duplicate(true)
		clone["id"] = next_id
		clone["level"] = 1
		clone["card_exp"] = 0
		clone["upgrade"] = 0
		cards.append(clone)
		next_id += 1
		source_index += 1
	return cards


func _first_sellable_ids(state: Node, count: int) -> Array:
	return _first_sellable_ids_excluding(state, count, [])


func _first_sellable_ids_excluding(state: Node, count: int, excluded_ids: Array) -> Array:
	var excluded := {}
	for id_variant in excluded_ids:
		excluded[int(id_variant)] = true
	var result: Array = []
	for card_variant in _owned_cards(state):
		var card := _dict_from(card_variant)
		var owned_id := int(card.get("id", -1))
		if owned_id <= 0 or excluded.has(owned_id) or bool(state.is_owned_card_locked_for_destruction(owned_id)):
			continue
		result.append(owned_id)
		if result.size() >= count:
			break
	return result


func _owned_cards(state: Node) -> Array:
	var cards: Variant = state.get("owned_cards")
	return cards if cards is Array else []


func _save_rows_are_sparse(cards: Array) -> bool:
	if cards.is_empty():
		return false
	for card_variant in cards:
		var card := _dict_from(card_variant)
		var save_shape := str(card.get("save_shape", ""))
		if not [COMPACT_SAVE_SHAPE, STACK_SAVE_SHAPE].has(save_shape):
			return false
		for omitted_key in ["atk", "hp", "card_art_path", "art_path", "unit_path", "level_stats", "type_colors"]:
			if card.has(omitted_key):
				return false
		if save_shape == STACK_SAVE_SHAPE:
			var ids := _array_from(card.get("ids", []))
			if ids.is_empty() or int(card.get("count", ids.size())) != ids.size():
				return false
	return true


func _expanded_save_row_count(cards: Array) -> int:
	var count := 0
	for card_variant in cards:
		var card := _dict_from(card_variant)
		if str(card.get("save_shape", "")) == STACK_SAVE_SHAPE:
			var ids := _array_from(card.get("ids", []))
			count += ids.size() if not ids.is_empty() else int(card.get("count", 0))
		else:
			count += 1
	return count


func _stack_row_count(cards: Array) -> int:
	var count := 0
	for card_variant in cards:
		if str(_dict_from(card_variant).get("save_shape", "")) == STACK_SAVE_SHAPE:
			count += 1
	return count


func _owned_ids_are_unique_positive(cards: Array) -> bool:
	var seen := {}
	for card_variant in cards:
		var card := _dict_from(card_variant)
		var owned_id := int(card.get("id", -1))
		if owned_id <= 0 or seen.has(owned_id):
			return false
		seen[owned_id] = true
	return true


func _owned_id_occurrence_count(cards: Array, owned_id: int) -> int:
	var count := 0
	for card_variant in cards:
		var card := _dict_from(card_variant)
		if int(card.get("id", -1)) == owned_id:
			count += 1
	return count


func _equipment_uids_are_unique_positive(entries: Array) -> bool:
	var seen := {}
	for entry_variant in entries:
		var entry := _dict_from(entry_variant)
		var uid := int(entry.get("uid", -1))
		if uid <= 0 or seen.has(uid):
			return false
		seen[uid] = true
	return true


func _duplicate_card_array(cards: Array) -> Array:
	var result: Array = []
	for card_variant in cards:
		var card := _dict_from(card_variant)
		if not card.is_empty():
			result.append(card.duplicate(true))
	return result


func _array_from(value: Variant) -> Array:
	return value if value is Array else []


func _dict_from(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


func _capture_original_files() -> void:
	_had_save = FileAccess.file_exists(SAVE_PATH)
	_had_backup = FileAccess.file_exists(BACKUP_PATH)
	if _had_save:
		_save_bytes = FileAccess.get_file_as_bytes(SAVE_PATH)
	if _had_backup:
		_backup_bytes = FileAccess.get_file_as_bytes(BACKUP_PATH)


func _restore_original_files() -> void:
	if _had_save:
		_write_bytes(SAVE_PATH, _save_bytes)
	else:
		_remove_file(SAVE_PATH)
	if _had_backup:
		_write_bytes(BACKUP_PATH, _backup_bytes)
	else:
		_remove_file(BACKUP_PATH)


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _write_bytes(path: String, bytes: PackedByteArray) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_failures.append("Unable to restore %s" % path)
		return
	file.store_buffer(bytes)
	file.close()


func _remove_file(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	if not _failures.has(message):
		_failures.append(message)
