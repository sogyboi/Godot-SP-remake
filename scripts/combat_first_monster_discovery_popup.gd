@tool
extends Control

signal claimed(monster_id: int, gold_amount: int)
signal dismissed(monster_id: int)

const VIEW_SIZE := Vector2(640.0, 1136.0)
const DISPLAY_FONT_PATH := "res://ref/assets/russia.ttf"
const MONSTER_DATABASE_PATH := "res://data/monster_database.json"
const DEFAULT_PREVIEW_MONSTER_ID := 1
const COIN_FRAME_SECONDS := 0.075
const ROW_ENTER_START_OFFSET := Vector2(0.0, 150.0)
const ROW_ENTER_OVERSHOOT_OFFSET := Vector2(0.0, -118.0)
const ROW_ENTER_UP_SECONDS := 0.18
const ROW_ENTER_HOLD_SECONDS := 0.04
const ROW_ENTER_SETTLE_SECONDS := 0.24
const ROW_EXIT_LEFT_OFFSET := Vector2(-660.0, 0.0)
const ROW_EXIT_SECONDS := 0.22
const REWARD_FLYOUT_START_OFFSET := Vector2(426.0, -18.0)
const REWARD_FLYOUT_TRAVEL := Vector2(42.0, -86.0)
const REWARD_FLYOUT_SECONDS := 0.82
const ATLAS_TEXTURES := {
	"common": preload("res://ref/assets/medium/common.png"),
	"puzzle": preload("res://ref/assets/medium/puzzle.png"),
	"number": preload("res://ref/assets/medium/number.png"),
}
const FRAME_JSON_PATHS := {
	"common": "res://ref/assets/medium/common_parsed.json",
	"puzzle": "res://ref/assets/medium/puzzle_parsed.json",
	"number": "res://ref/assets/medium/number_parsed.json",
}
const COIN_FRAME_NAMES := [
	"ani_spin_coin_0.png",
	"ani_spin_coin_1.png",
	"ani_spin_coin_2.png",
	"ani_spin_coin_3.png",
	"ani_spin_coin_4.png",
	"ani_spin_coin_5.png",
]

@export var preview_in_editor := true:
	set(value):
		preview_in_editor = value
		if is_inside_tree():
			_refresh_preview_state()

@export var reward_gold_amount := 1000

var _atlas_images: Dictionary = {}
var _frame_sets: Dictionary = {}
var _texture_cache: Dictionary = {}
var _monster_database_by_id: Dictionary = {}
var _coin_frames: Array[Texture2D] = []
var _blank_texture: Texture2D
var _display_font: FontFile
var _coin_time := 0.0
var _current_monster_id := 0
var _row_tween: Tween
var _row_home_position := Vector2.ZERO
var _claim_in_progress := false

@onready var _canvas: Control = $Canvas
@onready var _row: Control = $Canvas/PopupRow
@onready var _row_background: TextureRect = $Canvas/PopupRow/RowBackground
@onready var _monster_icon: TextureRect = $Canvas/PopupRow/MonsterIcon
@onready var _monster_frame: TextureRect = $Canvas/PopupRow/MonsterFrame
@onready var _title_label: Label = $Canvas/PopupRow/TitleLabel
@onready var _found_label: Label = $Canvas/PopupRow/FoundLabel
@onready var _ability_label: Label = $Canvas/PopupRow/AbilityLabel
@onready var _coin: TextureRect = $Canvas/PopupRow/Coin
@onready var _hit_button: Button = $Canvas/PopupRow/HitButton
@onready var _reward_flyout: Control = $Canvas/RewardFlyout
@onready var _number_strip: Control = $Canvas/RewardFlyout/NumberStrip


func _ready() -> void:
	custom_minimum_size = VIEW_SIZE
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blank_texture = _make_blank_texture()
	_display_font = load(DISPLAY_FONT_PATH) as FontFile
	_load_frame_sets()
	_cache_coin_frames()
	_apply_fonts_recursive(self)
	_apply_art_recursive(self)
	_row_home_position = _row.position
	_hit_button.pressed.connect(_on_hit_button_pressed)
	_center_canvas()
	_refresh_preview_state()
	set_process(true)


func _process(delta: float) -> void:
	if _coin_frames.is_empty() or not visible:
		return
	_coin_time += delta
	var frame_index := int(_coin_time / COIN_FRAME_SECONDS) % _coin_frames.size()
	_coin.texture = _coin_frames[frame_index]


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_instance_valid(_canvas):
		_center_canvas()


