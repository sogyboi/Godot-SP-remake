extends SceneTree

const BattleScene := preload("res://scenes/battlescene.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")
const QuestCampaignCatalogScript := preload("res://scripts/quest_campaign_catalog.gd")

const SAVE_PATH := "user://player_state.json"
const BACKUP_PATH := "user://player_state.backup.json"
const LAND_ID := "land1"
const LOCATION_NUMBER := 1

var _failures: Array[String] = []
var _warnings: Array[String] = []
var _had_save := false
var _had_backup := false
var _save_bytes := PackedByteArray()
var _backup_bytes := PackedByteArray()

var _stage_count := 0
var _battle_launch_count := 0
var _boss_stage_count := 0
var _starter_power := 0
var _min_recommended_power := 2147483647
var _max_recommended_power := 0
var _min_repeat_exp := 2147483647
var _max_repeat_exp := 0
var _min_guaranteed_gold := 2147483647
var _max_guaranteed_gold := 0
var _card_treasure_placeholder_count := 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_capture_original_files()
	var state := await _create_clean_state()
	await _check_full_normal_forest_map(state)
	await _dispose_game_state(state)
	await _drain_frames(4)
	_restore_original_files()
	await _drain_frames(2)

	for warning in _warnings:
		print("FIRST_MAP_REVIEW_WARN|%s" % warning)
	print("FIRST_MAP_REVIEW_SUMMARY|dungeons=%d|stages=%d|battle_scene_launches=%d|boss_stages=%d|starter_power=%d|recommended_power=%d-%d|repeat_exp=%d-%d|guaranteed_gold=%d-%d|card_treasure_placeholders=%d" % [
		QuestCampaignCatalogScript.get_location(LAND_ID, LOCATION_NUMBER).get("dungeons", []).size(),
		_stage_count,
		_battle_launch_count,
		_boss_stage_count,
		_starter_power,
		_min_recommended_power if _min_recommended_power < 2147483647 else 0,
		_max_recommended_power,
		_min_repeat_exp if _min_repeat_exp < 2147483647 else 0,
		_max_repeat_exp,
		_min_guaranteed_gold if _min_guaranteed_gold < 2147483647 else 0,
		_max_guaranteed_gold,
		_card_treasure_placeholder_count,
	])

	if _failures.is_empty():
		print("FIRST_MAP_COMBAT_REVIEW_PROBE_OK")
		quit(0)
		return

	for failure in _failures:
		push_error(failure)
	print("FIRST_MAP_COMBAT_REVIEW_PROBE_FAIL")
	quit(1)


func _check_full_normal_forest_map(state: Node) -> void:
	var location := QuestCampaignCatalogScript.get_location(LAND_ID, LOCATION_NUMBER)
	if location.is_empty():
		_fail("Normal Forest location did not resolve.")
		return
	_expect(str(location.get("name", "")) == "1. Normal Forest", "Location 1 should be 1. Normal Forest.")
	var dungeons: Array = _array_from(location.get("dungeons", []))
	_expect(dungeons.size() == 6, "Normal Forest should expose 6 dungeons, got %d." % dungeons.size())
	var expected_stage_count := QuestCampaignCatalogScript.stages_per_dungeon()
	_expect(expected_stage_count == 6, "Normal Forest should use 6 stages per dungeon, got %d." % expected_stage_count)
	_starter_power = _party_power_from_state(state)

	for dungeon_index in range(dungeons.size()):
		var mission = QuestCampaignCatalogScript.build_mission(LAND_ID, LOCATION_NUMBER, dungeon_index, true)
		if mission == null:
			_fail("Dungeon %d mission did not build." % (dungeon_index + 1))
			continue
		_expect(str(mission.mission_name) == str(dungeons[dungeon_index]), "Dungeon %d mission name mismatch." % (dungeon_index + 1))
		_expect(mission.stage_entries.size() == expected_stage_count, "Dungeon %d should expose %d stage entries, got %d." % [dungeon_index + 1, expected_stage_count, mission.stage_entries.size()])
		_expect(mission.repeatable_reward_rows.size() >= 2, "Dungeon %d should expose repeatable reward rows." % (dungeon_index + 1))

		for stage_number in range(1, expected_stage_count + 1):
			var config: Dictionary = QuestCampaignCatalogScript.build_battle_config(LAND_ID, LOCATION_NUMBER, dungeon_index, stage_number, true)
			await _check_stage_config_and_handoff(state, config, dungeon_index, stage_number)
			_commit_stage_clear_for_progression(state, config, dungeon_index, stage_number)

		_expect(state.is_quest_dungeon_completed(LAND_ID, LOCATION_NUMBER, dungeon_index), "Dungeon %d should be completed after stage %d." % [dungeon_index + 1, expected_stage_count])
	_expect(_battle_launch_count == 36, "Normal Forest should launch 36 battle configs, got %d." % _battle_launch_count)
	_expect(_boss_stage_count == 6, "Normal Forest should expose 6 boss stages, got %d." % _boss_stage_count)
	_expect(_card_treasure_placeholder_count == 0, "Normal Forest should not use chance-card rows as guaranteed chest placeholders.")
	_expect(_min_recommended_power >= 1200 and _max_recommended_power <= 5400 and _max_recommended_power >= 5000, "Normal Forest recommended power should land near 1200-5400, got %d-%d." % [_min_recommended_power, _max_recommended_power])


