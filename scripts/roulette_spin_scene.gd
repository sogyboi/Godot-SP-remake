extends Control

const VIEW_SIZE := Vector2(640.0, 1136.0)
const DISPLAY_FONT := preload("res://ref/assets/russia.ttf")
const BACKGROUND_TEXTURE := preload("res://ref/assets/main_bg.jpg")
const ROULETTE_ATLAS := preload("res://ref/sprites/roulette.png")
const COMMON_ATLAS := preload("res://ref/assets/medium/common.png")
const ITEM_ICON_ATLAS := preload("res://ref/assets/medium/item_icon.png")
const JOIN_ATLAS := preload("res://ref/assets/medium/join.png")
const ROLL_SOUND := preload("res://ref/sfx/roulette_roll.mp3")
const START_SOUND := preload("res://ref/sfx/roulette_start.mp3")
const STOP_SOUND := preload("res://ref/sfx/roulette_stop.mp3")
const OK_SOUND := preload("res://ref/sfx/roulette_ok.mp3")
const BACK_SOUND := preload("res://ref/sfx/back_btn.mp3")

const COMMON_FRAMES_PATH := "res://ref/assets/medium/common_parsed.json"
const ITEM_ICON_FRAMES_PATH := "res://ref/assets/medium/item_icon_parsed.json"
const JOIN_FRAMES_PATH := "res://ref/assets/medium/join_parsed.json"
const POPUP_TEXTURE_PATH := "res://ref/assets/medium/popup_ui_1.png"
const MAIN_MENU_IDA_SCENE_PATH := "res://scenes/MainMenuIDAReconstruction.tscn"

const LEVER_BASE_COCOS := Vector2(556.0, 608.0)
const LEVER_PULL_MAX := 55.0
const LEVER_PULL_TRIGGER := 55.0
const REEL_LOCAL_COCOS := [
	Vector2(120.0, 173.5),
	Vector2(280.0, 173.5),
	Vector2(440.0, 173.5),
]
const REEL_FRAME_TIMES := [0.05, 0.04, 0.06]
const STOP_INTERVAL := 0.38
const LABEL_COLOR := Color(0.98, 0.94, 0.82)
const LABEL_SHADOW := Color(0.18, 0.08, 0.02, 0.9)
const REWARD_ICON_X := [60.0, 80.0, 100.0, 137.0]

const ROULETTE_FRAMES := {
	"pop_box.png": {"rect": [695, 918, 137, 137], "rotated": false, "source_color_rect": [0, 0, 137, 137], "original_size": [137, 137]},
	"roulette_ani_1.png": {"rect": [275, 839, 149, 271], "rotated": true, "source_color_rect": [0, 0, 149, 271], "original_size": [149, 271]},
	"roulette_ani_2.png": {"rect": [2, 839, 149, 271], "rotated": true, "source_color_rect": [0, 0, 149, 271], "original_size": [149, 271]},
	"roulette_ani_3.png": {"rect": [568, 767, 149, 271], "rotated": true, "source_color_rect": [0, 0, 149, 271], "original_size": [149, 271]},
	"roulette_ani_4.png": {"rect": [841, 741, 149, 271], "rotated": false, "source_color_rect": [0, 0, 149, 271], "original_size": [149, 271]},
	"roulette_ani_5.png": {"rect": [568, 616, 149, 271], "rotated": true, "source_color_rect": [0, 0, 149, 271], "original_size": [149, 271]},
	"roulette_item_1.png": {"rect": [841, 616, 119, 123], "rotated": false, "source_color_rect": [14, 11, 119, 123], "original_size": [145, 145]},
	"roulette_item_2.png": {"rect": [939, 1149, 83, 99], "rotated": false, "source_color_rect": [31, 27, 83, 99], "original_size": [145, 145]},
	"roulette_item_3.png": {"rect": [832, 1149, 105, 103], "rotated": false, "source_color_rect": [20, 25, 105, 103], "original_size": [145, 145]},
	"roulette_item_4.png": {"rect": [834, 1014, 145, 133], "rotated": false, "source_color_rect": [0, 6, 145, 133], "original_size": [145, 145]},
	"roulette_item_5.png": {"rect": [548, 918, 145, 143], "rotated": false, "source_color_rect": [0, 1, 145, 143], "original_size": [145, 145]},
	"roulette_item_6.png": {"rect": [695, 1057, 123, 135], "rotated": true, "source_color_rect": [10, 9, 123, 135], "original_size": [145, 145]},
	"roulette_item_7.png": {"rect": [98, 990, 91, 93], "rotated": true, "source_color_rect": [27, 30, 91, 93], "original_size": [145, 145]},
	"roulette_mid_1.png": {"rect": [2, 2, 640, 347], "rotated": false, "source_color_rect": [0, 0, 640, 347], "original_size": [640, 347]},
	"roulette_mid_button.png": {"rect": [2, 1068, 76, 76], "rotated": false, "source_color_rect": [0, 0, 76, 76], "original_size": [76, 76]},
	"roulette_top_1.png": {"rect": [2, 351, 576, 252], "rotated": false, "source_color_rect": [0, 0, 576, 252], "original_size": [576, 252]},
	"roulette_top_3.png": {"rect": [644, 2, 612, 317], "rotated": true, "source_color_rect": [14, 12, 612, 317], "original_size": [640, 347]},
	"roulette_top_4.png": {"rect": [2, 605, 564, 232], "rotated": false, "source_color_rect": [6, 13, 564, 232], "original_size": [576, 252]},
}

const REEL_RESULT_TABLE := [
	[1, 1, 1],
	[2, 2, 2],
	[3, 3, 3],
	[4, 4, 4],
	[5, 5, 5],
	[6, 6, 6],
	[7, 7, 7],
	[1, 1, 9],
	[2, 2, 9],
	[3, 3, 9],
	[4, 4, 9],
	[5, 5, 9],
	[6, 6, 9],
	[7, 7, 9],
]
const DAILY_ROULETTE_WIN_COUNT := 7
const DAILY_ROULETTE_REWARD_POPUP_ROWS := 7
const FALLBACK_REWARD_ROWS := [
	{"label": "Gems", "amount": 5, "icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_gem.png"},
	{"label": "Gold", "amount": 2500, "icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_gold.png"},
	{"label": "Daily Key", "amount": 1, "icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_key_1.png"},
	{"label": "Battle Wine", "amount": 1, "icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_battlewine.png"},
	{"label": "Hell Wine", "amount": 1, "icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_hellwine.png"},
	{"label": "Random Box", "amount": 1, "icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_randombox.png"},
	{"label": "Attendance Ticket", "amount": 3, "icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_attendanceticket.png"},
]

