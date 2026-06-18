extends SceneTree

const OUTPUT_PATH := "res://archive/unused_scenes_2026_04_29/BattleSceneIDAReconstruction.tscn"
const SCRIPT_PATH := "res://scripts/battle_scene_ida_reconstruction.gd"
const VIEW_SIZE := Vector2(640.0, 1136.0)
const FIELD_ART_SIZE := Vector2(642.0, 1024.0)
const FIELD_ROOT_Y := 826.6667
const FIELD_LAYERS := [
	{"name": "Layer0Slow", "region_y": 846.0, "height": 178.0},
	{"name": "Layer1Mid", "region_y": 666.0, "height": 178.0},
	{"name": "Layer2Fast", "region_y": 486.0, "height": 178.0},
	{"name": "Layer3Fast", "region_y": 306.0, "height": 178.0},
]
const BOARD_ROWS := 7
const BOARD_COLUMNS := 5
const BOARD_BEGIN := Vector2(28.5, 228.3)
const BOARD_SECOND := Vector2(28.5, 203.0)
const BLOCK_STEP_X := 43.7
const BLOCK_STEP_Y := 25.3
const USER_MODE4_POINTS := [
	Vector2(34, 385), Vector2(79, 385), Vector2(124, 385),
	Vector2(34, 286), Vector2(79, 286), Vector2(124, 286),
	Vector2(56, 335), Vector2(101, 335),
]


func _init() -> void:
	var root := _make_root()
	_build_scene(root)
	var packed := PackedScene.new()
	var pack_result := packed.pack(root)
	if pack_result != OK:
		push_error("Failed to pack BattleSceneIDAReconstruction: %s" % pack_result)
		quit(1)
		return
	var save_result := ResourceSaver.save(packed, OUTPUT_PATH)
	if save_result != OK:
		push_error("Failed to save BattleSceneIDAReconstruction: %s" % save_result)
		root.free()
		quit(1)
		return
	var validation := load(OUTPUT_PATH)
	if validation == null:
		push_error("Saved BattleSceneIDAReconstruction could not be reloaded.")
		root.free()
		quit(1)
		return
	var instance := (validation as PackedScene).instantiate()
	instance.free()
	root.free()
	quit(0)


func _make_root() -> Control:
	var root := Control.new()
	root.name = "BattleSceneIDAReconstruction"
	root.layout_mode = 3
	root.anchors_preset = Control.PRESET_FULL_RECT
	root.anchor_right = 1.0
	root.anchor_bottom = 1.0
	root.grow_horizontal = Control.GROW_DIRECTION_BOTH
	root.grow_vertical = Control.GROW_DIRECTION_BOTH
	root.set_script(load(SCRIPT_PATH))
	return root


func _build_scene(root: Control) -> void:
	var audio := Node.new()
	audio.name = "Audio"
	_add_child(root, audio, root)

	var canvas := _make_control("Canvas", Vector2.ZERO, VIEW_SIZE)
	_add_child(root, canvas, root)

	_build_background_layer(canvas, root)
	_build_board_layer(canvas, root)
	_build_actors_layer(canvas, root)
	_build_hud_layer(canvas, root)
	_build_overlay_layer(canvas, root)
	_build_templates(canvas, root)


func _build_background_layer(parent: Control, owner: Node) -> void:
	var layer := _make_control("BackgroundLayer", Vector2.ZERO, VIEW_SIZE)
	_add_child(parent, layer, owner)

	var shade := ColorRect.new()
	shade.name = "BackdropShade"
	shade.position = Vector2.ZERO
	shade.size = VIEW_SIZE
	shade.color = Color(0.03, 0.03, 0.05, 1.0)
	_add_child(layer, shade, owner)

	_build_field_root(layer, owner, "FieldRootA", Vector2(320.0, FIELD_ROOT_Y))
	_build_field_root(layer, owner, "FieldRootB", Vector2(960.0, FIELD_ROOT_Y))

	var effect_layer := _make_control("FieldEffectLayer", Vector2.ZERO, VIEW_SIZE)
	_add_child(layer, effect_layer, owner)
	_add_marker(effect_layer, owner, "FireflyAnchor", Vector2(160.0, 450.0))
	_add_marker(effect_layer, owner, "BatEyeAnchor", Vector2(320.0, 1091.0))
	_add_marker(effect_layer, owner, "SmokeAnchor", Vector2(400.0, 1046.0))


