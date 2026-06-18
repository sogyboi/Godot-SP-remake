extends SceneTree

const QuestCampaignCatalogScript := preload("res://scripts/quest_campaign_catalog.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var early := _stage_summary("land1", 1, 0, 1)
	var late_brikeaz := _stage_summary("land1", 13, 5, 6)
	var late_lysis := _stage_summary("land2", 13, 5, 6)
	var late_trials := _stage_summary("land3", 5, 5, 6)
	var late_brikeaz_nonboss := _stage_summary("land1", 13, 5, 5)

	if early.is_empty() or late_brikeaz.is_empty() or late_lysis.is_empty() or late_trials.is_empty():
		_fail("CAMPAIGN_DIFFICULTY_SAMPLE_EMPTY")
		return
	if int(early.get("enemy_count", 0)) <= 0 or int(late_trials.get("enemy_count", 0)) <= 0:
		_fail("CAMPAIGN_DIFFICULTY_NO_ENEMIES")
		return
	if float(early.get("max_hp_multiplier", 0.0)) < 1.0 or float(early.get("max_damage_multiplier", 0.0)) < 1.0:
		_fail("EARLY_STAGE_MULTIPLIER_BELOW_BASE")
		return
	if float(early.get("max_hp_multiplier", 0.0)) > 1.12:
		_fail("EARLY_STAGE_TOO_HIGH:%0.3f" % float(early.get("max_hp_multiplier", 0.0)))
		return
	if float(late_brikeaz.get("max_hp_multiplier", 0.0)) <= float(early.get("max_hp_multiplier", 0.0)):
		_fail("LATE_BRIKEAZ_NOT_ABOVE_EARLY")
		return
	if int(late_lysis.get("recommended_power", 0)) <= int(late_brikeaz.get("recommended_power", 0)):
		_fail("LATE_LYSIS_RECOMMENDED_NOT_ABOVE_BRIKEAZ")
		return
	if int(late_trials.get("recommended_power", 0)) <= int(late_lysis.get("recommended_power", 0)):
		_fail("LATE_TRIALS_RECOMMENDED_NOT_ABOVE_LYSIS")
		return
	if int(late_lysis.get("max_enemy_hp", 0)) > 30000:
		_fail("LATE_LYSIS_BOSS_HP_TOO_HIGH:%d" % int(late_lysis.get("max_enemy_hp", 0)))
		return
	if int(late_trials.get("max_enemy_hp", 0)) > 65000:
		_fail("LATE_TRIALS_BOSS_HP_TOO_HIGH:%d" % int(late_trials.get("max_enemy_hp", 0)))
		return
	if int(late_trials.get("max_enemy_hp", 0)) <= int(late_lysis.get("max_enemy_hp", 0)):
		_fail("LATE_TRIALS_BOSS_HP_NOT_ABOVE_LYSIS")
		return
	if str(late_lysis.get("encounter_source", "")) != "generated_campaign_not_og_confirmed" or str(late_trials.get("encounter_source", "")) != "generated_campaign_not_og_confirmed":
		_fail("GENERATED_LANDS_NOT_MARKED_GENERATED")
		return
	if int(late_trials.get("raw_hp_sum", 0)) <= 0 or int(late_trials.get("raw_damage_sum", 0)) <= 0:
		_fail("RAW_MONSTER_FIELDS_NOT_PRESERVED")
		return
	if int(late_brikeaz.get("recommended_power", 0)) <= int(late_brikeaz_nonboss.get("recommended_power", 0)):
		_fail("BOSS_RECOMMENDED_POWER_NOT_ABOVE_NONBOSS")
		return

	print("EARLY_BRIKEAZ=%s" % JSON.stringify(early))
	print("LATE_BRIKEAZ=%s" % JSON.stringify(late_brikeaz))
	print("LATE_LYSIS=%s" % JSON.stringify(late_lysis))
	print("LATE_TRIALS=%s" % JSON.stringify(late_trials))
	print("CAMPAIGN_DIFFICULTY_CURVE_SMOKE_OK")
	quit(0)


func _stage_summary(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> Dictionary:
	var config: Dictionary = QuestCampaignCatalogScript.build_battle_config(land_id, location_number, dungeon_index, stage_number, true)
	if config.is_empty():
		return {}
	var stages: Array = config.get("stages", []) if config.get("stages", []) is Array else []
	var raw_hp_sum := 0
	var scaled_hp_sum := 0
	var raw_damage_sum := 0
	var scaled_damage_sum := 0
	var max_hp_multiplier := 0.0
	var max_damage_multiplier := 0.0
	var max_enemy_hp := 0
	var max_wave_damage := 0
	var enemy_count := 0
	for wave_variant in stages:
		if wave_variant is not Array:
			continue
		for enemy_variant in wave_variant:
			if enemy_variant is not Dictionary:
				continue
			var enemy := enemy_variant as Dictionary
			enemy_count += 1
			var raw_hp := maxi(int(enemy.get("raw_health", 0)), 0)
			var scaled_hp := maxi(int(enemy.get("max_health", 0)), 0)
			var raw_damage := maxi(int(enemy.get("raw_damage", 0)), 0)
			var scaled_damage := maxi(int(enemy.get("damage", 0)), 0)
			raw_hp_sum += raw_hp
			scaled_hp_sum += scaled_hp
			raw_damage_sum += raw_damage
			scaled_damage_sum += scaled_damage
			max_enemy_hp = maxi(max_enemy_hp, scaled_hp)
			if raw_hp > 0:
				max_hp_multiplier = maxf(max_hp_multiplier, float(scaled_hp) / float(raw_hp))
			if raw_damage > 0:
				max_damage_multiplier = maxf(max_damage_multiplier, float(scaled_damage) / float(raw_damage))
		max_wave_damage = maxi(max_wave_damage, _wave_damage_total(wave_variant as Array))
	var quest_info: Dictionary = config.get("quest_info", {}) if config.get("quest_info", {}) is Dictionary else {}
	return {
		"land_id": land_id,
		"location_number": location_number,
		"dungeon_index": dungeon_index,
		"stage_number": stage_number,
		"enemy_count": enemy_count,
		"raw_hp_sum": raw_hp_sum,
		"scaled_hp_sum": scaled_hp_sum,
		"raw_damage_sum": raw_damage_sum,
		"scaled_damage_sum": scaled_damage_sum,
		"max_hp_multiplier": max_hp_multiplier,
		"max_damage_multiplier": max_damage_multiplier,
		"max_enemy_hp": max_enemy_hp,
		"max_wave_damage": max_wave_damage,
		"recommended_power": int(config.get("recommended_party_power", 0)),
		"encounter_source": str(quest_info.get("encounter_source", "")),
		"encounter_balance_source": str(quest_info.get("encounter_balance_source", "")),
	}


func _wave_damage_total(wave: Array) -> int:
	var total := 0
	for enemy_variant in wave:
		if enemy_variant is Dictionary:
			total += maxi(int((enemy_variant as Dictionary).get("damage", 0)), 0)
	return total


func _fail(message: String) -> void:
	push_error(message)
	print("CAMPAIGN_DIFFICULTY_CURVE_SMOKE_FAIL:%s" % message)
	quit(1)
