extends Node2D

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


static func _as_dictionary(value: Variant) -> Dictionary:
	return (value as Dictionary) if value is Dictionary else {}

signal battle_requested(stage_number: int, stage_id: String)
signal exit_requested

const MonsterCatalogScript = preload("res://scripts/monster_catalog.gd")
const CardCatalogScript = preload("res://scripts/card_catalog.gd")
const QuestCampaignCatalogScript = preload("res://scripts/quest_campaign_catalog.gd")
const QuestStoryCatalogScript = preload("res://scripts/quest_story_catalog.gd")
const STORY_POPUP_SCENE := preload("res://scenes/QuestStoryPopup.tscn")
const DISPLAY_FONT_PATH := "res://ref/assets/russia.ttf"
const COMMON_ATLAS_PATH := "res://ref/assets/medium/common.png"
const ITEM_ICON_ATLAS_PATH := "res://ref/assets/medium/item_icon.png"
const ITEM_ICON_META_PATH := "res://ref/assets/medium/item_icon_parsed.json"
const QUEST_ATLAS_PATH := "res://ref/assets/medium/quest.png"
const QUEST_META_PATH := "res://ref/assets/medium/quest_parsed.json"
const RESULT_ATLAS_PATH := "res://ref/assets/medium/result.png"
const RESULT_META_PATH := "res://ref/assets/medium/result_parsed.json"
const REWARD_ATLAS_PATH := "res://ref/assets/medium/reward.png"
const REWARD_META_PATH := "res://ref/assets/medium/reward_parsed.json"
const STONE_ATLAS_PATH := "res://ref/sprites/stone.png"
const STONE_META_PATH := "res://ref/sprites/stone_parsed.json"
const FALLBACK_DUNGEON_NAME := "Windy Forest"
const FALLBACK_LOCATION := "Brikeaz Continent / 1. Normal Forest"
const FALLBACK_REWARD_TEXT := "Gold 150"
const CLEAR_BONUS_TEXT := "REWARD"
const WEAKNESS_TITLE_TEXT := "WEAKNESS"
const WEAKNESS_BONUS_TEXT := "(+50% DMG)"
const WEAKNESS_INFO_BY_VALUE := {
	1: {"label": "Warrior", "key": "warrior"},
	2: {"label": "Wizard", "key": "wizard"},
	3: {"label": "Archer", "key": "archer"},
	4: {"label": "Thief", "key": "thief"},
}
const STAGE_FOOTER_TEMPLATE := "Select a stage in %s."
const FALLBACK_PORTRAIT_PATHS := [
	"res://ref/sprites/qb_t_006.png",
	"res://ref/sprites/qb_t_026.png",
	"res://ref/sprites/qb_t_165.png",
	"res://ref/sprites/qb_t_216.png",
]
const HEADER_HELP_UP_REGION := Rect2(846, 687, 58, 74)
const HEADER_HELP_DOWN_REGION := Rect2(907, 675, 58, 74)
const STAGE_ROW_SCALE := Vector2(0.50655466, 0.50655466)
const STAGE_ROW_START_TOP := 4.0
const STAGE_ROW_STEP := 31.0
const STAGE_ROW_HEIGHT := 34.0
const ROW_UNLOCKED_MODULATE := Color.WHITE
const ROW_LOCKED_MODULATE := Color(0.58, 0.58, 0.58, 1.0)
const ROW_HOVER_MODULATE := Color(1.06, 1.03, 0.94, 1.0)
const ROW_SELECTED_MODULATE := Color(1.08, 0.98, 0.76, 1.0)
const BUTTON_HOVER_MODULATE := Color(1.08, 1.05, 0.97, 1.0)
const STAGE_REWARD_SLOT_COUNT := 4
const STAGE_REWARD_HIDDEN_FRAME := Color(0.50, 0.35, 0.18, 1.0)
const STAGE_REWARD_REVEALED_FRAME := Color(1.0, 0.75, 0.25, 1.0)
const STAGE_REWARD_HIDDEN_FILL := Color(0.15, 0.10, 0.065, 0.96)
const STAGE_REWARD_REVEALED_FILL := Color(0.27, 0.17, 0.075, 0.98)
const STAGE_REWARD_HIGHLIGHT := Color(1.0, 0.84, 0.42, 0.38)
const STAGE_REWARD_SHADOW := Color(0.035, 0.018, 0.01, 0.88)
const STAGE_REWARD_SLOT_SIZE := Vector2(31.0, 39.0)
const STAGE_REWARD_SLOT_SPACING := 36.0
const STAGE_REWARD_SLOT_ORIGIN := Vector2(146.0, 3.0)

@export var mission_data: MissionLevelData
@export var location_subtitle_override: String = ""
@export var use_scene_authored_layout := true

var _display_font: FontFile
var _resolved_stage_payloads: Array[Dictionary] = []
var _display_stage_payloads: Array[Dictionary] = []
var _story_popup: Control
var _pending_story_stage_payload: Dictionary = {}
var _selected_stage_payload: Dictionary = {}
var _button_hover_tweens: Dictionary = {}
var _row_hover_tweens: Dictionary = {}
var _stage_footer_label: Label
var _header_help_button: TextureButton
var _card_catalog: Variant = CardCatalogScript.new()
var _stage_reward_texture_cache: Dictionary = {}
var _stage_reward_meta_cache: Dictionary = {}


func _ready() -> void:
	_display_font = load(DISPLAY_FONT_PATH) as FontFile
	_ensure_runtime_stage_ui()
	_apply_layout()
	_apply_fonts()
	_wire_buttons()
	_wire_quest_progress_signal()
	_apply_content()


func _wire_buttons() -> void:
	var reward_button := $Screen/DungeonCard/RewardButton as BaseButton
	if reward_button and not reward_button.pressed.is_connected(_on_reward_button_pressed):
		reward_button.pressed.connect(_on_reward_button_pressed)
	_wire_button_feedback(reward_button)

	var summary_attack_button := $Screen/DungeonCard/SummaryAttackButton as BaseButton
	if summary_attack_button and not summary_attack_button.pressed.is_connected(_on_summary_attack_button_pressed):
		summary_attack_button.pressed.connect(_on_summary_attack_button_pressed)
	_wire_button_feedback(summary_attack_button)

	var help_button := get_node_or_null("Screen/HeaderHelpButton") as BaseButton
	if help_button and not help_button.pressed.is_connected(_on_help_button_pressed):
		help_button.pressed.connect(_on_help_button_pressed)
	_wire_button_feedback(help_button)

	var exit_button := $Screen/ExitBackspaceButton as BaseButton
	if exit_button and not exit_button.pressed.is_connected(_on_exit_button_pressed):
		exit_button.pressed.connect(_on_exit_button_pressed)
	_wire_button_feedback(exit_button)

	for row in _stage_row_nodes():
		var stage_button := row.get_node_or_null("AttackButton") as BaseButton
		if stage_button == null:
			continue
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var row_hover_in_callable := _on_stage_row_hover_changed.bind(row, true)
		if not row.mouse_entered.is_connected(row_hover_in_callable):
			row.mouse_entered.connect(row_hover_in_callable)
		var row_hover_out_callable := _on_stage_row_hover_changed.bind(row, false)
		if not row.mouse_exited.is_connected(row_hover_out_callable):
			row.mouse_exited.connect(row_hover_out_callable)
		var row_select_callable := _on_stage_row_select_input.bind(row)
		if not row.gui_input.is_connected(row_select_callable):
			row.gui_input.connect(row_select_callable)
		var pressed_callable := _on_stage_attack_button_pressed.bind(row)
		if not stage_button.pressed.is_connected(pressed_callable):
			stage_button.pressed.connect(pressed_callable)
		var hover_in_callable := _on_stage_row_hover_changed.bind(row, true)
		if not stage_button.mouse_entered.is_connected(hover_in_callable):
			stage_button.mouse_entered.connect(hover_in_callable)
		var hover_out_callable := _on_stage_row_hover_changed.bind(row, false)
		if not stage_button.mouse_exited.is_connected(hover_out_callable):
			stage_button.mouse_exited.connect(hover_out_callable)
		_wire_button_feedback(stage_button)


func _wire_quest_progress_signal() -> void:
	var state := _game_state()
	if state == null:
		return
	var refresh_callable := Callable(self, "_on_quest_progress_changed")
	if state.has_signal("quest_progress_changed") and not state.is_connected("quest_progress_changed", refresh_callable):
		state.connect("quest_progress_changed", refresh_callable)
	if state.has_signal("stamina_state_changed") and not state.is_connected("stamina_state_changed", refresh_callable):
		state.connect("stamina_state_changed", refresh_callable)


func configure_from_mission(next_mission_data: MissionLevelData, subtitle_override_text: String = "") -> void:
	mission_data = next_mission_data
	location_subtitle_override = subtitle_override_text
	if is_inside_tree():
		_ensure_runtime_stage_ui()
		_apply_fonts()
		_wire_buttons()
		_apply_content()


func debug_open_visual_target(target_id: String, options: Dictionary = {}) -> bool:
	var clean_target := target_id.strip_edges().to_lower()
	if not [
		"quest_stage_legend_stone_preview",
		"quest_stage_legend_stone_claimed",
		"quest_stage_emblem_shard_preview",
		"quest_stage_emblem_shard_claimed",
	].has(clean_target):
		return false
	var land_id := str(options.get("land_id", "land1")).strip_edges()
	var location_number := int(options.get("location_number", 3))
	var dungeon_index := int(options.get("dungeon_index", 5))
	var mission := QuestCampaignCatalogScript.build_mission(land_id, location_number, dungeon_index, true)
	if mission == null:
		return false
	var land := QuestCampaignCatalogScript.get_land(land_id)
	var location := QuestCampaignCatalogScript.get_location(land_id, location_number)
	var subtitle := "%s / %s" % [
		str(land.get("name", "")),
		str(location.get("name", "")),
	]
	configure_from_mission(mission, subtitle)
	var stage_number := int(options.get("stage_number", QuestCampaignCatalogScript.boss_stage_number()))
	for stage_payload: Dictionary in _resolved_stage_payloads:
		if int(stage_payload.get("stage_number", 0)) == stage_number:
			_select_stage_payload(stage_payload)
			return true
	return true


func debug_visual_target_ready(target_id: String) -> bool:
	var clean_target := target_id.strip_edges().to_lower()
	if not [
		"quest_stage_legend_stone_preview",
		"quest_stage_legend_stone_claimed",
		"quest_stage_emblem_shard_preview",
		"quest_stage_emblem_shard_claimed",
	].has(clean_target):
		return false
	return mission_data != null and not _resolved_stage_payloads.is_empty()


func _ensure_runtime_stage_ui() -> void:
	_ensure_summary_checks_capacity()
	_ensure_stage_row_capacity()
	_ensure_header_help_button()
	_ensure_stage_footer_label()
	for row in _stage_row_nodes():
		_ensure_stage_title_label(row)
		_ensure_stage_reward_slots(row)


