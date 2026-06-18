extends SceneTree

const GameStateScript = preload("res://scripts/game_state.gd")
const CardCatalogScript = preload("res://scripts/card_catalog.gd")
const QuestCampaignCatalogScript = preload("res://scripts/quest_campaign_catalog.gd")

const EXPORT_CHECK_PATH := "user://integrity_probe_export.json"
const SAVE_DATA_PATH := "user://player_state.json"
const UTILITY_REWARD_CARD_CATALOG_IDS := [329, 330, 331, 490, 667, 668, 669, 670, 671, 672]

var _failures: Array[String] = []
var _warnings: Array[String] = []
var _passes: Array[String] = []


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


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := _get_or_create_game_state()
	await process_frame
	await process_frame

	var original_save_bytes := FileAccess.get_file_as_bytes(SAVE_DATA_PATH) if FileAccess.file_exists(SAVE_DATA_PATH) else PackedByteArray()

	_check_player_profile(game_state)
	_check_card_catalog()
	_check_owned_cards(game_state)
	_check_party_payload(game_state)
	_check_enchant_preview(game_state)
	_check_evolve_roundtrip(game_state, original_save_bytes)
	_check_special_evolve_pair(game_state, original_save_bytes)
	_check_terminal_evolve_cards(game_state, original_save_bytes)
	_check_equipment_state(game_state)
	_check_save_export_import(game_state, original_save_bytes)
	_check_gem_budget(game_state)
	_check_mission_builds()

	if not original_save_bytes.is_empty():
		_restore_save_bytes(original_save_bytes)

	_print_report()
	quit(1 if not _failures.is_empty() else 0)


func _get_or_create_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		return existing
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	root.add_child(game_state)
	return game_state


func _pass(message: String) -> void:
	_passes.append(message)


func _warn(message: String) -> void:
	_warnings.append(message)


func _fail(message: String) -> void:
	_failures.append(message)


func _check_player_profile(game_state: Node) -> void:
	var profile: Dictionary = game_state.get_player_profile_snapshot()
	if profile.is_empty():
		_fail("player_profile snapshot is empty")
		return

	var required_numeric_keys := [
		"level",
		"exp",
		"exp_to_next",
		"gold",
		"gems",
		"wine",
		"daily_key",
		"daily_key_cap",
		"battle_wine",
		"hell_wine",
		"spirit_stone",
		"battle_coin",
		"attendance_tickets",
		"safe_count",
		"random_box",
		"super_random_box",
		"gold_ticket",
		"platinum_ticket",
		"item_ticket",
		"equipment_current",
		"equipment_max",
	]
	for key in required_numeric_keys:
		if not profile.has(key):
			_fail("player_profile missing key: %s" % key)
			continue
		if int(profile.get(key, 0)) < 0:
			_fail("player_profile has negative %s: %s" % [key, str(profile.get(key))])

	if int(profile.get("level", 0)) < 1:
		_fail("player level is below 1")
	if int(profile.get("exp_to_next", 0)) <= 0:
		_fail("player exp_to_next is not positive")
	if int(profile.get("daily_key_cap", 0)) <= 0:
		_fail("daily_key_cap is not positive")
	if int(profile.get("daily_key", 0)) > int(profile.get("daily_key_cap", 0)):
		_warn("daily_key is above cap; allowed by grants but worth watching: %s/%s" % [profile.get("daily_key"), profile.get("daily_key_cap")])

	_pass("player profile currency/stat keys are present and non-negative")


func _check_card_catalog() -> void:
	var catalog := CardCatalogScript.new()
	var all_cards: Array = catalog.get_all_cards()
	if all_cards.is_empty():
		_fail("card catalog returned no cards")
		return
	if all_cards.size() < 100:
		_warn("card catalog has fewer cards than expected: %d" % all_cards.size())

	var seen := {}
	var duplicate_count := 0
	for card_variant in all_cards:
		if card_variant is not Dictionary:
			continue
		var card := card_variant as Dictionary
		var catalog_id := int(card.get("catalog_id", card.get("id", -1)))
		if catalog_id <= 0:
			_warn("catalog card has invalid id: %s" % str(card.get("name", "Unknown")))
			continue
		if seen.has(catalog_id):
			duplicate_count += 1
		seen[catalog_id] = true
	if duplicate_count > 0:
		_fail("card catalog has duplicate ids: %d" % duplicate_count)
	else:
		_pass("card catalog loaded %d unique card ids" % seen.size())


