extends RefCounted

const DATA_PATH := "res://data/card_database.json"
const MASTER_DATA_PATH := "res://data/master_card_database.json"
const OG_CARD_PROBABILITY_PATH := "res://data/og_card_probability_fields.json"
const ASSET_MAP_PATH := "res://data/card_asset_map.json"
const REF_SPRITE_FOLDER := "res://ref/sprites"
const FALLBACK_CARD_ART_PATH := "res://ref/sprites/card_001.jpg"
const CardMulticolorCatalogScript := preload("res://scripts/card_multicolor_catalog.gd")

static var _shared_data_cache: Dictionary = {}

var shared_art_path := ""
var notes := ""
var cards: Array = []
var cards_by_id: Dictionary = {}
var cards_by_name: Dictionary = {}
var fallback_cards_by_id: Dictionary = {}
var fallback_cards_by_name: Dictionary = {}
var asset_ids_by_name: Dictionary = {}
var drop_metadata_by_id: Dictionary = {}
var family_ids_by_root: Dictionary = {}
var texture_cache: Dictionary = {}
var failed_paths: Dictionary = {}
var multicolor_catalog := CardMulticolorCatalogScript.new()


func _init() -> void:
	_load_data()


func get_all_cards() -> Array:
	var result: Array = []
	for card in cards:
		result.append(_duplicate_card(card))
	return result


func find_card_by_name(card_name: String) -> Dictionary:
	var key := card_name.strip_edges().to_lower()
	var primary: Dictionary = cards_by_name.get(key, {})
	var fallback: Dictionary = fallback_cards_by_name.get(key, {})
	if primary.is_empty():
		return multicolor_catalog.enrich_card(_duplicate_card(fallback)) if not fallback.is_empty() else {}
	return multicolor_catalog.enrich_card(_duplicate_card(_merge_catalog_card_fallback(primary, fallback)))


func find_card_by_id(card_id: int) -> Dictionary:
	var primary: Dictionary = cards_by_id.get(card_id, {})
	var fallback: Dictionary = fallback_cards_by_id.get(card_id, {})
	if primary.is_empty():
		return multicolor_catalog.enrich_card(_duplicate_card(fallback)) if not fallback.is_empty() else {}
	return multicolor_catalog.enrich_card(_duplicate_card(_merge_catalog_card_fallback(primary, fallback)))


func get_card_drop_metadata(card_id: int) -> Dictionary:
	var catalog_id := int(card_id)
	var metadata: Dictionary = drop_metadata_by_id.get(catalog_id, {}) if drop_metadata_by_id.get(catalog_id, {}) is Dictionary else {}
	return metadata.duplicate(true)


func get_family_catalog_ids(family_root_id: int) -> Array:
	var root_id := int(family_root_id)
	var family_ids: Array = family_ids_by_root.get(root_id, []) if family_ids_by_root.get(root_id, []) is Array else []
	return family_ids.duplicate(true)


func get_all_family_root_ids() -> Array:
	var root_ids: Array = []
	for root_variant in family_ids_by_root.keys():
		var root_id := int(root_variant)
		if root_id > 0:
			root_ids.append(root_id)
	root_ids.sort()
	return root_ids


func enrich_owned_card(card: Dictionary) -> Dictionary:
	var merged := _duplicate_card(card)
	var catalog_card: Dictionary = {}
	var catalog_id := _card_catalog_id(card)
	if catalog_id > 0:
		catalog_card = find_card_by_id(catalog_id)
	if not catalog_card.is_empty() and not _catalog_card_matches_owned_card(catalog_card, card):
		catalog_card = {}
	if catalog_card.is_empty():
		var asset_id := _card_asset_id(card)
		if asset_id > 0:
			var asset_match: Dictionary = find_card_by_id(asset_id)
			if not asset_match.is_empty() and _catalog_card_matches_owned_card(asset_match, card):
				catalog_card = asset_match
	if catalog_card.is_empty():
		catalog_card = find_card_by_name(String(card.get("name", "")))
	if catalog_card.is_empty():
		_apply_resolved_asset_id(merged)
		merged["type"] = String(card.get("class", "Unknown"))
		merged["type_colors"] = [String(card.get("color", ""))] if String(card.get("color", "")) != "" else []
		merged["art_path"] = shared_art_path
		merged["art_variants"] = [
			{
				"level": "base",
				"path": shared_art_path,
			}
		]
		merged["upgrade_levels"] = ["base"]
		merged["upgrade_stats"] = {
			"base": {
				"atk": int(card.get("atk", 0)),
				"hp": int(card.get("hp", 0)),
			}
		}
		return multicolor_catalog.enrich_card(merged)

	merged["type"] = String(catalog_card.get("type", card.get("class", "Unknown")))
	merged["type_colors"] = catalog_card.get("type_colors", []).duplicate(true)
	merged["catalog_id"] = int(catalog_card.get("catalog_id", catalog_card.get("id", -1)))
	merged["asset_id"] = int(catalog_card.get("asset_id", merged.get("asset_id", -1)))
	merged["art_path"] = String(catalog_card.get("art_path", shared_art_path))
	merged["art_variants"] = catalog_card.get("art_variants", []).duplicate(true)
	merged["upgrade_levels"] = catalog_card.get("upgrade_levels", []).duplicate(true)
	merged["upgrade_stats"] = catalog_card.get("upgrade_stats", {}).duplicate(true)
	merged["source_url"] = String(catalog_card.get("source_url", ""))
	_copy_catalog_fields(merged, catalog_card)
	if not catalog_card.has("evolution_recipes") and merged.has("evolution_recipes"):
		var merged_recipes: Variant = merged.get("evolution_recipes", null)
		if merged_recipes is Array and (merged_recipes as Array).is_empty():
			merged.erase("evolution_recipes")
	var resolved_color := String(merged.get("color", "")).strip_edges().to_lower()
	if resolved_color == "":
		resolved_color = String(catalog_card.get("color", "")).strip_edges().to_lower()
	if resolved_color == "":
		var type_colors: Array = merged.get("type_colors", [])
		if not type_colors.is_empty():
			resolved_color = String(type_colors[0]).strip_edges().to_lower()
	if resolved_color != "":
		merged["color"] = resolved_color
		var type_colors: Array = merged.get("type_colors", []).duplicate(true) if merged.get("type_colors", []) is Array else []
		if type_colors.is_empty():
			type_colors.append(resolved_color)
			merged["type_colors"] = type_colors
	var resolved_class := String(merged.get("class", "")).strip_edges()
	if resolved_class == "":
		resolved_class = String(catalog_card.get("class", catalog_card.get("type", merged.get("type", "Unknown")))).strip_edges()
	if resolved_class != "":
		merged["class"] = resolved_class
	if String(merged.get("type", "")).strip_edges() == "" and resolved_class != "":
		merged["type"] = resolved_class
	var resolved_class_name := String(merged.get("class_name", "")).strip_edges()
	if resolved_class_name == "":
		resolved_class_name = String(catalog_card.get("class_name", resolved_class)).strip_edges()
	if resolved_class_name == "" and resolved_class != "":
		resolved_class_name = resolved_class
	if resolved_class_name != "":
		merged["class_name"] = resolved_class_name
	var resolved_role_name := String(merged.get("role_name", "")).strip_edges()
	if resolved_role_name == "":
		resolved_role_name = String(catalog_card.get("role_name", resolved_class_name)).strip_edges()
	if resolved_role_name == "" and resolved_class_name != "":
		resolved_role_name = resolved_class_name
	if resolved_role_name != "":
		merged["role_name"] = resolved_role_name
	if String(merged.get("unit_path", "")).strip_edges() == "":
		var catalog_unit_path := String(catalog_card.get("unit_path", catalog_card.get("sprite_path", ""))).strip_edges()
		if catalog_unit_path != "":
			merged["unit_path"] = catalog_unit_path
	var best_art_path := get_best_card_art_path(merged)
	if best_art_path != "":
		merged["art_path"] = best_art_path
		merged["card_art_path"] = best_art_path
	var unit_path := get_best_unit_sprite_path(merged)
	if unit_path != "":
		merged["unit_path"] = unit_path
	return multicolor_catalog.enrich_card(merged)


