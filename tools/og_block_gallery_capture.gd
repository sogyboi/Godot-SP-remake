extends SceneTree

const EDITABLE_SCENE_PATH := "res://scenes/OGBlockGalleryEditableScene.tscn"
const FALLBACK_SCENE_PATH := "res://scenes/OGBlockGalleryScene.tscn"
const OUTPUT_PATH := "res://artifacts/screenshots/og_block_gallery_full.png"
const VIEW_SIZE := Vector2i(640, 3480)
const SECTION_OUTPUTS := [
	{"name": "og_block_gallery_base.png", "rect": Rect2i(0, 0, 640, 500)},
	{"name": "og_block_gallery_specials.png", "rect": Rect2i(0, 460, 640, 620)},
	{"name": "og_block_gallery_stage_gimmicks.png", "rect": Rect2i(0, 1000, 640, 660)},
	{"name": "og_block_gallery_timers_and_fixed.png", "rect": Rect2i(0, 1560, 640, 900)},
	{"name": "og_block_gallery_unresolved_and_rejected.png", "rect": Rect2i(0, 2340, 640, 760)},
	{"name": "og_block_gallery_extended_blocks.png", "rect": Rect2i(0, 1560, 640, 1540)},
]

var _node: Node = null
var _viewport: SubViewport = null
var _frames := 0


func _initialize() -> void:
	var scene_path := FALLBACK_SCENE_PATH
	var scene := load(scene_path) as PackedScene
	if scene == null:
		push_error("Failed to load %s" % scene_path)
		quit(1)
		return
	DisplayServer.window_set_size(VIEW_SIZE)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_size = VIEW_SIZE
	root.size = VIEW_SIZE
	_viewport = SubViewport.new()
	_viewport.size = VIEW_SIZE
	_viewport.transparent_bg = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_viewport)
	_node = scene.instantiate()
	if _node is Control:
		(_node as Control).size = Vector2(VIEW_SIZE)
		(_node as Control).custom_minimum_size = Vector2(VIEW_SIZE)
	_viewport.add_child(_node)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames < 30:
		return false
	_capture_and_quit()
	return true


func _capture_and_quit() -> void:
	if _node == null:
		push_error("Capture scene was not instantiated")
		quit(1)
		return
	var missing: Array = []
	var card_count := 0
	if _node.has_method("debug_missing_assets"):
		missing = _node.debug_missing_assets()
	if _node.has_method("debug_card_count"):
		card_count = int(_node.debug_card_count())
	else:
		card_count = _count_cards(_node)
	var image := (_viewport.get_texture() if _viewport != null else root.get_texture()).get_image()
	image.resize(VIEW_SIZE.x, VIEW_SIZE.y, Image.INTERPOLATE_LANCZOS)
	var output_abs := ProjectSettings.globalize_path(OUTPUT_PATH)
	DirAccess.make_dir_recursive_absolute(output_abs.get_base_dir())
	var err := image.save_png(OUTPUT_PATH)
	if err != OK:
		push_error("Failed to save capture: %s (%s)" % [OUTPUT_PATH, err])
		quit(1)
		return
	_save_section_images(image)
	print("OG_BLOCK_GALLERY_CAPTURE_OK cards=%d missing=%s output=%s" % [card_count, JSON.stringify(missing), output_abs])
	quit(0)


func _count_cards(node: Node) -> int:
	var count := 0
	if node is PanelContainer:
		count += 1
	for child in node.get_children():
		count += _count_cards(child)
	return count


func _save_section_images(image: Image) -> void:
	var output_abs := ProjectSettings.globalize_path(OUTPUT_PATH)
	var output_dir := output_abs.get_base_dir()
	for section in SECTION_OUTPUTS:
		var rect: Rect2i = section.get("rect", Rect2i())
		rect.size.x = mini(rect.size.x, image.get_width() - rect.position.x)
		rect.size.y = mini(rect.size.y, image.get_height() - rect.position.y)
		if rect.size.x <= 0 or rect.size.y <= 0:
			continue
		var section_image := image.get_region(rect)
		var name := String(section.get("name", "section.png"))
		section_image.save_png(output_dir.path_join(name))
