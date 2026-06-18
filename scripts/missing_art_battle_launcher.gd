extends Node

const QuestCampaignCatalog := preload("res://scripts/quest_campaign_catalog.gd")
const BATTLE_SCENE_PATH := "res://scenes/battlescene.tscn"

@export var land_id := "land2"
@export var location_number := 1
@export var dungeon_index := 0
@export var stage_number := 2
@export var missing_monster_id := 217
@export var jump_to_first_missing_wave := true


func _ready() -> void:
	call_deferred("_launch_missing_art_battle")


func _launch_missing_art_battle() -> void:
	var state := get_node_or_null("/root/GameState")
	if state == null:
		push_error("MissingArtBattleLauncher could not find /root/GameState.")
		return

	var config: Dictionary = QuestCampaignCatalog.build_battle_config(land_id, location_number, dungeon_index, stage_number, true)
	if config.is_empty():
		push_error("MissingArtBattleLauncher could not build battle config for %s." % _stage_id())
		return

	if jump_to_first_missing_wave:
		var wave_index := _first_wave_with_monster(config, missing_monster_id)
		if wave_index >= 0:
			config["start_stage_index"] = wave_index

	config["codex_playtest_note"] = "Missing-art level: %s, monster_id=%d" % [_stage_id(), missing_monster_id]
	state.set_pending_battle_config(config)
	get_tree().change_scene_to_file(BATTLE_SCENE_PATH)


func _stage_id() -> String:
	return QuestCampaignCatalog.stage_id_key(land_id, location_number, dungeon_index, stage_number)


func _first_wave_with_monster(config: Dictionary, monster_id: int) -> int:
	var waves: Array = config.get("stages", [])
	for wave_index in waves.size():
		var wave: Variant = waves[wave_index]
		if wave is not Array:
			continue
		for enemy_variant: Variant in wave:
			if enemy_variant is Dictionary and int((enemy_variant as Dictionary).get("monster_id", 0)) == monster_id:
				return wave_index
	return -1
