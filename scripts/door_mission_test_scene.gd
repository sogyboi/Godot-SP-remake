extends Control

const BATTLE_TEMPLATE_SCENE := preload("res://scenes/battlescene.tscn")
const VIEW_SIZE := Vector2(640.0, 1136.0)
const GAME_MODE_DOOR := 6
const GAME_MODE_FEVER_BOSS := 7
const GIMMICK_LOCK := 1
const GIMMICK_DOOR := 32
const DEVIL_TIMED_IDS := [4, 5]
const STATE_ACTIVE := 5
const STATE_DOOR_OPEN := 24
const STATE_CLEAR := 31
const STATE_FAIL := 33
const MIN_CHAIN_LENGTH := 3
const MAX_SPECIAL_WAVES := 8
const DOOR_CLOSE_HITS := 3
const TURN_LIMIT := 7
const BOARD_PICK_RADIUS := 52.0
const BOARD_ADJACENT_DISTANCE := 112.0
const BOARD_TILE_HALF_EXTENT := Vector2(43.5, 43.5)
const BOARD_ART_SHIFT := Vector2.ZERO
const BOARD_GRID_POSITION := Vector2(320.0, 867.00006)
const BOARD_GRID_TEMPLATE_NODE := "Board/battle Grid background"
const BOARD_PLACEHOLDER_NODE := "Board/PLaceholder battle tiles"
const EDITOR_HANDLE_ROOT := "EditorPreview"
const DEFAULT_DOOR_LEFT_POSITION := Vector2(188.0, 370.0)
const DEFAULT_DOOR_RIGHT_POSITION := Vector2(452.0, 370.0)
const DEFAULT_DOOR_LEFT_COLUMN_POSITION := Vector2(148.0, 376.0)
const DEFAULT_DOOR_RIGHT_COLUMN_POSITION := Vector2(492.0, 376.0)
const DEFAULT_DOOR_OPEN_EFFECT_POSITION := Vector2(320.0, 370.0)
const DEFAULT_DOOR_ORB_CENTER := Vector2(320.0, 402.0)
const TOP_BAR_SIZE := Vector2(534.0, 124.0)
const DEFAULT_TOP_BAR_POSITION := Vector2(53.0, -4.0)
const DEFAULT_TOP_BAR_CENTER := DEFAULT_TOP_BAR_POSITION + TOP_BAR_SIZE * 0.5
const DEFAULT_PAUSE_POSITION := Vector2(616.0, 18.0)
const DEFAULT_TARGET_ICON_POSITIONS := [
	Vector2(185.0, 47.0),
	Vector2(273.0, 47.0),
	Vector2(361.0, 47.0),
	Vector2(449.0, 47.0),
]
const PAUSE_TEMPLATE_NODE := "top right battle pause button"
const TILE_RED := "red"
const TILE_BLUE := "blue"
const TILE_GREEN := "green"
const TILE_YELLOW := "yellow"
const TILE_RAINBOW := "rainbow"
const TILE_SWORD := "sword"
const TILE_DOUBLE_SWORD := "double_sword"
const TILE_POTION := "potion"
const TILE_POTION_ADVANCED := "potion_advanced"
const TILE_BOMB := "bomb"
const TILE_DYNAMITE := "dynamite"
const TILE_ARROW := "arrow"
const TILE_TRIPLE_ARROW := "triple_arrow"
const TILE_CANNON := "cannon"
const TILE_SKULL := "skull"
const TILE_BUBBLE := "bubble"
const TILE_IGNITION := "ignition"
const TILE_CHAIN_LOCK := "chain_lock"
const BASIC_TILE_KINDS := [TILE_RED, TILE_BLUE, TILE_GREEN, TILE_YELLOW]
const LINKABLE_SPECIAL_KINDS := [TILE_RAINBOW, TILE_SWORD, TILE_DOUBLE_SWORD, TILE_POTION, TILE_POTION_ADVANCED, TILE_BOMB, TILE_DYNAMITE, TILE_ARROW, TILE_TRIPLE_ARROW]
const BATTLE_NODE_BY_KIND := {
	TILE_RED: "Templates/Red warrior Tile",
	TILE_BLUE: "Templates/Blue mage tile",
	TILE_GREEN: "Templates/Green Arrow tile",
	TILE_YELLOW: "Templates/yellow dagger tile",
	TILE_RAINBOW: "Templates/Rainbow tile",
	TILE_SWORD: "Templates/ST special tile sword",
	TILE_DOUBLE_SWORD: "Templates/ST special tile double sword",
	TILE_POTION: "Templates/ST special tile Potion",
	TILE_BOMB: "Templates/ST special tile Bomb",
	TILE_ARROW: "Templates/ST special tile BOW",
	TILE_TRIPLE_ARROW: "Templates/ST special tile 12shot BOW",
}
const BATTLE_GLOW_NODE_BY_KIND := {
	TILE_RED: "Templates/Red warrior Tile outline glow",
	TILE_BLUE: "Templates/blue mage tile outline glow",
	TILE_GREEN: "Templates/Green arrow tile outline glow",
	TILE_YELLOW: "Templates/Yellow dagger OUTlineglow",
	TILE_RAINBOW: "Templates/special block tile outline glow",
	TILE_SWORD: "Templates/special block tile outline glow",
	TILE_DOUBLE_SWORD: "Templates/special block tile outline glow",
	TILE_POTION: "Templates/special block tile outline glow",
	TILE_POTION_ADVANCED: "Templates/special block tile outline glow",
	TILE_BOMB: "Templates/special block tile outline glow",
	TILE_DYNAMITE: "Templates/special block tile outline glow",
	TILE_ARROW: "Templates/special block tile outline glow",
	TILE_TRIPLE_ARROW: "Templates/special block tile outline glow",
}
const BATTLE_SELECTED_NODE_BY_KIND := {
	TILE_SWORD: "Templates/ST special tile sword selected",
	TILE_DOUBLE_SWORD: "Templates/ST special tile double sword Selected",
	TILE_POTION: "Templates/ST special tile Potion selected",
	TILE_BOMB: "Templates/ST special tile Bomb selected",
	TILE_ARROW: "Templates/ST special tile BOW selected",
	TILE_TRIPLE_ARROW: "Templates/ST special tile 12shot BOWa seleceted",
}
const BATTLE_ACTIVATED_NODE_BY_KIND := {
	TILE_SWORD: "Templates/ST special tile sword activate",
	TILE_DOUBLE_SWORD: "Templates/ST special tile double sword activated",
	TILE_POTION: "Templates/ST special tile Potion activated",
	TILE_BOMB: "Templates/ST special tile Bomb activated",
	TILE_ARROW: "Templates/ST special tile BOW acivated",
	TILE_TRIPLE_ARROW: "Templates/ST special tile 12shot BOWa acivated",
}
const BLOCK_TYPE_TEMPLATE_SCENE := preload("res://block_type.tscn")
const BLOCK_TYPE_NODE_BY_KIND := {
	TILE_DYNAMITE: "Dynamite",
	TILE_POTION_ADVANCED: "upgraded health bottle2/upgraded health bottle",
}
const BLOCK_TYPE_SELECTED_NODE_BY_KIND := {
	TILE_DYNAMITE: "Dynamite activated",
	TILE_POTION_ADVANCED: "upgraded health bottle2/upgraded health bottle highlighted",
}
const BLOCK_TYPE_ACTIVATED_NODE_BY_KIND := {
	TILE_DYNAMITE: "Dynamite activated",
	TILE_POTION_ADVANCED: "upgraded health bottle2/upgraded health bottle  activated",
}
const BOARD_TEMPLATE_POSITIONS := [
	Vector2(59.0, 681.0),
	Vector2(59.0, 783.0),
	Vector2(59.5, 882.5),
	Vector2(59.5, 984.5),
	Vector2(146.5, 732.5),
	Vector2(146.5, 834.5),
	Vector2(147.0, 934.0),
	Vector2(147.0, 1036.0),
	Vector2(320.5, 732.5),
	Vector2(320.5, 834.5),
	Vector2(321.0, 934.0),
	Vector2(321.0, 1036.0),
	Vector2(494.5, 732.5),
	Vector2(494.5, 834.5),
	Vector2(495.0, 934.0),
	Vector2(495.0, 1036.0),
	Vector2(60.0, 1085.0),
	Vector2(232.5, 681.5),
	Vector2(232.5, 783.5),
	Vector2(233.0, 883.0),
	Vector2(233.0, 985.0),
	Vector2(233.5, 1085.5),
	Vector2(407.5, 681.5),
	Vector2(407.5, 783.5),
	Vector2(408.0, 883.0),
	Vector2(408.0, 985.0),
	Vector2(408.5, 1085.5),
	Vector2(581.0, 682.0),
	Vector2(581.0, 784.0),
	Vector2(581.5, 883.5),
	Vector2(581.5, 985.5),
	Vector2(582.0, 1086.0),
]
const BOARD_KIND_SEQUENCE := [
	TILE_RED, TILE_YELLOW, TILE_RED, TILE_YELLOW,
	TILE_RED, TILE_BLUE, TILE_RED, TILE_RED,
	TILE_YELLOW, TILE_YELLOW, TILE_GREEN, TILE_GREEN,
	TILE_YELLOW, TILE_YELLOW, TILE_RED, TILE_GREEN,
	TILE_YELLOW, TILE_GREEN, TILE_BLUE, TILE_YELLOW, TILE_GREEN, TILE_GREEN,
	TILE_YELLOW, TILE_YELLOW, TILE_GREEN, TILE_YELLOW, TILE_RED,
	TILE_RED, TILE_BLUE, TILE_BLUE, TILE_BLUE, TILE_BLUE,
]
const BOARD_COLUMNS := [
	[0, 1, 2, 3, 16],
	[4, 5, 6, 7],
	[17, 18, 19, 20, 21],
	[8, 9, 10, 11],
	[22, 23, 24, 25, 26],
	[12, 13, 14, 15],
	[27, 28, 29, 30, 31],
]
const DEFAULT_BOARD_SPECIAL_TILES := {
	5: TILE_BOMB,
	20: TILE_ARROW,
}
const REFILL_KIND_SEQUENCE := [
	TILE_RED, TILE_BLUE, TILE_GREEN, TILE_YELLOW,
	TILE_RED, TILE_GREEN, TILE_BLUE, TILE_YELLOW,
	TILE_RAINBOW, TILE_RED, TILE_BOMB, TILE_YELLOW,
	TILE_GREEN, TILE_ARROW, TILE_BLUE, TILE_YELLOW,
]
const DEFAULT_BOARD_DOOR_SLOTS := [15]
const DEFAULT_TARGET_OBJECTIVE_DATA := [
	{"target_type": 1, "initial_count": 7},
	{"target_type": 2, "initial_count": 7},
	{"target_type": 3, "initial_count": 7},
	{"target_type": 4, "initial_count": 7},
]
const TARGET_KIND_BY_ID := {
	1: TILE_RED,
	2: TILE_BLUE,
	3: TILE_GREEN,
	4: TILE_YELLOW,
	5: TILE_SWORD,
	6: TILE_POTION,
	7: TILE_BOMB,
	8: TILE_ARROW,
	9: TILE_DOUBLE_SWORD,
	10: TILE_POTION_ADVANCED,
	11: TILE_DYNAMITE,
	12: TILE_TRIPLE_ARROW,
	13: TILE_CHAIN_LOCK,
	14: TILE_CANNON,
	15: TILE_SKULL,
	16: TILE_BUBBLE,
	17: TILE_IGNITION,
}
const TARGET_ID_BY_KIND := {
	TILE_RED: 1,
	TILE_BLUE: 2,
	TILE_GREEN: 3,
	TILE_YELLOW: 4,
	TILE_SWORD: 5,
	TILE_POTION: 6,
	TILE_BOMB: 7,
	TILE_ARROW: 8,
	TILE_DOUBLE_SWORD: 9,
	TILE_POTION_ADVANCED: 10,
	TILE_DYNAMITE: 11,
	TILE_TRIPLE_ARROW: 12,
}
const BLOCK_FRAME_BY_KIND := {
	TILE_RED: "block_red.png",
	TILE_BLUE: "block_blue.png",
	TILE_GREEN: "block_green.png",
	TILE_YELLOW: "block_yellow.png",
	TILE_RAINBOW: "block_rainbow.png",
	TILE_SWORD: "block_sword.png",
	TILE_POTION: "block_potion.png",
	TILE_BOMB: "block_bomb.png",
	TILE_ARROW: "block_arrow.png",
	TILE_CANNON: "block_canon_base.png",
	TILE_SKULL: "block_skull.png",
	TILE_BUBBLE: "block_bubble.png",
	TILE_IGNITION: "block_ignition0.png",
}
const FRAME_TEXTURES := {
	"questrenewal": preload("res://ref/assets/medium/questrenewal.png"),
	"number": preload("res://ref/assets/medium/number.png"),
	"reward": preload("res://ref/assets/medium/reward.png"),
}
const FRAME_JSON_PATHS := {
	"questrenewal": "res://ref/assets/medium/questrenewal_parsed.json",
	"number": "res://ref/assets/medium/number_parsed.json",
	"reward": "res://ref/assets/medium/reward_parsed.json",
	"block": "res://ref/assets/block_reconstructed_parsed.json",
}
const BLOCK_SOURCE_TEXTURES := {
	"block_0.png": preload("res://ref/sprites/block.png"),
	"block_1.png": preload("res://ref/sprites/block.png"),
	"block_2.png": preload("res://ref/sprites/block2.png"),
	"fx_block_0.png": preload("res://ref/sprites/block.png"),
	"fx_block_1.png": preload("res://ref/sprites/block2.png"),
	"fx_attack_2.png": preload("res://ref/sprites/block2.png"),
}
const DOOR_TEXTURE := preload("res://ref/assets/medium/quest_opendoor.png")
const DOOR_COLUMN_TEXTURE := preload("res://ref/assets/medium/quest_opendoor_column.png")
const DOOR_OPEN_EFFECT_TEXTURE := preload("res://ref/assets/medium/quest_opendoor_effect.png")
const DOOR_GIMMICK_TEXTURE := preload("res://ref/assets/og_gimmick_crops/door_gray.png")
const TARGET_CHAIN_IMAGE_PATH := "res://ref/assets/door_mission_target_chain.png"
const SPECIAL_TILE_NORMAL_TARGET_SIZE := 64.0
const SPECIAL_TILE_SELECTED_TARGET_SIZE := 66.0
const SPECIAL_TILE_ACTIVATED_TARGET_SIZE := 68.0
const BOMB_EFFECT_ANIMATION_SPEED := 14.4
const BOMB_EFFECT_BASE_SCALE := Vector2.ONE
const BOMB_EFFECT_MAX_SCALE := Vector2(2.0, 2.0)
const BOMB_EFFECT_GROWTH_START_FRAME := 3
const BOMB_EFFECT_FINAL_HOLD_FRAMES := 2
const BOMB_EFFECT_PRIMARY_SHEET := preload("res://ref/sprites/block2.png")
const BOMB_EFFECT_SECONDARY_SHEET := preload("res://ref/sprites/block.png")
const ARROW_EFFECT_SHEET := preload("res://ref/sprites/skilleffect_9.png")
const BOARD_CLEAR_SETTLE_SECONDS := 0.18
const BOARD_REFILL_SETTLE_SECONDS := 0.34
const BOMB_EFFECT_SETTLE_SECONDS := 0.86
const ARROW_EFFECT_SETTLE_SECONDS := 0.52
const RAINBOW_EFFECT_SETTLE_SECONDS := 0.52
const DOOR_TURN_WINDUP_SECONDS := 0.24
const DOOR_TURN_HOLD_SECONDS := 0.26
const DOOR_TURN_SETTLE_SECONDS := 0.32
const SOUND_TARGET := preload("res://ref/sfx/target_on.mp3")
const SOUND_LINK_START := preload("res://ref/sfx/block_tap.mp3")
const SOUND_TILE_BREAK := preload("res://ref/sfx/block_break.mp3")
const SOUND_TILE_FALL := preload("res://ref/sfx/sb_falldown.mp3")
const SOUND_BOMB := preload("res://ref/sfx/bomb.mp3")
const SOUND_ARROW := preload("res://ref/sfx/bow.mp3")
const SOUND_DOOR_TURN := preload("res://ref/sfx/battle_turn_enemy.mp3")
const SOUND_OPEN := preload("res://ref/sfx/ss_btn_02.mp3")
const SOUND_CRASH := preload("res://ref/sfx/chest_open_2_1.mp3")

