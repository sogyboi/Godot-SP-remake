extends SceneTree

const BattleDamageFormulaScript := preload("res://scripts/battle_damage_formula.gd")
const GameStateScript := preload("res://scripts/game_state.gd")

const OUT_DIR := "res://artifacts/difficulty_audit"
const JSON_OUT := "difficulty_audit_report.json"
const MD_OUT := "difficulty_audit_report.md"
const TEST_DISABLE_SAVE_META := "codex_disable_persistence"
const TEST_ONLINE_SOCIAL_MOCK_META := "codex_mock_online_social"
const TRIALS_PER_MODE := 24

const BAND_ORDER := ["fresh_starter", "early_game", "midgame_seeded", "strong_seeded", "late_endgame"]
const WORLD_BOSS_MODES := ["worldboss", "raid", "bossraid"]

const TARGET_SPECS := {
	"hellgate_gate_1": {"anchor": "early_game", "role": "daily foothold", "turns": [4, 7], "damage": [0.08, 0.22], "win": "early 75-95%, midgame near-certain"},
	"hellgate_gate_2": {"anchor": "midgame_seeded", "role": "first real Hellgate check", "turns": [6, 9], "damage": [0.16, 0.32], "win": "early swingy, midgame 80-95%"},
	"hellgate_gate_3": {"anchor": "strong_seeded", "role": "weekly hard gate", "turns": [8, 12], "damage": [0.22, 0.42], "win": "midgame risky, strong 75-90%"},
	"hellgate_gate_4": {"anchor": "late_endgame", "role": "aspirational Hellgate boss", "turns": [10, 15], "damage": [0.28, 0.55], "win": "strong risky, late 80-95%"},
	"guild_war": {"anchor": "midgame_seeded", "role": "weekly progress boss", "turns": [6, 10], "damage": [0.14, 0.30], "win": "midgame clears scout and chips boss; weekly HP should not vanish instantly"},
	"worldboss": {"anchor": "strong_seeded", "role": "shared global threat contribution", "turns": [10, 16], "damage": [0.18, 0.38], "win": "battle should survive, shared HP should require repeated/global effort"},
	"raid": {"anchor": "midgame_seeded", "role": "shared raid with daily attempts", "turns": [8, 13], "damage": [0.18, 0.36], "win": "midgame playable, strong reliable"},
	"bossraid": {"anchor": "midgame_seeded", "role": "friend-helper raid", "turns": [7, 12], "damage": [0.16, 0.34], "win": "midgame accessible when helper is ready"},
}

