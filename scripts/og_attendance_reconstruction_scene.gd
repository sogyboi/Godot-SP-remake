extends Control

signal close_requested

const VIEW_SIZE := Vector2(640.0, 960.0)
const CONTENT_SIZE := Vector2(640.0, 1820.0)
const TOUCH_SCROLL_DEADZONE := 14
const CALENDAR_SECTION_Y := 858.0
const CALENDAR_BOARD_POSITION := Vector2(0.0, 54.0)
const CALENDAR_BOARD_SIZE := Vector2(640.0, 500.0)
const CALENDAR_GRID_ORIGIN := Vector2(0.0, 151.0)
const CALENDAR_CELL_SIZE := Vector2(128.0, 166.0)
const CARD_SIZE := Vector2(112.0, 163.0)
const DISPLAY_FONT := preload("res://ref/assets/russia.ttf")
const SELECT_SOUND := preload("res://ref/sfx/potion_use.mp3")
const POPUP_SOUND := preload("res://ref/sfx/popup_on.mp3")
const OK_SOUND := preload("res://ref/sfx/ok_btn.mp3")

const MAIN_BG_PATH := "res://ref/assets/main_bg.jpg"
const CARD_ATLAS_PATH := "res://ref/assets/medium/attendance.png"
const CARD_FRAMES_PATH := "res://ref/assets/medium/attendance_parsed.json"
const GPH100_ATLAS_PATH := "res://ref/assets/medium/attendance_gph100.png"
const COMMON_ATLAS_PATH := "res://ref/assets/medium/common.png"
const COMMON_FRAMES_PATH := "res://ref/assets/medium/common_parsed.json"
const ITEM_ATLAS_PATH := "res://ref/assets/medium/item_icon.png"
const ITEM_FRAMES_PATH := "res://ref/assets/medium/item_icon_parsed.json"
const POPUP_BG_PATH := "res://ref/assets/medium/popup_ui_1.png"

const ATTENDANCE_ENDPOINT := "/tmxhswmm11/tmxhsnewevent/event_new_attendance"
const SELECT_ENDPOINT := "/tmxhswmm11/tmxhsnewevent/event_new_select_attendance"
const BUY_ENDPOINT := "/tmxhswmm11/tmxhsnewevent/event_new_buy_attendance"

const GPH100_FRAMES := {
	"attendance_calendar_board.png": {"rect": [0, 0, 640, 500], "rotated": false, "source_color_rect": [0, 0, 640, 500], "original_size": [640, 500]},
	"attendance_effect_1.png": {"rect": [644, 0, 88, 438], "rotated": false, "source_color_rect": [0, 0, 88, 438], "original_size": [88, 438]},
	"attendance_effect_0.png": {"rect": [641, 442, 116, 116], "rotated": false, "source_color_rect": [0, 0, 116, 116], "original_size": [116, 116]},
	"attendance_effect_3.png": {"rect": [760, 440, 112, 88], "rotated": false, "source_color_rect": [0, 0, 112, 88], "original_size": [112, 88]},
	"attendance_icon_box0_open.png": {"rect": [872, 474, 150, 66], "rotated": false, "source_color_rect": [0, 0, 150, 66], "original_size": [150, 66]},
	"attendance_effect_2.png": {"rect": [760, 526, 244, 130], "rotated": false, "source_color_rect": [0, 0, 244, 130], "original_size": [244, 130]},
	"attendance_calendar_check.png": {"rect": [1000, 477, 23, 25], "rotated": false, "source_color_rect": [0, 0, 23, 25], "original_size": [23, 25]},
}

const REWARD_TABLE := [
	{"roll_min": 0, "roll_max": 9, "type": 3, "amount": 2000, "label": "Gold", "icon": "rewardicon_gold.png"},
	{"roll_min": 10, "roll_max": 19, "type": 3, "amount": 3000, "label": "Gold", "icon": "rewardicon_gold.png"},
	{"roll_min": 20, "roll_max": 29, "type": 5, "amount": 1, "label": "Gem", "icon": "rewardicon_gem.png"},
	{"roll_min": 30, "roll_max": 31, "type": 5, "amount": 10, "label": "Gem", "icon": "rewardicon_gem.png"},
	{"roll_min": 32, "roll_max": 41, "type": 18, "amount": 2, "label": "Medal", "icon": "rewardicon_battlecoin.png"},
	{"roll_min": 42, "roll_max": 46, "type": 18, "amount": 3, "label": "Medal", "icon": "rewardicon_battlecoin.png"},
	{"roll_min": 47, "roll_max": 51, "type": 18, "amount": 5, "label": "Medal", "icon": "rewardicon_battlecoin.png"},
	{"roll_min": 52, "roll_max": 56, "type": 18, "amount": 7, "label": "Medal", "icon": "rewardicon_battlecoin.png"},
	{"roll_min": 57, "roll_max": 59, "type": 18, "amount": 10, "label": "Medal", "icon": "rewardicon_battlecoin.png"},
	{"roll_min": 60, "roll_max": 79, "type": 24, "amount": 3, "label": "Item Ticket", "icon": "rewardicon_attendanceticket.png"},
	{"roll_min": 80, "roll_max": 99, "type": 25, "amount": 3, "label": "Gold Ticket", "icon": "rewardicon_attendanceticket.png"},
]

