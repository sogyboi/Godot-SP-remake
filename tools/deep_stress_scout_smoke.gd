extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

const SAVE_PATH := "user://player_state.json"
const BACKUP_PATH := "user://player_state.backup.json"
const TEST_DISABLE_SAVE_META := "codex_disable_persistence"
const TARGET_CARD_COUNT := 5000
const TARGET_EQUIPMENT_COUNT := 2500
const EQUIPMENT_MENU_RENDER_LIMIT := 180
const EQUIPMENT_REFRESH_LIMIT_MS := 1200
const SOCIAL_FRIEND_COUNT := 750
const MENU_CYCLE_COUNT := 36

var _failures: Array[String] = []
var _metrics: Dictionary = {}
var _had_save := false
var _had_backup := false
var _save_bytes := PackedByteArray()
var _backup_bytes := PackedByteArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_capture_original_files()
	_remove_file(SAVE_PATH)
	_remove_file(BACKUP_PATH)
	await _dispose_existing_game_state()

	await _test_equipment_menu_pressure()
	await _test_equipment_state_mutations()
	await _test_battle_social_and_recovery_pressure()
	await _test_menu_cycle_leak_proxy()

	await _dispose_existing_game_state()
	_restore_original_files()

	if _failures.is_empty():
		print("DEEP_STRESS_SCOUT_SMOKE_OK %s" % JSON.stringify(_metrics))
		quit(0)
		return

	for failure in _failures:
		push_error(failure)
	print("DEEP_STRESS_SCOUT_SMOKE_FAIL %s" % JSON.stringify(_metrics))
	quit(1)


func _test_equipment_menu_pressure() -> void:
	var state := await _create_state(true)
	_expand_owned_cards(state, TARGET_CARD_COUNT)
	_grant_equipment(state, TARGET_EQUIPMENT_COUNT)
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(8)
	var before_objects := _perf_monitor(Performance.OBJECT_COUNT)
	var start_ms := Time.get_ticks_msec()
	menu.call("_show_screen", "equipment", false)
	await _settle_frames(4)
	var refresh_ms := Time.get_ticks_msec() - start_ms
	var items_root := menu.get_node_or_null("Canvas/ContentLayer/Screens/EquipmentMenu/SmartRoot/Scroll/Items")
	var rendered_rows := items_root.get_child_count() if items_root != null else -1
	_metrics["equipment_refresh_ms"] = refresh_ms
	_metrics["equipment_rendered_rows"] = rendered_rows
	_metrics["equipment_owned_count"] = _equipment_entries(state).size()
	_metrics["equipment_object_delta"] = _perf_monitor(Performance.OBJECT_COUNT) - before_objects
	_expect(refresh_ms <= EQUIPMENT_REFRESH_LIMIT_MS, "equipment menu refresh under %d ms with %d items" % [EQUIPMENT_REFRESH_LIMIT_MS, TARGET_EQUIPMENT_COUNT])
	_expect(rendered_rows > 0 and rendered_rows <= EQUIPMENT_MENU_RENDER_LIMIT, "equipment menu renders a bounded visible row window")
	if is_instance_valid(menu):
		menu.queue_free()
	await _settle_frames(4)
	await _dispose_existing_game_state()