func _ensure_summary_checks_capacity() -> void:
	var container := $Screen/DungeonCard/SummaryChecks as Control
	if container == null:
		return
	var target_count := QuestCampaignCatalogScript.stages_per_dungeon()
	var existing_checks := _check_nodes(container)
	if existing_checks.is_empty():
		return
	while existing_checks.size() < target_count:
		var source_check := existing_checks[existing_checks.size() - 1]
		var previous_check := existing_checks[existing_checks.size() - 2] if existing_checks.size() >= 2 else source_check
		var check_spacing := source_check.offset_left - previous_check.offset_left if existing_checks.size() >= 2 else (source_check.offset_right - source_check.offset_left)
		var next_check := source_check.duplicate() as TextureRect
		next_check.name = "Check%d" % (existing_checks.size() + 1)
		next_check.offset_left = source_check.offset_left + check_spacing
		next_check.offset_right = source_check.offset_right + check_spacing
		next_check.visible = false
		container.add_child(next_check)
		existing_checks = _check_nodes(container)


func _ensure_stage_reward_slots(row: Control) -> void:
	if row == null:
		return
	_ensure_reward_slot_strip(row, "RewardSlotStrip", STAGE_REWARD_SLOT_SIZE, STAGE_REWARD_SLOT_SPACING, STAGE_REWARD_SLOT_ORIGIN)


func _ensure_reward_slot_strip(parent: Control, strip_name: String, slot_size: Vector2, spacing: float, origin: Vector2) -> Control:
	var strip := parent.get_node_or_null(strip_name) as Control
	if strip == null:
		strip = Control.new()
		strip.name = strip_name
		parent.add_child(strip)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.offset_left = origin.x
	strip.offset_top = origin.y
	strip.offset_right = origin.x + (spacing * float(STAGE_REWARD_SLOT_COUNT - 1)) + slot_size.x
	strip.offset_bottom = origin.y + slot_size.y
	for index in range(STAGE_REWARD_SLOT_COUNT):
		var slot_node := strip.get_node_or_null("Slot%d" % (index + 1)) as Control
		if slot_node == null:
			slot_node = _create_reward_slot_node(index + 1)
			strip.add_child(slot_node)
		slot_node.offset_left = spacing * float(index)
		slot_node.offset_top = 0.0
		slot_node.offset_right = slot_node.offset_left + slot_size.x
		slot_node.offset_bottom = slot_size.y
		_layout_reward_slot_node(slot_node, slot_size)
	return strip


func _create_reward_slot_node(slot_number: int) -> Control:
	var slot := Control.new()
	slot.name = "Slot%d" % slot_number
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := ColorRect.new()
	frame.name = "Frame"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(frame)
	var shadow := ColorRect.new()
	shadow.name = "Shadow"
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(shadow)
	var fill := ColorRect.new()
	fill.name = "Fill"
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(fill)
	var highlight := ColorRect.new()
	highlight.name = "Highlight"
	highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(highlight)
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	slot.add_child(icon)
	var mystery := Label.new()
	mystery.name = "MysteryLabel"
	mystery.text = "?"
	mystery.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mystery.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mystery.add_theme_color_override("font_color", Color(0.94, 0.75, 0.39, 1.0))
	mystery.add_theme_constant_override("outline_size", 1)
	if _display_font != null:
		mystery.add_theme_font_override("font", _display_font)
	slot.add_child(mystery)
	return slot


func _layout_reward_slot_node(slot: Control, slot_size: Vector2) -> void:
	var frame := slot.get_node_or_null("Frame") as ColorRect
	if frame != null:
		frame.offset_left = 0.0
		frame.offset_top = 0.0
		frame.offset_right = slot_size.x
		frame.offset_bottom = slot_size.y
	var shadow := slot.get_node_or_null("Shadow") as ColorRect
	if shadow != null:
		shadow.offset_left = 2.0
		shadow.offset_top = 2.0
		shadow.offset_right = slot_size.x + 1.0
		shadow.offset_bottom = slot_size.y
	var fill := slot.get_node_or_null("Fill") as ColorRect
	if fill != null:
		fill.offset_left = 3.0
		fill.offset_top = 3.0
		fill.offset_right = slot_size.x - 3.0
		fill.offset_bottom = slot_size.y - 3.0
	var highlight := slot.get_node_or_null("Highlight") as ColorRect
	if highlight != null:
		highlight.offset_left = 4.0
		highlight.offset_top = 4.0
		highlight.offset_right = slot_size.x - 4.0
		highlight.offset_bottom = 8.0
	var icon := slot.get_node_or_null("Icon") as TextureRect
	if icon != null:
		icon.offset_left = 4.0
		icon.offset_top = 5.0
		icon.offset_right = slot_size.x - 4.0
		icon.offset_bottom = slot_size.y - 5.0
		icon.pivot_offset = slot_size * 0.5
	var mystery := slot.get_node_or_null("MysteryLabel") as Label
	if mystery != null:
		mystery.offset_left = 0.0
		mystery.offset_top = 0.0
		mystery.offset_right = slot_size.x
		mystery.offset_bottom = slot_size.y
		mystery.add_theme_font_size_override("font_size", 18 if slot_size.y >= 36.0 else 13)


func _ensure_stage_row_capacity() -> void:
	var stage_root := $Screen/StageRows as Control
	if stage_root == null:
		return
	var target_count := _display_stage_row_target_count()
	var rows := _stage_row_nodes()
	if rows.is_empty():
		return
	while rows.size() < target_count:
		var source_row := rows[rows.size() - 1]
		var previous_row := rows[rows.size() - 2] if rows.size() >= 2 else source_row
		var row_spacing := source_row.offset_top - previous_row.offset_top if rows.size() >= 2 else (source_row.offset_bottom - source_row.offset_top)
		var next_row := source_row.duplicate() as Control
		next_row.name = "StageRow%d" % (rows.size() + 1)
		var row_height := source_row.offset_bottom - source_row.offset_top
		next_row.offset_top = source_row.offset_top + row_spacing
		next_row.offset_bottom = next_row.offset_top + row_height
		next_row.visible = false
		var stage_number_label := next_row.get_node_or_null("StageNumberLabel") as Label
		if stage_number_label != null:
			stage_number_label.text = str(rows.size() + 1)
		var attack_button := next_row.get_node_or_null("AttackButton") as BaseButton
		if attack_button != null:
			attack_button.disabled = true
			_set_button_label(attack_button, "ATTACK")
		stage_root.add_child(next_row)
		rows = _stage_row_nodes()
	for index in rows.size():
		rows[index].visible = index < target_count


func _display_stage_row_target_count() -> int:
	if mission_data and not mission_data.stage_entries.is_empty():
		return maxi(mission_data.stage_entries.size(), QuestCampaignCatalogScript.stages_per_dungeon())
	return maxi(QuestCampaignCatalogScript.stages_per_dungeon(), 1)


func _stage_row_nodes() -> Array[Control]:
	var rows: Array[Control] = []
	var stage_root := get_node_or_null("Screen/StageRows")
	if stage_root == null:
		return rows
	for stage_number in range(1, _display_stage_row_target_count() + 1):
		var row := stage_root.get_node_or_null("StageRow%d" % stage_number) as Control
		if row != null:
			rows.append(row)
	return rows


func _ensure_header_help_button() -> void:
	var screen := $Screen as Control
	if screen == null:
		return
	_header_help_button = screen.get_node_or_null("HeaderHelpButton") as TextureButton
	var created := false
	if _header_help_button == null:
		_header_help_button = TextureButton.new()
		_header_help_button.name = "HeaderHelpButton"
		screen.add_child(_header_help_button)
		screen.move_child(_header_help_button, screen.get_child_count() - 1)
		created = true
	if _header_help_button.texture_normal == null:
		_header_help_button.texture_normal = _common_atlas_texture(HEADER_HELP_UP_REGION)
	if _header_help_button.texture_pressed == null:
		_header_help_button.texture_pressed = _common_atlas_texture(HEADER_HELP_DOWN_REGION)
	if _header_help_button.texture_hover == null:
		_header_help_button.texture_hover = _header_help_button.texture_normal
	_header_help_button.ignore_texture_size = true
	_header_help_button.stretch_mode = TextureButton.STRETCH_SCALE
	_header_help_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_header_help_button.visible = QuestStoryCatalogScript.story_popups_enabled()
	_header_help_button.disabled = not QuestStoryCatalogScript.story_popups_enabled()
	if created:
		_header_help_button.offset_left = 255.0
		_header_help_button.offset_top = 7.0
		_header_help_button.offset_right = 330.0
		_header_help_button.offset_bottom = 81.0
		_header_help_button.rotation = -PI / 2.0
		_header_help_button.scale = Vector2(0.5, 0.5)


func _ensure_stage_footer_label() -> void:
	var screen := $Screen as Control
	if screen == null:
		return
	_stage_footer_label = screen.get_node_or_null("StageFooterLabel") as Label
	var created := false
	if _stage_footer_label == null:
		_stage_footer_label = Label.new()
		_stage_footer_label.name = "StageFooterLabel"
		screen.add_child(_stage_footer_label)
		screen.move_child(_stage_footer_label, screen.get_child_count() - 1)
		created = true
	_stage_footer_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stage_footer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage_footer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stage_footer_label.add_theme_color_override("font_color", Color(0.968627, 0.717647, 0.309804, 1.0))
	_stage_footer_label.add_theme_font_size_override("font_size", 8)
	if created:
		_stage_footer_label.offset_left = 14.0
		_stage_footer_label.offset_top = 444.0
		_stage_footer_label.offset_right = 306.0
		_stage_footer_label.offset_bottom = 470.0


func _ensure_stage_title_label(row: Control) -> void:
	if row == null:
		return
	var title := row.get_node_or_null("StageTitleLabel") as Label
	var created := false
	if title == null:
		title = Label.new()
		title.name = "StageTitleLabel"
		row.add_child(title)
		created = true
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(0.992157, 0.917647, 0.709804, 1.0))
	title.add_theme_font_size_override("font_size", 16)
	if _display_font:
		title.add_theme_font_override("font", _display_font)
	if created:
		title.offset_left = 14.0
		title.offset_top = 8.0
		title.offset_right = 108.0
		title.offset_bottom = 28.0


func _common_atlas_texture(region: Rect2) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = load(COMMON_ATLAS_PATH) as Texture2D
	atlas.region = region
	atlas.filter_clip = true
	return atlas


