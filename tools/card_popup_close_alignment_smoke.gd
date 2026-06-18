extends SceneTree

const CardInfoPopupScene := preload("res://scenes/CardInfoPopup.tscn")

const REFERENCE_CLOSE_BUTTON_POSITION := Vector2(462.0, 146.0)
const REFERENCE_CLOSE_BUTTON_SIZE := Vector2(100.0, 52.0)

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(640, 1136))
	root.size = Vector2i(640, 1136)
	var popup := CardInfoPopupScene.instantiate() as Control
	root.add_child(popup)
	await process_frame

	var close_button := popup.get_node_or_null("CloseButton") as Control
	if close_button == null:
		_fail("Card popup CloseButton is missing.")
	if close_button != null:
		_expect(close_button.position.is_equal_approx(REFERENCE_CLOSE_BUTTON_POSITION), "CloseButton matches the screenshot reference position. expected=%s actual=%s" % [str(REFERENCE_CLOSE_BUTTON_POSITION), str(close_button.position)])
		_expect(close_button.size.is_equal_approx(REFERENCE_CLOSE_BUTTON_SIZE), "CloseButton keeps the screenshot reference size. expected=%s actual=%s" % [str(REFERENCE_CLOSE_BUTTON_SIZE), str(close_button.size)])

	if is_instance_valid(popup):
		popup.queue_free()
	await process_frame

	if _failures.is_empty():
		print("CARD_POPUP_CLOSE_ALIGNMENT_SMOKE_OK")
		quit(0)
		return
	for failure: String in _failures:
		push_error("FAIL: %s" % failure)
	print("CARD_POPUP_CLOSE_ALIGNMENT_SMOKE_FAIL")
	quit(1)


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_fail(message)


func _fail(message: String) -> void:
	_failures.append(message)
