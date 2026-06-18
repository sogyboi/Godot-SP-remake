extends SceneTree

const RecorderCore := preload("res://scripts/input_hitbox_blackbox_recorder_core.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene := Control.new()
	scene.name = "HitboxRecorderSmokeScene"
	scene.size = Vector2(640.0, 1136.0)
	root.add_child(scene)
	current_scene = scene

	var panel := Control.new()
	panel.name = "PanelRoot"
	panel.position = Vector2(80.0, 80.0)
	panel.size = Vector2(260.0, 180.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene.add_child(panel)
	panel.owner = scene

	var button := Button.new()
	button.name = "SmokeButton"
	button.text = "Smoke Button"
	button.position = Vector2(30.0, 30.0)
	button.size = Vector2(150.0, 70.0)
	button.set_meta("action", "ui:smoke_button")
	panel.add_child(button)
	button.owner = scene

	var label := Label.new()
	label.name = "PackedInternalLabel"
	label.text = "ignored child"
	label.position = Vector2(12.0, 12.0)
	label.size = Vector2(110.0, 24.0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(label)

	var blocker := ColorRect.new()
	blocker.name = "BlockingOverlay"
	blocker.position = Vector2(128.0, 124.0)
	blocker.size = Vector2(72.0, 52.0)
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	blocker.z_index = 60
	blocker.set_meta("action", "ui:blocking_overlay")
	scene.add_child(blocker)
	blocker.owner = scene

	await process_frame

	var point := Vector2(145.0, 145.0)
	var report := RecorderCore.build_report(scene, root, point, {
		"target_id": "synthetic_smoke",
		"screen_id": "synthetic",
		"event_mode": "none",
	})

	_expect(str(report.get("target_id", "")) == "synthetic_smoke", "Report preserves target id.")
	_expect(int(report.get("candidate_count", 0)) >= 1, "Report finds pick candidates.")
	_expect(_summary_list_has_name(report.get("controls_at_point", []), "SmokeButton"), "Controls at point include the button.")
	_expect(_summary_list_has_name(report.get("controls_at_point", []), "BlockingOverlay"), "Controls at point include the blocking overlay.")
	_expect(_summary_list_has_action(report.get("controls_at_point", []), "ui:smoke_button"), "Control summaries preserve action metadata.")
	_expect(not (report.get("likely_receiver", {}) as Dictionary).is_empty(), "Report identifies a likely GUI input receiver.")

	var base := Image.create(220, 180, false, Image.FORMAT_RGBA8)
	base.fill(Color.WHITE)
	var overlay := RecorderCore.draw_overlay(base, report)
	_expect(overlay != null, "Overlay image is created.")
	if overlay != null:
		_expect(overlay.get_width() == 220 and overlay.get_height() == 180, "Overlay preserves image dimensions.")
		_expect(overlay.get_pixel(145, 145) != Color.WHITE, "Overlay marks the probe point.")

	scene.queue_free()
	await process_frame

	if _failures.is_empty():
		print("HITBOX_BLACKBOX_RECORDER_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error("FAIL: %s" % failure)
	print("HITBOX_BLACKBOX_RECORDER_SMOKE_FAIL")
	quit(1)


func _summary_list_has_name(entries: Array, node_name: String) -> bool:
	for entry in entries:
		if entry is Dictionary and str((entry as Dictionary).get("name", "")) == node_name:
			return true
	return false


func _summary_list_has_action(entries: Array, action: String) -> bool:
	for entry in entries:
		if entry is Dictionary and str((entry as Dictionary).get("action", "")) == action:
			return true
	return false


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
