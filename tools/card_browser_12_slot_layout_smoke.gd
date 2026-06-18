extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

const CARD_PAGE_SIZE := 12
const LAYOUT_SEED_COUNT := CARD_PAGE_SIZE * 2 + 1

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(640, 1136))
	root.size = Vector2i(640, 1136)
	var state := _get_or_create_game_state()
	if state.has_method("set_debug_tools_enabled"):
		state.set_debug_tools_enabled(true)
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(5)
	_expand_owned_cards(state, menu, LAYOUT_SEED_COUNT)
	_seed_assignment_lock_state(state, menu)

	await _check_owned_layout(menu)
	await _check_collection_layout(menu)
	await _check_enchant_picker_layout(menu)

	if is_instance_valid(menu):
		menu.queue_free()
	await process_frame

	if _failures.is_empty():
		print("CARD_BROWSER_12_SLOT_LAYOUT_SMOKE_OK")
		quit(0)
		return
	for failure: String in _failures:
		push_error("FAIL: %s" % failure)
	print("CARD_BROWSER_12_SLOT_LAYOUT_SMOKE_FAIL")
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


func _expand_owned_cards(state: Node, menu: Node, target_count: int) -> void:
	var cards: Array = menu.get("_sample_cards")
	if cards.is_empty():
		_fail("Menu loaded no owned cards to seed 12-slot layout.")
		return
	var source_cards := cards.duplicate(true)
	var next_id := 1
	for card_variant: Variant in cards:
		if card_variant is Dictionary:
			next_id = maxi(next_id, int((card_variant as Dictionary).get("id", 0)) + 1)
	var source_index := 0
	while cards.size() < target_count:
		var clone := (source_cards[source_index % source_cards.size()] as Dictionary).duplicate(true)
		clone["id"] = next_id
		clone["owned_id"] = next_id
		cards.append(clone)
		next_id += 1
		source_index += 1
	var index_by_id := {}
	for index: int in range(cards.size()):
		var card := cards[index] as Dictionary
		index_by_id[int(card.get("id", index))] = index
	menu.set("_sample_cards", cards)
	menu.set("_card_index_by_id", index_by_id)
	menu.call("_rebuild_owned_collection_flags")
	menu.call("_mark_card_browser_cache_dirty")
	state.set("owned_cards", cards.duplicate(true))
	menu.call("_pull_local_state_from_game_state")


func _seed_assignment_lock_state(state: Node, menu: Node) -> void:
	var cards: Array = menu.get("_sample_cards")
	if cards.is_empty() or not (cards[0] is Dictionary):
		return
	state.set("active_party", [(cards[0] as Dictionary).duplicate(true), null, null, null])


func _check_owned_layout(menu: Node) -> void:
	menu.call("_open_owned_cards_browser")
	await _settle_frames(4)
	_expect(_count_card_slots(menu) == CARD_PAGE_SIZE, "owned browser exposes exactly 12 card slots")
	_expect(_visible_page_count(menu) == CARD_PAGE_SIZE, "owned page 1 renders 12 cards")
	menu.set("_cards_page", 1)
	menu.call("_refresh_card_menu", false)
	await _settle_frames(2)
	_expect(_visible_page_count(menu) == CARD_PAGE_SIZE, "owned page 2 renders 12 cards")
	_expect(_page_label_text(menu).begins_with("2 / "), "owned page 2 updates the page label")
	await _check_owned_sell_box(menu)


func _check_collection_layout(menu: Node) -> void:
	menu.call("_open_collection_browser")
	await _settle_frames(4)
	_expect(_count_card_slots(menu) == CARD_PAGE_SIZE, "collection browser exposes exactly 12 card slots")
	_expect(_visible_page_count(menu) == CARD_PAGE_SIZE, "collection page 1 renders 12 cards")
	menu.set("_cards_page", 1)
	menu.call("_refresh_card_menu", false)
	await _settle_frames(2)
	_expect(_visible_page_count(menu) == CARD_PAGE_SIZE, "collection page 2 renders 12 cards")
	_expect(_page_label_text(menu).begins_with("2 / "), "collection page 2 updates the page label")


func _check_enchant_picker_layout(menu: Node) -> void:
	menu.call("_open_enchant_picker", "material", 0)
	await _settle_frames(4)
	_expect(str(menu.get("_current_screen")) == "cards", "enchant picker opens the shared card browser")
	_expect(str(menu.get("_enchant_picker_mode")) == "material", "enchant material picker mode stays active")
	_expect(_count_card_slots(menu) == CARD_PAGE_SIZE, "enchant picker exposes exactly 12 card slots")
	_expect(_visible_page_count(menu) == CARD_PAGE_SIZE, "enchant picker renders 12 cards")
	_expect(_has_locked_picker_slot(menu), "enchant picker keeps blocked cards visible with a lockout state")


