extends Control

const BASE_SIZE := Vector2(320.0, 480.0)
const DESIGN_SCALE := 2.0
const VIEW_SIZE := BASE_SIZE * DESIGN_SCALE
const TABLE_GAP := 5.0 * DESIGN_SCALE
const TABLE_TOP_LEFT := Vector2(0.0, 67.0) * DESIGN_SCALE
const TABLE_SIZE := Vector2(320.0, 328.0) * DESIGN_SCALE

const TITLE_TEXT := "ENHANCE"
const TIP_TEXT := "Enchant selected card with the material cards below.\nHN+ cards need to reach the MAX level to evolve."
const COST_TEXT := "ENCHANT COST"
const CHANGE_TEXT := "CHANGE"
const START_TEXT := "ENCHANT"

const DISPLAY_FONT_PATH := "res://ref/assets/russia.ttf"

const COMMON_ATLAS: Texture2D = preload("res://ref/assets/medium/common.png")
const CARD_ATLAS: Texture2D = preload("res://ref/assets/medium/card.png")
const LOCALLABEL_EN_ATLAS: Texture2D = preload("res://ref/assets/medium/locallabel_en.png")
const RAW_CARD_BACK: Texture2D = preload("res://ref/sprites/card_back.png")
const RAW_CARD_T_BACK: Texture2D = preload("res://ref/sprites/card_t_back.png")

const FRAME_JSON_PATHS := {
	"common": "res://ref/assets/medium/common_parsed.json",
	"card": "res://ref/assets/medium/card_parsed.json",
	"locallabel_en": "res://ref/assets/medium/locallabel_en_parsed.json",
}

var _atlas_images: Dictionary = {}
var _frame_sets: Dictionary = {}
var _texture_cache: Dictionary = {}
var _display_font: FontFile

var _canvas: Control
var _table_content: Control


func _ready() -> void:
	custom_minimum_size = VIEW_SIZE
	clip_contents = true
	_display_font = load(DISPLAY_FONT_PATH) as FontFile
	_load_frame_sets()
	_build_scene()
	_layout_canvas()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_instance_valid(_canvas):
		_layout_canvas()


func _load_frame_sets() -> void:
	_atlas_images = {
		"common": COMMON_ATLAS.get_image(),
		"card": CARD_ATLAS.get_image(),
		"locallabel_en": LOCALLABEL_EN_ATLAS.get_image(),
	}

	for key in FRAME_JSON_PATHS.keys():
		_frame_sets[key] = _read_frame_set(String(FRAME_JSON_PATHS[key]))


func _read_frame_set(path: String) -> Dictionary:
	var raw_text: String = FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(raw_text)
	var result := {}
	if typeof(data) != TYPE_DICTIONARY:
		return result

	for entry in data.get("sprites", []):
		if typeof(entry) == TYPE_DICTIONARY:
			result[String(entry.get("sprite_name", ""))] = entry
	return result


func _build_scene() -> void:
	for child: Node in get_children():
		child.queue_free()

	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = Color(0.05, 0.05, 0.07)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	_canvas = Control.new()
	_canvas.name = "Canvas"
	_canvas.size = VIEW_SIZE
	add_child(_canvas)

	var canvas_backdrop: ColorRect = ColorRect.new()
	canvas_backdrop.color = Color(0.10, 0.10, 0.13)
	canvas_backdrop.position = Vector2.ZERO
	canvas_backdrop.size = VIEW_SIZE
	_canvas.add_child(canvas_backdrop)

	var table_view: ScrollContainer = ScrollContainer.new()
	table_view.name = "TableView"
	table_view.position = TABLE_TOP_LEFT
	table_view.size = TABLE_SIZE
	table_view.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	table_view.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	table_view.clip_contents = true
	var empty_style: StyleBoxEmpty = StyleBoxEmpty.new()
	table_view.add_theme_stylebox_override("panel", empty_style)
	table_view.add_theme_stylebox_override("focus", empty_style)
	_canvas.add_child(table_view)

	_table_content = Control.new()
	_table_content.name = "TableContent"
	_table_content.custom_minimum_size = Vector2(VIEW_SIZE.x, _table_content_height())
	_table_content.size = _table_content.custom_minimum_size
	table_view.add_child(_table_content)

	var y_cursor := 0.0
	y_cursor = _build_header_row(y_cursor)
	y_cursor = _build_main_card_row(y_cursor)
	y_cursor = _build_cost_row(y_cursor)
	_build_material_row(y_cursor)


