extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := _get_or_create_game_state()
	_prepare_battle_profile(game_state)
	_check_battle_mode_state(game_state)
	await _check_initial_reward_labels(game_state)
	_check_battle_match_flow(game_state)
	await _check_war_room_menu(game_state)

	if _failures.is_empty():
		print("BATTLE_MODE_RIVAL_WAR_ROOM_SMOKE_OK")
		quit(0)
	else:
		for failure: String in _failures:
			push_error("FAIL: %s" % failure)
		print("BATTLE_MODE_RIVAL_WAR_ROOM_SMOKE_FAIL")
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


func _prepare_battle_profile(game_state: Node) -> void:
	var profile: Dictionary = game_state.get("player_profile")
	profile["level"] = 12
	profile["battle_wine"] = 3
	profile["stamina_state"] = _stamina_state(30, 5, 5)
	profile["battle_coin"] = 640
	profile["battle_reward_state"] = {
		"daily_reset_stamp": "",
		"daily_participation_count": 0,
		"daily_claimed": false,
		"weekly_reset_stamp": "",
		"weekly_matches": 0,
		"weekly_wins": 0,
		"weekly_claimed": false,
	}
	game_state.set("player_profile", profile)
	if game_state.has_method("auto_fill_battle_party"):
		game_state.auto_fill_battle_party()


func _check_battle_mode_state(game_state: Node) -> void:
	var active_ids: Array = game_state.get_active_party_card_ids() if game_state.has_method("get_active_party_card_ids") else []
	var snapshot: Dictionary = game_state.get_battle_mode_snapshot() if game_state.has_method("get_battle_mode_snapshot") else {}
	_expect(not snapshot.is_empty(), "Battle Mode snapshot is available")
	var rivals: Array = game_state.get("player_profile").get("battle_mode_state", {}).get("rivals", [])
	_expect(rivals.size() == 48, "Battle Mode creates 48 persistent season rivals")
	var party_cards: Array = snapshot.get("battle_party_cards", []) if snapshot.get("battle_party_cards", []) is Array else []
	_expect(party_cards.size() == 4, "Battle Mode stores exactly 4 separate battle-party slots")
	if game_state.has_method("clear_battle_party_slot"):
		var cleared := bool(game_state.clear_battle_party_slot(0, false))
		_expect(cleared, "Battle Mode supports clearing an individual battle-party slot")
		var cleared_snapshot: Dictionary = game_state.get_battle_mode_snapshot()
		var cleared_cards: Array = cleared_snapshot.get("battle_party_cards", []) if cleared_snapshot.get("battle_party_cards", []) is Array else []
		_expect(cleared_cards.size() == 4 and cleared_cards[0] == null, "Cleared Battle Party slots remain empty")
		if game_state.has_method("auto_fill_battle_party"):
			game_state.auto_fill_battle_party()
	var after_active_ids: Array = game_state.get_active_party_card_ids() if game_state.has_method("get_active_party_card_ids") else []
	_expect(active_ids == after_active_ids, "Battle Party auto-fill does not mutate the normal party")
	_expect(_as_array(snapshot.get("suggested_rivals", [])).size() > 0, "Battle Mode offers suggested rivals")
	_expect(_as_array(snapshot.get("ranking_rows", [])).size() > 0, "Battle Mode exposes live ranking rows")
	var preview := _as_dictionary(snapshot.get("match_preview", {}))
	_expect(int(preview.get("wine_cost", 0)) == 1, "Battle Mode preview exposes the Battle Gauge cost")
	_expect(int(snapshot.get("battle_gauge", 0)) == 5, "Battle Mode snapshot exposes Battle Gauge")
	_expect(int(preview.get("win_score", 0)) >= 120, "Battle Mode preview exposes tuned win score")
	_expect(int(preview.get("win_coin_reward", 0)) >= 30, "Battle Mode preview exposes dynamic Battle Coin payout")
	_expect(int(preview.get("loss_rating_delta", 0)) < 0, "Battle Mode preview exposes rating loss on defeat")