func _check_owned_cards(game_state: Node) -> void:
	var owned_cards: Array = game_state.get_owned_cards_snapshot()
	if owned_cards.is_empty():
		_fail("owned_cards is empty after state load")
		return
	if owned_cards.size() > 250:
		_warn("owned_cards is very large and may lag card menus: %d" % owned_cards.size())

	var seen_owned_ids := {}
	var invalid_cards := 0
	var utility_reward_cards := 0
	var sample_count := mini(owned_cards.size(), 80)
	var catalog: Variant = game_state.get("card_catalog")
	for i in range(sample_count):
		var card_variant = owned_cards[i]
		if card_variant is not Dictionary:
			invalid_cards += 1
			continue
		var card: Dictionary = catalog.enrich_owned_card(card_variant as Dictionary)
		var owned_id := int(card.get("id", -1))
		if owned_id <= 0:
			invalid_cards += 1
		if seen_owned_ids.has(owned_id):
			_fail("duplicate owned card id detected: %d" % owned_id)
		seen_owned_ids[owned_id] = true
		if int(card.get("catalog_id", card.get("asset_id", 0))) <= 0:
			_fail("owned card %d has no usable catalog/asset id" % owned_id)
		if str(card.get("name", "")).strip_edges() == "":
			_fail("owned card %d has blank name" % owned_id)
		if int(card.get("level", 0)) < 1:
			_fail("owned card %d level is below 1" % owned_id)
		if int(card.get("max_level", 0)) < int(card.get("level", 0)):
			_fail("owned card %d max_level is below current level" % owned_id)
		var is_utility_reward := _is_utility_reward_card(card)
		if is_utility_reward:
			utility_reward_cards += 1
		if not is_utility_reward and int(card.get("atk", 0)) <= 0:
			_fail("owned card %d has non-positive atk" % owned_id)
		if not is_utility_reward and int(card.get("hp", 0)) <= 0:
			_fail("owned card %d has non-positive hp" % owned_id)
		if not is_utility_reward:
			var progress: Dictionary = game_state._card_progress_data(card)
			if int(progress.get("exp_to_next", 0)) <= 0 and int(card.get("level", 1)) < int(card.get("max_level", 1)):
				_fail("owned card %d has invalid level progress requirement" % owned_id)

	if invalid_cards > 0:
		_fail("owned card sample contains invalid entries: %d" % invalid_cards)
	if utility_reward_cards > 0:
		_pass("owned card sample allows %d utility reward card(s) with non-combat stats" % utility_reward_cards)
	_pass("owned card sample has valid ids, levels, combat stats, and progress data")


func _is_utility_reward_card(card: Dictionary) -> bool:
	var catalog_id := int(card.get("catalog_id", card.get("asset_id", 0)))
	return UTILITY_REWARD_CARD_CATALOG_IDS.has(catalog_id)


func _check_party_payload(game_state: Node) -> void:
	var owned_lookup := {}
	for card_variant in game_state.get_owned_cards_snapshot():
		if card_variant is Dictionary:
			owned_lookup[int((card_variant as Dictionary).get("id", -1))] = true

	var party_ids: Array = game_state.get_active_party_card_ids()
	for party_id_variant in party_ids:
		var party_id := int(party_id_variant)
		if party_id > 0 and not owned_lookup.has(party_id):
			_fail("active party references unowned card id: %d" % party_id)

	var active_cards: Array = game_state.get_active_party_cards()
	if active_cards.is_empty():
		_fail("active party has no playable cards")
		return
	var payload: Dictionary = game_state.build_party_payload_from_cards(active_cards)
	if int(payload.get("max_health", 0)) <= 0:
		_fail("party payload max_health is not positive")
	var attacks: Dictionary = payload.get("attacks", {})
	for color in ["red", "blue", "green", "yellow"]:
		if not attacks.has(color):
			_fail("party payload missing attack color: %s" % color)
		elif int(attacks.get(color, 0)) < 0:
			_fail("party payload has negative %s attack" % color)
	var slot_cards: Array = payload.get("slot_cards", [])
	if slot_cards.size() > 4:
		_fail("party payload has more than four slots")
	_pass("active party ids resolve to owned cards and produce battle stats")