var debug_fast_mode := false
var intro_spawn_enabled := true

var _canvas: Control
var _input_catcher: Control
var _door_layer: Node2D
var _board_layer: Control
var _effects_layer: Control
var _link_line: Line2D
var _status_label: Label
var _state_label: Label
var _timer_strip: Label
var _door_left: Sprite2D
var _door_right: Sprite2D
var _door_left_column: Sprite2D
var _door_right_column: Sprite2D
var _door_bead: TextureRect
var _door_center_effect: TextureRect
var _door_open_effect: Sprite2D
var _door_orb_center := Vector2.ZERO
var _target_icons: Array[Sprite2D] = []
var _target_icon_positions: Array[Vector2] = []
var _count_strips: Array[Label] = []
var _check_marks: Array[TextureRect] = []
var _slot_nodes: Array[Control] = []
var _slot_tiles: Array[Dictionary] = []
var _slot_positions: Array[Vector2] = []
var _board_template_positions: Array[Vector2] = []
var _board_columns: Array[Array] = []
var _selection: Array[int] = []
var _selection_decorated_slots: Array[int] = []
var _objectives: Array[Dictionary] = []
var _initial_door_slots: Array[int] = []
var _active_touch_index := -1
var _turn_remaining := TURN_LIMIT
var _turn_limit := TURN_LIMIT
var _state_code := STATE_ACTIVE
var _state_history: Array[int] = []
var _input_enabled := true
var _door_opened := false
var _failed := false
var _clear_reached := false
var _refill_index := 0
var _configured_game_mode := GAME_MODE_DOOR
var _configured_objective_data: Array[Dictionary] = []
var _configured_door_slots: Array[int] = []
var _mission_payload: Dictionary = {}
var _last_destroyed_slots: Array[int] = []
var _last_refill_slots: Array[int] = []
var _last_special_triggers: Array[Dictionary] = []
var _resolution_in_progress := false
var _door_turn_in_progress := false
var _pending_resolution_wait_seconds := 0.0
var _active_resolution_wait_seconds := 0.0
var _board_resolution_phase := ""
var _audio_target: AudioStreamPlayer
var _audio_link: AudioStreamPlayer
var _audio_break: AudioStreamPlayer
var _audio_fall: AudioStreamPlayer
var _audio_bomb: AudioStreamPlayer
var _audio_arrow: AudioStreamPlayer
var _audio_door_turn: AudioStreamPlayer
var _audio_open: AudioStreamPlayer
var _audio_crash: AudioStreamPlayer
var _door_idle_tween: Tween
var _blank_texture: Texture2D
var _target_chain_texture: Texture2D
var _frame_sets: Dictionary = {}
var _atlas_images: Dictionary = {}
var _texture_cache: Dictionary = {}
var _battle_template_cache: Dictionary = {}
var _block_type_template_cache: Dictionary = {}
var _missing_assets: Dictionary = {}
var _bomb_effect_frames: SpriteFrames
var _arrow_effect_texture: Texture2D


func _ready() -> void:
	custom_minimum_size = VIEW_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	_blank_texture = _make_blank_texture()
	_load_frame_sets()
	_hide_editor_handles()
	_build_scene()
	_reset_runtime()
	_fit_canvas()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _canvas != null:
		_fit_canvas()


func configure_from_mission_payload(payload: Dictionary) -> bool:
	var parsed := _parse_mission_payload(payload)
	if int(parsed.get("game_mode", GAME_MODE_DOOR)) != GAME_MODE_DOOR:
		return false
	_configured_game_mode = GAME_MODE_DOOR
	_turn_limit = maxi(int(parsed.get("turn", TURN_LIMIT)), 1)
	_configured_objective_data = _duplicate_objective_data(parsed.get("objectives", []))
	_configured_door_slots = _as_int_list(parsed.get("door_slots", DEFAULT_BOARD_DOOR_SLOTS))
	_mission_payload = payload.duplicate(true)
	if _configured_objective_data.is_empty():
		_configured_objective_data = _default_objective_data()
	if _configured_door_slots.is_empty():
		_configured_door_slots = _default_door_slots()
	if _canvas != null:
		_rebuild_scene_from_config()
	return true


func _gui_input(event: InputEvent) -> void:
	_handle_board_input_event(event, false)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		if _handle_board_input_event(event, false):
			get_viewport().set_input_as_handled()


func _handle_board_input_event(event: InputEvent, canvas_space: bool) -> bool:
	if not _input_enabled:
		return false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin_selection(_canvas_position_from_event(event.position, canvas_space))
		else:
			_finish_selection()
		return true
	elif event is InputEventMouseMotion and bool(event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		_extend_selection(_canvas_position_from_event(event.position, canvas_space))
		return true
	elif event is InputEventScreenTouch:
		if event.pressed:
			if _active_touch_index != -1 and _active_touch_index != event.index:
				return false
			_active_touch_index = event.index
			_begin_selection(_canvas_position_from_event(event.position, canvas_space))
		elif _active_touch_index == event.index:
			_finish_selection()
			_active_touch_index = -1
		return true
	elif event is InputEventScreenDrag and (_active_touch_index == -1 or _active_touch_index == event.index):
		_active_touch_index = event.index
		_extend_selection(_canvas_position_from_event(event.position, canvas_space))
		return true
	return false


func _canvas_position_from_event(event_pos: Vector2, canvas_space: bool) -> Vector2:
	if canvas_space:
		return event_pos
	return _canvas_local_from_root(event_pos)


func _canvas_local_from_root(root_pos: Vector2) -> Vector2:
	var scale_value := _canvas.scale.x if _canvas != null else 1.0
	if scale_value <= 0.0:
		return root_pos
	return (root_pos - _canvas.position) / scale_value


func _fit_canvas() -> void:
	var viewport_size := get_viewport_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var scale_value := maxf(viewport_size.x / VIEW_SIZE.x, viewport_size.y / VIEW_SIZE.y)
	_canvas.scale = Vector2(scale_value, scale_value)
	_canvas.position = (viewport_size - VIEW_SIZE * scale_value) * 0.5


func _hide_editor_handles() -> void:
	var handles := get_node_or_null(EDITOR_HANDLE_ROOT) as CanvasItem
	if handles != null:
		handles.visible = false


func _rebuild_scene_from_config() -> void:
	_stop_door_idle_pulse()
	if _canvas != null:
		remove_child(_canvas)
		_canvas.free()
		_canvas = null
	_target_icons.clear()
	_target_icon_positions.clear()
	_count_strips.clear()
	_check_marks.clear()
	_slot_nodes.clear()
	_slot_tiles.clear()
	_slot_positions.clear()
	_initial_door_slots.clear()
	_selection.clear()
	_build_scene()
	_reset_runtime()
	_fit_canvas()


func _parse_mission_payload(payload: Dictionary) -> Dictionary:
	var source := _mission_info_source(payload)
	var stage_type := _payload_int(source, ["STAGE_TYPE", "stage_type", "stageType"], 0)
	var default_game_mode := GAME_MODE_DOOR
	if stage_type == 4:
		default_game_mode = GAME_MODE_FEVER_BOSS
	var game_mode := _payload_int(source, ["gameMode", "game_mode", "GAME_MODE"], default_game_mode)
	var objectives: Array[Dictionary] = []
	var defaults := _default_objective_data()
	for i in range(4):
		var suffix := "%02d" % (i + 1)
		var default_entry := defaults[i]
		var target_type := _payload_int(source, [
			"TYPE_%s" % suffix,
			"TYPE%s" % suffix,
			"type_%s" % suffix,
			"type%s" % suffix,
		], int(default_entry["target_type"]))
		var count := _payload_int(source, [
			"NUM_%s" % suffix,
			"NUM%s" % suffix,
			"num_%s" % suffix,
			"num%s" % suffix,
		], int(default_entry["initial_count"]))
		if target_type == 0:
			count = 0
		objectives.append({
			"target_type": target_type,
			"initial_count": maxi(count, 0),
			"remaining_count": maxi(count, 0),
		})
	var turn := _payload_int(source, ["TURN", "turn", "timer", "TIME", "time"], TURN_LIMIT)
	var door_slots := _payload_int_array(source, ["door_slots", "DOOR_SLOTS", "gimmick_slots", "GIMMICK_SLOTS"], [])
	if door_slots.is_empty():
		door_slots = _parse_stage_gimmick_door_slots(source)
	if door_slots.is_empty():
		door_slots = _default_door_slots()
	return {
		"game_mode": game_mode,
		"turn": turn,
		"objectives": objectives,
		"door_slots": door_slots,
	}


func _mission_info_source(payload: Dictionary) -> Dictionary:
	for key in ["MISSION_INFO", "mission_info", "missionInfo"]:
		var nested: Variant = payload.get(key)
		if nested is Dictionary:
			return (nested as Dictionary)
	return payload


func _payload_int(payload: Dictionary, keys: Array, fallback: int) -> int:
	for key in keys:
		if payload.has(key):
			var value: Variant = payload[key]
			if value is Dictionary or value is Array:
				return fallback
			return int(value)
	return fallback


func _payload_int_array(payload: Dictionary, keys: Array, fallback: Array) -> Array[int]:
	for key in keys:
		if payload.has(key):
			return _as_int_list(payload[key])
	return _as_int_list(fallback)


func _parse_stage_gimmick_door_slots(payload: Dictionary) -> Array[int]:
	var result: Array[int] = []
	for group in range(1, 5):
		for index in range(1, 33):
			var type_keys := _stage_gimmick_keys(group, index, "TYPE")
			if not _payload_has_any(payload, type_keys):
				continue
			var type_id := _payload_int(payload, type_keys, 0)
			if type_id != GIMMICK_DOOR:
				continue
			for slot in _stage_gimmick_slots(payload, group, index):
				if slot >= 0 and slot < _board_slot_count() and not result.has(slot):
					result.append(slot)
	result.sort()
	return result


func _stage_gimmick_slots(payload: Dictionary, group: int, index: int) -> Array[int]:
	for key in _stage_gimmick_keys(group, index, "POS"):
		if payload.has(key):
			return _stage_positions_to_slots(payload[key])
	return []


func _stage_gimmick_keys(group: int, index: int, field: String) -> Array[String]:
	var upper := field.to_upper()
	var lower := field.to_lower()
	return [
		"O%d_%s_%d" % [group, upper, index],
		"O%d_%s%d" % [group, upper, index],
		"O_%d_%s_%d" % [group, upper, index],
		"O%d_%s_%d" % [group, lower, index],
		"OBJ%d_%s_%d" % [group, upper, index],
		"OBJECT%d_%s_%d" % [group, upper, index],
	]


func _payload_has_any(payload: Dictionary, keys: Array) -> bool:
	for key in keys:
		if payload.has(key):
			return true
	return false


func _stage_positions_to_slots(value: Variant) -> Array[int]:
	var raw_positions: Array[int] = []
	if value is Array:
		for entry in value:
			raw_positions.append(int(entry))
	elif value is String:
		for part in (value as String).split(",", false):
			raw_positions.append(int(part.strip_edges()))
	else:
		raw_positions.append(int(value))
	var result: Array[int] = []
	for raw in raw_positions:
		var slot := _stage_position_to_slot(raw)
		if slot >= 0 and not result.has(slot):
			result.append(slot)
	return result


func _stage_position_to_slot(value: int) -> int:
	var slot_count := _board_slot_count()
	if value >= 0 and value < slot_count:
		return value
	if value > 0 and value <= slot_count:
		return value - 1
	return -1


func _as_int_list(value: Variant) -> Array[int]:
	var result: Array[int] = []
	if value is Array:
		for entry in value:
			result.append(int(entry))
	else:
		result.append(int(value))
	return result


func _as_array(value: Variant) -> Array:
	if value is Array:
		return value
	return []


func _as_array_list(value: Variant) -> Array[Array]:
	var result: Array[Array] = []
	if value is Array:
		for entry in value:
			if entry is Array:
				result.append((entry as Array).duplicate())
	return result


func _as_vector2_list(value: Variant) -> Array[Vector2]:
	var result: Array[Vector2] = []
	if value is Array:
		for entry in value:
			if entry is Vector2:
				result.append(entry)
	return result


func _as_dictionary_array(value: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if value is Array:
		for entry in value:
			if entry is Dictionary:
				result.append(entry)
	return result


func _default_objective_data() -> Array[Dictionary]:
	return _duplicate_objective_data(DEFAULT_TARGET_OBJECTIVE_DATA)


func _default_door_slots() -> Array[int]:
	return _as_int_list(DEFAULT_BOARD_DOOR_SLOTS)


func _mission_objective_data() -> Array[Dictionary]:
	if _configured_objective_data.is_empty():
		return _default_objective_data()
	return _duplicate_objective_data(_configured_objective_data)


func _mission_door_slots() -> Array[int]:
	if _configured_door_slots.is_empty():
		return _default_door_slots()
	return _configured_door_slots.duplicate()


func _duplicate_objective_data(source: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if source is Array:
		for entry in source:
			if entry is Dictionary:
				var row := entry as Dictionary
				var count := int(row.get("remaining_count", row.get("initial_count", 0)))
				result.append({
					"target_type": int(row.get("target_type", 0)),
					"initial_count": int(row.get("initial_count", count)),
					"remaining_count": count,
				})
	return result


func _set_state(code: int) -> void:
	if _state_history.is_empty() or int(_state_history[_state_history.size() - 1]) != code:
		_state_history.append(code)
	_state_code = code


func _editor_handle_node(handle_name: String) -> Node2D:
	var direct := get_node_or_null("%s/%s" % [EDITOR_HANDLE_ROOT, handle_name]) as Node2D
	if direct != null:
		return direct
	for group in ["TopHud", "DoorArt", "Board"]:
		var grouped := get_node_or_null("%s/%s/%s" % [EDITOR_HANDLE_ROOT, group, handle_name]) as Node2D
		if grouped != null:
			return grouped
	return null


func _handle_position(handle_name: String, fallback: Vector2) -> Vector2:
	var node := _editor_handle_node(handle_name)
	if node == null:
		return fallback
	return node.global_position


func _target_icon_position(index: int) -> Vector2:
	var fallback := Vector2.ZERO
	if index >= 0 and index < DEFAULT_TARGET_ICON_POSITIONS.size():
		fallback = DEFAULT_TARGET_ICON_POSITIONS[index]
	return _handle_position("Target%d" % index, fallback)


func _board_grid_position() -> Vector2:
	return _handle_position("BoardGridCenter", BOARD_GRID_POSITION)


func _top_bar_position() -> Vector2:
	return _handle_position("TopBar", DEFAULT_TOP_BAR_CENTER) - TOP_BAR_SIZE * 0.5


func _board_position_offset() -> Vector2:
	return _board_grid_position() - BOARD_GRID_POSITION


func _build_scene() -> void:
	_canvas = Control.new()
	_canvas.name = "DoorMissionCanvas"
	_canvas.position = Vector2.ZERO
	_canvas.size = VIEW_SIZE
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)

	var bg := ColorRect.new()
	bg.name = "Background"
	bg.position = Vector2.ZERO
	bg.size = VIEW_SIZE
	bg.color = Color(0.035, 0.032, 0.04, 1.0)
	_canvas.add_child(bg)

	_door_layer = Node2D.new()
	_door_layer.name = "DoorLayer"
	_canvas.add_child(_door_layer)

	_board_layer = Control.new()
	_board_layer.name = "BoardLayer"
	_board_layer.position = Vector2.ZERO
	_board_layer.size = VIEW_SIZE
	_board_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_board_layer)

	_effects_layer = Control.new()
	_effects_layer.name = "EffectsLayer"
	_effects_layer.position = Vector2.ZERO
	_effects_layer.size = VIEW_SIZE
	_effects_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_effects_layer)
	_build_link_line()

	_build_door_art()
	_build_match_bar()
	_build_pause_button()
	_build_status()
	_setup_special_effect_templates()
	_prewarm_press_feedback_templates()
	_build_audio()
	_build_input_catcher()


