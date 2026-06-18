extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")
const QuestCampaignCatalogScript := preload("res://scripts/quest_campaign_catalog.gd")
const EconomyBalanceScript := preload("res://scripts/economy_balance.gd")

const SAVE_PATH := "user://player_state.json"
const BACKUP_PATH := "user://player_state.backup.json"

const MILESTONES := [
	{"land": "land1", "location": 3, "dungeon": 5, "stone": 1},
	{"land": "land1", "location": 6, "dungeon": 5, "stone": 2},
	{"land": "land1", "location": 9, "dungeon": 5, "stone": 3},
	{"land": "land1", "location": 13, "dungeon": 5, "stone": 4},
	{"land": "land2", "location": 3, "dungeon": 5, "stone": 5},
	{"land": "land2", "location": 6, "dungeon": 5, "stone": 6},
	{"land": "land2", "location": 9, "dungeon": 5, "stone": 7},
	{"land": "land2", "location": 13, "dungeon": 5, "stone": 8},
	{"land": "land3", "location": 2, "dungeon": 5, "stone": 9},
	{"land": "land3", "location": 3, "dungeon": 5, "stone": 10},
	{"land": "land3", "location": 4, "dungeon": 5, "stone": 11},
	{"land": "land3", "location": 5, "dungeon": 5, "stone": 12},
]

var _failures: Array[String] = []
var _had_save := false
var _had_backup := false
var _save_bytes := PackedByteArray()
var _backup_bytes := PackedByteArray()


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_capture_original_files()
	var state := await _create_clean_state()
	_check_fresh_profile(state)
	_check_milestone_catalog()
	_check_first_clear_and_repeat_grant(state)
	_check_migration(state)
	_check_economy_cleanup()
	await _dispose_game_state(state)
	_restore_original_files()

	if _failures.is_empty():
		print("SPIRIT_STONE_MILESTONE_SMOKE_OK")
		quit(0)
		return

	for failure in _failures:
		push_error(failure)
	quit(1)


func _check_fresh_profile(state: Node) -> void:
	var profile: Dictionary = state.get_player_profile_snapshot()
	_expect(_all_zero(_array_from(profile.get("legend_inventory", [])), 12), "Fresh legend_inventory should start empty.")
	_expect(_all_zero(_array_from(profile.get("legend_slots", [])), 4), "Fresh legend_slots should start empty.")
	_expect(_safe_int(profile.get("spirit_stone", -1), -1) == 0, "Fresh legacy spirit_stone counter should be zero.")


func _check_milestone_catalog() -> void:
	var seen: Dictionary = {}
	for milestone_variant: Variant in MILESTONES:
		var milestone := _dict_from(milestone_variant)
		var config: Dictionary = QuestCampaignCatalogScript.build_battle_config(
			str(milestone.get("land", "")),
			_safe_int(milestone.get("location", 0), 0),
			_safe_int(milestone.get("dungeon", 0), 0),
			QuestCampaignCatalogScript.boss_stage_number(),
			true
		)
		var row := _legend_stone_row(_array_from(_dict_from(config.get("rewards", {})).get("clear_bonus_rows", [])))
		var expected_stone := _safe_int(milestone.get("stone", 0), 0)
		_expect(not row.is_empty(), "Milestone %s should expose a legend_stone clear-bonus row." % JSON.stringify(milestone))
		_expect(_safe_int(row.get("stone_id", 0), 0) == expected_stone, "Milestone %s should grant stone %d." % [JSON.stringify(milestone), expected_stone])
		seen[expected_stone] = true
		var non_boss_config: Dictionary = QuestCampaignCatalogScript.build_battle_config(
			str(milestone.get("land", "")),
			_safe_int(milestone.get("location", 0), 0),
			_safe_int(milestone.get("dungeon", 0), 0),
			QuestCampaignCatalogScript.boss_stage_number() - 1,
			true
		)
		_expect(_legend_stone_row(_array_from(_dict_from(non_boss_config.get("rewards", {})).get("clear_bonus_rows", []))).is_empty(), "Non-boss stage for %s should not expose a legend_stone row." % JSON.stringify(milestone))
	for stone_id in range(1, 13):
		_expect(seen.has(stone_id), "Stone %d should appear exactly once in milestone config." % stone_id)
	var nearby_config: Dictionary = QuestCampaignCatalogScript.build_battle_config("land1", 2, 5, QuestCampaignCatalogScript.boss_stage_number(), true)
	_expect(_legend_stone_row(_array_from(_dict_from(nearby_config.get("rewards", {})).get("clear_bonus_rows", []))).is_empty(), "Non-milestone final boss should not expose a legend_stone row.")


func _check_first_clear_and_repeat_grant(state: Node) -> void:
	var config: Dictionary = QuestCampaignCatalogScript.build_battle_config("land1", 3, 5, QuestCampaignCatalogScript.boss_stage_number(), true)
	var rewards: Dictionary = _dict_from(config.get("rewards", {}))
	var first_result: Dictionary = state.commit_battle_victory_rewards(config, rewards, 0, 0, false, 0)
	var first_grant := _legend_stone_row(_array_from(first_result.get("granted_rewards", [])))
	_expect(not first_grant.is_empty(), "First milestone clear should grant a legend_stone reward.")
	_expect(_safe_int(first_grant.get("stone_id", 0), 0) == 1, "First milestone clear should grant Spirit Stone 1.")
	var after_first: Dictionary = state.get_player_profile_snapshot()
	var first_inventory := _array_from(after_first.get("legend_inventory", []))
	_expect(_safe_int(first_inventory[0], 0) == 1, "Spirit Stone 1 should enter legend_inventory.")

	var repeat_result: Dictionary = state.commit_battle_victory_rewards(config, rewards, 0, 0, false, 0)
	_expect(_legend_stone_row(_array_from(repeat_result.get("granted_rewards", []))).is_empty(), "Repeat milestone clear should not grant another legend_stone.")
	var after_repeat := _array_from(state.get_player_profile_snapshot().get("legend_inventory", []))
	_expect(_safe_int(after_repeat[0], 0) == 1, "Repeat milestone clear should not duplicate Spirit Stone 1.")


