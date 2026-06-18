extends SceneTree

const BattleScene := preload("res://scenes/battlescene.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")
const QuestCampaignCatalogScript := preload("res://scripts/quest_campaign_catalog.gd")

const SAVE_PATH := "user://player_state.json"
const BACKUP_PATH := "user://player_state.backup.json"
const LAND_ID := "land1"
const LOCATION_NUMBER := 1
const DUNGEON_INDEX := 0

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
	await _check_mission_runtime(state)
	await _dispose_game_state(state)
	_restore_original_files()

	if _failures.is_empty():
		print("NORMAL_FOREST_MISSION_FLOW_SMOKE_OK")
		quit(0)
		return

	for failure in _failures:
		push_error(failure)
	quit(1)


func _check_mission_runtime(state: Node) -> void:
	var expected_stage_count: int = QuestCampaignCatalogScript.stages_per_dungeon()
	var mission = QuestCampaignCatalogScript.build_mission(LAND_ID, LOCATION_NUMBER, DUNGEON_INDEX, true)
	if mission == null:
		_fail("Normal Forest mission did not build.")
		return
	_expect(str(mission.mission_name) == "Windy Forest", "Normal Forest first dungeon should be Windy Forest.")
	_expect(mission.stage_entries.size() == expected_stage_count, "Windy Forest should expose %d stages, got %d." % [expected_stage_count, mission.stage_entries.size()])
	_expect(mission.repeatable_reward_rows.size() >= 2, "Windy Forest mission should expose repeatable reward rows.")
	_expect(state.is_quest_stage_unlocked(LAND_ID, LOCATION_NUMBER, DUNGEON_INDEX, 1), "Stage 1 should be unlocked at starter progress.")

	for stage_number in range(1, expected_stage_count + 1):
		var config: Dictionary = QuestCampaignCatalogScript.build_battle_config(LAND_ID, LOCATION_NUMBER, DUNGEON_INDEX, stage_number, true)
		await _check_stage_config_and_battle_scene(state, config, stage_number)
		_commit_and_check_stage_clear(state, config, stage_number)

	_expect(state.is_quest_dungeon_completed(LAND_ID, LOCATION_NUMBER, DUNGEON_INDEX), "Windy Forest dungeon should be completed after stage %d." % expected_stage_count)
	_check_quest_entry_spend(state)


func _check_stage_config_and_battle_scene(state: Node, config: Dictionary, stage_number: int) -> void:
	if config.is_empty():
		_fail("Stage %d returned an empty battle config." % stage_number)
		return
	var expected_stage_id := "land1_loc1_dun1_stage%d" % stage_number
	_expect(str(config.get("id", "")) == expected_stage_id, "Stage %d config id mismatch: %s." % [stage_number, str(config.get("id", ""))])
	_expect(str(config.get("mode_tag", "")) == "quest", "Stage %d should be tagged as quest mode." % stage_number)
	_expect(str(config.get("background_path", "")) != "", "Stage %d should have a battle background." % stage_number)
	var stages: Array = _array_from(config.get("stages", []))
	_expect(not stages.is_empty(), "Stage %d should have at least one battle wave." % stage_number)
	if stage_number == QuestCampaignCatalogScript.boss_stage_number():
		_expect(int(config.get("boss_stage_index", -1)) >= 0, "Boss stage should point at a boss wave.")
	else:
		_expect(int(config.get("boss_stage_index", -1)) == -1, "Non-boss stage %d should not point at a boss wave." % stage_number)

	var rewards: Dictionary = _dict_from(config.get("rewards", {}))
	_check_reward_bundle(rewards, stage_number)
	var treasures: Array = _array_from(config.get("treasure_entries", []))
	_expect(treasures.size() == stages.size(), "Stage %d treasure entries should match wave count." % stage_number)
	if not treasures.is_empty():
		var final_treasure: Dictionary = _dict_from(treasures[treasures.size() - 1])
		_expect(not final_treasure.is_empty(), "Stage %d final wave should carry a treasure entry." % stage_number)
		_expect(int(final_treasure.get("type", 0)) > 0, "Stage %d final treasure should have a valid OG type." % stage_number)

	state.set_pending_battle_config(config)
	var battle := BattleScene.instantiate()
	root.add_child(battle)
	await process_frame
	await process_frame

	var battle_stages: Array = battle.get("battle_stages")
	_expect(battle_stages.size() == stages.size(), "BattleScene stage %d should consume %d waves, got %d." % [stage_number, stages.size(), battle_stages.size()])
	_expect(str(battle.get("battle_background_path")) == str(config.get("background_path", "")), "BattleScene stage %d background handoff mismatch." % stage_number)
	_expect(int(battle.get("reward_exp_override")) == int(rewards.get("exp_repeat", rewards.get("exp", -1))), "BattleScene stage %d exp override mismatch." % stage_number)
	_expect(int(battle.get("reward_gold_override")) == int(rewards.get("gold_repeat", rewards.get("gold", -1))), "BattleScene stage %d gold override mismatch." % stage_number)
	_expect(battle.get("end_screen_root") != null, "BattleScene stage %d should resolve the victory/defeat end-screen UI root." % stage_number)
	var reward_sequence: Node = battle.call("_ensure_end_screen_reward_sequence")
	_expect(reward_sequence != null and is_instance_valid(reward_sequence), "BattleScene stage %d should be able to create the reward sequence UI." % stage_number)

	battle.queue_free()
	await process_frame


