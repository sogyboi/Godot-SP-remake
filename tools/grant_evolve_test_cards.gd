extends SceneTree

const GameStateScript = preload("res://scripts/game_state.gd")

const CARD_COUNT := 20
const MIN_TEST_GOLD := 200000


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := _get_or_create_game_state()
	await process_frame
	await process_frame

	var catalog: Variant = game_state.get("card_catalog")
	if catalog == null or not catalog.has_method("get_all_cards"):
		push_error("Card catalog is unavailable.")
		quit(1)
		return

	var source_card := _find_same_card_evolve_candidate(game_state, catalog)
	if source_card.is_empty():
		push_error("Could not find a same-card evolve candidate.")
		quit(1)
		return

	var catalog_id := int(source_card.get("catalog_id", source_card.get("id", -1)))
	var granted_ids: Array[int] = []
	for _index in range(CARD_COUNT):
		var owned_card: Dictionary = game_state.add_owned_card_from_catalog_id(catalog_id)
		if owned_card.is_empty():
			push_error("Failed to grant evolve test card catalog id %d." % catalog_id)
			quit(1)
			return
		granted_ids.append(int(owned_card.get("id", -1)))

	var old_gold := int(game_state.player_profile.get("gold", 0))
	game_state.player_profile["gold"] = maxi(old_gold, MIN_TEST_GOLD)
	game_state.save_game()
	game_state.player_profile_changed.emit()
	game_state.party_changed.emit()

	var target_id := int(source_card.get("upgrade_to_id", 0))
	var target_card: Dictionary = catalog.find_card_by_id(target_id)
	print("EVOLVE_TEST_GRANT_OK")
	print("catalog_id=%d" % catalog_id)
	print("card_name=%s" % str(source_card.get("name", "Unknown")))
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


func _find_same_card_evolve_candidate(game_state: Node, catalog: Variant) -> Dictionary:
	for card_variant in catalog.get_all_cards():
		if card_variant is not Dictionary:
			continue
		var card := (card_variant as Dictionary).duplicate(true)
		var catalog_id := int(card.get("catalog_id", card.get("id", -1)))
		var target_id := int(card.get("upgrade_to_id", 0))
		if catalog_id <= 0 or target_id <= 0:
			continue
		if catalog.find_card_by_id(target_id).is_empty():
			continue
		var material_ids: Array = game_state._evolve_material_catalog_ids(card)
		if material_ids.has(catalog_id):
			return card
	return {}
