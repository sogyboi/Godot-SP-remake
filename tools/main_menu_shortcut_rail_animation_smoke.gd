extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var menu := MainMenuScene.instantiate()
	menu.set_meta("boot_flow_controls_secondary_warmup", true)
	root.add_child(menu)
	await _settle_frames(5)

	var config := _as_dict(menu.call("debug_main_shortcut_rail_animation_config"))
	_expect(_approx(float(config.get("initial_delay", 0.0)), 0.05), "main shortcut rail uses 2x faster 0.05s initial delay")
	_expect(_approx(float(config.get("stagger", 0.0)), 0.05), "main shortcut rail staggers each banner 2x faster by 0.05s")
	_expect(_approx(float(config.get("slide_duration", 0.0)), 0.15), "main shortcut rail uses 2x faster 0.15s slide")
	_expect(_approx(float(config.get("settle_duration", 0.0)), 0.025), "main shortcut rail uses 2x faster 0.025s settle")
	_expect(_approx(float(config.get("start_offset_x", 0.0)), 200.0), "main shortcut rail starts near the OG 200px right offset")
	_expect(_approx(float(config.get("overshoot_x", 0.0)), -5.0), "main shortcut rail keeps the OG 5px overshoot")
	_expect(str(config.get("sound_stream", "")) == "", "main shortcut rail is silent")

	var names := _shortcut_names(_as_array(config.get("shortcuts", [])))
	for required_name: String in ["GiftShortcut", "NoticeShortcut", "SocialShortcut", "MissionShortcut", "DailyShortcut", "DevilShortcut", "InventoryShortcut"]:
		_expect(names.has(required_name), "%s is included in the cascading right-side rail" % required_name)

	menu.call("_show_screen", "notice", false)
	await _settle_frames(2)
	var rest_snapshot := _shortcut_snapshot(menu)

	menu.call("_show_screen", "main", true)
	var immediate_snapshot := _shortcut_snapshot(menu)
	_expect(bool(menu.call("debug_main_shortcut_rail_animating")), "main shortcut rail marks itself animating during return")
	for shortcut_name: String in names:
		if not rest_snapshot.has(shortcut_name) or not immediate_snapshot.has(shortcut_name):
			continue
		var rest := _as_dict(rest_snapshot[shortcut_name])
		var immediate := _as_dict(immediate_snapshot[shortcut_name])
		var rest_position: Vector2 = rest.get("position", Vector2.ZERO)
		var immediate_position: Vector2 = immediate.get("position", Vector2.ZERO)
		_expect(immediate_position.x >= rest_position.x + 190.0, "%s starts off to the right before sliding in" % shortcut_name)
		_expect(_safe_bool(immediate.get("disabled", false)), "%s is disabled while sliding in" % shortcut_name)

	await create_timer(0.8).timeout
	await _settle_frames(2)
	var final_snapshot := _shortcut_snapshot(menu)
	_expect(not bool(menu.call("debug_main_shortcut_rail_animating")), "main shortcut rail clears animating after return")
	for shortcut_name: String in names:
		if not rest_snapshot.has(shortcut_name) or not final_snapshot.has(shortcut_name):
			continue
		var rest := _as_dict(rest_snapshot[shortcut_name])
		var final := _as_dict(final_snapshot[shortcut_name])
		_expect(_vector_close(final.get("position", Vector2.ZERO), rest.get("position", Vector2.ZERO)), "%s settles back to its authored position" % shortcut_name)
		_expect(_safe_bool(final.get("disabled", false)) == _safe_bool(rest.get("disabled", false)), "%s restores its disabled state after sliding in" % shortcut_name)

	var tab_player := menu.get_node_or_null("Audio/TabPlayer") as AudioStreamPlayer
	_expect(_player_stream_path(tab_player) == "", "return animation does not play per-banner tab SFX")

	if is_instance_valid(menu):
		menu.queue_free()
	await process_frame
	_finish()


func _shortcut_names(shortcuts: Array) -> Array[String]:
	var names: Array[String] = []
	for shortcut_variant: Variant in shortcuts:
		var shortcut := _as_dict(shortcut_variant)
		names.append(str(shortcut.get("name", "")))
	return names


func _shortcut_snapshot(menu: Node) -> Dictionary:
	var snapshot := {}
	var config := _as_dict(menu.call("debug_main_shortcut_rail_animation_config"))
	for shortcut_variant: Variant in _as_array(config.get("shortcuts", [])):
		var shortcut := _as_dict(shortcut_variant)
		var shortcut_name := str(shortcut.get("name", ""))
		if shortcut_name == "":
			continue
		snapshot[shortcut_name] = {
			"position": shortcut.get("position", Vector2.ZERO),
			"disabled": shortcut.get("disabled", false),
		}
	return snapshot


func _player_stream_path(player: AudioStreamPlayer) -> String:
	if player == null or player.stream == null:
		return ""
	return str(player.stream.resource_path).replace("\\", "/")


func _settle_frames(count: int) -> void:
	for _index: int in range(maxi(count, 1)):
		await process_frame


func _as_dict(value: Variant) -> Dictionary:
	return value as Dictionary if value is Dictionary else {}


func _as_array(value: Variant) -> Array:
	return value as Array if value is Array else []


func _safe_bool(value: Variant) -> bool:
	match typeof(value):
		TYPE_BOOL:
			return bool(value)
		TYPE_INT, TYPE_FLOAT:
			return int(value) != 0
		TYPE_STRING:
			return ["1", "true", "yes", "on"].has(str(value).strip_edges().to_lower())
		_:
			return false


func _approx(value: float, expected: float, tolerance: float = 0.001) -> bool:
	return absf(value - expected) <= tolerance


func _vector_close(a: Variant, b: Variant, tolerance: float = 0.1) -> bool:
	if not (a is Vector2) or not (b is Vector2):
		return false
	return (a as Vector2).distance_to(b as Vector2) <= tolerance


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("[OK] ", message)
	else:
		push_error("[FAIL] %s" % message)
		_failures.append(message)


func _finish() -> void:
	if _failures.is_empty():
		print("MAIN_MENU_SHORTCUT_RAIL_ANIMATION_OK")
		quit(0)
		return
	for failure: String in _failures:
		printerr("MAIN_MENU_SHORTCUT_RAIL_ANIMATION_FAIL: ", failure)
	quit(1)
