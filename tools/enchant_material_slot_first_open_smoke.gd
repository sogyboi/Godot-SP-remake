extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")

var _failures: Array[String] = []


func _initialize() -> void:
	create_timer(30.0).timeout.connect(_watchdog_timeout)
	call_deferred("_run")


func _watchdog_timeout() -> void:
	_fail("watchdog timed out")
	_finish()


func _run() -> void:
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(6)

	menu.set("_enchant_main_owned_id", 999999)
	menu.set("_enchant_material_owned_ids", [0, 0, 0, 0, 0, 0, 0, 0])
	menu.call("_show_screen", "enchant", false)
	await _settle_frames(3)

	var first_rects := _assert_empty_material_slots(menu, "first_open_empty")
	var state := root.get_node_or_null("GameState")
	if state == null or not state.has_method("get_enchant_target_cards"):
		_fail("GameState enchant target helper is unavailable.")
	else:
		var targets: Array = state.call("get_enchant_target_cards")
		if targets.is_empty():
			_fail("No enchant target cards were available.")
		else:
			var main_card := targets[0] as Dictionary
			menu.set("_enchant_main_owned_id", int(main_card.get("id", -1)))
			menu.call("_refresh_enchant_menu", false)
			await _settle_frames(2)
			_assert_empty_material_slots(menu, "after_target_selected", first_rects)

	if is_instance_valid(menu):
		menu.queue_free()
	await _settle_frames(1)
	_finish()


func _assert_empty_material_slots(menu: Node, context: String, expected_rects: Array[Rect2] = []) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for index in range(8):
		var slot := menu.get_node_or_null("Canvas/ContentLayer/Screens/EnchantMenu/MaterialGrid/MaterialSlot%d" % index) as TextureButton
		if slot == null:
			_fail("%s slot %d missing" % [context, index])
			continue
		var rect := slot.get_global_rect()
		rects.append(rect)
		if not slot.ignore_texture_size:
			_fail("%s slot %d still uses source texture size" % [context, index])
		if slot.stretch_mode != TextureButton.STRETCH_KEEP_ASPECT_CENTERED:
			_fail("%s slot %d stretch mode is not normalized" % [context, index])
		var add_badge := slot.get_node_or_null("AddBadge") as TextureRect
		if add_badge == null:
			_fail("%s slot %d add badge missing" % [context, index])
		else:
			if not add_badge.visible:
				_fail("%s slot %d add badge hidden" % [context, index])
			if add_badge.position != Vector2.ZERO or add_badge.size != slot.size:
				_fail("%s slot %d add badge rect %s does not match slot %s" % [context, index, str(add_badge.get_rect()), str(slot.get_rect())])
		var art := slot.get_node_or_null("MaterialCardArt") as TextureRect
		if art == null:
			_fail("%s slot %d material art node missing" % [context, index])
		elif art.size != slot.size:
			_fail("%s slot %d material art size %s does not match slot %s" % [context, index, str(art.size), str(slot.size)])
		if index > 0:
			var previous := rects[index - 1]
			if index % 4 != 0 and rect.position.x <= previous.position.x:
				_fail("%s slot %d is not to the right of the prior slot" % [context, index])
			if index % 4 == 0 and rect.position.y <= rects[index - 4].position.y:
				_fail("%s slot %d is not below its first-row counterpart" % [context, index])
		if expected_rects.size() == 8:
			var expected := expected_rects[index]
			if rect.position.distance_to(expected.position) > 0.5 or rect.size.distance_to(expected.size) > 0.5:
				_fail("%s slot %d rect changed from %s to %s" % [context, index, str(expected), str(rect)])
	return rects


func _settle_frames(count: int) -> void:
	for _index in range(count):
		await process_frame


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)
	push_error("FAIL: %s" % message)


func _finish() -> void:
	if _failures.is_empty():
		print("ENCHANT_MATERIAL_SLOT_FIRST_OPEN_SMOKE_OK")
		quit(0)
		return
	print("ENCHANT_MATERIAL_SLOT_FIRST_OPEN_SMOKE_FAIL")
	quit(1)
