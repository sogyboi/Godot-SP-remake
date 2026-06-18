extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")

const SAVE_PATH := "user://player_state.json"
const BACKUP_PATH := "user://player_state.backup.json"
const TEST_DISABLE_SAVE_META := "codex_disable_persistence"

var _failures: Array[String] = []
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

	_check_sale_persists_after_reload()
	_check_minimum_roster_guard()

	_restore_original_files()

	if _failures.is_empty():
		print("SELL_OWNED_CARDS_PERSISTENCE_SMOKE_OK")
		quit(0)
		return

	for failure in _failures:
		push_error(failure)
	print("SELL_OWNED_CARDS_PERSISTENCE_SMOKE_FAIL")
	quit(1)


func _check_sale_persists_after_reload() -> void:
	var state := _new_state_with_starter(false)
	var cards := _expanded_owned_cards(state, 12)
	state.set("owned_cards", _duplicate_card_array(cards))
	state.save_game()

	var before_count := _owned_cards(state).size()
	var sale_ids := _first_sellable_ids(state, 3)
	_expect(sale_ids.size() == 3, "setup should provide three sellable cards")
	var sale_total := int(state.sell_owned_cards(sale_ids))
	_expect(sale_total > 0, "normal sale should grant gold")
	_expect(_owned_cards(state).size() == before_count - sale_ids.size(), "normal sale removes cards from live state")

	var live_save := _read_json(SAVE_PATH)
	var live_cards := _array_from(live_save.get("owned_cards", []))
	for sold_id in sale_ids:
		_expect(not _cards_contain_owned_id(live_cards, int(sold_id)), "sold card %d should be absent from live save" % int(sold_id))

	var reload_state := _new_blank_state(false)
	reload_state.load_persistent_state()
	var reloaded_cards := _owned_cards(reload_state)
	_expect(reloaded_cards.size() == before_count - sale_ids.size(), "normal sale count should persist after reload")
	for sold_id in sale_ids:
		_expect(reload_state.get_owned_card_by_id(int(sold_id)).is_empty(), "sold card %d should stay gone after reload" % int(sold_id))

	_dispose_state(reload_state)
	_dispose_state(state)


func _check_minimum_roster_guard() -> void:
	var state := _new_state_with_starter(true)
	var cards := _expanded_owned_cards(state, 5)
	state.set("owned_cards", _duplicate_card_array(cards))
	state.set("active_party", [null, null, null, null])

	var sale_ids := _first_owned_ids(state, 2)
	_expect(sale_ids.size() == 2, "minimum guard setup should provide two sale ids")
	var before_count := _owned_cards(state).size()
	var sale_total := int(state.sell_owned_cards(sale_ids))
	_expect(sale_total == 0, "selling below the minimum roster should be blocked")
	_expect(_owned_cards(state).size() == before_count, "blocked minimum-roster sale should not remove cards")
	for sold_id in sale_ids:
		_expect(not state.get_owned_card_by_id(int(sold_id)).is_empty(), "blocked card %d should remain owned" % int(sold_id))

	_dispose_state(state)


func _new_state_with_starter(disable_persistence: bool = true) -> Node:
	var state := _new_blank_state(disable_persistence)
	state.call("_apply_save_metadata", {}, 0)
	var starter: Dictionary = state.call("_load_starter_state")
	state.call("_apply_state_data", starter)
	return state


func _new_blank_state(disable_persistence: bool = true) -> Node:
	var state := GameStateScript.new()
	if disable_persistence:
		state.set_meta(TEST_DISABLE_SAVE_META, true)
	return state


func _dispose_state(state: Node) -> void:
	if state == null:
		return
	var catalog: Variant = state.get("card_catalog")
	if catalog != null and catalog.has_method("clear_runtime_caches"):
		catalog.call("clear_runtime_caches")
	state.free()


func _expanded_owned_cards(state: Node, target_count: int) -> Array:
	var cards := _duplicate_card_array(_owned_cards(state))
	_expect(not cards.is_empty(), "starter state should provide seed owned cards")
	if cards.is_empty():
		return []
	var source_cards := _duplicate_card_array(cards)
	var next_id := 1
	for card_variant in cards:
		var card := _dict_from(card_variant)
		next_id = maxi(next_id, int(card.get("id", 0)) + 1)
	var source_index := 0
	while cards.size() < target_count:
		var source := _dict_from(source_cards[source_index % source_cards.size()])
		var clone := source.duplicate(true)
		clone["id"] = next_id
		clone["level"] = 1
		clone["card_exp"] = 0
		clone["upgrade"] = 0
		cards.append(clone)
		next_id += 1
		source_index += 1
	return cards


func _first_sellable_ids(state: Node, count: int) -> Array:
	var result: Array = []
	for card_variant in _owned_cards(state):
		var card := _dict_from(card_variant)
		var owned_id := int(card.get("id", -1))
		if owned_id <= 0 or bool(state.is_owned_card_locked_for_destruction(owned_id)):
			continue
		result.append(owned_id)
		if result.size() >= count:
			break
	return result


func _first_owned_ids(state: Node, count: int) -> Array:
	var result: Array = []
	for card_variant in _owned_cards(state):
		var card := _dict_from(card_variant)
		var owned_id := int(card.get("id", -1))
		if owned_id <= 0:
			continue
		result.append(owned_id)
		if result.size() >= count:
			break
	return result


func _cards_contain_owned_id(cards: Array, owned_id: int) -> bool:
	for card_variant in cards:
		var card := _dict_from(card_variant)
		if int(card.get("id", -1)) == owned_id:
			return true
	return false


func _owned_cards(state: Node) -> Array:
	var cards: Variant = state.get("owned_cards")
	return cards if cards is Array else []


func _duplicate_card_array(cards: Array) -> Array:
	var result: Array = []
	for card_variant in cards:
		var card := _dict_from(card_variant)
		if not card.is_empty():
			result.append(card.duplicate(true))
	return result


func _array_from(value: Variant) -> Array:
	return value if value is Array else []


func _dict_from(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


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
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _write_bytes(path: String, bytes: PackedByteArray) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_failures.append("Unable to restore %s" % path)
		return
	file.store_buffer(bytes)
	file.close()


func _remove_file(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	if not _failures.has(message):
		_failures.append(message)
