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
	var clean_profile: Dictionary = game_state.call("_sanitize_player_profile", {})
	clean_profile["profile_setup_complete"] = true
	clean_profile["username"] = "Tester"
	game_state.set("player_profile", clean_profile)

	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	await process_frame

	_check_daily_mission_timer_copy(menu)

	menu.call("_show_screen", "daily")
	menu.call("_refresh_daily_menu")
	await process_frame

	var daily_root := _node(menu, "Canvas/ContentLayer/Screens/DailyMenu/RecoveredLayout/Scroll/Content/DailyRoot") as Control
	_expect(daily_root != null, "DailyRoot exists")
	_expect(_node(daily_root, "RoulettePanel") != null, "Daily Roulette panel exists")
	_expect(_label_text(daily_root, "RoulettePanel/TimerLabel").begins_with("RESET IN"), "Fresh Daily Roulette panel shows a clear reset countdown")
	var spin_button := _node(daily_root, "RoulettePanel/SpinButton") as TextureButton
	_expect(spin_button != null, "Daily Roulette spin button exists")
	if spin_button != null:
		_expect(str(spin_button.get_meta("action", "")) == "ui:daily_roulette_spin", "Daily Roulette spin button routes through the menu action bus")
		_expect(not spin_button.disabled, "Fresh Daily Roulette spin button is enabled")
		spin_button.emit_signal("pressed")

	var roulette_scene := await _wait_for_roulette_scene()
	_expect(roulette_scene != null, "Daily Roulette spin button opens RouletteSpinScene")
	var pending_spin: Dictionary = game_state.call("get_pending_daily_roulette_spin") if game_state.has_method("get_pending_daily_roulette_spin") else {}
	_expect(pending_spin.is_empty(), "Daily Roulette menu route opens the wheel without creating a pending spin")
	if roulette_scene != null:
		_expect(bool(roulette_scene.call("debug_is_daily_roulette_spin_active")), "RouletteSpinScene booted in daily mode")
		_expect(bool(roulette_scene.call("debug_has_back_button")), "RouletteSpinScene exposes a back button")
		roulette_scene.call("debug_press_back_button")
		for _frame_index in range(8):
			await process_frame
		var pending_after_back: Dictionary = game_state.call("get_pending_daily_roulette_spin") if game_state.has_method("get_pending_daily_roulette_spin") else {}
		_expect(pending_after_back.is_empty(), "Roulette back before lever pull does not create a pending spin")
		var snapshot_after_back: Dictionary = game_state.call("get_daily_roulette_snapshot") if game_state.has_method("get_daily_roulette_snapshot") else {}
		_expect(not bool(snapshot_after_back.get("claimed", false)), "Roulette back button does not claim the daily reward")
		_expect(bool(snapshot_after_back.get("can_spin", false)), "Roulette back before lever pull leaves daily spin available")
		var returned_menu := await _wait_for_current_main_menu_scene()
		_expect(returned_menu != null, "Roulette back button returns to the main menu")
		if returned_menu != null:
			returned_menu.call("_show_screen", "daily")
			returned_menu.call("_refresh_daily_menu")
			await process_frame
			var returned_root := _node(returned_menu, "Canvas/ContentLayer/Screens/DailyMenu/RecoveredLayout/Scroll/Content/DailyRoot") as Control
			var returned_spin_button := _node(returned_root, "RoulettePanel/SpinButton") as TextureButton
			_expect(_label_text(returned_spin_button, "Text") == "SPIN", "Returned Daily Roulette panel still offers SPIN before lever pull")
			if returned_spin_button != null:
				returned_spin_button.emit_signal("pressed")
		roulette_scene = await _wait_for_roulette_scene()
		_expect(roulette_scene != null, "Daily Roulette spin can reopen after backing out before lever pull")
		if roulette_scene != null:
			roulette_scene.call("start_spin")
			await process_frame
			pending_spin = game_state.call("get_pending_daily_roulette_spin") if game_state.has_method("get_pending_daily_roulette_spin") else {}
			_expect(not pending_spin.is_empty(), "Pulling the Daily Roulette lever creates one pending spin")
			_expect(_safe_int(pending_spin.get("reward_number", 0)) >= 1 and _safe_int(pending_spin.get("reward_number", 0)) <= 14, "Lever-created pending spin uses a 1-14 result row")
			var pending_reward_number := _safe_int(pending_spin.get("reward_number", -1))
			roulette_scene.call("_return_to_scene_without_claim")
			for _frame_index in range(8):
				await process_frame
			var resume_menu := await _wait_for_current_main_menu_scene()
			_expect(resume_menu != null, "Leaving after lever pull returns to the main menu")
			if resume_menu != null:
				resume_menu.call("_show_screen", "daily")
				resume_menu.call("_refresh_daily_menu")
				await process_frame
				var resume_root := _node(resume_menu, "Canvas/ContentLayer/Screens/DailyMenu/RecoveredLayout/Scroll/Content/DailyRoot") as Control
				var resume_button := _node(resume_root, "RoulettePanel/SpinButton") as TextureButton
				_expect(_label_text(resume_root, "RoulettePanel/TimerLabel") == "FINISH SPIN", "Pending Daily Roulette panel asks the player to finish the spin")
				_expect(_label_text(resume_button, "Text") == "RESUME", "Pending Daily Roulette panel offers RESUME")
				if resume_button != null:
					resume_button.emit_signal("pressed")
			roulette_scene = await _wait_for_roulette_scene()
			_expect(roulette_scene != null, "Daily Roulette pending spin reopens after pending creation")
			if roulette_scene != null:
				var resumed_payload: Dictionary = roulette_scene.call("debug_get_daily_roulette_payload")
				_expect(_safe_int(resumed_payload.get("reward_number", 0)) == pending_reward_number, "Resumed RouletteSpinScene keeps the same pending reward number")

	if is_instance_valid(roulette_scene):
		roulette_scene.queue_free()
		roulette_scene = null
	for _frame_index in range(4):
		await process_frame
	await _check_loss_result_close_locks_once(game_state)

	if is_instance_valid(roulette_scene):
		roulette_scene.queue_free()
	if is_instance_valid(menu):
		menu.queue_free()
	await process_frame
	_finish()


