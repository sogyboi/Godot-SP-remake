extends SceneTree

const MONTH_CARD_IDS := {
	1: 584,
	2: 560,
	3: 410,
	4: 715,
	5: 460,
	6: 530,
	7: 516,
	8: 400,
	9: 643,
	10: 564,
	11: 453,
	12: 703,
}
const MONTH_NAMES := {
	1: "January",
	2: "February",
	3: "March",
	4: "April",
	5: "May",
	6: "June",
	7: "July",
	8: "August",
	9: "September",
	10: "October",
	11: "November",
	12: "December",
}
const MONTH_SLUGS := {
	1: "january",
	2: "february",
	3: "march",
	4: "april",
	5: "may",
	6: "june",
	7: "july",
	8: "august",
	9: "september",
	10: "october",
	11: "november",
	12: "december",
}
const EXPECTED_REWARD_TEXTS := {
	1: "Gold x2000",
	2: "Gold x3000",
	3: "Gold x2000",
	4: "Gold x3000",
	5: "Wine x1",
	6: "Gold x2000",
	7: "Gold x3000",
	8: "Gold x5000",
	9: "Random Box x1",
}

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
	game_state.player_profile = game_state.call("_sanitize_player_profile", {})
	game_state.owned_cards = []

	_check_all_month_configs(game_state)
	_reset_for_month(game_state, 5, 2026)
	_check_claim_and_same_day_block(game_state)
	_check_missed_reset_keeps_progress(game_state)
	_check_day_ten_grants_month_card(game_state, 5)
	_check_next_cycle_returns_to_day_one(game_state)
	_check_new_year_same_month_resets_cycle(game_state)

	_finish()


func _check_all_month_configs(game_state: Node) -> void:
	for month in range(1, 13):
		_reset_for_month(game_state, month, 2026)
		var snapshot: Dictionary = game_state.call("get_attendance_calendar_snapshot")
		var month_name := str(MONTH_NAMES[month])
		var expected_event_id := "daily_%s_10_day" % str(MONTH_SLUGS[month])
		_expect(str(snapshot.get("event_id", "")) == expected_event_id, "%s snapshot used the wrong attendance event." % month_name)
		_expect(_safe_int(snapshot.get("month_index", 0), 0) == month, "%s snapshot exposed the wrong month_index." % month_name)
		_expect(str(snapshot.get("month_name", "")) == month_name, "%s snapshot exposed the wrong month_name." % month_name)
		_expect(str(snapshot.get("cycle_key", "")) == "2026-%02d" % month, "%s snapshot exposed the wrong cycle_key." % month_name)
		_expect(_safe_int(snapshot.get("featured_card_id", 0), 0) == _safe_int(MONTH_CARD_IDS[month], 0), "%s featured card did not match config." % month_name)
		_expect(_safe_int(snapshot.get("total_days", 0), 0) == 10, "%s snapshot was not a 10-day calendar." % month_name)
		_expect(_safe_int(snapshot.get("current_claim_day", 0), 0) == 1, "%s snapshot did not start on Day 1." % month_name)
		_expect(_safe_bool(snapshot.get("can_claim", false)), "%s fresh snapshot was not claimable." % month_name)
		_check_day_contract(snapshot, month)


func _check_day_contract(snapshot: Dictionary, month: int) -> void:
	var days := _as_array(snapshot.get("days", []))
	_expect(days.size() == 10, "%s snapshot did not expose 10 reward days." % str(MONTH_NAMES[month]))
	for day in range(1, 10):
		var entry := _day_entry(days, day)
		_expect(str(entry.get("reward_text", "")) == str(EXPECTED_REWARD_TEXTS[day]), "Month %d Day %d reward_text was wrong." % [month, day])
		_expect(_safe_int(entry.get("catalog_id", 0), 0) == 0, "Month %d Day %d incorrectly exposed a card catalog_id." % [month, day])
	var day_ten := _day_entry(days, 10)
	var expected_card := _safe_int(MONTH_CARD_IDS[month], 0)
	_expect(_safe_int(day_ten.get("catalog_id", 0), 0) == expected_card, "Month %d Day 10 card id was wrong." % month)
	_expect(str(day_ten.get("reward_text", "")).ends_with(" x1"), "Month %d Day 10 reward_text did not show x1." % month)
	var featured_card := _as_dictionary(snapshot.get("featured_card", {}))
	_expect(_safe_int(featured_card.get("catalog_id", featured_card.get("id", 0)), 0) == expected_card, "Month %d featured_card payload did not match config." % month)
	var day_ten_card := _as_dictionary(day_ten.get("card", {}))
	_expect(_safe_int(day_ten_card.get("catalog_id", day_ten_card.get("id", 0)), 0) == expected_card, "Month %d Day 10 card payload did not match config." % month)


