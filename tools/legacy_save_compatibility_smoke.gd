extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")

const SAVE_PATH := "user://player_state.json"
const BACKUP_PATH := "user://player_state.backup.json"
const TEST_DISABLE_SAVE_META := "codex_disable_persistence"
const COMPACT_SAVE_SHAPE := "owned_card_compact_v1"
const STACK_SAVE_SHAPE := "owned_card_stack_v1"

var _failures: Array[String] = []
var _had_save := false
var _had_backup := false
var _save_bytes := PackedByteArray()
var _backup_bytes := PackedByteArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_capture_original_files()
	_remove_file(SAVE_PATH)
	_remove_file(BACKUP_PATH)

	var fixture_state := _new_state_with_starter()
	var full_cards := _expanded_owned_cards(fixture_state, 18)
	var legacy_save := _legacy_v0_save(full_cards)
	_dispose_state(fixture_state)

	_check_in_memory_legacy_migration(legacy_save, full_cards)
	_check_disk_legacy_load_rewrite(legacy_save, full_cards)

	_restore_original_files()

	if _failures.is_empty():
		print("LEGACY_SAVE_COMPATIBILITY_SMOKE_OK cards=%d" % full_cards.size())
		quit(0)
		return

	for failure in _failures:
		push_error(failure)
	print("LEGACY_SAVE_COMPATIBILITY_SMOKE_FAIL")
	quit(1)


func _legacy_v0_save(full_cards: Array) -> Dictionary:
	return {
		"version": 0,
		"player_profile": {
			"username": "LegacyTester",
			"level": 9,
			"exp": 25,
			"exp_to_next": 120,
			"gold": 123456,
			"gems": 77,
			"spirit_stone": 150,
			"push_all": false,
			"profile_setup_complete": true,
		},
		"owned_cards": _duplicate_card_array(full_cards),
		"starting_party": _party_ids_from_cards(full_cards),
		"newly_acquired_card_ids": [
			int((_dict_from(full_cards[4])).get("id", -1)),
			999999,
			int((_dict_from(full_cards[5])).get("id", -1)),
		],
		"owned_items": [
			{
				"uid": 501,
				"catalog_id": 1,
				"slot": "weapon",
				"level": 1,
			},
		],
		"equipment_by_card_id": {},
		"quest_progress": {
			"cleared_stage_ids": ["normal_forest_1"],
		},
	}


func _check_in_memory_legacy_migration(legacy_save: Dictionary, full_cards: Array) -> void:
	var state := _new_blank_state()
	var migrated: Dictionary = state.call("migrate_save_data", legacy_save)
	_expect(int(migrated.get("version", 0)) == int(state.SAVE_VERSION), "legacy v0 save migrates to current version")
	_expect(int(migrated.get("last_migrated_from_version", -1)) == 0, "legacy v0 migration records source version")
	_expect(str(migrated.get("save_guid", "")).strip_edges() != "", "legacy migration adds save_guid")
	_expect(int(migrated.get("created_at_unix", 0)) > 0, "legacy migration adds created_at_unix")
	var migrated_profile := _dict_from(migrated.get("player_profile", {}))
	_expect(str(migrated_profile.get("username", "")) == "LegacyTester", "legacy migration preserves username")
	_expect(int(migrated_profile.get("gold", 0)) >= 123456, "legacy migration does not lose gold")
	_expect(int(migrated_profile.get("gems", 0)) == 77, "legacy migration preserves gems")
	_expect(int(migrated_profile.get("spirit_stone", -1)) == 0, "legacy spirit_stone counter is retired during migration")
	_expect(bool(migrated_profile.get("spirit_stone_counter_migrated", false)), "legacy spirit_stone migration flag is set")
	_expect(migrated_profile.has("stamina_state"), "legacy migration adds stamina_state")
	_expect(migrated_profile.has("online_social_share_guild_name"), "legacy migration adds online sharing preference")

	state.call("_apply_save_metadata", migrated, 0)
	state.call("_apply_state_data", migrated)
	var reloaded_cards: Array = state.call("get_owned_cards_snapshot")
	_expect(reloaded_cards.size() == full_cards.size(), "legacy full owned-card rows keep owned-card count in memory")
	_expect(_owned_ids_are_unique_positive(reloaded_cards), "legacy in-memory load keeps owned ids unique and positive")
	_expect(bool(state.get("_loaded_save_needs_resave")), "legacy in-memory load requests compact rewrite")
	_expect(_party_ids_match(state.call("get_active_party_card_ids"), _party_ids_from_cards(full_cards)), "legacy starting_party becomes active party")
	var new_ids: Array = state.get("newly_acquired_card_ids") if state.get("newly_acquired_card_ids") is Array else []
	for raw_id in _array_from(migrated.get("newly_acquired_card_ids", [])):
		var owned_id := int(raw_id)
		if owned_id > 0 and owned_id != 999999:
			_expect(new_ids.has(owned_id), "valid legacy new marker survives load")
	_expect(not new_ids.has(999999), "invalid legacy new marker is dropped")

	var compact_save: Dictionary = state.call("_build_save_state_snapshot")
	var compact_cards := _array_from(compact_save.get("owned_cards", []))
	_expect(compact_cards.size() == full_cards.size(), "compact snapshot preserves migrated card count")
	_expect(_save_rows_are_sparse(compact_cards), "compact snapshot rewrites legacy full rows")
	_dispose_state(state)


