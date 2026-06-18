extends Node2D
## Block Atlas Viewer — displays every sprite from the 3 block atlas sheets,
## grouped by block family, with labels, pan (click-drag) and zoom (scroll wheel).
## Regions are pre-computed; names are resolved from the recovered SDT JSON.

# ── Atlas sheets ─────────────────────────────────────────────────────────────
const ATLAS_PATHS := {
	"block.png":  "res://ref/sprites/block.png",
	"block2.png": "res://ref/sprites/block2.png",
	"block3.png": "res://ref/sprites/block3.png",
}

# ── Recovered SDT JSON ──────────────────────────────────────────────────────
const PARSED_JSON_PATHS := [
	"res://ref/assets/block_reconstructed_parsed.json",
	"res://ref/assets/medium/puzzle_parsed.json",
	"res://ref/assets/medium/hellboss_parsed.json",
]

# Source texture name → atlas filename
const SOURCE_TO_ATLAS := {
	"block_0.png":   "block.png",
	"block_1.png":   "block.png",
	"block_2.png":   "block2.png",
	"fx_block_0.png": "block.png",
	"fx_block_1.png": "block2.png",
	"fx_attack_2.png": "block2.png",
	"block.png":     "block.png",
	"block2.png":    "block2.png",
	"block3.png":    "block3.png",
}

# ── Layout ──────────────────────────────────────────────────────────────────
const CELL_W := 110.0
const CELL_H := 120.0
const SECTION_GAP := 32.0
const ATLAS_COLORS := {
	"block.png":  Color(0.92, 0.78, 0.42),
	"block2.png": Color(0.48, 0.82, 0.96),
	"block3.png": Color(0.88, 0.52, 0.72),
}

# ── Pre-computed regions ────────────────────────────────────────────────────
const REGIONS_BLOCK := [
	Rect2(526,10,117,95), Rect2(650,4,115,101), Rect2(776,6,109,67),
	Rect2(502,78,17,17), Rect2(986,46,17,17), Rect2(650,110,111,99),
	Rect2(770,80,113,103), Rect2(2,134,119,107), Rect2(140,134,119,105),
	Rect2(262,130,119,107), Rect2(402,134,115,87), Rect2(524,124,113,101),
	Rect2(890,122,109,67), Rect2(766,186,97,69), Rect2(882,194,107,105),
	Rect2(526,230,107,103), Rect2(642,214,107,103), Rect2(12,246,103,69),
	Rect2(126,244,117,105), Rect2(262,244,119,103), Rect2(386,244,107,103),
	Rect2(756,260,107,105), Rect2(870,304,105,69), Rect2(980,304,41,59),
	Rect2(4,324,115,105), Rect2(124,354,107,107), Rect2(248,352,107,103),
	Rect2(360,352,109,95), Rect2(500,340,107,95), Rect2(752,370,105,107),
	Rect2(980,368,41,57), Rect2(4,434,107,107), Rect2(612,432,103,97),
	Rect2(972,430,41,57), Rect2(116,466,99,99), Rect2(236,462,99,99),
	Rect2(362,454,99,97), Rect2(476,440,99,93), Rect2(722,486,97,85),
	Rect2(826,482,29,55), Rect2(864,486,95,85), Rect2(966,492,51,79),
	Rect2(6,546,97,99), Rect2(342,558,95,87), Rect2(482,540,53,51),
	Rect2(582,534,97,83), Rect2(110,572,93,85), Rect2(222,566,95,87),
	Rect2(468,598,47,37), Rect2(542,578,25,51), Rect2(690,580,93,73),
	Rect2(790,578,65,65), Rect2(860,578,99,69), Rect2(966,576,51,43),
	Rect2(588,624,49,37), Rect2(962,624,59,41), Rect2(2,648,99,87),
	Rect2(134,664,37,17), Rect2(212,678,17,19), Rect2(358,654,17,17),
	Rect2(444,642,93,65), Rect2(646,678,21,35), Rect2(672,660,93,77),
	Rect2(790,650,65,63), Rect2(864,654,89,89), Rect2(960,670,59,41),
	Rect2(340,712,23,31), Rect2(424,714,83,85), Rect2(516,714,39,57),
	Rect2(560,718,89,87), Rect2(572,680,27,31), Rect2(960,716,57,39),
	Rect2(4,742,89,67), Rect2(98,754,77,57), Rect2(180,732,17,19),
	Rect2(236,756,67,67), Rect2(308,748,87,87), Rect2(652,742,89,87),
	Rect2(772,720,81,89), Rect2(860,752,93,67), Rect2(516,776,39,59),
	Rect2(958,762,63,79), Rect2(2,814,77,79), Rect2(82,816,75,77),
	Rect2(222,828,65,65), Rect2(400,804,87,89), Rect2(558,808,85,85),
	Rect2(654,838,23,33), Rect2(744,812,85,85), Rect2(832,824,71,73),
	Rect2(162,840,55,55), Rect2(294,840,63,65), Rect2(492,840,59,53),
	Rect2(702,878,19,35), Rect2(906,844,81,75), Rect2(4,898,81,75),
	Rect2(90,900,65,75), Rect2(160,900,73,75), Rect2(558,896,83,77),
	Rect2(662,886,39,29), Rect2(812,900,75,83), Rect2(646,920,77,79),
	Rect2(730,920,77,79), Rect2(892,924,73,79), Rect2(4,978,57,39),
]

