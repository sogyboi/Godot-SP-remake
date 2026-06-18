extends Control

const VIEW_SIZE := Vector2(640.0, 1136.0)
const DESIGN_SIZE := Vector2(320.0, 568.0)
const DISPLAY_FONT := preload("res://ref/assets/russia.ttf")
const MAIN_BG := preload("res://ref/assets/main_bg.jpg")
const HELLBOSS_ATLAS := preload("res://ref/assets/medium/hellboss.png")
const HELLGATE_ATLAS := preload("res://ref/assets/medium/hellgate.png")
const BOSSRAID_ATLAS := preload("res://ref/assets/medium/bossraid.png")
const BOSSCLEAR_ATLAS := preload("res://ref/assets/medium/bossclear.png")
const COMMON_ATLAS := preload("res://ref/assets/medium/common.png")
const UNIT_ATLAS := preload("res://ref/assets/medium/unit.png")
const LOCALLABEL_ATLAS := preload("res://ref/assets/medium/locallabel_en.png")

const HELLBOSS_FRAMES_PATH := "res://ref/assets/medium/hellboss_parsed.json"
const HELLGATE_FRAMES_PATH := "res://ref/assets/medium/hellgate_parsed.json"
const BOSSRAID_FRAMES_PATH := "res://ref/assets/medium/bossraid_parsed.json"
const BOSSCLEAR_FRAMES_PATH := "res://ref/assets/medium/bossclear_parsed.json"
const COMMON_FRAMES_PATH := "res://ref/assets/medium/common_parsed.json"
const UNIT_FRAMES_PATH := "res://ref/assets/medium/unit_parsed.json"
const LOCALLABEL_FRAMES_PATH := "res://ref/assets/medium/locallabel_en_parsed.json"

const SCENE_PATH := "res://scenes/WorldBossRaidReconstructionScene.tscn"
const BATTLE_SCENE_PATH := "res://scenes/battlescene.tscn"

const MODE_ORDER := ["worldboss", "raid", "bossraid"]
const IDA_ENDPOINTS := {
	"worldboss": [
		"/tmxhswmm11/tmxhsworldboss/worldboss_getlist",
		"/tmxhswmm11/tmxhsworldboss/worldboss_attack",
		"/tmxhswmm11/tmxhsworldboss/worldboss_attack_end",
		"/tmxhswmm11/tmxhsworldboss/worldboss_turnover",
		"/tmxhswmm11/tmxhsworldboss/worldboss_gettoprank",
		"/tmxhswmm11/tmxhsworldboss/worldboss_getmyrank",
		"/tmxhswmm11/tmxhsworldboss/worldboss_getresult",
		"/tmxhswmm11/tmxhsworldboss/worldboss_getrewardlist",
		"/tmxhswmm11/tmxhsworldboss/worldboss_buy_timeattack",
	],
	"raid": [
		"/tmxhswmm11/tmxhsbattle/raid_chargehellgaugebyheart",
		"/tmxhswmm11/tmxhsraid/raid_getlist",
		"/tmxhswmm11/tmxhsraid/raid_firstattack",
		"/tmxhswmm11/tmxhsraid/raid_firstattackend",
		"/tmxhswmm11/tmxhsraid/raid_attack",
		"/tmxhswmm11/tmxhsraid/raid_turnover",
		"/tmxhswmm11/tmxhsraid/raid_getresultlist",
		"/tmxhswmm11/tmxhsraid/raid_getrewardlist",
	],
	"bossraid": [
		"TCG::SceneBossRaid::onEnter -> HttpRequest::Friends::getList",
		"TCG::SceneBossRaid::showFriendList",
		"TCG::SceneBossRaid::cbSelectFriend",
		"TCG::SceneBossRaid::cbGoRaid -> HttpRequest::QuestNew::attack",
		"/tmxhswmm11/tmxhsquest/questNew_attack",
		"TCG::SceneBossRaid::ncbGoRaid",
	],
}

const IDA_MODELS := {
	"worldboss": [
		"WorldBossListModel::parse",
		"WorldBossListNodeModel::parse",
		"WorldBossResult::parse",
		"WorldBossRewardNodeModel::parse",
		"WorldBossDamageInfoModel::parse",
		"WorldBossAttackPlus::parse",
		"worldbossOption::parse",
		"WorldbossCountReward::parse",
	],
	"raid": [
		"RaidListModel::parse",
		"RaidListGameModel::parse",
		"RaidListNodeModel::parse",
		"RaidListResultModel::parse",
		"RaidRewardNodeModel::parse",
		"RaidDamageInfoModel::parse",
	],
	"bossraid": [
		"BattleInfoModel::parse",
		"Battle_BattleInfoModel::parse",
		"Friend list payload from HttpRequest::Friends::getList",
	],
}

const SERVER_TRUTH_NOTE := "IDA proves the client screens, request endpoints, and payload field names. Exact live boss rotations, rewards, rank rows, and raid keys are server payloads, so this scene uses editable fixtures."
const IDA_GAME_MODES := {
	"worldboss": 3,
	"raid": 1,
	"bossraid": 7,
}

const MODE_STATE_LABELS := {
	16: "ACTIVE_PIPE",
	17: "WB/RAID_ACTIVE",
	23: "ENEMY_DEAD",
	31: "WIN_ATTACK_END",
	32: "DEFEAT_TIMEOUT",
	33: "BOSS_ATTACK",
}

const MODE_FIXTURES := {
	"worldboss": {
		"title": "WORLD BOSS",
		"native_title": "WORLDBOSS",
		"status": "APPEAR",
		"boss_id": 100,
		"boss_name": "Ancient World Boss",
		"boss_level": 99,
		"boss_grade": "SPECIAL",
		"hp": 741250,
		"max_hp": 1000000,
		"damage": 184320,
		"block": 351,
		"rank": 42,
		"join_players": 8124,
		"count_reward": "7/10",
		"boss_bg_frame_set": "hellboss",
		"boss_bg_frame": "hell_boss_bg.png",
		"illustration": "res://ref/sprites/hell_boss_ill_100.png",
		"thumbnail": "res://ref/sprites/hellboss_thum_100.png",
		"battle_unit": "res://ref/sprites/hellboss_unit_100.png",
		"battle_hp": 45000,
		"battle_damage": 780,
		"battle_mode_tag": "world_boss",
		"special_badge": true,
		"flow": "getList -> attack -> attackEnd -> turnOver -> getResult/reward/ranking",
	},
	"raid": {
		"title": "RAID",
		"native_title": "RAID",
		"status": "OPEN",
		"boss_id": 6,
		"boss_name": "Infernal Raid Boss",
		"boss_level": 64,
		"boss_grade": "GRADE 3",
		"hp": 128300,
		"max_hp": 180000,
		"damage": 61420,
		"block": 129,
		"rank": 8,
		"join_players": 18,
		"count_reward": "raidKey active",
		"boss_bg_frame_set": "hellgate",
		"boss_bg_frame": "hell_monster_bg.png",
		"illustration": "res://ref/sprites/boss_ill_006.png",
		"thumbnail": "res://ref/sprites/boss_thum_006.png",
		"battle_unit": "res://ref/sprites/boss_006.png",
		"battle_hp": 26000,
		"battle_damage": 520,
		"battle_mode_tag": "raid",
		"special_badge": false,
		"flow": "getList -> firstAttack -> firstAttackEnd -> attack -> turnOver -> result/reward",
	},
	"bossraid": {
		"title": "BOSS RAID",
		"native_title": "FRIEND CHAMPION",
		"status": "FRIEND SELECT",
		"boss_id": 6,
		"boss_name": "Friend Champion Raid",
		"boss_level": 58,
		"boss_grade": "HELPER",
		"hp": 92300,
		"max_hp": 130000,
		"damage": 38400,
		"block": 88,
		"rank": 3,
		"join_players": 4,
		"count_reward": "selected friend + unit",
		"boss_bg_frame_set": "hellboss",
		"boss_bg_frame": "hell_boss_bg.png",
		"illustration": "res://ref/sprites/hell_boss_ill_006.png",
		"thumbnail": "res://ref/sprites/hellboss_thum_006.png",
		"battle_unit": "res://ref/sprites/hellboss_unit_006.png",
		"battle_hp": 22000,
		"battle_damage": 460,
		"battle_mode_tag": "boss_raid",
		"special_badge": false,
		"flow": "friend list -> select friend -> select helper unit -> go raid",
	},
}

