extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")
const MulticolorCatalogScript := preload("res://scripts/card_multicolor_catalog.gd")
const SAVE_DATA_PATH := "user://player_state.json"
const SAVE_BACKUP_PATH := "user://player_state.backup.json"
const SAVE_EXPORT_DIR_PATH := "user://save_exports"
const TEST_DISABLE_SAVE_META := "codex_disable_persistence"


func _initialize() -> void:
	_expect(FileAccess.file_exists(SAVE_DATA_PATH), "Refusing to grant cards because no live save exists.")
	var original_raw := FileAccess.get_file_as_string(SAVE_DATA_PATH)
	var original_state := _json_dictionary_from_text(original_raw)
	_expect(not original_state.is_empty(), "Refusing to grant cards because the live save is not valid JSON.")
	var original_profile_json := JSON.stringify(original_state.get("player_profile", {}), "\t")
	var original_party_json := JSON.stringify(original_state.get("active_party", []), "\t")

	var state := GameStateScript.new()
	state.set_meta(TEST_DISABLE_SAVE_META, true)
	if state.has_method("_ensure_recovered_battle_skill_tables"):
		state.call("_ensure_recovered_battle_skill_tables")
	state.call("load_persistent_state")

	var test_catalog_ids := _playable_multicolor_catalog_ids()
	var existing_catalog_ids := _owned_catalog_id_lookup(state)
	var granted: Array = []
	var skipped: Array = []
	for catalog_id in test_catalog_ids:
		if existing_catalog_ids.has(catalog_id):
			skipped.append(catalog_id)
			continue
		var card: Dictionary = state.call("add_owned_card_from_catalog_id", catalog_id)
		_expect(not card.is_empty(), "Failed to grant multicolor catalog %d." % catalog_id)
		_expect(int(card.get("catalog_id", card.get("asset_id", -1))) == catalog_id, "Granted card resolved to the wrong catalog id.")
		_expect(_type_colors(card).size() == 2, "Granted card %d is missing dual type_colors." % catalog_id)
		granted.append({
			"owned_id": int(card.get("id", -1)),
			"catalog_id": catalog_id,
			"name": str(card.get("name", "")),
			"colors": _type_colors(card),
			"class": str(card.get("og_class_label", card.get("class_name", card.get("class", "")))),
		})
		existing_catalog_ids[catalog_id] = true

	var after_lookup := _owned_catalog_id_lookup(state)
	for catalog_id in test_catalog_ids:
		_expect(after_lookup.has(catalog_id), "Save is missing test multicolor catalog %d after grant." % catalog_id)

	var patched_state := original_state.duplicate(true)
	var patched_owned_cards: Array = state.call("get_owned_cards_snapshot")
	patched_state["owned_cards"] = patched_owned_cards
	patched_state["newly_acquired_card_ids"] = _merged_newly_acquired_ids(original_state, granted, patched_owned_cards)
	patched_state["updated_at"] = Time.get_datetime_string_from_system(false, true)
	patched_state["updated_at_unix"] = int(Time.get_unix_time_from_system())
	_expect(JSON.stringify(patched_state.get("player_profile", {}), "\t") == original_profile_json, "Profile changed during multicolor grant.")
	_expect(JSON.stringify(patched_state.get("active_party", []), "\t") == original_party_json, "Active party changed during multicolor grant.")
	var backup_path := "%s/player_state.before_multicolor_grant_%s.json" % [SAVE_EXPORT_DIR_PATH, _timestamp_slug()]
	_expect(_write_text_to_path(SAVE_BACKUP_PATH, original_raw), "Could not refresh player_state.backup.json before grant.")
	_expect(_write_text_to_path(backup_path, original_raw), "Could not write timestamped pre-grant backup.")
	_expect(_write_json_dictionary_to_path(SAVE_DATA_PATH, patched_state), "Could not write patched player_state.json.")
	state.free()

	print("PLAYABLE_MULTICOLOR_TEST_CATALOG_IDS=%s" % JSON.stringify(test_catalog_ids))
	print("GRANTED_MULTICOLOR_TEST_CARDS=%s" % JSON.stringify(granted))
	print("SKIPPED_EXISTING_MULTICOLOR_TEST_CARDS=%s" % JSON.stringify(skipped))
	print("PRESERVED_PLAYER_PROFILE=true")
	print("PRESERVED_ACTIVE_PARTY=true")
	print("PRE_GRANT_BACKUP=%s" % ProjectSettings.globalize_path(backup_path))
	print("GRANT_MULTICOLOR_TEST_CARDS_OK")
	quit(0)


