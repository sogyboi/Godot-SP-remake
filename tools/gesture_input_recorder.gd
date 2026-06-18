extends SceneTree

const RecorderCore := preload("res://scripts/input_hitbox_blackbox_recorder_core.gd")
const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const MapScene := preload("res://scenes/MapScene.tscn")

const DEFAULT_OUT_ROOT := "res://artifacts/gesture_input"
const READY_TIMEOUT_FRAMES := 180

var _screen := "main_menu"
var _target := "main"
var _gesture := "tap"
var _event_kind := "mouse"
var _start := Vector2(320.0, 960.0)
var _end := Vector2(320.0, 960.0)
var _steps := 6
var _out_root := DEFAULT_OUT_ROOT
var _trace: Array = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if not _parse_args():
		_fail("Invalid gesture recorder arguments.")
		return
	var run_id := "%s_%s_%s" % [
		Time.get_datetime_string_from_system(false, true).replace(":", "-"),
		_sanitize_file_part(_screen),
		_sanitize_file_part(_target),
	]
	var output_dir := _path_join(_normalize_path(_out_root), run_id)
	if not _ensure_directory(output_dir):
		_fail("Unable to create output directory.")
		return
	var scene := await _open_scene()
	if scene == null:
		_fail("Unable to open gesture target.")
		return
	_connect_button_traces(scene, scene)
	await _feed_motion(_start)
	var before := RecorderCore.build_report(scene, root, _start, {"screen_id": _screen, "target_id": _target, "event_mode": "gesture_before"})
	_trace.append(_focus_entry("before"))
	await _inject_gesture()
	_trace.append(_focus_entry("after"))
	var after := RecorderCore.build_report(scene, root, _end, {"screen_id": _screen, "target_id": _target, "event_mode": "gesture_after"})
	var image := RecorderCore.capture_viewport_image(root)
	var artifacts := {"output_dir": ProjectSettings.globalize_path(output_dir)}
	if image != null:
		var screenshot_path := _path_join(output_dir, "screenshot.png")
		if image.save_png(screenshot_path) == OK:
			artifacts["screenshot"] = ProjectSettings.globalize_path(screenshot_path)
		var overlay := RecorderCore.draw_overlay(image, after)
		if overlay != null:
			var overlay_path := _path_join(output_dir, "overlay.png")
			if overlay.save_png(overlay_path) == OK:
				artifacts["overlay"] = ProjectSettings.globalize_path(overlay_path)
	var report_path := _path_join(output_dir, "gesture_report.json")
	artifacts["report"] = ProjectSettings.globalize_path(report_path)
	var report := {
		"version": 1,
		"screen_id": _screen,
		"target_id": _target,
		"gesture": _gesture,
		"event_kind": _event_kind,
		"start": _vector_to_json(_start),
		"end": _vector_to_json(_end),
		"steps": _steps,
		"before": before,
		"after": after,
		"trace": _trace,
		"button_signal_count": _count_trace_kind("button_signal"),
		"artifacts": artifacts,
	}
	if not _write_json_file(report_path, report):
		_fail("Unable to write gesture report.")
		return
	_cleanup_scene(scene)
	print("GESTURE_INPUT_RECORDER_OK %s" % ProjectSettings.globalize_path(report_path))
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
			"--gesture":
				index += 1
				if index >= args.size():
					return false
				_gesture = str(args[index]).strip_edges().to_lower()
			"--event-kind":
				index += 1
				if index >= args.size():
					return false
				_event_kind = str(args[index]).strip_edges().to_lower()
			"--x":
				index += 1
				if index >= args.size():
					return false
				_start.x = float(args[index])
				_end.x = _start.x
			"--y":
				index += 1
				if index >= args.size():
					return false
				_start.y = float(args[index])
				_end.y = _start.y
			"--x2":
				index += 1
				if index >= args.size():
					return false
				_end.x = float(args[index])
			"--y2":
				index += 1
				if index >= args.size():
					return false
				_end.y = float(args[index])
			"--steps":
				index += 1
				if index >= args.size():
					return false
				_steps = maxi(int(args[index]), 1)
			"--out":
				index += 1
				if index >= args.size():
					return false
				_out_root = str(args[index]).strip_edges()
			"--synthetic":
				_screen = "synthetic"
				_target = "synthetic"
				_start = Vector2(145.0, 145.0)
				_end = _start
			_:
				return false
		index += 1
	if not ["tap", "drag"].has(_gesture):
		return false
	if not ["mouse", "touch"].has(_event_kind):
		return false
	return true


func _open_scene() -> Node:
	match _screen:
		"synthetic":
			return await _open_synthetic_scene()
		"map", "map_scene":
			return await _open_debug_scene(MapScene.instantiate(), _target)
		"main", "main_menu":
			return await _open_debug_scene(MainMenuScene.instantiate(), _target)
		_:
			_fail("Unsupported gesture screen: %s" % _screen)
	return null


