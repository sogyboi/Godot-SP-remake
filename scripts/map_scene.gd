extends Node2D

signal return_to_main_menu_requested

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
const STORY_POPUP_SCENE := preload("res://scenes/QuestStoryPopup.tscn")
const MISSION_MENU_SCENE_PATH := "res://scenes/MissionMenuPrototype.tscn"
const BATTLE_SCENE_PATH := "res://scenes/battlescene.tscn"
const LAND_MAP_SCENE_PATH := "res://scenes/LandMapScene.tscn"
const MAIN_MENU_IDA_SCENE_PATH := "res://scenes/MainMenuIDAReconstruction.tscn"
const MAIN_MENU_SCENE_PATH := MAIN_MENU_IDA_SCENE_PATH
const UI_BGM := preload("res://audio/ui_bgm.mp3")
const BANNER_BOB_OFFSET := 4.0
const BANNER_BOB_DURATION := 0.95
const MAP_MARKER_HOVER_SCALE := 1.045
const MAP_MARKER_HOVER_DURATION := 0.1
const MAP_MARKER_SELECTED_COLOR := Color(1.18, 1.11, 0.82, 1.0)
const MAP_MARKER_HOVER_COLOR := Color(1.28, 1.22, 0.9, 1.0)
const MAP_MARKER_LOCKED_COLOR := Color(0.46, 0.46, 0.46, 0.72)
const MAP_MARKER_LOCKED_HOVER_COLOR := Color(0.68, 0.64, 0.56, 0.9)
const MAP_PRESS_PULSE_SCALE := 1.08
const MAP_PRESS_PULSE_DURATION := 0.12
const FLOATING_BANNER_EDGE_PADDING := 16.0
const FLAG_OFFSET := Vector2(-16.0, 8.0)
const ARROW_OFFSET := Vector2(4.0, -32.0)
const ROUTE_GUIDES_ROOT := "RouteGuides"
const MAP_HELP_TEXT := "Flow is World Map -> Land Map -> Quest. Select a continent, choose a marker, then enter the stage route."
const COMMON_ATLAS_PATH := "res://ref/assets/medium/common.png"
const WORLD_TOPIC_RECT := Rect2(2, 631, 591, 58)
const WORLD_TAB_UP_RECT := Rect2(594, 102, 195, 58)
const WORLD_TAB_DOWN_RECT := Rect2(297, 754, 195, 58)
const BUTTON_LOCK_RECT := Rect2(653, 468, 34, 44)
const WORLD_HEADER_BAR_POSITION := Vector2(24.0, 17.0)
const WORLD_HEADER_BAR_SIZE := Vector2(591.0, 58.0)
const WORLD_HEADER_SHADOW_POSITION := Vector2(103.0, 59.0)
const WORLD_HEADER_SHADOW_SIZE := Vector2(456.0, 22.0)
const WORLD_BACK_BUTTON_POSITION := Vector2(525.0, 17.0)
const WORLD_BACK_BUTTON_SIZE := Vector2(74.0, 58.0)
const REGION_PANEL_POSITION := Vector2(28.0, 682.0)
const REGION_PANEL_SIZE := Vector2(584.0, 424.0)
const REGION_ROUTE_ROW_COUNT := 4
const MIN_TOUCH_TARGET_SIZE := Vector2(44.0, 44.0)
const AREA_PAGE_BUTTON_SIZE := Vector2(118.0, 46.0)
const AREA_PAGE_PREV_POSITION := Vector2(32.0, 432.0)
const AREA_PAGE_NEXT_POSITION := Vector2(442.0, 432.0)

enum AreaPanelMode {
	LOCATION,
	DUNGEON,
}

const LANDS := [
	{
		"id": QuestCampaignCatalogScript.LAND_ID_BRIKEAZ,
		"name": "Brikeaz Continent",
		"map_node": NodePath("Screen/MapViewport/MapBrikeaz"),
		"default_marker": "Shrubland",
		"source_tag": "Campaign Route",
		"land_hint": "Brikeaz is the opening campaign continent. Pick a region to browse its locations and dungeons.",
		"markers": {
			"Desert": {"display_name": "Desert", "detail": "A desert region on the Brikeaz map.", "preview": ["Opens the Brikeaz route selector.", "Choose a location, then pick a dungeon."], "banner_offset": Vector2(30.0, -48.0)},
			"Shrubland": {"display_name": "Shrubland", "detail": "Opening map region and current flag position.", "preview": ["This route starts near the visible flag.", "It currently routes into Normal Forest."], "banner_offset": Vector2(24.0, -56.0)},
			"HillLand": {"display_name": "Hill Land", "detail": "A hill region on the Brikeaz map.", "preview": ["Opens the Brikeaz route selector.", "Choose a location, then pick a dungeon."], "banner_offset": Vector2(30.0, -48.0)},
			"Volcanic": {"display_name": "Volcanic", "detail": "A red-rock region on the Brikeaz map.", "preview": ["Opens the Brikeaz route selector.", "Choose a location, then pick a dungeon."], "banner_offset": Vector2(-60.0, -46.0)},
			"Ice": {"display_name": "Ice", "detail": "An icy region on the Brikeaz map.", "preview": ["Opens the Brikeaz route selector.", "Choose a location, then pick a dungeon."], "banner_offset": Vector2(16.0, -48.0)},
			"CenterMountain": {"display_name": "Center Mountain", "detail": "A mountain region at the center of Brikeaz.", "preview": ["Opens the Brikeaz route selector.", "Choose a location, then pick a dungeon."], "banner_offset": Vector2(18.0, -48.0)},
			"PineForest": {"display_name": "Pine Forest", "detail": "A forest region on the Brikeaz map.", "preview": ["Opens the Brikeaz route selector.", "Choose a location, then pick a dungeon."], "banner_offset": Vector2(-56.0, -42.0)},
			"Glacier": {"display_name": "Glacier", "detail": "A glacier region on the Brikeaz map.", "preview": ["Opens the Brikeaz route selector.", "Choose a location, then pick a dungeon."], "banner_offset": Vector2(22.0, -54.0)},
			"Island": {"display_name": "Island", "detail": "An island region on the Brikeaz map.", "preview": ["Opens the Brikeaz route selector.", "Choose a location, then pick a dungeon."], "banner_offset": Vector2(28.0, -48.0)},
			"Savanna": {"display_name": "Savanna", "detail": "A savanna region on the Brikeaz map.", "preview": ["Opens the Brikeaz route selector.", "Choose a location, then pick a dungeon."], "banner_offset": Vector2(26.0, -46.0)},
			"BlueLands": {"display_name": "Blue Lands", "detail": "A blue-rock region on the Brikeaz map.", "preview": ["Opens the Brikeaz route selector.", "Choose a location, then pick a dungeon."], "banner_offset": Vector2(20.0, -48.0)},
			"Barren": {"display_name": "Barren", "detail": "A barren region on the Brikeaz map.", "preview": ["Opens the Brikeaz route selector.", "Choose a location, then pick a dungeon."], "banner_offset": Vector2(18.0, -46.0)},
			"Underwater": {"display_name": "Underwater", "detail": "An underwater region on the Brikeaz map.", "preview": ["Opens the Brikeaz route selector.", "Choose a location, then pick a dungeon."], "banner_offset": Vector2(-74.0, -42.0)},
		},
	},
	{
		"id": QuestCampaignCatalogScript.LAND_ID_LYSIS,
		"name": "Lysis Continent",
		"map_node": NodePath("Screen/MapViewport/MapLysis"),
		"default_marker": "VillagePlains",
		"source_tag": "Chapter Route",
		"land_hint": "Lysis groups nearby story chapters under each region marker. Pick one to browse its route.",
		"markers": {
			"VillagePlains": {"display_name": "CH 1-2", "detail": "Opening Lysis route: Silent Harbor and Empty City.", "preview": ["Browse the first Lysis chapter pair.", "Select a location to continue."], "banner_offset": Vector2(26.0, -48.0)},
			"GreenTerrace": {"display_name": "CH 3-4", "detail": "Lysis route: Echo Forest and Endless Bridge.", "preview": ["Browse the chapter pair for this region.", "Select a location to continue."], "banner_offset": Vector2(16.0, -48.0)},
			"StoneLocks": {"display_name": "CH 5", "detail": "Lysis route: Steel Graveyard.", "preview": ["This marker leads to a single chapter route.", "Select a location to continue."], "banner_offset": Vector2(26.0, -48.0)},
			"BridgeGate": {"display_name": "CH 6-7", "detail": "Lysis route: Quiet Forest and Black Pier.", "preview": ["Browse the chapter pair for this region.", "Select a location to continue."], "banner_offset": Vector2(18.0, -44.0)},
			"FirePit": {"display_name": "CH 8", "detail": "Lysis route: Resistance.", "preview": ["This marker leads to a single chapter route.", "Select a location to continue."], "banner_offset": Vector2(-46.0, -42.0)},
			"DragonRoost": {"display_name": "CH 9-10", "detail": "Lysis route: Sewer and White Island.", "preview": ["Browse the chapter pair for this region.", "Select a location to continue."], "banner_offset": Vector2(-74.0, -44.0)},
			"RoyalSpire": {"display_name": "CH 11-12", "detail": "Lysis route: Dragon Breath and The Cliff of Icarus.", "preview": ["Browse the chapter pair for this region.", "Select a location to continue."], "banner_offset": Vector2(-60.0, -46.0)},
			"WhirlpoolCrag": {"display_name": "CH 13", "detail": "Final Lysis route: Volcanic Zone.", "preview": ["This marker leads to the last Lysis route.", "Select a location to continue."], "banner_offset": Vector2(-74.0, -38.0)},
		},
	},
	{
		"id": QuestCampaignCatalogScript.LAND_ID_TRIALS,
		"name": "Land of Trials",
		"map_node": NodePath("Screen/MapViewport/MapTrials"),
		"default_marker": "BonePlateau",
		"source_tag": "Trials Route",
		"land_hint": "Land of Trials uses a five-location route. Each marker leads into one chapter path.",
		"markers": {
			"CastleHeights": {"display_name": "5. Land of Miracles", "detail": "Final Trials route for the castle island.", "preview": ["This marker leads to the final Trials chapter."], "banner_offset": Vector2(24.0, -48.0)},
			"FrostShelf": {"display_name": "2. Land of Ice", "detail": "Trials route for the icy upper-right island.", "preview": ["This marker leads into the Land of Ice route."], "banner_offset": Vector2(-60.0, -46.0)},
			"BonePlateau": {"display_name": "1. Central Base", "detail": "Opening Trials route for the central ridge.", "preview": ["This is the first Trials location."], "banner_offset": Vector2(18.0, -46.0)},
			"TrialVolcano": {"display_name": "3. Land of Lava", "detail": "Trials route for the lava island.", "preview": ["This marker leads into the Land of Lava route."], "banner_offset": Vector2(-60.0, -44.0)},
			"DesertBasin": {"display_name": "4. Land of Heat", "detail": "Trials route for the desert island.", "preview": ["This marker leads into the Land of Heat route."], "banner_offset": Vector2(20.0, -46.0)},
		},
	},
]