func get_shared_art_texture() -> Texture2D:
	return load_texture_from_path(FALLBACK_CARD_ART_PATH)


func get_unit_sprite_path(card: Dictionary) -> String:
	var asset_id := _card_asset_id(card)
	if asset_id <= 0:
		return ""
	var candidate := "%s/unit_%03d.png" % [REF_SPRITE_FOLDER, asset_id]
	return candidate if _resource_path_exists(candidate) else ""


func get_best_unit_sprite_path(card: Dictionary) -> String:
	return _get_best_unit_sprite_path(card, {})


func _get_best_unit_sprite_path(card: Dictionary, visited_names: Dictionary) -> String:
	var normalized_name := _normalized_asset_key(String(card.get("name", "")))
	if normalized_name != "":
		if visited_names.has(normalized_name):
			return ""
		visited_names[normalized_name] = true
	var candidate_paths: Array[String] = []
	var prefer_fallbacks := _uses_placeholder_presentation(card)
	if prefer_fallbacks:
		_append_related_unit_sprite_candidates(card, candidate_paths, visited_names)
	_append_unit_sprite_source_candidates(card, candidate_paths)
	if not prefer_fallbacks:
		_append_related_unit_sprite_candidates(card, candidate_paths, visited_names)
	return _first_existing_resource_path(candidate_paths)


func _append_unit_sprite_source_candidates(card: Dictionary, candidate_paths: Array[String]) -> void:
	var direct_unit_path := get_unit_sprite_path(card)
	if direct_unit_path != "":
		candidate_paths.append(direct_unit_path)
	var saved_unit_path := String(card.get("unit_path", "")).strip_edges()
	if saved_unit_path != "":
		candidate_paths.append(saved_unit_path)


func _append_related_unit_sprite_candidates(card: Dictionary, candidate_paths: Array[String], visited_names: Dictionary) -> void:
	for fallback_name in _related_card_name_fallbacks(String(card.get("name", ""))):
		var fallback_card := find_card_by_name(fallback_name)
		if fallback_card.is_empty():
			continue
		var fallback_path := _get_best_unit_sprite_path(fallback_card, visited_names.duplicate(true))
		if fallback_path != "":
			candidate_paths.append(fallback_path)


func get_card_art_path(card: Dictionary) -> String:
	var asset_id := _card_asset_id(card)
	if asset_id <= 0:
		return ""
	for extension in ["jpg", "png", "webp"]:
		var candidate := "%s/card_%03d.%s" % [REF_SPRITE_FOLDER, asset_id, extension]
		if _resource_path_exists(candidate):
			return candidate
	return ""


func get_best_card_art_path(card: Dictionary, level: String = "base") -> String:
	return _get_best_card_art_path(card, level, {})


func _get_best_card_art_path(card: Dictionary, level: String, visited_names: Dictionary) -> String:
	var normalized_name := _normalized_asset_key(String(card.get("name", "")))
	if normalized_name != "":
		if visited_names.has(normalized_name):
			return ""
		visited_names[normalized_name] = true
	var candidate_paths: Array[String] = []
	var prefer_fallbacks := _uses_placeholder_presentation(card)
	if prefer_fallbacks:
		_append_related_card_art_candidates(card, level, candidate_paths, visited_names)
	_append_card_art_source_candidates(card, level, candidate_paths)
	if not prefer_fallbacks:
		_append_related_card_art_candidates(card, level, candidate_paths, visited_names)
	return _first_valid_card_art_path(candidate_paths)


func _append_card_art_source_candidates(card: Dictionary, level: String, candidate_paths: Array[String]) -> void:
	var direct_card_art_path := get_card_art_path(card)
	if direct_card_art_path != "":
		candidate_paths.append(direct_card_art_path)
	var variant := get_art_variant(card, level)
	var variant_path := String(variant.get("path", "")).strip_edges()
	if variant_path != "":
		candidate_paths.append(variant_path)
	var saved_path := String(card.get("art_path", shared_art_path)).strip_edges()
	if saved_path != "":
		candidate_paths.append(saved_path)


