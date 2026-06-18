extends SceneTree

const GameStateScript = preload("res://scripts/game_state.gd")
const QuestCampaignCatalogScript = preload("res://scripts/quest_campaign_catalog.gd")

const SAVE_DATA_PATH := "user://player_state.json"

var _failures: Array[String] = []
var _original_save_bytes := PackedByteArray()
var _had_original_save := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_backup_save()
	_delete_save()

	var game_state := _get_or_create_game_state()
	await process_frame
	await process_frame
	if game_state.has_method("reset_session_from_seed"):
		game_state.reset_session_from_seed()
		await process_frame
		await process_frame
	game_state.player_profile["debug_tools_enabled"] = false
	game_state.player_profile["level"] = 1

	_expect_true("first stage starts unlocked", game_state.is_quest_stage_unlocked("land1", 1, 0, 1))
	_expect_false("second stage starts locked", game_state.is_quest_stage_unlocked("land1", 1, 0, 2))
	_expect_false("next dungeon starts locked", game_state.is_quest_dungeon_unlocked("land1", 1, 1))

	game_state.player_profile["level"] = 99
	_expect_false("high account level does not skip stage order", game_state.is_quest_stage_unlocked("land1", 1, 0, 2))
	_expect_false("high account level does not skip land order", game_state.is_quest_land_unlocked("land2"))

	game_state.player_profile["level"] = 1
	game_state.record_quest_stage_clear("land1", 1, 0, 1)
	_expect_true("stage two unlocks after stage one clear at level one", game_state.is_quest_stage_unlocked("land1", 1, 0, 2))
	_expect_false("stage three still needs stage two clear", game_state.is_quest_stage_unlocked("land1", 1, 0, 3))

	game_state.record_quest_stage_clear("land1", 1, 0, 2)
	_expect_true("stage three unlocks after stage two clear at level one", game_state.is_quest_stage_unlocked("land1", 1, 0, 3))

	for stage_number in range(3, QuestCampaignCatalogScript.stages_per_dungeon() + 1):
		game_state.record_quest_stage_clear("land1", 1, 0, stage_number)
	_expect_true("next dungeon unlocks after previous dungeon clear at level one", game_state.is_quest_dungeon_unlocked("land1", 1, 1))

	var first_location := QuestCampaignCatalogScript.get_location("land1", 1)
	var dungeons: Array = first_location.get("dungeons", [])
	for dungeon_index in range(1, dungeons.size()):
		for stage_number in range(1, QuestCampaignCatalogScript.stages_per_dungeon() + 1):
			game_state.record_quest_stage_clear("land1", 1, dungeon_index, stage_number)
	_expect_true("next location unlocks after previous location clear at level one", game_state.is_quest_location_unlocked("land1", 2))

	game_state.set_debug_tools_enabled(true)
	_expect_true("debug unlock still opens later land", game_state.is_quest_land_unlocked("land2"))

	_restore_save()

	if _failures.is_empty():
		print("QUEST_SEQUENCE_UNLOCK_PROBE_OK")
		quit(0)
		return

	for failure in _failures:
		push_error(failure)
	quit(1)


func _get_or_create_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		return existing
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	root.add_child(game_state)
	return game_state


func _expect_true(label: String, value: bool) -> void:
	if not value:
		_fail(label)


func _expect_false(label: String, value: bool) -> void:
	if value:
		_fail(label)


func _backup_save() -> void:
	_had_original_save = FileAccess.file_exists(SAVE_DATA_PATH)
	if _had_original_save:
		_original_save_bytes = FileAccess.get_file_as_bytes(SAVE_DATA_PATH)


func _restore_save() -> void:
	if _had_original_save:
		var file := FileAccess.open(SAVE_DATA_PATH, FileAccess.WRITE)
		if file != null:
			file.store_buffer(_original_save_bytes)
			file.close()
		return
	_delete_save()


func _delete_save() -> void:
	if not FileAccess.file_exists(SAVE_DATA_PATH):
		return
	var absolute_path := ProjectSettings.globalize_path(SAVE_DATA_PATH)
	var remove_error := DirAccess.remove_absolute(absolute_path)
	if remove_error != OK and FileAccess.file_exists(SAVE_DATA_PATH):
		_fail("unable to delete probe save at %s (err=%d)" % [absolute_path, remove_error])


func _fail(message: String) -> void:
	_failures.append(message)
