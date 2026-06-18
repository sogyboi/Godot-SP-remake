extends Node2D

signal return_to_map_requested(context: Dictionary)
signal dungeon_selected(context: Dictionary)

static func _safe_bool(value: Variant) -> bool:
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

const QuestCampaignCatalogScript = preload("res://scripts/quest_campaign_catalog.gd")
const QuestStoryCatalogScript = preload("res://scripts/quest_story_catalog.gd")
const UI_BGM := preload("res://audio/ui_bgm.mp3")

const MAP_SCENE_PATH := "res://scenes/MapScene.tscn"
const QUEST_STAGE_SCENE_PATH := "res://scenes/QuestStageScene.tscn"
const COMMON_ATLAS_PATH := "res://ref/assets/medium/common.png"
const QUEST_ATLAS_PATH := "res://ref/assets/medium/quest.png"
const QUEST_RENEWAL_ATLAS_PATH := "res://ref/assets/medium/questrenewal.png"
const LOCAL_LABEL_ATLAS_PATH := "res://ref/assets/medium/locallabel_en.png"
const DUNGEON_ROW_HOVER_SCALE := 1.018
const DUNGEON_ROW_HOVER_DURATION := 0.08
const HEADER_BUTTON_HOVER_SCALE := 1.045
const HEADER_BUTTON_HOVER_DURATION := 0.08
const MIN_TOUCH_TARGET_SIZE := Vector2(44.0, 44.0)

const TOPIC_RECT := Rect2(2, 631, 591, 58)
const BACK_UP_RECT := Rect2(685, 806, 74, 58)
const BACK_DOWN_RECT := Rect2(762, 815, 74, 58)
const TAB_UP_RECT := Rect2(594, 102, 195, 58)
const TAB_DOWN_RECT := Rect2(297, 754, 195, 58)
const LIST_SHADOW_RECT := Rect2(881, 633, 40, 93)
const SPLITTER_RECT := Rect2(2, 2, 640, 98)
const LOCK_RECT := Rect2(653, 468, 34, 44)
const CURRENT_BOX_RECT := Rect2(2, 672, 590, 126)
const DUNGEON_ROW_RECT := Rect2(2, 278, 589, 75)
const CLEAR_BADGE_RECT := Rect2(345, 709, 107, 30)

@onready var header_bar: TextureRect = $Screen/HeaderBar
@onready var header_title: Label = $Screen/HeaderTitle
@onready var header_land_name: Label = $Screen/HeaderLandName
@onready var back_button: TextureButton = $Screen/BackButton
@onready var header_shadow: TextureRect = $Screen/HeaderShadow
@onready var splitter: TextureRect = $Screen/Splitter
@onready var current_box: TextureRect = $Screen/CurrentLocationBox
@onready var current_land_label: Label = $Screen/CurrentLocationBox/LandNameLabel
@onready var current_location_label: Label = $Screen/CurrentLocationBox/LocationNameLabel
@onready var current_summary_label: Label = $Screen/CurrentLocationBox/SummaryLabel
@onready var prev_location_button: TextureButton = $Screen/LocationPager/PrevLocationButton
@onready var next_location_button: TextureButton = $Screen/LocationPager/NextLocationButton
@onready var location_page_label: Label = $Screen/LocationPager/PageLabel
@onready var status_label: Label = $Screen/FooterStatusLabel
@onready var menu_bgm: AudioStreamPlayer = $"sound effects/MenuBgm"
@onready var ui_select_sfx: AudioStreamPlayer = $"sound effects/UiSelect"
@onready var ui_back_sfx: AudioStreamPlayer = $"sound effects/UiBack"
@onready var ui_go_sfx: AudioStreamPlayer = $"sound effects/GoConfirm"
@onready var land_enter_sfx: AudioStreamPlayer = $"sound effects/LandEnter"

var _row_buttons: Array[TextureButton] = []
var _nav_context: Dictionary = {}
var _location_group: Array[Dictionary] = []
var _location_group_index := 0
var _selected_dungeon_index := 0
var _row_hover_tweens: Dictionary = {}
var _button_hover_tweens: Dictionary = {}
var _hosted_in_map_scene := false
var _unlock_refresh_queued := false


