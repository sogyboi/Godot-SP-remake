extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta("codex_disable_persistence", true)
	root.add_child(game_state)
	await process_frame

	if game_state.has_method("reset_session_from_seed"):
		game_state.call("reset_session_from_seed")
	await process_frame
	if game_state.has_method("complete_profile_setup"):
		game_state.call("complete_profile_setup", "Codex QA", "res://ref/sprites/qb_t_288.png")
	if game_state.has_method("refresh_time_gated_profile_state"):
		game_state.call("refresh_time_gated_profile_state", false, false)

	_prime_weekly_chest_state(game_state, 9, {}, 0)
	_check_all_chests_available(game_state)

	var profile_before: Dictionary = _profile_copy(game_state)
	var gems_before := int(profile_before.get("gems", 0))
	var first_reward: Dictionary = game_state.open_hellgate_chest()
	_expect(not first_reward.is_empty(), "first unlocked weekly chest can be claimed")
	var profile_after_first: Dictionary = _profile_copy(game_state)
	var first_claimed: Dictionary = _reward_state(profile_after_first).get("weekly_claimed_chests", {}) as Dictionary
	_expect(_as_bool(first_claimed.get("0", false)), "claiming chest 1 records only chest 1 claimed")
	_expect(not _as_bool(_reward_state(profile_after_first).get("weekly_claimed", false)), "legacy weekly_claimed remains false until all threshold chests are claimed")
	_expect(int(profile_after_first.get("gems", 0)) > gems_before, "first weekly chest applies its reward rows")

	game_state.set_hellgate_selected_chest(1)
	var second_ready: Dictionary = game_state.get_hellgate_reward_snapshot()
	_expect(_as_bool(second_ready.get("weekly_available", false)), "claiming chest 1 does not block chest 2")
	_expect(not _as_bool(second_ready.get("selected_chest_claimed", false)), "selected chest 2 is still unclaimed")
	var second_reward: Dictionary = game_state.open_hellgate_chest()
	_expect(not second_reward.is_empty(), "second unlocked weekly chest can be claimed independently")
	var profile_after_second: Dictionary = _profile_copy(game_state)
	var second_claimed: Dictionary = _reward_state(profile_after_second).get("weekly_claimed_chests", {}) as Dictionary
	_expect(_as_bool(second_claimed.get("0", false)) and _as_bool(second_claimed.get("1", false)), "claim map stores both claimed chests after second claim")

	game_state.set_hellgate_selected_chest(0)
	var gems_after_second := int(_profile_copy(game_state).get("gems", 0))
	var duplicate_reward: Dictionary = game_state.open_hellgate_chest()
	_expect(duplicate_reward.is_empty(), "claimed weekly chest cannot be claimed twice")
	_expect(int(_profile_copy(game_state).get("gems", 0)) == gems_after_second, "duplicate claim does not apply rewards")

	game_state.set_hellgate_selected_chest(2)
	_expect(not game_state.open_hellgate_chest().is_empty(), "third weekly chest remains claimable")
	game_state.set_hellgate_selected_chest(3)
	_expect(not game_state.open_hellgate_chest().is_empty(), "fourth weekly chest remains claimable")
	_expect(_as_bool(_reward_state(_profile_copy(game_state)).get("weekly_claimed", false)), "legacy weekly_claimed becomes true only after all chests are claimed")

	var legacy_state: Dictionary = game_state.call("_sanitize_hellgate_reward_state", {"weekly_claimed": true})
	var legacy_claimed: Dictionary = legacy_state.get("weekly_claimed_chests", {}) as Dictionary
	_expect(legacy_claimed.size() == 4 and _as_bool(legacy_state.get("weekly_claimed", false)), "legacy weekly_claimed saves migrate to all weekly chest keys claimed")

	_prime_weekly_chest_state(game_state, 9, {"0": true, "1": true}, 1)
	_force_stale_weekly_stamp(game_state)
	game_state.refresh_time_gated_profile_state(false, false)
	var reset_claimed: Dictionary = _reward_state(_profile_copy(game_state)).get("weekly_claimed_chests", {}) as Dictionary
	_expect(reset_claimed.is_empty(), "weekly reset clears per-chest claim map")

	if is_instance_valid(game_state):
		game_state.queue_free()
	await process_frame

	if _failures.is_empty():
		print("HELLGATE_WEEKLY_CHEST_CLAIM_SMOKE_OK")
		quit(0)
	else:
		for failure: String in _failures:
			push_error("FAIL: %s" % failure)
		print("HELLGATE_WEEKLY_CHEST_CLAIM_SMOKE_FAIL")
		quit(1)