@onready var screen_root: Control = $Screen
@onready var info_panel: Control = $InfoPanel
@onready var header_title_label: Label = $Screen/HeaderTitle
@onready var header_land_name_label: Label = $Screen/HeaderLandName
@onready var map_backing: ColorRect = $Screen/MapBacking
@onready var status_label: Label = $InfoPanel/StatusLabel
@onready var source_label: Label = $InfoPanel/SourceLabel
@onready var area_name_label: Label = $InfoPanel/AreaNameLabel
@onready var area_detail_label: Label = $InfoPanel/AreaDetailLabel
@onready var area_preview_label: Label = $InfoPanel/AreaPreviewLabel
@onready var land_hint_label: Label = $InfoPanel/LandHintLabel
@onready var help_panel: Control = $Screen/HelpPanel
@onready var help_text_label: Label = $Screen/HelpPanel/HelpText
@onready var area_mission_panel: Control = $Screen/AreaMissionPanel
@onready var area_mission_title_label: Label = $Screen/AreaMissionPanel/LocationTitleLabel
@onready var area_mission_subtitle_label: Label = $Screen/AreaMissionPanel/LocationSubtitleLabel
@onready var area_mission_note_label: Label = $Screen/AreaMissionPanel/LocationNoteLabel
@onready var area_mission_status_label: Label = $Screen/AreaMissionPanel/DungeonStatusLabel
@onready var area_mission_prev_button: TextureButton = $Screen/AreaMissionPanel/PrevPageButton
@onready var area_mission_next_button: TextureButton = $Screen/AreaMissionPanel/NextPageButton
@onready var area_mission_page_label: Label = $Screen/AreaMissionPanel/PageLabel
@onready var area_mission_close_button: TextureButton = $Screen/AreaMissionPanel/BackToMapButton
@onready var map_viewport: Node2D = $Screen/MapViewport
@onready var floating_banner: TextureButton = $Screen/FloatingBanner
@onready var floating_banner_label: Label = $Screen/FloatingBanner/BannerLabel
@onready var selection_flag: Sprite2D = $Screen/SelectionFlag
@onready var selection_arrow: Sprite2D = $Screen/SelectionArrow
@onready var marker_buttons_root: Control = $Screen/MarkerButtons
@onready var back_button: TextureButton = $Screen/BackButton
@onready var help_button: TextureButton = $Screen/HelpButton
@onready var open_area_button: TextureButton = $InfoPanel/OpenAreaButton
@onready var land_map_runtime: Node = get_node_or_null("LandMapRuntime") as Node
@onready var mission_runtime: Node = get_node_or_null("MissionMenuRuntime") as Node
@onready var menu_bgm: AudioStreamPlayer = $"sound effects/MenuBgm"
@onready var ui_select_sfx: AudioStreamPlayer = $"sound effects/UiSelect"
@onready var ui_back_sfx: AudioStreamPlayer = $"sound effects/UiBack"
@onready var popup_sfx: AudioStreamPlayer = $"sound effects/PopupOn"
@onready var ui_go_sfx: AudioStreamPlayer = $"sound effects/GoConfirm"
@onready var land_enter_sfx: AudioStreamPlayer = get_node_or_null("sound effects/LandEnter") as AudioStreamPlayer

var _active_land_index := 0
var _selected_marker_name := ""
var _banner_base_position := Vector2.ZERO
var _banner_tween: Tween
var _land_buttons: Array[TextureButton] = []
var _panel_buttons: Array[TextureButton] = []
var _area_panel_mode := AreaPanelMode.LOCATION
var _active_location_page := 0
var _selected_location: Dictionary = {}
var _active_mission_context := {}
var _story_popup: Control
var _route_entry_button: Button
var _region_route_rows_root: Control
var _region_route_name_labels: Array[Label] = []
var _region_route_meta_labels: Array[Label] = []
var _marker_hover_tweens: Dictionary = {}
var _marker_press_tweens: Dictionary = {}
var _hovered_marker_name := ""
var _hosted_in_main_menu := false
var _unlock_refresh_queued := false


func _ready() -> void:
	_land_buttons = [
		$Screen/LandButtons/LandButton1,
		$Screen/LandButtons/LandButton2,
		$Screen/LandButtons/LandButton3,
	]
	_panel_buttons = [
		$Screen/AreaMissionPanel/DungeonButtons/DungeonButton1,
		$Screen/AreaMissionPanel/DungeonButtons/DungeonButton2,
		$Screen/AreaMissionPanel/DungeonButtons/DungeonButton3,
		$Screen/AreaMissionPanel/DungeonButtons/DungeonButton4,
		$Screen/AreaMissionPanel/DungeonButtons/DungeonButton5,
		$Screen/AreaMissionPanel/DungeonButtons/DungeonButton6,
	]
	for index in _land_buttons.size():
		_land_buttons[index].pressed.connect(_on_land_button_pressed.bind(index))
	for index in _panel_buttons.size():
		_panel_buttons[index].pressed.connect(_on_panel_button_pressed.bind(index))

	back_button.pressed.connect(_on_back_pressed)
	help_button.pressed.connect(_on_help_pressed)
	if open_area_button != null:
		open_area_button.pressed.connect(_on_open_area_pressed)
	if area_mission_prev_button != null and not area_mission_prev_button.pressed.is_connected(_on_area_page_prev_pressed):
		area_mission_prev_button.pressed.connect(_on_area_page_prev_pressed)
	if area_mission_next_button != null and not area_mission_next_button.pressed.is_connected(_on_area_page_next_pressed):
		area_mission_next_button.pressed.connect(_on_area_page_next_pressed)
	floating_banner.pressed.connect(_on_open_area_pressed)

	help_panel.visible = false
	area_mission_panel.visible = false
	info_panel.visible = false
	if mission_runtime != null:
		mission_runtime.visible = false
	_wire_mission_runtime()
	help_text_label.text = MAP_HELP_TEXT
	header_title_label.text = "WORLD"
	marker_buttons_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	selection_flag.visible = false
	selection_arrow.visible = false
	floating_banner.visible = false
	_ensure_story_popup()
	_ensure_region_panel_layout()
	_ensure_route_entry_button()
	_start_menu_bgm()
	_apply_world_map_art()
	_connect_game_state_signals()

	_set_active_land(0, false)
	if not _restore_pending_return_context() and not _restore_pending_navigation_context():
		_maybe_show_land_intro_for_current_land()


func set_hosted_in_main_menu(enabled: bool) -> void:
	_hosted_in_main_menu = enabled
	if is_inside_tree():
		call_deferred("refresh_unlock_state")


func debug_open_visual_target(target_id: String, options: Dictionary = {}) -> bool:
	var normalized := target_id.strip_edges().to_lower()
	var requested_land_index := _debug_resolve_land_index(options)
	if requested_land_index < 0:
		return false
	_set_active_land(requested_land_index, true)
	_set_map_ui_visible(true)
	if _debug_has_marker_capture_override(options) or _debug_has_location_capture_override(options):
		var requested_marker := _debug_resolve_marker_name_for_capture(options, normalized != "map_dungeon_panel")
		if requested_marker == "":
			return false
		_selected_marker_name = requested_marker
		_update_selected_area(false)
	match normalized:
		"map_land":
			return true
		"map_location_panel":
			return _debug_open_area_panel_for_capture(true, options)
		"map_dungeon_panel":
			return _debug_open_area_panel_for_capture(false, options)
		_:
			return false


func debug_visual_target_ready(target_id: String) -> bool:
	var normalized := target_id.strip_edges().to_lower()
	match normalized:
		"map_land":
			return not area_mission_panel.visible and info_panel.visible and not _current_land_id().is_empty()
		"map_location_panel":
			return area_mission_panel.visible and _area_panel_mode == AreaPanelMode.LOCATION and _selected_location.is_empty()
		"map_dungeon_panel":
			return area_mission_panel.visible and _area_panel_mode == AreaPanelMode.DUNGEON and not _selected_location.is_empty()
		_:
			return false


func refresh_unlock_state() -> void:
	_unlock_refresh_queued = false
	if not is_inside_tree():
		return
	_refresh_land_button_states()
	var map_node := _current_map_node()
	if map_node != null:
		_update_overlay_highlights(map_node)
	if not _selected_marker_name.is_empty():
		_update_selected_area(false)
	if area_mission_panel.visible:
		_refresh_area_panel()
	if land_map_runtime != null and is_instance_valid(land_map_runtime) and land_map_runtime.has_method("refresh_unlock_state"):
		land_map_runtime.call("refresh_unlock_state")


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


func _apply_world_map_art() -> void:
	var header_bar := $Screen/HeaderBar as TextureRect
	if header_bar != null:
		header_bar.texture = _atlas_texture(COMMON_ATLAS_PATH, WORLD_TOPIC_RECT)
		header_bar.stretch_mode = TextureRect.STRETCH_SCALE
	_ensure_world_header_layout()
	for button in _land_buttons:
		_assign_land_button_art(button)


func _ensure_world_header_layout() -> void:
	screen_root.clip_contents = true
	var header_shadow := $Screen/HeaderShadow as ColorRect
	if header_shadow != null:
		header_shadow.position = WORLD_HEADER_SHADOW_POSITION
		header_shadow.size = WORLD_HEADER_SHADOW_SIZE
	var header_bar := $Screen/HeaderBar as TextureRect
	if header_bar != null:
		header_bar.position = WORLD_HEADER_BAR_POSITION
		header_bar.size = WORLD_HEADER_BAR_SIZE
		header_bar.custom_minimum_size = Vector2.ZERO
		header_bar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		header_bar.stretch_mode = TextureRect.STRETCH_SCALE
	if back_button != null:
		back_button.position = WORLD_BACK_BUTTON_POSITION
		back_button.size = WORLD_BACK_BUTTON_SIZE
		back_button.custom_minimum_size = Vector2.ZERO
		back_button.ignore_texture_size = true
		back_button.stretch_mode = TextureButton.STRETCH_SCALE


func _assign_land_button_art(button: TextureButton) -> void:
	if button == null:
		return
	var normal := _atlas_texture(COMMON_ATLAS_PATH, WORLD_TAB_UP_RECT)
	var pressed := _atlas_texture(COMMON_ATLAS_PATH, WORLD_TAB_DOWN_RECT)
	# Respect scene-authored button art when it is already present so UI tweaks in MapScene.tscn stick.
	if button.texture_normal == null:
		button.texture_normal = normal
	if button.texture_pressed == null:
		button.texture_pressed = pressed
	if button.texture_hover == null:
		button.texture_hover = button.texture_normal
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.toggle_mode = true
	if not button.has_meta("lock_texture") or button.get_meta("lock_texture") == null:
		button.set_meta("lock_texture", _atlas_texture(COMMON_ATLAS_PATH, BUTTON_LOCK_RECT))