func _check_reward_bundle(rewards: Dictionary, stage_number: int) -> void:
	_expect(not rewards.is_empty(), "Stage %d should have a reward bundle." % stage_number)
	_expect(int(rewards.get("gold", 0)) > 0, "Stage %d should have configured gold." % stage_number)
	_expect(int(rewards.get("exp_repeat", rewards.get("exp", 0))) > 0, "Stage %d should have configured EXP." % stage_number)
	var rows: Array = _array_from(rewards.get("repeatable_rows", []))
	_expect(not _has_reward_row(rows, "profile_counter", "gold"), "Stage %d should use base battle gold instead of a repeatable gold row." % stage_number)
	_expect(_has_reward_row(rows, "random_card", ""), "Stage %d should have repeatable card-drop row." % stage_number)
	var card_row := _reward_row(rows, "random_card", "")
	_expect(str(card_row.get("label", "")).begins_with("Possible Card Drop"), "Stage %d card-drop row should expose chance copy." % stage_number)
	if stage_number >= 2:
		_expect(_has_reward_row(rows, "random_equipment", ""), "Stage %d should have repeatable equipment row." % stage_number)
	var stage_slots: Array = _array_from(rewards.get("stage_reward_slots", []))
	_expect(stage_slots.size() == 4, "Stage %d should expose four stage discovery slots, got %d." % [stage_number, stage_slots.size()])
	_expect(not _array_from(rewards.get("clear_bonus_rows", [])).is_empty(), "Stage %d should expose first-clear bonus rows." % stage_number)
	_expect(not _array_from(rewards.get("perfect_bonus_rows", [])).is_empty(), "Stage %d should expose perfect-clear bonus rows." % stage_number)


