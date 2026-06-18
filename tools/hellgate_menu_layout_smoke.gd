extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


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

	menu.call("_show_screen", "hellgate")
	menu.call("_refresh_hellgate_menu")
	await process_frame

	_check_base_layout(menu)
	_check_hellgate_party_contract(game_state)
	_check_hellgate_reward_presentation(menu, game_state)
	await _check_gate_selection(menu, game_state)
	await _check_panel_tabs(menu, game_state)
	_check_no_bottom_overlap(menu)

	if is_instance_valid(menu):
		menu.queue_free()
	await process_frame

	if _failures.is_empty():
		print("HELLGATE_MENU_LAYOUT_SMOKE_OK")
		quit(0)
	else:
		for failure: String in _failures:
			push_error("FAIL: %s" % failure)
		print("HELLGATE_MENU_LAYOUT_SMOKE_FAIL")
		quit(1)


func _check_base_layout(menu: Node) -> void:
	var root_node := _node(menu, "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot") as Control
	_expect(root_node != null and root_node.visible, "infernal raid root exists and is visible")
	_expect(_node(menu, "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot/BossHeroPanel") != null, "boss hero panel exists")
	_expect(_node(menu, "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot/DetailPanel") != null, "detail panel exists")
	_expect(_node(menu, "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot/GaugeChip") != null, "Hellgate header shows Hell Gauge")
	_expect(_node(menu, "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot/WineChip") != null, "Hellgate header keeps Hell Wine as refill inventory")
	var reset_line := _node(menu, "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot/DetailPanel/ResetLine") as Label
	_expect(reset_line != null and reset_line.text.contains("DAILY") and reset_line.text.contains("WEEKLY"), "Hellgate overview shows daily and weekly reset timing")
	var challenge_line := _node(menu, "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot/DetailPanel/ChallengeLine") as Label
	_expect(challenge_line != null and challenge_line.text.contains("REC") and challenge_line.text.contains("RISK"), "Hellgate overview shows recommended force and risk")
	var old_content := _node(menu, "Canvas/ContentLayer/Screens/HellgateMenu/HellgateContent") as CanvasItem
	_expect(old_content == null or not old_content.visible, "legacy HellgateContent is hidden behind runtime layout")
	for gate_index: int in range(4):
		var gate_card := _node(menu, "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot/GateCard%d" % gate_index) as TextureButton
		_expect(gate_card != null, "gate card %d exists" % gate_index)
		if gate_card != null:
			_expect(str(gate_card.get_meta("action", "")) == "ui:hellgate_gate:%d" % gate_index, "gate card %d keeps ui action routing" % gate_index)
			var cost_label := gate_card.get_node_or_null("Cost") as Label
			if cost_label != null and gate_index == 0:
				_expect(str(cost_label.text).begins_with("HELL"), "gate entry cost is labeled as Hell Gauge instead of Hell Wine")
	for tab_name: String in ["Overview", "Party", "Rewards", "Ranking", "Chests"]:
		_expect(_node(menu, "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot/PanelTab%s" % tab_name) != null, "panel tab %s exists" % tab_name)


func _check_gate_selection(menu: Node, game_state: Node) -> void:
	var gate_card := _node(menu, "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot/GateCard1") as TextureButton
	_expect(gate_card != null, "gate 2 card exists for pressed-signal smoke")
	if gate_card != null:
		gate_card.emit_signal("pressed")
	await process_frame
	await process_frame
	var snapshot: Dictionary = game_state.get_hellgate_state() if game_state.has_method("get_hellgate_state") else {}
	_expect(int(snapshot.get("selected_gate", -1)) == 1, "gate card press updates selected Hellgate gate")
	_expect(_node(menu, "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot/GateCard1") != null, "gate refresh keeps selected gate card visible")


func _check_hellgate_party_contract(game_state: Node) -> void:
	var before_active_ids: Array = game_state.get_active_party_card_ids() if game_state.has_method("get_active_party_card_ids") else []
	if game_state.has_method("auto_fill_hellgate_party"):
		game_state.auto_fill_hellgate_party()
	var snapshot: Dictionary = game_state.get_hellgate_state() if game_state.has_method("get_hellgate_state") else {}
	var party_cards: Array = snapshot.get("party_cards", []) if snapshot.get("party_cards", []) is Array else []
	_expect(party_cards.size() == 4, "Hellgate stores exactly 4 separate party slots")
	var after_active_ids: Array = game_state.get_active_party_card_ids() if game_state.has_method("get_active_party_card_ids") else []
	_expect(before_active_ids == after_active_ids, "Hellgate auto-fill does not mutate the normal 4-card party")
	var config: Dictionary = game_state.build_hellgate_battle_config() if game_state.has_method("build_hellgate_battle_config") else {}
	var payload: Dictionary = config.get("party_payload", {}) if config.get("party_payload", {}) is Dictionary else {}
	var battle_cards: Array = payload.get("cards", []) if payload.get("cards", []) is Array else []
	_expect(battle_cards.size() == 4, "Hellgate battle payload uses exactly 4 combat cards")


