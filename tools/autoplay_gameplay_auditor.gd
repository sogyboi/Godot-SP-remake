extends SceneTree

const BattleDamageFormulaScript := preload("res://scripts/battle_damage_formula.gd")
const GameStateScript := preload("res://scripts/game_state.gd")
const QuestCampaignCatalogScript := preload("res://scripts/quest_campaign_catalog.gd")

const SAVE_PATH := "user://player_state.json"
const SAVE_BACKUP_PATH := "user://player_state.backup.json"
const DEFAULT_BATTLE_COUNT := 20
const DEFAULT_SEED := 240524
const MAX_SPEED := 50.0
const DEFAULT_MAINTENANCE_INTERVAL := 4
const DEFAULT_SIMULATED_DAYS := 1
const DEFAULT_FULL_ROUTE_MAP_COUNT := 3
const DEFAULT_MAX_GEM_SPEND := 300
const DEFAULT_MAX_GOLD_SPEND := 50000
const DEFAULT_RETRY_LIMIT := 2
const DEFAULT_FARM_BATTLES := 2
const DEFAULT_WALL_FAILURE_LIMIT := 5
const EQUIPMENT_BLOAT_LIMIT := 80
const EQUIPMENT_SELL_TARGET := 60
const MIN_ENCHANT_READY_BATTLES := 12
const LOW_WIN_RATE_WARNING := 0.65
const HIGH_WIN_RATE_WARNING := 0.98
const DAMAGE_WARNING_RATIO := 0.34
const STAGE_ROUTE := [
	{"land": "land1", "location": 1, "dungeon": 0, "stage": 1},
	{"land": "land1", "location": 1, "dungeon": 0, "stage": 2},
	{"land": "land1", "location": 1, "dungeon": 0, "stage": 3},
	{"land": "land1", "location": 1, "dungeon": 0, "stage": 4},
	{"land": "land1", "location": 1, "dungeon": 0, "stage": 5},
	{"land": "land1", "location": 1, "dungeon": 0, "stage": 6},
]

var _save_bytes := PackedByteArray()
var _backup_bytes := PackedByteArray()
var _had_save := false
var _had_backup := false
var _failures: Array[String] = []
var _warnings: Array[String] = []
var _rng := RandomNumberGenerator.new()
var _battle_target := DEFAULT_BATTLE_COUNT
var _battle_target_explicit := false
var _seed := DEFAULT_SEED
var _speed := 1.0
var _natural_stamina := true
var _advanced_enabled := true
var _full_three_map_route := false
var _full_game_route := false
var _full_route_map_count := DEFAULT_FULL_ROUTE_MAP_COUNT
var _summon_strategy := "balanced"
var _progression_enabled := false
var _retry_limit := DEFAULT_RETRY_LIMIT
var _farm_battles := DEFAULT_FARM_BATTLES
var _wall_failure_limit := DEFAULT_WALL_FAILURE_LIMIT
var _sell_unused_equipment := true
var _simulated_days := DEFAULT_SIMULATED_DAYS
var _day_battle_limit := 0
var _starting_gems := -1
var _paid_summons_enabled := true
var _max_gem_spend := DEFAULT_MAX_GEM_SPEND
var _max_gold_spend := DEFAULT_MAX_GOLD_SPEND
var _maintenance_enabled := true
var _maintenance_interval := DEFAULT_MAINTENANCE_INTERVAL
var _maintenance_stats := {}
var _maintenance_events: Array = []
var _advanced_stats := {}
var _daily_events: Array = []
var _current_day_event: Dictionary = {}
var _progression_events: Array = []
var _wall_stages: Array = []
var _failure_cause_counts := {}
var _ability_stats := {}
var _route: Array = []
var _report: Dictionary = {}


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_parse_args()
	Engine.time_scale = _speed
	_rng.seed = _seed
	_reset_maintenance_stats()
	_reset_advanced_stats()
	_reset_ability_stats()
	_route = _build_campaign_route()
	if (_full_three_map_route or _full_game_route) and not _battle_target_explicit:
		_battle_target = _route.size() * (1 + (_retry_limit if _progression_enabled else 0))
	_capture_save_files()
	_delete_save_files()

	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta("codex_disable_persistence", true)
	root.add_child(state)
	await process_frame
	await process_frame
	_prepare_fresh_profile(state)

	_report = {
		"version": 1,
		"seed": _seed,
		"speed": _speed,
		"target_battles": _battle_target,
		"natural_stamina": _natural_stamina,
		"advanced_enabled": _advanced_enabled,
		"summon_strategy": _summon_strategy,
		"progression_enabled": _progression_enabled,
		"retry_limit": _retry_limit,
		"farm_battles": _farm_battles,
		"wall_failure_limit": _wall_failure_limit,
		"sell_unused_equipment": _sell_unused_equipment,
		"simulated_days": _simulated_days,
		"day_battle_limit": _day_battle_limit,
		"full_three_map_route": _full_three_map_route,
		"full_game_route": _full_game_route,
		"full_route_map_count": _full_route_map_count,
		"paid_summons_enabled": _paid_summons_enabled,
		"max_gem_spend": _max_gem_spend,
		"max_gold_spend": _max_gold_spend,
		"starting_gems": _starting_gems,
		"maintenance_enabled": _maintenance_enabled,
		"maintenance_interval": _maintenance_interval,
		"route": _route.duplicate(true),
		"battles": [],
		"daily_events": [],
		"progression_events": [],
		"wall_stages": [],
		"summary": {},
		"warnings": _warnings,
		"failures": _failures,
	}

	_run_campaign_route(state)
	_check_enchant_and_evolve(state)
	_check_card_ability_surface(state)
	_finalize_report(state)

	root.remove_child(state)
	state.queue_free()
	_restore_save_files()
	Engine.time_scale = 1.0

	print("AUTOPLAY_GAMEPLAY_AUDITOR_REPORT")
	print(JSON.stringify(_report, "\t"))
	if _failures.is_empty():
		print("AUTOPLAY_GAMEPLAY_AUDITOR_OK")
		quit(0)
		return

	for failure in _failures:
		push_error(failure)
	print("AUTOPLAY_GAMEPLAY_AUDITOR_FAIL")
	quit(1)


func _parse_args() -> void:
	for raw_arg in OS.get_cmdline_user_args():
		var arg := str(raw_arg)
		if arg.begins_with("--battles="):
			_battle_target = clampi(int(arg.get_slice("=", 1)), 1, 5000)
			_battle_target_explicit = true
		elif arg.begins_with("--seed="):
			_seed = int(arg.get_slice("=", 1))
		elif arg.begins_with("--speed="):
			_speed = clampf(float(arg.get_slice("=", 1)), 0.25, MAX_SPEED)
		elif arg.begins_with("--maintenance-interval="):
			_maintenance_interval = clampi(int(arg.get_slice("=", 1)), 1, 50)
		elif arg.begins_with("--days="):
			_simulated_days = clampi(int(arg.get_slice("=", 1)), 1, 30)
		elif arg.begins_with("--day-battles="):
			_day_battle_limit = clampi(int(arg.get_slice("=", 1)), 0, 500)
		elif arg.begins_with("--maps="):
			_full_route_map_count = clampi(int(arg.get_slice("=", 1)), 1, 13)
		elif arg.begins_with("--strategy="):
			_summon_strategy = _normalize_summon_strategy(arg.get_slice("=", 1))
		elif arg.begins_with("--retry-limit="):
			_retry_limit = clampi(int(arg.get_slice("=", 1)), 0, 20)
		elif arg.begins_with("--farm-battles="):
			_farm_battles = clampi(int(arg.get_slice("=", 1)), 0, 20)
		elif arg.begins_with("--wall-failures="):
			_wall_failure_limit = clampi(int(arg.get_slice("=", 1)), 1, 50)
		elif arg.begins_with("--starting-gems="):
			_starting_gems = maxi(int(arg.get_slice("=", 1)), 0)
		elif arg.begins_with("--max-gem-spend="):
			_max_gem_spend = maxi(int(arg.get_slice("=", 1)), 0)
		elif arg.begins_with("--max-gold-spend="):
			_max_gold_spend = maxi(int(arg.get_slice("=", 1)), 0)
		elif arg == "--full-three-map-route" or arg == "--full-3-map-route":
			_full_three_map_route = true
			_full_game_route = false
			_full_route_map_count = DEFAULT_FULL_ROUTE_MAP_COUNT
		elif arg == "--full-game-route":
			_full_three_map_route = false
			_full_game_route = true
		elif arg == "--full-route":
			_full_three_map_route = true
		elif arg == "--progression":
			_progression_enabled = true
		elif arg == "--linear-route":
			_progression_enabled = false
		elif arg == "--debug-stamina" or arg == "--no-stamina-drain":
			_natural_stamina = false
		elif arg == "--no-advanced":
			_advanced_enabled = false
		elif arg == "--no-paid-summons":
			_paid_summons_enabled = false
		elif arg == "--no-equipment-selling":
			_sell_unused_equipment = false
		elif arg == "--no-maintenance":
			_maintenance_enabled = false


func _prepare_fresh_profile(state: Node) -> void:
	var profile: Dictionary = state.get("player_profile")
	profile["profile_setup_complete"] = true
	profile["username"] = "Autoplay"
	if _starting_gems >= 0:
		profile["gems"] = _starting_gems
	state.set("player_profile", profile)


func _normalize_summon_strategy(value: String) -> String:
	var normalized := str(value).strip_edges().to_lower()
	match normalized:
		"free", "free_only", "free-only":
			return "free"
		"card", "cards", "card_pull", "card-pull":
			return "card"
		"equipment", "equip", "gear":
			return "equipment"
		"balanced", "balance", "":
			return "balanced"
		_:
			_warn("Unknown summon strategy '%s'; using balanced." % value)
			return "balanced"


func _build_campaign_route() -> Array:
	if not _full_three_map_route and not _full_game_route:
		return STAGE_ROUTE.duplicate(true)
	var route: Array = []
	var stages_per_dungeon := QuestCampaignCatalogScript.stages_per_dungeon()
	var lands: Array = QuestCampaignCatalogScript.get_lands() if _full_game_route else [{"id": "land1"}]
	for land_variant in lands:
		var land := _as_dictionary(land_variant)
		var land_id := str(land.get("id", "land1"))
		var locations: Array = QuestCampaignCatalogScript.get_locations_for_land(land_id)
		var map_count := locations.size() if _full_game_route else mini(_full_route_map_count, locations.size())
		for location_index in range(map_count):
			var location := _as_dictionary(locations[location_index])
			var location_number := int(location.get("number", location_index + 1))
			var dungeons := _as_array(location.get("dungeons", []))
			for dungeon_index in range(dungeons.size()):
				for stage_number in range(1, stages_per_dungeon + 1):
					route.append({
						"land": land_id,
						"location": location_number,
						"dungeon": dungeon_index,
						"stage": stage_number,
						"land_name": str(land.get("name", land_id)),
						"location_name": str(location.get("name", "")),
						"dungeon_name": str(dungeons[dungeon_index]),
					})
	if route.is_empty():
		return STAGE_ROUTE.duplicate(true)
	return route


