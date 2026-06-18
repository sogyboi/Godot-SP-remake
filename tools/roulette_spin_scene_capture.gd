extends SceneTree

const RouletteScene := preload("res://scenes/RouletteSpinScene.tscn")
const VIEWPORT_SIZE := Vector2i(640, 1136)
const OUT_DIR := "res://artifacts/screenshots"
const IDLE_CAPTURE := "roulette_spin_scene_idle.png"
const RESULT_CAPTURE := "roulette_spin_scene_result.png"

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(VIEWPORT_SIZE)
	root.size = VIEWPORT_SIZE
	var scene := RouletteScene.instantiate() as Control
	root.add_child(scene)
	await _settle_frames(18)
	_capture(IDLE_CAPTURE)
	scene.call("start_spin")
	await _settle_seconds(2.9)
	_capture(RESULT_CAPTURE)
	if is_instance_valid(scene):
		scene.queue_free()
	await _settle_frames(2)
	if _failures.is_empty():
		print("ROULETTE_SPIN_SCENE_CAPTURE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("ROULETTE_SPIN_SCENE_CAPTURE_FAIL")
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
		_fail("Could not save roulette capture %s: %s" % [file_name, error_string(save_error)])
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