@export var server_reward_type := 23
@export var server_reward_amount := 1
@export var ticket_amount := 4
@export var remaining_hour := 23
@export var remaining_minute := 59
@export var remaining_second := 59
@export var show_calendar_reference := true
@export var play_calendar_box_effect_on_card_press := false
@export var calendar_total_days := 10
@export var calendar_attendance_count := 3
@export var calendar_gotten_count := 3
@export var calendar_today_day := 4
@export var auto_select_card := -1

var _atlas_images := {}
var _frame_sets := {}
var _texture_cache := {}
var _blank_texture: Texture2D
var _scroll_root: ScrollContainer
var _content: Control
var _overlay_root: Control
var _time_label: Label
var _ticket_label: Label
var _sfx_player: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()
var _cards: Array[Dictionary] = []
var _display_rewards: Array[Dictionary] = []
var _selected_index := -1
var _selection_locked := false
var _popup_visible := false
var _time_accum := 0.0
var _touch_scroll_dragging := false
var _touch_scroll_last_position := Vector2.ZERO


func _ready() -> void:
	custom_minimum_size = VIEW_SIZE
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_blank_texture = _make_blank_texture()
	_rng.seed = 0xA77EAD
	_load_frame_sets()
	_build_hidden_rewards()
	_build_scene()
	_layout_to_viewport()
	get_viewport().size_changed.connect(_layout_to_viewport)
	if auto_select_card >= 0:
		call_deferred("debug_select_card", auto_select_card)


func _process(delta: float) -> void:
	_time_accum += delta
	if _time_accum < 1.0:
		return
	_time_accum = 0.0
	_tick_remaining_time()


func debug_select_card(index: int = 2) -> void:
	if _selection_locked:
		return
	_on_card_pressed(clampi(index, 0, 4))


func debug_card_count() -> int:
	return _cards.size()


func debug_selected_index() -> int:
	return _selected_index


func debug_popup_visible() -> bool:
	return _popup_visible


func debug_calendar_part_present() -> bool:
	return _content != null and _content.find_child("AttendanceCalendarBoard", true, false) != null


func debug_calendar_checkmark_count() -> int:
	return _find_calendar_markers("AttendanceCalendarCheck").size()


func debug_calendar_expected_checkmark_count() -> int:
	return clampi(calendar_gotten_count, 0, calendar_total_days)


func debug_calendar_today_highlight_present() -> bool:
	return _content != null and _content.find_child("AttendanceCalendarTodayHighlight", true, false) != null


func debug_calendar_checkmark_rects() -> Array:
	var rects := []
	var markers := _find_calendar_markers("AttendanceCalendarCheck")
	for marker in markers:
		if marker is Control:
			var control := marker as Control
			rects.append({
				"name": control.name,
				"day": int(control.get_meta("day", 0)),
				"position": control.position,
				"size": control.size,
				"cell": _calendar_cell_rect(int(control.get_meta("day", 0))),
			})
	return rects


func debug_scroll_to_calendar() -> void:
	if _scroll_root != null:
		_scroll_root.scroll_vertical = int(CALENDAR_SECTION_Y - 18.0)


func debug_scroll_to_top() -> void:
	if _scroll_root != null:
		_scroll_root.scroll_vertical = 0


func debug_reward_snapshot() -> Array:
	var snapshot := []
	for reward in _display_rewards:
		snapshot.append(reward.duplicate())
	return snapshot


func debug_play_sfx_kind(kind: String) -> void:
	match kind:
		"select":
			_play_profiled_sfx(SELECT_SOUND)
		"popup":
			_play_profiled_sfx(POPUP_SOUND)
		"ok":
			_play_profiled_sfx(OK_SOUND)


func debug_sfx_stream_path() -> String:
	if _sfx_player == null or _sfx_player.stream == null:
		return ""
	return str(_sfx_player.stream.resource_path).replace("\\", "/")


func debug_sfx_volume_db() -> float:
	return _sfx_player.volume_db if _sfx_player != null else -80.0


func debug_ida_summary() -> Dictionary:
	return {
		"scene": "TCG::SceneAttendance",
		"on_enter": "_ZN3TCG15SceneAttendance7onEnterEv",
		"draw_page": "_ZN3TCG15SceneAttendance8drawPageEv",
		"set_random_reward": "_ZN3TCG15SceneAttendance15setRandomRewardEv",
		"select_card": "_ZN3TCG15SceneAttendance12cbSelectCardEPN7cocos2d8CCObjectE",
		"box_animation": "_ZN3TCG15SceneAttendance12boxAnimationEPN2dc6ButtonE",
		"attendance_endpoint": ATTENDANCE_ENDPOINT,
		"select_endpoint": SELECT_ENDPOINT,
		"buy_endpoint": BUY_ENDPOINT,
	}


