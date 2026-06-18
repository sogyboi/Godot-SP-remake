@tool
extends EditorPlugin

const SheetToSpriteView := preload("res://addons/sheet_to_sprite/sheet_to_sprite_view.gd")

var plugin_view: Control


func _enter_tree() -> void:
	plugin_view = SheetToSpriteView.new()
	plugin_view.editor_plugin = self
	add_control_to_bottom_panel(plugin_view, "Sheet To Sprite")


func _exit_tree() -> void:
	if plugin_view != null:
		remove_control_from_bottom_panel(plugin_view)
		plugin_view.queue_free()
		plugin_view = null