func _apply_layout() -> void:
	if use_scene_authored_layout:
		return

	var screen := $Screen as Control
	if screen == null:
		return

	var backdrop := $Screen/Backdrop as ColorRect
	if backdrop != null:
		backdrop.color = Color(0.0784314, 0.105882, 0.14902, 1.0)

	var header_shadow := $Screen/HeaderShadow as ColorRect
	if header_shadow != null:
		header_shadow.visible = false

	var header_title := $Screen/HeaderTitle as Label
	if header_title != null:
		header_title.visible = true
		header_title.text = "LOCATION"
		header_title.offset_left = 44.0
		header_title.offset_top = 9.0
		header_title.offset_right = 132.0
		header_title.offset_bottom = 34.0
		header_title.scale = Vector2.ONE
		header_title.add_theme_font_size_override("font_size", 15)

	var header_name := $Screen/HeaderDungeonName as Label
	if header_name != null:
		header_name.offset_left = 122.0
		header_name.offset_top = 9.0
		header_name.offset_right = 250.0
		header_name.offset_bottom = 34.0
		header_name.scale = Vector2.ONE
		header_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		header_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		header_name.add_theme_color_override("font_color", Color(0.980392, 0.960784, 0.898039, 1.0))
		header_name.add_theme_font_size_override("font_size", 8)

	var header_bar := $Screen/HeaderBar as TextureRect
	if header_bar != null:
		header_bar.offset_left = 22.0
		header_bar.offset_top = 10.0
		header_bar.offset_right = 300.0
		header_bar.offset_bottom = 40.0
		header_bar.scale = Vector2.ONE

	var exit_button := $Screen/ExitBackspaceButton as TextureButton
	if exit_button != null:
		exit_button.offset_left = 260.0
		exit_button.offset_top = 9.0
		exit_button.offset_right = 316.0
		exit_button.offset_bottom = 62.0
		exit_button.scale = Vector2(0.50293595, 0.50293595)
		exit_button.texture_hover = exit_button.texture_normal
		exit_button.ignore_texture_size = true
		exit_button.stretch_mode = TextureButton.STRETCH_SCALE
		exit_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	if _header_help_button != null:
		_header_help_button.texture_hover = _header_help_button.texture_normal
		_header_help_button.ignore_texture_size = true
		_header_help_button.stretch_mode = TextureButton.STRETCH_SCALE
		_header_help_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var dungeon_card := $Screen/DungeonCard as Control
	if dungeon_card != null:
		dungeon_card.offset_left = 10.0
		dungeon_card.offset_top = 52.0
		dungeon_card.offset_right = 304.5
		dungeon_card.offset_bottom = 189.0

		var location_label := dungeon_card.get_node_or_null("LocationLabel") as Label
		if location_label != null:
			location_label.visible = true
			location_label.offset_left = 18.0
			location_label.offset_top = 10.0
			location_label.offset_right = 280.0
			location_label.offset_bottom = 25.0
			location_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			location_label.add_theme_font_size_override("font_size", 8)

		var dungeon_title_label := dungeon_card.get_node_or_null("DungeonTitleLabel") as Label
		if dungeon_title_label != null:
			dungeon_title_label.visible = true
			dungeon_title_label.offset_left = 18.0
			dungeon_title_label.offset_top = 27.0
			dungeon_title_label.offset_right = 280.0
			dungeon_title_label.offset_bottom = 52.0
			dungeon_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			dungeon_title_label.add_theme_font_size_override("font_size", 16)

		var boss_stage_number := dungeon_card.get_node_or_null("BossStageNumber") as Label
		if boss_stage_number != null:
			boss_stage_number.visible = false

		var boss_text_badge := dungeon_card.get_node_or_null("BossTextBadge") as TextureRect
		if boss_text_badge != null:
			boss_text_badge.visible = false

		var summary_stamina := dungeon_card.get_node_or_null("SummaryStaminaValue") as Label
		if summary_stamina != null:
			summary_stamina.offset_left = 356.0
			summary_stamina.offset_top = 14.0
			summary_stamina.offset_right = 432.0
			summary_stamina.offset_bottom = 47.0
			summary_stamina.add_theme_font_size_override("font_size", 19)

		var summary_checks := dungeon_card.get_node_or_null("SummaryChecks") as Control
		if summary_checks != null:
			summary_checks.offset_left = 18.0
			summary_checks.offset_top = 55.0
			_layout_check_row(summary_checks, 28.0)

		var boss_portrait := dungeon_card.get_node_or_null("BossPortrait") as TextureRect
		if boss_portrait != null:
			boss_portrait.offset_left = 18.0
			boss_portrait.offset_top = 72.0
			boss_portrait.offset_right = 100.0
			boss_portrait.offset_bottom = 140.0
			boss_portrait.scale = Vector2(1.05, 1.05)

		var reward_box := dungeon_card.get_node_or_null("RewardPreviewBox") as TextureRect
		if reward_box != null:
			reward_box.offset_left = 178.0
			reward_box.offset_top = 88.0
			reward_box.offset_right = 270.0
			reward_box.offset_bottom = 162.0

		var reward_name := dungeon_card.get_node_or_null("RewardNameLabel") as Label
		if reward_name != null:
			reward_name.offset_left = 176.0
			reward_name.offset_top = 90.0
			reward_name.offset_right = 272.0
			reward_name.offset_bottom = 108.0
			reward_name.add_theme_font_size_override("font_size", 15)

		var clear_bonus := dungeon_card.get_node_or_null("ClearBonusLabel") as Label
		if clear_bonus != null:
			clear_bonus.offset_left = 176.0
			clear_bonus.offset_top = 151.0
			clear_bonus.offset_right = 272.0
			clear_bonus.offset_bottom = 168.0
			clear_bonus.add_theme_font_size_override("font_size", 10)

		var weakness_label := dungeon_card.get_node_or_null("WeaknessLabel") as Label
		if weakness_label != null:
			weakness_label.offset_left = 300.0
			weakness_label.offset_top = 76.0
			weakness_label.offset_right = 405.0
			weakness_label.offset_bottom = 100.0
			weakness_label.add_theme_font_size_override("font_size", 15)

		var weakness_bonus := dungeon_card.get_node_or_null("WeaknessBonusLabel") as Label
		if weakness_bonus != null:
			weakness_bonus.offset_left = 392.0
			weakness_bonus.offset_top = 52.0
			weakness_bonus.offset_right = 535.0
			weakness_bonus.offset_bottom = 82.0
			weakness_bonus.add_theme_font_size_override("font_size", 19)

		var class_icons := dungeon_card.get_node_or_null("SummaryClassIcons") as Control
		if class_icons != null:
			class_icons.offset_left = 318.0
			class_icons.offset_top = 107.0
			class_icons.scale = Vector2(2.1, 2.1)

		var class_label := dungeon_card.get_node_or_null("BossClassLabel") as Label
		if class_label != null:
			class_label.offset_left = 390.0
			class_label.offset_top = 101.0
			class_label.offset_right = 520.0
			class_label.offset_bottom = 135.0
			class_label.add_theme_font_size_override("font_size", 22)

		var summary_attack_button := dungeon_card.get_node_or_null("SummaryAttackButton") as TextureButton
		if summary_attack_button != null:
			summary_attack_button.offset_left = 452.0
			summary_attack_button.offset_top = 14.0
			summary_attack_button.offset_right = 560.0
			summary_attack_button.offset_bottom = 50.0
			summary_attack_button.texture_hover = summary_attack_button.texture_normal
			summary_attack_button.ignore_texture_size = true
			summary_attack_button.stretch_mode = TextureButton.STRETCH_SCALE
			_style_attack_button_label(summary_attack_button, 17)

		var reward_button := dungeon_card.get_node_or_null("RewardButton") as TextureButton
		if reward_button != null:
			reward_button.visible = false

		var legacy_footer := dungeon_card.get_node_or_null("RewardFooterLabel") as Label
		if legacy_footer != null:
			legacy_footer.visible = false

	var stage_rows := _stage_row_nodes()
	for index in stage_rows.size():
		_apply_stage_row_layout(stage_rows[index], index)


func _apply_stage_row_layout(row: Control, display_index: int) -> void:
	if row == null:
		return
	row.offset_left = -6.0
	row.offset_top = 4.0 + (display_index * 46.5)
	row.offset_right = 288.5
	row.offset_bottom = row.offset_top + 44.5

	var stage_badge := row.get_node_or_null("StageBadge") as TextureRect
	if stage_badge != null:
		stage_badge.visible = false

	var boss_badge := row.get_node_or_null("BossBadge") as TextureRect
	if boss_badge != null:
		boss_badge.visible = false

	var title_label := row.get_node_or_null("StageTitleLabel") as Label
	if title_label != null:
		title_label.offset_left = 14.0
		title_label.offset_top = 12.0
		title_label.offset_right = 145.0
		title_label.offset_bottom = 34.0
		title_label.add_theme_color_override("font_color", Color(0.992157, 0.917647, 0.709804, 1.0))
		title_label.add_theme_font_size_override("font_size", 18)

	var stage_number_label := row.get_node_or_null("StageNumberLabel") as Label
	if stage_number_label != null:
		stage_number_label.visible = true
		stage_number_label.offset_left = 314.0
		stage_number_label.offset_top = 12.0
		stage_number_label.offset_right = 410.0
		stage_number_label.offset_bottom = 35.0
		stage_number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		stage_number_label.add_theme_color_override("font_color", Color(0.917647, 0.898039, 0.839216, 1.0))
		stage_number_label.add_theme_font_size_override("font_size", 12)

	var checks := row.get_node_or_null("Checks") as Control
	if checks != null:
		checks.offset_left = 140.0
		checks.offset_top = 7.0
		_layout_check_row(checks, 23.0)

	var reward_strip := row.get_node_or_null("RewardSlotStrip") as Control
	if reward_strip != null:
		reward_strip.offset_left = STAGE_REWARD_SLOT_ORIGIN.x
		reward_strip.offset_top = STAGE_REWARD_SLOT_ORIGIN.y
		reward_strip.offset_right = STAGE_REWARD_SLOT_ORIGIN.x + (STAGE_REWARD_SLOT_SPACING * float(STAGE_REWARD_SLOT_COUNT - 1)) + STAGE_REWARD_SLOT_SIZE.x
		reward_strip.offset_bottom = STAGE_REWARD_SLOT_ORIGIN.y + STAGE_REWARD_SLOT_SIZE.y

	var stamina_label := row.get_node_or_null("StaminaValueLabel") as Label
	if stamina_label != null:
		stamina_label.offset_left = 420.0
		stamina_label.offset_top = 12.0
		stamina_label.offset_right = 488.0
		stamina_label.offset_bottom = 37.0
		stamina_label.add_theme_font_size_override("font_size", 18)

	var attack_button := row.get_node_or_null("AttackButton") as TextureButton
	if attack_button != null:
		attack_button.offset_left = 492.0
		attack_button.offset_top = 7.5
		attack_button.offset_right = 578.0
		attack_button.offset_bottom = 39.5
		attack_button.texture_hover = attack_button.texture_normal
		attack_button.ignore_texture_size = true
		attack_button.stretch_mode = TextureButton.STRETCH_SCALE
		attack_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_style_attack_button_label(attack_button, 15)


func _layout_check_row(container: Node, spacing: float) -> void:
	var checks := _check_nodes(container)
	for index in checks.size():
		var check := checks[index]
		check.offset_left = index * spacing
		check.offset_top = 0.0
		check.offset_right = check.offset_left + 24.5
		check.offset_bottom = 24.5


func _style_attack_button_label(button: TextureButton, font_size: int) -> void:
	if button == null:
		return
	var label := button.get_node_or_null("Label") as Label
	if label != null:
		label.offset_left = 0.0
		label.offset_top = 0.0
		label.offset_right = button.offset_right - button.offset_left
		label.offset_bottom = button.offset_bottom - button.offset_top
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", font_size)
		label.add_theme_constant_override("outline_size", 3)
	var nested_label := button.get_node_or_null("Label/Label") as Label
	if nested_label != null:
		nested_label.visible = false


