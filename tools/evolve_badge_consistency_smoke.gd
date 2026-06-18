extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var state := _get_or_create_game_state()

	await _check_four_leonas_are_not_ready(state)
	await _check_five_leonas_are_ready(state)
	await _check_terminal_owned_card_hides_badge(state)
	await _check_two_stage_family_uses_two_pips(state)
	await _check_non_evolving_family_hides_pips(state)
	await _check_collection_badges_still_follow_catalog(state)

	if _failures.is_empty():
		print("EVOLVE_BADGE_CONSISTENCY_SMOKE_OK")
		quit(0)
		return
	for failure: String in _failures:
		push_error("FAIL: %s" % failure)
	print("EVOLVE_BADGE_CONSISTENCY_SMOKE_FAIL")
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


func _check_four_leonas_are_not_ready(state: Node) -> void:
	_reset_owned_cards(state, [237, 237, 237, 237])
	var menu := await _open_menu()
	var leona := _first_owned_card(menu, 237)
	_expect(not leona.is_empty(), "four-Leona setup loaded an owned Leona")
	_expect(_state_evolve_sources(state).is_empty(), "four total cards exposes no GameState evolve source")
	_expect(_slot_evolve_pips_visible(menu, leona, false), "four total Leonas show owned evolve pips for any evolvable card")
	_expect(_slot_evolve_pip_total_count(menu, leona, false) == 4, "base Leona keeps four evolution-family pips")
	_expect(_slot_evolve_pip_filled_count(menu, leona, false) == 1, "base Leona shows one filled evolve pip")
	await _show_owned_popup(menu, int(leona.get("id", -1)))
	_expect(_fusion_button_disabled(menu), "four total Leonas disable popup evolve button")
	_close_menu(menu)


func _check_five_leonas_are_ready(state: Node) -> void:
	_reset_owned_cards(state, [237, 237, 237, 237, 237])
	var menu := await _open_menu()
	var leona := _first_owned_card(menu, 237)
	_expect(not leona.is_empty(), "five-Leona setup loaded an owned Leona")
	_expect(not _state_evolve_sources(state).is_empty(), "five total Leonas expose GameState evolve sources")
	var recipes: Array = menu.call("_card_evolution_recipes_local", leona)
	var material_ids: Array = menu.call("_evolve_material_catalog_ids_local", leona)
	var locally_ready: bool = bool(menu.call("_owned_card_can_currently_evolve", leona))
	_expect(locally_ready, "five total Leonas are locally evolve-ready; recipes=%s materials=%s sample_count=%d" % [str(recipes), str(material_ids), int((menu.get("_sample_cards") as Array).size())])
	_expect(_slot_evolve_pips_visible(menu, leona, false), "five total Leonas show owned evolve pips")
	_expect(_slot_evolve_pip_total_count(menu, leona, false) == 4, "evolve-ready Leona keeps four evolution-family pips")
	_expect(_slot_evolve_pip_filled_count(menu, leona, false) == 1, "evolve-ready base Leona still shows one filled evolve pip")
	await _show_owned_popup(menu, int(leona.get("id", -1)))
	_expect(not _fusion_button_disabled(menu), "five total Leonas enable popup evolve button")
	menu.set("_evolve_picker_mode", "source")
	menu.set("_evolve_picker_cards_cache_key", "")
	var picker_cards: Array = menu.call("_evolve_picker_cards_for_current_mode")
	_expect(not picker_cards.is_empty(), "five total Leonas appear in the evolve source picker")
	_close_menu(menu)


func _check_terminal_owned_card_hides_badge(state: Node) -> void:
	_reset_owned_cards(state, [240, 237, 237, 237, 237])
	var menu := await _open_menu()
	var terminal := _first_owned_card(menu, 240)
	_expect(not terminal.is_empty(), "terminal Leona+++ setup loaded an owned card")
	_expect(_slot_evolve_pips_visible(menu, terminal, false), "terminal owned Leona+++ keeps evolution stage pips")
	_expect(_slot_evolve_pip_total_count(menu, terminal, false) == 4, "terminal owned Leona+++ keeps four evolution-family pips")
	_expect(_slot_evolve_pip_filled_count(menu, terminal, false) == 4, "terminal owned Leona+++ shows four filled evolve pips")
	await _show_owned_popup(menu, int(terminal.get("id", -1)))
	_expect(_fusion_button_disabled(menu), "terminal owned Leona+++ disables popup evolve button")
	_close_menu(menu)


