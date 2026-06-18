extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const LIVE_OG_EVENT_IDS := [
	"wild_saturn",
	"neptune_dream",
	"hell_boss",
	"sr_evolve",
	"daily_enchant",
	"hellgate_loot",
	"daily_event",
]

var _menu: Control = null


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_menu = MainMenuScene.instantiate()
	root.add_child(_menu)
	await process_frame
	await process_frame

	_expect_banner_dock()
	await _expect_overlay_flow()
	await _expect_card_banner("wild_saturn", [476, 477])
	await _expect_card_banner("neptune_dream", [478, 479])
	await _expect_screen_route("sr_evolve", "evolve")
	await _expect_screen_route("daily_enchant", "enchant")
	await _expect_screen_route("hell_boss", "hellgate")
	await _expect_attendance_route("daily_event")

	root.remove_child(_menu)
	_menu.queue_free()
	await process_frame
	print("OG_EVENT_LIST_OVERLAY_SMOKE_OK")
	quit(0)


func _expect_banner_dock() -> void:
	var dock := _menu.get_node_or_null("Canvas/HubLayer/EventBannerDock") as Control
	if dock == null:
		_fail("Event banner dock is missing.")
	var banner := dock.get_node_or_null("EventBannerButton") as TextureButton
	if banner == null:
		_fail("Event banner button is missing.")
	var toggle := dock.get_node_or_null("EventBannerToggleButton") as TextureButton
	if not banner.visible:
		_fail("Event banner button is not visible.")
	if str(banner.get_meta("action", "")) != "ui:event_banner_route:og:wild_saturn":
		_fail("Event banner action should open the current rich popup first.")
	if toggle != null and toggle.visible:
		_fail("Event banner toggle should be hidden for the OG fixed-carousel banner.")
	if dock.position.distance_to(Vector2(4.0, 166.0)) > 0.1:
		_fail("Event banner dock should stay in the OG top-left position.")
	if banner.material is not ShaderMaterial:
		_fail("Event banner should use the rounded-corner shader material.")
	if float(banner.get_meta("corner_radius_px", 0.0)) < 6.0:
		_fail("Event banner rounded corners should be visible but subtle.")
	if float(banner.get_meta("carousel_fade_seconds", 0.0)) < 0.25:
		_fail("Event banner carousel fade should be slower than the old snap transition.")
	var timer := dock.get_node_or_null("EventBannerCarouselTimer") as Timer
	if timer == null or timer.wait_time < 3.5:
		_fail("Event banner carousel should hold each card longer.")
	var first_id := str(banner.get_meta("event_id", ""))
	_menu.call("_advance_event_banner_carousel")
	var second_id := str(banner.get_meta("event_id", ""))
	if first_id == second_id:
		_fail("Event banner carousel did not advance to the next banner.")
	_menu.call("_apply_event_banner_collapsed", true, false)
	if dock.position.distance_to(Vector2(4.0, 166.0)) > 0.1:
		_fail("Legacy collapse call moved the fixed OG event banner.")


func _expect_overlay_flow() -> void:
	_menu.call("_open_og_event_list_overlay")
	await process_frame
	await process_frame
	var overlay := _menu.get_node_or_null("Canvas/OverlayLayer/OgEventListOverlay") as Control
	if overlay == null or not overlay.visible:
		_fail("OG event list overlay did not open.")
	if overlay.get_node_or_null("MainMenuButton") == null:
		_fail("OG event list MAIN MENU button is missing.")
	if overlay.get_node_or_null("NoticeHeader") == null:
		_fail("OG event list NOTICE header is missing.")
	if overlay.get_node_or_null("EventStrip") == null:
		_fail("OG event list 05/24 EVENTS strip is missing.")
	if overlay.get_node_or_null("MoreButton") == null:
		_fail("OG event list MORE button is missing.")
	if overlay.get_node_or_null("EventHeader") == null:
		_fail("OG event list EVENT header is missing.")
	var content := overlay.get_node_or_null("Scroll/Content") as VBoxContainer
	if content == null:
		_fail("OG event list scroll content is missing.")
	if content.get_child_count() != LIVE_OG_EVENT_IDS.size():
		_fail("OG event list rendered %d banners, expected %d live entries." % [content.get_child_count(), LIVE_OG_EVENT_IDS.size()])
	var first := content.get_child(0) as TextureButton
	var last := content.get_child(LIVE_OG_EVENT_IDS.size() - 1) as TextureButton
	if first == null or str(first.get_meta("event_id", "")) != "wild_saturn":
		_fail("First OG event banner is not the first live preview banner.")
	if last == null or str(last.get_meta("event_id", "")) != "daily_event":
		_fail("Last OG event banner is not the Daily Event.")
	var scroll := overlay.get_node_or_null("Scroll") as ScrollContainer
	if scroll == null:
		_fail("OG event list scroll node is missing.")
	var old_scroll := scroll.scroll_vertical
	_menu.call("_scroll_og_event_list_more")
	await process_frame
	if scroll.scroll_vertical <= old_scroll:
		_fail("OG event list MORE button did not scroll down.")
	_menu.call("_close_og_event_list_overlay", false)
	await process_frame
	if overlay.visible:
		_fail("OG event list MAIN MENU close did not hide the overlay.")


