extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")
const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const TEST_DISABLE_SAVE_META := "codex_disable_persistence"
const TOUCH_SCROLL_DEADZONE := 14

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await _dispose_existing_game_state()
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta(TEST_DISABLE_SAVE_META, true)
	root.add_child(state)
	await process_frame
	await process_frame
	state.call("reset_session_from_seed")
	await process_frame

	var owned_cards: Array = state.call("get_owned_cards_snapshot")
	if owned_cards.size() < 2:
		_fail("Starter account needs at least two owned cards for avatar picker smoke.")
		_finish(state, null)
		return
	var first_card := _as_dictionary(owned_cards[0])
	var first_owned_id := _safe_int(first_card.get("id", -1), -1)
	var first_catalog_id := _card_catalog_id(first_card)
	state.call("complete_profile_setup", "Player", "res://ref/sprites/qb_t_288.png", first_owned_id, first_catalog_id)
	await process_frame

	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(8)
	if menu.has_method("debug_open_visual_target"):
		menu.call("debug_open_visual_target", "myinfo")
	elif menu.has_method("_show_screen"):
		menu.call("_show_screen", "myinfo", false)
	await _settle_frames(6)
	var hidden_grid := menu.get_node_or_null("Canvas/ContentLayer/Screens/MyinfoMenu/AvatarPickerPopup/PopupPanel/OptionGrid") as GridContainer
	if hidden_grid == null:
		hidden_grid = menu.get_node_or_null("Canvas/ContentLayer/Screens/MyinfoMenu/AvatarPickerPopup/PopupPanel/OptionScroll/OptionGrid") as GridContainer
	_expect(hidden_grid != null and hidden_grid.get_child_count() == 0, "My Info open does not prebuild hidden avatar picker options")
	if menu.has_method("_open_myinfo_avatar_picker"):
		menu.call("_open_myinfo_avatar_picker")
	await _settle_frames(4)

	var avatar := menu.get_node_or_null("Canvas/ContentLayer/Screens/MyinfoMenu/Scroll/Content/ProfilePanel/Avatar")
	_expect(avatar != null and avatar.has_method("debug_crop_set") and str(avatar.call("debug_crop_set")) == "face", "My Info avatar renders with card face crop")
	var popup := menu.get_node_or_null("Canvas/ContentLayer/Screens/MyinfoMenu/AvatarPickerPopup") as Control
	_expect(popup != null and popup.visible, "My Info avatar picker opens")
	var grid := menu.get_node_or_null("Canvas/ContentLayer/Screens/MyinfoMenu/AvatarPickerPopup/PopupPanel/OptionScroll/OptionGrid") as GridContainer
	if grid == null:
		grid = menu.get_node_or_null("Canvas/ContentLayer/Screens/MyinfoMenu/AvatarPickerPopup/PopupPanel/OptionGrid") as GridContainer
	_expect(grid != null and grid.get_child_count() >= owned_cards.size(), "Avatar picker lists owned cards")
	var option_scroll := menu.get_node_or_null("Canvas/ContentLayer/Screens/MyinfoMenu/AvatarPickerPopup/PopupPanel/OptionScroll") as ScrollContainer
	_expect(option_scroll != null, "Avatar picker options are wrapped in a scroll container")
	if option_scroll != null:
		_expect(option_scroll.mouse_filter == Control.MOUSE_FILTER_STOP, "Avatar picker scroll catches finger drags")
		_expect(option_scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED, "Avatar picker keeps horizontal finger drags locked")
		_expect(option_scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED, "Avatar picker keeps vertical finger scrolling enabled")
		_expect(option_scroll.follow_focus, "Avatar picker scroll follows focused buttons")
		_expect(option_scroll.scroll_deadzone >= TOUCH_SCROLL_DEADZONE, "Avatar picker scroll uses the shared touch deadzone")
	if grid != null and grid.get_child_count() > 0:
		var first_option := grid.get_child(0)
		_expect(first_option != null and _safe_int(first_option.get_meta("profile_avatar_owned_id", -1), -1) > 0, "Avatar picker options store owned-card id")
		_expect(_has_forwarded_scroll_connection(first_option as Control), "Avatar picker option forwards finger drags to the scroll")
		if option_scroll != null and _has_vertical_scroll_range(option_scroll):
			_expect(_surface_drag_moves_scroll(option_scroll, first_option as Control), "Finger-dragging an avatar option scrolls the picker")
		var portrait := first_option.find_child("Portrait", true, false)
		_expect(portrait != null and portrait.has_method("debug_crop_set") and str(portrait.call("debug_crop_set")) == "face", "Avatar picker option uses card face crop")

	var target_owned_id := -1
	var target_catalog_id := 0
	if grid != null:
		for child: Node in grid.get_children():
			var owned_id := _safe_int(child.get_meta("profile_avatar_owned_id", -1), -1)
			if owned_id > 0 and owned_id != first_owned_id:
				target_owned_id = owned_id
				target_catalog_id = _safe_int(child.get_meta("profile_avatar_catalog_id", 0), 0)
				break
	_expect(target_owned_id > 0 and target_catalog_id > 0, "Avatar picker exposes a second selectable owned-card avatar")
	_expect(menu.has_method("_select_myinfo_avatar_option"), "Main menu exposes avatar select handler")
	if menu.has_method("_select_myinfo_avatar_option") and target_owned_id > 0:
		menu.call("_select_myinfo_avatar_option", target_owned_id)
	await _settle_frames(3)
	var profile: Dictionary = state.call("get_player_profile_snapshot")
	_expect(_safe_int(profile.get("profile_avatar_owned_id", -1), -1) == target_owned_id, "Avatar picker stores selected owned-card id")
	_expect(_safe_int(profile.get("profile_avatar_catalog_id", 0), 0) == target_catalog_id, "Avatar picker stores selected catalog id")
	var save_snapshot: Dictionary = state.call("get_save_state_snapshot")
	var save_profile := _as_dictionary(save_snapshot.get("player_profile", {}))
	_expect(_safe_int(save_profile.get("profile_avatar_owned_id", -1), -1) == target_owned_id, "Save snapshot preserves selected avatar owned id")

	var stale_profile := _as_dictionary(state.get("player_profile")).duplicate(true)
	stale_profile["profile_avatar_owned_id"] = 999999
	stale_profile["profile_avatar_catalog_id"] = target_catalog_id
	state.set("player_profile", stale_profile)
	state.call("_repair_profile_avatar_state")
	var repaired_profile: Dictionary = state.call("get_player_profile_snapshot")
	_expect(_safe_int(repaired_profile.get("profile_avatar_owned_id", -1), -1) != 999999, "Stale avatar owned id repairs to an owned copy")
	_expect(_safe_int(repaired_profile.get("profile_avatar_catalog_id", 0), 0) == target_catalog_id, "Stale avatar repair preserves catalog id")

	_finish(state, menu)