func _check_enchant_preview(game_state: Node) -> void:
	var target_id := -1
	var material_id := -1
	var target_candidates: Array = game_state.get_enchant_target_cards()
	for card_variant in target_candidates:
		if card_variant is not Dictionary:
			continue
		var card := card_variant as Dictionary
		if int(card.get("level", 1)) >= int(card.get("max_level", 1)):
			continue
		var id := int(card.get("id", -1))
		var materials: Array = game_state.get_enchant_material_cards(id)
		if materials.is_empty():
			continue
		target_id = id
		material_id = int((materials[0] as Dictionary).get("id", -1))
		break

	if target_id <= 0 or material_id <= 0:
		_check_synthetic_enchant_simulation(game_state)
		return

	var preview: Dictionary = game_state.get_enchant_preview(target_id, [material_id])
	if preview.is_empty():
		_fail("enchant preview returned empty for target %d material %d" % [target_id, material_id])
		return
	var result_card: Dictionary = preview.get("result_card", {})
	if result_card.is_empty():
		_fail("enchant preview missing result_card")
		return
	if int(preview.get("cost", -1)) < 0:
		_fail("enchant preview has negative cost")
	if int(preview.get("exp_gain", -1)) < 0:
		_fail("enchant preview has negative exp_gain")
	if int(result_card.get("level", 0)) < 1:
		_fail("enchant result level is invalid")
	if int(result_card.get("atk", 0)) <= 0 or int(result_card.get("hp", 0)) <= 0:
		_fail("enchant result card has invalid stats")
	if preview.get("current_progress", {}) is not Dictionary or preview.get("result_progress", {}) is not Dictionary:
		_fail("enchant preview missing progress dictionaries")
	_pass("enchant preview resolves safe material cards and card level/stat progress")


func _check_synthetic_enchant_simulation(game_state: Node) -> void:
	var catalog: Variant = game_state.get("card_catalog")
	var target_card: Dictionary = {}
	var material_card: Dictionary = {}
	for card_variant in catalog.get_all_cards():
		if card_variant is not Dictionary:
			continue
		var card := (card_variant as Dictionary).duplicate(true)
		if int(card.get("catalog_id", card.get("id", -1))) <= 0:
			continue
		if int(card.get("max_level", 1)) <= 1:
			continue
		if int(card.get("ex_ingredient", 0)) <= 0:
			continue
		if target_card.is_empty():
			target_card = _synthetic_owned_card(card, 900001)
		elif material_card.is_empty():
			material_card = _synthetic_owned_card(card, 900002)
			break

	if target_card.is_empty() or material_card.is_empty():
		_warn("not enough catalog data to run synthetic enchant simulation")
		return

	var simulation: Dictionary = game_state._simulate_card_enchant(target_card, [material_card])
	if simulation.is_empty():
		_fail("synthetic enchant simulation returned empty")
		return
	var result_card: Dictionary = simulation.get("result_card", {})
	if result_card.is_empty():
		_fail("synthetic enchant simulation missing result_card")
		return
	if int(simulation.get("exp_gain", 0)) <= 0:
		_fail("synthetic enchant simulation did not gain exp")
	if int(result_card.get("level", 0)) < int(target_card.get("level", 1)):
		_fail("synthetic enchant simulation lowered card level")
	if int(result_card.get("atk", 0)) <= 0 or int(result_card.get("hp", 0)) <= 0:
		_fail("synthetic enchant simulation produced invalid stats")
	var progress: Dictionary = game_state._card_progress_data(result_card)
	if progress.is_empty():
		_fail("synthetic enchant simulation produced no progress data")
	_pass("synthetic enchant/level-up simulation resolves catalog exp, cost, stats, and progress")


