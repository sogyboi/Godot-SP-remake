extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const SAVE_DATA_PATH := "user://player_state.json"
const MIN_TOUCH_SIZE := Vector2(44.0, 44.0)

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var original_save_bytes := FileAccess.get_file_as_bytes(SAVE_DATA_PATH) if FileAccess.file_exists(SAVE_DATA_PATH) else PackedByteArray()
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	await process_frame

	await _check_collection_evolution_chain(menu)
	await _check_collection_special_recipe_panel(menu)
	await _check_collection_terminal_card(menu)
	await _check_owned_popup_stays_equipment_focused(menu)

	if is_instance_valid(menu):
		root.remove_child(menu)
		menu.queue_free()
	_restore_save_bytes(original_save_bytes)
	await process_frame

	if _failures.is_empty():
		print("COLLECTION_EVOLUTION_PREVIEW_SMOKE_OK")
		quit()
		return
	for failure: String in _failures:
		push_error(failure)
	print("COLLECTION_EVOLUTION_PREVIEW_SMOKE_FAIL")
	quit(1)


func _check_collection_evolution_chain(menu: Node) -> void:
	menu.call("_show_card_info_popup", 1, "collection")
	await process_frame
	var popup := _card_popup(menu)
	if popup == null:
		_fail("Collection card info popup did not open.")
		return
	var evolution_panel := popup.get_node_or_null("EvolutionPanel") as Control
	if evolution_panel == null or not evolution_panel.visible:
		_fail("Infantry collection popup did not show the evolution preview panel.")
		return
	var target_name := evolution_panel.get_node_or_null("EvolutionInfoPanel/TargetName") as Label
	if target_name == null or target_name.text != "Infantry+":
		_fail("Infantry evolution target label was %s, expected Infantry+." % ("<missing>" if target_name == null else target_name.text))
	var preview_button := evolution_panel.get_node_or_null("EvolutionPreviewButton") as TextureButton
	if preview_button == null:
		_fail("Evolution preview button is missing.")
		return
	var action := str(preview_button.get_meta("action", ""))
	if action != "ui:card_popup_evolve_target:2":
		_fail("Evolution preview action was %s, expected target id 2." % action)
		return
	_expect_touch_ready(preview_button, "Infantry evolution preview button")
	menu.call("_handle_ui_action", preview_button, action)
	await process_frame
	if int(menu.get("_selected_popup_card_id")) != 2:
		_fail("Clicking the evolution preview did not navigate to Infantry+.")
	var title := popup.get_node_or_null("Title") as Label
	if title == null or title.text != "Infantry+":
		_fail("Popup title did not refresh to Infantry+ after evolution preview click.")
	var next_action := str(preview_button.get_meta("action", ""))
	if next_action != "ui:card_popup_evolve_target:3":
		_fail("Infantry+ did not refresh to the next evolution target action.")

	menu.call("_show_card_info_popup", 4, "collection")
	await process_frame
	var final_panel := popup.get_node_or_null("EvolutionPanel") as Control
	if final_panel != null and final_panel.visible:
		_fail("Final Infantry evolution card still showed an evolution preview panel.")


func _check_collection_special_recipe_panel(menu: Node) -> void:
	var scout_id := _catalog_id_by_name(menu, "Scout")
	if scout_id <= 0:
		_fail("Scout was missing from the collection catalog.")
		return
	menu.call("_show_card_info_popup", scout_id, "collection")
	await process_frame
	var popup := _card_popup(menu)
	if popup == null:
		_fail("Scout collection popup did not open.")
		return
	var evolution_panel := popup.get_node_or_null("EvolutionPanel") as Control
	if evolution_panel == null or not evolution_panel.visible:
		_fail("Scout collection popup did not show the evolution recipe panel.")
		return
	var recipe_label := evolution_panel.get_node_or_null("EvolutionInfoPanel/RecipeLabel") as Label
	if recipe_label == null or recipe_label.text != "RECIPE 1 / 3":
		_fail("Scout recipe label was %s, expected RECIPE 1 / 3." % ("<missing>" if recipe_label == null else recipe_label.text))
	var target_name := evolution_panel.get_node_or_null("EvolutionInfoPanel/TargetName") as Label
	if target_name == null or target_name.text != "Scout+":
		_fail("Scout default recipe target label was %s, expected Scout+." % ("<missing>" if target_name == null else target_name.text))
	var recipe_button := evolution_panel.get_node_or_null("EvolutionInfoPanel/RecipeButton1") as Button
	if recipe_button == null or not recipe_button.visible:
		_fail("Scout second recipe button was missing.")
		return
	_expect_touch_ready(recipe_button, "Scout second recipe button")
	var recipe_action := str(recipe_button.get_meta("action", ""))
	if recipe_action != "ui:card_popup_evolve_recipe:1":
		_fail("Scout second recipe action was %s, expected ui:card_popup_evolve_recipe:1." % recipe_action)
	recipe_button.emit_signal("pressed")
	await process_frame
	if target_name == null or target_name.text != "Assassin":
		_fail("Scout special recipe target label was %s, expected Assassin after selecting Gunner recipe." % ("<missing>" if target_name == null else target_name.text))
	var preview_button := evolution_panel.get_node_or_null("EvolutionPreviewButton") as TextureButton
	if preview_button == null:
		_fail("Scout evolution preview button is missing.")
		return
	_expect_touch_ready(preview_button, "Scout evolution preview button")
	var action := str(preview_button.get_meta("action", ""))
	var assassin_id := _catalog_id_by_name(menu, "Assassin")
	if action != "ui:card_popup_evolve_target:%d" % assassin_id:
		_fail("Scout special recipe action was %s, expected Assassin target id %d." % [action, assassin_id])


