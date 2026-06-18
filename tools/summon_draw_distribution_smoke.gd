extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")

const SAVE_PATH := "user://player_state.json"
const SAVE_BACKUP_PATH := "user://player_state.backup.json"

var _save_bytes := PackedByteArray()
var _backup_bytes := PackedByteArray()
var _had_save := false
var _had_backup := false


func _initialize() -> void:
	_capture_save_files()
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta("codex_disable_persistence", true)
	root.add_child(state)
	await process_frame
	await process_frame

	var original_profile: Dictionary = state.player_profile.duplicate(true)
	var original_owned_cards: Array = state.owned_cards.duplicate(true)
	var original_owned_equipment: Array = state.owned_equipment.duplicate(true)
	state.player_profile["gold"] = 999999999
	state.player_profile["gems"] = 999999
	state.player_profile["summon_banner_state"] = {}

	var gem_card_counts := _roll_offer(state, "card", 0, 40)
	var gold_normal_1_counts := _roll_offer(state, "gold", 0, 20)
	var gold_normal_5_counts := _roll_offer(state, "gold", 1, 20)
	var gold_normal_10_counts := _roll_offer(state, "gold", 2, 20)
	var equipment_count := _roll_equipment_offer(state, "item", 2, 3)

	state.player_profile = original_profile
	state.owned_cards = original_owned_cards
	state.owned_equipment = original_owned_equipment
	root.remove_child(state)
	state.queue_free()
	_restore_save_files()

	print("SUMMON_GEM_CARD_UNIQUE=%d" % gem_card_counts.size())
	print("SUMMON_GEM_CARD_TOP=%s" % _format_counts(gem_card_counts))
	print("SUMMON_GOLD_NORMAL_1_UNIQUE=%d" % gold_normal_1_counts.size())
	print("SUMMON_GOLD_NORMAL_1_TOP=%s" % _format_counts(gold_normal_1_counts))
	print("SUMMON_GOLD_NORMAL_5_UNIQUE=%d" % gold_normal_5_counts.size())
	print("SUMMON_GOLD_NORMAL_5_TOP=%s" % _format_counts(gold_normal_5_counts))
	print("SUMMON_GOLD_NORMAL_10_UNIQUE=%d" % gold_normal_10_counts.size())
	print("SUMMON_GOLD_NORMAL_10_TOP=%s" % _format_counts(gold_normal_10_counts))
	print("SUMMON_EQUIPMENT_COUNT=%d" % equipment_count)

	if gem_card_counts.size() <= 1:
		push_error("SUMMON_DRAW_DISTRIBUTION_SMOKE_FAILED: gem card summon grants collapsed to one card.")
		quit(1)
		return
	if gold_normal_1_counts.size() <= 1:
		push_error("SUMMON_DRAW_DISTRIBUTION_SMOKE_FAILED: gold normal 1 summon grants collapsed to one card.")
		quit(1)
		return
	if gold_normal_5_counts.size() <= 1:
		push_error("SUMMON_DRAW_DISTRIBUTION_SMOKE_FAILED: gold normal 5 summon grants collapsed to one card.")
		quit(1)
		return
	if gold_normal_10_counts.size() <= 1:
		push_error("SUMMON_DRAW_DISTRIBUTION_SMOKE_FAILED: gold normal 10 summon grants collapsed to one card.")
		quit(1)
		return
	if equipment_count <= 0:
		push_error("SUMMON_DRAW_DISTRIBUTION_SMOKE_FAILED: equipment summon granted no equipment.")
		quit(1)
		return

	print("SUMMON_DRAW_DISTRIBUTION_SMOKE_OK")
	quit(0)


func _roll_offer(state: Node, tab_id: String, offer_index: int, iterations: int) -> Dictionary:
	var counts := {}
	for _i in range(iterations):
		var offer: Dictionary = state.get_summon_offer(tab_id, offer_index)
		var result: Dictionary = state.call("_perform_card_summon_offer", offer)
		var granted_cards: Array = result.get("granted_cards", []) if result.get("granted_cards", []) is Array else []
		for card_variant in granted_cards:
			if card_variant is not Dictionary:
				continue
			var card := card_variant as Dictionary
			var catalog_id := int(card.get("catalog_id", card.get("id", -1)))
			if float(card.get("og_c_proba", 0.0)) <= 0.0:
				push_error("SUMMON_DRAW_DISTRIBUTION_SMOKE_FAILED: random summon granted C0 card %d." % catalog_id)
				quit(1)
				return counts
			var label := "%s#%d" % [str(card.get("name", "CARD")), catalog_id]
			counts[label] = int(counts.get(label, 0)) + 1
	return counts


func _roll_equipment_offer(state: Node, tab_id: String, offer_index: int, iterations: int) -> int:
	var total := 0
	for _i in range(iterations):
		var offer: Dictionary = state.get_summon_offer(tab_id, offer_index)
		var result: Dictionary = state.call("_perform_item_summon_offer", offer)
		var granted_equipment: Array = result.get("granted_equipment", []) if result.get("granted_equipment", []) is Array else []
		total += granted_equipment.size()
	return total


func _format_counts(counts: Dictionary) -> String:
	var rows: Array = []
	for key in counts.keys():
		rows.append({
			"key": str(key),
			"count": int(counts.get(key, 0)),
		})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var a_count := int(a.get("count", 0))
		var b_count := int(b.get("count", 0))
		if a_count == b_count:
			return str(a.get("key", "")) < str(b.get("key", ""))
		return a_count > b_count
	)
	var parts: PackedStringArray = []
	for index in range(mini(rows.size(), 12)):
		var row := rows[index] as Dictionary
		parts.append("%s x%d" % [str(row.get("key", "")), int(row.get("count", 0))])
	return ", ".join(parts)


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
