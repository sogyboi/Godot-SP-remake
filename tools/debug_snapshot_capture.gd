extends SceneTree

const RecorderCore := preload("res://scripts/input_hitbox_blackbox_recorder_core.gd")
const StateFixtureForge := preload("res://scripts/state_fixture_forge.gd")
const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const MapScene := preload("res://scenes/MapScene.tscn")

const DEFAULT_OUT_ROOT := "res://artifacts/debug_snapshots"
const READY_TIMEOUT_FRAMES := 180
const MAX_NODE_DEPTH := 16
const MAX_NODE_COUNT := 1400

var _screen := "main_menu"
var _target := "main"
var _fixture := ""
var _out_root := DEFAULT_OUT_ROOT
var _node_count := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if not _parse_args():
		_fail("Invalid debug snapshot arguments.")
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

	if _fixture != "" and root.has_node("GameState"):
		StateFixtureForge.apply_fixture(root.get_node("GameState"), _fixture, {"reset": true})

	var scene := await _open_scene()
	if scene == null:
		_fail("Unable to open debug snapshot target.")
		return

	var node_tree := _node_tree(scene, scene, 0)
	var game_state := root.get_node_or_null("GameState")
	var game_state_snapshot := StateFixtureForge.build_fixture_snapshot(game_state) if game_state != null else {}
	var control_overlay := RecorderCore.build_control_overlay_report(scene, root, {
		"screen_id": _screen,
		"target_id": _target,
	})
	var node_tree_path := _path_join(output_dir, "node_tree.json")
	var game_state_path := _path_join(output_dir, "game_state_snapshot.json")
	var control_path := _path_join(output_dir, "control_summary.json")
	var report_path := _path_join(output_dir, "report.json")
	var artifacts := {
		"node_tree": ProjectSettings.globalize_path(node_tree_path),
		"game_state_snapshot": ProjectSettings.globalize_path(game_state_path),
		"control_summary": ProjectSettings.globalize_path(control_path),
		"report": ProjectSettings.globalize_path(report_path),
	}
	var report := {
		"version": 1,
		"screen_id": _screen,
		"target_id": _target,
		"fixture_id": _fixture,
		"node_count": _node_count,
		"game_state_present": game_state != null,
		"artifacts": artifacts,
	}
	if not _write_json_file(node_tree_path, node_tree):
		_fail("Unable to write node tree.")
		return
	if not _write_json_file(game_state_path, game_state_snapshot):
		_fail("Unable to write GameState snapshot.")
		return
	if not _write_json_file(control_path, control_overlay):
		_fail("Unable to write control summary.")
		return
	if not _write_json_file(report_path, report):
		_fail("Unable to write snapshot report.")
		return
	_cleanup_scene(scene)
	print("DEBUG_SNAPSHOT_CAPTURE_OK %s" % ProjectSettings.globalize_path(report_path))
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
			"--fixture":
				index += 1
				if index >= args.size():
					return false
				_fixture = str(args[index]).strip_edges().to_lower()
			"--out":
				index += 1
				if index >= args.size():
					return false
				_out_root = str(args[index]).strip_edges()
			_:
				return false
		index += 1
	return true


func _open_scene() -> Node:
	match _screen:
		"map", "map_scene":
			return await _open_debug_scene(MapScene.instantiate(), _target)
		"main", "main_menu":
			var scene := MainMenuScene.instantiate()
			return await _open_debug_scene(scene, _target)
		_:
			_fail("Unsupported debug snapshot screen: %s" % _screen)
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


func _wait_for_target_ready(scene: Node, target_id: String) -> bool:
	for _frame in range(READY_TIMEOUT_FRAMES):
		if scene != null and scene.has_method("debug_visual_target_ready"):
			if bool(scene.call("debug_visual_target_ready", target_id)):
				await _settle_frames(2)
				return true
		await process_frame
	return false


func _node_tree(node: Node, scene_root: Node, depth: int) -> Dictionary:
	_node_count += 1
	var entry := _node_summary(node, scene_root)
	entry["depth"] = depth
	var children: Array = []
	entry["children"] = children
	if depth >= MAX_NODE_DEPTH or _node_count >= MAX_NODE_COUNT:
		entry["truncated"] = true
		return entry
	for child in node.get_children():
		children.append(_node_tree(child, scene_root, depth + 1))
	return entry


func _node_summary(node: Node, scene_root: Node) -> Dictionary:
	var entry := {
		"name": str(node.name),
		"class": node.get_class(),
		"path": str(node.get_path()),
		"owner_path": str(node.owner.get_path()) if node.owner != null else "",
		"scene_owned": node == scene_root or node.owner == scene_root,
		"groups": node.get_groups(),
		"script_path": _script_path(node),
	}
	if node is CanvasItem:
		entry["visible_in_tree"] = (node as CanvasItem).is_visible_in_tree()
		entry["z_index"] = (node as CanvasItem).z_index
	if node is Control:
		var control := node as Control
		entry["rect"] = _rect_to_json(control.get_global_rect())
		entry["mouse_filter"] = control.mouse_filter
		entry["mouse_filter_name"] = RecorderCore.mouse_filter_name(control.mouse_filter)
		entry["focus_mode"] = control.focus_mode
		entry["action"] = str(control.get_meta("action", ""))
		entry["disabled"] = bool((control as BaseButton).disabled) if control is BaseButton else false
		entry["text_preview"] = _text_preview(control)
	elif node is Node2D:
		entry["position"] = _vector_to_json((node as Node2D).global_position)
	return entry


func _cleanup_scene(scene: Node) -> void:
	if not is_instance_valid(scene):
		return
	current_scene = null
	var parent := scene.get_parent()
	if parent != null:
		parent.remove_child(scene)
	scene.free()


func _settle_frames(count: int) -> void:
	for _index in range(count):
		await process_frame


func _script_path(node: Node) -> String:
	var script_resource: Variant = node.get_script()
	if script_resource is Resource:
		return (script_resource as Resource).resource_path
	return ""


func _text_preview(node: Node) -> String:
	var value := ""
	if node is Button:
		value = (node as Button).text
	elif node is Label:
		value = (node as Label).text
	elif node is RichTextLabel:
		value = (node as RichTextLabel).text
	elif node is LineEdit:
		value = "<line-edit text redacted>"
	value = value.replace("\n", " ").replace("\r", " ").strip_edges()
	return value.substr(0, 77) + "..." if value.length() > 80 else value


func _rect_to_json(rect: Rect2) -> Dictionary:
	return {"x": rect.position.x, "y": rect.position.y, "w": rect.size.x, "h": rect.size.y}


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
	print("DEBUG_SNAPSHOT_CAPTURE_FAIL %s" % message)
	quit(1)
