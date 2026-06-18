class_name HellgateGateCatalog
extends RefCounted

const DEFAULT_CATALOG_PATH := "res://data/hellgate_gate_catalog.json"


static func load_catalog(path: String = DEFAULT_CATALOG_PATH) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("HellgateGateCatalog could not open catalog: %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is not Dictionary:
		push_error("HellgateGateCatalog expected a Dictionary catalog: %s" % path)
		return {}
	var catalog := (parsed as Dictionary).duplicate(true)
	catalog["source_path"] = path
	return catalog
