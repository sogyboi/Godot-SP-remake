extends SceneTree

const SocialFriendsScene := preload("res://scenes/SocialFriendsScene.tscn")
const TOUCH_SCROLL_DEADZONE := 14

class MockSocialGameState:
	extends Node

	signal social_state_changed
	signal social_online_state_changed

	var calls: Array[String] = []
	var debug_tools_enabled := true
	var snapshot := {
		"player": {
			"nick": "Mock Player",
			"friend_code": "MOCK-777",
			"friend_point": 7,
			"friend_count": 2,
			"max_friend": 50,
			"code_friend_count": 10,
		},
		"friends": [
			{
				"frCode": "FR-9001",
				"key": "FR-9001",
				"nick": "Live Mina",
				"level": 50,
				"didUseLike": false,
				"battleWin": 1,
				"battleLose": 0,
				"battleForce": 9001,
				"didHelpQuest": false,
				"loginTime": "now",
				"guildKey": "",
				"guildName": "",
				"leaderCard": 329,
				"slot": [329, 101],
				"status": "active",
			},
			{
				"frCode": "FR-9002",
				"key": "FR-9002",
				"nick": "Live Corwin",
				"level": 41,
				"didUseLike": false,
				"battleWin": 4,
				"battleLose": 2,
				"battleForce": 7000,
				"didHelpQuest": true,
				"loginTime": "1 h ago",
				"guildKey": "G-M",
				"guildName": "Mock Guild",
				"image": "leaderCard:401",
				"slot": [401, 308],
				"status": "active",
			},
		],
		"board_messages": [
			{
				"msgId": 9001,
				"type": "BOARD_MSG_TYPE_HEART",
				"title": "Mock heart",
				"msg": "Mock friend sent a heart.",
				"read": false,
				"frCode": "FR-9001",
				"nick": "Live Mina",
				"date": "now",
				"gift_claimable": true,
			},
		],
		"incoming_requests": [],
		"invite_candidates": [],
		"code_rewards": [
			{"rewardId": 9, "cardId": 101, "count": 10, "received": false, "clear": true, "reward": "Mock Reward"},
		],
		"daily_reset_stamp": "mock-day-0",
		"seconds_until_daily_reset": 3600,
		"debug_day_offset": 0,
		"invite_rotation_stamp": "mock-day-0",
	}
	var online_snapshot := {
		"enabled": false,
		"configured": false,
		"loading": false,
		"online_friend_code": "",
		"last_status": "offline",
		"status_message": "Online Friends is disabled.",
		"auto_refresh_enabled": false,
		"last_sync_unix": 0,
		"max_friend": 50,
		"needs_link": false,
		"transfer_code": "",
		"transfer_expires_at_unix": 0,
		"heart_available_count": 0,
		"claimable_gift_count": 0,
		"player": {
			"friend_code": "",
			"max_friend": 50,
		},
		"friends": [],
		"incoming_requests": [],
		"outgoing_invites": [],
		"board_messages": [],
	}

	func get_social_friends_snapshot() -> Dictionary:
		return snapshot.duplicate(true)

	func get_social_online_snapshot() -> Dictionary:
		return online_snapshot.duplicate(true)

	func is_debug_tools_enabled() -> bool:
		return debug_tools_enabled

	func send_social_friend_heart(friend_code: String) -> Dictionary:
		calls.append("send_social_friend_heart:%s" % friend_code)
		for row_value: Variant in snapshot.get("friends", []):
			if row_value is Dictionary and str((row_value as Dictionary).get("frCode", "")) == friend_code:
				(row_value as Dictionary)["didUseLike"] = true
		social_state_changed.emit()
		return {"ok": true, "message": "Mock liked %s" % friend_code}

	func send_all_social_friend_hearts() -> Dictionary:
		calls.append("send_all_social_friend_hearts")
		var count := 0
		for row_value: Variant in snapshot.get("friends", []):
			if row_value is Dictionary:
				var row := row_value as Dictionary
				if str(row.get("status", "active")) == "active" and not bool(row.get("didUseLike", false)):
					row["didUseLike"] = true
					count += 1
		social_state_changed.emit()
		return {"ok": true, "count": count, "message": "Mock sent all hearts"}

	func debug_advance_social_day() -> Dictionary:
		calls.append("debug_advance_social_day")
		snapshot["debug_day_offset"] = int(snapshot.get("debug_day_offset", 0)) + 1
		snapshot["daily_reset_stamp"] = "mock-day-%d" % int(snapshot.get("debug_day_offset", 0))
		snapshot["invite_rotation_stamp"] = snapshot["daily_reset_stamp"]
		for row_value: Variant in snapshot.get("friends", []):
			if row_value is Dictionary:
				(row_value as Dictionary)["didUseLike"] = false
		social_state_changed.emit()
		return {"ok": true, "message": "Mock social day advanced"}

	func enable_social_online(add_starter_friend := true, auto_refresh_enabled := true) -> Dictionary:
		calls.append("enable_social_online")
		_enable_online_snapshot()
		online_snapshot["auto_refresh_enabled"] = bool(auto_refresh_enabled)
		social_online_state_changed.emit()
		return {"ok": true, "message": "Mock Online Friends enabled."}

	func refresh_social_online_friends(force := false) -> Dictionary:
		calls.append("refresh_social_online_friends:%s" % str(force))
		_enable_online_snapshot()
		social_online_state_changed.emit()
		return {"ok": true, "message": "Mock Online Friends refreshed."}

	func set_social_online_auto_refresh_enabled(enabled: bool) -> Dictionary:
		calls.append("set_social_online_auto_refresh_enabled:%s" % str(enabled))
		online_snapshot["auto_refresh_enabled"] = bool(enabled)
		social_online_state_changed.emit()
		return {"ok": true, "message": "Auto refresh %s." % ("enabled" if enabled else "disabled")}

	func maybe_refresh_social_online_on_tab_open() -> Dictionary:
		calls.append("maybe_refresh_social_online_on_tab_open")
		if not bool(online_snapshot.get("enabled", false)) or not bool(online_snapshot.get("auto_refresh_enabled", false)):
			return {"ok": true, "message": "Auto refresh skipped."}
		_enable_online_snapshot()
		social_online_state_changed.emit()
		return {"ok": true, "message": "Mock Online Friends refreshed."}

	func invite_social_online_friend(friend_code: String) -> Dictionary:
		calls.append("invite_social_online_friend:%s" % friend_code)
		_enable_online_snapshot()
		online_snapshot["outgoing_invites"] = [{
			"frCode": friend_code,
			"nick": "Pending Online",
			"level": 1,
			"date": "recently",
			"status": "sent",
		}]
		social_online_state_changed.emit()
		return {"ok": true, "message": "Mock online invite sent."}

	func add_social_online_starter_friend() -> Dictionary:
		calls.append("add_social_online_starter_friend")
		_enable_online_snapshot()
		online_snapshot["starter_friend_available"] = false
		var exists := false
		for row_value: Variant in online_snapshot.get("friends", []):
			if row_value is Dictionary and str((row_value as Dictionary).get("frCode", "")) == "SS-SOGY01":
				exists = true
		if not exists:
			online_snapshot["friends"].append({
				"frCode": "SS-SOGY01",
				"nick": "Sogy",
				"level": 1,
				"battleForce": 900,
				"helper_name": "Sogy",
				"loginTime": "recently",
				"didUseLike": false,
				"avatar_key": "sogy",
				"status": "active",
			})
		social_online_state_changed.emit()
		return {"ok": true, "message": "Mock Sogy added."}

	func send_social_online_heart(friend_code: String) -> Dictionary:
		calls.append("send_social_online_heart:%s" % friend_code)
		_enable_online_snapshot()
		for row_value: Variant in online_snapshot.get("friends", []):
			if row_value is Dictionary and str((row_value as Dictionary).get("frCode", "")) == friend_code:
				(row_value as Dictionary)["didUseLike"] = true
		online_snapshot["heart_available_count"] = 0
		social_online_state_changed.emit()
		return {"ok": true, "message": "Mock online heart sent."}

	func claim_social_online_heart_gifts() -> Dictionary:
		calls.append("claim_social_online_heart_gifts")
		_enable_online_snapshot()
		online_snapshot["claimable_gift_count"] = 0
		social_online_state_changed.emit()
		return {"ok": true, "message": "Mock online gifts claimed."}

	func create_social_online_transfer_code() -> Dictionary:
		calls.append("create_social_online_transfer_code")
		_enable_online_snapshot()
		online_snapshot["transfer_code"] = "TR-MOCK-0001"
		online_snapshot["transfer_expires_at_unix"] = 1770000900
		social_online_state_changed.emit()
		return {"ok": true, "message": "Mock transfer code created."}

	func link_social_online_transfer_code(code: String) -> Dictionary:
		calls.append("link_social_online_transfer_code:%s" % code)
		_enable_online_snapshot()
		social_online_state_changed.emit()
		return {"ok": true, "message": "Mock linked online account."}

	func create_new_social_online_profile() -> Dictionary:
		calls.append("create_new_social_online_profile")
		_enable_online_snapshot()
		social_online_state_changed.emit()
		return {"ok": true, "message": "Mock new online profile created."}

	func sync_social_online_profile(force := false) -> Dictionary:
		calls.append("sync_social_online_profile:%s" % str(force))
		_enable_online_snapshot()
		social_online_state_changed.emit()
		return {"ok": true, "message": "Mock online profile synced."}

	func delete_social_online_profile() -> Dictionary:
		calls.append("delete_social_online_profile")
		online_snapshot["enabled"] = false
		online_snapshot["configured"] = false
		online_snapshot["needs_link"] = false
		online_snapshot["last_status"] = "disabled"
		online_snapshot["status_message"] = "Mock online profile deleted."
		social_online_state_changed.emit()
		return {"ok": true, "message": "Mock online profile deleted."}

	func disable_social_online(clear_cache := false) -> Dictionary:
		calls.append("disable_social_online:%s" % str(clear_cache))
		online_snapshot["enabled"] = false
		online_snapshot["configured"] = false
		online_snapshot["last_status"] = "disabled"
		online_snapshot["status_message"] = "Online Friends disabled."
		social_online_state_changed.emit()
		return {"ok": true, "message": "Mock Online Friends disabled."}

	func set_online_needs_link(friend_code: String) -> void:
		online_snapshot["enabled"] = false
		online_snapshot["configured"] = false
		online_snapshot["needs_link"] = true
		online_snapshot["online_friend_code"] = friend_code
		online_snapshot["last_status"] = "error"
		online_snapshot["status_message"] = "Online authorization is missing."
		online_snapshot["player"] = {
			"friend_code": friend_code,
			"max_friend": 50,
		}
		social_online_state_changed.emit()

	func set_online_setup_failed() -> void:
		online_snapshot["enabled"] = true
		online_snapshot["configured"] = false
		online_snapshot["loading"] = false
		online_snapshot["needs_link"] = false
		online_snapshot["online_friend_code"] = ""
		online_snapshot["last_status"] = "error"
		online_snapshot["status_message"] = "Online social request failed."
		online_snapshot["player"] = {
			"friend_code": "",
			"max_friend": 50,
		}
		social_online_state_changed.emit()

	func _enable_online_snapshot() -> void:
		online_snapshot["enabled"] = true
		online_snapshot["configured"] = true
		online_snapshot["needs_link"] = false
		online_snapshot["last_status"] = "online"
		online_snapshot["status_message"] = "Mock Online Friends ready."
		if not online_snapshot.has("auto_refresh_enabled"):
			online_snapshot["auto_refresh_enabled"] = true
		online_snapshot["last_sync_unix"] = 1770000000
		online_snapshot["online_friend_code"] = "ON-MOCK"
		online_snapshot["heart_available_count"] = 1
		online_snapshot["claimable_gift_count"] = 1
		online_snapshot["player"] = {
			"friend_code": "ON-MOCK",
			"max_friend": 50,
		}
		online_snapshot["transfer_code"] = ""
		online_snapshot["transfer_expires_at_unix"] = 0
		online_snapshot["starter_friend"] = {
			"frCode": "SS-SOGY01",
			"nick": "Sogy",
			"avatar_key": "sogy",
		}
		online_snapshot["starter_friend_available"] = true
		online_snapshot["friends"] = [{
			"frCode": "ON-9001",
			"nick": "Online Mina",
			"level": 52,
			"battleForce": 9200,
			"helper_name": "Mock Helper",
			"loginTime": "recently",
			"didUseLike": false,
			"leaderCard": 329,
			"profile_avatar_catalog_id": 101,
			"slot": [329, 101],
			"status": "active",
			"badges": [{"key": "tester", "title": "Tester"}],
			"profile_card": {
				"frCode": "ON-9001",
				"friend_code": "ON-9001",
				"nick": "Online Mina",
				"display_name": "Online Mina",
				"level": 52,
				"profile_avatar_catalog_id": 101,
				"leaderCard": 329,
				"slot": [329, 101],
				"helper_force_bucket": 9200,
				"badges": [{"key": "tester", "title": "Tester"}],
				"last_seen_label": "recently",
			},
		}]
		online_snapshot["profile_cards"] = {
			"ON-9001": online_snapshot["friends"][0]["profile_card"],
		}
		online_snapshot["hearts_v2"] = {
			"ready_count": 1,
			"sent_today_count": 0,
			"remaining_send_count": 1,
			"send_all_ready": true,
			"gift_count": 1,
			"send_all_cooldown_seconds": 3600,
			"current_claim_streak": 2,
			"best_claim_streak": 3,
			"claim_history": [{"id": "claim_1", "friend_points_granted": 1, "streak_day": 2, "date": "today"}],
			"event_config": {"active": false, "label": "", "friend_point_multiplier": 1},
		}
		online_snapshot["activity_feed"] = [{
			"id": "activity_1",
			"event_type": "heart_sent",
			"title": "Heart received",
			"body": "Online Mina sent a heart.",
			"date": "recent",
			"actor": online_snapshot["friends"][0]["profile_card"],
			"payload": {"friend_code": "ON-9001"},
		}]


