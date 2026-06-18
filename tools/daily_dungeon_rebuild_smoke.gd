extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	create_timer(45.0).timeout.connect(_watchdog_timeout)
	call_deferred("_run")


func _watchdog_timeout() -> void:
	push_error("FAIL: Daily Dungeon smoke watchdog timed out")
	print("DAILY_DUNGEON_REBUILD_SMOKE_TIMEOUT")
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


func _run() -> void:
	var game_state := _get_or_create_game_state()
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	await process_frame

	menu.call("_show_screen", "daily")
	menu.call("_refresh_daily_menu")
	await process_frame

	_check_menu_layout(menu)
	await _check_route_controls(menu, game_state)
	_check_battle_configs(game_state)
	_check_progression(game_state)
	_check_reset_preserves_mastery(game_state)
	_check_unboosted_zero_key_entry(game_state)
	await _check_seeded_visual_states(menu, game_state)
	_check_menu_text_bounds(menu)

	if is_instance_valid(menu):
		menu.queue_free()
	await process_frame

	if _failures.is_empty():
		print("DAILY_DUNGEON_REBUILD_SMOKE_OK")
		quit(0)
	else:
		for failure: String in _failures:
			push_error("FAIL: %s" % failure)
		print("DAILY_DUNGEON_REBUILD_SMOKE_FAIL")
		quit(1)


func _check_menu_layout(menu: Node) -> void:
	var daily_root := _node(menu, "Canvas/ContentLayer/Screens/DailyMenu/RecoveredLayout/Scroll/Content/DailyRoot") as Control
	_expect(daily_root != null and daily_root.visible, "DailyRoot exists and is visible")
	for node_path: String in [
		"HeroPanel",
		"RouteRail",
		"DetailPanel",
		"RewardStrip",
		"FooterPanel",
	]:
		_expect(_node(daily_root, node_path) != null, "%s exists" % node_path)
	for route_index: int in range(4):
		var route_button := _node(daily_root, "RouteRail/RouteButton%d" % route_index) as TextureButton
		_expect(route_button != null, "route button %d exists" % route_index)
		if route_button != null:
			_expect(str(route_button.get_meta("action", "")) == "ui:daily_route:%d" % route_index, "route button %d keeps action route" % route_index)
			_expect(_label_is_non_tiny(route_button, "Text", 4), "route button %d has a readable route label" % route_index)
			_expect(_label_text(route_button, "Meta").begins_with("BEST"), "route button %d has best/mastery metadata" % route_index)
			_expect(_label_is_non_tiny(route_button, "Meta", 6), "route button %d has readable best/mastery metadata" % route_index)
			_expect(_shade_is_visible(route_button, "Shade"), "route button %d has a visible contrast shade" % route_index)
	var enter_button := _node(daily_root, "DetailPanel/EnterButton") as TextureButton
	_expect(enter_button != null and not enter_button.disabled, "Daily Dungeon enter button is always available")
	var boost_button := _node(daily_root, "DetailPanel/BoostButton") as TextureButton
	_expect(boost_button != null, "boost toggle exists")
	_expect(_label_text(daily_root, "DetailPanel/TierDown/Text") == "-", "tier down button is labeled")
	_expect(_label_text(daily_root, "DetailPanel/TierLabel").begins_with("TIER"), "tier label is centered between step buttons")
	_expect(_label_text(daily_root, "DetailPanel/TierUp/Text") == "+", "tier up button is labeled")
	_expect(_label_text(daily_root, "DetailPanel/TierHint").begins_with("BEST"), "best tier is shown separately")
	_expect(_label_is_non_tiny(daily_root, "DetailPanel/TierDown/Text", 1), "tier down [-] label is readable")
	_expect(_label_is_non_tiny(daily_root, "DetailPanel/TierLabel", 4), "tier TIER label is readable")
	_expect(_label_is_non_tiny(daily_root, "DetailPanel/TierUp/Text", 1), "tier up [+] label is readable")
	_expect(_label_is_non_tiny(daily_root, "DetailPanel/TierHint", 4), "tier BEST label is readable")
	for slot_index: int in range(4):
		_expect(_label_is_non_tiny(daily_root, "RewardStrip/RewardSlot%d/Label" % slot_index, 3), "reward slot %d has a readable meaning label" % slot_index)
		_expect(_label_is_non_tiny(daily_root, "RewardStrip/RewardSlot%d/Meta" % slot_index, 3), "reward slot %d has a readable meaning meta line" % slot_index)


