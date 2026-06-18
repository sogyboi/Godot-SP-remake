## Block Atlas Viewer V2 — Animation Preview + Full Static Gallery
##
## Standalone Node2D script that dynamically builds:
##   1. TOP SECTION: Animation preview panel with cycling sprite animations
##   2. BOTTOM SECTION: Static gallery of all 296 pre-computed sprite regions
## Controls: Left-click drag to pan, scroll wheel to zoom.
extends Node2D

# ---------------------------------------------------------------------------
# Constants
# ---------------------------------------------------------------------------

const ATLAS_PATHS: Dictionary = {
	"block.png": "res://ref/sprites/block.png",
	"block2.png": "res://ref/sprites/block2.png",
	"block3.png": "res://ref/sprites/block3.png",
}

const JSON_PATH: String = "res://ref/assets/block_reconstructed_parsed.json"

# Source texture name -> atlas file name
const SOURCE_TO_ATLAS: Dictionary = {
	"block_0.png": "block.png",
	"block_1.png": "block.png",
	"block_2.png": "block2.png",
	"fx_block_0.png": "block.png",
	"fx_block_1.png": "block2.png",
	"fx_attack_2.png": "block2.png",
}

const RAINBOW_SPIN_SPEED: float = TAU * 0.22

# Animation preview cell layout
const CELL_W: float = 120.0
const CELL_H: float = 140.0
const CELL_PAD: float = 8.0
const PANEL_Y_START: float = 0.0
const LABEL_FONT_SIZE: int = 10
const CELL_COLS: int = 8  # cells per row in preview panel

# Static gallery layout
const GALLERY_CELL_W: float = 80.0
const GALLERY_CELL_H: float = 100.0
const GALLERY_PAD: float = 6.0
const GALLERY_COLS: int = 12
const GALLERY_LABEL_SIZE: int = 8

# Pan / zoom
const ZOOM_MIN: float = 0.2
const ZOOM_MAX: float = 5.0
const ZOOM_STEP: float = 0.1

# ---------------------------------------------------------------------------
# Pre-computed atlas regions
# ---------------------------------------------------------------------------

const REGIONS_BLOCK: Array = [
	Rect2(526,10,117,95), Rect2(650,4,115,101), Rect2(776,6,109,67), Rect2(502,78,17,17), Rect2(986,46,17,17), Rect2(650,110,111,99), Rect2(770,80,113,103), Rect2(2,134,119,107), Rect2(140,134,119,105), Rect2(262,130,119,107), Rect2(402,134,115,87), Rect2(524,124,113,101), Rect2(890,122,109,67), Rect2(766,186,97,69), Rect2(882,194,107,105), Rect2(526,230,107,103), Rect2(642,214,107,103), Rect2(12,246,103,69), Rect2(126,244,117,105), Rect2(262,244,119,103), Rect2(386,244,107,103), Rect2(756,260,107,105), Rect2(870,304,105,69), Rect2(980,304,41,59), Rect2(4,324,115,105), Rect2(124,354,107,107), Rect2(248,352,107,103), Rect2(360,352,109,95), Rect2(500,340,107,95), Rect2(752,370,105,107), Rect2(980,368,41,57), Rect2(4,434,107,107), Rect2(612,432,103,97), Rect2(972,430,41,57), Rect2(116,466,99,99), Rect2(236,462,99,99), Rect2(362,454,99,97), Rect2(476,440,99,93), Rect2(722,486,97,85), Rect2(826,482,29,55), Rect2(864,486,95,85), Rect2(966,492,51,79), Rect2(6,546,97,99), Rect2(342,558,95,87), Rect2(482,540,53,51), Rect2(582,534,97,83), Rect2(110,572,93,85), Rect2(222,566,95,87), Rect2(468,598,47,37), Rect2(542,578,25,51), Rect2(690,580,93,73), Rect2(790,578,65,65), Rect2(860,578,99,69), Rect2(966,576,51,43), Rect2(588,624,49,37), Rect2(962,624,59,41), Rect2(2,648,99,87), Rect2(134,664,37,17), Rect2(212,678,17,19), Rect2(358,654,17,17), Rect2(444,642,93,65), Rect2(646,678,21,35), Rect2(672,660,93,77), Rect2(790,650,65,63), Rect2(864,654,89,89), Rect2(960,670,59,41), Rect2(340,712,23,31), Rect2(424,714,83,85), Rect2(516,714,39,57), Rect2(560,718,89,87), Rect2(572,680,27,31), Rect2(960,716,57,39), Rect2(4,742,89,67), Rect2(98,754,77,57), Rect2(180,732,17,19), Rect2(236,756,67,67), Rect2(308,748,87,87), Rect2(652,742,89,87), Rect2(772,720,81,89), Rect2(860,752,93,67), Rect2(516,776,39,59), Rect2(958,762,63,79), Rect2(2,814,77,79), Rect2(82,816,75,77), Rect2(222,828,65,65), Rect2(400,804,87,89), Rect2(558,808,85,85), Rect2(654,838,23,33), Rect2(744,812,85,85), Rect2(832,824,71,73), Rect2(162,840,55,55), Rect2(294,840,63,65), Rect2(492,840,59,53), Rect2(702,878,19,35), Rect2(906,844,81,75), Rect2(4,898,81,75), Rect2(90,900,65,75), Rect2(160,900,73,75), Rect2(558,896,83,77), Rect2(662,886,39,29), Rect2(812,900,75,83), Rect2(646,920,77,79), Rect2(730,920,77,79), Rect2(892,924,73,79), Rect2(4,978,57,39),
]

