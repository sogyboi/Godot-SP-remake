extends SceneTree

const BattleScene := preload("res://scenes/battlescene.tscn")

const OG_USED_SKILL_COOLDOWN_SENTINEL := 10000

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var battle := BattleScene.instantiate()
	battle.configure_embedded_preview(_active_skill_test_config())
	root.add_child(battle)
	await process_frame
	await process_frame

	battle.set("battle_state", 0)
	_force_basic_board(battle)
	_check_initial_cooldowns(battle)
	_check_popup_ready_badge_and_detail(battle)
	await _check_free_all_attack_use(battle)
	await _check_single_attack_use(battle)
	await _check_heal_use(battle)
	await _check_board_skill_uses(battle)
	await _check_no_target_skills_do_not_consume(battle)

	await _cleanup_battle(battle)

	if _failures.is_empty():
		print("ACTIVE_PARTY_SKILL_SMOKE_OK")
		quit(0)
		return

	print("ACTIVE_PARTY_SKILL_SMOKE_FAIL")
	for failure in _failures:
		push_error(failure)
	quit(1)


func _active_skill_test_config() -> Dictionary:
	return {
		"preview_overlay": {"enabled": false},
		"use_legacy_random_chests": false,
		"party_payload": {
			"max_health": 4000,
			"attacks": {"red": 100, "blue": 120, "green": 140, "yellow": 160},
			"names": {"red": "All", "blue": "Heal", "green": "Board", "yellow": "Strike"},
			"cards": [
				_test_card(93, "All", "red", 100, 1000, 2, 3, []),
				_test_card(141, "Heal", "blue", 120, 1000, 9, 2, []),
				_test_card(129, "Board", "green", 140, 1000, 1, 7, [_effect("party_atk_percent", 0.1)]),
				_test_card(85, "Strike", "yellow", 160, 1000, 13, 3, []),
			],
		},
		"stages": [[
			{"name": "Target A", "max_health": 10000, "health": 10000, "damage": 100, "timer": 3, "weakness": 0, "monster_id": 1},
			{"name": "Target B", "max_health": 10000, "health": 10000, "damage": 100, "timer": 4, "weakness": 0, "monster_id": 2},
		]],
	}


func _test_card(catalog_id: int, card_name: String, color: String, atk: int, hp: int, active_skill_id: int, active_skill_turns: int, effects: Array) -> Dictionary:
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
		"passive_effects": effects,
	}


func _effect(family: String, value: float) -> Dictionary:
	return {
		"family": family,
		"label": family.capitalize(),
		"value": value,
		"chance": 1.0,
		"source_key": 1,
		"deferred": false,
	}


func _check_initial_cooldowns(battle: Node) -> void:
	var states: Array = battle.get("party_skill_states")
	if states.size() != 4:
		_fail("Expected 4 active skill states, got %d." % states.size())
		return
	for index in states.size():
		var state: Dictionary = states[index]
		if int(state.get("active_skill_id", 0)) <= 0:
			_fail("Slot %d has no active_skill_id." % index)
		if bool(state.get("ready", true)):
			_fail("Slot %d should start unready." % index)
		if int(state.get("cooldown", 0)) != int(state.get("active_skill_turns", -1)):
			_fail("Slot %d cooldown did not start at active_skill_turns." % index)


func _check_popup_ready_badge_and_detail(battle: Node) -> void:
	_force_ready(battle, 2, 1, 7)
	battle.call("_show_party_skill_popup", 2)
	var button := battle.get("party_skill_popup_button") as Button
	if button == null or button.disabled or button.text != "SKILL":
		_fail("Ready active skill should enable SKILL button.")
	var skill_label := battle.get("party_skill_popup_skill_label") as Label
	if skill_label == null or not skill_label.text.contains("COLOR CHANGE"):
		_fail("Popup did not show active skill name for color change.")
	var detail_label := battle.get("party_skill_popup_detail_label") as Label
	if detail_label == null or not detail_label.text.contains("Active:") or not detail_label.text.contains("Passive:"):
		_fail("Popup did not show both active and passive detail.")
	var badges: Array = battle.get("party_skill_ready_badges")
	if badges.size() <= 2 or badges[2] == null or not (badges[2] as Label).visible:
		_fail("Ready badge was not visible for charged skill.")