@export_enum("worldboss", "raid", "bossraid") var initial_mode := "worldboss"
@export var editable_fixture_hp := true

var _canvas: Control
var _tab_root: Control
var _mode_layer: Control
var _summary_layer: Control
var _current_mode := "worldboss"
var _atlas_images := {}
var _frame_sets := {}
var _texture_cache := {}
var _blank_texture: Texture2D
var _tab_buttons: Dictionary = {}
var _battle_state: Dictionary = {}
var _battle_labels: Dictionary = {}
var _battle_action_buttons: Dictionary = {}


func _ready() -> void:
	custom_minimum_size = VIEW_SIZE
	size = VIEW_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	_blank_texture = _make_blank_texture()
	_load_frame_sets()
	_current_mode = initial_mode if MODE_FIXTURES.has(initial_mode) else "worldboss"
	_build_scene()
	_render_mode(_current_mode)


func debug_select_mode(mode_id: String) -> void:
	if not MODE_FIXTURES.has(mode_id):
		return
	_render_mode(mode_id)


func debug_current_mode() -> String:
	return _current_mode


func debug_mode_count() -> int:
	return MODE_ORDER.size()


func debug_ida_summary() -> Dictionary:
	return {
		"truth_boundary": SERVER_TRUTH_NOTE,
		"endpoints": IDA_ENDPOINTS.duplicate(true),
		"models": IDA_MODELS.duplicate(true),
		"assets": {
			"bossraid": ["boss_stat_box.png"],
			"bossclear": ["boss_clear_bg.png", "boss_clear_img.png"],
			"hellboss": ["hell_boss_bg.png", "hell_boss_box_back.png", "hell_boss_box_red.png", "hell_boss_box_over.png", "hellbosshpbox0.png", "hellbosshpbox1.png", "boss_clear_mini_bg.png", "boss_clear_mini_img.png", "hellboss_ba_special.png"],
			"hellgate": ["hell_monster_bg.png", "hellgatebox_bottom.png"],
			"unit": ["hp_top0.png", "hp_top1.png"],
		},
	}


func debug_asset_probe() -> Dictionary:
	return {
		"hell_boss_bg": _frame_exists("hellboss", "hell_boss_bg.png"),
		"hell_monster_bg": _frame_exists("hellgate", "hell_monster_bg.png"),
		"boss_stat_box": _frame_exists("bossraid", "boss_stat_box.png"),
		"boss_clear_mini_bg": _frame_exists("hellboss", "boss_clear_mini_bg.png"),
		"hp_top0": _frame_exists("unit", "hp_top0.png"),
		"party_att": _frame_exists("locallabel", "party_att.png"),
	}


func debug_battle_config_for_mode(mode_id: String = "") -> Dictionary:
	var resolved_mode := mode_id if MODE_FIXTURES.has(mode_id) else _current_mode
	return _build_battle_config(resolved_mode)


func debug_battle_state() -> Dictionary:
	return _battle_state.duplicate(true)


func debug_reset_battle_state(mode_id: String = "") -> Dictionary:
	var resolved_mode := mode_id if MODE_FIXTURES.has(mode_id) else _current_mode
	if resolved_mode != _current_mode:
		_render_mode(resolved_mode)
	else:
		_reset_battle_state(resolved_mode)
		_refresh_battle_panel()
	return debug_battle_state()


func debug_simulate_battle_action(action: String) -> Dictionary:
	match action.strip_edges().to_lower():
		"primary", "hit", "match":
			_simulate_primary_action()
		"secondary", "block", "friend", "first":
			_simulate_secondary_action()
		"turn", "turnover", "turn_over", "boss":
			_simulate_turn_action()
		"win":
			_simulate_end_branch("win")
		"timeout", "defeat":
			_simulate_end_branch("timeout")
		"quit":
			_simulate_end_branch("quit")
		"quest_attack":
			_simulate_bossraid_quest_attack()
		_:
			_set_battle_event("Unknown debug battle action: %s" % action)
	_refresh_battle_panel()
	return debug_battle_state()


func launch_selected_battle() -> void:
	var config := _build_battle_config(_current_mode)
	var state := get_node_or_null("/root/GameState")
	if state != null and state.has_method("set_pending_battle_config"):
		state.set_pending_battle_config(config)
	get_tree().change_scene_to_file(BATTLE_SCENE_PATH)


func _build_scene() -> void:
	_canvas = Control.new()
	_canvas.name = "Canvas"
	_canvas.size = VIEW_SIZE
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)

	var bg := TextureRect.new()
	bg.name = "MainBackground"
	bg.texture = MAIN_BG
	bg.position = Vector2.ZERO
	bg.size = VIEW_SIZE
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.modulate = Color(0.16, 0.12, 0.11, 1.0)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(bg)

	var shade := ColorRect.new()
	shade.name = "RaidBackdropTint"
	shade.position = Vector2.ZERO
	shade.size = VIEW_SIZE
	shade.color = Color(0.02, 0.012, 0.012, 0.7)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(shade)

	var header := _add_frame_centered(_canvas, "hellgate", "hellgatebox_bottom.png", Vector2(320.0, 88.0), "NativeHeaderBackplate")
	header.modulate = Color(1.0, 0.96, 0.86, 0.95)
	_add_label(header, "WORLDBOSS / RAID", Vector2(0.0, 10.0), header.size, 30, Color(1.0, 0.82, 0.36), HORIZONTAL_ALIGNMENT_CENTER, "HeaderTitle")

	_tab_root = Control.new()
	_tab_root.name = "ModeTabs"
	_tab_root.position = Vector2(20.0, 164.0)
	_tab_root.size = Vector2(600.0, 54.0)
	_canvas.add_child(_tab_root)
	_build_tabs()

	_mode_layer = Control.new()
	_mode_layer.name = "ModeLayer"
	_mode_layer.position = Vector2.ZERO
	_mode_layer.size = VIEW_SIZE
	_mode_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_mode_layer)

	_summary_layer = Control.new()
	_summary_layer.name = "SummaryLayer"
	_summary_layer.position = Vector2(24.0, 880.0)
	_summary_layer.size = Vector2(592.0, 230.0)
	_canvas.add_child(_summary_layer)
	_build_summary_shell()


func _build_tabs() -> void:
	var tab_width := 190.0
	for index in range(MODE_ORDER.size()):
		var mode_id := str(MODE_ORDER[index])
		var button := Button.new()
		button.name = "Tab%s" % str(mode_id).capitalize()
		button.position = Vector2(index * (tab_width + 8.0), 0.0)
		button.size = Vector2(tab_width, 52.0)
		button.text = str(MODE_FIXTURES[mode_id]["title"])
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_override("font", DISPLAY_FONT)
		button.add_theme_font_size_override("font_size", 18)
		button.pressed.connect(_render_mode.bind(mode_id))
		_tab_root.add_child(button)
		_tab_buttons[mode_id] = button


func _build_summary_shell() -> void:
	var panel := _plain_panel("IDAEvidencePanel", Vector2.ZERO, _summary_layer.size, Color(0.032, 0.024, 0.02, 0.92), Color(0.72, 0.36, 0.12, 0.95), 2.0, 8.0)
	_summary_layer.add_child(panel)
	_add_label(_summary_layer, "IDA RECOVERY SUMMARY", Vector2(18.0, 12.0), Vector2(556.0, 28.0), 20, Color(1.0, 0.75, 0.24), HORIZONTAL_ALIGNMENT_CENTER, "SummaryTitle")


