extends SceneTree

const BattleScene := preload("res://scenes/battlescene.tscn")

const MIN_AI_PATH_CAPTURE_MS := 250

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var battle := BattleScene.instantiate()
	battle.configure_visual_capture_mode(true)
	battle.configure_embedded_preview(_duel_config())
	root.add_child(battle)
	await process_frame
	await process_frame

	_check_initial_duel_state(battle)
	_check_capture_targets(battle)
	_check_turn_transition_visual_lock(battle)
	_check_ai_scoring_prefers_weighted_paths(battle)
	_check_deeper_ai_prefers_special_plan_over_weak_match(battle)
	_check_pvp_rejects_mixed_special_family_paths(battle)
	await _check_ai_path_animation_capture_timing(battle)
	await _check_player_turn_damages_rival_team(battle)
	await _check_rival_overkill_spills_visual_hp_across_slots(battle)
	await _check_dead_rival_slots_stay_dead_through_healing(battle)
	await _check_target_advances_after_slot_death(battle)
	await _check_ai_turn_damages_player_without_timers(battle)

	battle.queue_free()
	await process_frame

	if _failures.is_empty():
		print("BATTLE_PVP_DUEL_FLOW_SMOKE_OK")
		quit(0)
		return

	print("BATTLE_PVP_DUEL_FLOW_SMOKE_FAIL")
	for failure in _failures:
		push_error(failure)
	quit(1)


func _duel_config() -> Dictionary:
	return {
		"preview_overlay": {"enabled": false},
		"use_legacy_random_chests": false,
		"mode_tag": "battle",
		"match_id": "smoke_match",
		"battle_mode": {
			"combat_model": "pvp_duel",
			"match_id": "smoke_match",
			"rival_id": "smoke_rival",
			"rival_name": "Smoke Rival",
			"hp_model": "slot_mirror",
			"rival_team_hp": 1000,
			"rival_slot_healths": [250, 250, 250, 250],
			"ai_policy": {
				"policy_id": "smoke_rival_board_duel",
				"archetype": "tempo",
				"skill": 7,
				"attacks": {"red": 58, "blue": 48, "green": 44, "yellow": 52},
				"preferred_color": "red",
				"pressure": 0.92,
				"combo_bias": 0.6,
				"risk_bias": 0.44,
			},
		},
		"party_payload": {
			"max_health": 1000,
			"attacks": {"red": 120, "blue": 90, "green": 80, "yellow": 70},
			"names": {"red": "Red", "blue": "Blue", "green": "Green", "yellow": "Yellow"},
			"cards": [
				_test_card(85, "Red", "red", 120, 250),
				_test_card(89, "Blue", "blue", 90, 250),
				_test_card(81, "Green", "green", 80, 250),
				_test_card(101, "Yellow", "yellow", 70, 250),
			],
		},
		"stages": [[
			_rival_unit("Rival Red", "red", 58, 250, 0, "res://ref/sprites/unit_028.png"),
			_rival_unit("Rival Blue", "blue", 48, 250, 1, "res://ref/sprites/unit_030.png"),
			_rival_unit("Rival Green", "green", 44, 250, 2, "res://ref/sprites/unit_031.png"),
			_rival_unit("Rival Yellow", "yellow", 52, 250, 3, "res://ref/sprites/unit_032.png"),
		]],
	}


func _test_card(catalog_id: int, card_name: String, color: String, atk: int, hp: int) -> Dictionary:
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
	}


func _rival_unit(unit_name: String, color: String, damage: int, hp: int, slot_index: int, texture_path: String) -> Dictionary:
	return {
		"name": unit_name,
		"max_health": hp,
		"raw_health": hp,
		"health": hp,
		"damage": damage,
		"raw_damage": damage,
		"timer": 9,
		"timer_reset": 9,
		"color": color,
		"slot_index": slot_index,
		"hp_model": "slot_mirror",
		"mirrored_player_slot_health": hp,
		"texture_path": texture_path,
		"visual_scale": 0.84 + float(slot_index % 2) * 0.04,
		"visual_offset": Vector2(0.0, -6.0),
		"flip_h": true,
		"face_player": true,
	}


