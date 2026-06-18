extends SceneTree

const BattleScene := preload("res://scenes/battlescene.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	root.add_child(game_state)
	await process_frame
	await process_frame

	_check_manifest_recovery(game_state)
	_check_drowsy_source_count_zero()
	await _check_battle_runtime_passives()
	await _check_duplicate_suppression_runtime()

	game_state.queue_free()
	await process_frame

	if _failures.is_empty():
		print("PASSIVE_BATTLE_SKILL_SMOKE_OK")
		quit(0)
		return

	print("PASSIVE_BATTLE_SKILL_SMOKE_FAIL")
	for failure in _failures:
		push_error(failure)
	quit(1)


func _check_manifest_recovery(game_state: Node) -> void:
	var no_passive: Dictionary = game_state.call("_apply_recovered_battle_skill_fields", {"id": 1, "catalog_id": 1, "name": "Infantry"})
	if int(no_passive.get("battle_skill_key", 0)) != 0:
		_fail("B_SK=0 card unexpectedly received battle_skill_key.")
	if no_passive.has("passive_effects"):
		_fail("B_SK=0 card unexpectedly received passive_effects.")

	var rage_ids := [166, 210, 446, 461, 602, 630, 686]
	for catalog_id in rage_ids:
		var card: Dictionary = game_state.call("_apply_recovered_battle_skill_fields", {"id": catalog_id, "catalog_id": catalog_id, "name": "Rage Probe"})
		var families := _effect_families(card)
		if int(card.get("battle_skill_key", 0)) <= 0:
			_fail("Rage catalog %d did not recover B_SK." % catalog_id)
		if not families.has("rage_proc"):
			_fail("Rage catalog %d did not receive exact rage_proc override." % catalog_id)

	var non_rage: Dictionary = game_state.call("_apply_recovered_battle_skill_fields", {"id": 167, "catalog_id": 167, "name": "Non Rage Probe"})
	if _effect_families(non_rage).has("rage_proc"):
		_fail("Non exact-rage card received rage_proc.")

	var shield: Dictionary = game_state.call("_apply_recovered_battle_skill_fields", {"id": 552, "catalog_id": 552, "name": "Untouchable Probe"})
	if not _effect_families(shield).has("ignore_enemy_attacks"):
		_fail("High-ID Untouchable passive did not map to ignore_enemy_attacks.")
	_check_normalized_og_rows(game_state)


func _check_drowsy_source_count_zero() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://SDTs/localDocu.json"))
	var rows: Array = parsed.get("card_list", []) if parsed is Dictionary else []
	var sleep_count := 0
	for row_variant in rows:
		if row_variant is not Dictionary:
			continue
		if int((row_variant as Dictionary).get("SK", 0)) == 33:
			sleep_count += 1
	if sleep_count != 0:
		_fail("Expected dormant Drowsy SK=33 count to be 0, got %d." % sleep_count)


func _check_normalized_og_rows(game_state: Node) -> void:
	var key64: Dictionary = game_state.call("get_battle_skill_definition", 64)
	if int(key64.get("type", 0)) != 25 or int(key64.get("para", 0)) != 13 or int(key64.get("pos", 0)) != 50:
		_fail("Normalized key 64 expected type 25, para 13, pos 50; got %s." % str(key64))
	var key75: Dictionary = game_state.call("get_battle_skill_definition", 75)
	if int(key75.get("para", 0)) != 2200 or int(key75.get("battle_skill_turns", 0)) != 3 or int(key75.get("pos", 0)) != 80:
		_fail("Normalized key 75 expected para 2200, turns 3, pos 80; got %s." % str(key75))
	var key80: Dictionary = game_state.call("get_battle_skill_definition", 80)
	if int(key80.get("type", 0)) != 32 or int(key80.get("para", 0)) != 30 or int(key80.get("para_2", 0)) != 3 or int(key80.get("battle_skill_turns", 0)) != 1 or int(key80.get("pos", 0)) != 40:
		_fail("Normalized key 80 expected type 32, para 30, para_2 3, turns 1, pos 40; got %s." % str(key80))


func _check_battle_runtime_passives() -> void:
	var battle := BattleScene.instantiate()
	battle.configure_embedded_preview(_passive_test_config())
	battle.set("visual_capture_mode", true)
	root.add_child(battle)
	await process_frame
	await process_frame

	var passive_states: Array = battle.get("party_passive_states")
	for state_variant in passive_states:
		if state_variant is not Dictionary:
			continue
		var state := state_variant as Dictionary
		if int(state.get("slot_index", -1)) == 0:
			_fail("B_SK=0 slot created a passive state.")
	if not _has_passive_state_family(battle, 1, "party_atk_percent"):
		_fail("ATK passive state was not registered.")
	if int((battle.get("party_attack_by_color") as Dictionary).get("blue", 0)) <= 100:
		_fail("ATK buff did not increase blue party attack.")
	if float(battle.get("enemy_attack_reduction_ratio")) <= 0.0:
		_fail("Enemy ATK down passive did not register.")
	if int(battle.get("passive_shield_charges")) <= 0:
		_fail("Shield passive did not register.")
	if float(battle.get("passive_damage_reduction_ratio")) <= 0.0:
		_fail("Damage reduction passive did not register.")
	if not bool(battle.get("passive_revive_available")):
		_fail("Last Stand passive did not register.")
	_check_passive_slots_do_not_create_active_skills(battle)

	var before_hp := int(battle.get("party_health"))
	battle.call("_apply_party_damage_with_passives", 200, "Shield smoke")
	await process_frame
	if int(battle.get("party_health")) != before_hp:
		_fail("Shield did not block incoming damage.")

	battle.set("party_health", 1000)
	battle.set("passive_damage_reduction_ratio", 0.5)
	battle.call("_apply_party_damage_with_passives", 200, "Guard smoke")
	await process_frame
	if int(battle.get("party_health")) != 900:
		_fail("Damage reduction expected HP 900, got %d." % int(battle.get("party_health")))

	battle.set("party_health", 20)
	battle.set("party_max_health", 1000)
	battle.set("passive_revive_available", true)
	battle.set("passive_revive_ratio", 0.2)
	battle.call("_apply_party_damage_with_passives", 999, "Last Stand smoke")
	await process_frame
	if int(battle.get("party_health")) != 200:
		_fail("Last Stand expected HP 200, got %d." % int(battle.get("party_health")))

	var rage_damage: int = battle.call("_apply_rage_passive_to_attack", 3, 100)
	if rage_damage != 150:
		_fail("Deterministic Rage expected 150 damage, got %d." % rage_damage)

	battle.call("_show_party_skill_popup", 3)
	await process_frame
	var button := battle.get("party_skill_popup_button") as Button
	if button == null or button.text != "PASSIVE" or not button.disabled:
		_fail("Passive popup button should be disabled PASSIVE, got '%s'." % (button.text if button != null else "<null>"))
	var skill_label := battle.get("party_skill_popup_skill_label") as Label
	if skill_label == null or skill_label.text != "PASSIVE ABILITY":
		_fail("Passive popup skill label should read PASSIVE ABILITY.")
	var detail_label := battle.get("party_skill_popup_detail_label") as Label
	if detail_label == null or not detail_label.text.contains("Always active") or not detail_label.text.contains("+50%"):
		_fail("Passive popup detail did not explain always-on Rage behavior.")
	await _check_passive_request_does_not_show_active_callout(battle)

	await _cleanup_battle(battle)


func _check_duplicate_suppression_runtime() -> void:
	var battle := BattleScene.instantiate()
	var weaker := _effect("enemy_atk_down_percent", 0.10)
	weaker["battle_skill_type"] = 25
	weaker["battle_skill_para"] = 10
	var stronger := _effect("enemy_atk_down_percent", 0.30)
	stronger["battle_skill_type"] = 25
	stronger["battle_skill_para"] = 30
	battle.configure_embedded_preview({
		"preview_overlay": {"enabled": false},
		"use_legacy_random_chests": false,
		"party_payload": {
			"max_health": 1000,
			"attacks": {"red": 100, "blue": 100, "green": 100, "yellow": 100},
			"names": {"red": "Weak", "blue": "Strong", "green": "Plain", "yellow": "Plain"},
			"cards": [
				_test_card(10, "Weak", "red", 100, 1000, 64, [weaker]),
				_test_card(11, "Strong", "blue", 100, 1000, 65, [stronger]),
				_test_card(12, "Plain", "green", 100, 1000, 0, []),
				_test_card(13, "Plain", "yellow", 100, 1000, 0, []),
			],
		},
		"stages": [[{"name": "Smoke Enemy", "max_health": 1000, "health": 1000, "damage": 200, "timer": 2, "weakness": 0, "monster_id": 1}]],
	})
	battle.set("visual_capture_mode", true)
	root.add_child(battle)
	await process_frame
	await process_frame
	var ratio := float(battle.get("enemy_attack_reduction_ratio"))
	if absf(ratio - 0.30) > 0.001:
		_fail("Duplicate same-TYPE suppression should keep only stronger PARA, got ratio %.3f." % ratio)
	await _cleanup_battle(battle)


func _passive_test_config() -> Dictionary:
	return {
		"preview_overlay": {"enabled": false},
		"use_legacy_random_chests": false,
		"party_payload": {
			"max_health": 1000,
			"attacks": {"red": 100, "blue": 100, "green": 100, "yellow": 100},
			"names": {"red": "Plain", "blue": "Attack Buff", "green": "Defense", "yellow": "Rage"},
			"cards": [
				_test_card(1, "Plain", "red", 100, 1000, 0, []),
				_test_card(2, "Attack Buff", "blue", 100, 1000, 1, [_effect("party_atk_percent", 0.5)]),
				_test_card(3, "Defense", "green", 100, 1000, 70, [
					_effect("enemy_atk_down_percent", 0.5),
					_effect("ignore_enemy_attacks", 1.0),
					_effect("damage_reduction_percent", 0.5),
					_effect("revive_once", 0.2),
				]),
				_test_card(166, "Rage", "yellow", 100, 1000, 9, [_effect("rage_proc", 0.5, 1.0)]),
			],
		},
		"stages": [[{
			"name": "Smoke Enemy",
			"max_health": 1000,
			"health": 1000,
			"damage": 200,
			"timer": 2,
			"weakness": 0,
			"monster_id": 1,
		}]],
	}


func _test_card(catalog_id: int, card_name: String, color: String, atk: int, hp: int, skill_key: int, effects: Array) -> Dictionary:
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
		"battle_skill_key": skill_key,
		"b_skill": skill_key,
		"battle_skill_type": 1,
		"battle_skill_para": 1,
		"battle_skill_pos": 0,
		"passive_effects": effects,
	}


