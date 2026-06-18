extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")
const TEST_DISABLE_SAVE_META := "codex_disable_persistence"
const TEST_ONLINE_SOCIAL_MOCK_META := "codex_mock_online_social"
const TEST_ALLOW_ONLINE_PERSISTENCE_META := "codex_allow_online_persistence"
const ONLINE_SOCIAL_AUTH_PATH := "user://online_social_auth.json"
const ONLINE_SOCIAL_AUTH_BACKUP_PATH := "user://online_social_auth.backup.json"
const ONLINE_SOCIAL_CACHE_PATH := "user://online_social_cache.json"

var _failures: Array[String] = []
var _social_signal_count := 0
var _online_signal_count := 0
var _online_file_backups: Dictionary = {}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_capture_online_files()
	_remove_online_files()
	await _dispose_existing_game_state()
	var state := await _instantiate_game_state()
	state.social_state_changed.connect(func() -> void: _social_signal_count += 1)
	state.social_online_state_changed.connect(func() -> void: _online_signal_count += 1)
	state.call("reset_session_from_seed")
	await process_frame
	_social_signal_count = 0
	_online_signal_count = 0

	_test_v5_to_v6_migration(state)
	_test_seed_snapshot(state)
	_test_heart_ledgers(state)
	_test_board_gift_claim(state)
	_test_invite_flow(state)
	_test_code_reward_claim(state)
	_test_remove_and_helper_rows(state)
	_test_social_daily_reset(state)
	await _test_online_social_opt_in(state)

	await _dispose_game_state_node(state)
	_restore_online_files()
	if _failures.is_empty():
		print("SOCIAL_FRIENDS_STATE_SMOKE_OK")
		quit(0)
		return
	for failure: String in _failures:
		push_error(failure)
	print("SOCIAL_FRIENDS_STATE_SMOKE_FAIL")
	quit(1)


func _test_v5_to_v6_migration(state: Node) -> void:
	var migrated: Dictionary = state.call("migrate_save_data", {
		"version": 5,
		"player_profile": {
			"username": "LegacySocial",
			"friend_code": "SP-LEGACY",
		},
		"owned_cards": [],
		"active_party": [],
		"quest_progress": {},
	})
	_expect(_safe_int(migrated.get("version", 0), 0) == _safe_int(state.SAVE_VERSION, 0), "legacy v5 save migrates to SAVE_VERSION 6")
	var profile := _as_dictionary(migrated.get("player_profile", {}))
	_expect(profile.has("friend_point"), "migration adds friend_point")
	_expect(profile.has("social_friends_state"), "migration adds social_friends_state")
	var social := _as_dictionary(profile.get("social_friends_state", {}))
	_expect(_find_row(social.get("friends", []), "frCode", "FR-1001").get("nick", "") == "Mina", "migration seeds fixture friend labels")


func _test_seed_snapshot(state: Node) -> void:
	var snapshot: Dictionary = state.call("get_social_friends_snapshot")
	_expect(_safe_int(snapshot.get("friend_count", 0), 0) == 3, "seed snapshot exposes three active fixture friends")
	_expect(_safe_int(snapshot.get("friend_point", 0), 0) == 125, "seed snapshot imports fixture friend points")
	_expect(_find_row(snapshot.get("friends", []), "frCode", "FR-1001").get("nick", "") == "Mina", "seed snapshot preserves Mina fixture label")
	_expect(_safe_int(snapshot.get("heart_available_count", 0), 0) == 3, "daily reset makes all fixture hearts available")


