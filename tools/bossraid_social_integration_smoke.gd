extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")
const TEST_DISABLE_SAVE_META := "codex_disable_persistence"
const TEST_ONLINE_SOCIAL_MOCK_META := "codex_mock_online_social"

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await _dispose_existing_game_state()
	var state := await _instantiate_game_state()

	state.call("reset_session_from_seed")
	await process_frame
	_test_social_helper_rows(state)
	await _test_online_refresh_preserves_bossraid_helpers(state)

	state.call("reset_session_from_seed")
	await process_frame
	_test_invalid_helper_blocks_without_fallback(state)

	state.call("reset_session_from_seed")
	await process_frame
	_test_missing_helper_key_blocks(state)

	state.call("reset_session_from_seed")
	await process_frame
	_test_bossraid_handoff_commit_and_claim(state)

	await _dispose_game_state_node(state)
	if _failures.is_empty():
		print("BOSSRAID_SOCIAL_INTEGRATION_SMOKE_OK")
		quit(0)
		return
	for failure: String in _failures:
		push_error(failure)
	print("BOSSRAID_SOCIAL_INTEGRATION_SMOKE_FAIL")
	quit(1)


func _test_social_helper_rows(state: Node) -> void:
	var helpers: Array = state.call("get_social_friend_helper_rows", "bossraid")
	_expect(helpers.size() >= 3, "BossRaid sees active Social friends as helper rows")
	var helper := _find_row(helpers, "friend_code", "FR-1003")
	_expect(not helper.is_empty(), "Social friend FR-1003 appears as a BossRaid helper")
	_expect(str(helper.get("source", "")) == "local_social_sim", "BossRaid helper row keeps its Social source metadata")
	_expect(str(helper.get("helper_id", "")).begins_with("social:FR-1003:"), "BossRaid helper row has stable local helper id")
	_expect(_safe_int(helper.get("helper_card_id", 0), 0) > 0, "BossRaid helper row preserves helper_card_id for card-face portrait")
	_expect(_safe_int(helper.get("leaderCard", 0), 0) == _safe_int(helper.get("helper_card_id", 0), 0), "BossRaid helper row mirrors helper card into leaderCard")
	_expect(str(helper.get("image", "")).begins_with("leaderCard:"), "BossRaid helper row exposes leaderCard image token")
	_expect(not _safe_bool(helper.get("helper_stale", false)), "BossRaid fixture helper row is not stale")


func _test_online_refresh_preserves_bossraid_helpers(state: Node) -> void:
	var before_helpers: Array = state.call("get_social_friend_helper_rows", "bossraid")
	state.set_meta(TEST_ONLINE_SOCIAL_MOCK_META, true)
	var enable_result: Dictionary = state.call("enable_social_online")
	_expect(_safe_bool(enable_result.get("ok", false)), "Mock online social can be enabled during BossRaid smoke")
	await _settle_online_snapshot(state)
	var refresh_result: Dictionary = state.call("refresh_social_online_friends", true)
	_expect(_safe_bool(refresh_result.get("ok", false)), "Mock online refresh succeeds during BossRaid smoke")
	await _settle_online_snapshot(state)
	var after_helpers: Array = state.call("get_social_friend_helper_rows", "bossraid")
	_expect(after_helpers.size() == before_helpers.size(), "Online refresh does not change BossRaid helper row count")
	_expect(_find_row(after_helpers, "friend_code", "SS-MOCK02").is_empty(), "Online-only friends are not BossRaid helpers")
	_expect(JSON.stringify(after_helpers) == JSON.stringify(before_helpers), "Online refresh leaves local BossRaid helper rows unchanged")
	state.call("disable_social_online", true)
	state.remove_meta(TEST_ONLINE_SOCIAL_MOCK_META)


