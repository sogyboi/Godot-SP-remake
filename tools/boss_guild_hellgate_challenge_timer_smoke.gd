extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")

const TEST_DISABLE_SAVE_META := "codex_disable_persistence"
const WORLD_BOSS_MODES := ["worldboss", "raid", "bossraid"]

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := _get_or_create_game_state()
	_prepare_profile(game_state)

	_check_hellgate_contract(game_state)
	_check_guild_war_contract(game_state)
	_check_worldboss_raid_contract(game_state)

	if is_instance_valid(game_state):
		game_state.queue_free()
	await process_frame

	if _failures.is_empty():
		print("BOSS_GUILD_HELLGATE_CHALLENGE_TIMER_SMOKE_OK")
		quit(0)
		return
	for failure: String in _failures:
		push_error("FAIL: %s" % failure)
	print("BOSS_GUILD_HELLGATE_CHALLENGE_TIMER_SMOKE_FAIL")
	quit(1)


func _get_or_create_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.set_meta(TEST_DISABLE_SAVE_META, true)
		return existing
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta(TEST_DISABLE_SAVE_META, true)
	root.add_child(game_state)
	return game_state


func _prepare_profile(game_state: Node) -> void:
	if game_state.has_method("complete_profile_setup"):
		game_state.call("complete_profile_setup", "Player", "res://ref/sprites/qb_t_288.png")
	if game_state.has_method("auto_fill_hellgate_party"):
		game_state.call("auto_fill_hellgate_party")
	if game_state.has_method("auto_fill_guild_party"):
		game_state.call("auto_fill_guild_party")
	if game_state.has_method("set_bossraid_selected_friend"):
		game_state.call("set_bossraid_selected_friend", "FR-1003")


func _check_hellgate_contract(game_state: Node) -> void:
	var snapshot: Dictionary = game_state.get_hellgate_state() if game_state.has_method("get_hellgate_state") else {}
	var gates: Array = snapshot.get("gates", []) if snapshot.get("gates", []) is Array else []
	_expect(gates.size() >= 4, "Hellgate exposes four challenge gates")
	var daily_seconds := _safe_int(snapshot.get("seconds_until_daily_reset", 0), 0)
	_expect(daily_seconds > 0 and daily_seconds <= 86400, "Hellgate state has a live daily reset countdown")
	var last_score := -1
	for gate_index in range(mini(gates.size(), 4)):
		var gate := _as_dictionary(gates[gate_index])
		var gate_timer := _safe_int(gate.get("remaining_time_seconds", 0), 0)
		_expect(_within(gate_timer, daily_seconds, 2), "Hellgate gate %d uses the live daily reset timer" % gate_index)
		_expect(str(gate.get("timer_source", "")) == "local_daily_reset", "Hellgate gate %d declares local daily timer source" % gate_index)
		_expect(_safe_int(gate.get("recommended_force", 0), 0) > 0, "Hellgate gate %d exposes recommended force" % gate_index)
		var challenge_score := _safe_int(gate.get("challenge_score", 0), 0)
		_expect(challenge_score > last_score, "Hellgate challenge score rises by gate")
		last_score = challenge_score
		var battle_enemies: Array = gate.get("battle_enemies", []) if gate.get("battle_enemies", []) is Array else []
		_expect(not battle_enemies.is_empty(), "Hellgate gate %d has battle enemies" % gate_index)
		if game_state.has_method("set_hellgate_selected_gate"):
			game_state.call("set_hellgate_selected_gate", gate_index)
		var config: Dictionary = game_state.build_hellgate_battle_config() if game_state.has_method("build_hellgate_battle_config") else {}
		var entry_cost := _as_dictionary(config.get("entry_cost", {}))
		_expect(str(entry_cost.get("resource_id", "")) == "hell", "Hellgate battle %d spends Hell Gauge" % gate_index)
		var meta := _as_dictionary(config.get("hellgate", {}))
		_expect(_safe_int(meta.get("recommended_force", 0), 0) == _safe_int(gate.get("recommended_force", 0), 0), "Hellgate battle %d carries recommended force metadata" % gate_index)
		var stages: Array = config.get("stages", []) if config.get("stages", []) is Array else []
		_expect(not stages.is_empty(), "Hellgate battle %d creates stages" % gate_index)
		if not battle_enemies.is_empty() and not stages.is_empty():
			var last_stage: Array = stages[stages.size() - 1] if stages[stages.size() - 1] is Array else []
			var boss := _as_dictionary(last_stage[0] if not last_stage.is_empty() else {})
			var source_boss := _as_dictionary(battle_enemies[battle_enemies.size() - 1])
			_expect(_safe_int(boss.get("max_health", 0), 0) == _safe_int(source_boss.get("max_health", 0), 0), "Hellgate battle %d keeps selected boss HP" % gate_index)


