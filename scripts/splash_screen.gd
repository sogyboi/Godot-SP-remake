extends Node2D

signal enter_requested

const DISPLAY_FONT_PATH := "res://ref/assets/russia.ttf"
const MAIN_MENU_PETALS_SCRIPT := preload("res://scripts/main_menu_petals.gd")
const MAIN_MENU_WEATHER_PARTICLES_SCRIPT := preload("res://scripts/main_menu_weather_particles.gd")
const MAIN_MENU_AMBIENT_EFFECTS_SCRIPT := preload("res://scripts/main_menu_ambient_effects.gd")
const MAIN_MENU_BACKDROP_DIRECTOR := preload("res://scripts/main_menu_backdrop_director.gd")
const OFFLINE_WEATHER_SERVICE := preload("res://scripts/offline_weather_service.gd")
const SPLASH_PIANO_MUSIC_ID := "splash_piano"
const MAIN_MENU_WEATHER_SEED_SALT := "main-menu-backdrop"
const LOGO_PART_NAMES := ["Craiyon010706Image", "Craiyon010706Image2"]
const MAIN_MENU_BACKDROP_PATHS := {
	"morning": "res://Spritebrokenup/mainBGmorning.png",
	"day": "res://ref/assets/main_bg.jpg",
	"evening": "res://Spritebrokenup/mainBGevening.png",
	"night": "res://Spritebrokenup/Mainbgnight.png",
	"night_clear": "res://Spritebrokenup/mainBGnight_clear.png",
	"night_festival": "res://Spritebrokenup/mainBGnight_festival.png",
	"rain": "res://Spritebrokenup/mainBGrainy.png",
	"snow": "res://Spritebrokenup/mainBGsnowy.png",
	"stormglass": "res://Spritebrokenup/mainBGstormglass.png",
	"heavenbreak": "res://Spritebrokenup/mainBGheavenbreak.png",
	"eclipse": "res://Spritebrokenup/mainBGeclipse.png",
	"lovers_date": "res://Spritebrokenup/mainBGlovers_date.png",
	"hellfire": "res://Spritebrokenup/mainBGhellfire.png",
}
const OFFLINE_WEATHER_ENABLED := true
const OFFLINE_WEATHER_CADENCE_HOURS := 6
const LOCAL_TIME_BUCKET_MORNING_START_HOUR := 5
const LOCAL_TIME_BUCKET_DAY_START_HOUR := 11
const LOCAL_TIME_BUCKET_EVENING_START_HOUR := 17
const LOCAL_TIME_BUCKET_NIGHT_START_HOUR := 21
const ENTER_BAR_HEIGHT := 74.0
const ENTER_BAR_BOTTOM_MARGIN := 100.0
const ENTER_BAR_ALPHA := 0.34
const ENTER_BUTTON_SIZE := Vector2(180.0, 58.0)
const ENTER_HOVER_SCALE := Vector2(1.08, 1.08)
const ENTER_IDLE_COLOR := Color(1.0, 0.96, 0.78, 0.95)
const ENTER_HOVER_COLOR := Color(0.62, 0.95, 1.0, 1.0)
const GLOW_PULSE_SECONDS := 3.2
const LOGO_FLOAT_SECONDS := 4.8
const LOGO_FLOAT_PIXELS := 8.0
const VIEW_SIZE := Vector2(640.0, 1136.0)
const VIEW_CENTER := Vector2(320.0, 568.0)
const GLOW_COLOR := Color(0.55, 0.95, 1.0, 1.0)
const GLOW_LAYER_SCALES := [1.06, 1.12, 1.2]
const GLOW_LAYER_ALPHA_LOW := [0.28, 0.16, 0.08]
const GLOW_LAYER_ALPHA_HIGH := [0.78, 0.42, 0.22]
const GLOW_LAYER_PULSE_SCALE := [0.025, 0.04, 0.055]

var _display_font: Font
var _elapsed_seconds := 0.0
var _logo_parts: Array[Sprite2D] = []
var _logo_base_positions: Array[Vector2] = []
var _logo_glow_sprites: Array[Sprite2D] = []
var _logo_glow_sources: Array[int] = []
var _logo_glow_layers: Array[int] = []
var _enter_button: Button
var _enter_hover_tween: Tween
var _enter_requested_sent := false
var _background_sprite: Sprite2D
var _active_backdrop_bucket := ""
var _backdrop_texture_cache: Dictionary = {}
var _backdrop_refresh_timer: Timer
var _petals: Node2D
var _weather_particles: Node2D
var _ambient_effects: Node2D
var _active_weather_kind := ""
var _active_weather_intensity := -1.0
var _active_ambient_effect_key := ""
var _active_ambient_intensity := -1.0
var _active_show_petals := true


