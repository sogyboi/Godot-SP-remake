extends Control

const BATTLE_FONT := preload("res://ref/assets/russia.ttf")
const BLOCK_TYPE_TEMPLATE_SCENE := preload("res://block_type.tscn")
const BATTLE_TEMPLATE_SCENE := preload("res://scenes/battlescene.tscn")

const REGISTRY_PATH := "res://data/og_special_block_registry.json"
const CANVAS_SIZE := Vector2(640.0, 3480.0)
const CARD_SIZE := Vector2(138.0, 154.0)
const CARD_GAP := Vector2(8.0, 12.0)
const STATE_BOX_SIZE := Vector2(40.0, 56.0)
const STATE_TARGET_SIZE := 44.0
const COLUMN_COUNT := 4
const LEFT_MARGIN := 16.0
const ALIGNMENT_OFFSETS_PATH := "res://data/debug/og_block_gallery_offsets.json"
const ALIGNMENT_NUDGE := 1.0
const ALIGNMENT_FAST_NUDGE := 8.0

const RECOVERED_ATLAS_JSON_PATHS := [
	"res://ref/assets/block_reconstructed_parsed.json",
	"res://ref/assets/medium/puzzle_parsed.json",
	"res://ref/assets/medium/hellboss_parsed.json",
]

const SHEET_BY_SOURCE_NAME := {
	"block_0.png": "res://ref/sprites/block.png",
	"block_1.png": "res://ref/sprites/block.png",
	"block_2.png": "res://ref/sprites/block2.png",
	"fx_block_0.png": "res://ref/sprites/block.png",
	"fx_block_1.png": "res://ref/sprites/block2.png",
	"fx_attack_2.png": "res://ref/sprites/block2.png",
	"block.png": "res://ref/sprites/block.png",
	"block2.png": "res://ref/sprites/block2.png",
	"block3.png": "res://ref/sprites/block3.png",
	"puzzle.png": "res://ref/assets/medium/puzzle.png",
	"hellboss.png": "res://ref/assets/medium/hellboss.png",
}

const STAGE_LOCK_SPEC := {"manual": {"source": "block.png", "rect": [650, 113, 106, 93]}}
const STAGE_IVY_SPEC := {"manual": {"source": "block.png", "rect": [500, 220, 118, 118]}}
const STAGE_ICE_SPEC := {"manual": {"source": "block.png", "rect": [126, 244, 117, 105]}}
const STAGE_EYE_SPEC := {"manual": {"source": "block2.png", "rect": [239, 531, 92, 92]}}
const STAGE_DOUBLE_SPEC := {"manual": {"source": "block2.png", "rect": [604, 409, 114, 98]}}
const STAGE_BONE_SPEC := {"manual": {"source": "block.png", "rect": [93, 902, 59, 72]}}
const STAGE_SHIFT_SPEC := {"manual": {"source": "block3.png", "rect": [372, 306, 101, 113]}}
const STAGE_PIPE_SPEC := {"manual": {"source": "block3.png", "rect": [705, 505, 79, 79]}}
const STAGE_DOOR_SPEC := {"manual": {"source": "block3.png", "rect": [494, 7, 95, 108]}}
const ADV_POTION_IDLE := {"scene_node": "upgraded health bottle2/upgraded health bottle"}
const ADV_POTION_SELECTED := {"scene_node": "upgraded health bottle2/upgraded health bottle highlighted"}
const ADV_POTION_ACTIVE := {"scene_node": "upgraded health bottle2/upgraded health bottle  activated"}
const DYNAMITE_IDLE := {"scene_node": "Dynamite"}
const DYNAMITE_ACTIVE := {"scene_node": "Dynamite activated"}
const HAMMER_IDLE := {"scene_node": "Hammer block/hammer"}
const HAMMER_SELECTED := {"scene_node": "Hammer block/hammer Selected"}
const BATTLE_RED := {"battle_node": "Templates/Red warrior Tile"}
const BATTLE_BLUE := {"battle_node": "Templates/Blue mage tile"}
const BATTLE_GREEN := {"battle_node": "Templates/Green Arrow tile"}
const BATTLE_YELLOW := {"battle_node": "Templates/yellow dagger tile"}
const BATTLE_RAINBOW := {"battle_node": "Templates/Rainbow tile"}
const BATTLE_RED_GLOW := {"battle_node": "Templates/Red warrior Tile outline glow"}
const BATTLE_BLUE_GLOW := {"battle_node": "Templates/blue mage tile outline glow"}
const BATTLE_GREEN_GLOW := {"battle_node": "Templates/Green arrow tile outline glow"}
const BATTLE_YELLOW_GLOW := {"battle_node": "Templates/Yellow dagger OUTlineglow"}
const BATTLE_SPECIAL_GLOW := {"battle_node": "Templates/special block tile outline glow"}
const BATTLE_SWORD := {"battle_node": "Templates/ST special tile sword"}
const BATTLE_SWORD_SELECTED := {"battle_node": "Templates/ST special tile sword selected"}
const BATTLE_SWORD_ACTIVE := {"battle_node": "Templates/ST special tile sword activate"}
const BATTLE_DOUBLE_SWORD := {"battle_node": "Templates/ST special tile double sword"}
const BATTLE_DOUBLE_SWORD_SELECTED := {"battle_node": "Templates/ST special tile double sword Selected"}
const BATTLE_DOUBLE_SWORD_ACTIVE := {"battle_node": "Templates/ST special tile double sword activated"}
const BATTLE_BOMB := {"battle_node": "Templates/ST special tile Bomb"}
const BATTLE_BOMB_SELECTED := {"battle_node": "Templates/ST special tile Bomb selected"}
const BATTLE_BOMB_ACTIVE := {"battle_node": "Templates/ST special tile Bomb activated"}
const BATTLE_POTION := {"battle_node": "Templates/ST special tile Potion"}
const BATTLE_POTION_SELECTED := {"battle_node": "Templates/ST special tile Potion selected"}
const BATTLE_POTION_ACTIVE := {"battle_node": "Templates/ST special tile Potion activated"}
const BATTLE_ARROW := {"battle_node": "Templates/ST special tile BOW"}
const BATTLE_ARROW_SELECTED := {"battle_node": "Templates/ST special tile BOW selected"}
const BATTLE_ARROW_ACTIVE := {"battle_node": "Templates/ST special tile BOW acivated"}
const BATTLE_TRIPLE_ARROW := {"battle_node": "Templates/ST special tile 12shot BOW"}
const BATTLE_TRIPLE_ARROW_SELECTED := {"battle_node": "Templates/ST special tile 12shot BOWa seleceted"}
const BATTLE_TRIPLE_ARROW_ACTIVE := {"battle_node": "Templates/ST special tile 12shot BOWa acivated"}
const CROP_LOCK := {"path": "res://ref/assets/og_gimmick_crops/lock_plate.png"}
const CROP_IVY := {"path": "res://ref/assets/og_gimmick_crops/ivy.png"}
const CROP_ICE := {"path": "res://ref/assets/og_gimmick_crops/ice.png"}
const CROP_EYE_RED := {"path": "res://ref/assets/og_gimmick_crops/eye_red.png"}
const CROP_EYE_PURPLE := {"path": "res://ref/assets/og_gimmick_crops/eye_purple.png"}
const CROP_DOUBLE_X2 := {"path": "res://ref/assets/og_gimmick_crops/double_x2.png"}
const CROP_BONE_SKULL := {"path": "res://ref/assets/og_gimmick_crops/bone_skull.png"}
const CROP_BONE_PILE := {"path": "res://ref/assets/og_gimmick_crops/bone_pile.png"}
const CROP_SHIFT := {"path": "res://ref/assets/og_gimmick_crops/shift_cyan.png"}
const CROP_PIPE_GATE := {"path": "res://ref/assets/og_gimmick_crops/pipe_gate.png"}
const CROP_PORTAL := {"path": "res://ref/assets/og_gimmick_crops/portal_blue.png"}
const CROP_PIPE_BARREL := {"path": "res://ref/assets/og_gimmick_crops/pipe_barrel.png"}
const CROP_DOOR_BLUE := {"path": "res://ref/assets/og_gimmick_crops/door_blue.png"}
const CROP_DOOR_GRAY := {"path": "res://ref/assets/og_gimmick_crops/door_gray.png"}
const CROP_HOLYWATER := {"manual": {"source": "block.png", "rect": [812, 912, 70, 88]}}
const CROP_DEVIL_POTION := {"manual": {"source": "block.png", "rect": [898, 914, 108, 104]}}
const CROP_PAINT_BLUE := {"manual": {"source": "block2.png", "rect": [306, 788, 98, 94]}}
const CROP_PAINT_RAINBOW := {"manual": {"source": "block2.png", "rect": [330, 874, 118, 104]}}
const CROP_PAINT_RAINBOW_2 := {"manual": {"source": "block2.png", "rect": [640, 850, 146, 124]}}
const CROP_DEVIL_TIMER := {"manual": {"source": "block3.png", "rect": [876, 70, 108, 100]}}
const CROP_COUNTDOWN := {"manual": {"source": "block2.png", "rect": [236, 706, 86, 90]}}
const CROP_BLACKHOLE := {"manual": {"source": "block.png", "rect": [735, 815, 100, 86]}}
const CROP_BUBBLE := {"manual": {"source": "block2.png", "rect": [716, 568, 102, 92]}}
const CROP_SMOKE := {"manual": {"source": "block2.png", "rect": [650, 2, 180, 140]}}
const CROP_CANNON := {"manual": {"source": "block3.png", "rect": [722, 214, 92, 96]}}
const CROP_GHOST := {"manual": {"source": "block3.png", "rect": [760, 884, 80, 82]}}
const CROP_BUFF_SHIELD := {"manual": {"source": "block2.png", "rect": [625, 610, 76, 84]}}
const CROP_FLAME := {"manual": {"source": "block3.png", "rect": [785, 248, 48, 78]}}
const CROP_FLAME_BALL := {"manual": {"source": "block3.png", "rect": [535, 240, 78, 58]}}
const CROP_FLAME_BALL_2 := {"manual": {"source": "block3.png", "rect": [620, 240, 62, 58]}}
const PLACEHOLDER_UNRESOLVED := {"placeholder": "UNRES"}

