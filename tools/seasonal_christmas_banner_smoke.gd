extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

const TEST_MONTH := 12
const TEST_YEAR := 2026
const CHRISTMAS_CARD_ID := 703
const CHRISTMAS_PLUS_CARD_ID := 704

var _failures: Array[String] = []
var _state: Node = null
var _menu: Control = null


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_state = _get_or_create_game_state()
	await _settle_frames(2)
	_prepare_december_state()

	_check_christmas_assets()
	_check_december_attendance_snapshot()
	await _check_daily_event_route_opens_christmas_calendar()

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


func _prepare_december_state() -> void:
	if _state == null:
		_fail("GameState is not available.")
		return
	_state.set_meta("codex_disable_persistence", true)
	_state.set_meta("attendance_month_override", TEST_MONTH)
	_state.set_meta("attendance_year_override", TEST_YEAR)
	if _state.has_method("_sanitize_player_profile"):
		_state.set("player_profile", _state.call("_sanitize_player_profile", {}))
	var profile := _as_dictionary(_state.get("player_profile")).duplicate(true)
	profile["profile_setup_complete"] = true
	profile["username"] = "Seasonal Tester"
	profile["attendance_state"] = {}
	_state.set("player_profile", profile)
	if _state.get("owned_cards") is Array:
		_state.set("owned_cards", [])


func _check_christmas_assets() -> void:
	for path: String in [
		"res://ref/events/christmas_banner.png",
		"res://ref/sprites/card_%d.jpg" % CHRISTMAS_CARD_ID,
		"res://ref/sprites/unit_%d.png" % CHRISTMAS_CARD_ID,
		"res://ref/sprites/card_%d.jpg" % CHRISTMAS_PLUS_CARD_ID,
		"res://ref/sprites/unit_%d.png" % CHRISTMAS_PLUS_CARD_ID,
	]:
		_expect(_resource_exists(path), "Christmas asset is missing: %s" % path)
		var texture := load(path) as Texture2D
		_expect(texture != null and texture.get_width() > 0 and texture.get_height() > 0, "Christmas asset did not load as a texture: %s" % path)


func _check_december_attendance_snapshot() -> void:
	if _state == null or not _state.has_method("get_attendance_calendar_snapshot"):
		_fail("GameState attendance snapshot API is unavailable.")
		return
	var snapshot := _as_dictionary(_state.call("get_attendance_calendar_snapshot"))
	_expect(str(snapshot.get("event_id", "")) == "daily_december_10_day", "December attendance event id changed.")
	_expect(str(snapshot.get("title", "")) == "December Daily Event", "December attendance title changed.")
	_expect(_safe_int(snapshot.get("month_index", 0), 0) == TEST_MONTH, "December attendance month index changed.")
	_expect(_safe_int(snapshot.get("featured_card_id", 0), 0) == CHRISTMAS_CARD_ID, "December attendance featured card id changed.")
	var featured_card := _as_dictionary(snapshot.get("featured_card", {}))
	_expect(str(featured_card.get("name", "")).to_upper().contains("CHRISTMAS"), "December attendance featured card is not Christmas-themed.")
	_expect(str(featured_card.get("card_art_path", "")).ends_with("card_%d.jpg" % CHRISTMAS_CARD_ID), "December attendance featured card art path changed.")

	var days := _as_array(snapshot.get("days", []))
	_expect(days.size() == 10, "December attendance should expose 10 reward days.")
	var day_ten := _day_entry(days, 10)
	_expect(_safe_int(day_ten.get("catalog_id", 0), 0) == CHRISTMAS_CARD_ID, "December day 10 reward should be Christmas Anxo.")
	_expect(str(day_ten.get("reward_text", "")).contains("Christmas Anxo"), "December day 10 reward text should name Christmas Anxo.")
	var rows := _as_array(day_ten.get("reward_rows", []))
	var first_row := _as_dictionary(rows[0]) if rows.size() > 0 else {}
	_expect(str(first_row.get("grant_kind", "")) == "catalog_card", "December day 10 reward should grant a catalog card.")
	_expect(_safe_int(first_row.get("catalog_id", 0), 0) == CHRISTMAS_CARD_ID, "December day 10 reward row should grant card 703.")