func _check_battle_match_flow(game_state: Node) -> void:
	var before_profile: Dictionary = game_state.get("player_profile")
	var before_wine := int(before_profile.get("battle_wine", 0))
	var before_gauge := _battle_gauge_current(game_state)
	var snapshot: Dictionary = game_state.get_battle_mode_snapshot()
	var selected: Dictionary = snapshot.get("selected_rival", {}) if snapshot.get("selected_rival", {}) is Dictionary else {}
	var config: Dictionary = game_state.start_battle_mode_match(str(selected.get("id", ""))) if game_state.has_method("start_battle_mode_match") else {}
	_expect(str(config.get("mode_tag", "")) == "battle", "Battle Mode match launches with battle mode_tag")
	_expect(str(config.get("match_id", "")) != "", "Battle Mode match config carries a match_id")
	var battle_mode_meta: Dictionary = config.get("battle_mode", {}) if config.get("battle_mode", {}) is Dictionary else {}
	_expect(str(battle_mode_meta.get("combat_model", "")) == "pvp_duel", "Battle Mode match config declares PvP duel combat model")
	var party_payload: Dictionary = config.get("party_payload", {}) if config.get("party_payload", {}) is Dictionary else {}
	_expect(not party_payload.is_empty(), "Battle Mode match config carries player party payload")
	_expect(config.get("rival_party_payload", {}) is Dictionary, "Battle Mode match config carries rival party payload")
	var rival_payload: Dictionary = config.get("rival_party_payload", {}) if config.get("rival_party_payload", {}) is Dictionary else {}
	_expect(rival_payload.has("max_health") and rival_payload.get("attacks", {}) is Dictionary and rival_payload.get("names", {}) is Dictionary and rival_payload.get("cards", []) is Array, "Rival party payload matches party payload shape")
	_expect(_as_array(rival_payload.get("cards", [])).size() == 4, "Rival party payload carries 4 roster cards")
	var ai_policy: Dictionary = config.get("ai_policy", {}) if config.get("ai_policy", {}) is Dictionary else {}
	_expect(not ai_policy.is_empty() and ai_policy.get("attacks", {}) is Dictionary and str(ai_policy.get("archetype", "")) != "", "Battle Mode match config carries rival AI policy")
	_expect(int(ai_policy.get("candidate_cap", 0)) >= 12 and int(ai_policy.get("search_depth", 0)) >= 1, "Battle Mode AI policy carries tuned search settings")
	var launch_preview := _as_dictionary(battle_mode_meta.get("match_preview", {}))
	var reward_meta := _as_dictionary(config.get("rewards", {}))
	var repeatable_rows: Array = reward_meta.get("repeatable_rows", []) if reward_meta.get("repeatable_rows", []) is Array else []
	var coin_amount := 0
	for row_variant in repeatable_rows:
		var row := _as_dictionary(row_variant)
		if str(row.get("profile_key", "")) == "battle_coin":
			coin_amount += int(row.get("amount", 0))
	_expect(not launch_preview.is_empty(), "Battle Mode config carries launch-time match preview")
	_expect(coin_amount == int(launch_preview.get("win_coin_reward", coin_amount)), "Battle Mode config Battle Coin reward matches preview")
	var expected_team_hp := int(party_payload.get("max_health", 0))
	var rival_slot_healths := _as_array(battle_mode_meta.get("rival_slot_healths", []))
	_expect(str(battle_mode_meta.get("hp_model", "")) == "slot_mirror", "Battle Mode match config declares slot-mirrored rival HP")
	_expect(int(battle_mode_meta.get("rival_team_hp", 0)) == expected_team_hp, "Battle Mode rival team HP mirrors player party HP")
	_expect(rival_slot_healths.size() == 4, "Battle Mode match config carries 4 mirrored rival slot HP values")
	var stage_list := _as_array(config.get("stages", []))
	_expect(stage_list.size() == 1, "Battle Mode rival config uses one lightweight visual stage")
	var rival_stage := _as_array(stage_list[0]) if not stage_list.is_empty() else []
	_expect(rival_stage.size() == 4, "Battle Mode rival visual stage carries four 4v4 duel units")
	var stage_hp_total := 0
	for index in range(rival_stage.size()):
		if rival_stage[index] is not Dictionary:
			_expect(false, "Rival stage unit %d is a dictionary" % index)
			continue
		var enemy := rival_stage[index] as Dictionary
		stage_hp_total += int(enemy.get("max_health", 0))
		_expect(str(enemy.get("hp_model", "")) == "slot_mirror", "Rival stage unit %d preserves slot-mirror HP metadata" % index)
		_expect(bool(enemy.get("flip_h", false)) or bool(enemy.get("face_player", false)), "Rival stage unit %d carries flipped presentation metadata" % index)
	_expect(stage_hp_total == expected_team_hp, "Rival stage unit HP totals match mirrored team HP")
	var after_start_profile: Dictionary = game_state.get("player_profile")
	_expect(int(after_start_profile.get("battle_wine", 0)) == before_wine, "Starting a rival match leaves Battle Wine as a refill item")
	_expect(_battle_gauge_current(game_state) == before_gauge - 1, "Starting a rival match consumes exactly 1 Battle Gauge")
	var match_id := str(config.get("match_id", ""))
	var completed := bool(game_state.complete_battle_mode_match(match_id, true)) if game_state.has_method("complete_battle_mode_match") else false
	_expect(completed, "Battle Mode match completion accepts the pending match_id")
	var after_complete: Dictionary = game_state.get_battle_mode_snapshot()
	_expect(int(after_complete.get("player_weekly_score", 0)) >= 100, "Victory adds weekly Battle Mode score")
	var battle_state: Dictionary = game_state.get("player_profile").get("battle_mode_state", {})
	_expect((battle_state.get("pending_match", {}) as Dictionary).is_empty(), "Battle Mode clears pending match after completion")
	var reward_snapshot: Dictionary = after_complete.get("reward_snapshot", {}) if after_complete.get("reward_snapshot", {}) is Dictionary else {}
	_expect(bool(reward_snapshot.get("daily_available", false)), "Completed Battle Mode match unlocks daily battle reward")


