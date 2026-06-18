extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

const VIEWPORT_SIZE := Vector2i(640, 1136)
const OUTPUT_DIR := "res://artifacts/more_menu_animation_capture"
const THUMB_SIZE := Vector2i(240, 426)

var _frames: Array[Dictionary] = []


func _initialize() -> void:
	call_deferred("_run")


func _get_or_create_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.set_meta("codex_disable_persistence", true)
		return existing
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta("codex_disable_persistence", true)
	root.add_child(game_state)
	return game_state


func _run() -> void:
	DisplayServer.window_set_size(VIEWPORT_SIZE)
	root.size = VIEWPORT_SIZE
	_get_or_create_game_state()
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(4)

	menu.call("_show_screen", "more", true)
	await _capture_after("open_start", 1)
	await _capture_after("open_mid", 8)
	await _capture_after("open_settled", 32)
	menu.call("_show_screen", "main", true)
	await _capture_after("exit_start", 1)
	await _capture_after("exit_mid", 8)
	await _capture_after("exit_settled", 32)

	var contact_sheet := _write_contact_sheet()
	print("MORE_MENU_ANIMATION_CAPTURE_OK %s" % contact_sheet)
	quit(0)


func _capture_after(label: String, frame_count: int) -> void:
	await _settle_frames(frame_count)
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	_frames.append({"label": label, "image": image})
	var output_dir := ProjectSettings.globalize_path(OUTPUT_DIR)
	DirAccess.make_dir_recursive_absolute(output_dir)
	var output_path := "%s/%s.png" % [output_dir, label]
	image.save_png(output_path)


func _write_contact_sheet() -> String:
	var output_dir := ProjectSettings.globalize_path(OUTPUT_DIR)
	DirAccess.make_dir_recursive_absolute(output_dir)
	var columns := 3
	var rows := ceili(float(_frames.size()) / float(columns))
	var contact := Image.create(THUMB_SIZE.x * columns, THUMB_SIZE.y * rows, false, Image.FORMAT_RGBA8)
	contact.fill(Color(0.02, 0.02, 0.025, 1.0))
	for index: int in range(_frames.size()):
		var frame := _frames[index] as Dictionary
		var thumb := (frame.get("image") as Image).duplicate()
		if thumb.get_format() != Image.FORMAT_RGBA8:
			thumb.convert(Image.FORMAT_RGBA8)
		thumb.resize(THUMB_SIZE.x, THUMB_SIZE.y, Image.INTERPOLATE_LANCZOS)
		var origin := Vector2i((index % columns) * THUMB_SIZE.x, int(index / columns) * THUMB_SIZE.y)
		contact.blit_rect(thumb, Rect2i(Vector2i.ZERO, THUMB_SIZE), origin)
	var output_path := "%s/contact_sheet.png" % output_dir
	contact.save_png(output_path)
	return output_path


func _settle_frames(count: int) -> void:
	for _index: int in range(maxi(count, 1)):
		await process_frame
