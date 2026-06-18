extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := _create_isolated_game_state()
	await _settle_frames(2)
	game_state.name = "GameState"
	_mark_profile_setup_complete(game_state)
	_ensure_sellable_owned_card(game_state)
	var active_card_id := _first_active_party_card_id(game_state)
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(10)
	menu.call("_pull_local_state_from_game_state")
	_force_menu_owned_cards(menu, game_state)
	menu.call("_hide_profile_setup_overlay")
	await _settle_frames(2)
	var sellable_card_id := _first_menu_sellable_owned_id(menu, game_state)

	if sellable_card_id <= 0:
		_fail("could not create a sellable owned card; menu=%d state=%d active=%s" % [
			(menu.get("_sample_cards") as Array).size(),
			(game_state.get("owned_cards") as Array).size(),
			str(game_state.get_active_party_card_ids()),
		])
	else:
		await _check_sellable_popup_button(menu, game_state, sellable_card_id)
	if active_card_id <= 0:
		_fail("could not find an active-party card")
	else:
		await _check_party_locked_popup_button(menu, game_state, active_card_id)

	if is_instance_valid(menu):
		menu.queue_free()
	if is_instance_valid(game_state):
		game_state.queue_free()
	await _settle_frames(2)
	_finish("CARD_POPUP_SELL_BUTTON_SMOKE_OK", "CARD_POPUP_SELL_BUTTON_SMOKE_FAIL")


func _create_isolated_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.queue_free()
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta("codex_disable_persistence", true)
	root.add_child(game_state)
	return game_state


func _mark_profile_setup_complete(game_state: Node) -> void:
	var profile: Dictionary = game_state.get("player_profile")
	profile["profile_setup_complete"] = true
	profile["name"] = str(profile.get("name", "Codex"))
	game_state.set("player_profile", profile)


func _ensure_sellable_owned_card(game_state: Node) -> Dictionary:
	for card_variant: Variant in game_state.get("owned_cards"):
		if card_variant is not Dictionary:
			continue
		var card := card_variant as Dictionary
		var owned_id := int(card.get("id", -1))
		if owned_id > 0 and not bool(game_state.is_owned_card_locked_for_destruction(owned_id)):
			return card.duplicate(true)
	for catalog_id: int in range(1, 260):
		var added: Dictionary = game_state.add_owned_card_from_catalog_id(catalog_id)
		var owned_id := int(added.get("id", -1))
		if owned_id > 0 and not bool(game_state.is_owned_card_locked_for_destruction(owned_id)):
			return added.duplicate(true)
	return _inject_sellable_duplicate(game_state)


func _inject_sellable_duplicate(game_state: Node) -> Dictionary:
	var owned_cards: Array = game_state.get("owned_cards")
	var source := {}
	var max_owned_id := 0
	for card_variant: Variant in owned_cards:
		if card_variant is not Dictionary:
			continue
		var card := card_variant as Dictionary
		max_owned_id = maxi(max_owned_id, int(card.get("id", 0)))
		if source.is_empty():
			source = card.duplicate(true)
	if source.is_empty():
		return {}
	var clone := source.duplicate(true)
	clone["id"] = max_owned_id + 1000
	clone["name"] = "%s Sell Smoke" % str(clone.get("name", "Card"))
	owned_cards.append(clone)
	game_state.set("owned_cards", owned_cards)
	return clone.duplicate(true)


func _first_menu_sellable_owned_id(menu: Node, game_state: Node) -> int:
	for card_variant: Variant in menu.get("_sample_cards"):
		if card_variant is not Dictionary:
			continue
		var card := card_variant as Dictionary
		var owned_id := int(card.get("id", -1))
		if owned_id > 0 and not bool(game_state.is_owned_card_locked_for_destruction(owned_id)):
			return owned_id
	return -1


func _force_menu_owned_cards(menu: Node, game_state: Node) -> void:
	if (menu.get("_sample_cards") as Array).size() > 0:
		return
	var cards: Array = game_state.get_owned_cards_snapshot()
	menu.set("_sample_cards", cards)
	var index_by_id := {}
	for index: int in range(cards.size()):
		var card: Dictionary = cards[index] if cards[index] is Dictionary else {}
		var owned_id := int(card.get("id", -1))
		if owned_id > 0:
			index_by_id[owned_id] = index
	menu.set("_card_index_by_id", index_by_id)
	menu.call("_rebuild_owned_collection_flags")


func _first_active_party_card_id(game_state: Node) -> int:
	var active_ids: Array = game_state.get_active_party_card_ids()
	for id_variant: Variant in active_ids:
		var owned_id := int(id_variant)
		if owned_id > 0:
			return owned_id
	return -1


func _check_sellable_popup_button(menu: Node, game_state: Node, owned_id: int) -> void:
	var starting_gold := int(game_state.get("player_profile").get("gold", 0))
	menu.call("_show_card_info_popup", owned_id, "owned")
	await _settle_frames(6)
	var popup := _card_popup(menu)
	_expect(popup != null and popup.visible, "sellable card popup opens")
	_expect(int(menu.get("_selected_popup_card_id")) == owned_id, "sellable popup keeps selected owned id")
	_expect(not (menu.call("_find_card_by_id", owned_id) as Dictionary).is_empty(), "sellable popup card is in local index")
	var sell_button := popup.get_node_or_null("SellButton") as TextureButton if popup != null else null
	_expect(sell_button != null and str(sell_button.get_meta("action", "")) == "ui:card_popup_sell", "popup sell button is wired")
	if sell_button != null:
		menu.call("_handle_ui_action", sell_button, "ui:card_popup_sell")
	await _settle_frames(10)
	_expect(game_state.get_owned_card_by_id(owned_id).is_empty(), "sellable popup button removes owned card")
	_expect(int(game_state.get("player_profile").get("gold", 0)) > starting_gold, "sellable popup button grants gold")
	popup = _card_popup(menu)
	_expect(popup != null and not popup.visible, "sellable popup closes after sale")


func _check_party_locked_popup_button(menu: Node, game_state: Node, owned_id: int) -> void:
	menu.call("_show_card_info_popup", owned_id, "owned")
	await _settle_frames(6)
	var popup := _card_popup(menu)
	_expect(popup != null and popup.visible, "party card popup opens")
	var sell_button := popup.get_node_or_null("SellButton") as TextureButton if popup != null else null
	if sell_button != null:
		menu.call("_handle_ui_action", sell_button, "ui:card_popup_sell")
	await _settle_frames(6)
	_expect(not game_state.get_owned_card_by_id(owned_id).is_empty(), "party-locked popup sell keeps owned card")
	popup = _card_popup(menu)
	_expect(popup != null and popup.visible, "party-locked popup stays open after blocked sale")


func _card_popup(menu: Node) -> Control:
	return menu.get_node_or_null("Canvas/OverlayLayer/CardInfoPopup") as Control


func _settle_frames(count: int) -> void:
	for _i in range(count):
		await process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)


func _finish(ok_marker: String, fail_marker: String) -> void:
	if _failures.is_empty():
		print(ok_marker)
		quit(0)
		return
	for failure: String in _failures:
		push_error(failure)
	print(fail_marker)
	quit(1)
