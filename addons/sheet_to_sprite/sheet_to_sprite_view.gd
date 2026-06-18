@tool
extends Control

const SheetListScript := preload("res://addons/sheet_to_sprite/ui/sheet_list.gd")
const SheetSelectScript := preload("res://addons/sheet_to_sprite/ui/sheet_select.gd")

var editor_plugin: EditorPlugin

var item_list: ItemList
var sheet_select: TextureRect
var file_dialog: EditorFileDialog
var input_width: SpinBox
var input_height: SpinBox
var input_offset_x: SpinBox
var input_offset_y: SpinBox
var info_label: Label
var wrapper: Control
var scroll_container: ScrollContainer

var setting_dict: Dictionary = {}
var last_selected := -1


func _ready() -> void:
	custom_minimum_size = Vector2(0, 240)
	_build_ui()
	_update_status("Add a sprite sheet, right-drag to select a cut, then press Create Sprite2D.")


func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color(0.11, 0.13, 0.18, 1.0)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var root := HBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 6)
	add_child(root)

	var left_panel := VBoxContainer.new()
	left_panel.custom_minimum_size = Vector2(220, 0)
	left_panel.add_theme_constant_override("separation", 4)
	root.add_child(left_panel)

	item_list = SheetListScript.new()
	item_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	item_list.fixed_icon_size = Vector2i(64, 64)
	item_list.item_selected.connect(_on_item_selected)
	item_list.sheet_file_dropped.connect(_add_sheet_path)
	left_panel.add_child(item_list)

	var left_buttons := HBoxContainer.new()
	left_panel.add_child(left_buttons)

	var add_button := Button.new()
	add_button.text = "Add Sheet"
	add_button.pressed.connect(_on_add_sheet_pressed)
	left_buttons.add_child(add_button)

	var remove_button := Button.new()
	remove_button.text = "Remove"
	remove_button.pressed.connect(_on_remove_pressed)
	left_buttons.add_child(remove_button)

	var right_panel := VBoxContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.add_theme_constant_override("separation", 4)
	root.add_child(right_panel)

	var toolbar := HBoxContainer.new()
	toolbar.add_theme_constant_override("separation", 6)
	right_panel.add_child(toolbar)

	var create_button := Button.new()
	create_button.text = "Create Sprite2D"
	create_button.pressed.connect(_on_create_sprite_pressed)
	toolbar.add_child(create_button)

	toolbar.add_child(_make_label("Cell W"))
	input_width = _make_spin(1, 2048, 16)
	input_width.value_changed.connect(_on_input_width_changed)
	toolbar.add_child(input_width)

	toolbar.add_child(_make_label("H"))
	input_height = _make_spin(1, 2048, 16)
	input_height.value_changed.connect(_on_input_height_changed)
	toolbar.add_child(input_height)

	toolbar.add_child(_make_label("Offset X"))
	input_offset_x = _make_spin(-2048, 2048, 0)
	input_offset_x.value_changed.connect(_on_input_offset_x_changed)
	toolbar.add_child(input_offset_x)

	toolbar.add_child(_make_label("Y"))
	input_offset_y = _make_spin(-2048, 2048, 0)
	input_offset_y.value_changed.connect(_on_input_offset_y_changed)
	toolbar.add_child(input_offset_y)

	info_label = Label.new()
	info_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	toolbar.add_child(info_label)

	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.add_child(panel)

	scroll_container = ScrollContainer.new()
	scroll_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(scroll_container)

	wrapper = Control.new()
	wrapper.custom_minimum_size = Vector2(512, 512)
	scroll_container.add_child(wrapper)

	sheet_select = SheetSelectScript.new()
	sheet_select.stretch_mode = TextureRect.STRETCH_KEEP
	sheet_select.mouse_filter = Control.MOUSE_FILTER_STOP
	sheet_select.selection_changed.connect(_on_selection_changed)
	wrapper.add_child(sheet_select)

	file_dialog = EditorFileDialog.new()
	file_dialog.file_mode = EditorFileDialog.FILE_MODE_OPEN_FILE
	file_dialog.access = EditorFileDialog.ACCESS_RESOURCES
	file_dialog.title = "Choose a sprite sheet"
	file_dialog.add_filter("*.png, *.jpg, *.jpeg, *.webp, *.svg ; Image files")
	file_dialog.file_selected.connect(_add_sheet_path)
	add_child(file_dialog)


func _make_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	return label


func _make_spin(min_value: float, max_value: float, value: float) -> SpinBox:
	var spin := SpinBox.new()
	spin.min_value = min_value
	spin.max_value = max_value
	spin.step = 1.0
	spin.value = value
	spin.custom_minimum_size = Vector2(72, 0)
	return spin


func _on_add_sheet_pressed() -> void:
	file_dialog.popup_centered_ratio(0.55)