func _playable_multicolor_catalog_ids() -> Array:
	var catalog := MulticolorCatalogScript.new()
	_expect(catalog.load_error == "", catalog.load_error)
	var ids: Array = []
	for profile_variant in catalog.get_profiles():
		if profile_variant is not Dictionary:
			continue
		var profile := profile_variant as Dictionary
		if bool(profile.get("collection_stub", false)):
			continue
		var colors: Array = profile.get("type_colors", [])
		if colors.size() < 2:
			continue
		var catalog_id := int(profile.get("catalog_id", 0))
		if catalog_id > 0:
			ids.append(catalog_id)
	_expect(not ids.is_empty(), "No playable multicolor catalog rows found.")
	ids.sort()
	return ids


func _owned_catalog_id_lookup(state: Node) -> Dictionary:
	var lookup := {}
	var cards: Array = state.call("get_owned_cards_snapshot")
	for card_variant in cards:
		if card_variant is not Dictionary:
			continue
		var card := card_variant as Dictionary
		var catalog_id := int(card.get("catalog_id", card.get("asset_id", -1)))
		if catalog_id > 0:
			lookup[catalog_id] = true
	return lookup


func _merged_newly_acquired_ids(original_state: Dictionary, granted: Array, owned_cards: Array) -> Array:
	var owned_id_lookup := {}
	for card_variant in owned_cards:
		if card_variant is not Dictionary:
			continue
		var card := card_variant as Dictionary
		var owned_id := int(card.get("id", -1))
		if owned_id > 0:
			owned_id_lookup[owned_id] = true
	var result: Array = []
	var original_ids: Variant = original_state.get("newly_acquired_card_ids", [])
	if original_ids is Array:
		for id_variant in original_ids:
			var owned_id := int(id_variant)
			if owned_id > 0 and owned_id_lookup.has(owned_id) and not result.has(owned_id):
				result.append(owned_id)
	for grant_variant in granted:
		if grant_variant is not Dictionary:
			continue
		var grant := grant_variant as Dictionary
		var owned_id := int(grant.get("owned_id", -1))
		if owned_id > 0 and owned_id_lookup.has(owned_id) and not result.has(owned_id):
			result.append(owned_id)
	return result


func _type_colors(card: Dictionary) -> Array:
	var result: Array = []
	var raw_colors: Variant = card.get("type_colors", [])
	if raw_colors is Array:
		for color_variant in raw_colors:
			var color := str(color_variant).strip_edges().to_lower()
			if color != "" and not result.has(color):
				result.append(color)
	return result


func _json_dictionary_from_text(raw_text: String) -> Dictionary:
	if raw_text.strip_edges() == "":
		return {}
	var parsed: Variant = JSON.parse_string(raw_text)
	return parsed if parsed is Dictionary else {}


func _write_json_dictionary_to_path(path: String, data: Dictionary) -> bool:
	return _write_text_to_path(path, JSON.stringify(data, "\t"))


func _write_text_to_path(path: String, text: String) -> bool:
	_ensure_parent_directory_for_path(path)
	var resolved_path := ProjectSettings.globalize_path(path)
	var temp_path := "%s.write.tmp" % resolved_path
	var previous_path := "%s.previous.tmp" % resolved_path
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.flush()
	file = null
	if FileAccess.file_exists(previous_path):
		DirAccess.remove_absolute(previous_path)
	var previous_exists := FileAccess.file_exists(resolved_path)
	if previous_exists and DirAccess.rename_absolute(resolved_path, previous_path) != OK:
		DirAccess.remove_absolute(temp_path)
		return false
	if DirAccess.rename_absolute(temp_path, resolved_path) != OK:
		if previous_exists and FileAccess.file_exists(previous_path):
			DirAccess.rename_absolute(previous_path, resolved_path)
		DirAccess.remove_absolute(temp_path)
		return false
	if FileAccess.file_exists(previous_path):
		DirAccess.remove_absolute(previous_path)
	return true


func _ensure_parent_directory_for_path(path: String) -> void:
	var resolved_path := ProjectSettings.globalize_path(path)
	var directory_path := resolved_path.get_base_dir()
	if directory_path != "":
		DirAccess.make_dir_recursive_absolute(directory_path)


func _timestamp_slug() -> String:
	var now := Time.get_datetime_dict_from_system()
	return "%04d%02d%02d-%02d%02d%02d" % [
		int(now.get("year", 0)),
		int(now.get("month", 0)),
		int(now.get("day", 0)),
		int(now.get("hour", 0)),
		int(now.get("minute", 0)),
		int(now.get("second", 0)),
	]


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	push_error(message)
	quit(1)
