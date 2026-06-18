extends SceneTree

const BattleScene := preload("res://scenes/battlescene.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

const TEST_DISABLE_SAVE_META := "codex_disable_persistence"

var _failures: Array[String] = []
var _return_debug := ""


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := _create_game_state()
	await process_frame

	game_state.set_debug_tools_enabled(true)
	game_state.auto_fill_guild_party()
	var before_snapshot: Dictionary = game_state.get_guild_state()
	var before_guild := _as_dictionary(before_snapshot.get("guild", {}))
	var before_contribution := int(before_guild.get("contribution", 0))
	var before_guild_level := int(before_guild.get("level", 1))
	var before_guild_exp := int(before_guild.get("exp", 0))
	var before_stones := int(_as_dictionary(_as_dictionary(before_snapshot.get("war_snapshot", {})).get("stone_state", {})).get("current", 0))

	var config: Dictionary = game_state.start_guild_battle()
	_check_start_config(config, before_stones)

	game_state.set_pending_battle_config(config)
	var battle := BattleScene.instantiate()
	battle.configure_visual_capture_mode(true)
	root.add_child(battle)
	await process_frame
	await process_frame

	if str(_as_dictionary(battle.get("battle_config")).get("mode_tag", "")) != "guild":
		_fail("BattleScene did not consume the pending guild battle config.")
	if not bool(battle.call("_debug_tools_enabled")):
		_fail("Battle debug controls were not enabled for the smoke handoff.")
	battle.call("_debug_win_battle")
	await process_frame
	await process_frame
	await _drive_battle_return_to_guild(battle)

	var after_battle: Dictionary = game_state.get_guild_state()
	_check_committed_result(after_battle, before_contribution, before_guild_level, before_guild_exp)
	await _check_menu_return(game_state)
	await process_frame
	await process_frame

	var reward: Dictionary = game_state.claim_guild_war_reward()
	_check_reward_claim(reward, game_state.get_guild_state())
	var second_reward: Dictionary = game_state.claim_guild_war_reward()
	if not bool(second_reward.get("already_claimed", false)):
		_fail("Second guild weekly reward claim was not blocked as already claimed.")

	if _failures.is_empty():
		print("GUILD_WAR_WEEKLY_LOOP_SMOKE_OK")
		quit(0)
		return

	print("GUILD_WAR_WEEKLY_LOOP_SMOKE_FAIL")
	for failure in _failures:
		push_error(failure)
	quit(1)


func _create_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.set_meta(TEST_DISABLE_SAVE_META, true)
		return existing
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta(TEST_DISABLE_SAVE_META, true)
	root.add_child(game_state)
	return game_state


func _check_start_config(config: Dictionary, before_stones: int) -> void:
	if config.is_empty():
		_fail("start_guild_battle returned an empty config.")
		return
	if str(config.get("error", "")).strip_edges() != "":
		_fail("start_guild_battle failed: %s" % str(config.get("error", "")))
	if str(config.get("mode_tag", "")) != "guild":
		_fail("Guild battle config did not carry mode_tag = guild.")
	var return_context := _as_dictionary(config.get("return_context", {}))
	if str(return_context.get("screen", "")) != "guild" or int(return_context.get("selected_tab", -1)) != 2:
		_fail("Guild battle config did not return to the Guild War tab.")
	var guild_meta := _as_dictionary(config.get("guild_war", {}))
	if str(guild_meta.get("match_id", "")).strip_edges() == "":
		_fail("Guild battle config did not stamp a match id.")
	if int(guild_meta.get("boss_start_health", 0)) <= 0:
		_fail("Guild battle config did not include a live boss health value.")
	var stages: Array = config.get("stages", []) if config.get("stages", []) is Array else []
	if stages.size() >= 2 and stages[1] is Array and not (stages[1] as Array).is_empty() and (stages[1] as Array)[0] is Dictionary:
		var boss := ((stages[1] as Array)[0] as Dictionary)
		if int(boss.get("damage", 0)) <= 1050:
			_fail("Guild War boss damage is still capped at the old low-pressure value.")
	var payload := _as_dictionary(config.get("party_payload", {}))
	var cards: Array = payload.get("cards", []) if payload.get("cards", []) is Array else []
	if cards.is_empty():
		_fail("Guild battle config did not use the guild party payload.")
	var snapshot := (root.get_node("GameState") as Node).call("get_guild_state") as Dictionary
	var after_stones := int(_as_dictionary(_as_dictionary(snapshot.get("war_snapshot", {})).get("stone_state", {})).get("current", 0))
	if before_stones > 0 and after_stones != before_stones - 1:
		_fail("Starting Guild War did not spend exactly one guild stone.")


func _check_committed_result(snapshot: Dictionary, before_contribution: int, before_guild_level: int, before_guild_exp: int) -> void:
	var war := _as_dictionary(snapshot.get("war_snapshot", {}))
	if int(war.get("weekly_matches", 0)) < 1:
		_fail("Guild War did not record a weekly match.")
	if int(war.get("weekly_wins", 0)) < 1:
		_fail("Guild War victory was not recorded.")
	if int(war.get("weekly_boss_damage", 0)) <= 0:
		_fail("Guild War did not record boss damage.")
	var boss_state := _as_dictionary(war.get("boss_state", {}))
	if str(boss_state.get("hp_text", "")).strip_edges() == "" or str(boss_state.get("progress_text", "")).strip_edges() == "":
		_fail("Guild War snapshot did not expose readable boss HP/progress text.")
	if str(war.get("reward_progress_text", "")).strip_edges() == "":
		_fail("Guild War snapshot did not expose weekly reward progress text.")
	if str(war.get("last_result_text", "")).strip_edges() == "":
		_fail("Guild War snapshot did not expose last-result text.")
	if not bool(war.get("reward_available", false)):
		_fail("Guild weekly reward did not unlock after participation and boss damage.")
	var last_result := _as_dictionary(war.get("last_result", {}))
	if last_result.is_empty() or not bool(last_result.get("committed", false)):
		_fail("Guild War did not persist the last battle result.")
	if int(last_result.get("contribution_gain", 0)) <= 0 or int(last_result.get("guild_exp_gain", 0)) <= 0:
		_fail("Guild War result did not carry contribution/EXP gains.")
	var guild := _as_dictionary(snapshot.get("guild", {}))
	if int(guild.get("contribution", 0)) <= before_contribution:
		_fail("Guild contribution did not increase after the battle result.")
	if int(guild.get("level", 1)) == before_guild_level and int(guild.get("exp", 0)) <= before_guild_exp:
		_fail("Guild EXP did not increase after the battle result.")
	var logs: Array = war.get("recent_logs", []) if war.get("recent_logs", []) is Array else []
	if logs.is_empty():
		_fail("Guild War did not write a recent log entry.")
	var report: Dictionary = (root.get_node("GameState") as Node).call("build_guild_war_result_report") as Dictionary
	if not str(report.get("body", "")).contains("LAST BATTLE"):
		_fail("Guild result report did not show the stored battle result.")


func _check_menu_return(game_state: Node) -> void:
	var menu := _find_returned_main_menu()
	if menu == null:
		_fail("Battle return did not load MainMenuIDAReconstruction. %s" % _return_debug)
		return
	var snapshot: Dictionary = game_state.call("get_guild_state") as Dictionary
	if int(snapshot.get("selected_tab", -1)) != 2:
		_fail("Main menu did not restore the Guild War tab from battle return context.")
	var popup := menu.call("_guild_event_popup") as Control
	if popup == null or not popup.visible:
		_fail("Guild battle return did not open the result popup.")
	menu.queue_free()


func _drive_battle_return_to_guild(battle: Node) -> void:
	for attempt in range(3):
		if not is_instance_valid(battle):
			break
		await _wait_for_battle_return_ready(battle)
		await battle.call("_return_to_main_menu")
		for frame_index in range(24):
			await process_frame
			if _find_returned_main_menu() != null:
				return
	if is_instance_valid(battle):
		_return_debug = _describe_battle_return_state(battle)
		battle.queue_free()
	await process_frame


func _wait_for_battle_return_ready(battle: Node) -> void:
	for frame_index in range(360):
		if not is_instance_valid(battle):
			return
		if not bool(battle.get("end_reward_sequence_in_progress")):
			return
		if frame_index % 5 == 0:
			_advance_battle_reward_sequence(battle)
		await process_frame


func _advance_battle_reward_sequence(battle: Node) -> void:
	var reveal := battle.find_child("BattleRewardSequence", true, false)
	if reveal != null and reveal.has_signal("advance_requested"):
		reveal.emit_signal("advance_requested")


func _find_returned_main_menu() -> Node:
	if current_scene != null and current_scene.has_method("_guild_event_popup"):
		return current_scene
	for child in root.get_children():
		if child != null and child.has_method("_guild_event_popup"):
			return child
	return null


func _describe_battle_return_state(battle: Node) -> String:
	var state := root.get_node_or_null("GameState")
	var pending: Dictionary = {}
	if state != null and state.has_method("peek_pending_guild_return_context"):
		pending = state.call("peek_pending_guild_return_context") as Dictionary
	var child_names: PackedStringArray = []
	for child in root.get_children():
		child_names.append(str(child.name))
	var current_name := "<none>"
	if current_scene != null:
		current_name = str(current_scene.name)
	return "returning=%s reward_busy=%s reward_played=%s current_scene=%s root_children=%s pending_guild_return=%s" % [
		str(battle.get("returning_to_main_menu")),
		str(battle.get("end_reward_sequence_in_progress")),
		str(battle.get("reward_sequence_played")),
		current_name,
		", ".join(child_names),
		str(pending),
	]


func _check_reward_claim(reward: Dictionary, snapshot: Dictionary) -> void:
	if reward.is_empty():
		_fail("Guild weekly reward claim returned empty.")
		return
	if bool(reward.get("already_claimed", false)) or bool(reward.get("not_available", false)):
		_fail("Guild weekly reward was not claimable after a committed battle.")
	var grants: Array = reward.get("grants", []) if reward.get("grants", []) is Array else []
	if grants.is_empty():
		_fail("Guild weekly reward did not grant profile rewards.")
	var war := _as_dictionary(snapshot.get("war_snapshot", {}))
	if not bool(war.get("reward_claimed", false)):
		_fail("Guild weekly reward did not persist reward_claimed.")


func _as_dictionary(value: Variant) -> Dictionary:
	if value is Dictionary:
		return value as Dictionary
	return {}


func _fail(message: String) -> void:
	_failures.append(message)
