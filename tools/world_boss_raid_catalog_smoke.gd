extends SceneTree

const Catalog := preload("res://scripts/world_boss_raid_catalog.gd")

var _failures: Array[String] = []
var _sprite_name_cache: Dictionary = {}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var catalog := Catalog.load_catalog()
	_check_catalog_shell(catalog)
	for mode_id in Catalog.MODE_ORDER:
		_check_mode(catalog, str(mode_id))

	if _failures.is_empty():
		print("WORLD_BOSS_RAID_CATALOG_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error("FAIL: %s" % failure)
	print("WORLD_BOSS_RAID_CATALOG_SMOKE_FAIL")
	quit(1)


func _check_catalog_shell(catalog: Dictionary) -> void:
	_expect(not catalog.is_empty(), "catalog loads from data/world_boss_raid_catalog.json")
	_expect(int(catalog.get("schema_version", 0)) >= 1, "catalog exposes schema_version")
	_expect(str(catalog.get("source_label", "")).contains("fixture"), "catalog source is fixture-labeled")
	var boundary := _as_dictionary(catalog.get("truth_boundary", {}))
	var boundary_note := str(boundary.get("note", "")).to_lower()
	_expect(str(boundary.get("status", "")) == Catalog.TRUTH_BOUNDARY_LABEL, "truth boundary is explicit fixture/reconstruction")
	_expect(boundary_note.contains("ida") and boundary_note.contains("payload") and boundary_note.contains("proxy/cache") and boundary_note.contains("screenshots"), "truth boundary names required backing evidence")


func _check_mode(catalog: Dictionary, mode_id: String) -> void:
	var mode := Catalog.get_mode(catalog, mode_id)
	_expect(not mode.is_empty(), "%s mode exists" % mode_id)
	_expect(str(mode.get("source_label", "")).contains("fixture"), "%s source is fixture-labeled" % mode_id)
	_expect(str(mode.get("title", "")).strip_edges() != "", "%s title exists" % mode_id)

	var hp := _as_dictionary(mode.get("hp", {}))
	var current_hp := _safe_int(hp.get("current", 0))
	var max_hp := _safe_int(hp.get("max", 0))
	_expect(current_hp > 0, "%s current HP is positive" % mode_id)
	_expect(max_hp > 0 and max_hp >= current_hp, "%s max HP is valid" % mode_id)

	var status := _as_dictionary(mode.get("status", {}))
	_expect(str(status.get("label", "")).strip_edges() != "", "%s status label exists" % mode_id)
	_expect(str(status.get("display_label", "")).strip_edges() != "", "%s display status label exists" % mode_id)

	var season := _as_dictionary(mode.get("season", {}))
	var event := _as_dictionary(mode.get("event", {}))
	var rotation := _as_dictionary(mode.get("rotation", {}))
	_expect(str(season.get("season_id", "")).strip_edges() != "", "%s season metadata exists" % mode_id)
	_expect(str(event.get("event_id", "")).strip_edges() != "", "%s event metadata exists" % mode_id)
	_expect(str(rotation.get("rotation_id", "")).strip_edges() != "", "%s rotation metadata exists" % mode_id)
	_expect(_safe_int(rotation.get("current_hp", 0)) == current_hp, "%s rotation current HP matches hp block" % mode_id)
	_expect(_safe_int(rotation.get("max_hp", 0)) == max_hp, "%s rotation max HP matches hp block" % mode_id)

	var reward_previews := _as_dictionary(mode.get("reward_previews", {}))
	_expect(_as_array(reward_previews.get("preview_rows", [])).size() > 0, "%s reward preview rows exist" % mode_id)
	_expect(_as_array(mode.get("ranking_fallback_rows", [])).size() > 0, "%s ranking fallback rows exist" % mode_id)
	_expect(_as_array(mode.get("result_history_sample_rows", [])).size() > 0, "%s result-history sample rows exist" % mode_id)

	var reset := _as_dictionary(mode.get("reset", {}))
	_expect(str(reset.get("cadence", "")).strip_edges() != "", "%s reset cadence exists" % mode_id)
	_expect(_safe_int(reset.get("attempts_per_reset", 0)) > 0, "%s attempts-per-reset exists" % mode_id)
	var failure_policy := _as_dictionary(reset.get("failure_policy", {}))
	_expect(failure_policy.has("missing_payload"), "%s reset failure policy covers missing payloads" % mode_id)
	_expect(failure_policy.has("stale_rotation"), "%s reset failure policy covers stale rotations" % mode_id)
	_expect(failure_policy.has("commit_failure"), "%s reset failure policy covers commit failure" % mode_id)

	var friend_refresh := _as_dictionary(mode.get("friend_helper_refresh", {}))
	_expect(friend_refresh.has("applies"), "%s friend helper refresh metadata has applies flag" % mode_id)
	_expect(str(friend_refresh.get("refresh_cadence", "")).strip_edges() != "", "%s friend helper refresh cadence exists" % mode_id)
	if mode_id == "bossraid":
		_expect(bool(friend_refresh.get("applies", false)), "BossRaid friend helper refresh applies")
		_expect(_as_array(friend_refresh.get("sample_helper_rows", [])).size() > 0, "BossRaid has sample helper rows")

	var atlas_hints := _as_array(mode.get("atlas_frame_hints", []))
	_expect(atlas_hints.size() > 0, "%s atlas frame hints exist" % mode_id)
	for hint_variant in atlas_hints:
		_check_atlas_hint(mode_id, _as_dictionary(hint_variant))


func _check_atlas_hint(mode_id: String, hint: Dictionary) -> void:
	var atlas_id := str(hint.get("atlas", "")).strip_edges()
	var image_path := str(hint.get("image", "")).strip_edges()
	var frame_path := str(hint.get("frames", "")).strip_edges()
	var sprites := _as_array(hint.get("sprites", []))
	_expect(atlas_id != "", "%s atlas hint has an atlas id" % mode_id)
	_expect(image_path != "" and ResourceLoader.exists(image_path), "%s atlas image exists: %s" % [mode_id, image_path])
	_expect(frame_path != "" and FileAccess.file_exists(frame_path), "%s atlas frame file exists: %s" % [mode_id, frame_path])
	_expect(sprites.size() > 0, "%s atlas hint lists sprites for %s" % [mode_id, atlas_id])
	if frame_path == "" or not FileAccess.file_exists(frame_path):
		return
	var sprite_names := _sprite_names_for_frame_file(frame_path)
	for sprite_variant in sprites:
		var sprite_name := str(sprite_variant).strip_edges()
		_expect(sprite_names.has(sprite_name), "%s atlas %s includes frame %s" % [mode_id, atlas_id, sprite_name])


func _sprite_names_for_frame_file(frame_path: String) -> Dictionary:
	if _sprite_name_cache.has(frame_path):
		return _sprite_name_cache[frame_path]
	var names := {}
	var file := FileAccess.open(frame_path, FileAccess.READ)
	if file == null:
		_fail("could not open parsed atlas frame file: %s" % frame_path)
		_sprite_name_cache[frame_path] = names
		return names
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is not Dictionary:
		_fail("parsed atlas frame file is not a dictionary: %s" % frame_path)
		_sprite_name_cache[frame_path] = names
		return names
	var sprites_variant: Variant = (parsed as Dictionary).get("sprites", [])
	if sprites_variant is not Array:
		_fail("parsed atlas frame file has no sprite array: %s" % frame_path)
		_sprite_name_cache[frame_path] = names
		return names
	for sprite_variant in sprites_variant:
		if sprite_variant is Dictionary:
			var sprite_name := str((sprite_variant as Dictionary).get("sprite_name", "")).strip_edges()
			if sprite_name != "":
				names[sprite_name] = true
	_sprite_name_cache[frame_path] = names
	return names


func _as_dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


func _as_array(value: Variant) -> Array:
	return value if value is Array else []


func _safe_int(value: Variant) -> int:
	match typeof(value):
		TYPE_INT:
			return value
		TYPE_FLOAT:
			return int(value)
		TYPE_STRING, TYPE_STRING_NAME:
			return int(str(value))
		_:
			return 0


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)
