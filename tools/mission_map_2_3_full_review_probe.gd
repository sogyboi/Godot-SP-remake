extends SceneTree

const BattleScene := preload("res://scenes/battlescene.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")
const LandMapScene := preload("res://scenes/LandMapScene.tscn")
const MapScene := preload("res://scenes/MapScene.tscn")
const MissionMenuScene := preload("res://scenes/MissionMenuPrototype.tscn")
const QuestCampaignCatalogScript := preload("res://scripts/quest_campaign_catalog.gd")

const SAVE_PATH := "user://player_state.json"
const BACKUP_PATH := "user://player_state.backup.json"
const ARTIFACT_DIR := "res://artifacts/mission_map_review"
const SCREENSHOT_DIR := "res://artifacts/mission_map_review/screenshots"
const MATRIX_PATH := "res://artifacts/mission_map_review/map2_map3_coverage_matrix.csv"
const SUMMARY_PATH := "res://artifacts/mission_map_review/map2_map3_review_summary.json"
const GENERATED_NOT_OG_PATH := "res://artifacts/mission_map_review/current_generated_content_not_og_confirmed.txt"
const VIEWPORT_SIZE := Vector2i(640, 1136)
const EXPECTED_GENERATED_WAVES_BY_STAGE := {
	1: 2,
	2: 3,
	3: 3,
	4: 4,
	5: 4,
	6: 5,
}
const TARGET_LANDS := [
	{"land_id": "land2", "name": "Lysis Continent", "expected_locations": 13},
	{"land_id": "land3", "name": "Land of Trials", "expected_locations": 5},
]
const TARGET_MARKERS := {
	"land2": [
		"VillagePlains",
		"GreenTerrace",
		"StoneLocks",
		"BridgeGate",
		"FirePit",
		"DragonRoost",
		"RoyalSpire",
		"WhirlpoolCrag",
	],
	"land3": [
		"BonePlateau",
		"FrostShelf",
		"TrialVolcano",
		"DesertBasin",
		"CastleHeights",
	],
}

var _issues: Array[Dictionary] = []
var _matrix_rows: Array[Dictionary] = []
var _generated_rows: Array[Dictionary] = []
var _screenshots: Array[Dictionary] = []
var _summary: Dictionary = {}
var _had_save := false
var _had_backup := false
var _save_bytes := PackedByteArray()
var _backup_bytes := PackedByteArray()
var _stage_count := 0
var _battle_launch_count := 0
var _boss_stage_count := 0
var _mission_ui_checks := 0
var _land_map_ui_checks := 0
var _map_route_checks := 0
var _min_power_by_land: Dictionary = {}
var _max_power_by_land: Dictionary = {}
var _final_power_by_land: Dictionary = {}
var _min_exp_by_land: Dictionary = {}
var _max_exp_by_land: Dictionary = {}
var _min_gold_by_land: Dictionary = {}
var _max_gold_by_land: Dictionary = {}


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_configure_window()
	_prepare_artifact_dirs()
	_capture_original_files()
	var state := await _create_clean_state()

	_check_fresh_lock_rules(state)
	await _check_map_unlock_buttons(state, "fresh")
	_preclear_land(state, QuestCampaignCatalogScript.LAND_ID_BRIKEAZ)
	_expect(_safe_bool(state.is_quest_land_unlocked(QuestCampaignCatalogScript.LAND_ID_LYSIS)), "blocker", "land2", "progression", "Lysis should unlock after pre-clearing Brikeaz.", "Check GameState.is_quest_land_unlocked and land completion chain.")
	_expect(not _safe_bool(state.is_quest_land_unlocked(QuestCampaignCatalogScript.LAND_ID_TRIALS)), "high", "land3", "progression", "Trials should still be locked before clearing Lysis.", "Check the previous-continent gate.")
	await _check_map_unlock_buttons(state, "after_brikeaz_preclear")

	for target in TARGET_LANDS:
		await _review_land(state, str(target.get("land_id", "")), int(target.get("expected_locations", 0)))
		if str(target.get("land_id", "")) == QuestCampaignCatalogScript.LAND_ID_LYSIS:
			_expect(_safe_bool(state.is_quest_land_unlocked(QuestCampaignCatalogScript.LAND_ID_TRIALS)), "blocker", "land3", "progression", "Trials should unlock after the full Lysis clear.", "Check Lysis final location/dungeon/stage completion and land unlock chain.")
			await _check_map_unlock_buttons(state, "after_lysis_clear")

	await _check_land_map_ui_routes(state)
	await _check_map_debug_routes(state)
	await _check_final_difficulty_relationship()
	await _write_outputs()
	await _dispose_game_state(state)
	await _drain_frames(4)
	_restore_original_files()
	await _drain_frames(2)

	var blocker_count := _issue_count_at_or_above("blocker")
	var high_count := _issue_count_at_or_above("high") - blocker_count
	var medium_count := _issue_count_at_or_above("medium") - blocker_count - high_count
	var low_count := _issues.size() - blocker_count - high_count - medium_count
	print("MISSION_MAP_2_3_REVIEW_SUMMARY|stages=%d|battle_scene_launches=%d|boss_stages=%d|mission_ui_checks=%d|land_map_ui_checks=%d|map_route_checks=%d|issues=%d|blocker=%d|high=%d|medium=%d|low=%d|matrix=%s|summary=%s" % [
		_stage_count,
		_battle_launch_count,
		_boss_stage_count,
		_mission_ui_checks,
		_land_map_ui_checks,
		_map_route_checks,
		_issues.size(),
		blocker_count,
		high_count,
		medium_count,
		low_count,
		ProjectSettings.globalize_path(MATRIX_PATH),
		ProjectSettings.globalize_path(SUMMARY_PATH),
	])
	if _issues.is_empty():
		print("MISSION_MAP_2_3_FULL_REVIEW_OK")
		quit(0)
		return

	for issue in _issues:
		print("MISSION_MAP_2_3_ISSUE|%s|%s|%s|%s" % [
			str(issue.get("severity", "")),
			str(issue.get("stage_id", issue.get("scope", ""))),
			str(issue.get("category", "")),
			str(issue.get("message", "")),
		])
	print("MISSION_MAP_2_3_FULL_REVIEW_HAS_FINDINGS")
	quit(1 if blocker_count + high_count > 0 else 0)


