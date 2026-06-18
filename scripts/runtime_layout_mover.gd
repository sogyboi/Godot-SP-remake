extends CanvasLayer

const LayoutMoverCore := preload("res://addons/layout_mover/layout_mover_core.gd")

const APPLY_RETRY_FRAMES := 12
const MAX_DRAWN_CANDIDATES := 9
const PANEL_HEIGHT := 310.0
const ACTIVE_STYLE_COLOR := Color(1.0, 0.78, 0.2, 0.95)
const CANDIDATE_STYLE_COLOR := Color(0.2, 0.8, 1.0, 0.75)
const PARENT_STYLE_COLOR := Color(0.5, 1.0, 0.45, 0.75)
const TAG_TEXT_COLOR := Color(1.0, 1.0, 1.0, 0.98)
const TAG_MARGIN := 6.0

var _overlay_root: Control
var _pick_surface: Control
var _panel: PanelContainer
var _status_label: Label
var _active_label: Label
var _geometry_label: Label
var _candidate_list: ItemList
var _warning_text: RichTextLabel
var _dirty_label: Label
var _candidate_rects: Array[Panel] = []
var _candidate_tags: Array[PanelContainer] = []
var _candidate_tag_labels: Array[Label] = []
var _active_rect: Panel

var _mode_enabled := false
var _active_node: Node
var _active_scene_root: Node
var _hover_candidates: Array = []
var _picked_candidates: Array = []
var _picked_index := -1
var _last_pick_point := Vector2.INF
var _selected_nodes: Array[Node] = []
var _candidate_stack_frozen := false
var _panel_visible := true

var _dragging := false
var _drag_start_mouse := Vector2.ZERO
var _drag_start_positions := {}

var _override_data: Dictionary = {}
var _original_entries: Dictionary = {}
var _dirty := false
var _last_save_path := ""
var _last_current_scene: Node
var _apply_retries := 0
var _runtime_editing_available := false
var _has_runtime_overrides := false


func _ready() -> void:
	layer = 4096
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_overrides()
	_runtime_editing_available = _dev_enabled()
	set_process(_runtime_editing_available or _has_runtime_overrides)
	set_process_input(_runtime_editing_available)
	if _runtime_editing_available:
		_build_overlay()
		_set_mode(false)
	if (_runtime_editing_available or _has_runtime_overrides) and not get_tree().node_added.is_connected(_on_tree_node_added):
		get_tree().node_added.connect(_on_tree_node_added)
	_queue_apply_overrides()


func _process(_delta: float) -> void:
	var current_scene := get_tree().current_scene
	if current_scene != _last_current_scene:
		_last_current_scene = current_scene
		_queue_apply_overrides()
	if _apply_retries > 0 and not _mode_enabled:
		_apply_retries -= 1
		_apply_overrides_to_tree(false)
	if _mode_enabled:
		_update_selection_rects()


func _input(event: InputEvent) -> void:
	if not _runtime_editing_available:
		return
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if not key_event.pressed or key_event.is_echo():
			return
		if key_event.keycode == KEY_F5 and _dev_enabled():
			_set_mode(not _mode_enabled)
			get_viewport().set_input_as_handled()
			return
		if not _mode_enabled:
			return
		if key_event.keycode == KEY_TAB:
			_set_panel_visible(not _panel_visible)
			get_viewport().set_input_as_handled()
			return
		if key_event.keycode == KEY_ESCAPE:
			_clear_candidate_stack("Cleared selection. Move the mouse to preview candidates again.")
			get_viewport().set_input_as_handled()
			return
		var number_index := _number_key_to_candidate_index(key_event.keycode)
		if number_index >= 0 and _candidate_stack_frozen:
			_select_candidate(number_index, false)
			get_viewport().set_input_as_handled()
			return
		if LayoutMoverCore.is_arrow_key(key_event.keycode):
			_handle_arrow_key(key_event)
			get_viewport().set_input_as_handled()
			return
	if not _mode_enabled:
		return
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if _panel_visible and _panel_global_rect().has_point(motion.position):
			return
		_handle_pointer_motion(motion.position)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index != MOUSE_BUTTON_LEFT:
			return
		if _panel_visible and _panel_global_rect().has_point(mouse_event.position):
			return
		_handle_pointer_button(mouse_event.position, mouse_event.pressed, mouse_event.shift_pressed)
		get_viewport().set_input_as_handled()
		return


