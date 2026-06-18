extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

var _state: Node = null
var _had_original_notice_id := false
var _original_notice_id: Variant = null


class FakeGameState:
	extends Node

	signal player_profile_changed

	var player_profile := {
		"username": "Tester",
		"gems": 100,
		"gold": 1000,
		"wine": 3,
		"level": 6,
		"profile_setup_complete": true,
		"profile_picture_path": "res://ref/sprites/qb_t_288.png",
		"music_enabled": false,
		"sound_enabled": false,
	}

	func get_player_profile_snapshot() -> Dictionary:
		return player_profile.duplicate(true)

	func save_game() -> void:
		pass


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_state = root.get_node_or_null("GameState")
	if _state == null:
		_state = FakeGameState.new()
		_state.name = "GameState"
		root.add_child(_state)
	var profile := _profile_snapshot()
	_had_original_notice_id = profile.has("notice_latest_read_id")
	_original_notice_id = profile.get("notice_latest_read_id", null)
	profile["notice_latest_read_id"] = ""
	_state.set("player_profile", profile)

	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame

	menu.call("_show_screen", "notice")
	await process_frame
	menu.call("_refresh_notice_menu")
	await process_frame

	var layout := menu.get_node_or_null("Canvas/ContentLayer/Screens/NoticeMenu/RecoveredLayout") as Control
	if layout == null:
		_fail("Notice recovered layout was not created.")
		return
	var feed := layout.get_node_or_null("Scroll/Content") as VBoxContainer
	if feed == null:
		_fail("Notice feed scroll content was not created.")
		return
	if feed.get_node_or_null("NoticeHero") == null:
		_fail("Notice hero panel is missing.")
		return
	var notices: Array = menu.call("_notice_feed")
	if notices.is_empty():
		_fail("Notice feed data was empty.")
		return
	var rows := 0
	for child: Node in feed.get_children():
		if child.name.begins_with("NoticeRow"):
			rows += 1
	if rows != notices.size():
		_fail("Notice feed rendered %d entries, expected %d notice data entries." % [rows, notices.size()])
		return

	var latest_id := str(menu.call("_notice_latest_id"))
	if latest_id == "":
		_fail("Latest notice id was empty.")
		return
	var latest_entry: Dictionary = menu.call("_notice_entry_by_id", latest_id)
	if latest_entry.is_empty():
		_fail("Latest notice id %s did not resolve to a notice entry." % latest_id)
		return
	_check_notice_read_id_sanitizer(latest_id)
	var shortcut_label := menu.get_node_or_null("Canvas/HubLayer/NoticeShortcut/PatchNotesLabel") as Label
	if shortcut_label == null or shortcut_label.text != "PATCH NOTES":
		_fail("Notice shortcut did not switch to the PATCH NOTES runtime label.")
		return
	var shortcut_badge := menu.get_node_or_null("Canvas/HubLayer/NoticeShortcut/Badge") as Label
	if shortcut_badge == null:
		_fail("Notice shortcut badge label is missing.")
		return
	if shortcut_badge.visible:
		_fail("Unread local patch notes should not show the hub update badge.")
		return
	var hero_unread_chip := layout.get_node_or_null("Scroll/Content/NoticeHero/NewChip") as Control
	if hero_unread_chip == null or not hero_unread_chip.visible:
		_fail("Unread latest notice did not show the Notice menu hero NEW chip.")
		return
	var first_row_unread_chip := layout.get_node_or_null("Scroll/Content/NoticeRow0/NewChip") as Control
	if first_row_unread_chip == null or not first_row_unread_chip.visible:
		_fail("Unread latest notice did not show the Notice row NEW chip.")
		return

	var converted := str(menu.call("_notice_markdown_to_bbcode", "# Title\n- **Bold** and `Code`"))
	if not converted.contains("[b]Bold[/b]") or not converted.contains("[code]Code[/code]") or not converted.contains("[color=#d9c6a0]-[/color]"):
		_fail("Markdown-to-BBCode conversion did not preserve expected formatting.")
		return

	menu.call("_open_notice_detail", latest_id)
	await process_frame
	var detail := layout.get_node_or_null("DetailView") as Control
	if detail == null or not detail.visible:
		_fail("Notice detail view did not open.")
		return
	var body := detail.get_node_or_null("Scroll/Body") as RichTextLabel
	var expected_snippet := _first_notice_body_snippet(latest_entry)
	if body == null or expected_snippet == "" or not str(body.get_parsed_text()).contains(expected_snippet):
		_fail("Notice detail body did not render the latest patch note snippet: %s" % expected_snippet)
		return
	if str(_profile_snapshot().get("notice_latest_read_id", "")) != latest_id:
		_fail("Opening the latest notice did not persist notice_latest_read_id.")
		return
	menu.call("_refresh_main_shortcut_badges")
	await process_frame
	if shortcut_badge.visible:
		_fail("Hub update badge became visible after reading local patch notes.")
		return

	if not bool(menu.call("_trigger_back_navigation")):
		_fail("Back navigation did not handle closing notice detail.")
		return
	await process_frame
	if str(menu.get("_current_screen")) != "notice" or detail.visible:
		_fail("Back navigation did not return from notice detail to the feed.")
		return
	var hero_chip := layout.get_node_or_null("Scroll/Content/NoticeHero/NewChip") as Control
	if hero_chip != null and hero_chip.visible:
		_fail("Notice hero NEW chip stayed visible after reading the latest note.")
		return
	var row_chip := layout.get_node_or_null("Scroll/Content/NoticeRow0/NewChip") as Control
	if row_chip != null and row_chip.visible:
		_fail("Notice row NEW chip stayed visible after reading the latest note.")
		return

	print("NOTICE_MENU_PATCH_NOTES_SMOKE_OK")
	_restore_notice_read_state()
	quit()


func _profile_snapshot() -> Dictionary:
	if _state != null and _state.has_method("get_player_profile_snapshot"):
		return (_state.call("get_player_profile_snapshot") as Dictionary).duplicate(true)
	if _state != null:
		return (_state.get("player_profile") as Dictionary).duplicate(true)
	return {}


func _restore_notice_read_state() -> void:
	if _state == null:
		return
	var profile := _profile_snapshot()
	if _had_original_notice_id:
		profile["notice_latest_read_id"] = _original_notice_id
	else:
		profile.erase("notice_latest_read_id")
	_state.set("player_profile", profile)
	if _state.has_method("save_game"):
		_state.call("save_game")


func _check_notice_read_id_sanitizer(latest_id: String) -> void:
	var state := GameStateScript.new()
	var sanitized_variant: Variant = state.call("_sanitize_player_profile", {"notice_latest_read_id": latest_id})
	if sanitized_variant is not Dictionary:
		_fail("GameState profile sanitizer did not return a dictionary.")
		return
	var sanitized := sanitized_variant as Dictionary
	if str(sanitized.get("notice_latest_read_id", "")) != latest_id:
		_fail("GameState profile sanitizer dropped notice_latest_read_id; read state would reset on boot.")


func _first_notice_body_snippet(entry: Dictionary) -> String:
	var body_md := str(entry.get("body_md", "")).strip_edges()
	for raw_line: String in body_md.split("\n"):
		var line := raw_line.strip_edges()
		if line == "":
			continue
		if line.begins_with("#"):
			line = line.trim_prefix("#").strip_edges()
		if line.begins_with("- "):
			line = line.substr(2).strip_edges()
		return line
	return ""


func _fail(message: String) -> void:
	_restore_notice_read_state()
	push_error(message)
	quit(1)
