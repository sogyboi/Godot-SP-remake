extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := _create_isolated_game_state()
	var card: Dictionary = game_state.get("card_catalog").find_card_by_id(655)
	card["id"] = 900655
	card["catalog_id"] = 655
	var payload: Dictionary = game_state.call("build_party_payload_from_cards", [card, null, null, null])
	var cards: Array = payload.get("cards", []) if payload.get("cards", []) is Array else []
	var battle_card := _as_dictionary(cards[0] if not cards.is_empty() else {})
	var contributions := _as_dictionary(battle_card.get("attack_contributions", {}))
	var battle_attack := int(battle_card.get("battle_attack", 0))
	_expect(_same_string_array(battle_card.get("type_colors", []), ["red", "yellow"]), "Battle card missing red+yellow type_colors.")
	_expect(int(contributions.get("red", 0)) > 0 and int(contributions.get("yellow", 0)) > 0, "Dual card did not split attack contributions.")
	_expect(int(contributions.get("red", 0)) + int(contributions.get("yellow", 0)) == battle_attack, "Split contributions did not preserve total ATK.")
	var attacks := _as_dictionary(payload.get("attacks", {}))
	_expect(int(attacks.get("red", 0)) == int(contributions.get("red", 0)), "Payload red attack did not use split contribution.")
	_expect(int(attacks.get("yellow", 0)) == int(contributions.get("yellow", 0)), "Payload yellow attack did not use split contribution.")
	_expect(int(attacks.get("blue", 0)) == 0 and int(attacks.get("green", 0)) == 0, "Payload leaked dual attack into unmatched colors.")
	if is_instance_valid(game_state):
		game_state.queue_free()
	await process_frame
	_finish("MULTICOLOR_BATTLE_PAYLOAD_SMOKE_OK", "MULTICOLOR_BATTLE_PAYLOAD_SMOKE_FAIL")


func _create_isolated_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.queue_free()
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta("codex_disable_persistence", true)
	root.add_child(game_state)
	return game_state


func _same_string_array(value: Variant, expected: Array) -> bool:
	if value is not Array or (value as Array).size() != expected.size():
		return false
	for index in range(expected.size()):
		if str((value as Array)[index]) != str(expected[index]):
			return false
	return true


func _as_dictionary(value: Variant) -> Dictionary:
	return value as Dictionary if value is Dictionary else {}


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _finish(ok_marker: String, fail_marker: String) -> void:
	if _failures.is_empty():
		print(ok_marker)
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print(fail_marker)
	quit(1)