func _check_nodes(container: Node) -> Array[TextureRect]:
	var checks: Array[TextureRect] = []
	if container == null:
		return checks
	for index in range(1, 17):
		var check := container.get_node_or_null("Check%d" % index) as TextureRect
		if check != null:
			checks.append(check)
	return checks


func show_story_event(event_data: Dictionary) -> void:
	if not QuestStoryCatalogScript.story_popups_enabled():
		return
	if event_data.is_empty():
		return
	_ensure_story_popup()
	if _story_popup != null and _story_popup.has_method("show_event"):
		_pending_story_stage_payload.clear()
		_story_popup.call("show_event", event_data)


func _apply_fonts() -> void:
	for node in _labels():
		if node is Label and _display_font:
			node.add_theme_font_override("font", _display_font)


func _apply_content() -> void:
	var resolved_stages: Array[Dictionary] = _resolved_stages()
	_resolved_stage_payloads = resolved_stages.duplicate(true)
	_display_stage_payloads = _resolved_display_stage_payloads(resolved_stages)
	var resolved_rewards: Array = _resolved_preview_rewards()
	if resolved_stages.is_empty():
		return
	var summary_stage: Dictionary = _ensure_selected_stage_payload(resolved_stages)
	var first_reward: Resource = resolved_rewards[0] if not resolved_rewards.is_empty() else null
	var quest_stamina_current := _quest_stamina_current()

	$Screen/HeaderDungeonName.text = _resolved_header_breadcrumb()
	_apply_summary_card_content(summary_stage, first_reward)
	if _stage_footer_label != null:
		_stage_footer_label.text = STAGE_FOOTER_TEMPLATE % _resolved_dungeon_name()

	_set_button_label($Screen/DungeonCard/SummaryAttackButton, "ATTACK")
	_set_button_label($Screen/DungeonCard/RewardButton, "")

	var stage_rows := _stage_row_nodes()

	for index in stage_rows.size():
		var row: Control = stage_rows[index]
		if index >= _display_stage_payloads.size():
			row.visible = false
			continue

		var stage_payload: Dictionary = _display_stage_payloads[index]
		var unlock_state := _quest_unlock_state_for_stage(stage_payload)
		var stage_unlocked := _safe_bool(unlock_state.get("unlocked", true))
		var stage_has_stamina := quest_stamina_current >= _resolved_stage_stamina(stage_payload)
		var stage_cleared := _safe_bool(unlock_state.get("cleared", false))
		row.set_meta("stage_payload", stage_payload.duplicate(true))
		row.set_meta("stage_unlocked", stage_unlocked and stage_has_stamina)
		row.visible = true
		row.modulate = _row_base_modulate(row, stage_unlocked and stage_has_stamina)
		var stage_title_label := row.get_node_or_null("StageTitleLabel") as Label
		if stage_title_label != null:
			stage_title_label.text = "%d. %s" % [int(stage_payload.get("stage_number", index + 1)), _stage_detail_title(stage_payload)]
		var clear_label := row.get_node_or_null("StageNumberLabel") as Label
		if clear_label != null:
			clear_label.text = "1/1 CLEAR" if stage_cleared else "0/1 CLEAR"
		row.get_node("StaminaValueLabel").text = "EN %d" % _resolved_stage_stamina(stage_payload)
		_apply_check_row(row.get_node("Checks"), int(stage_payload.get("check_count", 1)))
		_apply_stage_reward_slots(row, stage_payload)
		var attack_button := row.get_node("AttackButton") as BaseButton
		if attack_button:
			attack_button.disabled = not stage_unlocked or not stage_has_stamina
			_set_button_label(attack_button, "ATTACK" if stage_unlocked and stage_has_stamina else ("NEED EN" if stage_unlocked else "LOCKED"))

	var summary_unlock_state := _quest_unlock_state_for_stage(summary_stage)
	var summary_unlocked := _safe_bool(summary_unlock_state.get("unlocked", true))
	var summary_has_stamina := quest_stamina_current >= _resolved_stage_stamina(summary_stage)
	var summary_attack_button := $Screen/DungeonCard/SummaryAttackButton as BaseButton
	if summary_attack_button:
		summary_attack_button.disabled = not summary_unlocked or not summary_has_stamina
		_set_button_label(summary_attack_button, "ATTACK" if summary_unlocked and summary_has_stamina else ("NEED EN" if summary_unlocked else "LOCKED"))
	_sync_popup_rewards(resolved_rewards)
	_refresh_stage_row_selection_modulates()


func _apply_summary_card_content(stage_payload: Dictionary, first_reward: Resource) -> void:
	if stage_payload.is_empty():
		return
	var legend_reward: Dictionary = _as_dictionary(stage_payload.get("legend_stone_reward", {}))
	var emblem_reward: Dictionary = _as_dictionary(stage_payload.get("emblem_shard_reward", {}))
	var legend_claimed := _legend_stone_reward_claimed(legend_reward)
	var emblem_claimed := _emblem_shard_reward_claimed(stage_payload, emblem_reward)
	$Screen/DungeonCard/LocationLabel.text = _resolved_subtitle().replace(" / ", " > ")
	$Screen/DungeonCard/DungeonTitleLabel.text = _stage_detail_title(stage_payload)
	var summary_label := get_node_or_null("Screen/DungeonCard/SummaryLabel") as Label
	if summary_label != null:
		summary_label.text = _stage_summary_text(stage_payload)
	$Screen/DungeonCard/SummaryStaminaValue.text = "EN %d" % _resolved_stage_stamina(stage_payload)
	var show_unique_clear_reward := not legend_reward.is_empty() or not emblem_reward.is_empty()
	_apply_summary_reward_line_layout(show_unique_clear_reward)
	if not legend_reward.is_empty():
		$Screen/DungeonCard/RewardNameLabel.text = _legend_stone_summary_reward_text(legend_reward, legend_claimed)
	elif not emblem_reward.is_empty():
		$Screen/DungeonCard/RewardNameLabel.text = _emblem_shard_summary_reward_text(emblem_reward, emblem_claimed)
	else:
		$Screen/DungeonCard/RewardNameLabel.text = _stage_reward_found_text(stage_payload)
	$Screen/DungeonCard/BossPortrait.texture = _resolved_summary_portrait(stage_payload)
	if not legend_reward.is_empty():
		$Screen/DungeonCard/ClearBonusLabel.text = "CLAIMED" if legend_claimed else "FIRST CLEAR UNIQUE"
	elif not emblem_reward.is_empty():
		$Screen/DungeonCard/ClearBonusLabel.text = "CLAIMED" if emblem_claimed else "FIRST CLEAR SHARD"
	else:
		$Screen/DungeonCard/ClearBonusLabel.text = "REPLAY TO DISCOVER"
	var weakness_value := _resolved_stage_weakness_value(stage_payload)
	$Screen/DungeonCard/WeaknessLabel.visible = weakness_value > 0
	$Screen/DungeonCard/WeaknessBonusLabel.visible = weakness_value > 0
	$Screen/DungeonCard/BossClassLabel.visible = weakness_value > 0
	$Screen/DungeonCard/WeaknessLabel.text = WEAKNESS_TITLE_TEXT
	$Screen/DungeonCard/WeaknessBonusLabel.text = WEAKNESS_BONUS_TEXT if weakness_value > 0 else ""
	$Screen/DungeonCard/BossClassLabel.text = _resolved_stage_class_label(stage_payload).to_upper()
	_apply_check_row($Screen/DungeonCard/SummaryChecks, maxi(int(stage_payload.get("check_count", 1)), 1))
	_apply_class_icon(_resolved_stage_class_key(stage_payload))
	if not legend_reward.is_empty():
		_apply_summary_reward_icon_from_legend(legend_reward)
	elif not emblem_reward.is_empty():
		_apply_summary_reward_icon_from_row(emblem_reward)
	else:
		_apply_summary_reward_icon(first_reward)


func _ensure_selected_stage_payload(stage_payloads: Array[Dictionary]) -> Dictionary:
	if stage_payloads.is_empty():
		_selected_stage_payload.clear()
		return {}
	for stage_payload in stage_payloads:
		if _stage_payload_matches(_selected_stage_payload, stage_payload):
			_selected_stage_payload = stage_payload.duplicate(true)
			return _selected_stage_payload
	for stage_payload in stage_payloads:
		if _safe_bool(_quest_unlock_state_for_stage(stage_payload).get("unlocked", true)):
			_selected_stage_payload = stage_payload.duplicate(true)
			return _selected_stage_payload
	_selected_stage_payload = stage_payloads[0].duplicate(true)
	return _selected_stage_payload


func _select_stage_payload(stage_payload: Dictionary) -> void:
	if stage_payload.is_empty():
		return
	_selected_stage_payload = stage_payload.duplicate(true)
	var rewards := _resolved_preview_rewards()
	var first_reward: Resource = rewards[0] if not rewards.is_empty() else null
	_apply_summary_card_content(_selected_stage_payload, first_reward)
	var unlock_state := _quest_unlock_state_for_stage(_selected_stage_payload)
	var summary_attack_button := $Screen/DungeonCard/SummaryAttackButton as BaseButton
	if summary_attack_button:
		var summary_unlocked := _safe_bool(unlock_state.get("unlocked", true))
		var summary_has_stamina := _quest_stamina_current() >= _resolved_stage_stamina(_selected_stage_payload)
		summary_attack_button.disabled = not summary_unlocked or not summary_has_stamina
		_set_button_label(summary_attack_button, "ATTACK" if summary_unlocked and summary_has_stamina else ("NEED EN" if summary_unlocked else "LOCKED"))
	_refresh_stage_row_selection_modulates()


func _refresh_stage_row_selection_modulates() -> void:
	for row in _stage_row_nodes():
		if not row.visible:
			continue
		var unlocked := _safe_bool(row.get_meta("stage_unlocked", true))
		var selected := false
		if row.has_meta("stage_payload"):
			var payload: Variant = row.get_meta("stage_payload")
			selected = payload is Dictionary and _stage_payload_matches(payload, _selected_stage_payload)
		row.modulate = _row_base_modulate(row, unlocked)
		var selected_glow := row.get_node_or_null("SelectedGlow") as CanvasItem
		if selected_glow != null:
			selected_glow.visible = selected and unlocked


func _row_base_modulate(row: Control, unlocked: bool) -> Color:
	if not unlocked:
		return ROW_LOCKED_MODULATE
	return ROW_UNLOCKED_MODULATE


func _stage_payload_matches(left: Dictionary, right: Dictionary) -> bool:
	if left.is_empty() or right.is_empty():
		return false
	var left_id := str(left.get("stage_id", ""))
	var right_id := str(right.get("stage_id", ""))
	if not left_id.is_empty() or not right_id.is_empty():
		return left_id == right_id
	return int(left.get("stage_number", -1)) == int(right.get("stage_number", -2))


func _stage_detail_title(stage_payload: Dictionary) -> String:
	var stage_number := int(stage_payload.get("stage_number", 1))
	return "Boss Stage %d" % stage_number if _safe_bool(stage_payload.get("boss", false)) else "Stage %d" % stage_number