func _append_related_card_art_candidates(card: Dictionary, level: String, candidate_paths: Array[String], visited_names: Dictionary) -> void:
	for fallback_name in _related_card_name_fallbacks(String(card.get("name", ""))):
		var fallback_card := find_card_by_name(fallback_name)
		if fallback_card.is_empty():
			continue
		var fallback_path := _get_best_card_art_path(fallback_card, level, visited_names.duplicate(true))
		if fallback_path != "":
			candidate_paths.append(fallback_path)


func _first_existing_resource_path(candidate_paths: Array[String]) -> String:
	var seen_paths := {}
	for raw_path in candidate_paths:
		var normalized_path := raw_path.replace("\\", "/").strip_edges()
		if normalized_path == "" or seen_paths.has(normalized_path):
			continue
		seen_paths[normalized_path] = true
		if _resource_path_exists(normalized_path):
			return normalized_path
	return ""


func _first_valid_card_art_path(candidate_paths: Array[String]) -> String:
	var seen_paths := {}
	for raw_path in candidate_paths:
		var normalized_path := raw_path.replace("\\", "/").strip_edges()
		if normalized_path == "" or seen_paths.has(normalized_path):
			continue
		seen_paths[normalized_path] = true
		var texture := load_texture_from_path(normalized_path)
		if _is_valid_card_art_texture(texture):
			return normalized_path
	return ""


func get_texture_for_level(card: Dictionary, level: String = "base") -> Texture2D:
	var path := get_best_card_art_path(card, level)
	var texture := load_texture_from_path(path)
	return texture if _is_valid_card_art_texture(texture) else get_shared_art_texture()


func _is_valid_card_art_texture(texture: Texture2D) -> bool:
	return texture != null and texture.get_width() > 16 and texture.get_height() > 16


func get_art_variant(card: Dictionary, level: String = "base") -> Dictionary:
	var variants = card.get("art_variants", [])
	for variant_entry in variants:
		if variant_entry is not Dictionary:
			continue
		var variant: Dictionary = variant_entry
		if String(variant.get("level", "")) == level:
			return variant.duplicate(true)
	for variant_entry in variants:
		if variant_entry is not Dictionary:
			continue
		var fallback_variant: Dictionary = variant_entry
		if String(fallback_variant.get("level", "")) == "base":
			return fallback_variant.duplicate(true)
	return {}


func load_texture_from_path(path: String) -> Texture2D:
	if path == "":
		return null
	var normalized_path := path.replace("\\", "/")
	if texture_cache.has(normalized_path):
		return texture_cache[normalized_path]
	if failed_paths.has(normalized_path):
		return null
	var texture: Texture2D = null
	if normalized_path.begins_with("res://"):
		var project_path := ProjectSettings.globalize_path(normalized_path)
		var image := _load_image_from_disk(project_path)
		if image != null and not image.is_empty():
			texture = ImageTexture.create_from_image(image)
		elif not normalized_path.contains("card_art/"):
			texture = load(normalized_path) as Texture2D
	else:
		var image := _load_image_from_disk(normalized_path)
		if image != null and not image.is_empty():
			texture = ImageTexture.create_from_image(image)
	if texture == null:
		failed_paths[normalized_path] = true
	texture_cache[normalized_path] = texture
	return texture


func clear_runtime_caches() -> void:
	texture_cache.clear()
	failed_paths.clear()


func _apply_resolved_asset_id(card: Dictionary) -> void:
	var asset_id := _card_asset_id(card)
	if asset_id > 0:
		card["asset_id"] = asset_id


func _card_catalog_id(card: Dictionary) -> int:
	var catalog_id := int(card.get("catalog_id", card.get("source_card_id", -1)))
	if catalog_id > 0:
		return catalog_id
	return int(card.get("asset_id", card.get("sprite_id", card.get("cid", -1))))


func _card_asset_id(card: Dictionary) -> int:
	for key in ["asset_id", "sprite_id", "cid"]:
		if card.has(key):
			var explicit_id := int(card.get(key, -1))
			if explicit_id > 0:
				return explicit_id
	return _asset_id_for_name(String(card.get("name", "")))


func _asset_id_for_name(card_name: String) -> int:
	var key := _normalized_asset_key(card_name)
	if key != "" and asset_ids_by_name.has(key):
		return int(asset_ids_by_name[key])

	var without_upgrade := key.rstrip("+")
	if without_upgrade != "" and asset_ids_by_name.has(without_upgrade):
		return int(asset_ids_by_name[without_upgrade])
	return -1


func _normalized_asset_key(card_name: String) -> String:
	return card_name.strip_edges().to_lower()


func _uses_placeholder_presentation(card: Dictionary) -> bool:
	var status := String(card.get("status", card.get("status_raw", ""))).strip_edges().to_lower()
	if status == "unknown" or status == "coming soon":
		return true
	var description := String(card.get("description", "")).strip_edges().to_lower()
	return description == "coming soon." or description == "coming soon"


func _catalog_card_matches_owned_card(catalog_card: Dictionary, owned_card: Dictionary) -> bool:
	var owned_name := _normalized_asset_key(String(owned_card.get("name", "")))
	if owned_name == "":
		return true
	var catalog_name := _normalized_asset_key(String(catalog_card.get("name", "")))
	return catalog_name == owned_name


func _related_card_name_fallbacks(card_name: String) -> Array:
	var clean_name := card_name.strip_edges()
	var base_name := clean_name.rstrip("+")
	var plus_count := clean_name.length() - base_name.length()
	var fallbacks: Array = []
	while plus_count > 0:
		plus_count -= 1
		var suffix := "+".repeat(plus_count)
		var candidate := "%s%s" % [base_name, suffix]
		if candidate != "" and candidate != clean_name and not fallbacks.has(candidate):
			fallbacks.append(candidate)
	return fallbacks