func _check_stage_config_and_handoff(state: Node, config: Dictionary, dungeon_index: int, stage_number: int) -> void:
	if config.is_empty():
		_fail("Dungeon %d stage %d returned an empty battle config." % [dungeon_index + 1, stage_number])
		return

	_stage_count += 1
	var expected_stage_id := "land1_loc1_dun%d_stage%d" % [dungeon_index + 1, stage_number]
	_expect(str(config.get("id", "")) == expected_stage_id, "Stage id mismatch for dungeon %d stage %d." % [dungeon_index + 1, stage_number])
	_expect(str(config.get("mode_tag", "")) == "quest", "%s should be tagged as quest mode." % expected_stage_id)
	_expect(str(config.get("background_path", "")) != "", "%s should have a battle background." % expected_stage_id)
	_expect(str(config.get("return_scene_path", "")) == QuestCampaignCatalogScript.QUEST_STAGE_SCENE_PATH, "%s should return to the quest stage scene." % expected_stage_id)

	var stages: Array = _array_from(config.get("stages", []))
	_expect(not stages.is_empty(), "%s should have at least one battle wave." % expected_stage_id)
	var stage_layouts: Array = _array_from(config.get("stage_layouts", []))
	_expect(stage_layouts.size() == stages.size(), "%s stage layout count should match battle waves." % expected_stage_id)
	var treasures: Array = _array_from(config.get("treasure_entries", []))
	_expect(treasures.size() == stages.size(), "%s treasure entries should match battle waves." % expected_stage_id)

	var boss_index := int(config.get("boss_stage_index", -1))
	if stage_number == QuestCampaignCatalogScript.boss_stage_number():
		_boss_stage_count += 1
		_expect(boss_index >= 0, "%s should point at a boss wave." % expected_stage_id)
		_expect(boss_index == stages.size() - 1, "%s boss wave should be the final wave." % expected_stage_id)
	else:
		_expect(boss_index == -1, "%s should not point at a boss wave." % expected_stage_id)

	var rewards: Dictionary = _dict_from(config.get("rewards", {}))
	_check_rewards(rewards, treasures, expected_stage_id, stage_number)
	_check_balance_shape(config, stages, stage_layouts, expected_stage_id)

	state.set_pending_battle_config(config)
	var battle := BattleScene.instantiate()
	root.add_child(battle)
	await process_frame
	await process_frame

	var battle_stages: Array = _array_from(battle.get("battle_stages"))
	_expect(battle_stages.size() == stages.size(), "BattleScene %s should consume %d waves, got %d." % [expected_stage_id, stages.size(), battle_stages.size()])
	_expect(str(battle.get("battle_background_path")) == str(config.get("background_path", "")), "BattleScene %s background handoff mismatch." % expected_stage_id)
	_expect(int(battle.get("boss_stage_index")) == boss_index, "BattleScene %s boss index handoff mismatch." % expected_stage_id)
	_expect(int(battle.get("reward_exp_override")) == int(rewards.get("exp_repeat", rewards.get("exp", -1))), "BattleScene %s EXP override mismatch." % expected_stage_id)
	_expect(int(battle.get("reward_gold_override")) == int(rewards.get("gold_repeat", rewards.get("gold", -1))), "BattleScene %s gold override mismatch." % expected_stage_id)
	_expect(battle.get("end_screen_root") != null, "BattleScene %s should resolve the end-screen UI root." % expected_stage_id)
	var reward_sequence: Node = battle.call("_ensure_end_screen_reward_sequence")
	_expect(reward_sequence != null and is_instance_valid(reward_sequence), "BattleScene %s should create the reward reveal UI." % expected_stage_id)
	_battle_launch_count += 1

	root.remove_child(battle)
	battle.free()
	await _drain_frames(2)