func _layout_canvas() -> void:
	var viewport_size := size
	_canvas.position = ((viewport_size - VIEW_SIZE) * 0.5).round()


func _table_content_height() -> float:
	return _ui(31.0) + TABLE_GAP + _ui(308.0) + TABLE_GAP + _ui(65.0) + TABLE_GAP + _ui(200.0)


func _build_header_row(y_cursor: float) -> float:
	var row: Control = _make_row("HeaderRow", y_cursor, Vector2(VIEW_SIZE.x, _ui(31.0)))
	var bar: TextureRect = _add_frame_centered(row, "common", "topic_with_back.png", _ui_point(160.0, 15.5))
	bar.position.x = _ui(12.5)
	bar.position.y = row.size.y * 0.5 - bar.size.y * 0.5

	_add_label(
		row,
		TITLE_TEXT,
		Vector2(_ui(25.0), 0.0),
		Vector2(590.0, row.size.y),
		26,
		Color(0.94, 0.94, 0.96),
		HORIZONTAL_ALIGNMENT_CENTER
	)

	_add_frame_centered(row, "common", "button_help.png", _ui_point(307.5, 15.5))
	return y_cursor + row.size.y + TABLE_GAP


func _build_main_card_row(y_cursor: float) -> float:
	var row: Control = _make_row("MainCardRow", y_cursor, Vector2(VIEW_SIZE.x, _ui(308.0)))
	var row_center: Vector2 = Vector2(_ui(160.0), row.size.y * 0.5)

	_add_texture_centered(row, RAW_CARD_BACK, row_center + Vector2(_ui(-90.0), 0.0), Vector2.ONE * 0.68)
	_add_frame_centered(row, "card", "enhance_box.png", row_center + Vector2(_ui(59.0), 0.0))
	_add_button_cluster(row, row_center + Vector2(_ui(59.0), _ui(-56.0)), CHANGE_TEXT)

	_add_frame_centered(row, "locallabel_en", "class_text_common.png", _ui_point(298.0, 142.0))
	_add_frame_centered(row, "locallabel_en", "lv_mi.png", _ui_point(142.0, 121.0))
	_add_left_anchor_label(row, "1", _ui_point(157.0, 121.0), Vector2(52.0, 26.0), 18)
	_add_left_anchor_frame(row, "card", "gauge_card_bg.png", _ui_point(175.0, 121.0))
	_add_gauge_fill(row, _ui_point(177.0, 121.0), 0.58)
	_add_frame_centered(row, "locallabel_en", "max_img.png", _ui_point(296.0, 121.0))

	_add_frame_centered(row, "locallabel_en", "att_mi.png", _ui_point(142.0, 98.0))
	_add_right_anchor_label(row, "0", _ui_point(296.0, 98.0), Vector2(90.0, 26.0), 18)
	_add_frame_centered(row, "locallabel_en", "hp_mi.png", _ui_point(142.0, 75.0))
	_add_right_anchor_label(row, "0", _ui_point(296.0, 75.0), Vector2(90.0, 26.0), 18)
	_add_frame_centered(row, "locallabel_en", "skill_mi.png", _ui_point(142.0, 52.0))

	return y_cursor + row.size.y + TABLE_GAP


func _build_cost_row(y_cursor: float) -> float:
	var row: Control = _make_row("CostRow", y_cursor, Vector2(VIEW_SIZE.x, _ui(65.0)))
	var row_center: Vector2 = Vector2(_ui(160.0), row.size.y * 0.5)
	_add_label(
		row,
		TIP_TEXT,
		Vector2(_ui(15.0), 0.0),
		Vector2(_ui(290.0), _ui(42.0)),
		15,
		Color(0.92, 0.92, 0.94),
		HORIZONTAL_ALIGNMENT_CENTER,
		true,
		row_center + Vector2(0.0, _ui(20.0))
	)

	var cost_label: Label = _make_label(COST_TEXT, 16, Color(0.91, 0.91, 0.93), HORIZONTAL_ALIGNMENT_LEFT)
	cost_label.size = cost_label.get_combined_minimum_size()

	var money_box: Control = _make_textured_control(_frame_texture("common", "box_money_cost.png"))
	row.add_child(money_box)
	var cost_value: Label = _make_label("0", 18, Color(0.25, 0.18, 0.07), HORIZONTAL_ALIGNMENT_CENTER)
	cost_value.size = money_box.size
	cost_value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	money_box.add_child(cost_value)

	var start_button: Control = _make_button_control(START_TEXT)
	row.add_child(start_button)

	var total_width: float = cost_label.size.x + _ui(10.0) + money_box.size.x + _ui(10.0) + start_button.size.x
	var left_x: float = _ui(160.0) - total_width * 0.5
	var baseline_y: float = _ui(17.5)

	cost_label.position = Vector2(left_x, baseline_y - cost_label.size.y * 0.5)
	row.add_child(cost_label)
	money_box.position = Vector2(left_x + cost_label.size.x + _ui(10.0), baseline_y - money_box.size.y * 0.5)
	start_button.position = Vector2(left_x + cost_label.size.x + _ui(10.0) + money_box.size.x + _ui(10.0), baseline_y - start_button.size.y * 0.5)

	return y_cursor + row.size.y + TABLE_GAP