func _check_two_stage_family_uses_two_pips(state: Node) -> void:
	_reset_owned_cards(state, [378, 379])
	var menu := await _open_menu()
	var tristin := _first_owned_card(menu, 378)
	var tristin_plus := _first_owned_card(menu, 379)
	_expect(not tristin.is_empty(), "two-stage TRISTIN setup loaded the base card")
	_expect(not tristin_plus.is_empty(), "two-stage TRISTIN setup loaded the upgraded card")
	_expect(_slot_evolve_pips_visible(menu, tristin, false), "base TRISTIN shows evolve pips")
	_expect(_slot_evolve_pip_total_count(menu, tristin, false) == 2, "base TRISTIN shows two total evolve pips")
	_expect(_slot_evolve_pip_filled_count(menu, tristin, false) == 1, "base TRISTIN shows one filled evolve pip")
	_expect(_slot_evolve_pips_visible(menu, tristin_plus, false), "terminal TRISTIN+ keeps two-stage evolve pips")
	_expect(_slot_evolve_pip_total_count(menu, tristin_plus, false) == 2, "terminal TRISTIN+ shows two total evolve pips")
	_expect(_slot_evolve_pip_filled_count(menu, tristin_plus, false) == 2, "terminal TRISTIN+ shows two filled evolve pips")
	_close_menu(menu)


func _check_non_evolving_family_hides_pips(state: Node) -> void:
	_reset_owned_cards(state, [113])
	var menu := await _open_menu()
	var long_bow_master := _first_owned_card(menu, 113)
	_expect(not long_bow_master.is_empty(), "non-evolving Long Bow Master setup loaded the card")
	_expect(not _slot_evolve_pips_visible(menu, long_bow_master, false), "non-evolving Long Bow Master hides evolve pips")
	_expect(_slot_evolve_pip_total_count(menu, long_bow_master, false) == 0, "non-evolving Long Bow Master exposes zero total evolve pips")
	_expect(_slot_evolve_pip_filled_count(menu, long_bow_master, false) == 0, "non-evolving Long Bow Master exposes zero filled evolve pips")
	_close_menu(menu)


func _check_collection_badges_still_follow_catalog(state: Node) -> void:
	_reset_owned_cards(state, [237, 237, 237, 237, 237])
	var menu := await _open_menu()
	var catalog_leona := _catalog_card(menu, 237)
	var catalog_terminal := _catalog_card(menu, 240)
	var catalog_tristin := _catalog_card(menu, 378)
	_expect(not catalog_leona.is_empty(), "catalog Leona exists")
	_expect(not catalog_terminal.is_empty(), "catalog Leona+++ exists")
	_expect(not catalog_tristin.is_empty(), "catalog TRISTIN exists")
	_expect(_slot_evolve_pips_visible(menu, catalog_leona, true), "collection Leona keeps catalog evolve pips")
	_expect(_slot_evolve_pip_total_count(menu, catalog_leona, true) == 4, "collection Leona shows four total evolve pips")
	_expect(_slot_evolve_pip_filled_count(menu, catalog_leona, true) == 1, "collection Leona shows one filled evolve pip")
	_expect(_slot_evolve_pips_visible(menu, catalog_terminal, true), "collection Leona+++ keeps catalog evolve pips")
	_expect(_slot_evolve_pip_total_count(menu, catalog_terminal, true) == 4, "collection Leona+++ shows four total evolve pips")
	_expect(_slot_evolve_pip_filled_count(menu, catalog_terminal, true) == 4, "collection Leona+++ shows four filled evolve pips")
	_expect(_slot_evolve_pips_visible(menu, catalog_tristin, true), "collection TRISTIN shows catalog evolve pips")
	_expect(_slot_evolve_pip_total_count(menu, catalog_tristin, true) == 2, "collection TRISTIN shows two total evolve pips")
	_close_menu(menu)


func _reset_owned_cards(state: Node, catalog_ids: Array) -> void:
	state.set("owned_cards", [])
	state.set("active_party", [null, null, null, null])
	state.set("hellgate_party", [null, null, null, null])
	state.set("guild_party", [null, null, null, null])
	state.set("guild_explorer_party", [null, null, null, null])
	var profile: Dictionary = state.get("player_profile") if state.get("player_profile") is Dictionary else {}
	profile["gold"] = 999999
	state.set("player_profile", profile)
	for catalog_id: Variant in catalog_ids:
		var owned_card: Dictionary = state.call("add_owned_card_from_catalog_id", int(catalog_id))
		_expect(not owned_card.is_empty(), "granted catalog card %d" % int(catalog_id))
	state.set("active_party", [null, null, null, null])
	state.set("hellgate_party", [null, null, null, null])
	state.set("guild_party", [null, null, null, null])
	state.set("guild_explorer_party", [null, null, null, null])


