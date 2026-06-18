@tool
extends Control

const VIEW_SIZE := Vector2(640.0, 1136.0)
const DISPLAY_FONT_PATH := "res://ref/assets/russia.ttf"
const FIELD_ART_SIZE := Vector2(642.0, 1024.0)
const FIELD_LAYER_ORDER := ["Layer0Slow", "Layer1Mid", "Layer2Fast", "Layer3Fast"]
const FIELD_LAYER_REGIONS := {
	"Layer0Slow": Rect2(0, 846, 642, 178),
	"Layer1Mid": Rect2(0, 666, 642, 178),
	"Layer2Fast": Rect2(0, 486, 642, 178),
	"Layer3Fast": Rect2(0, 306, 642, 178),
}
const FIELD_LAYER_SPEEDS := {
	"Layer0Slow": 80.0,
	"Layer1Mid": 160.0,
	"Layer2Fast": 320.0,
	"Layer3Fast": 320.0,
}
const FIELD_SCROLL_WRAP := 320.0
const USER_MODE_ANCHORS := {
	1: [
		Vector2(34, 385), Vector2(90, 385), Vector2(146, 385),
		Vector2(34, 286), Vector2(90, 286), Vector2(146, 286),
		Vector2(62, 335), Vector2(118, 335),
	],
	4: [
		Vector2(34, 385), Vector2(79, 385), Vector2(124, 385),
		Vector2(34, 286), Vector2(79, 286), Vector2(124, 286),
		Vector2(56, 335), Vector2(101, 335),
	],
	3: [
		Vector2(34, 365), Vector2(79, 365), Vector2(124, 365),
		Vector2(34, 275), Vector2(79, 275), Vector2(124, 275),
		Vector2(56, 320), Vector2(101, 320),
	],
	8: [
		Vector2(34, 365), Vector2(79, 365), Vector2(124, 365),
		Vector2(34, 275), Vector2(79, 275), Vector2(124, 275),
		Vector2(56, 320), Vector2(101, 320),
	],
	0: [
		Vector2(34, 375), Vector2(100, 354), Vector2(34, 298),
		Vector2(100, 276), Vector2(200, 375),
	],
}
const ENEMY_DEFAULT_ANCHORS := [
	Vector2(226, 354), Vector2(286, 354), Vector2(226, 276), Vector2(286, 276), Vector2(256, 198),
]
const ENEMY_COLLAPSE_POINTS := {
	1: Vector2(256, 325),
	3: Vector2(256, 280),
	8: Vector2(256, 280),
	"default": Vector2(256, 325),
}
const SAMPLE_USER_TEXTURES := [
	"res://ref/sprites/unit_001.png",
	"res://ref/sprites/unit_013.png",
	"res://ref/sprites/unit_017.png",
	"res://ref/sprites/unit_037.png",
]
const SAMPLE_ENEMY_TEXTURES := [
	"res://ref/sprites/monster_001.png",
	"res://ref/sprites/monster_002.png",
	"res://ref/sprites/monster_001.png",
	"res://ref/sprites/monster_002.png",
]
const ATLAS_TEXTURES := {
	"puzzle": preload("res://ref/assets/medium/puzzle.png"),
	"questrenewal": preload("res://ref/assets/medium/questrenewal.png"),
	"commonlabel": preload("res://ref/assets/medium/commonlabel.png"),
	"locallabel_en": preload("res://ref/assets/medium/locallabel_en.png"),
	"unit": preload("res://ref/assets/medium/unit.png"),
}
const FRAME_JSON_PATHS := {
	"puzzle": "res://ref/assets/medium/puzzle_parsed.json",
	"questrenewal": "res://ref/assets/medium/questrenewal_parsed.json",
	"commonlabel": "res://ref/assets/medium/commonlabel_parsed.json",
	"locallabel_en": "res://ref/assets/medium/locallabel_en_parsed.json",
	"unit": "res://ref/assets/medium/unit_parsed.json",
}

@export_enum("Quest:0", "Hellgate:1", "Devil:2", "WorldBoss:3", "BattleMode:4", "DayDungeon:5", "Puzzle6:6", "Quest7:7", "Guild:8")
var game_mode := 4:
	set(value):
		game_mode = value
		if is_inside_tree():
			_apply_mode_layout()

@export var field_texture: Texture2D = preload("res://ref/sprites/puzzle_bg_27.png"):
	set(value):
		field_texture = value
		if is_inside_tree():
			_refresh_field_layers()

@export var auto_scroll_field := true
@export var auto_play_preview := true
@export var preview_turn_is_enemy := false:
	set(value):
		preview_turn_is_enemy = value
		if is_inside_tree():
			_refresh_turn_banners()

