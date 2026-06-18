class_name CardFaceCropCatalog
extends RefCounted

const CardCatalogScript := preload("res://scripts/card_catalog.gd")

const MANIFEST_PATH := "res://data/card_face_crop_manifest.json"
const DEFAULT_CROP_SET := "face"
const FALLBACK_CARD_ID := 329
const REF_SPRITE_FOLDER := "res://ref/sprites"
const FALLBACK_CARD_ART_PATH := "res://ref/sprites/card_001.jpg"
const FULL_CARD_SOURCE_MIN_SIZE := Vector2i(400, 500)

var _manifest_path := MANIFEST_PATH
var _manifest: Dictionary = {}
var _sets: Dictionary = {}
var _texture_cache: Dictionary = {}
var _card_catalog: RefCounted = CardCatalogScript.new()


func _init(manifest_path: String = MANIFEST_PATH) -> void:
	_manifest_path = manifest_path
	_load_manifest()


func has_crop(card_id: int, crop_set: String = DEFAULT_CROP_SET) -> bool:
	return not _raw_spec(card_id, crop_set).is_empty()


func get_crop_spec(card_id: int, crop_set: String = DEFAULT_CROP_SET) -> Dictionary:
	return _raw_spec(card_id, crop_set).duplicate(true)


func get_crop_texture(card_id: int, crop_set: String = DEFAULT_CROP_SET) -> Texture2D:
	var resolved := _resolve_crop_texture(card_id, crop_set)
	var texture: Texture2D = resolved.get("texture", null)
	return texture


func get_crop_debug_info(card_id: int, crop_set: String = DEFAULT_CROP_SET) -> Dictionary:
	var resolved := _resolve_crop_texture(card_id, crop_set)
	resolved.erase("texture")
	return resolved


func get_card_art_path(card_id: int) -> String:
	var direct_path := "%s/card_%03d.jpg" % [REF_SPRITE_FOLDER, card_id]
	if _resource_path_exists(direct_path) and _is_valid_card_art_path(direct_path):
		return direct_path
	var card: Dictionary = {}
	if _card_catalog.has_method("find_card_by_id"):
		card = _card_catalog.call("find_card_by_id", card_id)
	if not card.is_empty() and _card_catalog.has_method("get_best_card_art_path"):
		var catalog_path := String(_card_catalog.call("get_best_card_art_path", card)).strip_edges()
		if _resource_path_exists(catalog_path) and _is_valid_card_art_path(catalog_path):
			return catalog_path
	return FALLBACK_CARD_ART_PATH


func get_card_art_texture(card_id: int) -> Texture2D:
	var texture := _load_texture(get_card_art_path(card_id))
	if _is_valid_texture(texture):
		return texture
	return _card_catalog.call("get_shared_art_texture") as Texture2D


func get_manifest_summary() -> Dictionary:
	var summary := {
		"path": _manifest_path,
		"schema_version": int(_manifest.get("schema_version", 0)),
		"sets": {},
	}
	for set_name in _sets.keys():
		var set_data: Dictionary = _sets.get(set_name, {})
		summary["sets"][set_name] = {
			"file": String(set_data.get("file", "")),
			"image_count": int(set_data.get("image_count", 0)),
			"module_count": int(set_data.get("module_count", 0)),
			"entry_count": (set_data.get("entries", {}) as Dictionary).size(),
		}
	return summary


func clear_runtime_caches() -> void:
	_texture_cache.clear()


func _load_manifest() -> void:
	_manifest.clear()
	_sets.clear()
	if not FileAccess.file_exists(_manifest_path):
		push_warning("Card face crop manifest is missing: %s" % _manifest_path)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_manifest_path))
	if parsed is not Dictionary:
		push_warning("Card face crop manifest did not parse as a Dictionary: %s" % _manifest_path)
		return
	_manifest = parsed
	_sets = _manifest.get("sets", {}) if _manifest.get("sets", {}) is Dictionary else {}


