extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")
const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const TEST_DISABLE_SAVE_META := "codex_disable_persistence"

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await _dispose_existing_game_state()
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta(TEST_DISABLE_SAVE_META, true)
	root.add_child(state)
	await _settle_frames(3)
	state.set("_online_social_auth", {})
	if state.has_method("_default_online_social_cache"):
		state.set("_online_social_cache", state.call("_default_online_social_cache"))
	state.call("reset_session_from_seed")
	await _settle_frames(3)

	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(8)
	if menu.has_method("_maybe_show_profile_setup_overlay"):
		menu.call("_maybe_show_profile_setup_overlay")
	await _settle_frames(4)

	var overlay := menu.get_node_or_null("Canvas/OverlayLayer/ProfileSetupOverlay") as Control
	var grid := menu.get_node_or_null("Canvas/OverlayLayer/ProfileSetupOverlay/Panel/AvatarOptions/AvatarGrid") as GridContainer
	_expect(overlay != null and overlay.visible, "Profile setup overlay is visible.")
	_expect(grid != null and grid.get_child_count() >= 2, "Profile setup exposes at least two owned-card avatar options.")
	if overlay == null or grid == null or grid.get_child_count() < 2:
		_finish(state, menu)
		return

	var second_option := grid.get_child(1)
	var target_owned_id := _safe_int(second_option.get_meta("profile_avatar_owned_id", -1), -1)
	var target_catalog_id := _safe_int(second_option.get_meta("profile_avatar_catalog_id", 0), 0)
	_expect(target_owned_id > 0 and target_catalog_id > 0, "Second avatar option stores owned/catalog ids.")

	overlay.call("debug_set_name", "CodexHero")
	overlay.call("debug_select_option_by_index", 1)
	await _settle_frames(3)
	_expect(_safe_int(overlay.call("debug_selected_owned_id"), -1) == target_owned_id, "Overlay selected the second avatar option.")
	overlay.call("debug_press_begin")
	await _settle_frames(45)

	var profile: Dictionary = state.call("get_player_profile_snapshot")
	_expect(bool(profile.get("profile_setup_complete", false)), "Profile setup marked complete.")
	_expect(str(profile.get("username", "")) == "CodexHero", "Profile setup stored the typed name.")
	_expect(_safe_int(profile.get("profile_avatar_owned_id", -1), -1) == target_owned_id, "Profile setup stored selected owned avatar id.")
	_expect(_safe_int(profile.get("profile_avatar_catalog_id", 0), 0) == target_catalog_id, "Profile setup stored selected catalog avatar id.")
	_expect(not overlay.visible, "Profile setup overlay hid after confirmation.")

	var save_snapshot: Dictionary = state.call("get_save_state_snapshot")
	var save_profile := _as_dictionary(save_snapshot.get("player_profile", {}))
	_expect(str(save_profile.get("username", "")) == "CodexHero", "Save snapshot preserves typed profile name.")
	_expect(_safe_int(save_profile.get("profile_avatar_owned_id", -1), -1) == target_owned_id, "Save snapshot preserves owned avatar id.")
	_expect(_safe_int(save_profile.get("profile_avatar_catalog_id", 0), 0) == target_catalog_id, "Save snapshot preserves catalog avatar id.")

	_finish(state, menu)


func _finish(state: Node, menu: Node) -> void:
	if menu != null and is_instance_valid(menu):
		menu.queue_free()
	if state != null and is_instance_valid(state):
		state.queue_free()
	await _settle_frames(4)
	if _failures.is_empty():
		print("FRESH_PROFILE_SETUP_INTERACTION_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FRESH_PROFILE_SETUP_INTERACTION_SMOKE_FAIL")
	quit(1)


func _dispose_existing_game_state() -> void:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.queue_free()
		await _settle_frames(2)


func _settle_frames(count: int) -> void:
	for _index in range(count):
		await process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition and not _failures.has(message):
		_failures.append(message)


func _as_dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


func _safe_int(value: Variant, fallback: int = 0) -> int:
	if value is int:
		return value
	if value is float:
		return int(value)
	if value is bool:
		return 1 if value else 0
	var text := str(value).strip_edges()
	return text.to_int() if text.is_valid_int() else fallback