func _check_rewards(rewards: Dictionary, treasures: Array, stage_id: String, stage_number: int) -> void:
	_expect(not rewards.is_empty(), "%s should have a reward bundle." % stage_id)
	var repeat_exp := int(rewards.get("exp_repeat", rewards.get("exp", 0)))
	_expect(repeat_exp > 0, "%s should have positive repeat EXP." % stage_id)
	_min_repeat_exp = mini(_min_repeat_exp, repeat_exp)
	_max_repeat_exp = maxi(_max_repeat_exp, repeat_exp)
	var base_gold := int(rewards.get("gold_repeat", rewards.get("gold", 0)))
	_expect(base_gold > 0, "%s should have positive battle gold." % stage_id)

	var rows: Array = _array_from(rewards.get("repeatable_rows", []))
	var repeat_gold := _profile_counter_amount(rows, "gold")
	_expect(repeat_gold == 0, "%s should not include repeatable gold rows; base gold is the Normal Forest gold channel." % stage_id)
	_expect(_has_reward_row(rows, "random_card", ""), "%s should include a repeatable card-drop row." % stage_id)
	var card_row := _reward_row(rows, "random_card", "")
	_expect(str(card_row.get("label", "")).begins_with("Possible Card Drop"), "%s card-drop row should be labeled as chance-based." % stage_id)
	if stage_number >= 2:
		_expect(_has_reward_row(rows, "random_equipment", ""), "%s should include stage 2+ repeatable equipment." % stage_id)
	_min_guaranteed_gold = mini(_min_guaranteed_gold, base_gold)
	_max_guaranteed_gold = maxi(_max_guaranteed_gold, base_gold)

	var slots: Array = _array_from(rewards.get("stage_reward_slots", []))
	_expect(slots.size() == 4, "%s should expose four discovery slots." % stage_id)
	_expect(not _array_from(rewards.get("clear_bonus_rows", [])).is_empty(), "%s should expose first-clear bonus rows." % stage_id)
	_expect(not _array_from(rewards.get("perfect_bonus_rows", [])).is_empty(), "%s should expose perfect-clear bonus rows." % stage_id)

	if not treasures.is_empty():
		var final_treasure: Dictionary = _dict_from(treasures[treasures.size() - 1])
		_expect(not final_treasure.is_empty(), "%s final wave should carry a treasure presentation entry." % stage_id)
		if str(final_treasure.get("grant_kind", "")) == "random_card":
			_card_treasure_placeholder_count += 1
			_fail("%s final treasure should not present a chance-gated card drop as guaranteed." % stage_id)


func _check_balance_shape(config: Dictionary, stages: Array, stage_layouts: Array, stage_id: String) -> void:
	var recommended := int(config.get("recommended_party_power", 0))
	_expect(recommended > 0, "%s should have recommended party power." % stage_id)
	_expect(recommended >= 1200, "%s recommended party power should use wave pressure, got %d." % [stage_id, recommended])
	_min_recommended_power = mini(_min_recommended_power, recommended)
	_max_recommended_power = maxi(_max_recommended_power, recommended)
	var max_wave_damage := 0
	var max_enemy_hp := 0
	for wave_variant in stages:
		var wave_damage := 0
		for enemy_variant in _array_from(wave_variant):
			var enemy := _dict_from(enemy_variant)
			wave_damage += maxi(int(enemy.get("damage", 0)), 0)
			max_enemy_hp = maxi(max_enemy_hp, maxi(int(enemy.get("max_health", 0)), 0))
		max_wave_damage = maxi(max_wave_damage, wave_damage)
	if max_wave_damage > 0 and _starter_power > 0 and max_wave_damage > _starter_power:
		_fail("Enemy burst should not exceed starter baseline after Normal Forest tuning: %s max_wave_damage=%d starter_power=%d max_enemy_hp=%d." % [stage_id, max_wave_damage, _starter_power, max_enemy_hp])
	for layout_variant in stage_layouts:
		var layout := _dict_from(layout_variant)
		var specials: Array = _array_from(layout.get("beneficial_specials", []))
		_expect(specials.has("potion") and specials.has("bomb") and specials.has("rainbow"), "%s should preserve core beneficial specials." % stage_id)


