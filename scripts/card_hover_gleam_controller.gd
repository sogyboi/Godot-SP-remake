extends Node
class_name CardHoverGleamController

const RETURN_SPEED := 13.0
const FOLLOW_SPEED := 18.0

var card_root: Control
var input_root: Control
var gleam_material: ShaderMaterial
var shadow_item: CanvasItem
var tilt_degrees := 4.8
var hover_scale := 1.03
var lift_pixels := 7.0
var parallax_pixels := 3.0
var intensity := 1.0
var motion_enabled := true

var _base_position := Vector2.ZERO
var _base_scale := Vector2.ONE
var _base_rotation := 0.0
var _pointer_uv := Vector2(0.5, 0.5)
var _pointer_norm := Vector2.ZERO
var _target_strength := 0.0
var _strength := 0.0
var _hovered := false
var _dragging := false
var _motion_items: Array = []
var _parallax_items: Array = []


func bind(root: Control, material: ShaderMaterial, options: Dictionary = {}) -> void:
	_disconnect_card_signals()
	_restore_motion_items()
	card_root = root
	gleam_material = material
	if card_root == null:
		set_process(false)
		return

	input_root = options.get("input_root", card_root) as Control
	if input_root == null:
		input_root = card_root

	tilt_degrees = float(options.get("tilt_degrees", tilt_degrees))
	hover_scale = float(options.get("hover_scale", hover_scale))
	lift_pixels = float(options.get("lift_pixels", lift_pixels))
	parallax_pixels = float(options.get("parallax_pixels", parallax_pixels))
	intensity = float(options.get("intensity", intensity))
	motion_enabled = bool(options.get("motion_enabled", true))
	shadow_item = options.get("shadow", null) as CanvasItem

	_base_position = card_root.position
	_base_scale = card_root.scale
	_base_rotation = card_root.rotation_degrees

	_capture_motion_items(options.get("motion_targets", []))
	_capture_parallax_items(options.get("parallax_nodes", []))
	_connect_card_signals()
	_apply_shader_strength(0.0)
	set_process(true)


func unbind() -> void:
	_disconnect_card_signals()
	_restore_motion_items()
	_target_strength = 0.0
	_strength = 0.0
	_hovered = false
	_dragging = false
	_pointer_norm = Vector2.ZERO
	_pointer_uv = Vector2(0.5, 0.5)
	_apply_shader_strength(0.0)
	set_process(false)


func reset_base_transform() -> void:
	if card_root == null:
		return
	_base_position = card_root.position
	_base_scale = card_root.scale
	_base_rotation = card_root.rotation_degrees
	for item in _motion_items:
		var node := item.get("node") as Control
		if node == null:
			continue
		item["base_position"] = node.position
		item["base_scale"] = node.scale
		item["base_rotation"] = node.rotation_degrees


func _restore_motion_items() -> void:
	for item in _motion_items:
		var node := item.get("node") as Control
		if node == null:
			continue
		node.position = item.get("base_position", node.position) as Vector2
		node.scale = item.get("base_scale", node.scale) as Vector2
		node.rotation_degrees = float(item.get("base_rotation", node.rotation_degrees))
	_motion_items.clear()


func _capture_motion_items(nodes_variant) -> void:
	_motion_items.clear()
	if not motion_enabled:
		return
	var nodes: Array = []
	if nodes_variant is Array:
		nodes = nodes_variant as Array
	if nodes.is_empty() and card_root != null:
		nodes = [card_root]
	for node in nodes:
		if node is Control:
			var control := node as Control
			_set_pivot_preserving_visual_origin(control, control.size * 0.5)
			_motion_items.append({
				"node": control,
				"base_position": control.position,
				"base_scale": control.scale,
				"base_rotation": control.rotation_degrees,
			})


func _set_pivot_preserving_visual_origin(control: Control, new_pivot: Vector2) -> void:
	var old_pivot := control.pivot_offset
	if old_pivot == new_pivot:
		return
	var scale_delta := Vector2.ONE - control.scale
	control.position += (old_pivot - new_pivot) * scale_delta
	control.pivot_offset = new_pivot


func _capture_parallax_items(nodes_variant) -> void:
	_parallax_items.clear()
	var nodes: Array = []
	if nodes_variant is Array:
		nodes = nodes_variant as Array
	for node in nodes:
		if node is Control:
			_parallax_items.append({
				"node": node,
				"base_position": (node as Control).position,
			})


