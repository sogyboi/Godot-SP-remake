extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")
const TEST_DISABLE_SAVE_META := "codex_disable_persistence"

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta(TEST_DISABLE_SAVE_META, true)
	root.add_child(state)
	if state.has_method("complete_profile_setup"):
		state.call("complete_profile_setup", "Guild Defeat", "res://ref/sprites/qb_t_288.png")
	if state.has_method("auto_fill_guild_party"):
		state.call("auto_fill_guild_party")
	await process_frame

	var start: Dictionary = state.call("start_guild_battle")
	_expect(not start.is_empty() and str(start.get("error", "")) == "", "Guild War starts for defeat damage smoke")
	var guild_meta: Dictionary = _as_dictionary(start.get("guild_war", {}))
	var match_id := str(guild_meta.get("match_id", start.get("match_id", "")))
	var result: Dictionary = state.call("commit_guild_battle_result", start, false, {
		"match_id": match_id,
		"damage_dealt": 900,
		"boss_damage_dealt": 900,
		"damage_taken": 1200,
	})
	_expect(bool(result.get("committed", false)), "Guild War defeat result commits")
	_expect(not bool(result.get("victory", true)), "Guild War defeat result preserves defeat state")
	_expect(int(result.get("boss_damage_dealt", 0)) >= 900, "Guild War defeat result records boss damage")
	var snapshot: Dictionary = state.call("get_guild_state")
	var war: Dictionary = _as_dictionary(snapshot.get("war_snapshot", snapshot.get("war", {})))
	_expect(int(war.get("weekly_losses", 0)) >= 1, "Guild War defeat increments weekly losses")
	_expect(int(war.get("weekly_boss_damage", 0)) >= 900, "Guild War defeat contributes to weekly boss progress")
	_expect(bool(war.get("reward_available", false)), "Guild War defeat with real damage unlocks weekly participation reward")
	var report: Dictionary = state.call("build_guild_war_result_report")
	_expect(str(report.get("body", "")).contains("DEFEAT") and str(report.get("body", "")).contains("Boss"), "Guild War result report shows defeat damage/progress")

	if is_instance_valid(state):
		state.queue_free()
	await process_frame

	if _failures.is_empty():
		print("GUILD_WAR_DAMAGE_DEFEAT_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
		print("GUILD_WAR_DAMAGE_DEFEAT_FAIL:%s" % failure)
	quit(1)


func _as_dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	if not _failures.has(message):
		_failures.append(message)