func _copy_catalog_fields(target: Dictionary, catalog_card: Dictionary) -> void:
	for key in [
		"card_art_path",
		"card_frame_name",
		"class_id",
		"class_mark",
		"class_mark_frame",
		"class_name",
		"class_text",
		"class_text_frame",
		"collection_only",
		"collection_stub",
		"description",
		"element_code",
		"enhance_price",
		"evolution_enabled",
		"evolution_recipes",
		"ex_ingredient",
		"fusion_material_ids",
		"frame_name",
		"inventory_requirements",
		"is_multicolor",
		"level_stats",
		"max_atk",
		"max_hp",
		"max_level",
		"missing_sprite",
		"multicolor_catalog_id",
		"multicolor_collection_stub",
		"new_skill",
		"og_c_proba",
		"og_class_id",
		"og_class_label",
		"og_d_proba",
		"og_grade",
		"primary_color",
		"price",
		"role_name",
		"secondary_color",
		"skill",
		"sprite",
		"sprite_path",
		"stat_quality",
		"status",
		"status_raw",
		"source_note",
		"type_colors",
		"upgrade_to_id",
	]:
		if not catalog_card.has(key):
			continue
		var value = catalog_card[key]
		if key == "evolution_recipes":
			target[key] = _copy_evolution_recipes(value)
			continue
		if value is Dictionary or value is Array:
			target[key] = value.duplicate(true)
		else:
			target[key] = value


func _merge_catalog_card_fallback(primary_card: Dictionary, fallback_card: Dictionary) -> Dictionary:
	var merged := primary_card.duplicate(true)
	if fallback_card.is_empty():
		return merged
	for key in fallback_card.keys():
		if merged.has(key) and not _catalog_value_needs_fallback(String(key), merged[key]):
			continue
		var value = fallback_card[key]
		if String(key) == "evolution_recipes":
			merged[key] = _copy_evolution_recipes(value)
			continue
		if value is Dictionary or value is Array:
			merged[key] = value.duplicate(true)
		else:
			merged[key] = value
	return merged


func _load_image_from_disk(path: String) -> Image:
	if not FileAccess.file_exists(path):
		return null

	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		return null

	var image := Image.new()
	if _is_webp(bytes):
		if image.load_webp_from_buffer(bytes) == OK:
			return image
	elif _is_png(bytes):
		if image.load_png_from_buffer(bytes) == OK:
			return image
	elif _is_jpg(bytes):
		if image.load_jpg_from_buffer(bytes) == OK:
			return image

	var fallback := Image.load_from_file(path)
	if fallback != null and not fallback.is_empty():
		return fallback
	return null


func _is_webp(bytes: PackedByteArray) -> bool:
	return bytes.size() >= 12 \
		and bytes[0] == 0x52 and bytes[1] == 0x49 and bytes[2] == 0x46 and bytes[3] == 0x46 \
		and bytes[8] == 0x57 and bytes[9] == 0x45 and bytes[10] == 0x42 and bytes[11] == 0x50


func _is_png(bytes: PackedByteArray) -> bool:
	return bytes.size() >= 8 \
		and bytes[0] == 0x89 and bytes[1] == 0x50 and bytes[2] == 0x4E and bytes[3] == 0x47 \
		and bytes[4] == 0x0D and bytes[5] == 0x0A and bytes[6] == 0x1A and bytes[7] == 0x0A


func _is_jpg(bytes: PackedByteArray) -> bool:
	return bytes.size() >= 3 and bytes[0] == 0xFF and bytes[1] == 0xD8 and bytes[2] == 0xFF


func _load_data() -> void:
	if not _shared_data_cache.is_empty():
		_apply_shared_data_cache()
		return
	_load_data_uncached()
	_store_shared_data_cache()


func _load_data_uncached() -> void:
	_load_asset_map()
	_load_fallback_card_data(DATA_PATH)
	if _load_card_data_file(MASTER_DATA_PATH):
		_merge_missing_primary_catalog_fields()
		_apply_og_card_probability_fields()
		_repair_missing_upgrade_chain_stats()
		_apply_multicolor_catalog_runtime_overlay()
		_build_drop_metadata()
		return

	_load_card_data_file(DATA_PATH)
	_apply_og_card_probability_fields()
	_repair_missing_upgrade_chain_stats()
	_apply_multicolor_catalog_runtime_overlay()
	_build_drop_metadata()


func _store_shared_data_cache() -> void:
	_shared_data_cache = {
		"shared_art_path": shared_art_path,
		"notes": notes,
		"cards": cards.duplicate(true),
		"cards_by_id": cards_by_id.duplicate(true),
		"cards_by_name": cards_by_name.duplicate(true),
		"fallback_cards_by_id": fallback_cards_by_id.duplicate(true),
		"fallback_cards_by_name": fallback_cards_by_name.duplicate(true),
		"asset_ids_by_name": asset_ids_by_name.duplicate(true),
		"drop_metadata_by_id": drop_metadata_by_id.duplicate(true),
		"family_ids_by_root": family_ids_by_root.duplicate(true),
	}


func _apply_shared_data_cache() -> void:
	shared_art_path = String(_shared_data_cache.get("shared_art_path", ""))
	notes = String(_shared_data_cache.get("notes", ""))
	cards = _duplicate_card_array(_shared_data_cache.get("cards", []))
	cards_by_id = _duplicate_card_dictionary(_shared_data_cache.get("cards_by_id", {}))
	cards_by_name = _duplicate_card_dictionary(_shared_data_cache.get("cards_by_name", {}))
	fallback_cards_by_id = _duplicate_card_dictionary(_shared_data_cache.get("fallback_cards_by_id", {}))
	fallback_cards_by_name = _duplicate_card_dictionary(_shared_data_cache.get("fallback_cards_by_name", {}))
	var asset_cache: Variant = _shared_data_cache.get("asset_ids_by_name", {})
	asset_ids_by_name = asset_cache.duplicate(true) if asset_cache is Dictionary else {}
	var metadata_cache: Variant = _shared_data_cache.get("drop_metadata_by_id", {})
	drop_metadata_by_id = metadata_cache.duplicate(true) if metadata_cache is Dictionary else {}
	var family_cache: Variant = _shared_data_cache.get("family_ids_by_root", {})
	family_ids_by_root = family_cache.duplicate(true) if family_cache is Dictionary else {}