@export_range(0, 8, 1) var battle_item_count := 4:
	set(value):
		battle_item_count = clampi(value, 0, 8)
		if is_inside_tree():
			_refresh_battle_items()

@export_range(0, 99, 1) var combo_value := 3:
	set(value):
		combo_value = maxi(value, 0)
		if is_inside_tree():
			_refresh_combo()

@export_range(0, 2, 1) var overlay_mode := 0:
	set(value):
		overlay_mode = clampi(value, 0, 2)
		if is_inside_tree():
			_refresh_overlay_mode()

@export var stage_text := "STAGE 1/1":
	set(value):
		stage_text = value
		if is_inside_tree():
			_refresh_stage_text()

@export var player_hp_text := "4820/4820":
	set(value):
		player_hp_text = value
		if is_inside_tree():
			_refresh_hp_text()

@export var enemy_hp_text := "120/120":
	set(value):
		enemy_hp_text = value
		if is_inside_tree():
			_refresh_hp_text()

@export_range(0.0, 1.0, 0.01) var player_hp_ratio := 1.0:
	set(value):
		player_hp_ratio = clampf(value, 0.0, 1.0)
		if is_inside_tree():
			_refresh_hp_text()

@export_range(0.0, 1.0, 0.01) var enemy_hp_ratio := 0.58:
	set(value):
		enemy_hp_ratio = clampf(value, 0.0, 1.0)
		if is_inside_tree():
			_refresh_hp_text()

var _atlas_images: Dictionary = {}
var _frame_sets: Dictionary = {}
var _texture_cache: Dictionary = {}
var _blank_texture: Texture2D
var _display_font: FontFile
var _field_layers: Array = []
var _field_time := 0.0
var _intro_tween: Tween

@onready var _canvas: Control = $Canvas
@onready var _board_grid: Control = $Canvas/BoardLayer/BoardGrid
@onready var _user_units: Control = $Canvas/ActorsLayer/UserUnits
@onready var _enemy_units: Control = $Canvas/ActorsLayer/EnemyUnits
@onready var _battle_item_strip: Control = $Canvas/OverlayLayer/BattleItemStrip
@onready var _combo_hud: Control = $Canvas/HudLayer/ComboHud
@onready var _combo_label: Label = $Canvas/HudLayer/ComboHud/ComboNumber
@onready var _turn_player: PanelContainer = $Canvas/OverlayLayer/YourTurnBanner
@onready var _turn_enemy: PanelContainer = $Canvas/OverlayLayer/EnemyTurnBanner
@onready var _initiative_coin: PanelContainer = $Canvas/OverlayLayer/InitiativeCoinAnchor/InitiativeCoin
@onready var _result_overlay: Control = $Canvas/OverlayLayer/ResultOverlay


func _ready() -> void:
	custom_minimum_size = VIEW_SIZE
	clip_contents = true
	_blank_texture = _make_blank_texture()
	_display_font = load(DISPLAY_FONT_PATH) as FontFile
	_load_frame_sets()
	_apply_fonts_recursive(self)
	_apply_art_recursive(self)
	_cache_field_layers()
	_center_canvas()
	_refresh_field_layers()
	_apply_mode_layout()
	_refresh_stage_text()
	_refresh_hp_text()
	_refresh_combo()
	_refresh_battle_items()
	_refresh_turn_banners()
	_refresh_overlay_mode()
	if auto_play_preview:
		call_deferred("_play_preview_sequence")
	set_process(auto_scroll_field)


