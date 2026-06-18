extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const TEST_MONTH := 5
const TEST_YEAR := 2026
const TEST_MONTH_CARD_ID := 460
const DECEMBER_MONTH := 12
const DECEMBER_CARD_ID := 703

var _failures: Array[String] = []
var _menu: Control = null
var _state: Node = null


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_state = root.get_node_or_null("/root/GameState")
	if _state != null:
		_state.set_meta("codex_disable_persistence", true)
		_state.set_meta("attendance_month_override", TEST_MONTH)
		_state.set_meta("attendance_year_override", TEST_YEAR)
		_state.player_profile = _state.call("_sanitize_player_profile", {})
		_state.player_profile["profile_setup_complete"] = true
		_state.player_profile["username"] = "Tester"
		_state.owned_cards = []

	_menu = MainMenuScene.instantiate()
	root.add_child(_menu)
	await _settle_frames(4)

	await _check_daily_event_banner_entry()
	await _check_december_daily_event_banner_entry()
	await _check_shop_claim_stays_out_of_calendar()
	await _check_claim_keeps_overlay_visible()
	await _check_close()

	if is_instance_valid(_menu):
		root.remove_child(_menu)
		_menu.queue_free()
	await _settle_frames(2)
	_finish()


func _check_daily_event_banner_entry() -> void:
	_menu.call("_open_og_event_list_overlay")
	await _settle_frames(2)
	_menu.call("_handle_og_event_banner_pressed", "daily_event")
	await _settle_frames(3)
	var event_overlay := _menu.get_node_or_null("Canvas/OverlayLayer/OgEventListOverlay") as Control
	_expect(event_overlay == null or not event_overlay.visible, "Daily Event did not close the OG event list overlay.")
	await _press_event_popup_attendance_cta("Daily Event")
	var attendance := _attendance_overlay()
	_expect(attendance != null and attendance.visible, "Daily Event did not open the attendance calendar overlay.")
	var calendar := _calendar_scene()
	_expect(calendar != null, "Attendance calendar scene was missing after Daily Event entry.")
	if calendar != null and calendar.has_method("debug_current_claim_day"):
		_expect(_safe_int(calendar.call("debug_current_claim_day"), 0) == 1, "Daily Event attendance did not start on Day 1.")
	if calendar != null and calendar.has_method("debug_featured_card_id"):
		_expect(_safe_int(calendar.call("debug_featured_card_id"), 0) == TEST_MONTH_CARD_ID, "Daily Event attendance did not open the current month card.")
	_check_calendar_reward_labels(calendar)
	await _check_attendance_card_info_popup(calendar)
	_close_attendance_overlay_now()
	await _settle_frames(1)


func _check_december_daily_event_banner_entry() -> void:
	if _state == null:
		_fail("GameState autoload was not available for December attendance check.")
		return
	_state.set_meta("attendance_month_override", DECEMBER_MONTH)
	_state.set_meta("attendance_year_override", TEST_YEAR)
	_state.player_profile["attendance_state"] = {}
	_menu.call("_open_og_event_list_overlay")
	await _settle_frames(2)
	_menu.call("_handle_og_event_banner_pressed", "daily_event")
	await _settle_frames(3)
	await _press_event_popup_attendance_cta("December Daily Event")
	var calendar := _calendar_scene()
	_expect(calendar != null, "December Daily Event did not open the attendance calendar.")
	if calendar == null:
		return
	if calendar.has_method("debug_featured_card_id"):
		_expect(_safe_int(calendar.call("debug_featured_card_id"), 0) == DECEMBER_CARD_ID, "December Daily Event should feature card 703.")
	if calendar.has_method("debug_day_reward_texts"):
		var texts := _as_dictionary(calendar.call("debug_day_reward_texts"))
		_expect(str(texts.get(10, "")).contains("Christmas Anxo"), "December day 10 should name Christmas Anxo.")
	if calendar.has_method("debug_card_interaction_summary"):
		var summary := _as_dictionary(calendar.call("debug_card_interaction_summary"))
		var featured := _as_dictionary(summary.get("FeaturedSerazCard", {}))
		var day_ten := _as_dictionary(summary.get("Day10SerazReward", {}))
		_expect(_safe_int(featured.get("catalog_id", 0), 0) == DECEMBER_CARD_ID, "December featured card hit area should use card 703.")
		_expect(_safe_int(day_ten.get("catalog_id", 0), 0) == DECEMBER_CARD_ID, "December day 10 hit area should use card 703.")
	_close_attendance_overlay_now()
	_state.set_meta("attendance_month_override", TEST_MONTH)
	await _settle_frames(1)


