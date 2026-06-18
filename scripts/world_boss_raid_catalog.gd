class_name WorldBossRaidCatalog
extends RefCounted

const DEFAULT_CATALOG_PATH := "res://data/world_boss_raid_catalog.json"
const MODE_ORDER := ["worldboss", "raid", "bossraid"]
const TRUTH_BOUNDARY_LABEL := "fixture/reconstruction"


static func load_catalog(path: String = DEFAULT_CATALOG_PATH) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("WorldBossRaidCatalog could not open catalog: %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is not Dictionary:
		push_error("WorldBossRaidCatalog expected a Dictionary catalog: %s" % path)
		return {}
	var catalog := (parsed as Dictionary).duplicate(true)
	catalog["source_path"] = path
	return catalog


static func normalize_mode_id(mode_id: Variant) -> String:
	var normalized := str(mode_id).strip_edges().to_lower().replace("-", "_")
	match normalized:
		"worldboss", "world_boss":
			return "worldboss"
		"raid":
			return "raid"
		"bossraid", "boss_raid":
			return "bossraid"
	return ""


static func get_mode(catalog: Dictionary, mode_id: Variant) -> Dictionary:
	var normalized := normalize_mode_id(mode_id)
	if normalized == "":
		return {}
	var modes_variant: Variant = catalog.get("modes", {})
	if modes_variant is not Dictionary:
		return {}
	var mode_variant: Variant = (modes_variant as Dictionary).get(normalized, {})
	return (mode_variant as Dictionary).duplicate(true) if mode_variant is Dictionary else {}


static func list_modes(catalog: Dictionary) -> Array:
	var rows: Array = []
	for mode_id in MODE_ORDER:
		var mode := get_mode(catalog, mode_id)
		if not mode.is_empty():
			rows.append(mode)
	return rows


static func truth_boundary_text(catalog: Dictionary) -> String:
	var boundary_variant: Variant = catalog.get("truth_boundary", {})
	if boundary_variant is Dictionary:
		var boundary := boundary_variant as Dictionary
		var status := str(boundary.get("status", "")).strip_edges()
		var note := str(boundary.get("note", "")).strip_edges()
		return "%s: %s" % [status, note]
	return str(boundary_variant).strip_edges()
