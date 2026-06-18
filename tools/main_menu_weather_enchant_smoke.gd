extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const MainMenuBackdropDirectorScript := preload("res://scripts/main_menu_backdrop_director.gd")
const ENCHANT_SMOKE_CATALOG_IDS := [117, 285, 17, 309]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await process_frame
	menu.call("_apply_time_based_backdrop")

	var state := root.get_node_or_null("GameState")
	var bucket := "day"
	if state != null and state.has_method("get_local_time_bucket"):
		bucket = str(state.call("get_local_time_bucket"))
	var expected_decision := MainMenuBackdropDirectorScript.current_decision(6, 0, true, "main-menu-backdrop", bucket)
	var backdrop := menu.get_node_or_null("Canvas/BackdropImage") as TextureRect
	if backdrop == null:
		_fail("Main menu backdrop node is missing.")
		return
	var expected_path := str(expected_decision.get("background_path", ""))
	var actual_path := str(backdrop.get_meta("raw_path", ""))
	if actual_path != expected_path:
		_fail("Main menu backdrop uses %s but shared director chose %s." % [actual_path, expected_path])
		return

	if state == null or not state.has_method("get_enchant_target_cards") or not state.has_method("get_enchant_material_cards"):
		_fail("GameState enchant helpers are unavailable.")
		return
	_ensure_enchant_smoke_cards(state)
	var targets: Array = state.call("get_enchant_target_cards")
	if targets.is_empty():
		_fail("No enchant target cards are available for smoke test.")
		return
	var main_card := targets[0] as Dictionary
	var main_id := int(main_card.get("id", -1))
	var materials: Array = state.call("get_enchant_material_cards", main_id, [])
	if materials.is_empty():
		_fail("No enchant material cards are available for smoke test.")
		return
	var material_card := materials[0] as Dictionary
	var material_id := int(material_card.get("id", -1))

	menu.set("_enchant_main_owned_id", main_id)
	menu.set("_enchant_material_owned_ids", [0, 0, 0, 0, 0, 0, 0, 0])
	menu.set("_enchant_picker_mode", "material")
	menu.set("_enchant_picker_slot", 5)
	menu.call("_complete_enchant_card_pick", material_id)
	var assigned: Array = menu.get("_enchant_material_owned_ids")
	if assigned.size() < 8 or int(assigned[5]) != material_id:
		_fail("Enchant material picked for slot 5 did not stay in slot 5.")
		return
	var slot := menu.get_node_or_null("Canvas/ContentLayer/Screens/EnchantMenu/MaterialGrid/MaterialSlot5") as TextureButton
	var art := slot.get_node_or_null("MaterialCardArt") as TextureRect if slot != null else null
	var decor := slot.get_node_or_null("CardDecor") as Control if slot != null else null
	if slot == null or art == null or decor == null or not art.visible or not decor.visible:
		_fail("Enchant material slot 5 did not render its card art and border.")
		return
	if decor.position.x < -2.0 or decor.position.x > art.size.x + 2.0:
		_fail("Enchant material slot 5 border is outside the slot art.")
		return

	var sequence: Dictionary = menu.call("_build_summon_reward_sequence", {"granted_cards": [material_card]}, "SUMMON", "", material_card)
	if bool(sequence.get("show_result_layer", true)):
		_fail("Card summon reward sequence should start at the gem/card reveal.")
		return
	var steps: Array = sequence.get("reward_steps", []) as Array
	if steps.is_empty() or str((steps[0] as Dictionary).get("reveal_kind", "")) != "card":
		_fail("Card summon reward sequence did not include a card reveal step.")
		return

	print("MAIN_MENU_WEATHER_ENCHANT_SMOKE_OK")
	quit()


func _fail(message: String) -> void:
	push_error(message)
	quit(1)


func _ensure_enchant_smoke_cards(state: Node) -> void:
	state.set("active_party", [])
	if not state.has_method("_grant_card_from_catalog_id_internal"):
		return
	var targets: Array = state.call("get_enchant_target_cards")
	var catalog_index := 0
	while targets.size() < 2 and catalog_index < ENCHANT_SMOKE_CATALOG_IDS.size():
		state.call("_grant_card_from_catalog_id_internal", int(ENCHANT_SMOKE_CATALOG_IDS[catalog_index]))
		catalog_index += 1
		targets = state.call("get_enchant_target_cards")