func _render_mode(mode_id: String) -> void:
	if not MODE_FIXTURES.has(mode_id):
		return
	_current_mode = mode_id
	_clear_children(_mode_layer)
	_clear_children_but(_summary_layer, ["IDAEvidencePanel", "SummaryTitle"])
	_refresh_tab_styles()

	var fixture: Dictionary = MODE_FIXTURES[mode_id]
	var hero_center := _cocos_to_screen(Vector2(160.0, DESIGN_SIZE.y * 0.5 + 120.0))
	var hero := _add_frame_centered(_mode_layer, str(fixture["boss_bg_frame_set"]), str(fixture["boss_bg_frame"]), hero_center, "NativeWorldBossHero")
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_texture_path(hero, str(fixture["illustration"]), Vector2(6.0, 8.0), Vector2(hero.size.x - 12.0, hero.size.y - 14.0), "BossIllustration", TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	if bool(fixture.get("special_badge", false)):
		_add_frame_centered(hero, "hellboss", "hellboss_ba_special.png", Vector2(hero.size.x - 66.0, 60.0), "SpecialBadge")

	var title_label := _add_label(_mode_layer, str(fixture["native_title"]), Vector2(48.0, 230.0), Vector2(544.0, 30.0), 28, Color(1.0, 0.83, 0.34), HORIZONTAL_ALIGNMENT_CENTER, "NativeModeTitle")
	title_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.75))
	title_label.add_theme_constant_override("shadow_offset_x", 2)
	title_label.add_theme_constant_override("shadow_offset_y", 2)

	_add_boss_meta_panel(fixture)
	_add_native_stats_panel(fixture)
	_reset_battle_state(mode_id)
	_add_battle_framework_panel(fixture)
	_add_action_buttons(fixture)
	_refresh_summary(mode_id)
	_refresh_battle_panel()


func _add_boss_meta_panel(fixture: Dictionary) -> void:
	var meta := _plain_panel("BossMetaPanel", Vector2(32.0, 466.0), Vector2(576.0, 112.0), Color(0.048, 0.032, 0.026, 0.94), Color(0.6, 0.23, 0.08, 0.95), 2.0, 6.0)
	meta.clip_contents = true
	_mode_layer.add_child(meta)
	_add_texture_path(meta, str(fixture["thumbnail"]), Vector2(12.0, 12.0), Vector2(86.0, 86.0), "BossThumbnail", TextureRect.STRETCH_KEEP_ASPECT)
	_add_label(meta, "%s  LV.%d" % [str(fixture["boss_name"]), int(fixture["boss_level"])], Vector2(110.0, 8.0), Vector2(440.0, 26.0), 22, Color(1.0, 0.92, 0.72), HORIZONTAL_ALIGNMENT_LEFT, "BossName")
	_add_label(meta, "%s  |  %s" % [str(fixture["boss_grade"]), str(fixture["status"])], Vector2(110.0, 34.0), Vector2(440.0, 22.0), 16, Color(0.96, 0.64, 0.24), HORIZONTAL_ALIGNMENT_LEFT, "BossStatus")

	var hp_back := _add_frame(meta, "hellboss", "hell_boss_box_back.png", Vector2(112.0, 70.0), "HellBossHpBack")
	hp_back.size = Vector2(428.0, 20.0)
	var ratio := clampf(float(fixture["hp"]) / maxf(float(fixture["max_hp"]), 1.0), 0.0, 1.0)
	var hp_red := _add_frame(meta, "hellboss", "hell_boss_box_red.png", Vector2(116.0, 73.0), "HellBossHpRed")
	hp_red.size = Vector2(420.0 * ratio, 12.0)
	var hp_over := _add_frame(meta, "hellboss", "hell_boss_box_over.png", Vector2(116.0 + 420.0 * ratio - 5.0, 67.0), "HellBossHpCap")
	hp_over.size = Vector2(7.0, 20.0)
	_add_label(meta, "%s / %s" % [_comma_int(int(fixture["hp"])), _comma_int(int(fixture["max_hp"]))], Vector2(112.0, 86.0), Vector2(428.0, 20.0), 14, Color(1.0, 0.94, 0.84), HORIZONTAL_ALIGNMENT_CENTER, "BossHpText")


func _add_native_stats_panel(fixture: Dictionary) -> void:
	var panel_y := 596.0
	_add_frame_centered(_mode_layer, "hellboss", "ui_rl.png", Vector2(320.0, panel_y), "StatsDividerTop")
	_add_frame_centered(_mode_layer, "hellboss", "ui_rl.png", Vector2(320.0, panel_y + 92.0), "StatsDividerBottom")
	_add_label(_mode_layer, "DAMAGE", Vector2(48.0, panel_y - 15.0), Vector2(170.0, 22.0), 16, Color(0.93, 0.84, 0.64), HORIZONTAL_ALIGNMENT_LEFT, "DamageCaption")
	_add_label(_mode_layer, _comma_int(int(fixture["damage"])), Vector2(238.0, panel_y - 15.0), Vector2(160.0, 22.0), 16, Color(1.0, 0.94, 0.82), HORIZONTAL_ALIGNMENT_RIGHT, "DamageValue")
	_add_label(_mode_layer, "BLOCK", Vector2(420.0, panel_y - 15.0), Vector2(92.0, 22.0), 16, Color(0.93, 0.84, 0.64), HORIZONTAL_ALIGNMENT_LEFT, "BlockCaption")
	_add_label(_mode_layer, _comma_int(int(fixture["block"])), Vector2(510.0, panel_y - 15.0), Vector2(80.0, 22.0), 16, Color(1.0, 0.94, 0.82), HORIZONTAL_ALIGNMENT_RIGHT, "BlockValue")
	_add_label(_mode_layer, "JOIN PLAYERS", Vector2(48.0, panel_y + 25.0), Vector2(170.0, 22.0), 16, Color(0.93, 0.84, 0.64), HORIZONTAL_ALIGNMENT_LEFT, "JoinCaption")
	_add_label(_mode_layer, _comma_int(int(fixture["join_players"])), Vector2(238.0, panel_y + 25.0), Vector2(160.0, 22.0), 16, Color(1.0, 0.94, 0.82), HORIZONTAL_ALIGNMENT_RIGHT, "JoinValue")
	_add_label(_mode_layer, "RANK", Vector2(420.0, panel_y + 25.0), Vector2(92.0, 22.0), 16, Color(0.93, 0.84, 0.64), HORIZONTAL_ALIGNMENT_LEFT, "RankCaption")
	_add_label(_mode_layer, "#%d" % int(fixture["rank"]), Vector2(510.0, panel_y + 25.0), Vector2(80.0, 22.0), 16, Color(1.0, 0.94, 0.82), HORIZONTAL_ALIGNMENT_RIGHT, "RankValue")
	_add_label(_mode_layer, str(fixture["flow"]), Vector2(42.0, panel_y + 66.0), Vector2(556.0, 24.0), 14, Color(0.9, 0.74, 0.5), HORIZONTAL_ALIGNMENT_CENTER, "NativeFlowLabel")