func _test_equipment_state_mutations() -> void:
	var state := await _create_state(true)
	_expand_owned_cards(state, 64)
	_grant_equipment(state, 96)
	var cards := _cards(state)
	var equipment := _equipment_entries(state)
	_expect(cards.size() >= 4, "equipment mutation fixture has owned cards")
	_expect(equipment.size() >= 4, "equipment mutation fixture has owned equipment")
	if cards.size() < 4 or equipment.size() < 4:
		await _dispose_existing_game_state()
		return
	var card_id := _as_int(_dict(cards[0]).get("id", -1), -1)
	var equipped_uid := _as_int(_dict(equipment[0]).get("uid", -1), -1)
	var sell_uid := _as_int(_dict(equipment[1]).get("uid", -1), -1)
	var equip_ok := bool(state.call("set_card_equipment_slot", card_id, 0, equipped_uid, true))
	_expect(equip_ok, "large equipment fixture can equip an item")
	var before_sell_count := _equipment_entries(state).size()
	var sold_gold := _as_int(state.call("sell_owned_equipment_uids", [equipped_uid, sell_uid]), 0)
	var after_sell_equipment := _equipment_entries(state)
	_metrics["equipment_sell_gold"] = sold_gold
	_expect(sold_gold > 0, "equipment sell grants gold for unequipped items")
	_expect(after_sell_equipment.size() == before_sell_count - 1, "equipment sell keeps equipped gear and removes only unequipped gear")
	_expect(_has_equipment_uid(after_sell_equipment, equipped_uid), "equipment sell protects equipped UID")
	_expect(not _has_equipment_uid(after_sell_equipment, sell_uid), "equipment sell removes selected unequipped UID")
	var unequip_ok := bool(state.call("unequip_card_equipment_slot", card_id, 0, true))
	_expect(unequip_ok, "large equipment fixture can unequip an item")
	await _dispose_existing_game_state()


func _test_battle_social_and_recovery_pressure() -> void:
	var state := await _create_state(false)
	_expand_owned_cards(state, TARGET_CARD_COUNT)
	_grant_equipment(state, TARGET_EQUIPMENT_COUNT)
	_seed_big_social_state(state, SOCIAL_FRIEND_COUNT)
	var save_start := Time.get_ticks_msec()
	state.call("save_game")
	_metrics["deep_pressure_save_ms"] = Time.get_ticks_msec() - save_start

	var sold_ids := _first_sellable_card_ids(state, 25)
	var before_sell_count := _cards(state).size()
	var sold_gold := _as_int(state.call("sell_owned_cards", sold_ids), 0)
	_expect(sold_gold > 0, "pressure sell grants gold")
	_expect(_cards(state).size() == before_sell_count - sold_ids.size(), "pressure sell removes exact card count")
	state.call("save_game")
	var sold_save := _read_json(SAVE_PATH)
	_write_text(SAVE_PATH, "{ truncated after pressure sell")
	await _dispose_existing_game_state()
	var recovered := await _create_state(false)
	var recovered_count := _cards(recovered).size()
	_metrics["recovered_owned_cards_after_corrupt_live"] = recovered_count
	_expect(recovered_count > 0, "corrupt-live recovery loads a usable owned-card inventory")
	_write_json(SAVE_PATH, sold_save)
	recovered.call("load_persistent_state")
	_expect(_cards(recovered).size() == before_sell_count - sold_ids.size(), "post-sell snapshot reload does not resurrect sold cards")

	var reward_bundle := {
		"gold_first_clear": 123,
		"gold_repeat": 55,
		"repeatable_rows": [
			{"grant_kind": "profile_counter", "profile_key": "battle_coin", "amount": 3, "label": "Battle Coin"},
			{"grant_kind": "equipment_item", "item_id": _first_equipment_item_id(recovered), "amount": 2, "label": "Equipment"},
		],
	}
	var battle_config := {
		"progression": {"stage_id": "deep_stress_stage"},
		"card_reward": {"rarities": ["N", "HN", "R"]},
	}
	var battle_start := Time.get_ticks_msec()
	var committed: Dictionary = recovered.call("commit_battle_victory_rewards", battle_config, reward_bundle, 4, 40, true, 0)
	_metrics["battle_commit_ms"] = Time.get_ticks_msec() - battle_start
	_expect(not committed.is_empty(), "battle reward commit returns a payload under pressure")
	_expect(_equipment_entries(recovered).size() >= TARGET_EQUIPMENT_COUNT + 1, "battle reward hydrates equipment under pressure")
	var helpers_start := Time.get_ticks_msec()
	var helpers: Array = recovered.call("get_social_friend_helper_rows", "bossraid")
	_metrics["social_helper_rows"] = helpers.size()
	_metrics["social_helper_ms"] = Time.get_ticks_msec() - helpers_start
	_expect(helpers.size() == SOCIAL_FRIEND_COUNT, "big social helper list preserves active friend count")
	_expect(_social_helpers_have_fallbacks(helpers), "missing social helper cards get fallback names and portraits")
	await _dispose_existing_game_state()


