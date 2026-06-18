extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

const VIEWPORT_SIZE := Vector2i(640, 1136)
const TARGET_TOP_Y := 64.0
const TOP_TOLERANCE := 4.0
const BOTTOM_TOLERANCE := 4.0
const MIN_SCROLL_HEIGHT := 820.0

var _failures: Array[String] = []


func _initialize() -> void:
	create_timer(30.0).timeout.connect(_watchdog_timeout)
	call_deferred("_run")


func _watchdog_timeout() -> void:
	_fail("watchdog timed out")
	_finish()


func _run() -> void:
	DisplayServer.window_set_size(VIEWPORT_SIZE)
	root.size = VIEWPORT_SIZE
	var game_state := _get_or_create_game_state()
	_prepare_profile(game_state)
	await _settle_frames(2)

	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(5)

	var specs := [
		{"screen_id": "notice", "layout_path": "Canvas/ContentLayer/Screens/NoticeMenu/RecoveredLayout", "scroll_path": "Scroll"},
		{"screen_id": "mission", "layout_path": "Canvas/ContentLayer/Screens/MissionMenu/RecoveredLayout", "scroll_path": "Scroll"},
		{"screen_id": "daily", "layout_path": "Canvas/ContentLayer/Screens/DailyMenu/RecoveredLayout", "scroll_path": "Scroll"},
		{"screen_id": "inventory", "layout_path": "Canvas/ContentLayer/Screens/InventoryMenu/RecoveredLayout", "scroll_path": "Scroll"},
		{"screen_id": "option", "layout_path": "Canvas/ContentLayer/Screens/OptionMenu/RecoveredLayout", "scroll_path": "Scroll"},
		{"screen_id": "randombox", "layout_path": "Canvas/ContentLayer/Screens/RandomboxMenu/RecoveredLayout", "scroll_path": "Scroll"},
		{"screen_id": "emblem", "layout_path": "Canvas/ContentLayer/Screens/EmblemMenu/RecoveredLayout", "scroll_path": "Scroll"},
		{"screen_id": "faq", "layout_path": "Canvas/ContentLayer/Screens/FaqMenu/RecoveredLayout", "scroll_path": "Scroll"},
		{"screen_id": "help", "layout_path": "Canvas/ContentLayer/Screens/HelpMenu/RecoveredLayout", "scroll_path": "Scroll"},
		{"screen_id": "legendstone", "layout_path": "Canvas/ContentLayer/Screens/LegendstoneMenu/RecoveredLayout", "scroll_path": "Scroll"},
		{"screen_id": "myinfo", "layout_path": "Canvas/ContentLayer/Screens/MyinfoMenu", "scroll_path": "Scroll"},
		{"screen_id": "equipment", "layout_path": "Canvas/ContentLayer/Screens/EquipmentMenu", "scroll_path": "SmartRoot/Scroll", "min_scroll_height": 430.0},
	]
	for spec: Dictionary in specs:
		await _check_tall_screen(menu, spec)

	if is_instance_valid(menu):
		menu.queue_free()
	await _settle_frames(1)
	_finish()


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


func _prepare_profile(game_state: Node) -> void:
	if game_state == null:
		return
	if game_state.has_method("reset_session_from_seed"):
		game_state.call("reset_session_from_seed")
	var profile: Variant = game_state.get("player_profile")
	if profile is Dictionary:
		var profile_dict := (profile as Dictionary).duplicate(true)
		profile_dict["username"] = "Codex"
		profile_dict["profile_setup_complete"] = true
		profile_dict["profile_picture_path"] = "res://ref/sprites/qb_t_288.png"
		game_state.set("player_profile", profile_dict)
	if game_state.has_method("refresh_time_gated_profile_state"):
		game_state.call("refresh_time_gated_profile_state", false, false)


