extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := _create_isolated_game_state()
	var raw_akayu := _raw_card_by_id(683)
	_expect(not raw_akayu.is_empty(), "Raw Akayu row 683 was not found.")
	_expect(str(raw_akayu.get("type", "")) == "Chaser", "Raw Akayu fixture no longer carries the legacy Chaser type.")
	_expect(_same_string_array(raw_akayu.get("type_colors", []), []), "Raw Akayu fixture should start without type_colors.")
	_expect(int(raw_akayu.get("element_code", 0)) == 10, "Raw Akayu fixture should preserve the legacy element code 10.")

	var owned_akayu := raw_akayu.duplicate(true)
	owned_akayu["id"] = 900683
	owned_akayu["catalog_id"] = 683
	owned_akayu["asset_id"] = 683
	owned_akayu["level"] = 1
	owned_akayu["card_exp"] = 0
	game_state.set("owned_cards", [owned_akayu])
	game_state.set("active_party", [owned_akayu, null, null, null])

	var payload: Dictionary = game_state.call("build_party_payload_from_cards", [owned_akayu, null, null, null])
	var cards: Array = payload.get("cards", []) if payload.get("cards", []) is Array else []
	var battle_card := _as_dictionary(cards[0] if not cards.is_empty() else {})
	_expect(_same_string_array(battle_card.get("type_colors", []), ["green", "blue"]), "Combat payload did not resolve Akayu to green+blue.")
	_expect(str(battle_card.get("primary_color", "")) == "green", "Combat payload did not set Akayu primary_color green.")
	_expect(str(battle_card.get("secondary_color", "")) == "blue", "Combat payload did not set Akayu secondary_color blue.")
	_expect(int(battle_card.get("class_id", 0)) == 9, "Combat payload did not resolve Akayu class_id 9.")
	_expect(str(battle_card.get("og_class_label", "")) == "Bishop", "Combat payload did not resolve Akayu as Bishop.")

	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(6)

	var menu_card: Dictionary = menu.call("_find_card_by_id", 900683)
	_expect(not menu_card.is_empty(), "Owned Akayu was not present in the menu card index.")
	_expect(_same_string_array(menu_card.get("type_colors", []), ["green", "blue"]), "Menu did not resolve owned Akayu to green+blue.")
	_expect(str(menu_card.get("primary_color", "")) == "green", "Menu did not set Akayu primary_color green.")
	_expect(str(menu_card.get("secondary_color", "")) == "blue", "Menu did not set Akayu secondary_color blue.")
	_expect(int(menu_card.get("class_id", 0)) == 9, "Menu did not resolve Akayu class_id 9.")
	_expect(str(menu_card.get("role_name", "")) == "Bishop", "Menu did not resolve Akayu role_name Bishop.")
	_expect(str(menu.call("_card_type_frame_texture_path", menu_card)) == "res://ref/sprites/card_frame_hero_bishop_m.png", "Menu rendered the wrong Akayu frame.")
	_expect(str(menu.call("_party_ring_key_for_card", menu_card, 0)) == "green_blue", "Menu party ring key did not resolve Akayu as green_blue.")

	var keys: Array = menu.call("_card_filter_type_keys", menu_card)
	_expect(keys.has("dual"), "Menu filter keys did not include dual for Akayu.")
	_expect(keys.has("archer") and keys.has("mage"), "Menu filter keys did not include green and blue filters for Akayu.")
	_expect(not keys.has("thief"), "Menu filter keys incorrectly exposed yellow/thief for Akayu.")

	if is_instance_valid(menu):
		menu.queue_free()
	if is_instance_valid(game_state):
		game_state.queue_free()
	await _settle_frames(2)
	_finish("AKAYU_MULTICOLOR_CONSISTENCY_SMOKE_OK", "AKAYU_MULTICOLOR_CONSISTENCY_SMOKE_FAIL")


func _raw_card_by_id(card_id: int) -> Dictionary:
	if not FileAccess.file_exists("res://data/card_database.json"):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/card_database.json"))
	if parsed is not Dictionary:
		return {}
	var cards: Variant = (parsed as Dictionary).get("cards", [])
	if cards is not Array:
		return {}
	for card_variant: Variant in cards:
		if card_variant is not Dictionary:
			continue
		var card := card_variant as Dictionary
		if int(card.get("id", 0)) == card_id:
			return card.duplicate(true)
	return {}


func _create_isolated_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		root.remove_child(existing)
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


func _settle_frames(count: int) -> void:
	for _i in range(count):
		await process_frame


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