func _resolve_crop_texture(card_id: int, crop_set: String) -> Dictionary:
	var normalized_set := _normalized_crop_set(crop_set)
	var cache_key := "%s:%d" % [normalized_set, card_id]
	if _texture_cache.has(cache_key):
		var cached: Dictionary = _texture_cache[cache_key]
		return cached.duplicate(false)

	var requested := _texture_from_card_spec(card_id, normalized_set)
	if bool(requested.get("ok", false)):
		requested["requested_card_id"] = card_id
		requested["resolved_card_id"] = card_id
		requested["crop_set"] = normalized_set
		requested["used_fallback"] = false
		_texture_cache[cache_key] = requested
		return requested.duplicate(false)

	if card_id != FALLBACK_CARD_ID:
		var fallback := _texture_from_card_spec(FALLBACK_CARD_ID, normalized_set)
		if bool(fallback.get("ok", false)):
			fallback["requested_card_id"] = card_id
			fallback["resolved_card_id"] = FALLBACK_CARD_ID
			fallback["crop_set"] = normalized_set
			fallback["used_fallback"] = true
			fallback["fallback_reason"] = String(requested.get("reason", "unavailable"))
			_texture_cache[cache_key] = fallback
			return fallback.duplicate(false)

	var card_art_texture := get_card_art_texture(card_id)
	var resolved := {
		"ok": card_art_texture != null,
		"texture": card_art_texture,
		"requested_card_id": card_id,
		"resolved_card_id": card_id,
		"crop_set": normalized_set,
		"used_fallback": true,
		"fallback_reason": String(requested.get("reason", "unavailable")),
		"source_path": get_card_art_path(card_id),
		"source_size": _texture_size_array(card_art_texture),
		"raw_rect": [],
		"scaled_rect": [],
		"mode": "card_art_fallback",
	}
	_texture_cache[cache_key] = resolved
	return resolved.duplicate(false)


func _texture_from_card_spec(card_id: int, crop_set: String) -> Dictionary:
	var spec := _raw_spec(card_id, crop_set)
	if spec.is_empty():
		return {"ok": false, "reason": "missing_crop_spec"}
	var source_path := _source_path_for_spec(spec)
	var source_texture := _load_texture(source_path)
	if not _is_valid_texture(source_texture):
		return {
			"ok": false,
			"reason": "invalid_source_texture",
			"source_path": source_path,
			"raw_rect": _raw_rect_array(spec),
		}
	var image := source_texture.get_image()
	if image == null or image.is_empty():
		return {
			"ok": false,
			"reason": "source_image_unavailable",
			"source_path": source_path,
			"raw_rect": _raw_rect_array(spec),
		}
	var raw_rect := _raw_rect(spec)
	var scaled_rect := _scaled_rect_for_image(raw_rect, Vector2i(image.get_width(), image.get_height()))
	if scaled_rect.size.x <= 0 or scaled_rect.size.y <= 0:
		return {
			"ok": false,
			"reason": "invalid_scaled_rect",
			"source_path": source_path,
			"raw_rect": _rect_to_array(raw_rect),
			"scaled_rect": _rect_to_array(scaled_rect),
			"source_size": [image.get_width(), image.get_height()],
		}
	var cropped := image.get_region(scaled_rect)
	if cropped == null or cropped.is_empty():
		return {
			"ok": false,
			"reason": "crop_failed",
			"source_path": source_path,
			"raw_rect": _rect_to_array(raw_rect),
			"scaled_rect": _rect_to_array(scaled_rect),
			"source_size": [image.get_width(), image.get_height()],
		}
	var cropped_texture := ImageTexture.create_from_image(cropped)
	return {
		"ok": cropped_texture != null,
		"texture": cropped_texture,
		"reason": "",
		"source_path": source_path,
		"source_size": [image.get_width(), image.get_height()],
		"raw_rect": _rect_to_array(raw_rect),
		"scaled_rect": _rect_to_array(scaled_rect),
		"mode": "crop",
	}