func _prime_weekly_chest_state(game_state: Node, weekly_clears: int, claimed_chests: Dictionary, selected_chest: int) -> void:
	var profile: Dictionary = _profile_copy(game_state)
	var reward_state: Dictionary = _reward_state(profile)
	reward_state["daily_participation_count"] = 2
	reward_state["daily_claimed"] = false
	reward_state["weekly_clears"] = weekly_clears
	reward_state["weekly_claimed"] = claimed_chests.size() >= 4
	reward_state["weekly_claimed_chests"] = claimed_chests.duplicate(true)
	reward_state["max_gate_index"] = 3
	profile["hellgate_reward_state"] = reward_state
	profile["gems"] = 100
	profile["gold"] = 1000
	profile["gold_ticket"] = 0
	profile["platinum_ticket"] = 0
	game_state.set("player_profile", profile)
	game_state.set_hellgate_selected_chest(selected_chest)


func _check_all_chests_available(game_state: Node) -> void:
	var snapshot: Dictionary = game_state.get_hellgate_reward_snapshot()
	_expect(_as_bool(snapshot.get("weekly_available", false)), "selected chest starts claimable")
	_expect(_as_bool(snapshot.get("any_weekly_available", false)), "weekly summary reports available chests")
	var chests: Array = snapshot.get("weekly_chests", []) if snapshot.get("weekly_chests", []) is Array else []
	_expect(chests.size() == 4, "Hellgate weekly snapshot exposes four threshold chests")
	for chest_index: int in range(chests.size()):
		var chest: Dictionary = chests[chest_index] if chests[chest_index] is Dictionary else {}
		_expect(_as_bool(chest.get("unlocked", false)), "weekly chest %d is unlocked by test clears" % [chest_index + 1])
		_expect(_as_bool(chest.get("available", false)), "weekly chest %d starts available" % [chest_index + 1])
		_expect(not _as_bool(chest.get("claimed", false)), "weekly chest %d starts unclaimed" % [chest_index + 1])


func _force_stale_weekly_stamp(game_state: Node) -> void:
	var profile: Dictionary = _profile_copy(game_state)
	var reward_state: Dictionary = _reward_state(profile)
	reward_state["weekly_reset_stamp"] = "2000-W01"
	profile["hellgate_reward_state"] = reward_state
	game_state.set("player_profile", profile)


func _profile_copy(game_state: Node) -> Dictionary:
	var profile_value: Variant = game_state.get("player_profile")
	return (profile_value as Dictionary).duplicate(true) if profile_value is Dictionary else {}


func _reward_state(profile: Dictionary) -> Dictionary:
	var state_value: Variant = profile.get("hellgate_reward_state", {})
	return (state_value as Dictionary).duplicate(true) if state_value is Dictionary else {}


func _as_bool(value: Variant) -> bool:
	match typeof(value):
		TYPE_BOOL:
			return value
		TYPE_INT, TYPE_FLOAT:
			return float(value) != 0.0
		TYPE_STRING:
			var normalized := str(value).strip_edges().to_lower()
			return normalized in ["1", "true", "yes", "on"]
		_:
			return false


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_failures.append(message)
