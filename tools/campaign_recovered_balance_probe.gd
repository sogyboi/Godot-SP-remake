extends SceneTree

const QuestCampaignCatalogScript := preload("res://scripts/quest_campaign_catalog.gd")

const TARGETS := [
	{"land_id": "land1", "location": 2, "dungeon": 1, "stage": 6},
	{"land_id": "land1", "location": 2, "dungeon": 2, "stage": 6},
	{"land_id": "land1", "location": 2, "dungeon": 3, "stage": 6},
]
const RECOVERED_BALANCE_SOURCE := "recovered_vision_runtime_normalized"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures: Array[String] = []
	var summaries: Array = []
	for target in TARGETS:
		var land_id := str(target.get("land_id", ""))
		var location := int(target.get("location", 1))
		var dungeon := int(target.get("dungeon", 0))
		var stage := int(target.get("stage", 1))
		var stage_id := QuestCampaignCatalogScript.stage_id_key(land_id, location, dungeon, stage)
		var config: Dictionary = QuestCampaignCatalogScript.build_battle_config(land_id, location, dungeon, stage, true)
		if config.is_empty():
			failures.append("%s built empty config." % stage_id)
			continue
		var quest_info: Dictionary = config.get("quest_info", {}) if config.get("quest_info", {}) is Dictionary else {}
		var progression: Dictionary = config.get("progression", {}) if config.get("progression", {}) is Dictionary else {}
		var rewards: Dictionary = config.get("rewards", {}) if config.get("rewards", {}) is Dictionary else {}
		var source := str(quest_info.get("encounter_balance_source", ""))
		var waves: Array = config.get("stages", []) if config.get("stages", []) is Array else []
		var max_wave_damage := _max_wave_damage(waves)
		var max_wave_hp := _max_wave_hp(waves)
		var max_enemy_hp := _max_enemy_hp(waves)
		var recommended := int(config.get("recommended_party_power", 0))
		var has_recovered_marker := _has_enemy_marker(waves, "recovered_campaign_balance_source", RECOVERED_BALANCE_SOURCE)
		summaries.append({
			"stage_id": stage_id,
			"recommended": recommended,
			"max_wave_damage": max_wave_damage,
			"max_wave_hp": max_wave_hp,
			"max_enemy_hp": max_enemy_hp,
			"balance_source": source,
		})
		if str(quest_info.get("encounter_source", "")) != "wiki_stage_overrides":
			failures.append("%s should preserve recovered encounter source." % stage_id)
		if source != RECOVERED_BALANCE_SOURCE:
			failures.append("%s missing recovered balance metadata, got '%s'." % [stage_id, source])
		if str(progression.get("encounter_balance_source", "")) != RECOVERED_BALANCE_SOURCE:
			failures.append("%s progression missing recovered balance metadata." % stage_id)
		if str(rewards.get("encounter_balance_source", "")) != RECOVERED_BALANCE_SOURCE:
			failures.append("%s rewards missing recovered balance metadata." % stage_id)
		if not has_recovered_marker:
			failures.append("%s enemies missing recovered balance marker." % stage_id)
		if recommended <= 5000:
			failures.append("%s still has fake-low recommended power %d." % [stage_id, recommended])
		if max_wave_damage > int(round(float(recommended) * 1.08)):
			failures.append("%s max wave damage %d is too far above recommended %d." % [stage_id, max_wave_damage, recommended])
	print("CAMPAIGN_RECOVERED_BALANCE_SUMMARY=%s" % JSON.stringify(summaries))
	if not failures.is_empty():
		for failure in failures:
			push_error(failure)
			print("CAMPAIGN_RECOVERED_BALANCE_FAIL:%s" % failure)
		quit(1)
		return
	print("CAMPAIGN_RECOVERED_BALANCE_OK")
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


func _max_wave_hp(waves: Array) -> int:
	var max_hp := 0
	for wave_variant in waves:
		if wave_variant is not Array:
			continue
		var wave_hp := 0
		for enemy_variant in wave_variant:
			if enemy_variant is Dictionary:
				wave_hp += maxi(int((enemy_variant as Dictionary).get("max_health", 0)), 0)
		max_hp = maxi(max_hp, wave_hp)
	return max_hp


func _max_enemy_hp(waves: Array) -> int:
	var max_hp := 0
	for wave_variant in waves:
		if wave_variant is not Array:
			continue
		for enemy_variant in wave_variant:
			if enemy_variant is Dictionary:
				max_hp = maxi(max_hp, int((enemy_variant as Dictionary).get("max_health", 0)))
	return max_hp


func _has_enemy_marker(waves: Array, key: String, value: String) -> bool:
	for wave_variant in waves:
		if wave_variant is not Array:
			continue
		for enemy_variant in wave_variant:
			if enemy_variant is Dictionary and str((enemy_variant as Dictionary).get(key, "")) == value:
				return true
	return false