func show_discovery(monster_data: Dictionary = {}, animate: bool = true) -> void:
	var normalized := _normalize_monster_data(monster_data)
	if _row_tween:
		_row_tween.kill()
	_claim_in_progress = false
	_current_monster_id = int(normalized.get("id", normalized.get("monster_id", DEFAULT_PREVIEW_MONSTER_ID)))
	_title_label.text = "First time meeting this monster!"
	_found_label.text = "Found %s" % str(normalized.get("name", "Unknown Monster"))
	_ability_label.text = str(normalized.get("ability", normalized.get("description", "")))

	var monster_texture := _load_monster_texture(str(normalized.get("texture_path", "")), _current_monster_id)
	_monster_icon.texture = monster_texture
	_monster_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_monster_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

	_reward_flyout.visible = false
	_reward_flyout.modulate = Color.WHITE
	_reward_flyout.position = _row_home_position + REWARD_FLYOUT_START_OFFSET
	_row.position = _row_home_position
	_row.modulate = Color.WHITE
	_row.visible = true
	_hit_button.disabled = true
	visible = true
	if animate and not Engine.is_editor_hint():
		_play_row_enter()
	else:
		_hit_button.disabled = false
	call_deferred("_move_popup_to_front")


func claim_current_discovery() -> void:
	if _current_monster_id == 0 or _claim_in_progress or _hit_button.disabled:
		return
	_claim_in_progress = true
	_hit_button.disabled = true
	claimed.emit(_current_monster_id, reward_gold_amount)
	_play_reward_claim()
	_play_row_exit()


func hide_popup() -> void:
	visible = false
	_row.visible = false
	_reward_flyout.visible = false
	_clear_runtime_reward_flyouts()
	_claim_in_progress = false
	_hit_button.disabled = false
	if _row_tween:
		_row_tween.kill()
	_row.position = _row_home_position
	dismissed.emit(_current_monster_id)


func _move_popup_to_front() -> void:
	if is_inside_tree():
		move_to_front()


func _refresh_preview_state() -> void:
	if not Engine.is_editor_hint():
		visible = false
		return
	if not preview_in_editor:
		visible = false
		return
	show_discovery(_monster_from_database(DEFAULT_PREVIEW_MONSTER_ID), false)


func _normalize_monster_data(monster_data: Dictionary) -> Dictionary:
	var monster_id := int(monster_data.get("id", monster_data.get("monster_id", DEFAULT_PREVIEW_MONSTER_ID)))
	var from_database := _monster_from_database(monster_id)
	for key: String in monster_data.keys():
		from_database[key] = monster_data[key]
	return from_database


func _monster_from_database(monster_id: int) -> Dictionary:
	_load_monster_database()
	if _monster_database_by_id.has(monster_id):
		return (_monster_database_by_id[monster_id] as Dictionary).duplicate(true)
	return {
		"id": monster_id,
		"name": "Unknown Monster",
		"ability": "",
		"texture_path": _monster_texture_path(monster_id),
	}


func _load_monster_database() -> void:
	if not _monster_database_by_id.is_empty():
		return
	var raw_text := FileAccess.get_file_as_string(MONSTER_DATABASE_PATH)
	var data: Variant = JSON.parse_string(raw_text)
	if typeof(data) != TYPE_DICTIONARY:
		return
	for entry: Variant in data.get("monsters", []):
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var monster := entry as Dictionary
		var monster_id := int(monster.get("id", 0))
		if monster_id <= 0:
			continue
		_monster_database_by_id[monster_id] = monster.duplicate(true)


func _load_monster_texture(path: String, monster_id: int) -> Texture2D:
	var resolved_path := path if path != "" else _monster_texture_path(monster_id)
	if ResourceLoader.exists(resolved_path):
		var texture := load(resolved_path) as Texture2D
		if texture:
			return texture
	return _blank_texture


func _monster_texture_path(monster_id: int) -> String:
	return "res://ref/sprites/monster_%03d.png" % monster_id