func _stage_summary_text(stage_payload: Dictionary) -> String:
	var stage_number := int(stage_payload.get("stage_number", 1))
	var total_stages := maxi(_resolved_stage_payloads.size(), QuestCampaignCatalogScript.stages_per_dungeon())
	var legend_reward: Dictionary = _as_dictionary(stage_payload.get("legend_stone_reward", {}))
	if not legend_reward.is_empty():
		var label := str(legend_reward.get("label", "Spirit Stone")).strip_edges()
		if _legend_stone_reward_claimed(legend_reward):
			return "Milestone complete. %s is already claimed." % label
		return "Milestone boss. First clear awards %s." % label
	var emblem_reward: Dictionary = _as_dictionary(stage_payload.get("emblem_shard_reward", {}))
	if not emblem_reward.is_empty():
		var source_label := str(emblem_reward.get("source_label", "Recovered Emblem")).strip_edges()
		if _emblem_shard_reward_claimed(stage_payload, emblem_reward):
			return "%s stage complete. Emblem shard already claimed." % source_label
		return "%s recovered reward. First clear awards an Emblem Shard." % source_label
	if _safe_bool(stage_payload.get("boss", false)):
		return "Final battle. Clear it to complete %s." % [_resolved_dungeon_name()]
	return "Stage %d of %d. Clear stages in order." % [
		stage_number,
		total_stages,
	]


func _resolved_header_breadcrumb() -> String:
	return _resolved_dungeon_name()


func _resolved_display_stage_payloads(stage_payloads: Array[Dictionary]) -> Array[Dictionary]:
	var display_payloads: Array[Dictionary] = []
	for stage_payload in stage_payloads:
		display_payloads.append(stage_payload.duplicate(true))
	return display_payloads


func _summary_stage_payload(stage_payloads: Array[Dictionary]) -> Dictionary:
	for stage_payload in stage_payloads:
		if _safe_bool(stage_payload.get("boss", false)):
			return stage_payload
	if stage_payloads.is_empty():
		return {}
	return stage_payloads[stage_payloads.size() - 1]


func _resolved_stages() -> Array[Dictionary]:
	var stages: Array[Dictionary] = []
	if mission_data and not mission_data.stage_entries.is_empty():
		var stage_entries: Array = mission_data.stage_entries
		if stage_entries.size() < QuestCampaignCatalogScript.stages_per_dungeon():
			var catalog_mission := _catalog_mission_from_current_id()
			if catalog_mission != null and catalog_mission.stage_entries.size() >= QuestCampaignCatalogScript.stages_per_dungeon():
				stage_entries = catalog_mission.stage_entries
		for stage_entry in stage_entries:
			if stage_entry == null:
				continue
			stages.append({
				"stage_number": stage_entry.stage_number,
				"stage_id": stage_entry.stage_id,
				"boss": stage_entry.is_boss_stage,
				"check_count": max(stage_entry.clear_check_count, 1),
				"stamina": stage_entry.stamina_cost_override,
				"texture": _resolve_stage_texture(stage_entry),
				"boss_preview_portrait": stage_entry.boss_preview_portrait,
				"boss_id": stage_entry.boss_id,
				"reward_slots": stage_entry.reward_slots.duplicate(true),
				"legend_stone_reward": _legend_stone_reward_for_stage(stage_entry.stage_number),
				"emblem_shard_reward": _emblem_shard_reward_for_stage(stage_entry.stage_number),
			})
	if not stages.is_empty():
		return stages

	return _resolved_rounds()


func _legend_stone_reward_for_stage(stage_number: int) -> Dictionary:
	var context := _mission_context_from_current_id()
	if context.is_empty():
		return {}
	var config: Dictionary = QuestCampaignCatalogScript.build_battle_config(
		str(context.get("land_id", "")),
		int(context.get("location_number", 0)),
		int(context.get("dungeon_index", 0)),
		stage_number,
		true
	)
	var rewards: Dictionary = _as_dictionary(config.get("rewards", {}))
	var rows: Array = rewards.get("clear_bonus_rows", []) if rewards.get("clear_bonus_rows", []) is Array else []
	for row_variant: Variant in rows:
		if row_variant is not Dictionary:
			continue
		var row := (row_variant as Dictionary).duplicate(true)
		if str(row.get("grant_kind", "")).strip_edges().to_lower() == "legend_stone":
			return row
	return {}


func _emblem_shard_reward_for_stage(stage_number: int) -> Dictionary:
	var context := _mission_context_from_current_id()
	if context.is_empty():
		return {}
	var config: Dictionary = QuestCampaignCatalogScript.build_battle_config(
		str(context.get("land_id", "")),
		int(context.get("location_number", 0)),
		int(context.get("dungeon_index", 0)),
		stage_number,
		true
	)
	var rewards: Dictionary = _as_dictionary(config.get("rewards", {}))
	var rows: Array = rewards.get("clear_bonus_rows", []) if rewards.get("clear_bonus_rows", []) is Array else []
	for row_variant: Variant in rows:
		if row_variant is not Dictionary:
			continue
		var row := (row_variant as Dictionary).duplicate(true)
		if str(row.get("grant_kind", "")).strip_edges().to_lower() == "emblem_shard":
			return row
	return {}


func _legend_stone_summary_reward_text(legend_reward: Dictionary, claimed: bool) -> String:
	if legend_reward.is_empty():
		return ""
	var stone_id := clampi(int(legend_reward.get("stone_id", legend_reward.get("legend_stone_id", 1))), 1, 12)
	if claimed:
		return "STONE %d CLAIMED" % stone_id
	return "SPIRIT STONE %d" % stone_id


func _legend_stone_reward_claimed(legend_reward: Dictionary) -> bool:
	if legend_reward.is_empty():
		return false
	var stone_id := clampi(int(legend_reward.get("stone_id", legend_reward.get("legend_stone_id", 0))), 1, 12)
	var state := _game_state()
	if state == null or not state.has_method("get_player_profile_snapshot"):
		return false
	var profile: Dictionary = state.call("get_player_profile_snapshot")
	var inventory: Array = profile.get("legend_inventory", []) if profile.get("legend_inventory", []) is Array else []
	var slots: Array = profile.get("legend_slots", []) if profile.get("legend_slots", []) is Array else []
	return (stone_id - 1 < inventory.size() and int(inventory[stone_id - 1]) > 0) or slots.has(stone_id)


func _emblem_shard_summary_reward_text(emblem_reward: Dictionary, claimed: bool) -> String:
	if emblem_reward.is_empty():
		return ""
	if claimed:
		return "EMBLEM SHARD CLAIMED"
	var source_label := str(emblem_reward.get("source_label", "")).strip_edges()
	return "EMBLEM SHARD" if source_label.is_empty() else "%s SHARD" % source_label.to_upper()


func _emblem_shard_reward_claimed(stage_payload: Dictionary, emblem_reward: Dictionary) -> bool:
	if emblem_reward.is_empty():
		return false
	return _safe_bool(_quest_unlock_state_for_stage(stage_payload).get("cleared", false))


func _apply_summary_reward_icon_from_legend(legend_reward: Dictionary) -> void:
	var reward_box := $Screen/DungeonCard/RewardPreviewBox as TextureRect
	if reward_box != null:
		reward_box.visible = true
		reward_box.clip_contents = true
		reward_box.position = Vector2(132.0, 130.0)
		reward_box.size = Vector2(52.0, 52.0)
	var reward_icon := $Screen/DungeonCard/RewardPreviewBox/RewardPreviewIcon as TextureRect
	if reward_icon == null:
		return
	reward_icon.set_anchors_preset(Control.PRESET_TOP_LEFT)
	reward_icon.offset_left = 6.0
	reward_icon.offset_top = 6.0
	reward_icon.offset_right = 46.0
	reward_icon.offset_bottom = 46.0
	reward_icon.position = Vector2(6.0, 6.0)
	reward_icon.size = Vector2(40.0, 40.0)
	reward_icon.scale = Vector2.ONE
	reward_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	reward_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var frame_set := str(legend_reward.get("icon_frame_set", "stone")).strip_edges()
	var frame_name := str(legend_reward.get("icon_frame_name", "")).strip_edges()
	if frame_name.is_empty():
		var stone_id := clampi(int(legend_reward.get("stone_id", legend_reward.get("legend_stone_id", 1))), 1, 12)
		frame_name = "stone_%d.png" % (stone_id - 1)
	var icon_info: Dictionary = _stage_reward_atlas_icon_info(frame_set, frame_name)
	reward_icon.visible = false
	var texture := icon_info.get("texture", null) as Texture2D
	var reward_sprite: Sprite2D = null
	if reward_box != null:
		reward_sprite = reward_box.get_node_or_null("LegendStoneRewardSprite") as Sprite2D
	if reward_sprite == null and reward_box != null:
		reward_sprite = Sprite2D.new()
		reward_sprite.name = "LegendStoneRewardSprite"
		reward_box.add_child(reward_sprite)
	if reward_sprite == null:
		return
	reward_sprite.texture = texture
	reward_sprite.visible = texture != null
	reward_sprite.centered = true
	reward_sprite.position = Vector2(26.0, 26.0)
	reward_sprite.rotation_degrees = -90.0 if _safe_bool(icon_info.get("rotated", false)) else 0.0
	if texture != null:
		var max_axis := maxf(float(texture.get_width()), float(texture.get_height()))
		var scale_value := 40.0 / maxf(max_axis, 1.0)
		reward_sprite.scale = Vector2(scale_value, scale_value)


func _apply_summary_reward_icon_from_row(reward: Dictionary) -> void:
	var reward_box := $Screen/DungeonCard/RewardPreviewBox as TextureRect
	if reward_box != null:
		reward_box.visible = true
		reward_box.clip_contents = true
		reward_box.position = Vector2(132.0, 130.0)
		reward_box.size = Vector2(52.0, 52.0)
	var reward_icon := $Screen/DungeonCard/RewardPreviewBox/RewardPreviewIcon as TextureRect
	if reward_icon == null:
		return
	if reward_box != null:
		var legend_sprite := reward_box.get_node_or_null("LegendStoneRewardSprite") as Sprite2D
		if legend_sprite != null:
			legend_sprite.visible = false
	var icon_info: Dictionary = _stage_reward_icon_info(reward, {
		"icon_frame_set": str(reward.get("icon_frame_set", "item_icon")),
		"icon_frame_name": str(reward.get("icon_frame_name", "rewardicon_emblem_0.png")),
	})
	var texture := icon_info.get("texture", null) as Texture2D
	reward_icon.set_anchors_preset(Control.PRESET_TOP_LEFT)
	reward_icon.offset_left = 6.0
	reward_icon.offset_top = 6.0
	reward_icon.offset_right = 46.0
	reward_icon.offset_bottom = 46.0
	reward_icon.position = Vector2(6.0, 6.0)
	reward_icon.size = Vector2(40.0, 40.0)
	reward_icon.scale = Vector2.ONE
	reward_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	reward_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	reward_icon.texture = texture
	reward_icon.visible = texture != null
	reward_icon.rotation_degrees = -90.0 if _safe_bool(icon_info.get("rotated", false)) else 0.0


