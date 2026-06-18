extends SceneTree

const OUTPUT_DIR := "res://ref/assets/og_gimmick_crops"
const DARK_THRESHOLD := 38

const CROPS := [
	{"name": "lock_plate.png", "source": "res://ref/assets/og_ida_gimmick_art_2026_05_08_block.png", "rect": Rect2i(0, 55, 130, 118)},
	{"name": "ivy.png", "source": "res://ref/assets/og_ida_gimmick_art_2026_05_08_block.png", "rect": Rect2i(135, 55, 124, 118)},
	{"name": "ice.png", "source": "res://ref/assets/og_ida_gimmick_art_2026_05_08_block.png", "rect": Rect2i(270, 60, 118, 110)},
	{"name": "door_blue.png", "source": "res://ref/assets/og_ida_gimmick_art_2026_05_08_block.png", "rect": Rect2i(400, 58, 116, 112)},
	{"name": "bone_skull.png", "source": "res://ref/assets/og_ida_gimmick_art_2026_05_08_block.png", "rect": Rect2i(526, 55, 116, 124)},
	{"name": "eye_red.png", "source": "res://ref/assets/og_ida_gimmick_art_2026_05_08_block.png", "rect": Rect2i(658, 58, 118, 88)},
	{"name": "double_x2.png", "source": "res://ref/assets/og_ida_gimmick_art_2026_05_08_block2.png", "rect": Rect2i(2, 40, 118, 124)},
	{"name": "eye_purple.png", "source": "res://ref/assets/og_ida_gimmick_art_2026_05_08_block2.png", "rect": Rect2i(140, 38, 124, 124)},
	{"name": "pipe_gate.png", "source": "res://ref/assets/og_ida_gimmick_art_2026_05_08_block2.png", "rect": Rect2i(282, 42, 112, 118)},
	{"name": "portal_blue.png", "source": "res://ref/assets/og_ida_gimmick_art_2026_05_08_block2.png", "rect": Rect2i(412, 38, 104, 128)},
	{"name": "door_gray.png", "source": "res://ref/assets/og_ida_gimmick_art_2026_05_08_block3.png", "rect": Rect2i(4, 42, 118, 118)},
	{"name": "shift_cyan.png", "source": "res://ref/assets/og_ida_gimmick_art_2026_05_08_block3.png", "rect": Rect2i(140, 44, 124, 122)},
	{"name": "pipe_barrel.png", "source": "res://ref/assets/og_ida_gimmick_art_2026_05_08_block3.png", "rect": Rect2i(280, 42, 116, 126)},
	{"name": "bone_pile.png", "source": "res://ref/assets/og_ida_gimmick_art_2026_05_08_block3.png", "rect": Rect2i(410, 40, 116, 126)},
]


func _initialize() -> void:
	var output_abs := ProjectSettings.globalize_path(OUTPUT_DIR)
	DirAccess.make_dir_recursive_absolute(output_abs)
	var written := 0
	for crop in CROPS:
		var source_path := String(crop.get("source", ""))
		var image := Image.load_from_file(source_path)
		if image == null or image.is_empty():
			push_error("Failed to load %s" % source_path)
			quit(1)
			return
		var region := image.get_region(crop.get("rect", Rect2i()))
		_remove_sheet_background(region)
		var out_path := "%s/%s" % [OUTPUT_DIR, String(crop.get("name", ""))]
		var err := region.save_png(out_path)
		if err != OK:
			push_error("Failed to save %s (%s)" % [out_path, err])
			quit(1)
			return
		written += 1
	print("OG_GIMMICK_CROPS_OK count=%d dir=%s" % [written, output_abs])
	quit(0)


func _remove_sheet_background(image: Image) -> void:
	for y in image.get_height():
		for x in image.get_width():
			var color := image.get_pixel(x, y)
			var max_channel := maxi(maxi(int(color.r8), int(color.g8)), int(color.b8))
			if max_channel <= DARK_THRESHOLD:
				color.a = 0.0
				image.set_pixel(x, y, color)