func _press_event_popup_attendance_cta(context: String) -> void:
	var popup := _menu.get_node_or_null("Canvas/OverlayLayer/EventBannerPopup") as Control
	_expect(popup != null and popup.visible, "%s did not open the rich event popup." % context)
	if popup == null:
		return
	var attendance_button := popup.get_node_or_null("Window/AttendanceButton") as TextureButton
	_expect(attendance_button != null and attendance_button.visible, "%s rich popup DAILY CTA is missing." % context)
	if attendance_button == null:
		return
	_menu.call("_on_button_pressed", attendance_button)
	await _settle_frames(4)


func _check_shop_claim_stays_out_of_calendar() -> void:
	_menu.call("_show_screen", "shop")
	await _settle_frames(3)
	var button := _menu.get_node_or_null("Canvas/ContentLayer/Screens/ShopMenu/RecoveredLayout/Scroll/Content/SpecialPanel/FreeClaimButton") as TextureButton
	_expect(button != null, "Shop CHECK-IN button is missing.")
	if button == null:
		return
	_expect(str(button.get_meta("action", "")) == "ui:shop_free", "Shop CHECK-IN button action changed unexpectedly.")
	var gems_before := _safe_int(_state.player_profile.get("gems", 0), 0) if _state != null else 0
	_menu.call("_handle_ui_action", button, str(button.get_meta("action", "")))
	await _settle_frames(6)
	var attendance := _attendance_overlay()
	_expect(attendance == null or not attendance.visible, "Shop CHECK-IN opened the attendance calendar overlay.")
	if _state != null:
		_expect(_safe_bool(_state.player_profile.get("shop_free_claimed", false)), "Shop CHECK-IN did not mark the shop bonus claimed.")
		_expect(_safe_int(_state.player_profile.get("gems", 0), 0) > gems_before, "Shop CHECK-IN did not grant gems.")
		var attendance_snapshot: Dictionary = _state.call("get_attendance_calendar_snapshot") if _state.has_method("get_attendance_calendar_snapshot") else {}
		_expect(_safe_bool(attendance_snapshot.get("can_claim", false)), "Shop CHECK-IN consumed the attendance calendar claim.")
	await _settle_frames(2)
	var claimed_text := button.get_node_or_null("Text") as Label
	_expect(button.disabled, "Shop CHECK-IN button stays enabled after the free bonus is claimed.")
	_expect(claimed_text != null and claimed_text.text == "CLAIMED", "Shop CHECK-IN button does not show CLAIMED after the free bonus is claimed.")
	if _menu.has_method("_dismiss_visible_overlay_for_back"):
		_menu.call("_dismiss_visible_overlay_for_back")
		await _settle_frames(2)


