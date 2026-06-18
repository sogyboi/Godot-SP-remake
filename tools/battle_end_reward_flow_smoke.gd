extends SceneTree

const CHEST_REWARD_REVEAL_SCENE := preload("res://scenes/BattleEndChestRewardReveal.tscn")
const BATTLE_REWARD_SEQUENCE_SCENE := preload("res://scenes/BattleRewardSequence.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")
const UI_BGM := preload("res://audio/ui_bgm.mp3")

var _failures: Array[String] = []
var _host: Node


func _initialize() -> void:
	_host = Node.new()
	_host.name = "BattleEndRewardFlowSmokeHost"
	root.add_child(_host)
	call_deferred("_run")


func _run() -> void:
	await _smoke_chest_reward_batch_summary()
	await _smoke_first_chest_waits_for_tap()
	await _smoke_equipment_reward_icon_uses_random_box()
	await _smoke_hold_open_all_reaches_summary()
	await _smoke_hold_release_does_not_skip()
	await _smoke_one_reward_hides_hold_button()
	await _smoke_hold_button_does_not_steal_normal_tap()
	await _smoke_reward_sequence_respects_profile_bgm_restore()
	await _smoke_reward_sequence_result_only()
	_smoke_detached_advance_input_is_safe()

	if _failures.is_empty():
		print("BATTLE_END_REWARD_FLOW_SMOKE_OK")
		await create_timer(1.0).timeout
		quit(0)
		return

	for failure in _failures:
		push_error(failure)
	await create_timer(1.0).timeout
	quit(1)


func _smoke_chest_reward_batch_summary() -> void:
	var reveal := CHEST_REWARD_REVEAL_SCENE.instantiate()
	_host.add_child(reveal)
	reveal.set("auto_play", false)
	reveal.set("click_to_continue", false)
	reveal.set("hold_seconds", 0.02)
	reveal.set("sequence_gap_seconds", 0.01)
	reveal.set("summary_hold_seconds", 0.02)
	reveal.set("show_summary_after_sequence", true)
	await process_frame

	reveal.call("play_rewards", [
		{
			"grant_kind": "profile_counter",
			"profile_key": "gold",
			"label": "Gold",
			"amount": 188,
			"source": "repeatable",
		},
		{
			"grant_kind": "profile_counter",
			"profile_key": "gems",
			"label": "Gems",
			"amount": 2,
			"source": "treasure",
		},
	])
	if reveal.has_signal("finished"):
		await reveal.finished
	else:
		_fail("BattleEndChestRewardReveal is missing finished signal.")

	var summary_lines := reveal.get_node_or_null("OpenedRewardsSummary/SummaryLinesLabel") as Label
	if summary_lines == null:
		_fail("BattleEndChestRewardReveal did not create its opened rewards summary label.")
	elif not summary_lines.text.contains("Gold") or not summary_lines.text.contains("Gems"):
		_fail("Opened rewards summary did not list the batch chest rewards.")
	if not _summary_shelf_contains(reveal, ["Gold", "Gems"]):
		_fail("Opened rewards shelf did not render the batch chest rewards.")
	if bool(reveal.visible):
		_fail("BattleEndChestRewardReveal should hide itself after the summary completes.")

	reveal.queue_free()
	await process_frame


func _smoke_first_chest_waits_for_tap() -> void:
	var previous_time_scale := Engine.time_scale
	Engine.time_scale = 8.0
	var reveal := CHEST_REWARD_REVEAL_SCENE.instantiate()
	_host.add_child(reveal)
	reveal.set("auto_play", false)
	reveal.set("click_to_continue", true)
	reveal.set("hold_to_open_all_seconds", 0.02)
	reveal.set("open_all_burst_seconds", 0.2)
	reveal.set("sequence_gap_seconds", 0.01)
	reveal.set("show_summary_after_sequence", true)
	await process_frame

	reveal.call("play_rewards", [_reward("gold", "Gold", 188)])

	if not await _wait_for_closed_chest_prompt(reveal, 90):
		_fail("First chest did not stop on a closed tap-to-open prompt.")
		reveal.queue_free()
		await process_frame
		Engine.time_scale = previous_time_scale
		return

	var chest_open := reveal.get_node_or_null("ChestGroup/ChestOpen") as Sprite2D
	if chest_open != null and chest_open.visible:
		_fail("First chest opened before the player tapped.")

	_press_reveal_advance(reveal)
	if not await _wait_for_reward_panel(reveal, 180):
		_fail("First chest did not open after tap-to-open input.")
		reveal.queue_free()
		await process_frame
		Engine.time_scale = previous_time_scale
		return
	if not _chest_light_rays_active(reveal):
		_fail("Chest open did not spawn light rays.")

	_press_reveal_advance(reveal)
	if not await _wait_for_summary_text(reveal, ["Gold"], 180):
		_fail("Single chest reward did not reach summary after normal tap-through.")
		reveal.queue_free()
		await process_frame
		Engine.time_scale = previous_time_scale
		return

	_press_reveal_advance(reveal)
	if not await _wait_for_reveal_finished(reveal, 120):
		_fail("Single chest summary did not finish after tap advance.")

	reveal.queue_free()
	await process_frame
	Engine.time_scale = previous_time_scale