func _check_disk_legacy_load_rewrite(legacy_save: Dictionary, full_cards: Array) -> void:
	_write_text(SAVE_PATH, JSON.stringify(legacy_save, "\t"))
	_remove_file(BACKUP_PATH)

	var state := _new_blank_state(false)
	state.call("load_persistent_state")
	var reloaded_cards: Array = state.call("get_owned_cards_snapshot")
	_expect(reloaded_cards.size() == full_cards.size(), "legacy disk load preserves owned-card count")
	_expect(_party_ids_match(state.call("get_active_party_card_ids"), _party_ids_from_cards(full_cards)), "legacy disk load preserves active party ids")
	var profile: Dictionary = state.call("get_player_profile_snapshot")
	_expect(str(profile.get("username", "")) == "LegacyTester", "legacy disk load preserves profile name")
	_expect(int(profile.get("gold", 0)) >= 123456, "legacy disk load does not lose gold")
	_expect(int(profile.get("gems", 0)) == 77, "legacy disk load preserves gems")
	_expect(int(profile.get("spirit_stone", -1)) == 0, "legacy disk load retires spirit_stone counter")

	var live_save := _read_json(SAVE_PATH)
	_expect(int(live_save.get("version", 0)) == int(state.SAVE_VERSION), "legacy disk load rewrites save to current version")
	_expect(int(live_save.get("last_migrated_from_version", -1)) == 0, "legacy disk rewrite records source version")
	_expect(str(live_save.get("owned_card_save_format", "")) == str(state.OWNED_CARD_SAVE_FORMAT), "legacy disk rewrite uses compact owned-card save format")
	var live_cards := _array_from(live_save.get("owned_cards", []))
	_expect(live_cards.size() == full_cards.size(), "legacy disk rewrite keeps owned-card count")
	_expect(_save_rows_are_sparse(live_cards), "legacy disk rewrite saves sparse compact rows")
	_expect(FileAccess.file_exists(BACKUP_PATH), "legacy disk rewrite creates a backup first")
	var backup_save := _read_json(BACKUP_PATH)
	_expect(int(backup_save.get("version", -1)) == 0, "legacy backup preserves original version")
	var backup_cards := _array_from(backup_save.get("owned_cards", []))
	_expect(backup_cards.size() == full_cards.size(), "legacy backup preserves original owned-card rows")
	_expect(not _save_rows_are_sparse(backup_cards), "legacy backup keeps full pre-repair card rows")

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
		clone["level"] = 1 + (source_index % 3)
		clone["card_exp"] = source_index * 7
		clone["upgrade"] = source_index % 2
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


func _owned_ids_are_unique_positive(cards: Array) -> bool:
	var seen := {}
	for card_variant in cards:
		var card := _dict_from(card_variant)
		var owned_id := int(card.get("id", -1))
		if owned_id <= 0 or seen.has(owned_id):
			return false
		seen[owned_id] = true
	return true


func _party_ids_from_cards(cards: Array) -> Array:
	var ids: Array = []
	for index in range(4):
		var card := _dict_from(cards[index] if index < cards.size() else {})
		ids.append(int(card.get("id", -1)))
	return ids


func _party_ids_match(actual_variant: Variant, expected: Array) -> bool:
	var actual := _array_from(actual_variant)
	if actual.size() < expected.size():
		return false
	for index in range(expected.size()):
		if int(actual[index]) != int(expected[index]):
			return false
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
