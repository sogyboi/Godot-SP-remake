extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")
const TEST_DISABLE_SAVE_META := "codex_disable_persistence"
const TEST_ONLINE_SOCIAL_MOCK_META := "codex_mock_online_social"

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta(TEST_DISABLE_SAVE_META, true)
	state.set_meta(TEST_ONLINE_SOCIAL_MOCK_META, true)
	root.add_child(state)
	_reset_to_starter_state(state)
	if state.has_method("complete_profile_setup"):
		state.call("complete_profile_setup", "Hellboss Smoke", "res://ref/sprites/qb_t_288.png")
	await process_frame

	_check_scaling(state)
	_check_spawn_help_defeat_and_respawn(state)
	_check_stage_clear_hook_does_not_break_progress(state)

	if is_instance_valid(state):
		state.queue_free()
	await process_frame

	if _failures.is_empty():
		print("HELLBOSS_ENCOUNTER_FLOW_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("HELLBOSS_ENCOUNTER_FLOW_SMOKE_FAIL")
	quit(1)


func _check_scaling(state: Node) -> void:
	var level_1: Dictionary = state.call("_hellboss_scaled_stats", 1, 1)
	var level_10: Dictionary = state.call("_hellboss_scaled_stats", 10, 1)
	var level_30: Dictionary = state.call("_hellboss_scaled_stats", 30, 1)
	_expect(int(level_1.get("max_hp", 0)) > 0, "Hellboss level 1 HP should be positive.")
	_expect(int(level_10.get("max_hp", 0)) > int(level_1.get("max_hp", 0)), "Hellboss HP should scale upward by level 10.")
	_expect(int(level_30.get("max_hp", 0)) > int(level_10.get("max_hp", 0)), "Hellboss HP should scale upward by level 30.")
	_expect(int(level_10.get("attack", 0)) > int(level_1.get("attack", 0)), "Hellboss attack should scale upward by level 10.")
	_expect(int(level_30.get("attack", 0)) > int(level_10.get("attack", 0)), "Hellboss attack should scale upward by level 30.")


func _check_spawn_help_defeat_and_respawn(state: Node) -> void:
	var spawn: Dictionary = state.call("debug_force_hellboss_spawn_after_mission", "land1_1_0_1", 1)
	_expect(bool(spawn.get("spawned", false)), "Forced mission clear should spawn a Hellboss.")
	var active: Dictionary = spawn.get("active", {}) if spawn.get("active", {}) is Dictionary else {}
	var instance_id := str(active.get("instance_id", ""))
	_expect(instance_id != "", "Hellboss spawn should have an instance id.")
	_expect(int(active.get("level", 0)) == 1, "First Hellboss should start at level 1.")
	var battle_config: Dictionary = state.call("build_hellboss_battle_config")
	var stages: Array = battle_config.get("stages", []) if battle_config.get("stages", []) is Array else []
	var enemies: Array = stages[0] if not stages.is_empty() and stages[0] is Array else []
	var enemy: Dictionary = enemies[0] if not enemies.is_empty() and enemies[0] is Dictionary else {}
	_expect(str(battle_config.get("mode_tag", "")) == "hellboss", "Hellboss battle config should use hellboss mode_tag.")
	_expect(int(enemy.get("max_health", 0)) == int(active.get("current_hp", 0)), "Hellboss battle enemy HP should match active encounter HP.")
	_expect(int(enemy.get("damage", 0)) == int(active.get("attack", 0)), "Hellboss battle enemy attack should match active encounter attack.")

	var before_friend_point := int(state.player_profile.get("friend_point", 0))
	var helper: Dictionary = state.call("friend_help_hellboss", "FR-HELP-1", 100, "Helper One")
	_expect(bool(helper.get("ok", false)), "Friend helper attack should succeed.")
	_expect(int(helper.get("hp_after", 0)) == maxi(int(active.get("current_hp", 0)) - 100, 0), "Friend helper damage should reduce Hellboss HP.")
	_expect(int(state.player_profile.get("friend_point", 0)) > before_friend_point, "Friend helper reward should grant friend points.")
	var duplicate: Dictionary = state.call("friend_help_hellboss", "FR-HELP-1", 100, "Helper One")
	_expect(bool(duplicate.get("duplicate", false)) and bool(duplicate.get("already_helped", false)), "Same friend should not help the same Hellboss twice.")

	var remaining_damage := int(helper.get("hp_after", 0))
	var defeat: Dictionary = state.call("commit_hellboss_attack", instance_id, remaining_damage, "owner")
	_expect(bool(defeat.get("defeated", false)), "Owner attack should defeat Hellboss when damage reaches remaining HP.")
	var defeated_snapshot: Dictionary = state.call("get_hellboss_snapshot")
	_expect(int(defeated_snapshot.get("next_level", 0)) == 2, "Defeating level 1 Hellboss should advance next_level to 2.")
	var history: Array = defeated_snapshot.get("history", []) if defeated_snapshot.get("history", []) is Array else []
	_expect(history.size() == 1, "Hellboss defeat should write one history row.")
	var owner_grants: Array = defeat.get("owner_grants", []) if defeat.get("owner_grants", []) is Array else []
	_expect(owner_grants.size() > 0, "Hellboss defeat should grant owner rewards.")

	var respawn: Dictionary = state.call("debug_force_hellboss_spawn_after_mission", "land1_1_0_2", 2)
	_expect(bool(respawn.get("spawned", false)), "Next mission after defeat should spawn the next Hellboss.")
	var next_active: Dictionary = respawn.get("active", {}) if respawn.get("active", {}) is Dictionary else {}
	_expect(int(next_active.get("level", 0)) == 2, "Second Hellboss should use the advanced level.")

	var next_instance_id := str(next_active.get("instance_id", ""))
	var next_remaining_hp := int(next_active.get("current_hp", 0))
	_expect(bool(state.call("commit_hellboss_attack", next_instance_id, next_remaining_hp, "owner").get("defeated", false)), "Second Hellboss should be defeatable before event-path spawn check.")
	_expect(bool(state.call("register_system_event", "quest_battle_clear", 1, {
		"stage_id": "hellboss_event_stage",
		"hellboss_force_spawn": true,
	})), "Quest battle clear event should roll Hellboss encounter state.")
	var event_snapshot: Dictionary = state.call("get_hellboss_snapshot")
	_expect(bool(event_snapshot.get("active_available", false)), "Quest battle clear event should make a forced Hellboss encounter available.")
	var event_active: Dictionary = event_snapshot.get("active", {}) if event_snapshot.get("active", {}) is Dictionary else {}
	_expect(str(event_active.get("spawned_after_stage_id", "")) == "hellboss_event_stage", "Event-path Hellboss spawn should remember the quest stage id.")


func _check_stage_clear_hook_does_not_break_progress(state: Node) -> void:
	var cleared := bool(state.call("record_quest_stage_clear", "", 0, -1, 0, "hellboss_hook_stage"))
	_expect(cleared, "Quest stage clear should still record after Hellboss hook.")
	_expect(bool(state.call("is_quest_stage_cleared", "hellboss_hook_stage")), "Quest stage clear hook should preserve quest progress.")


func _reset_to_starter_state(state: Node) -> void:
	if not state.has_method("_load_starter_state") or not state.has_method("_apply_state_data"):
		return
	var starter: Variant = state.call("_load_starter_state")
	if starter is Dictionary:
		state.call("_apply_state_data", starter)


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	if not _failures.has(message):
		_failures.append(message)
