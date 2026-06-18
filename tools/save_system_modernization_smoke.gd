extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")

const SAVE_PATH := "user://player_state.json"
const BACKUP_PATH := "user://player_state.backup.json"
const CORRUPT_DIR := "user://save_exports/corrupt_saves"
const TEST_DISABLE_SAVE_META := "codex_disable_persistence"

var _failures: Array[String] = []
var _had_save := false
var _had_backup := false
var _save_bytes := PackedByteArray()
var _backup_bytes := PackedByteArray()
var _original_quarantine_files: Dictionary = {}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_capture_original_files()
	_original_quarantine_files = _quarantine_file_snapshot()
	await _dispose_existing_game_state()

	var state := await _instantiate_game_state(true)
	_test_v3_to_v4_migration(state)
	_test_v11_to_v12_og_inventory_migration(state)
	_test_v12_to_v13_online_share_migration(state)
	_test_save_health_snapshot(state)
	_test_online_export_and_needs_link(state)
	await _dispose_game_state_node(state)

	await _test_corrupt_save_quarantine()
	await _dispose_existing_game_state()
	_restore_original_files()
	_remove_new_quarantine_files()

	if _failures.is_empty():
		print("SAVE_SYSTEM_MODERNIZATION_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("SAVE_SYSTEM_MODERNIZATION_SMOKE_FAIL")
	quit(1)


func _test_v3_to_v4_migration(state: Node) -> void:
	var legacy := {
		"version": 3,
		"save_guid": "legacy-save-guid",
		"created_at": "2026-01-01T00:00:00",
		"created_at_unix": 1767225600,
		"player_profile": {
			"username": "LegacyPlayer",
			"level": 9,
			"gold": 12345,
			"gems": 17,
			"worldboss_raid_state": {
				"selected_mode": "raid",
				"active_attempts": {
					"raid_legacy_attempt": {
						"attempt_id": "raid_legacy_attempt",
						"mode": "raid",
						"committed": false,
					},
				},
				"totals": {"raid_attacks": 2, "raid_damage": 3000},
			},
		},
		"owned_cards": [],
		"active_party": [],
		"quest_progress": {},
	}
	var migrated: Dictionary = state.call("migrate_save_data", legacy)
	_expect(int(migrated.get("version", 0)) == int(state.SAVE_VERSION), "legacy v3 save migrates to current save version")
	_expect(str(migrated.get("save_guid", "")) == "legacy-save-guid", "migration preserves save_guid")
	var profile: Dictionary = _as_dictionary(migrated.get("player_profile", {}))
	_expect(str(profile.get("username", "")) == "LegacyPlayer", "migration preserves username")
	_expect(int(profile.get("gold", 0)) == 12345, "migration preserves gold")
	_expect(profile.has("daily_dungeon_state"), "migration adds daily dungeon shell")
	_expect(profile.has("battle_mode_state"), "migration adds battle mode shell")
	_expect(profile.has("hellgate_reward_state"), "migration adds Hellgate reward shell")
	_expect(profile.has("stamina_state"), "migration adds offline OG stamina state")
	var stamina_state: Dictionary = _as_dictionary(profile.get("stamina_state", {}))
	var quest_stamina: Dictionary = _as_dictionary(stamina_state.get("quest", {}))
	var battle_stamina: Dictionary = _as_dictionary(stamina_state.get("battle", {}))
	_expect(int(quest_stamina.get("max", 0)) == 38, "migration derives level 9 quest EN cap")
	_expect(int(battle_stamina.get("max", 0)) == 5, "migration derives level 9 Battle Gauge cap")
	_expect(profile.has("push_guild_war_weekly"), "migration adds newer push preference keys")
	var worldboss_state: Dictionary = _as_dictionary(profile.get("worldboss_raid_state", {}))
	_expect(str(worldboss_state.get("selected_mode", "")) == "raid", "migration preserves selected WorldBoss/Raid mode")
	_expect(int(worldboss_state.get("claim_version", 0)) == 1, "migration adds WorldBoss/Raid claim version")
	_expect(worldboss_state.has("participation_claims"), "migration adds keyed WorldBoss/Raid participation claim state")
	_expect(worldboss_state.has("participation_boss_state"), "migration adds keyed WorldBoss/Raid participation boss state")
	_expect(worldboss_state.has("reward_claims"), "migration adds WorldBoss/Raid reward claim state")
	_expect(worldboss_state.has("boss_state"), "migration adds WorldBoss/Raid persistent boss state")
	_expect(worldboss_state.has("result_history"), "migration adds WorldBoss/Raid result history")
	_expect(str(worldboss_state.get("active_attempt_recovery", "")) != "", "migration adds active-attempt recovery policy")
	var active_attempts: Dictionary = _as_dictionary(worldboss_state.get("active_attempts", {}))
	_expect(active_attempts.has("raid_legacy_attempt"), "migration preserves uncommitted active attempts")
	var friend_rows: Array = worldboss_state.get("friend_rows", []) if worldboss_state.get("friend_rows", []) is Array else []
	_expect(not friend_rows.is_empty(), "migration adds sanitized WorldBoss/Raid friend rows")
	if not friend_rows.is_empty():
		var friend_row: Dictionary = _as_dictionary(friend_rows[0])
		_expect(str(friend_row.get("helper_id", "")).strip_edges() != "", "migration sanitizes BossRaid helper_id")
		_expect(friend_row.has("missing_helper_key"), "migration exposes helper-key fallback metadata")


func _test_save_health_snapshot(state: Node) -> void:
	if not state.has_method("get_save_health_snapshot"):
		_fail("GameState is missing get_save_health_snapshot.")
		return
	var health: Dictionary = state.call("get_save_health_snapshot")
	_expect(int(health.get("version", 0)) == int(state.SAVE_VERSION), "save health reports current save version")
	_expect(str(health.get("active_path", "")).find("player_state") >= 0, "save health exposes active path")
	_expect(str(health.get("backup_path", "")).find("backup") >= 0, "save health exposes backup path")
	_expect(str(health.get("corrupt_export_dir", "")).find("corrupt_saves") >= 0, "save health exposes corrupt-save quarantine path")
	var features: Array = health.get("schema_features", []) if health.get("schema_features", []) is Array else []
	_expect(features.has("corrupt_save_quarantine"), "save health reports corrupt save quarantine feature")
	_expect(features.has("worldboss_raid_state"), "save health reports WorldBoss/Raid state feature")
	_expect(features.has("offline_og_stamina_state"), "save health reports offline OG stamina feature")
	_expect(features.has("level_scaled_stamina_caps"), "save health reports level-scaled stamina feature")
	_expect(features.has("og_inventory_counters_v12"), "save health reports v12 OG inventory counters")
	_expect(features.has("online_profile_cards_activity_hearts_v2_cache"), "save health reports online profile/activity/hearts v2 cache")


func _test_v11_to_v12_og_inventory_migration(state: Node) -> void:
	var legacy := {
		"version": 11,
		"player_profile": {
			"username": "InventoryLegacy",
			"safe_count": 5,
			"synthetic_red": 9,
			"synthetic_blue": 8,
			"synthetic_green": 7,
			"synthetic_yellow": 6,
			"superRandomKey1": 2,
			"friendPoint": 44,
			"staminaPotion": 3,
			"devilTicket2": 4,
			"itemIncreaseTurn": 2,
		},
	}
	var migrated: Dictionary = state.call("migrate_save_data", legacy)
	_expect(int(migrated.get("version", 0)) == int(state.SAVE_VERSION), "v11 save migrates to current save version")
	var profile: Dictionary = _as_dictionary(migrated.get("player_profile", {}))
	_expect(int(profile.get("devil_free_ticket", 0)) == 5, "v12 migration bridges safe_count into devil_free_ticket")
	_expect(int(profile.get("mix_stone_red", 0)) == 9, "v12 migration bridges synthetic red into mix stone red")
	_expect(int(profile.get("mix_stone_blue", 0)) == 8, "v12 migration bridges synthetic blue into mix stone blue")
	_expect(int(profile.get("friend_point", 0)) == 44, "v12 migration imports friendPoint alias")
	_expect(int(profile.get("stamina_potion", 0)) == 3, "v12 migration imports staminaPotion alias")
	_expect(int(profile.get("devil_ticket_2", 0)) == 4, "v12 migration imports devilTicket2 alias")
	_expect(int(profile.get("item_increase_turn", 0)) == 2, "v12 migration imports battle consumable alias")
	var keys: Array = profile.get("super_random_keys", []) if profile.get("super_random_keys", []) is Array else []
	_expect(keys.size() == 6 and int(keys[0]) == 2, "v12 migration imports superRandomKey1 alias")


func _test_v12_to_v13_online_share_migration(state: Node) -> void:
	var missing_share_key := {
		"version": 12,
		"player_profile": {
			"username": "OnlineV12",
			"online_social_cache_schema_version": 1,
			"online_social_enabled": true,
			"online_social_friend_code": "SS-OLD999",
		},
	}
	var migrated_missing: Dictionary = state.call("migrate_save_data", missing_share_key)
	_expect(int(migrated_missing.get("version", 0)) == int(state.SAVE_VERSION), "v12 save migrates to current save version")
	var missing_profile: Dictionary = _as_dictionary(migrated_missing.get("player_profile", {}))
	_expect(missing_profile.has("online_social_share_guild_name"), "v13 migration adds guild-name sharing preference")
	_expect(not _safe_bool(missing_profile.get("online_social_share_guild_name", true)), "v13 migration defaults guild-name sharing off")
	_expect(int(missing_profile.get("online_social_cache_schema_version", 0)) == int(state.ONLINE_SOCIAL_CACHE_SCHEMA_VERSION), "v13 migration updates online cache schema version")
	_expect(str(missing_profile.get("online_social_friend_code", "")) == "SS-OLD999", "v13 migration preserves existing friend code")

	var existing_share_key := {
		"version": 12,
		"player_profile": {
			"username": "OnlineV12Share",
			"online_social_share_guild_name": true,
			"online_social_cache_schema_version": 0,
		},
	}
	var migrated_existing: Dictionary = state.call("migrate_save_data", existing_share_key)
	var existing_profile: Dictionary = _as_dictionary(migrated_existing.get("player_profile", {}))
	_expect(_safe_bool(existing_profile.get("online_social_share_guild_name", false)), "v13 migration preserves existing guild-name sharing choice")
	_expect(int(existing_profile.get("online_social_cache_schema_version", 0)) == int(state.ONLINE_SOCIAL_CACHE_SCHEMA_VERSION), "v13 migration refreshes cache schema while preserving share choice")


func _test_online_export_and_needs_link(state: Node) -> void:
	var profile := _as_dictionary(state.get("player_profile")).duplicate(true)
	profile["online_social_enabled"] = true
	profile["online_social_friend_code"] = "SS-OLD999"
	profile["online_social_last_status"] = "online"
	state.set("player_profile", profile)
	state.set("_online_social_auth", {})
	state.set("_online_social_cache", {
		"schema_version": 1,
		"enabled": true,
		"player": {"friend_code": "SS-OLD999"},
	})
	var online_snapshot: Dictionary = state.call("get_social_online_snapshot")
	_expect(_safe_bool(online_snapshot.get("needs_link", false)), "online metadata without auth lands in needs-link state")
	var save_snapshot: Dictionary = state.call("get_save_state_snapshot")
	var save_text := JSON.stringify(save_snapshot)
	_expect(not save_text.contains("auth_token"), "save export snapshot omits online auth token keys")
	_expect(not save_snapshot.has("online_social_cache"), "save export snapshot omits top-level online cache")
	_expect(not save_text.contains("SS-MOCK02"), "save export snapshot omits cached online friend graph")


func _test_corrupt_save_quarantine() -> void:
	_write_text(SAVE_PATH, "{ invalid live save")
	_write_text(BACKUP_PATH, "{ invalid backup save")
	var before := _quarantine_file_snapshot()
	var state := await _instantiate_game_state(true)
	await _dispose_game_state_node(state)
	var after := _quarantine_file_snapshot()
	var new_live := false
	var new_backup := false
	for file_name in after.keys():
		if before.has(file_name) or _original_quarantine_files.has(file_name):
			continue
		var lower_name := str(file_name).to_lower()
		if lower_name.contains("corrupt_live"):
			new_live = true
		if lower_name.contains("corrupt_backup"):
			new_backup = true
	_expect(new_live, "invalid live save is copied to corrupt-save quarantine")
	_expect(new_backup, "invalid backup save is copied to corrupt-save quarantine")


func _instantiate_game_state(disable_persistence: bool) -> Node:
	var state := GameStateScript.new()
	state.name = "GameState"
	if disable_persistence:
		state.set_meta(TEST_DISABLE_SAVE_META, true)
	root.add_child(state)
	await process_frame
	await process_frame
	return state


func _dispose_existing_game_state() -> void:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.queue_free()
		await process_frame
		await process_frame


func _dispose_game_state_node(node: Node) -> void:
	if node != null and is_instance_valid(node):
		node.queue_free()
		await process_frame
		await process_frame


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


func _quarantine_file_snapshot() -> Dictionary:
	var files := {}
	var dir_path := ProjectSettings.globalize_path(CORRUPT_DIR)
	if not DirAccess.dir_exists_absolute(dir_path):
		return files
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return files
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if not dir.current_is_dir():
			files[file_name] = true
		file_name = dir.get_next()
	dir.list_dir_end()
	return files


func _remove_new_quarantine_files() -> void:
	var dir_path := ProjectSettings.globalize_path(CORRUPT_DIR)
	if not DirAccess.dir_exists_absolute(dir_path):
		return
	for file_name in _quarantine_file_snapshot().keys():
		if _original_quarantine_files.has(file_name):
			continue
		DirAccess.remove_absolute(dir_path.path_join(str(file_name)))


func _write_text(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_fail("Unable to open %s for writing." % path)
		return
	file.store_string(text)


func _write_bytes(path: String, bytes: PackedByteArray) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_fail("Unable to restore %s." % path)
		return
	file.store_buffer(bytes)


func _remove_file(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _as_dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


func _safe_bool(value: Variant) -> bool:
	if value is bool:
		return value
	if value is int or value is float:
		return value != 0
	var lowered := str(value).strip_edges().to_lower()
	return not (lowered == "" or lowered == "0" or lowered == "false" or lowered == "no")


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	if _failures.has(message):
		return
	_failures.append(message)