func _review_land(state: Node, land_id: String, expected_locations: int) -> void:
	var land := QuestCampaignCatalogScript.get_land(land_id)
	if land.is_empty():
		_issue("blocker", land_id, "catalog", "%s did not resolve from QuestCampaignCatalog." % land_id, "Restore the target land entry.", "")
		return
	_expect(str(land.get("name", "")) != "", "blocker", land_id, "catalog", "%s should have a display name." % land_id, "Fill land metadata.")
	var locations: Array = QuestCampaignCatalogScript.get_locations_for_land(land_id)
	_expect(locations.size() == expected_locations, "blocker", land_id, "catalog", "%s should have %d locations, got %d." % [land_id, expected_locations, locations.size()], "Check the LANDS definition.")

	for location_variant in locations:
		if location_variant is not Dictionary:
			_issue("blocker", land_id, "catalog", "Location entry was not a Dictionary.", "Repair the land location list.", "")
			continue
		var location := location_variant as Dictionary
		var location_number := int(location.get("number", 0))
		var location_name := str(location.get("name", ""))
		var marker := QuestCampaignCatalogScript.get_marker_for_location(land_id, location_number)
		_expect(marker != "", "high", "%s_loc%d" % [land_id, location_number], "map_ui", "%s should map to a route marker." % location_name, "Check MARKER_LOCATION_GROUPS_BY_LAND.", "")
		var dungeons: Array = location.get("dungeons", [])
		_expect(dungeons.size() == 6, "blocker", "%s_loc%d" % [land_id, location_number], "catalog", "%s should expose 6 dungeons, got %d." % [location_name, dungeons.size()], "Repair the location dungeon list.", "")
		var previous_dungeon_boss_power := 0
		for dungeon_index in range(dungeons.size()):
			var mission = QuestCampaignCatalogScript.build_mission(land_id, location_number, dungeon_index, true)
			if mission == null:
				_issue("blocker", "%s_loc%d_dun%d" % [land_id, location_number, dungeon_index + 1], "catalog", "Mission did not build.", "Check QuestCampaignCatalog.build_mission.", "")
				continue
			_check_mission_shape(mission, land_id, location_number, location_name, dungeon_index, str(dungeons[dungeon_index]))
			await _check_mission_menu_ui(mission, land_id, location_number, dungeon_index)
			var previous_stage_power := 0
			var stage5_power := 0
			for stage_number in range(1, QuestCampaignCatalogScript.stages_per_dungeon() + 1):
				var config: Dictionary = QuestCampaignCatalogScript.build_battle_config(land_id, location_number, dungeon_index, stage_number, true)
				var row := await _check_stage_config_and_handoff(state, config, land_id, location_number, location_name, dungeon_index, str(dungeons[dungeon_index]), stage_number)
				var recommended := int(row.get("recommended_power", 0))
				if previous_stage_power > 0 and recommended < previous_stage_power:
					_issue("medium", str(row.get("stage_id", "")), "difficulty", "Recommended power dropped inside one dungeon: %d after %d." % [recommended, previous_stage_power], "Review _recommended_party_power_for_waves and wave pressure.", "")
				if previous_dungeon_boss_power > 0 and stage_number == 1 and recommended < int(round(float(previous_dungeon_boss_power) * 0.62)):
					_issue("low", str(row.get("stage_id", "")), "difficulty", "First stage after previous boss drops sharply: %d after boss %d." % [recommended, previous_dungeon_boss_power], "Check whether this reset feels intentional for the next dungeon.", "")
				if stage_number == QuestCampaignCatalogScript.stages_per_dungeon() - 1:
					stage5_power = recommended
				if stage_number == QuestCampaignCatalogScript.stages_per_dungeon():
					previous_dungeon_boss_power = recommended
					_expect(recommended > stage5_power, "high", str(row.get("stage_id", "")), "difficulty", "Boss stage recommended power should be above stage 5.", "Check boss-wave difficulty scaling.", "")
				previous_stage_power = recommended
				_commit_stage_clear_for_progression(state, config, land_id, location_number, dungeon_index, stage_number)
		_expect(_safe_bool(state.is_quest_location_completed(land_id, location_number)), "high", "%s_loc%d" % [land_id, location_number], "progression", "%s should be completed after its final dungeon/stage clears." % location_name, "Check GameState location completion.", "")
	_expect(_safe_bool(state.is_quest_land_completed(land_id)), "blocker", land_id, "progression", "%s should be completed after all locations clear." % land_id, "Check GameState land completion.", "")


func _check_mission_shape(mission: Resource, land_id: String, location_number: int, location_name: String, dungeon_index: int, dungeon_name: String) -> void:
	var scope := "%s_loc%d_dun%d" % [land_id, location_number, dungeon_index + 1]
	_expect(str(mission.get("mission_name")) == dungeon_name, "high", scope, "catalog", "Mission name should be '%s', got '%s'." % [dungeon_name, str(mission.get("mission_name"))], "Check build_mission dungeon naming.", "")
	var stages: Array = mission.get("stage_entries")
	_expect(stages.size() == QuestCampaignCatalogScript.stages_per_dungeon(), "blocker", scope, "catalog", "Mission should expose 6 stage entries, got %d." % stages.size(), "Check _build_stage_entries.", "")
	_expect(not _array_from(mission.get("repeatable_reward_rows")).is_empty(), "medium", scope, "rewards", "Mission should expose repeatable reward rows.", "Check _build_repeatable_reward_rows.", "")
	for index in range(stages.size()):
		var stage: Variant = stages[index]
		if stage == null:
			_issue("blocker", "%s_stage%d" % [scope, index + 1], "catalog", "Mission stage entry was null.", "Check mission stage generation.", "")
			continue
		var expected_stage_id := QuestCampaignCatalogScript.stage_id_key(land_id, location_number, dungeon_index, index + 1)
		_expect(str(stage.get("stage_id")) == expected_stage_id, "high", expected_stage_id, "catalog", "Mission stage id mismatch.", "Check _apply_stage_metadata.", "")
		_expect(int(stage.get("stage_number")) == index + 1, "medium", expected_stage_id, "catalog", "Mission stage number mismatch.", "Check _apply_stage_metadata.", "")
		_expect(_safe_bool(stage.get("is_boss_stage")) == (index + 1 == QuestCampaignCatalogScript.boss_stage_number()), "medium", expected_stage_id, "catalog", "Mission boss-stage flag mismatch.", "Check BOSS_STAGE_NUMBER metadata.", "")
		_expect(int(stage.get("stamina_cost_override")) > 0, "medium", expected_stage_id, "catalog", "Mission stage should have a positive EN cost.", "Check _stage_stamina_cost.", "")
		_expect(int(stage.get("recommended_power")) > 0, "medium", expected_stage_id, "difficulty", "Mission stage should have recommended power.", "Check _stage_recommended_party_power.", "")
		_expect(location_name != "", "low", expected_stage_id, "catalog", "Location name should not be blank.", "Check LANDS metadata.", "")