var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var fixture_only_state := Node.new()
	fixture_only_state.name = "FixtureOnlySocialState"
	root.add_child(fixture_only_state)
	var scene := SocialFriendsScene.instantiate()
	scene.call("configure", fixture_only_state, false)
	root.add_child(scene)
	await process_frame
	await process_frame

	_expect(bool(scene.get_meta("social_friends_root", false)), "SocialFriendsScene root metadata exists")
	var snapshot: Dictionary = scene.call("debug_social_friends_snapshot")
	_expect(str(snapshot.get("active_tab", "")) == "online", "Scene opens directly on Online")
	_expect(_node_with_action(scene, "tab:online") != null, "Online tab action is surfaced")
	_expect(_node_with_action(scene, "online_enable") != null, "Default Online tab exposes opt-in action")
	_expect(_count_rows(scene, "friend") == 0, "Default Online tab hides local friend rows before opt-in")
	_expect(_node_with_meta_value(scene, "social_friends_online_panel", "code_preview") != null, "Default Online tab previews friend-code panel before opt-in")
	_expect(_node_with_meta_value(scene, "social_friends_online_panel", "friends_preview") != null, "Default Online tab previews online-friends panel before opt-in")
	_expect(_node_with_action(scene, "tab:friends") != null, "Bot Adventures tab action is surfaced")
	_expect(_node_with_action(scene, "tab:online") != null, "Online tab action is surfaced")
	_expect(_node_with_action(scene, "tab:board") == null, "Legacy Board tab action is not surfaced")
	_expect(_node_with_action(scene, "tab:invite") == null, "Legacy Invite tab action is not surfaced")
	_expect(_node_with_action(scene, "tab:code") == null, "Legacy Code tab action is not surfaced")
	scene.call("debug_press_action", "tab:friends")
	await process_frame
	snapshot = scene.call("debug_social_friends_snapshot")
	_expect(str(snapshot.get("active_tab", "")) == "friends", "Bot Adventures tab can be selected")
	var bot_tab := _node_with_action(scene, "tab:friends")
	var bot_tab_label: Label = null
	if bot_tab != null:
		bot_tab_label = bot_tab.get_node_or_null("Text") as Label
	_expect(bot_tab_label != null and bot_tab_label.text == "(BOT) ADVENTURES", "Friends tab is renamed to (BOT) ADVENTURES")
	var bot_tab_badge := _node_with_meta(bot_tab, "social_friends_tab_badge") as Label
	_expect(bot_tab_badge != null and bot_tab_badge.visible and bot_tab_badge.text == str(_safe_int(snapshot.get("ready_hearts", 0), 0)), "Bot Adventures tab badge matches ready hearts")
	_expect(_count_rows(scene, "board") == 0, "Board rows are hidden")
	_expect(_count_rows(scene, "incoming") == 0, "Invite rows are hidden")
	_expect(_count_rows(scene, "candidate") == 0, "Invite candidate rows are hidden")
	_expect(_count_rows(scene, "code_reward") == 0, "Code reward rows are hidden")
	_expect(_count_rows(scene, "friend") >= 3, "Friend rows are visible")
	_expect(_node_with_action(scene, "friend_like_all") != null, "Send-all hearts action exists")
	_expect(_node_with_action(scene, "friend_like:FR-1001") != null, "Per-friend heart action exists")
	_expect(_node_with_action(scene, "friend_info:FR-1001") != null, "Per-friend info action exists")
	_expect(_node_with_meta(scene, "social_friends_card_face_portrait") != null, "Friend rows use card-face portraits")
	var compact_friend_row := _node_with_meta_value(scene, "social_friends_friend_code", "FR-1001") as Control
	_expect(compact_friend_row != null and compact_friend_row.custom_minimum_size.y <= 104.0, "Bot friend rows use the compact online-list row size")
	_expect(_count_social_tab_nodes(scene) == 3, "Only Friends and Online social tab nodes are present")
	_expect(_has_frame(scene, "common", "codebox.png"), "Friend code uses the OG codebox texture")
	_expect(_og_panel_frame_count(scene) >= 4, "Friends screen panels are texture-backed with OG frames")
	_expect(_is_og_button(_node_with_action(scene, "friend_like_all")), "Send-all hearts is a texture-backed OG button")
	_expect(_is_og_button(_node_with_action(scene, "friend_like:FR-1001")), "Friend HEART is a texture-backed OG button")
	_expect(_is_og_button(_node_with_action(scene, "friend_info:FR-1001")), "Friend INFO is a texture-backed OG button")
	_expect(_framed_card_face_count(scene) >= _count_rows(scene, "friend"), "Friend rows wrap card-face portraits in OG face frames")
	_expect(_contained_centered_card_face_count(scene) >= _count_rows(scene, "friend"), "Friend row card-face portraits stay contained and centered in their face frames")
	_expect(_node_with_meta(scene, "social_friends_daily_panel") != null, "Daily reset panel is visible")
	var content_scroll := _node_with_meta(scene, "social_friends_content_scroll") as ScrollContainer
	_expect(content_scroll != null, "Friends screen exposes its touch scroll")
	if content_scroll != null:
		_expect(content_scroll.mouse_filter == Control.MOUSE_FILTER_STOP, "Friends scroll catches finger drags")
		_expect(content_scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED, "Friends scroll keeps horizontal finger drags locked")
		_expect(content_scroll.scroll_deadzone >= TOUCH_SCROLL_DEADZONE, "Friends scroll uses the shared touch deadzone")
		_expect(_has_forwarded_scroll_connection(_node_with_action(scene, "friend_like_all") as Control), "Friends send-all button forwards finger drags to the scroll")
		if _has_vertical_scroll_range(content_scroll):
			_expect(_surface_drag_moves_scroll(content_scroll, _node_with_action(scene, "friend_like_all") as Control), "Finger-dragging a Social button scrolls the friend list")
	_expect(_safe_int(snapshot.get("ready_hearts", 0), 0) == 2, "Ready-heart count ignores already-sent rows")

	scene.call("debug_press_action", "tab:online")
	await process_frame
	snapshot = scene.call("debug_social_friends_snapshot")
	_expect(str(snapshot.get("active_tab", "")) == "online", "Online tab can be selected")
	_expect(_count_rows(scene, "friend") == 0, "Online tab hides local friend rows before opt-in")
	_expect(_node_with_action(scene, "online_enable") != null, "Online tab exposes opt-in action")
	var starter_toggle := _node_with_meta(scene, "social_friends_online_starter_friend_toggle") as CheckBox
	var auto_toggle := _node_with_meta(scene, "social_friends_online_auto_refresh_toggle") as CheckBox
	_expect(auto_toggle != null, "Online tab exposes auto refresh opt-in")
	_expect(auto_toggle != null and auto_toggle.button_pressed, "Auto refresh opt-in defaults on before enable")
	_expect(starter_toggle != null, "Online tab exposes Sogy starter-friend opt-in")
	_expect(starter_toggle != null and starter_toggle.button_pressed, "Sogy starter-friend opt-in defaults on")
	_expect(ResourceLoader.exists("res://ref/assets/online/sogy_profile.png"), "Sogy starter portrait asset is importable")
	_expect(str(scene.call("_portrait_path_for_row", {"frCode": "SS-SOGY01"})) == "res://ref/assets/online/sogy_profile.png", "Sogy invite rows resolve PFP by friend code even without avatar_key")
	_expect(_node_with_action(scene, "online_invite_send") == null, "Online invite send is inactive before opt-in")
	_expect(_node_with_meta_value(scene, "social_friends_online_panel", "code_preview") != null, "Online tab previews friend-code panel before opt-in")
	_expect(_node_with_meta_value(scene, "social_friends_online_panel", "add_friend_preview") != null, "Online tab previews add-friend panel before opt-in")
	_expect(_node_with_meta_value(scene, "social_friends_online_panel", "invites_preview") != null, "Online tab previews invites panel before opt-in")
	_expect(_node_with_meta_value(scene, "social_friends_online_panel", "friends_preview") != null, "Online tab previews online-friends panel before opt-in")
	_expect(_node_with_meta_value(scene, "social_friends_online_panel", "hearts_preview") != null, "Online tab previews heart-gifts panel before opt-in")
	scene.call("debug_press_action", "tab:friends")
	await process_frame
	snapshot = scene.call("debug_social_friends_snapshot")
	_expect(str(snapshot.get("active_tab", "")) == "friends", "Friends tab can be restored from Online")
	_expect(_count_rows(scene, "friend") >= 3, "Switching back preserves local friend rows")

	scene.call("debug_press_action", "friend_info:FR-1001")
	await process_frame
	snapshot = scene.call("debug_social_friends_snapshot")
	var popup := _node_with_meta(scene, "social_friends_profile_popup")
	_expect(bool(snapshot.get("profile_popup_visible", false)), "Friend info popup opens")
	_expect(popup != null and popup.visible, "Friend info popup node is visible")
	_expect(_node_with_action(popup, "friend_like:FR-1001") == null, "Popup has no send-heart action")
	_expect(_node_with_action(popup, "friend_remove:FR-1001") == null, "Popup has no remove action")
	_expect(_has_frame(popup, "common", "box_glass1.png"), "Friend popup uses OG glass body texture")
	_expect(_has_frame(popup, "common", "topic_sub.png"), "Friend popup uses OG topic header texture")
	_expect(_framed_card_face_count(popup) >= 1, "Friend popup wraps the avatar face in an OG face frame")
	_expect(_contained_centered_card_face_count(popup) >= 1, "Friend popup card-face portrait stays contained and centered in its face frame")
	_expect(_only_actions(popup, ["friend_popup_close"]), "Friend popup is view-only except close")
	scene.call("debug_press_action", "friend_popup_close")
	await process_frame
	snapshot = scene.call("debug_social_friends_snapshot")
	_expect(not bool(snapshot.get("profile_popup_visible", true)), "Friend info popup closes")

	_expect(_press_action_button(scene, "friend_like:FR-1001"), "Per-friend heart can be triggered by the real button signal")
	await process_frame
	snapshot = scene.call("debug_social_friends_snapshot")
	var friend := _find_row(snapshot.get("state", {}).get("friends", []), "frCode", "FR-1001")
	_expect(bool(friend.get("didUseLike", false)), "Single friend heart marks didUseLike")
	_expect(_press_action_button(scene, "friend_like_all"), "Send-all hearts can be triggered by the real button signal")
	await process_frame
	snapshot = scene.call("debug_social_friends_snapshot")
	_expect(_all_active_liked(snapshot.get("state", {}).get("friends", [])), "Send-all marks all active friends as liked")

	if is_instance_valid(scene):
		scene.queue_free()
	if is_instance_valid(fixture_only_state):
		fixture_only_state.queue_free()
	await process_frame

	var mock_state := MockSocialGameState.new()
	var live_scene := SocialFriendsScene.instantiate()
	live_scene.call("configure", mock_state, true)
	root.add_child(live_scene)
	await process_frame
	await process_frame
	snapshot = live_scene.call("debug_social_friends_snapshot")
	_expect(bool(snapshot.get("embedded", false)), "Configured scene reports embedded layout")
	_expect(str(snapshot.get("active_tab", "")) == "online", "Configured embedded scene opens directly on Online")
	_expect(bool(snapshot.get("using_game_state_snapshot", false)), "Configured scene renders from GameState snapshot")
	_expect(str(snapshot.get("state", {}).get("player", {}).get("friend_code", "")) == "MOCK-777", "Configured scene uses mock GameState player data")
	live_scene.call("debug_press_action", "tab:friends")
	await process_frame
	snapshot = live_scene.call("debug_social_friends_snapshot")
	_expect(str(snapshot.get("active_tab", "")) == "friends", "Configured embedded Bot Adventures tab can be selected")
	_expect(_node_with_meta(live_scene, "social_friends_card_face_portrait") != null, "Live snapshot rows use card-face portraits")
	live_scene.call("debug_press_action", "friend_info:FR-9001")
	await process_frame
	snapshot = live_scene.call("debug_social_friends_snapshot")
	_expect(bool(snapshot.get("profile_popup_visible", false)), "Live snapshot info popup opens without GameState dispatch")
	live_scene.call("debug_press_action", "friend_popup_close")
	await process_frame
	live_scene.call("debug_press_action", "friend_like:FR-9001")
	await process_frame
	snapshot = live_scene.call("debug_social_friends_snapshot")
	var live_friend := _find_row(snapshot.get("state", {}).get("friends", []), "frCode", "FR-9001")
	_expect(mock_state.calls.has("send_social_friend_heart:FR-9001"), "Friend heart action calls GameState API")
	_expect(bool(live_friend.get("didUseLike", false)), "Friend heart action refreshes from GameState snapshot")
	live_scene.call("debug_press_action", "friend_like_all")
	await process_frame
	_expect(mock_state.calls.has("send_all_social_friend_hearts"), "Send-all hearts calls GameState API")
	live_scene.call("debug_press_action", "social_debug_day")
	await process_frame
	snapshot = live_scene.call("debug_social_friends_snapshot")
	_expect(mock_state.calls.has("debug_advance_social_day"), "Daily debug advance action calls GameState API")
	_expect(_safe_int(snapshot.get("debug_day_offset", 0), 0) > 0, "Daily debug advance refreshes snapshot offset")

	live_scene.call("debug_press_action", "tab:online")
	await process_frame
	snapshot = live_scene.call("debug_social_friends_snapshot")
	_expect(str(snapshot.get("active_tab", "")) == "online", "Live scene switches to Online tab")
	_expect(_node_with_action(live_scene, "online_enable") != null, "Live Online tab exposes opt-in before enable")
	live_scene.call("debug_press_action", "online_enable")
	await process_frame
	snapshot = live_scene.call("debug_social_friends_snapshot")
	_expect(mock_state.calls.has("enable_social_online"), "Online enable action calls GameState API")
	_expect(bool(snapshot.get("online_enabled", false)), "Online enable refreshes scene online snapshot")
	_expect(bool(_as_dictionary(snapshot.get("online_state", {})).get("auto_refresh_enabled", false)), "Online enable preserves auto refresh setting")
	var online_refresh_timer := live_scene.get_node_or_null("OnlineAutoRefreshTimer") as Timer
	_expect(online_refresh_timer != null and online_refresh_timer.wait_time <= 30.1, "Enabled Online tab has a visible auto-refresh poll timer")
	_expect(online_refresh_timer != null and not online_refresh_timer.is_stopped(), "Enabled Online tab starts visible auto-refresh polling")
	_expect(_count_rows(live_scene, "online_friend") == 1, "Enabled Online tab renders online friend rows")
	_expect(_node_with_action(live_scene, "online_like:ON-9001") != null, "Enabled Online tab exposes per-friend heart action")
	_expect(_node_with_action(live_scene, "online_remove:ON-9001") == null, "Online friend list rows hide remove action")
	var online_row := _node_with_meta_value(live_scene, "social_friends_online_friend_code", "ON-9001") as Control
	_expect(online_row != null and online_row.get_combined_minimum_size().y <= 170.0, "Online friend rows stay compact without remove action")
	_expect(_node_with_action(live_scene, "online_code_toggle") != null, "Enabled Online code panel exposes an open/close toggle")
	_expect(_node_with_action(live_scene, "online_add_friend_toggle") != null, "Enabled Online add-friend panel exposes an open/close toggle")
	_expect(not bool(snapshot.get("online_code_panel_open", true)), "Online code panel defaults collapsed")
	_expect(not bool(snapshot.get("online_add_friend_panel_open", true)), "Online add-friend panel defaults collapsed")
	_expect(_node_with_action(live_scene, "online_copy_code") == null, "Collapsed Online code panel hides copy action")
	_expect(_node_with_meta(live_scene, "social_friends_online_friend_code_input") == null, "Collapsed add-friend panel hides friend-code input")
	live_scene.call("debug_press_action", "online_info:ON-9001")
	await process_frame
	snapshot = live_scene.call("debug_social_friends_snapshot")
	_expect(bool(snapshot.get("profile_popup_visible", false)), "Online INFO opens cached profile card popup")
	_expect(_node_with_meta(live_scene, "social_friends_profile_avatar_catalog_id") != null, "Online profile card uses profile avatar catalog art")
	_expect(_node_with_action(live_scene, "online_remove:ON-9001") != null, "Online profile popup keeps remove action")
	live_scene.call("debug_press_action", "friend_popup_close")
	await process_frame
	live_scene.call("debug_press_action", "online_code_toggle")
	await process_frame
	snapshot = live_scene.call("debug_social_friends_snapshot")
	_expect(bool(snapshot.get("online_code_panel_open", false)), "Opening Online code panel updates snapshot state")
	_expect(_node_with_action(live_scene, "online_copy_code") != null, "Opening Online code panel exposes copy action")
	live_scene.call("debug_press_action", "online_add_friend_toggle")
	await process_frame
	snapshot = live_scene.call("debug_social_friends_snapshot")
	_expect(bool(snapshot.get("online_add_friend_panel_open", false)), "Opening add-friend panel updates snapshot state")
	var online_input := _node_with_meta(live_scene, "social_friends_online_friend_code_input") as LineEdit
	_expect(online_input != null, "Opening add-friend panel exposes friend-code input")
	if online_input != null:
		_expect(not _has_forwarded_scroll_connection(online_input), "Online friend-code input does not forward finger taps to the content scroll")
		var send_button := _node_with_action(live_scene, "online_invite_send") as Button
		_expect(send_button != null and send_button.disabled, "Empty Online friend-code input keeps Send Invite disabled")
		online_input.grab_focus()
		mock_state.online_snapshot["status_message"] = "Mock refresh while typing."
		mock_state.social_online_state_changed.emit()
		await process_frame
		var focused_input := _node_with_meta(live_scene, "social_friends_online_friend_code_input") as LineEdit
		_expect(focused_input == online_input and focused_input.has_focus(), "Online friend-code input keeps focus through background refresh")
		online_input.text = "SS-1234"
		online_input.emit_signal("text_changed", "SS-1234")
		_expect(send_button != null and not send_button.disabled, "Typing an Online friend code enables Send Invite without rebuilding the input")
	live_scene.call("debug_press_action", "online_invite_send")
	await process_frame
	_expect(mock_state.calls.has("invite_social_online_friend:SS-1234"), "Online typed invite calls GameState API")
	live_scene.call("debug_press_action", "online_like:ON-9001")
	await process_frame
	_expect(mock_state.calls.has("send_social_online_heart:ON-9001"), "Online heart action calls GameState API")
	live_scene.call("debug_press_action", "online_info:ON-9001")
	await process_frame
	var sent_popup := _node_with_meta(live_scene, "social_friends_profile_popup")
	var sent_popup_heart := _node_with_action(sent_popup, "online_like:ON-9001") as BaseButton
	_expect(sent_popup_heart != null and sent_popup_heart.disabled, "Online profile popup disables heart after send")
	_expect(sent_popup_heart != null and sent_popup_heart.text == "SENT", "Online profile popup labels sent heart as SENT")
	live_scene.call("debug_press_action", "friend_popup_close")
	await process_frame
	live_scene.call("debug_press_action", "online_claim_gifts")
	await process_frame
	_expect(mock_state.calls.has("claim_social_online_heart_gifts"), "Online claim gifts action calls GameState API")
	_expect(_node_with_action(live_scene, "online_transfer_create") == null, "Online advanced actions stay collapsed by default")
	live_scene.call("debug_press_action", "online_advanced_toggle")
	await process_frame
	live_scene.call("debug_press_action", "online_transfer_create")
	await process_frame
	_expect(mock_state.calls.has("create_social_online_transfer_code"), "Online transfer create action calls GameState API")
	_expect(_node_with_action(live_scene, "online_sync_profile") != null, "Enabled Online manage panel exposes profile sync")
	live_scene.call("debug_press_action", "online_sync_profile")
	await process_frame
	_expect(mock_state.calls.has("sync_social_online_profile:true"), "Online sync profile action calls GameState API")
	_expect(_node_with_action(live_scene, "online_add_starter_friend") != null, "Enabled Online manage panel exposes Sogy starter friend add when available")
	live_scene.call("debug_press_action", "online_add_starter_friend")
	await process_frame
	_expect(mock_state.calls.has("add_social_online_starter_friend"), "Online starter friend action calls GameState API")
	_expect(_count_rows(live_scene, "online_friend") >= 2, "Online starter friend action renders Sogy as an online row")
	live_scene.call("debug_press_action", "online_delete_profile")
	await process_frame
	_expect(_node_with_action(live_scene, "online_delete_profile_confirm") != null, "Online delete profile uses a confirm action")
	live_scene.call("debug_press_action", "online_delete_profile_confirm")
	await process_frame
	_expect(mock_state.calls.has("delete_social_online_profile"), "Online delete profile confirm calls GameState API")
	mock_state.set_online_setup_failed()
	await process_frame
	snapshot = live_scene.call("debug_social_friends_snapshot")
	_expect(bool(snapshot.get("online_enabled", false)), "Failed first-time Online setup remains in setup flow")
	_expect(not bool(snapshot.get("online_configured", true)), "Failed first-time Online setup has no configured auth")
	_expect(not bool(snapshot.get("online_needs_link", true)), "Failed first-time Online setup does not render as needs-link")
	_expect(_node_with_meta_value(live_scene, "social_friends_online_panel", "setup_failed") != null, "Failed first-time Online setup renders setup-failed panel")
	_expect(_node_with_meta_value(live_scene, "social_friends_online_panel", "code") == null, "Failed first-time Online setup hides UNKNOWN friend-code panel")
	_expect(_node_with_meta(live_scene, "social_friends_online_friend_code_input") == null, "Failed first-time Online setup keeps add-friend input hidden")
	_expect(_node_with_action(live_scene, "online_enable") != null, "Failed first-time Online setup exposes retry enable action")
	mock_state.set_online_needs_link("SS-OLD999")
	await process_frame
	snapshot = live_scene.call("debug_social_friends_snapshot")
	_expect(bool(snapshot.get("online_needs_link", false)), "Online imported metadata without auth renders needs-link state")
	_expect(_node_with_meta_value(live_scene, "social_friends_online_panel", "needs_link") != null, "Needs-link panel is visible")
	_expect(_node_with_action(live_scene, "online_transfer_claim") != null, "Needs-link panel exposes link account action")
	_expect(_node_with_action(live_scene, "online_create_new_profile") != null, "Needs-link panel exposes create-new action")
	var transfer_input := _node_with_meta(live_scene, "social_friends_online_transfer_code_input") as LineEdit
	_expect(transfer_input != null, "Needs-link panel exposes transfer-code input")
	if transfer_input != null:
		transfer_input.text = "TR-ABCD-1234"
		transfer_input.emit_signal("text_changed", "TR-ABCD-1234")
	live_scene.call("debug_press_action", "online_transfer_claim")
	await process_frame
	_expect(mock_state.calls.has("link_social_online_transfer_code:TR-ABCD-1234"), "Needs-link transfer claim calls GameState API")
	live_scene.call("debug_press_action", "tab:friends")
	await process_frame
	snapshot = live_scene.call("debug_social_friends_snapshot")
	_expect(str(snapshot.get("active_tab", "")) == "friends", "Live Friends tab can be restored after Online actions")
	_expect(_count_rows(live_scene, "friend") >= 2, "Online actions do not replace local friend rows")

	if is_instance_valid(live_scene):
		live_scene.queue_free()
	if is_instance_valid(mock_state):
		mock_state.queue_free()
	await process_frame
	_finish()


