extends Node2D

const CHIBI_FRAME_PREFIX := "loading chibi animated frame "
const CHIBI_ANIMATION_FPS := 13.0
const CHIBI_IDLE_FRAME := 1
const CHIBI_LAUNCH_FRAME := 4
const CHIBI_DISPLAY_Z_INDEX := 10
const LOADING_LANE_NODE_NAME := "Label"
const LOADING_TEXT_NODE_NAME := "loading text ___"
const LOADING_TEXT_PREFIX := "LOADING"
const LOADING_DOT_STEP_SECONDS := 0.34
const BAR_LOOP_SECONDS := 1.7
const BAR_WIDTH := 32.0
const BAR_GAP := 18.0
const BAR_BASE_HEIGHT_RATIO := 0.09
const BAR_PEAK_HEIGHT_RATIO := 0.72
const BAR_WAVE_WIDTH := 0.12
const BAR_IDLE_COLOR := Color(1.0, 0.82, 0.36, 0.34)
const BAR_PEAK_COLOR := Color(1.0, 0.96, 0.72, 0.96)
const BAR_GLOW_COLOR := Color(1.0, 0.68, 0.18, 1.0)
const BAR_GLOW_EXTRA_SIZE := Vector2(18.0, 18.0)
const BAR_CORNER_RADIUS := 7
const CHIBI_IDLE_BOB_SECONDS := 1.45
const CHIBI_IDLE_BOB_PIXELS := 3.0
const CHIBI_IDLE_SQUASH_X := 0.018
const CHIBI_IDLE_SQUASH_Y := 0.012

var _chibi_frames: Array[Dictionary] = []
var _chibi_frame_index_by_number: Dictionary = {}
var _chibi_display: Sprite2D
var _chibi_base_position := Vector2.ZERO
var _chibi_base_scale := Vector2.ONE
var _current_frame_index := -1
var _chibi_launch_elapsed := 0.0
var _chibi_is_launched := false
var _loading_lane: Control
var _loading_bars: Array[Panel] = []
var _loading_bar_glows: Array[Panel] = []
var _loading_bar_styles: Array[StyleBoxFlat] = []
var _loading_bar_glow_styles: Array[StyleBoxFlat] = []
var _bar_elapsed_seconds := 0.0
var _bar_triggered_this_cycle := false
var _last_launch_bar_strength := 0.0
var _loading_text_label: Label
var _loading_text_elapsed := 0.0
var _boot_handoff_hold := false


func _ready() -> void:
	_setup_chibi_animation()
	_setup_loading_text()
	_setup_loading_bar()
	set_process(not _chibi_frames.is_empty() or not _loading_bars.is_empty() or _loading_text_label != null)


func _setup_chibi_animation() -> void:
	var frame_nodes := find_children("%s*" % CHIBI_FRAME_PREFIX, "Sprite2D", true, false)
	for node in frame_nodes:
		var sprite := node as Sprite2D
		if sprite == null or sprite.texture == null:
			continue

		var frame_number := _frame_number(sprite.name)
		if frame_number <= 0:
			continue

		_chibi_frames.append({
			"index": frame_number,
			"texture": sprite.texture,
			"position": to_local(sprite.global_position),
			"rotation": sprite.global_rotation,
			"scale": sprite.global_scale,
			"offset": sprite.offset,
			"centered": sprite.centered,
			"modulate": sprite.modulate,
			"z_index": sprite.z_index,
		})

	_chibi_frames.sort_custom(_sort_frame_data)
	if _chibi_frames.is_empty():
		return
	for index in _chibi_frames.size():
		_chibi_frame_index_by_number[int(_chibi_frames[index]["index"])] = index

	for node in frame_nodes:
		var sprite := node as Sprite2D
		if sprite != null:
			sprite.visible = false

	_chibi_display = Sprite2D.new()
	_chibi_display.name = "AnimatedLoadingChibi"
	add_child(_chibi_display)
	_apply_chibi_frame_number(CHIBI_IDLE_FRAME)


func _setup_loading_bar() -> void:
	_loading_lane = get_node_or_null(LOADING_LANE_NODE_NAME) as Control
	if _loading_lane == null:
		return

	if _loading_lane is Label:
		(_loading_lane as Label).text = ""
	_loading_lane.clip_contents = true
	_loading_lane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loading_lane.z_index = 2

	_rebuild_loading_bars()


func _setup_loading_text() -> void:
	_loading_text_label = get_node_or_null(LOADING_TEXT_NODE_NAME) as Label
	if _loading_text_label == null:
		return
	_update_loading_text(0.0)


func _frame_number(frame_name: String) -> int:
	if not frame_name.begins_with(CHIBI_FRAME_PREFIX):
		return -1

	var suffix := frame_name.substr(CHIBI_FRAME_PREFIX.length()).strip_edges()
	if not suffix.is_valid_int():
		return -1
	return suffix.to_int()


func _sort_frame_data(a: Dictionary, b: Dictionary) -> bool:
	return int(a["index"]) < int(b["index"])