func _day_chunk_size() -> int:
	if _day_battle_limit > 0:
		return _day_battle_limit
	if _simulated_days <= 1:
		return _battle_target
	return maxi(ceili(float(_battle_target) / float(_simulated_days)), 1)


func _run_campaign_route(state: Node) -> void:
	var completed := 0
	var stamina_blocks := 0
	var stamina_refills := 0
	var item_uses := 0
	var wins := 0
	var losses := 0
	var total_turns := 0
	var total_damage_taken := 0
	var total_exp := 0
	var total_gold := 0
	var card_rewards := 0
	var invalid_card_rewards := 0
	var stage_index := 0
	var simulated_day := 0
	var battles_per_day := _day_chunk_size()
	var stage_loss_counts := {}
	var farm_return_index := -1
	var farm_remaining := 0
	var unique_stages_cleared := 0

	while completed < _battle_target and (not _progression_enabled or stage_index < _route.size()):
		if _advanced_enabled and (simulated_day <= 0 or (completed > 0 and battles_per_day > 0 and completed % battles_per_day == 0 and simulated_day < _simulated_days)):
			simulated_day += 1
			_begin_simulated_day(state, simulated_day)

		var current_route_index := stage_index
		var farming := false
		if _progression_enabled and farm_remaining > 0:
			current_route_index = _best_farm_route_index(stage_index)
			farming = current_route_index != stage_index
		var route: Dictionary = _route[current_route_index % _route.size()]
		var config := QuestCampaignCatalogScript.build_battle_config(
			str(route.get("land", "land1")),
			int(route.get("location", 1)),
			int(route.get("dungeon", 0)),
			int(route.get("stage", 1)),
			true
		)
		if config.is_empty():
			_fail("Campaign route returned an empty battle config at route index %d." % (stage_index - 1))
			break

		var spend_result := _spend_stage_stamina(state, config)
		if not bool(spend_result.get("ok", false)):
			stamina_blocks += 1
			if _advanced_enabled and simulated_day < _simulated_days:
				simulated_day += 1
				_warn("Advanced bot rolled to simulated day %d after stamina blocked %s." % [simulated_day, str(config.get("id", ""))])
				_begin_simulated_day(state, simulated_day)
				continue
			if _progression_enabled:
				_record_wall_stage(config, completed + 1, "stamina bottleneck", {
					"route_index": current_route_index,
					"spend_result": spend_result.duplicate(true),
				})
			_warn("Stopped at battle %d: not enough stamina for %s." % [completed + 1, str(config.get("id", ""))])
			break
		if bool(spend_result.get("refilled", false)):
			stamina_refills += 1

		var battle_result := _simulate_battle(state, config, completed)
		battle_result["route_index"] = current_route_index
		battle_result["progression_kind"] = "farm" if farming else ("progression" if _progression_enabled else "linear")
		completed += 1
		total_turns += int(battle_result.get("turns", 0))
		total_damage_taken += int(battle_result.get("damage_taken", 0))
		item_uses += int(battle_result.get("item_uses", 0))
		if bool(battle_result.get("won", false)):
			wins += 1
			var owned_before: Array = (state.get("owned_cards") as Array).duplicate(true)
			var rewards: Dictionary = state.call(
				"commit_battle_victory_rewards",
				config,
				_as_dictionary(config.get("rewards", {})),
				0,
				0,
				bool(battle_result.get("perfect_clear", false)),
				0
			)
			var new_cards := _new_owned_cards_since(owned_before, state.get("owned_cards") as Array)
			if not new_cards.is_empty():
				card_rewards += new_cards.size()
				for card_variant in new_cards:
					var new_card := _as_dictionary(card_variant)
					if not _card_reward_is_valid(new_card):
						invalid_card_rewards += 1
						_fail("Battle %d granted an invalid card reward: %s" % [completed, JSON.stringify(new_card)])
			total_exp += int(rewards.get("exp_reward", 0))
			total_gold += int(rewards.get("gold_reward", 0))
			battle_result["reward_cards"] = _card_summaries(new_cards)
			battle_result["granted_rewards"] = _reward_summaries(_as_array(rewards.get("granted_rewards", [])))
			battle_result["exp_reward"] = int(rewards.get("exp_reward", 0))
			battle_result["gold_reward"] = int(rewards.get("gold_reward", 0))
		else:
			losses += 1
		if _progression_enabled:
			var stage_id := str(config.get("id", ""))
			if bool(battle_result.get("won", false)):
				if farming:
					farm_remaining = maxi(farm_remaining - 1, 0)
					if farm_remaining <= 0 and farm_return_index >= 0:
						_progression_events.append({
							"type": "farm_complete",
							"battle": completed,
							"return_route_index": farm_return_index,
							"return_stage": _route_stage_id(farm_return_index),
						})
						stage_index = farm_return_index
						farm_return_index = -1
				else:
					stage_loss_counts[stage_id] = 0
					stage_index += 1
					unique_stages_cleared = maxi(unique_stages_cleared, stage_index)
			else:
				var loss_count := int(stage_loss_counts.get(stage_id, 0)) + 1
				stage_loss_counts[stage_id] = loss_count
				var cause := _battle_failure_cause(battle_result)
				_increment_failure_cause(cause)
				battle_result["failure_cause"] = cause
				if farming:
					farm_remaining = maxi(farm_remaining - 1, 0)
					if farm_remaining <= 0 and farm_return_index >= 0:
						stage_index = farm_return_index
						farm_return_index = -1
				elif loss_count > _retry_limit and _farm_battles > 0 and stage_index > 0:
					farm_return_index = stage_index
					farm_remaining = _farm_battles
					_progression_events.append({
						"type": "farm_started",
						"battle": completed,
						"blocked_stage": stage_id,
						"blocked_route_index": stage_index,
						"farm_route_index": _best_farm_route_index(stage_index),
						"farm_battles": farm_remaining,
						"loss_count": loss_count,
						"failure_cause": cause,
					})
				if loss_count >= _wall_failure_limit:
					_record_wall_stage(config, completed, cause, {
						"route_index": current_route_index,
						"loss_count": loss_count,
						"party_power": int(battle_result.get("party_power", 0)),
						"recommended_party_power": int(battle_result.get("recommended_party_power", 0)),
					})
					if _farm_battles > 0 and stage_index > 0:
						farm_return_index = stage_index
						farm_remaining = maxi(_farm_battles, 1)
						_progression_events.append({
							"type": "wall_farm_started",
							"battle": completed,
							"blocked_stage": stage_id,
							"blocked_route_index": stage_index,
							"farm_route_index": _best_farm_route_index(stage_index),
							"farm_battles": farm_remaining,
							"loss_count": loss_count,
							"failure_cause": cause,
						})
					else:
						stage_index = _route.size()
						farm_remaining = 0
		else:
			stage_index += 1
		battle_result["stamina_spent"] = spend_result
		_record_battle_in_current_day(battle_result, spend_result)
		(_report["battles"] as Array).append(battle_result)
		if _maintenance_enabled and completed % _maintenance_interval == 0:
			_run_account_maintenance(state, completed)

	_report["summary"]["battles_completed"] = completed
	_report["summary"]["wins"] = wins
	_report["summary"]["losses"] = losses
	_report["summary"]["win_rate"] = _safe_ratio(wins, completed)
	_report["summary"]["average_turns"] = _safe_ratio(total_turns, completed)
	_report["summary"]["average_damage_taken"] = _safe_ratio(total_damage_taken, completed)
	_report["summary"]["item_uses"] = item_uses
	_report["summary"]["stamina_blocks"] = stamina_blocks
	_report["summary"]["stamina_refills"] = stamina_refills
	_report["summary"]["card_rewards"] = card_rewards
	_report["summary"]["invalid_card_rewards"] = invalid_card_rewards
	_report["summary"]["exp_gained"] = total_exp
	_report["summary"]["gold_gained"] = total_gold
	_report["summary"]["route_stages_total"] = _route.size()
	_report["summary"]["route_stages_cleared"] = unique_stages_cleared if _progression_enabled else mini(completed, _route.size())
	_report["summary"]["route_clear_rate"] = _safe_ratio(unique_stages_cleared if _progression_enabled else mini(completed, _route.size()), _route.size())
	_report["summary"]["failure_causes"] = _failure_cause_counts.duplicate(true)
	_report["summary"]["maintenance"] = _maintenance_stats.duplicate(true)
	_report["summary"]["advanced"] = _advanced_stats.duplicate(true)
	_report["maintenance_events"] = _maintenance_events.duplicate(true)
	_report["daily_events"] = _daily_events.duplicate(true)
	_finalize_current_day_ledger(state)
	_report["daily_events"] = _daily_events.duplicate(true)
	_report["progression_events"] = _progression_events.duplicate(true)
	_report["wall_stages"] = _wall_stages.duplicate(true)

	if completed <= 0:
		_fail("Autoplay completed zero battles.")
		return
	var win_rate := _safe_ratio(wins, completed)
	if win_rate < LOW_WIN_RATE_WARNING:
		_warn("Win rate %.1f%% is low for the starter campaign route." % (win_rate * 100.0))
	elif completed >= 10 and win_rate >= HIGH_WIN_RATE_WARNING:
		_warn("Win rate %.1f%% is very high; early monsters may be too easy." % (win_rate * 100.0))
	if card_rewards <= 0:
		_fail("Autoplay won battles but received no card rewards.")


func _best_farm_route_index(current_route_index: int) -> int:
	if current_route_index <= 0:
		return 0
	var best_index := maxi(current_route_index - 1, 0)
	var best_score := -1
	var start := maxi(current_route_index - 8, 0)
	for index in range(start, current_route_index):
		var route := _as_dictionary(_route[index])
		var stage_number := int(route.get("stage", 1))
		var dungeon_index := int(route.get("dungeon", 0))
		var score := (dungeon_index * 10) + stage_number
		if stage_number >= QuestCampaignCatalogScript.boss_stage_number():
			score -= 3
		if score > best_score:
			best_score = score
			best_index = index
	return best_index


