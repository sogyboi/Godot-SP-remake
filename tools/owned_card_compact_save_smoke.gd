extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")

const SAVE_PATH := "user://player_state.json"
const BACKUP_PATH := "user://player_state.backup.json"
const TEST_DISABLE_SAVE_META := "codex_disable_persistence"
const TARGET_OWNED_CARD_COUNT := 264
const COMPACT_SAVE_SHAPE := "owned_card_compact_v1"
const STACK_SAVE_SHAPE := "owned_card_stack_v1"

var _failures: Array[String] = []
var _full_owned_bytes := 0
var _compact_owned_bytes := 0
var _had_save := false
var _had_backup := false
var _save_bytes := PackedByteArray()
var _backup_bytes := PackedByteArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_capture_original_files()
	var state := _new_state_with_starter()
	var full_cards := _expanded_owned_cards(state, TARGET_OWNED_CARD_COUNT)
	state.set("owned_cards", _duplicate_card_array(full_cards))

	var compact_save: Dictionary = state.call("_build_save_state_snapshot")
	var compact_cards := _array_from(compact_save.get("owned_cards", []))
	_full_owned_bytes = JSON.stringify({"owned_cards": full_cards}, "\t").to_utf8_buffer().size()
	_compact_owned_bytes = JSON.stringify({"owned_cards": compact_cards}, "\t").to_utf8_buffer().size()

	_expect(_expanded_save_row_count(compact_cards) == full_cards.size(), "compact save preserves owned card count")
	_expect(compact_cards.size() < full_cards.size(), "compact save stacks untouched duplicate rows")
	_expect(str(compact_save.get("owned_card_save_format", "")) == str(state.OWNED_CARD_SAVE_FORMAT), "save snapshot exposes compact owned-card format")
	_expect(_compact_owned_bytes < int(float(_full_owned_bytes) * 0.45), "compact owned-card JSON should be less than 45 percent of full owned-card JSON")
	_expect(_save_rows_are_sparse(compact_cards), "compact rows omit catalog/static/render fields")

	_check_legacy_full_owned_cards_reload(compact_save, full_cards)
	_check_compact_owned_cards_reload(compact_save, full_cards)
	_check_bloated_compact_owned_cards_reload(compact_save)
	_check_owned_card_id_repair(compact_save)
	_check_automatic_load_repair_backup(compact_save, full_cards)
	_check_debug_compact_and_repair_save_method(compact_save, full_cards)
	_dispose_state(state)
	_restore_original_files()

	if _failures.is_empty():
		var reduction := 100.0 - (float(_compact_owned_bytes) / float(maxi(_full_owned_bytes, 1)) * 100.0)
		print("OWNED_CARD_COMPACT_SAVE_SMOKE_OK cards=%d full_owned_bytes=%d compact_owned_bytes=%d reduction_pct=%.1f" % [
			full_cards.size(),
			_full_owned_bytes,
			_compact_owned_bytes,
			reduction,
		])
		quit(0)
		return

	for failure in _failures:
		push_error(failure)
	print("OWNED_CARD_COMPACT_SAVE_SMOKE_FAIL")
	quit(1)


func _check_legacy_full_owned_cards_reload(base_save: Dictionary, full_cards: Array) -> void:
	var legacy_save := base_save.duplicate(true)
	legacy_save["owned_cards"] = _duplicate_card_array(full_cards)
	legacy_save["active_party"] = _party_ids_from_cards(full_cards)

	var state := _new_blank_state()
	state.call("_apply_state_data", legacy_save)
	var reloaded_cards: Array = state.call("get_owned_cards_snapshot")
	_expect(reloaded_cards.size() == full_cards.size(), "legacy full owned-card save reloads every card")
	_expect(bool(state.get("_loaded_save_needs_resave")), "legacy full owned-card load requests compact repair resave")
	var first_card := _dict_from(reloaded_cards[0] if not reloaded_cards.is_empty() else {})
	_expect(int(first_card.get("atk", 0)) > 0 and int(first_card.get("hp", 0)) > 0, "legacy full owned-card reload keeps combat stats")
	_expect(str(first_card.get("card_art_path", "")).strip_edges() != "", "legacy full owned-card reload resolves card art")

	var resaved: Dictionary = state.call("_build_save_state_snapshot")
	var resaved_cards := _array_from(resaved.get("owned_cards", []))
	_expect(_expanded_save_row_count(resaved_cards) == full_cards.size(), "saving legacy full rows preserves expanded owned-card count")
	_expect(_save_rows_are_sparse(resaved_cards), "saving legacy full owned-card rows rewrites compact rows")
	_dispose_state(state)


