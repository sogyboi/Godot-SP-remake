extends SceneTree

const QuestCampaignCatalogScript := preload("res://scripts/quest_campaign_catalog.gd")

const LAND2_MAX_BOSS_HP := 30000
const LAND3_MAX_BOSS_HP := 65000
const ABSOLUTE_MAX_BOSS_HP := 100000
const GENERATED_SOURCE := "generated_campaign_not_og_confirmed"
const GENERATED_BALANCE_SOURCE := "generated_campaign_normalized"
const TARGET_LANDS := [
	{"land_id": "land2", "locations": 13},
	{"land_id": "land3", "locations": 5},
]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures: Array[String] = []
	var checked_stages := 0
	var checked_boss_stages := 0
	var land2_max_boss_hp := 0
	var land3_min_boss_hp := 999999999
	var land2_final_recommended := 0
	var land3_final_recommended := 0

	for target in TARGET_LANDS:
		var land_id := str(target.get("land_id", ""))
		var location_count := int(target.get("locations", 0))
		for location_number in range(1, location_count + 1):
			for dungeon_index in range(6):
				var stage5_recommended := 0
				for stage_number in range(1, QuestCampaignCatalogScript.stages_per_dungeon() + 1):
					var stage_id := QuestCampaignCatalogScript.stage_id_key(land_id, location_number, dungeon_index, stage_number)
					var config: Dictionary = QuestCampaignCatalogScript.build_battle_config(land_id, location_number, dungeon_index, stage_number, true)
					if config.is_empty():
						failures.append("%s built an empty battle config." % stage_id)
						continue
					checked_stages += 1
					var quest_info: Dictionary = config.get("quest_info", {}) if config.get("quest_info", {}) is Dictionary else {}
					if str(quest_info.get("encounter_source", "")) != GENERATED_SOURCE:
						failures.append("%s should remain marked as current generated content, got '%s'." % [stage_id, str(quest_info.get("encounter_source", ""))])
					if str(quest_info.get("encounter_balance_source", "")) != GENERATED_BALANCE_SOURCE:
						failures.append("%s should expose generated balance source metadata." % stage_id)
					var waves: Array = config.get("stages", []) if config.get("stages", []) is Array else []
					if waves.is_empty():
						failures.append("%s has no waves." % stage_id)
					var max_wave_damage := _max_wave_damage(waves)
					var recommended := int(config.get("recommended_party_power", 0))
					if recommended <= 0:
						failures.append("%s has no recommended power." % stage_id)
					if max_wave_damage > int(round(float(recommended) * 1.08)):
						failures.append("%s wave damage %d is too far above recommended power %d." % [stage_id, max_wave_damage, recommended])
					if stage_number == 5:
						stage5_recommended = recommended
					if stage_number == QuestCampaignCatalogScript.boss_stage_number():
						checked_boss_stages += 1
						var boss_hp := _final_boss_hp(waves)
						if boss_hp <= 0:
							failures.append("%s boss HP did not resolve." % stage_id)
						if boss_hp > ABSOLUTE_MAX_BOSS_HP:
							failures.append("%s boss HP %d exceeds absolute cap %d." % [stage_id, boss_hp, ABSOLUTE_MAX_BOSS_HP])
						if land_id == "land2":
							land2_max_boss_hp = maxi(land2_max_boss_hp, boss_hp)
							if boss_hp > LAND2_MAX_BOSS_HP:
								failures.append("%s land2 boss HP %d exceeds cap %d." % [stage_id, boss_hp, LAND2_MAX_BOSS_HP])
						elif land_id == "land3":
							land3_min_boss_hp = mini(land3_min_boss_hp, boss_hp)
							if boss_hp > LAND3_MAX_BOSS_HP:
								failures.append("%s land3 boss HP %d exceeds cap %d." % [stage_id, boss_hp, LAND3_MAX_BOSS_HP])
						if stage5_recommended > 0 and recommended <= stage5_recommended:
							failures.append("%s boss recommended power %d should exceed stage 5 %d." % [stage_id, recommended, stage5_recommended])
						if land_id == "land2" and location_number == 13 and dungeon_index == 5:
							land2_final_recommended = recommended
						if land_id == "land3" and location_number == 5 and dungeon_index == 5:
							land3_final_recommended = recommended

	if land2_max_boss_hp <= 0 or land3_min_boss_hp >= 999999999:
		failures.append("Could not collect land2/land3 boss HP ranges.")
	elif land3_min_boss_hp <= int(round(float(land2_max_boss_hp) * 0.90)):
		failures.append("Land3 boss HP floor %d should sit above land2 max boss HP %d." % [land3_min_boss_hp, land2_max_boss_hp])
	if land3_final_recommended <= land2_final_recommended:
		failures.append("Final land3 recommended power %d should exceed final land2 %d." % [land3_final_recommended, land2_final_recommended])

	print("GENERATED_CAMPAIGN_BALANCE_SUMMARY|stages=%d|boss_stages=%d|land2_max_boss_hp=%d|land3_min_boss_hp=%d|land2_final_recommended=%d|land3_final_recommended=%d" % [
		checked_stages,
		checked_boss_stages,
		land2_max_boss_hp,
		land3_min_boss_hp if land3_min_boss_hp < 999999999 else 0,
		land2_final_recommended,
		land3_final_recommended,
	])
	if not failures.is_empty():
		for failure in failures:
			push_error(failure)
			print("GENERATED_CAMPAIGN_BALANCE_FAIL:%s" % failure)
		quit(1)
		return
	print("GENERATED_CAMPAIGN_BALANCE_OK")
	quit(0)


func _max_wave_damage(waves: Array) -> int:
	var max_damage := 0
	for wave_variant in waves:
		if wave_variant is not Array:
			continue
		var wave_damage := 0
		for enemy_variant in wave_variant:
			if enemy_variant is Dictionary:
				wave_damage += maxi(int((enemy_variant as Dictionary).get("damage", 0)), 0)
		max_damage = maxi(max_damage, wave_damage)
	return max_damage


func _final_boss_hp(waves: Array) -> int:
	if waves.is_empty() or waves[waves.size() - 1] is not Array:
		return 0
	var final_wave := waves[waves.size() - 1] as Array
	if final_wave.is_empty() or final_wave[final_wave.size() - 1] is not Dictionary:
		return 0
	return maxi(int((final_wave[final_wave.size() - 1] as Dictionary).get("max_health", 0)), 0)
