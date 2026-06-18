extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")


func _initialize() -> void:
	var state := GameStateScript.new()
	state.set_meta("codex_disable_persistence", true)

	var changed := bool(state.call("_apply_state_data", {
		"version": 13,
		"player_profile": {
			"level": 1,
			"exp": 0,
			"exp_to_next": 120,
			"username": "Player",
			"profile_setup_complete": false,
		},
		"owned_cards": [
			_unknown_card(),
			_unknown_card(),
			_unknown_card(),
			_unknown_card(),
		],
		"active_party": [-1, -1, -1, -1],
	}))
	_expect(changed, "Broken Unknown Card save should be marked for repair/resave.")

	var owned_cards: Array = state.call("get_owned_cards_snapshot")
	_expect(owned_cards.size() >= 4, "Seed owned cards should be restored.")
	for card_variant in owned_cards:
		_expect(card_variant is Dictionary, "Owned card entry should be a dictionary.")
		var card := card_variant as Dictionary
		var owned_id := int(card.get("id", -1))
		var catalog_id := int(card.get("catalog_id", card.get("asset_id", -1)))
		var card_name := str(card.get("name", "")).strip_edges()
		_expect(owned_id > 0, "Owned card should have a positive owned id.")
		_expect(catalog_id > 0, "Owned card should have a positive catalog id.")
		_expect(card_name != "" and card_name.to_lower() != "unknown card", "Owned card should have a resolved name.")
		_expect(int(card.get("atk", 0)) > 0, "Starter combat card should have positive ATK.")
		_expect(int(card.get("hp", 0)) > 0, "Starter combat card should have positive HP.")
		_expect(str(card.get("card_art_path", "")).strip_edges() != "", "Starter card should resolve card art.")
		_expect(str(card.get("unit_path", "")).strip_edges() != "", "Starter card should resolve unit art.")

	var party_cards: Array = state.call("get_active_party_cards")
	_expect(party_cards.size() == 4, "Active party should refill all four starter colors.")
	for party_card_variant in party_cards:
		_expect(party_card_variant is Dictionary, "Party slot should hold a card dictionary.")
		var party_card := party_card_variant as Dictionary
		_expect(int(party_card.get("id", -1)) > 0, "Party card should use a valid owned id.")
		_expect(str(party_card.get("unit_path", "")).strip_edges() != "", "Party card should resolve unit art for chibis.")

	var payload: Dictionary = state.call("get_active_party_battle_payload")
	_expect(int(payload.get("max_health", 0)) > 0, "Repaired party should produce battle HP.")
	var attacks: Dictionary = payload.get("attacks", {})
	for color in ["red", "blue", "green", "yellow"]:
		_expect(int(attacks.get(color, 0)) > 0, "Repaired party should produce %s ATK." % color)

	state.queue_free()
	print("NEW_ACCOUNT_INVALID_OWNED_CARDS_REPAIR_SMOKE_OK")
	quit(0)


func _unknown_card() -> Dictionary:
	return {
		"id": -1,
		"catalog_id": -1,
		"asset_id": -1,
		"name": "Unknown Card",
		"color": "red",
		"class": "",
		"type": "",
		"atk": 0,
		"hp": 0,
		"cost": 0,
		"rarity": "N",
		"level": 1,
		"max_level": 10,
		"card_art_path": "",
		"art_path": "",
		"unit_path": "",
	}


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	push_error(message)
	quit(1)
