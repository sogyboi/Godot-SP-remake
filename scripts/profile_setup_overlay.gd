class_name ProfileSetupOverlay
extends Control

signal profile_confirmed(player_name: String, owned_id: int, catalog_id: int)

const CardFacePortraitScript := preload("res://scripts/card_face_portrait.gd")

const VIEW_SIZE := Vector2(640.0, 1136.0)
const MAX_NAME_LENGTH := 24
const DEFAULT_PROFILE_PICTURE_PATH := "res://ref/sprites/qb_t_288.png"
const DISPLAY_FONT: FontFile = preload("res://ref/assets/russia.ttf")
const AVATAR_SELECT_SOUND: AudioStream = preload("res://ref/sfx/unit_tap.mp3")
const BEGIN_CONFIRM_SOUND: AudioStream = preload("res://ref/sfx/go_btn.mp3")
const BEGIN_FAIL_SOUND: AudioStream = preload("res://ref/sfx/back_btn.mp3")
const TOUCH_SCROLL_DEADZONE := 14

const ATLAS_TEXTURES := {
	"common": preload("res://ref/assets/medium/common.png"),
	"myinfo": preload("res://ref/assets/medium/myinfo.png"),
	"card": preload("res://ref/assets/medium/card.png"),
	"unit": preload("res://ref/assets/medium/unit.png"),
	"particle": preload("res://ref/assets/medium/particle.png"),
	"effect": preload("res://ref/assets/medium/effect.png"),
}

const FRAME_JSON_PATHS := {
	"common": "res://ref/assets/medium/common_parsed.json",
	"myinfo": "res://ref/assets/medium/myinfo_parsed.json",
	"card": "res://ref/assets/medium/card_parsed.json",
	"unit": "res://ref/assets/medium/unit_parsed.json",
	"particle": "res://ref/assets/medium/particle_parsed.json",
	"effect": "res://ref/assets/medium/effect_parsed.json",
}

const HERO_FRAME_BY_ROLE := {
	"archer": "card_frame_hero_archer_face.png",
	"bishop": "card_frame_hero_bishop_face.png",
	"chaser": "card_frame_hero_chaser_face.png",
	"fighter": "card_frame_hero_fighter_face.png",
	"guardian": "card_frame_hero_guardian_face.png",
	"hermit": "card_frame_hero_hermit_face.png",
	"knight": "card_frame_hero_knight_face.png",
	"magic": "card_frame_hero_magic_face.png",
	"mage": "card_frame_hero_magic_face.png",
	"sword": "card_frame_hero_sword_face.png",
	"swordsman": "card_frame_hero_sword_face.png",
	"thief": "card_frame_hero_thief_face.png",
}

static var _shared_frame_sets: Dictionary = {}
static var _shared_atlas_images: Dictionary = {}
static var _shared_texture_cache: Dictionary = {}
static var _shared_blank_texture: Texture2D = null

var _game_state: Node = null
var _avatar_options: Array = []
var _profile_snapshot: Dictionary = {}
var _selected_owned_id := -1
var _selected_catalog_id := 0
var _is_confirming := false
var _option_buttons: Dictionary = {}
var _sfx_player: AudioStreamPlayer = null


func _ready() -> void:
	_ensure_frame_assets()
	_build_ui()
	_ensure_sfx_player()
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP


func configure(game_state: Node, avatar_options: Array, profile_snapshot: Dictionary) -> void:
	_game_state = game_state
	_avatar_options = avatar_options.duplicate(true)
	_profile_snapshot = profile_snapshot.duplicate(true)
	_selected_owned_id = _selected_owned_id_from_profile(_profile_snapshot, _avatar_options)
	_selected_catalog_id = _selected_catalog_id_from_profile(_profile_snapshot, _avatar_options)
	_refresh_all()


func show_setup(profile_snapshot: Dictionary) -> void:
	_profile_snapshot = profile_snapshot.duplicate(true)
	_is_confirming = false
	_set_input_locked(false)
	var input := _name_input()
	if input != null:
		var profile_name := str(_profile_snapshot.get("username", "Player")).strip_edges()
		input.text = profile_name.substr(0, MAX_NAME_LENGTH)
		input.call_deferred("grab_focus")
	_refresh_all()
	visible = true
	modulate.a = 0.0
	var panel := _panel()
	if panel != null:
		panel.position = Vector2(38.0, 130.0)
		panel.scale = Vector2(0.96, 0.96)
	move_to_front()
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(self, "modulate:a", 1.0, 0.16)
	if panel != null:
		tween.parallel().tween_property(panel, "position", Vector2(38.0, 102.0), 0.24)
		tween.parallel().tween_property(panel, "scale", Vector2.ONE, 0.24)


func hide_setup(animated: bool = true) -> void:
	var panel := _panel()
	if not animated:
		visible = false
		modulate.a = 1.0
		if panel != null:
			panel.position = Vector2(38.0, 102.0)
			panel.scale = Vector2.ONE
		return
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.16)
	if panel != null:
		tween.parallel().tween_property(panel, "position", Vector2(38.0, 144.0), 0.18)
	tween.finished.connect(func() -> void:
		visible = false
		modulate.a = 1.0
		if panel != null:
			panel.position = Vector2(38.0, 102.0)
	)


func debug_avatar_count() -> int:
	return _avatar_options.size()


