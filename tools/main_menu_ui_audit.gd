extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

const VIEWPORTS := [
	{"label": "mobile", "size": Vector2i(640, 1136)},
	{"label": "desktop", "size": Vector2i(900, 1400)},
]
const MIN_TOUCH_SIZE := Vector2(44.0, 44.0)
const VIEWPORT_BOUNDS_TOLERANCE := 14.0
const MAX_BUTTON_WIDTH_RATIO := 0.95
const MAX_BUTTON_HEIGHT_RATIO := 0.34
const MAX_FAILURES_PER_KIND := 80
const VIEWPORT_BLEED_ALLOWLIST := ["TopBarBg", "EventBannerDock", "EventBannerButton", "EventBannerToggleButton"]

var _failures: Array[String] = []
var _current_context := ""


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	for viewport in VIEWPORTS:
		await _run_viewport_audit(str(viewport.get("label", "viewport")), viewport.get("size", Vector2i(640, 1136)))
	if _failures.is_empty():
		print("MAIN_MENU_UI_AUDIT_OK")
		quit(0)
		return
	print("MAIN_MENU_UI_AUDIT_FAIL")
	for failure in _failures:
		push_error(failure)
	quit(1)


func _run_viewport_audit(label: String, viewport_size: Vector2i) -> void:
	DisplayServer.window_set_size(viewport_size)
	root.size = viewport_size
	var game_state := _create_isolated_game_state()
	await process_frame
	_prepare_state(game_state)
	await _settle_frames(2)
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(5)

	var screen_ids := [
		"main",
		"notice",
		"social",
		"gift",
		"mission",
		"guild",
		"daily",
		"hellgate",
		"devil",
		"battlemode",
		"cards",
		"collection",
		"party",
		"enchant",
		"evolve",
		"summon",
		"shop",
		"randombox",
		"emblem",
		"equipment",
		"legendstone",
		"help",
		"faq",
		"option",
		"myinfo",
	]
	for screen_id in screen_ids:
		await _show_and_audit(menu, label, screen_id)

	await _audit_nested_flows(menu, label)

	if is_instance_valid(menu):
		menu.queue_free()
	if is_instance_valid(game_state) and game_state.get_meta("codex_audit_created", false) == true:
		game_state.queue_free()
	await _settle_frames(2)


func _create_isolated_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.set_meta("codex_disable_persistence", true)
		if existing.has_method("reset_session_from_seed"):
			existing.call("reset_session_from_seed")
		return existing
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta("codex_disable_persistence", true)
	game_state.set_meta("codex_audit_created", true)
	root.add_child(game_state)
	return game_state


func _prepare_state(game_state: Node) -> void:
	var profile: Variant = game_state.get("player_profile")
	if profile is Dictionary:
		profile["username"] = "Codex"
		profile["profile_setup_complete"] = true
		game_state.set("player_profile", profile)
	if game_state.has_method("set_debug_tools_enabled"):
		game_state.call("set_debug_tools_enabled", true)
	if game_state.has_method("auto_fill_guild_party"):
		game_state.call("auto_fill_guild_party")
	if game_state.has_method("auto_fill_guild_explorer_party"):
		game_state.call("auto_fill_guild_explorer_party")


func _show_and_audit(menu: Node, viewport_label: String, screen_id: String) -> void:
	_current_context = "%s/%s" % [viewport_label, screen_id]
	menu.call("_show_screen", screen_id, false)
	await _settle_frames(4)
	_audit_visible_tree(menu, _current_context)


func _audit_nested_flows(menu: Node, viewport_label: String) -> void:
	await _show_and_audit(menu, viewport_label, "notice")
	menu.call("_open_notice_detail", "2026-05-03-rebuild")
	await _settle_frames(3)
	_current_context = "%s/notice_detail" % viewport_label
	_audit_visible_tree(menu, _current_context)
	menu.call("_close_notice_detail")
	await _settle_frames(2)

	await _show_and_audit(menu, viewport_label, "guild")
	for tab_index in range(4):
		menu.call("_select_guild_tab", tab_index)
		await _settle_frames(3)
		_current_context = "%s/guild_tab_%d" % [viewport_label, tab_index]
		_audit_visible_tree(menu, _current_context)
	menu.call("_select_guild_tab", 0)
	await _settle_frames(2)
	menu.call("_open_guild_info_action", "donate")
	await _settle_frames(2)
	_current_context = "%s/guild_donate_popup" % viewport_label
	_audit_visible_tree(menu, _current_context)
	menu.call("_open_guild_modal_action", "close")
	await _settle_frames(2)
	menu.call("_open_guild_manage_action", "open")
	await _settle_frames(2)
	_current_context = "%s/guild_manage_popup" % viewport_label
	_audit_visible_tree(menu, _current_context)
	menu.call("_open_guild_manage_action", "close")
	await _settle_frames(2)
	menu.call("_open_guild_upgrade_action", "open")
	await _settle_frames(2)
	_current_context = "%s/guild_upgrade_popup" % viewport_label
	_audit_visible_tree(menu, _current_context)
	menu.call("_open_guild_upgrade_action", "close")
	await _settle_frames(2)

	await _show_and_audit(menu, viewport_label, "cards")
	var cards: Array = menu.get("_sample_cards")
	if not cards.is_empty() and cards[0] is Dictionary:
		menu.call("_show_card_info_popup", int((cards[0] as Dictionary).get("id", 0)))
		await _settle_frames(3)
		_current_context = "%s/card_info_popup" % viewport_label
		_audit_visible_tree(menu, _current_context)
		menu.call("_hide_card_info_popup", false)
		await _settle_frames(2)

	await _show_and_audit(menu, viewport_label, "party")
	menu.call("_open_party_picker", 0)
	await _settle_frames(3)
	_current_context = "%s/party_picker" % viewport_label
	_audit_visible_tree(menu, _current_context)

	await _show_and_audit(menu, viewport_label, "enchant")
	menu.call("_open_enchant_picker", "main")
	await _settle_frames(24)
	_current_context = "%s/enchant_picker" % viewport_label
	_audit_visible_tree(menu, _current_context)

	await _show_and_audit(menu, viewport_label, "evolve")
	menu.call("_open_evolve_picker", "source")
	await _settle_frames(24)
	_current_context = "%s/evolve_picker" % viewport_label
	_audit_visible_tree(menu, _current_context)
	menu.call("_close_evolve_picker")
	await _settle_frames(2)