func _process(delta: float) -> void:
	_update_loading_text(delta)
	_update_loading_bar(delta)
	_update_chibi_animation(delta)
	_update_chibi_idle_motion()


func _update_loading_text(delta: float) -> void:
	if _loading_text_label == null:
		return

	_loading_text_elapsed += delta
	var dot_count := int(floor(_loading_text_elapsed / LOADING_DOT_STEP_SECONDS)) % 3 + 1
	var dots := "."
	match dot_count:
		2:
			dots = ".."
		3:
			dots = "..."
	_loading_text_label.text = "%s%s" % [LOADING_TEXT_PREFIX, dots]


func begin_boot_handoff_hold() -> void:
	if _boot_handoff_hold:
		return

	_boot_handoff_hold = true
	# Keep the loading scene alive during frame-yielding handoff work. The main
	# thread still cannot redraw during a large scene instantiation, but we
	# should not intentionally freeze the animation before that block starts.
	if _loading_text_label != null:
		_loading_text_label.text = "%s..." % LOADING_TEXT_PREFIX


func _update_loading_bar(delta: float) -> void:
	if _loading_lane == null or _loading_bars.is_empty():
		return

	var previous_loop_time := fmod(_bar_elapsed_seconds, BAR_LOOP_SECONDS)
	_bar_elapsed_seconds += delta
	var loop_time := fmod(_bar_elapsed_seconds, BAR_LOOP_SECONDS)
	if loop_time < previous_loop_time:
		_bar_triggered_this_cycle = false
		_last_launch_bar_strength = 0.0
		if not _chibi_is_launched:
			_apply_chibi_frame_number(CHIBI_IDLE_FRAME)

	var lane_size := _loading_lane.size
	if lane_size.x <= 0.0 or lane_size.y <= 0.0:
		return

	var required_bar_count := _bar_count_for_width(lane_size.x)
	if required_bar_count != _loading_bars.size():
		_rebuild_loading_bars()
		if _loading_bars.is_empty():
			return

	var progress := loop_time / BAR_LOOP_SECONDS

	var base_height := lane_size.y * BAR_BASE_HEIGHT_RATIO
	var peak_height := lane_size.y * BAR_PEAK_HEIGHT_RATIO
	var lane_center_y := lane_size.y * 0.5
	var launch_x := _chibi_launch_x_in_lane()
	var launch_bar_strength := 0.0
	for index in _loading_bars.size():
		var bar := _loading_bars[index]
		var bar_x: float = _bar_x_for_index(index, lane_size.x)
		var bar_progress: float = bar_x / maxf(lane_size.x, 1.0)
		var distance_from_wave: float = absf(bar_progress - progress)
		var height_ratio: float = clampf(1.0 - distance_from_wave / BAR_WAVE_WIDTH, 0.0, 1.0)
		var shaped_ratio: float = pow(height_ratio, 0.55)
		var bar_height: float = lerpf(base_height, peak_height, shaped_ratio)
		var bar_color := BAR_IDLE_COLOR.lerp(BAR_PEAK_COLOR, shaped_ratio)
		var glow_alpha := lerpf(0.04, 0.34, shaped_ratio)
		bar.position = Vector2(bar_x - BAR_WIDTH * 0.5, lane_center_y - bar_height * 0.5)
		bar.size = Vector2(BAR_WIDTH, bar_height)
		_loading_bar_styles[index].bg_color = bar_color
		if index < _loading_bar_glows.size():
			var glow := _loading_bar_glows[index]
			var glow_height := bar_height + BAR_GLOW_EXTRA_SIZE.y
			glow.position = Vector2(
				bar_x - (BAR_WIDTH + BAR_GLOW_EXTRA_SIZE.x) * 0.5,
				lane_center_y - glow_height * 0.5
			)
			glow.size = Vector2(BAR_WIDTH + BAR_GLOW_EXTRA_SIZE.x, glow_height)
			_loading_bar_glow_styles[index].bg_color = Color(BAR_GLOW_COLOR.r, BAR_GLOW_COLOR.g, BAR_GLOW_COLOR.b, glow_alpha)
		if absf(bar_x - launch_x) <= (BAR_WIDTH + BAR_GAP) * 0.5:
			launch_bar_strength = maxf(launch_bar_strength, shaped_ratio)

	_try_trigger_chibi_launch(launch_bar_strength)