func _ensure_region_panel_layout() -> void:
	if info_panel == null:
		return
	info_panel.position = REGION_PANEL_POSITION
	info_panel.size = REGION_PANEL_SIZE
	info_panel.custom_minimum_size = REGION_PANEL_SIZE
	info_panel.mouse_filter = Control.MOUSE_FILTER_STOP

	var background := info_panel.get_node_or_null("Background") as TextureRect
	if background != null:
		background.position = Vector2.ZERO
		background.size = REGION_PANEL_SIZE
		background.scale = Vector2.ONE
		background.mouse_filter = Control.MOUSE_FILTER_IGNORE
		background.ignore_texture_size = true
		background.stretch_mode = TextureRect.STRETCH_SCALE

	_apply_region_label_box(source_label, Vector2(32.0, 22.0), Vector2(500.0, 24.0), 15, Color(0.86, 0.82, 0.70, 1.0), false)
	_apply_region_label_box(area_name_label, Vector2(32.0, 50.0), Vector2(504.0, 42.0), 27, Color(0.98, 0.96, 0.90, 1.0), false)
	_apply_region_label_box(area_detail_label, Vector2(32.0, 100.0), Vector2(304.0, 78.0), 14, Color(0.92, 0.90, 0.84, 1.0), true)
	_apply_region_label_box(area_preview_label, Vector2(32.0, 188.0), Vector2(304.0, 76.0), 13, Color(0.76, 0.74, 0.69, 1.0), true)
	_apply_region_label_box(land_hint_label, Vector2(32.0, 312.0), Vector2(308.0, 74.0), 12, Color(0.86, 0.81, 0.56, 1.0), true)
	_apply_region_label_box(status_label, Vector2(358.0, 264.0), Vector2(188.0, 52.0), 12, Color(0.98, 0.91, 0.61, 1.0), true)

	if open_area_button != null:
		open_area_button.position = Vector2(262.0, 318.0)
		open_area_button.size = Vector2(290.0, 58.0)
		open_area_button.scale = Vector2.ONE
		open_area_button.custom_minimum_size = Vector2.ZERO
		open_area_button.ignore_texture_size = true
		open_area_button.stretch_mode = TextureButton.STRETCH_SCALE
		open_area_button.mouse_filter = Control.MOUSE_FILTER_STOP
		_set_open_area_button_label("ENTER ROUTE")

	_prepare_area_page_button(area_mission_prev_button, AREA_PAGE_PREV_POSITION, "PREV")
	_prepare_area_page_button(area_mission_next_button, AREA_PAGE_NEXT_POSITION, "NEXT")
	_ensure_region_route_rows()


func _prepare_area_page_button(button: TextureButton, button_position: Vector2, label_text: String) -> void:
	if button == null:
		return
	var target_size := Vector2(
		max(AREA_PAGE_BUTTON_SIZE.x, MIN_TOUCH_TARGET_SIZE.x),
		max(AREA_PAGE_BUTTON_SIZE.y, MIN_TOUCH_TARGET_SIZE.y)
	)
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.position = button_position
	button.custom_minimum_size = target_size
	button.size = target_size
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.pivot_offset = target_size * 0.5
	for child: Node in button.get_children():
		var label := child as Label
		if label == null:
			continue
		label.text = label_text
		label.set_anchors_preset(Control.PRESET_TOP_LEFT, false)
		label.offset_left = 0.0
		label.offset_top = 0.0
		label.offset_right = target_size.x
		label.offset_bottom = target_size.y
		label.position = Vector2.ZERO
		label.size = target_size
		label.custom_minimum_size = target_size
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_font_size_override("font_size", 12)


func _apply_region_label_box(label: Label, box_position: Vector2, box_size: Vector2, font_size: int, font_color: Color, wrap_text: bool) -> void:
	if label == null:
		return
	label.position = box_position
	label.size = box_size
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", font_color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap_text else TextServer.AUTOWRAP_OFF
	label.clip_text = true


func _ensure_region_route_rows() -> void:
	if info_panel == null:
		return
	_region_route_rows_root = info_panel.get_node_or_null("RegionRouteRows") as Control
	if _region_route_rows_root == null:
		_region_route_rows_root = Control.new()
		_region_route_rows_root.name = "RegionRouteRows"
		info_panel.add_child(_region_route_rows_root)
	_region_route_rows_root.position = Vector2(354.0, 96.0)
	_region_route_rows_root.size = Vector2(198.0, 154.0)
	_region_route_rows_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_region_route_name_labels.clear()
	_region_route_meta_labels.clear()

	for index in REGION_ROUTE_ROW_COUNT:
		var row := _region_route_rows_root.get_node_or_null("RouteRow%d" % (index + 1)) as ColorRect
		if row == null:
			row = ColorRect.new()
			row.name = "RouteRow%d" % (index + 1)
			_region_route_rows_root.add_child(row)
		row.position = Vector2(0.0, float(index) * 39.0)
		row.size = Vector2(198.0, 34.0)
		row.color = Color(0.18, 0.08, 0.035, 0.76)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var name_label := row.get_node_or_null("NameLabel") as Label
		if name_label == null:
			name_label = Label.new()
			name_label.name = "NameLabel"
			row.add_child(name_label)
		_apply_region_label_box(name_label, Vector2(10.0, 2.0), Vector2(178.0, 16.0), 12, Color(0.98, 0.94, 0.78, 1.0), false)

		var meta_label := row.get_node_or_null("MetaLabel") as Label
		if meta_label == null:
			meta_label = Label.new()
			meta_label.name = "MetaLabel"
			row.add_child(meta_label)
		_apply_region_label_box(meta_label, Vector2(10.0, 17.0), Vector2(178.0, 15.0), 10, Color(0.72, 0.68, 0.58, 1.0), false)

		_region_route_name_labels.append(name_label)
		_region_route_meta_labels.append(meta_label)


func _set_open_area_button_label(text: String) -> void:
	if open_area_button == null:
		return
	var label := open_area_button.get_node_or_null("Label") as Label
	if label == null:
		return
	label.position = Vector2.ZERO
	label.size = open_area_button.size
	label.add_theme_font_size_override("font_size", 18)
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true


func _debug_open_area_panel_for_capture(prefer_location_panel: bool, options: Dictionary = {}) -> bool:
	var marker_name := _debug_resolve_marker_name_for_capture(options, prefer_location_panel)
	if marker_name == "":
		return false
	_selected_marker_name = marker_name
	_update_selected_area(false)
	_open_campaign_panel()
	var locations := QuestCampaignCatalogScript.get_locations_for_land(_current_land_id())
	var selected_location := _debug_resolve_location_for_capture(options)
	if _debug_has_location_capture_override(options) and selected_location.is_empty():
		return false
	if prefer_location_panel:
		var page_location_number := int(selected_location.get("number", 0))
		if page_location_number <= 0:
			var marker_locations := QuestCampaignCatalogScript.get_marker_location_numbers(_current_land_id(), marker_name)
			if not marker_locations.is_empty():
				page_location_number = int(marker_locations[0])
		if page_location_number > 0:
			_active_location_page = _location_page_for_number(locations, page_location_number)
		_selected_location = {}
		_area_panel_mode = AreaPanelMode.LOCATION
		_refresh_area_panel()
		return area_mission_panel.visible and _area_panel_mode == AreaPanelMode.LOCATION
	if selected_location.is_empty():
		var marker_locations := QuestCampaignCatalogScript.get_marker_location_numbers(_current_land_id(), marker_name)
		if marker_locations.is_empty():
			return false
		selected_location = QuestCampaignCatalogScript.get_location(_current_land_id(), int(marker_locations[0]))
	if selected_location.is_empty():
		return false
	_selected_location = selected_location.duplicate(true)
	_area_panel_mode = AreaPanelMode.DUNGEON
	_refresh_area_panel()
	return area_mission_panel.visible and _area_panel_mode == AreaPanelMode.DUNGEON


func _debug_pick_marker_for_capture(prefer_location_panel: bool) -> String:
	var land_id := _current_land_id()
	var marker_map: Dictionary = _current_land().get("markers", {})
	var fallback_marker := str(_selected_marker_name)
	for marker_variant in marker_map.keys():
		var marker_name := str(marker_variant)
		var marker_locations := QuestCampaignCatalogScript.get_marker_location_numbers(land_id, marker_name)
		if prefer_location_panel and marker_locations.size() > 1:
			return marker_name
		if not prefer_location_panel and marker_locations.size() == 1:
			return marker_name
		if fallback_marker == "":
			fallback_marker = marker_name
	return fallback_marker


func _debug_resolve_land_index(options: Dictionary) -> int:
	if options.has("land_id"):
		return _land_index_for_id(str(options.get("land_id", "")).strip_edges())
	if options.has("land_name"):
		var requested_name := str(options.get("land_name", "")).strip_edges().to_lower()
		for land_index in LANDS.size():
			if str(LANDS[land_index].get("name", "")).strip_edges().to_lower() == requested_name:
				return land_index
		return -1
	return clampi(int(options.get("land_index", 0)), 0, max(LANDS.size() - 1, 0))


func _debug_resolve_marker_name_for_capture(options: Dictionary, prefer_location_panel: bool) -> String:
	var requested_marker := str(options.get("marker_name", options.get("selected_marker_name", ""))).strip_edges()
	if not requested_marker.is_empty():
		return _debug_find_marker_name(requested_marker)
	var selected_location := _debug_resolve_location_for_capture(options)
	if not selected_location.is_empty():
		return QuestCampaignCatalogScript.get_marker_for_location(_current_land_id(), int(selected_location.get("number", 0)))
	return _debug_pick_marker_for_capture(prefer_location_panel)


func _debug_find_marker_name(value: String) -> String:
	var requested_marker := value.strip_edges().to_lower()
	if requested_marker == "":
		return ""
	var markers: Dictionary = _current_land().get("markers", {})
	for marker_variant in markers.keys():
		var marker_name := str(marker_variant)
		if marker_name.strip_edges().to_lower() == requested_marker:
			return marker_name
		var marker_data: Dictionary = markers.get(marker_variant, {})
		if str(marker_data.get("display_name", "")).strip_edges().to_lower() == requested_marker:
			return marker_name
	return ""


func _debug_resolve_location_for_capture(options: Dictionary) -> Dictionary:
	var land_id := _current_land_id()
	if options.has("location_number"):
		return QuestCampaignCatalogScript.get_location(land_id, int(options.get("location_number", 0))).duplicate(true)
	var locations := QuestCampaignCatalogScript.get_locations_for_land(land_id)
	if options.has("location_index"):
		var location_index := int(options.get("location_index", -1))
		if location_index >= 0 and location_index < locations.size():
			return (locations[location_index] as Dictionary).duplicate(true)
		return {}
	var requested_name := str(options.get("location_name", "")).strip_edges().to_lower()
	if requested_name == "":
		return {}
	for location_variant in locations:
		if location_variant is Dictionary and str((location_variant as Dictionary).get("name", "")).strip_edges().to_lower() == requested_name:
			return (location_variant as Dictionary).duplicate(true)
	return {}


func _debug_has_marker_capture_override(options: Dictionary) -> bool:
	return not str(options.get("marker_name", options.get("selected_marker_name", ""))).strip_edges().is_empty()


func _debug_has_location_capture_override(options: Dictionary) -> bool:
	return options.has("location_number") or options.has("location_index") or not str(options.get("location_name", "")).strip_edges().is_empty()


func _atlas_texture(path: String, rect: Rect2) -> AtlasTexture:
	var texture := AtlasTexture.new()
	var atlas := load(path) as Texture2D
	if atlas == null:
		push_warning("Map atlas texture is missing: %s" % path)
	texture.atlas = atlas
	texture.region = rect
	texture.filter_clip = true
	return texture


