extends SceneTree

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := root.get_node_or_null("GameState")
	if game_state == null:
		_fail("GameState autoload was not available.")
		_finish()
		return

	game_state.set_meta("codex_disable_persistence", true)
	var clean_profile: Dictionary = game_state.call("_sanitize_player_profile", {})
	game_state.player_profile = clean_profile
	game_state.player_profile["gold"] = 12

	_check_default_state(game_state)
	_check_migration_and_sanitizer(game_state)
	_check_atomic_claim_and_save_snapshot(game_state)

	_finish()


func _check_default_state(game_state: Node) -> void:
	var snapshot: Dictionary = game_state.call("get_monster_discovery_state_snapshot")
	_expect(snapshot.has("seen_ids"), "default state exposes seen_ids")
	_expect(snapshot.has("tutorial_seen"), "default state exposes tutorial_seen")
	_expect(_as_array(snapshot.get("seen_ids", [])).is_empty(), "default seen_ids starts empty")
	_expect(not _safe_bool(snapshot.get("tutorial_seen", true)), "default tutorial_seen starts false")


func _check_migration_and_sanitizer(game_state: Node) -> void:
	var migrated: Dictionary = game_state.call("migrate_save_data", {
		"version": 6,
		"player_profile": {
			"monster_discovery_state": {
				"seen_ids": [7, "7", 8, 0, -3, 10000],
				"tutorial_seen": true,
			},
		},
	})
	_expect(_safe_int(migrated.get("version", 0), 0) == _safe_int(game_state.SAVE_VERSION, 0), "v6 save migrates to current save version")
	var profile := _as_dictionary(migrated.get("player_profile", {}))
	var discovery := _as_dictionary(profile.get("monster_discovery_state", {}))
	var seen_ids := _as_array(discovery.get("seen_ids", []))
	_expect(seen_ids == [7, 8], "migration keeps unique eligible monster ids only")
	_expect(_safe_bool(discovery.get("tutorial_seen", false)), "migration preserves tutorial_seen")


func _check_atomic_claim_and_save_snapshot(game_state: Node) -> void:
	var first_claim: Dictionary = game_state.call("claim_monster_discovery", 321, 1000)
	_expect(_safe_bool(first_claim.get("claimed", false)), "first claim succeeds")
	_expect(_safe_int(first_claim.get("gold_reward", 0), 0) == 1000, "first claim reports 1000 gold")
	_expect(_safe_int(game_state.player_profile.get("gold", 0), 0) == 1012, "first claim adds 1000 gold")
	_expect(_safe_bool(game_state.call("is_monster_discovered", 321)), "first claim marks monster discovered")

	var duplicate_claim: Dictionary = game_state.call("claim_monster_discovery", 321, 1000)
	_expect(not _safe_bool(duplicate_claim.get("claimed", true)), "duplicate claim is not claimed")
	_expect(_safe_bool(duplicate_claim.get("already_seen", false)), "duplicate claim reports already_seen")
	_expect(_safe_int(game_state.player_profile.get("gold", 0), 0) == 1012, "duplicate claim does not add gold")

	var pending: Array = game_state.call("pending_monster_discoveries", [321, 322, 322, 0, -2, 10000])
	_expect(pending == [322], "pending helper returns unique unseen eligible ids")

	var save_snapshot: Dictionary = game_state.call("get_save_state_snapshot")
	var profile := _as_dictionary(save_snapshot.get("player_profile", {}))
	var discovery := _as_dictionary(profile.get("monster_discovery_state", {}))
	_expect(_as_array(discovery.get("seen_ids", [])).has(321), "save snapshot preserves claimed seen id")


func _finish() -> void:
	if _failures.is_empty():
		print("MONSTER_DISCOVERY_STATE_SMOKE_OK")
		quit(0)
		return
	for failure: String in _failures:
		push_error(failure)
	print("MONSTER_DISCOVERY_STATE_SMOKE_FAIL")
	quit(1)


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("[OK] ", message)
	else:
		_fail(message)


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)


func _as_dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


func _as_array(value: Variant) -> Array:
	return value if value is Array else []


func _safe_int(value: Variant, fallback := 0) -> int:
	if value is int:
		return value
	if value is float:
		return int(value)
	if value is bool:
		return 1 if value else 0
	var text := str(value)
	return text.to_int() if text.is_valid_int() else fallback


func _safe_bool(value: Variant) -> bool:
	if value is bool:
		return value
	if value is int or value is float:
		return value != 0
	var lowered := str(value).strip_edges().to_lower()
	return not (lowered == "" or lowered == "0" or lowered == "false" or lowered == "no")