func _check_initial_duel_state(battle: Node) -> void:
	if not bool(battle.get("pvp_duel_enabled")):
		_fail("Duel mode did not enable from battle_mode.combat_model.")
	if int(battle.get("pvp_duel_rival_max_health")) != 1000:
		_fail("Configured slot-mirrored rival team HP was not applied.")
	var stages: Array = battle.get("battle_stages")
	if stages.size() != 1:
		_fail("Duel stages should be flattened to one rival team stage.")
	_check_config_stage_metadata(battle)
	var enemies: Array = battle.get("enemies")
	if enemies.size() < 4:
		_fail("Duel did not load four rival units.")
		return
	var total_hp := 0
	for index in range(4):
		var enemy := enemies[index] as Dictionary
		var max_health := int(enemy.get("max_health", 0))
		total_hp += max_health
		if max_health != 250 or int(enemy.get("mirrored_player_slot_health", 0)) != 250:
			_fail("Rival slot %d did not mirror the player slot HP." % index)
	if total_hp != int(battle.get("pvp_duel_rival_max_health")):
		_fail("Rival team HP does not equal the four mirrored slot HP values.")
	var enemy_nodes: Array = battle.get("enemy_nodes")
	for index in range(4):
		if index >= enemy_nodes.size():
			_fail("Missing rival presentation node %d." % index)
			continue
		var enemy_node := enemy_nodes[index] as Sprite2D
		if enemy_node == null or not enemy_node.visible:
			_fail("Rival presentation node %d is not visible." % index)
			continue


func _check_config_stage_metadata(battle: Node) -> void:
	var config_variant: Variant = battle.get("battle_config")
	if config_variant is not Dictionary:
		_fail("Duel battle config was not available for metadata checks.")
		return
	var config := config_variant as Dictionary
	var meta: Dictionary = config.get("battle_mode", {}) if config.get("battle_mode", {}) is Dictionary else {}
	var slot_healths: Array = meta.get("rival_slot_healths", []) if meta.get("rival_slot_healths", []) is Array else []
	if str(meta.get("hp_model", "")) != "slot_mirror":
		_fail("Duel config did not declare slot-mirrored rival HP.")
	if slot_healths.size() != 4:
		_fail("Duel config did not carry four mirrored rival slot HP values.")
	var stage_list: Array = config.get("stages", []) if config.get("stages", []) is Array else []
	var stage: Array = stage_list[0] if not stage_list.is_empty() and stage_list[0] is Array else []
	if stage.size() != 4:
		_fail("Duel config rival stage did not carry four 4v4 entries.")
	for index in range(mini(stage.size(), 4)):
		if stage[index] is not Dictionary:
			_fail("Duel config rival stage entry %d was not a dictionary." % index)
			continue
		var enemy := stage[index] as Dictionary
		if str(enemy.get("hp_model", "")) != "slot_mirror":
			_fail("Duel config rival stage entry %d did not preserve slot-mirror HP metadata." % index)
		if not bool(enemy.get("flip_h", false)) or not bool(enemy.get("face_player", false)):
			_fail("Duel config rival stage entry %d did not carry flipped presentation metadata." % index)


func _check_capture_targets(battle: Node) -> void:
	for state in ["player_turn", "turn_transition", "ai_draw", "post_ai_attack", "rival_down", "minimax", "victory", "defeat"]:
		var ok := bool(battle.call("debug_open_visual_target", "battle_pvp_duel", {"duel_capture_state": state}))
		if not ok:
			_fail("debug_open_visual_target rejected battle_pvp_duel %s." % state)
			continue
		if str(battle.get("pvp_duel_debug_capture_state")) != state:
			_fail("debug_open_visual_target fell back from battle_pvp_duel %s to %s." % [state, str(battle.get("pvp_duel_debug_capture_state"))])
			continue
		if not bool(battle.call("debug_visual_target_ready", "battle_pvp_duel")):
			_fail("debug_visual_target_ready was false for battle_pvp_duel %s." % state)
		if state == "ai_draw":
			_check_ai_draw_rival_turn_state(battle)
		if state == "turn_transition":
			_check_turn_transition_nodes(battle)
		if state == "rival_down":
			_check_rival_down_capture_state(battle)
		if state == "minimax":
			_check_minimax_capture_state(battle)
		if state == "victory" or state == "defeat":
			battle.call("_debug_ensure_pvp_duel_preview_state")
			battle.set("battle_state", 0)


