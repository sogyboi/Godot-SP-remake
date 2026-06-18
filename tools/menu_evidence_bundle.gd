extends SceneTree

const RecorderCore := preload("res://scripts/input_hitbox_blackbox_recorder_core.gd")
const StateFixtureForge := preload("res://scripts/state_fixture_forge.gd")
const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const MapScene := preload("res://scenes/MapScene.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

const DEFAULT_OUT_ROOT := "res://artifacts/menu_capture"
const VIEWPORT_SIZE := Vector2i(640, 1136)
const READY_TIMEOUT_FRAMES := 180
const MAX_NODE_COUNT := 2200
const MAX_NODE_DEPTH := 18
const MAX_OVERLAY_LABELS := 120
const MAX_CROPPED_CONTROLS := 8
const MAX_PROVENANCE_ITEMS := 600
const MAX_VISIBLE_CONTROLS := 2200

var _screen := "main_menu"
var _target := "main"
var _name := "menu_evidence"
var _fixture := ""
var _gesture := "tap"
var _event_kind := "mouse"
var _start := Vector2(320.0, 960.0)
var _end := Vector2(320.0, 960.0)
var _steps := 6
var _out_root := DEFAULT_OUT_ROOT
var _reopen_after := true
var _created_game_state: Node = null
var _trace: Array = []
var _node_count := 0
var _provenance_count := 0
var _visible_control_count := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_size = VIEWPORT_SIZE
	root.size = VIEWPORT_SIZE

	if not _parse_args():
		_fail("Invalid menu evidence bundle arguments.")
		return

	var run_id := "%s_%s_%s_%s" % [
		Time.get_datetime_string_from_system(false, true).replace(":", "-"),
		_sanitize_file_part(_name),
		_sanitize_file_part(_screen),
		_sanitize_file_part(_target),
	]
	var output_dir := _path_join(_normalize_path(_out_root), run_id)
	if not _ensure_directory(output_dir):
		_fail("Unable to create output directory: %s" % output_dir)
		return

	var game_state := _ensure_debug_game_state()
	_prepare_debug_game_state(game_state)
	var fixture_result := {}
	if _fixture != "":
		fixture_result = StateFixtureForge.apply_fixture(game_state, _fixture, {"reset": true})

	var scene := await _open_scene()
	if scene == null:
		_fail("Unable to open menu evidence target %s/%s." % [_screen, _target])
		return

	_connect_button_traces(scene, scene)
	await _feed_motion(_start)
	var before_phase := await _capture_phase(scene, "before", output_dir, _start, true)
	var before_hitbox: Dictionary = before_phase.get("hitbox_report", {})

	if _gesture != "none":
		await _inject_gesture()
	else:
		_trace.append({"kind": "gesture_skipped", "frame": Engine.get_process_frames()})

	var after_phase := await _capture_phase(scene, "after_tap", output_dir, _end, false)
	var after_hitbox: Dictionary = after_phase.get("hitbox_report", {})

	var reopen_phase := {}
	if _reopen_after:
		await _cleanup_scene(scene)
		scene = await _open_scene()
		if scene != null:
			reopen_phase = await _capture_phase(scene, "after_reopen", output_dir, _end, false)

	var input_trace := _build_input_trace(before_hitbox, after_hitbox)
	var input_trace_path := _path_join(output_dir, "input_trace.json")
	if not _write_json_file(input_trace_path, input_trace):
		_fail("Unable to write input trace.")
		return

	var manifest_path := _path_join(output_dir, "bundle.json")
	var notes_path := _path_join(output_dir, "notes.md")
	var manifest := {
		"version": 1,
		"created_unix": int(Time.get_unix_time_from_system()),
		"screen_id": _screen,
		"target_id": _target,
		"name": _name,
		"fixture_id": _fixture,
		"fixture_result": fixture_result,
		"gesture": _gesture,
		"event_kind": _event_kind,
		"start": _vector_to_json(_start),
		"end": _vector_to_json(_end),
		"output_dir": ProjectSettings.globalize_path(output_dir),
		"input_trace": ProjectSettings.globalize_path(input_trace_path),
		"phases": [before_phase, after_phase, reopen_phase],
		"root_artifacts": _root_artifact_paths(output_dir),
	}
	if not _write_json_file(manifest_path, manifest):
		_fail("Unable to write menu evidence manifest.")
		return
	if not _write_text_file(notes_path, _render_notes(manifest, input_trace)):
		_fail("Unable to write notes.")
		return

	await _cleanup_scene(scene)
	_cleanup_created_game_state()
	print("MENU_EVIDENCE_BUNDLE_OK %s" % ProjectSettings.globalize_path(manifest_path))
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
			"--name":
				index += 1
				if index >= args.size():
					return false
				_name = str(args[index]).strip_edges()
			"--fixture":
				index += 1
				if index >= args.size():
					return false
				_fixture = str(args[index]).strip_edges().to_lower()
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
			"--no-reopen":
				_reopen_after = false
			"--synthetic":
				_screen = "synthetic"
				_target = "synthetic"
				_name = "synthetic"
				_start = Vector2(145.0, 145.0)
				_end = _start
			_:
				return false
		index += 1
	if _screen == "":
		_screen = "main_menu"
	if _target == "":
		_target = "main"
	if _name == "":
		_name = "menu_evidence"
	if not ["none", "tap", "drag"].has(_gesture):
		return false
	if not ["mouse", "touch"].has(_event_kind):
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
			_fail("Unsupported menu evidence screen: %s" % _screen)
	return null


func _open_main_menu_scene() -> Node:
	var scene := MainMenuScene.instantiate()
	scene.set_meta("boot_flow_controls_secondary_warmup", true)
	scene.set_meta("menu_evidence_capture", true)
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
	scene.name = "MenuEvidenceSyntheticScene"
	scene.size = Vector2(VIEWPORT_SIZE)
	root.add_child(scene)
	current_scene = scene

	var panel := Panel.new()
	panel.name = "SyntheticPanel"
	panel.position = Vector2(70.0, 70.0)
	panel.size = Vector2(360.0, 240.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene.add_child(panel)
	panel.owner = scene

	var button := Button.new()
	button.name = "SyntheticActionButton"
	button.text = "Tap Me"
	button.position = Vector2(58.0, 72.0)
	button.size = Vector2(180.0, 68.0)
	button.set_meta("action", "ui:synthetic_action")
	panel.add_child(button)
	button.owner = scene

	var popup := Panel.new()
	popup.name = "SyntheticPopup"
	popup.position = Vector2(316.0, 140.0)
	popup.size = Vector2(220.0, 140.0)
	popup.mouse_filter = Control.MOUSE_FILTER_STOP
	popup.set_meta("action", "ui:synthetic_popup")
	scene.add_child(popup)
	popup.owner = scene

	var popup_label := Label.new()
	popup_label.name = "PopupLabel"
	popup_label.text = "Evidence popup"
	popup_label.position = Vector2(14.0, 16.0)
	popup_label.size = Vector2(188.0, 26.0)
	popup.add_child(popup_label)
	popup_label.owner = scene

	var scroll := ScrollContainer.new()
	scroll.name = "SyntheticScroll"
	scroll.position = Vector2(70.0, 350.0)
	scroll.size = Vector2(420.0, 160.0)
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	scroll.follow_focus = true
	scene.add_child(scroll)
	scroll.owner = scene

	var texture_rect := TextureRect.new()
	texture_rect.name = "SyntheticTexture"
	texture_rect.position = Vector2(470.0, 72.0)
	texture_rect.size = Vector2(80.0, 80.0)
	texture_rect.texture = _synthetic_texture()
	scene.add_child(texture_rect)
	texture_rect.owner = scene

	await _settle_frames(2)
	return scene


func _synthetic_texture() -> Texture2D:
	var image := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.1, 0.45, 0.95, 1.0))
	for y in range(24):
		for x in range(24):
			if x == y or x == 23 - y:
				image.set_pixel(x, y, Color(1.0, 0.9, 0.25, 1.0))
	return ImageTexture.create_from_image(image)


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
	game_state.set_meta("codex_disable_persistence", true)
	var profile: Variant = game_state.get("player_profile")
	if profile is Dictionary:
		var profile_dict := (profile as Dictionary).duplicate(true)
		profile_dict["username"] = str(profile_dict.get("username", "Codex QA"))
		if profile_dict["username"] == "":
			profile_dict["username"] = "Codex QA"
		profile_dict["profile_setup_complete"] = true
		game_state.set("player_profile", profile_dict)
	if game_state.has_method("set_debug_tools_enabled"):
		game_state.call("set_debug_tools_enabled", true)