func _build_scene() -> void:
	_scroll_root = ScrollContainer.new()
	_scroll_root.name = "AttendanceScrollViewport"
	_scroll_root.size = VIEW_SIZE
	_scroll_root.custom_minimum_size = VIEW_SIZE
	_scroll_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_scroll_root.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll_root.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll_root.scroll_deadzone = max(_scroll_root.scroll_deadzone, TOUCH_SCROLL_DEADZONE)
	_scroll_root.follow_focus = true
	_scroll_root.gui_input.connect(_on_touch_scroll_gui_input)
	add_child(_scroll_root)

	_content = Control.new()
	_content.name = "ScaledCocosAttendanceRoot"
	_content.size = CONTENT_SIZE
	_content.custom_minimum_size = CONTENT_SIZE
	_content.mouse_filter = Control.MOUSE_FILTER_STOP
	_content.gui_input.connect(_on_forwarded_touch_scroll_gui_input)
	_scroll_root.add_child(_content)

	_add_fullscreen_background()
	_add_dark_scrim(0.34)
	_build_header()
	_build_time_panel()
	_build_cards()
	_build_ticket_panel()
	_build_reward_descriptions()
	if show_calendar_reference:
		_build_gph100_reference_strip()
	_overlay_root = Control.new()
	_overlay_root.name = "PopupOverlay"
	_overlay_root.size = VIEW_SIZE
	_overlay_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay_root)

	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.name = "AttendanceSelectSound"
	_sfx_player.stream = SELECT_SOUND
	_sfx_player.bus = "Master"
	_sfx_player.volume_db = _sound_volume_db()
	add_child(_sfx_player)


func _add_fullscreen_background() -> void:
	var texture := _texture_from_path(MAIN_BG_PATH)
	var bg := TextureRect.new()
	bg.name = "main_bg.jpg"
	bg.texture = texture
	bg.size = CONTENT_SIZE
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(bg)


func _add_dark_scrim(alpha: float) -> void:
	var scrim := ColorRect.new()
	scrim.name = "SceneAttendanceDarkScrim"
	scrim.color = Color(0.0, 0.0, 0.0, alpha)
	scrim.size = CONTENT_SIZE
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(scrim)


func _build_header() -> void:
	_add_frame(_content, "common", "topic_with_back.png", Vector2(294.0, 70.0), Vector2.ONE, "topic_with_back.png")
	_add_label(_content, "AttendanceTitle", "ATTENDANCE", Vector2(320.0, 70.0), Vector2(330.0, 42.0), 25, Color(0.98, 0.91, 0.58), Color(0.08, 0.04, 0.02, 0.95))
	var close := TextureButton.new()
	close.name = "button_x_original.png"
	close.texture_normal = _frame_texture("common", "button_x_original.png")
	close.texture_pressed = _frame_texture("common", "button_x_original_down.png")
	close.position = Vector2(586.0, 41.0)
	close.size = Vector2(45.0, 44.0)
	close.ignore_texture_size = true
	close.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	close.focus_mode = Control.FOCUS_NONE
	close.mouse_filter = Control.MOUSE_FILTER_STOP
	close.pressed.connect(_request_close)
	_prepare_touch_scroll_forwarding(close)
	_content.add_child(close)


func _build_time_panel() -> void:
	_add_frame(_content, "common", "box_glass.png", Vector2(320.0, 160.0), Vector2.ONE, "box_glass.png")
	_time_label = _add_label(_content, "RemainTimeLabel", "", Vector2(320.0, 126.0), Vector2(460.0, 34.0), 19, Color(0.96, 0.92, 0.76), Color(0.0, 0.0, 0.0, 0.8))
	_update_time_label()
	_add_label(_content, "AttendanceDes1", "Choose one attendance card.", Vector2(320.0, 162.0), Vector2(500.0, 28.0), 15, Color(0.76, 0.95, 1.0), Color(0.0, 0.0, 0.0, 0.75))
	_add_label(_content, "AttendanceDes2", "The chosen card uses the server reward. The other four reveal random display rewards.", Vector2(320.0, 190.0), Vector2(530.0, 34.0), 13, Color(0.90, 0.88, 0.78), Color(0.0, 0.0, 0.0, 0.75))


func _build_cards() -> void:
	var card_y := 314.0
	var x_positions := [80.0, 200.0, 320.0, 440.0, 560.0]
	for index in range(5):
		var root := Control.new()
		root.name = "AttendanceCard%d" % [index + 1]
		root.size = CARD_SIZE
		root.position = Vector2(float(x_positions[index]) - CARD_SIZE.x * 0.5, card_y - CARD_SIZE.y * 0.5)
		root.pivot_offset = CARD_SIZE * 0.5
		_content.add_child(root)

		var back := _add_texture_to(root, "CardBack", _frame_texture("attendance", "attendance_card_back0.png"), Vector2.ZERO, CARD_SIZE)
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var glow := _add_texture_to(root, "attendance_card_effect.png", _frame_texture("attendance", "attendance_card_effect.png"), Vector2(-6.0, -8.0), Vector2(124.0, 179.0))
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glow.modulate.a = 0.88
		var glow_tween := create_tween()
		glow_tween.set_loops()
		glow_tween.tween_property(glow, "modulate:a", 0.25, 1.0)
		glow_tween.tween_property(glow, "modulate:a", 0.88, 1.0)

		var front := _add_texture_to(root, "CardFront", _frame_texture("attendance", "attendance_card_front0.png"), Vector2.ZERO, CARD_SIZE)
		front.visible = false
		front.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var icon := TextureRect.new()
		icon.name = "RewardIcon"
		icon.position = Vector2(24.0, 40.0)
		icon.size = Vector2(64.0, 64.0)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.visible = false
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(icon)

		var amount := _add_label(root, "RewardAmount", "", Vector2(56.0, 136.0), Vector2(100.0, 24.0), 15, Color.WHITE, Color(0.0, 0.0, 0.0, 0.85))
		amount.visible = false

		var hit := Button.new()
		hit.name = "CardHitArea"
		hit.position = Vector2.ZERO
		hit.size = CARD_SIZE
		hit.flat = true
		hit.focus_mode = Control.FOCUS_NONE
		hit.mouse_filter = Control.MOUSE_FILTER_STOP
		hit.self_modulate = Color(1.0, 1.0, 1.0, 0.0)
		hit.pressed.connect(_on_card_pressed.bind(index))
		_prepare_touch_scroll_forwarding(hit)
		root.add_child(hit)

		_cards.append({
			"root": root,
			"back": back,
			"front": front,
			"glow": glow,
			"icon": icon,
			"amount": amount,
			"hit": hit,
		})


