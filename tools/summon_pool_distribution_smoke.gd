extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")

const PULLS_PER_LANE := 10000
const POSITIVE_UTILITY_IDS := [329, 330, 331]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var state := GameStateScript.new()
	state.name = "GameState"
	root.add_child(state)
	await process_frame
	await process_frame

	var snapshot: Dictionary = state.get_summon_snapshot()
	var tabs: Dictionary = snapshot.get("tabs", {}) if snapshot.get("tabs", {}) is Dictionary else {}
	if tabs.has("special"):
		_fail("SPECIAL_TAB_STILL_VISIBLE_IN_SUMMON_SNAPSHOT")
		return
	for tab_id in ["card", "item", "gold"]:
		var tab: Dictionary = tabs.get(tab_id, {}) if tabs.get(tab_id, {}) is Dictionary else {}
		var offers: Array = tab.get("offers", []) if tab.get("offers", []) is Array else []
		var expected_offer_count := 3
		if offers.size() != expected_offer_count:
			_fail("SUMMON_TAB_OFFER_COUNT_WRONG:%s:%d" % [tab_id, offers.size()])
			return

	var gem_card_1 := _simulate_offer(state, "card", "card_gem_pack_1", PULLS_PER_LANE)
	var free_daily_card_1 := _simulate_offer(state, "card", "card_gem_pack_1", PULLS_PER_LANE, true)
	var gold_normal_1 := _simulate_offer(state, "gold", "gold_normal_1", PULLS_PER_LANE)
	var gold_normal_10 := _simulate_offer(state, "gold", "gold_normal_10", PULLS_PER_LANE)
	var equip_10: Dictionary = state.get_summon_offer("item", "equip_gem_pack_10")

	if not state.get_summon_offer("gold", "gold_utility_1").is_empty() or not state.get_summon_offer("gold", "gold_rare_1").is_empty():
		_fail("REMOVED_GOLD_LANE_STILL_AVAILABLE")
		return
	if equip_10.is_empty():
		_fail("EQUIPMENT_GEM_OFFER_MISSING")
		return
	if str(equip_10.get("currency", "")) != "gems":
		_fail("EQUIPMENT_TAB_NOT_GEM_CURRENCY:%s" % str(equip_10.get("currency", "")))
		return
	var reward_entries: Array = equip_10.get("reward_entries", []) if equip_10.get("reward_entries", []) is Array else []
	if reward_entries.is_empty() or str((reward_entries[0] as Dictionary).get("kind", "")) != "equipment_random":
		_fail("EQUIPMENT_TAB_NOT_EQUIPMENT_RANDOM")
		return
	if int((reward_entries[0] as Dictionary).get("count", 0)) != 10:
		_fail("EQUIPMENT_10_PACK_COUNT_WRONG:%d" % int((reward_entries[0] as Dictionary).get("count", 0)))
		return

	if float(gem_card_1.get("utility_rate", 0.0)) < 0.012 or float(gem_card_1.get("utility_rate", 0.0)) > 0.028:
		_fail("GEM_CARD_PACK_UTILITY_RATE_OUT_OF_EXPECTED_RANGE:%0.3f" % float(gem_card_1.get("utility_rate", 0.0)))
		return
	if int(gem_card_1.get("c0_count", 0)) > 0 or int(free_daily_card_1.get("c0_count", 0)) > 0 or int(gold_normal_1.get("c0_count", 0)) > 0:
		_fail("SUMMON_RANDOM_ROLLED_C0_CARD:%d/%d/%d" % [int(gem_card_1.get("c0_count", 0)), int(free_daily_card_1.get("c0_count", 0)), int(gold_normal_1.get("c0_count", 0))])
		return
	if float(free_daily_card_1.get("utility_rate", 0.0)) < 0.02 or float(free_daily_card_1.get("utility_rate", 0.0)) > 0.08:
		_fail("FREE_DAILY_UTILITY_RATE_OUT_OF_EXPECTED_RANGE:%0.3f" % float(free_daily_card_1.get("utility_rate", 0.0)))
		return
	if float(gold_normal_1.get("utility_rate", 0.0)) < 0.17 or float(gold_normal_1.get("utility_rate", 0.0)) > 0.23:
		_fail("GOLD_NORMAL_UTILITY_RATE_OUT_OF_EXPECTED_RANGE:%0.3f" % float(gold_normal_1.get("utility_rate", 0.0)))
		return
	if float(gold_normal_1.get("ur_rate", 0.0)) > 0.001 or float(gold_normal_10.get("ur_rate", 0.0)) > 0.001:
		_fail("GOLD_NORMAL_UR_RATE_TOO_HIGH:%0.3f/%0.3f" % [float(gold_normal_1.get("ur_rate", 0.0)), float(gold_normal_10.get("ur_rate", 0.0))])
		return
	if float(gold_normal_1.get("combat_base_rate", 0.0)) < 0.92 or float(gold_normal_1.get("combat_base_rate", 0.0)) > 0.98:
		_fail("GOLD_NORMAL_FORM_RATE_OUT_OF_EXPECTED_RANGE:%0.3f" % float(gold_normal_1.get("combat_base_rate", 0.0)))
		return
	if float(gem_card_1.get("combat_base_rate", 0.0)) < 0.45 or float(gem_card_1.get("combat_base_rate", 0.0)) > 0.55:
		_fail("GEM_CARD_FORM_RATE_OUT_OF_EXPECTED_RANGE:%0.3f" % float(gem_card_1.get("combat_base_rate", 0.0)))
		return
	if _combat_rarity_rate(gold_normal_1, "N") < 0.52 or _combat_rarity_rate(gold_normal_1, "N") > 0.58:
		_fail("GOLD_NORMAL_TRUE_RARITY_N_OUT_OF_RANGE:%0.3f" % _combat_rarity_rate(gold_normal_1, "N"))
		return
	if _combat_rarity_rate(gem_card_1, "UR") < 0.02 or _combat_rarity_rate(gem_card_1, "UR") > 0.04:
		_fail("GEM_CARD_TRUE_RARITY_UR_OUT_OF_RANGE:%0.3f" % _combat_rarity_rate(gem_card_1, "UR"))
		return
	for utility_id in POSITIVE_UTILITY_IDS:
		if int(gold_normal_1.get("utility_id_%d" % utility_id, 0)) <= 0 and int(gold_normal_10.get("utility_id_%d" % utility_id, 0)) <= 0:
			_fail("GOLD_UTILITY_POSITIVE_C_ID_NOT_SEEN:%d" % utility_id)
			return

	root.remove_child(state)
	state.queue_free()

	print("GEM_CARD_1_PACK=%s" % JSON.stringify(gem_card_1))
	print("FREE_DAILY_CARD_1_PACK=%s" % JSON.stringify(free_daily_card_1))
	print("GOLD_NORMAL_1_PACK=%s" % JSON.stringify(gold_normal_1))
	print("GOLD_NORMAL_10_PACK=%s" % JSON.stringify(gold_normal_10))
	print("EQUIP_10_PACK=%s" % JSON.stringify(equip_10))
	print("SUMMON_POOL_DISTRIBUTION_SMOKE_OK")
	quit(0)