func _check_free_all_attack_use(battle: Node) -> void:
	_force_ready(battle, 0, 2, 3)
	var before_timers := _enemy_timers(battle)
	var before_health := _enemy_health(battle)
	await battle.call("_request_party_skill_use", 0)
	var after_health := _enemy_health(battle)
	if after_health[0] >= before_health[0] or after_health[1] >= before_health[1]:
		_fail("All-enemy attack did not damage every enemy.")
	if _enemy_timers(battle) != before_timers:
		_fail("Free active skill advanced enemy timers.")
	if int(battle.get("battle_state")) != 0:
		_fail("Free active skill did not return to PLAYER_INPUT.")
	var used_state := _state_for_slot(battle, 0)
	if bool(used_state.get("ready", true)) or not bool(used_state.get("used", false)) or int(used_state.get("cooldown", 0)) != OG_USED_SKILL_COOLDOWN_SENTINEL:
		_fail("Used all-attack skill did not enter the OG one-use lockout.")
	_tick_skill_turns(battle, 3)
	used_state = _state_for_slot(battle, 0)
	if bool(used_state.get("ready", false)) or int(used_state.get("cooldown", 0)) <= int(used_state.get("active_skill_turns", 0)):
		_fail("Used all-attack skill recharged inside the same battle; OG keeps it spent.")
	var callout := battle.get("party_skill_ability_callout_root") as Control
	if callout == null or not callout.visible:
		_fail("Successful active skill did not show the ability callout.")
	else:
		var portrait := callout.find_child("Portrait", true, false)
		if portrait == null or not portrait.has_method("debug_crop_set") or str(portrait.call("debug_crop_set")) != "face_battle":
			_fail("Active skill callout did not use face_battle portrait crop.")


func _check_single_attack_use(battle: Node) -> void:
	_force_ready(battle, 3, 13, 3)
	battle.set("targeted_enemy_index", 1)
	var before := _enemy_health(battle)
	await battle.call("_request_party_skill_use", 3)
	var after := _enemy_health(battle)
	if after[1] >= before[1]:
		_fail("Single-target attack did not damage selected enemy.")
	if after[0] != before[0]:
		_fail("Single-target attack damaged the wrong enemy.")


func _check_heal_use(battle: Node) -> void:
	_force_ready(battle, 1, 9, 2)
	battle.set("party_health", 1000)
	await battle.call("_request_party_skill_use", 1)
	if int(battle.get("party_health")) <= 1000:
		_fail("Heal skill did not restore party HP.")


func _check_board_skill_uses(battle: Node) -> void:
	_force_basic_board(battle)
	_force_ready(battle, 2, 1, 7)
	await battle.call("_request_party_skill_use", 2)
	if _count_kind(battle, "green") < 5:
		_fail("Color change did not create expected green tiles.")

	_force_basic_board(battle)
	_force_ready(battle, 2, 10, 5)
	await battle.call("_request_party_skill_use", 2)
	if _count_basic_tiles(battle) <= 0:
		_fail("Shuffle removed basic tiles unexpectedly.")

	_force_basic_board(battle)
	_force_ready(battle, 2, 25, 5)
	await battle.call("_request_party_skill_use", 2)
	if _count_kind(battle, "rainbow") > 0:
		_fail("Boosted shuffle created rainbow, but OG skill 25 is a reshuffle prompt.")
	if _count_basic_tiles(battle) <= 0:
		_fail("Boosted shuffle removed basic tiles unexpectedly.")

	for probe in [
		{"id": 11, "kind": "sword", "powered": false, "min": 3},
		{"id": 21, "kind": "arrow", "powered": true, "min": 1},
		{"id": 26, "kind": "hammer", "powered": false, "min": 1},
		{"id": 36, "kind": "bomb", "powered": false, "min": 3},
		{"id": 37, "kind": "arrow", "powered": false, "min": 3},
		{"id": 38, "kind": "potion", "powered": false, "min": 3},
		{"id": 39, "kind": "", "powered": false, "min": 3},
		{"id": 40, "kind": "", "powered": true, "min": 2},
		{"id": 32, "kind": "paint", "powered": false, "min": 2},
	]:
		_force_basic_board(battle)
		_force_ready(battle, 2, int(probe["id"]), 3)
		await battle.call("_request_party_skill_use", 2)
		if str(probe["kind"]) == "":
			if _count_special_tiles(battle, bool(probe["powered"])) < int(probe["min"]):
				_fail("Random special skill %d did not create enough specials." % int(probe["id"]))
		elif _count_kind(battle, str(probe["kind"]), bool(probe["powered"])) < int(probe["min"]):
			_fail("Special skill %d did not create expected %s blocks." % [int(probe["id"]), str(probe["kind"])])

	_force_basic_board(battle)
	_force_ready(battle, 2, 12, 3)
	await battle.call("_request_party_skill_use", 2)
	if not _basic_tiles_are_sorted(battle):
		_fail("Sort active skill did not order basic tiles by OG color id.")

	_force_ready(battle, 0, 31, 3)
	var before_chain := _enemy_health(battle)
	await battle.call("_request_party_skill_use", 0)
	var after_chain := _enemy_health(battle)
	if after_chain[0] >= before_chain[0] or after_chain[1] >= before_chain[1]:
		_fail("Chain attack did not damage every living enemy.")

	_force_ready(battle, 3, 33, 3)
	battle.set("targeted_enemy_index", 0)
	var before_timer := _enemy_timers(battle)[0]
	await battle.call("_request_party_skill_use", 3)
	if _enemy_timers(battle)[0] < before_timer + 2:
		_fail("Sleep skill did not apply the recovered two-turn delay.")

	_force_ready(battle, 3, 34, 3)
	battle.set("targeted_enemy_index", 0)
	var before_bomb := _enemy_health(battle)
	await battle.call("_request_party_skill_use", 3)
	var planted_enemy := (battle.get("enemies") as Array)[0] as Dictionary
	if _enemy_health(battle)[0] != before_bomb[0]:
		_fail("Time bomb should plant without immediate damage.")
	if int(planted_enemy.get("time_bomb_turns", 0)) != 2:
		_fail("Time bomb did not store the OG two-turn countdown.")
	await battle.call("_tick_active_skill_time_bombs")
	if _enemy_health(battle)[0] != before_bomb[0]:
		_fail("Time bomb exploded before the countdown reached zero.")
	await battle.call("_tick_active_skill_time_bombs")
	if _enemy_health(battle)[0] >= before_bomb[0]:
		_fail("Time bomb did not damage the target on countdown expiry.")


