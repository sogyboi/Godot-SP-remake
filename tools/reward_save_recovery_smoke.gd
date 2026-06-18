extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")

const SAVE_PATH := "user://player_state.json"
const BACKUP_PATH := "user://player_state.backup.json"
const STAGE_ID := "smoke_land_1_0_1"

var _failures: Array[String] = []
var _had_save := false
var _had_backup := false
var _save_bytes := PackedByteArray()
var _backup_bytes := PackedByteArray()


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_capture_original_files()
	await _dispose_existing_game_state()

	await _write_baseline_save()
	await _test_battle_commit_and_reopen()
	await _test_backup_restore()
	await _test_double_invalid_fallback()

	await _dispose_existing_game_state()
	_restore_original_files()

	if _failures.is_empty():
		print("REWARD_SAVE_RECOVERY_SMOKE_OK")
		quit(0)
		return

	for failure in _failures:
		push_error(failure)
	quit(1)


func _test_battle_commit_and_reopen() -> void:
	var state = await _instantiate_game_state(false)
	var profile_before: Dictionary = state.call("get_player_profile_snapshot")
	var owned_before := _owned_card_count(state)
	var preview: Dictionary = state.call("preview_random_card_reward", ["N", "HN", "R"])
	if preview.is_empty():
		_fail("Battle reward preview returned no card.")
		await _dispose_game_state_node(state)
		return

	var reward_bundle := {
		"gold_first_clear": 321,
		"gold_repeat": 111,
		"exp_first_clear": 45,
		"exp_repeat": 12,
		"repeatable_rows": [
			{"grant_kind": "profile_counter", "profile_key": "battle_coin", "amount": 7, "label": "Battle Coin"},
		],
		"clear_bonus_rows": [
			{"grant_kind": "profile_counter", "profile_key": "gems", "amount": 2, "label": "Gems"},
		],
		"perfect_bonus_rows": [
			{"grant_kind": "profile_counter", "profile_key": "wine", "amount": 1, "label": "Wine"},
		],
		"stage_reward_stage_id": STAGE_ID,
		"stage_reward_slots": [
			{
				"slot_id": "safe_slot",
				"label": "SAFE",
				"kind": "utility",
				"reward_row": {"grant_kind": "profile_counter", "profile_key": "safe_count", "amount": 1, "label": "Safe"},
			},
		],
	}
	var battle_config := {
		"progression": {"stage_id": STAGE_ID},
		"card_reward": {"rarities": ["N", "HN", "R"]},
	}

	var committed: Dictionary = state.call(
		"commit_battle_victory_rewards",
		battle_config,
		reward_bundle,
		4,
		40,
		true,
		int(preview.get("catalog_id", 0))
	)
	var reward_card: Dictionary = committed.get("reward_card", {})
	if int(reward_card.get("catalog_id", 0)) != int(preview.get("catalog_id", 0)):
		_fail("Committed reward card did not match the previewed catalog id.")
	if not bool(committed.get("first_clear", false)):
		_fail("Victory commit did not report first_clear=true on a fresh stage.")
	if not bool(committed.get("perfect_clear", false)):
		_fail("Victory commit did not preserve perfect_clear=true.")
	if not bool(committed.get("perfect_clear_this_run", false)):
		_fail("Victory commit did not report perfect_clear_this_run=true.")
	if not bool(committed.get("perfect_bonus_awarded", false)):
		_fail("Fresh perfect victory did not report perfect_bonus_awarded=true.")

	var profile_after: Dictionary = state.call("get_player_profile_snapshot")
	if int(profile_after.get("gold", 0)) != int(profile_before.get("gold", 0)) + 321:
		_fail("Victory commit did not apply the first-clear gold reward.")
	if int(profile_after.get("battle_coin", 0)) != int(profile_before.get("battle_coin", 0)) + 7:
		_fail("Victory commit did not apply repeatable reward rows.")
	if int(profile_after.get("gems", 0)) != int(profile_before.get("gems", 0)) + 2:
		_fail("Victory commit did not apply clear bonus reward rows.")
	if int(profile_after.get("wine", 0)) != int(profile_before.get("wine", 0)) + 1:
		_fail("Victory commit did not apply perfect bonus reward rows.")
	if int(profile_after.get("safe_count", 0)) != int(profile_before.get("safe_count", 0)) + 1:
		_fail("Victory commit did not unlock the stage discovery reward.")
	if _owned_card_count(state) != owned_before + 1:
		_fail("Victory commit did not grant exactly one reward card.")
	if not bool(state.call("is_quest_stage_cleared", STAGE_ID)):
		_fail("Victory commit did not mark the quest stage cleared.")

	var live_save := _read_json(SAVE_PATH)
	var quest_progress: Dictionary = live_save.get("quest_progress", {})
	var cleared_stage_ids: Array = quest_progress.get("cleared_stage_ids", [])
	if not cleared_stage_ids.has(STAGE_ID):
		_fail("Saved quest progress did not persist the cleared stage id.")

	await _dispose_game_state_node(state)

	var reopened = await _instantiate_game_state(true)
	var reopened_profile: Dictionary = reopened.call("get_player_profile_snapshot")
	if int(reopened_profile.get("gold", 0)) != int(profile_after.get("gold", 0)):
		_fail("Reloaded save lost the committed gold reward.")
	if _owned_card_count(reopened) != owned_before + 1:
		_fail("Reloaded save duplicated or lost the committed reward card.")
	if not bool(reopened.call("is_quest_stage_cleared", STAGE_ID)):
		_fail("Reloaded save lost the cleared quest stage.")
	var repeat_profile_before: Dictionary = reopened.call("get_player_profile_snapshot")
	var repeat_committed: Dictionary = reopened.call(
		"commit_battle_victory_rewards",
		battle_config,
		reward_bundle,
		0,
		0,
		true,
		0
	)
	if bool(repeat_committed.get("first_clear", true)):
		_fail("Repeat perfect victory incorrectly reported first_clear=true.")
	if not bool(repeat_committed.get("perfect_clear_this_run", false)):
		_fail("Repeat perfect victory did not preserve perfect_clear_this_run=true.")
	if bool(repeat_committed.get("perfect_bonus_awarded", false)):
		_fail("Repeat perfect victory incorrectly awarded perfect_bonus_rows.")
	var repeat_profile_after: Dictionary = reopened.call("get_player_profile_snapshot")
	if int(repeat_profile_after.get("wine", 0)) != int(repeat_profile_before.get("wine", 0)):
		_fail("Repeat perfect victory should not grant the one-time perfect wine bonus again.")
	await _dispose_game_state_node(reopened)


