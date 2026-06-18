extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")
const CardSetCatalogScript := preload("res://scripts/card_set_catalog.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := _create_isolated_game_state()
	var catalog := CardSetCatalogScript.new()
	var row := _first_row_with_required_count(catalog, 3)
	var seeded_party := _party_for_row(game_state, row)
	await _settle_frames(2)
	game_state.set("active_party", seeded_party.duplicate(true))
	var before_json := JSON.stringify(game_state.get("active_party"))

	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(8)
	var opened := bool(menu.call("debug_open_visual_target", "party_set_info"))
	await _settle_frames(6)
	_expect(opened, "Party Set Info visual target did not open.")
	_expect(bool(menu.call("debug_visual_target_ready", "party_set_info")), "Party Set Info target was not ready.")
	_expect(str(menu.get("_set_info_mode")) == "party", "Set Info did not enter party mode.")
	var rows := catalog.query_active_party_sets(game_state.call("get_active_party_cards"), CardSetCatalogScript.CATEGORY_ALL)
	_expect(not rows.is_empty(), "Seeded party did not complete an active set.")
	var layout := menu.get_node_or_null("Canvas/ContentLayer/Screens/SetInfoMenu/RecoveredLayout") as Control
	_expect(layout != null and layout.get_node_or_null("Scroll/Content/SetInfoSummary") != null, "Party Set Info summary did not render.")
	var after_json := JSON.stringify(game_state.get("active_party"))
	_expect(before_json == after_json, "Opening Party Set Info mutated active_party.")

	menu.call("_show_screen", "party", false)
	await _settle_frames(3)
	var strip := menu.get_node_or_null("Canvas/ContentLayer/Screens/PartyMenu/SetInfoStrip") as Control
	_expect(strip != null, "Party SetInfoStrip was not preserved.")
	if strip != null:
		var open_button := strip.get_node_or_null("OpenButton") as TextureButton
		_expect(open_button != null and str(open_button.get_meta("action", "")) == "ui:party_set_info", "SetInfoStrip open button action is wrong.")

	if is_instance_valid(menu):
		menu.queue_free()
	if is_instance_valid(game_state):
		game_state.queue_free()
	await _settle_frames(2)
	_finish("PARTY_SET_INFO_SMOKE_OK", "PARTY_SET_INFO_SMOKE_FAIL")


func _create_isolated_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.queue_free()
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta("codex_disable_persistence", true)
	root.add_child(game_state)
	return game_state


func _first_row_with_required_count(catalog: Object, required_count: int) -> Dictionary:
	for row_variant in catalog.call("get_set_rows"):
		var row := _as_dictionary(row_variant)
		if int(row.get("primary_slot_count", 0)) == required_count:
			return row
	return {}


func _party_for_row(game_state: Node, row: Dictionary) -> Array:
	var cards: Array = []
	var slots: Array = row.get("slots", []) if row.get("slots", []) is Array else []
	for slot_variant in slots:
		var slot := _as_dictionary(slot_variant)
		var catalog_id := int(slot.get("primary_id", 0))
		if catalog_id <= 0:
			continue
		cards.append(_owned_card_for_catalog_id(game_state, catalog_id, 700000 + cards.size()))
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


func _settle_frames(count: int) -> void:
	for _i in range(count):
		await process_frame


func _as_dictionary(value: Variant) -> Dictionary:
	return value as Dictionary if value is Dictionary else {}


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