func _check_route_controls(menu: Node, game_state: Node) -> void:
	var route_button := _node(menu, "Canvas/ContentLayer/Screens/DailyMenu/RecoveredLayout/Scroll/Content/DailyRoot/RouteRail/RouteButton3") as TextureButton
	_expect(route_button != null, "chaos route button exists for pressed-signal smoke")
	if route_button != null:
		route_button.emit_signal("pressed")
	await process_frame
	await process_frame
	var snapshot: Dictionary = game_state.get_daily_dungeon_snapshot() if game_state.has_method("get_daily_dungeon_snapshot") else {}
	_expect(str(snapshot.get("selected_route_id", "")) == "chaos_mixed", "route button updates selected Daily Dungeon route")

	if game_state.has_method("set_daily_dungeon_selection"):
		game_state.set_daily_dungeon_selection("chaos_mixed", 99, true)
	snapshot = game_state.get_daily_dungeon_snapshot() if game_state.has_method("get_daily_dungeon_snapshot") else {}
	_expect(int(snapshot.get("selected_tier", 0)) == 1, "tier selection clamps to best tier + 1")

	var profile: Dictionary = game_state.get("player_profile")
	profile["daily_key"] = 0
	game_state.set("player_profile", profile)
	if game_state.has_method("set_daily_dungeon_selection"):
		game_state.set_daily_dungeon_selection("chaos_mixed", 1, true)
	menu.call("_refresh_daily_menu")
	await process_frame
	var boost_button := _node(menu, "Canvas/ContentLayer/Screens/DailyMenu/RecoveredLayout/Scroll/Content/DailyRoot/DetailPanel/BoostButton") as TextureButton
	var enter_button := _node(menu, "Canvas/ContentLayer/Screens/DailyMenu/RecoveredLayout/Scroll/Content/DailyRoot/DetailPanel/EnterButton") as TextureButton
	var daily_root := _node(menu, "Canvas/ContentLayer/Screens/DailyMenu/RecoveredLayout/Scroll/Content/DailyRoot")
	var zero_key_copy := _visible_label_texts(daily_root)
	_expect(boost_button != null and boost_button.disabled, "boost toggle disables when no keys remain")
	_expect(_label_text(daily_root, "HeroPanel/BoostStatus") == "NO BOOST KEYS", "zero-key state says no boost keys")
	_expect(_label_text(boost_button, "Text") == "NO BOOST KEYS", "zero-key boost button says no boost keys")
	_expect(_label_text(daily_root, "RewardStrip/RewardHint").find("NO BOOST KEYS") >= 0, "zero-key reward hint says no boost keys")
	_expect(not _texts_include_any(zero_key_copy, ["BOOST AVAILABLE", "BOOST CHEST ACTIVE", "BOOST CHEST OPTIONAL", "BOOST ON", "USE BOOST", "ENTER + BOOST"]), "zero-key state has no stale boost-available copy")
	_expect(enter_button != null and not enter_button.disabled, "enter stays available with zero keys")
	var party_power := int((game_state.get_daily_dungeon_snapshot() if game_state.has_method("get_daily_dungeon_snapshot") else {}).get("party_power", 0))
	if party_power <= 0:
		_expect(_label_text(daily_root, "FooterPanel/PartyTitle") == "PARTY MISSING", "empty party state is explicit")
		_expect(_label_text(daily_root, "FooterPanel/PartyStats") == "SET PARTY FIRST", "empty party CTA is explicit")
		_expect(_label_text(enter_button, "Text") == "SET PARTY", "enter routes to party setup when party is missing")
		_expect(_label_text(daily_root, "FooterPanel/PartyHint").to_upper().find("PARTY") >= 0, "empty party hint remains explicit")
	else:
		_expect(_label_text(daily_root, "FooterPanel/PartyStats").begins_with("POWER"), "ready party shows real power")