func _add_battle_framework_panel(_fixture: Dictionary) -> void:
	_battle_labels.clear()
	var panel := _native_box("BattleFrameworkPanel", Vector2(23.0, 708.0), Vector2(594.0, 104.0), "hellbossbox_1.png")
	_mode_layer.add_child(panel)
	if _current_mode == "bossraid":
		var stat_box := _add_frame(panel, "bossraid", "boss_stat_box.png", Vector2(398.0, 6.0), "BossStatBox")
		stat_box.size = Vector2(176.0, 92.0)
		stat_box.modulate = Color(1.0, 1.0, 1.0, 0.34)
		var attack_label := _add_frame(panel, "locallabel", "party_att.png", Vector2(428.0, 24.0), "PartyAttackLabel")
		attack_label.size *= 0.7
		var hp_label := _add_frame(panel, "locallabel", "party_hp.png", Vector2(430.0, 56.0), "PartyHpLabel")
		hp_label.size *= 0.7
	_battle_labels["mode"] = _add_label(panel, "", Vector2(24.0, 8.0), Vector2(540.0, 20.0), 15, Color(1.0, 0.82, 0.34), HORIZONTAL_ALIGNMENT_LEFT, "BattleModeLine")
	_battle_labels["hp"] = _add_label(panel, "", Vector2(24.0, 29.0), Vector2(540.0, 20.0), 15, Color(1.0, 0.94, 0.78), HORIZONTAL_ALIGNMENT_LEFT, "BattleHpLine")
	_battle_labels["counter"] = _add_label(panel, "", Vector2(24.0, 50.0), Vector2(540.0, 20.0), 14, Color(0.94, 0.86, 0.7), HORIZONTAL_ALIGNMENT_LEFT, "BattleCounterLine")
	_battle_labels["submit"] = _add_label(panel, "", Vector2(24.0, 70.0), Vector2(540.0, 18.0), 12, Color(0.95, 0.66, 0.34), HORIZONTAL_ALIGNMENT_LEFT, "BattleSubmitLine")
	_battle_labels["event"] = _add_label(panel, "", Vector2(24.0, 86.0), Vector2(540.0, 16.0), 11, Color(0.82, 0.76, 0.66), HORIZONTAL_ALIGNMENT_LEFT, "BattleEventLine")


func _add_worldboss_details(fixture: Dictionary) -> void:
	var panel := _native_box("WorldBossDetailBox", Vector2(23.0, 708.0), Vector2(594.0, 104.0), "hellbossbox_1.png")
	_mode_layer.add_child(panel)
	_add_frame(panel, "hellboss", "hellmon_free.png", Vector2(18.0, 10.0), "FreeAttackIcon").size = Vector2(74.0, 63.0)
	_add_label(panel, "FREE ATTACK", Vector2(100.0, 14.0), Vector2(180.0, 24.0), 18, Color(1.0, 0.86, 0.45), HORIZONTAL_ALIGNMENT_LEFT, "FreeAttackLabel")
	_add_label(panel, "AttackPlus.parse: gem, attack, wine, w_attack, registered", Vector2(100.0, 42.0), Vector2(450.0, 22.0), 13, Color(0.94, 0.86, 0.72), HORIZONTAL_ALIGNMENT_LEFT, "AttackPlusKeys")
	_add_label(panel, "Counting reward %s" % str(fixture["count_reward"]), Vector2(100.0, 66.0), Vector2(450.0, 22.0), 15, Color(0.95, 0.62, 0.24), HORIZONTAL_ALIGNMENT_LEFT, "CountingReward")


func _add_raid_details(_fixture: Dictionary) -> void:
	var panel := _native_box("RaidDetailBox", Vector2(23.0, 708.0), Vector2(594.0, 104.0), "hellbossbox_1.png")
	_mode_layer.add_child(panel)
	var rows := [
		["raidKey", "sample_raid_key_006"],
		["lastSeq", "12"],
		["turn / weak / stamina", "3 / fire / 5"],
	]
	for index in range(rows.size()):
		var row: Array = rows[index]
		_add_label(panel, str(row[0]), Vector2(28.0, 16.0 + index * 30.0), Vector2(175.0, 24.0), 16, Color(0.96, 0.75, 0.36), HORIZONTAL_ALIGNMENT_LEFT, "RaidKey%d" % index)
		_add_label(panel, str(row[1]), Vector2(220.0, 16.0 + index * 30.0), Vector2(330.0, 24.0), 16, Color(0.98, 0.92, 0.78), HORIZONTAL_ALIGNMENT_LEFT, "RaidValue%d" % index)


func _add_bossraid_details(_fixture: Dictionary) -> void:
	var panel := Control.new()
	panel.name = "BossRaidFriendList"
	panel.position = Vector2(24.0, 700.0)
	panel.size = Vector2(592.0, 116.0)
	_mode_layer.add_child(panel)
	var stat_box := _add_frame(panel, "bossraid", "boss_stat_box.png", Vector2(0.0, 0.0), "BossStatBox")
	stat_box.size = panel.size
	_add_frame(panel, "locallabel", "party_att.png", Vector2(138.0, 22.0), "PartyAttackLabel")
	_add_frame(panel, "locallabel", "party_hp.png", Vector2(420.0, 22.0), "PartyHpLabel")
	var friends := [
		["Aeris", "Warrior", "2,840", "7,900"],
		["Mira", "Magician", "2,410", "6,620"],
		["Jun", "Thief", "2,120", "5,880"],
	]
	for index in range(friends.size()):
		var friend: Array = friends[index]
		var y := 44.0 + index * 24.0
		_add_label(panel, "%s  %s" % [str(friend[0]), str(friend[1])], Vector2(30.0, y), Vector2(210.0, 22.0), 15, Color(1.0, 0.91, 0.74), HORIZONTAL_ALIGNMENT_LEFT, "FriendName%d" % index)
		_add_label(panel, str(friend[2]), Vector2(260.0, y), Vector2(110.0, 22.0), 15, Color(1.0, 0.82, 0.42), HORIZONTAL_ALIGNMENT_RIGHT, "FriendAttack%d" % index)
		_add_label(panel, str(friend[3]), Vector2(424.0, y), Vector2(110.0, 22.0), 15, Color(0.9, 1.0, 0.72), HORIZONTAL_ALIGNMENT_RIGHT, "FriendHp%d" % index)


func _add_action_buttons(_fixture: Dictionary) -> void:
	_battle_action_buttons.clear()
	var labels := _action_labels_for_mode(_current_mode)
	var button_width := 112.0
	var gap := 8.0
	var x := 20.0
	var start_button := _gold_button("StartBattleButton", Vector2(x, 824.0), Vector2(button_width, 42.0), "BATTLE")
	start_button.pressed.connect(launch_selected_battle)
	_mode_layer.add_child(start_button)
	_battle_action_buttons["battle"] = start_button
	var primary_button := _gold_button("PrimaryBattleActionButton", Vector2(x + (button_width + gap), 824.0), Vector2(button_width, 42.0), str(labels.get("primary", "HIT")))
	primary_button.pressed.connect(_on_battle_primary_pressed)
	_mode_layer.add_child(primary_button)
	_battle_action_buttons["primary"] = primary_button
	var secondary_button := _gold_button("SecondaryBattleActionButton", Vector2(x + (button_width + gap) * 2.0, 824.0), Vector2(button_width, 42.0), str(labels.get("secondary", "BLOCK")))
	secondary_button.pressed.connect(_on_battle_secondary_pressed)
	_mode_layer.add_child(secondary_button)
	_battle_action_buttons["secondary"] = secondary_button
	var turn_button := _gold_button("TurnOverBattleActionButton", Vector2(x + (button_width + gap) * 3.0, 824.0), Vector2(button_width, 42.0), str(labels.get("turn", "TURN")))
	turn_button.pressed.connect(_on_battle_turn_pressed)
	_mode_layer.add_child(turn_button)
	_battle_action_buttons["turn"] = turn_button
	var end_button := _gold_button("EndBattleActionButton", Vector2(x + (button_width + gap) * 4.0, 824.0), Vector2(button_width, 42.0), str(labels.get("end", "END")))
	end_button.pressed.connect(_on_battle_end_pressed)
	_mode_layer.add_child(end_button)
	_battle_action_buttons["end"] = end_button


func _action_labels_for_mode(mode_id: String) -> Dictionary:
	match mode_id:
		"worldboss":
			return {"primary": "HIT", "secondary": "BLOCK", "turn": "TURN", "end": "END"}
		"raid":
			return {"primary": "HIT", "secondary": "FIRST", "turn": "TURN", "end": "QUIT"}
		"bossraid":
			return {"primary": "MATCH", "secondary": "FRIEND", "turn": "BOSS", "end": "END"}
	return {"primary": "HIT", "secondary": "BLOCK", "turn": "TURN", "end": "END"}


func _on_battle_primary_pressed() -> void:
	_simulate_primary_action()
	_refresh_battle_panel()