func _effect(family: String, value: float, chance: float = 1.0) -> Dictionary:
	return {
		"family": family,
		"label": family.capitalize(),
		"value": value,
		"chance": chance,
		"source_key": 1,
		"deferred": false,
	}


func _effect_families(card: Dictionary) -> Array[String]:
	var result: Array[String] = []
	var effects: Variant = card.get("passive_effects", [])
	if effects is Array:
		for effect_variant in effects:
			if effect_variant is Dictionary:
				result.append(str((effect_variant as Dictionary).get("family", "")))
	return result


func _has_passive_state_family(battle: Node, slot_index: int, family: String) -> bool:
	var states: Array = battle.get("party_passive_states")
	for state_variant in states:
		if state_variant is not Dictionary:
			continue
		var state := state_variant as Dictionary
		if int(state.get("slot_index", -1)) != slot_index:
			continue
		for effect_variant in state.get("effects", []):
			if effect_variant is Dictionary and str((effect_variant as Dictionary).get("family", "")) == family:
				return true
	return false


func _check_passive_slots_do_not_create_active_skills(battle: Node) -> void:
	var states: Array = battle.get("party_skill_states")
	for slot_index in states.size():
		var state: Dictionary = states[slot_index]
		if int(state.get("active_skill_id", 0)) != 0:
			_fail("B_SK-only passive slot %d unexpectedly created active_skill_id %d." % [slot_index, int(state.get("active_skill_id", 0))])
		if int(state.get("cooldown", 0)) != 0 or bool(state.get("ready", false)):
			_fail("B_SK-only passive slot %d unexpectedly created an active cooldown/ready state." % slot_index)


func _check_passive_request_does_not_show_active_callout(battle: Node) -> void:
	var callout := battle.get("party_skill_ability_callout_root") as Control
	if callout != null:
		callout.visible = false
	battle.set("battle_state", 0)
	await battle.call("_request_party_skill_use", 3)
	await process_frame
	callout = battle.get("party_skill_ability_callout_root") as Control
	if callout != null and callout.visible:
		_fail("Tapping a passive-only B_SK slot should not show the active ability callout.")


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