func _check_ai_draw_rival_turn_state(battle: Node) -> void:
	if str(battle.get("pvp_duel_turn_owner")) != "rival":
		_fail("AI draw capture did not expose rival turn ownership.")
	var stage_label := battle.get("stage_label") as Label
	if stage_label == null:
		_fail("AI draw capture could not inspect the turn label.")
	elif stage_label.text.strip_edges().to_upper() != "RIVAL TURN":
		_fail("AI draw capture did not expose a clear RIVAL TURN label.")
	var turn_banner := battle.get("pvp_duel_turn_banner") as Label
	if turn_banner == null:
		_fail("AI draw capture could not inspect the large turn banner.")
	elif turn_banner.text.strip_edges().to_upper() != "RIVAL TURN" or not turn_banner.visible:
		_fail("AI draw capture did not expose a visible large RIVAL TURN banner.")
	var selected_path: Array = battle.get("selected_path")
	var has_visible_ai_action := not selected_path.is_empty() or int(battle.get("active_hammer_slot")) != -1 or int(battle.get("active_shift_slot")) != -1
	if not has_visible_ai_action:
		_fail("AI draw capture did not leave an inspectable AI action on the board.")
	if not _action_label_text(battle).to_upper().contains("SMOKE RIVAL"):
		_fail("AI draw capture did not expose the rival action summary label.")


func _check_turn_transition_visual_lock(battle: Node) -> void:
	var ok := bool(battle.call("debug_open_visual_target", "battle_pvp_duel", {"duel_capture_state": "turn_transition"}))
	if not ok:
		_fail("Turn transition capture target was rejected.")
		return
	_check_turn_transition_nodes(battle)
	if int(battle.get("battle_state")) == 0:
		_fail("Turn transition capture did not lock player input with a non-input battle state.")
	var selected_path: Array = battle.get("selected_path")
	if bool(battle.get("is_dragging")) or not selected_path.is_empty():
		_fail("Turn transition capture left board link input state active.")


func _check_turn_transition_nodes(battle: Node) -> void:
	var turn_banner := battle.get("pvp_duel_turn_banner") as Label
	if turn_banner == null or not turn_banner.visible:
		_fail("Turn transition capture did not expose a visible turn banner.")
	elif not turn_banner.text.strip_edges().to_upper().contains("TURN"):
		_fail("Turn transition banner did not clearly name the turn state.")
	if not _has_visible_transition_tint(battle):
		_fail("Turn transition capture did not expose a visible tint/overlay state.")


func _check_rival_down_capture_state(battle: Node) -> void:
	var enemies: Array = battle.get("enemies")
	var found_dead_slot := false
	for enemy_variant in enemies:
		var enemy := enemy_variant as Dictionary
		if not bool(enemy.get("alive", true)) and int(enemy.get("health", 1)) <= 0:
			found_dead_slot = true
			break
	if not found_dead_slot:
		_fail("Rival down capture did not leave an inspectable dead rival slot.")
	if not _action_label_text(battle).to_upper().contains("KO"):
		_fail("Rival down capture did not expose a KO action summary.")
	var enemy_name_labels: Array = battle.get("enemy_name_labels")
	var found_ko_label := false
	for label_variant in enemy_name_labels:
		var label := label_variant as Label
		if label != null and label.visible and label.text.to_upper().contains("KO"):
			found_ko_label = true
			break
	if not found_ko_label:
		_fail("Rival down capture did not leave a visible KO slot label.")


