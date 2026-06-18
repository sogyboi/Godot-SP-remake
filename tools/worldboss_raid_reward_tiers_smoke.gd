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
		state.call("complete_profile_setup", "Reward Tier Smoke", "res://ref/sprites/qb_t_288.png")
	if state.has_method("auto_fill_party"):
		state.call("auto_fill_party")
	await process_frame

	_check_worldboss_rank_one_tier(state)
	_check_raid_rank_two_three_tier(state)
	_check_bossraid_defeated_tier(state)

	if is_instance_valid(state):
		state.queue_free()
	await process_frame

	if _failures.is_empty():
		print("WORLDBOSS_RAID_REWARD_TIERS_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("WORLDBOSS_RAID_REWARD_TIERS_SMOKE_FAIL")
	quit(1)


func _check_worldboss_rank_one_tier(state: Node) -> void:
	var before_gems := int(state.player_profile.get("gems", 0))
	var start: Dictionary = state.call("start_worldboss_attack")
	var config := _config_from_start(start, state)
	var meta: Dictionary = _as_dictionary(config.get("worldboss_raid", {}))
	var commit: Dictionary = state.call("commit_worldboss_result", config, {
		"attempt_id": str(meta.get("attempt_id", "")),
		"victory": true,
		"total_damage": 250000,
		"rank_after": 1,
	})
	var claim: Dictionary = state.call("claim_worldboss_reward", str(commit.get("participation_key", "")))
	_expect(str(_as_dictionary(claim.get("reward_tier", {})).get("id", "")) == "wb_rank_1", "WorldBoss rank 1 should claim wb_rank_1 tier.")
	_expect(int(state.player_profile.get("gems", 0)) >= before_gems + 300, "WorldBoss rank 1 tier should grant at least 300 gems.")
	var duplicate: Dictionary = state.call("claim_worldboss_reward", str(commit.get("participation_key", "")))
	_expect(bool(duplicate.get("duplicate", false)) and bool(duplicate.get("already_claimed", false)), "WorldBoss duplicate tier claim should be blocked.")


func _check_raid_rank_two_three_tier(state: Node) -> void:
	var before_medals := int(state.player_profile.get("raid_medal", 0))
	var start: Dictionary = state.call("start_raid_attack", "tier_raid_key")
	var config := _config_from_start(start, state)
	var meta: Dictionary = _as_dictionary(config.get("worldboss_raid", {}))
	var commit: Dictionary = state.call("commit_raid_result", config, {
		"attempt_id": str(meta.get("attempt_id", "")),
		"victory": true,
		"total_damage": 9000,
		"rank_after": 3,
		"raid_key": "tier_raid_key",
	})
	var claim: Dictionary = state.call("claim_raid_reward", "tier_raid_key")
	_expect(str(_as_dictionary(claim.get("reward_tier", {})).get("id", "")) == "raid_rank_2_3", "Raid rank 3 should claim raid_rank_2_3 tier.")
	_expect(str(claim.get("participation_key", "")) == str(commit.get("participation_key", "")), "Raid tier claim should use the committed participation key.")
	_expect(int(state.player_profile.get("raid_medal", 0)) >= before_medals + 24, "Raid rank 2-3 tier should grant raid medals.")


func _check_bossraid_defeated_tier(state: Node) -> void:
	var before_points := int(state.player_profile.get("friend_point", 0))
	var start: Dictionary = state.call("start_bossraid_attack", "FR-1003")
	var config := _config_from_start(start, state)
	var meta: Dictionary = _as_dictionary(config.get("worldboss_raid", {}))
	var commit: Dictionary = state.call("commit_bossraid_result", config, {
		"attempt_id": str(meta.get("attempt_id", "")),
		"victory": true,
		"total_damage": 200000,
		"friend_code": str(meta.get("friend_code", "")),
		"helper_id": str(meta.get("helper_id", "")),
	})
	var claim: Dictionary = state.call("claim_bossraid_reward", str(meta.get("friend_code", "")), str(meta.get("helper_id", "")))
	_expect(str(_as_dictionary(claim.get("reward_tier", {})).get("id", "")) == "bossraid_helper_clear", "Defeated BossRaid should claim helper clear tier.")
	_expect(str(claim.get("participation_key", "")) == str(commit.get("participation_key", "")), "BossRaid tier claim should use the committed participation key.")
	_expect(int(state.player_profile.get("friend_point", 0)) >= before_points + 35, "BossRaid defeated tier should grant friend points.")


func _config_from_start(start_result: Dictionary, state: Node) -> Dictionary:
	var config: Dictionary = _as_dictionary(start_result.get("battle_config", {}))
	if not config.is_empty():
		return config
	if state.has_method("get_pending_battle_config"):
		return _as_dictionary(state.call("get_pending_battle_config"))
	return {}


func _as_dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


func _reset_to_starter_state(state: Node) -> void:
	if not state.has_method("_load_starter_state") or not state.has_method("_apply_state_data"):
		return
	var starter: Variant = state.call("_load_starter_state")
	if starter is Dictionary:
		state.call("_apply_state_data", starter)


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	if not _failures.has(message):
		_failures.append(message)
