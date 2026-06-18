extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const VIEWPORT_SIZE := Vector2i(640, 1136)
const OUT_DIR := "res://artifacts/banner_cleanup_rich_popup"
const HIDDEN_OG_EVENT_IDS := [
	"gold_discount",
	"facebook_page",
	"invite_event",
	"friend_code",
	"event_mission_1",
	"reward_event",
]
const LIVE_OG_EVENT_IDS := [
	"wild_saturn",
	"neptune_dream",
	"hell_boss",
	"sr_evolve",
	"daily_enchant",
	"hellgate_loot",
	"daily_event",
]
const SCREEN_ROUTE_BANNERS := {
	"hell_boss": "hellgate",
	"sr_evolve": "evolve",
	"daily_enchant": "enchant",
	"hellgate_loot": "hellgate",
}
const CHRISTMAS_EVENT_ID := "christmas_cards_december"

var _failures: Array[String] = []
var _menu: Control = null
var _state: Node = null


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(VIEWPORT_SIZE)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_size = VIEWPORT_SIZE
	root.size = VIEWPORT_SIZE
	_state = root.get_node_or_null("/root/GameState")
	if _state != null:
		_state.set_meta("codex_disable_persistence", true)
		_state.player_profile = _state.call("_sanitize_player_profile", {})
		_state.player_profile["profile_setup_complete"] = true
		_state.player_profile["username"] = "Tester"

	_menu = MainMenuScene.instantiate()
	root.add_child(_menu)
	await _settle_frames(12)
	_assert_banner_state("initial")
	_capture("event_banner_carousel_01.png")
	_menu.call("_advance_event_banner_carousel")
	await _settle_frames(8)
	_assert_banner_state("second")
	_capture("event_banner_carousel_02.png")
	_menu.call("_advance_event_banner_carousel")
	await _settle_frames(8)
	_assert_banner_state("third")
	_capture("event_banner_carousel_03.png")
	_menu.call("_open_og_event_list_overlay")
	await _settle_frames(8)
	_assert_event_list_filtered()
	_capture("event_banner_list_filtered.png")
	_hide_overlay("OgEventListOverlay")

	for event_id: String in LIVE_OG_EVENT_IDS:
		await _capture_og_banner_result(event_id)

	if _state != null:
		_state.set_meta("summon_date_override", {"year": 2027, "month": 12, "day": 15})
		_state.set_meta("attendance_month_override", 12)
		_state.set_meta("attendance_year_override", 2027)
	_menu.set_meta("event_banner_date_override", {"year": 2027, "month": 12, "day": 15})
	_menu.call("_refresh_event_banner_ui")
	await _settle_frames(8)
	_menu.call("_handle_event_banner_entry_pressed", "seasonal", CHRISTMAS_EVENT_ID, false)
	await _settle_frames(60)
	_assert_popup(CHRISTMAS_EVENT_ID)
	_capture("event_banner_christmas_popup.png")
	await _capture_christmas_routes()

	if _failures.is_empty():
		print("EVENT_BANNER_CAROUSEL_CAPTURE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("EVENT_BANNER_CAROUSEL_CAPTURE_FAIL")
	quit(1)


func _assert_banner_state(label: String) -> void:
	var dock := _menu.get_node_or_null("Canvas/HubLayer/EventBannerDock") as Control
	if dock == null:
		_fail("%s: event banner dock missing." % label)
		return
	if dock.position.distance_to(Vector2(4.0, 166.0)) > 0.1:
		_fail("%s: event banner dock moved from the OG top-left position." % label)
	var banner := dock.get_node_or_null("EventBannerButton") as TextureButton
	if banner == null or not banner.visible:
		_fail("%s: event banner button missing or hidden." % label)
	if banner != null:
		var action := str(banner.get_meta("action", ""))
		if not action.begins_with("ui:event_banner_route:"):
			_fail("%s: event banner should open a rich popup route first." % label)
		if HIDDEN_OG_EVENT_IDS.has(str(banner.get_meta("event_id", ""))):
			_fail("%s: hidden OG event appeared in the carousel." % label)
	var toggle := dock.get_node_or_null("EventBannerToggleButton") as TextureButton
	if toggle != null and toggle.visible:
		_fail("%s: event banner toggle should be hidden." % label)


func _assert_event_list_filtered() -> void:
	var content := _menu.get_node_or_null("Canvas/OverlayLayer/OgEventListOverlay/Scroll/Content") as VBoxContainer
	if content == null:
		_fail("Event list content missing.")
		return
	for hidden_id: String in HIDDEN_OG_EVENT_IDS:
		for child: Node in content.get_children():
			var button := child as TextureButton
			if button != null and str(button.get_meta("event_id", "")) == hidden_id:
				_fail("Hidden OG event appeared in the event list: %s." % hidden_id)


func _assert_popup(event_id: String) -> void:
	var popup := _menu.get_node_or_null("Canvas/OverlayLayer/EventBannerPopup") as Control
	if popup == null or not popup.visible:
		_fail("Event popup did not open for %s." % event_id)
		return
	var title := popup.get_node_or_null("Window/Title") as Label
	var summary := popup.get_node_or_null("Window/Summary") as Label
	if title == null or str(title.text).strip_edges() == "":
		_fail("Event popup title is empty for %s." % event_id)
	if summary == null or str(summary.text).strip_edges() == "":
		_fail("Event popup summary is empty for %s." % event_id)


func _capture_og_banner_result(event_id: String) -> void:
	_hide_overlay("EventBannerPopup")
	_hide_overlay("AttendanceCalendarOverlay")
	_menu.call("_handle_event_banner_entry_pressed", "og", event_id, false)
	await _settle_frames(60)
	_assert_popup(event_id)
	_capture("event_banner_%s_popup.png" % event_id)
	var popup := _menu.get_node_or_null("Canvas/OverlayLayer/EventBannerPopup") as Control
	if popup == null:
		return
	if SCREEN_ROUTE_BANNERS.has(event_id):
		var route_button := popup.get_node_or_null("Window/RouteButton") as TextureButton
		if route_button != null and route_button.visible:
			_menu.call("_on_button_pressed", route_button)
			await _settle_frames(30)
			_capture("event_banner_%s_%s.png" % [event_id, str(SCREEN_ROUTE_BANNERS[event_id])])
	elif event_id == "daily_event":
		var attendance_button := popup.get_node_or_null("Window/AttendanceButton") as TextureButton
		if attendance_button != null and attendance_button.visible:
			_menu.call("_on_button_pressed", attendance_button)
			await _settle_frames(30)
			_capture("event_banner_daily_event_attendance.png")
	else:
		var first_card_button := _first_event_card_button(popup)
		if first_card_button != null:
			_menu.call("_on_button_pressed", first_card_button)
			await _settle_frames(30)
			_capture("event_banner_%s_card_detail.png" % event_id)
			_hide_overlay("CardInfoPopup")
	_hide_overlay("EventBannerPopup")
	_hide_overlay("AttendanceCalendarOverlay")


func _capture_christmas_routes() -> void:
	var popup := _menu.get_node_or_null("Canvas/OverlayLayer/EventBannerPopup") as Control
	if popup == null:
		return
	var first_card_button := _first_event_card_button(popup)
	if first_card_button != null:
		_menu.call("_on_button_pressed", first_card_button)
		await _settle_frames(30)
		_capture("event_banner_christmas_card_detail_703.png")
		_hide_overlay("CardInfoPopup")
	var summon_button := popup.get_node_or_null("Window/SummonButton") as TextureButton
	if summon_button != null and summon_button.visible:
		_menu.call("_on_button_pressed", summon_button)
		await _settle_frames(40)
		_capture("event_banner_christmas_summon_offer.png")
	_menu.call("_handle_event_banner_entry_pressed", "seasonal", CHRISTMAS_EVENT_ID, false)
	await _settle_frames(60)
	popup = _menu.get_node_or_null("Canvas/OverlayLayer/EventBannerPopup") as Control
	var attendance_button := popup.get_node_or_null("Window/AttendanceButton") as TextureButton if popup != null else null
	if attendance_button != null and attendance_button.visible:
		_menu.call("_on_button_pressed", attendance_button)
		await _settle_frames(40)
		_capture("event_banner_christmas_attendance.png")


func _first_event_card_button(popup: Control) -> TextureButton:
	var cards_row := popup.get_node_or_null("Window/CardsRow") as Control
	if cards_row == null:
		return null
	for tile_node: Node in cards_row.get_children():
		var tile := tile_node as Control
		if tile == null:
			continue
		var button := tile.get_node_or_null("CardButton") as TextureButton
		if button != null:
			return button
	return null


func _hide_overlay(node_name: String) -> void:
	var overlay := _menu.get_node_or_null("Canvas/OverlayLayer/%s" % node_name) as Control
	if overlay != null:
		overlay.visible = false


func _capture(file_name: String) -> void:
	var output_dir := ProjectSettings.globalize_path(OUT_DIR)
	var make_dir_error := DirAccess.make_dir_recursive_absolute(output_dir)
	if make_dir_error != OK:
		_fail("Could not create screenshot directory: %s" % error_string(make_dir_error))
		return
	var viewport_texture := root.get_texture()
	if viewport_texture == null:
		_fail("Viewport texture unavailable for %s; run without --headless." % file_name)
		return
	var viewport_image := viewport_texture.get_image()
	if viewport_image == null:
		_fail("Viewport image unavailable for %s; run without --headless." % file_name)
		return
	var full_path := output_dir.path_join(file_name)
	var save_error := viewport_image.save_png(full_path)
	if save_error != OK:
		_fail("Could not save event banner capture %s: %s" % [file_name, error_string(save_error)])
	else:
		print("CAPTURE=%s" % full_path)


func _settle_frames(count: int) -> void:
	for _i in range(count):
		await process_frame


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)
