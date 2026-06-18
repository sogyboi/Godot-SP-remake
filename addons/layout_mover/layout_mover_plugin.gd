@tool
extends EditorPlugin

const LayoutMoverCore := preload("res://addons/layout_mover/layout_mover_core.gd")

const PANEL_TITLE := "Layout Mover"
const HOVER_COLOR := Color(0.2, 0.8, 1.0, 0.75)
const ACTIVE_COLOR := Color(1.0, 0.78, 0.2, 0.95)
const PARENT_COLOR := Color(0.5, 1.0, 0.45, 0.6)

var plugin_view: Control
var mode_toggle: CheckBox
var status_label: Label
var active_label: Label
var geometry_label: Label
var candidate_list: ItemList
var warning_text: RichTextLabel

var active_node: Node
var hover_candidates: Array = []
var picked_candidates: Array = []
var picked_index := -1
var last_pick_point := Vector2.INF


func _enter_tree() -> void:
	set_process_shortcut_input(true)
	set_force_draw_over_forwarding_enabled()
	_build_panel()
	add_control_to_bottom_panel(plugin_view, PANEL_TITLE)
	_set_status("Toggle Pick/Nudge Mode, then click a visible scene-owned UI node or sprite.")


func _exit_tree() -> void:
	set_process_shortcut_input(false)
	if plugin_view != null:
		remove_control_from_bottom_panel(plugin_view)
		plugin_view.queue_free()
		plugin_view = null
	active_node = null
	hover_candidates.clear()
	picked_candidates.clear()


func _handles(object: Object) -> bool:
	return object is Node


func _forward_canvas_gui_input(event: InputEvent) -> bool:
	if mode_toggle == null or not mode_toggle.button_pressed:
		return false
	if _is_text_input_focused():
		return false

	if event is InputEventMouseMotion:
		_update_hover_candidates((event as InputEventMouseMotion).position)
		update_overlays()
		return false

	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			_pick_at_viewport_position(mouse_event.position)
			return true

	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.is_echo() and LayoutMoverCore.is_arrow_key(key_event.keycode):
			return _handle_arrow_key(key_event)

	return false


func _forward_canvas_draw_over_viewport(viewport_control: Control) -> void:
	_draw_candidates(viewport_control, hover_candidates, HOVER_COLOR)
	if is_instance_valid(active_node):
		var active_rect: Rect2 = LayoutMoverCore.rect_for_node(active_node)
		_draw_rect(viewport_control, active_rect, ACTIVE_COLOR, 3.0)


func _forward_canvas_force_draw_over_viewport(viewport_control: Control) -> void:
	_forward_canvas_draw_over_viewport(viewport_control)


func _build_panel() -> void:
	plugin_view = VBoxContainer.new()
	plugin_view.custom_minimum_size = Vector2(0, 260)
	plugin_view.add_theme_constant_override("separation", 6)

	var toolbar := HBoxContainer.new()
	toolbar.add_theme_constant_override("separation", 8)
	plugin_view.add_child(toolbar)

	mode_toggle = CheckBox.new()
	mode_toggle.text = "Pick/Nudge Mode"
	mode_toggle.toggled.connect(_on_mode_toggled)
	toolbar.add_child(mode_toggle)

	var bake_button := Button.new()
	bake_button.text = "Bake Current Scene Overrides"
	bake_button.pressed.connect(_bake_current_scene_overrides)
	toolbar.add_child(bake_button)

	var help_label := Label.new()
	help_label.text = "Arrows move 1px, Shift 10px, Ctrl+Shift 50px. Alt+Arrows resize active node."
	help_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar.add_child(help_label)

	status_label = Label.new()
	status_label.text = ""
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	plugin_view.add_child(status_label)

	var main_row := HBoxContainer.new()
	main_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_row.add_theme_constant_override("separation", 8)
	plugin_view.add_child(main_row)

	var left_panel := VBoxContainer.new()
	left_panel.custom_minimum_size = Vector2(420, 0)
	left_panel.add_theme_constant_override("separation", 4)
	main_row.add_child(left_panel)

	active_label = Label.new()
	active_label.text = "Active: <none>"
	active_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	left_panel.add_child(active_label)

	geometry_label = Label.new()
	geometry_label.text = "Geometry: -"
	left_panel.add_child(geometry_label)

	candidate_list = ItemList.new()
	candidate_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	candidate_list.allow_reselect = true
	candidate_list.item_selected.connect(_on_candidate_selected)
	left_panel.add_child(candidate_list)

	warning_text = RichTextLabel.new()
	warning_text.bbcode_enabled = true
	warning_text.fit_content = false
	warning_text.custom_minimum_size = Vector2(420, 0)
	warning_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	warning_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_row.add_child(warning_text)