const REGIONS_BLOCK2 := [
	Rect2(182,10,143,137), Rect2(346,14,135,131), Rect2(506,18,125,119),
	Rect2(652,22,153,123), Rect2(728,4,17,17), Rect2(810,4,159,135),
	Rect2(974,4,45,95), Rect2(60,64,49,37), Rect2(974,104,47,77),
	Rect2(810,144,145,137), Rect2(108,178,19,19), Rect2(150,162,129,75),
	Rect2(296,162,119,117), Rect2(422,160,63,77), Rect2(496,198,35,51),
	Rect2(508,168,23,25), Rect2(592,174,33,29), Rect2(652,196,73,51),
	Rect2(674,162,23,33), Rect2(752,170,39,33), Rect2(958,184,61,91),
	Rect2(4,208,21,21), Rect2(612,210,27,31), Rect2(754,228,27,51),
	Rect2(164,254,53,27), Rect2(238,252,35,41), Rect2(424,242,39,83),
	Rect2(548,262,43,29), Rect2(666,256,25,35), Rect2(698,250,21,21),
	Rect2(710,272,21,19), Rect2(960,278,53,93), Rect2(14,318,89,97),
	Rect2(136,298,127,121), Rect2(292,292,119,121), Rect2(474,294,115,111),
	Rect2(602,294,119,107), Rect2(726,294,57,59), Rect2(800,288,119,157),
	Rect2(926,286,25,25), Rect2(728,356,53,55), Rect2(926,376,95,107),
	Rect2(140,424,95,151), Rect2(240,424,41,33), Rect2(286,426,117,101),
	Rect2(416,410,107,101), Rect2(602,406,119,105), Rect2(6,452,105,109),
	Rect2(726,450,109,103), Rect2(838,450,21,97), Rect2(898,450,23,97),
	Rect2(408,518,95,89), Rect2(530,514,113,99), Rect2(646,514,75,93),
	Rect2(924,490,97,93), Rect2(240,532,91,91), Rect2(840,554,81,95),
	Rect2(4,580,127,117), Rect2(136,582,91,91), Rect2(728,560,95,95),
	Rect2(924,588,97,93), Rect2(232,628,89,89), Rect2(336,610,91,91),
	Rect2(430,610,93,93), Rect2(530,620,87,85), Rect2(648,612,71,81),
	Rect2(136,678,89,89), Rect2(726,662,95,95), Rect2(828,652,93,95),
	Rect2(4,700,91,89), Rect2(326,706,87,87), Rect2(418,706,87,87),
	Rect2(510,710,87,87), Rect2(622,698,87,87), Rect2(924,684,95,95),
	Rect2(230,720,87,89), Rect2(826,752,91,91), Rect2(4,792,87,89),
	Rect2(100,770,87,89), Rect2(414,798,85,87), Rect2(602,790,87,89),
	Rect2(714,762,87,87), Rect2(926,786,93,93), Rect2(192,826,85,73),
	Rect2(322,800,87,83), Rect2(504,802,85,41), Rect2(96,864,85,85),
	Rect2(504,850,85,39), Rect2(694,856,87,83), Rect2(806,846,87,89),
	Rect2(4,886,85,85), Rect2(184,908,23,75), Rect2(244,906,27,79),
	Rect2(282,888,85,87), Rect2(370,888,87,83), Rect2(594,882,85,37),
	Rect2(898,884,87,89), Rect2(594,934,85,35), Rect2(786,940,89,75),
]