func _check_compact_owned_cards_reload(compact_save: Dictionary, full_cards: Array) -> void:
	var state := _new_blank_state()
	state.call("_apply_state_data", compact_save)
	var reloaded_cards: Array = state.call("get_owned_cards_snapshot")
	_expect(reloaded_cards.size() == full_cards.size(), "compact owned-card save reloads every card")
	_expect(not bool(state.get("_loaded_save_needs_resave")), "clean compact owned-card load does not request repair resave")

	var sample_full := _dict_from(full_cards[mini(137, full_cards.size() - 1)] if not full_cards.is_empty() else {})
	var sample_reloaded := _card_by_owned_id(reloaded_cards, int(sample_full.get("id", -1)))
	_expect(not sample_reloaded.is_empty(), "compact reload keeps sampled owned id")
	_expect(int(sample_reloaded.get("catalog_id", -1)) == int(sample_full.get("catalog_id", -1)), "compact reload keeps sampled catalog id")
	_expect(int(sample_reloaded.get("level", -1)) == int(sample_full.get("level", -1)), "compact reload keeps sampled card level")
	_expect(int(sample_reloaded.get("card_exp", -1)) == int(sample_full.get("card_exp", -1)), "compact reload keeps sampled card exp")
	_expect(int(sample_reloaded.get("atk", 0)) > 0 and int(sample_reloaded.get("hp", 0)) > 0, "compact reload rehydrates combat stats from catalog")
	_expect(str(sample_reloaded.get("unit_path", "")).strip_edges() != "", "compact reload rehydrates unit art")

	var compact_cards := _array_from(compact_save.get("owned_cards", []))
	var compact_row := _first_compact_row(compact_cards)
	if not compact_row.is_empty():
		var reloaded_first := _card_by_owned_id(reloaded_cards, int(compact_row.get("id", -1)))
		var needs_resave := bool(state.call("_card_entry_needs_resave", compact_row, reloaded_first))
		_expect(not needs_resave, "compact owned-card row does not request a repeat resave")
	_dispose_state(state)


func _check_bloated_compact_owned_cards_reload(compact_save: Dictionary) -> void:
	var bloated_save := compact_save.duplicate(true)
	var bloated_cards := _duplicate_card_array(_array_from(compact_save.get("owned_cards", [])))
	if bloated_cards.is_empty():
		_failures.append("compact save has no owned-card rows to bloat")
		return
	var row := _dict_from(bloated_cards[0]).duplicate(true)
	row["atk"] = 999
	row["hp"] = 999
	row["unit_path"] = "res://legacy/static/unit.png"
	row["card_art_path"] = "res://legacy/static/card.png"
	row["level_stats"] = {"1": {"atk": 999, "hp": 999}}
	bloated_cards[0] = row
	bloated_save["owned_cards"] = bloated_cards

	var state := _new_blank_state()
	state.call("_apply_state_data", bloated_save)
	_expect(bool(state.get("_loaded_save_needs_resave")), "bloated compact owned-card rows request repair resave")
	var resaved: Dictionary = state.call("_build_save_state_snapshot")
	var resaved_cards := _array_from(resaved.get("owned_cards", []))
	_expect(_save_rows_are_sparse(resaved_cards), "repairing bloated compact rows rewrites sparse compact rows")
	_dispose_state(state)


