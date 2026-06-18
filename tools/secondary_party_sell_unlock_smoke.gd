extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := _get_or_create_game_state()
	var target_card := _secondary_only_target_card(game_state)
	if target_card.is_empty():
		_fail("could not find or add a secondary-only card for sell-unlock smoke")
	else:
		_check_secondary_party_sale_cleanup(game_state, target_card)
	_check_active_party_hard_lock(game_state)

	if _failures.is_empty():
		print("SECONDARY_PARTY_SELL_UNLOCK_SMOKE_OK")
		quit(0)
		return
	for failure: String in _failures:
		push_error("FAIL: %s" % failure)
	print("SECONDARY_PARTY_SELL_UNLOCK_SMOKE_FAIL")
	quit(1)


func _get_or_create_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.set_meta("codex_disable_persistence", true)
		return existing
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta("codex_disable_persistence", true)
	root.add_child(game_state)
	return game_state


func _secondary_only_target_card(game_state: Node) -> Dictionary:
	var active_lookup := {}
	if game_state.has_method("get_active_party_card_ids"):
		for id_variant: Variant in game_state.get_active_party_card_ids():
			var active_id := int(id_variant)
			if active_id > 0:
				active_lookup[active_id] = true
	for card_variant: Variant in _owned_cards(game_state):
		if card_variant is not Dictionary:
			continue
		var card := card_variant as Dictionary
		var owned_id := int(card.get("id", -1))
		if owned_id > 0 and not active_lookup.has(owned_id) and _is_assignable(game_state, card):
			return card.duplicate(true)
	if not game_state.has_method("add_owned_card_from_catalog_id"):
		return {}
	for catalog_id: int in range(1, 260):
		var added: Dictionary = game_state.add_owned_card_from_catalog_id(catalog_id)
		var added_id := int(added.get("id", -1))
		if added_id > 0 and not active_lookup.has(added_id) and _is_assignable(game_state, added):
			return added.duplicate(true)
	return {}


func _check_secondary_party_sale_cleanup(game_state: Node, target_card: Dictionary) -> void:
	_force_unlock_explorer_party(game_state)
	var target_id := int(target_card.get("id", -1))
	_expect(target_id > 0, "secondary target has an owned id")
	_expect(bool(game_state.set_battle_party_slot(0, target_id, false)), "target can be assigned to Battle Party")
	_expect(bool(game_state.set_hellgate_party_slot(0, target_id, false)), "target can be assigned to Hellgate Party")
	_expect(bool(game_state.set_guild_party_slot(0, target_id, false)), "target can be assigned to Guild Party")
	_expect(bool(game_state.set_guild_explorer_party_slot(0, target_id, false)), "target can be assigned to Explorer Party")
	var memberships: Array = game_state.get_owned_card_party_memberships(target_id) if game_state.has_method("get_owned_card_party_memberships") else []
	_expect(memberships.has("BATTLE") and memberships.has("HELLGATE") and memberships.has("GUILD") and memberships.has("EXPLORER"), "secondary assignments still report card memberships")
	_expect(not bool(game_state.is_owned_card_locked_for_destruction(target_id)), "secondary-only card is not hard locked from selling")

	var sale_total := int(game_state.sell_owned_cards([target_id])) if game_state.has_method("sell_owned_cards") else 0
	_expect(sale_total > 0, "secondary-only card can be sold")
	_expect(game_state.get_owned_card_by_id(target_id).is_empty(), "sold secondary-only card leaves owned inventory")
	_expect(not _party_has_id(game_state.get("battle_party"), target_id), "Battle Party reference is cleared after sale")
	_expect(not _party_has_id(game_state.get("hellgate_party"), target_id), "Hellgate Party reference is cleared after sale")
	_expect(not _party_has_id(game_state.get("guild_party"), target_id), "Guild Party reference is cleared after sale")
	_expect(not _party_has_id(game_state.get("guild_explorer_party"), target_id), "Explorer Party reference is cleared after sale")
	var battle_state: Dictionary = game_state.get("player_profile").get("battle_mode_state", {}) if game_state.get("player_profile") is Dictionary else {}
	var battle_ids: Array = battle_state.get("battle_party_ids", []) if battle_state.get("battle_party_ids", []) is Array else []
	_expect(battle_ids.is_empty() or not battle_ids.has(target_id), "persisted Battle Party ids are cleared after sale")


func _force_unlock_explorer_party(game_state: Node) -> void:
	var guild_state: Dictionary = game_state.get("guild_state") if game_state.get("guild_state") is Dictionary else {}
	var explorer: Dictionary = guild_state.get("explorer", {}) if guild_state.get("explorer", {}) is Dictionary else {}
	explorer["active"] = false
	explorer["mission_id"] = ""
	explorer["started_at"] = 0
	explorer["ready_at"] = 0
	explorer["locked_party_ids"] = []
	explorer["slots"] = []
	guild_state["explorer"] = explorer
	game_state.set("guild_state", guild_state)


func _check_active_party_hard_lock(game_state: Node) -> void:
	var active_ids: Array = game_state.get_active_party_card_ids() if game_state.has_method("get_active_party_card_ids") else []
	for id_variant: Variant in active_ids:
		var owned_id := int(id_variant)
		if owned_id <= 0:
			continue
		_expect(bool(game_state.is_owned_card_locked_for_destruction(owned_id)), "normal party card stays hard locked")
		var sale_total := int(game_state.sell_owned_cards([owned_id])) if game_state.has_method("sell_owned_cards") else 0
		_expect(sale_total == 0, "normal party card cannot be sold")
		_expect(not game_state.get_owned_card_by_id(owned_id).is_empty(), "normal party card remains owned after blocked sale")
		return
	_fail("could not find an active party card for hard-lock smoke")


func _owned_cards(game_state: Node) -> Array:
	var cards: Variant = game_state.get("owned_cards")
	return cards if cards is Array else []


func _is_assignable(game_state: Node, card: Dictionary) -> bool:
	return bool(game_state.is_party_assignable_card(card)) if game_state.has_method("is_party_assignable_card") else true


func _party_has_id(party_cards: Variant, target_id: int) -> bool:
	if party_cards is not Array:
		return false
	for card_variant: Variant in party_cards:
		if card_variant is not Dictionary:
			continue
		if int((card_variant as Dictionary).get("id", -1)) == target_id:
			return true
	return false


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	if _failures.has(message):
		return
	_failures.append(message)
