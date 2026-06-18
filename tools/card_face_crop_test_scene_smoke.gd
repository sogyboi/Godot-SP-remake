extends SceneTree

const CardFaceCropTestScene := preload("res://scenes/CardFaceCropTestScene.tscn")
const OUTPUT_PATH := "res://artifacts/screenshots/card_face_crop_test_scene.png"
const VIEW_SIZE := Vector2i(640, 1136)

var _failures: Array[String] = []
var _viewport: SubViewport = null
var _scene: Node = null


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(VIEW_SIZE)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_size = VIEW_SIZE
	root.size = VIEW_SIZE

	_viewport = SubViewport.new()
	_viewport.size = VIEW_SIZE
	_viewport.transparent_bg = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_viewport)

	_scene = CardFaceCropTestScene.instantiate()
	if _scene is Control:
		(_scene as Control).custom_minimum_size = Vector2(VIEW_SIZE)
	_viewport.add_child(_scene)

	for _index in range(20):
		await process_frame

	_expect(_scene != null, "test scene instantiated")
	_expect(_scene.has_method("debug_card_count") and int(_scene.call("debug_card_count")) >= 12, "sample grid exposes at least 12 cards")
	_expect(_scene.has_method("debug_crop_texture_count") and int(_scene.call("debug_crop_texture_count")) >= 15, "scene renders many crop textures")
	_expect(_scene.has_method("debug_selected_card_id") and int(_scene.call("debug_selected_card_id")) == 1, "scene starts on card 001")
	if _scene.has_method("debug_select_card"):
		_scene.call("debug_select_card", 401)
		await process_frame
		_expect(int(_scene.call("debug_selected_card_id")) == 401, "debug selection changes selected card")

	if DisplayServer.get_name() == "headless":
		print("CARD_FACE_CROP_TEST_SCENE_CAPTURE_SKIPPED=headless")
	else:
		var image := _viewport.get_texture().get_image()
		_expect(image != null and not image.is_empty(), "viewport capture image exists")
		if image != null and not image.is_empty():
			_expect(_image_has_visible_variance(image), "viewport capture is not blank")
			var output_abs := ProjectSettings.globalize_path(OUTPUT_PATH)
			DirAccess.make_dir_recursive_absolute(output_abs.get_base_dir())
			var err := image.save_png(OUTPUT_PATH)
			_expect(err == OK, "scene capture saved to %s" % output_abs)
			if err == OK:
				print("CARD_FACE_CROP_TEST_SCENE_CAPTURE=%s" % output_abs)

	if _failures.is_empty():
		print("CARD_FACE_CROP_TEST_SCENE_SMOKE_OK")
		quit(0)
		return
	for failure: String in _failures:
		push_error("FAIL: %s" % failure)
	print("CARD_FACE_CROP_TEST_SCENE_SMOKE_FAIL")
	quit(1)


func _image_has_visible_variance(image: Image) -> bool:
	var min_luma := 2.0
	var max_luma := -1.0
	var bright_samples := 0
	for y in range(0, image.get_height(), 24):
		for x in range(0, image.get_width(), 24):
			var color := image.get_pixel(x, y)
			var luma := color.r * 0.299 + color.g * 0.587 + color.b * 0.114
			min_luma = minf(min_luma, luma)
			max_luma = maxf(max_luma, luma)
			if luma > 0.3:
				bright_samples += 1
	return max_luma - min_luma > 0.08 and bright_samples > 4


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)
