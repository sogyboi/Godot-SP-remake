extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")

var _failures: Array[String] = []
var _stamina_signal_count := 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta("codex_disable_persistence", true)
	root.add_child(game_state)
	await process_frame
	game_state.stamina_state_changed.connect(_on_stamina_state_changed)

	_check_level_one_caps(game_state)
	_check_levelup_restores_to_new_cap(game_state)
	_check_regen_after_levelup_caps(game_state)
	_check_migration_corrects_stored_caps(game_state)
	_check_debug_set_level_recalculates_caps(game_state)

	if _failures.is_empty():
		print("STAMINA_LEVEL_CAPS_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("STAMINA_LEVEL_CAPS_SMOKE_FAIL")
	quit(1)


func _check_level_one_caps(game_state: Node) -> void:
	_seed_profile(game_state, 1, 0, 120, _stamina_state(game_state, 1, 30, 5, 5, int(Time.get_unix_time_from_system())))
	var snapshot: Dictionary = game_state.call("get_stamina_snapshot")
	_expect(_resource_max(snapshot, "quest") == 30, "level 1 quest EN cap is 30")
	_expect(_resource_max(snapshot, "battle") == 5, "level 1 Battle Gauge cap is 5")
	_expect(_resource_max(snapshot, "hell") == 5, "level 1 Hell Gauge cap is 5")


func _check_levelup_restores_to_new_cap(game_state: Node) -> void:
	var now := int(Time.get_unix_time_from_system())
	_seed_profile(game_state, 1, 119, 120, _stamina_state(game_state, 1, 20, 3, 4, now))
	_stamina_signal_count = 0
	game_state.call("apply_battle_rewards", 1, 0, {}, {"source": "stamina_cap_smoke"})
	var profile: Dictionary = game_state.get("player_profile")
	_expect(int(profile.get("level", 0)) == 2, "EXP level-up raised account level to 2")
	var stamina_state := _as_dictionary(profile.get("stamina_state", {}))
	_expect(_resource_max(stamina_state, "quest") == 31, "level-up raised quest EN max to 31")
	_expect(_resource_current(stamina_state, "quest") == 31, "level-up restored quest EN to the new max")
	_expect(_resource_baseline(stamina_state, "quest") == 31, "level-up restored quest baseline to the new max")
	_expect(_stamina_signal_count >= 1, "level-up stamina cap change emitted stamina_state_changed")
	var notice := _as_dictionary(profile.get("pending_account_levelup_notice", {}))
	var gains := _as_dictionary(notice.get("stamina_cap_gains", {}))
	_expect(int(gains.get("quest", 0)) == 1, "level-up notice includes quest EN cap gain")
	_expect(bool(notice.get("stamina_restore_to_new_caps", false)), "level-up notice records stamina full restore policy")


func _check_regen_after_levelup_caps(game_state: Node) -> void:
	var now := int(Time.get_unix_time_from_system())
	_seed_profile(game_state, 2, 0, 160, _stamina_state(game_state, 2, 20, 5, 5, now - 60))
	var snapshot: Dictionary = game_state.call("get_stamina_snapshot")
	_expect(_resource_max(snapshot, "quest") == 31, "regen snapshot uses level 2 quest EN max")
	_expect(_resource_current(snapshot, "quest") == 21, "regen still grants one point per minute after cap growth")


func _check_migration_corrects_stored_caps(game_state: Node) -> void:
	var migrated: Dictionary = game_state.call("migrate_save_data", {
		"version": 10,
		"player_profile": {
			"username": "Legacy Level 12",
			"level": 12,
			"stamina_state": {
				"schema_version": 1,
				"quest": {"current": 30, "max": 30, "baseline": 30, "last_update_unix": 1},
				"battle": {"current": 5, "max": 5, "baseline": 5, "last_update_unix": 1},
				"hell": {"current": 5, "max": 5, "baseline": 5, "last_update_unix": 1},
			},
		},
	})
	var profile := _as_dictionary(migrated.get("player_profile", {}))
	var stamina_state := _as_dictionary(profile.get("stamina_state", {}))
	_expect(int(migrated.get("version", 0)) == int(game_state.SAVE_VERSION), "legacy save migrates to current save version")
	_expect(_resource_max(stamina_state, "quest") == 41, "save migration derives level 12 quest EN cap")
	_expect(_resource_current(stamina_state, "quest") == 41, "save migration fills missed quest EN cap delta")
	_expect(_resource_max(stamina_state, "battle") == 6, "save migration derives level 12 Battle Gauge cap")
	_expect(_resource_max(stamina_state, "hell") == 5, "save migration keeps Hell Gauge flat")


func _check_debug_set_level_recalculates_caps(game_state: Node) -> void:
	_seed_profile(game_state, 1, 0, 120, _stamina_state(game_state, 1, 30, 5, 5, int(Time.get_unix_time_from_system())))
	var profile: Dictionary = game_state.get("player_profile")
	profile["debug_tools_enabled"] = true
	game_state.set("player_profile", profile)
	var result: Dictionary = game_state.call("debug_set_account_level", 12)
	_expect(bool(result.get("ok", false)), "debug_set_account_level succeeds")
	var snapshot: Dictionary = game_state.call("get_stamina_snapshot")
	_expect(_resource_max(snapshot, "quest") == 41, "debug set level recalculates quest EN cap")
	_expect(_resource_current(snapshot, "quest") == 41, "debug set level applies quest EN cap delta")
	_expect(_resource_max(snapshot, "battle") == 6, "debug set level recalculates Battle Gauge cap")
	_expect(_resource_max(snapshot, "hell") == 5, "debug set level keeps Hell Gauge table cap")


func _seed_profile(game_state: Node, level: int, exp: int, exp_to_next: int, stamina_state: Dictionary) -> void:
	var profile: Dictionary = game_state.call("_sanitize_player_profile", {})
	profile["username"] = "Stamina Cap Tester"
	profile["profile_setup_complete"] = true
	profile["level"] = level
	profile["exp"] = exp
	profile["exp_to_next"] = exp_to_next
	profile["account_levelup_seen_level"] = level
	profile["pending_account_levelup_notice"] = {}
	profile["stamina_state"] = stamina_state
	game_state.set("player_profile", profile)


func _stamina_state(game_state: Node, level: int, quest_current: int, battle_current: int, hell_current: int, last_update_unix: int) -> Dictionary:
	var caps: Dictionary = game_state.call("get_stamina_caps_for_level", level)
	return {
		"schema_version": 2,
		"quest": _resource_state(quest_current, int(caps.get("quest", 30)), last_update_unix),
		"battle": _resource_state(battle_current, int(caps.get("battle", 5)), last_update_unix),
		"hell": _resource_state(hell_current, int(caps.get("hell", 5)), last_update_unix),
	}


func _resource_state(current: int, max_value: int, last_update_unix: int) -> Dictionary:
	var clamped := clampi(current, 0, max_value)
	return {
		"current": clamped,
		"max": max_value,
		"baseline": clamped,
		"last_update_unix": last_update_unix,
	}


func _resource_current(state: Dictionary, resource_id: String) -> int:
	return int(_as_dictionary(state.get(resource_id, {})).get("current", 0))


func _resource_baseline(state: Dictionary, resource_id: String) -> int:
	return int(_as_dictionary(state.get(resource_id, {})).get("baseline", 0))


func _resource_max(state: Dictionary, resource_id: String) -> int:
	return int(_as_dictionary(state.get(resource_id, {})).get("max", 0))


func _as_dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


func _on_stamina_state_changed() -> void:
	_stamina_signal_count += 1


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
