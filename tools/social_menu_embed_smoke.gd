extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const TEST_ONLINE_SOCIAL_MOCK_META := "codex_mock_online_social"

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var boot_state := root.get_node_or_null("GameState")
	if boot_state != null and boot_state.has_method("disable_social_online"):
		boot_state.set_meta("codex_disable_persistence", true)
		boot_state.call("disable_social_online", true)
		await process_frame

	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame

	var shortcut := menu.get_node_or_null("Canvas/HubLayer/SocialShortcut") as TextureButton
	_expect(shortcut != null, "Social shortcut exists on the hub")
	if shortcut != null:
		_expect(str(shortcut.get_meta("action", "")) == "show:social", "Social shortcut opens the Social screen")
		_expect(shortcut.get_node_or_null("Badge") != null, "Social shortcut badge node is generated")
		_expect(shortcut.tooltip_text.contains("Hearts ready"), "Social shortcut badge tooltip reports ready hearts")
		_expect(not shortcut.tooltip_text.to_lower().contains("online"), "Social shortcut badge remains local-only")

	menu.call("_show_screen", "social", false)
	await process_frame
	await process_frame

	_expect(str(menu.get("_current_screen")) == "social", "Main menu current screen is social")
	var host := menu.get_node_or_null("Canvas/ContentLayer/Screens/SocialMenu") as Control
	_expect(host != null, "Dynamic SocialMenu host exists")
	if host != null:
		_expect(host.visible, "Dynamic SocialMenu host is visible")
		_expect(bool(host.get_meta("social_menu_host", false)), "Dynamic SocialMenu host is marked")
		var host_position_before_refresh := host.position
		var social_scene := host.get_node_or_null("SocialFriendsScene") as Control
		_expect(social_scene != null, "Embedded SocialFriendsScene exists")
		if social_scene != null:
			var snapshot: Dictionary = social_scene.call("debug_social_friends_snapshot")
			_expect(bool(snapshot.get("embedded", false)), "SocialFriendsScene is configured as embedded")
			_expect(str(snapshot.get("active_tab", "")) == "online", "Embedded SocialFriendsScene opens directly on Online")
			_expect(_node_with_action(social_scene, "tab:online") != null, "Embedded SocialFriendsScene exposes Online tab action")
			_expect(_node_with_action(social_scene, "tab:friends") != null, "Embedded SocialFriendsScene exposes Bot Adventures tab action")
			_expect(_node_with_action(social_scene, "online_enable") != null, "Embedded default Online tab exposes opt-in")
			_expect(_node_with_action(social_scene, "tab:board") == null, "Embedded SocialFriendsScene hides legacy Board tab action")
			_expect(_node_with_action(social_scene, "tab:invite") == null, "Embedded SocialFriendsScene hides legacy Invite tab action")
			_expect(_node_with_action(social_scene, "tab:code") == null, "Embedded SocialFriendsScene hides legacy Code tab action")
			social_scene.call("debug_press_action", "tab:friends")
			await process_frame
			snapshot = social_scene.call("debug_social_friends_snapshot")
			_expect(str(snapshot.get("active_tab", "")) == "friends", "Embedded Bot Adventures tab can be selected")
			var bot_tab := _node_with_action(social_scene, "tab:friends")
			var bot_badge := _node_with_meta(bot_tab, "social_friends_tab_badge") as Label
			var shortcut_badge: Label = null
			if shortcut != null:
				shortcut_badge = shortcut.get_node_or_null("Badge") as Label
			_expect(bot_badge != null and shortcut_badge != null and bot_badge.text == shortcut_badge.text, "Bot Adventures tab badge matches the main Social shortcut")
			_expect(_node_with_action(social_scene, "friend_like_all") != null, "Embedded SocialFriendsScene exposes send-all hearts")
			_expect(_node_with_meta(social_scene, "social_friends_content_scroll") != null, "Embedded SocialFriendsScene owns its content scroll")
			_expect(_count_social_tab_nodes(social_scene) == 3, "Embedded SocialFriendsScene only has Friends and Online social tab nodes")
			_expect(_og_panel_frame_count(social_scene) >= 4, "Embedded SocialFriendsScene preserves OG texture-backed panels")
			_expect(_is_og_button(_node_with_action(social_scene, "friend_like_all")), "Embedded send-all hearts is a texture-backed OG button")
			_expect(_is_og_button(_node_with_action(social_scene, "friend_info:FR-1001")), "Embedded friend info is a texture-backed OG button")
			_expect(_framed_card_face_count(social_scene) >= 3, "Embedded friend rows preserve OG framed card faces")
			var scene_rect_before := Rect2(social_scene.position, social_scene.size)
			var tab_bar := social_scene.find_child("TabBar", true, false) as Control
			var tab_bar_height := tab_bar.size.y if tab_bar != null else 0.0
			var tab_button_heights := _tab_button_heights(social_scene)
			social_scene.call("debug_press_action", "friend_info:FR-1001")
			await process_frame
			var popup := _node_with_meta(social_scene, "social_friends_profile_popup")
			_expect(popup != null and _only_actions(popup, ["friend_popup_close"]), "Embedded profile popup is view-only except close")
			_expect(popup != null and _has_frame(popup, "common", "box_glass1.png"), "Embedded profile popup keeps OG glass body texture")
			menu.call("_refresh_social_menu")
			await process_frame
			_expect(Rect2(social_scene.position, social_scene.size) == scene_rect_before, "Friend sub-actions do not resize the embedded Social scene")
			if tab_bar != null:
				_expect(tab_bar.size.y == tab_bar_height, "Friend sub-actions do not stretch the Social tab bar")
			_expect(_tab_button_heights(social_scene) == tab_button_heights, "Friend sub-actions do not resize Social tab buttons")
			for action in ["friend_popup_close", "social_daily_info"]:
				social_scene.call("debug_press_action", action)
				await process_frame
				menu.call("_refresh_social_menu")
				await process_frame
				_expect(Rect2(social_scene.position, social_scene.size) == scene_rect_before, "%s refresh keeps embedded Social scene stable" % action)
				if tab_bar != null:
					_expect(tab_bar.size.y == tab_bar_height, "%s refresh keeps the Social tab bar height stable" % action)
				_expect(_tab_button_heights(social_scene) == tab_button_heights, "%s refresh keeps Social tab button heights stable" % action)
		menu.call("_refresh_social_menu")
		await process_frame
		_expect(host.position == host_position_before_refresh, "Refreshing Social menu preserves the tall-screen host position")
		menu.call("_on_social_state_changed")
		await process_frame
		_expect(host.position == host_position_before_refresh, "Social state refresh does not make the menu jump")

	_expect(bool(menu.call("_trigger_back_navigation")), "Bottom/back navigation handles Social screen")
	await process_frame
	_expect(str(menu.get("_current_screen")) == "main", "Bottom/back from Social returns to main")

	var state := root.get_node_or_null("GameState")
	if state != null and state.has_method("enable_social_online"):
		state.set_meta("codex_disable_persistence", true)
		state.set_meta(TEST_ONLINE_SOCIAL_MOCK_META, true)
		state.call("disable_social_online", true)
		await process_frame
		state.call("enable_social_online")
		await _settle_online_state(state)
		menu.call("_show_screen", "social", false)
		await process_frame
		await process_frame
		var online_host := menu.get_node_or_null("Canvas/ContentLayer/Screens/SocialMenu") as Control
		var online_social_scene := online_host.get_node_or_null("SocialFriendsScene") as Control if online_host != null else null
		_expect(online_social_scene != null, "Embedded Social scene is available after Online setup")
		if online_social_scene != null:
			online_social_scene.call("debug_select_tab", "online")
			await process_frame
			online_social_scene.call("debug_press_action", "online_add_friend_toggle")
			await process_frame
			var online_input := _node_with_meta(online_social_scene, "social_friends_online_friend_code_input") as LineEdit
			_expect(online_input != null, "Embedded Online add-friend panel exposes friend-code input")
			if online_input != null:
				_expect(not _has_forwarded_scroll_method(online_input, &"_on_forwarded_touch_scroll_gui_input"), "Main menu touch prep does not forward embedded Online friend-code input")
				online_input.grab_focus()
				await process_frame
				state.emit_signal("social_online_state_changed")
				await process_frame
				menu.call("_refresh_social_menu")
				await process_frame
				var focused_input := _node_with_meta(online_social_scene, "social_friends_online_friend_code_input") as LineEdit
				_expect(focused_input == online_input and focused_input.has_focus(), "Embedded Online friend-code input survives parent Social refresh while focused")
				menu.call("_on_menu_live_refresh_timer_timeout")
				await process_frame
				focused_input = _node_with_meta(online_social_scene, "social_friends_online_friend_code_input") as LineEdit
				_expect(focused_input == online_input and focused_input.has_focus(), "Embedded Online friend-code input survives the parent live refresh timer")
				online_input.text = "SS-EMBED1"
				online_input.emit_signal("text_changed", "SS-EMBED1")
				var send_button := _node_with_action(online_social_scene, "online_invite_send") as BaseButton
				_expect(send_button != null and not send_button.disabled, "Embedded Online friend-code typing enables Send Invite without refresh")
		_seed_mailbox_fixture(state)
		menu.set("_update_available", true)
		menu.call("_show_screen", "gift", false)
		await process_frame
		await process_frame
		_expect(str(menu.get("_current_screen")) == "gift", "Gift shortcut screen is rebuilt as Mailbox")
		var mailbox_summary := _node_with_meta(menu, "mailbox_summary")
		var counts_label := _node_named(mailbox_summary, "Counts") as Label
		_expect(counts_label != null and counts_label.text == "ACTION 3   UNREAD 1", "Mailbox summary counts visible actions, update notice, and unread activity")
		var gift_shortcut := menu.get_node_or_null("Canvas/HubLayer/GiftShortcut") as Control
		var gift_badge: Label = null
		if gift_shortcut != null:
			gift_badge = gift_shortcut.get_node_or_null("Badge") as Label
		_expect(gift_badge != null and gift_badge.visible and gift_badge.text == "4", "Mailbox shortcut badge matches visible Mailbox count")
		_expect(_node_with_meta_value(menu, "mailbox_section_header", "action") != null, "Mailbox renders an action-needed section")
		_expect(_node_with_meta_value(menu, "mailbox_section_header", "new") != null, "Mailbox renders a new-activity section")
		_expect(_node_with_meta_value(menu, "mailbox_section_header", "history") != null, "Mailbox renders a history section")
		var history_header := _node_with_meta_value(menu, "mailbox_section_header", "history")
		_expect(history_header != null and not bool(history_header.get_meta("mailbox_history_expanded", true)), "Mailbox history starts collapsed")
		_expect(_node_with_action(menu, "ui:mailbox_history_toggle") != null, "Mailbox history exposes an open/close toggle")
		_expect(_node_with_meta_value(menu, "mailbox_row_id", "mock_activity_read") == null, "Collapsed mailbox history hides read rows")
		_expect(_node_with_action(menu, "ui:gift_claim:0") == null, "Mailbox removes old repeatable gift claim rows")
		_expect(_node_with_action(menu, "ui:mailbox_mark_all_read") != null, "Mailbox exposes mark-all-read action")
		_expect(_node_with_action(menu, "ui:mailbox_mark_read:mock_activity_1") != null, "Mailbox renders online activity rows")
		_expect(_node_with_action(menu, "ui:mailbox_claim_hearts") != null, "Mailbox renders online heart gift claim action")
		_expect(_node_with_action(menu, "ui:mailbox_invite_accept:FRMAIL7") != null, "Mailbox renders invite accept action")
		_expect(_node_with_action(menu, "ui:mailbox_invite_deny:FRMAIL7") != null, "Mailbox renders invite deny action")
		_expect(_node_with_action(menu, "ui:mailbox_open_profile:FRMAIL7") != null, "Mailbox renders profile action for actor rows")
		_expect(_node_with_action(menu, "ui:mailbox_open_notice") != null, "Mailbox renders update Notice action")
		_expect(_node_with_meta_value(menu, "mailbox_icon_kind", "heart_gift") != null, "Mailbox heart rows use a heart reward icon")
		_expect(_node_with_meta_value(menu, "mailbox_icon_kind", "player_face") != null, "Mailbox invite rows use a player face icon when leader data exists")
		var read_button := _node_with_action(menu, "ui:mailbox_mark_read:mock_activity_1") as BaseButton
		if read_button != null:
			read_button.emit_signal("pressed")
			await process_frame
		mailbox_summary = _node_with_meta(menu, "mailbox_summary")
		counts_label = _node_named(mailbox_summary, "Counts") as Label
		_expect(counts_label != null and counts_label.text == "ACTION 3   UNREAD 0", "Mailbox read action refreshes visible unread count")
		_expect(_node_with_action(menu, "ui:mailbox_mark_read:mock_activity_1") == null, "Read mailbox activity leaves the new-activity section")
		var history_toggle := _node_with_action(menu, "ui:mailbox_history_toggle") as BaseButton
		if history_toggle != null:
			history_toggle.emit_signal("pressed")
			await process_frame
		history_header = _node_with_meta_value(menu, "mailbox_section_header", "history")
		_expect(history_header != null and bool(history_header.get_meta("mailbox_history_expanded", false)), "Mailbox history opens from its toggle")
		_expect(_node_with_meta_value(menu, "mailbox_row_id", "mock_activity_read") != null, "Expanded mailbox history renders read rows")
		state.remove_meta(TEST_ONLINE_SOCIAL_MOCK_META)

	if is_instance_valid(menu):
		menu.queue_free()
	await process_frame
	_finish()


