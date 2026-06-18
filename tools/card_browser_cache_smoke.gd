extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

const CARD_PAGE_SIZE := 12
const CACHE_WARM_PAGE_COUNT := 22
const CACHE_WARM_CARD_COUNT := CARD_PAGE_SIZE * CACHE_WARM_PAGE_COUNT

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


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


func _run() -> void:
	_get_or_create_game_state()
	var menu := MainMenuScene.instantiate()
	menu.set_meta("boot_flow_controls_secondary_warmup", true)
	root.add_child(menu)
	await process_frame
	await process_frame
	await process_frame

	_expand_owned_cards(menu, CACHE_WARM_CARD_COUNT)
	menu.call("_mark_card_browser_cache_dirty")
	var sample_cards: Array = menu.get("_sample_cards")
	_expect(sample_cards.size() >= CACHE_WARM_CARD_COUNT, "smoke has at least 22 12-card pages of owned cards")

	menu.call("warm_card_browser_cache_for_boot")
	await menu.card_browser_cache_warm_finished
	var warm_status := _as_dict(menu.call("debug_card_browser_cache_status"))
	var expected_warm_cache_size := _expected_owned_browser_cache_count(menu)
	_expect(_safe_bool(warm_status.get("boot_warm_complete", false)), "boot warmup marks card cache complete")
	_expect(not _safe_bool(warm_status.get("dirty", true)), "boot warmup leaves sorted card cache clean")
	_expect(int(warm_status.get("data_cache_size", 0)) >= expected_warm_cache_size, "boot warmup fills owned sorted data cache")
	_expect(str(warm_status.get("page_warm_key", "")) != "", "boot warmup records first-page resource warm key")
	var rebuilds_after_warm := int(warm_status.get("rebuild_count", -1))

	menu.call("_show_screen", "party", false)
	await process_frame
	menu.call("_open_owned_cards_browser")
	await process_frame
	var open_status := _as_dict(menu.call("debug_card_browser_cache_status"))
	_expect(int(open_status.get("rebuild_count", -1)) == rebuilds_after_warm, "opening My Cards from Party uses the warmed sorted cache")

	menu.call("_set_active_card_sort_key", "hp")
	var dirty_status := _as_dict(menu.call("debug_card_browser_cache_status"))
	_expect(_safe_bool(dirty_status.get("dirty", false)), "sort change invalidates card browser cache")
	var index_rebuilds_after_warm := int(dirty_status.get("index_rebuild_count", -1))
	menu.call("_refresh_card_menu", false)
	await process_frame
	var rebuilt_status := _as_dict(menu.call("debug_card_browser_cache_status"))
	_expect(int(rebuilt_status.get("rebuild_count", 0)) > rebuilds_after_warm, "dirty My Cards refresh rebuilds once after sort change")
	_expect(_safe_bool(rebuilt_status.get("data_cache_index_rows", false)), "owned browser cache stores lightweight index rows")
	_expect(int(rebuilt_status.get("index_rebuild_count", -1)) == index_rebuilds_after_warm, "sort-only refresh reuses the owned card index")

	menu.call("_set_active_card_sort_key", "id")
	menu.call("_refresh_card_menu", false)
	await process_frame
	var id_sort_status := _as_dict(menu.call("debug_card_browser_cache_status"))
	var rebuilds_before_summon := int(id_sort_status.get("rebuild_count", -1))
	var index_rebuilds_before_summon := int(id_sort_status.get("index_rebuild_count", -1))
	var increments_before_summon := int(id_sort_status.get("incremental_update_count", 0))
	var cache_size_before_summon := int(id_sort_status.get("data_cache_size", 0))
	var new_owned_id := _next_owned_id(menu)
	menu.call("_apply_summon_result_to_local_state", {"granted_cards": [_summon_clone_card(menu, new_owned_id)]})
	var summon_status := _as_dict(menu.call("debug_card_browser_cache_status"))
	_expect(not _safe_bool(summon_status.get("dirty", true)), "summon-style new card keeps current owned browser cache clean")
	_expect(int(summon_status.get("rebuild_count", -1)) == rebuilds_before_summon, "summon-style new card does not full-rebuild sorted card cache")
	_expect(int(summon_status.get("index_rebuild_count", -1)) == index_rebuilds_before_summon, "summon-style new card appends to owned index without rebuilding it")
	_expect(int(summon_status.get("incremental_update_count", 0)) == increments_before_summon + 1, "summon-style new card increments cache update counter")
	_expect(int(summon_status.get("data_cache_size", 0)) == cache_size_before_summon + 1, "summon-style new card appears in sorted cache")
	_expect(_last_cached_card_id(menu) == new_owned_id, "id-sorted cache places summoned card at the end")
	var last_page := maxi(0, ceili(float(cache_size_before_summon + 1) / float(CARD_PAGE_SIZE)) - 1)
	menu.set("_cards_page", last_page)
	menu.call("_refresh_card_menu", false)
	await process_frame
	_expect(_visible_cards_contain_full_card(menu, new_owned_id), "browser hydrates summoned card for visible slots")

	menu.call("_mark_card_browser_cache_dirty")
	menu.call("schedule_card_browser_cache_warmup", "smoke")
	await menu.card_browser_cache_warm_finished
	var scheduled_status := _as_dict(menu.call("debug_card_browser_cache_status"))
	_expect(not _safe_bool(scheduled_status.get("dirty", true)), "scheduled warmup rebuilds the owned card cache")

	if is_instance_valid(menu):
		menu.queue_free()
	await process_frame

	if _failures.is_empty():
		print("CARD_BROWSER_CACHE_SMOKE_OK")
		quit(0)
		return
	for failure: String in _failures:
		push_error("FAIL: %s" % failure)
	print("CARD_BROWSER_CACHE_SMOKE_FAIL")
	quit(1)