func _node_with_action(root_node: Node, action: String) -> Node:
	if root_node == null:
		return null
	if str(root_node.get_meta("social_friends_action", "")) == action or str(root_node.get_meta("action", "")) == action:
		return root_node
	for child: Node in root_node.get_children():
		var found := _node_with_action(child, action)
		if found != null:
			return found
	return null


func _node_with_meta(root_node: Node, key: String) -> Node:
	if root_node == null:
		return null
	if root_node.has_meta(key):
		return root_node
	for child: Node in root_node.get_children():
		var found := _node_with_meta(child, key)
		if found != null:
			return found
	return null


func _node_with_meta_value(root_node: Node, key: String, value: Variant) -> Node:
	if root_node == null:
		return null
	if root_node.has_meta(key) and str(root_node.get_meta(key)) == str(value):
		return root_node
	for child: Node in root_node.get_children():
		var found := _node_with_meta_value(child, key, value)
		if found != null:
			return found
	return null


func _press_action_button(root_node: Node, action: String) -> bool:
	var button := _node_with_action(root_node, action) as BaseButton
	if button == null:
		return false
	button.emit_signal("pressed")
	return true


func _has_forwarded_scroll_connection(control: Control) -> bool:
	if control == null:
		return false
	for connection: Dictionary in control.gui_input.get_connections():
		var callable: Callable = connection.get("callable", Callable())
		if callable.get_method() == &"_on_forwarded_content_scroll_gui_input":
			return true
	return false