func _build_overlay() -> void:
	_overlay_root = Control.new()
	_overlay_root.name = "RuntimeLayoutMoverOverlay"
	_overlay_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay_root)

	_pick_surface = Control.new()
	_pick_surface.name = "PickSurface"
	_pick_surface.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pick_surface.mouse_filter = Control.MOUSE_FILTER_STOP
	_pick_surface.gui_input.connect(_on_pick_surface_gui_input)
	_overlay_root.add_child(_pick_surface)

	for index in range(MAX_DRAWN_CANDIDATES):
		var rect := _make_rect_panel("CandidateRect%d" % index, CANDIDATE_STYLE_COLOR, 1)
		_overlay_root.add_child(rect)
		_candidate_rects.append(rect)

	for index in range(MAX_DRAWN_CANDIDATES):
		var tag := _make_candidate_tag("CandidateTag%d" % index)
		_overlay_root.add_child(tag)
		_candidate_tags.append(tag)
		_candidate_tag_labels.append(tag.get_child(0) as Label)

	_active_rect = _make_rect_panel("ActiveRect", ACTIVE_STYLE_COLOR, 3)
	_overlay_root.add_child(_active_rect)

	_panel = PanelContainer.new()
	_panel.name = "RuntimeLayoutMoverPanel"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.anchor_left = 0.0
	_panel.anchor_right = 1.0
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = 8.0
	_panel.offset_right = -8.0
	_panel.offset_top = -PANEL_HEIGHT
	_panel.offset_bottom = -8.0
	_overlay_root.add_child(_panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	_panel.add_child(column)

	var toolbar := HBoxContainer.new()
	toolbar.add_theme_constant_override("separation", 6)
	column.add_child(toolbar)

	var title := Label.new()
	title.text = "Runtime Layout Mover"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar.add_child(title)

	var save_button := Button.new()
	save_button.text = "Save Overrides"
	save_button.pressed.connect(_save_overrides)
	toolbar.add_child(save_button)

	var reapply_button := Button.new()
	reapply_button.text = "Reapply"
	reapply_button.pressed.connect(func() -> void:
		_apply_overrides_to_tree(true)
		_refresh_panel()
	)
	toolbar.add_child(reapply_button)

	var reset_button := Button.new()
	reset_button.text = "Reset Selected"
	reset_button.pressed.connect(_reset_selected_override)
	toolbar.add_child(reset_button)

	var close_button := Button.new()
	close_button.text = "Close F5"
	close_button.pressed.connect(func() -> void:
		_set_mode(false)
	)
	toolbar.add_child(close_button)

	var hide_button := Button.new()
	hide_button.text = "Hide Tab"
	hide_button.pressed.connect(func() -> void:
		_set_panel_visible(false)
	)
	toolbar.add_child(hide_button)

	_status_label = Label.new()
	_status_label.text = ""
	_status_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(_status_label)

	_dirty_label = Label.new()
	_dirty_label.text = ""
	column.add_child(_dirty_label)

	var info_row := HBoxContainer.new()
	info_row.add_theme_constant_override("separation", 8)
	column.add_child(info_row)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(300.0, 0.0)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_row.add_child(left)

	_active_label = Label.new()
	_active_label.text = "Active: <none>"
	_active_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	left.add_child(_active_label)

	_geometry_label = Label.new()
	_geometry_label.text = "Geometry: -"
	left.add_child(_geometry_label)

	_candidate_list = ItemList.new()
	_candidate_list.custom_minimum_size = Vector2(300.0, 112.0)
	_candidate_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_candidate_list.allow_reselect = true
	_candidate_list.item_selected.connect(_on_candidate_selected)
	left.add_child(_candidate_list)

	_warning_text = RichTextLabel.new()
	_warning_text.bbcode_enabled = true
	_warning_text.custom_minimum_size = Vector2(280.0, 142.0)
	_warning_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_warning_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_row.add_child(_warning_text)


func _make_rect_panel(panel_name: String, color: Color, width: int) -> Panel:
	var panel := Panel.new()
	panel.name = panel_name
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(color.r, color.g, color.b, 0.06)
	style.border_color = color
	style.set_border_width_all(width)
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _make_candidate_tag(tag_name: String) -> PanelContainer:
	var tag := PanelContainer.new()
	tag.name = tag_name
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.visible = false
	tag.z_index = 20
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.07, 0.09, 0.88)
	style.border_color = CANDIDATE_STYLE_COLOR
	style.set_border_width_all(1)
	style.set_content_margin_all(5.0)
	style.corner_radius_top_left = 3
	style.corner_radius_top_right = 3
	style.corner_radius_bottom_left = 3
	style.corner_radius_bottom_right = 3
	tag.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", TAG_TEXT_COLOR)
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.custom_minimum_size = Vector2(0.0, 18.0)
	tag.add_child(label)
	return tag


