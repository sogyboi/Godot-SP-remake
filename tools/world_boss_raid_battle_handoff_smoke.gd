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
	await process_frame
	for mode_id in ["worldboss", "raid", "bossraid"]:
		var config: Dictionary = scene.call("debug_battle_config_for_mode", mode_id)
		_check_config(mode_id, config)
		game_state.set_pending_battle_config(config)
		var battle := BattleScene.instantiate()
		battle.configure_visual_capture_mode(true)
		root.add_child(battle)
		await process_frame
		await process_frame
		_check_battle_consumed(mode_id, battle, config)
		battle.queue_free()
		await _settle_frames(3)
	if is_instance_valid(scene):
		scene.queue_free()
	if is_instance_valid(game_state):
		game_state.queue_free()
	await _settle_frames(6)
	if _failures.is_empty():
		print("WORLD_BOSS_RAID_BATTLE_HANDOFF_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("WORLD_BOSS_RAID_BATTLE_HANDOFF_SMOKE_FAIL")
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


func _check_config(mode_id: String, config: Dictionary) -> void:
	if config.is_empty():
		_fail("%s reconstruction returned an empty battle config." % mode_id)
		return
	var stages: Array = config.get("stages", [])
	if stages.size() != 1 or stages[0] is not Array or (stages[0] as Array).is_empty():
		_fail("%s battle config should contain one boss wave." % mode_id)
	if int(config.get("boss_stage_index", -1)) != 0:
		_fail("%s battle config should use boss_stage_index 0." % mode_id)
	if str(config.get("return_scene_path", "")) != "res://scenes/WorldBossRaidReconstructionScene.tscn":
		_fail("%s battle config return scene mismatch." % mode_id)
	var meta: Dictionary = config.get("worldboss_raid_reconstruction", {})
	if str(meta.get("truth_boundary", "")).strip_edges().is_empty():
		_fail("%s config did not carry the server-truth boundary note." % mode_id)
	if int(meta.get("game_mode", 0)) <= 0:
		_fail("%s config did not carry the native game_mode." % mode_id)
	var framework: Dictionary = meta.get("battle_framework", {})
	if framework.is_empty():
		_fail("%s config did not carry battle framework metadata." % mode_id)


func _check_battle_consumed(mode_id: String, battle: Node, config: Dictionary) -> void:
	var consumed: Dictionary = battle.get("battle_config")
	if consumed.is_empty():
		_fail("%s BattleScene did not consume pending config." % mode_id)
		return
	if str(consumed.get("mode_tag", "")) != str(config.get("mode_tag", "")):
		_fail("%s BattleScene mode_tag mismatch." % mode_id)
	if int(battle.get("boss_stage_index")) != int(config.get("boss_stage_index")):
		_fail("%s BattleScene boss_stage_index mismatch." % mode_id)
	var stages: Array = battle.get("battle_stages")
	if stages.is_empty():
		_fail("%s BattleScene battle_stages are empty." % mode_id)
	elif stages[0] is Array and not (stages[0] as Array).is_empty():
		var boss: Dictionary = (stages[0] as Array)[0]
		if int(boss.get("max_health", 0)) <= 0:
			_fail("%s consumed boss has invalid HP." % mode_id)
		if str(boss.get("texture_path", "")).strip_edges().is_empty():
			_fail("%s consumed boss has no texture path." % mode_id)


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)


func _settle_frames(count: int) -> void:
	for _i in range(count):
		await process_frame