func _check_stage_config_and_handoff(state: Node, config: Dictionary, land_id: String, location_number: int, location_name: String, dungeon_index: int, dungeon_name: String, stage_number: int) -> Dictionary:
	var expected_stage_id := QuestCampaignCatalogScript.stage_id_key(land_id, location_number, dungeon_index, stage_number)
	var row := {
		"land_id": land_id,
		"land_name": str(QuestCampaignCatalogScript.get_land(land_id).get("name", "")),
		"location_number": location_number,
		"location_name": location_name,
		"dungeon_index": dungeon_index,
		"dungeon_number": dungeon_index + 1,
		"dungeon_name": dungeon_name,
		"stage_number": stage_number,
		"stage_id": expected_stage_id,
		"source_status": "generated_current_not_og_confirmed",
		"wave_count": 0,
		"enemy_count": 0,
		"unique_monster_ids": "",
		"boss_id": 0,
		"boss_name": "",
		"background_path": "",
		"recommended_power": 0,
		"repeat_exp": 0,
		"repeat_gold": 0,
		"gimmicks": "",
		"result": "pass",
		"issue_count": 0,
		"evidence": "",
	}
	if config.is_empty():
		_issue("blocker", expected_stage_id, "catalog", "Battle config returned empty.", "Check QuestCampaignCatalog.build_battle_config.", "")
		row["result"] = "fail"
		_matrix_rows.append(row)
		return row

	_stage_count += 1
	if _stage_count % 50 == 0:
		print("MISSION_MAP_2_3_PROGRESS|stages=%d|issues=%d|current=%s" % [_stage_count, _issues.size(), expected_stage_id])
	var stage_issue_count_before := _issues.size()
	row["stage_id"] = str(config.get("id", ""))
	row["background_path"] = str(config.get("background_path", ""))
	row["recommended_power"] = int(config.get("recommended_party_power", 0))
	_track_min_max(_min_power_by_land, _max_power_by_land, land_id, int(row["recommended_power"]))
	if location_number == 13 or land_id == QuestCampaignCatalogScript.LAND_ID_TRIALS:
		if stage_number == QuestCampaignCatalogScript.boss_stage_number():
			_final_power_by_land[land_id] = int(row["recommended_power"])
	_expect(str(config.get("id", "")) == expected_stage_id, "high", expected_stage_id, "catalog", "Stage id mismatch: got '%s'." % str(config.get("id", "")), "Check stage_id_key usage.", "")
	_expect(str(config.get("mode_tag", "")) == "quest", "high", expected_stage_id, "battle_handoff", "Battle config should be tagged quest.", "Check build_battle_config mode_tag.", "")
	_expect(str(config.get("return_scene_path", "")) == QuestCampaignCatalogScript.QUEST_STAGE_SCENE_PATH, "high", expected_stage_id, "battle_handoff", "Battle config should return to QuestStageScene.", "Check return_scene_path.", "")
	_expect(str(config.get("background_path", "")) != "", "high", expected_stage_id, "background", "Background path is empty.", "Check profile/background mapping.", "")
	if str(config.get("background_path", "")) != "":
		_expect(ResourceLoader.exists(str(config.get("background_path", ""))), "high", expected_stage_id, "background", "Background resource does not exist: %s." % str(config.get("background_path", "")), "Check profile background asset path.", "")

	var stages: Array = _array_from(config.get("stages", []))
	var stage_layouts: Array = _array_from(config.get("stage_layouts", []))
	var treasures: Array = _array_from(config.get("treasure_entries", []))
	var rewards := _dict_from(config.get("rewards", {}))
	var quest_info := _dict_from(config.get("quest_info", {}))
	row["wave_count"] = stages.size()
	row["boss_id"] = int(quest_info.get("boss_id", 0))
	row["repeat_exp"] = int(rewards.get("exp_repeat", rewards.get("exp", 0)))
	row["repeat_gold"] = int(rewards.get("gold_repeat", rewards.get("gold", 0)))
	_track_min_max(_min_exp_by_land, _max_exp_by_land, land_id, int(row["repeat_exp"]))
	_track_min_max(_min_gold_by_land, _max_gold_by_land, land_id, int(row["repeat_gold"]))

	_expect(not stages.is_empty(), "blocker", expected_stage_id, "battle_handoff", "Stage should have at least one wave.", "Check wave generation.", "")
	_expect(stage_layouts.size() == stages.size(), "high", expected_stage_id, "battle_handoff", "Stage layout count should match wave count.", "Check _build_battle_stage_layouts.", "")
	_expect(treasures.size() == stages.size(), "medium", expected_stage_id, "rewards", "Treasure entries count should match wave count.", "Check _build_stage_treasure_entries.", "")
	if _is_generated_stage(expected_stage_id, stages):
		var expected_wave_count := int(EXPECTED_GENERATED_WAVES_BY_STAGE.get(stage_number, 0))
		_expect(stages.size() == expected_wave_count, "medium", expected_stage_id, "battle_handoff", "Generated stage %d should have %d waves, got %d." % [stage_number, expected_wave_count, stages.size()], "Check _wave_count_for_stage.", "")
	else:
		row["source_status"] = "recovered_or_overridden"

	var boss_index := int(config.get("boss_stage_index", -1))
	if stage_number == QuestCampaignCatalogScript.boss_stage_number():
		_boss_stage_count += 1
		_expect(boss_index >= 0, "high", expected_stage_id, "boss", "Boss stage should point at a boss wave.", "Check _boss_stage_index_for_stage.", "")
		_expect(boss_index == stages.size() - 1, "high", expected_stage_id, "boss", "Boss wave should be the final wave.", "Check _boss_stage_index_for_stage.", "")
		if boss_index >= 0 and boss_index < stages.size():
			var boss_wave: Array = _array_from(stages[boss_index])
			_expect(not boss_wave.is_empty(), "high", expected_stage_id, "boss", "Boss wave should contain at least one enemy.", "Check boss wave generation.", "")
			if not boss_wave.is_empty():
				var boss_enemy := _dict_from(boss_wave[0])
				row["boss_id"] = int(boss_enemy.get("monster_id", row["boss_id"]))
				row["boss_name"] = str(boss_enemy.get("name", ""))
				_expect(int(row["boss_id"]) == int(quest_info.get("boss_id", row["boss_id"])), "medium", expected_stage_id, "boss", "Boss wave monster should match quest_info boss_id.", "Check boss_id derivation.", "")
				_expect(boss_wave.size() == 1, "medium", expected_stage_id, "boss", "Generated boss stage final wave should be a single boss enemy.", "Check _build_battle_waves.", "")
	else:
		_expect(boss_index == -1, "high", expected_stage_id, "boss", "Non-boss stage should not point at a boss wave.", "Check _boss_stage_index_for_stage.", "")

	var monster_ids: Array[int] = []
	var enemy_count := 0
	var max_wave_damage := 0
	var max_wave_hp := 0
	for wave_index in range(stages.size()):
		var wave: Array = _array_from(stages[wave_index])
		_expect(not wave.is_empty(), "high", expected_stage_id, "monsters", "Wave %d should not be empty." % (wave_index + 1), "Check _build_stage_wave_payload_for_wave.", "")
		var wave_damage := 0
		var wave_hp := 0
		for enemy_index in range(wave.size()):
			var enemy := _dict_from(wave[enemy_index])
			enemy_count += 1
			var monster_id := int(enemy.get("monster_id", 0))
			if monster_id > 0 and not monster_ids.has(monster_id):
				monster_ids.append(monster_id)
			_expect(monster_id > 0, "blocker", expected_stage_id, "monsters", "Enemy %d in wave %d has no valid monster_id." % [enemy_index + 1, wave_index + 1], "Check monster pool/profile ids.", "")
			_expect(str(enemy.get("name", "")).strip_edges() != "", "high", expected_stage_id, "monsters", "Monster %d has no display name." % monster_id, "Check monster_database.json.", "")
			_expect(int(enemy.get("raw_health", 0)) > 0 and int(enemy.get("max_health", 0)) > 0, "high", expected_stage_id, "monsters", "Monster %d has invalid HP fields." % monster_id, "Check MonsterCatalog/build_battle_enemy.", "")
			_expect(int(enemy.get("raw_damage", 0)) > 0 and int(enemy.get("damage", 0)) > 0, "high", expected_stage_id, "monsters", "Monster %d has invalid damage fields." % monster_id, "Check MonsterCatalog/build_battle_enemy.", "")
			_expect(float(enemy.get("difficulty_score", 0.0)) > 0.0, "medium", expected_stage_id, "difficulty", "Monster %d has no difficulty score." % monster_id, "Check _scaled_enemy_entry.", "")
			var texture_path := str(enemy.get("texture_path", ""))
			_expect(texture_path != "" and ResourceLoader.exists(texture_path), "high", expected_stage_id, "monster_art", "Monster %d texture is missing: '%s'." % [monster_id, texture_path], "Check monster sprite path in MonsterCatalog.", "")
			wave_damage += maxi(int(enemy.get("damage", 0)), 0)
			wave_hp += maxi(int(enemy.get("max_health", 0)), 0)
		max_wave_damage = maxi(max_wave_damage, wave_damage)
		max_wave_hp = maxi(max_wave_hp, wave_hp)
	row["enemy_count"] = enemy_count
	row["unique_monster_ids"] = _join_ints(monster_ids)

	_check_rewards(rewards, treasures, expected_stage_id, stage_number)
	row["gimmicks"] = _gimmick_summary(stage_layouts)
	_check_layouts(stage_layouts, expected_stage_id, land_id, location_number, stage_number)

	state.set_pending_battle_config(config)
	var battle := BattleScene.instantiate()
	root.add_child(battle)
	await _drain_frames(2)
	_expect(_array_from(battle.get("battle_stages")).size() == stages.size(), "blocker", expected_stage_id, "battle_handoff", "BattleScene consumed a different wave count.", "Check pending battle config handoff.", "")
	_expect(str(battle.get("battle_background_path")) == str(config.get("background_path", "")), "high", expected_stage_id, "battle_handoff", "BattleScene background handoff mismatch.", "Check BattleScene pending config consumption.", "")
	_expect(int(battle.get("boss_stage_index")) == boss_index, "high", expected_stage_id, "battle_handoff", "BattleScene boss index handoff mismatch.", "Check BattleScene pending config consumption.", "")
	_expect(int(battle.get("reward_exp_override")) == int(rewards.get("exp_repeat", rewards.get("exp", -1))), "medium", expected_stage_id, "battle_handoff", "BattleScene EXP override mismatch.", "Check reward override handoff.", "")
	_expect(int(battle.get("reward_gold_override")) == int(rewards.get("gold_repeat", rewards.get("gold", -1))), "medium", expected_stage_id, "battle_handoff", "BattleScene gold override mismatch.", "Check reward override handoff.", "")
	var reward_sequence: Node = battle.call("_ensure_end_screen_reward_sequence")
	_expect(reward_sequence != null and is_instance_valid(reward_sequence), "high", expected_stage_id, "rewards", "BattleScene should create reward reveal UI.", "Check battle end reward sequence.", "")
	_battle_launch_count += 1
	if _should_capture_stage(land_id, location_number, dungeon_index, stage_number):
		row["evidence"] = await _capture_viewport_png("%s_%s_loc%d_dun%d_stage%d_battle.png" % [land_id, _slug(location_name), location_number, dungeon_index + 1, stage_number], expected_stage_id)
	root.remove_child(battle)
	battle.free()
	await _drain_frames(1)

	if _issues.size() > stage_issue_count_before:
		row["result"] = "fail"
	row["issue_count"] = _issues.size() - stage_issue_count_before
	_matrix_rows.append(row)
	if str(row.get("source_status", "")) == "generated_current_not_og_confirmed":
		_generated_rows.append(row.duplicate(true))
	return row