func _set_mode(enabled: bool) -> void:
	_mode_enabled = enabled and _runtime_editing_available and _dev_enabled()
	if _overlay_root != null:
		_overlay_root.visible = _mode_enabled
	if _mode_enabled:
		_set_panel_visible(true)
		_set_status("Layout edit mode active (F5). Hover shows names; click freezes candidates; press 1-9 to choose, Esc clears.")
		_queue_apply_overrides()
	else:
		_dragging = false
		_hover_candidates.clear()
		_picked_candidates.clear()
		_selected_nodes.clear()
		_active_node = null
		_active_scene_root = null
		_picked_index = -1
		_candidate_stack_frozen = false
		_hide_selection_rects()
		_set_status("Layout edit mode off.")
	_refresh_panel()


func _on_pick_surface_gui_input(event: InputEvent) -> void:
	if not _mode_enabled:
		return
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		_handle_pointer_motion(motion.position)
		return
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index != MOUSE_BUTTON_LEFT:
			return
		_handle_pointer_button(mouse_event.position, mouse_event.pressed, mouse_event.shift_pressed)
		_pick_surface.accept_event()


func _handle_pointer_motion(viewport_position: Vector2) -> void:
	if _dragging:
		_drag_to(viewport_position)
		return
	if _candidate_stack_frozen:
		_update_selection_rects()
		return
	_update_hover_candidates(viewport_position)
	_update_selection_rects()


func _handle_pointer_button(viewport_position: Vector2, pressed: bool, additive: bool) -> void:
	if pressed:
		_pick_at_viewport_position(viewport_position, additive)
		_begin_drag(viewport_position)
	else:
		_dragging = false


func _update_hover_candidates(viewport_position: Vector2) -> void:
	var traversal_root := _traversal_root()
	if traversal_root == null:
		_hover_candidates.clear()
		return
	var result := LayoutMoverCore.collect_runtime_pick_candidates(traversal_root, viewport_position, true, _overlay_root)
	_hover_candidates = result.get("candidates", [])


func _pick_at_viewport_position(viewport_position: Vector2, additive: bool) -> void:
	var traversal_root := _traversal_root()
	if traversal_root == null:
		_set_status("No active scene is available.")
		return
	var result := LayoutMoverCore.collect_runtime_pick_candidates(traversal_root, viewport_position, true, _overlay_root)
	_picked_candidates = result.get("candidates", [])
	var blocked: Array = result.get("blocked", [])
	_hover_candidates = _picked_candidates
	if _picked_candidates.is_empty():
		_candidate_stack_frozen = false
		_last_pick_point = Vector2.INF
		if not additive:
			_active_node = null
			_active_scene_root = null
			_picked_index = -1
			_selected_nodes.clear()
		_refresh_panel(blocked)
		_update_selection_rects()
		_set_status("No visible movable node under cursor. Candidate stack cleared.")
		return
	_candidate_stack_frozen = true
	_picked_index = 0
	_last_pick_point = viewport_position
	_select_candidate(_picked_index, additive, blocked)


func _select_candidate(index: int, additive: bool = false, blocked: Array = []) -> void:
	if index < 0 or index >= _picked_candidates.size():
		return
	var candidate: Dictionary = _picked_candidates[index]
	var node := candidate.get("node", null) as Node
	if node == null:
		return
	_active_node = node
	_active_scene_root = _scene_root_for_node(node)
	_picked_index = index
	if additive:
		if not _selected_nodes.has(node):
			_selected_nodes.append(node)
	else:
		_selected_nodes = [node]
	_refresh_panel(blocked)
	_update_selection_rects()
	_set_status("Selected candidate %d of %d: %s." % [
		index + 1,
		_picked_candidates.size(),
		LayoutMoverCore.describe_node(node, _active_scene_root),
	])


