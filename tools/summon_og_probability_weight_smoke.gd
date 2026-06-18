extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")

const C0_EXACT_CARD_ID := 490
const LOW_C_CARD_ID := 81
const HIGH_C_CARD_ID := 330
const DUPLICATE_TEST_CARD_ID := 400
const CHRISTMAS_EXACT_CARD_ID := 703
const C0_UTILITY_IDS := [490, 667, 668, 669, 670, 671, 672]

var _failed := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta("codex_disable_persistence", true)
	root.add_child(state)
	await process_frame
	await process_frame

	_check_c0_random_exclusion(state)
	if _failed:
		return
	_check_exact_grant_bypasses_c0(state)
	if _failed:
		return
	_check_c_proba_weighting(state)
	if _failed:
		return
	_check_d_proba_duplicate_damping(state)
	if _failed:
		return
	_check_featured_c0_falls_back(state)
	if _failed:
		return
	_check_featured_exact_override_allows_christmas_c0(state)
	if _failed:
		return

	root.remove_child(state)
	state.queue_free()
	print("SUMMON_OG_PROBABILITY_WEIGHT_SMOKE_OK")
	quit(0)


func _check_c0_random_exclusion(state: Node) -> void:
	for rarity in ["R", "SR", "UR"]:
		var candidates: Array = state.call("_reward_card_candidates_for_pool", [rarity], 0, "utility", false)
		for card_variant in candidates:
			if card_variant is not Dictionary:
				continue
			var card := card_variant as Dictionary
			var catalog_id := int(card.get("catalog_id", card.get("id", -1)))
			_expect(float(card.get("og_c_proba", 0.0)) > 0.0, "Random utility candidate kept C0 card %d." % catalog_id)
			_expect(not C0_UTILITY_IDS.has(catalog_id), "C0 utility card stayed in random utility pool %d." % catalog_id)
	for _i in range(120):
		var card: Dictionary = state.call("_select_reward_catalog_card", ["SR", "UR"], 0, {})
		_expect(not card.is_empty(), "Random SR/UR card selection returned empty.")
		_expect(float(card.get("og_c_proba", 0.0)) > 0.0, "Random SR/UR selection returned C0 card.")


func _check_exact_grant_bypasses_c0(state: Node) -> void:
	var exact_card: Dictionary = state.call("_grant_card_from_catalog_id_internal", C0_EXACT_CARD_ID)
	_expect(not exact_card.is_empty(), "Exact C0 catalog grant failed.")
	_expect(int(exact_card.get("catalog_id", 0)) == C0_EXACT_CARD_ID, "Exact C0 grant returned wrong card.")
	_expect(float(exact_card.get("og_c_proba", 0.0)) <= 0.0, "Exact C0 grant did not use the expected C0 card.")


func _check_c_proba_weighting(state: Node) -> void:
	var low_card: Dictionary = state.card_catalog.find_card_by_id(LOW_C_CARD_ID)
	var high_card: Dictionary = state.card_catalog.find_card_by_id(HIGH_C_CARD_ID)
	_expect(not low_card.is_empty() and not high_card.is_empty(), "Could not load C_PROBA comparison cards.")
	_expect(float(low_card.get("og_c_proba", 0.0)) < float(high_card.get("og_c_proba", 0.0)), "C_PROBA comparison cards are not ordered.")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4405
	var low_count := 0
	var high_count := 0
	for _i in range(1800):
		var picked: Dictionary = state.call("_pick_weighted_card_candidate", [low_card, high_card], rng, {})
		var catalog_id := int(picked.get("catalog_id", picked.get("id", -1)))
		if catalog_id == LOW_C_CARD_ID:
			low_count += 1
		elif catalog_id == HIGH_C_CARD_ID:
			high_count += 1
	_expect(high_count > low_count * 3, "High C_PROBA card was not selected much more often than low C_PROBA card: %d/%d." % [high_count, low_count])


func _check_d_proba_duplicate_damping(state: Node) -> void:
	var card: Dictionary = state.card_catalog.find_card_by_id(DUPLICATE_TEST_CARD_ID)
	_expect(not card.is_empty(), "Could not load D_PROBA test card.")
	var base_weight := float(state.call("_reward_card_selection_weight", card, {"apply_owned_copy_damping": true, "owned_catalog_counts": {}}))
	var damped_weight := float(state.call("_reward_card_selection_weight", card, {"apply_owned_copy_damping": true, "owned_catalog_counts": {DUPLICATE_TEST_CARD_ID: 3}}))
	var expected_weight := base_weight * maxf(0.2, 1.0 - (3.0 * float(card.get("og_d_proba", 0.0)) / 100.0))
	_expect(base_weight > damped_weight, "D_PROBA duplicate damping did not reduce weight.")
	_expect(absf(damped_weight - expected_weight) <= 0.001, "D_PROBA duplicate damping used wrong scale: %0.3f vs %0.3f." % [damped_weight, expected_weight])


func _check_featured_c0_falls_back(state: Node) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9907
	var rarity_weights := {"SR": 1.0, "UR": 0.0}
	var picked: Dictionary = state.call(
		"_select_card_for_summon_roll",
		{"card_pool": "utility"},
		"SR",
		0,
		[C0_EXACT_CARD_ID, 667],
		1.0,
		true,
		rng,
		"utility",
		{
			"allowed_rarities": state.call("_positive_rarity_labels_from_weights", rarity_weights),
			"rarity_weights": rarity_weights,
		}
	)
	_expect(not picked.is_empty(), "C0 featured fallback returned empty.")
	_expect(float(picked.get("og_c_proba", 0.0)) > 0.0, "C0 featured fallback selected a C0 card.")
	_expect(not C0_UTILITY_IDS.has(int(picked.get("catalog_id", picked.get("id", -1)))), "C0 featured fallback selected blocked utility card.")


func _check_featured_exact_override_allows_christmas_c0(state: Node) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1225
	var picked: Dictionary = state.call(
		"_select_featured_catalog_card_from_ids",
		[CHRISTMAS_EXACT_CARD_ID],
		"R",
		0,
		rng,
		"premium",
		{
			"allowed_rarities": ["R"],
			"rarity_weights": {"R": 1.0},
			"featured_exact_override": true,
		}
	)
	_expect(not picked.is_empty(), "Seasonal featured exact override returned empty.")
	_expect(int(picked.get("catalog_id", picked.get("id", -1))) == CHRISTMAS_EXACT_CARD_ID, "Seasonal featured exact override did not select card 703.")
	_expect(float(picked.get("og_c_proba", 1.0)) <= 0.0, "Seasonal featured exact override should prove card 703 remains C0.")


func _expect(condition: bool, message: String) -> void:
	if condition or _failed:
		return
	_failed = true
	push_error(message)
	quit(1)