func _has_vertical_scroll_range(scroll: ScrollContainer) -> bool:
	if scroll == null or scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
		return false
	var content_height := 0.0
	for child: Node in scroll.get_children():
		var control := child as Control
		if control == null:
			continue
		var combined := control.get_combined_minimum_size()
		content_height = maxf(content_height, control.size.y)
		content_height = maxf(content_height, control.custom_minimum_size.y)
		content_height = maxf(content_height, combined.y)
	return content_height > scroll.size.y + 8.0


func _surface_drag_moves_scroll(scroll: ScrollContainer, surface: Control) -> bool:
	if scroll == null or surface == null:
		return false
	scroll.scroll_vertical = 0
	var press := InputEventScreenTouch.new()
	press.index = 0
	press.position = Vector2(128.0, 320.0)
	press.pressed = true
	surface.emit_signal("gui_input", press)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(128.0, 220.0)
	drag.relative = Vector2(0.0, -100.0)
	surface.emit_signal("gui_input", drag)
	var release := InputEventScreenTouch.new()
	release.index = 0
	release.position = Vector2(128.0, 220.0)
	release.pressed = false
	surface.emit_signal("gui_input", release)
	return scroll.scroll_vertical > 0


func _count_rows(root_node: Node, row_kind: String) -> int:
	var count := 0
	if str(root_node.get_meta("social_friends_row", "")) == row_kind:
		count += 1
	for child: Node in root_node.get_children():
		count += _count_rows(child, row_kind)
	return count