func _ready() -> void:
	_row_buttons = [
		$Screen/DungeonList/Row1,
		$Screen/DungeonList/Row2,
		$Screen/DungeonList/Row3,
		$Screen/DungeonList/Row4,
		$Screen/DungeonList/Row5,
		$Screen/DungeonList/Row6,
	]
	_apply_art()
	_prepare_touch_layout()
	_wire_buttons()
	_connect_game_state_signals()
	_start_menu_bgm()
	if not _restore_navigation_context():
		_seed_default_context()
	_apply_content()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_request_back_navigation()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_request_back_navigation()
		get_viewport().set_input_as_handled()


func set_hosted_in_map_scene(enabled: bool) -> void:
	_hosted_in_map_scene = enabled
	if is_inside_tree():
		call_deferred("refresh_unlock_state")


func refresh_unlock_state() -> void:
	_unlock_refresh_queued = false
	if not is_inside_tree():
		return
	_apply_content()


func _connect_game_state_signals() -> void:
	var state := _game_state()
	if state == null:
		return
	var refresh_callable := Callable(self, "_on_game_state_unlock_source_changed")
	for signal_name in ["player_profile_changed", "quest_progress_changed"]:
		if state.has_signal(signal_name) and not state.is_connected(signal_name, refresh_callable):
			state.connect(signal_name, refresh_callable)


func _on_game_state_unlock_source_changed() -> void:
	if _unlock_refresh_queued:
		return
	_unlock_refresh_queued = true
	call_deferred("refresh_unlock_state")


func configure_from_context(context: Dictionary) -> bool:
	if context.is_empty():
		return false
	var applied := _apply_navigation_context(context)
	if applied and is_inside_tree():
		_apply_content()
	return applied


func _wire_buttons() -> void:
	if not back_button.pressed.is_connected(_on_back_pressed):
		back_button.pressed.connect(_on_back_pressed)
	_wire_header_button_hover(back_button)
	if not prev_location_button.pressed.is_connected(_on_prev_location_pressed):
		prev_location_button.pressed.connect(_on_prev_location_pressed)
	_wire_header_button_hover(prev_location_button)
	if not next_location_button.pressed.is_connected(_on_next_location_pressed):
		next_location_button.pressed.connect(_on_next_location_pressed)
	_wire_header_button_hover(next_location_button)
	for index in _row_buttons.size():
		var button := _row_buttons[index]
		if button == null:
			continue
		button.pivot_offset = button.size * 0.5
		if not button.has_meta("base_scale"):
			button.set_meta("base_scale", button.scale)
		if not button.pressed.is_connected(_on_dungeon_row_pressed.bind(index)):
			button.pressed.connect(_on_dungeon_row_pressed.bind(index))
		if not button.mouse_entered.is_connected(_on_dungeon_row_hover_changed.bind(button, true)):
			button.mouse_entered.connect(_on_dungeon_row_hover_changed.bind(button, true))
		if not button.mouse_exited.is_connected(_on_dungeon_row_hover_changed.bind(button, false)):
			button.mouse_exited.connect(_on_dungeon_row_hover_changed.bind(button, false))


func _apply_art() -> void:
	header_bar.texture = _atlas_texture(COMMON_ATLAS_PATH, TOPIC_RECT)
	header_bar.stretch_mode = TextureRect.STRETCH_SCALE
	header_shadow.texture = _atlas_texture(COMMON_ATLAS_PATH, LIST_SHADOW_RECT)
	header_shadow.stretch_mode = TextureRect.STRETCH_SCALE
	splitter.texture = _atlas_texture(COMMON_ATLAS_PATH, SPLITTER_RECT)
	splitter.stretch_mode = TextureRect.STRETCH_SCALE
	current_box.texture = _atlas_texture(QUEST_ATLAS_PATH, CURRENT_BOX_RECT)
	current_box.stretch_mode = TextureRect.STRETCH_SCALE
	_assign_button_textures(back_button, _atlas_texture(COMMON_ATLAS_PATH, BACK_UP_RECT), _atlas_texture(COMMON_ATLAS_PATH, BACK_DOWN_RECT))
	_assign_button_textures(prev_location_button, _atlas_texture(COMMON_ATLAS_PATH, TAB_UP_RECT), _atlas_texture(COMMON_ATLAS_PATH, TAB_DOWN_RECT))
	_assign_button_textures(next_location_button, _atlas_texture(COMMON_ATLAS_PATH, TAB_UP_RECT), _atlas_texture(COMMON_ATLAS_PATH, TAB_DOWN_RECT))
	for row_button in _row_buttons:
		_assign_button_textures(row_button, _atlas_texture(QUEST_RENEWAL_ATLAS_PATH, DUNGEON_ROW_RECT), _atlas_texture(QUEST_RENEWAL_ATLAS_PATH, DUNGEON_ROW_RECT))
		var clear_badge := row_button.get_node("ClearBadge") as TextureRect
		clear_badge.texture = _atlas_texture(LOCAL_LABEL_ATLAS_PATH, CLEAR_BADGE_RECT)
		clear_badge.stretch_mode = TextureRect.STRETCH_SCALE
		var lock_icon := row_button.get_node("LockIcon") as TextureRect
		lock_icon.texture = _atlas_texture(COMMON_ATLAS_PATH, LOCK_RECT)
		lock_icon.stretch_mode = TextureRect.STRETCH_SCALE