func _rebuild_loading_bars() -> void:
	if _loading_lane == null:
		return

	for bar in _loading_bars:
		if bar != null:
			bar.queue_free()
	for glow in _loading_bar_glows:
		if glow != null:
			glow.queue_free()
	_loading_bars.clear()
	_loading_bar_glows.clear()
	_loading_bar_styles.clear()
	_loading_bar_glow_styles.clear()

	var lane_width := maxf(_loading_lane.size.x, 1.0)
	var bar_count := _bar_count_for_width(lane_width)
	for index in bar_count:
		var glow := Panel.new()
		glow.name = "LoadingWaveBarGlow%d" % (index + 1)
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var glow_style := _make_bar_style(Color(BAR_GLOW_COLOR.r, BAR_GLOW_COLOR.g, BAR_GLOW_COLOR.b, 0.04), BAR_CORNER_RADIUS + 5)
		glow.add_theme_stylebox_override("panel", glow_style)
		_loading_lane.add_child(glow)
		_loading_bar_glows.append(glow)
		_loading_bar_glow_styles.append(glow_style)

		var bar := Panel.new()
		bar.name = "LoadingWaveBar%d" % (index + 1)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bar_style := _make_bar_style(BAR_IDLE_COLOR, BAR_CORNER_RADIUS)
		bar.add_theme_stylebox_override("panel", bar_style)
		_loading_lane.add_child(bar)
		_loading_bars.append(bar)
		_loading_bar_styles.append(bar_style)


func _make_bar_style(color: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	style.anti_aliasing = true
	return style


func _bar_count_for_width(lane_width: float) -> int:
	return maxi(2, int(floor((lane_width + BAR_GAP) / (BAR_WIDTH + BAR_GAP))))


func _bar_x_for_index(index: int, lane_width: float) -> float:
	if _loading_bars.size() <= 1:
		return lane_width * 0.5
	return lerpf(BAR_WIDTH * 0.5, lane_width - BAR_WIDTH * 0.5, float(index) / float(_loading_bars.size() - 1))


func _try_trigger_chibi_launch(launch_bar_strength: float) -> void:
	if _bar_triggered_this_cycle or _chibi_is_launched or _chibi_display == null or _loading_lane == null:
		return

	if _last_launch_bar_strength < 0.96 and launch_bar_strength >= 0.96:
		_bar_triggered_this_cycle = true
		_trigger_chibi_launch()
	_last_launch_bar_strength = launch_bar_strength


func _chibi_launch_x_in_lane() -> float:
	var lane_transform := _loading_lane.get_global_transform()
	var chibi_lane_position := lane_transform.affine_inverse() * _chibi_display.global_position
	return clampf(chibi_lane_position.x, 0.0, _loading_lane.size.x)


func _trigger_chibi_launch() -> void:
	_chibi_is_launched = true
	_chibi_launch_elapsed = 0.0
	_apply_chibi_frame_number(CHIBI_LAUNCH_FRAME)


func _update_chibi_animation(delta: float) -> void:
	if not _chibi_is_launched:
		return

	_chibi_launch_elapsed += delta
	var frame_offset := int(floor(_chibi_launch_elapsed * CHIBI_ANIMATION_FPS))
	var frame_number := CHIBI_LAUNCH_FRAME + frame_offset
	var last_frame_number := int(_chibi_frames.back()["index"])
	if frame_number > last_frame_number:
		_chibi_is_launched = false
		_apply_chibi_frame_number(CHIBI_IDLE_FRAME)
		return

	_apply_chibi_frame_number(frame_number)


func _update_chibi_idle_motion() -> void:
	if _chibi_display == null or _chibi_is_launched or _current_frame_index < 0:
		return

	var current_frame_number := int(_chibi_frames[_current_frame_index]["index"])
	if current_frame_number != CHIBI_IDLE_FRAME:
		return

	var phase := Time.get_ticks_msec() * 0.001 / CHIBI_IDLE_BOB_SECONDS * TAU
	var lift := (sin(phase) + 1.0) * 0.5
	var bob_y := -lift * CHIBI_IDLE_BOB_PIXELS
	var squash_x := 1.0 + CHIBI_IDLE_SQUASH_X * (1.0 - lift)
	var squash_y := 1.0 - CHIBI_IDLE_SQUASH_Y * (1.0 - lift)
	_chibi_display.position = _chibi_base_position + Vector2(0.0, bob_y)
	_chibi_display.scale = Vector2(_chibi_base_scale.x * squash_x, _chibi_base_scale.y * squash_y)


func _apply_chibi_frame_number(frame_number: int) -> void:
	var frame_index := int(_chibi_frame_index_by_number.get(frame_number, -1))
	if frame_index < 0:
		return
	_apply_chibi_frame(frame_index)


func _apply_chibi_frame(frame_index: int) -> void:
	if _chibi_display == null or frame_index == _current_frame_index:
		return

	var frame := _chibi_frames[frame_index]
	_chibi_display.texture = frame["texture"] as Texture2D
	_chibi_base_position = frame["position"] as Vector2
	_chibi_display.position = _chibi_base_position
	_chibi_display.rotation = float(frame["rotation"])
	_chibi_base_scale = frame["scale"] as Vector2
	_chibi_display.scale = _chibi_base_scale
	_chibi_display.offset = frame["offset"] as Vector2
	_chibi_display.centered = bool(frame["centered"])
	_chibi_display.modulate = frame["modulate"] as Color
	_chibi_display.z_index = max(CHIBI_DISPLAY_Z_INDEX, int(frame["z_index"]))
	_current_frame_index = frame_index
