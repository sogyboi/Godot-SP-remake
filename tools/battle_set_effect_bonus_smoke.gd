extends SceneTree

const BattleScene := preload("res://scenes/battlescene.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")
const CardSetCatalogScript := preload("res://scripts/card_set_catalog.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := _create_isolated_game_state()
	if game_state == null:
		_failures.append("Could not create isolated GameState; set-effect smoke cannot run.")
		_finish("BATTLE_SET_EFFECT_BONUS_SMOKE_OK", "BATTLE_SET_EFFECT_BONUS_SMOKE_FAIL")
		return
	var catalog := CardSetCatalogScript.new()
	for set_type in range(1, 13):
		_check_set_type(game_state, catalog, set_type)
	_check_timed_type4_runtime(game_state, catalog)
	_check_enemy_debuff_runtime(game_state, catalog, 11, true)
	_check_enemy_debuff_runtime(game_state, catalog, 12, false)
	_check_reward_bonus(game_state, catalog)
	if is_instance_valid(game_state):
		game_state.queue_free()
	await process_frame
	_finish("BATTLE_SET_EFFECT_BONUS_SMOKE_OK", "BATTLE_SET_EFFECT_BONUS_SMOKE_FAIL")


func _check_set_type(game_state: Node, catalog: Object, set_type: int) -> void:
	var row := _first_row_for_type(catalog, set_type)
	if row.is_empty():
		return
	var cards := _party_for_row(game_state, row)
	var category := int(row.get("category_bit", CardSetCatalogScript.CATEGORY_ALL))
	var base_payload: Dictionary = game_state.call("build_party_payload_from_cards", cards, 0)
	var payload: Dictionary = game_state.call("build_party_payload_from_cards", cards, category)
	var summary := _as_dictionary(payload.get("set_bonus_summary", {}))
	_expect(_active_sets_include_row(payload, row), "Set type %d did not activate its completed row." % set_type)
	match set_type:
		1:
			_expect(_summary_class_bonus(summary, "class_atk_percent", 3) > 0.0, "Type 1 did not summarize Archer ATK.")
			_expect_class_stat_delta(payload, base_payload, 3, "battle_attack", "Archer ATK")
		2:
			_expect(_summary_class_bonus(summary, "class_atk_percent", 4) > 0.0, "Type 2 did not summarize Thief ATK.")
			_expect_class_stat_delta(payload, base_payload, 4, "battle_attack", "Thief ATK")
		3:
			_expect(float(summary.get("party_atk_percent", 0.0)) > 0.0, "Type 3 did not summarize party ATK.")
			_expect(_attack_total(payload) > _attack_total(base_payload), "Type 3 did not increase party attack.")
		4:
			_expect(float(summary.get("timed_party_atk_percent", 0.0)) > 0.0 or float(summary.get("party_atk_percent", 0.0)) > 0.0, "Type 4 did not summarize party ATK.")
			_expect(_has_effect_family(payload, "timed_party_atk_percent") or _attack_total(payload) > _attack_total(base_payload), "Type 4 did not expose timed or permanent party ATK.")
		5:
			_expect(float(payload.get("legend_stone_set_bonus_percent", 0.0)) > 0.0, "Type 5 did not expose Spirit Stone set bonus.")
			_expect(float(payload.get("legend_stone_attribute_bonus_percent", 0.0)) > 0.0, "Type 5 did not compute a Spirit Stone attribute delta.")
			_expect(_attack_total(payload) > _attack_total(base_payload), "Type 5 did not increase attack through equipped Spirit Stones.")
			_expect(_health_total(payload) > _health_total(base_payload), "Type 5 did not increase HP through equipped Spirit Stones.")
		6:
			_expect(float(summary.get("party_atk_percent", 0.0)) > 0.0 and float(summary.get("party_hp_percent", 0.0)) > 0.0, "Type 6 did not summarize party ATK/HP.")
			_expect(_attack_total(payload) > _attack_total(base_payload), "Type 6 did not increase party attack.")
			_expect(_health_total(payload) > _health_total(base_payload), "Type 6 did not increase party HP.")
		7:
			_expect(float(summary.get("party_hp_percent", 0.0)) > 0.0, "Type 7 did not summarize party HP.")
			_expect(_health_total(payload) > _health_total(base_payload), "Type 7 did not increase party HP.")
		8:
			_expect(_summary_class_bonus(summary, "class_hp_percent", 1) > 0.0, "Type 8 did not summarize Warrior HP.")
			_expect_class_stat_delta(payload, base_payload, 1, "battle_health", "Warrior HP")
		9:
			_expect(_summary_class_bonus(summary, "class_hp_percent", 2) > 0.0, "Type 9 did not summarize Mage HP.")
			_expect_class_stat_delta(payload, base_payload, 2, "battle_health", "Mage HP")
		10:
			_expect(float(payload.get("quest_reward_bonus_percent", 0.0)) > 0.0, "Type 10 did not expose quest reward bonus.")
		11:
			_expect(_has_effect_family(payload, "enemy_atk_down_percent") and _has_effect_family(payload, "enemy_hp_down_percent"), "Type 11 did not expose enemy ATK/HP down effects.")
		12:
			_expect(_has_effect_family(payload, "enemy_atk_down_percent"), "Type 12 did not expose enemy ATK down effect.")


func _check_timed_type4_runtime(game_state: Node, catalog: Object) -> void:
	var row := _first_timed_type4_row(catalog)
	var cards := _party_for_row(game_state, row)
	var payload: Dictionary = game_state.call("build_party_payload_from_cards", cards, int(row.get("category_bit", CardSetCatalogScript.CATEGORY_ALL)))
	var card := _first_payload_card(payload)
	if card.is_empty():
		_failures.append("Timed type 4 payload had no battle card.")
		return
	var raw_attack := _safe_int(card.get("battle_attack", card.get("atk", 0)), 0)
	var battle := BattleScene.instantiate()
	battle.call("_register_party_set_effects", payload.get("set_effects", []))
	battle.call("_apply_party_battle_skill_effects")
	var boosted_attack := int(battle.call("_battle_attack_from_card_dict", card))
	_expect(boosted_attack > raw_attack, "Timed type 4 did not boost card attack during its active turns.")
	_expect(int(battle.get("timed_party_attack_set_turns_remaining")) == CardSetCatalogScript.TIMED_PARTY_ATTACK_TURNS, "Timed type 4 did not start with three turns.")
	for _index in range(CardSetCatalogScript.TIMED_PARTY_ATTACK_TURNS):
		battle.call("_tick_party_passive_turn_effects")
	_expect(int(battle.get("timed_party_attack_set_turns_remaining")) == 0, "Timed type 4 did not expire after three turns.")
	_expect(int(battle.call("_battle_attack_from_card_dict", card)) == raw_attack, "Timed type 4 attack boost stayed active after expiry.")
	battle.queue_free()


func _check_enemy_debuff_runtime(game_state: Node, catalog: Object, set_type: int, expect_hp_cut: bool) -> void:
	var row := _first_row_for_type(catalog, set_type)
	var cards := _party_for_row(game_state, row)
	var payload: Dictionary = game_state.call("build_party_payload_from_cards", cards, int(row.get("category_bit", CardSetCatalogScript.CATEGORY_ALL)))
	var battle := BattleScene.instantiate()
	battle.call("_register_party_set_effects", payload.get("set_effects", []))
	battle.call("_apply_party_battle_skill_effects")
	_expect(float(battle.get("enemy_attack_reduction_ratio")) > 0.0, "Type %d did not register enemy attack reduction." % set_type)
	if expect_hp_cut:
		_expect(float(battle.get("passive_enemy_hp_cut_ratio")) > 0.0, "Type %d did not register enemy HP reduction." % set_type)
	else:
		_expect(float(battle.get("passive_enemy_hp_cut_ratio")) == 0.0, "Type %d should not register enemy HP reduction." % set_type)
	battle.queue_free()


func _check_reward_bonus(game_state: Node, catalog: Object) -> void:
	var row := _first_row_for_type(catalog, 10)
	var cards := _party_for_row(game_state, row)
	var payload: Dictionary = game_state.call("build_party_payload_from_cards", cards, int(row.get("category_bit", CardSetCatalogScript.CATEGORY_ALL)))
	var result: Dictionary = game_state.call("commit_battle_victory_rewards", {"party_payload": payload}, {}, 100, 100, false, 0)
	_expect(_safe_int(result.get("exp_reward", 0), 0) > 100, "Type 10 set did not increase exp reward.")
	_expect(_safe_int(result.get("gold_reward", 0), 0) > 100, "Type 10 set did not increase gold reward.")
	var granted: Array = result.get("granted_rewards", []) if result.get("granted_rewards", []) is Array else []
	var saw_set_bonus := false
	for reward_variant in granted:
		var reward := _as_dictionary(reward_variant)
		saw_set_bonus = saw_set_bonus or str(reward.get("grant_kind", "")) == "set_bonus"
	_expect(saw_set_bonus, "Type 10 reward summary did not include a Set Bonus line.")


func _create_isolated_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.queue_free()
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta("codex_disable_persistence", true)
	root.add_child(game_state)
	var profile: Dictionary = game_state.call("_sanitize_player_profile", {})
	profile["legend_slots"] = [1, 5, 9, 0]
	game_state.set("player_profile", profile)
	return game_state


func _first_row_for_type(catalog: Object, set_type: int) -> Dictionary:
	for row_variant in catalog.call("get_set_rows"):
		var row := _as_dictionary(row_variant)
		if int(row.get("type", 0)) == set_type:
			return row
	_failures.append("Could not find recovered set type %d." % set_type)
	return {}


func _first_timed_type4_row(catalog: Object) -> Dictionary:
	for row_variant in catalog.call("get_set_rows"):
		var row := _as_dictionary(row_variant)
		if int(row.get("type", 0)) != 4:
			continue
		var text := "%s %s" % [str(row.get("effect_text_en", "")), str(row.get("description_en", ""))]
		if text.to_lower().contains("3 turn"):
			return row
	_failures.append("Could not find timed type 4 set.")
	return {}


func _party_for_row(game_state: Node, row: Dictionary) -> Array:
	var cards: Array = []
	var slots: Array = row.get("slots", []) if row.get("slots", []) is Array else []
	for slot_variant in slots:
		var slot := _as_dictionary(slot_variant)
		var catalog_id := int(slot.get("primary_id", 0))
		if catalog_id <= 0:
			continue
		cards.append(_owned_card_for_catalog_id(game_state, catalog_id, 800000 + cards.size()))
	while cards.size() < 4:
		cards.append(null)
	return cards


func _owned_card_for_catalog_id(game_state: Node, catalog_id: int, owned_id: int) -> Dictionary:
	var card_catalog = game_state.get("card_catalog")
	var card: Dictionary = card_catalog.find_card_by_id(catalog_id) if card_catalog != null and card_catalog.has_method("find_card_by_id") else {}
	if card.is_empty():
		card = {"name": "Card %d" % catalog_id, "atk": 100, "hp": 200, "color": "red", "class": 1}
	card = card.duplicate(true)
	card["id"] = owned_id
	card["catalog_id"] = catalog_id
	card["asset_id"] = catalog_id
	return card


func _active_sets_include_row(payload: Dictionary, row: Dictionary) -> bool:
	var key := int(row.get("key", 0))
	for active_variant in _as_array(payload.get("active_card_sets", [])):
		var active := _as_dictionary(active_variant)
		if int(active.get("key", 0)) == key:
			return true
	return false


func _has_effect_family(payload: Dictionary, family: String) -> bool:
	for effect_variant in _as_array(payload.get("set_effects", [])):
		var effect := _as_dictionary(effect_variant)
		if str(effect.get("family", "")) == family:
			return true
	return false


func _summary_class_bonus(summary: Dictionary, key: String, class_id: int) -> float:
	var values := _as_dictionary(summary.get(key, {}))
	return float(values.get(class_id, values.get(str(class_id), 0.0)))


func _expect_class_stat_delta(payload: Dictionary, base_payload: Dictionary, class_id: int, stat_key: String, label: String) -> void:
	var payload_cards := _as_array(payload.get("cards", []))
	var base_cards := _as_array(base_payload.get("cards", []))
	var saw_class := false
	var saw_boost := false
	for index in range(mini(payload_cards.size(), base_cards.size())):
		var card := _as_dictionary(payload_cards[index])
		var base_card := _as_dictionary(base_cards[index])
		if card.is_empty() or base_card.is_empty():
			continue
		if _class_id_for_card(card) != class_id:
			continue
		saw_class = true
		if _safe_int(card.get(stat_key, 0), 0) > _safe_int(base_card.get(stat_key, 0), 0):
			saw_boost = true
	_expect(saw_class, "%s check had no matching class card." % label)
	_expect(saw_boost, "%s set did not increase matching class stat." % label)


func _attack_total(payload: Dictionary) -> int:
	var total := 0
	for card_variant in _as_array(payload.get("cards", [])):
		var card := _as_dictionary(card_variant)
		total += _safe_int(card.get("battle_attack", card.get("atk", 0)), 0)
	return total


func _health_total(payload: Dictionary) -> int:
	var total := 0
	for card_variant in _as_array(payload.get("cards", [])):
		var card := _as_dictionary(card_variant)
		total += _safe_int(card.get("battle_health", card.get("hp", 0)), 0)
	return total


func _first_payload_card(payload: Dictionary) -> Dictionary:
	for card_variant in _as_array(payload.get("cards", [])):
		var card := _as_dictionary(card_variant)
		if not card.is_empty():
			return card
	return {}


func _class_id_for_card(card: Dictionary) -> int:
	for key in ["class_id", "og_class_id"]:
		if card.has(key):
			var explicit := _safe_int(card.get(key, 0), 0)
			if explicit > 0:
				return explicit
	var class_value: Variant = card.get("class")
	if class_value is int or class_value is float:
		return int(class_value)
	var text := "%s %s %s" % [str(card.get("class", "")), str(card.get("type", "")), str(card.get("class_name", ""))]
	text = text.to_lower()
	if text.contains("war"):
		return 1
	if text.contains("wiz") or text.contains("mage"):
		return 2
	if text.contains("arch"):
		return 3
	if text.contains("thief") or text.contains("rogue"):
		return 4
	return 0


func _as_dictionary(value: Variant) -> Dictionary:
	return value as Dictionary if value is Dictionary else {}


func _as_array(value: Variant) -> Array:
	return value as Array if value is Array else []


func _safe_int(value: Variant, fallback: int = 0) -> int:
	match typeof(value):
		TYPE_INT:
			return int(value)
		TYPE_FLOAT:
			return int(round(value))
		TYPE_STRING:
			return int(str(value).to_int())
		_:
			return fallback


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _finish(ok_marker: String, fail_marker: String) -> void:
	if _failures.is_empty():
		print(ok_marker)
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print(fail_marker)
	quit(1)