func _route_stage_id(route_index: int) -> String:
	if route_index < 0 or route_index >= _route.size():
		return ""
	var route := _as_dictionary(_route[route_index])
	return QuestCampaignCatalogScript.stage_id_key(
		str(route.get("land", "land1")),
		int(route.get("location", 1)),
		int(route.get("dungeon", 0)),
		int(route.get("stage", 1))
	)


func _record_wall_stage(config: Dictionary, battle_number: int, cause: String, extra: Dictionary = {}) -> void:
	var stage_id := str(config.get("id", ""))
	for wall_variant in _wall_stages:
		var wall := _as_dictionary(wall_variant)
		if str(wall.get("stage_id", "")) == stage_id:
			return
	var entry := {
		"battle": battle_number,
		"stage_id": stage_id,
		"stage_name": str(config.get("name", "")),
		"cause": cause,
		"enemy_hp_total": _stage_enemy_hp(config),
		"enemy_damage_total": _stage_enemy_damage(config),
	}
	for key in extra.keys():
		entry[key] = extra.get(key)
	_wall_stages.append(entry)
	_progression_events.append({
		"type": "wall_stage",
		"battle": battle_number,
		"stage_id": stage_id,
		"cause": cause,
	})
	_increment_failure_cause(cause)


func _battle_failure_cause(battle_result: Dictionary) -> String:
	if bool(battle_result.get("won", false)):
		return ""
	var party_power := maxi(int(battle_result.get("party_power", 0)), 0)
	var recommended := maxi(int(battle_result.get("recommended_party_power", 0)), 0)
	var enemy_hp := maxi(int(battle_result.get("enemy_hp_total", 0)), 0)
	var damage_done := maxi(int(battle_result.get("damage_done", 0)), 0)
	var enemy_damage := maxi(int(battle_result.get("enemy_damage_total", 0)), 0)
	var party_health := maxi(int(battle_result.get("party_health", 0)), 1)
	var damage_taken := maxi(int(battle_result.get("damage_taken", 0)), 0)
	var turns := maxi(int(battle_result.get("turns", 0)), 0)
	if recommended > 0 and party_power < int(round(float(recommended) * 0.82)):
		return "player power too low"
	if damage_done < enemy_hp and turns >= 55:
		return "enemy HP too high"
	if damage_taken >= party_health or enemy_damage >= int(round(float(party_health) * 0.45)):
		return "enemy damage too high"
	if damage_done < int(round(float(enemy_hp) * 0.75)):
		return "player damage too low"
	return "battle variance or mixed pressure"


func _increment_failure_cause(cause: String) -> void:
	var key := cause.strip_edges()
	if key == "":
		return
	_failure_cause_counts[key] = int(_failure_cause_counts.get(key, 0)) + 1


func _record_battle_in_current_day(battle_result: Dictionary, spend_result: Dictionary) -> void:
	if _current_day_event.is_empty():
		return
	_current_day_event["battles"] = int(_current_day_event.get("battles", 0)) + 1
	if bool(battle_result.get("won", false)):
		_current_day_event["wins"] = int(_current_day_event.get("wins", 0)) + 1
	else:
		_current_day_event["losses"] = int(_current_day_event.get("losses", 0)) + 1
		var cause := str(battle_result.get("failure_cause", "")).strip_edges()
		if cause != "":
			var day_causes := _as_dictionary(_current_day_event.get("failure_causes", {}))
			day_causes[cause] = int(day_causes.get(cause, 0)) + 1
			_current_day_event["failure_causes"] = day_causes
	_current_day_event["stamina_spent"] = int(_current_day_event.get("stamina_spent", 0)) + int(spend_result.get("amount", 0))
	if bool(spend_result.get("refilled", false)):
		_current_day_event["stamina_refills"] = int(_current_day_event.get("stamina_refills", 0)) + 1
	_current_day_event["battle_card_rewards"] = int(_current_day_event.get("battle_card_rewards", 0)) + _as_array(battle_result.get("reward_cards", [])).size()
	_current_day_event["gold_from_battles"] = int(_current_day_event.get("gold_from_battles", 0)) + int(battle_result.get("gold_reward", 0))
	_current_day_event["exp_from_battles"] = int(_current_day_event.get("exp_from_battles", 0)) + int(battle_result.get("exp_reward", 0))


func _finalize_current_day_ledger(state: Node) -> void:
	if _current_day_event.is_empty() or _current_day_event.has("ledger_end"):
		return
	var end_snapshot := _ledger_snapshot(state)
	_current_day_event["ledger_end"] = end_snapshot
	_current_day_event["ledger_delta"] = _ledger_delta(_as_dictionary(_current_day_event.get("ledger_start", {})), end_snapshot)


func _ledger_snapshot(state: Node) -> Dictionary:
	var profile := _as_dictionary(state.get("player_profile"))
	var stamina: Dictionary = state.call("get_stamina_snapshot")
	var quest_stamina := _as_dictionary(stamina.get("quest", {}))
	return {
		"level": int(profile.get("level", 0)),
		"exp": int(profile.get("exp", 0)),
		"gold": int(profile.get("gold", 0)),
		"gems": int(profile.get("gems", 0)),
		"wine": int(profile.get("wine", 0)),
		"stamina_potion": int(profile.get("stamina_potion", 0)),
		"attendance_tickets": int(profile.get("attendance_tickets", 0)),
		"owned_cards": (state.get("owned_cards") as Array).size(),
		"owned_equipment": (state.call("get_owned_equipment_entries") as Array).size(),
		"equipped_items": _equipped_item_count(state),
		"party_power": _party_power(state),
		"quest_stamina": int(quest_stamina.get("current", 0)),
		"quest_stamina_max": int(quest_stamina.get("max", 0)),
	}


func _ledger_delta(start: Dictionary, finish: Dictionary) -> Dictionary:
	var delta := {}
	for key in finish.keys():
		var end_value: Variant = finish.get(key)
		var start_value: Variant = start.get(key, 0)
		if (end_value is int or end_value is float) and (start_value is int or start_value is float):
			delta[key] = int(end_value) - int(start_value)
	return delta


func _spend_stage_stamina(state: Node, config: Dictionary) -> Dictionary:
	var entry_cost := _as_dictionary(config.get("entry_cost", {}))
	var resource := str(entry_cost.get("resource_id", "quest"))
	var amount := int(entry_cost.get("amount", config.get("stamina_cost", 0)))
	if not _natural_stamina:
		return {"ok": true, "debug_stamina": true, "no_stamina_drain": true, "resource_id": resource, "amount": amount}
	var spend: Dictionary = state.call("spend_stamina", resource, amount, {"source": "autoplay_gameplay_auditor", "stage_id": str(config.get("id", ""))})
	if bool(spend.get("ok", false)):
		return spend
	var refill_attempts: Array = []
	for item_key in ["wine", "stamina_potion"]:
		var refill: Dictionary = state.call("refill_stamina", resource, item_key)
		refill_attempts.append(refill)
		if bool(refill.get("ok", false)):
			spend = state.call("spend_stamina", resource, amount, {"source": "autoplay_gameplay_auditor", "stage_id": str(config.get("id", "")), "after_refill": true, "refill_item": item_key})
			if bool(spend.get("ok", false)):
				spend["refilled"] = true
				spend["refill"] = refill
				return spend
	spend["refill_attempts"] = refill_attempts
	return spend


func _simulate_battle(state: Node, config: Dictionary, battle_index: int) -> Dictionary:
	var party_payload: Dictionary = state.call("get_active_party_battle_payload")
	_record_ability_surface_for_battle(party_payload)
	var party_health := maxi(int(party_payload.get("max_health", 0)), 1)
	var current_health := party_health
	var attacks := _as_dictionary(party_payload.get("attacks", {}))
	var active_attacks := _active_attack_values(attacks)
	var enemy_hp_total := _stage_enemy_hp(config)
	var enemy_damage_total := _stage_enemy_damage(config)
	var remaining_hp := enemy_hp_total
	var turns := 0
	var combo_count := 0
	var damage_done := 0
	var damage_taken := 0
	var item_uses := 0
	var skill_uses := 0
	var skill_events: Array = []
	var perfect_clear := true
	var used_skill_slots := {}
	var max_turns := 60

	while remaining_hp > 0 and current_health > 0 and turns < max_turns:
		turns += 1
		combo_count = maxi(combo_count - 1, 0)
		var match_size := _roll_match_size()
		var attack := _pick_attack_value(active_attacks)
		var player_damage := BattleDamageFormulaScript.calculate_party_match_damage(attack, match_size, combo_count)
		var skill_damage := _maybe_use_skill_damage(party_payload, used_skill_slots, remaining_hp, turns, skill_events)
		if skill_damage > 0:
			skill_uses += 1
			player_damage += skill_damage
		remaining_hp -= player_damage
		damage_done += player_damage
		combo_count += 1
		if remaining_hp <= 0:
			break
		var incoming := _roll_enemy_damage(enemy_damage_total, turns)
		if incoming > 0:
			perfect_clear = false
			if current_health - incoming <= party_health / 3 and _profile_count(state, "item_emergency_portion") > 0:
				var item_result: Dictionary = state.call("try_consume_battle_item", "item_emergency_portion", {"source": "autoplay_gameplay_auditor", "battle": battle_index + 1})
				if bool(item_result.get("ok", false)):
					item_uses += 1
					current_health = mini(party_health, current_health + int(round(float(party_health) * 0.35)))
			current_health -= incoming
			damage_taken += incoming

	var won := remaining_hp <= 0 and current_health > 0
	var damage_ratio := _safe_ratio(damage_taken, party_health)
	if won and damage_ratio < 0.02 and enemy_hp_total > 0 and battle_index >= 5:
		_warn("Battle %d did almost no party damage; route may be undertuned." % (battle_index + 1))
	elif not won:
		_warn("Battle %d was lost or timed out against %s." % [battle_index + 1, str(config.get("id", ""))])
	elif damage_ratio > DAMAGE_WARNING_RATIO:
		_warn("Battle %d consumed %.1f%% party HP; check difficulty spike." % [battle_index + 1, damage_ratio * 100.0])

	return {
		"battle": battle_index + 1,
		"stage_id": str(config.get("id", "")),
		"stage_name": str(config.get("name", "")),
		"recommended_party_power": int(config.get("recommended_party_power", 0)),
		"party_power": int(state.call("_party_power_from_battle_payload", party_payload)),
		"party_health": party_health,
		"enemy_hp_total": enemy_hp_total,
		"enemy_damage_total": enemy_damage_total,
		"turns": turns,
		"damage_done": damage_done,
		"damage_taken": damage_taken,
		"ending_health": maxi(current_health, 0),
		"won": won,
		"perfect_clear": perfect_clear,
		"item_uses": item_uses,
		"skill_uses": skill_uses,
		"skill_events": skill_events,
	}


