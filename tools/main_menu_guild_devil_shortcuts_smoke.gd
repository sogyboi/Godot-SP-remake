extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame

	var guild_button := menu.get_node_or_null("Canvas/HubLayer/DevilButton") as TextureButton
	var devil_shortcut := menu.get_node_or_null("Canvas/HubLayer/DevilShortcut") as TextureButton
	var daily_shortcut := menu.get_node_or_null("Canvas/HubLayer/DailyShortcut") as TextureButton

	_expect(guild_button != null, "Round Guild button exists in the old Devil slot")
	if guild_button != null:
		_expect(str(guild_button.get_meta("action", "")) == "show:guild", "Round Guild button opens Guild")
		_expect(str(guild_button.get_meta("frame_normal", "")) == "main_btn_guild.png", "Round Guild button uses guild normal art")
		_expect(str(guild_button.get_meta("frame_pressed", "")) == "main_btn_guild_down.png", "Round Guild button uses guild pressed art")
		var text_label := guild_button.get_node_or_null("Text") as Label
		_expect(text_label != null and text_label.visible and text_label.text == "GUILD", "Round Guild button has a visible GUILD label")
		var old_devil_label := guild_button.get_node_or_null("LabelArt") as CanvasItem
		_expect(old_devil_label == null or not old_devil_label.visible, "Old Devil text art is hidden on the round Guild button")

	_expect(devil_shortcut != null, "Devil's Castle side shortcut exists")
	if devil_shortcut != null:
		_expect(str(devil_shortcut.get_meta("action", "")) == "show:devil", "Devil's Castle side shortcut opens Devil's Castle")
		if daily_shortcut != null:
			_expect(devil_shortcut.size == daily_shortcut.size, "Devil's Castle side shortcut matches the Daily Dungeon button size")
			_expect(devil_shortcut.position.y > daily_shortcut.position.y, "Devil's Castle shortcut sits below Daily Dungeon")
			_expect(not devil_shortcut.get_global_rect().intersects(daily_shortcut.get_global_rect()), "Devil's Castle shortcut does not overlap Daily Dungeon")
		var icon := devil_shortcut.get_node_or_null("Icon") as TextureRect
		_expect(icon != null, "Devil's Castle shortcut has an icon")
		if icon != null:
			_expect(str(icon.get_meta("frame_set", "")) == "devil", "Devil's Castle shortcut uses the Devil atlas")
			_expect(str(icon.get_meta("frame_name", "")) == "devil_envelope.png", "Devil's Castle shortcut uses Devil icon art")
		var label_art := devil_shortcut.get_node_or_null("LabelArt") as TextureRect
		_expect(label_art == null or not label_art.visible, "Crushed round-button Devil label art is hidden")
		var text_label := devil_shortcut.get_node_or_null("Text") as Label
		_expect(text_label != null and text_label.visible and text_label.text == "DEVIL CASTLE", "Devil's Castle shortcut has a readable DEVIL CASTLE label")

	if guild_button != null:
		guild_button.emit_signal("pressed")
		await process_frame
		_expect(str(menu.get("_current_screen")) == "guild", "Pressing the round Guild button opens Guild")
		menu.call("_show_screen", "main", false)
		await process_frame

	if devil_shortcut != null:
		devil_shortcut.emit_signal("pressed")
		await process_frame
		_expect(str(menu.get("_current_screen")) == "devil", "Pressing the Devil's Castle shortcut opens Devil's Castle")

	if is_instance_valid(menu):
		menu.queue_free()
	await process_frame
	_finish()


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("[OK] ", message)
	else:
		push_error("[FAIL] %s" % message)
		_failures.append(message)


func _finish() -> void:
	if _failures.is_empty():
		print("MAIN_MENU_GUILD_DEVIL_SHORTCUTS_OK")
		quit(0)
	else:
		for failure: String in _failures:
			printerr("MAIN_MENU_GUILD_DEVIL_SHORTCUTS_FAIL: ", failure)
		quit(1)