func _check_owned_card_id_repair(compact_save: Dictionary) -> void:
	var broken_save := compact_save.duplicate(true)
	var broken_cards := _unstacked_compact_rows_from_save(compact_save)
	if broken_cards.size() < 8:
		_failures.append("compact save needs at least 8 owned cards for ID repair smoke")
		return
	broken_cards[4]["id"] = -44
	broken_cards[5]["id"] = int(broken_cards[6].get("id", -1))
	broken_save["owned_cards"] = broken_cards
	broken_save["active_party"] = []

	var state := _new_blank_state()
	state.call("_apply_state_data", broken_save)
	var repaired_cards: Array = state.call("get_owned_cards_snapshot")
	_expect(repaired_cards.size() == broken_cards.size(), "owned-card ID repair preserves valid card rows")
	_expect(_owned_ids_are_unique_positive(repaired_cards), "owned-card ID repair produces unique positive owned IDs")
	_expect(bool(state.get("_loaded_save_needs_resave")), "owned-card ID repair requests save rewrite")
	var resaved: Dictionary = state.call("_build_save_state_snapshot")
	_expect(_save_rows_are_sparse(_array_from(resaved.get("owned_cards", []))), "owned-card ID repair rewrites compact rows")
	_dispose_state(state)


func _check_automatic_load_repair_backup(base_save: Dictionary, full_cards: Array) -> void:
	var legacy_save := base_save.duplicate(true)
	legacy_save["owned_cards"] = _duplicate_card_array(full_cards)
	legacy_save["active_party"] = _party_ids_from_cards(full_cards)
	var legacy_text := JSON.stringify(legacy_save, "\t")
	_write_text(SAVE_PATH, legacy_text)
	_remove_file(BACKUP_PATH)

	var state := _new_blank_state(false)
	state.call("load_persistent_state")
	var live_save := _read_json(SAVE_PATH)
	var live_cards := _array_from(live_save.get("owned_cards", []))
	_expect(_expanded_save_row_count(live_cards) == full_cards.size(), "loading a legacy full save keeps expanded owned-card count")
	_expect(_save_rows_are_sparse(live_cards), "loading a legacy full save automatically rewrites compact owned-card rows")
	_expect(str(live_save.get("owned_card_save_format", "")) == str(state.OWNED_CARD_SAVE_FORMAT), "automatic repair keeps compact owned-card save format")
	_expect(FileAccess.file_exists(BACKUP_PATH), "automatic legacy repair writes a backup before rewrite")
	var backup_save := _read_json(BACKUP_PATH)
	var backup_cards := _array_from(backup_save.get("owned_cards", []))
	_expect(backup_cards.size() == full_cards.size() and not _save_rows_are_sparse(backup_cards), "automatic legacy repair backup preserves pre-repair full owned-card rows")
	_dispose_state(state)


