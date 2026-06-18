extends SceneTree

const GameStateScript = preload("res://scripts/game_state.gd")

const PUSH_KEYS := [
	"push_guild_explorer",
	"push_shop_free",
	"push_summon_free",
	"push_guild_attendance",
	"push_daily_missions",
	"push_weekly_missions",
	"push_hellgate_daily",
	"push_hellgate_weekly",
	"push_battle_daily",
	"push_battle_weekly",
	"push_guild_war_weekly",
	"push_apk_update",
]
const EXPLORER_FIXTURE_CARD_FORCE := 3200

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta("codex_disable_persistence", true)
	root.add_child(state)
	await process_frame
	await process_frame

	_verify_profile_migration(state)
	_verify_snapshot_rows(state)
	await _verify_update_available_scheduling(state)
	await _verify_explorer_scheduling(state)
	await _verify_daily_reset_scheduling(state)
	await _verify_free_summon_scheduling(state)

	if _failures.is_empty():
		print("PUSH_NOTIFICATION_SCHEDULER_OK")
	else:
		for failure in _failures:
			push_error(failure)
	quit(1 if not _failures.is_empty() else 0)


func _verify_profile_migration(state: Node) -> void:
	var migrated_false := state.call("_sanitize_player_profile", {"push_all": false}) as Dictionary
	for key: String in PUSH_KEYS:
		if _as_bool(migrated_false.get(key, true)):
			_fail("Push key %s did not inherit push_all=false." % key)
	var migrated_legacy := state.call("_sanitize_player_profile", {
		"push_all": true,
		"push_emblem": false,
		"push_trade": false,
		"push_hellboss": false,
	}) as Dictionary
	for key: String in PUSH_KEYS:
		if not _as_bool(migrated_legacy.get(key, false)):
			_fail("Legacy push keys still affected %s." % key)


func _verify_snapshot_rows(state: Node) -> void:
	var snapshot: Dictionary = state.get_push_notification_snapshot()
	var lookup := _row_lookup(snapshot.get("rows", []))
	for row_id in ["apk_update_available", "daily_missions_reset", "weekly_missions_reset", "guild_war_weekly_reward_reset"]:
		var row := _as_dict(lookup.get(row_id, {}))
		if row.is_empty():
			_fail("Push snapshot row %s is missing." % row_id)
			continue
		if row_id == "apk_update_available":
			if str(row.get("status_text", "")).strip_edges() == "":
				_fail("APK update push row did not expose a status.")
			continue
		if not _as_bool(row.get("available_now", false)) and int(row.get("next_unix", 0)) <= int(Time.get_unix_time_from_system()):
			_fail("Push snapshot row %s did not compute a future next_unix." % row_id)


func _verify_update_available_scheduling(state: Node) -> void:
	var result: Dictionary = state.schedule_apk_update_available_notification({
		"available": true,
		"latest_version": "9.9.9-test",
		"latest_version_code": 999,
		"required": true,
		"platform": "android",
		"platform_label": "Android APK",
		"release_page_url": "https://github.com/example/spirit-stones/releases/tag/v9.9.9-test",
	})
	if not _as_bool(result.get("scheduled", false)):
		_fail("APK update notification did not schedule: %s" % str(result))
		return
	await process_frame
	await process_frame
	var scheduled: Dictionary = state.debug_get_scheduled_push_notifications()
	if not _has_prefix(scheduled, "push_apk_update_available_"):
		var snapshot: Dictionary = state.get_push_notification_snapshot()
		_fail("APK update notification was not present in scheduled push debug data. scheduled=%s snapshot=%s" % [str(scheduled), str(_as_dict(_row_lookup(snapshot.get("rows", [])).get("apk_update_available", {})))])
	var duplicate: Dictionary = state.schedule_apk_update_available_notification({
		"available": true,
		"latest_version": "9.9.9-test",
		"latest_version_code": 999,
		"required": true,
		"platform": "android",
		"platform_label": "Android APK",
	})
	if _as_bool(duplicate.get("scheduled", false)) or not _as_bool(duplicate.get("already_sent", false)):
		_fail("Duplicate APK update notification was not suppressed.")
	state.player_profile["push_apk_update"] = false
	var disabled: Dictionary = state.schedule_apk_update_available_notification({
		"available": true,
		"latest_version": "10.0.0-test",
		"latest_version_code": 1000,
		"platform": "android",
		"platform_label": "Android APK",
	})
	if str(disabled.get("reason", "")) != "disabled":
		_fail("Disabled APK update push preference did not block scheduling.")
	state.player_profile["push_apk_update"] = true


