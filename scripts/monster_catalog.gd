extends RefCounted

const JSON_DATA_PATH := "res://data/monster_database.json"
const CSV_DATA_PATH := "res://Spritebrokenup/master_monster_database.csv"
const INTRO_QUOTE_VARIANTS_PATH := "res://data/monster_intro_quote_variants.json"
const SPRITE_FOLDER := "res://ref/sprites"
const MISSING_MONSTER_SPRITE_PLACEHOLDER := "res://ref/sprites/unit_none.png"
const MISSING_MONSTER_SPRITE_FALLBACKS := {
	231: "res://ref/sprites/unit_230.png",
	236: "res://ref/sprites/monster_235.png",
	264: "res://ref/sprites/monster_263.png",
	265: "res://ref/sprites/monster_263.png",
	272: "res://ref/sprites/monster_271.png",
	319: "res://ref/sprites/unit_318.png",
	323: "res://ref/sprites/monster_322.png",
	324: "res://ref/sprites/monster_322.png",
}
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

static var _shared_monster_data_cache: Dictionary = {}
static var _shared_intro_quote_variants_cache: Dictionary = {}

var monsters: Array = []
var monsters_by_id: Dictionary = {}


func _init() -> void:
	_load_data()


func get_monster_by_id(monster_id: int) -> Dictionary:
	if not monsters_by_id.has(monster_id):
		return {}
	return monsters_by_id[monster_id].duplicate(true)


func build_battle_enemy(monster_id: int, overrides: Dictionary = {}) -> Dictionary:
	var monster := get_monster_by_id(monster_id)
	if monster.is_empty():
		return {}

	var enemy := monster.duplicate(true)
	enemy["monster_id"] = monster_id
	enemy["texture_path"] = _sprite_path_for_id(monster_id)
	enemy["max_health"] = maxi(int(monster.get("raw_health", 1)), 1)
	enemy["damage"] = maxi(int(monster.get("raw_damage", 0)), 0)
	enemy["timer"] = max(int(monster.get("turns_speed", 2)), 1)
	enemy["timer_reset"] = enemy["timer"]
	enemy["attack_animation_id"] = _derived_attack_animation_id(enemy)

	var overrides_raw_health := overrides.has("raw_health")
	var overrides_max_health := overrides.has("max_health")
	var overrides_raw_damage := overrides.has("raw_damage")
	var overrides_damage := overrides.has("damage")
	for key in overrides.keys():
		enemy[key] = overrides[key]
	enemy["attack_animation_id"] = _normalized_attack_animation_id(enemy.get("attack_animation_id", enemy.get("attack_id", enemy.get("attack_profile_id", enemy.get("a_type", enemy.get("aType", _derived_attack_animation_id(enemy)))))), _derived_attack_animation_id(enemy))

	if overrides_raw_health and not overrides_max_health:
		enemy["max_health"] = maxi(int(enemy.get("raw_health", 1)), 1)
	elif overrides_max_health and not overrides_raw_health:
		enemy["raw_health"] = maxi(int(enemy.get("max_health", 1)), 1)
	if overrides_raw_damage and not overrides_damage:
		enemy["damage"] = maxi(int(enemy.get("raw_damage", 0)), 0)
	elif overrides_damage and not overrides_raw_damage:
		enemy["raw_damage"] = maxi(int(enemy.get("damage", 0)), 0)

	if String(enemy.get("texture_path", "")) == "":
		enemy["texture_path"] = _sprite_path_for_id(monster_id)
	if int(enemy.get("max_health", 0)) <= 0:
		enemy["max_health"] = maxi(int(enemy.get("raw_health", monster.get("raw_health", 1))), 1)
	if int(enemy.get("damage", 0)) < 0:
		enemy["damage"] = maxi(int(enemy.get("raw_damage", monster.get("raw_damage", 0))), 0)
	if int(enemy.get("timer", 0)) <= 0:
		enemy["timer"] = max(int(monster.get("turns_speed", 2)), 1)
	if not enemy.has("name") or String(enemy.get("name", "")) == "":
		enemy["name"] = String(monster.get("name", "Enemy"))

	return enemy


func _load_data() -> void:
	if not _shared_monster_data_cache.is_empty():
		_apply_shared_monster_data_cache()
		return
	monsters.clear()
	monsters_by_id.clear()

	if _load_json_data():
		_store_shared_monster_data_cache()
		return

	_load_csv_data()
	_store_shared_monster_data_cache()


