class_name CardSetCatalog
extends RefCounted

const DATA_PATH := "res://data/card_set_catalog.json"

const CATEGORY_HELLBOSS := 1
const CATEGORY_HELLGATE := 2
const CATEGORY_QUEST := 4
const CATEGORY_BATTLE := 8
const CATEGORY_GUILD := 16
const CATEGORY_ALL := 31
const TIMED_PARTY_ATTACK_TURNS := 3

const SORT_COMPLETE_DESC := "complete_desc"
const SORT_NAME_ASC := "name_asc"
const SORT_TYPE_ASC := "type_asc"
const SORT_CATEGORY_ASC := "category_asc"

var _loaded := false
var _load_error := ""
var _sets: Array = []
var _category_options: Array = []


static func category_hash_for_index(category_index: int) -> int:
	match category_index:
		1:
			return CATEGORY_HELLBOSS
		2:
			return CATEGORY_HELLGATE
		3:
			return CATEGORY_QUEST
		4:
			return CATEGORY_BATTLE
		5:
			return CATEGORY_GUILD
		31:
			return CATEGORY_ALL
		_:
			return 0


static func catalog_id_for_card(card: Dictionary) -> int:
	for key in ["catalog_id", "asset_id", "source_card_id", "card_catalog_id", "base_card_id", "cid"]:
		var value := int(card.get(key, 0))
		if value > 0:
			return value
	if card.has("owned_id") or card.has("owned_card_id") or card.has("uid") or card.has("copy_id"):
		return 0
	return int(card.get("id", 0))


static func build_catalog_lookup(cards: Array) -> Dictionary:
	var lookup := {}
	for card_variant in cards:
		if card_variant is not Dictionary:
			continue
		var catalog_id := catalog_id_for_card(card_variant as Dictionary)
		if catalog_id > 0:
			lookup[catalog_id] = true
	return lookup


func get_load_error() -> String:
	_ensure_loaded()
	return _load_error


func get_set_count() -> int:
	_ensure_loaded()
	return _sets.size()


func get_category_options() -> Array:
	_ensure_loaded()
	return _category_options.duplicate(true)


func get_set_rows() -> Array:
	_ensure_loaded()
	return _sets.duplicate(true)


func query_set_rows(options: Dictionary = {}) -> Array:
	_ensure_loaded()
	var category_hash := int(options.get("category_hash", CATEGORY_ALL))
	var source_cards: Array = options.get("source_cards", []) if options.get("source_cards", []) is Array else []
	var owned_lookup: Dictionary = options.get("owned_lookup", {}) if options.has("owned_lookup") and options.get("owned_lookup", {}) is Dictionary else build_catalog_lookup(source_cards)
	var selected_catalog_id := int(options.get("selected_catalog_id", -1))
	var matching_only := bool(options.get("matching_only", false))
	var completed_only := bool(options.get("completed_only", false))
	var sort_key := str(options.get("sort_key", SORT_COMPLETE_DESC))
	var rows: Array = []
	for row_variant in _sets:
		if row_variant is not Dictionary:
			continue
		var row := row_variant as Dictionary
		if not _row_matches_category(row, category_hash):
			continue
		if matching_only and selected_catalog_id > 0 and not row_contains_catalog_id(row, selected_catalog_id):
			continue
		var view := build_row_view(row, owned_lookup, selected_catalog_id)
		if completed_only and not bool(view.get("is_complete", false)):
			continue
		rows.append(view)
	if bool(options.get("collapse_best_by_type", false)):
		rows = _collapse_best_by_type(rows)
	_sort_rows(rows, sort_key)
	return rows


func query_active_party_sets(party_cards: Array, category_hash: int = CATEGORY_ALL) -> Array:
	return query_set_rows({
		"source_cards": party_cards,
		"category_hash": category_hash,
		"completed_only": true,
		"collapse_best_by_type": true,
		"sort_key": SORT_TYPE_ASC,
	})


