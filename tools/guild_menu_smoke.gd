extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")


func _initialize() -> void:
	call_deferred("_run")


func _get_or_create_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		return existing
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	root.add_child(game_state)
	return game_state


func _run() -> void:
	var game_state := _get_or_create_game_state()
	_seed_test_profile(game_state)
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame

	if game_state.has_method("set_guild_selected_mode"):
		game_state.call("set_guild_selected_mode", "joined")
	if game_state.has_method("set_guild_selected_tab"):
		game_state.call("set_guild_selected_tab", 0)
	menu.call("_show_screen", "guild")
	menu.call("_refresh_guild_menu")
	await process_frame

	menu.call("_open_guild_manage_action", "open")
	await process_frame
	var manage := menu.call("_guild_manage_popup") as Control
	if manage == null or not manage.visible:
		_fail("Guild manage popup did not open.")
		return
	if manage.get_node_or_null("TitlePlate") != null:
		_fail("Guild manage popup still has legacy title art.")
		return
	if manage.get_node_or_null("Window") == null or manage.get_node_or_null("NameInput") == null or manage.get_node_or_null("IntroInput") == null:
		_fail("Guild manage popup did not rebuild the expected runtime fields.")
		return
	menu.call("_open_guild_manage_action", "close")
	await process_frame

	menu.call("_open_guild_info_action", "donate")
	await process_frame
	var event_popup := menu.call("_guild_event_popup") as Control
	if event_popup == null or not event_popup.visible:
		_fail("Guild donation prompt did not open in the guild-local popup.")
		return
	var donate_primary := event_popup.get_node_or_null("PrimaryButton") as TextureButton
	if donate_primary == null or str(donate_primary.get_meta("action", "")) != "ui:guild_modal:donate_confirm":
		_fail("Guild donation prompt did not wire its confirm action.")
		return
	if not bool(menu.call("_handle_guild_back")) or event_popup.visible:
		_fail("Guild back handling did not close the donation popup.")
		return

	menu.call("_open_guild_info_action", "attendance")
	await process_frame
	event_popup = menu.call("_guild_event_popup") as Control
	if event_popup == null or not event_popup.visible:
		_fail("Guild attendance result did not open in the guild-local popup.")
		return
	if not bool(menu.call("_handle_guild_back")) or event_popup.visible:
		_fail("Guild back handling did not close the attendance popup.")
		return

	if game_state.has_method("set_guild_selected_tab"):
		game_state.call("set_guild_selected_tab", 2)
	menu.call("_refresh_guild_menu")
	await process_frame
	var war_body := menu.find_child("WarBody", true, false) as Control
	if war_body == null:
		_fail("Guild War tab did not render its body.")
		return
	if war_body.get_node_or_null("BossBox") == null or war_body.get_node_or_null("WeeklyBox") == null or war_body.get_node_or_null("LastResult") == null:
		_fail("Guild War tab did not render boss HP, weekly reward, and last-result clarity fields.")
		return
	var weekly_box := war_body.get_node_or_null("WeeklyBox") as Control
	var weekly_value: Label = null
	if weekly_box != null:
		weekly_value = weekly_box.get_node_or_null("Value") as Label
	if weekly_box == null or weekly_value == null or weekly_value.get_global_rect().end.y > weekly_box.get_global_rect().end.y + 1.0:
		_fail("Guild War weekly reward text does not fit inside its compact status box.")
		return

	if game_state.has_method("set_guild_selected_tab"):
		game_state.call("set_guild_selected_tab", 3)
	menu.call("_refresh_guild_menu")
	await process_frame
	var explorer_body := menu.find_child("ExplorerBody", true, false) as Control
	if explorer_body == null or explorer_body.get_node_or_null("RewardHint") == null:
		_fail("Guild Explorer tab did not render the force/reward status hint.")
		return
	menu.call("_open_guild_explorer_action", "dispatch_or_claim")
	await process_frame
	event_popup = menu.call("_guild_event_popup") as Control
	if event_popup == null or not event_popup.visible:
		_fail("Guild explorer dispatch/claim did not use the guild-local popup.")
		return
	if not bool(menu.call("_handle_guild_back")) or event_popup.visible:
		_fail("Guild back handling did not close the explorer popup.")
		return

	print("GUILD_MENU_SMOKE_OK")
	quit()


func _seed_test_profile(game_state: Node) -> void:
	if game_state == null:
		return
	var profile_variant: Variant = game_state.get("player_profile")
	var profile: Dictionary = profile_variant.duplicate(true) if profile_variant is Dictionary else {}
	profile["gold"] = maxi(int(profile.get("gold", 0)), 25000)
	profile["profile_setup_complete"] = true
	game_state.set("player_profile", profile)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
