extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var state := _get_or_create_game_state()
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	await process_frame
	_expand_owned_cards(menu, 5)

	var cards := _first_owned_cards(menu, 5)
	if cards.size() < 5:
		_fail("not enough owned sample cards to seed assignment badges")
	else:
		_seed_assignments(state, cards)
		menu.call("_show_screen", "party", false)
		await process_frame
		menu.call("_open_owned_cards_browser")
		await process_frame
		menu.call("_refresh_card_menu", false, cards)
		await process_frame
		_check_badge_labels(menu, 0, ["P"], "party card")
		_check_badge_labels(menu, 1, ["HG"], "hellgate card")
		_check_badge_labels(menu, 2, ["G"], "guild card")
		_check_badge_labels(menu, 3, ["LOCK", "EX"], "locked explorer card")
		_check_badge_labels(menu, 4, [], "unassigned card")
		_check_gleam_layering(menu, 3)
		await _check_collection_and_empty_slots_hide_badges(menu, cards[0])

	if is_instance_valid(menu):
		menu.queue_free()
	await process_frame

	if _failures.is_empty():
		print("CARD_ASSIGNMENT_BADGES_SMOKE_OK")
		quit(0)
		return
	for failure: String in _failures:
		push_error("FAIL: %s" % failure)
	print("CARD_ASSIGNMENT_BADGES_SMOKE_FAIL")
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


func _first_owned_cards(menu: Node, count: int) -> Array:
	var cards: Array = []
	var sample_cards: Variant = menu.get("_sample_cards")
	if sample_cards is not Array:
		return cards
	for card_variant: Variant in sample_cards:
		if card_variant is not Dictionary:
			continue
		var card := (card_variant as Dictionary).duplicate(true)
		if int(card.get("id", -1)) <= 0:
			continue
		cards.append(card)
		if cards.size() >= count:
			break
	return cards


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
		var clone := (source_cards[source_index % source_cards.size()] as Dictionary).duplicate(true)
		clone["id"] = next_id
		clone["owned_id"] = next_id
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
	menu.call("_mark_card_browser_cache_dirty")


func _seed_assignments(state: Node, cards: Array) -> void:
	state.set("active_party", [_card_clone(cards[0]), null, null, null])
	state.set("battle_party", [null, null, null, null])
	state.set("hellgate_party", [_card_clone(cards[1]), null, null, null])
	state.set("guild_party", [_card_clone(cards[2]), null, null, null])
	state.set("guild_explorer_party", [_card_clone(cards[3]), null, null, null])
	_force_explorer_lock_state(state, int((cards[3] as Dictionary).get("id", -1)))


func _force_explorer_lock_state(state: Node, locked_id: int) -> void:
	var guild_state: Dictionary = state.get("guild_state") if state.get("guild_state") is Dictionary else {}
	var explorer: Dictionary = guild_state.get("explorer", {}) if guild_state.get("explorer", {}) is Dictionary else {}
	var slots: Array = explorer.get("slots", []) if explorer.get("slots", []) is Array else []
	while slots.size() < 1:
		slots.append({})
	var slot_state: Dictionary = slots[0] if slots[0] is Dictionary else {}
	var now := int(Time.get_unix_time_from_system())
	slot_state["active"] = true
	slot_state["mission_id"] = "badge_smoke"
	slot_state["mission_index"] = 0
	slot_state["started_at"] = now
	slot_state["ready_at"] = now + 3600
	slot_state["locked_party_ids"] = [locked_id]
	slots[0] = slot_state
	explorer["slots"] = slots
	guild_state["explorer"] = explorer
	state.set("guild_state", guild_state)


func _card_clone(card_variant: Variant) -> Dictionary:
	return (card_variant as Dictionary).duplicate(true) if card_variant is Dictionary else {}


func _check_badge_labels(menu: Node, slot_index: int, expected: Array, label: String) -> void:
	var actual := _badge_labels(menu, slot_index)
	if actual != expected:
		_fail("%s badge labels were %s, expected %s" % [label, str(actual), str(expected)])


func _badge_labels(menu: Node, slot_index: int) -> Array:
	var labels: Array = []
	var rail := _badge_rail(menu, slot_index)
	if rail == null or not rail.visible:
		return labels
	for index: int in range(4):
		var panel := rail.get_node_or_null("AssignmentBadge%d" % index) as Control
		if panel == null or not panel.visible:
			continue
		var label := panel.get_node_or_null("Label") as Label
		if label != null:
			labels.append(label.text)
	return labels


func _check_gleam_layering(menu: Node, slot_index: int) -> void:
	var slot := _card_slot(menu, slot_index)
	if slot == null:
		_fail("could not find card slot %d for gleam layering check" % slot_index)
		return
	var decor := slot.get_node_or_null("Decor") as Control
	if decor == null:
		_fail("decor missing for card slot %d" % slot_index)
		return
	var rail := decor.get_node_or_null("AssignmentBadgeRail") as Control
	var gleam := decor.get_node_or_null("FrameGleam") as CanvasItem
	if rail == null or gleam == null:
		_fail("assignment rail or FrameGleam missing for slot %d" % slot_index)
		return
	if rail.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		_fail("assignment rail is intercepting input")
	if rail.z_index >= gleam.z_index:
		_fail("assignment rail z-index %d was not below gleam z-index %d" % [rail.z_index, gleam.z_index])
	var children := decor.get_children()
	if children.find(rail) >= children.find(gleam):
		_fail("assignment rail child order was not before FrameGleam")


func _check_collection_and_empty_slots_hide_badges(menu: Node, source_card: Dictionary) -> void:
	var slot := _card_slot(menu, 0)
	if slot == null:
		_fail("could not find card slot 0 for hide check")
		return
	var collection_card := source_card.duplicate(true)
	collection_card["collection_entry"] = true
	collection_card["collection_owned"] = true
	menu.call("_render_card_slot", slot, collection_card)
	await process_frame
	var collection_rail := _badge_rail(menu, 0)
	if collection_rail != null and collection_rail.visible:
		_fail("collection card render left assignment badges visible")
	menu.call("_clear_card_slot", slot)
	await process_frame
	var empty_rail := _badge_rail(menu, 0)
	if empty_rail != null and empty_rail.visible:
		_fail("empty card slot left assignment badges visible")


func _card_slot(menu: Node, slot_index: int) -> Control:
	return menu.get_node_or_null("Canvas/ContentLayer/Screens/CardMenu/CardGrid/CardSlot%d" % slot_index) as Control


func _badge_rail(menu: Node, slot_index: int) -> Control:
	var slot := _card_slot(menu, slot_index)
	if slot == null:
		return null
	return slot.get_node_or_null("Decor/AssignmentBadgeRail") as Control


func _fail(message: String) -> void:
	if _failures.has(message):
		return
	_failures.append(message)
