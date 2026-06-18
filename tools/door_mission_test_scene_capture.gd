extends SceneTree

const DoorMissionTestScene := preload("res://scenes/DoorMissionTestScene.tscn")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var out_dir := "res://artifacts/door_mission_captures"
	var out_abs := ProjectSettings.globalize_path(out_dir)
	DirAccess.make_dir_recursive_absolute(out_abs)
	var out_path := "%s/door_mission_test_scene.png" % out_dir
	var err := await _capture(Vector2i(746, 1193), out_path)
	if err != OK:
		push_error("Failed to save Door Mission capture: %s" % error_string(err))
		print("DOOR_MISSION_TEST_SCENE_CAPTURE_FAIL")
		quit(1)
		return
	var ingame_out_path := "%s/door_mission_test_scene_ingame_portrait.png" % out_dir
	err = await _capture(Vector2i(614, 1075), ingame_out_path)
	if err != OK:
		push_error("Failed to save Door Mission ingame capture: %s" % error_string(err))
		print("DOOR_MISSION_TEST_SCENE_CAPTURE_FAIL")
		quit(1)
		return
	var actual_out_path := "%s/door_mission_test_scene_actual_root.png" % out_dir
	err = await _capture_root(Vector2i(646, 1140), actual_out_path)
	if err != OK:
		push_error("Failed to save Door Mission actual root capture: %s" % error_string(err))
		print("DOOR_MISSION_TEST_SCENE_CAPTURE_FAIL")
		quit(1)
		return
	var selected_out_path := "%s/door_mission_test_scene_selected_chain.png" % out_dir
	err = await _capture_selected_chain(Vector2i(646, 1140), selected_out_path)
	if err != OK:
		push_error("Failed to save Door Mission selected-chain capture: %s" % error_string(err))
		print("DOOR_MISSION_TEST_SCENE_CAPTURE_FAIL")
		quit(1)
		return
	print("DOOR_MISSION_TEST_SCENE_CAPTURE_OK %s" % ProjectSettings.globalize_path(out_path))
	quit(0)


func _capture(size: Vector2i, out_path: String) -> Error:
	var viewport := SubViewport.new()
	viewport.size = size
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)

	var scene := DoorMissionTestScene.instantiate()
	scene.set("intro_spawn_enabled", false)
	viewport.add_child(scene)
	await _wait_intro_settle()

	var image := viewport.get_texture().get_image()
	var err := image.save_png(out_path)
	root.remove_child(viewport)
	viewport.queue_free()
	return err


func _capture_root(size: Vector2i, out_path: String) -> Error:
	root.size = size
	var scene := DoorMissionTestScene.instantiate()
	scene.set("intro_spawn_enabled", false)
	root.add_child(scene)
	await _wait_intro_settle()

	var image := root.get_texture().get_image()
	var err := image.save_png(out_path)
	root.remove_child(scene)
	scene.queue_free()
	return err


func _capture_selected_chain(size: Vector2i, out_path: String) -> Error:
	root.size = size
	var scene := DoorMissionTestScene.instantiate()
	scene.set("intro_spawn_enabled", false)
	root.add_child(scene)
	await _wait_intro_settle()
	scene.debug_hold_drag_slots_for_capture([28, 29, 30])
	for _i in range(8):
		await process_frame

	var image := root.get_texture().get_image()
	var err := image.save_png(out_path)
	root.remove_child(scene)
	scene.queue_free()
	return err


func _wait_intro_settle() -> void:
	for _i in range(95):
		await process_frame