func _on_mode_toggled(enabled: bool) -> void:
	if enabled:
		make_bottom_panel_item_visible(plugin_view)
		_set_status("Pick mode active. Click visible scene-owned UI/art nodes in the 2D viewport.")
	else:
		hover_candidates.clear()
		update_overlays()
		_set_status("Pick mode off.")


func _update_hover_candidates(viewport_position: Vector2) -> void:
	var scene_root := get_editor_interface().get_edited_scene_root()
	if scene_root == null:
		hover_candidates.clear()
		return
	var canvas_point := _viewport_to_canvas_point(viewport_position)
	var result: Dictionary = LayoutMoverCore.collect_pick_candidates(scene_root, canvas_point, true)
	hover_candidates = result.get("candidates", [])


func _pick_at_viewport_position(viewport_position: Vector2) -> void:
	var scene_root := get_editor_interface().get_edited_scene_root()
	if scene_root == null:
		_set_status("Open a scene before picking.")
		return

	var canvas_point := _viewport_to_canvas_point(viewport_position)
	var result: Dictionary = LayoutMoverCore.collect_pick_candidates(scene_root, canvas_point, true)
	picked_candidates = result.get("candidates", [])
	var blocked: Array = result.get("blocked", [])
	hover_candidates = picked_candidates

	if picked_candidates.is_empty():
		active_node = null
		picked_index = -1
		_refresh_panel(blocked)
		_set_status("No visible scene-owned movable node under cursor.")
		update_overlays()
		return

	if canvas_point.distance_to(last_pick_point) <= 2.0:
		picked_index = (picked_index + 1) % picked_candidates.size()
	else:
		picked_index = 0
	last_pick_point = canvas_point
	_select_candidate(picked_index, blocked)
	update_overlays()


func _select_candidate(index: int, blocked: Array = []) -> void:
	if index < 0 or index >= picked_candidates.size():
		return
	var candidate: Dictionary = picked_candidates[index]
	var node := candidate.get("node", null) as Node
	if node == null:
		return
	active_node = node
	picked_index = index
	var selection := get_editor_interface().get_selection()
	selection.clear()
	selection.add_node(node)
	get_editor_interface().edit_node(node)
	_refresh_panel(blocked)
	_set_status("Selected %s." % LayoutMoverCore.describe_node(node, get_editor_interface().get_edited_scene_root()))


func _on_candidate_selected(index: int) -> void:
	_select_candidate(index)
	update_overlays()


func _handle_arrow_key(key_event: InputEventKey) -> bool:
	if not is_instance_valid(active_node):
		_set_status("Pick a node before nudging.")
		return true

	var step := LayoutMoverCore.step_for_modifiers(key_event.shift_pressed, key_event.ctrl_pressed)
	var delta := LayoutMoverCore.vector_for_keycode(key_event.keycode, step)
	if delta == Vector2.ZERO:
		return false

	if key_event.alt_pressed:
		_resize_active(delta)
	else:
		_move_selected(delta)
	return true


func _move_selected(delta: Vector2) -> void:
	var scene_root := get_editor_interface().get_edited_scene_root()
	var selected_nodes := get_editor_interface().get_selection().get_selected_nodes()
	var movable_nodes: Array[Node] = []
	for selected in selected_nodes:
		if selected is Node and LayoutMoverCore.is_pickable(selected, scene_root):
			movable_nodes.append(selected)
	if movable_nodes.is_empty() and LayoutMoverCore.is_pickable(active_node, scene_root):
		movable_nodes.append(active_node)
	if movable_nodes.is_empty():
		_set_status("No selected scene-owned movable nodes.")
		return

	var undo_redo := get_undo_redo()
	undo_redo.create_action("Layout Mover: Nudge %d node(s)" % movable_nodes.size())
	for node in movable_nodes:
		var old_position: Vector2 = LayoutMoverCore.current_position(node)
		var new_position := old_position + delta
		undo_redo.add_do_property(node, "position", new_position)
		undo_redo.add_undo_property(node, "position", old_position)
	undo_redo.commit_action()
	get_editor_interface().mark_scene_as_unsaved()
	_refresh_panel()
	update_overlays()
	_set_status("Moved %d node(s) by %s." % [movable_nodes.size(), str(delta)])


