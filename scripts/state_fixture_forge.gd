extends RefCounted

const FIXTURE_VERSION := 1
const TEST_DISABLE_SAVE_META := "codex_disable_persistence"
const TEST_ALLOW_ONLINE_PERSISTENCE_META := "codex_allow_online_persistence"

const FIXTURE_IDS := [
	"first_login",
	"reward_ready",
	"low_currency",
	"full_inventory",
	"social_cache_loaded",
	"boss_unlocked",
	"midgame",
]


static func fixture_ids() -> Array:
	return FIXTURE_IDS.duplicate()


static func apply_fixture(state: Node, fixture_id: String, options: Dictionary = {}) -> Dictionary:
	if state == null:
		return {"ok": false, "fixture_id": fixture_id, "error": "GameState node is null."}
	var clean_id := fixture_id.strip_edges().to_lower()
	if not FIXTURE_IDS.has(clean_id):
		return {"ok": false, "fixture_id": clean_id, "error": "Unknown fixture."}

	state.set_meta(TEST_DISABLE_SAVE_META, true)
	state.set_meta(TEST_ALLOW_ONLINE_PERSISTENCE_META, false)
	state.set("_online_social_auth", {})
	state.set("_online_social_cache", {})
	if bool(options.get("reset", true)) and state.has_method("reset_session_from_seed"):
		state.call("reset_session_from_seed")

	var notes: Array[String] = []
	_apply_midgame_base(state, notes)
	match clean_id:
		"first_login":
			_apply_first_login(state, notes)
		"reward_ready":
			_apply_reward_ready(state, notes)
		"low_currency":
			_apply_low_currency(state, notes)
		"full_inventory":
			_apply_full_inventory(state, notes)
		"social_cache_loaded":
			_apply_social_cache_loaded(state, notes)
		"boss_unlocked":
			_apply_boss_unlocked(state, notes)
		"midgame":
			notes.append("Midgame base fixture applied.")

	_finalize_state(state)
	return {
		"ok": true,
		"version": FIXTURE_VERSION,
		"fixture_id": clean_id,
		"notes": notes,
		"snapshot": build_fixture_snapshot(state),
	}


static func build_fixture_snapshot(state: Node) -> Dictionary:
	if state == null:
		return {}
	var snapshot := {
		"profile": _call_dict(state, "get_player_profile_snapshot"),
		"stamina": _call_dict(state, "get_stamina_snapshot"),
		"inventory": _call_dict(state, "get_inventory_snapshot"),
		"save_health": _call_dict(state, "get_save_health_snapshot"),
		"social": _call_dict(state, "get_social_friends_snapshot"),
		"online_social": _redact_dict(_call_dict(state, "get_social_online_snapshot")),
		"worldboss": _call_dict(state, "get_worldboss_raid_snapshot"),
		"owned_card_count": _call_array(state, "get_owned_cards_snapshot").size(),
		"equipment_count": _call_array(state, "get_owned_equipment_entries").size(),
	}
	return _redact_dict(snapshot)


