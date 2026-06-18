extends SceneTree

const RouletteScene := preload("res://scenes/RouletteSpinScene.tscn")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene := RouletteScene.instantiate()
	root.add_child(scene)
	await process_frame

	_check_weighted_roll_reachability(scene)
	_check_native_result_rows(scene)
	_check_reward_visual_mapping(scene)
	await _check_forced_gold_result_popup(scene)

	if is_instance_valid(scene):
		scene.queue_free()
	await process_frame

	if _failures.is_empty():
		print("ROULETTE_SPIN_RANDOMIZATION_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("ROULETTE_SPIN_RANDOMIZATION_SMOKE_FAIL")
	quit(1)


func _check_weighted_roll_reachability(scene: Node) -> void:
	var seen := {}
	for index in range(14):
		var picked := int(scene.call("debug_pick_reward_for_weight_position", (float(index) + 0.5) / 14.0))
		seen[picked] = true
	for number in range(1, 15):
		if not seen.has(number):
			_fail("Offline weighted picker did not expose reward number %d." % number)


func _check_native_result_rows(scene: Node) -> void:
	for number in range(1, 15):
		var row_variant: Variant = scene.call("debug_result_row_for_number", number)
		if typeof(row_variant) != TYPE_ARRAY:
			_fail("Reward number %d did not return a result row." % number)
			continue
		var row := row_variant as Array
		if row.size() != 3:
			_fail("Reward number %d returned %d reel entries instead of 3." % [number, row.size()])
			continue
		if number <= 7:
			for item_variant in row:
				if int(item_variant) != number:
					_fail("Reward number %d should be triple %d but returned %s." % [number, number, str(row)])
		else:
			var pair_item := number - 7
			if int(row[0]) != pair_item or int(row[1]) != pair_item:
				_fail("Reward number %d should begin with pair %d but returned %s." % [number, pair_item, str(row)])
			var third_item := int(row[2])
			if third_item < 1 or third_item > 7:
				_fail("Reward number %d returned invalid third item %d." % [number, third_item])
			if third_item == pair_item:
				_fail("Reward number %d near-miss third item matched the pair: %s." % [number, str(row)])


func _check_reward_visual_mapping(scene: Node) -> void:
	var expected := {
		1: "item_icon:rewardicon_gem.png",
		2: "item_icon:rewardicon_gold.png",
		3: "item_icon:rewardicon_key_1.png",
		4: "item_icon:rewardicon_battlewine.png",
		5: "item_icon:rewardicon_hellwine.png",
		6: "item_icon:rewardicon_randombox.png",
		7: "item_icon:rewardicon_attendanceticket.png",
	}
	for number_variant: Variant in expected.keys():
		var number := int(number_variant)
		var actual_key := str(scene.call("debug_reward_icon_key_for_number", number))
		if actual_key != str(expected[number_variant]):
			_fail("Reward number %d should use %s but used %s." % [number, str(expected[number_variant]), actual_key])


func _check_forced_gold_result_popup(scene: Node) -> void:
	var amount := int(scene.call("debug_reward_amount_for_number", 2))
	scene.call("debug_set_reward", 2, amount, false)
	scene.call("debug_force_result")
	await process_frame
	var popup := scene.find_child("ResultPopup", true, false) as Control
	if popup == null:
		_fail("Forced gold result did not open the result popup.")
		return
	var reward_name := popup.get_node_or_null("RewardName") as Label
	var reward_amount := popup.get_node_or_null("RewardAmount") as Label
	var reward_icon := popup.get_node_or_null("RewardIcon") as TextureRect
	if reward_name == null or reward_name.text.strip_edges().to_upper() != "GOLD":
		_fail("Forced reward 2 result popup did not label the reward as GOLD.")
	if reward_amount == null or reward_amount.text.strip_edges() != "X 2500":
		_fail("Forced reward 2 result popup did not show X 2500.")
	if reward_icon == null or str(scene.call("debug_reward_icon_key_for_number", 2)) != "item_icon:rewardicon_gold.png":
		_fail("Forced reward 2 result popup did not use the gold icon mapping.")


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)