func _open_debug_scene(scene: Node, target_id: String) -> Node:
	root.add_child(scene)
	current_scene = scene
	await _settle_frames(3)
	if scene.has_method("debug_open_visual_target"):
		if not bool(scene.call("debug_open_visual_target", target_id, {})):
			return null
		if not await _wait_for_target_ready(scene, target_id):
			return null
	else:
		await _settle_frames(8)
	return scene


func _open_synthetic_scene() -> Node:
	var scene := Control.new()
	scene.name = "GestureSyntheticScene"
	scene.size = Vector2(640.0, 1136.0)
	root.add_child(scene)
	current_scene = scene
	var button := Button.new()
	button.name = "SyntheticGestureButton"
	button.text = "Tap Me"
	button.position = Vector2(90.0, 90.0)
	button.size = Vector2(160.0, 90.0)
	button.set_meta("action", "ui:synthetic_gesture")
	scene.add_child(button)
	button.owner = scene
	await _settle_frames(2)
	return scene


func _connect_button_traces(node: Node, scene_root: Node) -> void:
	if node is BaseButton:
		var button := node as BaseButton
		var node_path := str(scene_root.get_path_to(button)) if button != scene_root else "."
		button.button_down.connect(_on_button_signal.bind(node_path, "button_down"))
		button.button_up.connect(_on_button_signal.bind(node_path, "button_up"))
		button.pressed.connect(_on_button_signal.bind(node_path, "pressed"))
	for child in node.get_children():
		_connect_button_traces(child, scene_root)


func _on_button_signal(node_path: String, signal_name: String) -> void:
	_trace.append({
		"kind": "button_signal",
		"signal": signal_name,
		"node_path": node_path,
		"frame": Engine.get_process_frames(),
	})


func _inject_gesture() -> void:
	if _gesture == "tap":
		await _push_press(_start, true)
		await process_frame
		await _push_press(_start, false)
		await process_frame
		return
	await _push_press(_start, true)
	for step in range(1, _steps + 1):
		var point := _start.lerp(_end, float(step) / float(_steps))
		await _push_motion(point)
	await _push_press(_end, false)
	await process_frame


func _feed_motion(point: Vector2) -> void:
	await _push_motion(point)


func _push_motion(point: Vector2) -> void:
	_trace.append({"kind": "motion", "position": _vector_to_json(point), "frame": Engine.get_process_frames()})
	if _event_kind == "mouse":
		var motion := InputEventMouseMotion.new()
		motion.position = point
		motion.global_position = point
		root.push_input(motion, true)
	else:
		var drag := InputEventScreenDrag.new()
		drag.index = 0
		drag.position = point
		root.push_input(drag, true)
	await process_frame


func _push_press(point: Vector2, pressed: bool) -> void:
	_trace.append({"kind": "press" if pressed else "release", "position": _vector_to_json(point), "frame": Engine.get_process_frames()})
	if _event_kind == "mouse":
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = pressed
		root.push_input(event, true)
	else:
		var touch := InputEventScreenTouch.new()
		touch.index = 0
		touch.position = point
		touch.pressed = pressed
		root.push_input(touch, true)
	await process_frame


func _focus_entry(label: String) -> Dictionary:
	var focus_owner := root.gui_get_focus_owner()
	var hovered := root.gui_get_hovered_control() if root.has_method("gui_get_hovered_control") else null
	return {
		"kind": "focus",
		"label": label,
		"focus_owner": str(focus_owner.get_path()) if focus_owner != null else "",
		"hovered_control": str(hovered.get_path()) if hovered != null else "",
		"frame": Engine.get_process_frames(),
	}


func _count_trace_kind(kind: String) -> int:
	var count := 0
	for entry in _trace:
		if entry is Dictionary and str((entry as Dictionary).get("kind", "")) == kind:
			count += 1
	return count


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


func _cleanup_scene(scene: Node) -> void:
	if not is_instance_valid(scene):
		return
	current_scene = null
	var parent := scene.get_parent()
	if parent != null:
		parent.remove_child(scene)
	scene.free()


func _vector_to_json(value: Vector2) -> Dictionary:
	return {"x": value.x, "y": value.y}


func _normalize_path(path: String) -> String:
	if path.begins_with("res://") or path.begins_with("user://"):
		return path
	return ProjectSettings.localize_path(path)


func _path_join(base: String, child: String) -> String:
	if base.ends_with("/") or base.ends_with("\\"):
		return "%s%s" % [base, child]
	return "%s/%s" % [base, child]


func _ensure_directory(path: String) -> bool:
	var error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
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
	return safe if safe != "" else "target"


func _fail(message: String) -> void:
	push_error(message)
	print("GESTURE_INPUT_RECORDER_FAIL %s" % message)
	quit(1)
