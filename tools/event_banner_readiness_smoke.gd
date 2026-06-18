extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

const OG_EVENT_LIST_PATH := "res://data/og_event_banner_list.json"
const READINESS_MATRIX_PATH := "res://docs/event_banner_readiness_matrix.md"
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
const SCREEN_ROUTES := {
	"hell_boss": "hellgate",
	"sr_evolve": "evolve",
	"daily_enchant": "enchant",
	"hellgate_loot": "hellgate",
}
const CARD_BANNERS := {
	"wild_saturn": [476, 477],
	"neptune_dream": [478, 479],
}
const CHRISTMAS_EVENT_ID := "christmas_cards_december"
const CHRISTMAS_CARD_ID := 703
const CHRISTMAS_PLUS_CARD_ID := 704
const CHRISTMAS_FIRST_OFFER_ID := "christmas_anxo_pack_1"

var _failures: Array[String] = []
var _state: Node = null
var _menu: Control = null


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_check_readiness_matrix()
	_check_og_data_contract()
	_state = _get_or_create_game_state()
	await _settle_frames(2)
	_prepare_profile()

	_menu = MainMenuScene.instantiate()
	root.add_child(_menu)
	await _settle_frames(6)

	await _check_live_og_banners()
	await _check_christmas_payoff()

	if is_instance_valid(_menu):
		root.remove_child(_menu)
		_menu.queue_free()
	await _settle_frames(1)
	_finish()


func _get_or_create_game_state() -> Node:
	var existing := root.get_node_or_null("/root/GameState")
	if existing != null:
		existing.set_meta("codex_disable_persistence", true)
		return existing
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta("codex_disable_persistence", true)
	root.add_child(state)
	return state


func _prepare_profile() -> void:
	if _state == null:
		_fail("GameState is not available.")
		return
	_state.set_meta("codex_disable_persistence", true)
	_state.set_meta("summon_date_override", {"year": 2026, "month": 6, "day": 10})
	_state.set_meta("attendance_month_override", 6)
	_state.set_meta("attendance_year_override", 2026)
	if _state.has_method("_sanitize_player_profile"):
		_state.set("player_profile", _state.call("_sanitize_player_profile", {}))
	var profile := _as_dictionary(_state.get("player_profile")).duplicate(true)
	profile["profile_setup_complete"] = true
	profile["username"] = "Banner Readiness Tester"
	profile["gems"] = 999999
	profile["gold"] = 999999999
	profile["attendance_state"] = {}
	profile["summon_banner_state"] = {}
	_state.set("player_profile", profile)
	if _state.get("owned_cards") is Array:
		_state.set("owned_cards", [])


func _check_readiness_matrix() -> void:
	if not FileAccess.file_exists(READINESS_MATRIX_PATH):
		_fail("Event banner readiness matrix is missing.")
		return
	var file := FileAccess.open(READINESS_MATRIX_PATH, FileAccess.READ)
	if file == null:
		_fail("Event banner readiness matrix could not be opened.")
		return
	var text := file.get_as_text()
	for event_id: String in LIVE_OG_EVENT_IDS:
		_expect(text.contains("`%s`" % event_id), "Readiness matrix is missing live OG banner: %s." % event_id)
	for event_id: String in HIDDEN_OG_EVENT_IDS:
		_expect(text.contains("`%s`" % event_id), "Readiness matrix is missing hidden OG banner: %s." % event_id)
	_expect(text.contains("christmas_cards_december"), "Readiness matrix should include the Christmas proof case.")
	_expect(text.contains("artifacts/banner_cleanup_rich_popup"), "Readiness matrix should link visual proof artifacts.")


func _check_og_data_contract() -> void:
	var payload := _read_json_dictionary(OG_EVENT_LIST_PATH)
	var events := _as_array(payload.get("events", []))
	_expect(events.size() == LIVE_OG_EVENT_IDS.size() + HIDDEN_OG_EVENT_IDS.size(), "OG event banner list should contain every recovered banner row.")
	for event_id: String in LIVE_OG_EVENT_IDS:
		var event := _find_event(events, event_id)
		_expect(not event.is_empty(), "Live OG banner missing from data: %s." % event_id)
		_expect(_safe_bool(event.get("live_enabled", true)), "Live OG banner is disabled in data: %s." % event_id)
		_expect(str(event.get("summary", "")).strip_edges() != "", "Live OG banner has no summary: %s." % event_id)
		_expect(str(event.get("how_to_get", "")).strip_edges() != "", "Live OG banner has no source/how-to text: %s." % event_id)
	for event_id: String in HIDDEN_OG_EVENT_IDS:
		var event := _find_event(events, event_id)
		_expect(not event.is_empty(), "Hidden OG banner missing from data: %s." % event_id)
		_expect(not _safe_bool(event.get("live_enabled", true)), "Hidden OG banner is still live in data: %s." % event_id)
		_expect(str(event.get("disabled_reason", "")).strip_edges() != "", "Hidden OG banner has no disabled reason: %s." % event_id)