func _build_ticket_panel() -> void:
	_add_frame(_content, "common", "box_glass1.png", Vector2(320.0, 490.0), Vector2.ONE, "box_glass1.png")
	var ticket_icon := _add_frame(_content, "item", "rewardicon_attendanceticket.png", Vector2(118.0, 489.0), Vector2(0.76, 0.76), "rewardicon_attendanceticket.png")
	ticket_icon.modulate = Color(1.0, 0.96, 0.86)
	_add_label(_content, "TicketTitle", "ATTENDANCE TICKET", Vector2(325.0, 455.0), Vector2(340.0, 32.0), 21, Color(0.98, 0.89, 0.56), Color(0.0, 0.0, 0.0, 0.85))
	_ticket_label = _add_label(_content, "TicketAmount", "", Vector2(325.0, 492.0), Vector2(340.0, 32.0), 18, Color(0.88, 1.0, 1.0), Color(0.0, 0.0, 0.0, 0.85))
	_update_ticket_label(false)
	_add_label(_content, "TicketMyInfoButtonReplica", "MY INFO", Vector2(505.0, 535.0), Vector2(130.0, 34.0), 15, Color(0.20, 0.09, 0.02), Color(1.0, 0.83, 0.20, 0.8))


func _build_reward_descriptions() -> void:
	_add_frame(_content, "common", "spliter.png", Vector2(320.0, 594.0), Vector2.ONE, "spliter.png")
	_add_label(_content, "RewardHeader", "Random attendance rewards", Vector2(320.0, 622.0), Vector2(560.0, 26.0), 16, Color(0.96, 0.91, 0.75), Color(0.0, 0.0, 0.0, 0.85))
	var lines := [
		"Gold: 2000 or 3000",
		"Gem: 1 or rare 10",
		"Medals: 2, 3, 5, 7, or 10",
		"Item or gold tickets: 3",
	]
	for i in range(lines.size()):
		_add_label(_content, "RewardLine%d" % [i + 1], lines[i], Vector2(320.0, 653.0 + float(i) * 23.0), Vector2(560.0, 22.0), 14, Color(0.88, 0.86, 0.76), Color(0.0, 0.0, 0.0, 0.85))
	_add_frame(_content, "common", "spliter.png", Vector2(320.0, 754.0), Vector2.ONE, "spliter_bottom.png")
	var ok := Button.new()
	ok.name = "ATTENDANCE_OK"
	ok.text = "OK"
	ok.position = Vector2(250.0, 782.0)
	ok.size = Vector2(140.0, 44.0)
	ok.focus_mode = Control.FOCUS_NONE
	ok.add_theme_font_override("font", DISPLAY_FONT)
	ok.add_theme_font_size_override("font_size", 19)
	ok.pressed.connect(_request_close)
	_prepare_touch_scroll_forwarding(ok)
	_content.add_child(ok)


func _build_gph100_reference_strip() -> void:
	var strip := Control.new()
	strip.name = "Gph100CalendarReference"
	strip.position = Vector2(0.0, CALENDAR_SECTION_Y)
	strip.size = Vector2(640.0, 562.0)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(strip)
	var bg := ColorRect.new()
	bg.name = "ReferenceBacking"
	bg.color = Color(0.0, 0.0, 0.0, 0.62)
	bg.size = strip.size
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(bg)
	var board := _add_texture_to(strip, "AttendanceCalendarBoard", _frame_texture("gph100", "attendance_calendar_board.png"), CALENDAR_BOARD_POSITION, CALENDAR_BOARD_SIZE)
	board.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_add_label(strip, "CalendarTitleReplica", "ATTENDANCE", Vector2(320.0, 100.0), Vector2(260.0, 34.0), 21, Color(0.98, 0.91, 0.58), Color(0.08, 0.04, 0.02, 0.95))
	_add_calendar_state(strip)


func _add_calendar_state(parent: Control) -> void:
	var total_days := clampi(calendar_total_days, 1, 10)
	var gotten_count := clampi(calendar_gotten_count, 0, total_days)
	if calendar_today_day >= 1 and calendar_today_day <= total_days:
		_add_calendar_today_highlight(parent, calendar_today_day)
	for day in range(1, gotten_count + 1):
		_add_calendar_checkmark(parent, day)


func _add_calendar_today_highlight(parent: Control, day: int) -> void:
	var cell := _calendar_cell_rect(day)
	var highlight := ColorRect.new()
	highlight.name = "AttendanceCalendarTodayHighlight"
	highlight.position = cell.position + Vector2(8.0, 62.0)
	highlight.size = Vector2(cell.size.x - 16.0, cell.size.y - 72.0)
	highlight.color = Color(1.0, 0.82, 0.22, 0.12)
	highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(highlight)


