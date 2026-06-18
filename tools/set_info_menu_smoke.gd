extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := _create_isolated_game_state()
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(8)

	var more_set := menu.get_node_or_null("Canvas/ContentLayer/Screens/MoreMenu/MoreSetItem") as TextureButton
	_expect(more_set != null and str(more_set.get_meta("action", "")) == "show:setinfo", "MoreSetItem does not route to Set Info.")
	var more_equipment := menu.get_node_or_null("Canvas/ContentLayer/Screens/MoreMenu/MoreEquipment") as TextureButton
	_expect(more_equipment != null and str(more_equipment.get_meta("action", "")) == "show:equipment", "Equipment route was not preserved in More.")

	var opened := bool(menu.call("debug_open_visual_target", "setinfo"))
	await _settle_frames(6)
	_expect(opened, "debug_open_visual_target('setinfo') returned false.")
	_expect(bool(menu.call("debug_visual_target_ready", "setinfo")), "Set Info visual target was not ready.")
	var layout := menu.get_node_or_null("Canvas/ContentLayer/Screens/SetInfoMenu/RecoveredLayout") as Control
	_expect(layout != null, "Set Info RecoveredLayout missing.")
	if layout != null:
		var row := layout.get_node_or_null("Scroll/Content/SetInfoRow0") as Control
		_expect(row != null, "Set Info did not render a row.")
		if row != null:
			var bg := row.get_node_or_null("Bg") as TextureRect
			_expect(bg != null and bg.texture != null, "set_info_box.png row frame did not resolve.")
			var slot := row.get_node_or_null("Slot0") as Control
			var slot_bg := slot.get_node_or_null("Bg") as TextureRect if slot != null else null
			_expect(slot_bg != null and slot_bg.texture != null, "set_info_minibox.png slot frame did not resolve.")
		var filter := layout.get_node_or_null("Scroll/Content/SetInfoFilters/Filter1") as TextureButton
		_expect(filter != null and str(filter.get_meta("sound_kind", "")) == "tab", "Filter button is not wired to tab sound.")
		var sort := layout.get_node_or_null("Scroll/Content/SetInfoFilters/Sort1") as TextureButton
		_expect(sort != null and str(sort.get_meta("sound_kind", "")) == "tab", "Sort button is not wired to tab sound.")
		if filter != null:
			menu.call("_handle_ui_action", filter, str(filter.get_meta("action", "")))
			await _settle_frames(2)
			_expect(int(menu.get("_set_info_category_hash")) == 4, "Quest filter did not update the category hash.")
		if sort != null:
			menu.call("_handle_ui_action", sort, str(sort.get_meta("action", "")))
			await _settle_frames(2)
			_expect(str(menu.get("_set_info_sort_key")) == "name_asc", "Sort control did not update sort key.")
	menu.call("debug_play_named_sound", "card_open")
	menu.call("debug_play_named_sound", "set_complete")

	if is_instance_valid(menu):
		menu.queue_free()
	if is_instance_valid(game_state):
		game_state.queue_free()
	await _settle_frames(2)
	_finish("SET_INFO_MENU_SMOKE_OK", "SET_INFO_MENU_SMOKE_FAIL")


func _create_isolated_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.queue_free()
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta("codex_disable_persistence", true)
	root.add_child(game_state)
	return game_state


func _settle_frames(count: int) -> void:
	for _i in range(count):
		await process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _finish(ok_marker: String, fail_marker: String) -> void:
	if _failures.is_empty():
		print(ok_marker)
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print(fail_marker)
	quit(1)