func _restore_pending_navigation_context() -> bool:
	var state := _game_state()
	if state == null or not state.has_method("consume_pending_quest_nav_context"):
		return false
	var context: Dictionary = state.consume_pending_quest_nav_context()
	if context.is_empty():
		return false
	var land_id := str(context.get("land_id", ""))
	var land_index := _land_index_for_id(land_id)
	if land_index < 0:
		return false
	_set_active_land(land_index, true)
	var marker_name := str(context.get("selected_marker_name", ""))
	if marker_name.is_empty():
		marker_name = QuestCampaignCatalogScript.get_marker_for_location(land_id, int(context.get("location_number", 0)))
	if marker_name == "":
		return true
	_selected_marker_name = marker_name
	_update_selected_area(false)
	return true


func _enter_selected_land_route() -> void:
	if _selected_marker_name.is_empty():
		return
	var land_id := _current_land_id()
	var marker_locations := QuestCampaignCatalogScript.get_marker_location_numbers(land_id, _selected_marker_name)
	if marker_locations.is_empty():
		status_label.text = "That marker does not open a route yet."
		_play_player(ui_back_sfx)
		return
	if not _is_marker_route_unlocked(_selected_marker_name):
		status_label.text = _marker_route_lock_reason(_selected_marker_name)
		_play_player(ui_back_sfx)
		return
	var context := {
		"land_id": land_id,
		"selected_marker_name": _selected_marker_name,
		"location_number": int(marker_locations[0]),
	}
	var state := _game_state()
	if state != null and state.has_method("set_pending_quest_nav_context"):
		state.set_pending_quest_nav_context(context)
	_play_player(land_enter_sfx if land_enter_sfx != null else ui_go_sfx)
	_open_land_map_runtime(context)


func _ensure_route_entry_button() -> void:
	if _route_entry_button != null:
		return
	_route_entry_button = Button.new()
	_route_entry_button.name = "RouteEntryHotspot"
	_route_entry_button.flat = true
	_route_entry_button.focus_mode = Control.FOCUS_NONE
	_route_entry_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_route_entry_button.modulate = Color(1, 1, 1, 0)
	_route_entry_button.visible = false
	_route_entry_button.pressed.connect(_on_open_area_pressed)
	$Screen.add_child(_route_entry_button)
	_route_entry_button.mouse_filter = Control.MOUSE_FILTER_STOP
	_route_entry_button.move_to_front()


func _on_land_button_pressed(index: int) -> void:
	var target_land_id := str(LANDS[clampi(index, 0, LANDS.size() - 1)]["id"])
	if not _is_land_unlocked(target_land_id):
		status_label.text = "You must complete the quests in Brikeaz before you can enter Lysis." if target_land_id == QuestCampaignCatalogScript.LAND_ID_LYSIS else "That continent is still locked. Clear the previous continent chain first."
		_play_player(ui_back_sfx)
		return
	if index == _active_land_index:
		_play_player(ui_select_sfx)
		return
	_play_player(ui_select_sfx)
	_play_player(popup_sfx)
	_hide_area_mission_panel()
	_set_active_land(index, true)
	_maybe_show_land_intro_for_current_land()


func _on_back_pressed() -> void:
	if area_mission_panel.visible:
		_on_area_mission_close_pressed()
		return
	_play_player(ui_back_sfx)
	if _hosted_in_main_menu:
		return_to_main_menu_requested.emit()
		return
	var return_scene_path := _main_menu_return_scene_path()
	if not return_scene_path.is_empty():
		get_tree().change_scene_to_file(return_scene_path)
		return
	status_label.text = "Back button pressed."


func _on_help_pressed() -> void:
	help_panel.visible = not help_panel.visible
	_play_player(popup_sfx)
	status_label.text = "Map help %s." % ("opened" if help_panel.visible else "closed")


func _on_open_area_pressed() -> void:
	if _selected_marker_name.is_empty():
		return
	_enter_selected_land_route()


func _open_campaign_panel() -> void:
	var land_id := _current_land_id()
	var marker_locations := QuestCampaignCatalogScript.get_marker_location_numbers(land_id, _selected_marker_name)
	area_mission_panel.visible = true
	_active_location_page = 0
	_selected_location = {}
	if marker_locations.size() == 1:
		_selected_location = QuestCampaignCatalogScript.get_location(land_id, int(marker_locations[0]))
		_area_panel_mode = AreaPanelMode.DUNGEON
	else:
		_area_panel_mode = AreaPanelMode.LOCATION
		if not marker_locations.is_empty():
			var locations := QuestCampaignCatalogScript.get_locations_for_land(land_id)
			_active_location_page = _location_page_for_number(locations, int(marker_locations[0]))
	_refresh_area_panel()
	_play_player(popup_sfx)


func _set_active_land(index: int, reset_selection: bool) -> void:
	_active_land_index = clampi(index, 0, LANDS.size() - 1)
	_hovered_marker_name = ""
	for land_index in LANDS.size():
		var map_node := get_node(LANDS[land_index]["map_node"]) as Node2D
		if map_node != null:
			_reset_map_overlay_hover_state(map_node)
			map_node.visible = land_index == _active_land_index
			_set_route_guides_visible(map_node, false)
	_refresh_land_button_states()

	var active_land: Dictionary = LANDS[_active_land_index]
	header_land_name_label.text = active_land["name"]
	status_label.text = "Map ready."
	help_panel.visible = false
	_hide_area_mission_panel()
	_rebuild_marker_buttons()
	var default_marker := str(active_land["default_marker"])
	if reset_selection or _selected_marker_name.is_empty() or not active_land["markers"].has(_selected_marker_name):
		_selected_marker_name = default_marker
	_update_selected_area(false)


func _refresh_land_button_states() -> void:
	for land_index in range(min(LANDS.size(), _land_buttons.size())):
		var button := _land_buttons[land_index]
		if button == null:
			continue
		var unlocked := _is_land_unlocked(str(LANDS[land_index]["id"]))
		button.button_pressed = land_index == _active_land_index
		button.disabled = land_index == _active_land_index or not unlocked
		button.modulate = Color(1, 1, 1, 1) if unlocked else Color(0.55, 0.55, 0.55, 1)
		var lock_icon := button.get_node_or_null("LockIcon") as TextureRect
		if not unlocked:
			if lock_icon == null:
				lock_icon = TextureRect.new()
				lock_icon.name = "LockIcon"
				lock_icon.position = Vector2(33.64, 4.64)
				lock_icon.size = Vector2(12.76, 15.08)
				lock_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
				lock_icon.texture = button.get_meta("lock_texture", null) as Texture2D
				lock_icon.stretch_mode = TextureRect.STRETCH_SCALE
				button.add_child(lock_icon)
			lock_icon.visible = true
		elif lock_icon != null:
			lock_icon.visible = false


func _rebuild_marker_buttons() -> void:
	for child in marker_buttons_root.get_children():
		child.queue_free()

	var land: Dictionary = LANDS[_active_land_index]
	var map_node := get_node(land["map_node"]) as Node2D
	if map_node == null:
		return

	for marker_name in land["markers"].keys():
		var button := Button.new()
		button.flat = true
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.modulate = Color(1, 1, 1, 0)
		button.tooltip_text = _marker_display_text(str(marker_name))
		var button_rect := _route_hotspot_screen_rect(map_node, str(marker_name))
		if button_rect.size.x <= 0.0 or button_rect.size.y <= 0.0:
			var marker_sprite := map_node.get_node_or_null(str(marker_name)) as Sprite2D
			if marker_sprite == null or marker_sprite.texture == null:
				continue
			button_rect = _sprite_screen_rect(map_node, marker_sprite).grow(4.0)
		var map_rect := Rect2(map_backing.position, map_backing.size)
		button_rect = button_rect.intersection(map_rect)
		if button_rect.size.x <= 0.0 or button_rect.size.y <= 0.0:
			continue
		button.position = button_rect.position
		button.size = button_rect.size
		button.pressed.connect(_on_marker_pressed.bind(marker_name))
		button.mouse_entered.connect(_on_marker_hover_changed.bind(marker_name, true))
		button.mouse_exited.connect(_on_marker_hover_changed.bind(marker_name, false))
		marker_buttons_root.add_child(button)


func _on_marker_pressed(marker_name: String) -> void:
	var land: Dictionary = LANDS[_active_land_index]
	if not land["markers"].has(marker_name):
		return
	_selected_marker_name = marker_name
	_pulse_marker_press(marker_name)
	_update_selected_area(true)
	_play_player(ui_select_sfx if _is_marker_route_unlocked(marker_name) else ui_back_sfx)


func _update_selected_area(_restart_banner_tween: bool) -> void:
	var land: Dictionary = LANDS[_active_land_index]
	if not land["markers"].has(_selected_marker_name):
		return

	var map_node := get_node(land["map_node"]) as Node2D
	var marker := _marker_anchor_node(map_node, _selected_marker_name)
	if marker == null:
		status_label.text = "Map marker is missing: %s." % _selected_marker_name
		return

	var marker_data: Dictionary = land["markers"][_selected_marker_name]
	var marker_screen := _marker_screen_position(map_node, marker)
	var grouped_locations := QuestCampaignCatalogScript.get_location_group_for_marker(str(land["id"]), _selected_marker_name)
	var route_unlocked := _is_marker_route_unlocked(_selected_marker_name)
	selection_flag.visible = true
	selection_arrow.visible = false
	floating_banner.visible = true
	var flag_position = _route_anchor_screen_position(map_node, _selected_marker_name, "FlagAnchor")
	selection_flag.position = flag_position if flag_position is Vector2 else marker_screen + FLAG_OFFSET

	floating_banner_label.text = _banner_text_for_group(grouped_locations, str(marker_data["display_name"]))
	_refresh_region_panel(_selected_marker_name, false)

	var banner_position = _route_anchor_screen_position(map_node, _selected_marker_name, "BannerAnchor")
	var raw_banner_position := Vector2.ZERO
	if banner_position is Vector2:
		raw_banner_position = banner_position
	else:
		var banner_offset: Vector2 = marker_data.get("banner_offset", Vector2(18.0, -48.0))
		banner_offset *= 2.0
		var unclamped_banner_pos := marker_screen + banner_offset
		var clamped_x := clampf(unclamped_banner_pos.x, 68.0, 252.0)
		var clamped_y := clampf(unclamped_banner_pos.y, 68.0, 318.0)
		raw_banner_position = Vector2(clamped_x, clamped_y)
	_banner_base_position = _banner_position_away_from_marker(marker_screen, raw_banner_position)
	floating_banner.position = _banner_base_position
	selection_flag.move_to_front()
	floating_banner.move_to_front()
	floating_banner.modulate = Color(1, 1, 1, 1) if route_unlocked else Color(0.68, 0.68, 0.68, 1)
	floating_banner.disabled = false
	if open_area_button != null:
		open_area_button.disabled = not route_unlocked
		open_area_button.modulate = Color(1, 1, 1, 1) if route_unlocked else Color(0.55, 0.55, 0.55, 1)
		_set_open_area_button_label("ENTER ROUTE" if route_unlocked else "LOCKED")
	status_label.text = "Selected %s. Tap the banner or ENTER ROUTE." % floating_banner_label.text if route_unlocked else _marker_route_lock_reason(_selected_marker_name)
	_refresh_route_entry_hotspot()
	_restart_banner_motion()
	_update_overlay_highlights(map_node)


