extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := _create_isolated_game_state()
	var dual_card: Dictionary = game_state.get("card_catalog").find_card_by_id(657)
	dual_card["id"] = 900657
	dual_card["catalog_id"] = 657
	game_state.set("owned_cards", [dual_card])
	game_state.set("active_party", [null, null, null, null])
	var red_candidates: Array = game_state.call("get_owned_cards_for_color", "red")
	var blue_candidates: Array = game_state.call("get_owned_cards_for_color", "blue")
	var green_candidates: Array = game_state.call("get_owned_cards_for_color", "green")
	_expect(red_candidates.size() == 1, "Dual card did not satisfy red party candidates.")
	_expect(blue_candidates.size() == 1, "Dual card did not satisfy blue party candidates.")
	_expect(green_candidates.is_empty(), "Dual card incorrectly satisfied green party candidates.")
	_expect(bool(game_state.call("set_party_slot", 0, 900657, false)), "Dual card could not be assigned to red slot.")
	_expect(bool(game_state.call("set_party_slot", 1, 900657, false)), "Dual card could not be moved to blue slot.")
	var active_party: Array = game_state.get("active_party")
	var count := 0
	for card_variant in active_party:
		if card_variant is Dictionary and int((card_variant as Dictionary).get("id", -1)) == 900657:
			count += 1
	_expect(count == 1, "Dual card occupied more than one party slot after move.")
	game_state.call("auto_fill_party")
	active_party = game_state.get("active_party")
	count = 0
	for card_variant in active_party:
		if card_variant is Dictionary and int((card_variant as Dictionary).get("id", -1)) == 900657:
			count += 1
	_expect(count == 1, "Auto-fill duplicated one dual card across multiple party slots.")

	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(6)
	var menu_card: Dictionary = menu.call("_find_catalog_card_by_id", 657)
	var keys: Array = menu.call("_card_filter_type_keys", menu_card)
	_expect(keys.has("dual"), "Menu filter did not expose DUAL.")
	_expect(keys.has("warrior") and keys.has("mage"), "Menu filter did not expose both base color filters.")
	_expect(str(menu.call("_card_search_blob", menu_card)).contains("dual"), "Search blob did not include dual token.")
	if is_instance_valid(menu):
		menu.queue_free()
	if is_instance_valid(game_state):
		game_state.queue_free()
	await _settle_frames(2)
	_finish("MULTICOLOR_FILTER_PARTY_SMOKE_OK", "MULTICOLOR_FILTER_PARTY_SMOKE_FAIL")


func _create_isolated_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.queue_free()
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta("codex_disable_persistence", true)
	root.add_child(game_state)
	return game_state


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
