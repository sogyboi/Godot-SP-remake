extends SceneTree

const TARGET_SCENE_PATH := "res://scenes/EvolveMenuScreen.tscn"
const LEGACY_SCENE_PATH := "res://scenes/MainMenuLegacyEvolve.tscn"
const LEGACY_NODE_PATH := "CastleScreen/EvolveMenu"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var target_scene := load(TARGET_SCENE_PATH) as PackedScene
	var legacy_scene := load(LEGACY_SCENE_PATH) as PackedScene
	if target_scene == null or legacy_scene == null:
		push_error("Missing evolve scene resources.")
		quit(1)
		return

	var target_root := target_scene.instantiate()
	var legacy_root_scene := legacy_scene.instantiate()
	var legacy_menu := legacy_root_scene.get_node_or_null(LEGACY_NODE_PATH) as Node2D
	if target_root == null or legacy_menu == null:
		push_error("Could not find legacy evolve menu node.")
		quit(1)
		return

	var old_visual := target_root.get_node_or_null("LegacyVisualRoot")
	if old_visual != null:
		target_root.remove_child(old_visual)
		old_visual.queue_free()

	var visual_root := legacy_menu.duplicate(Node.DUPLICATE_SIGNALS | Node.DUPLICATE_GROUPS) as Node2D
	visual_root.name = "LegacyVisualRoot"
	visual_root.position = Vector2(320.0, 600.0)
	visual_root.scale = Vector2.ONE
	visual_root.rotation = 0.0
	visual_root.visible = true
	visual_root.z_index = 0
	visual_root.z_as_relative = false

	_prepare_legacy_visuals(visual_root)
	target_root.add_child(visual_root)
	target_root.move_child(visual_root, 2)
	_set_owned_by_root(visual_root, target_root)

	var packed := PackedScene.new()
	var pack_result := packed.pack(target_root)
	if pack_result != OK:
		push_error("Could not pack updated evolve menu scene: %s" % pack_result)
		quit(1)
		return
	var save_result := ResourceSaver.save(packed, TARGET_SCENE_PATH)
	if save_result != OK:
		push_error("Could not save updated evolve menu scene: %s" % save_result)
		quit(1)
		return
	print("LEGACY_EVOLVE_VISUALS_INJECTED")
	quit(0)


func _prepare_legacy_visuals(root: Node2D) -> void:
	root.set_meta("codex_note", "Recovered old MainMenu evolve screen. Move this Node2D or its children in the editor to tune the legacy layout.")
	root.set_meta("legacy_source_scene", LEGACY_SCENE_PATH)

	var old_close := root.get_node_or_null("X BUTTON TO BACK OUT OF THE MENU TO THE MAINMENU OR CANCEL THE SELL CARD SELECTION AND BACKING OUT OF SELL MODE2") as CanvasItem
	if old_close != null:
		old_close.visible = false
	var old_button := root.get_node_or_null("Evolve Button press to enitiate evolve") as CanvasItem
	if old_button != null:
		old_button.modulate = Color(1.0, 1.0, 1.0, 0.86)

	var temple := root.get_node_or_null("TempleBg") as Node2D
	if temple != null:
		temple.visible = true
		_hide_canvas_item(temple.get_node_or_null("card fusing golw effect") as CanvasItem)
		_hide_canvas_item(temple.get_node_or_null("card size full glow") as CanvasItem)
		_hide_canvas_item(temple.get_node_or_null("card fusing lighting effect") as CanvasItem)
		_hide_canvas_item(temple.get_node_or_null("Card001 template") as CanvasItem)
		_hide_canvas_item(temple.get_node_or_null("Card001 template2") as CanvasItem)


func _hide_canvas_item(item: CanvasItem) -> void:
	if item == null:
		return
	item.visible = false
	item.modulate = Color(1.0, 1.0, 1.0, 0.0)


func _set_owned_by_root(node: Node, root: Node) -> void:
	node.owner = root
	for child in node.get_children():
		_set_owned_by_root(child, root)