func _refresh_region_panel(marker_name: String, preview_only: bool) -> void:
	var land := _current_land()
	var markers: Dictionary = land.get("markers", {})
	if marker_name.is_empty() or not markers.has(marker_name):
		return
	var marker_data: Dictionary = markers.get(marker_name, {})
	var land_id := str(land.get("id", ""))
	var grouped_locations := QuestCampaignCatalogScript.get_location_group_for_marker(land_id, marker_name)
	var route_unlocked := _is_marker_route_unlocked(marker_name)
	var raw_preview: Variant = marker_data.get("preview", [])
	var fallback_preview: Array = raw_preview if raw_preview is Array else []
	var heading := _group_heading_text(grouped_locations) if not grouped_locations.is_empty() else str(marker_data.get("display_name", marker_name))
	var detail := QuestStoryCatalogScript.location_summary(land_id, int(grouped_locations[0].get("number", 1))) if not grouped_locations.is_empty() else str(marker_data.get("detail", ""))
	var preview := _group_preview_text(grouped_locations) if not grouped_locations.is_empty() else _format_preview(fallback_preview)
	preview = _region_preview_text(land_id, marker_name, grouped_locations, preview)

	info_panel.visible = screen_root.visible
	source_label.text = "%s / %s%s" % [
		str(land.get("source_tag", "World-map route")),
		str(land.get("name", "")),
		" preview" if preview_only else "",
	]
	area_name_label.text = heading
	area_detail_label.text = detail
	area_preview_label.text = preview
	land_hint_label.text = _region_progress_summary(land_id, grouped_locations) if route_unlocked else _marker_route_lock_reason(marker_name)
	_refresh_region_route_rows(land_id, grouped_locations)

	if open_area_button != null:
		var button_enabled := route_unlocked and not preview_only
		open_area_button.disabled = not button_enabled
		open_area_button.modulate = Color(1, 1, 1, 1) if button_enabled else Color(0.55, 0.55, 0.55, 1)
		_set_open_area_button_label("SELECT" if preview_only else ("ENTER ROUTE" if route_unlocked else "LOCKED"))
	status_label.text = _region_progress_summary(land_id, grouped_locations) if route_unlocked else _marker_route_lock_reason(marker_name)


func _region_preview_text(land_id: String, marker_name: String, grouped_locations: Array, base_preview: String) -> String:
	if grouped_locations.size() > 1:
		return "%s / Chapters %d-%d." % [
			base_preview,
			int(grouped_locations[0].get("number", 1)),
			int(grouped_locations[grouped_locations.size() - 1].get("number", 1)),
		]
	var linked_location := QuestCampaignCatalogScript.get_location_for_marker(land_id, marker_name)
	if not linked_location.is_empty():
		var dungeon_count := (linked_location.get("dungeons", []) as Array).size()
		return "%s / Location: %s / %d dungeon%s." % [
			base_preview,
			str(linked_location.get("name", "")),
			dungeon_count,
			"" if dungeon_count == 1 else "s",
		]
	var exact_locations := QuestCampaignCatalogScript.get_locations_for_land(land_id)
	if not exact_locations.is_empty():
		return "%s / %d location%s available here." % [
			base_preview,
			exact_locations.size(),
			"" if exact_locations.size() == 1 else "s",
		]
	return base_preview


func _refresh_region_route_rows(land_id: String, grouped_locations: Array) -> void:
	_ensure_region_route_rows()
	if grouped_locations.is_empty():
		_set_region_route_row(0, "No linked route", "Route data is not mapped yet.", false)
		for index in range(1, REGION_ROUTE_ROW_COUNT):
			_set_region_route_row(index, "", "", false)
		return

	for index in REGION_ROUTE_ROW_COUNT:
		if index >= grouped_locations.size():
			_set_region_route_row(index, "", "", false)
			continue
		var location: Dictionary = grouped_locations[index]
		var location_number := int(location.get("number", 0))
		var dungeons: Array = location.get("dungeons", [])
		var unlocked := _is_location_unlocked(location_number)
		var first_dungeon := str(dungeons[0]) if not dungeons.is_empty() else "No dungeon route"
		var meta := "%s / %s" % [first_dungeon, _location_progress_text(land_id, location)]
		if not unlocked:
			meta = "LOCKED / %s" % meta
		_set_region_route_row(index, str(location.get("name", "")), meta, unlocked)


func _set_region_route_row(index: int, title: String, meta: String, enabled: bool) -> void:
	if index < 0 or index >= _region_route_name_labels.size() or index >= _region_route_meta_labels.size():
		return
	var name_label := _region_route_name_labels[index]
	var meta_label := _region_route_meta_labels[index]
	var row := name_label.get_parent() as ColorRect
	if row != null:
		row.visible = not title.is_empty()
		row.color = Color(0.18, 0.08, 0.035, 0.76) if enabled else Color(0.12, 0.10, 0.09, 0.72)
	name_label.text = title
	name_label.modulate = Color(1, 1, 1, 1) if enabled else Color(0.72, 0.72, 0.72, 1)
	meta_label.text = meta
	meta_label.modulate = Color(1, 1, 1, 1) if enabled else Color(0.66, 0.66, 0.66, 1)


func _location_progress_text(land_id: String, location: Dictionary) -> String:
	var counts := _location_clear_counts(land_id, location)
	var total := int(counts.get("total", 0))
	var cleared := int(counts.get("cleared", 0))
	if total <= 0:
		return "No stage data"
	return "%d/%d CLEAR" % [cleared, total]


func _region_progress_summary(land_id: String, grouped_locations: Array) -> String:
	if grouped_locations.is_empty():
		return "No route data yet."
	var total := 0
	var cleared := 0
	for location_variant in grouped_locations:
		if location_variant is not Dictionary:
			continue
		var counts := _location_clear_counts(land_id, location_variant as Dictionary)
		total += int(counts.get("total", 0))
		cleared += int(counts.get("cleared", 0))
	if total <= 0:
		return "%d location%s available." % [grouped_locations.size(), "" if grouped_locations.size() == 1 else "s"]
	if cleared >= total:
		return "%d/%d CLEAR. Region complete." % [cleared, total]
	return "%d/%d CLEAR. %s" % [cleared, total, _next_region_route_hint(land_id, grouped_locations)]


func _location_clear_counts(land_id: String, location: Dictionary) -> Dictionary:
	var dungeons: Array = location.get("dungeons", [])
	var total := dungeons.size() * QuestCampaignCatalogScript.boss_stage_number()
	var cleared := 0
	var state := _game_state()
	if state != null and state.has_method("is_quest_stage_cleared"):
		var location_number := int(location.get("number", 0))
		for dungeon_index in dungeons.size():
			for stage_number in range(1, QuestCampaignCatalogScript.boss_stage_number() + 1):
				var stage_id := QuestCampaignCatalogScript.stage_id_key(land_id, location_number, dungeon_index, stage_number)
				if _safe_bool(state.is_quest_stage_cleared(stage_id)):
					cleared += 1
	return {"cleared": cleared, "total": total}


func _next_region_route_hint(land_id: String, grouped_locations: Array) -> String:
	var state := _game_state()
	for location_variant in grouped_locations:
		if location_variant is not Dictionary:
			continue
		var location := location_variant as Dictionary
		var location_number := int(location.get("number", 0))
		if not _is_location_unlocked(location_number):
			continue
		var dungeons: Array = location.get("dungeons", [])
		for dungeon_index in dungeons.size():
			if not _is_dungeon_unlocked(location_number, dungeon_index):
				continue
			var completed := false
			if state != null and state.has_method("is_quest_dungeon_completed"):
				completed = _safe_bool(state.is_quest_dungeon_completed(land_id, location_number, dungeon_index))
			if completed:
				continue
			return "Next: %s - %s." % [
				QuestStoryCatalogScript.short_location_name(str(location.get("name", ""))),
				str(dungeons[dungeon_index]),
			]
	if _all_region_locations_completed(land_id, grouped_locations):
		return "All routes in this region are clear."
	return "Clear the previous route to unlock this region."


func _all_region_locations_completed(land_id: String, grouped_locations: Array) -> bool:
	var state := _game_state()
	if state == null or not state.has_method("is_quest_location_completed"):
		return false
	if grouped_locations.is_empty():
		return false
	for location_variant in grouped_locations:
		if location_variant is not Dictionary:
			continue
		if not _safe_bool(state.is_quest_location_completed(land_id, int((location_variant as Dictionary).get("number", 0)))):
			return false
	return true


func _update_overlay_highlights(map_node: Node2D) -> void:
	var marker_map: Dictionary = _current_land().get("markers", {})
	for child in map_node.get_children():
		var sprite := child as Sprite2D
		if sprite == null or sprite.name == "Background" or not marker_map.has(str(sprite.name)):
			continue
		var marker_name := str(sprite.name)
		var unlocked := _is_marker_route_unlocked(marker_name)
		sprite.visible = true
		if marker_name == _hovered_marker_name:
			sprite.modulate = MAP_MARKER_HOVER_COLOR if unlocked else MAP_MARKER_LOCKED_HOVER_COLOR
		elif marker_name == _selected_marker_name:
			sprite.modulate = MAP_MARKER_SELECTED_COLOR if unlocked else MAP_MARKER_LOCKED_HOVER_COLOR
		else:
			sprite.modulate = Color(1, 1, 1, 1) if unlocked else MAP_MARKER_LOCKED_COLOR


func _marker_screen_position(map_node: Node2D, marker: Node2D) -> Vector2:
	return map_viewport.position + map_node.position + Vector2(marker.position.x * map_node.scale.x, marker.position.y * map_node.scale.y)


func _on_marker_hover_changed(marker_name: String, hovered: bool) -> void:
	var map_node := _current_map_node()
	if map_node == null:
		return
	var marker_sprite := map_node.get_node_or_null(marker_name) as Sprite2D
	if marker_sprite == null:
		return
	if hovered:
		_hovered_marker_name = marker_name
		_refresh_region_panel(marker_name, true)
		status_label.text = "Tap to move the flag to %s." % _marker_display_text(marker_name) if _is_marker_route_unlocked(marker_name) else _marker_route_lock_reason(marker_name)
	elif _hovered_marker_name == marker_name:
		_hovered_marker_name = ""
		if not _selected_marker_name.is_empty():
			_refresh_region_panel(_selected_marker_name, false)
		if not _selected_marker_name.is_empty():
			status_label.text = "Selected %s. Tap the banner or ENTER ROUTE." % _marker_display_text(_selected_marker_name) if _is_marker_route_unlocked(_selected_marker_name) else _marker_route_lock_reason(_selected_marker_name)
	_animate_marker_hover(marker_sprite, hovered)
	_update_overlay_highlights(map_node)


func _animate_marker_hover(marker_sprite: Sprite2D, hovered: bool) -> void:
	if marker_sprite == null:
		return
	if not marker_sprite.has_meta("base_scale"):
		marker_sprite.set_meta("base_scale", marker_sprite.scale)
	var base_scale := marker_sprite.get_meta("base_scale", marker_sprite.scale) as Vector2
	var target_scale := base_scale * MAP_MARKER_HOVER_SCALE if hovered else base_scale
	var marker_id := marker_sprite.get_instance_id()
	var existing_tween := _marker_hover_tweens.get(marker_id, null) as Tween
	if existing_tween != null:
		existing_tween.kill()
	var tween := create_tween()
	_marker_hover_tweens[marker_id] = tween
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(marker_sprite, "scale", target_scale, MAP_MARKER_HOVER_DURATION)
	tween.finished.connect(func() -> void:
		if _marker_hover_tweens.get(marker_id, null) == tween:
			_marker_hover_tweens.erase(marker_id)
	)