func _resize_active(delta: Vector2) -> void:
	if not is_instance_valid(active_node):
		return
	if not LayoutMoverCore.is_resizable_node(active_node):
		_set_status("Resize is supported for Control/Button/TextureRect and Sprite2D nodes only.")
		return

	var undo_redo := get_undo_redo()
	undo_redo.create_action("Layout Mover: Resize %s" % active_node.name)
	if active_node is Control:
		var control := active_node as Control
		var old_size := control.size
		var new_size: Vector2 = LayoutMoverCore.resized_control_size(control, delta)
		undo_redo.add_do_property(control, "size", new_size)
		undo_redo.add_undo_property(control, "size", old_size)
		if LayoutMoverCore.custom_minimum_size_should_follow(control):
			undo_redo.add_do_property(control, "custom_minimum_size", new_size)
			undo_redo.add_undo_property(control, "custom_minimum_size", control.custom_minimum_size)
	elif active_node is Sprite2D:
		var sprite := active_node as Sprite2D
		var old_scale := sprite.scale
		var new_scale: Vector2 = LayoutMoverCore.resized_sprite_scale(sprite, delta)
		undo_redo.add_do_property(sprite, "scale", new_scale)
		undo_redo.add_undo_property(sprite, "scale", old_scale)
	undo_redo.commit_action()
	get_editor_interface().mark_scene_as_unsaved()
	_refresh_panel()
	update_overlays()
	_set_status("Resized active node by %s." % str(delta))


func _bake_current_scene_overrides() -> void:
	var scene_root := get_editor_interface().get_edited_scene_root()
	if scene_root == null:
		_set_status("Open a scene before baking runtime layout overrides.")
		return
	var override_data := _load_runtime_override_data()
	var scenes := override_data.get("scenes", {}) as Dictionary
	var scene_path := LayoutMoverCore.scene_path_for_root(scene_root)
	if not scenes.has(scene_path):
		_set_status("No runtime layout overrides found for %s." % scene_path)
		return
	var scene_entries := scenes.get(scene_path, {}) as Dictionary
	if scene_entries.is_empty():
		_set_status("Runtime layout override entry for %s is empty." % scene_path)
		return

	var undo_redo := get_undo_redo()
	undo_redo.create_action("Layout Mover: Bake Runtime Overrides")
	var changed := 0
	var missing := 0
	for node_key_variant in scene_entries.keys():
		var node_key := str(node_key_variant)
		var node := scene_root if node_key == "." else scene_root.get_node_or_null(NodePath(node_key))
		if node == null:
			missing += 1
			continue
		var entry := scene_entries[node_key] as Dictionary
		for change in LayoutMoverCore.property_changes_for_override_entry(node, entry):
			var property_name := str(change.get("property", ""))
			if property_name == "":
				continue
			var new_value: Variant = change.get("value")
			var old_value: Variant = node.get(property_name)
			undo_redo.add_do_property(node, property_name, new_value)
			undo_redo.add_undo_property(node, property_name, old_value)
			changed += 1
	if changed == 0:
		undo_redo.commit_action()
		_set_status("No bakeable runtime layout properties found%s." % ("; %d missing path(s)" % missing if missing > 0 else ""))
		return
	undo_redo.commit_action()
	get_editor_interface().mark_scene_as_unsaved()
	_refresh_panel()
	update_overlays()
	_set_status("Baked %d runtime layout propert%s into %s%s. Save the scene manually when ready." % [
		changed,
		"y" if changed == 1 else "ies",
		scene_path,
		"; %d missing path(s)" % missing if missing > 0 else "",
	])


func _load_runtime_override_data() -> Dictionary:
	var path := ""
	if FileAccess.file_exists(LayoutMoverCore.PRIMARY_OVERRIDE_PATH):
		path = LayoutMoverCore.PRIMARY_OVERRIDE_PATH
	elif FileAccess.file_exists(LayoutMoverCore.FALLBACK_OVERRIDE_PATH):
		path = LayoutMoverCore.FALLBACK_OVERRIDE_PATH
	if path == "":
		return {"version": 1, "scenes": {}}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		var data := parsed as Dictionary
		if not data.has("scenes") or not (data.get("scenes") is Dictionary):
			data["scenes"] = {}
		return data
	return {"version": 1, "scenes": {}}


func _refresh_panel(blocked: Array = []) -> void:
	var scene_root := get_editor_interface().get_edited_scene_root()
	candidate_list.clear()
	for index in range(picked_candidates.size()):
		var candidate: Dictionary = picked_candidates[index]
		var node := candidate.get("node", null) as Node
		if node == null:
			continue
		var prefix := "* " if index == picked_index else "  "
		var kind := str(candidate.get("kind", "direct"))
		candidate_list.add_item("%s[%s] %s" % [prefix, kind, LayoutMoverCore.describe_node(node, scene_root)])
		candidate_list.set_item_metadata(candidate_list.item_count - 1, node)
	if picked_index >= 0 and picked_index < candidate_list.item_count:
		candidate_list.select(picked_index)

	if is_instance_valid(active_node):
		active_label.text = "Active: %s" % LayoutMoverCore.describe_node(active_node, scene_root)
		geometry_label.text = "Position: %s    Size: %s" % [
			str(LayoutMoverCore.current_position(active_node)),
			str(LayoutMoverCore.current_size(active_node)),
		]
	else:
		active_label.text = "Active: <none>"
		geometry_label.text = "Geometry: -"

	_refresh_warning_text(blocked)


