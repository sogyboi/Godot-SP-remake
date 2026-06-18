extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

const TARGET_OWNED_CARD_COUNT := 5000
const NORMAL_REFRESH_LIMIT_MS := 1400
const PARTY_PICKER_LIMIT_MS := 2500
const ENCHANT_PICKER_LIMIT_MS := 2500

var _failures: Array[String] = []
var _metrics: Dictionary = {}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_get_or_create_game_state()
	var menu := MainMenuScene.instantiate()
	menu.set_meta("boot_flow_controls_secondary_warmup", true)
	root.add_child(menu)
	await process_frame
	await process_frame
	await process_frame

	_expand_owned_cards(menu, TARGET_OWNED_CARD_COUNT)
	menu.call("_mark_owned_card_browser_index_dirty")

	var normal_ms := _time_call(menu, "_refresh_card_menu", [false])
	_metrics["normal_refresh_ms"] = normal_ms
	_metrics["normal_cache_status"] = menu.call("debug_card_browser_cache_status")
	_expect(normal_ms <= NORMAL_REFRESH_LIMIT_MS, "normal 5000-card browser refresh stays under %d ms" % NORMAL_REFRESH_LIMIT_MS)
	_expect(int(_as_dict(_metrics["normal_cache_status"]).get("data_cache_size", 0)) >= TARGET_OWNED_CARD_COUNT - 8, "normal 5000-card browser cache keeps expected card count")

	menu.call("_show_screen", "party", false)
	await process_frame
	var party_ms := _time_call(menu, "_open_party_picker", [0])
	await process_frame
	_metrics["party_picker_ms"] = party_ms
	_metrics["party_cache_status"] = menu.call("debug_card_browser_cache_status")
	_expect(party_ms <= PARTY_PICKER_LIMIT_MS, "party picker opens under %d ms with 5000 cards" % PARTY_PICKER_LIMIT_MS)
	_expect(int(_as_dict(_metrics["party_cache_status"]).get("data_cache_size", 0)) >= TARGET_OWNED_CARD_COUNT - 8, "party picker cache keeps expected card count")

	menu.call("_show_screen", "enchant", false)
	await process_frame
	var enchant_main_ms := _time_call(menu, "_open_enchant_picker", ["main"])
	await process_frame
	_metrics["enchant_main_picker_ms"] = enchant_main_ms
	_metrics["enchant_main_cache_status"] = menu.call("debug_card_browser_cache_status")
	_expect(enchant_main_ms <= ENCHANT_PICKER_LIMIT_MS, "enchant main picker opens under %d ms with 5000 cards" % ENCHANT_PICKER_LIMIT_MS)

	var first_sellable := _first_non_party_card_id(menu)
	if first_sellable > 0:
		menu.set("_enchant_main_owned_id", first_sellable)
		menu.call("_show_screen", "enchant", false)
		await process_frame
		var enchant_material_ms := _time_call(menu, "_open_enchant_picker", ["material", 0])
		await process_frame
		_metrics["enchant_material_picker_ms"] = enchant_material_ms
		_metrics["enchant_material_cache_status"] = menu.call("debug_card_browser_cache_status")
		_expect(enchant_material_ms <= ENCHANT_PICKER_LIMIT_MS, "enchant material picker opens under %d ms with 5000 cards" % ENCHANT_PICKER_LIMIT_MS)

	if is_instance_valid(menu):
		menu.queue_free()
	await process_frame

	if _failures.is_empty():
		print("CARD_PICKER_EXTREME_STRESS_SMOKE_OK %s" % JSON.stringify(_metrics))
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("CARD_PICKER_EXTREME_STRESS_SMOKE_FAIL %s" % JSON.stringify(_metrics))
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


func _time_call(target: Object, method: StringName, args: Array = []) -> int:
	var start := Time.get_ticks_msec()
	target.callv(method, args)
	return Time.get_ticks_msec() - start


func _expand_owned_cards(menu: Node, target_count: int) -> void:
	var cards: Array = menu.get("_sample_cards")
	_expect(not cards.is_empty(), "menu provides seed owned cards")
	if cards.is_empty():
		return
	var source_cards := cards.duplicate(true)
	var next_id := 1
	for card_variant: Variant in cards:
		if card_variant is Dictionary:
			next_id = maxi(next_id, int((card_variant as Dictionary).get("id", 0)) + 1)
	var source_index := 0
	while cards.size() < target_count:
		var source := source_cards[source_index % source_cards.size()] as Dictionary
		var clone := source.duplicate(true)
		clone["id"] = next_id
		clone["level"] = 1
		clone["card_exp"] = 0
		clone["upgrade"] = 0
		cards.append(clone)
		next_id += 1
		source_index += 1
	var index_by_id := {}
	for index: int in range(cards.size()):
		var card := cards[index] as Dictionary
		index_by_id[int(card.get("id", index))] = index
	menu.set("_sample_cards", cards)
	menu.set("_card_index_by_id", index_by_id)
	menu.call("_rebuild_owned_collection_flags")


func _first_non_party_card_id(menu: Node) -> int:
	var party_indices: Array = menu.get("_party_card_indices") if menu.get("_party_card_indices") is Array else []
	var party_ids := {}
	var cards: Array = menu.get("_sample_cards")
	for index_variant in party_indices:
		var index := int(index_variant)
		if index >= 0 and index < cards.size() and cards[index] is Dictionary:
			party_ids[int((cards[index] as Dictionary).get("id", -1))] = true
	for card_variant in cards:
		if card_variant is not Dictionary:
			continue
		var owned_id := int((card_variant as Dictionary).get("id", -1))
		if owned_id > 0 and not party_ids.has(owned_id):
			return owned_id
	return -1


func _as_dict(value: Variant) -> Dictionary:
	return value as Dictionary if value is Dictionary else {}


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	if not _failures.has(message):
		_failures.append(message)