func _ready() -> void:
	_display_font = load(DISPLAY_FONT_PATH) as Font
	_setup_scene_layers()
	_setup_petals()
	_apply_time_based_backdrop()
	_ensure_backdrop_refresh_timer()
	_setup_logo_glow()
	_setup_enter_bar()
	_start_profiled_splash_music()
	set_process(true)


func _setup_scene_layers() -> void:
	_background_sprite = get_node_or_null("MainBGevening") as Sprite2D
	if _background_sprite != null:
		_background_sprite.centered = true
		_background_sprite.position = VIEW_CENTER
		_background_sprite.z_index = -30

	for logo_name in LOGO_PART_NAMES:
		var logo_part := get_node_or_null(logo_name) as Sprite2D
		if logo_part != null:
			logo_part.z_index = 10


func _ensure_backdrop_refresh_timer() -> void:
	if _backdrop_refresh_timer != null and is_instance_valid(_backdrop_refresh_timer):
		_schedule_backdrop_refresh()
		return

	_backdrop_refresh_timer = Timer.new()
	_backdrop_refresh_timer.name = "BackdropRefreshTimer"
	_backdrop_refresh_timer.one_shot = true
	_backdrop_refresh_timer.autostart = false
	add_child(_backdrop_refresh_timer)
	_backdrop_refresh_timer.timeout.connect(_on_backdrop_refresh_timer_timeout)
	_schedule_backdrop_refresh()


func _on_backdrop_refresh_timer_timeout() -> void:
	_apply_time_based_backdrop()
	_schedule_backdrop_refresh()


func _schedule_backdrop_refresh() -> void:
	if _backdrop_refresh_timer == null or not is_instance_valid(_backdrop_refresh_timer):
		return

	var wait_seconds := 300.0
	var state := _game_state()
	if state != null and state.has_method("get_seconds_until_next_local_time_bucket"):
		wait_seconds = maxf(float(state.call("get_seconds_until_next_local_time_bucket")), 1.0)
	else:
		wait_seconds = maxf(float(MAIN_MENU_BACKDROP_DIRECTOR.seconds_until_next_local_time_bucket()), 1.0)
	if OFFLINE_WEATHER_ENABLED:
		wait_seconds = minf(wait_seconds, float(OFFLINE_WEATHER_SERVICE.seconds_until_next_slot(OFFLINE_WEATHER_CADENCE_HOURS)))
	_backdrop_refresh_timer.start(wait_seconds + 0.1)


func _apply_time_based_backdrop() -> void:
	if _background_sprite == null:
		return

	var bucket := _local_time_bucket()
	var decision := MAIN_MENU_BACKDROP_DIRECTOR.current_decision(
		OFFLINE_WEATHER_CADENCE_HOURS,
		0,
		OFFLINE_WEATHER_ENABLED,
		MAIN_MENU_WEATHER_SEED_SALT,
		bucket
	)
	var backdrop_bucket := str(decision.get("background_key", "day"))
	var texture_path := str(decision.get("background_path", MAIN_MENU_BACKDROP_PATHS["day"]))
	var weather_kind := str(decision.get("weather_kind", "clear"))
	var weather_intensity := float(decision.get("weather_intensity", 0.0))
	var ambient_effects: Array = decision.get("ambient_effects", [])
	var ambient_intensity := float(decision.get("ambient_intensity", 0.0))
	var show_petals := bool(decision.get("show_petals", true))
	var ambient_effect_key := _effect_key(ambient_effects)

	var same_backdrop := backdrop_bucket == _active_backdrop_bucket and str(_background_sprite.get_meta("raw_path", "")) == texture_path
	if (
			same_backdrop
			and weather_kind == _active_weather_kind
			and is_equal_approx(weather_intensity, _active_weather_intensity)
			and ambient_effect_key == _active_ambient_effect_key
			and is_equal_approx(ambient_intensity, _active_ambient_intensity)
			and show_petals == _active_show_petals):
		return

	if not same_backdrop:
		var texture := _backdrop_texture(texture_path)
		if texture == null:
			return

		_background_sprite.texture = texture
		_background_sprite.centered = true
		_background_sprite.position = VIEW_CENTER
		_background_sprite.scale = _cover_scale_for_texture(texture)
		_background_sprite.set_meta("raw_path", texture_path)
		_active_backdrop_bucket = backdrop_bucket

	_sync_backdrop_effects(weather_kind, weather_intensity, ambient_effects, ambient_intensity, show_petals)