const REGIONS_BLOCK3 := [
	Rect2(14,8,153,163), Rect2(176,6,89,121), Rect2(284,16,99,99),
	Rect2(402,6,81,115), Rect2(490,6,101,111), Rect2(596,10,83,97),
	Rect2(688,4,75,97), Rect2(862,4,91,79), Rect2(620,112,89,97),
	Rect2(716,110,89,93), Rect2(862,90,89,77), Rect2(176,136,17,43),
	Rect2(202,136,29,25), Rect2(246,134,35,37), Rect2(286,134,27,29),
	Rect2(326,140,19,21), Rect2(410,132,101,111), Rect2(518,130,95,95),
	Rect2(12,190,143,147), Rect2(168,186,111,121), Rect2(324,176,23,19),
	Rect2(822,170,75,79), Rect2(904,174,75,61), Rect2(282,218,23,23),
	Rect2(384,214,21,21), Rect2(516,232,73,63), Rect2(596,232,73,61),
	Rect2(674,214,91,79), Rect2(330,278,27,23), Rect2(370,258,27,21),
	Rect2(412,248,75,43), Rect2(824,256,65,73), Rect2(900,242,79,73),
	Rect2(168,316,35,27), Rect2(210,314,23,27), Rect2(242,314,41,19),
	Rect2(372,306,101,113), Rect2(480,302,89,109), Rect2(576,300,97,101),
	Rect2(680,302,83,91), Rect2(50,350,23,21), Rect2(142,348,123,127),
	Rect2(268,342,101,113), Rect2(6,394,25,19), Rect2(374,426,99,113),
	Rect2(476,418,97,111), Rect2(666,404,97,97), Rect2(56,456,27,25),
	Rect2(98,440,29,19), Rect2(268,462,101,113), Rect2(18,496,107,107),
	Rect2(142,482,119,121), Rect2(620,510,79,95), Rect2(704,506,83,87),
	Rect2(434,546,97,113), Rect2(338,584,91,93), Rect2(726,598,81,87),
	Rect2(8,620,71,61), Rect2(130,620,33,19), Rect2(174,620,67,57),
	Rect2(250,608,83,71), Rect2(84,652,17,27), Rect2(128,658,17,23),
	Rect2(530,670,111,107), Rect2(10,688,175,187), Rect2(286,688,21,117),
	Rect2(312,684,17,117), Rect2(382,684,37,119), Rect2(422,684,101,113),
	Rect2(644,704,87,75), Rect2(734,688,85,87), Rect2(540,782,93,91),
	Rect2(638,784,89,89), Rect2(732,782,79,89), Rect2(816,780,81,81),
	Rect2(196,812,37,41), Rect2(288,812,75,61), Rect2(372,808,75,63),
	Rect2(454,804,81,69), Rect2(238,856,41,19), Rect2(520,878,101,113),
	Rect2(740,876,79,85), Rect2(14,882,135,133), Rect2(160,880,125,129),
	Rect2(292,882,43,113), Rect2(340,882,57,115), Rect2(406,886,103,101),
	Rect2(624,914,21,25), Rect2(718,914,17,23), Rect2(626,948,31,21),
	Rect2(706,948,25,25), Rect2(668,972,31,19),
]