func _capture_phase(scene: Node, phase: String, output_dir: String, point: Vector2, write_root_alias: bool) -> Dictionary:
	await _settle_frames(2)
	_node_count = 0
	_visible_control_count = 0
	_provenance_count = 0
	var phase_dir := _path_join(_path_join(output_dir, "phases"), phase)
	var crops_dir := _path_join(_path_join(output_dir, "crops"), phase)
	_ensure_directory(phase_dir)
	_ensure_directory(crops_dir)

	var artifacts := {
		"phase_dir": ProjectSettings.globalize_path(phase_dir),
		"crops_dir": ProjectSettings.globalize_path(crops_dir),
	}
	var control_report := RecorderCore.build_control_overlay_report(scene, root, {
		"screen_id": _screen,
		"target_id": _target,
		"phase": phase,
	})
	var hitbox_report := RecorderCore.build_report(scene, root, point, {
		"screen_id": _screen,
		"target_id": _target,
		"event_mode": "menu_evidence_%s" % phase,
	})
	var nodes_payload := {
		"version": 1,
		"phase": phase,
		"screen_id": _screen,
		"target_id": _target,
		"visible_controls": _visible_control_metadata(scene, scene),
		"control_overlay_summary": control_report,
	}
	var node_tree := _node_tree(scene, scene, 0)
	var state_snapshot := _build_state_snapshot(scene)
	var provenance := {
		"version": 1,
		"phase": phase,
		"screen_id": _screen,
		"target_id": _target,
		"assets": _asset_provenance(scene, scene),
	}

	var image := RecorderCore.capture_viewport_image(root)
	if image != null:
		var screenshot_path := _path_join(phase_dir, "screenshot.png")
		_save_image(image, screenshot_path, artifacts, "screenshot")
		if write_root_alias:
			_save_image(image, _path_join(output_dir, "screenshot.png"), artifacts, "root_screenshot")

		var overlay_layer := _add_runtime_hitbox_overlay(control_report, hitbox_report)
		await _settle_frames(2)
		var overlay_image := RecorderCore.capture_viewport_image(root)
		if overlay_image != null:
			var overlay_path := _path_join(phase_dir, "screenshot_hitboxes.png")
			_save_image(overlay_image, overlay_path, artifacts, "screenshot_hitboxes")
			if write_root_alias:
				_save_image(overlay_image, _path_join(output_dir, "screenshot_hitboxes.png"), artifacts, "root_screenshot_hitboxes")
		_remove_runtime_overlay(overlay_layer)
		await process_frame

		var crop_manifest := _save_crops(image, control_report, hitbox_report, crops_dir)
		var crops_manifest_path := _path_join(crops_dir, "manifest.json")
		_write_json_file(crops_manifest_path, crop_manifest)
		artifacts["crops_manifest"] = ProjectSettings.globalize_path(crops_manifest_path)
	else:
		artifacts["image_note"] = "Viewport image unavailable. Run without --headless for PNG artifacts."

	var nodes_path := _path_join(phase_dir, "nodes.json")
	var node_tree_path := _path_join(phase_dir, "node_tree.json")
	var state_path := _path_join(phase_dir, "game_state_snapshot.json")
	var provenance_path := _path_join(phase_dir, "asset_provenance.json")
	var hitbox_path := _path_join(phase_dir, "hitbox_report.json")
	var controls_path := _path_join(phase_dir, "control_overlay_report.json")
	_write_json_file(nodes_path, nodes_payload)
	_write_json_file(node_tree_path, node_tree)
	_write_json_file(state_path, state_snapshot)
	_write_json_file(provenance_path, provenance)
	_write_json_file(hitbox_path, hitbox_report)
	_write_json_file(controls_path, control_report)
	artifacts["nodes"] = ProjectSettings.globalize_path(nodes_path)
	artifacts["node_tree"] = ProjectSettings.globalize_path(node_tree_path)
	artifacts["game_state_snapshot"] = ProjectSettings.globalize_path(state_path)
	artifacts["asset_provenance"] = ProjectSettings.globalize_path(provenance_path)
	artifacts["hitbox_report"] = ProjectSettings.globalize_path(hitbox_path)
	artifacts["control_overlay_report"] = ProjectSettings.globalize_path(controls_path)

	if write_root_alias:
		_write_json_file(_path_join(output_dir, "nodes.json"), nodes_payload)
		_write_json_file(_path_join(output_dir, "node_tree.json"), node_tree)
		_write_json_file(_path_join(output_dir, "game_state_snapshot.json"), state_snapshot)
		_write_json_file(_path_join(output_dir, "asset_provenance.json"), provenance)

	return {
		"phase": phase,
		"control_count": int(control_report.get("control_count", 0)),
		"issue_count": int(control_report.get("issue_count", 0)),
		"visible_control_count": int((nodes_payload.get("visible_controls", []) as Array).size()),
		"provenance_count": int((provenance.get("assets", []) as Array).size()),
		"artifacts": artifacts,
		"hitbox_report": hitbox_report,
	}