func _duplicate_card_array(value: Variant) -> Array:
	var result: Array = []
	if value is not Array:
		return result
	for card_variant in value:
		if card_variant is Dictionary:
			result.append(_duplicate_card(card_variant as Dictionary))
	return result


func _duplicate_card_dictionary(value: Variant) -> Dictionary:
	var result: Dictionary = {}
	if value is not Dictionary:
		return result
	for key in (value as Dictionary).keys():
		var card_variant = (value as Dictionary)[key]
		result[key] = _duplicate_card(card_variant as Dictionary) if card_variant is Dictionary else card_variant
	return result


func _load_fallback_card_data(path: String) -> void:
	fallback_cards_by_id.clear()
	fallback_cards_by_name.clear()
	if not FileAccess.file_exists(path):
		return

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return

	var parsed = JSON.parse_string(file.get_as_text())
	if parsed is not Dictionary:
		return

	for entry in parsed.get("cards", []):
		if entry is not Dictionary:
			continue
		var card: Dictionary = entry.duplicate(true)
		var catalog_id := int(card.get("catalog_id", card.get("id", -1)))
		if catalog_id > 0:
			fallback_cards_by_id[catalog_id] = card
		var name_key := String(card.get("name", "")).strip_edges().to_lower()
		if name_key != "" and not fallback_cards_by_name.has(name_key):
			fallback_cards_by_name[name_key] = card


func _merge_missing_primary_catalog_fields() -> void:
	for index in cards.size():
		if cards[index] is not Dictionary:
			continue
		var primary_card: Dictionary = cards[index]
		var catalog_id := int(primary_card.get("catalog_id", primary_card.get("id", -1)))
		var fallback_card: Dictionary = fallback_cards_by_id.get(catalog_id, {})
		if fallback_card.is_empty():
			var name_key := String(primary_card.get("name", "")).strip_edges().to_lower()
			fallback_card = fallback_cards_by_name.get(name_key, {})
		if fallback_card.is_empty():
			continue
		cards[index] = _merge_catalog_card_fallback(primary_card, fallback_card)
		var merged_card: Dictionary = cards[index]
		var primary_level_stats: Variant = primary_card.get("level_stats", {})
		var fallback_level_stats: Variant = fallback_card.get("level_stats", {})
		if _catalog_value_is_empty(primary_level_stats) and fallback_level_stats is Dictionary and not (fallback_level_stats as Dictionary).is_empty():
			merged_card["level_stats"] = (fallback_level_stats as Dictionary).duplicate(true)
			var fallback_max_level: int = int(fallback_card.get("max_level", 0))
			if fallback_max_level > 0:
				merged_card["max_level"] = fallback_max_level
			var fallback_max_atk: int = int(fallback_card.get("max_atk", 0))
			if fallback_max_atk > 0:
				merged_card["max_atk"] = fallback_max_atk
			var fallback_max_hp: int = int(fallback_card.get("max_hp", 0))
			if fallback_max_hp > 0:
				merged_card["max_hp"] = fallback_max_hp
		var primary_upgrade_stats: Variant = primary_card.get("upgrade_stats", {})
		var fallback_upgrade_stats: Variant = fallback_card.get("upgrade_stats", {})
		if _catalog_value_is_empty(primary_upgrade_stats) and fallback_upgrade_stats is Dictionary and not (fallback_upgrade_stats as Dictionary).is_empty():
			merged_card["upgrade_stats"] = (fallback_upgrade_stats as Dictionary).duplicate(true)
		var primary_upgrade_levels: Variant = primary_card.get("upgrade_levels", [])
		var fallback_upgrade_levels: Variant = fallback_card.get("upgrade_levels", [])
		if _catalog_value_is_empty(primary_upgrade_levels) and fallback_upgrade_levels is Array and not (fallback_upgrade_levels as Array).is_empty():
			merged_card["upgrade_levels"] = (fallback_upgrade_levels as Array).duplicate(true)
		if catalog_id > 0:
			cards_by_id[catalog_id] = merged_card
		var merged_name_key := String(merged_card.get("name", "")).strip_edges().to_lower()
		if merged_name_key != "":
			cards_by_name[merged_name_key] = merged_card


func _repair_missing_upgrade_chain_stats() -> void:
	var chains := {}
	for index in cards.size():
		var card := cards[index] as Dictionary
		if card == null:
			continue
		var card_name := String(card.get("name", "")).strip_edges()
		if card_name == "":
			continue
		var base_name := card_name.rstrip("+")
		if base_name == "":
			continue
		if not chains.has(base_name):
			chains[base_name] = []
		(chains[base_name] as Array).append({
			"index": index,
			"plus": card_name.length() - base_name.length(),
			"card": card,
		})

	for base_name in chains.keys():
		var entries: Array = chains[base_name]
		entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var a_plus := int(a.get("plus", 0))
			var b_plus := int(b.get("plus", 0))
			if a_plus != b_plus:
				return a_plus < b_plus
			var a_card := a.get("card", {}) as Dictionary
			var b_card := b.get("card", {}) as Dictionary
			return int(a_card.get("catalog_id", a_card.get("id", 0))) < int(b_card.get("catalog_id", b_card.get("id", 0)))
		)

		var repaired_by_plus := {}
		for entry_variant in entries:
			var entry := entry_variant as Dictionary
			var card := entry.get("card", {}) as Dictionary
			if card == null or card.is_empty():
				continue
			var plus_count := int(entry.get("plus", 0))
			if _card_has_complete_atk_hp(card):
				repaired_by_plus[plus_count] = card
				continue
			if plus_count < 2:
				continue
			var previous := repaired_by_plus.get(plus_count - 1, {}) as Dictionary
			var before_previous := repaired_by_plus.get(plus_count - 2, {}) as Dictionary
			if previous == null or before_previous == null or previous.is_empty() or before_previous.is_empty():
				continue
			var repaired := _synthesize_upgrade_chain_card(card, previous, before_previous)
			if repaired.is_empty():
				continue
			var card_index := int(entry.get("index", -1))
			if card_index < 0 or card_index >= cards.size():
				continue
			cards[card_index] = repaired
			repaired_by_plus[plus_count] = repaired

	_rebuild_card_indexes()