func _on_battle_secondary_pressed() -> void:
	_simulate_secondary_action()
	_refresh_battle_panel()


func _on_battle_turn_pressed() -> void:
	_simulate_turn_action()
	_refresh_battle_panel()


func _on_battle_end_pressed() -> void:
	var hp := int(_battle_state.get("boss_hp", 0))
	if _current_mode == "raid":
		_simulate_end_branch("win" if hp <= 0 else "quit")
	else:
		_simulate_end_branch("win" if hp <= 0 else "timeout")
	_refresh_battle_panel()


func _refresh_summary(mode_id: String) -> void:
	var endpoints: Array = IDA_ENDPOINTS.get(mode_id, [])
	var models: Array = IDA_MODELS.get(mode_id, [])
	_add_label(_summary_layer, "Native request / callback flow", Vector2(24.0, 46.0), Vector2(250.0, 24.0), 16, Color(1.0, 0.8, 0.34), HORIZONTAL_ALIGNMENT_LEFT, "EndpointHeader")
	_add_label(_summary_layer, "Payload models / parse fields", Vector2(318.0, 46.0), Vector2(250.0, 24.0), 16, Color(1.0, 0.8, 0.34), HORIZONTAL_ALIGNMENT_LEFT, "ModelHeader")
	for index in range(mini(endpoints.size(), 6)):
		_add_label(_summary_layer, str(endpoints[index]), Vector2(24.0, 74.0 + index * 22.0), Vector2(270.0, 20.0), 11, Color(0.92, 0.86, 0.74), HORIZONTAL_ALIGNMENT_LEFT, "Endpoint%d" % index)
	for index in range(mini(models.size(), 6)):
		_add_label(_summary_layer, str(models[index]), Vector2(318.0, 74.0 + index * 22.0), Vector2(250.0, 20.0), 12, Color(0.92, 0.86, 0.74), HORIZONTAL_ALIGNMENT_LEFT, "Model%d" % index)
	_add_label(_summary_layer, "Server authoritative: live boss list, raid keys, rotations, ranking rows, exact reward table.", Vector2(24.0, 202.0), Vector2(544.0, 20.0), 12, Color(1.0, 0.58, 0.34), HORIZONTAL_ALIGNMENT_CENTER, "ServerBoundary")


func _reset_battle_state(mode_id: String) -> void:
	var fixture: Dictionary = MODE_FIXTURES.get(mode_id, {})
	var boss_hp := int(fixture.get("battle_hp", fixture.get("hp", 1)))
	_battle_state = {
		"mode": mode_id,
		"game_mode": int(IDA_GAME_MODES.get(mode_id, 0)),
		"state_code": 16,
		"phase": "attack" if mode_id != "bossraid" else "friend_select",
		"boss_hp": boss_hp,
		"boss_max_hp": boss_hp,
		"party_hp": 9000,
		"party_max_hp": 9000,
		"pending_damage": 0,
		"pending_block": 0,
		"visible_damage": 0,
		"visible_block": 0,
		"submitted_total_damage": 0,
		"submitted_total_block": 0,
		"damage_score": int(fixture.get("damage", 0)),
		"block_score": int(fixture.get("block", 0)),
		"damage_rank": int(fixture.get("rank", 0)),
		"block_rank": int(fixture.get("rank", 0)) + 7,
		"seq": 41 if mode_id == "worldboss" else 12,
		"turn": 0,
		"raid_first_attack": mode_id == "raid",
		"raid_key": "sample_raid_key_%03d" % int(fixture.get("boss_id", 0)),
		"friend_code": "fr_aeris_001",
		"friend_dialog_visible": false,
		"friend_point_reward": 0,
		"match_count": 6,
		"battle_gauge": 3,
		"hell_gauge": 2,
		"result_mode": -1,
		"last_endpoint": "",
		"last_payload": {},
		"damage_log": [],
		"event_log": [],
		"event": "",
	}
	match mode_id:
		"worldboss":
			_set_battle_event("ScenePuzzle gameMode=3 copied WorldBossResult and reset +4/+8.")
		"raid":
			_set_battle_event("ScenePuzzle gameMode=1 waiting on raid firstAttack/attack payload.")
		"bossraid":
			_set_battle_event("SceneBossRaid friend select; cbGoRaid will use QuestNew::attack + frCode.")


func _refresh_battle_panel() -> void:
	if _battle_state.is_empty() or _battle_labels.is_empty():
		return
	var mode_id := str(_battle_state.get("mode", _current_mode))
	var state_code := int(_battle_state.get("state_code", 0))
	var state_label := str(MODE_STATE_LABELS.get(state_code, "STATE_%d" % state_code))
	_set_battle_label("mode", "ScenePuzzle gameMode %d | %s | seq %d | phase %s" % [
		int(_battle_state.get("game_mode", 0)),
		state_label,
		int(_battle_state.get("seq", 0)),
		str(_battle_state.get("phase", "")),
	])
	_set_battle_label("hp", "Boss HP %s / %s    Party HP %s / %s" % [
		_comma_int(int(_battle_state.get("boss_hp", 0))),
		_comma_int(int(_battle_state.get("boss_max_hp", 0))),
		_comma_int(int(_battle_state.get("party_hp", 0))),
		_comma_int(int(_battle_state.get("party_max_hp", 0))),
	])
	match mode_id:
		"worldboss":
			_set_battle_label("counter", "WorldBossResult +8 damage %s | +4 blocks %s | pending %s dmg / %s blocks" % [
				_comma_int(int(_battle_state.get("visible_damage", 0))),
				_comma_int(int(_battle_state.get("visible_block", 0))),
				_comma_int(int(_battle_state.get("pending_damage", 0))),
				_comma_int(int(_battle_state.get("pending_block", 0))),
			])
		"raid":
			_set_battle_label("counter", "raidFirstAttack %s | lastSeq %d | pending damage %s | damageList rows %d" % [
				str(_battle_state.get("raid_first_attack", false)),
				int(_battle_state.get("seq", 0)),
				_comma_int(int(_battle_state.get("pending_damage", 0))),
				(_battle_state.get("damage_log", []) as Array).size(),
			])
		"bossraid":
			_set_battle_label("counter", "friend %s | match count %d | FP +%d | mode-7 boss objective" % [
				str(_battle_state.get("friend_code", "")),
				int(_battle_state.get("match_count", 0)),
				int(_battle_state.get("friend_point_reward", 0)),
			])
	_set_battle_label("submit", _format_last_submit())
	_set_battle_label("event", str(_battle_state.get("event", "")))
	_refresh_action_button_labels()


func _set_battle_label(key: String, text: String) -> void:
	var label: Variant = _battle_labels.get(key)
	if label is Label:
		(label as Label).text = text


func _format_last_submit() -> String:
	var endpoint := str(_battle_state.get("last_endpoint", ""))
	if endpoint == "":
		return "No native endpoint submitted yet."
	var payload_variant: Variant = _battle_state.get("last_payload", {})
	var payload_text := ""
	if payload_variant is Dictionary:
		var payload: Dictionary = payload_variant as Dictionary
		var pieces: Array[String] = []
		for key: Variant in payload.keys():
			pieces.append("%s=%s" % [str(key), str(payload[key])])
		payload_text = "  " + ", ".join(pieces) if not pieces.is_empty() else ""
	return "%s%s" % [endpoint, payload_text]


func _refresh_action_button_labels() -> void:
	var labels := _action_labels_for_mode(_current_mode)
	for key in ["primary", "secondary", "turn"]:
		var button: Variant = _battle_action_buttons.get(key)
		if button is Button:
			(button as Button).text = str(labels.get(key, (button as Button).text))
	var end_button: Variant = _battle_action_buttons.get("end")
	if end_button is Button:
		if _current_mode == "raid":
			(end_button as Button).text = "WIN" if int(_battle_state.get("boss_hp", 0)) <= 0 else "QUIT"
		else:
			(end_button as Button).text = "WIN" if int(_battle_state.get("boss_hp", 0)) <= 0 else "END"


