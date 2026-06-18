extends RefCounted
class_name ItemsCatalog

const MANIFEST_PATH := "res://data/equipment_manifest.json"

var items: Array = []
var items_by_id: Dictionary = {}
var metadata: Dictionary = {}

func _init() -> void:
	load_manifest()

func load_manifest() -> void:
	if not FileAccess.file_exists(MANIFEST_PATH):
		push_error("ItemsCatalog: Manifest file not found at " + MANIFEST_PATH)
		return
		
	var file := FileAccess.open(MANIFEST_PATH, FileAccess.READ)
	var json_text := file.get_as_text()
	file.close()
	
	var json = JSON.new()
	var error = json.parse(json_text)
	if error != OK:
		push_error("ItemsCatalog: JSON Parse Error: ", json.get_error_message(), " at line ", json.get_error_line())
		return
		
	var data = json.data
	items = data.get("items", [])
	metadata = data.get("texture_metadata", {})
	
	for item in items:
		items_by_id[int(item.item_id)] = item

func get_all_items() -> Array:
	return items

func get_item(item_id: int) -> Dictionary:
	return items_by_id.get(item_id, {})

func get_items_by_class(class_id: int) -> Array:
	return items.filter(func(item): return item.class == class_id)