func _raw_spec(card_id: int, crop_set: String) -> Dictionary:
	var normalized_set := _normalized_crop_set(crop_set)
	var set_data: Dictionary = _sets.get(normalized_set, {})
	var entries: Dictionary = set_data.get("entries", {}) if set_data.get("entries", {}) is Dictionary else {}
	var spec: Dictionary = entries.get(str(card_id), {})
	return spec


func _normalized_crop_set(crop_set: String) -> String:
	var stripped := crop_set.strip_edges()
	if stripped == "":
		return DEFAULT_CROP_SET
	return stripped if _sets.has(stripped) else DEFAULT_CROP_SET


func _source_path_for_spec(spec: Dictionary) -> String:
	var source_name := String(spec.get("source", "")).strip_edges()
	return "%s/%s" % [REF_SPRITE_FOLDER, source_name] if source_name != "" else ""


func _raw_rect(spec: Dictionary) -> Rect2i:
	var rect := _raw_rect_array(spec)
	if rect.size() < 4:
		return Rect2i()
	return Rect2i(Vector2i(int(rect[0]), int(rect[1])), Vector2i(int(rect[2]), int(rect[3])))


func _raw_rect_array(spec: Dictionary) -> Array:
	var rect_value: Variant = spec.get("rect", [])
	return rect_value.duplicate(true) if rect_value is Array else []


func _scaled_rect_for_image(raw_rect: Rect2i, source_size: Vector2i) -> Rect2i:
	if raw_rect.size.x <= 0 or raw_rect.size.y <= 0 or source_size.x <= 0 or source_size.y <= 0:
		return Rect2i()
	var scale := 2.0 if source_size.x >= FULL_CARD_SOURCE_MIN_SIZE.x and source_size.y >= FULL_CARD_SOURCE_MIN_SIZE.y else 1.0
	var scaled_x := int(round(float(raw_rect.position.x) * scale))
	var scaled_y := int(round(float(raw_rect.position.y) * scale))
	var scaled_w := maxi(1, int(round(float(raw_rect.size.x) * scale)))
	var scaled_h := maxi(1, int(round(float(raw_rect.size.y) * scale)))
	var left := clampi(scaled_x, 0, maxi(source_size.x - 1, 0))
	var top := clampi(scaled_y, 0, maxi(source_size.y - 1, 0))
	var right := clampi(scaled_x + scaled_w, left + 1, source_size.x)
	var bottom := clampi(scaled_y + scaled_h, top + 1, source_size.y)
	return Rect2i(Vector2i(left, top), Vector2i(right - left, bottom - top))


func _rect_to_array(rect: Rect2i) -> Array:
	return [rect.position.x, rect.position.y, rect.size.x, rect.size.y]


func _texture_size_array(texture: Texture2D) -> Array:
	return [texture.get_width(), texture.get_height()] if texture != null else []


func _is_valid_card_art_path(path: String) -> bool:
	if not _resource_path_exists(path):
		return false
	return _is_valid_texture(_load_texture(path))


func _resource_path_exists(path: String) -> bool:
	var normalized_path := path.replace("\\", "/").strip_edges()
	if normalized_path == "":
		return false
	if normalized_path.begins_with("res://") or normalized_path.begins_with("user://"):
		return FileAccess.file_exists(normalized_path) or ResourceLoader.exists(normalized_path)
	return FileAccess.file_exists(normalized_path)


func _is_valid_texture(texture: Texture2D) -> bool:
	return texture != null and texture.get_width() > 16 and texture.get_height() > 16


func _load_texture(path: String) -> Texture2D:
	var normalized_path := path.replace("\\", "/").strip_edges()
	if normalized_path == "":
		return null
	if _card_catalog.has_method("load_texture_from_path"):
		return _card_catalog.call("load_texture_from_path", normalized_path) as Texture2D
	return load(normalized_path) as Texture2D