func _commit_stage_clear_for_progression(state: Node, config: Dictionary, dungeon_index: int, stage_number: int) -> void:
	if config.is_empty():
		return
	var rewards: Dictionary = _dict_from(config.get("rewards", {}))
	var stage_id := str(config.get("id", ""))
	var profile_before: Dictionary = state.get_player_profile_snapshot()
	var repeat_rows: Array = _array_from(rewards.get("repeatable_rows", []))
	var expected_gold := int(rewards.get("gold_first_clear", rewards.get("gold", 0)))
	var expected_first_clear_gems := _profile_counter_amount(_array_from(rewards.get("clear_bonus_rows", [])), "gems")
	var expected_perfect_wine := _profile_counter_amount(_array_from(rewards.get("perfect_bonus_rows", [])), "wine")

	var committed: Dictionary = state.commit_battle_victory_rewards(config, rewards, 0, 0, true, 0)
	_expect(bool(committed.get("first_clear", false)), "%s first victory should report first_clear." % stage_id)
	_expect(bool(committed.get("perfect_clear", false)), "%s first victory should preserve perfect_clear." % stage_id)
	_expect(bool(committed.get("perfect_clear_this_run", false)), "%s first victory should report perfect_clear_this_run." % stage_id)
	_expect(bool(committed.get("perfect_bonus_awarded", false)), "%s first perfect should award the one-time perfect bonus." % stage_id)
	_expect(state.is_quest_stage_cleared(stage_id), "%s should be marked cleared after victory." % stage_id)
	_expect(state.is_quest_stage_perfect(stage_id), "%s should be marked perfect after victory." % stage_id)
	if stage_number < QuestCampaignCatalogScript.stages_per_dungeon():
		_expect(state.is_quest_stage_unlocked(LAND_ID, LOCATION_NUMBER, dungeon_index, stage_number + 1), "%s should unlock the next stage." % stage_id)

	var profile_after: Dictionary = state.get_player_profile_snapshot()
	_expect(int(profile_after.get("gold", 0)) == int(profile_before.get("gold", 0)) + expected_gold, "%s guaranteed gold did not apply as configured." % stage_id)
	_expect(int(profile_after.get("gems", 0)) == int(profile_before.get("gems", 0)) + expected_first_clear_gems, "%s first-clear gems did not apply." % stage_id)
	_expect(int(profile_after.get("wine", 0)) >= int(profile_before.get("wine", 0)) + expected_perfect_wine, "%s perfect-clear wine did not apply." % stage_id)

	if dungeon_index == 0 and stage_number == 1:
		var repeat_committed: Dictionary = state.commit_battle_victory_rewards(config, rewards, 0, 0, true, 0)
		_expect(not bool(repeat_committed.get("first_clear", true)), "%s repeat perfect should not report first_clear." % stage_id)
		_expect(bool(repeat_committed.get("perfect_clear_this_run", false)), "%s repeat perfect should still report perfect_clear_this_run." % stage_id)
		_expect(not bool(repeat_committed.get("perfect_bonus_awarded", true)), "%s repeat perfect should not award perfect_bonus_rows." % stage_id)
		_expect(_profile_counter_amount(_array_from(repeat_committed.get("granted_rewards", [])), "wine", "perfect_bonus") == 0, "%s repeat perfect should not include a perfect_bonus wine row." % stage_id)


func _party_power_from_state(state: Node) -> int:
	if state == null or not state.has_method("get_active_party_battle_payload"):
		return 0
	var payload: Dictionary = state.get_active_party_battle_payload()
	var cards: Array = _array_from(payload.get("cards", []))
	var has_valid_card := false
	for card_variant in cards:
		if card_variant is Dictionary and not (card_variant as Dictionary).is_empty():
			has_valid_card = true
			break
	if not has_valid_card:
		return 0
	var attacks: Dictionary = _dict_from(payload.get("attacks", {}))
	return maxi(int(payload.get("max_health", 0)), 0) + maxi(int(attacks.get("red", 0)), 0) + maxi(int(attacks.get("blue", 0)), 0) + maxi(int(attacks.get("green", 0)), 0) + maxi(int(attacks.get("yellow", 0)), 0)


func _has_reward_row(rows: Array, grant_kind: String, profile_key: String) -> bool:
	return not _reward_row(rows, grant_kind, profile_key).is_empty()


func _reward_row(rows: Array, grant_kind: String, profile_key: String) -> Dictionary:
	for row_variant in rows:
		var row := _dict_from(row_variant)
		if row.is_empty():
			continue
		if str(row.get("grant_kind", "")) != grant_kind:
			continue
		if profile_key != "" and str(row.get("profile_key", "")) != profile_key:
			continue
		return row
	return {}


func _profile_counter_amount(rows: Array, profile_key: String, source: String = "") -> int:
	var total := 0
	for row_variant in rows:
		var row := _dict_from(row_variant)
		if source != "" and str(row.get("source", "")) != source:
			continue
		if str(row.get("grant_kind", "")) == "profile_counter" and str(row.get("profile_key", "")) == profile_key:
			total += int(row.get("amount", 0))
	return total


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
		await _drain_frames(3)


func _drain_frames(count: int) -> void:
	for _index in range(maxi(count, 0)):
		await process_frame


func _array_from(value: Variant) -> Array:
	return (value as Array) if value is Array else []


func _dict_from(value: Variant) -> Dictionary:
	return (value as Dictionary) if value is Dictionary else {}


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_fail(message)


func _fail(message: String) -> void:
	if _failures.has(message):
		return
	_failures.append(message)


func _warn_once(message: String) -> void:
	if _warnings.has(message):
		return
	_warnings.append(message)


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
		_fail("Unable to restore %s." % path)
		return
	file.store_buffer(bytes)
	file.close()


func _remove_if_exists(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var err := DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if err != OK:
		_fail("Unable to remove temporary %s (err=%d)." % [path, err])
