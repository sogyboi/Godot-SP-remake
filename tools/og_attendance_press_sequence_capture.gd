extends SceneTree

const AttendanceScene := preload("res://scenes/OGAttendanceReconstructionScene.tscn")
const VIEWPORT_SIZE := Vector2i(640, 960)
const OUT_DIR := "res://artifacts/screenshots"
const PRESS_CAPTURES := [
	{"name": "og_attendance_press_clean_00_before.png", "delay": 0.0},
	{"name": "og_attendance_press_clean_01_050ms.png", "delay": 0.05},
	{"name": "og_attendance_press_clean_02_180ms.png", "delay": 0.13},
	{"name": "og_attendance_press_clean_03_280ms.png", "delay": 0.10},
	{"name": "og_attendance_press_clean_04_420ms.png", "delay": 0.14},
	{"name": "og_attendance_press_clean_05_650ms.png", "delay": 0.23},
	{"name": "og_attendance_press_clean_06_950ms.png", "delay": 0.30},
	{"name": "og_attendance_press_clean_07_1300ms.png", "delay": 0.35},
]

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
	_capture(str(PRESS_CAPTURES[0].get("name", "before.png")))
	if scene == null or not scene.has_method("debug_select_card"):
		_fail("Attendance reconstruction did not expose debug_select_card")
	else:
		scene.call("debug_select_card", 2)
	for index in range(1, PRESS_CAPTURES.size()):
		var capture_data: Dictionary = PRESS_CAPTURES[index]
		await _settle_seconds(float(capture_data.get("delay", 0.0)))
		_capture(str(capture_data.get("name", "press_%02d.png" % index)))
	await _settle_seconds(3.0)
	if is_instance_valid(scene):
		scene.queue_free()
	await _settle_frames(2)
	if _failures.is_empty():
		print("OG_ATTENDANCE_PRESS_SEQUENCE_CAPTURE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("OG_ATTENDANCE_PRESS_SEQUENCE_CAPTURE_FAIL")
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
		_fail("Could not save attendance press capture %s: %s" % [file_name, error_string(save_error)])
	else:
		print("CAPTURE=%s" % full_path)


func _settle_frames(count: int) -> void:
	for _i in range(count):
		await process_frame


func _settle_seconds(seconds: float) -> void:
	await create_timer(seconds).timeout


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)