func _add_calendar_checkmark(parent: Control, day: int) -> void:
	var cell := _calendar_cell_rect(day)
	var marker := TextureRect.new()
	marker.name = "AttendanceCalendarCheck%d" % day
	marker.texture = _frame_texture("gph100", "attendance_calendar_check.png")
	marker.position = cell.position + Vector2(cell.size.x - 33.0, 12.0)
	marker.size = Vector2(25.0, 27.0)
	marker.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	marker.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.set_meta("day", day)
	parent.add_child(marker)


func _calendar_cell_rect(day: int) -> Rect2:
	var safe_day := clampi(day, 1, 10) - 1
	var column := safe_day % 5
	var row := floori(float(safe_day) / 5.0)
	return Rect2(
		CALENDAR_BOARD_POSITION + CALENDAR_GRID_ORIGIN + Vector2(float(column) * CALENDAR_CELL_SIZE.x, float(row) * CALENDAR_CELL_SIZE.y),
		CALENDAR_CELL_SIZE
	)


func _find_calendar_markers(prefix: String) -> Array:
	var markers := []
	if _content == null:
		return markers
	var calendar := _content.find_child("Gph100CalendarReference", true, false)
	if calendar == null:
		return markers
	for child in calendar.get_children():
		if str(child.name).begins_with(prefix):
			markers.append(child)
	return markers


func _on_card_pressed(index: int) -> void:
	if _selection_locked:
		return
	_selection_locked = true
	_selected_index = index
	for card in _cards:
		(card.get("hit") as Button).disabled = true
	_play_profiled_sfx(SELECT_SOUND)
	_select_card_sequence(index)


func _select_card_sequence(index: int) -> void:
	await _reveal_card(index, true)
	_update_ticket_label(true)
	if play_calendar_box_effect_on_card_press:
		# IDA has SceneAttendance::boxAnimation, but the card-press call path is not proven.
		# Keep it available for comparison while defaulting off to avoid calendar art flashing over card rewards.
		_play_box_animation((_cards[index].get("root") as Control).global_position + CARD_SIZE * 0.5)
	await get_tree().create_timer(0.42).timeout
	for card_index in range(_cards.size()):
		if card_index == index:
			continue
		await _reveal_card(card_index, false)
	await get_tree().create_timer(0.75).timeout
	_show_success_popup()


func _reveal_card(index: int, selected: bool) -> void:
	var card := _cards[index]
	var root := card.get("root") as Control
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(root, "scale:x", 0.0, 0.25)
	tween.tween_callback(_swap_card_face.bind(index, selected))
	tween.tween_property(root, "scale:x", 1.0, 0.25)
	await tween.finished


func _swap_card_face(index: int, selected: bool) -> void:
	var card := _cards[index]
	var back := card.get("back") as TextureRect
	var front := card.get("front") as TextureRect
	var glow := card.get("glow") as TextureRect
	var icon := card.get("icon") as TextureRect
	var amount := card.get("amount") as Label
	var reward := _selected_reward() if selected else _display_rewards[index]
	back.visible = false
	front.visible = true
	front.texture = _frame_texture("attendance", "attendance_card_front1.png" if selected else "attendance_card_front0.png")
	glow.visible = selected
	glow.modulate.a = 0.85 if selected else 0.0
	icon.texture = _reward_icon(reward)
	icon.visible = true
	amount.text = "X %d" % int(reward.get("amount", 0))
	amount.visible = true


func _show_success_popup() -> void:
	if _overlay_root == null:
		return
	_play_profiled_sfx(POPUP_SOUND)
	_popup_visible = true
	_overlay_root.mouse_filter = Control.MOUSE_FILTER_STOP
	var scrim := ColorRect.new()
	scrim.name = "PopupScrim"
	scrim.color = Color(0.0, 0.0, 0.0, 0.55)
	scrim.size = VIEW_SIZE
	_overlay_root.add_child(scrim)
	var popup := Control.new()
	popup.name = "AttendanceRewardPopup"
	popup.position = Vector2(70.0, 360.0)
	popup.size = Vector2(500.0, 330.0)
	popup.pivot_offset = popup.size * 0.5
	_overlay_root.add_child(popup)
	var popup_bg := _texture_from_path(POPUP_BG_PATH)
	if popup_bg != _blank_texture:
		_add_texture_to(popup, "popup_ui_1.png", popup_bg, Vector2.ZERO, popup.size)
	else:
		var bg := ColorRect.new()
		bg.color = Color(0.08, 0.04, 0.02, 0.95)
		bg.size = popup.size
		popup.add_child(bg)
	_add_label(popup, "PopupTitle", "NOTICE", Vector2(250.0, 45.0), Vector2(400.0, 44.0), 24, Color(1.0, 0.88, 0.42), Color(0.0, 0.0, 0.0, 0.85))
	var reward := _selected_reward()
	_add_label(popup, "PopupLine1", "Attendance reward received.", Vector2(250.0, 108.0), Vector2(410.0, 32.0), 17, Color(0.96, 0.91, 0.78), Color(0.0, 0.0, 0.0, 0.85))
	_add_label(popup, "PopupLine2", "%s X %d" % [str(reward.get("label", "Reward")), int(reward.get("amount", 0))], Vector2(250.0, 254.0), Vector2(390.0, 36.0), 20, Color(0.95, 1.0, 1.0), Color(0.0, 0.0, 0.0, 0.85))
	var reward_icon := Sprite2D.new()
	reward_icon.name = "SelectedRewardIcon"
	reward_icon.texture = _reward_icon(reward)
	reward_icon.position = Vector2(250.0, 155.0)
	var icon_size := reward_icon.texture.get_size()
	var icon_scale := 76.0 / maxf(icon_size.x, icon_size.y)
	reward_icon.scale = Vector2(icon_scale, icon_scale)
	popup.add_child(reward_icon)
	var ok := Button.new()
	ok.name = "PopupOK"
	ok.text = "OK"
	ok.position = Vector2(190.0, 286.0)
	ok.size = Vector2(120.0, 40.0)
	ok.focus_mode = Control.FOCUS_NONE
	ok.add_theme_font_override("font", DISPLAY_FONT)
	ok.add_theme_font_size_override("font_size", 18)
	ok.pressed.connect(_dismiss_popup)
	popup.add_child(ok)
	popup.scale = Vector2(0.85, 0.85)
	var tween := create_tween()
	tween.tween_property(popup, "scale", Vector2.ONE, 0.14)