func _test_heart_ledgers(state: Node) -> void:
	var before := _safe_int(state.call("get_social_friends_snapshot").get("friend_point", 0), 0)
	var signal_before := _social_signal_count
	var result: Dictionary = state.call("send_social_friend_heart", "FR-1001")
	_expect(_safe_bool(result.get("ok", false)), "single heart succeeds")
	var heart_snapshot: Dictionary = state.call("get_social_friends_snapshot")
	var after := _safe_int(heart_snapshot.get("friend_point", 0), 0)
	_expect(after == before + 1, "single heart grants one friend point")
	_expect(_has_board_event(heart_snapshot, "heart_sent:%s:FR-1001" % str(heart_snapshot.get("daily_reset_stamp", ""))), "single heart generates a board activity row")
	_expect(_social_signal_count == signal_before + 1, "single heart emits social_state_changed once")
	result = state.call("send_social_friend_heart", "FR-1001")
	_expect(not _safe_bool(result.get("ok", true)) and _safe_bool(result.get("duplicate", false)), "duplicate single heart is blocked")
	_expect(_safe_int(state.call("get_social_friends_snapshot").get("friend_point", 0), 0) == after, "duplicate single heart does not grant again")
	_expect(_social_signal_count == signal_before + 1, "duplicate single heart does not emit")
	result = state.call("send_all_social_friend_hearts")
	_expect(_safe_bool(result.get("ok", false)), "send-all hearts succeeds for remaining rows")
	var all_snapshot: Dictionary = state.call("get_social_friends_snapshot")
	_expect(_safe_int(all_snapshot.get("friend_point", 0), 0) == after + 2, "send-all grants only unsent hearts")
	_expect(_has_board_event(all_snapshot, "heart_sent_all:%s" % str(all_snapshot.get("daily_reset_stamp", ""))), "send-all hearts generates one aggregate board row")


func _test_board_gift_claim(state: Node) -> void:
	var before := _safe_int(state.call("get_social_friends_snapshot").get("friend_point", 0), 0)
	var result: Dictionary = state.call("claim_social_gift", 1001)
	_expect(_safe_bool(result.get("ok", false)), "claiming heart board gift succeeds")
	var snapshot: Dictionary = state.call("get_social_friends_snapshot")
	_expect(_safe_int(snapshot.get("friend_point", 0), 0) == before + 1, "heart board gift grants one friend point")
	_expect(_safe_bool(_find_row(snapshot.get("board_messages", []), "msgId", "1001").get("read", false)), "claiming gift marks original board row read")
	_expect(_has_board_event(snapshot, "gift_claim:1001"), "claiming gift generates a board activity row")
	result = state.call("claim_social_gift", 1001)
	_expect(not _safe_bool(result.get("ok", true)) and _safe_bool(result.get("duplicate", false)), "duplicate gift claim is blocked")


func _test_invite_flow(state: Node) -> void:
	var before_count := _safe_int(state.call("get_social_friends_snapshot").get("friend_count", 0), 0)
	var result: Dictionary = state.call("accept_social_friend_request", "FR-2001")
	_expect(_safe_bool(result.get("ok", false)), "accepting incoming friend request succeeds")
	var snapshot: Dictionary = state.call("get_social_friends_snapshot")
	_expect(_safe_int(snapshot.get("friend_count", 0), 0) == before_count + 1, "accepted request adds active friend")
	_expect(not _find_row(snapshot.get("incoming_requests", []), "frCode", "FR-2001").has("frCode"), "accepted request is removed from incoming list")
	_expect(_has_board_event(snapshot, "invite_accept:FR-2001"), "accepting invite generates a board activity row")
	result = state.call("deny_social_friend_request", "FR-2002")
	_expect(_safe_bool(result.get("ok", false)), "denying incoming friend request succeeds")
	result = state.call("invite_social_friend", "FR-3001")
	_expect(_safe_bool(result.get("ok", false)), "sending friend invite succeeds")
	snapshot = state.call("get_social_friends_snapshot")
	_expect(str(_find_row(snapshot.get("invite_candidates", []), "frCode", "FR-3001").get("status", "")) == "sent", "sent invite marks candidate")
	_expect(_has_board_event(snapshot, "invite_sent:FR-3001"), "sending invite generates a board activity row")
	result = state.call("invite_social_friend", "FR-3001")
	_expect(not _safe_bool(result.get("ok", true)) and _safe_bool(result.get("duplicate", false)), "duplicate invite is blocked")