func _test_menu_cycle_leak_proxy() -> void:
	var state := await _create_state(true)
	_expand_owned_cards(state, 600)
	_grant_equipment(state, 400)
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(8)
	var screens := ["home", "cards", "party", "summon", "equipment", "myinfo"]
	for screen in screens:
		menu.call("_show_screen", screen, false)
		await _settle_frames(2)
	var before_objects := _perf_monitor(Performance.OBJECT_COUNT)
	var before_nodes := _perf_monitor(Performance.OBJECT_NODE_COUNT)
	var before_resources := _perf_monitor(Performance.OBJECT_RESOURCE_COUNT)
	for index in range(MENU_CYCLE_COUNT):
		menu.call("_show_screen", screens[index % screens.size()], false)
		await _settle_frames(2)
	var after_objects := _perf_monitor(Performance.OBJECT_COUNT)
	var after_nodes := _perf_monitor(Performance.OBJECT_NODE_COUNT)
	var after_resources := _perf_monitor(Performance.OBJECT_RESOURCE_COUNT)
	_metrics["menu_cycle_count"] = MENU_CYCLE_COUNT
	_metrics["menu_cycle_object_delta"] = after_objects - before_objects
	_metrics["menu_cycle_node_delta"] = after_nodes - before_nodes
	_metrics["menu_cycle_resource_delta"] = after_resources - before_resources
	_expect(after_nodes - before_nodes < 900, "menu open-close proxy does not leak excessive nodes")
	if is_instance_valid(menu):
		menu.queue_free()
	await _settle_frames(4)
	await _dispose_existing_game_state()


func _create_state(disable_persistence: bool) -> Node:
	await _dispose_existing_game_state()
	var state := GameStateScript.new()
	state.name = "GameState"
	if disable_persistence:
		state.set_meta(TEST_DISABLE_SAVE_META, true)
	root.add_child(state)
	await _settle_frames(4)
	if state.has_method("reset_session_from_seed"):
		state.call("reset_session_from_seed")
		await _settle_frames(2)
	return state


func _dispose_existing_game_state() -> void:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.queue_free()
		await _settle_frames(2)


func _expand_owned_cards(state: Node, target_count: int) -> void:
	var cards := _cards(state).duplicate(true)
	_expect(not cards.is_empty(), "starter state provides cards for stress expansion")
	if cards.is_empty():
		return
	var source_cards := cards.duplicate(true)
	var next_id := 1
	for card_variant in cards:
		next_id = maxi(next_id, _as_int(_dict(card_variant).get("id", 0), 0) + 1)
	var source_index := 0
	while cards.size() < target_count:
		var clone := _dict(source_cards[source_index % source_cards.size()]).duplicate(true)
		clone["id"] = next_id
		clone["level"] = 1
		clone["card_exp"] = 0
		clone["upgrade"] = 0
		cards.append(clone)
		next_id += 1
		source_index += 1
	state.set("owned_cards", cards)
	state.set("active_party", [
		_dict(cards[0]).duplicate(true),
		_dict(cards[1]).duplicate(true),
		_dict(cards[2]).duplicate(true),
		_dict(cards[3]).duplicate(true),
	])


func _grant_equipment(state: Node, target_count: int) -> void:
	var item_id := _first_equipment_item_id(state)
	_expect(item_id > 0, "equipment catalog provides at least one item")
	if item_id <= 0:
		return
	var existing := _equipment_entries(state).size()
	if existing < target_count:
		state.call("grant_equipment_by_item_id", item_id, target_count - existing)