func _build_material_row(y_cursor: float) -> float:
	var row: Control = _make_row("MaterialRow", y_cursor, Vector2(VIEW_SIZE.x, _ui(200.0)))
	for index in 8:
		var row_index: int = int(float(index) / 4.0)
		var slot_center: Vector2 = _ui_point(160.0, 100.0) + _ui_point(78.0 * float(index & 3) - 117.0, -100.0 * float(row_index) + 50.0)
		_add_texture_centered(row, RAW_CARD_T_BACK, slot_center)
		_add_frame_centered(row, "locallabel_en", "addimg.png", slot_center)
	return y_cursor + row.size.y


func _make_row(row_name: String, y_cursor: float, row_size: Vector2) -> Control:
	var row: Control = Control.new()
	row.name = row_name
	row.position = Vector2(0.0, y_cursor)
	row.size = row_size
	row.custom_minimum_size = row_size
	_table_content.add_child(row)
	return row


func _add_button_cluster(parent: Control, center_position: Vector2, text: String) -> Control:
	var button: Control = _make_button_control(text)
	button.position = center_position - button.size * 0.5
	parent.add_child(button)
	return button


func _make_button_control(text: String) -> Control:
	var root: Control = _make_textured_control(_frame_texture("common", "button_blue.png"))
	var label: Label = _make_label(text, 18, Color(0.97, 0.96, 0.92), HORIZONTAL_ALIGNMENT_CENTER)
	label.size = root.size
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	root.add_child(label)
	return root


func _make_textured_control(texture: Texture2D) -> Control:
	var holder: Control = Control.new()
	holder.size = texture.get_size()
	holder.custom_minimum_size = holder.size
	var rect: TextureRect = TextureRect.new()
	rect.texture = texture
	rect.position = Vector2.ZERO
	rect.size = holder.size
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(rect)
	return holder


func _add_texture_centered(parent: Control, texture: Texture2D, center_position: Vector2, scale_value: Vector2 = Vector2.ONE) -> TextureRect:
	var rect: TextureRect = TextureRect.new()
	rect.texture = texture
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.size = texture.get_size() * scale_value
	rect.position = center_position - rect.size * 0.5
	parent.add_child(rect)
	return rect


func _add_frame_centered(parent: Control, frame_set: String, sprite_name: String, center_position: Vector2, scale_value: Vector2 = Vector2.ONE) -> TextureRect:
	var texture := _frame_texture(frame_set, sprite_name)
	return _add_texture_centered(parent, texture, center_position, scale_value)


func _add_left_anchor_frame(parent: Control, frame_set: String, sprite_name: String, left_center_position: Vector2) -> TextureRect:
	var texture: Texture2D = _frame_texture(frame_set, sprite_name)
	var rect: TextureRect = TextureRect.new()
	rect.texture = texture
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.size = texture.get_size()
	rect.position = Vector2(left_center_position.x, left_center_position.y - rect.size.y * 0.5)
	parent.add_child(rect)
	return rect


func _add_gauge_fill(parent: Control, left_center_position: Vector2, ratio: float) -> void:
	var gauge_texture: Texture2D = _frame_texture("card", "gauge_card.png")
	var clip: Control = Control.new()
	clip.clip_contents = true
	clip.position = Vector2(left_center_position.x, left_center_position.y - gauge_texture.get_size().y * 0.5)
	clip.size = Vector2(gauge_texture.get_size().x * clampf(ratio, 0.0, 1.0), gauge_texture.get_size().y)
	clip.custom_minimum_size = clip.size
	parent.add_child(clip)

	var fill: TextureRect = TextureRect.new()
	fill.texture = gauge_texture
	fill.position = Vector2.ZERO
	fill.size = gauge_texture.get_size()
	fill.stretch_mode = TextureRect.STRETCH_SCALE
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(fill)