func _check_no_target_skills_do_not_consume(battle: Node) -> void:
	var callout := battle.get("party_skill_ability_callout_root") as Control
	if callout != null:
		callout.visible = false
	_force_basic_board(battle)
	_force_ready(battle, 2, 27, 5)
	await battle.call("_request_party_skill_use", 2)
	if not bool(_state_for_slot(battle, 2).get("ready", false)):
		_fail("Ivy removal consumed cooldown when no ivy existed.")
	if callout != null and callout.visible:
		_fail("Failed active skill should not show ability callout.")

	battle.call("_set_tile_gimmick", 0, {"type": 8})
	await battle.call("_request_party_skill_use", 2)
	if bool(_state_for_slot(battle, 2).get("ready", true)):
		_fail("Ivy removal did not consume cooldown after clearing ivy.")
	if _count_gimmick(battle, 8) != 0:
		_fail("Ivy removal did not clear ivy gimmick.")

	_force_basic_board(battle)
	_force_ready(battle, 2, 28, 5)
	await battle.call("_request_party_skill_use", 2)
	if not bool(_state_for_slot(battle, 2).get("ready", false)):
		_fail("Skull removal consumed cooldown when no skull existed.")

	_set_slot_kind(battle, 0, "skull", false)
	await battle.call("_request_party_skill_use", 2)
	if bool(_state_for_slot(battle, 2).get("ready", true)):
		_fail("Skull removal did not consume cooldown after clearing skull.")
	if _count_kind(battle, "skull") != 0:
		_fail("Skull removal did not clear skull blocks.")

	_force_no_living_enemies(battle)
	_force_ready(battle, 0, 2, 3)
	await battle.call("_request_party_skill_use", 0)
	_expect_ready_unspent(battle, 0, "All-attack consumed a use when no living enemy target existed.")

	_force_ready(battle, 2, 33, 5)
	await battle.call("_request_party_skill_use", 2)
	_expect_ready_unspent(battle, 2, "Sleep consumed a use when no living enemy target existed.")

	_force_ready(battle, 2, 34, 5)
	await battle.call("_request_party_skill_use", 2)
	_expect_ready_unspent(battle, 2, "Time bomb consumed a use when no living enemy target existed.")