func _check_rewards(rewards: Dictionary, treasures: Array, stage_id: String, stage_number: int) -> void:
	_expect(not rewards.is_empty(), "high", stage_id, "rewards", "Stage should have a reward bundle.", "Check build_battle_config rewards.", "")
	_expect(int(rewards.get("exp_repeat", rewards.get("exp", 0))) > 0, "high", stage_id, "rewards", "Stage should have positive repeat EXP.", "Check _stage_exp_values.", "")
	_expect(int(rewards.get("gold_repeat", rewards.get("gold", 0))) > 0, "high", stage_id, "rewards", "Stage should have positive repeat gold.", "Check _stage_gold_reward.", "")
	var rows: Array = _array_from(rewards.get("repeatable_rows", []))
	_expect(not rows.is_empty(), "medium", stage_id, "rewards", "Stage should expose repeatable reward rows.", "Check _build_repeatable_reward_rows.", "")
	_expect(_has_reward_row(rows, "random_card", ""), "medium", stage_id, "rewards", "Stage should include a repeatable possible card drop row.", "Check repeatable rewards.", "")
	if stage_number >= 2:
		_expect(_has_reward_row(rows, "random_equipment", ""), "medium", stage_id, "rewards", "Stage 2+ should include repeatable equipment.", "Check repeatable equipment rewards.", "")
	var slots: Array = _array_from(rewards.get("stage_reward_slots", []))
	_expect(slots.size() == 4, "medium", stage_id, "rewards", "Stage should expose four discovery slots, got %d." % slots.size(), "Check _build_stage_reward_discovery_slots.", "")
	_expect(not _array_from(rewards.get("clear_bonus_rows", [])).is_empty(), "medium", stage_id, "rewards", "Stage should expose first-clear bonus rows.", "Check _clear_bonus_data.", "")
	_expect(not _array_from(rewards.get("perfect_bonus_rows", [])).is_empty(), "medium", stage_id, "rewards", "Stage should expose perfect-clear bonus rows.", "Check _perfect_bonus_data.", "")
	if not treasures.is_empty():
		var final_treasure := _dict_from(treasures[treasures.size() - 1])
		_expect(not final_treasure.is_empty(), "medium", stage_id, "rewards", "Final wave should carry a treasure presentation entry.", "Check treasure generation.", "")
		_expect(str(final_treasure.get("grant_kind", "")) != "random_card", "high", stage_id, "rewards", "Final treasure should not present a chance-gated random card as guaranteed.", "Use a non-chance final treasure placeholder or discovery reward.", "")