func _check_claim_and_same_day_block(game_state: Node) -> void:
	var snapshot: Dictionary = game_state.call("get_attendance_calendar_snapshot")
	_expect(str(snapshot.get("event_id", "")) == "daily_may_10_day", "May setup did not select the May event.")
	var gold_before := _safe_int(game_state.player_profile.get("gold", 0), 0)
	var result: Dictionary = game_state.call("claim_attendance_calendar_reward")
	_expect(_safe_bool(result.get("ok", false)), "First Day 1 claim did not succeed.")
	_expect(_safe_int(result.get("claimed_day", 0), 0) == 1, "First claim did not report Day 1.")
	_expect(_safe_int(game_state.player_profile.get("gold", 0), 0) == gold_before + 2000, "Day 1 did not grant 2000 gold.")
	var after_snapshot: Dictionary = game_state.call("get_attendance_calendar_snapshot")
	_expect(not _safe_bool(after_snapshot.get("can_claim", true)), "Same-day snapshot stayed claimable after claim.")
	_expect(_as_array(after_snapshot.get("cycle_claimed_days", [])).has(1), "Day 1 was not marked claimed.")
	_expect(str(after_snapshot.get("cycle_key", "")) == "2026-05", "Claimed May snapshot lost the cycle_key.")
	var duplicate: Dictionary = game_state.call("claim_attendance_calendar_reward")
	_expect(not _safe_bool(duplicate.get("ok", true)), "Same-day duplicate claim succeeded.")
	_expect(_safe_bool(duplicate.get("already_claimed", false)), "Same-day duplicate claim did not report already_claimed.")


func _check_missed_reset_keeps_progress(game_state: Node) -> void:
	_prepare_next_claimable_day(game_state, 5, 2026, 1, [1])
	var snapshot: Dictionary = game_state.call("get_attendance_calendar_snapshot")
	_expect(_safe_bool(snapshot.get("can_claim", false)), "Next reset did not make attendance claimable.")
	_expect(_safe_int(snapshot.get("current_claim_day", 0), 0) == 2, "Missed reset did not preserve progress to Day 2.")
	_expect(_as_array(snapshot.get("cycle_claimed_days", [])).has(1), "Missed reset cleared the claimed Day 1 marker.")


func _check_day_ten_grants_month_card(game_state: Node, month: int) -> void:
	_prepare_next_claimable_day(game_state, month, 2026, 9, [1, 2, 3, 4, 5, 6, 7, 8, 9])
	var expected_card := _safe_int(MONTH_CARD_IDS[month], 0)
	var before_count := _owned_catalog_count(game_state, expected_card)
	var day_ten: Dictionary = game_state.call("claim_attendance_calendar_reward")
	_expect(_safe_bool(day_ten.get("ok", false)), "Day 10 claim did not succeed.")
	_expect(_safe_int(day_ten.get("claimed_day", 0), 0) == 10, "Day 10 claim reported the wrong day.")
	_expect(_owned_catalog_count(game_state, expected_card) == before_count + 1, "Day 10 did not grant the configured monthly card.")
	var same_day: Dictionary = game_state.call("get_attendance_calendar_snapshot")
	_expect(_safe_int(same_day.get("current_claim_day", 0), 0) == 10, "Completed cycle did not keep Day 10 visible for the claim day.")
	_expect(_as_array(same_day.get("cycle_claimed_days", [])).size() == 10, "Completed cycle did not keep all ten claimed markers visible.")


func _check_next_cycle_returns_to_day_one(game_state: Node) -> void:
	var state := _as_dictionary(game_state.player_profile.get("attendance_state", {})).duplicate(true)
	state["current_day"] = 0
	state["cycle_claimed_days"] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
	state["last_claimed_day"] = 10
	state["last_claim_reset_stamp"] = "old-reset"
	game_state.player_profile["attendance_state"] = state
	game_state.player_profile["shop_free_claimed"] = false
	game_state.player_profile["shop_free_claim_reset_stamp"] = "old-reset"
	var snapshot: Dictionary = game_state.call("get_attendance_calendar_snapshot")
	_expect(_safe_bool(snapshot.get("can_claim", false)), "Next cycle Day 1 was not claimable.")
	_expect(_safe_int(snapshot.get("current_claim_day", 0), 0) == 1, "Next cycle did not return to Day 1.")
	_expect(_as_array(snapshot.get("cycle_claimed_days", [])).is_empty(), "Next cycle did not clear completed claimed markers.")


