extends SceneTree

const DoorMissionTestScene := preload("res://scenes/DoorMissionTestScene.tscn")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await _check_default_top_target_red()
	await _check_payload_parse_path()
	await _check_mode7_rejected()
	await _check_extended_match_rules()
	await _check_normal_four_color_payload()
	await _check_special_target_payloads()
	await _check_board_break_refill_flow()
	await _check_board_timer_waits_for_resolution()
	await _check_input_drag_connects_tiles()
	await _check_clear_path()
	await _check_fail_path()
	await _check_door_gimmick_hits()

	if _failures.is_empty():
		print("DOOR_MISSION_TEST_SCENE_SMOKE_OK")
		quit(0)
		return

	for failure in _failures:
		push_error("FAIL: %s" % failure)
	print("DOOR_MISSION_TEST_SCENE_SMOKE_FAIL")
	quit(1)


func _check_default_top_target_red() -> void:
	var scene := _new_scene()
	await process_frame
	var state: Dictionary = scene.debug_get_state()
	_expect(_as_int_array(state.get("target_types", [])) == [1, 2, 3, 4], "default door target bar starts with a red block instead of a chain target")
	_free_scene(scene)


func _check_clear_path() -> void:
	var scene := _new_scene()
	await process_frame
	_expect(scene.debug_configure_from_mission_payload(_default_ida_payload()), "IDA mode-6 payload is accepted")
	await process_frame
	var initial: Dictionary = scene.debug_get_state()
	_expect(int(initial.get("game_mode", 0)) == 6, "scene exposes gameMode 6")
	_expect(bool(initial.get("mission_payload_applied", false)), "native mission payload names are wired")
	_expect(int(initial.get("turn_limit", 0)) == 7, "TURN feeds the door timer limit")
	_expect(int(initial.get("door_gimmick_id", 0)) == 32, "door gimmick id is 32")
	_expect(_as_int_array(initial.get("target_types", [])) == [13, 2, 3, 4], "TYPE slots are target ids")
	_expect(_as_int_array(initial.get("initial_counts", [])) == [7, 7, 7, 7], "NUM slots seed initial counts")
	_expect(_as_int_array(initial.get("remaining_counts", [])) == [7, 7, 7, 7], "NUM slots are mutable counts")
	_expect(_as_int_array(initial.get("devil_timed_ids", [])) == [4, 5], "ids 4/5 are kept separate from Door")
	_expect(_as_int_array(initial.get("state_history", [])) == [5], "active state starts at 5")
	_expect(_vector_close(initial.get("view_size", []), Vector2(640.0, 1136.0)), "door scene uses production battle viewport")
	_expect(_vector_close(initial.get("board_grid_position", []), Vector2(320.0, 867.00006)), "board grid matches battle scene coordinate")
	_expect(_vector_close(initial.get("board_first_slot_position", []), Vector2(59.0, 681.0)), "first board slot matches battle scene coordinate")
	_expect(_vector_close(initial.get("board_last_slot_position", []), Vector2(582.0, 1086.0)), "last board slot matches battle scene coordinate")
	var board_positions := _as_array(initial.get("board_slot_positions", []))
	_expect(board_positions.size() > 15 and _vector_close(board_positions[15], Vector2(320.5, 834.5)), "slot 15 matches live battle sorted slot order")
	_expect(_as_nested_int_array(initial.get("board_columns", [])) == [[0, 1, 2, 3, 4], [5, 6, 7, 8], [9, 10, 11, 12, 13], [14, 15, 16, 17], [18, 19, 20, 21, 22], [23, 24, 25, 26], [27, 28, 29, 30, 31]], "board columns match live battle sorted placeholders")
	_expect(_rect_inside(initial.get("board_tile_bounds", {}), Vector2(640.0, 1136.0)), "board edge tiles fit inside play screen")
	_expect(_vector_close(initial.get("door_orb_center", []), Vector2(320.0, 402.0)), "door countdown gem is centered on door art")
	_expect(_as_array(initial.get("missing_assets", [])).is_empty(), "all referenced exact art/sound assets loaded")
	_expect(not bool(scene.debug_resolve_target_chain(13, 2)), "chain length below 3 is rejected")
	_expect(_as_int_array(scene.debug_get_state().get("remaining_counts", []))[0] == 7, "rejected chain does not decrement")

	for target_type in [13, 2, 3, 4]:
		_expect(bool(scene.debug_resolve_target_chain(target_type, 7)), "target %d chain resolves" % target_type)
		await process_frame

	var final_state: Dictionary = scene.debug_get_state()
	_expect(int(final_state.get("state_code", 0)) == 31, "all four zero counts reach state 31 clear")
	_expect(_as_int_array(final_state.get("state_history", [])) == [5, 24, 31], "clear flow follows setState 24 then doorOpenEnd state 31")
	_expect(bool(final_state.get("door_opened", false)), "state 24 door open path was entered")
	_expect(bool(final_state.get("clear_reached", false)), "doorOpenEnd clear state reached")
	_free_scene(scene)


