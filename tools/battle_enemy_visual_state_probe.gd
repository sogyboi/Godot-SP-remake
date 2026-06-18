extends SceneTree

const BattleScene := preload("res://scenes/battlescene.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")
const QuestCampaignCatalog := preload("res://scripts/quest_campaign_catalog.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var state := await _state()
	var config := QuestCampaignCatalog.build_battle_config("land2", 1, 5, 6, true)
	config["start_stage_index"] = int(config.get("boss_stage_index", 0))
	state.set_pending_battle_config(config)
	var battle := BattleScene.instantiate()
	if battle.has_method("configure_visual_capture_mode"):
		battle.call("configure_visual_capture_mode", true)
	root.add_child(battle)
	await _wait_frames(20)
	var enemies: Array = battle.get("enemies")
	var enemy_nodes: Array = battle.get("enemy_nodes")
	var enemies_root := battle.get_node_or_null("Enemies") as Node2D
	var report_rows: PackedStringArray = []
	for index in range(mini(enemies.size(), enemy_nodes.size())):
		var enemy: Dictionary = enemies[index]
		var node := enemy_nodes[index] as Sprite2D
		report_rows.append("idx=%d id=%d name=%s texture_path=%s root_visible=%s root_z=%d node_visible=%s node_z=%d node_texture=%s pos=%s global=%s scale=%s alpha=%.2f" % [
			index,
			int(enemy.get("monster_id", 0)),
			str(enemy.get("name", "")),
			str(enemy.get("texture_path", "")),
			str(enemies_root.visible if enemies_root != null else false),
			int(enemies_root.z_index if enemies_root != null else 0),
			str(node.visible if node != null else false),
			int(node.z_index if node != null else 0),
			str(node.texture.resource_path if node != null and node.texture != null else ""),
			str(node.position if node != null else Vector2.ZERO),
			str(node.global_position if node != null else Vector2.ZERO),
			str(node.scale if node != null else Vector2.ZERO),
			float(node.modulate.a if node != null else 0.0),
		])
	print("BATTLE_ENEMY_VISUAL_STATE_PROBE|%s" % " || ".join(report_rows))
	battle.queue_free()
	await _wait_frames(2)
	quit(0)


func _state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		return existing
	var state := GameStateScript.new()
	state.name = "GameState"
	root.add_child(state)
	await _wait_frames(2)
	return state


func _wait_frames(count: int) -> void:
	for _index in count:
		await process_frame
