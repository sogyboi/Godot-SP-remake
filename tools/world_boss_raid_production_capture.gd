extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const BattleScene := preload("res://scenes/battlescene.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

const VIEWPORT_SIZE := Vector2i(640, 1136)
const OUT_DIR := "res://artifacts/screenshots/world_boss_raid_production"
const TEST_DISABLE_SAVE_META := "codex_disable_persistence"
const MODES := ["worldboss", "raid", "bossraid"]
const BRANCHES := ["win", "timeout", "quit", "defeat"]

var _failures: Array[String] = []
var _created_game_state := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(VIEWPORT_SIZE)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_size = VIEWPORT_SIZE
	root.size = VIEWPORT_SIZE

	var game_state := _ensure_game_state()
	if game_state.has_method("reset_session_from_seed"):
		game_state.call("reset_session_from_seed")
	if game_state.has_method("complete_profile_setup"):
		game_state.call("complete_profile_setup", "Player", "res://ref/sprites/qb_t_288.png")
	await _settle_frames(4)
	await _capture_menu_modes(game_state)
	await _capture_battle_modes(game_state)
	if _created_game_state and is_instance_valid(game_state):
		game_state.queue_free()
	await _settle_frames(4)
	if _failures.is_empty():
		print("WORLD_BOSS_RAID_PRODUCTION_CAPTURE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("WORLD_BOSS_RAID_PRODUCTION_CAPTURE_FAIL")
	quit(1)


func _ensure_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.set_meta(TEST_DISABLE_SAVE_META, true)
		return existing
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta(TEST_DISABLE_SAVE_META, true)
	root.add_child(game_state)
	_created_game_state = true
	return game_state


func _capture_menu_modes(game_state: Node) -> void:
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(24)
	for mode_id in MODES:
		if game_state.has_method("set_worldboss_raid_selected_mode"):
			game_state.call("set_worldboss_raid_selected_mode", mode_id)
		if mode_id == "bossraid" and game_state.has_method("set_bossraid_selected_friend"):
			game_state.call("set_bossraid_selected_friend", "FR-1003")
		if menu.has_method("debug_open_visual_target"):
			menu.call("debug_open_visual_target", "worldboss")
		await _settle_frames(8)
		if menu.has_method("debug_visual_target_ready") and not bool(menu.call("debug_visual_target_ready", "worldboss")):
			_fail("Main menu WorldBoss visual target was not ready for %s." % mode_id)
		_capture("world_boss_raid_production_menu_%s.png" % mode_id)
	_force_worldboss_capture_state(game_state, "worldboss", {
		"attempts": 0,
		"reward_ready": true,
		"result": {
			"mode": "worldboss",
			"label": "Worldboss Win",
			"damage": 23456,
			"block": 51,
			"boss_hp_before": 88000,
			"boss_hp_after": 64544,
			"rank_delta": 4,
			"last_endpoint": "worldboss_attack_end",
			"status": "committed",
		},
	})
	if game_state.has_method("set_worldboss_raid_selected_mode"):
		game_state.call("set_worldboss_raid_selected_mode", "worldboss")
	if menu.has_method("_refresh_worldboss_raid_menu"):
		menu.call("_refresh_worldboss_raid_menu")
	await _settle_frames(8)
	_capture("world_boss_raid_production_menu_result_claim_no_attempt.png")
	_force_worldboss_capture_state(game_state, "bossraid", {
		"attempts": 1,
		"selected_friend_code": "FR-1003",
		"stale_friend": true,
	})
	if game_state.has_method("set_worldboss_raid_selected_mode"):
		game_state.call("set_worldboss_raid_selected_mode", "bossraid")
	if menu.has_method("_refresh_worldboss_raid_menu"):
		menu.call("_refresh_worldboss_raid_menu")
	await _settle_frames(8)
	_capture("world_boss_raid_production_menu_stale_helper_disabled.png")
	if is_instance_valid(menu):
		menu.queue_free()
	await _settle_frames(4)


func _capture_battle_modes(game_state: Node) -> void:
	for mode_id in MODES:
		var config := _battle_config(game_state, mode_id, "capture_%s_main" % mode_id)
		var battle := await _launch_battle_capture(game_state, config)
		if battle != null:
			_capture("world_boss_raid_production_battle_%s_intro.png" % mode_id)
			if battle.has_method("debug_worldboss_raid_resolve_sample_player_match"):
				await battle.call("debug_worldboss_raid_resolve_sample_player_match")
				await _settle_frames(6)
				_capture("world_boss_raid_production_battle_%s_counters.png" % mode_id)
			battle.queue_free()
			await _settle_frames(4)
		for branch in BRANCHES:
			var branch_config := _battle_config(game_state, mode_id, "capture_%s_%s" % [mode_id, branch])
			var branch_battle := await _launch_battle_capture(game_state, branch_config)
			if branch_battle == null:
				continue
			if branch_battle.has_method("debug_worldboss_raid_force_end_branch"):
				branch_battle.call("debug_worldboss_raid_force_end_branch", branch)
			var victory: bool = branch == "win"
			branch_battle.set("battle_state", 3 if victory else 4)
			if branch_battle.has_method("_show_end_screen"):
				branch_battle.call("_show_end_screen", victory)
			await _settle_frames(8)
			_capture("world_boss_raid_production_battle_%s_result_%s.png" % [mode_id, branch])
			branch_battle.queue_free()
			await _settle_frames(4)


func _battle_config(game_state: Node, mode_id: String, attempt_id: String) -> Dictionary:
	if not game_state.has_method("build_worldboss_raid_battle_config"):
		_fail("GameState is missing build_worldboss_raid_battle_config.")
		return {}
	var config: Dictionary = game_state.call("build_worldboss_raid_battle_config", mode_id, attempt_id, "FR-1003" if mode_id == "bossraid" else "")
	if config.is_empty():
		_fail("Battle config was empty for %s." % mode_id)
	return config


func _launch_battle_capture(game_state: Node, config: Dictionary) -> Node:
	if config.is_empty():
		return null
	if game_state.has_method("set_pending_battle_config"):
		game_state.call("set_pending_battle_config", config)
	var battle := BattleScene.instantiate()
	if battle.has_method("configure_visual_capture_mode"):
		battle.call("configure_visual_capture_mode", true)
	root.add_child(battle)
	await _settle_frames(12)
	if not battle.has_method("debug_worldboss_raid_runtime_state"):
		_fail("BattleScene capture runtime state API is unavailable.")
		battle.queue_free()
		await _settle_frames(2)
		return null
	var runtime_state: Dictionary = battle.call("debug_worldboss_raid_runtime_state")
	if not bool(runtime_state.get("enabled", false)):
		_fail("BattleScene production runtime was not enabled for %s." % str(config.get("id", "")))
	return battle


func _capture(file_name: String) -> void:
	var output_dir := ProjectSettings.globalize_path(OUT_DIR)
	var make_dir_error := DirAccess.make_dir_recursive_absolute(output_dir)
	if make_dir_error != OK:
		_fail("Could not create screenshot directory: %s" % error_string(make_dir_error))
		return
	var viewport_texture := root.get_texture()
	if viewport_texture == null:
		_fail("Viewport texture was unavailable; run this capture without --headless.")
		return
	var viewport_image := viewport_texture.get_image()
	if viewport_image == null:
		_fail("Viewport image was unavailable; run this capture without --headless.")
		return
	var full_path := output_dir.path_join(file_name)
	var save_error := viewport_image.save_png(full_path)
	if save_error != OK:
		_fail("Could not save production WorldBoss/Raid capture %s: %s" % [file_name, error_string(save_error)])
	else:
		print("CAPTURE=%s" % full_path)


func _force_worldboss_capture_state(game_state: Node, mode_id: String, patch: Dictionary) -> void:
	var profile: Dictionary = game_state.get("player_profile") if game_state.get("player_profile") is Dictionary else {}
	var state: Dictionary = profile.get("worldboss_raid_state", {}) if profile.get("worldboss_raid_state", {}) is Dictionary else {}
	state["selected_mode"] = mode_id
	if patch.has("selected_friend_code"):
		state["selected_friend_code"] = str(patch.get("selected_friend_code", ""))
	var attempts_key := "%s_attempts" % mode_id
	if mode_id == "worldboss":
		attempts_key = "worldboss_attempts"
	elif mode_id == "bossraid":
		attempts_key = "bossraid_attempts"
	if patch.has("attempts"):
		state[attempts_key] = int(patch.get("attempts", 0))
	if patch.has("reward_ready"):
		var claims: Dictionary = state.get("reward_claims", {}) if state.get("reward_claims", {}) is Dictionary else {}
		var claim_row: Dictionary = claims.get(mode_id, {}) if claims.get(mode_id, {}) is Dictionary else {}
		claim_row["ready"] = bool(patch.get("reward_ready", false))
		claim_row["claimed"] = false
		claims[mode_id] = claim_row
		state["reward_claims"] = claims
	if patch.has("result"):
		state["result_history"] = [patch.get("result", {})]
	if bool(patch.get("stale_friend", false)):
		var friends: Array = state.get("friend_rows", []) if state.get("friend_rows", []) is Array else []
		for index in range(friends.size()):
			var friend: Dictionary = friends[index] if friends[index] is Dictionary else {}
			if str(friend.get("friend_code", "")) == str(state.get("selected_friend_code", "")):
				friend["stale"] = true
				friend["helper_stale"] = true
				friends[index] = friend
		state["friend_rows"] = friends
	profile["worldboss_raid_state"] = state
	game_state.set("player_profile", profile)


func _settle_frames(count: int) -> void:
	for _i in range(count):
		await process_frame


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)