func _check_payload_parse_path() -> void:
	var scene := _new_scene()
	await process_frame
	var payload := {
		"MISSION_INFO": {
			"STAGE_TYPE": 3,
			"TURN": 12,
			"TYPE_01": 4,
			"NUM_01": 1,
			"TYPE_02": 3,
			"NUM_02": 2,
			"TYPE_03": 2,
			"NUM_03": 3,
			"TYPE_04": 1,
			"NUM_04": 4,
			"O1_TYPE_1": 32,
			"O1_NUM_1": 1,
			"O1_POS_1": 0,
			"O1_TYPE_2": 32,
			"O1_NUM_2": 1,
			"O1_POS_2": 15,
		}
	}
	_expect(scene.debug_configure_from_mission_payload(payload), "nested MISSION_INFO payload applies")
	await process_frame
	var state: Dictionary = scene.debug_get_state()
	_expect(_as_int_array(state.get("target_types", [])) == [4, 3, 2, 1], "TYPE_01..TYPE_04 parse as target ids")
	_expect(_as_int_array(state.get("initial_counts", [])) == [1, 2, 3, 4], "NUM_01..NUM_04 parse as counts")
	_expect(_as_int_array(state.get("remaining_counts", [])) == [1, 2, 3, 4], "remaining counts start from NUM values")
	_expect(int(state.get("turn_remaining", 0)) == 12, "TURN parses into remaining timer")
	var slots := _door_slot_indices(state)
	_expect(slots == [0, 15], "payload door slots create id-32 wrappers")
	_free_scene(scene)


func _check_mode7_rejected() -> void:
	var scene := _new_scene()
	await process_frame
	var rejected: bool = bool(scene.debug_configure_from_mission_payload({
		"MISSION_INFO": {
			"STAGE_TYPE": 4,
			"TURN": 5,
			"TYPE_01": {"Q_TYPE": 1, "Q_DAM": 20},
		}
	}))
	_expect(not bool(rejected), "mode 7 boss mission payload is not accepted by door scene")
	var state: Dictionary = scene.debug_get_state()
	_expect(int(state.get("game_mode", 0)) == 6, "rejected mode 7 leaves door scene in mode 6")
	_expect(not bool(state.get("mission_payload_applied", false)), "rejected mode 7 does not mutate mission config")
	_free_scene(scene)


func _check_extended_match_rules() -> void:
	var scene := _new_scene()
	await process_frame
	var payload := {
		"MISSION_INFO": {
			"STAGE_TYPE": 3,
			"TURN": 7,
			"TYPE_01": 11,
			"NUM_01": 3,
			"TYPE_02": 0,
			"NUM_02": 9,
			"TYPE_03": 0,
			"NUM_03": 0,
			"TYPE_04": 0,
			"NUM_04": 0,
			"O1_TYPE_1": 32,
			"O1_POS_1": 15,
		}
	}
	_expect(scene.debug_configure_from_mission_payload(payload), "advanced target payload applies")
	await process_frame
	_expect(bool(scene.debug_set_tile_kind(1, "yellow")), "advanced bomb source color can be authored")
	for slot_index in [0, 2, 4]:
		_expect(bool(scene.debug_set_tile_kind(slot_index, "bomb", true)), "advanced bomb test tile can be authored")
	var initial: Dictionary = scene.debug_get_state()
	_expect(_as_int_array(initial.get("remaining_counts", [])) == [3, 0, 0, 0], "target 0 slots are inactive zero-count objectives")
	_expect(str(_tile_by_slot(initial, 0).get("display_kind", "")) == "dynamite", "advanced bomb displays as dynamite")
	_expect(bool(scene.debug_resolve_slots([1, 0, 2, 4])), "target 11 advanced special rule resolves after a source-color link")
	await process_frame
	var state: Dictionary = scene.debug_get_state()
	_expect(_as_int_array(state.get("remaining_counts", []))[0] == 0, "target 11 decrements through tile match rules")
	_expect(_as_int_array(state.get("state_history", [])) == [5, 24, 31], "advanced target completion opens and clears")
	_free_scene(scene)