func _check_guild_war_contract(game_state: Node) -> void:
	var snapshot: Dictionary = game_state.get_guild_state() if game_state.has_method("get_guild_state") else {}
	var war := _as_dictionary(snapshot.get("war", snapshot.get("war_snapshot", {})))
	var seconds_until_reset := _safe_int(war.get("seconds_until_reset", 0), 0)
	_expect(seconds_until_reset > 0 and seconds_until_reset <= 7 * 86400, "Guild War has a live weekly reset countdown")
	var stone_state := _as_dictionary(war.get("stone_state", {}))
	_expect(_safe_int(stone_state.get("effective_max", 0), 0) >= _safe_int(stone_state.get("current", 0), 0), "Guild War stone capacity contains current stones")
	var boss_state := _as_dictionary(war.get("boss_state", {}))
	_expect(_safe_int(boss_state.get("max_health", 0), 0) >= _safe_int(boss_state.get("remaining_health", 0), 0), "Guild War boss HP is bounded by max HP")
	var config: Dictionary = game_state.build_guild_battle_config() if game_state.has_method("build_guild_battle_config") else {}
	var guild_meta := _as_dictionary(config.get("guild_war", {}))
	_expect(_safe_int(guild_meta.get("boss_start_health", 0), 0) == _safe_int(boss_state.get("remaining_health", 0), 0), "Guild battle uses the current weekly boss health")
	var stages: Array = config.get("stages", []) if config.get("stages", []) is Array else []
	_expect(stages.size() >= 2, "Guild battle keeps scout and guild-monster stages")


func _check_worldboss_raid_contract(game_state: Node) -> void:
	var snapshot: Dictionary = game_state.get_worldboss_raid_snapshot() if game_state.has_method("get_worldboss_raid_snapshot") else {}
	var modes: Array = snapshot.get("modes", []) if snapshot.get("modes", []) is Array else []
	_expect(modes.size() >= 3, "WorldBoss/Raid snapshot exposes all three modes")
	for mode_id in WORLD_BOSS_MODES:
		var row := _mode_row(modes, str(mode_id))
		_expect(not row.is_empty(), "%s row exists" % str(mode_id))
		if row.is_empty():
			continue
		_expect(str(row.get("server_truth", "")) == "fixture", "%s keeps fixture truth boundary" % str(mode_id))
		_expect(str(row.get("truth_boundary", "")).strip_edges() != "", "%s carries truth-boundary note internally" % str(mode_id))
		var reset := _as_dictionary(row.get("reset", {}))
		var reset_hour := _safe_int(reset.get("local_reset_hour", row.get("attempt_reset_hour", -1)), -1)
		var attempts_per_reset := _safe_int(reset.get("attempts_per_reset", row.get("attempts_per_reset", 0)), 0)
		_expect(_safe_int(row.get("attempt_reset_hour", -1), -1) == reset_hour, "%s reset hour comes from catalog reset policy" % str(mode_id))
		_expect(_safe_int(row.get("max_attempts", 0), 0) == attempts_per_reset, "%s max attempts comes from catalog reset policy" % str(mode_id))
		var seconds_until_attempt_reset := _safe_int(row.get("seconds_until_attempt_reset", 0), 0)
		_expect(seconds_until_attempt_reset > 0 and seconds_until_attempt_reset <= 86400, "%s has a live daily attempt reset" % str(mode_id))
		_expect(_safe_int(row.get("time_left_seconds", 0), 0) == seconds_until_attempt_reset, "%s display window follows the live attempt reset" % str(mode_id))
		var config: Dictionary = game_state.build_worldboss_raid_battle_config(str(mode_id), "smoke_%s" % str(mode_id), "FR-1003" if str(mode_id) == "bossraid" else "") if game_state.has_method("build_worldboss_raid_battle_config") else {}
		var meta := _as_dictionary(config.get("worldboss_raid", {}))
		_expect(str(meta.get("mode", "")) == str(mode_id), "%s battle config carries mode metadata" % str(mode_id))
		_expect(str(meta.get("timer_source", "")) == "local_attempt_reset", "%s battle config carries timer source" % str(mode_id))
		_expect(_safe_int(meta.get("seconds_until_attempt_reset", 0), 0) > 0, "%s battle config carries attempt reset countdown" % str(mode_id))
		var stages: Array = config.get("stages", []) if config.get("stages", []) is Array else []
		_expect(not stages.is_empty(), "%s battle config has a boss stage" % str(mode_id))
		if not stages.is_empty():
			var first_stage: Array = stages[0] if stages[0] is Array else []
			var boss := _as_dictionary(first_stage[0] if not first_stage.is_empty() else {})
			_expect(_safe_int(boss.get("max_health", 0), 0) == _safe_int(row.get("battle_hp", 0), 0), "%s battle boss HP matches the snapshot challenge" % str(mode_id))


func _mode_row(modes: Array, mode_id: String) -> Dictionary:
	for row_variant: Variant in modes:
		var row := _as_dictionary(row_variant)
		if str(row.get("mode", "")) == mode_id:
			return row
	return {}


func _as_dictionary(value: Variant) -> Dictionary:
	return value.duplicate(true) if value is Dictionary else {}


func _safe_int(value: Variant, fallback: int = 0) -> int:
	match typeof(value):
		TYPE_INT:
			return int(value)
		TYPE_FLOAT:
			return int(round(value))
		TYPE_STRING:
			var text := str(value).strip_edges()
			return text.to_int() if text.is_valid_int() else fallback
		TYPE_BOOL:
			return 1 if bool(value) else 0
		_:
			return fallback


func _within(value: int, expected: int, tolerance: int) -> bool:
	return abs(value - expected) <= tolerance


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	if _failures.has(message):
		return
	_failures.append(message)