func _check_minimax_capture_state(battle: Node) -> void:
	var selected_path: Array = battle.get("selected_path")
	var has_ai_action := not selected_path.is_empty() or int(battle.get("active_hammer_slot")) != -1 or int(battle.get("active_shift_slot")) != -1
	if not has_ai_action:
		_fail("Minimax capture did not leave an inspectable AI choice.")
	if str(battle.get("pvp_duel_turn_owner")) != "rival":
		_fail("Minimax capture did not expose rival turn ownership.")
	var action_text := _action_label_text(battle).to_upper()
	if not (action_text.contains("LINK") or action_text.contains("HAMMER") or action_text.contains("SHIFT") or action_text.contains("WAITS")):
		_fail("Minimax capture did not expose a readable AI action summary.")


func _check_player_turn_damages_rival_team(battle: Node) -> void:
	battle.call("_debug_ensure_pvp_duel_preview_state")
	battle.set("battle_state", 0)
	battle.set("pvp_duel_turn_owner", "player")
	_force_basic_board(battle)
	var before := int(battle.get("pvp_duel_rival_health"))
	var path: Array[int] = [0, 1, 2]
	await battle.call("_resolve_player_turn", path)
	var after := int(battle.get("pvp_duel_rival_health"))
	if after >= before:
		_fail("Player duel turn did not damage rival team HP.")


func _check_rival_overkill_spills_visual_hp_across_slots(battle: Node) -> void:
	battle.call("_debug_ensure_pvp_duel_preview_state")
	battle.set("battle_state", 0)
	battle.set("pvp_duel_turn_owner", "player")
	battle.set("pvp_duel_rival_health", int(battle.get("pvp_duel_rival_max_health")))
	_reset_rival_slots_for_duel_checks(battle)
	var enemies: Array = battle.get("enemies")
	if enemies.size() < 2:
		_fail("Unable to inspect rival overkill spill in PvP duel.")
		return
	var target := enemies[0] as Dictionary
	target["health"] = 10
	target["max_health"] = 10
	target["alive"] = true
	enemies[0] = target
	var spill_target := enemies[1] as Dictionary
	spill_target["health"] = 250
	spill_target["max_health"] = 250
	spill_target["alive"] = true
	enemies[1] = spill_target
	battle.set("enemies", enemies)
	var before_team_hp := int(battle.get("pvp_duel_rival_health"))
	await battle.call("_animate_party_attack_from_slot", 0, "red", 0, 160, false)
	enemies = battle.get("enemies")
	target = enemies[0] as Dictionary
	spill_target = enemies[1] as Dictionary
	if int(target.get("health", -1)) != 0:
		_fail("PvP rival unit was kept above 0 HP while rival team HP remained.")
	if bool(target.get("alive", true)):
		_fail("PvP rival unit stayed alive after lethal slot damage.")
	if int(spill_target.get("health", 250)) >= 250:
		_fail("PvP rival overkill did not spill visual slot HP into the next living rival slot.")
	if int(battle.get("pvp_duel_rival_health")) >= before_team_hp:
		_fail("PvP rival overkill did not reduce team HP.")
	if int(battle.get("pvp_duel_rival_health")) <= 0:
		_fail("PvP rival team HP ended before the targeted rival unit death could be inspected.")


func _check_dead_rival_slots_stay_dead_through_healing(battle: Node) -> void:
	battle.call("_debug_ensure_pvp_duel_preview_state")
	battle.set("battle_state", 0)
	battle.set("pvp_duel_turn_owner", "rival")
	_reset_rival_slots_for_duel_checks(battle)
	var enemies: Array = battle.get("enemies")
	if enemies.size() < 2:
		_fail("Unable to inspect rival dead-slot healing in PvP duel.")
		return
	var dead_enemy := enemies[0] as Dictionary
	dead_enemy["health"] = 0
	dead_enemy["alive"] = false
	enemies[0] = dead_enemy
	battle.set("enemies", enemies)
	battle.set("pvp_duel_rival_health", maxi(int(battle.get("pvp_duel_rival_max_health")) - 180, 1))
	await battle.call("_resolve_pvp_duel_rival_cycle_actions", {
		"color_counts": {"red": 0, "blue": 0, "green": 0, "yellow": 0},
		"heal": 160,
		"combo_wave_bonus": 0,
		"gimmick_combo_bonus": 0,
		"damage_multiplier": 1.0,
	})
	enemies = battle.get("enemies")
	dead_enemy = enemies[0] as Dictionary
	if bool(dead_enemy.get("alive", true)) or int(dead_enemy.get("health", 1)) != 0:
		_fail("Dead rival slot revived or gained HP from rival healing.")