func _finish(state: Node, menu: Node) -> void:
	if menu != null and is_instance_valid(menu):
		menu.queue_free()
	if state != null and is_instance_valid(state):
		state.queue_free()
	await _settle_frames(4)
	if _failures.is_empty():
		print("MYINFO_CARD_AVATAR_PICKER_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("MYINFO_CARD_AVATAR_PICKER_SMOKE_FAIL")
	quit(1)


func _dispose_existing_game_state() -> void:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.queue_free()
		await process_frame
		await process_frame


func _card_catalog_id(card: Dictionary) -> int:
	return maxi(_safe_int(card.get("catalog_id", card.get("asset_id", card.get("id", 0))), 0), 0)


func _as_dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


func _safe_int(value: Variant, fallback: int = 0) -> int:
	if value is int:
		return value
	if value is float:
		return int(value)
	if value is bool:
		return 1 if value else 0
	var text := str(value).strip_edges()
	return text.to_int() if text.is_valid_int() else fallback


func _settle_frames(count: int) -> void:
	for _index in range(count):
		await process_frame


func _has_forwarded_scroll_connection(control: Control) -> bool:
	if control == null:
		return false
	for connection: Dictionary in control.gui_input.get_connections():
		var callable: Callable = connection.get("callable", Callable())
		if callable.get_method() == &"_on_forwarded_touch_scroll_gui_input":
			return true
	return false


func _has_vertical_scroll_range(scroll: ScrollContainer) -> bool:
	if scroll == null or scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
		return false
	var content_height := 0.0
	for child: Node in scroll.get_children():
		var control := child as Control
		if control == null:
			continue
		var combined := control.get_combined_minimum_size()
		content_height = maxf(content_height, control.size.y)
		content_height = maxf(content_height, control.custom_minimum_size.y)
		content_height = maxf(content_height, combined.y)
	return content_height > scroll.size.y + 8.0


func _surface_drag_moves_scroll(scroll: ScrollContainer, surface: Control) -> bool:
	if scroll == null or surface == null:
		return false
	scroll.scroll_vertical = 0
	var press := InputEventScreenTouch.new()
	press.index = 0
	press.position = Vector2(128.0, 320.0)
	press.pressed = true
	surface.emit_signal("gui_input", press)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(128.0, 220.0)
	drag.relative = Vector2(0.0, -100.0)
	surface.emit_signal("gui_input", drag)
	var release := InputEventScreenTouch.new()
	release.index = 0
	release.position = Vector2(128.0, 220.0)
	release.pressed = false
	surface.emit_signal("gui_input", release)
	return scroll.scroll_vertical > 0


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)