func _check_battle_configs(game_state: Node) -> void:
	var route_ids := ["easy_gold", "normal_material", "expert_exp", "chaos_mixed"]
	for route_id: String in route_ids:
		for tier: int in [1, 6]:
			var config: Dictionary = game_state.build_daily_dungeon_battle_config(route_id, tier, tier == 6) if game_state.has_method("build_daily_dungeon_battle_config") else {}
			_expect(str(config.get("mode_tag", "")) == "daily_dungeon", "%s tier %d uses daily mode tag" % [route_id, tier])
			_expect(str(config.get("mode_route_id", "")) == route_id, "%s tier %d carries route metadata" % [route_id, tier])
			_expect(int(config.get("mode_tier", 0)) == tier, "%s tier %d carries tier metadata" % [route_id, tier])
			_expect(_as_dict(config.get("return_context", {})).get("screen", "") == "daily", "%s tier %d returns to Daily menu" % [route_id, tier])
			var rewards := _as_dict(config.get("rewards", {}))
			_expect(int(rewards.get("exp", 0)) > 0 and int(rewards.get("gold", 0)) > 0, "%s tier %d has positive rewards" % [route_id, tier])
			var stages: Array = config.get("stages", []) if config.get("stages", []) is Array else []
			_expect(not stages.is_empty(), "%s tier %d has stages" % [route_id, tier])
			for stage_variant: Variant in stages:
				if stage_variant is not Array:
					_fail("%s tier %d stage is not an array" % [route_id, tier])
					continue
				for enemy_variant: Variant in stage_variant:
					var enemy := _as_dict(enemy_variant)
					_expect(int(enemy.get("max_health", 0)) > 0, "%s tier %d enemy health is valid" % [route_id, tier])
					_expect(int(enemy.get("damage", -1)) >= 0, "%s tier %d enemy damage is valid" % [route_id, tier])


func _check_progression(game_state: Node) -> void:
	var profile: Dictionary = game_state.get("player_profile")
	profile["daily_key"] = 2
	game_state.set("player_profile", profile)
	var config: Dictionary = game_state.start_daily_dungeon_run("easy_gold", 1, true) if game_state.has_method("start_daily_dungeon_run") else {}
	_expect(not config.is_empty(), "boosted Daily Dungeon start returns a battle config")
	_expect(int(game_state.get_daily_key_count()) == 1, "boosted start consumes exactly 1 Daily Key")
	_expect(str(config.get("mode_tag", "")) == "daily_dungeon", "boosted start config keeps daily mode tag")
	_expect(bool(config.get("mode_boost_active", false)), "boosted start marks boost active")
	var rewards: Dictionary = _as_dict(config.get("rewards", {}))
	var committed: Dictionary = game_state.commit_battle_victory_rewards(config, rewards, int(rewards.get("exp", 0)), int(rewards.get("gold", 0)), true, 0) if game_state.has_method("commit_battle_victory_rewards") else {}
	_expect(not committed.is_empty(), "victory commit returns data")
	var daily_result := _as_dict(committed.get("daily_dungeon", {}))
	_expect(int(daily_result.get("mastery_xp_gain", 0)) == 34, "boosted perfect tier 1 gives expected mastery XP")
	var snapshot: Dictionary = game_state.get_daily_dungeon_snapshot() if game_state.has_method("get_daily_dungeon_snapshot") else {}
	var route_state := _as_dict(snapshot.get("selected_route_state", {}))
	_expect(int(route_state.get("total_clears", 0)) >= 1, "victory increments route clears")
	_expect(int(route_state.get("best_tier", 0)) >= 1, "victory records best tier")
	_expect(int(route_state.get("mastery_xp", 0)) >= 34, "victory stores mastery XP")
	_expect(int(route_state.get("current_streak", 0)) >= 1, "victory increments streak")
	_expect(int(route_state.get("perfect_clears", 0)) >= 1, "perfect clear increments perfect counter")
	var totals := _as_dict(game_state.get("player_profile").get("activity_totals", {}))
	_expect(int(totals.get("daily_dungeon_clear", 0)) >= 1, "victory records Daily Dungeon mission progress")