func _check_enchant_and_evolve(state: Node) -> void:
	var owned: Array = state.get("owned_cards")
	var enchant_ready := false
	var enchant_material_ready := false
	var enchant_gold_blocked_count := 0
	var enchant_exercised := int(_maintenance_stats.get("enchant_successes", 0)) > 0
	var first_gold_blocked: Dictionary = {}
	var enchant_preview: Dictionary = {}
	for target_variant in _enchant_target_candidates(state, owned):
		if target_variant is not Dictionary:
			continue
		var target := target_variant as Dictionary
		var target_id := int(target.get("id", -1))
		if target_id <= 0:
			continue
		var material_ids := _find_enchant_material_ids(state, owned, target_id)
		if material_ids.is_empty():
			continue
		enchant_preview = state.call("get_enchant_preview", target_id, material_ids)
		if bool(enchant_preview.get("can_enchant", false)):
			enchant_material_ready = true
			var cost := int(enchant_preview.get("cost", 0))
			var gold := int(_as_dictionary(state.get("player_profile")).get("gold", 0))
			if gold < cost:
				enchant_gold_blocked_count += 1
				if first_gold_blocked.is_empty():
					first_gold_blocked = {
						"reason": "gold",
						"gold": gold,
						"cost": cost,
						"target": _card_summary(_as_dictionary(enchant_preview.get("target_card", {}))),
						"materials": _card_summaries(_as_array(enchant_preview.get("material_cards", []))),
					}
				continue
			enchant_ready = true
			var before_count := owned.size()
			var result: Dictionary = state.call("enchant_owned_cards", target_id, material_ids)
			if result.is_empty():
				_fail("Enchant preview said yes, but enchant_owned_cards returned empty.")
			else:
				_report["summary"]["enchant_result"] = {
					"target": _card_summary(_as_dictionary(result.get("target_card", {}))),
					"materials": _card_summaries(_as_array(result.get("material_cards", []))),
					"level_gain": int(result.get("level_gain", 0)),
					"cost": int(result.get("cost", 0)),
					"owned_cards_before": before_count,
					"owned_cards_after": (state.get("owned_cards") as Array).size(),
				}
			break
	_report["summary"]["enchant_ready"] = enchant_ready
	_report["summary"]["enchant_exercised"] = enchant_ready or enchant_exercised
	_report["summary"]["enchant_material_ready"] = enchant_material_ready
	_report["summary"]["enchant_gold_blocked"] = enchant_gold_blocked_count > 0 and not enchant_ready
	_report["summary"]["enchant_gold_blocked_candidates"] = enchant_gold_blocked_count
	if not enchant_ready and enchant_gold_blocked_count > 0:
		_report["summary"]["enchant_blocked"] = first_gold_blocked
	_report["summary"]["owned_cards_after_battles"] = (state.get("owned_cards") as Array).size()
	if not enchant_ready and not enchant_exercised:
		var completed := int(_report.get("summary", {}).get("battles_completed", 0))
		if enchant_gold_blocked_count > 0:
			_warn("Enchant materials were available after %d battles, but gold was too low to run enchant." % completed)
		else:
			_warn("No valid enchant was ready after %d battles with %d owned cards." % [completed, owned.size()])

	var evolve_sources: Array = state.call("get_evolve_source_cards")
	_report["summary"]["evolve_ready_sources"] = evolve_sources.size()
	var evolve_exercised := int(_maintenance_stats.get("evolve_successes", 0)) > 0
	_report["summary"]["evolve_exercised"] = evolve_exercised
	var evolve_material_ready := false
	var evolve_gold_blocked_count := 0
	var first_evolve_gold_blocked: Dictionary = {}
	var evolve_done := false
	for source_variant in evolve_sources:
		var source := _as_dictionary(source_variant)
		var source_id := int(source.get("id", -1))
		if source_id <= 0:
			continue
		var materials: Array = state.call("get_evolve_material_cards", source_id)
		for material_variant in materials:
			var material := _as_dictionary(material_variant)
			var material_id := int(material.get("id", -1))
			if material_id <= 0:
				continue
			var preview: Dictionary = state.call("get_evolve_preview", source_id, material_id)
			if preview.is_empty() or not preview.has("material_card"):
				continue
			evolve_material_ready = true
			var cost := int(preview.get("cost", 0))
			var gold := int(_as_dictionary(state.get("player_profile")).get("gold", 0))
			if gold < cost:
				evolve_gold_blocked_count += 1
				if first_evolve_gold_blocked.is_empty():
					first_evolve_gold_blocked = {
						"reason": "gold",
						"gold": gold,
						"cost": cost,
						"source": _card_summary(_as_dictionary(preview.get("source_card", source))),
						"material": _card_summary(_as_dictionary(preview.get("material_card", material))),
					}
				continue
			var result: Dictionary = state.call("evolve_owned_cards", source_id, material_id)
			if result.is_empty():
				_fail("Evolve preview said yes, but evolve_owned_cards returned empty.")
			else:
				_report["summary"]["evolve_result"] = {
					"source": _card_summary(_as_dictionary(result.get("source_card", {}))),
					"material": _card_summary(_as_dictionary(result.get("material_card", {}))),
					"result": _card_summary(_as_dictionary(result.get("result_card", {}))),
					"cost": int(result.get("cost", 0)),
				}
				evolve_done = true
			break
		if evolve_done:
			break
	_report["summary"]["evolve_material_ready"] = evolve_material_ready
	_report["summary"]["evolve_exercised"] = evolve_exercised or evolve_done
	_report["summary"]["evolve_gold_blocked"] = evolve_gold_blocked_count > 0 and not evolve_done
	_report["summary"]["evolve_gold_blocked_candidates"] = evolve_gold_blocked_count
	if not evolve_done and evolve_gold_blocked_count > 0:
		_report["summary"]["evolve_blocked"] = first_evolve_gold_blocked
	if not evolve_done and not evolve_exercised and not evolve_material_ready:
		_warn("No evolve-ready card pair was available in this short run.")


func _reset_advanced_stats() -> void:
	_advanced_stats = {
		"simulated_days_started": 0,
		"attendance_claims": 0,
		"roulette_spins": 0,
		"roulette_wins": 0,
		"free_summons": 0,
		"paid_summons": 0,
		"paid_gem_spent": 0,
		"paid_gold_spent": 0,
		"summon_cards": 0,
		"summon_equipment": 0,
		"equipment_equip_checks": 0,
		"equipment_assignments": 0,
		"equipment_power_gain": 0,
		"equipment_sold": 0,
		"equipment_sale_gold": 0,
		"equipment_bloat_events": 0,
		"equipment_replacements_skipped": 0,
		"equipment_incompatible_candidates": 0,
		"daily_stamina_refills": 0,
	}
	_daily_events = []


func _reset_ability_stats() -> void:
	_ability_stats = {
		"active_skill_cards_seen": 0,
		"active_skill_uses": 0,
		"active_skill_damage_samples": 0,
		"active_cooldown_violations": 0,
		"active_skill_damage_low": 0,
		"active_skill_damage_high": 0,
		"passive_cards_seen": 0,
		"passive_effects_seen": 0,
		"set_bonus_battles": 0,
		"set_bonus_effects_seen": 0,
		"team_bonus_battles": 0,
	}


func _begin_simulated_day(state: Node, day_index: int) -> void:
	_finalize_current_day_ledger(state)
	_open_daily_gates_for_simulated_day(state, day_index)
	var before_power := _party_power(state)
	var event := {
		"day": day_index,
		"ledger_start": _ledger_snapshot(state),
		"party_power_before": before_power,
		"actions": [],
	}
	_advanced_stats["simulated_days_started"] = int(_advanced_stats.get("simulated_days_started", 0)) + 1
	_claim_attendance_for_day(state, event)
	_spin_daily_roulette_for_day(state, event)
	_run_summon_plan_for_day(state, event)
	if state.has_method("auto_fill_party"):
		state.call("auto_fill_party")
	var equip_result := _auto_equip_best_party_equipment(state)
	if not equip_result.is_empty():
		(event["actions"] as Array).append(equip_result)
	var after_power := _party_power(state)
	event["party_power_after"] = after_power
	event["party_power_gain"] = after_power - before_power
	_daily_events.append(event)
	_current_day_event = event


func _open_daily_gates_for_simulated_day(state: Node, day_index: int) -> void:
	var old_stamp := "autoplay_previous_day_%d" % day_index
	var profile: Dictionary = _as_dictionary(state.get("player_profile")).duplicate(true)
	profile["shop_free_claimed"] = false
	profile["shop_free_claim_reset_stamp"] = old_stamp
	profile["daily_key_last_reset_stamp"] = old_stamp
	profile["daily_key"] = maxi(int(profile.get("daily_key", 0)), int(profile.get("daily_key_cap", 0)))
	var attendance_state := _as_dictionary(profile.get("attendance_state", {})).duplicate(true)
	attendance_state["last_claim_reset_stamp"] = old_stamp
	profile["attendance_state"] = attendance_state
	profile["daily_roulette_state"] = {
		"last_spin_reset_stamp": old_stamp,
		"pending_spin": {},
	}
	var banner_map := _as_dictionary(profile.get("summon_banner_state", {})).duplicate(true)
	for banner_key in banner_map.keys():
		var banner_state := _as_dictionary(banner_map.get(banner_key, {})).duplicate(true)
		banner_state["last_free_reset_stamp"] = old_stamp
		banner_map[banner_key] = banner_state
	profile["summon_banner_state"] = banner_map
	state.set("player_profile", profile)
	state.call("refresh_time_gated_profile_state", false, false)
	_refill_daily_stamina_without_items(state)


func _refill_daily_stamina_without_items(state: Node) -> void:
	var snapshot: Dictionary = state.call("get_stamina_snapshot")
	var now_unix := int(Time.get_unix_time_from_system())
	for resource in ["quest", "battle", "hell"]:
		var resource_snapshot := _as_dictionary(snapshot.get(resource, {}))
		var max_value := maxi(int(resource_snapshot.get("max", 0)), 0)
		if max_value <= 0:
			continue
		var current := maxi(int(resource_snapshot.get("current", 0)), 0)
		if current < max_value:
			state.call("_write_stamina_resource", resource, max_value, now_unix)
			_advanced_stats["daily_stamina_refills"] = int(_advanced_stats.get("daily_stamina_refills", 0)) + 1