const REGIONS_BLOCK2: Array = [
	Rect2(182,10,143,137), Rect2(346,14,135,131), Rect2(506,18,125,119), Rect2(652,22,153,123), Rect2(728,4,17,17), Rect2(810,4,159,135), Rect2(974,4,45,95), Rect2(60,64,49,37), Rect2(974,104,47,77), Rect2(810,144,145,137), Rect2(108,178,19,19), Rect2(150,162,129,75), Rect2(296,162,119,117), Rect2(422,160,63,77), Rect2(496,198,35,51), Rect2(508,168,23,25), Rect2(592,174,33,29), Rect2(652,196,73,51), Rect2(674,162,23,33), Rect2(752,170,39,33), Rect2(958,184,61,91), Rect2(4,208,21,21), Rect2(612,210,27,31), Rect2(754,228,27,51), Rect2(164,254,53,27), Rect2(238,252,35,41), Rect2(424,242,39,83), Rect2(548,262,43,29), Rect2(666,256,25,35), Rect2(698,250,21,21), Rect2(710,272,21,19), Rect2(960,278,53,93), Rect2(14,318,89,97), Rect2(136,298,127,121), Rect2(292,292,119,121), Rect2(474,294,115,111), Rect2(602,294,119,107), Rect2(726,294,57,59), Rect2(800,288,119,157), Rect2(926,286,25,25), Rect2(728,356,53,55), Rect2(926,376,95,107), Rect2(140,424,95,151), Rect2(240,424,41,33), Rect2(286,426,117,101), Rect2(416,410,107,101), Rect2(602,406,119,105), Rect2(6,452,105,109), Rect2(726,450,109,103), Rect2(838,450,21,97), Rect2(898,450,23,97), Rect2(408,518,95,89), Rect2(530,514,113,99), Rect2(646,514,75,93), Rect2(924,490,97,93), Rect2(240,532,91,91), Rect2(840,554,81,95), Rect2(4,580,127,117), Rect2(136,582,91,91), Rect2(728,560,95,95), Rect2(924,588,97,93), Rect2(232,628,89,89), Rect2(336,610,91,91), Rect2(430,610,93,93), Rect2(530,620,87,85), Rect2(648,612,71,81), Rect2(136,678,89,89), Rect2(726,662,95,95), Rect2(828,652,93,95), Rect2(4,700,91,89), Rect2(326,706,87,87), Rect2(418,706,87,87), Rect2(510,710,87,87), Rect2(622,698,87,87), Rect2(924,684,95,95), Rect2(230,720,87,89), Rect2(826,752,91,91), Rect2(4,792,87,89), Rect2(100,770,87,89), Rect2(414,798,85,87), Rect2(602,790,87,89), Rect2(714,762,87,87), Rect2(926,786,93,93), Rect2(192,826,85,73), Rect2(322,800,87,83), Rect2(504,802,85,41), Rect2(96,864,85,85), Rect2(504,850,85,39), Rect2(694,856,87,83), Rect2(806,846,87,89), Rect2(4,886,85,85), Rect2(184,908,23,75), Rect2(244,906,27,79), Rect2(282,888,85,87), Rect2(370,888,87,83), Rect2(594,882,85,37), Rect2(898,884,87,89), Rect2(594,934,85,35), Rect2(786,940,89,75),
]