func _check_initial_reward_labels(game_state: Node) -> void:
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	await process_frame
	menu.call("_show_screen", "battlemode", false)
	menu.call("_refresh_battle_mode_menu")
	await process_frame
	var daily_button := _node(menu, "Canvas/ContentLayer/Screens/BattlemodeMenu/RecoveredLayout/Scroll/Content/WarRoomRoot/RewardPanel/RewardRow0/ClaimButton") as TextureButton
	var weekly_button := _node(menu, "Canvas/ContentLayer/Screens/BattlemodeMenu/RecoveredLayout/Scroll/Content/WarRoomRoot/RewardPanel/RewardRow1/ClaimButton") as TextureButton
	_expect(daily_button != null and daily_button.disabled, "Initial Battle Mode daily reward is disabled before participation.")
	_expect(weekly_button != null and weekly_button.disabled, "Initial Battle Mode weekly reward is disabled before participation.")
	_expect(_button_label(daily_button) == "LOCKED", "Initial Battle Mode daily reward is labeled LOCKED.")
	_expect(_button_label(weekly_button) == "LOCKED", "Initial Battle Mode weekly reward is labeled LOCKED.")
	if is_instance_valid(menu):
		menu.queue_free()
	await process_frame


func _check_war_room_menu(game_state: Node) -> void:
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	await process_frame
	menu.call("_show_screen", "battlemode", false)
	menu.call("_refresh_battle_mode_menu")
	await process_frame
	var battle_menu := _node(menu, "Canvas/ContentLayer/Screens/BattlemodeMenu") as Control
	_expect(battle_menu != null and battle_menu.position.y <= -100.0, "War Room moves up into the larger battle-safe area")
	var root_node := _node(menu, "Canvas/ContentLayer/Screens/BattlemodeMenu/RecoveredLayout/Scroll/Content/WarRoomRoot") as Control
	_expect(root_node != null and root_node.visible, "Rival War Room root exists")
	_expect(_node(menu, "Canvas/ContentLayer/Screens/BattlemodeMenu/RecoveredLayout/Scroll/Content/WarRoomRoot/NemesisPanel/AttackButton") != null, "War Room has primary attack button")
	var header_panel := _node(menu, "Canvas/ContentLayer/Screens/BattlemodeMenu/RecoveredLayout/Scroll/Content/WarRoomRoot/HeaderPanel") as Control
	var nemesis_panel := _node(menu, "Canvas/ContentLayer/Screens/BattlemodeMenu/RecoveredLayout/Scroll/Content/WarRoomRoot/NemesisPanel") as Control
	var party_panel := _node(menu, "Canvas/ContentLayer/Screens/BattlemodeMenu/RecoveredLayout/Scroll/Content/WarRoomRoot/BattlePartyPanel") as Control
	var rivals_panel := _node(menu, "Canvas/ContentLayer/Screens/BattlemodeMenu/RecoveredLayout/Scroll/Content/WarRoomRoot/RivalsPanel") as Control
	_expect(header_panel != null and nemesis_panel != null and party_panel != null and rivals_panel != null, "War Room renders the dense first-screen panel stack")
	if header_panel != null and nemesis_panel != null and party_panel != null and rivals_panel != null:
		_expect(header_panel.position.y < nemesis_panel.position.y and nemesis_panel.position.y < party_panel.position.y and party_panel.position.y < rivals_panel.position.y, "War Room keeps header, nemesis, party, and rivals in first-screen order")
		_expect(rivals_panel.position.y + rivals_panel.size.y <= 860.0, "War Room keeps the four-rival grid inside the first scroll viewport")
		for index in range(4):
			var rival_row := rivals_panel.get_node_or_null("RivalRow%d" % index) as Control
			_expect(rival_row != null and rival_row.visible and rival_row.size.x <= 300.0 and rival_row.size.y <= 132.0, "War Room renders compact visible rival row %d" % index)
	var attack_button := _node(menu, "Canvas/ContentLayer/Screens/BattlemodeMenu/RecoveredLayout/Scroll/Content/WarRoomRoot/NemesisPanel/AttackButton") as TextureButton
	_expect(_button_is_touchable(attack_button, Vector2(120.0, 44.0)), "War Room renders a touchable selected-rival DUEL CTA")
	if attack_button != null:
		var attack_text := attack_button.get_node_or_null("Text") as Label
		_expect(attack_text != null and attack_text.text.strip_edges() == "DUEL", "War Room selected-rival CTA is labeled DUEL")
	await _check_pending_recovery_button(menu, game_state)
	var party_slot := _node(menu, "Canvas/ContentLayer/Screens/BattlemodeMenu/RecoveredLayout/Scroll/Content/WarRoomRoot/BattlePartyPanel/PartySlot0") as TextureButton
	var rival_slot := _node(menu, "Canvas/ContentLayer/Screens/BattlemodeMenu/RecoveredLayout/Scroll/Content/WarRoomRoot/BattlePartyPanel/RivalSlot0") as TextureButton
	_expect(_button_is_touchable(party_slot, Vector2(60.0, 104.0)) and _slot_label_is_readable(party_slot), "War Room renders compact readable player PartySlot0")
	_expect(_button_is_touchable(rival_slot, Vector2(60.0, 104.0)) and _slot_label_is_readable(rival_slot), "War Room renders compact readable rival RivalSlot0")
	var clear_button := _node(menu, "Canvas/ContentLayer/Screens/BattlemodeMenu/RecoveredLayout/Scroll/Content/WarRoomRoot/BattlePartyPanel/ClearButton0") as Control
	_expect(clear_button != null and clear_button.size.x >= 44.0 and clear_button.size.y >= 44.0, "War Room renders a touch-sized Battle Party clear button")
	var party_art := _node(menu, "Canvas/ContentLayer/Screens/BattlemodeMenu/RecoveredLayout/Scroll/Content/WarRoomRoot/BattlePartyPanel/PartySlot0/CardArt") as Control
	if party_art != null:
		var ratio := party_art.size.x / maxf(party_art.size.y, 1.0)
		_expect(ratio > 0.72 and ratio < 0.82, "Battle Party art keeps real card aspect ratio")
	var rival_art := _node(menu, "Canvas/ContentLayer/Screens/BattlemodeMenu/RecoveredLayout/Scroll/Content/WarRoomRoot/BattlePartyPanel/RivalSlot0/CardArt") as Control
	if rival_art != null:
		var rival_ratio := rival_art.size.x / maxf(rival_art.size.y, 1.0)
		_expect(rival_ratio > 0.72 and rival_ratio < 0.82, "Rival slot art keeps real card aspect ratio")
	_expect(_label_has_text(_node(menu, "Canvas/ContentLayer/Screens/BattlemodeMenu/RecoveredLayout/Scroll/Content/WarRoomRoot/BattlePartyPanel/PlayerTeamHP")), "War Room renders player team HP label")
	_expect(_label_has_text(_node(menu, "Canvas/ContentLayer/Screens/BattlemodeMenu/RecoveredLayout/Scroll/Content/WarRoomRoot/BattlePartyPanel/RivalTeamHP")), "War Room renders rival team HP label")
	for index in range(4):
		_expect(_label_has_text(_node(menu, "Canvas/ContentLayer/Screens/BattlemodeMenu/RecoveredLayout/Scroll/Content/WarRoomRoot/BattlePartyPanel/PartyHp%d" % index)), "War Room renders player slot HP label %d" % index)
		_expect(_label_has_text(_node(menu, "Canvas/ContentLayer/Screens/BattlemodeMenu/RecoveredLayout/Scroll/Content/WarRoomRoot/BattlePartyPanel/RivalHp%d" % index)), "War Room renders rival slot HP label %d" % index)
		var select_button := _node(menu, "Canvas/ContentLayer/Screens/BattlemodeMenu/RecoveredLayout/Scroll/Content/WarRoomRoot/RivalsPanel/RivalRow%d/SelectButton" % index) as TextureButton
		var fight_button := _node(menu, "Canvas/ContentLayer/Screens/BattlemodeMenu/RecoveredLayout/Scroll/Content/WarRoomRoot/RivalsPanel/RivalRow%d/FightButton" % index) as TextureButton
		_expect(_button_is_touchable(select_button, Vector2(44.0, 28.0)), "War Room renders touchable rival SET button %d" % index)
		_expect(_button_is_touchable(fight_button, Vector2(44.0, 28.0)), "War Room renders touchable rival DUEL button %d" % index)
		_expect(_controls_do_not_overlap(select_button, fight_button), "Rival SET and DUEL buttons do not overlap for row %d" % index)
	_expect(_node(menu, "Canvas/ContentLayer/Screens/BattlemodeMenu/RecoveredLayout/Scroll/Content/WarRoomRoot/RankingPanel/RankRow0") != null, "War Room renders ranking rows")
	_expect(_node(menu, "Canvas/ContentLayer/Screens/BattlemodeMenu/RecoveredLayout/Scroll/Content/WarRoomRoot/RewardPanel/ShopRow0/BuyButton") != null, "War Room renders Battle Coin shop rows")
	_expect(_node(menu, "Canvas/ContentLayer/Screens/BattlemodeMenu/RecoveredLayout/Scroll/Content/WarRoomRoot/RewardPanel/ShopRow2/BuyButton") != null, "War Room renders all three Battle Coin shop offers")
	_expect(_button_label(_node(menu, "Canvas/ContentLayer/Screens/BattlemodeMenu/RecoveredLayout/Scroll/Content/WarRoomRoot/RewardPanel/RewardRow0/ClaimButton") as TextureButton) == "CLAIM", "Unlocked Battle Mode daily reward is labeled CLAIM.")
	_expect(_label_has_text(_node(menu, "Canvas/ContentLayer/Screens/BattlemodeMenu/RecoveredLayout/Scroll/Content/WarRoomRoot/NemesisPanel/Preview")), "War Room renders win/loss rating and coin preview")
	var scroll := _node(menu, "Canvas/ContentLayer/Screens/BattlemodeMenu/RecoveredLayout/Scroll") as ScrollContainer
	_expect(scroll != null and scroll.mouse_filter == Control.MOUSE_FILTER_STOP, "War Room scroll keeps touch drag capture enabled")
	_expect(scroll != null and scroll.size.x >= 620.0 and scroll.size.y >= 860.0, "War Room scroll uses the expanded premium viewport")
	if is_instance_valid(menu):
		menu.queue_free()
	await process_frame