func _check_tall_screen(menu: Node, spec: Dictionary) -> void:
	var screen_id := str(spec.get("screen_id", ""))
	menu.call("_show_screen", screen_id, false)
	await _settle_frames(4)
	if screen_id == "daily":
		menu.call("_refresh_daily_menu")
		await _settle_frames(1)

	var bottom_bar := menu.get_node_or_null("Canvas/BottomBar") as Control
	_expect(bottom_bar != null, "%s bottom bar exists" % screen_id)
	if bottom_bar == null:
		return
	var bottom_top := bottom_bar.get_global_rect().position.y
	var layout_path := str(spec.get("layout_path", ""))
	var layout := menu.get_node_or_null(layout_path) as Control
	_expect(layout != null, "%s layout exists at %s" % [screen_id, layout_path])
	if layout == null:
		return

	var layout_rect := layout.get_global_rect()
	_expect(absf(layout_rect.position.y - TARGET_TOP_Y) <= TOP_TOLERANCE, "%s layout top is %.1f, expected %.1f" % [screen_id, layout_rect.position.y, TARGET_TOP_Y])
	_expect(absf(layout_rect.end.y - bottom_top) <= BOTTOM_TOLERANCE, "%s layout bottom is %.1f, bottom nav starts %.1f" % [screen_id, layout_rect.end.y, bottom_top])

	var shell_bg := layout.get_node_or_null("ShellBg") as Control
	_expect(shell_bg != null, "%s shell background exists" % screen_id)
	if shell_bg != null:
		var shell_rect := shell_bg.get_global_rect()
		_expect(shell_rect.position.y <= TARGET_TOP_Y + 12.0, "%s shell background starts near the target top" % screen_id)
		_expect(shell_rect.end.y <= bottom_top - 12.0 and shell_rect.end.y >= bottom_top - 24.0, "%s shell background reaches the lower usable area" % screen_id)

	var scroll_path := str(spec.get("scroll_path", "Scroll"))
	var scroll := layout.get_node_or_null(scroll_path) as ScrollContainer
	_expect(_scroll_is_touch_ready(scroll), "%s feed scroll is touch-ready" % screen_id)
	if scroll != null:
		var min_scroll_height := float(spec.get("min_scroll_height", MIN_SCROLL_HEIGHT))
		var scroll_rect := scroll.get_global_rect()
		_expect(scroll_rect.size.y >= min_scroll_height, "%s scroll height %.1f is tall enough" % [screen_id, scroll_rect.size.y])
		_expect(scroll_rect.end.y <= bottom_top - 24.0, "%s scroll ends above bottom nav" % screen_id)

	_check_visible_controls_clear_bottom_nav(layout, bottom_top, screen_id)

	if screen_id == "notice":
		await _check_notice_detail(menu, layout, bottom_top)
	elif screen_id == "daily":
		_check_daily_root(layout, bottom_top)
	elif screen_id == "inventory":
		_check_inventory_action_buttons(layout)
	elif screen_id == "equipment":
		await _check_equipment_sell_footer(menu, layout, bottom_top)


func _check_notice_detail(menu: Node, layout: Control, bottom_top: float) -> void:
	var latest_id := str(menu.call("_notice_latest_id"))
	_expect(latest_id != "", "notice latest id exists")
	if latest_id == "":
		return
	menu.call("_open_notice_detail", latest_id)
	await _settle_frames(2)
	var feed_scroll := layout.get_node_or_null("Scroll") as ScrollContainer
	var detail := layout.get_node_or_null("DetailView") as Control
	_expect(detail != null and detail.visible, "notice detail opens")
	if detail != null and feed_scroll != null:
		_expect(detail.size == feed_scroll.size, "notice detail uses the tall feed rect")
		_expect(detail.get_global_rect().end.y <= bottom_top - 24.0, "notice detail clears bottom nav")
	var detail_scroll := detail.get_node_or_null("Scroll") as ScrollContainer if detail != null else null
	_expect(_scroll_is_touch_ready(detail_scroll), "notice detail body scroll is touch-ready")
	if detail_scroll != null:
		_expect(detail_scroll.size.y >= 660.0, "notice detail body scroll expands vertically")
	menu.call("_close_notice_detail")
	await _settle_frames(1)


func _check_daily_root(layout: Control, bottom_top: float) -> void:
	var scroll := layout.get_node_or_null("Scroll") as ScrollContainer
	var root_panel := layout.get_node_or_null("Scroll/Content/DailyRoot") as Control
	_expect(root_panel != null, "daily root exists")
	if root_panel == null or scroll == null:
		return
	_expect(root_panel.size.y >= scroll.size.y - 2.0, "daily root fills the taller scroll")
	_expect(root_panel.get_global_rect().end.y <= scroll.get_global_rect().end.y + 2.0, "daily root stays inside scroll viewport")
	_expect(root_panel.get_global_rect().end.y <= bottom_top - 24.0, "daily root clears bottom nav")
	var reward := root_panel.get_node_or_null("RewardStrip") as Control
	var footer := root_panel.get_node_or_null("FooterPanel") as Control
	var roulette := root_panel.get_node_or_null("RoulettePanel") as Control
	_expect(reward != null and footer != null and roulette != null, "daily lower panels exist")
	if reward != null and footer != null and roulette != null:
		_expect(reward.position.y > 530.0, "daily reward strip is anchored lower")
		_expect(footer.position.y > reward.position.y, "daily party panel follows reward strip")
		_expect(roulette.position.y > footer.position.y, "daily roulette panel follows party panel")
		_expect(absf(roulette.position.y + roulette.size.y - root_panel.size.y) <= 1.0, "daily roulette panel reaches root bottom")