static func _apply_midgame_base(state: Node, notes: Array[String]) -> void:
	var profile := _profile_copy(state)
	profile["username"] = "Codex QA"
	profile["profile_setup_complete"] = true
	profile["level"] = maxi(int(profile.get("level", 1)), 8)
	profile["exp"] = maxi(int(profile.get("exp", 0)), 1840)
	profile["exp_to_next"] = maxi(int(profile.get("exp_to_next", 1)), 2600)
	profile["gold"] = maxi(int(profile.get("gold", 0)), 888888)
	profile["gems"] = maxi(int(profile.get("gems", 0)), 6666)
	profile["wine"] = maxi(int(profile.get("wine", 0)), 24)
	profile["daily_key_cap"] = maxi(int(profile.get("daily_key_cap", 3)), 6)
	profile["daily_key"] = maxi(int(profile.get("daily_key", 0)), int(profile["daily_key_cap"]))
	profile["battle_wine"] = maxi(int(profile.get("battle_wine", 0)), 14)
	profile["hell_wine"] = maxi(int(profile.get("hell_wine", 0)), 12)
	profile["spirit_stone"] = maxi(int(profile.get("spirit_stone", 0)), 260)
	profile["battle_coin"] = maxi(int(profile.get("battle_coin", 0)), 4200)
	profile["attendance_tickets"] = maxi(int(profile.get("attendance_tickets", 0)), 36)
	profile["safe_count"] = maxi(int(profile.get("safe_count", 0)), 7)
	profile["random_box"] = maxi(int(profile.get("random_box", 0)), 18)
	profile["super_random_box"] = maxi(int(profile.get("super_random_box", 0)), 6)
	profile["gold_ticket"] = maxi(int(profile.get("gold_ticket", 0)), 8)
	profile["platinum_ticket"] = maxi(int(profile.get("platinum_ticket", 0)), 5)
	profile["item_ticket"] = maxi(int(profile.get("item_ticket", 0)), 6)
	profile["debug_tools_enabled"] = true
	state.set("player_profile", profile)
	_ensure_owned_cards(state, 24)
	notes.append("Midgame currencies, keys, and owned-card floor set.")


static func _apply_first_login(state: Node, notes: Array[String]) -> void:
	var profile := _profile_copy(state)
	profile["username"] = ""
	profile["profile_setup_complete"] = false
	profile["level"] = 1
	profile["exp"] = 0
	profile["gold"] = 0
	profile["gems"] = 0
	profile["wine"] = 0
	profile["daily_key"] = 0
	profile["battle_wine"] = 0
	profile["hell_wine"] = 0
	state.set("player_profile", profile)
	notes.append("Profile setup incomplete with empty local currencies.")


static func _apply_reward_ready(state: Node, notes: Array[String]) -> void:
	var profile := _profile_copy(state)
	profile["battle_reward_state"] = {
		"pending_rewards": [
			{"kind": "gold", "amount": 1500, "label": "QA Gold"},
			{"kind": "gems", "amount": 25, "label": "QA Gems"},
		],
		"pending_source": "fixture_reward_ready",
	}
	profile["hellgate_reward_state"] = {
		"claimable": true,
		"selected_gate": 3,
		"selected_chest": 3,
	}
	state.set("player_profile", profile)
	notes.append("Battle and Hellgate reward-ready fields seeded.")


static func _apply_low_currency(state: Node, notes: Array[String]) -> void:
	var profile := _profile_copy(state)
	for key in ["gold", "gems", "wine", "daily_key", "battle_wine", "hell_wine", "battle_coin", "attendance_tickets", "safe_count", "random_box", "super_random_box", "gold_ticket", "platinum_ticket", "item_ticket"]:
		profile[key] = 0
	profile["spirit_stone"] = 8
	state.set("player_profile", profile)
	notes.append("Spendable currency and ticket values lowered.")


static func _apply_full_inventory(state: Node, notes: Array[String]) -> void:
	_ensure_owned_cards(state, 120)
	for item_id in [1001, 1002, 1003, 1004, 1005]:
		if state.has_method("grant_equipment_by_item_id"):
			state.call("grant_equipment_by_item_id", item_id, 6)
	var profile := _profile_copy(state)
	profile["equipment_current"] = maxi(int(profile.get("equipment_current", 0)), 50)
	profile["equipment_max"] = maxi(int(profile.get("equipment_max", 50)), int(profile["equipment_current"]))
	state.set("player_profile", profile)
	notes.append("Owned-card and equipment inventory pressure seeded.")