func _claim_attendance_for_day(state: Node, event: Dictionary) -> void:
	var snapshot: Dictionary = state.call("get_attendance_calendar_snapshot")
	if snapshot.is_empty() or not bool(snapshot.get("can_claim", false)):
		return
	var result: Dictionary = state.call("claim_attendance_calendar_reward")
	var action := {
		"type": "attendance",
		"ok": bool(result.get("ok", false)),
		"day": int(result.get("claimed_day", snapshot.get("current_claim_day", 0))),
		"grants": _reward_summaries(_as_array(result.get("grants", []))),
	}
	(event["actions"] as Array).append(action)
	if bool(result.get("ok", false)):
		_advanced_stats["attendance_claims"] = int(_advanced_stats.get("attendance_claims", 0)) + 1


func _spin_daily_roulette_for_day(state: Node, event: Dictionary) -> void:
	var snapshot: Dictionary = state.call("get_daily_roulette_snapshot")
	if snapshot.is_empty() or not bool(snapshot.get("can_spin", false)):
		return
	var start: Dictionary = state.call("start_daily_roulette_spin")
	if start.is_empty():
		return
	var complete: Dictionary = state.call("complete_daily_roulette_spin")
	var action := {
		"type": "daily_roulette",
		"started": bool(start.get("ok", false)),
		"ok": bool(complete.get("ok", false)),
		"is_win": bool(complete.get("is_win", false)),
		"reward_number": int(complete.get("reward_number", start.get("reward_number", 0))),
		"reward_grant": _reward_summaries(_as_array(complete.get("grants", []))),
	}
	(event["actions"] as Array).append(action)
	if bool(complete.get("ok", false)):
		_advanced_stats["roulette_spins"] = int(_advanced_stats.get("roulette_spins", 0)) + 1
		if bool(complete.get("is_win", false)):
			_advanced_stats["roulette_wins"] = int(_advanced_stats.get("roulette_wins", 0)) + 1


func _run_summon_plan_for_day(state: Node, event: Dictionary) -> void:
	_run_free_summons(state, event)
	if not _paid_summons_enabled or _summon_strategy == "free":
		return
	for tab_id in _paid_summon_tab_order():
		var offer := _best_affordable_summon_offer(state, tab_id)
		if offer.is_empty():
			continue
		_perform_summon_offer(state, tab_id, offer, event)


func _paid_summon_tab_order() -> Array[String]:
	match _summon_strategy:
		"card":
			return ["card", "card", "item", "gold"]
		"equipment":
			return ["item", "item", "card", "gold"]
		"free":
			return []
		_:
			return ["item", "card", "gold"]


func _run_free_summons(state: Node, event: Dictionary) -> void:
	for tab_id in ["card", "item", "gold", "special"]:
		var tab_snapshot: Dictionary = state.call("get_summon_tab_snapshot", tab_id)
		var offers := _as_array(tab_snapshot.get("offers", []))
		for offer_variant in offers:
			var offer := _as_dictionary(offer_variant)
			if offer.is_empty():
				continue
			if not bool(offer.get("free_available", false)) or not bool(offer.get("can_purchase", false)):
				continue
			_perform_summon_offer(state, tab_id, offer, event)


func _best_affordable_summon_offer(state: Node, tab_id: String) -> Dictionary:
	var tab_snapshot: Dictionary = state.call("get_summon_tab_snapshot", tab_id)
	var offers := _as_array(tab_snapshot.get("offers", []))
	var profile := _as_dictionary(state.get("player_profile"))
	var best: Dictionary = {}
	var best_score := -1.0
	for offer_variant in offers:
		var offer := _as_dictionary(offer_variant)
		if offer.is_empty() or not bool(offer.get("can_purchase", false)):
			continue
		if bool(offer.get("free_available", false)):
			continue
		var currency := str(offer.get("currency", "")).strip_edges()
		var cost := maxi(int(offer.get("effective_price", offer.get("price", 0))), 0)
		if currency == "" or cost <= 0:
			continue
		if int(profile.get(currency, 0)) < cost:
			continue
		var spent_key := "paid_gem_spent" if currency == "gems" else "paid_gold_spent"
		var budget := _max_gem_spend if currency == "gems" else _max_gold_spend
		if int(_advanced_stats.get(spent_key, 0)) + cost > budget:
			continue
		var draw_count := maxi(int(offer.get("draw_count", 1)), 1)
		var reward_entries := _as_array(offer.get("reward_entries", []))
		for entry_variant in reward_entries:
			var entry := _as_dictionary(entry_variant)
			draw_count = maxi(draw_count, int(entry.get("count", draw_count)))
		var score := float(draw_count) / float(maxi(cost, 1))
		if tab_id == "item" and state.call("get_owned_equipment_entries").is_empty():
			score += 10.0
		elif tab_id == "card":
			score += 1.0
		if score > best_score:
			best_score = score
			best = offer.duplicate(true)
	return best


func _perform_summon_offer(state: Node, tab_id: String, offer: Dictionary, event: Dictionary) -> void:
	var offer_id := str(offer.get("id", ""))
	if offer_id == "":
		return
	var result: Dictionary = state.call("perform_summon", tab_id, offer_id, false)
	if result.is_empty() or result.has("error"):
		return
	var summary := _summon_result_summary(tab_id, offer, result)
	(event["actions"] as Array).append(summary)
	if int(summary.get("invalid_cards", 0)) > 0:
		_fail("Summon %s/%s granted invalid cards." % [tab_id, offer_id])
	if int(summary.get("invalid_equipment", 0)) > 0:
		_fail("Summon %s/%s granted invalid equipment." % [tab_id, offer_id])
	var currency := str(summary.get("currency", ""))
	var cost := int(summary.get("cost", 0))
	if bool(summary.get("free_daily_used", false)):
		_advanced_stats["free_summons"] = int(_advanced_stats.get("free_summons", 0)) + 1
	elif cost > 0:
		_advanced_stats["paid_summons"] = int(_advanced_stats.get("paid_summons", 0)) + 1
		if currency == "gems":
			_advanced_stats["paid_gem_spent"] = int(_advanced_stats.get("paid_gem_spent", 0)) + cost
		elif currency == "gold":
			_advanced_stats["paid_gold_spent"] = int(_advanced_stats.get("paid_gold_spent", 0)) + cost
	_advanced_stats["summon_cards"] = int(_advanced_stats.get("summon_cards", 0)) + int(summary.get("cards", 0))
	_advanced_stats["summon_equipment"] = int(_advanced_stats.get("summon_equipment", 0)) + int(summary.get("equipment", 0))


func _summon_result_summary(tab_id: String, offer: Dictionary, result: Dictionary) -> Dictionary:
	var cards := _as_array(result.get("granted_cards", []))
	var equipment := _as_array(result.get("granted_equipment", []))
	var invalid_cards := 0
	for card_variant in cards:
		if not _card_reward_is_valid(_as_dictionary(card_variant)):
			invalid_cards += 1
	var invalid_equipment := 0
	for equipment_variant in equipment:
		var entry := _as_dictionary(equipment_variant)
		if int(entry.get("uid", -1)) <= 0 or int(entry.get("item_id", 0)) <= 0:
			invalid_equipment += 1
	return {
		"type": "summon",
		"tab": tab_id,
		"offer_id": str(offer.get("id", "")),
		"title": str(offer.get("title", "")),
		"currency": str(result.get("currency", offer.get("currency", ""))),
		"cost": int(result.get("cost", offer.get("effective_price", offer.get("price", 0)))),
		"free_daily_used": bool(result.get("free_daily_used", false)),
		"cards": cards.size(),
		"equipment": equipment.size(),
		"currencies": _as_dictionary(result.get("granted_currencies", {})),
		"invalid_cards": invalid_cards,
		"invalid_equipment": invalid_equipment,
		"display_card": _card_summary(_as_dictionary(result.get("display_card", {}))),
	}


func _reset_maintenance_stats() -> void:
	_maintenance_stats = {
		"checks": 0,
		"party_refreshes": 0,
		"party_power_gain": 0,
		"enchant_successes": 0,
		"enchant_gold_blocks": 0,
		"enchant_material_absent": 0,
		"evolve_successes": 0,
		"evolve_gold_blocks": 0,
		"evolve_material_absent": 0,
	}
	_maintenance_events = []


func _run_account_maintenance(state: Node, battle_number: int) -> void:
	_maintenance_stats["checks"] = int(_maintenance_stats.get("checks", 0)) + 1
	var before_power := _party_power(state)
	var event := {
		"after_battle": battle_number,
		"party_power_before": before_power,
		"actions": [],
	}

	var evolve_result := _try_evolve_once(state)
	if not evolve_result.is_empty():
		(event["actions"] as Array).append(evolve_result)
	var enchant_result := _try_enchant_once(state)
	if not enchant_result.is_empty():
		(event["actions"] as Array).append(enchant_result)

	if state.has_method("auto_fill_party"):
		state.call("auto_fill_party")
	var equip_result := _auto_equip_best_party_equipment(state)
	if not equip_result.is_empty():
		(event["actions"] as Array).append(equip_result)
	var after_power := _party_power(state)
	var gain := after_power - before_power
	event["party_power_after"] = after_power
	event["party_power_gain"] = gain
	if gain != 0:
		_maintenance_stats["party_refreshes"] = int(_maintenance_stats.get("party_refreshes", 0)) + 1
		_maintenance_stats["party_power_gain"] = int(_maintenance_stats.get("party_power_gain", 0)) + gain
	_maintenance_events.append(event)