func _check_live_og_banners() -> void:
	_menu.set_meta("event_banner_date_override", {"year": 2026, "month": 6, "day": 10})
	_menu.call("_refresh_event_banner_ui")
	await _settle_frames(2)
	var entries := _as_array(_menu.call("_event_banner_carousel_entries"))
	var ids := _entry_ids(entries)
	_expect(ids == LIVE_OG_EVENT_IDS, "Live OG carousel ids should match the ready banner set.")
	for hidden_id: String in HIDDEN_OG_EVENT_IDS:
		_expect(not ids.has(hidden_id), "Hidden banner leaked into carousel: %s." % hidden_id)
	var list_entries := _as_array(_menu.call("_event_banner_list_entries"))
	var list_ids := _entry_ids(list_entries)
	for hidden_id: String in HIDDEN_OG_EVENT_IDS:
		_expect(not list_ids.has(hidden_id), "Hidden banner leaked into event list: %s." % hidden_id)

	for event_id: String in LIVE_OG_EVENT_IDS:
		await _open_og_popup(event_id)
		if CARD_BANNERS.has(event_id):
			await _check_card_popup(event_id, _as_array(CARD_BANNERS[event_id]))
		elif event_id == "daily_event":
			await _check_attendance_cta(event_id)
		else:
			await _check_screen_cta(event_id, str(SCREEN_ROUTES.get(event_id, "")))
		_hide_event_popup()


func _check_christmas_payoff() -> void:
	_state.set_meta("summon_date_override", {"year": 2027, "month": 12, "day": 15})
	_state.set_meta("attendance_month_override", 12)
	_state.set_meta("attendance_year_override", 2027)
	_menu.set_meta("event_banner_date_override", {"year": 2027, "month": 12, "day": 15})
	_menu.call("_refresh_event_banner_ui")
	await _settle_frames(3)
	var entries := _as_array(_menu.call("_event_banner_carousel_entries"))
	_expect(not entries.is_empty() and str(_as_dictionary(entries[0]).get("id", "")) == CHRISTMAS_EVENT_ID, "Christmas should lead the December carousel.")

	await _open_seasonal_popup(CHRISTMAS_EVENT_ID)
	var popup := _event_popup()
	if popup == null:
		return
	var summon_button := popup.get_node_or_null("Window/SummonButton") as TextureButton
	var attendance_button := popup.get_node_or_null("Window/AttendanceButton") as TextureButton
	_expect(summon_button != null and summon_button.visible and str(summon_button.get_meta("action", "")).ends_with(":summon"), "Christmas SUMMON CTA is missing.")
	_expect(attendance_button != null and attendance_button.visible and str(attendance_button.get_meta("action", "")).ends_with(":attendance"), "Christmas DAILY CTA is missing.")
	await _check_christmas_cards()
	if summon_button != null:
		_menu.call("_on_button_pressed", summon_button)
		await _settle_frames(8)
		_expect(str(_menu.get("_current_screen")) == "summon", "Christmas SUMMON CTA did not open the summon screen.")
		_expect(str(_menu.get("_summon_tab")) == "card", "Christmas SUMMON CTA should select the card summon tab.")
		_expect(str(_menu.get_meta("event_banner_summon_offer_id", "")) == CHRISTMAS_FIRST_OFFER_ID, "Christmas SUMMON CTA did not target the first linked offer.")
		_expect(_summon_offer_card_for_id(CHRISTMAS_FIRST_OFFER_ID) != null, "Christmas summon offer card was not rendered.")
		var target_card := _summon_offer_card_for_id(CHRISTMAS_FIRST_OFFER_ID)
		_expect(target_card != null and target_card.get_node_or_null("EventTarget") != null, "Christmas summon offer was not visually marked as the event offer.")

	await _open_seasonal_popup(CHRISTMAS_EVENT_ID)
	popup = _event_popup()
	attendance_button = popup.get_node_or_null("Window/AttendanceButton") as TextureButton if popup != null else null
	if attendance_button != null:
		_menu.call("_on_button_pressed", attendance_button)
		await _settle_frames(6)
		var attendance := _menu.get_node_or_null("Canvas/OverlayLayer/AttendanceCalendarOverlay") as Control
		_expect(attendance != null and attendance.visible, "Christmas DAILY CTA did not open attendance.")
		var calendar := attendance.get_node_or_null("Calendar") as Control if attendance != null else null
		if calendar != null and calendar.has_method("debug_featured_card_id"):
			_expect(_safe_int(calendar.call("debug_featured_card_id"), 0) == CHRISTMAS_CARD_ID, "Christmas attendance should feature card 703.")


func _open_og_popup(event_id: String) -> void:
	_hide_event_popup()
	_menu.call("_handle_event_banner_entry_pressed", "og", event_id, false)
	await _settle_frames(4)
	var popup := _event_popup()
	_expect(popup != null and popup.visible, "%s did not open the rich event popup." % event_id)
	if popup != null:
		var title := popup.get_node_or_null("Window/Title") as Label
		var summary := popup.get_node_or_null("Window/Summary") as Label
		_expect(title != null and str(title.text).strip_edges() != "", "%s popup title is empty." % event_id)
		_expect(summary != null and str(summary.text).strip_edges() != "", "%s popup summary is empty." % event_id)


