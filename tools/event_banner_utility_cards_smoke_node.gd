extends Node

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene := MainMenuScene.instantiate()
	get_tree().root.add_child(scene)
	await get_tree().process_frame
	await get_tree().process_frame

	var dock := scene.get_node_or_null("Canvas/HubLayer/EventBannerDock") as Control
	if dock == null:
		_fail("Event banner dock is missing.")
		return
	var banner := dock.get_node_or_null("EventBannerButton") as TextureButton
	if banner == null:
		_fail("Event banner button is missing.")
		return
	var toggle := dock.get_node_or_null("EventBannerToggleButton") as TextureButton
	if not banner.visible:
		_fail("Event banner button is not visible for the OG event list.")
		return
	if str(banner.get_meta("action", "")) != "ui:og_event_list_open":
		_fail("Event banner action is not wired to the OG event list.")
		return
	if toggle != null and toggle.visible:
		_fail("Event banner toggle should be hidden for the OG fixed-carousel banner.")
		return

	scene.call("_apply_event_banner_collapsed", true, false)
	await get_tree().process_frame
	if absf(dock.position.x - 4.0) > 0.01:
		_fail("Legacy collapse call should not move the fixed OG event banner.")
		return
	var first_id := str(banner.get_meta("event_id", ""))
	scene.call("_advance_event_banner_carousel")
	await get_tree().process_frame
	if str(banner.get_meta("event_id", "")) == first_id:
		_fail("Event banner carousel did not advance.")
		return

	scene.call("_open_og_event_list_overlay")
	await get_tree().process_frame
	var overlay := scene.get_node_or_null("Canvas/OverlayLayer/OgEventListOverlay") as Control
	if overlay == null or not overlay.visible:
		_fail("OG event list overlay did not open.")
		return
	var content := overlay.get_node_or_null("Scroll/Content") as VBoxContainer
	if content == null or content.get_child_count() != 13:
		_fail("OG event list did not render all 13 banners.")
		return
	var scroll := overlay.get_node_or_null("Scroll") as ScrollContainer
	if scroll == null:
		_fail("OG event list scroll is missing.")
		return
	var old_scroll := scroll.scroll_vertical
	scene.call("_scroll_og_event_list_more")
	await get_tree().process_frame
	if scroll.scroll_vertical <= old_scroll:
		_fail("OG event list MORE action did not scroll down.")
		return
	scene.call("_handle_og_event_banner_pressed", "wild_saturn")
	await get_tree().process_frame
	var popup := scene.get_node_or_null("Canvas/OverlayLayer/EventBannerPopup") as Control
	if popup == null or not popup.visible:
		_fail("Event banner popup did not open.")
		return
	var cards_row := popup.get_node_or_null("Window/CardsRow") as Control
	if cards_row == null or cards_row.get_child_count() != 2:
		_fail("Wild Saturn event popup did not render two cards.")
		return
	if cards_row.get_node_or_null("EventCard476") == null or cards_row.get_node_or_null("EventCard477") == null:
		_fail("Wild Saturn event popup did not render card ids 476 and 477.")
		return
	get_tree().root.remove_child(scene)
	scene.queue_free()
	await get_tree().process_frame
	_write_result("EVENT_BANNER_UTILITY_CARDS_SMOKE_OK")
	print("EVENT_BANNER_UTILITY_CARDS_SMOKE_OK")
	get_tree().quit(0)


func _fail(message: String) -> void:
	_write_result("EVENT_BANNER_UTILITY_CARDS_SMOKE_FAIL: %s" % message)
	push_error(message)
	get_tree().quit(1)


func _write_result(text: String) -> void:
	var file := FileAccess.open("res://tools/event_banner_utility_cards_smoke.result", FileAccess.WRITE)
	if file != null:
		file.store_string(text)
