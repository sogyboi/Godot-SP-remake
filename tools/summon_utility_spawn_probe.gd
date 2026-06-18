extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")
const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")

const SAVE_PATH := "user://player_state.json"
const SAVE_BACKUP_PATH := "user://player_state.backup.json"
const POSITIVE_UTILITY_IDS := [329, 330, 331]
const C0_UTILITY_IDS := [490, 667, 668, 669, 670, 671, 672]

var _save_bytes := PackedByteArray()
var _backup_bytes := PackedByteArray()
var _had_save := false
var _had_backup := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_capture_save_files()

	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta("codex_disable_persistence", true)
	root.add_child(state)
	await process_frame
	await process_frame

	var found_utility_ids := {}
	for rarity in ["R", "SR", "UR"]:
		var candidates: Array = state.call("_reward_card_candidates_for_pool", [rarity], 0, "utility", false)
		for card_variant in candidates:
			if card_variant is not Dictionary:
				continue
			var card := card_variant as Dictionary
			var catalog_id := int(card.get("catalog_id", card.get("id", -1)))
			if POSITIVE_UTILITY_IDS.has(catalog_id):
				found_utility_ids[catalog_id] = rarity
			if C0_UTILITY_IDS.has(catalog_id):
				_fail("C0_UTILITY_CARD_STILL_IN_RANDOM_UTILITY_POOL:%d" % catalog_id)
				return

	for utility_id in POSITIVE_UTILITY_IDS:
		if not found_utility_ids.has(utility_id):
			_fail("UTILITY_CARD_MISSING_FROM_UTILITY_POOL:%d" % utility_id)
			return

	for rarity in ["N", "HN", "R", "SR", "UR"]:
		var standard_candidates: Array = state.call("_reward_card_candidates_for_pool", [rarity], 0, "standard", false)
		for card_variant in standard_candidates:
			if card_variant is not Dictionary:
				continue
			var card := card_variant as Dictionary
			var catalog_id := int(card.get("catalog_id", card.get("id", -1)))
			if POSITIVE_UTILITY_IDS.has(catalog_id) or C0_UTILITY_IDS.has(catalog_id):
				_fail("UTILITY_CARD_LEAKED_INTO_STANDARD_POOL:%d" % catalog_id)
				return

	if not state.get_summon_offer("gold", "gold_utility_10").is_empty() or not state.get_summon_offer("gold", "gold_rare_10").is_empty():
		_fail("REMOVED_GOLD_LANE_STILL_AVAILABLE")
		return
	var normal_offer: Dictionary = state.get_summon_offer("gold", "gold_normal_10")
	if normal_offer.is_empty():
		_fail("GOLD_NORMAL_10_SUMMON_OFFER_MISSING")
		return
	if str(normal_offer.get("currency", "")) != "gold":
		_fail("GOLD_SUMMON_CURRENCY_WRONG:%s" % str(normal_offer.get("currency", "")))
		return
	if int(normal_offer.get("draw_count", 0)) != 10:
		_fail("GOLD_10_PACK_DRAW_COUNT_WRONG:%d" % int(normal_offer.get("draw_count", 0)))
		return

	state.player_profile["gold"] = 99999999
	var granted_utility_count := 0
	var granted_card_count := 0
	for _pull_index in range(12):
		var normal_result: Dictionary = state.perform_summon("gold", "gold_normal_10")
		var granted_cards: Array = normal_result.get("granted_cards", []) if normal_result.get("granted_cards", []) is Array else []
		if granted_cards.size() != 10:
			_fail("GOLD_10_PACK_GRANTED_WRONG_COUNT:%d" % granted_cards.size())
			return
		for granted_variant in granted_cards:
			if granted_variant is not Dictionary:
				continue
			var granted_card := granted_variant as Dictionary
			granted_card_count += 1
			var rarity := str(granted_card.get("rarity", "")).strip_edges().to_upper()
			if ["UR", "SS", "SSR", "LEGEND"].has(rarity):
				_fail("GOLD_NORMAL_GRANTED_ABOVE_SR:%s" % rarity)
				return
			var catalog_id := int(granted_card.get("catalog_id", granted_card.get("id", -1)))
			if float(granted_card.get("og_c_proba", 0.0)) <= 0.0:
				_fail("GOLD_NORMAL_GRANTED_C0_CARD:%d" % catalog_id)
				return
			if C0_UTILITY_IDS.has(catalog_id):
				_fail("GOLD_NORMAL_GRANTED_C0_UTILITY_CARD:%d" % catalog_id)
				return
			if POSITIVE_UTILITY_IDS.has(catalog_id):
				granted_utility_count += 1
	if granted_utility_count <= 0:
		_fail("GOLD_NORMAL_10_PACK_GRANTED_NO_UTILITY_CARD_IN_SAMPLE")
		return

	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await process_frame
	menu.set("_summon_tab", "gold")
	menu.call("_ensure_summon_menu_layout")
	menu.call("_refresh_summon_menu")
	await process_frame

	var card_tab := menu.get_node_or_null("Canvas/ContentLayer/Screens/SummonMenu/PolishedLayout/TabRow/SummonTab0/Text") as Label
	var equipment_tab := menu.get_node_or_null("Canvas/ContentLayer/Screens/SummonMenu/PolishedLayout/TabRow/SummonTab1/Text") as Label
	var gold_tab := menu.get_node_or_null("Canvas/ContentLayer/Screens/SummonMenu/PolishedLayout/TabRow/SummonTab2/Text") as Label
	if card_tab == null or card_tab.text != "CARD GEM":
		_fail("CARD_GEM_TAB_LABEL_WRONG")
		return
	if equipment_tab == null or equipment_tab.text != "EQUIP GEM":
		_fail("EQUIPMENT_GEM_TAB_LABEL_WRONG")
		return
	if gold_tab == null or gold_tab.text != "GOLD":
		_fail("GOLD_TAB_LABEL_WRONG")
		return

	var normal_panel := menu.get_node_or_null("Canvas/ContentLayer/Screens/SummonMenu/PolishedLayout/GoldCategoryNormal") as Control
	if normal_panel == null or not normal_panel.visible:
		_fail("GOLD_NORMAL_CATEGORY_PANEL_NOT_VISIBLE")
		return
	var normal_pack := _gold_pack_button(menu, "Normal", 0)
	if normal_pack == null or str(normal_pack.get_meta("action", "")) != "ui:summon_buy:0":
		_fail("GOLD_NORMAL_CATEGORY_BUTTON_WRONG_ACTION")
		return
	var rare_panel := menu.get_node_or_null("Canvas/ContentLayer/Screens/SummonMenu/PolishedLayout/GoldCategoryRare") as Control
	if rare_panel != null and rare_panel.visible:
		_fail("GOLD_RARE_CATEGORY_PANEL_STILL_VISIBLE")
		return
	var utility_panel := menu.get_node_or_null("Canvas/ContentLayer/Screens/SummonMenu/PolishedLayout/GoldCategoryUtility") as Control
	if utility_panel != null and utility_panel.visible:
		_fail("GOLD_UTILITY_CATEGORY_PANEL_STILL_VISIBLE")
		return

	root.remove_child(menu)
	menu.queue_free()
	root.remove_child(state)
	state.queue_free()
	await process_frame
	await process_frame
	_restore_save_files()

	print("UTILITY_POOL_IDS=%s" % JSON.stringify(found_utility_ids))
	print("GOLD_NORMAL_10_PACK_CARD_COUNT=%d" % granted_card_count)
	print("GOLD_NORMAL_10_PACK_UTILITY_COUNT=%d" % granted_utility_count)
	print("SUMMON_UTILITY_SPAWN_PROBE_OK")
	quit(0)


func _gold_pack_button(menu: Node, category_name: String, pack_index: int) -> TextureButton:
	return menu.get_node_or_null("Canvas/ContentLayer/Screens/SummonMenu/PolishedLayout/GoldCategory%s/PackButton%d" % [category_name, pack_index]) as TextureButton


func _capture_save_files() -> void:
	_had_save = FileAccess.file_exists(SAVE_PATH)
	_had_backup = FileAccess.file_exists(SAVE_BACKUP_PATH)
	if _had_save:
		_save_bytes = FileAccess.get_file_as_bytes(SAVE_PATH)
	if _had_backup:
		_backup_bytes = FileAccess.get_file_as_bytes(SAVE_BACKUP_PATH)


func _restore_save_files() -> void:
	if _had_save:
		var save_file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if save_file != null:
			save_file.store_buffer(_save_bytes)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	if _had_backup:
		var backup_file := FileAccess.open(SAVE_BACKUP_PATH, FileAccess.WRITE)
		if backup_file != null:
			backup_file.store_buffer(_backup_bytes)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BACKUP_PATH))


func _fail(message: String) -> void:
	_restore_save_files()
	push_error(message)
	quit(1)