func _build_link_line() -> void:
	_link_line = Line2D.new()
	_link_line.name = "SelectedPathLine"
	_link_line.width = 12.0
	_link_line.default_color = Color(1.0, 1.0, 1.0, 0.0)
	_link_line.joint_mode = Line2D.LINE_JOINT_ROUND
	_link_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_link_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	_link_line.z_index = 48
	_effects_layer.add_child(_link_line)


func _build_door_art() -> void:
	var door_scale := Vector2(0.83, 0.83)

	_door_left = Sprite2D.new()
	_door_left.name = "DoorLeft_quest_opendoor"
	_door_left.texture = DOOR_TEXTURE
	_door_left.position = _handle_position("DoorLeft", DEFAULT_DOOR_LEFT_POSITION)
	_door_left.scale = door_scale
	_door_left.set_meta("raw_path", "res://ref/assets/medium/quest_opendoor.png")
	_door_layer.add_child(_door_left)

	_door_right = Sprite2D.new()
	_door_right.name = "DoorRight_quest_opendoor"
	_door_right.texture = DOOR_TEXTURE
	_door_right.flip_h = true
	_door_right.position = _handle_position("DoorRight", DEFAULT_DOOR_RIGHT_POSITION)
	_door_right.scale = door_scale
	_door_right.set_meta("raw_path", "res://ref/assets/medium/quest_opendoor.png")
	_door_layer.add_child(_door_right)

	_door_left_column = Sprite2D.new()
	_door_left_column.name = "DoorLeftColumn_quest_opendoor_column"
	_door_left_column.texture = DOOR_COLUMN_TEXTURE
	_door_left_column.position = _handle_position("DoorLeftColumn", DEFAULT_DOOR_LEFT_COLUMN_POSITION)
	_door_left_column.scale = door_scale
	_door_left_column.set_meta("raw_path", "res://ref/assets/medium/quest_opendoor_column.png")
	_door_layer.add_child(_door_left_column)

	_door_right_column = Sprite2D.new()
	_door_right_column.name = "DoorRightColumn_quest_opendoor_column"
	_door_right_column.texture = DOOR_COLUMN_TEXTURE
	_door_right_column.flip_h = true
	_door_right_column.position = _handle_position("DoorRightColumn", DEFAULT_DOOR_RIGHT_COLUMN_POSITION)
	_door_right_column.scale = door_scale
	_door_right_column.set_meta("raw_path", "res://ref/assets/medium/quest_opendoor_column.png")
	_door_layer.add_child(_door_right_column)

	_door_open_effect = Sprite2D.new()
	_door_open_effect.name = "DoorOpenEffect_quest_opendoor_effect"
	_door_open_effect.texture = DOOR_OPEN_EFFECT_TEXTURE
	_door_open_effect.position = _handle_position("DoorOpenEffect", DEFAULT_DOOR_OPEN_EFFECT_POSITION)
	_door_open_effect.scale = Vector2(0.32, 0.32)
	_door_open_effect.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_door_open_effect.set_meta("raw_path", "res://ref/assets/medium/quest_opendoor_effect.png")
	_door_layer.add_child(_door_open_effect)

	_door_orb_center = _handle_position("DoorOrbCenter", DEFAULT_DOOR_ORB_CENTER)
	_door_bead = _make_texture_rect("DoorCenterBead", _door_orb_center - Vector2(47.0, 47.0), Vector2(94.0, 94.0), "questrenewal", "quest_center_bead.png")
	_canvas.add_child(_door_bead)

	_door_center_effect = _make_texture_rect("DoorCenterEffect", _door_orb_center - Vector2(70.0, 70.0), Vector2(140.0, 140.0), "questrenewal", "quest_center_effect.png")
	_door_center_effect.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_canvas.add_child(_door_center_effect)

	_timer_strip = _make_shadow_label("DoorTimer", _door_orb_center - Vector2(32.0, 34.0), Vector2(64.0, 68.0), 48, Color.WHITE)
	_canvas.add_child(_timer_strip)


func _build_match_bar() -> void:
	var bar := _make_texture_rect("QuestUpUiBg", _top_bar_position(), TOP_BAR_SIZE, "questrenewal", "quest_up_ui_bg.png")
	_canvas.add_child(bar)

	var objective_data := _mission_objective_data()
	_target_icons.clear()
	_target_icon_positions.clear()
	_count_strips.clear()
	_check_marks.clear()
	for i in range(objective_data.size()):
		var target_type := int(objective_data[i]["target_type"])
		var kind := _kind_for_target_type(target_type)
		var icon_position := _target_icon_position(i)
		var icon := _make_target_icon("TargetIcon%d_%s" % [i, kind], target_type, kind, icon_position)
		icon.set_meta("target_type", target_type)
		icon.visible = target_type > 0
		_canvas.add_child(icon)
		_target_icons.append(icon)
		_target_icon_positions.append(icon.position)

		var count_label := _make_shadow_label("TargetCount%d" % i, icon_position + Vector2(23.0, 14.0), Vector2(38.0, 34.0), 28, Color.WHITE)
		_canvas.add_child(count_label)
		_count_strips.append(count_label)

		var check := _make_texture_rect("TargetCheck%d" % i, icon_position + Vector2(10.0, 11.0), Vector2(44.0, 44.0), "questrenewal", "quest_up_ui_check.png")
		check.visible = false
		_canvas.add_child(check)
		_check_marks.append(check)


func _build_pause_button() -> void:
	var pause := _make_battle_sprite("TopRightBattlePauseButton", PAUSE_TEMPLATE_NODE, _handle_position("PauseButton", DEFAULT_PAUSE_POSITION), Vector2(0.8048186, 0.8048186))
	_canvas.add_child(pause)


func _build_status() -> void:
	_status_label = Label.new()
	_status_label.name = "StatusLabel"
	_status_label.position = Vector2(94.0, 1006.0)
	_status_label.size = Vector2(452.0, 34.0)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 20)
	_status_label.add_theme_color_override("font_color", Color(0.95, 0.86, 0.64, 1.0))
	_status_label.visible = false
	_canvas.add_child(_status_label)

	_state_label = Label.new()
	_state_label.name = "StateLabel"
	_state_label.position = Vector2(94.0, 1040.0)
	_state_label.size = Vector2(452.0, 28.0)
	_state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_state_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_state_label.add_theme_font_size_override("font_size", 14)
	_state_label.add_theme_color_override("font_color", Color(0.78, 0.72, 0.64, 0.84))
	_state_label.visible = false
	_canvas.add_child(_state_label)


func _build_audio() -> void:
	_audio_target = AudioStreamPlayer.new()
	_audio_target.name = "TargetOnAudio"
	_audio_target.stream = SOUND_TARGET
	_canvas.add_child(_audio_target)

	_audio_link = AudioStreamPlayer.new()
	_audio_link.name = "LinkTapAudio"
	_audio_link.stream = SOUND_LINK_START
	_canvas.add_child(_audio_link)

	_audio_break = AudioStreamPlayer.new()
	_audio_break.name = "TileBreakAudio"
	_audio_break.stream = SOUND_TILE_BREAK
	_canvas.add_child(_audio_break)

	_audio_fall = AudioStreamPlayer.new()
	_audio_fall.name = "TileFallAudio"
	_audio_fall.stream = SOUND_TILE_FALL
	_canvas.add_child(_audio_fall)

	_audio_bomb = AudioStreamPlayer.new()
	_audio_bomb.name = "BombAudio"
	_audio_bomb.stream = SOUND_BOMB
	_canvas.add_child(_audio_bomb)

	_audio_arrow = AudioStreamPlayer.new()
	_audio_arrow.name = "ArrowAudio"
	_audio_arrow.stream = SOUND_ARROW
	_canvas.add_child(_audio_arrow)

	_audio_door_turn = AudioStreamPlayer.new()
	_audio_door_turn.name = "DoorTurnAudio"
	_audio_door_turn.stream = SOUND_DOOR_TURN
	_canvas.add_child(_audio_door_turn)

	_audio_open = AudioStreamPlayer.new()
	_audio_open.name = "OpenDoorAudio"
	_audio_open.stream = SOUND_OPEN
	_canvas.add_child(_audio_open)

	_audio_crash = AudioStreamPlayer.new()
	_audio_crash.name = "DoorCrashAudio"
	_audio_crash.stream = SOUND_CRASH
	_canvas.add_child(_audio_crash)


func _setup_special_effect_templates() -> void:
	var bomb_frames := SpriteFrames.new()
	var bomb_rects: Array[Rect2] = [
		Rect2(958, 761, 64, 81),
		Rect2(584, 536, 95, 80),
		Rect2(725, 663, 95, 94),
		Rect2(186, 14, 134, 130),
		Rect2(350, 18, 126, 121),
		Rect2(297, 165, 116, 112),
		Rect2(725, 449, 111, 105),
		Rect2(3, 580, 129, 117),
		Rect2(809, 3, 161, 136),
		Rect2(651, 22, 155, 124),
	]
	for frame_index in range(bomb_rects.size()):
		var atlas := AtlasTexture.new()
		atlas.atlas = BOMB_EFFECT_SECONDARY_SHEET if frame_index < 2 else BOMB_EFFECT_PRIMARY_SHEET
		atlas.region = bomb_rects[frame_index]
		bomb_frames.add_frame("default", atlas)
	bomb_frames.set_animation_speed("default", BOMB_EFFECT_ANIMATION_SPEED)
	_bomb_effect_frames = bomb_frames

	var arrow_atlas := AtlasTexture.new()
	arrow_atlas.atlas = ARROW_EFFECT_SHEET
	arrow_atlas.region = Rect2(115, 6, 219, 31)
	_arrow_effect_texture = arrow_atlas


func _prewarm_press_feedback_templates() -> void:
	for kind in LINKABLE_SPECIAL_KINDS:
		var display_kind := str(kind)
		_battle_template(str(BATTLE_GLOW_NODE_BY_KIND.get(display_kind, BATTLE_GLOW_NODE_BY_KIND[TILE_RAINBOW])))
		_tile_visual_template(display_kind, "selected")


func _build_input_catcher() -> void:
	_input_catcher = Control.new()
	_input_catcher.name = "BoardInputCatcher"
	_input_catcher.position = Vector2.ZERO
	_input_catcher.size = VIEW_SIZE
	_input_catcher.z_index = 1000
	_input_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	_input_catcher.gui_input.connect(_on_input_catcher_gui_input)
	_canvas.add_child(_input_catcher)


func _on_input_catcher_gui_input(event: InputEvent) -> void:
	if _handle_board_input_event(event, true):
		_input_catcher.accept_event()


func _reset_runtime() -> void:
	_state_history.clear()
	_set_state(STATE_ACTIVE)
	_turn_remaining = _turn_limit
	_input_enabled = true
	_door_opened = false
	_failed = false
	_clear_reached = false
	_refill_index = 0
	_last_destroyed_slots.clear()
	_last_refill_slots.clear()
	_last_special_triggers.clear()
	_resolution_in_progress = false
	_door_turn_in_progress = false
	_pending_resolution_wait_seconds = 0.0
	_active_resolution_wait_seconds = 0.0
	_board_resolution_phase = ""
	_selection.clear()
	_selection_decorated_slots.clear()
	_active_touch_index = -1
	_objectives.clear()
	for entry: Dictionary in _mission_objective_data():
		_objectives.append({
			"target_type": int(entry["target_type"]),
			"initial_count": int(entry["initial_count"]),
			"remaining_count": int(entry.get("remaining_count", entry["initial_count"])),
		})
	_build_board_tiles()
	_refresh_all_objectives()
	_update_timer_strip()
	_update_status()
	_start_active_door_fx()
	_play_intro_board_spawn()


func _ensure_board_layout() -> void:
	if not _board_template_positions.is_empty() and not _board_columns.is_empty():
		return
	_board_template_positions.clear()
	_board_columns.clear()
	var layout := _collect_battle_board_layout()
	_board_template_positions = _as_vector2_list(layout.get("positions", []))
	_board_columns = _as_array_list(layout.get("columns", []))
	if _board_template_positions.is_empty():
		_board_template_positions = _as_vector2_list(BOARD_TEMPLATE_POSITIONS)
	if _board_columns.is_empty():
		_board_columns = _as_array_list(BOARD_COLUMNS)


func _collect_battle_board_layout() -> Dictionary:
	var root := BATTLE_TEMPLATE_SCENE.instantiate()
	if root == null:
		_missing_assets["battle:%s" % BOARD_PLACEHOLDER_NODE] = true
		return {}
	var placeholder := root.get_node_or_null(BOARD_PLACEHOLDER_NODE) as Node2D
	if placeholder == null:
		root.free()
		_missing_assets["battle:%s" % BOARD_PLACEHOLDER_NODE] = true
		return {}
	var slot_nodes: Array[Node2D] = [placeholder]
	for child in placeholder.get_children():
		if child is Sprite2D:
			slot_nodes.append(child as Node2D)
	slot_nodes.sort_custom(func(a: Node2D, b: Node2D) -> bool:
		if absf(a.global_position.x - b.global_position.x) > 6.0:
			return a.global_position.x < b.global_position.x
		return a.global_position.y < b.global_position.y
	)
	var positions: Array[Vector2] = []
	var grouped_columns: Array[Array] = []
	var grouped_x: Array[float] = []
	for node in slot_nodes:
		positions.append(node.global_position)
		var column_index := -1
		for candidate in range(grouped_x.size()):
			if absf(grouped_x[candidate] - node.global_position.x) < 8.0:
				column_index = candidate
				break
		if column_index == -1:
			grouped_x.append(node.global_position.x)
			grouped_columns.append([])
			column_index = grouped_columns.size() - 1
		grouped_columns[column_index].append(positions.size() - 1)
	grouped_columns.sort_custom(func(a: Array, b: Array) -> bool:
		return positions[int(a[0])].x < positions[int(b[0])].x
	)
	for column in grouped_columns:
		column.sort_custom(func(a: int, b: int) -> bool:
			return positions[a].y < positions[b].y
		)
	root.free()
	return {
		"positions": positions,
		"columns": grouped_columns,
	}


func _board_slot_count() -> int:
	_ensure_board_layout()
	return _board_template_positions.size()


func _build_board_tiles() -> void:
	for child in _board_layer.get_children():
		_board_layer.remove_child(child)
		child.free()
	_slot_tiles.clear()
	_slot_nodes.clear()
	_slot_positions.clear()
	_initial_door_slots.clear()
	_ensure_board_layout()
	_add_board_background()
	var board_offset := _board_position_offset()
	var door_slots := _mission_door_slots()
	for slot_index in range(_board_template_positions.size()):
		var pos: Vector2 = _board_template_positions[slot_index] + BOARD_ART_SHIFT + board_offset
		var kind := str(DEFAULT_BOARD_SPECIAL_TILES.get(slot_index, BOARD_KIND_SEQUENCE[slot_index]))
		var tile := _make_board_tile(slot_index, kind, 0)
		if door_slots.has(slot_index):
			tile["gimmick_type"] = GIMMICK_DOOR
			tile["gimmick_hits_remaining"] = DOOR_CLOSE_HITS
			tile["runtime_marker"] = 10
			_initial_door_slots.append(slot_index)
		_slot_tiles.append(tile)
		_slot_positions.append(pos)
		_create_tile_node(tile)