func _apply_og_card_probability_fields() -> void:
	var fields_by_id := _load_og_card_probability_fields()
	if fields_by_id.is_empty():
		return
	for index in cards.size():
		if cards[index] is not Dictionary:
			continue
		var card: Dictionary = cards[index]
		_apply_og_card_probability_fields_to_card(card, fields_by_id)
	for catalog_id in fallback_cards_by_id.keys():
		var card_variant = fallback_cards_by_id[catalog_id]
		if card_variant is Dictionary:
			_apply_og_card_probability_fields_to_card(card_variant as Dictionary, fields_by_id)
	_rebuild_card_indexes()


func _load_og_card_probability_fields() -> Dictionary:
	if not FileAccess.file_exists(OG_CARD_PROBABILITY_PATH):
		return {}
	var file := FileAccess.open(OG_CARD_PROBABILITY_PATH, FileAccess.READ)
	if file == null:
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	if parsed is not Dictionary:
		return {}
	var raw_cards_by_id: Variant = (parsed as Dictionary).get("cards_by_id", {})
	if raw_cards_by_id is not Dictionary:
		return {}
	var fields_by_id := {}
	for raw_id in (raw_cards_by_id as Dictionary).keys():
		var card_id := String(raw_id).to_int()
		if card_id <= 0:
			continue
		var entry_variant = (raw_cards_by_id as Dictionary)[raw_id]
		if entry_variant is not Dictionary:
			continue
		var entry := entry_variant as Dictionary
		fields_by_id[card_id] = {
			"og_grade": int(entry.get("og_grade", 0)),
			"og_c_proba": int(entry.get("og_c_proba", 0)),
			"og_d_proba": int(entry.get("og_d_proba", 0)),
		}
	return fields_by_id


func _apply_og_card_probability_fields_to_card(card: Dictionary, fields_by_id: Dictionary) -> void:
	var catalog_id := int(card.get("catalog_id", card.get("id", -1)))
	if catalog_id <= 0 or not fields_by_id.has(catalog_id):
		return
	var fields := fields_by_id[catalog_id] as Dictionary
	if fields == null:
		return
	card["og_grade"] = int(fields.get("og_grade", 0))
	card["og_c_proba"] = int(fields.get("og_c_proba", 0))
	card["og_d_proba"] = int(fields.get("og_d_proba", 0))


func _apply_multicolor_catalog_runtime_overlay() -> void:
	for index in cards.size():
		if cards[index] is not Dictionary:
			continue
		cards[index] = multicolor_catalog.enrich_card(cards[index] as Dictionary)
	var existing_ids := {}
	for card_variant in cards:
		if card_variant is not Dictionary:
			continue
		var card := card_variant as Dictionary
		var catalog_id := int(card.get("catalog_id", card.get("id", -1)))
		if catalog_id > 0:
			existing_ids[catalog_id] = true
	for stub_variant in multicolor_catalog.get_collection_stub_cards():
		if stub_variant is not Dictionary:
			continue
		var stub := stub_variant as Dictionary
		var catalog_id := int(stub.get("catalog_id", stub.get("id", -1)))
		if catalog_id <= 0 or existing_ids.has(catalog_id):
			continue
		cards.append(stub)
		existing_ids[catalog_id] = true
	cards.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return String(a.get("name", "")).nocasecmp_to(String(b.get("name", ""))) < 0
	)
	_rebuild_card_indexes()


func _build_drop_metadata() -> void:
	drop_metadata_by_id.clear()
	family_ids_by_root.clear()
	var catalog_ids: Array = []
	for card_variant in cards:
		if card_variant is not Dictionary:
			continue
		var card := card_variant as Dictionary
		var catalog_id := int(card.get("catalog_id", card.get("id", -1)))
		if catalog_id > 0:
			catalog_ids.append(catalog_id)
	catalog_ids.sort()

	var incoming_parent_by_child := {}
	for catalog_id_variant in catalog_ids:
		var catalog_id := int(catalog_id_variant)
		var card: Dictionary = cards_by_id.get(catalog_id, {}) if cards_by_id.get(catalog_id, {}) is Dictionary else {}
		if card.is_empty():
			continue
		var upgrade_to_id := _catalog_int(card.get("upgrade_to_id", -1), -1)
		if upgrade_to_id <= 0 or not cards_by_id.has(upgrade_to_id):
			continue
		var existing_parent := _catalog_int(incoming_parent_by_child.get(upgrade_to_id, 0), 0)
		if existing_parent <= 0 or catalog_id < existing_parent:
			incoming_parent_by_child[upgrade_to_id] = catalog_id

	for catalog_id_variant in catalog_ids:
		var catalog_id := int(catalog_id_variant)
		var card: Dictionary = cards_by_id.get(catalog_id, {}) if cards_by_id.get(catalog_id, {}) is Dictionary else {}
		if card.is_empty():
			continue
		var chain_info := _drop_chain_root_and_stage(catalog_id, incoming_parent_by_child)
		var family_root_id := int(chain_info.get("family_root_id", catalog_id))
		var evolution_stage := int(chain_info.get("evolution_stage", 0))
		var name := String(card.get("name", "")).strip_edges()
		var base_name := name.rstrip("+")
		var has_plus_suffix := name != "" and base_name != name
		var is_strict_base := evolution_stage == 0 and not has_plus_suffix
		var metadata := {
			"catalog_id": catalog_id,
			"family_root_id": family_root_id,
			"evolution_stage": evolution_stage,
			"is_strict_base": is_strict_base,
			"is_evolved": evolution_stage > 0 or has_plus_suffix,
			"drop_form": "base" if is_strict_base else "evolved",
		}
		drop_metadata_by_id[catalog_id] = metadata
		if not family_ids_by_root.has(family_root_id):
			family_ids_by_root[family_root_id] = []
		(family_ids_by_root[family_root_id] as Array).append(catalog_id)

	for root_variant in family_ids_by_root.keys():
		var root_id := int(root_variant)
		var family_ids: Array = family_ids_by_root[root_id]
		family_ids.sort_custom(func(a: int, b: int) -> bool:
			var a_meta: Dictionary = drop_metadata_by_id.get(a, {}) if drop_metadata_by_id.get(a, {}) is Dictionary else {}
			var b_meta: Dictionary = drop_metadata_by_id.get(b, {}) if drop_metadata_by_id.get(b, {}) is Dictionary else {}
			var a_stage := int(a_meta.get("evolution_stage", 0))
			var b_stage := int(b_meta.get("evolution_stage", 0))
			if a_stage != b_stage:
				return a_stage < b_stage
			return a < b
		)
		family_ids_by_root[root_id] = family_ids