func _check_normal_four_color_payload() -> void:
	var scene := _new_scene()
	await process_frame
	_expect(scene.debug_configure_from_mission_payload(_normal_four_color_payload()), "four-normal-color payload applies")
	await process_frame
	var initial: Dictionary = scene.debug_get_state()
	_expect(_as_int_array(initial.get("target_types", [])) == [1, 2, 3, 4], "normal color target ids remain supported")
	for target_type in [1, 2, 3, 4]:
		_expect(bool(scene.debug_resolve_target_chain(target_type, 3)), "normal target %d resolves" % target_type)
		await process_frame
	var state: Dictionary = scene.debug_get_state()
	_expect(_as_int_array(state.get("state_history", [])) == [5, 24, 31], "four normal targets can clear the door mission")
	_free_scene(scene)


func _check_special_target_payloads() -> void:
	var scene := _new_scene()
	await process_frame
	var payload := {
		"MISSION_INFO": {
			"STAGE_TYPE": 3,
			"TURN": 7,
			"TYPE_01": 7,
			"NUM_01": 1,
			"TYPE_02": 8,
			"NUM_02": 3,
			"TYPE_03": 13,
			"NUM_03": 1,
			"TYPE_04": 0,
			"NUM_04": 0,
			"O1_TYPE_1": 32,
			"O1_POS_1": 15,
		}
	}
	_expect(scene.debug_configure_from_mission_payload(payload), "special/gimmick target payload applies")
	await process_frame
	_expect(bool(scene.debug_set_tile_kind(1, "yellow")), "bomb target source color can be authored")
	_expect(bool(scene.debug_set_tile_kind(0, "bomb")), "bomb target test tile can be authored")
	_expect(bool(scene.debug_set_tile_kind(5, "blue")), "arrow target source color can be authored")
	for slot_index in [17, 18, 19]:
		_expect(bool(scene.debug_set_tile_kind(slot_index, "arrow")), "arrow target test tile can be authored")
	_expect(bool(scene.debug_resolve_slots([1, 0, 3])), "target 7 bomb blocks resolve from board tiles after arming")
	await process_frame
	_expect(_as_int_array(scene.debug_get_state().get("remaining_counts", []))[0] == 0, "bomb target reaches zero")
	_expect(bool(scene.debug_resolve_slots([5, 17, 18, 19])), "target 8 arrow blocks resolve from board tiles after arming")
	await process_frame
	_expect(_as_int_array(scene.debug_get_state().get("remaining_counts", []))[1] == 0, "arrow target reaches zero")
	var before_hit: Dictionary = scene.debug_get_state()
	if _as_int_array(before_hit.get("remaining_counts", []))[2] > 0:
		var hit_remaining := -1
		for _hit_index in range(3):
			hit_remaining = int(scene.debug_hit_first_door())
			await process_frame
			if hit_remaining == 0:
				break
		_expect(hit_remaining == 0, "target 13 lock/gimmick can resolve after live 3-hit door close, got %d with counts %s" % [hit_remaining, str(_as_int_array(before_hit.get("remaining_counts", [])))])
	await process_frame
	var state: Dictionary = scene.debug_get_state()
	_expect(_as_int_array(state.get("remaining_counts", [])) == [0, 0, 0, 0], "special plus gimmick targets all complete")
	_expect(_as_int_array(state.get("state_history", [])) == [5, 24, 31], "special/gimmick target completion opens and clears")
	_free_scene(scene)


