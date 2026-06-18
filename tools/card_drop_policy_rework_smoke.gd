extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")
const QuestCampaignCatalogScript := preload("res://scripts/quest_campaign_catalog.gd")

const C0_EXACT_CARD_ID := 490
const SUMMON_SIM_ROLLS := 2500
const QUEST_SIM_ROLLS := 800

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta("codex_disable_persistence", true)
	root.add_child(state)
	await process_frame
	await process_frame

	var original_profile: Dictionary = state.player_profile.duplicate(true)
	var original_owned_cards: Array = state.owned_cards.duplicate(true)
	var original_quest_progress: Dictionary = state.quest_progress.duplicate(true)

	_check_policy_load_and_metadata(state)
	_check_summon_distribution(state)
	_check_same_pull_duplicates(state)
	_check_quest_stage_family_distribution(state)
	_check_stage_discovery_new_and_fallback(state)
	_check_exact_c0_bypass(state)

	state.player_profile = original_profile
	state.owned_cards = original_owned_cards
	state.quest_progress = original_quest_progress
	root.remove_child(state)
	state.queue_free()

	if _failures.is_empty():
		print("CARD_DROP_POLICY_REWORK_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	quit(1)


func _check_policy_load_and_metadata(state: Node) -> void:
	for policy_id in [
		"summon_gold_base_farm",
		"summon_paid_gem_premium",
		"summon_free_daily_sampler",
		"quest_repeat_stage_family",
		"quest_stage_discovery",
		"quest_boss_boosted",
	]:
		var policy: Dictionary = state.call("_card_drop_policy", policy_id)
		_expect(not policy.is_empty(), "Missing card drop policy %s." % policy_id)
	var root_ids: Array = state.card_catalog.get_all_family_root_ids()
	_expect(root_ids.size() >= 300, "Derived card family roots look too small: %d." % root_ids.size())
	var infantry_meta: Dictionary = state.card_catalog.get_card_drop_metadata(1)
	var upgraded_meta: Dictionary = state.card_catalog.get_card_drop_metadata(2)
	_expect(_safe_bool(infantry_meta.get("is_strict_base", false)), "Infantry should derive as a strict base card.")
	_expect(int(upgraded_meta.get("family_root_id", 0)) == int(infantry_meta.get("family_root_id", -1)), "Infantry upgrade family root mismatch.")
	_expect(int(upgraded_meta.get("evolution_stage", 0)) > int(infantry_meta.get("evolution_stage", 0)), "Upgrade stage metadata did not increase.")


func _check_summon_distribution(state: Node) -> void:
	var gem := _simulate_summon_offer(state, "card", "card_gem_pack_1", SUMMON_SIM_ROLLS)
	var gold := _simulate_summon_offer(state, "gold", "gold_normal_1", SUMMON_SIM_ROLLS)
	_expect(int(gem.get("c0", 0)) == 0 and int(gold.get("c0", 0)) == 0, "Generic summon leaked C0 cards: gem=%d gold=%d." % [int(gem.get("c0", 0)), int(gold.get("c0", 0))])
	_expect(float(gem.get("utility_rate", 0.0)) >= 0.012 and float(gem.get("utility_rate", 0.0)) <= 0.030, "Gem utility rate missed 2%% target: %.3f." % float(gem.get("utility_rate", 0.0)))
	_expect(float(gem.get("combat_base_rate", 0.0)) >= 0.45 and float(gem.get("combat_base_rate", 0.0)) <= 0.55, "Gem form mix missed 50/50 target: %.3f base." % float(gem.get("combat_base_rate", 0.0)))
	_expect(float(gold.get("combat_base_rate", 0.0)) >= 0.92 and float(gold.get("combat_base_rate", 0.0)) <= 0.99, "Gold form mix missed base-heavy target: %.3f base." % float(gold.get("combat_base_rate", 0.0)))
	_expect(_rarity_rate(gem, "UR") >= 0.020 and _rarity_rate(gem, "UR") <= 0.045, "Gem UR true-rarity rate drifted: %.3f." % _rarity_rate(gem, "UR"))
	_expect(_rarity_rate(gold, "N") >= 0.40 and _rarity_rate(gold, "N") <= 0.48, "Gold N true-rarity rate drifted after utility mix: %.3f." % _rarity_rate(gold, "N"))


func _simulate_summon_offer(state: Node, tab_id: String, offer_id: String, roll_count: int) -> Dictionary:
	var offer: Dictionary = state.get_summon_offer(tab_id, offer_id)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:%s:policy_probe" % [tab_id, offer_id])
	var policy: Dictionary = state.call("_card_drop_policy_for_summon_offer", offer, false)
	var min_stars: int = max(int(offer.get("min_stars", 0)), 0)
	var rarity_counts: Dictionary = {}
	var combat_form_counts: Dictionary = {}
	var utility_count := 0
	var combat_count := 0
	var c0_count := 0
	for _i in range(roll_count):
		var selected_pool: String = state.call("_summon_roll_pool_id", offer, rng, "", false)
		var rarity_weights: Dictionary = state.call("_summon_rarity_weights_for_pool", offer, selected_pool, false)
		var target_rarity: String = state.call("_roll_weighted_rarity_label_for_minimum", rarity_weights, "", rng)
		var target_form: String = state.call("_roll_card_drop_form_bucket", policy, rng)
		var context := {
			"allowed_rarities": state.call("_positive_rarity_labels_from_weights", rarity_weights),
			"rarity_weights": rarity_weights,
			"card_drop_policy_id": str(policy.get("id", "")),
			"card_drop_policy": policy.duplicate(true),
			"target_form": target_form,
			"summon_pool": selected_pool,
		}
		var card: Dictionary = state.call("_select_card_for_summon_roll", offer, target_rarity, min_stars, [], 0.0, false, rng, selected_pool, context)
		if card.is_empty():
			_failures.append("Summon selection returned empty for %s/%s." % [tab_id, offer_id])
			continue
		if float(card.get("og_c_proba", 0.0)) <= 0.0:
			c0_count += 1
		var rarity: String = state.call("_card_reward_rarity_label", card)
		rarity_counts[rarity] = int(rarity_counts.get(rarity, 0)) + 1
		if selected_pool == "utility":
			utility_count += 1
		else:
			combat_count += 1
			var metadata: Dictionary = state.call("_card_drop_metadata_for_card", card)
			var form := str(metadata.get("drop_form", "evolved"))
			combat_form_counts[form] = int(combat_form_counts.get(form, 0)) + 1
	return {
		"rolls": roll_count,
		"c0": c0_count,
		"utility_rate": float(utility_count) / float(maxi(roll_count, 1)),
		"combat_base_rate": float(combat_form_counts.get("base", 0)) / float(maxi(combat_count, 1)),
		"rarities": rarity_counts,
	}


func _check_same_pull_duplicates(state: Node) -> void:
	state.player_profile["gold"] = 999999999
	var saw_duplicate := false
	for _i in range(80):
		var offer: Dictionary = state.get_summon_offer("gold", "gold_normal_10")
		var result: Dictionary = state.call("_perform_card_summon_offer", offer)
		var seen := {}
		for card_variant in result.get("granted_cards", []):
			if card_variant is not Dictionary:
				continue
			var card := card_variant as Dictionary
			var catalog_id := int(card.get("catalog_id", card.get("id", -1)))
			if seen.has(catalog_id):
				saw_duplicate = true
				break
			seen[catalog_id] = true
		if saw_duplicate:
			break
	_expect(saw_duplicate, "Gold 10-pulls did not produce any same-card duplicate in the probe window.")


func _check_quest_stage_family_distribution(state: Node) -> void:
	var config := QuestCampaignCatalogScript.build_battle_config("land1", 1, 0, 1, true)
	var repeat_row := _first_random_card_row(_as_array(_as_dict(config.get("rewards", {})).get("repeatable_rows", [])))
	_expect(not repeat_row.is_empty(), "Quest repeat row missing random_card.")
	var summary := _simulate_reward_row(state, repeat_row, QUEST_SIM_ROLLS)
	_expect(int(summary.get("c0", 0)) == 0, "Quest repeat leaked C0 cards.")
	_expect(int(summary.get("family_count", 0)) <= int(repeat_row.get("stage_family_count", 0)), "Quest repeat used too many families: %d > %d." % [int(summary.get("family_count", 0)), int(repeat_row.get("stage_family_count", 0))])
	_expect(float(summary.get("base_rate", 0.0)) >= 0.95, "Quest repeat base rate missed 98/2 target: %.3f." % float(summary.get("base_rate", 0.0)))


func _check_stage_discovery_new_and_fallback(state: Node) -> void:
	var config := QuestCampaignCatalogScript.build_battle_config("land1", 1, 0, 1, true)
	var slots: Array = _as_array(_as_dict(config.get("rewards", {})).get("stage_reward_slots", []))
	var row := {}
	for slot_variant in slots:
		var slot := _as_dict(slot_variant)
		if str(slot.get("slot_id", "")) == "card":
			row = _as_dict(slot.get("reward_row", {}))
			break
	_expect(not row.is_empty(), "Stage discovery card row missing.")
	var policy: Dictionary = state.call("_card_drop_policy_for_reward_row", row)
	var context := _reward_row_selection_context(state, row, policy, "base")
	context["owned_catalog_counts"] = {}
	var first_card: Dictionary = state.call("_select_reward_catalog_card", _as_array(row.get("rarities", [])), 0, context)
	_expect(not first_card.is_empty(), "Stage discovery new-card selection returned empty.")
	var all_owned_counts := {}
	for card_variant in state.card_catalog.get_all_cards():
		if card_variant is not Dictionary:
			continue
		var card := card_variant as Dictionary
		var catalog_id := int(card.get("catalog_id", card.get("id", -1)))
		if catalog_id > 0:
			all_owned_counts[catalog_id] = 1
	context["owned_catalog_counts"] = all_owned_counts
	var fallback_card: Dictionary = state.call("_select_reward_catalog_card", _as_array(row.get("rarities", [])), 0, context)
	_expect(not fallback_card.is_empty(), "Stage discovery all-owned fallback returned empty.")


func _check_exact_c0_bypass(state: Node) -> void:
	var exact_card: Dictionary = state.call("_grant_card_from_catalog_id_internal", C0_EXACT_CARD_ID)
	_expect(not exact_card.is_empty(), "Exact C0 grant failed.")
	_expect(float(exact_card.get("og_c_proba", 0.0)) <= 0.0, "Exact C0 bypass did not grant the expected C0 card.")


func _simulate_reward_row(state: Node, row: Dictionary, roll_count: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(JSON.stringify(row))
	var policy: Dictionary = state.call("_card_drop_policy_for_reward_row", row)
	var rarities := _as_array(row.get("rarities", []))
	var family_roots := {}
	var form_counts := {}
	var c0_count := 0
	for _i in range(roll_count):
		var target_form: String = state.call("_roll_card_drop_form_bucket", policy, rng)
		var context := _reward_row_selection_context(state, row, policy, target_form)
		var card: Dictionary = state.call("_select_reward_catalog_card", rarities, 0, context)
		if card.is_empty():
			_failures.append("Reward row selection returned empty.")
			continue
		if float(card.get("og_c_proba", 0.0)) <= 0.0:
			c0_count += 1
		var metadata: Dictionary = state.call("_card_drop_metadata_for_card", card)
		family_roots[int(metadata.get("family_root_id", 0))] = true
		var form := str(metadata.get("drop_form", "evolved"))
		form_counts[form] = int(form_counts.get(form, 0)) + 1
	return {
		"c0": c0_count,
		"family_count": family_roots.size(),
		"base_rate": float(form_counts.get("base", 0)) / float(maxi(roll_count, 1)),
	}


func _reward_row_selection_context(state: Node, row: Dictionary, policy: Dictionary, target_form: String) -> Dictionary:
	var context := {
		"allowed_rarities": _as_array(row.get("rarities", [])),
		"rarity_weights": _as_dict(row.get("rarity_weights", {})),
		"card_drop_policy_id": str(policy.get("id", "")),
		"card_drop_policy": policy.duplicate(true),
		"target_form": target_form,
	}
	for key in ["stage_family_anchor_ids", "stage_family_count", "stage_family_seed", "stage_family_root_ids"]:
		if row.has(key):
			context[key] = row.get(key)
	if _safe_bool(policy.get("guaranteed_new", false)):
		context["owned_catalog_counts"] = state.call("_owned_card_catalog_counts")
	return context


func _first_random_card_row(rows: Array) -> Dictionary:
	for row_variant in rows:
		var row := _as_dict(row_variant)
		if str(row.get("grant_kind", "")) == "random_card":
			return row
	return {}


func _rarity_rate(summary: Dictionary, rarity: String) -> float:
	var counts := _as_dict(summary.get("rarities", {}))
	return float(counts.get(rarity, 0)) / float(maxi(int(summary.get("rolls", 0)), 1))


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_failures.append(message)


func _as_dict(value: Variant) -> Dictionary:
	return value as Dictionary if value is Dictionary else {}


func _as_array(value: Variant) -> Array:
	return value as Array if value is Array else []


func _safe_bool(value: Variant) -> bool:
	match typeof(value):
		TYPE_BOOL:
			return value
		TYPE_INT, TYPE_FLOAT:
			return value != 0
		TYPE_STRING, TYPE_STRING_NAME:
			var lowered := str(value).strip_edges().to_lower()
			return not (lowered == "" or lowered == "0" or lowered == "false" or lowered == "no")
		_:
			return value != null