func debug_selected_owned_id() -> int:
	return _selected_owned_id


func debug_selected_catalog_id() -> int:
	return _selected_catalog_id


func debug_set_name(player_name: String) -> void:
	var input := _name_input()
	if input != null:
		input.text = player_name.substr(0, MAX_NAME_LENGTH)
	_refresh_all()


func debug_select_option_by_index(option_index: int) -> void:
	if option_index < 0 or option_index >= _avatar_options.size():
		return
	var option := _as_dictionary(_avatar_options[option_index])
	_select_avatar(_safe_int(option.get("profile_avatar_owned_id", -1), -1))


func debug_press_begin() -> void:
	_on_begin_pressed()


func debug_play_sfx_kind(kind: String) -> void:
	match kind:
		"avatar":
			_play_profiled_sfx(AVATAR_SELECT_SOUND)
		"begin":
			_play_profiled_sfx(BEGIN_CONFIRM_SOUND)
		"fail":
			_play_profiled_sfx(BEGIN_FAIL_SOUND)


func debug_sfx_stream_path() -> String:
	if _sfx_player == null or _sfx_player.stream == null:
		return ""
	return str(_sfx_player.stream.resource_path).replace("\\", "/")


func debug_sfx_volume_db() -> float:
	return _sfx_player.volume_db if _sfx_player != null else -80.0


func debug_scroll_picker_to_bottom() -> void:
	var scroll := _avatar_scroll()
	if scroll == null:
		return
	await get_tree().process_frame
	scroll.scroll_vertical = roundi(scroll.get_v_scroll_bar().max_value)


func _build_ui() -> void:
	for child in get_children():
		child.queue_free()
	name = "ProfileSetupOverlay"
	position = Vector2.ZERO
	size = VIEW_SIZE
	custom_minimum_size = VIEW_SIZE
	z_as_relative = false
	z_index = 760

	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.position = Vector2.ZERO
	dim.size = VIEW_SIZE
	dim.color = Color(0.014, 0.011, 0.017, 0.88)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var particle_names := ["block_particle_0.png", "block_particle_2.png", "block_particle_4.png"]
	var particle_positions := [Vector2(58.0, 126.0), Vector2(526.0, 314.0), Vector2(88.0, 910.0)]
	for index in range(particle_names.size()):
		var particle := _make_frame_rect("Particle%d" % index, particle_positions[index], Vector2(32.0, 32.0), "particle", particle_names[index])
		particle.modulate = Color(1.0, 0.76, 0.32, 0.24)
		add_child(particle)

	var panel := Control.new()
	panel.name = "Panel"
	panel.position = Vector2(38.0, 102.0)
	panel.size = Vector2(564.0, 928.0)
	panel.custom_minimum_size = panel.size
	panel.pivot_offset = panel.size * 0.5
	add_child(panel)

	var shadow := ColorRect.new()
	shadow.name = "PanelShadow"
	shadow.position = Vector2(10.0, 12.0)
	shadow.size = panel.size
	shadow.color = Color(0.0, 0.0, 0.0, 0.36)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(shadow)

	var tint := ColorRect.new()
	tint.name = "PanelTint"
	tint.position = Vector2(10.0, 8.0)
	tint.size = panel.size - Vector2(20.0, 16.0)
	tint.color = Color(0.042, 0.034, 0.034, 0.97)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(tint)
	panel.add_child(_make_frame_rect("PanelBg", Vector2.ZERO, panel.size, "common", "box_glass1.png"))

	var header := _make_frame_rect("Header", Vector2(20.0, 18.0), Vector2(524.0, 62.0), "common", "topic_sub.png")
	panel.add_child(header)
	var title := _make_label("Title", Vector2(28.0, 22.0), Vector2(508.0, 36.0), "CREATE PROFILE", 30, HORIZONTAL_ALIGNMENT_CENTER, Color(1.0, 0.92, 0.66, 1.0))
	panel.add_child(title)
	_build_preview(panel)
	_build_name_input(panel)
	_build_avatar_picker(panel)
	_build_begin_button(panel)
	_apply_fonts_recursive(self)