func _simulate_primary_action() -> void:
	match _current_mode:
		"worldboss":
			_simulate_worldboss_hit()
		"raid":
			_simulate_raid_hit()
		"bossraid":
			_simulate_bossraid_match()


func _simulate_secondary_action() -> void:
	match _current_mode:
		"worldboss":
			_simulate_worldboss_blocks()
		"raid":
			_simulate_raid_first_attack()
		"bossraid":
			_simulate_bossraid_friend_dialog()


func _simulate_turn_action() -> void:
	match _current_mode:
		"worldboss":
			_simulate_worldboss_turn_over()
		"raid":
			_simulate_raid_turn_over()
		"bossraid":
			_simulate_bossraid_attack_demon()


func _simulate_worldboss_hit() -> void:
	var fixture: Dictionary = MODE_FIXTURES.get("worldboss", {})
	var base_damage := int(fixture.get("battle_damage", 1))
	var special_time_multiplier := 2
	var damage := base_damage * special_time_multiplier
	_battle_state["boss_hp"] = maxi(int(_battle_state.get("boss_hp", 0)) - damage, 0)
	_battle_state["pending_damage"] = int(_battle_state.get("pending_damage", 0)) + damage
	_battle_state["visible_damage"] = int(_battle_state.get("visible_damage", 0)) + damage
	_battle_state["state_code"] = 23 if int(_battle_state.get("boss_hp", 0)) <= 0 else 17
	_set_battle_event("Unit::calcDamage -> hellGateDamage and WorldBossResult+8 += %s." % _comma_int(damage))


func _simulate_worldboss_blocks() -> void:
	var blocks := 7
	_battle_state["pending_block"] = int(_battle_state.get("pending_block", 0)) + blocks
	_battle_state["visible_block"] = int(_battle_state.get("visible_block", 0)) + blocks
	_battle_state["state_code"] = 17
	_set_battle_event("sub_2D8ED2 -> this+3320 and WorldBossResult+4 += %d blocks." % blocks)


func _simulate_worldboss_turn_over() -> void:
	var damage := int(_battle_state.get("pending_damage", 0))
	var blocks := int(_battle_state.get("pending_block", 0))
	_battle_state["damage_score"] = int(_battle_state.get("damage_score", 0)) + damage
	_battle_state["block_score"] = int(_battle_state.get("block_score", 0)) + blocks
	_battle_state["submitted_total_damage"] = int(_battle_state.get("submitted_total_damage", 0)) + damage
	_battle_state["submitted_total_block"] = int(_battle_state.get("submitted_total_block", 0)) + blocks
	_battle_state["pending_damage"] = 0
	_battle_state["pending_block"] = 0
	_battle_state["last_endpoint"] = "/tmxhswmm11/tmxhsworldboss/worldboss_turnover"
	_battle_state["last_payload"] = {
		"xnelakstp_damage": damage,
		"xnelakstp_block": blocks,
		"xnelakstp_damage_score": int(_battle_state.get("damage_score", 0)),
		"xnelakstp_block_score": int(_battle_state.get("block_score", 0)),
		"xnelakstp_seq": int(_battle_state.get("seq", 0)),
	}
	_battle_state["seq"] = int(_battle_state.get("seq", 0)) + 1
	_battle_state["state_code"] = 23 if int(_battle_state.get("boss_hp", 0)) <= 0 else 16
	_set_battle_event("WorldBoss::turnOver callback folded current damage/block into +1013/+1014 totals.")


func _simulate_raid_first_attack() -> void:
	var fixture: Dictionary = MODE_FIXTURES.get("raid", {})
	_battle_state["last_endpoint"] = "/tmxhswmm11/tmxhsraid/raid_firstattack" if bool(_battle_state.get("raid_first_attack", false)) else "/tmxhswmm11/tmxhsraid/raid_attack"
	_battle_state["last_payload"] = {
		"goanftlfgdj_bossId": int(fixture.get("boss_id", 0)),
		"goanftlfgdj_level": int(fixture.get("boss_level", 0)),
		"goanftlfgdj_raidKey": str(_battle_state.get("raid_key", "")),
	}
	_battle_state["battle_gauge"] = mini(int(_battle_state.get("battle_gauge", 0)) + 1, 5)
	_battle_state["hell_gauge"] = mini(int(_battle_state.get("hell_gauge", 0)) + 1, 5)
	_battle_state["state_code"] = 16
	_set_battle_event("raidFirstAttack/raidAttack parsed raidInfo, gauges, timing, and cleared reward lists.")


func _simulate_raid_hit() -> void:
	var fixture: Dictionary = MODE_FIXTURES.get("raid", {})
	var damage := int(fixture.get("battle_damage", 1))
	_battle_state["boss_hp"] = maxi(int(_battle_state.get("boss_hp", 0)) - damage, 0)
	_battle_state["pending_damage"] = int(_battle_state.get("pending_damage", 0)) + damage
	_battle_state["state_code"] = 23 if int(_battle_state.get("boss_hp", 0)) <= 0 else 16
	_set_battle_event("Raid local turn damage += %s; pending for raid_turnover." % _comma_int(damage))


func _simulate_raid_turn_over() -> void:
	var damage := int(_battle_state.get("pending_damage", 0))
	var seq := int(_battle_state.get("seq", 0))
	var damage_log: Array = _battle_state.get("damage_log", [])
	damage_log.append({"seq": seq, "damage": damage, "nick": "YOU"})
	_battle_state["damage_log"] = damage_log
	_battle_state["pending_damage"] = 0
	_battle_state["seq"] = seq + 1
	_battle_state["last_endpoint"] = "/tmxhswmm11/tmxhsraid/raid_turnover"
	_battle_state["last_payload"] = {
		"goanftlfgdj_raidKey": str(_battle_state.get("raid_key", "")),
		"goanftlfgdj_damage": damage,
		"goanftlfgdj_lastSeq": seq,
	}
	_battle_state["battle_gauge"] = mini(int(_battle_state.get("battle_gauge", 0)) + 1, 5)
	_battle_state["state_code"] = 23 if int(_battle_state.get("boss_hp", 0)) <= 0 else 16
	_set_battle_event("raidTurnOver parsed remainHP and RaidDamageListModel; lastSeq advanced.")


func _simulate_bossraid_quest_attack() -> void:
	var fixture: Dictionary = MODE_FIXTURES.get("bossraid", {})
	_battle_state["phase"] = "mode7_battle"
	_battle_state["state_code"] = 16
	_battle_state["last_endpoint"] = "/tmxhswmm11/tmxhsquest/questNew_attack"
	_battle_state["last_payload"] = {
		"goanftlfgdj_world": 3,
		"goanftlfgdj_location": 1,
		"goanftlfgdj_dungeon": 0,
		"goanftlfgdj_stage": 6,
		"goanftlfgdj_stageId": int(fixture.get("boss_id", 0)),
		"goanftlfgdj_frCode": str(_battle_state.get("friend_code", "")),
	}
	_set_battle_event("SceneBossRaid::cbGoRaid submitted QuestNew::attack with frCode.")


func _simulate_bossraid_friend_dialog() -> void:
	_battle_state["friend_dialog_visible"] = true
	_battle_state["friend_point_reward"] = 2
	if str(_battle_state.get("phase", "")) == "friend_select":
		_simulate_bossraid_quest_attack()
	_set_battle_event("friendDialog -> MEET_FRIEND / REQUEST_FRIEND / BYE_FRIEND; goodbye grants FP +2.")


func _simulate_bossraid_match() -> void:
	if str(_battle_state.get("phase", "")) == "friend_select":
		_simulate_bossraid_quest_attack()
	var damage := 1800
	if bool(_battle_state.get("friend_dialog_visible", false)):
		damage += 300
	_battle_state["boss_hp"] = maxi(int(_battle_state.get("boss_hp", 0)) - damage, 0)
	_battle_state["visible_damage"] = int(_battle_state.get("visible_damage", 0)) + damage
	_battle_state["match_count"] = maxi(int(_battle_state.get("match_count", 0)) - 1, 0)
	_battle_state["state_code"] = 23 if int(_battle_state.get("boss_hp", 0)) <= 0 else 16
	_set_battle_event("mode7 matchBlock flew to boss; cbMatchBlock fever_crash animation dealt %s." % _comma_int(damage))


