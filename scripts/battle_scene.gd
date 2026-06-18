extends Node2D

const BattleDamageFormulaScript = preload("res://scripts/battle_damage_formula.gd")
const CardFacePortraitScript = preload("res://scripts/card_face_portrait.gd")
const FirstMonsterDiscoveryPopupScene = preload("res://scenes/CombatFirstMonsterDiscoveryPopup.tscn")
const BossDialogPopupScript = preload("res://scripts/combat_boss_dialog_popup.gd")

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


static func _safe_float(value: Variant, fallback: float = 0.0) -> float:
	match typeof(value):
		TYPE_FLOAT, TYPE_INT:
			return float(value)
		TYPE_STRING, TYPE_STRING_NAME:
			var cleaned := str(value).strip_edges()
			return fallback if cleaned == "" else cleaned.to_float()
		_:
			return fallback


static func _safe_int(value: Variant, fallback: int = 0) -> int:
	match typeof(value):
		TYPE_INT:
			return int(value)
		TYPE_FLOAT:
			return int(round(value))
		TYPE_STRING, TYPE_STRING_NAME:
			var cleaned := str(value).strip_edges()
			return fallback if cleaned == "" else int(cleaned.to_float())
		_:
			return fallback


static func _as_dictionary(value: Variant) -> Dictionary:
	return (value as Dictionary).duplicate(true) if value is Dictionary else {}


static func _combo_damage_multiplier(combo_count: int) -> float:
	return BattleDamageFormulaScript.combo_damage_multiplier(combo_count)


static func _calculate_party_match_damage(base_attack: int, attack_count: int, combo_count: int, damage_multiplier: float = 1.0, weakness_hit: bool = false) -> int:
	return BattleDamageFormulaScript.calculate_party_match_damage(base_attack, attack_count, combo_count, damage_multiplier, weakness_hit)

signal embedded_preview_finished(victory: bool)

const BATTLE_FONT := preload("res://ref/assets/russia.ttf")
const TILE_RED := "red"
const TILE_BLUE := "blue"
const TILE_GREEN := "green"
const TILE_YELLOW := "yellow"
const TILE_RAINBOW := "rainbow"
const TILE_BOMB := "bomb"
const TILE_DYNAMITE := "dynamite"
const TILE_ARROW := "arrow"
const TILE_TRIPLE_ARROW := "triple_arrow"
const TILE_SWORD := "sword"
const TILE_DOUBLE_SWORD := "double_sword"
const TILE_POTION := "potion"
const TILE_POTION_ADVANCED := "potion_advanced"
const TILE_IGNITE := "ignite"
const TILE_HAMMER := "hammer"
const TILE_SKULL := "skull"
const TILE_HOLY_WATER := "holywater"
const TILE_PAINT := "paint"

const BASIC_TILE_KINDS := [TILE_RED, TILE_BLUE, TILE_GREEN, TILE_YELLOW]
const WORLD_BOSS_RAID_MODE_TAGS := ["world_boss", "worldboss", "raid", "boss_raid", "bossraid"]
const WORLD_BOSS_RAID_STATE_LABELS := {
	16: "ACTIVE",
	17: "TURN_OVER",
	23: "ENEMY_DEAD",
	31: "ATTACK_END_CLEAR",
	32: "FAIL_OR_TIMEOUT",
	33: "BOSS_ATTACK",
}
const SPECIAL_TILE_KINDS := [
	TILE_RAINBOW,
	TILE_BOMB,
	TILE_DYNAMITE,
	TILE_ARROW,
	TILE_TRIPLE_ARROW,
	TILE_SWORD,
	TILE_DOUBLE_SWORD,
	TILE_POTION,
	TILE_IGNITE,
	TILE_HAMMER,
	TILE_SKULL,
	TILE_HOLY_WATER,
	TILE_PAINT,
]
const GIMMICK_LOCK := 1
const GIMMICK_IVY := 8
const GIMMICK_ICE := 9
const GIMMICK_EYE := 17
const GIMMICK_DOUBLE_DAMAGE := 21
const GIMMICK_BONE := 22
const GIMMICK_SHIFT := 25
const GIMMICK_PIPE := 26
const GIMMICK_DOOR := 32
const STAGE_GIMMICK_TYPES := [
	GIMMICK_LOCK,
	GIMMICK_IVY,
	GIMMICK_ICE,
	GIMMICK_EYE,
	GIMMICK_DOUBLE_DAMAGE,
	GIMMICK_BONE,
	GIMMICK_SHIFT,
	GIMMICK_PIPE,
	GIMMICK_DOOR,
]
const MIN_LINK_LENGTH := 3
const TILE_PICK_RADIUS := 52.0
const ADJACENT_DISTANCE := 112.0
const BOARD_REBUILD_FALL_TIME := 0.34
const BOARD_INPUT_LOCK_DIMMER_COLOR := Color(0.0, 0.0, 0.0, 0.44)
const BOARD_INPUT_LOCK_GUARD_COLOR := Color(0.0, 0.0, 0.0, 0.0)
const OPENING_PARTY_INTRO_OFFSET := Vector2(-420.0, 52.0)
const OPENING_PARTY_INTRO_HOP_OFFSET := Vector2(36.0, -34.0)
const OPENING_ENEMY_INTRO_OFFSET := Vector2(0.0, 92.0)
const OPENING_PARTY_INTRO_DURATION := 0.96
const OPENING_PARTY_SLOT_STAGGER := 0.36
const OPENING_ENEMY_INTRO_DURATION := 0.34
const OPENING_ENEMY_STAGGER := 0.08
const OPENING_POST_INTRO_DELAY := 0.08
const OPENING_INTRO_QUOTE_CHANCE := 0.5
const OPENING_INTRO_QUOTE_DURATION := 1.8
const OPENING_INTRO_QUOTE_MAX_WIDTH := 360.0
const OPENING_INTRO_QUOTE_MIN_WIDTH := 220.0
const OPENING_INTRO_QUOTE_VIEWPORT_MARGIN := 18.0
const TREASURE_PICKUP_START_FACTOR := Vector2(0.5, 0.46)
const TREASURE_PICKUP_DURATION := 0.6
const TREASURE_PICKUP_HOLD_DURATION := 0.18
const TREASURE_HUD_PULSE_SCALE := 1.18
const PUZZLE_ATLAS_PATH := "res://ref/assets/medium/puzzle.png"
const TREASURE_BOX_REGION := Rect2(2, 1268, 123, 108)
const TREASURE_TICKET_REGION := Rect2(872, 718, 87, 86)
const PARTY_EFFECT_FEET_OFFSET := 12.0
const CHARGE_ORB_DURATION := 0.34
const CHARGE_AURA_TRIGGER_LEAD := 0.04
const RAINBOW_SPIN_SPEED := TAU * 0.22
const ENEMY_HEALTH_BAR_X_OFFSET := 6.0
const ENEMY_HEALTH_BAR_TOP_MARGIN := 8.0
const ENEMY_HEALTH_BAR_LAYOUT_SIZE := Vector2(98.0, 16.0)
const ENEMY_TURN_COUNTER_GAP := 8.0
const ENEMY_HEALTH_LABEL_GAP := 20.0
const ENEMY_TARGET_LABEL_GAP := 52.0
const BOMB_EFFECT_ANIMATION_SPEED := 14.4
const BOMB_EFFECT_BASE_SCALE := Vector2.ONE
const BOMB_EFFECT_MAX_SCALE := Vector2(2.0, 2.0)
const BOMB_EFFECT_GROWTH_START_FRAME := 3
const BOMB_EFFECT_FINAL_HOLD_FRAMES := 2
const BOSS_FIRE_FRAME_DURATION := 0.10
const BOSS_FIRE_LOOP_COUNT := 2
const BOSS_FIRE_FADE_DURATION := 0.18
const BOSS_FIRE_PRIME_LOOP_COUNT := 1
const MAX_BOARD_REROLL_ATTEMPTS := 24
const INITIAL_STAGE_EMPTY_TRANSITION_DURATION := 4.0
const STAGE_TRANSITION_DURATION := 5.0
const STAGE_TRANSITION_PARTY_EXIT_DURATION := 0.85
const STAGE_TRANSITION_PARTY_EXIT_OFFSET := Vector2(-390.0, 120.0)
const SWORD_EFFECT_BASE_ANGLE := -PI / 4.0
const DEFAULT_PARTY_MAX_HEALTH := 220
const POTION_HEAL_NORMAL_RATIO := 0.20
const POTION_HEAL_ADVANCED_RATIO := 0.40
const SKULL_DAMAGE_RATIO := 0.20
const HOLY_WATER_DAMAGE_RATIO := 0.20
const LOCK_MAX_HITS := 2
const SPECIAL_TILE_TARGET_SIZE := 58.0
const COMBAT_NUMBER_ATLAS_PATH := "res://ref/assets/medium/number.png"
const COMBAT_NUMBER_FRAME_JSON_PATH := "res://ref/assets/medium/number_parsed.json"
const COMBAT_NUMBER_FRAME_PREFIX := "num_stat_big_"
const COMBAT_NUMBER_FLOAT_DISTANCE := 40.0
const COMBAT_NUMBER_RISE_DURATION := 0.20
const COMBAT_NUMBER_DEFAULT_DURATION := 1.20
const COMBAT_NUMBER_DEFAULT_HEIGHT := 62.0
const COMBAT_NUMBER_DIGIT_SPACING := -3.0
const COMBAT_NUMBER_SIGN_SPACING := -5.0
const COMBAT_NUMBER_ENEMY_SMALL_OFFSET := Vector2(0.0, -30.0)
const COMBAT_NUMBER_ENEMY_LARGE_OFFSET := Vector2(-15.0, -30.0)
const COMBAT_TEXT_BOARD_Z_INDEX := 320
const COMBAT_TEXT_ENEMY_Z_INDEX := 340
const COMBAT_TEXT_PARTY_Z_INDEX := 380
const PARTY_DAMAGE_PREVIEW_LABEL_SIZE := Vector2(124.0, 22.0)
const PARTY_DAMAGE_PREVIEW_LABEL_MARGIN := 4.0
const OG_SPECIAL_BLOCK_REGISTRY_PATH := "res://data/og_special_block_registry.json"
const RECOVERED_BLOCK_ATLAS_JSON_PATH := "res://ref/assets/block_reconstructed_parsed.json"
static var _recovered_block_sprite_defs_cache: Dictionary = {}
const RECOVERED_BLOCK_SHEET_BY_NAME := {
	"block_0.png": "res://ref/sprites/block.png",
	"block_1.png": "res://ref/sprites/block.png",
	"block_2.png": "res://ref/sprites/block2.png",
	"fx_block_0.png": "res://ref/sprites/block.png",
	"fx_block_1.png": "res://ref/sprites/block2.png",
	"fx_attack_2.png": "res://ref/sprites/block2.png",
}
const MAIN_MENU_IDA_SCENE_PATH := "res://scenes/MainMenuIDAReconstruction.tscn"
const MAIN_MENU_SCENE_PATH := MAIN_MENU_IDA_SCENE_PATH
const BGM_STREAM := preload("res://ref/sfx/battle_bgm.mp3")
const BOSS_BGM_STREAM := preload("res://ref/sfx/boss_bgm.mp3")
const WORLDBOSS_BGM_STREAM := preload("res://ref/sfx/hb_bgm.mp3")
const SOUND_TARGET := preload("res://ref/sfx/target_on.mp3")
const SOUND_LINK_START := preload("res://ref/sfx/block_tap.mp3")
const SOUND_TILE_BREAK := preload("res://ref/sfx/block_break.mp3")
const SOUND_TILE_FALL := preload("res://ref/sfx/sb_falldown.mp3")
const SOUND_BOARD_START := preload("res://ref/sfx/block_start.mp3")
const SOUND_TURN_PLAYER := preload("res://ref/sfx/battle_turn_mine.mp3")
const SOUND_TURN_ENEMY := preload("res://ref/sfx/battle_turn_enemy.mp3")
const SOUND_PARTY_BUFF := preload("res://ref/sfx/battle_buff.mp3")
const SOUND_PARTY_DEBUFF := preload("res://ref/sfx/battle_debuff.mp3")
const SOUND_CHEST := preload("res://ref/sfx/chest_drop.mp3")
const CHEST_REWARD_REVEAL_SCENE := preload("res://scenes/BattleEndChestRewardReveal.tscn")
const BATTLE_REWARD_SEQUENCE_SCENE := preload("res://scenes/BattleRewardSequence.tscn")
const ROULETTE_SCENE_PATH := "res://scenes/RouletteSpinScene.tscn"
const SOUND_POTION := preload("res://ref/sfx/potion_use.mp3")
const SOUND_EYE_BLINK := preload("res://ref/sfx/block_eyes.mp3")
const SOUND_IGNITE := preload("res://ref/sfx/block_make_fire.mp3")
const SOUND_HOLY_WATER := preload("res://ref/sfx/sb_holly_on.mp3")
const SOUND_TIME_BOMB := preload("res://ref/sfx/time_bomb.mp3")
const SOUND_PIPE_TRANCE := preload("res://ref/sfx/appr_wz.mp3")
const SOUND_SHIFT_SELECT := preload("res://ref/sfx/sb_hammer_on.mp3")
const SOUND_IVY_ON := preload("res://ref/sfx/sb_ivy_on.mp3")
const SOUND_IVY_REMOVE := preload("res://ref/sfx/sb_ivy_remove.mp3")
const SOUND_BONE_ON := preload("res://ref/sfx/block_bone1.mp3")
const SOUND_BONE_REMOVE := preload("res://ref/sfx/block_bone2.mp3")
const SOUND_ENEMY_ATTACK := preload("res://ref/sfx/all_attack_be.mp3")
const SOUND_HELLBOSS_ATTACK := preload("res://ref/sfx/hb_bossAttack.mp3")
const SOUND_PAINT_BLOCK := preload("res://ref/sfx/block_paint.mp3")
const SOUND_HELLBOSS_BUGLE := preload("res://ref/sfx/hb_bugle.mp3")
const SOUND_ENEMY_ATTACK_BY_PROFILE := {
	1: preload("res://ref/sfx/attack_wr.mp3"),
	2: preload("res://ref/sfx/attack_wz.mp3"),
	3: preload("res://ref/sfx/attack_ac.mp3"),
	4: preload("res://ref/sfx/attack_th.mp3"),
	5: preload("res://ref/sfx/attack_gu.mp3"),
	6: preload("res://ref/sfx/attack_fi.mp3"),
	7: preload("res://ref/sfx/attack_be.mp3"),
	99: SOUND_HELLBOSS_ATTACK,
}
const WORLD_BOSS_RAID_FRAME_ATLAS_PATHS := {
	"devil": "res://ref/assets/medium/devil.png",
	"bossraid": "res://ref/assets/medium/bossraid.png",
	"locallabel_en": "res://ref/assets/medium/locallabel_en.png",
	"unit": "res://ref/assets/medium/unit.png",
	"puzzle": "res://ref/assets/medium/puzzle.png",
}
const WORLD_BOSS_RAID_FRAME_JSON_PATHS := {
	"devil": "res://ref/assets/medium/devil_parsed.json",
	"bossraid": "res://ref/assets/medium/bossraid_parsed.json",
	"locallabel_en": "res://ref/assets/medium/locallabel_en_parsed.json",
	"unit": "res://ref/assets/medium/unit_parsed.json",
	"puzzle": "res://ref/assets/medium/puzzle_parsed.json",
}
const SOUND_VICTORY := preload("res://ref/sfx/ui_victory.mp3")
const SOUND_DEFEAT := preload("res://ref/sfx/ui_defeat.mp3")
const SOUND_GET_COIN := preload("res://ref/sfx/get_coin.mp3")
const SOUND_BOSS_HORN := preload("res://ref/sfx/boss_horn.mp3")
const SOUND_BOSS_DEFEAT := preload("res://ref/sfx/boss_defeat.mp3")
const CardCatalogScript = preload("res://scripts/card_catalog.gd")
const MonsterCatalogScript = preload("res://scripts/monster_catalog.gd")
const SOUND_ATTACK_BY_COLOR := {
	TILE_RED: preload("res://ref/sfx/attack_be.mp3"),
	TILE_BLUE: preload("res://ref/sfx/attack_wz.mp3"),
	TILE_GREEN: preload("res://ref/sfx/attack_th.mp3"),
	TILE_YELLOW: preload("res://ref/sfx/attack_wr.mp3"),
}
const SOUND_PARTY_APPEAR_BY_COLOR := {
	TILE_RED: preload("res://ref/sfx/appr_wr.mp3"),
	TILE_BLUE: preload("res://ref/sfx/appr_wz.mp3"),
	TILE_GREEN: preload("res://ref/sfx/appr_ac.mp3"),
	TILE_YELLOW: preload("res://ref/sfx/appr_th.mp3"),
}
const SOUND_SPECIAL_WINDUP_BY_KIND := {
	TILE_BOMB: preload("res://ref/sfx/bomb.mp3"),
	TILE_DYNAMITE: preload("res://ref/sfx/bomb.mp3"),
	TILE_ARROW: preload("res://ref/sfx/bow.mp3"),
	TILE_TRIPLE_ARROW: preload("res://ref/sfx/bow.mp3"),
	TILE_SWORD: preload("res://ref/sfx/sword.mp3"),
	TILE_DOUBLE_SWORD: preload("res://ref/sfx/sword.mp3"),
	TILE_POTION: SOUND_POTION,
	TILE_IGNITE: SOUND_IGNITE,
	TILE_PAINT: SOUND_PAINT_BLOCK,
}
const SOUND_SPECIAL_RESOLVE_BY_KIND := {
	TILE_BOMB: preload("res://ref/sfx/bomb_sk.mp3"),
	TILE_DYNAMITE: preload("res://ref/sfx/bomb_sk.mp3"),
	TILE_ARROW: preload("res://ref/sfx/bow_sk.mp3"),
	TILE_TRIPLE_ARROW: preload("res://ref/sfx/bow_sk.mp3"),
	TILE_SWORD: preload("res://ref/sfx/sword_sk.mp3"),
	TILE_DOUBLE_SWORD: preload("res://ref/sfx/sword_sk.mp3"),
	TILE_POTION: SOUND_POTION,
	TILE_IGNITE: SOUND_IGNITE,
	TILE_PAINT: SOUND_PAINT_BLOCK,
}
const GIMMICK_LABEL_BY_TYPE := {
	GIMMICK_LOCK: "LOCK",
	GIMMICK_IVY: "IVY",
	GIMMICK_ICE: "ICE",
	GIMMICK_EYE: "EYE",
	GIMMICK_DOUBLE_DAMAGE: "2X",
	GIMMICK_BONE: "BONE",
	GIMMICK_SHIFT: "SHIFT",
	GIMMICK_PIPE: "PIPE",
	GIMMICK_DOOR: "DOOR",
}
const GIMMICK_TINT_BY_TYPE := {
	GIMMICK_LOCK: Color(0.68, 0.72, 0.82, 1.0),
	GIMMICK_IVY: Color(0.46, 0.86, 0.52, 1.0),
	GIMMICK_ICE: Color(0.62, 0.9, 1.0, 1.0),
	GIMMICK_EYE: Color(1.0, 0.5, 0.68, 1.0),
	GIMMICK_DOUBLE_DAMAGE: Color(1.0, 0.84, 0.35, 1.0),
	GIMMICK_BONE: Color(0.9, 0.9, 0.82, 1.0),
	GIMMICK_SHIFT: Color(0.78, 0.64, 1.0, 1.0),
	GIMMICK_PIPE: Color(0.48, 1.0, 0.9, 1.0),
	GIMMICK_DOOR: Color(0.78, 0.58, 0.34, 1.0),
}
const GIMMICK_SPRITE_SHEET_BLOCK := preload("res://ref/sprites/block.png")
const GIMMICK_SPRITE_SHEET_BLOCK2 := preload("res://ref/sprites/block2.png")
const GIMMICK_SPRITE_SHEET_BLOCK3 := preload("res://ref/sprites/block3.png")
const GIMMICK_SPRITE_TARGET_SIZE := 92.0
const GIMMICK_SPRITE_SPEC_BY_TYPE := {
	GIMMICK_LOCK: {
		"sheet": GIMMICK_SPRITE_SHEET_BLOCK,
		"region": Rect2(650, 113, 106, 93),
		"scale": 0.98,
		"offset": Vector2.ZERO,
	},
	GIMMICK_IVY: {
		"sheet": GIMMICK_SPRITE_SHEET_BLOCK,
		"region": Rect2(500, 220, 118, 118),
		"scale": 1.0,
		"offset": Vector2.ZERO,
	},
	GIMMICK_ICE: {
		"sheet": GIMMICK_SPRITE_SHEET_BLOCK,
		"region": Rect2(126, 244, 117, 105),
		"scale": 0.96,
		"offset": Vector2.ZERO,
	},
	GIMMICK_EYE: {
		"sheet": GIMMICK_SPRITE_SHEET_BLOCK2,
		"region": Rect2(239, 531, 92, 92),
		"scale": 0.88,
		"offset": Vector2(0, 2),
	},
	GIMMICK_DOUBLE_DAMAGE: {
		"sheet": GIMMICK_SPRITE_SHEET_BLOCK2,
		"region": Rect2(604, 409, 114, 98),
		"scale": 0.9,
		"offset": Vector2.ZERO,
	},
	GIMMICK_BONE: {
		"sheet": GIMMICK_SPRITE_SHEET_BLOCK,
		"region": Rect2(93, 902, 59, 72),
		"scale": 0.96,
		"offset": Vector2(0, 3),
	},
	GIMMICK_SHIFT: {
		"sheet": GIMMICK_SPRITE_SHEET_BLOCK3,
		"region": Rect2(372, 306, 101, 113),
		"scale": 0.9,
		"offset": Vector2.ZERO,
	},
	GIMMICK_PIPE: {
		"sheet": GIMMICK_SPRITE_SHEET_BLOCK3,
		"region": Rect2(705, 505, 79, 79),
		"scale": 0.84,
		"offset": Vector2(0, 2),
	},
	GIMMICK_DOOR: {
		"sheet": GIMMICK_SPRITE_SHEET_BLOCK3,
		"region": Rect2(494, 7, 95, 108),
		"scale": 0.96,
		"offset": Vector2.ZERO,
	},
}
const GIMMICK_REGISTRY_ID_BY_TYPE := {
	GIMMICK_LOCK: "stage_lock_chain",
	GIMMICK_SHIFT: "stage_shift_moveable",
}
const GIMMICK_RUNTIME_ART_BY_KEY := {
	"lock_chain": {
		"idle": {"sheet": GIMMICK_SPRITE_SHEET_BLOCK, "region": Rect2(650, 113, 106, 93), "target_size": 100.0},
		"damaged": {"sheet": GIMMICK_SPRITE_SHEET_BLOCK, "region": Rect2(650, 113, 106, 93), "target_size": 100.0},
	},
	"shift_moveable": {
		"idle": {"sprite": "block_move_off.png", "target_size": 92.0, "source_offset": false},
		"selected": {"sprite": "block_move_on.png", "target_size": 92.0, "source_offset": false},
		"activated": {"sprite": "block_move.png", "target_size": 92.0, "source_offset": false},
	},
}
const DEFAULT_BASE_DAMAGE := {
	TILE_RED: 18,
	TILE_BLUE: 16,
	TILE_GREEN: 15,
	TILE_YELLOW: 14,
}
const DEFAULT_ELEMENT_LABELS := {
	TILE_RED: "Warrior",
	TILE_BLUE: "Mage",
	TILE_GREEN: "Archer",
	TILE_YELLOW: "Thief",
}
const ATTACK_PROFILE_WARRIOR := 1
const ATTACK_PROFILE_MAGE := 2
const ATTACK_PROFILE_ARCHER := 3
const ATTACK_PROFILE_THIEF := 4
const ATTACK_PROFILE_GUN := 5
const ATTACK_PROFILE_FIRE := 6
const ATTACK_PROFILE_BEAST := 7
const ATTACK_PROFILE_HELLBOSS := 99
const ATTACK_FX_SHEET := preload("res://ref/sprites/skilleffect_9.png")
const PARTY_ATTACK_FX_SHEET_0 := preload("res://ref/sprites/skilleffect_0.png")
const PARTY_ATTACK_FX_SHEET_2 := preload("res://ref/sprites/skilleffect_2.png")
const PARTY_ATTACK_FX_SHEET_3 := preload("res://ref/sprites/skilleffect_3.png")
const PARTY_ANIMATION_TEMPLATE_SCENE := preload("res://combat  party sprites and animations.tscn")
const BLOCK_TYPE_TEMPLATE_SCENE := preload("res://block_type.tscn")
const PARTY_ATTACK_AUTHORED_FX_SCALE_MULTIPLIER := 1.44
const PARTY_ENTRANCE_EFFECT_SCALE_MULTIPLIER := 1.3
const PARTY_ENTRANCE_EFFECT_FRAME_TIME := 0.06
const PARTY_ENTRANCE_EFFECT_NODE_HINTS := {
	ATTACK_PROFILE_WARRIOR: ["warrior enter combat animation"],
	ATTACK_PROFILE_MAGE: ["mage combat entrice animation", "portal"],
	ATTACK_PROFILE_ARCHER: ["arrow entrence", "drops from the sky", "archer enter animation"],
	ATTACK_PROFILE_THIEF: ["rogue entrance animation", "swarl"],
}
const ATTACK_PROFILE_BY_COLOR := {
	TILE_RED: ATTACK_PROFILE_WARRIOR,
	TILE_BLUE: ATTACK_PROFILE_MAGE,
	TILE_GREEN: ATTACK_PROFILE_ARCHER,
	TILE_YELLOW: ATTACK_PROFILE_THIEF,
}
const PARTY_UNIT_RING_OFFSET_BY_PROFILE := {
	ATTACK_PROFILE_WARRIOR: Vector2(-10.724, -52.768),
	ATTACK_PROFILE_MAGE: Vector2(2.925, -52.768),
	ATTACK_PROFILE_ARCHER: Vector2(4.31, -56.677),
	ATTACK_PROFILE_THIEF: Vector2(0.0, -51.791),
	ATTACK_PROFILE_GUN: Vector2(4.31, -56.677),
	ATTACK_PROFILE_FIRE: Vector2(2.925, -52.768),
	ATTACK_PROFILE_BEAST: Vector2(-10.724, -52.768),
}
const PARTY_DUAL_RING_REGIONS := {
	"red_blue": Rect2(4, 168, 55, 155),
	"green_red": Rect2(223, 264, 55, 155),
	"red_yellow": Rect2(440, 322, 55, 154),
	"green_blue": Rect2(440, 481, 55, 155),
	"blue_yellow": Rect2(439, 640, 56, 155),
	"green_yellow": Rect2(63, 264, 155, 55),
}
const PARTY_DUAL_RING_ROTATIONS := {
	"red_blue": -PI * 0.5,
	"green_red": -PI * 0.5,
	"red_yellow": -PI * 0.5,
	"green_blue": -PI * 0.5,
	"blue_yellow": -PI * 0.5,
	"green_yellow": 0.0,
}
const ATTACK_PROFILE_COLOR := {
	ATTACK_PROFILE_WARRIOR: Color(1.0, 0.36, 0.28, 0.92),
	ATTACK_PROFILE_MAGE: Color(0.36, 0.72, 1.0, 0.94),
	ATTACK_PROFILE_ARCHER: Color(0.42, 1.0, 0.48, 0.94),
	ATTACK_PROFILE_THIEF: Color(1.0, 0.88, 0.28, 0.94),
	ATTACK_PROFILE_GUN: Color(1.0, 0.78, 0.38, 0.94),
	ATTACK_PROFILE_FIRE: Color(1.0, 0.42, 0.12, 0.94),
	ATTACK_PROFILE_BEAST: Color(1.0, 0.55, 0.42, 0.94),
	ATTACK_PROFILE_HELLBOSS: Color(1.0, 0.2, 0.12, 0.96),
}
const ATTACK_PROJECTILE_FX_BY_PROFILE := {
	ATTACK_PROFILE_MAGE: {
		"sheet": PARTY_ATTACK_FX_SHEET_3,
		"region": Rect2(63, 314, 68, 171),
		"scale": 0.42 * PARTY_ATTACK_AUTHORED_FX_SCALE_MULTIPLIER,
		"rotation_offset": -PI / 2.0,
		"tint": false,
	},
	ATTACK_PROFILE_ARCHER: {
		"sheet": PARTY_ATTACK_FX_SHEET_2,
		"region": Rect2(811, 258, 177, 60),
		"scale": 0.36 * PARTY_ATTACK_AUTHORED_FX_SCALE_MULTIPLIER,
		"rotation_offset": 0.0,
		"tint": false,
	},
}
const ATTACK_IMPACT_FX_BY_PROFILE := {
	ATTACK_PROFILE_WARRIOR: {
		"frames": [
			{"sheet": PARTY_ATTACK_FX_SHEET_0, "region": Rect2(10, 5, 145, 101), "offset": Vector2(-67, -40)},
			{"sheet": PARTY_ATTACK_FX_SHEET_0, "region": Rect2(165, 5, 162, 134), "offset": Vector2(-30, -19)},
			{"sheet": PARTY_ATTACK_FX_SHEET_0, "region": Rect2(531, 33, 166, 121), "offset": Vector2(42, -13)},
		],
		"scale": 0.72 * PARTY_ATTACK_AUTHORED_FX_SCALE_MULTIPLIER,
		"rotate_to_direction": true,
		"tint": false,
	},
	ATTACK_PROFILE_MAGE: {
		"frames": [
			{"sheet": PARTY_ATTACK_FX_SHEET_2, "region": Rect2(138, 340, 152, 137), "offset": Vector2(20, -3)},
			{"sheet": PARTY_ATTACK_FX_SHEET_2, "region": Rect2(303, 310, 241, 169), "offset": Vector2(50, -11)},
			{"sheet": PARTY_ATTACK_FX_SHEET_2, "region": Rect2(552, 330, 314, 156), "offset": Vector2(66, -1)},
		],
		"scale": 0.54 * PARTY_ATTACK_AUTHORED_FX_SCALE_MULTIPLIER,
		"rotate_to_direction": false,
		"tint": false,
	},
	ATTACK_PROFILE_ARCHER: {
		"frames": [
			{"sheet": PARTY_ATTACK_FX_SHEET_2, "region": Rect2(879, 336, 139, 140), "offset": Vector2(0, -8)},
			{"sheet": PARTY_ATTACK_FX_SHEET_2, "region": Rect2(342, 704, 162, 155), "offset": Vector2(0, -8)},
			{"sheet": PARTY_ATTACK_FX_SHEET_2, "region": Rect2(520, 715, 161, 157), "offset": Vector2(0, -8)},
			{"sheet": PARTY_ATTACK_FX_SHEET_2, "region": Rect2(719, 700, 159, 160), "offset": Vector2(0, -8)},
		],
		"scale": 0.58 * PARTY_ATTACK_AUTHORED_FX_SCALE_MULTIPLIER,
		"rotate_to_direction": false,
		"tint": false,
	},
	ATTACK_PROFILE_THIEF: {
		"frames": [
			{
				"parts": [
					{"sheet": PARTY_ATTACK_FX_SHEET_2, "region": Rect2(351, 895, 190, 112), "offset": Vector2(-18, -6)},
					{"sheet": PARTY_ATTACK_FX_SHEET_2, "region": Rect2(900, 484, 105, 136), "offset": Vector2(-18, -26)},
				],
			},
			{
				"parts": [
					{"sheet": PARTY_ATTACK_FX_SHEET_2, "region": Rect2(552, 894, 166, 97), "offset": Vector2(-9, -1)},
					{"sheet": PARTY_ATTACK_FX_SHEET_2, "region": Rect2(899, 630, 116, 147), "offset": Vector2(-9, -21)},
				],
			},
			{
				"parts": [
					{"sheet": PARTY_ATTACK_FX_SHEET_2, "region": Rect2(727, 894, 143, 84), "offset": Vector2(3, 5)},
					{"sheet": PARTY_ATTACK_FX_SHEET_2, "region": Rect2(920, 808, 86, 68), "offset": Vector2(11, 5)},
				],
			},
		],
		"scale": 0.62 * PARTY_ATTACK_AUTHORED_FX_SCALE_MULTIPLIER,
		"rotate_to_direction": true,
		"tint": false,
	},
	ATTACK_PROFILE_GUN: {
		"sheet": ATTACK_FX_SHEET,
		"region": Rect2(2, 186, 51, 16),
		"scale": 0.64,
		"rotation_offset": 0.0,
		"tint": true,
	},
	ATTACK_PROFILE_FIRE: {
		"sheet": ATTACK_FX_SHEET,
		"region": Rect2(348, 370, 161, 77),
		"scale": 0.48,
		"rotation_offset": 0.0,
		"tint": false,
	},
}
const WEAKNESS_DAMAGE_MULTIPLIER := 1.5
const WEAKNESS_COLOR_BY_VALUE := {
	1: TILE_RED,
	2: TILE_BLUE,
	3: TILE_GREEN,
	4: TILE_YELLOW,
}
const DEFAULT_STAGES := [
	[
		{"name": "Slime", "max_health": 78, "damage": 12, "timer": 2},
		{"name": "Bat", "max_health": 64, "damage": 10, "timer": 3},
	],
	[
		{"name": "Goblin", "max_health": 92, "damage": 14, "timer": 2},
		{"name": "Shaman", "max_health": 88, "damage": 16, "timer": 3},
		{"name": "Bat", "max_health": 72, "damage": 11, "timer": 2},
	],
	[
		{"name": "Stone Fiend", "max_health": 160, "damage": 20, "timer": 2},
		{"name": "Shadow Imp", "max_health": 110, "damage": 18, "timer": 3},
	],
]
const EMBEDDED_PREVIEW_DESKTOP_DEFAULT_SIZE := Vector2(1280.0, 720.0)
const EMBEDDED_PREVIEW_BOARD_REFERENCE_CENTER := Vector2(320.0, 867.0)
const EMBEDDED_PREVIEW_PARTY_REFERENCE_CENTER := Vector2(137.0, 413.0)
const EMBEDDED_PREVIEW_UI_BAR_REFERENCE_POSITION := Vector2(298.5169, 11.500012)
const EMBEDDED_PREVIEW_OVERLAY_OUTLINE_THICKNESS := 2.0
const EMBEDDED_PREVIEW_OVERLAY_BOARD_COLOR := Color(0.34, 0.88, 1.0, 0.92)
const EMBEDDED_PREVIEW_OVERLAY_PARTY_COLOR := Color(0.38, 1.0, 0.48, 0.92)
const EMBEDDED_PREVIEW_OVERLAY_ENEMY_COLOR := Color(1.0, 0.46, 0.42, 0.92)
const EMBEDDED_PREVIEW_OVERLAY_SLOT_COLOR := Color(1.0, 0.9, 0.34, 0.95)
const EMBEDDED_PREVIEW_OVERLAY_DEFAULTS := {
	"enabled": false,
	"show_board_bounds": true,
	"show_board_slots": false,
	"show_party_lanes": true,
	"show_enemy_lanes": true,
	"show_labels": true,
}
const TEST_TOOL_RESTART_KEY := KEY_R
const TEST_TOOL_SKIP_BOSS_KEY := KEY_B
const TEST_TOOL_PLAY_CURRENT_KEY := KEY_P
const TEST_TOOL_PLAY_FROM_CONFIG_KEY := KEY_G
const TEST_TOOL_FIXED_SEED_REPLAY_KEY := KEY_F
const DELAYED_STAGE_SPAWN_TURN_SECONDS := 0.55
const BATTLE_MENU_HOTSPOT_MIN_SIZE := Vector2(58.0, 58.0)
const BATTLE_MENU_PANEL_SIZE := Vector2(420.0, 250.0)
const PARTY_SKILL_POPUP_SIZE := Vector2(548.0, 320.0)
const PARTY_SKILL_POPUP_CARD_SIZE := Vector2(188.0, 252.0)
const PARTY_SKILL_POPUP_MARGIN := 34.0
const PARTY_SKILL_HIT_PADDING := Vector2(22.0, 26.0)
const ACTIVE_SKILL_COLOR_CHANGE_COUNT := 5
const ACTIVE_SKILL_NORMAL_SPECIAL_COUNT := 3
const ACTIVE_SKILL_ADVANCED_SPECIAL_COUNT := 2
const ACTIVE_SKILL_SPENT_COOLDOWN := 10000
const ACTIVE_SKILL_ALL_ATTACK_MULTIPLIER := 2.0
const ACTIVE_SKILL_SINGLE_ATTACK_MULTIPLIER := 5.0
const ACTIVE_SKILL_BOOSTED_ALL_ATTACK_MULTIPLIER := 3.0
const ACTIVE_SKILL_BOOSTED_SINGLE_ATTACK_MULTIPLIER := 8.0
const ACTIVE_SKILL_HEAL_RATIO := 0.20
const ACTIVE_SKILL_BOOSTED_HEAL_RATIO := 0.30
const ACTIVE_SKILL_TIME_BOMB_MULTIPLIER := 10.0
const ACTIVE_SKILL_TIME_BOMB_TURNS := 2
const ACTIVE_SKILL_SLEEP_TURNS := 2
const PVP_DUEL_COMBAT_MODEL := "pvp_duel"
const PVP_DUEL_AI_MAX_PATH_LENGTH := 7
const PVP_DUEL_AI_LINK_STEP_DELAY := 0.14
const PVP_DUEL_AI_ACTION_DELAY := 0.34
const PVP_DUEL_AI_TURN_SETTLE_DELAY := 0.28
const PVP_DUEL_PLAYER_TURN_TRANSITION := 0.45
const PVP_DUEL_RIVAL_TURN_TRANSITION := 0.55
const PVP_DUEL_AI_DEFAULT_CANDIDATE_CAP := 20
const PVP_DUEL_AI_RESPONSE_CANDIDATE_CAP := 6
const PVP_DUEL_AI_COUNTER_WEIGHT := 0.62
const PVP_DUEL_AI_FOLLOWUP_WEIGHT := 0.34
const SHOW_BATTLE_ITEM_TRAY := false

enum BattleState {
	PLAYER_INPUT,
	RESOLVING,
	STAGE_TRANSITION,
	VICTORY,
	DEFEAT,
}

var rng := RandomNumberGenerator.new()
var battle_state: BattleState = BattleState.PLAYER_INPUT

var board_slots: Array[Vector2] = []
var slot_to_column: Dictionary = {}
var slot_to_row: Dictionary = {}
var columns: Array[Array] = []
var slot_tiles: Array = []
var tile_templates: Dictionary = {}
var special_selected_templates: Dictionary = {}
var special_activated_templates: Dictionary = {}
var tile_glow_templates: Dictionary = {}
var gimmick_texture_cache: Dictionary = {}
var gimmick_runtime_template_cache: Dictionary = {}
var attack_fx_texture_cache: Dictionary = {}
var party_entrance_effects_by_profile: Dictionary = {}
var recovered_block_sprite_defs: Dictionary = {}
var recovered_block_sheet_cache: Dictionary = {}
var og_special_block_registry_by_id: Dictionary = {}
var og_special_block_registry_loaded := false

var selected_path: Array[int] = []
var is_dragging := false
var active_shift_slot := -1
var shift_target_slots: Array[int] = []
var active_hammer_slot := -1
var hammer_target_slots: Array[int] = []
var skip_enemy_turn_advance_once := false
var battle_item_skill_block_pending := false
var battle_item_skip_pvp_ai_once := false
var battle_item_tray: Control
var battle_item_buttons: Dictionary = {}
var battle_item_count_labels: Dictionary = {}

var party_health := DEFAULT_PARTY_MAX_HEALTH
var party_max_health := DEFAULT_PARTY_MAX_HEALTH
var party_attack_by_color: Dictionary = DEFAULT_BASE_DAMAGE.duplicate()
var party_display_names: Dictionary = DEFAULT_ELEMENT_LABELS.duplicate()
var current_stage_index := 0
var chest_count := 0
var pending_treasures: Array[Dictionary] = []
var opened_treasures: Array[Dictionary] = []
var stage_treasure_entries: Array[Dictionary] = []
var collected_treasure_stage_indices: Dictionary = {}
var treasure_open_in_progress := false
var world_treasure_pickup_sprite: Sprite2D
var world_treasure_pickup_prompt: Label
var world_treasure_pickup_base_position := Vector2.ZERO
var world_treasure_pickup_entry: Dictionary = {}
var world_treasure_pickup_stage_index := -1
var world_treasure_pickup_waiting := false
var world_treasure_pickup_requested := false
var last_defeated_enemy_global_position := Vector2.ZERO
var has_last_defeated_enemy_position := false
var targeted_enemy_index := -1
var enemies: Array[Dictionary] = []
var first_monster_discovery_popup: CanvasItem
var first_monster_discovery_queue: Array[int] = []
var first_monster_discovery_payloads: Dictionary = {}
var first_monster_discovery_active := false
var boss_dialog_popup: CanvasItem
var boss_dialog_active := false
var boss_dialog_stage_keys: Dictionary = {}
var board_input_lock_dimmer: ColorRect
var board_input_lock_shadow_layer: Node2D
var board_input_lock_shadow_sprites: Array[Sprite2D] = []

var placeholder_root: Sprite2D
var tile_layer: Node2D
var effects_layer: Node2D
var link_line: Line2D
var hud_layer: CanvasLayer
var embedded_preview_overlay_root: Control
var battle_pause_sprite: Sprite2D
var battle_pause_hotspot_button: Button
var battle_menu_overlay: Control
var battle_menu_open := false
var stage_label: Label
var status_label: Label
var link_label: Label
var pvp_duel_turn_tint: ColorRect
var pvp_duel_turn_banner: Label
var pvp_duel_action_label: Label
var party_health_label: Label
var chest_label: Label
var treasure_hud_icon: Sprite2D
var treasure_hud_default_scale := Vector2.ONE
var end_panel: Panel
var end_label: Label
var end_screen_layer: CanvasLayer
var end_screen_root: Node2D
var end_screen_anchor: Sprite2D
var end_screen_background: Sprite2D
var end_screen_dark_background: Sprite2D
var end_screen_bottom_text_background: Sprite2D
var end_screen_skip_background: Sprite2D
var end_screen_skip_visual: Sprite2D
var end_screen_skip_button: Button
var end_screen_victory_banner: Sprite2D
var end_screen_defeat_banner: Sprite2D
var end_screen_reward_card: Sprite2D
var end_screen_white_card_effect: Sprite2D
var end_screen_lightning: Sprite2D
var end_screen_reward_burst: Sprite2D
var end_screen_card_sparkles: Sprite2D
var end_screen_card_gleam: AnimatedSprite2D
var end_screen_summary_label: Label
var end_screen_reward_list_label: Label
var end_screen_treasure_icon: Sprite2D
var end_screen_treasure_open_button: Button
var end_screen_treasure_count_label: Label
var end_screen_treasure_hint_label: Label
var end_screen_chest_reward_reveal: Node
var end_screen_reward_sequence: Node
var end_screen_defaults: Dictionary = {}
var end_screen_skip_pulse_tween: Tween
var treasure_box_texture: Texture2D
var treasure_ticket_texture: Texture2D
var debug_win_button: Button
var debug_combat_panel: Control
var debug_combat_speed_buttons: Array[Button] = []
var debug_combat_speed_multiplier := 1.0
var debug_combat_action_in_progress := false
var returning_to_main_menu := false

var enemy_nodes: Array[Sprite2D] = []
var enemy_bar_nodes: Array[Sprite2D] = []
var enemy_fill_nodes: Array[Sprite2D] = []
var enemy_timer_labels: Array[Label] = []
var enemy_target_labels: Array[Label] = []
var enemy_name_labels: Array[Label] = []
var enemy_default_scales: Array[Vector2] = []
var enemy_default_offsets: Array[Vector2] = []
var party_root: Node2D
var party_nodes: Dictionary = {}
var party_slot_nodes: Array[Sprite2D] = []
var party_slot_rings: Array[Sprite2D] = []
var party_slot_default_textures: Array[Texture2D] = []
var party_slot_cards: Array = []
var party_slot_colors: Array[String] = []
var party_ring_texture_by_color: Dictionary = {}
var party_ring_rotation_by_color: Dictionary = {}
var party_ring_texture_by_dual_key: Dictionary = {}
var party_member_labels: Array[Label] = []
var party_skill_states: Array[Dictionary] = []
var party_passive_states: Array[Dictionary] = []
var party_skill_ready_badges: Array[Label] = []
var party_skill_popup_root: Control
var party_skill_popup_panel: PanelContainer
var party_skill_popup_card_frame: Panel
var party_skill_popup_card_art: TextureRect
var party_skill_popup_rarity_label: Label
var party_skill_popup_name_label: Label
var party_skill_popup_class_label: Label
var party_skill_popup_stats_label: Label
var party_skill_popup_skill_label: Label
var party_skill_popup_detail_label: Label
var party_skill_popup_button: Button
var party_skill_popup_selected_slot := -1
var party_skill_ability_callout_root: Control
var party_skill_ability_callout_tween: Tween

var party_health_fill: Sprite2D
var party_health_fill_position: Vector2
var party_health_fill_scale: Vector2
var party_health_fill_axis := "x"
var party_health_fill_axis_dir := Vector2.RIGHT
var party_health_fill_axis_size := 0.0
var party_health_fill_tween: Tween
var enemy_fill_scales: Array[Vector2] = []
var enemy_fill_positions: Array[Vector2] = []
var enemy_fill_axis_dirs: Array[Vector2] = []
var enemy_fill_axis_sizes: Array[float] = []
var enemy_fill_axes: Array[String] = []
var party_effect_template_sprite: Sprite2D
var party_effect_template_animated: AnimatedSprite2D
var world_root: Node2D
var board_root: Node2D
var effects_root: Node2D
var enemies_root: Node2D
var ui_root: Node2D
var battle_bg_sprite: Sprite2D
var puzzle_parallax_manager: Node2D
var orb_light_template: Sprite2D
var charge_orb_templates_by_color: Dictionary = {}
var sword_effect_template: Sprite2D
var bomb_effect_template: AnimatedSprite2D
var arrow_effect_template: Sprite2D
var boss_fire_effect_root: Sprite2D
var boss_fire_frame_textures: Array[Texture2D] = []
var boss_fire_effect_token := 0
var combo_ui_root: Sprite2D
var combo_digit_template: Sprite2D
var combo_digit_sprites: Array[Sprite2D] = []
var combo_digit_atlas_by_digit: Dictionary = {}
var combo_digit_local_width := 0.0
var bgm_player: AudioStreamPlayer
var first_tile_glow: Sprite2D
var charge_orb_texture: Texture2D
var idle_states: Array[Dictionary] = []
var idle_time := 0.0
var end_reward_exp := 0
var end_reward_gold := 0
var end_rewards_applied := false
var end_granted_rewards: Array[Dictionary] = []
var end_first_clear_bonus := false
var end_perfect_clear_bonus := false
var end_perfect_clear_this_run := false
var battle_stages: Array = []
var battle_config: Dictionary = {}
var battle_reward_config: Dictionary = {}
var return_scene_path := ""
var reward_exp_override := -1
var reward_gold_override := -1
var use_legacy_random_chests := true
var reward_card_granted := false
var reward_card_data: Dictionary = {}
var reward_card_catalog_id := 0
var reward_sequence_played := false
var end_reward_sequence_in_progress := false
var mode_progress_applied := false
var embedded_preview_mode := false
var embedded_preview_battle_config: Dictionary = {}
var embedded_preview_layout_mode := ""
var embedded_preview_viewport_size := Vector2.ZERO
var embedded_preview_overlay_config: Dictionary = {}
var embedded_preview_board_only := false
var configured_start_stage_index := 0
var battle_background_path := ""
var boss_stage_index := -1
var battle_stage_layouts: Array = []
var current_stage_layout: Dictionary = {}
var current_stage_special_kinds: Array[String] = []
var current_stage_random_specials_enabled := true
var current_stage_refill_injection: Dictionary = {}
var current_stage_refill_counter := 0
var current_stage_board_hooks: Dictionary = {}
var current_stage_timeline_hooks: Dictionary = {}
var current_stage_test_tools: Dictionary = {}
var current_stage_refill_sequence_index := 0
var current_stage_opening_board_consumed := false
var current_stage_seed := 0
var current_stage_pre_effect_snapshot: Dictionary = {}
var current_stage_start_snapshot: Dictionary = {}
var party_damage_taken_total := 0
var party_took_damage := false
var party_attack_aura_ratio := 0.0
var party_health_aura_ratio := 0.0
var timed_party_attack_set_ratio := 0.0
var timed_party_attack_set_turns_remaining := 0
var enemy_attack_reduction_ratio := 0.0
var passive_enemy_hp_cut_ratio := 0.0
var passive_enemy_turn_delay_all := 0
var passive_shield_charges := 0
var passive_damage_reduction_ratio := 0.0
var passive_revive_available := false
var passive_revive_ratio := 0.0
var passive_fixed_damage_once := 0
var passive_fixed_damage_available := false
var passive_hp_drain_ratio := 0.0
var passive_conditional_heal_ratio := 0.0
var passive_conditional_heal_available := false
var passive_battle_turn_count := 0
var passive_trigger_counts: Dictionary = {}
var bonus_special_spawn_count := 0
var bonus_bomb_spawn_count := 0
var configured_battle_seed := 0
var configured_fixed_seed_replay := false
var audio_stream_cache: Dictionary = {}
var combat_number_frame_defs_cache: Dictionary = {}
var combat_number_texture_cache: Dictionary = {}
var runtime_stage_command_in_progress := false
var card_catalog = CardCatalogScript.new()
var monster_catalog = MonsterCatalogScript.new()
var opening_intro_played := false
var visual_capture_mode := false
var pvp_duel_enabled := false
var pvp_duel_turn_owner := "player"
var pvp_duel_rival_max_health := 0
var pvp_duel_rival_health := 0
var pvp_duel_slot_max_healths: Array[int] = []
var pvp_duel_debug_capture_state := ""
var pvp_duel_turn_transition_active := false
var pvp_duel_last_defeated_slots: Array[int] = []
var pvp_duel_action_summary := ""
var guild_battle_damage_dealt := 0
var guild_battle_boss_damage_dealt := 0
var worldboss_raid_runtime_enabled := false
var worldboss_raid_runtime_mode := ""
var worldboss_raid_game_mode := 0
var worldboss_raid_state_code := 16
var worldboss_raid_seq := 0
var worldboss_raid_pending_damage := 0
var worldboss_raid_pending_block := 0
var worldboss_raid_visible_damage := 0
var worldboss_raid_visible_block := 0
var worldboss_raid_submitted_total_damage := 0
var worldboss_raid_submitted_total_block := 0
var worldboss_raid_damage_score := 0
var worldboss_raid_block_score := 0
var worldboss_raid_damage_rank := 0
var worldboss_raid_block_rank := 0
var worldboss_raid_raid_first_attack := false
var worldboss_raid_raid_key := ""
var worldboss_raid_friend_code := ""
var worldboss_raid_match_count := 0
var worldboss_raid_match_count_reset := 6
var worldboss_raid_last_endpoint := ""
var worldboss_raid_last_payload: Dictionary = {}
var worldboss_raid_damage_log: Array[Dictionary] = []
var worldboss_raid_event_log: Array[String] = []
var worldboss_raid_runtime_label: Label = null
var worldboss_raid_presentation_root: Control = null
var worldboss_raid_banner_root: Control = null
var worldboss_raid_counter_panel: Control = null
var worldboss_raid_friend_dialog_root: Control = null
var worldboss_raid_presentation_labels: Dictionary = {}
var worldboss_raid_frame_set_cache: Dictionary = {}
var worldboss_raid_frame_texture_cache: Dictionary = {}
var worldboss_raid_production_enabled := false
var worldboss_raid_debug_hud := true
var worldboss_raid_attempt_id := ""
var worldboss_raid_source := ""
var worldboss_raid_time_limit_seconds := 0
var worldboss_raid_time_remaining := 0.0
var worldboss_raid_timer_active := false
var worldboss_raid_result_reason := ""
var worldboss_raid_result_submitted := false
var worldboss_raid_intro_banner_played := false
var worldboss_raid_friend_dialog_visible := false
var worldboss_raid_friend_dialog_text := ""
var worldboss_raid_friend_name := ""
var worldboss_raid_friend_helper_name := ""
var worldboss_raid_friend_portrait_path := ""
var worldboss_raid_friend_helper_card_id := 0
var worldboss_raid_friend_force := 0
var worldboss_phase := "100"
var worldboss_phase_thresholds: Array[int] = [75, 50, 25]
var worldboss_phase_crossed_this_turn: Array[int] = []
var worldboss_shield_value := 0
var worldboss_shield_mitigated_total := 0
var raid_shared_hp_max := 0
var raid_shared_hp_before := 0
var raid_shared_hp_after := 0
var raid_chunk_index := 0
var raid_chunk_crossed := false
var raid_assist_state := ""
var bossraid_helper_cooldown := 0
var bossraid_helper_cooldown_reset := 6
var bossraid_helper_attack_ready := false
var bossraid_helper_attack_count := 0
var bossraid_last_helper_action := ""
var bossraid_pending_friend_points := 0
var bossraid_total_friend_points := 0


func _ready() -> void:
	rng.randomize()
	battle_state = BattleState.RESOLVING
	_setup_scene_references()
	_load_battle_config()
	_load_party_state()
	_apply_embedded_preview_layout()
	_setup_runtime_nodes()
	_setup_win_combat_button()
	_apply_embedded_preview_hud_presentation()
	_setup_idle_motion()
	_collect_board_slots()
	_cache_tile_templates()
	_load_stage(_initial_stage_index(), false)
	_set_stage_actor_roots_visible(false)
	_update_link_visuals()
	_update_hud()
	_update_party_health_bar(false)
	if visual_capture_mode:
		_set_stage_actor_roots_visible(true)
		if enemies_root != null:
			enemies_root.visible = true
		_set_enemy_stage_ui_visible(true)
		battle_state = BattleState.PLAYER_INPUT
		return
	_set_stage_actor_roots_visible(false)
	await _run_stage_start_sequence(true, "", false)
	await _play_empty_stage_transition(INITIAL_STAGE_EMPTY_TRANSITION_DURATION)
	_play_sound(SOUND_BOARD_START, -6.0)
	await _play_opening_battle_intro(true)
	await _play_worldboss_raid_intro_banner_if_needed()
	await _play_stage_intro_quotes_if_needed()
	await _play_pending_first_monster_discoveries()
	if battle_state != BattleState.VICTORY and battle_state != BattleState.DEFEAT:
		_begin_player_turn()


func _exit_tree() -> void:
	_abandon_pending_battle_mode_match_if_needed()
	_debug_reset_combat_speed()
	if end_screen_skip_pulse_tween != null and end_screen_skip_pulse_tween.is_valid():
		end_screen_skip_pulse_tween.kill()
	end_screen_skip_pulse_tween = null
	if party_health_fill_tween != null and party_health_fill_tween.is_valid():
		party_health_fill_tween.kill()
	party_health_fill_tween = null
	_hide_party_skill_popup()
	_debug_close_combat_debug_panel()
	_clear_world_treasure_pickup()
	if end_screen_reward_card != null:
		end_screen_reward_card.texture = null
	if end_screen_treasure_icon != null:
		end_screen_treasure_icon.texture = null
	if party_skill_popup_card_art != null:
		party_skill_popup_card_art.texture = null
	CardFacePortraitScript.clear_shared_caches()
	_release_runtime_template_caches()
	worldboss_raid_presentation_labels.clear()
	worldboss_raid_frame_texture_cache.clear()
	worldboss_raid_presentation_root = null
	worldboss_raid_banner_root = null
	worldboss_raid_counter_panel = null
	worldboss_raid_friend_dialog_root = null
	if end_screen_chest_reward_reveal != null and is_instance_valid(end_screen_chest_reward_reveal):
		if end_screen_chest_reward_reveal.has_method("release_cached_resources"):
			end_screen_chest_reward_reveal.call("release_cached_resources")
	end_granted_rewards.clear()
	pending_treasures.clear()
	opened_treasures.clear()
	gimmick_texture_cache.clear()
	gimmick_runtime_template_cache.clear()
	attack_fx_texture_cache.clear()
	audio_stream_cache.clear()
	if card_catalog != null and card_catalog.has_method("clear_runtime_caches"):
		card_catalog.call("clear_runtime_caches")


func _release_runtime_template_caches() -> void:
	tile_templates.clear()
	special_selected_templates.clear()
	special_activated_templates.clear()
	tile_glow_templates.clear()
	combo_digit_atlas_by_digit.clear()
	charge_orb_templates_by_color.clear()
	recovered_block_sheet_cache.clear()
	charge_orb_texture = null
	if bomb_effect_template != null and is_instance_valid(bomb_effect_template) and not bomb_effect_template.is_inside_tree():
		bomb_effect_template.free()
	bomb_effect_template = null
	if arrow_effect_template != null and is_instance_valid(arrow_effect_template) and not arrow_effect_template.is_inside_tree():
		arrow_effect_template.free()
	arrow_effect_template = null


func _abandon_pending_battle_mode_match_if_needed() -> void:
	if embedded_preview_mode or mode_progress_applied:
		return
	if str(battle_config.get("mode_tag", "")).strip_edges().to_lower() != "battle":
		return
	if battle_state == BattleState.VICTORY or battle_state == BattleState.DEFEAT:
		return
	var state := _game_state()
	if state == null or not state.has_method("abandon_battle_mode_match"):
		return
	var meta := _battle_mode_meta_from_config()
	var match_id := str(battle_config.get("match_id", meta.get("match_id", ""))).strip_edges()
	if match_id == "":
		return
	state.abandon_battle_mode_match(match_id, "battle_scene_exit")


func configure_visual_capture_mode(enabled: bool = true) -> void:
	visual_capture_mode = enabled


func configure_embedded_preview(config: Dictionary) -> void:
	embedded_preview_mode = true
	embedded_preview_battle_config = config.duplicate(true)
	embedded_preview_layout_mode = String(config.get("preview_layout_mode", "")).strip_edges()
	var preview_size_variant: Variant = config.get("preview_viewport_size", {})
	if preview_size_variant is Dictionary:
		var preview_dict := preview_size_variant as Dictionary
		embedded_preview_viewport_size = Vector2(
			float(preview_dict.get("x", EMBEDDED_PREVIEW_DESKTOP_DEFAULT_SIZE.x)),
			float(preview_dict.get("y", EMBEDDED_PREVIEW_DESKTOP_DEFAULT_SIZE.y))
		)
	elif preview_size_variant is Vector2:
		embedded_preview_viewport_size = preview_size_variant
	else:
		embedded_preview_viewport_size = EMBEDDED_PREVIEW_DESKTOP_DEFAULT_SIZE


func debug_gimmick_runtime_registry_state(type_id: int) -> Dictionary:
	var row := _registry_row_for_gimmick_type(type_id)
	var art_key := String(row.get("art_key", ""))
	var states: Array[String] = []
	if GIMMICK_RUNTIME_ART_BY_KEY.has(art_key):
		for key in (GIMMICK_RUNTIME_ART_BY_KEY[art_key] as Dictionary).keys():
			states.append(String(key))
	return {
		"type_id": type_id,
		"registry_id": String(GIMMICK_REGISTRY_ID_BY_TYPE.get(type_id, "")),
		"art_key": art_key,
		"implementation_status": String(row.get("implementation_status", "")),
		"states": states,
		"registry_loaded": og_special_block_registry_loaded,
	}


func debug_open_visual_target(target_id: String, options: Dictionary = {}) -> bool:
	var normalized := target_id.strip_edges().to_lower()
	match normalized:
		"battle_victory":
			_debug_prepare_visual_end_screen(true, options)
			return true
		"battle_defeat":
			_debug_prepare_visual_end_screen(false, options)
			return true
		"battle_pvp_duel":
			return _debug_open_pvp_duel_visual_target(options)
		"party_skill_popup":
			var slot_index := clampi(int(options.get("slot_index", 0)), 0, max(party_slot_cards.size() - 1, 0))
			_show_party_skill_popup(slot_index)
			return _party_skill_popup_is_open()
		_:
			return false


func debug_visual_target_ready(target_id: String) -> bool:
	var normalized := target_id.strip_edges().to_lower()
	match normalized:
		"battle_victory":
			return battle_state == BattleState.VICTORY and _debug_end_screen_visible()
		"battle_defeat":
			return battle_state == BattleState.DEFEAT and _debug_end_screen_visible()
		"battle_pvp_duel":
			return _debug_pvp_duel_visual_target_ready()
		"party_skill_popup":
			return _party_skill_popup_is_open()
		_:
			return false


func _debug_open_pvp_duel_visual_target(options: Dictionary = {}) -> bool:
	_hide_party_skill_popup()
	_hide_battle_menu()
	_debug_close_combat_debug_panel()
	_clear_link()
	_debug_ensure_pvp_duel_preview_state()
	_debug_clear_pvp_duel_capture_fx()
	pvp_duel_debug_capture_state = str(options.get("duel_capture_state", "player_turn")).strip_edges().to_lower()
	if pvp_duel_debug_capture_state == "":
		pvp_duel_debug_capture_state = "player_turn"
	_set_stage_actor_roots_visible(true)
	if enemies_root != null:
		enemies_root.visible = true
	_set_enemy_stage_ui_visible(true)
	match pvp_duel_debug_capture_state:
		"turn_transition":
			pvp_duel_turn_owner = "rival"
			battle_state = BattleState.RESOLVING
			_debug_prepare_pvp_duel_turn_transition_capture()
		"ai_draw":
			pvp_duel_turn_owner = "rival"
			battle_state = BattleState.RESOLVING
			_debug_prepare_pvp_duel_ai_draw()
		"post_ai_attack":
			pvp_duel_turn_owner = "player"
			battle_state = BattleState.PLAYER_INPUT
			party_health = clampi(int(options.get("party_health", party_max_health - maxi(int(round(float(party_max_health) * 0.28)), 1))), 1, party_max_health)
			_flash_status("%s found a line." % _pvp_duel_rival_name())
			_update_hud()
			_update_party_health_bar(false)
		"rival_down":
			pvp_duel_turn_owner = "player"
			battle_state = BattleState.PLAYER_INPUT
			_debug_prepare_pvp_duel_rival_down_capture()
		"minimax":
			pvp_duel_turn_owner = "rival"
			battle_state = BattleState.RESOLVING
			_debug_prepare_pvp_duel_minimax_capture()
		"victory":
			pvp_duel_rival_health = 0
			_debug_prepare_visual_end_screen(true, options)
		"defeat":
			party_health = 0
			_debug_prepare_visual_end_screen(false, options)
		_:
			pvp_duel_debug_capture_state = "player_turn"
			pvp_duel_turn_owner = "player"
			battle_state = BattleState.PLAYER_INPUT
			_flash_status("Your turn.")
			_update_hud()
	return true


func _debug_pvp_duel_visual_target_ready() -> bool:
	match pvp_duel_debug_capture_state:
		"turn_transition":
			return pvp_duel_enabled and pvp_duel_turn_transition_active and pvp_duel_turn_banner != null and pvp_duel_turn_banner.visible and pvp_duel_turn_tint != null and pvp_duel_turn_tint.visible
		"ai_draw":
			return pvp_duel_enabled and (not selected_path.is_empty() or active_hammer_slot != -1 or active_shift_slot != -1)
		"post_ai_attack":
			return pvp_duel_enabled and battle_state == BattleState.PLAYER_INPUT and party_health < party_max_health
		"rival_down":
			return pvp_duel_enabled and not pvp_duel_last_defeated_slots.is_empty()
		"minimax":
			return pvp_duel_enabled and pvp_duel_turn_owner == "rival" and (not selected_path.is_empty() or active_hammer_slot != -1 or active_shift_slot != -1)
		"victory":
			return battle_state == BattleState.VICTORY and _debug_end_screen_visible()
		"defeat":
			return battle_state == BattleState.DEFEAT and _debug_end_screen_visible()
		_:
			return pvp_duel_enabled and battle_state == BattleState.PLAYER_INPUT


func _debug_ensure_pvp_duel_preview_state() -> void:
	pvp_duel_enabled = true
	_ensure_pvp_duel_board_ready_for_capture()
	if battle_config.get("battle_mode", {}) is not Dictionary:
		battle_config["battle_mode"] = {}
	var duel_meta := (battle_config.get("battle_mode", {}) as Dictionary).duplicate(true)
	duel_meta["combat_model"] = PVP_DUEL_COMBAT_MODEL
	if not duel_meta.has("rival_name"):
		duel_meta["rival_name"] = "Arena Rival"
	battle_config["battle_mode"] = duel_meta
	use_legacy_random_chests = false
	if pvp_duel_rival_max_health <= 0:
		_initialize_pvp_duel_health_from_stage()
	if pvp_duel_rival_max_health <= 0:
		pvp_duel_rival_max_health = maxi(party_max_health, DEFAULT_PARTY_MAX_HEALTH)
	if pvp_duel_rival_health <= 0:
		pvp_duel_rival_health = pvp_duel_rival_max_health
	_update_hud()


func _debug_clear_pvp_duel_capture_fx() -> void:
	pvp_duel_turn_transition_active = false
	pvp_duel_last_defeated_slots.clear()
	pvp_duel_action_summary = ""
	if pvp_duel_turn_tint != null:
		pvp_duel_turn_tint.visible = false
		pvp_duel_turn_tint.modulate = Color(1.0, 1.0, 1.0, 0.0)
	if pvp_duel_turn_banner != null:
		pvp_duel_turn_banner.scale = Vector2.ONE
		pvp_duel_turn_banner.modulate = Color.WHITE


func _debug_prepare_pvp_duel_turn_transition_capture() -> void:
	_update_hud()
	pvp_duel_turn_transition_active = true
	if pvp_duel_turn_banner != null:
		pvp_duel_turn_banner.visible = true
		pvp_duel_turn_banner.scale = Vector2(1.12, 1.12)
		pvp_duel_turn_banner.modulate = Color.WHITE
	if pvp_duel_turn_tint != null:
		pvp_duel_turn_tint.visible = true
		pvp_duel_turn_tint.color = Color(1.0, 0.42, 0.12, 0.28)
		pvp_duel_turn_tint.modulate = Color.WHITE
	_set_pvp_duel_action_summary("%s TAKES TURN" % _pvp_duel_rival_name().to_upper())
	_flash_status("%s takes the board." % _pvp_duel_rival_name())


func _debug_prepare_pvp_duel_rival_down_capture() -> void:
	_update_hud()
	if enemies.is_empty():
		return
	var down_index := 0
	var enemy := enemies[down_index] as Dictionary
	enemy["health"] = 0
	enemy["alive"] = false
	enemies[down_index] = enemy
	pvp_duel_last_defeated_slots = [down_index]
	targeted_enemy_index = _pvp_duel_next_living_target_from(down_index)
	if down_index < enemy_nodes.size():
		var node := enemy_nodes[down_index]
		if node != null:
			node.visible = false
	if down_index < enemy_bar_nodes.size():
		enemy_bar_nodes[down_index].visible = false
	if down_index < enemy_fill_nodes.size():
		enemy_fill_nodes[down_index].visible = false
	_set_pvp_duel_action_summary("%s KO" % _pvp_duel_slot_label(down_index, enemy))
	_flash_status("%s slot is down." % str(enemy.get("name", "Rival")))
	_update_hud()


func _debug_prepare_pvp_duel_minimax_capture() -> void:
	_debug_seed_pvp_duel_minimax_board()
	var plan := _pvp_duel_ai_choose_plan()
	match str(plan.get("type", "")):
		"hammer":
			_enter_hammer_selection(int(plan.get("source_slot", -1)))
		"shift":
			_enter_shift_selection(int(plan.get("source_slot", -1)))
		"path":
			selected_path = _typed_int_array(plan.get("path", []))
			is_dragging = false
			_update_link_visuals()
	pvp_duel_turn_owner = "rival"
	_set_pvp_duel_action_summary(_pvp_duel_plan_summary(plan))
	_flash_status("%s sees the deeper line." % _pvp_duel_rival_name())
	_update_hud()


func _debug_seed_pvp_duel_minimax_board() -> void:
	if slot_tiles.size() < 6:
		return
	for slot_index in slot_tiles.size():
		var kind: String = TILE_BLUE if slot_index < 3 else TILE_YELLOW
		_set_tile_kind(slot_tiles[slot_index], kind, false)
	var special_path := _debug_find_pvp_duel_adjacent_path([])
	if special_path.size() < 3:
		special_path = [3, 4, 5]
	for index in special_path.size():
		var slot_index := special_path[index]
		if slot_index < 0 or slot_index >= slot_tiles.size():
			continue
		var kind := TILE_BOMB if index == 1 else TILE_RED
		_set_tile_kind(slot_tiles[slot_index], kind, index == 1)
	_refresh_tile_visuals()


func _debug_find_pvp_duel_adjacent_path(reserved: Array) -> Array[int]:
	var reserved_lookup := {}
	for value in reserved:
		reserved_lookup[int(value)] = true
	for start_slot in slot_tiles.size():
		if reserved_lookup.has(start_slot):
			continue
		var path := _debug_find_pvp_duel_adjacent_path_from([start_slot], reserved_lookup)
		if path.size() >= 3:
			return path
	return []


func _debug_find_pvp_duel_adjacent_path_from(path: Array[int], reserved_lookup: Dictionary) -> Array[int]:
	if path.size() >= 3:
		return path
	var last_slot := path[path.size() - 1]
	for neighbor in _adjacent_slots(last_slot):
		if path.has(neighbor) or reserved_lookup.has(neighbor):
			continue
		var next_path: Array[int] = path.duplicate()
		next_path.append(neighbor)
		var found := _debug_find_pvp_duel_adjacent_path_from(next_path, reserved_lookup)
		if found.size() >= 3:
			return found
	return []


func _ensure_pvp_duel_board_ready_for_capture() -> void:
	if board_slots.is_empty():
		return
	if slot_tiles.size() == board_slots.size() and _board_has_available_turn_action():
		return
	_clear_board_tiles()
	slot_tiles.resize(board_slots.size())
	for slot_index in board_slots.size():
		var kind: String = BASIC_TILE_KINDS[slot_index % BASIC_TILE_KINDS.size()]
		slot_tiles[slot_index] = _create_tile_state(kind, slot_index, false)
	_refresh_tile_visuals()


func _debug_prepare_pvp_duel_ai_draw() -> void:
	var plan := _pvp_duel_ai_choose_plan()
	match str(plan.get("type", "")):
		"hammer":
			_enter_hammer_selection(int(plan.get("source_slot", -1)))
			_set_pvp_duel_action_summary(_pvp_duel_plan_summary(plan))
			_flash_status("%s lines up a hammer." % _pvp_duel_rival_name())
		"shift":
			_enter_shift_selection(int(plan.get("source_slot", -1)))
			_set_pvp_duel_action_summary(_pvp_duel_plan_summary(plan))
			_flash_status("%s studies a shift." % _pvp_duel_rival_name())
		"path":
			var path: Array[int] = _typed_int_array(plan.get("path", []))
			selected_path = path
			is_dragging = false
			_update_link_visuals()
			_set_pvp_duel_action_summary(_pvp_duel_plan_summary(plan))
			_flash_status("%s draws a path." % _pvp_duel_rival_name())
		_:
			_set_pvp_duel_action_summary("%s WAITS" % _pvp_duel_rival_name().to_upper())
			_flash_status("%s waits for a board reset." % _pvp_duel_rival_name())
	_update_hud()


func _debug_prepare_visual_end_screen(victory: bool, options: Dictionary = {}) -> void:
	_hide_party_skill_popup()
	_hide_battle_menu()
	_debug_close_combat_debug_panel()
	_debug_reset_combat_speed()
	reward_sequence_played = true
	end_reward_sequence_in_progress = false
	battle_state = BattleState.VICTORY if victory else BattleState.DEFEAT
	end_reward_exp = max(int(options.get("exp", 320 if victory else 0)), 0)
	end_reward_gold = max(int(options.get("gold", 5400 if victory else 0)), 0)
	end_rewards_applied = true
	end_first_clear_bonus = victory and _safe_bool(options.get("first_clear", true))
	end_perfect_clear_bonus = victory and _safe_bool(options.get("perfect_clear", true))
	end_perfect_clear_this_run = end_perfect_clear_bonus
	reward_card_granted = false
	reward_card_data = {}
	reward_card_catalog_id = 0
	end_granted_rewards.clear()
	pending_treasures.clear()
	opened_treasures.clear()
	_debug_configure_capture_end_rewards(victory, options)
	if end_screen_chest_reward_reveal != null and is_instance_valid(end_screen_chest_reward_reveal):
		end_screen_chest_reward_reveal.visible = false
	var reward_sequence := find_child("BattleRewardSequence", true, false)
	if reward_sequence is CanvasItem:
		(reward_sequence as CanvasItem).visible = false
	_refresh_end_reward_text(victory)
	if end_screen_root != null:
		_show_art_end_screen(victory)
		_debug_apply_capture_end_screen_variant(victory, options)
	else:
		_show_fallback_end_panel(victory)


func _debug_end_screen_visible() -> bool:
	if end_screen_root != null and is_instance_valid(end_screen_root) and end_screen_root.visible:
		return true
	return end_panel != null and is_instance_valid(end_panel) and end_panel.visible


func _debug_configure_capture_end_rewards(victory: bool, options: Dictionary) -> void:
	if not victory:
		return
	_debug_append_capture_entries(options.get("granted_rewards", []), end_granted_rewards)
	var granted_reward_count: int = max(_safe_int(options.get("granted_reward_count", 0), 0), 0)
	if end_granted_rewards.is_empty() and granted_reward_count > 0:
		for reward_entry in _debug_sample_granted_rewards(granted_reward_count):
			end_granted_rewards.append(reward_entry)
	_debug_append_capture_entries(options.get("pending_treasures", []), pending_treasures)
	var pending_treasure_count: int = max(_safe_int(options.get("pending_treasure_count", options.get("treasure_count", 0)), 0), 0)
	if pending_treasures.is_empty() and pending_treasure_count > 0:
		for treasure_entry in _debug_sample_treasures(pending_treasure_count):
			pending_treasures.append(treasure_entry)
	_debug_append_capture_entries(options.get("opened_treasures", []), opened_treasures)
	if opened_treasures.is_empty():
		var opened_treasure_count: int = clampi(_safe_int(options.get("opened_treasure_count", 0), 0), 0, pending_treasures.size())
		for treasure_index in range(opened_treasure_count):
			opened_treasures.append((pending_treasures[treasure_index] as Dictionary).duplicate(true))
	if _debug_should_show_capture_reward_card(options):
		reward_card_data = _debug_resolve_capture_reward_card(options)
		reward_card_catalog_id = _safe_int(reward_card_data.get("catalog_id", reward_card_data.get("id", reward_card_data.get("asset_id", 0))), 0)
		reward_card_granted = not reward_card_data.is_empty()
		_debug_apply_capture_reward_card_texture()


func _debug_apply_capture_end_screen_variant(victory: bool, options: Dictionary) -> void:
	if not victory or end_screen_root == null:
		return
	if not _debug_should_show_capture_reward_card(options):
		_layout_end_reward_labels()
		_refresh_end_screen_treasure_ui()
		return
	var has_reward_card := not reward_card_data.is_empty() and end_screen_reward_card != null and end_screen_reward_card.texture != null
	_show_end_item(end_screen_reward_card, has_reward_card)
	var show_reward_fx: bool = has_reward_card and _safe_bool(options.get("show_reward_card_fx", true))
	_show_end_item(end_screen_reward_burst, show_reward_fx)
	if end_screen_reward_burst != null:
		end_screen_reward_burst.modulate = Color(1.0, 1.0, 1.0, 0.75 if show_reward_fx else 1.0)
	_show_end_item(end_screen_card_sparkles, show_reward_fx)
	if end_screen_card_sparkles != null:
		end_screen_card_sparkles.modulate = Color(1.0, 1.0, 1.0, 1.0 if show_reward_fx else 0.0)
	_show_end_item(end_screen_white_card_effect, false)
	_force_hide_lightning()
	if end_screen_card_gleam != null:
		end_screen_card_gleam.stop()
		end_screen_card_gleam.frame = 0
		end_screen_card_gleam.visible = show_reward_fx
		if show_reward_fx:
			_fit_card_gleam_to_current_frame()
	_layout_end_reward_labels()
	_refresh_end_screen_treasure_ui()


func _debug_should_show_capture_reward_card(options: Dictionary) -> bool:
	if options.has("show_reward_card"):
		return _safe_bool(options.get("show_reward_card", false))
	var reward_card_variant: Variant = options.get("reward_card", null)
	if reward_card_variant is bool:
		return reward_card_variant
	if reward_card_variant is Dictionary and not (reward_card_variant as Dictionary).is_empty():
		return true
	if _safe_int(options.get("reward_card_catalog_id", 0), 0) > 0:
		return true
	if not str(options.get("reward_card_name", "")).strip_edges().is_empty():
		return true
	var variant: String = str(options.get("variant", options.get("end_screen_variant", ""))).strip_edges().to_lower()
	return ["card", "reward_card", "card_reveal", "full"].has(variant)


func _debug_resolve_capture_reward_card(options: Dictionary) -> Dictionary:
	var reward_card_variant: Variant = options.get("reward_card", {})
	if reward_card_variant is Dictionary and not (reward_card_variant as Dictionary).is_empty():
		var reward_card := (reward_card_variant as Dictionary).duplicate(true)
		var catalog_id: int = _safe_int(reward_card.get("catalog_id", reward_card.get("id", reward_card.get("asset_id", 0))), 0)
		if catalog_id > 0:
			var catalog_card := card_catalog.find_card_by_id(catalog_id)
			if not catalog_card.is_empty():
				return catalog_card
		var reward_card_name: String = str(reward_card.get("name", "")).strip_edges()
		if reward_card_name != "":
			var named_card := card_catalog.find_card_by_name(reward_card_name)
			if not named_card.is_empty():
				return named_card
		return reward_card
	var requested_catalog_id: int = _safe_int(options.get("reward_card_catalog_id", 0), 0)
	if requested_catalog_id > 0:
		var catalog_card := card_catalog.find_card_by_id(requested_catalog_id)
		if not catalog_card.is_empty():
			return catalog_card
	var requested_name: String = str(options.get("reward_card_name", "")).strip_edges()
	if requested_name != "":
		var named_card := card_catalog.find_card_by_name(requested_name)
		if not named_card.is_empty():
			return named_card
	return card_catalog.find_card_by_id(117)


func _debug_apply_capture_reward_card_texture() -> void:
	if end_screen_reward_card == null:
		return
	end_screen_reward_card.texture = null
	if reward_card_data.is_empty():
		return
	var reward_texture := card_catalog.get_texture_for_level(reward_card_data, "base")
	if reward_texture != null:
		end_screen_reward_card.texture = reward_texture


func _debug_append_capture_entries(source: Variant, destination: Array[Dictionary]) -> void:
	if source is not Array:
		return
	for entry_variant: Variant in source:
		if entry_variant is Dictionary and not (entry_variant as Dictionary).is_empty():
			destination.append((entry_variant as Dictionary).duplicate(true))


func _debug_sample_treasures(count: int) -> Array[Dictionary]:
	var sample_pool: Array[Dictionary] = [
		{
			"type": 1,
			"label": "Random Box",
			"amount": 1,
			"source": "treasure",
		},
		{
			"type": 100,
			"label": "King Gem",
			"amount": 25,
			"source": "treasure",
			"grant_kind": "profile_counter",
			"profile_key": "gems",
		},
		{
			"type": 100,
			"label": "Battle Coin",
			"amount": 650,
			"source": "treasure",
			"grant_kind": "profile_counter",
			"profile_key": "battle_coin",
		},
		{
			"type": 100,
			"label": "Gold Ticket",
			"amount": 1,
			"source": "treasure",
			"grant_kind": "equipment_item",
			"item_id": 1001,
		},
	]
	var entries: Array[Dictionary] = []
	for entry_index in range(max(count, 0)):
		entries.append((sample_pool[entry_index % sample_pool.size()] as Dictionary).duplicate(true))
	return entries


func _debug_sample_granted_rewards(count: int) -> Array[Dictionary]:
	var sample_pool: Array[Dictionary] = [
		{
			"label": "Battle Coin",
			"amount": 600,
			"source": "repeatable",
			"grant_kind": "profile_counter",
			"profile_key": "battle_coin",
		},
		{
			"label": "King Gem",
			"amount": 30,
			"source": "bonus",
			"grant_kind": "profile_counter",
			"profile_key": "gems",
		},
		{
			"label": "Gold Ticket",
			"amount": 1,
			"source": "event",
			"grant_kind": "equipment_item",
			"item_id": 1001,
		},
		{
			"label": "Random Box",
			"amount": 1,
			"source": "seasonal",
		},
	]
	var entries: Array[Dictionary] = []
	for entry_index in range(max(count, 0)):
		entries.append((sample_pool[entry_index % sample_pool.size()] as Dictionary).duplicate(true))
	return entries


func _initial_stage_index() -> int:
	if battle_stages.is_empty():
		return 0
	return clampi(configured_start_stage_index, 0, battle_stages.size() - 1)


func _resolve_configured_start_stage_index(config: Dictionary, stage_count: int) -> int:
	if stage_count <= 0:
		return 0
	for key in [
		"start_stage_index",
		"start_wave_index",
		"selected_stage_index",
		"selected_wave_index",
		"preview_start_stage_index",
		"preview_start_wave_index",
	]:
		if config.has(key):
			return clampi(int(config.get(key, 0)), 0, stage_count - 1)
	for key in [
		"start_stage_number",
		"start_wave_number",
		"selected_stage_number",
		"selected_wave_number",
		"preview_start_stage_number",
		"preview_start_wave_number",
	]:
		if config.has(key):
			return clampi(int(config.get(key, 1)) - 1, 0, stage_count - 1)
	var test_tools := _battle_test_tools_config(config)
	for key in [
		"start_stage_index",
		"start_wave_index",
		"selected_stage_index",
		"selected_wave_index",
		"start_wave",
		"start_at_wave",
	]:
		if test_tools.has(key):
			return clampi(int(test_tools.get(key, 0)), 0, stage_count - 1)
	for key in [
		"start_stage_number",
		"start_wave_number",
		"selected_stage_number",
		"selected_wave_number",
	]:
		if test_tools.has(key):
			return clampi(int(test_tools.get(key, 1)) - 1, 0, stage_count - 1)
	if _safe_bool(test_tools.get("skip_to_boss_on_start", test_tools.get("skip_to_boss", false))):
		return clampi(boss_stage_index if boss_stage_index >= 0 else stage_count - 1, 0, stage_count - 1)
	return 0


func _preview_config_flag(config: Dictionary, primary_key: String, fallback_key: String = "") -> bool:
	if config.has(primary_key):
		return _safe_bool(config.get(primary_key, false))
	if fallback_key != "" and config.has(fallback_key):
		return _safe_bool(config.get(fallback_key, false))
	return false


func _sanitize_embedded_preview_overlay_config(source_variant: Variant) -> Dictionary:
	var config := EMBEDDED_PREVIEW_OVERLAY_DEFAULTS.duplicate(true)
	if source_variant is bool:
		config["enabled"] = _safe_bool(source_variant)
		return config
	if source_variant is not Dictionary:
		return config
	var source := source_variant as Dictionary
	config["enabled"] = _safe_bool(source.get("enabled", true))
	for key in [
		"show_board_bounds",
		"show_board_slots",
		"show_party_lanes",
		"show_enemy_lanes",
		"show_labels",
	]:
		if source.has(key):
			config[key] = _safe_bool(source.get(key, config[key]))
	return config


func _process(delta: float) -> void:
	idle_time += delta
	_update_idle_motion()
	_update_rainbow_spin(delta)
	_update_world_treasure_pickup_bob()
	_update_worldboss_raid_mode_timer(delta)
	_layout_battle_pause_hotspot()
	_refresh_board_input_lock_dimmer()
	if _party_skill_popup_is_open():
		_layout_party_skill_popup()


func _use_direct_mobile_touch() -> bool:
	return OS.has_feature("mobile")


func _input(event: InputEvent) -> void:
	if _handle_battle_menu_input(event):
		get_viewport().set_input_as_handled()
		return
	if _handle_world_treasure_input(event):
		get_viewport().set_input_as_handled()
		return
	if _handle_test_tool_input(event):
		get_viewport().set_input_as_handled()
		return
	if _handle_party_skill_popup_key_input(event):
		get_viewport().set_input_as_handled()
		return
	if battle_state != BattleState.VICTORY and battle_state != BattleState.DEFEAT:
		return
	if treasure_open_in_progress:
		return
	if end_reward_sequence_in_progress:
		return
	if not _use_direct_mobile_touch() and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and not event.is_echo():
		if _is_end_screen_skip_point(event.position):
			get_viewport().set_input_as_handled()
			_return_to_main_menu()
		return
	if event is InputEventScreenTouch and event.pressed:
		if _is_end_screen_skip_point(event.position):
			get_viewport().set_input_as_handled()
			_return_to_main_menu()
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_return_to_main_menu()


func _setup_scene_references() -> void:
	world_root = get_node("World") as Node2D
	board_root = get_node("Board") as Node2D
	effects_root = get_node("Effects") as Node2D
	enemies_root = get_node("Enemies") as Node2D
	ui_root = get_node("UI") as Node2D
	battle_pause_sprite = get_node_or_null("top right battle pause button") as Sprite2D
	battle_bg_sprite = get_node_or_null("World/BattleBg") as Sprite2D
	puzzle_parallax_manager = get_node_or_null("PuzzleParallaxManager") as Node2D
	end_screen_root = get_node_or_null("WIP") as Node2D
	placeholder_root = get_node("Board/PLaceholder battle tiles") as Sprite2D
	party_health_fill = get_node("UI/UI_partyhealth this part is the bar that moves from taking dmg or healing") as Sprite2D
	treasure_hud_icon = get_node_or_null("UI/UI_smalllockedchestICON this chest is places under the party health bar when they unlock a chest") as Sprite2D
	if treasure_hud_icon != null:
		treasure_hud_default_scale = treasure_hud_icon.scale
		treasure_hud_icon.visible = false
	party_health_fill_position = party_health_fill.position
	party_health_fill_scale = party_health_fill.scale
	_configure_party_health_fill()
	party_root = get_node("Party") as Node2D
	party_slot_nodes = [
		get_node("Party/Unit001 party warrior") as Sprite2D,
		get_node("Party/Unit013 party mage") as Sprite2D,
		get_node("Party/Unit017 party archer") as Sprite2D,
		get_node("Party/Unit037 party rogue") as Sprite2D,
	]
	var ring_red := get_node("Party/redpartymember ground ring") as Sprite2D
	var ring_blue := get_node("Party/bluepartymember ground ring") as Sprite2D
	var ring_green := get_node("Party/Greenpartymember ground ring") as Sprite2D
	var ring_yellow := get_node("Party/yellowpartymember ground ring") as Sprite2D
	party_slot_rings = [
		ring_red,
		ring_blue,
		ring_green,
		ring_yellow,
	]
	party_slot_default_textures.clear()
	for party_node in party_slot_nodes:
		party_slot_default_textures.append(party_node.texture if party_node != null else null)
	party_ring_texture_by_color = {
		TILE_RED: ring_red.texture if ring_red != null else null,
		TILE_BLUE: ring_blue.texture if ring_blue != null else null,
		TILE_GREEN: ring_green.texture if ring_green != null else null,
		TILE_YELLOW: ring_yellow.texture if ring_yellow != null else null,
	}
	party_ring_rotation_by_color = {
		TILE_RED: ring_red.rotation if ring_red != null else 0.0,
		TILE_BLUE: ring_blue.rotation if ring_blue != null else 0.0,
		TILE_GREEN: ring_green.rotation if ring_green != null else 0.0,
		TILE_YELLOW: ring_yellow.rotation if ring_yellow != null else 0.0,
	}
	_rebuild_party_color_index()
	party_effect_template_sprite = get_node_or_null("Templates/Skilleffect2") as Sprite2D
	party_effect_template_animated = get_node("Templates/animatedeffect when a tile is broken this animation plays over each party member that was powered up by their respective colors breaking_") as AnimatedSprite2D
	orb_light_template = get_node("Effects/orb light") as Sprite2D
	_cache_charge_orb_templates()
	_cache_party_entrance_effect_templates()
	sword_effect_template = get_node("Effects/SwordTile effect") as Sprite2D
	combo_ui_root = get_node_or_null("Combat Combo number") as Sprite2D
	combo_digit_template = get_node_or_null("Combat Combo number/number") as Sprite2D
	_setup_special_effect_templates()
	_setup_boss_fire_effect_frames()
	_setup_combo_ui()
	if party_effect_template_sprite != null:
		party_effect_template_sprite.visible = false
	party_effect_template_animated.visible = false
	orb_light_template.visible = false
	for child in orb_light_template.get_children():
		if child is CanvasItem:
			(child as CanvasItem).visible = false
	sword_effect_template.visible = false
	_setup_end_screen_references()

	enemy_nodes = [
		get_node("Enemies/Monster001") as Sprite2D,
		get_node("Enemies/Monster002") as Sprite2D,
		get_node("Enemies/Monster003") as Sprite2D,
	]
	enemy_bar_nodes = [
		get_node("Enemies/UI_enemyHPbsr") as Sprite2D,
		get_node("Enemies/UI_enemyHPbsr2") as Sprite2D,
		get_node("Enemies/UI_enemyHPbsr3") as Sprite2D,
	]
	enemy_fill_nodes = [
		get_node("Enemies/UI_enemyHP moving bar goes down fromm right to left") as Sprite2D,
		get_node("Enemies/UI_enemyHP moving bar goes down fromm right to left2") as Sprite2D,
		get_node("Enemies/UI_enemyHP moving bar goes down fromm right to left3") as Sprite2D,
	]
	enemy_default_scales.clear()
	enemy_default_offsets.clear()
	for enemy_node in enemy_nodes:
		enemy_default_scales.append(enemy_node.scale if enemy_node != null else Vector2.ONE)
		enemy_default_offsets.append(enemy_node.offset if enemy_node != null else Vector2.ZERO)

	for fill in enemy_fill_nodes:
		enemy_fill_scales.append(fill.scale)
		enemy_fill_positions.append(fill.position)
		_configure_enemy_fill(fill)


func _embedded_preview_canvas_size() -> Vector2:
	if embedded_preview_viewport_size.x > 0.0 and embedded_preview_viewport_size.y > 0.0:
		return embedded_preview_viewport_size
	return EMBEDDED_PREVIEW_DESKTOP_DEFAULT_SIZE


func _apply_embedded_preview_layout() -> void:
	if not embedded_preview_mode:
		return
	if embedded_preview_layout_mode != "mission_forge_desktop":
		return
	if board_root != null:
		board_root.position = Vector2.ZERO
	if party_root != null:
		party_root.position = Vector2.ZERO
		party_root.scale = Vector2.ONE
	if ui_root != null:
		ui_root.position = Vector2.ZERO
		ui_root.visible = not embedded_preview_board_only
	if battle_bg_sprite != null:
		if embedded_preview_board_only:
			battle_bg_sprite.visible = false
		else:
			battle_bg_sprite.visible = false
	if puzzle_parallax_manager != null:
		puzzle_parallax_manager.visible = not embedded_preview_board_only
	_refresh_embedded_preview_overlay()


func _embedded_preview_background_texture() -> Texture2D:
	if battle_background_path != "":
		var configured_texture := load(battle_background_path) as Texture2D
		if configured_texture != null:
			return configured_texture
	if puzzle_parallax_manager != null:
		var parallax_texture: Variant = puzzle_parallax_manager.get("bg_texture")
		if parallax_texture is Texture2D:
			return parallax_texture as Texture2D
	if battle_bg_sprite != null and battle_bg_sprite.texture != null:
		return battle_bg_sprite.texture
	return null


func _apply_embedded_preview_hud_presentation() -> void:
	if not embedded_preview_mode:
		return
	if embedded_preview_layout_mode != "mission_forge_desktop":
		return
	var board_only := embedded_preview_board_only
	if stage_label != null:
		stage_label.visible = not board_only
	if status_label != null:
		status_label.visible = not board_only
	if link_label != null:
		link_label.visible = not board_only
	if party_health_label != null:
		party_health_label.visible = not board_only
	if chest_label != null:
		chest_label.visible = not board_only
	if debug_win_button != null:
		debug_win_button.visible = false


func _embedded_preview_overlay_enabled() -> bool:
	return embedded_preview_mode and _safe_bool(embedded_preview_overlay_config.get("enabled", false))


func _setup_embedded_preview_overlay() -> void:
	if hud_layer == null or not _embedded_preview_overlay_enabled():
		return
	if embedded_preview_overlay_root != null and is_instance_valid(embedded_preview_overlay_root):
		return
	embedded_preview_overlay_root = Control.new()
	embedded_preview_overlay_root.name = "EmbeddedPreviewOverlay"
	embedded_preview_overlay_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	embedded_preview_overlay_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	embedded_preview_overlay_root.z_index = 250
	hud_layer.add_child(embedded_preview_overlay_root)
	_refresh_embedded_preview_overlay()


func _refresh_embedded_preview_overlay() -> void:
	if embedded_preview_overlay_root == null or not is_instance_valid(embedded_preview_overlay_root):
		return
	while embedded_preview_overlay_root.get_child_count() > 0:
		var child := embedded_preview_overlay_root.get_child(0)
		embedded_preview_overlay_root.remove_child(child)
		child.queue_free()
	if not _embedded_preview_overlay_enabled():
		embedded_preview_overlay_root.visible = false
		return
	embedded_preview_overlay_root.visible = true
	var show_labels := _safe_bool(embedded_preview_overlay_config.get("show_labels", true))
	if _safe_bool(embedded_preview_overlay_config.get("show_board_bounds", true)):
		var board_rect := _embedded_preview_board_visual_rect()
		if board_rect.size.x > 0.0 and board_rect.size.y > 0.0:
			_add_embedded_preview_overlay_outline(board_rect, EMBEDDED_PREVIEW_OVERLAY_BOARD_COLOR)
			if show_labels:
				_add_embedded_preview_overlay_label("BOARD", board_rect.position + Vector2(6.0, 4.0), EMBEDDED_PREVIEW_OVERLAY_BOARD_COLOR, 13)
	if _safe_bool(embedded_preview_overlay_config.get("show_board_slots", false)):
		for slot_index in range(board_slots.size()):
			var slot_position := board_slots[slot_index]
			_add_embedded_preview_overlay_marker(slot_position, EMBEDDED_PREVIEW_OVERLAY_SLOT_COLOR)
			if show_labels:
				_add_embedded_preview_overlay_label(str(slot_index + 1), slot_position + Vector2(8.0, -8.0), EMBEDDED_PREVIEW_OVERLAY_SLOT_COLOR, 11)
	if _safe_bool(embedded_preview_overlay_config.get("show_party_lanes", true)):
		for slot_index in range(party_slot_nodes.size()):
			var party_node := party_slot_nodes[slot_index]
			if party_node == null or not party_node.visible:
				continue
			var party_rect := _sprite_visual_rect(party_node).grow(8.0)
			if party_rect.size == Vector2.ZERO:
				continue
			_add_embedded_preview_overlay_outline(party_rect, EMBEDDED_PREVIEW_OVERLAY_PARTY_COLOR)
			if show_labels:
				_add_embedded_preview_overlay_label("P%d" % [slot_index + 1], party_rect.position + Vector2(4.0, 4.0), EMBEDDED_PREVIEW_OVERLAY_PARTY_COLOR, 12)
	if _safe_bool(embedded_preview_overlay_config.get("show_enemy_lanes", true)):
		var enemy_positions := _enemy_positions_for_count(enemies.size())
		for enemy_index in range(enemy_positions.size()):
			var enemy_rect := Rect2(enemy_positions[enemy_index] - Vector2(48.0, 54.0), Vector2(96.0, 108.0))
			if enemy_index < enemy_nodes.size():
				var sprite_rect := _sprite_visual_rect(enemy_nodes[enemy_index]).grow(8.0)
				if sprite_rect.size != Vector2.ZERO:
					enemy_rect = sprite_rect
			_add_embedded_preview_overlay_outline(enemy_rect, EMBEDDED_PREVIEW_OVERLAY_ENEMY_COLOR)
			if show_labels:
				_add_embedded_preview_overlay_label("E%d" % [enemy_index + 1], enemy_rect.position + Vector2(4.0, 4.0), EMBEDDED_PREVIEW_OVERLAY_ENEMY_COLOR, 12)


func _embedded_preview_board_visual_rect() -> Rect2:
	if board_slots.is_empty():
		return Rect2()
	var padding := TILE_PICK_RADIUS + 6.0
	var min_x := board_slots[0].x
	var min_y := board_slots[0].y
	var max_x := board_slots[0].x
	var max_y := board_slots[0].y
	for slot_position in board_slots:
		min_x = minf(min_x, slot_position.x)
		min_y = minf(min_y, slot_position.y)
		max_x = maxf(max_x, slot_position.x)
		max_y = maxf(max_y, slot_position.y)
	return Rect2(
		Vector2(min_x - padding, min_y - padding),
		Vector2((max_x - min_x) + padding * 2.0, (max_y - min_y) + padding * 2.0)
	)


func _setup_board_input_lock_dimmer() -> void:
	if hud_layer == null or board_input_lock_dimmer != null:
		return
	board_input_lock_dimmer = ColorRect.new()
	board_input_lock_dimmer.name = "BoardInputLockDimmer"
	board_input_lock_dimmer.color = BOARD_INPUT_LOCK_GUARD_COLOR
	board_input_lock_dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	board_input_lock_dimmer.visible = false
	board_input_lock_dimmer.z_index = 350
	hud_layer.add_child(board_input_lock_dimmer)


func _setup_board_input_lock_shadow_layer() -> void:
	if tile_layer == null or board_input_lock_shadow_layer != null:
		return
	board_input_lock_shadow_layer = Node2D.new()
	board_input_lock_shadow_layer.name = "BoardInputLockTileShadow"
	board_input_lock_shadow_layer.visible = false
	board_input_lock_shadow_layer.z_index = 45
	tile_layer.add_child(board_input_lock_shadow_layer)


func _board_input_temporarily_locked() -> bool:
	if battle_state == BattleState.VICTORY or battle_state == BattleState.DEFEAT:
		return false
	if first_monster_discovery_active:
		return true
	if first_monster_discovery_popup != null and is_instance_valid(first_monster_discovery_popup) and first_monster_discovery_popup.visible:
		return true
	if boss_dialog_active:
		return true
	if boss_dialog_popup != null and is_instance_valid(boss_dialog_popup) and boss_dialog_popup.visible:
		return true
	return battle_state != BattleState.PLAYER_INPUT


func _refresh_board_input_lock_dimmer() -> void:
	if board_input_lock_dimmer == null or not is_instance_valid(board_input_lock_dimmer):
		return
	var board_rect := _embedded_preview_board_visual_rect()
	var should_show := _board_input_temporarily_locked() and not embedded_preview_board_only and board_rect.size.x > 0.0 and board_rect.size.y > 0.0
	board_input_lock_dimmer.visible = should_show
	if board_input_lock_shadow_layer != null and is_instance_valid(board_input_lock_shadow_layer):
		board_input_lock_shadow_layer.visible = should_show
		if should_show:
			_sync_board_input_lock_shadow_sprites()
	if not should_show:
		return
	board_input_lock_dimmer.position = board_rect.position
	board_input_lock_dimmer.size = board_rect.size


func _sync_board_input_lock_shadow_sprites() -> void:
	if board_input_lock_shadow_layer == null or not is_instance_valid(board_input_lock_shadow_layer):
		return
	while board_input_lock_shadow_sprites.size() < slot_tiles.size():
		var shadow := Sprite2D.new()
		shadow.name = "TileShadow%d" % (board_input_lock_shadow_sprites.size() + 1)
		shadow.modulate = BOARD_INPUT_LOCK_DIMMER_COLOR
		board_input_lock_shadow_layer.add_child(shadow)
		board_input_lock_shadow_sprites.append(shadow)
	for slot_index in board_input_lock_shadow_sprites.size():
		var shadow := board_input_lock_shadow_sprites[slot_index]
		if shadow == null or not is_instance_valid(shadow):
			continue
		if slot_index >= slot_tiles.size() or slot_tiles[slot_index] == null:
			shadow.visible = false
			continue
		var tile = slot_tiles[slot_index]
		var sprite: Sprite2D = tile.get("sprite")
		if sprite == null or not is_instance_valid(sprite) or sprite.texture == null or not sprite.visible:
			shadow.visible = false
			continue
		shadow.texture = sprite.texture
		shadow.position = sprite.position
		shadow.rotation = sprite.rotation
		shadow.scale = sprite.scale
		shadow.offset = sprite.offset
		shadow.centered = sprite.centered
		shadow.flip_h = sprite.flip_h
		shadow.flip_v = sprite.flip_v
		shadow.region_enabled = sprite.region_enabled
		shadow.region_rect = sprite.region_rect
		shadow.modulate = BOARD_INPUT_LOCK_DIMMER_COLOR
		shadow.visible = true


func _clear_board_input_lock_shadow_sprites() -> void:
	for shadow in board_input_lock_shadow_sprites:
		if shadow != null and is_instance_valid(shadow):
			shadow.queue_free()
	board_input_lock_shadow_sprites.clear()


func _add_embedded_preview_overlay_outline(rect: Rect2, color: Color) -> void:
	if embedded_preview_overlay_root == null:
		return
	var thickness := EMBEDDED_PREVIEW_OVERLAY_OUTLINE_THICKNESS
	var top := ColorRect.new()
	top.color = color
	top.position = rect.position
	top.size = Vector2(rect.size.x, thickness)
	embedded_preview_overlay_root.add_child(top)
	var bottom := ColorRect.new()
	bottom.color = color
	bottom.position = rect.position + Vector2(0.0, maxf(rect.size.y - thickness, 0.0))
	bottom.size = Vector2(rect.size.x, thickness)
	embedded_preview_overlay_root.add_child(bottom)
	var left := ColorRect.new()
	left.color = color
	left.position = rect.position
	left.size = Vector2(thickness, rect.size.y)
	embedded_preview_overlay_root.add_child(left)
	var right := ColorRect.new()
	right.color = color
	right.position = rect.position + Vector2(maxf(rect.size.x - thickness, 0.0), 0.0)
	right.size = Vector2(thickness, rect.size.y)
	embedded_preview_overlay_root.add_child(right)


func _add_embedded_preview_overlay_marker(position: Vector2, color: Color) -> void:
	if embedded_preview_overlay_root == null:
		return
	var marker := ColorRect.new()
	marker.color = color
	marker.position = position - Vector2(3.0, 3.0)
	marker.size = Vector2(6.0, 6.0)
	embedded_preview_overlay_root.add_child(marker)


func _add_embedded_preview_overlay_label(text: String, position: Vector2, color: Color, font_size: int) -> void:
	if embedded_preview_overlay_root == null:
		return
	var label := _make_label(position, font_size)
	label.text = text
	label.add_theme_color_override("font_color", color)
	embedded_preview_overlay_root.add_child(label)


func _apply_embedded_preview_stage_presentation() -> void:
	if not embedded_preview_mode:
		return
	var board_only := embedded_preview_board_only
	if party_root != null:
		party_root.visible = not board_only
	if ui_root != null:
		ui_root.visible = not board_only
	if battle_bg_sprite != null and board_only:
		battle_bg_sprite.visible = false
	if puzzle_parallax_manager != null:
		puzzle_parallax_manager.visible = not board_only
	if board_only:
		for index in range(enemy_nodes.size()):
			if index < enemy_nodes.size() and enemy_nodes[index] != null:
				enemy_nodes[index].visible = false
			if index < enemy_bar_nodes.size() and enemy_bar_nodes[index] != null:
				enemy_bar_nodes[index].visible = false
			if index < enemy_fill_nodes.size() and enemy_fill_nodes[index] != null:
				enemy_fill_nodes[index].visible = false
			if index < enemy_name_labels.size() and enemy_name_labels[index] != null:
				enemy_name_labels[index].visible = false
			if index < enemy_timer_labels.size() and enemy_timer_labels[index] != null:
				enemy_timer_labels[index].visible = false
			if index < enemy_target_labels.size() and enemy_target_labels[index] != null:
				enemy_target_labels[index].visible = false
	_refresh_embedded_preview_overlay()


func _setup_special_effect_templates() -> void:
	var bomb_sheet_primary := load("res://ref/sprites/block2.png") as Texture2D
	var bomb_sheet_secondary := load("res://ref/sprites/block.png") as Texture2D
	if bomb_sheet_primary == null or bomb_sheet_secondary == null:
		return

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
	for frame_index in bomb_rects.size():
		var atlas := AtlasTexture.new()
		atlas.atlas = bomb_sheet_secondary if frame_index < 2 else bomb_sheet_primary
		atlas.region = bomb_rects[frame_index]
		bomb_frames.add_frame("default", atlas)
	bomb_frames.set_animation_speed("default", BOMB_EFFECT_ANIMATION_SPEED)

	bomb_effect_template = AnimatedSprite2D.new()
	bomb_effect_template.sprite_frames = bomb_frames
	bomb_effect_template.animation = "default"
	bomb_effect_template.centered = true
	bomb_effect_template.visible = false

	var arrow_texture_sheet := load("res://ref/sprites/skilleffect_9.png") as Texture2D
	if arrow_texture_sheet == null:
		return
	var arrow_atlas := AtlasTexture.new()
	arrow_atlas.atlas = arrow_texture_sheet
	arrow_atlas.region = Rect2(115, 6, 219, 31)
	arrow_effect_template = Sprite2D.new()
	arrow_effect_template.texture = arrow_atlas
	arrow_effect_template.centered = true
	arrow_effect_template.visible = false


func _setup_combo_ui() -> void:
	if combo_ui_root == null or combo_digit_template == null:
		return
	combo_digit_sprites.clear()
	combo_digit_atlas_by_digit.clear()
	combo_ui_root.z_as_relative = false
	combo_ui_root.z_index = 500
	combo_digit_template.z_as_relative = false
	combo_digit_template.z_index = 501

	var sheet_source := _texture_sheet_source(combo_digit_template.texture)
	var sheet_texture: Texture2D = sheet_source.get("texture")
	var sheet_region: Rect2 = sheet_source.get("region", Rect2())
	if sheet_texture == null or sheet_region.size.x <= 0.0:
		combo_ui_root.visible = false
		return

	var digit_width := int(floor(sheet_region.size.x / 10.0))
	if digit_width <= 0:
		combo_ui_root.visible = false
		return

	combo_digit_local_width = float(digit_width)
	for digit in range(10):
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet_texture
		var region_x := sheet_region.position.x + float(digit * digit_width)
		var region_width := digit_width
		if digit == 9:
			region_width = int(sheet_region.size.x) - digit_width * 9
		atlas.region = Rect2(region_x, sheet_region.position.y, float(region_width), sheet_region.size.y)
		atlas.filter_clip = true
		combo_digit_atlas_by_digit[digit] = atlas

	combo_digit_template.visible = false
	combo_ui_root.visible = false


func _texture_sheet_source(texture: Texture2D) -> Dictionary:
	if texture == null:
		return {"texture": null, "region": Rect2()}
	if texture is AtlasTexture:
		var atlas_texture := texture as AtlasTexture
		return {"texture": atlas_texture.atlas, "region": atlas_texture.region}
	return {"texture": texture, "region": Rect2(Vector2.ZERO, texture.get_size())}


func _show_combo_ui(chain_count: int) -> void:
	if combo_ui_root == null or combo_digit_template == null:
		return
	var digits := str(max(chain_count, 0))
	_ensure_combo_digit_sprite_count(digits.length())
	var step := maxf(combo_digit_local_width * 0.92, 1.0)
	var combo_half_extents := _sprite_half_extents(combo_ui_root)
	var first_center_x := combo_ui_root.global_position.x + combo_half_extents.x + 8.0 + step * 0.5
	var center_y := combo_ui_root.global_position.y

	for index in combo_digit_sprites.size():
		var sprite := combo_digit_sprites[index]
		if index >= digits.length():
			sprite.visible = false
			continue
		var digit_char := digits.substr(index, 1)
		var digit := int(digit_char)
		sprite.texture = combo_digit_atlas_by_digit.get(digit, combo_digit_template.texture)
		sprite.global_position = Vector2(first_center_x + float(index) * step, center_y)
		sprite.visible = true

	combo_ui_root.visible = true


func _ensure_combo_digit_sprite_count(required_count: int) -> void:
	while combo_digit_sprites.size() < required_count:
		var sprite := combo_digit_template.duplicate() as Sprite2D
		sprite.name = "RuntimeComboDigit%d" % [combo_digit_sprites.size()]
		sprite.visible = false
		sprite.z_as_relative = false
		sprite.z_index = 501
		combo_ui_root.add_child(sprite)
		combo_digit_sprites.append(sprite)


func _hide_combo_ui() -> void:
	if combo_ui_root == null:
		return
	combo_ui_root.visible = false
	for sprite in combo_digit_sprites:
		if sprite != null:
			sprite.visible = false


func _game_state() -> Node:
	return get_node_or_null("/root/GameState")


func _battle_profile_snapshot() -> Dictionary:
	var state := _game_state()
	if state != null:
		if state.has_method("get_player_profile_snapshot"):
			var snapshot: Variant = state.get_player_profile_snapshot()
			if snapshot is Dictionary:
				return snapshot.duplicate(true)
			return {}
		var profile_value: Variant = state.get("player_profile")
		if profile_value is Dictionary:
			return profile_value.duplicate(true)
	return {}


func _first_monster_discovery_force_enabled() -> bool:
	return _safe_bool(battle_config.get("force_monster_discovery_popups", battle_config.get("force_first_monster_discovery_popups", false)))


func _first_monster_discovery_popups_enabled() -> bool:
	if _safe_bool(battle_config.get("disable_monster_discovery_popups", false)):
		return false
	var state := _game_state()
	if state == null or not state.has_method("pending_monster_discoveries") or not state.has_method("claim_monster_discovery"):
		return false
	if _first_monster_discovery_force_enabled():
		return true
	if embedded_preview_mode or visual_capture_mode or pvp_duel_enabled:
		return false
	var mode_tag := str(battle_config.get("mode_tag", "")).strip_edges().to_lower()
	if WORLD_BOSS_RAID_MODE_TAGS.has(mode_tag) or worldboss_raid_runtime_enabled:
		return false
	return _safe_bool(battle_config.get("monster_discovery_popups_enabled", true))


func _monster_discovery_id_from_enemy(enemy: Dictionary) -> int:
	return _safe_int(enemy.get("monster_id", enemy.get("id", 0)), 0)


func _queue_first_monster_discoveries_from_enemies(enemy_entries: Array) -> void:
	if not _first_monster_discovery_popups_enabled():
		return
	var monster_ids: Array = []
	for enemy_variant: Variant in enemy_entries:
		if enemy_variant is not Dictionary:
			continue
		var enemy := enemy_variant as Dictionary
		var monster_id := _monster_discovery_id_from_enemy(enemy)
		if monster_id <= 0:
			continue
		monster_ids.append(monster_id)
		if not first_monster_discovery_payloads.has(monster_id):
			first_monster_discovery_payloads[monster_id] = enemy.duplicate(true)
	_queue_first_monster_discoveries(monster_ids)


func _queue_first_monster_discoveries(monster_ids: Array) -> void:
	if monster_ids.is_empty() or not _first_monster_discovery_popups_enabled():
		return
	var state := _game_state()
	if state == null or not state.has_method("pending_monster_discoveries"):
		return
	var pending_variant: Variant = state.call("pending_monster_discoveries", monster_ids)
	if pending_variant is not Array:
		return
	for id_variant: Variant in pending_variant:
		var monster_id := _safe_int(id_variant, 0)
		if monster_id <= 0 or first_monster_discovery_queue.has(monster_id):
			continue
		first_monster_discovery_queue.append(monster_id)


func _next_first_monster_discovery_payload() -> Dictionary:
	var state := _game_state()
	while not first_monster_discovery_queue.is_empty():
		var monster_id: int = _safe_int(first_monster_discovery_queue.pop_front(), 0)
		if state != null and state.has_method("is_monster_discovered") and _safe_bool(state.call("is_monster_discovered", monster_id)):
			continue
		var payload := {}
		if first_monster_discovery_payloads.get(monster_id, {}) is Dictionary:
			payload = (first_monster_discovery_payloads.get(monster_id, {}) as Dictionary).duplicate(true)
		var catalog_entry := monster_catalog.get_monster_by_id(monster_id)
		if payload.is_empty() and not catalog_entry.is_empty():
			payload = catalog_entry.duplicate(true)
		elif not catalog_entry.is_empty():
			for key: String in catalog_entry.keys():
				if not payload.has(key) or str(payload.get(key, "")).strip_edges() == "":
					payload[key] = catalog_entry[key]
		if payload.is_empty():
			payload = {"id": monster_id, "monster_id": monster_id, "name": "Unknown Monster"}
		payload["id"] = monster_id
		payload["monster_id"] = monster_id
		if str(payload.get("texture_path", "")).strip_edges() == "":
			payload["texture_path"] = "res://ref/sprites/monster_%03d.png" % monster_id
		return payload
	return {}


func _play_pending_first_monster_discoveries() -> void:
	if first_monster_discovery_active or not _first_monster_discovery_popups_enabled():
		return
	if first_monster_discovery_popup == null or not is_instance_valid(first_monster_discovery_popup):
		_setup_first_monster_discovery_popup()
	if first_monster_discovery_popup == null:
		return
	var restore_player_input := battle_state == BattleState.PLAYER_INPUT
	if restore_player_input:
		battle_state = BattleState.RESOLVING
		_update_hud()
	while not first_monster_discovery_queue.is_empty():
		if battle_state == BattleState.VICTORY or battle_state == BattleState.DEFEAT:
			break
		var payload := _next_first_monster_discovery_payload()
		if payload.is_empty():
			break
		first_monster_discovery_active = true
		first_monster_discovery_popup.call("show_discovery", payload)
		await Signal(first_monster_discovery_popup, "dismissed")
		first_monster_discovery_active = false
	if restore_player_input and battle_state == BattleState.RESOLVING:
		battle_state = BattleState.PLAYER_INPUT
		_update_hud()


func _begin_player_turn_after_first_monster_discoveries() -> void:
	await _play_boss_encounter_dialog_if_needed()
	await _play_pending_first_monster_discoveries()
	if battle_state != BattleState.VICTORY and battle_state != BattleState.DEFEAT:
		_begin_player_turn()


func _on_first_monster_discovery_claimed(monster_id: int, gold_amount: int) -> void:
	var state := _game_state()
	if state == null or not state.has_method("claim_monster_discovery"):
		return
	var result: Dictionary = state.call("claim_monster_discovery", monster_id, gold_amount)
	if _safe_bool(result.get("claimed", false)):
		_play_sound(SOUND_GET_COIN, -4.0)


func _on_first_monster_discovery_dismissed(_monster_id: int) -> void:
	first_monster_discovery_active = false


func _boss_dialog_force_enabled() -> bool:
	return _safe_bool(battle_config.get("force_boss_dialog_popups", false))


func _boss_dialog_popups_enabled() -> bool:
	if _safe_bool(battle_config.get("disable_boss_dialog_popups", false)):
		return false
	if _boss_dialog_force_enabled():
		return true
	if embedded_preview_mode or visual_capture_mode or pvp_duel_enabled:
		return false
	var mode_tag := str(battle_config.get("mode_tag", "")).strip_edges().to_lower()
	if WORLD_BOSS_RAID_MODE_TAGS.has(mode_tag) or worldboss_raid_runtime_enabled:
		return false
	return _safe_bool(battle_config.get("boss_dialog_popups_enabled", true))


func _boss_dialog_stage_key(kind: String) -> String:
	var progression := _as_dictionary(battle_config.get("progression", {}))
	var stage_id := str(progression.get("stage_id", "")).strip_edges()
	if stage_id == "":
		stage_id = str(current_stage_layout.get("stage_id", current_stage_layout.get("id", ""))).strip_edges()
	if stage_id == "":
		stage_id = "stage_%d" % current_stage_index
	return "%s:%s" % [kind, stage_id]


func _boss_dialog_has_played(kind: String) -> bool:
	return _safe_bool(boss_dialog_stage_keys.get(_boss_dialog_stage_key(kind), false))


func _mark_boss_dialog_played(kind: String) -> void:
	boss_dialog_stage_keys[_boss_dialog_stage_key(kind)] = true


func _enemy_is_boss_dialog_target(enemy_index: int, enemy: Dictionary) -> bool:
	if not _current_stage_is_boss():
		return false
	if _safe_bool(enemy.get("is_boss", enemy.get("boss", false))):
		return true
	if int(enemy.get("size", 1)) >= 3:
		return true
	return enemy_index >= 0 and enemy_index == enemies.size() - 1


func _current_stage_boss_enemy() -> Dictionary:
	var fallback: Dictionary = {}
	for enemy_index in enemies.size():
		var enemy := enemies[enemy_index] as Dictionary
		if fallback.is_empty():
			fallback = enemy.duplicate(true)
		if _enemy_is_boss_dialog_target(enemy_index, enemy):
			return _enriched_boss_dialog_payload(enemy)
	if not enemies.is_empty():
		var fallback_index := clampi(_stage_quote_enemy_index(true), 0, enemies.size() - 1)
		fallback = (enemies[fallback_index] as Dictionary).duplicate(true)
	if fallback.is_empty():
		return {}
	return _enriched_boss_dialog_payload(fallback)


func _enriched_boss_dialog_payload(enemy: Dictionary) -> Dictionary:
	var payload := enemy.duplicate(true)
	var monster_id := _monster_discovery_id_from_enemy(payload)
	if monster_id > 0:
		var catalog_entry := monster_catalog.get_monster_by_id(monster_id)
		if not catalog_entry.is_empty():
			for key: String in catalog_entry.keys():
				if not payload.has(key) or str(payload.get(key, "")).strip_edges() == "":
					payload[key] = catalog_entry[key]
		payload["id"] = monster_id
		payload["monster_id"] = monster_id
	var boss_intro := String(current_stage_timeline_hooks.get("boss_intro_quote", "")).strip_edges()
	if boss_intro != "":
		payload["boss_intro_quote"] = boss_intro
		if str(payload.get("intro_quote", "")).strip_edges() == "":
			payload["intro_quote"] = boss_intro
	var defeat_quote := String(current_stage_timeline_hooks.get("defeat_quote", "")).strip_edges()
	if defeat_quote != "":
		payload["defeat_quote"] = defeat_quote
	if str(payload.get("texture_path", "")).strip_edges() == "" and monster_id > 0:
		payload["texture_path"] = "res://ref/sprites/monster_%03d.png" % monster_id
	return payload


func _boss_dialog_quote(payload: Dictionary, kind: String) -> String:
	if kind == "clear":
		return String(payload.get("defeat_quote", current_stage_timeline_hooks.get("defeat_quote", ""))).strip_edges()
	return String(payload.get("boss_intro_quote", payload.get("intro_quote", current_stage_timeline_hooks.get("boss_intro_quote", "")))).strip_edges()


func _play_boss_encounter_dialog_if_needed() -> bool:
	if not _current_stage_is_boss() or not _boss_dialog_popups_enabled() or _boss_dialog_has_played("encounter"):
		return false
	if boss_dialog_popup == null or not is_instance_valid(boss_dialog_popup):
		_setup_boss_dialog_popup()
	if boss_dialog_popup == null:
		return false
	var payload := _current_stage_boss_enemy()
	if payload.is_empty():
		return false
	_mark_boss_dialog_played("encounter")
	var restore_player_input := battle_state == BattleState.PLAYER_INPUT
	if restore_player_input:
		battle_state = BattleState.RESOLVING
		_update_hud()
	boss_dialog_active = true
	_refresh_board_input_lock_dimmer()
	_play_sound(SOUND_BOSS_HORN, -2.5)
	boss_dialog_popup.call("show_boss_encounter", payload, {"quote": _boss_dialog_quote(payload, "encounter")})
	await Signal(boss_dialog_popup, "dismissed")
	boss_dialog_active = false
	if restore_player_input and battle_state == BattleState.RESOLVING:
		battle_state = BattleState.PLAYER_INPUT
		_update_hud()
	_refresh_board_input_lock_dimmer()
	return true


func _play_boss_clear_dialog_if_needed() -> bool:
	if not _current_stage_is_boss() or not _boss_dialog_popups_enabled() or _boss_dialog_has_played("clear"):
		return false
	if boss_dialog_popup == null or not is_instance_valid(boss_dialog_popup):
		_setup_boss_dialog_popup()
	if boss_dialog_popup == null:
		return false
	var payload := _current_stage_boss_enemy()
	if payload.is_empty():
		return false
	_mark_boss_dialog_played("clear")
	boss_dialog_active = true
	_refresh_board_input_lock_dimmer()
	_play_sound(SOUND_BOSS_DEFEAT, -2.5)
	boss_dialog_popup.call("show_boss_clear", payload, {"quote": _boss_dialog_quote(payload, "clear")})
	await Signal(boss_dialog_popup, "dismissed")
	boss_dialog_active = false
	_refresh_board_input_lock_dimmer()
	return true


func _on_boss_dialog_dismissed(_kind: String, _monster_id: int) -> void:
	boss_dialog_active = false
	_refresh_board_input_lock_dimmer()


func _profile_volume_to_db(linear_volume: float, max_db: float = 0.0) -> float:
	var volume := clampf(linear_volume, 0.0, 1.0)
	if volume <= 0.001:
		return -80.0
	return max_db + linear_to_db(volume)


func _battle_music_enabled() -> bool:
	var state := _game_state()
	if state != null and state.has_method("is_music_enabled"):
		return _safe_bool(state.is_music_enabled())
	return _safe_bool(_battle_profile_snapshot().get("music_enabled", true))


func _battle_sound_enabled() -> bool:
	var state := _game_state()
	if state != null and state.has_method("is_sound_enabled"):
		return _safe_bool(state.is_sound_enabled())
	return _safe_bool(_battle_profile_snapshot().get("sound_enabled", true))


func _battle_music_volume_db(max_db: float = -6.0) -> float:
	var state := _game_state()
	if state != null and state.has_method("get_music_volume_db"):
		return float(state.get_music_volume_db(max_db))
	if not _battle_music_enabled():
		return -80.0
	return _profile_volume_to_db(float(_battle_profile_snapshot().get("music_volume", 1.0)), max_db)


func _battle_sound_attenuation_db() -> float:
	var state := _game_state()
	if state != null and state.has_method("get_sound_volume_db"):
		return float(state.get_sound_volume_db(0.0))
	if not _battle_sound_enabled():
		return -80.0
	return _profile_volume_to_db(float(_battle_profile_snapshot().get("sound_volume", 1.0)), 0.0)


func _battle_sound_volume_db(base_volume_db: float = 0.0) -> float:
	var attenuation := _battle_sound_attenuation_db()
	if attenuation <= -79.9:
		return -80.0
	return base_volume_db + attenuation


func _audio_stream_has_property(stream: AudioStream, property_name: String) -> bool:
	if stream == null:
		return false
	for property in stream.get_property_list():
		if property is Dictionary and str(property.get("name", "")) == property_name:
			return true
	return false


func _set_audio_stream_looping(stream: AudioStream) -> void:
	if stream == null:
		return
	if _audio_stream_has_property(stream, "loop"):
		stream.set("loop", true)
	if _audio_stream_has_property(stream, "loop_mode"):
		stream.set("loop_mode", 1)
	if _audio_stream_has_property(stream, "loop_enabled"):
		stream.set("loop_enabled", true)


func _battle_mode_meta_from_config(config: Dictionary = {}) -> Dictionary:
	var source := battle_config if config.is_empty() else config
	var meta_variant: Variant = source.get("battle_mode", {})
	return (meta_variant as Dictionary).duplicate(true) if meta_variant is Dictionary else {}


func _battle_config_uses_pvp_duel(config: Dictionary) -> bool:
	var meta := _battle_mode_meta_from_config(config)
	var combat_model := str(meta.get("combat_model", config.get("combat_model", ""))).strip_edges().to_lower()
	if combat_model == PVP_DUEL_COMBAT_MODEL:
		return true
	return _safe_bool(meta.get("duel_mode", config.get("pvp_duel", false)))


func _configure_pvp_duel_mode_from_config() -> void:
	pvp_duel_enabled = _battle_config_uses_pvp_duel(battle_config)
	pvp_duel_turn_owner = "player"
	pvp_duel_rival_max_health = 0
	pvp_duel_rival_health = 0
	pvp_duel_slot_max_healths.clear()
	if not pvp_duel_enabled:
		return
	use_legacy_random_chests = false
	var duel_stage: Array = []
	for stage_variant in battle_stages:
		if stage_variant is not Array:
			continue
		for enemy_variant in (stage_variant as Array):
			if enemy_variant is Dictionary:
				duel_stage.append((enemy_variant as Dictionary).duplicate(true))
	if not duel_stage.is_empty():
		battle_stages = [duel_stage]
		boss_stage_index = 0


func _reset_worldboss_raid_runtime() -> void:
	worldboss_raid_runtime_enabled = false
	worldboss_raid_runtime_mode = ""
	worldboss_raid_game_mode = 0
	worldboss_raid_state_code = 16
	worldboss_raid_seq = 0
	worldboss_raid_pending_damage = 0
	worldboss_raid_pending_block = 0
	worldboss_raid_visible_damage = 0
	worldboss_raid_visible_block = 0
	worldboss_raid_submitted_total_damage = 0
	worldboss_raid_submitted_total_block = 0
	worldboss_raid_damage_score = 0
	worldboss_raid_block_score = 0
	worldboss_raid_damage_rank = 0
	worldboss_raid_block_rank = 0
	worldboss_raid_raid_first_attack = false
	worldboss_raid_raid_key = ""
	worldboss_raid_friend_code = ""
	worldboss_raid_match_count = 0
	worldboss_raid_match_count_reset = 6
	worldboss_raid_last_endpoint = ""
	worldboss_raid_last_payload.clear()
	worldboss_raid_damage_log.clear()
	worldboss_raid_event_log.clear()
	worldboss_raid_production_enabled = false
	worldboss_raid_debug_hud = true
	worldboss_raid_attempt_id = ""
	worldboss_raid_source = ""
	worldboss_raid_time_limit_seconds = 0
	worldboss_raid_time_remaining = 0.0
	worldboss_raid_timer_active = false
	worldboss_raid_result_reason = ""
	worldboss_raid_result_submitted = false
	worldboss_raid_intro_banner_played = false
	worldboss_raid_friend_dialog_visible = false
	worldboss_raid_friend_dialog_text = ""
	worldboss_raid_friend_name = ""
	worldboss_raid_friend_helper_name = ""
	worldboss_raid_friend_portrait_path = ""
	worldboss_raid_friend_helper_card_id = 0
	worldboss_raid_friend_force = 0
	worldboss_phase = "100"
	worldboss_phase_thresholds = [75, 50, 25]
	worldboss_phase_crossed_this_turn.clear()
	worldboss_shield_value = 0
	worldboss_shield_mitigated_total = 0
	raid_shared_hp_max = 0
	raid_shared_hp_before = 0
	raid_shared_hp_after = 0
	raid_chunk_index = 0
	raid_chunk_crossed = false
	raid_assist_state = ""
	bossraid_helper_cooldown = 0
	bossraid_helper_cooldown_reset = 6
	bossraid_helper_attack_ready = false
	bossraid_helper_attack_count = 0
	bossraid_last_helper_action = ""
	bossraid_pending_friend_points = 0
	bossraid_total_friend_points = 0
	if worldboss_raid_runtime_label != null:
		worldboss_raid_runtime_label.visible = false
		worldboss_raid_runtime_label.text = ""
	if worldboss_raid_presentation_root != null:
		worldboss_raid_presentation_root.visible = false


func _worldboss_raid_meta_from_config() -> Dictionary:
	var production_variant: Variant = battle_config.get("worldboss_raid", {})
	if production_variant is Dictionary and not (production_variant as Dictionary).is_empty():
		return (production_variant as Dictionary).duplicate(true)
	var meta_variant: Variant = battle_config.get("worldboss_raid_reconstruction", {})
	return (meta_variant as Dictionary).duplicate(true) if meta_variant is Dictionary else {}


func _worldboss_raid_config_has_production_meta() -> bool:
	var meta_variant: Variant = battle_config.get("worldboss_raid", {})
	return meta_variant is Dictionary and not (meta_variant as Dictionary).is_empty()


func _normalize_worldboss_raid_mode(mode_value: Variant) -> String:
	var normalized := str(mode_value).strip_edges().to_lower().replace("-", "_")
	match normalized:
		"worldboss", "world_boss":
			return "worldboss"
		"raid":
			return "raid"
		"bossraid", "boss_raid":
			return "bossraid"
	return ""


func _worldboss_raid_mode_from_battle_config() -> String:
	var meta := _worldboss_raid_meta_from_config()
	var from_meta := _normalize_worldboss_raid_mode(meta.get("mode", ""))
	if from_meta != "":
		return from_meta
	var tag_mode := _normalize_worldboss_raid_mode(battle_config.get("mode_tag", ""))
	if tag_mode != "":
		return tag_mode
	var mode_tag := str(battle_config.get("mode_tag", "")).strip_edges().to_lower()
	return mode_tag if WORLD_BOSS_RAID_MODE_TAGS.has(mode_tag) else ""


func _configure_worldboss_raid_runtime_from_config() -> void:
	var mode_id := _worldboss_raid_mode_from_battle_config()
	if mode_id == "":
		return
	var meta := _worldboss_raid_meta_from_config()
	var framework_variant: Variant = meta.get("battle_framework", {})
	var framework: Dictionary = (framework_variant as Dictionary).duplicate(true) if framework_variant is Dictionary else {}
	worldboss_raid_runtime_enabled = true
	worldboss_raid_production_enabled = _worldboss_raid_config_has_production_meta()
	worldboss_raid_debug_hud = _safe_bool(meta.get("debug_hud", not worldboss_raid_production_enabled))
	worldboss_raid_attempt_id = str(meta.get("attempt_id", "")).strip_edges()
	worldboss_raid_source = str(meta.get("source", "")).strip_edges()
	worldboss_raid_runtime_mode = mode_id
	worldboss_raid_game_mode = _safe_int(meta.get("game_mode", 0), 0)
	if worldboss_raid_game_mode <= 0:
		match mode_id:
			"worldboss":
				worldboss_raid_game_mode = 3
			"raid":
				worldboss_raid_game_mode = 1
			"bossraid":
				worldboss_raid_game_mode = 7
	worldboss_raid_state_code = 16
	worldboss_raid_seq = 41 if mode_id == "worldboss" else 12
	worldboss_raid_seq = _safe_int(battle_config.get("lastSeq", meta.get("seq", framework.get("seq", worldboss_raid_seq))), worldboss_raid_seq)
	worldboss_raid_raid_first_attack = _safe_bool(meta.get("raid_first_attack", framework.get("raid_first_attack", mode_id == "raid")))
	worldboss_raid_raid_key = str(battle_config.get("raid_key", meta.get("raid_key", "sample_raid_key_%03d" % worldboss_raid_seq))).strip_edges()
	worldboss_raid_friend_code = str(battle_config.get("friend_code", meta.get("friend_code", "friend_helper_001"))).strip_edges()
	worldboss_raid_match_count_reset = maxi(_safe_int(battle_config.get("match_count_reset", meta.get("match_count_reset", 6)), 6), 1)
	worldboss_raid_match_count = maxi(_safe_int(battle_config.get("match_count", meta.get("match_count", worldboss_raid_match_count_reset)), worldboss_raid_match_count_reset), 0)
	bossraid_helper_cooldown_reset = worldboss_raid_match_count_reset
	bossraid_helper_cooldown = worldboss_raid_match_count
	worldboss_raid_time_limit_seconds = maxi(_safe_int(meta.get("time_limit_seconds", battle_config.get("time_limit_seconds", 0)), 0), 0)
	worldboss_raid_time_remaining = float(worldboss_raid_time_limit_seconds)
	worldboss_raid_timer_active = worldboss_raid_time_limit_seconds > 0
	_configure_worldboss_raid_distinct_state(meta)
	_configure_worldboss_raid_friend_meta(meta)
	if mode_id == "bossraid":
		worldboss_raid_last_endpoint = "/tmxhswmm11/tmxhsquest/questNew_attack"
		worldboss_raid_last_payload = {
			"goanftlfgdj_frCode": worldboss_raid_friend_code,
			"gameMode": worldboss_raid_game_mode,
		}
		worldboss_raid_friend_dialog_visible = true
		worldboss_raid_friend_dialog_text = "MEET FRIEND: %s joins with %s." % [worldboss_raid_friend_name, worldboss_raid_friend_helper_name]
		_worldboss_raid_set_event("BossRaid mode-7 runtime entered through QuestNew::attack helper payload.")
	else:
		_worldboss_raid_set_event("ScenePuzzle gameMode=%d runtime counters armed for %s." % [worldboss_raid_game_mode, mode_id])


func _configure_worldboss_raid_distinct_state(meta: Dictionary) -> void:
	worldboss_phase_thresholds = _worldboss_raid_phase_thresholds(meta.get("phase_thresholds", []))
	var shared_hp := _worldboss_raid_configured_shared_hp(meta)
	match worldboss_raid_runtime_mode:
		"worldboss":
			raid_shared_hp_max = maxi(shared_hp.get("max", 0), _worldboss_raid_stage_boss_max_hp())
			raid_shared_hp_after = clampi(shared_hp.get("current", raid_shared_hp_max), 0, raid_shared_hp_max)
			raid_shared_hp_before = raid_shared_hp_after
			worldboss_phase = _worldboss_phase_for_hp(raid_shared_hp_after)
		"raid":
			raid_shared_hp_max = maxi(shared_hp.get("max", 0), _worldboss_raid_stage_boss_max_hp())
			raid_shared_hp_after = clampi(shared_hp.get("current", raid_shared_hp_max), 0, raid_shared_hp_max)
			raid_shared_hp_before = raid_shared_hp_after
			raid_chunk_index = _raid_shared_hp_chunk_index(raid_shared_hp_after)
			raid_assist_state = _worldboss_raid_assist_state_from_meta(meta)
		"bossraid":
			raid_shared_hp_max = maxi(shared_hp.get("max", 0), _worldboss_raid_stage_boss_max_hp())
			raid_shared_hp_after = clampi(shared_hp.get("current", raid_shared_hp_max), 0, raid_shared_hp_max)
			raid_shared_hp_before = raid_shared_hp_after
			bossraid_pending_friend_points = maxi(_worldboss_raid_reward_amount(meta, "friend_point", 20), 0)
			bossraid_total_friend_points = maxi(_safe_int(meta.get("friend_points", battle_config.get("friend_points", 0)), 0), 0)
			bossraid_last_helper_action = "Helper ready"


func _worldboss_raid_phase_thresholds(raw_thresholds: Variant) -> Array[int]:
	var thresholds: Array[int] = []
	if raw_thresholds is Array:
		for threshold in raw_thresholds:
			var value := clampi(_safe_int(threshold, 0), 1, 99)
			if value > 0 and not thresholds.has(value):
				thresholds.append(value)
	if thresholds.is_empty():
		thresholds = [75, 50, 25]
	thresholds.sort()
	thresholds.reverse()
	return thresholds


func _worldboss_raid_configured_shared_hp(meta: Dictionary) -> Dictionary:
	var hp_variant: Variant = meta.get("hp", {})
	var hp := hp_variant as Dictionary if hp_variant is Dictionary else {}
	var rotation_variant: Variant = meta.get("rotation", {})
	var rotation := rotation_variant as Dictionary if rotation_variant is Dictionary else {}
	var current_hp := _safe_int(meta.get("current_hp", rotation.get("current_hp", hp.get("current", 0))), 0)
	var max_hp := _safe_int(meta.get("max_hp", rotation.get("max_hp", hp.get("max", 0))), 0)
	if max_hp <= 0:
		max_hp = _worldboss_raid_stage_boss_max_hp()
	if current_hp <= 0:
		current_hp = max_hp
	return {"current": current_hp, "max": max_hp}


func _worldboss_raid_stage_boss_max_hp() -> int:
	for stage in battle_stages:
		if not (stage is Array):
			continue
		for enemy_variant in (stage as Array):
			if not (enemy_variant is Dictionary):
				continue
			var enemy := enemy_variant as Dictionary
			var max_hp := _safe_int(enemy.get("max_health", enemy.get("health", 0)), 0)
			if max_hp > 0:
				return max_hp
	return 100


func _worldboss_phase_for_hp(current_hp: int) -> String:
	if raid_shared_hp_max <= 0:
		return "100"
	var pct := int(ceil(float(maxi(current_hp, 0)) * 100.0 / float(raid_shared_hp_max)))
	for threshold in worldboss_phase_thresholds:
		if pct <= threshold:
			return "%d" % threshold
	return "100"


func _worldboss_update_phase_from_damage(damage: int) -> void:
	worldboss_phase_crossed_this_turn.clear()
	if raid_shared_hp_max <= 0:
		raid_shared_hp_max = _worldboss_raid_stage_boss_max_hp()
	if raid_shared_hp_after <= 0:
		raid_shared_hp_after = raid_shared_hp_max
	raid_shared_hp_before = raid_shared_hp_after
	raid_shared_hp_after = maxi(raid_shared_hp_before - maxi(damage, 0), 0)
	var before_pct := float(raid_shared_hp_before) * 100.0 / float(maxi(raid_shared_hp_max, 1))
	var after_pct := float(raid_shared_hp_after) * 100.0 / float(maxi(raid_shared_hp_max, 1))
	for threshold in worldboss_phase_thresholds:
		if before_pct > float(threshold) and after_pct <= float(threshold):
			worldboss_phase_crossed_this_turn.append(threshold)
	worldboss_phase = _worldboss_phase_for_hp(raid_shared_hp_after)


func _raid_shared_hp_chunk_index(current_hp: int) -> int:
	if raid_shared_hp_max <= 0:
		return 0
	var chunk_count := 4
	var chunk_size := maxf(float(raid_shared_hp_max) / float(chunk_count), 1.0)
	var lost_hp := maxi(raid_shared_hp_max - maxi(current_hp, 0), 0)
	return clampi(int(floor(float(lost_hp) / chunk_size)), 0, chunk_count - 1)


func _raid_apply_shared_damage(damage: int) -> void:
	if raid_shared_hp_max <= 0:
		raid_shared_hp_max = _worldboss_raid_stage_boss_max_hp()
	if raid_shared_hp_after <= 0:
		raid_shared_hp_after = raid_shared_hp_max
	raid_shared_hp_before = raid_shared_hp_after
	var before_chunk := _raid_shared_hp_chunk_index(raid_shared_hp_before)
	raid_shared_hp_after = maxi(raid_shared_hp_before - maxi(damage, 0), 0)
	raid_chunk_index = _raid_shared_hp_chunk_index(raid_shared_hp_after)
	raid_chunk_crossed = raid_chunk_index > before_chunk


func _worldboss_raid_assist_state_from_meta(meta: Dictionary) -> String:
	var explicit_state := str(meta.get("assist_state", meta.get("discovery_state", ""))).strip_edges().to_lower()
	if explicit_state == "first_discovery" or explicit_state == "repeat_assist":
		return explicit_state
	var production_flag := worldboss_raid_production_enabled or str(meta.get("source", "")).strip_edges() != ""
	if _safe_bool(meta.get("first_discovery", meta.get("raid_first_attack", worldboss_raid_raid_first_attack))) and production_flag:
		return "first_discovery"
	return "repeat_assist"


func _worldboss_raid_reward_amount(meta: Dictionary, reward_kind: String, fallback: int) -> int:
	var reward_variant: Variant = meta.get("reward_previews", {})
	var reward_data := reward_variant as Dictionary if reward_variant is Dictionary else {}
	for section_key in ["preview_rows", "count_reward_rows"]:
		var rows_variant: Variant = reward_data.get(section_key, [])
		if not (rows_variant is Array):
			continue
		for row_variant in (rows_variant as Array):
			if not (row_variant is Dictionary):
				continue
			var items_variant: Variant = (row_variant as Dictionary).get("items", [])
			if not (items_variant is Array):
				continue
			for item_variant in (items_variant as Array):
				if item_variant is Dictionary and str((item_variant as Dictionary).get("kind", "")) == reward_kind:
					return _safe_int((item_variant as Dictionary).get("amount", fallback), fallback)
	return fallback


func _configure_worldboss_raid_friend_meta(meta: Dictionary) -> void:
	var selected_variant: Variant = meta.get("selected_friend", {})
	var selected := selected_variant as Dictionary if selected_variant is Dictionary else {}
	worldboss_raid_friend_name = str(selected.get("name", meta.get("friend_name", "Friend"))).strip_edges()
	worldboss_raid_friend_helper_name = str(selected.get("helper_name", meta.get("helper_name", "Helper"))).strip_edges()
	worldboss_raid_friend_portrait_path = str(selected.get("portrait", meta.get("friend_portrait", "res://ref/sprites/unit_091.png"))).strip_edges()
	worldboss_raid_friend_helper_card_id = _safe_int(selected.get("helper_card_id", selected.get("leaderCard", meta.get("helper_card_id", 0))), 0)
	if worldboss_raid_friend_helper_card_id <= 0:
		var slot_value: Variant = selected.get("slot", [])
		if slot_value is Array and not (slot_value as Array).is_empty():
			worldboss_raid_friend_helper_card_id = _safe_int((slot_value as Array)[0], 0)
	if worldboss_raid_friend_helper_card_id <= 0:
		worldboss_raid_friend_helper_card_id = _card_id_from_unit_sprite_path(worldboss_raid_friend_portrait_path)
	worldboss_raid_friend_force = maxi(_safe_int(selected.get("force", meta.get("friend_force", 0)), 0), 0)
	if worldboss_raid_friend_code == "":
		worldboss_raid_friend_code = str(selected.get("friend_code", "FR-1003")).strip_edges()
	if worldboss_raid_friend_name == "":
		worldboss_raid_friend_name = worldboss_raid_friend_code if worldboss_raid_friend_code != "" else "Friend"
	if worldboss_raid_friend_helper_name == "":
		worldboss_raid_friend_helper_name = "Helper"
	if worldboss_raid_friend_portrait_path == "":
		worldboss_raid_friend_portrait_path = "res://ref/sprites/unit_091.png"
	if worldboss_raid_friend_helper_card_id <= 0 and worldboss_raid_runtime_mode == "bossraid":
		worldboss_raid_friend_helper_card_id = 94


func _card_id_from_unit_sprite_path(path: String) -> int:
	var file_name := path.get_file()
	if not file_name.begins_with("unit_"):
		return 0
	var id_text := file_name.trim_prefix("unit_").get_basename()
	return _safe_int(id_text, 0)


func _worldboss_raid_state_label() -> String:
	return str(WORLD_BOSS_RAID_STATE_LABELS.get(worldboss_raid_state_code, "STATE_%d" % worldboss_raid_state_code))


func _worldboss_raid_is_bossraid_mode() -> bool:
	return worldboss_raid_runtime_enabled and worldboss_raid_runtime_mode == "bossraid"


func _worldboss_raid_set_result_reason(reason: String) -> void:
	var normalized := reason.strip_edges().to_lower()
	if normalized == "":
		return
	if worldboss_raid_result_reason == "":
		worldboss_raid_result_reason = normalized


func _worldboss_raid_resolved_result_reason(victory: bool) -> String:
	if worldboss_raid_result_reason != "":
		return worldboss_raid_result_reason
	return "win" if victory else "defeat"


func _update_worldboss_raid_mode_timer(delta: float) -> void:
	if not worldboss_raid_runtime_enabled or not worldboss_raid_timer_active:
		return
	if _battle_has_ended() or battle_state == BattleState.STAGE_TRANSITION:
		return
	worldboss_raid_time_remaining = maxf(worldboss_raid_time_remaining - maxf(delta, 0.0), 0.0)
	if worldboss_raid_time_remaining > 0.0:
		_update_worldboss_raid_runtime_label()
		return
	worldboss_raid_timer_active = false
	_worldboss_raid_set_result_reason("timeout")
	_clear_link()
	_clear_world_treasure_pickup()
	battle_state = BattleState.DEFEAT
	_show_end_screen(false)


func _worldboss_raid_first_living_enemy_index() -> int:
	for index in enemies.size():
		var enemy := enemies[index] as Dictionary
		if _safe_bool(enemy.get("alive", false)) and int(enemy.get("health", 0)) > 0:
			return index
	return -1


func _worldboss_raid_set_event(text: String) -> void:
	if text.strip_edges() == "":
		return
	worldboss_raid_event_log.append(text)
	while worldboss_raid_event_log.size() > 8:
		worldboss_raid_event_log.pop_front()


func _worldboss_raid_record_enemy_damage(enemy: Dictionary, computed_damage: int, applied_damage: int) -> void:
	if not worldboss_raid_runtime_enabled:
		return
	var damage := maxi(computed_damage, 0)
	var applied := maxi(applied_damage, 0)
	if damage <= 0:
		return
	worldboss_raid_visible_damage += damage
	match worldboss_raid_runtime_mode:
		"worldboss":
			worldboss_raid_pending_damage += damage
			_worldboss_update_phase_from_damage(applied)
			worldboss_raid_state_code = 23 if int(enemy.get("health", 0)) <= 0 else 17
			_worldboss_raid_set_event("Unit::calcDamage mirrored WorldBossResult+8 by %d (applied %d, phase %s)." % [damage, applied, worldboss_phase])
		"raid":
			worldboss_raid_pending_damage += damage
			worldboss_raid_state_code = 23 if int(enemy.get("health", 0)) <= 0 else 16
			_worldboss_raid_set_event("Raid turn damage staged %d for raid_turnover (applied %d)." % [damage, applied])
		"bossraid":
			worldboss_raid_state_code = 23 if int(enemy.get("health", 0)) <= 0 else 16
			_worldboss_raid_set_event("BossRaid mode-7 player match dealt %d damage (applied %d)." % [damage, applied])
	_update_worldboss_raid_runtime_label()


func _worldboss_raid_record_block_clear(block_count: int) -> void:
	if not worldboss_raid_runtime_enabled or worldboss_raid_runtime_mode != "worldboss":
		return
	var blocks := maxi(block_count, 0)
	if blocks <= 0:
		return
	worldboss_raid_pending_block += blocks
	worldboss_raid_visible_block += blocks
	worldboss_shield_value += blocks * 2
	worldboss_raid_state_code = 17
	_worldboss_raid_set_event("Block clear mirrored WorldBossResult+4 by %d; shield +%d." % [blocks, blocks * 2])
	_update_worldboss_raid_runtime_label()


func _worldboss_raid_submit_turn_over_if_needed(reason: String = "turn") -> Dictionary:
	if not worldboss_raid_runtime_enabled:
		return {}
	match worldboss_raid_runtime_mode:
		"worldboss":
			var damage := maxi(worldboss_raid_pending_damage, 0)
			var blocks := maxi(worldboss_raid_pending_block, 0)
			if damage <= 0 and blocks <= 0:
				return _worldboss_raid_runtime_state()
			worldboss_raid_damage_score += damage
			worldboss_raid_block_score += blocks
			worldboss_raid_submitted_total_damage += damage
			worldboss_raid_submitted_total_block += blocks
			var shield_mitigated := mini(worldboss_shield_value, maxi(damage / 10, blocks))
			worldboss_shield_value = maxi(worldboss_shield_value - shield_mitigated, 0)
			worldboss_shield_mitigated_total += shield_mitigated
			worldboss_raid_pending_damage = 0
			worldboss_raid_pending_block = 0
			worldboss_raid_last_endpoint = "/tmxhswmm11/tmxhsworldboss/worldboss_turnover"
			worldboss_raid_last_payload = {
				"xnelakstp_damage": damage,
				"xnelakstp_block": blocks,
				"xnelakstp_damage_score": worldboss_raid_damage_score,
				"xnelakstp_block_score": worldboss_raid_block_score,
				"xnelakstp_seq": worldboss_raid_seq,
				"phase": worldboss_phase,
				"phase_crossed_this_turn": worldboss_phase_crossed_this_turn.duplicate(),
				"shield_value": worldboss_shield_value,
				"shield_mitigated": shield_mitigated,
				"reason": reason,
			}
			worldboss_raid_seq += 1
			worldboss_raid_state_code = 23 if _all_enemies_defeated() else 16
			_worldboss_raid_set_event("worldboss_turnover submitted damage/block totals with shield mitigation %d." % shield_mitigated)
		"raid":
			var raid_damage := maxi(worldboss_raid_pending_damage, 0)
			if raid_damage <= 0:
				return _worldboss_raid_runtime_state()
			var seq_before := worldboss_raid_seq
			_raid_apply_shared_damage(raid_damage)
			worldboss_raid_damage_log.append({
				"seq": seq_before,
				"damage": raid_damage,
				"nick": "YOU",
				"shared_hp_before": raid_shared_hp_before,
				"shared_hp_after": raid_shared_hp_after,
				"chunk_index": raid_chunk_index,
				"chunk_crossed": raid_chunk_crossed,
				"assist_state": raid_assist_state,
			})
			worldboss_raid_pending_damage = 0
			worldboss_raid_last_endpoint = "/tmxhswmm11/tmxhsraid/raid_turnover"
			worldboss_raid_last_payload = {
				"goanftlfgdj_raidKey": worldboss_raid_raid_key,
				"goanftlfgdj_damage": raid_damage,
				"goanftlfgdj_lastSeq": seq_before,
				"shared_hp_before": raid_shared_hp_before,
				"shared_hp_after": raid_shared_hp_after,
				"chunk_index": raid_chunk_index,
				"chunk_crossed": raid_chunk_crossed,
				"assist_state": raid_assist_state,
				"reason": reason,
			}
			worldboss_raid_seq = seq_before + 1
			worldboss_raid_state_code = 23 if _all_enemies_defeated() else 16
			_worldboss_raid_set_event("raid_turnover appended RaidDamageListModel-style row.")
	_update_worldboss_raid_runtime_label()
	return _worldboss_raid_runtime_state()


func _worldboss_raid_submit_end_branch(victory: bool, branch: String = "") -> Dictionary:
	if not worldboss_raid_runtime_enabled:
		return {}
	if worldboss_raid_result_submitted:
		return _worldboss_raid_runtime_state()
	worldboss_raid_result_submitted = true
	worldboss_raid_timer_active = false
	var branch_id := branch.strip_edges().to_lower()
	if branch_id == "":
		branch_id = _worldboss_raid_resolved_result_reason(victory)
	_worldboss_raid_set_result_reason(branch_id)
	_worldboss_raid_submit_turn_over_if_needed("attack_end")
	match worldboss_raid_runtime_mode:
		"worldboss":
			worldboss_raid_last_endpoint = "/tmxhswmm11/tmxhsworldboss/worldboss_attack_end"
			worldboss_raid_last_payload = {
				"xnelakstp_total_damage": worldboss_raid_submitted_total_damage,
				"xnelakstp_total_blockcount": worldboss_raid_submitted_total_block,
				"phase": worldboss_phase,
				"phase_thresholds": worldboss_phase_thresholds.duplicate(),
				"phase_crossed_this_turn": worldboss_phase_crossed_this_turn.duplicate(),
				"shield_value": worldboss_shield_value,
				"shield_mitigated_total": worldboss_shield_mitigated_total,
				"branch": branch_id,
			}
			worldboss_raid_state_code = 31 if victory else 32
			_worldboss_raid_set_event("worldboss_attack_end branch=%s." % branch_id)
		"raid":
			if victory:
				worldboss_raid_last_endpoint = "SceneResult::scene"
				worldboss_raid_last_payload = {"branch": "win", "server_reward": "payload-owned"}
				worldboss_raid_state_code = 31
			elif worldboss_raid_raid_first_attack:
				worldboss_raid_last_endpoint = "/tmxhswmm11/tmxhsraid/raid_firstattackend"
				worldboss_raid_last_payload = {"goanftlfgdj_raidKey": worldboss_raid_raid_key, "branch": branch_id}
				worldboss_raid_state_code = 32
			else:
				worldboss_raid_last_endpoint = "SceneResult::scene"
				worldboss_raid_last_payload = {"branch": branch_id}
				worldboss_raid_state_code = 32
			_worldboss_raid_set_event("Raid end branch=%s preserved firstAttack/result split." % branch_id)
		"bossraid":
			worldboss_raid_last_endpoint = "QuestNew::clear/ncbClearStage" if victory else "QuestNew::fail/ncbFailStage"
			worldboss_raid_last_payload = {
				"gameMode": 7,
				"frCode": worldboss_raid_friend_code,
				"branch": branch_id,
				"helper_attack_count": bossraid_helper_attack_count,
				"last_helper_action": bossraid_last_helper_action,
				"pending_friend_points": bossraid_pending_friend_points,
				"total_friend_points": bossraid_total_friend_points,
			}
			worldboss_raid_state_code = 31 if victory else 32
			_worldboss_raid_set_event("BossRaid mode-7 end branch=%s uses quest result flow." % branch_id)
	_update_worldboss_raid_runtime_label()
	return _worldboss_raid_runtime_state()


func _worldboss_raid_advance_bossraid_mode7_turn() -> void:
	if not _worldboss_raid_is_bossraid_mode():
		return
	worldboss_raid_match_count = maxi(worldboss_raid_match_count - 1, 0)
	bossraid_helper_cooldown = worldboss_raid_match_count
	bossraid_helper_attack_ready = worldboss_raid_match_count <= 0
	if worldboss_raid_match_count > 0:
		worldboss_raid_friend_dialog_visible = true
		bossraid_last_helper_action = "%s charging skill: %d match chains left." % [worldboss_raid_friend_helper_name, worldboss_raid_match_count]
		worldboss_raid_friend_dialog_text = "%s keeps the helper chain alive. %d matches to boss action." % [
			worldboss_raid_friend_name,
			worldboss_raid_match_count,
		]
		_worldboss_raid_set_event("BossRaid match counter %d/%d before demon action." % [worldboss_raid_match_count, worldboss_raid_match_count_reset])
		_update_worldboss_raid_runtime_label()
		return
	var enemy_index := _worldboss_raid_first_living_enemy_index()
	worldboss_raid_state_code = 33
	worldboss_raid_match_count = worldboss_raid_match_count_reset
	bossraid_helper_cooldown = bossraid_helper_cooldown_reset
	bossraid_helper_attack_ready = false
	bossraid_helper_attack_count += 1
	bossraid_total_friend_points += bossraid_pending_friend_points
	bossraid_last_helper_action = "%s helper skill #%d fired; FP +%d pending reward banked." % [
		worldboss_raid_friend_helper_name,
		bossraid_helper_attack_count,
		bossraid_pending_friend_points,
	]
	worldboss_raid_friend_dialog_visible = true
	worldboss_raid_friend_dialog_text = bossraid_last_helper_action
	_worldboss_raid_set_event("BossRaid mode-7 match counter reached zero; helper skill and attackDemon fired.")
	_update_worldboss_raid_runtime_label()
	if enemy_index >= 0:
		await _enemy_attack(enemy_index)


func _update_worldboss_raid_runtime_label() -> void:
	if worldboss_raid_runtime_label == null:
		return
	var show_label := worldboss_raid_runtime_enabled and worldboss_raid_debug_hud and not embedded_preview_board_only
	worldboss_raid_runtime_label.visible = show_label
	if not show_label:
		worldboss_raid_runtime_label.text = ""
		_update_worldboss_raid_presentation_hud()
		return
	var suffix := ""
	match worldboss_raid_runtime_mode:
		"worldboss":
			suffix = "DMG %d/%d  BLK %d/%d  shield %d  phase %s  seq %d" % [
				worldboss_raid_pending_damage,
				worldboss_raid_submitted_total_damage,
				worldboss_raid_pending_block,
				worldboss_raid_submitted_total_block,
				worldboss_shield_value,
				worldboss_phase,
				worldboss_raid_seq,
			]
		"raid":
			suffix = "pending %d  rows %d  chunk %d  %s  seq %d" % [worldboss_raid_pending_damage, worldboss_raid_damage_log.size(), raid_chunk_index, raid_assist_state, worldboss_raid_seq]
		"bossraid":
			suffix = "match %d/%d  cd %d  FP +%d/%d  helper %s" % [worldboss_raid_match_count, worldboss_raid_match_count_reset, bossraid_helper_cooldown, bossraid_pending_friend_points, bossraid_total_friend_points, worldboss_raid_friend_code]
	if worldboss_raid_timer_active and worldboss_raid_time_limit_seconds > 0:
		suffix = "%s  time %ds" % [suffix, int(ceil(worldboss_raid_time_remaining))]
	worldboss_raid_runtime_label.text = "%s mode%d  %s  %s" % [
		worldboss_raid_runtime_mode.to_upper(),
		worldboss_raid_game_mode,
		_worldboss_raid_state_label(),
		suffix,
	]
	_update_worldboss_raid_presentation_hud()


func _worldboss_raid_presentation_visible() -> bool:
	return worldboss_raid_runtime_enabled and not embedded_preview_board_only


func _update_worldboss_raid_presentation_hud() -> void:
	if worldboss_raid_presentation_root == null:
		return
	var visible := _worldboss_raid_presentation_visible()
	worldboss_raid_presentation_root.visible = visible
	if not visible:
		return
	if worldboss_raid_banner_root != null:
		worldboss_raid_banner_root.visible = worldboss_raid_runtime_mode == "worldboss"
		var banner_label := worldboss_raid_presentation_labels.get("banner", null) as Label
		if banner_label != null:
			banner_label.text = "WORLD BOSS APPEARS"
	if worldboss_raid_counter_panel != null:
		worldboss_raid_counter_panel.visible = true
	var title := worldboss_raid_presentation_labels.get("counter_title", null) as Label
	var left := worldboss_raid_presentation_labels.get("counter_left", null) as Label
	var middle := worldboss_raid_presentation_labels.get("counter_middle", null) as Label
	var right := worldboss_raid_presentation_labels.get("counter_right", null) as Label
	if title == null or left == null or middle == null or right == null:
		return
	match worldboss_raid_runtime_mode:
		"worldboss":
			title.text = "WORLDBOSS DAMAGE / BLOCK / SHIELD"
			left.text = "DAMAGE %s" % _worldboss_raid_format_number(maxi(worldboss_raid_visible_damage, worldboss_raid_submitted_total_damage))
			middle.text = "BLOCKS %s SHIELD %s" % [_worldboss_raid_format_number(maxi(worldboss_raid_visible_block, worldboss_raid_submitted_total_block)), _worldboss_raid_format_number(worldboss_shield_value)]
			right.text = "PHASE %s SEQ %d" % [worldboss_phase, worldboss_raid_seq]
		"raid":
			title.text = "RAID TURNOVER DAMAGE LOG"
			left.text = "HP %s>%s" % [_worldboss_raid_format_number(raid_shared_hp_before), _worldboss_raid_format_number(raid_shared_hp_after)]
			middle.text = "CHUNK %d / %s" % [raid_chunk_index, raid_assist_state.to_upper()]
			right.text = _worldboss_raid_damage_log_summary()
		"bossraid":
			title.text = "BOSS RAID FRIEND HELPER"
			left.text = "%s / %s" % [worldboss_raid_friend_name, worldboss_raid_friend_code]
			middle.text = "CD %d/%d ATK %d" % [bossraid_helper_cooldown, bossraid_helper_cooldown_reset, bossraid_helper_attack_count]
			right.text = "FP +%d / %d" % [bossraid_pending_friend_points, bossraid_total_friend_points]
		_:
			title.text = "WORLD BOSS / RAID"
			left.text = ""
			middle.text = ""
			right.text = ""
	if worldboss_raid_friend_dialog_root != null:
		worldboss_raid_friend_dialog_root.visible = worldboss_raid_runtime_mode == "bossraid" and worldboss_raid_friend_dialog_visible
		var portrait := worldboss_raid_presentation_labels.get("friend_portrait", null) as TextureRect
		if portrait != null:
			_set_card_face_portrait_texture(portrait, worldboss_raid_friend_helper_card_id, "face", worldboss_raid_friend_portrait_path)
		var friend_name_label := worldboss_raid_presentation_labels.get("friend_name", null) as Label
		if friend_name_label != null:
			friend_name_label.text = "%s  Lv.%d" % [worldboss_raid_friend_name, maxi(worldboss_raid_game_mode, 1)]
		var helper_label := worldboss_raid_presentation_labels.get("friend_helper", null) as Label
		if helper_label != null:
			helper_label.text = worldboss_raid_friend_helper_name
		var dialog_label := worldboss_raid_presentation_labels.get("friend_dialog", null) as Label
		if dialog_label != null:
			dialog_label.text = worldboss_raid_friend_dialog_text


func _worldboss_raid_damage_log_summary() -> String:
	if worldboss_raid_damage_log.is_empty():
		return "LOG WAITING"
	var latest := worldboss_raid_damage_log[worldboss_raid_damage_log.size() - 1]
	return "SEQ %d / %s DMG / C%d HP %s" % [
		_safe_int(latest.get("seq", worldboss_raid_seq), worldboss_raid_seq),
		_worldboss_raid_format_number(_safe_int(latest.get("damage", 0), 0)),
		_safe_int(latest.get("chunk_index", raid_chunk_index), raid_chunk_index),
		_worldboss_raid_format_number(_safe_int(latest.get("shared_hp_after", raid_shared_hp_after), raid_shared_hp_after)),
	]


func _worldboss_raid_load_texture(path: String) -> Texture2D:
	var clean_path := path.strip_edges()
	if clean_path == "" or not ResourceLoader.exists(clean_path):
		return null
	return load(clean_path) as Texture2D


func _worldboss_raid_counter_text() -> String:
	var left := worldboss_raid_presentation_labels.get("counter_left", null) as Label
	var middle := worldboss_raid_presentation_labels.get("counter_middle", null) as Label
	var right := worldboss_raid_presentation_labels.get("counter_right", null) as Label
	return "%s | %s | %s" % [
		left.text if left != null else "",
		middle.text if middle != null else "",
		right.text if right != null else "",
	]


func _worldboss_raid_dialog_text() -> String:
	var dialog_label := worldboss_raid_presentation_labels.get("friend_dialog", null) as Label
	return dialog_label.text if dialog_label != null else worldboss_raid_friend_dialog_text


func _play_worldboss_raid_intro_banner_if_needed() -> void:
	if worldboss_raid_intro_banner_played or worldboss_raid_runtime_mode != "worldboss" or worldboss_raid_banner_root == null:
		return
	worldboss_raid_intro_banner_played = true
	worldboss_raid_banner_root.visible = true
	worldboss_raid_banner_root.modulate = Color(1.0, 1.0, 1.0, 0.0)
	worldboss_raid_banner_root.scale = Vector2(0.96, 0.96)
	_play_sound(SOUND_HELLBOSS_BUGLE, -4.0)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(worldboss_raid_banner_root, "modulate:a", 1.0, 0.16)
	tween.tween_property(worldboss_raid_banner_root, "scale", Vector2(1.0, 1.0), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tween.finished
	var warning := worldboss_raid_banner_root.get_node_or_null("DevilWarning") as CanvasItem
	if warning != null:
		var pulse := create_tween()
		pulse.tween_property(warning, "scale", Vector2(1.0, 1.18), 0.18)
		pulse.tween_property(warning, "scale", Vector2.ONE, 0.16)
		await pulse.finished


func _worldboss_raid_runtime_state() -> Dictionary:
	return {
		"enabled": worldboss_raid_runtime_enabled,
		"production": worldboss_raid_production_enabled,
		"debug_hud": worldboss_raid_debug_hud,
		"mode": worldboss_raid_runtime_mode,
		"game_mode": worldboss_raid_game_mode,
		"attempt_id": worldboss_raid_attempt_id,
		"source": worldboss_raid_source,
		"state_code": worldboss_raid_state_code,
		"state_label": _worldboss_raid_state_label(),
		"seq": worldboss_raid_seq,
		"time_limit_seconds": worldboss_raid_time_limit_seconds,
		"time_remaining": worldboss_raid_time_remaining,
		"timer_active": worldboss_raid_timer_active,
		"result_reason": worldboss_raid_result_reason,
		"result_submitted": worldboss_raid_result_submitted,
		"pending_damage": worldboss_raid_pending_damage,
		"pending_block": worldboss_raid_pending_block,
		"visible_damage": worldboss_raid_visible_damage,
		"visible_block": worldboss_raid_visible_block,
		"submitted_total_damage": worldboss_raid_submitted_total_damage,
		"submitted_total_block": worldboss_raid_submitted_total_block,
		"damage_score": worldboss_raid_damage_score,
		"block_score": worldboss_raid_block_score,
		"damage_rank": worldboss_raid_damage_rank,
		"block_rank": worldboss_raid_block_rank,
		"phase": worldboss_phase,
		"phase_thresholds": worldboss_phase_thresholds.duplicate(),
		"phase_crossed_this_turn": worldboss_phase_crossed_this_turn.duplicate(),
		"shield_value": worldboss_shield_value,
		"shield_mitigated_total": worldboss_shield_mitigated_total,
		"raid_shared_hp_before": raid_shared_hp_before,
		"raid_shared_hp_after": raid_shared_hp_after,
		"raid_shared_hp_max": raid_shared_hp_max,
		"raid_chunk_index": raid_chunk_index,
		"raid_chunk_crossed": raid_chunk_crossed,
		"raid_assist_state": raid_assist_state,
		"raid_first_attack": worldboss_raid_raid_first_attack,
		"raid_key": worldboss_raid_raid_key,
		"friend_code": worldboss_raid_friend_code,
		"match_count": worldboss_raid_match_count,
		"match_count_reset": worldboss_raid_match_count_reset,
		"bossraid_helper_cooldown": bossraid_helper_cooldown,
		"bossraid_helper_cooldown_reset": bossraid_helper_cooldown_reset,
		"bossraid_helper_attack_ready": bossraid_helper_attack_ready,
		"bossraid_helper_attack_count": bossraid_helper_attack_count,
		"bossraid_last_helper_action": bossraid_last_helper_action,
		"bossraid_pending_friend_points": bossraid_pending_friend_points,
		"bossraid_total_friend_points": bossraid_total_friend_points,
		"last_endpoint": worldboss_raid_last_endpoint,
		"last_payload": worldboss_raid_last_payload.duplicate(true),
		"damage_log": worldboss_raid_damage_log.duplicate(true),
		"event_log": worldboss_raid_event_log.duplicate(true),
		"label_text": worldboss_raid_runtime_label.text if worldboss_raid_runtime_label != null else "",
		"production_hud_visible": worldboss_raid_presentation_root.visible if worldboss_raid_presentation_root != null else false,
		"banner_visible": worldboss_raid_banner_root.visible if worldboss_raid_banner_root != null else false,
		"counter_text": _worldboss_raid_counter_text(),
		"raid_damage_log_text": _worldboss_raid_damage_log_summary(),
		"bossraid_friend_dialog_visible": worldboss_raid_friend_dialog_root.visible if worldboss_raid_friend_dialog_root != null else false,
		"bossraid_friend_dialog_text": _worldboss_raid_dialog_text(),
		"bossraid_friend_name": worldboss_raid_friend_name,
		"bossraid_helper_name": worldboss_raid_friend_helper_name,
		"bossraid_friend_card_id": worldboss_raid_friend_helper_card_id,
		"bossraid_friend_crop_set": _bossraid_friend_portrait_crop_set(),
		"bossraid_friend_force": worldboss_raid_friend_force,
	}


func debug_worldboss_raid_runtime_state() -> Dictionary:
	return _worldboss_raid_runtime_state()


func _bossraid_friend_portrait_crop_set() -> String:
	var portrait: Object = worldboss_raid_presentation_labels.get("friend_portrait", null) as Object
	if portrait != null and portrait.has_method("debug_crop_set"):
		return str(portrait.call("debug_crop_set"))
	return ""


func debug_worldboss_raid_force_turn_over() -> Dictionary:
	return _worldboss_raid_submit_turn_over_if_needed("debug")


func debug_worldboss_raid_force_end_branch(branch: String = "win") -> Dictionary:
	var normalized := branch.strip_edges().to_lower()
	var victory := normalized == "win" or normalized == "clear" or _all_enemies_defeated()
	worldboss_raid_result_reason = ""
	worldboss_raid_result_submitted = false
	return _worldboss_raid_submit_end_branch(victory, normalized)


func debug_worldboss_raid_resolve_sample_player_match() -> Dictionary:
	if not worldboss_raid_runtime_enabled:
		return _worldboss_raid_runtime_state()
	var sample_path := _debug_worldboss_raid_sample_path()
	if sample_path.size() < MIN_LINK_LENGTH:
		var first_enemy := _worldboss_raid_first_living_enemy_index()
		if first_enemy >= 0:
			var enemy := enemies[first_enemy] as Dictionary
			var damage := maxi(int(enemy.get("max_health", 100)) / 8, 25)
			var current_health := maxi(int(enemy.get("health", 0)), 0)
			var applied_damage := mini(current_health, damage)
			enemy["health"] = maxi(current_health - damage, 0)
			enemies[first_enemy] = enemy
			_worldboss_raid_record_enemy_damage(enemy, damage, applied_damage)
			if int(enemy.get("health", 0)) <= 0:
				_mark_enemy_defeated(first_enemy)
		_worldboss_raid_record_block_clear(MIN_LINK_LENGTH)
		_worldboss_raid_submit_turn_over_if_needed("debug_sample")
		if _worldboss_raid_is_bossraid_mode():
			await _worldboss_raid_advance_bossraid_mode7_turn()
		return _worldboss_raid_runtime_state()
	var outcome := _build_initial_link_outcome(sample_path)
	await _resolve_cycle_from_outcome(outcome, true)
	return _worldboss_raid_runtime_state()


func _debug_worldboss_raid_sample_path() -> Array[int]:
	for start_index in slot_tiles.size():
		if slot_tiles[start_index] == null:
			continue
		var kind := String((slot_tiles[start_index] as Dictionary).get("kind", ""))
		if not BASIC_TILE_KINDS.has(kind):
			continue
		var path: Array[int] = [start_index]
		if _debug_worldboss_raid_extend_path(path, kind):
			return path
	return []


func _debug_worldboss_raid_extend_path(path: Array[int], kind: String) -> bool:
	if path.size() >= MIN_LINK_LENGTH and _path_is_valid(path):
		return true
	var current_slot := int(path[path.size() - 1])
	for neighbor in _adjacent_slots(current_slot):
		if path.has(neighbor) or neighbor < 0 or neighbor >= slot_tiles.size():
			continue
		var tile: Variant = slot_tiles[neighbor]
		if tile == null:
			continue
		var tile_kind := String((tile as Dictionary).get("kind", ""))
		if tile_kind != kind and tile_kind != TILE_RAINBOW:
			continue
		path.append(neighbor)
		if _path_is_valid(path) and _debug_worldboss_raid_extend_path(path, kind):
			return true
		path.pop_back()
	return false


func _pvp_duel_configured_rival_max_health() -> int:
	var meta := _battle_mode_meta_from_config()
	for key in ["rival_team_hp", "rival_max_health", "enemy_team_hp", "team_hp"]:
		if meta.has(key):
			return maxi(_safe_int(meta.get(key, 0), 0), 0)
		if battle_config.has(key):
			return maxi(_safe_int(battle_config.get(key, 0), 0), 0)
	return 0


func _pvp_duel_rival_name() -> String:
	var meta := _battle_mode_meta_from_config()
	var rival_name := str(meta.get("rival_name", meta.get("name", "Rival"))).strip_edges()
	return rival_name if rival_name != "" else "Rival"


func _set_pvp_duel_action_summary(text: String) -> void:
	pvp_duel_action_summary = text.strip_edges()
	if pvp_duel_enabled and pvp_duel_action_label != null:
		_update_hud()


func _pvp_duel_slot_label(index: int, enemy: Dictionary = {}) -> String:
	var slot_number := index + 1
	var color_text := str(enemy.get("color", "")).strip_edges().to_upper()
	if color_text.length() > 4:
		color_text = color_text.substr(0, 4)
	if color_text == "":
		color_text = "S%d" % slot_number
	return "%s S%d" % [color_text, slot_number]


func _pvp_duel_enemy_status_text(index: int, enemy: Dictionary) -> String:
	var label := _pvp_duel_slot_label(index, enemy)
	var max_health := maxi(int(enemy.get("max_health", 1)), 1)
	var health := clampi(int(enemy.get("health", 0)), 0, max_health)
	if not _safe_bool(enemy.get("alive", false)) or health <= 0:
		return "%s KO" % label
	return "%s %d/%d" % [label, health, max_health]


func _pvp_duel_plan_summary(plan: Dictionary) -> String:
	var rival_label := _pvp_duel_rival_name().to_upper()
	match str(plan.get("type", "")):
		"path":
			var path := _typed_int_array(plan.get("path", []))
			var color_counts := {
				TILE_RED: 0,
				TILE_BLUE: 0,
				TILE_GREEN: 0,
				TILE_YELLOW: 0,
			}
			for slot_index in path:
				if slot_index < 0 or slot_index >= slot_tiles.size():
					continue
				var tile = slot_tiles[slot_index]
				if tile == null:
					continue
				var kind := String(tile.get("kind", ""))
				if color_counts.has(kind):
					color_counts[kind] = int(color_counts[kind]) + 1
			var best_color := ""
			var best_count := 0
			for color in BASIC_TILE_KINDS:
				var count := int(color_counts.get(color, 0))
				if count > best_count:
					best_color = color
					best_count = count
			var color_label := best_color.to_upper() if best_color != "" else "MIX"
			return "%s LINK %s x%d" % [rival_label, color_label, path.size()]
		"hammer":
			return "%s HAMMER" % rival_label
		"shift":
			return "%s SHIFT" % rival_label
		_:
			return "%s THINKING" % rival_label


func _typed_int_array(source: Variant) -> Array[int]:
	var result: Array[int] = []
	if source is Array:
		for value in (source as Array):
			result.append(int(value))
	return result


func _load_battle_config() -> void:
	battle_stages = _duplicate_stage_list(DEFAULT_STAGES)
	battle_config.clear()
	battle_reward_config.clear()
	return_scene_path = ""
	reward_exp_override = -1
	reward_gold_override = -1
	use_legacy_random_chests = true
	reward_card_granted = false
	reward_card_data.clear()
	reward_card_catalog_id = 0
	reward_sequence_played = false
	end_reward_sequence_in_progress = false
	mode_progress_applied = false
	pvp_duel_action_summary = ""
	end_granted_rewards.clear()
	pending_treasures.clear()
	opened_treasures.clear()
	stage_treasure_entries.clear()
	collected_treasure_stage_indices.clear()
	treasure_open_in_progress = false
	_clear_world_treasure_pickup()
	end_first_clear_bonus = false
	end_perfect_clear_bonus = false
	end_perfect_clear_this_run = false
	boss_dialog_active = false
	boss_dialog_stage_keys.clear()
	battle_background_path = ""
	boss_stage_index = -1
	battle_stage_layouts.clear()
	current_stage_layout.clear()
	current_stage_special_kinds.clear()
	current_stage_random_specials_enabled = true
	current_stage_refill_injection.clear()
	current_stage_refill_counter = 0
	current_stage_board_hooks.clear()
	current_stage_timeline_hooks.clear()
	current_stage_test_tools.clear()
	current_stage_refill_sequence_index = 0
	current_stage_opening_board_consumed = false
	current_stage_seed = 0
	current_stage_pre_effect_snapshot.clear()
	current_stage_start_snapshot.clear()
	configured_start_stage_index = 0
	embedded_preview_overlay_config = EMBEDDED_PREVIEW_OVERLAY_DEFAULTS.duplicate(true)
	embedded_preview_board_only = false
	configured_battle_seed = 0
	configured_fixed_seed_replay = false
	pvp_duel_enabled = false
	pvp_duel_turn_owner = "player"
	pvp_duel_rival_max_health = 0
	pvp_duel_rival_health = 0
	pvp_duel_slot_max_healths.clear()
	pvp_duel_debug_capture_state = ""
	guild_battle_damage_dealt = 0
	guild_battle_boss_damage_dealt = 0
	_reset_worldboss_raid_runtime()

	if not embedded_preview_battle_config.is_empty():
		battle_config = embedded_preview_battle_config.duplicate(true)
	else:
		var state := _game_state()
		if state != null and state.has_method("consume_pending_battle_config"):
			var pending_config: Dictionary = state.consume_pending_battle_config()
			if not pending_config.is_empty():
				battle_config = pending_config.duplicate(true)

	if not battle_config.is_empty():
		var configured_stages := _sanitize_stage_list(battle_config.get("stages", []))
		if not configured_stages.is_empty():
			battle_stages = configured_stages
			battle_background_path = String(battle_config.get("background_path", ""))
			return_scene_path = String(battle_config.get("return_scene_path", ""))
			use_legacy_random_chests = _safe_bool(battle_config.get("use_legacy_random_chests", true))
			if battle_config.get("card_reward", {}) is Dictionary:
				battle_reward_config = battle_config.get("card_reward", {}).duplicate(true)
			if battle_config.get("stage_layouts", []) is Array:
				for layout in battle_config.get("stage_layouts", []):
					if layout is Dictionary:
						battle_stage_layouts.append((layout as Dictionary).duplicate(true))
		if battle_config.get("rewards", {}) is Dictionary:
			var rewards: Dictionary = battle_config.get("rewards", {})
			reward_exp_override = int(rewards.get("exp_repeat", rewards.get("exp", -1)))
			reward_gold_override = int(rewards.get("gold_repeat", rewards.get("gold", -1)))
		stage_treasure_entries = _extract_stage_treasure_entries_from_config()
		boss_stage_index = int(battle_config.get("boss_stage_index", -1))
		configured_start_stage_index = _resolve_configured_start_stage_index(battle_config, battle_stages.size())
		embedded_preview_board_only = embedded_preview_mode and _preview_config_flag(
			battle_config,
			"preview_board_only",
			"embedded_preview_board_only"
		)
		embedded_preview_overlay_config = _sanitize_embedded_preview_overlay_config(
			battle_config.get("preview_overlay", battle_config.get("embedded_preview_overlay", false))
		)
		configured_battle_seed = _configured_seed_from_config(battle_config)
		configured_fixed_seed_replay = _configured_fixed_seed_from_config(battle_config)

	_configure_worldboss_raid_runtime_from_config()
	_configure_pvp_duel_mode_from_config()
	_apply_configured_layout_adjustments()
	_ensure_enemy_slot_count(_max_stage_enemy_count())
	_apply_configured_background()


func _duplicate_stage_list(source_stages: Array) -> Array:
	var result: Array = []
	for stage in source_stages:
		var stage_result: Array = []
		if stage is Array:
			for enemy in stage:
				if enemy is Dictionary:
					stage_result.append(enemy.duplicate(true))
		result.append(stage_result)
	return result


func _sanitize_stage_list(source_stages) -> Array:
	var result: Array = []
	if source_stages is not Array:
		return result
	for stage in source_stages:
		if stage is not Array:
			continue
		var stage_result: Array = []
		for enemy in stage:
			if enemy is not Dictionary:
				continue
			var enemy_data: Dictionary = enemy
			var stage_enemy := _sanitize_stage_enemy(enemy_data)
			if not stage_enemy.is_empty():
				stage_result.append(stage_enemy)
		if not stage_result.is_empty():
			result.append(stage_result)
	return result


func _extract_stage_treasure_entries_from_config() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for _index in range(battle_stages.size()):
		entries.append({})
	if battle_config.is_empty():
		return entries
	var raw_entries: Variant = battle_config.get("treasure_entries", [])
	if raw_entries is Array and not raw_entries.is_empty():
		return _sanitize_treasure_entries(raw_entries, battle_stages.size())
	var quest_info_variant: Variant = battle_config.get("quest_info", {})
	if quest_info_variant is not Dictionary:
		return entries
	var reward_variant: Variant = (quest_info_variant as Dictionary).get("reward", {})
	if reward_variant is not Dictionary:
		return entries
	var reward := reward_variant as Dictionary
	if int(reward.get("type", 0)) <= 0:
		return entries
	if entries.is_empty():
		return entries
	entries[entries.size() - 1] = reward.duplicate(true)
	return entries


func _sanitize_treasure_entries(source_entries: Array, required_size: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for _index in range(maxi(required_size, 0)):
		result.append({})
	for index in range(mini(source_entries.size(), result.size())):
		if source_entries[index] is Dictionary:
			result[index] = (source_entries[index] as Dictionary).duplicate(true)
	return result


func _sanitize_stage_enemy(enemy_data: Dictionary) -> Dictionary:
	var monster_id := int(enemy_data.get("monster_id", -1))
	if monster_id > 0:
		var resolved := monster_catalog.build_battle_enemy(monster_id, enemy_data)
		if resolved.is_empty():
			return {}
		return resolved

	return {
		"name": String(enemy_data.get("name", "Enemy")),
		"max_health": maxi(int(enemy_data.get("max_health", 80)), 1),
		"damage": maxi(int(enemy_data.get("damage", 10)), 0),
		"timer": maxi(int(enemy_data.get("timer", 2)), 1),
		"timer_reset": maxi(int(enemy_data.get("timer_reset", enemy_data.get("timer", 2))), 1),
		"texture_path": String(enemy_data.get("texture_path", "")),
		"visual_scale": maxf(_safe_float(enemy_data.get("visual_scale", enemy_data.get("scale_multiplier", enemy_data.get("scale", 1.0))), 1.0), 0.1),
		"visual_offset": _vector2_from_variant(enemy_data.get("visual_offset", enemy_data.get("offset", Vector2.ZERO)), Vector2.ZERO),
		"flip_h": _safe_bool(enemy_data.get("flip_h", enemy_data.get("face_player", false))),
		"face_player": _safe_bool(enemy_data.get("face_player", enemy_data.get("flip_h", false))),
		"color": String(enemy_data.get("color", enemy_data.get("element", ""))).strip_edges().to_lower(),
		"element": String(enemy_data.get("element", enemy_data.get("color", ""))).strip_edges().to_lower(),
		"hp_model": String(enemy_data.get("hp_model", "")),
		"mirrored_player_slot_health": maxi(int(enemy_data.get("mirrored_player_slot_health", enemy_data.get("max_health", 80))), 1),
		"slot_index": maxi(int(enemy_data.get("slot_index", 0)), 0),
		"monster_id": monster_id,
		"category": String(enemy_data.get("category", enemy_data.get("aType", ""))),
		"level": maxi(int(enemy_data.get("level", 1)), 1),
		"size": maxi(int(enemy_data.get("size", 1)), 1),
		"weakness": maxi(int(enemy_data.get("weakness", 0)), 0),
		"ability": String(enemy_data.get("ability", "")),
		"intro_quote": String(enemy_data.get("intro_quote", "")),
		"intro_quotes": _normalized_quote_list(enemy_data.get("intro_quotes", [])),
		"defeat_quote": String(enemy_data.get("defeat_quote", "")),
		"raw_damage": maxi(int(enemy_data.get("raw_damage", enemy_data.get("damage", 10))), 0),
		"raw_health": maxi(int(enemy_data.get("raw_health", enemy_data.get("max_health", 80))), 1),
		"attack_animation_id": _normalized_attack_profile_id(enemy_data.get("attack_animation_id", enemy_data.get("attack_id", enemy_data.get("attack_profile_id", enemy_data.get("a_type", 0)))), _attack_profile_from_text("%s %s %s %s" % [str(enemy_data.get("name", "")), str(enemy_data.get("category", "")), str(enemy_data.get("aType", "")), str(enemy_data.get("ability", ""))], ATTACK_PROFILE_WARRIOR)),
		"boss_attack_profile": String(enemy_data.get("boss_attack_profile", enemy_data.get("attack_profile", ""))),
		"world_boss": _safe_bool(enemy_data.get("world_boss", false)),
		"guild_boss": _safe_bool(enemy_data.get("guild_boss", false)),
	}


func _battle_test_tools_config(source: Dictionary) -> Dictionary:
	for key in ["test_tools", "dev_tools", "playtest"]:
		var value: Variant = source.get(key, {})
		if value is Dictionary:
			return (value as Dictionary).duplicate(true)
	return {}


func _configured_seed_from_config(source: Dictionary) -> int:
	for key in ["seed", "battle_seed", "board_seed", "replay_seed", "fixed_seed_value"]:
		if source.has(key):
			return int(source.get(key, 0))
	var tools := _battle_test_tools_config(source)
	for key in ["seed", "battle_seed", "board_seed", "replay_seed", "fixed_seed_value"]:
		if tools.has(key):
			return int(tools.get(key, 0))
	return 0


func _configured_fixed_seed_from_config(source: Dictionary) -> bool:
	for key in ["fixed_seed_replay", "fixed_seed", "use_fixed_seed", "seed_replay"]:
		if source.has(key):
			return _safe_bool(source.get(key, false))
	var tools := _battle_test_tools_config(source)
	for key in ["fixed_seed_replay", "fixed_seed", "use_fixed_seed", "seed_replay"]:
		if tools.has(key):
			return _safe_bool(tools.get(key, false))
	return false


func _mission_forge_runtime_enabled() -> bool:
	if embedded_preview_mode:
		return true
	if _safe_bool(_first_present_value(battle_config, ["mission_forge_runtime", "editor_runtime", "forge_runtime", "preview_runtime"], false)):
		return true
	var tools := _battle_test_tools_config(battle_config)
	return _safe_bool(_first_present_value(tools, ["mission_forge_runtime", "editor_runtime", "forge_runtime", "preview_runtime"], false))


func _mission_forge_test_tool_enabled(flag_name: String, alternate_names: Array = []) -> bool:
	if _mission_forge_runtime_enabled():
		return true
	if flag_name != "" and _safe_bool(current_stage_test_tools.get(flag_name, false)):
		return true
	for name_variant in alternate_names:
		var alternate := String(name_variant)
		if alternate != "" and _safe_bool(current_stage_test_tools.get(alternate, false)):
			return true
	return false


func _ensure_stage_layout_capacity(stage_index: int) -> void:
	while battle_stage_layouts.size() <= stage_index:
		battle_stage_layouts.append({})


func _stage_slot_index_from_lane_value(lane_variant: Variant, active_count: int) -> int:
	if active_count <= 0:
		return -1
	if lane_variant is int or lane_variant is float:
		return clampi(int(lane_variant), 0, active_count - 1)
	var lane_text := String(lane_variant).strip_edges().to_lower().replace("-", "_").replace(" ", "_")
	if lane_text == "":
		return -1
	if lane_text.is_valid_int():
		return clampi(int(lane_text) - 1, 0, active_count - 1)
	match lane_text:
		"left", "front_left", "lane_left":
			return 0
		"center", "centre", "mid", "middle":
			return clampi(active_count / 2, 0, active_count - 1)
		"right", "front_right", "lane_right":
			return active_count - 1
		"back_left", "rear_left":
			return clampi(maxi(active_count - 2, 0), 0, active_count - 1)
		"back_right", "rear_right":
			return active_count - 1
		"top", "upper":
			return 0
		"bottom", "lower":
			return active_count - 1
	return -1


func _enemy_slot_index_from_data(enemy_data: Dictionary, active_count: int) -> int:
	if active_count <= 0:
		return -1
	if enemy_data.has("slot_index"):
		return clampi(int(enemy_data.get("slot_index", -1)), 0, active_count - 1)
	for key in ["encounter_slot", "stage_slot", "lane_index"]:
		if enemy_data.has(key):
			return clampi(int(enemy_data.get(key, 1)) - 1, 0, active_count - 1)
	if enemy_data.has("lane"):
		return _stage_slot_index_from_lane_value(enemy_data.get("lane", ""), active_count)
	return -1


func _ordered_stage_entries_for_load(stage_source: Array) -> Array:
	if stage_source.is_empty():
		return []
	var ordered: Array = []
	ordered.resize(stage_source.size())
	var unplaced: Array = []
	for entry_variant in stage_source:
		if entry_variant is not Dictionary:
			continue
		var entry := (entry_variant as Dictionary).duplicate(true)
		var slot_index := _enemy_slot_index_from_data(entry, stage_source.size())
		if slot_index >= 0 and slot_index < ordered.size() and ordered[slot_index] == null:
			ordered[slot_index] = entry
		else:
			unplaced.append(entry)
	var result: Array = []
	var unplaced_index := 0
	for slot_index in range(ordered.size()):
		var entry_variant: Variant = ordered[slot_index]
		if entry_variant == null and unplaced_index < unplaced.size():
			entry_variant = unplaced[unplaced_index]
			unplaced_index += 1
		if entry_variant is Dictionary:
			result.append((entry_variant as Dictionary).duplicate(true))
	while unplaced_index < unplaced.size():
		var extra_variant: Variant = unplaced[unplaced_index]
		if extra_variant is Dictionary:
			result.append((extra_variant as Dictionary).duplicate(true))
		unplaced_index += 1
	return result


func _hot_apply_allowed_enemy_fields() -> Array[String]:
	return [
		"name",
		"max_health",
		"raw_health",
		"damage",
		"raw_damage",
		"timer",
		"timer_reset",
		"intro_quote",
		"intro_quotes",
		"defeat_quote",
		"slot_index",
		"lane",
		"encounter_slot",
		"stage_slot",
		"lane_index",
		"texture_path",
	]


func _normalized_hot_apply_enemy_update(source_variant: Variant) -> Dictionary:
	if source_variant is not Dictionary:
		return {}
	var source := (source_variant as Dictionary).duplicate(true)
	var result: Dictionary = {}
	var enemy_index := int(_first_present_value(source, ["enemy_index", "wave_enemy_index", "selected_enemy_index"], -1))
	if enemy_index >= 0:
		result["enemy_index"] = enemy_index
	var name_variant: Variant = _first_present_value(source, ["name", "enemy_name"], null)
	if name_variant != null:
		result["name"] = String(name_variant)
	var hp_variant: Variant = _first_present_value(source, ["max_health", "hp", "enemy_hp"], null)
	if hp_variant != null:
		var hp_value := maxi(int(hp_variant), 1)
		result["max_health"] = hp_value
		result["raw_health"] = maxi(int(_first_present_value(source, ["raw_health"], hp_value)), 1)
	var damage_variant: Variant = _first_present_value(source, ["damage", "atk", "enemy_damage"], null)
	if damage_variant != null:
		var damage_value := maxi(int(damage_variant), 0)
		result["damage"] = damage_value
		result["raw_damage"] = maxi(int(_first_present_value(source, ["raw_damage"], damage_value)), 0)
	var timer_variant: Variant = _first_present_value(source, ["timer", "enemy_timer", "turn_timer"], null)
	if timer_variant != null:
		var timer_value := maxi(int(timer_variant), 1)
		result["timer"] = timer_value
		result["timer_reset"] = maxi(int(_first_present_value(source, ["timer_reset"], timer_value)), 1)
	for key in ["intro_quote", "intro_quotes", "defeat_quote", "texture_path"]:
		if source.has(key):
			result[key] = _normalized_quote_list(source.get(key)) if key == "intro_quotes" else source.get(key)
	for lane_key in ["slot_index", "lane", "encounter_slot", "stage_slot", "lane_index"]:
		if source.has(lane_key):
			result[lane_key] = source.get(lane_key)
	return result


func _first_present_value(source: Dictionary, keys: Array, default_value: Variant = null) -> Variant:
	for key_variant in keys:
		var key := String(key_variant)
		if source.has(key):
			return source.get(key)
	return default_value


func _first_present_dictionary(source: Dictionary, keys: Array) -> Dictionary:
	for key_variant in keys:
		var key := String(key_variant)
		var value: Variant = source.get(key, {})
		if value is Dictionary:
			return (value as Dictionary).duplicate(true)
	return {}


func _normalize_tile_kind_name(kind_variant: Variant) -> String:
	var raw := String(kind_variant).strip_edges().to_lower().replace("-", "_").replace(" ", "_")
	if raw == "":
		return ""
	if BASIC_TILE_KINDS.has(raw) or SPECIAL_TILE_KINDS.has(raw):
		return raw
	match raw:
		"r", "red", "warrior":
			return TILE_RED
		"b", "blue", "mage":
			return TILE_BLUE
		"g", "green", "archer":
			return TILE_GREEN
		"y", "yellow", "thief", "rogue":
			return TILE_YELLOW
		"rainbow_tile":
			return TILE_RAINBOW
		"dynamite", "dynamite_block":
			return TILE_DYNAMITE
		"doublebow", "double_bow", "triplearrow", "triple_arrow", "triple_bow", "12shot_bow":
			return TILE_TRIPLE_ARROW
		"doublesword", "double_sword":
			return TILE_DOUBLE_SWORD
		"holy_water", "holywater":
			return TILE_HOLY_WATER
	return raw


func _normalize_tile_spawn_spec(source_variant: Variant) -> Dictionary:
	var source: Dictionary = {}
	if source_variant is Dictionary:
		source = (source_variant as Dictionary).duplicate(true)
	elif source_variant is Array:
		var source_array := source_variant as Array
		if source_array.size() >= 3:
			source["row"] = int(source_array[0])
			source["col"] = int(source_array[1])
			source["kind"] = source_array[2]
		elif source_array.size() >= 1:
			source["kind"] = source_array[0]
	else:
		source["kind"] = source_variant
	var kind := _normalize_tile_kind_name(_first_present_value(source, ["kind", "tile", "orb", "special", "type"], ""))
	if kind == "":
		return {}
	var powered := _safe_bool(_first_present_value(source, ["powered", "advanced", "upgraded"], false))
	if kind == TILE_TRIPLE_ARROW:
		kind = TILE_ARROW
		powered = true
	elif kind == TILE_DOUBLE_SWORD:
		kind = TILE_SWORD
		powered = true
	elif kind == TILE_DYNAMITE:
		kind = TILE_BOMB
		powered = true
	elif kind == TILE_POTION_ADVANCED:
		kind = TILE_POTION
		powered = true
	var result := {
		"kind": kind,
		"powered": powered,
	}
	for key in ["row", "col", "slot", "slot_index", "count", "delay", "delay_seconds", "delay_turns", "phase", "message", "label", "speaker"]:
		if source.has(key):
			result[key] = source.get(key)
	var gimmick_variant: Variant = source.get("gimmick", {})
	if gimmick_variant is Dictionary and not (gimmick_variant as Dictionary).is_empty():
		result["gimmick"] = (gimmick_variant as Dictionary).duplicate(true)
	elif _safe_bool(source.get("blocked", false)):
		result["gimmick"] = _blocked_cell_to_gimmick(source)
	return result


func _normalize_tile_spawn_entries(source_variant: Variant) -> Array:
	var result: Array = []
	if source_variant is Array:
		for entry_variant in source_variant:
			var entry := _normalize_tile_spawn_spec(entry_variant)
			if not entry.is_empty():
				result.append(entry)
	else:
		var entry := _normalize_tile_spawn_spec(source_variant)
		if not entry.is_empty():
			result.append(entry)
	return result


func _normalize_board_rows(rows_variant: Variant) -> Array:
	var result: Array = []
	if rows_variant is not Array:
		return result
	var rows := rows_variant as Array
	for row_index in range(rows.size()):
		var row_variant: Variant = rows[row_index]
		var tokens: Array = []
		if row_variant is Array:
			tokens = (row_variant as Array).duplicate(true)
		else:
			var row_text := String(row_variant).strip_edges()
			if row_text == "":
				continue
			if row_text.contains(",") or row_text.contains(" "):
				for token in row_text.replace(",", " ").split(" ", false):
					tokens.append(token)
			else:
				for char_index in range(row_text.length()):
					tokens.append(row_text.substr(char_index, 1))
		for col_index in range(tokens.size()):
			var entry := _normalize_tile_spawn_spec(tokens[col_index])
			if entry.is_empty():
				continue
			entry["row"] = row_index + 1
			entry["col"] = col_index + 1
			result.append(entry)
	return result


func _normalize_opening_board_spec(source_variant: Variant) -> Dictionary:
	var result := {
		"cells": [],
		"fill_missing": true,
		"fallback_to_random": true,
		"allow_dead_board": false,
	}
	if source_variant is Dictionary:
		var source := source_variant as Dictionary
		result["fill_missing"] = _safe_bool(source.get("fill_missing", true))
		result["allow_dead_board"] = _safe_bool(source.get("allow_dead_board", false))
		result["fallback_to_random"] = _safe_bool(source.get("fallback_to_random", true))
		if source.has("cells"):
			result["cells"] = _normalize_tile_spawn_entries(source.get("cells", []))
		elif source.has("rows"):
			result["cells"] = _normalize_board_rows(source.get("rows", []))
		elif source.has("layout"):
			var nested := _normalize_opening_board_spec(source.get("layout", {}))
			result["cells"] = nested.get("cells", [])
		if source.has("fill_kind"):
			result["fill_kind"] = _normalize_tile_kind_name(source.get("fill_kind", ""))
	elif source_variant is Array:
		var source_array := source_variant as Array
		if not source_array.is_empty() and source_array[0] is Dictionary:
			result["cells"] = _normalize_tile_spawn_entries(source_array)
		else:
			result["cells"] = _normalize_board_rows(source_array)
	elif source_variant is String:
		result["cells"] = _normalize_board_rows(String(source_variant).split("\n", false))
	if result["cells"].is_empty():
		return {}
	return result


func _normalize_blocked_cell_entries(source_variant: Variant) -> Array:
	var result: Array = []
	if source_variant is Array:
		for entry_variant in source_variant:
			if entry_variant is Dictionary:
				result.append((entry_variant as Dictionary).duplicate(true))
			elif entry_variant is Array:
				var entry_array := entry_variant as Array
				if entry_array.size() >= 2:
					var entry := {
						"row": int(entry_array[0]),
						"col": int(entry_array[1]),
					}
					if entry_array.size() >= 3:
						entry["type"] = entry_array[2]
					result.append(entry)
	elif source_variant is Dictionary:
		result.append((source_variant as Dictionary).duplicate(true))
	return result


func _normalize_stage_effect_entry(source_variant: Variant) -> Dictionary:
	if source_variant is Dictionary:
		var source := (source_variant as Dictionary).duplicate(true)
		if not source.has("type") and source.has("effect"):
			source["type"] = source.get("effect", "")
		if not source.has("type"):
			if source.has("tiles") or source.has("spawns") or source.has("cells") or source.has("kind"):
				source["type"] = "spawn_tiles"
			elif source.has("music_path") or source.has("path") or source.has("stream"):
				source["type"] = "music_swap"
			elif source.has("quote"):
				source["type"] = "quote"
			elif source.has("text") or source.has("message"):
				source["type"] = "status"
			elif source.has("damage_party_ratio"):
				source["type"] = "damage_party_ratio"
			elif source.has("damage_enemy_ratio") or source.has("damage_enemies_ratio"):
				source["type"] = "damage_enemy_ratio"
		return source
	if source_variant is String:
		return {"type": "status", "text": String(source_variant)}
	return {}


func _normalize_stage_effect_entries(source_variant: Variant) -> Array:
	var result: Array = []
	if source_variant is Array:
		for entry_variant in source_variant:
			var entry := _normalize_stage_effect_entry(entry_variant)
			if not entry.is_empty():
				result.append(entry)
	else:
		var entry := _normalize_stage_effect_entry(source_variant)
		if not entry.is_empty():
			result.append(entry)
	return result


func _normalize_delayed_spawn_entries(source_variant: Variant) -> Array:
	var result: Array = []
	if source_variant is Array:
		for entry_variant in source_variant:
			if entry_variant is Dictionary:
				result.append((entry_variant as Dictionary).duplicate(true))
	elif source_variant is Dictionary:
		result.append((source_variant as Dictionary).duplicate(true))
	return result


func _normalize_stage_board_hooks(layout: Dictionary) -> Dictionary:
	var board := _first_present_dictionary(layout, ["board", "board_hooks", "board_config"])
	var result := {
		"seed": 0,
		"opening_board": {},
		"blocked_cells": [],
		"refill_rules": {},
		"scripted_orb_spawns": [],
		"reset_board_on_start": false,
	}
	result["seed"] = int(_first_present_value(board, ["seed", "board_seed"], _first_present_value(layout, ["seed", "board_seed"], 0)))
	var opening_variant: Variant = _first_present_value(
		board,
		["opening_board", "opening_layout", "rows", "opening_rows"],
		_first_present_value(layout, ["opening_board", "opening_layout", "opening_rows"], null)
	)
	result["opening_board"] = _normalize_opening_board_spec(opening_variant)
	result["blocked_cells"] = _normalize_blocked_cell_entries(
		_first_present_value(board, ["blocked_cells", "blocked"], _first_present_value(layout, ["blocked_cells", "blocked"], []))
	)
	var refill_rules: Dictionary = {}
	var refill_variant: Variant = _first_present_value(
		board,
		["refill_rules", "refill", "refill_config"],
		_first_present_value(layout, ["refill_rules", "refill", "refill_config"], {})
	)
	if refill_variant is Dictionary:
		refill_rules = (refill_variant as Dictionary).duplicate(true)
	var refill_sequence := _normalize_tile_spawn_entries(
		_first_present_value(board, ["refill_sequence", "sequence"], _first_present_value(layout, ["refill_sequence"], []))
	)
	if not refill_sequence.is_empty():
		refill_rules["sequence"] = refill_sequence
	elif refill_rules.get("sequence", []) is Array:
		var normalized_sequence: Array = []
		for entry_variant in refill_rules.get("sequence", []):
			var entry := _normalize_tile_spawn_spec(entry_variant)
			if not entry.is_empty():
				normalized_sequence.append(entry)
		refill_rules["sequence"] = normalized_sequence
	result["refill_rules"] = refill_rules
	result["scripted_orb_spawns"] = _normalize_tile_spawn_entries(
		_first_present_value(
			board,
			["scripted_orb_spawns", "orb_spawns", "scripted_spawns"],
			_first_present_value(layout, ["scripted_orb_spawns", "orb_spawns", "scripted_spawns"], [])
		)
	)
	result["reset_board_on_start"] = _safe_bool(
		_first_present_value(
			board,
			["reset_board_on_start", "reset_on_start"],
			_first_present_value(layout, ["reset_board_on_start", "reset_on_start"], not result["opening_board"].is_empty())
		)
	)
	return result


func _normalize_stage_timeline_hooks(layout: Dictionary) -> Dictionary:
	var timeline := _first_present_dictionary(layout, ["timeline", "encounter_timeline", "encounter"])
	var config_timeline := _first_present_dictionary(battle_config, ["timeline", "encounter_timeline", "encounter"])
	var result := {
		"intro_quote": "",
		"defeat_quote": "",
		"boss_intro_quote": "",
		"stage_music_path": "",
		"wave_start_effects": [],
		"delayed_spawns": [],
		"scripted_specials": [],
		"music_swap": {},
	}
	result["intro_quote"] = String(
		_first_present_value(
			timeline,
			["intro_quote", "wave_intro_quote"],
			_first_present_value(layout, ["intro_quote", "wave_intro_quote"], _first_present_value(config_timeline, ["intro_quote", "wave_intro_quote"], _first_present_value(battle_config, ["intro_quote", "wave_intro_quote"], "")))
		)
	).strip_edges()
	result["defeat_quote"] = String(
		_first_present_value(
			timeline,
			["defeat_quote", "wave_defeat_quote", "boss_defeat_quote"],
			_first_present_value(layout, ["defeat_quote", "wave_defeat_quote", "boss_defeat_quote"], _first_present_value(config_timeline, ["defeat_quote", "wave_defeat_quote", "boss_defeat_quote"], _first_present_value(battle_config, ["defeat_quote", "boss_defeat_quote"], "")))
		)
	).strip_edges()
	result["boss_intro_quote"] = String(
		_first_present_value(
			timeline,
			["boss_intro_quote", "boss_intro"],
			_first_present_value(layout, ["boss_intro_quote", "boss_intro"], _first_present_value(config_timeline, ["boss_intro_quote", "boss_intro"], _first_present_value(battle_config, ["boss_intro_quote", "boss_intro"], "")))
		)
	).strip_edges()
	result["stage_music_path"] = String(
		_first_present_value(
			timeline,
			["stage_music_override", "music_path", "path"],
			_first_present_value(layout, ["stage_music_override", "music_path"], _first_present_value(config_timeline, ["stage_music_override", "music_path", "path"], _first_present_value(battle_config, ["stage_music_override"], "")))
		)
	).strip_edges()
	result["wave_start_effects"] = _normalize_stage_effect_entries(
		_first_present_value(
			timeline,
			["wave_start_effects", "wave_start_events", "effects"],
			_first_present_value(layout, ["wave_start_effects", "wave_start_events"], [])
		)
	)
	result["delayed_spawns"] = _normalize_delayed_spawn_entries(
		_first_present_value(
			timeline,
			["delayed_spawns", "enemy_spawns"],
			_first_present_value(layout, ["delayed_spawns", "enemy_spawns"], [])
		)
	)
	result["scripted_specials"] = _normalize_stage_effect_entries(
		_first_present_value(
			timeline,
			["scripted_specials", "special_spawns"],
			_first_present_value(layout, ["scripted_specials", "special_spawns"], [])
		)
	)
	var music_swap_variant: Variant = _first_present_value(
		timeline,
		["music_swap"],
		_first_present_value(layout, ["music_swap"], {})
	)
	if music_swap_variant is Dictionary and not (music_swap_variant as Dictionary).is_empty():
		result["music_swap"] = (music_swap_variant as Dictionary).duplicate(true)
	elif str(music_swap_variant).strip_edges() != "":
		result["music_swap"] = {"music_path": str(music_swap_variant).strip_edges()}
	return result


func _normalize_stage_test_tool_settings(layout: Dictionary, board_hooks: Dictionary) -> Dictionary:
	var top := _battle_test_tools_config(battle_config)
	var local := _battle_test_tools_config(layout)
	var result := {
		"invincible": false,
		"allow_restart_wave": false,
		"allow_skip_to_boss": false,
		"allow_play_current_wave": false,
		"allow_play_from_current_wave": false,
		"skip_to_boss_on_start": false,
		"fixed_seed_replay": false,
		"seed": 0,
	}
	result["invincible"] = _safe_bool(
		_first_present_value(
			local,
			["invincible", "invincible_test_mode", "god_mode"],
			_first_present_value(layout, ["invincible", "invincible_test_mode", "god_mode"], _first_present_value(top, ["invincible", "invincible_test_mode", "god_mode"], _first_present_value(battle_config, ["invincible", "invincible_test_mode", "god_mode"], false)))
		)
	)
	result["allow_restart_wave"] = _safe_bool(
		_first_present_value(
			local,
			["allow_restart_wave", "restart_current_wave", "restart_wave"],
			_first_present_value(layout, ["allow_restart_wave", "restart_current_wave", "restart_wave"], _first_present_value(top, ["allow_restart_wave", "restart_current_wave", "restart_wave"], _first_present_value(battle_config, ["allow_restart_wave", "restart_current_wave", "restart_wave"], false)))
		)
	)
	result["allow_skip_to_boss"] = _safe_bool(
		_first_present_value(
			local,
			["allow_skip_to_boss", "skip_to_boss"],
			_first_present_value(layout, ["allow_skip_to_boss", "skip_to_boss"], _first_present_value(top, ["allow_skip_to_boss", "skip_to_boss"], _first_present_value(battle_config, ["allow_skip_to_boss", "skip_to_boss"], false)))
		)
	)
	result["allow_play_current_wave"] = _safe_bool(
		_first_present_value(
			local,
			["allow_play_current_wave", "play_current_wave"],
			_first_present_value(layout, ["allow_play_current_wave", "play_current_wave"], _first_present_value(top, ["allow_play_current_wave", "play_current_wave"], _first_present_value(battle_config, ["allow_play_current_wave", "play_current_wave"], false)))
		)
	)
	result["allow_play_from_current_wave"] = _safe_bool(
		_first_present_value(
			local,
			["allow_play_from_current_wave", "play_from_current_wave"],
			_first_present_value(layout, ["allow_play_from_current_wave", "play_from_current_wave"], _first_present_value(top, ["allow_play_from_current_wave", "play_from_current_wave"], _first_present_value(battle_config, ["allow_play_from_current_wave", "play_from_current_wave"], false)))
		)
	)
	result["skip_to_boss_on_start"] = _safe_bool(
		_first_present_value(
			local,
			["skip_to_boss_on_start"],
			_first_present_value(layout, ["skip_to_boss_on_start"], _first_present_value(top, ["skip_to_boss_on_start"], _first_present_value(battle_config, ["skip_to_boss_on_start"], false)))
		)
	)
	result["fixed_seed_replay"] = _safe_bool(
		_first_present_value(
			local,
			["fixed_seed_replay", "fixed_seed", "use_fixed_seed"],
			_first_present_value(layout, ["fixed_seed_replay", "fixed_seed", "use_fixed_seed"], _first_present_value(top, ["fixed_seed_replay", "fixed_seed", "use_fixed_seed"], _first_present_value(battle_config, ["fixed_seed_replay", "fixed_seed", "use_fixed_seed"], false)))
		)
	)
	result["seed"] = int(
		_first_present_value(
			local,
			["seed", "replay_seed", "fixed_seed_value"],
			_first_present_value(layout, ["seed", "replay_seed", "fixed_seed_value"], _first_present_value(top, ["seed", "replay_seed", "fixed_seed_value"], _first_present_value(battle_config, ["seed", "battle_seed", "board_seed", "replay_seed"], int(board_hooks.get("seed", configured_battle_seed)))))
		)
	)
	return result


func _resolved_stage_seed(stage_index: int) -> int:
	var seed_value := int(current_stage_board_hooks.get("seed", 0))
	if seed_value == 0:
		seed_value = int(current_stage_test_tools.get("seed", 0))
	if seed_value == 0:
		seed_value = configured_battle_seed
	if seed_value == 0:
		return 0
	return seed_value + stage_index * 7919


func _apply_stage_rng_seed(stage_index: int) -> void:
	current_stage_seed = _resolved_stage_seed(stage_index)
	if current_stage_seed != 0:
		rng.seed = current_stage_seed


func _extra_enemy_slots_for_layout(layout: Dictionary) -> int:
	var timeline := _normalize_stage_timeline_hooks(layout)
	var extra := 0
	for entry_variant in timeline.get("delayed_spawns", []):
		if entry_variant is not Dictionary:
			continue
		var entry := entry_variant as Dictionary
		if entry.get("enemies", []) is Array and not (entry.get("enemies", []) as Array).is_empty():
			extra += (entry.get("enemies", []) as Array).size()
		else:
			extra += 1
	return extra


func _max_stage_enemy_count() -> int:
	var max_count := enemy_nodes.size()
	for stage_index in range(battle_stages.size()):
		var stage: Variant = battle_stages[stage_index]
		var stage_count := 0
		if stage is Array:
			stage_count = (stage as Array).size()
		if stage_index >= 0 and stage_index < battle_stage_layouts.size():
			var layout_variant: Variant = battle_stage_layouts[stage_index]
			if layout_variant is Dictionary:
				stage_count += _extra_enemy_slots_for_layout(layout_variant as Dictionary)
		max_count = maxi(max_count, stage_count)
	return max_count


func _ensure_enemy_slot_count(required_count: int) -> void:
	if required_count <= enemy_nodes.size():
		return
	if enemy_nodes.is_empty() or enemy_bar_nodes.is_empty() or enemy_fill_nodes.is_empty():
		return

	var enemies_parent := enemy_nodes[0].get_parent()
	var bar_parent := enemy_bar_nodes[0].get_parent()
	var fill_parent := enemy_fill_nodes[0].get_parent()
	while enemy_nodes.size() < required_count:
		var slot_number := enemy_nodes.size() + 1
		var source_enemy := enemy_nodes[enemy_nodes.size() - 1]
		var source_bar := enemy_bar_nodes[enemy_bar_nodes.size() - 1]
		var source_fill := enemy_fill_nodes[enemy_fill_nodes.size() - 1]

		var enemy_clone := source_enemy.duplicate() as Sprite2D
		enemy_clone.name = "RuntimeMonster%03d" % slot_number
		enemy_clone.visible = false
		enemies_parent.add_child(enemy_clone)
		enemy_nodes.append(enemy_clone)
		enemy_default_scales.append(enemy_clone.scale)
		enemy_default_offsets.append(enemy_clone.offset)

		var bar_clone := source_bar.duplicate() as Sprite2D
		bar_clone.name = "RuntimeEnemyHPBar%d" % slot_number
		bar_clone.visible = false
		bar_parent.add_child(bar_clone)
		enemy_bar_nodes.append(bar_clone)

		var fill_clone := source_fill.duplicate() as Sprite2D
		fill_clone.name = "RuntimeEnemyHPFill%d" % slot_number
		fill_clone.visible = false
		fill_parent.add_child(fill_clone)
		enemy_fill_nodes.append(fill_clone)
		enemy_fill_scales.append(fill_clone.scale)
		enemy_fill_positions.append(fill_clone.position)
		_configure_enemy_fill(fill_clone)
		if hud_layer != null:
			var timer_label := _make_label(enemy_clone.global_position + Vector2(-18, -96), 30)
			timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			timer_label.size = Vector2(38, 30)
			timer_label.add_theme_font_size_override("font_size", 24)
			timer_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.38))
			timer_label.visible = false
			hud_layer.add_child(timer_label)
			enemy_timer_labels.append(timer_label)

			var target_label := _make_label(enemy_clone.global_position + Vector2(-36, -128), 20)
			target_label.text = "TARGET"
			target_label.add_theme_color_override("font_color", Color(1.0, 0.25, 0.25))
			target_label.visible = false
			hud_layer.add_child(target_label)
			enemy_target_labels.append(target_label)

			var name_label := _make_label(enemy_clone.global_position + Vector2(-72, -72), 15)
			name_label.size = Vector2(178, 20)
			name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name_label.visible = false
			hud_layer.add_child(name_label)
			enemy_name_labels.append(name_label)


func _apply_configured_layout_adjustments() -> void:
	if battle_config.is_empty():
		return
	var mode_tag := String(battle_config.get("mode_tag", "")).strip_edges().to_lower()
	var use_hellgate_layout := mode_tag == "hellgate" or _safe_bool(battle_config.get("hellgate_layout", false))
	if board_root != null:
		var board_scale := _safe_float(battle_config.get("board_scale", 0.995 if use_hellgate_layout else 1.0), 1.0)
		board_root.scale = Vector2(board_scale, board_scale)
		var board_offset = battle_config.get("board_offset", Vector2(2.0, -1.0) if use_hellgate_layout else Vector2.ZERO)
		board_root.position = _vector2_from_variant(board_offset, Vector2.ZERO)
	if party_root != null:
		var party_offset = battle_config.get("party_offset", Vector2(24.0, 0.0) if use_hellgate_layout else Vector2.ZERO)
		party_root.position = _vector2_from_variant(party_offset, Vector2.ZERO)


func _vector2_from_variant(value: Variant, fallback: Vector2 = Vector2.ZERO) -> Vector2:
	if value is Vector2:
		return value as Vector2
	if value is Dictionary:
		var map := value as Dictionary
		return Vector2(_safe_float(map.get("x", fallback.x), fallback.x), _safe_float(map.get("y", fallback.y), fallback.y))
	if value is Array:
		var values := value as Array
		if values.size() >= 2:
			return Vector2(_safe_float(values[0], fallback.x), _safe_float(values[1], fallback.y))
	return fallback


func _apply_configured_background() -> void:
	if battle_background_path == "":
		return
	var texture := load(battle_background_path) as Texture2D
	if texture == null:
		push_warning("Battle background texture not found: %s" % battle_background_path)
		return
	var parallax_manager := get_node_or_null("PuzzleParallaxManager")
	if parallax_manager == null:
		return
	parallax_manager.set("auto_slice_textures", true)
	parallax_manager.set("bg_texture", texture)


func _load_party_state() -> void:
	party_max_health = DEFAULT_PARTY_MAX_HEALTH
	party_health = party_max_health
	party_attack_by_color = DEFAULT_BASE_DAMAGE.duplicate()
	party_display_names = DEFAULT_ELEMENT_LABELS.duplicate()
	_reset_party_battle_skill_effects()
	party_slot_cards = []
	party_slot_colors = []
	party_skill_states.clear()
	for slot_index in party_slot_nodes.size():
		party_slot_cards.append(null)
		party_slot_colors.append("")
		var party_node := party_slot_nodes[slot_index]
		if party_node != null:
			party_node.visible = false
			if slot_index < party_slot_default_textures.size() and party_slot_default_textures[slot_index] != null:
				party_node.texture = party_slot_default_textures[slot_index]
		var ring_node := party_slot_rings[slot_index] if slot_index < party_slot_rings.size() else null
		if ring_node != null:
			ring_node.visible = false

	var payload: Dictionary = {}
	if not battle_config.is_empty() and battle_config.get("party_payload", {}) is Dictionary:
		payload = battle_config.get("party_payload", {}).duplicate(true)

	var state := _game_state()
	if payload.is_empty():
		if state == null or not state.has_method("get_active_party_battle_payload"):
			return
		payload = state.get_active_party_battle_payload()
	party_max_health = max(int(payload.get("max_health", DEFAULT_PARTY_MAX_HEALTH)), 1)
	party_health = party_max_health

	var attacks: Dictionary = payload.get("attacks", {})
	for color in BASIC_TILE_KINDS:
		party_attack_by_color[color] = int(attacks.get(color, DEFAULT_BASE_DAMAGE[color]))

	var names: Dictionary = payload.get("names", {})
	for color in BASIC_TILE_KINDS:
		party_display_names[color] = String(names.get(color, DEFAULT_ELEMENT_LABELS[color]))

	var cards: Array = payload.get("cards", [])
	for slot_index in mini(cards.size(), party_slot_nodes.size()):
		var card = cards[slot_index]
		if card is not Dictionary:
			continue
		var battle_card := (card as Dictionary).duplicate(true)
		var colors := _card_type_colors(battle_card)
		var color := colors[0] if not colors.is_empty() else _resolved_party_slot_color(slot_index, String(battle_card.get("color", "")).to_lower())
		if colors.is_empty() and BASIC_TILE_KINDS.has(color):
			colors.append(color)
		battle_card["color"] = color
		battle_card["primary_color"] = color
		battle_card["type_colors"] = colors
		battle_card["is_multicolor"] = colors.size() >= 2
		party_slot_cards[slot_index] = battle_card
		party_slot_colors[slot_index] = color
		_register_party_battle_skill_effect(slot_index, battle_card)
		var party_node := party_slot_nodes[slot_index]
		if party_node == null:
			continue
		var unit_texture := _unit_texture_for_card(battle_card)
		if unit_texture != null:
			party_node.texture = unit_texture
		party_node.visible = true
		_apply_party_ring_visual_for_card(slot_index, battle_card, color)
		_sync_party_unit_color_badges(slot_index, battle_card)
	_register_party_set_effects(payload.get("set_effects", []))
	_apply_party_battle_skill_effects()
	_play_party_set_effect_sound(payload.get("set_effects", []))
	_rebuild_party_color_index()
	_build_party_skill_states()


func _build_party_skill_states() -> void:
	party_skill_states.clear()
	for slot_index in party_slot_nodes.size():
		var state := {
			"card_id": -1,
			"catalog_id": -1,
			"active_skill_id": 0,
			"active_skill_turns": 0,
			"cooldown": 0,
			"ready": false,
			"used": false,
		}
		if slot_index < party_slot_cards.size() and party_slot_cards[slot_index] is Dictionary:
			var card := party_slot_cards[slot_index] as Dictionary
			state["card_id"] = int(card.get("id", card.get("owned_id", -1)))
			state["catalog_id"] = int(card.get("catalog_id", card.get("asset_id", card.get("id", -1))))
			var active_skill_id := int(card.get("active_skill_id", card.get("SK", 0)))
			var active_skill_turns := maxi(int(card.get("active_skill_turns", card.get("SK_TURN", 0))), 0)
			if active_skill_id > 0:
				state["active_skill_id"] = active_skill_id
				state["active_skill_turns"] = active_skill_turns
				state["cooldown"] = active_skill_turns
				state["ready"] = active_skill_turns <= 0
		party_skill_states.append(state)
	_refresh_party_skill_ready_badges()


func _party_skill_state_for_slot(slot_index: int) -> Dictionary:
	if slot_index < 0 or slot_index >= party_skill_states.size():
		return {}
	var state: Variant = party_skill_states[slot_index]
	return state.duplicate(true) if state is Dictionary else {}


func _party_skill_is_ready(slot_index: int) -> bool:
	var state := _party_skill_state_for_slot(slot_index)
	return _safe_bool(state.get("ready", false)) and not _safe_bool(state.get("used", false))


func _party_active_skill_id(slot_index: int) -> int:
	var state := _party_skill_state_for_slot(slot_index)
	return int(state.get("active_skill_id", 0))


func _party_active_skill_cooldown(slot_index: int) -> int:
	var state := _party_skill_state_for_slot(slot_index)
	return maxi(int(state.get("cooldown", 0)), 0)


func _set_party_skill_cooldown(slot_index: int, cooldown: int) -> void:
	if slot_index < 0 or slot_index >= party_skill_states.size():
		return
	var state: Dictionary = party_skill_states[slot_index]
	var active_skill_id := int(state.get("active_skill_id", 0))
	var next_cooldown := maxi(cooldown, 0)
	state["cooldown"] = next_cooldown
	state["ready"] = active_skill_id > 0 and next_cooldown <= 0
	state["used"] = false
	party_skill_states[slot_index] = state


func _spend_party_skill_for_battle(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= party_skill_states.size():
		return
	var state: Dictionary = party_skill_states[slot_index]
	if int(state.get("active_skill_id", 0)) <= 0:
		return
	state["cooldown"] = ACTIVE_SKILL_SPENT_COOLDOWN
	state["ready"] = false
	state["used"] = true
	party_skill_states[slot_index] = state


func _tick_party_skill_cooldowns() -> void:
	var newly_ready_slots: Array[int] = []
	for slot_index in party_skill_states.size():
		var state: Dictionary = party_skill_states[slot_index]
		if int(state.get("active_skill_id", 0)) <= 0 or _safe_bool(state.get("ready", false)) or _safe_bool(state.get("used", false)):
			continue
		var next_cooldown := maxi(int(state.get("cooldown", 0)) - 1, 0)
		state["cooldown"] = next_cooldown
		state["ready"] = next_cooldown <= 0
		party_skill_states[slot_index] = state
		if next_cooldown <= 0:
			newly_ready_slots.append(slot_index)
	if not newly_ready_slots.is_empty():
		for slot_index in newly_ready_slots:
			_create_floating_text(_party_effect_anchor_for_slot(slot_index) + Vector2(-22.0, -92.0), "SKILL", Color(0.48, 0.94, 1.0), 26, BATTLE_FONT, true, 130.0, 0.62)
		_play_party_charge_slots(newly_ready_slots)
	_refresh_party_skill_ready_badges()
	if _party_skill_popup_is_open():
		_refresh_party_skill_popup()


func _reset_party_battle_skill_effects() -> void:
	party_damage_taken_total = 0
	party_took_damage = false
	timed_party_attack_set_ratio = 0.0
	timed_party_attack_set_turns_remaining = 0
	_reset_party_battle_skill_runtime_totals()
	passive_battle_turn_count = 0
	passive_trigger_counts.clear()
	party_passive_states.clear()


func _reset_party_battle_skill_runtime_totals() -> void:
	party_attack_aura_ratio = 0.0
	party_health_aura_ratio = 0.0
	enemy_attack_reduction_ratio = 0.0
	passive_enemy_hp_cut_ratio = 0.0
	passive_enemy_turn_delay_all = 0
	passive_shield_charges = 0
	passive_damage_reduction_ratio = 0.0
	passive_revive_available = false
	passive_revive_ratio = 0.0
	passive_fixed_damage_once = 0
	passive_fixed_damage_available = false
	passive_hp_drain_ratio = 0.0
	passive_conditional_heal_ratio = 0.0
	passive_conditional_heal_available = false
	bonus_special_spawn_count = 0
	bonus_bomb_spawn_count = 0


func _register_party_battle_skill_effect(slot_index: int, card: Dictionary) -> void:
	var skill_key := int(card.get("battle_skill_key", card.get("b_skill", 0)))
	if skill_key <= 0:
		return
	var effects := _card_passive_effects(card)
	if not effects.is_empty():
		party_passive_states.append({
			"slot_index": slot_index,
			"card_id": int(card.get("id", card.get("owned_id", -1))),
			"catalog_id": int(card.get("catalog_id", card.get("asset_id", card.get("id", -1)))),
			"skill_key": skill_key,
			"effects": effects.duplicate(true),
		})
		return

	# Backstop for older test payloads that only provide recovered type/para.
	var skill_type: int = int(card.get("battle_skill_type", 0))
	var skill_para: int = max(int(card.get("battle_skill_para", 0)), 0)
	if skill_type <= 0 or skill_para <= 0:
		return
	match skill_type:
		3:
			party_attack_aura_ratio += float(skill_para) / 100.0
			enemy_attack_reduction_ratio += float(skill_para) / 100.0
		5:
			bonus_special_spawn_count += maxi(int(round(float(skill_para) / 4.0)), 1)
		10:
			bonus_bomb_spawn_count += 1 + int(skill_para >= 50)


func _register_party_set_effects(effects_variant: Variant) -> void:
	if effects_variant is not Array:
		return
	var effects: Array = []
	for effect_variant in effects_variant:
		if effect_variant is Dictionary:
			effects.append((effect_variant as Dictionary).duplicate(true))
	if effects.is_empty():
		return
	party_passive_states.append({
		"slot_index": -1,
		"card_id": -1,
		"catalog_id": -1,
		"skill_key": 900000,
		"effects": effects,
		"set_effect": true,
	})


func _play_party_set_effect_sound(effects_variant: Variant) -> void:
	if effects_variant is not Array or (effects_variant as Array).is_empty():
		return
	var has_enemy_debuff := false
	var effect_array := effects_variant as Array
	for effect_variant in effect_array:
		if effect_variant is not Dictionary:
			continue
		var family := str((effect_variant as Dictionary).get("family", ""))
		if family.begins_with("enemy_"):
			has_enemy_debuff = true
			break
	_play_sound(SOUND_PARTY_DEBUFF if has_enemy_debuff else SOUND_PARTY_BUFF, -10.0)


func _card_passive_effects(card: Dictionary) -> Array:
	var raw_effects: Variant = card.get("passive_effects", [])
	if raw_effects is Array:
		return (raw_effects as Array).duplicate(true)
	return []


func _register_party_passive_effect(_slot_index: int, card: Dictionary, effect: Dictionary) -> void:
	if _safe_bool(effect.get("deferred", false)):
		return
	var family := str(effect.get("family", "")).strip_edges()
	var value := _safe_float(effect.get("value", 0.0), 0.0)
	var attack_bonus_already_baked := int(card.get("battle_attack", 0)) > int(card.get("atk", 0))
	var health_bonus_already_baked := int(card.get("battle_health", 0)) > int(card.get("hp", 0))
	match family:
		"party_atk_percent", "same_class_atk_percent":
			if not attack_bonus_already_baked:
				party_attack_aura_ratio += value
		"party_hp_percent", "same_class_hp_percent":
			if not health_bonus_already_baked:
				party_health_aura_ratio += value
		"timed_party_atk_percent":
			var duration_turns := maxi(int(effect.get("duration_turns", 0)), 1)
			timed_party_attack_set_ratio += value
			timed_party_attack_set_turns_remaining = maxi(timed_party_attack_set_turns_remaining, duration_turns)
		"enemy_atk_down_percent":
			enemy_attack_reduction_ratio += value
		"enemy_hp_down_percent":
			passive_enemy_hp_cut_ratio += value
		"ignore_enemy_attacks":
			passive_shield_charges += maxi(int(round(value)), 1)
		"damage_reduction_percent":
			passive_damage_reduction_ratio += value
		"revive_once":
			passive_revive_available = true
			passive_revive_ratio = maxf(passive_revive_ratio, maxf(value, 0.01))
		"fixed_damage_once":
			passive_fixed_damage_once = maxi(passive_fixed_damage_once, int(round(value)))
			passive_fixed_damage_available = passive_fixed_damage_once > 0
		"hp_drain_percent":
			passive_hp_drain_ratio += value
		"conditional_heal_percent":
			passive_conditional_heal_ratio = maxf(passive_conditional_heal_ratio, value)
			passive_conditional_heal_available = passive_conditional_heal_ratio > 0.0
		"enemy_turn_delay_all":
			passive_enemy_turn_delay_all += maxi(int(round(value)), 1)


func _party_passive_effect_applications() -> Array[Dictionary]:
	var raw_applications: Array[Dictionary] = []
	for state_variant in party_passive_states:
		if state_variant is not Dictionary:
			continue
		var state := state_variant as Dictionary
		var slot_index := int(state.get("slot_index", -1))
		var card: Dictionary = {}
		if slot_index >= 0 and slot_index < party_slot_cards.size() and party_slot_cards[slot_index] is Dictionary:
			card = (party_slot_cards[slot_index] as Dictionary).duplicate(true)
		for effect_variant in state.get("effects", []):
			if effect_variant is not Dictionary:
				continue
			raw_applications.append({
				"slot_index": slot_index,
				"card": card.duplicate(true),
				"effect": (effect_variant as Dictionary).duplicate(true),
			})

	var best_by_type := {}
	var suppressed := {}
	for index in raw_applications.size():
		var effect: Dictionary = raw_applications[index]["effect"]
		var skill_type := int(effect.get("battle_skill_type", 0))
		if skill_type <= 0 or int(effect.get("over", 0)) != 0:
			continue
		var value := float(effect.get("battle_skill_para", effect.get("value", 0.0)))
		if not best_by_type.has(skill_type) or value > float(best_by_type[skill_type].get("value", -INF)):
			if best_by_type.has(skill_type):
				suppressed[int(best_by_type[skill_type].get("index", -1))] = true
			best_by_type[skill_type] = {"index": index, "value": value}
		else:
			suppressed[index] = true

	var filtered: Array[Dictionary] = []
	for index in raw_applications.size():
		if not suppressed.has(index):
			filtered.append(raw_applications[index])
	return filtered


func _passive_effect_runtime_key(slot_index: int, effect: Dictionary) -> String:
	return "%d:%d:%s" % [slot_index, int(effect.get("source_key", 0)), str(effect.get("family", ""))]


func _passive_effect_turn_gate_allows(effect: Dictionary) -> bool:
	var turns := maxi(int(effect.get("turns", effect.get("bsk_turn", 0))), 0)
	if turns <= 0:
		return true
	if _safe_bool(effect.get("loop", false)):
		return passive_battle_turn_count > 0 and passive_battle_turn_count % turns == 0
	return passive_battle_turn_count == turns


func _passive_effect_condition_allows(effect: Dictionary) -> bool:
	var condition := maxi(int(effect.get("condition", effect.get("con", 0))), 0)
	if condition <= 0:
		return true
	var threshold := int(round(float(party_max_health) * float(condition) / 100.0))
	return party_health <= threshold


func _passive_effect_roll_allows(effect: Dictionary) -> bool:
	var chance := clampf(_safe_float(effect.get("chance", 1.0), 1.0), 0.0, 1.0)
	if chance >= 1.0:
		return true
	if chance <= 0.0:
		return false
	return rng.randf() <= chance


func _passive_effect_limit_allows(slot_index: int, effect: Dictionary) -> bool:
	var limit := maxi(int(effect.get("limit", 0)), 0)
	if limit <= 0:
		return true
	var key := _passive_effect_runtime_key(slot_index, effect)
	return int(passive_trigger_counts.get(key, 0)) < limit


func _record_passive_effect_trigger(slot_index: int, effect: Dictionary) -> void:
	var limit := maxi(int(effect.get("limit", 0)), 0)
	if limit <= 0:
		return
	var key := _passive_effect_runtime_key(slot_index, effect)
	passive_trigger_counts[key] = int(passive_trigger_counts.get(key, 0)) + 1


func _passive_effect_can_trigger(slot_index: int, effect: Dictionary) -> bool:
	return _passive_effect_turn_gate_allows(effect) and _passive_effect_condition_allows(effect) and _passive_effect_limit_allows(slot_index, effect) and _passive_effect_roll_allows(effect)


func _apply_eligible_party_passive_effects(initial_pass: bool) -> bool:
	var changed := false
	for application in _party_passive_effect_applications():
		var slot_index := int(application.get("slot_index", -1))
		var effect := application.get("effect", {}) as Dictionary
		if initial_pass and maxi(int(effect.get("turns", effect.get("bsk_turn", 0))), 0) > 0:
			continue
		if (not initial_pass) and maxi(int(effect.get("turns", effect.get("bsk_turn", 0))), 0) <= 0:
			continue
		if not _passive_effect_can_trigger(slot_index, effect):
			continue
		_register_party_passive_effect(slot_index, application.get("card", {}) as Dictionary, effect)
		_record_passive_effect_trigger(slot_index, effect)
		changed = true
	return changed


func _apply_party_battle_skill_effects() -> void:
	_reset_party_battle_skill_runtime_totals()
	_apply_eligible_party_passive_effects(true)
	var attack_ratio := 1.0 + clampf(party_attack_aura_ratio, 0.0, 1.5)
	if attack_ratio > 1.0:
		for color in BASIC_TILE_KINDS:
			party_attack_by_color[color] = maxi(int(round(float(party_attack_by_color[color]) * attack_ratio)), 1)
	var health_ratio := 1.0 + clampf(party_health_aura_ratio, 0.0, 1.5)
	if health_ratio > 1.0:
		party_max_health = maxi(int(round(float(party_max_health) * health_ratio)), 1)
		party_health = party_max_health
	enemy_attack_reduction_ratio = clampf(enemy_attack_reduction_ratio, 0.0, 0.65)
	passive_enemy_hp_cut_ratio = clampf(passive_enemy_hp_cut_ratio, 0.0, 0.35)
	passive_damage_reduction_ratio = clampf(passive_damage_reduction_ratio, 0.0, 0.75)
	passive_hp_drain_ratio = clampf(passive_hp_drain_ratio, 0.0, 0.5)
	bonus_special_spawn_count = clampi(bonus_special_spawn_count, 0, 6)
	bonus_bomb_spawn_count = clampi(bonus_bomb_spawn_count, 0, 4)


func _clamp_party_battle_skill_runtime_totals() -> void:
	enemy_attack_reduction_ratio = clampf(enemy_attack_reduction_ratio, 0.0, 0.65)
	passive_enemy_hp_cut_ratio = clampf(passive_enemy_hp_cut_ratio, 0.0, 0.35)
	passive_damage_reduction_ratio = clampf(passive_damage_reduction_ratio, 0.0, 0.75)
	passive_hp_drain_ratio = clampf(passive_hp_drain_ratio, 0.0, 0.5)
	bonus_special_spawn_count = clampi(bonus_special_spawn_count, 0, 6)
	bonus_bomb_spawn_count = clampi(bonus_bomb_spawn_count, 0, 4)


func _tick_party_passive_turn_effects() -> void:
	passive_battle_turn_count += 1
	_tick_timed_party_attack_set_effects()
	if not _apply_eligible_party_passive_effects(false):
		return
	_clamp_party_battle_skill_runtime_totals()
	_apply_stage_passives_after_load()


func _tick_timed_party_attack_set_effects() -> void:
	if timed_party_attack_set_turns_remaining <= 0:
		return
	timed_party_attack_set_turns_remaining -= 1
	if timed_party_attack_set_turns_remaining <= 0:
		timed_party_attack_set_ratio = 0.0


func _unit_texture_for_card(card: Dictionary) -> Texture2D:
	var unit_path := String(card.get("unit_path", ""))
	if unit_path == "":
		var asset_id := int(card.get("asset_id", card.get("id", 0)))
		if asset_id > 0:
			unit_path = "res://ref/sprites/unit_%03d.png" % asset_id
	if unit_path == "" or not ResourceLoader.exists(unit_path):
		return null
	return load(unit_path) as Texture2D


func _rebuild_party_color_index() -> void:
	party_nodes.clear()
	for color in BASIC_TILE_KINDS:
		party_nodes[color] = null
	for slot_index in party_slot_nodes.size():
		if slot_index >= party_slot_cards.size():
			continue
		var card = party_slot_cards[slot_index]
		var party_node := party_slot_nodes[slot_index]
		if party_node == null or not party_node.visible or card is not Dictionary:
			continue
		for color in _card_type_colors(card as Dictionary):
			if BASIC_TILE_KINDS.has(color) and party_nodes.get(color) == null:
				party_nodes[color] = party_node


func _battle_attack_from_card_dict(card: Dictionary) -> int:
	var cached_value := int(card.get("battle_attack", 0))
	var attack := cached_value if cached_value > 0 else maxi(int(card.get("atk", 0)), 0)
	return _apply_timed_party_attack_set_bonus(attack)


func _apply_timed_party_attack_set_bonus(base_attack: int) -> int:
	if base_attack <= 0:
		return 0
	if timed_party_attack_set_turns_remaining <= 0 or timed_party_attack_set_ratio <= 0.0:
		return base_attack
	return maxi(int(round(float(base_attack) * (1.0 + clampf(timed_party_attack_set_ratio, 0.0, 1.5)))), 1)


func _battle_health_from_card_dict(card: Dictionary) -> int:
	var cached_value := int(card.get("battle_health", 0))
	if cached_value > 0:
		return cached_value
	return maxi(int(card.get("hp", 0)), 0)


func _normalize_card_color_name(value: String) -> String:
	match value.strip_edges().to_lower():
		TILE_RED, "fire":
			return TILE_RED
		TILE_BLUE, "water":
			return TILE_BLUE
		TILE_GREEN, "earth", "wood":
			return TILE_GREEN
		TILE_YELLOW, "light", "thunder":
			return TILE_YELLOW
		_:
			return ""


func _card_type_colors(card: Dictionary) -> Array[String]:
	var result: Array[String] = []
	var raw_colors: Variant = card.get("type_colors", [])
	if raw_colors is Array:
		for color_variant in raw_colors:
			var normalized := _normalize_card_color_name(str(color_variant))
			if normalized != "" and not result.has(normalized):
				result.append(normalized)
	for key in ["primary_color", "secondary_color"]:
		var normalized := _normalize_card_color_name(str(card.get(key, "")))
		if normalized != "" and not result.has(normalized):
			result.append(normalized)
	var direct_color := _normalize_card_color_name(str(card.get("color", "")))
	if result.is_empty() and direct_color != "":
		result.append(direct_color)
	if result.size() > 2:
		return [result[0], result[1]]
	return result


func _card_is_multicolor(card: Dictionary) -> bool:
	return _card_type_colors(card).size() >= 2 or _safe_bool(card.get("is_multicolor", false))


func _card_has_color(card: Dictionary, color: String) -> bool:
	return _card_type_colors(card).has(_normalize_card_color_name(color))


func _battle_party_ring_key_for_card(card: Dictionary, fallback_color: String) -> String:
	var dual_key := _battle_party_dual_ring_key_for_card(card)
	if dual_key != "":
		return dual_key
	var color := _normalize_card_color_name(fallback_color)
	return color if color != "" else TILE_RED


func _battle_party_dual_ring_key_for_card(card: Dictionary) -> String:
	return _battle_party_dual_ring_key_from_colors(_card_type_colors(card))


func _battle_party_dual_ring_key_from_colors(colors: Array) -> String:
	var normalized_colors: Array[String] = []
	for color_variant in colors:
		var color := _normalize_card_color_name(str(color_variant))
		if color != "" and not normalized_colors.has(color):
			normalized_colors.append(color)
	if normalized_colors.size() < 2:
		return ""
	if normalized_colors.has(TILE_RED) and normalized_colors.has(TILE_BLUE):
		return "red_blue"
	if normalized_colors.has(TILE_GREEN) and normalized_colors.has(TILE_RED):
		return "green_red"
	if normalized_colors.has(TILE_RED) and normalized_colors.has(TILE_YELLOW):
		return "red_yellow"
	if normalized_colors.has(TILE_GREEN) and normalized_colors.has(TILE_BLUE):
		return "green_blue"
	if normalized_colors.has(TILE_BLUE) and normalized_colors.has(TILE_YELLOW):
		return "blue_yellow"
	if normalized_colors.has(TILE_GREEN) and normalized_colors.has(TILE_YELLOW):
		return "green_yellow"
	return ""


func _battle_party_ring_key_is_supported(ring_key: String) -> bool:
	return BASIC_TILE_KINDS.has(ring_key) or PARTY_DUAL_RING_REGIONS.has(ring_key)


func _battle_party_ring_texture_for_key(ring_key: String, fallback_texture: Texture2D = null) -> Texture2D:
	if PARTY_DUAL_RING_REGIONS.has(ring_key):
		if party_ring_texture_by_dual_key.has(ring_key):
			return party_ring_texture_by_dual_key[ring_key] as Texture2D
		var atlas_texture := AtlasTexture.new()
		atlas_texture.atlas = _battle_party_ring_atlas_texture()
		atlas_texture.region = PARTY_DUAL_RING_REGIONS[ring_key]
		atlas_texture.filter_clip = true
		party_ring_texture_by_dual_key[ring_key] = atlas_texture
		return atlas_texture
	if BASIC_TILE_KINDS.has(ring_key):
		return party_ring_texture_by_color.get(ring_key, fallback_texture) as Texture2D
	return fallback_texture


func _battle_party_ring_rotation_for_key(ring_key: String, fallback_rotation: float = 0.0) -> float:
	if PARTY_DUAL_RING_ROTATIONS.has(ring_key):
		return float(PARTY_DUAL_RING_ROTATIONS.get(ring_key, fallback_rotation))
	if party_ring_rotation_by_color.has(ring_key):
		return float(party_ring_rotation_by_color.get(ring_key, fallback_rotation))
	return fallback_rotation


func _battle_party_ring_atlas_texture() -> Texture2D:
	for texture_variant in party_ring_texture_by_color.values():
		if texture_variant is AtlasTexture:
			var source_atlas := (texture_variant as AtlasTexture).atlas
			if source_atlas != null:
				return source_atlas
	return load("res://ref/assets/medium/unit.png") as Texture2D


func _apply_party_ring_visual_for_card(slot_index: int, card: Dictionary, fallback_color: String) -> void:
	if slot_index < 0 or slot_index >= party_slot_nodes.size() or slot_index >= party_slot_rings.size():
		return
	var party_node := party_slot_nodes[slot_index]
	var ring_node := party_slot_rings[slot_index]
	if party_node == null or ring_node == null:
		return
	var ring_color := _normalize_card_color_name(fallback_color)
	if ring_color == "":
		ring_color = BASIC_TILE_KINDS[slot_index] if slot_index < BASIC_TILE_KINDS.size() else TILE_RED
	var ring_key := _battle_party_ring_key_for_card(card, ring_color)
	ring_node.texture = _battle_party_ring_texture_for_key(ring_key, ring_node.texture)
	ring_node.rotation = _battle_party_ring_rotation_for_key(ring_key, ring_node.rotation)
	ring_node.visible = party_node.visible and _battle_party_ring_key_is_supported(ring_key)
	_align_party_unit_to_ring(slot_index, ring_color)


func _card_attack_contributions(card: Dictionary) -> Dictionary:
	var contributions := {}
	var raw_contributions: Variant = card.get("attack_contributions", {})
	if raw_contributions is Dictionary:
		for key in (raw_contributions as Dictionary).keys():
			var color := _normalize_card_color_name(str(key))
			var amount := maxi(_safe_int((raw_contributions as Dictionary).get(key, 0), 0), 0)
			if color != "" and amount > 0:
				contributions[color] = amount
	if not contributions.is_empty():
		return contributions
	var colors := _card_type_colors(card)
	var attack := _battle_attack_from_card_dict(card)
	if colors.is_empty() or attack <= 0:
		return contributions
	if colors.size() < 2:
		contributions[colors[0]] = attack
	else:
		var primary_attack := int(ceil(float(attack) * 0.5))
		contributions[colors[0]] = primary_attack
		contributions[colors[1]] = attack - primary_attack
	return contributions


func _card_attack_for_matched_colors(card: Dictionary, matched_colors: Array[String]) -> int:
	if matched_colors.size() >= 2:
		return _battle_attack_from_card_dict(card)
	var contributions := _card_attack_contributions(card)
	if not matched_colors.is_empty():
		var color := matched_colors[0]
		return maxi(_safe_int(contributions.get(color, 0), 0), 1)
	return _battle_attack_from_card_dict(card)


func _matched_colors_for_card(card: Dictionary, color_counts: Dictionary) -> Array[String]:
	var matched: Array[String] = []
	for color in _card_type_colors(card):
		if _safe_int(color_counts.get(color, 0), 0) > 0 and not matched.has(color):
			matched.append(color)
	return matched


func _feedback_color_for_card(card: Dictionary, matched_colors: Array[String], color_counts: Dictionary, target_enemy: Dictionary) -> String:
	if matched_colors.is_empty():
		var fallback_colors := _card_type_colors(card)
		return fallback_colors[0] if not fallback_colors.is_empty() else TILE_RED
	if matched_colors.size() == 1:
		return matched_colors[0]
	var primary := String(card.get("primary_color", matched_colors[0])).strip_edges().to_lower()
	for color in matched_colors:
		if _is_color_effective_against_enemy(color, target_enemy):
			return color
	var best_color := matched_colors[0]
	var best_count := -1
	for color in matched_colors:
		var count := _safe_int(color_counts.get(color, 0), 0)
		if count > best_count:
			best_count = count
			best_color = color
	if matched_colors.has(primary) and _safe_int(color_counts.get(primary, 0), 0) == best_count:
		return primary
	return best_color


func _party_slots_for_color(color: String) -> Array[int]:
	var result: Array[int] = []
	for slot_index in party_slot_cards.size():
		var card = party_slot_cards[slot_index]
		if card is not Dictionary:
			continue
		if not _card_has_color(card as Dictionary, color):
			continue
		var party_node := party_slot_nodes[slot_index] if slot_index < party_slot_nodes.size() else null
		if party_node == null or not party_node.visible:
			continue
		result.append(slot_index)
	return result


func _party_slot_at_position(point: Vector2) -> int:
	var best_slot := -1
	var best_distance := INF
	for slot_index in party_slot_nodes.size():
		var party_node := party_slot_nodes[slot_index]
		if party_node == null or not party_node.visible:
			continue
		var rect := _sprite_global_hit_rect(party_node, PARTY_SKILL_HIT_PADDING)
		var ring_node := party_slot_rings[slot_index] if slot_index < party_slot_rings.size() else null
		if ring_node != null and ring_node.visible:
			rect = rect.merge(_sprite_global_hit_rect(ring_node, PARTY_SKILL_HIT_PADDING * 0.5))
		if not rect.has_point(point):
			continue
		var distance := party_node.global_position.distance_squared_to(point)
		if distance < best_distance:
			best_distance = distance
			best_slot = slot_index
	return best_slot


func _sprite_global_hit_rect(sprite: Sprite2D, padding: Vector2 = Vector2.ZERO) -> Rect2:
	if sprite == null:
		return Rect2()
	var texture_size := Vector2(64.0, 64.0)
	if sprite.texture != null:
		texture_size = sprite.texture.get_size()
	var scale_abs := Vector2(absf(sprite.global_scale.x), absf(sprite.global_scale.y))
	var half_size := texture_size * scale_abs * 0.5 + padding
	return Rect2(sprite.global_position - half_size, half_size * 2.0)


func _show_party_skill_popup(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= party_slot_cards.size():
		return
	var card = party_slot_cards[slot_index]
	if card is not Dictionary:
		return
	if party_skill_popup_root == null or not is_instance_valid(party_skill_popup_root):
		_setup_party_skill_popup()
	if party_skill_popup_root == null:
		return
	_clear_link()
	_cancel_shift_selection()
	_cancel_hammer_selection()
	party_skill_popup_selected_slot = slot_index
	party_skill_popup_root.visible = true
	_layout_party_skill_popup()
	_refresh_party_skill_popup()
	_play_sound(SOUND_TARGET, -9.0)


func _hide_party_skill_popup() -> void:
	party_skill_popup_selected_slot = -1
	if party_skill_popup_root != null and is_instance_valid(party_skill_popup_root):
		party_skill_popup_root.visible = false


func _card_catalog_id_for_face_crop(card: Dictionary) -> int:
	return maxi(_safe_int(card.get("catalog_id", card.get("asset_id", card.get("id", 0))), 0), 0)


func _set_card_face_portrait_texture(rect: TextureRect, catalog_id: int, crop_set: String, fallback_path: String = "") -> void:
	if rect == null:
		return
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	rect.clip_contents = true
	if not rect.has_method("set_card_id"):
		rect.set_script(CardFacePortraitScript)
	rect.set("fallback_texture_path", fallback_path)
	if rect.has_method("set_card_id") and catalog_id > 0:
		rect.call("set_card_id", catalog_id, crop_set)
	elif fallback_path.strip_edges() != "" and ResourceLoader.exists(fallback_path):
		rect.texture = load(fallback_path) as Texture2D
	else:
		rect.texture = null


func _refresh_party_skill_popup() -> void:
	if party_skill_popup_selected_slot < 0 or party_skill_popup_selected_slot >= party_slot_cards.size():
		_hide_party_skill_popup()
		return
	var card = party_slot_cards[party_skill_popup_selected_slot]
	if card is not Dictionary:
		_hide_party_skill_popup()
		return
	var card_data := card as Dictionary
	var skill_state := _party_skill_state_for_slot(party_skill_popup_selected_slot)
	var active_skill_id := int(skill_state.get("active_skill_id", 0))
	var active_turns := maxi(int(skill_state.get("active_skill_turns", 0)), 0)
	var cooldown := maxi(int(skill_state.get("cooldown", 0)), 0)
	var active_def := _active_skill_definition_for_id(active_skill_id, card_data)
	var has_skill := active_skill_id > 0 and not active_def.is_empty()
	var has_passive := not _card_passive_effects(card_data).is_empty()
	var skill_disabled := has_skill and _safe_bool(active_def.get("disabled", false))
	var skill_ready := has_skill and not skill_disabled and _party_skill_is_ready(party_skill_popup_selected_slot)
	var skill_used := has_skill and _safe_bool(skill_state.get("used", false))

	if party_skill_popup_card_art != null:
		_set_card_face_portrait_texture(party_skill_popup_card_art, _card_catalog_id_for_face_crop(card_data), "face_battle", card_catalog.get_best_card_art_path(card_data))
	if party_skill_popup_rarity_label != null:
		party_skill_popup_rarity_label.text = _party_skill_popup_rarity(card_data)
	if party_skill_popup_name_label != null:
		party_skill_popup_name_label.text = String(card_data.get("name", "Party Member"))
	if party_skill_popup_class_label != null:
		party_skill_popup_class_label.text = _party_skill_popup_class_line(card_data)
	if party_skill_popup_stats_label != null:
		party_skill_popup_stats_label.text = "ATK  %d\nHP   %d" % [
			_battle_attack_from_card_dict(card_data),
			_battle_health_from_card_dict(card_data)
		]
	if party_skill_popup_skill_label != null:
		if has_skill:
			party_skill_popup_skill_label.text = _active_skill_display_name(active_def)
		elif has_passive:
			party_skill_popup_skill_label.text = "PASSIVE ABILITY"
		else:
			party_skill_popup_skill_label.text = "No recovered skill"
	if party_skill_popup_detail_label != null:
		if has_skill:
			var passive_line := _party_passive_summary_for_card(card_data)
			var disabled_reason := String(active_def.get("disabled_reason", "")).strip_edges()
			var charge_line := disabled_reason if skill_disabled and disabled_reason != "" else ("Used this battle." if skill_used else ("Ready now." if skill_ready else "Charges in %d/%d turn%s." % [
					cooldown,
					active_turns,
					"" if cooldown == 1 else "s",
				]))
			party_skill_popup_detail_label.text = "%s\n%s\n%s" % [
				_active_skill_detail_text(active_def),
				charge_line,
				passive_line,
			]
		elif has_passive:
			party_skill_popup_detail_label.text = _party_passive_detail_for_card(card_data)
		else:
			party_skill_popup_detail_label.text = "This card can still be inspected here. No battle skill is available for it yet."
	if party_skill_popup_button != null:
		if has_skill:
			party_skill_popup_button.text = "LOCKED" if skill_disabled else ("SKILL" if skill_ready else ("USED" if skill_used else "SKILL %d" % cooldown))
			party_skill_popup_button.disabled = skill_disabled or not skill_ready
		elif has_passive:
			party_skill_popup_button.text = "PASSIVE"
			party_skill_popup_button.disabled = true
		else:
			party_skill_popup_button.text = "NO SKILL"
			party_skill_popup_button.disabled = true


func _active_skill_definition_for_id(skill_id: int, card: Dictionary = {}) -> Dictionary:
	if skill_id <= 0:
		return {}
	var color := String(card.get("color", "")).strip_edges().to_lower()
	if not BASIC_TILE_KINDS.has(color):
		color = TILE_RED
	var color_change_blocked := _card_is_multicolor(card)
	var blocked_color_change := {
		"family": "color_change_disabled",
		"name": "Color Change",
		"disabled": true,
		"disabled_reason": "Dual-color cards cannot use Color Change.",
	}
	match skill_id:
		1:
			if color_change_blocked:
				return blocked_color_change
			return {"family": "color_change", "name": "Color Change", "count": ACTIVE_SKILL_COLOR_CHANGE_COUNT, "color": color}
		2, 3, 4, 5, 6, 7, 8:
			return {"family": "attack_all", "name": "All Attack", "multiplier": ACTIVE_SKILL_ALL_ATTACK_MULTIPLIER}
		9:
			return {"family": "heal", "name": "Heal", "ratio": ACTIVE_SKILL_HEAL_RATIO}
		10:
			return {"family": "shuffle", "name": "Shuffle"}
		11:
			return {"family": "make_special", "name": "Make Sword Blocks", "kind": TILE_SWORD, "count": ACTIVE_SKILL_NORMAL_SPECIAL_COUNT, "powered": false}
		12:
			return {"family": "sort_basic", "name": "Sort Blocks"}
		13:
			return {"family": "attack_one", "name": "Focused Strike", "multiplier": ACTIVE_SKILL_SINGLE_ATTACK_MULTIPLIER}
		14, 15, 16, 17, 18, 19, 20:
			if color_change_blocked:
				return blocked_color_change
			return {"family": "color_change", "name": "Color Change", "count": ACTIVE_SKILL_COLOR_CHANGE_COUNT, "color": color}
		21:
			return {"family": "make_special", "name": "Make Super Block", "kind": _advanced_special_kind_for_card(card), "count": 1, "powered": true}
		22:
			return {"family": "attack_all", "name": "Grand Attack", "multiplier": ACTIVE_SKILL_BOOSTED_ALL_ATTACK_MULTIPLIER}
		23:
			return {"family": "attack_one", "name": "Grand Strike", "multiplier": ACTIVE_SKILL_BOOSTED_SINGLE_ATTACK_MULTIPLIER}
		24:
			return {"family": "heal", "name": "Greater Heal", "ratio": ACTIVE_SKILL_BOOSTED_HEAL_RATIO}
		25:
			return {"family": "boosted_shuffle", "name": "Boosted Shuffle"}
		26:
			return {"family": "make_special", "name": "Make Hammer", "kind": TILE_HAMMER, "count": 1, "powered": false}
		27:
			return {"family": "remove_ivy", "name": "Cut Ivy"}
		28:
			return {"family": "remove_skull", "name": "Cleanse Skull"}
		31:
			return {"family": "chain_attack", "name": "Chain Attack", "multiplier": ACTIVE_SKILL_ALL_ATTACK_MULTIPLIER}
		32:
			return {"family": "make_special", "name": "Make Paint Blocks", "kind": TILE_PAINT, "count": ACTIVE_SKILL_ADVANCED_SPECIAL_COUNT, "powered": false}
		33:
			return {"family": "sleep_one", "name": "Sleep"}
		34:
			return {"family": "time_bomb", "name": "Time Bomb", "turns": ACTIVE_SKILL_TIME_BOMB_TURNS, "multiplier": ACTIVE_SKILL_TIME_BOMB_MULTIPLIER}
		36:
			return {"family": "make_special", "name": "Make Bomb Blocks", "kind": TILE_BOMB, "count": ACTIVE_SKILL_NORMAL_SPECIAL_COUNT, "powered": false}
		37:
			return {"family": "make_special", "name": "Make Arrow Blocks", "kind": TILE_ARROW, "count": ACTIVE_SKILL_NORMAL_SPECIAL_COUNT, "powered": false}
		38:
			return {"family": "make_special", "name": "Make Potion Blocks", "kind": TILE_POTION, "count": ACTIVE_SKILL_NORMAL_SPECIAL_COUNT, "powered": false}
		39:
			return {"family": "make_random_special", "name": "Make Random Specials", "count": ACTIVE_SKILL_NORMAL_SPECIAL_COUNT, "powered": false}
		40:
			return {"family": "make_random_special", "name": "Make Super Specials", "count": ACTIVE_SKILL_ADVANCED_SPECIAL_COUNT, "powered": true}
		_:
			if color_change_blocked:
				return blocked_color_change
			return {"family": "color_change", "name": "Color Change", "count": ACTIVE_SKILL_COLOR_CHANGE_COUNT, "color": color}


func _advanced_special_kind_for_card_color(color: String) -> String:
	match color:
		TILE_RED:
			return TILE_SWORD
		TILE_BLUE:
			return TILE_BOMB
		TILE_GREEN:
			return TILE_ARROW
		TILE_YELLOW:
			return TILE_POTION
		_:
			return TILE_SWORD


func _advanced_special_kind_for_card(card: Dictionary) -> String:
	var raw_a_type: Variant = card.get("a_type", card.get("A_TYPE", card.get("attack_type", 0)))
	var a_type := _safe_int(raw_a_type, 0)
	if a_type > 0:
		return _advanced_special_kind_for_card_color(String(WEAKNESS_COLOR_BY_VALUE.get(a_type, TILE_RED)))
	var color := String(card.get("color", TILE_RED)).strip_edges().to_lower()
	return _advanced_special_kind_for_card_color(color)


func _active_skill_display_name(definition: Dictionary) -> String:
	return String(definition.get("name", "Recovered Skill")).strip_edges().to_upper()


func _active_skill_detail_text(definition: Dictionary) -> String:
	match String(definition.get("family", "")):
		"color_change_disabled":
			return "Active: Color Change is unavailable for OG dual-color cards."
		"color_change":
			return "Active: changes up to %d basic tiles to this card's color." % int(definition.get("count", ACTIVE_SKILL_COLOR_CHANGE_COUNT))
		"attack_all":
			return "Active: attacks every living enemy for %.1fx ATK." % float(definition.get("multiplier", 1.0))
		"attack_one":
			return "Active: attacks one enemy for %.1fx ATK." % float(definition.get("multiplier", 1.0))
		"heal":
			return "Active: heals the party for %d%% max HP." % int(round(float(definition.get("ratio", 0.0)) * 100.0))
		"shuffle":
			return "Active: rerolls the basic board tiles."
		"boosted_shuffle":
			return "Active: rerolls basic tiles through the OG boosted shuffle path."
		"sort_basic":
			return "Active: sorts basic board tiles by color."
		"chain_attack":
			return "Active: starts a recovered chain attack for %.1fx ATK." % float(definition.get("multiplier", ACTIVE_SKILL_ALL_ATTACK_MULTIPLIER))
		"sleep_one":
			return "Active: delays one enemy's next turn."
		"time_bomb":
			return "Active: hits one enemy with a %d-turn time bomb for %.1fx ATK." % [
				int(definition.get("turns", ACTIVE_SKILL_TIME_BOMB_TURNS)),
				float(definition.get("multiplier", ACTIVE_SKILL_TIME_BOMB_MULTIPLIER)),
			]
		"make_special":
			var count := int(definition.get("count", 1))
			return "Active: creates %d %s block%s." % [
				count,
				String(definition.get("kind", "special")).replace("_", " "),
				"" if count == 1 else "s",
			]
		"make_random_special":
			var count := int(definition.get("count", 1))
			return "Active: creates %d random %sspecial block%s." % [
				count,
				"super " if _safe_bool(definition.get("powered", false)) else "",
				"" if count == 1 else "s",
			]
		"remove_ivy":
			return "Active: removes ivy from the board."
		"remove_skull":
			return "Active: removes skull blocks from the board."
		_:
			return "Active: recovered data exists, but this skill is dormant in V1."


func _party_passive_summary_for_card(card: Dictionary) -> String:
	var effects := _card_passive_effects(card)
	if effects.is_empty():
		return "Passive: none recovered"
	var labels: Array[String] = []
	for effect_variant in effects:
		if effect_variant is not Dictionary:
			continue
		var effect := effect_variant as Dictionary
		var label := str(effect.get("label", "Recovered Passive")).strip_edges()
		if label == "":
			label = str(effect.get("family", "Recovered Passive")).capitalize()
		if _safe_bool(effect.get("approximate", false)) and not label.contains("Approx"):
			label += " (Approx)"
		if _safe_bool(effect.get("deferred", false)):
			label += " (pending)"
		labels.append(label)
	if labels.is_empty():
		return "Passive: recovered metadata pending"
	return "Passive: %s" % ", ".join(labels)


func _party_passive_detail_for_card(card: Dictionary) -> String:
	var effects := _card_passive_effects(card)
	if effects.is_empty():
		return "No passive effect is active for this card."
	var has_approximate := false
	for effect_variant in effects:
		if effect_variant is Dictionary and _safe_bool((effect_variant as Dictionary).get("approximate", false)):
			has_approximate = true
			break
	var lines: Array[String] = ["Always active. Approximate OG dispatcher." if has_approximate else "Always active. No tap needed."]
	for effect_variant in effects:
		if effect_variant is not Dictionary:
			continue
		var effect := effect_variant as Dictionary
		lines.append("%s: %s" % [
			_party_passive_effect_display_name(effect),
			_party_passive_effect_description(effect),
		])
	return "\n".join(lines)


func _party_passive_effect_display_name(effect: Dictionary) -> String:
	var label := str(effect.get("label", "")).strip_edges()
	if label == "" or label.begins_with("Recovered Passive"):
		var family := str(effect.get("family", "")).strip_edges()
		match family:
			"party_atk_percent":
				return "Party ATK Up"
			"party_hp_percent":
				return "Party HP Up"
			"same_class_atk_percent":
				return "Class ATK Up"
			"same_class_hp_percent":
				return "Class HP Up"
			"enemy_atk_down_percent":
				return "Enemy ATK Down"
			"enemy_hp_down_percent":
				return "Enemy HP Down"
			"ignore_enemy_attacks":
				return "Shield"
			"damage_reduction_percent":
				return "Damage Guard"
			"revive_once":
				return "Last Stand"
			"fixed_damage_once":
				return "Opening Strike"
			"hp_drain_percent":
				return "HP Drain"
			"conditional_heal_percent":
				return "Emergency Heal"
			"rage_proc":
				return "Rage"
			"enemy_turn_delay_all":
				return "Drowsy"
			_:
				return family.capitalize() if family != "" else "Recovered Passive"
	return label


func _party_passive_effect_description(effect: Dictionary) -> String:
	var family := str(effect.get("family", "")).strip_edges()
	var value := _safe_float(effect.get("value", 0.0), 0.0)
	if _safe_bool(effect.get("deferred", false)):
		return "Recovered from data, but gameplay is pending."
	match family:
		"party_atk_percent":
			return "Party attack is increased by %s." % _passive_percent(value)
		"timed_party_atk_percent":
			return "Party attack is increased by %s for %d turns." % [_passive_percent(value), maxi(int(effect.get("duration_turns", 0)), 1)]
		"party_hp_percent":
			return "Party max HP is increased by %s." % _passive_percent(value)
		"same_class_atk_percent":
			return "Matching class cards gain %s attack." % _passive_percent(value)
		"same_class_hp_percent":
			return "Matching class cards gain %s max HP." % _passive_percent(value)
		"enemy_atk_down_percent":
			return "Enemy attacks are reduced by %s." % _passive_percent(value)
		"enemy_hp_down_percent":
			return "Each wave starts with enemy HP reduced by %s." % _passive_percent(value)
		"ignore_enemy_attacks":
			var charges := maxi(maxi(int(round(value)), int(effect.get("limit", 0))), 1)
			return "Blocks the next %d enemy attack%s." % [charges, "" if charges == 1 else "s"]
		"damage_reduction_percent":
			return "Party takes %s less incoming damage." % _passive_percent(value)
		"revive_once":
			return "Once per battle, prevents defeat and restores %s HP." % _passive_percent(value)
		"fixed_damage_once":
			return "At wave start, hits one enemy for up to %d damage." % maxi(int(round(value)), 1)
		"hp_drain_percent":
			return "Party heals for %s of damage dealt." % _passive_percent(value)
		"conditional_heal_percent":
			return "Once below half HP, heals %s max HP." % _passive_percent(value)
		"rage_proc":
			return "%s chance on this card's attack to deal +%s damage." % [
				_passive_percent(_safe_float(effect.get("chance", 0.0), 0.0)),
				_passive_percent(value),
			]
		"enemy_turn_delay_all":
			return "Enemy attack timers start %d turn%s slower." % [maxi(int(round(value)), 1), "" if int(round(value)) == 1 else "s"]
		_:
			return "Recovered passive metadata is active."


func _passive_percent(value: float) -> String:
	return "%d%%" % int(round(absf(value) * 100.0))


func _party_skill_popup_rarity(card: Dictionary) -> String:
	var rarity := String(card.get("rarity", card.get("grade", ""))).strip_edges()
	if rarity == "":
		rarity = "CARD"
	return rarity.to_upper()


func _party_skill_popup_class_line(card: Dictionary) -> String:
	var colors := _card_type_colors(card)
	var color_text := String(card.get("color", "")).strip_edges()
	if colors.size() >= 2:
		var color_names := PackedStringArray()
		for color in colors:
			color_names.append(color.to_upper())
		color_text = " + ".join(color_names)
	var class_text := String(card.get("class_name", card.get("class", card.get("type", "")))).strip_edges()
	var pieces: Array[String] = []
	if color_text != "":
		pieces.append(color_text.capitalize())
	if class_text != "":
		pieces.append(class_text.capitalize())
	if pieces.is_empty():
		return "Party Unit"
	return " / ".join(pieces)


func _request_party_skill_use(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= party_slot_cards.size():
		return
	if battle_state != BattleState.PLAYER_INPUT:
		_flash_status("Wait for your turn.")
		return
	if pvp_duel_enabled and pvp_duel_turn_transition_active:
		_flash_status("Wait for the turn call.")
		return
	if not _party_skill_is_ready(slot_index):
		var card = party_slot_cards[slot_index] if slot_index < party_slot_cards.size() else null
		if card is Dictionary and _party_active_skill_id(slot_index) <= 0 and not _card_passive_effects(card as Dictionary).is_empty():
			_flash_status("Passive is always active.")
		elif _safe_bool(_party_skill_state_for_slot(slot_index).get("used", false)):
			_flash_status("Skill already used this battle.")
		else:
			_flash_status("Skill charges in %d turn%s." % [_party_active_skill_cooldown(slot_index), "" if _party_active_skill_cooldown(slot_index) == 1 else "s"])
		_refresh_party_skill_popup()
		return
	var used := await _use_party_active_skill(slot_index)
	if not used:
		_refresh_party_skill_popup()
		return
	var card = party_slot_cards[slot_index] if slot_index < party_slot_cards.size() else null
	if card is Dictionary:
		var definition := _active_skill_definition_for_id(_party_active_skill_id(slot_index), card as Dictionary)
		_show_party_skill_ability_callout(slot_index, card as Dictionary, definition)
	_spend_party_skill_for_battle(slot_index)
	_refresh_party_skill_ready_badges()
	_refresh_party_skill_popup()


func _use_party_active_skill(slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= party_slot_cards.size():
		return false
	var card = party_slot_cards[slot_index]
	if card is not Dictionary:
		return false
	var card_data := card as Dictionary
	var skill_id := _party_active_skill_id(slot_index)
	var definition := _active_skill_definition_for_id(skill_id, card_data)
	if definition.is_empty():
		_flash_status("No active skill recovered.")
		return false
	if _safe_bool(definition.get("disabled", false)):
		var disabled_reason := String(definition.get("disabled_reason", "Skill unavailable.")).strip_edges()
		_flash_status(disabled_reason)
		return false
	if String(definition.get("family", "")) == "unsupported":
		_flash_status("%s is dormant in V1." % _active_skill_display_name(definition).capitalize())
		return false

	_clear_link()
	_cancel_shift_selection()
	_cancel_hammer_selection()
	battle_state = BattleState.RESOLVING
	_play_sound(SOUND_PARTY_BUFF, -8.0)
	_create_floating_text(_party_effect_anchor_for_slot(slot_index) + Vector2(-38.0, -88.0), _active_skill_display_name(definition), Color(0.62, 0.96, 1.0), 22, BATTLE_FONT, true, 220.0, 0.6)

	var used := false
	match String(definition.get("family", "")):
		"attack_all":
			used = await _use_active_skill_attack_all(slot_index, card_data, float(definition.get("multiplier", 1.0)))
		"attack_one":
			used = await _use_active_skill_attack_one(slot_index, card_data, float(definition.get("multiplier", 1.0)))
		"heal":
			used = _use_active_skill_heal(float(definition.get("ratio", ACTIVE_SKILL_HEAL_RATIO)))
		"color_change":
			used = _use_active_skill_color_change(card_data, int(definition.get("count", ACTIVE_SKILL_COLOR_CHANGE_COUNT)))
		"shuffle":
			used = _use_active_skill_shuffle(false)
		"boosted_shuffle":
			used = _use_active_skill_shuffle(true)
		"sort_basic":
			used = _use_active_skill_sort_basic()
		"chain_attack":
			used = await _use_active_skill_chain_attack(slot_index, card_data, float(definition.get("multiplier", ACTIVE_SKILL_ALL_ATTACK_MULTIPLIER)))
		"sleep_one":
			used = _use_active_skill_sleep_one()
		"time_bomb":
			used = await _use_active_skill_time_bomb(slot_index, card_data, int(definition.get("turns", ACTIVE_SKILL_TIME_BOMB_TURNS)), float(definition.get("multiplier", ACTIVE_SKILL_TIME_BOMB_MULTIPLIER)))
		"make_special":
			used = _use_active_skill_make_special(String(definition.get("kind", TILE_SWORD)), int(definition.get("count", 1)), _safe_bool(definition.get("powered", false)))
		"make_random_special":
			used = _use_active_skill_make_random_special(int(definition.get("count", 1)), _safe_bool(definition.get("powered", false)))
		"remove_ivy":
			used = _use_active_skill_remove_ivy()
		"remove_skull":
			used = await _use_active_skill_remove_skull()

	if battle_state != BattleState.VICTORY and battle_state != BattleState.DEFEAT and battle_state != BattleState.STAGE_TRANSITION:
		battle_state = BattleState.PLAYER_INPUT
	if used:
		_update_hud()
	return used


func _ensure_party_skill_ability_callout() -> Control:
	if party_skill_ability_callout_root != null and is_instance_valid(party_skill_ability_callout_root):
		return party_skill_ability_callout_root
	if hud_layer == null:
		return null
	party_skill_ability_callout_root = Control.new()
	party_skill_ability_callout_root.name = "PartySkillAbilityCalloutRoot"
	party_skill_ability_callout_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	party_skill_ability_callout_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	party_skill_ability_callout_root.z_index = 525
	party_skill_ability_callout_root.visible = false
	hud_layer.add_child(party_skill_ability_callout_root)

	var panel := Panel.new()
	panel.name = "Panel"
	panel.size = Vector2(350.0, 112.0)
	var viewport_width := get_viewport_rect().size.x
	if viewport_width <= 0.0:
		viewport_width = 640.0
	panel.position = Vector2((viewport_width - panel.size.x) * 0.5, 222.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _battle_menu_style(Color(0.02, 0.018, 0.022, 0.94), Color(0.35, 0.9, 1.0, 0.95), 2, 8))
	party_skill_ability_callout_root.add_child(panel)

	var portrait: TextureRect = CardFacePortraitScript.new()
	portrait.name = "Portrait"
	portrait.position = Vector2(12.0, 12.0)
	portrait.size = Vector2(168.0, 56.0)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(portrait)

	var title := _make_party_skill_popup_label("ABILITY", Vector2(196.0, 12.0), Vector2(138.0, 22.0), 16, Color(0.72, 1.0, 0.98))
	title.name = "Title"
	panel.add_child(title)
	var skill := _make_party_skill_popup_label("", Vector2(196.0, 36.0), Vector2(138.0, 28.0), 18, Color(1.0, 0.94, 0.7))
	skill.name = "Skill"
	panel.add_child(skill)
	var card_label := _make_party_skill_popup_label("", Vector2(12.0, 74.0), Vector2(322.0, 24.0), 13, Color(0.92, 0.95, 1.0))
	card_label.name = "CardName"
	card_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(card_label)
	return party_skill_ability_callout_root


func _show_party_skill_ability_callout(slot_index: int, card: Dictionary, definition: Dictionary) -> void:
	var root_control := _ensure_party_skill_ability_callout()
	if root_control == null:
		return
	var panel := root_control.get_node_or_null("Panel") as Control
	if panel == null:
		return
	var portrait := panel.get_node_or_null("Portrait") as TextureRect
	if portrait != null:
		_set_card_face_portrait_texture(portrait, _card_catalog_id_for_face_crop(card), "face_battle", card_catalog.get_best_card_art_path(card))
	var skill_label := panel.get_node_or_null("Skill") as Label
	if skill_label != null:
		skill_label.text = _active_skill_display_name(definition)
	var card_label := panel.get_node_or_null("CardName") as Label
	if card_label != null:
		card_label.text = "%s  SLOT %d" % [String(card.get("name", "PARTY MEMBER")).to_upper(), slot_index + 1]
	if party_skill_ability_callout_tween != null and party_skill_ability_callout_tween.is_valid():
		party_skill_ability_callout_tween.kill()
	root_control.visible = true
	root_control.modulate.a = 0.0
	panel.position.y = 238.0
	party_skill_ability_callout_tween = create_tween()
	party_skill_ability_callout_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	party_skill_ability_callout_tween.tween_property(root_control, "modulate:a", 1.0, 0.12)
	party_skill_ability_callout_tween.parallel().tween_property(panel, "position:y", 218.0, 0.18)
	party_skill_ability_callout_tween.tween_interval(0.72)
	party_skill_ability_callout_tween.tween_property(root_control, "modulate:a", 0.0, 0.22)
	party_skill_ability_callout_tween.tween_callback(func() -> void:
		if party_skill_ability_callout_root != null:
			party_skill_ability_callout_root.visible = false
	)


func _use_active_skill_attack_all(slot_index: int, card: Dictionary, multiplier: float) -> bool:
	var targets := _living_enemy_indices()
	if targets.is_empty():
		_flash_status("No target available.")
		return false
	var color := String(card.get("color", TILE_RED)).strip_edges().to_lower()
	if not BASIC_TILE_KINDS.has(color):
		color = TILE_RED
	var base_damage := maxi(int(round(float(_battle_attack_from_card_dict(card)) * multiplier)), 1)
	var damage := _apply_rage_passive_to_attack(slot_index, base_damage)
	for target_index in targets:
		if target_index < 0 or target_index >= enemies.size() or not _safe_bool(enemies[target_index].get("alive", false)):
			continue
		var enemy := enemies[target_index] as Dictionary
		var weakness_hit := _is_color_effective_against_enemy(color, enemy)
		await _animate_party_attack_from_slot(slot_index, color, target_index, damage, weakness_hit)
		if battle_state == BattleState.VICTORY or battle_state == BattleState.DEFEAT:
			return true
	if _all_enemies_defeated():
		await _handle_stage_clear()
	return true


func _use_active_skill_attack_one(slot_index: int, card: Dictionary, multiplier: float) -> bool:
	var target_index := targeted_enemy_index
	if target_index < 0 or target_index >= enemies.size() or not _safe_bool(enemies[target_index].get("alive", false)):
		target_index = _current_target_enemy()
	if target_index == -1:
		_flash_status("No target available.")
		return false
	var color := String(card.get("color", TILE_RED)).strip_edges().to_lower()
	if not BASIC_TILE_KINDS.has(color):
		color = TILE_RED
	var base_damage := maxi(int(round(float(_battle_attack_from_card_dict(card)) * multiplier)), 1)
	var damage := _apply_rage_passive_to_attack(slot_index, base_damage)
	var enemy := enemies[target_index] as Dictionary
	var weakness_hit := _is_color_effective_against_enemy(color, enemy)
	await _animate_party_attack_from_slot(slot_index, color, target_index, damage, weakness_hit)
	if _all_enemies_defeated():
		await _handle_stage_clear()
	return true


func _living_enemy_indices() -> Array[int]:
	var result: Array[int] = []
	for enemy_index in enemies.size():
		if _safe_bool(enemies[enemy_index].get("alive", false)):
			result.append(enemy_index)
	return result


func _use_active_skill_heal(ratio: float) -> bool:
	var heal_amount := maxi(int(round(float(party_max_health) * maxf(ratio, 0.01))), 1)
	party_health = mini(party_max_health, party_health + heal_amount)
	_create_floating_text(_party_damage_anchor(), "+%d" % heal_amount, Color(0.48, 1.0, 0.62), 44, BATTLE_FONT, true, 220.0, 0.72)
	_play_sound(SOUND_POTION, -6.0)
	_flash_status("Party recovers.")
	return true


func _use_active_skill_color_change(card: Dictionary, count: int) -> bool:
	if _card_is_multicolor(card):
		_flash_status("Dual-color cards cannot use Color Change.")
		return false
	var color := String(card.get("color", TILE_RED)).strip_edges().to_lower()
	if not BASIC_TILE_KINDS.has(color):
		color = TILE_RED
	var slots := _eligible_basic_tile_slots(count, [color])
	if slots.is_empty():
		_flash_status("No color tiles to change.")
		return false
	for slot_index in slots:
		_set_tile_kind(slot_tiles[slot_index], color, false)
		_create_floating_text(board_slots[slot_index] + Vector2(-22.0, -48.0), color.to_upper(), _color_for_tile(color), 17, BATTLE_FONT, true, 74.0, 0.42)
	_refresh_tile_visuals()
	_flash_status("Board color shifts.")
	return true


func _use_active_skill_shuffle(boosted_prompt: bool) -> bool:
	var slots := _eligible_basic_tile_slots(999)
	if slots.is_empty():
		_flash_status("No basic tiles to shuffle.")
		return false
	for slot_index in slots:
		_set_tile_kind(slot_tiles[slot_index], _random_basic_kind(), false)
	_play_sound(SOUND_BOARD_START, -8.0)
	_refresh_tile_visuals()
	_flash_status("Boosted reshuffle." if boosted_prompt else "Board shuffled.")
	return true


func _use_active_skill_sort_basic() -> bool:
	var slots: Array[int] = []
	for slot_index in slot_tiles.size():
		var tile = slot_tiles[slot_index]
		if tile is not Dictionary:
			continue
		if int((tile as Dictionary).get("gimmick_type", 0)) != 0:
			continue
		if BASIC_TILE_KINDS.has(String((tile as Dictionary).get("kind", ""))):
			slots.append(slot_index)
	if slots.size() < 2:
		_flash_status("Not enough basic tiles to sort.")
		return false
	var sorted_kinds: Array[String] = []
	for slot_index in slots:
		var tile = slot_tiles[slot_index]
		if tile is Dictionary:
			sorted_kinds.append(String((tile as Dictionary).get("kind", TILE_RED)))
	var order := {
		TILE_YELLOW: 0,
		TILE_GREEN: 1,
		TILE_BLUE: 2,
		TILE_RED: 3,
	}
	sorted_kinds.sort_custom(func(a: String, b: String) -> bool:
		return int(order.get(a, 99)) < int(order.get(b, 99))
	)
	for index in slots.size():
		_set_tile_kind(slot_tiles[slots[index]], sorted_kinds[index], false)
	_refresh_tile_visuals()
	_flash_status("Blocks sorted.")
	return true


func _use_active_skill_chain_attack(slot_index: int, card: Dictionary, multiplier: float) -> bool:
	var used := await _use_active_skill_attack_all(slot_index, card, multiplier)
	if used:
		_flash_status("Chain attack strikes.")
	return used


func _use_active_skill_sleep_one() -> bool:
	var target_index := targeted_enemy_index
	if target_index < 0 or target_index >= enemies.size() or not _safe_bool(enemies[target_index].get("alive", false)):
		target_index = _current_target_enemy()
	if target_index == -1:
		_flash_status("No target available.")
		return false
	var enemy := enemies[target_index] as Dictionary
	enemy["timer"] = int(enemy.get("timer", 1)) + ACTIVE_SKILL_SLEEP_TURNS
	enemy["timer_reset"] = int(enemy.get("timer_reset", enemy.get("timer", 1))) + ACTIVE_SKILL_SLEEP_TURNS
	enemy["sleep_turns"] = int(enemy.get("sleep_turns", 0)) + ACTIVE_SKILL_SLEEP_TURNS
	enemies[target_index] = enemy
	if target_index < enemy_nodes.size() and enemy_nodes[target_index] != null:
		_create_floating_text(enemy_nodes[target_index].global_position + Vector2(-20.0, -70.0), "SLEEP", Color(0.72, 0.86, 1.0), 30, BATTLE_FONT, true, 180.0, 0.7)
	_update_hud()
	_flash_status("Enemy falls asleep.")
	return true


func _use_active_skill_time_bomb(slot_index: int, card: Dictionary, turns: int, multiplier: float) -> bool:
	var target_index := targeted_enemy_index
	if target_index < 0 or target_index >= enemies.size() or not _safe_bool(enemies[target_index].get("alive", false)):
		target_index = _current_target_enemy()
	if target_index == -1:
		_flash_status("No target available.")
		return false
	var color := String(card.get("color", TILE_RED)).strip_edges().to_lower()
	if not BASIC_TILE_KINDS.has(color):
		color = TILE_RED
	var damage := maxi(int(round(float(_battle_attack_from_card_dict(card)) * multiplier)), 1)
	damage = _apply_rage_passive_to_attack(slot_index, damage)
	var enemy := enemies[target_index] as Dictionary
	enemy["time_bomb_turns"] = maxi(turns, 1)
	enemy["time_bomb_damage"] = damage
	enemy["time_bomb_color"] = color
	enemies[target_index] = enemy
	_play_sound(SOUND_TIME_BOMB, -5.0)
	if target_index < enemy_nodes.size() and enemy_nodes[target_index] != null:
		_create_floating_text(enemy_nodes[target_index].global_position + Vector2(-20.0, -70.0), "BOMB %d" % maxi(turns, 1), Color(1.0, 0.62, 0.28), 30, BATTLE_FONT, true, 180.0, 0.7)
	_update_hud()
	_flash_status("Time bomb planted.")
	return true


func _tick_active_skill_time_bombs() -> void:
	var triggers: Array[Dictionary] = []
	for enemy_index in enemies.size():
		var enemy := enemies[enemy_index] as Dictionary
		if not _safe_bool(enemy.get("alive", false)):
			continue
		var turns := int(enemy.get("time_bomb_turns", 0))
		if turns <= 0:
			continue
		turns -= 1
		if turns > 0:
			enemy["time_bomb_turns"] = turns
			enemies[enemy_index] = enemy
			if enemy_index < enemy_nodes.size() and enemy_nodes[enemy_index] != null:
				_create_floating_text(enemy_nodes[enemy_index].global_position + Vector2(-20.0, -70.0), "BOMB %d" % turns, Color(1.0, 0.74, 0.36), 24, BATTLE_FONT, true, 145.0, 0.55)
			continue
		var trigger := {
			"target_index": enemy_index,
			"damage": maxi(int(enemy.get("time_bomb_damage", 0)), 0),
			"color": String(enemy.get("time_bomb_color", TILE_RED)),
		}
		enemy.erase("time_bomb_turns")
		enemy.erase("time_bomb_damage")
		enemy.erase("time_bomb_color")
		enemies[enemy_index] = enemy
		if int(trigger.get("damage", 0)) > 0:
			triggers.append(trigger)

	for trigger in triggers:
		await _resolve_active_skill_time_bomb(trigger)
		if battle_state == BattleState.VICTORY or battle_state == BattleState.DEFEAT or battle_state == BattleState.STAGE_TRANSITION:
			return


func _resolve_active_skill_time_bomb(trigger: Dictionary) -> void:
	var target_index := int(trigger.get("target_index", -1))
	if target_index < 0 or target_index >= enemies.size() or not _safe_bool(enemies[target_index].get("alive", false)):
		return
	var damage := maxi(int(trigger.get("damage", 0)), 0)
	if damage <= 0:
		return
	var enemy := enemies[target_index] as Dictionary
	var target_node := enemy_nodes[target_index] if target_index < enemy_nodes.size() else null
	_play_sound(SOUND_TIME_BOMB, -5.0)
	if target_node != null:
		_create_floating_text(target_node.global_position + Vector2(-18.0, -70.0), "BOOM", Color(1.0, 0.62, 0.28), 30, BATTLE_FONT, true, 180.0, 0.62)
	var current_health := maxi(int(enemy.get("health", 0)), 0)
	var applied_damage := mini(current_health, damage)
	enemy["health"] = max(current_health - damage, 0)
	_record_guild_battle_enemy_damage(enemy, applied_damage)
	_worldboss_raid_record_enemy_damage(enemy, damage, applied_damage)
	enemies[target_index] = enemy
	if target_node != null:
		_create_enemy_damage_number(target_node, damage, Color(1.0, 0.62, 0.28, 0.98))
	if int(enemy.get("health", 0)) <= 0:
		_mark_enemy_defeated(target_index)
		await _play_enemy_defeat_quote_if_any(target_index, enemy)
		if _all_enemies_defeated():
			await _handle_stage_clear()
			return
	_update_hud()
	await get_tree().create_timer(0.12).timeout


func _use_active_skill_make_special(kind: String, count: int, powered: bool) -> bool:
	var slots := _eligible_basic_tile_slots(count)
	if slots.is_empty():
		_flash_status("No basic tiles for special blocks.")
		return false
	for slot_index in slots:
		_set_tile_kind(slot_tiles[slot_index], kind, powered)
		_create_floating_text(board_slots[slot_index] + Vector2(-24.0, -52.0), _combo_reward_label(kind, powered), Color(0.96, 0.88, 0.44), 17, BATTLE_FONT, true, 92.0, 0.45)
	if kind == TILE_PAINT:
		_play_sound(SOUND_PAINT_BLOCK, -6.0)
	_refresh_tile_visuals()
	_flash_status("Special blocks appear.")
	return true


func _use_active_skill_make_random_special(count: int, powered: bool) -> bool:
	var slots := _eligible_basic_tile_slots(count)
	if slots.is_empty():
		_flash_status("No basic tiles for special blocks.")
		return false
	var choices: Array[String] = [TILE_SWORD, TILE_ARROW, TILE_BOMB]
	if powered:
		choices.append(TILE_POTION)
	for slot_index in slots:
		var kind: String = choices[rng.randi_range(0, choices.size() - 1)]
		_set_tile_kind(slot_tiles[slot_index], kind, powered)
		_create_floating_text(board_slots[slot_index] + Vector2(-24.0, -52.0), _combo_reward_label(kind, powered), Color(0.96, 0.88, 0.44), 17, BATTLE_FONT, true, 92.0, 0.45)
	_refresh_tile_visuals()
	_flash_status("Random specials appear.")
	return true


func _use_active_skill_remove_ivy() -> bool:
	var removed := 0
	for tile in slot_tiles:
		if tile == null or int(tile.get("gimmick_type", 0)) != GIMMICK_IVY:
			continue
		_clear_tile_gimmick(tile)
		removed += 1
	if removed <= 0:
		_flash_status("No ivy to remove.")
		return false
	_play_sound(SOUND_IVY_REMOVE, -7.0)
	_refresh_tile_visuals()
	_flash_status("Ivy cleared.")
	return true


func _use_active_skill_remove_skull() -> bool:
	var removed := 0
	var remove_slots: Array[int] = []
	for slot_index in slot_tiles.size():
		var tile = slot_tiles[slot_index]
		if tile == null:
			continue
		var removed_this_tile := false
		if _base_special_kind(String(tile.get("kind", ""))) == TILE_SKULL:
			removed_this_tile = true
		if int(tile.get("gimmick_type", 0)) == GIMMICK_BONE:
			_clear_tile_gimmick(tile)
			removed_this_tile = true
		if removed_this_tile:
			removed += 1
			remove_slots.append(slot_index)
			_create_floating_text(board_slots[slot_index] + Vector2(-20.0, -48.0), "CLEAN", Color(0.9, 0.96, 1.0), 16, BATTLE_FONT, true, 82.0, 0.42)
	if removed <= 0:
		_flash_status("No skulls to remove.")
		return false
	_play_sound(SOUND_BONE_REMOVE, -7.0)
	if not remove_slots.is_empty():
		_remove_tiles(remove_slots)
		await _collapse_and_refill_board()
	_refresh_tile_visuals()
	_flash_status("Skulls cleansed.")
	return true


func _eligible_basic_tile_slots(count: int, excluded_kinds: Array = []) -> Array[int]:
	var candidates: Array[int] = []
	for slot_index in slot_tiles.size():
		var tile = slot_tiles[slot_index]
		if tile == null or _tile_has_blocking_gimmick(tile):
			continue
		var kind := String(tile.get("kind", ""))
		if not BASIC_TILE_KINDS.has(kind) or excluded_kinds.has(kind):
			continue
		candidates.append(slot_index)
	candidates.shuffle()
	var result: Array[int] = []
	for index in range(min(maxi(count, 0), candidates.size())):
		result.append(candidates[index])
	return result


func _normalized_attack_profile_id(raw_value: Variant, fallback_profile: int = ATTACK_PROFILE_WARRIOR) -> int:
	var profile_id := int(raw_value)
	if profile_id <= 0:
		return fallback_profile
	match profile_id:
		ATTACK_PROFILE_WARRIOR, ATTACK_PROFILE_MAGE, ATTACK_PROFILE_ARCHER, ATTACK_PROFILE_THIEF, ATTACK_PROFILE_GUN, ATTACK_PROFILE_FIRE, ATTACK_PROFILE_BEAST, ATTACK_PROFILE_HELLBOSS:
			return profile_id
		8:
			return ATTACK_PROFILE_MAGE
		_:
			return fallback_profile


func _attack_profile_from_color(color: String) -> int:
	return int(ATTACK_PROFILE_BY_COLOR.get(color.strip_edges().to_lower(), ATTACK_PROFILE_WARRIOR))


func _attack_profile_from_text(text: String, fallback_profile: int) -> int:
	var normalized := text.strip_edges().to_lower()
	if normalized == "":
		return fallback_profile
	if normalized.contains("gun") or normalized.contains("rifle") or normalized.contains("cannon"):
		return ATTACK_PROFILE_GUN
	if normalized.contains("fire") or normalized.contains("flame") or normalized.contains("burn"):
		return ATTACK_PROFILE_FIRE
	if normalized.contains("beast") or normalized.contains("guardian") or normalized.contains("claw") or normalized.contains("fang"):
		return ATTACK_PROFILE_BEAST
	if normalized.contains("arch") or normalized.contains("bow") or normalized.contains("arrow") or normalized.contains("ranger"):
		return ATTACK_PROFILE_ARCHER
	if normalized.contains("wiz") or normalized.contains("mage") or normalized.contains("magic") or normalized.contains("sorc") or normalized.contains("shaman"):
		return ATTACK_PROFILE_MAGE
	if normalized.contains("thief") or normalized.contains("rogue") or normalized.contains("scout") or normalized.contains("dagger") or normalized.contains("assassin"):
		return ATTACK_PROFILE_THIEF
	if normalized.contains("war") or normalized.contains("sword") or normalized.contains("knight") or normalized.contains("infantry"):
		return ATTACK_PROFILE_WARRIOR
	return fallback_profile


func _attack_profile_from_card(card: Dictionary, fallback_color: String) -> int:
	var fallback_profile := _attack_profile_from_color(fallback_color)
	if _card_is_multicolor(card) and _card_has_color(card, fallback_color):
		return fallback_profile
	for key in ["attack_animation_id", "attack_id", "attack_profile_id", "a_type", "aType"]:
		if card.has(key) and int(card.get(key, 0)) > 0:
			return _normalized_attack_profile_id(card.get(key), fallback_profile)
	var class_text := "%s %s %s %s %s" % [
		str(card.get("class", "")),
		str(card.get("type", "")),
		str(card.get("class_name", "")),
		str(card.get("role_name", "")),
		str(card.get("name", "")),
	]
	var profile_from_text := _attack_profile_from_text(class_text, -1)
	if profile_from_text > 0:
		return profile_from_text
	var element_code := int(card.get("element_code", 0))
	match element_code:
		1:
			return ATTACK_PROFILE_WARRIOR
		2:
			return ATTACK_PROFILE_MAGE
		3:
			return ATTACK_PROFILE_ARCHER
		4:
			return ATTACK_PROFILE_THIEF
	return fallback_profile


func _attack_profile_for_party_slot(slot_index: int, fallback_color: String) -> int:
	if slot_index < 0 or slot_index >= party_slot_cards.size():
		return _attack_profile_from_color(fallback_color)
	var card = party_slot_cards[slot_index]
	if card is Dictionary:
		return _attack_profile_from_card(card as Dictionary, fallback_color)
	return _attack_profile_from_color(fallback_color)


func _party_unit_ring_offset_for_profile(profile_id: int) -> Vector2:
	return PARTY_UNIT_RING_OFFSET_BY_PROFILE.get(profile_id, Vector2.ZERO)


func _align_party_unit_to_ring(slot_index: int, fallback_color: String) -> void:
	if slot_index < 0 or slot_index >= party_slot_nodes.size() or slot_index >= party_slot_rings.size():
		return
	var party_node := party_slot_nodes[slot_index]
	var ring_node := party_slot_rings[slot_index]
	if party_node == null or ring_node == null:
		return
	var profile_id := _attack_profile_for_party_slot(slot_index, fallback_color)
	var ring_offset := _party_unit_ring_offset_for_profile(profile_id)
	party_node.position = ring_node.position + Vector2(
		ring_offset.x * absf(party_node.scale.x),
		ring_offset.y * absf(party_node.scale.y)
	)


func _sync_party_unit_color_badges(slot_index: int, _card: Dictionary) -> void:
	if slot_index < 0 or slot_index >= party_slot_nodes.size():
		return
	var party_node := party_slot_nodes[slot_index]
	if party_node == null:
		return
	var holder := party_node.get_node_or_null("DualColorBadges") as Node2D
	if holder != null:
		holder.visible = false
		for child in holder.get_children():
			if child is CanvasItem:
				(child as CanvasItem).visible = false


func _battle_color_badge_color(color_name: String) -> Color:
	match _normalize_card_color_name(color_name):
		TILE_RED:
			return Color(0.88, 0.16, 0.12, 0.96)
		TILE_BLUE:
			return Color(0.18, 0.45, 0.95, 0.96)
		TILE_GREEN:
			return Color(0.18, 0.68, 0.28, 0.96)
		TILE_YELLOW:
			return Color(0.96, 0.78, 0.16, 0.96)
		_:
			return Color(0.82, 0.82, 0.82, 0.96)


func _attack_profile_from_enemy(enemy: Dictionary) -> int:
	if _enemy_uses_hellboss_profile(enemy):
		return ATTACK_PROFILE_HELLBOSS
	for key in ["attack_animation_id", "attack_id", "attack_profile_id", "a_type", "aType"]:
		if enemy.has(key) and int(enemy.get(key, 0)) > 0:
			return _normalized_attack_profile_id(enemy.get(key), ATTACK_PROFILE_WARRIOR)
	var text := "%s %s %s" % [
		str(enemy.get("name", "")),
		str(enemy.get("category", "")),
		str(enemy.get("ability", "")),
	]
	var profile_from_text := _attack_profile_from_text(text, -1)
	if profile_from_text > 0:
		return profile_from_text
	if int(enemy.get("size", 1)) >= 3 or _current_stage_is_boss():
		return ATTACK_PROFILE_BEAST
	return ATTACK_PROFILE_WARRIOR


func _enemy_uses_hellboss_profile(enemy: Dictionary) -> bool:
	var explicit_profile := str(enemy.get("boss_attack_profile", enemy.get("attack_profile", ""))).strip_edges().to_lower()
	if explicit_profile in ["hellboss", "hell_boss", "worldboss", "world_boss", "guildboss", "guild_boss"]:
		return true
	if _safe_bool(enemy.get("world_boss", false)) or _safe_bool(enemy.get("hellboss", false)) or _safe_bool(enemy.get("guild_boss", false)):
		return true
	var mode_tag := str(battle_config.get("mode_tag", "")).strip_edges().to_lower()
	if mode_tag in ["hellgate", "guild"] and _current_stage_is_boss() and int(enemy.get("max_health", 0)) >= 500:
		return true
	return false


func _enemy_attack_sound_for_profile(profile_id: int) -> AudioStream:
	return SOUND_ENEMY_ATTACK_BY_PROFILE.get(profile_id, SOUND_ENEMY_ATTACK)


func _resolved_party_slot_color(slot_index: int, raw_color: String) -> String:
	var normalized := raw_color.strip_edges().to_lower()
	if BASIC_TILE_KINDS.has(normalized):
		return normalized
	if slot_index >= 0 and slot_index < BASIC_TILE_KINDS.size():
		return BASIC_TILE_KINDS[slot_index]
	return TILE_RED


func _attack_sound_for_party_slot(slot_index: int, fallback_color: String) -> AudioStream:
	var card := party_slot_cards[slot_index] as Dictionary if slot_index >= 0 and slot_index < party_slot_cards.size() and party_slot_cards[slot_index] is Dictionary else {}
	if _card_is_multicolor(card) and _card_has_color(card, fallback_color):
		return SOUND_ATTACK_BY_COLOR.get(fallback_color, null)
	var class_text := str(card.get("class", card.get("type", card.get("name", "")))).to_lower()
	if class_text.contains("war") or class_text.contains("sword"):
		return SOUND_ATTACK_BY_COLOR[TILE_RED]
	if class_text.contains("wiz") or class_text.contains("mage") or class_text.contains("sorc"):
		return SOUND_ATTACK_BY_COLOR[TILE_BLUE]
	if class_text.contains("arch") or class_text.contains("bow"):
		return SOUND_ATTACK_BY_COLOR[TILE_GREEN]
	if class_text.contains("thief") or class_text.contains("rogue") or class_text.contains("scout") or class_text.contains("dagger"):
		return SOUND_ATTACK_BY_COLOR[TILE_YELLOW]
	var card_color := str(card.get("color", "")).to_lower()
	return SOUND_ATTACK_BY_COLOR.get(card_color, SOUND_ATTACK_BY_COLOR.get(fallback_color, null))


func _party_appear_color_for_profile(profile_id: int, fallback_color: String) -> String:
	match profile_id:
		ATTACK_PROFILE_WARRIOR:
			return TILE_RED
		ATTACK_PROFILE_MAGE:
			return TILE_BLUE
		ATTACK_PROFILE_ARCHER:
			return TILE_GREEN
		ATTACK_PROFILE_THIEF:
			return TILE_YELLOW
	var normalized_fallback := fallback_color.strip_edges().to_lower()
	if BASIC_TILE_KINDS.has(normalized_fallback):
		return normalized_fallback
	return TILE_RED


func _party_appear_sound_for_slot(slot_index: int, fallback_color: String) -> AudioStream:
	var profile_id := _attack_profile_for_party_slot(slot_index, fallback_color)
	var appear_color := _party_appear_color_for_profile(profile_id, fallback_color)
	return SOUND_PARTY_APPEAR_BY_COLOR.get(appear_color, SOUND_PARTY_APPEAR_BY_COLOR[TILE_RED])


func _visible_party_slot_indices() -> Array[int]:
	var result: Array[int] = []
	for slot_index in party_slot_nodes.size():
		var party_node := party_slot_nodes[slot_index]
		if party_node != null and party_node.visible:
			result.append(slot_index)
	return result


func _party_node_for_slot(slot_index: int) -> Sprite2D:
	if slot_index < 0 or slot_index >= party_slot_nodes.size():
		return null
	return party_slot_nodes[slot_index]


func _party_effect_anchor_for_slot(slot_index: int) -> Vector2:
	var party_node := _party_node_for_slot(slot_index)
	if party_node == null or party_node.texture == null:
		return Vector2.ZERO
	var texture_size := party_node.texture.get_size()
	return party_node.global_position + Vector2(0, texture_size.y * party_node.scale.y * 0.5 + PARTY_EFFECT_FEET_OFFSET)


func _party_skill_badge_anchor_for_slot(slot_index: int) -> Vector2:
	var party_node := _party_node_for_slot(slot_index)
	if party_node == null:
		return Vector2.ZERO
	var texture_height := 92.0
	if party_node.texture != null:
		texture_height = party_node.texture.get_size().y * absf(party_node.global_scale.y)
	return party_node.global_position + Vector2(-18.0, -texture_height * 0.58 - 28.0)


func _setup_runtime_nodes() -> void:
	tile_layer = Node2D.new()
	tile_layer.name = "TileLayer"
	board_root.add_child(tile_layer)
	_setup_board_input_lock_shadow_layer()

	first_tile_glow = Sprite2D.new()
	first_tile_glow.name = "FirstTileGlow"
	first_tile_glow.visible = false
	first_tile_glow.z_index = 4
	tile_layer.add_child(first_tile_glow)

	effects_layer = Node2D.new()
	effects_layer.name = "EffectsLayer"
	effects_layer.z_index = 50
	effects_root.add_child(effects_layer)

	bgm_player = AudioStreamPlayer.new()
	bgm_player.name = "BgmPlayer"
	bgm_player.stream = BGM_STREAM
	_set_audio_stream_looping(BGM_STREAM)
	bgm_player.bus = "Master"
	bgm_player.volume_db = _battle_music_volume_db()
	add_child(bgm_player)
	if not bgm_player.finished.is_connected(_on_bgm_player_finished):
		bgm_player.finished.connect(_on_bgm_player_finished)
	if not embedded_preview_mode and _battle_music_enabled():
		bgm_player.play()

	link_line = Line2D.new()
	link_line.name = "LinkLine"
	link_line.width = 9.0
	link_line.default_color = Color(1.0, 1.0, 1.0, 0.95)
	link_line.joint_mode = Line2D.LINE_JOINT_ROUND
	link_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	link_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	effects_layer.add_child(link_line)

	charge_orb_texture = _build_charge_orb_texture()

	hud_layer = CanvasLayer.new()
	hud_layer.name = "HudLayer"
	add_child(hud_layer)
	_setup_board_input_lock_dimmer()

	stage_label = _make_label(Vector2(18, 30), 26)
	hud_layer.add_child(stage_label)

	status_label = _make_label(Vector2(18, 64), 18)
	status_label.size = Vector2(600, 28)
	hud_layer.add_child(status_label)

	link_label = _make_label(Vector2(18, 92), 18)
	link_label.visible = false
	hud_layer.add_child(link_label)

	worldboss_raid_runtime_label = _make_label(Vector2(18, 118), 13)
	worldboss_raid_runtime_label.name = "WorldBossRaidRuntimeLabel"
	worldboss_raid_runtime_label.size = Vector2(604, 42)
	worldboss_raid_runtime_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	worldboss_raid_runtime_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	worldboss_raid_runtime_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	worldboss_raid_runtime_label.visible = false
	worldboss_raid_runtime_label.add_theme_font_size_override("font_size", 13)
	worldboss_raid_runtime_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.34, 0.98))
	worldboss_raid_runtime_label.add_theme_color_override("font_outline_color", Color(0.02, 0.012, 0.006, 0.98))
	worldboss_raid_runtime_label.add_theme_constant_override("outline_size", 3)
	hud_layer.add_child(worldboss_raid_runtime_label)
	_setup_worldboss_raid_presentation_nodes()

	pvp_duel_turn_tint = ColorRect.new()
	pvp_duel_turn_tint.name = "PvpDuelTurnTint"
	pvp_duel_turn_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	pvp_duel_turn_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pvp_duel_turn_tint.z_index = 390
	pvp_duel_turn_tint.visible = false
	pvp_duel_turn_tint.color = Color(0.0, 0.0, 0.0, 0.0)
	hud_layer.add_child(pvp_duel_turn_tint)

	pvp_duel_turn_banner = _make_label(Vector2(190, 92), 30)
	pvp_duel_turn_banner.name = "PvpDuelTurnBanner"
	pvp_duel_turn_banner.size = Vector2(260, 42)
	pvp_duel_turn_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pvp_duel_turn_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pvp_duel_turn_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pvp_duel_turn_banner.z_index = 420
	pvp_duel_turn_banner.visible = false
	pvp_duel_turn_banner.add_theme_font_size_override("font_size", 30)
	pvp_duel_turn_banner.add_theme_color_override("font_outline_color", Color(0.02, 0.015, 0.01, 0.98))
	pvp_duel_turn_banner.add_theme_constant_override("outline_size", 5)
	hud_layer.add_child(pvp_duel_turn_banner)

	pvp_duel_action_label = _make_label(Vector2(18, 92), 14)
	pvp_duel_action_label.name = "PvpDuelActionLabel"
	pvp_duel_action_label.size = Vector2(168, 36)
	pvp_duel_action_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	pvp_duel_action_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	pvp_duel_action_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pvp_duel_action_label.visible = false
	pvp_duel_action_label.add_theme_font_size_override("font_size", 13)
	pvp_duel_action_label.add_theme_color_override("font_color", Color(0.94, 0.9, 0.76, 1.0))
	pvp_duel_action_label.add_theme_color_override("font_outline_color", Color(0.02, 0.015, 0.01, 0.96))
	pvp_duel_action_label.add_theme_constant_override("outline_size", 3)
	hud_layer.add_child(pvp_duel_action_label)

	party_health_label = _make_label(Vector2(360, 32), 19)
	hud_layer.add_child(party_health_label)

	chest_label = _make_label(Vector2(360, 58), 18)
	chest_label.visible = false
	hud_layer.add_child(chest_label)
	_setup_battle_item_tray()
	_setup_party_skill_ready_badges()
	_setup_battle_menu_overlay()
	_setup_embedded_preview_overlay()

	end_panel = Panel.new()
	end_panel.visible = false
	end_panel.position = Vector2(92, 360)
	end_panel.size = Vector2(456, 210)
	hud_layer.add_child(end_panel)

	end_label = _make_label(Vector2(24, 24), 28)
	end_label.size = Vector2(400, 160)
	end_panel.add_child(end_label)
	end_panel.visible = false

	for index in enemy_nodes.size():
		var enemy := enemy_nodes[index]
		var timer_label := _make_label(enemy.global_position + Vector2(-18, -96), 30)
		timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		timer_label.size = Vector2(38, 30)
		timer_label.add_theme_font_size_override("font_size", 24)
		timer_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.38))
		timer_label.visible = false
		hud_layer.add_child(timer_label)
		enemy_timer_labels.append(timer_label)

		var target_label := _make_label(enemy.global_position + Vector2(-36, -128), 20)
		target_label.text = "TARGET"
		target_label.add_theme_color_override("font_color", Color(1.0, 0.25, 0.25))
		target_label.visible = false
		hud_layer.add_child(target_label)
		enemy_target_labels.append(target_label)

		var name_label := _make_label(enemy.global_position + Vector2(-72, -72), 15)
		name_label.size = Vector2(178, 20)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hud_layer.add_child(name_label)
		enemy_name_labels.append(name_label)

	party_member_labels.clear()
	for slot_index in party_slot_nodes.size():
		var party_node := party_slot_nodes[slot_index]
		if party_node == null:
			continue
		var member_label := _make_label(_party_damage_preview_label_position(slot_index), 14)
		member_label.name = "PartyDamagePreviewLabel%d" % (slot_index + 1)
		member_label.size = PARTY_DAMAGE_PREVIEW_LABEL_SIZE
		member_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		member_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		member_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		member_label.z_index = COMBAT_TEXT_PARTY_Z_INDEX
		member_label.add_theme_font_size_override("font_size", 14)
		member_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.52, 0.98))
		member_label.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.0, 0.98))
		member_label.add_theme_constant_override("outline_size", 3)
		member_label.visible = false
		hud_layer.add_child(member_label)
		party_member_labels.append(member_label)

	_setup_party_skill_popup()
	_setup_first_monster_discovery_popup()
	_setup_boss_dialog_popup()


func _setup_end_screen_references() -> void:
	if end_screen_root == null:
		return

	end_screen_anchor = end_screen_root.get_node_or_null("Win_loss background") as Sprite2D
	end_screen_background = end_screen_anchor
	end_screen_dark_background = end_screen_root.get_node_or_null("Bg_dark transprent background") as Sprite2D
	end_screen_bottom_text_background = end_screen_root.get_node_or_null("Bottom text background") as Sprite2D
	end_screen_skip_background = end_screen_root.get_node_or_null("ui background taptoskip") as Sprite2D
	end_screen_skip_visual = end_screen_root.get_node_or_null("ui background taptoskip/UI_button To skip") as Sprite2D
	end_screen_victory_banner = end_screen_root.get_node_or_null("TOP VIctory banner") as Sprite2D
	end_screen_defeat_banner = end_screen_root.get_node_or_null("TOP dfeat banner") as Sprite2D
	end_screen_reward_card = end_screen_root.get_node_or_null("EXcard and card frames") as Sprite2D
	end_screen_white_card_effect = end_screen_root.get_node_or_null("WHITE card effect, start small and gets larer tell its the same size of the card_ RN its card size") as Sprite2D
	end_screen_lightning = end_screen_root.get_node_or_null("Lightning stirke that places behind ui but above bg_ right as the card  highlight plays") as Sprite2D
	end_screen_reward_burst = end_screen_root.get_node_or_null("Reward3") as Sprite2D
	end_screen_card_sparkles = end_screen_root.get_node_or_null("Puzzle3") as Sprite2D
	end_screen_card_gleam = end_screen_root.get_node_or_null("EXcard and card frames/Animated gleam, over card, i want this to fit over the card_ then after playing once, stops_") as AnimatedSprite2D
	if end_screen_card_gleam != null and not end_screen_card_gleam.frame_changed.is_connected(_fit_card_gleam_to_current_frame):
		end_screen_card_gleam.frame_changed.connect(_fit_card_gleam_to_current_frame)
	if end_screen_card_gleam != null and not end_screen_card_gleam.animation_finished.is_connected(_hide_card_gleam):
		end_screen_card_gleam.animation_finished.connect(_hide_card_gleam)
	_ensure_end_screen_reward_labels()
	_ensure_end_screen_treasure_controls()

	_cache_end_screen_defaults(end_screen_root)
	_hide_end_screen_items()
	_reparent_end_screen_to_canvas_layer()
	_setup_end_screen_skip_button()


func _reparent_end_screen_to_canvas_layer() -> void:
	if end_screen_root == null:
		return

	end_screen_layer = CanvasLayer.new()
	end_screen_layer.name = "EndScreenLayer"
	end_screen_layer.layer = 20
	add_child(end_screen_layer)

	var old_parent := end_screen_root.get_parent()
	if old_parent != null:
		old_parent.remove_child(end_screen_root)
	end_screen_layer.add_child(end_screen_root)
	end_screen_root.visible = false


func _setup_end_screen_skip_button() -> void:
	if end_screen_root == null or end_screen_skip_background == null or end_screen_skip_background.texture == null:
		return

	var texture_size := end_screen_skip_background.texture.get_size()
	var button_size := Vector2(
		texture_size.x * absf(end_screen_skip_background.scale.x),
		texture_size.y * absf(end_screen_skip_background.scale.y)
	)
	end_screen_skip_button = Button.new()
	end_screen_skip_button.name = "TapToSkipButton"
	end_screen_skip_button.text = ""
	end_screen_skip_button.flat = true
	end_screen_skip_button.focus_mode = Control.FOCUS_NONE
	end_screen_skip_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	end_screen_skip_button.position = end_screen_skip_background.position - button_size * 0.5
	end_screen_skip_button.size = button_size
	end_screen_skip_button.modulate = Color(1.0, 1.0, 1.0, 0.0)
	end_screen_skip_button.pressed.connect(_on_end_screen_skip_pressed)
	end_screen_root.add_child(end_screen_skip_button)


func _setup_battle_item_tray() -> void:
	if hud_layer == null or battle_item_tray != null:
		return
	if not SHOW_BATTLE_ITEM_TRAY:
		return
	battle_item_tray = Control.new()
	battle_item_tray.name = "BattleItemTray"
	battle_item_tray.position = Vector2(16.0, 120.0)
	battle_item_tray.size = Vector2(222.0, 42.0)
	battle_item_tray.custom_minimum_size = battle_item_tray.size
	battle_item_tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	battle_item_tray.z_index = 430
	hud_layer.add_child(battle_item_tray)

	var item_defs := [
		{"key": "item_emergency_portion", "text": "HP"},
		{"key": "item_increase_turn", "text": "TURN"},
		{"key": "item_skill_block", "text": "BLOCK"},
	]
	for index in range(item_defs.size()):
		var item_def := item_defs[index] as Dictionary
		var key := str(item_def.get("key", ""))
		var button := Button.new()
		button.name = "BattleItemButton%d" % index
		button.text = str(item_def.get("text", "ITEM"))
		button.position = Vector2(float(index) * 74.0, 0.0)
		button.size = Vector2(68.0, 40.0)
		button.custom_minimum_size = button.size
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.add_theme_font_override("font", BATTLE_FONT)
		button.add_theme_font_size_override("font_size", 11)
		button.add_theme_color_override("font_color", Color(1.0, 0.96, 0.78, 1.0))
		button.add_theme_color_override("font_disabled_color", Color(0.64, 0.62, 0.58, 0.85))
		button.pressed.connect(_on_battle_item_button_pressed.bind(key))
		var count_label := _make_label(Vector2(42.0, 22.0), 12)
		count_label.name = "Count"
		count_label.size = Vector2(24.0, 16.0)
		count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		button.add_child(count_label)
		battle_item_tray.add_child(button)
		battle_item_buttons[key] = button
		battle_item_count_labels[key] = count_label
	_refresh_battle_item_tray()


func _battle_consumable_counts() -> Dictionary:
	var state := _game_state()
	if state != null and state.has_method("get_battle_consumables_snapshot"):
		var snapshot := _as_dictionary(state.call("get_battle_consumables_snapshot"))
		return _as_dictionary(snapshot.get("counts", {}))
	return {}


func _battle_has_living_enemy_target() -> bool:
	if pvp_duel_enabled:
		return pvp_duel_rival_health > 0
	for enemy in enemies:
		if enemy is Dictionary and _safe_bool((enemy as Dictionary).get("alive", false)):
			return true
	return false


func _battle_item_controls_locked() -> bool:
	if _battle_has_ended() or returning_to_main_menu:
		return true
	if battle_state != BattleState.PLAYER_INPUT:
		return true
	if battle_menu_open or treasure_open_in_progress or end_reward_sequence_in_progress:
		return true
	if first_monster_discovery_active:
		return true
	if first_monster_discovery_popup != null and is_instance_valid(first_monster_discovery_popup) and first_monster_discovery_popup.visible:
		return true
	if _party_skill_popup_is_open() or pvp_duel_turn_transition_active:
		return true
	return false


func _battle_item_effect_valid(item_key: String) -> bool:
	match item_key:
		"item_emergency_portion":
			return party_health > 0 and party_health < party_max_health
		"item_increase_turn", "item_skill_block":
			return _battle_has_living_enemy_target()
	return false


func _refresh_battle_item_tray() -> void:
	if battle_item_tray == null or not is_instance_valid(battle_item_tray):
		return
	battle_item_tray.visible = SHOW_BATTLE_ITEM_TRAY and not embedded_preview_board_only
	var counts := _battle_consumable_counts()
	var locked := _battle_item_controls_locked()
	for key_variant in battle_item_buttons.keys():
		var key := str(key_variant)
		var count := maxi(_safe_int(counts.get(key, 0), 0), 0)
		var button := battle_item_buttons[key] as Button
		if button == null:
			continue
		var enabled := count > 0 and not locked and _battle_item_effect_valid(key)
		button.disabled = not enabled
		button.modulate = Color(1.0, 1.0, 1.0, 0.96) if enabled else Color(1.0, 1.0, 1.0, 0.52)
		var count_label := battle_item_count_labels.get(key, null) as Label
		if count_label != null:
			count_label.text = str(count)


func _on_battle_item_button_pressed(item_key: String) -> void:
	if _battle_item_controls_locked() or not _battle_item_effect_valid(item_key):
		_play_sound(SOUND_TARGET, -12.0)
		_flash_status("Cannot use that item now.")
		_refresh_battle_item_tray()
		return
	var state := _game_state()
	if state == null or not state.has_method("try_consume_battle_item"):
		_flash_status("Battle items are unavailable.")
		return
	var result: Dictionary = state.call("try_consume_battle_item", item_key, {
		"stage_index": current_stage_index,
		"pvp_duel": pvp_duel_enabled,
	})
	if not _safe_bool(result.get("ok", false)):
		_play_sound(SOUND_TARGET, -12.0)
		_flash_status(str(result.get("body", "No battle item available.")))
		_refresh_battle_item_tray()
		return
	match item_key:
		"item_emergency_portion":
			_apply_battle_item_emergency_portion()
		"item_increase_turn":
			if pvp_duel_enabled:
				battle_item_skip_pvp_ai_once = true
			else:
				skip_enemy_turn_advance_once = true
			_create_floating_text(_party_damage_anchor(), "TURN +1", Color(0.72, 0.92, 1.0), 34, BATTLE_FONT, true, 210.0, 0.8)
			_flash_status("Enemy turn advance will be skipped.")
		"item_skill_block":
			battle_item_skill_block_pending = true
			_create_floating_text(_party_damage_anchor(), "SKILL BLOCK", Color(0.78, 1.0, 0.88), 32, BATTLE_FONT, true, 230.0, 0.8)
			_flash_status("Next enemy action will be blocked.")
	_play_sound(SOUND_POTION, -8.0)
	_update_hud()


func _apply_battle_item_emergency_portion() -> void:
	var missing := maxi(party_max_health - party_health, 0)
	var heal_amount := mini(missing, maxi(int(round(float(party_max_health) * 0.5)), 1))
	if heal_amount <= 0:
		return
	party_health = mini(party_max_health, party_health + heal_amount)
	_spawn_potion_effect(0)
	_create_floating_text(_party_damage_anchor(), "+%d" % heal_amount, Color(0.46, 1.0, 0.54), 44, BATTLE_FONT, true, 220.0, 0.82)
	_flash_status("Emergency Portion heals %d HP." % heal_amount)


func _consume_battle_item_skill_block_at(position: Vector2, label: String = "BLOCK") -> bool:
	if not battle_item_skill_block_pending:
		return false
	battle_item_skill_block_pending = false
	_create_floating_text(position, label, Color(0.74, 1.0, 0.9), 38, BATTLE_FONT, true, 220.0, 0.82)
	_flash_status("Skill Block cancels the enemy action.")
	_update_hud()
	return true


func _setup_battle_menu_overlay() -> void:
	if hud_layer == null:
		return
	_setup_battle_pause_hotspot()

	battle_menu_overlay = Control.new()
	battle_menu_overlay.name = "BattlePauseMenu"
	battle_menu_overlay.visible = false
	battle_menu_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	battle_menu_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	battle_menu_overlay.z_index = 640
	hud_layer.add_child(battle_menu_overlay)

	var dimmer := ColorRect.new()
	dimmer.name = "Dimmer"
	dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.0, 0.0, 0.0, 0.58)
	dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	battle_menu_overlay.add_child(dimmer)

	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.size = BATTLE_MENU_PANEL_SIZE
	panel.position = (get_viewport_rect().size - BATTLE_MENU_PANEL_SIZE) * 0.5
	panel.add_theme_stylebox_override("panel", _battle_menu_style(Color(0.08, 0.075, 0.065, 0.97), Color(0.86, 0.63, 0.28), 2, 8))
	battle_menu_overlay.add_child(panel)

	var content := VBoxContainer.new()
	content.name = "Content"
	content.add_theme_constant_override("separation", 13)
	panel.add_child(content)

	var title := Label.new()
	title.text = "COMBAT MENU"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", BATTLE_FONT)
	title.add_theme_font_size_override("font_size", 27)
	title.add_theme_color_override("font_color", Color(1.0, 0.91, 0.65))
	content.add_child(title)

	var body := Label.new()
	body.text = "Leaving counts as a defeat."
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_theme_font_override("font", BATTLE_FONT)
	body.add_theme_font_size_override("font_size", 18)
	body.add_theme_color_override("font_color", Color(1.0, 0.94, 0.84))
	content.add_child(body)

	var return_button := _make_battle_menu_button("BACK TO FIGHT", false)
	return_button.pressed.connect(_hide_battle_menu)
	content.add_child(return_button)

	var leave_button := _make_battle_menu_button("BACK OUT OF COMBAT", true)
	leave_button.pressed.connect(_on_battle_menu_leave_pressed)
	content.add_child(leave_button)


func _setup_battle_pause_hotspot() -> void:
	if hud_layer == null or battle_pause_hotspot_button != null:
		return
	battle_pause_hotspot_button = Button.new()
	battle_pause_hotspot_button.name = "BattlePauseHotspot"
	battle_pause_hotspot_button.text = ""
	battle_pause_hotspot_button.flat = true
	battle_pause_hotspot_button.focus_mode = Control.FOCUS_NONE
	battle_pause_hotspot_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	battle_pause_hotspot_button.mouse_filter = Control.MOUSE_FILTER_STOP
	battle_pause_hotspot_button.z_index = 560
	battle_pause_hotspot_button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	battle_pause_hotspot_button.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	battle_pause_hotspot_button.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	battle_pause_hotspot_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	hud_layer.add_child(battle_pause_hotspot_button)
	battle_pause_hotspot_button.pressed.connect(_show_battle_menu)
	_layout_battle_pause_hotspot()


func _make_battle_menu_button(text: String, destructive: bool) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0.0, 48.0)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", BATTLE_FONT)
	button.add_theme_font_size_override("font_size", 20)
	button.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
	if destructive:
		button.add_theme_stylebox_override("normal", _battle_menu_style(Color(0.46, 0.08, 0.07, 0.96), Color(0.97, 0.46, 0.34), 2, 6))
		button.add_theme_stylebox_override("hover", _battle_menu_style(Color(0.62, 0.12, 0.1, 0.98), Color(1.0, 0.62, 0.44), 2, 6))
		button.add_theme_stylebox_override("pressed", _battle_menu_style(Color(0.32, 0.04, 0.04, 0.98), Color(0.92, 0.36, 0.26), 2, 6))
	else:
		button.add_theme_stylebox_override("normal", _battle_menu_style(Color(0.17, 0.25, 0.18, 0.96), Color(0.62, 0.88, 0.48), 2, 6))
		button.add_theme_stylebox_override("hover", _battle_menu_style(Color(0.24, 0.36, 0.24, 0.98), Color(0.78, 1.0, 0.56), 2, 6))
		button.add_theme_stylebox_override("pressed", _battle_menu_style(Color(0.1, 0.18, 0.12, 0.98), Color(0.5, 0.76, 0.38), 2, 6))
	return button


func _battle_menu_style(bg: Color, border: Color, border_width: int, corner_radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.border_width_left = border_width
	style.border_width_top = border_width
	style.border_width_right = border_width
	style.border_width_bottom = border_width
	style.corner_radius_top_left = corner_radius
	style.corner_radius_top_right = corner_radius
	style.corner_radius_bottom_left = corner_radius
	style.corner_radius_bottom_right = corner_radius
	style.content_margin_left = 18.0
	style.content_margin_top = 16.0
	style.content_margin_right = 18.0
	style.content_margin_bottom = 16.0
	return style


func _setup_party_skill_popup() -> void:
	if hud_layer == null or party_skill_popup_root != null:
		return

	party_skill_popup_root = Control.new()
	party_skill_popup_root.name = "PartySkillPopupRoot"
	party_skill_popup_root.visible = false
	party_skill_popup_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	party_skill_popup_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	party_skill_popup_root.z_index = 520
	hud_layer.add_child(party_skill_popup_root)

	party_skill_popup_panel = PanelContainer.new()
	party_skill_popup_panel.name = "PartySkillPopupPanel"
	party_skill_popup_panel.size = PARTY_SKILL_POPUP_SIZE
	party_skill_popup_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	party_skill_popup_panel.add_theme_stylebox_override("panel", _battle_menu_style(Color(0.025, 0.018, 0.014, 0.94), Color(0.92, 0.73, 0.28), 3, 10))
	party_skill_popup_root.add_child(party_skill_popup_panel)

	var content := Control.new()
	content.name = "Content"
	content.custom_minimum_size = PARTY_SKILL_POPUP_SIZE
	content.size = PARTY_SKILL_POPUP_SIZE
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	party_skill_popup_panel.add_child(content)

	party_skill_popup_card_frame = Panel.new()
	party_skill_popup_card_frame.name = "CardPreviewFrame"
	party_skill_popup_card_frame.position = Vector2(22.0, 34.0)
	party_skill_popup_card_frame.size = Vector2(PARTY_SKILL_POPUP_CARD_SIZE.x, 150.0)
	party_skill_popup_card_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	party_skill_popup_card_frame.add_theme_stylebox_override("panel", _battle_menu_style(Color(0.02, 0.045, 0.055, 0.98), Color(0.3, 0.85, 1.0), 3, 8))
	content.add_child(party_skill_popup_card_frame)

	party_skill_popup_card_art = CardFacePortraitScript.new()
	party_skill_popup_card_art.name = "CardArt"
	party_skill_popup_card_art.position = Vector2(10.0, 36.0)
	party_skill_popup_card_art.size = Vector2(PARTY_SKILL_POPUP_CARD_SIZE.x - 20.0, 96.0)
	party_skill_popup_card_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	party_skill_popup_card_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	party_skill_popup_card_art.clip_contents = true
	party_skill_popup_card_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	party_skill_popup_card_frame.add_child(party_skill_popup_card_art)

	party_skill_popup_rarity_label = _make_party_skill_popup_label("", Vector2(13.0, 8.0), Vector2(70.0, 24.0), 24, Color(1.0, 0.86, 0.36))
	party_skill_popup_card_frame.add_child(party_skill_popup_rarity_label)

	party_skill_popup_name_label = _make_party_skill_popup_label("", Vector2(236.0, 32.0), Vector2(280.0, 34.0), 26, Color(1.0, 0.94, 0.72))
	content.add_child(party_skill_popup_name_label)

	party_skill_popup_class_label = _make_party_skill_popup_label("", Vector2(236.0, 68.0), Vector2(280.0, 26.0), 17, Color(0.78, 0.94, 1.0))
	content.add_child(party_skill_popup_class_label)

	party_skill_popup_stats_label = _make_party_skill_popup_label("", Vector2(236.0, 106.0), Vector2(280.0, 64.0), 20, Color(1.0, 0.98, 0.82))
	content.add_child(party_skill_popup_stats_label)

	party_skill_popup_skill_label = _make_party_skill_popup_label("", Vector2(236.0, 180.0), Vector2(280.0, 28.0), 21, Color(0.72, 1.0, 0.5))
	content.add_child(party_skill_popup_skill_label)

	party_skill_popup_detail_label = _make_party_skill_popup_label("", Vector2(236.0, 204.0), Vector2(282.0, 62.0), 15, Color(0.92, 0.95, 0.98))
	party_skill_popup_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	party_skill_popup_detail_label.clip_text = true
	content.add_child(party_skill_popup_detail_label)

	party_skill_popup_button = Button.new()
	party_skill_popup_button.name = "SkillButton"
	party_skill_popup_button.position = Vector2(344.0, 268.0)
	party_skill_popup_button.size = Vector2(174.0, 44.0)
	party_skill_popup_button.focus_mode = Control.FOCUS_NONE
	party_skill_popup_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	party_skill_popup_button.disabled = true
	party_skill_popup_button.add_theme_font_override("font", BATTLE_FONT)
	party_skill_popup_button.add_theme_font_size_override("font_size", 20)
	party_skill_popup_button.add_theme_color_override("font_color", Color(0.86, 0.9, 0.96))
	party_skill_popup_button.add_theme_stylebox_override("normal", _battle_menu_style(Color(0.09, 0.14, 0.2, 0.96), Color(0.36, 0.58, 0.76), 2, 7))
	party_skill_popup_button.add_theme_stylebox_override("disabled", _battle_menu_style(Color(0.05, 0.055, 0.065, 0.92), Color(0.24, 0.28, 0.34), 2, 7))
	content.add_child(party_skill_popup_button)

	_layout_party_skill_popup()


func _setup_first_monster_discovery_popup() -> void:
	if hud_layer == null or first_monster_discovery_popup != null:
		return
	var popup := FirstMonsterDiscoveryPopupScene.instantiate() as Control
	if popup == null:
		return
	first_monster_discovery_popup = popup
	first_monster_discovery_popup.name = "FirstMonsterDiscoveryPopup"
	first_monster_discovery_popup.visible = false
	first_monster_discovery_popup.z_index = 530
	hud_layer.add_child(first_monster_discovery_popup)
	var claimed_callable := Callable(self, "_on_first_monster_discovery_claimed")
	if first_monster_discovery_popup.has_signal("claimed") and not first_monster_discovery_popup.is_connected("claimed", claimed_callable):
		first_monster_discovery_popup.connect("claimed", claimed_callable)
	var dismissed_callable := Callable(self, "_on_first_monster_discovery_dismissed")
	if first_monster_discovery_popup.has_signal("dismissed") and not first_monster_discovery_popup.is_connected("dismissed", dismissed_callable):
		first_monster_discovery_popup.connect("dismissed", dismissed_callable)


func _setup_boss_dialog_popup() -> void:
	if hud_layer == null or boss_dialog_popup != null:
		return
	var popup := BossDialogPopupScript.new() as Control
	if popup == null:
		return
	boss_dialog_popup = popup
	boss_dialog_popup.name = "BossDialogPopup"
	boss_dialog_popup.visible = false
	boss_dialog_popup.z_index = 540
	hud_layer.add_child(boss_dialog_popup)
	var dismissed_callable := Callable(self, "_on_boss_dialog_dismissed")
	if boss_dialog_popup.has_signal("dismissed") and not boss_dialog_popup.is_connected("dismissed", dismissed_callable):
		boss_dialog_popup.connect("dismissed", dismissed_callable)


func _setup_party_skill_ready_badges() -> void:
	if hud_layer == null:
		return
	for badge in party_skill_ready_badges:
		if badge != null and is_instance_valid(badge):
			badge.queue_free()
	party_skill_ready_badges.clear()
	for slot_index in party_slot_nodes.size():
		var badge := Label.new()
		badge.name = "PartySkillReadyBadge%d" % (slot_index + 1)
		badge.text = "S"
		badge.size = Vector2(36.0, 36.0)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.visible = false
		badge.z_index = 510
		badge.add_theme_font_override("font", BATTLE_FONT)
		badge.add_theme_font_size_override("font_size", 28)
		badge.add_theme_color_override("font_color", Color(1.0, 0.18, 0.2))
		badge.add_theme_color_override("font_shadow_color", Color(1.0, 1.0, 1.0, 0.92))
		badge.add_theme_constant_override("shadow_offset_x", 2)
		badge.add_theme_constant_override("shadow_offset_y", 2)
		hud_layer.add_child(badge)
		party_skill_ready_badges.append(badge)
	_refresh_party_skill_ready_badges()


func _refresh_party_skill_ready_badges() -> void:
	for slot_index in party_skill_ready_badges.size():
		var badge := party_skill_ready_badges[slot_index]
		if badge == null or not is_instance_valid(badge):
			continue
		var party_node := _party_node_for_slot(slot_index)
		var visible := party_node != null and party_node.visible and _party_skill_is_ready(slot_index)
		badge.visible = visible
		if visible:
			badge.position = _party_skill_badge_anchor_for_slot(slot_index) - badge.size * 0.5


func _make_party_skill_popup_label(text: String, position: Vector2, size: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.position = position
	label.size = size
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", BATTLE_FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	return label


func _layout_party_skill_popup() -> void:
	if party_skill_popup_panel == null:
		return
	var viewport_size := get_viewport_rect().size if is_inside_tree() else Vector2(640.0, 1136.0)
	var x := maxf(12.0, (viewport_size.x - PARTY_SKILL_POPUP_SIZE.x) * 0.5)
	var lowest_y := maxf(PARTY_SKILL_POPUP_MARGIN, viewport_size.y - PARTY_SKILL_POPUP_SIZE.y - 8.0)
	var y := maxf(500.0, viewport_size.y - PARTY_SKILL_POPUP_SIZE.y - PARTY_SKILL_POPUP_MARGIN)
	party_skill_popup_panel.position = Vector2(x, minf(y, lowest_y))


func _handle_party_skill_popup_key_input(event: InputEvent) -> bool:
	if not _party_skill_popup_is_open():
		return false
	if event.is_action_pressed("ui_cancel"):
		_hide_party_skill_popup()
		return true
	return false


func _party_skill_popup_is_open() -> bool:
	return party_skill_popup_root != null and is_instance_valid(party_skill_popup_root) and party_skill_popup_root.visible


func _party_skill_popup_panel_rect() -> Rect2:
	if party_skill_popup_panel == null or not is_instance_valid(party_skill_popup_panel):
		return Rect2()
	return Rect2(party_skill_popup_panel.global_position, party_skill_popup_panel.size)


func _party_skill_popup_button_rect() -> Rect2:
	if party_skill_popup_button == null or not is_instance_valid(party_skill_popup_button):
		return Rect2()
	return Rect2(party_skill_popup_button.global_position, party_skill_popup_button.size)


func _layout_battle_pause_hotspot() -> void:
	if battle_pause_hotspot_button == null or not is_instance_valid(battle_pause_hotspot_button):
		return
	var rect := _battle_pause_button_rect()
	battle_pause_hotspot_button.position = rect.position
	battle_pause_hotspot_button.size = rect.size
	battle_pause_hotspot_button.visible = battle_pause_sprite != null and battle_pause_sprite.visible and not _battle_has_ended()
	battle_pause_hotspot_button.disabled = battle_pause_hotspot_button.visible == false
	if battle_menu_overlay != null and is_instance_valid(battle_menu_overlay) and battle_menu_overlay.visible:
		battle_menu_overlay.size = get_viewport_rect().size
		var panel := battle_menu_overlay.get_node_or_null("Panel") as Control
		if panel != null:
			panel.position = (get_viewport_rect().size - panel.size) * 0.5


func _battle_pause_button_rect() -> Rect2:
	if battle_pause_sprite == null or battle_pause_sprite.texture == null:
		var fallback_size := BATTLE_MENU_HOTSPOT_MIN_SIZE
		return Rect2(Vector2(640.0 - fallback_size.x - 8.0, 8.0), fallback_size)
	var visual_size := battle_pause_sprite.texture.get_size() * battle_pause_sprite.global_scale.abs()
	var hit_size := Vector2(
		maxf(visual_size.x, BATTLE_MENU_HOTSPOT_MIN_SIZE.x),
		maxf(visual_size.y, BATTLE_MENU_HOTSPOT_MIN_SIZE.y)
	)
	return Rect2(battle_pause_sprite.global_position - hit_size * 0.5, hit_size)


func _handle_battle_menu_input(event: InputEvent) -> bool:
	if battle_menu_open:
		if event.is_action_pressed("ui_cancel"):
			_hide_battle_menu()
			return true
		return false
	if _battle_has_ended() or returning_to_main_menu:
		return false
	if not _use_direct_mobile_touch() and event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed and not mouse_event.is_echo():
			if _battle_pause_button_rect().has_point(mouse_event.position):
				_show_battle_menu()
				return true
	if event is InputEventScreenTouch:
		var touch_event := event as InputEventScreenTouch
		if touch_event.index == 0 and touch_event.pressed and _battle_pause_button_rect().has_point(touch_event.position):
			_show_battle_menu()
			return true
	return false


func _battle_has_ended() -> bool:
	return battle_state == BattleState.VICTORY or battle_state == BattleState.DEFEAT


func _show_battle_menu() -> void:
	if _battle_has_ended() or returning_to_main_menu:
		return
	if battle_menu_overlay == null or not is_instance_valid(battle_menu_overlay):
		return
	_hide_party_skill_popup()
	battle_menu_open = true
	battle_menu_overlay.visible = true
	_layout_battle_pause_hotspot()
	_clear_link()
	_play_sound(SOUND_TARGET, -10.0)


func _hide_battle_menu() -> void:
	battle_menu_open = false
	if battle_menu_overlay != null and is_instance_valid(battle_menu_overlay):
		battle_menu_overlay.visible = false


func _on_battle_menu_leave_pressed() -> void:
	if _battle_has_ended():
		_hide_battle_menu()
		return
	_hide_battle_menu()
	_forfeit_battle()


func _forfeit_battle() -> void:
	if _battle_has_ended():
		return
	_clear_link()
	_clear_world_treasure_pickup()
	party_health = 0
	_update_hud()
	_update_party_health_bar(false)
	_worldboss_raid_set_result_reason("quit")
	battle_state = BattleState.DEFEAT
	_show_end_screen(false)


func _cache_end_screen_defaults(node: Node) -> void:
	for child in node.get_children():
		if child is CanvasItem:
			var item := child as CanvasItem
			var data := {
				"visible": item.visible,
				"modulate": item.modulate,
			}
			if item is Node2D:
				var node_2d := item as Node2D
				data["position"] = node_2d.position
				data["scale"] = node_2d.scale
				data["rotation"] = node_2d.rotation
			end_screen_defaults[item] = data
		_cache_end_screen_defaults(child)


func _reset_end_screen_item(item: CanvasItem) -> void:
	if item == null or not end_screen_defaults.has(item):
		return

	var data: Dictionary = end_screen_defaults[item]
	item.visible = _safe_bool(data.get("visible", item.visible))
	item.modulate = data.get("modulate", item.modulate)
	if item is Node2D:
		var node_2d := item as Node2D
		node_2d.position = data.get("position", node_2d.position)
		node_2d.scale = data.get("scale", node_2d.scale)
		node_2d.rotation = data.get("rotation", node_2d.rotation)


func _hide_end_screen_items() -> void:
	if end_screen_root == null:
		return
	for child in end_screen_root.get_children():
		_set_end_screen_branch_visible(child, false)
	end_screen_root.visible = false


func _set_end_screen_branch_visible(node: Node, visible: bool) -> void:
	if node is CanvasItem:
		(node as CanvasItem).visible = visible
	for child in node.get_children():
		_set_end_screen_branch_visible(child, visible)


func _setup_win_combat_button() -> void:
	var debug_enabled := _debug_tools_enabled()
	var scene_button := _find_win_combat_button(self)
	if scene_button != null:
		if scene_button is CanvasItem:
			(scene_button as CanvasItem).visible = debug_enabled
		if scene_button is BaseButton:
			var base_button := scene_button as BaseButton
			base_button.disabled = not debug_enabled
			if base_button.pressed.is_connected(_debug_win_combat):
				base_button.pressed.disconnect(_debug_win_combat)
			if not base_button.pressed.is_connected(_debug_toggle_combat_debug_panel):
				base_button.pressed.connect(_debug_toggle_combat_debug_panel)
			if base_button is Button:
				(base_button as Button).text = "DEBUG"
		elif scene_button is CanvasItem:
			scene_button.set_meta("debug_win_combat_button", true)
		return

	if not debug_enabled:
		return
	debug_win_button = Button.new()
	debug_win_button.name = "DebugWinCombatButton"
	debug_win_button.text = "DEBUG"
	debug_win_button.position = Vector2(548, 40)
	debug_win_button.size = Vector2(78, 32)
	debug_win_button.focus_mode = Control.FOCUS_NONE
	debug_win_button.modulate = Color(1.0, 1.0, 1.0, 0.62)
	debug_win_button.pressed.connect(_debug_toggle_combat_debug_panel)
	if hud_layer != null:
		hud_layer.add_child(debug_win_button)
	else:
		add_child(debug_win_button)


func _find_win_combat_button(node: Node) -> Node:
	for child in node.get_children():
		var normalized_name := String(child.name).to_lower().replace("_", " ").replace("-", " ")
		if normalized_name.contains("win combat") or normalized_name.contains("combat win") or normalized_name.contains("win button"):
			return child
		var found := _find_win_combat_button(child)
		if found != null:
			return found
	return null


func _debug_win_combat() -> void:
	_debug_toggle_combat_debug_panel()


func _debug_toggle_combat_debug_panel() -> void:
	if not _debug_tools_enabled():
		return
	if debug_combat_panel != null and is_instance_valid(debug_combat_panel):
		debug_combat_panel.visible = not debug_combat_panel.visible
		_debug_refresh_speed_buttons()
		return
	_debug_build_combat_panel()


func _debug_build_combat_panel() -> void:
	debug_combat_speed_buttons.clear()
	var panel := PanelContainer.new()
	panel.name = "CombatDebugPanel"
	panel.position = Vector2(330, 78)
	panel.size = Vector2(292, 610)
	panel.custom_minimum_size = panel.size
	panel.z_index = 4000
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", _debug_panel_style(Color(0.06, 0.045, 0.035, 0.94), Color(0.95, 0.64, 0.18, 0.92), 2, 6))

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 7)
	margin.add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	root.add_child(header)
	var title := _debug_panel_label("COMBAT DEBUG", 20, Color(1.0, 0.9, 0.62))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close_button := _debug_panel_button("X", _debug_close_combat_debug_panel, true)
	close_button.custom_minimum_size = Vector2(34, 30)
	header.add_child(close_button)

	var scroll := ScrollContainer.new()
	scroll.name = "DebugActionScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)

	var sections := VBoxContainer.new()
	sections.name = "DebugActionSections"
	sections.add_theme_constant_override("separation", 7)
	sections.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(sections)

	_debug_add_panel_section(sections, "SPEED")
	var speed_grid := GridContainer.new()
	speed_grid.columns = 4
	speed_grid.add_theme_constant_override("h_separation", 5)
	speed_grid.add_theme_constant_override("v_separation", 5)
	sections.add_child(speed_grid)
	for multiplier in [1.0, 2.0, 5.0, 10.0]:
		var speed_button := _debug_panel_button(_debug_speed_label(multiplier), func(): _debug_set_combat_speed(multiplier), is_equal_approx(multiplier, 5.0))
		speed_button.custom_minimum_size = Vector2(59, 30)
		speed_button.set_meta("debug_speed_multiplier", multiplier)
		debug_combat_speed_buttons.append(speed_button)
		speed_grid.add_child(speed_button)

	_debug_add_panel_section(sections, "ROUND / BATTLE")
	var battle_grid := _debug_panel_grid()
	sections.add_child(battle_grid)
	battle_grid.add_child(_debug_panel_button("WIN ROUND", _debug_win_current_round, true))
	battle_grid.add_child(_debug_panel_button("WIN BATTLE", _debug_win_battle, true))
	battle_grid.add_child(_debug_panel_button("LOSE BATTLE", _debug_lose_battle))
	battle_grid.add_child(_debug_panel_button("HEAL PARTY", _debug_heal_party))

	_debug_add_panel_section(sections, "BOARD")
	var board_grid := GridContainer.new()
	board_grid.columns = 1
	board_grid.add_theme_constant_override("v_separation", 7)
	sections.add_child(board_grid)
	var reshuffle_button := _debug_panel_button("RESHUFFLE BOARD", _debug_reshuffle_board, true)
	reshuffle_button.custom_minimum_size = Vector2(254, 32)
	board_grid.add_child(reshuffle_button)

	_debug_add_panel_section(sections, "NORMALIZE")
	var normal_block_grid := GridContainer.new()
	normal_block_grid.columns = 1
	normal_block_grid.add_theme_constant_override("v_separation", 7)
	sections.add_child(normal_block_grid)
	var normal_button := _debug_panel_button("NORMAL", _debug_replace_random_normal_block)
	normal_button.custom_minimum_size = Vector2(254, 32)
	normal_block_grid.add_child(normal_button)

	_debug_add_panel_section(sections, "SPECIAL BLOCKS")
	var special_block_grid := _debug_panel_grid()
	sections.add_child(special_block_grid)
	for spec in _debug_special_block_specs():
		var button_spec := spec.duplicate(true)
		special_block_grid.add_child(_debug_panel_button(String(button_spec.get("label", "SPECIAL")), func(): _debug_spawn_special_from_spec(button_spec)))

	_debug_add_panel_section(sections, "GIMMICK BLOCKS")
	var gimmick_block_grid := _debug_panel_grid()
	sections.add_child(gimmick_block_grid)
	for spec in _debug_gimmick_block_specs():
		var button_spec := spec.duplicate(true)
		gimmick_block_grid.add_child(_debug_panel_button(String(button_spec.get("label", "GIMMICK")), func(): _debug_spawn_gimmick_from_spec(button_spec)))

	var note := _debug_panel_label("Block tools replace one safe idle basic slot and keep board state intact.", 12, Color(0.82, 0.78, 0.68))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(254, 34)
	sections.add_child(note)

	_debug_refresh_speed_buttons()
	if hud_layer != null:
		hud_layer.add_child(panel)
	else:
		add_child(panel)
	debug_combat_panel = panel


func _debug_close_combat_debug_panel() -> void:
	if debug_combat_panel != null and is_instance_valid(debug_combat_panel):
		debug_combat_panel.visible = false


func _debug_panel_style(fill: Color, border: Color, width: int = 1, radius: int = 4) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	return style


func _debug_panel_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", BATTLE_FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 2)
	return label


func _debug_add_panel_section(parent: VBoxContainer, text: String) -> void:
	var label := _debug_panel_label(text, 14, Color(0.93, 0.73, 0.42))
	label.custom_minimum_size = Vector2(0, 18)
	parent.add_child(label)


func _debug_panel_grid(columns: int = 2) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 7)
	return grid


func _debug_panel_button(text: String, action: Callable, accent: bool = false) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(123, 32)
	button.add_theme_font_override("font", BATTLE_FONT)
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	var fill := Color(0.24, 0.095, 0.025, 0.96)
	var border := Color(0.93, 0.54, 0.12, 0.95)
	if accent:
		fill = Color(0.5, 0.21, 0.02, 0.98)
		border = Color(1.0, 0.77, 0.22, 1.0)
	button.add_theme_stylebox_override("normal", _debug_panel_style(fill, border, 1, 5))
	button.add_theme_stylebox_override("hover", _debug_panel_style(fill.lightened(0.14), border.lightened(0.1), 1, 5))
	button.add_theme_stylebox_override("pressed", _debug_panel_style(fill.darkened(0.12), border, 1, 5))
	button.pressed.connect(action)
	return button


func _debug_speed_label(multiplier: float) -> String:
	return "%dx" % int(multiplier)


func _debug_set_combat_speed(multiplier: float) -> void:
	if not _debug_tools_enabled():
		return
	debug_combat_speed_multiplier = clampf(multiplier, 1.0, 10.0)
	Engine.time_scale = debug_combat_speed_multiplier
	_debug_refresh_speed_buttons()
	_flash_status("Debug speed %s." % _debug_speed_label(debug_combat_speed_multiplier))


func _debug_reset_combat_speed() -> void:
	if not is_equal_approx(debug_combat_speed_multiplier, 1.0):
		Engine.time_scale = 1.0
	debug_combat_speed_multiplier = 1.0
	_debug_refresh_speed_buttons()


func _debug_refresh_speed_buttons() -> void:
	for button in debug_combat_speed_buttons:
		if button == null or not is_instance_valid(button):
			continue
		var multiplier := float(button.get_meta("debug_speed_multiplier", 1.0))
		var active := is_equal_approx(multiplier, debug_combat_speed_multiplier)
		button.disabled = active
		button.add_theme_stylebox_override(
			"normal",
			_debug_panel_style(
				Color(0.68, 0.35, 0.04, 0.98) if active else Color(0.2, 0.08, 0.025, 0.94),
				Color(1.0, 0.82, 0.25, 1.0) if active else Color(0.74, 0.42, 0.1, 0.92),
				1,
				5
			)
		)
	if debug_win_button != null and is_instance_valid(debug_win_button):
		debug_win_button.text = "DBG %s" % _debug_speed_label(debug_combat_speed_multiplier) if not is_equal_approx(debug_combat_speed_multiplier, 1.0) else "DEBUG"


func _debug_can_run_combat_action(require_player_turn: bool = true) -> bool:
	if not _debug_tools_enabled():
		return false
	if debug_combat_action_in_progress or returning_to_main_menu:
		return false
	if pvp_duel_enabled and pvp_duel_turn_transition_active:
		_flash_status("Debug action waits for the turn call.")
		return false
	if battle_state == BattleState.VICTORY or battle_state == BattleState.DEFEAT:
		return false
	if battle_state == BattleState.STAGE_TRANSITION:
		_flash_status("Debug action waits for the next round.")
		return false
	if require_player_turn and battle_state != BattleState.PLAYER_INPUT:
		_flash_status("Debug action waits for player input.")
		return false
	return true


func _debug_win_current_round() -> void:
	if not _debug_can_run_combat_action(true):
		return
	debug_combat_action_in_progress = true
	_debug_close_combat_debug_panel()
	for index in enemies.size():
		if not _safe_bool(enemies[index].get("alive", false)):
			continue
		_record_guild_battle_enemy_damage(enemies[index], maxi(int(enemies[index].get("health", 0)), 0))
		enemies[index]["health"] = 0
		_mark_enemy_defeated(index)
	_update_hud()
	_flash_status("Debug round clear.")
	await _handle_stage_clear()
	debug_combat_action_in_progress = false


func _debug_win_battle() -> void:
	if not _debug_can_run_combat_action(true):
		return
	debug_combat_action_in_progress = true
	_debug_close_combat_debug_panel()
	for index in enemies.size():
		if _safe_bool(enemies[index].get("alive", false)):
			_record_guild_battle_enemy_damage(enemies[index], maxi(int(enemies[index].get("health", 0)), 0))
		enemies[index]["health"] = 0
		enemies[index]["alive"] = false
	battle_state = BattleState.VICTORY
	_show_end_screen(true)
	debug_combat_action_in_progress = false


func _debug_lose_battle() -> void:
	if not _debug_can_run_combat_action(true):
		return
	debug_combat_action_in_progress = true
	_debug_close_combat_debug_panel()
	party_health = 0
	_update_hud()
	battle_state = BattleState.DEFEAT
	_show_end_screen(false)
	debug_combat_action_in_progress = false


func _debug_heal_party() -> void:
	if not _debug_can_run_combat_action(true):
		return
	party_health = party_max_health
	_update_hud()
	_create_floating_text(_party_damage_anchor(), "FULL HP", Color(0.72, 1.0, 0.72), 34, BATTLE_FONT, true, 180.0, 0.7)
	_flash_status("Debug party heal.")


func _debug_reshuffle_board() -> void:
	if not _debug_can_run_combat_action(true):
		return
	debug_combat_action_in_progress = true
	_debug_close_combat_debug_panel()
	var previous_state := battle_state
	battle_state = BattleState.RESOLVING
	await _rebuild_board(true, "Debug board reshuffle.", 0.16)
	_refresh_tile_visuals()
	if previous_state == BattleState.PLAYER_INPUT and battle_state != BattleState.VICTORY and battle_state != BattleState.DEFEAT:
		_begin_player_turn()
	debug_combat_action_in_progress = false


func _debug_random_block_tool_ready() -> bool:
	if not _debug_can_run_combat_action(true):
		return false
	if active_shift_slot != -1 or active_hammer_slot != -1 or is_dragging or not selected_path.is_empty():
		_flash_status("Debug block waits for no active selection.")
		return false
	return true


func _debug_random_replaceable_slot(basic_only: bool = true) -> int:
	var candidates: Array[int] = []
	for slot_index in slot_tiles.size():
		var tile = slot_tiles[slot_index]
		if tile == null:
			continue
		if selected_path.has(slot_index) or slot_index == active_shift_slot or slot_index == active_hammer_slot:
			continue
		if int(tile.get("gimmick_type", 0)) != 0:
			continue
		var kind := String(tile.get("kind", ""))
		if basic_only and not BASIC_TILE_KINDS.has(kind):
			continue
		candidates.append(slot_index)
	if candidates.is_empty():
		return -1
	candidates.shuffle()
	return candidates[0]


func _debug_special_block_specs() -> Array[Dictionary]:
	return [
		{"label": "RAINBOW", "kind": TILE_RAINBOW, "powered": false, "display": TILE_RAINBOW},
		{"label": "BOMB", "kind": TILE_BOMB, "powered": false, "display": TILE_BOMB},
		{"label": "DYNAMITE", "kind": TILE_BOMB, "powered": true, "display": TILE_DYNAMITE},
		{"label": "ARROW", "kind": TILE_ARROW, "powered": false, "display": TILE_ARROW},
		{"label": "TRIPLE ARW", "kind": TILE_ARROW, "powered": true, "display": TILE_TRIPLE_ARROW},
		{"label": "SWORD", "kind": TILE_SWORD, "powered": false, "display": TILE_SWORD},
		{"label": "DBL SWORD", "kind": TILE_SWORD, "powered": true, "display": TILE_DOUBLE_SWORD},
		{"label": "POTION", "kind": TILE_POTION, "powered": false, "display": TILE_POTION},
		{"label": "POTION+", "kind": TILE_POTION, "powered": true, "display": TILE_POTION_ADVANCED},
		{"label": "IGNITE", "kind": TILE_IGNITE, "powered": false, "display": TILE_IGNITE},
		{"label": "HAMMER", "kind": TILE_HAMMER, "powered": false, "display": TILE_HAMMER},
		{"label": "SKULL", "kind": TILE_SKULL, "powered": false, "display": TILE_SKULL},
		{"label": "HOLY WTR", "kind": TILE_HOLY_WATER, "powered": false, "display": TILE_HOLY_WATER},
	]


func _debug_gimmick_block_specs() -> Array[Dictionary]:
	return [
		{"label": "LOCK", "type": GIMMICK_LOCK},
		{"label": "IVY", "type": GIMMICK_IVY},
		{"label": "ICE", "type": GIMMICK_ICE},
		{"label": "EYE", "type": GIMMICK_EYE},
		{"label": "2X", "type": GIMMICK_DOUBLE_DAMAGE},
		{"label": "BONE", "type": GIMMICK_BONE},
		{"label": "SHIFT", "type": GIMMICK_SHIFT},
		{"label": "PIPE", "type": GIMMICK_PIPE},
		{"label": "DOOR", "type": GIMMICK_DOOR},
	]


func _debug_spawn_special_from_spec(spec: Dictionary) -> void:
	_debug_replace_random_special_block(String(spec.get("kind", "")), _safe_bool(spec.get("powered", false)))


func _debug_spawn_gimmick_from_spec(spec: Dictionary) -> void:
	_debug_apply_random_gimmick_block(int(spec.get("type", 0)))


func _debug_tile_tool_feedback(slot_index: int, label_text: String, color: Color = Color(1.0, 0.92, 0.52)) -> void:
	var tile = slot_tiles[slot_index] if slot_index >= 0 and slot_index < slot_tiles.size() else null
	if tile == null:
		return
	var sprite: Sprite2D = tile.get("sprite")
	if is_instance_valid(sprite):
		_create_floating_text(sprite.global_position + Vector2(-34.0, -56.0), label_text, color, 20, BATTLE_FONT, true, 90.0, 0.48)
	_play_sound(SOUND_SHIFT_SELECT, -6.0)
	_refresh_tile_visuals()
	_refresh_embedded_preview_overlay()


func _debug_replace_random_normal_block() -> void:
	if not _debug_random_block_tool_ready():
		return
	var slot_index := _debug_random_replaceable_slot(false)
	if slot_index == -1:
		_flash_status("No safe block to replace.")
		return
	var tile = slot_tiles[slot_index]
	var kind: String = BASIC_TILE_KINDS[rng.randi_range(0, BASIC_TILE_KINDS.size() - 1)]
	_set_tile_kind(tile, kind, false)
	_debug_tile_tool_feedback(slot_index, kind.to_upper(), Color(0.82, 0.96, 1.0))
	_flash_status("Debug replaced one block with %s." % kind)


func _debug_replace_random_special_block(kind: String, powered: bool = false) -> void:
	if not _debug_random_block_tool_ready():
		return
	var slot_index := _debug_random_replaceable_slot(true)
	if slot_index == -1:
		_flash_status("No normal block available for debug special.")
		return
	var tile = slot_tiles[slot_index]
	_set_tile_kind(tile, kind, powered)
	var label_text := _combo_reward_label(kind, powered)
	_debug_tile_tool_feedback(slot_index, label_text)
	_flash_status("Debug replaced one block with %s." % label_text.to_lower())


func _debug_apply_random_gimmick_block(type_id: int) -> void:
	if not _debug_random_block_tool_ready():
		return
	if not STAGE_GIMMICK_TYPES.has(type_id):
		_flash_status("Unknown debug gimmick.")
		return
	var slot_index := _debug_random_replaceable_slot(true)
	if slot_index == -1:
		_flash_status("No normal block available for debug gimmick.")
		return
	var gimmick_data := {
		"type": type_id,
	}
	_set_tile_gimmick(slot_index, gimmick_data)
	var label_text := String(GIMMICK_LABEL_BY_TYPE.get(type_id, "GIMMICK"))
	_debug_tile_tool_feedback(slot_index, label_text, Color(0.86, 0.96, 1.0))
	_flash_status("Debug added %s gimmick." % label_text.to_lower())


func _setup_idle_motion() -> void:
	idle_states.clear()
	for party_node in party_slot_nodes:
		if party_node != null:
			_register_idle_node(party_node, 4.0, 0.028, 1.9)

	for enemy_node in enemy_nodes:
		if enemy_node != null:
			_register_idle_node(enemy_node, 3.0, 0.022, 1.55)


func _register_idle_node(node: Sprite2D, bob_amount: float, stretch_amount: float, speed: float) -> void:
	var texture_height := 0.0
	if node.texture != null:
		texture_height = node.texture.get_size().y
	idle_states.append({
		"node": node,
		"base_position": node.position,
		"base_scale": node.scale,
		"base_bottom_y": node.position.y + texture_height * node.scale.y * 0.5,
		"texture_height": texture_height,
		"phase": rng.randf_range(0.0, TAU),
		"bob": bob_amount,
		"stretch": stretch_amount,
		"speed": speed,
		"suspended": false,
	})


func _update_idle_motion() -> void:
	for state in idle_states:
		var node: Sprite2D = state["node"]
		if not is_instance_valid(node) or not node.visible:
			continue
		if _safe_bool(state["suspended"]):
			continue

		var time := idle_time * float(state["speed"]) + float(state["phase"])
		var stretch := sin(time * 1.7 + float(state["phase"]) * 0.37) * float(state["stretch"])
		var base_position: Vector2 = state["base_position"]
		var base_scale: Vector2 = state["base_scale"]
		var new_scale := Vector2(base_scale.x * (1.0 - stretch * 0.6), base_scale.y * (1.0 + stretch))
		node.scale = new_scale
		var texture_height := float(state["texture_height"])
		var base_bottom_y := float(state["base_bottom_y"])
		var anchored_y := base_bottom_y - texture_height * new_scale.y * 0.5
		node.position = Vector2(base_position.x, anchored_y)


func _set_idle_suspended(node: Sprite2D, suspended: bool) -> void:
	for index in idle_states.size():
		var state: Dictionary = idle_states[index]
		if state["node"] == node:
			state["suspended"] = suspended
			if not suspended:
				var texture_height := 0.0
				if node.texture != null:
					texture_height = node.texture.get_size().y
				state["base_position"] = node.position
				state["base_scale"] = node.scale
				state["texture_height"] = texture_height
				state["base_bottom_y"] = node.position.y + texture_height * node.scale.y * 0.5
			idle_states[index] = state
			return


func _make_label(pos: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.position = pos
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(1.0, 0.97, 0.9))
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	return label


func _worldboss_raid_format_number(value: int) -> String:
	var digits := str(maxi(value, 0))
	var out := ""
	var counter := 0
	for index in range(digits.length() - 1, -1, -1):
		out = digits.substr(index, 1) + out
		counter += 1
		if counter % 3 == 0 and index > 0:
			out = "," + out
	return out


func _worldboss_raid_frame_set(frame_set: String) -> Dictionary:
	var clean_set := frame_set.strip_edges()
	if clean_set == "":
		return {}
	if worldboss_raid_frame_set_cache.has(clean_set):
		return worldboss_raid_frame_set_cache[clean_set] as Dictionary
	var json_path := str(WORLD_BOSS_RAID_FRAME_JSON_PATHS.get(clean_set, "")).strip_edges()
	if json_path == "" or not FileAccess.file_exists(json_path):
		worldboss_raid_frame_set_cache[clean_set] = {}
		return {}
	var file := FileAccess.open(json_path, FileAccess.READ)
	if file == null:
		worldboss_raid_frame_set_cache[clean_set] = {}
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	var result := {}
	if parsed is Dictionary:
		var sprites_variant: Variant = (parsed as Dictionary).get("sprites", [])
		if sprites_variant is Array:
			for sprite_variant in sprites_variant:
				if sprite_variant is Dictionary:
					var sprite := sprite_variant as Dictionary
					var sprite_name := str(sprite.get("sprite_name", "")).strip_edges()
					if sprite_name != "":
						result[sprite_name] = sprite.duplicate(true)
	worldboss_raid_frame_set_cache[clean_set] = result
	return result


func _worldboss_raid_frame_texture(frame_set: String, sprite_name: String) -> Texture2D:
	var clean_set := frame_set.strip_edges()
	var clean_name := sprite_name.strip_edges()
	var cache_key := "%s:%s" % [clean_set, clean_name]
	if worldboss_raid_frame_texture_cache.has(cache_key):
		return worldboss_raid_frame_texture_cache[cache_key] as Texture2D
	var frame_data := _worldboss_raid_frame_set(clean_set).get(clean_name, {}) as Dictionary
	if frame_data.is_empty() or _safe_bool(frame_data.get("rotated", false)):
		return null
	var atlas_path := str(WORLD_BOSS_RAID_FRAME_ATLAS_PATHS.get(clean_set, "")).strip_edges()
	if atlas_path == "" or not ResourceLoader.exists(atlas_path):
		return null
	var atlas_texture := load(atlas_path) as Texture2D
	if atlas_texture == null:
		return null
	var rect := frame_data.get("rect", {}) as Dictionary
	var texture := AtlasTexture.new()
	texture.atlas = atlas_texture
	texture.region = Rect2(
		float(rect.get("x", 0)),
		float(rect.get("y", 0)),
		float(rect.get("w", 0)),
		float(rect.get("h", 0))
	)
	texture.filter_clip = true
	worldboss_raid_frame_texture_cache[cache_key] = texture
	return texture


func _worldboss_raid_make_label(label_name: String, label_position: Vector2, label_size: Vector2, font_size: int, color: Color, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := _make_label(label_position, font_size)
	label.name = label_name
	label.size = label_size
	label.custom_minimum_size = label_size
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.015, 0.01, 0.006, 0.96))
	label.add_theme_constant_override("outline_size", 2)
	return label


func _worldboss_raid_panel(panel_name: String, panel_position: Vector2, panel_size: Vector2, fill_color: Color, line_color: Color) -> Control:
	var panel := Control.new()
	panel.name = panel_name
	panel.position = panel_position
	panel.size = panel_size
	panel.custom_minimum_size = panel_size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := ColorRect.new()
	bg.name = "Background"
	bg.position = Vector2.ZERO
	bg.size = panel_size
	bg.color = fill_color
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(bg)
	var top := ColorRect.new()
	top.name = "TopLine"
	top.position = Vector2.ZERO
	top.size = Vector2(panel_size.x, 2.0)
	top.color = line_color
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(top)
	var bottom := ColorRect.new()
	bottom.name = "BottomLine"
	bottom.position = Vector2(0.0, panel_size.y - 2.0)
	bottom.size = Vector2(panel_size.x, 2.0)
	bottom.color = line_color.darkened(0.45)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(bottom)
	return panel


func _worldboss_raid_frame_rect(rect_name: String, rect_position: Vector2, rect_size: Vector2, frame_set: String, frame_name: String, alpha: float = 1.0) -> TextureRect:
	var rect := TextureRect.new()
	rect.name = rect_name
	rect.position = rect_position
	rect.size = rect_size
	rect.custom_minimum_size = rect_size
	rect.texture = _worldboss_raid_frame_texture(frame_set, frame_name)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.modulate.a = alpha
	rect.set_meta("frame_set", frame_set)
	rect.set_meta("frame_name", frame_name)
	return rect


func _setup_worldboss_raid_presentation_nodes() -> void:
	if hud_layer == null or worldboss_raid_presentation_root != null:
		return
	worldboss_raid_presentation_root = Control.new()
	worldboss_raid_presentation_root.name = "WorldBossRaidProductionHud"
	worldboss_raid_presentation_root.position = Vector2.ZERO
	worldboss_raid_presentation_root.size = Vector2(640.0, 1136.0)
	worldboss_raid_presentation_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	worldboss_raid_presentation_root.visible = false
	worldboss_raid_presentation_root.z_index = 360
	hud_layer.add_child(worldboss_raid_presentation_root)

	worldboss_raid_banner_root = Control.new()
	worldboss_raid_banner_root.name = "WorldBossRaidNativeBanner"
	worldboss_raid_banner_root.position = Vector2(74.0, 76.0)
	worldboss_raid_banner_root.size = Vector2(492.0, 128.0)
	worldboss_raid_banner_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	worldboss_raid_presentation_root.add_child(worldboss_raid_banner_root)
	worldboss_raid_banner_root.add_child(_worldboss_raid_frame_rect("DevilStage", Vector2(25.0, 18.0), Vector2(442.0, 92.0), "devil", "devil_stage.png", 0.96))
	worldboss_raid_banner_root.add_child(_worldboss_raid_frame_rect("DevilStageOver", Vector2.ZERO, Vector2(492.0, 128.0), "devil", "devil_stage_over.png", 0.76))
	worldboss_raid_banner_root.add_child(_worldboss_raid_frame_rect("DevilWarning", Vector2(63.0, -12.0), Vector2(366.0, 45.0), "devil", "devil_warning.png", 1.0))
	var banner_label := _worldboss_raid_make_label("BannerLabel", Vector2(70.0, 42.0), Vector2(352.0, 34.0), 20, Color(1.0, 0.82, 0.28, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	worldboss_raid_banner_root.add_child(banner_label)
	worldboss_raid_presentation_labels["banner"] = banner_label

	worldboss_raid_counter_panel = _worldboss_raid_panel("WorldBossRaidRuntimeCounters", Vector2(16.0, 534.0), Vector2(608.0, 54.0), Color(0.025, 0.017, 0.012, 0.86), Color(0.9, 0.38, 0.08, 0.95))
	worldboss_raid_counter_panel.set_meta("worldboss_raid_role", "visible_runtime_counters")
	worldboss_raid_presentation_root.add_child(worldboss_raid_counter_panel)
	var title := _worldboss_raid_make_label("CounterTitle", Vector2(14.0, 4.0), Vector2(580.0, 18.0), 12, Color(1.0, 0.78, 0.34, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	worldboss_raid_counter_panel.add_child(title)
	worldboss_raid_presentation_labels["counter_title"] = title
	var left := _worldboss_raid_make_label("CounterLeft", Vector2(18.0, 24.0), Vector2(184.0, 24.0), 13, Color(1.0, 0.95, 0.78, 1.0), HORIZONTAL_ALIGNMENT_LEFT)
	var middle := _worldboss_raid_make_label("CounterMiddle", Vector2(212.0, 24.0), Vector2(184.0, 24.0), 13, Color(1.0, 0.95, 0.78, 1.0), HORIZONTAL_ALIGNMENT_LEFT)
	var right := _worldboss_raid_make_label("CounterRight", Vector2(406.0, 24.0), Vector2(184.0, 24.0), 12, Color(0.86, 0.8, 0.66, 1.0), HORIZONTAL_ALIGNMENT_LEFT)
	worldboss_raid_counter_panel.add_child(left)
	worldboss_raid_counter_panel.add_child(middle)
	worldboss_raid_counter_panel.add_child(right)
	worldboss_raid_presentation_labels["counter_left"] = left
	worldboss_raid_presentation_labels["counter_middle"] = middle
	worldboss_raid_presentation_labels["counter_right"] = right

	worldboss_raid_friend_dialog_root = _worldboss_raid_panel("BossRaidFriendDialog", Vector2(324.0, 118.0), Vector2(292.0, 96.0), Color(0.018, 0.014, 0.02, 0.9), Color(0.32, 0.82, 1.0, 0.88))
	worldboss_raid_friend_dialog_root.set_meta("worldboss_raid_role", "bossraid_friend_dialog")
	worldboss_raid_presentation_root.add_child(worldboss_raid_friend_dialog_root)
	worldboss_raid_friend_dialog_root.add_child(_worldboss_raid_frame_rect("BossRaidStatBox", Vector2(4.0, 4.0), Vector2(284.0, 88.0), "bossraid", "boss_stat_box.png", 0.34))
	worldboss_raid_friend_dialog_root.add_child(_worldboss_raid_frame_rect("PartyAttackLabel", Vector2(78.0, 22.0), Vector2(68.0, 18.0), "locallabel_en", "party_att.png", 0.94))
	worldboss_raid_friend_dialog_root.add_child(_worldboss_raid_frame_rect("PartyHpLabel", Vector2(78.0, 46.0), Vector2(68.0, 18.0), "locallabel_en", "party_hp.png", 0.94))
	var portrait: TextureRect = CardFacePortraitScript.new()
	portrait.name = "FriendPortrait"
	portrait.position = Vector2(14.0, 20.0)
	portrait.size = Vector2(54.0, 62.0)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	worldboss_raid_friend_dialog_root.add_child(portrait)
	worldboss_raid_presentation_labels["friend_portrait"] = portrait
	var friend_name_label := _worldboss_raid_make_label("FriendName", Vector2(152.0, 12.0), Vector2(124.0, 22.0), 12, Color(1.0, 0.95, 0.82, 1.0), HORIZONTAL_ALIGNMENT_LEFT)
	var friend_helper_label := _worldboss_raid_make_label("FriendHelper", Vector2(152.0, 34.0), Vector2(124.0, 22.0), 11, Color(0.82, 0.94, 1.0, 1.0), HORIZONTAL_ALIGNMENT_LEFT)
	var friend_dialog_label := _worldboss_raid_make_label("FriendDialogText", Vector2(12.0, 66.0), Vector2(268.0, 22.0), 10, Color(1.0, 0.86, 0.48, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	worldboss_raid_friend_dialog_root.add_child(friend_name_label)
	worldboss_raid_friend_dialog_root.add_child(friend_helper_label)
	worldboss_raid_friend_dialog_root.add_child(friend_dialog_label)
	worldboss_raid_presentation_labels["friend_name"] = friend_name_label
	worldboss_raid_presentation_labels["friend_helper"] = friend_helper_label
	worldboss_raid_presentation_labels["friend_dialog"] = friend_dialog_label


func _set_current_stage_layout(stage_index: int) -> void:
	current_stage_layout = {}
	if stage_index >= 0 and stage_index < battle_stage_layouts.size():
		var raw_layout = battle_stage_layouts[stage_index]
		if raw_layout is Dictionary:
			current_stage_layout = (raw_layout as Dictionary).duplicate(true)
	if current_stage_layout.is_empty():
		current_stage_layout = {
			"beneficial_specials": [TILE_POTION, TILE_BOMB, TILE_ARROW, TILE_SWORD],
			"gimmicks": [],
			"refill_injection": {},
		}

	current_stage_special_kinds.clear()
	current_stage_random_specials_enabled = _safe_bool(_first_present_value(
		current_stage_layout,
		["random_special_spawns", "allow_random_specials", "random_specials"],
		true
	))
	for kind in current_stage_layout.get("beneficial_specials", []):
		var kind_name := _normalize_tile_kind_name(kind)
		if kind_name != "" and SPECIAL_TILE_KINDS.has(kind_name) and not current_stage_special_kinds.has(kind_name):
			current_stage_special_kinds.append(kind_name)

	current_stage_refill_injection = {}
	if current_stage_layout.get("refill_injection", {}) is Dictionary:
		current_stage_refill_injection = current_stage_layout.get("refill_injection", {}).duplicate(true)
	current_stage_refill_counter = 0
	current_stage_board_hooks = _normalize_stage_board_hooks(current_stage_layout)
	current_stage_timeline_hooks = _normalize_stage_timeline_hooks(current_stage_layout)
	current_stage_test_tools = _normalize_stage_test_tool_settings(current_stage_layout, current_stage_board_hooks)
	current_stage_refill_sequence_index = 0
	current_stage_opening_board_consumed = false
	current_stage_seed = _resolved_stage_seed(stage_index)
	current_stage_pre_effect_snapshot.clear()
	current_stage_start_snapshot.clear()


func _collect_board_slots() -> void:
	var slot_nodes: Array[Node2D] = [placeholder_root]
	for child in placeholder_root.get_children():
		if child is Sprite2D:
			slot_nodes.append(child as Node2D)

	slot_nodes.sort_custom(func(a: Node2D, b: Node2D):
		if absf(a.global_position.x - b.global_position.x) > 6.0:
			return a.global_position.x < b.global_position.x
		return a.global_position.y < b.global_position.y
	)

	var grouped_columns: Array = []
	var grouped_x: Array[float] = []

	for node in slot_nodes:
		board_slots.append(node.global_position)
		var column_index := -1
		for candidate in grouped_x.size():
			if absf(grouped_x[candidate] - node.global_position.x) < 8.0:
				column_index = candidate
				break
		if column_index == -1:
			grouped_x.append(node.global_position.x)
			grouped_columns.append([])
			column_index = grouped_columns.size() - 1
		grouped_columns[column_index].append(board_slots.size() - 1)

	grouped_columns.sort_custom(func(a: Array, b: Array):
		return board_slots[a[0]].x < board_slots[b[0]].x
	)

	for column_index in grouped_columns.size():
		var slot_indices: Array = grouped_columns[column_index]
		slot_indices.sort_custom(func(a: int, b: int):
			return board_slots[a].y < board_slots[b].y
		)
		columns.append(slot_indices)
		for row_index in slot_indices.size():
			var slot_index: int = slot_indices[row_index]
			slot_to_column[slot_index] = column_index
			slot_to_row[slot_index] = row_index

	placeholder_root.modulate.a = 0.2
	for child in placeholder_root.get_children():
		if child is CanvasItem:
			(child as CanvasItem).modulate.a = 0.2
	_refresh_embedded_preview_overlay()


func _cache_tile_templates() -> void:
	tile_templates[TILE_RED] = _template_from_node("Templates/Red warrior Tile")
	tile_templates[TILE_BLUE] = _template_from_node("Templates/Blue mage tile")
	tile_templates[TILE_GREEN] = _template_from_node("Templates/Green Arrow tile")
	tile_templates[TILE_YELLOW] = _template_from_node("Templates/yellow dagger tile")
	tile_glow_templates[TILE_RED] = _template_from_node("Templates/Red warrior Tile outline glow")
	tile_glow_templates[TILE_BLUE] = _template_from_node("Templates/blue mage tile outline glow")
	tile_glow_templates[TILE_GREEN] = _template_from_node("Templates/Green arrow tile outline glow")
	tile_glow_templates[TILE_YELLOW] = _template_from_node("Templates/Yellow dagger OUTlineglow")
	tile_glow_templates[TILE_BOMB] = _template_from_node("Templates/special block tile outline glow")
	tile_glow_templates[TILE_DYNAMITE] = _template_from_node("Templates/special block tile outline glow")
	tile_glow_templates[TILE_ARROW] = _template_from_node("Templates/special block tile outline glow")
	tile_glow_templates[TILE_TRIPLE_ARROW] = _template_from_node("Templates/special block tile outline glow")
	tile_glow_templates[TILE_SWORD] = _template_from_node("Templates/special block tile outline glow")
	tile_glow_templates[TILE_DOUBLE_SWORD] = _template_from_node("Templates/special block tile outline glow")
	tile_glow_templates[TILE_POTION] = _template_from_node("Templates/special block tile outline glow")
	tile_templates[TILE_RAINBOW] = _template_from_node("Templates/Rainbow tile")
	tile_templates[TILE_BOMB] = _template_from_node("Templates/ST special tile Bomb")
	tile_templates[TILE_DYNAMITE] = _template_from_scene_node(BLOCK_TYPE_TEMPLATE_SCENE, "Dynamite")
	tile_templates[TILE_ARROW] = _template_from_node("Templates/ST special tile BOW")
	tile_templates[TILE_TRIPLE_ARROW] = _template_from_node("Templates/ST special tile 12shot BOW")
	tile_templates[TILE_SWORD] = _template_from_node("Templates/ST special tile sword")
	tile_templates[TILE_DOUBLE_SWORD] = _template_from_node("Templates/ST special tile double sword")
	tile_templates[TILE_POTION] = _template_from_node("Templates/ST special tile Potion")
	tile_templates[TILE_POTION_ADVANCED] = _template_from_scene_node(BLOCK_TYPE_TEMPLATE_SCENE, "upgraded health bottle2/upgraded health bottle")

	special_selected_templates[TILE_BOMB] = _template_from_node("Templates/ST special tile Bomb selected")
	special_selected_templates[TILE_DYNAMITE] = _template_from_scene_node(BLOCK_TYPE_TEMPLATE_SCENE, "Dynamite activated")
	special_selected_templates[TILE_ARROW] = _template_from_node("Templates/ST special tile BOW selected")
	special_selected_templates[TILE_SWORD] = _template_from_node("Templates/ST special tile sword selected")
	special_selected_templates[TILE_DOUBLE_SWORD] = _template_from_node("Templates/ST special tile double sword Selected")
	special_selected_templates[TILE_POTION] = _template_from_node("Templates/ST special tile Potion selected")
	special_selected_templates[TILE_POTION_ADVANCED] = _template_from_scene_node(BLOCK_TYPE_TEMPLATE_SCENE, "upgraded health bottle2/upgraded health bottle highlighted")

	special_activated_templates[TILE_BOMB] = _template_from_node("Templates/ST special tile Bomb activated")
	special_activated_templates[TILE_DYNAMITE] = _template_from_scene_node(BLOCK_TYPE_TEMPLATE_SCENE, "Dynamite activated")
	special_activated_templates[TILE_ARROW] = _template_from_node("Templates/ST special tile BOW acivated")
	special_activated_templates[TILE_TRIPLE_ARROW] = _template_from_node("Templates/ST special tile 12shot BOWa acivated")
	special_activated_templates[TILE_SWORD] = _template_from_node("Templates/ST special tile sword activate")
	special_activated_templates[TILE_DOUBLE_SWORD] = _template_from_node("Templates/ST special tile double sword activated")
	special_activated_templates[TILE_POTION] = _template_from_node("Templates/ST special tile Potion activated")
	special_activated_templates[TILE_POTION_ADVANCED] = _template_from_scene_node(BLOCK_TYPE_TEMPLATE_SCENE, "upgraded health bottle2/upgraded health bottle  activated")

	for special_kind in [TILE_BOMB, TILE_DYNAMITE, TILE_ARROW, TILE_TRIPLE_ARROW, TILE_SWORD, TILE_DOUBLE_SWORD, TILE_POTION, TILE_POTION_ADVANCED]:
		if tile_templates.has(special_kind):
			tile_templates[special_kind] = _normalize_template_visual_size(tile_templates[special_kind], 64.0)
		if special_selected_templates.has(special_kind):
			special_selected_templates[special_kind] = _normalize_template_visual_size(special_selected_templates[special_kind], 66.0)
		if special_activated_templates.has(special_kind):
			special_activated_templates[special_kind] = _normalize_template_visual_size(special_activated_templates[special_kind], 68.0)

	_load_recovered_block_sprite_defs()
	var base_special_scale := Vector2(0.82, 0.82)
	var bomb_template = tile_templates.get(TILE_BOMB, {})
	if bomb_template is Dictionary and not (bomb_template as Dictionary).is_empty():
		base_special_scale = (bomb_template as Dictionary).get("scale", base_special_scale)
	tile_templates[TILE_IGNITE] = _template_from_recovered_block_sprite("block_ignition0.png", base_special_scale, 34.0)
	tile_templates[TILE_HAMMER] = _template_from_recovered_block_sprite("block_hammer.png", base_special_scale, 34.0)
	tile_templates[TILE_SKULL] = _template_from_recovered_block_sprite("block_skull.png", base_special_scale, 36.0)
	tile_templates[TILE_HOLY_WATER] = _template_from_recovered_block_sprite("block_holywater.png", base_special_scale, 42.0)
	tile_templates[TILE_PAINT] = _template_from_recovered_block_sprite("block_brush.png", base_special_scale, 38.0)
	tile_glow_templates[TILE_IGNITE] = _template_from_recovered_block_sprite("block_glow_ignition.png", base_special_scale, 34.0)
	tile_glow_templates[TILE_HAMMER] = _template_from_recovered_block_sprite("block_glow_hammer.png", base_special_scale, 38.0)
	tile_glow_templates[TILE_PAINT] = _template_from_recovered_block_sprite("block_glow_brush.png", base_special_scale, 38.0)
	special_selected_templates[TILE_IGNITE] = tile_glow_templates.get(TILE_IGNITE, {})
	special_selected_templates[TILE_HAMMER] = tile_glow_templates.get(TILE_HAMMER, {})
	special_selected_templates[TILE_PAINT] = tile_glow_templates.get(TILE_PAINT, {})
	special_activated_templates[TILE_IGNITE] = _template_from_recovered_block_sprite("block_ignition_actived.png", base_special_scale, 36.0)
	special_activated_templates[TILE_HAMMER] = tile_glow_templates.get(TILE_HAMMER, {})
	special_activated_templates[TILE_PAINT] = tile_glow_templates.get(TILE_PAINT, tile_templates.get(TILE_PAINT, {}))
	var authored_hammer_template := _template_from_scene_node(BLOCK_TYPE_TEMPLATE_SCENE, "Hammer block/hammer")
	var authored_hammer_selected_template := _template_from_scene_node(BLOCK_TYPE_TEMPLATE_SCENE, "Hammer block/hammer Selected")
	if not authored_hammer_template.is_empty():
		tile_templates[TILE_HAMMER] = authored_hammer_template
	if not authored_hammer_selected_template.is_empty():
		tile_glow_templates[TILE_HAMMER] = authored_hammer_selected_template
		special_selected_templates[TILE_HAMMER] = authored_hammer_selected_template
		special_activated_templates[TILE_HAMMER] = authored_hammer_selected_template


func _board_slot_local_position(slot_index: int) -> Vector2:
	if slot_index < 0 or slot_index >= board_slots.size():
		return Vector2.ZERO
	if tile_layer == null:
		return board_slots[slot_index]
	return tile_layer.to_local(board_slots[slot_index])


func _template_from_node(path: String) -> Dictionary:
	var sprite := get_node_or_null(path) as Sprite2D
	return _template_from_sprite(sprite)


func _template_from_scene_node(scene: PackedScene, path: String) -> Dictionary:
	if scene == null:
		return {}
	var root := scene.instantiate()
	if root == null:
		return {}
	var sprite := root.get_node_or_null(path) as Sprite2D
	var template := _template_from_sprite(sprite)
	root.free()
	return template


func _template_from_sprite(sprite: Sprite2D) -> Dictionary:
	if sprite == null:
		return {}
	return {
		"texture": sprite.texture,
		"scale": sprite.scale,
		"rotation": sprite.rotation,
		"offset": sprite.offset,
	}


func _template_has_texture(template: Dictionary) -> bool:
	if template.is_empty():
		return false
	return template.get("texture", null) is Texture2D


func _fallback_basic_tile_kind(slot_index: int = 0) -> String:
	if BASIC_TILE_KINDS.is_empty():
		return TILE_RED
	var safe_index := maxi(slot_index, 0)
	return BASIC_TILE_KINDS[safe_index % BASIC_TILE_KINDS.size()]


func _tile_template_for_kind(kind: String, slot_index: int = 0) -> Dictionary:
	var template_variant = tile_templates.get(kind, {})
	if template_variant is Dictionary:
		var template := template_variant as Dictionary
		if _template_has_texture(template):
			return template
	var fallback_variant = tile_templates.get(_fallback_basic_tile_kind(slot_index), {})
	if fallback_variant is Dictionary:
		var fallback_template := fallback_variant as Dictionary
		if _template_has_texture(fallback_template):
			return fallback_template
	return {}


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


func _load_recovered_block_sprite_defs() -> void:
	if not recovered_block_sprite_defs.is_empty():
		return
	if not _recovered_block_sprite_defs_cache.is_empty():
		recovered_block_sprite_defs = _recovered_block_sprite_defs_cache.duplicate(true)
		return
	if not FileAccess.file_exists(RECOVERED_BLOCK_ATLAS_JSON_PATH):
		return
	var file := FileAccess.open(RECOVERED_BLOCK_ATLAS_JSON_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if parsed is not Dictionary:
		return
	var sprite_entries = (parsed as Dictionary).get("sprites", [])
	if sprite_entries is not Array:
		return
	for entry_variant in sprite_entries:
		if entry_variant is not Dictionary:
			continue
		var entry := entry_variant as Dictionary
		var sprite_name := String(entry.get("sprite_name", ""))
		if sprite_name != "":
			recovered_block_sprite_defs[sprite_name] = entry
	_recovered_block_sprite_defs_cache = recovered_block_sprite_defs.duplicate(true)


func _load_og_special_block_registry() -> void:
	if og_special_block_registry_loaded:
		return
	og_special_block_registry_loaded = true
	og_special_block_registry_by_id.clear()
	if not FileAccess.file_exists(OG_SPECIAL_BLOCK_REGISTRY_PATH):
		return
	var file := FileAccess.open(OG_SPECIAL_BLOCK_REGISTRY_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if parsed is not Dictionary:
		return
	var blocks = (parsed as Dictionary).get("blocks", [])
	if blocks is not Array:
		return
	for block_variant in blocks:
		if block_variant is not Dictionary:
			continue
		var block := block_variant as Dictionary
		var registry_id := String(block.get("registry_id", ""))
		if registry_id != "":
			og_special_block_registry_by_id[registry_id] = block


func _registry_row_for_gimmick_type(type_id: int) -> Dictionary:
	var registry_id := String(GIMMICK_REGISTRY_ID_BY_TYPE.get(type_id, ""))
	if registry_id == "":
		return {}
	_load_og_special_block_registry()
	var row = og_special_block_registry_by_id.get(registry_id, {})
	if row is Dictionary:
		return row as Dictionary
	return {}


func _runtime_art_key_for_gimmick_type(type_id: int) -> String:
	var row := _registry_row_for_gimmick_type(type_id)
	if row.is_empty():
		return ""
	return String(row.get("art_key", ""))


func _template_from_runtime_gimmick_art_spec(raw_spec: Dictionary) -> Dictionary:
	var sprite_name := String(raw_spec.get("sprite", ""))
	var extra_offset = raw_spec.get("offset", Vector2.ZERO)
	var extra_offset_key := str(extra_offset)
	var target_size := float(raw_spec.get("target_size", GIMMICK_SPRITE_TARGET_SIZE))
	if sprite_name != "":
		var cache_key := "%s:%s:%s:%s" % [
			sprite_name,
			str(target_size),
			str(bool(raw_spec.get("source_offset", true))),
			extra_offset_key,
		]
		if gimmick_runtime_template_cache.has(cache_key):
			return (gimmick_runtime_template_cache[cache_key] as Dictionary).duplicate(true)
		_load_recovered_block_sprite_defs()
		var template := _template_from_recovered_block_sprite(sprite_name, Vector2.ONE, target_size)
		if template.is_empty():
			return {}
		if not bool(raw_spec.get("source_offset", true)):
			template["offset"] = Vector2.ZERO
		if extra_offset is Vector2:
			template["offset"] = (template.get("offset", Vector2.ZERO) as Vector2) + (extra_offset as Vector2)
		gimmick_runtime_template_cache[cache_key] = template.duplicate(true)
		return template
	var sheet = raw_spec.get("sheet", null) as Texture2D
	var region: Rect2 = raw_spec.get("region", Rect2())
	if sheet == null or region.size.x <= 0.0 or region.size.y <= 0.0:
		return {}
	var atlas_cache_key := "atlas:%s:%s:%s:%s:%s:%s" % [
		sheet.resource_path,
		str(region),
		str(target_size),
		str(float(raw_spec.get("scale", 1.0))),
		str(float(raw_spec.get("rotation", 0.0))),
		extra_offset_key,
	]
	if gimmick_runtime_template_cache.has(atlas_cache_key):
		return (gimmick_runtime_template_cache[atlas_cache_key] as Dictionary).duplicate(true)
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = region
	atlas.filter_clip = true
	var max_dim := maxf(region.size.x, region.size.y)
	var fitted_scale := 1.0
	if max_dim > 0.0:
		fitted_scale = target_size / max_dim
	var region_template := {
		"texture": atlas,
		"scale": Vector2.ONE * fitted_scale * float(raw_spec.get("scale", 1.0)),
		"rotation": float(raw_spec.get("rotation", 0.0)),
		"offset": raw_spec.get("offset", Vector2.ZERO),
	}
	gimmick_runtime_template_cache[atlas_cache_key] = region_template.duplicate(true)
	return region_template


func _runtime_gimmick_template_for_state(type_id: int, state: String) -> Dictionary:
	var art_key := _runtime_art_key_for_gimmick_type(type_id)
	if art_key == "" or not GIMMICK_RUNTIME_ART_BY_KEY.has(art_key):
		return {}
	var art_states := GIMMICK_RUNTIME_ART_BY_KEY[art_key] as Dictionary
	var raw_spec = art_states.get(state, art_states.get("idle", {}))
	if raw_spec is not Dictionary:
		return {}
	return _template_from_runtime_gimmick_art_spec(raw_spec as Dictionary)


func _gimmick_visual_state_for_tile(tile: Dictionary) -> String:
	var type_id := int(tile.get("gimmick_type", 0))
	if type_id == GIMMICK_LOCK:
		var hits_remaining := int(tile.get("gimmick_hits_remaining", _gimmick_default_hits(type_id)))
		if hits_remaining < LOCK_MAX_HITS:
			return "damaged"
	if type_id == GIMMICK_SHIFT:
		var slot_index := int(tile.get("slot_index", -1))
		if slot_index == active_shift_slot:
			return "selected"
	return "idle"


func _fallback_gimmick_template_for_type(type_id: int) -> Dictionary:
	var texture := _gimmick_texture_for_type(type_id)
	if texture == null:
		return {}
	var spec: Dictionary = GIMMICK_SPRITE_SPEC_BY_TYPE.get(type_id, {})
	var region: Rect2 = spec.get("region", Rect2())
	var max_dim := maxf(region.size.x, region.size.y)
	var base_scale := float(spec.get("scale", 1.0))
	var fitted_scale := 1.0
	if max_dim > 0.0:
		fitted_scale = GIMMICK_SPRITE_TARGET_SIZE / max_dim
	return {
		"texture": texture,
		"scale": Vector2.ONE * fitted_scale * base_scale,
		"rotation": 0.0,
		"offset": spec.get("offset", Vector2.ZERO),
	}


func _gimmick_visual_template_for_tile(tile: Dictionary) -> Dictionary:
	var type_id := int(tile.get("gimmick_type", 0))
	var runtime_template := _runtime_gimmick_template_for_state(type_id, _gimmick_visual_state_for_tile(tile))
	if not runtime_template.is_empty():
		return runtime_template
	return _fallback_gimmick_template_for_type(type_id)


func _recovered_block_sheet_for_name(source_name: String) -> Texture2D:
	if recovered_block_sheet_cache.has(source_name):
		return recovered_block_sheet_cache[source_name] as Texture2D
	var path := String(RECOVERED_BLOCK_SHEET_BY_NAME.get(source_name, ""))
	if path == "":
		return null
	var texture := load(path) as Texture2D
	if texture != null:
		recovered_block_sheet_cache[source_name] = texture
	return texture


func _template_from_recovered_block_sprite(sprite_name: String, base_scale: Vector2, target_size: float = SPECIAL_TILE_TARGET_SIZE, rotation: float = 0.0) -> Dictionary:
	var entry = recovered_block_sprite_defs.get(sprite_name, {})
	if entry.is_empty():
		return {}
	var rect_data = entry.get("rect", {})
	if rect_data is not Dictionary:
		return {}
	var rect_map := rect_data as Dictionary
	var sheet := _recovered_block_sheet_for_name(String(entry.get("source_texture", "")))
	if sheet == null:
		return {}
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(
		float(rect_map.get("x", 0)),
		float(rect_map.get("y", 0)),
		float(rect_map.get("w", 0)),
		float(rect_map.get("h", 0))
	)
	atlas.filter_clip = true
	var size := atlas.region.size
	if size.x <= 0.0 or size.y <= 0.0:
		return {}
	var fit_scale := target_size / maxf(size.x, size.y)
	var offset_map = entry.get("offset", {})
	var offset := Vector2.ZERO
	if offset_map is Dictionary:
		offset = Vector2(float(offset_map.get("x", 0)), float(offset_map.get("y", 0))) * fit_scale
	return {
		"texture": atlas,
		"scale": base_scale * fit_scale,
		"rotation": rotation,
		"offset": offset,
	}


func _cache_charge_orb_templates() -> void:
	charge_orb_templates_by_color.clear()
	if orb_light_template == null:
		return
	var fallback_children: Array[Sprite2D] = []
	for child in orb_light_template.get_children():
		var sprite := child as Sprite2D
		if sprite == null:
			continue
		fallback_children.append(sprite)
		var child_name := String(sprite.name).to_lower()
		if child_name.contains("red") or child_name.contains("warrior"):
			charge_orb_templates_by_color[TILE_RED] = sprite
		elif child_name.contains("blue") or child_name.contains("mage"):
			charge_orb_templates_by_color[TILE_BLUE] = sprite
		elif child_name.contains("green") or child_name.contains("archer"):
			charge_orb_templates_by_color[TILE_GREEN] = sprite
		elif child_name.contains("yellow") or child_name.contains("rogue") or child_name.contains("thief"):
			charge_orb_templates_by_color[TILE_YELLOW] = sprite
	if fallback_children.size() >= BASIC_TILE_KINDS.size():
		for index in BASIC_TILE_KINDS.size():
			var color: String = BASIC_TILE_KINDS[index]
			if not charge_orb_templates_by_color.has(color):
				charge_orb_templates_by_color[color] = fallback_children[index]


func _apply_template_to_sprite(sprite: Sprite2D, template: Dictionary) -> void:
	if sprite == null or not _template_has_texture(template):
		return
	sprite.texture = template["texture"]
	sprite.scale = template["scale"]
	sprite.rotation = template["rotation"]
	sprite.offset = template.get("offset", Vector2.ZERO)
	sprite.centered = true


func _build_board() -> void:
	slot_tiles.resize(board_slots.size())
	for slot_index in board_slots.size():
		var kind := _random_tile_kind()
		slot_tiles[slot_index] = _create_tile_state(kind, slot_index, true)
	_apply_stage_gimmicks_to_board()


func _create_tile_state(kind: String, slot_index: int, animate_from_top: bool, drop_duration: float = 0.28) -> Dictionary:
	var sprite := Sprite2D.new()
	var powered := kind == TILE_TRIPLE_ARROW or kind == TILE_DOUBLE_SWORD or kind == TILE_POTION_ADVANCED or kind == TILE_DYNAMITE
	var template: Dictionary = _tile_template_for_kind(_display_kind_for_tile({"kind": kind, "special_powered": powered}), slot_index)
	_apply_template_to_sprite(sprite, template)
	var slot_position := _board_slot_local_position(slot_index)
	sprite.position = slot_position
	sprite.z_index = 5
	if animate_from_top:
		sprite.position.y = slot_position.y - 450.0 - float(slot_to_row.get(slot_index, 0)) * 30.0
	tile_layer.add_child(sprite)

	var state := {
		"kind": kind,
		"sprite": sprite,
		"slot_index": slot_index,
		"armed": false,
		"source_color": "",
		"special_powered": powered,
		"special_timer": _default_special_timer_for_kind(kind),
		"special_label": null,
		"prepared_targets": [],
		"gimmick_type": 0,
		"gimmick_hits_remaining": 0,
		"gimmick_timer": 0,
		"gimmick_blocks_link": false,
		"gimmick_sprite": null,
		"gimmick_label": null,
	}

	if animate_from_top:
		var tween := create_tween()
		tween.set_trans(Tween.TRANS_BACK)
		tween.set_ease(Tween.EASE_OUT)
		tween.tween_property(sprite, "position", slot_position, drop_duration)
	_refresh_tile_special_timer_visual(state)

	return state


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


func _display_kind_for_tile(tile: Dictionary) -> String:
	if tile == null:
		return ""
	var kind: String = String(tile.get("kind", ""))
	if _safe_bool(tile.get("special_powered", false)):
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
	if tile == null:
		return false
	return _safe_bool(tile.get("special_powered", false))


func _set_tile_kind(tile: Dictionary, kind: String, powered: bool = false) -> void:
	if tile == null:
		return
	tile["kind"] = _base_special_kind(kind)
	tile["special_powered"] = powered
	tile["armed"] = false
	tile["source_color"] = ""
	tile["prepared_targets"] = []
	tile["special_timer"] = _default_special_timer_for_kind(kind)
	_refresh_tile_special_timer_visual(tile)
	_set_tile_visual_state(tile, false)


func _slot_for_spawn_entry(entry: Dictionary) -> int:
	if entry.has("slot_index"):
		return clampi(int(entry.get("slot_index", -1)), -1, slot_tiles.size() - 1)
	if entry.has("slot"):
		return clampi(int(entry.get("slot", 0)) - 1, -1, slot_tiles.size() - 1)
	if entry.has("row") and entry.has("col"):
		return _slot_for_stage_cell(int(entry.get("row", 0)), int(entry.get("col", 0)))
	return -1


func _target_slots_for_spawn_entry(entry: Dictionary, spawned_slots: Array[int]) -> Array[int]:
	var result: Array[int] = []
	var direct_slot := _slot_for_spawn_entry(entry)
	if direct_slot >= 0:
		result.append(direct_slot)
	var cells_variant: Variant = entry.get("cells", [])
	if cells_variant is Array:
		for cell_variant in cells_variant:
			if cell_variant is not Dictionary:
				continue
			var cell_slot := _slot_for_spawn_entry(cell_variant as Dictionary)
			if cell_slot >= 0 and not result.has(cell_slot):
				result.append(cell_slot)
	var count := maxi(int(entry.get("count", 1)), 1)
	if result.is_empty():
		var candidates: Array[int] = []
		var prefer_spawned := _safe_bool(entry.get("use_spawned_slot", false)) or _safe_bool(entry.get("prefer_spawned_slots", false)) or _safe_bool(entry.get("spawned_only", false))
		if prefer_spawned and not spawned_slots.is_empty():
			candidates = spawned_slots.duplicate()
		else:
			for slot_index in slot_tiles.size():
				candidates.append(slot_index)
		candidates.shuffle()
		for index in range(min(count, candidates.size())):
			result.append(candidates[index])
	return result


func _apply_tile_spawn_to_slot(slot_index: int, spec: Dictionary, animate_effect: bool = false) -> void:
	if slot_index < 0 or slot_index >= slot_tiles.size():
		return
	var kind := _spawnable_board_kind(spec.get("kind", ""))
	if kind == "":
		return
	var tile = slot_tiles[slot_index]
	if tile == null:
		slot_tiles[slot_index] = _create_tile_state(kind, slot_index, false, 0.0)
		tile = slot_tiles[slot_index]
	_set_tile_kind(tile, kind, _safe_bool(spec.get("powered", false)))
	if _safe_bool(spec.get("clear_gimmick", false)):
		_clear_tile_gimmick(tile)
	var gimmick_variant: Variant = spec.get("gimmick", {})
	if gimmick_variant is Dictionary and not (gimmick_variant as Dictionary).is_empty():
		_set_tile_gimmick(slot_index, gimmick_variant as Dictionary)
	if animate_effect:
		var label_text := String(spec.get("label", _display_kind_for_tile(tile))).to_upper()
		_create_floating_text(board_slots[slot_index] + Vector2(-26.0, -54.0), label_text, Color(0.86, 0.96, 1.0), 18, BATTLE_FONT, true, 92.0, 0.45)


func _apply_tile_spawn_entry(entry: Dictionary, spawned_slots: Array[int]) -> bool:
	var target_slots := _target_slots_for_spawn_entry(entry, spawned_slots)
	if target_slots.is_empty():
		return false
	for slot_index in target_slots:
		_apply_tile_spawn_to_slot(slot_index, entry, true)
	if String(entry.get("message", "")).strip_edges() != "":
		_flash_status(String(entry.get("message", "")))
	_refresh_tile_visuals()
	_refresh_embedded_preview_overlay()
	return true


func _apply_stage_tile_effect(entry: Dictionary) -> void:
	var entries: Array = []
	var tiles_variant: Variant = entry.get("tiles", entry.get("spawns", []))
	if tiles_variant is Array and not (tiles_variant as Array).is_empty():
		entries = _normalize_tile_spawn_entries(tiles_variant)
	elif entry.get("cells", []) is Array and not entry.has("kind"):
		entries = _normalize_tile_spawn_entries(entry.get("cells", []))
	else:
		var normalized_entry := _normalize_tile_spawn_spec(entry)
		if not normalized_entry.is_empty():
			entries.append(normalized_entry)
	for spec_variant in entries:
		if spec_variant is Dictionary:
			_apply_tile_spawn_entry(spec_variant as Dictionary, [])
	if String(entry.get("message", "")).strip_edges() != "":
		_flash_status(String(entry.get("message", "")))
	_refresh_tile_visuals()
	_refresh_embedded_preview_overlay()


func _next_refill_spawn_spec() -> Dictionary:
	var refill_variant: Variant = current_stage_board_hooks.get("refill_rules", {})
	if refill_variant is not Dictionary:
		return {}
	var refill_rules := refill_variant as Dictionary
	var sequence_variant: Variant = refill_rules.get("sequence", [])
	if sequence_variant is not Array or (sequence_variant as Array).is_empty():
		return {}
	var sequence := sequence_variant as Array
	var cursor := current_stage_refill_sequence_index
	if cursor >= sequence.size():
		if not _safe_bool(refill_rules.get("loop", true)):
			return {}
		cursor = cursor % sequence.size()
	current_stage_refill_sequence_index += 1
	if sequence[cursor] is Dictionary:
		return (sequence[cursor] as Dictionary).duplicate(true)
	return {}


func _build_authored_opening_board(animate_from_top: bool, fall_time: float) -> bool:
	var board_variant: Variant = current_stage_board_hooks.get("opening_board", {})
	if board_variant is not Dictionary or (board_variant as Dictionary).is_empty():
		return false
	var board_spec := board_variant as Dictionary
	var explicit_cells: Dictionary = {}
	for entry_variant in board_spec.get("cells", []):
		if entry_variant is not Dictionary:
			continue
		var entry := entry_variant as Dictionary
		var slot_index := _slot_for_spawn_entry(entry)
		if slot_index >= 0:
			explicit_cells[slot_index] = entry.duplicate(true)
	var fill_kind := _spawnable_board_kind(board_spec.get("fill_kind", ""))
	var fill_missing := _safe_bool(board_spec.get("fill_missing", true))
	for slot_index in board_slots.size():
		var authored_entry: Variant = explicit_cells.get(slot_index, {})
		var kind := fill_kind if fill_kind != "" else (_random_tile_kind() if fill_missing else _random_basic_kind())
		if authored_entry is Dictionary and not (authored_entry as Dictionary).is_empty():
			var authored_kind := _spawnable_board_kind((authored_entry as Dictionary).get("kind", kind))
			if authored_kind != "":
				kind = authored_kind
		slot_tiles[slot_index] = _create_tile_state(kind, slot_index, animate_from_top, fall_time)
	_apply_stage_gimmicks_to_board()
	for slot_key in explicit_cells.keys():
		var slot_index := int(slot_key)
		var authored_entry: Variant = explicit_cells.get(slot_key, {})
		if authored_entry is Dictionary:
			_apply_tile_spawn_to_slot(slot_index, authored_entry as Dictionary, false)
	current_stage_opening_board_consumed = true
	_refresh_tile_visuals()
	var allow_dead_board := _safe_bool(board_spec.get("allow_dead_board", false))
	var fallback_to_random := _safe_bool(board_spec.get("fallback_to_random", true))
	if not allow_dead_board and not _board_has_available_turn_action() and fallback_to_random:
		return false
	return true


func _random_basic_kind() -> String:
	return BASIC_TILE_KINDS[rng.randi_range(0, BASIC_TILE_KINDS.size() - 1)]


func _is_timed_special_kind(kind: String) -> bool:
	var base_kind := _base_special_kind(kind)
	return base_kind == TILE_SKULL or base_kind == TILE_HOLY_WATER


func _default_special_timer_for_kind(kind: String) -> int:
	match _base_special_kind(kind):
		TILE_SKULL, TILE_HOLY_WATER:
			return 3
		_:
			return 0


func _is_bottom_board_slot(slot_index: int) -> bool:
	var column_index := int(slot_to_column.get(slot_index, -1))
	if column_index < 0 or column_index >= columns.size():
		return false
	var column: Array = columns[column_index]
	if column.is_empty():
		return false
	return int(column[column.size() - 1]) == slot_index


func _ensure_tile_special_label(tile: Dictionary) -> Label:
	var label: Label = tile.get("special_label")
	if label != null and is_instance_valid(label):
		return label
	var sprite: Sprite2D = tile.get("sprite")
	if not is_instance_valid(sprite):
		return null
	label = Label.new()
	label.name = "SpecialLabel"
	label.position = Vector2(-24, -45)
	label.size = Vector2(48, 22)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", BATTLE_FONT)
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	sprite.add_child(label)
	tile["special_label"] = label
	return label


func _refresh_tile_special_timer_visual(tile: Dictionary) -> void:
	if tile == null:
		return
	var label: Label = tile.get("special_label")
	var kind := _base_special_kind(String(tile.get("kind", "")))
	if not _is_timed_special_kind(kind):
		if label != null and is_instance_valid(label):
			label.visible = false
		return
	label = _ensure_tile_special_label(tile)
	if label == null:
		return
	var timer := maxi(int(tile.get("special_timer", _default_special_timer_for_kind(kind))), 0)
	label.text = str(timer)
	label.visible = true
	if kind == TILE_HOLY_WATER:
		label.modulate = Color(0.84, 1.0, 0.96, 1.0) if timer > 1 else Color(1.0, 0.95, 0.7, 1.0)
	else:
		label.modulate = Color(1.0, 0.8, 0.78, 1.0) if timer > 1 else Color(1.0, 0.48, 0.4, 1.0)


func _special_heal_for_tile(tile: Dictionary) -> int:
	if tile == null:
		return 0
	var heal_ratio := POTION_HEAL_ADVANCED_RATIO if _is_advanced_special_tile(tile) else POTION_HEAL_NORMAL_RATIO
	return maxi(int(round(float(party_max_health) * heal_ratio)), 1)


func _spawnable_board_kind(kind_variant: Variant) -> String:
	var kind := _normalize_tile_kind_name(kind_variant)
	if kind == TILE_HAMMER or kind == TILE_DYNAMITE:
		return ""
	return kind


func _random_spawnable_board_kind(kind_variant: Variant) -> String:
	var kind := _spawnable_board_kind(kind_variant)
	if kind in [TILE_TRIPLE_ARROW, TILE_DOUBLE_SWORD, TILE_POTION_ADVANCED]:
		return ""
	return kind


func _special_spawn_weight(kind: String) -> int:
	match kind:
		TILE_POTION, TILE_BOMB:
			return 3
		TILE_ARROW, TILE_SWORD:
			return 2
		TILE_RAINBOW:
			return 1
		TILE_HAMMER, TILE_DYNAMITE, TILE_TRIPLE_ARROW, TILE_DOUBLE_SWORD, TILE_POTION_ADVANCED:
			return 0
		_:
			return 1


func _random_tile_kind() -> String:
	var pool: Array[String] = []
	for basic_kind in BASIC_TILE_KINDS:
		for _i in range(24):
			pool.append(basic_kind)
	if not current_stage_random_specials_enabled:
		return pool[rng.randi_range(0, pool.size() - 1)]

	var active_specials: Array[String] = current_stage_special_kinds.duplicate()
	if active_specials.is_empty():
		for fallback_kind in [TILE_POTION, TILE_BOMB, TILE_ARROW, TILE_SWORD, TILE_RAINBOW]:
			active_specials.append(fallback_kind)

	for special_kind_variant in active_specials:
		var special_kind := _random_spawnable_board_kind(special_kind_variant)
		if special_kind == "" or not SPECIAL_TILE_KINDS.has(special_kind):
			continue
		var weight := _special_spawn_weight(special_kind)
		if special_kind == TILE_BOMB:
			weight += bonus_bomb_spawn_count * 2
		elif special_kind in [TILE_POTION, TILE_ARROW, TILE_SWORD]:
			weight += bonus_special_spawn_count
		if weight <= 0:
			continue
		for _j in range(weight):
			pool.append(special_kind)

	return pool[rng.randi_range(0, pool.size() - 1)]


func _blocked_cell_to_gimmick(entry: Dictionary) -> Dictionary:
	var result := {
		"type": GIMMICK_LOCK,
		"num": 1,
		"cells": [],
	}
	var type_variant: Variant = entry.get("type", entry.get("gimmick_type", GIMMICK_LOCK))
	var type_value := GIMMICK_LOCK
	if type_variant is int or type_variant is float:
		type_value = int(type_variant)
	else:
		var label_lookup := String(type_variant).strip_edges().to_upper()
		for known_type in GIMMICK_LABEL_BY_TYPE.keys():
			if String(GIMMICK_LABEL_BY_TYPE.get(known_type, "")).to_upper() == label_lookup:
				type_value = int(known_type)
				break
	if not STAGE_GIMMICK_TYPES.has(type_value):
		type_value = GIMMICK_LOCK
	result["type"] = type_value
	result["num"] = maxi(int(entry.get("num", 1)), 1)
	if entry.has("hits"):
		result["hits"] = int(entry.get("hits", 1))
	if entry.has("timer_turns"):
		result["timer_turns"] = int(entry.get("timer_turns", 0))
	if entry.has("label"):
		result["label"] = entry.get("label")
	if entry.has("row") and entry.has("col"):
		result["cells"] = [{
			"row": int(entry.get("row", 1)),
			"col": int(entry.get("col", 1)),
		}]
	elif entry.get("cells", []) is Array:
		result["cells"] = (entry.get("cells", []) as Array).duplicate(true)
	return result


func _effective_stage_gimmicks() -> Array:
	var result: Array = []
	for gimmick_variant in current_stage_layout.get("gimmicks", []):
		if gimmick_variant is Dictionary:
			result.append((gimmick_variant as Dictionary).duplicate(true))
	for blocked_variant in current_stage_board_hooks.get("blocked_cells", []):
		if blocked_variant is Dictionary:
			result.append(_blocked_cell_to_gimmick(blocked_variant as Dictionary))
	return result


func _apply_stage_gimmicks_to_board() -> void:
	for gimmick in _effective_stage_gimmicks():
		if gimmick is not Dictionary:
			continue
		var gimmick_data := gimmick as Dictionary
		var num := maxi(int(gimmick_data.get("num", 0)), 0)
		if num <= 0:
			continue
		var selected_slots: Array[int] = []
		for cell in gimmick_data.get("cells", []):
			if cell is not Dictionary:
				continue
			var slot_index := _slot_for_stage_cell(int(cell.get("row", 0)), int(cell.get("col", 0)))
			if slot_index == -1 or selected_slots.has(slot_index):
				continue
			selected_slots.append(slot_index)
			if selected_slots.size() >= num:
				break
		if selected_slots.size() < num:
			for slot_index in _random_available_gimmick_slots(num - selected_slots.size()):
				if not selected_slots.has(slot_index):
					selected_slots.append(slot_index)
		for slot_index in selected_slots:
			_set_tile_gimmick(slot_index, gimmick_data)


func _apply_refill_stage_gimmicks(spawned_slots: Array[int]) -> void:
	if current_stage_refill_injection.is_empty():
		return
	var interval := maxi(int(current_stage_refill_injection.get("interval", 0)), 0)
	if interval <= 0:
		return
	current_stage_refill_counter += 1
	if current_stage_refill_counter < interval:
		return
	current_stage_refill_counter = 0
	var count := maxi(int(current_stage_refill_injection.get("count", 1)), 1)
	var candidates: Array[int] = []
	for slot_index in spawned_slots:
		if slot_index >= 0 and slot_index < slot_tiles.size():
			var tile = slot_tiles[slot_index]
			if tile != null and int(tile.get("gimmick_type", 0)) == 0:
				candidates.append(int(slot_index))
	if candidates.is_empty():
		candidates = _random_available_gimmick_slots(count)
	for index in range(min(count, candidates.size())):
		_set_tile_gimmick(candidates[index], current_stage_refill_injection)


func _clear_all_stage_gimmicks() -> void:
	for tile in slot_tiles:
		if tile == null:
			continue
		_clear_tile_gimmick(tile)


func _slot_for_stage_cell(row: int, col: int) -> int:
	var target_row := maxi(row - 1, 0)
	var target_col := maxi(col - 1, 0)
	for slot_index in slot_tiles.size():
		if int(slot_to_row.get(slot_index, -1)) == target_row and int(slot_to_column.get(slot_index, -1)) == target_col:
			return slot_index
	return -1


func _random_available_gimmick_slots(count: int) -> Array[int]:
	var candidates: Array[int] = []
	for slot_index in slot_tiles.size():
		var tile = slot_tiles[slot_index]
		if tile == null:
			continue
		if int(tile.get("gimmick_type", 0)) != 0:
			continue
		candidates.append(slot_index)
	candidates.shuffle()
	var result: Array[int] = []
	for index in range(min(count, candidates.size())):
		result.append(candidates[index])
	return result


func _set_tile_gimmick(slot_index: int, gimmick_data: Dictionary) -> void:
	if slot_index < 0 or slot_index >= slot_tiles.size():
		return
	var tile = slot_tiles[slot_index]
	if tile == null:
		return
	var type_id := int(gimmick_data.get("type", 0))
	if not STAGE_GIMMICK_TYPES.has(type_id):
		return
	tile["gimmick_type"] = type_id
	var hits_remaining := maxi(int(gimmick_data.get("hits", _gimmick_default_hits(type_id))), 1)
	if type_id == GIMMICK_LOCK:
		hits_remaining = clampi(hits_remaining, 1, LOCK_MAX_HITS)
	tile["gimmick_hits_remaining"] = hits_remaining
	tile["gimmick_timer"] = maxi(int(gimmick_data.get("timer_turns", _gimmick_default_timer(type_id))), 0)
	tile["gimmick_blocks_link"] = _gimmick_is_blocking(type_id)
	_refresh_tile_gimmick_visual(tile)


func _clear_tile_gimmick(tile: Dictionary) -> void:
	if tile == null:
		return
	if int(tile.get("slot_index", -1)) == active_shift_slot:
		_cancel_shift_selection()
	tile["gimmick_type"] = 0
	tile["gimmick_hits_remaining"] = 0
	tile["gimmick_timer"] = 0
	tile["gimmick_blocks_link"] = false
	var gimmick_sprite: Sprite2D = tile.get("gimmick_sprite")
	if gimmick_sprite != null and is_instance_valid(gimmick_sprite):
		gimmick_sprite.queue_free()
	tile["gimmick_sprite"] = null
	var label: Label = tile.get("gimmick_label")
	if label != null and is_instance_valid(label):
		label.queue_free()
	tile["gimmick_label"] = null


func _gimmick_default_hits(type_id: int) -> int:
	match type_id:
		GIMMICK_LOCK:
			return LOCK_MAX_HITS
		GIMMICK_BONE:
			return 2
		GIMMICK_DOOR:
			return 3
		_:
			return 1


func _gimmick_default_timer(type_id: int) -> int:
	match type_id:
		GIMMICK_ICE:
			return 2
		GIMMICK_EYE:
			return 2
		_:
			return 0


func _gimmick_is_blocking(type_id: int) -> bool:
	return type_id == GIMMICK_LOCK or type_id == GIMMICK_IVY or type_id == GIMMICK_ICE or type_id == GIMMICK_EYE or type_id == GIMMICK_BONE or type_id == GIMMICK_DOOR


func _gimmick_texture_for_type(type_id: int) -> Texture2D:
	if gimmick_texture_cache.has(type_id):
		return gimmick_texture_cache[type_id] as Texture2D
	var spec: Dictionary = GIMMICK_SPRITE_SPEC_BY_TYPE.get(type_id, {})
	if spec.is_empty():
		return null
	var sheet: Texture2D = spec.get("sheet")
	var region: Rect2 = spec.get("region", Rect2())
	if sheet == null or region.size.x <= 0.0 or region.size.y <= 0.0:
		return null
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = region
	atlas.filter_clip = true
	gimmick_texture_cache[type_id] = atlas
	return atlas


func _ensure_tile_gimmick_sprite(tile: Dictionary) -> Sprite2D:
	var gimmick_sprite: Sprite2D = tile.get("gimmick_sprite")
	if gimmick_sprite != null and is_instance_valid(gimmick_sprite):
		return gimmick_sprite
	var sprite: Sprite2D = tile.get("sprite")
	if not is_instance_valid(sprite):
		return null
	gimmick_sprite = Sprite2D.new()
	gimmick_sprite.name = "GimmickSprite"
	gimmick_sprite.centered = true
	gimmick_sprite.z_index = 3
	sprite.add_child(gimmick_sprite)
	tile["gimmick_sprite"] = gimmick_sprite
	return gimmick_sprite


func _ensure_tile_gimmick_label(tile: Dictionary) -> Label:
	var label: Label = tile.get("gimmick_label")
	if label != null and is_instance_valid(label):
		return label
	var sprite: Sprite2D = tile.get("sprite")
	if not is_instance_valid(sprite):
		return null
	label = Label.new()
	label.name = "GimmickLabel"
	label.position = Vector2(-28, -46)
	label.size = Vector2(56, 22)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", BATTLE_FONT)
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	sprite.add_child(label)
	tile["gimmick_label"] = label
	return label


func _refresh_tile_gimmick_visual(tile: Dictionary) -> void:
	if tile == null:
		return
	var type_id := int(tile.get("gimmick_type", 0))
	var gimmick_sprite: Sprite2D = tile.get("gimmick_sprite")
	var label: Label = tile.get("gimmick_label")
	if type_id == 0:
		if gimmick_sprite != null and is_instance_valid(gimmick_sprite):
			gimmick_sprite.visible = false
		if label != null and is_instance_valid(label):
			label.visible = false
		return
	var template := _gimmick_visual_template_for_tile(tile)
	var texture = template.get("texture", null) as Texture2D
	var has_sprite := texture != null
	if has_sprite:
		gimmick_sprite = _ensure_tile_gimmick_sprite(tile)
		if gimmick_sprite != null:
			gimmick_sprite.texture = texture
			gimmick_sprite.position = template.get("offset", Vector2.ZERO)
			gimmick_sprite.scale = template.get("scale", Vector2.ONE)
			gimmick_sprite.rotation = float(template.get("rotation", 0.0))
			gimmick_sprite.modulate = Color.WHITE
			gimmick_sprite.visible = true
	elif gimmick_sprite != null and is_instance_valid(gimmick_sprite):
		gimmick_sprite.visible = false
	label = _ensure_tile_gimmick_label(tile)
	if label == null:
		return
	if type_id == GIMMICK_LOCK and has_sprite:
		label.position = Vector2(-18, -48)
		label.size = Vector2(36, 26)
		label.add_theme_font_size_override("font_size", 16)
		label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55))
	else:
		label.position = Vector2(-28, -46)
		label.size = Vector2(56, 22)
		label.add_theme_font_size_override("font_size", 12)
		label.add_theme_color_override("font_color", Color.WHITE)
	var timer := int(tile.get("gimmick_timer", 0))
	var hits_remaining := int(tile.get("gimmick_hits_remaining", 0))
	var badge_parts: Array[String] = []
	if timer > 0:
		badge_parts.append(str(timer))
	if type_id == GIMMICK_LOCK and hits_remaining > 0:
		badge_parts.append(str(hits_remaining))
	elif _gimmick_is_blocking(type_id) and hits_remaining > 1:
		badge_parts.append("x%d" % hits_remaining)
	var label_text := " ".join(badge_parts)
	if not has_sprite:
		var fallback_label := String(GIMMICK_LABEL_BY_TYPE.get(type_id, ""))
		label_text = fallback_label if label_text == "" else "%s %s" % [fallback_label, label_text]
	label.text = label_text
	label.visible = label_text != ""
	label.modulate = Color.WHITE if has_sprite else GIMMICK_TINT_BY_TYPE.get(type_id, Color.WHITE)


func _tile_has_blocking_gimmick(tile: Dictionary) -> bool:
	return tile != null and _safe_bool(tile.get("gimmick_blocks_link", false))


func _tile_uses_manual_selection(tile: Dictionary) -> bool:
	return tile != null and int(tile.get("gimmick_type", 0)) == GIMMICK_SHIFT


func _gimmick_hit_slots_for_destroyed(destroy_slots: Array[int]) -> Array[int]:
	var result: Array[int] = []
	for destroyed_slot in destroy_slots:
		if destroyed_slot < 0 or destroyed_slot >= slot_tiles.size():
			continue
		for neighbor in _adjacent_slots(destroyed_slot):
			if result.has(neighbor):
				continue
			var tile = slot_tiles[neighbor]
			if tile == null or not _tile_has_blocking_gimmick(tile):
				continue
			result.append(neighbor)
	return result


func _apply_gimmick_hits(hit_slots: Array[int]) -> void:
	for slot_index in hit_slots:
		if slot_index < 0 or slot_index >= slot_tiles.size():
			continue
		var tile = slot_tiles[slot_index]
		if tile == null or not _tile_has_blocking_gimmick(tile):
			continue
		tile["gimmick_hits_remaining"] = maxi(int(tile.get("gimmick_hits_remaining", 1)) - 1, 0)
		if int(tile.get("gimmick_hits_remaining", 0)) <= 0:
			var type_id := int(tile.get("gimmick_type", 0))
			var sprite: Sprite2D = tile.get("sprite")
			if is_instance_valid(sprite):
				_create_floating_text(sprite.global_position + Vector2(-16, -26), "BREAK", Color(1.0, 0.92, 0.55), 24, BATTLE_FONT, true, 150.0, 0.6)
			match type_id:
				GIMMICK_IVY:
					_play_sound(SOUND_IVY_REMOVE, -8.0)
				GIMMICK_BONE:
					_play_sound(SOUND_BONE_REMOVE, -8.0)
			_clear_tile_gimmick(tile)
		else:
			_refresh_tile_gimmick_visual(tile)


func _gimmick_modifiers_for_destroyed_slots(destroy_slots: Array[int]) -> Dictionary:
	var damage_multiplier := 1.0
	for slot_index in destroy_slots:
		if slot_index < 0 or slot_index >= slot_tiles.size():
			continue
		var tile = slot_tiles[slot_index]
		if tile == null:
			continue
		match int(tile.get("gimmick_type", 0)):
			GIMMICK_DOUBLE_DAMAGE:
				damage_multiplier *= 2.0
	return {
		"damage_multiplier": damage_multiplier,
		"combo_bonus": 0,
	}


func _advance_stage_gimmicks() -> void:
	var spread_slots: Array[int] = []
	var eye_blink_slots: Array[int] = []
	var pipe_slots: Array[int] = []
	for slot_index in slot_tiles.size():
		var tile = slot_tiles[slot_index]
		if tile == null:
			continue
		var type_id := int(tile.get("gimmick_type", 0))
		if type_id == 0:
			continue
		match type_id:
			GIMMICK_IVY:
				spread_slots.append(slot_index)
			GIMMICK_ICE:
				var next_timer := maxi(int(tile.get("gimmick_timer", _gimmick_default_timer(type_id))) - 1, 0)
				tile["gimmick_timer"] = next_timer
				if next_timer <= 0:
					_clear_tile_gimmick(tile)
				else:
					_refresh_tile_gimmick_visual(tile)
			GIMMICK_EYE:
				var next_eye_timer := maxi(int(tile.get("gimmick_timer", _gimmick_default_timer(type_id))) - 1, 0)
				tile["gimmick_timer"] = next_eye_timer
				if next_eye_timer <= 0:
					eye_blink_slots.append(slot_index)
				_refresh_tile_gimmick_visual(tile)
			GIMMICK_PIPE:
				pipe_slots.append(slot_index)

	for slot_index in spread_slots:
		_spread_ivy_from_slot(slot_index)
	if not eye_blink_slots.is_empty():
		_blink_eye_slots(eye_blink_slots)
	if not pipe_slots.is_empty():
		_activate_pipe_slots(pipe_slots)
	_update_hud()


func _advance_timed_special_tiles() -> void:
	var removed_slots: Array[int] = []
	var holy_water_triggers := 0
	var skull_expirations := 0
	var safe_skulls := 0
	var stale_holy_water := 0
	for slot_index in slot_tiles.size():
		var tile = slot_tiles[slot_index]
		if tile == null:
			continue
		var kind := _base_special_kind(String(tile.get("kind", "")))
		if not _is_timed_special_kind(kind):
			continue
		if _is_bottom_board_slot(slot_index):
			removed_slots.append(slot_index)
			if kind == TILE_HOLY_WATER:
				holy_water_triggers += 1
			else:
				safe_skulls += 1
			continue
		var next_timer := maxi(int(tile.get("special_timer", _default_special_timer_for_kind(kind))) - 1, 0)
		tile["special_timer"] = next_timer
		_refresh_tile_special_timer_visual(tile)
		if next_timer > 0:
			continue
		removed_slots.append(slot_index)
		if kind == TILE_SKULL:
			skull_expirations += 1
		else:
			stale_holy_water += 1

	if removed_slots.is_empty():
		return

	for slot_index in removed_slots:
		var tile = slot_tiles[slot_index]
		if tile == null:
			continue
		var sprite: Sprite2D = tile.get("sprite")
		if not is_instance_valid(sprite):
			continue
		var label_text := ""
		var base_kind := _base_special_kind(String(tile.get("kind", "")))
		if base_kind == TILE_HOLY_WATER and holy_water_triggers > 0 and _is_bottom_board_slot(slot_index):
			label_text = "HOLY"
		elif base_kind == TILE_SKULL and _is_bottom_board_slot(slot_index):
			label_text = "SAFE"
		elif base_kind == TILE_SKULL:
			label_text = "BOOM"
		else:
			label_text = "MISS"
		_create_floating_text(sprite.global_position + Vector2(-24.0, -48.0), label_text, Color(1.0, 0.95, 0.72), 18, BATTLE_FONT, true, 68.0, 0.42)

	await _animate_timed_special_resolution(removed_slots)
	_remove_tiles(removed_slots)

	if holy_water_triggers > 0:
		_play_sound(SOUND_HOLY_WATER, -6.0)
		await _damage_enemy_party_by_ratio(HOLY_WATER_DAMAGE_RATIO * float(holy_water_triggers), "Holy water blasts the enemy party.")
		if battle_state == BattleState.VICTORY or battle_state == BattleState.STAGE_TRANSITION:
			return
	if skull_expirations > 0:
		_play_sound(SOUND_TIME_BOMB, -5.0)
		await _damage_party_by_ratio(SKULL_DAMAGE_RATIO * float(skull_expirations), "Skull blocks explode.")
		if battle_state == BattleState.DEFEAT:
			return
	if safe_skulls > 0 and holy_water_triggers <= 0 and skull_expirations <= 0:
		_flash_status("Timed blocks fall away.")
	elif stale_holy_water > 0 and holy_water_triggers <= 0:
		_flash_status("Holy water fades out.")

	if battle_state != BattleState.DEFEAT and battle_state != BattleState.VICTORY and battle_state != BattleState.STAGE_TRANSITION:
		await _collapse_and_refill_board()
		_refresh_tile_visuals()
	_update_hud()


func _animate_timed_special_resolution(removed_slots: Array[int]) -> void:
	for slot_index in removed_slots:
		if slot_index < 0 or slot_index >= slot_tiles.size():
			continue
		var tile = slot_tiles[slot_index]
		if tile == null:
			continue
		var sprite: Sprite2D = tile.get("sprite")
		if not is_instance_valid(sprite):
			continue
		var tween := create_tween()
		tween.parallel().tween_property(sprite, "scale", sprite.scale * 1.12, 0.12)
		tween.parallel().tween_property(sprite, "modulate:a", 0.0, 0.14)
	await get_tree().create_timer(0.16).timeout


func _spread_ivy_from_slot(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= slot_tiles.size():
		return
	var candidates: Array[int] = []
	for neighbor in _adjacent_slots(slot_index):
		var tile = slot_tiles[neighbor]
		if tile == null or int(tile.get("gimmick_type", 0)) != 0:
			continue
		candidates.append(neighbor)
	if candidates.is_empty():
		return
	candidates.shuffle()
	_set_tile_gimmick(candidates[0], {"type": GIMMICK_IVY, "label": "Ivy spread"})
	_play_sound(SOUND_IVY_ON, -9.0)


func _blink_eye_slots(blink_slots: Array[int]) -> void:
	var changed_any := false
	for slot_index in blink_slots:
		if slot_index < 0 or slot_index >= slot_tiles.size():
			continue
		var tile = slot_tiles[slot_index]
		if tile == null or int(tile.get("gimmick_type", 0)) != GIMMICK_EYE:
			continue
		_set_tile_kind(tile, _random_basic_kind(), false)
		_clear_tile_gimmick(tile)
		var sprite: Sprite2D = tile.get("sprite")
		if is_instance_valid(sprite):
			sprite.scale *= 1.08
			var tween := create_tween()
			tween.parallel().tween_property(sprite, "scale", sprite.scale / 1.08, 0.16)
			tween.parallel().tween_property(sprite, "modulate", Color(1.35, 1.15, 1.15), 0.08)
			tween.tween_property(sprite, "modulate", Color.WHITE, 0.08)
		changed_any = true
	if changed_any:
		_play_sound(SOUND_EYE_BLINK, -7.0)
		_flash_status("Eye blocks blink and reroll.")
		_refresh_tile_visuals()


func _pipe_conversion_for_tile(tile: Dictionary) -> Dictionary:
	if tile == null:
		return {}
	match _base_special_kind(String(tile.get("kind", ""))):
		TILE_RED:
			return {"kind": TILE_SWORD, "powered": false}
		TILE_BLUE:
			return {"kind": TILE_POTION, "powered": false}
		TILE_GREEN:
			return {"kind": TILE_ARROW, "powered": false}
		TILE_YELLOW:
			return {"kind": TILE_BOMB, "powered": false}
		TILE_SWORD:
			return {"kind": TILE_RED, "powered": false}
		TILE_POTION:
			return {"kind": TILE_BLUE, "powered": false}
		TILE_ARROW:
			return {"kind": TILE_GREEN, "powered": false}
		TILE_BOMB:
			return {"kind": TILE_YELLOW, "powered": false}
		_:
			return {}


func _activate_pipe_slots(pipe_slots: Array[int]) -> void:
	var changed_slots: Array[int] = []
	for slot_index in pipe_slots:
		if slot_index < 0 or slot_index >= slot_tiles.size():
			continue
		var tile = slot_tiles[slot_index]
		if tile == null or int(tile.get("gimmick_type", 0)) != GIMMICK_PIPE:
			continue
		var conversion := _pipe_conversion_for_tile(tile)
		if conversion.is_empty():
			continue
		_set_tile_kind(tile, String(conversion.get("kind", "")), _safe_bool(conversion.get("powered", false)))
		changed_slots.append(slot_index)
		var sprite: Sprite2D = tile.get("sprite")
		if is_instance_valid(sprite):
			var tween := create_tween()
			tween.parallel().tween_property(sprite, "modulate", Color(0.75, 1.45, 1.35), 0.1)
			tween.tween_property(sprite, "modulate", _base_tile_modulate(tile), 0.12)
	if not changed_slots.is_empty():
		_play_sound(SOUND_PIPE_TRANCE, -8.0)
		_flash_status("Pipe trance shifts the board.")
		_refresh_tile_visuals()


func _move_gimmick_to_adjacent_slot(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= slot_tiles.size():
		return
	var source_tile = slot_tiles[slot_index]
	if source_tile == null:
		return
	var type_id := int(source_tile.get("gimmick_type", 0))
	if type_id == 0:
		return
	var move_candidates: Array[int] = []
	for neighbor in _adjacent_slots(slot_index):
		var tile = slot_tiles[neighbor]
		if tile == null or int(tile.get("gimmick_type", 0)) != 0:
			continue
		move_candidates.append(neighbor)
	if move_candidates.is_empty():
		return
	move_candidates.shuffle()
	var target_slot := move_candidates[0]
	var target_tile = slot_tiles[target_slot]
	if target_tile == null:
		return
	var transfer := {
		"type": type_id,
		"label": String(GIMMICK_LABEL_BY_TYPE.get(type_id, "")),
		"hits": int(source_tile.get("gimmick_hits_remaining", _gimmick_default_hits(type_id))),
		"timer_turns": int(source_tile.get("gimmick_timer", _gimmick_default_timer(type_id))),
	}
	_clear_tile_gimmick(source_tile)
	_set_tile_gimmick(target_slot, transfer)


func _unhandled_input(event: InputEvent) -> void:
	if battle_menu_open:
		get_viewport().set_input_as_handled()
		return
	if _handle_test_tool_input(event):
		get_viewport().set_input_as_handled()
		return
	if _debug_tools_enabled() and not _use_direct_mobile_touch() and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and _debug_win_button_hit(event.position):
		_debug_toggle_combat_debug_panel()
		get_viewport().set_input_as_handled()
		return
	if _debug_tools_enabled() and event is InputEventScreenTouch and event.index == 0 and event.pressed and _debug_win_button_hit(event.position):
		_debug_toggle_combat_debug_panel()
		get_viewport().set_input_as_handled()
		return

	if _board_input_temporarily_locked():
		get_viewport().set_input_as_handled()
		return
	if battle_state != BattleState.PLAYER_INPUT:
		return
	if pvp_duel_enabled and pvp_duel_turn_transition_active:
		get_viewport().set_input_as_handled()
		return

	if not _use_direct_mobile_touch() and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		await _handle_player_pointer_button(event.position, event.pressed)
		return

	if event is InputEventScreenTouch and event.index == 0:
		await _handle_player_pointer_button(event.position, event.pressed)
		return

	if not _use_direct_mobile_touch() and event is InputEventMouseMotion and is_dragging:
		_extend_link(event.position)
		return

	if event is InputEventScreenDrag and event.index == 0 and is_dragging:
		_extend_link(event.position)


func _handle_test_tool_input(event: InputEvent) -> bool:
	if runtime_stage_command_in_progress:
		return false
	if event is not InputEventKey:
		return false
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return false
	var keycode := key_event.keycode if key_event.keycode != 0 else key_event.physical_keycode
	if _mission_forge_test_tool_enabled("allow_restart_wave", ["restart_current_wave", "restart_wave"]) and keycode == TEST_TOOL_RESTART_KEY:
		call_deferred("mission_forge_restart_current_wave")
		return true
	if _mission_forge_test_tool_enabled("allow_skip_to_boss", ["skip_to_boss"]) and keycode == TEST_TOOL_SKIP_BOSS_KEY:
		call_deferred("mission_forge_skip_to_boss")
		return true
	if _mission_forge_test_tool_enabled("allow_play_current_wave", ["play_current_wave"]) and keycode == TEST_TOOL_PLAY_CURRENT_KEY:
		call_deferred("mission_forge_play_current_wave")
		return true
	if _mission_forge_test_tool_enabled("allow_play_from_current_wave", ["play_from_current_wave"]) and keycode == TEST_TOOL_PLAY_FROM_CONFIG_KEY:
		call_deferred("mission_forge_play_from_current_wave")
		return true
	if (_mission_forge_runtime_enabled() or _safe_bool(current_stage_test_tools.get("fixed_seed_replay", false))) and keycode == TEST_TOOL_FIXED_SEED_REPLAY_KEY:
		call_deferred("mission_forge_fixed_seed_replay")
		return true
	return false


func _run_runtime_stage_command(stage_index: int, board_message: String, restore_pre_effect_snapshot: bool = false, override_seed: int = 0, force_fixed_seed_replay: bool = false) -> void:
	if runtime_stage_command_in_progress:
		return
	runtime_stage_command_in_progress = true
	battle_state = BattleState.RESOLVING
	_clear_link()
	var resolved_stage := clampi(stage_index, 0, max(battle_stages.size() - 1, 0))
	var restore_snapshot := current_stage_pre_effect_snapshot.duplicate(true) if restore_pre_effect_snapshot and resolved_stage == current_stage_index else {}
	_load_stage(resolved_stage, false)
	if force_fixed_seed_replay:
		current_stage_test_tools["fixed_seed_replay"] = true
		if override_seed != 0:
			current_stage_test_tools["seed"] = override_seed
		current_stage_seed = _resolved_stage_seed(resolved_stage)
	if not restore_snapshot.is_empty():
		_restore_stage_snapshot(restore_snapshot)
	await _run_stage_start_sequence(true, board_message)
	if battle_state != BattleState.VICTORY and battle_state != BattleState.DEFEAT:
		_begin_player_turn()
	runtime_stage_command_in_progress = false


func mission_forge_restart_current_wave() -> void:
	_run_runtime_stage_command(current_stage_index, "Wave restarted.", true)


func mission_forge_play_current_wave() -> void:
	_run_runtime_stage_command(current_stage_index, "Wave loaded.", true)


func mission_forge_play_from_current_wave(stage_index: int = -1) -> void:
	var target_stage := _initial_stage_index() if stage_index < 0 else stage_index
	_run_runtime_stage_command(target_stage, "Wave loaded.", target_stage == current_stage_index)


func mission_forge_skip_to_boss() -> void:
	if boss_stage_index < 0:
		return
	_run_runtime_stage_command(boss_stage_index, "Boss stage loaded.", false)


func mission_forge_fixed_seed_replay(seed_value: int = 0, stage_index: int = -1) -> void:
	var target_stage := current_stage_index if stage_index < 0 else stage_index
	var replay_seed := seed_value
	if replay_seed == 0:
		replay_seed = int(current_stage_test_tools.get("seed", configured_battle_seed))
	_run_runtime_stage_command(target_stage, "Fixed-seed replay.", target_stage == current_stage_index, replay_seed, true)


func _restart_current_stage() -> void:
	mission_forge_restart_current_wave()


func _jump_to_boss_stage() -> void:
	if boss_stage_index < 0:
		return
	mission_forge_skip_to_boss()


func _merge_stage_layout_patch(target: Dictionary, patch: Dictionary) -> Dictionary:
	var merged := target.duplicate(true)
	for key in patch.keys():
		var value: Variant = patch.get(key)
		if value is Dictionary and merged.get(key, {}) is Dictionary:
			merged[key] = _merge_stage_layout_patch(merged.get(key, {}) as Dictionary, value as Dictionary)
		else:
			merged[key] = value
	return merged


func _apply_live_enemy_hot_apply(enemy_index: int) -> void:
	if enemy_index < 0 or enemy_index >= enemies.size():
		return
	if current_stage_index < 0 or current_stage_index >= battle_stages.size():
		return
	var stage_data_variant: Variant = battle_stages[current_stage_index]
	if stage_data_variant is not Array:
		return
	var stage_data := stage_data_variant as Array
	if enemy_index >= stage_data.size() or stage_data[enemy_index] is not Dictionary:
		return
	var source := (stage_data[enemy_index] as Dictionary).duplicate(true)
	var live_enemy := enemies[enemy_index].duplicate(true)
	var previous_max := maxi(int(live_enemy.get("max_health", source.get("max_health", 1))), 1)
	var new_max := maxi(int(source.get("max_health", previous_max)), 1)
	var current_health := clampi(int(live_enemy.get("health", new_max)), 0, previous_max)
	var scaled_health := clampi(int(round(float(current_health) / float(previous_max) * float(new_max))), 0, new_max) if previous_max > 0 else new_max
	source["health"] = scaled_health
	source["alive"] = _safe_bool(live_enemy.get("alive", true)) and scaled_health > 0
	var timer_reset := maxi(int(source.get("timer_reset", source.get("timer", 1))), 1)
	source["timer_reset"] = timer_reset
	source["timer"] = clampi(int(live_enemy.get("timer", timer_reset)), 1, timer_reset)
	enemies[enemy_index] = source
	_apply_enemy_visual(enemy_index, source)
	_position_enemy_labels(enemy_index)
	_update_hud()


func _apply_hot_apply_enemy_update_to_stage(stage_index: int, update: Dictionary) -> Dictionary:
	var result := {"applied": false, "lane_changed": false, "enemy_index": -1}
	if stage_index < 0 or stage_index >= battle_stages.size():
		return result
	var stage_variant: Variant = battle_stages[stage_index]
	if stage_variant is not Array:
		return result
	var stage_data := (stage_variant as Array).duplicate(true)
	var enemy_index := int(update.get("enemy_index", -1))
	if enemy_index < 0 or enemy_index >= stage_data.size() or stage_data[enemy_index] is not Dictionary:
		return result
	var enemy_data := (stage_data[enemy_index] as Dictionary).duplicate(true)
	var old_slot := _enemy_slot_index_from_data(enemy_data, stage_data.size())
	for field in _hot_apply_allowed_enemy_fields():
		if update.has(field):
			enemy_data[field] = update.get(field)
	var new_slot := _enemy_slot_index_from_data(enemy_data, stage_data.size())
	stage_data[enemy_index] = enemy_data
	battle_stages[stage_index] = stage_data
	result["applied"] = true
	result["lane_changed"] = old_slot != new_slot
	result["enemy_index"] = enemy_index
	return result


func mission_forge_apply_hot_apply(update: Dictionary) -> Dictionary:
	var result := {
		"applied": false,
		"live_applied": false,
		"wave_reloaded": false,
		"stage_index": current_stage_index,
		"enemy_indices": [],
	}
	if update.is_empty() or not _mission_forge_runtime_enabled():
		return result
	var target_stage := clampi(int(update.get("stage_index", current_stage_index)), 0, max(battle_stages.size() - 1, 0))
	result["stage_index"] = target_stage
	var lane_changed := false
	var applied_enemy_indices: Array = []
	var enemy_updates: Array = []
	if update.get("enemy_updates", []) is Array:
		enemy_updates = (update.get("enemy_updates", []) as Array).duplicate(true)
	elif update.get("enemy", {}) is Dictionary:
		enemy_updates.append((update.get("enemy", {}) as Dictionary).duplicate(true))
	elif update.get("enemy_update", {}) is Dictionary:
		enemy_updates.append((update.get("enemy_update", {}) as Dictionary).duplicate(true))
	for update_variant in enemy_updates:
		var enemy_update := _normalized_hot_apply_enemy_update(update_variant)
		if enemy_update.is_empty():
			continue
		var apply_result := _apply_hot_apply_enemy_update_to_stage(target_stage, enemy_update)
		if _safe_bool(apply_result.get("applied", false)):
			result["applied"] = true
			lane_changed = lane_changed or _safe_bool(apply_result.get("lane_changed", false))
			applied_enemy_indices.append(int(apply_result.get("enemy_index", -1)))
	if update.get("stage_layout_patch", {}) is Dictionary:
		_ensure_stage_layout_capacity(target_stage)
		var base_layout := battle_stage_layouts[target_stage] as Dictionary if battle_stage_layouts[target_stage] is Dictionary else {}
		battle_stage_layouts[target_stage] = _merge_stage_layout_patch(base_layout, update.get("stage_layout_patch", {}) as Dictionary)
		result["applied"] = true
	var inline_stage_patch: Dictionary = {}
	for key in ["intro_quote", "defeat_quote", "boss_intro_quote", "stage_music_override", "music_path"]:
		if update.has(key):
			inline_stage_patch[key] = update.get(key)
	if not inline_stage_patch.is_empty():
		_ensure_stage_layout_capacity(target_stage)
		var base_inline_layout := battle_stage_layouts[target_stage] as Dictionary if battle_stage_layouts[target_stage] is Dictionary else {}
		battle_stage_layouts[target_stage] = _merge_stage_layout_patch(base_inline_layout, inline_stage_patch)
		result["applied"] = true
	if update.get("timeline_patch", {}) is Dictionary:
		_ensure_stage_layout_capacity(target_stage)
		var base_layout_timeline := battle_stage_layouts[target_stage] as Dictionary if battle_stage_layouts[target_stage] is Dictionary else {}
		var layout_patch := {"timeline": (update.get("timeline_patch", {}) as Dictionary).duplicate(true)}
		battle_stage_layouts[target_stage] = _merge_stage_layout_patch(base_layout_timeline, layout_patch)
		result["applied"] = true
	if target_stage == current_stage_index:
		if result["applied"]:
			_set_current_stage_layout(current_stage_index)
		var should_reload := lane_changed or _safe_bool(update.get("refresh_wave", false)) or _safe_bool(update.get("restart_wave", false)) or _safe_bool(update.get("reload_wave", false))
		if should_reload:
			result["wave_reloaded"] = true
			mission_forge_play_current_wave()
		else:
			for enemy_index in applied_enemy_indices:
				_apply_live_enemy_hot_apply(int(enemy_index))
			if result["applied"]:
				_refresh_embedded_preview_overlay()
				_update_hud()
			result["live_applied"] = not applied_enemy_indices.is_empty() or _safe_bool(update.get("timeline_patch", {}) is Dictionary) or _safe_bool(update.get("stage_layout_patch", {}) is Dictionary)
	result["enemy_indices"] = applied_enemy_indices.duplicate()
	return result


func _handle_player_pointer_button(pointer_position: Vector2, pressed: bool) -> void:
	if pressed:
		await _handle_player_pointer_pressed(pointer_position)
		return
	if _party_skill_popup_is_open():
		if is_dragging:
			_clear_link()
		return
	if is_dragging:
		_finish_link()


func _handle_player_pointer_pressed(pointer_position: Vector2) -> void:
	if _party_skill_popup_is_open():
		if _party_skill_popup_button_rect().has_point(pointer_position):
			await _request_party_skill_use(party_skill_popup_selected_slot)
			return
		var popup_party_slot := _party_slot_at_position(pointer_position)
		if popup_party_slot != -1:
			_show_party_skill_popup(popup_party_slot)
			return
		if not _party_skill_popup_panel_rect().has_point(pointer_position):
			_hide_party_skill_popup()
			return
		return

	var party_slot := _party_slot_at_position(pointer_position)
	if party_slot != -1:
		_show_party_skill_popup(party_slot)
		return

	if active_shift_slot != -1:
		var shift_slot := _slot_at_position(pointer_position)
		if shift_slot != -1 and _is_valid_shift_target(shift_slot):
			_resolve_shift_swap(shift_slot)
		else:
			_cancel_shift_selection()
		return
	if active_hammer_slot != -1:
		var hammer_slot := _slot_at_position(pointer_position)
		if hammer_slot != -1 and _is_valid_hammer_target(hammer_slot):
			await _resolve_hammer_selection(hammer_slot)
		else:
			_cancel_hammer_selection()
		return

	var enemy_index := _enemy_at_position(pointer_position)
	if enemy_index != -1:
		targeted_enemy_index = enemy_index
		if pvp_duel_enabled and enemy_index < enemies.size():
			_set_pvp_duel_action_summary("FOCUS %s" % _pvp_duel_enemy_status_text(enemy_index, enemies[enemy_index] as Dictionary))
		_play_sound(SOUND_TARGET, -6.0)
		_update_hud()
		return

	var slot_index := _slot_at_position(pointer_position)
	if slot_index == -1:
		return

	var shift_tile = slot_tiles[slot_index]
	if shift_tile != null and int(shift_tile.get("gimmick_type", 0)) == GIMMICK_SHIFT:
		_enter_shift_selection(slot_index)
		return
	if shift_tile != null and _base_special_kind(String(shift_tile.get("kind", ""))) == TILE_HAMMER:
		_enter_hammer_selection(slot_index)
		return
	_start_link(slot_index)


func _debug_win_button_hit(point: Vector2) -> bool:
	if not _debug_tools_enabled():
		return false
	var scene_button := _find_win_combat_button(self)
	if scene_button == null or scene_button is BaseButton:
		return false
	if scene_button is Sprite2D:
		var sprite := scene_button as Sprite2D
		if sprite.texture == null:
			return false
		var size := sprite.texture.get_size() * sprite.global_scale.abs() * 0.5
		return Rect2(sprite.global_position - size, size * 2.0).has_point(point)
	if scene_button is Control:
		var control := scene_button as Control
		return Rect2(control.global_position, control.size).has_point(point)
	return false


func _debug_tools_enabled() -> bool:
	var state := get_node_or_null("/root/GameState")
	if state != null and state.has_method("is_debug_tools_enabled"):
		return _safe_bool(state.is_debug_tools_enabled())
	if state != null:
		var profile_value: Variant = state.get("player_profile")
		if profile_value is Dictionary:
			return _safe_bool((profile_value as Dictionary).get("debug_tools_enabled", false))
	return false


func _enemy_at_position(point: Vector2) -> int:
	for index in enemy_nodes.size():
		if index >= enemies.size() or not enemies[index]["alive"]:
			continue
		var node := enemy_nodes[index]
		var size := node.texture.get_size() * node.scale * 0.5
		var rect := Rect2(node.global_position - size, size * 2.0)
		if rect.has_point(point):
			return index
	return -1


func _slot_at_position(point: Vector2) -> int:
	for slot_index in slot_tiles.size():
		var tile = slot_tiles[slot_index]
		if tile == null:
			continue
		var sprite: Sprite2D = tile["sprite"]
		if sprite.global_position.distance_to(point) <= TILE_PICK_RADIUS:
			return slot_index
	return -1


func _is_valid_shift_target(slot_index: int) -> bool:
	if active_shift_slot == -1 or slot_index == active_shift_slot:
		return false
	if slot_index < 0 or slot_index >= slot_tiles.size():
		return false
	var tile = slot_tiles[slot_index]
	if tile == null:
		return false
	if int(tile.get("gimmick_type", 0)) != 0:
		return false
	return BASIC_TILE_KINDS.has(String(tile.get("kind", "")))


func _enter_shift_selection(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= slot_tiles.size():
		return
	var tile = slot_tiles[slot_index]
	if tile == null or int(tile.get("gimmick_type", 0)) != GIMMICK_SHIFT:
		return
	if active_shift_slot == slot_index:
		_cancel_shift_selection()
		return
	active_shift_slot = slot_index
	shift_target_slots.clear()
	for candidate in slot_tiles.size():
		if _is_valid_shift_target(candidate):
			shift_target_slots.append(candidate)
	if shift_target_slots.is_empty():
		active_shift_slot = -1
		_flash_status("No shift targets available.")
		_refresh_tile_visuals()
		return
	_play_sound(SOUND_SHIFT_SELECT, -7.0)
	_flash_status("Select a normal block to swap.")
	_refresh_tile_visuals()


func _cancel_shift_selection() -> void:
	active_shift_slot = -1
	shift_target_slots.clear()
	_refresh_tile_visuals()


func _shift_slot_has_target(slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= slot_tiles.size():
		return false
	var source_tile = slot_tiles[slot_index]
	if source_tile == null or int(source_tile.get("gimmick_type", 0)) != GIMMICK_SHIFT:
		return false
	for candidate in slot_tiles.size():
		if candidate == slot_index:
			continue
		var tile = slot_tiles[candidate]
		if tile == null:
			continue
		if int(tile.get("gimmick_type", 0)) != 0:
			continue
		if BASIC_TILE_KINDS.has(String(tile.get("kind", ""))):
			return true
	return false


func _hammer_slot_has_target(slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= slot_tiles.size():
		return false
	var source_tile = slot_tiles[slot_index]
	if source_tile == null or _base_special_kind(String(source_tile.get("kind", ""))) != TILE_HAMMER:
		return false
	for candidate in _adjacent_slots(slot_index):
		var tile = slot_tiles[candidate]
		if tile == null or _tile_has_blocking_gimmick(tile):
			continue
		if BASIC_TILE_KINDS.has(String(tile.get("kind", ""))):
			return true
	return false


func _is_valid_hammer_target(slot_index: int) -> bool:
	if active_hammer_slot == -1 or slot_index == active_hammer_slot:
		return false
	if slot_index < 0 or slot_index >= slot_tiles.size():
		return false
	if not _are_adjacent(active_hammer_slot, slot_index):
		return false
	var tile = slot_tiles[slot_index]
	if tile == null or _tile_has_blocking_gimmick(tile):
		return false
	return BASIC_TILE_KINDS.has(String(tile.get("kind", "")))


func _enter_hammer_selection(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= slot_tiles.size():
		return
	var tile = slot_tiles[slot_index]
	if tile == null or _base_special_kind(String(tile.get("kind", ""))) != TILE_HAMMER:
		return
	if active_hammer_slot == slot_index:
		_cancel_hammer_selection()
		return
	active_hammer_slot = slot_index
	hammer_target_slots.clear()
	for candidate in _adjacent_slots(slot_index):
		if _is_valid_hammer_target(candidate):
			hammer_target_slots.append(candidate)
	if hammer_target_slots.is_empty():
		active_hammer_slot = -1
		_flash_status("No hammer target nearby.")
		_refresh_tile_visuals()
		return
	_play_sound(SOUND_SHIFT_SELECT, -7.0)
	_flash_status("Tap an adjacent color block.")
	_refresh_tile_visuals()


func _cancel_hammer_selection() -> void:
	active_hammer_slot = -1
	hammer_target_slots.clear()
	_refresh_tile_visuals()


func _hammer_outcome_for_target(source_slot: int, target_slot: int) -> Dictionary:
	var target_tile = slot_tiles[target_slot]
	var source_color := String(target_tile.get("kind", ""))
	var destroy_slots: Array[int] = [source_slot]
	var gimmick_hit_slots: Array[int] = []
	for slot_index in slot_tiles.size():
		var tile = slot_tiles[slot_index]
		if tile == null or String(tile.get("kind", "")) != source_color:
			continue
		if _tile_has_blocking_gimmick(tile):
			if not gimmick_hit_slots.has(slot_index):
				gimmick_hit_slots.append(slot_index)
			continue
		destroy_slots.append(slot_index)
	var outcome := _collect_step_outcome(destroy_slots, source_color, "Hammer crushes %s blocks." % source_color.capitalize())
	outcome["gimmick_hit_slots"] = gimmick_hit_slots
	outcome["gimmick_combo_bonus"] = 0
	outcome["damage_multiplier"] = 1.0
	outcome["charge_emitters"] = _collect_charge_emitters(outcome["destroy_slots"])
	return outcome


func _resolve_hammer_selection(target_slot: int) -> void:
	var source_slot := active_hammer_slot
	var outcome := _hammer_outcome_for_target(source_slot, target_slot)
	_cancel_hammer_selection()
	if outcome["destroy_slots"].is_empty():
		return
	battle_state = BattleState.RESOLVING
	_play_sound(SOUND_SHIFT_SELECT, -5.0)
	_create_floating_text(board_slots[source_slot] + Vector2(-38.0, -64.0), "HAMMER", Color(1.0, 0.92, 0.52), 20, BATTLE_FONT, true, 92.0, 0.45)
	await _resolve_cycle_from_outcome(outcome, false)


func _swap_tile_payloads(slot_a: int, slot_b: int) -> void:
	if slot_a < 0 or slot_b < 0 or slot_a >= slot_tiles.size() or slot_b >= slot_tiles.size():
		return
	var tile_a = slot_tiles[slot_a]
	var tile_b = slot_tiles[slot_b]
	if tile_a == null or tile_b == null:
		return
	var payload_keys := [
		"kind",
		"armed",
		"source_color",
		"special_powered",
		"gimmick_type",
		"gimmick_hits_remaining",
		"gimmick_timer",
		"gimmick_blocks_link",
	]
	var snapshot := {}
	for key in payload_keys:
		snapshot[key] = tile_a.get(key)
	for key in payload_keys:
		tile_a[key] = tile_b.get(key)
	for key in payload_keys:
		tile_b[key] = snapshot.get(key)
	_set_tile_visual_state(tile_a, false)
	_set_tile_visual_state(tile_b, false)
	_refresh_tile_gimmick_visual(tile_a)
	_refresh_tile_gimmick_visual(tile_b)


func _resolve_shift_swap(target_slot: int) -> void:
	if not _is_valid_shift_target(target_slot):
		_cancel_shift_selection()
		return
	var source_slot := active_shift_slot
	_swap_tile_payloads(source_slot, target_slot)
	_cancel_shift_selection()
	_flash_status("Shift block swaps positions.")


func _start_link(slot_index: int) -> void:
	if active_shift_slot != -1 or active_hammer_slot != -1 or is_dragging or not selected_path.is_empty():
		return
	var tile = slot_tiles[slot_index]
	if tile == null:
		return
	if _tile_has_blocking_gimmick(tile) or _tile_uses_manual_selection(tile):
		return
	var start_kind: String = tile["kind"]
	if not BASIC_TILE_KINDS.has(start_kind) and not _is_linkable_special(start_kind):
		return
	selected_path = [slot_index]
	is_dragging = true
	_play_sound(SOUND_LINK_START, -8.0)
	_update_link_visuals()


func _extend_link(point: Vector2) -> void:
	var next_slot := _slot_at_position(point)
	if next_slot == -1 or selected_path.is_empty():
		return

	if selected_path.size() >= 2 and next_slot == selected_path[selected_path.size() - 2]:
		selected_path.pop_back()
		_update_link_visuals()
		return

	if selected_path.has(next_slot):
		return
	if not _are_adjacent(selected_path[selected_path.size() - 1], next_slot):
		return

	var candidate_path := selected_path.duplicate()
	candidate_path.append(next_slot)
	if not _path_is_valid(candidate_path):
		return

	selected_path.append(next_slot)
	_play_sound(SOUND_LINK_START, -8.0)
	_update_link_visuals()


func _finish_link() -> void:
	is_dragging = false
	if selected_path.size() < MIN_LINK_LENGTH:
		_clear_link()
		return

	var resolved_path := selected_path.duplicate()
	_clear_link()
	battle_state = BattleState.RESOLVING
	await _resolve_player_turn(resolved_path)


func _resolve_player_turn(path: Array[int]) -> void:
	var outcome := _build_initial_link_outcome(path)
	await _resolve_cycle_from_outcome(outcome, true)


func _resolve_cycle_from_outcome(initial_outcome: Dictionary, advance_enemy_turn: bool = true) -> void:
	_hide_combo_ui()
	if initial_outcome.get("destroy_slots", []).is_empty() and initial_outcome.get("gimmick_hit_slots", []).is_empty():
		battle_state = BattleState.PLAYER_INPUT
		return
	var cycle_state := _make_cycle_state()
	var outcome := initial_outcome
	if not outcome.has("charge_emitters"):
		outcome["charge_emitters"] = _collect_charge_emitters(outcome["destroy_slots"])
	_arm_specials(outcome["arm_specials"])
	await _execute_resolution_step(outcome, true, cycle_state)
	_accumulate_cycle_outcome(cycle_state, outcome)

	if battle_state == BattleState.VICTORY or battle_state == BattleState.DEFEAT:
		_hide_combo_ui()
		return

	var special_chain_count := 0 if advance_enemy_turn else -1
	while _has_armed_specials():
		var special_outcome := _build_special_wave_outcome()
		if special_outcome["destroy_slots"].is_empty():
			break
		special_chain_count += 1
		if special_chain_count > 0:
			_show_combo_ui(special_chain_count)
			cycle_state["combo_wave_bonus"] = special_chain_count
		special_outcome["charge_emitters"] = _collect_charge_emitters(special_outcome["destroy_slots"])
		_arm_specials(special_outcome["arm_specials"])
		await _execute_resolution_step(special_outcome, true, cycle_state)
		_accumulate_cycle_outcome(cycle_state, special_outcome)
		if battle_state == BattleState.VICTORY or battle_state == BattleState.DEFEAT:
			_hide_combo_ui()
			return
	_hide_combo_ui()

	var awarded_combo_reward := _award_special_combo_reward(int(cycle_state.get("combo_wave_bonus", 0))) if advance_enemy_turn else false
	await _resolve_cycle_actions(cycle_state)
	if battle_state == BattleState.VICTORY or battle_state == BattleState.DEFEAT:
		_hide_combo_ui()
		return

	if advance_enemy_turn:
		_tick_party_passive_turn_effects()
		_tick_party_skill_cooldowns()
		await _advance_enemy_turns()
		if battle_state == BattleState.PLAYER_INPUT:
			if not _board_has_available_turn_action():
				await _rebuild_board(true, "Board reset.")
				if not awarded_combo_reward:
					awarded_combo_reward = _award_special_combo_reward(int(cycle_state.get("combo_wave_bonus", 0)))
	elif battle_state != BattleState.DEFEAT and battle_state != BattleState.VICTORY and battle_state != BattleState.STAGE_TRANSITION:
		battle_state = BattleState.PLAYER_INPUT


func _build_initial_link_outcome(path: Array[int]) -> Dictionary:
	var destroy_slots: Array[int] = []
	var color_counts := {
		TILE_RED: 0,
		TILE_BLUE: 0,
		TILE_GREEN: 0,
		TILE_YELLOW: 0,
	}
	var heal_amount := 0
	var current_color := ""
	var arm_specials: Array = []
	var pending_specials: Array = []

	for index in path.size():
		var slot_index: int = path[index]
		var tile = slot_tiles[slot_index]
		if tile == null:
			continue
		var kind: String = tile["kind"]

		if BASIC_TILE_KINDS.has(kind):
			destroy_slots.append(slot_index)
			current_color = kind
			color_counts[kind] += 1
			for request_tile in pending_specials:
				arm_specials.append({
					"tile": request_tile,
					"source_color": current_color,
				})
			pending_specials.clear()
		elif kind == TILE_RAINBOW:
			destroy_slots.append(slot_index)
		else:
			if current_color != "" and _is_persistent_special(kind):
				arm_specials.append({
					"tile": tile,
					"source_color": current_color,
				})
			elif _is_persistent_special(kind):
				pending_specials.append(tile)

	var gimmick_hit_slots := _gimmick_hit_slots_for_destroyed(destroy_slots)
	var gimmick_modifiers := _gimmick_modifiers_for_destroyed_slots(destroy_slots)
	var combo_total: int = maxi(path.size() - MIN_LINK_LENGTH, 0)
	return {
		"destroy_slots": destroy_slots,
		"color_counts": color_counts,
		"heal": heal_amount,
		"combo_total": combo_total,
		"arm_specials": arm_specials,
		"gimmick_hit_slots": gimmick_hit_slots,
		"gimmick_combo_bonus": int(gimmick_modifiers.get("combo_bonus", 0)),
		"damage_multiplier": float(gimmick_modifiers.get("damage_multiplier", 1.0)),
		"message": "",
	}


func _build_special_wave_outcome() -> Dictionary:
	var firing_tiles := _gather_armed_tiles()
	var destroy_slots: Dictionary = {}
	var color_counts := {
		TILE_RED: 0,
		TILE_BLUE: 0,
		TILE_GREEN: 0,
		TILE_YELLOW: 0,
	}
	var heal_amount := 0
	var arm_specials: Array = []
	var firing_slot_indices: Array[int] = []
	var target_slots_by_firing := {}
	var gimmick_hit_slots: Array[int] = []

	for tile in firing_tiles:
		firing_slot_indices.append(tile["slot_index"])
		destroy_slots[tile["slot_index"]] = true

	for firing_tile in firing_tiles:
		var source_color: String = firing_tile["source_color"]
		var targeted_slots: Array[int] = _special_targets_for_tile(firing_tile)
		if _base_special_kind(String(firing_tile.get("kind", ""))) == TILE_POTION:
			heal_amount += _special_heal_for_tile(firing_tile)
		target_slots_by_firing[firing_tile["slot_index"]] = targeted_slots.duplicate()
		for slot_index in targeted_slots:
			var tile = slot_tiles[slot_index]
			if tile == null:
				continue
			if _tile_has_blocking_gimmick(tile):
				if not gimmick_hit_slots.has(slot_index):
					gimmick_hit_slots.append(slot_index)
				continue
			var kind: String = tile["kind"]
			if _is_persistent_special(kind):
				if firing_slot_indices.has(slot_index):
					continue
				arm_specials.append({
					"tile": tile,
					"source_color": source_color,
				})
				continue
			destroy_slots[slot_index] = true
			if BASIC_TILE_KINDS.has(kind):
				color_counts[kind] += 1

	for firing_tile in firing_tiles:
		_disarm_special_tile(firing_tile)

	var destroy_list: Array[int] = []
	for slot_index in destroy_slots.keys():
		destroy_list.append(int(slot_index))
	for slot_index in _gimmick_hit_slots_for_destroyed(destroy_list):
		if not gimmick_hit_slots.has(slot_index):
			gimmick_hit_slots.append(slot_index)
	var gimmick_modifiers := _gimmick_modifiers_for_destroyed_slots(destroy_list)

	var combo_total: int = maxi(destroy_list.size() - MIN_LINK_LENGTH, 0)
	return {
		"destroy_slots": destroy_list,
		"color_counts": color_counts,
		"heal": heal_amount,
		"combo_total": combo_total,
		"arm_specials": arm_specials,
		"gimmick_hit_slots": gimmick_hit_slots,
		"gimmick_combo_bonus": int(gimmick_modifiers.get("combo_bonus", 0)),
		"damage_multiplier": float(gimmick_modifiers.get("damage_multiplier", 1.0)),
		"message": _special_wave_message(firing_tiles),
		"firing_tiles": firing_tiles,
		"target_slots_by_firing": target_slots_by_firing,
	}


func _special_targets_for_tile(tile: Dictionary) -> Array[int]:
	var kind := _base_special_kind(String(tile.get("kind", "")))
	var is_advanced := _is_advanced_special_tile(tile)
	match kind:
		TILE_BOMB:
			if is_advanced:
				return _dynamite_slots(int(tile["slot_index"]))
			return _bomb_slots(tile["slot_index"])
		TILE_ARROW:
			return _random_extra_slots([], [tile["slot_index"]], 12 if is_advanced else 6)
		TILE_SWORD:
			return _double_sword_lines(tile["slot_index"]) if is_advanced else _best_sword_line(tile["slot_index"])
		TILE_IGNITE:
			var prepared: Array[int] = []
			var raw_prepared = tile.get("prepared_targets", [])
			if raw_prepared is Array:
				for slot_index in raw_prepared:
					prepared.append(int(slot_index))
			if prepared.is_empty():
				_prepare_ignite_targets(tile)
				raw_prepared = tile.get("prepared_targets", [])
				if raw_prepared is Array:
					for slot_index in raw_prepared:
						prepared.append(int(slot_index))
			return prepared
		_:
			return []


func _special_wave_message(firing_tiles: Array) -> String:
	if firing_tiles.size() <= 1:
		return _special_status_text(_display_kind_for_tile(firing_tiles[0])) if not firing_tiles.is_empty() else ""
	return "Special chain triggers."


func _play_special_wave_sounds(firing_tiles: Array) -> void:
	for tile in firing_tiles:
		var kind: String = tile["kind"]
		if SOUND_SPECIAL_RESOLVE_BY_KIND.has(kind):
			_play_sound(SOUND_SPECIAL_RESOLVE_BY_KIND[kind], -5.0)


func _arm_specials(arm_requests: Array) -> void:
	for request in arm_requests:
		var tile: Dictionary = request["tile"]
		if tile == null:
			continue
		_arm_special_tile(tile, request["source_color"])


func _arm_special_tile(tile: Dictionary, source_color: String) -> void:
	var was_armed := _safe_bool(tile.get("armed", false))
	tile["armed"] = true
	tile["source_color"] = source_color
	if _base_special_kind(String(tile.get("kind", ""))) == TILE_IGNITE:
		_prepare_ignite_targets(tile)
	var sprite: Sprite2D = tile["sprite"]
	if is_instance_valid(sprite):
		_set_special_tile_visual(tile, true)
		sprite.modulate = Color(1.18, 1.18, 1.18)
	if not was_armed:
		var kind: String = String(tile.get("kind", ""))
		if SOUND_SPECIAL_WINDUP_BY_KIND.has(kind):
			_play_sound(SOUND_SPECIAL_WINDUP_BY_KIND[kind], -5.0)


func _disarm_special_tile(tile: Dictionary) -> void:
	tile["armed"] = false
	tile["source_color"] = ""
	tile["prepared_targets"] = []


func _prepare_ignite_targets(tile: Dictionary) -> void:
	if tile == null:
		return
	var source_slot := int(tile.get("slot_index", -1))
	var source_color := String(tile.get("source_color", ""))
	if source_slot < 0:
		tile["prepared_targets"] = []
		return
	var preferred: Array[int] = []
	for slot_index in slot_tiles.size():
		if slot_index == source_slot:
			continue
		var candidate = slot_tiles[slot_index]
		if candidate == null or _tile_has_blocking_gimmick(candidate):
			continue
		if String(candidate.get("kind", "")) != source_color:
			continue
		preferred.append(slot_index)
	preferred.sort_custom(func(a: int, b: int):
		return board_slots[a].distance_squared_to(board_slots[source_slot]) < board_slots[b].distance_squared_to(board_slots[source_slot])
	)
	var prepared: Array[int] = []
	for slot_index in preferred:
		if prepared.size() >= 6:
			break
		prepared.append(slot_index)
	tile["prepared_targets"] = prepared


func _set_special_tile_visual(tile: Dictionary, armed: bool) -> void:
	var kind: String = _display_kind_for_tile(tile)

	var sprite: Sprite2D = tile["sprite"]
	if not is_instance_valid(sprite):
		return

	var slot_index := int(tile.get("slot_index", 0))
	var template: Dictionary = {}
	if armed:
		var activated_variant = special_activated_templates.get(kind, {})
		if activated_variant is Dictionary and _template_has_texture(activated_variant as Dictionary):
			template = activated_variant as Dictionary
	if template.is_empty():
		template = _tile_template_for_kind(kind, slot_index)
	_apply_template_to_sprite(sprite, template)


func _set_tile_visual_state(tile: Dictionary, is_selected: bool) -> void:
	var kind: String = _display_kind_for_tile(tile)
	var sprite: Sprite2D = tile.get("sprite")
	if not is_instance_valid(sprite):
		return
	var slot_index := int(tile.get("slot_index", 0))
	if _safe_bool(tile.get("armed", false)) and special_activated_templates.has(kind) and _template_has_texture(special_activated_templates[kind]):
		_apply_template_to_sprite(sprite, special_activated_templates[kind])
	elif is_selected and special_selected_templates.has(kind) and _template_has_texture(special_selected_templates[kind]):
		_apply_template_to_sprite(sprite, special_selected_templates[kind])
	else:
		_apply_template_to_sprite(sprite, _tile_template_for_kind(kind, slot_index))
	_refresh_tile_gimmick_visual(tile)
	_refresh_tile_special_timer_visual(tile)


func _has_armed_specials() -> bool:
	for tile in slot_tiles:
		if tile != null and tile["armed"]:
			return true
	return false


func _gather_armed_tiles() -> Array:
	var result: Array = []
	for tile in slot_tiles:
		if tile != null and tile["armed"]:
			result.append(tile)
	return result


func _collect_step_outcome(destroy_slots: Array[int], source_color: String, message: String) -> Dictionary:
	var unique_slots: Array[int] = []
	for slot_index in destroy_slots:
		if not unique_slots.has(slot_index):
			unique_slots.append(slot_index)

	var color_counts := {
		TILE_RED: 0,
		TILE_BLUE: 0,
		TILE_GREEN: 0,
		TILE_YELLOW: 0,
	}
	var heal_amount := 0
	var arm_specials: Array = []

	for slot_index in unique_slots:
		var tile = slot_tiles[slot_index]
		if tile == null:
			continue
		var kind: String = tile["kind"]
		if BASIC_TILE_KINDS.has(kind):
			color_counts[kind] += 1
		elif _is_persistent_special(kind) and source_color != "":
			arm_specials.append({
				"tile": tile,
				"source_color": source_color,
			})

	var combo_total: int = maxi(unique_slots.size() - MIN_LINK_LENGTH, 0)
	return {
		"destroy_slots": unique_slots,
		"color_counts": color_counts,
		"heal": heal_amount,
		"combo_total": combo_total,
		"arm_specials": arm_specials,
		"message": message,
	}


func _execute_resolution_step(outcome: Dictionary, collapse_board: bool = true, cycle_state: Dictionary = {}) -> void:
	var destroy_slots: Array[int] = outcome["destroy_slots"]
	var gimmick_hit_slots: Array[int] = outcome.get("gimmick_hit_slots", [])
	if destroy_slots.is_empty():
		if not gimmick_hit_slots.is_empty():
			_apply_gimmick_hits(gimmick_hit_slots)
		return
	if outcome.has("firing_tiles"):
		_play_special_wave_sounds(outcome["firing_tiles"])
		_play_special_wave_effects(outcome["firing_tiles"], outcome.get("target_slots_by_firing", {}))
	if outcome["message"] != "":
		_flash_status(outcome["message"])
	await _animate_clears(destroy_slots)
	_worldboss_raid_record_block_clear(destroy_slots.size())
	_remove_tiles(destroy_slots)
	if not gimmick_hit_slots.is_empty():
		_apply_gimmick_hits(gimmick_hit_slots)
	if outcome.has("charge_emitters") and not outcome["charge_emitters"].is_empty():
		await _play_charge_orb_burst(outcome["charge_emitters"], _party_charge_slots_for_outcome(cycle_state, outcome))
	if collapse_board:
		await _collapse_and_refill_board()


func _play_special_wave_effects(firing_tiles: Array, target_slots_by_firing: Dictionary = {}) -> void:
	for tile in firing_tiles:
		var slot_index := int(tile["slot_index"])
		var target_slots: Array[int] = []
		if target_slots_by_firing.has(slot_index):
			var raw_targets = target_slots_by_firing[slot_index]
			if raw_targets is Array:
				for target_slot in raw_targets:
					target_slots.append(int(target_slot))
		match _base_special_kind(String(tile.get("kind", ""))):
			TILE_BOMB:
				if _is_advanced_special_tile(tile):
					for target_slot in _dynamite_column_center_slots(slot_index):
						_spawn_bomb_effect(target_slot)
				else:
					_spawn_bomb_effect(slot_index)
			TILE_ARROW:
				_spawn_arrow_effect(slot_index, target_slots)
			TILE_SWORD:
				if _is_advanced_special_tile(tile):
					_spawn_sword_effect(slot_index, 0)
					_spawn_sword_effect(slot_index, 1)
				else:
					_spawn_sword_effect(slot_index, _best_sword_axis(slot_index))
			TILE_POTION:
				_spawn_potion_effect(slot_index)
			TILE_IGNITE:
				_spawn_ignite_effect(slot_index, target_slots)


func _spawn_bomb_effect(center_slot: int) -> void:
	if bomb_effect_template == null:
		return
	if center_slot < 0 or center_slot >= board_slots.size():
		return

	var effect := bomb_effect_template.duplicate() as AnimatedSprite2D
	if effect == null:
		return

	effect.global_position = board_slots[center_slot]
	effect.z_index = 19
	effect.scale = BOMB_EFFECT_BASE_SCALE
	effect.visible = true
	effects_layer.add_child(effect)

	var duration := 0.45
	if effect.sprite_frames != null:
		var fps := effect.sprite_frames.get_animation_speed("default")
		var frame_count := effect.sprite_frames.get_frame_count("default")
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
	tween.finished.connect(func() -> void:
		if is_instance_valid(effect):
			effect.queue_free()
	)


func _spawn_potion_effect(from_slot: int) -> void:
	if from_slot < 0 or from_slot >= board_slots.size():
		return
	var template: Dictionary = tile_templates.get(TILE_POTION, {})
	if template.is_empty():
		return
	var effect := Sprite2D.new()
	_apply_template_to_sprite(effect, template)
	effect.global_position = board_slots[from_slot]
	effect.z_index = 19
	effect.modulate = Color(1.0, 1.0, 1.0, 0.96)
	effects_layer.add_child(effect)

	var target_position := party_health_fill.global_position + Vector2(-8, -18)
	var tween := create_tween()
	tween.parallel().tween_property(effect, "global_position", target_position, 0.24)
	tween.parallel().tween_property(effect, "scale", effect.scale * 0.7, 0.24)
	tween.parallel().tween_property(effect, "modulate:a", 0.0, 0.24)
	tween.finished.connect(func() -> void:
		if is_instance_valid(effect):
			effect.queue_free()
	)


func _spawn_ignite_effect(from_slot: int, target_slots: Array[int]) -> void:
	var template: Dictionary = special_activated_templates.get(TILE_IGNITE, tile_templates.get(TILE_IGNITE, {}))
	if template.is_empty():
		return
	var resolved_targets := target_slots.duplicate()
	if resolved_targets.is_empty():
		resolved_targets.append(from_slot)
	for slot_index in resolved_targets:
		if slot_index < 0 or slot_index >= board_slots.size():
			continue
		var effect := Sprite2D.new()
		_apply_template_to_sprite(effect, template)
		effect.global_position = board_slots[slot_index]
		effect.z_index = 19
		effect.modulate = Color(1.0, 0.92, 0.74, 0.95)
		effects_layer.add_child(effect)
		var tween := create_tween()
		tween.parallel().tween_property(effect, "scale", effect.scale * 1.18, 0.18)
		tween.parallel().tween_property(effect, "modulate:a", 0.0, 0.18)
		tween.finished.connect(func() -> void:
			if is_instance_valid(effect):
				effect.queue_free()
		)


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
	progress = clampf(progress, 0.0, 1.0)
	effect.scale = BOMB_EFFECT_BASE_SCALE.lerp(BOMB_EFFECT_MAX_SCALE, progress)


func _spawn_arrow_effect(from_slot: int, target_slots: Array[int]) -> void:
	if arrow_effect_template == null:
		return
	if from_slot < 0 or from_slot >= board_slots.size():
		return
	if target_slots.is_empty():
		return

	var start_pos := board_slots[from_slot]
	for slot_index in target_slots:
		if slot_index < 0 or slot_index >= board_slots.size():
			continue

		var arrow := arrow_effect_template.duplicate() as Sprite2D
		if arrow == null:
			continue
		arrow.visible = true
		arrow.modulate = Color(1.0, 1.0, 1.0, 0.95)
		arrow.z_index = 19
		arrow.global_position = start_pos
		var target_pos := board_slots[slot_index]
		var direction := target_pos - start_pos
		if direction.length_squared() > 0.001:
			arrow.rotation = direction.angle()
		effects_layer.add_child(arrow)

		var travel := clampf(start_pos.distance_to(target_pos) / 1450.0, 0.12, 0.24)
		var tween := create_tween()
		tween.parallel().tween_property(arrow, "global_position", target_pos, travel)
		tween.parallel().tween_property(arrow, "modulate:a", 0.0, travel)
		tween.finished.connect(func() -> void:
			if is_instance_valid(arrow):
				arrow.queue_free()
		)


func _spawn_sword_effect(center_slot: int, axis_index: int) -> void:
	if sword_effect_template == null or sword_effect_template.texture == null:
		return

	var slash_slots := _sword_line_for_axis(center_slot, axis_index)
	if slash_slots.is_empty():
		return

	var axis_hint := _sword_axis_vector(axis_index)
	slash_slots.sort_custom(func(a: int, b: int):
		return board_slots[a].dot(axis_hint) < board_slots[b].dot(axis_hint)
	)

	var start := board_slots[slash_slots[0]]
	var finish := board_slots[slash_slots[slash_slots.size() - 1]]
	var direction := (finish - start).normalized()
	if direction == Vector2.ZERO:
		direction = axis_hint

	var center := (start + finish) * 0.5
	var total_length := maxf(start.distance_to(finish) + 96.0, 64.0)

	var effect := sword_effect_template.duplicate() as Sprite2D
	effect.visible = true
	effect.modulate = Color.WHITE
	effect.z_index = 18
	effect.centered = true
	effect.offset = Vector2.ZERO
	effect.global_position = center
	effect.rotation = direction.angle() - SWORD_EFFECT_BASE_ANGLE

	var texture_size := effect.texture.get_size()
	var diagonal_length := texture_size.length()
	if diagonal_length > 0.0:
		var displayed_diagonal := diagonal_length * maxf(absf(sword_effect_template.scale.x), 0.001)
		var uniform_multiplier := maxf(total_length / displayed_diagonal, 1.0)
		effect.scale = sword_effect_template.scale * uniform_multiplier

	effects_layer.add_child(effect)

	var tween := create_tween()
	tween.parallel().tween_property(effect, "modulate:a", 0.0, 0.28)
	tween.finished.connect(func() -> void:
		if is_instance_valid(effect):
			effect.queue_free()
	)


func _bomb_slots(center_slot: int) -> Array[int]:
	var result: Array[int] = [center_slot]
	var neighbors := _adjacent_slots(center_slot)
	neighbors.sort_custom(func(a: int, b: int):
		return board_slots[center_slot].distance_to(board_slots[a]) < board_slots[center_slot].distance_to(board_slots[b])
	)
	for neighbor in neighbors:
		if result.size() >= 7:
			break
		result.append(neighbor)
	return result


func _dynamite_slots(center_slot: int) -> Array[int]:
	var result: Array[int] = []
	var center_column := int(slot_to_column.get(center_slot, -1))
	if center_column == -1 or columns.is_empty():
		return _bomb_slots(center_slot)

	var first_column := maxi(center_column - 1, 0)
	var last_column := mini(center_column + 1, columns.size() - 1)
	for column_index in range(first_column, last_column + 1):
		var column: Array = columns[column_index]
		for slot_index_variant in column:
			var slot_index := int(slot_index_variant)
			if slot_index < 0 or slot_index >= slot_tiles.size():
				continue
			var tile = slot_tiles[slot_index]
			if tile == null:
				continue
			if not result.has(slot_index):
				result.append(slot_index)
	if result.is_empty():
		return _bomb_slots(center_slot)
	return result


func _dynamite_column_center_slots(center_slot: int) -> Array[int]:
	var result: Array[int] = []
	var center_column := int(slot_to_column.get(center_slot, -1))
	if center_column == -1 or columns.is_empty():
		return [center_slot]
	var first_column := maxi(center_column - 1, 0)
	var last_column := mini(center_column + 1, columns.size() - 1)
	for column_index in range(first_column, last_column + 1):
		var column: Array = columns[column_index]
		if column.is_empty():
			continue
		var closest_slot := int(column[0])
		var closest_distance := INF
		for slot_index_variant in column:
			var slot_index := int(slot_index_variant)
			if slot_index < 0 or slot_index >= board_slots.size():
				continue
			var distance := board_slots[slot_index].distance_squared_to(board_slots[center_slot])
			if distance < closest_distance:
				closest_distance = distance
				closest_slot = slot_index
		if closest_slot < 0 or closest_slot >= slot_tiles.size() or slot_tiles[closest_slot] == null:
			continue
		result.append(closest_slot)
	return result


func _bomb_row_band_slots(center_slot: int) -> Array[int]:
	var result: Array[int] = []
	var center_row := int(slot_to_row.get(center_slot, -1))
	if center_row == -1:
		return _bomb_slots(center_slot)
	for slot_index in slot_tiles.size():
		var tile = slot_tiles[slot_index]
		if tile == null:
			continue
		var slot_row := int(slot_to_row.get(slot_index, -99))
		if abs(slot_row - center_row) <= 1 and not result.has(slot_index):
			result.append(slot_index)
	return result


func _random_extra_slots(path: Array[int], existing_slots: Array, count: int) -> Array[int]:
	var pool: Array[int] = []
	for slot_index in slot_tiles.size():
		if slot_tiles[slot_index] == null:
			continue
		if path.has(slot_index) or existing_slots.has(slot_index):
			continue
		pool.append(slot_index)
	pool.shuffle()
	return pool.slice(0, min(count, pool.size()))


func _best_sword_axis(center_slot: int) -> int:
	var best_axis := 0
	var best_count := -1
	for axis_index in 2:
		var count := _sword_line_for_axis(center_slot, axis_index).size()
		if count > best_count:
			best_count = count
			best_axis = axis_index
	return best_axis


func _best_sword_line(center_slot: int) -> Array[int]:
	return _sword_line_for_axis(center_slot, _best_sword_axis(center_slot))


func _double_sword_lines(center_slot: int) -> Array[int]:
	var result: Array[int] = []
	for axis_index in 2:
		for slot_index in _sword_line_for_axis(center_slot, axis_index):
			if not result.has(slot_index):
				result.append(slot_index)
	return result


func _sword_line_for_axis(center_slot: int, axis_index: int) -> Array[int]:
	var result: Array[int] = [center_slot]
	var directions := _sword_axis_directions(axis_index)
	for direction in directions:
		for slot_index in _walk_slots_in_direction(center_slot, direction):
			if not result.has(slot_index):
				result.append(slot_index)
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
		var offset := board_slots[candidate] - board_slots[from_slot]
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


func _sword_axis_vector(axis_index: int) -> Vector2:
	return Vector2(1.0, 1.0).normalized() if axis_index == 0 else Vector2(1.0, -1.0).normalized()


func _sword_axis_directions(axis_index: int) -> Array[Vector2]:
	if axis_index == 0:
		return [Vector2(1.0, 1.0).normalized(), Vector2(-1.0, -1.0).normalized()]
	return [Vector2(1.0, -1.0).normalized(), Vector2(-1.0, 1.0).normalized()]


func _animate_clears(destroy_slots: Array) -> void:
	_play_sound(SOUND_TILE_BREAK, -5.0)
	for slot_index in destroy_slots:
		var tile = slot_tiles[slot_index]
		if tile == null:
			continue
		var sprite: Sprite2D = tile["sprite"]
		var tween := create_tween()
		tween.parallel().tween_property(sprite, "scale", sprite.scale * 1.22, 0.08)
		tween.parallel().tween_property(sprite, "modulate:a", 0.0, 0.16)
	_create_floating_text(_path_center(destroy_slots), "CHAIN %d" % destroy_slots.size(), Color(1.0, 0.93, 0.45))
	await get_tree().create_timer(0.18).timeout


func _update_rainbow_spin(delta: float) -> void:
	if slot_tiles.is_empty():
		return
	for tile in slot_tiles:
		if tile == null:
			continue
		if String(tile["kind"]) != TILE_RAINBOW:
			continue
		var sprite: Sprite2D = tile["sprite"]
		if not is_instance_valid(sprite):
			continue
		sprite.rotation += RAINBOW_SPIN_SPEED * delta


func _remove_tiles(destroy_slots: Array) -> void:
	if active_hammer_slot != -1:
		_cancel_hammer_selection()
	for slot_index in destroy_slots:
		var tile = slot_tiles[slot_index]
		if tile == null:
			continue
		var sprite: Sprite2D = tile["sprite"]
		if is_instance_valid(sprite):
			sprite.visible = false
			sprite.modulate.a = 0.0
			var parent := sprite.get_parent()
			if parent != null:
				parent.remove_child(sprite)
			sprite.queue_free()
		slot_tiles[slot_index] = null


func _collapse_and_refill_board() -> void:
	var spawned_slots: Array[int] = []
	for column in columns:
		var survivors: Array = []
		for slot_index in column:
			if slot_tiles[slot_index] != null:
				survivors.append(slot_tiles[slot_index])
		for slot_index in column:
			slot_tiles[slot_index] = null

		var open_slots := column.size() - survivors.size()
		for row in range(survivors.size() - 1, -1, -1):
			var tile = survivors[row]
			var target_slot: int = column[column.size() - 1 - (survivors.size() - 1 - row)]
			tile["slot_index"] = target_slot
			slot_tiles[target_slot] = tile
			var sprite: Sprite2D = tile["sprite"]
			var tween := create_tween()
			tween.set_trans(Tween.TRANS_CUBIC)
			tween.set_ease(Tween.EASE_OUT)
			tween.tween_property(sprite, "position", _board_slot_local_position(target_slot), 0.18)

		for spawn_index in open_slots:
			var spawn_slot: int = column[spawn_index]
			var refill_spec := _next_refill_spawn_spec()
			var refill_kind := String(refill_spec.get("kind", _random_tile_kind()))
			slot_tiles[spawn_slot] = _create_tile_state(refill_kind, spawn_slot, false)
			spawned_slots.append(spawn_slot)
			var new_tile = slot_tiles[spawn_slot]
			if not refill_spec.is_empty():
				_apply_tile_spawn_to_slot(spawn_slot, refill_spec, false)
			var sprite: Sprite2D = new_tile["sprite"]
			var slot_position := _board_slot_local_position(spawn_slot)
			sprite.position = slot_position - Vector2(0, 260 + spawn_index * 40)
			var tween := create_tween()
			tween.set_trans(Tween.TRANS_BOUNCE)
			tween.set_ease(Tween.EASE_OUT)
			tween.tween_property(sprite, "position", slot_position, 0.3)

	await _run_stage_scripted_orb_spawns(["after_refill", "refill"], spawned_slots)
	_apply_refill_stage_gimmicks(spawned_slots)
	await get_tree().create_timer(BOARD_REBUILD_FALL_TIME).timeout
	_play_sound(SOUND_TILE_FALL, -9.0)


func _make_cycle_state() -> Dictionary:
	return {
		"color_counts": {
			TILE_RED: 0,
			TILE_BLUE: 0,
			TILE_GREEN: 0,
			TILE_YELLOW: 0,
		},
		"heal": 0,
		"combo_total": 0,
		"combo_wave_bonus": 0,
		"gimmick_combo_bonus": 0,
		"damage_multiplier": 1.0,
		"triggered_colors": {},
	}


func _find_special_combo_reward_slot(reward_kind: String, powered: bool = false) -> int:
	var candidates: Array[int] = []
	for slot_index in slot_tiles.size():
		var tile = slot_tiles[slot_index]
		if tile == null:
			continue
		if int(tile.get("gimmick_type", 0)) != 0:
			continue
		if not BASIC_TILE_KINDS.has(String(tile.get("kind", ""))):
			continue
		candidates.append(slot_index)
	candidates.shuffle()
	for slot_index in candidates:
		var tile = slot_tiles[slot_index]
		if tile == null:
			continue
		var original_kind := String(tile.get("kind", ""))
		var original_powered := _safe_bool(tile.get("special_powered", false))
		var original_armed := _safe_bool(tile.get("armed", false))
		var original_source_color := String(tile.get("source_color", ""))
		var original_prepared_targets: Array = tile.get("prepared_targets", []).duplicate(true) if tile.get("prepared_targets", []) is Array else []
		var original_timer := int(tile.get("special_timer", 0))
		tile["kind"] = _base_special_kind(reward_kind)
		tile["special_powered"] = powered
		tile["armed"] = false
		tile["source_color"] = ""
		tile["prepared_targets"] = []
		tile["special_timer"] = _default_special_timer_for_kind(reward_kind)
		var keeps_action := _board_has_available_turn_action()
		tile["kind"] = original_kind
		tile["special_powered"] = original_powered
		tile["armed"] = original_armed
		tile["source_color"] = original_source_color
		tile["prepared_targets"] = original_prepared_targets
		tile["special_timer"] = original_timer
		if keeps_action:
			return slot_index
	return -1


func _combo_three_reward_kind() -> String:
	var reward_pool: Array[String] = [
		TILE_DYNAMITE,
		TILE_TRIPLE_ARROW,
		TILE_POTION,
		TILE_DOUBLE_SWORD,
	]
	return reward_pool[rng.randi_range(0, reward_pool.size() - 1)]


func _combo_reward_label(reward_kind: String, powered: bool) -> String:
	if reward_kind == TILE_HAMMER:
		return "HAMMER"
	if reward_kind == TILE_PAINT:
		return "PAINT"
	if reward_kind == TILE_DYNAMITE or (reward_kind == TILE_BOMB and powered):
		return "DYNAMITE"
	if reward_kind == TILE_BOMB:
		return "BOMB"
	if reward_kind == TILE_POTION:
		return "POTION+" if powered else "POTION"
	if reward_kind == TILE_TRIPLE_ARROW or (reward_kind == TILE_ARROW and powered):
		return "DOUBLE BOW"
	if reward_kind == TILE_DOUBLE_SWORD or (reward_kind == TILE_SWORD and powered):
		return "DOUBLE SWORD"
	return str(reward_kind).replace("_", " ").to_upper()


func _award_special_combo_reward(combo_count: int) -> bool:
	if combo_count < 3:
		return false
	var reward_kind := TILE_HAMMER if combo_count >= 5 else _combo_three_reward_kind()
	var reward_powered := reward_kind == TILE_DYNAMITE or reward_kind == TILE_TRIPLE_ARROW or reward_kind == TILE_DOUBLE_SWORD or reward_kind == TILE_POTION
	var reward_slot := _find_special_combo_reward_slot(reward_kind, reward_powered)
	if reward_slot == -1:
		return false
	var tile = slot_tiles[reward_slot]
	if tile == null:
		return false
	_set_tile_kind(tile, reward_kind, reward_powered)
	var reward_label := _combo_reward_label(reward_kind, reward_powered)
	var sprite: Sprite2D = tile.get("sprite")
	if is_instance_valid(sprite):
		_create_floating_text(sprite.global_position + Vector2(-34.0, -56.0), reward_label, Color(1.0, 0.92, 0.52), 20, BATTLE_FONT, true, 90.0, 0.48)
	_play_sound(SOUND_SHIFT_SELECT, -6.0)
	_flash_status("%d combo rewards %s." % [combo_count, reward_label.to_lower()])
	return true


func _collect_charge_emitters(destroy_slots: Array[int]) -> Array:
	var emitters: Array = []
	for slot_index in destroy_slots:
		var tile = slot_tiles[slot_index]
		if tile == null:
			continue
		var kind: String = tile["kind"]
		if not BASIC_TILE_KINDS.has(kind):
			continue
		emitters.append({
			"color": kind,
			"position": board_slots[slot_index],
		})
	return emitters


func _accumulate_cycle_outcome(cycle_state: Dictionary, outcome: Dictionary) -> void:
	var cycle_counts: Dictionary = cycle_state["color_counts"]
	var step_counts: Dictionary = outcome["color_counts"]
	for color in BASIC_TILE_KINDS:
		cycle_counts[color] += int(step_counts[color])
	cycle_state["heal"] += int(outcome["heal"])
	cycle_state["combo_total"] += int(outcome["combo_total"])
	cycle_state["gimmick_combo_bonus"] += int(outcome.get("gimmick_combo_bonus", 0))
	cycle_state["damage_multiplier"] *= float(outcome.get("damage_multiplier", 1.0))


func _party_charge_slots_for_outcome(cycle_state: Dictionary, outcome: Dictionary) -> Array[int]:
	var result: Array[int] = []
	if cycle_state.is_empty():
		return result
	var step_counts: Dictionary = outcome["color_counts"]
	var triggered_colors: Dictionary = cycle_state["triggered_colors"]
	for color in BASIC_TILE_KINDS:
		if int(step_counts[color]) <= 0:
			continue
		if triggered_colors.get(color, false):
			continue
		var matching_slots := _party_slots_for_color(color)
		if matching_slots.is_empty():
			continue
		triggered_colors[color] = true
		for slot_index in matching_slots:
			if not result.has(slot_index):
				result.append(slot_index)
	return result


func _play_party_charge_slots(slot_indices: Array[int]) -> void:
	var played_any := false
	for slot_index in slot_indices:
		_play_party_charge_effect_for_slot(slot_index)
		played_any = true
	if played_any:
		_play_sound(SOUND_PARTY_BUFF, -10.0)


func _play_party_charge_slots_after_delay(slot_indices: Array[int], delay_seconds: float) -> void:
	if slot_indices.is_empty():
		return
	if delay_seconds <= 0.0:
		_play_party_charge_slots(slot_indices)
		return
	var tree := get_tree()
	if tree == null:
		return
	var timer := tree.create_timer(delay_seconds)
	timer.timeout.connect(func() -> void:
		if is_inside_tree():
			_play_party_charge_slots(slot_indices)
	)


func _resolve_cycle_actions(cycle_state: Dictionary) -> void:
	if pvp_duel_enabled and pvp_duel_turn_owner == "rival":
		await _resolve_pvp_duel_rival_cycle_actions(cycle_state)
		return
	var color_counts: Dictionary = cycle_state["color_counts"]
	var heal_amount: int = cycle_state["heal"]
	var combo_wave_bonus: int = cycle_state.get("combo_wave_bonus", 0)
	var gimmick_combo_bonus: int = cycle_state.get("gimmick_combo_bonus", 0)
	var damage_multiplier: float = float(cycle_state.get("damage_multiplier", 1.0))

	if heal_amount > 0:
		party_health = mini(party_max_health, party_health + heal_amount)
		_create_floating_text(party_health_fill.global_position + Vector2(0, -28), "+%d" % heal_amount, Color(0.4, 1.0, 0.5))

	var attacked := false
	var attacked_slots_this_cycle := {}
	for color in BASIC_TILE_KINDS:
		var amount: int = color_counts[color]
		if amount <= 0:
			continue
		var matching_slots := _party_slots_for_color(color)
		if matching_slots.is_empty():
			continue
		var combo_count := maxi(amount - MIN_LINK_LENGTH, 0) + maxi(combo_wave_bonus + gimmick_combo_bonus, 0)
		for slot_index in matching_slots:
			if attacked_slots_this_cycle.has(slot_index):
				continue
			var target_index := _current_target_enemy()
			if target_index == -1:
				break
			attacked = true
			var enemy := enemies[target_index] as Dictionary
			var slot_card := party_slot_cards[slot_index] as Dictionary
			var matched_colors := _matched_colors_for_card(slot_card if slot_card != null else {}, color_counts)
			if matched_colors.is_empty():
				matched_colors.append(color)
			var feedback_color := _feedback_color_for_card(slot_card if slot_card != null else {}, matched_colors, color_counts, enemy)
			var feedback_amount := maxi(_safe_int(color_counts.get(feedback_color, amount), amount), 1)
			var feedback_combo_count := maxi(feedback_amount - MIN_LINK_LENGTH, 0) + maxi(combo_wave_bonus + gimmick_combo_bonus, 0)
			var base_damage := _card_attack_for_matched_colors(slot_card if slot_card != null else {}, matched_colors)
			if base_damage <= 0:
				base_damage = int(DEFAULT_BASE_DAMAGE.get(feedback_color, DEFAULT_BASE_DAMAGE[color]))
			var weakness_hit := _is_color_effective_against_enemy(feedback_color, enemy)
			var damage := _calculate_party_match_damage(base_damage, feedback_amount, feedback_combo_count, damage_multiplier, weakness_hit)
			damage = _apply_rage_passive_to_attack(slot_index, damage)
			attacked_slots_this_cycle[slot_index] = true
			await _animate_party_attack_from_slot(slot_index, feedback_color, target_index, damage, weakness_hit)
			if battle_state == BattleState.VICTORY or battle_state == BattleState.DEFEAT:
				return

	_update_hud()
	if not attacked and heal_amount <= 0:
		_flash_status("")
	elif attacked:
		_flash_status("")

	if _all_enemies_defeated():
		await _handle_stage_clear()
		return

	battle_state = BattleState.PLAYER_INPUT


func _resolve_pvp_duel_rival_cycle_actions(cycle_state: Dictionary) -> void:
	var color_counts: Dictionary = cycle_state["color_counts"]
	var heal_amount: int = cycle_state["heal"]
	var combo_wave_bonus: int = cycle_state.get("combo_wave_bonus", 0)
	var gimmick_combo_bonus: int = cycle_state.get("gimmick_combo_bonus", 0)
	var damage_multiplier: float = float(cycle_state.get("damage_multiplier", 1.0))

	if heal_amount > 0:
		heal_amount = _heal_pvp_duel_rival_slots(heal_amount)
		var anchor := _pvp_duel_rival_anchor()
		if heal_amount > 0:
			_set_pvp_duel_action_summary("%s HEALS %d" % [_pvp_duel_rival_name().to_upper(), heal_amount])
			_create_floating_text(anchor + Vector2(0.0, -28.0), "+%d" % heal_amount, Color(0.52, 1.0, 0.62), 30, BATTLE_FONT, true, 160.0, 0.62)

	var attacked := false
	for color in BASIC_TILE_KINDS:
		var amount: int = color_counts[color]
		if amount <= 0:
			continue
		var attacker_index := _pvp_duel_attacker_index_for_color(color)
		if attacker_index == -1:
			continue
		var attacker := enemies[attacker_index] as Dictionary
		var combo_count := maxi(amount - MIN_LINK_LENGTH, 0) + maxi(combo_wave_bonus + gimmick_combo_bonus, 0)
		var base_damage := maxi(int(attacker.get("damage", attacker.get("raw_damage", DEFAULT_BASE_DAMAGE[color]))), 1)
		var damage := _calculate_party_match_damage(base_damage, amount, combo_count, damage_multiplier, false)
		attacked = true
		_set_pvp_duel_action_summary("%s %s HIT %d" % [_pvp_duel_rival_name().to_upper(), color.to_upper(), damage])
		await _animate_pvp_duel_rival_attack(attacker_index, damage)
		if battle_state == BattleState.DEFEAT:
			return

	_update_hud()
	if not attacked and heal_amount <= 0:
		_set_pvp_duel_action_summary("%s PASSES" % _pvp_duel_rival_name().to_upper())
	_flash_status("" if attacked or heal_amount > 0 else "%s passes." % _pvp_duel_rival_name())
	if battle_state != BattleState.DEFEAT and battle_state != BattleState.VICTORY and battle_state != BattleState.STAGE_TRANSITION:
		battle_state = BattleState.PLAYER_INPUT


func _pvp_duel_attacker_index_for_color(color: String) -> int:
	var fallback := -1
	for enemy_index in enemies.size():
		var enemy := enemies[enemy_index] as Dictionary
		if not _safe_bool(enemy.get("alive", false)):
			continue
		if fallback == -1:
			fallback = enemy_index
		var enemy_color := str(enemy.get("color", enemy.get("element", ""))).strip_edges().to_lower()
		if enemy_color == color:
			return enemy_index
	return fallback


func _pvp_duel_rival_anchor() -> Vector2:
	for enemy_index in enemy_nodes.size():
		if enemy_index < enemies.size() and _safe_bool((enemies[enemy_index] as Dictionary).get("alive", false)):
			var node := enemy_nodes[enemy_index]
			if node != null and node.visible:
				return node.global_position
	return Vector2(440.0, 245.0)


func _animate_pvp_duel_rival_attack(enemy_index: int, damage: int) -> void:
	if enemy_index < 0 or enemy_index >= enemies.size() or enemy_index >= enemy_nodes.size():
		return
	var enemy := enemies[enemy_index] as Dictionary
	var enemy_node := enemy_nodes[enemy_index]
	var original_position := enemy_node.position
	var party_front := _party_front_position()
	var attack_direction := _safe_attack_direction(enemy_node.global_position, party_front, Vector2.LEFT)
	var profile_id := _attack_profile_from_enemy(enemy)
	_set_idle_suspended(enemy_node, true)
	_play_sound(_enemy_attack_sound_for_profile(profile_id), -5.0)
	await _play_enemy_profile_motion(enemy_node, enemy, profile_id, original_position, party_front, attack_direction)
	await _play_party_hit_reaction_from_enemy(attack_direction, profile_id)
	_set_idle_suspended(enemy_node, false)
	if _safe_bool(current_stage_test_tools.get("invincible", false)):
		_flash_status("%s attacks, but invincible test mode blocks it." % _pvp_duel_rival_name())
		return
	var dealt_damage := _apply_party_damage_with_passives(damage, "%s hits for %d." % [_pvp_duel_rival_name(), damage], Color(1.0, 0.82, 0.32))
	if battle_state == BattleState.DEFEAT:
		return
	if dealt_damage > 0 and dealt_damage != damage:
		_flash_status("%s hits for %d." % [_pvp_duel_rival_name(), dealt_damage])
	await get_tree().create_timer(0.16).timeout


func _apply_rage_passive_to_attack(slot_index: int, base_damage: int) -> int:
	if slot_index < 0 or slot_index >= party_slot_cards.size():
		return base_damage
	var card = party_slot_cards[slot_index]
	if card is not Dictionary:
		return base_damage
	for effect_variant in _card_passive_effects(card as Dictionary):
		if effect_variant is not Dictionary:
			continue
		var effect := effect_variant as Dictionary
		if str(effect.get("family", "")) != "rage_proc":
			continue
		var chance := _safe_float(effect.get("chance", 0.0), 0.0)
		if rng.randf() > chance:
			continue
		var bonus_ratio := _safe_float(effect.get("value", 0.0), 0.0)
		var boosted_damage := maxi(int(round(float(base_damage) * (1.0 + bonus_ratio))), 1)
		var anchor := _party_effect_anchor_for_slot(slot_index)
		_create_floating_text(anchor + Vector2(-28.0, -74.0), "RAGE", Color(1.0, 0.34, 0.18), 34, BATTLE_FONT, true, 230.0, 0.8)
		_flash_status("Rage surges.")
		return boosted_damage
	return base_damage


func _play_charge_orb_burst(emitters: Array, aura_slots: Array[int] = []) -> void:
	for emitter in emitters:
		var color: String = emitter["color"]
		var matching_slots := _party_slots_for_color(color)
		if matching_slots.is_empty():
			continue
		for slot_index in matching_slots:
			_spawn_charge_orb(emitter["position"], _party_effect_anchor_for_slot(slot_index) - Vector2(0, 28), _color_for_tile(color))
	if not aura_slots.is_empty():
		var aura_delay := maxf(CHARGE_ORB_DURATION - CHARGE_AURA_TRIGGER_LEAD, 0.0)
		_play_party_charge_slots_after_delay(aura_slots, aura_delay)
	await get_tree().create_timer(CHARGE_ORB_DURATION + 0.04).timeout


func _spawn_charge_orb(start: Vector2, target: Vector2, color: Color) -> void:
	if orb_light_template == null and charge_orb_templates_by_color.is_empty() and charge_orb_texture == null:
		return

	var trail := Line2D.new()
	trail.width = 12.0
	trail.default_color = Color(color.r, color.g, color.b, 0.82)
	trail.joint_mode = Line2D.LINE_JOINT_ROUND
	trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
	trail.end_cap_mode = Line2D.LINE_CAP_ROUND
	trail.z_index = 21
	effects_layer.add_child(trail)

	var color_key := _tile_kind_for_orb_color(color)
	var orb_template := charge_orb_templates_by_color.get(color_key) as Sprite2D
	var orb := orb_template.duplicate() as Sprite2D if orb_template != null else (orb_light_template.duplicate() as Sprite2D if orb_light_template != null else Sprite2D.new())
	if orb.texture == null:
		orb.texture = charge_orb_texture
	orb.modulate = Color(color.r * 1.2, color.g * 1.2, color.b * 1.2, 0.95)
	if orb_template == null and orb_light_template == null:
		orb.scale = Vector2(0.63, 0.63)
	else:
		orb.scale *= 1.5
	orb.z_index = 22
	orb.visible = true
	orb.global_position = start
	effects_layer.add_child(orb)

	var to_target := (target - start).normalized()
	if to_target == Vector2.ZERO:
		to_target = Vector2.UP
	var tangent := Vector2(-to_target.y, to_target.x)
	var arc_side := -1.0 if rng.randf() < 0.5 else 1.0
	var burst_control := Vector2.ZERO
	var magnet_control := Vector2.ZERO
	if rng.randf() < 0.4:
		var downward_scatter := Vector2(rng.randf_range(-42.0, 42.0), rng.randf_range(84.0, 156.0))
		burst_control = start + downward_scatter + tangent * arc_side * rng.randf_range(22.0, 56.0)
		magnet_control = start.lerp(target, 0.54) + tangent * -arc_side * rng.randf_range(64.0, 116.0) - to_target * rng.randf_range(18.0, 44.0)
	else:
		var burst_scatter := Vector2(rng.randf_range(-26.0, 26.0), rng.randf_range(-34.0, 18.0))
		burst_control = start - to_target * rng.randf_range(52.0, 96.0) + tangent * arc_side * rng.randf_range(54.0, 102.0) + burst_scatter
		magnet_control = start.lerp(target, 0.58) + tangent * -arc_side * rng.randf_range(48.0, 88.0) + to_target * rng.randf_range(34.0, 70.0)
	var history: Array[Vector2] = []
	var tween := create_tween()
	tween.tween_method(_update_charge_orb.bind(orb, trail, start, burst_control, magnet_control, target, history), 0.0, 1.0, CHARGE_ORB_DURATION)
	tween.finished.connect(func() -> void:
		if is_instance_valid(orb):
			var flash := create_tween()
			flash.parallel().tween_property(orb, "scale", orb.scale * 1.18, 0.08)
			flash.parallel().tween_property(orb, "modulate:a", 0.0, 0.08)
			flash.finished.connect(func() -> void:
				if is_instance_valid(orb):
					orb.queue_free()
			)
		if is_instance_valid(trail):
			trail.queue_free()
	)


func _tile_kind_for_orb_color(color: Color) -> String:
	var best_kind := TILE_RED
	var best_distance := INF
	for kind in BASIC_TILE_KINDS:
		var reference := _color_for_tile(kind)
		var distance := absf(reference.r - color.r) + absf(reference.g - color.g) + absf(reference.b - color.b)
		if distance < best_distance:
			best_distance = distance
			best_kind = kind
	return best_kind


func _update_charge_orb(progress: float, orb: Sprite2D, trail: Line2D, start: Vector2, burst_control: Vector2, magnet_control: Vector2, target: Vector2, history: Array) -> void:
	if not is_instance_valid(orb) or not is_instance_valid(trail):
		return

	var inverse := 1.0 - progress
	var point := inverse * inverse * inverse * start
	point += 3.0 * inverse * inverse * progress * burst_control
	point += 3.0 * inverse * progress * progress * magnet_control
	point += progress * progress * progress * target
	orb.global_position = point
	history.append(point)
	if history.size() > 20:
		history.pop_front()
	trail.clear_points()
	for p in history:
		trail.add_point(p)
	trail.width = lerpf(13.5, 4.8, progress)


func _current_target_enemy() -> int:
	if targeted_enemy_index != -1 and targeted_enemy_index < enemies.size() and enemies[targeted_enemy_index]["alive"]:
		return targeted_enemy_index

	var living_indices: Array[int] = []
	for index in enemies.size():
		if not enemies[index]["alive"]:
			continue
		living_indices.append(index)
	if living_indices.is_empty():
		return -1
	return living_indices[rng.randi_range(0, living_indices.size() - 1)]


func _is_color_effective_against_enemy(color: String, enemy: Dictionary) -> bool:
	return _enemy_weakness_color(enemy) == color


func _enemy_weakness_color(enemy: Dictionary) -> String:
	return String(WEAKNESS_COLOR_BY_VALUE.get(int(enemy.get("weakness", 0)), ""))


func _pvp_duel_next_living_target_from(defeated_index: int) -> int:
	if enemies.is_empty():
		return -1
	var start_index := clampi(defeated_index + 1, 0, enemies.size())
	for offset in enemies.size():
		var enemy_index := (start_index + offset) % enemies.size()
		var enemy := enemies[enemy_index] as Dictionary
		if _safe_bool(enemy.get("alive", false)) and int(enemy.get("health", 0)) > 0:
			return enemy_index
	return -1


func _record_guild_battle_enemy_damage(enemy: Dictionary, amount: int) -> void:
	if str(battle_config.get("mode_tag", "")).strip_edges().to_lower() != "guild":
		return
	var applied := maxi(amount, 0)
	if applied <= 0:
		return
	guild_battle_damage_dealt += applied
	if _safe_bool(enemy.get("guild_boss", false)) or _current_stage_is_boss():
		guild_battle_boss_damage_dealt += applied


func _mark_enemy_defeated(target_index: int) -> void:
	if target_index < 0 or target_index >= enemies.size():
		return
	var enemy := enemies[target_index]
	var target_node := enemy_nodes[target_index]
	last_defeated_enemy_global_position = target_node.global_position
	has_last_defeated_enemy_position = true
	enemy["alive"] = false
	target_node.visible = false
	enemy_fill_nodes[target_index].visible = false
	enemy_bar_nodes[target_index].visible = false
	enemy_timer_labels[target_index].visible = false
	enemy_target_labels[target_index].visible = false
	enemy_name_labels[target_index].visible = false
	if use_legacy_random_chests and rng.randf() < 0.45:
		chest_count += 1
		_play_sound(SOUND_CHEST, -6.0)
		_create_floating_text(target_node.global_position + Vector2(-15, -112), "CHEST", Color(1.0, 0.85, 0.3))
	enemies[target_index] = enemy
	if targeted_enemy_index == target_index:
		targeted_enemy_index = -1
		if pvp_duel_enabled:
			var next_target := _pvp_duel_next_living_target_from(target_index)
			var action_text := "%s KO" % _pvp_duel_slot_label(target_index, enemy)
			if next_target != -1:
				targeted_enemy_index = next_target
				action_text = "%s / FOCUS %s" % [action_text, _pvp_duel_slot_label(next_target, enemies[next_target] as Dictionary)]
				if next_target < enemy_nodes.size() and enemy_nodes[next_target] != null:
					_create_floating_text(enemy_nodes[next_target].global_position + Vector2(-34.0, -86.0), "TARGET", Color(1.0, 0.94, 0.42), 18, BATTLE_FONT, true, 104.0, 0.48)
			_set_pvp_duel_action_summary(action_text)


func _profile_color(profile_id: int) -> Color:
	return ATTACK_PROFILE_COLOR.get(profile_id, Color(1.0, 0.92, 0.7, 0.94))


func _safe_attack_direction(from_position: Vector2, to_position: Vector2, fallback: Vector2 = Vector2.RIGHT) -> Vector2:
	var direction := to_position - from_position
	if direction.length_squared() <= 0.001:
		return fallback.normalized()
	return direction.normalized()


func _global_to_parent_local(node: Node2D, global_position: Vector2) -> Vector2:
	var parent := node.get_parent() as Node2D
	if parent == null:
		return global_position
	return parent.to_local(global_position)


func _attack_fx_texture(spec: Dictionary) -> Texture2D:
	var sheet := spec.get("sheet", null) as Texture2D
	var region: Rect2 = spec.get("region", Rect2())
	if sheet == null or region.size.x <= 0.0 or region.size.y <= 0.0:
		return null
	var cache_key := "%s:%s" % [sheet.resource_path, str(region)]
	if attack_fx_texture_cache.has(cache_key):
		return attack_fx_texture_cache[cache_key] as Texture2D
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = region
	attack_fx_texture_cache[cache_key] = atlas
	return atlas


func _attack_projectile_texture_for_profile(profile_id: int) -> Texture2D:
	var spec: Dictionary = ATTACK_PROJECTILE_FX_BY_PROFILE.get(profile_id, {})
	return _attack_fx_texture(spec)


func _attack_projectile_scale_for_profile(profile_id: int, fallback: float) -> float:
	var spec: Dictionary = ATTACK_PROJECTILE_FX_BY_PROFILE.get(profile_id, {})
	return float(spec.get("scale", fallback))


func _attack_projectile_uses_tint(profile_id: int) -> bool:
	var spec: Dictionary = ATTACK_PROJECTILE_FX_BY_PROFILE.get(profile_id, {})
	return _safe_bool(spec.get("tint", true))


func _attack_projectile_rotation_offset_for_profile(profile_id: int) -> float:
	var spec: Dictionary = ATTACK_PROJECTILE_FX_BY_PROFILE.get(profile_id, {})
	return float(spec.get("rotation_offset", 0.0))


func _cache_party_entrance_effect_templates() -> void:
	party_entrance_effects_by_profile.clear()
	var source_root := PARTY_ANIMATION_TEMPLATE_SCENE.instantiate()
	if source_root == null:
		return
	for profile_id in PARTY_ENTRANCE_EFFECT_NODE_HINTS.keys():
		var group := _find_party_entrance_effect_group(source_root, PARTY_ENTRANCE_EFFECT_NODE_HINTS.get(profile_id, []))
		if group == null:
			continue
		var reference_position := _party_entrance_reference_position(group)
		var frames := _party_entrance_frame_specs_from_group(group, reference_position)
		if not frames.is_empty():
			party_entrance_effects_by_profile[int(profile_id)] = frames
	source_root.free()


func _find_party_entrance_effect_group(root: Node, name_hints: Array) -> Node:
	for child in root.get_children():
		var child_node := child as Node
		if child_node == null:
			continue
		var child_name := String(child_node.name).to_lower()
		for hint_variant in name_hints:
			var hint := String(hint_variant).to_lower()
			if hint != "" and child_name.contains(hint):
				return child_node
		var nested := _find_party_entrance_effect_group(child_node, name_hints)
		if nested != null:
			return nested
	return null


func _party_entrance_reference_position(group: Node) -> Vector2:
	var fallback_position := Vector2.ZERO
	var has_fallback := false
	for child in group.get_children():
		var sprite := child as Sprite2D
		if sprite == null:
			continue
		var child_name := String(sprite.name).to_lower()
		if child_name.contains("size") or child_name.contains("unit test"):
			return sprite.position
		if not has_fallback:
			fallback_position = sprite.position
			has_fallback = true
	return fallback_position


func _party_entrance_frame_specs_from_group(group: Node, reference_position: Vector2) -> Array:
	var frames: Array = []
	for child in group.get_children():
		var sprite := child as Sprite2D
		if sprite == null or sprite.texture == null:
			continue
		var child_name := String(sprite.name).to_lower()
		if not child_name.contains("frame") or child_name.contains("size"):
			continue
		frames.append({
			"texture": sprite.texture,
			"offset": sprite.position - reference_position,
			"scale": sprite.scale,
			"rotation": sprite.rotation,
			"flip_h": sprite.flip_h,
			"flip_v": sprite.flip_v,
			"centered": sprite.centered,
			"sprite_offset": sprite.offset,
			"modulate": sprite.modulate,
		})
	return frames


func _party_entrance_effect_start_delay(profile_id: int, base_delay: float) -> float:
	match profile_id:
		ATTACK_PROFILE_WARRIOR:
			return base_delay + OPENING_PARTY_INTRO_DURATION * 0.58
		ATTACK_PROFILE_ARCHER:
			return base_delay + OPENING_PARTY_INTRO_DURATION * 0.42
		ATTACK_PROFILE_MAGE, ATTACK_PROFILE_THIEF:
			return base_delay + 0.04
		_:
			return base_delay


func _play_party_entrance_effect(profile_id: int, anchor_global_position: Vector2, anchor_global_scale: Vector2, delay: float) -> void:
	if effects_layer == null:
		return
	var frame_specs: Array = party_entrance_effects_by_profile.get(profile_id, [])
	if frame_specs.is_empty():
		return

	var effect_root := Node2D.new()
	effect_root.name = "PartyEntranceEffect"
	effect_root.global_position = anchor_global_position
	effect_root.scale = Vector2(maxf(absf(anchor_global_scale.x), 0.01), maxf(absf(anchor_global_scale.y), 0.01)) * PARTY_ENTRANCE_EFFECT_SCALE_MULTIPLIER
	effect_root.modulate = Color.WHITE
	effect_root.visible = false
	effect_root.z_index = 42
	effects_layer.add_child(effect_root)

	var frame_nodes: Array[Sprite2D] = []
	for frame_spec_variant in frame_specs:
		if frame_spec_variant is not Dictionary:
			continue
		var frame_spec := frame_spec_variant as Dictionary
		var texture := frame_spec.get("texture", null) as Texture2D
		if texture == null:
			continue
		var sprite := Sprite2D.new()
		sprite.texture = texture
		sprite.position = frame_spec.get("offset", Vector2.ZERO)
		sprite.scale = frame_spec.get("scale", Vector2.ONE)
		sprite.rotation = float(frame_spec.get("rotation", 0.0))
		sprite.flip_h = _safe_bool(frame_spec.get("flip_h", false))
		sprite.flip_v = _safe_bool(frame_spec.get("flip_v", false))
		sprite.centered = _safe_bool(frame_spec.get("centered", true))
		sprite.offset = frame_spec.get("sprite_offset", Vector2.ZERO)
		sprite.modulate = frame_spec.get("modulate", Color.WHITE)
		sprite.visible = false
		effect_root.add_child(sprite)
		frame_nodes.append(sprite)

	if frame_nodes.is_empty():
		effect_root.queue_free()
		return

	var tween := create_tween()
	if delay > 0.0:
		tween.tween_interval(delay)
	tween.tween_callback(func() -> void:
		if is_instance_valid(effect_root):
			effect_root.visible = true
	)
	for frame_index in frame_nodes.size():
		tween.tween_callback(_show_party_entrance_effect_frame.bind(frame_nodes, frame_index))
		tween.tween_interval(PARTY_ENTRANCE_EFFECT_FRAME_TIME)
	tween.tween_property(effect_root, "modulate:a", 0.0, 0.08)
	tween.finished.connect(func() -> void:
		if is_instance_valid(effect_root):
			effect_root.queue_free()
	)


func _show_party_entrance_effect_frame(frame_nodes: Array, frame_index: int) -> void:
	for index in frame_nodes.size():
		var node := frame_nodes[index] as Sprite2D
		if is_instance_valid(node):
			node.visible = index == frame_index


func _spawn_attack_profile_impact(effect_global_position: Vector2, profile_id: int, attack_direction: Vector2, color: Color, duration: float = 0.22) -> bool:
	if effects_layer == null:
		return false
	var spec: Dictionary = ATTACK_IMPACT_FX_BY_PROFILE.get(profile_id, {})
	if spec.has("frames"):
		return _spawn_attack_profile_animated_impact(effect_global_position, spec, attack_direction, color, duration)
	var texture := _attack_fx_texture(spec)
	if texture == null:
		return false
	var impact := Sprite2D.new()
	impact.texture = texture
	impact.centered = true
	impact.global_position = effect_global_position
	impact.rotation = attack_direction.angle() + float(spec.get("rotation_offset", 0.0))
	var base_scale := Vector2.ONE * float(spec.get("scale", 1.0))
	impact.scale = base_scale * 0.82
	impact.modulate = color if _safe_bool(spec.get("tint", false)) else Color.WHITE
	impact.z_index = 36
	effects_layer.add_child(impact)
	var tween := create_tween()
	tween.parallel().tween_property(impact, "scale", base_scale * 1.24, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(impact, "modulate:a", 0.0, duration)
	tween.finished.connect(func() -> void:
		if is_instance_valid(impact):
			impact.queue_free()
	)
	return true


func _spawn_attack_profile_animated_impact(effect_global_position: Vector2, spec: Dictionary, attack_direction: Vector2, color: Color, duration: float = 0.22) -> bool:
	var frame_specs: Array = spec.get("frames", [])
	if frame_specs.is_empty():
		return false

	var impact_root := Node2D.new()
	impact_root.global_position = effect_global_position
	impact_root.scale = Vector2.ONE * float(spec.get("scale", 1.0))
	if _safe_bool(spec.get("rotate_to_direction", false)):
		impact_root.rotation = attack_direction.angle() + float(spec.get("rotation_offset", 0.0))
	impact_root.modulate = color if _safe_bool(spec.get("tint", false)) else Color.WHITE
	impact_root.z_index = 36
	effects_layer.add_child(impact_root)

	var frame_nodes: Array = []
	for frame_spec in frame_specs:
		var parts: Array = []
		if frame_spec is Dictionary and frame_spec.has("parts"):
			parts = frame_spec.get("parts", [])
		else:
			parts = [frame_spec]

		var part_nodes: Array[Sprite2D] = []
		for part_spec in parts:
			if not part_spec is Dictionary:
				continue
			var texture := _attack_fx_texture(part_spec)
			if texture == null:
				continue
			var sprite := Sprite2D.new()
			sprite.texture = texture
			sprite.centered = true
			sprite.position = part_spec.get("offset", Vector2.ZERO)
			sprite.rotation = float(part_spec.get("rotation", 0.0))
			sprite.scale = Vector2.ONE * float(part_spec.get("scale", 1.0))
			sprite.visible = false
			impact_root.add_child(sprite)
			part_nodes.append(sprite)
		frame_nodes.append(part_nodes)

	if frame_nodes.is_empty():
		impact_root.queue_free()
		return false

	var frame_time := maxf(duration / float(frame_nodes.size()), 0.035)
	_show_attack_impact_frame(frame_nodes, 0)
	var tween := create_tween()
	for frame_index in range(frame_nodes.size()):
		tween.tween_callback(_show_attack_impact_frame.bind(frame_nodes, frame_index))
		tween.tween_interval(frame_time)
	tween.tween_property(impact_root, "modulate:a", 0.0, 0.045)
	tween.finished.connect(func() -> void:
		if is_instance_valid(impact_root):
			impact_root.queue_free()
	)
	return true


func _show_attack_impact_frame(frame_nodes: Array, frame_index: int) -> void:
	for index in range(frame_nodes.size()):
		var visible := index == frame_index
		for node in frame_nodes[index]:
			if is_instance_valid(node):
				node.visible = visible


func _spawn_attack_impact(effect_global_position: Vector2, color: Color, radius: float = 26.0, duration: float = 0.22) -> void:
	if effects_layer == null:
		return
	var impact := Sprite2D.new()
	impact.texture = charge_orb_texture if charge_orb_texture != null else _build_charge_orb_texture()
	impact.centered = true
	impact.global_position = effect_global_position
	impact.modulate = color
	impact.scale = Vector2.ONE * maxf(radius / 24.0, 0.4)
	impact.z_index = 35
	effects_layer.add_child(impact)
	var tween := create_tween()
	tween.parallel().tween_property(impact, "scale", impact.scale * 2.15, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(impact, "modulate:a", 0.0, duration)
	tween.finished.connect(func() -> void:
		if is_instance_valid(impact):
			impact.queue_free()
	)


func _spawn_attack_slash(start_global: Vector2, end_global: Vector2, color: Color, width: float = 12.0, duration: float = 0.18) -> void:
	if effects_layer == null:
		return
	var slash := Line2D.new()
	slash.width = width
	slash.default_color = color
	slash.joint_mode = Line2D.LINE_JOINT_ROUND
	slash.begin_cap_mode = Line2D.LINE_CAP_ROUND
	slash.end_cap_mode = Line2D.LINE_CAP_ROUND
	slash.z_index = 34
	slash.add_point(effects_layer.to_local(start_global))
	slash.add_point(effects_layer.to_local(end_global))
	effects_layer.add_child(slash)
	var tween := create_tween()
	tween.parallel().tween_property(slash, "width", 1.0, duration)
	tween.parallel().tween_property(slash, "modulate:a", 0.0, duration)
	tween.finished.connect(func() -> void:
		if is_instance_valid(slash):
			slash.queue_free()
	)


func _spawn_attack_projectile(start_global: Vector2, target_global: Vector2, color: Color, duration: float = 0.34, arc_height: float = 0.0, width: float = 8.0, projectile_texture: Texture2D = null, projectile_scale: float = 0.48, rotation_offset: float = 0.0, tint_projectile: bool = true, impact_profile_id: int = 0) -> void:
	if effects_layer == null:
		return
	var trail: Line2D = null

	var projectile := Sprite2D.new()
	projectile.texture = projectile_texture if projectile_texture != null else (charge_orb_texture if charge_orb_texture != null else _build_charge_orb_texture())
	projectile.centered = true
	projectile.global_position = start_global
	projectile.modulate = color if tint_projectile else Color.WHITE
	projectile.scale = Vector2.ONE * projectile_scale
	projectile.rotation = _safe_attack_direction(start_global, target_global).angle() + rotation_offset
	projectile.z_index = 32
	effects_layer.add_child(projectile)

	var tween := create_tween()
	tween.tween_method(_update_attack_projectile.bind(projectile, trail, start_global, target_global, arc_height, rotation_offset), 0.0, 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.finished.connect(func() -> void:
		if is_instance_valid(projectile):
			projectile.queue_free()
		if is_instance_valid(trail):
			trail.queue_free()
		if impact_profile_id != 0:
			var impact_direction := _safe_attack_direction(start_global, target_global)
			if not _spawn_attack_profile_impact(target_global, impact_profile_id, impact_direction, color, 0.2):
				_spawn_attack_impact(target_global, color, 26.0, 0.18)
		else:
			_spawn_attack_impact(target_global, color, 26.0, 0.18)
	)
	await tween.finished


func _update_attack_projectile(progress: float, projectile: Sprite2D, trail: Line2D, start_global: Vector2, target_global: Vector2, arc_height: float, rotation_offset: float = 0.0) -> void:
	var base_position := start_global.lerp(target_global, progress)
	var arc_offset := Vector2(0.0, -sin(progress * PI) * arc_height)
	var current_global_position := base_position + arc_offset
	if is_instance_valid(projectile):
		projectile.global_position = current_global_position
		var next_progress := minf(progress + 0.03, 1.0)
		var next_position := start_global.lerp(target_global, next_progress) + Vector2(0.0, -sin(next_progress * PI) * arc_height)
		var tangent := next_position - current_global_position
		if tangent.length_squared() > 0.001:
			projectile.rotation = tangent.angle() + rotation_offset
	if is_instance_valid(trail):
		trail.clear_points()
		trail.add_point(effects_layer.to_local(start_global))
		trail.add_point(effects_layer.to_local(current_global_position))


func _play_target_hit_reaction(target_node: Sprite2D, attack_direction: Vector2, original_position: Vector2, original_scale: Vector2, profile_id: int) -> void:
	var hit_color := _profile_color(profile_id)
	var hit_tween := create_tween()
	hit_tween.parallel().tween_property(target_node, "position", original_position + attack_direction * 10.0, 0.05)
	hit_tween.parallel().tween_property(target_node, "scale", original_scale * 1.08, 0.08)
	hit_tween.parallel().tween_property(target_node, "modulate", Color(1.0, maxf(hit_color.g, 0.45), maxf(hit_color.b, 0.45), 1.0), 0.08)
	await hit_tween.finished

	var recoil_tween := create_tween()
	recoil_tween.parallel().tween_property(target_node, "position", original_position - attack_direction * 12.0, 0.1)
	recoil_tween.parallel().tween_property(target_node, "modulate", Color.WHITE, 0.1)
	recoil_tween.parallel().tween_property(target_node, "scale", original_scale, 0.1)
	await recoil_tween.finished


func _play_party_attack_profile_motion(party_node: Sprite2D, target_node: Sprite2D, profile_id: int) -> void:
	if party_node == null or target_node == null:
		return
	var original_position := party_node.position
	var original_scale := party_node.scale
	var original_modulate := party_node.modulate
	var direction := _safe_attack_direction(party_node.global_position, target_node.global_position)
	var color := _profile_color(profile_id)
	match profile_id:
		ATTACK_PROFILE_WARRIOR:
			var strike_global := target_node.global_position - direction * 58.0 + Vector2(0.0, 6.0)
			var strike_position := _global_to_parent_local(party_node, strike_global)
			var windup_position := original_position - direction * 22.0 + Vector2(0.0, -8.0)
			var warrior_lunge_tween := create_tween()
			warrior_lunge_tween.tween_property(party_node, "position", windup_position, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			warrior_lunge_tween.tween_property(party_node, "position", strike_position, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			await warrior_lunge_tween.finished
			if not _spawn_attack_profile_impact(target_node.global_position + Vector2(0.0, -24.0), profile_id, direction, color, 0.24):
				_spawn_attack_slash(target_node.global_position + Vector2(-34.0, -48.0), target_node.global_position + Vector2(34.0, 28.0), color, 17.0, 0.2)
			await get_tree().create_timer(0.08).timeout
			var return_tween := create_tween()
			return_tween.tween_property(party_node, "position", original_position, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			await return_tween.finished
		ATTACK_PROFILE_MAGE:
			var mage_projectile := _attack_projectile_texture_for_profile(profile_id)
			var mage_scale := _attack_projectile_scale_for_profile(profile_id, 0.36)
			var mage_rotation_offset := _attack_projectile_rotation_offset_for_profile(profile_id)
			var cast_tween := create_tween()
			cast_tween.parallel().tween_property(party_node, "scale", original_scale * 1.08, 0.12)
			cast_tween.parallel().tween_property(party_node, "modulate", Color(0.72, 0.9, 1.0, original_modulate.a), 0.12)
			await cast_tween.finished
			await _spawn_attack_projectile(party_node.global_position + Vector2(0.0, -42.0), target_node.global_position + Vector2(0.0, -28.0), color, 0.38, 20.0, 6.0, mage_projectile, mage_scale, mage_rotation_offset, _attack_projectile_uses_tint(profile_id), profile_id)
		ATTACK_PROFILE_ARCHER:
			var arrow_projectile := _attack_projectile_texture_for_profile(profile_id)
			var arrow_scale := _attack_projectile_scale_for_profile(profile_id, 0.32)
			var arrow_rotation_offset := _attack_projectile_rotation_offset_for_profile(profile_id)
			var aim_tween := create_tween()
			aim_tween.tween_property(party_node, "position", original_position - direction * 8.0 + Vector2(0.0, -4.0), 0.1)
			await aim_tween.finished
			await _spawn_attack_projectile(party_node.global_position + Vector2(0.0, -34.0), target_node.global_position + Vector2(0.0, -18.0), color, 0.42, 88.0, 4.5, arrow_projectile, arrow_scale, arrow_rotation_offset, _attack_projectile_uses_tint(profile_id), profile_id)
		ATTACK_PROFILE_THIEF:
			var thief_strike_global := target_node.global_position - direction * 46.0 + Vector2(0.0, 4.0)
			var thief_strike_position := _global_to_parent_local(party_node, thief_strike_global)
			var feint_position := original_position + Vector2(-18.0, -10.0)
			var dash_tween := create_tween()
			dash_tween.parallel().tween_property(party_node, "modulate", Color(0.18, 0.16, 0.12, original_modulate.a), 0.06)
			dash_tween.parallel().tween_property(party_node, "position", feint_position, 0.06)
			dash_tween.tween_property(party_node, "position", thief_strike_position, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			await dash_tween.finished
			if not _spawn_attack_profile_impact(target_node.global_position + Vector2(0.0, -24.0), profile_id, direction, color, 0.2):
				_spawn_attack_slash(target_node.global_position + Vector2(-28.0, -44.0), target_node.global_position + Vector2(28.0, 22.0), color, 15.0, 0.2)
			await get_tree().create_timer(0.08).timeout
			var thief_return_tween := create_tween()
			thief_return_tween.parallel().tween_property(party_node, "modulate", original_modulate, 0.16)
			thief_return_tween.parallel().tween_property(party_node, "position", original_position, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			await thief_return_tween.finished
		ATTACK_PROFILE_FIRE:
			_spawn_attack_profile_impact(target_node.global_position + Vector2(0.0, -22.0), profile_id, direction, color, 0.24)
			var fire_tween := create_tween()
			fire_tween.tween_property(party_node, "position", original_position + direction * 36.0, 0.18)
			fire_tween.tween_property(party_node, "position", original_position, 0.16)
			await fire_tween.finished
		ATTACK_PROFILE_GUN:
			for shot_index in range(3):
				var offset := Vector2(0.0, -26.0 + float(shot_index) * 13.0)
				_spawn_attack_slash(party_node.global_position + offset, target_node.global_position + offset * 0.35, color, 6.5, 0.16)
				await get_tree().create_timer(0.055).timeout
		ATTACK_PROFILE_BEAST:
			var beast_tween := create_tween()
			beast_tween.tween_property(party_node, "position", original_position + direction * 34.0 + Vector2(0.0, -16.0), 0.16)
			beast_tween.tween_property(party_node, "position", original_position + direction * 46.0, 0.08)
			beast_tween.tween_property(party_node, "position", original_position, 0.18)
			await beast_tween.finished
		_:
			var lunge_tween := create_tween()
			lunge_tween.tween_property(party_node, "position", original_position + direction * 34.0 + Vector2(0.0, -10.0), 0.14)
			lunge_tween.tween_property(party_node, "position", original_position, 0.16)
			await lunge_tween.finished
	party_node.position = original_position
	party_node.scale = original_scale
	party_node.modulate = original_modulate


func _pvp_duel_living_slot_indices_from(target_index: int) -> Array[int]:
	var result: Array[int] = []
	if enemies.is_empty():
		return result
	var safe_target := clampi(target_index, 0, enemies.size() - 1)
	for offset in enemies.size():
		var enemy_index := (safe_target + offset) % enemies.size()
		var enemy := enemies[enemy_index] as Dictionary
		if _safe_bool(enemy.get("alive", false)) and int(enemy.get("health", 0)) > 0:
			result.append(enemy_index)
	return result


func _pvp_duel_slot_health_total() -> int:
	var total := 0
	for enemy in enemies:
		var enemy_dict := enemy as Dictionary
		if not _safe_bool(enemy_dict.get("alive", false)):
			continue
		total += maxi(int(enemy_dict.get("health", 0)), 0)
	return total


func _sync_pvp_duel_rival_health_from_slots() -> void:
	if not pvp_duel_enabled:
		return
	pvp_duel_rival_health = clampi(_pvp_duel_slot_health_total(), 0, maxi(pvp_duel_rival_max_health, 1))


func _apply_pvp_duel_slot_damage_with_spill(target_index: int, damage: int) -> Dictionary:
	var remaining := maxi(damage, 0)
	var damage_by_slot := {}
	var defeated_indices: Array[int] = []
	if not pvp_duel_enabled or remaining <= 0:
		return {
			"damage_by_slot": damage_by_slot,
			"defeated_indices": defeated_indices,
			"team_defeated": pvp_duel_rival_health <= 0,
		}
	for enemy_index in _pvp_duel_living_slot_indices_from(target_index):
		if remaining <= 0:
			break
		var enemy := enemies[enemy_index] as Dictionary
		var current_health := maxi(int(enemy.get("health", 0)), 0)
		if current_health <= 0:
			continue
		var applied := mini(current_health, remaining)
		enemy["health"] = current_health - applied
		enemies[enemy_index] = enemy
		damage_by_slot[enemy_index] = applied
		remaining -= applied
		if int(enemy.get("health", 0)) <= 0 and not defeated_indices.has(enemy_index):
			defeated_indices.append(enemy_index)
	_sync_pvp_duel_rival_health_from_slots()
	pvp_duel_last_defeated_slots = defeated_indices.duplicate()
	return {
		"damage_by_slot": damage_by_slot,
		"defeated_indices": defeated_indices,
		"team_defeated": pvp_duel_rival_health <= 0 or _pvp_duel_all_rival_slots_defeated(),
	}


func _heal_pvp_duel_rival_slots(amount: int) -> int:
	var remaining := maxi(amount, 0)
	var healed := 0
	if remaining <= 0:
		return 0
	var candidates: Array[int] = []
	for enemy_index in enemies.size():
		var enemy := enemies[enemy_index] as Dictionary
		if not _safe_bool(enemy.get("alive", false)):
			continue
		var current_health := maxi(int(enemy.get("health", 0)), 0)
		var max_health := maxi(int(enemy.get("max_health", 1)), 1)
		if current_health > 0 and current_health < max_health:
			candidates.append(enemy_index)
	candidates.sort_custom(func(a: int, b: int) -> bool:
		var enemy_a := enemies[a] as Dictionary
		var enemy_b := enemies[b] as Dictionary
		var ratio_a := float(int(enemy_a.get("health", 0))) / float(maxi(int(enemy_a.get("max_health", 1)), 1))
		var ratio_b := float(int(enemy_b.get("health", 0))) / float(maxi(int(enemy_b.get("max_health", 1)), 1))
		return ratio_a < ratio_b
	)
	for enemy_index in candidates:
		if remaining <= 0:
			break
		var enemy := enemies[enemy_index] as Dictionary
		var current_health := maxi(int(enemy.get("health", 0)), 0)
		var max_health := maxi(int(enemy.get("max_health", 1)), 1)
		var applied := mini(max_health - current_health, remaining)
		if applied <= 0:
			continue
		enemy["health"] = current_health + applied
		enemies[enemy_index] = enemy
		remaining -= applied
		healed += applied
	_sync_pvp_duel_rival_health_from_slots()
	return healed


func _play_pvp_duel_rival_down_animation(enemy_index: int) -> void:
	if enemy_index < 0 or enemy_index >= enemy_nodes.size():
		return
	var target_node := enemy_nodes[enemy_index]
	if target_node == null or not target_node.visible:
		return
	var original_position := target_node.position
	var original_scale := target_node.scale
	var original_modulate := target_node.modulate
	_play_sound(SOUND_TILE_BREAK, -7.5)
	_create_floating_text(target_node.global_position + Vector2(-28.0, -72.0), "DOWN", Color(1.0, 0.82, 0.24), 34, BATTLE_FONT, true, 172.0, 0.68)
	target_node.modulate = Color(1.0, 0.5, 0.42, 1.0)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(target_node, "scale", original_scale * 1.16, 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(target_node, "position", original_position + Vector2(0.0, -10.0), 0.09)
	tween.chain().tween_property(target_node, "scale", original_scale * 0.72, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(target_node, "position", original_position + Vector2(0.0, 18.0), 0.18)
	tween.parallel().tween_property(target_node, "modulate:a", 0.0, 0.18)
	await tween.finished
	target_node.position = original_position
	target_node.scale = original_scale
	target_node.modulate = original_modulate


func _animate_party_attack_from_slot(slot_index: int, color: String, target_index: int, damage: int, weakness_hit: bool = false) -> void:
	var party_node := _party_node_for_slot(slot_index)
	var target_node := enemy_nodes[target_index]
	var enemy := enemies[target_index]
	var original_party_position := party_node.position if party_node != null else Vector2.ZERO
	var original_target_position := target_node.position
	var original_scale := target_node.scale
	var profile_id := _attack_profile_for_party_slot(slot_index, color)
	if party_node != null:
		_set_idle_suspended(party_node, true)
	_set_idle_suspended(target_node, true)
	_play_sound(_attack_sound_for_party_slot(slot_index, color), -4.0)

	if party_node != null:
		await _play_party_attack_profile_motion(party_node, target_node, profile_id)

	var attack_direction := _safe_attack_direction(party_node.global_position if party_node != null else target_node.global_position - Vector2.RIGHT, target_node.global_position)
	await _play_target_hit_reaction(target_node, attack_direction, original_target_position, original_scale, profile_id)

	var pvp_damage_result: Dictionary = {}
	if pvp_duel_enabled and pvp_duel_turn_owner == "player":
		pvp_damage_result = _apply_pvp_duel_slot_damage_with_spill(target_index, damage)
		enemy = enemies[target_index]
	else:
		var current_health := maxi(int(enemy.get("health", 0)), 0)
		var applied_damage := mini(current_health, maxi(damage, 0))
		enemy["health"] = max(current_health - damage, 0)
		_record_guild_battle_enemy_damage(enemy, applied_damage)
		_worldboss_raid_record_enemy_damage(enemy, damage, applied_damage)
	if pvp_damage_result.is_empty():
		_create_enemy_damage_number(target_node, damage, _profile_color(profile_id))
	else:
		var damage_by_slot: Dictionary = pvp_damage_result.get("damage_by_slot", {})
		var target_damage := int(damage_by_slot.get(target_index, 0))
		if target_damage > 0:
			_create_enemy_damage_number(target_node, target_damage, _profile_color(profile_id))
		for spill_key in damage_by_slot.keys():
			var spill_index := int(spill_key)
			if spill_index == target_index or spill_index < 0 or spill_index >= enemy_nodes.size():
				continue
			var spill_node := enemy_nodes[spill_index]
			if spill_node != null and spill_node.visible:
				_create_enemy_damage_number(spill_node, int(damage_by_slot.get(spill_key, 0)), _profile_color(profile_id), 0.92)
	if passive_hp_drain_ratio > 0.0 and damage > 0:
		var drain_heal := maxi(int(round(float(damage) * passive_hp_drain_ratio)), 1)
		party_health = mini(party_max_health, party_health + drain_heal)
		_create_floating_text(_party_damage_anchor() + Vector2(0.0, -36.0), "+%d" % drain_heal, Color(0.48, 1.0, 0.64), 28, BATTLE_FONT, true, 170.0, 0.64)
	if weakness_hit:
		_create_floating_text(target_node.global_position + Vector2(-8, -58), "WEAK!", Color(1.0, 0.88, 0.3))
	target_node.modulate = Color.WHITE
	target_node.scale = original_scale
	target_node.position = original_target_position
	if party_node != null:
		party_node.position = original_party_position
		_set_idle_suspended(party_node, false)
	_set_idle_suspended(target_node, false)

	if not pvp_damage_result.is_empty():
		var defeated_indices: Array[int] = _typed_int_array(pvp_damage_result.get("defeated_indices", []))
		for defeated_index in defeated_indices:
			if defeated_index < 0 or defeated_index >= enemies.size():
				continue
			var defeated_enemy := (enemies[defeated_index] as Dictionary).duplicate(true)
			await _play_pvp_duel_rival_down_animation(defeated_index)
			_mark_enemy_defeated(defeated_index)
			await _play_enemy_defeat_quote_if_any(defeated_index, defeated_enemy)
			if battle_state == BattleState.VICTORY or battle_state == BattleState.DEFEAT:
				return
		if _safe_bool(pvp_damage_result.get("team_defeated", false)) or _pvp_duel_all_rival_slots_defeated():
			pvp_duel_rival_health = 0
			_update_hud()
			battle_state = BattleState.VICTORY
			_show_end_screen(true)
			return
		_update_hud()
		await get_tree().create_timer(0.14).timeout
		return

	if enemy["health"] <= 0:
		enemies[target_index] = enemy
		_mark_enemy_defeated(target_index)
		await _play_enemy_defeat_quote_if_any(target_index, enemy)
		if pvp_duel_enabled and pvp_duel_turn_owner == "player" and _pvp_duel_all_rival_slots_defeated():
			pvp_duel_rival_health = 0
			_update_hud()
			battle_state = BattleState.VICTORY
			_show_end_screen(true)
			return
	else:
		enemies[target_index] = enemy

	_update_hud()
	await get_tree().create_timer(0.14).timeout


func _apply_pvp_duel_rival_damage(damage: int) -> bool:
	if not pvp_duel_enabled:
		return false
	var target_index := _current_target_enemy()
	if target_index == -1:
		pvp_duel_rival_health = maxi(pvp_duel_rival_health - maxi(damage, 0), 0)
		return pvp_duel_rival_health <= 0
	var result := _apply_pvp_duel_slot_damage_with_spill(target_index, damage)
	return _safe_bool(result.get("team_defeated", false))


func _damage_enemy_party_by_ratio(ratio: float, status_text: String) -> void:
	if ratio <= 0.0:
		return
	var damaged_any := false
	var defeated_quotes: Array[Dictionary] = []
	for enemy_index in enemies.size():
		if not enemies[enemy_index]["alive"]:
			continue
		var enemy := enemies[enemy_index]
		var damage := maxi(int(round(float(int(enemy.get("max_health", 1))) * ratio)), 1)
		var current_health := maxi(int(enemy.get("health", 0)), 0)
		var applied_damage := mini(current_health, damage)
		enemy["health"] = max(current_health - damage, 0)
		_record_guild_battle_enemy_damage(enemy, applied_damage)
		enemies[enemy_index] = enemy
		var enemy_node := enemy_nodes[enemy_index]
		if enemy_node != null and enemy_node.visible:
			_create_enemy_damage_number(enemy_node, damage, Color(0.72, 0.98, 1.0, 0.98), 0.92)
		if int(enemy.get("health", 0)) <= 0:
			_mark_enemy_defeated(enemy_index)
			defeated_quotes.append({
				"index": enemy_index,
				"enemy": enemy.duplicate(true),
			})
		damaged_any = true
	if not damaged_any:
		return
	_flash_status(status_text)
	_update_hud()
	for quote_entry in defeated_quotes:
		await _play_enemy_defeat_quote_if_any(int(quote_entry.get("index", -1)), quote_entry.get("enemy", {}))
	if _all_enemies_defeated():
		await _handle_stage_clear()
		return
	await get_tree().create_timer(0.18).timeout


func _damage_party_by_ratio(ratio: float, status_text: String) -> void:
	if ratio <= 0.0:
		return
	var damage := maxi(int(round(float(party_max_health) * ratio)), 1)
	if _safe_bool(current_stage_test_tools.get("invincible", false)):
		_flash_status("%s Invincible test mode absorbs it." % status_text)
		_create_floating_text(_party_damage_anchor(), "INVINCIBLE", Color(0.72, 1.0, 0.86), 34, BATTLE_FONT, true, 220.0, 0.75)
		return
	_apply_party_damage_with_passives(damage, status_text, Color(1.0, 0.78, 0.42))
	await get_tree().create_timer(0.18).timeout


func _apply_party_damage_with_passives(raw_damage: int, status_text: String, damage_color: Color = Color(1.0, 0.9, 0.2)) -> int:
	var damage := maxi(raw_damage, 0)
	if damage <= 0:
		return 0
	if passive_shield_charges > 0:
		passive_shield_charges -= 1
		_create_floating_text(_party_damage_anchor(), "SHIELD", Color(0.72, 1.0, 1.0), 38, BATTLE_FONT, true, 220.0, 0.75)
		_flash_status("Shield blocks the attack.")
		_update_hud()
		return 0
	if passive_damage_reduction_ratio > 0.0:
		damage = maxi(int(round(float(damage) * (1.0 - passive_damage_reduction_ratio))), 1)
		_create_floating_text(_party_damage_anchor() + Vector2(0.0, -34.0), "GUARD", Color(0.58, 0.9, 1.0), 30, BATTLE_FONT, true, 190.0, 0.68)
	party_health = max(party_health - damage, 0)
	party_took_damage = true
	party_damage_taken_total += damage
	_create_floating_text(_party_damage_anchor(), "-%d" % damage, damage_color, 52, BATTLE_FONT, true, 240.0, 0.825)
	_flash_status(status_text)
	if party_health <= 0 and passive_revive_available:
		passive_revive_available = false
		party_health = maxi(int(round(float(party_max_health) * maxf(passive_revive_ratio, 0.01))), 1)
		_create_floating_text(_party_damage_anchor() + Vector2(0.0, -64.0), "LAST STAND", Color(1.0, 0.92, 0.38), 34, BATTLE_FONT, true, 230.0, 0.9)
		_flash_status("Last Stand keeps the party fighting.")
	_update_hud()
	if party_health <= 0:
		_worldboss_raid_set_result_reason("defeat")
		battle_state = BattleState.DEFEAT
		_show_end_screen(false)
	return damage


func _advance_enemy_turns() -> void:
	if _all_enemies_defeated():
		return

	_worldboss_raid_submit_turn_over_if_needed("enemy_turn")

	if _worldboss_raid_is_bossraid_mode():
		battle_state = BattleState.RESOLVING
		await _worldboss_raid_advance_bossraid_mode7_turn()
		if battle_state == BattleState.DEFEAT or battle_state == BattleState.VICTORY or battle_state == BattleState.STAGE_TRANSITION:
			return
		_advance_stage_gimmicks()
		if battle_state == BattleState.DEFEAT:
			return
		await _advance_timed_special_tiles()
		if battle_state == BattleState.DEFEAT or battle_state == BattleState.VICTORY or battle_state == BattleState.STAGE_TRANSITION:
			return
		await _tick_active_skill_time_bombs()
		if battle_state == BattleState.DEFEAT or battle_state == BattleState.VICTORY or battle_state == BattleState.STAGE_TRANSITION:
			return
		_update_hud()
		if battle_state != BattleState.DEFEAT and battle_state != BattleState.STAGE_TRANSITION:
			battle_state = BattleState.PLAYER_INPUT
		return

	if pvp_duel_enabled:
		await _advance_pvp_duel_ai_turn()
		if battle_state == BattleState.DEFEAT or battle_state == BattleState.VICTORY or battle_state == BattleState.STAGE_TRANSITION:
			return
		_advance_stage_gimmicks()
		if battle_state == BattleState.DEFEAT:
			return
		await _advance_timed_special_tiles()
		if battle_state == BattleState.DEFEAT or battle_state == BattleState.VICTORY or battle_state == BattleState.STAGE_TRANSITION:
			return
		await _tick_active_skill_time_bombs()
		if battle_state == BattleState.DEFEAT or battle_state == BattleState.VICTORY or battle_state == BattleState.STAGE_TRANSITION:
			return
		pvp_duel_turn_owner = "player"
		_update_hud()
		_begin_player_turn()
		return

	battle_state = BattleState.RESOLVING
	var skip_enemy_actions := skip_enemy_turn_advance_once
	skip_enemy_turn_advance_once = false
	if skip_enemy_actions:
		_flash_status("Enemy turn skipped.")
		_create_floating_text(_party_damage_anchor(), "SKIP", Color(0.72, 0.92, 1.0), 34, BATTLE_FONT, true, 180.0, 0.72)
		await get_tree().create_timer(0.18).timeout
	else:
		_play_sound(SOUND_TURN_ENEMY, -7.0)
		for index in enemies.size():
			if not enemies[index]["alive"]:
				continue
			enemies[index]["timer"] -= 1
			if enemies[index]["timer"] <= 0:
				await _enemy_attack(index)
				if battle_state == BattleState.DEFEAT:
					return
				enemies[index]["timer"] = enemies[index]["timer_reset"]

	_advance_stage_gimmicks()
	if battle_state == BattleState.DEFEAT:
		return
	await _advance_timed_special_tiles()
	if battle_state == BattleState.DEFEAT or battle_state == BattleState.VICTORY or battle_state == BattleState.STAGE_TRANSITION:
		return
	await _tick_active_skill_time_bombs()
	if battle_state == BattleState.DEFEAT or battle_state == BattleState.VICTORY or battle_state == BattleState.STAGE_TRANSITION:
		return
	_update_hud()
	if battle_state != BattleState.DEFEAT and battle_state != BattleState.STAGE_TRANSITION:
		battle_state = BattleState.PLAYER_INPUT


func _play_pvp_duel_turn_transition(owner: String) -> void:
	if not pvp_duel_enabled:
		return
	pvp_duel_turn_transition_active = true
	_set_pvp_duel_action_summary("%s TURN" % ("RIVAL" if owner == "rival" else "YOUR"))
	_update_hud()
	var is_rival := owner == "rival"
	var duration := PVP_DUEL_RIVAL_TURN_TRANSITION if is_rival else PVP_DUEL_PLAYER_TURN_TRANSITION
	var sound := SOUND_TURN_ENEMY if is_rival else SOUND_TURN_PLAYER
	var tint_color := Color(1.0, 0.42, 0.12, 0.0) if is_rival else Color(0.15, 0.8, 1.0, 0.0)
	var final_banner_alpha := 1.0
	_play_sound(sound, -7.0)
	if embedded_preview_board_only or pvp_duel_turn_banner == null:
		await get_tree().create_timer(minf(duration, 0.12)).timeout
		pvp_duel_turn_transition_active = false
		return
	pvp_duel_turn_banner.visible = true
	pvp_duel_turn_banner.pivot_offset = pvp_duel_turn_banner.size * 0.5
	pvp_duel_turn_banner.scale = Vector2(0.88, 0.88)
	pvp_duel_turn_banner.modulate = Color(1.0, 1.0, 1.0, 0.0)
	if pvp_duel_turn_tint != null:
		pvp_duel_turn_tint.visible = true
		pvp_duel_turn_tint.color = tint_color
		pvp_duel_turn_tint.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(pvp_duel_turn_banner, "scale", Vector2(1.16, 1.16), duration * 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(pvp_duel_turn_banner, "modulate:a", 1.0, duration * 0.22)
	if pvp_duel_turn_tint != null:
		tween.tween_property(pvp_duel_turn_tint, "modulate:a", 1.0, duration * 0.18)
	tween.chain().tween_property(pvp_duel_turn_banner, "scale", Vector2.ONE, duration * 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(pvp_duel_turn_banner, "modulate:a", final_banner_alpha, duration * 0.24)
	if pvp_duel_turn_tint != null:
		tween.parallel().tween_property(pvp_duel_turn_tint, "modulate:a", 0.0, duration * 0.42)
	await tween.finished
	if pvp_duel_turn_tint != null:
		pvp_duel_turn_tint.visible = false
		pvp_duel_turn_tint.modulate = Color(1.0, 1.0, 1.0, 0.0)
	pvp_duel_turn_banner.scale = Vector2.ONE
	pvp_duel_turn_banner.modulate = Color(1.0, 1.0, 1.0, final_banner_alpha)
	pvp_duel_turn_transition_active = false


func _advance_pvp_duel_ai_turn() -> void:
	if not pvp_duel_enabled or party_health <= 0 or pvp_duel_rival_health <= 0:
		return
	battle_state = BattleState.RESOLVING
	pvp_duel_turn_owner = "rival"
	_set_pvp_duel_action_summary("%s THINKING" % _pvp_duel_rival_name().to_upper())
	_flash_status("%s is planning." % _pvp_duel_rival_name())
	_update_hud()
	await _play_pvp_duel_turn_transition("rival")
	await get_tree().create_timer(PVP_DUEL_AI_ACTION_DELAY).timeout
	if battle_item_skip_pvp_ai_once:
		battle_item_skip_pvp_ai_once = false
		_set_pvp_duel_action_summary("%s SKIPPED" % _pvp_duel_rival_name().to_upper())
		_flash_status("Enemy turn skipped.")
		_create_floating_text(_party_damage_anchor(), "SKIP", Color(0.72, 0.92, 1.0), 34, BATTLE_FONT, true, 180.0, 0.72)
		await get_tree().create_timer(PVP_DUEL_AI_ACTION_DELAY).timeout
		return
	if _consume_battle_item_skill_block_at(_party_damage_anchor(), "BLOCK"):
		_set_pvp_duel_action_summary("%s BLOCKED" % _pvp_duel_rival_name().to_upper())
		await get_tree().create_timer(PVP_DUEL_AI_ACTION_DELAY).timeout
		return
	var plan := _pvp_duel_ai_choose_plan()
	if plan.is_empty():
		_set_pvp_duel_action_summary("%s REDRAWS" % _pvp_duel_rival_name().to_upper())
		await _rebuild_board(true, "%s redraws the board." % _pvp_duel_rival_name(), 0.12)
		plan = _pvp_duel_ai_choose_plan()
	if plan.is_empty():
		_set_pvp_duel_action_summary("%s PASSES" % _pvp_duel_rival_name().to_upper())
		_flash_status("%s passes." % _pvp_duel_rival_name())
		await get_tree().create_timer(PVP_DUEL_AI_ACTION_DELAY).timeout
		return

	_set_pvp_duel_action_summary(_pvp_duel_plan_summary(plan))
	if str(plan.get("type", "")) == "shift":
		await _animate_pvp_duel_ai_shift(int(plan.get("source_slot", -1)), int(plan.get("target_slot", -1)))
		plan = _pvp_duel_ai_choose_link_plan()
		if plan.is_empty():
			return
		_set_pvp_duel_action_summary(_pvp_duel_plan_summary(plan))

	match str(plan.get("type", "")):
		"hammer":
			await _animate_pvp_duel_ai_hammer(int(plan.get("source_slot", -1)), int(plan.get("target_slot", -1)))
			await _pvp_duel_wait_turn_settle()
		"path":
			var path := _typed_int_array(plan.get("path", []))
			await _animate_pvp_duel_ai_path(path)
			_clear_link()
			await _resolve_pvp_duel_rival_turn(path)
			await _pvp_duel_wait_turn_settle()


func _resolve_pvp_duel_rival_turn(path: Array[int]) -> void:
	if path.size() < MIN_LINK_LENGTH:
		return
	var outcome := _build_initial_link_outcome(path)
	await _resolve_cycle_from_outcome(outcome, false)


func _animate_pvp_duel_ai_path(path: Array[int]) -> void:
	_set_pvp_duel_action_summary("%s LINK x%d" % [_pvp_duel_rival_name().to_upper(), path.size()])
	selected_path.clear()
	is_dragging = false
	for slot_index in path:
		if slot_index < 0 or slot_index >= slot_tiles.size() or slot_tiles[slot_index] == null:
			continue
		selected_path.append(slot_index)
		_play_sound(SOUND_LINK_START, -8.0)
		_update_link_visuals()
		await get_tree().create_timer(PVP_DUEL_AI_LINK_STEP_DELAY).timeout
	await get_tree().create_timer(PVP_DUEL_AI_ACTION_DELAY).timeout


func _animate_pvp_duel_ai_hammer(source_slot: int, target_slot: int) -> void:
	if source_slot < 0 or target_slot < 0:
		return
	_set_pvp_duel_action_summary("%s HAMMER" % _pvp_duel_rival_name().to_upper())
	_enter_hammer_selection(source_slot)
	await get_tree().create_timer(PVP_DUEL_AI_ACTION_DELAY).timeout
	if active_hammer_slot == source_slot and _is_valid_hammer_target(target_slot):
		await _resolve_hammer_selection(target_slot)
	else:
		_cancel_hammer_selection()


func _animate_pvp_duel_ai_shift(source_slot: int, target_slot: int) -> void:
	if source_slot < 0 or target_slot < 0:
		return
	_set_pvp_duel_action_summary("%s SHIFT" % _pvp_duel_rival_name().to_upper())
	_enter_shift_selection(source_slot)
	await get_tree().create_timer(PVP_DUEL_AI_ACTION_DELAY).timeout
	if active_shift_slot == source_slot and _is_valid_shift_target(target_slot):
		_resolve_shift_swap(target_slot)
	else:
		_cancel_shift_selection()
	await get_tree().create_timer(PVP_DUEL_AI_ACTION_DELAY).timeout


func _pvp_duel_wait_turn_settle() -> void:
	if battle_state == BattleState.DEFEAT or battle_state == BattleState.VICTORY or battle_state == BattleState.STAGE_TRANSITION:
		return
	await get_tree().create_timer(PVP_DUEL_AI_TURN_SETTLE_DELAY).timeout


func _active_party_nodes() -> Array[Sprite2D]:
	var result: Array[Sprite2D] = []
	for party_node in party_slot_nodes:
		if party_node != null and party_node.visible:
			result.append(party_node)
	return result


func _play_party_hit_reaction_from_enemy(attack_direction: Vector2, profile_id: int) -> void:
	var nodes := _active_party_nodes()
	if nodes.is_empty():
		return
	var color := _profile_color(profile_id)
	for party_node in nodes:
		var original_position := party_node.position
		var original_scale := party_node.scale
		var original_modulate := party_node.modulate
		var tween := create_tween()
		tween.tween_property(party_node, "position", original_position + attack_direction * 10.0, 0.08)
		tween.parallel().tween_property(party_node, "scale", original_scale * Vector2(1.08, 0.92), 0.08)
		tween.parallel().tween_property(party_node, "modulate", Color(1.0, maxf(color.g, 0.64), maxf(color.b, 0.48), original_modulate.a), 0.08)
		tween.tween_property(party_node, "position", original_position, 0.12)
		tween.parallel().tween_property(party_node, "scale", original_scale, 0.12)
		tween.parallel().tween_property(party_node, "modulate", original_modulate, 0.12)
	await get_tree().create_timer(0.24).timeout


func _play_enemy_profile_motion(enemy_node: Sprite2D, _enemy: Dictionary, profile_id: int, original_position: Vector2, party_front: Vector2, attack_direction: Vector2) -> void:
	var original_scale := enemy_node.scale
	var original_modulate := enemy_node.modulate
	var color := _profile_color(profile_id)
	match profile_id:
		ATTACK_PROFILE_HELLBOSS:
			var leap_target: Vector2 = original_position + attack_direction * 92.0
			var enemy_parent := enemy_node.get_parent() as Node2D
			if enemy_parent != null:
				leap_target = enemy_parent.to_local(party_front + Vector2(64.0, -80.0))
			var boss_tween := create_tween()
			boss_tween.tween_property(enemy_node, "scale", original_scale * Vector2(1.18, 0.86), 0.16)
			boss_tween.tween_property(enemy_node, "position", leap_target + Vector2(0.0, -90.0), 0.46).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			boss_tween.tween_property(enemy_node, "position", leap_target, 0.14).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			await boss_tween.finished
			_spawn_attack_impact(party_front, color, 58.0, 0.34)
			_spawn_attack_slash(party_front + Vector2(-88.0, -46.0), party_front + Vector2(88.0, 34.0), color, 23.0, 0.28)
			await _shake_combat_view(0.28, 10.0)
			await get_tree().create_timer(0.16).timeout
		ATTACK_PROFILE_MAGE:
			var enemy_mage_projectile := _attack_projectile_texture_for_profile(profile_id)
			var enemy_mage_scale := _attack_projectile_scale_for_profile(profile_id, 0.36)
			var enemy_mage_rotation_offset := _attack_projectile_rotation_offset_for_profile(profile_id)
			var cast_tween := create_tween()
			cast_tween.parallel().tween_property(enemy_node, "scale", original_scale * 1.08, 0.12)
			cast_tween.parallel().tween_property(enemy_node, "modulate", Color(0.72, 0.9, 1.0, original_modulate.a), 0.12)
			await cast_tween.finished
			await _spawn_attack_projectile(enemy_node.global_position + Vector2(0.0, -42.0), party_front + Vector2(0.0, -26.0), color, 0.42, 28.0, 6.0, enemy_mage_projectile, enemy_mage_scale, enemy_mage_rotation_offset, _attack_projectile_uses_tint(profile_id), profile_id)
		ATTACK_PROFILE_ARCHER:
			var enemy_arrow_projectile := _attack_projectile_texture_for_profile(profile_id)
			var enemy_arrow_scale := _attack_projectile_scale_for_profile(profile_id, 0.32)
			var enemy_arrow_rotation_offset := _attack_projectile_rotation_offset_for_profile(profile_id)
			await _spawn_attack_projectile(enemy_node.global_position + Vector2(0.0, -30.0), party_front + Vector2(0.0, -20.0), color, 0.4, 80.0, 4.5, enemy_arrow_projectile, enemy_arrow_scale, enemy_arrow_rotation_offset, _attack_projectile_uses_tint(profile_id), profile_id)
		ATTACK_PROFILE_THIEF:
			var dash_tween := create_tween()
			dash_tween.parallel().tween_property(enemy_node, "modulate", Color(0.18, 0.16, 0.12, original_modulate.a), 0.08)
			dash_tween.parallel().tween_property(enemy_node, "position", original_position + attack_direction * 70.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			await dash_tween.finished
			if not _spawn_attack_profile_impact(party_front + Vector2(0.0, -22.0), profile_id, attack_direction, color, 0.22):
				_spawn_attack_slash(party_front + Vector2(-42.0, -52.0), party_front + Vector2(44.0, 34.0), color, 16.0, 0.22)
			await get_tree().create_timer(0.09).timeout
		ATTACK_PROFILE_GUN:
			for shot_index in range(4):
				var offset := Vector2(0.0, -34.0 + float(shot_index) * 18.0)
				_spawn_attack_slash(enemy_node.global_position + offset, party_front + offset * 0.38, color, 7.0, 0.16)
				await get_tree().create_timer(0.052).timeout
		ATTACK_PROFILE_FIRE:
			_spawn_attack_profile_impact(party_front + Vector2(0.0, -22.0), profile_id, attack_direction, color, 0.24)
			var fire_tween := create_tween()
			fire_tween.tween_property(enemy_node, "position", original_position + attack_direction * 38.0, 0.18)
			fire_tween.tween_property(enemy_node, "position", original_position, 0.16)
			await fire_tween.finished
		ATTACK_PROFILE_BEAST:
			var beast_tween := create_tween()
			beast_tween.tween_property(enemy_node, "position", original_position + attack_direction * 42.0 + Vector2(0.0, -18.0), 0.17)
			beast_tween.tween_property(enemy_node, "position", original_position + attack_direction * 55.0, 0.08)
			await beast_tween.finished
			if not _spawn_attack_profile_impact(party_front, profile_id, attack_direction, color, 0.22):
				_spawn_attack_impact(party_front, color, 36.0, 0.22)
		_:
			var tween := create_tween()
			tween.parallel().tween_property(enemy_node, "position", original_position + attack_direction * 28.0, 0.12)
			tween.parallel().tween_property(enemy_node, "modulate", Color(1.0, 0.7, 0.7), 0.12)
			await tween.finished
	enemy_node.position = original_position
	enemy_node.scale = original_scale
	enemy_node.modulate = original_modulate


func _shake_combat_view(duration: float, strength: float) -> void:
	var roots: Array[Node2D] = []
	if board_root != null:
		roots.append(board_root)
	if party_root != null:
		roots.append(party_root)
	if enemies_root != null:
		roots.append(enemies_root)
	if roots.is_empty():
		await get_tree().create_timer(duration).timeout
		return
	var originals: Dictionary = {}
	for root in roots:
		originals[root] = root.position
	var elapsed := 0.0
	while elapsed < duration:
		var offset := Vector2(rng.randf_range(-strength, strength), rng.randf_range(-strength, strength))
		for root in roots:
			root.position = (originals[root] as Vector2) + offset
		await get_tree().create_timer(0.035).timeout
		elapsed += 0.035
	for root in roots:
		root.position = originals[root] as Vector2


func _enemy_attack(enemy_index: int) -> void:
	var enemy := enemies[enemy_index]
	var enemy_node := enemy_nodes[enemy_index]
	if _consume_battle_item_skill_block_at(enemy_node.global_position + Vector2(0.0, -42.0), "BLOCK"):
		await get_tree().create_timer(0.18).timeout
		return
	var base_damage: int = int(enemy["damage"])
	var damage: int = maxi(int(round(float(base_damage) * (1.0 - enemy_attack_reduction_ratio))), 1)
	var original_position := enemy_node.position
	var party_front := _party_front_position()
	var attack_direction := _safe_attack_direction(enemy_node.global_position, party_front, Vector2.LEFT)
	var profile_id := _attack_profile_from_enemy(enemy)
	_set_idle_suspended(enemy_node, true)

	_play_sound(_enemy_attack_sound_for_profile(profile_id), -5.0)
	await _play_enemy_profile_motion(enemy_node, enemy, profile_id, original_position, party_front, attack_direction)
	await _play_party_hit_reaction_from_enemy(attack_direction, profile_id)
	_set_idle_suspended(enemy_node, false)

	if _safe_bool(current_stage_test_tools.get("invincible", false)):
		_flash_status("%s attacks, but invincible test mode blocks it." % enemy["name"])
		_create_floating_text(_party_damage_anchor(), "INVINCIBLE", Color(0.72, 1.0, 0.86), 34, BATTLE_FONT, true, 220.0, 0.75)
		await get_tree().create_timer(0.18).timeout
		return
	var dealt_damage := _apply_party_damage_with_passives(damage, "%s attacks for %d." % [enemy["name"], damage], Color(1.0, 0.9, 0.2))
	if battle_state == BattleState.DEFEAT:
		return
	if dealt_damage > 0 and dealt_damage != damage:
		_flash_status("%s attacks for %d." % [enemy["name"], dealt_damage])

	await get_tree().create_timer(0.18).timeout


func _load_stage(stage_index: int, activate_player_turn: bool = true) -> void:
	_hide_party_skill_popup()
	current_stage_index = stage_index
	passive_battle_turn_count = 0
	has_last_defeated_enemy_position = false
	last_defeated_enemy_global_position = Vector2.ZERO
	enemies.clear()
	_set_current_stage_layout(stage_index)
	_apply_stage_rng_seed(stage_index)
	_apply_stage_bgm(stage_index)

	if battle_stages.is_empty():
		battle_stages = _duplicate_stage_list(DEFAULT_STAGES)
	var stage_data: Array = _ordered_stage_entries_for_load(battle_stages[stage_index] if stage_index >= 0 and stage_index < battle_stages.size() else [])
	for index in enemy_nodes.size():
		var active := index < stage_data.size()
		enemy_nodes[index].visible = active
		enemy_fill_nodes[index].visible = active
		enemy_bar_nodes[index].visible = active
		enemy_timer_labels[index].visible = false
		enemy_name_labels[index].visible = active
		enemy_target_labels[index].visible = false

		if not active:
			continue

		var data: Dictionary = stage_data[index].duplicate()
		_apply_enemy_visual(index, data)
		data["health"] = data["max_health"]
		data["alive"] = true
		data["timer_reset"] = data["timer"]
		enemies.append(data)
	_layout_enemy_slots(stage_data.size())
	_apply_stage_passives_after_load()
	if pvp_duel_enabled:
		_initialize_pvp_duel_health_from_stage()
	skip_enemy_turn_advance_once = true

	targeted_enemy_index = -1
	if not slot_tiles.is_empty():
		_clear_all_stage_gimmicks()
		_apply_stage_gimmicks_to_board()
		_refresh_tile_visuals()
	_queue_first_monster_discoveries_from_enemies(enemies)
	if activate_player_turn:
		call_deferred("_begin_player_turn_after_first_monster_discoveries")
	else:
		battle_state = BattleState.RESOLVING
		_flash_status("")
		_update_hud()
	if not _boss_fire_effect_should_persist():
		_stop_boss_stage_fire_effect()
	_apply_embedded_preview_stage_presentation()


func _initialize_pvp_duel_health_from_stage() -> void:
	if not pvp_duel_enabled:
		return
	var configured_max := _pvp_duel_configured_rival_max_health()
	var meta := _battle_mode_meta_from_config()
	var configured_slot_healths := _typed_int_array(meta.get("rival_slot_healths", battle_config.get("rival_slot_healths", [])))
	var summed_max := 0
	pvp_duel_slot_max_healths.clear()
	for enemy_index in enemies.size():
		var enemy := enemies[enemy_index] as Dictionary
		var max_health := maxi(int(enemy.get("max_health", enemy.get("health", 1))), 1)
		if enemy_index < configured_slot_healths.size():
			max_health = maxi(configured_slot_healths[enemy_index], 1)
			enemy["max_health"] = max_health
			enemy["raw_health"] = max_health
			enemy["mirrored_player_slot_health"] = max_health
		else:
			enemy["mirrored_player_slot_health"] = max_health
		enemy["hp_model"] = str(enemy.get("hp_model", meta.get("hp_model", "slot_mirror")))
		enemy["flip_h"] = true
		enemy["face_player"] = true
		summed_max += max_health
		pvp_duel_slot_max_healths.append(max_health)
		enemy["alive"] = true
		enemy["health"] = clampi(int(enemy.get("health", max_health)), 1, max_health)
		enemies[enemy_index] = enemy
	pvp_duel_rival_max_health = maxi(configured_max if configured_max > 0 else summed_max, 1)
	pvp_duel_rival_health = pvp_duel_rival_max_health


func _apply_stage_passives_after_load() -> void:
	var changed := false
	if passive_enemy_turn_delay_all > 0:
		for enemy_index in enemies.size():
			if not _safe_bool(enemies[enemy_index].get("alive", false)):
				continue
			enemies[enemy_index]["timer"] = int(enemies[enemy_index].get("timer", 1)) + passive_enemy_turn_delay_all
			enemies[enemy_index]["timer_reset"] = int(enemies[enemy_index].get("timer_reset", 1)) + passive_enemy_turn_delay_all
		_create_floating_text(_party_damage_anchor() + Vector2(0.0, -72.0), "DROWSY", Color(0.7, 0.82, 1.0), 30, BATTLE_FONT, true, 210.0, 0.74)
		changed = true
	if passive_enemy_hp_cut_ratio > 0.0:
		for enemy_index in enemies.size():
			if not _safe_bool(enemies[enemy_index].get("alive", false)):
				continue
			var max_health := maxi(int(enemies[enemy_index].get("max_health", 1)), 1)
			var damage := maxi(int(round(float(max_health) * passive_enemy_hp_cut_ratio)), 1)
			enemies[enemy_index]["health"] = maxi(int(enemies[enemy_index].get("health", max_health)) - damage, 1)
			if enemy_index < enemy_nodes.size() and enemy_nodes[enemy_index] != null:
				_create_enemy_damage_number(enemy_nodes[enemy_index], damage, Color(0.78, 0.92, 1.0, 0.98), 0.92)
		changed = true
	if passive_fixed_damage_available and passive_fixed_damage_once > 0:
		var target_index := _first_alive_enemy_index()
		if target_index >= 0:
			var current_health := maxi(int(enemies[target_index].get("health", 1)), 1)
			var damage := mini(passive_fixed_damage_once, maxi(current_health - 1, 0))
			if damage > 0:
				enemies[target_index]["health"] = current_health - damage
				_create_enemy_damage_number(enemy_nodes[target_index], damage, Color(1.0, 0.72, 0.34, 0.98), 0.96)
				changed = true
		passive_fixed_damage_available = false
	if passive_conditional_heal_available and passive_conditional_heal_ratio > 0.0 and party_health < int(round(float(party_max_health) * 0.5)):
		var heal_amount := maxi(int(round(float(party_max_health) * passive_conditional_heal_ratio)), 1)
		party_health = mini(party_max_health, party_health + heal_amount)
		passive_conditional_heal_available = false
		_create_floating_text(_party_damage_anchor(), "+%d" % heal_amount, Color(0.45, 1.0, 0.56), 42, BATTLE_FONT, true, 220.0, 0.78)
		changed = true
	if changed:
		_flash_status("Passive skills stir.")
		_update_hud()


func _first_alive_enemy_index() -> int:
	for enemy_index in enemies.size():
		if _safe_bool(enemies[enemy_index].get("alive", false)):
			return enemy_index
	return -1


func _current_stage_is_boss() -> bool:
	return current_stage_index == boss_stage_index or _safe_bool(current_stage_layout.get("boss_stage", false))


func _battle_uses_hellgate_fire_effect() -> bool:
	var mode_tag := str(battle_config.get("mode_tag", "")).strip_edges().to_lower()
	return mode_tag == "hellgate"


func _boss_fire_effect_should_persist() -> bool:
	return _current_stage_is_boss() or _battle_uses_hellgate_fire_effect()


func _setup_boss_fire_effect_frames() -> void:
	boss_fire_effect_root = get_node_or_null("FxFire boss frame 1") as Sprite2D
	boss_fire_frame_textures.clear()
	if boss_fire_effect_root == null:
		return
	if boss_fire_effect_root.texture != null:
		boss_fire_frame_textures.append(boss_fire_effect_root.texture)
	for child in boss_fire_effect_root.get_children():
		if child is Sprite2D:
			var frame_sprite := child as Sprite2D
			if frame_sprite.texture != null:
				boss_fire_frame_textures.append(frame_sprite.texture)
			frame_sprite.visible = false
	boss_fire_effect_root.visible = false
	boss_fire_effect_root.modulate.a = 1.0


func _stop_boss_stage_fire_effect() -> void:
	boss_fire_effect_token += 1
	if boss_fire_effect_root == null:
		return
	boss_fire_effect_root.visible = false
	boss_fire_effect_root.modulate.a = 1.0
	if not boss_fire_frame_textures.is_empty():
		boss_fire_effect_root.texture = boss_fire_frame_textures[0]


func _run_boss_stage_fire_effect_loop(play_token: int, persistent: bool) -> void:
	if boss_fire_effect_root == null or boss_fire_frame_textures.is_empty():
		return
	while play_token == boss_fire_effect_token and is_inside_tree():
		for frame_texture in boss_fire_frame_textures:
			if play_token != boss_fire_effect_token or not is_inside_tree():
				return
			boss_fire_effect_root.texture = frame_texture
			await get_tree().create_timer(BOSS_FIRE_FRAME_DURATION).timeout
		if not persistent:
			break
	if play_token != boss_fire_effect_token or not is_inside_tree() or persistent:
		return
	var fade_tween := create_tween()
	fade_tween.tween_property(boss_fire_effect_root, "modulate:a", 0.0, BOSS_FIRE_FADE_DURATION)
	await fade_tween.finished
	if play_token == boss_fire_effect_token:
		boss_fire_effect_root.visible = false
		boss_fire_effect_root.modulate.a = 1.0


func _play_boss_stage_fire_effect() -> void:
	if boss_fire_effect_root == null or boss_fire_frame_textures.is_empty():
		return
	boss_fire_effect_token += 1
	var play_token := boss_fire_effect_token
	var persistent := _boss_fire_effect_should_persist()
	boss_fire_effect_root.visible = true
	boss_fire_effect_root.modulate.a = 1.0
	boss_fire_effect_root.texture = boss_fire_frame_textures[0]
	if persistent:
		_run_boss_stage_fire_effect_loop(play_token, true)
		var prime_duration := BOSS_FIRE_FRAME_DURATION * float(maxi(boss_fire_frame_textures.size() * BOSS_FIRE_PRIME_LOOP_COUNT, 1))
		await get_tree().create_timer(prime_duration).timeout
		return
	for _loop_index in range(BOSS_FIRE_LOOP_COUNT):
		for frame_texture in boss_fire_frame_textures:
			if play_token != boss_fire_effect_token or not is_inside_tree():
				return
			boss_fire_effect_root.texture = frame_texture
			await get_tree().create_timer(BOSS_FIRE_FRAME_DURATION).timeout
	if play_token != boss_fire_effect_token or not is_inside_tree():
		return
	var fade_tween := create_tween()
	fade_tween.tween_property(boss_fire_effect_root, "modulate:a", 0.0, BOSS_FIRE_FADE_DURATION)
	await fade_tween.finished
	if play_token == boss_fire_effect_token:
		boss_fire_effect_root.visible = false
		boss_fire_effect_root.modulate.a = 1.0


func _stage_requires_board_rebuild_on_entry() -> bool:
	if current_stage_opening_board_consumed:
		return false
	if not (current_stage_board_hooks.get("opening_board", {}) as Dictionary).is_empty():
		return true
	var refill_rules: Variant = current_stage_board_hooks.get("refill_rules", {})
	if refill_rules is Dictionary:
		var sequence_variant: Variant = (refill_rules as Dictionary).get("sequence", [])
		if sequence_variant is Array and not (sequence_variant as Array).is_empty():
			return true
	if _safe_bool(current_stage_board_hooks.get("reset_board_on_start", false)):
		return true
	if current_stage_seed != 0:
		return true
	if _safe_bool(current_stage_test_tools.get("fixed_seed_replay", false)) and int(current_stage_test_tools.get("seed", 0)) != 0:
		return true
	return false


func _capture_stage_snapshot() -> Dictionary:
	return {
		"party_health": party_health,
		"party_max_health": party_max_health,
		"party_attack_by_color": party_attack_by_color.duplicate(true),
		"party_display_names": party_display_names.duplicate(true),
		"party_damage_taken_total": party_damage_taken_total,
		"party_took_damage": party_took_damage,
		"party_attack_aura_ratio": party_attack_aura_ratio,
		"timed_party_attack_set_ratio": timed_party_attack_set_ratio,
		"timed_party_attack_set_turns_remaining": timed_party_attack_set_turns_remaining,
		"enemy_attack_reduction_ratio": enemy_attack_reduction_ratio,
		"chest_count": chest_count,
		"pending_treasures": pending_treasures.duplicate(true),
		"opened_treasures": opened_treasures.duplicate(true),
	}


func _restore_stage_snapshot(snapshot: Dictionary) -> void:
	if snapshot.is_empty():
		return
	party_health = int(snapshot.get("party_health", party_health))
	party_max_health = maxi(int(snapshot.get("party_max_health", party_max_health)), 1)
	if snapshot.get("party_attack_by_color", {}) is Dictionary:
		party_attack_by_color = (snapshot.get("party_attack_by_color", {}) as Dictionary).duplicate(true)
	if snapshot.get("party_display_names", {}) is Dictionary:
		party_display_names = (snapshot.get("party_display_names", {}) as Dictionary).duplicate(true)
	party_damage_taken_total = int(snapshot.get("party_damage_taken_total", party_damage_taken_total))
	party_took_damage = _safe_bool(snapshot.get("party_took_damage", party_took_damage))
	party_attack_aura_ratio = float(snapshot.get("party_attack_aura_ratio", party_attack_aura_ratio))
	timed_party_attack_set_ratio = float(snapshot.get("timed_party_attack_set_ratio", timed_party_attack_set_ratio))
	timed_party_attack_set_turns_remaining = maxi(int(snapshot.get("timed_party_attack_set_turns_remaining", timed_party_attack_set_turns_remaining)), 0)
	enemy_attack_reduction_ratio = float(snapshot.get("enemy_attack_reduction_ratio", enemy_attack_reduction_ratio))
	chest_count = maxi(int(snapshot.get("chest_count", chest_count)), 0)
	if snapshot.get("pending_treasures", []) is Array:
		pending_treasures = (snapshot.get("pending_treasures", []) as Array).duplicate(true)
	if snapshot.get("opened_treasures", []) is Array:
		opened_treasures = (snapshot.get("opened_treasures", []) as Array).duplicate(true)
	_update_hud()


func _current_stage_test_hint_text() -> String:
	var hints: PackedStringArray = []
	if _safe_bool(current_stage_test_tools.get("invincible", false)):
		hints.append("INV")
	if _mission_forge_test_tool_enabled("allow_restart_wave", ["restart_current_wave", "restart_wave"]):
		hints.append("R=Restart")
	if _mission_forge_test_tool_enabled("allow_skip_to_boss", ["skip_to_boss"]):
		hints.append("B=Boss")
	if _mission_forge_test_tool_enabled("allow_play_current_wave", ["play_current_wave"]):
		hints.append("P=Play")
	if _mission_forge_test_tool_enabled("allow_play_from_current_wave", ["play_from_current_wave"]):
		hints.append("G=Selected")
	if _mission_forge_runtime_enabled() or _safe_bool(current_stage_test_tools.get("fixed_seed_replay", false)):
		hints.append("F=Seed")
	var seed_value := int(current_stage_test_tools.get("seed", current_stage_seed))
	if seed_value != 0:
		hints.append("Seed %d" % seed_value)
	return " [%s]" % " | ".join(hints) if not hints.is_empty() else ""


func _run_stage_start_sequence(force_board_rebuild: bool = false, board_message: String = "", play_intro_quotes: bool = true) -> void:
	if play_intro_quotes:
		await _play_stage_intro_quotes_if_needed()
	if force_board_rebuild or _stage_requires_board_rebuild_on_entry():
		await _rebuild_board(true, board_message)
	current_stage_pre_effect_snapshot = _capture_stage_snapshot()
	await _run_stage_start_effect_sequence()
	current_stage_start_snapshot = _capture_stage_snapshot()
	_update_hud()


func _normalized_quote_list(value: Variant) -> Array[String]:
	var result: Array[String] = []
	if value is Array:
		for quote_variant in value:
			var quote := String(quote_variant).strip_edges()
			if quote != "" and not result.has(quote):
				result.append(quote)
	else:
		var quote := String(value).strip_edges()
		if quote != "":
			result.append(quote)
	return result


func _enemy_intro_quotes(enemy: Dictionary) -> Array[String]:
	var result := _normalized_quote_list(enemy.get("intro_quotes", []))
	var single_quote := String(enemy.get("intro_quote", "")).strip_edges()
	if single_quote != "" and not result.has(single_quote):
		result.append(single_quote)
	return result


func _random_enemy_intro_quote(enemy: Dictionary) -> String:
	var quotes := _enemy_intro_quotes(enemy)
	if quotes.is_empty():
		return ""
	return quotes[rng.randi_range(0, quotes.size() - 1)]


func _stage_quote_candidates(prefer_boss: bool = false, require_intro_quote: bool = false) -> Array[int]:
	var candidates: Array[int] = []
	var preferred_candidates: Array[int] = []
	for index in enemies.size():
		var enemy := enemies[index] as Dictionary
		if not _safe_bool(enemy.get("alive", true)):
			continue
		if require_intro_quote and _enemy_intro_quotes(enemy).is_empty():
			continue
		candidates.append(index)
		if prefer_boss and (_safe_bool(enemy.get("is_boss", false)) or int(enemy.get("size", 1)) >= 3 or index == enemies.size() - 1):
			preferred_candidates.append(index)
	if prefer_boss and not preferred_candidates.is_empty():
		return preferred_candidates
	return candidates


func _stage_quote_enemy_index(prefer_boss: bool = false, require_intro_quote: bool = false) -> int:
	if enemies.is_empty():
		return -1
	var candidates := _stage_quote_candidates(prefer_boss, require_intro_quote)
	if not candidates.is_empty():
		return candidates[rng.randi_range(0, candidates.size() - 1)]
	if require_intro_quote:
		return -1
	return clampi(enemies.size() - 1, -1, enemies.size() - 1)


func _stage_quote_speaker_for_index(quote_index: int) -> String:
	if quote_index >= 0 and quote_index < enemies.size():
		return String((enemies[quote_index] as Dictionary).get("name", "Enemy"))
	return "Enemy"


func _stage_quote_speaker(prefer_boss: bool = false) -> String:
	var quote_index := _stage_quote_enemy_index(prefer_boss)
	return _stage_quote_speaker_for_index(quote_index)


func _play_stage_intro_quotes_if_needed() -> void:
	var handled := false
	var boss_dialog_played := false
	if _boss_fire_effect_should_persist():
		await _play_boss_stage_fire_effect()
	if _current_stage_is_boss():
		boss_dialog_played = await _play_boss_encounter_dialog_if_needed()
		if boss_dialog_played:
			handled = true
		var boss_intro := String(current_stage_timeline_hooks.get("boss_intro_quote", "")).strip_edges()
		if not boss_dialog_played and boss_intro != "":
			var boss_quote_index := _stage_quote_enemy_index(true)
			await _show_intro_quote_label(boss_quote_index, "%s: %s" % [_stage_quote_speaker_for_index(boss_quote_index), boss_intro])
			handled = true
	var intro_quote := String(current_stage_timeline_hooks.get("intro_quote", "")).strip_edges()
	if intro_quote != "" and not boss_dialog_played:
		var quote_index := _stage_quote_enemy_index(_current_stage_is_boss())
		await _show_intro_quote_label(quote_index, "%s: %s" % [_stage_quote_speaker_for_index(quote_index), intro_quote])
		handled = true
	if not handled:
		await _play_opening_intro_quote()


func _play_stage_clear_quote_if_needed() -> void:
	var quote := String(current_stage_timeline_hooks.get("defeat_quote", "")).strip_edges()
	if quote == "":
		return
	if _current_stage_is_boss() and _boss_dialog_popups_enabled() and not _current_stage_boss_enemy().is_empty():
		return
	var quote_index := _stage_quote_enemy_index(true)
	await _show_intro_quote_label(quote_index, "%s: %s" % [_stage_quote_speaker_for_index(quote_index), quote])


func _play_enemy_defeat_quote_if_any(enemy_index: int, enemy: Dictionary) -> void:
	var quote := String(enemy.get("defeat_quote", "")).strip_edges()
	if quote == "":
		return
	if _boss_dialog_popups_enabled() and _enemy_is_boss_dialog_target(enemy_index, enemy):
		return
	await _show_intro_quote_label(enemy_index, "%s: %s" % [String(enemy.get("name", "Enemy")), quote])


func _run_stage_start_effect_sequence() -> void:
	if current_stage_timeline_hooks.get("music_swap", {}) is Dictionary and not (current_stage_timeline_hooks.get("music_swap", {}) as Dictionary).is_empty():
		_apply_music_swap_entry(current_stage_timeline_hooks.get("music_swap", {}))
	for entry_variant in current_stage_timeline_hooks.get("wave_start_effects", []):
		if entry_variant is Dictionary:
			await _run_stage_effect_entry(entry_variant as Dictionary)
	for entry_variant in current_stage_timeline_hooks.get("scripted_specials", []):
		if entry_variant is Dictionary:
			await _run_stage_effect_entry(entry_variant as Dictionary)
	await _run_stage_scripted_orb_spawns(["stage_start", "wave_start"])
	await _run_stage_delayed_enemy_spawns()
	_refresh_embedded_preview_overlay()


func _run_stage_effect_entry(entry: Dictionary) -> void:
	var effect_type := String(entry.get("type", "")).strip_edges().to_lower()
	var delay_seconds := float(entry.get("delay_seconds", entry.get("delay", 0.0)))
	if delay_seconds <= 0.0 and entry.has("delay_turns"):
		delay_seconds = float(entry.get("delay_turns", 0)) * DELAYED_STAGE_SPAWN_TURN_SECONDS
	if delay_seconds > 0.0:
		await get_tree().create_timer(delay_seconds).timeout
	match effect_type:
		"status", "message":
			_flash_status(String(entry.get("text", entry.get("message", ""))))
		"quote":
			var quote_text := String(entry.get("quote", entry.get("text", ""))).strip_edges()
			if quote_text != "":
				var quote_index := _stage_quote_enemy_index(_current_stage_is_boss())
				var speaker := String(entry.get("speaker", _stage_quote_speaker_for_index(quote_index))).strip_edges()
				var resolved_text := "%s: %s" % [speaker, quote_text] if speaker != "" else quote_text
				await _show_intro_quote_label(quote_index, resolved_text)
		"music_swap":
			_apply_music_swap_entry(entry)
		"spawn_tile", "spawn_tiles", "scripted_specials", "orb_spawns":
			_apply_stage_tile_effect(entry)
		"party_effect":
			var slot_number := maxi(int(entry.get("party_slot", entry.get("slot", 1))), 1) - 1
			if slot_number >= 0 and slot_number < party_slot_nodes.size():
				_play_party_charge_effect_for_slot(slot_number)
		"damage_party_ratio":
			await _damage_party_by_ratio(float(entry.get("damage_party_ratio", 0.0)), String(entry.get("message", "Stage effect hits the party.")))
		"damage_enemy_ratio", "damage_enemies_ratio":
			await _damage_enemy_party_by_ratio(float(entry.get("damage_enemy_ratio", entry.get("damage_enemies_ratio", 0.0))), String(entry.get("message", "Stage effect damages enemies.")))


func _run_stage_delayed_enemy_spawns() -> void:
	for entry_variant in current_stage_timeline_hooks.get("delayed_spawns", []):
		if entry_variant is not Dictionary:
			continue
		var entry := entry_variant as Dictionary
		var delay_seconds := float(entry.get("delay_seconds", entry.get("delay", 0.0)))
		if delay_seconds <= 0.0 and entry.has("delay_turns"):
			delay_seconds = float(entry.get("delay_turns", 0)) * DELAYED_STAGE_SPAWN_TURN_SECONDS
		if delay_seconds > 0.0:
			await get_tree().create_timer(delay_seconds).timeout
		await _spawn_stage_enemy_entry(entry)


func _first_available_enemy_spawn_slot(preferred_slot: int = -1) -> int:
	if preferred_slot >= 0:
		_ensure_enemy_slot_count(preferred_slot + 1)
		if preferred_slot >= enemies.size():
			return preferred_slot
		if not _safe_bool((enemies[preferred_slot] as Dictionary).get("alive", false)):
			return preferred_slot
	for index in enemy_nodes.size():
		if index >= enemies.size():
			return index
		if not _safe_bool((enemies[index] as Dictionary).get("alive", false)):
			return index
	return enemies.size()


func _spawn_stage_enemy_entry(entry: Dictionary) -> void:
	var spawn_entries: Array = []
	if entry.get("enemies", []) is Array and not (entry.get("enemies", []) as Array).is_empty():
		spawn_entries = (entry.get("enemies", []) as Array).duplicate(true)
	elif entry.get("enemy", {}) is Dictionary:
		spawn_entries.append((entry.get("enemy", {}) as Dictionary).duplicate(true))
	else:
		spawn_entries.append(entry.duplicate(true))
	var preferred_slot := -1
	if entry.has("slot_index"):
		preferred_slot = int(entry.get("slot_index", -1))
	elif entry.has("slot"):
		preferred_slot = int(entry.get("slot", 0)) - 1
	for spawn_variant in spawn_entries:
		if spawn_variant is not Dictionary:
			continue
		var enemy_payload := _sanitize_stage_enemy(spawn_variant as Dictionary)
		if enemy_payload.is_empty():
			continue
		var spawn_index := _first_available_enemy_spawn_slot(preferred_slot)
		_ensure_enemy_slot_count(spawn_index + 1)
		while enemies.size() <= spawn_index:
			enemies.append({
				"name": "",
				"health": 0,
				"max_health": 1,
				"damage": 0,
				"timer": 99,
				"timer_reset": 99,
				"alive": false,
				"weakness": 0,
			})
		enemy_payload["health"] = enemy_payload["max_health"]
		enemy_payload["alive"] = true
		enemy_payload["timer_reset"] = maxi(int(enemy_payload.get("timer_reset", enemy_payload.get("timer", 2))), 1)
		enemies[spawn_index] = enemy_payload
		_apply_enemy_visual(spawn_index, enemy_payload)
		_layout_enemy_slots(enemies.size())
		if spawn_index < enemy_bar_nodes.size():
			enemy_bar_nodes[spawn_index].visible = not embedded_preview_board_only
		if spawn_index < enemy_fill_nodes.size():
			enemy_fill_nodes[spawn_index].visible = not embedded_preview_board_only
		if spawn_index < enemy_name_labels.size():
			enemy_name_labels[spawn_index].visible = not embedded_preview_board_only
		if spawn_index < enemy_timer_labels.size():
			enemy_timer_labels[spawn_index].visible = false
		if spawn_index < enemy_target_labels.size():
			enemy_target_labels[spawn_index].visible = false
		if spawn_index < enemy_nodes.size():
			var enemy_node := enemy_nodes[spawn_index]
			var final_position := enemy_node.position
			var final_scale := enemy_node.scale
			enemy_node.visible = true
			enemy_node.position = final_position + OPENING_ENEMY_INTRO_OFFSET * 0.45
			enemy_node.scale = final_scale * Vector2(0.92, 1.05)
			enemy_node.modulate = Color(1.0, 1.0, 1.0, 0.0)
			var tween := create_tween()
			tween.set_parallel(true)
			tween.tween_property(enemy_node, "position", final_position, OPENING_ENEMY_INTRO_DURATION).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tween.tween_property(enemy_node, "scale", final_scale, OPENING_ENEMY_INTRO_DURATION).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tween.tween_property(enemy_node, "modulate:a", 1.0, OPENING_ENEMY_INTRO_DURATION * 0.75)
			await tween.finished
		_position_enemy_labels(spawn_index)
		_update_hud()
		var message := String(entry.get("message", "")).strip_edges()
		if message != "":
			_flash_status(message)
		var quote := String(entry.get("quote", "")).strip_edges()
		if quote == "":
			quote = _random_enemy_intro_quote(enemy_payload)
		if quote != "":
			await _show_intro_quote_label(spawn_index, "%s: %s" % [String(enemy_payload.get("name", "Enemy")), quote])
		_queue_first_monster_discoveries_from_enemies([enemy_payload])
		if battle_state == BattleState.PLAYER_INPUT:
			await _play_pending_first_monster_discoveries()


func _run_stage_scripted_orb_spawns(phases: Array, spawned_slots: Array[int] = []) -> void:
	for entry_variant in current_stage_board_hooks.get("scripted_orb_spawns", []):
		if entry_variant is not Dictionary:
			continue
		var entry := entry_variant as Dictionary
		var phase := String(entry.get("phase", "stage_start")).strip_edges().to_lower()
		if not phases.has(phase):
			continue
		var delay_seconds := float(entry.get("delay_seconds", entry.get("delay", 0.0)))
		if delay_seconds <= 0.0 and entry.has("delay_turns"):
			delay_seconds = float(entry.get("delay_turns", 0)) * DELAYED_STAGE_SPAWN_TURN_SECONDS
		if delay_seconds > 0.0:
			await get_tree().create_timer(delay_seconds).timeout
		_apply_tile_spawn_entry(entry, spawned_slots)
	_refresh_tile_visuals()


func _begin_player_turn() -> void:
	battle_state = BattleState.PLAYER_INPUT
	if pvp_duel_enabled:
		pvp_duel_turn_owner = "player"
		_set_pvp_duel_action_summary("YOUR TURN")
	_set_enemy_stage_ui_visible(true)
	_flash_status("Your move." if pvp_duel_enabled else "")
	_update_hud()
	if pvp_duel_enabled:
		_play_pvp_duel_turn_transition("player")
	else:
		_play_sound(SOUND_TURN_PLAYER, -7.0)


func _set_enemy_stage_ui_visible(visible: bool) -> void:
	for index in enemy_nodes.size():
		var active := index < enemies.size()
		var lane_visible := visible and active and (enemies_root == null or enemies_root.visible) and not embedded_preview_board_only
		var enemy_alive := active and _safe_bool((enemies[index] as Dictionary).get("alive", false))
		if index < enemy_bar_nodes.size():
			enemy_bar_nodes[index].visible = lane_visible and (enemy_alive or not pvp_duel_enabled)
		if index < enemy_fill_nodes.size():
			enemy_fill_nodes[index].visible = lane_visible and (enemy_alive or not pvp_duel_enabled)
		if index < enemy_name_labels.size():
			enemy_name_labels[index].visible = lane_visible
		if index < enemy_timer_labels.size():
			enemy_timer_labels[index].visible = lane_visible and enemy_alive and not pvp_duel_enabled
		if index < enemy_target_labels.size():
			enemy_target_labels[index].visible = false


func _set_stage_actor_roots_visible(visible: bool) -> void:
	if party_root != null:
		party_root.visible = visible
	if enemies_root != null:
		enemies_root.visible = visible
	if not visible:
		_set_enemy_stage_ui_visible(false)
	_refresh_party_skill_ready_badges()


func _play_empty_stage_transition(duration: float) -> void:
	var transition_duration := maxf(duration, 0.0)
	_set_stage_actor_roots_visible(false)
	_flash_status("")
	if transition_duration <= 0.0:
		return
	var transition_tween: Tween = null
	if puzzle_parallax_manager != null and puzzle_parallax_manager.has_method("play_transition"):
		var tween_variant: Variant = puzzle_parallax_manager.call("play_transition", transition_duration)
		if tween_variant is Tween:
			transition_tween = tween_variant as Tween
	if transition_tween != null:
		await transition_tween.finished
	else:
		await get_tree().create_timer(transition_duration).timeout


func _play_opening_battle_intro(force: bool = false) -> void:
	if opening_intro_played and not force:
		return
	opening_intro_played = true
	_set_stage_actor_roots_visible(true)
	_set_enemy_stage_ui_visible(false)

	var active_enemy_indices: Array[int] = []
	var enemy_intro_positions: Dictionary = {}
	var enemy_intro_scales: Dictionary = {}
	var enemy_final_positions := _enemy_positions_for_count(enemies.size())
	var original_party_position := Vector2.ZERO
	var original_party_modulate := Color.WHITE
	var active_party_indices: Array[int] = []
	var party_intro_positions: Dictionary = {}
	var party_intro_scales: Dictionary = {}
	var party_intro_modulates: Dictionary = {}
	var party_intro_wait := 0.0
	for index in enemies.size():
		active_enemy_indices.append(index)
		var enemy_node := enemy_nodes[index]
		enemy_node.visible = true
		_set_idle_suspended(enemy_node, true)
		enemy_intro_positions[index] = enemy_final_positions[index]
		enemy_intro_scales[index] = enemy_node.scale
		enemy_node.position = enemy_final_positions[index] + OPENING_ENEMY_INTRO_OFFSET
		enemy_node.scale = enemy_intro_scales[index] * Vector2(0.9, 1.08)
		enemy_node.modulate = Color(1.0, 1.0, 1.0, 0.0)

	for party_node in party_slot_nodes:
		if party_node != null:
			_set_idle_suspended(party_node, true)

	if party_root != null:
		party_root.visible = true
		original_party_position = party_root.position
		original_party_modulate = party_root.modulate
		party_root.position = original_party_position
		party_root.modulate = original_party_modulate

	for slot_index in party_slot_nodes.size():
		var party_node := party_slot_nodes[slot_index]
		if party_node == null or not party_node.visible:
			continue
		active_party_indices.append(slot_index)
		party_intro_positions[slot_index] = party_node.position
		party_intro_scales[slot_index] = party_node.scale
		party_intro_modulates[slot_index] = party_node.modulate

	for list_index in active_party_indices.size():
		var slot_index := active_party_indices[list_index]
		var party_node := party_slot_nodes[slot_index]
		var final_position: Vector2 = party_intro_positions[slot_index]
		var final_scale: Vector2 = party_intro_scales[slot_index]
		var final_modulate: Color = party_intro_modulates[slot_index]
		var final_global_position := party_node.global_position
		var final_global_scale := party_node.global_scale
		var slot_color := party_slot_colors[slot_index] if slot_index < party_slot_colors.size() else TILE_RED
		var profile_id := _attack_profile_for_party_slot(slot_index, slot_color)
		var delay := float(list_index) * OPENING_PARTY_SLOT_STAGGER
		var start_position := final_position + OPENING_PARTY_INTRO_OFFSET
		var middle_position := final_position + OPENING_PARTY_INTRO_HOP_OFFSET
		match profile_id:
			ATTACK_PROFILE_MAGE:
				start_position = final_position
				middle_position = final_position
			ATTACK_PROFILE_ARCHER:
				start_position = final_position + Vector2(0.0, -235.0)
				middle_position = final_position + Vector2(0.0, 16.0)
			ATTACK_PROFILE_THIEF:
				start_position = final_position
				middle_position = final_position
			ATTACK_PROFILE_FIRE, ATTACK_PROFILE_BEAST:
				start_position = final_position + Vector2(-320.0, 95.0)
				middle_position = final_position + Vector2(34.0, -30.0)
		party_node.position = start_position
		party_node.scale = final_scale * Vector2(0.92, 1.08)
		party_node.modulate = Color(final_modulate.r, final_modulate.g, final_modulate.b, 0.0)
		var entrance_effect_delay := _party_entrance_effect_start_delay(profile_id, delay)
		_play_sound_after_delay(_party_appear_sound_for_slot(slot_index, slot_color), -5.0, entrance_effect_delay)
		_play_party_entrance_effect(profile_id, final_global_position, final_global_scale, entrance_effect_delay)
		var party_tween := create_tween()
		party_tween.tween_interval(delay)
		party_tween.tween_property(party_node, "modulate:a", final_modulate.a, OPENING_PARTY_INTRO_DURATION * 0.22)
		party_tween.parallel().tween_property(party_node, "position", middle_position, OPENING_PARTY_INTRO_DURATION * 0.52).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		party_tween.parallel().tween_property(party_node, "scale", final_scale * Vector2(1.04, 0.98), OPENING_PARTY_INTRO_DURATION * 0.52)
		party_tween.tween_property(party_node, "position", final_position, OPENING_PARTY_INTRO_DURATION * 0.36).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		party_tween.parallel().tween_property(party_node, "scale", final_scale, OPENING_PARTY_INTRO_DURATION * 0.28)
		party_intro_wait = maxf(party_intro_wait, delay + OPENING_PARTY_INTRO_DURATION)

	for list_index in active_enemy_indices.size():
		var enemy_index := active_enemy_indices[list_index]
		var enemy_node := enemy_nodes[enemy_index]
		var original_position: Vector2 = enemy_intro_positions[enemy_index]
		var original_scale: Vector2 = enemy_intro_scales[enemy_index]
		var enemy_tween := create_tween()
		enemy_tween.set_parallel(true)
		enemy_tween.tween_property(
			enemy_node,
			"position",
			original_position,
			OPENING_ENEMY_INTRO_DURATION
		).set_delay(float(list_index) * OPENING_ENEMY_STAGGER).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		enemy_tween.tween_property(
			enemy_node,
			"scale",
			original_scale,
			OPENING_ENEMY_INTRO_DURATION
		).set_delay(float(list_index) * OPENING_ENEMY_STAGGER).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		enemy_tween.tween_property(
			enemy_node,
			"modulate:a",
			1.0,
			OPENING_ENEMY_INTRO_DURATION * 0.75
		).set_delay(float(list_index) * OPENING_ENEMY_STAGGER)

	var intro_wait := maxf(
		party_intro_wait,
		OPENING_ENEMY_INTRO_DURATION + maxf(float(active_enemy_indices.size() - 1), 0.0) * OPENING_ENEMY_STAGGER
	)
	await get_tree().create_timer(intro_wait + OPENING_POST_INTRO_DELAY).timeout

	if party_root != null:
		party_root.position = original_party_position
		party_root.modulate = original_party_modulate

	for enemy_index in active_enemy_indices:
		var enemy_node := enemy_nodes[enemy_index]
		enemy_node.position = enemy_intro_positions[enemy_index]
		enemy_node.scale = enemy_intro_scales[enemy_index]
		enemy_node.modulate = Color.WHITE
		_position_enemy_labels(enemy_index)
		_set_idle_suspended(enemy_node, false)

	for slot_index in active_party_indices:
		var party_node := party_slot_nodes[slot_index]
		if party_node != null:
			party_node.position = party_intro_positions[slot_index]
			party_node.scale = party_intro_scales[slot_index]
			party_node.modulate = party_intro_modulates[slot_index]
			_set_idle_suspended(party_node, false)


func _on_bgm_player_finished() -> void:
	if bgm_player == null:
		return
	if battle_state == BattleState.VICTORY or battle_state == BattleState.DEFEAT:
		return
	if returning_to_main_menu:
		return
	if not _battle_music_enabled():
		return
	_set_audio_stream_looping(bgm_player.stream)
	bgm_player.volume_db = _battle_music_volume_db()
	bgm_player.play()


func _audio_stream_from_path(path: String) -> AudioStream:
	var clean_path := path.strip_edges()
	if clean_path == "":
		return null
	if audio_stream_cache.has(clean_path):
		return audio_stream_cache[clean_path] as AudioStream
	if not ResourceLoader.exists(clean_path):
		return null
	var stream := load(clean_path) as AudioStream
	if stream != null:
		_set_audio_stream_looping(stream)
		audio_stream_cache[clean_path] = stream
	return stream


func _configured_stage_bgm_stream(stage_index: int) -> AudioStream:
	var stage_music_path := String(current_stage_timeline_hooks.get("stage_music_path", "")).strip_edges()
	var stage_stream := _audio_stream_from_path(stage_music_path)
	if stage_stream != null:
		return stage_stream
	var boss_stage := stage_index == boss_stage_index or _safe_bool(current_stage_layout.get("boss_stage", false))
	var config_key := "boss_music_path" if boss_stage else "battle_music_path"
	var configured_path := String(battle_config.get(config_key, "")).strip_edges()
	var configured_stream := _audio_stream_from_path(configured_path)
	if configured_stream != null:
		return configured_stream
	if worldboss_raid_runtime_enabled and worldboss_raid_runtime_mode == "worldboss":
		return WORLDBOSS_BGM_STREAM
	return BOSS_BGM_STREAM if boss_stage else BGM_STREAM


func _apply_music_swap_entry(entry: Dictionary) -> void:
	if bgm_player == null or embedded_preview_mode:
		return
	if not _battle_music_enabled():
		bgm_player.stop()
		return
	var music_path := String(entry.get("music_path", entry.get("path", ""))).strip_edges()
	var desired_stream := _audio_stream_from_path(music_path)
	if desired_stream == null:
		var use_tag := String(entry.get("use", "")).strip_edges().to_lower()
		if use_tag == "boss":
			desired_stream = _audio_stream_from_path(String(battle_config.get("boss_music_path", "")).strip_edges())
			if desired_stream == null:
				desired_stream = BOSS_BGM_STREAM
		elif use_tag == "battle":
			desired_stream = _audio_stream_from_path(String(battle_config.get("battle_music_path", "")).strip_edges())
			if desired_stream == null:
				desired_stream = BGM_STREAM
	if desired_stream == null:
		return
	_set_audio_stream_looping(desired_stream)
	bgm_player.volume_db = _battle_music_volume_db()
	if bgm_player.stream == desired_stream and bgm_player.playing:
		return
	bgm_player.stop()
	bgm_player.stream = desired_stream
	bgm_player.play()


func _apply_stage_bgm(stage_index: int) -> void:
	if bgm_player == null:
		return
	if embedded_preview_mode:
		bgm_player.stop()
		return
	if not _battle_music_enabled():
		bgm_player.stop()
		return
	var desired_stream := _configured_stage_bgm_stream(stage_index)
	if desired_stream == null:
		return
	_set_audio_stream_looping(desired_stream)
	bgm_player.volume_db = _battle_music_volume_db()
	if bgm_player.stream == desired_stream and bgm_player.playing:
		return
	bgm_player.stop()
	bgm_player.stream = desired_stream
	bgm_player.play()


func _layout_enemy_slots(active_count: int) -> void:
	var positions := _enemy_positions_for_count(active_count)
	for index in enemy_nodes.size():
		if index >= positions.size():
			continue
		var position: Vector2 = positions[index]
		enemy_nodes[index].position = position
		_position_enemy_labels(index)
	_refresh_embedded_preview_overlay()


func _enemy_positions_for_count(active_count: int) -> Array[Vector2]:
	if embedded_preview_mode and embedded_preview_layout_mode == "mission_forge_desktop" and embedded_preview_board_only:
		return _embedded_preview_enemy_positions_for_count(active_count)
	match active_count:
		1:
			return [Vector2(506.0, 404.0)]
		2:
			return [Vector2(430.0, 390.0), Vector2(556.0, 348.0)]
		3:
			return [Vector2(426.74417, 390.39774), Vector2(555.74414, 347.3977), Vector2(548.0, 472.99994)]
		4:
			return [Vector2(430.0, 358.0), Vector2(556.0, 342.0), Vector2(432.0, 480.0), Vector2(562.0, 464.0)]
		_:
			var positions: Array[Vector2] = []
			var columns := maxi(active_count, 1)
			for index in range(active_count):
				var x := lerpf(410.0, 570.0, float(index) / maxf(float(columns - 1), 1.0))
				var y := 405.0 + (float(index % 2) - 0.5) * 96.0
				positions.append(Vector2(x, y))
			return positions


func _embedded_preview_enemy_positions_for_count(active_count: int) -> Array[Vector2]:
	var preview_size := _embedded_preview_canvas_size()
	match active_count:
		1:
			return [Vector2(preview_size.x * 0.79, preview_size.y * 0.50)]
		2:
			return [
				Vector2(preview_size.x * 0.74, preview_size.y * 0.49),
				Vector2(preview_size.x * 0.85, preview_size.y * 0.43),
			]
		3:
			return [
				Vector2(preview_size.x * 0.74, preview_size.y * 0.49),
				Vector2(preview_size.x * 0.85, preview_size.y * 0.43),
				Vector2(preview_size.x * 0.84, preview_size.y * 0.61),
			]
		4:
			return [
				Vector2(preview_size.x * 0.74, preview_size.y * 0.44),
				Vector2(preview_size.x * 0.86, preview_size.y * 0.40),
				Vector2(preview_size.x * 0.75, preview_size.y * 0.62),
				Vector2(preview_size.x * 0.87, preview_size.y * 0.58),
			]
		_:
			var positions: Array[Vector2] = []
			var columns := maxi(active_count, 1)
			for index in range(active_count):
				var x := lerpf(preview_size.x * 0.73, preview_size.x * 0.89, float(index) / maxf(float(columns - 1), 1.0))
				var y := preview_size.y * 0.51 + (float(index % 2) - 0.5) * (preview_size.y * 0.16)
				positions.append(Vector2(x, y))
			return positions


func _position_enemy_labels(index: int) -> void:
	if index >= enemy_nodes.size():
		return
	var enemy := enemy_nodes[index]
	var enemy_rect := _sprite_visual_rect(enemy)
	var enemy_center_x := enemy_rect.position.x + enemy_rect.size.x * 0.5
	var enemy_top_y := enemy_rect.position.y
	var bar_global_position := Vector2(enemy_center_x + ENEMY_HEALTH_BAR_X_OFFSET, enemy_top_y - ENEMY_HEALTH_BAR_TOP_MARGIN)
	var bar_rect := Rect2(bar_global_position - ENEMY_HEALTH_BAR_LAYOUT_SIZE * 0.5, ENEMY_HEALTH_BAR_LAYOUT_SIZE)
	if index < enemy_bar_nodes.size():
		var bar := enemy_bar_nodes[index]
		if bar != null:
			var bar_parent := bar.get_parent() as Node2D
			bar.position = bar_parent.to_local(bar_global_position) if bar_parent != null else bar_global_position
	if index < enemy_fill_nodes.size():
		var fill := enemy_fill_nodes[index]
		if fill != null:
			var fill_parent := fill.get_parent() as Node2D
			fill.position = fill_parent.to_local(bar_global_position) if fill_parent != null else bar_global_position
			if index < enemy_fill_positions.size():
				enemy_fill_positions[index] = fill.position
	if index < enemy_timer_labels.size():
		var timer_label := enemy_timer_labels[index]
		timer_label.position = Vector2(
			bar_rect.position.x - timer_label.size.x - ENEMY_TURN_COUNTER_GAP,
			bar_rect.position.y + bar_rect.size.y * 0.5 - timer_label.size.y * 0.5
		)
	if index < enemy_target_labels.size():
		var target_label := enemy_target_labels[index]
		enemy_target_labels[index].position = Vector2(
			enemy_center_x - target_label.size.x * 0.5,
			bar_global_position.y - ENEMY_TARGET_LABEL_GAP
		)
	if index < enemy_name_labels.size():
		var name_label := enemy_name_labels[index]
		enemy_name_labels[index].position = Vector2(
			enemy_center_x - name_label.size.x * 0.5,
			bar_global_position.y - ENEMY_HEALTH_LABEL_GAP
		)


func _sprite_visual_rect(sprite: Sprite2D) -> Rect2:
	if sprite == null:
		return Rect2()
	var texture_size := Vector2.ZERO
	if sprite.texture != null:
		texture_size = sprite.texture.get_size()
	elif sprite.region_enabled:
		texture_size = sprite.region_rect.size
	var global_scale_abs := Vector2(absf(sprite.global_scale.x), absf(sprite.global_scale.y))
	var scaled_size := Vector2(texture_size.x * global_scale_abs.x, texture_size.y * global_scale_abs.y)
	var scaled_offset := Vector2(sprite.offset.x * sprite.global_scale.x, sprite.offset.y * sprite.global_scale.y)
	var top_left := sprite.global_position + scaled_offset
	if sprite.centered:
		top_left -= scaled_size * 0.5
	return Rect2(top_left, scaled_size)


func _apply_enemy_visual(index: int, enemy_data: Dictionary) -> void:
	if index >= enemy_nodes.size():
		return
	var enemy := enemy_nodes[index]
	var base_scale := enemy_default_scales[index] if index < enemy_default_scales.size() else enemy.scale
	var base_offset := enemy_default_offsets[index] if index < enemy_default_offsets.size() else Vector2.ZERO
	var visual_scale := maxf(_safe_float(enemy_data.get("visual_scale", 1.0), 1.0), 0.1)
	enemy.scale = base_scale * visual_scale
	enemy.flip_h = _safe_bool(enemy_data.get("flip_h", enemy_data.get("face_player", pvp_duel_enabled)))
	enemy.offset = base_offset + _vector2_from_variant(enemy_data.get("visual_offset", Vector2.ZERO), Vector2.ZERO)
	var texture_path := String(enemy_data.get("texture_path", ""))
	if texture_path == "":
		return
	var texture := load(texture_path) as Texture2D
	if texture != null:
		enemy.texture = texture


func _clear_board_tiles() -> void:
	if active_hammer_slot != -1:
		_cancel_hammer_selection()
	_clear_board_input_lock_shadow_sprites()
	for tile in slot_tiles:
		if tile == null:
			continue
		var sprite: Sprite2D = tile["sprite"]
		if is_instance_valid(sprite):
			sprite.queue_free()
	slot_tiles.clear()


func _rebuild_board(animate_from_top: bool, message: String, fall_time: float = BOARD_REBUILD_FALL_TIME) -> void:
	_clear_link()
	_clear_board_tiles()
	slot_tiles.resize(board_slots.size())

	var board_ready := false
	var opening_board_variant: Variant = current_stage_board_hooks.get("opening_board", {})
	if opening_board_variant is Dictionary and not (opening_board_variant as Dictionary).is_empty():
		board_ready = _build_authored_opening_board(animate_from_top, fall_time)
		if not board_ready:
			_clear_board_tiles()
			slot_tiles.resize(board_slots.size())
	for attempt in MAX_BOARD_REROLL_ATTEMPTS:
		if board_ready:
			break
		for slot_index in board_slots.size():
			slot_tiles[slot_index] = _create_tile_state(_random_tile_kind(), slot_index, animate_from_top, fall_time)
		_apply_stage_gimmicks_to_board()
		if _board_has_available_turn_action():
			board_ready = true
			break
		_clear_board_tiles()
		slot_tiles.resize(board_slots.size())

	if not board_ready:
		for slot_index in board_slots.size():
			slot_tiles[slot_index] = _create_tile_state(BASIC_TILE_KINDS[slot_index % BASIC_TILE_KINDS.size()], slot_index, animate_from_top, fall_time)
		_apply_stage_gimmicks_to_board()
	current_stage_opening_board_consumed = true

	if animate_from_top:
		await get_tree().create_timer(fall_time).timeout

	if message != "":
		_flash_status(message)


func _board_has_available_link() -> bool:
	for slot_index in slot_tiles.size():
		var tile = slot_tiles[slot_index]
		if tile == null:
			continue
		if _tile_has_blocking_gimmick(tile) or _tile_uses_manual_selection(tile):
			continue
		var kind: String = tile["kind"]
		if not BASIC_TILE_KINDS.has(kind) and not _is_linkable_special(kind):
			continue
		var start_color := ""
		if BASIC_TILE_KINDS.has(kind):
			start_color = kind
		var has_basic := BASIC_TILE_KINDS.has(kind)
		var special_family := _updated_link_special_family("", kind)
		if _search_link_path([slot_index], start_color, kind, has_basic, special_family):
			return true
	return false


func _board_has_available_turn_action() -> bool:
	if _board_has_available_link():
		return true
	for slot_index in slot_tiles.size():
		var tile = slot_tiles[slot_index]
		if tile == null:
			continue
		if int(tile.get("gimmick_type", 0)) == GIMMICK_SHIFT and _shift_slot_has_target(slot_index):
			return true
		if _base_special_kind(String(tile.get("kind", ""))) == TILE_HAMMER and _hammer_slot_has_target(slot_index):
			return true
	return false


func _pvp_duel_ai_choose_plan() -> Dictionary:
	var policy := _pvp_duel_ai_policy()
	var candidates := _pvp_duel_ai_live_candidates(policy)
	if candidates.is_empty():
		return {}
	var depth := _pvp_duel_ai_search_depth(policy)
	var use_minimax := _pvp_duel_ai_minimax_enabled(policy)
	for index in candidates.size():
		var candidate := candidates[index] as Dictionary
		candidate["score"] = _pvp_duel_ai_minimax_plan_score(candidate, policy, depth) if use_minimax else float(candidate.get("score", 0.0))
		candidates[index] = candidate
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.get("score", 0.0)) > float(b.get("score", 0.0))
	)
	return _pvp_duel_ai_pick_candidate(candidates)


func _pvp_duel_ai_live_candidates(policy: Dictionary = {}) -> Array[Dictionary]:
	var cap := _pvp_duel_ai_candidate_cap(policy)
	var candidates: Array[Dictionary] = []
	for link_candidate in _pvp_duel_ai_generate_live_link_candidates(cap * 3):
		candidates.append(link_candidate)
	if candidates.is_empty():
		var link_plan := _pvp_duel_ai_choose_link_plan()
		if not link_plan.is_empty():
			candidates.append(link_plan)
	var hammer_plan := _pvp_duel_ai_choose_hammer_plan()
	if not hammer_plan.is_empty():
		candidates.append(hammer_plan)
	var shift_plan := _pvp_duel_ai_choose_shift_plan()
	if not shift_plan.is_empty():
		candidates.append(shift_plan)
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.get("score", 0.0)) > float(b.get("score", 0.0))
	)
	return candidates.slice(0, mini(cap, candidates.size()))


func _pvp_duel_ai_choose_link_plan() -> Dictionary:
	var candidates := _pvp_duel_ai_generate_live_link_candidates(_pvp_duel_ai_candidate_cap() * 2)
	if candidates.is_empty():
		for slot_index in slot_tiles.size():
			var path := _pvp_duel_ai_greedy_path_from(slot_index)
			if path.size() < MIN_LINK_LENGTH:
				continue
			var score := _pvp_duel_ai_path_score(path)
			candidates.append({
				"type": "path",
				"path": path,
				"score": score,
			})
	if candidates.is_empty():
		return {}
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.get("score", 0.0)) > float(b.get("score", 0.0))
	)
	return _pvp_duel_ai_pick_candidate(candidates)


func _pvp_duel_ai_generate_live_link_candidates(limit: int) -> Array[Dictionary]:
	var candidates: Array[Dictionary] = []
	var seen := {}
	var budget := {
		"count": 0,
		"max": maxi(limit * 12, 80),
	}
	for start_slot in slot_tiles.size():
		if candidates.size() >= limit * 4 or int(budget.get("count", 0)) >= int(budget.get("max", 0)):
			break
		var tile = slot_tiles[start_slot]
		if tile == null or _tile_has_blocking_gimmick(tile) or _tile_uses_manual_selection(tile):
			continue
		var start_kind := String(tile.get("kind", ""))
		if not BASIC_TILE_KINDS.has(start_kind) and not _is_linkable_special(start_kind):
			continue
		_pvp_duel_ai_collect_live_paths([start_slot], candidates, seen, limit * 4, budget)
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.get("score", 0.0)) > float(b.get("score", 0.0))
	)
	return candidates.slice(0, mini(limit, candidates.size()))


func _pvp_duel_ai_collect_live_paths(path: Array[int], candidates: Array[Dictionary], seen: Dictionary, limit: int, budget: Dictionary) -> void:
	if path.is_empty() or path.size() >= PVP_DUEL_AI_MAX_PATH_LENGTH:
		return
	if candidates.size() >= limit or int(budget.get("count", 0)) >= int(budget.get("max", 0)):
		return
	if path.size() >= MIN_LINK_LENGTH and _path_has_basic_tile(path):
		var key := _pvp_duel_ai_path_key(path)
		if not seen.has(key):
			seen[key] = true
			candidates.append({
				"type": "path",
				"path": path.duplicate(),
				"score": _pvp_duel_ai_path_score(path),
			})
	var last_slot := path[path.size() - 1]
	for neighbor in _adjacent_slots(last_slot):
		if path.has(neighbor):
			continue
		var tile = slot_tiles[neighbor]
		if tile == null or _tile_has_blocking_gimmick(tile) or _tile_uses_manual_selection(tile):
			continue
		var candidate_path: Array[int] = path.duplicate()
		candidate_path.append(neighbor)
		if not _path_is_valid(candidate_path):
			continue
		budget["count"] = int(budget.get("count", 0)) + 1
		_pvp_duel_ai_collect_live_paths(candidate_path, candidates, seen, limit, budget)


func _pvp_duel_ai_path_key(path: Array) -> String:
	var pieces: Array[String] = []
	for value in path:
		pieces.append(str(int(value)))
	return ",".join(pieces)


func _pvp_duel_ai_greedy_path_from(start_slot: int) -> Array[int]:
	var empty: Array[int] = []
	if start_slot < 0 or start_slot >= slot_tiles.size():
		return empty
	var start_tile = slot_tiles[start_slot]
	if start_tile == null or _tile_has_blocking_gimmick(start_tile) or _tile_uses_manual_selection(start_tile):
		return empty
	var start_kind := String(start_tile.get("kind", ""))
	if not BASIC_TILE_KINDS.has(start_kind) and not _is_linkable_special(start_kind):
		return empty
	var path: Array[int] = [start_slot]
	while path.size() < PVP_DUEL_AI_MAX_PATH_LENGTH:
		var next_slot := _pvp_duel_ai_best_next_slot(path)
		if next_slot == -1:
			break
		path.append(next_slot)
	if path.size() >= MIN_LINK_LENGTH and _path_has_basic_tile(path):
		return path
	return empty


func _pvp_duel_ai_best_next_slot(path: Array[int]) -> int:
	if path.is_empty():
		return -1
	var best_slot := -1
	var best_score := -999999.0
	var last_slot := path[path.size() - 1]
	for neighbor in _adjacent_slots(last_slot):
		if path.has(neighbor):
			continue
		var tile = slot_tiles[neighbor]
		if tile == null or _tile_has_blocking_gimmick(tile) or _tile_uses_manual_selection(tile):
			continue
		var candidate := path.duplicate()
		candidate.append(neighbor)
		if not _path_is_valid(candidate):
			continue
		var score := _pvp_duel_ai_path_score(candidate)
		if score > best_score:
			best_score = score
			best_slot = neighbor
	return best_slot


func _pvp_duel_ai_path_score(path: Array[int]) -> float:
	if path.is_empty():
		return -999999.0
	var outcome := _build_initial_link_outcome(path)
	return _pvp_duel_ai_outcome_score(outcome, path, float(path.size()) * 8.0)


func _pvp_duel_ai_minimax_enabled(policy: Dictionary = {}) -> bool:
	var source := policy if not policy.is_empty() else _pvp_duel_ai_policy()
	if source.has("minimax_enabled"):
		return _safe_bool(source.get("minimax_enabled", true))
	return _pvp_duel_ai_skill(source) >= 5


func _pvp_duel_ai_search_depth(policy: Dictionary = {}) -> int:
	var source := policy if not policy.is_empty() else _pvp_duel_ai_policy()
	if source.has("search_depth"):
		return clampi(int(source.get("search_depth", 2)), 1, 3)
	var skill := _pvp_duel_ai_skill(source)
	if skill >= 9:
		return 3
	if skill >= 5:
		return 2
	return 1


func _pvp_duel_ai_candidate_cap(policy: Dictionary = {}) -> int:
	var source := policy if not policy.is_empty() else _pvp_duel_ai_policy()
	return clampi(int(source.get("candidate_cap", PVP_DUEL_AI_DEFAULT_CANDIDATE_CAP)), 8, 40)


func _pvp_duel_ai_minimax_plan_score(plan: Dictionary, policy: Dictionary = {}, depth: int = 2) -> float:
	var snapshot := _pvp_duel_ai_board_snapshot()
	var first_result := _pvp_duel_ai_simulate_plan(snapshot, plan, "rival", policy)
	var score := _pvp_duel_ai_score_sim_result(first_result, "rival", policy)
	score += float(plan.get("score", 0.0)) * 0.28
	score += _pvp_duel_ai_plan_special_bonus(plan) * 0.34
	if depth >= 2:
		var counter := _pvp_duel_ai_best_sim_response(first_result.get("board", []), "player", policy, PVP_DUEL_AI_RESPONSE_CANDIDATE_CAP)
		score -= float(counter.get("score", 0.0)) * PVP_DUEL_AI_COUNTER_WEIGHT
		if depth >= 3 and counter.has("board"):
			var followup := _pvp_duel_ai_best_sim_response(counter.get("board", []), "rival", policy, maxi(PVP_DUEL_AI_RESPONSE_CANDIDATE_CAP - 2, 4))
			score += float(followup.get("score", 0.0)) * PVP_DUEL_AI_FOLLOWUP_WEIGHT
	return score


func _pvp_duel_ai_plan_special_bonus(plan: Dictionary) -> float:
	match str(plan.get("type", "")):
		"path":
			var bonus := 0.0
			for slot_index in _typed_int_array(plan.get("path", [])):
				if slot_index < 0 or slot_index >= slot_tiles.size():
					continue
				var tile = slot_tiles[slot_index]
				if tile == null:
					continue
				var kind := String(tile.get("kind", ""))
				if kind == TILE_RAINBOW:
					bonus += 360.0
				elif _is_persistent_special(kind):
					bonus += 220.0
					if _safe_bool(tile.get("special_powered", false)):
						bonus += 140.0
			return bonus
		"hammer", "shift":
			return 90.0
		_:
			return 0.0


func _pvp_duel_ai_board_snapshot() -> Array:
	var snapshot: Array = []
	for tile in slot_tiles:
		if tile == null:
			snapshot.append(null)
			continue
		snapshot.append({
			"kind": String(tile.get("kind", "")),
			"special_powered": _safe_bool(tile.get("special_powered", false)),
			"gimmick_type": int(tile.get("gimmick_type", 0)),
			"gimmick_blocks_link": _safe_bool(tile.get("gimmick_blocks_link", false)),
		})
	return snapshot


func _pvp_duel_ai_clone_snapshot(snapshot: Array) -> Array:
	var clone: Array = []
	for tile in snapshot:
		clone.append((tile as Dictionary).duplicate(true) if tile is Dictionary else null)
	return clone


func _pvp_duel_ai_simulate_plan(snapshot: Array, plan: Dictionary, owner: String, policy: Dictionary = {}) -> Dictionary:
	var board := _pvp_duel_ai_clone_snapshot(snapshot)
	match str(plan.get("type", "")):
		"shift":
			var source_slot := int(plan.get("source_slot", -1))
			var target_slot := int(plan.get("target_slot", -1))
			if source_slot >= 0 and source_slot < board.size() and target_slot >= 0 and target_slot < board.size():
				var tmp = board[source_slot]
				board[source_slot] = board[target_slot]
				board[target_slot] = tmp
			var followup := _pvp_duel_ai_best_sim_response(board, owner, policy)
			followup["score"] = float(followup.get("score", 0.0)) + 32.0
			return followup
		"hammer":
			return _pvp_duel_ai_simulate_hammer(board, int(plan.get("source_slot", -1)), int(plan.get("target_slot", -1)), owner)
		"path":
			return _pvp_duel_ai_simulate_path(board, _typed_int_array(plan.get("path", [])), owner)
		_:
			return _pvp_duel_ai_empty_sim_result(board)


func _pvp_duel_ai_empty_sim_result(board: Array) -> Dictionary:
	return {
		"board": board,
		"color_counts": _pvp_duel_ai_empty_color_counts(),
		"heal": 0,
		"destroyed_count": 0,
		"special_count": 0,
		"chain_count": 0,
	}


func _pvp_duel_ai_empty_color_counts() -> Dictionary:
	return {
		TILE_RED: 0,
		TILE_BLUE: 0,
		TILE_GREEN: 0,
		TILE_YELLOW: 0,
	}


func _pvp_duel_ai_simulate_path(board: Array, path: Array[int], owner: String) -> Dictionary:
	var result := _pvp_duel_ai_empty_sim_result(board)
	if path.size() < MIN_LINK_LENGTH or not _pvp_duel_ai_sim_path_is_valid(board, path):
		return result
	var color_counts: Dictionary = result["color_counts"]
	var destroy_slots: Array[int] = []
	var armed_specials: Array[Dictionary] = []
	var pending_specials: Array[int] = []
	var current_color := ""
	for slot_index in path:
		if slot_index < 0 or slot_index >= board.size() or board[slot_index] is not Dictionary:
			continue
		var tile := board[slot_index] as Dictionary
		var kind := String(tile.get("kind", ""))
		if BASIC_TILE_KINDS.has(kind):
			destroy_slots.append(slot_index)
			current_color = kind
			color_counts[kind] = int(color_counts.get(kind, 0)) + 1
			for pending_slot in pending_specials:
				armed_specials.append({"slot": pending_slot, "source_color": current_color})
			pending_specials.clear()
		elif kind == TILE_RAINBOW:
			destroy_slots.append(slot_index)
		elif _is_persistent_special(kind):
			if current_color != "":
				armed_specials.append({"slot": slot_index, "source_color": current_color})
			else:
				pending_specials.append(slot_index)
	result["destroyed_count"] = destroy_slots.size()
	_pvp_duel_ai_apply_destroy_slots(board, destroy_slots)
	var chain_count := 0
	while not armed_specials.is_empty() and chain_count < 3:
		chain_count += 1
		var wave_destroy: Array[int] = []
		var next_armed: Array[Dictionary] = []
		for spec in armed_specials:
			var source_slot := int(spec.get("slot", -1))
			if source_slot < 0 or source_slot >= board.size() or board[source_slot] is not Dictionary:
				continue
			var source_color := String(spec.get("source_color", ""))
			var tile := board[source_slot] as Dictionary
			var kind := _base_special_kind(String(tile.get("kind", "")))
			if not wave_destroy.has(source_slot):
				wave_destroy.append(source_slot)
			if kind == TILE_POTION:
				result["heal"] = int(result.get("heal", 0)) + _pvp_duel_ai_sim_heal_amount(owner, tile)
			for target_slot in _pvp_duel_ai_sim_special_targets(board, source_slot, source_color):
				if not wave_destroy.has(target_slot):
					wave_destroy.append(target_slot)
		for slot_index in wave_destroy:
			if slot_index < 0 or slot_index >= board.size() or board[slot_index] is not Dictionary:
				continue
			var tile := board[slot_index] as Dictionary
			var kind := String(tile.get("kind", ""))
			if BASIC_TILE_KINDS.has(kind):
				color_counts[kind] = int(color_counts.get(kind, 0)) + 1
			elif _is_persistent_special(kind):
				next_armed.append({"slot": slot_index, "source_color": _pvp_duel_ai_dominant_color(color_counts)})
		result["destroyed_count"] = int(result.get("destroyed_count", 0)) + wave_destroy.size()
		result["special_count"] = int(result.get("special_count", 0)) + armed_specials.size()
		_pvp_duel_ai_apply_destroy_slots(board, wave_destroy)
		_pvp_duel_ai_sim_collapse_and_refill(board, chain_count)
		armed_specials = next_armed
	result["chain_count"] = chain_count
	result["board"] = board
	return result


func _pvp_duel_ai_simulate_hammer(board: Array, source_slot: int, target_slot: int, owner: String) -> Dictionary:
	if source_slot < 0 or source_slot >= board.size() or target_slot < 0 or target_slot >= board.size() or board[target_slot] is not Dictionary:
		return _pvp_duel_ai_empty_sim_result(board)
	var target_tile := board[target_slot] as Dictionary
	var source_color := String(target_tile.get("kind", ""))
	var destroy_slots: Array[int] = [source_slot]
	for slot_index in board.size():
		if board[slot_index] is not Dictionary:
			continue
		var tile := board[slot_index] as Dictionary
		if String(tile.get("kind", "")) == source_color:
			destroy_slots.append(slot_index)
	var result := _pvp_duel_ai_empty_sim_result(board)
	var color_counts: Dictionary = result["color_counts"]
	if BASIC_TILE_KINDS.has(source_color):
		color_counts[source_color] = destroy_slots.size()
	result["destroyed_count"] = destroy_slots.size()
	result["special_count"] = 1
	_pvp_duel_ai_apply_destroy_slots(board, destroy_slots)
	_pvp_duel_ai_sim_collapse_and_refill(board, 1)
	result["board"] = board
	return result


func _pvp_duel_ai_apply_destroy_slots(board: Array, destroy_slots: Array[int]) -> void:
	for slot_index in destroy_slots:
		if slot_index < 0 or slot_index >= board.size():
			continue
		board[slot_index] = null


func _pvp_duel_ai_sim_collapse_and_refill(board: Array, refill_wave: int) -> void:
	for column in columns:
		var survivors: Array = []
		for slot_variant in column:
			var slot_index := int(slot_variant)
			if slot_index >= 0 and slot_index < board.size() and board[slot_index] is Dictionary:
				survivors.append(board[slot_index])
			if slot_index >= 0 and slot_index < board.size():
				board[slot_index] = null
		var open_slots := column.size() - survivors.size()
		for row in range(survivors.size() - 1, -1, -1):
			var target_slot := int(column[column.size() - 1 - (survivors.size() - 1 - row)])
			board[target_slot] = survivors[row]
		for spawn_index in open_slots:
			var spawn_slot := int(column[spawn_index])
			board[spawn_slot] = {
				"kind": _pvp_duel_ai_sim_refill_kind(spawn_slot, refill_wave + spawn_index),
				"special_powered": false,
				"gimmick_type": 0,
				"gimmick_blocks_link": false,
			}


func _pvp_duel_ai_sim_refill_kind(slot_index: int, seed_offset: int) -> String:
	return BASIC_TILE_KINDS[abs(slot_index + seed_offset) % BASIC_TILE_KINDS.size()]


func _pvp_duel_ai_sim_special_targets(board: Array, source_slot: int, source_color: String) -> Array[int]:
	if source_slot < 0 or source_slot >= board.size() or board[source_slot] is not Dictionary:
		return []
	var tile := board[source_slot] as Dictionary
	var kind := _base_special_kind(String(tile.get("kind", "")))
	var advanced := _safe_bool(tile.get("special_powered", false))
	match kind:
		TILE_BOMB:
			return _pvp_duel_ai_filter_existing_slots(board, _dynamite_slots(source_slot) if advanced else _bomb_slots(source_slot))
		TILE_ARROW:
			return _pvp_duel_ai_nearest_extra_slots(board, source_slot, 12 if advanced else 6)
		TILE_SWORD:
			return _pvp_duel_ai_filter_existing_slots(board, _double_sword_lines(source_slot) if advanced else _best_sword_line(source_slot))
		TILE_IGNITE:
			return _pvp_duel_ai_same_color_slots(board, source_slot, source_color, 6)
		_:
			return []


func _pvp_duel_ai_filter_existing_slots(board: Array, slots: Array[int]) -> Array[int]:
	var result: Array[int] = []
	for slot_index in slots:
		if slot_index >= 0 and slot_index < board.size() and board[slot_index] is Dictionary and not result.has(slot_index):
			result.append(slot_index)
	return result


func _pvp_duel_ai_nearest_extra_slots(board: Array, source_slot: int, count: int) -> Array[int]:
	var candidates: Array[int] = []
	for slot_index in board.size():
		if slot_index == source_slot or board[slot_index] is not Dictionary:
			continue
		candidates.append(slot_index)
	candidates.sort_custom(func(a: int, b: int) -> bool:
		return board_slots[a].distance_squared_to(board_slots[source_slot]) < board_slots[b].distance_squared_to(board_slots[source_slot])
	)
	return candidates.slice(0, mini(count, candidates.size()))


func _pvp_duel_ai_same_color_slots(board: Array, source_slot: int, source_color: String, count: int) -> Array[int]:
	var candidates: Array[int] = []
	for slot_index in board.size():
		if slot_index == source_slot or board[slot_index] is not Dictionary:
			continue
		var tile := board[slot_index] as Dictionary
		if String(tile.get("kind", "")) == source_color:
			candidates.append(slot_index)
	candidates.sort_custom(func(a: int, b: int) -> bool:
		return board_slots[a].distance_squared_to(board_slots[source_slot]) < board_slots[b].distance_squared_to(board_slots[source_slot])
	)
	return candidates.slice(0, mini(count, candidates.size()))


func _pvp_duel_ai_sim_heal_amount(owner: String, tile: Dictionary) -> int:
	var ratio := POTION_HEAL_ADVANCED_RATIO if _safe_bool(tile.get("special_powered", false)) else POTION_HEAL_NORMAL_RATIO
	var max_health := pvp_duel_rival_max_health if owner == "rival" else party_max_health
	return maxi(int(round(float(maxi(max_health, 1)) * ratio)), 1)


func _pvp_duel_ai_dominant_color(color_counts: Dictionary) -> String:
	var best_color := TILE_RED
	var best_count := -1
	for color in BASIC_TILE_KINDS:
		var count := int(color_counts.get(color, 0))
		if count > best_count:
			best_color = color
			best_count = count
	return best_color


func _pvp_duel_ai_score_sim_result(result: Dictionary, owner: String, policy: Dictionary = {}) -> float:
	var pressure := _pvp_duel_ai_pressure(policy)
	var combo_bias := _pvp_duel_ai_combo_bias(policy)
	var risk_bias := _pvp_duel_ai_risk_bias(policy)
	var score := float(int(result.get("destroyed_count", 0))) * 5.0
	score += float(int(result.get("special_count", 0))) * lerpf(56.0, 116.0, combo_bias)
	score += float(int(result.get("chain_count", 0))) * lerpf(90.0, 170.0, combo_bias)
	var color_counts: Dictionary = result.get("color_counts", {})
	var preferred_color := _pvp_duel_ai_preferred_color(policy)
	for color in BASIC_TILE_KINDS:
		var amount := maxi(int(color_counts.get(color, 0)), 0)
		if amount <= 0:
			continue
		var attack := _pvp_duel_ai_attack_for_color(color, policy) if owner == "rival" else _pvp_duel_player_attack_for_color(color)
		var combo_count := maxi(amount - MIN_LINK_LENGTH, 0) + maxi(int(result.get("chain_count", 0)), 0)
		var damage := _calculate_party_match_damage(attack, amount, combo_count, 1.0, false)
		score += float(damage) * pressure
		if owner == "rival" and color == preferred_color:
			score += float(attack) * (0.32 + risk_bias * 0.34) + float(amount) * lerpf(14.0, 30.0, combo_bias)
		if owner == "rival" and damage >= party_health:
			score += 7400.0 + risk_bias * 2800.0
		elif owner == "player" and damage >= pvp_duel_rival_health:
			score += 10000.0
	var heal := int(result.get("heal", 0))
	if heal > 0:
		var max_health := pvp_duel_rival_max_health if owner == "rival" else party_max_health
		var current_health := pvp_duel_rival_health if owner == "rival" else party_health
		var missing_ratio := 1.0 - float(current_health) / float(maxi(max_health, 1))
		score += float(heal) * (0.22 + maxf(missing_ratio, 0.0))
	return score


func _pvp_duel_player_attack_for_color(color: String) -> int:
	var matching_slots := _party_slots_for_color(color)
	var best_attack := 0
	for slot_index in matching_slots:
		if slot_index < 0 or slot_index >= party_slot_cards.size():
			continue
		var card := party_slot_cards[slot_index] as Dictionary
		best_attack = maxi(best_attack, _battle_attack_from_card_dict(card if card != null else {}))
	if best_attack <= 0:
		best_attack = int(party_attack_by_color.get(color, DEFAULT_BASE_DAMAGE.get(color, 10)))
	return maxi(best_attack, 1)


func _pvp_duel_ai_best_sim_response(board_variant: Variant, owner: String, policy: Dictionary = {}, limit_override: int = -1) -> Dictionary:
	var board: Array = _pvp_duel_ai_clone_snapshot(board_variant if board_variant is Array else [])
	var cap := clampi(limit_override if limit_override > 0 else PVP_DUEL_AI_RESPONSE_CANDIDATE_CAP, 3, maxi(_pvp_duel_ai_candidate_cap(policy), 3))
	var candidates := _pvp_duel_ai_sim_link_candidates(board, cap)
	var best: Dictionary = _pvp_duel_ai_empty_sim_result(board)
	best["score"] = 0.0
	for candidate in candidates:
		var result := _pvp_duel_ai_simulate_path(_pvp_duel_ai_clone_snapshot(board), _typed_int_array((candidate as Dictionary).get("path", [])), owner)
		var score := _pvp_duel_ai_score_sim_result(result, owner, policy)
		if score > float(best.get("score", -999999.0)):
			result["score"] = score
			best = result
	return best


func _pvp_duel_ai_sim_link_candidates(board: Array, limit: int) -> Array[Dictionary]:
	var candidates: Array[Dictionary] = []
	var seen := {}
	var budget := {
		"count": 0,
		"max": maxi(limit * 10, 60),
	}
	for start_slot in board.size():
		if candidates.size() >= limit * 3 or int(budget.get("count", 0)) >= int(budget.get("max", 0)):
			break
		if board[start_slot] is not Dictionary:
			continue
		var tile := board[start_slot] as Dictionary
		var kind := String(tile.get("kind", ""))
		if _safe_bool(tile.get("gimmick_blocks_link", false)) or (not BASIC_TILE_KINDS.has(kind) and not _is_linkable_special(kind)):
			continue
		_pvp_duel_ai_collect_sim_paths(board, [start_slot], candidates, seen, limit * 3, budget)
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.get("score", 0.0)) > float(b.get("score", 0.0))
	)
	return candidates.slice(0, mini(limit, candidates.size()))


func _pvp_duel_ai_collect_sim_paths(board: Array, path: Array[int], candidates: Array[Dictionary], seen: Dictionary, limit: int, budget: Dictionary) -> void:
	if path.is_empty() or path.size() >= PVP_DUEL_AI_MAX_PATH_LENGTH:
		return
	if candidates.size() >= limit or int(budget.get("count", 0)) >= int(budget.get("max", 0)):
		return
	if path.size() >= MIN_LINK_LENGTH and _pvp_duel_ai_sim_path_has_basic(board, path):
		var key := _pvp_duel_ai_path_key(path)
		if not seen.has(key):
			seen[key] = true
			var result := _pvp_duel_ai_simulate_path(_pvp_duel_ai_clone_snapshot(board), path, "rival")
			candidates.append({"path": path.duplicate(), "score": _pvp_duel_ai_score_sim_result(result, "rival")})
	var last_slot := path[path.size() - 1]
	for neighbor in _adjacent_slots(last_slot):
		if path.has(neighbor) or neighbor < 0 or neighbor >= board.size() or board[neighbor] is not Dictionary:
			continue
		var candidate_path: Array[int] = path.duplicate()
		candidate_path.append(neighbor)
		if not _pvp_duel_ai_sim_path_is_valid(board, candidate_path):
			continue
		budget["count"] = int(budget.get("count", 0)) + 1
		_pvp_duel_ai_collect_sim_paths(board, candidate_path, candidates, seen, limit, budget)


func _pvp_duel_ai_sim_path_has_basic(board: Array, path: Array[int]) -> bool:
	for slot_index in path:
		if slot_index < 0 or slot_index >= board.size() or board[slot_index] is not Dictionary:
			continue
		var tile := board[slot_index] as Dictionary
		if BASIC_TILE_KINDS.has(String(tile.get("kind", ""))):
			return true
	return false


func _pvp_duel_ai_sim_path_is_valid(board: Array, path: Array[int]) -> bool:
	var current_color := ""
	var previous_kind := ""
	var special_family := ""
	for index in path.size():
		var slot_index := path[index]
		if slot_index < 0 or slot_index >= board.size() or board[slot_index] is not Dictionary:
			return false
		var tile := board[slot_index] as Dictionary
		if _safe_bool(tile.get("gimmick_blocks_link", false)):
			return false
		var kind := String(tile.get("kind", ""))
		if index == 0:
			if not BASIC_TILE_KINDS.has(kind) and not _is_linkable_special(kind):
				return false
			if BASIC_TILE_KINDS.has(kind):
				current_color = kind
			special_family = _updated_link_special_family(special_family, kind)
			previous_kind = kind
			continue
		if not _are_adjacent(path[index - 1], slot_index):
			return false
		if not _can_follow_kind(current_color, previous_kind, kind, special_family):
			return false
		if BASIC_TILE_KINDS.has(kind) and (previous_kind == TILE_RAINBOW or current_color == ""):
			current_color = kind
		special_family = _updated_link_special_family(special_family, kind)
		previous_kind = kind
	return true


func _pvp_duel_ai_outcome_score(outcome: Dictionary, path: Array[int] = [], extra_bonus: float = 0.0) -> float:
	var score := extra_bonus
	var policy := _pvp_duel_ai_policy()
	var preferred_color := _pvp_duel_ai_preferred_color(policy)
	var pressure := _pvp_duel_ai_pressure(policy)
	var combo_bias := _pvp_duel_ai_combo_bias(policy)
	var risk_bias := _pvp_duel_ai_risk_bias(policy)
	var color_counts: Dictionary = outcome.get("color_counts", {})
	var damage_multiplier := float(outcome.get("damage_multiplier", 1.0))
	var combo_wave_bonus := maxi(int(outcome.get("combo_wave_bonus", 0)), 0)
	var gimmick_combo_bonus := maxi(int(outcome.get("gimmick_combo_bonus", 0)), 0)
	for color in BASIC_TILE_KINDS:
		var amount := maxi(int(color_counts.get(color, 0)), 0)
		if amount <= 0:
			continue
		var combo_count := maxi(amount - MIN_LINK_LENGTH, 0) + combo_wave_bonus + gimmick_combo_bonus
		var attack := _pvp_duel_ai_attack_for_color(color, policy)
		var damage := _calculate_party_match_damage(attack, amount, combo_count, damage_multiplier, false)
		score += float(damage) * pressure
		if color == preferred_color:
			score += float(attack) * (0.42 + risk_bias * 0.36) + float(amount) * lerpf(16.0, 34.0, combo_bias)
		if damage >= party_health:
			score += 7400.0 + risk_bias * 2800.0
	if int(outcome.get("heal", 0)) > 0:
		var missing_ratio := 1.0 - float(pvp_duel_rival_health) / float(maxi(pvp_duel_rival_max_health, 1))
		score += float(int(outcome.get("heal", 0))) * (0.35 + missing_ratio)
	var gimmick_hits: Array = outcome.get("gimmick_hit_slots", []) if outcome.get("gimmick_hit_slots", []) is Array else []
	score += float(gimmick_hits.size()) * 34.0
	if damage_multiplier > 1.0:
		score += (damage_multiplier - 1.0) * 180.0
	for slot_index in path:
		if slot_index < 0 or slot_index >= slot_tiles.size():
			continue
		score += _pvp_duel_ai_special_slot_score(slot_index, path) * lerpf(0.72, 1.18, combo_bias)
	return score


func _pvp_duel_ai_policy() -> Dictionary:
	var meta := _battle_mode_meta_from_config()
	var meta_policy: Variant = meta.get("ai_policy", {})
	if meta_policy is Dictionary:
		return (meta_policy as Dictionary).duplicate(true)
	var config_policy: Variant = battle_config.get("ai_policy", {})
	if config_policy is Dictionary:
		return (config_policy as Dictionary).duplicate(true)
	return {}


func _pvp_duel_ai_skill(policy: Dictionary = {}) -> int:
	var source := policy if not policy.is_empty() else _pvp_duel_ai_policy()
	return clampi(int(source.get("skill", 5)), 1, 10)


func _pvp_duel_ai_pressure(policy: Dictionary = {}) -> float:
	var source := policy if not policy.is_empty() else _pvp_duel_ai_policy()
	return clampf(float(source.get("pressure", 1.0)), 0.45, 1.35)


func _pvp_duel_ai_combo_bias(policy: Dictionary = {}) -> float:
	var source := policy if not policy.is_empty() else _pvp_duel_ai_policy()
	return clampf(float(source.get("combo_bias", 0.55)), 0.25, 0.95)


func _pvp_duel_ai_risk_bias(policy: Dictionary = {}) -> float:
	var source := policy if not policy.is_empty() else _pvp_duel_ai_policy()
	return clampf(float(source.get("risk_bias", 0.45)), 0.12, 0.88)


func _pvp_duel_ai_preferred_color(policy: Dictionary = {}) -> String:
	var source := policy if not policy.is_empty() else _pvp_duel_ai_policy()
	var preferred := str(source.get("preferred_color", "")).strip_edges().to_lower()
	if preferred == "" and source.get("preferred_colors", []) is Array:
		var colors: Array = source.get("preferred_colors", [])
		if not colors.is_empty():
			preferred = str(colors[0]).strip_edges().to_lower()
	if BASIC_TILE_KINDS.has(preferred):
		return preferred
	var attacks: Dictionary = source.get("attacks", {}) if source.get("attacks", {}) is Dictionary else {}
	var best_color := TILE_RED
	var best_attack := -1
	for color in BASIC_TILE_KINDS:
		var attack := int(attacks.get(color, DEFAULT_BASE_DAMAGE[color]))
		if attack > best_attack:
			best_attack = attack
			best_color = color
	return best_color


func _pvp_duel_ai_attack_for_color(color: String, policy: Dictionary = {}) -> int:
	var source := policy if not policy.is_empty() else _pvp_duel_ai_policy()
	var attacks: Dictionary = source.get("attacks", {}) if source.get("attacks", {}) is Dictionary else {}
	if attacks.has(color):
		return maxi(int(attacks.get(color, DEFAULT_BASE_DAMAGE[color])), 1)
	var attacker_index := _pvp_duel_attacker_index_for_color(color)
	if attacker_index >= 0 and attacker_index < enemies.size():
		var attacker := enemies[attacker_index] as Dictionary
		return maxi(int(attacker.get("damage", attacker.get("raw_damage", DEFAULT_BASE_DAMAGE[color]))), 1)
	return maxi(int(DEFAULT_BASE_DAMAGE[color]), 1)


func _pvp_duel_ai_special_slot_score(slot_index: int, path: Array[int]) -> float:
	var tile = slot_tiles[slot_index]
	if tile == null:
		return 0.0
	var kind := String(tile.get("kind", ""))
	if kind == TILE_RAINBOW:
		return 360.0
	var base_kind := _base_special_kind(kind)
	if base_kind == "":
		return 0.0
	var advanced := _is_advanced_special_tile(tile)
	match base_kind:
		TILE_BOMB:
			return float((_dynamite_slots(slot_index) if advanced else _bomb_slots(slot_index)).size()) * (130.0 if advanced else 92.0)
		TILE_ARROW:
			return 760.0 if advanced else 520.0
		TILE_SWORD:
			return float((_double_sword_lines(slot_index) if advanced else _best_sword_line(slot_index)).size()) * (86.0 if advanced else 64.0)
		TILE_POTION:
			var missing_ratio := 1.0 - float(pvp_duel_rival_health) / float(maxi(pvp_duel_rival_max_health, 1))
			return 44.0 + missing_ratio * (260.0 if advanced else 180.0)
		TILE_IGNITE:
			return 120.0 + float(path.size()) * 7.0
		_:
			return 0.0


func _pvp_duel_ai_pick_candidate(candidates: Array[Dictionary]) -> Dictionary:
	if candidates.is_empty():
		return {}
	var skill := _pvp_duel_ai_skill()
	var top_count := 1
	if skill <= 3:
		top_count = mini(4, candidates.size())
	elif skill <= 6:
		top_count = mini(3, candidates.size())
	elif skill <= 8:
		top_count = mini(2, candidates.size())
	var stumble_chance := clampf(0.34 - float(skill) * 0.028, 0.0, 0.24)
	if top_count > 1 and rng.randf() < stumble_chance:
		return candidates[rng.randi_range(0, top_count - 1)].duplicate(true)
	return candidates[0].duplicate(true)


func _path_has_basic_tile(path: Array[int]) -> bool:
	for slot_index in path:
		if slot_index < 0 or slot_index >= slot_tiles.size():
			continue
		var tile = slot_tiles[slot_index]
		if tile != null and BASIC_TILE_KINDS.has(String(tile.get("kind", ""))):
			return true
	return false


func _pvp_duel_ai_choose_hammer_plan() -> Dictionary:
	var best_plan: Dictionary = {}
	for source_slot in slot_tiles.size():
		var tile = slot_tiles[source_slot]
		if tile == null or _base_special_kind(String(tile.get("kind", ""))) != TILE_HAMMER:
			continue
		active_hammer_slot = source_slot
		for target_slot in _adjacent_slots(source_slot):
			if not _is_valid_hammer_target(target_slot):
				continue
			var outcome := _hammer_outcome_for_target(source_slot, target_slot)
			var path: Array[int] = [source_slot, target_slot]
			var score := _pvp_duel_ai_outcome_score(outcome, path, 90.0)
			if best_plan.is_empty() or score > float(best_plan.get("score", 0.0)):
				best_plan = {
					"type": "hammer",
					"source_slot": source_slot,
					"target_slot": target_slot,
					"score": score,
				}
		active_hammer_slot = -1
	hammer_target_slots.clear()
	return best_plan


func _pvp_duel_ai_choose_shift_plan() -> Dictionary:
	var best_plan: Dictionary = {}
	for source_slot in slot_tiles.size():
		var tile = slot_tiles[source_slot]
		if tile == null or int(tile.get("gimmick_type", 0)) != GIMMICK_SHIFT:
			continue
		active_shift_slot = source_slot
		for target_slot in slot_tiles.size():
			if _is_valid_shift_target(target_slot):
				var score := _pvp_duel_ai_shift_score(source_slot, target_slot)
				if best_plan.is_empty() or score > float(best_plan.get("score", 0.0)):
					best_plan = {
						"type": "shift",
						"source_slot": source_slot,
						"target_slot": target_slot,
						"score": score,
					}
		active_shift_slot = -1
	shift_target_slots.clear()
	return best_plan


func _pvp_duel_ai_shift_score(source_slot: int, target_slot: int) -> float:
	if target_slot < 0 or target_slot >= slot_tiles.size() or source_slot < 0 or source_slot >= slot_tiles.size():
		return 0.0
	var target_tile = slot_tiles[target_slot]
	if target_tile == null:
		return 0.0
	var target_kind := String(target_tile.get("kind", ""))
	var score := 28.0
	var preferred_color := _pvp_duel_ai_preferred_color()
	if target_kind == preferred_color:
		score += 76.0
	for neighbor in _adjacent_slots(source_slot):
		var neighbor_tile = slot_tiles[neighbor]
		if neighbor_tile == null:
			continue
		if String(neighbor_tile.get("kind", "")) == target_kind:
			score += 42.0
	return score


func _search_link_path(path: Array[int], current_color: String, previous_kind: String, has_basic: bool = false, special_family: String = "") -> bool:
	if path.size() >= MIN_LINK_LENGTH:
		if not has_basic:
			return false
		return true

	var last_slot: int = path[path.size() - 1]
	for neighbor in _adjacent_slots(last_slot):
		if path.has(neighbor):
			continue
		var tile = slot_tiles[neighbor]
		if tile == null:
			continue
		if _tile_has_blocking_gimmick(tile) or _tile_uses_manual_selection(tile):
			continue

		var next_kind: String = tile["kind"]
		var next_color := current_color
		if not _can_follow_kind(current_color, previous_kind, next_kind, special_family):
			continue
		if BASIC_TILE_KINDS.has(next_kind) and (previous_kind == TILE_RAINBOW or current_color == ""):
			next_color = next_kind

		var next_path := path.duplicate()
		next_path.append(neighbor)
		var next_has_basic := has_basic or BASIC_TILE_KINDS.has(next_kind)
		var next_special_family := _updated_link_special_family(special_family, next_kind)
		if _search_link_path(next_path, next_color, next_kind, next_has_basic, next_special_family):
			return true
	return false


func _adjacent_slots(slot_index: int) -> Array[int]:
	var neighbors: Array[int] = []
	for other_index in board_slots.size():
		if other_index == slot_index:
			continue
		if _are_adjacent(slot_index, other_index):
			neighbors.append(other_index)
	return neighbors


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


func _is_persistent_special(kind: String) -> bool:
	var base_kind := _base_special_kind(kind)
	return base_kind == TILE_BOMB or base_kind == TILE_ARROW or base_kind == TILE_SWORD or base_kind == TILE_POTION or base_kind == TILE_IGNITE


func _is_linkable_special(kind: String) -> bool:
	return _is_persistent_special(kind) or kind == TILE_RAINBOW


func _special_family(kind: String) -> String:
	match _base_special_kind(kind):
		TILE_BOMB:
			return "bomb"
		TILE_ARROW:
			return "arrow"
		TILE_SWORD:
			return "sword"
		TILE_POTION:
			return "potion"
		TILE_IGNITE:
			return "ignite"
		_:
			return ""


func _make_special_action(kind: String, slot_index: int, source_color: String) -> Dictionary:
	return {
		"kind": kind,
		"slot_index": slot_index,
		"source_color": source_color,
	}


func _special_status_text(kind: String) -> String:
	if kind == TILE_DYNAMITE:
		return "Dynamite detonates."
	match _base_special_kind(kind):
		TILE_BOMB:
			return "Bomb detonates."
		TILE_ARROW:
			return "Arrow volley fires."
		TILE_SWORD:
			return "Sword slash triggers."
		TILE_POTION:
			return "Potion heals the party."
		TILE_IGNITE:
			return "Ignite spreads fire."
		_:
			return ""


func _pvp_duel_all_rival_slots_defeated() -> bool:
	if enemies.is_empty():
		return false
	for enemy in enemies:
		var enemy_dict := enemy as Dictionary
		if _safe_bool(enemy_dict.get("alive", false)) and int(enemy_dict.get("health", 0)) > 0:
			return false
	return true


func _all_enemies_defeated() -> bool:
	if pvp_duel_enabled:
		return pvp_duel_rival_health <= 0 or _pvp_duel_all_rival_slots_defeated()
	for enemy in enemies:
		if enemy["alive"]:
			return false
	return true


func _handle_stage_clear() -> void:
	_hide_party_skill_popup()
	_worldboss_raid_submit_turn_over_if_needed("stage_clear")
	battle_state = BattleState.STAGE_TRANSITION
	if pvp_duel_enabled:
		pvp_duel_rival_health = 0
		battle_state = BattleState.VICTORY
		_show_end_screen(true)
		return
	if not _battle_uses_hellgate_fire_effect():
		_stop_boss_stage_fire_effect()
	if use_legacy_random_chests and rng.randf() < 0.6:
		chest_count += 1
	await _play_stage_clear_quote_if_needed()
	_flash_status("Stage cleared.")
	await _present_stage_treasure_if_needed(current_stage_index)
	_update_hud()

	var next_stage_index := current_stage_index + 1
	if next_stage_index >= battle_stages.size():
		battle_state = BattleState.VICTORY
		_show_end_screen(true)
		return
	
	var parallax_manager = get_node_or_null("PuzzleParallaxManager")
	if parallax_manager and parallax_manager.has_method("play_transition"):
		parallax_manager.play_transition(STAGE_TRANSITION_DURATION)
	
	if enemies_root != null:
		enemies_root.visible = false
	_set_enemy_stage_ui_visible(false)

	var original_party_root_position := party_root.position if party_root != null else Vector2.ZERO
	var original_party_root_modulate := party_root.modulate if party_root != null else Color.WHITE
	for node in party_slot_nodes:
		if node != null:
			_set_idle_suspended(node, true)
	if party_root != null:
		party_root.visible = true
		party_root.modulate = original_party_root_modulate
		var exit_tween := create_tween()
		exit_tween.set_parallel(true)
		exit_tween.tween_property(party_root, "position", original_party_root_position + STAGE_TRANSITION_PARTY_EXIT_OFFSET, STAGE_TRANSITION_PARTY_EXIT_DURATION).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
		exit_tween.tween_property(party_root, "modulate:a", 0.0, STAGE_TRANSITION_PARTY_EXIT_DURATION * 0.75).set_delay(STAGE_TRANSITION_PARTY_EXIT_DURATION * 0.25)
		await exit_tween.finished
		party_root.visible = false
	else:
		await get_tree().create_timer(STAGE_TRANSITION_PARTY_EXIT_DURATION).timeout

	await get_tree().create_timer(maxf(STAGE_TRANSITION_DURATION - STAGE_TRANSITION_PARTY_EXIT_DURATION, 0.0)).timeout

	_load_stage(next_stage_index, false)
	battle_state = BattleState.STAGE_TRANSITION
	if party_root != null:
		party_root.position = original_party_root_position
		party_root.modulate = original_party_root_modulate
	_set_stage_actor_roots_visible(false)
	
	for node in party_slot_nodes:
		if node != null:
			_set_idle_suspended(node, false)
	await _run_stage_start_sequence(false, "", false)
	await _play_opening_battle_intro(true)
	await _play_worldboss_raid_intro_banner_if_needed()
	await _play_stage_intro_quotes_if_needed()
	await _play_pending_first_monster_discoveries()
	if battle_state != BattleState.VICTORY and battle_state != BattleState.DEFEAT:
		_begin_player_turn()


func _show_end_screen(victory: bool) -> void:
	_hide_party_skill_popup()
	if victory:
		_worldboss_raid_set_result_reason("win")
	_worldboss_raid_submit_end_branch(victory, _worldboss_raid_resolved_result_reason(victory))
	_debug_close_combat_debug_panel()
	_debug_reset_combat_speed()
	_hide_combo_ui()
	_stop_boss_stage_fire_effect()
	if bgm_player != null:
		bgm_player.stop()
	_clear_link()
	_set_runtime_hud_visible(false)
	if treasure_hud_icon != null:
		treasure_hud_icon.visible = false
		treasure_hud_icon.scale = treasure_hud_default_scale
	if chest_label != null:
		chest_label.visible = false
	if end_panel != null:
		end_panel.visible = false

	var experience_reward := 0
	var gold := 0
	if victory:
		experience_reward = reward_exp_override if reward_exp_override >= 0 else 120 + current_stage_index * 40
		gold = reward_gold_override if reward_gold_override >= 0 else 80 + current_stage_index * 35
		_prepare_victory_reward_card()
	end_reward_exp = experience_reward
	end_reward_gold = gold
	end_rewards_applied = not victory
	if victory:
		await _play_boss_clear_dialog_if_needed()
	_apply_end_rewards_if_needed(victory)
	_refresh_end_reward_text(victory)

	if victory:
		if end_screen_root != null:
			end_screen_root.visible = false
		if end_screen_chest_reward_reveal != null and is_instance_valid(end_screen_chest_reward_reveal):
			end_screen_chest_reward_reveal.visible = false
	else:
		if end_screen_root != null:
			_show_art_end_screen(victory)
		else:
			_show_fallback_end_panel(victory)

	var reward_sequence_owns_intro := victory and _victory_reward_sequence_owns_intro()
	if not reward_sequence_owns_intro:
		_play_sound(SOUND_VICTORY if victory else SOUND_DEFEAT, -3.0)
	if victory:
		call_deferred("_play_victory_reward_sequence_after_end_screen")


func _victory_reward_sequence_owns_intro() -> bool:
	return battle_state == BattleState.VICTORY and not embedded_preview_mode


func _prepare_victory_reward_card() -> void:
	if reward_card_granted or battle_reward_config.is_empty():
		return
	reward_card_granted = true

	var rarities = battle_reward_config.get("rarities", ["N", "HN", "R"])
	if rarities is not Array:
		rarities = ["N", "HN", "R"]

	var state := _game_state()
	if state == null or not state.has_method("preview_random_card_reward"):
		return
	reward_card_data = state.preview_random_card_reward(rarities)
	reward_card_catalog_id = _safe_int(reward_card_data.get("catalog_id", reward_card_data.get("asset_id", reward_card_data.get("id", 0))), 0)
	if reward_card_data.is_empty() or end_screen_reward_card == null:
		return
	var texture := card_catalog.get_texture_for_level(reward_card_data, "base")
	if texture != null:
		end_screen_reward_card.texture = texture


func _configured_reward_amount(rewards: Dictionary, key: String, fallback: int, first_clear: bool) -> int:
	if rewards.is_empty():
		return fallback
	if first_clear:
		var first_clear_value := int(rewards.get("%s_first_clear" % key, -1))
		if first_clear_value >= 0:
			return first_clear_value
	var repeat_value := int(rewards.get("%s_repeat" % key, -1))
	if repeat_value >= 0:
		return repeat_value
	var base_value := int(rewards.get(key, -1))
	if base_value >= 0:
		return base_value
	return fallback


func _apply_mode_progress_if_needed(victory: bool) -> void:
	if embedded_preview_mode:
		return
	if mode_progress_applied:
		return
	mode_progress_applied = true
	var state := _game_state()
	if state == null or not state.has_method("register_system_event"):
		return
	match str(battle_config.get("mode_tag", "")).strip_edges().to_lower():
		"quest":
			if victory:
				var quest_meta: Dictionary = {}
				var progression_variant: Variant = battle_config.get("progression", {})
				if progression_variant is Dictionary:
					var progression: Dictionary = progression_variant as Dictionary
					var stage_id := str(progression.get("stage_id", "")).strip_edges()
					if stage_id != "":
						quest_meta["stage_id"] = stage_id
				state.register_system_event("quest_battle_clear", 1, quest_meta)
		"battle":
			var battle_mode_meta: Dictionary = {}
			var battle_mode_variant: Variant = battle_config.get("battle_mode", {})
			if battle_mode_variant is Dictionary:
				battle_mode_meta = (battle_mode_variant as Dictionary)
			state.register_system_event("battle_mode_clear", 1, {
				"victory": victory,
				"match_id": str(battle_config.get("match_id", battle_mode_meta.get("match_id", ""))),
				"rival_id": str(battle_config.get("rival_id", battle_mode_meta.get("rival_id", ""))),
			})
		"hellgate":
			if victory:
				state.register_system_event("hellgate_clear", 1, {
					"gate_index": int(battle_config.get("mode_gate_index", 0)),
				})
		"guild":
			if state.has_method("commit_guild_battle_result"):
				state.commit_guild_battle_result(battle_config, victory, _guild_battle_result_context(victory))
		"world_boss", "worldboss", "raid", "boss_raid", "bossraid":
			if state.has_method("commit_worldboss_raid_result"):
				state.commit_worldboss_raid_result(battle_config, victory, _worldboss_raid_result_context(victory))


func _battle_reward_context(first_clear: bool, perfect_clear: bool) -> Dictionary:
	var context: Dictionary = {
		"first_clear": first_clear,
		"perfect_clear": perfect_clear,
	}
	var progression_variant: Variant = battle_config.get("progression", {})
	if progression_variant is Dictionary:
		var progression: Dictionary = progression_variant as Dictionary
		var stage_id: String = str(progression.get("stage_id", "")).strip_edges()
		if stage_id != "":
			context["stage_id"] = stage_id
	return context


func _guild_battle_result_context(victory: bool) -> Dictionary:
	var context: Dictionary = {
		"victory": victory,
		"damage_dealt": guild_battle_damage_dealt,
		"boss_damage_dealt": guild_battle_boss_damage_dealt,
		"damage_taken": party_damage_taken_total,
		"perfect_clear": victory and not party_took_damage and party_damage_taken_total <= 0,
	}
	var guild_meta_variant: Variant = battle_config.get("guild_war", {})
	if guild_meta_variant is Dictionary:
		var guild_meta := guild_meta_variant as Dictionary
		context["match_id"] = str(guild_meta.get("match_id", battle_config.get("match_id", "")))
	return context


func _worldboss_raid_result_context(victory: bool) -> Dictionary:
	return {
		"victory": victory,
		"result_reason": _worldboss_raid_resolved_result_reason(victory),
		"attempt_id": worldboss_raid_attempt_id,
		"mode": worldboss_raid_runtime_mode,
		"game_mode": worldboss_raid_game_mode,
		"seq": worldboss_raid_seq,
		"total_damage": maxi(worldboss_raid_visible_damage, worldboss_raid_submitted_total_damage),
		"visible_damage": worldboss_raid_visible_damage,
		"submitted_total_damage": worldboss_raid_submitted_total_damage,
		"damage_score": worldboss_raid_damage_score,
		"total_block": maxi(worldboss_raid_visible_block, worldboss_raid_submitted_total_block),
		"visible_block": worldboss_raid_visible_block,
		"submitted_total_block": worldboss_raid_submitted_total_block,
		"block_score": worldboss_raid_block_score,
		"phase": worldboss_phase,
		"phase_thresholds": worldboss_phase_thresholds.duplicate(),
		"phase_crossed_this_turn": worldboss_phase_crossed_this_turn.duplicate(),
		"shield_value": worldboss_shield_value,
		"shield_mitigated_total": worldboss_shield_mitigated_total,
		"raid_shared_hp_before": raid_shared_hp_before,
		"raid_shared_hp_after": raid_shared_hp_after,
		"raid_shared_hp_max": raid_shared_hp_max,
		"raid_chunk_index": raid_chunk_index,
		"raid_chunk_crossed": raid_chunk_crossed,
		"raid_assist_state": raid_assist_state,
		"bossraid_helper_cooldown": bossraid_helper_cooldown,
		"bossraid_helper_cooldown_reset": bossraid_helper_cooldown_reset,
		"bossraid_helper_attack_ready": bossraid_helper_attack_ready,
		"bossraid_helper_attack_count": bossraid_helper_attack_count,
		"bossraid_last_helper_action": bossraid_last_helper_action,
		"bossraid_pending_friend_points": bossraid_pending_friend_points,
		"bossraid_total_friend_points": bossraid_total_friend_points,
		"raid_key": worldboss_raid_raid_key,
		"friend_code": worldboss_raid_friend_code,
		"last_endpoint": worldboss_raid_last_endpoint,
		"last_payload": worldboss_raid_last_payload.duplicate(true),
		"damage_log": worldboss_raid_damage_log.duplicate(true),
	}


func _queue_guild_return_context_if_needed(victory: bool) -> void:
	var mode_tag := str(battle_config.get("mode_tag", "")).strip_edges().to_lower()
	if mode_tag != "guild":
		return
	var state := _game_state()
	if state == null or not state.has_method("set_pending_guild_return_context"):
		return
	var return_context: Dictionary = {}
	var configured_context: Variant = battle_config.get("return_context", {})
	if configured_context is Dictionary:
		return_context = (configured_context as Dictionary).duplicate(true)
	return_context["screen"] = str(return_context.get("screen", "guild")).strip_edges()
	return_context["selected_tab"] = clampi(int(return_context.get("selected_tab", 2)), 0, 3)
	return_context["selected_mode"] = str(return_context.get("selected_mode", "joined")).strip_edges()
	return_context["open_result_on_victory"] = victory and _safe_bool(return_context.get("open_result_on_victory", true))
	if _safe_bool(return_context.get("open_result_after_battle", false)):
		return_context["open_result_on_victory"] = true
	state.set_pending_guild_return_context(return_context)


func _queue_menu_return_context_if_needed(victory: bool) -> void:
	var configured_context: Variant = battle_config.get("return_context", {})
	if configured_context is not Dictionary:
		return
	var return_context := (configured_context as Dictionary).duplicate(true)
	var screen := str(return_context.get("screen", "")).strip_edges().to_lower()
	if screen == "" or screen == "guild":
		return
	var state := _game_state()
	if state == null or not state.has_method("set_pending_menu_return_context"):
		return
	return_context["screen"] = screen
	return_context["victory"] = victory
	state.set_pending_menu_return_context(return_context)


func _apply_end_rewards_if_needed(victory: bool) -> void:
	if embedded_preview_mode:
		end_granted_rewards.clear()
		end_first_clear_bonus = false
		end_perfect_clear_bonus = false
		end_perfect_clear_this_run = false
		end_rewards_applied = true
		return
	if end_rewards_applied:
		return
	end_granted_rewards.clear()
	end_first_clear_bonus = false
	end_perfect_clear_bonus = false
	end_perfect_clear_this_run = false
	if not victory:
		_apply_mode_progress_if_needed(false)
		end_rewards_applied = true
		return
	var state := _game_state()
	if state == null:
		_apply_mode_progress_if_needed(true)
		end_rewards_applied = true
		return
	if state.has_method("would_record_quest_stage_clear_from_config"):
		end_first_clear_bonus = _safe_bool(state.would_record_quest_stage_clear_from_config(battle_config))
	if not party_took_damage and party_damage_taken_total <= 0:
		end_perfect_clear_this_run = true
	var reward_bundle: Dictionary = {}
	var rewards_variant: Variant = battle_config.get("rewards", {})
	if rewards_variant is Dictionary:
		reward_bundle = (rewards_variant as Dictionary).duplicate(true)
	end_reward_exp = _configured_reward_amount(reward_bundle, "exp", end_reward_exp, end_first_clear_bonus)
	end_reward_gold = _configured_reward_amount(reward_bundle, "gold", end_reward_gold, end_first_clear_bonus)
	if state.has_method("commit_battle_victory_rewards"):
		var committed: Dictionary = state.commit_battle_victory_rewards(
			battle_config,
			reward_bundle,
			end_reward_exp,
			end_reward_gold,
			end_perfect_clear_this_run,
			reward_card_catalog_id
		)
		end_first_clear_bonus = _safe_bool(committed.get("first_clear", end_first_clear_bonus))
		end_perfect_clear_this_run = _safe_bool(committed.get("perfect_clear_this_run", committed.get("perfect_clear", end_perfect_clear_this_run)))
		end_perfect_clear_bonus = _safe_bool(committed.get("perfect_bonus_awarded", end_perfect_clear_bonus))
		reward_card_data = _reward_dictionary(committed.get("reward_card", reward_card_data))
		reward_card_catalog_id = _safe_int(reward_card_data.get("catalog_id", reward_card_catalog_id), reward_card_catalog_id)
		var granted_variant: Variant = committed.get("granted_rewards", [])
		if granted_variant is Array:
			for reward_variant: Variant in granted_variant:
				if reward_variant is Dictionary:
					end_granted_rewards.append((reward_variant as Dictionary).duplicate(true))
		end_reward_exp = _safe_int(committed.get("exp_reward", end_reward_exp), end_reward_exp)
		end_reward_gold = _safe_int(committed.get("gold_reward", end_reward_gold), end_reward_gold)
		if not reward_card_data.is_empty() and end_screen_reward_card != null:
			var reward_texture := card_catalog.get_texture_for_level(reward_card_data, "base")
			if reward_texture != null:
				end_screen_reward_card.texture = reward_texture
	_apply_mode_progress_if_needed(true)
	if not reward_card_data.is_empty():
		end_granted_rewards.append({
			"label": str(reward_card_data.get("name", "Reward Card")),
			"amount": 1,
			"source": "victory_card"
		})
	end_rewards_applied = true


func _ensure_end_screen_reward_labels() -> void:
	if end_screen_root == null or end_screen_bottom_text_background == null:
		return
	if end_screen_summary_label == null:
		end_screen_summary_label = Label.new()
		end_screen_summary_label.name = "ResultSummaryLabel"
		end_screen_summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		end_screen_summary_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		end_screen_summary_label.add_theme_font_override("font", BATTLE_FONT)
		end_screen_summary_label.add_theme_font_size_override("font_size", 18)
		end_screen_summary_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.88, 1.0))
		end_screen_summary_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
		end_screen_summary_label.add_theme_constant_override("shadow_offset_x", 2)
		end_screen_summary_label.add_theme_constant_override("shadow_offset_y", 2)
		end_screen_root.add_child(end_screen_summary_label)
	if end_screen_reward_list_label == null:
		end_screen_reward_list_label = Label.new()
		end_screen_reward_list_label.name = "RewardListLabel"
		end_screen_reward_list_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		end_screen_reward_list_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		end_screen_reward_list_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		end_screen_reward_list_label.add_theme_font_override("font", BATTLE_FONT)
		end_screen_reward_list_label.add_theme_font_size_override("font_size", 15)
		end_screen_reward_list_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.88, 1.0))
		end_screen_reward_list_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
		end_screen_reward_list_label.add_theme_constant_override("shadow_offset_x", 2)
		end_screen_reward_list_label.add_theme_constant_override("shadow_offset_y", 2)
		end_screen_root.add_child(end_screen_reward_list_label)
	_layout_end_reward_labels()


func _ensure_end_screen_treasure_controls() -> void:
	if end_screen_root == null or end_screen_bottom_text_background == null:
		return
	if end_screen_treasure_icon == null:
		end_screen_treasure_icon = Sprite2D.new()
		end_screen_treasure_icon.name = "TreasureIcon"
		end_screen_treasure_icon.z_as_relative = false
		end_screen_treasure_icon.z_index = 220
		end_screen_treasure_icon.visible = false
		end_screen_root.add_child(end_screen_treasure_icon)
	if end_screen_treasure_open_button == null:
		end_screen_treasure_open_button = Button.new()
		end_screen_treasure_open_button.name = "TreasureOpenButton"
		end_screen_treasure_open_button.text = ""
		end_screen_treasure_open_button.flat = true
		end_screen_treasure_open_button.focus_mode = Control.FOCUS_NONE
		end_screen_treasure_open_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		end_screen_treasure_open_button.z_index = 221
		end_screen_treasure_open_button.visible = false
		end_screen_treasure_open_button.modulate = Color(1.0, 1.0, 1.0, 0.0)
		end_screen_treasure_open_button.pressed.connect(_on_end_screen_treasure_pressed)
		end_screen_root.add_child(end_screen_treasure_open_button)
	if end_screen_treasure_count_label == null:
		end_screen_treasure_count_label = Label.new()
		end_screen_treasure_count_label.name = "TreasureCountLabel"
		end_screen_treasure_count_label.add_theme_font_override("font", BATTLE_FONT)
		end_screen_treasure_count_label.add_theme_font_size_override("font_size", 16)
		end_screen_treasure_count_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.72, 1.0))
		end_screen_treasure_count_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
		end_screen_treasure_count_label.add_theme_constant_override("shadow_offset_x", 2)
		end_screen_treasure_count_label.add_theme_constant_override("shadow_offset_y", 2)
		end_screen_treasure_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		end_screen_treasure_count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		end_screen_treasure_count_label.z_index = 222
		end_screen_treasure_count_label.visible = false
		end_screen_root.add_child(end_screen_treasure_count_label)
	if end_screen_treasure_hint_label == null:
		end_screen_treasure_hint_label = Label.new()
		end_screen_treasure_hint_label.name = "TreasureHintLabel"
		end_screen_treasure_hint_label.add_theme_font_override("font", BATTLE_FONT)
		end_screen_treasure_hint_label.add_theme_font_size_override("font_size", 14)
		end_screen_treasure_hint_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.72, 1.0))
		end_screen_treasure_hint_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
		end_screen_treasure_hint_label.add_theme_constant_override("shadow_offset_x", 2)
		end_screen_treasure_hint_label.add_theme_constant_override("shadow_offset_y", 2)
		end_screen_treasure_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		end_screen_treasure_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		end_screen_treasure_hint_label.z_index = 222
		end_screen_treasure_hint_label.visible = false
		end_screen_root.add_child(end_screen_treasure_hint_label)
	_layout_end_reward_labels()
	_refresh_end_screen_treasure_ui()


func _layout_end_reward_labels() -> void:
	if end_screen_bottom_text_background == null:
		return
	var bg_texture := end_screen_bottom_text_background.texture
	if bg_texture == null:
		return
	var bg_size := bg_texture.get_size() * end_screen_bottom_text_background.scale.abs()
	var top_left := end_screen_bottom_text_background.position - (bg_size * 0.5)
	var viewport_size := get_viewport_rect().size if is_inside_tree() else Vector2(640.0, 1136.0)
	var viewport_center := viewport_size * 0.5
	var treasure_target_position := _end_screen_treasure_target_position()
	var total_treasures := pending_treasures.size()
	var opened_treasure_count := opened_treasures.size()
	var remaining_treasures := maxi(total_treasures - opened_treasure_count, 0)
	var treasure_active := battle_state == BattleState.VICTORY and remaining_treasures > 0 and not end_reward_sequence_in_progress
	var text_left := top_left.x + 24.0
	var text_width := maxf(bg_size.x - 48.0, 280.0)
	if end_screen_summary_label != null:
		end_screen_summary_label.position = Vector2(text_left, top_left.y + 8.0)
		end_screen_summary_label.size = Vector2(text_width, 28.0)
	if end_screen_reward_list_label != null:
		var reward_y := top_left.y + (56.0 if treasure_active else 42.0)
		end_screen_reward_list_label.position = Vector2(text_left, reward_y)
		end_screen_reward_list_label.size = Vector2(text_width, maxf(bg_size.y - (reward_y - top_left.y) - 12.0, 40.0))
	if end_screen_treasure_icon != null:
		end_screen_treasure_icon.position = treasure_target_position
		if end_screen_treasure_icon.texture != null:
			var icon_size := end_screen_treasure_icon.texture.get_size()
			if icon_size.x > 0.0 and icon_size.y > 0.0:
				var target_width := 120.0
				end_screen_treasure_icon.scale = Vector2.ONE * (target_width / icon_size.x)
	if end_screen_treasure_open_button != null:
		end_screen_treasure_open_button.size = Vector2(168.0, 168.0)
		end_screen_treasure_open_button.position = end_screen_treasure_icon.position - (end_screen_treasure_open_button.size * 0.5)
	if end_screen_treasure_count_label != null:
		end_screen_treasure_count_label.position = end_screen_treasure_icon.position + Vector2(18.0, 18.0) - Vector2(30.0, 11.0)
		end_screen_treasure_count_label.size = Vector2(60.0, 22.0)
	if end_screen_treasure_hint_label != null:
		end_screen_treasure_hint_label.position = Vector2(viewport_center.x - 260.0, end_screen_treasure_icon.position.y + 86.0)
		end_screen_treasure_hint_label.size = Vector2(520.0, 24.0)


func _end_screen_treasure_target_position() -> Vector2:
	if end_screen_reward_card != null:
		return end_screen_reward_card.position + Vector2(0.0, 28.0)
	if end_screen_anchor != null:
		return end_screen_anchor.position + Vector2(0.0, 28.0)
	if end_screen_root != null:
		return end_screen_root.to_local(get_viewport_rect().size * 0.5)
	return get_viewport_rect().size * 0.5


func _refresh_end_reward_text(victory: bool) -> void:
	_ensure_end_screen_reward_labels()
	_ensure_end_screen_treasure_controls()
	_layout_end_reward_labels()
	if end_screen_summary_label == null or end_screen_reward_list_label == null:
		return
	if not victory:
		end_screen_summary_label.text = "EXP 0   GOLD 0"
		end_screen_reward_list_label.text = "No rewards earned."
		_refresh_end_screen_treasure_ui()
		return
	var summary_parts: Array[String] = [
		"EXP %d" % end_reward_exp,
		"GOLD %d" % end_reward_gold
	]
	if end_first_clear_bonus:
		summary_parts.append("FIRST CLEAR")
	if end_perfect_clear_this_run:
		summary_parts.append("PERFECT")
	end_screen_summary_label.text = "   ".join(summary_parts)
	var reward_lines: Array[String] = []
	var hidden_treasure_keys: Array[String] = []
	for treasure_entry in pending_treasures:
		if treasure_entry.is_empty() or _is_card_reward_treasure_placeholder(treasure_entry):
			continue
		hidden_treasure_keys.append(_treasure_reward_display_key(treasure_entry))
	for treasure in opened_treasures:
		if treasure.is_empty() or _is_card_reward_treasure_placeholder(treasure):
			continue
		reward_lines.append("TREASURE  %s" % _treasure_display_text(treasure))
	for reward in end_granted_rewards:
		if reward.is_empty():
			continue
		var reward_key: String = _granted_reward_display_key(reward)
		if hidden_treasure_keys.has(reward_key):
			hidden_treasure_keys.erase(reward_key)
			continue
		var reward_label: String = str(reward.get("label", "Reward")).strip_edges()
		if reward_label == "":
			reward_label = "Reward"
		var amount: int = max(int(reward.get("amount", 1)), 1)
		var source: String = str(reward.get("source", "repeatable")).to_upper()
		reward_lines.append("%s  %s x%d" % [source, reward_label, amount])
		if reward_lines.size() >= 6:
			break
	if reward_lines.is_empty():
		var unopened_treasures := maxi(pending_treasures.size() - opened_treasures.size(), 0)
		reward_lines.append("Open the battle treasure chest." if unopened_treasures > 0 else "No item rewards.")
	end_screen_reward_list_label.text = "\n".join(reward_lines)
	_refresh_end_screen_treasure_ui()


func _refresh_end_screen_treasure_ui() -> void:
	if end_screen_root == null:
		return
	var total: int = pending_treasures.size()
	var opened: int = opened_treasures.size()
	var remaining: int = maxi(total - opened, 0)
	var active: bool = battle_state == BattleState.VICTORY and remaining > 0 and not end_reward_sequence_in_progress
	if end_screen_treasure_icon != null:
		end_screen_treasure_icon.visible = active
		end_screen_treasure_icon.texture = _closed_treasure_icon_texture()
	if end_screen_treasure_open_button != null:
		end_screen_treasure_open_button.visible = active and remaining > 0
		end_screen_treasure_open_button.disabled = remaining <= 0 or returning_to_main_menu or treasure_open_in_progress
	if end_screen_treasure_count_label != null:
		end_screen_treasure_count_label.visible = active and remaining > 1
		end_screen_treasure_count_label.text = "x%d" % remaining
	if end_screen_treasure_hint_label != null:
		end_screen_treasure_hint_label.visible = active
		if not active:
			end_screen_treasure_hint_label.text = ""
		else:
			end_screen_treasure_hint_label.text = "Tap the chest to open %d pending treasure%s." % [
				remaining,
				"" if remaining == 1 else "s",
			]


func _ensure_end_screen_reward_sequence() -> Node:
	if end_screen_reward_sequence != null and is_instance_valid(end_screen_reward_sequence):
		return end_screen_reward_sequence
	end_screen_reward_sequence = BATTLE_REWARD_SEQUENCE_SCENE.instantiate()
	end_screen_reward_sequence.name = "BattleRewardSequence"
	if end_screen_reward_sequence is CanvasItem:
		var reveal_item := end_screen_reward_sequence as CanvasItem
		reveal_item.z_as_relative = false
		reveal_item.z_index = 780
	var parent: Node = end_screen_layer if end_screen_layer != null else self
	parent.add_child(end_screen_reward_sequence)
	end_screen_reward_sequence.visible = false
	if end_screen_reward_sequence.has_method("set"):
		end_screen_reward_sequence.set("auto_play", false)
	return end_screen_reward_sequence


func _try_play_end_reward_sequence(show_result_layer: bool = false) -> bool:
	if embedded_preview_mode or battle_state != BattleState.VICTORY or reward_sequence_played or end_reward_sequence_in_progress:
		return false
	var steps := _battle_reward_sequence_steps()
	if steps.is_empty() and not show_result_layer:
		return false
	var reveal := _ensure_end_screen_reward_sequence()
	if reveal == null or not reveal.has_method("play_reward_sequence"):
		return false
	var restore_end_screen_after_sequence := show_result_layer and end_screen_root != null and end_screen_root.visible
	if restore_end_screen_after_sequence:
		end_screen_root.visible = false
	reward_sequence_played = true
	end_reward_sequence_in_progress = true
	_refresh_end_screen_treasure_ui()
	if end_screen_skip_button != null:
		end_screen_skip_button.disabled = true
	reveal.visible = true
	reveal.call("play_reward_sequence", {
		"leader_card": _battle_reward_leader_card(),
		"stage_exp_reward": end_reward_exp,
		"reward_steps": steps,
		"result_text": _battle_reward_sequence_result_text(steps),
		"show_result_layer": show_result_layer,
		"click_to_advance_result": show_result_layer,
	})
	if reveal.has_signal("sequence_finished"):
		await reveal.sequence_finished
	else:
		await get_tree().create_timer(0.25).timeout
	if is_instance_valid(reveal):
		reveal.visible = false
	_mark_pending_treasures_opened_after_reward_sequence()
	end_reward_sequence_in_progress = false
	if restore_end_screen_after_sequence and end_screen_root != null:
		end_screen_root.visible = true
	_refresh_end_reward_text(true)
	if end_screen_skip_button != null:
		end_screen_skip_button.disabled = false
	return true


func _play_victory_reward_sequence_after_end_screen() -> void:
	if not is_inside_tree() or battle_state != BattleState.VICTORY or returning_to_main_menu:
		return
	await get_tree().process_frame
	await _try_play_end_reward_sequence(true)
	if not is_inside_tree() or battle_state != BattleState.VICTORY or returning_to_main_menu:
		return
	await _return_to_main_menu()


func _battle_reward_sequence_result_text(steps: Array[Dictionary]) -> String:
	var lines: Array[String] = ["YOU WON"]
	lines.append("EXP +%d        GOLD +%d" % [end_reward_exp, end_reward_gold])
	if steps.is_empty():
		lines.append("No sealed rewards found.")
	else:
		lines.append("Tap to open %d sealed reward%s." % [
			steps.size(),
			"" if steps.size() == 1 else "s",
		])
	return "\n".join(lines)


func _mark_pending_treasures_opened_after_reward_sequence() -> void:
	if pending_treasures.is_empty():
		return
	var start_index := clampi(opened_treasures.size(), 0, pending_treasures.size())
	for index in range(start_index, pending_treasures.size()):
		opened_treasures.append(pending_treasures[index].duplicate(true))


func _battle_reward_sequence_steps() -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	var card_steps: Array[Dictionary] = []
	var item_steps: Array[Dictionary] = []
	var hidden_treasure_keys: Array[String] = []
	for treasure_entry in pending_treasures:
		if treasure_entry.is_empty() or _is_card_reward_treasure_placeholder(treasure_entry):
			continue
		hidden_treasure_keys.append(_treasure_reward_display_key(treasure_entry))
	if not reward_card_data.is_empty():
		card_steps.append({
			"reveal_kind": "card",
			"card": reward_card_data.duplicate(true),
		})
	for reward_variant: Variant in end_granted_rewards:
		if reward_variant is not Dictionary:
			continue
		var reward := (reward_variant as Dictionary).duplicate(true)
		if str(reward.get("source", "")).strip_edges().to_lower() == "victory_card":
			continue
		var reward_key := _granted_reward_display_key(reward)
		if hidden_treasure_keys.has(reward_key):
			hidden_treasure_keys.erase(reward_key)
			continue
		var grant_kind := str(reward.get("grant_kind", "")).strip_edges().to_lower()
		if grant_kind == "catalog_card" or grant_kind == "random_card":
			var card := _reward_dictionary(reward.get("card", reward.get("reward_card", {})))
			if not card.is_empty():
				card_steps.append({
					"reveal_kind": "card",
					"card": card.duplicate(true),
				})
		else:
			item_steps.append({
				"reveal_kind": "chest",
				"reward": reward,
			})
	for treasure_index in range(opened_treasures.size(), pending_treasures.size()):
		var treasure := pending_treasures[treasure_index].duplicate(true)
		if treasure.is_empty() or _is_card_reward_treasure_placeholder(treasure):
			continue
		item_steps.append({
			"reveal_kind": "chest",
			"reward": _reward_sequence_treasure_entry(treasure),
		})
	steps.append_array(card_steps)
	steps.append_array(item_steps)
	return steps


func _reward_sequence_treasure_entry(entry: Dictionary) -> Dictionary:
	var reward := entry.duplicate(true)
	if not reward.has("label") or str(reward.get("label", "")).strip_edges() == "":
		reward["label"] = _treasure_display_text(entry)
	if not reward.has("amount") and reward.has("value"):
		reward["amount"] = int(reward.get("value", 1))
	elif not reward.has("amount"):
		reward["amount"] = 1
	if not reward.has("source") or str(reward.get("source", "")).strip_edges() == "":
		reward["source"] = "treasure"
	return reward


func _is_card_reward_treasure_placeholder(entry: Dictionary) -> bool:
	var grant_kind := str(entry.get("grant_kind", "")).strip_edges().to_lower()
	return grant_kind == "catalog_card" or grant_kind == "random_card"


func _battle_reward_leader_card() -> Dictionary:
	for card_variant: Variant in party_slot_cards:
		if card_variant is Dictionary and not (card_variant as Dictionary).is_empty():
			return (card_variant as Dictionary).duplicate(true)
	return reward_card_data.duplicate(true) if not reward_card_data.is_empty() else {}


func _reward_dictionary(value: Variant) -> Dictionary:
	return (value as Dictionary).duplicate(true) if value is Dictionary else {}


func _ensure_end_screen_chest_reward_reveal() -> Node:
	if end_screen_chest_reward_reveal != null and is_instance_valid(end_screen_chest_reward_reveal):
		return end_screen_chest_reward_reveal
	end_screen_chest_reward_reveal = CHEST_REWARD_REVEAL_SCENE.instantiate()
	end_screen_chest_reward_reveal.name = "ChestItemRewardReveal"
	if end_screen_chest_reward_reveal is CanvasItem:
		var reveal_item := end_screen_chest_reward_reveal as CanvasItem
		reveal_item.z_as_relative = false
		reveal_item.z_index = 700
	var parent: Node = end_screen_layer if end_screen_layer != null else self
	parent.add_child(end_screen_chest_reward_reveal)
	end_screen_chest_reward_reveal.visible = false
	if end_screen_chest_reward_reveal.has_method("set"):
		end_screen_chest_reward_reveal.set("auto_play", false)
		end_screen_chest_reward_reveal.set("click_to_continue", true)
	return end_screen_chest_reward_reveal


func _play_end_screen_chest_reward_reveal(entry: Dictionary) -> void:
	var reveal := _ensure_end_screen_chest_reward_reveal()
	if reveal == null or not reveal.has_method("play_reward"):
		if end_screen_treasure_icon != null:
			_create_floating_text(
				end_screen_treasure_icon.global_position + Vector2(0.0, -48.0),
				_treasure_display_text(entry),
				Color(1.0, 0.94, 0.62, 1.0),
				18,
				BATTLE_FONT,
				true,
				260.0,
				0.72
			)
		await get_tree().create_timer(0.2).timeout
		return
	reveal.call("play_reward", entry)
	if reveal.has_signal("finished"):
		await reveal.finished


func _on_end_screen_treasure_pressed() -> void:
	if treasure_open_in_progress or end_reward_sequence_in_progress or returning_to_main_menu or battle_state != BattleState.VICTORY:
		return
	var unopened_index: int = opened_treasures.size()
	if unopened_index < 0 or unopened_index >= pending_treasures.size():
		return
	var entry: Dictionary = pending_treasures[unopened_index].duplicate(true)
	treasure_open_in_progress = true
	if end_screen_treasure_open_button != null:
		end_screen_treasure_open_button.disabled = true
	if end_screen_treasure_icon != null:
		var reveal_texture: Texture2D = _battle_treasure_texture_for_entry(entry)
		if reveal_texture != null:
			end_screen_treasure_icon.texture = reveal_texture
			var icon_base_scale: Vector2 = end_screen_treasure_icon.scale
			var pulse_tween: Tween = create_tween()
			pulse_tween.tween_property(end_screen_treasure_icon, "scale", icon_base_scale * 1.1, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			pulse_tween.tween_property(end_screen_treasure_icon, "scale", icon_base_scale, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_play_sound(SOUND_CHEST, -6.0)
	await _play_end_screen_chest_reward_reveal(entry)
	opened_treasures.append(entry)
	_refresh_end_reward_text(true)
	treasure_open_in_progress = false


func _present_stage_treasure_if_needed(stage_index: int) -> void:
	if stage_index < 0 or stage_index >= stage_treasure_entries.size():
		return
	if collected_treasure_stage_indices.has(stage_index):
		return
	var entry: Dictionary = stage_treasure_entries[stage_index]
	if entry.is_empty() or int(entry.get("type", 0)) <= 0:
		return
	_spawn_world_treasure_pickup(entry, stage_index)
	_flash_status("Tap the treasure chest.")
	while world_treasure_pickup_waiting and is_inside_tree():
		if world_treasure_pickup_requested:
			world_treasure_pickup_requested = false
			await _play_treasure_pickup_animation(entry, stage_index)
			break
		await get_tree().process_frame


func _spawn_world_treasure_pickup(entry: Dictionary, stage_index: int) -> void:
	_clear_world_treasure_pickup()
	var pickup_texture: Texture2D = _battle_treasure_texture_for_entry(entry)
	if effects_layer == null or pickup_texture == null:
		pending_treasures.append(entry.duplicate(true))
		collected_treasure_stage_indices[stage_index] = true
		_update_hud()
		_pulse_treasure_hud_icon()
		return
	world_treasure_pickup_waiting = true
	world_treasure_pickup_requested = false
	world_treasure_pickup_stage_index = stage_index
	world_treasure_pickup_entry = entry.duplicate(true)
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = pickup_texture
	sprite.z_as_relative = false
	sprite.z_index = 180
	var texture_size: Vector2 = pickup_texture.get_size()
	var target_width: float = 92.0 if int(entry.get("type", 0)) != 100 else 82.0
	var display_scale: float = 1.0
	if texture_size.x > 0.0:
		display_scale = target_width / texture_size.x
	sprite.scale = Vector2.ONE * display_scale
	world_treasure_pickup_base_position = _current_stage_treasure_spawn_position()
	sprite.position = world_treasure_pickup_base_position
	effects_layer.add_child(sprite)
	world_treasure_pickup_sprite = sprite
	world_treasure_pickup_prompt = Label.new()
	world_treasure_pickup_prompt.text = "TAP"
	world_treasure_pickup_prompt.size = Vector2(120.0, 28.0)
	world_treasure_pickup_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	world_treasure_pickup_prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	world_treasure_pickup_prompt.add_theme_font_override("font", BATTLE_FONT)
	world_treasure_pickup_prompt.add_theme_font_size_override("font_size", 16)
	world_treasure_pickup_prompt.add_theme_color_override("font_color", Color(1.0, 0.95, 0.72, 1.0))
	world_treasure_pickup_prompt.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
	world_treasure_pickup_prompt.add_theme_constant_override("shadow_offset_x", 2)
	world_treasure_pickup_prompt.add_theme_constant_override("shadow_offset_y", 2)
	effects_layer.add_child(world_treasure_pickup_prompt)
	_update_world_treasure_pickup_bob()
	_play_sound(SOUND_CHEST, -6.0)


func _play_treasure_pickup_animation(entry: Dictionary, stage_index: int) -> void:
	world_treasure_pickup_waiting = false
	var sprite: Sprite2D = world_treasure_pickup_sprite
	if world_treasure_pickup_prompt != null and is_instance_valid(world_treasure_pickup_prompt):
		world_treasure_pickup_prompt.queue_free()
	world_treasure_pickup_prompt = null
	pending_treasures.append(entry.duplicate(true))
	collected_treasure_stage_indices[stage_index] = true
	_update_hud()
	if sprite == null or not is_instance_valid(sprite):
		_clear_world_treasure_pickup()
		_pulse_treasure_hud_icon()
		_flash_status("Treasure collected.")
		return
	var start_scale: Vector2 = sprite.scale
	var pickup_tween: Tween = create_tween()
	pickup_tween.tween_property(sprite, "scale", start_scale * 1.12, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pickup_tween.tween_property(sprite, "scale", start_scale, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await pickup_tween.finished
	var travel_tween: Tween = create_tween()
	travel_tween.set_parallel(true)
	travel_tween.tween_property(sprite, "position", _treasure_hud_target_position(), TREASURE_PICKUP_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	travel_tween.tween_property(sprite, "scale", treasure_hud_default_scale, TREASURE_PICKUP_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	travel_tween.tween_property(sprite, "modulate:a", 0.78, TREASURE_PICKUP_DURATION * 0.8)
	await travel_tween.finished
	_clear_world_treasure_pickup()
	_pulse_treasure_hud_icon()
	_flash_status("Treasure collected.")


func _update_world_treasure_pickup_bob() -> void:
	if not world_treasure_pickup_waiting:
		return
	if world_treasure_pickup_sprite == null or not is_instance_valid(world_treasure_pickup_sprite):
		return
	var bob_offset: float = sin(idle_time * 4.4) * 6.0
	world_treasure_pickup_sprite.position = world_treasure_pickup_base_position + Vector2(0.0, bob_offset)
	if world_treasure_pickup_prompt != null and is_instance_valid(world_treasure_pickup_prompt):
		world_treasure_pickup_prompt.position = world_treasure_pickup_base_position + Vector2(-60.0, -88.0 + bob_offset * 0.45)


func _handle_world_treasure_input(event: InputEvent) -> bool:
	if not world_treasure_pickup_waiting:
		return false
	if not _use_direct_mobile_touch() and event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed and not mouse_event.is_echo():
			if _is_world_treasure_point(mouse_event.position):
				world_treasure_pickup_requested = true
				return true
	if event is InputEventScreenTouch:
		var touch_event: InputEventScreenTouch = event as InputEventScreenTouch
		if touch_event.pressed and _is_world_treasure_point(touch_event.position):
			world_treasure_pickup_requested = true
			return true
	return false


func _is_world_treasure_point(point: Vector2) -> bool:
	if world_treasure_pickup_sprite == null or not is_instance_valid(world_treasure_pickup_sprite):
		return false
	if world_treasure_pickup_sprite.texture == null:
		return false
	var size: Vector2 = world_treasure_pickup_sprite.texture.get_size() * world_treasure_pickup_sprite.global_scale.abs()
	var padded_size: Vector2 = size + Vector2(52.0, 40.0)
	return Rect2(
		world_treasure_pickup_sprite.global_position - padded_size * 0.5,
		padded_size
	).has_point(point)


func _current_stage_treasure_spawn_position() -> Vector2:
	if effects_layer != null and has_last_defeated_enemy_position:
		return effects_layer.to_local(last_defeated_enemy_global_position)
	var viewport_center_x := get_viewport_rect().size.x * 0.5
	var chosen_enemy: Sprite2D = null
	var best_distance := INF
	for index in range(mini(enemy_nodes.size(), enemies.size())):
		var enemy_node: Sprite2D = enemy_nodes[index]
		if enemy_node == null:
			continue
		var distance_to_center := absf(enemy_node.global_position.x - viewport_center_x)
		if chosen_enemy == null or distance_to_center < best_distance:
			chosen_enemy = enemy_node
			best_distance = distance_to_center
	if chosen_enemy == null:
		var viewport_size: Vector2 = get_viewport_rect().size
		return Vector2(viewport_size.x * 0.68, viewport_size.y * 0.58)
	if effects_layer != null:
		return effects_layer.to_local(chosen_enemy.global_position)
	return chosen_enemy.global_position


func _clear_world_treasure_pickup() -> void:
	world_treasure_pickup_waiting = false
	world_treasure_pickup_requested = false
	world_treasure_pickup_stage_index = -1
	world_treasure_pickup_entry.clear()
	if world_treasure_pickup_sprite != null and is_instance_valid(world_treasure_pickup_sprite):
		world_treasure_pickup_sprite.queue_free()
	world_treasure_pickup_sprite = null
	if world_treasure_pickup_prompt != null and is_instance_valid(world_treasure_pickup_prompt):
		world_treasure_pickup_prompt.queue_free()
	world_treasure_pickup_prompt = null


func _pulse_treasure_hud_icon() -> void:
	if treasure_hud_icon == null or not treasure_hud_icon.visible:
		return
	treasure_hud_icon.scale = treasure_hud_default_scale * 0.9
	var tween: Tween = create_tween()
	tween.tween_property(treasure_hud_icon, "scale", treasure_hud_default_scale * TREASURE_HUD_PULSE_SCALE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(treasure_hud_icon, "scale", treasure_hud_default_scale, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _treasure_hud_target_position() -> Vector2:
	if treasure_hud_icon != null:
		return treasure_hud_icon.global_position
	if chest_label != null:
		return chest_label.global_position + Vector2(44.0, 10.0)
	var viewport_size: Vector2 = get_viewport_rect().size
	return Vector2(viewport_size.x * 0.18, viewport_size.y * 0.12)


func _closed_treasure_icon_texture() -> Texture2D:
	return _battle_treasure_texture_for_type(1)


func _battle_treasure_texture_for_entry(entry: Dictionary) -> Texture2D:
	return _battle_treasure_texture_for_type(int(entry.get("type", 0)))


func _battle_treasure_texture_for_type(treasure_type: int) -> Texture2D:
	var atlas: Texture2D = load(PUZZLE_ATLAS_PATH) as Texture2D
	if treasure_type == 100:
		if treasure_ticket_texture == null:
			if atlas != null:
				var ticket := AtlasTexture.new()
				ticket.atlas = atlas
				ticket.region = TREASURE_TICKET_REGION
				treasure_ticket_texture = ticket
		return treasure_ticket_texture
	if treasure_box_texture == null and atlas != null:
		var chest := AtlasTexture.new()
		chest.atlas = atlas
		chest.region = TREASURE_BOX_REGION
		treasure_box_texture = chest
	if treasure_box_texture != null:
		return treasure_box_texture
	if treasure_hud_icon != null and treasure_hud_icon.texture != null:
		return treasure_hud_icon.texture
	return null


func _treasure_display_text(entry: Dictionary) -> String:
	var label: String = str(entry.get("label", "Treasure")).strip_edges()
	if label == "":
		label = "Treasure"
	var amount: int = max(int(entry.get("amount", entry.get("value", 1))), 1)
	match int(entry.get("type", 0)):
		1, 2, 4:
			return label
		100:
			return "%s x%d" % [label, amount]
		_:
			return "%s x%d" % [label, amount]


func _treasure_reward_display_key(entry: Dictionary) -> String:
	var grant_kind: String = str(entry.get("grant_kind", "")).strip_edges().to_upper()
	var source: String = str(entry.get("source", "repeatable")).strip_edges().to_upper()
	if grant_kind != "":
		match grant_kind:
			"PROFILE_COUNTER":
				return "%s|%s" % [grant_kind, str(entry.get("profile_key", "")).strip_edges().to_upper()]
			"EQUIPMENT_ITEM":
				return "%s|%d|%s" % [grant_kind, int(entry.get("item_id", entry.get("preview_type_id", 0))), source]
			"CATALOG_CARD":
				return "%s|%d|%s" % [grant_kind, int(entry.get("catalog_id", 0)), source]
			_:
				return "%s|%s" % [grant_kind, source]
	var label: String = str(entry.get("label", "Treasure")).strip_edges().to_upper()
	var amount: int = max(int(entry.get("amount", entry.get("value", 1))), 1)
	return "%s|%d|%s" % [label, amount, source]


func _granted_reward_display_key(reward: Dictionary) -> String:
	var grant_kind: String = str(reward.get("grant_kind", "")).strip_edges().to_upper()
	var source: String = str(reward.get("source", "repeatable")).strip_edges().to_upper()
	if grant_kind != "":
		match grant_kind:
			"PROFILE_COUNTER":
				return "%s|%s" % [grant_kind, str(reward.get("profile_key", "")).strip_edges().to_upper()]
			"EQUIPMENT_ITEM":
				return "%s|%d|%s" % [grant_kind, int(reward.get("item_id", 0)), source]
			"CATALOG_CARD":
				return "%s|%d|%s" % [grant_kind, int(reward.get("catalog_id", 0)), source]
			_:
				return "%s|%s" % [grant_kind, source]
	var label: String = str(reward.get("label", "Reward")).strip_edges().to_upper()
	var amount: int = max(int(reward.get("amount", 1)), 1)
	return "%s|%d|%s" % [label, amount, source]


func _show_art_end_screen(victory: bool) -> void:
	_align_end_screen_root()
	_restore_end_screen_defaults()
	_hide_configurable_end_screen_items()
	end_screen_root.visible = true

	_show_end_item(end_screen_background, true)
	_show_end_item(end_screen_dark_background, true)
	_show_end_item(end_screen_skip_background, true)
	if end_screen_skip_button != null:
		end_screen_skip_button.visible = true
		end_screen_skip_button.disabled = false
	_start_skip_pulse()

	if victory:
		_show_victory_end_screen()
	else:
		_show_defeat_end_screen()


func _show_fallback_end_panel(victory: bool) -> void:
	if end_panel == null or end_label == null:
		return
	end_panel.visible = true
	var result := "VICTORY" if victory else "DEFEAT"
	var lines: PackedStringArray = [
		result,
		"EXP %d" % end_reward_exp,
		"GOLD %d" % end_reward_gold,
	]
	if use_legacy_random_chests and chest_count > 0:
		lines.append("CHESTS %d" % chest_count)
	if not pending_treasures.is_empty():
		lines.append("TREASURES %d" % pending_treasures.size())
	lines.append("")
	lines.append("Press Enter to return")
	end_label.text = "\n".join(lines)


func _align_end_screen_root() -> void:
	if end_screen_root == null or end_screen_anchor == null:
		return
	var viewport_width := get_viewport_rect().size.x
	end_screen_root.position = Vector2(viewport_width * 0.5 - end_screen_anchor.position.x, 0.0)


func _restore_end_screen_defaults() -> void:
	for item in end_screen_defaults.keys():
		if item is CanvasItem:
			_reset_end_screen_item(item)
	if end_screen_card_gleam != null:
		end_screen_card_gleam.stop()
		end_screen_card_gleam.frame = 0


func _hide_configurable_end_screen_items() -> void:
	_show_end_item(end_screen_background, false)
	_show_end_item(end_screen_dark_background, false)
	_show_end_item(end_screen_bottom_text_background, false)
	_show_end_item(end_screen_skip_background, false)
	_show_end_item(end_screen_victory_banner, false)
	_show_end_item(end_screen_defeat_banner, false)
	_show_end_item(end_screen_reward_card, false)
	_show_end_item(end_screen_white_card_effect, false)
	_show_end_item(end_screen_lightning, false)
	_show_end_item(end_screen_reward_burst, false)
	_show_end_item(end_screen_card_sparkles, false)
	_show_end_item(end_screen_treasure_icon, false)
	if end_screen_treasure_open_button != null:
		end_screen_treasure_open_button.visible = false
	if end_screen_treasure_count_label != null:
		end_screen_treasure_count_label.visible = false
	if end_screen_treasure_hint_label != null:
		end_screen_treasure_hint_label.visible = false
	if end_screen_chest_reward_reveal != null and is_instance_valid(end_screen_chest_reward_reveal):
		end_screen_chest_reward_reveal.visible = false
	if end_screen_reward_sequence != null and is_instance_valid(end_screen_reward_sequence):
		end_screen_reward_sequence.visible = false
	if end_screen_card_gleam != null:
		end_screen_card_gleam.visible = false
		end_screen_card_gleam.speed_scale = 0.72


func _show_victory_end_screen() -> void:
	_show_end_item(end_screen_bottom_text_background, true)
	_show_end_item(end_screen_victory_banner, true)
	_show_end_item(end_screen_reward_card, false)
	_show_end_item(end_screen_white_card_effect, false)
	_force_hide_lightning()
	_show_end_item(end_screen_reward_burst, false)
	_show_end_item(end_screen_card_sparkles, false)
	_refresh_end_screen_treasure_ui()


func _has_victory_reward_card() -> bool:
	return not reward_card_data.is_empty() and end_screen_reward_card != null and end_screen_reward_card.texture != null


func _show_defeat_end_screen() -> void:
	if end_screen_defeat_banner != null and end_screen_victory_banner != null:
		end_screen_defeat_banner.position = Vector2(end_screen_defeat_banner.position.x, end_screen_victory_banner.position.y)
	_show_end_item(end_screen_defeat_banner, true)


func _play_victory_card_reveal_sequence() -> void:
	var tween := create_tween()
	if end_screen_white_card_effect != null:
		tween.tween_property(end_screen_white_card_effect, "scale", end_screen_defaults[end_screen_white_card_effect]["scale"], 0.82).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if end_screen_lightning != null:
		_show_end_item(end_screen_lightning, true)
		end_screen_lightning.modulate = Color(1.0, 1.0, 1.0, 0.0)
		tween.parallel().tween_property(end_screen_lightning, "modulate:a", 1.0, 0.18)
		tween.tween_property(end_screen_lightning, "modulate:a", 0.0, 0.28)
	await tween.finished
	_force_hide_lightning()
	await get_tree().create_timer(0.18).timeout

	_show_end_item(end_screen_reward_card, true)
	if end_screen_reward_card != null:
		_force_hide_lightning()
		end_screen_reward_card.modulate = Color(1.0, 1.0, 1.0, 0.0)
		end_screen_reward_card.scale *= 1.12

	var reveal_tween := create_tween()
	reveal_tween.set_parallel(true)
	if end_screen_reward_card != null:
		reveal_tween.tween_property(end_screen_reward_card, "modulate:a", 1.0, 0.36)
		reveal_tween.tween_property(end_screen_reward_card, "scale", end_screen_defaults[end_screen_reward_card]["scale"], 0.46).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if end_screen_white_card_effect != null:
		reveal_tween.tween_property(end_screen_white_card_effect, "modulate:a", 0.0, 0.36)
	if end_screen_reward_burst != null:
		reveal_tween.tween_property(end_screen_reward_burst, "modulate:a", 0.75, 0.34)
	if end_screen_card_sparkles != null:
		reveal_tween.tween_property(end_screen_card_sparkles, "modulate:a", 1.0, 0.48)
	await reveal_tween.finished
	await get_tree().create_timer(0.24).timeout

	_show_end_item(end_screen_victory_banner, true)
	if end_screen_victory_banner != null:
		var original_position: Vector2 = end_screen_defaults[end_screen_victory_banner]["position"]
		end_screen_victory_banner.position = original_position + Vector2(0, -84)
		end_screen_victory_banner.modulate = Color(1.0, 1.0, 1.0, 0.0)
		var banner_tween := create_tween()
		banner_tween.set_parallel(true)
		banner_tween.tween_property(end_screen_victory_banner, "position", original_position, 0.46).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		banner_tween.tween_property(end_screen_victory_banner, "modulate:a", 1.0, 0.28)

	if end_screen_card_gleam != null:
		end_screen_card_gleam.visible = true
		_fit_card_gleam_to_current_frame()
		if end_screen_card_gleam.sprite_frames != null and end_screen_card_gleam.sprite_frames.has_animation("default"):
			end_screen_card_gleam.sprite_frames.set_animation_loop("default", false)
		end_screen_card_gleam.frame = 0
		_fit_card_gleam_to_current_frame()
		end_screen_card_gleam.play("default")
	_layout_end_reward_labels()
	_refresh_end_screen_treasure_ui()


func _show_end_item(item: CanvasItem, visible: bool) -> void:
	if item == null:
		return
	item.visible = visible


func _force_hide_lightning() -> void:
	if end_screen_lightning == null:
		return
	end_screen_lightning.visible = false
	end_screen_lightning.modulate = Color(1.0, 1.0, 1.0, 0.0)


func _hide_card_gleam() -> void:
	if end_screen_card_gleam == null:
		return
	end_screen_card_gleam.stop()
	end_screen_card_gleam.visible = false


func _fit_card_gleam_to_current_frame() -> void:
	if end_screen_card_gleam == null or end_screen_reward_card == null or end_screen_reward_card.texture == null:
		return
	if end_screen_card_gleam.sprite_frames == null:
		return
	var animation := end_screen_card_gleam.animation
	if animation == &"" or not end_screen_card_gleam.sprite_frames.has_animation(animation):
		animation = &"default"
	if not end_screen_card_gleam.sprite_frames.has_animation(animation):
		return

	var frame_count := end_screen_card_gleam.sprite_frames.get_frame_count(animation)
	if frame_count <= 0:
		return
	var frame_index := clampi(end_screen_card_gleam.frame, 0, frame_count - 1)
	var frame_texture := end_screen_card_gleam.sprite_frames.get_frame_texture(animation, frame_index)
	if frame_texture == null:
		return

	var card_size := end_screen_reward_card.texture.get_size()
	var frame_size := frame_texture.get_size()
	if card_size.x <= 0.0 or card_size.y <= 0.0 or frame_size.x <= 0.0 or frame_size.y <= 0.0:
		return
	end_screen_card_gleam.position = Vector2.ZERO
	end_screen_card_gleam.scale = Vector2(card_size.x / frame_size.x, card_size.y / frame_size.y)


func _start_skip_pulse() -> void:
	if end_screen_skip_visual == null:
		return
	if end_screen_skip_pulse_tween != null and end_screen_skip_pulse_tween.is_valid():
		end_screen_skip_pulse_tween.kill()
	_reset_end_screen_item(end_screen_skip_visual)
	var base_scale := end_screen_skip_visual.scale
	end_screen_skip_pulse_tween = create_tween()
	end_screen_skip_pulse_tween.set_loops()
	end_screen_skip_pulse_tween.tween_property(end_screen_skip_visual, "scale", base_scale * 1.5, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	end_screen_skip_pulse_tween.tween_property(end_screen_skip_visual, "scale", base_scale, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _on_end_screen_skip_pressed() -> void:
	_return_to_main_menu()


func _is_end_screen_skip_point(point: Vector2) -> bool:
	if end_screen_skip_button != null:
		return Rect2(end_screen_skip_button.global_position, end_screen_skip_button.size).has_point(point)

	if end_screen_skip_background == null or end_screen_skip_background.texture == null:
		return false
	var texture_size := end_screen_skip_background.texture.get_size()
	var size := Vector2(
		texture_size.x * absf(end_screen_skip_background.global_scale.x),
		texture_size.y * absf(end_screen_skip_background.global_scale.y)
	)
	return Rect2(end_screen_skip_background.global_position - size * 0.5, size).has_point(point)


func _set_runtime_hud_visible(visible: bool) -> void:
	if hud_layer == null:
		return
	for child in hud_layer.get_children():
		if child is CanvasItem:
			(child as CanvasItem).visible = visible
	if not visible and treasure_hud_icon != null:
		treasure_hud_icon.visible = false


func _return_to_main_menu() -> void:
	if returning_to_main_menu:
		return
	if end_reward_sequence_in_progress:
		return
	var reward_sequence_shown := await _try_play_end_reward_sequence(true)
	if reward_sequence_shown:
		return
	returning_to_main_menu = true
	_debug_close_combat_debug_panel()
	_debug_reset_combat_speed()
	if end_screen_skip_button != null:
		end_screen_skip_button.disabled = true
	if end_screen_skip_pulse_tween != null and end_screen_skip_pulse_tween.is_valid():
		end_screen_skip_pulse_tween.kill()
	if embedded_preview_mode:
		embedded_preview_finished.emit(battle_state == BattleState.VICTORY)
		return
	if not end_rewards_applied:
		_apply_end_rewards_if_needed(battle_state == BattleState.VICTORY)
	_queue_guild_return_context_if_needed(battle_state == BattleState.VICTORY)
	_queue_menu_return_context_if_needed(battle_state == BattleState.VICTORY)
	var next_scene_path := _default_return_scene_path()
	if not return_scene_path.is_empty() and ResourceLoader.exists(return_scene_path):
		next_scene_path = return_scene_path
	var state := _game_state()
	if state != null and state.has_method("has_pending_story_boss_roulette_spin") and bool(state.call("has_pending_story_boss_roulette_spin")) and ResourceLoader.exists(ROULETTE_SCENE_PATH):
		next_scene_path = ROULETTE_SCENE_PATH
	get_tree().change_scene_to_file(next_scene_path)


func _default_return_scene_path() -> String:
	if ResourceLoader.exists(MAIN_MENU_IDA_SCENE_PATH):
		return MAIN_MENU_IDA_SCENE_PATH
	return MAIN_MENU_SCENE_PATH


func _configure_party_health_fill() -> void:
	if party_health_fill == null or party_health_fill.texture == null:
		return

	var x_dir := Vector2.RIGHT.rotated(party_health_fill.rotation)
	var y_dir := Vector2.DOWN.rotated(party_health_fill.rotation)
	var texture_size := party_health_fill.texture.get_size()
	if absf(y_dir.x) > absf(x_dir.x):
		party_health_fill_axis = "y"
		party_health_fill_axis_dir = y_dir.normalized()
		party_health_fill_axis_size = texture_size.y * absf(party_health_fill_scale.y)
	else:
		party_health_fill_axis = "x"
		party_health_fill_axis_dir = x_dir.normalized()
		party_health_fill_axis_size = texture_size.x * absf(party_health_fill_scale.x)


func _update_party_health_bar(animated: bool = true) -> void:
	var ratio: float = float(party_health) / float(max(party_max_health, 1))
	var clamped_ratio := maxf(ratio, 0.01)
	var target_scale := party_health_fill_scale
	if party_health_fill_axis == "y":
		target_scale.y = party_health_fill_scale.y * clamped_ratio
	else:
		target_scale.x = party_health_fill_scale.x * clamped_ratio

	var lost_length := party_health_fill_axis_size * (1.0 - clamped_ratio)
	var horizontal_sign := 1.0 if party_health_fill_axis_dir.x >= 0.0 else -1.0
	var axis_shift := -party_health_fill_axis_dir * horizontal_sign * (lost_length * 0.5)
	var target_position := party_health_fill_position + axis_shift
	if not animated:
		party_health_fill.scale = target_scale
		party_health_fill.position = target_position
		return

	if party_health_fill_tween != null and party_health_fill_tween.is_valid():
		party_health_fill_tween.kill()
	party_health_fill_tween = create_tween()
	party_health_fill_tween.set_trans(Tween.TRANS_CUBIC)
	party_health_fill_tween.set_ease(Tween.EASE_OUT)
	party_health_fill_tween.tween_property(party_health_fill, "scale", target_scale, 0.2)
	party_health_fill_tween.parallel().tween_property(party_health_fill, "position", target_position, 0.2)


func _update_hud() -> void:
	if pvp_duel_enabled:
		stage_label.position = Vector2(18, 30)
		stage_label.size = Vector2(260, 32)
		stage_label.add_theme_font_size_override("font_size", 26)
		stage_label.text = "RIVAL TURN" if pvp_duel_turn_owner == "rival" else "YOUR TURN"
		if pvp_duel_turn_banner != null:
			pvp_duel_turn_banner.text = stage_label.text
			pvp_duel_turn_banner.position = Vector2(190, 92)
			pvp_duel_turn_banner.size = Vector2(260, 42)
			pvp_duel_turn_banner.visible = not embedded_preview_board_only
			var turn_color := Color(1.0, 0.66, 0.24) if pvp_duel_turn_owner == "rival" else Color(0.52, 0.94, 1.0)
			pvp_duel_turn_banner.add_theme_color_override("font_color", turn_color)
		if pvp_duel_action_label != null:
			pvp_duel_action_label.position = Vector2(18, 92)
			pvp_duel_action_label.size = Vector2(168, 36)
			pvp_duel_action_label.visible = not embedded_preview_board_only
			pvp_duel_action_label.text = pvp_duel_action_summary if pvp_duel_action_summary != "" else stage_label.text
	else:
		stage_label.position = Vector2(18, 30)
		stage_label.size = Vector2(460, 32)
		stage_label.add_theme_font_size_override("font_size", 26)
		stage_label.text = "Stage %d/%d%s" % [current_stage_index + 1, battle_stages.size(), _current_stage_test_hint_text()]
		if pvp_duel_turn_banner != null:
			pvp_duel_turn_banner.visible = false
		if pvp_duel_action_label != null:
			pvp_duel_action_label.visible = false
	link_label.text = ""
	link_label.visible = false
	if pvp_duel_enabled:
		party_health_label.position = Vector2(388, 34)
		party_health_label.size = Vector2(190, 44)
		party_health_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		party_health_label.add_theme_font_size_override("font_size", 15)
		party_health_label.text = "YOU %d/%d\nRIVAL TEAM %d/%d" % [party_health, party_max_health, pvp_duel_rival_health, pvp_duel_rival_max_health]
	else:
		party_health_label.position = Vector2(360, 32)
		party_health_label.size = Vector2(260, 24)
		party_health_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		party_health_label.add_theme_font_size_override("font_size", 19)
		party_health_label.text = "Party HP %d / %d" % [party_health, party_max_health]
	chest_label.text = ""
	chest_label.visible = false
	var treasure_count := pending_treasures.size()
	var show_pending_treasures := treasure_count > 0
	if show_pending_treasures:
		chest_label.text = "Treasure x%d" % treasure_count
		chest_label.visible = true
	elif use_legacy_random_chests and chest_count > 0:
		chest_label.text = "Chest x%d" % chest_count
		chest_label.visible = true
	if treasure_hud_icon != null:
		if show_pending_treasures or (use_legacy_random_chests and chest_count > 0):
			if not treasure_hud_icon.visible:
				treasure_hud_icon.scale = treasure_hud_default_scale
			treasure_hud_icon.visible = true
		else:
			treasure_hud_icon.visible = false
			treasure_hud_icon.scale = treasure_hud_default_scale

	_update_party_health_bar()

	for index in enemy_fill_nodes.size():
		if index >= enemies.size():
			if index < enemy_timer_labels.size():
				enemy_timer_labels[index].text = ""
				enemy_timer_labels[index].visible = false
			if index < enemy_name_labels.size():
				enemy_name_labels[index].text = ""
				enemy_name_labels[index].visible = false
			if index < enemy_target_labels.size():
				enemy_target_labels[index].visible = false
			continue
		var enemy := enemies[index]
		var hp_ratio: float = float(enemy["health"]) / float(enemy["max_health"])
		_update_enemy_health_bar(index, hp_ratio)
		var enemy_alive := _safe_bool(enemy.get("alive", false))
		var lane_visible := (enemy_alive or pvp_duel_enabled) and (enemies_root == null or enemies_root.visible) and not embedded_preview_board_only
		if index < enemy_timer_labels.size():
			enemy_timer_labels[index].text = str(maxi(int(enemy.get("timer", 0)), 0))
			enemy_timer_labels[index].visible = lane_visible and not pvp_duel_enabled
		if index < enemy_name_labels.size():
			if pvp_duel_enabled:
				enemy_name_labels[index].add_theme_font_size_override("font_size", 13)
				enemy_name_labels[index].text = _pvp_duel_enemy_status_text(index, enemy)
				enemy_name_labels[index].add_theme_color_override("font_color", Color(1.0, 0.82, 0.48, 1.0) if enemy_alive else Color(0.72, 0.68, 0.62, 1.0))
			else:
				enemy_name_labels[index].add_theme_font_size_override("font_size", 15)
				enemy_name_labels[index].text = "%d/%d hp" % [int(enemy["health"]), int(enemy["max_health"])]
			enemy_name_labels[index].visible = lane_visible
		if index < enemy_target_labels.size():
			enemy_target_labels[index].text = "FOCUS" if pvp_duel_enabled else "TARGET"
			enemy_target_labels[index].visible = targeted_enemy_index == index and lane_visible and enemy_alive

	_update_party_damage_preview_labels()
	_refresh_party_skill_ready_badges()
	_update_worldboss_raid_runtime_label()
	if embedded_preview_mode and embedded_preview_layout_mode == "mission_forge_desktop" and embedded_preview_board_only:
		stage_label.visible = false
		status_label.visible = false
		link_label.visible = false
		if worldboss_raid_runtime_label != null:
			worldboss_raid_runtime_label.visible = false
		party_health_label.visible = false
		chest_label.visible = false
	_refresh_battle_item_tray()
	_refresh_board_input_lock_dimmer()


func _update_party_damage_preview_labels() -> void:
	for slot_index in party_member_labels.size():
		var label := party_member_labels[slot_index]
		if label == null:
			continue
		label.text = ""
		label.visible = false
		label.position = _party_damage_preview_label_position(slot_index)
		label.size = PARTY_DAMAGE_PREVIEW_LABEL_SIZE
		label.z_index = COMBAT_TEXT_PARTY_Z_INDEX

	if selected_path.size() < MIN_LINK_LENGTH or battle_state != BattleState.PLAYER_INPUT:
		return
	if not _path_is_valid(selected_path):
		return
	var outcome := _build_initial_link_outcome(selected_path)
	var color_counts: Dictionary = outcome.get("color_counts", {})
	var damage_multiplier := float(outcome.get("damage_multiplier", 1.0))
	var gimmick_combo_bonus := maxi(int(outcome.get("gimmick_combo_bonus", 0)), 0)
	var target_index := _current_target_enemy()
	var target_enemy := enemies[target_index] as Dictionary if target_index >= 0 and target_index < enemies.size() else {}

	for slot_index in party_slot_cards.size():
		if slot_index >= party_member_labels.size():
			continue
		var card_variant = party_slot_cards[slot_index]
		if card_variant is not Dictionary:
			continue
		var card := card_variant as Dictionary
		var matched_colors := _matched_colors_for_card(card, color_counts)
		if matched_colors.is_empty():
			continue
		var feedback_color := _feedback_color_for_card(card, matched_colors, color_counts, target_enemy)
		var amount := maxi(_safe_int(color_counts.get(feedback_color, 0), 0), 1)
		var combo_count := maxi(amount - MIN_LINK_LENGTH, 0) + gimmick_combo_bonus
		var base_damage := _card_attack_for_matched_colors(card, matched_colors)
		if base_damage <= 0:
			base_damage = int(DEFAULT_BASE_DAMAGE.get(feedback_color, DEFAULT_BASE_DAMAGE[TILE_RED]))
		var weakness_hit := not target_enemy.is_empty() and _is_color_effective_against_enemy(feedback_color, target_enemy)
		var damage := _calculate_party_match_damage(base_damage, amount, combo_count, damage_multiplier, weakness_hit)
		if damage <= 0:
			continue
		var label := party_member_labels[slot_index]
		if label == null:
			continue
		label.text = str(damage)
		label.visible = true
		label.add_theme_color_override("font_color", _preview_damage_label_color(feedback_color, weakness_hit))
		label.set_meta("predicted_damage", damage)
		label.set_meta("predicted_color", feedback_color)


func _preview_damage_label_color(color_name: String, weakness_hit: bool) -> Color:
	if weakness_hit:
		return Color(1.0, 0.74, 0.36, 1.0)
	match color_name:
		TILE_RED:
			return Color(1.0, 0.58, 0.48, 1.0)
		TILE_BLUE:
			return Color(0.58, 0.82, 1.0, 1.0)
		TILE_GREEN:
			return Color(0.56, 1.0, 0.68, 1.0)
		TILE_YELLOW:
			return Color(1.0, 0.92, 0.45, 1.0)
		_:
			return Color(1.0, 0.94, 0.52, 1.0)


func _party_damage_preview_label_position(slot_index: int) -> Vector2:
	if slot_index < 0 or slot_index >= party_slot_nodes.size():
		return Vector2(24.0, 640.0)
	var party_node := party_slot_nodes[slot_index]
	if party_node == null:
		return Vector2(24.0, 640.0)
	var rect := _sprite_visual_rect(party_node)
	var label_x := rect.position.x + rect.size.x * 0.5 - PARTY_DAMAGE_PREVIEW_LABEL_SIZE.x * 0.5
	var label_y := rect.position.y + rect.size.y + PARTY_DAMAGE_PREVIEW_LABEL_MARGIN
	var viewport_size := get_viewport_rect().size if is_inside_tree() else Vector2(640.0, 1136.0)
	label_x = clampf(label_x, 4.0, maxf(4.0, viewport_size.x - PARTY_DAMAGE_PREVIEW_LABEL_SIZE.x - 4.0))
	label_y = clampf(label_y, 4.0, maxf(4.0, viewport_size.y - PARTY_DAMAGE_PREVIEW_LABEL_SIZE.y - 4.0))
	return Vector2(label_x, label_y)


func _path_center(slots: Array) -> Vector2:
	var total := Vector2.ZERO
	for slot_index in slots:
		total += board_slots[slot_index]
	return total / max(slots.size(), 1)


func _sprite_half_extents(sprite: Sprite2D) -> Vector2:
	if sprite == null or sprite.texture == null:
		return Vector2.ZERO
	var source := _texture_sheet_source(sprite.texture)
	var region: Rect2 = source.get("region", Rect2())
	var size := region.size if region.size != Vector2.ZERO else sprite.texture.get_size()
	var x_vector := Vector2.RIGHT.rotated(sprite.global_rotation) * size.x * absf(sprite.global_scale.x)
	var y_vector := Vector2.DOWN.rotated(sprite.global_rotation) * size.y * absf(sprite.global_scale.y)
	return Vector2((absf(x_vector.x) + absf(y_vector.x)) * 0.5, (absf(x_vector.y) + absf(y_vector.y)) * 0.5)


func _configure_enemy_fill(fill: Sprite2D) -> void:
	if fill == null or fill.texture == null:
		enemy_fill_axes.append("x")
		enemy_fill_axis_dirs.append(Vector2.RIGHT)
		enemy_fill_axis_sizes.append(0.0)
		return

	var x_dir := Vector2.RIGHT.rotated(fill.rotation)
	var y_dir := Vector2.DOWN.rotated(fill.rotation)
	var texture_size := fill.texture.get_size()
	if absf(y_dir.x) > absf(x_dir.x):
		enemy_fill_axes.append("y")
		enemy_fill_axis_dirs.append(y_dir.normalized())
		enemy_fill_axis_sizes.append(texture_size.y * absf(fill.scale.y))
	else:
		enemy_fill_axes.append("x")
		enemy_fill_axis_dirs.append(x_dir.normalized())
		enemy_fill_axis_sizes.append(texture_size.x * absf(fill.scale.x))


func _update_enemy_health_bar(index: int, ratio: float) -> void:
	if index < 0 or index >= enemy_fill_nodes.size():
		return
	var fill := enemy_fill_nodes[index]
	if fill == null:
		return

	var clamped_ratio := clampf(ratio, 0.0, 1.0)
	var visible_ratio := maxf(clamped_ratio, 0.01) if clamped_ratio > 0.0 else 0.0
	var target_scale := enemy_fill_scales[index]
	if enemy_fill_axes[index] == "y":
		target_scale.y = enemy_fill_scales[index].y * visible_ratio
	else:
		target_scale.x = enemy_fill_scales[index].x * visible_ratio

	var lost_length := enemy_fill_axis_sizes[index] * (1.0 - visible_ratio)
	var axis_dir := enemy_fill_axis_dirs[index]
	var horizontal_sign := 1.0 if axis_dir.x >= 0.0 else -1.0
	var axis_shift := -axis_dir * horizontal_sign * (lost_length * 0.5)
	fill.scale = target_scale
	fill.position = enemy_fill_positions[index] + axis_shift


func _combat_number_text_is_supported(text: String) -> bool:
	var stripped := text.strip_edges()
	if stripped == "":
		return false
	var start_index := 0
	var first_char := stripped.substr(0, 1)
	if first_char == "+" or first_char == "-":
		start_index = 1
	if start_index >= stripped.length():
		return false
	for index in range(start_index, stripped.length()):
		var code := stripped.unicode_at(index)
		if code < 48 or code > 57:
			return false
	return true


func _combat_number_frame_defs() -> Dictionary:
	if not combat_number_frame_defs_cache.is_empty():
		return combat_number_frame_defs_cache
	if not FileAccess.file_exists(COMBAT_NUMBER_FRAME_JSON_PATH):
		return {}
	var file := FileAccess.open(COMBAT_NUMBER_FRAME_JSON_PATH, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is not Dictionary:
		return {}
	var sprites_variant: Variant = (parsed as Dictionary).get("sprites", [])
	if sprites_variant is not Array:
		return {}
	for sprite_variant in sprites_variant:
		if sprite_variant is not Dictionary:
			continue
		var sprite := sprite_variant as Dictionary
		var sprite_name := str(sprite.get("sprite_name", "")).strip_edges()
		if sprite_name.begins_with(COMBAT_NUMBER_FRAME_PREFIX):
			combat_number_frame_defs_cache[sprite_name] = sprite.duplicate(true)
	return combat_number_frame_defs_cache


func _combat_number_frame_name_for_character(character: String) -> String:
	match character:
		"+":
			return COMBAT_NUMBER_FRAME_PREFIX + "plus.png"
		"-":
			return COMBAT_NUMBER_FRAME_PREFIX + "minus.png"
		"/":
			return COMBAT_NUMBER_FRAME_PREFIX + "divide.png"
		_:
			return COMBAT_NUMBER_FRAME_PREFIX + character + ".png"


func _combat_number_texture(frame_name: String) -> Texture2D:
	var clean_name := frame_name.strip_edges()
	if combat_number_texture_cache.has(clean_name):
		return combat_number_texture_cache[clean_name] as Texture2D
	var frame_data := _combat_number_frame_defs().get(clean_name, {}) as Dictionary
	if frame_data.is_empty() or not ResourceLoader.exists(COMBAT_NUMBER_ATLAS_PATH):
		return null
	var atlas_texture := load(COMBAT_NUMBER_ATLAS_PATH) as Texture2D
	if atlas_texture == null:
		return null
	var atlas_image := atlas_texture.get_image()
	if atlas_image == null:
		return null
	var rect := frame_data.get("rect", {}) as Dictionary
	var frame_w := maxi(int(rect.get("w", 0)), 1)
	var frame_h := maxi(int(rect.get("h", 0)), 1)
	var rotated := _safe_bool(frame_data.get("rotated", false))
	var source_rect := Rect2i(
		int(rect.get("x", 0)),
		int(rect.get("y", 0)),
		frame_h if rotated else frame_w,
		frame_w if rotated else frame_h
	)
	var cropped := atlas_image.get_region(source_rect)
	if rotated:
		cropped.rotate_90(COUNTERCLOCKWISE)
	var original_size := frame_data.get("original_size", {}) as Dictionary
	var source_color_rect := frame_data.get("source_color_rect", {}) as Dictionary
	var output_w := maxi(int(original_size.get("w", cropped.get_width())), cropped.get_width())
	var output_h := maxi(int(original_size.get("h", cropped.get_height())), cropped.get_height())
	if output_w != cropped.get_width() or output_h != cropped.get_height():
		var padded := Image.create_empty(output_w, output_h, false, Image.FORMAT_RGBA8)
		padded.fill(Color(0.0, 0.0, 0.0, 0.0))
		padded.blit_rect(
			cropped,
			Rect2i(0, 0, cropped.get_width(), cropped.get_height()),
			Vector2i(int(source_color_rect.get("x", 0)), int(source_color_rect.get("y", 0)))
		)
		cropped = padded
	var texture := ImageTexture.create_from_image(cropped)
	combat_number_texture_cache[clean_name] = texture
	return texture


func _build_combat_number_popup(text: String, color: Color, font_size: int = 44) -> Node2D:
	var stripped := text.strip_edges()
	if not _combat_number_text_is_supported(stripped):
		return null
	var glyphs: Array[Dictionary] = []
	var total_width := 0.0
	var max_height := 0.0
	for index in range(stripped.length()):
		var character := stripped.substr(index, 1)
		var frame_name := _combat_number_frame_name_for_character(character)
		var texture := _combat_number_texture(frame_name)
		if texture == null:
			return null
		var size := texture.get_size()
		glyphs.append({
			"texture": texture,
			"size": size,
			"sign": character == "+" or character == "-",
		})
		total_width += size.x
		max_height = maxf(max_height, size.y)
		if index < stripped.length() - 1:
			total_width += COMBAT_NUMBER_SIGN_SPACING if character == "+" or character == "-" else COMBAT_NUMBER_DIGIT_SPACING
	if glyphs.is_empty():
		return null

	var popup := Node2D.new()
	popup.name = "CombatNumberPopup"
	popup.modulate = color
	var cursor_x := 0.0
	for glyph_variant in glyphs:
		var glyph := glyph_variant as Dictionary
		var sprite := Sprite2D.new()
		sprite.centered = false
		sprite.texture = glyph.get("texture") as Texture2D
		var size: Vector2 = glyph.get("size", Vector2.ZERO)
		sprite.position = Vector2(cursor_x, (max_height - size.y) * 0.5)
		popup.add_child(sprite)
		cursor_x += size.x
		cursor_x += COMBAT_NUMBER_SIGN_SPACING if _safe_bool(glyph.get("sign", false)) else COMBAT_NUMBER_DIGIT_SPACING
	var scale_factor := clampf(float(maxi(font_size, 1)) / COMBAT_NUMBER_DEFAULT_HEIGHT, 0.28, 1.25)
	popup.scale = Vector2.ONE * scale_factor
	popup.set_meta("combat_number_size", Vector2(total_width, max_height) * scale_factor)
	return popup


func _create_combat_number_popup(world_position: Vector2, text: String, color: Color, font_size: int = 44, centered: bool = true, width: float = 0.0, duration: float = COMBAT_NUMBER_DEFAULT_DURATION, lane: String = "") -> bool:
	if effects_layer == null:
		return false
	var popup := _build_combat_number_popup(text, color, font_size)
	if popup == null:
		return false
	var resolved_lane := _combat_text_lane_for_position(world_position, lane)
	var popup_size: Vector2 = popup.get_meta("combat_number_size", Vector2.ZERO)
	var start_position := world_position
	if centered:
		var resolved_width := width if width > 0.0 else popup_size.x
		start_position -= Vector2(resolved_width * 0.5, popup_size.y * 0.5)
		if width > 0.0:
			start_position.x += maxf(resolved_width - popup_size.x, 0.0) * 0.5
	popup.position = start_position
	popup.z_index = _combat_text_z_index(resolved_lane)
	popup.set_meta("combat_text_lane", resolved_lane)
	effects_layer.add_child(popup)

	var tween := create_tween()
	tween.tween_property(popup, "position", start_position + Vector2(0.0, -COMBAT_NUMBER_FLOAT_DISTANCE), COMBAT_NUMBER_RISE_DURATION).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(popup, "modulate:a", 0.0, maxf(duration - COMBAT_NUMBER_RISE_DURATION, 0.2))
	tween.finished.connect(func() -> void:
		if is_instance_valid(popup):
			popup.queue_free()
	)
	return true


func _create_enemy_damage_number(target_node: Node2D, damage: int, color: Color, duration: float = COMBAT_NUMBER_DEFAULT_DURATION) -> void:
	if target_node == null:
		return
	var amount := maxi(abs(damage), 0)
	var offset := COMBAT_NUMBER_ENEMY_LARGE_OFFSET if amount > 999 else COMBAT_NUMBER_ENEMY_SMALL_OFFSET
	var display_color := color
	display_color.a = maxf(display_color.a, 0.96)
	if not _create_combat_number_popup(target_node.global_position + offset, "-%d" % amount, display_color, 44, true, 0.0, duration, "enemy"):
		_create_floating_text(target_node.global_position + offset, "-%d" % amount, display_color, 44, BATTLE_FONT, true, 170.0, duration, "enemy")


func _create_floating_text(world_position: Vector2, text: String, color: Color, font_size: int = 22, font: Font = null, centered: bool = false, width: float = 0.0, duration: float = 0.55, lane: String = "") -> void:
	var resolved_lane := _combat_text_lane_for_position(world_position, lane)
	if _combat_number_text_is_supported(text) and _create_combat_number_popup(world_position, text, color, font_size, centered, width, duration, resolved_lane):
		return
	if effects_layer == null:
		return
	var label := Label.new()
	label.text = text
	label.position = world_position
	if centered:
		var resolved_width := width if width > 0.0 else 120.0
		label.size = Vector2(resolved_width, float(font_size) + 18.0)
		label.position = world_position - Vector2(resolved_width * 0.5, label.size.y * 0.5)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	if font != null:
		label.add_theme_font_override("font", font)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.z_index = _combat_text_z_index(resolved_lane)
	label.set_meta("combat_text_lane", resolved_lane)
	effects_layer.add_child(label)

	var tween := create_tween()
	tween.parallel().tween_property(label, "position", world_position + Vector2(0, -34), duration)
	tween.parallel().tween_property(label, "modulate:a", 0.0, duration)
	tween.finished.connect(func() -> void:
		label.queue_free()
	)


func _play_opening_intro_quote() -> void:
	if enemies.is_empty():
		return
	if rng.randf() > OPENING_INTRO_QUOTE_CHANCE:
		return

	var chosen_index := _stage_quote_enemy_index(false, true)
	if chosen_index < 0 or chosen_index >= enemies.size():
		return

	var chosen_enemy := enemies[chosen_index] as Dictionary
	var speaker := String(chosen_enemy.get("name", "Enemy"))
	var quote := _random_enemy_intro_quote(chosen_enemy)
	if quote == "":
		return

	await _show_intro_quote_label(chosen_index, "%s: %s" % [speaker, quote])


func _show_intro_quote_label(enemy_index: int, text: String) -> void:
	if hud_layer == null:
		_flash_status(text)
		await get_tree().create_timer(OPENING_INTRO_QUOTE_DURATION).timeout
		return

	var viewport_size := get_viewport_rect().size
	var available_width := maxf(viewport_size.x - OPENING_INTRO_QUOTE_VIEWPORT_MARGIN * 2.0, OPENING_INTRO_QUOTE_MIN_WIDTH)
	var quote_width := minf(OPENING_INTRO_QUOTE_MAX_WIDTH, available_width)
	var text_size := BATTLE_FONT.get_multiline_string_size(
		text,
		HORIZONTAL_ALIGNMENT_CENTER,
		quote_width,
		18
	)
	var quote_height := maxf(72.0, text_size.y + 20.0)
	var quote_size := Vector2(
		quote_width,
		minf(quote_height, maxf(viewport_size.y - OPENING_INTRO_QUOTE_VIEWPORT_MARGIN * 2.0, 72.0))
	)
	var anchor_position := Vector2(320.0 - quote_size.x * 0.5, 120.0)
	if enemy_index >= 0 and enemy_index < enemy_nodes.size() and enemy_nodes[enemy_index] != null:
		anchor_position = enemy_nodes[enemy_index].global_position + Vector2(-quote_size.x * 0.5, -188.0)
	var max_x := maxf(viewport_size.x - OPENING_INTRO_QUOTE_VIEWPORT_MARGIN - quote_size.x, OPENING_INTRO_QUOTE_VIEWPORT_MARGIN)
	var max_y := maxf(viewport_size.y - OPENING_INTRO_QUOTE_VIEWPORT_MARGIN - quote_size.y, OPENING_INTRO_QUOTE_VIEWPORT_MARGIN)
	var clamped_position := Vector2(
		clampf(anchor_position.x, OPENING_INTRO_QUOTE_VIEWPORT_MARGIN, max_x),
		clampf(anchor_position.y, OPENING_INTRO_QUOTE_VIEWPORT_MARGIN, max_y)
	)

	var label := Label.new()
	label.text = text
	label.position = clamped_position
	label.size = quote_size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.88, 1.0))
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.modulate = Color(1.0, 1.0, 1.0, 0.0)
	hud_layer.add_child(label)

	var fade_in := create_tween()
	fade_in.tween_property(label, "modulate:a", 1.0, 0.16)
	await fade_in.finished
	await get_tree().create_timer(OPENING_INTRO_QUOTE_DURATION).timeout
	var fade_out := create_tween()
	fade_out.tween_property(label, "modulate:a", 0.0, 0.22)
	await fade_out.finished
	if is_instance_valid(label):
		label.queue_free()


func _play_party_charge_effect_for_slot(slot_index: int) -> void:
	var party_node := _party_node_for_slot(slot_index)
	if party_node == null:
		return

	if _animated_effect_has_frames():
		var effect := party_effect_template_animated.duplicate() as AnimatedSprite2D
		effect.visible = true
		effect.modulate = Color.WHITE
		effect.z_index = 20
		effect.animation = &"default"
		effect.frame = 0
		effects_layer.add_child(effect)

		var bottom_anchor := _party_effect_anchor_for_slot(slot_index)
		_align_animated_effect(effect, bottom_anchor)
		effect.frame_changed.connect(func() -> void:
			if is_instance_valid(effect):
				_align_animated_effect(effect, bottom_anchor)
		)
		effect.animation_finished.connect(func() -> void:
			if is_instance_valid(effect):
				effect.queue_free()
		)
		effect.play()

		if effect.sprite_frames.get_animation_loop(effect.animation):
			var cleanup_timer := get_tree().create_timer(0.7)
			cleanup_timer.timeout.connect(func() -> void:
				if is_instance_valid(effect):
					effect.queue_free()
			)
		return

	if party_effect_template_sprite == null or party_effect_template_sprite.texture == null:
		return

	var fallback := party_effect_template_sprite.duplicate() as Sprite2D
	fallback.visible = true
	fallback.modulate = Color.WHITE
	fallback.z_index = 20
	fallback.centered = true
	effects_layer.add_child(fallback)

	var texture_size := fallback.texture.get_size()
	fallback.global_position = _party_effect_anchor_for_slot(slot_index)
	fallback.offset = Vector2(0, -texture_size.y * 0.5)

	var tween := create_tween()
	tween.parallel().tween_property(fallback, "modulate:a", 0.0, 0.45)
	tween.parallel().tween_property(fallback, "scale", fallback.scale * 1.08, 0.45)
	tween.finished.connect(func() -> void:
		if is_instance_valid(fallback):
			fallback.queue_free()
	)


func _animated_effect_has_frames() -> bool:
	if party_effect_template_animated == null or party_effect_template_animated.sprite_frames == null:
		return false
	var animation_name: StringName = &"default"
	if not party_effect_template_animated.sprite_frames.has_animation(animation_name):
		return false
	return party_effect_template_animated.sprite_frames.get_frame_count(animation_name) > 0 and party_effect_template_animated.sprite_frames.get_frame_texture(animation_name, 0) != null


func _party_front_position() -> Vector2:
	var total := Vector2.ZERO
	var count := 0
	for party_node in party_slot_nodes:
		if party_node == null or not party_node.visible:
			continue
		total += party_node.global_position
		count += 1
	if count == 0:
		return party_health_fill.global_position
	return total / float(count)


func _party_damage_anchor() -> Vector2:
	var center_x_total := 0.0
	var top_y := INF
	var count := 0
	for party_node in party_slot_nodes:
		if party_node == null or not party_node.visible:
			continue
		var rect := _sprite_visual_rect(party_node)
		center_x_total += rect.position.x + rect.size.x * 0.5
		top_y = minf(top_y, rect.position.y)
		count += 1
	if count == 0:
		return party_health_fill.global_position + Vector2(0.0, -36.0)
	return Vector2(center_x_total / float(count), top_y - 46.0)


func _combat_text_lane_for_position(world_position: Vector2, explicit_lane: String = "") -> String:
	var clean_lane := explicit_lane.strip_edges().to_lower()
	if clean_lane in ["party", "enemy", "board"]:
		return clean_lane
	var party_rect := _party_sprites_union_rect()
	if party_rect.size != Vector2.ZERO and party_rect.grow(112.0).has_point(world_position):
		return "party"
	for enemy_node in enemy_nodes:
		if enemy_node == null or not enemy_node.visible:
			continue
		var enemy_rect := _sprite_visual_rect(enemy_node)
		if enemy_rect.size != Vector2.ZERO and enemy_rect.grow(96.0).has_point(world_position):
			return "enemy"
	return "board"


func _combat_text_z_index(lane: String) -> int:
	match lane:
		"party":
			return COMBAT_TEXT_PARTY_Z_INDEX
		"enemy":
			return COMBAT_TEXT_ENEMY_Z_INDEX
		_:
			return COMBAT_TEXT_BOARD_Z_INDEX


func _party_sprites_union_rect() -> Rect2:
	var union_rect := Rect2()
	var initialized := false
	for party_node in party_slot_nodes:
		if party_node == null or not party_node.visible:
			continue
		var rect := _sprite_visual_rect(party_node)
		if rect.size == Vector2.ZERO:
			continue
		if initialized:
			union_rect = union_rect.merge(rect)
		else:
			union_rect = rect
			initialized = true
	return union_rect if initialized else Rect2()


func _align_animated_effect(effect: AnimatedSprite2D, bottom_anchor: Vector2) -> void:
	if effect.sprite_frames == null:
		return
	if not effect.sprite_frames.has_animation(effect.animation):
		return
	var frame_texture := effect.sprite_frames.get_frame_texture(effect.animation, effect.frame)
	if frame_texture == null:
		return
	var frame_size := frame_texture.get_size()
	effect.centered = true
	effect.offset = Vector2(0, -frame_size.y * 0.5)
	effect.global_position = bottom_anchor


func _build_charge_orb_texture() -> Texture2D:
	var size := 48
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var center := Vector2(size * 0.5, size * 0.5)
	for y in size:
		for x in size:
			var distance := Vector2(float(x), float(y)).distance_to(center) / (size * 0.5)
			var alpha := clampf(1.0 - distance, 0.0, 1.0)
			alpha = alpha * alpha
			var color := Color(1.0, 1.0, 1.0, alpha)
			image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)


func _play_sound_after_delay(stream: AudioStream, volume_db: float = 0.0, delay: float = 0.0) -> void:
	if stream == null:
		return
	var safe_delay := maxf(delay, 0.0)
	if safe_delay <= 0.0:
		_play_sound(stream, volume_db)
		return
	var tree := get_tree()
	if tree == null:
		return
	var timer := tree.create_timer(safe_delay)
	timer.timeout.connect(func() -> void:
		if is_inside_tree():
			_play_sound(stream, volume_db)
	)


func _play_sound(stream: AudioStream, volume_db: float = 0.0) -> void:
	if stream == null:
		return
	if embedded_preview_mode:
		return
	var profiled_volume_db := _battle_sound_volume_db(volume_db)
	if profiled_volume_db <= -79.9:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = profiled_volume_db
	player.bus = "Master"
	add_child(player)
	player.finished.connect(func() -> void:
		if is_instance_valid(player):
			player.queue_free()
	)
	player.play()


func _flash_status(text: String) -> void:
	if status_label == null:
		return
	status_label.text = text


func _path_is_valid(path: Array[int]) -> bool:
	var current_color := ""
	var previous_kind := ""
	var special_family := ""
	for index in path.size():
		var tile = slot_tiles[path[index]]
		if tile == null:
			return false
		if _tile_uses_manual_selection(tile):
			return false
		var kind: String = tile["kind"]

		if index == 0:
			if not BASIC_TILE_KINDS.has(kind) and not _is_linkable_special(kind):
				return false
			if BASIC_TILE_KINDS.has(kind):
				current_color = kind
			special_family = _updated_link_special_family(special_family, kind)
			previous_kind = kind
			continue

		if not _can_follow_kind(current_color, previous_kind, kind, special_family):
			return false

		if BASIC_TILE_KINDS.has(kind) and (kind == current_color or previous_kind == TILE_RAINBOW or current_color == ""):
			current_color = kind
		special_family = _updated_link_special_family(special_family, kind)
		previous_kind = kind

	return true


func _are_adjacent(from_slot: int, to_slot: int) -> bool:
	return board_slots[from_slot].distance_to(board_slots[to_slot]) <= ADJACENT_DISTANCE


func _update_link_visuals() -> void:
	link_line.clear_points()
	for slot_index in selected_path:
		link_line.add_point(board_slots[slot_index])

	if selected_path.is_empty():
		link_line.default_color = Color(1.0, 1.0, 1.0, 0.0)
	else:
		link_line.default_color = Color(1.0, 1.0, 1.0, 0.95)

	_refresh_tile_visuals()
	_update_party_damage_preview_labels()
	link_label.text = ""
	link_label.visible = false


func _highlight_slot(_slot_index: int) -> void:
	_refresh_tile_visuals()


func _unhighlight_slot(_slot_index: int) -> void:
	_refresh_tile_visuals()


func _clear_link() -> void:
	selected_path.clear()
	is_dragging = false
	_update_link_visuals()


func _refresh_tile_visuals() -> void:
	var preview_state := _path_preview_state()
	var show_all := _safe_bool(preview_state["show_all"])
	var preview_kinds := _preview_highlight_kinds()
	var preview_special_slots := _preview_special_slots()
	var shift_mode := active_shift_slot != -1
	var hammer_mode := active_hammer_slot != -1
	for slot_index in slot_tiles.size():
		var tile = slot_tiles[slot_index]
		if tile == null:
			continue
		var sprite: Sprite2D = tile["sprite"]
		if not is_instance_valid(sprite):
			continue

		_set_tile_visual_state(tile, selected_path.has(slot_index) or slot_index == active_shift_slot or slot_index == active_hammer_slot)
		var tile_modulate := _base_tile_modulate(tile)
		if shift_mode:
			if slot_index == active_shift_slot:
				tile_modulate = Color(1.12, 1.12, 1.35, tile_modulate.a)
			elif shift_target_slots.has(slot_index):
				tile_modulate = Color(1.2, 1.15, 0.82, tile_modulate.a)
			else:
				tile_modulate = Color(0.42, 0.42, 0.42, 0.78)
		elif hammer_mode:
			if slot_index == active_hammer_slot:
				tile_modulate = Color(1.2, 1.2, 1.0, tile_modulate.a)
			elif hammer_target_slots.has(slot_index):
				tile_modulate = Color(1.22, 1.14, 0.74, tile_modulate.a)
			else:
				tile_modulate = Color(0.42, 0.42, 0.42, 0.78)
		elif selected_path.has(slot_index):
			tile_modulate = Color(1.18, 1.18, 1.18, tile_modulate.a)
		elif not selected_path.is_empty() and not show_all and not preview_kinds.has(String(tile["kind"])) and not preview_special_slots.has(slot_index):
			tile_modulate = Color(0.45, 0.45, 0.45, 0.8)
		sprite.modulate = tile_modulate

	_update_first_tile_glow()


func _preview_highlight_kinds() -> Array[String]:
	var result: Array[String] = []
	var preview_state := _path_preview_state()
	if _safe_bool(preview_state["show_all"]):
		for kind in BASIC_TILE_KINDS:
			result.append(kind)
		result.append(TILE_RAINBOW)
		result.append(TILE_BOMB)
		result.append(TILE_DYNAMITE)
		result.append(TILE_ARROW)
		result.append(TILE_TRIPLE_ARROW)
		result.append(TILE_SWORD)
		result.append(TILE_DOUBLE_SWORD)
		result.append(TILE_POTION)
		result.append(TILE_IGNITE)
		return result

	var current_color := String(preview_state["current_color"])
	if current_color != "":
		result.append(current_color)
	else:
		for kind in BASIC_TILE_KINDS:
			result.append(kind)
		var special_family := String(preview_state["special_family"])
		match special_family:
			"bomb":
				result.append(TILE_BOMB)
				result.append(TILE_DYNAMITE)
			"arrow":
				result.append(TILE_ARROW)
				result.append(TILE_TRIPLE_ARROW)
			"sword":
				result.append(TILE_SWORD)
				result.append(TILE_DOUBLE_SWORD)
			"potion":
				result.append(TILE_POTION)
			"ignite":
				result.append(TILE_IGNITE)
	result.append(TILE_RAINBOW)
	return result


func _preview_special_slots() -> Array[int]:
	var result: Array[int] = []
	var preview_state := _path_preview_state()
	if selected_path.is_empty() or _safe_bool(preview_state["show_all"]):
		return result

	var last_slot: int = selected_path[selected_path.size() - 1]
	for slot_index in _adjacent_slots(last_slot):
		if selected_path.has(slot_index):
			continue
		var candidate_path := selected_path.duplicate()
		candidate_path.append(slot_index)
		if not _path_is_valid(candidate_path):
			continue
		var tile = slot_tiles[slot_index]
		if tile == null:
			continue
		if _tile_has_blocking_gimmick(tile):
			continue
		var kind: String = tile["kind"]
		if not BASIC_TILE_KINDS.has(kind) and kind != TILE_RAINBOW:
			result.append(slot_index)
	return result


func _path_preview_state() -> Dictionary:
	var current_color := ""
	var last_kind := ""
	var special_family := ""
	for slot_index in selected_path:
		var tile = slot_tiles[slot_index]
		if tile == null:
			continue
		var kind: String = tile["kind"]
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
		"show_all": last_kind == TILE_RAINBOW,
		"special_family": special_family,
	}


func _base_tile_modulate(tile: Dictionary) -> Color:
	if tile.get("armed", false):
		return Color(1.18, 1.18, 1.18)
	var gimmick_type := int(tile.get("gimmick_type", 0))
	if gimmick_type != 0:
		var tint: Color = GIMMICK_TINT_BY_TYPE.get(gimmick_type, Color.WHITE)
		if _tile_has_blocking_gimmick(tile):
			return Color(
				0.42 + tint.r * 0.45,
				0.42 + tint.g * 0.45,
				0.42 + tint.b * 0.45,
				1.0
			)
		return Color(
			0.75 + tint.r * 0.25,
			0.75 + tint.g * 0.25,
			0.75 + tint.b * 0.25,
			1.0
		)
	return Color.WHITE


func _update_first_tile_glow() -> void:
	if first_tile_glow == null:
		return
	if selected_path.is_empty():
		first_tile_glow.visible = false
		return

	var first_tile = slot_tiles[selected_path[0]]
	if first_tile == null:
		first_tile_glow.visible = false
		return

	var kind: String = first_tile["kind"]
	if not tile_glow_templates.has(kind):
		first_tile_glow.visible = false
		return

	_apply_template_to_sprite(first_tile_glow, tile_glow_templates[kind])
	first_tile_glow.global_position = board_slots[selected_path[0]]
	first_tile_glow.visible = true


func _color_for_tile(kind: String) -> Color:
	match kind:
		TILE_RED:
			return Color(1.0, 0.35, 0.35, 0.95)
		TILE_BLUE:
			return Color(0.35, 0.7, 1.0, 0.95)
		TILE_GREEN:
			return Color(0.45, 1.0, 0.45, 0.95)
		TILE_YELLOW:
			return Color(1.0, 0.9, 0.3, 0.95)
		TILE_RAINBOW:
			return Color(1.0, 0.8, 1.0, 0.95)
		_:
			return Color(1.0, 0.92, 0.7, 0.95)
