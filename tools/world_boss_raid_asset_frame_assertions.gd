extends SceneTree

const ATLAS_REQUIREMENTS := {
	"devil": {
		"image": "res://ref/assets/medium/devil.png",
		"frames": "res://ref/assets/medium/devil_parsed.json",
		"sprites": ["devil_stage.png", "devil_stage_over.png", "devil_warning.png"],
	},
	"puzzle": {
		"image": "res://ref/assets/medium/puzzle.png",
		"frames": "res://ref/assets/medium/puzzle_parsed.json",
		"sprites": ["hellboss_rank_damage.png", "hellboss_rank_block.png", "fever_crash1.png", "fever_crash2.png", "fever_crash3.png", "fever_crash4.png"],
	},
	"join": {
		"image": "res://ref/assets/medium/join.png",
		"frames": "res://ref/assets/medium/join_parsed.json",
		"sprites": ["joinbox6.png"],
	},
	"quest": {
		"image": "res://ref/assets/medium/quest.png",
		"frames": "res://ref/assets/medium/quest_parsed.json",
		"sprites": ["boss_hit_effect.png"],
	},
	"effect": {
		"image": "res://ref/assets/medium/effect.png",
		"frames": "res://ref/assets/medium/effect_parsed.json",
		"sprites": ["effect_circle_0.png", "effectimg_1.png"],
	},
	"result": {
		"image": "res://ref/assets/medium/result.png",
		"frames": "res://ref/assets/medium/result_parsed.json",
		"sprites": ["item_stat_box.png", "moneybag.png", "effectcoin0.png"],
	},
	"hellboss": {
		"image": "res://ref/assets/medium/hellboss.png",
		"frames": "res://ref/assets/medium/hellboss_parsed.json",
		"sprites": ["hell_boss_bg.png", "hellbosshpbox0.png", "hellbosshpbox1.png"],
	},
	"hellgate": {
		"image": "res://ref/assets/medium/hellgate.png",
		"frames": "res://ref/assets/medium/hellgate_parsed.json",
		"sprites": ["hell_monster_bg.png", "hell_time.png", "hell_time_end.png"],
	},
	"bossraid": {
		"image": "res://ref/assets/medium/bossraid.png",
		"frames": "res://ref/assets/medium/bossraid_parsed.json",
		"sprites": ["boss_stat_box.png"],
	},
	"bossclear": {
		"image": "res://ref/assets/medium/bossclear.png",
		"frames": "res://ref/assets/medium/bossclear_parsed.json",
		"sprites": ["boss_clear_bg.png", "boss_clear_img.png"],
	},
	"locallabel_en": {
		"image": "res://ref/assets/medium/locallabel_en.png",
		"frames": "res://ref/assets/medium/locallabel_en_parsed.json",
		"sprites": ["party_att.png", "party_hp.png"],
	},
}

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	for atlas_id in ATLAS_REQUIREMENTS.keys():
		_check_atlas(str(atlas_id), ATLAS_REQUIREMENTS[atlas_id])
	if _failures.is_empty():
		print("WORLD_BOSS_RAID_ASSET_FRAME_ASSERTIONS_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("WORLD_BOSS_RAID_ASSET_FRAME_ASSERTIONS_FAIL")
	quit(1)


func _check_atlas(atlas_id: String, requirement: Dictionary) -> void:
	var image_path := str(requirement.get("image", ""))
	var frame_path := str(requirement.get("frames", ""))
	if not ResourceLoader.exists(image_path):
		_fail("%s atlas image is missing: %s" % [atlas_id, image_path])
	if not FileAccess.file_exists(frame_path):
		_fail("%s parsed frame file is missing: %s" % [atlas_id, frame_path])
		return
	var sprite_names := _read_sprite_names(frame_path)
	if sprite_names.is_empty():
		_fail("%s parsed frame file has no sprites: %s" % [atlas_id, frame_path])
		return
	var expected_sprites: Array = requirement.get("sprites", [])
	for sprite_variant in expected_sprites:
		var sprite_name := str(sprite_variant)
		if not sprite_names.has(sprite_name):
			_fail("%s atlas missing recovered frame %s" % [atlas_id, sprite_name])


func _read_sprite_names(frame_path: String) -> Dictionary:
	var file := FileAccess.open(frame_path, FileAccess.READ)
	if file == null:
		_fail("Could not open parsed frame file: %s" % frame_path)
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is not Dictionary:
		_fail("Parsed frame file is not a Dictionary: %s" % frame_path)
		return {}
	var sprites_variant: Variant = (parsed as Dictionary).get("sprites", [])
	if sprites_variant is not Array:
		_fail("Parsed frame file has no sprite array: %s" % frame_path)
		return {}
	var names := {}
	for sprite_variant in sprites_variant:
		if sprite_variant is Dictionary:
			var sprite_dict := sprite_variant as Dictionary
			var sprite_name := str(sprite_dict.get("sprite_name", "")).strip_edges()
			if sprite_name != "":
				names[sprite_name] = true
	return names


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)