func _refresh_warning_text(blocked: Array = []) -> void:
	var scene_root := get_editor_interface().get_edited_scene_root()
	var lines: Array[String] = []
	if is_instance_valid(active_node):
		for warning in LayoutMoverCore.layout_warnings_for_node(active_node, scene_root):
			lines.append("[color=yellow]- %s[/color]" % warning)
		for hit in _scan_runtime_script_hits(active_node, scene_root):
			lines.append("[color=orange]- %s:%d[/color] %s\n  %s" % [
				str(hit.get("path", "")),
				int(hit.get("line", 0)),
				str(hit.get("text", "")),
				str(hit.get("suggestion", "")),
			])
	for blocked_hit in blocked:
		var blocked_node := blocked_hit.get("node", null) as Node
		if blocked_node != null:
			lines.append("[color=gray]- Skipped %s: %s.[/color]" % [
				LayoutMoverCore.describe_node(blocked_node, scene_root),
				str(blocked_hit.get("reason", "")),
			])
	if lines.is_empty():
		lines.append("[color=gray]No layout warnings for the active node.[/color]")
	warning_text.text = "\n".join(lines)


func _scan_runtime_script_hits(node: Node, scene_root: Node) -> Array[Dictionary]:
	var hits: Array[Dictionary] = []
	if node == null:
		return hits
	var needles: Array[String] = LayoutMoverCore.script_scan_needles_for_node(node, scene_root)
	if needles.is_empty():
		return hits
	var paths := _script_paths_for_node(node, scene_root)
	for script_path in paths:
		if hits.size() >= 8:
			break
		var text := FileAccess.get_file_as_string(script_path)
		var script_hits: Array[Dictionary] = LayoutMoverCore.scan_script_text(script_path, text, needles, 8 - hits.size())
		hits.append_array(script_hits)
	return hits


func _script_paths_for_node(node: Node, scene_root: Node) -> Array[String]:
	var paths: Array[String] = []
	var current := node
	while current != null:
		var script := current.get_script()
		if script is Script:
			var path := (script as Script).resource_path
			if path != "" and not paths.has(path):
				paths.append(path)
		if current == scene_root:
			break
		current = current.get_parent()
	if scene_root != null and paths.is_empty():
		var scene_name := str(scene_root.scene_file_path.get_file().get_basename()).to_snake_case()
		var fallback := "res://scripts/%s.gd" % scene_name
		if FileAccess.file_exists(fallback):
			paths.append(fallback)
	return paths


func _viewport_to_canvas_point(viewport_position: Vector2) -> Vector2:
	var viewport := get_editor_interface().get_editor_viewport_2d()
	if viewport == null:
		return viewport_position
	return viewport.global_canvas_transform.affine_inverse() * viewport_position


func _canvas_to_viewport_point(canvas_point: Vector2) -> Vector2:
	var viewport := get_editor_interface().get_editor_viewport_2d()
	if viewport == null:
		return canvas_point
	return viewport.global_canvas_transform * canvas_point


func _draw_candidates(viewport_control: Control, candidates: Array, color: Color) -> void:
	var drawn := 0
	for candidate in candidates:
		if drawn >= 8:
			break
		var rect: Rect2 = candidate.get("rect", Rect2())
		var draw_color := PARENT_COLOR if str(candidate.get("kind", "")) == "parent" else color
		_draw_rect(viewport_control, rect, draw_color, 1.5)
		drawn += 1


func _draw_rect(viewport_control: Control, canvas_rect: Rect2, color: Color, width: float) -> void:
	if viewport_control == null or not canvas_rect.has_area():
		return
	var top_left := _canvas_to_viewport_point(canvas_rect.position)
	var bottom_right := _canvas_to_viewport_point(canvas_rect.end)
	var draw_rect := Rect2(top_left, bottom_right - top_left).abs()
	viewport_control.draw_rect(draw_rect, color, false, width)


func _set_status(text: String) -> void:
	if status_label != null:
		status_label.text = text


func _is_text_input_focused() -> bool:
	var focus_owner := get_editor_interface().get_base_control().get_viewport().gui_get_focus_owner()
	return focus_owner is LineEdit or focus_owner is TextEdit
