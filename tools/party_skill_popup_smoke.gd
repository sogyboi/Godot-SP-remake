extends SceneTree

const BattleScene := preload("res://scenes/battlescene.tscn")
const QuestCampaignCatalogScript := preload("res://scripts/quest_campaign_catalog.gd")

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var config := QuestCampaignCatalogScript.build_battle_config("land1", 1, 0, 1, true)
	config["party_payload"] = _test_party_payload()
	config["preview_overlay"] = {"enabled": false}

	var battle := BattleScene.instantiate()
	battle.configure_embedded_preview(config)
	battle.set("visual_capture_mode", true)
	root.add_child(battle)
	await process_frame
	await process_frame

	battle.set("battle_state", 0)
	_check_initial_skill_state(battle)
	await _check_open_from_party_tap(battle)
	await _check_disabled_skill_button(battle)
	await _check_swap_to_another_unit(battle)
	await _check_board_input_blocked_while_open(battle)
	await _check_outside_tap_closes(battle)

	await _cleanup_battle(battle)

	if _failures.is_empty():
		print("PARTY_SKILL_POPUP_SMOKE_OK")
		quit(0)
		return

	print("PARTY_SKILL_POPUP_SMOKE_FAIL")
	for failure in _failures:
		push_error(failure)
	quit(1)


func _test_party_payload() -> Dictionary:
	return {
		"max_health": 4200,
		"attacks": {
			"red": 188,
			"blue": 132,
			"green": 124,
			"yellow": 116,
		},
		"names": {
			"red": "Lancer",
			"blue": "Conjurer",
			"green": "Ranger",
			"yellow": "Assassin",
		},
		"cards": [
			_test_card(85, "Lancer", "red", 188, 2200, 14, 3),
			_test_card(89, "Conjurer", "blue", 132, 2400, 3, 3),
			_test_card(81, "Ranger", "green", 124, 1900, 18, 5),
			_test_card(101, "Assassin", "yellow", 116, 1800, 17, 3),
		],
	}


func _test_card(catalog_id: int, card_name: String, color: String, atk: int, hp: int, active_skill_id: int, active_skill_turns: int) -> Dictionary:
	return {
		"id": catalog_id,
		"catalog_id": catalog_id,
		"asset_id": catalog_id,
		"name": card_name,
		"rarity": "R",
		"class": "warrior",
		"color": color,
		"atk": atk,
		"hp": hp,
		"cost": 1,
		"battle_attack": atk,
		"battle_health": hp,
		"active_skill_id": active_skill_id,
		"active_skill_turns": active_skill_turns,
	}


func _check_initial_skill_state(battle: Node) -> void:
	var states: Array = battle.get("party_skill_states")
	if states.size() != 4:
		_fail("Expected 4 party skill states, got %d." % states.size())
		return
	for index in states.size():
		var state: Dictionary = states[index]
		if _as_bool(state.get("ready", true)):
			_fail("Skill state %d should start not-ready." % index)
		if _as_bool(state.get("used", true)):
			_fail("Skill state %d should start unused." % index)
		if int(state.get("active_skill_id", 0)) <= 0:
			_fail("Skill state %d did not receive active_skill_id." % index)
		if int(state.get("cooldown", 0)) <= 0:
			_fail("Skill state %d should start with a cooldown." % index)


func _check_open_from_party_tap(battle: Node) -> void:
	var point := _party_point(battle, 0)
	battle.call("_handle_player_pointer_pressed", point)
	await process_frame
	var root_control := battle.get("party_skill_popup_root") as Control
	if root_control == null or not root_control.visible:
		_fail("Party skill popup did not open from a party-unit tap.")
		return
	var name_label := battle.get("party_skill_popup_name_label") as Label
	if name_label == null or name_label.text != "Lancer":
		_fail("Party skill popup expected Lancer, got '%s'." % (name_label.text if name_label != null else "<null>"))
	var detail_label := battle.get("party_skill_popup_detail_label") as Label
	if detail_label == null or not detail_label.text.contains("changes up to"):
		_fail("Party skill popup did not explain Lancer's OG color-change active skill.")
	var portrait: Object = battle.get("party_skill_popup_card_art") as Object
	if portrait == null or not portrait.has_method("debug_crop_set") or str(portrait.call("debug_crop_set")) != "face_battle":
		_fail("Party skill popup did not render the card portrait with face_battle.")


func _check_disabled_skill_button(battle: Node) -> void:
	var state_before := int(battle.get("battle_state"))
	await battle.call("_request_party_skill_use", 0)
	await process_frame
	var button := battle.get("party_skill_popup_button") as Button
	if button == null:
		_fail("Party skill button was not created.")
		return
	if not button.disabled:
		_fail("Party skill button should be disabled in skeleton v1.")
	if button.text != "SKILL 3":
		_fail("Expected disabled button label SKILL 3, got '%s'." % button.text)
	if int(battle.get("battle_state")) != state_before:
		_fail("Disabled skill request changed battle_state.")


func _check_swap_to_another_unit(battle: Node) -> void:
	battle.call("_handle_player_pointer_pressed", _party_point(battle, 1))
	await process_frame
	var name_label := battle.get("party_skill_popup_name_label") as Label
	if name_label == null or name_label.text != "Conjurer":
		_fail("Tapping another party unit did not swap popup content to Conjurer.")
	if int(battle.get("party_skill_popup_selected_slot")) != 1:
		_fail("Popup selected slot did not update to 1.")


func _check_board_input_blocked_while_open(battle: Node) -> void:
	if not _popup_visible(battle):
		battle.call("_show_party_skill_popup", 1)
		await process_frame
	var board_slots: Array = battle.get("board_slots")
	if board_slots.is_empty():
		_fail("Battle board slots were not initialized.")
		return
	battle.call("_handle_player_pointer_pressed", board_slots[0])
	await process_frame
	var selected_path: Array = battle.get("selected_path")
	if not selected_path.is_empty():
		_fail("Board link started while party skill popup was open.")


func _check_outside_tap_closes(battle: Node) -> void:
	if not _popup_visible(battle):
		battle.call("_show_party_skill_popup", 0)
		await process_frame
	battle.call("_handle_player_pointer_pressed", Vector2(620.0, 120.0))
	await process_frame
	if _popup_visible(battle):
		_fail("Tapping outside the party skill popup did not close it.")


func _party_point(battle: Node, slot_index: int) -> Vector2:
	var nodes: Array = battle.get("party_slot_nodes")
	if slot_index < 0 or slot_index >= nodes.size():
		return Vector2.ZERO
	var node := nodes[slot_index] as Sprite2D
	return node.global_position if node != null else Vector2.ZERO


func _popup_visible(battle: Node) -> bool:
	var popup := battle.get("party_skill_popup_root") as Control
	return popup != null and popup.visible


func _as_bool(value: Variant) -> bool:
	return value if value is bool else bool(value)


func _cleanup_battle(battle: Node) -> void:
	if battle == null or not is_instance_valid(battle):
		return
	if battle.is_inside_tree():
		root.remove_child(battle)
	battle.free()
	await process_frame
	await process_frame


func _fail(message: String) -> void:
	_failures.append(message)