func _audit_visible_tree(root_node: Node, context: String) -> void:
	var viewport_rect := Rect2(Vector2.ZERO, root.size)
	var controls: Array[Control] = []
	_collect_visible_controls(root_node, controls)
	for control in controls:
		_check_viewport_bounds(control, viewport_rect, context)
		_check_touch_target(control, context)
		_check_button_footprint(control, viewport_rect, context)
		_check_scroll_container(control, context)
		_check_label_fit(control, context)
	_check_button_overlap(controls, context)


func _collect_visible_controls(node: Node, controls: Array[Control]) -> void:
	if node is Control:
		var control := node as Control
		if not control.is_visible_in_tree():
			return
		controls.append(control)
	for child in node.get_children():
		_collect_visible_controls(child, controls)


func _check_viewport_bounds(control: Control, viewport_rect: Rect2, context: String) -> void:
	if control.size.x <= 0.0 or control.size.y <= 0.0:
		return
	if _has_scroll_ancestor(control):
		return
	if _has_rotated_ancestor(control):
		return
	if VIEWPORT_BLEED_ALLOWLIST.has(str(control.name)):
		return
	if control is Label or control is BaseButton or control is ScrollContainer or control is Panel or control is TextureRect:
		var rect := control.get_global_rect()
		var clipped := rect.intersection(viewport_rect)
		if clipped.size.x < rect.size.x - VIEWPORT_BOUNDS_TOLERANCE or clipped.size.y < rect.size.y - VIEWPORT_BOUNDS_TOLERANCE:
			_fail("bounds", "%s: %s leaves viewport rect=%s viewport=%s" % [context, _node_path(control), str(rect), str(viewport_rect)])


func _check_touch_target(control: Control, context: String) -> void:
	if control is BaseButton:
		var button := control as BaseButton
		if button.disabled:
			return
		var action := str(button.get_meta("action", ""))
		if action == "":
			return
		if control.size.x < MIN_TOUCH_SIZE.x or control.size.y < MIN_TOUCH_SIZE.y:
			_fail("touch", "%s: %s action=%s touch %.1fx%.1f" % [context, _node_path(control), action, control.size.x, control.size.y])


func _check_button_footprint(control: Control, viewport_rect: Rect2, context: String) -> void:
	if control is not BaseButton:
		return
	var button := control as BaseButton
	if button.disabled:
		return
	var action := str(button.get_meta("action", ""))
	if action == "" or _button_size_allowlisted(control):
		return
	var rect := control.get_global_rect()
	var max_width := viewport_rect.size.x * MAX_BUTTON_WIDTH_RATIO
	var max_height := viewport_rect.size.y * MAX_BUTTON_HEIGHT_RATIO
	if rect.size.x > max_width or rect.size.y > max_height:
		_fail("button_size", "%s: %s action=%s footprint %.1fx%.1f is excessive for viewport %s" % [context, _node_path(control), action, rect.size.x, rect.size.y, str(viewport_rect.size)])


func _check_scroll_container(control: Control, context: String) -> void:
	if control is ScrollContainer:
		var scroll := control as ScrollContainer
		if scroll.mouse_filter != Control.MOUSE_FILTER_STOP:
			_fail("scroll", "%s: %s does not own touch drag input" % [context, _node_path(control)])
		if not scroll.follow_focus:
			_fail("scroll", "%s: %s does not follow focus" % [context, _node_path(control)])
		if scroll.scroll_deadzone < 4:
			_fail("scroll", "%s: %s touch drag deadzone is %d" % [context, _node_path(control), scroll.scroll_deadzone])
		if _has_button_descendant(scroll) and not _has_forwarded_scroll_button(scroll):
			_fail("scroll", "%s: %s has row buttons but no forwarded touch-drag handler" % [context, _node_path(control)])