var _rng := RandomNumberGenerator.new()
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var bands: Dictionary = {}
	var states: Dictionary = {}
	for band_id in BAND_ORDER:
		var state := _create_state(str(band_id))
		states[band_id] = state
		bands[band_id] = _band_snapshot(state, str(band_id))

	var systems := _audit_systems(states)
	var targets := _build_targets(systems, bands, states)
	var report := {
		"version": 1,
		"generated_at": Time.get_datetime_string_from_system(false, true),
		"truth_boundary": "Difficulty values are current remake-authored runtime data unless a row explicitly says fixture. OG server-side raid/Hellgate exact values are not claimed.",
		"bands": bands,
		"systems": systems,
		"targets": targets,
		"diagnosis": _build_diagnosis(systems, targets),
		"data_ownership": _data_ownership_notes(),
		"next_plan": _next_plan(),
	}

	var output_dir := ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(output_dir)
	var json_path := output_dir.path_join(JSON_OUT)
	var md_path := output_dir.path_join(MD_OUT)
	_write_text(json_path, JSON.stringify(report, "\t"))
	_write_text(md_path, _markdown_report(report))

	for state_variant: Variant in states.values():
		var state := state_variant as Node
		if is_instance_valid(state):
			root.remove_child(state)
			state.queue_free()
	await process_frame

	if _failures.is_empty():
		print("DIFFICULTY_AUDIT_REPORT_JSON=%s" % json_path)
		print("DIFFICULTY_AUDIT_REPORT_MD=%s" % md_path)
		print("DIFFICULTY_AUDIT_REPORT_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("DIFFICULTY_AUDIT_REPORT_FAIL")
	quit(1)


func _create_state(band_id: String) -> Node:
	var state := GameStateScript.new()
	state.name = "GameState_%s" % band_id
	state.set_meta(TEST_DISABLE_SAVE_META, true)
	state.set_meta(TEST_ONLINE_SOCIAL_MOCK_META, true)
	root.add_child(state)
	_reset_to_starter_state(state)
	if state.has_method("complete_profile_setup"):
		state.call("complete_profile_setup", "Difficulty %s" % band_id, "res://ref/sprites/qb_t_288.png")
	_apply_band_profile(state, band_id)
	_finalize_parties(state)
	return state


func _reset_to_starter_state(state: Node) -> void:
	if state.has_method("_load_starter_state") and state.has_method("_apply_state_data"):
		var starter: Variant = state.call("_load_starter_state")
		if starter is Dictionary:
			state.call("_apply_state_data", starter)


func _apply_band_profile(state: Node, band_id: String) -> void:
	match band_id:
		"fresh_starter":
			_patch_profile(state, {"level": 1, "gold": 0, "gems": 1, "battle_wine": 2, "hell_wine": 1})
		"early_game":
			_patch_profile(state, {"level": 4, "gold": 12500, "gems": 40, "battle_wine": 2, "hell_wine": 1, "battle_coin": 96})
			_patch_guild(state, {"guild": {"level": 2, "contribution": 60, "exp": 1600, "exp_max": 6000}, "upgrades": {"expedition": 0, "war": 0, "logistics": 0, "guild_monster": 0}})
		"midgame_seeded":
			_patch_profile(state, {"level": 8, "gold": 888888, "gems": 6666, "battle_wine": 14, "hell_wine": 12, "battle_coin": 4200})
			_add_catalog_cards(state, [117, 117, 285, 285, 17, 17, 309, 309, 85, 89, 81, 101])
			_patch_guild(state, {"guild": {"level": 12, "contribution": 1280, "exp": 14600, "exp_max": 20000}, "upgrades": {"expedition": 2, "war": 2, "logistics": 2, "guild_monster": 1}})
		"strong_seeded":
			_patch_profile(state, {"level": 14, "gold": 1800000, "gems": 9000, "battle_wine": 20, "hell_wine": 14, "battle_coin": 9000})
			_add_catalog_cards(state, [640, 716, 678, 680, 636, 650, 704, 117, 285, 17, 309])
			_patch_hellgate(state, {"selected_gate": 2, "selected_chest": 2})
			_patch_guild(state, {"guild": {"level": 13, "contribution": 1500, "exp": 17000, "exp_max": 22000}, "upgrades": {"expedition": 3, "war": 3, "logistics": 2, "guild_monster": 2}})
		"late_endgame":
			_patch_profile(state, {"level": 20, "gold": 9876543, "gems": 22222, "battle_wine": 28, "hell_wine": 18, "battle_coin": 18800})
			_add_catalog_cards(state, [272, 716, 678, 680, 268, 638, 650, 704, 640, 630, 632, 600])
			_patch_hellgate(state, {"selected_gate": 3, "selected_chest": 3})
			_patch_guild(state, {"guild": {"level": 14, "contribution": 1680, "exp": 18200, "exp_max": 22000}, "upgrades": {"expedition": 3, "war": 3, "logistics": 3, "guild_monster": 2}})


func _finalize_parties(state: Node) -> void:
	for method_name in ["auto_fill_party", "auto_fill_battle_party", "auto_fill_hellgate_party", "auto_fill_guild_party", "auto_fill_guild_explorer_party"]:
		if state.has_method(method_name):
			state.call(method_name)
	var profile := _profile_copy(state)
	profile["profile_setup_complete"] = true
	profile["debug_tools_enabled"] = true
	state.set("player_profile", profile)


func _patch_profile(state: Node, patch: Dictionary) -> void:
	var profile := _profile_copy(state)
	for key_variant in patch.keys():
		profile[str(key_variant)] = patch[key_variant]
	state.set("player_profile", profile)


func _patch_hellgate(state: Node, patch: Dictionary) -> void:
	var hellgate_state := _dict_copy(state.get("hellgate_state"))
	for key_variant in patch.keys():
		hellgate_state[str(key_variant)] = patch[key_variant]
	state.set("hellgate_state", hellgate_state)


func _patch_guild(state: Node, patch: Dictionary) -> void:
	var guild_state := _dict_copy(state.get("guild_state"))
	for nested_key in ["guild", "upgrades", "war"]:
		var patch_row := _dict_copy(patch.get(nested_key, {}))
		if not patch_row.is_empty():
			var row := _dict_copy(guild_state.get(nested_key, {}))
			for key_variant in patch_row.keys():
				row[str(key_variant)] = patch_row[key_variant]
			guild_state[nested_key] = row
	state.set("guild_state", guild_state)


func _add_catalog_cards(state: Node, catalog_ids: Array) -> void:
	if not state.has_method("add_owned_card_from_catalog_id"):
		return
	for catalog_id_variant in catalog_ids:
		state.call("add_owned_card_from_catalog_id", int(catalog_id_variant))


func _band_snapshot(state: Node, band_id: String) -> Dictionary:
	var active_payload: Dictionary = state.call("get_active_party_battle_payload") if state.has_method("get_active_party_battle_payload") else {}
	var hellgate_snapshot: Dictionary = state.call("get_hellgate_state") if state.has_method("get_hellgate_state") else {}
	var guild_snapshot: Dictionary = state.call("get_guild_state") if state.has_method("get_guild_state") else {}
	var owned: Array = state.get("owned_cards") if state.get("owned_cards") is Array else []
	return {
		"id": band_id,
		"label": _band_label(band_id),
		"level": _safe_int(_profile_copy(state).get("level", 1), 1),
		"active_party_power": _party_power(state, active_payload),
		"active_party_hp": _safe_int(active_payload.get("max_health", 0), 0),
		"hellgate_force": _safe_int(hellgate_snapshot.get("force", 0), 0),
		"guild_force": _safe_int(_dict_copy(guild_snapshot.get("guild", {})).get("party_force", 0), 0),
		"owned_cards": owned.size(),
		"duplicate_catalog_cards": _duplicate_catalog_card_count(owned),
		"evolve_ready_sources": _safe_array(state.call("get_evolve_source_cards") if state.has_method("get_evolve_source_cards") else []).size(),
		"notes": _band_notes(band_id),
	}


func _audit_systems(states: Dictionary) -> Dictionary:
	var systems := {}
	for band_id in BAND_ORDER:
		var state := states[band_id] as Node
		_audit_hellgate_for_band(systems, state, str(band_id))
		_audit_guild_for_band(systems, state, str(band_id))
		_audit_worldboss_for_band(systems, state, str(band_id))
	return systems


func _audit_hellgate_for_band(systems: Dictionary, state: Node, band_id: String) -> void:
	var snapshot: Dictionary = state.call("get_hellgate_state") if state.has_method("get_hellgate_state") else {}
	var gates: Array = _safe_array(snapshot.get("gates", []))
	for gate_index in range(gates.size()):
		if state.has_method("set_hellgate_selected_gate"):
			state.call("set_hellgate_selected_gate", gate_index)
		var config: Dictionary = state.call("build_hellgate_battle_config") if state.has_method("build_hellgate_battle_config") else {}
		var gate := _dict_copy(gates[gate_index])
		var system_id := "hellgate_gate_%d" % (gate_index + 1)
		_ensure_system(systems, system_id, {
			"title": "Hellgate Gate %d" % (gate_index + 1),
			"system": "hellgate",
			"source": "remake_authored",
			"reset": "daily local timer; weekly chest counter",
			"entry": _dict_copy(config.get("entry_cost", {})),
			"attempts_per_reset": 5,
			"current_recommended_force": _safe_int(gate.get("recommended_force", 0), 0),
			"difficulty_label": str(gate.get("difficulty_label", "")),
			"reward": config.get("rewards", {}),
		})
		_add_band_result(systems[system_id], band_id, config, _safe_int(gate.get("recommended_force", 0), 0))


func _audit_guild_for_band(systems: Dictionary, state: Node, band_id: String) -> void:
	var snapshot: Dictionary = state.call("get_guild_state") if state.has_method("get_guild_state") else {}
	var war := _dict_copy(snapshot.get("war", snapshot.get("war_snapshot", {})))
	var config: Dictionary = state.call("build_guild_battle_config") if state.has_method("build_guild_battle_config") else {}
	_ensure_system(systems, "guild_war", {
		"title": "Guild War",
		"system": "guild",
		"source": "remake_authored",
		"reset": "weekly local reset",
		"entry": {"resource_id": "guild_stone", "amount": 1},
		"attempts_per_reset": _safe_int(_dict_copy(war.get("stone_state", {})).get("effective_max", 0), 0),
		"current_recommended_force": _safe_int(war.get("recommended_force", 0), 0),
		"difficulty_label": "weekly boss / %s" % str(war.get("tier_label", "SCOUT")),
		"reward": war.get("reward_preview", war.get("reward_rows", [])),
		"boss_state": war.get("boss_state", {}),
	})
	_add_band_result(systems["guild_war"], band_id, config, _safe_int(war.get("recommended_force", 0), 0))


func _audit_worldboss_for_band(systems: Dictionary, state: Node, band_id: String) -> void:
	if state.has_method("set_bossraid_selected_friend"):
		state.call("set_bossraid_selected_friend", "FR-1003")
	var snapshot: Dictionary = state.call("get_worldboss_raid_snapshot") if state.has_method("get_worldboss_raid_snapshot") else {}
	var rows: Array = _safe_array(snapshot.get("modes", []))
	for mode_id in WORLD_BOSS_MODES:
		var row := _mode_row(rows, str(mode_id))
		var config: Dictionary = state.call("build_worldboss_raid_battle_config", str(mode_id), "audit_%s_%s" % [band_id, str(mode_id)], "FR-1003" if str(mode_id) == "bossraid" else "") if state.has_method("build_worldboss_raid_battle_config") else {}
		_ensure_system(systems, str(mode_id), {
			"title": str(row.get("title", str(mode_id).to_upper())),
			"system": "worldboss_raid",
			"source": str(row.get("server_truth", "fixture")),
			"reset": str(_dict_copy(row.get("reset", {})).get("cadence", "")),
			"entry": {"resource_id": "hell", "amount": _safe_int(row.get("stamina_cost", 0), 0)} if str(mode_id) != "bossraid" else {"resource_id": "bossraid_attempt", "amount": 1},
			"attempts_per_reset": _safe_int(row.get("attempts_per_reset", row.get("max_attempts", 0)), 0),
			"current_recommended_force": _safe_int(row.get("recommended_force", 0), 0),
			"difficulty_label": str(row.get("boss_grade", "")),
			"reward": row.get("reward_previews", []),
			"shared_hp": {"current": _safe_int(row.get("hp", 0), 0), "max": _safe_int(row.get("max_hp", 0), 0)},
			"time_limit_seconds": _safe_int(_dict_copy(config.get("worldboss_raid", {})).get("time_limit_seconds", 0), 0),
			"truth_boundary": str(row.get("truth_boundary", "")),
		})
		_add_band_result(systems[str(mode_id)], band_id, config, _safe_int(row.get("recommended_force", 0), 0))


func _ensure_system(systems: Dictionary, system_id: String, base: Dictionary) -> void:
	if systems.has(system_id):
		return
	var row := base.duplicate(true)
	row["id"] = system_id
	row["band_results"] = {}
	systems[system_id] = row


func _add_band_result(system: Dictionary, band_id: String, config: Dictionary, recommended_force: int) -> void:
	var party_payload := _dict_copy(config.get("party_payload", {}))
	var simulation := _simulate_config(config, TRIALS_PER_MODE, "%s:%s" % [str(system.get("id", "")), band_id])
	var enemy_hp := _stage_enemy_hp(config)
	var enemy_damage := _stage_enemy_damage(config)
	var party_power := _payload_power(party_payload)
	var party_hp := _safe_int(party_payload.get("max_health", 0), 0)
	var result := {
		"party_power": party_power,
		"party_hp": party_hp,
		"recommended_force_ratio": _ratio(party_power, recommended_force) if recommended_force > 0 else 0.0,
		"enemy_hp_total": enemy_hp,
		"enemy_max_wave_damage": enemy_damage,
		"enemy_hp_to_party_power": _ratio(enemy_hp, party_power),
		"wave_damage_to_party_hp": _ratio(enemy_damage, party_hp),
		"sim": simulation,
		"fit": _fit_label(simulation),
	}
	(system["band_results"] as Dictionary)[band_id] = result


func _simulate_config(config: Dictionary, trials: int, seed_key: String) -> Dictionary:
	if config.is_empty():
		return {"trials": 0, "win_rate": 0.0, "avg_turns": 0.0, "avg_damage_ratio": 0.0, "avg_damage_done": 0.0}
	var wins := 0
	var total_turns := 0
	var total_damage_ratio := 0.0
	var total_damage_done := 0
	var total_ending_hp := 0
	for trial in range(trials):
		_rng.seed = hash("%s:%d" % [seed_key, trial])
		var result := _simulate_once(config)
		if _safe_bool(result.get("won", false)):
			wins += 1
		total_turns += _safe_int(result.get("turns", 0), 0)
		total_damage_ratio += float(result.get("damage_ratio", 0.0))
		total_damage_done += _safe_int(result.get("damage_done", 0), 0)
		total_ending_hp += _safe_int(result.get("ending_health", 0), 0)
	return {
		"trials": trials,
		"wins": wins,
		"win_rate": float(wins) / float(maxi(trials, 1)),
		"avg_turns": float(total_turns) / float(maxi(trials, 1)),
		"avg_damage_ratio": total_damage_ratio / float(maxi(trials, 1)),
		"avg_damage_done": float(total_damage_done) / float(maxi(trials, 1)),
		"avg_ending_hp": float(total_ending_hp) / float(maxi(trials, 1)),
	}


func _simulate_once(config: Dictionary) -> Dictionary:
	var party_payload := _dict_copy(config.get("party_payload", {}))
	var party_health := maxi(_safe_int(party_payload.get("max_health", 0), 0), 1)
	var current_health := party_health
	var active_attacks := _active_attack_values(_dict_copy(party_payload.get("attacks", {})))
	var remaining_hp := _stage_enemy_hp(config)
	var enemy_damage_total := _stage_enemy_damage(config)
	var turns := 0
	var combo_count := 0
	var damage_done := 0
	var damage_taken := 0
	while remaining_hp > 0 and current_health > 0 and turns < 60:
		turns += 1
		combo_count = maxi(combo_count - 1, 0)
		var match_size := _roll_match_size()
		var attack := _pick_attack_value(active_attacks)
		var player_damage := BattleDamageFormulaScript.calculate_party_match_damage(attack, match_size, combo_count)
		remaining_hp -= player_damage
		damage_done += player_damage
		combo_count += 1
		if remaining_hp <= 0:
			break
		var incoming := _roll_enemy_damage(enemy_damage_total, turns)
		current_health -= incoming
		damage_taken += incoming
	return {
		"won": remaining_hp <= 0 and current_health > 0,
		"turns": turns,
		"damage_done": damage_done,
		"damage_taken": damage_taken,
		"ending_health": maxi(current_health, 0),
		"damage_ratio": _ratio(damage_taken, party_health),
	}


func _build_targets(systems: Dictionary, bands: Dictionary, states: Dictionary) -> Dictionary:
	var targets := {}
	for system_id in systems.keys():
		var spec := _dict_copy(TARGET_SPECS.get(str(system_id), {}))
		if spec.is_empty():
			continue
		var anchor := str(spec.get("anchor", "midgame_seeded"))
		var state := states.get(anchor, null) as Node
		var payload: Dictionary = state.call("get_active_party_battle_payload") if state != null and state.has_method("get_active_party_battle_payload") else {}
		if str(system_id).begins_with("hellgate") and state != null:
			var gate_index := clampi(str(system_id).get_slice("_", 2).to_int() - 1, 0, 3)
			if state.has_method("set_hellgate_selected_gate"):
				state.call("set_hellgate_selected_gate", gate_index)
			var config: Dictionary = state.call("build_hellgate_battle_config") if state.has_method("build_hellgate_battle_config") else {}
			payload = _dict_copy(config.get("party_payload", payload))
		elif str(system_id) == "guild_war" and state != null:
			var config: Dictionary = state.call("build_guild_battle_config") if state.has_method("build_guild_battle_config") else {}
			payload = _dict_copy(config.get("party_payload", payload))
		elif WORLD_BOSS_MODES.has(str(system_id)) and state != null:
			var config: Dictionary = state.call("build_worldboss_raid_battle_config", str(system_id), "target_%s" % str(system_id), "FR-1003" if str(system_id) == "bossraid" else "") if state.has_method("build_worldboss_raid_battle_config") else {}
			payload = _dict_copy(config.get("party_payload", payload))
		var target_turns: Array = _safe_array(spec.get("turns", [6, 10]))
		var target_damage: Array = _safe_array(spec.get("damage", [0.15, 0.35]))
		var turn_damage := _estimate_turn_damage(payload)
		var hp_low := int(round(turn_damage * float(target_turns[0])))
		var hp_high := int(round(turn_damage * float(target_turns[1])))
		var damage_low := _target_wave_damage(payload, target_turns, target_damage, 0)
		var damage_high := _target_wave_damage(payload, target_turns, target_damage, 1)
		var current := _dict_copy(systems[system_id])
		var current_mid := _dict_copy(_dict_copy(current.get("band_results", {})).get(anchor, {}))
		targets[system_id] = {
			"role": str(spec.get("role", "")),
			"anchor_band": anchor,
			"target_win_expectation": str(spec.get("win", "")),
			"target_turn_range": target_turns,
			"target_damage_ratio_range": target_damage,
			"target_enemy_hp_total_range": [hp_low, hp_high],
			"target_enemy_wave_damage_range": [damage_low, damage_high],
			"current_enemy_hp_total": _safe_int(current_mid.get("enemy_hp_total", 0), 0),
			"current_enemy_max_wave_damage": _safe_int(current_mid.get("enemy_max_wave_damage", 0), 0),
			"current_fit_at_anchor": str(current_mid.get("fit", "")),
			"current_vs_target": _range_compare(_safe_int(current_mid.get("enemy_hp_total", 0), 0), hp_low, hp_high),
		}
	return targets


func _build_diagnosis(systems: Dictionary, targets: Dictionary) -> Array:
	var rows: Array = []
	for system_id in systems.keys():
		var system := _dict_copy(systems[system_id])
		var band_results := _dict_copy(system.get("band_results", {}))
		var mid := _dict_copy(band_results.get("midgame_seeded", {}))
		var strong := _dict_copy(band_results.get("strong_seeded", {}))
		var late := _dict_copy(band_results.get("late_endgame", {}))
		var target := _dict_copy(targets.get(system_id, {}))
		var notes: Array = []
		if _sim_win_rate(mid) >= 0.95 and float(_dict_copy(mid.get("sim", {})).get("avg_damage_ratio", 0.0)) < 0.08:
			notes.append("midgame trivial")
		if _sim_win_rate(strong) >= 0.95 and float(_dict_copy(strong.get("sim", {})).get("avg_damage_ratio", 0.0)) < 0.05:
			notes.append("strong profile trivial")
		if _sim_win_rate(late) < 0.75:
			notes.append("late profile still unreliable")
		if str(target.get("current_vs_target", "")) == "below":
			notes.append("HP below target model")
		elif str(target.get("current_vs_target", "")) == "above":
			notes.append("HP above target model")
		if notes.is_empty():
			notes.append("near target or needs manual review")
		rows.append({
			"system_id": system_id,
			"title": str(system.get("title", system_id)),
			"notes": notes,
			"mid_fit": str(mid.get("fit", "")),
			"strong_fit": str(strong.get("fit", "")),
			"late_fit": str(late.get("fit", "")),
		})
	return rows


func _data_ownership_notes() -> Array:
	return [
		{"area": "Hellgate HP/damage/rewards", "recommendation": "move base gate rows out of scripts/game_state.gd into a small data catalog once target numbers are chosen"},
		{"area": "Hellgate timers/recommended force/challenge score", "recommendation": "keep derived in GameState snapshot helpers so save schema stays untouched"},
		{"area": "WorldBoss/Raid/BossRaid HP/damage/reset/attempts/rewards", "recommendation": "keep in data/world_boss_raid_catalog.json; fixture truth boundary must remain until backed by captured OG data"},
		{"area": "Guild War boss HP, stones, weekly reward", "recommendation": "data-drive base HP/rewards later, but keep weekly reset and boss remaining HP derived from player/guild state"},
	]


func _next_plan() -> Array:
	return [
		"Pick target band for each mode and adjust HP/damage only after reviewing this report.",
		"Convert Hellgate base gate rows to data before broad tuning so future balance is not buried in script constants.",
		"Use autoplay 2x three-map report to decide whether midgame band should be lower or higher than the current capture profile.",
		"After tuning, rerun this report plus special-mode smokes and compare current_vs_target.",
	]


func _markdown_report(report: Dictionary) -> String:
	var lines: Array[String] = []
	lines.append("# Difficulty Audit: Hellgate, Guild War, WorldBoss/Raid")
	lines.append("")
	lines.append("Generated: %s" % str(report.get("generated_at", "")))
	lines.append("")
	lines.append("Truth boundary: %s" % str(report.get("truth_boundary", "")))
	lines.append("")
	lines.append("## Progression Bands")
	lines.append("| Band | Level | Party Power | Hellgate Force | Guild Force | Owned | Dupes | Evolve Sources |")
	lines.append("|---|---:|---:|---:|---:|---:|---:|---:|")
	var bands := _dict_copy(report.get("bands", {}))
	for band_id in BAND_ORDER:
		var band := _dict_copy(bands.get(band_id, {}))
		lines.append("| %s | %d | %s | %s | %s | %d | %d | %d |" % [
			str(band.get("label", band_id)),
			_safe_int(band.get("level", 0), 0),
			_format_number(_safe_int(band.get("active_party_power", 0), 0)),
			_format_number(_safe_int(band.get("hellgate_force", 0), 0)),
			_format_number(_safe_int(band.get("guild_force", 0), 0)),
			_safe_int(band.get("owned_cards", 0), 0),
			_safe_int(band.get("duplicate_catalog_cards", 0), 0),
			_safe_int(band.get("evolve_ready_sources", 0), 0),
		])
	lines.append("")
	lines.append("## Current Fit By Mode")
	lines.append("| Mode | Source | Entry | Attempts | Anchor Target | Current HP | Target HP | Current Fit | Diagnosis |")
	lines.append("|---|---|---|---:|---|---:|---:|---|---|")
	var systems := _dict_copy(report.get("systems", {}))
	var targets := _dict_copy(report.get("targets", {}))
	var diagnosis := _diagnosis_lookup(_safe_array(report.get("diagnosis", [])))
	for system_id in systems.keys():
		var system := _dict_copy(systems[system_id])
		var target := _dict_copy(targets.get(system_id, {}))
		var entry := _dict_copy(system.get("entry", {}))
		var target_hp: Array = _safe_array(target.get("target_enemy_hp_total_range", []))
		var target_text := "%s-%s" % [_format_number(_safe_int(target_hp[0] if target_hp.size() > 0 else 0, 0)), _format_number(_safe_int(target_hp[1] if target_hp.size() > 1 else 0, 0))]
		lines.append("| %s | %s | %s x%d | %d | %s | %s | %s | %s | %s |" % [
			str(system.get("title", system_id)),
			str(system.get("source", "")),
			str(entry.get("resource_id", "")),
			_safe_int(entry.get("amount", 0), 0),
			_safe_int(system.get("attempts_per_reset", 0), 0),
			str(target.get("role", "")),
			_format_number(_safe_int(target.get("current_enemy_hp_total", 0), 0)),
			target_text,
			str(target.get("current_fit_at_anchor", "")),
			"; ".join(_safe_string_array(diagnosis.get(system_id, []))),
		])
	lines.append("")
	lines.append("## Band Simulation Details")
	for system_id in systems.keys():
		var system := _dict_copy(systems[system_id])
		lines.append("### %s" % str(system.get("title", system_id)))
		lines.append("| Band | Fit | Win % | Avg Turns | Avg Damage Taken | Enemy HP | Wave Damage |")
		lines.append("|---|---|---:|---:|---:|---:|---:|")
		var band_results := _dict_copy(system.get("band_results", {}))
		for band_id in BAND_ORDER:
			var row := _dict_copy(band_results.get(band_id, {}))
			var sim := _dict_copy(row.get("sim", {}))
			lines.append("| %s | %s | %.0f%% | %.1f | %.0f%% | %s | %s |" % [
				str(_dict_copy(bands.get(band_id, {})).get("label", band_id)),
				str(row.get("fit", "")),
				float(sim.get("win_rate", 0.0)) * 100.0,
				float(sim.get("avg_turns", 0.0)),
				float(sim.get("avg_damage_ratio", 0.0)) * 100.0,
				_format_number(_safe_int(row.get("enemy_hp_total", 0), 0)),
				_format_number(_safe_int(row.get("enemy_max_wave_damage", 0), 0)),
			])
		lines.append("")
	lines.append("## Data Ownership")
	for note_variant in _safe_array(report.get("data_ownership", [])):
		var note := _dict_copy(note_variant)
		lines.append("- %s: %s" % [str(note.get("area", "")), str(note.get("recommendation", ""))])
	lines.append("")
	lines.append("## Next Plan")
	for item_variant in _safe_array(report.get("next_plan", [])):
		lines.append("- %s" % str(item_variant))
	lines.append("")
	return "\n".join(lines)


func _target_wave_damage(payload: Dictionary, turns: Array, ratios: Array, index: int) -> int:
	var party_hp := maxi(_safe_int(payload.get("max_health", 0), 0), 1)
	var avg_turns := (float(turns[0]) + float(turns[1])) * 0.5 if turns.size() >= 2 else 8.0
	var expected_hits := maxf(avg_turns / 3.0, 1.0)
	var ratio := float(ratios[index]) if ratios.size() > index else 0.25
	return maxi(int(round((float(party_hp) * ratio) / (0.26 * expected_hits))), 1)


func _estimate_turn_damage(payload: Dictionary) -> float:
	var attacks := _active_attack_values(_dict_copy(payload.get("attacks", {})))
	var total := 0
	for value in attacks:
		total += int(value)
	var avg_attack := float(total) / float(maxi(attacks.size(), 1))
	var damage_3 := BattleDamageFormulaScript.calculate_party_match_damage(int(round(avg_attack)), 3, 0)
	var damage_4 := BattleDamageFormulaScript.calculate_party_match_damage(int(round(avg_attack)), 4, 0)
	var damage_5 := BattleDamageFormulaScript.calculate_party_match_damage(int(round(avg_attack)), 5, 0)
	var damage_6 := BattleDamageFormulaScript.calculate_party_match_damage(int(round(avg_attack)), 6, 0)
	return float(damage_3) * 0.72 + float(damage_4) * 0.20 + float(damage_5) * 0.065 + float(damage_6) * 0.015


func _fit_label(sim: Dictionary) -> String:
	var win_rate := float(sim.get("win_rate", 0.0))
	var damage_ratio := float(sim.get("avg_damage_ratio", 0.0))
	if win_rate >= 0.98 and damage_ratio < 0.05:
		return "trivial"
	if win_rate >= 0.85 and damage_ratio < 0.22:
		return "easy"
	if win_rate >= 0.70 and damage_ratio <= 0.42:
		return "fair"
	if win_rate >= 0.35:
		return "swingy"
	if win_rate > 0.0:
		return "punishing"
	return "blocked"


func _range_compare(value: int, low: int, high: int) -> String:
	if value < low:
		return "below"
	if value > high:
		return "above"
	return "inside"


func _sim_win_rate(row: Dictionary) -> float:
	return float(_dict_copy(row.get("sim", {})).get("win_rate", 0.0))


func _active_attack_values(attacks: Dictionary) -> Array:
	var values: Array = []
	for color in ["red", "blue", "green", "yellow"]:
		var value := maxi(_safe_int(attacks.get(color, 0), 0), 0)
		if value > 0:
			values.append(value)
	if values.is_empty():
		values.append(8)
	return values


func _pick_attack_value(values: Array) -> int:
	var total := 0
	for value_variant in values:
		total += maxi(_safe_int(value_variant, 0), 0)
	if total <= 0:
		return 8
	var roll := _rng.randi_range(1, total)
	var cursor := 0
	for value_variant in values:
		cursor += maxi(_safe_int(value_variant, 0), 0)
		if roll <= cursor:
			return _safe_int(value_variant, 8)
	return _safe_int(values[values.size() - 1], 8)


func _roll_match_size() -> int:
	var roll := _rng.randf()
	if roll < 0.72:
		return 3
	if roll < 0.92:
		return 4
	if roll < 0.985:
		return 5
	return 6


func _roll_enemy_damage(enemy_damage_total: int, turn_number: int) -> int:
	if enemy_damage_total <= 0:
		return 0
	if turn_number % 3 != 0 and _rng.randf() > 0.24:
		return 0
	var variance := _rng.randf_range(0.18, 0.34)
	return maxi(int(round(float(enemy_damage_total) * variance)), 1)


func _stage_enemy_hp(config: Dictionary) -> int:
	var total := 0
	for wave_variant in _safe_array(config.get("stages", [])):
		for enemy_variant in _safe_array(wave_variant):
			total += maxi(_safe_int(_dict_copy(enemy_variant).get("max_health", 0), 0), 0)
	return total


func _stage_enemy_damage(config: Dictionary) -> int:
	var max_wave_damage := 0
	for wave_variant in _safe_array(config.get("stages", [])):
		var wave_damage := 0
		for enemy_variant in _safe_array(wave_variant):
			wave_damage += maxi(_safe_int(_dict_copy(enemy_variant).get("damage", 0), 0), 0)
		max_wave_damage = maxi(max_wave_damage, wave_damage)
	return max_wave_damage


func _mode_row(rows: Array, mode_id: String) -> Dictionary:
	for row_variant in rows:
		var row := _dict_copy(row_variant)
		if str(row.get("mode", "")) == mode_id:
			return row
	return {}


func _duplicate_catalog_card_count(owned: Array) -> int:
	var counts := {}
	for card_variant in owned:
		var card := _dict_copy(card_variant)
		var catalog_id := _safe_int(card.get("catalog_id", card.get("asset_id", card.get("id", 0))), 0)
		if catalog_id <= 0:
			continue
		counts[catalog_id] = _safe_int(counts.get(catalog_id, 0), 0) + 1
	var duplicates := 0
	for count_variant in counts.values():
		duplicates += maxi(_safe_int(count_variant, 0) - 1, 0)
	return duplicates


func _profile_copy(state: Node) -> Dictionary:
	return _dict_copy(state.get("player_profile"))


func _party_power(state: Node, payload: Dictionary) -> int:
	if state != null and state.has_method("_party_power_from_battle_payload"):
		return _safe_int(state.call("_party_power_from_battle_payload", payload), 0)
	return _payload_power(payload)


func _payload_power(payload: Dictionary) -> int:
	var attacks := _dict_copy(payload.get("attacks", {}))
	return maxi(_safe_int(payload.get("max_health", 0), 0), 0) \
		+ maxi(_safe_int(attacks.get("red", 0), 0), 0) \
		+ maxi(_safe_int(attacks.get("blue", 0), 0), 0) \
		+ maxi(_safe_int(attacks.get("green", 0), 0), 0) \
		+ maxi(_safe_int(attacks.get("yellow", 0), 0), 0)


func _ratio(numerator: int, denominator: int) -> float:
	if denominator <= 0:
		return 0.0
	return float(numerator) / float(denominator)


func _safe_int(value: Variant, fallback: int = 0) -> int:
	match typeof(value):
		TYPE_INT:
			return int(value)
		TYPE_FLOAT:
			return int(round(value))
		TYPE_STRING:
			var text := str(value).strip_edges()
			return text.to_int() if text.is_valid_int() else fallback
		TYPE_BOOL:
			return 1 if bool(value) else 0
		_:
			return fallback


func _safe_bool(value: Variant) -> bool:
	if value is bool:
		return value
	if value is int or value is float:
		return float(value) != 0.0
	var normalized := str(value).strip_edges().to_lower()
	return normalized in ["true", "1", "yes", "on"]


func _dict_copy(value: Variant) -> Dictionary:
	return value.duplicate(true) if value is Dictionary else {}


func _safe_array(value: Variant) -> Array:
	return value.duplicate(true) if value is Array else []


func _safe_string_array(value: Variant) -> Array[String]:
	var out: Array[String] = []
	if value is Array:
		for item in value:
			out.append(str(item))
	return out


func _diagnosis_lookup(rows: Array) -> Dictionary:
	var lookup := {}
	for row_variant in rows:
		var row := _dict_copy(row_variant)
		lookup[str(row.get("system_id", ""))] = _safe_array(row.get("notes", []))
	return lookup


func _band_label(band_id: String) -> String:
	match band_id:
		"fresh_starter":
			return "Fresh Starter"
		"early_game":
			return "Early Game"
		"midgame_seeded":
			return "Midgame Seeded"
		"strong_seeded":
			return "Strong Seeded"
		"late_endgame":
			return "Late/Endgame"
	return band_id


func _band_notes(band_id: String) -> String:
	match band_id:
		"fresh_starter":
			return "Starter seed roster before account progression."
		"early_game":
			return "Low-resource account, same starter roster, a few clears implied."
		"midgame_seeded":
			return "Capture-style stocked midgame with duplicates and a few better cards."
		"strong_seeded":
			return "High quality four-color party using strong catalog cards."
		"late_endgame":
			return "Top-heavy late fixture with high-end cards and guild upgrades."
	return ""


func _format_number(value: int) -> String:
	var digits := str(value)
	var out := ""
	var counter := 0
	for i in range(digits.length() - 1, -1, -1):
		out = digits.substr(i, 1) + out
		counter += 1
		if counter % 3 == 0 and i > 0:
			out = "," + out
	return out


func _write_text(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_failures.append("Could not write %s" % path)
		return
	file.store_string(text)