func _smoke_equipment_reward_icon_uses_random_box() -> void:
	var reveal := CHEST_REWARD_REVEAL_SCENE.instantiate()
	_host.add_child(reveal)
	await process_frame

	var icon_info := reveal.call("_reward_icon_info", {
		"grant_kind": "equipment_item",
		"item_id": 1,
		"amount": 1,
	}, {"kind": "EQUIPMENT", "name": "Wooden Sword"}) as Dictionary
	var box_info := reveal.call("_reward_icon_info", {
		"grant_kind": "profile_counter",
		"profile_key": "random_box",
		"label": "Random Box",
		"amount": 1,
	}, {"kind": "ITEM", "name": "Random Box"}) as Dictionary
	var super_box_info := reveal.call("_reward_icon_info", {
		"grant_kind": "profile_counter",
		"profile_key": "super_random_box",
		"label": "Super Random Box",
		"amount": 1,
	}, {"kind": "ITEM", "name": "Super Random Box"}) as Dictionary
	var texture := icon_info.get("texture", null) as Texture2D
	var box_texture := box_info.get("texture", null) as Texture2D
	if texture == null:
		_fail("Equipment reward icon did not resolve a texture.")
	elif box_texture == null:
		_fail("Random box reward icon did not resolve a comparison texture.")
	elif not (texture is AtlasTexture) or not (box_texture is AtlasTexture):
		_fail("Equipment reward icon should use the atlas random-box reward texture.")
	else:
		var equipment_atlas := texture as AtlasTexture
		var random_box_atlas := box_texture as AtlasTexture
		if equipment_atlas.atlas != random_box_atlas.atlas or equipment_atlas.region != random_box_atlas.region:
			_fail("Equipment reward icon should use the same atlas region as the random box.")
	var box_offset: Vector2 = box_info.get("center_offset", Vector2.ZERO)
	var equipment_offset: Vector2 = icon_info.get("center_offset", Vector2.ZERO)
	var super_box_offset: Vector2 = super_box_info.get("center_offset", Vector2.ZERO)
	if box_offset == Vector2.ZERO:
		_fail("Random box reward summary icon should carry a small centering offset.")
	if equipment_offset != box_offset:
		_fail("Equipment reward summary icon should reuse the random-box centering offset.")
	if super_box_offset == Vector2.ZERO:
		_fail("Super Random Box reward summary icon should carry a small centering offset.")
	if absf(box_offset.x) > 6.0 or absf(box_offset.y) > 6.0 or absf(super_box_offset.x) > 6.0 or absf(super_box_offset.y) > 6.0:
		_fail("Reward summary box icon centering offsets should stay small and local.")

	var card_size := Vector2(110.0, 104.0)
	var base_icon_center := Vector2(card_size.x * 0.5, 39.0)
	var box_card := reveal.call("_make_summary_reward_card", {
		"grant_kind": "profile_counter",
		"profile_key": "random_box",
		"label": "Random Box",
		"amount": 1,
	}, 0, card_size) as Control
	if box_card == null:
		_fail("Random box summary reward card was not created.")
	else:
		var box_icon := box_card.get_node_or_null("RewardIcon") as Sprite2D
		if box_icon == null:
			_fail("Random box summary reward card did not render its icon.")
		elif not box_icon.position.is_equal_approx(base_icon_center + box_offset):
			_fail("Random box summary reward icon did not apply its local centering offset.")
		box_card.free()

	var gold_card := reveal.call("_make_summary_reward_card", _reward("gold", "Gold", 1), 1, card_size) as Control
	if gold_card == null:
		_fail("Gold summary reward card was not created.")
	else:
		var gold_icon := gold_card.get_node_or_null("RewardIcon") as Sprite2D
		if gold_icon == null:
			_fail("Gold summary reward card did not render its icon.")
		elif not gold_icon.position.is_equal_approx(base_icon_center):
			_fail("Gold summary reward icon should not inherit the random-box centering offset.")
		gold_card.free()

	reveal.queue_free()
	await process_frame


