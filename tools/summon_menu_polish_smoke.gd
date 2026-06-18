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

	menu.call("_show_screen", "summon")
	menu.call("_refresh_summon_menu")
	await process_frame
	_check_base_layout(menu)
	_check_pack_tab(menu, "card", 3)

	menu.set("_summon_tab", "item")
	menu.call("_refresh_summon_menu")
	await process_frame
	_check_pack_tab(menu, "item", 3)

	var gold_tab := _node(menu, "Canvas/ContentLayer/Screens/SummonMenu/PolishedLayout/TabRow/SummonTab2") as TextureButton
	_expect(gold_tab != null, "gold tab button exists for pressed-signal smoke")
	if gold_tab != null:
		gold_tab.emit_signal("pressed")
	await process_frame
	await process_frame
	_expect(str(menu.get("_summon_tab")) == "gold", "gold tab action switches the active summon tab")
	_check_gold_categories(menu)
	_check_no_bottom_overlap(menu)

	menu.set("_gold", 0)
	menu.set("_gems", 0)
	menu.call("_refresh_summon_menu")
	await process_frame
	var normal_one := _node(menu, "Canvas/ContentLayer/Screens/SummonMenu/PolishedLayout/GoldCategoryNormal/PackButton0") as TextureButton
	_expect(normal_one != null and normal_one.disabled, "unaffordable gold pack becomes disabled")
	_expect(normal_one != null and normal_one.modulate.a < 0.8, "disabled gold pack remains visibly dimmed")

	menu.set("_gold", 999999999)
	menu.set("_gems", 999999)
	menu.call("_refresh_summon_menu")
	await process_frame
	normal_one = _node(menu, "Canvas/ContentLayer/Screens/SummonMenu/PolishedLayout/GoldCategoryNormal/PackButton0") as TextureButton
	_expect(normal_one != null and not normal_one.disabled, "affordable gold pack can be clicked")
	if normal_one != null and not normal_one.disabled:
		var state := root.get_node_or_null("GameState")
		var owned_before := _owned_card_count(state)
		var click_start_msec := Time.get_ticks_msec()
		normal_one.emit_signal("pressed")
		normal_one.emit_signal("pressed")
		var reveal_latency_msec := await _wait_for_reveal_visible(menu, click_start_msec)
		await process_frame
		await process_frame
		_expect(menu.call("_ensure_summon_reveal_overlay") != null, "clicking a summon pack routes to reveal overlay without crashing")
		_expect(reveal_latency_msec >= 0 and reveal_latency_msec <= 500, "summon reveal becomes visible quickly after click (%d ms)" % reveal_latency_msec)
		_expect(_owned_card_count(state) == owned_before + 1, "rapid repeat pack presses only grant one summon")

	if is_instance_valid(menu):
		menu.queue_free()
	await process_frame

	if _failures.is_empty():
		print("SUMMON_MENU_POLISH_SMOKE_OK")
		quit(0)
	else:
		for failure: String in _failures:
			push_error("FAIL: %s" % failure)
		print("SUMMON_MENU_POLISH_SMOKE_FAIL")
		quit(1)


func _check_base_layout(menu: Node) -> void:
	var polished := _node(menu, "Canvas/ContentLayer/Screens/SummonMenu/PolishedLayout") as Control
	_expect(polished != null and polished.visible, "polished summon layout exists and is visible")
	_expect(_node(menu, "Canvas/ContentLayer/Screens/SummonMenu/PolishedLayout/HeroPanel") != null, "hero panel replaces the legacy sale banner")
	var old_sale_bar := _node(menu, "Canvas/ContentLayer/Screens/SummonMenu/SaleBar") as CanvasItem
	_expect(old_sale_bar != null and not old_sale_bar.visible, "legacy BIG SALE bar is hidden")
	for index: int in range(3):
		var tab := _node(menu, "Canvas/ContentLayer/Screens/SummonMenu/PolishedLayout/TabRow/SummonTab%d" % index) as TextureButton
		_expect(tab != null, "summon tab %d exists" % index)
		if tab != null:
			_expect(tab.size.x >= 44.0 and tab.size.y >= 44.0, "summon tab %d is touch-sized" % index)
			_expect(str(tab.get_meta("action", "")).begins_with("ui:summon_tab:"), "summon tab %d keeps ui action routing" % index)


