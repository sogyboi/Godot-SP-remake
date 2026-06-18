extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var state := _get_or_create_game_state()
	state.set_meta("codex_disable_persistence", true)

	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	await process_frame

	menu.call("_show_screen", "party", false)
	await process_frame
	await process_frame

	var selected_slot := int(menu.get("_selected_party_slot"))
	var selected: Dictionary = menu.call("_party_card_for_slot", selected_slot)
	if selected.is_empty():
		_fail("Party screen did not resolve a selected card.")
	else:
		var expected_skill := str(menu.call("_player_facing_battle_skill_text", selected, "STRIKE"))
		var party_skill := menu.get_node_or_null("Canvas/ContentLayer/Screens/PartyMenu/SelectedInfo/StatPanel/SkillValue") as Label
		if party_skill == null:
			_fail("Party selected-card skill label is missing.")
		elif party_skill.text != expected_skill:
			_fail("Party selected-card skill text mismatch. expected='%s' actual='%s'" % [expected_skill, party_skill.text])

		menu.call("_show_card_info_popup", int(selected.get("id", 0)), "owned")
		await process_frame
		await process_frame
		var popup_skill := menu.get_node_or_null("Canvas/OverlayLayer/CardInfoPopup/StatLabels/SkillValue") as Label
		if popup_skill == null:
			_fail("Card popup skill label is missing.")
		elif popup_skill.text != expected_skill:
			_fail("Card popup skill text mismatch. expected='%s' actual='%s'" % [expected_skill, popup_skill.text])

	if is_instance_valid(menu):
		menu.queue_free()
	await process_frame

	if _failures.is_empty():
		print("MENU_SKILL_TEXT_SMOKE_OK")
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


func _fail(message: String) -> void:
	if _failures.has(message):
		return
	_failures.append(message)
