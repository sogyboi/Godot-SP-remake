extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")
const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const TEST_DISABLE_SAVE_META := "codex_disable_persistence"

var _failures: Array[String] = []
var _state: Node
var _created_state := false
var _original_profile: Dictionary = {}
var _had_disable_save_meta := false
var _original_disable_save_meta: Variant = false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_state = _get_or_create_game_state()
	await _settle_frames(2)
	_original_profile = _profile_snapshot()
	_seed_clean_profile()

	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(3)

	menu.call("_refresh_main_shortcut_badges")
	await process_frame
	_expect_badge(menu, false, "", "clean mission board")

	_make_daily_quest_claimable()
	menu.call("_refresh_main_shortcut_badges")
	await process_frame
	_expect_badge(menu, true, "1", "one claimable daily mission")

	_claim_daily_quest_reward()
	menu.call("_refresh_main_shortcut_badges")
	await process_frame
	_expect_badge(menu, false, "", "claimed daily mission reward")

	_make_daily_complete_all_available()
	menu.call("_refresh_main_shortcut_badges")
	await process_frame
	_expect_badge(menu, true, "1", "daily complete-all reward")

	_mark_daily_complete_all_claimed()
	menu.call("_refresh_main_shortcut_badges")
	await process_frame
	_expect_badge(menu, false, "", "claimed complete-all reward")

	root.remove_child(menu)
	menu.queue_free()
	_restore_state()

	if _failures.is_empty():
		print("MISSION_SHORTCUT_BADGE_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	quit(1)


func _get_or_create_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		_had_disable_save_meta = existing.has_meta(TEST_DISABLE_SAVE_META)
		_original_disable_save_meta = existing.get_meta(TEST_DISABLE_SAVE_META, false)
		existing.set_meta(TEST_DISABLE_SAVE_META, true)
		return existing
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta(TEST_DISABLE_SAVE_META, true)
	root.add_child(game_state)
	_created_state = true
	return game_state


func _seed_clean_profile() -> void:
	var profile := {}
	if _state.has_method("_sanitize_player_profile"):
		profile = _state.call("_sanitize_player_profile", {}) as Dictionary
	else:
		profile = _profile_snapshot()
	profile["username"] = "Mission Badge Tester"
	profile["profile_setup_complete"] = true
	profile["profile_picture_path"] = "res://ref/sprites/qb_t_288.png"
	profile["music_enabled"] = false
	profile["sound_enabled"] = false
	profile["level"] = 6
	profile["gems"] = 100
	profile["gold"] = 1000
	_state.set("player_profile", profile)
	if _state.has_method("refresh_time_gated_profile_state"):
		_state.call("refresh_time_gated_profile_state", false, false)


func _make_daily_quest_claimable() -> void:
	_seed_clean_profile()
	if not _state.has_method("register_system_event"):
		_fail("GameState is missing register_system_event.")
		return
	_state.call("register_system_event", "quest_battle_clear", 3, {})


func _claim_daily_quest_reward() -> void:
	if not _state.has_method("claim_daily_mission"):
		_fail("GameState is missing claim_daily_mission.")
		return
	var result := _dict_from(_state.call("claim_daily_mission", "quest_battle"))
	if result.is_empty():
		_fail("Daily quest reward was not claimable in the badge smoke.")


func _make_daily_complete_all_available() -> void:
	_seed_clean_profile()
	if not _state.has_method("get_daily_mission_snapshot"):
		_fail("GameState is missing get_daily_mission_snapshot.")
		return
	var snapshot := _dict_from(_state.call("get_daily_mission_snapshot"))
	var profile := _profile_snapshot()
	var daily_state := _dict_from(profile.get("daily_mission_state", {}))
	var missions := _dict_from(daily_state.get("missions", {}))
	for row_variant in _array_from(snapshot.get("rows", [])):
		var row := _dict_from(row_variant)
		var mission_id := str(row.get("id", ""))
		if mission_id == "":
			continue
		var entry := _dict_from(missions.get(mission_id, {}))
		entry["progress"] = int(row.get("target", 1))
		entry["claimed"] = true
		missions[mission_id] = entry
	daily_state["missions"] = missions
	daily_state["completion_claimed"] = false
	profile["daily_mission_state"] = daily_state
	_state.set("player_profile", profile)


func _mark_daily_complete_all_claimed() -> void:
	var profile := _profile_snapshot()
	var daily_state := _dict_from(profile.get("daily_mission_state", {}))
	daily_state["completion_claimed"] = true
	profile["daily_mission_state"] = daily_state
	_state.set("player_profile", profile)


func _expect_badge(menu: Node, expected_visible: bool, expected_text: String, scope: String) -> void:
	var badge := menu.get_node_or_null("Canvas/HubLayer/MissionShortcut/Badge") as Label
	var badge_bg := menu.get_node_or_null("Canvas/HubLayer/MissionShortcut/BadgeBg") as CanvasItem
	if badge == null or badge_bg == null:
		_fail("Mission shortcut badge nodes are missing.")
		return
	if badge.visible != expected_visible:
		_fail("Mission badge visibility for %s was %s, expected %s." % [scope, str(badge.visible), str(expected_visible)])
	if badge_bg.visible != expected_visible:
		_fail("Mission badge background visibility for %s was %s, expected %s." % [scope, str(badge_bg.visible), str(expected_visible)])
	if expected_visible and badge.text != expected_text:
		_fail("Mission badge text for %s was '%s', expected '%s'." % [scope, badge.text, expected_text])
	if not expected_visible and badge.text.strip_edges() != "":
		_fail("Hidden Mission badge for %s kept stale text '%s'." % [scope, badge.text])


func _profile_snapshot() -> Dictionary:
	if _state != null and _state.has_method("get_player_profile_snapshot"):
		return (_state.call("get_player_profile_snapshot") as Dictionary).duplicate(true)
	if _state != null:
		return (_state.get("player_profile") as Dictionary).duplicate(true)
	return {}


func _restore_state() -> void:
	if _state == null:
		return
	if not _original_profile.is_empty():
		_state.set("player_profile", _original_profile.duplicate(true))
	if _created_state and is_instance_valid(_state):
		root.remove_child(_state)
		_state.queue_free()
	elif is_instance_valid(_state):
		if _had_disable_save_meta:
			_state.set_meta(TEST_DISABLE_SAVE_META, _original_disable_save_meta)
		else:
			_state.remove_meta(TEST_DISABLE_SAVE_META)


func _settle_frames(count: int) -> void:
	for _index in range(count):
		await process_frame


func _dict_from(value: Variant) -> Dictionary:
	return value as Dictionary if value is Dictionary else {}


func _array_from(value: Variant) -> Array:
	return value as Array if value is Array else []


func _fail(message: String) -> void:
	_failures.append(message)