func _check_daily_mission_timer_copy(menu: Node) -> void:
	menu.call("_show_screen", "mission")
	menu.call("_refresh_mission_menu")
	var timer_text := _label_text(menu, "Canvas/ContentLayer/Screens/MissionMenu/RecoveredLayout/Scroll/Content/SummaryPanel/TimerLabel")
	_expect(timer_text.begins_with("DAILY RESET IN"), "Daily Missions timer clearly says how long remains until daily reset")
	menu.set("_mission_board_tab", "weekly")
	menu.call("_refresh_mission_menu")
	timer_text = _label_text(menu, "Canvas/ContentLayer/Screens/MissionMenu/RecoveredLayout/Scroll/Content/SummaryPanel/TimerLabel")
	_expect(timer_text.begins_with("WEEKLY RESET IN"), "Weekly Missions timer clearly says how long remains until weekly reset")
	menu.set("_mission_board_tab", "daily")


func _check_loss_result_close_locks_once(game_state: Node) -> void:
	var clean_profile: Dictionary = game_state.call("_sanitize_player_profile", {})
	clean_profile["profile_setup_complete"] = true
	clean_profile["username"] = "Tester"
	game_state.set("player_profile", clean_profile)
	var snapshot: Dictionary = game_state.call("get_daily_roulette_snapshot") if game_state.has_method("get_daily_roulette_snapshot") else {}
	var reset_stamp := str(snapshot.get("daily_reset_stamp", ""))
	var loss_spin: Dictionary = game_state.call("_build_daily_roulette_pending_spin_for_number", reset_stamp, 11) if game_state.has_method("_build_daily_roulette_pending_spin_for_number") else {}
	game_state.player_profile["daily_roulette_state"] = {
		"last_spin_reset_stamp": "",
		"pending_spin": loss_spin,
	}
	var before_profile := _profile_counter_snapshot(game_state)
	var loss_menu := MainMenuScene.instantiate()
	root.add_child(loss_menu)
	await process_frame
	loss_menu.call("_show_screen", "daily")
	loss_menu.call("_refresh_daily_menu")
	await process_frame
	var loss_root := _node(loss_menu, "Canvas/ContentLayer/Screens/DailyMenu/RecoveredLayout/Scroll/Content/DailyRoot") as Control
	var resume_button := _node(loss_root, "RoulettePanel/SpinButton") as TextureButton
	_expect(_label_text(loss_root, "RoulettePanel/TimerLabel") == "FINISH SPIN", "Loss pending panel asks the player to finish the spin")
	_expect(_label_text(resume_button, "Text") == "RESUME", "Loss pending panel offers RESUME")
	if resume_button != null:
		resume_button.emit_signal("pressed")
	var roulette_scene := await _wait_for_roulette_scene()
	_expect(roulette_scene != null, "Loss pending spin opens RouletteSpinScene")
	if roulette_scene != null:
		var payload: Dictionary = roulette_scene.call("debug_get_daily_roulette_payload")
		_expect(_safe_int(payload.get("reward_number", 0)) == 11, "Loss pending spin keeps reward row 11")
		_expect(not _safe_bool(payload.get("is_win", true)), "Loss pending spin is marked as a loss")
		roulette_scene.call("debug_force_result")
		await process_frame
		_expect(_label_text(roulette_scene, "Canvas/OverlayRoot/ResultPopup/ResultLabel") == "MISS", "Loss result popup says MISS")
		_expect(_label_text(roulette_scene, "Canvas/OverlayRoot/ResultPopup/RewardAmount") == "NO PRIZE", "Loss result popup says NO PRIZE")
		roulette_scene.call("_close_result_popup")
		for _frame_index in range(8):
			await process_frame
	_expect(_profile_counter_snapshot(game_state) == before_profile, "Closing a loss result grants no reward counters")
	snapshot = game_state.call("get_daily_roulette_snapshot") if game_state.has_method("get_daily_roulette_snapshot") else {}
	_expect(_as_dictionary(snapshot.get("pending_spin", {})).is_empty(), "Closing a loss result clears pending_spin")
	_expect(bool(snapshot.get("claimed", false)), "Closing a loss result locks the daily spin until reset")
	var duplicate: Dictionary = game_state.call("complete_daily_roulette_spin") if game_state.has_method("complete_daily_roulette_spin") else {}
	_expect(bool(duplicate.get("already_claimed", false)), "Duplicate loss completion returns already claimed")
	_expect(_profile_counter_snapshot(game_state) == before_profile, "Duplicate loss completion grants nothing")
	var claimed_menu := await _wait_for_current_main_menu_scene()
	if claimed_menu != null:
		claimed_menu.call("_show_screen", "daily")
		claimed_menu.call("_refresh_daily_menu")
		await process_frame
		var claimed_root := _node(claimed_menu, "Canvas/ContentLayer/Screens/DailyMenu/RecoveredLayout/Scroll/Content/DailyRoot") as Control
		var claimed_button := _node(claimed_root, "RoulettePanel/SpinButton") as TextureButton
		_expect(_label_text(claimed_button, "Text") == "CLAIMED", "Completed loss panel disables the daily spin as CLAIMED")
		_expect(claimed_button == null or claimed_button.disabled, "Completed loss spin button is disabled")
		_expect(_label_text(claimed_root, "RoulettePanel/TimerLabel").begins_with("NEXT SPIN"), "Completed loss panel shows the next spin countdown")
	if is_instance_valid(loss_menu):
		loss_menu.queue_free()


