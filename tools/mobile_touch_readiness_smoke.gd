extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const LandMapScene := preload("res://scenes/LandMapScene.tscn")
const MissionMenuScene := preload("res://scenes/MissionMenuPrototype.tscn")
const ProfileSetupOverlayScene := preload("res://scenes/ProfileSetupOverlay.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

const MIN_TOUCH_TARGET_SIZE := Vector2(44.0, 44.0)

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _get_or_create_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		return existing
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	root.add_child(game_state)
	return game_state


func _run() -> void:
	_get_or_create_game_state()
	await _check_main_menu()
	await _check_land_map()
	await _check_mission_menu()
	await _check_profile_setup_overlay()
	if _failures.is_empty():
		print("MOBILE_TOUCH_READINESS_SMOKE_OK")
		quit()
		return
	for failure: String in _failures:
		push_error(failure)
	quit(1)


func _check_main_menu() -> void:
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame

	await _audit_main_menu_visible(menu, "main")
	for screen_id in ["notice", "social", "gift", "mission", "guild", "daily", "hellgate", "worldboss", "devil", "battlemode", "cards", "collection", "party", "enchant", "evolve", "summon", "shop", "randombox", "emblem", "equipment", "legendstone", "help", "faq", "option", "myinfo"]:
		menu.call("_show_screen", screen_id, false)
		await process_frame
		await process_frame
		await _audit_main_menu_visible(menu, screen_id)
	for guild_tab in range(4):
		menu.call("_show_screen", "guild", false)
		await process_frame
		menu.call("_open_guild_small_action", str(guild_tab))
		await process_frame
		await _audit_main_menu_visible(menu, "guild_tab_%d" % guild_tab)
	menu.call("_open_guild_upgrade_action", "open")
	await process_frame
	await _audit_main_menu_visible(menu, "guild_upgrade_popup")
	menu.call("_open_guild_upgrade_action", "close")
	await process_frame

	menu.call("_show_screen", "cards")
	await process_frame
	if not bool(menu.call("_trigger_back_navigation")):
		_fail("Main menu back navigation did not report handled from the cards screen.")
	elif str(menu.get("_current_screen")) != "main":
		_fail("Main menu back navigation did not return from cards to main.")

	menu.call("_show_screen", "evolve", false)
	await process_frame
	menu.call("_open_evolve_picker", "source")
	await process_frame
	await process_frame
	await _audit_main_menu_visible(menu, "evolve_picker")
	menu.call("_close_evolve_picker")
	await process_frame

	if is_instance_valid(menu):
		menu.queue_free()
	await process_frame


func _check_mission_menu() -> void:
	var mission := MissionMenuScene.instantiate()
	root.add_child(mission)
	await process_frame
	await process_frame

	_collect_touch_target_failures(mission, "MissionMenu")
	var current_payload: Dictionary = mission.get("_selected_stage_payload")
	var target_row: Control = null
	var target_payload: Dictionary = {}
	for index in range(1, 7):
		var row := mission.get_node_or_null("Screen/StageRows/StageRow%d" % index) as Control
		if row == null or not row.has_meta("stage_payload"):
			continue
		var payload_variant: Variant = row.get_meta("stage_payload")
		if not (payload_variant is Dictionary):
			continue
		var payload := payload_variant as Dictionary
		if _payload_id(payload) == "" or _payload_id(payload) == _payload_id(current_payload):
			continue
		target_row = row
		target_payload = payload
		break
	if target_row == null:
		_fail("Mission menu had no alternate stage row payload to tap with touch input.")
	else:
		var touch := InputEventScreenTouch.new()
		touch.index = 0
		touch.position = target_row.get_global_rect().get_center()
		touch.pressed = true
		target_row.emit_signal("gui_input", touch)
		await process_frame
		var selected_payload: Dictionary = mission.get("_selected_stage_payload")
		if _payload_id(selected_payload) != _payload_id(target_payload):
			_fail("Mission stage rows did not select from a finger tap.")

	if is_instance_valid(mission):
		mission.queue_free()
	await process_frame


func _check_profile_setup_overlay() -> void:
	var overlay := ProfileSetupOverlayScene.instantiate()
	root.add_child(overlay)
	await process_frame
	await process_frame

	var avatar_scroll := overlay.get_node_or_null("Panel/AvatarOptions") as ScrollContainer
	if avatar_scroll == null:
		_fail("Profile setup avatar scroller is missing.")
	else:
		if avatar_scroll.mouse_filter != Control.MOUSE_FILTER_STOP:
			_fail("Profile setup avatar scroller does not own finger drag input.")
		if avatar_scroll.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
			_fail("Profile setup avatar scroller has horizontal scrolling enabled.")
		if not avatar_scroll.follow_focus:
			_fail("Profile setup avatar scroller does not follow focus.")
		if avatar_scroll.scroll_deadzone < 4:
			_fail("Profile setup avatar scroller deadzone is too small for touch.")

	if is_instance_valid(overlay):
		overlay.queue_free()
	await process_frame


func _audit_main_menu_visible(menu: Node, label: String) -> void:
	_collect_touch_target_failures(menu, "MainMenu/%s" % label)
	_collect_scroll_failures(menu, "MainMenu/%s" % label)


func _check_land_map() -> void:
	var map := LandMapScene.instantiate()
	root.add_child(map)
	await process_frame
	await process_frame

	map.call("set_hosted_in_map_scene", true)

	_collect_touch_target_failures(map, "LandMap")

	var prev_button := map.get_node_or_null("Screen/LocationPager/PrevLocationButton") as TextureButton
	var next_button := map.get_node_or_null("Screen/LocationPager/NextLocationButton") as TextureButton
	if prev_button == null or prev_button.size.x < 150.0 or prev_button.size.y < 50.0:
		_fail("Land map previous-location button is still too small for touch.")
	if next_button == null or next_button.size.x < 150.0 or next_button.size.y < 50.0:
		_fail("Land map next-location button is still too small for touch.")

	map.call("_request_back_navigation")
	await process_frame
	if not is_instance_valid(map):
		_fail("Land map back request unexpectedly destroyed the hosted scene.")

	if is_instance_valid(map):
		map.queue_free()
	await process_frame


func _collect_touch_target_failures(node: Node, path: String) -> void:
	if node is Control and not (node as Control).is_visible_in_tree():
		return
	if node is BaseButton:
		var control := node as Control
		if control != null:
			var size := control.size
			if size.x < MIN_TOUCH_TARGET_SIZE.x or size.y < MIN_TOUCH_TARGET_SIZE.y:
				_fail("%s/%s has touch size %.1fx%.1f." % [path, node.name, size.x, size.y])
	if node is Control:
		path = "%s/%s" % [path, node.name]
	for child: Node in node.get_children():
		_collect_touch_target_failures(child, path)


func _collect_scroll_failures(node: Node, path: String) -> void:
	if node is Control and not (node as Control).is_visible_in_tree():
		return
	if node is ScrollContainer:
		var scroll := node as ScrollContainer
		if scroll.mouse_filter != Control.MOUSE_FILTER_STOP:
			_fail("%s/%s still allows pass-through input instead of owning touch drag." % [path, node.name])
		if scroll.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
			_fail("%s/%s still has horizontal scrolling enabled." % [path, node.name])
		if _horizontal_drag_moves_scroll(scroll):
			_fail("%s/%s still moves horizontally during touch drag." % [path, node.name])
		if not scroll.follow_focus:
			_fail("%s/%s does not follow focus while touch scrolling." % [path, node.name])
		if scroll.scroll_deadzone < 4:
			_fail("%s/%s has a touch drag deadzone that is too small." % [path, node.name])
		if _has_button_descendant(scroll) and not _has_forwarded_scroll_button(scroll):
			_fail("%s/%s has row buttons but no forwarded touch-drag handler." % [path, node.name])
		if _has_scroll_surface_descendant(scroll) and not _has_forwarded_scroll_surface(scroll):
			_fail("%s/%s has non-button surfaces but no forwarded touch-drag handler for full-area swipes." % [path, node.name])
		if _has_forwarded_scroll_surface(scroll) and _has_vertical_scroll_range(scroll) and not _surface_drag_moves_scroll(scroll):
			_fail("%s/%s non-button surface drag did not move the scroll position." % [path, node.name])
	if node is Control:
		path = "%s/%s" % [path, node.name]
	for child: Node in node.get_children():
		_collect_scroll_failures(child, path)


func _has_button_descendant(node: Node) -> bool:
	for child: Node in node.get_children():
		if child is BaseButton:
			return true
		if _has_button_descendant(child):
			return true
	return false


func _has_forwarded_scroll_button(node: Node) -> bool:
	for child: Node in node.get_children():
		if child is BaseButton:
			var control := child as Control
			if control != null:
				for connection: Dictionary in control.gui_input.get_connections():
					var callable: Callable = connection.get("callable", Callable())
					if _is_forwarded_scroll_method(callable.get_method()):
						return true
		if _has_forwarded_scroll_button(child):
			return true
	return false


func _has_scroll_surface_descendant(node: Node) -> bool:
	for child: Node in node.get_children():
		if child is ScrollContainer and child != node:
			continue
		if child is Control and child is not BaseButton and child is not ScrollContainer:
			return true
		if _has_scroll_surface_descendant(child):
			return true
	return false


func _has_forwarded_scroll_surface(node: Node) -> bool:
	return _first_forwarded_scroll_surface(node) != null


func _first_forwarded_scroll_surface(node: Node) -> Control:
	for child: Node in node.get_children():
		if child is ScrollContainer and child != node:
			continue
		if child is Control and child is not BaseButton and child is not ScrollContainer:
			var control := child as Control
			for connection: Dictionary in control.gui_input.get_connections():
				var callable: Callable = connection.get("callable", Callable())
				if _is_forwarded_scroll_method(callable.get_method()):
					return control
		var nested := _first_forwarded_scroll_surface(child)
		if nested != null:
			return nested
	return null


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


func _surface_drag_moves_scroll(scroll: ScrollContainer) -> bool:
	var surface := _first_forwarded_scroll_surface(scroll)
	if surface == null:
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


func _horizontal_drag_moves_scroll(scroll: ScrollContainer) -> bool:
	if scroll == null:
		return false
	scroll.scroll_horizontal = 8
	scroll.scroll_horizontal = 0
	var before := scroll.scroll_horizontal
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(220.0, 320.0)
	drag.relative = Vector2(-120.0, 0.0)
	scroll.emit_signal("gui_input", drag)
	return scroll.scroll_horizontal != before


func _fail(message: String) -> void:
	if _failures.has(message):
		return
	_failures.append(message)


func _is_forwarded_scroll_method(method_name: StringName) -> bool:
	return method_name == &"_on_forwarded_touch_scroll_gui_input" or method_name == &"_on_forwarded_content_scroll_gui_input"


func _payload_id(payload: Dictionary) -> String:
	return str(payload.get("stage_id", payload.get("id", "")))