func _test_invalid_helper_blocks_without_fallback(state: Node) -> void:
	var before := _safe_int(state.call("get_bossraid_snapshot").get("attempts_remaining", 0), 0)
	var result: Dictionary = state.call("start_bossraid_attack", "FR-MISSING")
	var after := _safe_int(state.call("get_bossraid_snapshot").get("attempts_remaining", 0), 0)
	_expect(_safe_bool(result.get("ok", false)), "Invalid Social helper can start BossRaid as a solo attempt")
	_expect(after == maxi(before - 1, 0), "Invalid Social helper consumes one solo BossRaid attempt")
	_expect(result.has("battle_config"), "Invalid Social helper produces a solo BossRaid battle config")
	var meta := _as_dictionary(_as_dictionary(result.get("battle_config", result)).get("worldboss_raid", {}))
	_expect(str(meta.get("friend_code", "")) == "SOLO", "Invalid helper handoff is explicitly marked SOLO")
	_expect(str(meta.get("helper_id", "")) == "solo", "Invalid helper handoff uses solo helper id")
	var snapshot: Dictionary = state.call("get_bossraid_snapshot")
	_expect(str(snapshot.get("selected_friend_code", "")) == "SOLO", "Invalid helper selection does not silently fall back to first Social friend")


func _test_missing_helper_key_blocks(state: Node) -> void:
	_clear_social_helper_slot(state, "FR-1001")
	var before := _safe_int(state.call("get_bossraid_snapshot").get("attempts_remaining", 0), 0)
	var result: Dictionary = state.call("start_bossraid_attack", "FR-1001")
	var after := _safe_int(state.call("get_bossraid_snapshot").get("attempts_remaining", 0), 0)
	_expect(_safe_bool(result.get("ok", false)), "Social friend with no helper key can start BossRaid as a solo attempt")
	_expect(after == maxi(before - 1, 0), "Missing helper key consumes one solo BossRaid attempt")
	var meta := _as_dictionary(_as_dictionary(result.get("battle_config", result)).get("worldboss_raid", {}))
	_expect(str(meta.get("friend_code", "")) == "SOLO", "Missing helper key handoff is explicitly marked SOLO")


func _test_bossraid_handoff_commit_and_claim(state: Node) -> void:
	var helpers: Array = state.call("get_social_friend_helper_rows", "bossraid")
	var helper := _find_row(helpers, "friend_code", "FR-1003")
	var helper_id := str(helper.get("helper_id", ""))
	_expect(helper_id != "", "Valid BossRaid helper id is present before start")
	state.call("set_bossraid_selected_friend", "FR-1003")
	var start_result: Dictionary = state.call("start_bossraid_attack", "FR-1003")
	_expect(_safe_bool(start_result.get("ok", false)), "Valid Social helper starts BossRaid")
	var battle_config := _as_dictionary(start_result.get("battle_config", start_result)).duplicate(true)
	var meta := _as_dictionary(battle_config.get("worldboss_raid", {}))
	_expect(str(meta.get("friend_code", "")) == "FR-1003", "BossRaid handoff preserves selected Social friend code")
	_expect(str(meta.get("helper_id", "")) == helper_id, "BossRaid handoff preserves selected Social helper id")
	_expect(_safe_int(_as_dictionary(meta.get("selected_friend", {})).get("helper_card_id", 0), 0) == _safe_int(helper.get("helper_card_id", 0), 0), "BossRaid handoff carries helper_card_id for battle portrait")
	_expect(str(_as_dictionary(meta.get("selected_friend", {})).get("source", "")) == "local_social_sim", "BossRaid handoff carries Social helper source")
	var before_friend_points := _safe_int(state.call("get_social_friends_snapshot").get("friend_point", 0), 0)
	var commit: Dictionary = state.call("commit_bossraid_result", battle_config, {
		"attempt_id": str(meta.get("attempt_id", "")),
		"victory": true,
		"result_reason": "win",
		"friend_code": "FR-1003",
		"helper_id": helper_id,
		"total_damage": 18400,
		"hp_before": 92300,
		"hp_after": 73900,
		"rank_before": 3,
		"rank_after": 2,
		"rank_delta": 1,
		"helper_summary": {"helper_attack_count": 1, "pending_friend_points": 20},
	})
	_expect(_safe_bool(commit.get("committed", false)), "BossRaid Social helper result commits")
	var participation_key := str(commit.get("participation_key", ""))
	_expect(participation_key == "bossraid:FR-1003:%s" % helper_id, "BossRaid commit uses friend/helper keyed participation")
	var claim: Dictionary = state.call("claim_bossraid_reward", "FR-1003", helper_id)
	_expect(_safe_bool(claim.get("claimed", false)), "BossRaid Social helper reward claim succeeds")
	_expect(_grant_rows_include_profile_key(claim.get("grants", []), "friend_point"), "BossRaid claim grants friend points through reward helpers")
	var after_claim_friend_points := _safe_int(state.call("get_social_friends_snapshot").get("friend_point", 0), 0)
	_expect(after_claim_friend_points > before_friend_points, "BossRaid claim updates Social friend point balance")
	var social_after_claim: Dictionary = state.call("get_social_friends_snapshot")
	_expect(_has_board_event(social_after_claim, "bossraid_reward:%s" % participation_key), "BossRaid reward claim generates a Social board activity row")
	var duplicate: Dictionary = state.call("claim_bossraid_reward", "FR-1003", helper_id)
	_expect(_safe_bool(duplicate.get("duplicate", false)) or _safe_bool(duplicate.get("already_claimed", false)), "Duplicate BossRaid claim is blocked by ledger")
	_expect(_safe_int(state.call("get_social_friends_snapshot").get("friend_point", 0), 0) == after_claim_friend_points, "Duplicate BossRaid claim does not grant friend points twice")