func _assign_button_textures(button: TextureButton, normal: Texture2D, pressed: Texture2D) -> void:
	if button == null:
		return
	button.texture_normal = normal
	button.texture_pressed = pressed
	button.texture_hover = normal
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE


func _prepare_touch_layout() -> void:
	_size_touch_button(back_button, BACK_UP_RECT.size)
	_size_touch_button(prev_location_button, TAB_UP_RECT.size)
	_size_touch_button(next_location_button, TAB_UP_RECT.size)
	prev_location_button.position = Vector2.ZERO
	next_location_button.position = Vector2(
		max(0.0, ($Screen/LocationPager as Control).size.x - next_location_button.size.x),
		0.0
	)
	_fit_button_label(prev_location_button)
	_fit_button_label(next_location_button)


func _size_touch_button(button: TextureButton, preferred_size: Vector2) -> void:
	if button == null:
		return
	var target_size := Vector2(
		max(preferred_size.x, MIN_TOUCH_TARGET_SIZE.x),
		max(preferred_size.y, MIN_TOUCH_TARGET_SIZE.y)
	)
	button.size = target_size
	button.custom_minimum_size = target_size
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.pivot_offset = target_size * 0.5


func _fit_button_label(button: TextureButton) -> void:
	if button == null:
		return
	for child: Node in button.get_children():
		var label := child as Label
		if label == null:
			continue
		label.position = Vector2.ZERO
		label.size = button.size
		label.custom_minimum_size = button.size
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _request_back_navigation() -> void:
	_on_back_pressed()


func _atlas_texture(path: String, rect: Rect2) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = load(path) as Texture2D
	texture.region = rect
	texture.filter_clip = true
	return texture


func _restore_navigation_context() -> bool:
	var state := _game_state()
	if state == null or not state.has_method("consume_pending_quest_nav_context"):
		return false
	var context: Dictionary = state.consume_pending_quest_nav_context()
	if context.is_empty():
		return false
	return _apply_navigation_context(context)


func _seed_default_context() -> void:
	_apply_navigation_context({
		"land_id": QuestCampaignCatalogScript.LAND_ID_BRIKEAZ,
		"selected_marker_name": "Shrubland",
		"location_number": 1,
	})


func _apply_navigation_context(context: Dictionary) -> bool:
	var land_id := str(context.get("land_id", QuestCampaignCatalogScript.LAND_ID_BRIKEAZ))
	var marker_name := str(context.get("selected_marker_name", ""))
	var location_number := int(context.get("location_number", 0))
	if marker_name.is_empty() and location_number > 0:
		marker_name = QuestCampaignCatalogScript.get_marker_for_location(land_id, location_number)
	if marker_name.is_empty():
		var land := QuestCampaignCatalogScript.get_land(land_id)
		var locations: Array = land.get("locations", [])
		if locations.is_empty():
			return false
		location_number = int((locations[0] as Dictionary).get("number", 1))
		marker_name = QuestCampaignCatalogScript.get_marker_for_location(land_id, location_number)
	var grouped_locations := QuestCampaignCatalogScript.get_location_group_for_marker(land_id, marker_name)
	if grouped_locations.is_empty() and location_number > 0:
		var location := QuestCampaignCatalogScript.get_location(land_id, location_number)
		if not location.is_empty():
			grouped_locations.append(location)
	if grouped_locations.is_empty():
		return false

	_nav_context = context.duplicate(true)
	_nav_context["land_id"] = land_id
	_nav_context["selected_marker_name"] = marker_name
	_location_group.clear()
	for entry in grouped_locations:
		if entry is Dictionary:
			_location_group.append((entry as Dictionary).duplicate(true))
	_location_group_index = 0
	if location_number > 0:
		for index in _location_group.size():
			if int(_location_group[index].get("number", 0)) == location_number:
				_location_group_index = index
				break
	_sync_context_to_current_location()
	return true


