extends SceneTree

const TestScene := preload("res://scenes/OGAttendanceCalendarExactTestScene.tscn")
const VIEWPORT_SIZE := Vector2i(600, 1000)
const OUT_DIR := "res://artifacts/screenshots"
const CAPTURE_NAME := "og_attendance_calendar_exact.png"

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(VIEWPORT_SIZE)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_size = VIEWPORT_SIZE
	root.size = VIEWPORT_SIZE
	var scene := TestScene.instantiate() as Control
	root.add_child(scene)
	await _settle_frames(24)
	_assert_scene(scene)
	_capture(CAPTURE_NAME)
	if is_instance_valid(scene):
		scene.queue_free()
	await _settle_frames(2)
	if _failures.is_empty():
		print("OG_ATTENDANCE_CALENDAR_EXACT_CAPTURE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("OG_ATTENDANCE_CALENDAR_EXACT_CAPTURE_FAIL")
	quit(1)


func _assert_scene(scene: Node) -> void:
	if scene == null:
		_fail("Scene did not instantiate")
		return
	if not scene.has_method("debug_required_art_present") or not bool(scene.call("debug_required_art_present")):
		_fail("One or more exact attendance art resources did not load")
	if not scene.has_method("debug_reference_size") or scene.call("debug_reference_size") != Vector2(600.0, 1000.0):
		_fail("Reference size changed from the screenshot canvas")
	if not scene.has_method("debug_ida_layout_summary"):
		_fail("IDA layout summary debug hook is missing")
	if not scene.has_method("debug_current_claim_day") or int(scene.call("debug_current_claim_day")) != 3:
		_fail("Fixture attendance current day should remain Day 3.")
	if not scene.has_method("debug_claim_label") or str(scene.call("debug_claim_label")) != "CLAIM DAY":
		_fail("Fixture attendance claim button should start as CLAIM DAY.")
	if not scene.has_method("debug_close_label") or str(scene.call("debug_close_label")) != "CLOSE":
		_fail("Fixture attendance close button should start as CLOSE.")
	if not scene.has_method("debug_claim_button_enabled") or not bool(scene.call("debug_claim_button_enabled")):
		_fail("Fixture attendance claim button should start enabled.")
	if not scene.has_method("debug_uses_standard_card_decor") or not bool(scene.call("debug_uses_standard_card_decor")):
		_fail("Attendance reward cards are not using the shared standard card decor")
	if scene.has_method("debug_bottom_button_hover_summary"):
		var hover_summary: Dictionary = scene.call("debug_bottom_button_hover_summary")
		for key in ["claim", "close"]:
			var entry: Dictionary = hover_summary.get(key, {})
			if not bool(entry.get("mouse_entered_connected", false)):
				_fail("%s attendance button has no hover-enter handler" % key)
			if not bool(entry.get("mouse_exited_connected", false)):
				_fail("%s attendance button has no hover-exit handler" % key)
	else:
		_fail("Scene does not expose debug_bottom_button_hover_summary")
	if scene.has_method("debug_card_interaction_summary"):
		var summary: Dictionary = scene.call("debug_card_interaction_summary")
		for key in ["FeaturedSerazCard", "Day10SerazReward"]:
			var entry: Dictionary = summary.get(key, {})
			if not bool(entry.get("clickable", false)):
				_fail("%s is not clickable" % key)
			if not bool(entry.get("gleam", false)):
				_fail("%s does not have active card gleam" % key)
	else:
		_fail("Scene does not expose debug_card_interaction_summary")
	if scene.has_method("debug_node_rects"):
		var rects: Dictionary = scene.call("debug_node_rects")
		_expect_rect(rects, "AttendanceEventTitle", Rect2(Vector2(105.0, 123.0), Vector2(390.0, 44.0)))
		_expect_rect(rects, "FeaturedSerazCard", Rect2(Vector2(18.0, 203.0), Vector2(228.0, 303.0)))
		_expect_rect(rects, "AttendanceRewardGrid", Rect2(Vector2(0.0, 533.0), Vector2(600.0, 367.5)))
		_expect_rect(rects, "AttendanceClaimDayButton", Rect2(Vector2(137.0, 918.0), Vector2(154.0, 55.0)))
		_expect_rect(rects, "AttendanceCloseButton", Rect2(Vector2(309.0, 918.0), Vector2(154.0, 55.0)))
		_expect_rect(rects, "Day10SerazReward", Rect2(Vector2(513.0, 776.0), Vector2(54.0, 72.0)))
	else:
		_fail("Scene does not expose debug_node_rects")


func _expect_rect(rects: Dictionary, key: String, expected: Rect2) -> void:
	if not rects.has(key):
		_fail("%s rect was missing" % key)
		return
	var actual: Rect2 = rects[key]
	if actual.position.distance_to(expected.position) > 0.1 or actual.size.distance_to(expected.size) > 0.1:
		_fail("%s rect drifted to %s expected %s" % [key, actual, expected])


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


func _settle_frames(count: int) -> void:
	for _i in range(count):
		await process_frame


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)
