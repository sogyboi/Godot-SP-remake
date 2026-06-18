extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")
const TEST_DISABLE_SAVE_META := "codex_disable_persistence"
const TEST_ONLINE_SOCIAL_MOCK_META := "codex_mock_online_social"

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta(TEST_DISABLE_SAVE_META, true)
	state.set_meta(TEST_ONLINE_SOCIAL_MOCK_META, true)
	root.add_child(state)
	_reset_to_starter_state(state)
	if state.has_method("complete_profile_setup"):
		state.call("complete_profile_setup", "Damage Commit", "res://ref/sprites/qb_t_288.png")
	if state.has_method("auto_fill_party"):
		state.call("auto_fill_party")
	await process_frame

	_check_fixture_battle_targets(state)
	_check_zero_damage_refund(state)
	_check_damage_defeat_commits_participation(state)
	_check_bossraid_solo_start(state)

	if is_instance_valid(state):
		state.queue_free()
	await process_frame

	if _failures.is_empty():
		print("WORLDBOSS_RAID_DAMAGE_COMMIT_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
		print("WORLDBOSS_RAID_DAMAGE_COMMIT_FAIL:%s" % failure)
	quit(1)


func _check_fixture_battle_targets(state: Node) -> void:
	var expected := {
		"worldboss": {"hp": 19000, "damage": 6000},
		"raid": {"hp": 4700, "damage": 2100},
		"bossraid": {"hp": 4300, "damage": 2100},
	}
	for mode_id in expected.keys():
		var config: Dictionary = state.call("build_worldboss_raid_battle_config", str(mode_id), "preview_%s" % str(mode_id), "FR-1003" if str(mode_id) == "bossraid" else "")
		var stages: Array = config.get("stages", []) if config.get("stages", []) is Array else []
		var boss: Dictionary = _as_dictionary(_as_array(stages[0] if not stages.is_empty() else [])[0] if not stages.is_empty() and _as_array(stages[0]).size() > 0 else {})
		var target: Dictionary = _as_dictionary(expected.get(mode_id, {}))
		_expect(int(boss.get("max_health", 0)) == int(target.get("hp", 0)), "%s battle HP matches tuned target" % mode_id)
		_expect(int(boss.get("damage", 0)) == int(target.get("damage", 0)), "%s battle damage matches tuned target" % mode_id)


func _check_zero_damage_refund(state: Node) -> void:
	var before_snapshot: Dictionary = state.call("get_worldboss_raid_snapshot")
	var before_hell := int(before_snapshot.get("hell_gauge", 0))
	var before_attempts := int(state.call("get_worldboss_snapshot").get("attempts_remaining", 0))
	var start: Dictionary = state.call("start_worldboss_attack")
	_expect(bool(start.get("ok", false)), "WorldBoss starts before zero-damage refund check")
	var battle_config: Dictionary = _as_dictionary(start.get("battle_config", start))
	var after_start: Dictionary = state.call("get_worldboss_snapshot")
	_expect(int(after_start.get("attempts_remaining", 0)) == maxi(before_attempts - 1, 0), "WorldBoss start reserves one attempt")
	_expect(int(state.call("get_worldboss_raid_snapshot").get("hell_gauge", 0)) == before_hell - 1, "WorldBoss start reserves Hell Gauge")
	var meta: Dictionary = _as_dictionary(battle_config.get("worldboss_raid", {}))
	var result: Dictionary = state.call("commit_worldboss_result", battle_config, {
		"attempt_id": str(meta.get("attempt_id", "")),
		"victory": false,
		"result_reason": "defeat",
		"total_damage": 0,
	})
	var after_refund_snapshot: Dictionary = state.call("get_worldboss_raid_snapshot")
	_expect(not bool(result.get("committed", false)), "Zero-damage WorldBoss result does not commit participation")
	_expect(str(result.get("status", "")) == "zero_damage_refunded", "Zero-damage WorldBoss result reports refund status")
	_expect(int(state.call("get_worldboss_snapshot").get("attempts_remaining", 0)) == before_attempts, "Zero-damage WorldBoss restores attempt")
	_expect(int(after_refund_snapshot.get("hell_gauge", 0)) == before_hell, "Zero-damage WorldBoss restores Hell Gauge")
	_expect(not bool(state.call("get_worldboss_snapshot").get("reward_ready", false)), "Zero-damage WorldBoss does not ready reward")


func _check_damage_defeat_commits_participation(state: Node) -> void:
	var before_attempts := int(state.call("get_raid_snapshot").get("attempts_remaining", 0))
	var start: Dictionary = state.call("start_raid_attack")
	_expect(bool(start.get("ok", false)), "Raid starts before damage defeat check")
	var battle_config: Dictionary = _as_dictionary(start.get("battle_config", start))
	var meta: Dictionary = _as_dictionary(battle_config.get("worldboss_raid", {}))
	var result: Dictionary = state.call("commit_raid_result", battle_config, {
		"attempt_id": str(meta.get("attempt_id", "")),
		"victory": false,
		"result_reason": "defeat",
		"total_damage": 321,
		"raid_key": str(meta.get("raid_key", "")),
	})
	var raid_snapshot: Dictionary = state.call("get_raid_snapshot")
	_expect(bool(result.get("committed", false)), "Raid defeat with real damage commits participation")
	_expect(int(raid_snapshot.get("attempts_remaining", 0)) == maxi(before_attempts - 1, 0), "Raid damage defeat spends the reserved attempt")
	_expect(bool(raid_snapshot.get("reward_ready", false)), "Raid damage defeat readies participation reward")
	_expect(int(raid_snapshot.get("damage", 0)) >= 321, "Raid damage defeat contributes boss damage")


func _check_bossraid_solo_start(state: Node) -> void:
	var before := int(state.call("get_bossraid_snapshot").get("attempts_remaining", 0))
	var start: Dictionary = state.call("start_bossraid_attack", "FR-MISSING")
	var battle_config: Dictionary = _as_dictionary(start.get("battle_config", start))
	var meta: Dictionary = _as_dictionary(battle_config.get("worldboss_raid", {}))
	_expect(bool(start.get("ok", false)), "BossRaid starts even without a valid helper")
	_expect(str(meta.get("friend_code", "")) == "SOLO", "BossRaid no-helper start is explicit solo mode")
	_expect(int(state.call("get_bossraid_snapshot").get("attempts_remaining", 0)) == maxi(before - 1, 0), "BossRaid solo start spends attempt")


func _as_dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


func _as_array(value: Variant) -> Array:
	return value if value is Array else []


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	if not _failures.has(message):
		_failures.append(message)


func _reset_to_starter_state(state: Node) -> void:
	if not state.has_method("_load_starter_state") or not state.has_method("_apply_state_data"):
		return
	var starter: Variant = state.call("_load_starter_state")
	if starter is Dictionary:
		state.call("_apply_state_data", starter)