const REGIONS_BLOCK3: Array = [
	Rect2(14,8,153,163), Rect2(176,6,89,121), Rect2(284,16,99,99), Rect2(402,6,81,115), Rect2(490,6,101,111), Rect2(596,10,83,97), Rect2(688,4,75,97), Rect2(862,4,91,79), Rect2(620,112,89,97), Rect2(716,110,89,93), Rect2(862,90,89,77), Rect2(176,136,17,43), Rect2(202,136,29,25), Rect2(246,134,35,37), Rect2(286,134,27,29), Rect2(326,140,19,21), Rect2(410,132,101,111), Rect2(518,130,95,95), Rect2(12,190,143,147), Rect2(168,186,111,121), Rect2(324,176,23,19), Rect2(822,170,75,79), Rect2(904,174,75,61), Rect2(282,218,23,23), Rect2(384,214,21,21), Rect2(516,232,73,63), Rect2(596,232,73,61), Rect2(674,214,91,79), Rect2(330,278,27,23), Rect2(370,258,27,21), Rect2(412,248,75,43), Rect2(824,256,65,73), Rect2(900,242,79,73), Rect2(168,316,35,27), Rect2(210,314,23,27), Rect2(242,314,41,19), Rect2(372,306,101,113), Rect2(480,302,89,109), Rect2(576,300,97,101), Rect2(680,302,83,91), Rect2(50,350,23,21), Rect2(142,348,123,127), Rect2(268,342,101,113), Rect2(6,394,25,19), Rect2(374,426,99,113), Rect2(476,418,97,111), Rect2(666,404,97,97), Rect2(56,456,27,25), Rect2(98,440,29,19), Rect2(268,462,101,113), Rect2(18,496,107,107), Rect2(142,482,119,121), Rect2(620,510,79,95), Rect2(704,506,83,87), Rect2(434,546,97,113), Rect2(338,584,91,93), Rect2(726,598,81,87), Rect2(8,620,71,61), Rect2(130,620,33,19), Rect2(174,620,67,57), Rect2(250,608,83,71), Rect2(84,652,17,27), Rect2(128,658,17,23), Rect2(530,670,111,107), Rect2(10,688,175,187), Rect2(286,688,21,117), Rect2(312,684,17,117), Rect2(382,684,37,119), Rect2(422,684,101,113), Rect2(644,704,87,75), Rect2(734,688,85,87), Rect2(540,782,93,91), Rect2(638,784,89,89), Rect2(732,782,79,89), Rect2(816,780,81,81), Rect2(196,812,37,41), Rect2(288,812,75,61), Rect2(372,808,75,63), Rect2(454,804,81,69), Rect2(238,856,41,19), Rect2(520,878,101,113), Rect2(740,876,79,85), Rect2(14,882,135,133), Rect2(160,880,125,129), Rect2(292,882,43,113), Rect2(340,882,57,115), Rect2(406,886,103,101), Rect2(624,914,21,25), Rect2(718,914,17,23), Rect2(626,948,31,21), Rect2(706,948,25,25), Rect2(668,972,31,19),
]

# Grouping prefix rules (order matters — more specific prefixes first)
const GROUP_PREFIXES: Array = [
	["block_sword_power", "Double Sword"],
	["block_glow_sword_power", "Double Sword"],
	["block_sword", "Sword"],
	["block_glow_sword", "Sword"],
	["block_bomb_power", "Bomb Power/Dynamite"],
	["block_glow_bomb_power", "Bomb Power/Dynamite"],
	["block_bomb", "Bomb"],
	["block_glow_bomb", "Bomb"],
	["block_arrow_power", "Triple Arrow"],
	["block_glow_arrow_power", "Triple Arrow"],
	["block_arrow", "Arrow"],
	["block_glow_bow", "Arrow"],
	["block_potion_power", "Adv Potion"],
	["block_glow_potion_power", "Adv Potion"],
	["block_potion", "Potion"],
	["block_glow_potion", "Potion"],
	["block_hammer", "Hammer"],
	["block_glow_hammer", "Hammer"],
	["block_skull", "Skull/Bone"],
	["block_bone", "Skull/Bone"],
	["block_holywater", "Holy Water"],
	["block_devilholywater", "Holy Water"],
	["block_devil", "Devil Timer"],
	["block_brush", "Paint/Brush"],
	["block_glow_brush", "Paint/Brush"],
	["block_blackhole", "Black Hole"],
	["block_bubble", "Bubble"],
	["block_ghost", "Ghost"],
	["block_ignition", "Ignition"],
	["block_glow_ignition", "Ignition"],
	["block_ivy", "Ivy"],
	["block_wood", "Wood"],
	["block_rainbow", "Rainbow"],
	["block_ring", "Ring Overlay"],
	["block_move", "Moveable/Shift"],
	["block_change", "Eye/Change"],
	["block_canon", "Cannon"],
	["block_smog", "Smoke"],
	["block_door", "Door"],
	["block_x", "X/Iron"],
	["lock_block", "Lock"],
	["block_anchor", "Anchor"],
	["block_num", "Countdown"],
	["block_random", "Random"],
	["block_glow", "Glow/Selection"],
	["block_fa", "Face Battle"],
	["block_red", "Red"],
	["block_blue", "Blue"],
	["block_green", "Green"],
	["block_yellow", "Yellow"],
]

# ---------------------------------------------------------------------------
# Animation definitions  (name, frame_names[], interval, special_type)
# special_type: "swap" (cycle frames), "glow_toggle" (base+glow blink),
#               "rotate" (continuous spin), "combo" (base + overlay ring),
#               "scale_ping" (self-scale oscillation)
# ---------------------------------------------------------------------------

# Each entry: [label, [sprite_names], interval_sec, special_type]
# For swap: just cycles through sprite names as AtlasTexture frames.
# For glow_toggle: first sprite is idle base, second is glow overlay toggled.
# For rotate: single sprite, rotated continuously.
# For combo: first is base, second is overlay drawn on top.
# For scale_ping: single sprite oscillating scale.

var _anim_defs: Array = []

# ---------------------------------------------------------------------------
# Runtime state
# ---------------------------------------------------------------------------

var _camera: Camera2D
var _panning: bool = false
var _pan_start: Vector2 = Vector2.ZERO
var _cam_start: Vector2 = Vector2.ZERO

# Loaded textures (atlas file name -> Texture2D)
var _atlas_textures: Dictionary = {}

# Parsed sprite data: sprite_name -> { atlas_file, rect: Rect2, offset: Vector2, rotated: bool }
var _named_sprites: Dictionary = {}

