extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := _create_isolated_game_state()
	_seed_test_equipment(game_state)
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(6)
	_ensure_menu_test_equipment(menu)

	var owned_id := _first_owned_card_id(menu)
	if owned_id <= 0:
		_fail("No owned card was available for the equipment picker smoke.")
	else:
		menu.call("_show_card_info_popup", owned_id, "owned")
		await _settle_frames(3)
		await _check_picker_layers(menu)

	if is_instance_valid(menu):
		menu.queue_free()
	if is_instance_valid(game_state):
		game_state.queue_free()
	await _settle_frames(2)

	if _failures.is_empty():
		print("CARD_POPUP_EQUIPMENT_PICKER_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("CARD_POPUP_EQUIPMENT_PICKER_SMOKE_FAIL")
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


func _seed_test_equipment(game_state: Node) -> void:
	if game_state == null or not game_state.has_method("_seed_owned_equipment_inventory"):
		return
	var entries: Variant = game_state.call("_seed_owned_equipment_inventory")
	if entries is not Array or (entries as Array).is_empty():
		return
	game_state.set("owned_equipment", (entries as Array).duplicate(true))
	var profile: Variant = game_state.get("player_profile")
	if profile is Dictionary:
		var profile_dict := (profile as Dictionary).duplicate(true)
		profile_dict["equipment_current"] = (entries as Array).size()
		profile_dict["equipment_max"] = maxi(int(profile_dict.get("equipment_max", 0)), maxi((entries as Array).size(), 120))
		game_state.set("player_profile", profile_dict)


func _ensure_menu_test_equipment(menu: Node) -> void:
	if menu == null or not menu.has_method("_seed_owned_equipment"):
		return
	var entries: Variant = menu.get("_owned_equipment")
	if entries is Array and not (entries as Array).is_empty():
		return
	menu.call("_seed_owned_equipment")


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


func _check_picker_layers(menu: Node) -> void:
	var popup := menu.get_node_or_null("Canvas/OverlayLayer/CardInfoPopup") as Control
	if popup == null or not popup.visible:
		_fail("Card info popup did not open.")
		return
	var equip_slot := popup.get_node_or_null("EquipSlot1") as TextureButton
	if equip_slot == null:
		_fail("Equipment slot 2 was missing from the card info popup.")
		return
	var action := str(equip_slot.get_meta("action", ""))
	if action != "ui:card_popup_equip:1":
		_fail("Equipment slot 2 action was %s." % action)
		return
	menu.call("_handle_ui_action", equip_slot, action)
	await _settle_frames(3)

	var picker_overlay := menu.get_node_or_null("Canvas/OverlayLayer/CardEquipmentPickerOverlay") as Control
	if picker_overlay == null:
		_fail("Equipment picker overlay was not promoted to OverlayLayer.")
		return
	var shade := picker_overlay.get_node_or_null("PickerShade") as CanvasItem
	var picker := picker_overlay.get_node_or_null("PickerPanel") as Control
	if not picker_overlay.visible:
		_fail("Equipment picker overlay was not visible after tapping the slot.")
	if shade == null or not shade.visible:
		_fail("Equipment picker shade was not visible after tapping the slot.")
	if picker == null or not picker.visible:
		_fail("Equipment picker panel was not visible after tapping the slot.")
		return
	if picker_overlay.get_parent() != menu.get_node_or_null("Canvas/OverlayLayer"):
		_fail("Equipment picker overlay is not parented directly under OverlayLayer.")
	var popup_canvas := popup as CanvasItem
	if picker_overlay.z_as_relative:
		_fail("Equipment picker overlay z-index is still relative, so it can render behind the card popup.")
	if picker_overlay.z_index <= popup_canvas.z_index:
		_fail("Equipment picker overlay z-index %d was not above card popup z-index %d." % [picker_overlay.z_index, popup_canvas.z_index])
	var items := picker.get_node_or_null("Scroll/Items") as GridContainer
	if items == null or items.get_child_count() <= 0:
		_fail("Equipment picker opened without item rows.")
	var picker_back := picker_overlay.get_node_or_null("PickerBackButton") as TextureButton
	if picker_back == null:
		_fail("Equipment picker overlay back button was missing.")
	elif str(picker_back.get_meta("action", "")) != "ui:card_popup_picker_close":
		_fail("Equipment picker overlay back action was %s." % str(picker_back.get_meta("action", "")))

	for node_name in [
		"CardDisplay",
		"NameLabel",
		"RoleArt",
		"RoleLabel",
		"DescriptionLabel",
		"ExpGauge",
		"StatLabels",
		"EquipmentTitle",
		"EquipSlot0",
		"EquipSlot1",
	]:
		_expect_popup_node_hidden(popup, node_name)

	if picker_back != null:
		menu.call("_handle_ui_action", picker_back, str(picker_back.get_meta("action", "")))
		await _settle_frames(3)
		_expect_picker_closed(picker_overlay, picker, popup, "overlay back")
		menu.call("_handle_ui_action", equip_slot, action)
		await _settle_frames(3)
		picker_overlay = menu.get_node_or_null("Canvas/OverlayLayer/CardEquipmentPickerOverlay") as Control
		picker = picker_overlay.get_node_or_null("PickerPanel") as Control if picker_overlay != null else null
		if picker_overlay == null or picker == null or not picker_overlay.visible or not picker.visible:
			_fail("Equipment picker did not reopen after closing through overlay back.")
			return

	var done := picker.get_node_or_null("ClosePickerButton") as TextureButton
	if done == null:
		_fail("Equipment picker close button was missing.")
		return
	menu.call("_handle_ui_action", done, str(done.get_meta("action", "")))
	await _settle_frames(3)
	_expect_picker_closed(picker_overlay, picker, popup, "Done action")


func _expect_picker_closed(picker_overlay: Control, picker: Control, popup: Control, close_source: String) -> void:
	if picker_overlay != null and picker_overlay.visible:
		_fail("Equipment picker overlay did not close through %s." % close_source)
	if picker != null and picker.visible:
		_fail("Equipment picker panel did not close through %s." % close_source)
	if popup == null or not popup.visible:
		_fail("Card info popup closed while testing equipment picker %s." % close_source)
		return
	_expect_popup_node_visible(popup, "CardDisplay")
	_expect_popup_node_visible(popup, "EquipmentTitle")
	_expect_popup_node_visible(popup, "EquipSlot0")
	_expect_popup_node_visible(popup, "EquipSlot1")


func _expect_popup_node_hidden(popup: Control, node_name: String) -> void:
	var node := popup.get_node_or_null(node_name) as CanvasItem
	if node == null:
		_fail("%s is missing from the card info popup." % node_name)
	elif node.visible:
		_fail("%s stayed visible over the equipment picker." % node_name)


func _expect_popup_node_visible(popup: Control, node_name: String) -> void:
	var node := popup.get_node_or_null(node_name) as CanvasItem
	if node == null:
		_fail("%s is missing from the card info popup." % node_name)
	elif not node.visible:
		_fail("%s did not restore after closing the equipment picker." % node_name)


func _settle_frames(count: int) -> void:
	for _i in range(count):
		await process_frame


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)