func _connect_card_signals() -> void:
	if input_root == null:
		return
	var gui_callable := Callable(self, "_on_card_gui_input")
	var entered_callable := Callable(self, "_on_card_mouse_entered")
	var exited_callable := Callable(self, "_on_card_mouse_exited")
	if not input_root.gui_input.is_connected(gui_callable):
		input_root.gui_input.connect(gui_callable)
	if not input_root.mouse_entered.is_connected(entered_callable):
		input_root.mouse_entered.connect(entered_callable)
	if not input_root.mouse_exited.is_connected(exited_callable):
		input_root.mouse_exited.connect(exited_callable)


func _disconnect_card_signals() -> void:
	if input_root == null:
		return
	var gui_callable := Callable(self, "_on_card_gui_input")
	var entered_callable := Callable(self, "_on_card_mouse_entered")
	var exited_callable := Callable(self, "_on_card_mouse_exited")
	if input_root.gui_input.is_connected(gui_callable):
		input_root.gui_input.disconnect(gui_callable)
	if input_root.mouse_entered.is_connected(entered_callable):
		input_root.mouse_entered.disconnect(entered_callable)
	if input_root.mouse_exited.is_connected(exited_callable):
		input_root.mouse_exited.disconnect(exited_callable)


func _process(delta: float) -> void:
	if card_root == null:
		return

	var speed := FOLLOW_SPEED if _target_strength > _strength else RETURN_SPEED
	var follow := 1.0 - exp(-delta * speed)
	_strength = lerpf(_strength, _target_strength, follow)
	if _strength < 0.001 and _target_strength <= 0.0:
		_strength = 0.0

	if motion_enabled:
		for item in _motion_items:
			var motion_node := item.get("node") as Control
			if motion_node == null:
				continue
			var base_position := item.get("base_position", Vector2.ZERO) as Vector2
			var base_scale := item.get("base_scale", Vector2.ONE) as Vector2
			var base_rotation := float(item.get("base_rotation", 0.0))
			var target_position := base_position + Vector2(_pointer_norm.x * 2.0, -lift_pixels - abs(_pointer_norm.y) * 1.5) * _strength
			var target_scale := base_scale * lerpf(1.0, hover_scale, _strength)
			var target_rotation := base_rotation + _pointer_norm.x * tilt_degrees * _strength
			motion_node.position = motion_node.position.lerp(target_position, follow)
			motion_node.scale = motion_node.scale.lerp(target_scale, follow)
			motion_node.rotation_degrees = lerpf(motion_node.rotation_degrees, target_rotation, follow)

	for item in _parallax_items:
		var node := item.get("node") as Control
		if node == null:
			continue
		var base_position := item.get("base_position", Vector2.ZERO) as Vector2
		var offset := Vector2(_pointer_norm.x, _pointer_norm.y * 0.55) * parallax_pixels * _strength
		node.position = node.position.lerp(base_position + offset, follow)

	if shadow_item != null:
		shadow_item.modulate.a = lerpf(0.22, 0.38, _strength)

	_apply_shader_strength(_strength)


func _on_card_mouse_entered() -> void:
	_hovered = true
	_target_strength = intensity


func _on_card_mouse_exited() -> void:
	_hovered = false
	if not _dragging:
		_target_strength = 0.0
		_pointer_norm = Vector2.ZERO
		_pointer_uv = Vector2(0.5, 0.5)


func _on_card_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_activate_at((event as InputEventMouseMotion).position)
	elif event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mouse_event.pressed
			if mouse_event.pressed:
				_activate_at(mouse_event.position)
			elif not _hovered:
				_target_strength = 0.0
	elif event is InputEventScreenTouch:
		var touch_event := event as InputEventScreenTouch
		_dragging = touch_event.pressed
		if touch_event.pressed:
			_activate_at(touch_event.position)
		else:
			_target_strength = 0.0
			_pointer_norm = Vector2.ZERO
			_pointer_uv = Vector2(0.5, 0.5)
	elif event is InputEventScreenDrag:
		_activate_at((event as InputEventScreenDrag).position)


func _activate_at(local_position: Vector2) -> void:
	if card_root == null or input_root == null or card_root.size.x <= 0.0 or card_root.size.y <= 0.0:
		return
	if input_root != card_root:
		var global_position := input_root.get_global_transform_with_canvas() * local_position
		local_position = card_root.get_global_transform_with_canvas().affine_inverse() * global_position
	_pointer_uv = Vector2(
		clampf(local_position.x / card_root.size.x, 0.0, 1.0),
		clampf(local_position.y / card_root.size.y, 0.0, 1.0)
	)
	_pointer_norm = (_pointer_uv - Vector2(0.5, 0.5)) * 2.0
	_target_strength = intensity


func _apply_shader_strength(value: float) -> void:
	if gleam_material == null:
		return
	gleam_material.set_shader_parameter("hover_strength", value)
	gleam_material.set_shader_parameter("pointer_uv", _pointer_uv)