@export_range(1, 14, 1) var reward_number := 3
@export var reward_amount := 25
@export var reward_list := PackedInt32Array([0, 1, 2, 3, 4, 5, 6])
@export var use_offline_weighted_spin := true
@export var offline_spin_weights := PackedFloat32Array([1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0])
@export var offline_reward_amounts := PackedInt32Array([25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25])
@export var auto_intro := true
@export var return_scene_path := ""

var _canvas: Control
var _machine_root: Control
var _mid_root: Control
var _overlay_root: Control
var _top_idle: TextureRect
var _top_flash: TextureRect
var _top_cover: TextureRect
var _lever: TextureRect
var _arrow: TextureRect
var _roulette_button: TextureButton
var _reward_list_button: TextureButton
var _back_button: TextureButton
var _roll_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer

var _atlas_images := {}
var _frame_sets := {}
var _texture_cache := {}
var _blank_texture: Texture2D
var _reel_animations: Array[TextureRect] = []
var _reel_stops: Array[TextureRect] = []
var _reel_frame_indexes := [0, 1, 2]
var _reel_frame_accum := [0.0, 0.0, 0.0]
var _stopped_item_ids := [1, 1, 1]
var _drag_state := 0
var _drag_start_cocos_y := 0.0
var _lever_pull := 0.0
var _is_spinning := false
var _stop_count := 0
var _modal_open := false
var _result_visible := false
var _intro_tween: Tween
var _blink_tween: Tween
var _daily_roulette_spin_active := false
var _daily_roulette_completion_called := false
var _daily_roulette_payload: Dictionary = {}
var _roulette_allows_back := true
var _reward_rows_cache: Array = []


func _ready() -> void:
	custom_minimum_size = VIEW_SIZE
	size = VIEW_SIZE
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_blank_texture = _make_blank_texture()
	_load_frame_sets()
	_configure_from_pending_daily_roulette_spin()
	_build_scene()
	_reset_machine()
	set_process(true)


func _process(delta: float) -> void:
	if not _is_spinning:
		return
	for index in range(_reel_animations.size()):
		_reel_frame_accum[index] += delta
		if _reel_frame_accum[index] < float(REEL_FRAME_TIMES[index]):
			continue
		_reel_frame_accum[index] = 0.0
		_reel_frame_indexes[index] = (int(_reel_frame_indexes[index]) + 1) % 5
		_reel_animations[index].texture = _frame_texture("roulette", "roulette_ani_%d.png" % [int(_reel_frame_indexes[index]) + 1])


func _gui_input(event: InputEvent) -> void:
	if _modal_open or _is_spinning:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.pressed:
			_begin_lever_drag(mouse_event.position)
		else:
			_end_lever_drag()
	elif event is InputEventMouseMotion and _drag_state == 1:
		_update_lever_drag((event as InputEventMouseMotion).position)
	elif event is InputEventScreenTouch:
		var touch_event := event as InputEventScreenTouch
		if touch_event.pressed:
			_begin_lever_drag(touch_event.position)
		else:
			_end_lever_drag()
	elif event is InputEventScreenDrag and _drag_state == 1:
		_update_lever_drag((event as InputEventScreenDrag).position)


func start_spin() -> void:
	if _modal_open or _is_spinning:
		return
	if _daily_roulette_spin_active and _daily_roulette_payload.is_empty():
		if not _start_daily_roulette_spin_from_state():
			return
	elif use_offline_weighted_spin:
		_choose_offline_spin_reward()
	_play_sfx(START_SOUND)
	_start_spin_from_native_state()


func debug_open_reward_popup() -> void:
	_show_reward_list_popup()


func debug_force_result() -> void:
	if _is_spinning:
		return
	_stopped_item_ids = _resolve_result_row()
	for index in range(3):
		_set_reel_stop(index, int(_stopped_item_ids[index]))
	_show_result_popup()


func debug_set_reward(number: int, amount: int = 25, randomize_on_spin: bool = false) -> void:
	reward_number = clampi(number, 1, REEL_RESULT_TABLE.size())
	reward_amount = maxi(0, amount)
	use_offline_weighted_spin = randomize_on_spin


func debug_get_stopped_item_ids() -> Array:
	return _stopped_item_ids.duplicate()


func debug_result_row_for_number(number: int) -> Array:
	var previous_number := reward_number
	reward_number = clampi(number, 1, REEL_RESULT_TABLE.size())
	var row := _resolve_result_row()
	reward_number = previous_number
	return row


func debug_pick_reward_for_weight_position(normalized_roll: float) -> int:
	return _pick_weighted_reward_number(normalized_roll)


func configure_from_daily_roulette_payload(payload: Dictionary) -> void:
	_apply_daily_roulette_payload(payload, true)


func debug_configure_daily_roulette_payload(payload: Dictionary) -> void:
	configure_from_daily_roulette_payload(payload)


func debug_is_daily_roulette_spin_active() -> bool:
	return _daily_roulette_spin_active


func debug_get_return_scene_path() -> String:
	return _resolved_return_scene_path()


func debug_get_daily_roulette_payload() -> Dictionary:
	return _daily_roulette_payload.duplicate(true)


func debug_reward_icon_key_for_number(number: int) -> String:
	var row := _reward_row_for_number(number)
	if row.is_empty():
		return ""
	return "%s:%s" % [str(row.get("icon_frame_set", "")), str(row.get("icon_frame_name", ""))]


func debug_reward_label_for_number(number: int) -> String:
	return str(_reward_row_for_number(number).get("label", ""))


func debug_reward_amount_for_number(number: int) -> int:
	return _reward_row_amount_for_number(number)


func debug_has_back_button() -> bool:
	return is_instance_valid(_back_button) and _back_button.visible


func debug_press_back_button() -> void:
	_handle_back_button_pressed()


func debug_play_sfx_kind(kind: String) -> void:
	match kind:
		"start":
			_play_sfx(START_SOUND)
		"stop":
			_play_sfx(STOP_SOUND)
		"ok":
			_play_sfx(OK_SOUND)
		"back":
			_play_sfx(BACK_SOUND)
		"roll":
			_play_roll_loop()


func debug_sfx_stream_path() -> String:
	if _sfx_player == null or _sfx_player.stream == null:
		return ""
	return str(_sfx_player.stream.resource_path).replace("\\", "/")


func debug_roll_stream_path() -> String:
	if _roll_player == null or _roll_player.stream == null:
		return ""
	return str(_roll_player.stream.resource_path).replace("\\", "/")


func debug_sfx_volume_db() -> float:
	return _sfx_player.volume_db if _sfx_player != null else -80.0


