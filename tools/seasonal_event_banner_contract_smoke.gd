extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")

const EVENT_DEFINITIONS_PATH := "res://data/event_banner_definitions.json"
const OG_EVENT_LIST_PATH := "res://data/og_event_banner_list.json"
const CHRISTMAS_EVENT_ID := "christmas_cards_december"
const CHRISTMAS_CARD_ID := 703
const CHRISTMAS_PLUS_CARD_ID := 704
const VALENTINE_EVENT_ID := "valentines_sr_cards"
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

var _failures: Array[String] = []
var _menu: Control = null


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_check_data_contracts()

	_menu = MainMenuScene.instantiate()
	_menu.set_meta("event_banner_date_override", {"year": 2026, "month": 6, "day": 9})
	root.add_child(_menu)
	await _settle_frames(4)

	_check_og_carousel_without_active_seasonal()
	await _check_december_merge_and_popup()
	_check_cross_year_window()

	if is_instance_valid(_menu):
		root.remove_child(_menu)
		_menu.queue_free()
	await _settle_frames(1)
	_finish()


func _check_data_contracts() -> void:
	var og_payload := _read_json_dictionary(OG_EVENT_LIST_PATH)
	var og_events := _as_array(og_payload.get("events", []))
	_expect(og_events.size() >= 13, "OG event banner list should keep recovered legacy entries.")
	if og_events.size() > 0:
		_expect(str(_as_dictionary(og_events[0]).get("id", "")) == "gold_discount", "OG event carousel should still start with Gold Pack discount.")
		_expect(str(_as_dictionary(og_events[og_events.size() - 1]).get("id", "")) == "daily_event", "OG event carousel should still end with Daily Event.")
	for live_id: String in LIVE_OG_EVENT_IDS:
		var live_event := _find_event(og_events, live_id)
		_expect(not live_event.is_empty(), "Live OG event is missing from data: %s." % live_id)
		_expect(not live_event.has("live_enabled") or _safe_bool(live_event.get("live_enabled", true)), "Live OG event should not be disabled: %s." % live_id)
	for hidden_id: String in HIDDEN_OG_EVENT_IDS:
		var hidden_event := _find_event(og_events, hidden_id)
		_expect(not hidden_event.is_empty(), "Hidden OG event should remain in data: %s." % hidden_id)
		_expect(hidden_event.has("live_enabled") and not _safe_bool(hidden_event.get("live_enabled", true)), "Hidden OG event should be marked live_enabled=false: %s." % hidden_id)
		_expect(str(hidden_event.get("disabled_reason", "")).strip_edges() != "", "Hidden OG event should record a disabled_reason: %s." % hidden_id)

	var seasonal_payload := _read_json_dictionary(EVENT_DEFINITIONS_PATH)
	var seasonal_events := _as_array(seasonal_payload.get("events", []))
	var christmas := _find_event(seasonal_events, CHRISTMAS_EVENT_ID)
	_expect(not christmas.is_empty(), "Christmas event definition is missing.")
	if not christmas.is_empty():
		_expect(str(christmas.get("banner_path", "")) == "res://ref/events/christmas_banner.png", "Christmas event should use the authored banner asset.")
		_expect(_resource_exists(str(christmas.get("banner_path", ""))), "Christmas event banner texture is missing.")
		_expect(str(christmas.get("route", "")) == "cards", "Christmas event default route should open the cards popup.")
		_expect(str(christmas.get("attendance_event_id", "")) == "daily_december_10_day", "Christmas event attendance source changed.")
		_expect(_int_array(christmas.get("obtainable_catalog_ids", [])).has(CHRISTMAS_CARD_ID), "Christmas event should advertise card 703 as obtainable.")
		_expect(_int_array(christmas.get("evolution_preview_catalog_ids", [])).has(CHRISTMAS_PLUS_CARD_ID), "Christmas event should preview card 704.")
		_expect(_as_array(christmas.get("summon_offer_ids", [])).size() == 4, "Christmas event should link all four summon offers.")
		var active_window := _as_dictionary(christmas.get("active_window", {}))
		_expect(_safe_int(active_window.get("start_month", 0), 0) == 12 and _safe_int(active_window.get("end_month", 0), 0) == 12, "Christmas active window should be recurring December.")
		_expect(not JSON.stringify(christmas).contains("2026-12"), "Christmas event definition should not be tied to a single calendar year.")

	var valentine := _find_event(seasonal_events, VALENTINE_EVENT_ID)
	_expect(not valentine.is_empty(), "Valentine seasonal regression fixture is missing.")
	if not valentine.is_empty():
		_expect(_safe_bool(valentine.get("preview_enabled", false)), "Valentine event should keep preview_enabled as a test fixture.")
		_expect(_resource_exists(str(valentine.get("banner_path", ""))), "Valentine banner texture is missing.")