func _add_left_anchor_label(parent: Control, text: String, left_center_position: Vector2, label_size: Vector2, font_size: int) -> Label:
	return _add_label(parent, text, left_center_position - Vector2(0.0, label_size.y * 0.5), label_size, font_size, Color(0.96, 0.95, 0.90), HORIZONTAL_ALIGNMENT_LEFT)


func _add_right_anchor_label(parent: Control, text: String, right_center_position: Vector2, label_size: Vector2, font_size: int) -> Label:
	return _add_label(parent, text, right_center_position - Vector2(label_size.x, label_size.y * 0.5), label_size, font_size, Color(0.96, 0.95, 0.90), HORIZONTAL_ALIGNMENT_RIGHT)


func _add_label(
	parent: Control,
	text: String,
	top_left: Vector2,
	label_size: Vector2,
	font_size: int,
	color: Color,
	alignment: HorizontalAlignment,
	should_wrap: bool = false,
	center_override: Vector2 = Vector2.INF
) -> Label:
	var label: Label = _make_label(text, font_size, color, alignment, should_wrap)
	label.size = label_size
	if center_override != Vector2.INF:
		label.position = center_override - label_size * 0.5
	else:
		label.position = top_left
	parent.add_child(label)
	return label


func _make_label(
	text: String,
	font_size: int,
	color: Color,
	alignment: HorizontalAlignment,
	should_wrap: bool = false
) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if should_wrap else TextServer.AUTOWRAP_OFF
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if _display_font:
		label.add_theme_font_override("font", _display_font)
	return label


func _frame_texture(frame_set: String, sprite_name: String) -> Texture2D:
	var cache_key: String = "%s:%s" % [frame_set, sprite_name]
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key]

	var frame_data: Dictionary = _frame_sets.get(frame_set, {}).get(sprite_name, {})
	if frame_data.is_empty():
		return null

	var rect: Dictionary = frame_data.get("rect", {})
	var source_color_rect: Dictionary = frame_data.get("source_color_rect", {})
	var crop_width: int = int(rect.get("w", 0))
	var crop_height: int = int(rect.get("h", 0))

	if bool(frame_data.get("rotated", false)):
		if source_color_rect.is_empty():
			crop_width = int(rect.get("h", 0))
			crop_height = int(rect.get("w", 0))
		else:
			crop_width = int(source_color_rect.get("h", 0))
			crop_height = int(source_color_rect.get("w", 0))

	var atlas_image: Image = _atlas_images[frame_set]
	var cropped: Image = atlas_image.get_region(Rect2i(int(rect.get("x", 0)), int(rect.get("y", 0)), crop_width, crop_height))
	var final_image: Image = cropped
	if bool(frame_data.get("rotated", false)):
		final_image = _rotate_image_ccw(cropped)

	var original_size: Dictionary = frame_data.get("original_size", {})
	if not original_size.is_empty():
		var target_width := int(original_size.get("w", final_image.get_width()))
		var target_height := int(original_size.get("h", final_image.get_height()))
		var paste_x := int(source_color_rect.get("x", 0))
		var paste_y := int(source_color_rect.get("y", 0))
		var needs_padding := target_width != final_image.get_width() or target_height != final_image.get_height() or paste_x != 0 or paste_y != 0
		if needs_padding:
			var padded: Image = Image.create(target_width, target_height, false, Image.FORMAT_RGBA8)
			padded.fill(Color(0.0, 0.0, 0.0, 0.0))
			padded.blit_rect(final_image, Rect2i(0, 0, final_image.get_width(), final_image.get_height()), Vector2i(paste_x, paste_y))
			final_image = padded

	var texture: ImageTexture = ImageTexture.create_from_image(final_image)
	_texture_cache[cache_key] = texture
	return texture


func _rotate_image_ccw(image: Image) -> Image:
	var rotated: Image = Image.create(image.get_height(), image.get_width(), false, Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			rotated.set_pixel(y, image.get_width() - 1 - x, image.get_pixel(x, y))
	return rotated


func _ui(value: float) -> float:
	return value * DESIGN_SCALE


func _ui_point(x: float, y: float) -> Vector2:
	return Vector2(_ui(x), _ui(y))