func _check_claim_keeps_overlay_visible() -> void:
	if _state == null:
		_fail("GameState autoload was not available for claim check.")
		return
	_menu.call("_open_attendance_calendar_overlay")
	await _settle_frames(3)
	var result: Dictionary = _state.call("claim_attendance_calendar_reward")
	_expect(_safe_bool(result.get("ok", false)), "State claim from main-menu smoke failed.")
	_menu.call("_refresh_attendance_calendar_overlay")
	await _settle_frames(3)
	var attendance := _attendance_overlay()
	_expect(attendance != null and attendance.visible, "Attendance overlay did not stay visible after claim refresh.")
	var calendar := _calendar_scene()
	if calendar != null and calendar.has_method("debug_claim_label"):
		_expect(str(calendar.call("debug_claim_label")) == "CLAIM DAY", "Attendance claim button did not keep CLAIM DAY label after claim.")
	if calendar != null and calendar.has_method("debug_close_label"):
		_expect(str(calendar.call("debug_close_label")) == "CLOSE", "Attendance close button is not labeled CLOSE.")
	if calendar != null and calendar.has_method("debug_claim_button_enabled"):
		_expect(not _safe_bool(calendar.call("debug_claim_button_enabled")), "Attendance claim button stayed enabled after today was claimed.")
	if calendar != null and calendar.has_method("debug_claimed_days"):
		_expect(_as_array(calendar.call("debug_claimed_days")).has(1), "Attendance calendar did not show Day 1 claimed after claim.")
	_check_calendar_reward_labels(calendar)
	_check_reward_sequence_layers_above_calendar()


func _check_close() -> void:
	var calendar := _calendar_scene()
	var close_button: TextureButton = null
	if calendar != null:
		close_button = calendar.get_node_or_null("OGAttendanceCalendarExactCanvas/AttendanceCloseButton") as TextureButton
	if calendar != null and calendar.has_signal("close_requested"):
		calendar.set_meta("close_signal_seen", false)
		var watch_close := func() -> void:
			calendar.set_meta("close_signal_seen", true)
		calendar.connect("close_requested", watch_close, CONNECT_ONE_SHOT)
	_expect(close_button != null, "Attendance CLOSE button is missing.")
	if close_button != null:
		_expect(close_button.get_signal_connection_list("pressed").size() > 0, "Attendance CLOSE button has no pressed handler.")
		close_button.emit_signal("pressed")
	else:
		_close_attendance_overlay_now()
	await _settle_frames(15)
	_expect(calendar == null or _safe_bool(calendar.get_meta("close_signal_seen", false)), "Attendance CLOSE button did not emit close_requested.")
	var attendance := _attendance_overlay()
	_expect(attendance == null or not attendance.visible, "Attendance close did not hide the overlay.")


func _attendance_overlay() -> Control:
	if _menu == null:
		return null
	return _menu.get_node_or_null("Canvas/OverlayLayer/AttendanceCalendarOverlay") as Control


func _calendar_scene() -> Control:
	var overlay := _attendance_overlay()
	if overlay == null:
		return null
	return overlay.get_node_or_null("Calendar") as Control


func _check_calendar_reward_labels(calendar: Control) -> void:
	if calendar == null:
		_fail("Attendance calendar was unavailable for reward label checks.")
		return
	if not calendar.has_method("debug_day_reward_texts"):
		_fail("Attendance calendar did not expose reward text debug data.")
		return
	var texts := _as_dictionary(calendar.call("debug_day_reward_texts"))
	_expect(str(texts.get(1, "")) == "Gold x2000", "Day 1 amount label was wrong.")
	_expect(str(texts.get(5, "")) == "Wine x1", "Day 5 amount label was wrong.")
	_expect(str(texts.get(9, "")) == "Random Box x1", "Day 9 amount label was wrong.")
	_expect(str(texts.get(10, "")).contains("Chury x1"), "Day 10 card label did not match May config.")