const GALLERY_ART_BY_KEY := {
	"base_red": {"idle": BATTLE_RED, "selected_overlay": BATTLE_RED_GLOW, "activated": BATTLE_RED},
	"base_blue": {"idle": BATTLE_BLUE, "selected_overlay": BATTLE_BLUE_GLOW, "activated": BATTLE_BLUE},
	"base_green": {"idle": BATTLE_GREEN, "selected_overlay": BATTLE_GREEN_GLOW, "activated": BATTLE_GREEN},
	"base_yellow": {"idle": BATTLE_YELLOW, "selected_overlay": BATTLE_YELLOW_GLOW, "activated": BATTLE_YELLOW},
	"base_rainbow": {"idle": BATTLE_RAINBOW, "selected_overlay": BATTLE_SPECIAL_GLOW, "activated": BATTLE_RAINBOW},
	"sword": {"idle": BATTLE_SWORD, "selected": BATTLE_SWORD_SELECTED, "activated": BATTLE_SWORD_ACTIVE},
	"double_sword": {"idle": BATTLE_DOUBLE_SWORD, "selected": BATTLE_DOUBLE_SWORD_SELECTED, "activated": BATTLE_DOUBLE_SWORD_ACTIVE},
	"potion": {"idle": BATTLE_POTION, "selected": BATTLE_POTION_SELECTED, "activated": BATTLE_POTION_ACTIVE},
	"advanced_potion": {"idle": ADV_POTION_IDLE, "selected": ADV_POTION_SELECTED, "activated": ADV_POTION_ACTIVE},
	"bomb": {"idle": BATTLE_BOMB, "selected": BATTLE_BOMB_SELECTED, "activated": BATTLE_BOMB_ACTIVE},
	"bomb_power": {"idle": DYNAMITE_IDLE, "selected": DYNAMITE_ACTIVE, "activated": DYNAMITE_ACTIVE},
	"arrow": {"idle": BATTLE_ARROW, "selected": BATTLE_ARROW_SELECTED, "activated": BATTLE_ARROW_ACTIVE},
	"triple_arrow": {"idle": BATTLE_TRIPLE_ARROW, "selected": BATTLE_TRIPLE_ARROW_SELECTED, "activated": BATTLE_TRIPLE_ARROW_ACTIVE},
	"ignite": {"idle": CROP_FLAME, "selected": CROP_FLAME_BALL, "activated": CROP_FLAME_BALL_2},
	"hammer": {"idle": HAMMER_IDLE, "selected": HAMMER_SELECTED, "activated": HAMMER_SELECTED},
	"holywater": {"idle": CROP_HOLYWATER, "selected": CROP_DEVIL_POTION, "activated": "block_holywater_effect_2.png", "activated_sequence": ["block_holywater_effect_0.png", "block_holywater_effect_1.png", "block_holywater_effect_2.png"]},
	"paint": {"idle": CROP_PAINT_BLUE, "selected": CROP_PAINT_RAINBOW, "activated": CROP_PAINT_RAINBOW_2},
	"lock_chain": {"idle": STAGE_LOCK_SPEC, "selected": CROP_LOCK, "activated": STAGE_LOCK_SPEC},
	"ivy": {"idle": STAGE_IVY_SPEC, "selected": CROP_IVY, "activated": CROP_IVY},
	"bone": {"idle": STAGE_BONE_SPEC, "selected": CROP_BONE_SKULL, "activated": "block_bone4.png"},
	"shift_moveable": {"idle": "block_move_off.png", "selected": "block_move_on.png", "activated": "block_move.png"},
	"ice_enhanced": {"idle": CROP_ICE, "selected": CROP_ICE, "activated": STAGE_ICE_SPEC},
	"eye": {"idle": STAGE_EYE_SPEC, "selected": STAGE_EYE_SPEC, "activated": STAGE_EYE_SPEC},
	"x2_damage": {"idle": STAGE_DOUBLE_SPEC, "selected": STAGE_DOUBLE_SPEC, "activated": STAGE_DOUBLE_SPEC},
	"pipe": {"idle": CROP_PIPE_GATE, "selected": CROP_PORTAL, "activated": CROP_PIPE_BARREL},
	"door": {"idle": CROP_DOOR_GRAY, "selected": CROP_DOOR_BLUE, "activated": CROP_DOOR_BLUE},
	"skull_timer": {"idle": "block_skull.png", "selected": "block_skull_eff.png", "activated": CROP_BONE_PILE},
	"devil_timer": {"idle": CROP_DEVIL_TIMER, "selected": "block_devil0.png", "activated": "block_devil1.png"},
	"holywater_timer": {"idle": CROP_HOLYWATER, "selected": CROP_DEVIL_POTION, "activated": "block_holywater_effect_1.png"},
	"countdown": {"idle": CROP_COUNTDOWN, "selected": CROP_COUNTDOWN, "activated": CROP_COUNTDOWN},
	"bubble": {"idle": "block_bubble.png", "selected": CROP_BUBBLE, "activated": CROP_BUBBLE},
	"wood": {"idle": "block_wood.png", "selected": "block_wood.png", "activated": "block_wood.png"},
	"smog": {"idle": "block_smog.png", "selected": CROP_SMOKE, "activated": CROP_SMOKE},
	"cannon": {"idle": "block_canon_base.png", "selected": CROP_CANNON, "activated": CROP_CANNON},
	"shield": {"idle": PLACEHOLDER_UNRESOLVED, "selected": PLACEHOLDER_UNRESOLVED, "activated": PLACEHOLDER_UNRESOLVED},
	"ghost": {"idle": "block_ghost.png", "selected": CROP_GHOST, "activated": CROP_GHOST},
	"x_block": {"idle": "block_x.png", "selected": "block_x.png", "activated": "block_x.png"},
	"fixed_red_floor": {"idle": "block_fa_r.png", "selected": "block_fa_r_on.png", "activated": "block_fa_r_hit0.png"},
	"fixed_blue_floor": {"idle": "block_fa_b.png", "selected": "block_fa_b_on.png", "activated": "block_fa_b_hit0.png"},
	"fixed_green_floor": {"idle": "block_fa_g.png", "selected": "block_fa_g_on.png", "activated": "block_fa_g_hit0.png"},
	"fixed_yellow_floor": {"idle": "block_fa_y.png", "selected": "block_fa_y_on.png", "activated": "block_fa_y_hit0.png"},
	"blackhole_lightning": {"idle": "block_blackhole.png", "selected": "block_blackhole_lightning_0.png", "activated": CROP_BLACKHOLE},
	"dark_holywater": {"idle": "block_devilholywater.png", "selected": "block_devil0.png", "activated": "block_devil1.png"},
	"buff_power_fire": {"idle": CROP_FLAME, "selected": CROP_FLAME_BALL, "activated": CROP_FLAME_BALL_2},
	"soldering": {"idle": PLACEHOLDER_UNRESOLVED, "selected": PLACEHOLDER_UNRESOLVED, "activated": PLACEHOLDER_UNRESOLVED},
	"anchor_weight_iron": {"idle": "block_anchor1.png", "selected": "block_anchor2.png", "activated": "block_anchor2.png"},
	"bonehead": {"idle": PLACEHOLDER_UNRESOLVED, "selected": CROP_BONE_SKULL, "activated": CROP_BONE_PILE},
	"rainbow_tool": {"idle": BATTLE_RAINBOW, "selected": CROP_PAINT_RAINBOW, "activated": CROP_PAINT_RAINBOW_2},
	"enemy_buff_false_positive": {"idle": PLACEHOLDER_UNRESOLVED, "selected": PLACEHOLDER_UNRESOLVED, "activated": PLACEHOLDER_UNRESOLVED},
}