func _test_code_reward_claim(state: Node) -> void:
	var result: Dictionary = state.call("claim_social_code_reward", 2)
	_expect(_safe_bool(result.get("ok", false)), "claimable code reward succeeds")
	var snapshot: Dictionary = state.call("get_social_friends_snapshot")
	_expect(_safe_bool(_find_row(snapshot.get("code_rewards", []), "rewardId", "2").get("received", false)), "code reward is marked received")
	_expect(_has_board_event(snapshot, "code_reward:2"), "code reward claim generates a board activity row")
	result = state.call("claim_social_code_reward", 2)
	_expect(not _safe_bool(result.get("ok", true)) and _safe_bool(result.get("duplicate", false)), "duplicate code reward claim is blocked")


func _test_remove_and_helper_rows(state: Node) -> void:
	var result: Dictionary = state.call("remove_social_friend", "FR-1002")
	_expect(_safe_bool(result.get("ok", false)), "removing friend succeeds")
	var snapshot: Dictionary = state.call("get_social_friends_snapshot")
	_expect(str(_find_row(snapshot.get("friends", []), "frCode", "FR-1002").get("status", "")) == "removed", "removed friend row is retained as removed")
	var helpers: Array = state.call("get_social_friend_helper_rows", "bossraid")
	_expect(not helpers.is_empty(), "BossRaid helper rows are available")
	_expect(str(_as_dictionary(helpers[0]).get("context", "")) == "bossraid", "helper rows preserve requested context")
	_expect(_find_row(helpers, "friend_code", "FR-1002").is_empty(), "removed friend is excluded from helper rows")


func _test_social_daily_reset(state: Node) -> void:
	var profile := _as_dictionary(state.get("player_profile")).duplicate(true)
	var social := _as_dictionary(profile.get("social_friends_state", {})).duplicate(true)
	social["daily_reset_stamp"] = "1999-01-01"
	var friends: Array = social.get("friends", []) if social.get("friends", []) is Array else []
	for index in range(friends.size()):
		var friend := _as_dictionary(friends[index]).duplicate(true)
		if str(friend.get("status", "active")) != "removed":
			friend["didUseLike"] = true
		friends[index] = friend
	social["friends"] = friends
	social["heart_sent_ledger"] = {"1999-01-01:FR-1001": true}
	profile["social_friends_state"] = social
	state.set("player_profile", profile)
	state.call("refresh_time_gated_profile_state", false, false)
	var snapshot: Dictionary = state.call("get_social_friends_snapshot")
	_expect(str(snapshot.get("daily_reset_stamp", "")) != "1999-01-01", "social daily reset stamp rolls forward")
	_expect(_safe_int(snapshot.get("heart_available_count", 0), 0) > 0, "social daily reset clears heart sent state")
	_expect(_has_board_event(snapshot, "daily_reset:%s" % str(snapshot.get("daily_reset_stamp", ""))), "social daily reset generates a board activity row")
	var first_candidate := str(_as_dictionary((snapshot.get("invite_candidates", []) as Array)[0] if snapshot.get("invite_candidates", []) is Array and not (snapshot.get("invite_candidates", []) as Array).is_empty() else {}).get("frCode", ""))
	var debug_result: Dictionary = state.call("debug_advance_social_day")
	_expect(_safe_bool(debug_result.get("ok", false)), "debug advance social day succeeds")
	var debug_snapshot: Dictionary = state.call("get_social_friends_snapshot")
	_expect(_safe_int(debug_snapshot.get("debug_day_offset", 0), 0) > 0, "debug advance day exposes a debug day offset")
	_expect(_safe_int(debug_snapshot.get("heart_available_count", 0), 0) > 0, "debug advance day refreshes hearts")
	var rotated_candidate := str(_as_dictionary((debug_snapshot.get("invite_candidates", []) as Array)[0] if debug_snapshot.get("invite_candidates", []) is Array and not (debug_snapshot.get("invite_candidates", []) as Array).is_empty() else {}).get("frCode", ""))
	_expect(first_candidate == "" or rotated_candidate == "" or first_candidate != rotated_candidate, "debug advance day rotates invite candidates")
	_expect(_has_board_event(debug_snapshot, "daily_reset:%s" % str(debug_snapshot.get("daily_reset_stamp", ""))), "debug advance day creates a new daily board row")