func _check_evolve_roundtrip(game_state: Node, original_save_bytes: PackedByteArray) -> void:
	var catalog: Variant = game_state.get("card_catalog")
	if catalog == null or not catalog.has_method("get_all_cards"):
		_fail("evolve roundtrip missing card catalog")
		return

	var source_catalog: Dictionary = {}
	var material_catalog: Dictionary = {}
	for card_variant in catalog.get_all_cards():
		if card_variant is not Dictionary:
			continue
		var card := (card_variant as Dictionary).duplicate(true)
		var target_id := _safe_int(card.get("upgrade_to_id", 0), 0)
		if target_id <= 0:
			continue
		if catalog.find_card_by_id(target_id).is_empty():
			continue
		var material_ids: Array = game_state._evolve_material_catalog_ids(card)
		for material_id_variant in material_ids:
			var material_id := _safe_int(material_id_variant, 0)
			var material_candidate: Dictionary = catalog.find_card_by_id(material_id)
			if material_candidate.is_empty():
				continue
			source_catalog = card
			material_catalog = material_candidate
			break
		if not source_catalog.is_empty():
			break

	if source_catalog.is_empty() or material_catalog.is_empty():
		_warn("not enough catalog data to run synthetic evolve roundtrip")
		return

	var existing_ids := {}
	for card_variant in game_state.owned_cards:
		if card_variant is Dictionary:
			existing_ids[int((card_variant as Dictionary).get("id", -1))] = true
	var owned_id := 990001
	while existing_ids.has(owned_id) or existing_ids.has(owned_id + 1):
		owned_id += 10

	var source_owned := _synthetic_owned_card(source_catalog, owned_id)
	var material_owned := _synthetic_owned_card(material_catalog, owned_id + 1)
	var filler_index := 0
	while game_state.owned_cards.size() + 2 + filler_index <= 4:
		var filler_catalog: Dictionary = catalog.get_all_cards()[filler_index % catalog.get_all_cards().size()] as Dictionary
		game_state.owned_cards.append(_synthetic_owned_card(filler_catalog, owned_id + 2 + filler_index))
		filler_index += 1
	game_state.owned_cards.append(source_owned)
	game_state.owned_cards.append(material_owned)

	var preview: Dictionary = game_state.get_evolve_preview(owned_id, owned_id + 1)
	if preview.is_empty() or not preview.has("material_card"):
		_restore_save_bytes(original_save_bytes)
		game_state.load_persistent_state()
		_fail("synthetic evolve preview did not accept a valid material pair")
		return
	var cost: int = int(preview.get("cost", 0))
	game_state.player_profile["gold"] = maxi(int(game_state.player_profile.get("gold", 0)), cost + 1)
	var before_count: int = game_state.owned_cards.size()
	var before_gold: int = int(game_state.player_profile.get("gold", 0))
	var evolve_result: Dictionary = game_state.evolve_owned_cards(owned_id, owned_id + 1)
	if evolve_result.is_empty():
		_restore_save_bytes(original_save_bytes)
		game_state.load_persistent_state()
		_fail("synthetic evolve roundtrip returned empty")
		return

	var result_card: Dictionary = evolve_result.get("result_card", {})
	var expected_catalog_id := int(source_catalog.get("upgrade_to_id", 0))
	if int(result_card.get("catalog_id", result_card.get("asset_id", 0))) != expected_catalog_id:
		_fail("evolve result catalog mismatch: expected %d got %d" % [expected_catalog_id, int(result_card.get("catalog_id", result_card.get("asset_id", 0)))])
	if int(result_card.get("atk", 0)) <= 0 or int(result_card.get("hp", 0)) <= 0:
		_fail("evolve result produced invalid stats")
	if game_state.get_owned_card_by_id(owned_id).is_empty() == false or game_state.get_owned_card_by_id(owned_id + 1).is_empty() == false:
		_fail("evolve did not consume source/material owned cards")
	if game_state.get_owned_card_by_id(int(result_card.get("id", -1))).is_empty():
		_fail("evolve result card was not added to inventory")
	if game_state.owned_cards.size() != before_count - 1:
		_fail("evolve inventory count should net -1; before %d after %d" % [before_count, game_state.owned_cards.size()])
	if int(game_state.player_profile.get("gold", 0)) != before_gold - cost:
		_fail("evolve gold did not subtract exact cost")

	_restore_save_bytes(original_save_bytes)
	game_state.load_persistent_state()
	_pass("synthetic evolve roundtrip consumes two cards, adds upgraded stats, subtracts gold, and restores save")