const FALLBACK_REGISTRY_SECTIONS := [
	{"section_id": "base_wildcard", "label": "Base / Wildcard Tiles"},
	{"section_id": "player_specials", "label": "Player-Generated Specials"},
	{"section_id": "stage_overlays", "label": "Stage Overlay Gimmicks"},
	{"section_id": "stage_handlers", "label": "Stage Handlers / Modifiers"},
	{"section_id": "timer_hazards", "label": "Timer / Countdown Hazards"},
	{"section_id": "fixed_floor_hazards", "label": "Fixed / Floor Hazards"},
	{"section_id": "unresolved_concepts", "label": "Unresolved Concepts"},
	{"section_id": "rejected_false_positives", "label": "Rejected False Positives"},
]

const FALLBACK_REGISTRY_BLOCKS := [
	{"registry_id": "base_red", "display_name": "Red", "section_id": "base_wildcard", "gallery_label": "block_red.png", "category": "base_tile", "art_key": "base_red"},
	{"registry_id": "base_blue", "display_name": "Blue", "section_id": "base_wildcard", "gallery_label": "block_blue.png", "category": "base_tile", "art_key": "base_blue"},
	{"registry_id": "base_green", "display_name": "Green", "section_id": "base_wildcard", "gallery_label": "block_green.png", "category": "base_tile", "art_key": "base_green"},
	{"registry_id": "base_yellow", "display_name": "Yellow", "section_id": "base_wildcard", "gallery_label": "block_yellow.png", "category": "base_tile", "art_key": "base_yellow"},
	{"registry_id": "base_rainbow", "display_name": "Rainbow (Wildcard)", "section_id": "base_wildcard", "gallery_label": "block_rainbow.png", "category": "wildcard_tile", "art_key": "base_rainbow"},
	{"registry_id": "special_sword", "display_name": "Sword", "section_id": "player_specials", "gallery_label": "block_sword", "category": "player_special", "art_key": "sword"},
	{"registry_id": "special_double_sword", "display_name": "Double Sword", "section_id": "player_specials", "gallery_label": "block_sword_power", "category": "player_special_power", "art_key": "double_sword"},
	{"registry_id": "special_potion", "display_name": "Potion", "section_id": "player_specials", "gallery_label": "block_potion", "category": "player_special", "art_key": "potion"},
	{"registry_id": "special_adv_potion", "display_name": "Adv Potion", "section_id": "player_specials", "gallery_label": "block_potion_power", "category": "player_special_power", "art_key": "advanced_potion"},
	{"registry_id": "special_bomb", "display_name": "Bomb", "section_id": "player_specials", "gallery_label": "block_bomb", "category": "player_special", "art_key": "bomb"},
	{"registry_id": "special_bomb_power", "display_name": "Bomb Power / Dynamite Alias", "section_id": "player_specials", "gallery_label": "block_bomb_power", "category": "player_special_power", "art_key": "bomb_power"},
	{"registry_id": "special_arrow", "display_name": "Arrow", "section_id": "player_specials", "gallery_label": "block_arrow", "category": "player_special", "art_key": "arrow"},
	{"registry_id": "special_triple_arrow", "display_name": "Triple Arrow", "section_id": "player_specials", "gallery_label": "block_arrow_power", "category": "player_special_power", "art_key": "triple_arrow"},
	{"registry_id": "special_ignite", "display_name": "Ignite", "section_id": "player_specials", "gallery_label": "block_ignition", "category": "player_special", "art_key": "ignite"},
	{"registry_id": "special_hammer", "display_name": "Hammer", "section_id": "player_specials", "gallery_label": "block_hammer", "category": "player_special", "art_key": "hammer"},
	{"registry_id": "special_holywater", "display_name": "Holy Water", "section_id": "player_specials", "gallery_label": "block_holywater", "category": "player_special", "art_key": "holywater"},
	{"registry_id": "special_paint", "display_name": "Paint", "section_id": "player_specials", "gallery_label": "block_brush", "category": "player_special", "art_key": "paint"},
	{"registry_id": "stage_lock_chain", "display_name": "Chain / Lock", "section_id": "stage_overlays", "gallery_label": "stage 1-3", "category": "overlay_gimmick", "art_key": "lock_chain"},
	{"registry_id": "stage_ivy", "display_name": "Ivy", "section_id": "stage_overlays", "gallery_label": "stage 8", "category": "overlay_gimmick", "art_key": "ivy"},
	{"registry_id": "stage_bone", "display_name": "Bone", "section_id": "stage_overlays", "gallery_label": "stage 17/22", "category": "overlay_gimmick", "art_key": "bone"},
	{"registry_id": "stage_shift_moveable", "display_name": "Shift / Moveable", "section_id": "stage_overlays", "gallery_label": "stage 22/25", "category": "overlay_gimmick", "art_key": "shift_moveable"},
	{"registry_id": "stage_ice_enhanced", "display_name": "Ice Enhanced", "section_id": "stage_handlers", "gallery_label": "stage 9", "category": "modifier_gimmick", "art_key": "ice_enhanced"},
	{"registry_id": "stage_eye_local", "display_name": "Eye (Local Map)", "section_id": "stage_handlers", "gallery_label": "stage 17 local", "category": "unresolved_stage_gimmick", "art_key": "eye"},
	{"registry_id": "stage_x2_damage", "display_name": "X2 Damage", "section_id": "stage_handlers", "gallery_label": "stage 21", "category": "stage_handler", "art_key": "x2_damage"},
	{"registry_id": "stage_pipe", "display_name": "Pipe", "section_id": "stage_handlers", "gallery_label": "stage 26", "category": "stage_handler", "art_key": "pipe"},
	{"registry_id": "stage_door_local", "display_name": "Door (Local Mission)", "section_id": "stage_handlers", "gallery_label": "stage 32 local", "category": "stage_handler", "art_key": "door"},
	{"registry_id": "timer_skull", "display_name": "Skull Timer", "section_id": "timer_hazards", "gallery_label": "type 15", "category": "timer_hazard", "art_key": "skull_timer"},
	{"registry_id": "timer_devil", "display_name": "Devil Timer", "section_id": "timer_hazards", "gallery_label": "stage 4/5", "category": "timer_hazard", "art_key": "devil_timer"},
	{"registry_id": "timer_holywater", "display_name": "Holy Water Timer", "section_id": "timer_hazards", "gallery_label": "stage 6/7", "category": "timer_hazard", "art_key": "holywater_timer"},
	{"registry_id": "timer_countdown", "display_name": "Countdown", "section_id": "timer_hazards", "gallery_label": "block_num_%d", "category": "timer_hazard", "art_key": "countdown"},
	{"registry_id": "fixed_bubble", "display_name": "Bubble", "section_id": "fixed_floor_hazards", "gallery_label": "type 16", "category": "fixed_hazard", "art_key": "bubble"},
	{"registry_id": "fixed_wood", "display_name": "Wood", "section_id": "fixed_floor_hazards", "gallery_label": "type 20", "category": "fixed_hazard", "art_key": "wood"},
	{"registry_id": "fixed_smog", "display_name": "Smog / Fog", "section_id": "fixed_floor_hazards", "gallery_label": "type 26", "category": "fixed_hazard", "art_key": "smog"},
	{"registry_id": "fixed_cannon", "display_name": "Cannon", "section_id": "fixed_floor_hazards", "gallery_label": "type 28", "category": "fixed_hazard", "art_key": "cannon"},
	{"registry_id": "fixed_shield", "display_name": "Shield", "section_id": "fixed_floor_hazards", "gallery_label": "type 19", "category": "hit_count_hazard", "art_key": "shield"},
	{"registry_id": "fixed_ghost", "display_name": "Ghost", "section_id": "fixed_floor_hazards", "gallery_label": "type 31", "category": "fixed_hazard", "art_key": "ghost"},
	{"registry_id": "fixed_x_block", "display_name": "X Block", "section_id": "fixed_floor_hazards", "gallery_label": "stage 10", "category": "fixed_hazard", "art_key": "x_block"},
	{"registry_id": "fixed_floor_red", "display_name": "Fixed Red Floor", "section_id": "fixed_floor_hazards", "gallery_label": "type 22", "category": "floor_hazard", "art_key": "fixed_red_floor"},
	{"registry_id": "fixed_floor_blue", "display_name": "Fixed Blue Floor", "section_id": "fixed_floor_hazards", "gallery_label": "type 23", "category": "floor_hazard", "art_key": "fixed_blue_floor"},
	{"registry_id": "fixed_floor_green", "display_name": "Fixed Green Floor", "section_id": "fixed_floor_hazards", "gallery_label": "type 24", "category": "floor_hazard", "art_key": "fixed_green_floor"},
	{"registry_id": "fixed_floor_yellow", "display_name": "Fixed Yellow Floor", "section_id": "fixed_floor_hazards", "gallery_label": "type 25", "category": "floor_hazard", "art_key": "fixed_yellow_floor"},
	{"registry_id": "unresolved_blackhole_lightning", "display_name": "Lightning / Blackhole", "section_id": "unresolved_concepts", "gallery_label": "type 12", "category": "unresolved_variant", "art_key": "blackhole_lightning"},
	{"registry_id": "unresolved_dark_holywater", "display_name": "Dark Holy Water", "section_id": "unresolved_concepts", "gallery_label": "type 13", "category": "unresolved_variant", "art_key": "dark_holywater"},
	{"registry_id": "unresolved_buff_power_fire", "display_name": "Buff / Power-Up Fire", "section_id": "unresolved_concepts", "gallery_label": "type 24?", "category": "unresolved_concept", "art_key": "buff_power_fire"},
	{"registry_id": "unresolved_soldering", "display_name": "Soldering", "section_id": "unresolved_concepts", "gallery_label": "NEW_BLOCK", "category": "unresolved_concept", "art_key": "soldering"},
	{"registry_id": "unresolved_anchor_weight_iron", "display_name": "Anchor / Weight / Iron", "section_id": "unresolved_concepts", "gallery_label": "type 29/30", "category": "unresolved_concept", "art_key": "anchor_weight_iron"},
	{"registry_id": "unresolved_bonehead", "display_name": "Bonehead", "section_id": "unresolved_concepts", "gallery_label": "NEW_BLOCK", "category": "unresolved_concept", "art_key": "bonehead"},
	{"registry_id": "unresolved_rainbow_tool", "display_name": "Rainbow Tool / Effect", "section_id": "unresolved_concepts", "gallery_label": "NEW_BLOCK", "category": "unresolved_variant", "art_key": "rainbow_tool"},
	{"registry_id": "reject_enemy_buff", "display_name": "Enemy Buff", "section_id": "rejected_false_positives", "gallery_label": "enemy/status only", "category": "false_positive_or_unknown", "art_key": "enemy_buff_false_positive"},
]

