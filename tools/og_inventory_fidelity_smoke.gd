extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta("codex_disable_persistence", true)
	root.add_child(state)
	await process_frame
	await process_frame

	_test_alias_rewards(state)
	_test_super_box_key_gate(state)
	_test_devil_ticket_spending(state)
	_test_envelope_opening(state)
	_test_heart_and_stamina_potion(state)
	_test_battle_consumables(state)
	_test_stone_model_and_audit(state)

	if _failures.is_empty():
		print("OG_INVENTORY_FIDELITY_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error("FAIL: %s" % failure)
	print("OG_INVENTORY_FIDELITY_SMOKE_FAIL")
	quit(1)


func _test_alias_rewards(state: Node) -> void:
	var profile := _profile(state)
	profile["friend_point"] = 0
	profile["stamina_potion"] = 0
	profile["mix_stone_red"] = 0
	profile["item_skill_block"] = 0
	profile["super_random_keys"] = [0, 0, 0, 0, 0, 0]
	state.set("player_profile", profile)
	state.call("_apply_reward_rows", [
		{"grant_kind": "profile_counter", "profile_key": "friendPoint", "amount": 3, "label": "Friend Point"},
		{"grant_kind": "profile_counter", "profile_key": "staminaPotion", "amount": 2, "label": "Potion"},
		{"grant_kind": "profile_counter", "profile_key": "mixStone.red", "amount": 4, "label": "Mix"},
		{"grant_kind": "profile_counter", "profile_key": "itemSkillBlock", "amount": 1, "label": "Block"},
		{"grant_kind": "profile_counter", "profile_key": "superRandomKey1", "amount": 2, "label": "Key"},
	])
	profile = _profile(state)
	_expect(int(profile.get("friend_point", 0)) == 3, "friendPoint reward aliases to friend_point")
	_expect(int(profile.get("stamina_potion", 0)) == 2, "staminaPotion reward aliases to stamina_potion")
	_expect(int(profile.get("mix_stone_red", 0)) == 4, "mixStone.red reward aliases to mix_stone_red")
	_expect(int(profile.get("synthetic_red", 0)) == 4, "mix stone reward preserves synthetic compatibility alias")
	_expect(int(profile.get("item_skill_block", 0)) == 1, "itemSkillBlock aliases to battle consumable")
	var keys: Array = profile.get("super_random_keys", []) if profile.get("super_random_keys", []) is Array else []
	_expect(keys.size() == 6 and int(keys[0]) == 2, "superRandomKey1 reward increments key slot 1")


func _test_super_box_key_gate(state: Node) -> void:
	var profile := _profile(state)
	profile["super_random_box"] = 2
	profile["super_random_keys"] = [1, 0, 0, 0, 0, 0]
	state.set("player_profile", profile)
	var result: Dictionary = state.open_inventory_boxes("super_random_box", -1)
	_expect(bool(result.get("ok", false)), "Super Random Box opens when a key exists")
	_expect(int(result.get("opened_count", 0)) == 1, "Super Random Box open-all is capped by key count")
	profile = _profile(state)
	_expect(int(profile.get("super_random_box", 0)) == 1, "Super Random Box leaves unopened boxes when keys run out")
	var missing_result: Dictionary = state.open_inventory_boxes("super_random_box", -1)
	_expect(not bool(missing_result.get("ok", true)), "Super Random Box returns explicit failure without keys")


func _test_devil_ticket_spending(state: Node) -> void:
	var profile := _profile(state)
	profile["devil_ticket"] = 1
	profile["devil_ticket_2"] = 2
	profile["devil_ticket_3"] = 3
	profile["devil_free_ticket"] = 1
	profile["attendance_tickets"] = 99
	state.set("player_profile", profile)
	for diff_index in range(4):
		var result: Dictionary = state.enter_devil_castle(diff_index)
		_expect(bool(result.get("ok", false)), "Devil Castle difficulty %d spends its ticket" % diff_index)
	profile = _profile(state)
	_expect(int(profile.get("devil_ticket", -1)) == 0, "Easy Devil spends devil_ticket")
	_expect(int(profile.get("devil_ticket_2", -1)) == 0, "Normal Devil spends devil_ticket_2 x2")
	_expect(int(profile.get("devil_ticket_3", -1)) == 0, "Expert Devil spends devil_ticket_3 x3")
	_expect(int(profile.get("devil_free_ticket", -1)) == 0, "Free Devil spends devil_free_ticket")
	_expect(int(profile.get("attendance_tickets", 0)) == 99, "Devil Castle no longer spends attendance tickets")


func _test_envelope_opening(state: Node) -> void:
	var profile := _profile(state)
	profile["hellgate_envelope"] = 1
	profile["ranking_envelope"] = 1
	state.set("player_profile", profile)
	var hellgate_result: Dictionary = state.open_inventory_envelope("hellgate")
	var ranking_result: Dictionary = state.open_inventory_envelope("ranking")
	_expect(bool(hellgate_result.get("ok", false)), "Hellgate envelope opens from inventory")
	_expect(bool(ranking_result.get("ok", false)), "Ranking envelope opens from inventory")
	profile = _profile(state)
	_expect(int(profile.get("hellgate_envelope", -1)) == 0, "Hellgate envelope is consumed")
	_expect(int(profile.get("ranking_envelope", -1)) == 0, "Ranking envelope is consumed")
	var duplicate: Dictionary = state.open_inventory_envelope("hellgate")
	_expect(not bool(duplicate.get("ok", true)), "Envelope duplicate open returns explicit failure")


func _test_heart_and_stamina_potion(state: Node) -> void:
	var profile := _profile(state)
	var now := int(Time.get_unix_time_from_system())
	profile["heart"] = 1
	profile["stamina_potion"] = 1
	profile["stamina_state"] = {
		"schema_version": 2,
		"quest": {"current": 0, "max": 30, "baseline": 0, "last_update_unix": now},
		"battle": {"current": 4, "max": 5, "baseline": 4, "last_update_unix": now},
		"hell": {"current": 5, "max": 5, "baseline": 5, "last_update_unix": now},
	}
	state.set("player_profile", profile)
	var heart_result: Dictionary = state.charge_gauge_from_heart("battle")
	_expect(bool(heart_result.get("ok", false)), "Heart charges Battle Gauge")
	profile = _profile(state)
	_expect(int(profile.get("heart", -1)) == 0, "Heart is consumed after valid gauge charge")
	var potion_result: Dictionary = state.use_myinfo_consumable("stamina_potion")
	_expect(bool(potion_result.get("ok", false)), "Stamina Potion refills quest EN")
	profile = _profile(state)
	_expect(int(profile.get("stamina_potion", -1)) == 0, "Stamina Potion is consumed after refill")


func _test_battle_consumables(state: Node) -> void:
	var profile := _profile(state)
	profile["item_emergency_portion"] = 1
	profile["item_increase_turn"] = 1
	profile["item_skill_block"] = 1
	state.set("player_profile", profile)
	for key in ["item_emergency_portion", "item_increase_turn", "item_skill_block"]:
		var result: Dictionary = state.try_consume_battle_item(key, {"smoke": true})
		_expect(bool(result.get("ok", false)), "%s can be consumed through battle item API" % key)
	profile = _profile(state)
	_expect(int(profile.get("item_emergency_portion", -1)) == 0, "Emergency Portion decrements")
	_expect(int(profile.get("item_increase_turn", -1)) == 0, "Increase Turn decrements")
	_expect(int(profile.get("item_skill_block", -1)) == 0, "Skill Block decrements")


func _test_stone_model_and_audit(state: Node) -> void:
	var snapshot: Dictionary = state.get_stone_model_snapshot()
	_expect(snapshot.has("spirit_stone"), "StoneModel snapshot exposes spirit_stone")
	_expect(snapshot.has("inventory") and snapshot.has("slots"), "StoneModel snapshot exposes inventory and slots")
	var audit: Dictionary = state.audit_economy_profile_keys()
	_expect(bool(audit.get("ok", false)), "Economy profile_key audit passes")


func _profile(state: Node) -> Dictionary:
	return (state.get("player_profile") as Dictionary).duplicate(true) if state.get("player_profile") is Dictionary else {}


func _expect(condition: bool, message: String) -> void:
	if not condition and not _failures.has(message):
		_failures.append(message)