func _catalog_mission_from_current_id() -> MissionLevelData:
	var context := _mission_context_from_current_id()
	if context.is_empty():
		return null
	return QuestCampaignCatalogScript.build_mission(
		str(context.get("land_id", "")),
		int(context.get("location_number", 0)),
		int(context.get("dungeon_index", 0))
	)


func _mission_context_from_current_id() -> Dictionary:
	if mission_data == null:
		return {}
	var mission_id := mission_data.mission_id.strip_edges().to_lower()
	if mission_id.is_empty():
		return {}
	var regex := RegEx.new()
	if regex.compile("^(land\\d+)_(?:loc|location)(\\d+)_(?:dun|dungeon)(\\d+)") != OK:
		return {}
	var result := regex.search(mission_id)
	if result == null:
		return {}
	return {
		"land_id": result.get_string(1),
		"location_number": int(result.get_string(2)),
		"dungeon_index": maxi(int(result.get_string(3)) - 1, 0),
	}


func _resolved_rounds() -> Array[Dictionary]:
	var rounds: Array[Dictionary] = []
	if mission_data:
		for round_entry in mission_data.rounds:
			if round_entry == null:
				continue
			rounds.append({
				"stage_number": rounds.size() + 1,
				"boss": round_entry.is_boss_round,
				"texture": _resolve_enemy_texture(round_entry, rounds.size()),
				"check_count": 2 if round_entry.is_boss_round else 1,
				"stamina": _resolved_stamina_value(),
			})

	if rounds.is_empty():
		var stage_count := QuestCampaignCatalogScript.stages_per_dungeon()
		var boss_index := stage_count - 1
		for index in stage_count:
			rounds.append({
				"stage_number": index + 1,
				"boss": index == boss_index,
				"texture": _fallback_portrait(index),
				"check_count": 2 if index == boss_index else 1,
				"stamina": _resolved_stamina_value(),
			})
	return rounds


func _resolved_preview_rewards() -> Array:
	if mission_data and not mission_data.preview_rewards.is_empty():
		return mission_data.preview_rewards
	return []


func _resolve_stage_texture(stage_entry: Resource) -> Texture2D:
	if stage_entry.boss_preview_portrait:
		return stage_entry.boss_preview_portrait
	if stage_entry.enemy_1_texture:
		return stage_entry.enemy_1_texture
	if stage_entry.enemy_2_texture:
		return stage_entry.enemy_2_texture
	if stage_entry.enemy_3_texture:
		return stage_entry.enemy_3_texture
	return _fallback_portrait(stage_entry.stage_number - 1)


func _resolve_enemy_texture(round_entry: MissionRoundData, fallback_index: int) -> Texture2D:
	if round_entry.enemy_1_texture:
		return round_entry.enemy_1_texture
	if round_entry.enemy_2_texture:
		return round_entry.enemy_2_texture
	if round_entry.enemy_3_texture:
		return round_entry.enemy_3_texture
	return _fallback_portrait(fallback_index)


func _resolved_summary_portrait(summary_stage: Dictionary) -> Texture2D:
	var boss_preview: Variant = summary_stage.get("boss_preview_portrait")
	if boss_preview is Texture2D:
		return boss_preview
	var texture: Variant = summary_stage.get("texture")
	if texture is Texture2D:
		return texture
	if mission_data and mission_data.summary_boss_portrait:
		return mission_data.summary_boss_portrait
	return _fallback_portrait(0)


func _fallback_portrait(index: int) -> Texture2D:
	var safe_index: int = clampi(index, 0, FALLBACK_PORTRAIT_PATHS.size() - 1)
	return load(FALLBACK_PORTRAIT_PATHS[safe_index]) as Texture2D


func _resolved_dungeon_name() -> String:
	if mission_data and not mission_data.mission_name.is_empty():
		return mission_data.mission_name
	return FALLBACK_DUNGEON_NAME


func _resolved_subtitle() -> String:
	if not location_subtitle_override.is_empty():
		return location_subtitle_override
	if mission_data:
		if not mission_data.mission_description.is_empty():
			return mission_data.mission_description
		if not mission_data.land_name.is_empty() or not mission_data.location_name.is_empty():
			return "%s / %s" % [mission_data.land_name, mission_data.location_name]
		if not mission_data.mission_id.is_empty():
			return mission_data.mission_id.replace("_", " ").capitalize()
	return FALLBACK_LOCATION


func _resolved_reward_text(first_reward: Resource) -> String:
	if first_reward:
		if first_reward.quantity > 0:
			return "%s %d" % [first_reward.reward_label, first_reward.quantity]
		return first_reward.reward_label
	if mission_data and mission_data.base_gold_reward > 0:
		return "Gold %d" % mission_data.base_gold_reward
	return FALLBACK_REWARD_TEXT


func _resolved_stage_stamina(stage_payload: Dictionary) -> int:
	var stage_stamina := int(stage_payload.get("stamina", 0))
	return stage_stamina if stage_stamina > 0 else _resolved_stamina_value()


func _quest_stamina_current() -> int:
	var state := _game_state()
	if state == null or not state.has_method("get_stamina_snapshot"):
		return 999999
	var snapshot: Dictionary = state.call("get_stamina_snapshot")
	var quest := _as_dictionary(snapshot.get("quest", {}))
	return maxi(int(quest.get("current", 0)), 0)


func _resolved_stamina_value() -> int:
	if mission_data and mission_data.stamina_cost > 0:
		return mission_data.stamina_cost
	return 5


func _resolved_summary_boss_id() -> int:
	if not _resolved_stage_payloads.is_empty():
		var summary_stage: Dictionary = _summary_stage_payload(_resolved_stage_payloads)
		var staged_boss_id := int(summary_stage.get("boss_id", 0))
		if staged_boss_id > 0:
			return staged_boss_id
	if mission_data:
		return int(mission_data.summary_boss_id)
	return 0


func _resolved_summary_weakness_value() -> int:
	var boss_id := _resolved_summary_boss_id()
	if boss_id <= 0:
		return 0
	var monster_catalog := MonsterCatalogScript.new()
	var boss_entry := monster_catalog.get_monster_by_id(boss_id)
	return int(boss_entry.get("weakness", 0))


func _resolved_stage_weakness_value(stage_payload: Dictionary) -> int:
	var boss_id := int(stage_payload.get("boss_id", 0))
	if boss_id <= 0:
		return 0
	var monster_catalog := MonsterCatalogScript.new()
	var boss_entry := monster_catalog.get_monster_by_id(boss_id)
	return int(boss_entry.get("weakness", 0))


func _weakness_info_for_value(weakness_value: int) -> Dictionary:
	return WEAKNESS_INFO_BY_VALUE.get(weakness_value, {})


func _resolved_class_label() -> String:
	var weakness_info := _weakness_info_for_value(_resolved_summary_weakness_value())
	if not weakness_info.is_empty():
		return String(weakness_info.get("label", ""))
	if mission_data and not mission_data.boss_class_name.is_empty():
		return mission_data.boss_class_name
	return ""


func _resolved_stage_class_label(stage_payload: Dictionary) -> String:
	var weakness_info := _weakness_info_for_value(_resolved_stage_weakness_value(stage_payload))
	if not weakness_info.is_empty():
		return String(weakness_info.get("label", ""))
	if _safe_bool(stage_payload.get("boss", false)) and mission_data and not mission_data.boss_class_name.is_empty():
		return mission_data.boss_class_name
	return ""


func _resolved_class_key() -> String:
	var weakness_info := _weakness_info_for_value(_resolved_summary_weakness_value())
	if not weakness_info.is_empty():
		return String(weakness_info.get("key", ""))
	if mission_data and not mission_data.boss_class_key.is_empty():
		return mission_data.boss_class_key.to_lower()
	if mission_data and not mission_data.boss_class_name.is_empty():
		return mission_data.boss_class_name.to_lower()
	return ""


func _resolved_stage_class_key(stage_payload: Dictionary) -> String:
	var weakness_info := _weakness_info_for_value(_resolved_stage_weakness_value(stage_payload))
	if not weakness_info.is_empty():
		return String(weakness_info.get("key", ""))
	if _safe_bool(stage_payload.get("boss", false)) and mission_data and not mission_data.boss_class_key.is_empty():
		return mission_data.boss_class_key.to_lower()
	if _safe_bool(stage_payload.get("boss", false)) and mission_data and not mission_data.boss_class_name.is_empty():
		return mission_data.boss_class_name.to_lower()
	return ""


func _apply_class_icon(class_key: String) -> void:
	var icon_root := $Screen/DungeonCard/SummaryClassIcons as Control
	if icon_root == null:
		return
	for child in icon_root.get_children():
		if child is CanvasItem:
			child.visible = child.name.to_lower().ends_with(class_key) and not class_key.is_empty()
	$Screen/DungeonCard/BossClassLabel.visible = not class_key.is_empty()


func _apply_summary_reward_icon(first_reward: Resource) -> void:
	var reward_box := $Screen/DungeonCard/RewardPreviewBox as TextureRect
	if reward_box != null:
		reward_box.visible = false
		var reward_sprite := reward_box.get_node_or_null("LegendStoneRewardSprite") as Sprite2D
		if reward_sprite != null:
			reward_sprite.visible = false
	var reward_icon := $Screen/DungeonCard/RewardPreviewBox/RewardPreviewIcon as TextureRect
	if reward_icon == null:
		return
	if first_reward and first_reward.icon_texture:
		reward_icon.texture = first_reward.icon_texture
		reward_icon.visible = true
	else:
		reward_icon.visible = false


func _apply_summary_reward_line_layout(show_legend_icon: bool) -> void:
	var clear_label := $Screen/DungeonCard/ClearBonusLabel as Label
	var reward_label := $Screen/DungeonCard/RewardNameLabel as Label
	if show_legend_icon:
		clear_label.position = Vector2(190.0, 132.0)
		clear_label.size = Vector2(202.0, 24.0)
		reward_label.position = Vector2(190.0, 156.0)
		reward_label.size = Vector2(202.0, 26.0)
	else:
		clear_label.position = Vector2(156.0, 132.0)
		clear_label.size = Vector2(236.0, 24.0)
		reward_label.position = Vector2(156.0, 156.0)
		reward_label.size = Vector2(236.0, 26.0)


func _apply_stage_reward_slots(row: Control, stage_payload: Dictionary) -> void:
	if row == null:
		return
	var strip := row.get_node_or_null("RewardSlotStrip") as Control
	_apply_reward_slot_strip(strip, stage_payload)


func _apply_reward_slot_strip(strip: Control, stage_payload: Dictionary) -> void:
	if strip == null:
		return
	var slots: Array = _stage_reward_slots_for_payload(stage_payload)
	var revealed_slots: Dictionary = _stage_reward_revealed_slots_for_stage(str(stage_payload.get("stage_id", "")))
	for index in range(STAGE_REWARD_SLOT_COUNT):
		var slot_node := strip.get_node_or_null("Slot%d" % (index + 1)) as Control
		if slot_node == null:
			continue
		var slot_def: Dictionary = _fallback_stage_reward_slot(index)
		if index < slots.size() and slots[index] is Dictionary:
			slot_def = (slots[index] as Dictionary).duplicate(true)
		var slot_id: String = str(slot_def.get("slot_id", "slot_%d" % (index + 1)))
		var reward: Dictionary = _as_dictionary(revealed_slots.get(slot_id, {})).duplicate(true)
		_apply_reward_slot_node(slot_node, slot_def, reward)