var _sprite_defs: Dictionary = {}
var _sheet_cache: Dictionary = {}
var _texture_cache: Dictionary = {}
var _scene_template_cache: Dictionary = {}
var _battle_template_cache: Dictionary = {}
var _sequence_entries: Array = []
var _alignment_offsets: Dictionary = {}
var _alignment_entries: Dictionary = {}
var _missing_assets: Array = []
var _content: Control = null
var _debug_group_titles: Array = []
var _debug_card_names: Array = []
var _registry_error := ""
var _selected_alignment_key := ""
var _selected_outline: Panel = null
var _drag_alignment_key := ""
var _card_count := 0
var _time := 0.0
var _scroll_y := 0.0
var _status_label: Label = null


func _ready() -> void:
	size = CANVAS_SIZE
	custom_minimum_size = CANVAS_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	_load_alignment_offsets()
	_load_sprite_defs()
	_build_gallery()
	set_process(true)


func _process(delta: float) -> void:
	_time += delta
	for entry in _sequence_entries:
		_update_sequence_entry(entry)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.pressed and mouse_button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_scroll_content(96.0)
			get_viewport().set_input_as_handled()
			return
		if mouse_button.pressed and mouse_button.button_index == MOUSE_BUTTON_WHEEL_UP:
			_scroll_content(-96.0)
			get_viewport().set_input_as_handled()
			return
	if _selected_alignment_key == "":
		return
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if not key_event.pressed or key_event.echo:
			return
		var step := ALIGNMENT_FAST_NUDGE if key_event.shift_pressed else ALIGNMENT_NUDGE
		var delta := Vector2.ZERO
		match key_event.keycode:
			KEY_PAGEUP:
				_scroll_content(-360.0)
				get_viewport().set_input_as_handled()
				return
			KEY_PAGEDOWN:
				_scroll_content(360.0)
				get_viewport().set_input_as_handled()
				return
			KEY_LEFT:
				delta = Vector2(-step, 0.0)
			KEY_RIGHT:
				delta = Vector2(step, 0.0)
			KEY_UP:
				delta = Vector2(0.0, -step)
			KEY_DOWN:
				delta = Vector2(0.0, step)
			KEY_R:
				_set_alignment_offset(_selected_alignment_key, Vector2.ZERO)
				_save_alignment_offsets()
				get_viewport().set_input_as_handled()
				return
			KEY_S:
				_save_alignment_offsets()
				get_viewport().set_input_as_handled()
				return
		if delta != Vector2.ZERO:
			_move_alignment_offset(_selected_alignment_key, delta)
			_save_alignment_offsets()
			get_viewport().set_input_as_handled()