func _as_dict(value: Variant) -> Dictionary:
	return value as Dictionary if value is Dictionary else {}


func _expected_owned_browser_cache_count(menu: Node) -> int:
	var rows_variant: Variant = menu.call("_owned_card_browser_index_rows")
	var rows: Array = rows_variant if rows_variant is Array else []
	var filtered_variant: Variant = menu.call("_filter_hidden_party_cards", rows.duplicate(false))
	rows = filtered_variant if filtered_variant is Array else []
	filtered_variant = menu.call("_filter_cards_by_search", rows, "")
	rows = filtered_variant if filtered_variant is Array else []
	filtered_variant = menu.call("_filter_cards_by_dropdown", rows)
	rows = filtered_variant if filtered_variant is Array else []
	return rows.size()


func _expand_owned_cards(menu: Node, target_count: int) -> void:
	var cards: Array = menu.get("_sample_cards")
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
	menu.call("_mark_owned_card_browser_index_dirty")


func _next_owned_id(menu: Node) -> int:
	var cards: Array = menu.get("_sample_cards")
	var next_id := 1
	for card_variant: Variant in cards:
		if card_variant is not Dictionary:
			continue
		next_id = maxi(next_id, int((card_variant as Dictionary).get("id", 0)) + 1)
	return next_id


func _summon_clone_card(menu: Node, owned_id: int) -> Dictionary:
	var cards: Array = menu.get("_sample_cards")
	var source := {}
	for card_variant: Variant in cards:
		if card_variant is Dictionary:
			source = (card_variant as Dictionary).duplicate(true)
			break
	source["id"] = owned_id
	source["catalog_id"] = int(source.get("catalog_id", source.get("asset_id", source.get("id", owned_id))))
	source["asset_id"] = int(source.get("asset_id", source.get("catalog_id", owned_id)))
	source["level"] = int(source.get("level", 1))
	return source


func _last_cached_card_id(menu: Node) -> int:
	var rows: Array = menu.get("_card_browser_data_cache")
	if rows.is_empty() or rows.back() is not Dictionary:
		return -1
	return int((rows.back() as Dictionary).get("id", -1))


func _visible_cards_contain_full_card(menu: Node, owned_id: int) -> bool:
	var visible_cards: Array = menu.get("_visible_card_page_cards")
	for card_variant: Variant in visible_cards:
		if card_variant is not Dictionary:
			continue
		var card := card_variant as Dictionary
		if int(card.get("id", -1)) == owned_id and not bool(card.get("_owned_index_row", false)):
			return true
	return false


func _safe_bool(value: Variant) -> bool:
	match typeof(value):
		TYPE_BOOL:
			return bool(value)
		TYPE_INT, TYPE_FLOAT:
			return int(value) != 0
		TYPE_STRING:
			return ["1", "true", "yes", "on"].has(str(value).strip_edges().to_lower())
		_:
			return false


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_fail(message)


func _fail(message: String) -> void:
	if _failures.has(message):
		return
	_failures.append(message)