func _check_special_evolve_pair(game_state: Node, original_save_bytes: PackedByteArray) -> void:
	var catalog: Variant = game_state.get("card_catalog")
	if catalog == null or not catalog.has_method("find_card_by_name"):
		_fail("special evolve pair missing card catalog lookup")
		return
	var source_catalog := _catalog_card_by_name(catalog, "Scout")
	var material_catalog := _catalog_card_by_name(catalog, "Gunner")
	var expected_catalog := _catalog_card_by_name(catalog, "Assassin")
	if source_catalog.is_empty() or material_catalog.is_empty() or expected_catalog.is_empty():
		_fail("special evolve pair test could not resolve Scout/Gunner/Assassin catalog cards")
		return
	var existing_ids := {}
	for card_variant in game_state.owned_cards:
		if card_variant is Dictionary:
			existing_ids[int((card_variant as Dictionary).get("id", -1))] = true
	var owned_id := 991001
	while existing_ids.has(owned_id) or existing_ids.has(owned_id + 1):
		owned_id += 10
	var source_owned := _synthetic_owned_card(source_catalog, owned_id)
	var material_owned := _synthetic_owned_card(material_catalog, owned_id + 1)
	var filler_index := 0
	while game_state.owned_cards.size() + 2 + filler_index <= 4:
		var filler_catalog: Dictionary = catalog.get_all_cards()[filler_index % catalog.get_all_cards().size()] as Dictionary
		game_state.owned_cards.append(_synthetic_owned_card(filler_catalog, owned_id + 2 + filler_index))
		filler_index += 1
	game_state.owned_cards.append(source_owned)
	game_state.owned_cards.append(material_owned)
	var preview: Dictionary = game_state.get_evolve_preview(owned_id, owned_id + 1)
	if preview.is_empty() or not preview.has("result_card"):
		_restore_save_bytes(original_save_bytes)
		game_state.load_persistent_state()
		_fail("special evolve pair preview returned empty for Scout + Gunner")
		return
	if int(preview.get("result_card", {}).get("catalog_id", preview.get("result_card", {}).get("asset_id", 0))) != int(expected_catalog.get("catalog_id", 0)):
		_restore_save_bytes(original_save_bytes)
		game_state.load_persistent_state()
		_fail("special evolve pair preview did not resolve Scout + Gunner into Assassin")
		return
	var cost: int = int(preview.get("cost", 0))
	game_state.player_profile["gold"] = maxi(int(game_state.player_profile.get("gold", 0)), cost + 1)
	var evolve_result: Dictionary = game_state.evolve_owned_cards(owned_id, owned_id + 1)
	if evolve_result.is_empty():
		_restore_save_bytes(original_save_bytes)
		game_state.load_persistent_state()
		_fail("special evolve pair execute returned empty for Scout + Gunner")
		return
	if int(evolve_result.get("result_card", {}).get("catalog_id", evolve_result.get("result_card", {}).get("asset_id", 0))) != int(expected_catalog.get("catalog_id", 0)):
		_restore_save_bytes(original_save_bytes)
		game_state.load_persistent_state()
		_fail("special evolve pair execute produced the wrong result card")
		return
	_restore_save_bytes(original_save_bytes)
	game_state.load_persistent_state()
	_pass("special evolve pair resolves Scout + Gunner into Assassin")