func _add_sheet_path(file_path: String) -> void:
	var texture := load(file_path)
	if not texture is Texture2D:
		_update_status("Could not load texture: %s" % file_path)
		return

	for index in item_list.item_count:
		if item_list.get_item_metadata(index) == file_path:
			item_list.select(index)
			_on_item_selected(index)
			return

	item_list.add_item(file_path.get_file(), texture)
	var idx := item_list.item_count - 1
	item_list.set_item_metadata(idx, file_path)
	item_list.select(idx)
	_on_item_selected(idx)


func _on_remove_pressed() -> void:
	var selected_items := item_list.get_selected_items()
	if selected_items.is_empty():
		return

	for i in range(selected_items.size() - 1, -1, -1):
		var index: int = selected_items[i]
		item_list.remove_item(index)

	last_selected = -1
	sheet_select.texture = null
	wrapper.custom_minimum_size = Vector2(512, 512)
	_update_status("Sheet removed.")


func _on_item_selected(index: int) -> void:
	_save_current_settings()
	last_selected = index

	var file_path: String = str(item_list.get_item_metadata(index))
	var texture := load(file_path)
	if not texture is Texture2D:
		_update_status("Could not load texture: %s" % file_path)
		return

	sheet_select.texture = texture
	sheet_select.clear_selection()
	sheet_select.custom_minimum_size = texture.get_size()
	sheet_select.size = texture.get_size()
	wrapper.custom_minimum_size = texture.get_size()

	if setting_dict.has(file_path):
		_apply_setting(setting_dict[file_path])
	else:
		_apply_setting({
			"cell_width": sheet_select.cell_width,
			"cell_height": sheet_select.cell_height,
			"offset_x": sheet_select.offset_x,
			"offset_y": sheet_select.offset_y,
		})

	_update_status("Loaded %s (%s)." % [file_path.get_file(), str(texture.get_size())])


func _save_current_settings() -> void:
	if last_selected < 0 or last_selected >= item_list.item_count:
		return

	var file_path := str(item_list.get_item_metadata(last_selected))
	if file_path.is_empty():
		return

	setting_dict[file_path] = {
		"cell_width": sheet_select.cell_width,
		"cell_height": sheet_select.cell_height,
		"offset_x": sheet_select.offset_x,
		"offset_y": sheet_select.offset_y,
	}


func _apply_setting(setting: Dictionary) -> void:
	sheet_select.cell_width = int(setting.get("cell_width", 16))
	sheet_select.cell_height = int(setting.get("cell_height", 16))
	sheet_select.offset_x = int(setting.get("offset_x", 0))
	sheet_select.offset_y = int(setting.get("offset_y", 0))
	input_width.value = sheet_select.cell_width
	input_height.value = sheet_select.cell_height
	input_offset_x.value = sheet_select.offset_x
	input_offset_y.value = sheet_select.offset_y


func _on_input_width_changed(value: float) -> void:
	sheet_select.cell_width = int(value)


func _on_input_height_changed(value: float) -> void:
	sheet_select.cell_height = int(value)


func _on_input_offset_x_changed(value: float) -> void:
	sheet_select.offset_x = int(value)


func _on_input_offset_y_changed(value: float) -> void:
	sheet_select.offset_y = int(value)


func _on_selection_changed(region: Rect2) -> void:
	if region.has_area():
		_update_status("Selected region: %s" % str(region))
	else:
		_update_status("No region selected.")


func _on_create_sprite_pressed() -> void:
	var atlas_texture: AtlasTexture = sheet_select.get_selection_as_texture()
	if atlas_texture == null:
		_update_status("Select a sprite region first.")
		return

	if editor_plugin == null:
		_update_status("Editor plugin is not ready yet.")
		return

	var root := editor_plugin.get_editor_interface().get_edited_scene_root()
	if root == null:
		_update_status("Open a scene before creating a sprite.")
		return

	var parent: Node = root
	var selected_nodes := editor_plugin.get_editor_interface().get_selection().get_selected_nodes()
	if not selected_nodes.is_empty() and selected_nodes[0] is Node:
		parent = selected_nodes[0]

	var sprite := Sprite2D.new()
	sprite.name = _unique_child_name(parent, "AtlasCutout")
	sprite.texture = atlas_texture
	sprite.centered = false

	var undo_redo := editor_plugin.get_undo_redo()
	undo_redo.create_action("Create Sprite2D from sheet selection")
	undo_redo.add_do_method(parent, "add_child", sprite)
	undo_redo.add_do_property(sprite, "owner", root)
	undo_redo.add_do_reference(sprite)
	undo_redo.add_undo_method(parent, "remove_child", sprite)
	undo_redo.commit_action()

	editor_plugin.get_editor_interface().get_selection().clear()
	editor_plugin.get_editor_interface().get_selection().add_node(sprite)
	_update_status("Created %s from selected atlas region." % sprite.name)


func _unique_child_name(parent: Node, base_name: String) -> String:
	var candidate := base_name
	var index := 2
	while parent.has_node(candidate):
		candidate = "%s%d" % [base_name, index]
		index += 1
	return candidate


func _update_status(text: String) -> void:
	if info_label != null:
		info_label.text = text