func _dismiss_popup() -> void:
	if _overlay_root == null:
		return
	_play_profiled_sfx(OK_SOUND)
	for child in _overlay_root.get_children():
		child.queue_free()
	_overlay_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popup_visible = false


func _request_close() -> void:
	close_requested.emit()


func _play_profiled_sfx(stream: AudioStream, max_db: float = 0.0) -> void:
	if _sfx_player == null:
		return
	_sfx_player.stop()
	if stream == null or not _sound_enabled():
		return
	_sfx_player.stream = stream
	_sfx_player.volume_db = _sound_volume_db(max_db)
	_sfx_player.pitch_scale = 1.0
	_sfx_player.bus = "Master"
	_sfx_player.play()


func _sound_enabled() -> bool:
	var state := _root_game_state()
	if state != null and state.has_method("is_sound_enabled"):
		return bool(state.call("is_sound_enabled"))
	var profile := _profile_snapshot_from_state()
	return _safe_bool(profile.get("sound_enabled", true), true)


func _sound_volume_db(max_db: float = 0.0) -> float:
	if not _sound_enabled():
		return -80.0
	var state := _root_game_state()
	if state != null and state.has_method("get_sound_volume_db"):
		return float(state.call("get_sound_volume_db", max_db))
	var profile := _profile_snapshot_from_state()
	return _profile_volume_to_db(float(profile.get("sound_volume", 1.0)), max_db)


func _profile_snapshot_from_state() -> Dictionary:
	var state := _root_game_state()
	if state == null:
		return {}
	if state.has_method("get_player_profile_snapshot"):
		var snapshot: Variant = state.call("get_player_profile_snapshot")
		return snapshot if snapshot is Dictionary else {}
	var profile: Variant = state.get("player_profile")
	return profile if profile is Dictionary else {}


func _root_game_state() -> Node:
	return get_node_or_null("/root/GameState")


func _profile_volume_to_db(linear_volume: float, max_db: float = 0.0) -> float:
	var volume := clampf(linear_volume, 0.0, 1.0)
	if volume <= 0.001:
		return -80.0
	return max_db + linear_to_db(volume)


func _safe_bool(value: Variant, fallback := false) -> bool:
	if value is bool:
		return value
	if value is int or value is float:
		return float(value) != 0.0
	if value is String or value is StringName:
		var lowered := str(value).strip_edges().to_lower()
		if lowered in ["1", "true", "yes", "on"]:
			return true
		if lowered in ["0", "false", "no", "off", ""]:
			return false
	return fallback


func _play_box_animation(center: Vector2) -> void:
	var local_center := _content.get_global_transform().affine_inverse() * center
	var effect1 := _add_frame(_content, "gph100", "attendance_effect_1.png", local_center + Vector2(0.0, -10.0), Vector2(0.55, 0.55), "attendance_effect_1.png")
	effect1.modulate.a = 0.0
	var effect0 := _add_frame(_content, "gph100", "attendance_effect_0.png", local_center, Vector2(0.75, 0.75), "attendance_effect_0.png")
	effect0.modulate.a = 0.0
	var bag_gray := _add_frame(_content, "gph100", "attendance_effect_3.png", local_center + Vector2(-2.0, 24.0), Vector2(0.72, 0.72), "attendance_effect_3.png")
	bag_gray.scale = Vector2(0.3, 0.3)
	bag_gray.modulate.a = 0.0
	var bag_open := _add_frame(_content, "gph100", "attendance_icon_box0_open.png", local_center, Vector2(0.7, 0.7), "attendance_icon_box0_open.png")
	bag_open.visible = false
	var smoke := _add_frame(_content, "gph100", "attendance_effect_2.png", local_center + Vector2(0.0, 34.0), Vector2(0.58, 0.58), "attendance_effect_2.png")
	smoke.visible = false
	var t1 := create_tween()
	t1.tween_property(effect1, "modulate:a", 1.0, 0.3)
	t1.tween_property(effect1, "modulate:a", 0.0, 0.3)
	t1.tween_callback(effect1.queue_free)
	var t2 := create_tween()
	t2.tween_property(effect0, "modulate:a", 1.0, 0.3)
	t2.tween_callback(bag_open.show)
	t2.parallel().tween_property(bag_gray, "modulate:a", 0.9, 0.2)
	t2.parallel().tween_property(bag_gray, "scale", Vector2(1.0, 1.0), 0.3)
	t2.tween_interval(0.25)
	t2.tween_callback(smoke.show)
	t2.parallel().tween_property(smoke, "modulate:a", 0.0, 0.35)
	t2.parallel().tween_property(effect0, "modulate:a", 0.0, 0.35)
	t2.tween_callback(effect0.queue_free)
	t2.tween_callback(bag_gray.queue_free)
	t2.tween_callback(bag_open.queue_free)
	t2.tween_callback(smoke.queue_free)