func _sync_context_to_current_location() -> void:
	var location := _current_location()
	if location.is_empty():
		return
	_nav_context["location_number"] = int(location.get("number", 1))
	_nav_context["location_name"] = str(location.get("name", ""))
	_nav_context.erase("dungeon_index")
	_nav_context.erase("dungeon_name")
	if not _nav_context.has("selected_marker_name") or str(_nav_context.get("selected_marker_name", "")).is_empty():
		_nav_context["selected_marker_name"] = QuestCampaignCatalogScript.get_marker_for_location(_current_land_id(), int(location.get("number", 1)))


func _current_land_id() -> String:
	return str(_nav_context.get("land_id", QuestCampaignCatalogScript.LAND_ID_BRIKEAZ))


func _current_land() -> Dictionary:
	return QuestCampaignCatalogScript.get_land(_current_land_id())


func _current_location() -> Dictionary:
	if _location_group.is_empty():
		return {}
	return _location_group[clampi(_location_group_index, 0, _location_group.size() - 1)]


func _apply_content() -> void:
	var land := _current_land()
	var location := _current_location()
	if land.is_empty() or location.is_empty():
		status_label.text = "No recovered land route is ready here yet."
		return

	var land_name := str(land.get("name", ""))
	var location_name := str(location.get("name", ""))
	header_title.text = "LOCATION"
	header_land_name.text = land_name
	current_land_label.text = land_name
	current_location_label.text = location_name
	current_summary_label.text = QuestStoryCatalogScript.location_summary(_current_land_id(), int(location.get("number", 1)))
	_set_current_box_label("PortraitTitleLabel", "AREA %02d" % int(location.get("number", 1)))
	_set_current_box_label("PortraitStageCountLabel", "%d ROUTES" % _dungeon_count_for_location(location))
	location_page_label.text = "CH %d / %d  /  %d DUNGEONS" % [_location_group_index + 1, _location_group.size(), _dungeon_count_for_location(location)] if _location_group.size() > 1 else "%d DUNGEONS" % _dungeon_count_for_location(location)
	prev_location_button.visible = _location_group.size() > 1
	next_location_button.visible = _location_group.size() > 1
	prev_location_button.disabled = _location_group_index <= 0
	next_location_button.disabled = _location_group_index >= _location_group.size() - 1
	status_label.text = "Select a dungeon in %s." % QuestStoryCatalogScript.short_location_name(location_name)
	_selected_dungeon_index = _default_selected_dungeon_index(location)

	var dungeons: Array = location.get("dungeons", [])
	for index in _row_buttons.size():
		var row_button := _row_buttons[index]
		_animate_dungeon_row_hover(row_button, false, true)
		var has_dungeon := index < dungeons.size()
		row_button.visible = has_dungeon
		if not has_dungeon:
			continue
		var dungeon_name := str(dungeons[index])
		var unlocked := _is_dungeon_unlocked(int(location.get("number", 1)), index)
		var cleared := _is_dungeon_cleared(int(location.get("number", 1)), index)
		var clear_count := _cleared_stage_count(int(location.get("number", 1)), index)
		var next_stage := _next_stage_number(int(location.get("number", 1)), index, clear_count, cleared)
		row_button.disabled = not unlocked
		row_button.modulate = Color(1, 1, 1, 1) if unlocked else Color(0.58, 0.58, 0.58, 1)
		(row_button.get_node("DungeonNameLabel") as Label).text = "%d. %s" % [index + 1, dungeon_name]
		(row_button.get_node("MetaLabel") as Label).text = QuestCampaignCatalogScript.stage_count_label()
		_set_optional_label(row_button, "EnergyLabel", QuestCampaignCatalogScript.dungeon_stamina_range_label(_current_land_id(), int(location.get("number", 1)), index))
		_set_optional_label(row_button, "ProgressLabel", "%d/%d CLEAR" % [clear_count, QuestCampaignCatalogScript.stages_per_dungeon()])
		if not unlocked:
			_set_optional_label(row_button, "ActionLabel", "LOCKED")
		elif cleared:
			_set_optional_label(row_button, "ActionLabel", "COMPLETE")
		else:
			_set_optional_label(row_button, "ActionLabel", "NEXT %d-%d" % [index + 1, next_stage])
		(row_button.get_node("ClearBadge") as TextureRect).visible = cleared and unlocked
		(row_button.get_node("LockIcon") as TextureRect).visible = not unlocked
		_refresh_row_visual_state(row_button, unlocked, cleared, index == _selected_dungeon_index)


