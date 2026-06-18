extends SceneTree

const QuestCampaignCatalogScript = preload("res://scripts/quest_campaign_catalog.gd")

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var targets := [
		{"label": "Normal Forest / Deep in Echoing Cave", "land": "land1", "loc": 1, "dun": 4},
		{"label": "Normal Forest / End of Echoing Cave", "land": "land1", "loc": 1, "dun": 5},
		{"label": "Rebels' Base / Rebel's Camp", "land": "land1", "loc": 2, "dun": 1},
		{"label": "Rebels' Base / Shadow Forest", "land": "land1", "loc": 2, "dun": 2},
		{"label": "Rebels' Base / Rebels' Final Camp", "land": "land1", "loc": 2, "dun": 5},
	]
	var expected_wave_counts := {
		1: 3,
		2: 3,
		3: 3,
		4: 5,
		5: 3,
		6: 5,
	}
	for target in targets:
		for stage_number in range(1, 7):
			var config: Dictionary = QuestCampaignCatalogScript.build_battle_config(
				str(target["land"]),
				int(target["loc"]),
				int(target["dun"]),
				stage_number,
				false
			)
			var stages: Array = config.get("stages", [])
			var quest_info: Dictionary = config.get("quest_info", {})
			var stage_id := str(quest_info.get("stage_id", ""))
			if config.is_empty():
				_fail("%s stage %d returned empty config" % [target["label"], stage_number])
				continue
			if stages.size() != int(expected_wave_counts[stage_number]):
				_fail("%s stage %d expected %d waves, got %d" % [target["label"], stage_number, int(expected_wave_counts[stage_number]), stages.size()])
			if str(quest_info.get("encounter_source", "")) != "wiki_stage_overrides":
				_fail("%s stage %d did not use recovered override source" % [target["label"], stage_number])
			if stage_number == 6 and int(quest_info.get("boss_id", 0)) <= 0:
				_fail("%s boss stage did not resolve a boss id" % target["label"])
			if stage_id == "":
				_fail("%s stage %d missing stage_id" % [target["label"], stage_number])

	if _failures.is_empty():
		print("VISION_STAGE_PATCH_SMOKE_OK")
		quit(0)
	else:
		print("VISION_STAGE_PATCH_SMOKE_FAIL")
		for failure in _failures:
			push_error(failure)
		quit(1)


func _fail(message: String) -> void:
	_failures.append(message)