func _build_hidden_rewards() -> void:
	_display_rewards.clear()
	var guard := 0
	while _display_rewards.size() < 5 and guard < 400:
		guard += 1
		var reward := _roll_attendance_reward()
		if _reward_matches(reward, _selected_reward()):
			continue
		var duplicate_reward := false
		for existing in _display_rewards:
			if _reward_matches(existing, reward):
				duplicate_reward = true
				break
		if duplicate_reward:
			continue
		_display_rewards.append(reward)
	while _display_rewards.size() < 5:
		_display_rewards.append(_roll_attendance_reward())


func _roll_attendance_reward() -> Dictionary:
	var roll := _rng.randi_range(0, 99)
	for row in REWARD_TABLE:
		if roll >= int(row.get("roll_min", 0)) and roll <= int(row.get("roll_max", 0)):
			return row.duplicate()
	return REWARD_TABLE[0].duplicate()


func _selected_reward() -> Dictionary:
	if server_reward_type == 23:
		return {"type": 23, "amount": server_reward_amount, "label": "Attendance Ticket", "icon": "rewardicon_attendanceticket.png"}
	if server_reward_type == 3:
		return {"type": 3, "amount": server_reward_amount, "label": "Gold", "icon": "rewardicon_gold.png"}
	if server_reward_type == 5:
		return {"type": 5, "amount": server_reward_amount, "label": "Gem", "icon": "rewardicon_gem.png"}
	return {"type": server_reward_type, "amount": server_reward_amount, "label": "Reward", "icon": "rewardicon_attendanceticket.png"}


func _reward_matches(a: Dictionary, b: Dictionary) -> bool:
	return int(a.get("type", -1)) == int(b.get("type", -2)) and int(a.get("amount", -1)) == int(b.get("amount", -2))


func _reward_icon(reward: Dictionary) -> Texture2D:
	return _frame_texture("item", str(reward.get("icon", "rewardicon_attendanceticket.png")))


func _tick_remaining_time() -> void:
	remaining_second -= 1
	if remaining_second < 0:
		remaining_second = 59
		remaining_minute -= 1
	if remaining_minute < 0:
		remaining_minute = 59
		remaining_hour = maxi(0, remaining_hour - 1)
	if remaining_hour == 0 and remaining_minute == 0 and remaining_second < 0:
		remaining_second = 0
	_update_time_label()


func _update_time_label() -> void:
	if _time_label == null:
		return
	_time_label.text = "REMAIN TIME : %d:%02d:%02d" % [remaining_hour, remaining_minute, remaining_second]


func _update_ticket_label(revealed: bool) -> void:
	if _ticket_label == null:
		return
	var shown_amount := ticket_amount if revealed else maxi(0, ticket_amount - 1)
	_ticket_label.text = "Ticket Amount : %d" % shown_amount


func _load_frame_sets() -> void:
	_atlas_images["attendance"] = _load_atlas_image(CARD_ATLAS_PATH)
	_atlas_images["gph100"] = _load_atlas_image(GPH100_ATLAS_PATH)
	_atlas_images["common"] = _load_atlas_image(COMMON_ATLAS_PATH)
	_atlas_images["item"] = _load_atlas_image(ITEM_ATLAS_PATH)
	_frame_sets["attendance"] = _read_frame_set(CARD_FRAMES_PATH)
	_frame_sets["gph100"] = GPH100_FRAMES
	_frame_sets["common"] = _read_frame_set(COMMON_FRAMES_PATH)
	_frame_sets["item"] = _read_frame_set(ITEM_FRAMES_PATH)


func _read_frame_set(path: String) -> Dictionary:
	var raw_text := FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(raw_text)
	var result := {}
	if typeof(data) != TYPE_DICTIONARY:
		return result
	for entry: Variant in data.get("sprites", []):
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var sprite_name := str((entry as Dictionary).get("sprite_name", ""))
		if sprite_name != "":
			result[sprite_name] = entry
	return result


func _load_atlas_image(path: String) -> Image:
	var image := Image.new()
	var err := image.load(ProjectSettings.globalize_path(path))
	if err == OK:
		return image
	var texture := load(path) as Texture2D
	if texture != null:
		return texture.get_image()
	return Image.create(2, 2, false, Image.FORMAT_RGBA8)


func _texture_from_path(path: String) -> Texture2D:
	var cache_key := "file:%s" % path
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key]
	var image := _load_atlas_image(path)
	if image.get_width() <= 2 and image.get_height() <= 2:
		_texture_cache[cache_key] = _blank_texture
		return _blank_texture
	var texture := ImageTexture.create_from_image(image)
	_texture_cache[cache_key] = texture
	return texture


