extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")
const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")

const OUTPUT_PATH := "res://artifacts/account_levelup_popup_current.png"

var _failures: Array[String] = []
var _state: Node


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(640, 1136))
	root.size = Vector2i(640, 1136)
	_state = _create_isolated_game_state()
	_seed_levelup_profile()
	_commit_levelup_reward()

	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(8)
	await _show_popup_if_needed(menu)

	var popup := menu.get_node_or_null("Canvas/OverlayLayer/AccountLevelUpPopup") as Control
	if popup == null or not popup.visible:
		_fail("Account level-up popup was not visible for capture.")
	else:
		_capture_viewport()

	if is_instance_valid(menu):
		menu.queue_free()
	if is_instance_valid(_state):
		_state.queue_free()
	await _settle_frames(2)

	if _failures.is_empty():
		print("ACCOUNT_LEVELUP_POPUP_CAPTURE_OK %s" % ProjectSettings.globalize_path(OUTPUT_PATH))
		quit(0)
		return
	for failure: String in _failures:
		push_error("FAIL: %s" % failure)
	print("ACCOUNT_LEVELUP_POPUP_CAPTURE_FAIL")
	quit(1)


func _create_isolated_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.queue_free()
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta("codex_disable_persistence", true)
	root.add_child(game_state)
	return game_state


func _seed_levelup_profile() -> void:
	var profile: Dictionary = _state.call("get_player_profile_snapshot") as Dictionary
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


func _show_popup_if_needed(menu: Node) -> void:
	var popup := menu.get_node_or_null("Canvas/OverlayLayer/AccountLevelUpPopup") as Control
	if popup != null and popup.visible:
		return
	if not _state.has_method("peek_pending_account_levelup_notice"):
		return
	var notice: Dictionary = _state.call("peek_pending_account_levelup_notice") as Dictionary
	if notice.is_empty() or not menu.has_method("_show_account_levelup_popup"):
		return
	menu.call("_show_account_levelup_popup", notice)
	await _settle_frames(8)


func _capture_viewport() -> void:
	var absolute_path := ProjectSettings.globalize_path(OUTPUT_PATH)
	var directory := absolute_path.get_base_dir()
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		_fail("Unable to create capture directory: %s" % directory)
		return
	var viewport := root.get_viewport()
	if viewport == null:
		_fail("Viewport unavailable for capture.")
		return
	var image := viewport.get_texture().get_image()
	if image == null:
		_fail("Viewport image capture failed.")
		return
	if image.save_png(absolute_path) != OK:
		_fail("Unable to save capture: %s" % absolute_path)


func _settle_frames(count: int) -> void:
	for _i: int in range(count):
		await process_frame


func _fail(message: String) -> void:
	_failures.append(message)