func _open_seasonal_popup(event_id: String) -> void:
	_hide_event_popup()
	_menu.call("_handle_event_banner_entry_pressed", "seasonal", event_id, false)
	await _settle_frames(4)
	var popup := _event_popup()
	_expect(popup != null and popup.visible, "%s did not open the rich event popup." % event_id)


func _check_card_popup(event_id: String, expected_ids: Array) -> void:
	var popup := _event_popup()
	if popup == null:
		return
	var cards_row := popup.get_node_or_null("Window/CardsRow") as Control
	_expect(cards_row != null, "%s popup card row is missing." % event_id)
	if cards_row == null:
		return
	for expected_variant: Variant in expected_ids:
		var card_id := _safe_int(expected_variant, 0)
		var tile := cards_row.get_node_or_null("EventCard%d" % card_id) as Control
		_expect(tile != null, "%s card tile is missing: %d." % [event_id, card_id])
		var button := tile.get_node_or_null("CardButton") as TextureButton if tile != null else null
		_expect(button != null and str(button.get_meta("action", "")) == "ui:event_banner_card:%d" % card_id, "%s card tile is not clickable: %d." % [event_id, card_id])
		if button != null:
			_menu.call("_on_button_pressed", button)
			await _settle_frames(3)
			var card_popup := _menu.get_node_or_null("Canvas/OverlayLayer/CardInfoPopup") as Control
			_expect(card_popup != null and card_popup.visible, "%s card tile did not open card detail: %d." % [event_id, card_id])
			if card_popup != null:
				card_popup.visible = false


func _check_christmas_cards() -> void:
	await _check_card_popup(CHRISTMAS_EVENT_ID, [CHRISTMAS_CARD_ID, CHRISTMAS_PLUS_CARD_ID])


func _check_screen_cta(event_id: String, expected_screen: String) -> void:
	var popup := _event_popup()
	if popup == null:
		return
	var route_button := popup.get_node_or_null("Window/RouteButton") as TextureButton
	_expect(expected_screen != "", "%s has no expected screen route in the smoke." % event_id)
	_expect(route_button != null and route_button.visible, "%s route CTA is missing." % event_id)
	if route_button == null:
		return
	_menu.call("_on_button_pressed", route_button)
	await _settle_frames(4)
	_expect(str(_menu.get("_current_screen")) == expected_screen, "%s route CTA opened %s, expected %s." % [event_id, str(_menu.get("_current_screen")), expected_screen])


func _check_attendance_cta(event_id: String) -> void:
	var popup := _event_popup()
	if popup == null:
		return
	var attendance_button := popup.get_node_or_null("Window/AttendanceButton") as TextureButton
	_expect(attendance_button != null and attendance_button.visible, "%s DAILY CTA is missing." % event_id)
	if attendance_button == null:
		return
	_menu.call("_on_button_pressed", attendance_button)
	await _settle_frames(4)
	var attendance := _menu.get_node_or_null("Canvas/OverlayLayer/AttendanceCalendarOverlay") as Control
	_expect(attendance != null and attendance.visible, "%s DAILY CTA did not open attendance." % event_id)
	if attendance != null:
		attendance.visible = false


func _summon_offer_card_for_id(offer_id: String) -> Control:
	var root := _menu.get_node_or_null("Canvas/ContentLayer/Screens/SummonMenu/PolishedLayout") as Control
	if root == null:
		return null
	for child: Node in root.get_children():
		var control := child as Control
		if control != null and str(control.get_meta("offer_id", "")) == offer_id:
			return control
	return null


func _event_popup() -> Control:
	return _menu.get_node_or_null("Canvas/OverlayLayer/EventBannerPopup") as Control


func _hide_event_popup() -> void:
	var popup := _event_popup()
	if popup != null:
		popup.visible = false


func _entry_ids(entries: Array) -> Array:
	var result: Array = []
	for entry_variant: Variant in entries:
		result.append(str(_as_dictionary(entry_variant).get("id", "")))
	return result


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


func _as_array(value: Variant) -> Array:
	return value if value is Array else []


func _as_dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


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


func _safe_bool(value: Variant) -> bool:
	match typeof(value):
		TYPE_BOOL:
			return value
		TYPE_INT, TYPE_FLOAT:
			return float(value) != 0.0
		TYPE_STRING, TYPE_STRING_NAME:
			var text := str(value).strip_edges().to_lower()
			return text in ["1", "true", "yes", "on"]
	return false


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
		print("EVENT_BANNER_READINESS_SMOKE_OK")
		quit(0)
		return
	for failure: String in _failures:
		push_error(failure)
	print("EVENT_BANNER_READINESS_SMOKE_FAIL")
	quit(1)
