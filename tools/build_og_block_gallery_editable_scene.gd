extends SceneTree

const SOURCE_SCENE_PATH := "res://scenes/OGBlockGalleryScene.tscn"
const OUTPUT_SCENE_PATH := "res://scenes/OGBlockGalleryEditableScene.tscn"
const CANVAS_SIZE := Vector2(640.0, 2820.0)

var _source_root: Node = null
var _frames := 0


func _initialize() -> void:
	var source_scene := load(SOURCE_SCENE_PATH) as PackedScene
	if source_scene == null:
		push_error("Failed to load %s" % SOURCE_SCENE_PATH)
		quit(1)
		return
	_source_root = source_scene.instantiate()
	root.add_child(_source_root)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames < 2:
		return false
	_build_editable_scene()
	return true


func _build_editable_scene() -> void:
	if _source_root == null:
		push_error("Source root was not instantiated")
		quit(1)
		return

	var editable_root := Control.new()
	editable_root.name = "OGBlockGalleryEditableScene"
	editable_root.size = CANVAS_SIZE
	editable_root.custom_minimum_size = CANVAS_SIZE
	editable_root.layout_mode = 3
	editable_root.anchors_preset = Control.PRESET_TOP_LEFT

	for child in _source_root.get_children():
		var clone := child.duplicate(0)
		editable_root.add_child(clone)
		_set_owner_recursive(clone, editable_root)

	var packed := PackedScene.new()
	var pack_error := packed.pack(editable_root)
	if pack_error != OK:
		push_error("Failed to pack %s: %s" % [OUTPUT_SCENE_PATH, error_string(pack_error)])
		quit(1)
		return
	var save_error := ResourceSaver.save(packed, OUTPUT_SCENE_PATH)
	if save_error != OK:
		push_error("Failed to save %s: %s" % [OUTPUT_SCENE_PATH, error_string(save_error)])
		quit(1)
		return

	print("OG_BLOCK_GALLERY_EDITABLE_SCENE_OK output=%s" % ProjectSettings.globalize_path(OUTPUT_SCENE_PATH))
	editable_root.free()
	_source_root.free()
	quit(0)


func _set_owner_recursive(node: Node, owner: Node) -> void:
	node.owner = owner
	for child in node.get_children():
		_set_owner_recursive(child, owner)