func build_row_view(row: Dictionary, owned_lookup: Dictionary, selected_catalog_id: int = -1) -> Dictionary:
	var view := row.duplicate(true)
	var required_count := maxi(int(row.get("primary_slot_count", 0)), 0)
	var complete_count := 0
	var slots_view: Array = []
	var slots: Array = row.get("slots", []) if row.get("slots", []) is Array else []
	for slot_variant in slots:
		if slot_variant is not Dictionary:
			continue
		var slot := (slot_variant as Dictionary).duplicate(true)
		var primary_id := int(slot.get("primary_id", 0))
		var alternate_id := int(slot.get("alternate_id", 0))
		var is_required := primary_id > 0
		var is_owned := (primary_id > 0 and owned_lookup.has(primary_id)) or (alternate_id > 0 and owned_lookup.has(alternate_id))
		if is_required and required_count <= 0:
			required_count += 1
		if is_required and is_owned:
			complete_count += 1
		slot["is_required"] = is_required
		slot["is_owned"] = is_owned
		slot["matches_selected"] = selected_catalog_id > 0 and (primary_id == selected_catalog_id or alternate_id == selected_catalog_id)
		slots_view.append(slot)
	view["slots_view"] = slots_view
	view["required_count"] = required_count
	view["complete_count"] = complete_count
	view["is_complete"] = required_count > 0 and complete_count >= required_count
	view["matches_selected"] = selected_catalog_id > 0 and row_contains_catalog_id(row, selected_catalog_id)
	view["display_name"] = _display_name_for_row(row)
	view["effect_text"] = _effect_text_for_row(row)
	view["category_hash"] = int(row.get("category_bit", category_hash_for_index(int(row.get("category_index", 0)))))
	return view


func row_contains_catalog_id(row: Dictionary, catalog_id: int) -> bool:
	if catalog_id <= 0:
		return false
	var slots: Array = row.get("slots", []) if row.get("slots", []) is Array else []
	for slot_variant in slots:
		if slot_variant is not Dictionary:
			continue
		var slot := slot_variant as Dictionary
		if int(slot.get("primary_id", 0)) == catalog_id or int(slot.get("alternate_id", 0)) == catalog_id:
			return true
	return false


func runtime_effects_for_rows(rows: Array) -> Array:
	var effects: Array = []
	for row_variant in rows:
		if row_variant is not Dictionary:
			continue
		effects.append_array(runtime_effects_for_row(row_variant as Dictionary))
	return effects


func runtime_effects_for_row(row: Dictionary) -> Array:
	var effects: Array = []
	var set_type := int(row.get("type", 0))
	var parameter := float(row.get("parameter", 0.0))
	var ratio := parameter / 100.0
	var source_key := 900000 + int(row.get("key", 0))
	var label := str(row.get("display_name", row.get("name_en", "Set Effect")))
	match set_type:
		3:
			effects.append(_make_runtime_effect("party_atk_percent", label, ratio, source_key, set_type, parameter))
		4:
			if _is_timed_party_attack_row(row):
				var effect := _make_runtime_effect("timed_party_atk_percent", label, ratio, source_key, set_type, parameter)
				effect["duration_turns"] = TIMED_PARTY_ATTACK_TURNS
				effects.append(effect)
			else:
				effects.append(_make_runtime_effect("party_atk_percent", label, ratio, source_key, set_type, parameter))
		6:
			effects.append(_make_runtime_effect("party_atk_percent", label, ratio, source_key, set_type, parameter))
			effects.append(_make_runtime_effect("party_hp_percent", label, ratio, source_key, set_type, parameter))
		7:
			effects.append(_make_runtime_effect("party_hp_percent", label, ratio, source_key, set_type, parameter))
		11:
			effects.append(_make_runtime_effect("enemy_atk_down_percent", label, ratio, source_key, set_type, parameter))
			effects.append(_make_runtime_effect("enemy_hp_down_percent", label, ratio, source_key, set_type, parameter))
		12:
			effects.append(_make_runtime_effect("enemy_atk_down_percent", label, ratio, source_key, set_type, parameter))
	return effects