func _build_preview(panel: Control) -> void:
	var preview := Control.new()
	preview.name = "PreviewPanel"
	preview.position = Vector2(42.0, 112.0)
	preview.size = Vector2(480.0, 210.0)
	preview.custom_minimum_size = preview.size
	preview.pivot_offset = preview.size * 0.5
	panel.add_child(preview)

	var preview_tint := ColorRect.new()
	preview_tint.name = "Tint"
	preview_tint.position = Vector2(6.0, 8.0)
	preview_tint.size = preview.size - Vector2(12.0, 16.0)
	preview_tint.color = Color(0.08, 0.058, 0.048, 0.98)
	preview_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.add_child(preview_tint)
	var preview_bg := _make_frame_rect("Bg", Vector2.ZERO, preview.size, "myinfo", "myinfo_box.png")
	preview.add_child(preview_bg)

	var glow := _make_frame_rect("Glow", Vector2(14.0, 16.0), Vector2(176.0, 176.0), "unit", "skillon_glow.png", TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	glow.modulate = Color(0.95, 0.72, 0.25, 0.42)
	preview.add_child(glow)

	var avatar_wrap := Control.new()
	avatar_wrap.name = "AvatarWrap"
	avatar_wrap.position = Vector2(28.0, 32.0)
	avatar_wrap.size = Vector2(142.0, 142.0)
	avatar_wrap.custom_minimum_size = avatar_wrap.size
	avatar_wrap.pivot_offset = avatar_wrap.size * 0.5
	preview.add_child(avatar_wrap)

	var avatar_back := ColorRect.new()
	avatar_back.name = "Back"
	avatar_back.position = Vector2.ZERO
	avatar_back.size = avatar_wrap.size
	avatar_back.color = Color(0.86, 0.62, 0.22, 1.0)
	avatar_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	avatar_wrap.add_child(avatar_back)
	var avatar := _make_card_face_portrait("Avatar", Vector2(9.0, 9.0), Vector2(124.0, 124.0), 0)
	avatar_wrap.add_child(avatar)
	var frame := _make_frame_rect("Frame", Vector2(2.0, 2.0), Vector2(138.0, 138.0), "card", "card_frame_troop_face.png", TextureRect.STRETCH_SCALE)
	avatar_wrap.add_child(frame)

	var shine := _make_frame_rect("Shine", Vector2(108.0, -18.0), Vector2(112.0, 112.0), "effect", "shine_card.png", TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	shine.name = "Shine"
	shine.modulate = Color(1.0, 0.88, 0.46, 0.35)
	preview.add_child(shine)

	preview.add_child(_make_label("Name", Vector2(196.0, 30.0), Vector2(244.0, 38.0), "PLAYER", 27, HORIZONTAL_ALIGNMENT_LEFT, Color(1.0, 0.94, 0.78, 1.0)))
	preview.add_child(_make_label("Level", Vector2(198.0, 80.0), Vector2(120.0, 26.0), "LV 1", 18, HORIZONTAL_ALIGNMENT_LEFT, Color(0.96, 0.78, 0.42, 1.0)))
	preview.add_child(_make_label("FriendCode", Vector2(198.0, 114.0), Vector2(230.0, 26.0), "SP-100001", 17, HORIZONTAL_ALIGNMENT_LEFT, Color(0.82, 0.88, 0.92, 1.0)))
	var leader := _make_label("LeaderTag", Vector2(198.0, 152.0), Vector2(92.0, 30.0), "LEADER", 15, HORIZONTAL_ALIGNMENT_CENTER, Color(1.0, 0.94, 0.72, 1.0))
	leader.add_theme_color_override("font_outline_color", Color(0.22, 0.08, 0.01, 1.0))
	leader.add_theme_constant_override("outline_size", 3)
	preview.add_child(leader)


func _build_name_input(panel: Control) -> void:
	panel.add_child(_make_label("NameTitle", Vector2(52.0, 350.0), Vector2(220.0, 24.0), "NAME", 18, HORIZONTAL_ALIGNMENT_LEFT, Color(0.96, 0.83, 0.52, 1.0)))
	panel.add_child(_make_label("CountLabel", Vector2(350.0, 350.0), Vector2(166.0, 24.0), "0 / 24", 15, HORIZONTAL_ALIGNMENT_RIGHT, Color(0.76, 0.73, 0.66, 1.0)))

	var input := LineEdit.new()
	input.name = "NameInput"
	input.position = Vector2(48.0, 382.0)
	input.size = Vector2(468.0, 54.0)
	input.custom_minimum_size = input.size
	input.max_length = MAX_NAME_LENGTH
	input.placeholder_text = "Player"
	input.clear_button_enabled = true
	input.add_theme_font_override("font", DISPLAY_FONT)
	input.add_theme_font_size_override("font_size", 24)
	input.add_theme_color_override("font_color", Color(1.0, 0.95, 0.82, 1.0))
	input.add_theme_color_override("caret_color", Color(1.0, 0.76, 0.32, 1.0))
	input.add_theme_color_override("font_placeholder_color", Color(0.72, 0.66, 0.56, 0.7))
	input.add_theme_stylebox_override("normal", _input_style(Color(0.048, 0.043, 0.044, 1.0), Color(0.72, 0.52, 0.22, 1.0)))
	input.add_theme_stylebox_override("focus", _input_style(Color(0.07, 0.055, 0.046, 1.0), Color(1.0, 0.76, 0.3, 1.0)))
	input.text_changed.connect(_on_name_changed)
	input.text_submitted.connect(_on_name_submitted)
	panel.add_child(input)

	panel.add_child(_make_label("ValidationLabel", Vector2(48.0, 438.0), Vector2(468.0, 24.0), "", 15, HORIZONTAL_ALIGNMENT_CENTER, Color(0.98, 0.66, 0.52, 1.0)))


func _build_avatar_picker(panel: Control) -> void:
	panel.add_child(_make_label("AvatarTitle", Vector2(52.0, 482.0), Vector2(260.0, 24.0), "PORTRAIT", 18, HORIZONTAL_ALIGNMENT_LEFT, Color(0.96, 0.83, 0.52, 1.0)))
	panel.add_child(_make_label("AvatarHint", Vector2(286.0, 482.0), Vector2(230.0, 24.0), "Owned cards", 14, HORIZONTAL_ALIGNMENT_RIGHT, Color(0.76, 0.73, 0.66, 0.92)))

	var scroll := ScrollContainer.new()
	scroll.name = "AvatarOptions"
	scroll.position = Vector2(48.0, 516.0)
	scroll.size = Vector2(468.0, 252.0)
	scroll.custom_minimum_size = scroll.size
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	scroll.scroll_deadzone = max(scroll.scroll_deadzone, TOUCH_SCROLL_DEADZONE)
	panel.add_child(scroll)

	var grid := GridContainer.new()
	grid.name = "AvatarGrid"
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)
	_prepare_avatar_touch_scroll(scroll)
	_prepare_avatar_touch_scroll_forwarding(grid)


func _build_begin_button(panel: Control) -> void:
	var button := TextureButton.new()
	button.name = "BeginButton"
	button.position = Vector2(112.0, 808.0)
	button.size = Vector2(340.0, 64.0)
	button.custom_minimum_size = button.size
	button.texture_normal = _frame_texture("common", "button_red.png")
	button.texture_pressed = _frame_texture("common", "button_red_down.png")
	button.texture_disabled = _frame_texture("common", "button_red_down.png")
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.pressed.connect(_on_begin_pressed)
	panel.add_child(button)

	var label := _make_label("Text", Vector2.ZERO, button.size, "BEGIN", 24, HORIZONTAL_ALIGNMENT_CENTER, Color(1.0, 0.94, 0.78, 1.0))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(label)


func _refresh_all() -> void:
	if not is_inside_tree():
		return
	_refresh_preview()
	_refresh_picker()
	_refresh_confirm_state()


func _refresh_preview() -> void:
	var preview := get_node_or_null("Panel/PreviewPanel") as Control
	if preview == null:
		return
	var clean_name := _current_name()
	var display_name := clean_name if clean_name != "" else "Player"
	var selected_option := _selected_option()
	var catalog_id := _selected_catalog_id
	var fallback_path := _profile_avatar_fallback_path()

	var avatar := preview.get_node_or_null("AvatarWrap/Avatar") as TextureRect
	if avatar != null:
		_set_portrait_texture(avatar, catalog_id, fallback_path)
	var frame := preview.get_node_or_null("AvatarWrap/Frame") as TextureRect
	if frame != null:
		frame.texture = _frame_texture("card", _hero_frame_for_option(selected_option))
	var back := preview.get_node_or_null("AvatarWrap/Back") as ColorRect
	if back != null:
		back.color = _option_trim_color(selected_option)
	var name_label := preview.get_node_or_null("Name") as Label
	if name_label != null:
		name_label.text = display_name.to_upper()
	var level_label := preview.get_node_or_null("Level") as Label
	if level_label != null:
		level_label.text = "LV %d" % maxi(_safe_int(_profile_snapshot.get("level", 1), 1), 1)
	var friend_label := preview.get_node_or_null("FriendCode") as Label
	if friend_label != null:
		friend_label.text = str(_profile_snapshot.get("friend_code", "SP-100001"))
	var leader_tag := preview.get_node_or_null("LeaderTag") as Label
	if leader_tag != null:
		leader_tag.visible = _safe_int(selected_option.get("_profile_avatar_active_rank", 10000), 10000) == 0


func _refresh_picker() -> void:
	var grid := _avatar_grid()
	if grid == null:
		return
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	_option_buttons.clear()
	for index in range(_avatar_options.size()):
		var option := _as_dictionary(_avatar_options[index])
		var button := _make_avatar_option(option, index)
		grid.add_child(button)
		_prepare_avatar_touch_scroll_forwarding(button)
		_option_buttons[_safe_int(option.get("profile_avatar_owned_id", -1), -1)] = button
	_refresh_option_selection()


func _refresh_confirm_state() -> void:
	var clean_name := _current_name()
	var count_label := get_node_or_null("Panel/CountLabel") as Label
	if count_label != null:
		count_label.text = "%d / %d" % [clean_name.length(), MAX_NAME_LENGTH]
	var validation := get_node_or_null("Panel/ValidationLabel") as Label
	if validation != null:
		validation.text = "Enter at least 1 character." if clean_name == "" else ""
	var begin_button := get_node_or_null("Panel/BeginButton") as TextureButton
	if begin_button != null:
		begin_button.disabled = _is_confirming or clean_name == ""
		begin_button.modulate = Color(0.48, 0.48, 0.48, 0.9) if begin_button.disabled else Color.WHITE
		var label := begin_button.get_node_or_null("Text") as Label
		if label != null:
			label.modulate.a = 0.52 if begin_button.disabled else 1.0


func _make_avatar_option(option: Dictionary, option_index: int) -> TextureButton:
	var owned_id := _safe_int(option.get("profile_avatar_owned_id", option.get("id", -1)), -1)
	var catalog_id := _safe_int(option.get("profile_avatar_catalog_id", option.get("catalog_id", 0)), 0)
	var button := TextureButton.new()
	button.name = "Option%d" % option_index
	button.custom_minimum_size = Vector2(146.0, 156.0)
	button.size = button.custom_minimum_size
	button.texture_normal = _blank_texture()
	button.texture_pressed = _blank_texture()
	button.texture_hover = _blank_texture()
	button.set_meta("profile_avatar_owned_id", owned_id)
	button.set_meta("profile_avatar_catalog_id", catalog_id)
	button.set_meta("profile_avatar_active_rank", _safe_int(option.get("_profile_avatar_active_rank", 10000), 10000))
	button.pressed.connect(func() -> void:
		_select_avatar(owned_id)
	)

	var bg := ColorRect.new()
	bg.name = "Bg"
	bg.position = Vector2.ZERO
	bg.size = button.size
	bg.color = Color(0.08, 0.074, 0.066, 0.98)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(bg)

	var trim := ColorRect.new()
	trim.name = "Trim"
	trim.position = Vector2(5.0, 5.0)
	trim.size = Vector2(136.0, 118.0)
	trim.color = _option_trim_color(option)
	trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(trim)

	var portrait := _make_card_face_portrait("Portrait", Vector2(20.0, 14.0), Vector2(106.0, 106.0), catalog_id)
	button.add_child(portrait)
	var frame := _make_frame_rect("Frame", Vector2(14.0, 8.0), Vector2(118.0, 118.0), "card", _hero_frame_for_option(option), TextureRect.STRETCH_SCALE)
	button.add_child(frame)

	var leader := _make_label("LeaderTag", Vector2(20.0, 10.0), Vector2(106.0, 20.0), "LEADER", 11, HORIZONTAL_ALIGNMENT_CENTER, Color(1.0, 0.94, 0.7, 1.0))
	leader.visible = _safe_int(option.get("_profile_avatar_active_rank", 10000), 10000) == 0
	leader.add_theme_color_override("font_outline_color", Color(0.16, 0.05, 0.01, 1.0))
	leader.add_theme_constant_override("outline_size", 3)
	button.add_child(leader)

	var name_label := _make_label("Name", Vector2(8.0, 126.0), Vector2(130.0, 18.0), _option_short_name(option), 10, HORIZONTAL_ALIGNMENT_CENTER, Color(0.98, 0.94, 0.78, 1.0))
	name_label.clip_text = true
	button.add_child(name_label)
	var level_label := _make_label("Level", Vector2(8.0, 140.0), Vector2(130.0, 14.0), "LV %d" % maxi(_safe_int(option.get("level", 1), 1), 1), 9, HORIZONTAL_ALIGNMENT_CENTER, Color(0.82, 0.78, 0.66, 1.0))
	level_label.clip_text = true
	button.add_child(level_label)
	return button


func _select_avatar(owned_id: int) -> void:
	if _is_confirming:
		return
	for option_variant in _avatar_options:
		var option := _as_dictionary(option_variant)
		if _safe_int(option.get("profile_avatar_owned_id", -1), -1) == owned_id:
			_selected_owned_id = owned_id
			_selected_catalog_id = _safe_int(option.get("profile_avatar_catalog_id", 0), 0)
			_play_profiled_sfx(AVATAR_SELECT_SOUND)
			_refresh_preview()
			_refresh_option_selection()
			return


func _prepare_avatar_touch_scroll(scroll: ScrollContainer) -> void:
	if scroll == null:
		return
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_horizontal = 0
	scroll.scroll_deadzone = max(scroll.scroll_deadzone, TOUCH_SCROLL_DEADZONE)
	scroll.follow_focus = true
	var drag_callable := Callable(self, "_on_avatar_touch_scroll_gui_input").bind(scroll)
	if not scroll.gui_input.is_connected(drag_callable):
		scroll.gui_input.connect(drag_callable)


func _prepare_avatar_touch_scroll_forwarding(control: Control) -> void:
	if control == null:
		return
	var scroll := _touch_scroll_ancestor(control)
	if scroll == null:
		return
	_prepare_avatar_touch_scroll(scroll)
	var method_name := "_on_forwarded_touch_scroll_gui_input" if control is BaseButton else "_on_forwarded_content_scroll_gui_input"
	var drag_callable := Callable(self, method_name).bind(scroll)
	if not control.gui_input.is_connected(drag_callable):
		control.gui_input.connect(drag_callable)


func _touch_scroll_ancestor(control: Control) -> ScrollContainer:
	var parent := control.get_parent()
	while parent != null:
		if parent is ScrollContainer:
			return parent as ScrollContainer
		parent = parent.get_parent()
	return null


func _on_forwarded_touch_scroll_gui_input(event: InputEvent, scroll: ScrollContainer) -> void:
	_on_avatar_touch_scroll_gui_input(event, scroll)


func _on_forwarded_content_scroll_gui_input(event: InputEvent, scroll: ScrollContainer) -> void:
	_on_avatar_touch_scroll_gui_input(event, scroll)


func _on_avatar_touch_scroll_gui_input(event: InputEvent, scroll: ScrollContainer) -> void:
	if scroll == null or not is_instance_valid(scroll):
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		scroll.set_meta("touch_scroll_dragging", touch.pressed)
		scroll.set_meta("touch_scroll_last_position", touch.position)
		scroll.accept_event()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		_apply_avatar_touch_scroll_drag(scroll, drag.position, drag.relative)
		scroll.accept_event()
	elif event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_LEFT:
			scroll.set_meta("touch_scroll_dragging", mouse_button.pressed)
			scroll.set_meta("touch_scroll_last_position", mouse_button.position)
	elif event is InputEventMouseMotion and _safe_bool_static(scroll.get_meta("touch_scroll_dragging", false)):
		var mouse_motion := event as InputEventMouseMotion
		_apply_avatar_touch_scroll_drag(scroll, mouse_motion.position, mouse_motion.relative)
		scroll.accept_event()


func _apply_avatar_touch_scroll_drag(scroll: ScrollContainer, position: Vector2, relative: Vector2) -> void:
	var delta := relative
	if delta == Vector2.ZERO:
		var last_position_variant: Variant = scroll.get_meta("touch_scroll_last_position", position)
		if last_position_variant is Vector2:
			delta = position - (last_position_variant as Vector2)
	scroll.set_meta("touch_scroll_last_position", position)
	if scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
		scroll.scroll_vertical = maxi(0, scroll.scroll_vertical - roundi(delta.y))
	scroll.scroll_horizontal = 0


func _refresh_option_selection() -> void:
	for owned_id_variant in _option_buttons.keys():
		var button := _option_buttons[owned_id_variant] as TextureButton
		if button == null:
			continue
		var selected := _safe_int(button.get_meta("profile_avatar_owned_id", -1), -1) == _selected_owned_id
		var bg := button.get_node_or_null("Bg") as ColorRect
		if bg != null:
			bg.color = Color(0.23, 0.17, 0.07, 1.0) if selected else Color(0.08, 0.074, 0.066, 0.98)
		var trim := button.get_node_or_null("Trim") as ColorRect
		if trim != null:
			trim.modulate = Color(1.18, 1.18, 1.18, 1.0) if selected else Color.WHITE
		button.scale = Vector2(1.035, 1.035) if selected else Vector2.ONE


func _on_name_changed(_text: String) -> void:
	_refresh_preview()
	_refresh_confirm_state()


func _on_name_submitted(_text: String) -> void:
	_on_begin_pressed()


func _on_begin_pressed() -> void:
	if _is_confirming:
		_play_profiled_sfx(BEGIN_FAIL_SOUND)
		return
	var clean_name := _current_name()
	if clean_name == "":
		_play_profiled_sfx(BEGIN_FAIL_SOUND)
		_refresh_confirm_state()
		return
	_play_profiled_sfx(BEGIN_CONFIRM_SOUND)
	_is_confirming = true
	_set_input_locked(true)
	_refresh_confirm_state()

	var selected_button := _option_buttons.get(_selected_owned_id, null) as TextureButton
	var preview := get_node_or_null("Panel/PreviewPanel") as Control
	var panel := _panel()
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if selected_button != null:
		tween.parallel().tween_property(selected_button, "scale", Vector2(1.12, 1.12), 0.1)
	if preview != null:
		tween.parallel().tween_property(preview, "scale", Vector2(1.035, 1.035), 0.1)
	tween.tween_interval(0.05)
	if selected_button != null:
		tween.parallel().tween_property(selected_button, "scale", Vector2(1.035, 1.035), 0.12)
	if preview != null:
		tween.parallel().tween_property(preview, "scale", Vector2.ONE, 0.12)
	if panel != null:
		tween.parallel().tween_property(panel, "position", Vector2(38.0, 82.0), 0.18)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.18)
	await tween.finished
	visible = false
	modulate.a = 1.0
	if panel != null:
		panel.position = Vector2(38.0, 102.0)
	emit_signal("profile_confirmed", clean_name, _selected_owned_id, _selected_catalog_id)


