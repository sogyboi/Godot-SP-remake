extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const OUTPUT_PATH := "res://artifacts/og_event_list_overlay_current.png"

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(640, 1136))
	root.size = Vector2i(640, 1136)
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(8)
	menu.call("_open_og_event_list_overlay")
	await create_timer(0.35).timeout
	await _settle_frames(4)
	_capture_viewport()
	if is_instance_valid(menu):
		menu.queue_free()
	await _settle_frames(2)

	if _failures.is_empty():
		print("OG_EVENT_LIST_OVERLAY_CAPTURE_OK %s" % ProjectSettings.globalize_path(OUTPUT_PATH))
		quit(0)
		return
	for failure: String in _failures:
		push_error("FAIL: %s" % failure)
	print("OG_EVENT_LIST_OVERLAY_CAPTURE_FAIL")
	quit(1)


func _capture_viewport() -> void:
	var absolute_path := ProjectSettings.globalize_path(OUTPUT_PATH)
	var directory := absolute_path.get_base_dir()
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		_fail("Unable to create capture directory: %s" % directory)
		return
	var viewport := root.get_viewport()
	if viewport == null:
		_fail("Viewport unavailable for capture.")
		return
	var image := viewport.get_texture().get_image()
	if image == null:
		_fail("Viewport image capture failed.")
		return
	if image.save_png(absolute_path) != OK:
		_fail("Unable to save capture: %s" % absolute_path)


func _settle_frames(count: int) -> void:
	for _i: int in range(count):
		await process_frame


func _fail(message: String) -> void:
	_failures.append(message)