func _process(delta: float) -> void:
	if not auto_scroll_field:
		return
	_field_time += delta
	for entry: Dictionary in _field_layers:
		var layer := entry.get("node") as Control
		if layer == null:
			continue
		var base_position: Vector2 = entry.get("base_position", Vector2.ZERO)
		var speed := float(entry.get("speed", 0.0))
		layer.position = base_position + Vector2(-fposmod(_field_time * speed, FIELD_SCROLL_WRAP), 0.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_instance_valid(_canvas):
		_center_canvas()


func _load_frame_sets() -> void:
	for key: String in FRAME_JSON_PATHS.keys():
		var atlas: Texture2D = ATLAS_TEXTURES.get(key)
		if atlas:
			_atlas_images[key] = atlas.get_image()
		_frame_sets[key] = _read_frame_set(FRAME_JSON_PATHS[key])


func _read_frame_set(path: String) -> Dictionary:
	var raw_text := FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(raw_text)
	var result := {}
	if typeof(data) != TYPE_DICTIONARY:
		return result
	for entry: Variant in data.get("sprites", []):
		if typeof(entry) == TYPE_DICTIONARY:
			result[str(entry.get("sprite_name", ""))] = entry
	return result


func _apply_fonts_recursive(node: Node) -> void:
	if node is Control and _display_font:
		node.add_theme_font_override("font", _display_font)
	if node is Label and _display_font:
		node.add_theme_color_override("font_color", Color(0.96, 0.94, 0.88))
	for child: Node in node.get_children():
		_apply_fonts_recursive(child)


func _apply_art_recursive(node: Node) -> void:
	if node is TextureRect:
		_apply_texture_rect_art(node)
	for child: Node in node.get_children():
		_apply_art_recursive(child)


func _apply_texture_rect_art(node: TextureRect) -> void:
	var texture: Texture2D = null
	if node.has_meta("raw_path"):
		texture = load(str(node.get_meta("raw_path"))) as Texture2D
	elif node.has_meta("frame_name"):
		var frame_set := str(node.get_meta("frame_set", ""))
		var frame_name := str(node.get_meta("frame_name"))
		texture = _frame_texture(frame_set, frame_name) if frame_set != "" else _frame_texture_any(frame_name)
	elif node.has_meta("manual_texture_path") and node.has_meta("manual_rect"):
		texture = _manual_texture(str(node.get_meta("manual_texture_path")), node.get_meta("manual_rect") as Rect2i)
	if texture:
		node.texture = texture
		if node.size == Vector2.ZERO:
			node.size = texture.get_size()
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_SCALE
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _frame_texture(frame_set: String, sprite_name: String) -> Texture2D:
	var cache_key := "frame:%s:%s" % [frame_set, sprite_name]
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key]
	var frame_data: Dictionary = _frame_sets.get(frame_set, {}).get(sprite_name, {})
	if frame_data.is_empty():
		return _blank_texture
	var texture := _texture_from_frame_data(frame_set, frame_data)
	_texture_cache[cache_key] = texture
	return texture


func _frame_texture_any(sprite_name: String) -> Texture2D:
	var cache_key := "any:%s" % sprite_name
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key]
	for frame_set: String in _frame_sets.keys():
		var frame_data: Dictionary = _frame_sets.get(frame_set, {}).get(sprite_name, {})
		if not frame_data.is_empty():
			var texture := _texture_from_frame_data(frame_set, frame_data)
			_texture_cache[cache_key] = texture
			return texture
	_texture_cache[cache_key] = _blank_texture
	return _blank_texture


func _texture_from_frame_data(frame_set: String, frame_data: Dictionary) -> Texture2D:
	var rect: Dictionary = frame_data.get("rect", {})
	var source_color_rect: Dictionary = frame_data.get("source_color_rect", {})
	var crop_width := int(rect.get("w", 0))
	var crop_height := int(rect.get("h", 0))
	if bool(frame_data.get("rotated", false)):
		if source_color_rect.is_empty():
			crop_width = int(rect.get("h", 0))
			crop_height = int(rect.get("w", 0))
		else:
			crop_width = int(source_color_rect.get("h", 0))
			crop_height = int(source_color_rect.get("w", 0))
	var atlas_image: Image = _atlas_images.get(frame_set)
	if atlas_image == null:
		return _blank_texture
	var cropped := atlas_image.get_region(Rect2i(int(rect.get("x", 0)), int(rect.get("y", 0)), crop_width, crop_height))
	var final_image: Image = cropped
	if bool(frame_data.get("rotated", false)):
		final_image = _rotate_image_ccw(cropped)
	var original_size: Dictionary = frame_data.get("original_size", {})
	if not original_size.is_empty():
		var target_width := int(original_size.get("w", final_image.get_width()))
		var target_height := int(original_size.get("h", final_image.get_height()))
		var paste_x := int(source_color_rect.get("x", 0))
		var paste_y := int(source_color_rect.get("y", 0))
		var needs_padding := target_width != final_image.get_width() \
			or target_height != final_image.get_height() \
			or paste_x != 0 \
			or paste_y != 0
		if needs_padding:
			var padded := Image.create(target_width, target_height, false, Image.FORMAT_RGBA8)
			padded.fill(Color(0.0, 0.0, 0.0, 0.0))
			padded.blit_rect(final_image, Rect2i(0, 0, final_image.get_width(), final_image.get_height()), Vector2i(paste_x, paste_y))
			final_image = padded
	return ImageTexture.create_from_image(final_image)