func _settle_online_state(state: Node) -> void:
	for _index: int in range(20):
		await process_frame
		if state.has_method("get_social_online_snapshot"):
			var snapshot: Dictionary = state.call("get_social_online_snapshot")
			if not bool(snapshot.get("loading", false)):
				return


func _seed_mailbox_fixture(state: Node) -> void:
	var cache: Dictionary = {}
	var cache_variant: Variant = state.get("_online_social_cache")
	if cache_variant is Dictionary:
		cache = (cache_variant as Dictionary).duplicate(true)
	cache["claimable_gift_count"] = 2
	cache["incoming_requests"] = [{
		"frCode": "FR-MAIL-7",
		"friend_code": "FR-MAIL-7",
		"nick": "Mailbox Friend",
		"name": "Mailbox Friend",
		"level": 27,
		"leaderCard": 128,
		"profile_avatar_catalog_id": 128,
		"status": "incoming",
		"date": "today",
	}]
	cache["activity_feed"] = [
		{
			"id": "mock_activity_1",
			"event_type": "heart_received",
			"title": "Mailbox Friend sent a heart",
			"body": "A heart is waiting in your social gifts.",
			"date": "recent",
			"actor": {
				"frCode": "FR-MAIL-7",
				"friend_code": "FR-MAIL-7",
				"nick": "Mailbox Friend",
				"leaderCard": 128,
				"profile_avatar_catalog_id": 128,
			},
			"payload": {"friend_code": "FR-MAIL-7"},
		},
		{
			"id": "mock_activity_read",
			"event_type": "account_created",
			"title": "Online profile created",
			"body": "Your online friend code is ready.",
			"date": "old",
			"actor": {},
			"payload": {},
		},
	]
	cache["mailbox_read_ids"] = {"mock_activity_read": true}
	cache["last_sync_unix"] = int(Time.get_unix_time_from_system())
	state.set("_online_social_cache", cache)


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