func _build_field_root(parent: Control, owner: Node, name: String, anchor: Vector2) -> void:
	var root := _make_control(name, anchor, Vector2.ZERO)
	_add_child(parent, root, owner)
	for spec: Dictionary in FIELD_LAYERS:
		var texture := TextureRect.new()
		texture.name = String(spec["name"])
		texture.position = Vector2(-FIELD_ART_SIZE.x * 0.5, -FIELD_ART_SIZE.y * 0.5 + float(spec["region_y"]))
		texture.size = Vector2(FIELD_ART_SIZE.x, float(spec["height"]))
		texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_add_child(root, texture, owner)


func _build_board_layer(parent: Control, owner: Node) -> void:
	var layer := _make_control("BoardLayer", Vector2.ZERO, VIEW_SIZE)
	_add_child(parent, layer, owner)

	var board_bg_anchor := _make_control("BoardBgAnchor", Vector2(320.0, 0.0), Vector2.ZERO)
	_add_child(layer, board_bg_anchor, owner)
	_add_texture_rect(board_bg_anchor, owner, "BoardBg", Vector2(-320.0, 0.0), Vector2(640.0, 547.0), {"frame_name": "board_bg.png"})

	var quest_bar_anchor := _make_control("QuestBarAnchor", Vector2(320.0, 1136.0), Vector2.ZERO)
	_add_child(layer, quest_bar_anchor, owner)
	_add_texture_rect(quest_bar_anchor, owner, "QuestBar", Vector2(-267.0, -124.0), Vector2(534.0, 124.0), {"frame_name": "quest_up_ui_bg.png"})

	var board_top_anchor := _make_control("BoardTopBoxAnchor", Vector2(320.0, 568.0), Vector2.ZERO)
	_add_child(layer, board_top_anchor, owner)
	_add_texture_rect(board_top_anchor, owner, "BoardTopBox", Vector2(-320.0, -102.0), Vector2(640.0, 102.0), {"frame_name": "board_top_box.png"})

	var stage_anchor := _make_control("StageBannerAnchor", Vector2(30.0, 5.0), Vector2.ZERO)
	_add_child(layer, stage_anchor, owner)
	var stage_banner := _make_panel("StageBanner", Vector2(-185.0, -31.0), Vector2(185.0, 62.0), Color(0.10, 0.08, 0.08, 0.94))
	_add_child(stage_anchor, stage_banner, owner)
	_add_texture_rect(stage_banner, owner, "StageArt", Vector2.ZERO, stage_banner.size, {"frame_name": "lb_ingame_stage.png"})
	_add_label(stage_banner, owner, "StageText", "STAGE 1/1", Vector2(18.0, 14.0), Vector2(150.0, 30.0), 18)

	var pause_left := _make_control("PauseLeftAnchor", Vector2(315.0, 1136.0), Vector2.ZERO)
	_add_child(layer, pause_left, owner)
	_add_texture_rect(pause_left, owner, "PauseIcon", Vector2(-22.0, -22.0), Vector2(44.0, 44.0), {"frame_set": "unit", "frame_name": "pause.png"})

	var pause_right := _make_control("PauseRightAnchor", Vector2(640.0, 1136.0), Vector2.ZERO)
	_add_child(layer, pause_right, owner)
	_add_texture_rect(pause_right, owner, "PauseIcon", Vector2(-22.0, -22.0), Vector2(44.0, 44.0), {"frame_set": "unit", "frame_name": "pause.png"})

	var board_grid := _make_control("BoardGrid", Vector2.ZERO, VIEW_SIZE)
	_add_child(layer, board_grid, owner)
	for row: int in range(BOARD_ROWS):
		for column: int in range(BOARD_COLUMNS):
			var slot_anchor := _make_control("BlockSlot_%d_%d" % [row, column], _board_point(row, column), Vector2.ZERO)
			slot_anchor.set_meta("row", row)
			slot_anchor.set_meta("column", column)
			slot_anchor.visible = not (row % 2 == 1 and column == BOARD_COLUMNS - 1)
			_add_child(board_grid, slot_anchor, owner)
			var slot_plate := ColorRect.new()
			slot_plate.name = "SlotPlate"
			slot_plate.position = Vector2(-18.0, -21.0)
			slot_plate.size = Vector2(36.0, 42.0)
			slot_plate.color = Color(0.93, 0.75, 0.24, 0.20)
			_add_child(slot_anchor, slot_plate, owner)
			var slot_outline := ColorRect.new()
			slot_outline.name = "SlotOutline"
			slot_outline.position = Vector2(-19.0, -22.0)
			slot_outline.size = Vector2(38.0, 44.0)
			slot_outline.color = Color(0.96, 0.90, 0.72, 0.05)
			_add_child(slot_anchor, slot_outline, owner)
			slot_anchor.move_child(slot_outline, 0)
			_add_label(slot_anchor, owner, "SlotText", "%d,%d" % [row, column], Vector2(-16.0, -10.0), Vector2(32.0, 16.0), 10)