func _check_target_advances_after_slot_death(battle: Node) -> void:
	battle.call("_debug_ensure_pvp_duel_preview_state")
	battle.set("battle_state", 0)
	battle.set("pvp_duel_turn_owner", "player")
	_reset_rival_slots_for_duel_checks(battle)
	var enemies: Array = battle.get("enemies")
	if enemies.size() < 2:
		_fail("Unable to inspect target advance after slot death.")
		return
	for index in range(enemies.size()):
		var enemy := enemies[index] as Dictionary
		enemy["alive"] = index <= 1
		enemy["health"] = 6 if index == 0 else (80 if index == 1 else 0)
		enemy["max_health"] = 80
		enemies[index] = enemy
	battle.set("enemies", enemies)
	battle.set("targeted_enemy_index", 0)
	await battle.call("_animate_party_attack_from_slot", 0, "red", 0, 24, false)
	var next_target := int(battle.call("_current_target_enemy"))
	if next_target != 1:
		_fail("Target did not advance to the next living rival slot after slot death; got %d." % next_target)


func _check_ai_turn_damages_player_without_timers(battle: Node) -> void:
	battle.call("_debug_ensure_pvp_duel_preview_state")
	battle.set("battle_state", 0)
	battle.set("party_health", battle.get("party_max_health"))
	_force_basic_board(battle)
	var before_hp := int(battle.get("party_health"))
	var before_timers := _enemy_timers(battle)
	await battle.call("_advance_enemy_turns")
	var after_hp := int(battle.get("party_health"))
	if after_hp >= before_hp:
		_fail("AI duel turn did not damage player team HP.")
	if _enemy_timers(battle) != before_timers:
		_fail("PvP duel AI advanced legacy enemy timers.")


func _check_ai_scoring_prefers_weighted_paths(battle: Node) -> void:
	battle.call("_debug_ensure_pvp_duel_preview_state")
	var slot_tiles: Array = battle.get("slot_tiles")
	if slot_tiles.size() < 3:
		_fail("Unable to find enough board slots for AI scoring.")
		return
	var path: Array[int] = [0, 1, 2]
	_fill_board_with_kind(battle, "skull")
	_set_path_kinds(battle, path, ["red", "red", "red"])
	var plain_score := int(battle.call("_pvp_duel_ai_path_score", path))
	_set_path_kinds(battle, path, ["red", "bomb", "red"])
	var persistent_score := int(battle.call("_pvp_duel_ai_path_score", path))
	if persistent_score <= plain_score:
		_fail("PvP duel AI path scoring did not value persistent specials above plain links.")