func _drop_chain_root_and_stage(catalog_id: int, incoming_parent_by_child: Dictionary) -> Dictionary:
	var current_id := int(catalog_id)
	var root_id := current_id
	var stage := 0
	var visited := {}
	while current_id > 0 and incoming_parent_by_child.has(current_id):
		if visited.has(current_id):
			break
		visited[current_id] = true
		var parent_id := int(incoming_parent_by_child.get(current_id, 0))
		if parent_id <= 0:
			break
		root_id = parent_id
		current_id = parent_id
		stage += 1
	return {
		"family_root_id": root_id,
		"evolution_stage": stage,
	}


func _card_has_complete_atk_hp(card: Dictionary) -> bool:
	if _catalog_int(card.get("atk", 0), 0) <= 0 or _catalog_int(card.get("hp", 0), 0) <= 0:
		return false
	var max_level := maxi(_catalog_int(card.get("max_level", 1), 1), 1)
	var level_stats: Variant = card.get("level_stats", {})
	if level_stats is not Dictionary or (level_stats as Dictionary).is_empty():
		return true
	for level in range(1, max_level + 1):
		var stats = (level_stats as Dictionary).get(str(level), {})
		if stats is not Dictionary:
			return false
		if _catalog_int((stats as Dictionary).get("atk", 0), 0) <= 0:
			return false
		if _catalog_int((stats as Dictionary).get("hp", 0), 0) <= 0:
			return false
	return true


func _synthesize_upgrade_chain_card(source_card: Dictionary, previous_card: Dictionary, before_previous_card: Dictionary) -> Dictionary:
	var max_level := maxi(_catalog_int(source_card.get("max_level", previous_card.get("max_level", before_previous_card.get("max_level", 10))), 10), 1)
	var previous_max_level := maxi(_catalog_int(previous_card.get("max_level", max_level), max_level), 1)
	var before_max_level := maxi(_catalog_int(before_previous_card.get("max_level", previous_max_level), previous_max_level), 1)
	max_level = mini(max_level, mini(previous_max_level, before_max_level))
	if max_level <= 0:
		return {}

	var synthesized := source_card.duplicate(true)
	var level_stats := {}
	for level in range(1, max_level + 1):
		var previous_row := _catalog_level_stats_row(previous_card, level)
		var before_row := _catalog_level_stats_row(before_previous_card, level)
		if previous_row.is_empty() or before_row.is_empty():
			return {}
		var source_row := _catalog_level_stats_row(source_card, level)
		var row := source_row.duplicate(true)
		row["level"] = level
		row["atk"] = _catalog_extrapolated_int(previous_row.get("atk", 0), before_row.get("atk", 0))
		row["hp"] = _catalog_extrapolated_int(previous_row.get("hp", 0), before_row.get("hp", 0))
		row["fixed_atk"] = source_row.get("fixed_atk", null) if source_row.has("fixed_atk") else null
		row["fixed_hp"] = source_row.get("fixed_hp", null) if source_row.has("fixed_hp") else null
		row["exp"] = source_row.get("exp", previous_row.get("exp", before_row.get("exp", 0)))
		if _catalog_int(row.get("atk", 0), 0) <= 0 or _catalog_int(row.get("hp", 0), 0) <= 0:
			return {}
		level_stats[str(level)] = row

	var level_one := level_stats.get("1", {}) as Dictionary
	var max_row := level_stats.get(str(max_level), {}) as Dictionary
	if level_one == null or max_row == null or level_one.is_empty() or max_row.is_empty():
		return {}

	synthesized["level_stats"] = level_stats
	synthesized["max_level"] = max_level
	synthesized["atk"] = _catalog_int(level_one.get("atk", 0), 0)
	synthesized["hp"] = _catalog_int(level_one.get("hp", 0), 0)
	synthesized["max_atk"] = _catalog_int(max_row.get("atk", 0), 0)
	synthesized["max_hp"] = _catalog_int(max_row.get("hp", 0), 0)
	synthesized["upgrade_levels"] = ["base", "max"]
	synthesized["upgrade_stats"] = {
		"base": {
			"atk": synthesized["atk"],
			"hp": synthesized["hp"],
		},
		"max": {
			"atk": synthesized["max_atk"],
			"hp": synthesized["max_hp"],
		},
	}
	for economy_key in ["price", "sell_price", "enhance_price", "ex_ingredient"]:
		var repaired_value := _catalog_extrapolated_int(previous_card.get(economy_key, 0), before_previous_card.get(economy_key, 0))
		if repaired_value > 0 and _catalog_int(synthesized.get(economy_key, 0), 0) <= 0:
			synthesized[economy_key] = repaired_value
	var stat_quality: Variant = synthesized.get("stat_quality", {})
	stat_quality = stat_quality.duplicate(true) if stat_quality is Dictionary else {}
	stat_quality["missing_atk_hp_levels"] = []
	stat_quality["has_complete_atk_hp"] = true
	stat_quality["synthesized_upgrade_stats"] = true
	stat_quality["synthesis_note"] = "Source row had zero/null ATK/HP; stats were extrapolated from the two prior upgrade variants."
	synthesized["stat_quality"] = stat_quality
	return synthesized