func _ensure_sfx_player() -> void:
	if _sfx_player != null and is_instance_valid(_sfx_player):
		return
	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.name = "ProfileSetupSfx"
	_sfx_player.bus = "Master"
	add_child(_sfx_player)


func _play_profiled_sfx(stream: AudioStream, max_db: float = 0.0) -> void:
	_ensure_sfx_player()
	if _sfx_player == null:
		return
	_sfx_player.stop()
	if not _sound_enabled():
		return
	_sfx_player.stream = stream
	_sfx_player.volume_db = _sound_volume_db(max_db)
	_sfx_player.pitch_scale = 1.0
	_sfx_player.bus = "Master"
	_sfx_player.play()


func _sound_enabled() -> bool:
	if _game_state != null and is_instance_valid(_game_state) and _game_state.has_method("is_sound_enabled"):
		return bool(_game_state.call("is_sound_enabled"))
	return _safe_bool_static(_profile_snapshot.get("sound_enabled", true))


func _sound_volume_db(max_db: float = 0.0) -> float:
	if not _sound_enabled():
		return -80.0
	if _game_state != null and is_instance_valid(_game_state) and _game_state.has_method("get_sound_volume_db"):
		return float(_game_state.call("get_sound_volume_db", max_db))
	return _profile_volume_to_db(float(_profile_snapshot.get("sound_volume", 1.0)), max_db)