func _check_deeper_ai_prefers_special_plan_over_weak_match(battle: Node) -> void:
	battle.call("_debug_ensure_pvp_duel_preview_state")
	var slot_tiles: Array = battle.get("slot_tiles")
	if slot_tiles.size() < 6:
		_fail("Unable to find enough board slots for deeper PvP AI scoring.")
		return
	_fill_board_with_kind(battle, "skull")
	var weak_path := _find_adjacent_test_path(battle, [])
	var special_path := _find_adjacent_test_path(battle, weak_path)
	if weak_path.size() < 3 or special_path.size() < 3:
		_fail("Unable to find legal adjacent paths for deeper PvP AI scoring.")
		return
	_set_path_kinds(battle, weak_path, ["blue", "blue", "blue"])
	_set_path_kinds(battle, special_path, ["red", "bomb", "red"])
	var weak_score := float(battle.call("_pvp_duel_ai_path_score", weak_path))
	var special_score := float(battle.call("_pvp_duel_ai_path_score", special_path))
	if special_score <= weak_score:
		_fail("Deeper PvP AI scoring did not value the cascade/special path above a weaker immediate match.")
	var plan: Dictionary = battle.call("_pvp_duel_ai_choose_plan")
	if str(plan.get("type", "")) != "path":
		_fail("High-skill PvP AI did not choose a path plan for the minimax/special board.")
		return
	var chosen_path: Array = plan.get("path", []) if plan.get("path", []) is Array else []
	if not chosen_path.has(special_path[1]):
		_fail("High-skill PvP AI chose the weaker immediate match instead of the special/cascade path.")


func _check_pvp_rejects_mixed_special_family_paths(battle: Node) -> void:
	battle.call("_debug_ensure_pvp_duel_preview_state")
	var path := _find_adjacent_test_path(battle, [], 5)
	if path.size() < 5:
		_fail("Unable to find a five-slot path for PvP mixed-special validation.")
		return
	_fill_board_with_kind(battle, "skull")
	_set_path_kinds(battle, path, ["arrow", "red", "red", "red", "bomb"])
	if bool(battle.call("_path_is_valid", path)):
		_fail("PvP live validator accepted a mixed arrow/bomb chain.")
	var slot_tiles: Array = battle.get("slot_tiles")
	if bool(battle.call("_pvp_duel_ai_sim_path_is_valid", slot_tiles, path)):
		_fail("PvP simulated validator accepted a mixed arrow/bomb chain.")
	var candidates: Array = battle.call("_pvp_duel_ai_generate_live_link_candidates", 20)
	for candidate_variant in candidates:
		var candidate := candidate_variant as Dictionary
		var candidate_path: Array = candidate.get("path", []) if candidate.get("path", []) is Array else []
		if candidate_path.has(path[0]) and candidate_path.has(path[4]):
			_fail("PvP AI generated a mixed-special chain candidate.")

	_set_path_kinds(battle, path, ["arrow", "red", "red", "red", "triple_arrow"])
	if not bool(battle.call("_path_is_valid", path)):
		_fail("PvP live validator rejected a same-family arrow/triple-arrow chain.")
	slot_tiles = battle.get("slot_tiles")
	if not bool(battle.call("_pvp_duel_ai_sim_path_is_valid", slot_tiles, path)):
		_fail("PvP simulated validator rejected a same-family arrow/triple-arrow chain.")


func _check_ai_path_animation_capture_timing(battle: Node) -> void:
	battle.call("_debug_ensure_pvp_duel_preview_state")
	battle.set("battle_state", 0)
	battle.set("pvp_duel_turn_owner", "rival")
	var path: Array[int] = [0, 1, 2, 3]
	_fill_board_with_kind(battle, "skull")
	_set_path_kinds(battle, path, ["red", "red", "red", "red"])
	var start_ms := Time.get_ticks_msec()
	await battle.call("_animate_pvp_duel_ai_path", path)
	var elapsed_ms := Time.get_ticks_msec() - start_ms
	if elapsed_ms < MIN_AI_PATH_CAPTURE_MS:
		_fail("PvP AI path animation is too fast for capture inspection: %dms." % elapsed_ms)
	var selected_path: Array = battle.get("selected_path")
	if selected_path.size() != path.size():
		_fail("PvP AI path animation did not leave the full selected path visible for capture.")
	battle.call("_clear_link")


func _force_basic_board(battle: Node) -> void:
	var slot_tiles: Array = battle.get("slot_tiles")
	for slot_index in slot_tiles.size():
		var kind: String = "red" if slot_index < 3 else String(["blue", "green", "yellow"][slot_index % 3])
		battle.call("_set_tile_kind", slot_tiles[slot_index], kind, false)
	battle.call("_refresh_tile_visuals")