func _make_board_tile(slot_index: int, kind: String, generation: int) -> Dictionary:
	var base_kind := _base_special_kind(kind)
	return {
		"slot_index": slot_index,
		"row": _board_row_for_slot(slot_index),
		"col": _board_column_for_slot(slot_index),
		"kind": base_kind,
		"advanced": _is_advanced_kind_alias(kind),
		"armed": false,
		"source_color": "",
		"generation": generation,
		"gimmick_type": 0,
		"gimmick_hits_remaining": 0,
		"runtime_marker": 0,
		"door_closed": false,
	}


func _board_column_for_slot(slot_index: int) -> int:
	_ensure_board_layout()
	for column_index in range(_board_columns.size()):
		if (_board_columns[column_index] as Array).has(slot_index):
			return column_index
	return slot_index


func _board_row_for_slot(slot_index: int) -> int:
	var column_index := _board_column_for_slot(slot_index)
	if column_index < 0 or column_index >= _board_columns.size():
		return 0
	return (_board_columns[column_index] as Array).find(slot_index)


func _add_board_background() -> void:
	var grid := _make_battle_sprite("BattleGridBackground", BOARD_GRID_TEMPLATE_NODE, _board_grid_position(), Vector2.ONE)
	grid.z_index = 0
	_board_layer.add_child(grid)


func _create_tile_node(tile: Dictionary) -> void:
	var slot_index := int(tile["slot_index"])
	var host := Control.new()
	host.name = "Slot%d" % slot_index
	host.position = _slot_positions[slot_index] - BOARD_TILE_HALF_EXTENT
	host.size = BOARD_TILE_HALF_EXTENT * 2.0
	host.pivot_offset = host.size * 0.5
	host.z_index = 1
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board_layer.add_child(host)
	_slot_nodes.append(host)
	_refresh_tile_node(slot_index)