# Animation runtime: Array of dictionaries
# { sprite: Sprite2D, frames: [AtlasTexture], interval: float, timer: float, idx: int, type: String }
var _anim_runners: Array = []
# Special: rainbow rotation
var _rainbow_sprite: Sprite2D = null
# Special: scale ping (bubble)
var _bubble_sprite: Sprite2D = null
var _bubble_timer: float = 0.0
# Ring overlay combos
var _ring_combos: Array = []  # [{ base: Sprite2D, overlay: Sprite2D }]
# Glow toggle combos


# Layout tracking
var _gallery_y_start: float = 0.0

# ---------------------------------------------------------------------------
# Lifecycle
# ---------------------------------------------------------------------------

func _ready() -> void:
	# Load atlas textures
	_load_atlases()

	# Parse JSON sprite name map
	_load_named_sprites()

	# Build animation definitions
	_build_anim_defs()

	# Set up camera for pan/zoom
	_setup_camera()

	# Build animation preview panel (top)
	_build_animation_panel()

	# Build static gallery (bottom)
	_build_static_gallery()

func _process(delta: float) -> void:
	_update_animations(delta)

func _unhandled_input(event: InputEvent) -> void:
	# Left-click drag panning
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_panning = true
				_pan_start = event.position
				_cam_start = _camera.position
			else:
				_panning = false
		# Scroll wheel zoom
		if event.pressed:
			var zoom_delta: float = 0.0
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				zoom_delta = ZOOM_STEP
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				zoom_delta = -ZOOM_STEP
			if zoom_delta != 0.0:
				var new_zoom: float = clampf(_camera.zoom.x + zoom_delta, ZOOM_MIN, ZOOM_MAX)
				_camera.zoom = Vector2(new_zoom, new_zoom)
	if event is InputEventMouseMotion and _panning:
		var delta_pos: Vector2 = (event.position - _pan_start) / _camera.zoom
		_camera.position = _cam_start - delta_pos

# ---------------------------------------------------------------------------
# Atlas & JSON loading
# ---------------------------------------------------------------------------

func _load_atlases() -> void:
	for atlas_name in ATLAS_PATHS:
		var tex: Texture2D = load(ATLAS_PATHS[atlas_name])
		if tex:
			_atlas_textures[atlas_name] = tex
		else:
			push_warning("Failed to load atlas: %s" % ATLAS_PATHS[atlas_name])

func _load_named_sprites() -> void:
	if not FileAccess.file_exists(JSON_PATH):
		push_warning("JSON not found: %s" % JSON_PATH)
		return
	var file := FileAccess.open(JSON_PATH, FileAccess.READ)
	if file == null:
		push_warning("Cannot open JSON: %s" % JSON_PATH)
		return
	var text: String = file.get_as_text()
	file.close()
	var json := JSON.new()
	var err := json.parse(text)
	if err != OK:
		push_warning("JSON parse error: %s" % json.get_error_message())
		return
	var data: Dictionary = json.data
	if not data.has("sprites"):
		push_warning("JSON missing 'sprites' array")
		return
	var sprites_arr: Array = data["sprites"]
	for entry in sprites_arr:
		var sname: String = entry.get("sprite_name", "")
		var src_tex: String = entry.get("source_texture", "")
		var rect_data: Dictionary = entry.get("rect", {})
		var offset_data: Variant = entry.get("offset", {"x": 0, "y": 0})
		var rotated: bool = entry.get("rotated", false)
		if sname.is_empty() or rect_data.is_empty():
			continue
		var atlas_file: String = SOURCE_TO_ATLAS.get(src_tex, "")
		if atlas_file.is_empty():
			continue
		var rx: float = float(rect_data.get("x", 0))
		var ry: float = float(rect_data.get("y", 0))
		var rw: float = float(rect_data.get("w", 0))
		var rh: float = float(rect_data.get("h", 0))
		var ox: float = 0.0
		var oy: float = 0.0
		if offset_data is Dictionary:
			ox = float(offset_data.get("x", 0))
			oy = float(offset_data.get("y", 0))
		elif offset_data is Array and offset_data.size() >= 2:
			ox = float(offset_data[0])
			oy = float(offset_data[1])
		_named_sprites[sname] = {
			"atlas_file": atlas_file,
			"rect": Rect2(rx, ry, rw, rh),
			"offset": Vector2(ox, oy),
			"rotated": rotated,
		}

# ---------------------------------------------------------------------------
# AtlasTexture helpers
# ---------------------------------------------------------------------------

## Create an AtlasTexture from a named sprite entry. Returns null if not found.
func _make_atlas_tex_for_name(sprite_name: String) -> AtlasTexture:
	if not _named_sprites.has(sprite_name):
		return null
	var info: Dictionary = _named_sprites[sprite_name]
	var atlas_file: String = info["atlas_file"]
	if not _atlas_textures.has(atlas_file):
		return null
	var atex := AtlasTexture.new()
	atex.atlas = _atlas_textures[atlas_file]
	atex.region = info["rect"]
	# offset could be applied but let's keep it simple
	return atex