func _check_terminal_evolve_cards(game_state: Node, original_save_bytes: PackedByteArray) -> void:
	var catalog: Variant = game_state.get("card_catalog")
	if catalog == null or not catalog.has_method("find_card_by_name"):
		_fail("terminal evolve card check missing card catalog lookup")
		return
	var terminal_catalog := _catalog_card_by_name(catalog, "Jungle Hunter")
	if terminal_catalog.is_empty():
		_fail("terminal evolve card check could not resolve Jungle Hunter")
		return
	var existing_ids := {}
	for card_variant in game_state.owned_cards:
		if card_variant is Dictionary:
			existing_ids[int((card_variant as Dictionary).get("id", -1))] = true
	var owned_id := 992001
	while existing_ids.has(owned_id):
		owned_id += 10
	game_state.owned_cards.append(_synthetic_owned_card(terminal_catalog, owned_id))
	var preview: Dictionary = game_state.get_evolve_preview(owned_id)
	if not preview.is_empty():
		_restore_save_bytes(original_save_bytes)
		game_state.load_persistent_state()
		_fail("terminal evolve card Jungle Hunter still returned an evolve preview")
		return
	for card_variant in game_state.get_evolve_source_cards():
		if card_variant is not Dictionary:
			continue
		var card := card_variant as Dictionary
		if str(card.get("name", "")) == "Jungle Hunter":
			_restore_save_bytes(original_save_bytes)
			game_state.load_persistent_state()
			_fail("terminal evolve card Jungle Hunter still appears in evolve-ready source cards")
			return
	_restore_save_bytes(original_save_bytes)
	game_state.load_persistent_state()
	_pass("terminal evolve cards stay out of the evolve preview/source flow")


func _catalog_card_by_name(catalog: Variant, card_name: String) -> Dictionary:
	if catalog == null or not catalog.has_method("find_card_by_name"):
		return {}
	return catalog.find_card_by_name(card_name)


func _synthetic_owned_card(catalog_card: Dictionary, owned_id: int) -> Dictionary:
	var card := catalog_card.duplicate(true)
	var catalog_id := int(card.get("catalog_id", card.get("id", owned_id)))
	card["id"] = owned_id
	card["catalog_id"] = catalog_id
	card["asset_id"] = int(card.get("asset_id", catalog_id))
	card["level"] = 1
	card["card_exp"] = 0
	card["max_level"] = maxi(int(card.get("max_level", 10)), 1)
	return card


func _check_equipment_state(game_state: Node) -> void:
	var equipment_entries: Array = game_state.get_owned_equipment_entries()
	var owned_cards := {}
	for card_variant in game_state.get_owned_cards_snapshot():
		if card_variant is Dictionary:
			owned_cards[int((card_variant as Dictionary).get("id", -1))] = true

	var equipment_uids := {}
	for entry_variant in equipment_entries:
		if entry_variant is not Dictionary:
			_fail("equipment inventory contains a non-dictionary entry")
			continue
		var entry := entry_variant as Dictionary
		var uid := int(entry.get("uid", -1))
		if uid <= 0:
			_fail("equipment entry has invalid uid")
		if equipment_uids.has(uid):
			_fail("duplicate equipment uid: %d" % uid)
		equipment_uids[uid] = true
		if int(entry.get("item_id", 0)) <= 0:
			_fail("equipment uid %d has invalid item_id" % uid)
		if game_state.get_item_manifest_for_uid(uid).is_empty():
			_fail("equipment uid %d does not resolve to item manifest" % uid)

	var equipped_map: Dictionary = game_state.get_equipped_items_map()
	for raw_card_id in equipped_map.keys():
		var card_id := int(raw_card_id)
		if card_id <= 0:
			_fail("equipped items map has invalid card key: %s" % str(raw_card_id))
			continue
		if not owned_cards.has(card_id):
			_fail("equipment assigned to unowned card id: %d" % card_id)
		var slots: Array = game_state.get_card_equipped_uids(card_id)
		for raw_uid in slots:
			var uid := int(raw_uid)
			if uid < 0:
				continue
			if not equipment_uids.has(uid):
				_fail("card %d has equipped missing uid %d" % [card_id, uid])
	if equipment_entries.is_empty():
		_warn("equipment inventory is empty; equip/sell paths cannot be fully sampled")
	else:
		_pass("equipment inventory and equipped uid map are internally consistent")