# ── Grouping: prefix → friendly name ────────────────────────────────────────
const GROUP_PREFIXES := [
	["block_red", "Red"],
	["block_blue", "Blue"],
	["block_green", "Green"],
	["block_yellow", "Yellow"],
	["block_rainbow", "Rainbow"],
	["block_sword_power", "Double Sword"],
	["block_sword", "Sword"],
	["block_bomb_power", "Bomb Power / Dynamite"],
	["block_bomb", "Bomb"],
	["block_arrow_power", "Triple Arrow"],
	["block_arrow", "Arrow"],
	["block_potion_power", "Adv Potion"],
	["block_potion", "Potion"],
	["block_hammer", "Hammer"],
	["block_skull", "Skull / Bone"],
	["block_bone", "Skull / Bone"],
	["block_holywater", "Holy Water"],
	["block_devil", "Devil Timer"],
	["block_brush", "Paint / Brush"],
	["block_blackhole", "Black Hole"],
	["block_bubble", "Bubble"],
	["block_ghost", "Ghost"],
	["block_ignition", "Ignition"],
	["block_ivy", "Ivy"],
	["block_wood", "Wood"],
	["block_move", "Moveable / Shift"],
	["block_change", "Eye / Change"],
	["block_canon", "Cannon"],
	["block_smog", "Smoke"],
	["block_door", "Door"],
	["block_x", "X / Iron"],
	["lock_block", "Lock"],
	["block_anchor", "Anchor"],
	["block_num", "Countdown"],
	["block_random", "Random"],
	["block_ring", "Ring Overlay"],
	["block_glow", "Glow / Selection"],
	["block_fa", "Face Battle"],
]

# ── Internal ────────────────────────────────────────────────────────────────
var _camera: Camera2D
var _atlas_textures: Dictionary = {}
var _named_sprites: Dictionary = {}  # sprite_name → {atlas, rect}


func _ready() -> void:
	_camera = Camera2D.new()
	_camera.name = "Camera"
	_camera.zoom = Vector2(0.55, 0.55)
	_camera.position = Vector2(500, 600)
	add_child(_camera)

	# Add background
	var bg := ColorRect.new()
	bg.name = "BG"
	bg.color = Color(0.04, 0.05, 0.06)
	bg.size = Vector2(8000, 12000)
	bg.position = Vector2(-2000, -1000)
	bg.z_index = -10
	add_child(bg)

	for atlas_name in ATLAS_PATHS:
		var t := load(ATLAS_PATHS[atlas_name]) as Texture2D
		if t:
			_atlas_textures[atlas_name] = t

	_load_named_sprites()
	_draw_gallery()


func _load_named_sprites() -> void:
	for json_path in PARSED_JSON_PATHS:
		if not FileAccess.file_exists(json_path):
			continue
		var file := FileAccess.open(json_path, FileAccess.READ)
		if file == null:
			continue
		var parsed = JSON.parse_string(file.get_as_text())
		if parsed is not Dictionary:
			continue
		var sprites_data: Array = parsed.get("sprites", [])
		for entry_v in sprites_data:
			if entry_v is not Dictionary:
				continue
			var entry := entry_v as Dictionary
			var sname := String(entry.get("sprite_name", ""))
			if sname == "" or "%" in sname:
				continue
			var source := String(entry.get("source_texture", ""))
			var atlas_name := SOURCE_TO_ATLAS.get(source, "") as String
			if atlas_name == "":
				continue
			var rect_map = entry.get("rect", {})
			if rect_map is not Dictionary:
				continue
			var r := Rect2(
				float(rect_map.get("x", 0)), float(rect_map.get("y", 0)),
				float(rect_map.get("w", 0)), float(rect_map.get("h", 0)))
			if r.size.x < 4 or r.size.y < 4:
				continue
			if not _named_sprites.has(sname + "|" + atlas_name):
				_named_sprites[sname + "|" + atlas_name] = r


func _find_name_for_region(atlas_name: String, rect: Rect2) -> String:
	# Find the closest named sprite by center proximity
	var best_name := ""
	var best_dist := 9999.0
	var center := rect.get_center()
	for key in _named_sprites:
		var key_str: String = str(key)
		var parts: PackedStringArray = key_str.split("|")
		if parts.size() < 2 or parts[1] != atlas_name:
			continue
		var nr: Rect2 = _named_sprites[key]
		var dist := center.distance_to(nr.get_center())
		if dist < best_dist and dist < 20.0:
			best_dist = dist
			best_name = parts[0]
	return best_name


