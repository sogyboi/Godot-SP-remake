extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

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

	_expand_owned_cards(menu, 176)
	menu.call("_mark_card_browser_cache_dirty")

	menu.call("warm_menu_performance_caches_for_boot")
	await menu.card_browser_cache_warm_finished
	var warm_status := _as_dict(menu.call("debug_menu_cache_status"))
	var card_status := _as_dict(warm_status.get("card_browser", {}))
	var summon_status := _as_dict(warm_status.get("summon", {}))
	_expect(_safe_bool(warm_status.get("boot_critical_warm_complete", false)), "boot menu warmup completes critical cache pass")
	_expect(not _safe_bool(warm_status.get("post_boot_warmup_complete", false)), "boot menu warmup does not run post-boot screen warmup")
	_expect(not _safe_bool(card_status.get("dirty", true)), "boot menu warmup leaves card cache clean")
	_expect(int(card_status.get("data_cache_size", 0)) >= 176, "boot menu warmup fills owned card cache")
	_expect(int(summon_status.get("full_rebuild_count", 0)) == 0, "boot menu warmup does not prebuild summon layout")
	var card_rebuilds_after_warm := int(card_status.get("rebuild_count", 0))

	menu.call("begin_post_boot_warmup", 0.0)
	await _wait_until(Callable(self, "_post_boot_warm_complete").bind(menu), 720)
	var post_warm_status := _as_dict(menu.call("debug_menu_cache_status"))
	var post_summon_status := _as_dict(post_warm_status.get("summon", {}))
	_expect(_safe_bool(post_warm_status.get("post_boot_warmup_complete", false)), "post-boot warmup completes without hidden screen/cache work")
	_expect(int(post_summon_status.get("full_rebuild_count", 0)) == 0, "post-boot warmup does not prebuild hidden summon layout")
	_expect((_as_array(post_summon_status.get("warmed_tabs", []))).is_empty(), "post-boot warmup leaves heavy summon candidate caches lazy")
	var summon_rebuilds_after_warm := int(post_summon_status.get("full_rebuild_count", 0))

	menu.call("_show_screen", "summon", true)
	await process_frame
	await process_frame
	var summon_open_status := _as_dict(menu.call("debug_menu_cache_status"))
	var summon_open := _as_dict(summon_open_status.get("summon", {}))
	_expect(int(summon_open.get("full_rebuild_count", 0)) > summon_rebuilds_after_warm, "opening Summon performs its first visible layout rebuild after lightweight post-boot warmup")

	menu.call("_show_screen", "party", false)
	await process_frame
	menu.call("_open_owned_cards_browser")
	await process_frame
	await process_frame
	var cards_open_status := _as_dict(menu.call("debug_menu_cache_status"))
	var cards_open := _as_dict(cards_open_status.get("card_browser", {}))
	_expect(int(cards_open.get("rebuild_count", 0)) == card_rebuilds_after_warm, "Party to My Cards keeps warmed sorted cache")

	menu.call("_show_screen", "enchant", false)
	await process_frame
	menu.call("_open_enchant_picker", "main")
	await process_frame
	await process_frame
	var enchant_status := _as_dict(menu.call("debug_menu_cache_status"))
	var enchant_picker := _as_dict(enchant_status.get("enchant_picker", {}))
	_expect(int(enchant_picker.get("rebuild_count", 0)) >= 1, "Enchant picker has cached allowed IDs")

	menu.call("_show_screen", "evolve", false)
	await process_frame
	menu.call("_open_evolve_picker", "source")
	await process_frame
	var evolve_status := _as_dict(menu.call("debug_menu_cache_status"))
	var evolve_picker := _as_dict(evolve_status.get("evolve_picker", {}))
	var evolve_count := int(evolve_picker.get("last_card_count", 0))
	var evolve_rows := int(evolve_picker.get("last_rendered_rows", 0))
	_expect(evolve_rows <= mini(evolve_count, 20) or evolve_count <= 20, "Evolve picker opens with batched initial rows")
	for _index in range(6):
		await process_frame

	if is_instance_valid(menu):
		menu.queue_free()
	await process_frame

	if _failures.is_empty():
		print("MENU_TRANSITION_PERFORMANCE_SMOKE_OK")
		quit(0)
		return
	for failure: String in _failures:
		push_error("FAIL: %s" % failure)
	print("MENU_TRANSITION_PERFORMANCE_SMOKE_FAIL")
	quit(1)


func _as_dict(value: Variant) -> Dictionary:
	return value as Dictionary if value is Dictionary else {}


func _as_array(value: Variant) -> Array:
	return value as Array if value is Array else []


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


func _post_boot_warm_complete(menu: Node) -> bool:
	if menu == null or not is_instance_valid(menu):
		return false
	var status := _as_dict(menu.call("debug_menu_cache_status"))
	return _safe_bool(status.get("post_boot_warmup_complete", false))


func _wait_until(predicate: Callable, max_frames: int) -> void:
	for _index in range(maxi(max_frames, 1)):
		if bool(predicate.call()):
			return
		await process_frame


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_fail(message)


func _fail(message: String) -> void:
	if _failures.has(message):
		return
	_failures.append(message)