func _check_board_break_refill_flow() -> void:
	var scene := _new_scene()
	await process_frame
	var payload := {
		"MISSION_INFO": {
			"STAGE_TYPE": 3,
			"TURN": 7,
			"TYPE_01": 1,
			"NUM_01": 99,
			"TYPE_02": 0,
			"NUM_02": 0,
			"TYPE_03": 0,
			"NUM_03": 0,
			"TYPE_04": 0,
			"NUM_04": 0,
			"O1_TYPE_1": 32,
			"O1_POS_1": 15,
		}
	}
	_expect(scene.debug_configure_from_mission_payload(payload), "board refill test payload applies")
	await process_frame
	for slot_index in [0, 2, 4]:
		_expect(bool(scene.debug_set_tile_kind(slot_index, "red")), "refill test red tile can be authored")
	var before_state: Dictionary = scene.debug_get_state()
	_expect(_board_tiles(before_state).size() == 32, "board starts with all 32 tile slots")
	_expect(bool(scene.debug_resolve_slots([0, 2, 4])), "board slot clear resolves")
	await process_frame
	var state: Dictionary = scene.debug_get_state()
	_expect(_as_int_array(state.get("remaining_counts", []))[0] == 96, "board tile clear decrements normal target before refill")
	_expect(_as_int_array(state.get("last_destroyed_slots", [])) == [0, 2, 4], "destroyed slots are tracked before gravity")
	var refill_slots := _as_int_array(state.get("last_refill_slots", []))
	_expect(refill_slots == [0, 1, 2], "column gravity refills only the exposed top cells in live slot order, got %s" % str(refill_slots))
	_expect(_board_tiles(state).size() == 32, "board still has all 32 tile slots after gravity refill")
	_expect(int(_tile_by_slot(state, 0).get("generation", 0)) > 0, "top of cleared column receives a generated tile")
	_expect(int(_tile_by_slot(state, 1).get("generation", 0)) > 0, "second exposed cell in the cleared column receives a generated tile")
	_expect(int(_tile_by_slot(state, 2).get("generation", 0)) > 0, "third exposed cell in the cleared column receives a generated tile")
	_expect(int(state.get("turn_remaining", 0)) == 6, "board resolve consumes one door timer tick")
	_free_scene(scene)