func _check_attendance_card_info_popup(calendar: Control) -> void:
	if calendar == null:
		_fail("Attendance calendar was unavailable for card info checks.")
		return
	if not calendar.has_method("debug_card_interaction_summary"):
		_fail("Attendance calendar did not expose card interaction debug data.")
		return
	var summary := _as_dictionary(calendar.call("debug_card_interaction_summary"))
	var featured := _as_dictionary(summary.get("FeaturedSerazCard", {}))
	var day_ten := _as_dictionary(summary.get("Day10SerazReward", {}))
	_expect(_safe_bool(featured.get("clickable", false)), "Featured attendance card is not clickable.")
	_expect(_safe_bool(featured.get("gleam", false)), "Featured attendance card gleam is not active.")
	_expect(_safe_int(featured.get("catalog_id", 0), 0) == TEST_MONTH_CARD_ID, "Featured attendance card hit area has wrong card id.")
	_expect(_safe_bool(day_ten.get("clickable", false)), "Day 10 attendance card is not clickable.")
	_expect(_safe_bool(day_ten.get("gleam", false)), "Day 10 attendance card gleam is not active.")
	var hit := calendar.get_node_or_null("OGAttendanceCalendarExactCanvas/FeaturedSerazCard/CardHitArea") as TextureButton
	_expect(hit != null, "Featured attendance card hit area is missing.")
	if hit == null:
		return
	hit.emit_signal("pressed")
	await _settle_frames(4)
	var popup: Control = null
	if _menu != null:
		popup = _menu.get_node_or_null("Canvas/OverlayLayer/CardInfoPopup") as Control
	_expect(popup != null and popup.visible, "Clicking attendance card did not open the card info popup.")
	if popup != null:
		var calendar_canvas := calendar as CanvasItem
		var popup_canvas := popup as CanvasItem
		if popup_canvas != null and calendar_canvas != null:
			_expect(popup_canvas.z_index > calendar_canvas.z_index, "Card info popup is not above the attendance calendar.")
		var name_label := popup.get_node_or_null("NameLabel") as Label
		if name_label != null:
			_expect(str(name_label.text) == "Chury", "Attendance card info popup opened the wrong card.")
		var level_summary := popup.get_node_or_null("LevelSummary") as Label
		if level_summary != null:
			_expect(str(level_summary.text) == "CATALOG ENTRY", "Attendance card info popup is not a non-owned catalog entry.")
		for owned_only_name in ["SellButton", "LeaderButton", "FusionButton", "EquipSlot0", "EquipSlot1"]:
			var owned_only := popup.get_node_or_null(owned_only_name) as CanvasItem
			if owned_only != null:
				_expect(not owned_only.visible, "%s should be hidden for non-owned attendance card info." % owned_only_name)
	if _menu != null and _menu.has_method("_hide_card_info_popup"):
		_menu.call("_hide_card_info_popup")
	await _settle_frames(1)


func _check_reward_sequence_layers_above_calendar() -> void:
	if _menu == null:
		return
	var calendar := _calendar_scene()
	var reward_sequence: Node = null
	if _menu.has_method("_ensure_reward_sequence_overlay"):
		reward_sequence = _menu.call("_ensure_reward_sequence_overlay") as Node
	if reward_sequence != null and _menu.has_method("_raise_reward_sequence_overlay"):
		_menu.call("_raise_reward_sequence_overlay", reward_sequence)
	var reward_canvas := reward_sequence as CanvasItem
	var calendar_canvas := calendar as CanvasItem
	_expect(reward_canvas != null, "Reward reveal overlay was missing.")
	_expect(calendar_canvas != null, "Attendance calendar was not a CanvasItem.")
	if reward_canvas != null and calendar_canvas != null:
		_expect(reward_canvas.z_index > calendar_canvas.z_index, "Reward reveal overlay is not above the attendance calendar.")
	if reward_sequence != null and calendar != null and reward_sequence.get_parent() == calendar.get_parent():
		_expect(reward_sequence.get_index() > calendar.get_index(), "Reward reveal overlay was not moved in front of the calendar.")


func _close_attendance_overlay_now() -> void:
	if _menu != null and _menu.has_method("_close_attendance_calendar_overlay"):
		_menu.call("_close_attendance_calendar_overlay", false)


func _settle_frames(count: int) -> void:
	for _i in range(count):
		await process_frame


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


func _expect(condition: bool, message: String) -> void:
	if not condition and not _failures.has(message):
		_failures.append(message)


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)


func _finish() -> void:
	if _failures.is_empty():
		print("ATTENDANCE_CALENDAR_MAIN_MENU_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("ATTENDANCE_CALENDAR_MAIN_MENU_SMOKE_FAIL")
	quit(1)