func _verify_explorer_scheduling(state: Node) -> void:
	var explorer_snapshot: Dictionary = state.get_guild_explorer_snapshot()
	var slots_variant: Variant = explorer_snapshot.get("slots", [])
	if slots_variant is Array:
		for slot_variant in slots_variant:
			var slot := _as_dict(slot_variant)
			if _as_bool(slot.get("active", false)):
				state.recall_guild_explorer_team(int(slot.get("slot_index", 0)))
				await process_frame
				await process_frame
	if state.has_method("auto_fill_guild_explorer_party"):
		_seed_dispatchable_explorer_fixture(state)
		state.auto_fill_guild_explorer_party()
	var seeded_snapshot: Dictionary = state.get_guild_explorer_snapshot()
	var missions_variant: Variant = seeded_snapshot.get("missions", [])
	var first_mission := _as_dict(missions_variant[0] if missions_variant is Array and not (missions_variant as Array).is_empty() else {})
	var required_force := int(first_mission.get("force_requirement", 0))
	var effective_force := int(seeded_snapshot.get("effective_party_force", 0))
	if required_force > 0 and effective_force < required_force:
		_fail("Guild explorer fixture force too low: %d / %d." % [effective_force, required_force])
		return
	var dispatch: Dictionary = state.start_guild_explorer_dispatch(0, 0)
	if str(dispatch.get("error", "")) != "":
		_fail("Guild explorer dispatch failed: %s" % str(dispatch.get("error", "")))
		return
	await process_frame
	await process_frame
	var scheduled_after_dispatch: Dictionary = state.debug_get_scheduled_push_notifications()
	if not _has_prefix(scheduled_after_dispatch, "push_guild_explorer_slot_"):
		_fail("Guild explorer dispatch did not schedule a return notification.")
	var recall: Dictionary = state.recall_guild_explorer_team(0)
	if str(recall.get("error", "")) != "":
		_fail("Guild explorer recall failed: %s" % str(recall.get("error", "")))
		return
	await process_frame
	await process_frame
	var scheduled_after_recall: Dictionary = state.debug_get_scheduled_push_notifications()
	if _has_prefix(scheduled_after_recall, "push_guild_explorer_slot_"):
		_fail("Guild explorer recall did not clear return notifications.")


func _seed_dispatchable_explorer_fixture(state: Node) -> void:
	var cards: Array = []
	var colors := ["red", "blue", "green", "yellow"]
	for index in range(4):
		cards.append({
			"id": 990001 + index,
			"name": "Scheduler Scout %d" % (index + 1),
			"class": "Warrior",
			"color": colors[index],
			"atk": EXPLORER_FIXTURE_CARD_FORCE,
			"hp": EXPLORER_FIXTURE_CARD_FORCE,
			"level": 1,
		})
	state.owned_cards = cards
	state.guild_explorer_party = []


func _verify_daily_reset_scheduling(state: Node) -> void:
	var claim: Dictionary = state.claim_shop_free_gems()
	if claim.is_empty():
		_fail("Shop free gems claim failed.")
		return
	await process_frame
	await process_frame
	var scheduled: Dictionary = state.debug_get_scheduled_push_notifications()
	if not scheduled.has("push_shop_free_gems_reset"):
		_fail("Shop free gems claim did not schedule its daily reset notification.")


func _verify_free_summon_scheduling(state: Node) -> void:
	var summon_snapshot: Dictionary = state.get_summon_snapshot()
	var offer := _find_free_daily_offer(summon_snapshot)
	if offer.is_empty():
		_fail("Could not find a free daily summon offer for notification scheduling.")
		return
	var result: Dictionary = state.perform_summon(str(offer.get("tab_id", "")), str(offer.get("id", "")), false)
	if result.is_empty() or not _as_bool(result.get("free_daily_used", false)):
		_fail("Free daily summon did not complete as expected.")
		return
	await process_frame
	await process_frame
	var scheduled: Dictionary = state.debug_get_scheduled_push_notifications()
	if not scheduled.has("push_free_summon_reset"):
		_fail("Free daily summon did not schedule its reset notification.")


func _row_lookup(rows_variant: Variant) -> Dictionary:
	var lookup := {}
	if rows_variant is Array:
		for row_variant in rows_variant:
			var row := _as_dict(row_variant)
			var row_id := str(row.get("id", ""))
			if row_id != "":
				lookup[row_id] = row
	return lookup


func _find_free_daily_offer(snapshot: Dictionary) -> Dictionary:
	var tabs := _as_dict(snapshot.get("tabs", {}))
	for tab_key_variant: Variant in tabs.keys():
		var tab_id := str(tab_key_variant)
		var tab_snapshot := _as_dict(tabs.get(tab_id, {}))
		var offers_variant: Variant = tab_snapshot.get("offers", [])
		if offers_variant is not Array:
			continue
		for offer_variant in offers_variant:
			var offer := _as_dict(offer_variant)
			if _as_bool(offer.get("free_daily", false)) and _as_bool(offer.get("can_purchase", false)) and _as_bool(offer.get("free_available", false)):
				offer["tab_id"] = tab_id
				return offer
	return {}


func _has_prefix(entries: Dictionary, prefix: String) -> bool:
	for key_variant: Variant in entries.keys():
		if str(key_variant).begins_with(prefix):
			return true
	return false


func _as_bool(value: Variant) -> bool:
	match typeof(value):
		TYPE_BOOL:
			return value
		TYPE_INT, TYPE_FLOAT:
			return value != 0
		TYPE_STRING, TYPE_STRING_NAME:
			var normalized := str(value).strip_edges().to_lower()
			return not (normalized == "" or normalized == "0" or normalized == "false" or normalized == "off")
		_:
			return value != null


func _as_dict(value: Variant) -> Dictionary:
	return value as Dictionary if value is Dictionary else {}


func _fail(message: String) -> void:
	_failures.append(message)
