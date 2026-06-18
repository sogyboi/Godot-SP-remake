extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")
const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const TEST_DISABLE_SAVE_META := "codex_disable_persistence"

var _failures: Array[String] = []
var _state: Node
var _created_state := false
var _original_profile: Dictionary = {}
var _had_disable_save_meta := false
var _original_disable_save_meta: Variant = false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_state = _get_or_create_game_state()
	await _settle_frames(2)
	_original_profile = _profile_snapshot()
	_seed_debug_profile(false)

	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(3)

	menu.call("_show_screen", "option", false)
	await _settle_frames(2)
	var panel := _debug_panel(menu)
	if panel == null:
		_fail("Option DebugToolsPanel was not generated.")
	else:
		_expect(not panel.visible, "DebugToolsPanel should be hidden while ALPHA DEBUG is off.")

	_state.call("set_debug_tools_enabled", true)
	menu.call("_show_screen", "option", false)
	await _settle_frames(2)
	panel = _debug_panel(menu)
	_expect(panel != null and panel.visible, "DebugToolsPanel should be visible while ALPHA DEBUG is on.")
	_check_debug_panel_controls(menu, panel)
	_check_currency_tools(menu, panel)
	_check_account_tools()
	_check_energy_box_ticket_tools()
	_check_reset_tools()
	_check_mission_tools()
	_check_save_safety_tools()

	root.remove_child(menu)
	menu.queue_free()
	_restore_state()

	if _failures.is_empty():
		print("OPTION_DEBUG_TOOLS_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	quit(1)


func _get_or_create_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		_had_disable_save_meta = existing.has_meta(TEST_DISABLE_SAVE_META)
		_original_disable_save_meta = existing.get_meta(TEST_DISABLE_SAVE_META, false)
		existing.set_meta(TEST_DISABLE_SAVE_META, true)
		return existing
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta(TEST_DISABLE_SAVE_META, true)
	root.add_child(game_state)
	_created_state = true
	return game_state


func _seed_debug_profile(enabled: bool) -> void:
	var profile := _state.call("_sanitize_player_profile", {}) as Dictionary
	profile["username"] = "Option Debug Tester"
	profile["profile_setup_complete"] = true
	profile["profile_picture_path"] = "res://ref/sprites/qb_t_288.png"
	profile["music_enabled"] = false
	profile["sound_enabled"] = false
	profile["level"] = 1
	profile["exp"] = 0
	profile["exp_to_next"] = 120
	profile["account_levelup_seen_level"] = 1
	profile["pending_account_levelup_notice"] = {}
	profile["debug_tools_enabled"] = enabled
	_state.set("player_profile", profile)
	if _state.has_method("refresh_time_gated_profile_state"):
		_state.call("refresh_time_gated_profile_state", false, false)


func _check_debug_panel_controls(menu: Node, panel: Control) -> void:
	if panel == null:
		return
	var input := panel.get_node_or_null("AmountRow/AmountInput") as LineEdit
	_expect(input != null, "Debug amount LineEdit is missing.")
	for preset_index: int in range(5):
		var button := panel.get_node_or_null("AmountRow/Preset%d" % preset_index) as TextureButton
		_expect(button != null, "Debug amount preset %d is missing." % preset_index)
	_expect(_panel_has_action(panel, "ui:option_debug_tool:compact_repair_save"), "Compact/Repair Save debug action is missing.")
	if input != null:
		input.text = "1234"
		menu.call("_on_option_debug_amount_text_changed", input.text)
		_expect(int(menu.call("_option_debug_amount")) == 1234, "Exact amount input did not update the debug amount.")


func _check_currency_tools(menu: Node, panel: Control) -> void:
	if menu == null:
		return
	menu.call("_set_option_debug_amount", 100)
	menu.call("_run_option_debug_counter", "gold", "add")
	_expect_int("gold", 100, "Gold +100 debug action failed.")
	menu.call("_set_option_debug_amount", 999999)
	menu.call("_run_option_debug_counter", "gems", "set")
	_expect_int("gems", 999999, "Gems set debug action failed.")
	menu.call("_set_option_debug_amount", 1234)
	menu.call("_run_option_debug_counter", "friend_point", "set")
	_expect_int("friend_point", 1234, "Friend Point exact set debug action failed.")
	if panel != null:
		var gem_value := panel.get_node_or_null("Counter_gems/Value") as Label
		_expect(gem_value == null or gem_value.text == "999,999", "Gems debug row did not show the formatted value.")


func _check_account_tools() -> void:
	_seed_debug_profile(true)
	_expect_ok(_state.call("debug_add_account_exp", 365), "Add EXP debug helper failed.")
	var profile := _profile_snapshot()
	_expect(int(profile.get("level", 0)) > 1, "Debug EXP did not use the real level-up path.")
	var pending := _dict_from(profile.get("pending_account_levelup_notice", {}))
	_expect(not pending.is_empty(), "Debug EXP did not queue a level-up notice.")
	var exp_gains := _dict_from(pending.get("stamina_cap_gains", {}))
	_expect(int(exp_gains.get("quest", 0)) > 0, "Debug EXP level-up did not queue quest EN cap gains.")
	_expect_ok(_state.call("debug_set_account_level", 10), "Set level debug helper failed.")
	profile = _profile_snapshot()
	_expect(int(profile.get("level", 0)) == 10, "Set level did not update level.")
	_expect(int(profile.get("exp", -1)) == 0, "Set level did not reset EXP.")
	_expect(int(profile.get("exp_to_next", 0)) == 480, "Set level did not refresh exp_to_next.")
	var stamina_snapshot: Dictionary = _state.call("get_stamina_snapshot")
	var quest_stamina := _dict_from(stamina_snapshot.get("quest", {}))
	_expect(int(quest_stamina.get("max", 0)) == 39, "Set level did not recalculate quest EN cap.")
	_expect_ok(_state.call("debug_clear_account_levelup_notice"), "Clear level-up notice debug helper failed.")
	profile = _profile_snapshot()
	_expect(_dict_from(profile.get("pending_account_levelup_notice", {})).is_empty(), "Clear notice did not remove pending level-up data.")


func _check_energy_box_ticket_tools() -> void:
	var profile := _profile_snapshot()
	var gold_before := int(profile.get("gold", 0))
	_expect_ok(_state.call("debug_refill_entry_item", "wine", 25), "Wine refill failed.")
	_expect_int("wine", 25, "Wine refill did not use the requested amount.")
	_expect_ok(_state.call("debug_set_daily_key_cap", 7), "Daily key cap set failed.")
	_expect_ok(_state.call("debug_refill_entry_item", "daily_key", 0), "Daily key refill failed.")
	_expect_int("daily_key_cap", 7, "Daily key cap did not update.")
	_expect_int("daily_key", 7, "Daily key refill did not use the cap.")
	_expect_ok(_state.call("debug_refill_entry_item", "battle_wine", 14), "Battle wine refill failed.")
	_expect_ok(_state.call("debug_refill_entry_item", "hell_wine", 15), "Hell wine refill failed.")
	_expect_int("battle_wine", 14, "Battle wine refill did not update.")
	_expect_int("hell_wine", 15, "Hell wine refill did not update.")
	_expect_int("gold", gold_before, "Energy tools mutated gold.")

	for key in ["random_box", "super_random_box", "gold_ticket", "platinum_ticket", "item_ticket", "attendance_tickets"]:
		_expect_ok(_state.call("debug_apply_profile_counter", key, "set", 3), "%s set failed." % key)
		_expect_int(key, 3, "%s set did not update only the intended counter." % key)
	_expect_ok(_state.call("debug_apply_super_random_keys", "set", 2), "Super random keys set failed.")
	var keys := _profile_snapshot().get("super_random_keys", []) as Array
	_expect(keys.size() == 6, "Super random keys should keep six slots.")
	for value: Variant in keys:
		_expect(int(value) == 2, "Super random keys did not set every key slot.")


func _check_reset_tools() -> void:
	var profile := _profile_snapshot()
	profile["daily_dungeon_state"] = {
		"selected_route_id": "easy_gold",
		"selected_tier": 1,
		"boost_enabled": true,
		"daily_reset_stamp": "stamp",
		"daily_clears": 4,
		"daily_boosts_used": 2,
		"routes": {"easy_gold": {"daily_clears": 3, "daily_boosts_used": 1}},
	}
	profile["attendance_state"] = {"last_claim_reset_stamp": "stamp", "current_day": 5, "total_claims": 5}
	profile["daily_roulette_state"] = {"last_spin_reset_stamp": "stamp", "pending_spin": {"reward_number": 1, "reset_stamp": "stamp"}}
	profile["shop_free_claimed"] = true
	profile["shop_free_claim_reset_stamp"] = "stamp"
	profile["battle_reward_state"] = {"daily_participation_count": 3, "daily_claimed": true, "weekly_matches": 8, "weekly_wins": 4, "weekly_claimed": true}
	profile["hellgate_reward_state"] = {"daily_participation_count": 2, "daily_claimed": true, "weekly_clears": 5, "weekly_claimed": true, "max_gate_index": 4}
	profile["worldboss_raid_state"] = {"selected_mode": "raid", "selected_friend_code": "FR-1004", "worldboss_attempts": 0, "raid_attempts": 0, "bossraid_attempts": 0, "active_attempts": {"raid": true}}
	_state.set("player_profile", profile)

	_expect_ok(_state.call("debug_run_state_tool", "daily_dungeon_reset"), "Daily dungeon reset failed.")
	var daily_state := _dict_from(_profile_snapshot().get("daily_dungeon_state", {}))
	_expect(int(daily_state.get("daily_clears", -1)) == 0, "Daily dungeon clears did not reset.")
	_expect(int(daily_state.get("daily_boosts_used", -1)) == 0, "Daily dungeon boosts did not reset.")
	_expect_ok(_state.call("debug_run_state_tool", "attendance_reset"), "Attendance reset failed.")
	profile = _profile_snapshot()
	var attendance := _dict_from(profile.get("attendance_state", {}))
	_expect(str(attendance.get("last_claim_reset_stamp", "")) == "", "Attendance claim stamp did not clear.")
	_expect(not bool(profile.get("shop_free_claimed", true)), "Attendance reset should clear shop-free claim too.")
	_expect_ok(_state.call("debug_run_state_tool", "roulette_reset"), "Roulette reset failed.")
	_expect(_dict_from(_dict_from(_profile_snapshot().get("daily_roulette_state", {})).get("pending_spin", {})).is_empty(), "Roulette pending spin did not clear.")
	_expect_ok(_state.call("debug_run_state_tool", "shop_free_reset"), "Shop free reset failed.")
	_expect(not bool(_profile_snapshot().get("shop_free_claimed", true)), "Shop free claim did not clear.")
	_expect_ok(_state.call("debug_run_state_tool", "battle_daily_reset"), "Battle daily reset failed.")
	var battle_state := _dict_from(_profile_snapshot().get("battle_reward_state", {}))
	_expect(int(battle_state.get("daily_participation_count", -1)) == 0 and not bool(battle_state.get("daily_claimed", true)), "Battle daily state did not reset.")
	_expect_ok(_state.call("debug_run_state_tool", "hellgate_daily_reset"), "Hellgate daily reset failed.")
	var hell_state := _dict_from(_profile_snapshot().get("hellgate_reward_state", {}))
	_expect(int(hell_state.get("daily_participation_count", -1)) == 0 and not bool(hell_state.get("daily_claimed", true)), "Hellgate daily state did not reset.")
	_expect_ok(_state.call("debug_run_state_tool", "worldboss_daily_reset"), "Worldboss daily reset failed.")
	var world_state := _dict_from(_profile_snapshot().get("worldboss_raid_state", {}))
	_expect(str(world_state.get("selected_mode", "")) == "raid", "Worldboss reset did not preserve selected mode.")
	_expect(_dict_from(world_state.get("active_attempts", {})).is_empty(), "Worldboss active attempts did not reset.")
	_expect_ok(_state.call("debug_run_state_tool", "social_advance_day"), "Social debug day advance failed.")
	_expect_ok(_state.call("debug_run_state_tool", "social_reset_day"), "Social debug day reset failed.")


func _check_mission_tools() -> void:
	_expect_ok(_state.call("debug_run_state_tool", "mission_clear_claims"), "Mission clear claims failed.")
	_expect_ok(_state.call("debug_run_state_tool", "daily_mission_claimable"), "Daily mission force failed.")
	var daily_snapshot := _dict_from(_state.call("get_daily_mission_snapshot"))
	_expect(int(daily_snapshot.get("claimable_count", 0)) > 0, "Daily mission force did not create a claimable reward.")
	_expect_ok(_state.call("debug_run_state_tool", "weekly_mission_claimable"), "Weekly mission force failed.")
	var weekly_snapshot := _dict_from(_state.call("get_weekly_mission_snapshot"))
	_expect(int(weekly_snapshot.get("claimable_count", 0)) > 0, "Weekly mission force did not create a claimable reward.")
	_expect_ok(_state.call("debug_run_state_tool", "mission_clear_claims"), "Mission clear claims before complete-all failed.")
	_expect_ok(_state.call("debug_run_state_tool", "daily_mission_complete_all"), "Daily complete-all toggle failed.")
	daily_snapshot = _dict_from(_state.call("get_daily_mission_snapshot"))
	_expect(bool(daily_snapshot.get("completion_available", false)), "Daily complete-all was not made available.")
	_expect_ok(_state.call("debug_run_state_tool", "weekly_mission_complete_all"), "Weekly complete-all toggle failed.")
	weekly_snapshot = _dict_from(_state.call("get_weekly_mission_snapshot"))
	_expect(bool(weekly_snapshot.get("completion_available", false)), "Weekly complete-all was not made available.")


func _check_save_safety_tools() -> void:
	_expect_ok(_state.call("debug_apply_profile_counter", "gold", "set", 1234), "Gold setup before debug snapshot failed.")
	_expect_ok(_state.call("debug_run_state_tool", "debug_snapshot_export"), "Debug snapshot export failed.")
	_expect_ok(_state.call("debug_apply_profile_counter", "gold", "set", 55), "Gold mutation before restore failed.")
	_expect_int("gold", 55, "Gold did not mutate before restore.")
	_expect_ok(_state.call("debug_run_state_tool", "debug_snapshot_restore"), "Debug snapshot restore failed.")
	_expect_int("gold", 1234, "Debug snapshot restore did not restore gold.")
	_expect_ok(_state.call("debug_run_state_tool", "fresh_account_reset"), "Fresh account reset failed.")
	var profile := _profile_snapshot()
	_expect(int(profile.get("level", 0)) == 1, "Fresh reset did not restore level 1.")
	_expect(bool(profile.get("debug_tools_enabled", false)), "Fresh reset should leave debug tools enabled.")
	var snapshot := _dict_from(_state.call("get_debug_tools_snapshot"))
	var recent := snapshot.get("recent_actions", []) as Array
	_expect(recent.size() > 0 and recent.size() <= 8, "Recent debug action log should keep the latest 8 session actions.")


func _debug_panel(menu: Node) -> Control:
	return menu.get_node_or_null("Canvas/ContentLayer/Screens/OptionMenu/RecoveredLayout/Scroll/Content/DebugToolsPanel") as Control


func _panel_has_action(node: Node, action: String) -> bool:
	if node == null:
		return false
	if str(node.get_meta("action", "")) == action:
		return true
	for child in node.get_children():
		if _panel_has_action(child, action):
			return true
	return false


func _expect_ok(result_variant: Variant, scope: String) -> Dictionary:
	var result := _dict_from(result_variant)
	if not bool(result.get("ok", false)):
		_fail("%s Result: %s" % [scope, str(result)])
	return result


func _expect_int(key: String, expected: int, scope: String) -> void:
	var profile := _profile_snapshot()
	var actual := int(profile.get(key, -999999))
	if actual != expected:
		_fail("%s Expected %s=%d, got %d." % [scope, key, expected, actual])


func _profile_snapshot() -> Dictionary:
	if _state != null and _state.has_method("get_player_profile_snapshot"):
		return (_state.call("get_player_profile_snapshot") as Dictionary).duplicate(true)
	if _state != null:
		return (_state.get("player_profile") as Dictionary).duplicate(true)
	return {}


func _restore_state() -> void:
	if _state == null:
		return
	if not _original_profile.is_empty():
		_state.set("player_profile", _original_profile.duplicate(true))
	if _created_state and is_instance_valid(_state):
		root.remove_child(_state)
		_state.queue_free()
	elif is_instance_valid(_state):
		if _had_disable_save_meta:
			_state.set_meta(TEST_DISABLE_SAVE_META, _original_disable_save_meta)
		else:
			_state.remove_meta(TEST_DISABLE_SAVE_META)


func _settle_frames(count: int) -> void:
	for _index in range(count):
		await process_frame


func _dict_from(value: Variant) -> Dictionary:
	return value as Dictionary if value is Dictionary else {}


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	_failures.append(message)