func _check_save_export_import(game_state: Node, original_save_bytes: PackedByteArray) -> void:
	var before_profile: Dictionary = game_state.get_player_profile_snapshot()
	var before_owned_count: int = game_state.get_owned_cards_snapshot().size()
	var before_equipment_count: int = game_state.get_owned_equipment_entries().size()

	var export_result: Dictionary = game_state.export_save_to_path(EXPORT_CHECK_PATH)
	if not _safe_bool(export_result.get("ok", false)):
		_fail("save export failed: %s" % str(export_result.get("error", "")))
		return
	if not FileAccess.file_exists(EXPORT_CHECK_PATH):
		_fail("save export reported ok but file does not exist")
		return

	var exported := _read_json(EXPORT_CHECK_PATH)
	for key in ["version", "player_profile", "owned_cards", "active_party", "owned_equipment"]:
		if not exported.has(key):
			_fail("exported save missing key: %s" % key)

	var import_result: Dictionary = game_state.import_save_from_path(EXPORT_CHECK_PATH)
	if not _safe_bool(import_result.get("ok", false)):
		_fail("save import from exported payload failed: %s" % str(import_result.get("error", "")))
		_restore_save_bytes(original_save_bytes)
		return

	var after_profile: Dictionary = game_state.get_player_profile_snapshot()
	if int(after_profile.get("gold", -1)) != int(before_profile.get("gold", -2)):
		_fail("gold changed during export/import roundtrip")
	if int(after_profile.get("gems", -1)) != int(before_profile.get("gems", -2)):
		_fail("gems changed during export/import roundtrip")
	if game_state.get_owned_cards_snapshot().size() != before_owned_count:
		_fail("owned card count changed during export/import roundtrip")
	if game_state.get_owned_equipment_entries().size() != before_equipment_count:
		_fail("owned equipment count changed during export/import roundtrip")

	_restore_save_bytes(original_save_bytes)
	_pass("save export/import roundtrip preserved currencies and inventory counts")


func _check_gem_budget(game_state: Node) -> void:
	var budget: Dictionary = game_state.get_gem_budget_snapshot()
	if budget.is_empty():
		_fail("gem budget snapshot is empty")
		return
	for key in ["daily_reset_stamp", "weekly_reset_stamp", "shop_daily_bonus_claimed"]:
		if not budget.has(key):
			_fail("gem budget missing key: %s" % key)
	_pass("gem budget/economy snapshot resolves daily and weekly state")


func _check_mission_builds() -> void:
	var mission_a = QuestCampaignCatalogScript.build_mission("land1", 1, 0)
	var mission_b = QuestCampaignCatalogScript.build_mission("land2", 1, 0)
	var mission_c = QuestCampaignCatalogScript.build_mission("land3", 1, 0)
	for mission in [mission_a, mission_b, mission_c]:
		if mission == null:
			_fail("quest mission build returned null")
			continue
		if mission.stage_entries.is_empty():
			_fail("quest mission has no stage entries: %s" % mission.mission_name)
		if mission.repeatable_reward_rows.is_empty():
			_fail("quest mission has no repeatable reward rows: %s" % mission.mission_name)
		if mission.base_gold_reward < 0 or mission.base_xp_reward < 0:
			_fail("quest mission has negative base rewards: %s" % mission.mission_name)
	_pass("Brikeaz, Lysis, and Trials mission build paths return stages and rewards")


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	return parsed if parsed is Dictionary else {}


func _safe_int(value: Variant, fallback: int = 0) -> int:
	match typeof(value):
		TYPE_INT:
			return value
		TYPE_FLOAT:
			return int(round(value))
		TYPE_BOOL:
			return 1 if value else 0
		TYPE_STRING, TYPE_STRING_NAME:
			var text := str(value).strip_edges()
			if text == "" or not text.is_valid_int():
				return fallback
			return int(text)
		_:
			return fallback


func _restore_save_bytes(bytes: PackedByteArray) -> void:
	if bytes.is_empty():
		if FileAccess.file_exists(SAVE_DATA_PATH):
			var absolute_path := ProjectSettings.globalize_path(SAVE_DATA_PATH)
			DirAccess.remove_absolute(absolute_path)
		return
	var file := FileAccess.open(SAVE_DATA_PATH, FileAccess.WRITE)
	if file == null:
		_warn("could not restore save bytes after import probe")
		return
	file.store_buffer(bytes)


func _print_report() -> void:
	print("SYSTEM_INTEGRITY_REPORT")
	for message in _passes:
		print("PASS: %s" % message)
	for message in _warnings:
		print("WARN: %s" % message)
	for message in _failures:
		print("FAIL: %s" % message)
	if _failures.is_empty():
		print("SYSTEM_INTEGRITY_OK")
	else:
		print("SYSTEM_INTEGRITY_FAIL")