func _on_dungeon_row_hover_changed(button: TextureButton, hovered: bool) -> void:
	if button == null or button.disabled or not button.visible:
		return
	_animate_dungeon_row_hover(button, hovered)


func _animate_dungeon_row_hover(button: TextureButton, hovered: bool, immediate: bool = false) -> void:
	if button == null:
		return
	if not button.has_meta("base_scale"):
		button.set_meta("base_scale", button.scale)
	var base_scale := button.get_meta("base_scale", button.scale) as Vector2
	var target_scale := base_scale * DUNGEON_ROW_HOVER_SCALE if hovered else base_scale
	var button_id := button.get_instance_id()
	var active_tween := _row_hover_tweens.get(button_id, null) as Tween
	if active_tween != null:
		active_tween.kill()
		_row_hover_tweens.erase(button_id)
	if immediate:
		button.scale = target_scale
		return
	var tween := create_tween()
	_row_hover_tweens[button_id] = tween
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", target_scale, DUNGEON_ROW_HOVER_DURATION)
	tween.finished.connect(func() -> void:
		if _row_hover_tweens.get(button_id, null) == tween:
			_row_hover_tweens.erase(button_id)
	)


func _on_prev_location_pressed() -> void:
	if _location_group_index <= 0:
		return
	_location_group_index -= 1
	_sync_context_to_current_location()
	_apply_content()
	_play(ui_select_sfx)


func _on_next_location_pressed() -> void:
	if _location_group_index >= _location_group.size() - 1:
		return
	_location_group_index += 1
	_sync_context_to_current_location()
	_apply_content()
	_play(ui_select_sfx)


func _on_dungeon_row_pressed(index: int) -> void:
	var location := _current_location()
	if location.is_empty():
		return
	var dungeons: Array = location.get("dungeons", [])
	if index < 0 or index >= dungeons.size():
		return
	var location_number := int(location.get("number", 1))
	if not _is_dungeon_unlocked(location_number, index):
		status_label.text = "That dungeon is still locked. Clear the previous dungeon first."
		_play(ui_back_sfx)
		return
	_selected_dungeon_index = index
	_refresh_all_row_selection_states()
	_nav_context["location_number"] = location_number
	_nav_context["location_name"] = str(location.get("name", ""))
	_nav_context["dungeon_index"] = index
	_nav_context["dungeon_name"] = str(dungeons[index])
	var state := _game_state()
	if state != null and state.has_method("set_pending_quest_nav_context"):
		state.set_pending_quest_nav_context(_nav_context)
	_play(land_enter_sfx)
	if _hosted_in_map_scene:
		dungeon_selected.emit(_nav_context.duplicate(true))
		return
	if ResourceLoader.exists(QUEST_STAGE_SCENE_PATH):
		get_tree().change_scene_to_file(QUEST_STAGE_SCENE_PATH)
	else:
		status_label.text = "Quest stage scene is missing."


func _on_back_pressed() -> void:
	var state := _game_state()
	if state != null and state.has_method("set_pending_quest_nav_context"):
		state.set_pending_quest_nav_context(_nav_context)
	_play(ui_back_sfx)
	if _hosted_in_map_scene:
		return_to_map_requested.emit(_nav_context.duplicate(true))
		return
	if ResourceLoader.exists(MAP_SCENE_PATH):
		get_tree().change_scene_to_file(MAP_SCENE_PATH)


func _is_dungeon_unlocked(location_number: int, dungeon_index: int) -> bool:
	var state := _game_state()
	if state == null or not state.has_method("is_quest_dungeon_unlocked"):
		return true
	return _safe_bool(state.is_quest_dungeon_unlocked(_current_land_id(), location_number, dungeon_index))