func _fill_board_with_kind(battle: Node, kind: String) -> void:
	var slot_tiles: Array = battle.get("slot_tiles")
	for slot_index in slot_tiles.size():
		battle.call("_set_tile_kind", slot_tiles[slot_index], kind, false)
	battle.call("_refresh_tile_visuals")


func _set_path_kinds(battle: Node, path: Array[int], kinds: Array) -> void:
	var slot_tiles: Array = battle.get("slot_tiles")
	for index in range(mini(path.size(), kinds.size())):
		var slot_index := path[index]
		if slot_index < 0 or slot_index >= slot_tiles.size():
			continue
		battle.call("_set_tile_kind", slot_tiles[slot_index], str(kinds[index]), false)
	battle.call("_refresh_tile_visuals")


func _find_adjacent_test_path(battle: Node, reserved: Array, min_length: int = 3) -> Array[int]:
	var slot_tiles: Array = battle.get("slot_tiles")
	var reserved_lookup := {}
	for value in reserved:
		reserved_lookup[int(value)] = true
	for start_slot in slot_tiles.size():
		if reserved_lookup.has(start_slot):
			continue
		var path := _find_adjacent_test_path_from(battle, [start_slot], reserved_lookup, min_length)
		if path.size() >= min_length:
			return path
	return []


func _find_adjacent_test_path_from(battle: Node, path: Array[int], reserved_lookup: Dictionary, min_length: int = 3) -> Array[int]:
	if path.size() >= min_length:
		return path
	var last_slot := path[path.size() - 1]
	var neighbors: Array = battle.call("_adjacent_slots", last_slot)
	for neighbor_variant in neighbors:
		var neighbor := int(neighbor_variant)
		if path.has(neighbor) or reserved_lookup.has(neighbor):
			continue
		var next_path: Array[int] = path.duplicate()
		next_path.append(neighbor)
		var found := _find_adjacent_test_path_from(battle, next_path, reserved_lookup, min_length)
		if found.size() >= min_length:
			return found
	return []


func _reset_rival_slots_for_duel_checks(battle: Node) -> void:
	var enemies: Array = battle.get("enemies")
	for index in range(enemies.size()):
		var enemy := enemies[index] as Dictionary
		var max_health := 250
		enemy["max_health"] = max_health
		enemy["health"] = max_health
		enemy["alive"] = true
		enemies[index] = enemy
	battle.set("enemies", enemies)
	battle.set("targeted_enemy_index", -1)
	battle.set("pvp_duel_rival_health", int(battle.get("pvp_duel_rival_max_health")))
	battle.call("_update_hud")


func _has_visible_transition_tint(root_node: Node) -> bool:
	return _find_visible_transition_tint(root_node) != null


func _find_visible_transition_tint(node: Node) -> CanvasItem:
	if node == null:
		return null
	if node is ColorRect:
		var rect := node as ColorRect
		var name_lower := rect.name.to_lower()
		if rect.visible and rect.modulate.a > 0.05 and (name_lower.contains("turn") or name_lower.contains("transition") or name_lower.contains("tint")):
			return rect
	if node is CanvasItem:
		var item := node as CanvasItem
		var name_lower := item.name.to_lower()
		if item.visible and item.modulate.a > 0.05 and name_lower.contains("turn") and (name_lower.contains("transition") or name_lower.contains("tint")):
			return item
	for child in node.get_children():
		var found := _find_visible_transition_tint(child)
		if found != null:
			return found
	return null


func _enemy_timers(battle: Node) -> Array[int]:
	var result: Array[int] = []
	var enemies: Array = battle.get("enemies")
	for enemy_variant in enemies:
		var enemy := enemy_variant as Dictionary
		result.append(int(enemy.get("timer", 0)))
	return result


func _action_label_text(battle: Node) -> String:
	var label := battle.get("pvp_duel_action_label") as Label
	if label == null or not label.visible:
		return ""
	return label.text.strip_edges()


func _fail(message: String) -> void:
	_failures.append(message)