func _is_og_button(node: Node) -> bool:
	var button := node as Button
	return button != null and bool(button.get_meta("social_friends_og_button", false)) and str(button.get_meta("frame_normal", "")).begins_with("button_")


func _has_frame(root_node: Node, frame_set: String, frame_name: String) -> bool:
	if root_node == null:
		return false
	if str(root_node.get_meta("frame_set", "")) == frame_set and str(root_node.get_meta("frame_name", "")) == frame_name:
		return true
	for child: Node in root_node.get_children():
		if _has_frame(child, frame_set, frame_name):
			return true
	return false


func _has_frame_prefix(root_node: Node, frame_set: String, prefix: String, suffix: String) -> bool:
	if root_node == null:
		return false
	var frame_name := str(root_node.get_meta("frame_name", ""))
	if str(root_node.get_meta("frame_set", "")) == frame_set and frame_name.begins_with(prefix) and frame_name.ends_with(suffix):
		return true
	for child: Node in root_node.get_children():
		if _has_frame_prefix(child, frame_set, prefix, suffix):
			return true
	return false


func _count_social_tab_nodes(root_node: Node) -> int:
	if root_node == null:
		return 0
	var action := str(root_node.get_meta("action", root_node.get_meta("social_friends_action", "")))
	var count := 1 if root_node.has_meta("social_friends_tab") or str(root_node.name) == "TabBar" or action.begins_with("tab:") else 0
	for child: Node in root_node.get_children():
		count += _count_social_tab_nodes(child)
	return count