func _smoke_hold_open_all_reaches_summary() -> void:
	var previous_time_scale := Engine.time_scale
	Engine.time_scale = 8.0
	var reveal := CHEST_REWARD_REVEAL_SCENE.instantiate()
	_host.add_child(reveal)
	reveal.set("auto_play", false)
	reveal.set("click_to_continue", true)
	reveal.set("hold_to_open_all_seconds", 0.02)
	reveal.set("open_all_burst_seconds", 0.2)
	reveal.set("sequence_gap_seconds", 0.01)
	reveal.set("summary_hold_seconds", 0.02)
	reveal.set("show_summary_after_sequence", true)
	await process_frame

	reveal.call("play_rewards", [
		_reward("gold", "Gold", 188),
		_equipment_reward(1, "Wooden Sword"),
		_reward("gems", "Gems", 2),
		_reward("battle_wine", "Battle Wine", 1),
		_reward("gold_ticket", "Gold Ticket", 1),
	])

	if not await _wait_for_hold_button(reveal, 180):
		_fail("Hold-to-open-all button did not appear while 2+ rewards remained.")
		reveal.queue_free()
		await process_frame
		Engine.time_scale = previous_time_scale
		return

	_press_hold_button(reveal, true)
	await _wait_frames(16)

	if not await _wait_for_summary_text(reveal, ["Gold", "Wooden Sword", "Gems", "Battle Wine", "Gold Ticket"], 240):
		_fail("Hold-to-open-all did not collect every remaining reward into the summary.")
		reveal.queue_free()
		await process_frame
		Engine.time_scale = previous_time_scale
		return
	if not _summary_shelf_contains(reveal, ["Gold", "Wooden", "Gems", "Battle", "Gold Ticket"]):
		_fail("Hold-to-open-all did not render rewards into the summary shelf.")

	_press_reveal_advance(reveal)
	if not await _wait_for_reveal_finished(reveal, 120):
		_fail("Hold-to-open-all summary did not finish after tap advance.")
	if bool(reveal.visible):
		_fail("Hold-to-open-all reveal should hide itself after summary advance.")

	reveal.queue_free()
	await process_frame
	Engine.time_scale = previous_time_scale


func _smoke_hold_release_does_not_skip() -> void:
	var reveal := CHEST_REWARD_REVEAL_SCENE.instantiate()
	_host.add_child(reveal)
	reveal.set("click_to_continue", true)
	reveal.set("hold_to_open_all_seconds", 0.25)
	await process_frame

	reveal.set("_awaiting_advance", true)
	reveal.call("_configure_hold_open_all_button", [_reward("gold", "Gold", 1), _reward("gems", "Gems", 1)])
	_press_hold_button(reveal, true)
	await process_frame
	_press_hold_button(reveal, false)

	if bool(reveal.get("_open_all_requested")):
		_fail("Releasing hold-to-open-all early should not request open-all.")
	if not bool(reveal.get("_awaiting_advance")):
		_fail("Releasing hold-to-open-all early should keep the reward waiting for input.")
	var button := reveal.get_node_or_null("HoldToOpenAllButton") as Button
	var ring := button.get_node_or_null("HoldProgressRing") if button != null else null
	if ring != null and float(ring.get("progress")) > 0.01:
		_fail("Hold-to-open-all progress did not reset after early release.")

	reveal.queue_free()
	await process_frame


func _smoke_one_reward_hides_hold_button() -> void:
	var reveal := CHEST_REWARD_REVEAL_SCENE.instantiate()
	_host.add_child(reveal)
	reveal.set("click_to_continue", true)
	await process_frame

	reveal.set("_awaiting_advance", true)
	reveal.call("_configure_hold_open_all_button", [_reward("gold", "Gold", 1)])
	var button := reveal.get_node_or_null("HoldToOpenAllButton") as Button
	if button != null and button.visible:
		_fail("Hold-to-open-all button should stay hidden when fewer than 2 rewards remain.")

	reveal.queue_free()
	await process_frame


