extends SceneTree

const QuestCampaignCatalogScript := preload("res://scripts/quest_campaign_catalog.gd")
const DAILY_ROULETTE_RESULT_COUNT := 14

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := root.get_node_or_null("/root/GameState")
	if game_state == null:
		_fail("GameState autoload was not available.")
		_finish()
		return

	game_state.set_meta("codex_disable_persistence", true)
	_reset_state(game_state)

	var regular_config: Dictionary = QuestCampaignCatalogScript.build_battle_config("land1", 1, 0, 1)
	var regular_result: Dictionary = game_state.call("commit_battle_victory_rewards", regular_config, {}, 0, 0, true, 0)
	_expect(_safe_bool(regular_result.get("first_clear", false)), "Regular stage did not count as a first clear.")
	_expect(_as_dictionary(regular_result.get("story_boss_roulette", {})).is_empty(), "Regular stage unexpectedly queued story boss roulette.")
	_expect(not bool(game_state.call("has_pending_story_boss_roulette_spin")), "Regular stage left a pending story boss roulette spin.")

	_reset_state(game_state)
	var boss_stage_number := QuestCampaignCatalogScript.boss_stage_number()
	var boss_config: Dictionary = QuestCampaignCatalogScript.build_battle_config("land1", 1, 0, boss_stage_number)
	var stage_id := str(_as_dictionary(boss_config.get("progression", {})).get("stage_id", boss_config.get("id", "")))
	var boss_result: Dictionary = game_state.call("commit_battle_victory_rewards", boss_config, {}, 0, 0, true, 0)
	var queued: Dictionary = _as_dictionary(boss_result.get("story_boss_roulette", {}))
	_expect(_safe_bool(boss_result.get("first_clear", false)), "Boss stage did not count as a first clear.")
	_expect(not queued.is_empty(), "First boss clear did not queue story boss roulette.")
	_expect(bool(game_state.call("has_pending_story_boss_roulette_spin")), "First boss clear did not leave a pending story boss roulette spin.")

	var pending: Dictionary = game_state.call("get_pending_story_boss_roulette_spin")
	_expect(str(pending.get("roulette_source", "")) == "story_boss", "Pending roulette source was not story_boss.")
	_expect(str(pending.get("stage_id", "")) == stage_id, "Pending roulette stage_id did not match the boss stage.")
	_expect(str(pending.get("return_scene_path", "")) == str(boss_config.get("return_scene_path", "")), "Pending roulette return scene did not preserve the quest return target.")
	_expect(not _safe_bool(pending.get("allow_back", true)), "Story boss roulette should disable the back button until claimed.")
	var reward_number := _safe_int(pending.get("reward_number", 0))
	_expect(reward_number >= 1 and reward_number <= DAILY_ROULETTE_RESULT_COUNT, "Story boss roulette reward number was outside 1-14.")
	_expect(_safe_bool(pending.get("is_win", false)) == (reward_number <= 7), "Story boss roulette win/loss split was not 7 wins / 7 misses.")

	var generic_pending: Dictionary = game_state.call("get_pending_roulette_spin")
	_expect(str(generic_pending.get("roulette_source", "")) == "story_boss", "Generic pending roulette did not prefer the boss spin.")

	var complete: Dictionary = game_state.call("complete_story_boss_roulette_spin")
	_expect(_safe_bool(complete.get("ok", false)), "Story boss roulette did not complete.")
	_expect(not bool(game_state.call("has_pending_story_boss_roulette_spin")), "Story boss roulette pending spin was not cleared after completion.")
	var claimed_stage_ids: Array = _as_array(game_state.quest_progress.get("boss_roulette_claimed_stage_ids", []))
	_expect(claimed_stage_ids.has(stage_id), "Completed story boss roulette did not mark the stage claimed.")

	var repeat_result: Dictionary = game_state.call("commit_battle_victory_rewards", boss_config, {}, 0, 0, false, 0)
	_expect(not _safe_bool(repeat_result.get("first_clear", true)), "Repeat boss clear still reported first_clear.")
	_expect(_as_dictionary(repeat_result.get("story_boss_roulette", {})).is_empty(), "Repeat boss clear queued story boss roulette again.")
	_expect(not bool(game_state.call("has_pending_story_boss_roulette_spin")), "Repeat boss clear left a pending story boss roulette spin.")

	_finish()


func _reset_state(game_state: Node) -> void:
	game_state.player_profile = game_state.call("_sanitize_player_profile", {})
	game_state.quest_progress = game_state.call("_sanitize_quest_progress", {})


func _finish() -> void:
	if _failures.is_empty():
		print("STORY_BOSS_ROULETTE_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("STORY_BOSS_ROULETTE_SMOKE_FAIL")
	quit(1)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)


func _as_dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


func _as_array(value: Variant) -> Array:
	return value if value is Array else []


func _safe_int(value: Variant, fallback: int = 0) -> int:
	if value == null:
		return fallback
	var value_type := typeof(value)
	if value_type == TYPE_INT or value_type == TYPE_FLOAT:
		return int(value)
	var text := str(value).strip_edges()
	if text.is_valid_int():
		return int(text)
	return fallback


func _safe_bool(value: Variant) -> bool:
	if value is bool:
		return bool(value)
	if value is int or value is float:
		return int(value) != 0
	var text := str(value).strip_edges().to_lower()
	return ["1", "true", "yes", "on"].has(text)