func _simulate_bossraid_attack_demon() -> void:
	var fixture: Dictionary = MODE_FIXTURES.get("bossraid", {})
	var damage := int(fixture.get("battle_damage", 1))
	_battle_state["party_hp"] = maxi(int(_battle_state.get("party_hp", 0)) - damage, 0)
	_battle_state["match_count"] = 6
	_battle_state["state_code"] = 33 if int(_battle_state.get("party_hp", 0)) <= 0 else 16
	_set_battle_event("attackDemon -> boss_hit_effect, black layer, cbHealthZero/continue check.")


func _simulate_end_branch(branch: String) -> void:
	match _current_mode:
		"worldboss":
			_simulate_worldboss_attack_end(branch)
		"raid":
			_simulate_raid_end_branch(branch)
		"bossraid":
			_simulate_bossraid_end_branch(branch)


func _simulate_worldboss_attack_end(branch: String) -> void:
	var win := branch == "win" or int(_battle_state.get("boss_hp", 0)) <= 0
	_battle_state["last_endpoint"] = "/tmxhswmm11/tmxhsworldboss/worldboss_attack_end"
	_battle_state["last_payload"] = {
		"xnelakstp_total_damage": int(_battle_state.get("submitted_total_damage", 0)),
		"xnelakstp_total_blockcount": int(_battle_state.get("submitted_total_block", 0)),
		"branch": branch,
	}
	_battle_state["result_mode"] = 0 if win else 3
	_battle_state["phase"] = "ncbClearStage" if win else "ncbFailStage"
	_battle_state["state_code"] = 31 if win else 32
	_set_battle_event("WorldBoss %s branch called attackEnd; SceneResult::mode=%d." % ["win" if win else branch, int(_battle_state.get("result_mode", -1))])


func _simulate_raid_end_branch(branch: String) -> void:
	var win := branch == "win" or int(_battle_state.get("boss_hp", 0)) <= 0
	if win:
		_battle_state["last_endpoint"] = "SceneResult::scene"
		_battle_state["last_payload"] = {"branch": "win", "server_reward": "payload-owned"}
		_battle_state["result_mode"] = 0
		_battle_state["phase"] = "SceneResult"
		_battle_state["state_code"] = 31
		_set_battle_event("Raid win falls through to default SceneResult; rewards remain server payload.")
		return
	if bool(_battle_state.get("raid_first_attack", false)):
		_battle_state["last_endpoint"] = "/tmxhswmm11/tmxhsraid/raid_firstattackend"
		_battle_state["last_payload"] = {"goanftlfgdj_raidKey": str(_battle_state.get("raid_key", "")), "branch": branch}
	else:
		_battle_state["last_endpoint"] = "SceneResult::scene"
		_battle_state["last_payload"] = {"branch": branch}
	_battle_state["result_mode"] = 3 if branch == "quit" else 2
	_battle_state["phase"] = "ncbFailStage" if bool(_battle_state.get("raid_first_attack", false)) else "SceneResult"
	_battle_state["state_code"] = 32
	_set_battle_event("Raid %s branch preserved raidFirstAttack firstAttackEnd behavior." % branch)


func _simulate_bossraid_end_branch(branch: String) -> void:
	var win := branch == "win" or int(_battle_state.get("boss_hp", 0)) <= 0
	_battle_state["last_endpoint"] = "QuestNew::clear/ncbClearStage" if win else "QuestNew::fail/ncbFailStage"
	_battle_state["last_payload"] = {"gameMode": 7, "frCode": str(_battle_state.get("friend_code", "")), "branch": branch}
	_battle_state["result_mode"] = 0 if win else 3
	_battle_state["phase"] = "SceneReward" if win else "failure_or_continue"
	_battle_state["state_code"] = 31 if win else 32
	_set_battle_event("BossRaid mode7 %s branch uses quest result flow, not Raid API." % ["win" if win else branch])


func _set_battle_event(text: String) -> void:
	_battle_state["event"] = text
	var event_log: Array = _battle_state.get("event_log", [])
	event_log.append(text)
	while event_log.size() > 8:
		event_log.pop_front()
	_battle_state["event_log"] = event_log


func _refresh_tab_styles() -> void:
	for raw_mode_id in MODE_ORDER:
		var mode_id := str(raw_mode_id)
		var button: Button = _tab_buttons.get(mode_id)
		if button == null:
			continue
		var selected := mode_id == _current_mode
		button.add_theme_color_override("font_color", Color(0.12, 0.04, 0.01) if selected else Color(1.0, 0.88, 0.62))
		button.add_theme_stylebox_override("normal", _stylebox(Color(1.0, 0.67, 0.18, 0.98) if selected else Color(0.13, 0.055, 0.028, 0.96), Color(0.82, 0.36, 0.08, 0.98), 2.0, 6.0))
		button.add_theme_stylebox_override("hover", _stylebox(Color(1.0, 0.72, 0.22, 0.98), Color(0.96, 0.46, 0.12, 0.98), 2.0, 6.0))
		button.add_theme_stylebox_override("pressed", _stylebox(Color(0.74, 0.32, 0.08, 0.98), Color(1.0, 0.72, 0.24, 0.98), 2.0, 6.0))


func _build_battle_config(mode_id: String) -> Dictionary:
	var fixture: Dictionary = MODE_FIXTURES[mode_id]
	var boss_enemy := {
		"name": str(fixture["boss_name"]),
		"max_health": int(fixture["battle_hp"]),
		"raw_health": int(fixture["battle_hp"]),
		"damage": int(fixture["battle_damage"]),
		"raw_damage": int(fixture["battle_damage"]),
		"timer": 2,
		"timer_reset": 2,
		"texture_path": str(fixture["battle_unit"]),
		"visual_scale": 1.25 if mode_id == "raid" else 1.1,
		"world_boss": mode_id == "worldboss",
		"hellboss": mode_id != "raid",
		"boss_attack_profile": "worldboss",
		"level": int(fixture["boss_level"]),
		"size": 3,
		"weakness": 2,
	}
	return {
		"id": "%s_reconstruction" % mode_id,
		"name": str(fixture["title"]),
		"background_path": "res://ref/sprites/puzzle_bg_14.png",
		"return_scene_path": SCENE_PATH,
		"use_legacy_random_chests": false,
		"mode_tag": str(fixture["battle_mode_tag"]),
		"boss_stage_index": 0,
		"board_scale": 0.995,
		"party_payload": _sample_party_payload(),
		"rewards": {"exp": 1, "gold": 1, "exp_repeat": 1, "gold_repeat": 1},
		"treasure_entries": [{"type": 2, "amount": 1, "label": "Server reward fixture"}],
		"stage_layouts": [{"boss_stage": true, "source": "WorldBoss/Raid/BossRaid IDA reconstruction fixture"}],
		"stages": [[boss_enemy]],
		"worldboss_raid_reconstruction": {
			"mode": mode_id,
			"game_mode": int(IDA_GAME_MODES.get(mode_id, 0)),
			"truth_boundary": SERVER_TRUTH_NOTE,
			"endpoints": IDA_ENDPOINTS.get(mode_id, []).duplicate(true),
			"models": IDA_MODELS.get(mode_id, []).duplicate(true),
			"battle_framework": _battle_framework_config_for_mode(mode_id),
		},
	}