func _check_daily_event_route_opens_christmas_calendar() -> void:
	_menu = MainMenuScene.instantiate()
	_menu.set_meta("event_banner_date_override", {"year": TEST_YEAR, "month": TEST_MONTH, "day": 15})
	root.add_child(_menu)
	await _settle_frames(4)

	await _check_christmas_event_popup()

	_menu.call("_open_og_event_list_overlay")
	await _settle_frames(2)
	_menu.call("_handle_og_event_banner_pressed", "daily_event")
	await _settle_frames(4)

	var daily_popup := _menu.get_node_or_null("Canvas/OverlayLayer/EventBannerPopup") as Control
	_expect(daily_popup != null and daily_popup.visible, "Daily Event should open the rich popup before attendance.")
	if daily_popup != null:
		var daily_button := daily_popup.get_node_or_null("Window/AttendanceButton") as TextureButton
		_expect(daily_button != null and daily_button.visible, "Daily Event popup should expose the DAILY CTA.")
		if daily_button != null:
			_menu.call("_on_button_pressed", daily_button)
			await _settle_frames(4)

	var event_overlay := _menu.get_node_or_null("Canvas/OverlayLayer/OgEventListOverlay") as Control
	_expect(event_overlay == null or not event_overlay.visible, "Daily Event did not close the OG event list overlay.")
	var attendance := _menu.get_node_or_null("Canvas/OverlayLayer/AttendanceCalendarOverlay") as Control
	_expect(attendance != null and attendance.visible, "Daily Event did not open the attendance calendar overlay.")
	if attendance == null:
		return
	var calendar := attendance.get_node_or_null("Calendar") as Control
	_expect(calendar != null, "Attendance calendar scene is missing.")
	if calendar == null:
		return
	if calendar.has_method("debug_featured_card_id"):
		_expect(_safe_int(calendar.call("debug_featured_card_id"), 0) == CHRISTMAS_CARD_ID, "Calendar featured card should be Christmas Anxo.")
	if calendar.has_method("debug_day_reward_texts"):
		var reward_texts := _as_dictionary(calendar.call("debug_day_reward_texts"))
		_expect(str(reward_texts.get(10, "")).contains("Christmas Anxo"), "Calendar day 10 text should name Christmas Anxo.")
	if calendar.has_method("debug_card_interaction_summary"):
		var summary := _as_dictionary(calendar.call("debug_card_interaction_summary"))
		_check_card_interaction(_as_dictionary(summary.get("FeaturedSerazCard", {})), "Featured Christmas card")
		_check_card_interaction(_as_dictionary(summary.get("Day10SerazReward", {})), "Day 10 Christmas card")

	var hit := calendar.get_node_or_null("OGAttendanceCalendarExactCanvas/FeaturedSerazCard/CardHitArea") as TextureButton
	_expect(hit != null, "Featured Christmas card hit area is missing.")
	if hit != null:
		hit.emit_signal("pressed")
		await _settle_frames(4)
		var popup := _menu.get_node_or_null("Canvas/OverlayLayer/CardInfoPopup") as Control
		_expect(popup != null and popup.visible, "Clicking the Christmas attendance card did not open the card info popup.")
		if popup != null:
			var name_label := popup.get_node_or_null("NameLabel") as Label
			_expect(name_label != null and str(name_label.text).to_upper().contains("CHRISTMAS"), "Christmas card info popup opened the wrong card.")


func _check_christmas_event_popup() -> void:
	_menu.call("_refresh_event_banner_ui")
	await _settle_frames(2)
	var dock_button := _menu.get_node_or_null("Canvas/HubLayer/EventBannerDock/EventBannerButton") as TextureButton
	_expect(dock_button != null, "Christmas dock banner is missing.")
	if dock_button != null:
		_expect(str(dock_button.get_meta("event_id", "")) == "christmas_cards_december", "December dock should show the Christmas event.")
		var texture := dock_button.texture_normal
		_expect(texture != null and texture.get_width() > 0, "December dock banner texture did not load.")
	_menu.call("_handle_event_banner_entry_pressed", "seasonal", "christmas_cards_december", false)
	await _settle_frames(2)
	var popup := _menu.get_node_or_null("Canvas/OverlayLayer/EventBannerPopup") as Control
	_expect(popup != null and popup.visible, "Christmas event popup did not open.")
	if popup == null:
		return
	var window := popup.get_node_or_null("Window") as Control
	_expect(window != null, "Christmas event popup window is missing.")
	if window == null:
		return
	var banner_art := window.get_node_or_null("BannerArt") as TextureRect
	var cards_row := window.get_node_or_null("CardsRow") as Control
	var drop_info := window.get_node_or_null("DropInfo") as Label
	_expect(banner_art != null and banner_art.texture != null and banner_art.texture.get_width() > 0, "Christmas popup banner art did not load.")
	_expect(cards_row != null and cards_row.get_node_or_null("EventCard%d" % CHRISTMAS_CARD_ID) != null, "Christmas popup did not show card 703.")
	_expect(cards_row != null and cards_row.get_node_or_null("EventCard%d" % CHRISTMAS_PLUS_CARD_ID) != null, "Christmas popup did not show evolution preview 704.")
	_expect(drop_info != null and str(drop_info.text).contains("2x Christmas ANXO"), "Christmas popup should explain the 704 evolution source.")
	popup.visible = false


func _check_card_interaction(entry: Dictionary, label: String) -> void:
	_expect(_safe_bool(entry.get("exists", false)), "%s entry is missing." % label)
	_expect(_safe_bool(entry.get("clickable", false)), "%s is not clickable." % label)
	_expect(_safe_bool(entry.get("gleam", false)), "%s gleam is not active." % label)
	_expect(_safe_int(entry.get("catalog_id", 0), 0) == CHRISTMAS_CARD_ID, "%s catalog id changed." % label)


func _day_entry(days: Array, day: int) -> Dictionary:
	for day_variant: Variant in days:
		var entry := _as_dictionary(day_variant)
		if _safe_int(entry.get("day", 0), 0) == day:
			return entry
	return {}


func _resource_exists(path: String) -> bool:
	var clean := path.strip_edges()
	return clean != "" and (FileAccess.file_exists(clean) or ResourceLoader.exists(clean))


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
		print("SEASONAL_CHRISTMAS_BANNER_SMOKE_OK")
		quit(0)
		return
	for failure: String in _failures:
		push_error(failure)
	print("SEASONAL_CHRISTMAS_BANNER_SMOKE_FAIL")
	quit(1)