func _check_board_timer_waits_for_resolution() -> void:
	var scene := _new_scene(false)
	await process_frame
	var payload := {
		"MISSION_INFO": {
			"STAGE_TYPE": 3,
			"TURN": 7,
			"TYPE_01": 1,
			"NUM_01": 99,
			"TYPE_02": 0,
			"NUM_02": 0,
			"TYPE_03": 0,
			"NUM_03": 0,
			"O1_TYPE_1": 32,
			"O1_POS_1": 15,
		}
	}
	_expect(scene.debug_configure_from_mission_payload(payload), "timer wait payload applies")
	await process_frame
	for slot_index in [0, 2, 4]:
		_expect(bool(scene.debug_set_tile_kind(slot_index, "red")), "timer wait red tile can be authored")
	_expect(bool(scene.debug_resolve_slots([0, 2, 4])), "timer wait board slot clear resolves")
	var immediate_state: Dictionary = scene.debug_get_state()
	_expect(bool(immediate_state.get("resolution_in_progress", false)), "board resolve reports a pending resolution window")
	_expect(str(immediate_state.get("board_resolution_phase", "")) == "clear", "board resolve starts with a clear phase before refill")
	_expect(int(immediate_state.get("turn_remaining", 0)) == 7, "door timer waits while board clear effects are still resolving")
	await create_timer(0.22).timeout
	var refill_state: Dictionary = scene.debug_get_state()
	_expect(str(refill_state.get("board_resolution_phase", "")) == "refill", "board resolve waits for refill after clear")
	_expect(int(refill_state.get("turn_remaining", 0)) == 7, "door timer waits while board refill is still resolving")
	var tick_state: Dictionary = await _wait_for_door_turn_phase(scene, 2.0)
	_expect(bool(tick_state.get("door_turn_in_progress", false)), "door enemy-turn tick starts after board settle and before input returns")
	_expect(str(tick_state.get("board_resolution_phase", "")) == "", "door enemy-turn tick starts only after board phases are idle")
	_expect(int(tick_state.get("turn_remaining", 0)) == 7, "door timer has not finished ticking when the door turn begins")
	var final_state: Dictionary = await _wait_for_turn_remaining(scene, 6, 2.0)
	_expect(not bool(final_state.get("resolution_in_progress", false)), "board resolution window ends after visual settle")
	_expect(int(final_state.get("turn_remaining", 0)) == 6, "door timer ticks after board clear/refill effects finish")
	_free_scene(scene)

	scene = _new_scene(false)
	await process_frame
	_expect(scene.debug_configure_from_mission_payload({
		"MISSION_INFO": {
			"STAGE_TYPE": 3,
			"TURN": 7,
			"TYPE_01": 7,
			"NUM_01": 99,
			"TYPE_02": 0,
			"NUM_02": 0,
			"TYPE_03": 0,
			"NUM_03": 0,
			"O1_TYPE_1": 32,
			"O1_POS_1": 15,
		}
	}), "timer wait bomb payload applies")
	await process_frame
	_expect(bool(scene.debug_set_tile_kind(1, "yellow")), "timer wait bomb source tile can be authored")
	_expect(bool(scene.debug_set_tile_kind(0, "bomb")), "timer wait bomb tile can be authored")
	_expect(bool(scene.debug_set_tile_kind(3, "yellow")), "timer wait bomb trailing tile can be authored")
	_expect(bool(scene.debug_resolve_slots([1, 0, 3])), "timer wait bomb chain resolves")
	immediate_state = scene.debug_get_state()
	_expect(str(immediate_state.get("board_resolution_phase", "")) == "clear", "bomb chain starts by clearing the linked tiles")
	_expect(int(immediate_state.get("turn_remaining", 0)) == 7, "door timer waits while the bomb chain starts resolving")
	await create_timer(0.62).timeout
	var bomb_wave_state: Dictionary = scene.debug_get_state()
	_expect(str(bomb_wave_state.get("board_resolution_phase", "")) == "special", "bomb special wave waits before board clear/refill")
	_expect(float(bomb_wave_state.get("active_resolution_wait_seconds", 0.0)) >= 0.85, "bomb special wave waits long enough for the bomb effect before timer tick")
	_expect(int(bomb_wave_state.get("turn_remaining", 0)) == 7, "door timer still waits while the bomb wave is going off")
	var bomb_turn_state: Dictionary = await _wait_for_door_turn_phase(scene, 5.0)
	_expect(bool(bomb_turn_state.get("door_turn_in_progress", false)), "bomb chain reaches the door countdown only after board actions finish")
	_expect(str(bomb_turn_state.get("board_resolution_phase", "")) == "", "bomb chain board phases are idle before countdown")
	_expect(int(bomb_turn_state.get("turn_remaining", 0)) == 7, "door timer waits through the bomb board actions before countdown")
	final_state = await _wait_for_turn_remaining(scene, 6, 2.0)
	_expect(int(final_state.get("turn_remaining", 0)) == 6, "door timer ticks after bomb effect finishes")
	_free_scene(scene)

	scene = _new_scene(false)
	await process_frame
	_expect(scene.debug_configure_from_mission_payload({
		"MISSION_INFO": {
			"STAGE_TYPE": 3,
			"TURN": 7,
			"TYPE_01": 8,
			"NUM_01": 99,
			"TYPE_02": 0,
			"NUM_02": 0,
			"TYPE_03": 0,
			"NUM_03": 0,
			"O1_TYPE_1": 32,
			"O1_POS_1": 15,
		}
	}), "timer wait arrow payload applies")
	await process_frame
	_expect(bool(scene.debug_set_tile_kind(5, "blue")), "timer wait arrow source tile can be authored")
	for slot_index in [17, 18, 19]:
		_expect(bool(scene.debug_set_tile_kind(slot_index, "arrow")), "timer wait arrow tile can be authored")
	_expect(bool(scene.debug_resolve_slots([5, 17, 18, 19])), "timer wait arrow chain resolves")
	immediate_state = scene.debug_get_state()
	_expect(str(immediate_state.get("board_resolution_phase", "")) == "clear", "arrow chain starts by clearing the linked tiles")
	_expect(int(immediate_state.get("turn_remaining", 0)) == 7, "door timer waits while the arrow chain starts resolving")
	await create_timer(0.62).timeout
	var arrow_wave_state: Dictionary = scene.debug_get_state()
	_expect(str(arrow_wave_state.get("board_resolution_phase", "")) == "special", "arrow special wave waits before board clear/refill")
	_expect(float(arrow_wave_state.get("active_resolution_wait_seconds", 0.0)) >= 0.5, "arrow special wave waits for the arrow effect before timer tick")
	_expect(int(arrow_wave_state.get("turn_remaining", 0)) == 7, "door timer still waits while the arrow wave is going off")
	var arrow_turn_state: Dictionary = await _wait_for_door_turn_phase(scene, 5.0)
	_expect(bool(arrow_turn_state.get("door_turn_in_progress", false)), "arrow chain reaches the door countdown only after board actions finish")
	_expect(str(arrow_turn_state.get("board_resolution_phase", "")) == "", "arrow chain board phases are idle before countdown")
	_expect(int(arrow_turn_state.get("turn_remaining", 0)) == 7, "door timer waits through the door countdown windup after arrow effects")
	final_state = await _wait_for_turn_remaining(scene, 6, 2.0)
	_expect(int(final_state.get("turn_remaining", 0)) == 6, "door timer ticks after arrow effect finishes")
	_free_scene(scene)


