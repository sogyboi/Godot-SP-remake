extends Control

signal dismissed(kind: String, monster_id: int)

const VIEW_SIZE := Vector2(640.0, 1136.0)
const DISPLAY_FONT_PATH := "res://ref/assets/russia.ttf"
const DEFAULT_PREVIEW_MONSTER_ID := 1
const CARD_ENTER_OFFSET := Vector2(0.0, 90.0)

const ATLAS_TEXTURES := {
	"effect": preload("res://ref/assets/medium/effect.png"),
	"reward": preload("res://ref/assets/medium/reward.png"),
	"locallabel_en": preload("res://ref/assets/medium/locallabel_en.png"),
	"bossclear": preload("res://ref/assets/medium/bossclear.png"),
}
const FRAME_JSON_PATHS := {
	"effect": "res://ref/assets/medium/effect_parsed.json",
	"reward": "res://ref/assets/medium/reward_parsed.json",
	"locallabel_en": "res://ref/assets/medium/locallabel_en_parsed.json",
	"bossclear": "res://ref/assets/medium/bossclear_parsed.json",
}

var current_kind := ""
var current_monster_id := 0

var _atlas_images: Dictionary = {}
var _frame_sets: Dictionary = {}
var _texture_cache: Dictionary = {}
var _blank_texture: Texture2D
var _display_font: FontFile
var _intro_tween: Tween
var _glow_tween: Tween
var _dismiss_in_progress := false

var _shade: ColorRect
var _canvas: Control
var _content: Control
var _boss_label_sprite: TextureRect
var _clear_background: TextureRect
var _clear_overlay: TextureRect
var _clear_rank_label: TextureRect
var _card_panel: Panel
var _card_art: TextureRect
var _card_art_tint: ColorRect
var _card_glow: TextureRect
var _boss_name_label: Label
var _header_divider: ColorRect
var _quote_strip: ColorRect
var _quote_label: Label
var _touch_to_skip: TextureRect
var _dismiss_button: Button