func _infer_group(label: String) -> String:
	var base := label.to_lower().replace(".png", "")
	for pair in GROUP_PREFIXES:
		if base.begins_with(pair[0]):
			return pair[1]
	return "Other"


func _draw_gallery() -> void:
	var all_entries: Array = []  # [{atlas, rect, label, group, index}]

	for atlas_name in ["block.png", "block2.png", "block3.png"]:
		var regions: Array
		match atlas_name:
			"block.png":  regions = REGIONS_BLOCK
			"block2.png": regions = REGIONS_BLOCK2
			"block3.png": regions = REGIONS_BLOCK3
			_: regions = []

		for i in regions.size():
			var r: Rect2 = regions[i]
			# Skip tiny noise regions
			if r.size.x < 14 and r.size.y < 14:
				continue
			var sprite_name := _find_name_for_region(atlas_name, r)
			var label := sprite_name if sprite_name != "" else "%s_%d" % [atlas_name.replace(".png",""), i]
			var group := _infer_group(label)
			all_entries.append({
				"atlas": atlas_name, "rect": r,
				"label": label, "group": group, "index": i,
			})

	# Group entries
	var group_map: Dictionary = {}
	for entry in all_entries:
		var g: String = entry["group"]
		if not group_map.has(g):
			group_map[g] = []
		group_map[g].append(entry)

	# Sort groups
	var group_order := [
		"Red", "Blue", "Green", "Yellow", "Rainbow",
		"Sword", "Double Sword", "Bomb", "Bomb Power / Dynamite",
		"Arrow", "Triple Arrow", "Potion", "Adv Potion",
		"Hammer", "Ignition", "Skull / Bone",
		"Holy Water", "Devil Timer", "Paint / Brush",
		"Black Hole", "Bubble", "Ghost", "Smoke", "Cannon",
		"Ivy", "Wood", "Moveable / Shift", "Eye / Change",
		"Door", "Lock", "X / Iron", "Glow / Selection",
		"Ring Overlay", "Anchor", "Countdown", "Face Battle",
		"Random", "Other",
	]
	var sorted_groups: Array = []
	for gn in group_order:
		if group_map.has(gn):
			sorted_groups.append(gn)
	for gn in group_map:
		if not sorted_groups.has(gn):
			sorted_groups.append(gn)

	var cursor_y := 0.0

	# Title
	add_child(_make_label("Block Atlas Viewer — %d sprites across 3 sheets" % all_entries.size(),
		Vector2(10, cursor_y), 22, Color(1.0, 0.92, 0.68)))
	cursor_y += 36.0
	add_child(_make_label("Drag to pan · Scroll to zoom", Vector2(10, cursor_y), 12, Color(0.5, 0.55, 0.6)))
	cursor_y += 30.0

	# For each atlas, draw a faint background reference and its regions by group
	for atlas_name in ["block.png", "block2.png", "block3.png"]:
		var atlas_color: Color = ATLAS_COLORS.get(atlas_name, Color.WHITE)

		# Atlas header
		add_child(_make_label("═══  %s  ═══" % atlas_name,
			Vector2(10, cursor_y), 16, atlas_color))
		cursor_y += 6.0

		# Gather groups for this atlas
		var atlas_groups: Array = []
		for gn in sorted_groups:
			var items: Array = group_map.get(gn, [])
			var atlas_items: Array = items.filter(func(e): return e["atlas"] == atlas_name)
			if not atlas_items.is_empty():
				atlas_groups.append({"name": gn, "items": atlas_items})

		var cols := 9
		for gdata in atlas_groups:
			var gname: String = gdata["name"]
			var items: Array = gdata["items"]
			var rows := ceili(float(items.size()) / float(cols))
			var group_w := float(cols) * CELL_W + 12.0
			var group_h := float(rows) * CELL_H + 24.0

			# Group background
			var bg_panel := ColorRect.new()
			bg_panel.position = Vector2(6, cursor_y + 18)
			bg_panel.size = Vector2(group_w, group_h)
			bg_panel.color = Color(0.06, 0.075, 0.09, 0.75)
			add_child(bg_panel)

			# Group label
			add_child(_make_label("▸ %s  (%d)" % [gname, items.size()],
				Vector2(14, cursor_y), 13, Color(0.88, 0.92, 0.96)))
			cursor_y += 22.0

			# Place cells
			for i in items.size():
				var row: int = floori(float(i) / float(cols))
				var col: int = i - row * cols
				var cx := 14.0 + float(col) * CELL_W
				var cy := cursor_y + float(row) * CELL_H
				_add_cell(items[i], Vector2(cx, cy))

			cursor_y += group_h + 8.0

		cursor_y += SECTION_GAP