func _check_input_drag_connects_tiles() -> void:
	var scene := _new_scene()
	await process_frame
	var payload := {
		"MISSION_INFO": {
			"STAGE_TYPE": 3,
			"TURN": 7,
			"TYPE_01": 2,
			"NUM_01": 3,
			"TYPE_02": 0,
			"NUM_02": 0,
			"TYPE_03": 0,
			"NUM_03": 0,
			"TYPE_04": 0,
			"NUM_04": 0,
			"O1_TYPE_1": 32,
			"O1_POS_1": 15,
		}
	}
	_expect(scene.debug_configure_from_mission_payload(payload), "input drag test payload applies")
	await process_frame
	_expect(bool(scene.debug_drag_slots_through_input([28, 29, 30])), "playable input drag connects adjacent matching tiles")
	await process_frame
	var state: Dictionary = scene.debug_get_state()
	_expect(_as_int_array(state.get("remaining_counts", []))[0] == 0, "playable input drag resolves the connected chain")
	_expect(_as_int_array(state.get("state_history", [])) == [5, 24, 31], "input drag can clear the door mission")
	_free_scene(scene)

	scene = _new_scene()
	await process_frame
	_expect(bool(scene.debug_hold_drag_slots_for_capture([28, 29, 30])), "selected chain can be held for visual QA")
	_free_scene(scene)


func _check_fail_path() -> void:
	var scene := _new_scene()
	await process_frame
	scene.debug_set_turn_remaining(1)
	_expect(bool(scene.debug_resolve_target_chain(1, 3)), "partial objective chain resolves before timeout")
	await process_frame
	var state: Dictionary = scene.debug_get_state()
	_expect(int(state.get("state_code", 0)) == 33, "non-complete turn at zero timer reaches fail state 33")
	_expect(bool(state.get("failed", false)), "fail flag is set")
	_expect(not bool(state.get("clear_reached", false)), "timeout does not clear the stage")
	_free_scene(scene)


func _check_door_gimmick_hits() -> void:
	var scene := _new_scene()
	await process_frame
	_expect(scene.debug_configure_from_mission_payload({
		"MISSION_INFO": {
			"STAGE_TYPE": 3,
			"TURN": 7,
			"TYPE_01": 13,
			"NUM_01": 1,
			"TYPE_02": 0,
			"NUM_02": 0,
			"TYPE_03": 0,
			"NUM_03": 0,
			"TYPE_04": 0,
			"NUM_04": 0,
			"O1_TYPE_1": 32,
			"O1_POS_1": 15,
		}
	}), "single-lock target payload applies")
	await process_frame
	var hit_remaining := int(scene.debug_hit_first_door())
	_expect(hit_remaining == 2, "door wrapper tracks first live-style hit, got %d" % hit_remaining)
	hit_remaining = int(scene.debug_hit_first_door())
	_expect(hit_remaining == 1, "door wrapper tracks second live-style hit, got %d" % hit_remaining)
	hit_remaining = int(scene.debug_hit_first_door())
	_expect(hit_remaining == 0, "door wrapper closes on third live-style hit, got %d" % hit_remaining)
	var state: Dictionary = scene.debug_get_state()
	_expect(_closed_door_slot_indices(state) == [15], "closed Door wrapper resets runtime marker and becomes a normal tile")
	_expect(_as_int_array(state.get("remaining_counts", []))[0] == 0, "door wrapper hit decrements target 13")
	_free_scene(scene)


func _new_scene(debug_fast := true) -> Node:
	var scene := DoorMissionTestScene.instantiate()
	scene.set("debug_fast_mode", debug_fast)
	if not debug_fast:
		scene.set("intro_spawn_enabled", false)
	root.add_child(scene)
	return scene