## Create an AtlasTexture from atlas file + region rect directly.
func _make_atlas_tex(atlas_file: String, region: Rect2) -> AtlasTexture:
	if not _atlas_textures.has(atlas_file):
		return null
	var atex := AtlasTexture.new()
	atex.atlas = _atlas_textures[atlas_file]
	atex.region = region
	return atex

# ---------------------------------------------------------------------------
# Camera setup
# ---------------------------------------------------------------------------

func _setup_camera() -> void:
	_camera = Camera2D.new()
	_camera.name = "Camera2D"
	_camera.zoom = Vector2(0.8, 0.8)
	_camera.position = Vector2(640, 0)
	add_child(_camera)

# ---------------------------------------------------------------------------
# Animation definitions builder
# ---------------------------------------------------------------------------

func _build_anim_defs() -> void:
	# [label, [sprite_names], interval, type]
	_anim_defs = [
		# 1. Sword
		["Sword Cycle", ["block_sword.png", "block_glow_sword.png", "block_sword_actived.png"], 0.5, "swap"],
		# 2. Double Sword
		["Dbl Sword Cycle", ["block_sword_power.png", "block_glow_sword_power.png", "block_sword_power_actived.png"], 0.5, "swap"],
		# 3. Bomb
		["Bomb Cycle", ["block_bomb.png", "block_glow_bomb.png", "block_bomb_actived.png"], 0.5, "swap"],
		# 4. Dynamite
		["Dynamite Cycle", ["block_bomb_power.png", "block_glow_bomb_power.png", "block_bomb_power_actived.png"], 0.5, "swap"],
		# 5. Potion
		["Potion Cycle", ["block_potion.png", "block_glow_potion.png", "block_potion_actived.png"], 0.5, "swap"],
		# 6. Adv Potion
		["Adv Potion", ["block_potion_power.png", "block_glow_potion_power.png", "block_potion_power_actived.png"], 0.5, "swap"],
		# 7. Arrow
		["Arrow Cycle", ["block_arrow.png", "block_glow_bow.png", "block_arrow_actived.png"], 0.5, "swap"],
		# 8. Triple Arrow
		["Triple Arrow", ["block_arrow_power.png", "block_glow_arrow_power.png", "block_arrow_power_actived.png"], 0.5, "swap"],
		# 9. Moveable
		["Moveable", ["block_move.png", "block_move_on.png", "block_move_off.png"], 0.5, "swap"],
		# 10. Eye/Change (skip template %d, use numbered variants)
		["Eye/Change", ["block_change_eye.png", "block_change_eyeball.png", "block_change0.png"], 0.4, "swap"],
		# 11. Bone Cycle (skip template, use bone4 as sub)
		["Skull/Bone", ["block_skull.png", "block_bone4.png", "block_bone0.png"], 0.6, "swap"],
		# 12. Door
		["Door Anim", ["block_door_ani0.png"], 0.3, "swap"],
		# 13. Devil Timer
		["Devil Timer", ["block_devil0.png", "block_devil1.png", "block_devil_eff0.png"], 0.3, "swap"],
		# 14. Ignition
		["Ignition", ["block_ignition0.png", "block_ignition_actived.png"], 0.3, "swap"],
		# 15. Black Hole
		["Black Hole", ["block_blackhole.png", "block_blackhole_lightning_0.png"], 0.4, "swap"],
		# 16-19. Face Battles
		["Face Red", ["block_fa_r.png", "block_fa_r_on.png", "block_fa_r_hit0.png"], 0.4, "swap"],
		["Face Blue", ["block_fa_b.png", "block_fa_b_on.png", "block_fa_b_hit0.png"], 0.4, "swap"],
		["Face Green", ["block_fa_g.png", "block_fa_g_on.png", "block_fa_g_hit0.png"], 0.4, "swap"],
		["Face Yellow", ["block_fa_y.png", "block_fa_y_on.png", "block_fa_y_hit0.png"], 0.4, "swap"],
		# 20. Cannon
		["Cannon", ["block_canon_base.png", "block_canon_1.png"], 0.5, "swap"],
		# 21. Rainbow (special rotation)
		["Rainbow Spin", ["block_rainbow.png"], 0.0, "rotate"],
		# 22. Holy Water
		["Holy Water", ["block_holywater.png", "block_devilholywater.png"], 0.6, "swap"],
		# 23. Bubble (scale ping)
		["Bubble", ["block_bubble.png"], 0.0, "scale_ping"],
	]

# ---------------------------------------------------------------------------
# Animation panel builder
# ---------------------------------------------------------------------------