func _is_dungeon_cleared(location_number: int, dungeon_index: int) -> bool:
	var state := _game_state()
	if state == null or not state.has_method("is_quest_dungeon_completed"):
		return false
	return _safe_bool(state.is_quest_dungeon_completed(_current_land_id(), location_number, dungeon_index))


func _cleared_stage_count(location_number: int, dungeon_index: int) -> int:
	var state := _game_state()
	if state == null or not state.has_method("is_quest_stage_cleared"):
		return 0
	var cleared := 0
	for stage_number in range(1, QuestCampaignCatalogScript.stages_per_dungeon() + 1):
		var stage_id := QuestCampaignCatalogScript.stage_id_key(_current_land_id(), location_number, dungeon_index, stage_number)
		if _safe_bool(state.is_quest_stage_cleared(stage_id)):
			cleared += 1
	return cleared


func _next_stage_number(location_number: int, dungeon_index: int, clear_count: int, cleared: bool) -> int:
	if cleared:
		return QuestCampaignCatalogScript.stages_per_dungeon()
	var state := _game_state()
	if state != null and state.has_method("is_quest_stage_unlocked"):
		for stage_number in range(1, QuestCampaignCatalogScript.stages_per_dungeon() + 1):
			var stage_id := QuestCampaignCatalogScript.stage_id_key(_current_land_id(), location_number, dungeon_index, stage_number)
			if not _safe_bool(state.is_quest_stage_cleared(stage_id)) and _safe_bool(state.is_quest_stage_unlocked(_current_land_id(), location_number, dungeon_index, stage_number)):
				return stage_number
	return clampi(clear_count + 1, 1, QuestCampaignCatalogScript.stages_per_dungeon())


func _dungeon_count_for_location(location: Dictionary) -> int:
	var dungeons: Array = location.get("dungeons", [])
	return dungeons.size()


func _default_selected_dungeon_index(location: Dictionary) -> int:
	var dungeons: Array = location.get("dungeons", [])
	var location_number := int(location.get("number", 1))
	var first_unlocked := -1
	for index in dungeons.size():
		if not _is_dungeon_unlocked(location_number, index):
			continue
		if first_unlocked == -1:
			first_unlocked = index
		if not _is_dungeon_cleared(location_number, index):
			return index
	return maxi(first_unlocked, 0)


func _set_optional_label(row_button: TextureButton, node_name: String, text: String) -> void:
	if row_button == null:
		return
	var label := row_button.get_node_or_null(node_name) as Label
	if label != null:
		label.text = text


func _set_current_box_label(node_name: String, text: String) -> void:
	var label := current_box.get_node_or_null(node_name) as Label
	if label != null:
		label.text = text


func _refresh_all_row_selection_states() -> void:
	var location := _current_location()
	if location.is_empty():
		return
	var location_number := int(location.get("number", 1))
	for index in _row_buttons.size():
		var row_button := _row_buttons[index]
		if row_button == null or not row_button.visible:
			continue
		var unlocked := _is_dungeon_unlocked(location_number, index)
		var cleared := _is_dungeon_cleared(location_number, index)
		_refresh_row_visual_state(row_button, unlocked, cleared, index == _selected_dungeon_index)


func _refresh_row_visual_state(row_button: TextureButton, unlocked: bool, cleared: bool, selected: bool) -> void:
	if row_button == null:
		return
	var selected_glow := row_button.get_node_or_null("SelectedGlow") as CanvasItem
	if selected_glow != null:
		selected_glow.visible = selected and unlocked
	var name_label := row_button.get_node_or_null("DungeonNameLabel") as Label
	if name_label != null:
		name_label.modulate = Color(1, 1, 1, 1) if unlocked else Color(0.72, 0.72, 0.72, 1)
	var meta_label := row_button.get_node_or_null("MetaLabel") as Label
	if meta_label != null:
		meta_label.modulate = Color(1, 1, 1, 1) if unlocked else Color(0.72, 0.72, 0.72, 1)
	var action_label := row_button.get_node_or_null("ActionLabel") as Label
	if action_label != null:
		if not unlocked:
			action_label.modulate = Color(0.82, 0.78, 0.72, 1)
		elif cleared:
			action_label.modulate = Color(0.58, 1.0, 0.55, 1)
		elif selected:
			action_label.modulate = Color(1.0, 0.86, 0.32, 1)
		else:
			action_label.modulate = Color(0.96, 0.88, 0.62, 1)


