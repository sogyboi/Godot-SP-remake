extends SceneTree

const ReconstructionScene := preload("res://scenes/WorldBossRaidReconstructionScene.tscn")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene := ReconstructionScene.instantiate()
	root.add_child(scene)
	await _settle_frames(4)
	await _check_worldboss(scene)
	await _check_raid(scene)
	await _check_bossraid(scene)
	if is_instance_valid(scene):
		scene.queue_free()
	await _settle_frames(2)
	if _failures.is_empty():
		print("WORLD_BOSS_RAID_BATTLE_FRAMEWORK_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("WORLD_BOSS_RAID_BATTLE_FRAMEWORK_SMOKE_FAIL")
	quit(1)


func _check_worldboss(scene: Node) -> void:
	scene.call("debug_select_mode", "worldboss")
	await _settle_frames(2)
	var state: Dictionary = scene.call("debug_battle_state")
	_expect(int(state.get("game_mode", 0)) == 3, "WorldBoss should expose ScenePuzzle gameMode 3.")
	state = scene.call("debug_simulate_battle_action", "hit")
	_expect(int(state.get("visible_damage", 0)) > 0, "WorldBoss hit did not increment WorldBossResult+8 damage.")
	_expect(int(state.get("pending_damage", 0)) > 0, "WorldBoss hit did not increment pending turn damage.")
	state = scene.call("debug_simulate_battle_action", "block")
	_expect(int(state.get("visible_block", 0)) > 0, "WorldBoss block action did not increment WorldBossResult+4 block count.")
	_expect(int(state.get("pending_block", 0)) > 0, "WorldBoss block action did not increment pending block count.")
	state = scene.call("debug_simulate_battle_action", "turn_over")
	_expect(str(state.get("last_endpoint", "")).ends_with("worldboss_turnover"), "WorldBoss turn-over endpoint mismatch.")
	_expect(int(state.get("pending_damage", -1)) == 0 and int(state.get("pending_block", -1)) == 0, "WorldBoss turn-over did not clear pending counters.")
	_expect(int(state.get("submitted_total_damage", 0)) > 0 and int(state.get("submitted_total_block", 0)) > 0, "WorldBoss turn-over did not fold totals.")
	state = scene.call("debug_simulate_battle_action", "timeout")
	_expect(str(state.get("last_endpoint", "")).ends_with("worldboss_attack_end"), "WorldBoss timeout did not call attackEnd.")
	_expect(int(state.get("result_mode", -1)) == 3, "WorldBoss timeout should set SceneResult::mode 3.")


func _check_raid(scene: Node) -> void:
	scene.call("debug_select_mode", "raid")
	await _settle_frames(2)
	var state: Dictionary = scene.call("debug_battle_state")
	_expect(int(state.get("game_mode", 0)) == 1, "Raid should expose ScenePuzzle gameMode 1.")
	state = scene.call("debug_simulate_battle_action", "first")
	_expect(str(state.get("last_endpoint", "")).ends_with("raid_firstattack"), "Raid first attack endpoint mismatch.")
	state = scene.call("debug_simulate_battle_action", "hit")
	_expect(int(state.get("pending_damage", 0)) > 0, "Raid hit did not stage pending damage.")
	var seq_before := int(state.get("seq", 0))
	state = scene.call("debug_simulate_battle_action", "turn_over")
	_expect(str(state.get("last_endpoint", "")).ends_with("raid_turnover"), "Raid turn-over endpoint mismatch.")
	_expect(int(state.get("seq", 0)) == seq_before + 1, "Raid turn-over did not advance lastSeq.")
	var damage_log_variant: Variant = state.get("damage_log", [])
	var damage_log: Array = damage_log_variant if damage_log_variant is Array else []
	_expect(damage_log.size() == 1, "Raid turn-over did not append RaidDamageListModel row.")
	state = scene.call("debug_simulate_battle_action", "quit")
	_expect(str(state.get("last_endpoint", "")).ends_with("raid_firstattackend"), "Raid first-attack quit should call firstAttackEnd.")
	_expect(int(state.get("result_mode", -1)) == 3, "Raid quit should set SceneResult::mode 3.")


func _check_bossraid(scene: Node) -> void:
	scene.call("debug_select_mode", "bossraid")
	await _settle_frames(2)
	var state: Dictionary = scene.call("debug_battle_state")
	_expect(int(state.get("game_mode", 0)) == 7, "BossRaid should expose mode-7 special quest boss flow.")
	state = scene.call("debug_simulate_battle_action", "friend")
	_expect(bool(state.get("friend_dialog_visible", false)), "BossRaid friend action did not show friend dialog state.")
	_expect(str(state.get("last_endpoint", "")).ends_with("questNew_attack"), "BossRaid should enter through QuestNew::attack.")
	state = scene.call("debug_simulate_battle_action", "match")
	_expect(int(state.get("visible_damage", 0)) > 0, "BossRaid match did not deal mode-7 boss damage.")
	_expect(int(state.get("match_count", 6)) < 6, "BossRaid match did not decrement match count.")
	state = scene.call("debug_simulate_battle_action", "boss")
	_expect(int(state.get("party_hp", 9000)) < 9000, "BossRaid boss action did not damage party HP.")
	state = scene.call("debug_simulate_battle_action", "win")
	_expect(str(state.get("last_endpoint", "")).contains("QuestNew::clear"), "BossRaid win should use quest result flow.")
	_expect(int(state.get("result_mode", -1)) == 0, "BossRaid win should set clear result mode.")


func _expect(condition: bool, message: String) -> void:
	if not condition and not _failures.has(message):
		_failures.append(message)


func _settle_frames(count: int) -> void:
	for _i in range(count):
		await process_frame