func _framed_card_face_count(root_node: Node) -> int:
	if root_node == null:
		return 0
	var count := 1 if root_node.has_meta("social_friends_portrait") and _node_with_meta(root_node, "social_friends_card_face_portrait") != null and _has_frame_prefix(root_node, "card", "card_frame_", "_face.png") else 0
	for child: Node in root_node.get_children():
		count += _framed_card_face_count(child)
	return count


func _contained_centered_card_face_count(root_node: Node) -> int:
	if root_node == null:
		return 0
	var count := 0
	if root_node.has_meta("social_friends_portrait"):
		var face := _node_with_meta(root_node, "social_friends_card_face_portrait") as TextureRect
		var frame := _node_with_meta(root_node, "social_friends_portrait_frame") as TextureRect
		if _portrait_is_contained_and_centered(face, frame):
			count += 1
	for child: Node in root_node.get_children():
		count += _contained_centered_card_face_count(child)
	return count


func _portrait_is_contained_and_centered(face: TextureRect, frame: TextureRect) -> bool:
	if face == null or frame == null or face.texture == null:
		return false
	if face.expand_mode != TextureRect.EXPAND_IGNORE_SIZE:
		return false
	if face.stretch_mode != TextureRect.STRETCH_KEEP_ASPECT_CENTERED:
		return false
	var face_rect := face.get_global_rect()
	var frame_rect := frame.get_global_rect()
	if face_rect.size.x <= 0.0 or face_rect.size.y <= 0.0 or frame_rect.size.x <= 0.0 or frame_rect.size.y <= 0.0:
		return false
	var tolerance := 1.5
	if face_rect.position.x < frame_rect.position.x - tolerance or face_rect.position.y < frame_rect.position.y - tolerance:
		return false
	if face_rect.end.x > frame_rect.end.x + tolerance or face_rect.end.y > frame_rect.end.y + tolerance:
		return false
	var center_delta := face_rect.get_center() - frame_rect.get_center()
	if absf(center_delta.x) > tolerance or absf(center_delta.y) > tolerance:
		return false
	var width_ratio := face_rect.size.x / frame_rect.size.x
	var height_ratio := face_rect.size.y / frame_rect.size.y
	return width_ratio >= 0.78 and width_ratio <= 0.95 and height_ratio >= 0.78 and height_ratio <= 0.95