func _catalog_level_stats_row(card: Dictionary, level: int) -> Dictionary:
	var level_stats: Variant = card.get("level_stats", {})
	if level_stats is Dictionary:
		var stats = (level_stats as Dictionary).get(str(level), {})
		if stats is Dictionary and _catalog_int((stats as Dictionary).get("atk", 0), 0) > 0 and _catalog_int((stats as Dictionary).get("hp", 0), 0) > 0:
			return (stats as Dictionary).duplicate(true)
	if level == 1 and _catalog_int(card.get("atk", 0), 0) > 0 and _catalog_int(card.get("hp", 0), 0) > 0:
		return {
			"level": 1,
			"atk": _catalog_int(card.get("atk", 0), 0),
			"hp": _catalog_int(card.get("hp", 0), 0),
			"exp": 0,
		}
	var max_level := maxi(_catalog_int(card.get("max_level", 1), 1), 1)
	if level == max_level and _catalog_int(card.get("max_atk", 0), 0) > 0 and _catalog_int(card.get("max_hp", 0), 0) > 0:
		return {
			"level": max_level,
			"atk": _catalog_int(card.get("max_atk", 0), 0),
			"hp": _catalog_int(card.get("max_hp", 0), 0),
			"exp": 0,
		}
	return {}


func _catalog_extrapolated_int(previous_value: Variant, before_previous_value: Variant) -> int:
	var previous_int := _catalog_int(previous_value, 0)
	var before_int := _catalog_int(before_previous_value, 0)
	if previous_int <= 0:
		return 0
	var delta := previous_int - before_int
	if before_int <= 0:
		delta = 0
	return maxi(previous_int + delta, 1)


func _catalog_int(value: Variant, fallback: int = 0) -> int:
	match typeof(value):
		TYPE_INT:
			return int(value)
		TYPE_FLOAT:
			return int(value)
		TYPE_STRING, TYPE_STRING_NAME:
			var text := String(value).strip_edges()
			return fallback if text == "" else text.to_int()
		_:
			return fallback


func _rebuild_card_indexes() -> void:
	cards_by_id.clear()
	cards_by_name.clear()
	for card_variant in cards:
		var card := card_variant as Dictionary
		if card == null:
			continue
		var catalog_id := int(card.get("catalog_id", card.get("id", -1)))
		if catalog_id > 0:
			cards_by_id[catalog_id] = card
		var name_key := String(card.get("name", "")).strip_edges().to_lower()
		if name_key != "" and not cards_by_name.has(name_key):
			cards_by_name[name_key] = card


func _catalog_value_is_empty(value: Variant) -> bool:
	if value == null:
		return true
	if value is Dictionary:
		return (value as Dictionary).is_empty()
	if value is Array:
		return (value as Array).is_empty()
	if typeof(value) == TYPE_STRING:
		return String(value).strip_edges() == ""
	return false


func _catalog_value_needs_fallback(key: String, value: Variant) -> bool:
	if value == null:
		return true
	if key in ["card_art_path", "art_path", "unit_path"]:
		var resource_path := str(value).strip_edges()
		return resource_path == "" or not _resource_path_exists(resource_path)
	if key in ["description", "status", "status_raw", "skill", "new_skill", "battle_skill_name"]:
		var text := str(value).strip_edges().to_lower()
		return text == "" or text == "unknown" or text == "coming soon." or text == "coming soon"
	if key in ["price", "sell_price", "enhance_price", "ex_ingredient", "max_level", "max_atk", "max_hp", "upgrade_to_id"]:
		return int(value) <= 0
	return _catalog_value_is_empty(value)


func _resource_path_exists(path: String) -> bool:
	var normalized_path := path.replace("\\", "/").strip_edges()
	if normalized_path == "":
		return false
	if normalized_path.begins_with("res://"):
		if ResourceLoader.exists(normalized_path):
			return true
		return FileAccess.file_exists(ProjectSettings.globalize_path(normalized_path))
	return FileAccess.file_exists(normalized_path)


func _load_card_data_file(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false

	var parsed = JSON.parse_string(file.get_as_text())
	if parsed is not Dictionary:
		return false

	shared_art_path = String(parsed.get("shared_art_path", ""))
	notes = String(parsed.get("notes", ""))
	cards.clear()
	cards_by_id.clear()
	cards_by_name.clear()

	for entry in parsed.get("cards", []):
		if entry is not Dictionary:
			continue
		var card: Dictionary = _duplicate_card(entry)
		cards.append(card)
		var catalog_id := int(card.get("catalog_id", card.get("id", -1)))
		if catalog_id > 0:
			cards_by_id[catalog_id] = card
		var name_key := String(card.get("name", "")).strip_edges().to_lower()
		if name_key != "" and not cards_by_name.has(name_key):
			cards_by_name[name_key] = card

	cards.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return String(a.get("name", "")).nocasecmp_to(String(b.get("name", ""))) < 0
	)
	return true


func _duplicate_card(card: Dictionary) -> Dictionary:
	var copy := card.duplicate(true)
	if card.has("evolution_recipes"):
		copy["evolution_recipes"] = _copy_evolution_recipes(card.get("evolution_recipes", []))
	return copy


func _copy_evolution_recipes(value: Variant) -> Array:
	var recipes: Array = []
	if value is not Array:
		return recipes
	for recipe_variant in value:
		if recipe_variant is not Dictionary:
			continue
		var recipe := recipe_variant as Dictionary
		var material_ids: Array = []
		var raw_material_ids: Variant = recipe.get("material_catalog_ids", [])
		if raw_material_ids is Array:
			for material_id_variant in raw_material_ids:
				material_ids.append(int(material_id_variant))
		recipes.append({
			"material_catalog_ids": material_ids,
			"result_catalog_id": int(recipe.get("result_catalog_id", 0)),
		})
	return recipes


func _load_asset_map() -> void:
	asset_ids_by_name.clear()
	if not FileAccess.file_exists(ASSET_MAP_PATH):
		return

	var file := FileAccess.open(ASSET_MAP_PATH, FileAccess.READ)
	if file == null:
		return

	var parsed = JSON.parse_string(file.get_as_text())
	if parsed is not Dictionary:
		return

	var map_data = parsed.get("assets_by_name", {})
	if map_data is not Dictionary:
		return

	for key in map_data.keys():
		var asset_id := int(map_data[key])
		if asset_id > 0:
			asset_ids_by_name[String(key).strip_edges().to_lower()] = asset_id
