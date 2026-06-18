extends SceneTree

var _failures: Array[String] = []
const DAILY_ROULETTE_EXPECTED_WIN_COUNT := 7
const DAILY_ROULETTE_RESULT_COUNT := 14


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := root.get_node_or_null("/root/GameState")
	if game_state == null:
		_fail("GameState autoload was not available.")
		_finish()
		return

	game_state.set_meta("codex_disable_persistence", true)
	var clean_profile: Dictionary = game_state.call("_sanitize_player_profile", {})
	game_state.player_profile = clean_profile

	_check_migration(game_state)
	_check_all_outcome_rows(game_state)
	_check_spin_lifecycle(game_state)
	_check_all_reward_rows_grant(game_state)
	_check_loss_rows_consume_without_grant(game_state)
	_check_reset_reenables_spin(game_state)
	_check_stale_pending_reset(game_state)

	_finish()


func _check_migration(game_state: Node) -> void:
	var migrated: Dictionary = game_state.call("migrate_save_data", {"version": 4, "player_profile": {}})
	_expect(_safe_int(migrated.get("version", 0)) >= 5, "Migration did not advance a v4 save to v5.")
	var profile: Dictionary = _as_dictionary(migrated.get("player_profile", {}))
	_expect(profile.has("daily_roulette_state"), "Migrated profile did not include daily_roulette_state.")
	var roulette_state: Dictionary = _as_dictionary(profile.get("daily_roulette_state", {}))
	_expect(roulette_state.has("last_spin_reset_stamp"), "Migrated roulette state missed last_spin_reset_stamp.")
	_expect(roulette_state.has("pending_spin"), "Migrated roulette state missed pending_spin.")


func _check_spin_lifecycle(game_state: Node) -> void:
	var snapshot: Dictionary = game_state.call("get_daily_roulette_snapshot")
	_expect(_as_dictionary(snapshot).has("reward_list"), "Snapshot missed reward_list.")
	_expect(_as_array(snapshot.get("reward_list", [])).size() == DAILY_ROULETTE_EXPECTED_WIN_COUNT, "Snapshot reward_list was not 7 entries.")

	var first_start: Dictionary = game_state.call("start_daily_roulette_spin")
	_expect(_safe_bool(first_start.get("ok", false)), "First start did not return ok.")
	_expect(_safe_int(first_start.get("reward_number", 0)) >= 1 and _safe_int(first_start.get("reward_number", 0)) <= DAILY_ROULETTE_RESULT_COUNT, "First start reward_number was outside 1-14.")
	_expect(_as_array(first_start.get("reward_list", [])).size() == DAILY_ROULETTE_EXPECTED_WIN_COUNT, "First start reward_list was not 7 entries.")
	var reward_grant: Dictionary = _as_dictionary(first_start.get("reward_grant", {}))
	var first_is_win := _safe_bool(first_start.get("is_win", false))
	if first_is_win:
		_expect(not reward_grant.is_empty(), "Winning first start missed reward_grant.")
		_expect(_safe_int(first_start.get("reward_amount", 0)) == _safe_int(reward_grant.get("amount", -1)), "reward_amount did not match reward_grant amount.")
	else:
		_expect(reward_grant.is_empty(), "Losing first start unexpectedly included reward_grant.")
		_expect(_safe_int(first_start.get("reward_amount", -1)) == 0, "Losing first start did not have reward_amount 0.")

	var second_start: Dictionary = game_state.call("start_daily_roulette_spin")
	_expect(_safe_bool(second_start.get("resumed_pending_spin", false)), "Second start did not resume the pending spin.")
	_expect(_safe_int(second_start.get("reward_number", 0)) == _safe_int(first_start.get("reward_number", -1)), "Resumed spin changed reward_number.")

	var profile_key := str(reward_grant.get("profile_key", "")).strip_edges()
	var amount := _safe_int(reward_grant.get("amount", 0))
	var before_count := _safe_int(game_state.player_profile.get(profile_key, 0))
	var complete: Dictionary = game_state.call("complete_daily_roulette_spin")
	_expect(_safe_bool(complete.get("ok", false)), "Complete did not return ok.")
	_expect(_safe_bool(complete.get("is_win", false)) == first_is_win, "Complete win/loss state did not match pending spin.")
	_expect(_as_array(complete.get("grants", [])).size() == (1 if first_is_win else 0), "Complete returned the wrong number of grants.")
	_expect(_as_dictionary(game_state.player_profile.get("daily_roulette_state", {})).get("pending_spin", {}) == {}, "Complete did not clear pending_spin.")
	_expect(str(_as_dictionary(game_state.player_profile.get("daily_roulette_state", {})).get("last_spin_reset_stamp", "")) == str(first_start.get("reset_stamp", "")), "Complete did not stamp last_spin_reset_stamp.")
	if first_is_win:
		_expect(_safe_int(game_state.player_profile.get(profile_key, 0)) == before_count + amount, "Complete did not apply the selected profile reward exactly once.")

	var after_count := _safe_int(game_state.player_profile.get(profile_key, 0))
	var duplicate_complete: Dictionary = game_state.call("complete_daily_roulette_spin")
	_expect(_safe_bool(duplicate_complete.get("already_claimed", false)), "Duplicate complete did not return already_claimed.")
	_expect(_safe_int(game_state.player_profile.get(profile_key, 0)) == after_count, "Duplicate complete changed the reward balance.")

	var claimed_start: Dictionary = game_state.call("start_daily_roulette_spin")
	_expect(_safe_bool(claimed_start.get("already_claimed", false)), "Start after completion did not return already_claimed.")
	_expect(_as_dictionary(game_state.player_profile.get("daily_roulette_state", {})).get("pending_spin", {}) == {}, "Start after completion created a pending spin.")