func _refresh_tile_node(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= _slot_nodes.size():
		return
	var host := _slot_nodes[slot_index]
	for child in host.get_children():
		host.remove_child(child)
		child.free()
	var tile := _slot_tiles[slot_index]
	var display_kind := _display_kind_for_tile(tile)
	var visual_state := "activated" if bool(tile.get("armed", false)) else "normal"
	var block := _make_tile_visual_sprite("BlockSprite_%s" % display_kind, display_kind, visual_state, host.size * 0.5, Vector2.ONE)
	host.add_child(block)

	if int(tile.get("gimmick_type", 0)) == GIMMICK_DOOR:
		var door := TextureRect.new()
		door.name = "DoorGimmick_id32"
		door.size = Vector2(88.0, 88.0)
		door.position = (host.size - door.size) * 0.5
		door.texture = DOOR_GIMMICK_TEXTURE
		door.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		door.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		door.mouse_filter = Control.MOUSE_FILTER_IGNORE
		door.set_meta("gimmick_id", GIMMICK_DOOR)
		door.set_meta("runtime_marker", 10)
		host.add_child(door)


func _begin_selection(local_pos: Vector2) -> void:
	if not _selection.is_empty():
		_clear_selection_visual()
	var slot_index := _slot_at(local_pos)
	if not _slot_can_select(slot_index):
		return
	_selection = [slot_index]
	_play_audio(_audio_link)
	_spawn_slot_tap_effect(slot_index)
	_refresh_selection_visual()


func _extend_selection(local_pos: Vector2) -> void:
	if _selection.is_empty():
		return
	var slot_index := _slot_at(local_pos)
	if not _slot_can_select(slot_index):
		return
	if _selection.size() >= 2 and slot_index == _selection[_selection.size() - 2]:
		_selection.pop_back()
		_refresh_selection_visual()
		return
	if _selection.has(slot_index):
		return
	var last_slot := int(_selection[_selection.size() - 1])
	if not _slots_adjacent(last_slot, slot_index):
		return
	if not _can_follow_selection(slot_index):
		return
	_selection.append(slot_index)
	_play_audio(_audio_link)
	_spawn_slot_tap_effect(slot_index)
	_refresh_selection_visual()


func _finish_selection() -> void:
	var resolved_selection := _selection.duplicate()
	_clear_selection_visual()
	_selection.clear()
	if resolved_selection.size() >= MIN_CHAIN_LENGTH:
		_resolve_destroyed_slots(resolved_selection)


func _slot_at(local_pos: Vector2) -> int:
	var best_slot := -1
	var best_distance := BOARD_PICK_RADIUS
	for i in range(_slot_positions.size()):
		var distance := local_pos.distance_to(_slot_positions[i])
		if distance <= best_distance:
			best_distance = distance
			best_slot = i
	return best_slot


func _slot_can_select(slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= _slot_tiles.size():
		return false
	var tile := _slot_tiles[slot_index]
	if int(tile.get("gimmick_type", 0)) == GIMMICK_DOOR:
		return false
	return _is_linkable_kind(str(tile.get("kind", "")))


func _can_follow_selection(next_slot: int) -> bool:
	if _selection.is_empty():
		return true
	var next_kind := str(_slot_tiles[next_slot].get("kind", ""))
	var preview_state := _selection_preview_state()
	var current_color := str(preview_state.get("current_color", ""))
	var last_kind := str(preview_state.get("last_kind", ""))
	var special_family := str(preview_state.get("special_family", ""))
	return _can_follow_kind(current_color, last_kind, next_kind, special_family)


func _can_follow_kind(current_color: String, previous_kind: String, next_kind: String, special_family: String = "") -> bool:
	if next_kind == TILE_RAINBOW:
		return true
	if not _can_use_link_special_family(special_family, next_kind):
		return false
	if BASIC_TILE_KINDS.has(next_kind):
		if previous_kind == TILE_RAINBOW:
			return true
		if current_color == "":
			return _is_linkable_special(previous_kind)
		return next_kind == current_color
	if previous_kind == TILE_RAINBOW and current_color == "":
		return _is_linkable_special(next_kind)
	if current_color == "":
		if _special_family(previous_kind) != "" and _special_family(next_kind) != "":
			return _special_family(previous_kind) == _special_family(next_kind)
		return false
	if previous_kind != TILE_RAINBOW and _special_family(previous_kind) != "" and _special_family(next_kind) != "":
		return _special_family(previous_kind) == _special_family(next_kind)
	return _is_linkable_special(next_kind)


func _can_use_link_special_family(current_family: String, kind: String) -> bool:
	var kind_family := _special_family(kind)
	return kind_family == "" or current_family == "" or kind_family == current_family


func _updated_link_special_family(current_family: String, kind: String) -> String:
	var kind_family := _special_family(kind)
	if kind_family == "" or current_family != "":
		return current_family
	return kind_family


func _selection_current_color() -> String:
	return str(_selection_preview_state().get("current_color", ""))


func _selection_special_family() -> String:
	return str(_selection_preview_state().get("special_family", ""))


func _selection_preview_state() -> Dictionary:
	var current_color := ""
	var last_kind := ""
	var special_family := ""
	for slot_index in _selection:
		var kind := str(_slot_tiles[int(slot_index)].get("kind", ""))
		if current_color == "" and BASIC_TILE_KINDS.has(kind):
			current_color = kind
		elif BASIC_TILE_KINDS.has(kind) and last_kind == TILE_RAINBOW:
			current_color = kind
		elif current_color == "":
			var kind_family := _special_family(kind)
			if kind_family != "":
				special_family = kind_family
		special_family = _updated_link_special_family(special_family, kind)
		last_kind = kind
	return {
		"current_color": current_color,
		"last_kind": last_kind,
		"special_family": special_family,
	}


func _is_linkable_kind(kind: String) -> bool:
	return BASIC_TILE_KINDS.has(kind) or LINKABLE_SPECIAL_KINDS.has(kind)


func _is_linkable_special(kind: String) -> bool:
	return LINKABLE_SPECIAL_KINDS.has(kind)


func _special_family(kind: String) -> String:
	match _base_special_kind(kind):
		TILE_SWORD:
			return "sword"
		TILE_POTION:
			return "potion"
		TILE_BOMB:
			return "bomb"
		TILE_ARROW:
			return "arrow"
		_:
			return ""


func _slots_adjacent(a: int, b: int) -> bool:
	if a < 0 or b < 0 or a >= _slot_positions.size() or b >= _slot_positions.size():
		return false
	return _slot_positions[a].distance_to(_slot_positions[b]) <= BOARD_ADJACENT_DISTANCE


func _refresh_selection_visual() -> void:
	_clear_selection_decoration()
	_update_link_line()
	for i in range(_slot_nodes.size()):
		var node := _slot_nodes[i]
		var selected := _selection.has(i)
		node.scale = Vector2.ONE
		node.modulate = Color(1.18, 1.18, 1.18, 1.0) if selected else _preview_modulate_for_slot(i)
		if selected:
			_add_selection_decoration(i)


func _clear_selection_visual() -> void:
	for node in _slot_nodes:
		node.scale = Vector2.ONE
		node.modulate = Color.WHITE
	_clear_selection_decoration()
	if _link_line != null:
		_link_line.clear_points()
		_link_line.default_color = Color(1.0, 1.0, 1.0, 0.0)


func _preview_modulate_for_slot(slot_index: int) -> Color:
	if _selection.is_empty() or slot_index < 0 or slot_index >= _slot_tiles.size():
		return Color.WHITE
	if not _slot_can_select(slot_index):
		return Color(0.45, 0.45, 0.45, 0.78)
	if _can_follow_selection(slot_index) or _slots_adjacent(int(_selection[_selection.size() - 1]), slot_index):
		return Color.WHITE
	return Color(0.55, 0.55, 0.55, 0.82)


func _update_link_line() -> void:
	if _link_line == null:
		return
	_link_line.clear_points()
	for slot_index in _selection:
		_link_line.add_point(_slot_positions[int(slot_index)])
	_link_line.default_color = Color(1.0, 1.0, 1.0, 0.92 if _selection.size() >= 2 else 0.0)


func _clear_selection_decoration() -> void:
	for slot_index in _selection_decorated_slots:
		if slot_index < 0 or slot_index >= _slot_nodes.size():
			continue
		var node := _slot_nodes[slot_index]
		for child in node.get_children():
			if child.name.begins_with("SelectionGlow") or child.name.begins_with("SelectedOverlay"):
				node.remove_child(child)
				child.queue_free()
	_selection_decorated_slots.clear()


func _add_selection_decoration(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= _slot_nodes.size():
		return
	var host := _slot_nodes[slot_index]
	var kind := _display_kind_for_tile(_slot_tiles[slot_index])
	var glow_path := str(BATTLE_GLOW_NODE_BY_KIND.get(kind, BATTLE_GLOW_NODE_BY_KIND[TILE_RAINBOW]))
	var glow := _make_battle_sprite("SelectionGlow_%s" % kind, glow_path, host.size * 0.5, Vector2.ONE)
	glow.z_index = 4
	glow.modulate = Color(1.0, 1.0, 1.0, 0.96)
	host.add_child(glow)
	var selected_template := _tile_visual_template(kind, "selected")
	if not selected_template.is_empty():
		var overlay := _make_sprite_from_template("SelectedOverlay_%s" % kind, selected_template, host.size * 0.5, Vector2.ONE)
		overlay.z_index = 5
		host.add_child(overlay)
	if not _selection_decorated_slots.has(slot_index):
		_selection_decorated_slots.append(slot_index)


func _spawn_slot_tap_effect(slot_index: int) -> void:
	if debug_fast_mode or slot_index < 0 or slot_index >= _slot_positions.size():
		return
	var display_kind := _display_kind_for_tile(_slot_tiles[slot_index])
	var ring := _make_battle_sprite("TapGlow%d" % slot_index, str(BATTLE_GLOW_NODE_BY_KIND.get(display_kind, BATTLE_GLOW_NODE_BY_KIND[TILE_RAINBOW])), _slot_positions[slot_index], Vector2.ONE)
	ring.z_index = 54
	ring.modulate = Color(1.0, 1.0, 1.0, 0.86)
	_effects_layer.add_child(ring)
	var tween := create_tween()
	tween.tween_property(ring, "scale", ring.scale * 1.22, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(ring, "modulate:a", 0.0, 0.16)
	tween.tween_callback(ring.queue_free)


func _resolve_destroyed_slots(slots: Array[int]) -> void:
	if _state_code != STATE_ACTIVE or _resolution_in_progress:
		return
	_last_special_triggers.clear()
	var initial_outcome := _build_initial_link_outcome(slots)
	if _outcome_is_empty(initial_outcome):
		return
	_resolution_in_progress = true
	_pending_resolution_wait_seconds = 0.0
	_input_enabled = false
	var matched_any := false
	_arm_special_entries(_as_dictionary_array(initial_outcome.get("arm_specials", [])))
	if await _apply_resolution_outcome(initial_outcome):
		matched_any = true
	var wave_count := 0
	while _has_armed_specials() and wave_count < MAX_SPECIAL_WAVES:
		var special_outcome := _build_special_wave_outcome()
		if _outcome_is_empty(special_outcome):
			break
		_arm_special_entries(_as_dictionary_array(special_outcome.get("arm_specials", [])))
		if await _apply_resolution_outcome(special_outcome):
			matched_any = true
		wave_count += 1
	await _finish_board_resolution(matched_any, true)
	_resolution_in_progress = false
	_pending_resolution_wait_seconds = 0.0
	_active_resolution_wait_seconds = 0.0
	_board_resolution_phase = ""
	if _state_code == STATE_ACTIVE:
		_input_enabled = true


func _wait_board_phase(phase: String, wait_seconds: float) -> void:
	_board_resolution_phase = phase
	_pending_resolution_wait_seconds = wait_seconds
	_active_resolution_wait_seconds = wait_seconds
	if debug_fast_mode or wait_seconds <= 0.0:
		_board_resolution_phase = ""
		_pending_resolution_wait_seconds = 0.0
		_active_resolution_wait_seconds = 0.0
		return
	var tree := get_tree()
	if tree == null:
		_board_resolution_phase = ""
		_pending_resolution_wait_seconds = 0.0
		_active_resolution_wait_seconds = 0.0
		return
	await tree.create_timer(wait_seconds).timeout
	_board_resolution_phase = ""
	_pending_resolution_wait_seconds = 0.0
	_active_resolution_wait_seconds = 0.0


func _build_initial_link_outcome(path: Array[int]) -> Dictionary:
	var destroy_slots: Array[int] = []
	var arm_specials: Array[Dictionary] = []
	var pending_specials: Array[Dictionary] = []
	var current_color := ""
	for slot_index in path:
		if not _slot_can_clear(slot_index):
			continue
		var tile := _slot_tiles[slot_index]
		var kind := str(_slot_tiles[slot_index].get("kind", ""))
		if BASIC_TILE_KINDS.has(kind):
			_add_slot_unique(destroy_slots, slot_index)
			current_color = kind
			for request_tile in pending_specials:
				arm_specials.append({
					"tile": request_tile,
					"source_color": current_color,
				})
			pending_specials.clear()
		elif kind == TILE_RAINBOW:
			_add_slot_unique(destroy_slots, slot_index)
		elif _is_persistent_special(kind):
			if current_color != "":
				arm_specials.append({
					"tile": tile,
					"source_color": current_color,
				})
			else:
				pending_specials.append(tile)
	destroy_slots.sort()
	return {
		"destroy_slots": destroy_slots,
		"arm_specials": arm_specials,
		"gimmick_hit_slots": _door_hit_slots_for_destroyed(destroy_slots),
		"special_triggers": [],
	}


func _add_slots_unique(target: Array[int], source: Array[int]) -> void:
	for slot_index in source:
		_add_slot_unique(target, slot_index)


func _add_slot_unique(target: Array[int], slot_index: int, require_clearable: bool = true) -> void:
	if require_clearable and not _slot_can_clear(slot_index):
		return
	if slot_index < 0 or slot_index >= _slot_tiles.size():
		return
	if not target.has(slot_index):
		target.append(slot_index)


func _slot_can_clear(slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= _slot_tiles.size():
		return false
	return int(_slot_tiles[slot_index].get("gimmick_type", 0)) != GIMMICK_DOOR


func _outcome_is_empty(outcome: Dictionary) -> bool:
	return _as_int_list(outcome.get("destroy_slots", [])).is_empty() \
		and _as_int_list(outcome.get("gimmick_hit_slots", [])).is_empty() \
		and _as_dictionary_array(outcome.get("arm_specials", [])).is_empty()


func _apply_resolution_outcome(outcome: Dictionary) -> bool:
	var destroyed_slots := _unique_clear_slots(outcome.get("destroy_slots", []))
	var gimmick_hit_slots := _as_int_list(outcome.get("gimmick_hit_slots", []))
	for door_slot in _door_hit_slots_for_destroyed(destroyed_slots):
		if not gimmick_hit_slots.has(door_slot):
			gimmick_hit_slots.append(door_slot)
	gimmick_hit_slots.sort()

	var matched_any := false
	for slot_index in destroyed_slots:
		var tile := _slot_tiles[slot_index]
		if _apply_match_tile(tile, slot_index):
			matched_any = true
	for door_slot in gimmick_hit_slots:
		if _apply_door_hit(door_slot):
			matched_any = true
	if not destroyed_slots.is_empty():
		await _resolve_board_break_and_refill(destroyed_slots, _as_dictionary_array(outcome.get("special_triggers", [])))
	return matched_any


func _unique_clear_slots(slots: Variant) -> Array[int]:
	var result: Array[int] = []
	for entry in _as_array(slots):
		_add_slot_unique(result, int(entry))
	result.sort()
	return result


func _build_special_wave_outcome() -> Dictionary:
	var firing_tiles := _gather_armed_tiles()
	var destroy_slot_map := {}
	var firing_slots: Array[int] = []
	var arm_specials: Array[Dictionary] = []
	var gimmick_hit_slots: Array[int] = []
	var special_triggers: Array[Dictionary] = []
	for tile in firing_tiles:
		var slot_index := int(tile.get("slot_index", -1))
		if not _slot_can_clear(slot_index):
			continue
		firing_slots.append(slot_index)
		destroy_slot_map[slot_index] = true
	for firing_tile in firing_tiles:
		var firing_slot := int(firing_tile.get("slot_index", -1))
		var source_color := str(firing_tile.get("source_color", ""))
		var targets := _special_targets_for_tile(firing_tile)
		special_triggers.append({
			"slot_index": firing_slot,
			"kind": str(firing_tile.get("kind", "")),
			"display_kind": _display_kind_for_tile(firing_tile),
			"advanced": _is_advanced_special_tile(firing_tile),
			"targets": targets.duplicate(),
		})
		for target_slot in targets:
			if target_slot < 0 or target_slot >= _slot_tiles.size():
				continue
			var target_tile := _slot_tiles[target_slot]
			if int(target_tile.get("gimmick_type", 0)) == GIMMICK_DOOR:
				if not gimmick_hit_slots.has(target_slot):
					gimmick_hit_slots.append(target_slot)
				continue
			var target_kind := str(target_tile.get("kind", ""))
			if _is_persistent_special(target_kind):
				if firing_slots.has(target_slot):
					continue
				arm_specials.append({
					"tile": target_tile,
					"source_color": source_color,
				})
				continue
			if _slot_can_clear(target_slot):
				destroy_slot_map[target_slot] = true
	for firing_tile in firing_tiles:
		_disarm_tile_at_slot(int(firing_tile.get("slot_index", -1)))
	var destroy_slots: Array[int] = []
	for key in destroy_slot_map.keys():
		destroy_slots.append(int(key))
	destroy_slots.sort()
	for door_slot in _door_hit_slots_for_destroyed(destroy_slots):
		if not gimmick_hit_slots.has(door_slot):
			gimmick_hit_slots.append(door_slot)
	gimmick_hit_slots.sort()
	return {
		"destroy_slots": destroy_slots,
		"arm_specials": arm_specials,
		"gimmick_hit_slots": gimmick_hit_slots,
		"special_triggers": special_triggers,
	}


func _arm_special_entries(entries: Array[Dictionary]) -> void:
	for entry in entries:
		var tile_value = entry.get("tile", {})
		if tile_value is not Dictionary:
			continue
		var tile: Dictionary = tile_value
		if tile.is_empty():
			continue
		_arm_tile_at_slot(int(tile.get("slot_index", -1)), str(entry.get("source_color", "")))


func _arm_tile_at_slot(slot_index: int, source_color: String) -> void:
	if slot_index < 0 or slot_index >= _slot_tiles.size():
		return
	if not _is_persistent_special(str(_slot_tiles[slot_index].get("kind", ""))):
		return
	var tile := _slot_tiles[slot_index]
	tile["armed"] = true
	tile["source_color"] = source_color
	_slot_tiles[slot_index] = tile
	_refresh_armed_tile_visual(slot_index)


func _disarm_tile_at_slot(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= _slot_tiles.size():
		return
	var tile := _slot_tiles[slot_index]
	tile["armed"] = false
	tile["source_color"] = ""
	_slot_tiles[slot_index] = tile


func _has_armed_specials() -> bool:
	for tile in _slot_tiles:
		if bool(tile.get("armed", false)):
			return true
	return false


func _gather_armed_tiles() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for tile in _slot_tiles:
		if bool(tile.get("armed", false)):
			result.append(tile)
	return result


func _refresh_armed_tile_visual(slot_index: int) -> void:
	if debug_fast_mode or slot_index < 0 or slot_index >= _slot_nodes.size():
		return
	var node := _slot_nodes[slot_index]
	node.modulate = Color(1.18, 1.18, 1.18, 1.0)
	node.scale = Vector2.ONE
	_refresh_tile_node(slot_index)


func _is_persistent_special(kind: String) -> bool:
	var base_kind := _base_special_kind(kind)
	return base_kind == TILE_BOMB or base_kind == TILE_ARROW or base_kind == TILE_SWORD or base_kind == TILE_POTION


func _base_special_kind(kind: String) -> String:
	match kind:
		TILE_DYNAMITE:
			return TILE_BOMB
		TILE_TRIPLE_ARROW:
			return TILE_ARROW
		TILE_DOUBLE_SWORD:
			return TILE_SWORD
		TILE_POTION_ADVANCED:
			return TILE_POTION
		_:
			return kind


func _is_advanced_kind_alias(kind: String) -> bool:
	return kind == TILE_DYNAMITE or kind == TILE_TRIPLE_ARROW or kind == TILE_DOUBLE_SWORD or kind == TILE_POTION_ADVANCED


func _display_kind_for_tile(tile: Dictionary) -> String:
	if tile == null:
		return ""
	var kind := str(tile.get("kind", ""))
	if bool(tile.get("advanced", false)):
		match _base_special_kind(kind):
			TILE_BOMB:
				return TILE_DYNAMITE
			TILE_ARROW:
				return TILE_TRIPLE_ARROW
			TILE_SWORD:
				return TILE_DOUBLE_SWORD
			TILE_POTION:
				return TILE_POTION_ADVANCED
	return _base_special_kind(kind)


func _is_advanced_special_tile(tile: Dictionary) -> bool:
	return bool(tile.get("advanced", false))


func _special_targets_for_tile(tile: Dictionary) -> Array[int]:
	var kind := _base_special_kind(str(tile.get("kind", "")))
	var slot_index := int(tile.get("slot_index", -1))
	if slot_index < 0:
		return []
	match kind:
		TILE_BOMB:
			return _dynamite_slots(slot_index) if _is_advanced_special_tile(tile) else _bomb_slots(slot_index)
		TILE_ARROW:
			return _random_extra_slots([slot_index], 12 if _is_advanced_special_tile(tile) else 6)
		TILE_SWORD:
			return _double_sword_lines(slot_index) if _is_advanced_special_tile(tile) else _best_sword_line(slot_index)
		TILE_POTION:
			return []
		_:
			return []


func _bomb_slots(center_slot: int) -> Array[int]:
	var result: Array[int] = [center_slot]
	var neighbors := _adjacent_slots(center_slot)
	neighbors.sort_custom(func(a: int, b: int) -> bool:
		return _slot_positions[center_slot].distance_to(_slot_positions[a]) < _slot_positions[center_slot].distance_to(_slot_positions[b])
	)
	for neighbor in neighbors:
		if result.size() >= 7:
			break
		result.append(neighbor)
	return result


func _dynamite_slots(center_slot: int) -> Array[int]:
	var result: Array[int] = []
	var center_column := _board_column_for_slot(center_slot)
	if center_column < 0 or center_column >= _board_columns.size():
		return _bomb_slots(center_slot)
	var first_column := maxi(center_column - 1, 0)
	var last_column := mini(center_column + 1, _board_columns.size() - 1)
	for column_index in range(first_column, last_column + 1):
		for slot_index in _as_int_list(_board_columns[column_index]):
			_add_slot_unique(result, slot_index, false)
	if result.is_empty():
		return _bomb_slots(center_slot)
	result.sort()
	return result


func _dynamite_column_center_slots(center_slot: int) -> Array[int]:
	var result: Array[int] = []
	var center_column := _board_column_for_slot(center_slot)
	if center_column < 0 or center_column >= _board_columns.size():
		return [center_slot]
	var first_column := maxi(center_column - 1, 0)
	var last_column := mini(center_column + 1, _board_columns.size() - 1)
	for column_index in range(first_column, last_column + 1):
		var column := _as_int_list(_board_columns[column_index])
		if column.is_empty():
			continue
		var closest_slot := int(column[0])
		var closest_distance := INF
		for slot_index in column:
			if slot_index < 0 or slot_index >= _slot_positions.size():
				continue
			var distance := _slot_positions[slot_index].distance_squared_to(_slot_positions[center_slot])
			if distance < closest_distance:
				closest_distance = distance
				closest_slot = slot_index
		if closest_slot >= 0 and closest_slot < _slot_tiles.size():
			result.append(closest_slot)
	return result


func _random_extra_slots(existing_slots: Array[int], count: int) -> Array[int]:
	var pool: Array[int] = []
	for slot_index in range(_slot_tiles.size()):
		if existing_slots.has(slot_index):
			continue
		pool.append(slot_index)
	pool.shuffle()
	var result: Array[int] = []
	for i in range(mini(count, pool.size())):
		result.append(pool[i])
	result.sort()
	return result


func _best_sword_line(center_slot: int) -> Array[int]:
	return _sword_line_for_axis(center_slot, _best_sword_axis(center_slot))


func _double_sword_lines(center_slot: int) -> Array[int]:
	var result: Array[int] = []
	for axis_index in range(2):
		for slot_index in _sword_line_for_axis(center_slot, axis_index):
			_add_slot_unique(result, slot_index)
	result.sort()
	return result


func _best_sword_axis(center_slot: int) -> int:
	var best_axis := 0
	var best_count := -1
	for axis_index in range(2):
		var count := _sword_line_for_axis(center_slot, axis_index).size()
		if count > best_count:
			best_count = count
			best_axis = axis_index
	return best_axis


func _sword_line_for_axis(center_slot: int, axis_index: int) -> Array[int]:
	var result: Array[int] = [center_slot]
	for direction in _sword_axis_directions(axis_index):
		for slot_index in _walk_slots_in_direction(center_slot, direction):
			_add_slot_unique(result, slot_index)
	result.sort()
	return result


func _walk_slots_in_direction(center_slot: int, direction: Vector2) -> Array[int]:
	var result: Array[int] = []
	var current_slot := center_slot
	var visited := {center_slot: true}
	while true:
		var next_slot := _next_slot_in_direction(current_slot, direction, visited)
		if next_slot == -1:
			break
		result.append(next_slot)
		visited[next_slot] = true
		current_slot = next_slot
	return result


func _next_slot_in_direction(from_slot: int, direction: Vector2, visited: Dictionary) -> int:
	var best_slot := -1
	var best_score := -99999.0
	for candidate in _adjacent_slots(from_slot):
		if visited.has(candidate):
			continue
		var offset := _slot_positions[candidate] - _slot_positions[from_slot]
		if absf(offset.x) < 4.0 or absf(offset.y) < 4.0:
			continue
		if sign(offset.x) != sign(direction.x) or sign(offset.y) != sign(direction.y):
			continue
		var alignment := offset.normalized().dot(direction)
		if alignment < 0.78:
			continue
		var score := alignment * 1000.0 + offset.length()
		if score > best_score:
			best_score = score
			best_slot = candidate
	return best_slot


func _sword_axis_directions(axis_index: int) -> Array[Vector2]:
	if axis_index == 0:
		return [Vector2(1.0, 1.0).normalized(), Vector2(-1.0, -1.0).normalized()]
	return [Vector2(1.0, -1.0).normalized(), Vector2(-1.0, 1.0).normalized()]


func _adjacent_slots(center_slot: int) -> Array[int]:
	var result: Array[int] = []
	for slot_index in range(_slot_positions.size()):
		if slot_index == center_slot:
			continue
		if _slots_adjacent(center_slot, slot_index):
			result.append(slot_index)
	return result


func _arrow_slots(center_slot: int) -> Array[int]:
	var candidates: Array[Dictionary] = []
	for slot_index in range(_slot_positions.size()):
		if slot_index == center_slot:
			continue
		candidates.append({
			"slot_index": slot_index,
			"distance": _slot_positions[center_slot].distance_to(_slot_positions[slot_index]),
		})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["distance"]) < float(b["distance"])
	)
	var result: Array[int] = [center_slot]
	for entry in candidates:
		if result.size() >= 7:
			break
		result.append(int(entry["slot_index"]))
	result.sort()
	return result


func _slots_matching_kind(kind: String) -> Array[int]:
	var result: Array[int] = []
	for slot_index in range(_slot_tiles.size()):
		if str(_slot_tiles[slot_index].get("kind", "")) == kind:
			result.append(slot_index)
	return result


func _apply_resolved_target_types(target_types: Array[int], consume_turn: bool) -> void:
	var matched_any := false
	for target_type in target_types:
		if _apply_match_block(target_type):
			matched_any = true
	_finish_resolution(matched_any, consume_turn)


func _finish_board_resolution(matched_any: bool, consume_turn: bool) -> void:
	if matched_any:
		_play_audio(_audio_target)
		_twinkle_door()
	if _all_objectives_complete():
		_enter_open_door()
		return
	if consume_turn:
		await _advance_door_turn()


func _finish_resolution(matched_any: bool, consume_turn: bool) -> void:
	if matched_any:
		_play_audio(_audio_target)
		_twinkle_door()
	if _all_objectives_complete():
		_enter_open_door()
		return
	if consume_turn:
		_commit_door_turn_tick()


func _advance_door_turn() -> void:
	_door_turn_in_progress = true
	if debug_fast_mode:
		_commit_door_turn_tick()
		_door_turn_in_progress = false
		return
	_play_audio(_audio_door_turn)
	if _timer_strip == null or _door_bead == null:
		var tree := get_tree()
		if tree != null:
			await tree.create_timer(DOOR_TURN_WINDUP_SECONDS + DOOR_TURN_HOLD_SECONDS + DOOR_TURN_SETTLE_SECONDS).timeout
		_commit_door_turn_tick()
		_door_turn_in_progress = false
		return

	_timer_strip.pivot_offset = _timer_strip.size * 0.5
	_door_bead.pivot_offset = _door_bead.size * 0.5
	var timer_start_scale := _timer_strip.scale
	var bead_start_scale := _door_bead.scale
	var tween := create_tween()
	tween.tween_property(_timer_strip, "scale", timer_start_scale * 1.24, DOOR_TURN_WINDUP_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_door_bead, "scale", bead_start_scale * 1.1, DOOR_TURN_WINDUP_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(DOOR_TURN_HOLD_SECONDS)
	tween.tween_callback(_commit_door_turn_tick)
	tween.tween_property(_timer_strip, "scale", timer_start_scale, DOOR_TURN_SETTLE_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_door_bead, "scale", bead_start_scale, DOOR_TURN_SETTLE_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tween.finished
	_door_turn_in_progress = false


func _commit_door_turn_tick() -> void:
	if _state_code != STATE_ACTIVE:
		return
	_turn_remaining = maxi(_turn_remaining - 1, 0)
	_update_timer_strip()
	_twinkle_door()
	if _turn_remaining <= 0:
		_enter_fail()
	else:
		_update_status()


func _apply_match_tile(tile: Dictionary, slot_index: int) -> bool:
	var changed := false
	for i in range(_objectives.size()):
		var objective := _objectives[i]
		var objective_target := int(objective["target_type"])
		if objective_target <= 0 or int(objective["remaining_count"]) <= 0:
			continue
		if not _is_target_match(objective_target, tile):
			continue
		objective["remaining_count"] = maxi(int(objective["remaining_count"]) - 1, 0)
		_objectives[i] = objective
		_refresh_objective(i)
		_spawn_match_fly(slot_index, objective_target)
		changed = true
	return changed


func _apply_match_block(target_type: int) -> bool:
	if target_type <= 0:
		return false
	var changed := false
	for i in range(_objectives.size()):
		var objective := _objectives[i]
		if int(objective["target_type"]) != target_type:
			continue
		if int(objective["remaining_count"]) <= 0:
			continue
		objective["remaining_count"] = maxi(int(objective["remaining_count"]) - 1, 0)
		_objectives[i] = objective
		_refresh_objective(i)
		changed = true
	return changed


func _is_target_match(target_type: int, tile: Dictionary) -> bool:
	if target_type <= 0:
		return false
	var kind := _base_special_kind(str(tile.get("kind", "")))
	if target_type >= 1 and target_type <= 4:
		return BASIC_TILE_KINDS.has(kind) and target_type == int(TARGET_ID_BY_KIND.get(kind, 0))
	if target_type >= 5 and target_type <= 8:
		return target_type == int(TARGET_ID_BY_KIND.get(kind, 0)) and _special_family(kind) != ""
	if target_type >= 9 and target_type <= 12:
		var normal_target := int(TARGET_ID_BY_KIND.get(kind, 0))
		return bool(tile.get("advanced", false)) and normal_target >= 5 and target_type == normal_target + 4
	if target_type == 13:
		return int(tile.get("gimmick_type", 0)) == GIMMICK_LOCK
	if target_type == 14:
		return int(tile.get("gimmick_type", 0)) == 28 or kind == TILE_CANNON
	if target_type >= 15 and target_type <= 17:
		return target_type == _target_id_for_special_block_kind(kind)
	return false


func _target_id_for_special_block_kind(kind: String) -> int:
	match kind:
		TILE_SKULL:
			return 15
		TILE_BUBBLE:
			return 16
		TILE_IGNITION:
			return 17
		_:
			return 0


func _door_hit_slots_for_destroyed(slots: Array[int]) -> Array[int]:
	var result: Array[int] = []
	for destroyed_slot in slots:
		for i in range(_slot_tiles.size()):
			if result.has(i):
				continue
			var tile := _slot_tiles[i]
			if int(tile.get("gimmick_type", 0)) != GIMMICK_DOOR:
				continue
			if _slots_adjacent(destroyed_slot, i):
				result.append(i)
	return result


func _apply_door_hit(slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= _slot_tiles.size():
		return false
	var tile := _slot_tiles[slot_index]
	if int(tile.get("gimmick_type", 0)) != GIMMICK_DOOR:
		return false
	tile["gimmick_hits_remaining"] = maxi(int(tile.get("gimmick_hits_remaining", DOOR_CLOSE_HITS)) - 1, 0)
	if int(tile.get("gimmick_hits_remaining", 0)) > 0:
		_slot_tiles[slot_index] = tile
		_refresh_tile_node(slot_index)
		var hit_node := _slot_nodes[slot_index]
		hit_node.modulate = Color(1.2, 1.14, 0.86, 1.0)
		var hit_tween := create_tween()
		hit_tween.tween_property(hit_node, "modulate", Color.WHITE, 0.16)
		return false
	tile["gimmick_type"] = 0
	tile["runtime_marker"] = 0
	tile["door_closed"] = true
	tile["kind"] = _closed_door_kind(slot_index)
	tile["advanced"] = false
	tile["armed"] = false
	tile["source_color"] = ""
	_slot_tiles[slot_index] = tile
	_refresh_tile_node(slot_index)
	var matched_chain_target := _apply_match_block(13)
	if matched_chain_target:
		_spawn_match_fly(slot_index, 13)
	var node := _slot_nodes[slot_index]
	node.scale = Vector2(1.18, 1.18)
	var tween := create_tween()
	tween.tween_property(node, "scale", Vector2.ONE, 0.16)
	return matched_chain_target


func _start_active_door_fx() -> void:
	if debug_fast_mode or _door_center_effect == null:
		return
	_stop_door_idle_pulse()
	_door_center_effect.modulate.a = 0.0
	_door_center_effect.scale = Vector2.ONE
	_door_idle_tween = create_tween()
	_door_idle_tween.set_loops()
	_door_idle_tween.tween_property(_door_center_effect, "modulate:a", 0.86, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_door_idle_tween.parallel().tween_property(_door_center_effect, "scale", Vector2(1.06, 1.06), 0.22)
	_door_idle_tween.tween_interval(0.22)
	_door_idle_tween.tween_property(_door_center_effect, "modulate:a", 0.0, 0.44).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_door_idle_tween.parallel().tween_property(_door_center_effect, "scale", Vector2.ONE, 0.44)
	_door_idle_tween.tween_interval(0.45)


func _stop_door_idle_pulse() -> void:
	if _door_idle_tween != null and _door_idle_tween.is_valid():
		_door_idle_tween.kill()
	_door_idle_tween = null


func _play_intro_board_spawn() -> void:
	if debug_fast_mode or not intro_spawn_enabled:
		return
	for i in range(_slot_nodes.size()):
		var node := _slot_nodes[i]
		node.modulate.a = 0.0
		node.scale = Vector2(0.82, 0.82)
		var tween := create_tween()
		tween.tween_interval(0.72 + float(i) * 0.012)
		tween.tween_property(node, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(node, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _closed_door_kind(slot_index: int) -> String:
	var sequence := [TILE_RED, TILE_BLUE, TILE_GREEN, TILE_YELLOW]
	return sequence[slot_index % sequence.size()]


func _refill_slots(slots: Array[int]) -> void:
	_resolve_board_break_and_refill(slots, [])


func _resolve_board_break_and_refill(destroyed_slots: Array[int], special_triggers: Array[Dictionary] = []) -> void:
	_last_destroyed_slots = destroyed_slots.duplicate()
	_last_destroyed_slots.sort()
	_last_refill_slots.clear()
	_last_special_triggers = special_triggers.duplicate(true)
	_play_special_clear_effects(_last_special_triggers)
	await _wait_board_phase("special", _special_effect_wait_seconds(_last_special_triggers))
	_spawn_break_ghosts(_last_destroyed_slots)
	await _wait_board_phase("clear", BOARD_CLEAR_SETTLE_SECONDS if not _last_destroyed_slots.is_empty() else 0.0)
	var affected_slots: Array[int] = []
	for column_variant in _board_columns:
		var column_slots := _as_int_list(column_variant)
		var column_has_destroyed := false
		for slot_index in column_slots:
			if destroyed_slots.has(slot_index):
				column_has_destroyed = true
				break
		if not column_has_destroyed:
			continue
		for slot_index in column_slots:
			if not affected_slots.has(slot_index):
				affected_slots.append(slot_index)
		var survivors: Array[Dictionary] = []
		for slot_index in column_slots:
			if destroyed_slots.has(slot_index):
				continue
			survivors.append((_slot_tiles[slot_index] as Dictionary).duplicate(true))
		var survivor_index := survivors.size() - 1
		for column_index in range(column_slots.size() - 1, -1, -1):
			var target_slot := int(column_slots[column_index])
			var tile: Dictionary
			if survivor_index >= 0:
				tile = survivors[survivor_index].duplicate(true)
				survivor_index -= 1
			else:
				tile = _make_generated_tile(target_slot)
				_last_refill_slots.append(target_slot)
			tile["slot_index"] = target_slot
			tile["row"] = _board_row_for_slot(target_slot)
			tile["col"] = _board_column_for_slot(target_slot)
			_slot_tiles[target_slot] = tile
	affected_slots.sort()
	_last_refill_slots.sort()
	for slot_index in affected_slots:
		_refresh_tile_node(slot_index)
	_animate_column_refill(affected_slots)
	await _wait_board_phase("refill", BOARD_REFILL_SETTLE_SECONDS if not affected_slots.is_empty() else 0.0)


func _special_effect_wait_seconds(special_triggers: Array[Dictionary]) -> float:
	if debug_fast_mode:
		return 0.0
	var wait_seconds := 0.0
	for trigger in special_triggers:
		var display_kind := str(trigger.get("display_kind", trigger.get("kind", "")))
		match _base_special_kind(display_kind):
			TILE_BOMB:
				wait_seconds = maxf(wait_seconds, BOMB_EFFECT_SETTLE_SECONDS)
			TILE_ARROW:
				wait_seconds = maxf(wait_seconds, ARROW_EFFECT_SETTLE_SECONDS)
			TILE_RAINBOW:
				wait_seconds = maxf(wait_seconds, RAINBOW_EFFECT_SETTLE_SECONDS)
	return wait_seconds


func _make_generated_tile(slot_index: int) -> Dictionary:
	var kind := str(REFILL_KIND_SEQUENCE[_refill_index % REFILL_KIND_SEQUENCE.size()])
	_refill_index += 1
	return _make_board_tile(slot_index, kind, _refill_index)


func _spawn_break_ghosts(slots: Array[int]) -> void:
	if debug_fast_mode:
		return
	_play_audio(_audio_break)
	for slot_index in slots:
		if slot_index < 0 or slot_index >= _slot_nodes.size():
			continue
		var host := _slot_nodes[slot_index]
		var ghost := host.duplicate()
		ghost.name = "BreakGhost%d" % slot_index
		ghost.position = host.position
		ghost.size = host.size
		ghost.pivot_offset = host.pivot_offset
		ghost.z_index = 40
		_effects_layer.add_child(ghost)
		var tween := create_tween()
		tween.tween_property(ghost, "scale", Vector2(1.32, 1.32), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(ghost, "modulate:a", 0.0, 0.18)
		tween.tween_callback(ghost.queue_free)
		_spawn_tile_break_burst(slot_index)


func _play_special_clear_effects(triggers: Array[Dictionary]) -> void:
	if debug_fast_mode:
		return
	for trigger in triggers:
		var slot_index := int(trigger.get("slot_index", -1))
		var display_kind := str(trigger.get("display_kind", trigger.get("kind", "")))
		var kind := _base_special_kind(display_kind)
		var targets := _as_int_list(trigger.get("targets", []))
		match kind:
			TILE_BOMB:
				_play_audio(_audio_bomb)
				if bool(trigger.get("advanced", false)):
					for center_slot in _dynamite_column_center_slots(slot_index):
						_spawn_bomb_effect(center_slot)
				else:
					_spawn_bomb_effect(slot_index)
			TILE_ARROW:
				_play_audio(_audio_arrow)
				_spawn_arrow_effect(slot_index, targets)
			TILE_RAINBOW:
				_spawn_special_ring(slot_index, Color(0.5, 0.9, 1.0, 0.9), 240.0)


func _spawn_special_ring(slot_index: int, color: Color, final_size: float) -> void:
	if slot_index < 0 or slot_index >= _slot_positions.size():
		return
	var start_size := Vector2(84.0, 84.0)
	var ring := _make_texture_rect("SpecialClearRing%d" % slot_index, _slot_positions[slot_index] - start_size * 0.5, start_size, "questrenewal", "quest_center_effect.png")
	ring.z_index = 52
	ring.modulate = color
	_effects_layer.add_child(ring)
	var target_size := Vector2(final_size, final_size)
	var tween := create_tween()
	tween.tween_property(ring, "position", _slot_positions[slot_index] - target_size * 0.5, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(ring, "size", target_size, 0.28)
	tween.parallel().tween_property(ring, "modulate:a", 0.0, 0.28)
	tween.tween_callback(ring.queue_free)


func _spawn_bomb_effect(center_slot: int) -> void:
	if center_slot < 0 or center_slot >= _slot_positions.size():
		return
	if _bomb_effect_frames == null:
		_spawn_special_ring(center_slot, Color(1.0, 0.48, 0.16, 0.95), 210.0)
		return
	var effect := AnimatedSprite2D.new()
	effect.name = "BombClearEffect%d" % center_slot
	effect.sprite_frames = _bomb_effect_frames
	effect.animation = "default"
	effect.centered = true
	effect.position = _slot_positions[center_slot]
	effect.z_index = 53
	effect.scale = BOMB_EFFECT_BASE_SCALE
	_effects_layer.add_child(effect)
	var duration := 0.45
	var fps := _bomb_effect_frames.get_animation_speed("default")
	var frame_count := _bomb_effect_frames.get_frame_count("default")
	if fps > 0.0 and frame_count > 0:
		duration = maxf(float(frame_count) / fps, 0.12)
	_update_bomb_effect_scale(effect)
	effect.frame_changed.connect(func() -> void:
		if is_instance_valid(effect):
			_update_bomb_effect_scale(effect)
	)
	effect.play("default")
	var tween := create_tween()
	tween.tween_interval(duration)
	tween.tween_callback(effect.queue_free)


func _update_bomb_effect_scale(effect: AnimatedSprite2D) -> void:
	if effect == null or effect.sprite_frames == null:
		return
	var animation_name: StringName = effect.animation if effect.animation != &"" else &"default"
	if not effect.sprite_frames.has_animation(animation_name):
		return
	var frame_count := effect.sprite_frames.get_frame_count(animation_name)
	if frame_count <= 0:
		effect.scale = BOMB_EFFECT_BASE_SCALE
		return
	var frame_index := clampi(effect.frame, 0, frame_count - 1)
	if frame_index < BOMB_EFFECT_GROWTH_START_FRAME:
		effect.scale = BOMB_EFFECT_BASE_SCALE
		return
	var final_hold_start := maxi(frame_count - BOMB_EFFECT_FINAL_HOLD_FRAMES, 0)
	if frame_index >= final_hold_start:
		effect.scale = BOMB_EFFECT_MAX_SCALE
		return
	var growth_span := maxi(final_hold_start - BOMB_EFFECT_GROWTH_START_FRAME, 1)
	var progress := float(frame_index - BOMB_EFFECT_GROWTH_START_FRAME + 1) / float(growth_span)
	effect.scale = BOMB_EFFECT_BASE_SCALE.lerp(BOMB_EFFECT_MAX_SCALE, clampf(progress, 0.0, 1.0))


func _spawn_arrow_effect(slot_index: int, targets: Array[int]) -> void:
	if slot_index < 0 or slot_index >= _slot_positions.size():
		return
	if _arrow_effect_texture == null:
		_spawn_arrow_clear_effect(slot_index, targets)
		return
	var start_pos := _slot_positions[slot_index]
	for target_slot in targets:
		if target_slot < 0 or target_slot >= _slot_positions.size() or target_slot == slot_index:
			continue
		var arrow := Sprite2D.new()
		arrow.name = "ArrowClearEffect%d_%d" % [slot_index, target_slot]
		arrow.texture = _arrow_effect_texture
		arrow.centered = true
		arrow.modulate = Color(1.0, 1.0, 1.0, 0.95)
		arrow.z_index = 53
		arrow.position = start_pos
		var target_pos := _slot_positions[target_slot]
		var direction := target_pos - start_pos
		if direction.length_squared() > 0.001:
			arrow.rotation = direction.angle()
		_effects_layer.add_child(arrow)
		var travel := clampf(start_pos.distance_to(target_pos) / 1450.0, 0.12, 0.24)
		var tween := create_tween()
		tween.parallel().tween_property(arrow, "position", target_pos, travel)
		tween.parallel().tween_property(arrow, "modulate:a", 0.0, travel)
		tween.tween_callback(arrow.queue_free)


func _spawn_arrow_clear_effect(slot_index: int, targets: Array[int]) -> void:
	if slot_index < 0 or slot_index >= _slot_positions.size():
		return
	var start_pos := _slot_positions[slot_index]
	for target_slot in targets:
		if target_slot < 0 or target_slot >= _slot_positions.size() or target_slot == slot_index:
			continue
		var shot := Line2D.new()
		shot.name = "ArrowClearLine%d_%d" % [slot_index, target_slot]
		shot.width = 7.0
		shot.default_color = Color(1.0, 0.9, 0.34, 0.92)
		shot.begin_cap_mode = Line2D.LINE_CAP_ROUND
		shot.end_cap_mode = Line2D.LINE_CAP_ROUND
		shot.z_index = 53
		shot.add_point(start_pos)
		shot.add_point(_slot_positions[target_slot])
		_effects_layer.add_child(shot)
		var tween := create_tween()
		tween.tween_property(shot, "modulate:a", 0.0, 0.22)
		tween.tween_callback(shot.queue_free)


func _spawn_tile_break_burst(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= _slot_positions.size():
		return
	var center := _slot_positions[slot_index]
	var texture := _frame_texture("reward", "marblelight2.png")
	for i in range(4):
		var spark := TextureRect.new()
		spark.name = "TileBreakSpark%d_%d" % [slot_index, i]
		spark.size = Vector2(24.0, 24.0)
		spark.position = center - spark.size * 0.5
		spark.texture = texture
		spark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		spark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		spark.z_index = 55
		spark.modulate = Color(1.0, 0.92, 0.58, 0.9)
		_effects_layer.add_child(spark)
		var angle := TAU * float(i) / 4.0 + 0.4
		var target := center + Vector2(cos(angle), sin(angle)) * 36.0 - spark.size * 0.5
		var tween := create_tween()
		tween.tween_property(spark, "position", target, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(spark, "modulate:a", 0.0, 0.2)
		tween.tween_callback(spark.queue_free)


func _animate_column_refill(slots: Array[int]) -> void:
	if debug_fast_mode:
		return
	if not slots.is_empty():
		_play_audio(_audio_fall)
	for slot_index in slots:
		if slot_index < 0 or slot_index >= _slot_nodes.size():
			continue
		var host := _slot_nodes[slot_index]
		var final_position := _slot_positions[slot_index] - BOARD_TILE_HALF_EXTENT
		var row := _board_row_for_slot(slot_index)
		host.position = final_position + Vector2(0.0, -126.0 - float(row) * 12.0)
		host.modulate.a = 0.0 if _last_refill_slots.has(slot_index) else 0.82
		var tween := create_tween()
		tween.tween_property(host, "position", final_position, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(host, "modulate:a", 1.0, 0.16)


func _spawn_match_fly(slot_index: int, target_type: int) -> void:
	if target_type <= 0:
		return
	var objective_index := _objective_index_for_target(target_type)
	if objective_index < 0:
		return
	var kind := _kind_for_target_type(target_type)
	var sprite := _make_target_fly_sprite("MatchFly%d" % slot_index, target_type, kind, _slot_positions[slot_index])
	sprite.name = "MatchFly%d" % slot_index
	_effects_layer.add_child(sprite)
	var target_pos := _target_icon_positions[objective_index]
	var tween := create_tween()
	tween.tween_property(sprite, "position", target_pos, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(sprite, "scale", Vector2(0.35, 0.35), 0.32)
	tween.tween_callback(sprite.queue_free)


func _make_target_fly_sprite(node_name: String, target_type: int, kind: String, position_value: Vector2) -> Sprite2D:
	if target_type == 13:
		var sprite := Sprite2D.new()
		sprite.name = node_name
		sprite.texture = _get_target_chain_texture()
		sprite.position = position_value
		sprite.scale = Vector2(0.72, 0.72)
		return sprite
	return _make_tile_sprite(node_name, kind, position_value, Vector2(0.56, 0.56))


func _objective_index_for_target(target_type: int) -> int:
	for i in range(_objectives.size()):
		if int(_objectives[i]["target_type"]) == target_type:
			return i
	return -1


func _kind_for_target_type(target_type: int) -> String:
	return str(TARGET_KIND_BY_ID.get(target_type, TILE_RED))


func _all_objectives_complete() -> bool:
	for objective in _objectives:
		if int(objective["remaining_count"]) > 0:
			return false
	return true


func _enter_open_door() -> void:
	if _state_code == STATE_DOOR_OPEN or _state_code == STATE_CLEAR:
		return
	_set_state(STATE_DOOR_OPEN)
	_stop_door_idle_pulse()
	_input_enabled = false
	_door_opened = true
	_update_status()
	if debug_fast_mode:
		_door_open_end()
		return
	_play_audio(_audio_open)
	var tween := create_tween()
	tween.tween_property(_door_bead, "scale", Vector2(1.18, 1.18), 0.18)
	tween.tween_property(_door_bead, "modulate:a", 0.0, 0.16)
	tween.parallel().tween_property(_door_center_effect, "modulate:a", 1.0, 0.22)
	tween.parallel().tween_property(_door_open_effect, "modulate:a", 1.0, 0.28)
	tween.parallel().tween_property(_door_open_effect, "scale", Vector2(0.55, 0.55), 0.56)
	tween.tween_callback(func(): _play_audio(_audio_crash))
	tween.tween_callback(_spawn_marble_lights)
	tween.parallel().tween_property(_door_left, "position:x", _door_left.position.x - 58.0, 0.64).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_door_right, "position:x", _door_right.position.x + 58.0, 0.64).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_door_left_column, "position:x", _door_left_column.position.x - 32.0, 0.64)
	tween.parallel().tween_property(_door_right_column, "position:x", _door_right_column.position.x + 32.0, 0.64)
	tween.tween_interval(0.35)
	tween.tween_callback(_door_open_end)


func _door_open_end() -> void:
	_set_state(STATE_CLEAR)
	_clear_reached = true
	_update_status()


func _enter_fail() -> void:
	if _state_code == STATE_FAIL:
		return
	_set_state(STATE_FAIL)
	_stop_door_idle_pulse()
	_input_enabled = false
	_failed = true
	var overlay := ColorRect.new()
	overlay.name = "FailureFade"
	overlay.position = Vector2.ZERO
	overlay.size = VIEW_SIZE
	overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	_canvas.add_child(overlay)
	var tween := create_tween()
	tween.tween_property(overlay, "color:a", 0.55, 0.35)
	_update_status()


func _spawn_marble_lights() -> void:
	var texture := _frame_texture("reward", "marblelight2.png")
	var center := _door_orb_center
	for i in range(6):
		var sprite := TextureRect.new()
		sprite.name = "MarbleLight%d" % i
		sprite.size = Vector2(52.0, 52.0)
		sprite.position = center - sprite.size * 0.5
		sprite.texture = texture
		sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_effects_layer.add_child(sprite)
		var angle := TAU * float(i) / 6.0
		var target := center + Vector2(cos(angle), sin(angle)) * 124.0 - sprite.size * 0.5
		var tween := create_tween()
		tween.tween_property(sprite, "position", target, 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(sprite, "modulate:a", 0.0, 0.62)
		tween.tween_callback(sprite.queue_free)


func _twinkle_door() -> void:
	if _state_code != STATE_ACTIVE:
		return
	if _door_idle_tween != null and _door_idle_tween.is_valid():
		return
	_door_center_effect.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(_door_center_effect, "modulate:a", 0.8, 0.1)
	tween.tween_interval(0.18)
	tween.tween_property(_door_center_effect, "modulate:a", 0.0, 0.28)


func _refresh_all_objectives() -> void:
	for i in range(_objectives.size()):
		_refresh_objective(i)


func _refresh_objective(index: int) -> void:
	var objective := _objectives[index]
	var remaining := int(objective["remaining_count"])
	_count_strips[index].text = str(remaining)
	_check_marks[index].visible = remaining <= 0
	_count_strips[index].visible = remaining > 0


func _update_timer_strip() -> void:
	if _timer_strip != null:
		_timer_strip.text = str(maxi(_turn_remaining, 0))


func _update_status() -> void:
	if _status_label == null or _state_label == null:
		return
	match _state_code:
		STATE_ACTIVE:
			_status_label.text = "GAME MODE %d" % _configured_game_mode
		STATE_DOOR_OPEN:
			_status_label.text = "DOOR OPEN"
		STATE_CLEAR:
			_status_label.text = "CLEAR"
		STATE_FAIL:
			_status_label.text = "FAIL"
		_:
			_status_label.text = "STATE %d" % _state_code
	_state_label.text = "STATE %d  TURN %d" % [_state_code, _turn_remaining]


func _make_shadow_label(node_name: String, position_value: Vector2, size_value: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.name = node_name
	label.position = position_value
	label.size = size_value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.04, 0.035, 0.04, 0.95))
	label.add_theme_constant_override("outline_size", 4)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _make_target_icon(node_name: String, target_type: int, kind: String, position_value: Vector2) -> Sprite2D:
	if target_type == 13:
		var icon := Sprite2D.new()
		icon.name = node_name
		icon.texture = _get_target_chain_texture()
		icon.position = position_value
		icon.scale = Vector2(0.95, 0.95)
		icon.set_meta("target_sprite", "lock_block_0")
		return icon
	return _make_tile_sprite(node_name, kind, position_value, Vector2(0.72, 0.72))


func _make_tile_sprite(node_name: String, kind: String, position_value: Vector2, scale_multiplier: Vector2) -> Sprite2D:
	return _make_tile_visual_sprite(node_name, kind, "normal", position_value, scale_multiplier)


func _make_tile_visual_sprite(node_name: String, kind: String, visual_state: String, position_value: Vector2, scale_multiplier: Vector2) -> Sprite2D:
	var template := _tile_visual_template(kind, visual_state)
	if not template.is_empty():
		return _make_sprite_from_template(node_name, template, position_value, scale_multiplier)
	if visual_state != "normal":
		return _make_tile_visual_sprite(node_name, kind, "normal", position_value, scale_multiplier)
	return _make_frame_sprite(node_name, kind, position_value, scale_multiplier)


func _has_tile_visual_template(kind: String, visual_state: String) -> bool:
	return not _tile_visual_template(kind, visual_state).is_empty()


func _tile_visual_template(kind: String, visual_state: String) -> Dictionary:
	var template := _raw_tile_visual_template(kind, visual_state)
	if template.is_empty():
		return template
	if not _is_normalized_special_visual_kind(kind):
		return template
	var target_size := SPECIAL_TILE_NORMAL_TARGET_SIZE
	if visual_state == "selected":
		target_size = SPECIAL_TILE_SELECTED_TARGET_SIZE
	elif visual_state == "activated":
		target_size = SPECIAL_TILE_ACTIVATED_TARGET_SIZE
	return _normalize_template_visual_size(template, target_size)


func _raw_tile_visual_template(kind: String, visual_state: String) -> Dictionary:
	if visual_state == "activated":
		if BATTLE_ACTIVATED_NODE_BY_KIND.has(kind):
			return _battle_template(str(BATTLE_ACTIVATED_NODE_BY_KIND[kind]))
		if BLOCK_TYPE_ACTIVATED_NODE_BY_KIND.has(kind):
			return _block_type_template(str(BLOCK_TYPE_ACTIVATED_NODE_BY_KIND[kind]))
	elif visual_state == "selected":
		if BATTLE_SELECTED_NODE_BY_KIND.has(kind):
			return _battle_template(str(BATTLE_SELECTED_NODE_BY_KIND[kind]))
		if BLOCK_TYPE_SELECTED_NODE_BY_KIND.has(kind):
			return _block_type_template(str(BLOCK_TYPE_SELECTED_NODE_BY_KIND[kind]))
	if BATTLE_NODE_BY_KIND.has(kind):
		return _battle_template(str(BATTLE_NODE_BY_KIND[kind]))
	if BLOCK_TYPE_NODE_BY_KIND.has(kind):
		return _block_type_template(str(BLOCK_TYPE_NODE_BY_KIND[kind]))
	return {}


func _is_normalized_special_visual_kind(kind: String) -> bool:
	return kind == TILE_BOMB \
		or kind == TILE_DYNAMITE \
		or kind == TILE_ARROW \
		or kind == TILE_TRIPLE_ARROW \
		or kind == TILE_SWORD \
		or kind == TILE_DOUBLE_SWORD \
		or kind == TILE_POTION \
		or kind == TILE_POTION_ADVANCED


func _make_frame_sprite(node_name: String, kind: String, position_value: Vector2, scale_multiplier: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = node_name
	sprite.position = position_value
	var frame_name := str(BLOCK_FRAME_BY_KIND.get(kind, BLOCK_FRAME_BY_KIND[TILE_RED]))
	sprite.texture = _frame_texture("block", frame_name)
	sprite.scale = Vector2(1.44, 1.44) * scale_multiplier
	sprite.set_meta("frame_set", "block")
	sprite.set_meta("frame_name", frame_name)
	return sprite


func _make_sprite_from_template(node_name: String, template: Dictionary, position_value: Vector2, scale_multiplier: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = node_name
	sprite.position = position_value
	sprite.texture = template.get("texture", _blank_texture)
	sprite.scale = (template.get("scale", Vector2.ONE) as Vector2) * scale_multiplier
	sprite.rotation = float(template.get("rotation", 0.0))
	sprite.offset = template.get("offset", Vector2.ZERO)
	sprite.centered = true
	return sprite


func _make_battle_sprite(node_name: String, node_path: String, position_value: Vector2, scale_multiplier: Vector2) -> Sprite2D:
	var template := _battle_template(node_path)
	var sprite := _make_sprite_from_template(node_name, template, position_value, scale_multiplier)
	sprite.set_meta("battle_template_node", node_path)
	return sprite


func _battle_template(node_path: String) -> Dictionary:
	if _battle_template_cache.has(node_path):
		return (_battle_template_cache[node_path] as Dictionary).duplicate(true)
	var root := BATTLE_TEMPLATE_SCENE.instantiate()
	if root == null:
		_missing_assets["battle:%s" % node_path] = true
		return {}
	var sprite := root.get_node_or_null(node_path) as Sprite2D
	if sprite == null:
		root.free()
		_missing_assets["battle:%s" % node_path] = true
		return {}
	var template := {
		"texture": sprite.texture,
		"scale": sprite.scale,
		"rotation": sprite.rotation,
		"offset": sprite.offset,
	}
	root.free()
	_battle_template_cache[node_path] = template.duplicate(true)
	return template


func _block_type_template(node_path: String) -> Dictionary:
	if _block_type_template_cache.has(node_path):
		return (_block_type_template_cache[node_path] as Dictionary).duplicate(true)
	var root := BLOCK_TYPE_TEMPLATE_SCENE.instantiate()
	if root == null:
		_missing_assets["block_type:%s" % node_path] = true
		return {}
	var sprite := root.get_node_or_null(node_path) as Sprite2D
	if sprite == null:
		root.free()
		_missing_assets["block_type:%s" % node_path] = true
		return {}
	var template := {
		"texture": sprite.texture,
		"scale": sprite.scale,
		"rotation": sprite.rotation,
		"offset": sprite.offset,
	}
	root.free()
	_block_type_template_cache[node_path] = template.duplicate(true)
	return template


func _normalize_template_visual_size(template: Dictionary, target_size: float) -> Dictionary:
	if template.is_empty() or template.get("texture", null) == null:
		return template
	var texture := template.get("texture") as Texture2D
	if texture == null:
		return template
	var size := texture.get_size()
	if size.x <= 0.0 or size.y <= 0.0:
		return template
	var normalized := template.duplicate(true)
	var current_scale: Vector2 = normalized.get("scale", Vector2.ONE)
	var current_size := maxf(size.x * absf(current_scale.x), size.y * absf(current_scale.y))
	if current_size <= 0.0:
		return normalized
	var fit := target_size / current_size
	normalized["scale"] = current_scale * fit
	normalized["offset"] = Vector2.ZERO
	return normalized


func _make_texture_rect(node_name: String, position_value: Vector2, size_value: Vector2, frame_set: String, frame_name: String) -> TextureRect:
	var node := TextureRect.new()
	node.name = node_name
	node.position = position_value
	node.size = size_value
	node.texture = _frame_texture(frame_set, frame_name)
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_SCALE
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.set_meta("frame_set", frame_set)
	node.set_meta("frame_name", frame_name)
	return node


func _make_number_strip(node_name: String, prefix: String, position_value: Vector2, width_value: float) -> Control:
	var strip := Control.new()
	strip.name = node_name
	strip.position = position_value
	strip.size = Vector2(width_value, 32.0)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.set_meta("number_prefix", prefix)
	return strip


func _set_number_strip(strip: Control, prefix: String, value: String) -> void:
	for child in strip.get_children():
		strip.remove_child(child)
		child.free()
	var symbols: Array[String] = []
	for index in range(value.length()):
		symbols.append(value.substr(index, 1))
	if symbols.is_empty():
		symbols.append("0")
	var x := 0.0
	for symbol in symbols:
		var frame_name := _number_frame_name(prefix, symbol)
		var digit := TextureRect.new()
		digit.name = "Digit_%s" % symbol
		digit.position = Vector2(x, 0.0)
		digit.size = Vector2(20.0, 28.0)
		digit.texture = _frame_texture("number", frame_name)
		digit.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		digit.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		digit.mouse_filter = Control.MOUSE_FILTER_IGNORE
		digit.set_meta("frame_set", "number")
		digit.set_meta("frame_name", frame_name)
		strip.add_child(digit)
		x += 18.0


func _number_frame_name(prefix: String, symbol: String) -> String:
	if symbol == "-":
		return "%sminus.png" % prefix
	if symbol == "+":
		return "%splus.png" % prefix
	return "%s%s.png" % [prefix, symbol]


func _load_frame_sets() -> void:
	for key in FRAME_TEXTURES.keys():
		var texture := FRAME_TEXTURES[key] as Texture2D
		if texture != null:
			_atlas_images[key] = texture.get_image()
	for source_name in BLOCK_SOURCE_TEXTURES.keys():
		var texture := BLOCK_SOURCE_TEXTURES[source_name] as Texture2D
		if texture != null:
			_atlas_images[source_name] = texture.get_image()
	for key in FRAME_JSON_PATHS.keys():
		_frame_sets[key] = _read_frame_set(str(FRAME_JSON_PATHS[key]))


func _read_frame_set(path: String) -> Dictionary:
	var raw_text := FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(raw_text)
	var result := {}
	if typeof(data) != TYPE_DICTIONARY:
		return result
	for entry: Variant in data.get("sprites", []):
		if entry is Dictionary:
			var sprite_name := str((entry as Dictionary).get("sprite_name", ""))
			if sprite_name != "":
				result[sprite_name] = entry
	return result


func _frame_texture(frame_set: String, sprite_name: String) -> Texture2D:
	var cache_key := "%s:%s" % [frame_set, sprite_name]
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key]
	var frame_data: Dictionary = _frame_sets.get(frame_set, {}).get(sprite_name, {})
	if frame_data.is_empty():
		_missing_assets[cache_key] = true
		_texture_cache[cache_key] = _blank_texture
		return _blank_texture
	var texture := _texture_from_frame_data(frame_set, frame_data)
	_texture_cache[cache_key] = texture
	return texture


func _texture_from_frame_data(frame_set: String, frame_data: Dictionary) -> Texture2D:
	var rect := _rect_values(frame_data)
	var source := _source_values(frame_data)
	var original := _original_values(frame_data)
	var rotated := bool(frame_data.get("rotated", false))
	var crop_width := rect[2]
	var crop_height := rect[3]
	if rotated:
		crop_width = source[3] if source[3] > 0 else rect[3]
		crop_height = source[2] if source[2] > 0 else rect[2]
	var atlas_key := frame_set
	if frame_set == "block":
		atlas_key = str(frame_data.get("source_texture", ""))
	var atlas_image: Image = _atlas_images.get(atlas_key)
	if atlas_image == null:
		_missing_assets["atlas:%s" % atlas_key] = true
		return _blank_texture
	var cropped := atlas_image.get_region(Rect2i(rect[0], rect[1], crop_width, crop_height))
	var final_image := cropped
	if rotated:
		final_image = _rotate_image_ccw(cropped)
	var target_width := original[0] if original[0] > 0 else final_image.get_width()
	var target_height := original[1] if original[1] > 0 else final_image.get_height()
	if target_width != final_image.get_width() or target_height != final_image.get_height() or source[0] != 0 or source[1] != 0:
		var padded := Image.create(target_width, target_height, false, Image.FORMAT_RGBA8)
		padded.fill(Color(0.0, 0.0, 0.0, 0.0))
		padded.blit_rect(final_image, Rect2i(0, 0, final_image.get_width(), final_image.get_height()), Vector2i(source[0], source[1]))
		final_image = padded
	return ImageTexture.create_from_image(final_image)


func _rect_values(frame_data: Dictionary) -> Array[int]:
	var rect = frame_data.get("rect", {})
	if rect is Array and rect.size() >= 4:
		return [int(rect[0]), int(rect[1]), int(rect[2]), int(rect[3])]
	if rect is Dictionary:
		return [int(rect.get("x", 0)), int(rect.get("y", 0)), int(rect.get("w", 0)), int(rect.get("h", 0))]
	return [0, 0, 0, 0]


func _source_values(frame_data: Dictionary) -> Array[int]:
	var source = frame_data.get("source_color_rect", {})
	if source is Array and source.size() >= 4:
		return [int(source[0]), int(source[1]), int(source[2]), int(source[3])]
	if source is Dictionary:
		return [int(source.get("x", 0)), int(source.get("y", 0)), int(source.get("w", 0)), int(source.get("h", 0))]
	return [0, 0, 0, 0]


func _original_values(frame_data: Dictionary) -> Array[int]:
	var size_data = frame_data.get("original_size", {})
	if size_data is Array and size_data.size() >= 2:
		return [int(size_data[0]), int(size_data[1])]
	if size_data is Dictionary:
		return [int(size_data.get("w", 0)), int(size_data.get("h", 0))]
	return [0, 0]


func _rotate_image_ccw(image: Image) -> Image:
	var rotated := Image.create(image.get_height(), image.get_width(), false, Image.FORMAT_RGBA8)
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			rotated.set_pixel(y, image.get_width() - 1 - x, image.get_pixel(x, y))
	return rotated


func _make_blank_texture() -> Texture2D:
	var image := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	image.fill(Color(1.0, 0.0, 1.0, 0.2))
	return ImageTexture.create_from_image(image)


func _get_target_chain_texture() -> Texture2D:
	if _target_chain_texture != null:
		return _target_chain_texture
	var image := Image.load_from_file(ProjectSettings.globalize_path(TARGET_CHAIN_IMAGE_PATH))
	if image == null:
		_missing_assets[TARGET_CHAIN_IMAGE_PATH] = true
		return _blank_texture
	_target_chain_texture = ImageTexture.create_from_image(image)
	return _target_chain_texture


func _play_audio(player: AudioStreamPlayer) -> void:
	if player != null and not debug_fast_mode:
		player.stop()
		player.play()


func debug_ready_state() -> Dictionary:
	return debug_get_state()


func debug_configure_from_mission_payload(payload: Dictionary) -> bool:
	return configure_from_mission_payload(payload)


func debug_get_state() -> Dictionary:
	var remaining: Array[int] = []
	var target_types: Array[int] = []
	var initial_counts: Array[int] = []
	for objective in _objectives:
		target_types.append(int(objective["target_type"]))
		remaining.append(int(objective["remaining_count"]))
		initial_counts.append(int(objective["initial_count"]))
	var door_slots: Array[Dictionary] = []
	for tile in _slot_tiles:
		if _initial_door_slots.has(int(tile["slot_index"])) or int(tile.get("runtime_marker", 0)) == 10 or int(tile.get("gimmick_type", 0)) == GIMMICK_DOOR:
			door_slots.append({
				"slot_index": int(tile["slot_index"]),
				"gimmick_type": int(tile.get("gimmick_type", 0)),
				"runtime_marker": int(tile.get("runtime_marker", 0)),
				"hits_remaining": int(tile.get("gimmick_hits_remaining", 0)),
				"door_closed": bool(tile.get("door_closed", false)),
				"kind": str(tile.get("kind", "")),
			})
	return {
		"game_mode": _configured_game_mode,
		"state_code": _state_code,
		"state_history": _state_history.duplicate(),
		"turn_limit": _turn_limit,
		"turn_remaining": _turn_remaining,
		"resolution_in_progress": _resolution_in_progress,
		"door_turn_in_progress": _door_turn_in_progress,
		"board_resolution_phase": _board_resolution_phase,
		"pending_resolution_wait_seconds": _pending_resolution_wait_seconds,
		"active_resolution_wait_seconds": _active_resolution_wait_seconds,
		"target_types": target_types,
		"initial_counts": initial_counts,
		"remaining_counts": remaining,
		"door_opened": _door_opened,
		"clear_reached": _clear_reached,
		"failed": _failed,
		"mission_payload_applied": not _mission_payload.is_empty(),
		"door_gimmick_id": GIMMICK_DOOR,
		"devil_timed_ids": DEVIL_TIMED_IDS,
		"door_slots": door_slots,
		"view_size": _vector2_array(VIEW_SIZE),
		"board_grid_position": _vector2_array(_board_grid_position()),
		"board_first_slot_position": _vector2_array(_slot_positions[0] if not _slot_positions.is_empty() else Vector2.ZERO),
		"board_last_slot_position": _vector2_array(_slot_positions[_slot_positions.size() - 1] if not _slot_positions.is_empty() else Vector2.ZERO),
		"board_slot_positions": _vector2_array_list(_slot_positions),
		"board_columns": _board_columns.duplicate(true),
		"board_tile_bounds": _board_tile_bounds_map(),
		"board_tiles": _debug_board_tiles(),
		"selection": _selection.duplicate(),
		"last_destroyed_slots": _last_destroyed_slots.duplicate(),
		"last_refill_slots": _last_refill_slots.duplicate(),
		"last_special_triggers": _last_special_triggers.duplicate(true),
		"door_orb_center": _vector2_array(_door_orb_center),
		"missing_assets": _missing_assets.keys(),
	}


func _debug_board_tiles() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for tile in _slot_tiles:
		result.append({
			"slot_index": int(tile.get("slot_index", -1)),
			"row": int(tile.get("row", 0)),
			"col": int(tile.get("col", 0)),
			"kind": str(tile.get("kind", "")),
			"display_kind": _display_kind_for_tile(tile),
			"advanced": bool(tile.get("advanced", false)),
			"armed": bool(tile.get("armed", false)),
			"source_color": str(tile.get("source_color", "")),
			"generation": int(tile.get("generation", 0)),
			"gimmick_type": int(tile.get("gimmick_type", 0)),
			"runtime_marker": int(tile.get("runtime_marker", 0)),
			"door_closed": bool(tile.get("door_closed", false)),
		})
	return result


func _board_tile_bounds_map() -> Dictionary:
	if _slot_positions.is_empty():
		return {"x": 0.0, "y": 0.0, "w": 0.0, "h": 0.0}
	var min_x := INF
	var min_y := INF
	var max_x := -INF
	var max_y := -INF
	for pos in _slot_positions:
		min_x = minf(min_x, pos.x - BOARD_TILE_HALF_EXTENT.x)
		min_y = minf(min_y, pos.y - BOARD_TILE_HALF_EXTENT.y)
		max_x = maxf(max_x, pos.x + BOARD_TILE_HALF_EXTENT.x)
		max_y = maxf(max_y, pos.y + BOARD_TILE_HALF_EXTENT.y)
	return {"x": min_x, "y": min_y, "w": max_x - min_x, "h": max_y - min_y}


func _vector2_array(value: Vector2) -> Array[float]:
	return [value.x, value.y]


func _vector2_array_list(values: Array[Vector2]) -> Array:
	var result := []
	for value in values:
		result.append(_vector2_array(value))
	return result


func debug_resolve_target_chain(target_type: int, chain_length: int = MIN_CHAIN_LENGTH) -> bool:
	if _state_code != STATE_ACTIVE or _resolution_in_progress or chain_length < MIN_CHAIN_LENGTH:
		return false
	var target_types: Array[int] = []
	for _i in range(chain_length):
		target_types.append(target_type)
	_apply_resolved_target_types(target_types, true)
	return true


func debug_resolve_slots(slots: Array) -> bool:
	if _state_code != STATE_ACTIVE or _resolution_in_progress or slots.size() < MIN_CHAIN_LENGTH:
		return false
	var normalized: Array[int] = []
	for entry in slots:
		var slot_index := int(entry)
		if slot_index < 0 or slot_index >= _slot_tiles.size():
			return false
		normalized.append(slot_index)
	_resolve_destroyed_slots(normalized)
	return true


func debug_set_turn_remaining(value: int) -> void:
	_turn_remaining = maxi(value, 0)
	_update_timer_strip()
	_update_status()


func debug_set_tile_kind(slot_index: int, kind: String, advanced: bool = false, gimmick_type: int = 0) -> bool:
	if slot_index < 0 or slot_index >= _slot_tiles.size():
		return false
	var tile := _slot_tiles[slot_index]
	tile["kind"] = _base_special_kind(kind)
	tile["advanced"] = advanced or _is_advanced_kind_alias(kind)
	tile["armed"] = false
	tile["source_color"] = ""
	tile["gimmick_type"] = gimmick_type
	tile["runtime_marker"] = 10 if gimmick_type == GIMMICK_DOOR else 0
	tile["gimmick_hits_remaining"] = DOOR_CLOSE_HITS if gimmick_type == GIMMICK_DOOR else 0
	tile["door_closed"] = false
	_slot_tiles[slot_index] = tile
	_refresh_tile_node(slot_index)
	return true


func debug_drag_slots_through_input(slots: Array) -> bool:
	if _state_code != STATE_ACTIVE or slots.is_empty():
		return false
	var first_slot := int(slots[0])
	if first_slot < 0 or first_slot >= _slot_positions.size():
		return false
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = _slot_positions[first_slot]
	_handle_board_input_event(press, true)
	for index in range(1, slots.size()):
		var slot_index := int(slots[index])
		if slot_index < 0 or slot_index >= _slot_positions.size():
			_clear_selection_visual()
			_selection.clear()
			return false
		var motion := InputEventMouseMotion.new()
		motion.position = _slot_positions[slot_index]
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		_handle_board_input_event(motion, true)
	var connected_all := _selection.size() == slots.size()
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = _slot_positions[int(slots[slots.size() - 1])]
	_handle_board_input_event(release, true)
	return connected_all


func debug_hold_drag_slots_for_capture(slots: Array) -> bool:
	if _state_code != STATE_ACTIVE or slots.is_empty():
		return false
	var first_slot := int(slots[0])
	if first_slot < 0 or first_slot >= _slot_positions.size():
		return false
	_begin_selection(_slot_positions[first_slot])
	for index in range(1, slots.size()):
		var slot_index := int(slots[index])
		if slot_index < 0 or slot_index >= _slot_positions.size():
			return false
		_extend_selection(_slot_positions[slot_index])
	return _selection.size() == slots.size()


func debug_hit_first_door() -> int:
	for i in range(_slot_tiles.size()):
		if int(_slot_tiles[i].get("gimmick_type", 0)) == GIMMICK_DOOR:
			var matched := _apply_door_hit(i)
			_finish_resolution(matched, false)
			return int(_slot_tiles[i].get("gimmick_hits_remaining", 0))
	return -1
