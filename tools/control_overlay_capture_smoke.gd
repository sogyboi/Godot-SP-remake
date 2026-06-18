extends SceneTree

const RecorderCore := preload("res://scripts/input_hitbox_blackbox_recorder_core.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene := Control.new()
	scene.name = "ControlOverlaySmokeScene"
	scene.size = Vector2(320.0, 240.0)
	root.add_child(scene)
	current_scene = scene

	var tiny := Button.new()
	tiny.name = "TinyActionButton"
	tiny.text = "Tap"
	tiny.position = Vector2(10.0, 10.0)
	tiny.size = Vector2(32.0, 32.0)
	tiny.set_meta("action", "ui:tiny")
	scene.add_child(tiny)
	tiny.owner = scene

	var good := Button.new()
	good.name = "GoodActionButton"
	good.text = "Good"
	good.position = Vector2(58.0, 10.0)
	good.size = Vector2(90.0, 50.0)
	good.set_meta("action", "ui:good")
	scene.add_child(good)
	good.owner = scene

	var scroll := ScrollContainer.new()
	scroll.name = "BadScroll"
	scroll.position = Vector2(10.0, 80.0)
	scroll.size = Vector2(120.0, 80.0)
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.follow_focus = false
	scroll.scroll_deadzone = 0
	scene.add_child(scroll)
	scroll.owner = scene

	var label_clip := Control.new()
	label_clip.name = "LabelClipHost"
	label_clip.position = Vector2(10.0, 180.0)
	label_clip.size = Vector2(40.0, 20.0)
	label_clip.clip_contents = true
	scene.add_child(label_clip)
	label_clip.owner = scene
	var label := Label.new()
	label.name = "ClippedLabel"
	label.text = "A very long label that clips"
	label.position = Vector2.ZERO
	label.size = Vector2(180.0, 20.0)
	label_clip.add_child(label)
	label.owner = scene

	await process_frame
	var report := RecorderCore.build_control_overlay_report(scene, root, {
		"screen_id": "synthetic",
		"target_id": "overlay_smoke",
	})
	_expect(int(report.get("control_count", 0)) >= 4, "Overlay report captures visible controls.")
	_expect(int(report.get("touch_failure_count", 0)) >= 1, "Overlay report detects touch target failures.")
	_expect(int(report.get("scroll_region_count", 0)) >= 1, "Overlay report detects scroll regions.")
	_expect(int(report.get("label_clip_count", 0)) >= 1, "Overlay report detects likely label clipping.")
	_expect(_entry_named_has_issue(report.get("controls", []), "TinyActionButton", "touch_too_small"), "Tiny action button is marked too small.")
	_expect(_entry_named_has_issue(report.get("controls", []), "BadScroll", "scroll_mouse_filter_not_stop"), "Bad scroll is marked with mouse filter issue.")
	_expect(_entry_named_has_issue(report.get("controls", []), "ClippedLabel", "label_may_clip"), "Clipped label is marked.")

	var image := Image.create(320, 240, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	var overlay := RecorderCore.draw_control_overlay(image, report)
	_expect(overlay != null, "Overlay image is created.")
	if overlay != null:
		_expect(overlay.get_pixel(10, 10) != Color.WHITE, "Overlay draws at least one control rectangle.")

	scene.queue_free()
	await process_frame

	if _failures.is_empty():
		print("CONTROL_OVERLAY_CAPTURE_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error("FAIL: %s" % failure)
	print("CONTROL_OVERLAY_CAPTURE_SMOKE_FAIL")
	quit(1)


func _entry_named_has_issue(entries: Array, node_name: String, issue: String) -> bool:
	for entry in entries:
		if not (entry is Dictionary):
			continue
		var dictionary := entry as Dictionary
		if str(dictionary.get("name", "")) != node_name:
			continue
		var issues: Array = dictionary.get("issues", [])
		return issues.has(issue)
	return false


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
