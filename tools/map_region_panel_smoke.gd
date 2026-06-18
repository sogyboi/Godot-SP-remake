extends SceneTree

const GameStateScript = preload("res://scripts/game_state.gd")
const MapScene = preload("res://scenes/MapScene.tscn")
const QuestCampaignCatalogScript = preload("res://scripts/quest_campaign_catalog.gd")

const SAVE_DATA_PATH := "user://player_state.json"

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var original_save_bytes := FileAccess.get_file_as_bytes(SAVE_DATA_PATH) if FileAccess.file_exists(SAVE_DATA_PATH) else PackedByteArray()
	var game_state := _get_or_create_game_state()
	await process_frame
	await process_frame
	if game_state.has_method("reset_session_from_seed"):
		game_state.reset_session_from_seed()
	if game_state.has_method("set_debug_tools_enabled"):
		game_state.set_debug_tools_enabled(true)
	await process_frame
	await process_frame

	var map := MapScene.instantiate()
	root.add_child(map)
	await _drain_frames(3)

	var cases := [
		{"land_id": QuestCampaignCatalogScript.LAND_ID_BRIKEAZ, "marker_name": "Shrubland", "title": "Normal Forest"},
		{"land_id": QuestCampaignCatalogScript.LAND_ID_LYSIS, "marker_name": "VillagePlains", "title": "Silent Harbor"},
		{"land_id": QuestCampaignCatalogScript.LAND_ID_TRIALS, "marker_name": "BonePlateau", "title": "Central Base"},
	]
	for panel_case in cases:
		var ok := bool(map.call("debug_open_visual_target", "map_land", panel_case))
		await _drain_frames(2)
		_expect(ok, "debug_open_visual_target should accept %s/%s." % [str(panel_case["land_id"]), str(panel_case["marker_name"])])
		_assert_world_header(map)
		_assert_region_panel(map, str(panel_case["title"]))

	var hover_ok := bool(map.call("debug_open_visual_target", "map_land", {
		"land_id": QuestCampaignCatalogScript.LAND_ID_BRIKEAZ,
		"marker_name": "Shrubland",
	}))
	await _drain_frames(2)
	_expect(hover_ok, "debug target should return to Brikeaz/Shrubland.")
	map.call("_on_marker_hover_changed", "HillLand", true)
	await _drain_frames(2)
	_assert_panel_title_contains(map, "Rebels")
	var open_label := map.get_node_or_null("InfoPanel/OpenAreaButton/Label") as Label
	_expect(open_label != null and open_label.text == "SELECT", "hover preview should not turn ENTER ROUTE into a stale selected-route action.")
	map.call("_on_marker_hover_changed", "HillLand", false)
	await _drain_frames(2)
	_assert_panel_title_contains(map, "Normal Forest")

	var open_button := map.get_node_or_null("InfoPanel/OpenAreaButton") as BaseButton
	if open_button == null:
		_fail("region panel ENTER ROUTE button is missing.")
	else:
		open_button.emit_signal("pressed")
		await _drain_frames(5)
		var land_runtime := map.get_node_or_null("LandMapRuntime") as CanvasItem
		_expect(land_runtime != null and land_runtime.visible, "ENTER ROUTE should open the existing LandMapRuntime flow.")
		if land_runtime != null:
			land_runtime.visible = false

	var location_panel_ok := bool(map.call("debug_open_visual_target", "map_location_panel", {
		"land_id": QuestCampaignCatalogScript.LAND_ID_BRIKEAZ,
		"marker_name": "Shrubland",
	}))
	await _drain_frames(2)
	_expect(location_panel_ok, "debug target should open the Brikeaz location pager.")
	await _assert_location_pager_buttons(map)

	if map != null and is_instance_valid(map):
		map.queue_free()
		await _drain_frames(3)
	if not original_save_bytes.is_empty():
		_restore_save_bytes(original_save_bytes)

	if _failures.is_empty():
		print("MAP_REGION_PANEL_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	quit(1)


func _assert_region_panel(map: Node, expected_title_part: String) -> void:
	var panel := map.get_node_or_null("InfoPanel") as Control
	var map_backing := map.get_node_or_null("Screen/MapBacking") as ColorRect
	_expect(panel != null, "InfoPanel should exist.")
	if panel == null:
		return
	_expect(panel.visible, "region panel should be visible on the map-land target.")
	if map_backing != null:
		var panel_rect := Rect2(panel.position, panel.size * panel.scale.abs())
		var map_rect := Rect2(map_backing.position, map_backing.size)
		_expect(panel_rect.position.y >= map_rect.end.y + 8.0, "region panel should start below the map artwork.")
		_expect(panel_rect.end.y <= 1120.0, "region panel should stay inside the mobile view.")
	var open_button := map.get_node_or_null("InfoPanel/OpenAreaButton") as BaseButton
	_expect(open_button != null and open_button.visible, "ENTER ROUTE button should be visible.")
	if open_button != null:
		var touch_size := open_button.size * open_button.scale.abs()
		_expect(touch_size.x >= 44.0 and touch_size.y >= 44.0, "ENTER ROUTE button should stay touch-ready.")
		var button_rect := Rect2(open_button.global_position, touch_size)
		_expect(button_rect.end.x <= 620.0, "ENTER ROUTE button should stay inside the right edge.")
		_expect(open_button.get("ignore_texture_size") == true, "ENTER ROUTE button should ignore atlas texture size.")
		_expect(not open_button.disabled, "ENTER ROUTE should be enabled for unlocked debug routes.")
	_assert_panel_title_contains(map, expected_title_part)

	var rows_root := map.get_node_or_null("InfoPanel/RegionRouteRows") as Control
	_expect(rows_root != null and rows_root.visible, "RegionRouteRows should exist and be visible.")
	var visible_rows := 0
	if rows_root != null:
		for child in rows_root.get_children():
			if child is CanvasItem and (child as CanvasItem).visible:
				var name_label := child.get_node_or_null("NameLabel") as Label
				if name_label != null and not name_label.text.strip_edges().is_empty():
					visible_rows += 1
	_expect(visible_rows > 0, "region panel should show at least one linked route row.")


func _assert_world_header(map: Node) -> void:
	var header_bar := map.get_node_or_null("Screen/HeaderBar") as TextureRect
	var back_button := map.get_node_or_null("Screen/BackButton") as TextureButton
	_expect(header_bar != null, "world header bar should exist.")
	if header_bar != null:
		var header_rect := Rect2(header_bar.global_position, header_bar.size * header_bar.scale.abs())
		_expect(header_rect.position.x >= 0.0 and header_rect.end.x <= 620.0, "world header bar should fit inside the visible screen: %s." % str(header_rect))
		_expect(header_bar.expand_mode == TextureRect.EXPAND_IGNORE_SIZE, "world header bar should ignore atlas texture size.")
	_expect(back_button != null, "world back button should exist.")
	if back_button != null:
		var back_rect := Rect2(back_button.global_position, back_button.size * back_button.scale.abs())
		_expect(back_rect.position.x >= 0.0 and back_rect.end.x <= 620.0, "world back button should fit inside the visible screen.")
		_expect(back_button.ignore_texture_size, "world back button should ignore atlas texture size.")


func _assert_location_pager_buttons(map: Node) -> void:
	var prev_button := map.get_node_or_null("Screen/AreaMissionPanel/PrevPageButton") as TextureButton
	var next_button := map.get_node_or_null("Screen/AreaMissionPanel/NextPageButton") as TextureButton
	var page_label := map.get_node_or_null("Screen/AreaMissionPanel/PageLabel") as Label
	_expect(prev_button != null, "location pager previous button exists.")
	_expect(next_button != null, "location pager next button exists.")
	if prev_button == null or next_button == null:
		return
	for button_variant in [prev_button, next_button]:
		var button := button_variant as TextureButton
		_expect(button.visible, "%s should be visible when the land has multiple location pages." % button.name)
		_expect(button.size.x >= 44.0 and button.size.y >= 44.0, "%s should be finger sized, got %.1fx%.1f." % [button.name, button.size.x, button.size.y])
		_expect(button.mouse_filter == Control.MOUSE_FILTER_STOP, "%s should own touch input." % button.name)
		_expect(button.ignore_texture_size, "%s should ignore atlas texture size." % button.name)
		var label := button.get_node_or_null("Label") as Label
		_expect(label != null, "%s label exists." % button.name)
		if label != null:
			_expect(label.mouse_filter == Control.MOUSE_FILTER_IGNORE, "%s label should pass touch to the button." % button.name)
			_expect(label.size.x >= button.size.x and label.size.y >= button.size.y, "%s label should fill the touch box, got label %.1fx%.1f over button %.1fx%.1f." % [button.name, label.size.x, label.size.y, button.size.x, button.size.y])
	var start_page := int(map.get("_active_location_page"))
	next_button.emit_signal("pressed")
	await _drain_frames(2)
	_expect(int(map.get("_active_location_page")) == start_page + 1, "location pager next button should advance the page.")
	if page_label != null:
		_expect(page_label.text.find("PAGE %d" % [start_page + 2]) >= 0, "location pager label should update after next press.")
	prev_button.emit_signal("pressed")
	await _drain_frames(2)
	_expect(int(map.get("_active_location_page")) == start_page, "location pager previous button should return the page.")


func _assert_panel_title_contains(map: Node, expected_title_part: String) -> void:
	var title_label := map.get_node_or_null("InfoPanel/AreaNameLabel") as Label
	_expect(title_label != null and title_label.text.find(expected_title_part) >= 0, "region panel title should include '%s'." % expected_title_part)


func _get_or_create_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		return existing
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	root.add_child(game_state)
	return game_state


func _drain_frames(count: int) -> void:
	for _index in count:
		await process_frame


func _restore_save_bytes(bytes: PackedByteArray) -> void:
	var file := FileAccess.open(SAVE_DATA_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_buffer(bytes)
	file.close()


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	_failures.append(message)
