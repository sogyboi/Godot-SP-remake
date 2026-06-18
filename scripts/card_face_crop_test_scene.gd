extends Control

const CardFaceCropCatalogScript := preload("res://scripts/card_face_crop_catalog.gd")
const CardFacePortraitScript := preload("res://scripts/card_face_portrait.gd")
const BATTLE_FONT := preload("res://ref/assets/russia.ttf")

const CANVAS_SIZE := Vector2(640.0, 1136.0)
const CONTENT_WIDTH := 604.0
const SAMPLE_CARD_IDS := [1, 2, 3, 4, 64, 76, 128, 329, 401, 523, 724, 9999]
const CROP_SETS := ["face", "facecut", "face_battle"]

var _catalog: RefCounted = CardFaceCropCatalogScript.new()
var _selected_card_id := 1
var _id_input: LineEdit = null
var _status_label: Label = null
var _selected_body: VBoxContainer = null
var _sample_grid: GridContainer = null


func _ready() -> void:
	name = "CardFaceCropTestScene"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	custom_minimum_size = CANVAS_SIZE
	_build_scene()
	_select_card(_selected_card_id)


func debug_selected_card_id() -> int:
	return _selected_card_id


func debug_card_count() -> int:
	return SAMPLE_CARD_IDS.size()


func debug_crop_texture_count() -> int:
	return _count_crop_textures(self)


func debug_missing_assets() -> Array:
	var missing: Array = []
	for card_id in SAMPLE_CARD_IDS:
		var info: Dictionary = _catalog.call("get_crop_debug_info", card_id, "face")
		if bool(info.get("used_fallback", false)):
			missing.append({
				"card_id": card_id,
				"resolved_card_id": int(info.get("resolved_card_id", 0)),
				"reason": String(info.get("fallback_reason", info.get("reason", ""))),
			})
	return missing


func debug_select_card(card_id: int) -> void:
	_select_card(card_id)


func _build_scene() -> void:
	var background := ColorRect.new()
	background.color = Color(0.08, 0.08, 0.075, 1.0)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var scroll := ScrollContainer.new()
	scroll.name = "ScrollRoot"
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	add_child(scroll)

	var content_margin := MarginContainer.new()
	content_margin.name = "ContentMargin"
	content_margin.add_theme_constant_override("margin_left", 18)
	content_margin.add_theme_constant_override("margin_right", 18)
	content_margin.add_theme_constant_override("margin_top", 18)
	content_margin.add_theme_constant_override("margin_bottom", 22)
	content_margin.custom_minimum_size = Vector2(CONTENT_WIDTH, 0.0)
	scroll.add_child(content_margin)

	var content := VBoxContainer.new()
	content.name = "Content"
	content.add_theme_constant_override("separation", 14)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_margin.add_child(content)

	content.add_child(_build_header())
	_selected_body = VBoxContainer.new()
	_selected_body.name = "SelectedCardBreakdown"
	_selected_body.add_theme_constant_override("separation", 10)
	content.add_child(_section_panel("Selected card", _selected_body))
	content.add_child(_build_sample_grid_section())


func _build_header() -> Control:
	var body := VBoxContainer.new()
	body.name = "HeaderBody"
	body.add_theme_constant_override("separation", 10)

	var title := _make_label("OG CARD FACE CROPS", 24, Color(1.0, 0.86, 0.38, 1.0))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(title)

	var summary: Dictionary = _catalog.call("get_manifest_summary")
	var sets: Dictionary = summary.get("sets", {})
	_status_label = _make_label(
		"face %d | facecut %d | battle %d" % [
			_entry_count(sets, "face"),
			_entry_count(sets, "facecut"),
			_entry_count(sets, "face_battle"),
		],
		12,
		Color(0.78, 0.78, 0.7, 1.0)
	)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(_status_label)

	var controls := HBoxContainer.new()
	controls.name = "CardIdControls"
	controls.add_theme_constant_override("separation", 8)
	controls.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(controls)

	var previous := _make_button("<")
	previous.custom_minimum_size = Vector2(44.0, 38.0)
	previous.pressed.connect(_select_previous_card)
	controls.add_child(previous)

	_id_input = LineEdit.new()
	_id_input.name = "CardIdInput"
	_id_input.custom_minimum_size = Vector2(142.0, 38.0)
	_id_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_id_input.add_theme_font_override("font", BATTLE_FONT)
	_id_input.add_theme_font_size_override("font_size", 16)
	_id_input.text_submitted.connect(_select_card_from_text)
	controls.add_child(_id_input)

	var go := _make_button("VIEW")
	go.custom_minimum_size = Vector2(76.0, 38.0)
	go.pressed.connect(_select_card_from_input)
	controls.add_child(go)

	var next := _make_button(">")
	next.custom_minimum_size = Vector2(44.0, 38.0)
	next.pressed.connect(_select_next_card)
	controls.add_child(next)

	return _section_panel("", body)