func _on_candidate_selected(index: int) -> void:
	if not _picked_candidates.is_empty():
		_candidate_stack_frozen = true
	_select_candidate(index, false)


func _begin_drag(viewport_position: Vector2) -> void:
	var movable_nodes := _live_selected_nodes()
	if movable_nodes.is_empty():
		_dragging = false
		return
	_drag_start_mouse = viewport_position
	_drag_start_positions.clear()
	for node in movable_nodes:
		_record_original(node)
		_drag_start_positions[node.get_instance_id()] = LayoutMoverCore.current_position(node)
	_dragging = true


func _drag_to(viewport_position: Vector2) -> void:
	var delta := viewport_position - _drag_start_mouse
	var moved := 0
	for node in _live_selected_nodes():
		var key := node.get_instance_id()
		if not _drag_start_positions.has(key):
			continue
		node.set("position", (_drag_start_positions[key] as Vector2) + delta)
		_record_override(node)
		moved += 1
	if moved > 0:
		_refresh_panel()
		_update_selection_rects()
		_set_status("Dragging %d node(s) by %s." % [moved, str(delta.round())])


func _handle_arrow_key(key_event: InputEventKey) -> void:
	if not is_instance_valid(_active_node):
		_set_status("Pick a node before nudging.")
		return
	var step := LayoutMoverCore.step_for_modifiers(key_event.shift_pressed, key_event.ctrl_pressed)
	var delta := LayoutMoverCore.vector_for_keycode(key_event.keycode, step)
	if delta == Vector2.ZERO:
		return
	if key_event.alt_pressed:
		_resize_active(delta)
	else:
		_move_selected(delta)


func _move_selected(delta: Vector2) -> void:
	var moved := 0
	for node in _live_selected_nodes():
		_record_original(node)
		node.set("position", LayoutMoverCore.moved_position(node, delta))
		_record_override(node)
		moved += 1
	if moved == 0:
		_set_status("No selected live movable nodes.")
		return
	_refresh_panel()
	_update_selection_rects()
	_set_status("Moved %d node(s) by %s." % [moved, str(delta)])


func _resize_active(delta: Vector2) -> void:
	if not is_instance_valid(_active_node):
		return
	if not LayoutMoverCore.is_resizable_node(_active_node):
		_set_status("Resize supports Control/Button/TextureRect and Sprite2D nodes in v1.")
		return
	_record_original(_active_node)
	if _active_node is Control:
		var control := _active_node as Control
		var follow_minimum := LayoutMoverCore.custom_minimum_size_should_follow(control)
		var new_size := LayoutMoverCore.resized_control_size(control, delta)
		control.size = new_size
		if follow_minimum:
			control.custom_minimum_size = new_size
	elif _active_node is Sprite2D:
		var sprite := _active_node as Sprite2D
		sprite.scale = LayoutMoverCore.resized_sprite_scale(sprite, delta)
	_record_override(_active_node)
	_refresh_panel()
	_update_selection_rects()
	_set_status("Resized active node by %s." % str(delta))


func _live_selected_nodes() -> Array[Node]:
	var nodes: Array[Node] = []
	var traversal_root := _traversal_root()
	for node in _selected_nodes:
		if is_instance_valid(node) and LayoutMoverCore.is_runtime_pickable(node, traversal_root, _overlay_root):
			nodes.append(node)
	if nodes.is_empty() and is_instance_valid(_active_node) and LayoutMoverCore.is_runtime_pickable(_active_node, traversal_root, _overlay_root):
		nodes.append(_active_node)
	return nodes


func _record_original(node: Node) -> void:
	var scene_root := _scene_root_for_node(node)
	var scene_path := LayoutMoverCore.scene_path_for_root(scene_root)
	var node_key := LayoutMoverCore.node_path_key(scene_root, node)
	var original_key := "%s|%s" % [scene_path, node_key]
	if not _original_entries.has(original_key):
		_original_entries[original_key] = LayoutMoverCore.make_override_entry(node, scene_root)