func _build_actors_layer(parent: Control, owner: Node) -> void:
	var layer := _make_control("ActorsLayer", Vector2.ZERO, VIEW_SIZE)
	_add_child(parent, layer, owner)

	var user_units := _make_control("UserUnits", Vector2.ZERO, VIEW_SIZE)
	_add_child(layer, user_units, owner)
	for i: int in range(8):
		_add_actor_slot(user_units, owner, "UserSlot%d" % i, USER_MODE4_POINTS[i], false)

	var enemy_units := _make_control("EnemyUnits", Vector2.ZERO, VIEW_SIZE)
	_add_child(layer, enemy_units, owner)
	for i: int in range(8):
		var mirrored := Vector2(VIEW_SIZE.x - USER_MODE4_POINTS[i].x, USER_MODE4_POINTS[i].y)
		_add_actor_slot(enemy_units, owner, "EnemySlot%d" % i, mirrored, true)

	_add_marker(layer, owner, "EnemyCollapseAnchor", Vector2(256.0, 280.0))


func _add_actor_slot(parent: Control, owner: Node, name: String, position: Vector2, enemy_side: bool) -> void:
	var slot := _make_control(name, position, Vector2.ZERO)
	_add_child(parent, slot, owner)
	var frame := _make_panel("Frame", Vector2(-32.0, -68.0), Vector2(64.0, 76.0), Color(0.12, 0.12, 0.15, 0.84))
	_add_child(slot, frame, owner)
	var portrait := TextureRect.new()
	portrait.name = "Portrait"
	portrait.position = Vector2(4.0, 4.0)
	portrait.size = Vector2(56.0, 60.0)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_add_child(frame, portrait, owner)
	var hp_bg := ColorRect.new()
	hp_bg.name = "HpBarBg"
	hp_bg.position = Vector2(-28.0, 12.0)
	hp_bg.size = Vector2(56.0, 7.0)
	hp_bg.color = Color(0.10, 0.08, 0.08, 0.9)
	_add_child(slot, hp_bg, owner)
	var hp_fill := ColorRect.new()
	hp_fill.name = "HpBarFill"
	hp_fill.position = Vector2(-28.0, 12.0)
	hp_fill.size = Vector2(56.0, 7.0)
	hp_fill.color = Color(0.88, 0.20, 0.19, 0.94) if enemy_side else Color(0.29, 0.82, 0.47, 0.94)
	_add_child(slot, hp_fill, owner)
	_add_label(slot, owner, "HpText", "120/120", Vector2(-32.0, 20.0), Vector2(64.0, 18.0), 9)
	_add_label(slot, owner, "SlotIndex", name.trim_prefix("UserSlot").trim_prefix("EnemySlot"), Vector2(-12.0, -88.0), Vector2(24.0, 14.0), 10)


func _build_hud_layer(parent: Control, owner: Node) -> void:
	var layer := _make_control("HudLayer", Vector2.ZERO, VIEW_SIZE)
	_add_child(parent, layer, owner)

	_build_shared_hp(layer, owner, "PlayerSharedHp", Vector2(18.0, 118.0), Vector2(250.0, 54.0), false)
	_build_shared_hp(layer, owner, "EnemySharedHp", Vector2(372.0, 118.0), Vector2(250.0, 54.0), true)

	var combo := _make_control("ComboHud", Vector2(55.5, 169.5), Vector2(209.0, 61.0))
	combo.visible = false
	_add_child(layer, combo, owner)
	_add_texture_rect(combo, owner, "ComboArt", Vector2.ZERO, combo.size, {"frame_set": "commonlabel", "frame_name": "lb_combo.png"})
	_add_label(combo, owner, "ComboNumber", "3", Vector2(148.0, 9.0), Vector2(48.0, 42.0), 34)


