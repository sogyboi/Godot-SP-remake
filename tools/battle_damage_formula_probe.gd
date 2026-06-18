extends SceneTree

const BattleDamageFormulaScript = preload("res://scripts/battle_damage_formula.gd")
const GameStateScript = preload("res://scripts/game_state.gd")

const SAVE_DATA_PATH := "user://player_state.json"

var _failures: Array[String] = []
var _original_save_bytes := PackedByteArray()
var _had_original_save := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_backup_save()
	_delete_save()

	var game_state := _get_or_create_game_state()
	await process_frame
	await process_frame
	if game_state.has_method("reset_session_from_seed"):
		game_state.reset_session_from_seed()
		await process_frame
		await process_frame

	var payload: Dictionary = game_state.get_active_party_battle_payload()
	var red_attack := _attack_for_color(payload, "red")
	if red_attack <= 0:
		_fail("starter red party attack did not resolve")
	else:
		_expect_damage("three_match", red_attack * 3, BattleDamageFormulaScript.calculate_party_match_damage(red_attack, 3, 0))
		_expect_damage("four_match_combo_1", int(floor(float(red_attack * 4) * 1.10)), BattleDamageFormulaScript.calculate_party_match_damage(red_attack, 4, 1))
		_expect_damage("six_match_combo_3", int(floor(float(red_attack * 6) * 1.25)), BattleDamageFormulaScript.calculate_party_match_damage(red_attack, 6, 3))
		_expect_damage("large_combo_9", int(floor(float(red_attack * 12) * 1.46)), BattleDamageFormulaScript.calculate_party_match_damage(red_attack, 12, 9))
		_expect_damage("large_combo_cap", int(floor(float(red_attack * 16) * 1.48)), BattleDamageFormulaScript.calculate_party_match_damage(red_attack, 16, 13))
		_expect_damage("weakness", int(floor(float(red_attack * 3) * 1.5)), BattleDamageFormulaScript.calculate_party_match_damage(red_attack, 3, 0, 1.0, true))
		var old_split_ramp := int(round(float(red_attack * 6) * 1.30))
		var recovered_table_damage := BattleDamageFormulaScript.calculate_party_match_damage(red_attack, 6, 3)
		if recovered_table_damage >= old_split_ramp:
			_fail("combo table did not reduce the old split-ramp six-match damage")

	_restore_save()

	if _failures.is_empty():
		print("BATTLE_DAMAGE_FORMULA_PROBE_OK")
		quit(0)
		return

	for failure in _failures:
		push_error(failure)
	quit(1)


func _get_or_create_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		return existing
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	root.add_child(game_state)
	return game_state


func _attack_for_color(payload: Dictionary, color: String) -> int:
	var attacks: Dictionary = payload.get("attacks", {})
	return maxi(int(attacks.get(color, 0)), 0)


func _expect_damage(label: String, expected: int, actual: int) -> void:
	if actual != expected:
		_fail("%s damage was %d instead of %d" % [label, actual, expected])


func _backup_save() -> void:
	_had_original_save = FileAccess.file_exists(SAVE_DATA_PATH)
	if _had_original_save:
		_original_save_bytes = FileAccess.get_file_as_bytes(SAVE_DATA_PATH)


func _restore_save() -> void:
	if _had_original_save:
		var file := FileAccess.open(SAVE_DATA_PATH, FileAccess.WRITE)
		if file != null:
			file.store_buffer(_original_save_bytes)
			file.close()
		return
	_delete_save()


func _delete_save() -> void:
	if not FileAccess.file_exists(SAVE_DATA_PATH):
		return
	var absolute_path := ProjectSettings.globalize_path(SAVE_DATA_PATH)
	var remove_error := DirAccess.remove_absolute(absolute_path)
	if remove_error != OK and FileAccess.file_exists(SAVE_DATA_PATH):
		_fail("unable to delete probe save at %s (err=%d)" % [absolute_path, remove_error])


func _fail(message: String) -> void:
	_failures.append(message)
