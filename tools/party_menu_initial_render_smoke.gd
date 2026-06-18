extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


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


func _run() -> void:
	_get_or_create_game_state()
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	await process_frame

	menu.call("_show_screen", "party", false)
	await process_frame

	var party_menu := menu.get_node_or_null("Canvas/ContentLayer/Screens/PartyMenu") as Control
	_expect(party_menu != null and party_menu.visible, "party menu is visible after first open")
	_expect(_has_visible_party_unit(menu), "first party open renders at least one chibi unit sprite before clicks")
	_expect(_selected_info_is_rendered(menu), "first party open renders selected card art and info before clicks")
	_expect(_selected_skill_value_is_visible(menu), "first party open shows the selected card skill value")
	await _check_selected_art_opens_rendered_card(menu)
	await _check_popup_leader_assignment(menu)

	if is_instance_valid(menu):
		menu.queue_free()
	await process_frame

	if _failures.is_empty():
		print("PARTY_MENU_INITIAL_RENDER_SMOKE_OK")
		quit(0)
		return
	for failure: String in _failures:
		push_error("FAIL: %s" % failure)
	print("PARTY_MENU_INITIAL_RENDER_SMOKE_FAIL")
	quit(1)


func _has_visible_party_unit(menu: Node) -> bool:
	for index: int in range(4):
		var sprite := menu.get_node_or_null("Canvas/ContentLayer/Screens/PartyMenu/PartySlots/PartySlot%d/VisualRoot/UnitSprite" % index) as Sprite2D
		if sprite != null and sprite.visible and sprite.texture != null:
			return true
	return false


func _selected_info_is_rendered(menu: Node) -> bool:
	var card_back := menu.get_node_or_null("Canvas/ContentLayer/Screens/PartyMenu/SelectedInfo/SelectedCardBack") as TextureRect
	var name_label := menu.get_node_or_null("Canvas/ContentLayer/Screens/PartyMenu/SelectedInfo/NameLabel") as Label
	var atk_label := menu.get_node_or_null("Canvas/ContentLayer/Screens/PartyMenu/SelectedInfo/StatPanel/AtkValue") as Label
	if card_back == null or name_label == null or atk_label == null:
		return false
	if card_back.texture == null or not card_back.visible:
		return false
	if name_label.text.strip_edges() == "" or name_label.text == "EMPTY SLOT":
		return false
	return atk_label.text.strip_edges() != "" and atk_label.text.strip_edges() != "-"


func _selected_skill_value_is_visible(menu: Node) -> bool:
	var skill_label := menu.get_node_or_null("Canvas/ContentLayer/Screens/PartyMenu/SelectedInfo/StatPanel/SkillValue") as Label
	if skill_label == null or not skill_label.visible:
		return false
	var text := skill_label.text.strip_edges()
	return text != "" and text != "-"


func _check_selected_art_opens_rendered_card(menu: Node) -> void:
	var checked := 0
	for slot_index: int in range(4):
		var card: Dictionary = menu.call("_party_card_for_slot", slot_index)
		if card.is_empty():
			continue
		var expected_id := int(card.get("id", -1))
		if expected_id <= 0:
			continue
		menu.set("_selected_party_slot", slot_index)
		menu.call("_refresh_party_menu", false)
		await process_frame
		await process_frame
		var hit := menu.get_node_or_null("Canvas/ContentLayer/Screens/PartyMenu/SelectedInfo/SelectedCardArtHitArea") as TextureButton
		_expect(hit != null, "selected card art hit area exists")
		if hit == null:
			continue
		_expect(int(hit.get_meta("owned_card_id", -1)) == expected_id, "selected card art hit area stores rendered owned id")
		_expect(int(hit.get_meta("party_slot_index", -1)) == slot_index, "selected card art hit area stores rendered slot index")
		menu.set("_selected_party_slot", (slot_index + 1) % 4)
		menu.call("_handle_party_selected_card_art_pressed", hit)
		menu.call("_handle_party_selected_card_art_pressed", hit)
		await process_frame
		await process_frame
		_expect(int(menu.get("_selected_popup_card_id")) == expected_id, "selected card art popup opens rendered owned id even if selected slot changes")
		var popup := menu.get_node_or_null("Canvas/OverlayLayer/CardInfoPopup") as Control
		_expect(popup != null and popup.visible, "selected card art double tap opens card popup")
		if menu.has_method("_hide_card_info_popup"):
			menu.call("_hide_card_info_popup")
		checked += 1
	_expect(checked > 0, "selected card art popup regression checked at least one party slot")


func _check_popup_leader_assignment(menu: Node) -> void:
	var target_id := -1
	for slot_index: int in range(1, 4):
		var card: Dictionary = menu.call("_party_card_for_slot", slot_index)
		if card.is_empty():
			continue
		target_id = int(card.get("id", -1))
		if target_id > 0:
			break
	_expect(target_id > 0, "leader assignment smoke found a non-leader party card")
	if target_id <= 0:
		return
	menu.call("_show_card_info_popup", target_id)
	await process_frame
	await process_frame
	var popup := menu.get_node_or_null("Canvas/OverlayLayer/CardInfoPopup") as Control
	_expect(popup != null and popup.visible, "leader assignment opens card popup")
	menu.call("_assign_popup_card_as_leader")
	await process_frame
	await process_frame
	await process_frame
	var new_leader: Dictionary = menu.call("_party_card_for_slot", 0)
	_expect(int(new_leader.get("id", -1)) == target_id, "popup Leader button moves the selected card into leader slot")
	_expect(not bool(menu.get("_leader_assignment_in_progress")), "popup Leader assignment clears its in-progress guard")
	if popup != null:
		_expect(not popup.visible, "popup Leader assignment closes the card popup before menu refresh")


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_fail(message)


func _fail(message: String) -> void:
	if _failures.has(message):
		return
	_failures.append(message)
