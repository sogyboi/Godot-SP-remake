extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")
const CardSetCatalogScript := preload("res://scripts/card_set_catalog.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := _create_isolated_game_state()
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(8)

	var opened := bool(menu.call("debug_open_visual_target", "card_popup_set_info"))
	await _settle_frames(6)
	_expect(opened, "Card popup Set Info visual target did not open.")
	_expect(bool(menu.call("debug_visual_target_ready", "card_popup_set_info")), "Card popup Set Info target was not ready.")
	_expect(str(menu.get("_set_info_mode")) == "selected", "Selected-card Set Info mode was not active.")
	_expect(int(menu.get("_set_info_selected_catalog_id")) > 0, "Selected-card Set Info did not store a catalog id.")
	var layout := menu.get_node_or_null("Canvas/ContentLayer/Screens/SetInfoMenu/RecoveredLayout") as Control
	_expect(layout != null and layout.get_node_or_null("Scroll/Content/SetInfoRow0") != null, "Selected-card Set Info did not render rows.")

	menu.call("_handle_bottom_back")
	await _settle_frames(6)
	var popup := menu.get_node_or_null("Canvas/OverlayLayer/CardInfoPopup") as Control
	_expect(popup != null and popup.visible, "Back from selected Set Info did not restore the card popup.")
	var set_button := popup.get_node_or_null("SetInfoButton") as TextureButton if popup != null else null
	_expect(set_button != null and str(set_button.get_meta("action", "")) == "ui:card_popup_set_info", "Card popup SETS button was not wired.")
	_expect(set_button != null and str(set_button.get_meta("sound_kind", "")) == "card_open", "Card popup SETS button did not use card_open sound.")
	_expect(set_button != null and set_button.visible and not set_button.disabled, "Card popup SETS button was not visible for a card with sets.")

	var no_set_card_id := _first_catalog_id_without_set(menu)
	_expect(no_set_card_id > 0, "Could not find a catalog card without Set Info.")
	if no_set_card_id > 0:
		menu.call("_show_card_info_popup", no_set_card_id, "collection")
		await _settle_frames(6)
		popup = menu.get_node_or_null("Canvas/OverlayLayer/CardInfoPopup") as Control
		set_button = popup.get_node_or_null("SetInfoButton") as TextureButton if popup != null else null
		_expect(set_button != null and not set_button.visible, "Card popup SETS button was visible for a card without sets.")
		_expect(set_button != null and set_button.disabled, "Card popup SETS button was not disabled for a card without sets.")

	if is_instance_valid(menu):
		menu.queue_free()
	if is_instance_valid(game_state):
		game_state.queue_free()
	await _settle_frames(2)
	_finish("CARD_POPUP_SET_INFO_SMOKE_OK", "CARD_POPUP_SET_INFO_SMOKE_FAIL")


func _create_isolated_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.queue_free()
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta("codex_disable_persistence", true)
	root.add_child(game_state)
	return game_state


func _first_catalog_id_without_set(menu: Node) -> int:
	var catalog_cards: Array = menu.get("_catalog_cards")
	var catalog := CardSetCatalogScript.new()
	for card_variant in catalog_cards:
		if card_variant is not Dictionary:
			continue
		var card := card_variant as Dictionary
		var catalog_id := CardSetCatalogScript.catalog_id_for_card(card)
		if catalog_id <= 0:
			catalog_id = int(card.get("id", 0))
		if catalog_id <= 0:
			continue
		var rows := catalog.query_set_rows({
			"category_hash": CardSetCatalogScript.CATEGORY_ALL,
			"selected_catalog_id": catalog_id,
			"matching_only": true,
		})
		if rows.is_empty():
			return catalog_id
	return -1


func _settle_frames(count: int) -> void:
	for _i in range(count):
		await process_frame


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