func _add_runtime_hitbox_overlay(control_report: Dictionary, hitbox_report: Dictionary) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.name = "MenuEvidenceHitboxOverlay"
	layer.layer = 500
	root.add_child(layer)

	var overlay_root := Control.new()
	overlay_root.name = "OverlayRoot"
	overlay_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(overlay_root)

	var controls: Array = control_report.get("controls", [])
	var labels_drawn := 0
	for entry_variant in controls:
		if not (entry_variant is Dictionary):
			continue
		var entry := entry_variant as Dictionary
		var rect := _rect_from_json(entry.get("rect", {}))
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			continue
		var color := _overlay_color_for_entry(entry)
		_add_border_rect(overlay_root, rect, color, 3 if bool(entry.get("has_issue", false)) else 2)
		if labels_drawn < MAX_OVERLAY_LABELS and _should_draw_label(entry):
			_add_overlay_label(overlay_root, rect, _label_for_entry(entry), color)
			labels_drawn += 1

	var point := _vector_from_json(hitbox_report.get("point", {}))
	_add_crosshair(overlay_root, point)
	var likely := hitbox_report.get("likely_receiver", {}) as Dictionary
	if not likely.is_empty():
		var likely_rect := _rect_from_json(likely.get("rect", {}))
		_add_border_rect(overlay_root, likely_rect, Color(1.0, 0.1, 0.1, 1.0), 4)
		_add_overlay_label(overlay_root, likely_rect, "RECEIVER: %s" % _label_for_entry(likely), Color(1.0, 0.1, 0.1, 1.0))
	return layer