func _configure_from_pending_daily_roulette_spin() -> void:
	var state := _game_state()
	if state == null:
		_refresh_reward_rows_cache()
		return
	var launched_as_daily := false
	if state.has_method("consume_daily_roulette_scene_arm"):
		launched_as_daily = bool(state.call("consume_daily_roulette_scene_arm"))
	var payload := _pending_daily_roulette_payload_from_state(state)
	if not payload.is_empty():
		_apply_daily_roulette_payload(payload, true)
		return
	if launched_as_daily:
		_daily_roulette_spin_active = true
		_daily_roulette_completion_called = false
		return_scene_path = MAIN_MENU_IDA_SCENE_PATH
		use_offline_weighted_spin = false
		if state.has_method("get_daily_roulette_snapshot"):
			var snapshot := _daily_roulette_payload_from_variant(state.call("get_daily_roulette_snapshot"))
			var snapshot_reward_list := _reward_amounts_from_payload(snapshot)
			if not snapshot_reward_list.is_empty():
				reward_list = snapshot_reward_list
	_refresh_reward_rows_cache()


func _start_daily_roulette_spin_from_state() -> bool:
	var state := _game_state()
	if state == null or not state.has_method("start_daily_roulette_spin"):
		_show_daily_roulette_message_popup("DAILY ROULETTE", "Daily roulette is not available.")
		return false
	var result_variant: Variant = state.call("start_daily_roulette_spin")
	var result_data := result_variant as Dictionary if result_variant is Dictionary else {}
	if not _payload_bool(result_data, ["ok"], false):
		var message := _payload_string(result_data, ["body", "message"], "Daily roulette has already been used today.")
		_show_daily_roulette_message_popup("DAILY ROULETTE", message)
		return false
	var payload := _daily_roulette_payload_from_variant(result_data)
	if payload.is_empty():
		_show_daily_roulette_message_popup("DAILY ROULETTE", "Spin could not start.")
		return false
	_apply_daily_roulette_payload(payload, true)
	return true


func _pending_daily_roulette_payload_from_state(state: Node) -> Dictionary:
	for method_name in [
		"get_pending_story_boss_roulette_spin",
		"get_pending_roulette_spin",
		"get_pending_daily_roulette_spin",
		"get_pending_daily_roulette_payload",
		"get_pending_daily_roulette_spin_payload",
		"peek_pending_daily_roulette_spin",
		"peek_pending_daily_roulette_payload",
	]:
		if not state.has_method(method_name):
			continue
		var payload := _daily_roulette_payload_from_variant(state.call(method_name))
		if not payload.is_empty():
			return payload

	for property_name in [
		"pending_daily_roulette_spin",
		"pending_daily_roulette_payload",
		"pending_roulette_spin",
	]:
		var payload := _daily_roulette_payload_from_variant(state.get(property_name))
		if not payload.is_empty():
			return payload
	return {}


func _daily_roulette_payload_from_variant(value: Variant) -> Dictionary:
	if typeof(value) != TYPE_DICTIONARY:
		return {}
	var data := (value as Dictionary).duplicate(true)
	if _looks_like_daily_roulette_payload(data):
		return data
	for nested_key in ["payload", "spin", "config", "roulette", "story_boss_roulette", "story_boss_roulette_spin", "daily_roulette", "daily_roulette_spin"]:
		if not data.has(nested_key):
			continue
		var nested_payload := _daily_roulette_payload_from_variant(data.get(nested_key))
		if not nested_payload.is_empty():
			return nested_payload
	return {}


func _looks_like_daily_roulette_payload(payload: Dictionary) -> bool:
	for key in [
		"reward_number",
		"rewardNumber",
		"result_number",
		"reward_amount",
		"rewardAmount",
		"reward_list",
		"rewardList",
		"reward_amounts",
		"rewardListAmounts",
		"return_scene_path",
	]:
		if payload.has(key):
			return true
	return false


func _apply_daily_roulette_payload(payload: Dictionary, launched_as_daily: bool) -> void:
	if payload.is_empty():
		return
	_daily_roulette_payload = payload.duplicate(true)
	_daily_roulette_spin_active = launched_as_daily
	_daily_roulette_completion_called = false
	_roulette_allows_back = _payload_bool(payload, ["allow_back", "allowBack"], true)
	reward_number = clampi(_payload_int(payload, ["reward_number", "rewardNumber", "result_number", "resultNumber", "number"], reward_number), 1, REEL_RESULT_TABLE.size())
	reward_amount = maxi(0, _payload_int(payload, ["reward_amount", "rewardAmount", "amount", "reward_count", "rewardCount"], reward_amount))
	var payload_reward_list := _reward_amounts_from_payload(payload)
	if not payload_reward_list.is_empty():
		reward_list = payload_reward_list
	_refresh_reward_rows_cache()
	var payload_return_scene := _payload_string(payload, ["return_scene_path", "returnScenePath"], "").strip_edges()
	if payload_return_scene != "":
		return_scene_path = payload_return_scene
	elif launched_as_daily and return_scene_path.strip_edges() == "":
		return_scene_path = MAIN_MENU_IDA_SCENE_PATH
	use_offline_weighted_spin = false


func _payload_int(payload: Dictionary, keys: Array, fallback: int) -> int:
	for key_variant: Variant in keys:
		var key := str(key_variant)
		if payload.has(key):
			return int(payload.get(key))
	return fallback


func _payload_string(payload: Dictionary, keys: Array, fallback: String) -> String:
	for key_variant: Variant in keys:
		var key := str(key_variant)
		if payload.has(key):
			return str(payload.get(key))
	return fallback


func _payload_bool(payload: Dictionary, keys: Array, fallback: bool) -> bool:
	for key_variant: Variant in keys:
		var key := str(key_variant)
		if not payload.has(key):
			continue
		var value: Variant = payload.get(key)
		match typeof(value):
			TYPE_BOOL:
				return value
			TYPE_INT, TYPE_FLOAT:
				return int(value) != 0
			TYPE_STRING, TYPE_STRING_NAME:
				var lowered := str(value).strip_edges().to_lower()
				return lowered == "1" or lowered == "true" or lowered == "yes" or lowered == "on"
		return value != null
	return fallback


func _reward_amounts_from_payload(payload: Dictionary) -> PackedInt32Array:
	for key in ["reward_list", "rewardList", "reward_amounts", "rewardAmounts", "rewardListAmounts", "amounts"]:
		if payload.has(key):
			return _reward_amounts_from_variant(payload.get(key))
	return PackedInt32Array()


func _reward_amounts_from_variant(value: Variant) -> PackedInt32Array:
	var amounts := PackedInt32Array()
	if value is PackedInt32Array:
		return value
	if value is PackedInt64Array:
		for amount in value:
			amounts.append(maxi(0, int(amount)))
		return amounts
	if value is Array:
		for entry: Variant in value:
			amounts.append(_reward_amount_from_entry(entry))
		return amounts
	if value is Dictionary:
		var data := value as Dictionary
		for index in range(1, 15):
			if data.has(index):
				amounts.append(_reward_amount_from_entry(data.get(index)))
			elif data.has(str(index)):
				amounts.append(_reward_amount_from_entry(data.get(str(index))))
		return amounts
	return amounts


