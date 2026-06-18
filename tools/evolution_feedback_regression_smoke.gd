extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")
const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var state := _create_game_state()
	await process_frame
	_check_game_state_recipe_gates(state)
	await _check_masked_leona_duplicate_evolve(state)
	await _check_menu_recipe_gates()

	if is_instance_valid(state):
		state.stop_menu_bgm()
		root.remove_child(state)
		state.queue_free()
	await process_frame

	if _failures.is_empty():
		print("EVOLUTION_FEEDBACK_REGRESSION_SMOKE_OK")
		quit(0)
		return
	for failure: String in _failures:
		push_error(failure)
	print("EVOLUTION_FEEDBACK_REGRESSION_SMOKE_FAIL")
	quit(1)


func _create_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		root.remove_child(existing)
		existing.queue_free()
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta("codex_disable_persistence", true)
	root.add_child(state)
	return state


func _check_game_state_recipe_gates(state: Node) -> void:
	_expect_state_recipes_empty(state, 197, "Coco")
	_expect_state_recipes_empty(state, 198, "Coco+")
	_expect_state_recipes_empty(state, 137, "Hell Guard")
	_expect_state_recipes_empty(state, 138, "Hell Guard+")
	_expect_state_recipes_available(state, 1, "Infantry")
	_expect_state_recipes_available(state, 2, "Infantry+")
	var masked := _catalog_card(state, 400)
	var material_ids: Array = state.call("_evolve_material_catalog_ids", masked)
	if material_ids != [400]:
		_fail("Masked Leona material ids were %s, expected duplicate Masked Leona [400]." % str(material_ids))


func _expect_state_recipes_empty(state: Node, catalog_id: int, label: String) -> void:
	var card := _catalog_card(state, catalog_id)
	var recipes: Array = state.call("_normalized_evolution_recipes", card)
	if not recipes.is_empty():
		_fail("%s still exposes GameState evolution recipes: %s" % [label, str(recipes)])


func _expect_state_recipes_available(state: Node, catalog_id: int, label: String) -> void:
	var card := _catalog_card(state, catalog_id)
	var recipes: Array = state.call("_normalized_evolution_recipes", card)
	if recipes.is_empty():
		_fail("%s lost its valid GameState evolution recipe." % label)


func _catalog_card(state: Node, catalog_id: int) -> Dictionary:
	var catalog: Variant = state.get("card_catalog")
	if catalog == null or not catalog.has_method("find_card_by_id"):
		_fail("GameState card catalog is unavailable.")
		return {}
	var card: Dictionary = catalog.find_card_by_id(catalog_id)
	if card.is_empty():
		_fail("Missing catalog card id %d." % catalog_id)
	return card


func _check_masked_leona_duplicate_evolve(state: Node) -> void:
	var profile: Dictionary = state.get_player_profile_snapshot()
	profile["gold"] = 999999
	state.set("player_profile", profile)
	state.set("active_party", [null, null, null, null, null])
	state.set("owned_cards", [
		_owned(9001, 400, "Masked Leona", 30),
		_owned(9002, 400, "Masked Leona", 1),
		_owned(9003, 1, "Infantry", 1),
		_owned(9004, 33, "Gunner", 1),
		_owned(9005, 53, "Scout", 1),
		_owned(9006, 77, "Thief", 1),
	])
	var preview: Dictionary = state.get_evolve_preview(9001, 9002)
	if preview.is_empty() or not preview.has("material_card"):
		_fail("Masked Leona duplicate pair did not produce an evolve preview.")
		return
	var result_card: Dictionary = preview.get("result_card", {})
	if int(result_card.get("catalog_id", result_card.get("asset_id", 0))) != 401:
		_fail("Masked Leona duplicate preview targets %s instead of Masked Leona+." % str(result_card))
		return
	var evolve_result: Dictionary = state.evolve_owned_cards(9001, 9002)
	if evolve_result.is_empty():
		_fail("Masked Leona duplicate evolve did not execute.")
		return
	var evolved_card: Dictionary = evolve_result.get("result_card", {})
	if int(evolved_card.get("catalog_id", evolved_card.get("asset_id", 0))) != 401:
		_fail("Masked Leona duplicate evolve produced %s instead of catalog 401." % str(evolved_card))
	var remaining_ids := {}
	var found_result := false
	for card_variant: Variant in state.get("owned_cards"):
		if card_variant is not Dictionary:
			continue
		var card := card_variant as Dictionary
		remaining_ids[int(card.get("id", 0))] = true
		if int(card.get("catalog_id", card.get("asset_id", 0))) == 401:
			found_result = true
	if remaining_ids.has(9001) or remaining_ids.has(9002):
		_fail("Masked Leona evolve did not consume source/material owned cards.")
	if not found_result:
		_fail("Masked Leona evolve did not add Masked Leona+ to owned cards.")


func _owned(owned_id: int, catalog_id: int, card_name: String, level: int) -> Dictionary:
	return {
		"id": owned_id,
		"catalog_id": catalog_id,
		"asset_id": catalog_id,
		"name": card_name,
		"level": level,
	}


func _check_menu_recipe_gates() -> void:
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	_expect_menu_recipes_empty(menu, 197, "Coco")
	_expect_menu_recipes_empty(menu, 137, "Hell Guard")
	_expect_menu_recipes_available(menu, 1, "Infantry")
	var masked := _menu_catalog_card(menu, 400)
	var material_ids: Array = menu.call("_evolve_material_catalog_ids_local", masked)
	if material_ids != [400]:
		_fail("Menu Masked Leona material ids were %s, expected [400]." % str(material_ids))
	root.remove_child(menu)
	menu.queue_free()
	await process_frame


func _expect_menu_recipes_empty(menu: Node, catalog_id: int, label: String) -> void:
	var recipes: Array = menu.call("_card_evolution_recipes_local", _menu_catalog_card(menu, catalog_id))
	if not recipes.is_empty():
		_fail("%s still exposes menu evolution recipes: %s" % [label, str(recipes)])


func _expect_menu_recipes_available(menu: Node, catalog_id: int, label: String) -> void:
	var recipes: Array = menu.call("_card_evolution_recipes_local", _menu_catalog_card(menu, catalog_id))
	if recipes.is_empty():
		_fail("%s lost its valid menu evolution recipe." % label)


func _menu_catalog_card(menu: Node, catalog_id: int) -> Dictionary:
	var cards_variant: Variant = menu.get("_catalog_cards")
	if cards_variant is not Array:
		_fail("Main menu catalog cards are unavailable.")
		return {}
	for card_variant: Variant in cards_variant:
		if card_variant is not Dictionary:
			continue
		var card := card_variant as Dictionary
		if int(card.get("catalog_id", card.get("asset_id", -1))) == catalog_id:
			return card
	_fail("Main menu missing catalog card id %d." % catalog_id)
	return {}


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)