func _add_border_rect(parent: Control, rect: Rect2, color: Color, thickness: int) -> void:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _border_style(color, thickness))
	parent.add_child(panel)


func _border_style(color: Color, thickness: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	style.border_color = color
	style.set_border_width_all(thickness)
	return style


func _add_overlay_label(parent: Control, rect: Rect2, text: String, color: Color) -> void:
	var background := ColorRect.new()
	background.position = Vector2(clampf(rect.position.x, 0.0, float(VIEWPORT_SIZE.x) - 168.0), maxf(rect.position.y - 17.0, 0.0))
	background.size = Vector2(168.0, 16.0)
	background.color = Color(0.02, 0.02, 0.02, 0.78)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(background)

	var label := Label.new()
	label.position = background.position + Vector2(3.0, 0.0)
	label.size = background.size - Vector2(6.0, 0.0)
	label.text = _ellipsize(text, 32)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_color_override("font_color", color.lightened(0.25))
	parent.add_child(label)


func _add_crosshair(parent: Control, point: Vector2) -> void:
	var horizontal := ColorRect.new()
	horizontal.position = point - Vector2(13.0, 1.0)
	horizontal.size = Vector2(26.0, 2.0)
	horizontal.color = Color(1.0, 0.0, 0.0, 0.96)
	horizontal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(horizontal)

	var vertical := ColorRect.new()
	vertical.position = point - Vector2(1.0, 13.0)
	vertical.size = Vector2(2.0, 26.0)
	vertical.color = Color(1.0, 0.0, 0.0, 0.96)
	vertical.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(vertical)


func _remove_runtime_overlay(layer: CanvasLayer) -> void:
	if layer != null and is_instance_valid(layer):
		layer.queue_free()


func _overlay_color_for_entry(entry: Dictionary) -> Color:
	if bool(entry.get("has_issue", false)):
		return Color(1.0, 0.08, 0.06, 0.96)
	match str(entry.get("role", "")):
		"button":
			return Color(1.0, 0.85, 0.15, 0.9)
		"scroll":
			return Color(0.0, 0.9, 1.0, 0.9)
		"input_surface":
			return Color(1.0, 0.45, 0.08, 0.82)
	return Color(0.45, 0.75, 1.0, 0.62)


func _should_draw_label(entry: Dictionary) -> bool:
	return bool(entry.get("has_issue", false)) or str(entry.get("role", "")) in ["button", "scroll", "input_surface"] or str(entry.get("action", "")).strip_edges() != ""


func _label_for_entry(entry: Dictionary) -> String:
	var action := str(entry.get("action", "")).strip_edges()
	if action != "":
		return action
	var text := str(entry.get("text_preview", entry.get("text_label", ""))).strip_edges()
	if text != "":
		return "%s: %s" % [str(entry.get("name", "")), text]
	return str(entry.get("name", entry.get("node_path", "node")))


func _save_crops(base_image: Image, control_report: Dictionary, hitbox_report: Dictionary, crops_dir: String) -> Dictionary:
	var entries: Array = control_report.get("controls", [])
	var crops: Array = []
	var active_rect := _active_area_rect(entries, base_image)
	_save_crop_pair(base_image, active_rect, crops_dir, "active_menu", crops)

	var point := _vector_from_json(hitbox_report.get("point", {}))
	_save_crop_pair(base_image, Rect2(point - Vector2(110.0, 110.0), Vector2(220.0, 220.0)), crops_dir, "tap_point", crops)

	var likely := hitbox_report.get("likely_receiver", {}) as Dictionary
	if not likely.is_empty():
		_save_crop_pair(base_image, _rect_from_json(likely.get("rect", {})).grow(24.0), crops_dir, "likely_receiver", crops)

	var cropped_count := 0
	for entry_variant in entries:
		if cropped_count >= MAX_CROPPED_CONTROLS:
			break
		if not (entry_variant is Dictionary):
			continue
		var entry := entry_variant as Dictionary
		if not _should_crop_control(entry):
			continue
		var label := "%02d_%s" % [cropped_count + 1, _sanitize_file_part(_label_for_entry(entry))]
		_save_crop_pair(base_image, _rect_from_json(entry.get("rect", {})).grow(18.0), crops_dir, label, crops)
		cropped_count += 1

	return {
		"version": 1,
		"crop_count": crops.size(),
		"crops": crops,
	}


func _active_area_rect(entries: Array, image: Image) -> Rect2:
	var combined := Rect2(Vector2.ZERO, Vector2(image.get_width(), image.get_height()))
	var started := false
	for entry_variant in entries:
		if not (entry_variant is Dictionary):
			continue
		var rect := _rect_from_json((entry_variant as Dictionary).get("rect", {}))
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			continue
		if not started:
			combined = rect
			started = true
		else:
			combined = combined.merge(rect)
	if not started:
		return Rect2(Vector2.ZERO, Vector2(image.get_width(), image.get_height()))
	return combined.grow(28.0)


func _should_crop_control(entry: Dictionary) -> bool:
	if bool(entry.get("has_issue", false)):
		return true
	if str(entry.get("role", "")) == "button":
		return true
	return str(entry.get("action", "")).strip_edges() != ""


func _save_crop_pair(base_image: Image, rect: Rect2, crops_dir: String, name: String, crops: Array) -> void:
	for scale in [2, 3]:
		var crop_path := _path_join(crops_dir, "%s_%dx.png" % [name, scale])
		if _save_scaled_crop(base_image, rect, scale, crop_path):
			crops.append({
				"name": name,
				"scale": scale,
				"path": ProjectSettings.globalize_path(crop_path),
				"rect": _rect_to_json(_clamped_rect(rect, base_image.get_width(), base_image.get_height())),
			})


func _save_scaled_crop(base_image: Image, rect: Rect2, scale: int, path: String) -> bool:
	if base_image == null:
		return false
	var clamped := _clamped_rect(rect, base_image.get_width(), base_image.get_height())
	if clamped.size.x <= 0.0 or clamped.size.y <= 0.0:
		return false
	var crop := base_image.get_region(Rect2i(
		roundi(clamped.position.x),
		roundi(clamped.position.y),
		roundi(clamped.size.x),
		roundi(clamped.size.y)
	))
	crop.resize(maxi(crop.get_width() * scale, 1), maxi(crop.get_height() * scale, 1), Image.INTERPOLATE_NEAREST)
	return crop.save_png(path) == OK


func _clamped_rect(rect: Rect2, width: int, height: int) -> Rect2:
	var x := clampf(rect.position.x, 0.0, float(width))
	var y := clampf(rect.position.y, 0.0, float(height))
	var end_x := clampf(rect.end.x, x, float(width))
	var end_y := clampf(rect.end.y, y, float(height))
	return Rect2(Vector2(x, y), Vector2(end_x - x, end_y - y))


func _connect_button_traces(node: Node, scene_root: Node) -> void:
	if node is BaseButton:
		var button := node as BaseButton
		var node_path := _node_path(scene_root, button)
		var action := str(button.get_meta("action", "")).strip_edges()
		var text_label := _text_label(button)
		button.button_down.connect(_on_button_signal.bind(node_path, "button_down", action, text_label))
		button.button_up.connect(_on_button_signal.bind(node_path, "button_up", action, text_label))
		button.pressed.connect(_on_button_signal.bind(node_path, "pressed", action, text_label))
	for child in node.get_children():
		_connect_button_traces(child, scene_root)


func _on_button_signal(node_path: String, signal_name: String, action: String, text_label: String) -> void:
	_trace.append({
		"kind": "button_signal",
		"signal": signal_name,
		"node_path": node_path,
		"action": action,
		"text_label": text_label,
		"handler_guess": _handler_guess(action),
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


func _build_input_trace(before_hitbox: Dictionary, after_hitbox: Dictionary) -> Dictionary:
	var signals := []
	for entry in _trace:
		if entry is Dictionary and str((entry as Dictionary).get("kind", "")) == "button_signal":
			signals.append(entry)
	var pressed := _last_pressed_signal(signals)
	var action := str(pressed.get("action", "")).strip_edges()
	return {
		"version": 1,
		"gesture": _gesture,
		"event_kind": _event_kind,
		"tap_coordinate": _vector_to_json(_start),
		"end_coordinate": _vector_to_json(_end),
		"receiver_before": before_hitbox.get("likely_receiver", {}),
		"receiver_after": after_hitbox.get("likely_receiver", {}),
		"nodes_under_tap_before": before_hitbox.get("controls_at_point", []),
		"nodes_under_tap_after": after_hitbox.get("controls_at_point", []),
		"action_fired": action,
		"button_signal_count": signals.size(),
		"button_signals": signals,
		"handler_called": _handler_guess(action),
		"raw_trace": _trace,
		"before_hitbox": before_hitbox,
		"after_hitbox": after_hitbox,
	}


func _last_pressed_signal(signals: Array) -> Dictionary:
	for index in range(signals.size() - 1, -1, -1):
		var entry := signals[index] as Dictionary
		if str(entry.get("signal", "")) == "pressed":
			return entry
	return signals[signals.size() - 1] as Dictionary if not signals.is_empty() else {}


func _handler_guess(action: String) -> String:
	var clean := action.strip_edges()
	if clean == "":
		return ""
	if clean.begins_with("ui:"):
		return "_handle_ui_action(%s)" % clean
	if clean.begins_with("scene:"):
		return "_open_scene(%s)" % clean.trim_prefix("scene:")
	return "registered_button_action(%s)" % clean


func _build_state_snapshot(scene: Node) -> Dictionary:
	var game_state := root.get_node_or_null("GameState")
	var state_snapshot := StateFixtureForge.build_fixture_snapshot(game_state) if game_state != null else {}
	return {
		"version": 1,
		"screen_id": _screen,
		"target_id": _target,
		"scene_state": _scene_state(scene),
		"active_popups": _active_popup_nodes(scene, scene),
		"game_state": state_snapshot,
	}


func _scene_state(scene: Node) -> Dictionary:
	if scene == null:
		return {}
	var keys := [
		"_current_screen",
		"_previous_screen",
		"_cards_page",
		"_card_browser_mode",
		"_sell_mode",
		"_sell_selected_ids",
		"_selected_party_slot",
		"_equipment_sell_mode",
		"_equipment_selected_uids",
		"_selected_equipment_uid",
		"_selected_popup_card_id",
		"_selected_popup_slot",
		"_summon_tab",
		"_mission_board_tab",
		"_notice_detail_id",
	]
	var result := {}
	for key in keys:
		var value: Variant = scene.get(key)
		if value == null:
			continue
		result[key.trim_prefix("_")] = _json_safe(value)
	return result


func _active_popup_nodes(node: Node, scene_root: Node) -> Array:
	var results: Array = []
	_collect_active_popup_nodes(node, scene_root, results)
	return results


func _collect_active_popup_nodes(node: Node, scene_root: Node, results: Array) -> void:
	if node == null:
		return
	if node is CanvasItem and (node as CanvasItem).is_visible_in_tree():
		var name := str(node.name).to_lower()
		if name.contains("popup") or name.contains("overlay"):
			results.append(_node_basic_metadata(node, scene_root))
	for child in node.get_children():
		_collect_active_popup_nodes(child, scene_root, results)


func _visible_control_metadata(node: Node, scene_root: Node) -> Array:
	var entries: Array = []
	_collect_visible_control_metadata(node, scene_root, entries, 0)
	return entries


func _collect_visible_control_metadata(node: Node, scene_root: Node, entries: Array, depth: int) -> void:
	if node == null or _visible_control_count >= MAX_VISIBLE_CONTROLS:
		return
	if node is Control:
		var control := node as Control
		if control.is_visible_in_tree():
			entries.append(_control_metadata(control, scene_root, depth))
			_visible_control_count += 1
	for child in node.get_children():
		_collect_visible_control_metadata(child, scene_root, entries, depth + 1)


func _control_metadata(control: Control, scene_root: Node, depth: int) -> Dictionary:
	var entry := _node_basic_metadata(control, scene_root)
	var rect := control.get_global_rect()
	entry["depth"] = depth
	entry["rect"] = _rect_to_json(rect)
	entry["global_position"] = _vector_to_json(rect.position)
	entry["size"] = _vector_to_json(rect.size)
	entry["custom_minimum_size"] = _vector_to_json(control.custom_minimum_size)
	entry["mouse_filter"] = control.mouse_filter
	entry["mouse_filter_name"] = RecorderCore.mouse_filter_name(control.mouse_filter)
	entry["focus_mode"] = control.focus_mode
	entry["clip_contents"] = control.clip_contents
	entry["action"] = str(control.get_meta("action", ""))
	entry["sound_kind"] = str(control.get_meta("sound_kind", ""))
	entry["disabled"] = bool((control as BaseButton).disabled) if control is BaseButton else false
	entry["visible"] = control.visible
	entry["visible_in_tree"] = control.is_visible_in_tree()
	entry["text_label"] = _text_label(control)
	return entry


func _node_basic_metadata(node: Node, scene_root: Node) -> Dictionary:
	var entry := {
		"name": str(node.name),
		"class": node.get_class(),
		"node_path": _node_path(scene_root, node),
		"absolute_path": str(node.get_path()),
		"parent_path": str(node.get_parent().get_path()) if node.get_parent() != null else "",
		"owner_path": str(node.owner.get_path()) if node.owner != null else "",
		"scene_owned": node == scene_root or node.owner == scene_root,
		"script_path": _script_path(node),
		"groups": node.get_groups(),
		"canvas_layer": _canvas_layer_for_node(node),
	}
	if node is CanvasItem:
		var item := node as CanvasItem
		entry["z_index"] = item.z_index
		entry["z_as_relative"] = item.z_as_relative
		entry["visible_in_tree"] = item.is_visible_in_tree()
	return entry


func _node_tree(node: Node, scene_root: Node, depth: int) -> Dictionary:
	_node_count += 1
	var entry := _node_basic_metadata(node, scene_root)
	entry["depth"] = depth
	var children: Array = []
	entry["children"] = children
	if depth >= MAX_NODE_DEPTH or _node_count >= MAX_NODE_COUNT:
		entry["truncated"] = true
		return entry
	for child in node.get_children():
		children.append(_node_tree(child, scene_root, depth + 1))
	return entry


func _asset_provenance(node: Node, scene_root: Node) -> Array:
	var entries: Array = []
	_collect_asset_provenance(node, scene_root, entries)
	return entries


func _collect_asset_provenance(node: Node, scene_root: Node, entries: Array) -> void:
	if node == null or _provenance_count >= MAX_PROVENANCE_ITEMS:
		return
	if node is CanvasItem and not (node as CanvasItem).is_visible_in_tree():
		return
	var node_entry := _node_basic_metadata(node, scene_root)
	var textures := _node_textures(node)
	for texture_entry in textures:
		if _provenance_count >= MAX_PROVENANCE_ITEMS:
			break
		var merged := node_entry.duplicate(true)
		for key in (texture_entry as Dictionary).keys():
			merged[key] = (texture_entry as Dictionary)[key]
		entries.append(merged)
		_provenance_count += 1
	for child in node.get_children():
		_collect_asset_provenance(child, scene_root, entries)


func _node_textures(node: Node) -> Array:
	var textures: Array = []
	if node is TextureRect:
		textures.append(_texture_summary((node as TextureRect).texture, "texture"))
	elif node is Sprite2D:
		textures.append(_texture_summary((node as Sprite2D).texture, "texture"))
	elif node is TextureButton:
		var button := node as TextureButton
		textures.append(_texture_summary(button.texture_normal, "texture_normal"))
		textures.append(_texture_summary(button.texture_pressed, "texture_pressed"))
		textures.append(_texture_summary(button.texture_hover, "texture_hover"))
		textures.append(_texture_summary(button.texture_disabled, "texture_disabled"))
	elif node is Button:
		textures.append(_texture_summary((node as Button).icon, "icon"))
	var filtered: Array = []
	for entry in textures:
		if entry is Dictionary and not (entry as Dictionary).is_empty():
			filtered.append(entry)
	return filtered


func _texture_summary(texture: Texture2D, slot: String) -> Dictionary:
	if texture == null:
		return {}
	var summary := {
		"texture_slot": slot,
		"texture_class": texture.get_class(),
		"resource_path": texture.resource_path,
		"texture_size": _vector_to_json(texture.get_size()),
	}
	if texture is AtlasTexture:
		var atlas_texture := texture as AtlasTexture
		var atlas := atlas_texture.atlas
		summary["atlas_path"] = atlas.resource_path if atlas != null else ""
		summary["atlas_region"] = _rect_to_json(atlas_texture.region)
	return summary


func _text_label(node: Node) -> String:
	var value := ""
	if node is Button:
		value = (node as Button).text
	elif node is Label:
		value = (node as Label).text
	elif node is RichTextLabel:
		value = (node as RichTextLabel).text
	elif node is LineEdit:
		value = "<line-edit text redacted>"
	elif node is TextureButton:
		value = _child_label_text(node)
	value = value.replace("\n", " ").replace("\r", " ").strip_edges()
	return _ellipsize(value, 120)


func _child_label_text(node: Node) -> String:
	for child in node.get_children():
		if child is Label:
			return (child as Label).text
	return ""


func _script_path(node: Node) -> String:
	var script_resource: Variant = node.get_script()
	if script_resource is Resource:
		return (script_resource as Resource).resource_path
	return ""


func _canvas_layer_for_node(node: Node) -> int:
	var current := node
	while current != null:
		if current is CanvasLayer:
			return (current as CanvasLayer).layer
		current = current.get_parent()
	return 0


func _json_safe(value: Variant) -> Variant:
	match typeof(value):
		TYPE_VECTOR2:
			return _vector_to_json(value)
		TYPE_VECTOR2I:
			return {"x": (value as Vector2i).x, "y": (value as Vector2i).y}
		TYPE_RECT2:
			return _rect_to_json(value)
		TYPE_DICTIONARY:
			var result := {}
			for key in (value as Dictionary).keys():
				result[str(key)] = _json_safe((value as Dictionary)[key])
			return result
		TYPE_ARRAY:
			var result_array := []
			for entry in value as Array:
				result_array.append(_json_safe(entry))
			return result_array
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING:
			return value
	return str(value)


func _root_artifact_paths(output_dir: String) -> Dictionary:
	return {
		"screenshot": ProjectSettings.globalize_path(_path_join(output_dir, "screenshot.png")),
		"screenshot_hitboxes": ProjectSettings.globalize_path(_path_join(output_dir, "screenshot_hitboxes.png")),
		"nodes": ProjectSettings.globalize_path(_path_join(output_dir, "nodes.json")),
		"node_tree": ProjectSettings.globalize_path(_path_join(output_dir, "node_tree.json")),
		"input_trace": ProjectSettings.globalize_path(_path_join(output_dir, "input_trace.json")),
		"game_state_snapshot": ProjectSettings.globalize_path(_path_join(output_dir, "game_state_snapshot.json")),
		"asset_provenance": ProjectSettings.globalize_path(_path_join(output_dir, "asset_provenance.json")),
		"notes": ProjectSettings.globalize_path(_path_join(output_dir, "notes.md")),
	}


func _render_notes(manifest: Dictionary, input_trace: Dictionary) -> String:
	var lines := PackedStringArray()
	lines.append("# Menu Evidence Bundle")
	lines.append("")
	lines.append("- Screen: `%s`" % _screen)
	lines.append("- Target: `%s`" % _target)
	lines.append("- Gesture: `%s` via `%s`" % [_gesture, _event_kind])
	lines.append("- Tap coordinate: `%s`" % str(input_trace.get("tap_coordinate", {})))
	lines.append("- Action fired: `%s`" % str(input_trace.get("action_fired", "")))
	lines.append("- Handler guess: `%s`" % str(input_trace.get("handler_called", "")))
	lines.append("- Output: `%s`" % str(manifest.get("output_dir", "")))
	lines.append("")
	lines.append("## Root Files")
	lines.append("")
	var root_artifacts: Dictionary = manifest.get("root_artifacts", {})
	for key in root_artifacts.keys():
		lines.append("- `%s`: `%s`" % [str(key), str(root_artifacts[key])])
	lines.append("")
	lines.append("## Phases")
	lines.append("")
	var phases: Array = manifest.get("phases", [])
	for phase in phases:
		if not (phase is Dictionary) or (phase as Dictionary).is_empty():
			continue
		lines.append("- `%s`: controls `%d`, issues `%d`, visible controls `%d`, assets `%d`" % [
			str((phase as Dictionary).get("phase", "")),
			int((phase as Dictionary).get("control_count", 0)),
			int((phase as Dictionary).get("issue_count", 0)),
			int((phase as Dictionary).get("visible_control_count", 0)),
			int((phase as Dictionary).get("provenance_count", 0)),
		])
	return "\n".join(lines) + "\n"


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
	if scene.is_inside_tree():
		scene.queue_free()
		await _settle_frames(2)
		return
	scene.free()


func _cleanup_created_game_state() -> void:
	if not is_instance_valid(_created_game_state):
		return
	var parent := _created_game_state.get_parent()
	if parent != null:
		parent.remove_child(_created_game_state)
	_created_game_state.free()
	_created_game_state = null


func _save_image(image: Image, path: String, artifacts: Dictionary, key: String) -> void:
	if image == null:
		return
	var error := image.save_png(path)
	if error == OK:
		artifacts[key] = ProjectSettings.globalize_path(path)
	else:
		artifacts["%s_error" % key] = error_string(error)


func _write_json_file(path: String, payload: Dictionary) -> bool:
	if not _ensure_directory(path.get_base_dir()):
		return false
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true


func _write_text_file(path: String, text: String) -> bool:
	if not _ensure_directory(path.get_base_dir()):
		return false
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.close()
	return true


func _ensure_directory(path: String) -> bool:
	var error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	return error == OK or error == ERR_ALREADY_EXISTS


func _normalize_path(path: String) -> String:
	if path.begins_with("res://") or path.begins_with("user://"):
		return path
	return ProjectSettings.localize_path(path)


func _path_join(base: String, child: String) -> String:
	if base.ends_with("/") or base.ends_with("\\"):
		return "%s%s" % [base, child]
	return "%s/%s" % [base, child]


func _node_path(scene_root: Node, node: Node) -> String:
	if scene_root == null or node == null:
		return ""
	if node == scene_root:
		return "."
	return str(scene_root.get_path_to(node))


func _vector_to_json(value: Vector2) -> Dictionary:
	return {"x": value.x, "y": value.y}


func _vector_from_json(value: Variant) -> Vector2:
	if value is Dictionary:
		var dictionary := value as Dictionary
		return Vector2(float(dictionary.get("x", 0.0)), float(dictionary.get("y", 0.0)))
	return Vector2.ZERO


func _rect_to_json(rect: Rect2) -> Dictionary:
	return {"x": rect.position.x, "y": rect.position.y, "w": rect.size.x, "h": rect.size.y}


func _rect_from_json(value: Variant) -> Rect2:
	if not (value is Dictionary):
		return Rect2()
	var dictionary := value as Dictionary
	return Rect2(
		Vector2(float(dictionary.get("x", 0.0)), float(dictionary.get("y", 0.0))),
		Vector2(float(dictionary.get("w", 0.0)), float(dictionary.get("h", 0.0)))
	)


func _ellipsize(value: String, max_length: int) -> String:
	if value.length() <= max_length:
		return value
	return value.substr(0, maxi(max_length - 3, 0)) + "..."


func _sanitize_file_part(value: String) -> String:
	var safe := value.strip_edges().to_lower()
	for character in [":", "\\", "/", " ", "\t", "\r", "\n", "{", "}", "[", "]", "(", ")", "\"", "'"]:
		safe = safe.replace(character, "_")
	while safe.contains("__"):
		safe = safe.replace("__", "_")
	safe = safe.strip_edges()
	while safe.begins_with("_"):
		safe = safe.substr(1)
	while safe.ends_with("_"):
		safe = safe.substr(0, safe.length() - 1)
	return safe if safe != "" else "target"


func _fail(message: String) -> void:
	push_error(message)
	print("MENU_EVIDENCE_BUNDLE_FAIL %s" % message)
	_cleanup_created_game_state()
	quit(1)
