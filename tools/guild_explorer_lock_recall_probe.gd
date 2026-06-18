extends SceneTree

const GameStateScript = preload("res://scripts/game_state.gd")

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta("codex_disable_persistence", true)
	root.add_child(state)
	await process_frame
	await process_frame

	if state.has_method("auto_fill_guild_explorer_party"):
		state.auto_fill_guild_explorer_party()
	var candidates_before: Array = state.get_guild_explorer_picker_candidates([0])
	var dispatch: Dictionary = state.start_guild_explorer_dispatch(0, 0)
	if str(dispatch.get("error", "")) != "":
		_fail("dispatch failed: %s" % str(dispatch.get("error", "")))
	var snapshot: Dictionary = state.get_guild_explorer_snapshot()
	var locked_ids: Array = snapshot.get("locked_party_ids", [])
	if not state.is_guild_explorer_party_locked():
		_fail("explorer party was not locked after dispatch")
	if locked_ids.is_empty():
		_fail("dispatch did not store locked_party_ids")
	if not state.get_guild_explorer_picker_candidates([0]).is_empty():
		_fail("picker candidates remained available while explorer party was locked")
	var replacement_id := _first_candidate_not_in(candidates_before, locked_ids)
	if replacement_id > 0 and state.set_guild_explorer_party_slot(0, replacement_id):
		_fail("set_guild_explorer_party_slot succeeded while explorer party was locked")

	var recall: Dictionary = state.recall_guild_explorer_team(0)
	if str(recall.get("error", "")) != "":
		_fail("recall failed: %s" % str(recall.get("error", "")))
	if state.is_guild_explorer_party_locked():
		_fail("explorer party stayed locked after recall")
	if replacement_id > 0 and not state.set_guild_explorer_party_slot(0, replacement_id):
		_fail("set_guild_explorer_party_slot failed after recall unlocked the party")

	if _failures.is_empty():
		print("GUILD_EXPLORER_LOCK_RECALL_OK")
	else:
		for failure in _failures:
			push_error(failure)
	quit(1 if not _failures.is_empty() else 0)


func _first_candidate_not_in(candidates: Array, blocked_ids: Array) -> int:
	var blocked := {}
	for id_variant in blocked_ids:
		blocked[int(id_variant)] = true
	for candidate_variant in candidates:
		if candidate_variant is not Dictionary:
			continue
		var candidate := candidate_variant as Dictionary
		var owned_id := int(candidate.get("id", -1))
		if owned_id > 0 and not blocked.has(owned_id):
			return owned_id
	return -1


func _fail(message: String) -> void:
	_failures.append(message)