func _build_animation_panel() -> void:
	var panel_root := Node2D.new()
	panel_root.name = "AnimationPanel"
	add_child(panel_root)

	# Dark background for the panel
	var rows: int = ceili(float(_anim_defs.size()) / CELL_COLS)
	var panel_h: float = rows * (CELL_H + CELL_PAD) + 60.0
	_draw_panel_bg(panel_root, panel_h)

	# Title label
	var title := _create_label("Animation Preview Panel", Vector2(16, 8), 16, Color.WHITE)
	panel_root.add_child(title)

	# Build each animation cell
	for i in _anim_defs.size():
		var def: Array = _anim_defs[i]
		var label: String = def[0]
		var frame_names: Array = def[1]
		var interval: float = def[2]
		var anim_type: String = def[3]

		var col: int = i % CELL_COLS
		var row: int = floori(float(i) / float(CELL_COLS))
		var cx: float = col * (CELL_W + CELL_PAD) + CELL_PAD + 8.0
		var cy: float = row * (CELL_H + CELL_PAD) + 40.0

		var cell := Node2D.new()
		cell.position = Vector2(cx, cy)
		panel_root.add_child(cell)

		# Cell background
		var _cell_bg := _create_rect_sprite(cell, Vector2(CELL_W, CELL_H), Color(0.15, 0.15, 0.2, 0.8))

		# Label at top of cell
		var lbl := _create_label(label, Vector2(4, 2), LABEL_FONT_SIZE, Color.YELLOW)
		cell.add_child(lbl)

		# Sub-label with frame count
		var sub_lbl := _create_label("%d frames" % frame_names.size(), Vector2(4, CELL_H - 14), LABEL_FONT_SIZE - 2, Color(0.6, 0.6, 0.7))
		cell.add_child(sub_lbl)

		# Build frames
		var frames: Array[AtlasTexture] = []
		for sname in frame_names:
			var atex := _make_atlas_tex_for_name(sname)
			if atex:
				frames.append(atex)

		if frames.is_empty():
			# Put a "missing" label
			var miss := _create_label("(no sprites)", Vector2(10, 60), LABEL_FONT_SIZE, Color.RED)
			cell.add_child(miss)
			continue

		match anim_type:
			"swap":
				_create_swap_animation(cell, frames, interval)
			"rotate":
				_create_rotate_animation(cell, frames)
			"scale_ping":
				_create_scale_ping_animation(cell, frames)

	# Record where the gallery section starts
	var total_anim_rows: int = ceili(float(_anim_defs.size()) / CELL_COLS)
	_gallery_y_start = total_anim_rows * (CELL_H + CELL_PAD) + 80.0

	# Build ring overlay combo cells (24th set: Ring on colored blocks)
	_build_ring_overlay_cells(panel_root)

func _create_swap_animation(parent: Node2D, frames: Array[AtlasTexture], interval: float) -> void:
	var spr := Sprite2D.new()
	spr.texture = frames[0]
	spr.position = Vector2(CELL_W * 0.5, CELL_H * 0.5 + 6)
	# Scale down large sprites to fit cell
	var scale_factor := _calc_fit_scale(frames[0], Vector2(CELL_W - 10, CELL_H - 30))
	spr.scale = Vector2(scale_factor, scale_factor)
	parent.add_child(spr)

	_anim_runners.append({
		"sprite": spr,
		"frames": frames,
		"interval": interval,
		"timer": 0.0,
		"idx": 0,
		"type": "swap",
	})

func _create_rotate_animation(parent: Node2D, frames: Array[AtlasTexture]) -> void:
	var spr := Sprite2D.new()
	spr.texture = frames[0]
	spr.position = Vector2(CELL_W * 0.5, CELL_H * 0.5 + 6)
	var scale_factor := _calc_fit_scale(frames[0], Vector2(CELL_W - 10, CELL_H - 30))
	spr.scale = Vector2(scale_factor, scale_factor)
	parent.add_child(spr)
	_rainbow_sprite = spr

func _create_scale_ping_animation(parent: Node2D, frames: Array[AtlasTexture]) -> void:
	var spr := Sprite2D.new()
	spr.texture = frames[0]
	spr.position = Vector2(CELL_W * 0.5, CELL_H * 0.5 + 6)
	var scale_factor := _calc_fit_scale(frames[0], Vector2(CELL_W - 10, CELL_H - 30))
	spr.scale = Vector2(scale_factor, scale_factor)
	parent.add_child(spr)
	_bubble_sprite = spr

## Build ring overlay combo cells for the animation panel.
func _build_ring_overlay_cells(panel_root: Node2D) -> void:
	var pairs: Array = [
		["Ring + Red", "block_red.png", "block_ring_red.png"],
		["Ring + Blue", "block_blue.png", "block_ring_blue.png"],
		["Ring + Green", "block_green.png", "block_ring_green.png"],
		["Ring + Yellow", "block_yellow.png", "block_ring_yellow.png"],
	]
	var base_idx: int = _anim_defs.size()
	for i in pairs.size():
		var pair: Array = pairs[i]
		var idx: int = base_idx + i
		var col: int = idx % CELL_COLS
		var row: int = floori(float(idx) / float(CELL_COLS))
		var cx: float = col * (CELL_W + CELL_PAD) + CELL_PAD + 8.0
		var cy: float = row * (CELL_H + CELL_PAD) + 40.0

		var cell := Node2D.new()
		cell.position = Vector2(cx, cy)
		panel_root.add_child(cell)

		# Cell bg
		var _cell_bg := _create_rect_sprite(cell, Vector2(CELL_W, CELL_H), Color(0.15, 0.15, 0.2, 0.8))
		var lbl := _create_label(pair[0], Vector2(4, 2), LABEL_FONT_SIZE, Color.YELLOW)
		cell.add_child(lbl)

		var base_tex := _make_atlas_tex_for_name(pair[1])
		var overlay_tex := _make_atlas_tex_for_name(pair[2])
		if base_tex and overlay_tex:
			var base_spr := Sprite2D.new()
			base_spr.texture = base_tex
			base_spr.position = Vector2(CELL_W * 0.5, CELL_H * 0.5 + 6)
			var sf := _calc_fit_scale(base_tex, Vector2(CELL_W - 10, CELL_H - 30))
			base_spr.scale = Vector2(sf, sf)
			cell.add_child(base_spr)
			var overlay_spr := Sprite2D.new()
			overlay_spr.texture = overlay_tex
			overlay_spr.position = base_spr.position
			overlay_spr.scale = base_spr.scale
			cell.add_child(overlay_spr)
			_ring_combos.append({"base": base_spr, "overlay": overlay_spr})
		else:
			var miss := _create_label("(missing)", Vector2(10, 60), LABEL_FONT_SIZE, Color.RED)
			cell.add_child(miss)

