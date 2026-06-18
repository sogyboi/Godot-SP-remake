extends SceneTree

const QuestCampaignCatalogScript = preload("res://scripts/quest_campaign_catalog.gd")

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_check_background("Windy Forest stage 1", "land1", 1, 0, 1, "res://ref/sprites/puzzle_bg_1.png")
	_check_background("Echoing Cave stage 1", "land1", 1, 1, 1, "res://ref/sprites/puzzle_bg_2.png")
	_check_background("Windy Plain stage 1", "land1", 1, 2, 1, "res://ref/sprites/puzzle_bg_3.png")
	if _failures.is_empty():
		print("QUEST_BATTLE_BACKGROUND_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	quit(1)


func _check_background(label: String, land_id: String, location_number: int, dungeon_index: int, stage_number: int, expected_path: String) -> void:
	var config := QuestCampaignCatalogScript.build_battle_config(land_id, location_number, dungeon_index, stage_number, false)
	var actual_path := str(config.get("background_path", ""))
	if actual_path != expected_path:
		_failures.append("%s expected %s but got %s" % [label, expected_path, actual_path])