func _play_reward_claim() -> void:
	_build_number_strip(reward_gold_amount, _number_strip)
	_reward_flyout.visible = false
	var flyout := _make_reward_flyout(reward_gold_amount)
	flyout.position = _row.position + REWARD_FLYOUT_START_OFFSET
	flyout.modulate = Color.WHITE
	_canvas.add_child(flyout)
	var reward_tween := create_tween()
	reward_tween.set_parallel(true)
	reward_tween.tween_property(flyout, "position", flyout.position + REWARD_FLYOUT_TRAVEL, REWARD_FLYOUT_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	reward_tween.tween_property(flyout, "modulate:a", 0.0, REWARD_FLYOUT_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	reward_tween.set_parallel(false)
	reward_tween.tween_callback(func() -> void:
		if is_instance_valid(flyout):
			flyout.queue_free()
		call_deferred("_hide_root_if_idle")
	)


func _play_row_enter() -> void:
	_row.position = _row_home_position + ROW_ENTER_START_OFFSET
	_row_tween = create_tween()
	_row.visible = true
	_row_tween.tween_property(_row, "position", _row_home_position + ROW_ENTER_OVERSHOOT_OFFSET, ROW_ENTER_UP_SECONDS).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	_row_tween.tween_interval(ROW_ENTER_HOLD_SECONDS)
	_row_tween.tween_property(_row, "position", _row_home_position, ROW_ENTER_SETTLE_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_row_tween.tween_callback(func() -> void:
		if visible and not _claim_in_progress:
			_hit_button.disabled = false
	)


func _play_row_exit() -> void:
	if _row_tween:
		_row_tween.kill()
	_row_tween = create_tween()
	_row_tween.tween_property(_row, "position", _row.position + ROW_EXIT_LEFT_OFFSET, ROW_EXIT_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_row_tween.tween_callback(func() -> void:
		_row.visible = false
		_row.position = _row_home_position
		_claim_in_progress = false
		_hit_button.disabled = false
		dismissed.emit(_current_monster_id)
		_hide_root_if_idle()
	)


func _make_reward_flyout(amount: int) -> Control:
	var flyout := Control.new()
	flyout.name = "RewardFlyoutRuntime"
	flyout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flyout.size = _reward_flyout.size
	var strip := Control.new()
	strip.name = "NumberStrip"
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.size = _number_strip.size
	flyout.add_child(strip)
	_build_number_strip(amount, strip)
	return flyout


func _clear_runtime_reward_flyouts() -> void:
	for child: Node in _canvas.get_children():
		if child.name == "RewardFlyoutRuntime":
			child.queue_free()


func _has_runtime_reward_flyout() -> bool:
	for child: Node in _canvas.get_children():
		if child.name == "RewardFlyoutRuntime" and is_instance_valid(child):
			return true
	return false


func _hide_root_if_idle() -> void:
	if _row.visible or _has_runtime_reward_flyout():
		return
	visible = false


func _build_number_strip(amount: int, target_strip: Control = null) -> void:
	var strip := target_strip if target_strip != null else _number_strip
	for child: Node in strip.get_children():
		child.queue_free()
	var cursor_x := 0.0
	for digit: String in str(maxi(amount, 0)):
		var digit_rect := TextureRect.new()
		digit_rect.name = "Digit%s" % digit
		digit_rect.texture = _frame_texture("number", "num_stat_%s.png" % digit)
		digit_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		digit_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		digit_rect.position = Vector2(cursor_x, 8.0)
		digit_rect.size = digit_rect.texture.get_size()
		strip.add_child(digit_rect)
		cursor_x += digit_rect.size.x - 1.0

	var gold_icon := TextureRect.new()
	gold_icon.name = "GoldIcon"
	gold_icon.texture = _frame_texture("common", "icon_gold.png")
	gold_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gold_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gold_icon.position = Vector2(cursor_x + 8.0, 0.0)
	gold_icon.size = gold_icon.texture.get_size()
	strip.add_child(gold_icon)
	strip.size = Vector2(cursor_x + 8.0 + gold_icon.size.x, maxf(44.0, gold_icon.size.y))


func _on_hit_button_pressed() -> void:
	claim_current_discovery()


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


func _cache_coin_frames() -> void:
	_coin_frames.clear()
	for frame_name: String in COIN_FRAME_NAMES:
		_coin_frames.append(_frame_texture("puzzle", frame_name))
	if not _coin_frames.is_empty():
		_coin.texture = _coin_frames[0]


func _apply_fonts_recursive(node: Node) -> void:
	if node is Label and _display_font:
		var label := node as Label
		label.add_theme_font_override("font", _display_font)
		label.add_theme_color_override("font_color", Color(0.96, 0.93, 0.82))
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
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
	if texture:
		node.texture = texture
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


func _center_canvas() -> void:
	if not is_instance_valid(_canvas):
		return
	var host_size := size
	if host_size.x <= 1.0 or host_size.y <= 1.0:
		host_size = VIEW_SIZE
	var scale_factor := minf(host_size.x / VIEW_SIZE.x, host_size.y / VIEW_SIZE.y)
	if not is_finite(scale_factor) or scale_factor <= 0.0:
		scale_factor = 1.0
	_canvas.scale = Vector2.ONE * scale_factor
	_canvas.position = (host_size - VIEW_SIZE * scale_factor) * 0.5
