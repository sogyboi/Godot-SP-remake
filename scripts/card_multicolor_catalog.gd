extends RefCounted

const DATA_PATH := "res://data/card_multicolor_catalog.json"
const BASIC_COLORS := ["red", "blue", "green", "yellow"]
const COLOR_FILTER_KEYS := {
	"red": "warrior",
	"blue": "mage",
	"green": "archer",
	"yellow": "thief",
}

var load_error := ""
var profiles_by_id: Dictionary = {}


func _init() -> void:
	_load_data()


func get_profiles() -> Array:
	var result: Array = []
	for catalog_id in profiles_by_id.keys():
		var profile: Variant = profiles_by_id[catalog_id]
		if profile is Dictionary:
			result.append((profile as Dictionary).duplicate(true))
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("catalog_id", 0)) < int(b.get("catalog_id", 0))
	)
	return result


func get_profile_for_id(catalog_id: int) -> Dictionary:
	var profile: Variant = profiles_by_id.get(catalog_id, {})
	return profile.duplicate(true) if profile is Dictionary else {}


func get_profile_for_card(card: Dictionary) -> Dictionary:
	return get_profile_for_id(catalog_id_for_card(card))


func has_profile_for_card(card: Dictionary) -> bool:
	return not get_profile_for_card(card).is_empty()


func catalog_id_for_card(card: Dictionary) -> int:
	for key in ["catalog_id", "source_card_id", "asset_id", "sprite_id", "cid", "id"]:
		if not card.has(key):
			continue
		var value := int(card.get(key, 0))
		if value > 0 and profiles_by_id.has(value):
			return value
	return -1


func enrich_card(card: Dictionary) -> Dictionary:
	var enriched := card.duplicate(true)
	var profile := get_profile_for_card(card)
	if profile.is_empty():
		return enriched
	_apply_profile(enriched, profile)
	return enriched


func get_collection_stub_cards() -> Array:
	var stubs: Array = []
	for profile_variant in profiles_by_id.values():
		if profile_variant is not Dictionary:
			continue
		var profile := profile_variant as Dictionary
		if not bool(profile.get("collection_stub", false)):
			continue
		var card := _base_stub_card(profile)
		_apply_profile(card, profile)
		stubs.append(card)
	stubs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("catalog_id", 0)) < int(b.get("catalog_id", 0))
	)
	return stubs


func colors_for_card(card: Dictionary) -> Array[String]:
	var profile := get_profile_for_card(card)
	if not profile.is_empty():
		return _normalized_colors(profile.get("type_colors", []))
	var colors := _normalized_colors(card.get("type_colors", []))
	if not colors.is_empty():
		return colors
	var color := String(card.get("color", "")).strip_edges().to_lower()
	if BASIC_COLORS.has(color):
		return [color]
	return []


func card_has_color(card: Dictionary, color: String) -> bool:
	return colors_for_card(card).has(color.strip_edges().to_lower())


func is_multicolor_card(card: Dictionary) -> bool:
	return colors_for_card(card).size() >= 2


func filter_keys_for_card(card: Dictionary) -> Array[String]:
	var keys: Array[String] = []
	var colors := colors_for_card(card)
	if colors.size() >= 2:
		keys.append("dual")
	for color in colors:
		var key := String(COLOR_FILTER_KEYS.get(color, ""))
		if key != "" and not keys.has(key):
			keys.append(key)
	return keys


func attack_contributions_for_card(card: Dictionary, attack_value: int) -> Dictionary:
	var colors := colors_for_card(card)
	var result := {}
	var attack := maxi(attack_value, 0)
	if colors.is_empty() or attack <= 0:
		return result
	if colors.size() < 2:
		result[colors[0]] = attack
		return result
	var primary := int(ceil(float(attack) * 0.5))
	var secondary := attack - primary
	result[colors[0]] = primary
	result[colors[1]] = secondary
	return result