func _backdrop_texture(path: String) -> Texture2D:
	var normalized_path := path.strip_edges()
	if normalized_path == "":
		normalized_path = str(MAIN_MENU_BACKDROP_PATHS["day"])
	if _backdrop_texture_cache.has(normalized_path):
		return _backdrop_texture_cache[normalized_path]

	var texture := load(normalized_path) as Texture2D
	if texture != null:
		_backdrop_texture_cache[normalized_path] = texture
	return texture


func _cover_scale_for_texture(texture: Texture2D) -> Vector2:
	var size := texture.get_size()
	if size.x <= 0.0 or size.y <= 0.0:
		return Vector2.ONE

	var cover_scale := maxf(VIEW_SIZE.x / size.x, VIEW_SIZE.y / size.y)
	return Vector2(cover_scale, cover_scale)


func _local_time_bucket() -> String:
	var state := _game_state()
	if state != null and state.has_method("get_local_time_bucket"):
		return str(state.call("get_local_time_bucket"))

	var datetime := Time.get_datetime_dict_from_system()
	var hour := int(datetime.get("hour", 12))
	return _bucket_for_hour(hour)


func _bucket_for_hour(hour: int) -> String:
	if hour < LOCAL_TIME_BUCKET_MORNING_START_HOUR:
		return "night"
	if hour < LOCAL_TIME_BUCKET_DAY_START_HOUR:
		return "morning"
	if hour < LOCAL_TIME_BUCKET_EVENING_START_HOUR:
		return "day"
	if hour < LOCAL_TIME_BUCKET_NIGHT_START_HOUR:
		return "evening"
	return "night"


func _fallback_seconds_until_next_local_time_bucket() -> int:
	var datetime := Time.get_datetime_dict_from_system()
	var hour := clampi(int(datetime.get("hour", 0)), 0, 23)
	var minute := clampi(int(datetime.get("minute", 0)), 0, 59)
	var second := clampi(int(datetime.get("second", 0)), 0, 59)
	var current_seconds := hour * 3600 + minute * 60 + second
	var boundaries := [
		LOCAL_TIME_BUCKET_MORNING_START_HOUR * 3600,
		LOCAL_TIME_BUCKET_DAY_START_HOUR * 3600,
		LOCAL_TIME_BUCKET_EVENING_START_HOUR * 3600,
		LOCAL_TIME_BUCKET_NIGHT_START_HOUR * 3600,
		24 * 3600 + LOCAL_TIME_BUCKET_MORNING_START_HOUR * 3600,
	]

	for boundary in boundaries:
		var boundary_seconds := int(boundary)
		if boundary_seconds > current_seconds:
			return maxi(boundary_seconds - current_seconds, 1)
	return 1


func _game_state() -> Node:
	return get_node_or_null("/root/GameState")


func _start_profiled_splash_music() -> void:
	var player := get_node_or_null("SpiritStonesMenuRevival") as AudioStreamPlayer
	if player == null:
		return
	var state := _game_state()
	if state != null:
		if state.has_method("is_music_enabled") and not bool(state.call("is_music_enabled")):
			player.stop()
			return
		if state.has_method("get_main_menu_music_id") and str(state.call("get_main_menu_music_id")) != SPLASH_PIANO_MUSIC_ID:
			player.stop()
			return
		if state.has_method("get_music_volume_db"):
			player.volume_db = float(state.call("get_music_volume_db", -6.0))
		else:
			player.volume_db = -6.0
	else:
		player.volume_db = -6.0
	player.bus = "Master"
	if not player.playing:
		player.play()


func _offline_weather_state() -> Dictionary:
	if not OFFLINE_WEATHER_ENABLED:
		return {"weather": "clear", "intensity": 0.0}
	return OFFLINE_WEATHER_SERVICE.current_weather(OFFLINE_WEATHER_CADENCE_HOURS, 0, true, MAIN_MENU_WEATHER_SEED_SALT)


func _setup_petals() -> void:
	if _petals != null and is_instance_valid(_petals):
		return
	_petals = Node2D.new()
	_petals.name = "SplashBgPetals"
	_petals.position = VIEW_CENTER
	_petals.z_index = -10
	_petals.set_script(MAIN_MENU_PETALS_SCRIPT)
	add_child(_petals)


func _ensure_weather_particles() -> void:
	if _weather_particles != null and is_instance_valid(_weather_particles):
		return
	_weather_particles = Node2D.new()
	_weather_particles.name = "SplashBgWeatherParticles"
	_weather_particles.position = VIEW_CENTER
	_weather_particles.z_index = -9
	_weather_particles.visible = false
	_weather_particles.set_script(MAIN_MENU_WEATHER_PARTICLES_SCRIPT)
	add_child(_weather_particles)