static func _apply_social_cache_loaded(state: Node, notes: Array[String]) -> void:
	var profile := _profile_copy(state)
	profile["friend_code"] = "SS-QA0001"
	profile["friend_count"] = 3
	profile["friend_point"] = 42
	profile["social_friends_state"] = {
		"player": {"friend_code": "SS-QA0001", "friend_count": 3, "friend_point": 42},
		"friends": [
			{"friend_code": "SS-QA0002", "name": "Mira", "level": 11},
			{"friend_code": "SS-QA0003", "name": "Rook", "level": 9},
		],
		"incoming_requests": [
			{"friend_code": "SS-QA0004", "name": "Lena", "status": "incoming"},
		],
	}
	state.set("player_profile", profile)
	state.set("_online_social_cache", {
		"configured": true,
		"enabled": true,
		"player_code": "SS-QA0001",
		"friends": profile["social_friends_state"]["friends"],
		"incoming_requests": profile["social_friends_state"]["incoming_requests"],
		"mailbox": [
			{"id": "fixture_mail_1", "kind": "heart", "status": "claimable"},
		],
	})
	notes.append("Local social state and redacted online cache seeded.")


static func _apply_boss_unlocked(state: Node, notes: Array[String]) -> void:
	var profile := _profile_copy(state)
	profile["level"] = maxi(int(profile.get("level", 1)), 18)
	profile["worldboss_raid_state"] = {
		"selected_mode": "worldboss",
		"worldboss_attempts": 3,
		"bossraid_attempts": 2,
		"totals": {
			"worldboss_attacks": 4,
			"worldboss_damage": 64000,
			"bossraid_attacks": 2,
			"bossraid_damage": 18000,
		},
	}
	state.set("player_profile", profile)
	notes.append("World boss and boss raid attempt state seeded.")


static func _finalize_state(state: Node) -> void:
	if state.has_method("refresh_time_gated_profile_state"):
		state.call("refresh_time_gated_profile_state", false, false)
	if state.has_signal("player_profile_changed"):
		state.emit_signal("player_profile_changed")


static func _ensure_owned_cards(state: Node, minimum_count: int) -> void:
	var cards := _call_array(state, "get_owned_cards_snapshot")
	var starter_ids := [1, 2, 3, 4, 5, 6, 20, 21, 22, 40, 41, 42, 80, 81, 82, 120, 121, 122, 200, 201, 202, 329, 330, 331]
	var index := 0
	while cards.size() < minimum_count and index < starter_ids.size() * 6:
		var catalog_id := int(starter_ids[index % starter_ids.size()])
		if state.has_method("add_owned_card_from_catalog_id"):
			state.call("add_owned_card_from_catalog_id", catalog_id)
		cards = _call_array(state, "get_owned_cards_snapshot")
		index += 1


static func _profile_copy(state: Node) -> Dictionary:
	var profile_value: Variant = state.get("player_profile")
	return (profile_value as Dictionary).duplicate(true) if profile_value is Dictionary else {}


static func _call_dict(state: Node, method: String) -> Dictionary:
	if state != null and state.has_method(method):
		var value: Variant = state.call(method)
		return (value as Dictionary).duplicate(true) if value is Dictionary else {}
	return {}


static func _call_array(state: Node, method: String) -> Array:
	if state != null and state.has_method(method):
		var value: Variant = state.call(method)
		return (value as Array).duplicate(true) if value is Array else []
	return []


static func _redact_dict(value: Variant) -> Dictionary:
	if not (value is Dictionary):
		return {}
	var result := {}
	for key_variant in (value as Dictionary).keys():
		var key := str(key_variant)
		var lowered := key.to_lower()
		if lowered.contains("token") or lowered.contains("secret") or lowered.contains("auth") or lowered.contains("api_key") or lowered.contains("access_key"):
			result[key] = "<redacted>"
			continue
		var child: Variant = (value as Dictionary)[key_variant]
		if child is Dictionary:
			result[key] = _redact_dict(child)
		elif child is Array:
			var items: Array = []
			for entry in child:
				items.append(_redact_dict(entry) if entry is Dictionary else entry)
			result[key] = items
		else:
			result[key] = child
	return result