func _reset_map_overlay_hover_state(map_node: Node2D) -> void:
	if map_node == null:
		return
	for child in map_node.get_children():
		var sprite := child as Sprite2D
		if sprite == null or sprite.name == "Background":
			continue
		if sprite.has_meta("base_scale"):
			sprite.scale = sprite.get_meta("base_scale", sprite.scale)
		var marker_id := sprite.get_instance_id()
		var active_tween := _marker_hover_tweens.get(marker_id, null) as Tween
		if active_tween != null:
			active_tween.kill()
			_marker_hover_tweens.erase(marker_id)
		var press_tween := _marker_press_tweens.get(marker_id, null) as Tween
		if press_tween != null:
			press_tween.kill()
			_marker_press_tweens.erase(marker_id)
		sprite.modulate = Color(1, 1, 1, 1)


func _pulse_marker_press(marker_name: String) -> void:
	var map_node := _current_map_node()
	if map_node == null:
		return
	var marker_sprite := map_node.get_node_or_null(marker_name) as Sprite2D
	if marker_sprite == null:
		return
	if not marker_sprite.has_meta("base_scale"):
		marker_sprite.set_meta("base_scale", marker_sprite.scale)
	var base_scale := marker_sprite.get_meta("base_scale", marker_sprite.scale) as Vector2
	var marker_id := marker_sprite.get_instance_id()
	var active_hover := _marker_hover_tweens.get(marker_id, null) as Tween
	if active_hover != null:
		active_hover.kill()
		_marker_hover_tweens.erase(marker_id)
	var active_press := _marker_press_tweens.get(marker_id, null) as Tween
	if active_press != null:
		active_press.kill()
	var release_scale := base_scale * (MAP_MARKER_HOVER_SCALE if marker_name == _hovered_marker_name else 1.0)
	var tween := create_tween()
	_marker_press_tweens[marker_id] = tween
	tween.set_trans(Tween.TRANS_BACK)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(marker_sprite, "scale", base_scale * MAP_PRESS_PULSE_SCALE, MAP_PRESS_PULSE_DURATION)
	tween.tween_property(marker_sprite, "scale", release_scale, MAP_PRESS_PULSE_DURATION)
	tween.finished.connect(func() -> void:
		if _marker_press_tweens.get(marker_id, null) == tween:
			_marker_press_tweens.erase(marker_id)
	)


func _map_local_to_screen(map_node: Node2D, local_position: Vector2) -> Vector2:
	return map_viewport.position + map_node.position + Vector2(local_position.x * map_node.scale.x, local_position.y * map_node.scale.y)


func _route_guide_marker(map_node: Node2D, marker_name: String) -> Node2D:
	if map_node == null:
		return null
	return map_node.get_node_or_null("%s/%s" % [ROUTE_GUIDES_ROOT, marker_name]) as Node2D


func _marker_anchor_node(map_node: Node2D, marker_name: String) -> Node2D:
	if map_node == null:
		return null
	var marker := map_node.get_node_or_null("Markers/%s" % marker_name) as Node2D
	if marker != null:
		return marker
	marker = _route_guide_marker(map_node, marker_name)
	if marker != null:
		return marker
	return map_node.get_node_or_null(marker_name) as Node2D


func _route_anchor_screen_position(map_node: Node2D, marker_name: String, anchor_name: String) -> Variant:
	var marker_guide := _route_guide_marker(map_node, marker_name)
	if marker_guide == null:
		return null
	var anchor := marker_guide.get_node_or_null(anchor_name) as Node2D
	if anchor == null:
		return null
	return _map_local_to_screen(map_node, marker_guide.position + anchor.position)


func _route_hotspot_screen_rect(map_node: Node2D, marker_name: String) -> Rect2:
	var marker_guide := _route_guide_marker(map_node, marker_name)
	if marker_guide == null:
		return Rect2()
	var hotspot := marker_guide.get_node_or_null("HotspotGuide") as Control
	if hotspot == null:
		return Rect2()
	var top_left_local := marker_guide.position + hotspot.position
	var hotspot_scale := hotspot.scale.abs()
	var size_local := Vector2(hotspot.size.x * hotspot_scale.x, hotspot.size.y * hotspot_scale.y)
	var top_left_screen := _map_local_to_screen(map_node, top_left_local)
	var size_screen := Vector2(size_local.x * map_node.scale.x, size_local.y * map_node.scale.y)
	return Rect2(top_left_screen, size_screen)


func _set_route_guides_visible(map_node: Node2D, guides_visible: bool) -> void:
	if map_node == null:
		return
	var guides := map_node.get_node_or_null(ROUTE_GUIDES_ROOT) as CanvasItem
	if guides != null:
		guides.visible = guides_visible


func _sprite_screen_rect(map_node: Node2D, sprite: Sprite2D) -> Rect2:
	var sprite_scale := map_node.scale * sprite.scale
	var sprite_size := sprite.texture.get_size() * sprite_scale
	var sprite_center := map_viewport.position + map_node.position + Vector2(sprite.position.x * map_node.scale.x, sprite.position.y * map_node.scale.y)
	return Rect2(sprite_center - (sprite_size * 0.5), sprite_size)


func _sprite_screen_rect_for_node(sprite: Sprite2D) -> Rect2:
	if sprite == null or sprite.texture == null:
		return Rect2()
	var sprite_size := sprite.texture.get_size() * sprite.scale.abs()
	return Rect2(sprite.position - (sprite_size * 0.5), sprite_size)


func _control_screen_rect(control: Control) -> Rect2:
	if control == null:
		return Rect2()
	var size := control.size * control.scale.abs()
	return Rect2(control.position, size)


func _banner_position_away_from_marker(marker_screen: Vector2, proposed_position: Vector2) -> Vector2:
	var map_rect := Rect2(map_backing.position, map_backing.size)
	var banner_size := floating_banner.size * floating_banner.scale.abs()
	if banner_size.x <= 0.0 or banner_size.y <= 0.0:
		banner_size = Vector2(208.0, 48.0)
	var min_x := map_rect.position.x + FLOATING_BANNER_EDGE_PADDING
	var max_x := map_rect.end.x - banner_size.x - FLOATING_BANNER_EDGE_PADDING
	var top_y := map_rect.position.y + FLOATING_BANNER_EDGE_PADDING
	var bottom_y := map_rect.end.y - banner_size.y - FLOATING_BANNER_EDGE_PADDING
	var marker_mid_y := map_rect.position.y + (map_rect.size.y * 0.5)
	var preferred_y := bottom_y if marker_screen.y < marker_mid_y else top_y
	return Vector2(
		clampf(proposed_position.x, min_x, max_x),
		clampf(preferred_y, top_y, bottom_y)
	)


func _marker_display_text(marker_name: String) -> String:
	var land := _current_land()
	var markers: Dictionary = land.get("markers", {})
	var marker_data: Dictionary = markers.get(marker_name, {})
	var fallback_text := str(marker_data.get("display_name", marker_name))
	var grouped_locations := QuestCampaignCatalogScript.get_location_group_for_marker(str(land["id"]), marker_name)
	return _banner_text_for_group(grouped_locations, fallback_text)


func _is_marker_route_unlocked(marker_name: String) -> bool:
	var marker_locations := QuestCampaignCatalogScript.get_marker_location_numbers(_current_land_id(), marker_name)
	if marker_locations.is_empty():
		return false
	for location_number in marker_locations:
		if _is_location_unlocked(int(location_number)):
			return true
	return false


func _marker_route_lock_reason(marker_name: String) -> String:
	var marker_label := _marker_display_text(marker_name)
	var marker_locations := QuestCampaignCatalogScript.get_marker_location_numbers(_current_land_id(), marker_name)
	if marker_locations.is_empty():
		return "%s is not available yet." % marker_label
	return "%s locked. Clear the previous area first." % marker_label


func _refresh_route_entry_hotspot() -> void:
	if _route_entry_button == null:
		return
	# Map region clicks only select now. The actual enter targets are the visible banner and OPEN button.
	_route_entry_button.visible = false


func _current_map_node() -> Node2D:
	var land := _current_land()
	if land.is_empty():
		return null
	return get_node_or_null(land["map_node"]) as Node2D


func _format_preview(preview: Array) -> String:
	if preview.is_empty():
		return "No preview available."
	var parts: PackedStringArray = []
	for item in preview:
		parts.append(str(item))
	return " / ".join(parts)