func _store_shared_monster_data_cache() -> void:
	_shared_monster_data_cache = {
		"monsters": monsters.duplicate(true),
		"monsters_by_id": monsters_by_id.duplicate(true),
	}


func _apply_shared_monster_data_cache() -> void:
	var cached_monsters: Variant = _shared_monster_data_cache.get("monsters", [])
	monsters = cached_monsters.duplicate(true) if cached_monsters is Array else []
	var cached_by_id: Variant = _shared_monster_data_cache.get("monsters_by_id", {})
	monsters_by_id = cached_by_id.duplicate(true) if cached_by_id is Dictionary else {}


func _load_json_data() -> bool:
	if not FileAccess.file_exists(JSON_DATA_PATH):
		return false
	var raw_text := FileAccess.get_file_as_string(JSON_DATA_PATH)
	if raw_text.strip_edges() == "":
		return false
	var parsed: Variant = JSON.parse_string(raw_text)
	if parsed is not Dictionary:
		return false
	var monster_entries: Variant = (parsed as Dictionary).get("monsters", [])
	if monster_entries is not Array:
		return false
	for monster_variant: Variant in monster_entries:
		if monster_variant is not Dictionary:
			continue
		var entry := _normalize_monster_entry(monster_variant as Dictionary)
		if entry.is_empty():
			continue
		var monster_id := int(entry.get("id", -1))
		monsters.append(entry)
		monsters_by_id[monster_id] = entry
	return not monsters.is_empty()


func _load_csv_data() -> void:
	if not FileAccess.file_exists(CSV_DATA_PATH):
		return

	var file := FileAccess.open(CSV_DATA_PATH, FileAccess.READ)
	if file == null:
		return

	if file.eof_reached():
		return
	var raw_headers: PackedStringArray = file.get_csv_line()
	var headers: Array[String] = []
	for header in raw_headers:
		headers.append(String(header).strip_edges())

	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.is_empty():
			continue
		var entry := _row_to_monster(headers, row)
		if entry.is_empty():
			continue
		var monster_id := int(entry.get("id", -1))
		if monster_id <= 0:
			continue
		monsters.append(entry)
		monsters_by_id[monster_id] = entry


func _normalize_monster_entry(raw_entry: Dictionary) -> Dictionary:
	var result := raw_entry.duplicate(true)
	var monster_id := int(result.get("id", result.get("monster_id", 0)))
	if monster_id <= 0:
		return {}
	result["id"] = monster_id
	for key in ["level", "size", "raw_damage", "raw_health", "turns_speed", "weakness", "max_health", "damage", "timer", "timer_reset", "attack_animation_id"]:
		if result.has(key):
			result[key] = int(result.get(key, 0))
	for key in ["name", "category", "ability", "intro_quote", "defeat_quote", "texture_path"]:
		if result.has(key):
			result[key] = str(result.get(key, ""))
	if result.has("intro_quotes"):
		result["intro_quotes"] = _normalized_string_list(result.get("intro_quotes"))
	result = _apply_intro_quote_variants(result)
	if String(result.get("texture_path", "")) == "":
		result["texture_path"] = _sprite_path_for_id(monster_id)
	result["max_health"] = maxi(int(result.get("max_health", result.get("raw_health", 1))), 1)
	result["raw_health"] = maxi(int(result.get("raw_health", result.get("max_health", 1))), 1)
	result["damage"] = maxi(int(result.get("damage", result.get("raw_damage", 0))), 0)
	result["raw_damage"] = maxi(int(result.get("raw_damage", result.get("damage", 0))), 0)
	result["timer"] = max(int(result.get("timer", result.get("turns_speed", 2))), 1)
	result["timer_reset"] = max(int(result.get("timer_reset", result.get("timer", 2))), 1)
	result["attack_animation_id"] = _normalized_attack_animation_id(result.get("attack_animation_id", _derived_attack_animation_id(result)), _derived_attack_animation_id(result))
	return result


func _normalized_string_list(value: Variant) -> Array[String]:
	var result: Array[String] = []
	if value is Array:
		for item in value:
			var text := String(item).strip_edges()
			if text != "" and not result.has(text):
				result.append(text)
	else:
		var text := String(value).strip_edges()
		if text != "":
			result.append(text)
	return result