func _build_shared_hp(parent: Control, owner: Node, name: String, position: Vector2, size: Vector2, enemy_side: bool) -> void:
	var shell := _make_panel(name, position, size, Color(0.05, 0.05, 0.07, 0.92))
	_add_child(parent, shell, owner)
	_add_label(shell, owner, "Title", "ENEMY HP" if enemy_side else "PARTY HP", Vector2(12.0, 6.0), Vector2(size.x - 24.0, 18.0), 14)
	var mask := _make_control("BarMask", Vector2(12.0, 26.0), Vector2(size.x - 24.0, 12.0))
	mask.clip_contents = true
	_add_child(shell, mask, owner)
	var bar_bg := ColorRect.new()
	bar_bg.name = "BarBg"
	bar_bg.position = Vector2.ZERO
	bar_bg.size = mask.size
	bar_bg.color = Color(0.15, 0.12, 0.11, 1.0)
	_add_child(mask, bar_bg, owner)
	var fill := ColorRect.new()
	fill.name = "Fill"
	fill.position = Vector2.ZERO
	fill.size = mask.size
	fill.color = Color(0.88, 0.18, 0.18, 0.95) if enemy_side else Color(0.29, 0.82, 0.47, 0.95)
	_add_child(mask, fill, owner)
	_add_label(shell, owner, "Value", "120/120" if enemy_side else "4820/4820", Vector2(12.0, 38.0), Vector2(size.x - 24.0, 14.0), 13)


func _build_overlay_layer(parent: Control, owner: Node) -> void:
	var layer := _make_control("OverlayLayer", Vector2.ZERO, VIEW_SIZE)
	_add_child(parent, layer, owner)

	var strip := _make_control("BattleItemStrip", Vector2(0.0, 1006.0), Vector2(VIEW_SIZE.x, 110.0))
	_add_child(layer, strip, owner)
	var backdrop := ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.position = Vector2(0.0, -37.0)
	backdrop.size = Vector2(VIEW_SIZE.x, 74.0)
	backdrop.color = Color(0.03, 0.03, 0.06, 0.72)
	_add_child(strip, backdrop, owner)
	for i: int in range(8):
		var slot := _make_control("ItemSlot%d" % i, Vector2(320.0, 0.0), Vector2.ZERO)
		_add_child(strip, slot, owner)
		var plate := _make_panel("Plate", Vector2(-28.0, -28.0), Vector2(56.0, 56.0), Color(0.12, 0.12, 0.16, 0.94))
		_add_child(slot, plate, owner)
		_add_label(plate, owner, "Type", ["ATK", "HP", "SB", "BC"][i % 4], Vector2(6.0, 18.0), Vector2(44.0, 18.0), 16)

	var initiative_anchor := _make_control("InitiativeCoinAnchor", Vector2(320.0, 1006.0), Vector2.ZERO)
	_add_child(layer, initiative_anchor, owner)
	var initiative_coin := _make_panel("InitiativeCoin", Vector2(-56.0, -56.0), Vector2(112.0, 112.0), Color(0.82, 0.80, 0.72, 0.92))
	_add_child(initiative_anchor, initiative_coin, owner)
	_add_label(initiative_coin, owner, "CoinText", "COIN", Vector2(16.0, 44.0), Vector2(80.0, 20.0), 18)

	var your_turn := _make_panel("YourTurnBanner", Vector2(0.0, 261.0), Vector2(260.0, 58.0), Color(0.05, 0.20, 0.26, 0.95))
	_add_child(layer, your_turn, owner)
	_add_label(your_turn, owner, "Title", "YOUR TURN", Vector2(16.0, 12.0), Vector2(228.0, 32.0), 28)

	var enemy_turn := _make_panel("EnemyTurnBanner", Vector2(380.0, 261.0), Vector2(260.0, 58.0), Color(0.26, 0.06, 0.06, 0.95))
	_add_child(layer, enemy_turn, owner)
	_add_label(enemy_turn, owner, "Title", "ENEMY TURN", Vector2(16.0, 12.0), Vector2(228.0, 32.0), 28)

	var result_overlay := _make_control("ResultOverlay", Vector2.ZERO, VIEW_SIZE)
	result_overlay.visible = false
	_add_child(layer, result_overlay, owner)
	var veil := ColorRect.new()
	veil.name = "Veil"
	veil.position = Vector2.ZERO
	veil.size = VIEW_SIZE
	veil.color = Color(0.0, 0.0, 0.0, 0.55)
	_add_child(result_overlay, veil, owner)
	var victory := _make_panel("VictoryPanel", Vector2(160.0, 310.0), Vector2(320.0, 180.0), Color(0.14, 0.20, 0.08, 0.96))
	_add_child(result_overlay, victory, owner)
	_add_label(victory, owner, "Title", "VICTORY", Vector2(78.0, 28.0), Vector2(164.0, 34.0), 34)
	_add_label(victory, owner, "Body", "cbBattle_Win -> state 37", Vector2(34.0, 88.0), Vector2(252.0, 28.0), 16)
	var defeat := _make_panel("DefeatPanel", Vector2(160.0, 310.0), Vector2(320.0, 180.0), Color(0.22, 0.07, 0.07, 0.96))
	defeat.visible = false
	_add_child(result_overlay, defeat, owner)
	_add_label(defeat, owner, "Title", "DEFEAT", Vector2(84.0, 28.0), Vector2(152.0, 34.0), 34)
	_add_label(defeat, owner, "Body", "cbBattle_Defeat -> state 38", Vector2(30.0, 88.0), Vector2(260.0, 28.0), 16)


