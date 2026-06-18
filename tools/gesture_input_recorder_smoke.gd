extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if not ResourceLoader.exists("res://tools/gesture_input_recorder.gd"):
		push_error("Gesture recorder script is missing.")
		print("GESTURE_INPUT_RECORDER_SMOKE_FAIL")
		quit(1)
		return
	print("GESTURE_INPUT_RECORDER_SMOKE_OK")
	quit(0)