func _force_ready(battle: Node, slot_index: int, active_skill_id: int, turns: int) -> void:
	var states: Array = battle.get("party_skill_states")
	if slot_index < 0 or slot_index >= states.size():
		_fail("Cannot force ready slot %d." % slot_index)
		return
	var state: Dictionary = states[slot_index]
	state["active_skill_id"] = active_skill_id
	state["active_skill_turns"] = turns
	state["cooldown"] = 0
	state["ready"] = true
	state["used"] = false
	states[slot_index] = state
	battle.set("party_skill_states", states)
	battle.call("_refresh_party_skill_ready_badges")


func _force_basic_board(battle: Node) -> void:
	var slots: Array = battle.get("slot_tiles")
	for index in slots.size():
		_set_slot_kind(battle, index, ["red", "blue", "green", "yellow"][index % 4], false)
		var tile: Dictionary = slots[index]
		if int(tile.get("gimmick_type", 0)) != 0:
			battle.call("_clear_tile_gimmick", tile)
	battle.call("_refresh_tile_visuals")


func _tick_skill_turns(battle: Node, turns: int) -> void:
	for _turn_index in range(maxi(turns, 0)):
		battle.call("_tick_party_skill_cooldowns")


func _set_slot_kind(battle: Node, slot_index: int, kind: String, powered: bool) -> void:
	var slots: Array = battle.get("slot_tiles")
	if slot_index < 0 or slot_index >= slots.size() or slots[slot_index] == null:
		return
	battle.call("_set_tile_kind", slots[slot_index], kind, powered)


func _state_for_slot(battle: Node, slot_index: int) -> Dictionary:
	var states: Array = battle.get("party_skill_states")
	if slot_index < 0 or slot_index >= states.size():
		return {}
	return states[slot_index] as Dictionary


func _enemy_health(battle: Node) -> Array[int]:
	var result: Array[int] = []
	for enemy in battle.get("enemies"):
		result.append(int((enemy as Dictionary).get("health", 0)))
	return result


func _enemy_timers(battle: Node) -> Array[int]:
	var result: Array[int] = []
	for enemy in battle.get("enemies"):
		result.append(int((enemy as Dictionary).get("timer", 0)))
	return result


func _count_basic_tiles(battle: Node) -> int:
	var count := 0
	for tile in battle.get("slot_tiles"):
		if tile is Dictionary and ["red", "blue", "green", "yellow"].has(str((tile as Dictionary).get("kind", ""))):
			count += 1
	return count


func _count_kind(battle: Node, kind: String, powered: Variant = null) -> int:
	var count := 0
	for tile in battle.get("slot_tiles"):
		if tile is not Dictionary:
			continue
		var data := tile as Dictionary
		if str(data.get("kind", "")) != kind:
			continue
		if powered != null and bool(data.get("special_powered", false)) != bool(powered):
			continue
		count += 1
	return count


func _count_special_tiles(battle: Node, powered: bool) -> int:
	var count := 0
	for tile in battle.get("slot_tiles"):
		if tile is not Dictionary:
			continue
		var data := tile as Dictionary
		if ["sword", "arrow", "bomb", "potion", "paint"].has(str(data.get("kind", ""))) and bool(data.get("special_powered", false)) == powered:
			count += 1
	return count


func _count_gimmick(battle: Node, type_id: int) -> int:
	var count := 0
	for tile in battle.get("slot_tiles"):
		if tile is Dictionary and int((tile as Dictionary).get("gimmick_type", 0)) == type_id:
			count += 1
	return count


func _basic_tiles_are_sorted(battle: Node) -> bool:
	var order := {
		"yellow": 0,
		"green": 1,
		"blue": 2,
		"red": 3,
	}
	var previous := -1
	for tile in battle.get("slot_tiles"):
		if tile is not Dictionary:
			continue
		var kind := str((tile as Dictionary).get("kind", ""))
		if not order.has(kind):
			continue
		var next_order := int(order[kind])
		if previous > next_order:
			return false
		previous = next_order
	return previous >= 0


func _force_no_living_enemies(battle: Node) -> void:
	var enemies: Array = battle.get("enemies")
	for index in enemies.size():
		var enemy := enemies[index] as Dictionary
		enemy["alive"] = false
		enemy["health"] = 0
		enemies[index] = enemy
	battle.set("enemies", enemies)
	battle.set("targeted_enemy_index", -1)


func _expect_ready_unspent(battle: Node, slot_index: int, message: String) -> void:
	var state := _state_for_slot(battle, slot_index)
	if not bool(state.get("ready", false)) or bool(state.get("used", false)) or int(state.get("cooldown", -1)) != 0:
		_fail(message)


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
