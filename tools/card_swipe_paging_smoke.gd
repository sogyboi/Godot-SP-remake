extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

const CARD_PAGE_SIZE := 12
const PAGING_SEED_COUNT := CARD_PAGE_SIZE * 3 + 1

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(640, 1136))
	root.size = Vector2i(640, 1136)
	var game_state := _get_or_create_game_state()
	if game_state.has_method("set_debug_tools_enabled"):
		game_state.set_debug_tools_enabled(true)
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(5)
	_ensure_many_owned_cards(menu)

	await _check_owned_card_swipes(menu)
	await _check_collection_swipes(menu)
	await _check_picker_swipes(menu)

	if is_instance_valid(menu):
		menu.queue_free()
	await process_frame

	if _failures.is_empty():
		print("CARD_SWIPE_PAGING_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error("FAIL: %s" % failure)
	print("CARD_SWIPE_PAGING_SMOKE_FAIL")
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


func _ensure_many_owned_cards(menu: Node) -> void:
	var cards: Array = menu.get("_sample_cards")
	if cards.is_empty():
		_fail("Menu loaded no owned cards to seed swipe paging.")
		return
	var next_id := 900000
	var source_index := 0
	while cards.size() < PAGING_SEED_COUNT:
		var source := (cards[source_index % cards.size()] as Dictionary).duplicate(true)
		source_index += 1
		next_id += 1
		source["id"] = next_id
		source["owned_id"] = next_id
		cards.append(source)
	menu.set("_sample_cards", cards)
	menu.call("_rebuild_owned_collection_flags")
	menu.call("_mark_card_browser_cache_dirty")


func _check_owned_card_swipes(menu: Node) -> void:
	menu.call("_open_owned_cards_browser")
	await _settle_frames(4)
	menu.set("_cards_page", 0)
	menu.call("_refresh_card_menu", false)
	await _settle_frames(2)

	await _swipe_grid(menu, Vector2(540.0, 520.0), Vector2(80.0, 520.0))
	_expect(int(menu.get("_cards_page")) == 1, "My Cards swipe left advances to page 2")

	await _swipe_grid(menu, Vector2(80.0, 520.0), Vector2(540.0, 520.0))
	_expect(int(menu.get("_cards_page")) == 0, "My Cards swipe right returns to page 1")

	await _swipe_grid(menu, Vector2(360.0, 520.0), Vector2(324.0, 520.0))
	_expect(int(menu.get("_cards_page")) == 0, "Small horizontal drag does not change card page")

	await _swipe_grid(menu, Vector2(360.0, 420.0), Vector2(344.0, 690.0))
	_expect(int(menu.get("_cards_page")) == 0, "Mostly vertical drag does not change card page")

	await _swipe_grid(menu, Vector2(92.0, 520.0), Vector2(548.0, 520.0))
	_expect(int(menu.get("_cards_page")) == 0, "Right swipe on first page stays clamped")

	var total_pages := _total_card_pages(menu)
	menu.set("_cards_page", total_pages - 1)
	menu.call("_refresh_card_menu", false)
	await _settle_frames(2)
	await _swipe_grid(menu, Vector2(540.0, 520.0), Vector2(80.0, 520.0))
	_expect(int(menu.get("_cards_page")) == total_pages - 1, "Left swipe on final page stays clamped")

	menu.set("_cards_page", 0)
	menu.call("_refresh_card_menu", false)
	await _settle_frames(2)
	await _swipe_slot(menu, 0, Vector2(520.0, 520.0), Vector2(72.0, 520.0))
	var hit := _node(menu, "Canvas/ContentLayer/Screens/CardMenu/CardGrid/CardSlot0/HitArea") as TextureButton
	if hit != null:
		hit.emit_signal("pressed")
	await _settle_frames(2)
	var popup := _node(menu, "Canvas/OverlayLayer/CardInfoPopup") as Control
	_expect(int(menu.get("_cards_page")) == 1, "Swipe over a card slot advances the page")
	_expect(popup == null or not popup.visible, "Swipe over a card slot does not open the card popup")


func _check_collection_swipes(menu: Node) -> void:
	menu.call("_open_collection_browser")
	await _settle_frames(4)
	menu.set("_cards_page", 0)
	menu.call("_refresh_card_menu", false)
	await _settle_frames(2)
	await _swipe_grid(menu, Vector2(540.0, 520.0), Vector2(80.0, 520.0))
	_expect(int(menu.get("_cards_page")) == 1, "Collection swipe left advances to page 2")
	await _swipe_grid(menu, Vector2(80.0, 520.0), Vector2(540.0, 520.0))
	_expect(int(menu.get("_cards_page")) == 0, "Collection swipe right returns to page 1")


func _check_picker_swipes(menu: Node) -> void:
	menu.call("_open_enchant_picker", "main")
	await _settle_frames(4)
	_expect(str(menu.get("_current_screen")) == "cards", "Enchant picker uses shared card page")
	menu.set("_cards_page", 0)
	menu.call("_refresh_card_menu", false)
	await _settle_frames(2)
	await _swipe_grid(menu, Vector2(540.0, 520.0), Vector2(80.0, 520.0))
	_expect(int(menu.get("_cards_page")) == 1, "Picker card page accepts swipe paging")
	_expect(str(menu.get("_enchant_picker_mode")) == "main", "Swipe paging keeps picker mode active")


func _swipe_grid(menu: Node, start: Vector2, finish: Vector2) -> void:
	await _send_swipe(menu, "_on_card_grid_page_swipe_gui_input", null, start, finish)


func _swipe_slot(menu: Node, slot_index: int, start: Vector2, finish: Vector2) -> void:
	var hit := _node(menu, "Canvas/ContentLayer/Screens/CardMenu/CardGrid/CardSlot%d/HitArea" % slot_index) as Control
	if hit == null:
		_fail("Card slot %d hit area was missing." % slot_index)
		return
	await _send_swipe(menu, "_on_card_slot_page_swipe_gui_input", hit, start, finish)


func _send_swipe(menu: Node, method_name: String, source: Control, start: Vector2, finish: Vector2) -> void:
	var press := InputEventScreenTouch.new()
	press.index = 0
	press.position = start
	press.pressed = true
	_call_swipe_handler(menu, method_name, press, source)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = finish
	drag.relative = finish - start
	_call_swipe_handler(menu, method_name, drag, source)
	var release := InputEventScreenTouch.new()
	release.index = 0
	release.position = finish
	release.pressed = false
	_call_swipe_handler(menu, method_name, release, source)
	await _settle_frames(2)


func _call_swipe_handler(menu: Node, method_name: String, event: InputEvent, source: Control) -> void:
	if source == null:
		menu.call(method_name, event)
	else:
		menu.call(method_name, event, source)


func _total_card_pages(menu: Node) -> int:
	var cards: Array = menu.call("_sorted_card_data")
	return maxi(1, ceili(float(cards.size()) / float(CARD_PAGE_SIZE)))


func _settle_frames(count: int) -> void:
	for _i in range(count):
		await process_frame


func _node(root_node: Node, path: String) -> Node:
	return root_node.get_node_or_null(path)


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_fail(message)


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)
