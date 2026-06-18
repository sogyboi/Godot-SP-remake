extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := _get_or_create_game_state()
	_prepare_profile(game_state)
	_check_empty_party(game_state)
	_check_no_battle_gauge(game_state)
	_check_pending_and_abandon(game_state)
	_check_defeat_completion(game_state)
	_check_season_rollover(game_state)

	if _failures.is_empty():
		print("BATTLE_MODE_EDGE_CASES_SMOKE_OK")
		quit(0)
	else:
		for failure: String in _failures:
			push_error("FAIL: %s" % failure)
		print("BATTLE_MODE_EDGE_CASES_SMOKE_FAIL")
		quit(1)


func _get_or_create_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.set_meta("codex_disable_persistence", true)
		return existing
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta("codex_disable_persistence", true)
	root.add_child(game_state)
	return game_state


func _prepare_profile(game_state: Node) -> void:
	var profile: Dictionary = game_state.get("player_profile")
	profile["level"] = 12
	profile["battle_wine"] = 3
	profile["stamina_state"] = _stamina_state(30, 5, 5)
	profile["battle_coin"] = 640
	profile["battle_wins"] = 0
	profile["battle_losses"] = 0
	profile["battle_reward_state"] = {
		"daily_reset_stamp": "",
		"daily_participation_count": 0,
		"daily_claimed": false,
		"weekly_reset_stamp": "",
		"weekly_matches": 0,
		"weekly_wins": 0,
		"weekly_claimed": false,
	}
	profile["battle_mode_state"] = {}
	game_state.set("player_profile", profile)
	if game_state.has_method("auto_fill_battle_party"):
		game_state.auto_fill_battle_party()
	game_state.call("get_battle_mode_snapshot")


func _check_empty_party(game_state: Node) -> void:
	if game_state.has_method("clear_battle_party_slot"):
		for slot_index in range(4):
			game_state.clear_battle_party_slot(slot_index, false)
	var snapshot: Dictionary = game_state.call("get_battle_mode_snapshot")
	var selected := _as_dictionary(snapshot.get("selected_rival", {}))
	var result: Dictionary = game_state.start_battle_mode_match(str(selected.get("id", "")))
	_expect(str(result.get("error", "")) == "party", "Battle Mode blocks launch with an empty Battle Party")
	if game_state.has_method("auto_fill_battle_party"):
		game_state.auto_fill_battle_party()


func _check_no_battle_gauge(game_state: Node) -> void:
	var profile: Dictionary = game_state.get("player_profile")
	profile["battle_wine"] = 3
	profile["stamina_state"] = _stamina_state(30, 0, 5)
	game_state.set("player_profile", profile)
	var snapshot: Dictionary = game_state.call("get_battle_mode_snapshot")
	var selected := _as_dictionary(snapshot.get("selected_rival", {}))
	var result: Dictionary = game_state.start_battle_mode_match(str(selected.get("id", "")))
	_expect(str(result.get("error", "")) == "battle_gauge", "Battle Mode blocks launch with no Battle Gauge")
	profile = game_state.get("player_profile")
	profile["battle_wine"] = 3
	profile["stamina_state"] = _stamina_state(30, 5, 5)
	game_state.set("player_profile", profile)


