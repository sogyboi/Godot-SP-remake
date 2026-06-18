extends SceneTree

const ReconstructionScene := preload("res://scenes/WorldBossRaidReconstructionScene.tscn")
const BattleScene := preload("res://scenes/battlescene.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

const TEST_DISABLE_SAVE_META := "codex_disable_persistence"

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := _create_game_state()
	await process_frame
	var scene := ReconstructionScene.instantiate()
	root.add_child(scene)
	await _settle_frames(4)
	for mode_id in ["worldboss", "raid", "bossraid"]:
		await _check_mode_runtime(mode_id, scene, game_state)
	if is_instance_valid(scene):
		scene.queue_free()
	if is_instance_valid(game_state):
		game_state.queue_free()
	await _settle_frames(8)
	if _failures.is_empty():
		print("WORLD_BOSS_RAID_BATTLE_SCENE_RUNTIME_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("WORLD_BOSS_RAID_BATTLE_SCENE_RUNTIME_SMOKE_FAIL")
	quit(1)


func _create_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.set_meta(TEST_DISABLE_SAVE_META, true)
		return existing
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta(TEST_DISABLE_SAVE_META, true)
	root.add_child(game_state)
	return game_state


func _check_mode_runtime(mode_id: String, scene: Node, game_state: Node) -> void:
	var config: Dictionary = scene.call("debug_battle_config_for_mode", mode_id)
	if config.is_empty():
		_fail("%s reconstruction config is empty." % mode_id)
		return
	game_state.set_pending_battle_config(config)
	var battle := BattleScene.instantiate()
	if not battle.has_method("configure_visual_capture_mode"):
		_fail("%s BattleScene script did not load configure_visual_capture_mode." % mode_id)
		battle.queue_free()
		await _settle_frames(2)
		return
	battle.configure_visual_capture_mode(true)
	root.add_child(battle)
	await _settle_frames(6)
	if not battle.has_method("debug_worldboss_raid_runtime_state"):
		_fail("BattleScene is missing WorldBoss/Raid runtime debug API.")
		battle.queue_free()
		await _settle_frames(2)
		return
	var initial_state: Dictionary = battle.call("debug_worldboss_raid_runtime_state")
	_expect(bool(initial_state.get("enabled", false)), "%s runtime did not enable from battle config." % mode_id)
	_expect(str(initial_state.get("mode", "")) == mode_id, "%s runtime mode mismatch." % mode_id)
	_expect(int(initial_state.get("game_mode", 0)) > 0, "%s runtime missing game_mode." % mode_id)
	_expect(bool(initial_state.get("production_hud_visible", false)), "%s visible WorldBoss/Raid HUD did not mount." % mode_id)
	if mode_id == "worldboss":
		_expect(bool(initial_state.get("banner_visible", false)), "WorldBoss native devil banner is not visible.")
	if mode_id == "bossraid":
		_expect(bool(initial_state.get("bossraid_friend_dialog_visible", false)), "BossRaid friend dialog is not visible on entry.")
		_expect(str(initial_state.get("bossraid_helper_name", "")).strip_edges() != "", "BossRaid helper metadata did not hydrate.")
		_expect(int(initial_state.get("bossraid_friend_card_id", 0)) > 0, "BossRaid battle helper card id did not hydrate.")
		_expect(str(initial_state.get("bossraid_friend_crop_set", "")) == "face", "BossRaid battle helper portrait uses face crop.")
	var state: Dictionary = await battle.call("debug_worldboss_raid_resolve_sample_player_match")
	if mode_id == "worldboss":
		for _i in range(8):
			var crossed_variant: Variant = state.get("phase_crossed_this_turn", [])
			var crossed: Array = crossed_variant if crossed_variant is Array else []
			if crossed.size() > 0:
				break
			state = await battle.call("debug_worldboss_raid_resolve_sample_player_match")
	if mode_id == "bossraid":
		var reset_count := int(state.get("bossraid_helper_cooldown_reset", state.get("match_count_reset", 6)))
		for _i in range(reset_count + 1):
			if int(state.get("bossraid_helper_attack_count", 0)) > 0:
				break
			state = await battle.call("debug_worldboss_raid_resolve_sample_player_match")
	_check_after_sample_match(mode_id, state)
	var branch_state: Dictionary = battle.call("debug_worldboss_raid_force_end_branch", "win")
	_check_end_branch(mode_id, branch_state)
	battle.queue_free()
	await _settle_frames(4)


func _check_after_sample_match(mode_id: String, state: Dictionary) -> void:
	_expect(bool(state.get("enabled", false)), "%s runtime disabled after sample match." % mode_id)
	_expect(int(state.get("visible_damage", 0)) > 0, "%s sample match did not drive visible damage." % mode_id)
	match mode_id:
		"worldboss":
			_expect(int(state.get("visible_block", 0)) > 0, "WorldBoss sample match did not count cleared blocks.")
			_expect(int(state.get("submitted_total_damage", 0)) > 0, "WorldBoss sample match did not submit turn-over damage.")
			_expect(int(state.get("submitted_total_block", 0)) > 0, "WorldBoss sample match did not submit turn-over blocks.")
			_expect(int(state.get("shield_mitigated_total", 0)) > 0 or int(state.get("shield_value", 0)) > 0, "WorldBoss block clears did not build/apply shield state.")
			_expect(str(state.get("phase", "")).strip_edges() != "", "WorldBoss phase did not hydrate.")
			var phase_thresholds_variant: Variant = state.get("phase_thresholds", [])
			var phase_thresholds: Array = phase_thresholds_variant if phase_thresholds_variant is Array else []
			_expect(phase_thresholds.has(75) and phase_thresholds.has(50) and phase_thresholds.has(25), "WorldBoss phase thresholds missing 75/50/25.")
			var crossed_variant: Variant = state.get("phase_crossed_this_turn", [])
			var crossed: Array = crossed_variant if crossed_variant is Array else []
			_expect(crossed.size() > 0, "WorldBoss sample match did not expose crossed phase threshold state.")
			var counter_text := str(state.get("counter_text", ""))
			_expect(counter_text.contains("DAMAGE") and counter_text.contains("BLOCKS") and counter_text.contains("SHIELD") and counter_text.contains("PHASE"), "WorldBoss visible counter text did not include damage, block, shield, and phase values.")
		"raid":
			var damage_log_variant: Variant = state.get("damage_log", [])
			var damage_log: Array = damage_log_variant if damage_log_variant is Array else []
			_expect(damage_log.size() > 0, "Raid sample match did not append a damage-log row.")
			if damage_log.size() > 0:
				var latest: Dictionary = damage_log[damage_log.size() - 1]
				_expect(latest.has("shared_hp_before") and latest.has("shared_hp_after"), "Raid damage-log row did not include shared HP fields.")
				_expect(latest.has("chunk_index") and latest.has("chunk_crossed"), "Raid damage-log row did not include chunk fields.")
				_expect(str(latest.get("assist_state", "")).strip_edges() != "", "Raid damage-log row did not include first-discovery/repeat-assist state.")
			_expect(int(state.get("raid_shared_hp_before", 0)) > int(state.get("raid_shared_hp_after", 0)), "Raid shared HP did not decrease after sample match.")
			_expect(int(state.get("seq", 0)) > 12, "Raid sample match did not advance lastSeq.")
			_expect(str(state.get("raid_damage_log_text", "")).contains("SEQ") and str(state.get("counter_text", "")).contains("CHUNK"), "Raid visible damage-log text did not expose seq/chunk.")
		"bossraid":
			_expect(int(state.get("bossraid_helper_cooldown", 6)) <= int(state.get("bossraid_helper_cooldown_reset", 6)), "BossRaid helper cooldown did not expose reset-bounded state.")
			_expect(int(state.get("bossraid_helper_attack_count", 0)) > 0, "BossRaid helper milestone did not fire a helper action.")
			_expect(str(state.get("bossraid_last_helper_action", "")).strip_edges() != "", "BossRaid helper action text did not update.")
			_expect(int(state.get("bossraid_pending_friend_points", 0)) > 0, "BossRaid pending friend-point reward did not hydrate.")
			_expect(int(state.get("bossraid_total_friend_points", 0)) >= int(state.get("bossraid_pending_friend_points", 0)), "BossRaid helper milestone did not bank friend points.")
			_expect(str(state.get("last_endpoint", "")).contains("questNew_attack"), "BossRaid runtime did not preserve QuestNew::attack entry.")
			_expect(str(state.get("bossraid_friend_dialog_text", "")).strip_edges() != "", "BossRaid friend dialog text did not update after a sample match.")


func _check_end_branch(mode_id: String, state: Dictionary) -> void:
	match mode_id:
		"worldboss":
			_expect(str(state.get("last_endpoint", "")).ends_with("worldboss_attack_end"), "WorldBoss win branch did not call attackEnd.")
			_expect(int(state.get("state_code", 0)) == 31, "WorldBoss win branch did not set clear state.")
			_expect(state.has("shield_value") and state.has("phase"), "WorldBoss end context state omitted shield/phase fields.")
		"raid":
			_expect(str(state.get("last_endpoint", "")) == "SceneResult::scene", "Raid win branch should fall through to SceneResult.")
			_expect(int(state.get("state_code", 0)) == 31, "Raid win branch did not set clear state.")
			_expect(state.has("raid_shared_hp_before") and state.has("raid_chunk_index"), "Raid end context state omitted shared HP/chunk fields.")
		"bossraid":
			_expect(str(state.get("last_endpoint", "")).contains("QuestNew::clear"), "BossRaid win branch did not use quest clear flow.")
			_expect(int(state.get("state_code", 0)) == 31, "BossRaid win branch did not set clear state.")
			_expect(state.has("bossraid_total_friend_points") and state.has("bossraid_last_helper_action"), "BossRaid end context state omitted helper/friend-point fields.")


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)


func _settle_frames(count: int) -> void:
	for _i in range(count):
		await process_frame
