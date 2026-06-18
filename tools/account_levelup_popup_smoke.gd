extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")
const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const TEST_DISABLE_SAVE_META := "codex_disable_persistence"

var _failures: Array[String] = []
var _state: Node
var _created_state := false
var _original_profile: Dictionary = {}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_state = _get_or_create_game_state()
	await process_frame
	await process_frame
	_original_profile = _profile_snapshot()

	_check_upgrade_baseline()
	_seed_levelup_profile()
	_commit_levelup_reward()

	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	await process_frame

	_check_popup_visible(menu)
	_dismiss_popup(menu)
	await process_frame

	_check_notice_consumed()
	root.remove_child(menu)
	menu.queue_free()
	_restore_state()

	if _failures.is_empty():
		print("ACCOUNT_LEVELUP_POPUP_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	quit(1)


func _get_or_create_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.set_meta(TEST_DISABLE_SAVE_META, true)
		return existing
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta(TEST_DISABLE_SAVE_META, true)
	root.add_child(game_state)
	_created_state = true
	return game_state


func _profile_snapshot() -> Dictionary:
	if _state != null and _state.has_method("get_player_profile_snapshot"):
		return (_state.call("get_player_profile_snapshot") as Dictionary).duplicate(true)
	if _state != null:
		return (_state.get("player_profile") as Dictionary).duplicate(true)
	return {}


func _check_upgrade_baseline() -> void:
	var old_profile := {
		"username": "Returning Player",
		"level": 20,
		"exp": 0,
		"exp_to_next": 880,
		"profile_setup_complete": true,
		"profile_picture_path": "res://ref/sprites/qb_t_288.png",
	}
	var sanitized := _state.call("_sanitize_player_profile", old_profile) as Dictionary
	if int(sanitized.get("account_levelup_seen_level", 0)) != 20:
		_fail("Old save migration did not seed seen level to the current account level.")
	if not (sanitized.get("pending_account_levelup_notice", {}) as Dictionary).is_empty():
		_fail("Old save migration created a retroactive level-up popup.")


func _seed_levelup_profile() -> void:
	var profile := _profile_snapshot()
	profile["username"] = "Level Tester"
	profile["profile_setup_complete"] = true
	profile["music_enabled"] = false
	profile["sound_enabled"] = false
	profile["level"] = 1
	profile["exp"] = 119
	profile["exp_to_next"] = 120
	profile["account_levelup_seen_level"] = 1
	profile["pending_account_levelup_notice"] = {}
	_state.set("player_profile", profile)


func _commit_levelup_reward() -> void:
	if not _state.has_method("commit_battle_victory_rewards"):
		_fail("GameState is missing commit_battle_victory_rewards.")
		return
	_state.call("commit_battle_victory_rewards", {}, {}, 2881, 0, false, 0)
	var profile := _profile_snapshot()
	if int(profile.get("level", 0)) != 11:
		_fail("Battle EXP did not advance the account from level 1 to 11.")
	var pending := _state.call("peek_pending_account_levelup_notice") as Dictionary
	if pending.is_empty():
		_fail("Level-up notice was not queued after battle EXP.")
		return
	if int(pending.get("old_level", 0)) != 1 or int(pending.get("new_level", 0)) != 11:
		_fail("Level-up notice stored the wrong level range: %s" % str(pending))
	if int(pending.get("levels_gained", 0)) != 10:
		_fail("Level-up notice did not preserve the multi-level gain.")
	if int(pending.get("exp_gained", 0)) != 2881:
		_fail("Level-up notice did not store the battle EXP gain.")
	var stamina_gains := _as_dictionary(pending.get("stamina_cap_gains", {}))
	if int(stamina_gains.get("quest", 0)) != 10:
		_fail("Level-up notice did not store the quest EN cap gain.")
	if int(stamina_gains.get("battle", 0)) != 1:
		_fail("Level-up notice did not store the Battle Gauge cap gain.")


func _check_popup_visible(menu: Node) -> void:
	var popup := menu.get_node_or_null("Canvas/OverlayLayer/AccountLevelUpPopup") as Control
	if popup == null or not popup.visible:
		_fail("Account level-up popup did not show on the main menu.")
		return
	var level_label := popup.get_node_or_null("Panel/LevelLabel") as Label
	var gain_badge := popup.get_node_or_null("Panel/GainBadge") as Label
	var exp_label := popup.get_node_or_null("Panel/ExpLabel") as Label
	var progress_label := popup.get_node_or_null("Panel/ProgressLabel") as Label
	var stamina_gain_label := popup.get_node_or_null("Panel/StaminaGainLabel") as Label
	var level_art := popup.get_node_or_null("Panel/LevelUpArt") as TextureRect
	if level_label == null or level_label.text != "LEVEL 1 > 11":
		_fail("Level-up popup level text was wrong.")
	if gain_badge == null or gain_badge.text != "+10 LEVELS":
		_fail("Level-up popup did not show the multi-level badge.")
	if exp_label == null or exp_label.text != "EXP +2,881":
		_fail("Level-up popup EXP text was wrong.")
	if progress_label == null or progress_label.text != "NEXT 0 / 520":
		_fail("Level-up popup next-level progress was wrong.")
	if stamina_gain_label == null or not stamina_gain_label.text.contains("EN MAX 30 > 40") or not stamina_gain_label.text.contains("BATTLE MAX 5 > 6"):
		_fail("Level-up popup did not show stamina cap gains.")
	if level_art == null or level_art.texture == null or level_art.texture.get_width() < 100:
		_fail("Level-up popup did not use the levelup.png atlas art.")


func _dismiss_popup(menu: Node) -> void:
	if menu.has_method("_dismiss_account_levelup_popup"):
		menu.call("_dismiss_account_levelup_popup")
	else:
		_fail("Main menu is missing the level-up popup dismiss method.")


func _check_notice_consumed() -> void:
	var pending := _state.call("peek_pending_account_levelup_notice") as Dictionary
	if not pending.is_empty():
		_fail("Dismissing the popup did not clear the pending level-up notice.")
	var profile := _profile_snapshot()
	if int(profile.get("account_levelup_seen_level", 0)) != 11:
		_fail("Dismissing the popup did not mark the new account level as seen.")


func _restore_state() -> void:
	if _state == null:
		return
	if not _original_profile.is_empty():
		_state.set("player_profile", _original_profile.duplicate(true))
	if _created_state and is_instance_valid(_state):
		root.remove_child(_state)
		_state.queue_free()


func _fail(message: String) -> void:
	_failures.append(message)


func _as_dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}
