extends SceneTree

const LayoutMoverCore := preload("res://addons/layout_mover/layout_mover_core.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene := Control.new()
	scene.name = "LayoutMoverSmokeScene"
	scene.size = Vector2(640.0, 1136.0)
	root.add_child(scene)

	var panel := Control.new()
	panel.name = "PanelRoot"
	panel.position = Vector2(100.0, 100.0)
	panel.size = Vector2(300.0, 300.0)
	scene.add_child(panel)
	panel.owner = scene

	var button := TextureButton.new()
	button.name = "MissionShortcut"
	button.position = Vector2(20.0, 30.0)
	button.size = Vector2(80.0, 50.0)
	button.set_meta("action", "show:mission")
	panel.add_child(button)
	button.owner = scene

	var label := Label.new()
	label.name = "PackedInternalLabel"
	label.position = Vector2(22.0, 32.0)
	label.size = Vector2(60.0, 24.0)
	button.add_child(label)

	await process_frame

	var point := Vector2(145.0, 165.0)
	var pick_result: Dictionary = LayoutMoverCore.collect_pick_candidates(scene, point, true)
	var candidates: Array = pick_result.get("candidates", [])
	_expect(candidates.size() >= 2, "Click-pick returns the button and parent candidates.")
	if candidates.size() >= 2:
		_expect((candidates[0].get("node", null) as Node) == button, "Top candidate is the deepest visible scene-owned button.")
		_expect(_candidate_list_has_node(candidates, panel), "Candidate list includes useful parent menu/container.")

	var blocked: Array = pick_result.get("blocked", [])
	_expect(_blocked_list_has_node(blocked, label), "Packed/internal node under cursor is reported as blocked.")

	var small_step := LayoutMoverCore.step_for_modifiers(false, false)
	var mid_step := LayoutMoverCore.step_for_modifiers(true, false)
	var large_step := LayoutMoverCore.step_for_modifiers(true, true)
	_expect(is_equal_approx(small_step, 1.0), "Default arrow step is 1px.")
	_expect(is_equal_approx(mid_step, 10.0), "Shift arrow step is 10px.")
	_expect(is_equal_approx(large_step, 50.0), "Ctrl+Shift arrow step is 50px.")
	_expect(LayoutMoverCore.vector_for_keycode(KEY_RIGHT, mid_step) == Vector2(10.0, 0.0), "Right arrow delta uses step.")
	_expect(LayoutMoverCore.moved_position(button, Vector2(5.0, -3.0)) == Vector2(25.0, 27.0), "Movement delta preserves local position basis.")

	button.custom_minimum_size = button.size
	var resized := LayoutMoverCore.resized_control_size(button, Vector2(10.0, -20.0))
	_expect(resized == Vector2(90.0, 30.0), "Control resize adjusts bottom-right size.")
	_expect(LayoutMoverCore.custom_minimum_size_should_follow(button), "Mirrored custom_minimum_size follows resize.")

	var image := Image.create(16, 8, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	var texture := ImageTexture.create_from_image(image)
	var sprite := Sprite2D.new()
	sprite.name = "SpritePick"
	sprite.texture = texture
	sprite.centered = false
	sprite.position = Vector2(400.0, 200.0)
	scene.add_child(sprite)
	sprite.owner = scene
	var new_scale: Vector2 = LayoutMoverCore.resized_sprite_scale(sprite, Vector2(16.0, 8.0))
	_expect(new_scale.is_equal_approx(Vector2(2.0, 2.0)), "Sprite2D resize maps display size to scale.")

	var warnings := LayoutMoverCore.layout_warnings_for_node(button, scene)
	_expect(warnings.is_empty(), "Absolute scene-owned button has no generic warnings.")

	var container := VBoxContainer.new()
	container.name = "ContainerRoot"
	container.position = Vector2(20.0, 500.0)
	container.size = Vector2(120.0, 120.0)
	scene.add_child(container)
	container.owner = scene
	var managed_button := Button.new()
	managed_button.name = "ManagedButton"
	managed_button.size = Vector2(80.0, 44.0)
	container.add_child(managed_button)
	managed_button.owner = scene
	_expect(not LayoutMoverCore.layout_warnings_for_node(managed_button, scene).is_empty(), "Container-managed controls report layout warnings.")

	var hits := LayoutMoverCore.scan_script_text(
		"res://scripts/main_menu_ida_reconstruction.gd",
		"func _ready():\n\tMissionShortcut.position = Vector2(10, 20)\n\tOtherNode.size = Vector2.ZERO\n",
		LayoutMoverCore.script_scan_needles_for_node(button, scene),
		4
	)
	_expect(hits.size() == 1, "Runtime script scan finds layout assignments for the picked node.")

	scene.queue_free()
	await process_frame

	if _failures.is_empty():
		print("LAYOUT_MOVER_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error("FAIL: %s" % failure)
	print("LAYOUT_MOVER_SMOKE_FAIL")
	quit(1)


func _candidate_list_has_node(candidates: Array, node: Node) -> bool:
	for candidate in candidates:
		if candidate.get("node", null) == node:
			return true
	return false


func _blocked_list_has_node(blocked: Array, node: Node) -> bool:
	for hit in blocked:
		if hit.get("node", null) == node:
			return true
	return false


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