func _test_online_social_opt_in(state: Node) -> void:
	state.call("reset_session_from_seed")
	await process_frame
	_social_signal_count = 0
	_online_signal_count = 0
	_remove_user_file(ONLINE_SOCIAL_AUTH_PATH)
	_remove_user_file(ONLINE_SOCIAL_AUTH_BACKUP_PATH)
	_remove_user_file(ONLINE_SOCIAL_CACHE_PATH)
	state.call("disable_social_online", true)
	await process_frame
	_social_signal_count = 0
	_online_signal_count = 0
	var local_before: Dictionary = state.call("get_social_friends_snapshot")
	var disabled_snapshot: Dictionary = state.call("get_social_online_snapshot")
	_expect(not _safe_bool(disabled_snapshot.get("enabled", true)), "online social snapshot is disabled before consent")
	_expect(not _safe_bool(disabled_snapshot.get("configured", true)), "online social snapshot has no auth before consent")
	_expect(not _safe_bool(disabled_snapshot.get("needs_link", true)), "online social snapshot does not need link before metadata exists")
	_expect(not _safe_bool(disabled_snapshot.get("auto_refresh_enabled", true)), "existing/offline online social auto refresh defaults off")
	var disabled_result: Dictionary = state.call("invite_social_online_friend", "ON-FAIL")
	_expect(not _safe_bool(disabled_result.get("ok", true)), "online invite is blocked before opt-in")
	var local_after_disabled: Dictionary = state.call("get_social_friends_snapshot")
	_expect(JSON.stringify(local_after_disabled.get("friends", [])) == JSON.stringify(local_before.get("friends", [])), "failed online mutation does not change local friend rows")
	_expect(_safe_int(local_after_disabled.get("friend_point", 0), 0) == _safe_int(local_before.get("friend_point", 0), 0), "failed online mutation does not change local friend points")
	_expect(_social_signal_count == 0, "failed online mutation does not emit local social_state_changed")

	var imported_profile := _as_dictionary(state.get("player_profile")).duplicate(true)
	imported_profile["online_social_enabled"] = true
	imported_profile["online_social_friend_code"] = "SS-OLD999"
	imported_profile["online_social_last_status"] = "online"
	imported_profile["online_social_auto_refresh_enabled"] = false
	state.set("player_profile", imported_profile)
	state.set("_online_social_auth", {})
	state.set("_online_social_cache", {})
	var imported_snapshot: Dictionary = state.call("get_social_online_snapshot")
	_expect(_safe_bool(imported_snapshot.get("needs_link", false)), "imported online friend code without auth renders needs-link")
	_expect(str(imported_snapshot.get("online_friend_code", "")).strip_edges() == "SS-OLD999", "needs-link snapshot preserves known friend code")

	state.set_meta(TEST_ONLINE_SOCIAL_MOCK_META, true)
	var social_before_enable := _social_signal_count
	var online_before_enable := _online_signal_count
	var enable_result: Dictionary = state.call("create_new_social_online_profile")
	_expect(_safe_bool(enable_result.get("ok", false)), "create-new online profile queues registration after consent")
	var creating_snapshot: Dictionary = state.call("get_social_online_snapshot")
	_expect(_safe_bool(creating_snapshot.get("enabled", false)), "create-new online profile keeps Online enabled while registering")
	_expect(_safe_bool(creating_snapshot.get("loading", false)), "create-new online profile reports loading while waiting for auth")
	_expect(not _safe_bool(creating_snapshot.get("needs_link", true)), "create-new online profile does not show needs-link while waiting for first auth")
	_expect(str(creating_snapshot.get("online_friend_code", "")).strip_edges() == "", "create-new online profile clears stale known code before registering")
	var online_snapshot := await _settle_online_snapshot(state)
	_expect(_online_signal_count > online_before_enable, "online enable emits social_online_state_changed")
	_expect(_social_signal_count == social_before_enable, "online enable does not emit local social_state_changed")
	_expect(_safe_bool(online_snapshot.get("enabled", false)), "online snapshot is enabled after opt-in")
	_expect(_safe_bool(online_snapshot.get("configured", false)), "online snapshot is configured after mock registration")
	_expect(_safe_bool(online_snapshot.get("auto_refresh_enabled", false)), "new online opt-in defaults auto refresh on")
	_expect(str(online_snapshot.get("online_friend_code", "")).strip_edges() != "", "online registration stores an online friend code")
	_expect(_find_row(online_snapshot.get("friends", []), "frCode", "SS-SOGY01").is_empty(), "online registration does not add Sogy as an instant friend")
	_expect(_find_row(online_snapshot.get("incoming_requests", []), "frCode", "SS-SOGY01").is_empty(), "online registration hides Sogy until the delayed request is visible")
	_expect(not _safe_bool(online_snapshot.get("starter_friend_available", true)), "scheduled Sogy request hides the immediate add-Sogy action")
	_expect(_as_dictionary(online_snapshot.get("hearts_v2", {})).has("ready_count"), "online snapshot includes hearts v2 state")
	_expect(not _as_dictionary(online_snapshot.get("profile_cards", {})).has("SS-SOGY01"), "online snapshot does not cache Sogy as an accepted friend before acceptance")
	var delayed_cache := _as_dictionary(state.get("_online_social_cache")).duplicate(true)
	delayed_cache["starter_friend_request_visible_at_unix"] = int(Time.get_unix_time_from_system()) - 1
	state.set("_online_social_cache", delayed_cache)
	var delayed_refresh: Dictionary = state.call("refresh_social_online_friends", true)
	_expect(_safe_bool(delayed_refresh.get("ok", false)), "manual online refresh can check for delayed Sogy request")
	online_snapshot = await _settle_online_snapshot(state)
	_expect(not _find_row(online_snapshot.get("incoming_requests", []), "frCode", "SS-SOGY01").is_empty(), "delayed Sogy request appears after a refresh once visible")
	var activity_rows: Array = online_snapshot.get("activity_feed", []) if online_snapshot.get("activity_feed", []) is Array else []
	_expect(activity_rows.size() > 0, "online snapshot includes activity feed rows")
	var mailbox_snapshot: Dictionary = state.call("get_online_mailbox_snapshot")
	_expect(_safe_int(mailbox_snapshot.get("unread_count", 0), 0) > 0, "mailbox snapshot exposes unread online activity")
	state.call("mark_social_online_mailbox_read", "", true)
	mailbox_snapshot = state.call("get_online_mailbox_snapshot")
	_expect(_safe_int(mailbox_snapshot.get("unread_count", -1), -1) == 0, "mailbox read-all stores local read ids")
	_expect(FileAccess.file_exists(ONLINE_SOCIAL_AUTH_PATH), "online auth token is stored in separate local file")
	_expect(FileAccess.file_exists(ONLINE_SOCIAL_AUTH_BACKUP_PATH), "online auth token is mirrored for local recovery")
	_expect(FileAccess.file_exists(ONLINE_SOCIAL_CACHE_PATH), "online cache is stored in separate local file")
	_remove_user_file(ONLINE_SOCIAL_AUTH_PATH)
	state.set("_online_social_auth", {})
	state.set("_online_social_cache", {})
	online_snapshot = state.call("get_social_online_snapshot")
	_expect(_safe_bool(online_snapshot.get("configured", false)), "missing primary online auth file recovers from local mirror")
	_expect(not _safe_bool(online_snapshot.get("needs_link", true)), "auth mirror recovery avoids needs-link on restart")
	_expect(FileAccess.file_exists(ONLINE_SOCIAL_AUTH_PATH), "auth mirror restores the primary online auth file")
	var profile := _as_dictionary(state.get("player_profile"))
	_expect(_safe_bool(profile.get("online_social_enabled", false)), "profile stores online enabled metadata")
	_expect(_safe_bool(profile.get("online_social_auto_refresh_enabled", false)), "profile stores online auto-refresh metadata")
	_expect(_safe_int(profile.get("online_social_consent_version", 0), 0) > 0, "profile stores online consent version")
	_expect(_safe_int(profile.get("online_social_consent_at_unix", 0), 0) > 0, "profile stores online consent timestamp metadata")
	_expect(str(profile.get("online_social_friend_code", "")).strip_edges() == str(online_snapshot.get("online_friend_code", "")).strip_edges(), "profile stores online friend code metadata")
	_expect(_find_row(_as_dictionary(profile.get("social_friends_state", {})).get("friends", []), "frCode", "ON-9001").is_empty(), "online friend rows are not merged into local social_friends_state")
	var save_snapshot: Dictionary = state.call("get_save_state_snapshot")
	var save_text := JSON.stringify(save_snapshot)
	_expect(not save_text.contains("mock-token-for-local-smoke"), "save snapshot omits online auth token value")
	_expect(not save_text.contains("auth_token"), "save snapshot omits auth token keys")
	_expect(not save_text.contains("SS-MOCK02"), "save snapshot omits online friend graph cache")
	_expect(not save_text.contains("profile_cards"), "save snapshot omits online profile card cache")
	_expect(not save_text.contains("mailbox_read_ids"), "save snapshot omits online mailbox read state")
	_expect(not save_text.contains("heart_claim_history"), "save snapshot omits online heart claim history")
	_expect(not save_snapshot.has("online_social_cache"), "save snapshot has no top-level online cache")
	_expect(not _as_dictionary(save_snapshot.get("player_profile", {})).has("online_social_player_id"), "save snapshot omits backend player id")

	var auto_toggle_result: Dictionary = state.call("set_social_online_auto_refresh_enabled", false)
	_expect(_safe_bool(auto_toggle_result.get("ok", false)), "online auto refresh can be turned off")
	online_snapshot = state.call("get_social_online_snapshot")
	_expect(not _safe_bool(online_snapshot.get("auto_refresh_enabled", true)), "online auto refresh off is visible in snapshot")
	var auto_refresh_result: Dictionary = state.call("maybe_refresh_social_online_on_tab_open")
	_expect(_safe_bool(auto_refresh_result.get("ok", false)), "maybe-refresh is harmless while auto refresh is off")
	online_snapshot = state.call("get_social_online_snapshot")
	_expect(not _safe_bool(online_snapshot.get("loading", true)), "maybe-refresh off does not queue a request")
	state.call("set_social_online_auto_refresh_enabled", true)
	online_snapshot = state.call("get_social_online_snapshot")
	_expect(_safe_bool(online_snapshot.get("auto_refresh_enabled", false)), "online auto refresh can be turned back on")

	var transfer_result: Dictionary = state.call("create_social_online_transfer_code")
	_expect(_safe_bool(transfer_result.get("ok", false)), "mock transfer-code create succeeds")
	online_snapshot = await _settle_online_snapshot(state)
	_expect(str(online_snapshot.get("transfer_code", "")).begins_with("TR-"), "mock transfer-code create stores a transfer code in online cache")
	var link_result: Dictionary = state.call("link_social_online_transfer_code", str(online_snapshot.get("transfer_code", "")))
	_expect(_safe_bool(link_result.get("ok", false)), "mock transfer-code claim succeeds")
	online_snapshot = await _settle_online_snapshot(state)
	_expect(_safe_bool(online_snapshot.get("configured", false)), "mock transfer-code claim keeps online configured")
	_expect(not _safe_bool(online_snapshot.get("needs_link", true)), "mock transfer-code claim clears needs-link")

	var invite_result: Dictionary = state.call("invite_social_online_friend", "SS-INVITE")
	_expect(_safe_bool(invite_result.get("ok", false)), "mock online invite succeeds")
	online_snapshot = await _settle_online_snapshot(state)
	_expect(not _find_row(online_snapshot.get("outgoing_invites", []), "frCode", "SS-INVITE").is_empty(), "mock online invite appears as outgoing pending")
	var accept_result: Dictionary = state.call("accept_social_online_invite", "SS-REQUEST")
	_expect(_safe_bool(accept_result.get("ok", false)), "mock online accept succeeds")
	online_snapshot = await _settle_online_snapshot(state)
	_expect(str(online_snapshot.get("status_message", "")).contains("accepted"), "mock online accept updates online cache only")
	var deny_result: Dictionary = state.call("deny_social_online_invite", "SS-REQUEST")
	_expect(_safe_bool(deny_result.get("ok", false)), "mock online deny succeeds")
	online_snapshot = await _settle_online_snapshot(state)
	_expect(str(online_snapshot.get("status_message", "")).contains("denied"), "mock online deny updates online cache only")
	var heart_result: Dictionary = state.call("send_social_online_heart", "SS-MOCK02")
	_expect(_safe_bool(heart_result.get("ok", false)), "mock online heart succeeds")
	online_snapshot = await _settle_online_snapshot(state)
	_expect(_safe_bool(_find_row(online_snapshot.get("friends", []), "frCode", "SS-MOCK02").get("didUseLike", false)), "mock online heart marks only online row sent")
	var heart_all_result: Dictionary = state.call("send_all_social_online_hearts")
	_expect(_safe_bool(heart_all_result.get("ok", false)), "mock send-all online hearts succeeds")
	online_snapshot = await _settle_online_snapshot(state)
	_expect(_safe_int(online_snapshot.get("heart_available_count", -1), -1) == 0, "mock send-all online hearts updates online heart count")
	var local_points_before_claim := _safe_int(state.call("get_social_friends_snapshot").get("friend_point", 0), 0)
	var claim_result: Dictionary = state.call("claim_social_online_heart_gifts")
	_expect(_safe_bool(claim_result.get("ok", false)), "mock online heart gift claim succeeds")
	online_snapshot = await _settle_online_snapshot(state)
	_expect(str(online_snapshot.get("status_message", "")).contains("claimed"), "mock online claim updates online cache")
	_expect(_safe_int(state.call("get_social_friends_snapshot").get("friend_point", 0), 0) == local_points_before_claim + 1, "mock online heart claim grants local friend point")
	var remove_result: Dictionary = state.call("remove_social_online_friend", "SS-MOCK02")
	_expect(_safe_bool(remove_result.get("ok", false)), "mock online remove succeeds")
	online_snapshot = await _settle_online_snapshot(state)
	_expect(_find_row(online_snapshot.get("friends", []), "frCode", "SS-MOCK02").is_empty(), "mock online remove updates online cache")
	local_after_disabled = state.call("get_social_friends_snapshot")
	_expect(_find_row(local_after_disabled.get("friends", []), "frCode", "SS-MOCK02").is_empty(), "online-only friends never appear in local friend rows")
	var disable_result: Dictionary = state.call("disable_social_online", true)
	_expect(_safe_bool(disable_result.get("ok", false)), "disable online succeeds")
	online_snapshot = state.call("get_social_online_snapshot")
	_expect(not _safe_bool(online_snapshot.get("enabled", true)), "disable online clears enabled flag")
	_expect(not FileAccess.file_exists(ONLINE_SOCIAL_AUTH_PATH), "disable with clear_cache removes online auth file")
	_expect(not FileAccess.file_exists(ONLINE_SOCIAL_AUTH_BACKUP_PATH), "disable with clear_cache removes online auth mirror")
	_expect(not FileAccess.file_exists(ONLINE_SOCIAL_CACHE_PATH), "disable with clear_cache removes online cache file")
	enable_result = state.call("enable_social_online")
	_expect(_safe_bool(enable_result.get("ok", false)), "mock online enable succeeds before explicit delete test")
	online_snapshot = await _settle_online_snapshot(state)
	_expect(_safe_bool(online_snapshot.get("configured", false)), "mock online auth exists before explicit delete")
	var delete_result: Dictionary = state.call("delete_social_online_profile")
	_expect(_safe_bool(delete_result.get("ok", false)), "mock explicit online profile delete queues")
	online_snapshot = await _settle_online_snapshot(state)
	_expect(not _safe_bool(online_snapshot.get("enabled", true)), "explicit online profile delete disables online state locally")
	_expect(not FileAccess.file_exists(ONLINE_SOCIAL_AUTH_PATH), "explicit online profile delete removes online auth file")
	_expect(not FileAccess.file_exists(ONLINE_SOCIAL_AUTH_BACKUP_PATH), "explicit online profile delete removes online auth mirror")
	_expect(not FileAccess.file_exists(ONLINE_SOCIAL_CACHE_PATH), "explicit online profile delete removes online cache file")
	enable_result = state.call("enable_social_online")
	_expect(_safe_bool(enable_result.get("ok", false)), "mock online enable succeeds before reset-delete test")
	online_snapshot = await _settle_online_snapshot(state)
	_expect(_safe_bool(online_snapshot.get("configured", false)), "mock online auth exists before account reset")
	var local_reset_result: Dictionary = state.call("reset_session_from_seed")
	_expect(not _safe_bool(local_reset_result.get("ok", true)) and _safe_bool(local_reset_result.get("blocked", false)), "local account reset blocks when online auth exists")
	var reset_result: Dictionary = await state.call("reset_session_from_seed_and_delete_online")
	var reset_delete := _as_dictionary(reset_result.get("online_delete", {}))
	_expect(_safe_bool(reset_delete.get("attempted", false)), "account reset attempts online profile delete when auth exists")
	_expect(_safe_bool(reset_delete.get("ok", false)), "account reset reports mock online profile delete success")
	online_snapshot = state.call("get_social_online_snapshot")
	_expect(not _safe_bool(online_snapshot.get("enabled", true)), "account reset disables online state locally")
	_expect(not FileAccess.file_exists(ONLINE_SOCIAL_AUTH_PATH), "account reset removes online auth file")
	_expect(not FileAccess.file_exists(ONLINE_SOCIAL_AUTH_BACKUP_PATH), "account reset removes online auth mirror")
	_expect(not FileAccess.file_exists(ONLINE_SOCIAL_CACHE_PATH), "account reset removes online cache file")
	state.remove_meta(TEST_ONLINE_SOCIAL_MOCK_META)