func _record_override(node: Node) -> void:
	var scene_root := _scene_root_for_node(node)
	var scene_path := LayoutMoverCore.scene_path_for_root(scene_root)
	var node_key := LayoutMoverCore.node_path_key(scene_root, node)
	if scene_path == "" or node_key == "":
		return
	var scenes := _override_data.get("scenes", {}) as Dictionary
	var scene_entries := scenes.get(scene_path, {}) as Dictionary
	var entry := LayoutMoverCore.make_override_entry(node, scene_root)
	entry["updated_unix"] = int(Time.get_unix_time_from_system())
	scene_entries[node_key] = entry
	scenes[scene_path] = scene_entries
	_override_data["version"] = 1
	_override_data["updated_unix"] = int(Time.get_unix_time_from_system())
	_override_data["scenes"] = scenes
	_dirty = true
	_update_dirty_label()


func _reset_selected_override() -> void:
	if not is_instance_valid(_active_node):
		_set_status("Pick a node before resetting.")
		return
	var scene_root := _scene_root_for_node(_active_node)
	var scene_path := LayoutMoverCore.scene_path_for_root(scene_root)
	var node_key := LayoutMoverCore.node_path_key(scene_root, _active_node)
	var scenes := _override_data.get("scenes", {}) as Dictionary
	var scene_entries := scenes.get(scene_path, {}) as Dictionary
	if scene_entries.has(node_key):
		scene_entries.erase(node_key)
		scenes[scene_path] = scene_entries
		_override_data["scenes"] = scenes
	var original_key := "%s|%s" % [scene_path, node_key]
	if _original_entries.has(original_key):
		LayoutMoverCore.apply_override_entry(_active_node, _original_entries[original_key])
	_dirty = true
	_refresh_panel()
	_update_selection_rects()
	_update_dirty_label()
	_set_status("Removed saved override for selected node. Press Save Overrides to persist.")


func _save_overrides() -> void:
	_override_data["version"] = 1
	_override_data["updated_unix"] = int(Time.get_unix_time_from_system())
	var json_text := JSON.stringify(_override_data, "\t")
	var file := FileAccess.open(LayoutMoverCore.PRIMARY_OVERRIDE_PATH, FileAccess.WRITE)
	var path := LayoutMoverCore.PRIMARY_OVERRIDE_PATH
	if file == null:
		file = FileAccess.open(LayoutMoverCore.FALLBACK_OVERRIDE_PATH, FileAccess.WRITE)
		path = LayoutMoverCore.FALLBACK_OVERRIDE_PATH
	if file == null:
		_set_status("Unable to write layout overrides: %s." % FileAccess.get_open_error())
		return
	file.store_string(json_text)
	file.close()
	_dirty = false
	_last_save_path = path
	_update_dirty_label()
	_set_status("Saved layout overrides to %s." % path)


func _load_overrides() -> void:
	_has_runtime_overrides = false
	_override_data = {
		"version": 1,
		"scenes": {},
	}
	var path := ""
	if FileAccess.file_exists(LayoutMoverCore.PRIMARY_OVERRIDE_PATH):
		path = LayoutMoverCore.PRIMARY_OVERRIDE_PATH
	elif FileAccess.file_exists(LayoutMoverCore.FALLBACK_OVERRIDE_PATH):
		path = LayoutMoverCore.FALLBACK_OVERRIDE_PATH
	if path == "":
		return
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		_override_data = parsed as Dictionary
		if not _override_data.has("scenes") or not (_override_data.get("scenes") is Dictionary):
			_override_data["scenes"] = {}
		_has_runtime_overrides = not (_override_data.get("scenes", {}) as Dictionary).is_empty()
		_last_save_path = path


func _queue_apply_overrides() -> void:
	_apply_retries = APPLY_RETRY_FRAMES


func _apply_overrides_to_tree(show_status: bool) -> void:
	var applied := 0
	var missing := 0
	var scenes := _override_data.get("scenes", {}) as Dictionary
	if scenes.is_empty():
		if show_status:
			_set_status("No saved layout overrides to apply.")
		return
	for scene_root in _runtime_scene_roots():
		var scene_path := LayoutMoverCore.scene_path_for_root(scene_root)
		if not scenes.has(scene_path):
			continue
		var scene_entries := scenes.get(scene_path, {}) as Dictionary
		for node_key_variant in scene_entries.keys():
			var node_key := str(node_key_variant)
			var node := scene_root if node_key == "." else scene_root.get_node_or_null(NodePath(node_key))
			if node == null:
				missing += 1
				continue
			_record_original(node)
			if LayoutMoverCore.apply_override_entry(node, scene_entries[node_key]):
				applied += 1
	if show_status:
		_set_status("Applied %d override(s)%s." % [applied, " with %d missing path(s)" % missing if missing > 0 else ""])
	if applied > 0:
		_refresh_panel()
		_update_selection_rects()