func _try_enchant_once(state: Node) -> Dictionary:
	var owned: Array = state.get("owned_cards")
	var saw_material := false
	var saw_gold_block := false
	for target_variant in _enchant_target_candidates(state, owned):
		var target := _as_dictionary(target_variant)
		var target_id := int(target.get("id", -1))
		if target_id <= 0:
			continue
		var material_ids := _find_enchant_material_ids(state, owned, target_id)
		if material_ids.is_empty():
			continue
		var preview: Dictionary = state.call("get_enchant_preview", target_id, material_ids)
		if not bool(preview.get("can_enchant", false)):
			continue
		saw_material = true
		var cost := int(preview.get("cost", 0))
		var gold := int(_as_dictionary(state.get("player_profile")).get("gold", 0))
		if gold < cost:
			saw_gold_block = true
			continue
		var result: Dictionary = state.call("enchant_owned_cards", target_id, material_ids)
		if result.is_empty():
			_fail("Maintenance enchant preview said yes, but enchant_owned_cards returned empty.")
			return {}
		_maintenance_stats["enchant_successes"] = int(_maintenance_stats.get("enchant_successes", 0)) + 1
		return {
			"type": "enchant",
			"cost": int(result.get("cost", 0)),
			"level_gain": int(result.get("level_gain", 0)),
			"target": _card_summary(_as_dictionary(result.get("target_card", {}))),
			"materials": _card_summaries(_as_array(result.get("material_cards", []))),
		}
	if saw_gold_block:
		_maintenance_stats["enchant_gold_blocks"] = int(_maintenance_stats.get("enchant_gold_blocks", 0)) + 1
	elif not saw_material:
		_maintenance_stats["enchant_material_absent"] = int(_maintenance_stats.get("enchant_material_absent", 0)) + 1
	return {}


func _try_evolve_once(state: Node) -> Dictionary:
	var sources: Array = state.call("get_evolve_source_cards")
	if sources.is_empty():
		_maintenance_stats["evolve_material_absent"] = int(_maintenance_stats.get("evolve_material_absent", 0)) + 1
		return {}
	var saw_gold_block := false
	for source_variant in sources:
		var source := _as_dictionary(source_variant)
		var source_id := int(source.get("id", -1))
		if source_id <= 0:
			continue
		var materials: Array = state.call("get_evolve_material_cards", source_id)
		for material_variant in materials:
			var material := _as_dictionary(material_variant)
			var material_id := int(material.get("id", -1))
			if material_id <= 0:
				continue
			var preview: Dictionary = state.call("get_evolve_preview", source_id, material_id)
			if preview.is_empty() or not preview.has("material_card"):
				continue
			var cost := int(preview.get("cost", 0))
			var gold := int(_as_dictionary(state.get("player_profile")).get("gold", 0))
			if gold < cost:
				saw_gold_block = true
				continue
			var result: Dictionary = state.call("evolve_owned_cards", source_id, material_id)
			if result.is_empty():
				_fail("Maintenance evolve preview said yes, but evolve_owned_cards returned empty.")
				return {}
			_maintenance_stats["evolve_successes"] = int(_maintenance_stats.get("evolve_successes", 0)) + 1
			return {
				"type": "evolve",
				"cost": int(result.get("cost", 0)),
				"source": _card_summary(_as_dictionary(result.get("source_card", {}))),
				"material": _card_summary(_as_dictionary(result.get("material_card", {}))),
				"result": _card_summary(_as_dictionary(result.get("result_card", {}))),
			}
	if saw_gold_block:
		_maintenance_stats["evolve_gold_blocks"] = int(_maintenance_stats.get("evolve_gold_blocks", 0)) + 1
	else:
		_maintenance_stats["evolve_material_absent"] = int(_maintenance_stats.get("evolve_material_absent", 0)) + 1
	return {}


func _auto_equip_best_party_equipment(state: Node) -> Dictionary:
	var equipment: Array = state.call("get_owned_equipment_entries")
	if equipment.is_empty():
		return {}
	_advanced_stats["equipment_equip_checks"] = int(_advanced_stats.get("equipment_equip_checks", 0)) + 1
	var before_power := _party_power(state)
	var party_cards: Array = state.call("get_active_party_cards")
	var chosen_uids := {}
	var assignments: Array = []
	for card_variant in party_cards:
		var card := _as_dictionary(card_variant)
		var card_id := int(card.get("id", -1))
		if card_id <= 0:
			continue
		for slot_index in range(2):
			var current_slots: Array = state.call("get_card_equipped_uids", card_id)
			var current_uid := int(current_slots[slot_index]) if current_slots.size() > slot_index else -1
			var current_item: Dictionary = state.call("get_item_manifest_for_uid", current_uid) if current_uid > 0 else {}
			var current_score := _equipment_score_for_card(card, current_item) if not current_item.is_empty() else -1
			var best := _best_equipment_for_card(state, card, equipment, chosen_uids, current_uid)
			if best.is_empty():
				if current_uid > 0:
					chosen_uids[current_uid] = true
				continue
			var uid := int(best.get("uid", -1))
			var best_score := int(best.get("score", 0))
			if current_uid > 0 and current_score >= best_score:
				chosen_uids[current_uid] = true
				_advanced_stats["equipment_replacements_skipped"] = int(_advanced_stats.get("equipment_replacements_skipped", 0)) + 1
				continue
			chosen_uids[uid] = true
			if current_uid == uid:
				continue
			if not bool(state.call("set_card_equipment_slot", card_id, slot_index, uid, false)):
				continue
			assignments.append({
				"card": _card_summary(card),
				"slot": slot_index,
				"equipment": _equipment_summary(_as_dictionary(best.get("entry", {})), _as_dictionary(best.get("item", {}))),
				"score": best_score,
				"replaced_uid": current_uid,
				"replaced_score": current_score,
				"compatible": bool(best.get("compatible", false)),
			})
	var sale_result := _sell_unused_junk_equipment(state) if _sell_unused_equipment else {}
	if assignments.is_empty() and sale_result.is_empty():
		return {}
	state.call("_refresh_equipment_profile_counts")
	var after_power := _party_power(state)
	var gain := after_power - before_power
	_advanced_stats["equipment_assignments"] = int(_advanced_stats.get("equipment_assignments", 0)) + assignments.size()
	_advanced_stats["equipment_power_gain"] = int(_advanced_stats.get("equipment_power_gain", 0)) + gain
	var action := {
		"type": "equip_best",
		"assignments": assignments,
		"party_power_before": before_power,
		"party_power_after": after_power,
		"party_power_gain": gain,
	}
	if not sale_result.is_empty():
		action["equipment_sale"] = sale_result
	return action


func _best_equipment_for_card(state: Node, card: Dictionary, equipment: Array, chosen_uids: Dictionary, current_uid: int = -1) -> Dictionary:
	var best: Dictionary = {}
	var best_score := -1
	for entry_variant in equipment:
		var entry := _as_dictionary(entry_variant)
		var uid := int(entry.get("uid", -1))
		if uid <= 0 or (chosen_uids.has(uid) and uid != current_uid):
			continue
		var item: Dictionary = state.call("get_item_manifest_for_uid", uid)
		if item.is_empty():
			item = _as_dictionary(entry.get("item", {}))
		if item.is_empty():
			continue
		var compatible := _equipment_is_compatible_for_card(card, item)
		if not compatible:
			_advanced_stats["equipment_incompatible_candidates"] = int(_advanced_stats.get("equipment_incompatible_candidates", 0)) + 1
			continue
		var score := _equipment_score_for_card(card, item)
		if score > best_score:
			best_score = score
			best = {
				"uid": uid,
				"entry": entry.duplicate(true),
				"item": item.duplicate(true),
				"score": score,
				"compatible": compatible,
			}
	return best


func _equipment_score_for_card(card: Dictionary, item: Dictionary) -> int:
	var stats := _as_dictionary(item.get("stats", {}))
	var atk_bonus := int(stats.get("atk", 0))
	var hp_bonus := int(stats.get("hp", 0))
	var item_class := int(item.get("class", 0))
	var card_class := _class_id_for_card(card)
	if item_class > 0 and card_class > 0 and item_class != card_class:
		atk_bonus = int(floor(float(atk_bonus) * 0.5))
		hp_bonus = int(floor(float(hp_bonus) * 0.5))
	return (atk_bonus * 12) + hp_bonus


func _equipment_is_compatible_for_card(card: Dictionary, item: Dictionary) -> bool:
	var item_class := int(item.get("class", 0))
	var card_class := _class_id_for_card(card)
	return item_class <= 0 or card_class <= 0 or item_class == card_class


func _sell_unused_junk_equipment(state: Node) -> Dictionary:
	var equipment: Array = state.call("get_owned_equipment_entries")
	if equipment.size() <= EQUIPMENT_BLOAT_LIMIT:
		return {}
	var equipped := _equipped_uid_set(state)
	var candidates: Array = []
	for entry_variant in equipment:
		var entry := _as_dictionary(entry_variant)
		var uid := int(entry.get("uid", -1))
		if uid <= 0 or equipped.has(uid):
			continue
		var item: Dictionary = state.call("get_item_manifest_for_uid", uid)
		if item.is_empty():
			item = _as_dictionary(entry.get("item", {}))
		if item.is_empty():
			continue
		candidates.append({
			"uid": uid,
			"score": _equipment_general_score(item),
			"grade": int(item.get("grade", 0)),
			"item": item.duplicate(true),
			"entry": entry.duplicate(true),
		})
	if candidates.is_empty():
		return {}
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var score_a := int(a.get("score", 0))
		var score_b := int(b.get("score", 0))
		if score_a != score_b:
			return score_a < score_b
		return int(a.get("uid", 0)) < int(b.get("uid", 0))
	)
	var target_sell_count := mini(maxi(equipment.size() - EQUIPMENT_SELL_TARGET, 0), candidates.size())
	if target_sell_count <= 0:
		return {}
	var sell_uids: Array = []
	var sample: Array = []
	for index in range(target_sell_count):
		var row := _as_dictionary(candidates[index])
		sell_uids.append(int(row.get("uid", -1)))
		if sample.size() < 6:
			sample.append(_equipment_summary(_as_dictionary(row.get("entry", {})), _as_dictionary(row.get("item", {}))))
	var gold := int(state.call("sell_owned_equipment_uids", sell_uids))
	if gold <= 0:
		return {}
	var after_count := (state.call("get_owned_equipment_entries") as Array).size()
	_advanced_stats["equipment_sold"] = int(_advanced_stats.get("equipment_sold", 0)) + sell_uids.size()
	_advanced_stats["equipment_sale_gold"] = int(_advanced_stats.get("equipment_sale_gold", 0)) + gold
	_advanced_stats["equipment_bloat_events"] = int(_advanced_stats.get("equipment_bloat_events", 0)) + 1
	return {
		"type": "sell_equipment",
		"sold": sell_uids.size(),
		"gold": gold,
		"inventory_before": equipment.size(),
		"inventory_after": after_count,
		"sample": sample,
	}