func _reward_amount_from_entry(entry: Variant) -> int:
	if entry is Dictionary:
		var data := entry as Dictionary
		return maxi(0, _payload_int(data, ["amount", "reward_amount", "rewardAmount", "count", "value"], 0))
	return maxi(0, int(entry))


func _game_state() -> Node:
	return get_node_or_null("/root/GameState")


func _load_frame_sets() -> void:
	_atlas_images["roulette"] = ROULETTE_ATLAS.get_image()
	_atlas_images["common"] = COMMON_ATLAS.get_image()
	_atlas_images["item_icon"] = ITEM_ICON_ATLAS.get_image()
	_atlas_images["join"] = JOIN_ATLAS.get_image()
	_frame_sets["roulette"] = ROULETTE_FRAMES
	_frame_sets["common"] = _read_frame_set(COMMON_FRAMES_PATH)
	_frame_sets["item_icon"] = _read_frame_set(ITEM_ICON_FRAMES_PATH)
	_frame_sets["join"] = _read_frame_set(JOIN_FRAMES_PATH)


func _read_frame_set(path: String) -> Dictionary:
	var raw_text := FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(raw_text)
	var result := {}
	if typeof(data) != TYPE_DICTIONARY:
		return result
	for entry: Variant in data.get("sprites", []):
		if typeof(entry) == TYPE_DICTIONARY:
			var sprite_name := str((entry as Dictionary).get("sprite_name", ""))
			if sprite_name != "":
				result[sprite_name] = entry
	return result


func _build_scene() -> void:
	_canvas = Control.new()
	_canvas.name = "Canvas"
	_canvas.size = VIEW_SIZE
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)

	var bg := TextureRect.new()
	bg.name = "MainBackground"
	bg.texture = BACKGROUND_TEXTURE
	bg.size = VIEW_SIZE
	bg.modulate = Color(0.125, 0.125, 0.125)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(bg)

	_machine_root = Control.new()
	_machine_root.name = "NativeMachine"
	_machine_root.size = VIEW_SIZE
	_machine_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_machine_root)

	_top_idle = _add_frame_centered(_machine_root, "roulette", "roulette_top_1.png", Vector2(320.0, 738.0), "TopIdle")
	_top_flash = _add_frame_centered(_machine_root, "roulette", "roulette_top_4.png", Vector2(320.0, 738.0), "TopFlash")
	_mid_root = _add_frame_centered(_machine_root, "roulette", "roulette_mid_1.png", Vector2(320.0, 578.0), "MidBody")
	_build_reels()
	_top_cover = _add_frame_centered(_machine_root, "roulette", "roulette_top_3.png", Vector2(320.0, 578.0), "MidCover")
	_lever = _add_frame_centered(_machine_root, "roulette", "roulette_mid_button.png", LEVER_BASE_COCOS, "Lever")
	_arrow = _add_frame_centered(_machine_root, "common", "notice_arrow.png", LEVER_BASE_COCOS + Vector2(0.0, 30.0), "LeverArrow")
	_build_lever_hit()
	_build_join_panel()
	_build_back_button()
	_build_audio()
	_overlay_root = Control.new()
	_overlay_root.name = "OverlayRoot"
	_overlay_root.size = VIEW_SIZE
	_overlay_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_overlay_root)
	_play_arrow_loop()
	_machine_action(0)


func _build_reels() -> void:
	_reel_animations.clear()
	_reel_stops.clear()
	var mid_size := _mid_root.size
	for index in range(3):
		var animation := _add_frame_local_centered(_mid_root, "roulette", "roulette_ani_%d.png" % [index + 1], REEL_LOCAL_COCOS[index], mid_size, "ReelAnim%d" % [index + 1])
		animation.visible = false
		_reel_animations.append(animation)
		var item_id := (randi() % 7) + 1
		var stop := _add_texture_centered(_mid_root, _reel_stop_texture_for_item_id(item_id), _cocos_local(mid_size, REEL_LOCAL_COCOS[index]), "ReelStop%d" % [index + 1])
		_reel_stops.append(stop)
		_stopped_item_ids[index] = item_id


func _build_lever_hit() -> void:
	_roulette_button = TextureButton.new()
	_roulette_button.name = "NativeLeverHitArea"
	_roulette_button.position = _cocos_center(LEVER_BASE_COCOS) - Vector2(62.0, 82.0)
	_roulette_button.size = Vector2(124.0, 164.0)
	_roulette_button.focus_mode = Control.FOCUS_NONE
	_roulette_button.mouse_filter = Control.MOUSE_FILTER_PASS
	_roulette_button.pressed.connect(start_spin)
	_machine_root.add_child(_roulette_button)