func _check_og_carousel_without_active_seasonal() -> void:
	var entries := _as_array(_menu.call("_event_banner_carousel_entries"))
	_expect(entries.size() == LIVE_OG_EVENT_IDS.size(), "June carousel should include only live OG event banners.")
	for index in range(mini(entries.size(), LIVE_OG_EVENT_IDS.size())):
		var entry := _as_dictionary(entries[index])
		_expect(str(entry.get("id", "")) == str(LIVE_OG_EVENT_IDS[index]), "Live OG event order changed at index %d." % index)
	for hidden_id: String in HIDDEN_OG_EVENT_IDS:
		_expect(not _entry_ids(entries).has(hidden_id), "Hidden OG event leaked into the live carousel: %s." % hidden_id)
	var dock := _menu.get_node_or_null("Canvas/HubLayer/EventBannerDock") as Control
	_expect(dock != null, "Event banner dock is missing.")
	if dock == null:
		return
	var banner := dock.get_node_or_null("EventBannerButton") as TextureButton
	_expect(banner != null and banner.visible, "Event banner button is missing or hidden.")
	if banner == null:
		return
	_expect(str(banner.get_meta("action", "")) == "ui:event_banner_route:og:wild_saturn", "Live OG hub banner should open its rich popup first.")
	_expect(str(banner.get_meta("event_id", "")) == "wild_saturn", "No active seasonal event should keep the first live OG entry.")

	_menu.call("_open_og_event_list_overlay")
	var list_entries := _as_array(_menu.call("_event_banner_list_entries"))
	_expect(list_entries.size() == LIVE_OG_EVENT_IDS.size(), "OG event list should include only live OG event banners in June.")
	for hidden_id: String in HIDDEN_OG_EVENT_IDS:
		_expect(not _entry_ids(list_entries).has(hidden_id), "Hidden OG event leaked into the live event list: %s." % hidden_id)
	var content := _menu.get_node_or_null("Canvas/OverlayLayer/OgEventListOverlay/Scroll/Content") as VBoxContainer
	_expect(content != null, "OG event list content is missing.")
	if content != null:
		for hidden_id: String in HIDDEN_OG_EVENT_IDS:
			_expect(_find_banner_button(content, hidden_id) == null, "Hidden OG event rendered a list button: %s." % hidden_id)
	_close_list()

	_menu.call("_handle_event_banner_entry_pressed", "og", "wild_saturn", false)
	var popup := _menu.get_node_or_null("Canvas/OverlayLayer/EventBannerPopup") as Control
	_expect(popup != null and popup.visible, "Wild Saturn rich popup did not open.")
	if popup != null:
		var cards_row := popup.get_node_or_null("Window/CardsRow") as Control
		_expect(cards_row != null and cards_row.get_node_or_null("EventCard476") != null, "Wild Saturn popup should render its card preview tiles.")
	_close_popup()


