extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")
const QuestCampaignCatalogScript := preload("res://scripts/quest_campaign_catalog.gd")

const SAVE_PATH := "user://player_state.json"
const SAVE_BACKUP_PATH := "user://player_state.backup.json"
const STAGE_CARD_SIM_ROLLS := 1200
const DISCOVERY_RANDOM_TRIALS := 32

var _save_bytes := PackedByteArray()
var _backup_bytes := PackedByteArray()
var _had_save := false
var _had_backup := false
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_capture_save_files()
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta("codex_disable_persistence", true)
	root.add_child(state)
	await process_frame
	await process_frame

	var original_profile: Dictionary = state.player_profile.duplicate(true)
	var original_owned_cards: Array = state.owned_cards.duplicate(true)
	var original_owned_equipment: Array = state.owned_equipment.duplicate(true)
	var original_quest_progress: Dictionary = state.quest_progress.duplicate(true)

	_check_stage_reward_profiles()
	_check_stage_card_rarity_rolls(state)
	_check_stage_discovery_randomization(state)
	_check_duplicate_blocking_helper(state)
	_check_save_sanitizers(state)

	state.player_profile = original_profile
	state.owned_cards = original_owned_cards
	state.owned_equipment = original_owned_equipment
	state.quest_progress = original_quest_progress
	root.remove_child(state)
	state.queue_free()
	_restore_save_files()

	if _failures.is_empty():
		print("CARD_ECONOMY_REBALANCE_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	quit(1)


func _check_stage_reward_profiles() -> void:
	var early := QuestCampaignCatalogScript.build_battle_config("land1", 1, 0, 1, true)
	var early_boss := QuestCampaignCatalogScript.build_battle_config("land1", 1, 0, 6, true)
	var mid := QuestCampaignCatalogScript.build_battle_config("land2", 1, 0, 1, true)
	var late := QuestCampaignCatalogScript.build_battle_config("land3", 1, 0, 1, true)
	_assert_stage_reward_profile(early, 0.35, {"N": 72.0, "HN": 22.0, "R": 6.0}, {"N": 60.0, "HN": 27.0, "R": 11.0, "SR": 2.0}, "EARLY")
	_assert_stage_reward_profile(early_boss, 0.45, {"N": 72.0, "HN": 22.0, "R": 6.0}, {"N": 60.0, "HN": 27.0, "R": 11.0, "SR": 2.0}, "EARLY_BOSS")
	_assert_stage_reward_profile(mid, 0.45, {"N": 58.0, "HN": 27.0, "R": 13.0, "SR": 2.0}, {"N": 48.0, "HN": 28.0, "R": 20.0, "SR": 4.0}, "MID")
	_assert_stage_reward_profile(late, 0.55, {"N": 44.0, "HN": 30.0, "R": 22.0, "SR": 4.0}, {"N": 35.0, "HN": 30.0, "R": 28.0, "SR": 7.0}, "LATE")


func _assert_stage_reward_profile(config: Dictionary, expected_drop: float, expected_repeat: Dictionary, expected_discovery: Dictionary, label: String) -> void:
	if config.is_empty():
		_fail("%s config is empty." % label)
		return
	var rewards: Dictionary = {}
	if config.get("rewards", {}) is Dictionary:
		rewards = config.get("rewards", {}) as Dictionary
	var repeatable_rows: Array = rewards.get("repeatable_rows", []) if rewards.get("repeatable_rows", []) is Array else []
	var repeat_card_row := _find_reward_row(repeatable_rows, "random_card")
	if repeat_card_row.is_empty():
		_fail("%s repeatable reward rows missing random_card." % label)
	else:
		_assert_float("card_drop_chance", repeat_card_row, expected_drop, label)
		_assert_weights("repeat rarity weights", repeat_card_row.get("rarity_weights", {}), expected_repeat, label)
		_assert_no_ur_weight("repeat rarity weights", repeat_card_row.get("rarity_weights", {}), label)
	var stage_reward_slots: Array = rewards.get("stage_reward_slots", []) if rewards.get("stage_reward_slots", []) is Array else []
	var card_slot := _find_stage_reward_slot(stage_reward_slots, "card")
	if card_slot.is_empty():
		_fail("%s stage reward slots missing card slot." % label)
		return
	var reward_row: Dictionary = {}
	if card_slot.get("reward_row", {}) is Dictionary:
		reward_row = card_slot.get("reward_row", {}) as Dictionary
	_assert_weights("discovery rarity weights", reward_row.get("rarity_weights", {}), expected_discovery, label)
	_assert_no_ur_weight("discovery rarity weights", reward_row.get("rarity_weights", {}), label)


func _check_stage_card_rarity_rolls(state: Node) -> void:
	var weight_sets := {
		"EARLY_REPEAT": {"N": 72.0, "HN": 22.0, "R": 6.0},
		"EARLY_DISCOVERY": {"N": 60.0, "HN": 27.0, "R": 11.0, "SR": 2.0},
		"MID_REPEAT": {"N": 58.0, "HN": 27.0, "R": 13.0, "SR": 2.0},
		"LATE_REPEAT": {"N": 44.0, "HN": 30.0, "R": 22.0, "SR": 4.0},
		"LATE_DISCOVERY": {"N": 35.0, "HN": 30.0, "R": 28.0, "SR": 7.0},
	}
	for label_variant in weight_sets.keys():
		var label := str(label_variant)
		var weights := weight_sets[label_variant] as Dictionary
		var rarity_counts := _simulate_stage_rarity_rolls(state, weights, STAGE_CARD_SIM_ROLLS)
		var ur_plus := int(rarity_counts.get("UR", 0)) + int(rarity_counts.get("SS", 0)) + int(rarity_counts.get("SSR", 0)) + int(rarity_counts.get("LEGEND", 0))
		if ur_plus > 0:
			_fail("%s produced UR+ stage cards: %s" % [label, JSON.stringify(rarity_counts)])
		var fodder_total := int(rarity_counts.get("N", 0)) + int(rarity_counts.get("HN", 0)) + int(rarity_counts.get("R", 0))
		if fodder_total <= int(float(STAGE_CARD_SIM_ROLLS) * 0.70):
			_fail("%s is not producing mostly fodder rarities: %s" % [label, JSON.stringify(rarity_counts)])


func _simulate_stage_rarity_rolls(state: Node, weights: Dictionary, roll_count: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(JSON.stringify(weights))
	var counts: Dictionary = {}
	for _i in range(roll_count):
		var target_rarity := str(state.call("_roll_weighted_rarity_label", weights, rng))
		var card: Dictionary = state.call("_select_weighted_reward_card_candidate_for_rarity", target_rarity, 0, "", rng, {
			"allowed_rarities": weights.keys(),
		})
		if card.is_empty():
			_fail("No card candidate found for stage rarity %s." % target_rarity)
			continue
		var actual_rarity := str(state.call("_card_reward_rarity_label", card))
		counts[actual_rarity] = int(counts.get(actual_rarity, 0)) + 1
	return counts


func _check_stage_discovery_randomization(state: Node) -> void:
	var config := QuestCampaignCatalogScript.build_battle_config("land1", 1, 0, 1, true)
	if config.is_empty():
		_fail("Discovery randomization config is empty.")
		return
	var rewards: Dictionary = {}
	if config.get("rewards", {}) is Dictionary:
		rewards = config.get("rewards", {}) as Dictionary
	var slots: Array = rewards.get("stage_reward_slots", []) if rewards.get("stage_reward_slots", []) is Array else []
	if slots.is_empty():
		_fail("Discovery randomization test has no stage reward slots.")
		return
	var slot_counts: Dictionary = {}
	for trial in range(DISCOVERY_RANDOM_TRIALS):
		state.quest_progress["stage_reward_unlocks"] = {}
		var reward_bundle := {
			"stage_reward_slots": slots.duplicate(true),
			"stage_reward_stage_id": "economy_probe_%d" % trial,
		}
		var unlocked: Dictionary = state.call("_unlock_next_stage_discovery_reward", reward_bundle, {"stage_id": "economy_probe_%d" % trial})
		var slot_id := str(unlocked.get("stage_reward_slot_id", ""))
		if slot_id == "":
			_fail("Discovery randomization trial %d did not unlock a slot." % trial)
			continue
		slot_counts[slot_id] = int(slot_counts.get(slot_id, 0)) + 1
	if slot_counts.size() <= 1:
		_fail("Discovery first unlock stayed fixed instead of random: %s" % JSON.stringify(slot_counts))
	elif int(slot_counts.get("card", 0)) >= DISCOVERY_RANDOM_TRIALS:
		_fail("Discovery first unlock stayed card-first across all trials: %s" % JSON.stringify(slot_counts))


func _check_duplicate_blocking_helper(state: Node) -> void:
	var blocking_checks := [
		{"pool": "premium", "rarity": "R", "required_candidates": 12, "pick_count": 10},
		{"pool": "standard", "rarity": "R", "required_candidates": 12, "pick_count": 10},
		{"pool": "utility", "rarity": "R", "required_candidates": 2, "pick_count": 2},
	]
	for check_variant in blocking_checks:
		var check := check_variant as Dictionary
		var candidates: Array = state.call("_reward_card_candidates_for_pool", [str(check.get("rarity", ""))], 0, str(check.get("pool", "")), false)
		var unique_catalog_ids: Dictionary = {}
		for candidate_variant in candidates:
			if candidate_variant is not Dictionary:
				continue
			var catalog_id := int((candidate_variant as Dictionary).get("catalog_id", (candidate_variant as Dictionary).get("id", -1)))
			if catalog_id > 0:
				unique_catalog_ids[catalog_id] = true
		if unique_catalog_ids.size() < int(check.get("required_candidates", 0)):
			_fail("%s %s pool only has %d exact candidates, expected at least %d for duplicate blocking validation." % [
				str(check.get("pool", "")),
				str(check.get("rarity", "")),
				unique_catalog_ids.size(),
				int(check.get("required_candidates", 0)),
			])
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%s:%s" % [str(check.get("pool", "")), str(check.get("rarity", ""))])
		var blocked_catalog_ids: Array = []
		for pick_index in range(int(check.get("pick_count", 0))):
			var picked: Dictionary = state.call("_pick_weighted_card_candidate", candidates, rng, {"block_catalog_ids": blocked_catalog_ids.duplicate(true)})
			if picked.is_empty():
				_fail("%s %s duplicate blocking helper returned no candidate on pick %d." % [str(check.get("pool", "")), str(check.get("rarity", "")), pick_index])
				break
			var catalog_id := int(picked.get("catalog_id", picked.get("id", -1)))
			if blocked_catalog_ids.has(catalog_id):
				_fail("%s %s duplicate blocking helper returned blocked catalog id %d." % [str(check.get("pool", "")), str(check.get("rarity", "")), catalog_id])
				break
			blocked_catalog_ids.append(catalog_id)


func _check_save_sanitizers(state: Node) -> void:
	var quest_progress: Dictionary = state.call("_sanitize_quest_progress", {"cleared_stage_ids": [], "stage_reward_unlocks": {}})
	var recent_stage_ids: Array = quest_progress.get("recent_stage_card_catalog_ids", []) if quest_progress.get("recent_stage_card_catalog_ids", []) is Array else []
	if not recent_stage_ids.is_empty():
		_fail("Quest progress sanitizer should default recent_stage_card_catalog_ids to empty.")
	var summon_state: Dictionary = state.call("_sanitize_single_summon_banner_state", {"paid_pity": 2})
	var recent_catalog_ids: Array = summon_state.get("recent_catalog_ids", []) if summon_state.get("recent_catalog_ids", []) is Array else []
	if not recent_catalog_ids.is_empty():
		_fail("Summon banner sanitizer should default recent_catalog_ids to empty.")


func _find_reward_row(rows: Array, grant_kind: String) -> Dictionary:
	for row_variant in rows:
		if row_variant is not Dictionary:
			continue
		var row := row_variant as Dictionary
		if str(row.get("grant_kind", "")) == grant_kind:
			return row
	return {}


func _find_stage_reward_slot(slots: Array, slot_id: String) -> Dictionary:
	for slot_variant in slots:
		if slot_variant is not Dictionary:
			continue
		var slot := slot_variant as Dictionary
		if str(slot.get("slot_id", "")) == slot_id:
			return slot
	return {}


func _assert_float(field_name: String, source: Dictionary, expected: float, label: String) -> void:
	var actual := float(source.get(field_name, -999.0))
	if absf(actual - expected) > 0.001:
		_fail("%s %s expected %.3f but got %.3f." % [label, field_name, expected, actual])


func _assert_weights(field_name: String, actual_variant: Variant, expected: Dictionary, label: String) -> void:
	if actual_variant is not Dictionary:
		_fail("%s %s missing dictionary weights." % [label, field_name])
		return
	var actual := actual_variant as Dictionary
	for rarity_variant in expected.keys():
		var rarity := str(rarity_variant)
		var actual_weight := float(actual.get(rarity, -1.0))
		var expected_weight := float(expected.get(rarity, -1.0))
		if absf(actual_weight - expected_weight) > 0.001:
			_fail("%s %s expected %s=%.3f but got %.3f." % [label, field_name, rarity, expected_weight, actual_weight])
	for rarity_variant in actual.keys():
		var rarity := str(rarity_variant)
		if not expected.has(rarity) and float(actual.get(rarity_variant, 0.0)) > 0.0:
			_fail("%s %s has unexpected rarity weight %s=%.3f." % [label, field_name, rarity, float(actual.get(rarity_variant, 0.0))])


func _assert_no_ur_weight(field_name: String, actual_variant: Variant, label: String) -> void:
	if actual_variant is not Dictionary:
		return
	var actual := actual_variant as Dictionary
	for rarity in ["UR", "SS", "SSR", "LEGEND"]:
		if float(actual.get(rarity, 0.0)) > 0.0:
			_fail("%s %s should not include %s stage weights." % [label, field_name, rarity])


func _fail(message: String) -> void:
	_failures.append(message)


func _capture_save_files() -> void:
	_had_save = FileAccess.file_exists(SAVE_PATH)
	_had_backup = FileAccess.file_exists(SAVE_BACKUP_PATH)
	if _had_save:
		_save_bytes = FileAccess.get_file_as_bytes(SAVE_PATH)
	if _had_backup:
		_backup_bytes = FileAccess.get_file_as_bytes(SAVE_BACKUP_PATH)


func _restore_save_files() -> void:
	if _had_save:
		var save_file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if save_file != null:
			save_file.store_buffer(_save_bytes)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	if _had_backup:
		var backup_file := FileAccess.open(SAVE_BACKUP_PATH, FileAccess.WRITE)
		if backup_file != null:
			backup_file.store_buffer(_backup_bytes)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BACKUP_PATH))