func _smoke_reward_sequence_respects_profile_bgm_restore() -> void:
	var state := _create_isolated_game_state()
	var profile: Dictionary = state.get_player_profile_snapshot()
	profile["music_enabled"] = true
	profile["music_volume"] = 0.08
	state.set("player_profile", profile)
	var expected_volume := float(state.get_music_volume_db(-6.0)) if state.has_method("get_music_volume_db") else -27.94
	state.ensure_menu_bgm(UI_BGM, -6.0, "Master")
	var player := state.get("menu_bgm_player") as AudioStreamPlayer
	if player == null:
		_fail("GameState did not create a shared BGM player for reward-sequence volume restore.")
		state.queue_free()
		await process_frame
		return

	var sequence := BATTLE_REWARD_SEQUENCE_SCENE.instantiate()
	_host.add_child(sequence)
	await process_frame
	sequence.call("_duck_menu_bgm_for_sequence")
	await process_frame
	sequence.call("_restore_menu_bgm_after_sequence")
	await _wait_frames(40)

	if absf(player.volume_db - expected_volume) > 0.75:
		_fail("Reward sequence restored menu BGM to %.2f dB instead of saved profile volume %.2f dB." % [player.volume_db, expected_volume])

	sequence.queue_free()
	state.stop_menu_bgm()
	state.queue_free()
	await process_frame


func _smoke_hold_button_does_not_steal_normal_tap() -> void:
	var reveal := CHEST_REWARD_REVEAL_SCENE.instantiate()
	_host.add_child(reveal)
	reveal.set("click_to_continue", true)
	await process_frame

	reveal.set("_awaiting_advance", true)
	reveal.call("_configure_hold_open_all_button", [_reward("gold", "Gold", 1), _reward("gems", "Gems", 1)])
	_press_reveal_advance(reveal)
	if bool(reveal.get("_awaiting_advance")):
		_fail("Normal tap outside hold-to-open-all button should still advance.")
	if bool(reveal.get("_open_all_requested")):
		_fail("Normal tap outside hold-to-open-all button should not request open-all.")

	reveal.queue_free()
	await process_frame


func _smoke_reward_sequence_result_only() -> void:
	var sequence := BATTLE_REWARD_SEQUENCE_SCENE.instantiate()
	sequence.set("auto_play", false)
	sequence.set("result_hold_seconds", 0.02)
	_host.add_child(sequence)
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
	if banner == null or not banner.visible:
		_fail("BattleRewardSequence did not show the leader EXP face_battle banner.")
	else:
		var portrait := banner.get_node_or_null("LeaderFaceBattlePortrait")
		if portrait == null or not portrait.has_method("debug_crop_set") or str(portrait.call("debug_crop_set")) != "face_battle":
			_fail("BattleRewardSequence leader banner did not use face_battle crop.")
	var reward_card_back := sequence.get_node_or_null("RewardLayer/CardOpenSequence/RewardCardGroup/RewardCardHoverHost/CardBack") as TextureRect
	if reward_card_back != null and reward_card_back.has_method("debug_crop_set"):
		_fail("BattleRewardSequence reward card path should remain full card art, not CardFacePortrait.")
	if not sequence.has_signal("sequence_finished"):
		_fail("BattleRewardSequence is missing sequence_finished signal.")
	elif not await _wait_for_sequence_idle(sequence, 120):
		_fail("BattleRewardSequence result-only sequence did not finish.")

	var result_layer := sequence.get_node_or_null("ResultLayer") as CanvasItem
	if result_layer != null and result_layer.visible:
		_fail("BattleRewardSequence result layer stayed visible after a no-reward sequence.")

	sequence.queue_free()
	await process_frame


func _smoke_detached_advance_input_is_safe() -> void:
	var reveal := CHEST_REWARD_REVEAL_SCENE.instantiate()
	reveal.set("_awaiting_advance", true)
	var event := InputEventMouseButton.new()
	event.pressed = true
	reveal.call("_input", event)
	if bool(reveal.get("_awaiting_advance")):
		_fail("BattleEndChestRewardReveal detached advance input did not clear awaiting state.")
	reveal.queue_free()


func _reward(profile_key: String, label: String, amount: int) -> Dictionary:
	return {
		"grant_kind": "profile_counter",
		"profile_key": profile_key,
		"label": label,
		"amount": amount,
		"source": "smoke",
	}


