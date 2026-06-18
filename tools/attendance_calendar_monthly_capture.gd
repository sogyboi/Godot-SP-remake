extends SceneTree

const TestScene := preload("res://scenes/OGAttendanceCalendarExactTestScene.tscn")
const VIEWPORT_SIZE := Vector2i(600, 1000)
const OUT_DIR := "res://artifacts/screenshots/attendance_months"
const MONTH_NAMES := {
	1: "january",
	2: "february",
	3: "march",
	4: "april",
	5: "may",
	6: "june",
	7: "july",
	8: "august",
	9: "september",
	10: "october",
	11: "november",
	12: "december",
}

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(VIEWPORT_SIZE)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_size = VIEWPORT_SIZE
	root.size = VIEWPORT_SIZE
	var state := root.get_node_or_null("/root/GameState")
	if state == null:
		_fail("GameState autoload was not available.")
		_finish()
		return
	state.set_meta("codex_disable_persistence", true)

	var scene := TestScene.instantiate() as Control
	root.add_child(scene)
	await _settle_frames(16)
	for month in range(1, 13):
		_prepare_month_state(state, month)
		var snapshot: Dictionary = state.call("get_attendance_calendar_snapshot")
		if snapshot.is_empty():
			_fail("Month %d snapshot was empty." % month)
			continue
		scene.call("refresh", snapshot)
		await _settle_frames(8)
		_capture("attendance_calendar_%02d_%s.png" % [month, str(MONTH_NAMES[month])])
	if is_instance_valid(scene):
		scene.queue_free()
	await _settle_frames(2)
	_finish()


func _prepare_month_state(state: Node, month: int) -> void:
	state.set_meta("attendance_month_override", month)
	state.set_meta("attendance_year_override", 2026)
	state.player_profile = state.call("_sanitize_player_profile", {})
	state.owned_cards = []
	state.player_profile["profile_setup_complete"] = true
	state.player_profile["username"] = "Tester"
	state.player_profile["attendance_state"] = {}
	state.player_profile["shop_free_claimed"] = false
	state.player_profile["shop_free_claim_reset_stamp"] = ""


func _capture(file_name: String) -> void:
	var output_dir := ProjectSettings.globalize_path(OUT_DIR)
	var make_dir_error := DirAccess.make_dir_recursive_absolute(output_dir)
	if make_dir_error != OK:
		_fail("Could not create screenshot directory: %s" % error_string(make_dir_error))
		return
	var viewport_texture := root.get_texture()
	if viewport_texture == null:
		_fail("Viewport texture unavailable for %s; run without --headless." % file_name)
		return
	var viewport_image := viewport_texture.get_image()
	if viewport_image == null:
		_fail("Viewport image unavailable for %s; run without --headless." % file_name)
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


func _finish() -> void:
	if _failures.is_empty():
		print("ATTENDANCE_CALENDAR_MONTHLY_CAPTURE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("ATTENDANCE_CALENDAR_MONTHLY_CAPTURE_FAIL")
	quit(1)