func _check_inventory_action_buttons(layout: Control) -> void:
	var action_names := ["OpenButton", "UseButton", "BattleButton", "HellButton"]
	var checked := 0
	var slots: Array[Control] = []
	_collect_inventory_slots(layout, slots)
	for slot: Control in slots:
		var slot_rect := Rect2(Vector2.ZERO, slot.size).grow(0.5)
		var button_rects: Array[Rect2] = []
		for action_name: String in action_names:
			var button := slot.get_node_or_null(action_name) as TextureButton
			if button == null:
				continue
			var local_rect := Rect2(button.position, button.size)
			_expect(slot_rect.encloses(local_rect), "inventory/%s/%s stays inside item slot" % [slot.name, action_name])
			_expect(bool(button.get_meta("fit_to_rect", false)), "inventory/%s/%s button art fits its target rect" % [slot.name, action_name])
			for existing_rect: Rect2 in button_rects:
				_expect(not existing_rect.intersects(local_rect, true), "inventory/%s/%s does not overlap sibling action buttons" % [slot.name, action_name])
			button_rects.append(local_rect)
			checked += 1
	_expect(checked >= 4, "inventory action buttons were checked")


func _collect_inventory_slots(node: Node, slots: Array[Control]) -> void:
	if node is Control and node.has_meta("profile_key"):
		slots.append(node as Control)
	for child: Node in node.get_children():
		_collect_inventory_slots(child, slots)


func _check_equipment_sell_footer(menu: Node, layout: Control, bottom_top: float) -> void:
	var root_panel := layout.get_node_or_null("SmartRoot") as Control
	_expect(root_panel != null, "equipment smart root exists")
	if root_panel == null:
		return
	var footer := root_panel.get_node_or_null("FooterPanel") as Control
	var sell_mode := root_panel.get_node_or_null("SellModeButton") as TextureButton
	var sell_confirm := root_panel.get_node_or_null("SellConfirmButton") as TextureButton
	_expect(footer != null and sell_mode != null and sell_confirm != null, "equipment sell footer controls exist")
	if footer == null or sell_mode == null or sell_confirm == null:
		return
	var footer_rect := footer.get_global_rect()
	var mode_rect := sell_mode.get_global_rect()
	var confirm_rect := sell_confirm.get_global_rect()
	_expect(footer_rect.end.y <= bottom_top - 24.0, "equipment footer clears bottom nav")
	_expect(mode_rect.end.y <= footer_rect.end.y - 8.0, "equipment sell mode button stays inside footer")
	_expect(confirm_rect.end.y <= footer_rect.end.y - 8.0, "equipment sell confirm button stays inside footer")
	_expect(not mode_rect.intersects(confirm_rect, true), "equipment sell buttons do not overlap")
	menu.call("_handle_ui_action", sell_mode, "ui:equipment_sell_toggle")
	await _settle_frames(2)
	_expect(bool(menu.get("_equipment_sell_mode")), "equipment sell mode toggles on")
	mode_rect = sell_mode.get_global_rect()
	confirm_rect = sell_confirm.get_global_rect()
	_expect(mode_rect.end.y <= bottom_top - 32.0, "equipment sell mode button remains above bottom nav after toggle")
	_expect(confirm_rect.end.y <= bottom_top - 32.0, "equipment sell confirm button remains above bottom nav after toggle")
	_expect(not sell_mode.disabled, "equipment sell mode button remains clickable after toggle")


func _scroll_is_touch_ready(scroll: ScrollContainer) -> bool:
	return scroll != null \
		and scroll.mouse_filter == Control.MOUSE_FILTER_STOP \
		and scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED \
		and scroll.follow_focus \
		and scroll.scroll_deadzone >= 4


func _check_visible_controls_clear_bottom_nav(node: Node, bottom_top: float, context: String) -> void:
	if node is Control:
		var control := node as Control
		if not control.is_visible_in_tree():
			return
		if node is BaseButton or node is ScrollContainer:
			var rect := _clip_to_scroll_ancestors(control)
			if rect.size.y > 0.0:
				_expect(rect.end.y <= bottom_top - 1.0, "%s/%s visible control overlaps bottom nav at %.1f" % [context, node.name, rect.end.y])
	for child: Node in node.get_children():
		_check_visible_controls_clear_bottom_nav(child, bottom_top, context)


func _clip_to_scroll_ancestors(control: Control) -> Rect2:
	var rect := control.get_global_rect()
	var parent := control.get_parent()
	while parent != null:
		if parent is ScrollContainer or (parent is Control and (parent as Control).clip_contents):
			rect = rect.intersection((parent as Control).get_global_rect())
		parent = parent.get_parent()
	return rect


func _settle_frames(count: int) -> void:
	for _index: int in range(count):
		await process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	_failures.append(message)
	push_error("FAIL: %s" % message)


func _finish() -> void:
	if _failures.is_empty():
		print("MAIN_MENU_TALL_SHELL_LAYOUT_SMOKE_OK")
		quit(0)
		return
	print("MAIN_MENU_TALL_SHELL_LAYOUT_SMOKE_FAIL")
	quit(1)