func _check_owned_sell_box(menu: Node) -> void:
	menu.set("_cards_page", 0)
	menu.call("_refresh_card_menu", false)
	await _settle_frames(2)
	var sell_button := menu.get_node_or_null("Canvas/ContentLayer/Screens/CardMenu/SellModeButton") as TextureButton
	if sell_button == null:
		_fail("owned browser sell box is missing")
		return
	var before_count := (menu.get("_sample_cards") as Array).size()
	var game_state := root.get_node_or_null("GameState")
	var target_card := (menu.get("_visible_card_page_cards") as Array)[1] as Dictionary
	var target_owned_id := int(target_card.get("id", -1))
	var starting_gold := int(game_state.get("player_profile").get("gold", 0)) if game_state != null else 0
	menu.call("_handle_ui_action", sell_button, "ui:card_sell_toggle")
	await _settle_frames(2)
	_expect(_safe_bool(menu.get("_sell_mode")), "sell box enters sell mode")
	_expect(_button_label(sell_button) == "CANCEL", "sell box says CANCEL before cards are selected")
	await _check_bulk_sell_selection_controls(menu)
	menu.call("_handle_card_slot_pressed", 1)
	await _settle_frames(2)
	_expect(_button_label(sell_button) == "CONFIRM 1", "sell box shows selected sell count")
	menu.call("_handle_ui_action", sell_button, "ui:card_sell_toggle")
	await _settle_frames(2)
	_expect(not _safe_bool(menu.get("_sell_mode")), "sell box confirms and exits sell mode")
	_expect((menu.get("_sample_cards") as Array).size() == before_count - 1, "sell box confirm sells one selected card")
	if game_state != null:
		_expect(game_state.get_owned_card_by_id(target_owned_id).is_empty(), "sell box removes the sold card from GameState")
		_expect(int(game_state.get("player_profile").get("gold", 0)) > starting_gold, "sell box grants gold through GameState")
		menu.call("_refresh_card_menu", false)
		await _settle_frames(2)
		_expect((menu.call("_find_card_by_id", target_owned_id) as Dictionary).is_empty(), "sold card stays gone after menu refresh")


func _check_bulk_sell_selection_controls(menu: Node) -> void:
	var visible_button := menu.get_node_or_null("Canvas/ContentLayer/Screens/CardMenu/SellSelectVisibleButton") as TextureButton
	var dupes_button := menu.get_node_or_null("Canvas/ContentLayer/Screens/CardMenu/SellSelectDupesButton") as TextureButton
	_expect(visible_button != null and visible_button.visible and not visible_button.disabled, "sell mode exposes select-visible bulk control")
	_expect(dupes_button != null and dupes_button.visible and not dupes_button.disabled, "sell mode exposes duplicate bulk control")
	var state := root.get_node_or_null("GameState")
	var active_party: Array = state.get("active_party") if state != null else []
	var party_owned_id := -1
	if not active_party.is_empty() and active_party[0] is Dictionary:
		party_owned_id = int((active_party[0] as Dictionary).get("id", -1))
	if visible_button != null:
		menu.call("_handle_ui_action", visible_button, "ui:card_sell_select_visible")
		await _settle_frames(2)
		var selected_visible: Dictionary = menu.get("_sell_selected_ids")
		_expect(selected_visible.size() > 0, "select-visible chooses at least one safe visible card")
		_expect(party_owned_id <= 0 or not selected_visible.has(party_owned_id), "select-visible does not choose party-locked cards")
	if dupes_button != null:
		menu.set("_sell_selected_ids", {})
		menu.call("_handle_ui_action", dupes_button, "ui:card_sell_select_duplicates")
		await _settle_frames(2)
		var selected_dupes: Dictionary = menu.get("_sell_selected_ids")
		_expect(selected_dupes.size() > 0, "select-duplicates chooses duplicate safe cards")
		_expect(party_owned_id <= 0 or not selected_dupes.has(party_owned_id), "select-duplicates does not choose party-locked cards")
	menu.set("_sell_selected_ids", {})
	menu.call("_refresh_card_menu", false)
	await _settle_frames(2)


func _count_card_slots(menu: Node) -> int:
	var grid := menu.get_node_or_null("Canvas/ContentLayer/Screens/CardMenu/CardGrid")
	if grid == null:
		return 0
	var count := 0
	for index: int in range(CARD_PAGE_SIZE + 4):
		if grid.get_node_or_null("CardSlot%d" % index) != null:
			count += 1
	return count


func _visible_page_count(menu: Node) -> int:
	var cards: Array = menu.get("_visible_card_page_cards")
	var count := 0
	for card_variant: Variant in cards:
		if card_variant is Dictionary and not (card_variant as Dictionary).is_empty():
			count += 1
	return count


func _has_locked_picker_slot(menu: Node) -> bool:
	var cards: Array = menu.get("_visible_card_page_cards")
	for card_variant: Variant in cards:
		if card_variant is Dictionary and _safe_bool((card_variant as Dictionary).get("picker_locked", false)):
			return true
	return false


func _page_label_text(menu: Node) -> String:
	var label := menu.get_node_or_null("Canvas/ContentLayer/Screens/CardMenu/PageLabel") as Label
	return label.text if label != null else ""


func _button_label(button: TextureButton) -> String:
	var label := button.get_node_or_null("Text") as Label
	return label.text if label != null else ""


func _safe_bool(value: Variant) -> bool:
	match typeof(value):
		TYPE_BOOL:
			return bool(value)
		TYPE_INT, TYPE_FLOAT:
			return int(value) != 0
		TYPE_STRING:
			return ["1", "true", "yes", "on"].has(str(value).strip_edges().to_lower())
		_:
			return false


func _settle_frames(count: int) -> void:
	for _i in range(count):
		await process_frame


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_fail(message)


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)
