class_name CardFacePortrait
extends TextureRect

const CardFaceCropCatalogScript := preload("res://scripts/card_face_crop_catalog.gd")
const DEFAULT_STRETCH_MODE := TextureRect.STRETCH_KEEP_ASPECT_CENTERED

@export var initial_card_id := 0
@export var initial_crop_set := "face"
@export var fallback_texture_path := ""

static var _shared_catalog: RefCounted = null

var _card_id := 0
var _crop_set := "face"
var _debug_info: Dictionary = {}


static func clear_shared_caches() -> void:
	if _shared_catalog != null and _shared_catalog.has_method("clear_runtime_caches"):
		_shared_catalog.call("clear_runtime_caches")
	_shared_catalog = null


func _ready() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	if stretch_mode == TextureRect.STRETCH_SCALE:
		stretch_mode = DEFAULT_STRETCH_MODE
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(64.0, 64.0)
	if _card_id <= 0 and initial_card_id > 0:
		_card_id = initial_card_id
	if _crop_set.strip_edges() == "" and initial_crop_set.strip_edges() != "":
		_crop_set = initial_crop_set.strip_edges()
	_refresh_texture()


func _exit_tree() -> void:
	texture = null


func set_card_id(card_id: int, crop_set: String = "") -> void:
	_card_id = card_id
	if crop_set.strip_edges() != "":
		_crop_set = crop_set.strip_edges()
	_refresh_texture()


func set_crop_set(crop_set: String) -> void:
	var normalized := crop_set.strip_edges()
	if normalized == "":
		normalized = "face"
	_crop_set = normalized
	_refresh_texture()


func set_source_row(row: Dictionary) -> void:
	var leader_card_id := _leader_card_id_from_row(row)
	_card_id = leader_card_id
	_refresh_texture()


func debug_crop_info() -> Dictionary:
	return _debug_info.duplicate(true)


func debug_card_id() -> int:
	return _card_id


func debug_crop_set() -> String:
	return _crop_set


func _refresh_texture() -> void:
	if _card_id <= 0:
		texture = _fallback_texture()
		_debug_info = {"ok": texture != null, "reason": "missing_card_id", "requested_card_id": _card_id}
		return
	var catalog := _catalog()
	var crop_texture := catalog.call("get_crop_texture", _card_id, _crop_set) as Texture2D
	texture = crop_texture if crop_texture != null else _fallback_texture()
	_debug_info = catalog.call("get_crop_debug_info", _card_id, _crop_set)


func _fallback_texture() -> Texture2D:
	var path := fallback_texture_path.strip_edges()
	if path == "":
		return null
	return load(path) as Texture2D


func _catalog() -> RefCounted:
	if _shared_catalog == null:
		_shared_catalog = CardFaceCropCatalogScript.new()
	return _shared_catalog


func _leader_card_id_from_row(row: Dictionary) -> int:
	for key in ["leaderCard", "leader_card", "helper_card_id"]:
		var value := _safe_int(row.get(key, 0))
		if value > 0:
			return value
	var image := String(row.get("image", row.get("portrait", ""))).strip_edges()
	if image.begins_with("leaderCard:"):
		var pieces := image.split(":", false, 1)
		if pieces.size() == 2:
			return _safe_int(pieces[1])
	var slot_value: Variant = row.get("slot", [])
	if slot_value is Array:
		for entry in slot_value:
			var slot_card_id := _safe_int(entry)
			if slot_card_id > 0:
				return slot_card_id
	return 0


func _safe_int(value: Variant, fallback: int = 0) -> int:
	if value == null:
		return fallback
	match typeof(value):
		TYPE_INT:
			return int(value)
		TYPE_FLOAT:
			return int(value)
		TYPE_STRING:
			var text := String(value).strip_edges()
			return int(text) if text.is_valid_int() else fallback
		_:
			return fallback
