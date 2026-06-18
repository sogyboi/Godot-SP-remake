extends SceneTree

const EconomyBalanceScript := preload("res://scripts/economy_balance.gd")
const GameStateScript := preload("res://scripts/game_state.gd")
const QuestCampaignCatalogScript := preload("res://scripts/quest_campaign_catalog.gd")

const BOX_SAMPLE_COUNT := 600
const WATCH_KEYS := [
	"wine",
	"stamina_potion",
	"battle_wine",
	"hell_wine",
	"item_ticket",
	"random_box",
	"super_random_box",
	"super_random_key_1",
	"super_random_key_2",
	"super_random_key_3",
	"super_random_key_4",
	"super_random_key_5",
	"super_random_key_6",
	"item_emergency_portion",
	"item_increase_turn",
	"item_skill_block",
]

var _watch_lookup := {}
var _config_counts := {}
var _config_examples := {}
var _sample_rows := {}
var _direct_apply := {}
var _box_open_counts := {}
var _gaps: Array[String] = []
var _failures: Array[String] = []
var _route_stage_count := 0
var _reward_economy_stats := {}


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_build_watch_lookup()
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta("codex_disable_persistence", true)
	root.add_child(state)
	await process_frame
	await process_frame

	_scan_campaign_config()
	_scan_box_tables()
	_probe_direct_reward_rows(state)
	_probe_box_opening(state)
	_probe_stage_discovery_metadata(state)
	_collect_gaps()
	_validate_reward_economy_stats()

	var report := {
		"version": 1,
		"route_stage_count": _route_stage_count,
		"watch_keys": WATCH_KEYS.duplicate(true),
		"configured_sources": _config_counts.duplicate(true),
		"source_examples": _config_examples.duplicate(true),
		"reward_economy_stats": _reward_economy_stats.duplicate(true),
		"direct_reward_row_apply": _direct_apply.duplicate(true),
		"box_open_counts": _box_open_counts.duplicate(true),
		"gaps": _gaps.duplicate(true),
		"failures": _failures.duplicate(true),
	}
	print("CONSUMABLE_DROP_PROBE_REPORT")
	print(JSON.stringify(report, "\t"))

	root.remove_child(state)
	state.queue_free()

	if _failures.is_empty():
		print("CONSUMABLE_DROP_PROBE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("CONSUMABLE_DROP_PROBE_FAIL")
	quit(1)


func _build_watch_lookup() -> void:
	_watch_lookup.clear()
	for key_variant in WATCH_KEYS:
		_watch_lookup[str(key_variant)] = true


func _scan_campaign_config() -> void:
	_reset_reward_economy_stats()
	var stages_per_dungeon := QuestCampaignCatalogScript.stages_per_dungeon()
	var lands: Array = QuestCampaignCatalogScript.get_lands()
	for land_variant in lands:
		var land := _as_dictionary(land_variant)
		var land_id := str(land.get("id", "land1"))
		var locations: Array = QuestCampaignCatalogScript.get_locations_for_land(land_id)
		for location_index in range(locations.size()):
			var location := _as_dictionary(locations[location_index])
			var location_number := int(location.get("number", location_index + 1))
			var dungeons := _as_array(location.get("dungeons", []))
			for dungeon_index in range(dungeons.size()):
				for stage_number in range(1, stages_per_dungeon + 1):
					var config := QuestCampaignCatalogScript.build_battle_config(land_id, location_number, dungeon_index, stage_number, true)
					if config.is_empty():
						continue
					_route_stage_count += 1
					var stage_id := str(config.get("id", "%s:%d:%d:%d" % [land_id, location_number, dungeon_index, stage_number]))
					var rewards := _as_dictionary(config.get("rewards", {}))
					var repeatable_rows := _as_array(rewards.get("repeatable_rows", []))
					_record_repeatable_reward_economy(repeatable_rows, stage_number == stages_per_dungeon, stage_id)
					_record_rows(repeatable_rows, "quest_repeatable", stage_id)
					_record_rows(_as_array(rewards.get("clear_bonus_rows", [])), "quest_clear_bonus", stage_id)
					_record_rows(_as_array(rewards.get("perfect_bonus_rows", [])), "quest_perfect_bonus", stage_id)
					for slot_variant in _as_array(rewards.get("stage_reward_slots", [])):
						var slot := _as_dictionary(slot_variant)
						_record_discovery_rare_economy(slot)
						_record_watch_row(
							_as_dictionary(slot.get("reward_row", {})),
							"quest_stage_discovery:%s" % str(slot.get("slot_id", "")),
							stage_id
						)


func _reset_reward_economy_stats() -> void:
	_reward_economy_stats = {
		"normal_repeat_battle_consumable_rows": 0,
		"boss_repeat_battle_consumable_rows": 0,
		"boss_drop_chance_min": 1.0,
		"boss_drop_chance_max": 0.0,
		"discovery_rare_slot_count": 0,
		"discovery_rare_random_box_weight": 0.0,
		"discovery_rare_super_box_weight": 0.0,
		"discovery_rare_super_key_weight": 0.0,
		"discovery_rare_item_ticket_weight": 0.0,
		"super_box_lane_count": 0,
		"super_box_lane_super_box_weight": 0.0,
		"super_box_lane_key_weight": 0.0,
		"super_box_lane_keys_per_super_box": 0.0,
	}


func _record_repeatable_reward_economy(rows: Array, is_boss_stage: bool, _stage_id: String) -> void:
	for row_variant in rows:
		var row := _as_dictionary(row_variant)
		if row.is_empty():
			continue
		if not _row_has_battle_consumable(row):
			continue
		if is_boss_stage:
			_reward_economy_stats["boss_repeat_battle_consumable_rows"] = int(_reward_economy_stats.get("boss_repeat_battle_consumable_rows", 0)) + 1
			var chance := _normalized_chance(row.get("drop_chance", row.get("reward_chance", row.get("grant_chance", 1.0))))
			_reward_economy_stats["boss_drop_chance_min"] = minf(float(_reward_economy_stats.get("boss_drop_chance_min", 1.0)), chance)
			_reward_economy_stats["boss_drop_chance_max"] = maxf(float(_reward_economy_stats.get("boss_drop_chance_max", 0.0)), chance)
		else:
			_reward_economy_stats["normal_repeat_battle_consumable_rows"] = int(_reward_economy_stats.get("normal_repeat_battle_consumable_rows", 0)) + 1


func _record_discovery_rare_economy(slot: Dictionary) -> void:
	if str(slot.get("slot_id", "")) != "rare_bonus":
		return
	var row := _as_dictionary(slot.get("reward_row", {}))
	if str(row.get("grant_kind", "")) != "weighted_reward":
		return
	_reward_economy_stats["discovery_rare_slot_count"] = int(_reward_economy_stats.get("discovery_rare_slot_count", 0)) + 1
	var slot_super_box_weight := 0.0
	var slot_key_weight := 0.0
	for entry_variant in _as_array(row.get("reward_entries", [])):
		var entry := _as_dictionary(entry_variant)
		var weight := maxf(float(entry.get("weight", 1.0)), 0.0)
		var entry_keys := _reward_entry_profile_keys(entry)
		for key_variant in entry_keys:
			var key := str(key_variant)
			match key:
				"random_box":
					_reward_economy_stats["discovery_rare_random_box_weight"] = float(_reward_economy_stats.get("discovery_rare_random_box_weight", 0.0)) + weight
				"super_random_box":
					_reward_economy_stats["discovery_rare_super_box_weight"] = float(_reward_economy_stats.get("discovery_rare_super_box_weight", 0.0)) + weight
					slot_super_box_weight += weight
				"item_ticket":
					_reward_economy_stats["discovery_rare_item_ticket_weight"] = float(_reward_economy_stats.get("discovery_rare_item_ticket_weight", 0.0)) + weight
				_:
					if key.begins_with("super_random_key_"):
						_reward_economy_stats["discovery_rare_super_key_weight"] = float(_reward_economy_stats.get("discovery_rare_super_key_weight", 0.0)) + weight
						slot_key_weight += weight
	if slot_super_box_weight > 0.0:
		_reward_economy_stats["super_box_lane_count"] = int(_reward_economy_stats.get("super_box_lane_count", 0)) + 1
		_reward_economy_stats["super_box_lane_super_box_weight"] = float(_reward_economy_stats.get("super_box_lane_super_box_weight", 0.0)) + slot_super_box_weight
		_reward_economy_stats["super_box_lane_key_weight"] = float(_reward_economy_stats.get("super_box_lane_key_weight", 0.0)) + slot_key_weight
	var lane_box_weight := float(_reward_economy_stats.get("super_box_lane_super_box_weight", 0.0))
	if lane_box_weight > 0.0:
		_reward_economy_stats["super_box_lane_keys_per_super_box"] = float(_reward_economy_stats.get("super_box_lane_key_weight", 0.0)) / lane_box_weight


func _row_has_battle_consumable(row: Dictionary) -> bool:
	for key_variant in _reward_row_profile_keys(row):
		if _is_battle_consumable_key(str(key_variant)):
			return true
	return false


func _reward_entry_profile_keys(entry: Dictionary) -> Array:
	var keys: Array = []
	for row_variant in _as_array(entry.get("reward_rows", [])):
		keys.append_array(_reward_row_profile_keys(_as_dictionary(row_variant)))
	return keys


func _reward_row_profile_keys(row: Dictionary) -> Array:
	if row.is_empty():
		return []
	if str(row.get("grant_kind", "")) == "weighted_reward":
		var keys: Array = []
		for entry_variant in _as_array(row.get("reward_entries", [])):
			keys.append_array(_reward_entry_profile_keys(_as_dictionary(entry_variant)))
		return keys
	if str(row.get("grant_kind", "")) != "profile_counter":
		return []
	return [_canonical_profile_key(row.get("profile_key", ""))]


func _validate_reward_economy_stats() -> void:
	if int(_reward_economy_stats.get("normal_repeat_battle_consumable_rows", 0)) > 0:
		_fail("Normal repeat stages include direct battle consumable rows.")
	if int(_reward_economy_stats.get("boss_repeat_battle_consumable_rows", 0)) <= 0:
		_fail("Boss repeat stages have no direct battle consumable rows.")
	var min_chance := float(_reward_economy_stats.get("boss_drop_chance_min", 1.0))
	var max_chance := float(_reward_economy_stats.get("boss_drop_chance_max", 0.0))
	if min_chance < 0.03 or max_chance > 0.06:
		_fail("Boss repeat battle consumable chance is outside the 3-6%% target range.")
	if int(_reward_economy_stats.get("discovery_rare_slot_count", 0)) <= 0:
		_fail("Stage discovery has no rare reward slots.")
	if float(_reward_economy_stats.get("discovery_rare_super_box_weight", 0.0)) <= 0.0:
		_fail("Stage discovery rare slots never award Super Random Boxes.")
	if float(_reward_economy_stats.get("discovery_rare_super_key_weight", 0.0)) <= 0.0:
		_fail("Stage discovery rare slots never award Super Random Keys.")
	if float(_reward_economy_stats.get("discovery_rare_item_ticket_weight", 0.0)) <= 0.0:
		_fail("Stage discovery rare slots never award Item Tickets.")
	var key_per_box := float(_reward_economy_stats.get("super_box_lane_keys_per_super_box", 0.0))
	if key_per_box < 0.5 or key_per_box > 1.0:
		_fail("Super Random Box lane key economy is outside the 1 key per 1-2 boxes target.")


func _scan_box_tables() -> void:
	var box_config := EconomyBalanceScript.random_box_config()
	var boxes := _as_dictionary(box_config.get("boxes", {}))
	for box_key_variant in boxes.keys():
		var box_key := str(box_key_variant)
		for entry_variant in _as_array(boxes.get(box_key_variant, [])):
			var entry := _as_dictionary(entry_variant)
			_record_rows(
				_as_array(entry.get("reward_rows", [])),
				"box_table:%s" % box_key,
				"weight=%s" % str(entry.get("weight", ""))
			)


func _record_rows(rows: Array, source: String, context: String) -> void:
	for row_variant in rows:
		_record_watch_row(_as_dictionary(row_variant), source, context)


func _record_watch_row(row: Dictionary, source: String, context: String) -> void:
	if row.is_empty():
		return
	if str(row.get("grant_kind", "")) == "weighted_reward":
		for entry_variant in _as_array(row.get("reward_entries", [])):
			var entry := _as_dictionary(entry_variant)
			_record_rows(_as_array(entry.get("reward_rows", [])), "%s:weighted" % source, context)
		return
	if str(row.get("grant_kind", "")) != "profile_counter":
		return
	var key := _canonical_profile_key(row.get("profile_key", ""))
	if not _is_watch_key(key):
		return
	_config_counts[key] = int(_config_counts.get(key, 0)) + 1
	if not _config_examples.has(key):
		_config_examples[key] = {
			"source": source,
			"context": context,
			"label": str(row.get("label", "")),
			"amount": int(row.get("amount", row.get("value", 0))),
		}
	if not _sample_rows.has(key):
		_sample_rows[key] = row.duplicate(true)


func _probe_direct_reward_rows(state: Node) -> void:
	for key_variant in _sample_rows.keys():
		var key := str(key_variant)
		var before := _profile_counter_value(state, key)
		var grants: Array = state.call("_apply_reward_rows", [_as_dictionary(_sample_rows[key_variant]).duplicate(true)])
		var after := _profile_counter_value(state, key)
		var ok := after > before
		_direct_apply[key] = {
			"ok": ok,
			"before": before,
			"after": after,
			"grants": _compact_grants(grants),
		}
		if not ok:
			_fail("Configured reward row for %s did not increment the profile counter." % key)


func _probe_box_opening(state: Node) -> void:
	var profile: Dictionary = state.get("player_profile") if state.get("player_profile") is Dictionary else {}
	for key_variant in WATCH_KEYS:
		var key := str(key_variant)
		if key.begins_with("super_random_key_"):
			continue
		profile[key] = 0
	profile["random_box"] = BOX_SAMPLE_COUNT
	profile["super_random_box"] = BOX_SAMPLE_COUNT
	profile["super_random_keys"] = [BOX_SAMPLE_COUNT, 0, 0, 0, 0, 0]
	state.set("player_profile", profile)

	var random_result: Dictionary = state.open_inventory_boxes("random_box", BOX_SAMPLE_COUNT)
	var super_result: Dictionary = state.open_inventory_boxes("super_random_box", BOX_SAMPLE_COUNT)
	var counts := {
		"random_box_opened": int(random_result.get("opened_count", 0)),
		"super_random_box_opened": int(super_result.get("opened_count", 0)),
		"random_box_ok": bool(random_result.get("ok", false)),
		"super_random_box_ok": bool(super_result.get("ok", false)),
		"grants": {},
	}
	_count_grants(_as_array(random_result.get("grants", [])), counts["grants"])
	_count_grants(_as_array(super_result.get("grants", [])), counts["grants"])
	_box_open_counts = counts
	if int(counts.get("random_box_opened", 0)) != BOX_SAMPLE_COUNT:
		_fail("Random Box opened %d/%d in consumable probe." % [int(counts.get("random_box_opened", 0)), BOX_SAMPLE_COUNT])
	if int(counts.get("super_random_box_opened", 0)) != BOX_SAMPLE_COUNT:
		_fail("Super Random Box opened %d/%d in consumable probe." % [int(counts.get("super_random_box_opened", 0)), BOX_SAMPLE_COUNT])
	for required_key in ["item_emergency_portion", "item_increase_turn", "item_skill_block"]:
		if int((counts["grants"] as Dictionary).get(required_key, 0)) <= 0:
			_fail("Box opening probe did not produce %s." % required_key)


func _probe_stage_discovery_metadata(state: Node) -> void:
	var config := QuestCampaignCatalogScript.build_battle_config("land1", 1, 0, 6, true)
	var rewards := _as_dictionary(config.get("rewards", {}))
	var rare_slot := _find_stage_reward_slot(_as_array(rewards.get("stage_reward_slots", [])), "rare_bonus")
	if rare_slot.is_empty():
		_fail("Stage discovery metadata probe could not find the rare bonus slot.")
		return
	var saw_key := false
	var saw_ticket := false
	var saw_super_box := false
	for trial in range(120):
		var stage_id := "rare_metadata_probe_%d" % trial
		state.quest_progress["stage_reward_unlocks"] = {}
		var unlocked: Dictionary = state.call("_unlock_next_stage_discovery_reward", {
			"stage_reward_slots": [rare_slot.duplicate(true)],
			"stage_reward_stage_id": stage_id,
		}, {"stage_id": stage_id})
		if unlocked.is_empty():
			_fail("Stage discovery metadata probe produced an empty rare reward.")
			continue
		var stored_unlocks := _as_dictionary(state.call("get_quest_stage_reward_unlocks", stage_id))
		var stored_slots := _as_dictionary(stored_unlocks.get("revealed_slots", {}))
		var stored := _as_dictionary(stored_slots.get("rare_bonus", {}))
		var profile_key := _canonical_profile_key(unlocked.get("profile_key", ""))
		if profile_key == "super_random_keys":
			saw_key = true
			var key_index := int(unlocked.get("super_random_key_index", -1))
			var expected_icon := "rewardicon_key_%d.png" % (key_index + 1)
			if key_index < 0 or int(stored.get("super_random_key_index", -1)) != key_index:
				_fail("Stage discovery stored Super Random Key reward without its key index.")
			if str(unlocked.get("icon_frame_name", "")) != expected_icon or str(stored.get("icon_frame_name", "")) != expected_icon:
				_fail("Stage discovery Super Random Key reward did not preserve the key icon.")
		elif profile_key == "item_ticket":
			saw_ticket = true
			if str(unlocked.get("icon_frame_name", "")) != "rewardicon_ticket_equip.png" or str(stored.get("icon_frame_name", "")) != "rewardicon_ticket_equip.png":
				_fail("Stage discovery Item Ticket reward did not preserve the ticket icon.")
		elif profile_key == "super_random_box":
			saw_super_box = true
	if not saw_key:
		_fail("Stage discovery metadata probe did not roll a Super Random Key sample.")
	if not saw_ticket:
		_fail("Stage discovery metadata probe did not roll an Item Ticket sample.")
	if not saw_super_box:
		_fail("Stage discovery metadata probe did not roll a Super Random Box sample.")


func _count_grants(grants: Array, counts: Dictionary) -> void:
	for grant_variant in grants:
		var grant := _as_dictionary(grant_variant)
		var key := _canonical_profile_key(grant.get("profile_key", ""))
		if key == "super_random_keys":
			var index := int(grant.get("super_random_key_index", -1)) + 1
			if index > 0:
				key = "super_random_key_%d" % index
		if key == "" or not _is_watch_key(key):
			continue
		counts[key] = int(counts.get(key, 0)) + int(grant.get("amount", 1))


func _collect_gaps() -> void:
	for key_variant in WATCH_KEYS:
		var key := str(key_variant)
		if int(_config_counts.get(key, 0)) <= 0:
			_gaps.append("%s has no configured drop/source row in campaign rewards or box tables." % key)


func _profile_counter_value(state: Node, key: String) -> int:
	var profile: Dictionary = state.get("player_profile") if state.get("player_profile") is Dictionary else {}
	if key.begins_with("super_random_key_"):
		var index := clampi(int(key.get_slice("_", 3)), 1, 6) - 1
		var keys: Array = profile.get("super_random_keys", []) if profile.get("super_random_keys", []) is Array else []
		if index >= 0 and index < keys.size():
			return int(keys[index])
		return 0
	return int(profile.get(key, 0))


func _compact_grants(grants: Array) -> Array:
	var compact: Array = []
	for grant_variant in grants:
		var grant := _as_dictionary(grant_variant)
		if grant.is_empty():
			continue
		compact.append({
			"grant_kind": str(grant.get("grant_kind", "")),
			"profile_key": str(grant.get("profile_key", "")),
			"amount": int(grant.get("amount", 0)),
			"label": str(grant.get("label", "")),
			"super_random_key_index": int(grant.get("super_random_key_index", -1)),
		})
	return compact


func _canonical_profile_key(raw_key: Variant) -> String:
	var key := str(raw_key).strip_edges()
	var lower_key := key.to_lower()
	if lower_key.begins_with("superrandomkey"):
		var suffix := lower_key.substr("superrandomkey".length())
		return "super_random_key_%d" % clampi(int(suffix), 1, 6)
	if lower_key.begins_with("super_random_key_"):
		var suffix := lower_key.substr("super_random_key_".length())
		return "super_random_key_%d" % clampi(int(suffix), 1, 6)
	return lower_key


func _is_watch_key(key: String) -> bool:
	return _watch_lookup.has(key)


func _find_stage_reward_slot(slots: Array, slot_id: String) -> Dictionary:
	for slot_variant in slots:
		var slot := _as_dictionary(slot_variant)
		if str(slot.get("slot_id", "")) == slot_id:
			return slot.duplicate(true)
	return {}


func _is_battle_consumable_key(key: String) -> bool:
	return ["item_emergency_portion", "item_increase_turn", "item_skill_block"].has(key)


func _normalized_chance(raw_value: Variant) -> float:
	var chance := clampf(float(raw_value), 0.0, 100.0)
	if chance > 1.0:
		chance *= 0.01
	return chance


func _as_dictionary(value: Variant) -> Dictionary:
	return value as Dictionary if value is Dictionary else {}


func _as_array(value: Variant) -> Array:
	return value as Array if value is Array else []


func _fail(message: String) -> void:
	if _failures.has(message):
		return
	_failures.append(message)
