@tool
extends TextureRect

signal selection_changed(region: Rect2)

@export var cell_width := 16:
	set(value):
		cell_width = max(1, value)
		cell_size.x = cell_width
		clear_selection()
		queue_redraw()

@export var cell_height := 16:
	set(value):
		cell_height = max(1, value)
		cell_size.y = cell_height
		clear_selection()
		queue_redraw()

@export var offset_x := 0:
	set(value):
		offset_x = value
		queue_redraw()

@export var offset_y := 0:
	set(value):
		offset_y = value
		queue_redraw()

@export var grid_color := Color(1, 1, 1, 0.32):
	set(value):
		grid_color = value
		queue_redraw()

@export var show_grid := true:
	set(value):
		show_grid = value
		queue_redraw()

var cell_size := Vector2(16, 16)
var selected_region := Rect2()
var selecting := false


func _ready() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		var starts_selection := mouse_event.pressed and (
			mouse_event.button_index == MOUSE_BUTTON_RIGHT
			or (mouse_event.button_index == MOUSE_BUTTON_LEFT and not snap_selection().has_point(mouse_event.position))
		)
		var ends_selection := not mouse_event.pressed and (
			mouse_event.button_index == MOUSE_BUTTON_RIGHT
			or mouse_event.button_index == MOUSE_BUTTON_LEFT
		)

		if starts_selection:
			set_selection_start(mouse_event.position)
			set_selection_end(mouse_event.position)
			selecting = true
			queue_redraw()
			accept_event()
		elif ends_selection and selecting:
			set_selection_end(mouse_event.position)
			selecting = false
			queue_redraw()
			selection_changed.emit(snap_selection())
			accept_event()

	if event is InputEventMouseMotion and selecting:
		set_selection_end((event as InputEventMouseMotion).position)
		queue_redraw()
		accept_event()


func set_selection_start(pos: Vector2) -> void:
	selected_region.position = pos


func set_selection_end(pos: Vector2) -> void:
	selected_region.end = pos


func clear_selection() -> void:
	selected_region = Rect2()
	selection_changed.emit(Rect2())
	queue_redraw()


func snap_selection() -> Rect2:
	if texture == null or selected_region.size.is_zero_approx():
		return Rect2()

	var offset := Vector2(offset_x, offset_y)
	var bounds := Rect2(Vector2.ZERO, texture.get_size())
	var area := selected_region.abs().intersection(bounds)
	if not area.has_area():
		return Rect2()

	area.position -= offset
	var start := Vector2(floor(area.position.x / cell_size.x), floor(area.position.y / cell_size.y))
	var end := Vector2(ceil(area.end.x / cell_size.x), ceil(area.end.y / cell_size.y))
	var snapped := Rect2(start * cell_size + offset, (end - start) * cell_size)
	return snapped.intersection(bounds)


func has_selection() -> bool:
	return snap_selection().has_area()


func get_selection_as_texture() -> AtlasTexture:
	if texture == null or not has_selection():
		return null

	var atlas_texture := AtlasTexture.new()
	atlas_texture.atlas = texture
	atlas_texture.region = snap_selection()
	atlas_texture.filter_clip = true
	atlas_texture.resource_local_to_scene = true
	return atlas_texture


func _get_drag_data(position: Vector2) -> Variant:
	if not snap_selection().has_point(position):
		return null

	var atlas_texture := get_selection_as_texture()
	if atlas_texture == null:
		return null

	var preview := TextureRect.new()
	preview.texture = atlas_texture
	preview.modulate = Color(1, 1, 1, 0.65)
	preview.custom_minimum_size = atlas_texture.region.size
	set_drag_preview(preview)

	return {
		"type": "sheet_to_sprite_atlas",
		"value": atlas_texture,
	}


func _draw() -> void:
	if texture == null:
		return

	var texture_size := texture.get_size()
	if show_grid:
		var x := float(offset_x)
		while x <= texture_size.x:
			draw_line(Vector2(x, 0), Vector2(x, texture_size.y), grid_color, 1.0)
			x += cell_size.x

		var y := float(offset_y)
		while y <= texture_size.y:
			draw_line(Vector2(0, y), Vector2(texture_size.x, y), grid_color, 1.0)
			y += cell_size.y

	var rect := snap_selection()
	if rect.has_area():
		draw_rect(rect, Color(1.0, 0.6, 0.1, 0.35), true)
		draw_rect(rect, Color(1.0, 1.0, 1.0, 1.0), false, 1.5)