func _equipment_general_score(item: Dictionary) -> int:
	var stats := _as_dictionary(item.get("stats", {}))
	return (maxi(int(item.get("grade", 0)), 0) * 10000) + (maxi(int(stats.get("atk", 0)), 0) * 12) + maxi(int(stats.get("hp", 0)), 0)


func _equipped_uid_set(state: Node) -> Dictionary:
	var seen := {}
	var equipped_map: Dictionary = state.call("get_equipped_items_map")
	for card_key in equipped_map.keys():
		var slots := _as_array(equipped_map.get(card_key, []))
		for uid_variant in slots:
			var uid := int(uid_variant)
			if uid > 0:
				seen[uid] = true
	return seen


func _class_id_for_card(card: Dictionary) -> int:
	var class_value: Variant = card.get("class_id", card.get("class", 0))
	if class_value is int or class_value is float:
		return int(class_value)
	var card_class_name := str(card.get("class", card.get("type", ""))).to_lower()
	if card_class_name.contains("war"):
		return 1
	if card_class_name.contains("wiz") or card_class_name.contains("mage"):
		return 2
	if card_class_name.contains("arch"):
		return 3
	if card_class_name.contains("thief") or card_class_name.contains("rogue"):
		return 4
	return 0


func _equipment_summary(entry: Dictionary, item: Dictionary) -> Dictionary:
	var stats := _as_dictionary(item.get("stats", {}))
	return {
		"uid": int(entry.get("uid", -1)),
		"item_id": int(entry.get("item_id", item.get("item_id", -1))),
		"name": str(item.get("name", "")),
		"grade": int(item.get("grade", 0)),
		"class": int(item.get("class", 0)),
		"atk": int(stats.get("atk", 0)),
		"hp": int(stats.get("hp", 0)),
	}


func _check_card_ability_surface(state: Node) -> void:
	var payload: Dictionary = state.call("get_active_party_battle_payload")
	var cards: Array = _as_array(payload.get("cards", []))
	var active_count := 0
	var passive_count := 0
	var missing_payloads := 0
	var summaries: Array = []
	for card_variant in cards:
		if card_variant == null:
			missing_payloads += 1
			continue
		if card_variant is not Dictionary:
			continue
		var card := card_variant as Dictionary
		var active_id := int(card.get("active_skill_id", 0))
		var passive_key := int(card.get("passive_skill_key", card.get("battle_skill_key", 0)))
		if active_id > 0:
			active_count += 1
		if passive_key > 0 or _as_array(card.get("passive_effects", [])).size() > 0:
			passive_count += 1
		summaries.append({
			"name": str(card.get("name", "")),
			"catalog_id": int(card.get("catalog_id", card.get("asset_id", 0))),
			"active_skill_id": active_id,
			"active_skill_turns": int(card.get("active_skill_turns", 0)),
			"passive_skill_key": passive_key,
			"passive_effect_label": str(card.get("passive_effect_label", "")),
		})
	_report["summary"]["ability_surface"] = {
		"active_skill_cards": active_count,
		"passive_skill_cards": passive_count,
		"missing_party_payloads": missing_payloads,
		"party_cards": summaries,
		"runtime_checks": _ability_stats.duplicate(true),
	}
	if active_count <= 0 and passive_count <= 0:
		_warn("Starter party carried no recovered active/passive ability payloads to exercise.")
	if int(_ability_stats.get("active_cooldown_violations", 0)) > 0:
		_fail("Active skill cooldown timing violated during autoplay battle simulation.")
	if int(_ability_stats.get("active_skill_damage_low", 0)) > 0 or int(_ability_stats.get("active_skill_damage_high", 0)) > 0:
		_warn("Active skill damage samples fell outside the expected simplified damage band.")


func _finalize_report(state: Node) -> void:
	var profile: Dictionary = state.get("player_profile")
	var stamina: Dictionary = state.call("get_stamina_snapshot")
	var owned: Array = state.get("owned_cards")
	_report["summary"]["final_profile"] = {
		"level": int(profile.get("level", 0)),
		"exp": int(profile.get("exp", 0)),
		"gold": int(profile.get("gold", 0)),
		"gems": int(profile.get("gems", 0)),
		"attendance_tickets": int(profile.get("attendance_tickets", 0)),
		"wine": int(profile.get("wine", 0)),
		"stamina_potion": int(profile.get("stamina_potion", 0)),
		"item_emergency_portion": int(profile.get("item_emergency_portion", 0)),
	}
	_report["summary"]["final_stamina"] = stamina
	_report["summary"]["owned_equipment_after_battles"] = (state.call("get_owned_equipment_entries") as Array).size()
	_report["summary"]["equipped_items_after_battles"] = _equipped_item_count(state)
	_report["summary"]["owned_card_rarities"] = _owned_card_rarity_counts(state, owned)
	_report["summary"]["owned_card_colors"] = _owned_card_color_counts(state, owned)
	_report["warnings"] = _warnings.duplicate()
	_report["failures"] = _failures.duplicate()


func _party_power(state: Node) -> int:
	var payload: Dictionary = state.call("get_active_party_battle_payload")
	return int(state.call("_party_power_from_battle_payload", payload))


func _equipped_item_count(state: Node) -> int:
	var seen := {}
	var equipped_map: Dictionary = state.call("get_equipped_items_map")
	for card_key in equipped_map.keys():
		var slots := _as_array(equipped_map.get(card_key, []))
		for uid_variant in slots:
			var uid := int(uid_variant)
			if uid > 0:
				seen[uid] = true
	return seen.size()


func _active_attack_values(attacks: Dictionary) -> Array[int]:
	var values: Array[int] = []
	for color in ["red", "blue", "green", "yellow"]:
		var value := maxi(int(attacks.get(color, 0)), 0)
		if value > 0:
			values.append(value)
	if values.is_empty():
		values.append(8)
	return values


func _pick_attack_value(values: Array[int]) -> int:
	var total := 0
	for value in values:
		total += maxi(value, 0)
	if total <= 0:
		return 8
	var roll := _rng.randi_range(1, total)
	var cursor := 0
	for value in values:
		cursor += maxi(value, 0)
		if roll <= cursor:
			return value
	return values[values.size() - 1]


func _roll_match_size() -> int:
	var roll := _rng.randf()
	if roll < 0.72:
		return 3
	if roll < 0.92:
		return 4
	if roll < 0.985:
		return 5
	return 6


func _record_ability_surface_for_battle(party_payload: Dictionary) -> void:
	var cards: Array = _as_array(party_payload.get("cards", []))
	var active_cards := 0
	var passive_cards := 0
	var passive_effects := 0
	for card_variant in cards:
		var card := _as_dictionary(card_variant)
		if card.is_empty():
			continue
		if int(card.get("active_skill_id", 0)) > 0:
			active_cards += 1
		var card_passive_effects := _as_array(card.get("passive_effects", [])).size()
		if int(card.get("passive_skill_key", card.get("battle_skill_key", 0))) > 0 or card_passive_effects > 0:
			passive_cards += 1
			passive_effects += card_passive_effects
	_ability_stats["active_skill_cards_seen"] = int(_ability_stats.get("active_skill_cards_seen", 0)) + active_cards
	_ability_stats["passive_cards_seen"] = int(_ability_stats.get("passive_cards_seen", 0)) + passive_cards
	_ability_stats["passive_effects_seen"] = int(_ability_stats.get("passive_effects_seen", 0)) + passive_effects
	var set_effects := _as_array(party_payload.get("set_effects", []))
	if not _as_array(party_payload.get("active_card_sets", [])).is_empty() or not set_effects.is_empty():
		_ability_stats["set_bonus_battles"] = int(_ability_stats.get("set_bonus_battles", 0)) + 1
		_ability_stats["set_bonus_effects_seen"] = int(_ability_stats.get("set_bonus_effects_seen", 0)) + set_effects.size()
	var set_summary := _as_dictionary(party_payload.get("set_bonus_summary", {}))
	if float(set_summary.get("party_atk_percent", 0.0)) > 0.0 or float(set_summary.get("party_hp_percent", 0.0)) > 0.0 or not _as_dictionary(set_summary.get("class_atk_percent", {})).is_empty() or not _as_dictionary(set_summary.get("class_hp_percent", {})).is_empty():
		_ability_stats["team_bonus_battles"] = int(_ability_stats.get("team_bonus_battles", 0)) + 1


func _maybe_use_skill_damage(party_payload: Dictionary, used_skill_slots: Dictionary, remaining_hp: int, turn_number: int, skill_events: Array) -> int:
	var cards: Array = _as_array(party_payload.get("cards", []))
	for slot_index in range(cards.size()):
		if used_skill_slots.has(slot_index):
			continue
		var card := _as_dictionary(cards[slot_index])
		if card.is_empty():
			continue
		var skill_id := int(card.get("active_skill_id", 0))
		var skill_turns := maxi(int(card.get("active_skill_turns", 0)), 0)
		if skill_id <= 0 or turn_number < skill_turns:
			continue
		var attack := maxi(int(card.get("battle_attack", card.get("atk", 0))), 0)
		if attack <= 0:
			continue
		used_skill_slots[slot_index] = true
		var expected_damage := maxi(attack * 3, 1)
		var damage := mini(remaining_hp, expected_damage)
		_ability_stats["active_skill_uses"] = int(_ability_stats.get("active_skill_uses", 0)) + 1
		_ability_stats["active_skill_damage_samples"] = int(_ability_stats.get("active_skill_damage_samples", 0)) + 1
		if turn_number < skill_turns:
			_ability_stats["active_cooldown_violations"] = int(_ability_stats.get("active_cooldown_violations", 0)) + 1
		if remaining_hp >= expected_damage and damage < int(round(float(expected_damage) * 0.75)):
			_ability_stats["active_skill_damage_low"] = int(_ability_stats.get("active_skill_damage_low", 0)) + 1
		if damage > int(round(float(expected_damage) * 1.25)):
			_ability_stats["active_skill_damage_high"] = int(_ability_stats.get("active_skill_damage_high", 0)) + 1
		skill_events.append({
			"turn": turn_number,
			"slot": slot_index,
			"card": str(card.get("name", "")),
			"active_skill_id": skill_id,
			"cooldown_turns": skill_turns,
			"attack": attack,
			"expected_damage": expected_damage,
			"damage": damage,
		})
		return damage
	return 0


func _roll_enemy_damage(enemy_damage_total: int, turn_number: int) -> int:
	if enemy_damage_total <= 0:
		return 0
	if turn_number % 3 != 0 and _rng.randf() > 0.24:
		return 0
	var variance := _rng.randf_range(0.18, 0.34)
	return maxi(int(round(float(enemy_damage_total) * variance)), 1)