func _build_sample_grid_section() -> Control:
	var body := VBoxContainer.new()
	body.name = "SampleGridBody"
	body.add_theme_constant_override("separation", 8)
	_sample_grid = GridContainer.new()
	_sample_grid.name = "SampleGrid"
	_sample_grid.columns = 3
	_sample_grid.add_theme_constant_override("h_separation", 8)
	_sample_grid.add_theme_constant_override("v_separation", 8)
	body.add_child(_sample_grid)
	for card_id in SAMPLE_CARD_IDS:
		_sample_grid.add_child(_build_sample_tile(card_id))
	return _section_panel("Sample cards", body)


func _rebuild_selected_card() -> void:
	if _selected_body == null:
		return
	for child in _selected_body.get_children():
		child.queue_free()

	var hero_row := HBoxContainer.new()
	hero_row.name = "HeroRow"
	hero_row.add_theme_constant_override("separation", 12)
	_selected_body.add_child(hero_row)

	hero_row.add_child(_build_full_card_panel(_selected_card_id))

	var crops := VBoxContainer.new()
	crops.name = "CropPreviewColumn"
	crops.add_theme_constant_override("separation", 8)
	crops.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_row.add_child(crops)
	crops.add_child(_build_crop_preview(_selected_card_id, "face", Vector2(94.0, 94.0), "friend square"))
	crops.add_child(_build_crop_preview(_selected_card_id, "facecut", Vector2(78.0, 142.0), "profile strip"))
	crops.add_child(_build_crop_preview(_selected_card_id, "face_battle", Vector2(190.0, 64.0), "battle banner"))

	_selected_body.add_child(_build_mock_friend_row(_selected_card_id))
	_selected_body.add_child(_build_mock_player_profile(_selected_card_id))
	_selected_body.add_child(_build_debug_line(_selected_card_id))


func _build_full_card_panel(card_id: int) -> Control:
	var box := VBoxContainer.new()
	box.name = "FullCardPanel"
	box.add_theme_constant_override("separation", 6)
	box.custom_minimum_size = Vector2(178.0, 0.0)

	var art := TextureRect.new()
	art.name = "FullCardArt"
	art.custom_minimum_size = Vector2(170.0, 218.0)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture = _catalog.call("get_card_art_texture", card_id) as Texture2D
	box.add_child(_framed_control(art, Color(0.12, 0.12, 0.11, 1.0), Color(0.44, 0.36, 0.18, 1.0)))

	var label := _make_label("card_%03d.jpg" % card_id, 12, Color(0.86, 0.78, 0.55, 1.0))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(label)
	return box


func _build_crop_preview(card_id: int, crop_set: String, preview_size: Vector2, caption: String) -> Control:
	var row := HBoxContainer.new()
	row.name = "%sPreview" % crop_set.capitalize()
	row.add_theme_constant_override("separation", 8)

	var portrait := _make_portrait(card_id, crop_set, preview_size)
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(_framed_control(portrait, Color(0.04, 0.045, 0.04, 1.0), Color(0.57, 0.45, 0.18, 1.0)))

	var info: Dictionary = _catalog.call("get_crop_debug_info", card_id, crop_set)
	var copy := VBoxContainer.new()
	copy.name = "Copy"
	copy.add_theme_constant_override("separation", 2)
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_child(_make_label(crop_set, 14, Color(1.0, 0.88, 0.42, 1.0)))
	copy.add_child(_make_label(caption, 10, Color(0.68, 0.68, 0.6, 1.0)))
	copy.add_child(_make_label("raw %s  scaled %s" % [_rect_text(info.get("raw_rect", [])), _rect_text(info.get("scaled_rect", []))], 9, Color(0.52, 0.78, 0.7, 1.0)))
	if bool(info.get("used_fallback", false)):
		copy.add_child(_make_label("fallback card %03d" % int(info.get("resolved_card_id", 0)), 9, Color(1.0, 0.55, 0.42, 1.0)))
	row.add_child(copy)
	return row