func _check_pending_recovery_button(menu: Node, game_state: Node) -> void:
	var snapshot: Dictionary = game_state.get_battle_mode_snapshot()
	var selected: Dictionary = _as_dictionary(snapshot.get("selected_rival", {}))
	var config: Dictionary = game_state.start_battle_mode_match(str(selected.get("id", ""))) if game_state.has_method("start_battle_mode_match") else {}
	_expect(str(config.get("match_id", "")) != "", "War Room recovery setup starts a pending duel")
	menu.call("_refresh_battle_mode_menu")
	await process_frame
	var recover_button := _node(menu, "Canvas/ContentLayer/Screens/BattlemodeMenu/RecoveredLayout/Scroll/Content/WarRoomRoot/NemesisPanel/RecoverButton") as TextureButton
	_expect(recover_button != null and recover_button.visible and not recover_button.disabled, "War Room shows recovery button for a pending duel")
	var attack_button := _node(menu, "Canvas/ContentLayer/Screens/BattlemodeMenu/RecoveredLayout/Scroll/Content/WarRoomRoot/NemesisPanel/AttackButton") as TextureButton
	_expect(attack_button != null and attack_button.disabled, "War Room disables attack while a pending duel is being recovered")
	menu.call("_recover_pending_battle_mode_match")
	await process_frame
	await process_frame
	var recovered_snapshot: Dictionary = game_state.get_battle_mode_snapshot()
	_expect(_as_dictionary(recovered_snapshot.get("pending_match", {})).is_empty(), "War Room recovery clears the pending duel")
	menu.call("_refresh_battle_mode_menu")
	await process_frame
	_expect(recover_button != null and not recover_button.visible, "War Room hides recovery button after pending duel is cleared")


