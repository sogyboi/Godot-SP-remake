extends SceneTree

const REVEAL_SCENE := preload("res://scenes/BattleEndChestRewardReveal.tscn")

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var reveal := REVEAL_SCENE.instantiate()
	if reveal == null:
		push_error("BattleEndChestRewardReveal failed to instantiate.")
		quit(1)
		return
	var reward_host := reveal.get_node_or_null("ChestGroup/RewardIconHost") as Node2D
	var reward_icon := reveal.get_node_or_null("ChestGroup/RewardIconHost/RewardIcon coin") as Sprite2D
	var authored_icon_names := [
		"RewardIcon coin",
		"RewardIcon gem",
		"RewardIcon box",
		"RewardIcon red wine",
		"RewardIcon purple wine",
		"RewardIcon green wine",
	]
	var moved_host_position := Vector2.ZERO
	var moved_icon_positions := {}
	if reward_host != null:
		reward_host.position += Vector2(37.0, -21.0)
		moved_host_position = reward_host.position
		for icon_name in authored_icon_names:
			var icon := reward_host.get_node_or_null(str(icon_name)) as Sprite2D
			if icon == null:
				continue
			icon.position += Vector2(11.0, -7.0)
			moved_icon_positions[str(icon_name)] = icon.position
	root.add_child(reveal)

	await process_frame
	await process_frame

	var chest_closed := reveal.get_node_or_null("ChestGroup/ChestClosed") as Sprite2D
	var chest_open := reveal.get_node_or_null("ChestGroup/ChestOpen") as Sprite2D
	var chest_top := reveal.get_node_or_null("ChestGroup/ChestClosed/Chesttop") as Sprite2D
	var reward_anchor_offset := Vector2(12.0, -8.0)
	var reward_icon_offset := Vector2(-6.0, 5.0)
	var expected_host_position := moved_host_position + reward_anchor_offset
	reveal.set("reward_anchor_offset", reward_anchor_offset)
	reveal.set("reward_icon_offset", reward_icon_offset)
	if chest_closed == null:
		_fail("ChestClosed node is missing from BattleEndChestRewardReveal.")
	if chest_open == null:
		_fail("ChestOpen node is missing from BattleEndChestRewardReveal.")
	if chest_top == null:
		_fail("ChestClosed lid child Chesttop is missing from BattleEndChestRewardReveal.")
	if reward_host == null:
		_fail("RewardIconHost node is missing from BattleEndChestRewardReveal.")
	if reward_icon == null:
		_fail("RewardIcon coin node is missing from BattleEndChestRewardReveal.")
	if reward_host != null:
		for icon_name in authored_icon_names:
			var authored_icon := reward_host.get_node_or_null(str(icon_name)) as Sprite2D
			if authored_icon == null:
				_fail("%s node is missing from BattleEndChestRewardReveal." % str(icon_name))
			elif authored_icon.texture == null:
				_fail("%s texture is not assigned." % str(icon_name))
	if chest_closed != null and chest_closed.texture == null:
		_fail("ChestClosed texture is not assigned.")
	if chest_open != null and chest_open.texture == null:
		_fail("ChestOpen texture is not assigned.")
	if chest_top != null and chest_top.texture == null:
		_fail("Chesttop texture is not assigned.")

	if reveal.has_method("reset_sequence_state"):
		reveal.call("reset_sequence_state")
	elif reveal.has_method("_prepare_initial_state"):
		reveal.call("_prepare_initial_state")
	if chest_closed != null and not chest_closed.visible:
		_fail("ChestClosed should be visible in the initial closed state.")
	if chest_open != null and chest_open.visible:
		_fail("ChestOpen should be hidden in the initial closed state.")
	if reward_host != null and not _vectors_close(reward_host.position, expected_host_position):
		_fail("RewardIconHost did not keep its scene position plus reward_anchor_offset.")
	if reward_host != null:
		for icon_name in moved_icon_positions.keys():
			var icon := reward_host.get_node_or_null(str(icon_name)) as Sprite2D
			var expected_icon_position: Vector2 = (moved_icon_positions[icon_name] as Vector2) + reward_icon_offset
			if icon != null and not _vectors_close(icon.position, expected_icon_position):
				_fail("%s did not keep its scene position plus reward_icon_offset." % str(icon_name))

	if reveal.has_method("_play_chest_open"):
		if reveal.has_method("_apply_reward"):
			reveal.call("_apply_reward", {"grant_kind": "profile_counter", "profile_key": "gold", "amount": 100})
		await reveal.call("_play_chest_open")
		if chest_closed != null and chest_closed.visible:
			_fail("ChestClosed stayed visible after the chest-open reveal.")
		if chest_open != null and not chest_open.visible:
			_fail("ChestOpen did not become visible during the chest-open reveal.")
		if reward_host != null and not _vectors_close(reward_host.position, expected_host_position):
			_fail("RewardIconHost moved away from its configured reveal anchor.")
		var active_reward_icon := reveal.get("reward_icon") as Sprite2D
		if active_reward_icon == null or active_reward_icon.name != "RewardIcon coin":
			_fail("Gold reveal did not use the scene-authored coin reward icon.")
		elif not _vectors_close(active_reward_icon.position, (moved_icon_positions["RewardIcon coin"] as Vector2) + reward_icon_offset):
			_fail("Active coin reward icon did not finish at its configured reveal position.")

	var reward_examples: Array[Dictionary] = [
		{"reward": {"grant_kind": "profile_counter", "profile_key": "gold", "amount": 100}, "icon_name": "RewardIcon coin"},
		{"reward": {"grant_kind": "profile_counter", "profile_key": "gems", "amount": 2}, "icon_name": "RewardIcon gem"},
		{"reward": {"grant_kind": "profile_counter", "profile_key": "wine", "amount": 1}, "icon_name": "RewardIcon purple wine"},
		{"reward": {"grant_kind": "profile_counter", "profile_key": "battle_wine", "amount": 1}, "icon_name": "RewardIcon green wine"},
		{"reward": {"grant_kind": "profile_counter", "profile_key": "hell_wine", "amount": 1}, "icon_name": "RewardIcon red wine"},
		{"reward": {"grant_kind": "random_equipment", "preview_type_id": 1, "amount": 1}, "icon_name": "RewardIcon box"},
	]
	for example: Dictionary in reward_examples:
		var reward: Dictionary = example["reward"] as Dictionary
		var expected_icon_name := str(example["icon_name"])
		if reveal.has_method("_restore_defaults"):
			reveal.call("_restore_defaults")
		if reveal.has_method("_prepare_initial_state"):
			reveal.call("_prepare_initial_state")
		if reveal.has_method("_apply_reward"):
			reveal.call("_apply_reward", reward)
		var active_icon := reveal.get("reward_icon") as Sprite2D
		if active_icon == null:
			_fail("RewardIcon is missing after applying reward %s." % str(reward))
		elif active_icon.name != expected_icon_name:
			_fail("Reward %s used %s instead of %s." % [str(reward), active_icon.name, expected_icon_name])
		elif active_icon.texture == null:
			_fail("%s texture is missing after applying reward %s." % [expected_icon_name, str(reward)])
		if reward_host != null and not _vectors_close(reward_host.position, expected_host_position):
			_fail("RewardIconHost anchor changed while applying reward %s." % str(reward))
		if active_icon != null and moved_icon_positions.has(expected_icon_name):
			var expected_icon_position: Vector2 = (moved_icon_positions[expected_icon_name] as Vector2) + reward_icon_offset
			if not _vectors_close(active_icon.position, expected_icon_position):
				_fail("%s position changed while applying reward %s." % [expected_icon_name, str(reward)])

	reveal.queue_free()
	await process_frame

	if _failures.is_empty():
		print("CHEST_REWARD_REVEAL_ART_OK")
		quit(0)
		return

	for failure in _failures:
		push_error(failure)
	quit(1)


func _vectors_close(a: Vector2, b: Vector2, tolerance: float = 0.01) -> bool:
	return a.distance_to(b) <= tolerance


func _fail(message: String) -> void:
	_failures.append(message)