## Calculate uniform scale to fit a texture into a target box.
func _calc_fit_scale(tex: AtlasTexture, target: Vector2) -> float:
	if tex == null or tex.get_size() == Vector2.ZERO:
		return 1.0
	var tex_size := tex.get_size()
	var sx: float = target.x / tex_size.x
	var sy: float = target.y / tex_size.y
	return minf(minf(sx, sy), 1.0)  # don't upscale beyond 1.0

# ---------------------------------------------------------------------------
# Animation update loop
# ---------------------------------------------------------------------------

func _update_animations(delta: float) -> void:
	# Swap animations
	for runner in _anim_runners:
		if runner["type"] != "swap":
			continue
		runner["timer"] += delta
		if runner["timer"] >= runner["interval"]:
			runner["timer"] -= runner["interval"]
			runner["idx"] = (runner["idx"] + 1) % runner["frames"].size()
			runner["sprite"].texture = runner["frames"][runner["idx"]]

	# Rainbow rotation
	if _rainbow_sprite:
		_rainbow_sprite.rotation += RAINBOW_SPIN_SPEED * delta

	# Bubble scale ping-pong
	if _bubble_sprite:
		_bubble_timer += delta
		var t: float = sin(_bubble_timer * 3.0) * 0.15 + 1.0
		# Recalc base scale from texture
		var sf := _calc_fit_scale(_bubble_sprite.texture as AtlasTexture, Vector2(CELL_W - 10, CELL_H - 30))
		_bubble_sprite.scale = Vector2(sf * t, sf * t)

	# Ring overlay combos (pulse overlay opacity)
	for combo in _ring_combos:
		var overlay: Sprite2D = combo["overlay"]
		var pulse: float = (sin(Time.get_ticks_msec() * 0.003) + 1.0) * 0.5
		overlay.modulate.a = pulse

# ---------------------------------------------------------------------------
# Static gallery builder
# ---------------------------------------------------------------------------

func _build_static_gallery() -> void:
	var gallery_root := Node2D.new()
	gallery_root.name = "StaticGallery"
	gallery_root.position.y = _gallery_y_start
	add_child(gallery_root)

	# Section title
	var title := _create_label("Static Sprite Gallery — All 296 Pre-computed Regions", Vector2(16, 0), 14, Color.WHITE)
	gallery_root.add_child(title)

	# Build grouped sprite list from JSON data
	var groups: Dictionary = {}  # group_name -> Array of { name, atlas, region_idx }
	var ungrouped: Array = []

	# Collect all sprites from named_sprites
	for sname in _named_sprites:
		var info: Dictionary = _named_sprites[sname]
		var group := _get_group_for_name(sname)
		if group.is_empty():
			ungrouped.append({"name": sname, "atlas": info["atlas_file"], "rect": info["rect"]})
		else:
			if not groups.has(group):
				groups[group] = []
			groups[group].append({"name": sname, "atlas": info["atlas_file"], "rect": info["rect"]})

	# Also add pre-computed regions with their index labels
	# Block.png regions
	for i in REGIONS_BLOCK.size():
		var r: Rect2 = REGIONS_BLOCK[i]
		var item := {"name": "block[%d]" % i, "atlas": "block.png", "rect": r}
		ungrouped.append(item)

	# Block2.png regions
	for i in REGIONS_BLOCK2.size():
		var r: Rect2 = REGIONS_BLOCK2[i]
		var item := {"name": "block2[%d]" % i, "atlas": "block2.png", "rect": r}
		ungrouped.append(item)

	# Block3.png regions
	for i in REGIONS_BLOCK3.size():
		var r: Rect2 = REGIONS_BLOCK3[i]
		var item := {"name": "block3[%d]" % i, "atlas": "block3.png", "rect": r}
		ungrouped.append(item)

	# Layout groups first, then ungrouped
	var cursor := Vector2(8, 30)
	cursor = _layout_group_list(gallery_root, groups, cursor)

	# Separator
	var sep_label := _create_label("--- Unmatched / Pre-computed Regions ---", Vector2(cursor.x, cursor.y), 11, Color.ORANGE)
	gallery_root.add_child(sep_label)
	cursor.y += 20

	# Layout ungrouped in grid
	cursor = _layout_sprite_list(gallery_root, ungrouped, cursor)

