extends SceneTree

const SOURCE_PATH := "res://Spritebrokenup/master_monster_database.csv"
const OUTPUT_PATH := "res://data/monster_database.json"
const INTRO_QUOTE_VARIANTS_PATH := "res://data/monster_intro_quote_variants.json"
const SPRITE_FOLDER := "res://ref/sprites"
const HEADER_MAP := {
	"ID": "id",
	"Name": "name",
	"Category": "category",
	"Level": "level",
	"Size": "size",
	"ATK (Damage)": "raw_damage",
	"HP (Health)": "raw_health",
	"Turns (Speed)": "turns_speed",
	"Weakness": "weakness",
	"Ability": "ability",
	"Intro Quote": "intro_quote",
	"Defeat Quote": "defeat_quote",
}


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var monsters := _read_monsters()
	if monsters.is_empty():
		push_error("No monsters were generated from %s." % SOURCE_PATH)
		quit(1)
		return

	var payload := {
		"generated_from": SOURCE_PATH,
		"monster_count": monsters.size(),
		"monsters": monsters,
	}
	var file := FileAccess.open(OUTPUT_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Could not write %s." % OUTPUT_PATH)
		quit(1)
		return
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	print("MONSTER_DATABASE_JSON_BUILT %d" % monsters.size())
	quit(0)


func _read_monsters() -> Array:
	var result: Array = []
	var file := FileAccess.open(SOURCE_PATH, FileAccess.READ)
	if file == null or file.eof_reached():
		return result

	var raw_headers: PackedStringArray = file.get_csv_line()
	var headers: Array[String] = []
	for header in raw_headers:
		headers.append(str(header).strip_edges())

	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.is_empty():
			continue
		var monster := _row_to_monster(headers, row)
		if not monster.is_empty():
			result.append(monster)
	return result


func _row_to_monster(headers: Array[String], row: PackedStringArray) -> Dictionary:
	var result := {}
	for index in headers.size():
		if index >= row.size():
			continue
		var raw_header := headers[index]
		var key := str(HEADER_MAP.get(raw_header, raw_header.to_snake_case()))
		var value := str(row[index]).strip_edges()
		match key:
			"id", "level", "size", "raw_damage", "raw_health", "turns_speed", "weakness":
				result[key] = int(value) if value != "" else 0
			_:
				result[key] = value

	var monster_id := int(result.get("id", 0))
	if monster_id <= 0:
		return {}
	result["texture_path"] = _sprite_path_for_id(monster_id)
	result["max_health"] = maxi(int(result.get("raw_health", 1)), 1)
	result["damage"] = maxi(int(result.get("raw_damage", 0)), 0)
	result["timer"] = max(int(result.get("turns_speed", 2)), 1)
	result["timer_reset"] = int(result["timer"])
	result["attack_animation_id"] = _derived_attack_animation_id(result)
	result = _apply_intro_quote_variants(result)
	return result


func _apply_intro_quote_variants(entry: Dictionary) -> Dictionary:
	var result := entry.duplicate(true)
	var monster_id := int(result.get("id", 0))
	var quotes := _normalized_string_list(result.get("intro_quotes", []))
	var single_quote := str(result.get("intro_quote", "")).strip_edges()
	if single_quote != "" and not quotes.has(single_quote):
		quotes.insert(0, single_quote)
	for quote: String in _intro_quote_variants_for_id(monster_id):
		if quote != "" and not quotes.has(quote):
			quotes.append(quote)
	if not quotes.is_empty() and _intro_quote_variants_by_id().has(monster_id):
		result["intro_quotes"] = quotes
		if single_quote == "":
			result["intro_quote"] = quotes[0]
	return result


func _intro_quote_variants_for_id(monster_id: int) -> Array[String]:
	var variants_by_id := _intro_quote_variants_by_id()
	if not variants_by_id.has(monster_id):
		return []
	return _normalized_string_list(variants_by_id.get(monster_id, []))


func _intro_quote_variants_by_id() -> Dictionary:
	if not FileAccess.file_exists(INTRO_QUOTE_VARIANTS_PATH):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(INTRO_QUOTE_VARIANTS_PATH))
	if parsed is not Dictionary:
		return {}
	var variants_variant: Variant = (parsed as Dictionary).get("variants", {})
	if variants_variant is not Dictionary:
		return {}
	var result := {}
	for id_variant: Variant in (variants_variant as Dictionary).keys():
		var monster_id := int(str(id_variant))
		if monster_id <= 0:
			continue
		var quotes := _normalized_string_list((variants_variant as Dictionary).get(id_variant))
		if not quotes.is_empty():
			result[monster_id] = quotes
	return result


func _normalized_string_list(value: Variant) -> Array[String]:
	var result: Array[String] = []
	if value is Array:
		for item: Variant in value:
			var text := str(item).strip_edges()
			if text != "" and not result.has(text):
				result.append(text)
	else:
		var text := str(value).strip_edges()
		if text != "":
			result.append(text)
	return result


func _sprite_path_for_id(monster_id: int) -> String:
	for width in [3, 5]:
		var candidate := "%s/monster_%0*d.png" % [SPRITE_FOLDER, width, monster_id]
		if ResourceLoader.exists(candidate):
			return candidate
	var direct_candidate := "%s/monster_%d.png" % [SPRITE_FOLDER, monster_id]
	return direct_candidate if ResourceLoader.exists(direct_candidate) else ""


func _derived_attack_animation_id(monster: Dictionary) -> int:
	var text := "%s %s %s" % [
		str(monster.get("name", "")),
		str(monster.get("category", "")),
		str(monster.get("ability", "")),
	]
	var normalized := text.strip_edges().to_lower()
	if normalized.contains("gun") or normalized.contains("rifle") or normalized.contains("cannon"):
		return 5
	if normalized.contains("fire") or normalized.contains("flame") or normalized.contains("burn"):
		return 6
	if normalized.contains("beast") or normalized.contains("guardian") or normalized.contains("claw") or normalized.contains("fang"):
		return 7
	if normalized.contains("arch") or normalized.contains("bow") or normalized.contains("arrow") or normalized.contains("ranger"):
		return 3
	if normalized.contains("wiz") or normalized.contains("mage") or normalized.contains("magic") or normalized.contains("sorc") or normalized.contains("shaman"):
		return 2
	if normalized.contains("thief") or normalized.contains("rogue") or normalized.contains("scout") or normalized.contains("dagger") or normalized.contains("assassin"):
		return 4
	return 1