func _check_new_year_same_month_resets_cycle(game_state: Node) -> void:
	_prepare_next_claimable_day(game_state, 5, 2026, 4, [1, 2, 3, 4])
	game_state.set_meta("attendance_year_override", 2027)
	var snapshot: Dictionary = game_state.call("get_attendance_calendar_snapshot")
	_expect(str(snapshot.get("cycle_key", "")) == "2027-05", "New year same month did not produce a new cycle_key.")
	_expect(_safe_int(snapshot.get("current_claim_day", 0), 0) == 1, "New year same month did not reset to Day 1.")
	_expect(_as_array(snapshot.get("cycle_claimed_days", [])).is_empty(), "New year same month did not clear claimed markers.")
	_expect(_safe_int(snapshot.get("featured_card_id", 0), 0) == 460, "New year same month changed the configured May card.")


func _reset_for_month(game_state: Node, month: int, year: int) -> void:
	game_state.set_meta("attendance_month_override", month)
	game_state.set_meta("attendance_year_override", year)
	game_state.player_profile = game_state.call("_sanitize_player_profile", {})
	game_state.owned_cards = []
	game_state.player_profile["attendance_state"] = {}
	game_state.player_profile["shop_free_claimed"] = false
	game_state.player_profile["shop_free_claim_reset_stamp"] = ""


func _prepare_next_claimable_day(game_state: Node, month: int, year: int, current_day_index: int, claimed_days: Array) -> void:
	game_state.set_meta("attendance_month_override", month)
	game_state.set_meta("attendance_year_override", year)
	game_state.player_profile["attendance_state"] = {
		"event_id": "daily_%s_10_day" % str(MONTH_SLUGS[month]),
		"cycle_key": "%04d-%02d" % [year, month],
		"last_claim_reset_stamp": "old-reset",
		"current_day": current_day_index,
		"cycle_claimed_days": claimed_days.duplicate(true),
		"last_claimed_day": current_day_index,
		"total_claims": _safe_int(_as_dictionary(game_state.player_profile.get("attendance_state", {})).get("total_claims", 0), 0),
	}
	game_state.player_profile["shop_free_claimed"] = false
	game_state.player_profile["shop_free_claim_reset_stamp"] = "old-reset"


func _day_entry(days: Array, target_day: int) -> Dictionary:
	for day_variant: Variant in days:
		var entry := _as_dictionary(day_variant)
		if _safe_int(entry.get("day", 0), 0) == target_day:
			return entry
	return {}


func _owned_catalog_count(game_state: Node, catalog_id: int) -> int:
	var count := 0
	var cards: Array = game_state.get("owned_cards")
	for card_variant: Variant in cards:
		var card := _as_dictionary(card_variant)
		if _safe_int(card.get("catalog_id", card.get("id", 0)), 0) == catalog_id:
			count += 1
	return count


func _as_dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


func _as_array(value: Variant) -> Array:
	return value if value is Array else []


func _safe_bool(value: Variant) -> bool:
	match typeof(value):
		TYPE_BOOL:
			return value
		TYPE_NIL:
			return false
		TYPE_INT, TYPE_FLOAT:
			return value != 0
		TYPE_STRING, TYPE_STRING_NAME:
			var lowered := str(value).strip_edges().to_lower()
			return not (lowered == "" or lowered == "0" or lowered == "false" or lowered == "no" or lowered == "off" or lowered == "null")
		_:
			return value != null


func _safe_int(value: Variant, fallback: int = 0) -> int:
	match typeof(value):
		TYPE_INT:
			return value
		TYPE_FLOAT:
			return floori(value) if value >= 0.0 else ceili(value)
		TYPE_BOOL:
			return 1 if value else 0
		TYPE_STRING, TYPE_STRING_NAME:
			var text := str(value).strip_edges()
			return text.to_int() if text != "" else fallback
	return fallback


func _expect(condition: bool, message: String) -> void:
	if not condition and not _failures.has(message):
		_failures.append(message)


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)


func _finish() -> void:
	if _failures.is_empty():
		print("ATTENDANCE_CALENDAR_STATE_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("ATTENDANCE_CALENDAR_STATE_SMOKE_FAIL")
	quit(1)