func debug_missing_assets() -> Array:
	return _missing_assets.duplicate()


func debug_card_count() -> int:
	return _card_count


func debug_group_titles() -> Array:
	return _debug_group_titles.duplicate()


func debug_card_names() -> Array:
	return _debug_card_names.duplicate()


func debug_registry_error() -> String:
	return _registry_error


func debug_alignment_offsets() -> Dictionary:
	return _alignment_offsets.duplicate(true)


func _gallery_groups() -> Array:
	var registry := _load_registry()
	if registry.is_empty():
		registry = {
			"sections": FALLBACK_REGISTRY_SECTIONS,
			"blocks": FALLBACK_REGISTRY_BLOCKS,
		}
	var sections: Array = registry.get("sections", [])
	var blocks: Array = registry.get("blocks", [])
	var section_order: Array = []
	var section_labels := {}
	var items_by_section := {}
	for raw_section in sections:
		if raw_section is not Dictionary:
			continue
		var section := raw_section as Dictionary
		var section_id := String(section.get("section_id", ""))
		if section_id == "":
			continue
		section_order.append(section_id)
		section_labels[section_id] = String(section.get("label", section_id))
		items_by_section[section_id] = []
	for raw_block in blocks:
		if raw_block is not Dictionary:
			continue
		var block := raw_block as Dictionary
		var section_id := String(block.get("section_id", ""))
		if not items_by_section.has(section_id):
			_record_missing("registry section:%s" % section_id)
			continue
		var item := _gallery_item_from_registry(block)
		if item.is_empty():
			continue
		(items_by_section[section_id] as Array).append(item)
	var groups: Array = []
	for section_id in section_order:
		var items: Array = items_by_section.get(section_id, [])
		if items.is_empty():
			continue
		groups.append({
			"title": String(section_labels.get(section_id, section_id)),
			"items": items,
		})
	return groups


func _gallery_item_from_registry(block: Dictionary) -> Dictionary:
	var art_key := String(block.get("art_key", ""))
	if not GALLERY_ART_BY_KEY.has(art_key):
		_record_missing("art_key:%s" % art_key)
		return {}
	var art_spec := (GALLERY_ART_BY_KEY[art_key] as Dictionary).duplicate(true)
	art_spec["name"] = String(block.get("display_name", block.get("registry_id", "Block")))
	art_spec["ida"] = String(block.get("gallery_label", block.get("source_label", "")))
	art_spec["registry_id"] = String(block.get("registry_id", ""))
	art_spec["category"] = String(block.get("category", ""))
	art_spec["confidence"] = String(block.get("confidence", ""))
	return art_spec


func _load_registry() -> Dictionary:
	if not FileAccess.file_exists(REGISTRY_PATH):
		_registry_error = "Registry missing: %s" % REGISTRY_PATH
		return {}
	var file := FileAccess.open(REGISTRY_PATH, FileAccess.READ)
	if file == null:
		_registry_error = "Registry unreadable: %s" % REGISTRY_PATH
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	if parsed is not Dictionary:
		_registry_error = "Registry JSON root must be a dictionary: %s" % REGISTRY_PATH
		return {}
	var registry := parsed as Dictionary
	if not _validate_registry(registry):
		return {}
	return registry


func _validate_registry(registry: Dictionary) -> bool:
	_registry_error = ""
	var sections = registry.get("sections", [])
	var blocks = registry.get("blocks", [])
	if sections is not Array or (sections as Array).is_empty():
		_registry_error = "Registry needs non-empty sections"
		return false
	if blocks is not Array or (blocks as Array).is_empty():
		_registry_error = "Registry needs non-empty blocks"
		return false
	var section_ids := {}
	var section_array := sections as Array
	for raw_section in section_array:
		if raw_section is not Dictionary:
			_registry_error = "Registry section must be a dictionary"
			return false
		var section := raw_section as Dictionary
		var section_id := String(section.get("section_id", ""))
		if section_id == "":
			_registry_error = "Registry section missing section_id"
			return false
		if section_ids.has(section_id):
			_registry_error = "Duplicate registry section_id: %s" % section_id
			return false
		section_ids[section_id] = true
	var block_ids := {}
	var block_array := blocks as Array
	for raw_block in block_array:
		if raw_block is not Dictionary:
			_registry_error = "Registry block must be a dictionary"
			return false
		var block := raw_block as Dictionary
		var block_id := String(block.get("registry_id", ""))
		if block_id == "":
			_registry_error = "Registry block missing registry_id"
			return false
		if block_ids.has(block_id):
			_registry_error = "Duplicate registry_id: %s" % block_id
			return false
		block_ids[block_id] = true
		var section_id := String(block.get("section_id", ""))
		if not section_ids.has(section_id):
			_registry_error = "Unknown section_id on %s: %s" % [block_id, section_id]
			return false
		var art_key := String(block.get("art_key", ""))
		if not GALLERY_ART_BY_KEY.has(art_key):
			_registry_error = "Unknown art_key on %s: %s" % [block_id, art_key]
			return false
		if String(block.get("display_name", "")) == "":
			_registry_error = "Block missing display_name: %s" % block_id
			return false
	return true