func _restart_banner_motion() -> void:
	if _banner_tween != null:
		_banner_tween.kill()
	_banner_tween = create_tween()
	_banner_tween.set_loops()
	_banner_tween.tween_property(
		floating_banner,
		"position:y",
		_banner_base_position.y - BANNER_BOB_OFFSET,
		BANNER_BOB_DURATION
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_banner_tween.tween_property(
		floating_banner,
		"position:y",
		_banner_base_position.y + BANNER_BOB_OFFSET,
		BANNER_BOB_DURATION
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _play_player(player: AudioStreamPlayer) -> void:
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


func _refresh_area_panel() -> void:
	if not area_mission_panel.visible:
		return
	var land := _current_land()
	if land.is_empty():
		return
	var locations := QuestCampaignCatalogScript.get_locations_for_land(_current_land_id())
	if locations.is_empty():
		area_mission_status_label.text = "No locations are available here yet."
		return

	area_mission_panel.visible = true
	if _area_panel_mode == AreaPanelMode.LOCATION:
		_refresh_location_panel(land, locations)
	else:
		_refresh_dungeon_panel(land)


func _refresh_location_panel(land: Dictionary, locations: Array) -> void:
	_selected_location = {}
	var page_count := maxi(int(ceil(float(locations.size()) / float(_panel_buttons.size()))), 1)
	_active_location_page = clampi(_active_location_page, 0, page_count - 1)
	var page_start := _active_location_page * _panel_buttons.size()
	area_mission_title_label.text = str(land["name"])
	area_mission_subtitle_label.text = "Select Location"
	area_mission_note_label.text = "Choose a location to see its dungeons and battle route."
	area_mission_status_label.text = "Choose a location."
	area_mission_prev_button.visible = page_count > 1
	area_mission_next_button.visible = page_count > 1
	area_mission_prev_button.disabled = _active_location_page == 0
	area_mission_next_button.disabled = _active_location_page >= page_count - 1
	area_mission_page_label.visible = true
	area_mission_page_label.text = "PAGE %d / %d" % [_active_location_page + 1, page_count]
	_set_back_button_label("MAP")

	for index in _panel_buttons.size():
		var button := _panel_buttons[index]
		var location_index := page_start + index
		var has_location := location_index < locations.size()
		var location_data: Dictionary = locations[location_index] if has_location else {}
		var unlocked := has_location and _is_location_unlocked(int(location_data.get("number", 0)))
		button.visible = has_location
		button.disabled = not has_location or not unlocked
		button.modulate = Color(1, 1, 1, 1) if unlocked else Color(0.55, 0.55, 0.55, 1)
		if has_location:
			var location_label := str(location_data.get("name", ""))
			_set_panel_button_label(button, location_label if unlocked else "%s [LOCKED]" % location_label)
		else:
			_set_panel_button_label(button, "")

	var marker_numbers := QuestCampaignCatalogScript.get_marker_location_numbers(_current_land_id(), _selected_marker_name)
	if not marker_numbers.is_empty():
		var location_labels: PackedStringArray = []
		for marker_number in marker_numbers:
			var grouped_location := QuestCampaignCatalogScript.get_location(_current_land_id(), int(marker_number))
			if grouped_location.is_empty():
				continue
			location_labels.append(str(grouped_location.get("name", "")))
		if not location_labels.is_empty():
			area_mission_status_label.text = "This region leads to %s." % " / ".join(location_labels)
		var linked_page := _location_page_for_number(locations, int(marker_numbers[0]))
		if linked_page != _active_location_page:
			area_mission_note_label.text = "%s / Suggested page for this marker: %d." % [area_mission_note_label.text, linked_page + 1]


func _refresh_dungeon_panel(land: Dictionary) -> void:
	if _selected_location.is_empty():
		_area_panel_mode = AreaPanelMode.LOCATION
		_refresh_area_panel()
		return
	var dungeons: Array = _selected_location.get("dungeons", [])
	area_mission_title_label.text = str(_selected_location.get("name", ""))
	area_mission_subtitle_label.text = "%s / %s" % [str(land["name"]), str(_selected_location.get("name", ""))]
	area_mission_note_label.text = "Choose a dungeon to enter its stages and rewards."
	area_mission_status_label.text = "Choose a dungeon."
	area_mission_prev_button.visible = false
	area_mission_next_button.visible = false
	area_mission_page_label.visible = true
	area_mission_page_label.text = "DUNGEONS"
	_set_back_button_label("BACK")

	for index in _panel_buttons.size():
		var button := _panel_buttons[index]
		var has_dungeon := index < dungeons.size()
		var unlocked := has_dungeon and _is_dungeon_unlocked(int(_selected_location.get("number", 0)), index)
		button.visible = has_dungeon
		button.disabled = not has_dungeon or not unlocked
		button.modulate = Color(1, 1, 1, 1) if unlocked else Color(0.55, 0.55, 0.55, 1)
		if has_dungeon:
			var dungeon_label := str(dungeons[index])
			_set_panel_button_label(button, dungeon_label if unlocked else "%s [LOCKED]" % dungeon_label)
		else:
			_set_panel_button_label(button, "")


func _on_area_mission_close_pressed() -> void:
	if _area_panel_mode == AreaPanelMode.DUNGEON and not _selected_location.is_empty():
		var locations := QuestCampaignCatalogScript.get_locations_for_land(_current_land_id())
		_active_location_page = _location_page_for_number(locations, int(_selected_location.get("number", 1)))
		_area_panel_mode = AreaPanelMode.LOCATION
		_refresh_area_panel()
		status_label.text = "Returned to location selection."
		_play_player(ui_back_sfx)
		return

	_hide_area_mission_panel()
	status_label.text = "Map ready."
	_play_player(ui_back_sfx)


func _hide_area_mission_panel() -> void:
	area_mission_panel.visible = false
	_area_panel_mode = AreaPanelMode.LOCATION
	_active_location_page = 0
	_selected_location = {}
	_active_mission_context = {}


func _on_panel_button_pressed(index: int) -> void:
	var land_id := _current_land_id()
	var locations := QuestCampaignCatalogScript.get_locations_for_land(land_id)
	if _area_panel_mode == AreaPanelMode.LOCATION:
		var location_index := (_active_location_page * _panel_buttons.size()) + index
		if location_index < 0 or location_index >= locations.size():
			return
		var selected_location_data: Dictionary = locations[location_index]
		if not _is_location_unlocked(int(selected_location_data.get("number", 0))):
			area_mission_status_label.text = "That location is still locked. Clear the previous location chain first."
			_play_player(ui_back_sfx)
			return
		_selected_location = selected_location_data.duplicate(true)
		_area_panel_mode = AreaPanelMode.DUNGEON
		_refresh_area_panel()
		status_label.text = "Opened %s." % str(_selected_location.get("name", ""))
		_play_player(ui_select_sfx)
		return

	if _selected_location.is_empty():
		return
	var dungeons: Array = _selected_location.get("dungeons", [])
	if index < 0 or index >= dungeons.size():
		return
	if not _is_dungeon_unlocked(int(_selected_location.get("number", 0)), index):
		area_mission_status_label.text = "That dungeon is still locked. Clear the previous dungeon first."
		_play_player(ui_back_sfx)
		return
	var mission := QuestCampaignCatalogScript.build_mission(land_id, int(_selected_location.get("number", 1)), index)
	if mission == null:
		area_mission_status_label.text = "Could not build mission data for that dungeon."
		return

	_active_mission_context = {
		"land_id": land_id,
		"location_number": int(_selected_location.get("number", 1)),
		"dungeon_index": index,
		"location_name": str(_selected_location.get("name", "")),
		"dungeon_name": str(dungeons[index]),
		"selected_marker_name": _selected_marker_name,
	}
	area_mission_status_label.text = "Loading %s..." % str(dungeons[index])
	_set_map_ui_visible(false)
	area_mission_panel.visible = false
	_ensure_mission_runtime()
	_wire_mission_runtime()
	if mission_runtime != null and mission_runtime.has_method("configure_from_mission"):
		mission_runtime.call("configure_from_mission", mission, "%s / %s" % [str(_current_land().get("name", "")), str(_selected_location.get("name", ""))])
		mission_runtime.visible = true
	else:
		_set_map_ui_visible(true)
		area_mission_panel.visible = true
		area_mission_status_label.text = "Mission stage view is missing."
	_play_player(ui_go_sfx)


func _on_mission_exit_requested() -> void:
	if mission_runtime != null and is_instance_valid(mission_runtime):
		mission_runtime.visible = false
	if not _active_mission_context.is_empty() and _show_land_map_runtime_for_context(_active_mission_context):
		_play_player(ui_back_sfx)
		return
	_set_map_ui_visible(true)
	if not _selected_location.is_empty():
		area_mission_panel.visible = true
		_area_panel_mode = AreaPanelMode.DUNGEON
		_refresh_area_panel()
		status_label.text = "Returned to %s." % str(_selected_location.get("name", ""))
	else:
		status_label.text = "Map ready."
	_play_player(ui_back_sfx)


func _on_mission_battle_requested(stage_number: int, _stage_id: String) -> void:
	if _active_mission_context.is_empty():
		return
	var state := _game_state()
	var battle_config := {}
	if state != null and state.has_method("prepare_quest_battle_entry"):
		var result: Dictionary = state.prepare_quest_battle_entry(_active_mission_context, stage_number)
		if result.is_empty() or not _safe_bool(result.get("ok", false)):
			status_label.text = str(result.get("body", "Not enough EN."))
			return
		battle_config = result.get("battle_config", {}) if result.get("battle_config", {}) is Dictionary else {}
	else:
		battle_config = QuestCampaignCatalogScript.build_battle_config(
			str(_active_mission_context["land_id"]),
			int(_active_mission_context["location_number"]),
			int(_active_mission_context["dungeon_index"]),
			stage_number
		)
	if battle_config.is_empty():
		status_label.text = "Could not build battle config for that stage."
		return
	if _hosted_in_main_menu:
		battle_config["return_scene_path"] = MAIN_MENU_IDA_SCENE_PATH

	if state != null and state.has_method("set_pending_battle_config"):
		state.set_pending_battle_config(battle_config)
		if state.has_method("set_pending_quest_return_context"):
			state.set_pending_quest_return_context(_active_mission_context)
		if state.has_method("stop_menu_bgm"):
			state.stop_menu_bgm()
	if ResourceLoader.exists(BATTLE_SCENE_PATH):
		get_tree().change_scene_to_file(BATTLE_SCENE_PATH)


func _main_menu_return_scene_path() -> String:
	if ResourceLoader.exists(MAIN_MENU_IDA_SCENE_PATH):
		return MAIN_MENU_IDA_SCENE_PATH
	if ResourceLoader.exists(MAIN_MENU_SCENE_PATH):
		return MAIN_MENU_SCENE_PATH
	return ""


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


func _on_area_page_prev_pressed() -> void:
	if _area_panel_mode != AreaPanelMode.LOCATION:
		return
	_active_location_page = maxi(_active_location_page - 1, 0)
	_refresh_area_panel()
	_play_player(ui_select_sfx)


func _on_area_page_next_pressed() -> void:
	if _area_panel_mode != AreaPanelMode.LOCATION:
		return
	var locations := QuestCampaignCatalogScript.get_locations_for_land(_current_land_id())
	var page_count := maxi(int(ceil(float(locations.size()) / float(_panel_buttons.size()))), 1)
	_active_location_page = mini(_active_location_page + 1, page_count - 1)
	_refresh_area_panel()
	_play_player(ui_select_sfx)


func _location_page_for_number(locations: Array, location_number: int) -> int:
	for index in locations.size():
		if int(locations[index].get("number", -1)) == location_number:
			return int(floor(float(index) / float(_panel_buttons.size())))
	return 0


func _set_panel_button_label(button: TextureButton, text: String) -> void:
	if button.has_node("Label"):
		var label := button.get_node("Label") as Label
		if label != null:
			label.text = text


func _set_back_button_label(text: String) -> void:
	if area_mission_close_button.has_node("Label"):
		var label := area_mission_close_button.get_node("Label") as Label
		if label != null:
			label.text = text


func _set_map_ui_visible(visible_state: bool) -> void:
	screen_root.visible = visible_state
	info_panel.visible = visible_state


func _open_land_map_runtime(context: Dictionary) -> void:
	if _show_land_map_runtime_for_context(context):
		return
	_set_map_ui_visible(true)
	if land_map_runtime == null:
		status_label.text = "Location screen is missing."
		_play_player(ui_back_sfx)
		return
	status_label.text = "Could not open that location route."
	_play_player(ui_back_sfx)


func _show_land_map_runtime_for_context(context: Dictionary) -> bool:
	if context.is_empty():
		return false
	_set_map_ui_visible(false)
	area_mission_panel.visible = false
	if mission_runtime != null and is_instance_valid(mission_runtime):
		mission_runtime.visible = false
	_ensure_land_map_runtime()
	_wire_land_map_runtime()
	if land_map_runtime == null:
		return false
	if land_map_runtime.has_method("set_hosted_in_map_scene"):
		land_map_runtime.call("set_hosted_in_map_scene", true)
	var configured := true
	if land_map_runtime.has_method("configure_from_context"):
		configured = bool(land_map_runtime.call("configure_from_context", context))
	if not configured:
		land_map_runtime.visible = false
		return false
	land_map_runtime.visible = true
	if land_map_runtime is CanvasItem:
		(land_map_runtime as CanvasItem).move_to_front()
	return true


func _ensure_land_map_runtime() -> void:
	if land_map_runtime != null and is_instance_valid(land_map_runtime):
		return
	land_map_runtime = get_node_or_null("LandMapRuntime") as Node
	if land_map_runtime != null:
		return
	if not ResourceLoader.exists(LAND_MAP_SCENE_PATH):
		return
	var land_scene := load(LAND_MAP_SCENE_PATH) as PackedScene
	if land_scene == null:
		return
	land_map_runtime = land_scene.instantiate()
	if land_map_runtime == null:
		return
	land_map_runtime.name = "LandMapRuntime"
	if land_map_runtime.has_method("set_hosted_in_map_scene"):
		land_map_runtime.call("set_hosted_in_map_scene", true)
	add_child(land_map_runtime)
	land_map_runtime.visible = false


func _wire_land_map_runtime() -> void:
	if land_map_runtime == null:
		return
	var return_callable := Callable(self, "_on_land_map_return_to_map_requested")
	if land_map_runtime.has_signal("return_to_map_requested") and not land_map_runtime.is_connected("return_to_map_requested", return_callable):
		land_map_runtime.connect("return_to_map_requested", return_callable)
	var dungeon_callable := Callable(self, "_on_land_map_dungeon_selected")
	if land_map_runtime.has_signal("dungeon_selected") and not land_map_runtime.is_connected("dungeon_selected", dungeon_callable):
		land_map_runtime.connect("dungeon_selected", dungeon_callable)


func _on_land_map_return_to_map_requested(context: Dictionary) -> void:
	if land_map_runtime != null and is_instance_valid(land_map_runtime):
		land_map_runtime.visible = false
	if mission_runtime != null and is_instance_valid(mission_runtime):
		mission_runtime.visible = false
	area_mission_panel.visible = false
	_set_map_ui_visible(true)
	_sync_map_selection_from_context(context)
	status_label.text = "Map ready."


func _on_land_map_dungeon_selected(context: Dictionary) -> void:
	if land_map_runtime != null and is_instance_valid(land_map_runtime):
		land_map_runtime.visible = false
	if not _open_stage_runtime_for_context(context):
		_set_map_ui_visible(false)
		if land_map_runtime != null and is_instance_valid(land_map_runtime):
			land_map_runtime.visible = true


func _open_stage_runtime_for_context(context: Dictionary) -> bool:
	var land_id := str(context.get("land_id", ""))
	var location_number := int(context.get("location_number", 0))
	var dungeon_index := int(context.get("dungeon_index", 0))
	if land_id.is_empty() or location_number <= 0:
		return false
	var location := QuestCampaignCatalogScript.get_location(land_id, location_number)
	if location.is_empty():
		return false
	var mission := QuestCampaignCatalogScript.build_mission(land_id, location_number, dungeon_index)
	if mission == null:
		return false
	var land := QuestCampaignCatalogScript.get_land(land_id)
	var dungeons: Array = location.get("dungeons", [])
	var dungeon_name := str(context.get("dungeon_name", ""))
	if dungeon_name.is_empty() and dungeon_index >= 0 and dungeon_index < dungeons.size():
		dungeon_name = str(dungeons[dungeon_index])
	_selected_location = location.duplicate(true)
	_active_mission_context = context.duplicate(true)
	_active_mission_context["land_id"] = land_id
	_active_mission_context["location_number"] = location_number
	_active_mission_context["dungeon_index"] = dungeon_index
	_active_mission_context["location_name"] = str(location.get("name", context.get("location_name", "")))
	_active_mission_context["dungeon_name"] = dungeon_name
	if not _active_mission_context.has("selected_marker_name") or str(_active_mission_context.get("selected_marker_name", "")).is_empty():
		_active_mission_context["selected_marker_name"] = QuestCampaignCatalogScript.get_marker_for_location(land_id, location_number)
	_sync_map_selection_from_context(_active_mission_context)
	_set_map_ui_visible(false)
	area_mission_panel.visible = false
	if land_map_runtime != null and is_instance_valid(land_map_runtime):
		land_map_runtime.visible = false
	_ensure_mission_runtime()
	_wire_mission_runtime()
	if mission_runtime != null and mission_runtime.has_method("configure_from_mission"):
		mission_runtime.call("configure_from_mission", mission, "%s / %s" % [str(land.get("name", "")), str(location.get("name", ""))])
		mission_runtime.visible = true
		if mission_runtime is CanvasItem:
			(mission_runtime as CanvasItem).move_to_front()
		_play_player(ui_go_sfx)
		return true
	status_label.text = "Mission stage view is missing."
	return false


func _sync_map_selection_from_context(context: Dictionary) -> void:
	if context.is_empty():
		return
	var land_id := str(context.get("land_id", ""))
	var land_index := _land_index_for_id(land_id)
	if land_index >= 0 and land_index != _active_land_index:
		_set_active_land(land_index, false)
	var marker_name := str(context.get("selected_marker_name", ""))
	if marker_name.is_empty():
		marker_name = QuestCampaignCatalogScript.get_marker_for_location(land_id, int(context.get("location_number", 0)))
	if marker_name.is_empty():
		return
	_selected_marker_name = marker_name
	_update_selected_area(false)


func _ensure_mission_runtime() -> void:
	if mission_runtime != null and is_instance_valid(mission_runtime):
		return
	mission_runtime = get_node_or_null("MissionMenuRuntime") as Node
	if mission_runtime != null:
		return
	if not ResourceLoader.exists(MISSION_MENU_SCENE_PATH):
		return
	var mission_scene := load(MISSION_MENU_SCENE_PATH) as PackedScene
	if mission_scene == null:
		return
	mission_runtime = mission_scene.instantiate()
	if mission_runtime == null:
		return
	mission_runtime.name = "MissionMenuRuntime"
	add_child(mission_runtime)
	mission_runtime.visible = false


func _wire_mission_runtime() -> void:
	if mission_runtime == null:
		return
	var exit_callable := Callable(self, "_on_mission_exit_requested")
	if mission_runtime.has_signal("exit_requested") and not mission_runtime.is_connected("exit_requested", exit_callable):
		mission_runtime.connect("exit_requested", exit_callable)
	var battle_callable := Callable(self, "_on_mission_battle_requested")
	if mission_runtime.has_signal("battle_requested") and not mission_runtime.is_connected("battle_requested", battle_callable):
		mission_runtime.connect("battle_requested", battle_callable)


func _current_land() -> Dictionary:
	return LANDS[_active_land_index]


func _current_land_id() -> String:
	return str(_current_land()["id"])


func _game_state() -> Node:
	return get_node_or_null("/root/GameState")


func _player_level() -> int:
	var state := _game_state()
	if state == null or not state.has_method("get_player_level"):
		return 1
	return max(int(state.call("get_player_level")), 1)


func _is_land_unlocked(land_id: String) -> bool:
	var state := _game_state()
	if state == null or not state.has_method("is_quest_land_unlocked"):
		return true
	return _safe_bool(state.is_quest_land_unlocked(land_id))


func _is_location_unlocked(location_number: int) -> bool:
	var state := _game_state()
	if state == null or not state.has_method("is_quest_location_unlocked"):
		return true
	return _safe_bool(state.is_quest_location_unlocked(_current_land_id(), location_number))


func _is_dungeon_unlocked(location_number: int, dungeon_index: int) -> bool:
	var state := _game_state()
	if state == null or not state.has_method("is_quest_dungeon_unlocked"):
		return true
	return _safe_bool(state.is_quest_dungeon_unlocked(_current_land_id(), location_number, dungeon_index))


func _ensure_story_popup() -> void:
	if not QuestStoryCatalogScript.story_popups_enabled():
		return
	if _story_popup != null or STORY_POPUP_SCENE == null:
		return
	_story_popup = STORY_POPUP_SCENE.instantiate() as Control
	if _story_popup == null:
		return
	_story_popup.name = "QuestStoryPopupRuntime"
	screen_root.add_child(_story_popup)
	_story_popup.move_to_front()


func _maybe_show_land_intro_for_current_land() -> void:
	if not QuestStoryCatalogScript.story_popups_enabled():
		return
	if _current_land_id() != QuestCampaignCatalogScript.LAND_ID_BRIKEAZ:
		return
	var event := QuestStoryCatalogScript.build_land_intro_event(_current_land_id())
	_show_story_event_once(event)


func _show_story_event_once(event_data: Dictionary) -> void:
	if not QuestStoryCatalogScript.story_popups_enabled():
		return
	if event_data.is_empty():
		return
	var event_id := str(event_data.get("event_id", ""))
	if event_id == "":
		return
	var state := _game_state()
	if state != null and state.has_method("has_seen_quest_story_event") and _safe_bool(state.has_seen_quest_story_event(event_id)):
		return
	if state != null and state.has_method("mark_quest_story_event_seen"):
		state.mark_quest_story_event_seen(event_id)
	if _story_popup != null and _story_popup.has_method("show_event"):
		_story_popup.call("show_event", event_data)


func _restore_pending_return_context() -> bool:
	var state := _game_state()
	if state == null or not state.has_method("consume_pending_quest_return_context"):
		return false
	var context: Dictionary = state.consume_pending_quest_return_context()
	if context.is_empty():
		return false
	var land_id := str(context.get("land_id", ""))
	var land_index := _land_index_for_id(land_id)
	if land_index < 0:
		return false
	_set_active_land(land_index, true)
	var location_number := int(context.get("location_number", 0))
	var marker_name := str(context.get("selected_marker_name", ""))
	if marker_name == "":
		marker_name = QuestCampaignCatalogScript.get_marker_for_location(land_id, location_number)
	if marker_name != "":
		_selected_marker_name = marker_name
		_update_selected_area(false)
	var location := QuestCampaignCatalogScript.get_location(land_id, location_number)
	if location.is_empty():
		return false
	if not _open_stage_runtime_for_context(context):
		return false
	_maybe_show_completion_story_events(land_id, location_number)
	return true


func _maybe_show_completion_story_events(land_id: String, location_number: int) -> void:
	if not QuestStoryCatalogScript.story_popups_enabled():
		return
	var state := _game_state()
	if state == null:
		return
	if state.has_method("is_quest_location_completed") and _safe_bool(state.is_quest_location_completed(land_id, location_number)):
		_show_story_event_once(QuestStoryCatalogScript.build_location_clear_event(land_id, location_number))
	if state.has_method("is_quest_land_completed") and _safe_bool(state.is_quest_land_completed(land_id)):
		_show_story_event_once(QuestStoryCatalogScript.build_land_clear_event(land_id))


func _land_index_for_id(land_id: String) -> int:
	for index in LANDS.size():
		if str(LANDS[index]["id"]) == land_id:
			return index
	return -1


func _banner_text_for_group(grouped_locations: Array, fallback_text: String) -> String:
	if grouped_locations.is_empty():
		return fallback_text
	if grouped_locations.size() == 1:
		return QuestStoryCatalogScript.short_location_name(str(grouped_locations[0].get("name", fallback_text)))
	var first_number := int(grouped_locations[0].get("number", 1))
	var last_number := int(grouped_locations[grouped_locations.size() - 1].get("number", first_number))
	return "CH %d-%d" % [first_number, last_number]


func _group_heading_text(grouped_locations: Array) -> String:
	if grouped_locations.is_empty():
		return ""
	if grouped_locations.size() == 1:
		return str(grouped_locations[0].get("name", ""))
	return "%s / %s" % [
		str(grouped_locations[0].get("name", "")),
		str(grouped_locations[grouped_locations.size() - 1].get("name", "")),
	]


func _group_preview_text(grouped_locations: Array) -> String:
	if grouped_locations.is_empty():
		return "No preview available."
	var preview: PackedStringArray = []
	for location_variant in grouped_locations:
		if location_variant is not Dictionary:
			continue
		var location := location_variant as Dictionary
		var dungeons: Array = location.get("dungeons", [])
		if dungeons.is_empty():
			preview.append(str(location.get("name", "")))
			continue
		preview.append("%s: %s" % [QuestStoryCatalogScript.short_location_name(str(location.get("name", ""))), str(dungeons[0])])
	return " / ".join(preview)