func _check_layouts(stage_layouts: Array, stage_id: String, land_id: String, location_number: int, stage_number: int) -> void:
	for layout_variant in stage_layouts:
		var layout := _dict_from(layout_variant)
		var specials: Array = _array_from(layout.get("beneficial_specials", []))
		for expected in ["potion", "bomb", "rainbow"]:
			_expect(specials.has(expected), "medium", stage_id, "gimmicks", "Core beneficial special '%s' missing from layout." % expected, "Check _ensure_core_player_specials_in_battle_config.", "")
		if land_id == QuestCampaignCatalogScript.LAND_ID_LYSIS or land_id == QuestCampaignCatalogScript.LAND_ID_TRIALS:
			_expect(specials.has("ignite"), "low", stage_id, "gimmicks", "Lysis/Trials should include ignite in beneficial specials.", "Check _beneficial_special_kinds_for_stage.", "")
		if land_id == QuestCampaignCatalogScript.LAND_ID_LYSIS and location_number >= 10:
			_expect(specials.has("holywater"), "low", stage_id, "gimmicks", "Late Lysis should include holywater.", "Check _beneficial_special_kinds_for_stage.", "")
		if land_id == QuestCampaignCatalogScript.LAND_ID_TRIALS and (location_number >= 4 or stage_number >= 4):
			_expect(specials.has("holywater"), "low", stage_id, "gimmicks", "Late Trials should include holywater.", "Check _beneficial_special_kinds_for_stage.", "")


