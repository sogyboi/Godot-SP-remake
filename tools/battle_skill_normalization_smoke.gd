extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")
const NORMALIZED_PATH := "res://data/battle_skill_new_normalized.json"

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_check_normalized_payload()

	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	root.add_child(game_state)
	await process_frame
	await process_frame

	_check_game_state_merge(game_state)

	game_state.queue_free()
	await process_frame

	if _failures.is_empty():
		print("BATTLE_SKILL_NORMALIZATION_SMOKE_OK")
		quit(0)
		return

	print("BATTLE_SKILL_NORMALIZATION_SMOKE_FAIL")
	for failure in _failures:
		push_error(failure)
	quit(1)


func _check_normalized_payload() -> void:
	var payload := _load_json_dictionary(NORMALIZED_PATH)
	var rows: Array = payload.get("battle_skill_new", []) if payload.get("battle_skill_new", []) is Array else []
	var source: Dictionary = payload.get("source", {}) if payload.get("source", {}) is Dictionary else {}
	_expect(int(payload.get("schema_version", 0)) == 1, "normalized payload schema_version is 1")
	_expect(rows.size() == 81, "normalized payload should contain 81 OG cache rows, got %d" % rows.size())
	_expect(int(source.get("row_count", 0)) == 81, "normalized source row_count should be 81")
	_expect_row(rows, 64, {"para": 13, "pos": 50, "name_key": "BA_SK_64"})
	_expect_row(rows, 70, {"para": 0, "turns": 4, "pos": 20, "name_key": "BA_SK_70"})
	_expect_row(rows, 75, {"para": 2200, "turns": 3, "pos": 80, "name_key": "BA_SK_75"})
	_expect_row(rows, 80, {"para": 30, "para2": 3, "turns": 1, "pos": 40, "name_key": "BA_SK_80"})


func _check_game_state_merge(game_state: Node) -> void:
	_expect_definition(game_state, 64, {
		"type": 25,
		"para": 13,
		"pos": 50,
		"name": "BA_SK_64",
	})
	_expect_definition(game_state, 70, {
		"type": 27,
		"para": 0,
		"pos": 20,
		"name": "BA_SK_70",
		"battle_skill_turns": 4,
	})
	_expect_definition(game_state, 75, {
		"type": 29,
		"para": 2200,
		"pos": 80,
		"name": "BA_SK_75",
		"battle_skill_turns": 3,
	})
	_expect_definition(game_state, 80, {
		"type": 32,
		"para": 30,
		"para_2": 3,
		"battle_skill_turns": 1,
		"name": "BA_SK_80",
	})


func _expect_row(rows: Array, key: int, expectations: Dictionary) -> void:
	if key <= 0 or key > rows.size():
		_fail("Missing normalized row for key %d." % key)
		return
	var row_variant: Variant = rows[key - 1]
	if row_variant is not Dictionary:
		_fail("Normalized row %d is not a dictionary." % key)
		return
	var row := row_variant as Dictionary
	_expect(int(row.get("key", 0)) == key, "normalized row %d should carry key=%d" % [key, key])
	for field in expectations.keys():
		var expected: Variant = expectations[field]
		var actual: Variant = row.get(field, null)
		_expect(_variant_matches(actual, expected), "normalized row %d field %s expected %s, got %s" % [key, field, str(expected), str(actual)])


func _expect_definition(game_state: Node, key: int, expectations: Dictionary) -> void:
	var definition: Dictionary = game_state.call("get_battle_skill_definition", key)
	if definition.is_empty():
		_fail("GameState did not expose definition for battle skill key %d." % key)
		return
	for field in expectations.keys():
		var expected: Variant = expectations[field]
		var actual: Variant = definition.get(field, null)
		_expect(_variant_matches(actual, expected), "definition %d field %s expected %s, got %s" % [key, field, str(expected), str(actual)])
	if key >= 64 and key <= 81:
		_expect(str(definition.get("name", "")).begins_with("BA_SK_"), "definition %d should keep OG cache label key instead of fallback prose" % key)


func _load_json_dictionary(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		_fail("Missing JSON file: %s" % path)
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		_fail("Could not open JSON file: %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is not Dictionary:
		_fail("JSON file did not parse to a dictionary: %s" % path)
		return {}
	return parsed as Dictionary


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _variant_matches(actual: Variant, expected: Variant) -> bool:
	match typeof(expected):
		TYPE_INT, TYPE_FLOAT:
			return int(actual) == int(expected)
		_:
			return str(actual) == str(expected)


func _fail(message: String) -> void:
	_failures.append(message)