func _build_gallery() -> void:
	for child in get_children():
		child.queue_free()
	_sequence_entries.clear()
	_alignment_entries.clear()
	_content = null
	_selected_alignment_key = ""
	_selected_outline = null
	_status_label = null
	_card_count = 0
	_debug_group_titles.clear()
	_debug_card_names.clear()
	_registry_error = ""

	var background := ColorRect.new()
	background.name = "Background"
	background.color = Color(0.045, 0.055, 0.065, 1.0)
	background.size = CANVAS_SIZE
	add_child(background)

	_content = Control.new()
	_content.name = "GalleryContent"
	_content.size = CANVAS_SIZE
	_content.custom_minimum_size = CANVAS_SIZE
	add_child(_content)
	_apply_scroll()

	var glow := ColorRect.new()
	glow.name = "HeaderBand"
	glow.color = Color(0.12, 0.16, 0.18, 0.28)
	glow.position = Vector2(0.0, 0.0)
	glow.size = Vector2(CANVAS_SIZE.x, 88.0)
	_content.add_child(glow)

	_add_text(_content, "OG IDA Battle Block Gallery", Vector2(LEFT_MARGIN, 16.0), Vector2(420.0, 28.0), 23, Color(1.0, 0.9, 0.66))
	_status_label = _add_text(_content, "Alignment mode: drag a state, arrow nudge, Shift+arrow big nudge, R reset, S save", Vector2(LEFT_MARGIN, 48.0), Vector2(600.0, 24.0), 12, Color(0.72, 0.78, 0.82))
	_add_text(_content, "makeBlockFromStage -> changeBlock", Vector2(370.0, 20.0), Vector2(245.0, 24.0), 10, Color(0.64, 0.9, 0.78), HORIZONTAL_ALIGNMENT_RIGHT)

	var y := 98.0
	for group in _gallery_groups():
		y = _add_group(group, y)

	if not _missing_assets.is_empty():
		var missing_text := "Missing current repo art: " + ", ".join(_missing_assets)
		_add_text(_content, missing_text, Vector2(LEFT_MARGIN, CANVAS_SIZE.y - 36.0), Vector2(CANVAS_SIZE.x - LEFT_MARGIN * 2.0, 24.0), 13, Color(1.0, 0.52, 0.42))


func _add_group(group: Dictionary, y: float) -> float:
	var title := String(group.get("title", ""))
	_debug_group_titles.append(title)
	_add_text(_content, title, Vector2(LEFT_MARGIN, y), Vector2(CANVAS_SIZE.x - LEFT_MARGIN * 2.0, 26.0), 16, Color(0.9, 0.96, 1.0))
	y += 32.0
	var items: Array = group.get("items", [])
	for index in items.size():
		var row := floori(float(index) / float(COLUMN_COUNT))
		var col := index % COLUMN_COUNT
		var pos := Vector2(LEFT_MARGIN + float(col) * (CARD_SIZE.x + CARD_GAP.x), y + float(row) * (CARD_SIZE.y + CARD_GAP.y))
		_add_card(items[index], pos)
	var rows := ceili(float(items.size()) / float(COLUMN_COUNT))
	return y + float(rows) * (CARD_SIZE.y + CARD_GAP.y) + 18.0