func _profile_volume_to_db(linear_volume: float, max_db: float = 0.0) -> float:
	var volume := clampf(linear_volume, 0.0, 1.0)
	if volume <= 0.001:
		return -80.0
	return max_db + linear_to_db(volume)


func _set_input_locked(locked: bool) -> void:
	var input := _name_input()
	if input != null:
		input.editable = not locked
	var scroll := _avatar_scroll()
	if scroll != null:
		scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE if locked else Control.MOUSE_FILTER_STOP
	for button_variant in _option_buttons.values():
		var button := button_variant as BaseButton
		if button != null:
			button.disabled = locked


func _current_name() -> String:
	var input := _name_input()
	if input == null:
		return ""
	return input.text.strip_edges().substr(0, MAX_NAME_LENGTH)


func _selected_option() -> Dictionary:
	for option_variant in _avatar_options:
		var option := _as_dictionary(option_variant)
		if _safe_int(option.get("profile_avatar_owned_id", -1), -1) == _selected_owned_id:
			return option
	if not _avatar_options.is_empty():
		return _as_dictionary(_avatar_options[0])
	return {}


func _selected_owned_id_from_profile(profile: Dictionary, options: Array) -> int:
	var profile_owned_id := _safe_int(profile.get("profile_avatar_owned_id", -1), -1)
	for option_variant in options:
		var option := _as_dictionary(option_variant)
		var owned_id := _safe_int(option.get("profile_avatar_owned_id", -1), -1)
		if profile_owned_id > 0 and owned_id == profile_owned_id:
			return owned_id
	var profile_catalog_id := _safe_int(profile.get("profile_avatar_catalog_id", 0), 0)
	for option_variant in options:
		var option := _as_dictionary(option_variant)
		var owned_id := _safe_int(option.get("profile_avatar_owned_id", -1), -1)
		if profile_catalog_id > 0 and _safe_int(option.get("profile_avatar_catalog_id", 0), 0) == profile_catalog_id:
			return owned_id
	if not options.is_empty():
		return _safe_int(_as_dictionary(options[0]).get("profile_avatar_owned_id", -1), -1)
	return -1