func _instantiate_game_state() -> Node:
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta(TEST_DISABLE_SAVE_META, true)
	state.set_meta(TEST_ALLOW_ONLINE_PERSISTENCE_META, true)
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


func _remove_user_file(path: String) -> void:
	if path.strip_edges() == "":
		return
	var absolute_path := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(absolute_path)


func _capture_online_files() -> void:
	for path in [ONLINE_SOCIAL_AUTH_PATH, ONLINE_SOCIAL_AUTH_BACKUP_PATH, ONLINE_SOCIAL_CACHE_PATH]:
		_online_file_backups[path] = {
			"had": FileAccess.file_exists(path),
			"bytes": FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray(),
		}


func _remove_online_files() -> void:
	for path in [ONLINE_SOCIAL_AUTH_PATH, ONLINE_SOCIAL_AUTH_BACKUP_PATH, ONLINE_SOCIAL_CACHE_PATH]:
		_remove_user_file(path)


func _restore_online_files() -> void:
	for path_variant: Variant in _online_file_backups.keys():
		var path := str(path_variant)
		var backup := _as_dictionary(_online_file_backups.get(path, {}))
		if _safe_bool(backup.get("had", false)):
			var file := FileAccess.open(path, FileAccess.WRITE)
			if file != null:
				file.store_buffer(backup.get("bytes", PackedByteArray()))
		else:
			_remove_user_file(path)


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