func _check_migration(state: Node) -> void:
	var old_profile := {
		"gold": 0,
		"daily_key": 0,
		"random_box": 0,
		"spirit_stone": 120,
		"legend_inventory": [],
		"legend_slots": [],
	}
	var migrated: Dictionary = state.call("_sanitize_player_profile", old_profile)
	_expect(_safe_int(migrated.get("spirit_stone", -1), -1) == 0, "Migration should zero the legacy spirit_stone counter.")
	_expect(_safe_bool(migrated.get("spirit_stone_counter_migrated", false)), "Migration should stamp the spirit_stone_counter_migrated flag.")
	_expect(_safe_int(migrated.get("random_box", 0), 0) == 2, "Migration for 120 old stones should grant Random Box x2.")
	_expect(_safe_int(migrated.get("daily_key", 0), 0) == 1, "Migration for 120 old stones should grant Daily Key x1.")
	_expect(_safe_int(migrated.get("gold", 0), 0) == 20000, "Migration for 120 old stones should grant Gold x20000.")
	var migrated_again: Dictionary = state.call("_sanitize_player_profile", migrated)
	_expect(_safe_int(migrated_again.get("random_box", 0), 0) == 2, "Migration should not repeat after flag is set.")
	_expect(_safe_int(migrated_again.get("daily_key", 0), 0) == 1, "Migration daily key bundle should not repeat.")
	_expect(_safe_int(migrated_again.get("gold", 0), 0) == 20000, "Migration gold bundle should not repeat.")


func _check_economy_cleanup() -> void:
	var economy := EconomyBalanceScript.get_data()
	_expect(not _value_has_profile_key(economy, "spirit_stone"), "economy_balance.json should not grant profile_key spirit_stone.")
	var battle_config := _read_json("res://data/battle_mode_config.json")
	_expect(not _value_has_profile_key(battle_config, "spirit_stone"), "battle_mode_config.json should not grant profile_key spirit_stone.")


func _legend_stone_row(rows: Array) -> Dictionary:
	for row_variant: Variant in rows:
		var row := _dict_from(row_variant)
		if str(row.get("grant_kind", "")) == "legend_stone":
			return row
	return {}


func _value_has_profile_key(value: Variant, profile_key: String) -> bool:
	if value is Dictionary:
		var dict := value as Dictionary
		if str(dict.get("profile_key", "")) == profile_key:
			return true
		for key_variant: Variant in dict.keys():
			if _value_has_profile_key(dict.get(key_variant), profile_key):
				return true
	elif value is Array:
		for item: Variant in value:
			if _value_has_profile_key(item, profile_key):
				return true
	return false


func _read_json(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return (parsed as Dictionary) if parsed is Dictionary else {}


func _all_zero(values: Array, expected_size: int) -> bool:
	if values.size() != expected_size:
		return false
	for value: Variant in values:
		if _safe_int(value, 0) != 0:
			return false
	return true


func _create_clean_state() -> Node:
	await _dispose_existing_game_state()
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta("codex_disable_persistence", true)
	root.add_child(state)
	await process_frame
	await process_frame
	if state.has_method("reset_session_from_seed"):
		state.reset_session_from_seed()
		await process_frame
		await process_frame
	state.set_meta("codex_disable_persistence", true)
	return state


func _dispose_existing_game_state() -> void:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.queue_free()
		await process_frame
		await process_frame


func _dispose_game_state(state: Node) -> void:
	if state != null and is_instance_valid(state):
		state.queue_free()
		await process_frame
		await process_frame


func _capture_original_files() -> void:
	_had_save = FileAccess.file_exists(SAVE_PATH)
	if _had_save:
		_save_bytes = FileAccess.get_file_as_bytes(SAVE_PATH)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	_had_backup = FileAccess.file_exists(BACKUP_PATH)
	if _had_backup:
		_backup_bytes = FileAccess.get_file_as_bytes(BACKUP_PATH)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(BACKUP_PATH))


func _restore_original_files() -> void:
	_restore_file(SAVE_PATH, _had_save, _save_bytes)
	_restore_file(BACKUP_PATH, _had_backup, _backup_bytes)


func _restore_file(path: String, had_file: bool, bytes: PackedByteArray) -> void:
	if had_file:
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file != null:
			file.store_buffer(bytes)
	elif FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _array_from(value: Variant) -> Array:
	return (value as Array) if value is Array else []


func _dict_from(value: Variant) -> Dictionary:
	return (value as Dictionary) if value is Dictionary else {}


func _safe_bool(value: Variant) -> bool:
	match typeof(value):
		TYPE_BOOL:
			return value
		TYPE_NIL:
			return false
		TYPE_INT, TYPE_FLOAT:
			return value != 0
		TYPE_STRING, TYPE_STRING_NAME:
			var lowered := str(value).strip_edges().to_lower()
			return not (lowered == "" or lowered == "0" or lowered == "false" or lowered == "no" or lowered == "off" or lowered == "null")
		_:
			return value != null


func _safe_int(value: Variant, fallback: int = 0) -> int:
	if value == null:
		return fallback
	match typeof(value):
		TYPE_INT:
			return int(value)
		TYPE_FLOAT:
			return int(value)
		TYPE_STRING, TYPE_STRING_NAME:
			var text := str(value).strip_edges()
			return int(text) if text.is_valid_int() else fallback
		_:
			return fallback


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_fail(message)


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)