func _build_mock_friend_row(card_id: int) -> Control:
	var row := HBoxContainer.new()
	row.name = "MockFriendRow"
	row.add_theme_constant_override("separation", 10)
	row.custom_minimum_size = Vector2(0.0, 76.0)

	var portrait := _make_portrait(card_id, "face", Vector2(54.0, 54.0))
	row.add_child(_framed_control(portrait, Color(0.02, 0.03, 0.025, 1.0), Color(0.9, 0.72, 0.27, 1.0)))

	var copy := VBoxContainer.new()
	copy.name = "FriendCopy"
	copy.add_theme_constant_override("separation", 2)
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_child(_make_label("Friend row avatar", 14, Color(0.95, 0.88, 0.62, 1.0)))
	copy.add_child(_make_label("leaderCard:%d  LV 50  FORCE 9001" % card_id, 10, Color(0.68, 0.74, 0.66, 1.0)))
	row.add_child(copy)
	return _framed_control(row, Color(0.12, 0.105, 0.075, 1.0), Color(0.36, 0.29, 0.16, 1.0))


func _build_mock_player_profile(card_id: int) -> Control:
	var row := HBoxContainer.new()
	row.name = "MockPlayerProfile"
	row.add_theme_constant_override("separation", 12)
	row.custom_minimum_size = Vector2(0.0, 94.0)

	var portrait := _make_portrait(card_id, "face", Vector2(68.0, 68.0))
	row.add_child(_framed_control(portrait, Color(0.02, 0.03, 0.025, 1.0), Color(0.62, 0.86, 0.58, 1.0)))

	var copy := VBoxContainer.new()
	copy.name = "ProfileCopy"
	copy.add_theme_constant_override("separation", 3)
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_child(_make_label("Player profile avatar", 15, Color(0.72, 0.95, 0.68, 1.0)))
	copy.add_child(_make_label("future profile_card_id:%d" % card_id, 10, Color(0.64, 0.74, 0.64, 1.0)))
	copy.add_child(_make_label("uses the same CardFacePortrait control", 9, Color(0.52, 0.58, 0.54, 1.0)))
	row.add_child(copy)
	return _framed_control(row, Color(0.075, 0.115, 0.085, 1.0), Color(0.25, 0.42, 0.24, 1.0))


func _build_debug_line(card_id: int) -> Control:
	var info: Dictionary = _catalog.call("get_crop_debug_info", card_id, "face")
	var source := String(info.get("source_path", ""))
	var label := _make_label("%s | source %s | size %s" % [String(info.get("mode", "crop")), source.get_file(), str(info.get("source_size", []))], 10, Color(0.58, 0.63, 0.58, 1.0))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _build_sample_tile(card_id: int) -> Control:
	var tile_body := VBoxContainer.new()
	tile_body.name = "SampleCard%03d" % card_id
	tile_body.add_theme_constant_override("separation", 5)
	tile_body.custom_minimum_size = Vector2(188.0, 168.0)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	tile_body.add_child(top)

	var art := TextureRect.new()
	art.name = "MiniArt"
	art.custom_minimum_size = Vector2(56.0, 72.0)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture = _catalog.call("get_card_art_texture", card_id) as Texture2D
	top.add_child(art)

	var portrait := _make_portrait(card_id, "face", Vector2(58.0, 58.0))
	top.add_child(_framed_control(portrait, Color(0.02, 0.025, 0.02, 1.0), Color(0.54, 0.44, 0.2, 1.0)))

	var info: Dictionary = _catalog.call("get_crop_debug_info", card_id, "face")
	tile_body.add_child(_make_label("CARD %03d" % card_id, 12, Color(0.94, 0.84, 0.48, 1.0)))
	tile_body.add_child(_make_label(_sample_status_text(info), 9, Color(0.62, 0.76, 0.68, 1.0)))

	var view := _make_button("VIEW")
	view.custom_minimum_size = Vector2(0.0, 30.0)
	view.pressed.connect(_select_card.bind(card_id))
	tile_body.add_child(view)

	return _framed_control(tile_body, Color(0.105, 0.1, 0.085, 1.0), Color(0.28, 0.24, 0.16, 1.0))