func _button_is_touchable(button: TextureButton, minimum_size: Vector2) -> bool:
	if button == null or not button.visible:
		return false
	var rect := button.get_global_rect()
	return rect.size.x >= minimum_size.x and rect.size.y >= minimum_size.y


func _slot_label_is_readable(slot: TextureButton) -> bool:
	if slot == null:
		return false
	var label := slot.get_node_or_null("SlotLabel") as Label
	if label == null or not label.visible or label.text.strip_edges() == "":
		return false
	var rect := label.get_global_rect()
	return rect.size.x >= 44.0 and rect.size.y >= 16.0


func _button_label(button: TextureButton) -> String:
	if button == null:
		return ""
	var label := button.get_node_or_null("Text") as Label
	return label.text.strip_edges() if label != null else ""


func _label_has_text(node: Node) -> bool:
	var label := node as Label
	if label == null or not label.visible or label.text.strip_edges() == "":
		return false
	var rect := label.get_global_rect()
	return rect.size.x > 0.0 and rect.size.y > 0.0


func _controls_do_not_overlap(first: Control, second: Control) -> bool:
	if first == null or second == null:
		return false
	return not first.get_global_rect().intersects(second.get_global_rect())


func _node(root_node: Node, path: String) -> Node:
	return root_node.get_node_or_null(path)


func _as_array(value: Variant) -> Array:
	return value if value is Array else []


func _as_dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


func _stamina_state(quest_current: int, battle_current: int, hell_current: int) -> Dictionary:
	var now := int(Time.get_unix_time_from_system())
	return {
		"schema_version": 1,
		"quest": {"current": quest_current, "max": 41, "baseline": quest_current, "last_update_unix": now},
		"battle": {"current": battle_current, "max": 6, "baseline": battle_current, "last_update_unix": now},
		"hell": {"current": hell_current, "max": 5, "baseline": hell_current, "last_update_unix": now},
	}


func _battle_gauge_current(game_state: Node) -> int:
	var snapshot: Dictionary = game_state.call("get_stamina_snapshot")
	return int(_as_dictionary(snapshot.get("battle", {})).get("current", 0))


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	_failures.append(message)