func _ensure_ambient_effects() -> void:
	if _ambient_effects != null and is_instance_valid(_ambient_effects):
		return
	_ambient_effects = Node2D.new()
	_ambient_effects.name = "SplashBgAmbientEffects"
	_ambient_effects.position = VIEW_CENTER
	_ambient_effects.z_index = -8
	_ambient_effects.visible = false
	_ambient_effects.set_script(MAIN_MENU_AMBIENT_EFFECTS_SCRIPT)
	add_child(_ambient_effects)


func _sync_backdrop_effects(
		weather_kind: String,
		weather_intensity: float,
		ambient_effects: Array,
		ambient_intensity: float,
		show_petals: bool) -> void:
	_active_weather_kind = weather_kind
	_active_weather_intensity = weather_intensity
	_active_ambient_effect_key = _effect_key(ambient_effects)
	_active_ambient_intensity = ambient_intensity
	_active_show_petals = show_petals

	if OFFLINE_WEATHER_SERVICE.is_precipitation_weather(weather_kind):
		_ensure_weather_particles()
		_weather_particles.visible = true
		if _weather_particles.has_method("configure"):
			_weather_particles.call("configure", weather_kind, weather_intensity)
	else:
		if _weather_particles != null and is_instance_valid(_weather_particles):
			_weather_particles.visible = false

	if ambient_effects.size() > 0:
		_ensure_ambient_effects()
		_ambient_effects.visible = true
		if _ambient_effects.has_method("configure"):
			_ambient_effects.call("configure", ambient_effects, ambient_intensity)
	elif _ambient_effects != null and is_instance_valid(_ambient_effects):
		_ambient_effects.visible = false

	if _petals != null and is_instance_valid(_petals):
		_petals.visible = show_petals


func _effect_key(effects: Array) -> String:
	if effects.is_empty():
		return ""
	var parts := PackedStringArray()
	for effect in effects:
		parts.append(str(effect))
	return "|".join(parts)


func _setup_logo_glow() -> void:
	for logo_name in LOGO_PART_NAMES:
		var source := get_node_or_null(logo_name) as Sprite2D
		if source == null or source.texture == null:
			continue

		var source_index := _logo_parts.size()
		_logo_parts.append(source)
		_logo_base_positions.append(source.position)

		for layer_index in GLOW_LAYER_SCALES.size():
			var glow := Sprite2D.new()
			glow.name = "%sGlow%s" % [logo_name, layer_index + 1]
			glow.texture = source.texture
			glow.centered = source.centered
			glow.offset = source.offset
			glow.position = source.position
			glow.rotation = source.rotation
			glow.scale = source.scale * float(GLOW_LAYER_SCALES[layer_index])
			glow.z_index = source.z_index - 1
			glow.modulate = Color(GLOW_COLOR.r, GLOW_COLOR.g, GLOW_COLOR.b, float(GLOW_LAYER_ALPHA_LOW[layer_index]))

			var glow_material := CanvasItemMaterial.new()
			glow_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			glow.material = glow_material

			add_child(glow)
			move_child(glow, source.get_index())
			_logo_glow_sprites.append(glow)
			_logo_glow_sources.append(source_index)
			_logo_glow_layers.append(layer_index)