func _runtime_scene_roots() -> Array[Node]:
	var roots: Array[Node] = []
	var current_scene := get_tree().current_scene
	if current_scene == null:
		return roots
	_collect_scene_roots(current_scene, roots)
	return roots


func _collect_scene_roots(node: Node, roots: Array[Node]) -> void:
	if node == null:
		return
	if str(node.scene_file_path) != "":
		roots.append(node)
	for child in node.get_children():
		if child is Node:
			_collect_scene_roots(child, roots)


func _scene_root_for_node(node: Node) -> Node:
	var current := node
	while current != null:
		if str(current.scene_file_path) != "":
			return current
		current = current.get_parent()
	return _traversal_root()


func _traversal_root() -> Node:
	var current_scene := get_tree().current_scene
	return current_scene if current_scene != null else get_tree().root


func _on_tree_node_added(node: Node) -> void:
	if node is CanvasItem and not _mode_enabled:
		_queue_apply_overrides()


func _number_key_to_candidate_index(keycode: int) -> int:
	match keycode:
		KEY_1:
			return 0
		KEY_2:
			return 1
		KEY_3:
			return 2
		KEY_4:
			return 3
		KEY_5:
			return 4
		KEY_6:
			return 5
		KEY_7:
			return 6
		KEY_8:
			return 7
		KEY_9:
			return 8
	return -1


func _clear_candidate_stack(status_text: String = "") -> void:
	_candidate_stack_frozen = false
	_hover_candidates.clear()
	_picked_candidates.clear()
	_selected_nodes.clear()
	_active_node = null
	_active_scene_root = null
	_picked_index = -1
	_last_pick_point = Vector2.INF
	_dragging = false
	_refresh_panel()
	_update_selection_rects()
	if status_text != "":
		_set_status(status_text)


func _refresh_panel(blocked: Array = []) -> void:
	if _candidate_list == null:
		return
	_candidate_list.clear()
	for index in range(_picked_candidates.size()):
		var candidate: Dictionary = _picked_candidates[index]
		var node := candidate.get("node", null) as Node
		if node == null:
			continue
		var prefix := "* " if index == _picked_index else "  "
		var selected_mark := " +" if _selected_nodes.has(node) else ""
		var kind := str(candidate.get("kind", "direct"))
		var scene_root := _scene_root_for_node(node)
		var number_text := "%d " % (index + 1) if index < 9 else "  "
		var kind_text := "PARENT" if kind == "parent" else "direct"
		_candidate_list.add_item("%s%s[%s%s] %s" % [
			prefix,
			number_text,
			kind_text,
			selected_mark,
			LayoutMoverCore.describe_node(node, scene_root),
		])
	if _picked_index >= 0 and _picked_index < _candidate_list.item_count:
		_candidate_list.select(_picked_index)
	if is_instance_valid(_active_node):
		var scene_root := _scene_root_for_node(_active_node)
		var candidate_note := ""
		if _picked_index >= 0 and not _picked_candidates.is_empty():
			candidate_note = " (candidate %d of %d%s)" % [
				_picked_index + 1,
				_picked_candidates.size(),
				", frozen" if _candidate_stack_frozen else "",
			]
		_active_label.text = "Active: %s%s" % [LayoutMoverCore.describe_node(_active_node, scene_root), candidate_note]
		_geometry_label.text = "Pos %s  Size %s  Scale %s" % [
			str(LayoutMoverCore.current_position(_active_node).round()),
			str(LayoutMoverCore.current_size(_active_node).round()),
			_active_scale_text(_active_node),
		]
	else:
		_active_label.text = "Active: <none>"
		_geometry_label.text = "Geometry: -"
	_refresh_warning_text(blocked)
	_update_dirty_label()