func _apply_profile(card: Dictionary, profile: Dictionary) -> void:
	var catalog_id := int(profile.get("catalog_id", 0))
	var colors := _normalized_colors(profile.get("type_colors", []))
	var primary := String(profile.get("primary_color", colors[0] if not colors.is_empty() else "")).strip_edges().to_lower()
	var secondary := String(profile.get("secondary_color", colors[1] if colors.size() > 1 else "")).strip_edges().to_lower()
	var resolved_catalog_id := int(card.get("catalog_id", catalog_id))
	if resolved_catalog_id <= 0:
		resolved_catalog_id = catalog_id
	var resolved_asset_id := int(card.get("asset_id", catalog_id))
	if resolved_asset_id <= 0:
		resolved_asset_id = catalog_id
	card["catalog_id"] = resolved_catalog_id
	card["asset_id"] = resolved_asset_id
	card["multicolor_catalog_id"] = catalog_id
	card["is_multicolor"] = colors.size() >= 2
	card["class_id"] = int(profile.get("class_id", 0))
	card["og_class_id"] = int(profile.get("class_id", 0))
	card["og_class_label"] = String(profile.get("og_class_label", "")).strip_edges()
	card["type_colors"] = colors
	card["primary_color"] = primary
	card["secondary_color"] = secondary
	card["color"] = primary
	card["frame_name"] = String(profile.get("frame_name", ""))
	card["card_frame_name"] = String(profile.get("frame_name", ""))
	card["class_text_frame"] = String(profile.get("class_text_frame", ""))
	card["class_mark_frame"] = String(profile.get("class_mark_frame", ""))
	card["class_text"] = String(profile.get("class_text_frame", card.get("class_text", "")))
	card["class_mark"] = String(profile.get("class_mark_frame", card.get("class_mark", "")))
	if String(profile.get("og_class_label", "")).strip_edges() != "":
		card["type"] = String(profile.get("og_class_label", ""))
		card["class"] = String(profile.get("og_class_label", ""))
		card["class_name"] = String(profile.get("og_class_label", ""))
		card["role_name"] = String(profile.get("og_class_label", ""))
	card["collection_stub"] = bool(profile.get("collection_stub", false))
	card["collection_only"] = bool(profile.get("collection_stub", false))
	card["multicolor_collection_stub"] = bool(profile.get("collection_stub", false))
	card["source_note"] = String(profile.get("source_note", ""))


func _base_stub_card(profile: Dictionary) -> Dictionary:
	var catalog_id := int(profile.get("catalog_id", 0))
	var card_name := String(profile.get("name", "Card %d" % catalog_id)).strip_edges()
	var atk := maxi(int(profile.get("atk", 0)), 0)
	var hp := maxi(int(profile.get("hp", 0)), 0)
	return {
		"id": catalog_id,
		"catalog_id": catalog_id,
		"asset_id": catalog_id,
		"name": card_name,
		"name_csv": "Recovered multicolor stub %s" % card_name,
		"rarity": "UR",
		"stars": 10,
		"cost": 10,
		"level": 1,
		"max_level": 10,
		"atk": atk,
		"hp": hp,
		"max_atk": atk,
		"max_hp": hp,
		"active_skill_id": int(profile.get("active_skill_id", 0)),
		"battle_skill_key": int(profile.get("battle_skill_key", 0)),
		"description": "Recovered OG dual-color card. Collection-only until generated card data is recovered.",
		"art_path": "res://ref/sprites/card_%03d.jpg" % catalog_id,
		"card_art_path": "res://ref/sprites/card_%03d.jpg" % catalog_id,
		"unit_path": "res://ref/sprites/unit_%03d.png" % catalog_id,
		"sprite_path": "res://ref/sprites/unit_%03d.png" % catalog_id,
		"status": "collection-only",
		"collection_stub": true,
		"collection_only": true,
		"collection_entry": true,
		"collection_owned": false,
		"owned": false,
		"summonable": false,
		"sellable": false,
		"assignable": false,
		"playable": false,
	}


func _normalized_colors(value: Variant) -> Array[String]:
	var result: Array[String] = []
	if value is Array:
		for color_variant in value:
			var color := String(color_variant).strip_edges().to_lower()
			if BASIC_COLORS.has(color) and not result.has(color):
				result.append(color)
	elif value is String:
		var color := String(value).strip_edges().to_lower()
		if BASIC_COLORS.has(color):
			result.append(color)
	return result


func _load_data() -> void:
	profiles_by_id.clear()
	load_error = ""
	if not FileAccess.file_exists(DATA_PATH):
		load_error = "Multicolor catalog not found: %s" % DATA_PATH
		return
	var file := FileAccess.open(DATA_PATH, FileAccess.READ)
	if file == null:
		load_error = "Could not open multicolor catalog: %s" % DATA_PATH
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if parsed is not Dictionary:
		load_error = "Could not parse multicolor catalog: %s" % DATA_PATH
		return
	var cards: Variant = (parsed as Dictionary).get("cards", [])
	if cards is not Array:
		load_error = "Multicolor catalog cards field is not an array."
		return
	for entry_variant in cards:
		if entry_variant is not Dictionary:
			continue
		var profile := (entry_variant as Dictionary).duplicate(true)
		var catalog_id := int(profile.get("catalog_id", 0))
		if catalog_id <= 0:
			continue
		profile["type_colors"] = _normalized_colors(profile.get("type_colors", []))
		profiles_by_id[catalog_id] = profile