func _row_to_monster(headers: Array[String], row: PackedStringArray) -> Dictionary:
	var result := {}
	for index in headers.size():
		if index >= row.size():
			continue
		var raw_header := headers[index]
		var key := String(HEADER_MAP.get(raw_header, raw_header.to_snake_case()))
		var value := String(row[index]).strip_edges()
		match key:
			"id", "level", "size", "raw_damage", "raw_health", "turns_speed", "weakness":
				result[key] = int(value) if value != "" else 0
			_:
				result[key] = value

	if int(result.get("id", 0)) <= 0:
		return {}

	result["texture_path"] = _sprite_path_for_id(int(result["id"]))
	result["max_health"] = maxi(int(result.get("raw_health", 1)), 1)
	result["damage"] = maxi(int(result.get("raw_damage", 0)), 0)
	result["timer"] = max(int(result.get("turns_speed", 2)), 1)
	result["timer_reset"] = int(result["timer"])
	result["attack_animation_id"] = _derived_attack_animation_id(result)
	result = _apply_intro_quote_variants(result)
	return result


func _apply_intro_quote_variants(entry: Dictionary) -> Dictionary:
	var result := entry.duplicate(true)
	var monster_id := int(result.get("id", result.get("monster_id", 0)))
	var quotes := _normalized_string_list(result.get("intro_quotes", []))
	var single_quote := String(result.get("intro_quote", "")).strip_edges()
	if single_quote != "" and not quotes.has(single_quote):
		quotes.insert(0, single_quote)
	for quote: String in _intro_quote_variants_for_id(monster_id):
		if quote != "" and not quotes.has(quote):
			quotes.append(quote)
	if not quotes.is_empty():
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
	if not _shared_intro_quote_variants_cache.is_empty():
		return _shared_intro_quote_variants_cache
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
	_shared_intro_quote_variants_cache = result
	return _shared_intro_quote_variants_cache


func _sprite_path_for_id(monster_id: int) -> String:
	for width in [3, 5]:
		var candidate := "%s/monster_%0*d.png" % [SPRITE_FOLDER, width, monster_id]
		if ResourceLoader.exists(candidate):
			return candidate
	var direct_candidate := "%s/monster_%d.png" % [SPRITE_FOLDER, monster_id]
	if ResourceLoader.exists(direct_candidate):
		return direct_candidate
	for width in [3, 5]:
		var candidate := "%s/unit_%0*d.png" % [SPRITE_FOLDER, width, monster_id]
		if ResourceLoader.exists(candidate):
			return candidate
	var direct_unit_candidate := "%s/unit_%d.png" % [SPRITE_FOLDER, monster_id]
	if ResourceLoader.exists(direct_unit_candidate):
		return direct_unit_candidate
	var fallback := str(MISSING_MONSTER_SPRITE_FALLBACKS.get(monster_id, ""))
	if fallback != "" and ResourceLoader.exists(fallback):
		return fallback
	return MISSING_MONSTER_SPRITE_PLACEHOLDER if ResourceLoader.exists(MISSING_MONSTER_SPRITE_PLACEHOLDER) else ""


func _normalized_attack_animation_id(raw_value: Variant, fallback: int = 1) -> int:
	var value := int(raw_value)
	match value:
		1, 2, 3, 4, 5, 6, 7:
			return value
		8:
			return 2
		_:
			return fallback


func _derived_attack_animation_id(monster: Dictionary) -> int:
	for key in ["attack_animation_id", "attack_id", "attack_profile_id", "a_type", "aType"]:
		if monster.has(key) and int(monster.get(key, 0)) > 0:
			return _normalized_attack_animation_id(monster.get(key), 1)
	var text := "%s %s %s" % [
		str(monster.get("name", "")),
		str(monster.get("category", "")),
		str(monster.get("ability", "")),
	]
	return _attack_animation_id_from_text(text, 1)


func _attack_animation_id_from_text(text: String, fallback: int) -> int:
	var normalized := text.strip_edges().to_lower()
	if normalized == "":
		return fallback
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
	if normalized.contains("war") or normalized.contains("sword") or normalized.contains("knight") or normalized.contains("infantry"):
		return 1
	return fallback