func _check_pack_tab(menu: Node, tab_id: String, expected_offers: int) -> void:
	var root_path := "Canvas/ContentLayer/Screens/SummonMenu/PolishedLayout"
	for index: int in range(expected_offers):
		var card := _node(menu, "%s/OfferCard%d" % [root_path, index]) as Control
		_expect(card != null, "%s offer card %d exists" % [tab_id, index])
		var button := _node(menu, "%s/OfferCard%d/BuyButton" % [root_path, index]) as TextureButton
		_expect(button != null, "%s offer %d has a buy button" % [tab_id, index])
		if button != null:
			_expect(str(button.get_meta("action", "")) == "ui:summon_buy:%d" % index, "%s offer %d keeps buy action" % [tab_id, index])


func _check_gold_categories(menu: Node) -> void:
	var normal_panel_path := "Canvas/ContentLayer/Screens/SummonMenu/PolishedLayout/GoldCategoryNormal"
	var normal_panel := _node(menu, normal_panel_path) as Control
	_expect(normal_panel != null, "gold normal category panel exists")
	_expect(_node(menu, "Canvas/ContentLayer/Screens/SummonMenu/PolishedLayout/GoldCategoryUtility") == null, "gold utility category panel is removed")
	_expect(_node(menu, "Canvas/ContentLayer/Screens/SummonMenu/PolishedLayout/GoldCategoryRare") == null, "gold rare category panel is removed")
	for pack_index: int in range(3):
		var button := _node(menu, "%s/PackButton%d" % [normal_panel_path, pack_index]) as TextureButton
		_expect(button != null, "gold normal pack button %d exists" % pack_index)
		if button != null:
			_expect(str(button.get_meta("action", "")) == "ui:summon_buy:%d" % pack_index, "gold normal pack %d maps to offer index %d" % [pack_index, pack_index])


func _check_no_bottom_overlap(menu: Node) -> void:
	var polished := _node(menu, "Canvas/ContentLayer/Screens/SummonMenu/PolishedLayout") as Control
	var bottom_bar := _node(menu, "Canvas/BottomBar") as Control
	if polished == null or bottom_bar == null:
		_fail("cannot check summon bottom overlap without polished layout and bottom bar")
		return
	var max_bottom := _max_visible_control_bottom(polished)
	var bottom_top := bottom_bar.get_global_rect().position.y
	_expect(max_bottom <= bottom_top - 4.0, "polished summon layout stays above bottom nav (max %.1f / nav %.1f)" % [max_bottom, bottom_top])


func _wait_for_reveal_visible(menu: Node, click_start_msec: int) -> int:
	for _frame_index: int in range(20):
		var overlay := _node(menu, "Canvas/OverlayLayer/SummonRevealOverlay") as Control
		if overlay != null and overlay.visible:
			return Time.get_ticks_msec() - click_start_msec
		await process_frame
	return -1


func _max_visible_control_bottom(node: Node) -> float:
	var max_bottom := -INF
	if node is Control:
		var control := node as Control
		if control.visible:
			max_bottom = maxf(max_bottom, control.get_global_rect().end.y)
	for child: Node in node.get_children():
		max_bottom = maxf(max_bottom, _max_visible_control_bottom(child))
	return max_bottom


func _node(root_node: Node, path: String) -> Node:
	return root_node.get_node_or_null(path)


func _owned_card_count(state: Node) -> int:
	if state == null:
		return -1
	var cards: Variant = state.get("owned_cards")
	return cards.size() if cards is Array else -1


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_fail(message)


func _fail(message: String) -> void:
	if _failures.has(message):
		return
	_failures.append(message)