func bonus_summary_for_rows(rows: Array) -> Dictionary:
	var summary := {
		"party_atk_percent": 0.0,
		"party_hp_percent": 0.0,
		"class_atk_percent": {},
		"class_hp_percent": {},
		"enemy_atk_down_percent": 0.0,
		"enemy_hp_down_percent": 0.0,
		"quest_reward_percent": 0.0,
		"legend_stone_percent": 0.0,
		"timed_party_atk_percent": 0.0,
		"timed_party_atk_turns": 0,
		"completed_count": rows.size(),
		"active_names": [],
	}
	for row_variant in rows:
		if row_variant is not Dictionary:
			continue
		var row := row_variant as Dictionary
		var set_type := int(row.get("type", 0))
		var parameter := float(row.get("parameter", 0.0))
		var ratio := parameter / 100.0
		(summary["active_names"] as Array).append(str(row.get("display_name", row.get("name_en", "Set Effect"))))
		match set_type:
			1:
				_set_class_bonus(summary["class_atk_percent"] as Dictionary, 3, ratio)
			2:
				_set_class_bonus(summary["class_atk_percent"] as Dictionary, 4, ratio)
			3:
				summary["party_atk_percent"] = float(summary["party_atk_percent"]) + ratio
			4:
				if _is_timed_party_attack_row(row):
					summary["timed_party_atk_percent"] = float(summary["timed_party_atk_percent"]) + ratio
					summary["timed_party_atk_turns"] = maxi(int(summary["timed_party_atk_turns"]), TIMED_PARTY_ATTACK_TURNS)
				else:
					summary["party_atk_percent"] = float(summary["party_atk_percent"]) + ratio
			5:
				summary["legend_stone_percent"] = maxf(float(summary["legend_stone_percent"]), ratio)
			6:
				summary["party_atk_percent"] = float(summary["party_atk_percent"]) + ratio
				summary["party_hp_percent"] = float(summary["party_hp_percent"]) + ratio
			7:
				summary["party_hp_percent"] = float(summary["party_hp_percent"]) + ratio
			8:
				_set_class_bonus(summary["class_hp_percent"] as Dictionary, 1, ratio)
			9:
				_set_class_bonus(summary["class_hp_percent"] as Dictionary, 2, ratio)
			10:
				summary["quest_reward_percent"] = maxf(float(summary["quest_reward_percent"]), ratio)
			11:
				summary["enemy_atk_down_percent"] = float(summary["enemy_atk_down_percent"]) + ratio
				summary["enemy_hp_down_percent"] = float(summary["enemy_hp_down_percent"]) + ratio
			12:
				summary["enemy_atk_down_percent"] = float(summary["enemy_atk_down_percent"]) + ratio
	return summary


func _ensure_loaded() -> bool:
	if _loaded:
		return _load_error == ""
	_loaded = true
	_load_error = ""
	if not FileAccess.file_exists(DATA_PATH):
		_load_error = "Missing %s" % DATA_PATH
		return false
	var file := FileAccess.open(DATA_PATH, FileAccess.READ)
	if file == null:
		_load_error = "Unable to open %s" % DATA_PATH
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is not Dictionary:
		_load_error = "Invalid JSON in %s" % DATA_PATH
		return false
	var data := parsed as Dictionary
	var rows: Variant = data.get("sets", [])
	if rows is Array:
		for row_variant in rows:
			if row_variant is Dictionary:
				_sets.append((row_variant as Dictionary).duplicate(true))
	_build_category_options(data)
	return true


func _build_category_options(data: Dictionary) -> void:
	_category_options = [
		{"label": "ALL", "hash": CATEGORY_ALL, "key": "all"},
		{"label": "QUEST", "hash": CATEGORY_QUEST, "key": "quest"},
		{"label": "BATTLE", "hash": CATEGORY_BATTLE, "key": "battle"},
		{"label": "HELLGATE", "hash": CATEGORY_HELLGATE, "key": "hellgate"},
		{"label": "HELLBOSS", "hash": CATEGORY_HELLBOSS, "key": "hellboss"},
		{"label": "GUILD", "hash": CATEGORY_GUILD, "key": "guild"},
	]
	var categories: Dictionary = data.get("category_filter_bits", {}) if data.get("category_filter_bits", {}) is Dictionary else {}
	for option in _category_options:
		var option_dict := option as Dictionary
		var category_hash := int(option_dict.get("hash", 0))
		if not categories.has(str(category_hash)):
			continue
		var entry := categories[str(category_hash)] as Dictionary
		option_dict["description"] = str(entry.get("label", option_dict.get("label", "")))