func _commit_and_check_stage_clear(state: Node, config: Dictionary, stage_number: int) -> void:
	var rewards: Dictionary = _dict_from(config.get("rewards", {}))
	var stage_id := str(config.get("id", ""))
	var profile_before: Dictionary = state.get_player_profile_snapshot()
	var owned_before := _owned_card_count(state)
	var expected_base_gold := int(rewards.get("gold_first_clear", rewards.get("gold", 0)))
	var expected_repeat_gold := 0
	var expected_clear_gems := _profile_counter_amount(_array_from(rewards.get("clear_bonus_rows", [])), "gems")
	var expected_perfect_wine := _profile_counter_amount(_array_from(rewards.get("perfect_bonus_rows", [])), "wine")

	var committed: Dictionary = state.commit_battle_victory_rewards(config, rewards, 0, 0, true, 0)
	_expect(bool(committed.get("first_clear", false)), "Stage %d first victory should report first_clear." % stage_number)
	_expect(bool(committed.get("perfect_clear", false)), "Stage %d first victory should preserve perfect_clear." % stage_number)
	_expect(bool(committed.get("perfect_clear_this_run", false)), "Stage %d first victory should report perfect_clear_this_run." % stage_number)
	_expect(bool(committed.get("perfect_bonus_awarded", false)), "Stage %d first perfect should award the one-time perfect bonus." % stage_number)
	_expect(state.is_quest_stage_cleared(stage_id), "Stage %d should be marked cleared after victory." % stage_number)
	_expect(state.is_quest_stage_perfect(stage_id), "Stage %d should be marked perfect after no-damage victory." % stage_number)
	if stage_number < QuestCampaignCatalogScript.stages_per_dungeon():
		_expect(state.is_quest_stage_unlocked(LAND_ID, LOCATION_NUMBER, DUNGEON_INDEX, stage_number + 1), "Stage %d clear should unlock stage %d." % [stage_number, stage_number + 1])
	var profile_after: Dictionary = state.get_player_profile_snapshot()
	_expect(int(profile_after.get("gold", 0)) == int(profile_before.get("gold", 0)) + expected_base_gold + expected_repeat_gold, "Stage %d gold reward mismatch." % stage_number)
	_expect(int(profile_after.get("gems", 0)) == int(profile_before.get("gems", 0)) + expected_clear_gems, "Stage %d first-clear gem reward mismatch." % stage_number)
	_expect(int(profile_after.get("wine", 0)) >= int(profile_before.get("wine", 0)) + expected_perfect_wine, "Stage %d perfect wine reward did not apply." % stage_number)
	_expect(_revealed_stage_slot_count(state, stage_id) == 1, "Stage %d should reveal exactly one discovery slot on first clear." % stage_number)
	_expect(_owned_card_count(state) >= owned_before, "Stage %d should not lose owned cards while granting rewards." % stage_number)

	var repeat_profile_before: Dictionary = state.get_player_profile_snapshot()
	var repeat_committed: Dictionary = state.commit_battle_victory_rewards(config, rewards, 0, 0, false, 0)
	_expect(not bool(repeat_committed.get("first_clear", true)), "Stage %d repeat victory should not report first_clear." % stage_number)
	var repeat_profile_after: Dictionary = state.get_player_profile_snapshot()
	var repeat_base_gold := int(rewards.get("gold_repeat", rewards.get("gold", 0)))
	_expect(int(repeat_profile_after.get("gold", 0)) == int(repeat_profile_before.get("gold", 0)) + repeat_base_gold + expected_repeat_gold, "Stage %d repeat gold reward mismatch." % stage_number)
	_expect(int(repeat_profile_after.get("gems", 0)) == int(repeat_profile_before.get("gems", 0)), "Stage %d repeat clear should not grant first-clear gems." % stage_number)


func _check_quest_entry_spend(state: Node) -> void:
	var context := {
		"land_id": LAND_ID,
		"location_number": LOCATION_NUMBER,
		"dungeon_index": DUNGEON_INDEX,
	}
	var before_stamina := _quest_stamina_current(state)
	var result: Dictionary = state.call("prepare_quest_battle_entry", context, 1)
	_expect(bool(result.get("ok", false)), "Quest entry helper accepts an unlocked stage with enough EN")
	var config := _dict_from(result.get("battle_config", {}))
	_expect(bool(config.get("entry_cost_spent", false)), "Quest entry helper marks entry_cost_spent")
	var cost := int(config.get("stamina_cost", 0))
	_expect(_quest_stamina_current(state) == before_stamina - cost, "Quest entry helper spends exactly the stage EN cost")
	var after_entry_stamina := _quest_stamina_current(state)
	var rewards: Dictionary = _dict_from(config.get("rewards", {}))
	state.commit_battle_victory_rewards(config, rewards, 0, 0, false, 0)
	_expect(_quest_stamina_current(state) == after_entry_stamina, "Quest reward commit does not spend EN a second time")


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


func _profile_counter_amount(rows: Array, profile_key: String) -> int:
	var total := 0
	for row_variant in rows:
		var row := _dict_from(row_variant)
		if str(row.get("grant_kind", "")) == "profile_counter" and str(row.get("profile_key", "")) == profile_key:
			total += int(row.get("amount", 0))
	return total


func _quest_stamina_current(state: Node) -> int:
	var snapshot: Dictionary = state.call("get_stamina_snapshot")
	return int(_dict_from(snapshot.get("quest", {})).get("current", 0))


func _revealed_stage_slot_count(state: Node, stage_id: String) -> int:
	var unlocks: Dictionary = state.get_quest_stage_reward_unlocks(stage_id)
	var revealed: Dictionary = _dict_from(unlocks.get("revealed_slots", {}))
	return revealed.size()


func _owned_card_count(state: Node) -> int:
	var cards_variant: Variant = state.get("owned_cards")
	return (cards_variant as Array).size() if cards_variant is Array else 0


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