func _free_scene(scene: Node) -> void:
	if scene != null and is_instance_valid(scene):
		root.remove_child(scene)
		scene.queue_free()


func _wait_for_door_turn_phase(scene: Node, timeout_seconds: float) -> Dictionary:
	var steps := int(timeout_seconds / 0.05) + 1
	for _i in range(steps):
		var state: Dictionary = scene.debug_get_state()
		if bool(state.get("door_turn_in_progress", false)):
			return state
		await create_timer(0.05).timeout
	return scene.debug_get_state()


func _wait_for_turn_remaining(scene: Node, expected_remaining: int, timeout_seconds: float) -> Dictionary:
	var steps := int(timeout_seconds / 0.05) + 1
	for _i in range(steps):
		var state: Dictionary = scene.debug_get_state()
		if int(state.get("turn_remaining", 0)) == expected_remaining and not bool(state.get("door_turn_in_progress", false)):
			return state
		await create_timer(0.05).timeout
	return scene.debug_get_state()


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)


func _default_ida_payload() -> Dictionary:
	return {
		"MISSION_INFO": {
			"STAGE_TYPE": 3,
			"gameMode": 6,
			"TURN": 7,
			"TYPE_01": 13,
			"NUM_01": 7,
			"TYPE_02": 2,
			"NUM_02": 7,
			"TYPE_03": 3,
			"NUM_03": 7,
			"TYPE_04": 4,
			"NUM_04": 7,
			"O1_TYPE_1": 32,
			"O1_NUM_1": 1,
			"O1_POS_1": 15,
		}
	}


func _normal_four_color_payload() -> Dictionary:
	return {
		"MISSION_INFO": {
			"STAGE_TYPE": 3,
			"gameMode": 6,
			"TURN": 7,
			"TYPE_01": 1,
			"NUM_01": 3,
			"TYPE_02": 2,
			"NUM_02": 3,
			"TYPE_03": 3,
			"NUM_03": 3,
			"TYPE_04": 4,
			"NUM_04": 3,
			"O1_TYPE_1": 32,
			"O1_NUM_1": 1,
			"O1_POS_1": 15,
		}
	}


func _door_slot_indices(state: Dictionary) -> Array[int]:
	var result: Array[int] = []
	for entry in _as_array(state.get("door_slots", [])):
		var row := entry as Dictionary
		if int(row.get("gimmick_type", 0)) == 32 and int(row.get("runtime_marker", 0)) == 10:
			result.append(int(row.get("slot_index", -1)))
	result.sort()
	return result


func _closed_door_slot_indices(state: Dictionary) -> Array[int]:
	var result: Array[int] = []
	for entry in _as_array(state.get("door_slots", [])):
		var row := entry as Dictionary
		if bool(row.get("door_closed", false)) and int(row.get("runtime_marker", -1)) == 0 and int(row.get("gimmick_type", -1)) == 0:
			result.append(int(row.get("slot_index", -1)))
	result.sort()
	return result


func _board_tiles(state: Dictionary) -> Array:
	return _as_array(state.get("board_tiles", []))


func _tile_by_slot(state: Dictionary, slot_index: int) -> Dictionary:
	for entry in _board_tiles(state):
		var row := entry as Dictionary
		if int(row.get("slot_index", -1)) == slot_index:
			return row
	return {}


func _as_array(value: Variant) -> Array:
	return value if value is Array else []


func _as_int_array(value: Variant) -> Array[int]:
	var result: Array[int] = []
	if value is Array:
		for entry in value:
			result.append(int(entry))
	return result


func _as_nested_int_array(value: Variant) -> Array:
	var result := []
	if value is Array:
		for row in value:
			result.append(_as_int_array(row))
	return result


func _vector_close(value: Variant, expected: Vector2) -> bool:
	if value is not Array or (value as Array).size() < 2:
		return false
	var entries := value as Array
	var actual := Vector2(float(entries[0]), float(entries[1]))
	return actual.distance_to(expected) <= 0.01


func _rect_inside(value: Variant, screen_size: Vector2) -> bool:
	if value is not Dictionary:
		return false
	var rect := value as Dictionary
	var x := float(rect.get("x", 0.0))
	var y := float(rect.get("y", 0.0))
	var w := float(rect.get("w", 0.0))
	var h := float(rect.get("h", 0.0))
	return x >= 0.0 and y >= 0.0 and x + w <= screen_size.x and y + h <= screen_size.y