func _first_equipment_item_id(state: Node) -> int:
	var catalog: Variant = state.get("items_catalog")
	if catalog != null and catalog.has_method("get_all_items"):
		var items: Array = catalog.call("get_all_items")
		for item_variant in items:
			var item := _dict(item_variant)
			var item_id := _as_int(item.get("item_id", 0), 0)
			if item_id > 0:
				return item_id
	return 1


func _first_sellable_card_ids(state: Node, count: int) -> Array:
	var result: Array = []
	for card_variant in _cards(state):
		var card := _dict(card_variant)
		var owned_id := _as_int(card.get("id", -1), -1)
		if owned_id <= 0:
			continue
		if state.has_method("is_owned_card_locked_for_destruction") and bool(state.call("is_owned_card_locked_for_destruction", owned_id)):
			continue
		result.append(owned_id)
		if result.size() >= count:
			break
	return result


func _seed_big_social_state(state: Node, friend_count: int) -> void:
	var profile := _dict(state.get("player_profile")).duplicate(true)
	var social: Dictionary = state.call("get_social_friends_snapshot").duplicate(true)
	var friends: Array = []
	for index in range(friend_count):
		var missing_card_id := 900000 + index
		friends.append({
			"frCode": "FR-STRESS-%04d" % index,
			"nick": "Stress Friend %04d" % index,
			"status": "active",
			"level": 1 + (index % 80),
			"battleForce": 1000 + index,
			"slot": [missing_card_id],
			"leaderCard": missing_card_id,
			"didUseLike": false,
		})
	social["friends"] = friends
	social["board_messages"] = []
	social["incoming_requests"] = []
	social["invite_candidates"] = []
	profile["social_friends_state"] = social
	profile["friend_count"] = friend_count
	state.set("player_profile", profile)


func _social_helpers_have_fallbacks(helpers: Array) -> bool:
	for helper_variant in helpers:
		var helper := _dict(helper_variant)
		if str(helper.get("helper_name", "")).strip_edges() == "":
			return false
		if str(helper.get("portrait", "")).strip_edges() == "":
			return false
	return true


func _cards(state: Node) -> Array:
	var cards: Variant = state.get("owned_cards")
	return cards if cards is Array else []


func _equipment_entries(state: Node) -> Array:
	if state != null and state.has_method("get_owned_equipment_entries"):
		var entries: Variant = state.call("get_owned_equipment_entries")
		return entries if entries is Array else []
	return []


func _has_equipment_uid(entries: Array, uid: int) -> bool:
	for entry_variant in entries:
		if _as_int(_dict(entry_variant).get("uid", -1), -1) == uid:
			return true
	return false


func _perf_monitor(monitor: int) -> int:
	return int(Performance.get_monitor(monitor))


func _settle_frames(count: int) -> void:
	for _i in range(count):
		await process_frame


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	if not _failures.has(message):
		_failures.append(message)


func _dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


func _as_int(value: Variant, fallback: int = 0) -> int:
	if value == null:
		return fallback
	return int(value)


func _capture_original_files() -> void:
	_had_save = FileAccess.file_exists(SAVE_PATH)
	_had_backup = FileAccess.file_exists(BACKUP_PATH)
	if _had_save:
		_save_bytes = FileAccess.get_file_as_bytes(SAVE_PATH)
	if _had_backup:
		_backup_bytes = FileAccess.get_file_as_bytes(BACKUP_PATH)


func _restore_original_files() -> void:
	if _had_save:
		_write_bytes(SAVE_PATH, _save_bytes)
	else:
		_remove_file(SAVE_PATH)
	if _had_backup:
		_write_bytes(BACKUP_PATH, _backup_bytes)
	else:
		_remove_file(BACKUP_PATH)


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _write_json(path: String, data: Dictionary) -> void:
	_write_text(path, JSON.stringify(data, "\t"))


func _write_text(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(text)
	file.flush()


func _write_bytes(path: String, bytes: PackedByteArray) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return
	file.store_buffer(bytes)
	file.flush()


func _remove_file(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