func _check_debug_compact_and_repair_save_method(base_save: Dictionary, full_cards: Array) -> void:
	var legacy_save := base_save.duplicate(true)
	legacy_save["owned_cards"] = _duplicate_card_array(full_cards)
	legacy_save["active_party"] = _party_ids_from_cards(full_cards)
	var legacy_text := JSON.stringify(legacy_save, "\t")
	_write_text(SAVE_PATH, legacy_text)
	_remove_file(BACKUP_PATH)

	var state := _new_blank_state(false)
	state.call("_apply_save_metadata", legacy_save, int(legacy_save.get("version", 0)))
	state.call("_apply_state_data", legacy_save)
	var profile: Dictionary = state.get("player_profile")
	profile["debug_tools_enabled"] = true
	state.set("player_profile", profile)
	var current_cards: Array = state.call("get_owned_cards_snapshot")
	if current_cards.size() >= 8:
		current_cards[5]["id"] = -5
		current_cards[6]["id"] = int(current_cards[7].get("id", -1))
		state.set("owned_cards", current_cards)
	else:
		_failures.append("debug compact repair smoke needs at least 8 owned cards")
	var result: Dictionary = state.call("debug_run_state_tool", "compact_repair_save")
	_expect(bool(result.get("ok", false)), "debug compact/repair save method returns ok")
	_expect(bool(result.get("backup_written", false)), "debug compact/repair save method writes backup")
	_expect(int(result.get("owned_id_repairs", 0)) >= 2, "debug compact/repair save method repairs invalid and duplicate owned IDs")
	_expect(int(result.get("after_bytes", 0)) < int(result.get("before_bytes", 0)), "debug compact/repair save method shrinks legacy save bytes")
	var live_save := _read_json(SAVE_PATH)
	var live_cards := _array_from(live_save.get("owned_cards", []))
	_expect(_save_rows_are_sparse(live_cards), "debug compact/repair save method writes sparse compact rows")
	_expect(_owned_ids_are_unique_positive(live_cards), "debug compact/repair save method writes unique positive owned IDs")
	var backup_save := _read_json(BACKUP_PATH)
	var backup_cards := _array_from(backup_save.get("owned_cards", []))
	_expect(backup_cards.size() == full_cards.size() and not _save_rows_are_sparse(backup_cards), "debug compact/repair save method preserves pre-repair full owned-card backup")
	_dispose_state(state)


func _new_state_with_starter() -> Node:
	var state := _new_blank_state()
	state.call("_apply_save_metadata", {}, 0)
	var starter: Dictionary = state.call("_load_starter_state")
	state.call("_apply_state_data", starter)
	return state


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


func _first_compact_row(cards: Array) -> Dictionary:
	for card_variant in cards:
		var card := _dict_from(card_variant)
		if str(card.get("save_shape", "")) == COMPACT_SAVE_SHAPE:
			return card
	return {}


func _owned_ids_are_unique_positive(cards: Array) -> bool:
	var seen := {}
	for card_variant in cards:
		var card := _dict_from(card_variant)
		if str(card.get("save_shape", "")) == STACK_SAVE_SHAPE:
			for id_variant in _array_from(card.get("ids", [])):
				var stacked_id := int(id_variant)
				if stacked_id <= 0 or seen.has(stacked_id):
					return false
				seen[stacked_id] = true
			continue
		var owned_id := int(card.get("id", -1))
		if owned_id <= 0 or seen.has(owned_id):
			return false
		seen[owned_id] = true
	return true


func _unstacked_compact_rows_from_save(save_state: Dictionary) -> Array:
	var rows: Array = []
	for row_variant in _array_from(save_state.get("owned_cards", [])):
		var row := _dict_from(row_variant)
		if row.is_empty():
			continue
		if str(row.get("save_shape", "")) != STACK_SAVE_SHAPE:
			rows.append(row.duplicate(true))
			continue
		for id_variant in _array_from(row.get("ids", [])):
			rows.append({
				"save_shape": COMPACT_SAVE_SHAPE,
				"id": int(id_variant),
				"catalog_id": int(row.get("catalog_id", -1)),
				"asset_id": int(row.get("asset_id", row.get("catalog_id", -1))),
				"level": 1,
				"card_exp": 0,
				"upgrade": 0,
				"max_upgrade": int(row.get("max_upgrade", 4)),
			})
	return rows


func _party_ids_from_cards(cards: Array) -> Array:
	var ids: Array = []
	for index in range(4):
		var card := _dict_from(cards[index] if index < cards.size() else {})
		ids.append(int(card.get("id", -1)))
	return ids


func _card_by_owned_id(cards: Array, owned_id: int) -> Dictionary:
	for card_variant in cards:
		var card := _dict_from(card_variant)
		if int(card.get("id", -1)) == owned_id:
			return card
	return {}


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


func _write_text(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_failures.append("Unable to open %s for writing" % path)
		return
	file.store_string(text)
	file.close()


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