func _check_reset_preserves_mastery(game_state: Node) -> void:
	var before: Dictionary = game_state.get_daily_dungeon_snapshot() if game_state.has_method("get_daily_dungeon_snapshot") else {}
	var before_route := _as_dict(before.get("selected_route_state", {}))
	var before_mastery := int(before_route.get("mastery_xp", 0))
	var profile: Dictionary = game_state.get("player_profile")
	var daily_state := _as_dict(profile.get("daily_dungeon_state", {}))
	daily_state["daily_reset_stamp"] = "2000-01-01"
	daily_state["daily_clears"] = 99
	var routes := _as_dict(daily_state.get("routes", {}))
	var route_state := _as_dict(routes.get("easy_gold", {}))
	route_state["daily_clears"] = 99
	routes["easy_gold"] = route_state
	daily_state["routes"] = routes
	profile["daily_dungeon_state"] = daily_state
	game_state.set("player_profile", profile)
	game_state.refresh_time_gated_profile_state(false, false)
	var after: Dictionary = game_state.get_daily_dungeon_snapshot() if game_state.has_method("get_daily_dungeon_snapshot") else {}
	var after_route := _as_dict(after.get("selected_route_state", {}))
	_expect(int(after.get("daily_clears", -1)) == 0, "daily reset clears global Daily Dungeon daily counter")
	_expect(int(after_route.get("daily_clears", -1)) == 0, "daily reset clears route daily counter")
	_expect(int(after_route.get("mastery_xp", 0)) >= before_mastery, "daily reset preserves route mastery")


func _check_unboosted_zero_key_entry(game_state: Node) -> void:
	var profile: Dictionary = game_state.get("player_profile")
	profile["daily_key"] = 0
	game_state.set("player_profile", profile)
	var config: Dictionary = game_state.start_daily_dungeon_run("normal_material", 1, true) if game_state.has_method("start_daily_dungeon_run") else {}
	_expect(not config.is_empty(), "zero-key Daily Dungeon start still returns a battle config")
	_expect(int(game_state.get_daily_key_count()) == 0, "zero-key start leaves keys at zero")
	_expect(not bool(config.get("mode_boost_active", true)), "zero-key start is unboosted")


func _check_seeded_visual_states(menu: Node, game_state: Node) -> void:
	var cases := [
		{"name": "fresh", "route_id": "easy_gold", "tier": 1, "keys": 3, "mastery_xp": 0, "best_tier": 0},
		{"name": "no_keys", "route_id": "normal_material", "tier": 1, "keys": 0, "mastery_xp": 0, "best_tier": 0},
		{"name": "high_mastery", "route_id": "expert_exp", "tier": 8, "keys": 2, "mastery_xp": 825, "best_tier": 8},
		{"name": "chaos_selected", "route_id": "chaos_mixed", "tier": 6, "keys": 1, "mastery_xp": 460, "best_tier": 6},
	]
	for case_variant: Variant in cases:
		var test_case := _as_dict(case_variant)
		_seed_daily_visual_state(game_state, test_case)
		if game_state.has_method("set_daily_dungeon_selection"):
			game_state.set_daily_dungeon_selection(str(test_case.get("route_id", "easy_gold")), int(test_case.get("tier", 1)), true)
		menu.call("_refresh_daily_menu")
		await process_frame
		var root_node := _node(menu, "Canvas/ContentLayer/Screens/DailyMenu/RecoveredLayout/Scroll/Content/DailyRoot") as Control
		_expect(root_node != null and root_node.visible, "%s DailyRoot remains visible" % str(test_case.get("name", "case")))
		var enter_button := _node(root_node, "DetailPanel/EnterButton") as TextureButton
		_expect(enter_button != null and not enter_button.disabled, "%s enter remains usable" % str(test_case.get("name", "case")))
		var max_bottom := _max_visible_control_bottom(root_node)
		_expect(root_node == null or max_bottom <= root_node.get_global_rect().end.y + 2.0, "%s layout stays inside root" % str(test_case.get("name", "case")))