func _expect_card_banner(event_id: String, expected_ids: Array[int]) -> void:
	_menu.call("_open_og_event_list_overlay")
	await process_frame
	_menu.call("_handle_og_event_banner_pressed", event_id)
	await process_frame
	var overlay := _menu.get_node_or_null("Canvas/OverlayLayer/OgEventListOverlay") as Control
	if overlay != null and overlay.visible:
		_fail("OG event list stayed open after card event selection.")
	var popup := _menu.get_node_or_null("Canvas/OverlayLayer/EventBannerPopup") as Control
	if popup == null or not popup.visible:
		_fail("%s did not open the event-card popup." % event_id)
	var cards_row := popup.get_node_or_null("Window/CardsRow") as Control
	if cards_row == null:
		_fail("%s popup cards row is missing." % event_id)
	if cards_row.get_child_count() != expected_ids.size():
		_fail("%s rendered %d cards, expected %d." % [event_id, cards_row.get_child_count(), expected_ids.size()])
	for expected_id: int in expected_ids:
		var tile := cards_row.get_node_or_null("EventCard%d" % expected_id) as Control
		if tile == null:
			_fail("%s popup did not render card id %d." % [event_id, expected_id])
		var button := tile.get_node_or_null("CardButton") as TextureButton if tile != null else null
		if button == null:
			_fail("%s popup card id %d is not clickable." % [event_id, expected_id])
	popup.visible = false


func _expect_screen_route(event_id: String, expected_screen: String) -> void:
	_menu.call("_open_og_event_list_overlay")
	await process_frame
	_menu.call("_handle_og_event_banner_pressed", event_id)
	await process_frame
	var popup := _menu.get_node_or_null("Canvas/OverlayLayer/EventBannerPopup") as Control
	if popup == null or not popup.visible:
		_fail("%s did not open the rich popup before routing." % event_id)
		return
	var route_button := popup.get_node_or_null("Window/RouteButton") as TextureButton
	if route_button == null or not route_button.visible:
		_fail("%s route CTA is missing." % event_id)
		return
	_menu.call("_on_button_pressed", route_button)
	await process_frame
	if str(_menu.get("_current_screen")) != expected_screen:
		_fail("%s routed to %s, expected %s." % [event_id, str(_menu.get("_current_screen")), expected_screen])


func _expect_attendance_route(event_id: String) -> void:
	_menu.call("_open_og_event_list_overlay")
	await process_frame
	_menu.call("_handle_og_event_banner_pressed", event_id)
	await process_frame
	var popup := _menu.get_node_or_null("Canvas/OverlayLayer/EventBannerPopup") as Control
	if popup == null or not popup.visible:
		_fail("%s did not open the rich popup before attendance." % event_id)
		return
	var attendance_button := popup.get_node_or_null("Window/AttendanceButton") as TextureButton
	if attendance_button == null or not attendance_button.visible:
		_fail("%s DAILY CTA is missing." % event_id)
		return
	_menu.call("_on_button_pressed", attendance_button)
	await process_frame
	var event_overlay := _menu.get_node_or_null("Canvas/OverlayLayer/OgEventListOverlay") as Control
	if event_overlay != null and event_overlay.visible:
		_fail("%s left the OG event list open." % event_id)
	var attendance := _menu.get_node_or_null("Canvas/OverlayLayer/AttendanceCalendarOverlay") as Control
	if attendance == null or not attendance.visible:
		_fail("%s did not open the attendance calendar overlay." % event_id)
	var calendar := attendance.get_node_or_null("Calendar") as Control
	if calendar == null:
		_fail("%s attendance overlay did not contain the calendar scene." % event_id)
	if _menu.has_method("_close_attendance_calendar_overlay"):
		_menu.call("_close_attendance_calendar_overlay", false)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
