extends SceneTree

const LayoutMoverCore := preload("res://addons/layout_mover/layout_mover_core.gd")
const RuntimeLayoutMoverScript := preload("res://scripts/runtime_layout_mover.gd")
const CardInfoPopupScene := preload("res://scenes/CardInfoPopup.tscn")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene := Control.new()
	scene.name = "RuntimeLayoutMoverSmokeScene"
	scene.size = Vector2(640.0, 1136.0)
	root.add_child(scene)

	var parent_menu := Control.new()
	parent_menu.name = "ParentMenu"
	parent_menu.position = Vector2(80.0, 80.0)
	parent_menu.size = Vector2(240.0, 180.0)
	scene.add_child(parent_menu)
	parent_menu.owner = scene

	var authored_button := TextureButton.new()
	authored_button.name = "AuthoredButton"
	authored_button.position = Vector2(20.0, 24.0)
	authored_button.size = Vector2(90.0, 44.0)
	authored_button.set_meta("action", "ui:authored")
	parent_menu.add_child(authored_button)
	authored_button.owner = scene

	var generated_button := TextureButton.new()
	generated_button.name = "RuntimeGeneratedButton"
	generated_button.position = Vector2(24.0, 28.0)
	generated_button.size = Vector2(92.0, 48.0)
	generated_button.set_meta("action", "ui:generated")
	parent_menu.add_child(generated_button)

	var overlay := Control.new()
	overlay.name = "MoverOverlay"
	overlay.position = Vector2.ZERO
	overlay.size = Vector2(640.0, 1136.0)
	scene.add_child(overlay)

	await process_frame

	var pick_point := Vector2(130.0, 134.0)
	var editor_pick := LayoutMoverCore.collect_pick_candidates(scene, pick_point, true)
	_expect(_candidate_list_has_node(editor_pick.get("candidates", []), authored_button), "Editor pick keeps scene-owned button.")
	_expect(not _candidate_list_has_node(editor_pick.get("candidates", []), generated_button), "Editor pick excludes generated runtime button.")

	var runtime_pick := LayoutMoverCore.collect_runtime_pick_candidates(scene, pick_point, true, overlay)
	var runtime_candidates: Array = runtime_pick.get("candidates", [])
	_expect(_candidate_list_has_node(runtime_candidates, generated_button), "Runtime pick allows generated live button.")
	_expect(_candidate_list_has_node(runtime_candidates, parent_menu), "Runtime pick includes useful parent menu.")
	_expect(not _candidate_list_has_node(runtime_candidates, overlay), "Runtime pick excludes mover overlay.")
	if not runtime_candidates.is_empty():
		_expect((runtime_candidates[0].get("node", null) as Node) == generated_button, "Runtime top candidate uses live draw/order priority.")

	var generated_warnings := LayoutMoverCore.layout_warnings_for_node(generated_button, scene)
	_expect(not generated_warnings.is_empty(), "Generated live node reports layout warnings.")

	var original_entry := LayoutMoverCore.make_override_entry(authored_button, scene)
	authored_button.position += Vector2(13.0, 17.0)
	authored_button.size += Vector2(7.0, 9.0)
	var moved_entry := LayoutMoverCore.make_override_entry(authored_button, scene)
	var json_text := JSON.stringify({"version": 1, "scenes": {"SmokeScene": {"ParentMenu/AuthoredButton": moved_entry}}}, "\t")
	var parsed: Variant = JSON.parse_string(json_text)
	_expect(parsed is Dictionary, "Runtime override JSON round-trips as a dictionary.")

	authored_button.position = Vector2.ZERO
	authored_button.size = Vector2(1.0, 1.0)
	_expect(LayoutMoverCore.apply_override_entry(authored_button, moved_entry), "Runtime override entry applies position/size.")
	_expect(authored_button.position == Vector2(33.0, 41.0), "Applied override restores moved position.")
	_expect(authored_button.size == Vector2(97.0, 53.0), "Applied override restores moved size.")

	var changes := LayoutMoverCore.property_changes_for_override_entry(authored_button, moved_entry)
	_expect(_change_list_has_property(changes, "position"), "Bake helper exposes position change.")
	_expect(_change_list_has_property(changes, "size"), "Bake helper exposes size change.")

	LayoutMoverCore.apply_override_entry(authored_button, original_entry)
	_expect(authored_button.position == Vector2(20.0, 24.0), "Reset-style original entry restores original position.")
	_expect(authored_button.size == Vector2(90.0, 44.0), "Reset-style original entry restores original size.")

	var image := Image.create(20, 10, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	var sprite := Sprite2D.new()
	sprite.name = "RuntimeSprite"
	sprite.texture = ImageTexture.create_from_image(image)
	sprite.centered = false
	sprite.position = Vector2(400.0, 200.0)
	scene.add_child(sprite)
	sprite.owner = scene
	sprite.scale = LayoutMoverCore.resized_sprite_scale(sprite, Vector2(20.0, 10.0))
	var sprite_entry := LayoutMoverCore.make_override_entry(sprite, scene)
	var sprite_changes := LayoutMoverCore.property_changes_for_override_entry(sprite, sprite_entry)
	_expect(_change_list_has_property(sprite_changes, "scale"), "Bake helper exposes Sprite2D scale change.")

	var mover := RuntimeLayoutMoverScript.new()
	root.add_child(mover)
	await process_frame
	var f9 := InputEventKey.new()
	f9.keycode = KEY_F9
	f9.pressed = true
	mover.call("_input", f9)
	_expect(not bool(mover.get("_mode_enabled")), "F9 no longer toggles runtime layout mover mode.")

	var f5 := InputEventKey.new()
	f5.keycode = KEY_F5
	f5.pressed = true
	mover.call("_input", f5)
	_expect(bool(mover.get("_mode_enabled")), "F5 toggles runtime layout mover mode.")

	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = pick_point
	click.pressed = true
	mover.call("_input", click)
	_expect(bool(mover.get("_candidate_stack_frozen")), "Runtime click freezes the candidate stack.")
	var frozen_candidates: Array = mover.get("_picked_candidates")
	_expect(not frozen_candidates.is_empty(), "Runtime click records frozen candidates.")
	_expect(mover.get("_active_node") == generated_button, "Runtime mover _input mouse fallback selects generated button.")

	var parent_index := _candidate_index_for_node(frozen_candidates, parent_menu)
	if parent_index == -1:
		_failures.append("Frozen runtime candidates include parent menu for number-key selection.")
	elif parent_index < 9:
		var parent_tag_text := str(mover.call("_candidate_tag_text", frozen_candidates[parent_index], parent_index))
		_expect(parent_tag_text.contains("PARENT"), "Parent candidate display metadata includes PARENT tag.")
		var parent_key := InputEventKey.new()
		parent_key.keycode = _keycode_for_candidate_index(parent_index)
		parent_key.pressed = true
		mover.call("_input", parent_key)
		_expect(mover.get("_active_node") == parent_menu, "Number key selects frozen parent candidate.")

	var generated_index := _candidate_index_for_node(frozen_candidates, generated_button)
	if generated_index == -1:
		_failures.append("Frozen runtime candidates include generated button for number-key nudge.")
	elif generated_index < 9:
		var generated_key := InputEventKey.new()
		generated_key.keycode = _keycode_for_candidate_index(generated_index)
		generated_key.pressed = true
		mover.call("_input", generated_key)
		var generated_position_before := generated_button.position
		var right := InputEventKey.new()
		right.keycode = KEY_RIGHT
		right.pressed = true
		mover.call("_input", right)
		_expect(generated_button.position == generated_position_before + Vector2.RIGHT, "Arrow keys still move selected node after number-key selection.")

	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = pick_point
	release.pressed = false
	mover.call("_input", release)

	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	mover.call("_input", esc)
	_expect(not bool(mover.get("_candidate_stack_frozen")), "Esc clears frozen runtime candidates.")
	_expect(mover.get("_active_node") == null, "Esc clears the active runtime layout selection.")

	var tab := InputEventKey.new()
	tab.keycode = KEY_TAB
	tab.pressed = true
	mover.call("_input", tab)
	_expect(not bool(mover.get("_panel_visible")), "Runtime mover Tab hides the panel for covered targets.")

	var popup := CardInfoPopupScene.instantiate() as Control
	root.add_child(popup)
	await process_frame
	mover.call("_set_mode", true)
	var close_button := popup.get_node_or_null("CloseButton") as Control
	if close_button == null:
		_failures.append("CardInfoPopup CloseButton exists for runtime picker regression.")
	else:
		var close_point := close_button.get_global_rect().get_center()
		var close_click := InputEventMouseButton.new()
		close_click.button_index = MOUSE_BUTTON_LEFT
		close_click.position = close_point
		close_click.pressed = true
		mover.call("_input", close_click)
		_expect(mover.get("_active_node") == close_button, "Runtime mover selects CardInfoPopup CloseButton through mouse fallback.")
	popup.queue_free()
	mover.queue_free()

	scene.queue_free()
	await process_frame

	if _failures.is_empty():
		print("RUNTIME_LAYOUT_MOVER_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error("FAIL: %s" % failure)
	print("RUNTIME_LAYOUT_MOVER_SMOKE_FAIL")
	quit(1)


func _candidate_list_has_node(candidates: Array, node: Node) -> bool:
	for candidate in candidates:
		if candidate.get("node", null) == node:
			return true
	return false


func _candidate_index_for_node(candidates: Array, node: Node) -> int:
	for index in range(candidates.size()):
		if (candidates[index] as Dictionary).get("node", null) == node:
			return index
	return -1


func _keycode_for_candidate_index(index: int) -> int:
	match index:
		0:
			return KEY_1
		1:
			return KEY_2
		2:
			return KEY_3
		3:
			return KEY_4
		4:
			return KEY_5
		5:
			return KEY_6
		6:
			return KEY_7
		7:
			return KEY_8
		8:
			return KEY_9
	return KEY_0


func _change_list_has_property(changes: Array, property_name: String) -> bool:
	for change in changes:
		if str(change.get("property", "")) == property_name:
			return true
	return false


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