func _check_december_merge_and_popup() -> void:
	_menu.set_meta("event_banner_date_override", {"year": 2027, "month": 12, "day": 15})
	_menu.call("_refresh_event_banner_ui")
	await _settle_frames(2)

	var entries := _as_array(_menu.call("_event_banner_carousel_entries"))
	_expect(entries.size() == LIVE_OG_EVENT_IDS.size() + 1, "December carousel should merge active seasonal plus live OG entries.")
	if entries.size() > 0:
		var first := _as_dictionary(entries[0])
		_expect(str(first.get("id", "")) == CHRISTMAS_EVENT_ID, "Active Christmas banner should take carousel precedence.")
		_expect(str(first.get("source", "")) == "seasonal", "Active Christmas banner should keep seasonal source.")

	var banner := _menu.get_node_or_null("Canvas/HubLayer/EventBannerDock/EventBannerButton") as TextureButton
	_expect(banner != null, "Event banner button is missing after December refresh.")
	if banner != null:
		_expect(str(banner.get_meta("event_id", "")) == CHRISTMAS_EVENT_ID, "December dock should show Christmas first.")
		_expect(str(banner.get_meta("action", "")) == "ui:event_banner_route:seasonal:%s" % CHRISTMAS_EVENT_ID, "December dock should route the seasonal banner, not the legacy list.")

	_menu.call("_handle_event_banner_entry_pressed", "seasonal", CHRISTMAS_EVENT_ID, false)
	await _settle_frames(2)
	var popup := _menu.get_node_or_null("Canvas/OverlayLayer/EventBannerPopup") as Control
	_expect(popup != null and popup.visible, "Christmas event popup did not open.")
	if popup == null:
		return
	var window := popup.get_node_or_null("Window") as Control
	_expect(window != null, "Christmas event popup window is missing.")
	if window == null:
		return
	var title := window.get_node_or_null("Title") as Label
	var drop_info := window.get_node_or_null("DropInfo") as Label
	var cards_row := window.get_node_or_null("CardsRow") as Control
	var summon_button := window.get_node_or_null("SummonButton") as TextureButton
	var attendance_button := window.get_node_or_null("AttendanceButton") as TextureButton
	_expect(title != null and str(title.text) == "CHRISTMAS CARDS", "Christmas popup title changed.")
	_expect(drop_info != null and str(drop_info.text).contains("Attendance:"), "Christmas popup should show attendance source text.")
	_expect(drop_info != null and str(drop_info.text).contains("Summon:"), "Christmas popup should show summon source text.")
	_expect(drop_info != null and str(drop_info.text).contains("2x Christmas ANXO"), "Christmas popup should show evolution requirement text.")
	_expect(cards_row != null and cards_row.get_node_or_null("EventCard%d" % CHRISTMAS_CARD_ID) != null, "Christmas popup did not render card 703.")
	_expect(cards_row != null and cards_row.get_node_or_null("EventCard%d" % CHRISTMAS_PLUS_CARD_ID) != null, "Christmas popup did not render evolution preview card 704.")
	_expect(summon_button != null and summon_button.visible and str(summon_button.get_meta("action", "")).ends_with(":summon"), "Christmas popup summon CTA is not wired.")
	_expect(attendance_button != null and attendance_button.visible and str(attendance_button.get_meta("action", "")).ends_with(":attendance"), "Christmas popup attendance CTA is not wired.")
	if cards_row != null:
		_check_card_tile_opens_detail(cards_row, CHRISTMAS_CARD_ID)
		_close_card_popup()
		_check_card_tile_opens_detail(cards_row, CHRISTMAS_PLUS_CARD_ID)
		_close_card_popup()


func _check_cross_year_window() -> void:
	var wrap_event := {
		"id": "wrap_test",
		"active_window": {
			"mode": "local_month_day",
			"start_month": 12,
			"start_day": 20,
			"end_month": 1,
			"end_day": 5
		}
	}
	_expect(_safe_bool(_menu.call("_event_banner_is_active", wrap_event, {"month": 12, "day": 24})), "Cross-year window should be active in late December.")
	_expect(_safe_bool(_menu.call("_event_banner_is_active", wrap_event, {"month": 1, "day": 3})), "Cross-year window should be active in early January.")
	_expect(not _safe_bool(_menu.call("_event_banner_is_active", wrap_event, {"month": 2, "day": 1})), "Cross-year window should be inactive after the window.")