func _build_templates(parent: Control, owner: Node) -> void:
	var layer := _make_control("Templates", Vector2(18.0, 652.0), Vector2(270.0, 280.0))
	layer.visible = false
	_add_child(parent, layer, owner)
	_add_label(layer, owner, "TemplatesTitle", "Tile Templates", Vector2(0.0, 0.0), Vector2(180.0, 24.0), 18)
	var specs := [
		{"name": "RedTile", "color": Color(0.82, 0.19, 0.19)},
		{"name": "BlueTile", "color": Color(0.19, 0.44, 0.86)},
		{"name": "GreenTile", "color": Color(0.26, 0.70, 0.34)},
		{"name": "YellowTile", "color": Color(0.92, 0.74, 0.22)},
		{"name": "RainbowTile", "color": Color(0.88, 0.54, 0.95)},
		{"name": "SwordTile", "color": Color(0.85, 0.52, 0.22)},
		{"name": "PotionTile", "color": Color(0.35, 0.78, 0.76)},
		{"name": "BombTile", "color": Color(0.95, 0.37, 0.14)},
		{"name": "ArrowTile", "color": Color(0.58, 0.58, 0.98)},
	]
	for i: int in range(specs.size()):
		var spec: Dictionary = specs[i]
		var cell := _make_panel(String(spec["name"]), Vector2((i % 3) * 86.0, 36.0 + floor(i / 3.0) * 72.0), Vector2(72.0, 58.0), spec["color"])
		_add_child(layer, cell, owner)
		_add_label(cell, owner, "Name", String(spec["name"]), Vector2(6.0, 18.0), Vector2(60.0, 22.0), 11)


func _board_point(row: int, column: int) -> Vector2:
	if row % 2 == 0:
		return Vector2(BOARD_BEGIN.x + row * BLOCK_STEP_X, BOARD_BEGIN.y - column * BLOCK_STEP_Y)
	return Vector2(BOARD_SECOND.x + row * BLOCK_STEP_X, BOARD_SECOND.y - column * BLOCK_STEP_Y)


func _make_control(name: String, position: Vector2, size: Vector2) -> Control:
	var control := Control.new()
	control.name = name
	control.position = position
	control.size = size
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return control


func _make_panel(name: String, position: Vector2, size: Vector2, color: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = name
	panel.position = position
	panel.size = size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.96, 0.86, 0.58, 0.58)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _add_texture_rect(parent: Node, owner: Node, name: String, position: Vector2, size: Vector2, meta: Dictionary = {}) -> TextureRect:
	var texture := TextureRect.new()
	texture.name = name
	texture.position = position
	texture.size = size
	texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture.stretch_mode = TextureRect.STRETCH_SCALE
	for key: Variant in meta.keys():
		texture.set_meta(str(key), meta[key])
	_add_child(parent, texture, owner)
	return texture


func _add_label(parent: Node, owner: Node, name: String, text: String, position: Vector2, size: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.name = name
	label.text = text
	label.position = position
	label.size = size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	_add_child(parent, label, owner)
	return label


func _add_marker(parent: Node, owner: Node, name: String, position: Vector2) -> Control:
	var marker := _make_control(name, position, Vector2.ZERO)
	_add_child(parent, marker, owner)
	var dot := ColorRect.new()
	dot.name = "Dot"
	dot.position = Vector2(-4.0, -4.0)
	dot.size = Vector2(8.0, 8.0)
	dot.color = Color(0.98, 0.34, 0.33, 0.9)
	_add_child(marker, dot, owner)
	return marker


func _add_child(parent: Node, child: Node, owner: Node) -> void:
	parent.add_child(child)
	child.owner = owner