func _selected_catalog_id_from_profile(profile: Dictionary, options: Array) -> int:
	var owned_id := _selected_owned_id_from_profile(profile, options)
	for option_variant in options:
		var option := _as_dictionary(option_variant)
		if _safe_int(option.get("profile_avatar_owned_id", -1), -1) == owned_id:
			return _safe_int(option.get("profile_avatar_catalog_id", 0), 0)
	var profile_catalog_id := _safe_int(profile.get("profile_avatar_catalog_id", 0), 0)
	if profile_catalog_id > 0:
		return profile_catalog_id
	if not options.is_empty():
		return _safe_int(_as_dictionary(options[0]).get("profile_avatar_catalog_id", 0), 0)
	return 0


func _profile_avatar_fallback_path() -> String:
	var path := str(_profile_snapshot.get("profile_picture_path", DEFAULT_PROFILE_PICTURE_PATH)).strip_edges().replace("\\", "/")
	if path == "" or not ResourceLoader.exists(path):
		return DEFAULT_PROFILE_PICTURE_PATH
	return path


func _make_card_face_portrait(rect_name: String, rect_position: Vector2, rect_size: Vector2, catalog_id: int) -> TextureRect:
	var portrait: TextureRect = CardFacePortraitScript.new()
	portrait.name = rect_name
	portrait.position = rect_position
	portrait.size = rect_size
	portrait.custom_minimum_size = rect_size
	portrait.clip_contents = true
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_portrait_texture(portrait, catalog_id, _profile_avatar_fallback_path())
	return portrait


