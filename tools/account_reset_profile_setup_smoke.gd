extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")
const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const TEST_DISABLE_SAVE_META := "codex_disable_persistence"

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await _dispose_existing_game_state()
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta(TEST_DISABLE_SAVE_META, true)
	root.add_child(state)
	await _settle_frames(4)
	state.set("_online_social_auth", {})
	if state.has_method("_default_online_social_cache"):
		state.set("_online_social_cache", state.call("_default_online_social_cache"))
	if state.has_method("complete_profile_setup"):
		state.call("complete_profile_setup", "ResetSmoke", "res://ref/sprites/qb_t_288.png", -1, 0)
	await _settle_frames(4)

	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(10)
	if menu.has_method("_show_screen"):
		menu.call("_show_screen", "myinfo", false)
	await _settle_frames(6)

	var reset_open := menu.get_node_or_null("Canvas/ContentLayer/Screens/MyinfoMenu/Scroll/Content/SaveDataPanel/ResetButton") as TextureButton
	_expect(reset_open != null, "My Info reset button exists.")
	await _press(reset_open)
	await _settle_frames(4)
	var reset_popup := menu.get_node_or_null("Canvas/ContentLayer/Screens/MyinfoMenu/ResetConfirmPopup") as Control
	_expect(reset_popup != null and reset_popup.visible, "Reset confirmation popup opens from the real button.")

	var reset_confirm := menu.get_node_or_null("Canvas/ContentLayer/Screens/MyinfoMenu/ResetConfirmPopup/PopupPanel/ConfirmButton") as TextureButton
	_expect(reset_confirm != null, "Reset confirmation button exists.")
	await _press(reset_confirm)
	await _settle_frames(20)

	var profile: Dictionary = state.call("get_player_profile_snapshot")
	_expect(not bool(profile.get("profile_setup_complete", true)), "Account reset clears profile setup completion.")
	_expect(reset_popup != null and not reset_popup.visible, "Reset confirmation popup closes after reset.")
	var info_popup := menu.get_node_or_null("Canvas/OverlayLayer/InfoPopup") as Control
	var info_title := menu.get_node_or_null("Canvas/OverlayLayer/InfoPopup/Title") as Label
	_expect(info_popup != null and info_popup.visible, "Account reset result popup is visible.")
	_expect(info_title != null and info_title.text == "ACCOUNT RESET", "Account reset result popup has the expected title.")
	var setup_overlay := menu.get_node_or_null("Canvas/OverlayLayer/ProfileSetupOverlay") as Control
	_expect(setup_overlay == null or not setup_overlay.visible, "Profile creator waits until the account reset popup is dismissed.")

	var info_close := menu.get_node_or_null("Canvas/OverlayLayer/InfoPopup/CloseButton") as TextureButton
	_expect(info_close != null, "Account reset result popup has an OK button.")
	await _press(info_close)
	await _settle_frames(60)
	_expect(info_popup != null and not info_popup.visible, "Account reset popup OK button can be pressed.")
	setup_overlay = menu.get_node_or_null("Canvas/OverlayLayer/ProfileSetupOverlay") as Control
	_expect(setup_overlay != null and setup_overlay.visible, "Profile creator appears after dismissing the account reset popup.")

	if menu.has_method("_show_info_popup"):
		menu.call("_show_info_popup", "PROFILE SETUP", "Overlay-close actions still work while profile setup is visible.")
	await _settle_frames(4)
	_expect(info_popup != null and info_popup.visible, "Test info popup can appear above profile creator.")
	await _press(info_close)
	await _settle_frames(60)
	_expect(info_popup != null and not info_popup.visible, "Popup OK button works while profile creator is visible.")

	_finish(state, menu)


func _press(button: TextureButton) -> void:
	if button == null:
		return
	button.pressed.emit()


func _finish(state: Node, menu: Node) -> void:
	if menu != null and is_instance_valid(menu):
		menu.queue_free()
	if state != null and is_instance_valid(state):
		state.queue_free()
	await _settle_frames(4)
	if _failures.is_empty():
		print("ACCOUNT_RESET_PROFILE_SETUP_SMOKE_OK")
		quit(0)
		return
	for failure: String in _failures:
		push_error(failure)
	print("ACCOUNT_RESET_PROFILE_SETUP_SMOKE_FAIL")
	quit(1)


func _dispose_existing_game_state() -> void:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.queue_free()
		await _settle_frames(2)


func _settle_frames(count: int) -> void:
	for _index in range(count):
		await process_frame


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("[OK] ", message)
	elif not _failures.has(message):
		_failures.append(message)