func _test_backup_restore() -> void:
	var backup_state := _read_json(SAVE_PATH)
	var profile: Dictionary = backup_state.get("player_profile", {})
	profile["username"] = "RecoveredProfile"
	profile["gold"] = 4242
	backup_state["player_profile"] = profile
	_write_json(BACKUP_PATH, backup_state)
	_write_text(SAVE_PATH, "{ not valid json")

	var recovered = await _instantiate_game_state(true)
	var recovered_profile: Dictionary = recovered.call("get_player_profile_snapshot")
	if str(recovered_profile.get("username", "")) != "RecoveredProfile":
		_fail("Backup restore did not load the backup player profile.")
	if int(recovered_profile.get("gold", 0)) != 4242:
		_fail("Backup restore did not restore the backup gold value.")
	await _dispose_game_state_node(recovered)

	var restored_live := _read_json(SAVE_PATH)
	var restored_profile: Dictionary = restored_live.get("player_profile", {})
	if str(restored_profile.get("username", "")) != "RecoveredProfile":
		_fail("Backup restore did not rewrite the live save from the backup.")


func _test_double_invalid_fallback() -> void:
	_write_text(SAVE_PATH, "{ invalid live")
	_write_text(BACKUP_PATH, "{ invalid backup")

	var state = await _instantiate_game_state(true)
	var profile: Dictionary = state.call("get_player_profile_snapshot")
	if profile.is_empty():
		_fail("Double-invalid save recovery did not fall back to starter state.")
	elif int(profile.get("level", 0)) < 1:
		_fail("Starter fallback profile did not initialize a valid player level.")
	elif str(profile.get("username", "")).strip_edges() == "":
		_fail("Starter fallback profile did not initialize a player name.")
	await _dispose_game_state_node(state)


func _write_baseline_save() -> void:
	var state = await _instantiate_game_state(true)
	var snapshot: Dictionary = state.call("_build_save_state_snapshot")
	var profile: Dictionary = snapshot.get("player_profile", {})
	profile["username"] = "SmokeBaseline"
	profile["gold"] = 100
	profile["exp"] = 0
	profile["gems"] = 10
	profile["wine"] = 3
	profile["battle_coin"] = 0
	profile["safe_count"] = 0
	snapshot["player_profile"] = profile
	var quest_progress: Dictionary = snapshot.get("quest_progress", {})
	quest_progress["cleared_stage_ids"] = []
	quest_progress["perfect_stage_ids"] = []
	quest_progress["stage_reward_unlocks"] = {}
	snapshot["quest_progress"] = quest_progress
	_write_json(SAVE_PATH, snapshot)
	_write_json(BACKUP_PATH, snapshot)
	await _dispose_game_state_node(state)


func _instantiate_game_state(disable_persistence: bool = false):
	var state := GameStateScript.new()
	state.name = "GameState"
	if disable_persistence:
		state.set_meta("codex_disable_persistence", true)
	root.add_child(state)
	await process_frame
	await process_frame
	return state


func _dispose_existing_game_state() -> void:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.queue_free()
		await process_frame
		await process_frame


func _dispose_game_state_node(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	node.queue_free()
	await process_frame
	await process_frame


func _owned_card_count(state: Node) -> int:
	var cards_variant: Variant = state.get("owned_cards")
	return (cards_variant as Array).size() if cards_variant is Array else 0


func _capture_original_files() -> void:
	_had_save = FileAccess.file_exists(SAVE_PATH)
	_had_backup = FileAccess.file_exists(BACKUP_PATH)
	if _had_save:
		_save_bytes = FileAccess.get_file_as_bytes(SAVE_PATH)
	if _had_backup:
		_backup_bytes = FileAccess.get_file_as_bytes(BACKUP_PATH)


func _restore_original_files() -> void:
	if _had_save:
		_write_bytes(SAVE_PATH, _save_bytes)
	else:
		_remove_file(SAVE_PATH)
	if _had_backup:
		_write_bytes(BACKUP_PATH, _backup_bytes)
	else:
		_remove_file(BACKUP_PATH)


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _write_json(path: String, data: Dictionary) -> void:
	_write_text(path, JSON.stringify(data, "\t"))


func _write_text(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_fail("Unable to open %s for writing." % path)
		return
	file.store_string(text)


func _write_bytes(path: String, bytes: PackedByteArray) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_fail("Unable to restore %s." % path)
		return
	file.store_buffer(bytes)


func _remove_file(path: String) -> void:
	var absolute_path := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(absolute_path)


func _fail(message: String) -> void:
	if _failures.has(message):
		return
	_failures.append(message)
