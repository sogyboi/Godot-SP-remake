@tool
class_name CustomAnimationFrame
extends Resource

@export var texture: Texture2D:
	set(value):
		texture = value
		emit_changed()

@export_category("Transform")
@export var flip_h: bool = false:
	set(value):
		flip_h = value
		emit_changed()
		
@export var flip_v: bool = false:
	set(value):
		flip_v = value
		emit_changed()
		
@export_range(0, 360, 0.1, "or_greater", "or_less", "radians_as_degrees") var rotation_degrees: float = 0.0:
	set(value):
		rotation_degrees = value
		emit_changed()

@export_category("Offset")
@export var position_offset: Vector2 = Vector2.ZERO:
	set(value):
		position_offset = value
		emit_changed()
