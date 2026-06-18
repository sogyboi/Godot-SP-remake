extends SceneTree

const AttendanceScene := preload("res://scenes/OGAttendanceReconstructionScene.tscn")
const VIEWPORT_SIZE := Vector2i(640, 960)
const OUT_DIR := "res://artifacts/screenshots"
const IDLE_CAPTURE := "og_attendance_reconstruction_idle.png"
const CALENDAR_CAPTURE := "og_attendance_reconstruction_calendar.png"
const RESULT_CAPTURE := "og_attendance_reconstruction_result.png"

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(VIEWPORT_SIZE)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_size = VIEWPORT_SIZE
	root.size = VIEWPORT_SIZE
	var scene := AttendanceScene.instantiate() as Control
	root.add_child(scene)
	await _settle_frames(24)
	_capture(IDLE_CAPTURE)
	if scene == null or not scene.has_method("debug_card_count"):
		_fail("Attendance reconstruction did not expose debug_card_count")
	elif int(scene.call("debug_card_count")) != 5:
		_fail("Expected 5 attendance cards, found %d" % int(scene.call("debug_card_count")))
	_assert_card_alignment(scene)
	_assert_calendar_part_present(scene)
	_assert_calendar_checkmarks(scene)
	if scene != null and scene.has_method("debug_ida_summary"):
		var summary: Dictionary = scene.call("debug_ida_summary")
		if str(summary.get("attendance_endpoint", "")) != "/tmxhswmm11/tmxhsnewevent/event_new_attendance":
			_fail("IDA endpoint summary mismatch")
	if scene != null and scene.has_method("debug_scroll_to_calendar"):
		scene.call("debug_scroll_to_calendar")
	await _settle_frames(8)
	_capture(CALENDAR_CAPTURE)
	if scene != null and scene.has_method("debug_scroll_to_top"):
		scene.call("debug_scroll_to_top")
	await _settle_frames(8)
	if scene != null and scene.has_method("debug_select_card"):
		scene.call("debug_select_card", 2)
	await _settle_seconds(4.1)
	_capture(RESULT_CAPTURE)
	if scene != null and scene.has_method("debug_selected_index") and int(scene.call("debug_selected_index")) != 2:
		_fail("Expected selected card index 2")
	if scene != null and scene.has_method("debug_popup_visible") and not bool(scene.call("debug_popup_visible")):
		_fail("Reward popup did not appear after card reveal")
	_assert_popup_alignment(scene)
	if is_instance_valid(scene):
		scene.queue_free()
	await _settle_frames(2)
	if _failures.is_empty():
		print("OG_ATTENDANCE_RECONSTRUCTION_CAPTURE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("OG_ATTENDANCE_RECONSTRUCTION_CAPTURE_FAIL")
	quit(1)


func _capture(file_name: String) -> void:
	var output_dir := ProjectSettings.globalize_path(OUT_DIR)
	var make_dir_error := DirAccess.make_dir_recursive_absolute(output_dir)
	if make_dir_error != OK:
		_fail("Could not create screenshot directory: %s" % error_string(make_dir_error))
		return
	var viewport_texture := root.get_texture()
	if viewport_texture == null:
		_fail("Viewport texture was unavailable; run this capture without --headless.")
		return
	var viewport_image := viewport_texture.get_image()
	if viewport_image == null:
		_fail("Viewport image was unavailable; run this capture without --headless.")
		return
	var full_path := output_dir.path_join(file_name)
	var save_error := viewport_image.save_png(full_path)
	if save_error != OK:
		_fail("Could not save attendance capture %s: %s" % [file_name, error_string(save_error)])
	else:
		print("CAPTURE=%s" % full_path)


func _assert_card_alignment(scene: Node) -> void:
	var content := scene.find_child("ScaledCocosAttendanceRoot", true, false) as Control
	if content == null:
		_fail("ScaledCocosAttendanceRoot was missing")
		return
	var expected_centers := [80.0, 200.0, 320.0, 440.0, 560.0]
	for index in range(expected_centers.size()):
		var card := content.get_node_or_null("AttendanceCard%d" % [index + 1]) as Control
		if card == null:
			_fail("AttendanceCard%d was missing" % [index + 1])
			continue
		var center := card.position + card.size * 0.5
		if absf(center.x - float(expected_centers[index])) > 0.5:
			_fail("AttendanceCard%d x-center drifted to %.2f" % [index + 1, center.x])
		if absf(center.y - 314.0) > 0.5:
			_fail("AttendanceCard%d y-center drifted to %.2f" % [index + 1, center.y])


func _assert_calendar_part_present(scene: Node) -> void:
	if scene == null or not scene.has_method("debug_calendar_part_present"):
		_fail("Attendance reconstruction did not expose debug_calendar_part_present")
		return
	if not bool(scene.call("debug_calendar_part_present")):
		_fail("gph100 calendar board is not part of the scene")


func _assert_calendar_checkmarks(scene: Node) -> void:
	if scene == null:
		return
	if not scene.has_method("debug_calendar_checkmark_count") or not scene.has_method("debug_calendar_expected_checkmark_count"):
		_fail("Attendance reconstruction did not expose calendar checkmark debug methods")
		return
	var expected := int(scene.call("debug_calendar_expected_checkmark_count"))
	var actual := int(scene.call("debug_calendar_checkmark_count"))
	if actual != expected:
		_fail("Expected %d calendar checkmarks, found %d" % [expected, actual])
	if expected <= 0:
		return
	if not scene.has_method("debug_calendar_checkmark_rects"):
		_fail("Attendance reconstruction did not expose calendar checkmark rects")
		return
	var rects: Array = scene.call("debug_calendar_checkmark_rects")
	if rects.size() != actual:
		_fail("Expected %d calendar checkmark rects, found %d" % [actual, rects.size()])
	for entry in rects:
		if typeof(entry) != TYPE_DICTIONARY:
			_fail("Calendar checkmark rect entry was not a Dictionary")
			continue
		var data := entry as Dictionary
		var day := int(data.get("day", 0))
		var position: Vector2 = data.get("position", Vector2.ZERO)
		var size: Vector2 = data.get("size", Vector2.ZERO)
		var cell: Rect2 = data.get("cell", Rect2())
		var marker_rect := Rect2(position, size)
		if day < 1 or day > expected:
			_fail("Calendar checkmark day %d is outside expected checked range 1..%d" % [day, expected])
		if not _rect_inside(marker_rect, cell):
			_fail("Calendar checkmark day %d is outside its cell marker=%s cell=%s" % [day, marker_rect, cell])
	if scene.has_method("debug_calendar_today_highlight_present") and not bool(scene.call("debug_calendar_today_highlight_present")):
		_fail("Calendar today highlight is missing")


func _assert_popup_alignment(scene: Node) -> void:
	var popup := scene.get_node_or_null("PopupOverlay/AttendanceRewardPopup") as Control
	if popup == null:
		_fail("AttendanceRewardPopup was missing")
		return
	var icon := popup.get_node_or_null("SelectedRewardIcon")
	var line := popup.get_node_or_null("PopupLine2") as Control
	var ok := popup.get_node_or_null("PopupOK") as Control
	if icon == null or line == null or ok == null:
		_fail("Popup icon, reward label, or OK button was missing")
		return
	var icon_rect := _node_visual_rect(icon)
	var line_rect := Rect2(line.position, line.size)
	var ok_rect := Rect2(ok.position, ok.size)
	if icon_rect.intersects(line_rect):
		_fail("Popup reward icon overlaps reward label icon=%s line=%s" % [icon_rect, line_rect])
	if line_rect.intersects(ok_rect):
		_fail("Popup reward label overlaps OK button")


func _node_visual_rect(node: Node) -> Rect2:
	if node is Control:
		var control := node as Control
		return Rect2(control.position, control.size)
	if node is Sprite2D:
		var sprite := node as Sprite2D
		var texture := sprite.texture
		var visual_size := Vector2.ZERO
		if texture != null:
			visual_size = texture.get_size() * sprite.scale.abs()
		return Rect2(sprite.position - visual_size * 0.5, visual_size)
	return Rect2()


func _rect_inside(inner: Rect2, outer: Rect2) -> bool:
	return (
		inner.position.x >= outer.position.x
		and inner.position.y >= outer.position.y
		and inner.end.x <= outer.end.x
		and inner.end.y <= outer.end.y
	)


func _settle_frames(count: int) -> void:
	for _i in range(count):
		await process_frame


func _settle_seconds(seconds: float) -> void:
	await create_timer(seconds).timeout


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)
