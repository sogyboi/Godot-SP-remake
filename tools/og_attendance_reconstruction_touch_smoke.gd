extends SceneTree

const AttendanceScene := preload("res://scenes/OGAttendanceReconstructionScene.tscn")
const VIEWPORT_SIZE := Vector2i(640, 960)
const TOUCH_SCROLL_DEADZONE := 14
const MIN_TOUCH_SIZE := Vector2(44.0, 44.0)

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(VIEWPORT_SIZE)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_size = VIEWPORT_SIZE
	root.size = VIEWPORT_SIZE

	var scene := AttendanceScene.instantiate() as Control
	root.add_child(scene)
	await _settle_frames(4)

	var scroll := scene.get_node_or_null("AttendanceScrollViewport") as ScrollContainer
	_expect(scroll != null, "Attendance reconstruction scroll viewport is missing.")
	if scroll != null:
		_expect(scroll.mouse_filter == Control.MOUSE_FILTER_STOP, "Attendance scroll does not own touch input.")
		_expect(scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED, "Attendance scroll allows horizontal drift.")
		_expect(scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED, "Attendance vertical scroll is disabled.")
		_expect(scroll.follow_focus, "Attendance scroll does not follow focus.")
		_expect(scroll.scroll_deadzone >= TOUCH_SCROLL_DEADZONE, "Attendance scroll deadzone is too small.")

		var content := scroll.get_node_or_null("ScaledCocosAttendanceRoot") as Control
		_expect(content != null, "Attendance scroll content is missing.")
		if content != null:
			_expect(_has_forwarded_scroll(content), "Attendance content does not forward finger drags.")
			_expect(_drag_moves_scroll(content, scroll), "Attendance content finger drag did not move vertical scroll.")

		var card_hit := scene.get_node_or_null("AttendanceScrollViewport/ScaledCocosAttendanceRoot/AttendanceCard1/CardHitArea") as Button
		_expect(_button_touch_ready(card_hit), "Attendance card hit area is not touch-ready.")
		if card_hit != null:
			_expect(_has_forwarded_scroll(card_hit), "Attendance card hit area does not forward finger drags.")
			_expect(_drag_moves_scroll(card_hit, scroll), "Attendance card hit area finger drag did not move vertical scroll.")

		var ok_button := scene.get_node_or_null("AttendanceScrollViewport/ScaledCocosAttendanceRoot/ATTENDANCE_OK") as Button
		_expect(_button_touch_ready(ok_button), "Attendance OK button is not touch-ready.")
		if ok_button != null:
			_expect(_has_forwarded_scroll(ok_button), "Attendance OK button does not forward finger drags.")

	if is_instance_valid(scene):
		scene.queue_free()
	await _settle_frames(2)

	if _failures.is_empty():
		print("OG_ATTENDANCE_RECONSTRUCTION_TOUCH_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("OG_ATTENDANCE_RECONSTRUCTION_TOUCH_SMOKE_FAIL")
	quit(1)


func _drag_moves_scroll(surface: Control, scroll: ScrollContainer) -> bool:
	scroll.scroll_vertical = 0
	var press := InputEventScreenTouch.new()
	press.index = 0
	press.position = Vector2(320.0, 640.0)
	press.pressed = true
	surface.emit_signal("gui_input", press)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(320.0, 480.0)
	drag.relative = Vector2(0.0, -160.0)
	surface.emit_signal("gui_input", drag)
	var release := InputEventScreenTouch.new()
	release.index = 0
	release.position = Vector2(320.0, 480.0)
	release.pressed = false
	surface.emit_signal("gui_input", release)
	return scroll.scroll_vertical > 0 and scroll.scroll_horizontal == 0


func _has_forwarded_scroll(control: Control) -> bool:
	if control == null:
		return false
	for connection: Dictionary in control.gui_input.get_connections():
		var callable: Callable = connection.get("callable", Callable())
		if callable.get_method() == &"_on_forwarded_touch_scroll_gui_input":
			return true
	return false


func _button_touch_ready(button: Button) -> bool:
	return button != null and button.size.x >= MIN_TOUCH_SIZE.x and button.size.y >= MIN_TOUCH_SIZE.y and button.mouse_filter == Control.MOUSE_FILTER_STOP and button.get_signal_connection_list("pressed").size() > 0


func _settle_frames(count: int) -> void:
	for _i in range(count):
		await process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition and not _failures.has(message):
		_failures.append(message)