func _node_with_meta_value(root_node: Node, key: String, value: String) -> Node:
	if root_node == null:
		return null
	if root_node.has_meta(key) and str(root_node.get_meta(key)) == value:
		return root_node
	for child: Node in root_node.get_children():
		var found := _node_with_meta_value(child, key, value)
		if found != null:
			return found
	return null


func _node_named(root_node: Node, node_name: String) -> Node:
	if root_node == null:
		return null
	if str(root_node.name) == node_name:
		return root_node
	for child: Node in root_node.get_children():
		var found := _node_named(child, node_name)
		if found != null:
			return found
	return null


func _has_forwarded_scroll_method(control: Control, method_name: StringName) -> bool:
	if control == null:
		return false
	for connection: Dictionary in control.gui_input.get_connections():
		var callable: Callable = connection.get("callable", Callable())
		if callable.get_method() == method_name:
			return true
	return false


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


func _tab_button_heights(root_node: Node) -> Dictionary:
	var heights := {}
	for tab_id: String in ["friends", "online"]:
		var button := _node_with_action(root_node, "tab:%s" % tab_id) as Control
		if button != null:
			heights[tab_id] = button.size.y
	return heights


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("[OK] ", message)
	else:
		push_error("[FAIL] %s" % message)
		_failures.append(message)


func _finish() -> void:
	if _failures.is_empty():
		print("SOCIAL_MENU_EMBED_SMOKE_OK")
		quit(0)
	else:
		for failure: String in _failures:
			printerr("SOCIAL_MENU_EMBED_SMOKE_FAIL: ", failure)
		quit(1)
