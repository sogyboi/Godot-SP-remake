extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")
const TEST_DISABLE_SAVE_META := "codex_disable_persistence"
const SAVE_PATH := "user://player_state.json"
const BACKUP_PATH := "user://player_state.backup.json"

var _failures: Array[String] = []
var _had_save := false
var _had_backup := false
var _save_bytes := PackedByteArray()
var _backup_bytes := PackedByteArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_capture_original_files()
	var fixture := _new_state_with_starter()
	var starter_save: Dictionary = fixture.call("_build_save_state_snapshot")
	_dispose_state(fixture)

	_test_double_invalid_disk_save_rewrites_to_starter()
	_test_bad_section_types(starter_save)
	_test_missing_compact_catalog_row_survives(starter_save)
	_test_equipment_repair_dirty_flags(starter_save)
	_test_summon_and_currency_bounds(starter_save)
	_test_online_social_catalog_bounds()
	_restore_original_files()

	if _failures.is_empty():
		print("DATA_INTEGRITY_TORTURE_SMOKE_OK")
		quit(0)
		return

	for failure in _failures:
		push_error(failure)
	print("DATA_INTEGRITY_TORTURE_SMOKE_FAIL")
	quit(1)


func _test_double_invalid_disk_save_rewrites_to_starter() -> void:
	_write_text(SAVE_PATH, "{ broken live save")
	_write_text(BACKUP_PATH, "{ broken backup save")
	var state := _new_blank_state(false)
	state.call("load_persistent_state")
	var live_save := _read_json(SAVE_PATH)
	_expect(not live_save.is_empty(), "double-invalid disk save is replaced with a valid starter save")
	_expect(_safe_int(live_save.get("version", 0), 0) == _safe_int(state.SAVE_VERSION, 0), "double-invalid disk rewrite uses current save version")
	_expect(not _array_from(live_save.get("owned_cards", [])).is_empty(), "double-invalid disk rewrite preserves starter owned cards")
	_dispose_state(state)


func _test_bad_section_types(starter_save: Dictionary) -> void:
	var save := starter_save.duplicate(true)
	save["player_profile"] = "not a profile"
	save["quest_progress"] = ["not", "quest", "progress"]
	var state := _new_blank_state()
	var changed := bool(state.call("_apply_state_data", save))
	_expect(changed, "bad profile/quest section types request a repair rewrite")
	var profile: Dictionary = state.call("get_player_profile_snapshot")
	_expect(not profile.is_empty(), "bad profile type falls back to a usable default profile")
	_dispose_state(state)


func _test_missing_compact_catalog_row_survives(starter_save: Dictionary) -> void:
	var save := starter_save.duplicate(true)
	var cards := _array_from(save.get("owned_cards", [])).duplicate(true)
	var missing_owned_id := 900001
	cards.append({
		"save_shape": "owned_card_compact_v1",
		"id": missing_owned_id,
		"catalog_id": 99999991,
		"asset_id": 99999991,
		"level": 3,
		"card_exp": 25,
		"upgrade": 1,
		"max_upgrade": 4,
	})
	save["owned_cards"] = cards
	save["active_party"] = [missing_owned_id, -1, -1, -1]

	var state := _new_blank_state()
	var changed := bool(state.call("_apply_state_data", save))
	_expect(changed, "missing compact catalog row requests a repair rewrite")
	var missing_card := _card_by_owned_id(state.call("get_owned_cards_snapshot"), missing_owned_id)
	_expect(not missing_card.is_empty(), "missing compact catalog row is retained as a placeholder")
	_expect(_safe_bool(missing_card.get("catalog_missing", false)), "retained missing catalog row is marked catalog_missing")
	_expect(_safe_int(missing_card.get("catalog_id", 0), 0) == 99999991, "retained missing catalog row keeps original catalog id")
	var payload: Dictionary = state.call("get_active_party_battle_payload")
	_expect(_safe_int(payload.get("max_health", 0), 0) > 0, "placeholder card does not break battle payload generation")
	var resaved: Dictionary = state.call("_build_save_state_snapshot")
	var resaved_missing := _card_by_owned_id(_array_from(resaved.get("owned_cards", [])), missing_owned_id)
	_expect(not resaved_missing.is_empty(), "resave keeps the missing-catalog placeholder row")
	_expect(str(resaved_missing.get("save_shape", "")) != "owned_card_compact_v1", "missing-catalog placeholder is not compacted back into a lossy row")
	_dispose_state(state)


func _test_equipment_repair_dirty_flags(starter_save: Dictionary) -> void:
	var invalid_equipment_save := starter_save.duplicate(true)
	invalid_equipment_save["owned_equipment"] = "not equipment"
	var state := _new_blank_state()
	var changed := bool(state.call("_apply_state_data", invalid_equipment_save))
	_expect(changed, "wrong-type owned_equipment requests repair rewrite")
	_dispose_state(state)

	var pruned_map_save := starter_save.duplicate(true)
	pruned_map_save["equipped_items"] = {
		"999999": [123456, -1],
	}
	state = _new_blank_state()
	changed = bool(state.call("_apply_state_data", pruned_map_save))
	_expect(changed, "pruned equipped_items map requests repair rewrite")
	_expect(_as_dictionary(state.get("equipped_items_by_card_id")).is_empty(), "invalid equipped_items map is pruned")
	_dispose_state(state)