func _layout_group_list(parent: Node2D, groups: Dictionary, start: Vector2) -> Vector2:
	var cursor := start
	# Sort group keys for deterministic order
	var group_names: Array = groups.keys()
	group_names.sort()

	for gname in group_names:
		var items: Array = groups[gname]
		if items.is_empty():
			continue

		# Group header
		var header := _create_label("▸ %s (%d)" % [gname, items.size()], Vector2(8, cursor.y), 12, Color.CYAN)
		parent.add_child(header)
		cursor.y += 18

		# Layout items in grid
		cursor = _layout_sprite_list(parent, items, cursor)
		cursor.y += 8  # extra spacing after group

	return cursor

func _layout_sprite_list(parent: Node2D, items: Array, start: Vector2) -> Vector2:
	var cursor := start
	var col: int = 0
	var row_start_y: float = cursor.y
	var _max_row_h: float = GALLERY_CELL_H

	for i in items.size():
		var item: Dictionary = items[i]
		var sname: String = item["name"]
		var atlas_name: String = item["atlas"]
		var region: Rect2 = item["rect"]

		# Wrap to next row if needed
		var item_x: float = col * (GALLERY_CELL_W + GALLERY_PAD) + 8.0
		if item_x + GALLERY_CELL_W > GALLERY_COLS * (GALLERY_CELL_W + GALLERY_PAD):
			col = 0
			item_x = 8.0
			cursor.y += GALLERY_CELL_H + GALLERY_PAD
			row_start_y = cursor.y

		# Create AtlasTexture
		var atex := _make_atlas_tex(atlas_name, region)
		if atex == null:
			col += 1
			continue

		# Create sprite
		var cell_node := Node2D.new()
		cell_node.position = Vector2(item_x, row_start_y)
		parent.add_child(cell_node)

		# Sprite
		var spr := Sprite2D.new()
		spr.texture = atex
		var fit_scale := _calc_gallery_scale(atex)
		spr.scale = Vector2(fit_scale, fit_scale)
		spr.position = Vector2(GALLERY_CELL_W * 0.5, GALLERY_CELL_H * 0.4)
		cell_node.add_child(spr)

		# Name label
		var short_name := sname.replace(".png", "")
		if short_name.length() > 18:
			short_name = short_name.substr(0, 18) + ".."
		var name_lbl := _create_label(short_name, Vector2(2, GALLERY_CELL_H - 14), GALLERY_LABEL_SIZE, Color(0.8, 0.8, 0.8))
		cell_node.add_child(name_lbl)

		# Atlas coords label
		var coord_lbl := _create_label(
			"(%d,%d)" % [int(region.position.x), int(region.position.y)],
			Vector2(2, GALLERY_CELL_H - 4),
			GALLERY_LABEL_SIZE - 1,
			Color(0.5, 0.5, 0.6)
		)
		cell_node.add_child(coord_lbl)

		col += 1
		if col >= GALLERY_COLS:
			col = 0
			cursor.y += GALLERY_CELL_H + GALLERY_PAD

	# If we ended mid-row, advance
	if col > 0:
		cursor.y += GALLERY_CELL_H + GALLERY_PAD

	return cursor

func _calc_gallery_scale(tex: AtlasTexture) -> float:
	if tex == null or tex.get_size() == Vector2.ZERO:
		return 1.0
	var tex_size := tex.get_size()
	var target := Vector2(GALLERY_CELL_W - 4, GALLERY_CELL_H * 0.7)
	var sx: float = target.x / tex_size.x
	var sy: float = target.y / tex_size.y
	return minf(minf(sx, sy), 1.5)  # allow slight upscale for small sprites

## Determine group name for a sprite based on prefix rules.
func _get_group_for_name(sname: String) -> String:
	for rule in GROUP_PREFIXES:
		var prefix: String = rule[0]
		var group: String = rule[1]
		if sname.begins_with(prefix):
			return group
	return ""

# ---------------------------------------------------------------------------
# Visual helper: dark panel background
# ---------------------------------------------------------------------------

func _draw_panel_bg(parent: Node2D, height: float) -> void:
	# We'll use a ColorRect-like approach with Sprite2D + 1px white texture scaled
	# But simpler: create a MeshInstance or just use _draw via a custom node.
	# For simplicity, create a Sprite2D with a 1x1 white texture colored dark.
	var bg := _create_rect_sprite(parent, Vector2(2000, height), Color(0.08, 0.08, 0.12, 0.9))
	bg.position = Vector2(800, height * 0.5)

## Create a flat colored rectangle sprite using a generated 1x1 texture.
func _create_rect_sprite(parent: Node2D, size: Vector2, color: Color) -> Sprite2D:
	var spr := Sprite2D.new()
	var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	img.set_pixel(0, 0, color)
	var tex := ImageTexture.create_from_image(img)
	spr.texture = tex
	spr.scale = size
	spr.centered = false
	spr.z_index = -1
	if parent:
		parent.add_child(spr)
	return spr

## Create a simple Label node (using Godot built-in).
func _create_label(text: String, pos: Vector2, font_size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.position = pos
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl
