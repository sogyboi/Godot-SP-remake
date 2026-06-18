extends Control

const VIEW_SIZE := Vector2(640.0, 1136.0)
const DISPLAY_FONT_PATH := "res://ref/assets/russia.ttf"

const MAIN_BG: Texture2D = preload("res://ref/assets/main_bg.jpg")
const BG_02: Texture2D = preload("res://ref/assets/medium/bg_02.jpg")
const INTRO_ATLAS: Texture2D = preload("res://ref/assets/medium/intro.png")
const LOCALLABEL_EN_ATLAS: Texture2D = preload("res://ref/assets/medium/locallabel_en.png")
const EFFECT_ATLAS: Texture2D = preload("res://ref/assets/medium/effect.png")
const LOGO_ATLAS: Texture2D = preload("res://ref/assets/medium/logo.png")

const ENTERFLY_LOGO: Texture2D = preload("res://ref/assets/enterfly_logo.png")
const GAMEVIL_LOGO: Texture2D = preload("res://ref/assets/gamevil_ci_p.png")
const FIREFLY_TEXTURE: Texture2D = preload("res://ref/assets/firefly_01.png")
const EXPLODING_TEXTURE: Texture2D = preload("res://ref/assets/exploding_01.png")
const PARTICLE_FALLBACK_TEXTURE: Texture2D = preload("res://ref/assets/medium/particle.png")

const INTRO_FRAMES := {
	"Privacy Policy.png": Rect2(2, 952, 180, 40),
	"bead0.png": Rect2(752, 878, 144, 144),
	"bead1.png": Rect2(606, 733, 144, 144),
	"bead10.png": Rect2(752, 732, 144, 144),
	"bead11.png": Rect2(606, 2, 145, 145),
	"bead12.png": Rect2(606, 587, 144, 144),
	"bead2.png": Rect2(752, 586, 144, 144),
	"bead3.png": Rect2(606, 441, 144, 144),
	"bead4.png": Rect2(752, 440, 144, 144),
	"bead5.png": Rect2(606, 295, 144, 144),
	"bead6.png": Rect2(752, 294, 144, 144),
	"bead7.png": Rect2(753, 2, 145, 144),
	"bead8.png": Rect2(606, 149, 144, 144),
	"bead9.png": Rect2(753, 148, 144, 144),
	"title0.png": Rect2(2, 477, 602, 473),
	"title1.png": Rect2(2, 2, 602, 473),
}

const LOCALLABEL_EN_FRAMES := {
	"title_subtitle.png": Rect2(2, 2, 598, 47),
	"taptostart.png": Rect2(852, 425, 159, 23),
	"taptostart_ov.png": Rect2(852, 361, 167, 31),
}

const EFFECT_FRAMES := {
	"effectimg_4.png": Rect2(331, 646, 640, 56),
}

const LOGO_FRAMES := {
	"googleplay_logo.png": Rect2(314, 2, 594, 140),
}

const PHASE4_BEADS := [
	{"frame": "bead0.png", "target": Vector2(124.0, 458.0), "scale": 0.25, "drift": Vector2(-10.0, 0.0)},
	{"frame": "bead1.png", "target": Vector2(15.0, 110.0), "scale": 1.50, "drift": Vector2(10.0, 0.0)},
	{"frame": "bead2.png", "target": Vector2(117.0, 380.0), "scale": 0.50, "drift": Vector2(-10.0, 0.0)},
	{"frame": "bead3.png", "target": Vector2(188.0, 251.0), "scale": 0.90, "drift": Vector2(-10.0, 0.0)},
	{"frame": "bead4.png", "target": Vector2(310.0, 20.0), "scale": 2.60, "drift": Vector2(-10.0, 0.0)},
	{"frame": "bead5.png", "target": Vector2(305.0, 250.0), "scale": 0.70, "drift": Vector2(-10.0, 0.0)},
	{"frame": "bead6.png", "target": Vector2(200.0, 350.0), "scale": 0.57, "drift": Vector2(10.0, 0.0)},
	{"frame": "bead7.png", "target": Vector2(256.0, 403.0), "scale": 0.55, "drift": Vector2(-10.0, 0.0)},
	{"frame": "bead8.png", "target": Vector2(69.0, 418.0), "scale": 0.54, "drift": Vector2(10.0, 0.0)},
	{"frame": "bead9.png", "target": Vector2(55.0, 301.0), "scale": 0.71, "drift": Vector2(10.0, 0.0)},
	{"frame": "bead10.png", "target": Vector2(85.0, 210.0), "scale": 0.77, "drift": Vector2(-10.0, 0.0)},
	{"frame": "bead11.png", "target": Vector2(188.0, 430.0), "scale": 0.21, "drift": Vector2(-10.0, 0.0)},
]

enum PreviewMode {
	LOGO,
	PHASE4,
	PHASE5,
}

var _content_root: Control
var _info_label: Label
var _buttons: Dictionary = {}
var _layers: Dictionary = {}
var _display_font: FontFile

var _phase4_center_bead: Sprite2D
var _phase4_bead_sprites: Array[Dictionary] = []
var _phase4_label: Label

var _phase5_title0: Sprite2D
var _phase5_title1: Sprite2D
var _phase5_subtitle: Sprite2D
var _phase5_tap_overlay: Sprite2D
var _phase5_tap_base: Sprite2D
var _phase5_effect_bar: Sprite2D

func _ready() -> void:
	custom_minimum_size = VIEW_SIZE
	clip_contents = true
	_display_font = load(DISPLAY_FONT_PATH) as FontFile

	_build_shell()
	_build_logo_preview()
	_build_phase4_preview()
	_build_phase5_preview()
	_show_mode(PreviewMode.PHASE5)


func _build_shell() -> void:
	_content_root = Control.new()
	_content_root.name = "ContentRoot"
	_set_full_rect(_content_root)
	add_child(_content_root)

	var toolbar := PanelContainer.new()
	toolbar.name = "Toolbar"
	toolbar.anchor_right = 1.0
	toolbar.offset_left = 12.0
	toolbar.offset_top = 12.0
	toolbar.offset_right = -12.0
	toolbar.offset_bottom = 68.0
	var toolbar_style := StyleBoxFlat.new()
	toolbar_style.bg_color = Color(0.05, 0.06, 0.10, 0.85)
	toolbar_style.border_width_left = 2
	toolbar_style.border_width_top = 2
	toolbar_style.border_width_right = 2
	toolbar_style.border_width_bottom = 2
	toolbar_style.border_color = Color(0.63, 0.77, 0.95, 0.45)
	toolbar_style.corner_radius_top_left = 12
	toolbar_style.corner_radius_top_right = 12
	toolbar_style.corner_radius_bottom_right = 12
	toolbar_style.corner_radius_bottom_left = 12
	toolbar.add_theme_stylebox_override("panel", toolbar_style)
	add_child(toolbar)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 8)
	toolbar.add_child(margin)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_theme_constant_override("separation", 8)
	margin.add_child(row)

	_add_mode_button(row, "Logo Splash", PreviewMode.LOGO)
	_add_mode_button(row, "Intro Phase 4", PreviewMode.PHASE4)
	_add_mode_button(row, "Title Phase 5", PreviewMode.PHASE5)

	_info_label = Label.new()
	_info_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_info_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_info_label.add_theme_font_size_override("font_size", 16)
	_info_label.add_theme_color_override("font_color", Color(0.93, 0.95, 1.0))
	if _display_font:
		_info_label.add_theme_font_override("font", _display_font)
	row.add_child(_info_label)


func _add_mode_button(parent: Control, text: String, mode: PreviewMode) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(118.0, 0.0)
	button.pressed.connect(_show_mode.bind(mode))
	parent.add_child(button)
	_buttons[mode] = button


func _build_logo_preview() -> void:
	var layer := _make_layer("LogoLayer")
	_add_full_color(layer, Color(0.97, 0.98, 1.0), "Backdrop")
	_add_gradient_vignette(layer)

	var panel_positions: Array[Vector2] = [Vector2(320.0, 246.0), Vector2(320.0, 568.0), Vector2(320.0, 874.0)]
	var panel_titles: Array[String] = ["GAMEVIL", "ENTERFLY", "GOOGLE PLAY"]
	for i in panel_positions.size():
		_add_logo_panel(layer, panel_positions[i], panel_titles[i], i == 1)

	var gamevil := _add_sprite(layer, GAMEVIL_LOGO, Vector2(320.0, 246.0), Vector2(1.0, 1.0), 5)
	gamevil.scale = Vector2(0.92, 0.92)

	var enterfly := _add_sprite(layer, ENTERFLY_LOGO, Vector2(320.0, 568.0), Vector2(1.0, 1.0), 5)
	enterfly.scale = Vector2(0.86, 0.86)

	var googleplay := _add_sprite(layer, _atlas_texture(LOGO_ATLAS, LOGO_FRAMES["googleplay_logo.png"]), Vector2(320.0, 874.0), Vector2(1.0, 1.0), 5)
	googleplay.scale = Vector2(0.88, 0.88)

	var splash_label := _add_centered_label(layer, "Recovered splash flow: centered box + single logo helper", Vector2(320.0, 1065.0), Vector2(560.0, 30.0), 18, Color(0.18, 0.22, 0.34))
	splash_label.self_modulate.a = 0.9

	_layers[PreviewMode.LOGO] = layer


func _build_phase4_preview() -> void:
	var layer := _make_layer("Phase4Layer")
	_add_full_color(layer, Color(0.02, 0.03, 0.05), "Backdrop")
	_add_fullscreen_sprite(layer, MAIN_BG, "MainBackground", 0)
	var overlay_bg := _add_fullscreen_sprite(layer, BG_02, "OverlayBackground", 1)
	overlay_bg.modulate = Color(1.0, 1.0, 1.0, 0.84)

	var glow := _add_sprite(layer, EXPLODING_TEXTURE, _anchor_center(Vector2(0.0, 120.0)), Vector2(0.95, 0.95), 2)
	glow.modulate = Color(1.0, 0.93, 0.75, 0.28)
	var firefly := _add_sprite(layer, FIREFLY_TEXTURE, _anchor_center(Vector2(0.0, 100.0)), Vector2(1.10, 1.10), 3)
	firefly.modulate = Color(1.0, 1.0, 1.0, 0.24)
	var leaf_fallback := _add_sprite(layer, PARTICLE_FALLBACK_TEXTURE, _anchor_center(Vector2(0.0, 80.0)), Vector2(1.20, 1.20), 2)
	leaf_fallback.modulate = Color(0.82, 1.0, 0.88, 0.10)

	_phase4_center_bead = _add_sprite(layer, _atlas_texture(INTRO_ATLAS, INTRO_FRAMES["bead12.png"]), _anchor_center(Vector2(0.0, 20.0)), Vector2.ZERO, 10)
	_phase4_center_bead.modulate.a = 0.0

	for bead_data: Dictionary in PHASE4_BEADS:
		var bead: Sprite2D = _add_sprite(layer, _atlas_texture(INTRO_ATLAS, INTRO_FRAMES[bead_data["frame"]]), _anchor_center(Vector2(0.0, 20.0)), Vector2.ZERO, 10)
		bead.modulate.a = 0.0
		_phase4_bead_sprites.append({
			"node": bead,
			"target": _cocos_to_canvas(bead_data.target),
			"scale": bead_data.scale,
			"drift": bead_data.drift,
		})

	_phase4_label = _add_centered_label(layer, "INTRO / PHASE 3", _anchor_bottom(Vector2(0.0, 70.0)), Vector2(560.0, 48.0), 28, Color(0.93, 0.97, 1.0))
	_phase4_label.modulate.a = 0.0

	var phase_note := _add_centered_label(layer, "Beads start at WIN_CENTER + (0, 20) and fan out to recovered MoveTo targets", Vector2(320.0, 1032.0), Vector2(600.0, 28.0), 15, Color(0.86, 0.90, 1.0))
	phase_note.modulate.a = 0.8

	_layers[PreviewMode.PHASE4] = layer


func _build_phase5_preview() -> void:
	var layer := _make_layer("Phase5Layer")
	_add_full_color(layer, Color(0.02, 0.03, 0.05), "Backdrop")
	_add_fullscreen_sprite(layer, MAIN_BG, "MainBackground", 0)

	var particle := _add_sprite(layer, PARTICLE_FALLBACK_TEXTURE, _anchor_center(), Vector2(1.08, 1.08), 1)
	particle.modulate = Color(0.82, 1.0, 0.90, 0.10)
	var firefly := _add_sprite(layer, FIREFLY_TEXTURE, _anchor_center(), Vector2(0.90, 0.90), 1)
	firefly.modulate = Color(1.0, 1.0, 1.0, 0.18)

	_phase5_title0 = _add_sprite(layer, _atlas_texture(INTRO_ATLAS, INTRO_FRAMES["title0.png"]), _anchor_top(Vector2(0.0, -85.0)), Vector2(0.85, 0.85), 5)
	_phase5_title1 = _add_sprite(layer, _atlas_texture(INTRO_ATLAS, INTRO_FRAMES["title1.png"]), _anchor_top(Vector2(0.0, -85.0)), Vector2(0.85, 0.85), 6)
	_phase5_title1.modulate = Color(1.0, 1.0, 1.0, 0.72)

	_phase5_subtitle = _add_sprite(layer, _atlas_texture(LOCALLABEL_EN_ATLAS, LOCALLABEL_EN_FRAMES["title_subtitle.png"]), _anchor_top(Vector2(0.0, -165.0)), Vector2(1.0, 1.0), 7)
	_phase5_effect_bar = _add_sprite(layer, _atlas_texture(EFFECT_ATLAS, EFFECT_FRAMES["effectimg_4.png"]), _anchor_bottom(Vector2(0.0, 30.0)), Vector2(1.0, 1.0), 4)
	_phase5_tap_base = _add_sprite(layer, _atlas_texture(LOCALLABEL_EN_ATLAS, LOCALLABEL_EN_FRAMES["taptostart.png"]), _anchor_bottom(Vector2(0.0, 45.0)), Vector2(1.0, 1.0), 8)
	_phase5_tap_overlay = _add_sprite(layer, _atlas_texture(LOCALLABEL_EN_ATLAS, LOCALLABEL_EN_FRAMES["taptostart_ov.png"]), _anchor_bottom(Vector2(0.0, 45.0)), Vector2(1.0, 1.0), 9)

	var copyright := _add_centered_label(layer, "COPYRIGHT GAMEVIL INC.", Vector2(320.0, 1120.0), Vector2(500.0, 20.0), 16, Color(0.88, 0.90, 0.96, 0.88))

	var privacy := TextureButton.new()
	privacy.name = "PrivacyPolicy"
	privacy.texture_normal = _atlas_texture(INTRO_ATLAS, INTRO_FRAMES["Privacy Policy.png"])
	privacy.position = Vector2(320.0, 985.0) - Vector2(90.0, 20.0)
	privacy.modulate = Color(1.0, 1.0, 1.0, 0.88)
	layer.add_child(privacy)

	var title_note := _add_centered_label(layer, "Recovered from phase5 atlas calls: title stack, subtitle, tap prompt, copyright, privacy policy", Vector2(320.0, 1032.0), Vector2(610.0, 28.0), 15, Color(0.86, 0.90, 1.0))
	title_note.modulate.a = 0.82
	copyright.modulate.a = 0.92

	_layers[PreviewMode.PHASE5] = layer


func _show_mode(mode: PreviewMode) -> void:
	for key in _layers.keys():
		var layer: Control = _layers[key]
		layer.visible = key == mode

	for key in _buttons.keys():
		var button: Button = _buttons[key]
		button.disabled = key == mode

	match mode:
		PreviewMode.LOGO:
			_info_label.text = "Centered splash helpers from SceneLogo::onEnter"
		PreviewMode.PHASE4:
			_info_label.text = "Cocos2d coordinates converted to Godot canvas positions"
			_play_phase4_animation()
		PreviewMode.PHASE5:
			_info_label.text = "Title screen stack from SceneIntro::phase5"
			_play_phase5_animation()


func _play_phase4_animation() -> void:
	var origin: Vector2 = _anchor_center(Vector2(0.0, 20.0))

	_phase4_center_bead.position = origin
	_phase4_center_bead.scale = Vector2.ZERO
	_phase4_center_bead.modulate.a = 0.0
	var center_tween := create_tween()
	center_tween.tween_property(_phase4_center_bead, "modulate:a", 1.0, 0.18)
	center_tween.parallel().tween_property(_phase4_center_bead, "scale", Vector2(0.20, 0.20), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	_phase4_label.modulate.a = 0.0
	var label_tween := create_tween()
	label_tween.tween_interval(0.3)
	label_tween.tween_property(_phase4_label, "modulate:a", 1.0, 0.35)

	for i in _phase4_bead_sprites.size():
		var bead_data: Dictionary = _phase4_bead_sprites[i]
		var bead: Sprite2D = bead_data["node"]
		var target: Vector2 = bead_data["target"]
		var scale_value: float = bead_data["scale"]
		var drift: Vector2 = bead_data["drift"]

		bead.position = origin
		bead.scale = Vector2.ZERO
		bead.modulate.a = 0.0

		var tween := create_tween()
		tween.tween_interval(0.10 + float(i) * 0.08)
		tween.parallel().tween_property(bead, "position", target, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(bead, "scale", Vector2.ONE * scale_value, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(bead, "modulate:a", 1.0, 0.18)
		tween.tween_callback(_start_sprite_hover.bind(bead, target, drift))


func _play_phase5_animation() -> void:
	_phase5_title0.scale = Vector2(2.8, 2.8)
	_phase5_title1.scale = Vector2(0.85, 0.85)
	_phase5_title1.modulate.a = 0.72
	_phase5_subtitle.scale = Vector2(1.2, 1.2)
	_phase5_subtitle.modulate.a = 0.0
	_phase5_tap_base.modulate.a = 1.0
	_phase5_tap_overlay.modulate.a = 1.0
	_phase5_effect_bar.modulate.a = 0.55

	var title_tween := create_tween()
	title_tween.tween_property(_phase5_title0, "scale", Vector2(0.7, 0.7), 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	title_tween.tween_property(_phase5_title0, "scale", Vector2(0.85, 0.85), 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	var subtitle_tween := create_tween()
	subtitle_tween.tween_interval(0.18)
	subtitle_tween.parallel().tween_property(_phase5_subtitle, "modulate:a", 1.0, 0.20)
	subtitle_tween.parallel().tween_property(_phase5_subtitle, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var title1_tween := create_tween().set_loops()
	title1_tween.tween_property(_phase5_title1, "modulate:a", 0.28, 1.0)
	title1_tween.tween_property(_phase5_title1, "modulate:a", 0.82, 1.0)

	var tap_tween := create_tween().set_loops()
	tap_tween.tween_property(_phase5_tap_overlay, "modulate:a", 0.12, 0.8)
	tap_tween.tween_property(_phase5_tap_overlay, "modulate:a", 1.0, 0.8)

	var effect_tween := create_tween().set_loops()
	effect_tween.tween_property(_phase5_effect_bar, "modulate:a", 0.24, 1.0)
	effect_tween.tween_property(_phase5_effect_bar, "modulate:a", 0.58, 1.0)


func _start_sprite_hover(sprite: Sprite2D, base_position: Vector2, drift: Vector2) -> void:
	var target_a := base_position + Vector2(drift.x, -6.0)
	var target_b := base_position + Vector2(-drift.x * 0.35, 6.0)
	var tween := create_tween().set_loops()
	tween.tween_property(sprite, "position", target_a, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(sprite, "position", target_b, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _make_layer(layer_name: String) -> Control:
	var layer := Control.new()
	layer.name = layer_name
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_full_rect(layer)
	_content_root.add_child(layer)
	return layer


func _set_full_rect(control: Control) -> void:
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _add_full_color(parent: Control, color: Color, rect_name: String) -> ColorRect:
	var rect := ColorRect.new()
	rect.name = rect_name
	rect.color = color
	_set_full_rect(rect)
	parent.add_child(rect)
	return rect


func _add_gradient_vignette(parent: Control) -> void:
	var top := ColorRect.new()
	top.color = Color(0.05, 0.08, 0.14, 0.08)
	top.anchor_right = 1.0
	top.offset_right = 0.0
	top.offset_bottom = 280.0
	parent.add_child(top)

	var bottom := ColorRect.new()
	bottom.color = Color(0.10, 0.12, 0.20, 0.10)
	bottom.anchor_top = 1.0
	bottom.anchor_right = 1.0
	bottom.anchor_bottom = 1.0
	bottom.offset_top = -250.0
	parent.add_child(bottom)


func _add_logo_panel(parent: Control, center_position: Vector2, caption: String, accented: bool = false) -> void:
	var panel := Panel.new()
	panel.position = center_position - Vector2(268.0, 104.0)
	panel.size = Vector2(536.0, 208.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 1.0, 1.0, 0.92)
	style.corner_radius_top_left = 26
	style.corner_radius_top_right = 26
	style.corner_radius_bottom_right = 26
	style.corner_radius_bottom_left = 26
	style.shadow_size = 18
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.12)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.90, 0.70, 0.46, 0.9) if accented else Color(0.62, 0.72, 0.86, 0.55)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)

	var label := Label.new()
	label.text = caption
	label.position = Vector2(center_position.x - 110.0, center_position.y + 92.0)
	label.size = Vector2(220.0, 24.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color(0.25, 0.30, 0.42))
	if _display_font:
		label.add_theme_font_override("font", _display_font)
	parent.add_child(label)


func _add_fullscreen_sprite(parent: Control, texture: Texture2D, sprite_name: String, z_index_value: int) -> Sprite2D:
	var sprite: Sprite2D = _add_sprite(parent, texture, VIEW_SIZE * 0.5, Vector2.ONE, z_index_value)
	sprite.name = sprite_name
	var texture_size: Vector2 = texture.get_size()
	var scale_factor: float = maxf(VIEW_SIZE.x / texture_size.x, VIEW_SIZE.y / texture_size.y)
	sprite.scale = Vector2.ONE * scale_factor
	return sprite


func _add_sprite(parent: Node, texture: Texture2D, center_position: Vector2, scale_value: Vector2, z_index_value: int) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = true
	sprite.position = center_position
	sprite.scale = scale_value
	sprite.z_index = z_index_value
	parent.add_child(sprite)
	return sprite


func _atlas_texture(atlas: Texture2D, region: Rect2) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = atlas
	texture.region = region
	texture.filter_clip = true
	return texture


func _add_centered_label(parent: Node, text: String, center_position: Vector2, size_value: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.position = center_position - size_value * 0.5
	label.size = size_value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if _display_font:
		label.add_theme_font_override("font", _display_font)
	parent.add_child(label)
	return label


func _cocos_to_canvas(cocos_position: Vector2) -> Vector2:
	# IDA-recovered sprite and MoveTo coordinates are from a cocos2d bottom-left origin.
	return Vector2(cocos_position.x, VIEW_SIZE.y - cocos_position.y)


func _anchor_center(offset: Vector2 = Vector2.ZERO) -> Vector2:
	return _cocos_to_canvas(Vector2(VIEW_SIZE.x * 0.5, VIEW_SIZE.y * 0.5) + offset)


func _anchor_top(offset: Vector2 = Vector2.ZERO) -> Vector2:
	return _cocos_to_canvas(Vector2(VIEW_SIZE.x * 0.5, VIEW_SIZE.y) + offset)


func _anchor_bottom(offset: Vector2 = Vector2.ZERO) -> Vector2:
	return _cocos_to_canvas(Vector2(VIEW_SIZE.x * 0.5, 0.0) + offset)