func _refresh_warning_text(blocked: Array = []) -> void:
	var lines: Array[String] = []
	if is_instance_valid(_active_node):
		var scene_root := _scene_root_for_node(_active_node)
		for warning in LayoutMoverCore.layout_warnings_for_node(_active_node, scene_root):
			lines.append("[color=yellow]- %s[/color]" % warning)
		for hit in _scan_runtime_script_hits(_active_node, scene_root):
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
				LayoutMoverCore.describe_node(blocked_node, _scene_root_for_node(blocked_node)),
				str(blocked_hit.get("reason", "")),
			])
	if lines.is_empty():
		lines.append("[color=gray]No layout warnings for the active node.[/color]")
	_warning_text.text = "\n".join(lines)


func _scan_runtime_script_hits(node: Node, scene_root: Node) -> Array[Dictionary]:
	var hits: Array[Dictionary] = []
	var needles := LayoutMoverCore.script_scan_needles_for_node(node, scene_root)
	for script_path in _script_paths_for_node(node, scene_root):
		if hits.size() >= 8:
			break
		var text := FileAccess.get_file_as_string(script_path)
		hits.append_array(LayoutMoverCore.scan_script_text(script_path, text, needles, 8 - hits.size()))
	return hits


func _script_paths_for_node(node: Node, scene_root: Node) -> Array[String]:
	var paths: Array[String] = []
	var current := node
	while current != null:
		var script: Variant = current.get_script()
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


func _update_selection_rects() -> void:
	if not _runtime_editing_available or _active_rect == null:
		return
	for rect in _candidate_rects:
		rect.visible = false
	for tag in _candidate_tags:
		tag.visible = false
	var drawn := 0
	for candidate in _display_candidates():
		if drawn >= _candidate_rects.size():
			break
		var rect: Rect2 = candidate.get("rect", Rect2())
		if not rect.has_area():
			continue
		var candidate_node := candidate.get("node", null) as Node
		var active_candidate := is_instance_valid(_active_node) and candidate_node == _active_node
		var candidate_color := PARENT_STYLE_COLOR if str(candidate.get("kind", "")) == "parent" else CANDIDATE_STYLE_COLOR
		var rect_width := 1
		if active_candidate:
			candidate_color = ACTIVE_STYLE_COLOR
			rect_width = 2
		var panel := _candidate_rects[drawn]
		panel.position = rect.position
		panel.size = rect.size
		panel.visible = true
		_set_rect_panel_color(panel, candidate_color, rect_width)
		_update_candidate_tag(drawn, candidate, rect, candidate_color, active_candidate)
		drawn += 1
	if is_instance_valid(_active_node):
		var active_bounds := LayoutMoverCore.rect_for_node(_active_node)
		_active_rect.position = active_bounds.position
		_active_rect.size = active_bounds.size
		_active_rect.visible = active_bounds.has_area()
		_set_rect_panel_color(_active_rect, ACTIVE_STYLE_COLOR, 4)
	else:
		_active_rect.visible = false


func _hide_selection_rects() -> void:
	for rect in _candidate_rects:
		rect.visible = false
	for tag in _candidate_tags:
		tag.visible = false
	if _active_rect != null:
		_active_rect.visible = false


func _display_candidates() -> Array:
	if _candidate_stack_frozen:
		return _picked_candidates
	return _hover_candidates


func _update_candidate_tag(index: int, candidate: Dictionary, rect: Rect2, color: Color, active_candidate: bool) -> void:
	if index < 0 or index >= _candidate_tags.size():
		return
	var tag := _candidate_tags[index]
	var label := _candidate_tag_labels[index]
	label.text = _candidate_tag_text(candidate, index)
	var estimated_width: float = clampf(float(label.text.length()) * 7.0 + 18.0, 96.0, 430.0)
	var tag_size := Vector2(estimated_width, 28.0)
	tag.custom_minimum_size = tag_size
	tag.size = tag_size
	tag.position = _candidate_tag_position(rect, tag_size, index)
	_set_tag_panel_color(tag, color, active_candidate)
	tag.visible = true