func _manual_texture(texture_path: String, rect: Rect2i) -> Texture2D:
	var cache_key := "manual:%s:%s" % [texture_path, rect]
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key]
	var source := load(texture_path) as Texture2D
	if source == null:
		return _blank_texture
	var image := source.get_image()
	var cropped := image.get_region(rect)
	var texture := ImageTexture.create_from_image(cropped)
	_texture_cache[cache_key] = texture
	return texture


func _rotate_image_ccw(image: Image) -> Image:
	var rotated := Image.create(image.get_height(), image.get_width(), false, Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			rotated.set_pixel(y, image.get_width() - 1 - x, image.get_pixel(x, y))
	return rotated


func _make_blank_texture() -> Texture2D:
	var image := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	return ImageTexture.create_from_image(image)


func _cache_field_layers() -> void:
	_field_layers.clear()
	for root_path: String in [
		"Canvas/BackgroundLayer/FieldRootA",
		"Canvas/BackgroundLayer/FieldRootB",
	]:
		var root := get_node_or_null(root_path) as Control
		if root == null:
			continue
		for layer_name: String in FIELD_LAYER_ORDER:
			var layer := root.get_node_or_null(layer_name) as Control
			if layer == null:
				continue
			_field_layers.append({
				"node": layer,
				"base_position": layer.position,
				"speed": FIELD_LAYER_SPEEDS.get(layer_name, 0.0),
			})


func _refresh_field_layers() -> void:
	for root_path: String in [
		"Canvas/BackgroundLayer/FieldRootA",
		"Canvas/BackgroundLayer/FieldRootB",
	]:
		var root := get_node_or_null(root_path) as Control
		if root == null:
			continue
		for layer_name: String in FIELD_LAYER_ORDER:
			var layer := root.get_node_or_null(layer_name) as TextureRect
			if layer == null:
				continue
			var region: Rect2 = FIELD_LAYER_REGIONS.get(layer_name, Rect2(0, 0, FIELD_ART_SIZE.x, 128))
			layer.texture = _texture_for_region(field_texture, Rect2i(region.position, region.size))
			layer.size = region.size


func _texture_for_region(texture: Texture2D, rect: Rect2i) -> Texture2D:
	if texture == null:
		return _blank_texture
	var cache_key := "region:%s:%s" % [texture.resource_path, rect]
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key]
	var image := texture.get_image()
	var cropped := image.get_region(rect)
	var result := ImageTexture.create_from_image(cropped)
	_texture_cache[cache_key] = result
	return result


func _apply_mode_layout() -> void:
	var user_points: Array = USER_MODE_ANCHORS.get(game_mode, USER_MODE_ANCHORS.get(0, []))
	if user_points.is_empty():
		user_points = USER_MODE_ANCHORS.get(0, [])
	for i: int in range(_user_units.get_child_count()):
		var slot := _user_units.get_child(i) as Control
		if slot == null:
			continue
		if i < user_points.size():
			slot.visible = true
			slot.position = user_points[i]
		else:
			slot.visible = false

	var enemy_points := _enemy_points_for_mode()
	for i: int in range(_enemy_units.get_child_count()):
		var slot := _enemy_units.get_child(i) as Control
		if slot == null:
			continue
		if i < enemy_points.size():
			slot.visible = true
			slot.position = enemy_points[i]
		else:
			slot.visible = false

	var collapse_anchor := $"Canvas/ActorsLayer/EnemyCollapseAnchor" as Control
	collapse_anchor.position = ENEMY_COLLAPSE_POINTS.get(game_mode, ENEMY_COLLAPSE_POINTS["default"])
	_assign_sample_portraits()


func _enemy_points_for_mode() -> Array:
	var user_points: Array = USER_MODE_ANCHORS.get(game_mode, USER_MODE_ANCHORS.get(0, []))
	if game_mode == 4 or game_mode == 1 or game_mode == 3 or game_mode == 8:
		var mirrored: Array = []
		for point_variant: Variant in user_points:
			var point := point_variant as Vector2
			mirrored.append(Vector2(VIEW_SIZE.x - point.x, point.y))
		return mirrored
	return ENEMY_DEFAULT_ANCHORS.duplicate()


func _assign_sample_portraits() -> void:
	for i: int in range(_user_units.get_child_count()):
		var slot := _user_units.get_child(i) as Control
		if slot == null:
			continue
		var portrait := slot.get_node_or_null("Portrait") as TextureRect
		if portrait:
			portrait.texture = load(SAMPLE_USER_TEXTURES[i % SAMPLE_USER_TEXTURES.size()]) as Texture2D
	for i: int in range(_enemy_units.get_child_count()):
		var slot := _enemy_units.get_child(i) as Control
		if slot == null:
			continue
		var portrait := slot.get_node_or_null("Portrait") as TextureRect
		if portrait:
			portrait.texture = load(SAMPLE_ENEMY_TEXTURES[i % SAMPLE_ENEMY_TEXTURES.size()]) as Texture2D


