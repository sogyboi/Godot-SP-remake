extends SceneTree

const StateFixtureForge := preload("res://scripts/state_fixture_forge.gd")
const GameStateScript := preload("res://scripts/game_state.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta("codex_disable_persistence", true)
	state.set_meta("codex_allow_online_persistence", false)
	root.add_child(state)
	await process_frame
	for fixture_id in StateFixtureForge.fixture_ids():
		var result := StateFixtureForge.apply_fixture(state, str(fixture_id), {"reset": true})
		if not bool(result.get("ok", false)):
			_failures.append("fixture failed: %s" % str(fixture_id))
			continue
		var snapshot: Dictionary = result.get("snapshot", {})
		if snapshot.is_empty():
			_failures.append("fixture snapshot empty: %s" % str(fixture_id))
		var profile: Dictionary = snapshot.get("profile", {})
		if str(fixture_id) == "first_login" and bool(profile.get("profile_setup_complete", true)):
			_failures.append("first_login should leave profile setup incomplete")
		if str(fixture_id) == "low_currency" and int(profile.get("gems", 99)) > 12:
			_failures.append("low_currency did not lower gems")
		if str(fixture_id) == "social_cache_loaded" and str(profile.get("friend_code", "")) == "":
			_failures.append("social_cache_loaded missing friend code")
	if _failures.is_empty():
		print("STATE_FIXTURE_FORGE_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
		print("FAIL: %s" % failure)
	print("STATE_FIXTURE_FORGE_SMOKE_FAIL")
	quit(1)
