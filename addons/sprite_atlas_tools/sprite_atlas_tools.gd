@tool
extends EditorPlugin

const MENU_ITEM_NAME := "Sprite2D: Convert Selected Texture to AtlasTexture"
const COMMAND_NAME := "Sprite2D: Convert Selected Texture to AtlasTexture"
const COMMAND_KEY := "sprite_atlas_tools/convert_selected_sprite2d_to_atlas_texture"

var command_palette: EditorCommandPalette


func _enter_tree() -> void:
	set_process_shortcut_input(true)
	add_tool_menu_item(MENU_ITEM_NAME, Callable(self, "_convert_selected_sprites_to_atlas"))

	command_palette = get_editor_interface().get_command_palette()
	if command_palette != null:
		command_palette.add_command(COMMAND_NAME, COMMAND_KEY, Callable(self, "_convert_selected_sprites_to_atlas"))


func _exit_tree() -> void:
	set_process_shortcut_input(false)
	remove_tool_menu_item(MENU_ITEM_NAME)

	if command_palette != null:
		command_palette.remove_command(COMMAND_KEY)
		command_palette = null


func _shortcut_input(event: InputEvent) -> void:
	if not _is_convert_shortcut(event):
		return
	if _is_text_input_focused():
		return

	_convert_selected_sprites_to_atlas()
	get_viewport().set_input_as_handled()


func _convert_selected_sprites_to_atlas() -> void:
	var selected_nodes := get_editor_interface().get_selection().get_selected_nodes()
	var sprites: Array[Sprite2D] = []

	for node in selected_nodes:
		if node is Sprite2D:
			sprites.append(node)

	if sprites.is_empty():
		push_warning("Sprite Atlas Tools: select at least one Sprite2D node first.")
		return

	var conversions: Array[Dictionary] = []

	for sprite in sprites:
		var source_texture := sprite.texture
		if source_texture == null:
			push_warning("Sprite Atlas Tools: '%s' has no texture." % sprite.name)
			continue

		if source_texture is AtlasTexture:
			push_warning("Sprite Atlas Tools: '%s' already uses an AtlasTexture." % sprite.name)
			continue

		var atlas_texture := AtlasTexture.new()
		atlas_texture.atlas = source_texture
		atlas_texture.region = _region_for_sprite(sprite, source_texture)
		atlas_texture.filter_clip = true
		atlas_texture.resource_name = "%s AtlasTexture" % sprite.name

		conversions.append({
			"sprite": sprite,
			"source_texture": source_texture,
			"atlas_texture": atlas_texture,
			"region_enabled": sprite.region_enabled,
		})

	if conversions.is_empty():
		return

	var undo_redo := get_undo_redo()
	undo_redo.create_action("Convert Sprite2D Texture to AtlasTexture")

	for conversion in conversions:
		var sprite: Sprite2D = conversion["sprite"]
		undo_redo.add_do_property(sprite, "texture", conversion["atlas_texture"])
		undo_redo.add_undo_property(sprite, "texture", conversion["source_texture"])

		if bool(conversion["region_enabled"]):
			undo_redo.add_do_property(sprite, "region_enabled", false)
			undo_redo.add_undo_property(sprite, "region_enabled", true)

	undo_redo.commit_action()
	_focus_converted_atlas(conversions[0]["atlas_texture"])
	print("Sprite Atlas Tools: converted %d Sprite2D node(s) to AtlasTexture." % conversions.size())


func _is_convert_shortcut(event: InputEvent) -> bool:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if not key_event.pressed or key_event.is_echo():
			return false
		if key_event.ctrl_pressed or key_event.alt_pressed or key_event.shift_pressed or key_event.meta_pressed:
			return false
		return key_event.keycode == KEY_B or key_event.physical_keycode == KEY_B

	if event is InputEventJoypadButton:
		var joypad_event := event as InputEventJoypadButton
		return joypad_event.pressed and joypad_event.button_index == JOY_BUTTON_B

	return false


func _is_text_input_focused() -> bool:
	var focus_owner := get_editor_interface().get_base_control().get_viewport().gui_get_focus_owner()
	return focus_owner is LineEdit or focus_owner is TextEdit


func _focus_converted_atlas(atlas_texture: AtlasTexture) -> void:
	if atlas_texture == null:
		return

	var editor_interface := get_editor_interface()
	editor_interface.edit_resource(atlas_texture)
	editor_interface.inspect_object(atlas_texture, "region", true)


func _region_for_sprite(sprite: Sprite2D, source_texture: Texture2D) -> Rect2:
	if sprite.region_enabled and sprite.region_rect.size.x > 0.0 and sprite.region_rect.size.y > 0.0:
		return sprite.region_rect

	return Rect2(Vector2.ZERO, source_texture.get_size())