func _ready() -> void:
	_blank_texture = _make_blank_texture()
	_display_font = load(DISPLAY_FONT_PATH) as FontFile
	_load_frame_sets()
	_build_nodes()
	_center_canvas()
	visible = false
	set_process(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_center_canvas()


func show_boss_encounter(monster_data: Dictionary = {}, options: Dictionary = {}) -> void:
	_show_dialog("encounter", monster_data, options)


func show_boss_clear(monster_data: Dictionary = {}, options: Dictionary = {}) -> void:
	_show_dialog("clear", monster_data, options)


func dismiss_current_dialog() -> void:
	if not visible or _dismiss_in_progress:
		return
	_dismiss_in_progress = true
	_dismiss_button.disabled = true
	_clear_tweens()
	var kind := current_kind
	var monster_id := current_monster_id
	var tween := create_tween()
	tween.tween_property(_content, "modulate:a", 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		visible = false
		set_process(false)
		_dismiss_in_progress = false
		_dismiss_button.disabled = false
		dismissed.emit(kind, monster_id)
	)


func hide_popup() -> void:
	if not visible:
		return
	_clear_tweens()
	visible = false
	set_process(false)
	_dismiss_in_progress = false
	_dismiss_button.disabled = false
	dismissed.emit(current_kind, current_monster_id)


func is_showing_kind(kind: String) -> bool:
	return visible and current_kind == kind


func _process(delta: float) -> void:
	if not visible:
		return
	if _card_glow != null:
		_card_glow.rotation += delta * 0.42


func _show_dialog(kind: String, monster_data: Dictionary, options: Dictionary) -> void:
	var normalized := _normalize_monster_data(monster_data)
	current_kind = kind
	current_monster_id = int(normalized.get("monster_id", normalized.get("id", DEFAULT_PREVIEW_MONSTER_ID)))
	_dismiss_in_progress = false
	_dismiss_button.disabled = false

	_boss_name_label.text = str(normalized.get("name", "Boss Monster")).strip_edges()
	if _boss_name_label.text == "":
		_boss_name_label.text = "Boss Monster"

	var default_quote := str(normalized.get("defeat_quote", "")) if kind == "clear" else str(normalized.get("boss_intro_quote", normalized.get("intro_quote", "")))
	var quote := str(options.get("quote", default_quote)).strip_edges()
	_quote_label.text = quote if quote != "" else "..."
	_card_art.texture = _load_card_texture(normalized, current_monster_id)

	var is_clear := kind == "clear"
	_boss_label_sprite.visible = true
	_clear_background.visible = false
	_clear_overlay.visible = is_clear
	_clear_rank_label.visible = false
	_card_art_tint.visible = is_clear
	_card_panel.modulate = Color(1.0, 0.92, 0.76, 1.0) if is_clear else Color.WHITE
	_card_glow.modulate = Color(0.88, 0.9, 0.84, 0.34) if is_clear else Color(0.86, 0.9, 1.0, 0.32)

	_content.modulate = Color.WHITE
	_content.position = Vector2.ZERO
	_content.scale = Vector2.ONE
	visible = true
	set_process(true)
	call_deferred("_move_popup_to_front")
	_play_intro_animation(is_clear)
	_start_card_glow()


func _move_popup_to_front() -> void:
	if is_inside_tree():
		move_to_front()


func _build_nodes() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = VIEW_SIZE

	_shade = ColorRect.new()
	_shade.name = "Shade"
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.color = Color(0.0, 0.0, 0.0, 0.62)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)

	_canvas = Control.new()
	_canvas.name = "Canvas"
	_canvas.size = VIEW_SIZE
	_canvas.custom_minimum_size = VIEW_SIZE
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)

	_content = Control.new()
	_content.name = "Content"
	_content.size = VIEW_SIZE
	_content.custom_minimum_size = VIEW_SIZE
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_content)

	var marble := _make_texture_rect("MarbleLight", _frame_texture("reward", "marblelight.png"), Vector2(114.0, 214.0), Vector2(412.0, 412.0), TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	marble.modulate = Color(1.0, 0.86, 0.52, 0.04)
	_content.add_child(marble)

	var lightning_a := _make_texture_rect("LightningA", _frame_texture("reward", "lightning_a0.png"), Vector2(100.0, 232.0), Vector2(440.0, 430.0), TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	lightning_a.modulate = Color(1.0, 0.94, 0.7, 0.18)
	_content.add_child(lightning_a)

	var lightning_b := _make_texture_rect("LightningB", _frame_texture("reward", "lightning_a1.png"), Vector2(106.0, 352.0), Vector2(428.0, 294.0), TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	lightning_b.modulate = Color(0.95, 0.85, 0.62, 0.12)
	_content.add_child(lightning_b)

	var effect := _make_texture_rect("EffectBurst", _frame_texture("effect", "effectimg_1.png"), Vector2(120.0, 270.0), Vector2(400.0, 400.0), TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	effect.modulate = Color(1.0, 0.85, 0.55, 0.08)
	_content.add_child(effect)

	_card_glow = _make_texture_rect("CardGlow", _frame_texture("effect", "skilleffectui_1.png"), Vector2(110.0, 228.0), Vector2(420.0, 544.0), TextureRect.STRETCH_SCALE)
	_card_glow.pivot_offset = _card_glow.size * 0.5
	_content.add_child(_card_glow)

	_clear_background = _make_texture_rect("BossClearBackground", _frame_texture("bossclear", "boss_clear_bg.png"), Vector2(62.0, 172.0), Vector2(516.0, 288.0), TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	_content.add_child(_clear_background)

	_card_panel = Panel.new()
	_card_panel.name = "BossCard"
	_card_panel.position = Vector2(108.0, 238.0)
	_card_panel.size = Vector2(424.0, 542.0)
	_card_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.018, 0.018, 0.018, 0.98), Color(0.72, 0.74, 0.68, 0.98), 4, 3))
	_content.add_child(_card_panel)

	_card_art = TextureRect.new()
	_card_art.name = "BossCardArt"
	_card_art.position = Vector2(11.0, 10.0)
	_card_art.size = Vector2(402.0, 522.0)
	_card_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_card_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_card_art.clip_contents = true
	_card_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_panel.add_child(_card_art)

	_card_art_tint = ColorRect.new()
	_card_art_tint.name = "BossClearRedTint"
	_card_art_tint.position = _card_art.position
	_card_art_tint.size = _card_art.size
	_card_art_tint.color = Color(1.0, 0.0, 0.0, 0.58)
	_card_art_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_art_tint.visible = false
	_card_panel.add_child(_card_art_tint)

	_clear_overlay = _make_texture_rect("BossClearOverlay", _frame_texture("bossclear", "boss_clear_bg.png"), Vector2(1.0, -7.0), Vector2(422.0, 556.0), TextureRect.STRETCH_SCALE)
	_card_panel.add_child(_clear_overlay)

	_boss_label_sprite = _make_texture_rect("BossMonsterLabel", _frame_texture("locallabel_en", "bossmonster.png"), Vector2(68.0, 26.0), Vector2(504.0, 74.0), TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	_content.add_child(_boss_label_sprite)

	_clear_rank_label = _make_texture_rect("BossClearRankLabel", _frame_texture("locallabel_en", "highnormal_w.png"), Vector2(214.0, 626.0), Vector2(212.0, 52.0), TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	_content.add_child(_clear_rank_label)

	_boss_name_label = _make_label("BossNameLabel", Vector2(74.0, 96.0), Vector2(492.0, 42.0), 30, Color(1.0, 1.0, 1.0))
	_boss_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(_boss_name_label)

	_header_divider = ColorRect.new()
	_header_divider.name = "HeaderDivider"
	_header_divider.position = Vector2(0.0, 138.0)
	_header_divider.size = Vector2(VIEW_SIZE.x, 2.0)
	_header_divider.color = Color(1.0, 1.0, 1.0, 0.48)
	_header_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(_header_divider)

	_quote_strip = ColorRect.new()
	_quote_strip.name = "QuoteStrip"
	_quote_strip.position = Vector2(0.0, 860.0)
	_quote_strip.size = Vector2(VIEW_SIZE.x, 104.0)
	_quote_strip.color = Color(0.78, 0.78, 0.72, 0.5)
	_quote_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(_quote_strip)

	_quote_label = _make_label("QuoteLabel", Vector2(22.0, 872.0), Vector2(596.0, 78.0), 24, Color(1.0, 1.0, 1.0))
	_quote_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quote_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_quote_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quote_label.clip_text = true
	_content.add_child(_quote_label)

	_touch_to_skip = _make_texture_rect("TouchToSkip", _frame_texture("locallabel_en", "touchtoskip.png"), Vector2(226.0, 1002.0), Vector2(188.0, 38.0), TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	_touch_to_skip.modulate = Color(1.0, 1.0, 1.0, 0.86)
	_content.add_child(_touch_to_skip)

	_dismiss_button = Button.new()
	_dismiss_button.name = "DismissButton"
	_dismiss_button.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dismiss_button.focus_mode = Control.FOCUS_NONE
	_dismiss_button.mouse_filter = Control.MOUSE_FILTER_STOP
	_dismiss_button.flat = true
	var empty_style := StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		_dismiss_button.add_theme_stylebox_override(state, empty_style)
	_dismiss_button.pressed.connect(_on_dismiss_pressed)
	add_child(_dismiss_button)


func _make_texture_rect(node_name: String, texture: Texture2D, position: Vector2, node_size: Vector2, stretch_mode: TextureRect.StretchMode) -> TextureRect:
	var rect := TextureRect.new()
	rect.name = node_name
	rect.texture = texture if texture != null else _blank_texture
	rect.position = position
	rect.size = node_size
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = stretch_mode
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


func _make_label(node_name: String, position: Vector2, node_size: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.name = node_name
	label.position = position
	label.size = node_size
	label.add_theme_font_override("font", _display_font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.014, 0.008, 0.98))
	label.add_theme_constant_override("outline_size", 4)
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _panel_style(fill: Color, border: Color, border_width: int, corner_radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(corner_radius)
	return style


func _play_intro_animation(is_clear: bool) -> void:
	_clear_tweens()
	_content.position = CARD_ENTER_OFFSET
	_content.modulate.a = 0.0
	_content.scale = Vector2(0.94, 0.94)
	_content.pivot_offset = VIEW_SIZE * 0.5
	_intro_tween = create_tween()
	_intro_tween.set_parallel(true)
	_intro_tween.tween_property(_content, "position", Vector2.ZERO, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_intro_tween.tween_property(_content, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_intro_tween.tween_property(_content, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if is_clear:
		_clear_overlay.scale = Vector2(1.04, 1.04)
		_intro_tween.tween_property(_clear_overlay, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _start_card_glow() -> void:
	if _glow_tween != null and _glow_tween.is_valid():
		_glow_tween.kill()
	_card_glow.modulate.a = 0.66
	_glow_tween = create_tween()
	_glow_tween.set_loops()
	_glow_tween.tween_property(_card_glow, "modulate:a", 0.18, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_glow_tween.tween_property(_card_glow, "modulate:a", 0.36, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _clear_tweens() -> void:
	if _intro_tween != null and _intro_tween.is_valid():
		_intro_tween.kill()
	_intro_tween = null
	if _glow_tween != null and _glow_tween.is_valid():
		_glow_tween.kill()
	_glow_tween = null


func _normalize_monster_data(monster_data: Dictionary) -> Dictionary:
	var normalized := monster_data.duplicate(true)
	var monster_id := int(normalized.get("monster_id", normalized.get("id", DEFAULT_PREVIEW_MONSTER_ID)))
	normalized["id"] = monster_id
	normalized["monster_id"] = monster_id
	if not normalized.has("card_id"):
		normalized["card_id"] = int(normalized.get("catalog_id", normalized.get("asset_id", monster_id)))
	if str(normalized.get("name", "")).strip_edges() == "":
		normalized["name"] = "Boss Monster"
	return normalized


func _load_card_texture(monster_data: Dictionary, monster_id: int) -> Texture2D:
	var card_id := int(monster_data.get("card_id", monster_data.get("catalog_id", monster_data.get("asset_id", monster_id))))
	var card_path := "res://ref/sprites/qb_card_%03d.png" % card_id
	if ResourceLoader.exists(card_path):
		var card_texture := load(card_path) as Texture2D
		if card_texture:
			return card_texture
	var texture_path := str(monster_data.get("texture_path", "")).strip_edges()
	if texture_path != "" and ResourceLoader.exists(texture_path):
		var fallback_texture := load(texture_path) as Texture2D
		if fallback_texture:
			return fallback_texture
	var monster_path := "res://ref/sprites/monster_%03d.png" % monster_id
	if ResourceLoader.exists(monster_path):
		var monster_texture := load(monster_path) as Texture2D
		if monster_texture:
			return monster_texture
	return _blank_texture


func _on_dismiss_pressed() -> void:
	dismiss_current_dialog()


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


func _frame_texture(frame_set: String, sprite_name: String) -> Texture2D:
	var cache_key := "frame:%s:%s" % [frame_set, sprite_name]
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key]
	var frame_data: Dictionary = _frame_sets.get(frame_set, {}).get(sprite_name, {})
	if frame_data.is_empty():
		_texture_cache[cache_key] = _blank_texture
		return _blank_texture
	var texture := _texture_from_frame_data(frame_set, frame_data)
	_texture_cache[cache_key] = texture
	return texture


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
		var viewport := get_viewport()
		host_size = viewport.get_visible_rect().size if viewport != null else VIEW_SIZE
		if host_size.x <= 1.0 or host_size.y <= 1.0:
			host_size = VIEW_SIZE
	var scale_factor := minf(host_size.x / VIEW_SIZE.x, host_size.y / VIEW_SIZE.y)
	if not is_finite(scale_factor) or scale_factor <= 0.0:
		scale_factor = 1.0
	_canvas.scale = Vector2.ONE * scale_factor
	_canvas.position = (host_size - VIEW_SIZE * scale_factor) * 0.5