func _test_summon_and_currency_bounds(starter_save: Dictionary) -> void:
	var save := starter_save.duplicate(true)
	var profile := _as_dictionary(save.get("player_profile", {})).duplicate(true)
	profile["gold"] = -500
	profile["gems"] = 999999999999
	profile["summon_banner_state"] = {
		"stress": {
			"paid_pity": 999999999999,
			"featured_pity": 999999999999,
			"purchase_count": 999999999999,
			"recent_catalog_ids": [1, 2, 3],
		},
	}
	save["player_profile"] = profile

	var state := _new_blank_state()
	state.call("_apply_state_data", save)
	var loaded_profile: Dictionary = state.call("get_player_profile_snapshot")
	_expect(_safe_int(loaded_profile.get("gold", -1), -1) == 0, "negative gold loads as zero")
	_expect(_safe_int(loaded_profile.get("gems", 0), 0) == _safe_int(state.MAX_PROFILE_COUNTER_VALUE, 0), "huge gems are capped")
	var banner_state := _as_dictionary(_as_dictionary(loaded_profile.get("summon_banner_state", {})).get("stress", {}))
	_expect(_safe_int(banner_state.get("paid_pity", 0), 0) == _safe_int(state.MAX_SUMMON_COUNTER_VALUE, 0), "huge paid pity is capped")
	_expect(_safe_int(banner_state.get("featured_pity", 0), 0) == _safe_int(state.MAX_SUMMON_COUNTER_VALUE, 0), "huge featured pity is capped")
	_expect(_safe_int(banner_state.get("purchase_count", 0), 0) == _safe_int(state.MAX_SUMMON_COUNTER_VALUE, 0), "huge purchase count is capped")
	_dispose_state(state)


func _test_online_social_catalog_bounds() -> void:
	var state := _new_blank_state()
	var rows: Array = []
	for index in range(_safe_int(state.ONLINE_SOCIAL_FRIEND_ROW_LIMIT, 0) + 25):
		rows.append({
			"frCode": "SS-%04d" % index,
			"nick": "Stress %d" % index,
			"leaderCard": 99999999,
			"profile_avatar_catalog_id": 99999999,
			"slot": [99999999, 99999998],
			"profile_card": {
				"leaderCard": 99999999,
				"profile_avatar_catalog_id": 99999999,
				"slot": [99999999],
			},
		})
	var sanitized: Array = state.call("_sanitize_online_social_friend_rows", rows)
	_expect(sanitized.size() == _safe_int(state.ONLINE_SOCIAL_FRIEND_ROW_LIMIT, 0), "online social friends are capped at the hard row limit")
	var first := _as_dictionary(sanitized[0] if not sanitized.is_empty() else {})
	_expect(_safe_int(first.get("leaderCard", -1), -1) == 0, "invalid online leader card is cleared")
	_expect(_safe_int(first.get("profile_avatar_catalog_id", -1), -1) == 0, "invalid online avatar catalog id is cleared")
	_expect(_array_from(first.get("slot", [])).is_empty(), "invalid online slot card refs are cleared")
	var profile_card := _as_dictionary(first.get("profile_card", {}))
	_expect(_safe_int(profile_card.get("leaderCard", -1), -1) == 0, "invalid online profile-card leader is cleared")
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
	state.free()


func _card_by_owned_id(cards: Array, owned_id: int) -> Dictionary:
	for card_variant in cards:
		var card := _as_dictionary(card_variant)
		if _safe_int(card.get("id", -1), -1) == owned_id:
			return card
	return {}


func _array_from(value: Variant) -> Array:
	return value if value is Array else []


func _as_dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


func _safe_bool(value: Variant) -> bool:
	if value is bool:
		return value
	if value is int or value is float:
		return value != 0
	if value is String or value is StringName:
		var lowered := str(value).strip_edges().to_lower()
		return not (lowered == "" or lowered == "0" or lowered == "false" or lowered == "no")
	return value != null


func _safe_int(value: Variant, fallback: int = 0) -> int:
	match typeof(value):
		TYPE_INT:
			return value
		TYPE_FLOAT:
			return floori(value) if value >= 0.0 else ceili(value)
		TYPE_BOOL:
			return 1 if value else 0
		TYPE_STRING, TYPE_STRING_NAME:
			var text := str(value).strip_edges()
			return text.to_int() if text != "" else fallback
	return fallback


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _write_text(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_failures.append("Unable to write %s" % path)
		return
	file.store_string(text)
	file.close()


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