func _simulate_offer(state: Node, tab_id: String, offer_id: String, target_pulls: int, use_free_daily: bool = false) -> Dictionary:
	var offer: Dictionary = state.get_summon_offer(tab_id, offer_id)
	if offer.is_empty():
		_fail("SUMMON_OFFER_MISSING:%s:%s" % [tab_id, offer_id])
		return {}
	if use_free_daily:
		offer["free_available"] = true
	if not _weighted_candidates_available(state, offer, use_free_daily):
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:%s:%s" % [tab_id, offer_id, "free" if use_free_daily else "paid"])
	var draw_count: int = max(int(offer.get("draw_count", 1)), 1)
	var min_stars: int = max(int(offer.get("min_stars", 0)), 0)
	var guaranteed_min: String = str(offer.get("guaranteed_min_rarity", "")).strip_edges().to_upper()
	var paid_pity_threshold: int = int(state.call("_summon_paid_pity_threshold", offer, use_free_daily))
	var featured_ids: Array = state.call("_sanitize_numeric_array", offer.get("featured_catalog_ids", []), 12, 0, 0)
	var featured_rate: float = float(state.call("_summon_featured_rate_for_offer", offer, use_free_daily))
	var paid_pity: int = 0
	var total_cards: int = 0
	var utility_cards: int = 0
	var c0_count: int = 0
	var rarity_counts: Dictionary = {}
	var pool_counts: Dictionary = {}
	var utility_id_counts: Dictionary = {}
	var combat_form_counts: Dictionary = {}
	var combat_rarity_counts: Dictionary = {}
	var combat_cards := 0
	var card_drop_policy: Dictionary = state.call("_card_drop_policy_for_summon_offer", offer, use_free_daily)

	while total_cards < target_pulls:
		for draw_index in range(draw_count):
			if total_cards >= target_pulls:
				break
			var forced_pool: String = state.call("_forced_summon_pool_for_draw", offer, draw_index, draw_count)
			var selected_pool: String = state.call("_summon_roll_pool_id", offer, rng, forced_pool, use_free_daily)
			var rarity_weights: Dictionary = state.call("_summon_rarity_weights_for_pool", offer, selected_pool, use_free_daily)
			var minimum_rarity := ""
			if guaranteed_min != "" and draw_index == draw_count - 1:
				minimum_rarity = guaranteed_min
			if paid_pity_threshold > 0 and paid_pity + 1 >= paid_pity_threshold and int(state.call("_rarity_rank", minimum_rarity)) < int(state.call("_rarity_rank", "UR")):
				minimum_rarity = "UR"
			var target_rarity: String = state.call("_roll_weighted_rarity_label_for_minimum", rarity_weights, minimum_rarity, rng)
			var target_form: String = state.call("_roll_card_drop_form_bucket", card_drop_policy, rng)
			var selection_context := {
				"allowed_rarities": state.call("_positive_rarity_labels_from_weights", rarity_weights),
				"rarity_weights": rarity_weights,
				"card_drop_policy_id": str(card_drop_policy.get("id", "")),
				"card_drop_policy": card_drop_policy.duplicate(true),
				"target_form": target_form,
				"summon_pool": selected_pool,
				"use_free_daily": use_free_daily,
			}
			var card: Dictionary = state.call(
				"_select_card_for_summon_roll",
				offer,
				target_rarity,
				min_stars,
				featured_ids,
				featured_rate,
				false,
				rng,
				selected_pool,
				selection_context
			)
			if card.is_empty():
				_fail("SUMMON_SELECTION_EMPTY:%s:%s:%s" % [tab_id, offer_id, selected_pool])
				return {}
			var rarity: String = state.call("_card_reward_rarity_label", card)
			var pool_label := "utility" if selected_pool == "utility" else "combat"
			var catalog_id := int(card.get("catalog_id", card.get("id", -1)))
			total_cards += 1
			if pool_label == "utility":
				utility_cards += 1
				utility_id_counts[catalog_id] = int(utility_id_counts.get(catalog_id, 0)) + 1
			else:
				combat_cards += 1
				var metadata: Dictionary = state.call("_card_drop_metadata_for_card", card)
				var form := str(metadata.get("drop_form", "evolved"))
				combat_form_counts[form] = int(combat_form_counts.get(form, 0)) + 1
				combat_rarity_counts[rarity] = int(combat_rarity_counts.get(rarity, 0)) + 1
			if float(card.get("og_c_proba", 0.0)) <= 0.0:
				c0_count += 1
			rarity_counts[rarity] = int(rarity_counts.get(rarity, 0)) + 1
			pool_counts[pool_label] = int(pool_counts.get(pool_label, 0)) + 1
			paid_pity = 0 if int(state.call("_rarity_rank", rarity)) >= int(state.call("_rarity_rank", "UR")) else paid_pity + 1

	var ur_count := int(rarity_counts.get("UR", 0)) + int(rarity_counts.get("SS", 0)) + int(rarity_counts.get("SSR", 0)) + int(rarity_counts.get("LEGEND", 0))
	var sr_plus_count := ur_count + int(rarity_counts.get("SR", 0))
	return {
		"tab": tab_id,
		"offer": offer_id,
		"cards": total_cards,
		"utility_rate": float(utility_cards) / float(maxi(total_cards, 1)),
		"c0_count": c0_count,
		"ur_rate": float(ur_count) / float(maxi(total_cards, 1)),
		"sr_plus_rate": float(sr_plus_count) / float(maxi(total_cards, 1)),
		"combat_cards": combat_cards,
		"combat_base_rate": float(combat_form_counts.get("base", 0)) / float(maxi(combat_cards, 1)),
		"combat_evolved_rate": float(combat_form_counts.get("evolved", 0)) / float(maxi(combat_cards, 1)),
		"rarities": rarity_counts,
		"combat_rarities": combat_rarity_counts,
		"pools": pool_counts,
		"utility_id_329": int(utility_id_counts.get(329, 0)),
		"utility_id_330": int(utility_id_counts.get(330, 0)),
		"utility_id_331": int(utility_id_counts.get(331, 0)),
	}