func _open_menu() -> Node:
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	await process_frame
	return menu


func _close_menu(menu: Node) -> void:
	if is_instance_valid(menu):
		root.remove_child(menu)
		menu.queue_free()


func _state_evolve_sources(state: Node) -> Array:
	if state.has_method("get_evolve_source_cards"):
		return state.call("get_evolve_source_cards") as Array
	return []


func _first_owned_card(menu: Node, catalog_id: int) -> Dictionary:
	var sample_cards: Array = menu.get("_sample_cards")
	for card_variant: Variant in sample_cards:
		if card_variant is not Dictionary:
			continue
		var card := card_variant as Dictionary
		var card_catalog_id := int(card.get("catalog_id", card.get("asset_id", -1)))
		if card_catalog_id == catalog_id:
			return card.duplicate(true)
	return {}


func _catalog_card(menu: Node, catalog_id: int) -> Dictionary:
	var catalog_cards: Array = menu.get("_catalog_cards")
	for card_variant: Variant in catalog_cards:
		if card_variant is not Dictionary:
			continue
		var card := card_variant as Dictionary
		var card_id := int(card.get("catalog_id", card.get("id", -1)))
		if card_id == catalog_id:
			return card.duplicate(true)
	return {}


func _slot_evolve_pips_visible(menu: Node, card: Dictionary, collection_entry: bool) -> bool:
	var slot := menu.get_node_or_null("Canvas/ContentLayer/Screens/CardMenu/CardGrid/CardSlot0") as Control
	if slot == null:
		_fail("card slot 0 was missing")
		return false
	var render_card := card.duplicate(true)
	if collection_entry:
		render_card["collection_entry"] = true
		render_card["collection_owned"] = true
	menu.call("_render_card_slot", slot, render_card)
	var pips := slot.get_node_or_null("Decor/EvolvePips") as CanvasItem
	if pips == null:
		_fail("slot evolve pips node was missing")
		return false
	return pips.visible


func _slot_evolve_pip_filled_count(menu: Node, card: Dictionary, collection_entry: bool) -> int:
	var slot := menu.get_node_or_null("Canvas/ContentLayer/Screens/CardMenu/CardGrid/CardSlot0") as Control
	if slot == null:
		_fail("card slot 0 was missing")
		return 0
	var render_card := card.duplicate(true)
	if collection_entry:
		render_card["collection_entry"] = true
		render_card["collection_owned"] = true
	menu.call("_render_card_slot", slot, render_card)
	var pips := slot.get_node_or_null("Decor/EvolvePips") as Control
	if pips == null:
		_fail("slot evolve pips node was missing")
		return 0
	return int(pips.get_meta("filled_count", 0))


func _slot_evolve_pip_total_count(menu: Node, card: Dictionary, collection_entry: bool) -> int:
	var slot := menu.get_node_or_null("Canvas/ContentLayer/Screens/CardMenu/CardGrid/CardSlot0") as Control
	if slot == null:
		_fail("card slot 0 was missing")
		return 0
	var render_card := card.duplicate(true)
	if collection_entry:
		render_card["collection_entry"] = true
		render_card["collection_owned"] = true
	menu.call("_render_card_slot", slot, render_card)
	var pips := slot.get_node_or_null("Decor/EvolvePips") as Control
	if pips == null:
		_fail("slot evolve pips node was missing")
		return 0
	return int(pips.get_meta("total_count", 0))


func _show_owned_popup(menu: Node, owned_id: int) -> void:
	menu.call("_show_card_info_popup", owned_id, "owned")
	await process_frame


func _fusion_button_disabled(menu: Node) -> bool:
	var button := menu.get_node_or_null("Canvas/OverlayLayer/CardInfoPopup/FusionButton") as TextureButton
	if button == null:
		_fail("popup FusionButton was missing")
		return true
	return button.disabled


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_fail(message)


func _fail(message: String) -> void:
	if _failures.has(message):
		return
	_failures.append(message)
