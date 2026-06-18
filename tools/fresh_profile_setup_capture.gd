extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")
const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const VIEWPORT_SIZE := Vector2i(640, 1136)
const OUT_DIR := "res://artifacts/screenshots/profile_setup"
const TEST_DISABLE_SAVE_META := "codex_disable_persistence"

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(VIEWPORT_SIZE)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_size = VIEWPORT_SIZE
	root.size = VIEWPORT_SIZE

	await _dispose_existing_game_state()
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta(TEST_DISABLE_SAVE_META, true)
	root.add_child(state)
	await _settle_frames(3)
	state.set("_online_social_auth", {})
	if state.has_method("_default_online_social_cache"):
		state.set("_online_social_cache", state.call("_default_online_social_cache"))
	state.call("reset_session_from_seed")
	for catalog_id in [5, 6, 7, 8, 64, 76, 128, 329, 401]:
		if state.has_method("add_owned_card_from_catalog_id"):
			state.call("add_owned_card_from_catalog_id", catalog_id)
	await _settle_frames(3)

	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(10)
	if menu.has_method("_maybe_show_profile_setup_overlay"):
		menu.call("_maybe_show_profile_setup_overlay")
	await _settle_frames(8)
	_capture("fresh_profile_setup_overlay.png")

	var overlay := menu.get_node_or_null("Canvas/OverlayLayer/ProfileSetupOverlay") as Control
	if overlay != null and overlay.has_method("debug_scroll_picker_to_bottom"):
		overlay.call("debug_scroll_picker_to_bottom")
	await _settle_frames(8)
	_capture("fresh_profile_setup_picker_scrolled.png")

	if overlay != null:
		overlay.call("debug_set_name", "CodexHero")
		overlay.call("debug_select_option_by_index", 1)
		overlay.call("debug_press_begin")
	await _settle_frames(90)
	_capture("fresh_profile_setup_confirm_settled.png")

	menu.queue_free()
	state.queue_free()
	await _settle_frames(4)
	if _failures.is_empty():
		print("FRESH_PROFILE_SETUP_CAPTURE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FRESH_PROFILE_SETUP_CAPTURE_FAIL")
	quit(1)


func _capture(file_name: String) -> void:
	var output_dir := ProjectSettings.globalize_path(OUT_DIR)
	var err := DirAccess.make_dir_recursive_absolute(output_dir)
	if err != OK:
		_failures.append("Could not create capture directory: %s" % error_string(err))
		return
	var image := root.get_texture().get_image()
	if image == null or image.is_empty():
		_failures.append("Viewport image capture failed.")
		return
	var full_path := output_dir.path_join(file_name)
	err = image.save_png(full_path)
	if err != OK:
		_failures.append("Could not write capture %s: %s" % [file_name, error_string(err)])
	else:
		print("CAPTURE=%s" % full_path)


func _dispose_existing_game_state() -> void:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.queue_free()
		await _settle_frames(2)


func _settle_frames(count: int) -> void:
	for _index in range(count):
		await process_frame
