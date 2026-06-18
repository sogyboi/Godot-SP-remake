extends SceneTree

const BattleScene := preload("res://scenes/battlescene.tscn")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var battle := BattleScene.instantiate()
	root.add_child(battle)
	await process_frame
	await process_frame

	var end_root := battle.get("end_screen_root") as CanvasItem
	if end_root == null:
		_fail("Battle scene did not resolve its end screen root.")
		return

	battle.set("battle_state", 3)
	battle.set("end_reward_exp", 7)
	battle.set("end_reward_gold", 9)
	battle.set("reward_sequence_played", false)
	battle.set("end_reward_sequence_in_progress", false)
	battle.set("reward_card_data", {})
	battle.set("end_granted_rewards", [])
	battle.set("pending_treasures", [])
	battle.set("opened_treasures", [])
	battle.call("_refresh_end_reward_text", true)
	battle.call("_show_art_end_screen", true)
	if not end_root.visible:
		_fail("Battle end screen should be visible before the reward overlay starts.")
		return

	battle.call_deferred("_try_play_end_reward_sequence", true)
	await process_frame
	await process_frame

	var reveal := battle.find_child("BattleRewardSequence", true, false)
	if reveal == null or not (reveal as CanvasItem).visible:
		_fail("Battle reward sequence did not appear.")
		return
	if end_root.visible:
		_fail("Legacy battle end screen stayed visible under the reward sequence.")
		return

	reveal.emit_signal("advance_requested")
	await process_frame
	await process_frame

	if (reveal as CanvasItem).visible:
		_fail("Battle reward sequence did not finish after advance.")
		return
	if not end_root.visible:
		_fail("Legacy battle end screen did not return after the reward sequence finished.")
		return

	print("BATTLE_VICTORY_OVERLAY_SMOKE_OK")
	quit()


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