func _setup_enter_bar() -> void:
	var layer := CanvasLayer.new()
	layer.name = "EnterPromptLayer"
	add_child(layer)

	var root := Control.new()
	root.name = "Root"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	var bar := ColorRect.new()
	bar.name = "EnterBar"
	bar.anchor_left = 0.0
	bar.anchor_top = 1.0
	bar.anchor_right = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_left = 0.0
	bar.offset_top = -ENTER_BAR_BOTTOM_MARGIN - ENTER_BAR_HEIGHT
	bar.offset_right = 0.0
	bar.offset_bottom = -ENTER_BAR_BOTTOM_MARGIN
	bar.color = Color(0.0, 0.0, 0.0, ENTER_BAR_ALPHA)
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	bar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	bar.gui_input.connect(_on_enter_bar_gui_input)
	root.add_child(bar)

	_enter_button = Button.new()
	_enter_button.name = "EnterButton"
	_enter_button.text = "enter"
	_enter_button.flat = true
	_enter_button.focus_mode = Control.FOCUS_NONE
	_enter_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_enter_button.custom_minimum_size = ENTER_BUTTON_SIZE
	_enter_button.size = ENTER_BUTTON_SIZE
	_enter_button.pivot_offset = ENTER_BUTTON_SIZE * 0.5
	_enter_button.anchor_left = 0.5
	_enter_button.anchor_top = 0.5
	_enter_button.anchor_right = 0.5
	_enter_button.anchor_bottom = 0.5
	_enter_button.offset_left = -ENTER_BUTTON_SIZE.x * 0.5
	_enter_button.offset_top = -ENTER_BUTTON_SIZE.y * 0.5
	_enter_button.offset_right = ENTER_BUTTON_SIZE.x * 0.5
	_enter_button.offset_bottom = ENTER_BUTTON_SIZE.y * 0.5
	_enter_button.modulate = ENTER_IDLE_COLOR
	_enter_button.add_theme_font_size_override("font_size", 30)
	_enter_button.add_theme_color_override("font_color", Color.WHITE)
	_enter_button.add_theme_color_override("font_hover_color", Color.WHITE)
	_enter_button.add_theme_color_override("font_pressed_color", Color.WHITE)
	_enter_button.add_theme_color_override("font_focus_color", Color.WHITE)
	_enter_button.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.8))
	_enter_button.add_theme_constant_override("outline_size", 2)
	if _display_font != null:
		_enter_button.add_theme_font_override("font", _display_font)
	_apply_transparent_button_style(_enter_button)
	_enter_button.mouse_entered.connect(_set_enter_hovered.bind(true))
	_enter_button.mouse_exited.connect(_set_enter_hovered.bind(false))
	_enter_button.pressed.connect(_on_enter_pressed)
	bar.add_child(_enter_button)


func _on_enter_bar_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			_on_enter_pressed()
			var viewport := get_viewport()
			if viewport != null:
				viewport.set_input_as_handled()
	elif event is InputEventScreenTouch:
		var touch_event := event as InputEventScreenTouch
		if touch_event.pressed:
			_on_enter_pressed()
			var viewport := get_viewport()
			if viewport != null:
				viewport.set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		_on_enter_pressed()
		var viewport := get_viewport()
		if viewport != null:
			viewport.set_input_as_handled()


func _apply_transparent_button_style(button: Button) -> void:
	for style_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color.TRANSPARENT
		button.add_theme_stylebox_override(style_name, style)


func _set_enter_hovered(is_hovered: bool) -> void:
	if _enter_button == null:
		return

	if _enter_hover_tween != null and _enter_hover_tween.is_running():
		_enter_hover_tween.kill()

	var target_scale := ENTER_HOVER_SCALE if is_hovered else Vector2.ONE
	var target_color := ENTER_HOVER_COLOR if is_hovered else ENTER_IDLE_COLOR
	_enter_hover_tween = create_tween().set_parallel(true)
	_enter_hover_tween.tween_property(_enter_button, "scale", target_scale, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_enter_hover_tween.tween_property(_enter_button, "modulate", target_color, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _on_enter_pressed() -> void:
	if _enter_requested_sent:
		return
	_enter_requested_sent = true
	enter_requested.emit()


func _process(delta: float) -> void:
	_elapsed_seconds += delta

	var float_phase := _elapsed_seconds / LOGO_FLOAT_SECONDS * TAU
	var pulse_phase := _elapsed_seconds / GLOW_PULSE_SECONDS * TAU
	var logo_offset := Vector2(0.0, sin(float_phase) * LOGO_FLOAT_PIXELS)
	var glow_pulse := (sin(pulse_phase) + 1.0) * 0.5

	for index in _logo_parts.size():
		var source := _logo_parts[index]
		if source == null:
			continue
		source.position = _logo_base_positions[index] + logo_offset

	for index in _logo_glow_sprites.size():
		var glow := _logo_glow_sprites[index]
		var source_index := _logo_glow_sources[index]
		var layer_index := _logo_glow_layers[index]
		if glow == null or source_index >= _logo_parts.size():
			continue

		var source := _logo_parts[source_index]
		if source == null:
			continue

		var alpha := lerpf(
			float(GLOW_LAYER_ALPHA_LOW[layer_index]),
			float(GLOW_LAYER_ALPHA_HIGH[layer_index]),
			glow_pulse
		)
		var glow_scale := float(GLOW_LAYER_SCALES[layer_index]) + float(GLOW_LAYER_PULSE_SCALE[layer_index]) * glow_pulse
		glow.position = _logo_base_positions[source_index] + logo_offset
		glow.rotation = source.rotation
		glow.scale = source.scale * glow_scale
		glow.modulate = Color(GLOW_COLOR.r, GLOW_COLOR.g, GLOW_COLOR.b, alpha)
