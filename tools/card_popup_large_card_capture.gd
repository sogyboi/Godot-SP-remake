extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

const OUTPUT_PATH := "res://artifacts/card_popup_large_card_current.png"
const TARGET_CARD_NAME := "Barbaric Warrior"
const EXPECTED_CARD_BACK_GLOBAL_POSITION := Vector2(22.0, 209.0)
const EXPECTED_CARD_BACK_SIZE := Vector2(583.0, 758.0)

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(640, 1136))
	root.size = Vector2i(640, 1136)
	var game_state := _create_isolated_game_state()
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(8)

	var card_id := _card_id_by_name(menu, TARGET_CARD_NAME)
	if card_id <= 0:
		card_id = _first_owned_card_id(menu)
	if card_id <= 0:
		_fail("No owned card was available for large-card popup capture.")
	else:
		menu.call("_show_card_info_popup", card_id, "owned")
		await _settle_frames(18)
		menu.call("_open_card_info_zoom")
		await _settle_frames(18)
		_report_and_check_large_card(menu)
		_capture_viewport()

	if is_instance_valid(menu):
		menu.queue_free()
	if is_instance_valid(game_state):
		game_state.queue_free()
	await _settle_frames(2)

	if _failures.is_empty():
		print("CARD_POPUP_LARGE_CARD_CAPTURE_OK %s" % ProjectSettings.globalize_path(OUTPUT_PATH))
		quit(0)
		return
	for failure: String in _failures:
		push_error("FAIL: %s" % failure)
	print("CARD_POPUP_LARGE_CARD_CAPTURE_FAIL")
	quit(1)


func _create_isolated_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.queue_free()
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta("codex_disable_persistence", true)
	root.add_child(game_state)
	return game_state


func _card_id_by_name(menu: Node, card_name: String) -> int:
	var cards: Variant = menu.get("_sample_cards")
	if cards is not Array:
		return -1
	for card_variant: Variant in cards:
		if card_variant is not Dictionary:
			continue
		var card := card_variant as Dictionary
		if str(card.get("name", "")).to_lower() == card_name.to_lower():
			return int(card.get("id", -1))
	return -1


func _first_owned_card_id(menu: Node) -> int:
	var cards: Variant = menu.get("_sample_cards")
	if cards is not Array:
		return -1
	for card_variant: Variant in cards:
		if card_variant is not Dictionary:
			continue
		var card := card_variant as Dictionary
		var owned_id := int(card.get("id", -1))
		if owned_id > 0:
			return owned_id
	return -1


func _report_and_check_large_card(menu: Node) -> void:
	var popup := menu.get_node_or_null("Canvas/OverlayLayer/CardInfoPopup") as Control
	if popup == null:
		_fail("CardInfoPopup was missing.")
		return
	var large_view := popup.get_node_or_null("LargeCardView") as Control
	if large_view == null:
		_fail("LargeCardView was missing.")
		return
	if not large_view.visible:
		_fail("LargeCardView was not visible after opening zoom.")
	var display := large_view.get_node_or_null("LargeCardDisplay") as Control
	if display == null:
		_fail("LargeCardDisplay was missing.")
		return
	var card_back := display.get_node_or_null("CardBack") as Control
	if card_back == null:
		_fail("LargeCardDisplay/CardBack was missing.")
		return
	var card_rect := Rect2(card_back.global_position, card_back.size)
	print("CARD_POPUP_LARGE_CARD_RECT card_back=%s" % str(card_rect))
	_expect(card_back.global_position.is_equal_approx(EXPECTED_CARD_BACK_GLOBAL_POSITION), "Large CardBack matches the target position. expected=%s actual=%s" % [str(EXPECTED_CARD_BACK_GLOBAL_POSITION), str(card_back.global_position)])
	_expect(card_back.size.is_equal_approx(EXPECTED_CARD_BACK_SIZE), "Large CardBack matches the target size. expected=%s actual=%s" % [str(EXPECTED_CARD_BACK_SIZE), str(card_back.size)])


func _capture_viewport() -> void:
	var absolute_path := ProjectSettings.globalize_path(OUTPUT_PATH)
	var directory := absolute_path.get_base_dir()
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		_fail("Unable to create capture directory: %s" % directory)
		return
	var viewport := root.get_viewport()
	if viewport == null:
		_fail("Viewport unavailable for capture.")
		return
	var image := viewport.get_texture().get_image()
	if image == null:
		_fail("Viewport image capture failed.")
		return
	if image.save_png(absolute_path) != OK:
		_fail("Unable to save capture: %s" % absolute_path)


func _settle_frames(count: int) -> void:
	for _i: int in range(count):
		await process_frame


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_fail(message)


func _fail(message: String) -> void:
	_failures.append(message)