func _og_panel_frame_count(root_node: Node) -> int:
	if root_node == null:
		return 0
	var panel_frames := ["box_glass1.png", "myinfo_box.png", "myinfo_resource_box.png", "list_selectbox.png", "codebox.png", "friend_pop_1.png", "friend_pop_2.png"]
	var count := 1 if bool(root_node.get_meta("social_friends_og_panel", false)) and panel_frames.has(str(root_node.get_meta("frame_name", ""))) else 0
	for child: Node in root_node.get_children():
		count += _og_panel_frame_count(child)
	return count


func _only_actions(root_node: Node, allowed: Array[String]) -> bool:
	if root_node == null:
		return true
	var action := str(root_node.get_meta("social_friends_action", root_node.get_meta("action", "")))
	if action != "" and not allowed.has(action):
		return false
	for child: Node in root_node.get_children():
		if not _only_actions(child, allowed):
			return false
	return true


func _find_row(rows_value: Variant, key: String, value: String) -> Dictionary:
	if not (rows_value is Array):
		return {}
	for row_value: Variant in rows_value:
		if row_value is Dictionary:
			var row := row_value as Dictionary
			if str(row.get(key, "")) == value:
				return row
			if _safe_int(row.get(key, -999999)) == _safe_int(value):
				return row
	return {}


func _all_active_liked(rows_value: Variant) -> bool:
	if not (rows_value is Array):
		return false
	for row_value: Variant in rows_value:
		if row_value is Dictionary:
			var row := row_value as Dictionary
			if str(row.get("status", "active")) == "active" and not bool(row.get("didUseLike", false)):
				return false
	return true


func _safe_int(value: Variant, fallback := 0) -> int:
	if value is int:
		return value
	if value is float:
		return int(value)
	var text := str(value)
	return text.to_int() if text.is_valid_int() else fallback


func _as_dictionary(value: Variant) -> Dictionary:
	if value is Dictionary:
		return value as Dictionary
	return {}


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("[OK] ", message)
	else:
		push_error("[FAIL] %s" % message)
		_failures.append(message)


func _finish() -> void:
	if _failures.is_empty():
		print("SOCIAL_FRIENDS_SCENE_SMOKE_OK")
		quit(0)
	else:
		for failure: String in _failures:
			printerr("SOCIAL_FRIENDS_SCENE_SMOKE_FAIL: ", failure)
		quit(1)