func _set_portrait_texture(rect: TextureRect, catalog_id: int, fallback_path: String) -> void:
	if rect == null:
		return
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	rect.clip_contents = true
	rect.set("fallback_texture_path", fallback_path)
	if rect.has_method("set_card_id") and catalog_id > 0:
		rect.call("set_card_id", catalog_id, "face")
	elif fallback_path != "":
		rect.texture = load(fallback_path) as Texture2D


func _hero_frame_for_option(option: Dictionary) -> String:
	var source_words: Array[String] = []
	for key in ["class", "job", "role", "type", "element", "name"]:
		var value := str(option.get(key, "")).strip_edges().to_lower()
		if value != "":
			source_words.append(value)
	for word in source_words:
		for key in HERO_FRAME_BY_ROLE.keys():
			if word.find(str(key)) >= 0:
				return str(HERO_FRAME_BY_ROLE[key])
	return "card_frame_troop_face.png"


func _option_trim_color(option: Dictionary) -> Color:
	var text := ""
	for key in ["element", "attribute", "color", "type", "rarity", "grade"]:
		text += " " + str(option.get(key, "")).to_lower()
	if text.find("fire") >= 0 or text.find("red") >= 0:
		return Color(0.86, 0.24, 0.14, 1.0)
	if text.find("water") >= 0 or text.find("blue") >= 0:
		return Color(0.18, 0.42, 0.86, 1.0)
	if text.find("earth") >= 0 or text.find("green") >= 0 or text.find("wood") >= 0:
		return Color(0.28, 0.66, 0.25, 1.0)
	if text.find("light") >= 0 or text.find("yellow") >= 0:
		return Color(0.92, 0.68, 0.18, 1.0)
	if text.find("dark") >= 0 or text.find("purple") >= 0:
		return Color(0.48, 0.28, 0.72, 1.0)
	if text.find("ur") >= 0:
		return Color(0.9, 0.42, 0.92, 1.0)
	if text.find("sr") >= 0:
		return Color(0.56, 0.78, 1.0, 1.0)
	return Color(0.78, 0.58, 0.24, 1.0)


func _option_short_name(option: Dictionary) -> String:
	var raw_name := str(option.get("name", "CARD")).strip_edges()
	if raw_name == "":
		raw_name = "CARD"
	return raw_name.to_upper()


