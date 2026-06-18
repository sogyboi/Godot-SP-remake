extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _get_or_create_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.set_meta("codex_disable_persistence", true)
		return existing
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta("codex_disable_persistence", true)
	root.add_child(game_state)
	return game_state


func _run() -> void:
	_get_or_create_game_state()
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(4)

	menu.call("_show_screen", "more", true)
	var top_button := _more_button(menu, "MoreRandomBox")
	var worldboss_button := _more_button(menu, "MoreWorldBoss")
	_expect(top_button != null, "MoreRandomBox exists")
	_expect(worldboss_button != null, "dynamic MoreWorldBoss exists")
	var top_rest := _button_rest_position(top_button)
	_expect(top_button.position.y >= top_rest.y + 180.0, "More buttons start below rest position on enter")
	_expect(top_button.disabled, "More buttons are disabled during enter animation")
	await _wait_seconds(0.65)
	_expect(_close_to(top_button.position, top_rest), "More buttons settle at cached rest position after enter")
	_expect(not top_button.disabled, "More buttons restore actions after enter")
	var top_action := str(top_button.get_meta("action", ""))
	_expect(top_action == "show:randombox", "More button action metadata is preserved: %s" % top_action)

	var worldboss_rest := _button_rest_position(worldboss_button)
	menu.call("_show_screen", "main", true)
	_expect(worldboss_button.disabled, "More buttons are disabled during exit animation")
	await _wait_seconds(0.14)
	_expect(worldboss_button.position.y > worldboss_rest.y + 20.0, "More buttons fall below rest position on exit")
	await _wait_seconds(0.45)
	var more_menu := menu.get_node_or_null("Canvas/ContentLayer/Screens/MoreMenu") as Control
	_expect(more_menu != null and not more_menu.visible, "More menu hides after exit")
	_expect(_close_to(worldboss_button.position, worldboss_rest), "More buttons reset to rest position after hidden exit")
	_expect(not worldboss_button.disabled, "More button disabled state restores after hidden exit")

	if is_instance_valid(menu):
		menu.queue_free()
	await process_frame

	if _failures.is_empty():
		print("MORE_MENU_ANIMATION_SMOKE_OK")
		quit(0)
		return
	for failure: String in _failures:
		push_error("FAIL: %s" % failure)
	print("MORE_MENU_ANIMATION_SMOKE_FAIL")
	quit(1)


func _more_button(menu: Node, button_name: String) -> TextureButton:
	return menu.get_node_or_null("Canvas/ContentLayer/Screens/MoreMenu/%s" % button_name) as TextureButton


func _button_rest_position(button: TextureButton) -> Vector2:
	if button == null:
		return Vector2.ZERO
	var stored: Variant = button.get_meta("more_menu_rest_position", button.position)
	return stored if stored is Vector2 else button.position


func _close_to(value: Vector2, target: Vector2, tolerance: float = 0.75) -> bool:
	return absf(value.x - target.x) <= tolerance and absf(value.y - target.y) <= tolerance


func _settle_frames(count: int) -> void:
	for _index: int in range(maxi(count, 1)):
		await process_frame


func _wait_seconds(seconds: float) -> void:
	await create_timer(maxf(seconds, 0.01)).timeout


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	if not _failures.has(message):
		_failures.append(message)
