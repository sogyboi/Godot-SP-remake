extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")

var _failures: Array[String] = []
var _stamina_signal_count := 0
var _profile_signal_count := 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta("codex_disable_persistence", true)
	root.add_child(game_state)
	await process_frame
	game_state.stamina_state_changed.connect(_on_stamina_state_changed)
	game_state.player_profile_changed.connect(_on_profile_changed)

	_check_migration(game_state)
	_check_regen_points(game_state)
	_check_spend_and_failed_spend(game_state)
	_check_refill(game_state)

	if _failures.is_empty():
		print("STAMINA_STATE_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("STAMINA_STATE_SMOKE_FAIL")
	quit(1)


func _check_migration(game_state: Node) -> void:
	var migrated: Dictionary = game_state.call("migrate_save_data", {
		"version": 10,
		"player_profile": {
			"username": "StaminaLegacy",
			"level": 12,
			"stamina_state": {
				"schema_version": 1,
				"quest": {"current": 30, "max": 30, "baseline": 30, "last_update_unix": 1},
				"battle": {"current": 5, "max": 5, "baseline": 5, "last_update_unix": 1},
				"hell": {"current": 5, "max": 5, "baseline": 5, "last_update_unix": 1},
			},
		},
		"owned_cards": [],
		"active_party": [],
		"quest_progress": {},
	})
	_expect(int(migrated.get("version", 0)) == int(game_state.SAVE_VERSION), "v10 save migrates to current save version")
	var profile := _as_dictionary(migrated.get("player_profile", {}))
	var stamina_state := _as_dictionary(profile.get("stamina_state", {}))
	var expected_caps: Dictionary = game_state.call("get_stamina_caps_for_level", 12)
	_expect(not stamina_state.is_empty(), "migration creates stamina_state")
	_expect(_resource_current(stamina_state, "quest") == int(expected_caps.get("quest", 0)), "migration corrects quest EN to the level-derived cap")
	_expect(_resource_max(stamina_state, "quest") == int(expected_caps.get("quest", 0)), "migration stores quest EN level-derived max")
	_expect(_resource_current(stamina_state, "battle") == int(expected_caps.get("battle", 0)), "migration corrects Battle Gauge to the level-derived cap")
	_expect(_resource_max(stamina_state, "battle") == int(expected_caps.get("battle", 0)), "migration stores Battle Gauge level-derived max")
	_expect(_resource_current(stamina_state, "hell") == int(expected_caps.get("hell", 0)), "migration keeps Hell Gauge at its table-driven cap")


func _check_regen_points(game_state: Node) -> void:
	var now := int(Time.get_unix_time_from_system())
	_set_stamina_state(game_state, 10, 30, now)
	_expect(_quest_snapshot_current(game_state) == 10, "regen keeps current at 0 seconds")
	_set_stamina_state(game_state, 10, 30, now - 45)
	_expect(_quest_snapshot_current(game_state) == 10, "regen keeps current before 60 seconds")
	_set_stamina_state(game_state, 10, 30, now - 75)
	_expect(_quest_snapshot_current(game_state) == 11, "regen grants one point after 60 seconds")
	_set_stamina_state(game_state, 10, 30, now - 135)
	_expect(_quest_snapshot_current(game_state) == 12, "regen grants two points after 120 seconds")
	_set_stamina_state(game_state, 29, 30, now - 600)
	_expect(_quest_snapshot_current(game_state) == 30, "regen caps at max")


func _check_spend_and_failed_spend(game_state: Node) -> void:
	var now := int(Time.get_unix_time_from_system())
	_set_stamina_state(game_state, 10, 30, now)
	_stamina_signal_count = 0
	_profile_signal_count = 0
	var spend: Dictionary = game_state.call("spend_stamina", "quest", 4, {"source": "smoke"})
	_expect(bool(spend.get("ok", false)), "successful spend returns ok")
	_expect(_quest_snapshot_current(game_state) == 6, "successful spend updates quest EN")
	_expect(_stamina_signal_count >= 1, "successful spend emits stamina_state_changed")
	_expect(_profile_signal_count >= 1, "successful spend emits player_profile_changed")
	var before := _quest_snapshot_current(game_state)
	var failed: Dictionary = game_state.call("spend_stamina", "quest", 99, {"source": "smoke"})
	_expect(not bool(failed.get("ok", false)), "failed spend returns not ok")
	_expect(_quest_snapshot_current(game_state) == before, "failed spend does not mutate quest EN")


func _check_refill(game_state: Node) -> void:
	var now := int(Time.get_unix_time_from_system())
	_set_stamina_state(game_state, 5, 30, now)
	var profile: Dictionary = game_state.get("player_profile")
	profile["wine"] = 1
	game_state.set("player_profile", profile)
	var refill: Dictionary = game_state.call("refill_stamina", "quest", "wine")
	_expect(bool(refill.get("ok", false)), "wine refill returns ok")
	_expect(_quest_snapshot_current(game_state) == 30, "wine refill fills quest EN")
	_expect(int(game_state.get("player_profile").get("wine", 0)) == 0, "wine refill consumes one wine")


func _set_stamina_state(game_state: Node, quest_current: int, quest_max: int, last_update_unix: int) -> void:
	var profile: Dictionary = game_state.get("player_profile")
	profile["stamina_state"] = {
		"schema_version": 1,
		"quest": {"current": quest_current, "max": quest_max, "baseline": quest_current, "last_update_unix": last_update_unix},
		"battle": {"current": 5, "max": 5, "baseline": 5, "last_update_unix": last_update_unix},
		"hell": {"current": 5, "max": 5, "baseline": 5, "last_update_unix": last_update_unix},
	}
	game_state.set("player_profile", profile)


func _quest_snapshot_current(game_state: Node) -> int:
	var snapshot: Dictionary = game_state.call("get_stamina_snapshot")
	return int(_as_dictionary(snapshot.get("quest", {})).get("current", 0))


func _resource_current(stamina_state: Dictionary, resource_id: String) -> int:
	return int(_as_dictionary(stamina_state.get(resource_id, {})).get("current", 0))


func _resource_max(stamina_state: Dictionary, resource_id: String) -> int:
	return int(_as_dictionary(stamina_state.get(resource_id, {})).get("max", 0))


func _as_dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


func _on_stamina_state_changed() -> void:
	_stamina_signal_count += 1


func _on_profile_changed() -> void:
	_profile_signal_count += 1


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