func _refresh_stage_text() -> void:
	($"Canvas/BoardLayer/StageBannerAnchor/StageBanner/StageText" as Label).text = stage_text


func _refresh_hp_text() -> void:
	($"Canvas/HudLayer/PlayerSharedHp/Value" as Label).text = player_hp_text
	($"Canvas/HudLayer/EnemySharedHp/Value" as Label).text = enemy_hp_text
	_set_fill_ratio($"Canvas/HudLayer/PlayerSharedHp/BarMask/Fill", player_hp_ratio)
	_set_fill_ratio($"Canvas/HudLayer/EnemySharedHp/BarMask/Fill", enemy_hp_ratio)


func _set_fill_ratio(fill_ref: Variant, ratio: float) -> void:
	var fill: ColorRect = null
	if fill_ref is NodePath:
		fill = get_node_or_null(fill_ref) as ColorRect
	elif fill_ref is ColorRect:
		fill = fill_ref as ColorRect
	if fill == null:
		return
	var mask := fill.get_parent() as Control
	if mask == null:
		return
	fill.size.x = mask.size.x * clampf(ratio, 0.0, 1.0)


func _refresh_combo() -> void:
	_combo_hud.visible = combo_value > 0
	_combo_label.text = str(combo_value)


func _refresh_battle_items() -> void:
	var visible_count := mini(battle_item_count, 8)
	var seed := 37.0 * maxf(0.0, float(visible_count - 1))
	var start_x := 320.0 - seed
	for i: int in range(8):
		var slot := _battle_item_strip.get_node_or_null("ItemSlot%d" % i) as Control
		if slot == null:
			continue
		slot.visible = i < visible_count
		if slot.visible:
			slot.position = Vector2(start_x + 74.0 * i, 0.0)


func _refresh_turn_banners() -> void:
	_turn_player.visible = not preview_turn_is_enemy
	_turn_enemy.visible = preview_turn_is_enemy


func _refresh_overlay_mode() -> void:
	_result_overlay.visible = overlay_mode > 0
	($"Canvas/OverlayLayer/ResultOverlay/VictoryPanel" as PanelContainer).visible = overlay_mode == 1
	($"Canvas/OverlayLayer/ResultOverlay/DefeatPanel" as PanelContainer).visible = overlay_mode == 2


func _play_preview_sequence() -> void:
	if _intro_tween:
		_intro_tween.kill()
	var stage_anchor := $"Canvas/BoardLayer/StageBannerAnchor" as Control
	var stage_base := stage_anchor.position
	stage_anchor.position = stage_base + Vector2(-VIEW_SIZE.x, 0.0)
	_initiative_coin.scale = Vector2.ONE * 0.72
	_turn_player.modulate.a = 0.0
	_turn_enemy.modulate.a = 0.0
	var turn_panel := _turn_enemy if preview_turn_is_enemy else _turn_player
	var turn_base := turn_panel.position
	turn_panel.position = turn_base + Vector2(160.0 if preview_turn_is_enemy else -160.0, 0.0)
	_intro_tween = create_tween()
	_intro_tween.tween_property(stage_anchor, "position", stage_base, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_intro_tween.tween_interval(1.5 if game_mode != 2 and game_mode != 5 else 4.0)
	_intro_tween.tween_property(stage_anchor, "position", stage_base + Vector2(VIEW_SIZE.x, 0.0), 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_intro_tween.tween_interval(0.15)
	_intro_tween.tween_property(_initiative_coin, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_intro_tween.parallel().tween_property(_initiative_coin, "rotation_degrees", 360.0, 0.5)
	_intro_tween.tween_interval(0.18)
	turn_panel.modulate.a = 1.0
	_intro_tween.tween_property(turn_panel, "position", turn_base, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_intro_tween.tween_interval(1.0)
	_intro_tween.parallel().tween_property(turn_panel, "scale:y", 0.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_intro_tween.parallel().tween_property(turn_panel, "modulate:a", 0.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_intro_tween.tween_callback(func() -> void:
		stage_anchor.position = stage_base
		turn_panel.position = turn_base
		turn_panel.scale = Vector2.ONE
	)


func _center_canvas() -> void:
	_canvas.position = Vector2(
		floor((size.x - VIEW_SIZE.x) * 0.5),
		floor((size.y - VIEW_SIZE.y) * 0.5)
	)