func _apply_reward_slot_node(slot_node: Control, slot_def: Dictionary, reward: Dictionary) -> void:
	var revealed := not reward.is_empty()
	var frame := slot_node.get_node_or_null("Frame") as ColorRect
	if frame != null:
		frame.color = STAGE_REWARD_REVEALED_FRAME if revealed else STAGE_REWARD_HIDDEN_FRAME
	var shadow := slot_node.get_node_or_null("Shadow") as ColorRect
	if shadow != null:
		shadow.color = STAGE_REWARD_SHADOW
	var fill := slot_node.get_node_or_null("Fill") as ColorRect
	if fill != null:
		fill.color = STAGE_REWARD_REVEALED_FILL if revealed else STAGE_REWARD_HIDDEN_FILL
	var highlight := slot_node.get_node_or_null("Highlight") as ColorRect
	if highlight != null:
		highlight.color = STAGE_REWARD_HIGHLIGHT if revealed else Color(0.86, 0.62, 0.30, 0.18)
	var icon := slot_node.get_node_or_null("Icon") as TextureRect
	var mystery := slot_node.get_node_or_null("MysteryLabel") as Label
	var icon_info: Dictionary = {}
	if revealed:
		icon_info = _stage_reward_icon_info(reward, slot_def)
	var texture := icon_info.get("texture", null) as Texture2D
	if icon != null:
		icon.texture = texture
		icon.visible = revealed and texture != null
		icon.rotation_degrees = -90.0 if _safe_bool(icon_info.get("rotated", false)) else 0.0
		icon.modulate = Color.WHITE if revealed else Color(1.0, 1.0, 1.0, 0.35)
	if mystery != null:
		mystery.visible = not revealed or texture == null
		mystery.text = "?" if not revealed else ""
	var label: String = str(reward.get("label", slot_def.get("label", "Reward"))).strip_edges()
	slot_node.tooltip_text = label if revealed else "Hidden %s reward" % str(slot_def.get("label", "stage"))


func _stage_reward_slots_for_payload(stage_payload: Dictionary) -> Array:
	var slots: Array = []
	var raw_slots: Variant = stage_payload.get("reward_slots", [])
	if raw_slots is Array:
		for slot_variant in raw_slots:
			if slot_variant is Dictionary:
				slots.append((slot_variant as Dictionary).duplicate(true))
	while slots.size() < STAGE_REWARD_SLOT_COUNT:
		slots.append(_fallback_stage_reward_slot(slots.size()))
	return slots


func _fallback_stage_reward_slot(index: int) -> Dictionary:
	var fallback_slots: Array[Dictionary] = [
		{"slot_id": "card", "label": "Card", "kind": "card", "icon_frame_set": "quest", "icon_frame_name": "icon_reward_card.png"},
		{"slot_id": "item", "label": "Item", "kind": "item", "icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_wine.png"},
		{"slot_id": "equipment", "label": "Equipment", "kind": "equipment", "icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_randombox.png"},
		{"slot_id": "rare_bonus", "label": "Rare", "kind": "rare_bonus", "icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_superrandombox.png"},
	]
	return fallback_slots[clampi(index, 0, fallback_slots.size() - 1)].duplicate(true)


func _stage_reward_revealed_slots_for_stage(stage_id: String) -> Dictionary:
	var clean_stage_id: String = stage_id.strip_edges()
	if clean_stage_id.is_empty():
		return {}
	var state := _game_state()
	if state == null or not state.has_method("get_quest_stage_reward_unlocks"):
		return {}
	var unlocks_variant: Variant = state.call("get_quest_stage_reward_unlocks", clean_stage_id)
	if unlocks_variant is not Dictionary:
		return {}
	var unlocks: Dictionary = unlocks_variant as Dictionary
	return _as_dictionary(unlocks.get("revealed_slots", {})).duplicate(true)


func _stage_reward_found_text(stage_payload: Dictionary) -> String:
	var slots: Array = _stage_reward_slots_for_payload(stage_payload)
	var revealed_slots: Dictionary = _stage_reward_revealed_slots_for_stage(str(stage_payload.get("stage_id", "")))
	var found_count := 0
	for slot in slots:
		if slot is not Dictionary:
			continue
		var slot_id: String = str((slot as Dictionary).get("slot_id", ""))
		if revealed_slots.has(slot_id):
			found_count += 1
	return "%d/%d FOUND" % [found_count, maxi(slots.size(), STAGE_REWARD_SLOT_COUNT)]


func _stage_reward_icon_info(reward: Dictionary, slot_def: Dictionary) -> Dictionary:
	var grant_kind: String = str(reward.get("grant_kind", "")).strip_edges().to_lower()
	if grant_kind == "catalog_card" or grant_kind == "random_card":
		var card_texture: Texture2D = _stage_reward_card_texture(reward)
		if card_texture != null:
			return {"texture": card_texture, "rotated": false}
	var frame_set: String = str(reward.get("icon_frame_set", slot_def.get("icon_frame_set", "item_icon"))).strip_edges()
	var frame_name: String = str(reward.get("icon_frame_name", slot_def.get("icon_frame_name", ""))).strip_edges()
	if frame_name.is_empty():
		frame_name = _stage_reward_icon_frame_name(reward)
	if frame_set.is_empty():
		frame_set = "item_icon"
	return _stage_reward_atlas_icon_info(frame_set, frame_name)


func _stage_reward_card_texture(reward: Dictionary) -> Texture2D:
	var card: Dictionary = _as_dictionary(reward.get("card", {})).duplicate(true)
	var catalog_id: int = int(reward.get("catalog_id", card.get("catalog_id", card.get("id", 0))))
	if card.is_empty() and catalog_id > 0 and _card_catalog != null and _card_catalog.has_method("find_card_by_id"):
		var card_variant: Variant = _card_catalog.call("find_card_by_id", catalog_id)
		if card_variant is Dictionary:
			card = (card_variant as Dictionary).duplicate(true)
	if card.is_empty() or _card_catalog == null or not _card_catalog.has_method("get_texture_for_level"):
		return _stage_reward_atlas_icon_info("quest", "icon_reward_card.png").get("texture", null) as Texture2D
	var texture_variant: Variant = _card_catalog.call("get_texture_for_level", card, "base")
	return texture_variant as Texture2D


func _stage_reward_icon_frame_name(reward: Dictionary) -> String:
	var grant_kind: String = str(reward.get("grant_kind", "")).strip_edges().to_lower()
	if grant_kind == "equipment_item" or grant_kind == "random_equipment":
		return "rewardicon_randombox.png"
	var profile_key: String = str(reward.get("profile_key", reward.get("reward_type", ""))).strip_edges().to_lower()
	match profile_key:
		"gold":
			return "rewardicon_gold.png"
		"wine":
			return "rewardicon_wine.png"
		"battle_wine":
			return "rewardicon_battlewine.png"
		"hell_wine":
			return "rewardicon_hellwine.png"
		"attendance_tickets":
			return "rewardicon_attendanceticket.png"
		"gold_ticket":
			return "rewardicon_ticket_gold.png"
		"platinum_ticket":
			return "rewardicon_ticket_platinum.png"
		"item_ticket", "equip_ticket", "equipment_ticket":
			return "rewardicon_ticket_equip.png"
		"super_random_box":
			return "rewardicon_superrandombox.png"
		"random_box":
			return "rewardicon_randombox.png"
	return "rewardicon_randombox.png"


func _stage_reward_atlas_icon_info(frame_set: String, frame_name: String) -> Dictionary:
	if frame_name.is_empty():
		return {}
	var cache_key := "%s:%s" % [frame_set, frame_name]
	if _stage_reward_texture_cache.has(cache_key):
		return _as_dictionary(_stage_reward_texture_cache.get(cache_key, {}))
	var atlas_paths: Dictionary = _stage_reward_atlas_paths(frame_set)
	if atlas_paths.is_empty():
		return {}
	var atlas_texture := load(str(atlas_paths.get("texture", ""))) as Texture2D
	if atlas_texture == null:
		return {}
	var frame: Dictionary = _stage_reward_atlas_frame(str(atlas_paths.get("meta", "")), frame_name)
	if frame.is_empty():
		return {}
	var texture := AtlasTexture.new()
	texture.atlas = atlas_texture
	texture.region = Rect2(
		float(frame.get("x", 0)),
		float(frame.get("y", 0)),
		float(frame.get("w", 0)),
		float(frame.get("h", 0))
	)
	texture.filter_clip = true
	var result: Dictionary = {
		"texture": texture,
		"rotated": _safe_bool(frame.get("rotated", false)),
	}
	_stage_reward_texture_cache[cache_key] = result
	return result


func _stage_reward_atlas_paths(frame_set: String) -> Dictionary:
	match frame_set:
		"quest":
			return {"texture": QUEST_ATLAS_PATH, "meta": QUEST_META_PATH}
		"result":
			return {"texture": RESULT_ATLAS_PATH, "meta": RESULT_META_PATH}
		"reward":
			return {"texture": REWARD_ATLAS_PATH, "meta": REWARD_META_PATH}
		"stone":
			return {"texture": STONE_ATLAS_PATH, "meta": STONE_META_PATH}
		"item_icon":
			return {"texture": ITEM_ICON_ATLAS_PATH, "meta": ITEM_ICON_META_PATH}
	return {"texture": ITEM_ICON_ATLAS_PATH, "meta": ITEM_ICON_META_PATH}


func _stage_reward_atlas_frame(meta_path: String, frame_name: String) -> Dictionary:
	if meta_path.is_empty() or frame_name.is_empty():
		return {}
	if not _stage_reward_meta_cache.has(meta_path):
		var lookup: Dictionary = {}
		var file := FileAccess.open(meta_path, FileAccess.READ)
		if file != null:
			var parsed: Variant = JSON.parse_string(file.get_as_text())
			if parsed is Dictionary:
				var sprites_variant: Variant = (parsed as Dictionary).get("sprites", [])
				if sprites_variant is Array:
					for sprite_variant in sprites_variant:
						if sprite_variant is not Dictionary:
							continue
						var sprite: Dictionary = sprite_variant as Dictionary
						var sprite_name: String = str(sprite.get("sprite_name", ""))
						if sprite_name != "":
							lookup[sprite_name] = sprite.duplicate(true)
		_stage_reward_meta_cache[meta_path] = lookup
	var cached: Dictionary = _as_dictionary(_stage_reward_meta_cache.get(meta_path, {}))
	return _as_dictionary(cached.get(frame_name, {})).duplicate(true)


func _sync_popup_rewards(resolved_rewards: Array) -> void:
	var popup := $Screen/QuestRewardPopup
	if popup and popup.has_method("show_rewards"):
		popup.call("show_rewards", resolved_rewards)
		popup.visible = false