func _equipment_reward(item_id: int, label: String) -> Dictionary:
	return {
		"grant_kind": "equipment_item",
		"item_id": item_id,
		"label": label,
		"amount": 1,
		"source": "smoke",
	}


func _wait_frames(frame_count: int) -> void:
	for _frame_index in range(frame_count):
		await process_frame


func _wait_for_hold_button(reveal: Node, max_frames: int) -> bool:
	for _frame_index in range(max_frames):
		await process_frame
		var button := reveal.get_node_or_null("HoldToOpenAllButton") as Button
		if button != null and button.visible and not button.disabled:
			return true
	return false


func _wait_for_closed_chest_prompt(reveal: Node, max_frames: int) -> bool:
	for _frame_index in range(max_frames):
		await process_frame
		var prompt := reveal.get_node_or_null("ContinuePrompt") as Label
		var chest_closed := reveal.get_node_or_null("ChestGroup/ChestClosed") as Sprite2D
		var chest_open := reveal.get_node_or_null("ChestGroup/ChestOpen") as Sprite2D
		if prompt == null or chest_closed == null or chest_open == null:
			continue
		if bool(reveal.visible) and bool(reveal.get("_awaiting_advance")) and prompt.text == "Tap to open" and chest_closed.visible and not chest_open.visible:
			return true
	return false


func _wait_for_reward_panel(reveal: Node, max_frames: int) -> bool:
	for _frame_index in range(max_frames):
		await process_frame
		var panel := reveal.get_node_or_null("RewardPanel") as Control
		var chest_open := reveal.get_node_or_null("ChestGroup/ChestOpen") as Sprite2D
		if panel != null and chest_open != null and panel.visible and chest_open.visible and bool(reveal.get("_awaiting_advance")):
			return true
	return false


func _wait_for_summary_text(reveal: Node, expected_parts: Array, max_frames: int) -> bool:
	for _frame_index in range(max_frames):
		await process_frame
		var summary_lines := reveal.get_node_or_null("OpenedRewardsSummary/SummaryLinesLabel") as Label
		var summary_panel := reveal.get_node_or_null("OpenedRewardsSummary") as Control
		if summary_lines == null or summary_panel == null or not summary_panel.visible:
			continue
		var text := summary_lines.text
		var found_all := true
		for expected in expected_parts:
			if not text.contains(expected):
				found_all = false
				break
		if found_all and bool(reveal.get("_awaiting_advance")):
			return true
	return false


func _wait_for_reveal_finished(reveal: Node, max_frames: int) -> bool:
	for _frame_index in range(max_frames):
		await process_frame
		if not bool(reveal.get("_running")) and not bool(reveal.visible):
			return true
	return false


func _wait_for_sequence_idle(sequence: Node, max_frames: int) -> bool:
	for _frame_index in range(max_frames):
		await process_frame
		if not bool(sequence.get("_running")):
			return true
	return false


func _summary_shelf_contains(reveal: Node, expected_parts: Array) -> bool:
	var host := reveal.get_node_or_null("OpenedRewardsShelf/ShelfCardsHost") as Control
	if host == null:
		return false
	var text_parts: PackedStringArray = []
	for card in host.get_children():
		if not (card is Control):
			continue
		for child in card.get_children():
			if child is Label:
				text_parts.append((child as Label).text)
	var shelf_text := "\n".join(text_parts)
	for expected in expected_parts:
		if not shelf_text.contains(str(expected)):
			return false
	return true


func _chest_light_rays_active(reveal: Node) -> bool:
	var rays := reveal.get_node_or_null("ChestGroup/ChestLightRays") as Node2D
	return rays != null and rays.get_child_count() >= 3


func _press_reveal_advance(reveal: Node) -> void:
	var event := InputEventMouseButton.new()
	event.pressed = true
	event.position = Vector2(320.0, 1014.0)
	reveal.call("_input", event)


func _press_hold_button(reveal: Node, pressed: bool) -> void:
	var button := reveal.get_node_or_null("HoldToOpenAllButton") as Button
	if button == null:
		return
	var event := InputEventMouseButton.new()
	event.pressed = pressed
	event.position = button.global_position + button.size * 0.5
	reveal.call("_input", event)


func _create_isolated_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		root.remove_child(existing)
		existing.queue_free()
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta("codex_disable_persistence", true)
	root.add_child(state)
	return state


func _fail(message: String) -> void:
	_failures.append(message)