func _check_collection_terminal_card(menu: Node) -> void:
	var jungle_hunter_id := _catalog_id_by_name(menu, "Jungle Hunter")
	if jungle_hunter_id <= 0:
		_fail("Jungle Hunter was missing from the collection catalog.")
		return
	menu.call("_show_card_info_popup", jungle_hunter_id, "collection")
	await process_frame
	var popup := _card_popup(menu)
	if popup == null:
		_fail("Jungle Hunter collection popup did not open.")
		return
	var evolution_panel := popup.get_node_or_null("EvolutionPanel") as Control
	if evolution_panel != null and evolution_panel.visible:
		_fail("Jungle Hunter still showed an evolution recipe panel despite being terminal.")


func _check_owned_popup_stays_equipment_focused(menu: Node) -> void:
	var raw_sample_cards: Variant = menu.get("_sample_cards")
	if typeof(raw_sample_cards) != TYPE_ARRAY:
		_fail("Owned/sample cards were not available; main menu script may not have loaded.")
		return
	var sample_cards: Array = raw_sample_cards
	if sample_cards.is_empty():
		_fail("Owned/sample cards were empty; could not verify owned card popup behavior.")
		return
	var owned_id := -1
	for card_variant: Variant in sample_cards:
		if typeof(card_variant) != TYPE_DICTIONARY:
			continue
		owned_id = int((card_variant as Dictionary).get("id", -1))
		if owned_id > 0:
			break
	if owned_id <= 0:
		_fail("Could not find an owned/sample card id for popup verification.")
		return
	menu.call("_show_card_info_popup", owned_id, "owned")
	await process_frame
	var popup := _card_popup(menu)
	if popup == null:
		_fail("Owned card info popup did not open.")
		return
	var evolution_panel := popup.get_node_or_null("EvolutionPanel") as Control
	if evolution_panel != null and evolution_panel.visible:
		_fail("Owned card popup showed the collection-only evolution preview panel.")
	var equip_slot := popup.get_node_or_null("EquipSlot0") as Control
	if equip_slot == null or not equip_slot.visible:
		_fail("Owned card popup no longer shows equipment slot 1.")


func _card_popup(menu: Node) -> Control:
	return menu.get_node_or_null("Canvas/OverlayLayer/CardInfoPopup") as Control


func _catalog_id_by_name(menu: Node, card_name: String) -> int:
	var catalog_cards: Variant = menu.get("_catalog_cards")
	if typeof(catalog_cards) != TYPE_ARRAY:
		return -1
	for card_variant: Variant in catalog_cards:
		if typeof(card_variant) != TYPE_DICTIONARY:
			continue
		var card := card_variant as Dictionary
		if str(card.get("name", "")) == card_name:
			return int(card.get("catalog_id", card.get("id", -1)))
	return -1


func _expect_touch_ready(control: Control, label: String) -> void:
	if control == null:
		_fail("%s is missing." % label)
		return
	if control.size.x < MIN_TOUCH_SIZE.x or control.size.y < MIN_TOUCH_SIZE.y:
		_fail("%s is below touch target size: %.1fx%.1f." % [label, control.size.x, control.size.y])
	if control.mouse_filter != Control.MOUSE_FILTER_STOP:
		_fail("%s does not own touch input." % label)


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)


func _restore_save_bytes(bytes: PackedByteArray) -> void:
	if bytes.is_empty():
		if FileAccess.file_exists(SAVE_DATA_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_DATA_PATH))
		return
	var file := FileAccess.open(SAVE_DATA_PATH, FileAccess.WRITE)
	if file != null:
		file.store_buffer(bytes)
