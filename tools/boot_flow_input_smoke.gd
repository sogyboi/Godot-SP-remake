extends SceneTree

const SplashScene := preload("res://splash_screen.tscn")
const BootFlowScript := preload("res://scripts/boot_flow.gd")

var _failures: Array[String] = []
var _enter_requested_count := 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_check_boot_constants()
	await _check_ui_accept_input()
	await _check_pointer_input()

	if _failures.is_empty():
		print("BOOT_FLOW_INPUT_SMOKE_OK")
		quit(0)
		return

	for failure in _failures:
		push_error(failure)
	quit(1)


func _check_boot_constants() -> void:
	var boot_flow := BootFlowScript.new()
	if abs(float(boot_flow.LOADING_PRELOAD_ANIMATION_SECONDS) - 0.20) > 0.001:
		_fail("Boot preload timing constant was not updated to 0.20 seconds.")
	if abs(float(boot_flow.MIN_LOADING_SECONDS) - 0.45) > 0.001:
		_fail("Boot minimum loading constant was not updated to 0.45 seconds.")
	if abs(float(boot_flow.LOADING_HANDOFF_SETTLE_SECONDS) - 0.06) > 0.001:
		_fail("Boot handoff settle constant was not updated to 0.06 seconds.")
	if abs(float(boot_flow.LOADING_FADE_SECONDS) - 0.12) > 0.001:
		_fail("Boot fade constant was not updated to 0.12 seconds.")
	boot_flow.free()


func _check_ui_accept_input() -> void:
	var splash = await _instantiate_splash()
	_enter_requested_count = 0
	splash.enter_requested.connect(_on_enter_requested)
	var event := InputEventAction.new()
	event.action = "ui_accept"
	event.pressed = true
	splash.call("_unhandled_input", event)
	await process_frame
	if not bool(splash.get("_enter_requested_sent")) or _enter_requested_count != 1:
		_fail("Splash screen did not emit enter_requested for ui_accept.")
	await _dispose_node(splash)


func _check_pointer_input() -> void:
	var splash = await _instantiate_splash()
	_enter_requested_count = 0
	splash.enter_requested.connect(_on_enter_requested)
	var mouse_event := InputEventMouseButton.new()
	mouse_event.button_index = MOUSE_BUTTON_LEFT
	mouse_event.pressed = true
	splash.call("_on_enter_bar_gui_input", mouse_event)
	await process_frame
	if not bool(splash.get("_enter_requested_sent")) or _enter_requested_count != 1:
		_fail("Splash screen did not emit enter_requested for pointer input.")
	await _dispose_node(splash)


func _instantiate_splash():
	var splash := SplashScene.instantiate()
	root.add_child(splash)
	await process_frame
	await process_frame
	return splash


func _dispose_node(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	node.queue_free()
	await process_frame


func _fail(message: String) -> void:
	if _failures.has(message):
		return
	_failures.append(message)


func _on_enter_requested() -> void:
	_enter_requested_count += 1