func _make_portrait(card_id: int, crop_set: String, minimum_size: Vector2) -> TextureRect:
	var portrait := CardFacePortraitScript.new() as TextureRect
	portrait.custom_minimum_size = minimum_size
	portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	portrait.call("set_card_id", card_id, crop_set)
	return portrait


func _section_panel(title: String, body: Control) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "%sSection" % title.replace(" ", "") if title != "" else "HeaderSection"
	panel.add_theme_stylebox_override("panel", _style(Color(0.15, 0.14, 0.12, 0.96), Color(0.47, 0.38, 0.18, 1.0), 2, 6))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)

	if title == "":
		margin.add_child(body)
		return panel

	var wrapper := VBoxContainer.new()
	wrapper.add_theme_constant_override("separation", 8)
	margin.add_child(wrapper)
	wrapper.add_child(_make_label(title.to_upper(), 15, Color(1.0, 0.82, 0.34, 1.0)))
	wrapper.add_child(body)
	return panel


func _framed_control(child: Control, fill: Color, border: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(fill, border, 2, 4))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 4)
	margin.add_theme_constant_override("margin_right", 4)
	margin.add_theme_constant_override("margin_top", 4)
	margin.add_theme_constant_override("margin_bottom", 4)
	panel.add_child(margin)
	margin.add_child(child)
	return panel


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", BATTLE_FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = false
	return label


func _make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_override("font", BATTLE_FONT)
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_color_override("font_color", Color(0.98, 0.88, 0.52, 1.0))
	button.add_theme_stylebox_override("normal", _style(Color(0.12, 0.105, 0.08, 1.0), Color(0.48, 0.39, 0.16, 1.0), 2, 4))
	button.add_theme_stylebox_override("hover", _style(Color(0.18, 0.145, 0.08, 1.0), Color(0.9, 0.7, 0.24, 1.0), 2, 4))
	button.add_theme_stylebox_override("pressed", _style(Color(0.08, 0.075, 0.06, 1.0), Color(0.94, 0.78, 0.32, 1.0), 2, 4))
	return button


func _style(fill: Color, border: Color, border_width: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.border_width_left = border_width
	style.border_width_top = border_width
	style.border_width_right = border_width
	style.border_width_bottom = border_width
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	return style


func _select_card(card_id: int) -> void:
	_selected_card_id = max(1, card_id)
	if _id_input != null:
		_id_input.text = str(_selected_card_id)
	_rebuild_selected_card()


func _select_previous_card() -> void:
	_select_card(max(1, _selected_card_id - 1))


func _select_next_card() -> void:
	_select_card(_selected_card_id + 1)


func _select_card_from_input() -> void:
	_select_card_from_text(_id_input.text if _id_input != null else "")


func _select_card_from_text(text: String) -> void:
	var clean := text.strip_edges()
	if clean.is_valid_int():
		_select_card(int(clean))


func _entry_count(sets: Dictionary, crop_set: String) -> int:
	var set_data: Dictionary = sets.get(crop_set, {})
	return int(set_data.get("entry_count", 0))


func _rect_text(value: Variant) -> String:
	if value is Array and value.size() >= 4:
		return "%d,%d,%d,%d" % [int(value[0]), int(value[1]), int(value[2]), int(value[3])]
	return "n/a"


func _sample_status_text(info: Dictionary) -> String:
	if bool(info.get("used_fallback", false)):
		return "fallback -> %03d" % int(info.get("resolved_card_id", 0))
	return "raw %s" % _rect_text(info.get("raw_rect", []))


func _count_crop_textures(node: Node) -> int:
	var count := 0
	if node.has_method("debug_crop_info") and node is TextureRect and (node as TextureRect).texture != null:
		count += 1
	for child in node.get_children():
		count += _count_crop_textures(child)
	return count
