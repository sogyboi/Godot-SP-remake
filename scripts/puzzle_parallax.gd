@tool
extends Node2D

const ART_WIDTH := 642.0
const BACKGROUND_Z_INDEX := -1000
const LAYER_REGIONS := {
	"LayerGround sprites_partymembers are standing on this": Rect2(0, 0, 642, 304),
	"LayerSky": Rect2(0, 0, 642, 304),
	"LayerMid": Rect2(0, 306, 642, 178),
	"LayerFore": Rect2(0, 486, 642, 178),
	"LayerFar": Rect2(0, 666, 642, 178),
	"LayerBack": Rect2(0, 846, 642, 178),
}
const LAYER_SPEEDS := {
	# Ground/closest layer and mid layer should lock together.
	"LayerGround sprites_partymembers are standing on this": 1.0,
	"LayerSky": 1.0,
	"LayerMid": 1.0,
	"LayerFore": 0.56,
	"LayerFar": 0.32,
	"LayerBack": 0.16,
}
const DEFAULT_LAYER_ORDER := [
	{
		"name": "LayerGround sprites_partymembers are standing on this",
	},
	{
		"name": "LayerMid",
	},
	{
		"name": "LayerFore",
	},
	{
		"name": "LayerFar",
	},
	{
		"name": "LayerBack",
	},
]

@export var bg_texture: Texture2D:
	set(value):
		bg_texture = value
		if is_inside_tree():
			_setup_layers()

@export var transition_distance := 940.0
# The manager is rotated in the scene, so negative local Y scrolls left-to-right on screen.
@export var horizontal_direction := -1.0
@export var repeat_overlap := 8.0
@export var snap_transition_to_whole_repeat := true
@export_range(1, 8, 1) var repeat_times = 4:
	set(value):
		repeat_times = clampi(int(value), 1, 8)
@export var auto_slice_textures := true

var layers: Array = []
var parallax_offset := 0.0:
	set(value):
		parallax_offset = value
		_apply_parallax_offset()


func _ready() -> void:
	z_index = BACKGROUND_Z_INDEX
	z_as_relative = false
	_setup_layers()


func _setup_layers() -> void:
	layers.clear()
	var parallax_children := _get_parallax_children()
	if parallax_children.is_empty():
		for definition in DEFAULT_LAYER_ORDER:
			var layer := _get_or_create_layer(String(definition["name"]))
			var sprite := _get_or_create_sprite(layer)
			_configure_layer(layer, sprite)
		parallax_children = _get_parallax_children()

	for child in parallax_children:
		var layer := child as Parallax2D
		if layer == null:
			continue
		var sprite := _get_or_create_sprite(layer)
		_configure_layer(layer, sprite)
		layers.append({
			"layer": layer,
			"base_scroll": layer.scroll_offset,
			"speed": _speed_for_layer(layer),
		})
	_apply_parallax_offset()


func _get_parallax_children() -> Array:
	var parallax_children: Array = []
	for child in get_children():
		if child is Parallax2D:
			parallax_children.append(child)
	return parallax_children


func _get_or_create_layer(layer_name: String) -> Parallax2D:
	var layer := get_node_or_null(layer_name) as Parallax2D
	if layer != null:
		return layer

	layer = Parallax2D.new()
	layer.name = layer_name
	add_child(layer)
	if Engine.is_editor_hint():
		layer.owner = owner
	return layer


func _get_or_create_sprite(layer: Parallax2D) -> Sprite2D:
	var sprite := layer.get_node_or_null("Sprite2D") as Sprite2D
	if sprite != null:
		return sprite

	sprite = _find_first_sprite(layer)
	if sprite != null:
		return sprite

	sprite = Sprite2D.new()
	sprite.name = "Sprite2D"
	layer.add_child(sprite)
	if Engine.is_editor_hint():
		sprite.owner = owner
	_copy_existing_layer_transform(sprite)
	return sprite


func _find_first_sprite(parent: Node) -> Sprite2D:
	if parent == null:
		return null
	for child in parent.get_children():
		var sprite := child as Sprite2D
		if sprite != null:
			return sprite
	return null


func _configure_layer(layer: Parallax2D, sprite: Sprite2D) -> void:
	layer.repeat_size = Vector2(0.0, _repeat_step())
	layer.repeat_times = repeat_times
	layer.z_as_relative = true

	sprite.z_as_relative = true
	var layer_name := String(layer.name)
	if auto_slice_textures and bg_texture != null and LAYER_REGIONS.has(layer_name):
		var atlas := AtlasTexture.new()
		atlas.atlas = bg_texture
		atlas.region = LAYER_REGIONS[layer_name]
		sprite.texture = atlas


func _speed_for_layer(layer: Parallax2D) -> float:
	var layer_name := String(layer.name)
	if LAYER_SPEEDS.has(layer_name):
		return float(LAYER_SPEEDS[layer_name])
	return 0.16


func _copy_existing_layer_transform(sprite: Sprite2D) -> void:
	var source := _find_first_sprite(get_node_or_null("LayerFore"))
	if source == null:
		source = _find_first_sprite(get_node_or_null("LayerMid"))
	if source == null:
		return
	sprite.position = source.position
	sprite.rotation = source.rotation
	sprite.scale = source.scale
	sprite.centered = source.centered
	sprite.offset = source.offset


func _apply_parallax_offset() -> void:
	for data in layers:
		var layer := data["layer"] as Parallax2D
		if layer == null:
			continue
		var base_scroll: Vector2 = data["base_scroll"]
		var speed := float(data["speed"])
		layer.scroll_offset = base_scroll + Vector2(0.0, parallax_offset * horizontal_direction * speed)


func _repeat_step() -> float:
	return maxf(1.0, ART_WIDTH - repeat_overlap)


func _transition_step() -> float:
	if not snap_transition_to_whole_repeat:
		return transition_distance
	var repeat_step := _repeat_step()
	return repeat_step * maxf(1.0, ceilf(transition_distance / repeat_step))


func play_transition(duration: float = 1.0) -> Tween:
	var tween := create_tween()
	tween.tween_property(self, "parallax_offset", parallax_offset + _transition_step(), duration).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	return tween
