extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

const VIEWPORT_SIZE := Vector2i(640, 1136)
const OUT_DIR := "res://artifacts/screenshots"
const FULL_CAPTURE := "card_popup_equipment_picker_after_full.png"
const PICKER_CAPTURE := "card_popup_equipment_picker_after_picker.png"

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(VIEWPORT_SIZE)
	root.size = VIEWPORT_SIZE
	var game_state := _create_isolated_game_state()
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(8)

	var owned_id := _first_owned_card_id(menu)
	if owned_id <= 0:
		_fail("No owned card was available for the equipment picker capture.")
	else:
		menu.call("_show_card_info_popup", owned_id, "owned")
		await _settle_frames(4)
		var popup := menu.get_node_or_null("Canvas/OverlayLayer/CardInfoPopup") as Control
		var equip_slot := popup.get_node_or_null("EquipSlot0") as TextureButton if popup != null else null
		if equip_slot == null:
			_fail("Equipment slot 1 was missing from the card popup.")
		else:
			menu.call("_handle_ui_action", equip_slot, str(equip_slot.get_meta("action", "")))
			await _settle_frames(10)
			_capture(menu)

	if is_instance_valid(menu):
		menu.queue_free()
	if is_instance_valid(game_state):
		game_state.queue_free()
	await _settle_frames(2)

	if _failures.is_empty():
		print("CARD_POPUP_EQUIPMENT_PICKER_CAPTURE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("CARD_POPUP_EQUIPMENT_PICKER_CAPTURE_FAIL")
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


func _first_owned_card_id(menu: Node) -> int:
	var raw_cards: Variant = menu.get("_sample_cards")
	if typeof(raw_cards) != TYPE_ARRAY:
		return -1
	for card_variant in (raw_cards as Array):
		if typeof(card_variant) != TYPE_DICTIONARY:
			continue
		var card := card_variant as Dictionary
		var owned_id := int(card.get("id", -1))
		if owned_id > 0:
			return owned_id
	return -1


func _capture(menu: Node) -> void:
	var output_dir := ProjectSettings.globalize_path(OUT_DIR)
	var make_dir_error := DirAccess.make_dir_recursive_absolute(output_dir)
	if make_dir_error != OK:
		_fail("Could not create screenshot directory: %s" % error_string(make_dir_error))
		return

	var viewport_texture := root.get_texture()
	if viewport_texture == null:
		_fail("Viewport texture was unavailable; run this capture without --headless.")
		return
	var viewport_image := viewport_texture.get_image()
	if viewport_image == null:
		_fail("Viewport image was unavailable; run this capture without --headless.")
		return
	var full_path := output_dir.path_join(FULL_CAPTURE)
	var save_error := viewport_image.save_png(full_path)
	if save_error != OK:
		_fail("Could not save full picker capture: %s" % error_string(save_error))
	else:
		print("CAPTURE_FULL=%s" % full_path)

	var picker_overlay := menu.get_node_or_null("Canvas/OverlayLayer/CardEquipmentPickerOverlay") as Control
	var picker_panel := picker_overlay.get_node_or_null("PickerPanel") as Control if picker_overlay != null else null
	if picker_panel == null or not picker_panel.visible:
		_fail("Picker panel was not visible for crop capture.")
		return
	var crop_rect := _control_crop_rect(picker_panel, 18)
	var crop := Image.create(crop_rect.size.x, crop_rect.size.y, false, viewport_image.get_format())
	crop.blit_rect(viewport_image, crop_rect, Vector2i.ZERO)
	var picker_path := output_dir.path_join(PICKER_CAPTURE)
	var crop_error := crop.save_png(picker_path)
	if crop_error != OK:
		_fail("Could not save picker crop capture: %s" % error_string(crop_error))
	else:
		print("CAPTURE_PICKER=%s" % picker_path)


func _control_crop_rect(control: Control, padding: int) -> Rect2i:
	var rect := control.get_global_rect()
	var x := maxi(0, int(floor(rect.position.x)) - padding)
	var y := maxi(0, int(floor(rect.position.y)) - padding)
	var end_x := mini(VIEWPORT_SIZE.x, int(ceil(rect.end.x)) + padding)
	var end_y := mini(VIEWPORT_SIZE.y, int(ceil(rect.end.y)) + padding)
	return Rect2i(x, y, maxi(1, end_x - x), maxi(1, end_y - y))


func _settle_frames(count: int) -> void:
	for _i in range(count):
		await process_frame


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)