func _check_all_outcome_rows(game_state: Node) -> void:
	var clean_profile: Dictionary = game_state.call("_sanitize_player_profile", {})
	game_state.player_profile = clean_profile
	var snapshot: Dictionary = game_state.call("get_daily_roulette_snapshot")
	var reset_stamp := str(snapshot.get("daily_reset_stamp", ""))
	for reward_number in range(1, DAILY_ROULETTE_RESULT_COUNT + 1):
		var pending_spin: Dictionary = game_state.call("_build_daily_roulette_pending_spin_for_number", reset_stamp, reward_number)
		_expect(_safe_int(pending_spin.get("reward_number", 0)) == reward_number, "Outcome helper did not preserve reward_number %d." % reward_number)
		_expect(_safe_bool(pending_spin.get("is_win", false)) == (reward_number <= DAILY_ROULETTE_EXPECTED_WIN_COUNT), "Outcome %d win/loss flag was wrong." % reward_number)
		if reward_number <= DAILY_ROULETTE_EXPECTED_WIN_COUNT:
			_expect(not _as_dictionary(pending_spin.get("reward_grant", {})).is_empty(), "Winning outcome %d missed reward_grant." % reward_number)
			_expect(_safe_int(pending_spin.get("reward_amount", 0)) > 0, "Winning outcome %d missed reward_amount." % reward_number)
		else:
			_expect(_as_dictionary(pending_spin.get("reward_grant", {})).is_empty(), "Losing outcome %d unexpectedly had reward_grant." % reward_number)
			_expect(_safe_int(pending_spin.get("reward_amount", -1)) == 0, "Losing outcome %d did not have reward_amount 0." % reward_number)


func _check_stale_pending_reset(game_state: Node) -> void:
	var stale_pending := {
		"reset_stamp": "1900-01-01",
		"started_unix": 1,
		"reward_number": 1,
		"reward_amount": 5,
		"reward_list": [5, 2500, 1, 1, 1, 1, 3],
		"reward_grant": {"label": "Gems", "amount": 5, "grant_kind": "profile_counter", "profile_key": "gems", "source": "daily_roulette"},
	}
	game_state.player_profile["daily_roulette_state"] = {
		"last_spin_reset_stamp": "",
		"pending_spin": stale_pending,
	}
	game_state.call("refresh_time_gated_profile_state", false, false)
	var state: Dictionary = _as_dictionary(game_state.player_profile.get("daily_roulette_state", {}))
	_expect(_as_dictionary(state.get("pending_spin", {})).is_empty(), "Stale pending spin was not cleared on daily reset refresh.")


func _check_all_reward_rows_grant(game_state: Node) -> void:
	var rows: Array = _as_array(game_state.call("_daily_roulette_reward_rows"))
	var reward_list: Array = _as_array(game_state.call("_daily_roulette_reward_amounts"))
	_expect(rows.size() == DAILY_ROULETTE_EXPECTED_WIN_COUNT, "Daily roulette reward table did not expose seven rewards.")
	_expect(reward_list.size() == DAILY_ROULETTE_EXPECTED_WIN_COUNT, "Daily roulette reward amount list did not expose seven amounts.")
	for index in range(rows.size()):
		var clean_profile: Dictionary = game_state.call("_sanitize_player_profile", {})
		game_state.player_profile = clean_profile
		var snapshot: Dictionary = game_state.call("get_daily_roulette_snapshot")
		var reset_stamp := str(snapshot.get("daily_reset_stamp", ""))
		var reward_grant := _as_dictionary(rows[index])
		var profile_key := str(reward_grant.get("profile_key", "")).strip_edges()
		var amount := _safe_int(reward_grant.get("amount", 0))
		_expect(profile_key != "", "Reward %d missed profile_key." % [index + 1])
		_expect(amount > 0, "Reward %d did not have a positive amount." % [index + 1])
		var before_count := _safe_int(game_state.player_profile.get(profile_key, 0))
		game_state.player_profile["daily_roulette_state"] = {
			"last_spin_reset_stamp": "",
			"pending_spin": {
				"reset_stamp": reset_stamp,
				"started_unix": 1,
				"reward_number": index + 1,
				"is_win": true,
				"reward_amount": amount,
				"reward_list": reward_list,
				"reward_grant": reward_grant,
			},
		}
		var complete: Dictionary = game_state.call("complete_daily_roulette_spin")
		_expect(_safe_bool(complete.get("ok", false)), "Reward %d (%s) did not complete." % [index + 1, profile_key])
		_expect(_safe_int(game_state.player_profile.get(profile_key, 0)) == before_count + amount, "Reward %d (%s) did not increment the profile balance." % [index + 1, profile_key])
		var after_count := _safe_int(game_state.player_profile.get(profile_key, 0))
		var duplicate: Dictionary = game_state.call("complete_daily_roulette_spin")
		_expect(_safe_bool(duplicate.get("already_claimed", false)), "Reward %d duplicate complete did not lock out." % [index + 1])
		_expect(_safe_int(game_state.player_profile.get(profile_key, 0)) == after_count, "Reward %d duplicate complete granted again." % [index + 1])


