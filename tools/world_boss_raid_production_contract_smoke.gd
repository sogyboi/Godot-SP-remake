extends SceneTree

const ReconstructionScene := preload("res://scenes/WorldBossRaidReconstructionScene.tscn")
const BattleScene := preload("res://scenes/battlescene.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

const TEST_DISABLE_SAVE_META := "codex_disable_persistence"
const TEST_ONLINE_SOCIAL_MOCK_META := "codex_mock_online_social"
const MAIN_MENU_SCENE := "res://scenes/MainMenuIDAReconstruction.tscn"

const MODE_CONTRACTS := {
	"worldboss": {
		"mode_tag": "world_boss",
		"game_mode": 3,
		"seq": 701,
		"screen": "worldboss",
		"snapshot_method": "get_worldboss_snapshot",
		"start_method": "start_worldboss_attack",
		"commit_method": "commit_worldboss_result",
	},
	"raid": {
		"mode_tag": "raid",
		"game_mode": 1,
		"seq": 802,
		"screen": "raid",
		"raid_key": "prod_contract_raid_key_802",
		"snapshot_method": "get_raid_snapshot",
		"start_method": "start_raid_attack",
		"commit_method": "commit_raid_result",
	},
	"bossraid": {
		"mode_tag": "boss_raid",
		"game_mode": 7,
		"seq": 903,
		"screen": "bossraid",
		"friend_code": "FR-1003",
		"snapshot_method": "get_bossraid_snapshot",
		"start_method": "start_bossraid_attack",
		"commit_method": "commit_bossraid_result",
	},
}

var _failures: Array[String] = []
var _blockers: Array[String] = []
var _created_game_state := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := _create_game_state()
	await process_frame
	_check_game_state_api_contract(game_state)
	var reconstruction := ReconstructionScene.instantiate()
	root.add_child(reconstruction)
	await _settle_frames(4)
	for mode_id in MODE_CONTRACTS.keys():
		var contract: Dictionary = MODE_CONTRACTS[mode_id]
		var config := _production_fixture_config(reconstruction, str(mode_id), contract)
		_check_production_config_shape(str(mode_id), contract, config)
		await _check_battle_scene_production_metadata(str(mode_id), contract, config, game_state)
		_check_game_state_start_contract_if_available(str(mode_id), contract, game_state)
		_check_duplicate_commit_contract_if_available(str(mode_id), contract, config, game_state)
	await _check_game_state_raid_first_repeat_contract()
	if is_instance_valid(reconstruction):
		reconstruction.queue_free()
	if _created_game_state and is_instance_valid(game_state):
		game_state.queue_free()
	await _settle_frames(6)
	if _failures.is_empty() and _blockers.is_empty():
		print("WORLD_BOSS_RAID_PRODUCTION_CONTRACT_SMOKE_OK")
		quit(0)
		return
	for blocker in _blockers:
		push_error(blocker)
	for failure in _failures:
		push_error(failure)
	print("WORLD_BOSS_RAID_PRODUCTION_CONTRACT_SMOKE_BLOCKED")
	quit(1)


func _create_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.set_meta(TEST_DISABLE_SAVE_META, true)
		existing.set_meta(TEST_ONLINE_SOCIAL_MOCK_META, true)
		_prepare_fresh_worldboss_contract_state(existing)
		return existing
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta(TEST_DISABLE_SAVE_META, true)
	game_state.set_meta(TEST_ONLINE_SOCIAL_MOCK_META, true)
	root.add_child(game_state)
	_prepare_fresh_worldboss_contract_state(game_state)
	_created_game_state = true
	return game_state


func _prepare_fresh_worldboss_contract_state(game_state: Node) -> void:
	_reset_to_starter_state(game_state)
	if game_state.has_method("complete_profile_setup"):
		game_state.call("complete_profile_setup", "WorldBoss Contract", "res://ref/sprites/qb_t_288.png")
	if game_state.has_method("auto_fill_party"):
		game_state.call("auto_fill_party")


func _reset_to_starter_state(game_state: Node) -> void:
	if not game_state.has_method("_load_starter_state") or not game_state.has_method("_apply_state_data"):
		return
	var starter: Variant = game_state.call("_load_starter_state")
	if starter is Dictionary:
		game_state.call("_apply_state_data", starter)


func _check_game_state_api_contract(game_state: Node) -> void:
	for mode_id in MODE_CONTRACTS.keys():
		var contract: Dictionary = MODE_CONTRACTS[mode_id]
		for method_key in ["snapshot_method", "start_method", "commit_method"]:
			var method_name := str(contract.get(method_key, ""))
			if method_name == "" or not game_state.has_method(method_name):
				_block("%s production GameState API missing: %s" % [mode_id, method_name])
	for claim_method in ["claim_worldboss_raid_reward", "claim_worldboss_reward", "claim_raid_reward", "claim_bossraid_reward"]:
		if not game_state.has_method(claim_method):
			_block("WorldBoss/Raid production GameState API missing claim method: %s" % claim_method)


func _production_fixture_config(reconstruction: Node, mode_id: String, contract: Dictionary) -> Dictionary:
	var config: Dictionary = reconstruction.call("debug_battle_config_for_mode", mode_id)
	config.erase("worldboss_raid_reconstruction")
	config.erase("raid_key")
	config.erase("friend_code")
	config.erase("lastSeq")
	config.erase("match_count")
	config.erase("match_count_reset")
	config["mode_tag"] = str(contract.get("mode_tag", ""))
	config["return_scene_path"] = MAIN_MENU_SCENE
	config["return_context"] = {
		"screen": str(contract.get("screen", mode_id)),
		"mode": mode_id,
		"source": "worldboss_raid_production_contract_smoke",
	}
	config["worldboss_raid"] = _production_meta(mode_id, contract)
	return config


func _production_meta(mode_id: String, contract: Dictionary) -> Dictionary:
	var attempt_id := "prod_contract_%s_attempt" % mode_id
	var meta := {
		"mode": mode_id,
		"game_mode": int(contract.get("game_mode", 0)),
		"attempt_id": attempt_id,
		"seq": int(contract.get("seq", 0)),
		"time_limit_seconds": 91,
		"source": "production_contract_fixture",
		"debug_hud": false,
	}
	if contract.has("raid_key"):
		meta["raid_key"] = str(contract.get("raid_key", ""))
		meta["raid_first_attack"] = false
	if contract.has("friend_code"):
		meta["friend_code"] = str(contract.get("friend_code", ""))
		meta["selected_friend"] = {
			"friend_code": str(contract.get("friend_code", "")),
			"name": "Contract Friend",
			"helper_name": "Contract Helper",
			"force": 12340,
			"portrait": "res://ref/sprites/unit_091.png",
		}
	return meta


func _check_production_config_shape(mode_id: String, contract: Dictionary, config: Dictionary) -> void:
	if config.is_empty():
		_fail("%s production fixture config is empty." % mode_id)
		return
	if config.has("worldboss_raid_reconstruction"):
		_fail("%s production fixture should not carry reconstruction metadata." % mode_id)
	var meta_variant: Variant = config.get("worldboss_raid", {})
	if meta_variant is not Dictionary:
		_fail("%s production fixture is missing worldboss_raid metadata." % mode_id)
		return
	var meta := meta_variant as Dictionary
	_expect(str(meta.get("mode", "")) == mode_id, "%s production metadata mode mismatch." % mode_id)
	_expect(int(meta.get("game_mode", 0)) == int(contract.get("game_mode", 0)), "%s production metadata game_mode mismatch." % mode_id)
	_expect(str(meta.get("attempt_id", "")).strip_edges() != "", "%s production metadata missing attempt_id." % mode_id)
	_expect(int(meta.get("time_limit_seconds", 0)) > 0, "%s production metadata missing positive time limit." % mode_id)
	_expect(str(config.get("return_scene_path", "")) == MAIN_MENU_SCENE, "%s production config should return to MainMenuIDAReconstruction." % mode_id)


func _check_battle_scene_production_metadata(mode_id: String, contract: Dictionary, config: Dictionary, game_state: Node) -> void:
	if not game_state.has_method("set_pending_battle_config"):
		_block("GameState is missing set_pending_battle_config; cannot validate production BattleScene handoff.")
		return
	game_state.call("set_pending_battle_config", config)
	var battle := BattleScene.instantiate()
	if not battle.has_method("configure_visual_capture_mode"):
		_fail("%s BattleScene script did not expose configure_visual_capture_mode." % mode_id)
		battle.queue_free()
		await _settle_frames(2)
		return
	battle.configure_visual_capture_mode(true)
	root.add_child(battle)
	await _settle_frames(8)
	if not battle.has_method("debug_worldboss_raid_runtime_state"):
		_block("BattleScene is missing debug_worldboss_raid_runtime_state; production mode cannot be tested.")
		battle.queue_free()
		await _settle_frames(2)
		return
	var state: Dictionary = battle.call("debug_worldboss_raid_runtime_state")
	_check_runtime_state_from_production_meta(mode_id, contract, state)
	var after_match: Dictionary = await battle.call("debug_worldboss_raid_resolve_sample_player_match")
	_check_runtime_counters(mode_id, after_match)
	for branch in ["win", "timeout", "quit", "defeat"]:
		var branch_state: Dictionary = battle.call("debug_worldboss_raid_force_end_branch", branch)
		_check_end_branch_reason(mode_id, branch, branch_state)
	battle.queue_free()
	await _settle_frames(4)


func _check_runtime_state_from_production_meta(mode_id: String, contract: Dictionary, state: Dictionary) -> void:
	_expect(bool(state.get("enabled", false)), "%s production metadata did not enable BattleScene runtime." % mode_id)
	_expect(str(state.get("mode", "")) == mode_id, "%s production metadata runtime mode mismatch." % mode_id)
	_expect(int(state.get("game_mode", 0)) == int(contract.get("game_mode", 0)), "%s production metadata game_mode was not consumed." % mode_id)
	_expect(int(state.get("seq", -1)) == int(contract.get("seq", 0)), "%s production metadata seq was not consumed." % mode_id)
	_expect(str(state.get("attempt_id", "")).strip_edges() != "", "%s production runtime state should expose attempt_id." % mode_id)
	_expect(int(state.get("time_limit_seconds", 0)) > 0, "%s production runtime state should expose time_limit_seconds." % mode_id)
	_expect(str(state.get("source", "")) == "production_contract_fixture", "%s production runtime state should expose metadata source." % mode_id)
	_expect(str(state.get("label_text", "")).strip_edges() == "", "%s production runtime debug HUD should be hidden when debug_hud is false." % mode_id)
	_expect(bool(state.get("production_hud_visible", false)), "%s production runtime should expose the visible production HUD even when debug HUD is hidden." % mode_id)
	if mode_id == "raid":
		_expect(str(state.get("raid_key", "")) == str(contract.get("raid_key", "")), "Raid production metadata raid_key was not consumed.")
		_expect(not bool(state.get("raid_first_attack", true)), "Raid production metadata raid_first_attack=false was not consumed.")
	if mode_id == "bossraid":
		_expect(str(state.get("friend_code", "")) == str(contract.get("friend_code", "")), "BossRaid production metadata friend_code was not consumed.")
		_expect(str(state.get("bossraid_helper_name", "")) == "Contract Helper", "BossRaid selected friend/helper metadata was not consumed.")
	if mode_id == "worldboss":
		_expect(bool(state.get("banner_visible", false)), "WorldBoss production native banner was not visible.")


func _check_runtime_counters(mode_id: String, state: Dictionary) -> void:
	_expect(int(state.get("visible_damage", 0)) > 0, "%s production runtime sample match did not drive damage." % mode_id)
	match mode_id:
		"worldboss":
			_expect(int(state.get("visible_block", 0)) > 0, "WorldBoss production runtime did not count cleared blocks.")
			_expect(int(state.get("submitted_total_damage", 0)) > 0, "WorldBoss production runtime did not submit turn-over damage.")
			_expect(int(state.get("submitted_total_block", 0)) > 0, "WorldBoss production runtime did not submit turn-over blocks.")
		"raid":
			var damage_log_variant: Variant = state.get("damage_log", [])
			var damage_log: Array = damage_log_variant if damage_log_variant is Array else []
			_expect(damage_log.size() > 0, "Raid production runtime did not append a damage-log row.")
		"bossraid":
			_expect(int(state.get("match_count", 6)) < int(state.get("match_count_reset", 6)), "BossRaid production runtime did not decrement mode-7 match counter.")


func _check_end_branch_reason(mode_id: String, branch: String, state: Dictionary) -> void:
	var payload_variant: Variant = state.get("last_payload", {})
	var payload: Dictionary = payload_variant if payload_variant is Dictionary else {}
	_expect(str(payload.get("branch", "")) == branch, "%s branch %s did not preserve distinct result reason." % [mode_id, branch])
	match branch:
		"win":
			_expect(int(state.get("state_code", 0)) == 31, "%s win should set clear state." % mode_id)
		"timeout", "quit", "defeat":
			_expect(int(state.get("state_code", 0)) == 32, "%s %s should set fail/timeout state." % [mode_id, branch])


func _check_game_state_start_contract_if_available(mode_id: String, contract: Dictionary, game_state: Node) -> void:
	var start_method := str(contract.get("start_method", ""))
	if start_method == "" or not game_state.has_method(start_method):
		return
	var before_hell_gauge := _hell_gauge_current(game_state)
	var start_result: Variant = _call_start_method(game_state, start_method, mode_id, contract)
	if start_result is not Dictionary:
		_fail("%s %s should return a Dictionary." % [mode_id, start_method])
		return
	var result_dict := start_result as Dictionary
	_expect(bool(result_dict.get("ok", true)), "%s %s should report ok=true or omit ok." % [mode_id, start_method])
	var config: Dictionary = _config_from_start_result_or_pending(result_dict, game_state)
	if config.is_empty():
		_fail("%s %s did not return or set a pending battle config." % [mode_id, start_method])
		return
	if mode_id != "bossraid":
		_expect(_hell_gauge_current(game_state) == before_hell_gauge - 1, "%s start should spend exactly one Hell Gauge." % mode_id)
		_expect(bool(config.get("entry_cost_spent", false)), "%s start config should mark entry_cost_spent." % mode_id)
	else:
		_expect(_hell_gauge_current(game_state) == before_hell_gauge, "BossRaid start should not spend Hell Gauge in this pass.")
	_check_production_config_shape(mode_id, contract, config)


func _check_duplicate_commit_contract_if_available(mode_id: String, contract: Dictionary, config: Dictionary, game_state: Node) -> void:
	var commit_method := str(contract.get("commit_method", ""))
	if commit_method == "" or not game_state.has_method(commit_method):
		return
	var result_context := {
		"mode": mode_id,
		"attempt_id": str((_production_meta(mode_id, contract)).get("attempt_id", "")),
		"victory": true,
		"result_reason": "win",
		"total_damage": 12345,
		"total_blockcount": 12,
		"seq": int(contract.get("seq", 0)) + 1,
	}
	var first: Variant = _call_commit_method(game_state, commit_method, config, result_context)
	var second: Variant = _call_commit_method(game_state, commit_method, config, result_context)
	if first is not Dictionary or second is not Dictionary:
		_fail("%s %s should return Dictionary results for duplicate commit test." % [mode_id, commit_method])
		return
	var first_dict := first as Dictionary
	var second_dict := second as Dictionary
	_expect(bool(first_dict.get("committed", first_dict.get("ok", true))), "%s first commit should report committed/ok." % mode_id)
	_expect(str(first_dict.get("participation_key", "")).strip_edges() != "", "%s first commit should expose participation_key." % mode_id)
	_expect(first_dict.has("hp_before") and first_dict.has("hp_after"), "%s first commit should expose HP before/after fields." % mode_id)
	_expect(first_dict.has("rank_before") and first_dict.has("rank_after") and first_dict.has("rank_delta"), "%s first commit should expose rank before/after/delta fields." % mode_id)
	_expect(first_dict.has("attempts_remaining"), "%s first commit should expose attempts_remaining." % mode_id)
	var second_status := str(second_dict.get("status", "")).strip_edges().to_lower()
	var duplicate_detected := bool(second_dict.get("already_committed", false)) or bool(second_dict.get("duplicate", false)) or second_status in ["duplicate", "already_committed", "ignored"]
	_expect(duplicate_detected, "%s duplicate result commit should be idempotent and report duplicate/already_committed." % mode_id)
	_check_claim_contract_if_available(mode_id, contract, first_dict, game_state)


func _check_claim_contract_if_available(mode_id: String, contract: Dictionary, committed_result: Dictionary, game_state: Node) -> void:
	var participation_key := str(committed_result.get("participation_key", "")).strip_edges()
	if participation_key == "" or not game_state.has_method("claim_worldboss_raid_reward"):
		return
	var before_gold := int(game_state.player_profile.get("gold", 0))
	var first_claim: Variant = game_state.call("claim_worldboss_raid_reward", mode_id, participation_key)
	var second_claim: Variant = game_state.call("claim_worldboss_raid_reward", mode_id, participation_key)
	if first_claim is not Dictionary or second_claim is not Dictionary:
		_fail("%s claim should return Dictionary results." % mode_id)
		return
	var first_dict := first_claim as Dictionary
	var second_dict := second_claim as Dictionary
	_expect(bool(first_dict.get("claimed", false)), "%s first claim should mark reward claimed." % mode_id)
	_expect(str(first_dict.get("participation_key", "")) == participation_key, "%s claim should preserve participation_key." % mode_id)
	var grants: Array = first_dict.get("grants", []) if first_dict.get("grants", []) is Array else []
	_expect(grants.size() > 0, "%s fixture claim should grant local reward rows." % mode_id)
	var after_gold := int(game_state.player_profile.get("gold", 0))
	_expect(after_gold >= before_gold, "%s claim should not reduce local gold." % mode_id)
	_expect(bool(second_dict.get("duplicate", false)) or bool(second_dict.get("already_claimed", false)), "%s duplicate claim should be duplicate-safe." % mode_id)
	var snapshot_method := str(contract.get("snapshot_method", ""))
	if snapshot_method != "" and game_state.has_method(snapshot_method):
		var snapshot_variant: Variant = game_state.call(snapshot_method)
		if snapshot_variant is Dictionary:
			var snapshot := snapshot_variant as Dictionary
			_expect(str(snapshot.get("participation_key", "")).strip_edges() != "", "%s snapshot should expose participation_key." % mode_id)
			_expect(snapshot.has("claim_state") and snapshot.has("reward_ready") and snapshot.has("boss_defeated"), "%s snapshot should expose claim/reward/boss state." % mode_id)
			if mode_id == "bossraid":
				_expect(snapshot.has("helper_id") and snapshot.has("missing_helper_key") and snapshot.has("helper_stale"), "BossRaid snapshot should expose helper fallback/stale fields.")


func _check_game_state_raid_first_repeat_contract() -> void:
	var game_state := GameStateScript.new()
	game_state.name = "GameStateRaidRepeatContract"
	game_state.set_meta(TEST_DISABLE_SAVE_META, true)
	game_state.set_meta(TEST_ONLINE_SOCIAL_MOCK_META, true)
	root.add_child(game_state)
	_prepare_fresh_worldboss_contract_state(game_state)
	await _settle_frames(2)
	var first_start: Variant = game_state.call("start_raid_attack")
	if first_start is not Dictionary:
		_fail("Raid first/repeat contract: first start did not return a Dictionary.")
		game_state.queue_free()
		await _settle_frames(2)
		return
	var first_config := _config_from_start_result_or_pending(first_start as Dictionary, game_state)
	var first_meta := _worldboss_meta_from_config(first_config)
	_expect(bool(first_meta.get("raid_first_attack", false)), "Raid first attack should carry raid_first_attack=true.")
	_expect(str(first_meta.get("participation_key", "")) == "raid:sample_raid_key_006", "Raid first attack should use keyed participation key.")
	var first_result_context := {
		"attempt_id": str(first_meta.get("attempt_id", "")),
		"victory": true,
		"result_reason": "win",
		"total_damage": 1200,
		"seq": int(first_meta.get("seq", 0)) + 1,
	}
	game_state.call("commit_raid_result", first_config, first_result_context)
	var repeat_start: Variant = game_state.call("start_raid_attack")
	if repeat_start is not Dictionary:
		_fail("Raid first/repeat contract: repeat start did not return a Dictionary.")
		game_state.queue_free()
		await _settle_frames(2)
		return
	var repeat_config := _config_from_start_result_or_pending(repeat_start as Dictionary, game_state)
	var repeat_meta := _worldboss_meta_from_config(repeat_config)
	_expect(not bool(repeat_meta.get("raid_first_attack", true)), "Raid repeat attack should carry raid_first_attack=false after a committed raid result.")
	var keyed_game_state := GameStateScript.new()
	keyed_game_state.name = "GameStateRaidKeyContract"
	keyed_game_state.set_meta(TEST_DISABLE_SAVE_META, true)
	keyed_game_state.set_meta(TEST_ONLINE_SOCIAL_MOCK_META, true)
	root.add_child(keyed_game_state)
	_prepare_fresh_worldboss_contract_state(keyed_game_state)
	await _settle_frames(2)
	var key_a_start: Dictionary = keyed_game_state.call("start_raid_attack", "raid_key_a")
	var key_a_config := _config_from_start_result_or_pending(key_a_start, keyed_game_state)
	var key_a_meta := _worldboss_meta_from_config(key_a_config)
	_expect(bool(key_a_meta.get("raid_first_attack", false)), "Raid key A first attack should be first.")
	keyed_game_state.call("commit_raid_result", key_a_config, {"attempt_id": str(key_a_meta.get("attempt_id", "")), "victory": true, "total_damage": 900})
	var key_b_start: Dictionary = keyed_game_state.call("start_raid_attack", "raid_key_b")
	var key_b_config := _config_from_start_result_or_pending(key_b_start, keyed_game_state)
	var key_b_meta := _worldboss_meta_from_config(key_b_config)
	_expect(str(key_b_meta.get("participation_key", "")) == "raid:raid_key_b", "Raid key B should get its own participation key.")
	_expect(bool(key_b_meta.get("raid_first_attack", false)), "Raid key B first attack should not be blocked by key A lifetime attacks.")
	keyed_game_state.queue_free()
	game_state.queue_free()
	await _settle_frames(2)


func _worldboss_meta_from_config(config: Dictionary) -> Dictionary:
	var meta_variant: Variant = config.get("worldboss_raid", {})
	return (meta_variant as Dictionary).duplicate(true) if meta_variant is Dictionary else {}


func _hell_gauge_current(game_state: Node) -> int:
	if game_state == null or not game_state.has_method("get_stamina_snapshot"):
		return 0
	var snapshot: Dictionary = game_state.call("get_stamina_snapshot")
	var hell: Dictionary = snapshot.get("hell", {}) if snapshot.get("hell", {}) is Dictionary else {}
	return int(hell.get("current", 0))


func _call_start_method(game_state: Node, method_name: String, mode_id: String, contract: Dictionary) -> Variant:
	var arg_count := _method_arg_count(game_state, method_name)
	match arg_count:
		0:
			return game_state.call(method_name)
		1:
			if mode_id == "bossraid":
				return game_state.call(method_name, str(contract.get("friend_code", "")))
			if mode_id == "raid":
				return game_state.call(method_name, str(contract.get("raid_key", "")))
			return game_state.call(method_name, {})
		_:
			if mode_id == "bossraid":
				return game_state.call(method_name, str(contract.get("friend_code", "")), {})
			if mode_id == "raid":
				return game_state.call(method_name, str(contract.get("raid_key", "")), {})
			return game_state.call(method_name, {})


func _call_commit_method(game_state: Node, method_name: String, config: Dictionary, result_context: Dictionary) -> Variant:
	var arg_count := _method_arg_count(game_state, method_name)
	match arg_count:
		0:
			return game_state.call(method_name)
		1:
			return game_state.call(method_name, result_context)
		_:
			return game_state.call(method_name, config, result_context)


func _config_from_start_result_or_pending(start_result: Dictionary, game_state: Node) -> Dictionary:
	var config_variant: Variant = start_result.get("battle_config", {})
	if config_variant is Dictionary and not (config_variant as Dictionary).is_empty():
		return (config_variant as Dictionary).duplicate(true)
	if game_state.has_method("get_pending_battle_config"):
		var pending_variant: Variant = game_state.call("get_pending_battle_config")
		if pending_variant is Dictionary:
			return (pending_variant as Dictionary).duplicate(true)
	return {}


func _method_arg_count(node: Object, method_name: String) -> int:
	for method_variant in node.get_method_list():
		if method_variant is Dictionary:
			var method_info := method_variant as Dictionary
			if str(method_info.get("name", "")) == method_name:
				var args_variant: Variant = method_info.get("args", [])
				if args_variant is Array:
					return (args_variant as Array).size()
				return 0
	return -1


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _block(message: String) -> void:
	if not _blockers.has("BLOCKER: " + message):
		_blockers.append("BLOCKER: " + message)


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)


func _settle_frames(count: int) -> void:
	for _i in range(count):
		await process_frame