func _add_card(item: Dictionary, pos: Vector2) -> void:
	_card_count += 1
	_debug_card_names.append(String(item.get("name", "Block")))
	var panel := PanelContainer.new()
	panel.name = _safe_node_name(String(item.get("name", "Block")))
	panel.position = pos
	panel.size = CARD_SIZE
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.082, 0.095, 0.105, 0.96), Color(0.22, 0.28, 0.3, 1.0)))
	_content.add_child(panel)

	var content := Control.new()
	content.name = "Content"
	content.custom_minimum_size = CARD_SIZE
	content.size = CARD_SIZE
	panel.add_child(content)

	var display_name := String(item.get("name", "Block"))
	var title_font := 14
	if display_name.length() > 24:
		title_font = 9
	elif display_name.length() > 18:
		title_font = 10
	elif display_name.length() > 14:
		title_font = 12
	_add_text(content, display_name, Vector2(8.0, 7.0), Vector2(CARD_SIZE.x - 16.0, 19.0), title_font, Color(1.0, 0.91, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
	_add_text(content, String(item.get("ida", "")), Vector2(8.0, 126.0), Vector2(CARD_SIZE.x - 16.0, 18.0), 9, Color(0.6, 0.68, 0.72), HORIZONTAL_ALIGNMENT_CENTER)

	var state_y := 42.0
	var x_positions := [5.0, 49.0, 93.0]
	_add_state(content, item, "idle", Vector2(x_positions[0], state_y))
	_add_state(content, item, "selected", Vector2(x_positions[1], state_y))
	_add_state(content, item, "activated", Vector2(x_positions[2], state_y))
	_add_text(content, "I", Vector2(x_positions[0], 102.0), STATE_BOX_SIZE, 9, Color(0.55, 0.62, 0.66), HORIZONTAL_ALIGNMENT_CENTER)
	_add_text(content, "S", Vector2(x_positions[1], 102.0), STATE_BOX_SIZE, 9, Color(0.95, 0.82, 0.48), HORIZONTAL_ALIGNMENT_CENTER)
	_add_text(content, "A", Vector2(x_positions[2], 102.0), STATE_BOX_SIZE, 9, Color(0.82, 0.96, 0.68), HORIZONTAL_ALIGNMENT_CENTER)


func _add_state(parent: Control, item: Dictionary, state: String, pos: Vector2) -> void:
	var holder := Control.new()
	holder.name = state.capitalize()
	holder.position = pos
	holder.size = STATE_BOX_SIZE
	holder.mouse_filter = Control.MOUSE_FILTER_STOP
	holder.focus_mode = Control.FOCUS_CLICK
	parent.add_child(holder)
	var alignment_key := _alignment_key(item, state)
	holder.gui_input.connect(_on_state_gui_input.bind(alignment_key))

	var slot := ColorRect.new()
	slot.name = "Slot"
	slot.position = Vector2(1.0, 1.0)
	slot.size = STATE_BOX_SIZE - Vector2(2.0, 2.0)
	slot.color = Color(0.022, 0.026, 0.03, 0.72)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(slot)

	var sprites: Array[Sprite2D] = []
	if state == "selected" and item.has("selected_overlay"):
		_append_sprite(holder, item.get("idle", null), sprites)
		_append_sprite(holder, item.get("selected_overlay", null), sprites, 1.12)
	else:
		var sequence_key := "%s_sequence" % state
		if item.has(sequence_key):
			var sequence: Array = item.get(sequence_key, [])
			if not sequence.is_empty():
				var sprite := _append_sprite(holder, sequence[0], sprites)
				if sprite != null:
					_sequence_entries.append({"sprite": sprite, "sequence": sequence, "speed": 3.6, "target": STATE_TARGET_SIZE})
		if sprites.is_empty():
			var spec = item.get(state, null)
			if spec == null:
				spec = item.get("idle", null)
			_append_sprite(holder, spec, sprites)

	var outline := Panel.new()
	outline.name = "SelectionOutline"
	outline.position = Vector2.ZERO
	outline.size = STATE_BOX_SIZE
	outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outline.visible = false
	outline.add_theme_stylebox_override("panel", _panel_style(Color(0, 0, 0, 0), Color(1.0, 0.86, 0.22, 1.0)))
	holder.add_child(outline)
	_alignment_entries[alignment_key] = {
		"holder": holder,
		"sprites": sprites,
		"outline": outline,
		"label": "%s %s" % [String(item.get("name", "Block")), state],
	}
	_apply_alignment_offset(alignment_key)


func _append_sprite(parent: Node, raw_spec: Variant, out_sprites: Array, extra_scale: float = 1.0) -> Sprite2D:
	var template := _template_from_spec(raw_spec)
	if template.is_empty():
		return null
	var texture := template.get("texture", null) as Texture2D
	if texture == null:
		return null
	var sprite := Sprite2D.new()
	sprite.name = "Art_%02d" % (out_sprites.size() + 1)
	sprite.texture = texture
	sprite.centered = true
	var texture_size := texture.get_size()
	var fit := STATE_TARGET_SIZE / maxf(texture_size.x, texture_size.y)
	var base_scale: Vector2 = template.get("scale", Vector2.ONE)
	sprite.scale = base_scale * fit * extra_scale
	sprite.rotation = float(template.get("rotation", 0.0))
	sprite.offset = template.get("offset", Vector2.ZERO)
	sprite.position = STATE_BOX_SIZE * 0.5
	parent.add_child(sprite)
	out_sprites.append(sprite)
	return sprite


func _update_sequence_entry(entry: Dictionary) -> void:
	var sprite := entry.get("sprite", null) as Sprite2D
	if sprite == null or not is_instance_valid(sprite):
		return
	var sequence: Array = entry.get("sequence", [])
	if sequence.is_empty():
		return
	var frame := int(floor(_time * float(entry.get("speed", 3.0)))) % sequence.size()
	var template := _template_from_spec(sequence[frame])
	if template.is_empty():
		return
	var texture := template.get("texture", null) as Texture2D
	if texture == null:
		return
	sprite.texture = texture
	var texture_size := texture.get_size()
	var fit := STATE_TARGET_SIZE / maxf(texture_size.x, texture_size.y)
	var base_scale: Vector2 = template.get("scale", Vector2.ONE)
	sprite.scale = base_scale * fit
	sprite.rotation = float(template.get("rotation", 0.0))
	sprite.offset = template.get("offset", Vector2.ZERO)


func _alignment_key(item: Dictionary, state: String) -> String:
	return "%s|%s|%s" % [
		String(item.get("name", "Block")),
		String(item.get("ida", "")),
		state,
	]


func _on_state_gui_input(event: InputEvent, alignment_key: String) -> void:
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_scroll_content(96.0)
			get_viewport().set_input_as_handled()
			return
		if button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_UP:
			_scroll_content(-96.0)
			get_viewport().set_input_as_handled()
			return
		if button.button_index != MOUSE_BUTTON_LEFT:
			return
		if button.pressed:
			_select_alignment_key(alignment_key)
			_drag_alignment_key = alignment_key
			get_viewport().set_input_as_handled()
		elif _drag_alignment_key == alignment_key:
			_drag_alignment_key = ""
			_save_alignment_offsets()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _drag_alignment_key == alignment_key:
		var motion := event as InputEventMouseMotion
		_move_alignment_offset(alignment_key, motion.relative)
		get_viewport().set_input_as_handled()


func _select_alignment_key(alignment_key: String) -> void:
	if _selected_outline != null and is_instance_valid(_selected_outline):
		_selected_outline.visible = false
	_selected_alignment_key = alignment_key
	var entry: Dictionary = _alignment_entries.get(alignment_key, {})
	_selected_outline = entry.get("outline", null) as Panel
	if _selected_outline != null:
		_selected_outline.visible = true
	_update_alignment_status()


func _scroll_content(delta: float) -> void:
	var viewport_height := get_viewport_rect().size.y
	var max_scroll := maxf(0.0, CANVAS_SIZE.y - viewport_height)
	_scroll_y = clampf(_scroll_y + delta, 0.0, max_scroll)
	_apply_scroll()


func _apply_scroll() -> void:
	if _content != null:
		_content.position = Vector2(0.0, -_scroll_y)


func _move_alignment_offset(alignment_key: String, delta: Vector2) -> void:
	var offset := _alignment_offset(alignment_key) + delta
	_set_alignment_offset(alignment_key, offset)


func _set_alignment_offset(alignment_key: String, offset: Vector2) -> void:
	_alignment_offsets[alignment_key] = {
		"x": round(offset.x),
		"y": round(offset.y),
	}
	_apply_alignment_offset(alignment_key)
	_update_alignment_status()


func _apply_alignment_offset(alignment_key: String) -> void:
	var entry: Dictionary = _alignment_entries.get(alignment_key, {})
	var sprites: Array = entry.get("sprites", [])
	var offset := _alignment_offset(alignment_key)
	for sprite_variant in sprites:
		var sprite := sprite_variant as Sprite2D
		if sprite != null and is_instance_valid(sprite):
			sprite.position = STATE_BOX_SIZE * 0.5 + offset


func _alignment_offset(alignment_key: String) -> Vector2:
	var raw_offset = _alignment_offsets.get(alignment_key, {})
	if raw_offset is Dictionary:
		var map := raw_offset as Dictionary
		return Vector2(float(map.get("x", 0.0)), float(map.get("y", 0.0)))
	return Vector2.ZERO


func _update_alignment_status() -> void:
	if _status_label == null:
		return
	if _selected_alignment_key == "":
		_status_label.text = "Alignment mode: drag a state, arrow nudge, Shift+arrow big nudge, R reset, S save"
		return
	var entry: Dictionary = _alignment_entries.get(_selected_alignment_key, {})
	var offset := _alignment_offset(_selected_alignment_key)
	_status_label.text = "%s offset (%d, %d) saved to %s" % [
		String(entry.get("label", "Selected")),
		int(offset.x),
		int(offset.y),
		ALIGNMENT_OFFSETS_PATH,
	]


func _load_alignment_offsets() -> void:
	_alignment_offsets.clear()
	if not FileAccess.file_exists(ALIGNMENT_OFFSETS_PATH):
		return
	var file := FileAccess.open(ALIGNMENT_OFFSETS_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		_alignment_offsets = (parsed as Dictionary).duplicate(true)


func _save_alignment_offsets() -> void:
	var absolute_path := ProjectSettings.globalize_path(ALIGNMENT_OFFSETS_PATH)
	DirAccess.make_dir_recursive_absolute(absolute_path.get_base_dir())
	var file := FileAccess.open(ALIGNMENT_OFFSETS_PATH, FileAccess.WRITE)
	if file == null:
		_record_missing("alignment offsets save")
		return
	file.store_string(JSON.stringify(_alignment_offsets, "\t"))


func _template_from_spec(raw_spec: Variant) -> Dictionary:
	if raw_spec == null:
		return {}
	if raw_spec is String:
		return _template_from_sprite_name(String(raw_spec))
	if raw_spec is Dictionary:
		var spec := raw_spec as Dictionary
		if spec.has("manual"):
			return _template_from_manual(spec.get("manual", {}))
		if spec.has("path"):
			return _template_from_path(String(spec.get("path", "")))
		if spec.has("placeholder"):
			return _template_from_placeholder(String(spec.get("placeholder", "?")))
		if spec.has("sprite"):
			return _template_from_sprite_name(String(spec.get("sprite", "")))
		if spec.has("scene_node"):
			return _template_from_scene_node(String(spec.get("scene_node", "")))
		if spec.has("battle_node"):
			return _template_from_battle_node(String(spec.get("battle_node", "")))
	return {}


func _template_from_placeholder(text: String) -> Dictionary:
	var key := "placeholder:%s" % text
	if _texture_cache.has(key):
		return {"texture": _texture_cache[key], "scale": Vector2.ONE, "rotation": 0.0, "offset": Vector2.ZERO}
	var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.08, 0.095, 0.105, 1.0))
	for y in range(6, 58):
		for x in range(6, 58):
			if x < 8 or x > 55 or y < 8 or y > 55:
				image.set_pixel(x, y, Color(0.9, 0.55, 0.25, 1.0))
	var texture := ImageTexture.create_from_image(image)
	_texture_cache[key] = texture
	return {"texture": texture, "scale": Vector2.ONE, "rotation": 0.0, "offset": Vector2.ZERO}


func _template_from_path(path: String) -> Dictionary:
	if path == "":
		return {}
	if _texture_cache.has(path):
		return {"texture": _texture_cache[path], "scale": Vector2.ONE, "rotation": 0.0, "offset": Vector2.ZERO}
	var texture := load(path) as Texture2D
	if texture == null:
		_record_missing(path)
		return {}
	_texture_cache[path] = texture
	return {"texture": texture, "scale": Vector2.ONE, "rotation": 0.0, "offset": Vector2.ZERO}


func _template_from_sprite_name(sprite_name: String) -> Dictionary:
	if sprite_name == "":
		return {}
	if _texture_cache.has(sprite_name):
		return {"texture": _texture_cache[sprite_name], "scale": Vector2.ONE, "rotation": 0.0, "offset": Vector2.ZERO}
	if not _sprite_defs.has(sprite_name):
		_record_missing(sprite_name)
		return {}
	var entry := _sprite_defs[sprite_name] as Dictionary
	var rect_data = entry.get("rect", {})
	if rect_data is not Dictionary:
		_record_missing(sprite_name)
		return {}
	var sheet := _sheet_for_source(String(entry.get("source_texture", "")))
	if sheet == null:
		_record_missing("%s sheet" % sprite_name)
		return {}
	var rect := _rect_from_map(rect_data as Dictionary)
	var texture := _atlas_texture(sheet, rect)
	_texture_cache[sprite_name] = texture
	var offset := _offset_from_entry(entry)
	return {"texture": texture, "scale": Vector2.ONE, "rotation": 0.0, "offset": offset}


func _template_from_manual(raw_manual: Variant) -> Dictionary:
	if raw_manual is not Dictionary:
		return {}
	var manual := raw_manual as Dictionary
	var source := String(manual.get("source", ""))
	var path := String(manual.get("path", ""))
	var sheet: Texture2D = null
	if path != "":
		sheet = load(path) as Texture2D
	else:
		sheet = _sheet_for_source(source)
	if sheet == null:
		_record_missing("manual:%s" % source)
		return {}
	var rect_values: Array = manual.get("rect", [])
	if rect_values.size() < 4:
		_record_missing("manual:%s rect" % source)
		return {}
	var rect := Rect2(float(rect_values[0]), float(rect_values[1]), float(rect_values[2]), float(rect_values[3]))
	return {
		"texture": _atlas_texture(sheet, rect),
		"scale": Vector2.ONE,
		"rotation": deg_to_rad(float(manual.get("rotation_degrees", 0.0))),
		"offset": Vector2.ZERO,
	}


func _template_from_scene_node(node_path: String) -> Dictionary:
	if _scene_template_cache.has(node_path):
		return _scene_template_cache[node_path].duplicate(true)
	var root := BLOCK_TYPE_TEMPLATE_SCENE.instantiate()
	if root == null:
		_record_missing("block_type:%s" % node_path)
		return {}
	var sprite := root.get_node_or_null(node_path) as Sprite2D
	if sprite == null:
		root.free()
		_record_missing("block_type:%s" % node_path)
		return {}
	var template := {
		"texture": sprite.texture,
		"scale": sprite.scale,
		"rotation": sprite.rotation,
		"offset": sprite.offset,
	}
	root.free()
	_scene_template_cache[node_path] = template.duplicate(true)
	return template


func _template_from_battle_node(node_path: String) -> Dictionary:
	if _battle_template_cache.has(node_path):
		return _battle_template_cache[node_path].duplicate(true)
	var root := BATTLE_TEMPLATE_SCENE.instantiate()
	if root == null:
		_record_missing("battle:%s" % node_path)
		return {}
	var sprite := root.get_node_or_null(node_path) as Sprite2D
	if sprite == null:
		root.free()
		_record_missing("battle:%s" % node_path)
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


func _load_sprite_defs() -> void:
	_sprite_defs.clear()
	for path in RECOVERED_ATLAS_JSON_PATHS:
		if not FileAccess.file_exists(path):
			continue
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			continue
		var parsed = JSON.parse_string(file.get_as_text())
		if parsed is not Dictionary:
			continue
		var sprites = (parsed as Dictionary).get("sprites", [])
		if sprites is not Array:
			continue
		for entry_variant in sprites:
			if entry_variant is not Dictionary:
				continue
			var entry := entry_variant as Dictionary
			var sprite_name := String(entry.get("sprite_name", ""))
			if sprite_name != "":
				_sprite_defs[sprite_name] = entry


func _sheet_for_source(source_name: String) -> Texture2D:
	if _sheet_cache.has(source_name):
		return _sheet_cache[source_name] as Texture2D
	var path := String(SHEET_BY_SOURCE_NAME.get(source_name, ""))
	if path == "":
		return null
	var texture := load(path) as Texture2D
	if texture != null:
		_sheet_cache[source_name] = texture
	return texture


func _atlas_texture(sheet: Texture2D, rect: Rect2) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = rect
	atlas.filter_clip = true
	return atlas


func _rect_from_map(rect_map: Dictionary) -> Rect2:
	return Rect2(
		float(rect_map.get("x", 0.0)),
		float(rect_map.get("y", 0.0)),
		float(rect_map.get("w", 0.0)),
		float(rect_map.get("h", 0.0))
	)


func _offset_from_entry(entry: Dictionary) -> Vector2:
	var offset_map = entry.get("offset", {})
	if offset_map is Dictionary:
		return Vector2(float(offset_map.get("x", 0.0)), float(offset_map.get("y", 0.0))) * 0.04
	return Vector2.ZERO


func _record_missing(key: String) -> void:
	if key == "":
		return
	if not _missing_assets.has(key):
		_missing_assets.append(key)


func _safe_node_name(raw_name: String) -> String:
	var cleaned := ""
	for index in raw_name.length():
		var character := raw_name.substr(index, 1)
		if character.is_valid_identifier() or character.is_valid_int():
			cleaned += character
		elif character == " " or character == "/" or character == "-":
			cleaned += "_"
	if cleaned == "":
		return "Block"
	return cleaned


func _add_text(parent: Control, text: String, pos: Vector2, text_size: Vector2, font_size: int, color: Color, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.position = pos
	label.size = text_size
	label.text = text
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.add_theme_font_override("font", BATTLE_FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _panel_style(bg: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	style.content_margin_left = 0.0
	style.content_margin_right = 0.0
	style.content_margin_top = 0.0
	style.content_margin_bottom = 0.0
	return style
