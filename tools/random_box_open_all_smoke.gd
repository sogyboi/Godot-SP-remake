extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := _get_or_create_game_state()
	_seed_box_inventory(game_state)
	_check_batch_open_api(game_state)
	await _check_random_box_menu(game_state)

	if _failures.is_empty():
		print("RANDOM_BOX_OPEN_ALL_SMOKE_OK")
		quit(0)
		return
	for failure: String in _failures:
		push_error("FAIL: %s" % failure)
	print("RANDOM_BOX_OPEN_ALL_SMOKE_FAIL")
	quit(1)


func _get_or_create_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.set_meta("codex_disable_persistence", true)
		return existing
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta("codex_disable_persistence", true)
	root.add_child(game_state)
	return game_state


func _seed_box_inventory(game_state: Node) -> void:
	var profile: Dictionary = game_state.get("player_profile") if game_state.get("player_profile") is Dictionary else {}
	profile["random_box"] = 4
	profile["super_random_box"] = 3
	profile["super_random_keys"] = [2, 1, 0, 0, 0, 0]
	game_state.set("player_profile", profile)


func _check_batch_open_api(game_state: Node) -> void:
	var random_result: Dictionary = game_state.open_inventory_boxes("random_box", -1) if game_state.has_method("open_inventory_boxes") else {}
	_expect(int(random_result.get("opened_count", 0)) == 4, "Random Box open-all consumes the full available count")
	_expect(_grant_count(random_result) >= 4, "Random Box open-all returns every granted reward for the chest sequence")
	var profile: Dictionary = game_state.get("player_profile")
	_expect(int(profile.get("random_box", -1)) == 0, "Random Box counter reaches zero after open-all")

	var super_result: Dictionary = game_state.open_inventory_boxes("super_random_box", -1) if game_state.has_method("open_inventory_boxes") else {}
	_expect(int(super_result.get("opened_count", 0)) == 3, "Super Random Box open-all consumes the full available count")
	_expect(_grant_count(super_result) >= 3, "Super Random Box open-all returns every granted reward for the chest sequence")
	profile = game_state.get("player_profile")
	_expect(int(profile.get("super_random_box", -1)) == 0, "Super Random Box counter reaches zero after open-all")
	var keys: Array = profile.get("super_random_keys", []) if profile.get("super_random_keys", []) is Array else []
	_expect(keys == [0, 0, 0, 0, 0, 0], "Super Random Box open-all drains available super key slots alongside boxes")

	profile["super_random_box"] = 2
	profile["super_random_keys"] = [0, 0, 0, 0, 0, 0]
	game_state.set("player_profile", profile)
	var missing_key_result: Dictionary = game_state.open_inventory_boxes("super_random_box", -1) if game_state.has_method("open_inventory_boxes") else {}
	_expect(not bool(missing_key_result.get("ok", true)), "Super Random Box refuses to open without keys")
	profile = game_state.get("player_profile")
	_expect(int(profile.get("super_random_box", -1)) == 2, "Super Random Box missing-key failure preserves boxes")


func _check_random_box_menu(game_state: Node) -> void:
	_seed_box_inventory(game_state)
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	await process_frame
	menu.call("_show_screen", "randombox", false)
	menu.call("_refresh_random_box_menu")
	await process_frame
	var random_all := _node(menu, "Canvas/ContentLayer/Screens/RandomboxMenu/RecoveredLayout/Scroll/Content/BoxRow0/OpenAllButton") as TextureButton
	var super_all := _node(menu, "Canvas/ContentLayer/Screens/RandomboxMenu/RecoveredLayout/Scroll/Content/BoxRow1/OpenAllButton") as TextureButton
	_expect(random_all != null and str(random_all.get_meta("action", "")) == "ui:box_open_all:0", "Random Box row exposes an open-all action")
	_expect(super_all != null and str(super_all.get_meta("action", "")) == "ui:box_open_all:1", "Super Random Box row exposes an open-all action")
	if random_all != null:
		var label := random_all.get_node_or_null("Text") as Label
		_expect(label != null and label.text.contains("x4"), "Random Box open-all button shows the available batch count")
	if super_all != null:
		var label := super_all.get_node_or_null("Text") as Label
		_expect(label != null and label.text.contains("x3"), "Super Random Box open-all button shows the available batch count")
	if is_instance_valid(menu):
		menu.queue_free()
	await process_frame


func _grant_count(result: Dictionary) -> int:
	var grants: Array = result.get("grants", []) if result.get("grants", []) is Array else []
	return grants.size()


func _node(root_node: Node, path: String) -> Node:
	return root_node.get_node_or_null(path)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	if _failures.has(message):
		return
	_failures.append(message)