func _rarity_rate(summary: Dictionary, rarity: String) -> float:
	var rarity_counts: Dictionary = summary.get("rarities", {}) if summary.get("rarities", {}) is Dictionary else {}
	return float(rarity_counts.get(rarity, 0)) / float(maxi(int(summary.get("cards", 0)), 1))


func _combat_rarity_rate(summary: Dictionary, rarity: String) -> float:
	var rarity_counts: Dictionary = summary.get("combat_rarities", {}) if summary.get("combat_rarities", {}) is Dictionary else {}
	return float(rarity_counts.get(rarity, 0)) / float(maxi(int(summary.get("combat_cards", 0)), 1))


func _weighted_candidates_available(state: Node, offer: Dictionary, use_free_daily: bool = false) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var pool_lookup: Dictionary = {}
	var pool_weights: Dictionary = state.call("_summon_pool_weights_for_offer", offer, use_free_daily)
	if pool_weights.is_empty():
		var default_pool: String = state.call("_summon_roll_pool_id", offer, rng, "", use_free_daily)
		if default_pool != "":
			pool_lookup[default_pool] = true
	else:
		for pool_variant in pool_weights.keys():
			var pool_id: String = state.call("_normalize_summon_pool_id", str(pool_variant))
			if pool_id != "" and float(pool_weights.get(pool_variant, 0.0)) > 0.0:
				pool_lookup[pool_id] = true
	for pool_variant in pool_lookup.keys():
		var pool_id := str(pool_variant)
		var rarity_weights: Dictionary = state.call("_summon_rarity_weights_for_pool", offer, pool_id, use_free_daily)
		for rarity_variant in rarity_weights.keys():
			var rarity := str(rarity_variant).strip_edges().to_upper()
			if rarity == "" or float(rarity_weights.get(rarity_variant, 0.0)) <= 0.0:
				continue
			if not _has_exact_candidate_for_pool_and_rarity(state, pool_id, rarity):
				_fail("SUMMON_POOL_RARITY_HAS_NO_CANDIDATES:%s:%s" % [pool_id, rarity])
				return false
	return true


func _has_exact_candidate_for_pool_and_rarity(state: Node, pool_id: String, rarity: String) -> bool:
	var candidates: Array = state.call("_reward_card_candidates_for_pool", [rarity], 0, pool_id, false)
	for card_variant in candidates:
		if card_variant is not Dictionary:
			continue
		var card := card_variant as Dictionary
		var card_rarity: String = state.call("_card_reward_rarity_label", card)
		if card_rarity == rarity:
			return true
	return false


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
