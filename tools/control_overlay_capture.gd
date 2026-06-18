extends SceneTree

const RecorderCore := preload("res://scripts/input_hitbox_blackbox_recorder_core.gd")
const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const MapScene := preload("res://scenes/MapScene.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

const DEFAULT_OUT_ROOT := "res://artifacts/control_overlay"
const READY_TIMEOUT_FRAMES := 180

var _screen := "main_menu"
var _target := "main"
var _out_root := DEFAULT_OUT_ROOT
var _run_id := ""
var _created_game_state: Node = null


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if not _parse_args():
		_fail("Invalid control overlay capture arguments.")
		return

	_run_id = "%s_%s_%s" % [
		Time.get_datetime_string_from_system(false, true).replace(":", "-"),
		_sanitize_file_part(_screen),
		_sanitize_file_part(_target),
	]
	var output_dir := _path_join(_normalize_path(_out_root), _run_id)
	if not _ensure_directory(output_dir):
		_fail("Unable to create output directory: %s" % output_dir)
		return

	var scene := await _open_scene()
	if scene == null:
		_fail("Unable to open overlay target %s/%s." % [_screen, _target])
		return

	var image := RecorderCore.capture_viewport_image(root)
	var report := RecorderCore.build_control_overlay_report(scene, root, {
		"screen_id": _screen,
		"target_id": _target,
	})

	var artifacts := {
		"output_dir": ProjectSettings.globalize_path(output_dir),
	}
	if image != null:
		var screenshot_path := _path_join(output_dir, "screenshot.png")
		var screenshot_error := image.save_png(screenshot_path)
		if screenshot_error == OK:
			artifacts["screenshot"] = ProjectSettings.globalize_path(screenshot_path)
		else:
			report["notes"] = ["Viewport screenshot save failed: %s." % error_string(screenshot_error)]
		var overlay := RecorderCore.draw_control_overlay(image, report)
		if overlay != null:
			var overlay_path := _path_join(output_dir, "control_overlay.png")
			var overlay_error := overlay.save_png(overlay_path)
			if overlay_error == OK:
				artifacts["overlay"] = ProjectSettings.globalize_path(overlay_path)
			else:
				report["notes"] = ["Overlay screenshot save failed: %s." % error_string(overlay_error)]
	else:
		report["notes"] = ["Viewport image was unavailable. Run without --headless for screenshot artifacts."]

	var report_path := _path_join(output_dir, "report.json")
	artifacts["report"] = ProjectSettings.globalize_path(report_path)
	report["artifacts"] = artifacts
	if not _write_json_file(report_path, report):
		_fail("Unable to write control overlay report.")
		return

	if is_instance_valid(scene):
		current_scene = null
		var parent := scene.get_parent()
		if parent != null:
			parent.remove_child(scene)
		scene.free()
		await process_frame
	if is_instance_valid(_created_game_state):
		var state_parent := _created_game_state.get_parent()
		if state_parent != null:
			state_parent.remove_child(_created_game_state)
		_created_game_state.free()
		_created_game_state = null
		await process_frame

	print("CONTROL_OVERLAY_CAPTURE_OK %s" % ProjectSettings.globalize_path(report_path))
	quit(0)


func _parse_args() -> bool:
	var args := OS.get_cmdline_user_args()
	var index := 0
	while index < args.size():
		var arg := str(args[index]).strip_edges()
		match arg:
			"--screen":
				index += 1
				if index >= args.size():
					return false
				_screen = str(args[index]).strip_edges().to_lower()
			"--target":
				index += 1
				if index >= args.size():
					return false
				_target = str(args[index]).strip_edges().to_lower()
			"--out":
				index += 1
				if index >= args.size():
					return false
				_out_root = str(args[index]).strip_edges()
			"--synthetic":
				_screen = "synthetic"
				_target = "synthetic"
			_:
				return false
		index += 1
	if _screen == "":
		_screen = "main_menu"
	if _target == "":
		_target = "main"
	if _screen == "auto":
		_screen = "map_scene" if _target.begins_with("map_") else "main_menu"
	return true


func _open_scene() -> Node:
	match _screen:
		"synthetic":
			return await _open_synthetic_scene()
		"map", "map_scene":
			return await _open_debug_scene(MapScene.instantiate(), _target)
		"main", "main_menu":
			return await _open_main_menu_scene()
		_:
			_fail("Unsupported overlay screen: %s" % _screen)
	return null


func _open_main_menu_scene() -> Node:
	var game_state := _ensure_debug_game_state()
	_prepare_debug_game_state(game_state)
	await _settle_frames(2)
	var scene := MainMenuScene.instantiate()
	var open_target := _target
	var options := {}
	if _target == "cards_enchant_picker":
		open_target = "cards_owned"
		options = {"ensure_owned_cards": 25}
	var opened_scene := await _open_debug_scene(scene, open_target, options)
	if opened_scene == null:
		return null
	if _target == "cards_enchant_picker" and opened_scene.has_method("_open_enchant_picker"):
		opened_scene.call("_open_enchant_picker", "material", 0)
		await _settle_frames(4)
	return opened_scene


func _ensure_debug_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.set_meta("codex_disable_persistence", true)
		return existing
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta("codex_disable_persistence", true)
	root.add_child(game_state)
	_created_game_state = game_state
	return game_state


func _prepare_debug_game_state(game_state: Node) -> void:
	if game_state == null:
		return
	var profile: Variant = game_state.get("player_profile")
	if profile is Dictionary:
		var profile_dict := (profile as Dictionary).duplicate(true)
		profile_dict["username"] = "Codex"
		profile_dict["profile_setup_complete"] = true
		game_state.set("player_profile", profile_dict)
	if game_state.has_method("set_debug_tools_enabled"):
		game_state.call("set_debug_tools_enabled", true)


func _open_debug_scene(scene: Node, target_id: String, options: Dictionary = {}) -> Node:
	root.add_child(scene)
	current_scene = scene
	await _settle_frames(3)
	if scene.has_method("debug_open_visual_target"):
		if not bool(scene.call("debug_open_visual_target", target_id, options)):
			_fail("Scene rejected debug visual target: %s." % target_id)
			return null
		if not await _wait_for_target_ready(scene, target_id):
			_fail("Timed out waiting for debug visual target: %s." % target_id)
			return null
	else:
		await _settle_frames(10)
	return scene


func _open_synthetic_scene() -> Node:
	var scene := Control.new()
	scene.name = "ControlOverlaySyntheticScene"
	scene.size = Vector2(640.0, 1136.0)
	root.add_child(scene)
	current_scene = scene

	var tiny := Button.new()
	tiny.name = "TinyActionButton"
	tiny.text = "Tap"
	tiny.position = Vector2(40.0, 40.0)
	tiny.size = Vector2(32.0, 32.0)
	tiny.set_meta("action", "ui:tiny")
	scene.add_child(tiny)
	tiny.owner = scene

	var scroll := ScrollContainer.new()
	scroll.name = "BadScroll"
	scroll.position = Vector2(100.0, 40.0)
	scroll.size = Vector2(180.0, 120.0)
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.follow_focus = false
	scroll.scroll_deadzone = 0
	scene.add_child(scroll)
	scroll.owner = scene

	var label_clip := Control.new()
	label_clip.name = "LabelClipHost"
	label_clip.position = Vector2(40.0, 200.0)
	label_clip.size = Vector2(80.0, 24.0)
	label_clip.clip_contents = true
	scene.add_child(label_clip)
	label_clip.owner = scene
	var label := Label.new()
	label.name = "ClippedLabel"
	label.text = "This label is intentionally too long for the box"
	label.position = Vector2.ZERO
	label.size = Vector2(260.0, 24.0)
	label_clip.add_child(label)
	label.owner = scene

	await _settle_frames(2)
	return scene


func _wait_for_target_ready(scene: Node, target_id: String) -> bool:
	for _frame in range(READY_TIMEOUT_FRAMES):
		if scene != null and scene.has_method("debug_visual_target_ready"):
			if bool(scene.call("debug_visual_target_ready", target_id)):
				await _settle_frames(2)
				return true
		await process_frame
	return false


func _settle_frames(count: int) -> void:
	for _index in range(count):
		await process_frame


func _normalize_path(path: String) -> String:
	if path.begins_with("res://") or path.begins_with("user://"):
		return path
	return ProjectSettings.localize_path(path)


func _path_join(base: String, child: String) -> String:
	if base.ends_with("/") or base.ends_with("\\"):
		return "%s%s" % [base, child]
	return "%s/%s" % [base, child]


func _ensure_directory(path: String) -> bool:
	var absolute := ProjectSettings.globalize_path(path)
	var error := DirAccess.make_dir_recursive_absolute(absolute)
	return error == OK or error == ERR_ALREADY_EXISTS


func _write_json_file(path: String, payload: Dictionary) -> bool:
	if not _ensure_directory(path.get_base_dir()):
		return false
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true


func _sanitize_file_part(value: String) -> String:
	var safe := value.strip_edges().to_lower()
	for character in [":", "\\", "/", " ", "\t", "\r", "\n"]:
		safe = safe.replace(character, "_")
	if safe == "":
		safe = "target"
	return safe


func _fail(message: String) -> void:
	push_error(message)
	print("CONTROL_OVERLAY_CAPTURE_FAIL %s" % message)
	quit(1)