func _on_reward_button_pressed() -> void:
	var popup := $Screen/QuestRewardPopup
	if popup and popup.has_method("show_rewards"):
		popup.call("show_rewards", _resolved_preview_rewards())


func _on_help_button_pressed() -> void:
	if not QuestStoryCatalogScript.story_popups_enabled():
		return
	_ensure_story_popup()
	if _story_popup == null or not _story_popup.has_method("show_event"):
		return
	_pending_story_stage_payload.clear()
	_story_popup.call("show_event", QuestStoryCatalogScript.build_mission_help_event(mission_data))


func _on_exit_button_pressed() -> void:
	var popup := $Screen/QuestRewardPopup
	if popup:
		popup.visible = false
	exit_requested.emit()


func _on_summary_attack_button_pressed() -> void:
	if _resolved_stage_payloads.is_empty():
		return
	var summary_stage: Dictionary = _selected_stage_payload if not _selected_stage_payload.is_empty() else _summary_stage_payload(_resolved_stage_payloads)
	var unlock_state := _quest_unlock_state_for_stage(summary_stage)
	if not _safe_bool(unlock_state.get("unlocked", true)):
		return
	if _quest_stamina_current() < _resolved_stage_stamina(summary_stage):
		return
	_request_stage_battle(summary_stage)


func _on_stage_attack_button_pressed(row: Control) -> void:
	if row == null or not row.has_meta("stage_payload"):
		return
	var stage_payload: Variant = row.get_meta("stage_payload", {})
	if not (stage_payload is Dictionary):
		return
	var unlock_state := _quest_unlock_state_for_stage(stage_payload)
	if not _safe_bool(unlock_state.get("unlocked", true)):
		return
	if _quest_stamina_current() < _resolved_stage_stamina(stage_payload):
		return
	_request_stage_battle(stage_payload)


func _wire_button_feedback(button: BaseButton) -> void:
	if button == null:
		return
	if button is TextureButton:
		var texture_button := button as TextureButton
		if texture_button.texture_hover == null:
			texture_button.texture_hover = texture_button.texture_normal
		texture_button.ignore_texture_size = true
		texture_button.stretch_mode = TextureButton.STRETCH_SCALE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var hover_in_callable := _on_button_hover_changed.bind(button, true)
	if not button.mouse_entered.is_connected(hover_in_callable):
		button.mouse_entered.connect(hover_in_callable)
	var hover_out_callable := _on_button_hover_changed.bind(button, false)
	if not button.mouse_exited.is_connected(hover_out_callable):
		button.mouse_exited.connect(hover_out_callable)


func _on_button_hover_changed(button: BaseButton, hovered: bool) -> void:
	if button == null:
		return
	if button.disabled:
		button.modulate = Color.WHITE
		return
	button.modulate = BUTTON_HOVER_MODULATE if hovered else Color.WHITE


func _on_stage_row_hover_changed(row: Control, hovered: bool) -> void:
	if row == null or not row.visible:
		return
	if hovered and row.has_meta("stage_payload"):
		var stage_payload: Variant = row.get_meta("stage_payload")
		if stage_payload is Dictionary and not _stage_payload_matches(stage_payload, _selected_stage_payload):
			_select_stage_payload(stage_payload)
	var unlocked := _safe_bool(row.get_meta("stage_unlocked", true))
	row.modulate = ROW_HOVER_MODULATE if hovered and unlocked else _row_base_modulate(row, unlocked)


func _on_stage_row_select_input(event: InputEvent, row: Control) -> void:
	if row == null or not row.visible:
		return
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed and row.has_meta("stage_payload"):
			var payload: Variant = row.get_meta("stage_payload")
			if payload is Dictionary:
				_select_stage_payload(payload)
				row.accept_event()
	elif event is InputEventScreenTouch:
		var touch_event := event as InputEventScreenTouch
		if touch_event.pressed and touch_event.index == 0 and row.has_meta("stage_payload"):
			var payload: Variant = row.get_meta("stage_payload")
			if payload is Dictionary:
				_select_stage_payload(payload)
				row.accept_event()


func _request_stage_battle(stage_payload: Dictionary) -> void:
	if not QuestStoryCatalogScript.story_popups_enabled():
		_emit_battle_for_stage(stage_payload)
		return
	var story_event := _story_event_for_stage(stage_payload)
	var event_id := str(story_event.get("event_id", ""))
	if story_event.is_empty() or event_id == "" or _has_seen_story_event(event_id):
		_emit_battle_for_stage(stage_payload)
		return
	_ensure_story_popup()
	if _story_popup == null or not _story_popup.has_method("show_event"):
		_mark_story_event_seen(event_id)
		_emit_battle_for_stage(stage_payload)
		return
	_pending_story_stage_payload = stage_payload.duplicate(true)
	_story_popup.call("show_event", story_event)


func _emit_battle_for_stage(stage_payload: Dictionary) -> void:
	battle_requested.emit(
		int(stage_payload.get("stage_number", _resolved_stage_payloads.size())),
		str(stage_payload.get("stage_id", ""))
	)


func _story_event_for_stage(stage_payload: Dictionary) -> Dictionary:
	var parsed := _parse_stage_id(str(stage_payload.get("stage_id", "")))
	if parsed.is_empty():
		return {}
	return QuestStoryCatalogScript.build_location_intro_event(
		str(parsed.get("land_id", "")),
		int(parsed.get("location_number", 0)),
		_resolved_dungeon_name()
	)


func _quest_unlock_state_for_stage(stage_payload: Dictionary) -> Dictionary:
	var stage_id := str(stage_payload.get("stage_id", ""))
	var parsed := _parse_stage_id(stage_id)
	if parsed.is_empty():
		return {"unlocked": true, "cleared": false, "required_level": 1, "player_level": 1}
	var state := _game_state()
	if state == null:
		return {"unlocked": true, "cleared": false, "required_level": 1, "player_level": 1}
	var unlocked := true
	var cleared := false
	if state.has_method("is_quest_stage_unlocked"):
		unlocked = _safe_bool(state.is_quest_stage_unlocked(
			str(parsed.get("land_id", "")),
			int(parsed.get("location_number", 0)),
			int(parsed.get("dungeon_index", -1)),
			int(parsed.get("stage_number", 0))
		))
	if state.has_method("is_quest_stage_cleared"):
		cleared = _safe_bool(state.is_quest_stage_cleared(stage_id))
	return {
		"unlocked": unlocked,
		"cleared": cleared,
		"required_level": 1,
		"player_level": 1,
	}


func _parse_stage_id(stage_id: String) -> Dictionary:
	if stage_id.is_empty():
		return {}
	var parts := stage_id.split("_")
	if parts.size() != 4:
		return {}
	if not parts[0].begins_with("land") or not parts[1].begins_with("loc") or not parts[2].begins_with("dun") or not parts[3].begins_with("stage"):
		return {}
	var location_number := int(parts[1].trim_prefix("loc"))
	var dungeon_number := int(parts[2].trim_prefix("dun"))
	var stage_number := int(parts[3].trim_prefix("stage"))
	if location_number <= 0 or dungeon_number <= 0 or stage_number <= 0:
		return {}
	return {
		"land_id": parts[0],
		"location_number": location_number,
		"dungeon_index": dungeon_number - 1,
		"stage_number": stage_number,
	}


func _apply_check_row(container: Node, active_count: int) -> void:
	var checks := _check_nodes(container)
	for index in checks.size():
		checks[index].visible = index < active_count


func _set_button_label(button: BaseButton, text: String) -> void:
	if button.has_node("Label"):
		var label := button.get_node("Label") as Label
		if label:
			label.text = text
	var nested_label := button.get_node_or_null("Label/Label") as Label
	if nested_label != null:
		nested_label.visible = false


func _labels() -> Array:
	var labels: Array = [
		$Screen/HeaderTitle,
		$Screen/HeaderDungeonName,
		$Screen/DungeonCard/LocationLabel,
		$Screen/DungeonCard/DungeonTitleLabel,
		$Screen/DungeonCard/BossStageNumber,
		$Screen/DungeonCard/SummaryStaminaValue,
		$Screen/DungeonCard/ClearBonusLabel,
		$Screen/DungeonCard/RewardFooterLabel,
		$Screen/DungeonCard/WeaknessLabel,
		$Screen/DungeonCard/WeaknessBonusLabel,
		$Screen/DungeonCard/BossClassLabel,
		$Screen/DungeonCard/SummaryAttackButton/Label,
		$Screen/DungeonCard/RewardButton/Label,
		$Screen/DungeonCard/RewardNameLabel,
	]
	if _stage_footer_label != null:
		labels.append(_stage_footer_label)
	for row in _stage_row_nodes():
		var stage_title_label := row.get_node_or_null("StageTitleLabel")
		var stage_number_label := row.get_node_or_null("StageNumberLabel")
		var stamina_label := row.get_node_or_null("StaminaValueLabel")
		var attack_label := row.get_node_or_null("AttackButton/Label")
		if stage_title_label != null:
			labels.append(stage_title_label)
		if stage_number_label != null:
			labels.append(stage_number_label)
		if stamina_label != null:
			labels.append(stamina_label)
		if attack_label != null:
			labels.append(attack_label)
	return labels


func _game_state() -> Node:
	return get_node_or_null("/root/GameState")


func _on_quest_progress_changed() -> void:
	if not is_inside_tree():
		return
	_apply_content()


func _ensure_story_popup() -> void:
	if not QuestStoryCatalogScript.story_popups_enabled():
		return
	if _story_popup != null or STORY_POPUP_SCENE == null:
		return
	_story_popup = STORY_POPUP_SCENE.instantiate() as Control
	if _story_popup == null:
		return
	_story_popup.name = "QuestStoryPopupRuntime"
	$Screen.add_child(_story_popup)
	_story_popup.move_to_front()
	if _story_popup.has_signal("confirmed") and not _story_popup.is_connected("confirmed", Callable(self, "_on_story_popup_confirmed")):
		_story_popup.connect("confirmed", Callable(self, "_on_story_popup_confirmed"))
	if _story_popup.has_signal("cancelled") and not _story_popup.is_connected("cancelled", Callable(self, "_on_story_popup_cancelled")):
		_story_popup.connect("cancelled", Callable(self, "_on_story_popup_cancelled"))


func _on_story_popup_confirmed(event_id: String) -> void:
	if _pending_story_stage_payload.is_empty():
		return
	_mark_story_event_seen(event_id)
	var payload := _pending_story_stage_payload.duplicate(true)
	_pending_story_stage_payload.clear()
	_emit_battle_for_stage(payload)


func _on_story_popup_cancelled(_event_id: String) -> void:
	_pending_story_stage_payload.clear()


func _has_seen_story_event(event_id: String) -> bool:
	var state := _game_state()
	if state == null or not state.has_method("has_seen_quest_story_event"):
		return false
	return _safe_bool(state.has_seen_quest_story_event(event_id))


func _mark_story_event_seen(event_id: String) -> void:
	var state := _game_state()
	if state == null or event_id == "" or not state.has_method("mark_quest_story_event_seen"):
		return
	state.mark_quest_story_event_seen(event_id)