func _check_hellgate_reward_presentation(menu: Node, game_state: Node) -> void:
	if game_state == null or not game_state.has_method("_reward_icon_frame_name_for_row"):
		_fail("GameState is missing reward icon resolver for Hellgate drops")
		return
	var hell_wine_row := {"grant_kind": "profile_counter", "profile_key": "hell_wine", "amount": 2, "label": "Hell Wine"}
	var battle_wine_row := {"grant_kind": "profile_counter", "profile_key": "battle_wine", "amount": 2, "label": "Battle Wine"}
	_expect(str(game_state.call("_reward_icon_frame_name_for_row", hell_wine_row)) == "rewardicon_hellwine.png", "Hell Wine resolves to the Hellgate wine reward icon")
	_expect(str(game_state.call("_reward_icon_frame_name_for_row", battle_wine_row)) == "rewardicon_battlewine.png", "Battle Wine resolves to the battle wine reward icon")
	var steps: Array = menu.call("_reward_steps_from_grants", [hell_wine_row])
	_expect(steps.size() == 1, "Hellgate grants are converted into reward reveal steps")
	if steps.size() > 0:
		var reward: Dictionary = steps[0].get("reward", {}) if steps[0].get("reward", {}) is Dictionary else {}
		_expect(str(reward.get("profile_key", "")) == "hell_wine", "Hell Wine survives reward-step conversion")
	var sequence: Dictionary = menu.call("_build_generic_reward_sequence", "Hellgate Reward", "Claimed.", steps, {})
	var sequence_steps: Array = sequence.get("reward_steps", []) if sequence.get("reward_steps", []) is Array else []
	_expect(sequence_steps.size() == 1, "Hellgate rewards can be presented by the shared reward sequence")


func _check_panel_tabs(menu: Node, game_state: Node) -> void:
	var party_tab := _node(menu, "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot/PanelTabParty") as TextureButton
	_expect(party_tab != null, "party tab exists for pressed-signal smoke")
	if party_tab != null:
		party_tab.emit_signal("pressed")
	await process_frame
	_expect(_node(menu, "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot/DetailPanel/PartySlot0") != null, "party panel renders slot 0")
	_expect(_node(menu, "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot/DetailPanel/PartySlot3") != null, "party panel renders slot 3")
	_expect(_node(menu, "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot/DetailPanel/PartySlot4") == null, "party panel does not render an extra fifth Hellgate slot")

	var reward_tab := _node(menu, "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot/PanelTabRewards") as TextureButton
	_expect(reward_tab != null, "rewards tab exists for pressed-signal smoke")
	if reward_tab != null:
		reward_tab.emit_signal("pressed")
	await process_frame
	_expect(_node(menu, "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot/DetailPanel/RewardRow0") != null, "rewards panel renders first reward row")
	_expect(_node(menu, "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot/DetailPanel/ChestPanelButton") != null, "rewards panel links to chests")

	var chest_tab := _node(menu, "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot/PanelTabChests") as TextureButton
	_expect(chest_tab != null, "chests tab exists for pressed-signal smoke")
	if chest_tab != null:
		_prime_weekly_chest_ui_state(game_state)
		chest_tab.emit_signal("pressed")
	await process_frame
	_expect(_node(menu, "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot/DetailPanel/ChestButton0") != null, "chest panel renders chest 1")
	_expect(_node(menu, "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot/DetailPanel/SelectedChestPreview/OpenButton") != null, "chest panel renders open button")
	var claimed_label := _node(menu, "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot/DetailPanel/ChestButton0/State") as Label
	var open_label := _node(menu, "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot/DetailPanel/ChestButton1/State") as Label
	var open_button := _node(menu, "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot/DetailPanel/SelectedChestPreview/OpenButton") as TextureButton
	_expect(claimed_label != null and claimed_label.text == "CLAIMED", "claimed weekly chest renders CLAIMED state")
	_expect(open_label != null and open_label.text == "OPEN", "next unclaimed weekly chest remains OPEN")
	_expect(open_button != null and not open_button.disabled, "selected unclaimed weekly chest keeps open button enabled")

	var ranking_tab := _node(menu, "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot/PanelTabRanking") as TextureButton
	_expect(ranking_tab != null, "ranking tab exists for pressed-signal smoke")
	if ranking_tab != null:
		ranking_tab.emit_signal("pressed")
	await process_frame
	_expect(_node(menu, "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot/DetailPanel/RankingRow0") != null, "ranking panel renders local ranking summary")


func _check_no_bottom_overlap(menu: Node) -> void:
	var root_node := _node(menu, "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot") as Control
	var bottom_bar := _node(menu, "Canvas/BottomBar") as Control
	if root_node == null or bottom_bar == null:
		_fail("cannot check Hellgate bottom overlap without runtime root and bottom bar")
		return
	var max_bottom := _max_visible_control_bottom(root_node)
	var bottom_top := bottom_bar.get_global_rect().position.y
	_expect(max_bottom <= bottom_top - 4.0, "infernal Hellgate layout stays above bottom nav (max %.1f / nav %.1f)" % [max_bottom, bottom_top])


func _prime_weekly_chest_ui_state(game_state: Node) -> void:
	if game_state == null:
		return
	var profile_value: Variant = game_state.get("player_profile")
	var profile: Dictionary = (profile_value as Dictionary).duplicate(true) if profile_value is Dictionary else {}
	var reward_value: Variant = profile.get("hellgate_reward_state", {})
	var reward_state: Dictionary = (reward_value as Dictionary).duplicate(true) if reward_value is Dictionary else {}
	reward_state["daily_participation_count"] = 2
	reward_state["daily_claimed"] = false
	reward_state["weekly_clears"] = 9
	reward_state["weekly_claimed"] = false
	reward_state["weekly_claimed_chests"] = {"0": true}
	reward_state["max_gate_index"] = 3
	profile["hellgate_reward_state"] = reward_state
	game_state.set("player_profile", profile)
	if game_state.has_method("set_hellgate_selected_chest"):
		game_state.call("set_hellgate_selected_chest", 1)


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
	return root_node.get_node_or_null(path)


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_fail(message)


func _fail(message: String) -> void:
	if _failures.has(message):
		return
	_failures.append(message)
