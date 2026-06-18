extends SceneTree

const BATTLE_REWARD_SEQUENCE_SCENE := preload("res://scenes/BattleRewardSequence.tscn")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var sequence := BATTLE_REWARD_SEQUENCE_SCENE.instantiate()
	sequence.set("auto_play", false)
	sequence.set("result_hold_seconds", 0.05)
	root.add_child(sequence)
	sequence.visible = true
	await process_frame

	sequence.call("play_reward_sequence", {
		"stage_exp_reward": 7,
		"leader_card": {
			"id": 101,
			"catalog_id": 101,
			"asset_id": 101,
			"name": "Leader",
			"rarity": "R",
			"level": 5,
			"art_path": "res://ref/sprites/card_101.jpg",
		},
		"reward_steps": [],
		"result_text": "YOU WON\nEXP +7        GOLD +9\nNo sealed rewards found.",
		"show_result_layer": true,
		"click_to_advance_result": false,
	})
	await process_frame
	var banner := sequence.get_node_or_null("ResultLayer/ResultCardGroup/LeaderFaceBattleBanner") as Control
	_expect(banner != null and banner.visible, "Leader EXP face battle banner is visible")
	if banner != null:
		var portrait := banner.get_node_or_null("LeaderFaceBattlePortrait")
		_expect(portrait != null and portrait.has_method("debug_crop_set") and str(portrait.call("debug_crop_set")) == "face_battle", "Leader EXP banner uses face_battle crop")
	var reward_card_back := sequence.get_node_or_null("RewardLayer/CardOpenSequence/RewardCardGroup/RewardCardHoverHost/CardBack") as TextureRect
	_expect(reward_card_back != null and not reward_card_back.has_method("debug_crop_set"), "Reward card hover host stays full-card TextureRect")
	for _frame in range(30):
		await process_frame
		if not bool(sequence.get("_running")):
			break
	sequence.queue_free()
	await process_frame

	if _failures.is_empty():
		print("BATTLE_REWARD_LEADER_FACE_BANNER_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("BATTLE_REWARD_LEADER_FACE_BANNER_SMOKE_FAIL")
	quit(1)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