func _check_loss_rows_consume_without_grant(game_state: Node) -> void:
	var reward_list: Array = _as_array(game_state.call("_daily_roulette_reward_amounts"))
	for reward_number in range(DAILY_ROULETTE_EXPECTED_WIN_COUNT + 1, DAILY_ROULETTE_RESULT_COUNT + 1):
		var clean_profile: Dictionary = game_state.call("_sanitize_player_profile", {})
		game_state.player_profile = clean_profile
		var snapshot: Dictionary = game_state.call("get_daily_roulette_snapshot")
		var reset_stamp := str(snapshot.get("daily_reset_stamp", ""))
		var before_profile := _profile_counter_snapshot(game_state)
		game_state.player_profile["daily_roulette_state"] = {
			"last_spin_reset_stamp": "",
			"pending_spin": {
				"reset_stamp": reset_stamp,
				"started_unix": 1,
				"reward_number": reward_number,
				"is_win": false,
				"reward_amount": 0,
				"reward_list": reward_list,
				"reward_grant": {},
			},
		}
		var complete: Dictionary = game_state.call("complete_daily_roulette_spin")
		_expect(_safe_bool(complete.get("ok", false)), "Loss outcome %d did not complete successfully." % reward_number)
		_expect(not _safe_bool(complete.get("is_win", true)), "Loss outcome %d returned is_win true." % reward_number)
		_expect(_as_array(complete.get("grants", [])).is_empty(), "Loss outcome %d returned grants." % reward_number)
		_expect(_profile_counter_snapshot(game_state) == before_profile, "Loss outcome %d changed a reward counter." % reward_number)
		var state: Dictionary = _as_dictionary(game_state.player_profile.get("daily_roulette_state", {}))
		_expect(_as_dictionary(state.get("pending_spin", {})).is_empty(), "Loss outcome %d did not clear pending_spin." % reward_number)
		_expect(str(state.get("last_spin_reset_stamp", "")) == reset_stamp, "Loss outcome %d did not consume the daily spin." % reward_number)
		var duplicate: Dictionary = game_state.call("complete_daily_roulette_spin")
		_expect(_safe_bool(duplicate.get("already_claimed", false)), "Loss outcome %d duplicate complete did not lock out." % reward_number)


func _check_reset_reenables_spin(game_state: Node) -> void:
	var clean_profile: Dictionary = game_state.call("_sanitize_player_profile", {})
	game_state.player_profile = clean_profile
	var snapshot: Dictionary = game_state.call("get_daily_roulette_snapshot")
	var reset_stamp := str(snapshot.get("daily_reset_stamp", ""))
	game_state.player_profile["daily_roulette_state"] = {
		"last_spin_reset_stamp": reset_stamp,
		"pending_spin": {},
	}
	snapshot = game_state.call("get_daily_roulette_snapshot")
	_expect(_safe_bool(snapshot.get("claimed", false)), "Current reset stamp did not mark Daily Roulette as claimed.")
	game_state.player_profile["daily_roulette_state"] = {
		"last_spin_reset_stamp": "1900-01-01",
		"pending_spin": {},
	}
	game_state.call("refresh_time_gated_profile_state", false, false)
	snapshot = game_state.call("get_daily_roulette_snapshot")
	_expect(_safe_bool(snapshot.get("can_spin", false)), "Old Daily Roulette stamp did not re-enable spin availability.")
	_expect(not _safe_bool(snapshot.get("claimed", true)), "Old Daily Roulette stamp still looked claimed.")


func _finish() -> void:
	if _failures.is_empty():
		print("DAILY_ROULETTE_STATE_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("DAILY_ROULETTE_STATE_SMOKE_FAIL")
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


func _profile_counter_snapshot(game_state: Node) -> Dictionary:
	var profile: Dictionary = game_state.player_profile
	return {
		"gems": _safe_int(profile.get("gems", 0)),
		"gold": _safe_int(profile.get("gold", 0)),
		"daily_key": _safe_int(profile.get("daily_key", 0)),
		"battle_wine": _safe_int(profile.get("battle_wine", 0)),
		"hell_wine": _safe_int(profile.get("hell_wine", 0)),
		"random_box": _safe_int(profile.get("random_box", 0)),
		"attendance_tickets": _safe_int(profile.get("attendance_tickets", 0)),
	}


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