func _wait_for_roulette_scene() -> Node:
	for _frame_index in range(90):
		var roulette_scene := _find_roulette_scene()
		if roulette_scene != null:
			return roulette_scene
		await process_frame
	return null


func _wait_for_current_main_menu_scene() -> Node:
	for _frame_index in range(90):
		if is_instance_valid(current_scene) and not current_scene.is_queued_for_deletion() and current_scene.has_method("_refresh_daily_menu"):
			return current_scene
		await process_frame
	return null


func _find_roulette_scene() -> Node:
	if is_instance_valid(current_scene) and not current_scene.is_queued_for_deletion() and current_scene.has_method("debug_is_daily_roulette_spin_active"):
		return current_scene
	for child: Node in root.get_children():
		if is_instance_valid(child) and not child.is_queued_for_deletion() and child.has_method("debug_is_daily_roulette_spin_active"):
			return child
	return null


func _node(root_node: Node, path: String) -> Node:
	if root_node == null:
		return null
	return root_node.get_node_or_null(path)


func _label_text(root_node: Node, path: String) -> String:
	var label := _node(root_node, path) as Label
	return label.text if label != null else ""


func _finish() -> void:
	if _failures.is_empty():
		print("DAILY_ROULETTE_MENU_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("DAILY_ROULETTE_MENU_SMOKE_FAIL")
	quit(1)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)


func _as_dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


func _profile_counter_snapshot(game_state: Node) -> Dictionary:
	var profile: Dictionary = _as_dictionary(game_state.get("player_profile"))
	return {
		"gems": _safe_int(profile.get("gems", 0)),
		"gold": _safe_int(profile.get("gold", 0)),
		"daily_key": _safe_int(profile.get("daily_key", 0)),
		"battle_wine": _safe_int(profile.get("battle_wine", 0)),
		"hell_wine": _safe_int(profile.get("hell_wine", 0)),
		"random_box": _safe_int(profile.get("random_box", 0)),
		"attendance_tickets": _safe_int(profile.get("attendance_tickets", 0)),
	}


func _safe_int(value: Variant, fallback: int = 0) -> int:
	if value == null:
		return fallback
	if value is int or value is float:
		return int(value)
	var text := str(value).strip_edges()
	if text.is_valid_int():
		return int(text)
	return fallback


func _safe_bool(value: Variant) -> bool:
	if value is bool:
		return bool(value)
	if value is int or value is float:
		return int(value) != 0
	var text := str(value).strip_edges().to_lower()
	return ["1", "true", "yes", "on"].has(text)