func _clear_social_helper_slot(state: Node, friend_code: String) -> void:
	state.call("get_social_friends_snapshot")
	var profile := _as_dictionary(state.get("player_profile")).duplicate(true)
	var social := _as_dictionary(profile.get("social_friends_state", {})).duplicate(true)
	var friends: Array = social.get("friends", []) if social.get("friends", []) is Array else []
	for index in range(friends.size()):
		var row := _as_dictionary(friends[index]).duplicate(true)
		if str(row.get("frCode", "")) == friend_code:
			row["slot"] = []
			friends[index] = row
			break
	social["friends"] = friends
	profile["social_friends_state"] = social
	state.set("player_profile", profile)


func _grant_rows_include_profile_key(rows_value: Variant, profile_key: String) -> bool:
	if rows_value is not Array:
		return false
	for row_value: Variant in rows_value:
		var row := _as_dictionary(row_value)
		if str(row.get("grant_kind", "")) == "profile_counter" and str(row.get("profile_key", "")) == profile_key:
			return true
	return false


func _instantiate_game_state() -> Node:
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta(TEST_DISABLE_SAVE_META, true)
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
	if node != null and is_instance_valid(node):
		node.queue_free()
		await process_frame
		await process_frame


func _settle_online_snapshot(state: Node) -> Dictionary:
	var snapshot: Dictionary = {}
	for _index in range(12):
		await process_frame
		snapshot = state.call("get_social_online_snapshot")
		if not _safe_bool(snapshot.get("loading", false)):
			return snapshot
	return snapshot


func _find_row(rows_value: Variant, key: String, value: Variant) -> Dictionary:
	if rows_value is not Array:
		return {}
	var target := str(value)
	for row_value: Variant in rows_value:
		var row := _as_dictionary(row_value)
		if str(row.get(key, "")) == target:
			return row
	return {}


func _has_board_event(snapshot: Dictionary, event_key: String) -> bool:
	var rows: Array = snapshot.get("board_messages", []) if snapshot.get("board_messages", []) is Array else []
	return not _find_row(rows, "event_key", event_key).is_empty()


func _as_dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


func _safe_int(value: Variant, fallback := 0) -> int:
	if value is int:
		return value
	if value is float:
		return int(value)
	if value is bool:
		return 1 if value else 0
	var text := str(value)
	return text.to_int() if text.is_valid_int() else fallback


func _safe_bool(value: Variant) -> bool:
	if value is bool:
		return value
	if value is int or value is float:
		return value != 0
	var lowered := str(value).strip_edges().to_lower()
	return not (lowered == "" or lowered == "0" or lowered == "false" or lowered == "no")


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("[OK] ", message)
	else:
		push_error("[FAIL] %s" % message)
		_failures.append(message)
