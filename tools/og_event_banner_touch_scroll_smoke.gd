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
const HIDDEN_OG_EVENT_IDS := [
	"gold_discount",
	"facebook_page",
	"invite_event",
	"friend_code",
	"event_mission_1",
	"reward_event",
]

var _menu: Control = null


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_menu = MainMenuScene.instantiate()
	root.add_child(_menu)
	await _settle_frames(3)

	_menu.call("_open_og_event_list_overlay")
	await _settle_frames(2)

	var overlay := _menu.get_node_or_null("Canvas/OverlayLayer/OgEventListOverlay") as Control
	var scroll := _menu.get_node_or_null("Canvas/OverlayLayer/OgEventListOverlay/Scroll") as ScrollContainer
	var content := _menu.get_node_or_null("Canvas/OverlayLayer/OgEventListOverlay/Scroll/Content") as VBoxContainer
	if not _expect(overlay != null and overlay.visible, "OG event list overlay did not open."):
		return
	if not _expect(scroll != null, "OG event list scroll is missing."):
		return
	if not _expect(content != null, "OG event list content is missing."):
		return
	if not _expect(content.get_child_count() == LIVE_OG_EVENT_IDS.size(), "OG event list should render only live banners."):
		return
	for live_id: String in LIVE_OG_EVENT_IDS:
		if not _expect(_find_banner_button(content, live_id) != null, "Live OG event is missing from the list: %s." % live_id):
			return
	for hidden_id: String in HIDDEN_OG_EVENT_IDS:
		if not _expect(_find_banner_button(content, hidden_id) == null, "Hidden OG event rendered in the list: %s." % hidden_id):
			return

	var drag_banner := content.get_child(0) as TextureButton
	if not _expect(drag_banner != null, "OG event list first banner is missing."):
		return
	if not _expect(_has_forwarded_scroll(drag_banner), "OG event banner does not forward finger drag to the scroll container."):
		return

	var screen_before_drag := str(_menu.get("_current_screen"))
	scroll.scroll_vertical = 0
	_emit_touch_drag(drag_banner, Vector2(320.0, 760.0), Vector2(0.0, -140.0))
	if not _expect(scroll.scroll_vertical > 0, "Finger-dragging an OG event banner did not scroll the list."):
		return
	if not _expect(int(drag_banner.get_meta("touch_scroll_suppress_until_msec", 0)) > Time.get_ticks_msec(), "Finger-dragging an OG event banner did not suppress the pending press."):
		return
	_menu.call("_on_button_pressed", drag_banner)
	await _settle_frames(2)
	if not _expect(overlay.visible, "Dragging an OG event banner still opened/closed an event."):
		return
	if not _expect(str(_menu.get("_current_screen")) == screen_before_drag, "Dragging an OG event banner changed screens like a tap."):
		return

	var tap_banner := _find_banner_button(content, "wild_saturn")
	if not _expect(tap_banner != null, "Wild Saturn banner is missing from the OG event list."):
		return
	_emit_touch_tap(tap_banner, Vector2(320.0, 760.0))
	_menu.call("_on_button_pressed", tap_banner)
	await _settle_frames(2)
	var popup := _menu.get_node_or_null("Canvas/OverlayLayer/EventBannerPopup") as Control
	if not _expect(popup != null and popup.visible, "Tapping an OG event banner did not open the banner popup."):
		return

	if is_instance_valid(_menu):
		root.remove_child(_menu)
		_menu.queue_free()
	await _settle_frames(1)
	print("OG_EVENT_BANNER_TOUCH_SCROLL_SMOKE_OK")
	quit(0)


func _find_banner_button(content: VBoxContainer, event_id: String) -> TextureButton:
	for child: Node in content.get_children():
		var button := child as TextureButton
		if button != null and str(button.get_meta("event_id", "")) == event_id:
			return button
	return null


func _has_forwarded_scroll(control: Control) -> bool:
	if control == null:
		return false
	for connection: Dictionary in control.gui_input.get_connections():
		var callable: Callable = connection.get("callable", Callable())
		if callable.get_method() == &"_on_forwarded_touch_scroll_gui_input":
			return true
	return false


func _emit_touch_tap(control: Control, position: Vector2) -> void:
	var press := InputEventScreenTouch.new()
	press.index = 0
	press.position = position
	press.pressed = true
	control.emit_signal("gui_input", press)
	var release := InputEventScreenTouch.new()
	release.index = 0
	release.position = position
	release.pressed = false
	control.emit_signal("gui_input", release)


func _emit_touch_drag(control: Control, position: Vector2, relative: Vector2) -> void:
	var press := InputEventScreenTouch.new()
	press.index = 0
	press.position = position
	press.pressed = true
	control.emit_signal("gui_input", press)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = position + relative
	drag.relative = relative
	control.emit_signal("gui_input", drag)
	var release := InputEventScreenTouch.new()
	release.index = 0
	release.position = position + relative
	release.pressed = false
	control.emit_signal("gui_input", release)


func _settle_frames(count: int) -> void:
	for _index in range(count):
		await process_frame


func _expect(condition: bool, message: String) -> bool:
	if condition:
		return true
	push_error(message)
	if is_instance_valid(_menu):
		root.remove_child(_menu)
		_menu.queue_free()
	quit(1)
	return false