func _battle_framework_config_for_mode(mode_id: String) -> Dictionary:
	match mode_id:
		"worldboss":
			return {
				"client_mode": "ScenePuzzle::gameMode == 3",
				"damage_counter": "WorldBossResult+8 / dword_751928",
				"block_counter": "WorldBossResult+4",
				"pending_block_counter": "ScenePuzzle+3320",
				"turn_endpoint": "/tmxhswmm11/tmxhsworldboss/worldboss_turnover",
				"end_endpoint": "/tmxhswmm11/tmxhsworldboss/worldboss_attack_end",
			}
		"raid":
			return {
				"client_mode": "ScenePuzzle::gameMode == 1",
				"raid_first_attack": true,
				"turn_endpoint": "/tmxhswmm11/tmxhsraid/raid_turnover",
				"first_attack_endpoint": "/tmxhswmm11/tmxhsraid/raid_firstattack",
				"first_attack_end_endpoint": "/tmxhswmm11/tmxhsraid/raid_firstattackend",
				"damage_log_model": "RaidDamageListModel::parse",
			}
		"bossraid":
			return {
				"client_mode": "ScenePuzzle::gameMode == 7 after QuestInfoModel stage type 4",
				"entry_endpoint": "/tmxhswmm11/tmxhsquest/questNew_attack",
				"friend_param": "goanftlfgdj_frCode",
				"friend_dialog": "ScenePuzzle::friendDialog",
				"boss_attack": "ScenePuzzle::attackDemon",
			}
	return {}


func _sample_party_payload() -> Dictionary:
	return {
		"max_health": 9000,
		"attacks": {"red": 1120, "blue": 980, "green": 940, "yellow": 1010},
		"names": {"red": "Ruby", "blue": "Azure", "green": "Gaia", "yellow": "Solar"},
		"cards": [
			_sample_card(91, "Ruby Vanguard", "red", 1120, 2300, "res://ref/sprites/unit_091.png"),
			_sample_card(92, "Azure Oracle", "blue", 980, 2250, "res://ref/sprites/unit_092.png"),
			_sample_card(93, "Gaia Ranger", "green", 940, 2200, "res://ref/sprites/unit_093.png"),
			_sample_card(94, "Solar Knight", "yellow", 1010, 2250, "res://ref/sprites/unit_094.png"),
		],
	}


func _sample_card(catalog_id: int, card_name: String, color: String, attack: int, health: int, texture_path: String) -> Dictionary:
	return {
		"catalog_id": catalog_id,
		"id": catalog_id,
		"name": card_name,
		"color": color,
		"atk": attack,
		"hp": health,
		"level": 45,
		"texture_path": texture_path,
	}


func _native_box(node_name: String, position_value: Vector2, size_value: Vector2, frame_name: String) -> Control:
	var box := Control.new()
	box.name = node_name
	box.position = position_value
	box.size = size_value
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex := _add_frame(box, "hellboss", frame_name, Vector2.ZERO, "NativeBoxFrame")
	tex.size = size_value
	return box


func _gold_button(node_name: String, position_value: Vector2, size_value: Vector2, label_text: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.position = position_value
	button.size = size_value
	button.text = label_text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", DISPLAY_FONT)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", Color(0.16, 0.06, 0.01))
	button.add_theme_stylebox_override("normal", _stylebox(Color(1.0, 0.58, 0.08, 1.0), Color(1.0, 0.82, 0.34, 1.0), 2.0, 6.0))
	button.add_theme_stylebox_override("hover", _stylebox(Color(1.0, 0.72, 0.18, 1.0), Color(1.0, 0.9, 0.42, 1.0), 2.0, 6.0))
	button.add_theme_stylebox_override("pressed", _stylebox(Color(0.74, 0.26, 0.04, 1.0), Color(1.0, 0.68, 0.22, 1.0), 2.0, 6.0))
	return button


func _plain_panel(node_name: String, position_value: Vector2, size_value: Vector2, fill: Color, border: Color, width: float, radius: float) -> Panel:
	var panel := Panel.new()
	panel.name = node_name
	panel.position = position_value
	panel.size = size_value
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _stylebox(fill, border, width, radius))
	return panel


func _stylebox(fill: Color, border: Color, width: float, radius: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.border_width_left = int(width)
	style.border_width_top = int(width)
	style.border_width_right = int(width)
	style.border_width_bottom = int(width)
	style.corner_radius_top_left = int(radius)
	style.corner_radius_top_right = int(radius)
	style.corner_radius_bottom_left = int(radius)
	style.corner_radius_bottom_right = int(radius)
	return style


func _add_label(parent: Node, label_text: String, position_value: Vector2, size_value: Vector2, font_size: int, color: Color, alignment: HorizontalAlignment, node_name: String) -> Label:
	var label := Label.new()
	label.name = node_name
	label.position = position_value
	label.size = size_value
	label.text = label_text
	label.clip_text = true
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", DISPLAY_FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _add_texture_path(parent: Node, path: String, position_value: Vector2, size_value: Vector2, node_name: String, stretch: TextureRect.StretchMode = TextureRect.STRETCH_SCALE) -> TextureRect:
	var rect := TextureRect.new()
	rect.name = node_name
	rect.texture = load(path) as Texture2D
	rect.position = position_value
	rect.size = size_value
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = stretch
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	return rect


func _add_frame_centered(parent: Node, frame_set: String, frame_name: String, center: Vector2, node_name: String) -> TextureRect:
	var texture := _frame_texture(frame_set, frame_name)
	var rect := TextureRect.new()
	rect.name = node_name
	rect.texture = texture
	rect.size = texture.get_size()
	rect.position = center - rect.size * 0.5
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	return rect


func _add_frame(parent: Node, frame_set: String, frame_name: String, position_value: Vector2, node_name: String) -> TextureRect:
	var texture := _frame_texture(frame_set, frame_name)
	var rect := TextureRect.new()
	rect.name = node_name
	rect.texture = texture
	rect.position = position_value
	rect.size = texture.get_size()
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	return rect


func _cocos_to_screen(point: Vector2) -> Vector2:
	return Vector2(point.x * 2.0, (DESIGN_SIZE.y - point.y) * 2.0)


func _comma_int(value: int) -> String:
	var text := str(value)
	var result := ""
	var count := 0
	for index in range(text.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			result = "," + result
		result = text[index] + result
		count += 1
	return result


func _clear_children(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.free()


func _clear_children_but(parent: Node, keep_names: Array[String]) -> void:
	for child in parent.get_children():
		if keep_names.has(str(child.name)):
			continue
		parent.remove_child(child)
		child.free()


func _load_frame_sets() -> void:
	_atlas_images["hellboss"] = HELLBOSS_ATLAS.get_image()
	_atlas_images["hellgate"] = HELLGATE_ATLAS.get_image()
	_atlas_images["bossraid"] = BOSSRAID_ATLAS.get_image()
	_atlas_images["bossclear"] = BOSSCLEAR_ATLAS.get_image()
	_atlas_images["common"] = COMMON_ATLAS.get_image()
	_atlas_images["unit"] = UNIT_ATLAS.get_image()
	_atlas_images["locallabel"] = LOCALLABEL_ATLAS.get_image()
	_frame_sets["hellboss"] = _read_frame_set(HELLBOSS_FRAMES_PATH)
	_frame_sets["hellgate"] = _read_frame_set(HELLGATE_FRAMES_PATH)
	_frame_sets["bossraid"] = _read_frame_set(BOSSRAID_FRAMES_PATH)
	_frame_sets["bossclear"] = _read_frame_set(BOSSCLEAR_FRAMES_PATH)
	_frame_sets["common"] = _read_frame_set(COMMON_FRAMES_PATH)
	_frame_sets["unit"] = _read_frame_set(UNIT_FRAMES_PATH)
	_frame_sets["locallabel"] = _read_frame_set(LOCALLABEL_FRAMES_PATH)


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


func _frame_exists(frame_set: String, sprite_name: String) -> bool:
	return _frame_sets.has(frame_set) and _frame_sets[frame_set].has(sprite_name)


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
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			rotated.set_pixel(y, image.get_width() - 1 - x, image.get_pixel(x, y))
	return rotated


func _make_blank_texture() -> Texture2D:
	var image := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	image.fill(Color(1.0, 0.0, 1.0, 0.28))
	return ImageTexture.create_from_image(image)