func _commit_stage_clear_for_progression(state: Node, config: Dictionary, land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> void:
	if config.is_empty():
		return
	var stage_id := str(config.get("id", ""))
	var rewards := _dict_from(config.get("rewards", {}))
	var committed: Dictionary = state.commit_battle_victory_rewards(config, rewards, 0, 0, true, 0)
	_expect(_safe_bool(committed.get("first_clear", false)), "high", stage_id, "progression", "First victory should report first_clear.", "Check commit_battle_victory_rewards.", "")
	_expect(_safe_bool(committed.get("perfect_clear", false)), "medium", stage_id, "progression", "Perfect clear flag should survive commit.", "Check commit_battle_victory_rewards.", "")
	_expect(_safe_bool(state.is_quest_stage_cleared(stage_id)), "high", stage_id, "progression", "Stage should be marked cleared after victory.", "Check quest progress storage.", "")
	if stage_number < QuestCampaignCatalogScript.stages_per_dungeon():
		_expect(_safe_bool(state.is_quest_stage_unlocked(land_id, location_number, dungeon_index, stage_number + 1)), "high", stage_id, "progression", "Clearing stage should unlock the next stage.", "Check is_quest_stage_unlocked.", "")
	else:
		_expect(_safe_bool(state.is_quest_dungeon_completed(land_id, location_number, dungeon_index)), "high", stage_id, "progression", "Clearing boss stage should complete the dungeon.", "Check is_quest_dungeon_completed.", "")


func _check_mission_menu_ui(mission: Resource, land_id: String, location_number: int, dungeon_index: int) -> void:
	var mission_ui := MissionMenuScene.instantiate()
	root.add_child(mission_ui)
	await _drain_frames(1)
	var subtitle := "%s / %s" % [str(QuestCampaignCatalogScript.get_land(land_id).get("name", "")), str(QuestCampaignCatalogScript.get_location(land_id, location_number).get("name", ""))]
	mission_ui.call("configure_from_mission", mission, subtitle)
	await _drain_frames(2)
	_mission_ui_checks += 1
	var scope := "%s_loc%d_dun%d" % [land_id, location_number, dungeon_index + 1]
	var header := mission_ui.get_node_or_null("Screen/HeaderDungeonName") as Label
	_expect(header != null and header.text.find(str(mission.get("mission_name"))) >= 0, "medium", scope, "stage_ui", "Mission UI header should include the dungeon name.", "Check MissionMenuPrototype header breadcrumb.", "")
	var summary_en := mission_ui.get_node_or_null("Screen/DungeonCard/SummaryStaminaValue") as Label
	_expect(summary_en != null and summary_en.text.begins_with("EN "), "medium", scope, "stage_ui", "Summary stamina should be a positive EN label.", "Check summary stamina rendering.", "")
	for stage_number in range(1, QuestCampaignCatalogScript.stages_per_dungeon() + 1):
		var row := mission_ui.get_node_or_null("Screen/StageRows/StageRow%d" % stage_number) as Control
		var stage_id := QuestCampaignCatalogScript.stage_id_key(land_id, location_number, dungeon_index, stage_number)
		_expect(row != null and row.visible, "medium", stage_id, "stage_ui", "Stage row should be visible.", "Check stage row capacity/rendering.", "")
		if row == null:
			continue
		var title := row.get_node_or_null("StageTitleLabel") as Label
		var number_label := row.get_node_or_null("StageNumberLabel") as Label
		var stamina_label := row.get_node_or_null("StaminaValueLabel") as Label
		var attack_label := row.get_node_or_null("AttackButton/Label") as Label
		_expect(title != null and title.text.begins_with("%d." % stage_number), "medium", stage_id, "stage_ui", "Stage title should start with its ascending stage number.", "Check row title rendering and stage order.", "")
		_expect(number_label != null and number_label.text.find("/1 CLEAR") >= 0, "medium", stage_id, "stage_ui", "Stage progress label should show clear progress.", "Check stage clear label rendering.", "")
		_expect(stamina_label != null and stamina_label.text.begins_with("EN "), "medium", stage_id, "stage_ui", "Stage stamina label should read EN n.", "Check positive EN wording.", "")
		_expect(attack_label != null and ["ATTACK", "LOCKED"].has(attack_label.text), "medium", stage_id, "stage_ui", "Stage row action should be ATTACK or LOCKED.", "Check action-button label wiring.", "")
	root.remove_child(mission_ui)
	mission_ui.free()
	await _drain_frames(1)


func _check_land_map_ui_routes(state: Node) -> void:
	for target in TARGET_LANDS:
		var land_id := str(target.get("land_id", ""))
		var locations: Array = QuestCampaignCatalogScript.get_locations_for_land(land_id)
		for location_variant in locations:
			if location_variant is not Dictionary:
				continue
			var location := location_variant as Dictionary
			var location_number := int(location.get("number", 0))
			var marker_name := QuestCampaignCatalogScript.get_marker_for_location(land_id, location_number)
			var land_map := LandMapScene.instantiate()
			root.add_child(land_map)
			await _drain_frames(1)
			var applied := bool(land_map.call("configure_from_context", {
				"land_id": land_id,
				"selected_marker_name": marker_name,
				"location_number": location_number,
			}))
			await _drain_frames(2)
			_land_map_ui_checks += 1
			var scope := "%s_loc%d" % [land_id, location_number]
			_expect(applied, "high", scope, "map_ui", "LandMapScene should accept context for marker '%s'." % marker_name, "Check configure_from_context and marker groups.", "")
			var location_label := land_map.get_node_or_null("Screen/CurrentLocationBox/LocationNameLabel") as Label
			_expect(location_label != null and location_label.text == str(location.get("name", "")), "medium", scope, "map_ui", "LandMapScene location label mismatch.", "Check LandMapScene context application.", "")
			var dungeons: Array = location.get("dungeons", [])
			for index in range(dungeons.size()):
				var row := land_map.get_node_or_null("Screen/DungeonList/Row%d" % (index + 1)) as TextureButton
				_expect(row != null and row.visible, "medium", "%s_dun%d" % [scope, index + 1], "map_ui", "Dungeon row should be visible.", "Check LandMapScene row rendering.", "")
				if row == null:
					continue
				var dungeon_label := row.get_node_or_null("DungeonNameLabel") as Label
				var meta_label := row.get_node_or_null("MetaLabel") as Label
				var energy_label := row.get_node_or_null("EnergyLabel") as Label
				var progress_label := row.get_node_or_null("ProgressLabel") as Label
				_expect(dungeon_label != null and dungeon_label.text == "%d. %s" % [index + 1, str(dungeons[index])], "medium", "%s_dun%d" % [scope, index + 1], "map_ui", "Dungeon row name mismatch.", "Check LandMapScene dungeon row labels.", "")
				_expect(meta_label != null and meta_label.text == QuestCampaignCatalogScript.stage_count_label(), "low", "%s_dun%d" % [scope, index + 1], "map_ui", "Dungeon row stage-count label mismatch.", "Check stage count label.", "")
				_expect(energy_label != null and energy_label.text.begins_with("EN "), "low", "%s_dun%d" % [scope, index + 1], "map_ui", "Dungeon row EN range label missing.", "Check dungeon_stamina_range_label.", "")
				_expect(progress_label != null and progress_label.text.find("/6 CLEAR") >= 0, "low", "%s_dun%d" % [scope, index + 1], "map_ui", "Dungeon row progress label should include /6 CLEAR.", "Check progress label rendering.", "")
			if _should_capture_land_map(land_id, location_number):
				await _capture_viewport_png("%s_loc%d_land_map.png" % [land_id, location_number], scope)
			root.remove_child(land_map)
			land_map.free()
			await _drain_frames(1)


func _check_map_debug_routes(state: Node) -> void:
	var map := MapScene.instantiate()
	root.add_child(map)
	await _drain_frames(3)
	for target in TARGET_LANDS:
		var land_id := str(target.get("land_id", ""))
		var markers: Array = _array_from(TARGET_MARKERS.get(land_id, []))
		for marker_variant in markers:
			var marker_name := str(marker_variant)
			var ok := bool(map.call("debug_open_visual_target", "map_dungeon_panel", {
				"land_id": land_id,
				"marker_name": marker_name,
			}))
			await _drain_frames(2)
			_map_route_checks += 1
			_expect(ok, "medium", "%s:%s" % [land_id, marker_name], "map_ui", "MapScene debug route should open marker panel.", "Check marker scene names and debug route resolver.", "")
		await _capture_viewport_png("%s_world_map_routes.png" % land_id, land_id)
	root.remove_child(map)
	map.free()
	await _drain_frames(1)


func _check_map_unlock_buttons(state: Node, phase: String) -> void:
	var map := MapScene.instantiate()
	root.add_child(map)
	await _drain_frames(3)
	if map.has_method("refresh_unlock_state"):
		map.call("refresh_unlock_state")
		await _drain_frames(1)
	var lysis_button := map.get_node_or_null("Screen/LandButtons/LandButton2") as BaseButton
	var trials_button := map.get_node_or_null("Screen/LandButtons/LandButton3") as BaseButton
	if phase == "fresh":
		_expect(lysis_button != null and lysis_button.disabled, "high", "land2", "map_ui", "Fresh map should lock Lysis.", "Check MapScene unlock refresh.", "")
		_expect(trials_button != null and trials_button.disabled, "high", "land3", "map_ui", "Fresh map should lock Trials.", "Check MapScene unlock refresh.", "")
	elif phase == "after_brikeaz_preclear":
		_expect(lysis_button != null and not lysis_button.disabled, "high", "land2", "map_ui", "Map button for Lysis should unlock after Brikeaz clear.", "Check MapScene land button state.", "")
		_expect(trials_button != null and trials_button.disabled, "high", "land3", "map_ui", "Map button for Trials should remain locked before Lysis clear.", "Check MapScene land button state.", "")
	elif phase == "after_lysis_clear":
		_expect(trials_button != null and not trials_button.disabled, "high", "land3", "map_ui", "Map button for Trials should unlock after Lysis clear.", "Check MapScene land button state.", "")
	await _capture_viewport_png("map_unlock_%s.png" % phase, "map_unlock_%s" % phase)
	root.remove_child(map)
	map.free()
	await _drain_frames(1)


func _check_fresh_lock_rules(state: Node) -> void:
	state.player_profile["debug_tools_enabled"] = false
	state.player_profile["level"] = 99
	_expect(not _safe_bool(state.is_quest_land_unlocked(QuestCampaignCatalogScript.LAND_ID_LYSIS)), "high", "land2", "progression", "Account level alone should not unlock Lysis.", "Check GameState land unlock rule.", "")
	_expect(not _safe_bool(state.is_quest_land_unlocked(QuestCampaignCatalogScript.LAND_ID_TRIALS)), "high", "land3", "progression", "Account level alone should not unlock Trials.", "Check GameState land unlock rule.", "")
	state.player_profile["level"] = 1


func _check_final_difficulty_relationship() -> void:
	var lysis_final := int(_final_power_by_land.get(QuestCampaignCatalogScript.LAND_ID_LYSIS, 0))
	var trials_final := int(_final_power_by_land.get(QuestCampaignCatalogScript.LAND_ID_TRIALS, 0))
	_expect(lysis_final > 0 and trials_final > 0, "high", "difficulty", "difficulty", "Final difficulty samples should be recorded for Lysis and Trials.", "Check review loop final-power tracking.", "")
	_expect(trials_final > lysis_final, "high", "land3", "difficulty", "Final Trials boss should scale above final Lysis boss (%d <= %d)." % [trials_final, lysis_final], "Check land difficulty base and multipliers.", "")


func _preclear_land(state: Node, land_id: String) -> void:
	var locations := QuestCampaignCatalogScript.get_locations_for_land(land_id)
	for location_variant in locations:
		if location_variant is not Dictionary:
			continue
		var location := location_variant as Dictionary
		var dungeons: Array = location.get("dungeons", [])
		for dungeon_index in range(dungeons.size()):
			for stage_number in range(1, QuestCampaignCatalogScript.stages_per_dungeon() + 1):
				state.record_quest_stage_clear(land_id, int(location.get("number", 0)), dungeon_index, stage_number)


func _is_generated_stage(stage_id: String, stages: Array) -> bool:
	for wave_variant in stages:
		for enemy_variant in _array_from(wave_variant):
			var enemy := _dict_from(enemy_variant)
			if _safe_bool(enemy.get("recovered_encounter", false)) or str(enemy.get("source_mode", "")) != "":
				return false
	var override := _wiki_override_for_stage(stage_id)
	return override.is_empty()


func _wiki_override_for_stage(stage_id: String) -> Dictionary:
	var raw_text := FileAccess.get_file_as_string(QuestCampaignCatalogScript.WIKI_STAGE_OVERRIDES_PATH) if FileAccess.file_exists(QuestCampaignCatalogScript.WIKI_STAGE_OVERRIDES_PATH) else ""
	if raw_text.strip_edges() == "":
		return {}
	var parsed: Variant = JSON.parse_string(raw_text)
	if parsed is not Dictionary:
		return {}
	var overrides: Variant = (parsed as Dictionary).get("overrides", {})
	if overrides is not Dictionary:
		return {}
	return ((overrides as Dictionary).get(stage_id, {}) as Dictionary).duplicate(true) if (overrides as Dictionary).get(stage_id, {}) is Dictionary else {}


func _has_reward_row(rows: Array, grant_kind: String, profile_key: String) -> bool:
	for row_variant in rows:
		var row := _dict_from(row_variant)
		if str(row.get("grant_kind", "")) != grant_kind:
			continue
		if profile_key != "" and str(row.get("profile_key", "")) != profile_key:
			continue
		return true
	return false


func _gimmick_summary(stage_layouts: Array) -> String:
	var labels: Array[String] = []
	for layout_variant in stage_layouts:
		var layout := _dict_from(layout_variant)
		for gimmick_variant in _array_from(layout.get("gimmicks", [])):
			var gimmick := _dict_from(gimmick_variant)
			var label := str(gimmick.get("label", ""))
			if label != "" and not labels.has(label):
				labels.append(label)
	return ", ".join(labels)


func _track_min_max(min_dict: Dictionary, max_dict: Dictionary, key: String, value: int) -> void:
	if value <= 0:
		return
	if not min_dict.has(key) or value < int(min_dict[key]):
		min_dict[key] = value
	if not max_dict.has(key) or value > int(max_dict[key]):
		max_dict[key] = value


func _should_capture_stage(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> bool:
	if stage_number != QuestCampaignCatalogScript.boss_stage_number():
		return false
	if dungeon_index != 5:
		return false
	return location_number in [1, 5, 9, 13] if land_id == QuestCampaignCatalogScript.LAND_ID_LYSIS else true


func _should_capture_land_map(land_id: String, location_number: int) -> bool:
	return location_number in [1, 5, 9, 13] if land_id == QuestCampaignCatalogScript.LAND_ID_LYSIS else true


func _capture_viewport_png(file_name: String, scope: String) -> String:
	if _is_headless_display():
		return "headless_capture_skipped:%s" % file_name
	await RenderingServer.frame_post_draw
	await process_frame
	var texture := root.get_texture()
	if texture == null:
		_issue("low", scope, "screenshot", "Viewport texture was unavailable for capture.", "Run the capture with a rendering display driver.", "")
		return ""
	var image := texture.get_image()
	if image == null:
		_issue("low", scope, "screenshot", "Viewport image was unavailable for capture.", "Run the capture with a rendering display driver.", "")
		return ""
	var validation := _validate_image(image)
	var path := _path_join(SCREENSHOT_DIR, file_name)
	var absolute := ProjectSettings.globalize_path(path)
	if image.save_png(absolute) != OK:
		_issue("low", scope, "screenshot", "Unable to write screenshot %s." % absolute, "Check artifact folder permissions.", "")
		return ""
	if validation != "":
		_issue("low", scope, "screenshot", "%s for %s." % [validation, file_name], "Review capture driver or scene rendering.", absolute)
	_screenshots.append({"scope": scope, "path": absolute, "validation": validation})
	return absolute


func _is_headless_display() -> bool:
	return DisplayServer.get_name().to_lower() == "headless"


func _validate_image(image: Image) -> String:
	if image.get_width() != VIEWPORT_SIZE.x or image.get_height() != VIEWPORT_SIZE.y:
		return "Captured image size was %dx%d instead of %dx%d" % [image.get_width(), image.get_height(), VIEWPORT_SIZE.x, VIEWPORT_SIZE.y]
	var sample_step := 32
	var first := image.get_pixel(0, 0)
	var varied := false
	for y in range(0, image.get_height(), sample_step):
		for x in range(0, image.get_width(), sample_step):
			if _color_delta(image.get_pixel(x, y), first) > 0.04:
				varied = true
				break
		if varied:
			break
	return "" if varied else "Captured image appears blank"


func _write_outputs() -> void:
	_summary = {
		"target": "map2 land2 Lysis + map3 land3 Trials full mission once-over",
		"stage_count": _stage_count,
		"expected_stage_count": 648,
		"battle_scene_launches": _battle_launch_count,
		"boss_stages": _boss_stage_count,
		"mission_ui_checks": _mission_ui_checks,
		"land_map_ui_checks": _land_map_ui_checks,
		"map_route_checks": _map_route_checks,
		"issues": _issues.duplicate(true),
		"screenshots": _screenshots.duplicate(true),
		"generated_current_not_og_confirmed_count": _generated_rows.size(),
		"power_ranges": _range_summary(_min_power_by_land, _max_power_by_land),
		"exp_ranges": _range_summary(_min_exp_by_land, _max_exp_by_land),
		"gold_ranges": _range_summary(_min_gold_by_land, _max_gold_by_land),
		"final_power_by_land": _final_power_by_land.duplicate(true),
		"truth_boundary": "IDA confirms questInfo payload shape, monster[], and boss/stage metadata parsing, but land2/land3 exact static OG monster tables are not confirmed by IDA. Rows marked generated_current_not_og_confirmed are current remake-generated content unless separate recovered evidence exists.",
	}
	_write_text(MATRIX_PATH, _matrix_csv())
	_write_text(SUMMARY_PATH, JSON.stringify(_summary, "\t"))
	_write_text(GENERATED_NOT_OG_PATH, _generated_not_og_text())


func _matrix_csv() -> String:
	var headers := [
		"land_id",
		"land_name",
		"location_number",
		"location_name",
		"dungeon_number",
		"dungeon_name",
		"stage_number",
		"stage_id",
		"source_status",
		"wave_count",
		"enemy_count",
		"unique_monster_ids",
		"boss_id",
		"boss_name",
		"background_path",
		"recommended_power",
		"repeat_exp",
		"repeat_gold",
		"gimmicks",
		"result",
		"issue_count",
		"evidence",
	]
	var lines: Array[String] = [",".join(headers)]
	for row in _matrix_rows:
		var cells: Array[String] = []
		for header in headers:
			cells.append(_csv_cell(row.get(header, "")))
		lines.append(",".join(cells))
	return "\n".join(lines) + "\n"


func _generated_not_og_text() -> String:
	var lines: Array[String] = [
		"Current generated content, not OG-confirmed",
		"",
		"IDA confirms the client parser shape for questInfo/monster[] payloads, not a full static exact monster table for land2/land3.",
		"These rows are generated by the current remake catalog unless external recovered payloads/screenshots are later attached.",
		"",
		"count=%d" % _generated_rows.size(),
	]
	for row in _generated_rows:
		lines.append("%s | %s > %s > %s stage %d | monsters=%s | boss=%s %s | bg=%s" % [
			str(row.get("stage_id", "")),
			str(row.get("land_name", "")),
			str(row.get("location_name", "")),
			str(row.get("dungeon_name", "")),
			int(row.get("stage_number", 0)),
			str(row.get("unique_monster_ids", "")),
			str(row.get("boss_id", "")),
			str(row.get("boss_name", "")),
			str(row.get("background_path", "")),
		])
	return "\n".join(lines) + "\n"


func _write_text(path: String, text: String) -> void:
	var absolute := ProjectSettings.globalize_path(path)
	var file := FileAccess.open(absolute, FileAccess.WRITE)
	if file == null:
		_issue("blocker", path, "artifacts", "Unable to write artifact %s." % absolute, "Check artifact path.", "")
		return
	file.store_string(text)
	file.close()


func _range_summary(min_dict: Dictionary, max_dict: Dictionary) -> Dictionary:
	var result := {}
	for key in max_dict.keys():
		result[str(key)] = {
			"min": int(min_dict.get(key, 0)),
			"max": int(max_dict.get(key, 0)),
		}
	return result


func _csv_cell(value: Variant) -> String:
	var text := str(value)
	text = text.replace("\"", "\"\"")
	if text.find(",") >= 0 or text.find("\"") >= 0 or text.find("\n") >= 0:
		return "\"%s\"" % text
	return text


func _join_ints(values: Array[int]) -> String:
	var parts: Array[String] = []
	for value in values:
		parts.append(str(value))
	return "|".join(parts)


func _slug(value: String) -> String:
	var result := value.strip_edges().to_lower()
	for token in [" ", ".", "'", "#", "/", "\\", ":", ";", ",", "(", ")"]:
		result = result.replace(token, "_")
	while result.find("__") >= 0:
		result = result.replace("__", "_")
	while result.begins_with("_"):
		result = result.trim_prefix("_")
	while result.ends_with("_"):
		result = result.trim_suffix("_")
	return result


func _color_delta(a: Color, b: Color) -> float:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) + absf(a.a - b.a)


func _expect(condition: bool, severity: String, scope: String, category: String, message: String, recommendation: String, evidence: String = "") -> void:
	if condition:
		return
	_issue(severity, scope, category, message, recommendation, evidence)


func _issue(severity: String, scope: String, category: String, message: String, recommendation: String, evidence: String) -> void:
	var key := "%s|%s|%s|%s" % [severity, scope, category, message]
	for issue in _issues:
		if str(issue.get("key", "")) == key:
			return
	_issues.append({
		"key": key,
		"severity": severity,
		"scope": scope,
		"stage_id": scope,
		"category": category,
		"message": message,
		"recommendation": recommendation,
		"evidence": evidence,
	})


func _issue_count_at_or_above(severity: String) -> int:
	var rank := {"blocker": 4, "high": 3, "medium": 2, "low": 1}
	var threshold := int(rank.get(severity, 0))
	var count := 0
	for issue in _issues:
		if int(rank.get(str(issue.get("severity", "")), 0)) >= threshold:
			count += 1
	return count


func _create_clean_state() -> Node:
	await _dispose_existing_game_state()
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta("codex_disable_persistence", true)
	root.add_child(state)
	await _drain_frames(2)
	if state.has_method("reset_session_from_seed"):
		state.reset_session_from_seed()
		await _drain_frames(2)
	state.set_meta("codex_disable_persistence", true)
	return state


func _dispose_existing_game_state() -> void:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.queue_free()
		await _drain_frames(2)


func _dispose_game_state(state: Node) -> void:
	if state != null and is_instance_valid(state):
		state.queue_free()
		await _drain_frames(2)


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
			return not ["", "0", "false", "no", "off", "null"].has(lowered)
		_:
			return value != null


func _drain_frames(count: int) -> void:
	for _index in range(maxi(count, 0)):
		await process_frame


func _configure_window() -> void:
	DisplayServer.window_set_size(VIEWPORT_SIZE)
	root.size = VIEWPORT_SIZE
	root.title = "Mission Map 2/3 Full Review"


func _prepare_artifact_dirs() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ARTIFACT_DIR))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SCREENSHOT_DIR))


func _path_join(base: String, child: String) -> String:
	return "%s/%s" % [base.trim_suffix("/"), child.trim_prefix("/")]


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
		_remove_if_exists(SAVE_PATH)
	if _had_backup:
		_write_bytes(BACKUP_PATH, _backup_bytes)
	else:
		_remove_if_exists(BACKUP_PATH)


func _write_bytes(path: String, bytes: PackedByteArray) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return
	file.store_buffer(bytes)
	file.close()


func _remove_if_exists(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