func _row_matches_category(row: Dictionary, category_hash: int) -> bool:
	if category_hash == CATEGORY_ALL:
		return true
	var bit := int(row.get("category_bit", category_hash_for_index(int(row.get("category_index", 0)))))
	return bit > 0 and (bit & category_hash) != 0


func _display_name_for_row(row: Dictionary) -> String:
	var text := str(row.get("name_en", "")).strip_edges()
	if text == "":
		text = str(row.get("name_key", "")).strip_edges()
	if text == "":
		text = "Set %d" % int(row.get("key", 0))
	return text


func _effect_text_for_row(row: Dictionary) -> String:
	var text := str(row.get("effect_text_en", "")).strip_edges()
	if text != "":
		return text
	var description := str(row.get("description_en", "")).strip_edges()
	if description != "":
		if description.contains("%d"):
			return description % int(row.get("parameter", 0))
		return description
	return "Set bonus type %d +%d%%" % [int(row.get("type", 0)), int(row.get("parameter", 0))]


func _is_timed_party_attack_row(row: Dictionary) -> bool:
	if int(row.get("type", 0)) != 4:
		return false
	var text := "%s %s %s" % [
		str(row.get("effect_text_en", "")),
		str(row.get("description_en", "")),
		str(row.get("effect_text", "")),
	]
	return text.to_lower().contains("3 turn")


func _collapse_best_by_type(rows: Array) -> Array:
	var best_by_type := {}
	for row_variant in rows:
		if row_variant is not Dictionary:
			continue
		var row := row_variant as Dictionary
		var set_type := int(row.get("type", 0))
		if set_type <= 0:
			continue
		if not best_by_type.has(set_type) or _row_power(row) > _row_power(best_by_type[set_type] as Dictionary):
			best_by_type[set_type] = row
	var result: Array = []
	for key in best_by_type.keys():
		result.append((best_by_type[key] as Dictionary).duplicate(true))
	return result


func _row_power(row: Dictionary) -> float:
	return float(row.get("parameter", 0.0)) * 100.0 + float(row.get("complete_count", 0)) + float(row.get("grade", 0)) * 0.01


func _sort_rows(rows: Array, sort_key: String) -> void:
	match sort_key:
		SORT_NAME_ASC:
			rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				return str(a.get("display_name", "")).naturalnocasecmp_to(str(b.get("display_name", ""))) < 0
			)
		SORT_TYPE_ASC:
			rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				var type_a := int(a.get("type", 0))
				var type_b := int(b.get("type", 0))
				if type_a != type_b:
					return type_a < type_b
				return int(a.get("key", 0)) < int(b.get("key", 0))
			)
		SORT_CATEGORY_ASC:
			rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				var category_a := int(a.get("category_bit", 0))
				var category_b := int(b.get("category_bit", 0))
				if category_a != category_b:
					return category_a < category_b
				return str(a.get("display_name", "")).naturalnocasecmp_to(str(b.get("display_name", ""))) < 0
			)
		_:
			rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				var complete_a := int(a.get("complete_count", 0))
				var complete_b := int(b.get("complete_count", 0))
				if complete_a != complete_b:
					return complete_a > complete_b
				var required_a := int(a.get("required_count", 0))
				var required_b := int(b.get("required_count", 0))
				if required_a != required_b:
					return required_a < required_b
				return str(a.get("display_name", "")).naturalnocasecmp_to(str(b.get("display_name", ""))) < 0
			)


func _make_runtime_effect(family: String, label: String, ratio: float, source_key: int, set_type: int, parameter: float) -> Dictionary:
	return {
		"family": family,
		"label": label,
		"value": ratio,
		"chance": 1.0,
		"limit": 0,
		"source_key": source_key,
		"deferred": false,
		"battle_skill_type": 1000 + set_type,
		"battle_skill_para": parameter,
		"over": 1,
		"set_effect": true,
	}


func _set_class_bonus(target: Dictionary, class_id: int, ratio: float) -> void:
	target[class_id] = float(target.get(class_id, 0.0)) + ratio