func _read_json_dictionary(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		_fail("Missing JSON file: %s" % path)
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		_fail("Could not open JSON file: %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		return parsed
	_fail("JSON file did not parse as a dictionary: %s" % path)
	return {}


func _find_event(events: Array, event_id: String) -> Dictionary:
	for event_variant: Variant in events:
		var event := _as_dictionary(event_variant)
		if str(event.get("id", "")).strip_edges() == event_id:
			return event
	return {}


func _entry_ids(entries: Array) -> Array:
	var result: Array = []
	for entry_variant: Variant in entries:
		var entry := _as_dictionary(entry_variant)
		var event_id := str(entry.get("id", "")).strip_edges()
		if event_id != "":
			result.append(event_id)
	return result


func _find_banner_button(content: VBoxContainer, event_id: String) -> TextureButton:
	for child: Node in content.get_children():
		var button := child as TextureButton
		if button != null and str(button.get_meta("event_id", "")) == event_id:
			return button
	return null


func _check_card_tile_opens_detail(cards_row: Control, card_id: int) -> void:
	var tile := cards_row.get_node_or_null("EventCard%d" % card_id) as Control
	_expect(tile != null, "Event card tile is missing: %d." % card_id)
	if tile == null:
		return
	var button := tile.get_node_or_null("CardButton") as TextureButton
	_expect(button != null and str(button.get_meta("action", "")) == "ui:event_banner_card:%d" % card_id, "Event card tile button is not wired: %d." % card_id)
	if button == null:
		return
	_menu.call("_on_button_pressed", button)
	var popup := _menu.get_node_or_null("Canvas/OverlayLayer/CardInfoPopup") as Control
	_expect(popup != null and popup.visible, "Event card tile did not open card detail: %d." % card_id)


func _close_popup() -> void:
	var popup := _menu.get_node_or_null("Canvas/OverlayLayer/EventBannerPopup") as Control
	if popup != null:
		popup.visible = false


func _close_card_popup() -> void:
	var popup := _menu.get_node_or_null("Canvas/OverlayLayer/CardInfoPopup") as Control
	if popup != null:
		popup.visible = false


func _close_list() -> void:
	var overlay := _menu.get_node_or_null("Canvas/OverlayLayer/OgEventListOverlay") as Control
	if overlay != null:
		overlay.visible = false


func _resource_exists(path: String) -> bool:
	var clean := path.strip_edges()
	return clean != "" and (FileAccess.file_exists(clean) or ResourceLoader.exists(clean))


func _int_array(value: Variant) -> Array:
	var result: Array = []
	if value is Array:
		for item: Variant in value:
			result.append(_safe_int(item, 0))
	return result


func _as_array(value: Variant) -> Array:
	return value if value is Array else []


func _as_dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


func _safe_bool(value: Variant) -> bool:
	match typeof(value):
		TYPE_BOOL:
			return value
		TYPE_NIL:
			return false
		TYPE_INT, TYPE_FLOAT:
			return value != 0
		TYPE_STRING, TYPE_STRING_NAME:
			var lowered := str(value).strip_edges().to_lower()
			return not (lowered == "" or lowered == "0" or lowered == "false" or lowered == "no" or lowered == "off" or lowered == "null")
		_:
			return value != null


func _safe_int(value: Variant, fallback: int = 0) -> int:
	match typeof(value):
		TYPE_INT:
			return value
		TYPE_FLOAT:
			return floori(value) if value >= 0.0 else ceili(value)
		TYPE_BOOL:
			return 1 if value else 0
		TYPE_STRING, TYPE_STRING_NAME:
			var text := str(value).strip_edges()
			return text.to_int() if text != "" else fallback
	return fallback


func _settle_frames(count: int) -> void:
	for _index in range(count):
		await process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)


func _finish() -> void:
	if _failures.is_empty():
		print("SEASONAL_EVENT_BANNER_CONTRACT_SMOKE_OK")
		quit(0)
		return
	for failure: String in _failures:
		push_error(failure)
	print("SEASONAL_EVENT_BANNER_CONTRACT_SMOKE_FAIL")
	quit(1)
