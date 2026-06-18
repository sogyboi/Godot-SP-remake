extends SceneTree

const GameStateScript = preload("res://scripts/game_state.gd")

const BAD_TEST_IDS: Array[int] = [
	317, 318, 319, 320, 321,
	322, 323, 324, 325, 326,
	327, 328, 329, 330, 331,
	332, 333, 334, 335, 336,
]
const STARTER_CATALOG_ID := 117 # Barbaric Warrior, first starter seed card.
const STARTER_COUNT := 20
const MIN_TEST_GOLD := 200000


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := _get_or_create_game_state()
	await process_frame
	await process_frame

	var removed_count := _remove_bad_test_cards(game_state)
	var granted_ids: Array[int] = []
	for _index in range(STARTER_COUNT):
		var owned_card: Dictionary = game_state._grant_card_from_catalog_id_internal(STARTER_CATALOG_ID)
		if owned_card.is_empty():
			push_error("Failed to grant starter card catalog id %d." % STARTER_CATALOG_ID)
			quit(1)
			return
		granted_ids.append(int(owned_card.get("id", -1)))

	var old_gold := int(game_state.player_profile.get("gold", 0))
	game_state.player_profile["gold"] = maxi(old_gold, MIN_TEST_GOLD)
	game_state.save_game()
	game_state.player_profile_changed.emit()
	game_state.party_changed.emit()
	game_state.equipment_inventory_changed.emit()

	var starter_card: Dictionary = game_state.card_catalog.find_card_by_id(STARTER_CATALOG_ID)
	var target_id := int(starter_card.get("upgrade_to_id", 0))
	var target_card: Dictionary = game_state.card_catalog.find_card_by_id(target_id)
	print("STARTER_EVOLVE_TEST_GRANT_OK")
	print("removed_bad_test_cards=%d" % removed_count)
	print("starter_catalog_id=%d" % STARTER_CATALOG_ID)
	print("starter_name=%s" % str(starter_card.get("name", "Unknown")))
	print("target_catalog_id=%d" % target_id)
	print("target_name=%s" % str(target_card.get("name", "Unknown")))
	print("copies_granted=%d" % granted_ids.size())
	print("owned_ids=%s" % str(granted_ids))
	print("gold_before=%d" % old_gold)
	print("gold_after=%d" % int(game_state.player_profile.get("gold", 0)))
	quit(0)


func _get_or_create_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		return existing
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	root.add_child(game_state)
	return game_state


func _remove_bad_test_cards(game_state: Node) -> int:
	var bad_lookup := {}
	for card_id in BAD_TEST_IDS:
		bad_lookup[int(card_id)] = true

	var kept_cards: Array = []
	var removed_count := 0
	for card_variant in game_state.owned_cards:
		if card_variant is not Dictionary:
			kept_cards.append(card_variant)
			continue
		var card := card_variant as Dictionary
		var owned_id := int(card.get("id", -1))
		if bad_lookup.has(owned_id):
			removed_count += 1
			game_state.clear_new_marker_for_owned_card(owned_id)
		else:
			kept_cards.append(card)
	game_state.owned_cards = kept_cards
	game_state._clear_equipment_assignments_for_card_ids(BAD_TEST_IDS)
	_remove_ids_from_party(game_state.active_party, bad_lookup)
	_remove_ids_from_party(game_state.hellgate_party, bad_lookup)
	_remove_ids_from_party(game_state.guild_party, bad_lookup)
	_remove_ids_from_party(game_state.guild_explorer_party, bad_lookup)
	return removed_count


func _remove_ids_from_party(party: Array, bad_lookup: Dictionary) -> void:
	for index in party.size():
		var entry = party[index]
		var owned_id := int(entry.get("id", -1)) if entry is Dictionary else int(entry)
		if bad_lookup.has(owned_id):
			party[index] = null