func _candidate_tag_text(candidate: Dictionary, index: int) -> String:
	var node := candidate.get("node", null) as Node
	if node == null:
		return "%d <missing>" % (index + 1)
	var pieces: Array[String] = []
	if str(candidate.get("kind", "")) == "parent":
		pieces.append("%d PARENT" % (index + 1))
	else:
		pieces.append("%d" % (index + 1))
	pieces.append("%s (%s)" % [str(node.name), node.get_class()])
	var action_text := _candidate_action_text(node)
	if action_text != "":
		pieces.append(action_text)
	var scene_root := _scene_root_for_node(node)
	var parent_path := _short_parent_path(node, scene_root)
	if parent_path != "":
		pieces.append(parent_path)
	return " - ".join(pieces)


func _candidate_action_text(node: Node) -> String:
	for key in ["action", "button_action", "target_scene", "target_menu", "menu_action"]:
		if node.has_meta(key):
			var value := str(node.get_meta(key, ""))
			if value != "":
				return "%s=%s" % [key, value]
	if node is Button:
		var text := (node as Button).text.strip_edges()
		if text != "":
			return "text=%s" % text
	return ""


func _short_parent_path(node: Node, scene_root: Node) -> String:
	var names: Array[String] = []
	var current := node.get_parent()
	while current != null and current != scene_root and names.size() < 2:
		names.push_front(str(current.name))
		current = current.get_parent()
	if scene_root != null:
		names.push_front(str(scene_root.name))
	if names.is_empty():
		return ""
	return "/".join(names)


func _candidate_tag_position(rect: Rect2, tag_size: Vector2, index: int) -> Vector2:
	var viewport_size := get_viewport().get_visible_rect().size
	var pos := rect.position + Vector2(float(index % 3) * 8.0, -tag_size.y - TAG_MARGIN)
	if pos.y < 2.0:
		pos.y = rect.position.y + TAG_MARGIN
	var max_x: float = maxf(2.0, viewport_size.x - tag_size.x - 2.0)
	var max_y: float = maxf(2.0, viewport_size.y - tag_size.y - 2.0)
	pos.x = clamp(pos.x, 2.0, max_x)
	pos.y = clamp(pos.y, 2.0, max_y)
	return pos


func _set_rect_panel_color(panel: Panel, color: Color, width: int) -> void:
	var style := panel.get_theme_stylebox("panel") as StyleBoxFlat
	if style == null:
		style = StyleBoxFlat.new()
		panel.add_theme_stylebox_override("panel", style)
	style.bg_color = Color(color.r, color.g, color.b, 0.06)
	style.border_color = color
	style.set_border_width_all(width)


func _set_tag_panel_color(tag: PanelContainer, color: Color, active_candidate: bool) -> void:
	var style := tag.get_theme_stylebox("panel") as StyleBoxFlat
	if style == null:
		style = StyleBoxFlat.new()
		tag.add_theme_stylebox_override("panel", style)
	style.bg_color = Color(color.r * 0.16, color.g * 0.16, color.b * 0.16, 0.96 if active_candidate else 0.88)
	style.border_color = color
	style.set_border_width_all(2 if active_candidate else 1)


func _set_panel_visible(panel_visible: bool) -> void:
	_panel_visible = panel_visible
	if _panel != null:
		_panel.visible = panel_visible
	if panel_visible:
		_set_status("Layout panel visible. Press Tab to hide it when it covers a target.")
	else:
		_set_status("Layout panel hidden. Press Tab to show it again.")


func _panel_global_rect() -> Rect2:
	if _panel == null or not _panel.visible:
		return Rect2()
	return _panel.get_global_rect()


func _active_scale_text(node: Node) -> String:
	if node is Node2D:
		return str((node as Node2D).scale)
	if node is Control:
		return str((node as Control).scale)
	return "-"


func _update_dirty_label() -> void:
	if _dirty_label == null:
		return
	var path_text := _last_save_path if _last_save_path != "" else LayoutMoverCore.PRIMARY_OVERRIDE_PATH
	_dirty_label.text = "Unsaved runtime layout changes" if _dirty else "Overrides: %s" % path_text


func _set_status(text: String) -> void:
	if _status_label != null:
		_status_label.text = text


func _dev_enabled() -> bool:
	if OS.is_debug_build() or OS.has_feature("editor"):
		return true
	var game_state := get_node_or_null("/root/GameState")
	return game_state != null and game_state.has_method("is_debug_tools_enabled") and bool(game_state.call("is_debug_tools_enabled"))