func _stage_enemy_hp(config: Dictionary) -> int:
	var total := 0
	for wave_variant in _as_array(config.get("stages", [])):
		for enemy_variant in _as_array(wave_variant):
			total += maxi(int(_as_dictionary(enemy_variant).get("max_health", 0)), 0)
	return total


func _stage_enemy_damage(config: Dictionary) -> int:
	var max_wave_damage := 0
	for wave_variant in _as_array(config.get("stages", [])):
		var wave_damage := 0
		for enemy_variant in _as_array(wave_variant):
			wave_damage += maxi(int(_as_dictionary(enemy_variant).get("damage", 0)), 0)
		max_wave_damage = maxi(max_wave_damage, wave_damage)
	return max_wave_damage


func _enchant_target_candidates(state: Node, owned: Array) -> Array:
	var party_ids := _party_card_id_set(state)
	var rows: Array = []
	for card_variant in owned:
		var card := _as_dictionary(card_variant)
		var owned_id := int(card.get("id", -1))
		if owned_id <= 0:
			continue
		var score := _card_growth_score(card)
		if party_ids.has(owned_id):
			score += 100000
		rows.append({
			"score": score,
			"card": card,
		})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("score", 0)) > int(b.get("score", 0)))
	var targets: Array = []
	for row_variant in rows:
		targets.append(_as_dictionary(row_variant).get("card", {}))
	return targets


func _find_enchant_material_ids(state: Node, owned: Array, target_id: int) -> Array:
	var catalog_counts := _owned_catalog_counts(owned)
	var protected_ids := _evolve_reserved_card_ids(state)
	for party_id_variant in _party_card_id_set(state).keys():
		var party_id := int(party_id_variant)
		if party_id != target_id:
			protected_ids[party_id] = true
	var candidates: Array[int] = []
	for card_variant in owned:
		var card := _as_dictionary(card_variant)
		var owned_id := int(card.get("id", -1))
		if owned_id <= 0 or owned_id == target_id:
			continue
		if protected_ids.has(owned_id):
			continue
		if state.call("is_owned_card_locked_for_destruction", owned_id):
			continue
		candidates.append(owned_id)
	candidates.sort_custom(func(a: int, b: int) -> bool:
		var card_a := _owned_card_by_id(owned, a)
		var card_b := _owned_card_by_id(owned, b)
		var catalog_a := int(card_a.get("catalog_id", card_a.get("asset_id", 0)))
		var catalog_b := int(card_b.get("catalog_id", card_b.get("asset_id", 0)))
		var duplicate_a := 1 if int(catalog_counts.get(catalog_a, catalog_counts.get(str(catalog_a), 0))) > 1 else 0
		var duplicate_b := 1 if int(catalog_counts.get(catalog_b, catalog_counts.get(str(catalog_b), 0))) > 1 else 0
		if duplicate_a != duplicate_b:
			return duplicate_a > duplicate_b
		var rarity_a := _card_rarity_rank(card_a)
		var rarity_b := _card_rarity_rank(card_b)
		if rarity_a != rarity_b:
			return rarity_a < rarity_b
		return _card_growth_score(card_a) < _card_growth_score(card_b)
	)
	for material_id in candidates:
		var preview: Dictionary = state.call("get_enchant_preview", target_id, [material_id])
		if bool(preview.get("can_enchant", false)):
			return [material_id]
	for first_index in range(candidates.size()):
		for second_index in range(first_index + 1, candidates.size()):
			var pair := [candidates[first_index], candidates[second_index]]
			var preview: Dictionary = state.call("get_enchant_preview", target_id, pair)
			if bool(preview.get("can_enchant", false)):
				return pair
	return []


func _party_card_id_set(state: Node) -> Dictionary:
	var ids := {}
	for card_variant in _as_array(state.call("get_active_party_cards")):
		var card := _as_dictionary(card_variant)
		var owned_id := int(card.get("id", -1))
		if owned_id > 0:
			ids[owned_id] = true
	return ids


func _evolve_reserved_card_ids(state: Node) -> Dictionary:
	var reserved := {}
	var sources: Array = state.call("get_evolve_source_cards")
	for source_variant in sources:
		var source := _as_dictionary(source_variant)
		var source_id := int(source.get("id", -1))
		if source_id <= 0:
			continue
		reserved[source_id] = true
		var materials: Array = state.call("get_evolve_material_cards", source_id)
		for material_variant in materials:
			var material := _as_dictionary(material_variant)
			var material_id := int(material.get("id", -1))
			if material_id > 0:
				reserved[material_id] = true
	return reserved


func _owned_catalog_counts(owned: Array) -> Dictionary:
	var counts := {}
	for card_variant in owned:
		var card := _as_dictionary(card_variant)
		var catalog_id := int(card.get("catalog_id", card.get("asset_id", 0)))
		if catalog_id > 0:
			counts[catalog_id] = int(counts.get(catalog_id, 0)) + 1
	return counts


func _owned_card_by_id(owned: Array, owned_id: int) -> Dictionary:
	for card_variant in owned:
		var card := _as_dictionary(card_variant)
		if int(card.get("id", -1)) == owned_id:
			return card
	return {}


func _card_rarity_rank(card: Dictionary) -> int:
	var rarity := str(card.get("rarity", card.get("grade", ""))).strip_edges().to_upper()
	match rarity:
		"N":
			return 1
		"HN":
			return 2
		"R":
			return 3
		"HR":
			return 4
		"SR":
			return 5
		"SSR":
			return 6
		_:
			return maxi(int(card.get("stars", card.get("grade", 1))), 1)


func _card_growth_score(card: Dictionary) -> int:
	return (_card_rarity_rank(card) * 10000) + (maxi(int(card.get("level", 1)), 1) * 250) + (maxi(int(card.get("atk", card.get("attack", 0))), 0) * 8) + maxi(int(card.get("hp", card.get("health", 0))), 0)


func _new_owned_cards_since(before: Array, after: Array) -> Array:
	var before_ids := {}
	for card_variant in before:
		var card := _as_dictionary(card_variant)
		var owned_id := int(card.get("id", -1))
		if owned_id > 0:
			before_ids[owned_id] = true
	var new_cards: Array = []
	for card_variant in after:
		var card := _as_dictionary(card_variant)
		var owned_id := int(card.get("id", -1))
		if owned_id > 0 and not before_ids.has(owned_id):
			new_cards.append(card.duplicate(true))
	return new_cards


func _card_reward_is_valid(card: Dictionary) -> bool:
	if card.is_empty():
		return false
	if int(card.get("id", -1)) <= 0:
		return false
	if int(card.get("catalog_id", card.get("asset_id", -1))) <= 0:
		return false
	if str(card.get("name", "")).strip_edges() == "":
		return false
	if str(card.get("color", "")).strip_edges() == "":
		return false
	return true


func _owned_card_rarity_counts(state: Node, owned: Array) -> Dictionary:
	var counts: Dictionary = {}
	for card_variant in owned:
		var card := _as_dictionary(card_variant)
		if card.is_empty():
			continue
		var enriched: Dictionary = state.card_catalog.enrich_owned_card(card)
		var rarity := str(state.call("_card_reward_rarity_label", enriched))
		counts[rarity] = int(counts.get(rarity, 0)) + 1
	return counts


func _owned_card_color_counts(state: Node, owned: Array) -> Dictionary:
	var counts: Dictionary = {}
	for card_variant in owned:
		var card := _as_dictionary(card_variant)
		if card.is_empty():
			continue
		var enriched: Dictionary = state.card_catalog.enrich_owned_card(card)
		var color := str(enriched.get("color", "")).strip_edges().to_lower()
		if color == "":
			color = "unknown"
		counts[color] = int(counts.get(color, 0)) + 1
	return counts


func _reward_summaries(rewards: Array) -> Array:
	var rows: Array = []
	for reward_variant in rewards:
		var reward := _as_dictionary(reward_variant)
		if reward.is_empty():
			continue
		rows.append({
			"grant_kind": str(reward.get("grant_kind", reward.get("kind", ""))),
			"label": str(reward.get("label", "")),
			"profile_key": str(reward.get("profile_key", "")),
			"amount": int(reward.get("amount", 0)),
			"stage_reward_slot_id": str(reward.get("stage_reward_slot_id", "")),
		})
	return rows


func _card_summaries(cards: Array) -> Array:
	var out: Array = []
	for card_variant in cards:
		out.append(_card_summary(_as_dictionary(card_variant)))
	return out


func _card_summary(card: Dictionary) -> Dictionary:
	if card.is_empty():
		return {}
	return {
		"id": int(card.get("id", -1)),
		"catalog_id": int(card.get("catalog_id", card.get("asset_id", -1))),
		"name": str(card.get("name", "")),
		"color": str(card.get("color", "")),
		"level": int(card.get("level", 1)),
		"rarity": str(card.get("rarity", card.get("grade", ""))),
		"atk": int(card.get("atk", card.get("attack", 0))),
		"hp": int(card.get("hp", card.get("health", 0))),
	}


func _profile_count(state: Node, key: String) -> int:
	var profile: Dictionary = state.get("player_profile")
	return maxi(int(profile.get(key, 0)), 0)


func _safe_ratio(numerator: int, denominator: int) -> float:
	if denominator <= 0:
		return 0.0
	return float(numerator) / float(denominator)


func _as_dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


func _as_array(value: Variant) -> Array:
	return value if value is Array else []


func _warn(message: String) -> void:
	if not _warnings.has(message):
		_warnings.append(message)


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)


func _capture_save_files() -> void:
	_had_save = FileAccess.file_exists(SAVE_PATH)
	_had_backup = FileAccess.file_exists(SAVE_BACKUP_PATH)
	if _had_save:
		_save_bytes = FileAccess.get_file_as_bytes(SAVE_PATH)
	if _had_backup:
		_backup_bytes = FileAccess.get_file_as_bytes(SAVE_BACKUP_PATH)


func _restore_save_files() -> void:
	_restore_single_save_file(SAVE_PATH, _had_save, _save_bytes)
	_restore_single_save_file(SAVE_BACKUP_PATH, _had_backup, _backup_bytes)


func _restore_single_save_file(path: String, had_file: bool, bytes: PackedByteArray) -> void:
	var absolute := ProjectSettings.globalize_path(path)
	if not had_file:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(absolute)
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_buffer(bytes)
		file.close()


func _delete_save_files() -> void:
	for path in [SAVE_PATH, SAVE_BACKUP_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
