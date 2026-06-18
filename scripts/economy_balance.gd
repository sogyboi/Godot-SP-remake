class_name EconomyBalance
extends RefCounted

static func _safe_bool(value: Variant) -> bool:
	match typeof(value):
		TYPE_BOOL:
			return value
		TYPE_NIL:
			return false
		TYPE_INT, TYPE_FLOAT:
			return value != 0
		TYPE_STRING, TYPE_STRING_NAME:
			var lowered := str(value).strip_edges().to_lower()
			return not (lowered == "" or lowered == "0" or lowered == "false" or lowered == "no" or lowered == "off" or lowered == "null")
		_:
			return value != null


static func _safe_int(value: Variant, fallback: int = 0) -> int:
	if value == null:
		return fallback
	match typeof(value):
		TYPE_INT:
			return int(value)
		TYPE_FLOAT:
			return int(value)
		TYPE_STRING, TYPE_STRING_NAME:
			var text := str(value).strip_edges()
			return int(text) if text.is_valid_int() else fallback
		_:
			return fallback


const DATA_PATH := "res://data/economy_balance.json"

static var _cache: Dictionary = {}


static func get_data() -> Dictionary:
	if not _cache.is_empty():
		return _cache.duplicate(true)
	if not FileAccess.file_exists(DATA_PATH):
		return {}
	var file: FileAccess = FileAccess.open(DATA_PATH, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		_cache = parsed.duplicate(true)
	return _cache.duplicate(true)


static func gem_config() -> Dictionary:
	return _as_dict(get_data().get("gems", {}))


static func section_data(section_key: String) -> Dictionary:
	return _as_dict(get_data().get(section_key, {}))


static func gem_source(source_id: String) -> Dictionary:
	var target_id: String = source_id.strip_edges()
	if target_id == "":
		return {}
	for source_variant in gem_sources():
		if source_variant is not Dictionary:
			continue
		var source: Dictionary = source_variant as Dictionary
		if str(source.get("id", "")).strip_edges() == target_id:
			return source.duplicate(true)
	return {}


static func gem_sources() -> Array:
	var config: Dictionary = gem_config()
	var sources_variant: Variant = config.get("sources", [])
	return (sources_variant as Array).duplicate(true) if sources_variant is Array else []


static func daily_gem_target() -> int:
	return maxi(int(gem_config().get("daily_target", 0)), 0)


static func weekly_gem_target() -> int:
	return maxi(int(gem_config().get("weekly_target", 0)), 0)


static func daily_reset_hour() -> int:
	return clampi(int(gem_config().get("daily_reset_hour", 0)), 0, 23)


static func weekly_reset_iso_weekday() -> int:
	return clampi(int(gem_config().get("weekly_reset_iso_weekday", 1)), 1, 7)


static func weekly_reset_hour() -> int:
	return clampi(int(gem_config().get("weekly_reset_hour", 0)), 0, 23)


static func daily_mission_config() -> Dictionary:
	return section_data("daily_mission")


static func weekly_mission_config() -> Dictionary:
	return section_data("weekly_mission")


static func achievement_config() -> Dictionary:
	return section_data("achievement")


static func attendance_config() -> Dictionary:
	return section_data("attendance")


static func battle_mode_config() -> Dictionary:
	return section_data("battle_mode")


static func account_progression_config() -> Dictionary:
	return section_data("account_progression")


static func stamina_caps_for_level(level: int, fallback_caps: Dictionary = {}) -> Dictionary:
	var resource_order := ["quest", "battle", "hell"]
	var safe_level := maxi(level, 1)
	var caps := {
		"quest": maxi(_safe_int(fallback_caps.get("quest", 30), 30), 1),
		"battle": maxi(_safe_int(fallback_caps.get("battle", 5), 5), 1),
		"hell": maxi(_safe_int(fallback_caps.get("hell", 5), 5), 1),
	}
	var config := _as_dict(account_progression_config().get("stamina_caps_by_level", {}))
	if config.is_empty():
		return caps
	var base_level := maxi(_safe_int(config.get("base_level", 1), 1), 1)
	var base_caps := _as_dict(config.get("base", {}))
	for resource in resource_order:
		if base_caps.has(resource):
			caps[resource] = maxi(_safe_int(base_caps.get(resource, caps[resource]), caps[resource]), 1)
	var rows_variant: Variant = config.get("levels", [])
	if rows_variant is Array:
		for row_variant: Variant in rows_variant:
			if row_variant is not Dictionary:
				continue
			var row := row_variant as Dictionary
			if _safe_int(row.get("level", 0), 0) > safe_level:
				continue
			for resource in resource_order:
				if row.has(resource):
					caps[resource] = maxi(_safe_int(row.get(resource, caps[resource]), caps[resource]), 1)
	var growth := _as_dict(config.get("growth", {}))
	var hard_caps := _as_dict(config.get("caps", {}))
	for resource in resource_order:
		var growth_def := _as_dict(growth.get(resource, {}))
		var amount := _safe_int(growth_def.get("amount", 0), 0)
		if amount != 0:
			var every_levels := maxi(_safe_int(growth_def.get("every_levels", 1), 1), 1)
			var starts_after_level := maxi(_safe_int(growth_def.get("starts_after_level", base_level), base_level), 1)
			var growth_units := maxi(int(floor(float(safe_level - starts_after_level) / float(every_levels))), 0)
			caps[resource] = maxi(caps[resource] + growth_units * amount, 1)
		if hard_caps.has(resource):
			caps[resource] = mini(caps[resource], maxi(_safe_int(hard_caps.get(resource, caps[resource]), caps[resource]), 1))
	return caps


static func hellgate_config() -> Dictionary:
	return section_data("hellgate")


static func daily_dungeon_config() -> Dictionary:
	return section_data("daily_dungeon")


static func random_box_config() -> Dictionary:
	return section_data("random_box")


static func attendance_exchange_config() -> Dictionary:
	return section_data("attendance_exchange")


static func gem_budget_snapshot() -> Dictionary:
	var daily_live_total: int = 0
	var weekly_live_total: int = 0
	var daily_planned_total: int = 0
	var weekly_planned_total: int = 0
	for source_variant in gem_sources():
		if source_variant is not Dictionary:
			continue
		var source: Dictionary = source_variant as Dictionary
		var amount: int = maxi(int(source.get("gems", 0)), 0)
		var category: String = str(source.get("category", "")).strip_edges()
		var status: String = str(source.get("status", "")).strip_edges()
		if category == "daily":
			if status == "live":
				daily_live_total += amount
			elif status == "planned":
				daily_planned_total += amount
		elif category == "weekly":
			if status == "live":
				weekly_live_total += amount
			elif status == "planned":
				weekly_planned_total += amount
	return {
		"daily_target": daily_gem_target(),
		"weekly_target": weekly_gem_target(),
		"daily_live_total": daily_live_total,
		"daily_planned_total": daily_planned_total,
		"weekly_live_total": weekly_live_total,
		"weekly_planned_total": weekly_planned_total,
		"sources": gem_sources(),
	}


static func quest_first_clear_reward(land_id: String, location_number: int, dungeon_index: int) -> Dictionary:
	return _quest_reward("first_clear", land_id, location_number, dungeon_index)


static func quest_perfect_clear_reward(land_id: String, location_number: int, dungeon_index: int) -> Dictionary:
	return _quest_reward("perfect_clear", land_id, location_number, dungeon_index)


static func _quest_reward(bonus_key: String, land_id: String, location_number: int, dungeon_index: int) -> Dictionary:
	var gem_cfg: Dictionary = gem_config()
	var quest_cfg: Dictionary = _as_dict(gem_cfg.get("quest_rewards", {}))
	var default_cfg: Dictionary = _as_dict(_as_dict(quest_cfg.get("default", {})).get(bonus_key, {}))
	var land_cfg: Dictionary = _as_dict(_as_dict(quest_cfg.get(land_id, {})).get(bonus_key, default_cfg))
	if land_cfg.is_empty():
		return {}
	var amount: int = maxi(int(land_cfg.get("base", 0)), 0)
	var step_interval: int = maxi(int(land_cfg.get("location_step_interval", 0)), 0)
	var step_amount: int = maxi(int(land_cfg.get("location_step_amount", 0)), 0)
	if step_interval > 0 and step_amount > 0:
		amount += int(floor(float(max(location_number - 1, 0)) / float(step_interval))) * step_amount
	var location_multiplier: int = int(land_cfg.get("location_multiplier", 0))
	if location_multiplier != 0:
		amount += max(location_number, 0) * location_multiplier
	var dungeon_multiplier: int = int(land_cfg.get("dungeon_multiplier", 0))
	if dungeon_multiplier != 0:
		amount += max(dungeon_index, 0) * dungeon_multiplier
	var late_dungeon_bonus_location: int = int(land_cfg.get("late_dungeon_bonus_location", 0))
	var late_dungeon_bonus: int = int(land_cfg.get("late_dungeon_bonus", 0))
	if late_dungeon_bonus > 0 and location_number >= late_dungeon_bonus_location and dungeon_index >= 4:
		amount += late_dungeon_bonus
	var late_location_threshold: int = int(land_cfg.get("late_location_threshold", 0))
	var late_location_bonus: int = int(land_cfg.get("late_location_bonus", 0))
	if late_location_bonus > 0 and location_number >= late_location_threshold:
		amount += late_location_bonus
	return {
		"type": str(land_cfg.get("type", "gold")),
		"label": str(land_cfg.get("label", "Reward")),
		"value": amount,
		"best_fit": _safe_bool(land_cfg.get("best_fit", false)),
	}


static func _as_dict(value: Variant) -> Dictionary:
	return (value as Dictionary).duplicate(true) if value is Dictionary else {}


