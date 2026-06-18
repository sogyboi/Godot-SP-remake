extends SceneTree

const RewardBeamScene := preload("res://scenes/RewardBeamRevealTest.tscn")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene := RewardBeamScene.instantiate()
	scene.set("auto_play", false)
	scene.set("reward_count", 7)
	root.add_child(scene)
	await process_frame
	await process_frame

	var shard_layer := scene.get_node_or_null("RewardShardLayer")
	var card_layer := scene.get_node_or_null("RewardRevealGrid")
	if shard_layer == null:
		_fail("Reward shard layer is missing.")
		return
	if card_layer == null:
		_fail("Reward reveal grid is missing.")
		return
	if shard_layer.get_child_count() != 7:
		_fail("Expected 7 shard nodes, got %d." % shard_layer.get_child_count())
		return
	if card_layer.get_child_count() != 7:
		_fail("Expected 7 reward cards, got %d." % card_layer.get_child_count())
		return

	scene.call("play_demo")
	await create_timer(5.6).timeout
	var visible_cards := 0
	for child in card_layer.get_children():
		if child is CanvasItem and (child as CanvasItem).visible:
			visible_cards += 1
	if visible_cards != 7:
		_fail("Expected 7 visible reward cards after animation, got %d." % visible_cards)
		return

	root.remove_child(scene)
	scene.queue_free()
	await process_frame
	await process_frame

	print("REWARD_BEAM_REVEAL_SMOKE_OK")
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