func _check_pending_and_abandon(game_state: Node) -> void:
	var snapshot: Dictionary = game_state.call("get_battle_mode_snapshot")
	var selected := _as_dictionary(snapshot.get("selected_rival", {}))
	var before_profile: Dictionary = game_state.get("player_profile")
	var before_wine := int(before_profile.get("battle_wine", 0))
	var before_gauge := _battle_gauge_current(game_state)
	var config: Dictionary = game_state.start_battle_mode_match(str(selected.get("id", "")))
	var match_id := str(config.get("match_id", ""))
	_expect(match_id != "", "Battle Mode starts a match for pending/abandon checks")
	var after_start: Dictionary = game_state.call("get_battle_mode_snapshot")
	_expect(not _as_dictionary(after_start.get("pending_match", {})).is_empty(), "Battle Mode exposes pending match state")
	_expect(int(game_state.get("player_profile").get("battle_wine", 0)) == before_wine, "Battle Mode pending start leaves Battle Wine as a refill item")
	_expect(_battle_gauge_current(game_state) == before_gauge - 1, "Battle Mode pending start spends the configured Battle Gauge cost")
	var second_start: Dictionary = game_state.start_battle_mode_match(str(selected.get("id", "")))
	_expect(str(second_start.get("error", "")) == "pending", "Battle Mode blocks a second launch while pending")
	var abandoned := bool(game_state.abandon_battle_mode_match(match_id, "smoke"))
	_expect(abandoned, "Battle Mode abandon API completes the pending duel as a loss")
	var after_abandon: Dictionary = game_state.call("get_battle_mode_snapshot")
	_expect(_as_dictionary(after_abandon.get("pending_match", {})).is_empty(), "Battle Mode abandon clears pending match")
	_expect(int(game_state.get("player_profile").get("battle_losses", 0)) >= 1, "Battle Mode abandon records a loss")
	var reward_snapshot := _as_dictionary(after_abandon.get("reward_snapshot", {}))
	_expect(not bool(reward_snapshot.get("daily_available", false)), "Battle Mode abandon does not unlock participation rewards")


func _check_defeat_completion(game_state: Node) -> void:
	var snapshot: Dictionary = game_state.call("get_battle_mode_snapshot")
	var selected := _as_dictionary(snapshot.get("selected_rival", {}))
	var config: Dictionary = game_state.start_battle_mode_match(str(selected.get("id", "")))
	var match_id := str(config.get("match_id", ""))
	_expect(match_id != "", "Battle Mode starts a match for defeat completion")
	var completed := bool(game_state.complete_battle_mode_match(match_id, false))
	_expect(completed, "Battle Mode defeat completion accepts the pending match")
	var after_defeat: Dictionary = game_state.call("get_battle_mode_snapshot")
	_expect(_as_dictionary(after_defeat.get("pending_match", {})).is_empty(), "Battle Mode defeat clears pending match")
	var reward_snapshot := _as_dictionary(after_defeat.get("reward_snapshot", {}))
	_expect(bool(reward_snapshot.get("daily_available", false)), "Battle Mode completed defeat still unlocks participation reward")


func _check_season_rollover(game_state: Node) -> void:
	var profile: Dictionary = game_state.get("player_profile")
	var battle_state := _as_dictionary(profile.get("battle_mode_state", {})).duplicate(true)
	battle_state["season_id"] = "old_smoke_season"
	battle_state["pending_match"] = {}
	profile["battle_mode_state"] = battle_state
	game_state.set("player_profile", profile)
	var snapshot: Dictionary = game_state.call("get_battle_mode_snapshot")
	_expect(str(snapshot.get("season_id", "")) != "old_smoke_season", "Battle Mode rolls stale season ids forward")
	_expect(_as_array(_as_dictionary(game_state.get("player_profile").get("battle_mode_state", {})).get("rivals", [])).size() == 48, "Battle Mode rollover rebuilds the rival season")


func _as_dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


func _as_array(value: Variant) -> Array:
	return value if value is Array else []


func _stamina_state(quest_current: int, battle_current: int, hell_current: int) -> Dictionary:
	var now := int(Time.get_unix_time_from_system())
	return {
		"schema_version": 1,
		"quest": {"current": quest_current, "max": 41, "baseline": quest_current, "last_update_unix": now},
		"battle": {"current": battle_current, "max": 6, "baseline": battle_current, "last_update_unix": now},
		"hell": {"current": hell_current, "max": 5, "baseline": hell_current, "last_update_unix": now},
	}


func _battle_gauge_current(game_state: Node) -> int:
	var snapshot: Dictionary = game_state.call("get_stamina_snapshot")
	return int(_as_dictionary(snapshot.get("battle", {})).get("current", 0))


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