func _make_frame_rect(rect_name: String, rect_position: Vector2, rect_size: Vector2, frame_set: String, frame_name: String, stretch: TextureRect.StretchMode = TextureRect.STRETCH_SCALE) -> TextureRect:
	var rect := TextureRect.new()
	rect.name = rect_name
	rect.position = rect_position
	rect.size = rect_size
	rect.custom_minimum_size = rect_size
	rect.texture = _frame_texture(frame_set, frame_name)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = stretch
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


func _make_label(label_name: String, label_position: Vector2, label_size: Vector2, text: String, font_size: int, align: HorizontalAlignment, color: Color) -> Label:
	var label := Label.new()
	label.name = label_name
	label.position = label_position
	label.size = label_size
	label.custom_minimum_size = label_size
	label.text = text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.horizontal_alignment = align
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font", DISPLAY_FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _input_style(bg_color: Color, border_color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style


func _panel() -> Control:
	return get_node_or_null("Panel") as Control


func _name_input() -> LineEdit:
	return get_node_or_null("Panel/NameInput") as LineEdit


func _avatar_scroll() -> ScrollContainer:
	return get_node_or_null("Panel/AvatarOptions") as ScrollContainer


func _avatar_grid() -> GridContainer:
	return get_node_or_null("Panel/AvatarOptions/AvatarGrid") as GridContainer


static func _ensure_frame_assets() -> void:
	if _shared_blank_texture == null:
		_shared_blank_texture = _blank_texture()
	if not _shared_frame_sets.is_empty():
		return
	for key in FRAME_JSON_PATHS.keys():
		var atlas: Texture2D = ATLAS_TEXTURES.get(key)
		if atlas != null:
			_shared_atlas_images[key] = atlas.get_image()
		_shared_frame_sets[key] = _read_frame_set(str(FRAME_JSON_PATHS[key]))


static func _read_frame_set(path: String) -> Dictionary:
	var raw_text := FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(raw_text)
	var result := {}
	if typeof(data) != TYPE_DICTIONARY:
		return result
	for entry in data.get("sprites", []):
		if typeof(entry) == TYPE_DICTIONARY:
			result[str(entry.get("sprite_name", ""))] = entry
	return result


static func _frame_texture(frame_set: String, sprite_name: String) -> Texture2D:
	_ensure_frame_assets()
	var cache_key := "%s:%s" % [frame_set, sprite_name]
	if _shared_texture_cache.has(cache_key):
		return _shared_texture_cache[cache_key]
	var frame_data: Dictionary = _as_dictionary_static(_shared_frame_sets.get(frame_set, {}).get(sprite_name, {}))
	if frame_data.is_empty():
		return _blank_texture()
	var rect: Dictionary = _as_dictionary_static(frame_data.get("rect", {}))
	var source_color_rect: Dictionary = _as_dictionary_static(frame_data.get("source_color_rect", {}))
	var crop_width := int(rect.get("w", 0))
	var crop_height := int(rect.get("h", 0))
	if _safe_bool_static(frame_data.get("rotated", false)):
		if source_color_rect.is_empty():
			crop_width = int(rect.get("h", 0))
			crop_height = int(rect.get("w", 0))
		else:
			crop_width = int(source_color_rect.get("h", 0))
			crop_height = int(source_color_rect.get("w", 0))
	var atlas_image: Image = _shared_atlas_images.get(frame_set)
	if atlas_image == null:
		return _blank_texture()
	var cropped := atlas_image.get_region(Rect2i(int(rect.get("x", 0)), int(rect.get("y", 0)), crop_width, crop_height))
	var final_image: Image = cropped
	if _safe_bool_static(frame_data.get("rotated", false)):
		final_image = _rotate_image_ccw(cropped)
	var original_size: Dictionary = _as_dictionary_static(frame_data.get("original_size", {}))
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
	var texture := ImageTexture.create_from_image(final_image)
	_shared_texture_cache[cache_key] = texture
	return texture


static func _rotate_image_ccw(image: Image) -> Image:
	var rotated := Image.create(image.get_height(), image.get_width(), false, Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			rotated.set_pixel(y, image.get_width() - 1 - x, image.get_pixel(x, y))
	return rotated


static func _blank_texture() -> Texture2D:
	if _shared_blank_texture != null:
		return _shared_blank_texture
	var image := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	_shared_blank_texture = ImageTexture.create_from_image(image)
	return _shared_blank_texture


func _apply_fonts_recursive(node: Node) -> void:
	if node is Control and DISPLAY_FONT != null:
		(node as Control).add_theme_font_override("font", DISPLAY_FONT)
	for child in node.get_children():
		_apply_fonts_recursive(child)


func _as_dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


static func _as_dictionary_static(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


func _safe_int(value: Variant, fallback: int = 0) -> int:
	if value is int:
		return value
	if value is float:
		return int(value)
	if value is bool:
		return 1 if value else 0
	var text := str(value).strip_edges()
	return text.to_int() if text.is_valid_int() else fallback


static func _safe_bool_static(value: Variant) -> bool:
	match typeof(value):
		TYPE_BOOL:
			return value
		TYPE_NIL:
			return false
		TYPE_INT, TYPE_FLOAT:
			return value != 0
		TYPE_STRING, TYPE_STRING_NAME:
			var lowered := str(value).strip_edges().to_lower()
			return not (lowered == "" or lowered == "0" or lowered == "false" or lowered == "no" or lowered == "off" or lowered == "null")
		_:
			return value != null