func _wire_header_button_hover(button: TextureButton) -> void:
	if button == null:
		return
	button.pivot_offset = button.size * 0.5
	if not button.has_meta("base_scale"):
		button.set_meta("base_scale", button.scale)
	if not button.mouse_entered.is_connected(_on_header_button_hover_changed.bind(button, true)):
		button.mouse_entered.connect(_on_header_button_hover_changed.bind(button, true))
	if not button.mouse_exited.is_connected(_on_header_button_hover_changed.bind(button, false)):
		button.mouse_exited.connect(_on_header_button_hover_changed.bind(button, false))


func _on_header_button_hover_changed(button: TextureButton, hovered: bool) -> void:
	if button == null or button.disabled or not button.visible:
		return
	var base_scale := button.get_meta("base_scale", button.scale) as Vector2
	var target_scale := base_scale * HEADER_BUTTON_HOVER_SCALE if hovered else base_scale
	var button_id := button.get_instance_id()
	var active_tween := _button_hover_tweens.get(button_id, null) as Tween
	if active_tween != null:
		active_tween.kill()
		_button_hover_tweens.erase(button_id)
	var tween := create_tween()
	_button_hover_tweens[button_id] = tween
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", target_scale, HEADER_BUTTON_HOVER_DURATION)
	tween.finished.connect(func() -> void:
		if _button_hover_tweens.get(button_id, null) == tween:
			_button_hover_tweens.erase(button_id)
	)


func _start_menu_bgm() -> void:
	var state := _game_state()
	if state != null and (state.has_method("ensure_selected_menu_bgm") or state.has_method("ensure_menu_bgm")):
		if state.has_method("get_player_profile_snapshot"):
			var profile: Dictionary = state.get_player_profile_snapshot()
			if not _safe_bool(profile.get("music_enabled", true)):
				if state.has_method("stop_menu_bgm"):
					state.stop_menu_bgm()
				return
		if menu_bgm != null and menu_bgm.playing:
			menu_bgm.stop()
		if state.has_method("ensure_selected_menu_bgm"):
			state.ensure_selected_menu_bgm(_music_volume_db(), "Master")
		else:
			state.ensure_menu_bgm(UI_BGM, _music_volume_db(), "Master")
		return
	if menu_bgm != null and not menu_bgm.playing:
		menu_bgm.play()


func _play(player: AudioStreamPlayer) -> void:
	if player == null:
		return
	var profiled_volume := _profiled_sfx_player_volume_db(player)
	if profiled_volume <= -79.9:
		return
	player.stop()
	player.volume_db = profiled_volume
	player.play()


func _profiled_sfx_player_volume_db(player: AudioStreamPlayer) -> float:
	if player == null:
		return -80.0
	if not player.has_meta("profile_base_volume_db"):
		player.set_meta("profile_base_volume_db", player.volume_db)
	var base_volume_db := float(player.get_meta("profile_base_volume_db", player.volume_db))
	var state := _game_state()
	if state != null:
		if state.has_method("is_sound_enabled") and not _safe_bool(state.is_sound_enabled()):
			return -80.0
		if state.has_method("get_sound_volume_db"):
			var attenuation := float(state.get_sound_volume_db(0.0))
			if attenuation <= -79.9:
				return -80.0
			return base_volume_db + attenuation
		if state.has_method("get_player_profile_snapshot"):
			var profile: Dictionary = state.get_player_profile_snapshot()
			if not _safe_bool(profile.get("sound_enabled", true)):
				return -80.0
			var attenuation := _volume_to_db(float(profile.get("sound_volume", 1.0)), 0.0)
			if attenuation <= -79.9:
				return -80.0
			return base_volume_db + attenuation
	return base_volume_db


func _music_volume_db() -> float:
	var state := _game_state()
	if state != null and state.has_method("get_player_profile_snapshot"):
		var profile: Dictionary = state.get_player_profile_snapshot()
		return _volume_to_db(float(profile.get("music_volume", 1.0)), -6.0)
	return -6.0


func _volume_to_db(linear_volume: float, max_db: float = 0.0) -> float:
	var volume := clampf(linear_volume, 0.0, 1.0)
	if volume <= 0.001:
		return -80.0
	return max_db + linear_to_db(volume)


func _game_state() -> Node:
	return get_node_or_null("/root/GameState")


