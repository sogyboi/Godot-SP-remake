extends SceneTree

const RecorderCore := preload("res://scripts/input_hitbox_blackbox_recorder_core.gd")
const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const MapScene := preload("res://scenes/MapScene.tscn")

const DEFAULT_OUT_ROOT := "res://artifacts/hitbox_blackbox"
const READY_TIMEOUT_FRAMES := 180

var _screen := "main_menu"
var _target := "main"
var _point := Vector2(320.0, 960.0)
var _out_root := DEFAULT_OUT_ROOT
var _event_mode := "none"
var _run_id := ""


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if not _parse_args():
		_fail("Invalid recorder arguments.")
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
		_fail("Unable to open recorder target %s/%s." % [_screen, _target])
		return

	await _feed_motion(_point)
	if _event_mode != "none":
		await _inject_event(_point, _event_mode)

	var image := RecorderCore.capture_viewport_image(root)
	var report := RecorderCore.build_report(scene, root, _point, {
		"screen_id": _screen,
		"target_id": _target,
		"event_mode": _event_mode,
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
			report["notes"].append("Viewport screenshot save failed: %s." % error_string(screenshot_error))

		var overlay := RecorderCore.draw_overlay(image, report)
		if overlay != null:
			var overlay_path := _path_join(output_dir, "overlay.png")
			var overlay_error := overlay.save_png(overlay_path)
			if overlay_error == OK:
				artifacts["overlay"] = ProjectSettings.globalize_path(overlay_path)
			else:
				report["notes"].append("Overlay screenshot save failed: %s." % error_string(overlay_error))
	else:
		report["notes"].append("Viewport image was unavailable. Run without --headless for screenshot artifacts.")

	var report_path := _path_join(output_dir, "report.json")
	artifacts["report"] = ProjectSettings.globalize_path(report_path)
	report["artifacts"] = artifacts
	if not _write_json_file(report_path, report):
		_fail("Unable to write hitbox recorder report.")
		return

	if is_instance_valid(scene):
		current_scene = null
		var parent := scene.get_parent()
		if parent != null:
			parent.remove_child(scene)
		scene.free()
		await process_frame

	print("HITBOX_BLACKBOX_RECORDER_OK %s" % ProjectSettings.globalize_path(report_path))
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
			"--x":
				index += 1
				if index >= args.size():
					return false
				_point.x = float(args[index])
			"--y":
				index += 1
				if index >= args.size():
					return false
				_point.y = float(args[index])
			"--out":
				index += 1
				if index >= args.size():
					return false
				_out_root = str(args[index]).strip_edges()
			"--event":
				index += 1
				if index >= args.size():
					return false
				_event_mode = str(args[index]).strip_edges().to_lower()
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
	if _event_mode != "none" and _event_mode != "mouse_click" and _event_mode != "touch_tap":
		return false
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
			_fail("Unsupported recorder screen: %s" % _screen)
	return null


func _open_main_menu_scene() -> Node:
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
	scene.name = "HitboxSyntheticScene"
	scene.size = Vector2(640.0, 1136.0)
	root.add_child(scene)
	current_scene = scene

	var panel := Control.new()
	panel.name = "SyntheticPanel"
	panel.position = Vector2(90.0, 90.0)
	panel.size = Vector2(220.0, 160.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene.add_child(panel)
	panel.owner = scene

	var button := Button.new()
	button.name = "SyntheticButton"
	button.text = "Probe Button"
	button.position = Vector2(20.0, 24.0)
	button.size = Vector2(150.0, 64.0)
	button.set_meta("action", "ui:synthetic_button")
	panel.add_child(button)
	button.owner = scene

	var label := Label.new()
	label.name = "InternalLabel"
	label.text = "inside"
	label.position = Vector2(12.0, 12.0)
	label.size = Vector2(80.0, 24.0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(label)

	var blocker := ColorRect.new()
	blocker.name = "BlockingOverlay"
	blocker.color = Color(1.0, 0.0, 0.0, 0.18)
	blocker.position = Vector2(118.0, 118.0)
	blocker.size = Vector2(70.0, 50.0)
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	blocker.z_index = 50
	blocker.set_meta("action", "ui:blocker")
	scene.add_child(blocker)
	blocker.owner = scene

	await _settle_frames(2)
	return scene


func _wait_for_target_ready(scene: Node, target_id: String) -> bool:
	for frame in range(READY_TIMEOUT_FRAMES):
		if scene != null and scene.has_method("debug_visual_target_ready"):
			if bool(scene.call("debug_visual_target_ready", target_id)):
				await _settle_frames(2)
				return true
		await process_frame
	return false


func _settle_frames(count: int) -> void:
	for _index in range(count):
		await process_frame


func _feed_motion(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion, true)
	await process_frame


func _inject_event(point: Vector2, event_mode: String) -> void:
	if event_mode == "mouse_click":
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.position = point
		press.global_position = point
		press.pressed = true
		root.push_input(press, true)
		await process_frame
		var release := InputEventMouseButton.new()
		release.button_index = MOUSE_BUTTON_LEFT
		release.position = point
		release.global_position = point
		release.pressed = false
		root.push_input(release, true)
		await process_frame
	elif event_mode == "touch_tap":
		var touch := InputEventScreenTouch.new()
		touch.index = 0
		touch.position = point
		touch.pressed = true
		root.push_input(touch, true)
		await process_frame
		var release_touch := InputEventScreenTouch.new()
		release_touch.index = 0
		release_touch.position = point
		release_touch.pressed = false
		root.push_input(release_touch, true)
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
	print("HITBOX_BLACKBOX_RECORDER_FAIL %s" % message)
	quit(1)
