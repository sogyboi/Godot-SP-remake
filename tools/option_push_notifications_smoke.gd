extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene := MainMenuScene.instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var layout := scene.get_node_or_null("Canvas/ContentLayer/Screens/OptionMenu/RecoveredLayout") as Control
	if layout == null and scene.has_method("_ensure_option_menu_layout"):
		scene.call("_ensure_option_menu_layout")
		await process_frame
		await process_frame

	layout = scene.get_node_or_null("Canvas/ContentLayer/Screens/OptionMenu/RecoveredLayout") as Control
	if layout == null:
		_fail("Option recovered layout is missing.")
		return

	var status_card := layout.get_node_or_null("Scroll/Content/PushPanel/StatusCard") as Control
	if status_card == null:
		_fail("Push status card is missing.")
		return
	var permission_value := status_card.get_node_or_null("PermissionValue") as Label
	if permission_value == null or permission_value.text.strip_edges() == "":
		_fail("Push permission status text is missing.")
		return
	var platform_label := status_card.get_node_or_null("PlatformLabel") as Label
	if platform_label == null or not platform_label.text.to_upper().contains("ANDROID"):
		_fail("Desktop push banner did not explain Android-only support.")
		return

	for row_id in ["apk_update_available", "guild_explorer_return", "shop_free_gems_reset", "free_summon_reset", "battle_mode_daily_reward_reset"]:
		var row := layout.get_node_or_null("Scroll/Content/PushPanel/PushRow_%s" % row_id) as Control
		if row == null:
			_fail("Push row %s is missing." % row_id)
			return
		var status_label := row.get_node_or_null("Status") as Label
		if status_label == null or status_label.text.strip_edges() == "":
			_fail("Push row %s has no status text." % row_id)
			return

	if layout.get_node_or_null("Scroll/Content/PushPanel/PushRow1/EmblemToggle") != null:
		_fail("Legacy Emblem push row is still present.")
		return
	if layout.get_node_or_null("Scroll/Content/PushPanel/PushRow3/TradeToggle") != null:
		_fail("Legacy Trade push row is still present.")
		return

	root.remove_child(scene)
	scene.queue_free()
	await process_frame
	await process_frame

	print("OPTION_PUSH_NOTIFICATIONS_SMOKE_OK")
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