func _add_cell(entry: Dictionary, pos: Vector2) -> void:
	var atlas_name: String = entry["atlas"]
	var rect: Rect2 = entry["rect"]
	var label: String = entry["label"]
	var tex: Texture2D = _atlas_textures.get(atlas_name)
	if tex == null:
		return

	# AtlasTexture
	var atl := AtlasTexture.new()
	atl.atlas = tex
	atl.region = rect
	atl.filter_clip = true

	# Sprite
	var sprite := Sprite2D.new()
	sprite.texture = atl
	sprite.centered = true
	var ts := atl.get_size()
	var fit := minf(CELL_W * 0.65, CELL_H * 0.6) / maxf(ts.x, ts.y)
	sprite.scale = Vector2(fit, fit)
	sprite.position = pos + Vector2(CELL_W * 0.5, CELL_H * 0.35)
	add_child(sprite)

	# Name label
	var display := label.replace(".png", "")
	if display.length() > 22:
		display = display.substr(0, 19) + "..."
	var color: Color = ATLAS_COLORS.get(atlas_name, Color(0.6, 0.6, 0.6))
	var name_lbl := Label.new()
	name_lbl.text = display
	name_lbl.position = pos + Vector2(1, CELL_H - 28)
	name_lbl.add_theme_font_size_override("font_size", 7)
	name_lbl.add_theme_color_override("font_color", color)
	name_lbl.clip_text = true
	name_lbl.custom_minimum_size = Vector2(CELL_W - 2, 14)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(name_lbl)

	# Coord label
	var coord := "(%d,%d %dx%d)" % [int(rect.position.x), int(rect.position.y), int(rect.size.x), int(rect.size.y)]
	var coord_lbl := Label.new()
	coord_lbl.text = coord
	coord_lbl.position = pos + Vector2(1, CELL_H - 16)
	coord_lbl.add_theme_font_size_override("font_size", 6)
	coord_lbl.add_theme_color_override("font_color", Color(0.38, 0.42, 0.46))
	coord_lbl.clip_text = true
	coord_lbl.custom_minimum_size = Vector2(CELL_W - 2, 12)
	coord_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(coord_lbl)


func _make_label(text: String, pos: Vector2, font_size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.position = pos
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl


# ── Input ───────────────────────────────────────────────────────────────────

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				var new_zoom := (_camera.zoom * 1.15)
				_camera.zoom = Vector2(minf(new_zoom.x, 5.0), minf(new_zoom.y, 5.0))
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				var new_zoom := (_camera.zoom / 1.15)
				_camera.zoom = Vector2(maxf(new_zoom.x, 0.08), maxf(new_zoom.y, 0.08))
			elif mb.button_index == MOUSE_BUTTON_MIDDLE or mb.button_index == MOUSE_BUTTON_LEFT:
				Input.set_default_cursor_shape(Input.CURSOR_DRAG)
		elif mb.button_index == MOUSE_BUTTON_MIDDLE or mb.button_index == MOUSE_BUTTON_LEFT:
			Input.set_default_cursor_shape(Input.CURSOR_ARROW)

	if event is InputEventMouseMotion:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_camera.position -= (event as InputEventMouseMotion).relative / _camera.zoom