func _frame_texture(frame_set: String, sprite_name: String) -> Texture2D:
	var cache_key := "%s:%s" % [frame_set, sprite_name]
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
	var rect_values := _rect_values(frame_data)
	var source_values := _source_values(frame_data)
	var original_values := _original_values(frame_data)
	var rotated := bool(frame_data.get("rotated", false))
	var crop_width := rect_values[2]
	var crop_height := rect_values[3]
	if rotated:
		crop_width = source_values[3]
		crop_height = source_values[2]
	var atlas_image: Image = _atlas_images.get(frame_set)
	if atlas_image == null:
		return _blank_texture
	var cropped := atlas_image.get_region(Rect2i(rect_values[0], rect_values[1], crop_width, crop_height))
	var final_image := cropped
	if rotated:
		final_image = _rotate_image_ccw(cropped)
	if original_values[0] != final_image.get_width() or original_values[1] != final_image.get_height() or source_values[0] != 0 or source_values[1] != 0:
		var padded := Image.create(original_values[0], original_values[1], false, Image.FORMAT_RGBA8)
		padded.fill(Color(0.0, 0.0, 0.0, 0.0))
		padded.blit_rect(final_image, Rect2i(0, 0, final_image.get_width(), final_image.get_height()), Vector2i(source_values[0], source_values[1]))
		final_image = padded
	return ImageTexture.create_from_image(final_image)


func _rect_values(frame_data: Dictionary) -> Array[int]:
	if frame_data.has("rect") and frame_data["rect"] is Array:
		var values: Array = frame_data["rect"]
		return [int(values[0]), int(values[1]), int(values[2]), int(values[3])]
	var rect: Dictionary = frame_data.get("rect", {})
	return [int(rect.get("x", 0)), int(rect.get("y", 0)), int(rect.get("w", 0)), int(rect.get("h", 0))]


func _source_values(frame_data: Dictionary) -> Array[int]:
	if frame_data.has("source_color_rect") and frame_data["source_color_rect"] is Array:
		var values: Array = frame_data["source_color_rect"]
		return [int(values[0]), int(values[1]), int(values[2]), int(values[3])]
	var rect: Dictionary = frame_data.get("source_color_rect", {})
	return [int(rect.get("x", 0)), int(rect.get("y", 0)), int(rect.get("w", 0)), int(rect.get("h", 0))]


func _original_values(frame_data: Dictionary) -> Array[int]:
	if frame_data.has("original_size") and frame_data["original_size"] is Array:
		var values: Array = frame_data["original_size"]
		return [int(values[0]), int(values[1])]
	var size_data: Dictionary = frame_data.get("original_size", {})
	return [int(size_data.get("w", 0)), int(size_data.get("h", 0))]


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


func _add_frame(parent: Control, frame_set: String, sprite_name: String, center: Vector2, scale_value: Vector2, node_name: String = "") -> TextureRect:
	var texture := _frame_texture(frame_set, sprite_name)
	var texture_size := texture.get_size() * scale_value
	return _add_texture_to(parent, node_name if node_name != "" else sprite_name, texture, center - texture_size * 0.5, texture_size)


func _add_texture_to(parent: Control, node_name: String, texture: Texture2D, top_left: Vector2, node_size: Vector2) -> TextureRect:
	var rect := TextureRect.new()
	rect.name = node_name
	rect.texture = texture
	rect.position = top_left
	rect.size = node_size
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	return rect


func _add_label(parent: Control, node_name: String, text: String, center: Vector2, label_size: Vector2, font_size: int, color: Color, shadow: Color) -> Label:
	var label := Label.new()
	label.name = node_name
	label.text = text
	label.position = center - label_size * 0.5
	label.size = label_size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font", DISPLAY_FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", shadow)
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _layout_to_viewport() -> void:
	if _scroll_root == null:
		return
	var viewport_size := get_viewport_rect().size
	if viewport_size.x <= 1.0 or viewport_size.y <= 1.0:
		return
	var fit := minf(viewport_size.x / VIEW_SIZE.x, viewport_size.y / VIEW_SIZE.y)
	_scroll_root.scale = Vector2(fit, fit)
	_scroll_root.position = (viewport_size - VIEW_SIZE * fit) * 0.5
	_scroll_root.size = VIEW_SIZE
	if _overlay_root != null:
		_overlay_root.scale = _scroll_root.scale
		_overlay_root.position = _scroll_root.position
		_overlay_root.size = VIEW_SIZE


func _prepare_touch_scroll_forwarding(control: Control) -> void:
	if control == null:
		return
	var drag_callable := Callable(self, "_on_forwarded_touch_scroll_gui_input")
	if not control.gui_input.is_connected(drag_callable):
		control.gui_input.connect(drag_callable)


func _on_forwarded_touch_scroll_gui_input(event: InputEvent) -> void:
	_on_touch_scroll_gui_input(event)


func _on_touch_scroll_gui_input(event: InputEvent) -> void:
	if _scroll_root == null:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.index != 0:
			return
		_touch_scroll_dragging = touch.pressed
		_touch_scroll_last_position = touch.position
		return
	if event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index != 0:
			return
		_apply_touch_scroll_drag(drag.position, drag.relative)
		_scroll_root.accept_event()
		return
	if event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_LEFT:
			_touch_scroll_dragging = mouse_button.pressed
			_touch_scroll_last_position = mouse_button.position
		return
	if event is InputEventMouseMotion and _touch_scroll_dragging:
		var mouse_motion := event as InputEventMouseMotion
		_apply_touch_scroll_drag(mouse_motion.position, mouse_motion.relative)
		_scroll_root.accept_event()


func _apply_touch_scroll_drag(position: Vector2, relative: Vector2) -> void:
	var delta := relative
	if delta == Vector2.ZERO:
		delta = position - _touch_scroll_last_position
	_touch_scroll_last_position = position
	_scroll_root.scroll_vertical = maxi(0, _scroll_root.scroll_vertical - roundi(delta.y))
	_scroll_root.scroll_horizontal = 0