func _seed_daily_visual_state(game_state: Node, test_case: Dictionary) -> void:
	var profile: Dictionary = game_state.get("player_profile")
	profile["daily_key"] = int(test_case.get("keys", 0))
	var daily_state := _as_dict(profile.get("daily_dungeon_state", {}))
	var routes := _as_dict(daily_state.get("routes", {}))
	var route_id := str(test_case.get("route_id", "easy_gold"))
	var route_state := _as_dict(routes.get(route_id, {}))
	route_state["best_tier"] = int(test_case.get("best_tier", 0))
	route_state["mastery_xp"] = int(test_case.get("mastery_xp", 0))
	route_state["mastery_level"] = int(floor(float(route_state["mastery_xp"]) / 100.0)) + 1
	route_state["total_clears"] = int(test_case.get("best_tier", 0)) + 2
	route_state["current_streak"] = int(test_case.get("best_tier", 0))
	route_state["best_streak"] = int(test_case.get("best_tier", 0))
	routes[route_id] = route_state
	daily_state["routes"] = routes
	daily_state["selected_route_id"] = route_id
	daily_state["selected_tier"] = int(test_case.get("tier", 1))
	daily_state["boost_enabled"] = int(test_case.get("keys", 0)) > 0
	profile["daily_dungeon_state"] = daily_state
	game_state.set("player_profile", profile)


func _check_menu_text_bounds(menu: Node) -> void:
	var daily_root := _node(menu, "Canvas/ContentLayer/Screens/DailyMenu/RecoveredLayout/Scroll/Content/DailyRoot") as Control
	if daily_root == null:
		_fail("cannot check DailyRoot text bounds without DailyRoot")
		return
	var root_rect := daily_root.get_global_rect()
	_expect(root_rect.size.x >= 590.0 and root_rect.size.y >= 690.0, "DailyRoot uses most of the portrait menu area")
	var max_bottom := _max_visible_control_bottom(daily_root)
	_expect(max_bottom <= root_rect.end.y + 2.0, "DailyRoot visible controls stay inside the runtime root")
	for label in _visible_labels(daily_root):
		var control := label as Label
		_expect(control.size.x > 0.0 and control.size.y > 0.0, "%s label has a stable size" % str(control.name))


func _visible_labels(node: Node) -> Array:
	var labels: Array = []
	if node is Label and (node as Label).visible:
		labels.append(node)
	for child: Node in node.get_children():
		labels.append_array(_visible_labels(child))
	return labels


func _max_visible_control_bottom(node: Node) -> float:
	var max_bottom := -INF
	if node is Control:
		var control := node as Control
		if control.visible:
			max_bottom = maxf(max_bottom, control.get_global_rect().end.y)
	for child: Node in node.get_children():
		max_bottom = maxf(max_bottom, _max_visible_control_bottom(child))
	return max_bottom


func _node(root_node: Node, path: String) -> Node:
	if root_node == null:
		return null
	return root_node.get_node_or_null(path)


func _label_text(root_node: Node, path: String) -> String:
	var label := _node(root_node, path) as Label
	return label.text.strip_edges() if label != null else ""


func _label_is_non_tiny(root_node: Node, path: String, min_chars: int) -> bool:
	var label := _node(root_node, path) as Label
	if label == null or not label.visible:
		return false
	var text := label.text.strip_edges()
	if text.length() < min_chars:
		return false
	var rect := label.get_global_rect()
	return rect.size.x >= 18.0 and rect.size.y >= 10.0


func _shade_is_visible(root_node: Node, path: String) -> bool:
	var shade := _node(root_node, path) as ColorRect
	if shade == null or not shade.visible:
		return false
	var rect := shade.get_global_rect()
	return rect.size.x >= 18.0 and rect.size.y >= 10.0 and shade.color.a > 0.05


func _visible_label_texts(root_node: Node) -> Array[String]:
	var texts: Array[String] = []
	if root_node == null:
		return texts
	for label in _visible_labels(root_node):
		var text := str((label as Label).text).strip_edges()
		if text != "":
			texts.append(text.to_upper())
	return texts


func _texts_include_any(texts: Array[String], needles: Array[String]) -> bool:
	for text: String in texts:
		for needle: String in needles:
			if text.find(needle.to_upper()) >= 0:
				return true
	return false


func _as_dict(value: Variant) -> Dictionary:
	return (value as Dictionary).duplicate(true) if value is Dictionary else {}


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_fail(message)


func _fail(message: String) -> void:
	if _failures.has(message):
		return
	_failures.append(message)