func _build_join_panel() -> void:
	var description := _add_frame_centered(_canvas, "join", "join_des.png", Vector2(160.0, 60.0), "JoinDescription")
	var character := _add_frame_centered(_canvas, "join", "join_ch.png", Vector2(40.0, 95.0), "JoinCharacter")

	_add_label(
		description,
		"Touch the lever to spin.",
		_cocos_local(description.size, Vector2(207.0, 35.0)),
		Vector2(220.0, 50.0),
		18,
		HORIZONTAL_ALIGNMENT_CENTER,
		VERTICAL_ALIGNMENT_CENTER,
		"MessageLabel"
	)

	_reward_list_button = _add_texture_button(
		description,
		"RewardListButton",
		_cocos_local(description.size, Vector2(description.size.x - 40.0, 85.0)),
		"button_blue.png",
		"button_blue_down.png",
		"button_blue_disable.png"
	)
	_reward_list_button.pressed.connect(_show_reward_list_popup)
	_add_label(
		description,
		"REWARD",
		_reward_list_button.position + _reward_list_button.size * 0.5,
		_reward_list_button.size,
		18,
		HORIZONTAL_ALIGNMENT_CENTER,
		VERTICAL_ALIGNMENT_CENTER,
		"RewardButtonLabel"
	)

	if auto_intro:
		description.position = _center_to_top_left(_cocos_center(Vector2(160.0, -240.0)), description.size)
		character.position = _center_to_top_left(_cocos_center(Vector2(-110.0, 95.0)), character.size)
		_intro_tween = create_tween()
		_intro_tween.set_parallel(true)
		_intro_tween.tween_property(description, "position", _center_to_top_left(_cocos_center(Vector2(160.0, 60.0)), description.size), 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_intro_tween.tween_property(character, "position", _center_to_top_left(_cocos_center(Vector2(40.0, 95.0)), character.size), 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _build_back_button() -> void:
	_back_button = _add_texture_button(
		_canvas,
		"BackButton",
		_cocos_center(Vector2(64.0, 1082.0)),
		"button_blue_small.png",
		"button_blue_small_down.png",
		"button_disable.png"
	)
	_back_button.size = Vector2(92.0, 42.0)
	_back_button.position = _center_to_top_left(_cocos_center(Vector2(64.0, 1082.0)), _back_button.size)
	_back_button.ignore_texture_size = true
	_back_button.stretch_mode = TextureButton.STRETCH_SCALE
	_back_button.pressed.connect(_handle_back_button_pressed)
	var back_label := _add_label(_canvas, "BACK", _back_button.position + _back_button.size * 0.5, _back_button.size, 15, HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER, "BackButtonLabel")
	if not _roulette_allows_back:
		_back_button.visible = false
		_back_button.disabled = true
		back_label.visible = false


func _handle_back_button_pressed() -> void:
	if _modal_open or _is_spinning:
		return
	_play_sfx(BACK_SOUND)
	_return_to_scene_without_claim()


func _return_to_scene_without_claim() -> void:
	var target_scene := _resolved_return_scene_path()
	if target_scene == "" or not ResourceLoader.exists(target_scene):
		target_scene = MAIN_MENU_IDA_SCENE_PATH
	var tree := get_tree()
	if tree == null:
		return
	var change_error := tree.change_scene_to_file(target_scene)
	if change_error != OK:
		push_warning("RouletteSpinScene could not go back to %s: %s" % [target_scene, error_string(change_error)])


func _build_audio() -> void:
	_roll_player = AudioStreamPlayer.new()
	_roll_player.name = "RouletteRollLoop"
	_roll_player.stream = ROLL_SOUND
	_roll_player.bus = "Master"
	_roll_player.finished.connect(_restart_roll_loop)
	add_child(_roll_player)
	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.name = "RouletteSfx"
	_sfx_player.bus = "Master"
	add_child(_sfx_player)
	_apply_audio_profile()


func _begin_lever_drag(screen_position: Vector2) -> void:
	if _is_spinning:
		return
	var base := _cocos_center(LEVER_BASE_COCOS)
	var lever_rect := Rect2(base - Vector2(70.0, 86.0), Vector2(140.0, 172.0))
	if not lever_rect.has_point(screen_position):
		return
	_drag_state = 1
	_drag_start_cocos_y = _godot_to_cocos(screen_position).y
	_lever_pull = 0.0


func _update_lever_drag(screen_position: Vector2) -> void:
	var current_cocos_y := _godot_to_cocos(screen_position).y
	_lever_pull = clampf(_drag_start_cocos_y - current_cocos_y, 0.0, LEVER_PULL_MAX)
	_update_lever_position()
	if _lever_pull >= LEVER_PULL_TRIGGER:
		_drag_state = 0
		start_spin()


func _end_lever_drag() -> void:
	if _drag_state == 1:
		_drag_state = 2
		_return_lever_to_rest()


func _return_lever_to_rest() -> void:
	var tween := create_tween()
	tween.tween_method(_set_lever_pull, _lever_pull, 0.0, 0.16)
	tween.finished.connect(func() -> void: _drag_state = 0)


func _set_lever_pull(value: float) -> void:
	_lever_pull = value
	_update_lever_position()


func _update_lever_position() -> void:
	var cocos_position := LEVER_BASE_COCOS - Vector2(0.0, _lever_pull)
	_lever.position = _center_to_top_left(_cocos_center(cocos_position), _lever.size)


func _start_spin_from_native_state() -> void:
	_is_spinning = true
	_stop_count = 0
	_lever_pull = 0.0
	_update_lever_position()
	_arrow.visible = false
	for index in range(3):
		_reel_frame_accum[index] = 0.0
		_reel_animations[index].visible = true
		_reel_stops[index].visible = false
	_play_roll_loop()
	_machine_action(0)
	call_deferred("_run_stop_sequence")


func _choose_offline_spin_reward() -> void:
	reward_number = _pick_weighted_reward_number()
	if reward_number <= offline_reward_amounts.size():
		reward_amount = maxi(0, int(offline_reward_amounts[reward_number - 1]))


func _pick_weighted_reward_number(normalized_roll: float = -1.0) -> int:
	var total_weight := 0.0
	for index in range(REEL_RESULT_TABLE.size()):
		var weight := 1.0
		if index < offline_spin_weights.size():
			weight = maxf(0.0, float(offline_spin_weights[index]))
		total_weight += weight
	if total_weight <= 0.0:
		return clampi(reward_number, 1, REEL_RESULT_TABLE.size())

	var roll := randf() * total_weight
	if normalized_roll >= 0.0:
		roll = clampf(normalized_roll, 0.0, 0.999999) * total_weight
	var running_weight := 0.0
	for index in range(REEL_RESULT_TABLE.size()):
		var weight := 1.0
		if index < offline_spin_weights.size():
			weight = maxf(0.0, float(offline_spin_weights[index]))
		if weight <= 0.0:
			continue
		running_weight += weight
		if roll < running_weight:
			return index + 1
	return REEL_RESULT_TABLE.size()


func _run_stop_sequence() -> void:
	for _index in range(6):
		await get_tree().create_timer(STOP_INTERVAL).timeout
		if not is_inside_tree() or not _is_spinning:
			return
		_make_bosang_step()


func _make_bosang_step() -> void:
	_stop_count += 1
	if _stop_count <= 3:
		var result_row := _resolve_result_row()
		var item_id := int(result_row[_stop_count - 1])
		_stopped_item_ids[_stop_count - 1] = item_id
		_set_reel_stop(_stop_count - 1, item_id)
		_play_sfx(STOP_SOUND)
		if _stop_count == 3:
			if _daily_result_is_win():
				_machine_action(1)
				_spawn_fireworks()
				_play_sfx(OK_SOUND)
			if _roll_player != null:
				_roll_player.stop()
	if _stop_count == 6:
		_is_spinning = false
		_stop_count = 0
		_arrow.visible = true
		_show_result_popup()


func _resolve_result_row() -> Array:
	var clamped_number := clampi(reward_number, 1, REEL_RESULT_TABLE.size())
	if _daily_result_is_win() and clamped_number > 7:
		return [7, 7, 7]
	var source_row: Array = REEL_RESULT_TABLE[clamped_number - 1]
	var row: Array = []
	for index in range(3):
		var marker := int(source_row[index])
		if marker == 9:
			var roll := randi() % 7
			var previous := int(source_row[maxi(0, index - 1)])
			if roll + 1 == previous:
				marker = 2 if roll == 0 else roll
			else:
				marker = roll + 1
		row.append(clampi(marker, 1, 7))
	return row


func _set_reel_stop(index: int, item_id: int) -> void:
	if index < 0 or index >= _reel_stops.size():
		return
	_reel_animations[index].visible = false
	var texture := _reel_stop_texture_for_item_id(item_id)
	_reel_stops[index].texture = texture
	_reel_stops[index].size = texture.get_size()
	_reel_stops[index].position = _center_to_top_left(_cocos_local(_mid_root.size, REEL_LOCAL_COCOS[index]), _reel_stops[index].size)
	_reel_stops[index].visible = true


func _reset_machine() -> void:
	_stop_count = 0
	_is_spinning = false
	_drag_state = 0
	_lever_pull = 0.0
	_update_lever_position()
	_arrow.visible = true
	for index in range(_reel_animations.size()):
		_reel_animations[index].visible = false
		_reel_stops[index].visible = true


func _machine_action(mode: int) -> void:
	if _blink_tween != null:
		_blink_tween.kill()
	var duration := 0.1 if mode == 1 else 0.5
	_top_idle.modulate.a = 1.0
	_top_flash.modulate.a = 0.0
	_blink_tween = create_tween()
	_blink_tween.set_loops()
	_blink_tween.tween_property(_top_flash, "modulate:a", 1.0, duration)
	_blink_tween.parallel().tween_property(_top_idle, "modulate:a", 0.0, duration)
	_blink_tween.tween_property(_top_flash, "modulate:a", 0.0, duration)
	_blink_tween.parallel().tween_property(_top_idle, "modulate:a", 1.0, duration)


func _play_arrow_loop() -> void:
	var tween := create_tween()
	tween.set_loops()
	var first := _center_to_top_left(_cocos_center(LEVER_BASE_COCOS + Vector2(0.0, 40.0)), _arrow.size)
	var second := _center_to_top_left(_cocos_center(LEVER_BASE_COCOS + Vector2(0.0, 60.0)), _arrow.size)
	tween.tween_property(_arrow, "position", first, 0.5)
	tween.tween_property(_arrow, "position", second, 0.5)


func _spawn_fireworks() -> void:
	for index in range(4):
		var burst := TextureRect.new()
		burst.name = "Firework%d" % [index + 1]
		burst.texture = load("res://ref/assets/fireworks_01.png") as Texture2D
		burst.size = Vector2(84.0, 84.0)
		burst.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		burst.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		burst.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var offset := Vector2(float((randi() % 100) - 30), float((randi() % 100) - 50))
		burst.position = _center_to_top_left(_cocos_center(Vector2(320.0, 568.0) + offset), burst.size)
		_machine_root.add_child(burst)
		var tween := create_tween()
		tween.tween_property(burst, "scale", Vector2(1.35, 1.35), 0.28)
		tween.parallel().tween_property(burst, "modulate:a", 0.0, 0.45)
		tween.finished.connect(burst.queue_free)


func _show_reward_list_popup() -> void:
	if _modal_open or _is_spinning:
		return
	_modal_open = true
	_clear_overlay()
	var popup := _build_popup("RewardListPopup")
	var popup_points := popup.size * 0.5
	_add_label(popup, "REWARD", _cocos_local(popup.size, _popup_point_to_display(Vector2(popup_points.x * 0.5, popup_points.y - 18.0))), Vector2(260.0, 34.0), 20, HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER, "RewardTitle")
	for row_index in range(DAILY_ROULETTE_REWARD_POPUP_ROWS):
		var reward_row := _reward_row_for_number(row_index + 1)
		var amount := _reward_row_amount_for_number(row_index + 1)
		var label := str(reward_row.get("label", "Reward %d" % [row_index + 1])).to_upper()
		var row_cocos := _popup_point_to_display(Vector2(150.0, popup_points.y - 32.0 - 17.0 * float(row_index)))
		_add_label(popup, "%d. %s = X %d" % [row_index + 1, label, amount], _cocos_local(popup.size, row_cocos), Vector2(430.0, 22.0), 14, HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_CENTER, "RewardRow%d" % [row_index + 1])
		var icon_position := _popup_point_to_display(Vector2(82.0, popup_points.y - 32.0 - 17.0 * float(row_index)))
		var icon := _add_texture_centered(popup, _reward_icon_texture_for_number(row_index + 1), _cocos_local(popup.size, icon_position), "RewardIcon%d" % [row_index + 1])
		_set_center_scale(icon, 0.32)
	_add_ok_button(popup, _close_overlay_only)


func _show_result_popup() -> void:
	_modal_open = true
	_result_visible = true
	_clear_overlay()
	var popup := _build_popup("ResultPopup")
	var popup_points := popup.size * 0.5
	var is_win := _daily_result_is_win()
	for index in range(3):
		var center := _popup_point_to_display(Vector2(49.0 + 70.0 * float(index), popup_points.y - 50.0))
		_add_frame_local_centered(popup, "roulette", "pop_box.png", center, popup.size, "ResultBox%d" % [index + 1])
		_add_texture_centered(popup, _reel_stop_texture_for_item_id(int(_stopped_item_ids[index])), _cocos_local(popup.size, center), "ResultReelItem%d" % [index + 1])

	if is_win:
		var reward_row := _active_reward_row()
		var reward_icon := _add_texture_centered(popup, _reward_icon_texture_for_row(reward_row, reward_number), _cocos_local(popup.size, _popup_point_to_display(Vector2(popup_points.x * 0.5 - 44.0, popup_points.y - 110.0))), "RewardIcon")
		_set_center_scale(reward_icon, 0.75)
		var reward_label := str(reward_row.get("label", "Reward")).strip_edges()
		var reward_display_amount := maxi(0, int(reward_row.get("amount", reward_amount)))
		_add_label(popup, reward_label.to_upper(), _cocos_local(popup.size, _popup_point_to_display(Vector2(popup_points.x * 0.5 + 24.0, popup_points.y - 118.0))), Vector2(172.0, 22.0), 14, HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER, "RewardName")
		_add_label(popup, "X %d" % [reward_display_amount], _cocos_local(popup.size, _popup_point_to_display(Vector2(popup_points.x * 0.5 + 24.0, popup_points.y - 96.0))), Vector2(172.0, 24.0), 14, HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER, "RewardAmount")
	else:
		var miss_icon := _add_frame_local_centered(popup, "roulette", "roulette_item_7.png", _popup_point_to_display(Vector2(popup_points.x * 0.5 - 20.0, popup_points.y - 110.0)), popup.size, "MissIcon")
		_set_center_scale(miss_icon, 0.62)
		miss_icon.modulate = Color(0.62, 0.62, 0.62, 0.86)
		_add_label(popup, "NO PRIZE", _cocos_local(popup.size, _popup_point_to_display(Vector2(popup_points.x * 0.5 + 28.0, popup_points.y - 108.0))), Vector2(170.0, 28.0), 15, HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER, "RewardAmount")
	_add_label(popup, "RESULT" if is_win else "MISS", _cocos_local(popup.size, _popup_point_to_display(Vector2(popup_points.x * 0.5, popup_points.y - 143.0))), Vector2(260.0, 24.0), 14, HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER, "ResultLabel")
	_add_ok_button(popup, _close_result_popup)


func _show_daily_roulette_message_popup(title: String, body: String) -> void:
	_modal_open = true
	_clear_overlay()
	var popup := _build_popup("DailyRouletteMessagePopup")
	var popup_points := popup.size * 0.5
	_add_label(popup, title, _cocos_local(popup.size, _popup_point_to_display(Vector2(popup_points.x * 0.5, popup_points.y - 140.0))), Vector2(300.0, 28.0), 16, HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER, "MessageTitle")
	_add_label(popup, body, _cocos_local(popup.size, _popup_point_to_display(Vector2(popup_points.x * 0.5, popup_points.y - 88.0))), Vector2(360.0, 64.0), 14, HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER, "MessageBody")
	_add_ok_button(popup, _close_overlay_only)


func _daily_result_is_win() -> bool:
	if _daily_roulette_payload.has("is_win") or _daily_roulette_payload.has("isWin"):
		return _payload_bool(_daily_roulette_payload, ["is_win", "isWin"], false)
	if _daily_roulette_spin_active:
		return reward_number >= 1 and reward_number <= DAILY_ROULETTE_WIN_COUNT
	return reward_number >= 1 and reward_number <= 7


func _build_popup(node_name: String) -> Control:
	var shade := ColorRect.new()
	shade.name = "BlackBox"
	shade.size = VIEW_SIZE
	shade.color = Color(0.0, 0.0, 0.0, 0.64)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay_root.add_child(shade)

	var popup_texture := load(POPUP_TEXTURE_PATH) as Texture2D
	var popup := TextureRect.new()
	popup.name = node_name
	popup.texture = popup_texture
	popup.size = popup_texture.get_size()
	popup.position = _center_to_top_left(_cocos_center(Vector2(320.0, 568.0)), popup.size)
	popup.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	popup.stretch_mode = TextureRect.STRETCH_SCALE
	popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_root.add_child(popup)
	return popup


func _add_ok_button(parent: Control, callback: Callable) -> void:
	var button := _add_texture_button(
		parent,
		"OkButton",
		_cocos_local(parent.size, Vector2(parent.size.x * 0.5, 50.0)),
		"button_blue.png",
		"button_blue_down.png",
		"button_blue_disable.png"
	)
	button.pressed.connect(callback)
	_add_label(parent, "OK", button.position + button.size * 0.5, button.size, 20, HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER, "OkLabel")


func _close_overlay_only() -> void:
	_modal_open = false
	_clear_overlay()


func _close_result_popup() -> void:
	_modal_open = false
	_result_visible = false
	_clear_overlay()
	if _daily_roulette_spin_active:
		_complete_daily_roulette_spin_and_return()
		return
	_reset_machine()
	_machine_action(0)


func _complete_daily_roulette_spin_and_return() -> void:
	if _daily_roulette_completion_called:
		return
	_daily_roulette_completion_called = true
	var state := _game_state()
	var complete_method := "complete_story_boss_roulette_spin" if _payload_string(_daily_roulette_payload, ["roulette_source", "rouletteSource"], "daily").strip_edges().to_lower() == "story_boss" else "complete_daily_roulette_spin"
	if state != null and state.has_method(complete_method):
		var result: Variant = state.call(complete_method)
		var result_payload := _daily_roulette_payload_from_variant(result)
		var result_return_scene := _payload_string(result_payload, ["return_scene_path", "returnScenePath"], "").strip_edges()
		if result_return_scene != "":
			return_scene_path = result_return_scene
	call_deferred("_return_from_daily_roulette_spin")


func _return_from_daily_roulette_spin() -> void:
	var target_scene := _resolved_return_scene_path()
	if target_scene == "" or not ResourceLoader.exists(target_scene):
		target_scene = MAIN_MENU_IDA_SCENE_PATH
	var tree := get_tree()
	if tree == null:
		return
	var change_error := tree.change_scene_to_file(target_scene)
	if change_error != OK:
		push_warning("RouletteSpinScene could not return to %s: %s" % [target_scene, error_string(change_error)])
		_daily_roulette_spin_active = false
		_reset_machine()
		_machine_action(0)


func _resolved_return_scene_path() -> String:
	var target_scene := return_scene_path.strip_edges()
	if target_scene == "":
		target_scene = MAIN_MENU_IDA_SCENE_PATH if _daily_roulette_spin_active else ""
	return target_scene


func _clear_overlay() -> void:
	if _overlay_root == null:
		return
	for child in _overlay_root.get_children():
		child.queue_free()


func _roulette_item_id_for_reward_number(number: int) -> int:
	if number > 7:
		return 7
	return clampi(number, 1, 7)


func _reward_row_amount_for_number(number: int) -> int:
	var row := _reward_row_for_number(number)
	if not row.is_empty():
		return maxi(0, int(row.get("amount", 0)))
	return int(reward_list[number - 1]) if number >= 1 and number <= reward_list.size() else 0


func _reward_row_for_number(number: int) -> Dictionary:
	if number < 1:
		return {}
	var rows := _reward_rows_for_display()
	if number > rows.size():
		return {}
	var row_variant: Variant = rows[number - 1]
	return row_variant.duplicate(true) if row_variant is Dictionary else {}


func _active_reward_row() -> Dictionary:
	var row := _reward_row_for_number(reward_number)
	var grant: Variant = _daily_roulette_payload.get("reward_grant", {})
	if grant is Dictionary and not (grant as Dictionary).is_empty():
		var grant_row := (grant as Dictionary).duplicate(true)
		for key: String in ["label", "amount", "icon_frame_set", "icon_frame_name", "profile_key"]:
			if grant_row.has(key):
				row[key] = grant_row.get(key)
	if row.is_empty():
		row = {
			"label": "Reward",
			"amount": reward_amount,
			"icon_frame_set": "",
			"icon_frame_name": "",
		}
	if int(row.get("amount", 0)) <= 0:
		row["amount"] = reward_amount
	return row


func _reward_rows_for_display() -> Array:
	if not _reward_rows_cache.is_empty():
		var cached: Array = []
		for row_variant: Variant in _reward_rows_cache:
			if row_variant is Dictionary:
				cached.append((row_variant as Dictionary).duplicate(true))
		if not cached.is_empty():
			return cached
	var fallback: Array = []
	for row_variant: Variant in FALLBACK_REWARD_ROWS:
		if row_variant is Dictionary:
			fallback.append((row_variant as Dictionary).duplicate(true))
	return fallback


func _refresh_reward_rows_cache() -> void:
	_reward_rows_cache.clear()
	var rows := _reward_rows_from_payload(_daily_roulette_payload)
	if rows.is_empty():
		var state := _game_state()
		if state != null and state.has_method("get_daily_roulette_snapshot"):
			rows = _reward_rows_from_payload(_daily_roulette_payload_from_variant(state.call("get_daily_roulette_snapshot")))
	if rows.is_empty():
		for row_variant: Variant in FALLBACK_REWARD_ROWS:
			if row_variant is Dictionary:
				_reward_rows_cache.append((row_variant as Dictionary).duplicate(true))
		return
	_reward_rows_cache = rows


func _reward_rows_from_payload(payload: Dictionary) -> Array:
	if payload.is_empty():
		return []
	for key_variant: Variant in ["reward_rows", "rewardRows", "reward_preview", "rewardPreview", "rewards", "reward_table"]:
		var key := str(key_variant)
		if not payload.has(key):
			continue
		var rows := _reward_rows_from_variant(payload.get(key))
		if not rows.is_empty():
			return rows
	return []


func _reward_rows_from_variant(value: Variant) -> Array:
	var rows: Array = []
	if value is not Array:
		return rows
	for row_variant: Variant in value:
		if row_variant is Dictionary:
			rows.append((row_variant as Dictionary).duplicate(true))
	return rows


func _reward_icon_texture_for_number(number: int) -> Texture2D:
	return _reward_icon_texture_for_row(_reward_row_for_number(number), number)


func _reward_icon_texture_for_row(row: Dictionary, number: int) -> Texture2D:
	var frame_set := str(row.get("icon_frame_set", "")).strip_edges()
	var frame_name := str(row.get("icon_frame_name", "")).strip_edges()
	if frame_set != "" and frame_name != "":
		var texture := _frame_texture(frame_set, frame_name)
		if texture != _blank_texture:
			return texture
	return _frame_texture("roulette", "roulette_item_%d.png" % [_roulette_item_id_for_reward_number(number)])


func _reel_stop_texture_for_item_id(item_id: int) -> Texture2D:
	var clamped_item_id := clampi(item_id, 1, 7)
	var reward_texture := _reward_icon_texture_for_number(clamped_item_id)
	if reward_texture != _blank_texture:
		return reward_texture
	return _frame_texture("roulette", "roulette_item_%d.png" % [clamped_item_id])


func _restart_roll_loop() -> void:
	if _is_spinning:
		_play_roll_loop()


func _play_sfx(stream: AudioStream) -> void:
	if _sfx_player == null:
		return
	_sfx_player.stop()
	if stream == null or not _sound_enabled():
		return
	_sfx_player.stream = stream
	_sfx_player.volume_db = _sound_volume_db()
	_sfx_player.pitch_scale = 1.0
	_sfx_player.bus = "Master"
	_sfx_player.play()


func _play_roll_loop() -> void:
	if _roll_player == null:
		return
	_roll_player.stop()
	if not _sound_enabled():
		return
	_roll_player.stream = ROLL_SOUND
	_roll_player.volume_db = _sound_volume_db()
	_roll_player.bus = "Master"
	_roll_player.play()


func _apply_audio_profile() -> void:
	if _roll_player != null:
		_roll_player.bus = "Master"
		_roll_player.volume_db = _sound_volume_db()
		if not _sound_enabled():
			_roll_player.stop()
	if _sfx_player != null:
		_sfx_player.bus = "Master"
		_sfx_player.volume_db = _sound_volume_db()
		if not _sound_enabled():
			_sfx_player.stop()


func _sound_enabled() -> bool:
	var state := _game_state()
	if state != null and state.has_method("is_sound_enabled"):
		return bool(state.call("is_sound_enabled"))
	var profile := _profile_snapshot_from_state()
	return _safe_bool(profile.get("sound_enabled", true), true)


func _sound_volume_db(max_db: float = 0.0) -> float:
	if not _sound_enabled():
		return -80.0
	var state := _game_state()
	if state != null and state.has_method("get_sound_volume_db"):
		return float(state.call("get_sound_volume_db", max_db))
	var profile := _profile_snapshot_from_state()
	return _profile_volume_to_db(float(profile.get("sound_volume", 1.0)), max_db)


func _profile_snapshot_from_state() -> Dictionary:
	var state := _game_state()
	if state == null:
		return {}
	if state.has_method("get_player_profile_snapshot"):
		var snapshot: Variant = state.call("get_player_profile_snapshot")
		return snapshot if snapshot is Dictionary else {}
	var profile: Variant = state.get("player_profile")
	return profile if profile is Dictionary else {}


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


func _add_frame_centered(parent: Control, frame_set: String, sprite_name: String, cocos_center: Vector2, node_name: String) -> TextureRect:
	return _add_texture_centered(parent, _frame_texture(frame_set, sprite_name), _cocos_center(cocos_center), node_name)


func _add_frame_local_centered(parent: Control, frame_set: String, sprite_name: String, local_cocos_center: Vector2, parent_size: Vector2, node_name: String) -> TextureRect:
	return _add_texture_centered(parent, _frame_texture(frame_set, sprite_name), _cocos_local(parent_size, local_cocos_center), node_name)


func _add_texture_centered(parent: Control, texture: Texture2D, center_position: Vector2, node_name: String) -> TextureRect:
	var rect := TextureRect.new()
	rect.name = node_name
	rect.texture = texture
	rect.size = texture.get_size()
	rect.position = _center_to_top_left(center_position, rect.size)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	return rect


func _add_texture_button(parent: Control, node_name: String, center_position: Vector2, normal_name: String, pressed_name: String, disabled_name: String) -> TextureButton:
	var button := TextureButton.new()
	button.name = node_name
	button.texture_normal = _frame_texture("common", normal_name)
	button.texture_pressed = _frame_texture("common", pressed_name)
	button.texture_disabled = _frame_texture("common", disabled_name)
	button.size = button.texture_normal.get_size()
	button.position = _center_to_top_left(center_position, button.size)
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(button)
	return button


func _add_label(parent: Control, text: String, center_position: Vector2, label_size: Vector2, font_size: int, h_align: HorizontalAlignment, v_align: VerticalAlignment, node_name: String) -> Label:
	var label := Label.new()
	label.name = node_name
	label.text = text
	label.size = label_size
	label.position = _center_to_top_left(center_position, label_size)
	label.horizontal_alignment = h_align
	label.vertical_alignment = v_align
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font", DISPLAY_FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", LABEL_COLOR)
	label.add_theme_color_override("font_shadow_color", LABEL_SHADOW)
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _set_center_scale(node: Control, scale_value: float) -> void:
	node.pivot_offset = node.size * 0.5
	node.scale = Vector2(scale_value, scale_value)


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


func _cocos_center(cocos_position: Vector2) -> Vector2:
	return Vector2(cocos_position.x, VIEW_SIZE.y - cocos_position.y)


func _godot_to_cocos(godot_position: Vector2) -> Vector2:
	return Vector2(godot_position.x, VIEW_SIZE.y - godot_position.y)


func _cocos_local(parent_size: Vector2, local_cocos_position: Vector2) -> Vector2:
	return Vector2(local_cocos_position.x, parent_size.y - local_cocos_position.y)


func _popup_point_to_display(point_position: Vector2) -> Vector2:
	return point_position * 2.0


func _center_to_top_left(center_position: Vector2, node_size: Vector2) -> Vector2:
	return center_position - node_size * 0.5