func _check_label_fit(control: Control, context: String) -> void:
	if control is Label:
		var label := control as Label
		if label.text.strip_edges() == "":
			return
		if label.autowrap_mode != TextServer.AUTOWRAP_OFF:
			return
		var minimum := label.get_minimum_size()
		if minimum.x > label.size.x + 2.0 or minimum.y > label.size.y + 2.0:
			_fail("label", "%s: %s text may clip size=%s min=%s text=%s" % [context, _node_path(label), str(label.size), str(minimum), label.text.left(48)])


func _check_button_overlap(controls: Array[Control], context: String) -> void:
	var buttons: Array[Control] = []
	for control in controls:
		if _has_scroll_ancestor(control):
			continue
		if control is BaseButton and str(control.get_meta("action", "")) != "" and not (control as BaseButton).disabled:
			buttons.append(control)
	for i in range(buttons.size()):
		var a := buttons[i]
		var a_rect := a.get_global_rect()
		var a_modal := _modal_root_for(a)
		for j in range(i + 1, buttons.size()):
			var b := buttons[j]
			if _overlap_allowlisted(a, b):
				continue
			if _is_ancestor_or_descendant(a, b):
				continue
			var b_modal := _modal_root_for(b)
			if a_modal != b_modal and (a_modal != null or b_modal != null):
				continue
			var b_rect := b.get_global_rect()
			var overlap := a_rect.intersection(b_rect)
			if overlap.size.x <= 2.0 or overlap.size.y <= 2.0:
				continue
			var overlap_area := overlap.size.x * overlap.size.y
			var min_area := minf(a_rect.size.x * a_rect.size.y, b_rect.size.x * b_rect.size.y)
			if min_area > 0.0 and overlap_area / min_area > 0.18:
				_fail("overlap", "%s: %s overlaps %s by %.0f%%" % [context, _node_path(a), _node_path(b), overlap_area / min_area * 100.0])


func _settle_frames(count: int) -> void:
	for _index in range(count):
		await process_frame


func _node_path(node: Node) -> String:
	return str(node.get_path())


func _has_scroll_ancestor(control: Control) -> bool:
	var parent := control.get_parent()
	while parent != null:
		if parent is ScrollContainer:
			return true
		parent = parent.get_parent()
	return false


func _has_button_descendant(node: Node) -> bool:
	for child in node.get_children():
		if child is BaseButton:
			return true
		if _has_button_descendant(child):
			return true
	return false


func _has_forwarded_scroll_button(node: Node) -> bool:
	for child in node.get_children():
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


func _is_forwarded_scroll_method(method_name: StringName) -> bool:
	return method_name == &"_on_forwarded_touch_scroll_gui_input" or method_name == &"_on_forwarded_content_scroll_gui_input"


func _has_rotated_ancestor(control: Control) -> bool:
	var node: Node = control
	while node != null:
		if node is Control and absf((node as Control).rotation) > 0.001:
			return true
		node = node.get_parent()
	return false


func _modal_root_for(control: Control) -> Control:
	var node: Node = control
	var modal_root: Control = null
	while node != null:
		if node is Control:
			var name := str(node.name)
			if name.contains("Popup") or name.contains("Modal"):
				modal_root = node as Control
		node = node.get_parent()
	return modal_root


func _overlap_allowlisted(a: Control, b: Control) -> bool:
	var a_name := str(a.name)
	var b_name := str(b.name)
	if a_name.contains("HitArea") or b_name.contains("HitArea"):
		return true
	if a_name.contains("ClearButton") or b_name.contains("ClearButton"):
		return true
	if a_name.contains("EventBanner") or b_name.contains("EventBanner"):
		return true
	if a.get_parent() != null and str(a.get_parent().name) == "MaterialGrid":
		return true
	if b.get_parent() != null and str(b.get_parent().name) == "MaterialGrid":
		return true
	return false


func _button_size_allowlisted(button: Control) -> bool:
	var name := str(button.name)
	if name.contains("HitArea"):
		return true
	if name.contains("PreviewButton") or name.contains("ArtZoom"):
		return true
	var action := str(button.get_meta("action", ""))
	if action.begins_with("ui:card_slot:"):
		return true
	return false


func _is_ancestor_or_descendant(a: Node, b: Node) -> bool:
	return _is_ancestor(a, b) or _is_ancestor(b, a)


func _is_ancestor(candidate: Node, node: Node) -> bool:
	var parent := node.get_parent()
	while parent != null:
		if parent == candidate:
			return true
		parent = parent.get_parent()
	return false


func _fail(kind: String, message: String) -> void:
	var existing := 0
	for failure in _failures:
		if failure.begins_with("%s:" % kind):
			existing += 1
	if existing >= MAX_FAILURES_PER_KIND:
		return
	var formatted := "%s: %s" % [kind, message]
	if not _failures.has(formatted):
		_failures.append(formatted)
