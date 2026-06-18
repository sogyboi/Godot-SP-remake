extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const VIEWPORT_SIZE := Vector2i(640, 1136)
const OUT_DIR := "res://artifacts/screenshots"

var _failures: Array[String] = []
var _state: Node = null
var _menu: Control = null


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
		_reset_attendance_state()

	_menu = MainMenuScene.instantiate()
	root.add_child(_menu)
	await _settle_frames(8)

	_menu.call("_open_attendance_calendar_overlay")
	await _settle_frames(16)
	_capture("attendance_calendar_before_claim.png")

	if _state != null:
		_state.call("claim_attendance_calendar_reward")
		_menu.call("_refresh_attendance_calendar_overlay")
	await _settle_frames(16)
	_capture("attendance_calendar_after_claim.png")

	_menu.call("_close_attendance_calendar_overlay", false)
	if _state != null:
		_reset_attendance_state()
	_menu.call("_open_og_event_list_overlay")
	await _settle_frames(4)
	_menu.call("_handle_og_event_banner_pressed", "daily_event")
	await _settle_frames(16)
	_capture("attendance_calendar_from_daily_event_banner.png")

	if _failures.is_empty():
		print("ATTENDANCE_CALENDAR_FLOW_CAPTURE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("ATTENDANCE_CALENDAR_FLOW_CAPTURE_FAIL")
	quit(1)


func _reset_attendance_state() -> void:
	if _state == null:
		return
	_state.set_meta("attendance_month_override", 5)
	_state.set_meta("attendance_year_override", 2026)
	_state.player_profile = _state.call("_sanitize_player_profile", {})
	_state.owned_cards = []
	_state.player_profile["profile_setup_complete"] = true
	_state.player_profile["username"] = "Tester"
	_state.player_profile["attendance_state"] = {
		"event_id": "",
		"cycle_key": "",
		"last_claim_reset_stamp": "",
		"current_day": 0,
		"cycle_claimed_days": [],
		"last_claimed_day": 0,
		"total_claims": 0,
	}
	_state.player_profile["shop_free_claimed"] = false
	_state.player_profile["shop_free_claim_reset_stamp"] = ""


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
		_fail("Could not save attendance capture %s: %s" % [file_name, error_string(save_error)])
	else:
		print("CAPTURE=%s" % full_path)


func _settle_frames(count: int) -> void:
	for _i in range(count):
		await process_frame


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)
