extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")
const QuestCampaignCatalogScript := preload("res://scripts/quest_campaign_catalog.gd")
const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")

const EMBLEM_STAGE := {"land": "land1", "location": 2, "dungeon": 0, "stage": 6}
const HIDDEN_SYSTEM_PATHS := [
	"res://data/attendance_calendar_events.json",
	"res://data/battle_mode_config.json",
	"res://data/economy_balance.json",
	"res://data/event_banner_definitions.json",
	"res://data/hellboss_encounter_catalog.json",
	"res://data/hellgate_gate_catalog.json",
	"res://data/og_event_banner_list.json",
	"res://data/world_boss_raid_catalog.json",
]

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var state := await _create_clean_state()
	_check_fresh_profile(state)
	_check_campaign_placement()
	_check_first_clear_and_repeat_grant(state)
	await _check_emblem_menu_shard_chest(state)
	_check_non_campaign_boundary()
	await _dispose_game_state(state)

	if _failures.is_empty():
		print("EMBLEM_REWARD_READINESS_SMOKE_OK")
		quit(0)
		return

	for failure in _failures:
		push_error(failure)
	quit(1)


func _check_fresh_profile(state: Node) -> void:
	var profile: Dictionary = state.get_player_profile_snapshot()
	_expect(_safe_int(profile.get("emblem_shard", -1), -1) == 0, "Fresh profile should start with emblem_shard = 0.")


func _check_campaign_placement() -> void:
	var expected_stage_ids := _recovered_emblem_stage_ids()
	_expect(not expected_stage_ids.is_empty(), "Recovered campaign emblem stages should be discoverable from wiki overrides.")
	for stage_id_variant: Variant in expected_stage_ids:
		var parts := _stage_parts_from_id(str(stage_id_variant))
		var config: Dictionary = QuestCampaignCatalogScript.build_battle_config(
			str(parts.get("land", "")),
			_safe_int(parts.get("location", 0), 0),
			_safe_int(parts.get("dungeon", 0), 0),
			_safe_int(parts.get("stage", 0), 0),
			true
		)
		var clear_rows := _array_from(_dict_from(config.get("rewards", {})).get("clear_bonus_rows", []))
		_expect(_emblem_shard_rows(clear_rows).size() == 1, "%s should expose exactly one emblem_shard clear-bonus row." % str(stage_id_variant))
		_expect(_emblem_shard_rows(_array_from(_dict_from(config.get("rewards", {})).get("repeatable_rows", []))).is_empty(), "%s should not expose emblem_shard in repeatable rows." % str(stage_id_variant))
	var non_emblem_config: Dictionary = QuestCampaignCatalogScript.build_battle_config("land1", 1, 0, 1, true)
	_expect(_emblem_shard_rows(_array_from(_dict_from(non_emblem_config.get("rewards", {})).get("clear_bonus_rows", []))).is_empty(), "Non-emblem campaign stage should not expose emblem_shard.")


func _check_first_clear_and_repeat_grant(state: Node) -> void:
	var config: Dictionary = QuestCampaignCatalogScript.build_battle_config(
		str(EMBLEM_STAGE["land"]),
		_safe_int(EMBLEM_STAGE["location"], 0),
		_safe_int(EMBLEM_STAGE["dungeon"], 0),
		_safe_int(EMBLEM_STAGE["stage"], 0),
		true
	)
	var rewards: Dictionary = _dict_from(config.get("rewards", {}))
	var first_result: Dictionary = state.commit_battle_victory_rewards(config, rewards, 0, 0, false, 0)
	var first_grants := _emblem_shard_rows(_array_from(first_result.get("granted_rewards", [])))
	_expect(first_grants.size() == 1, "First emblem stage clear should grant one emblem_shard.")
	_expect(_safe_int(state.get_player_profile_snapshot().get("emblem_shard", 0), 0) == 1, "First clear should increment emblem_shard to 1.")
	var repeat_result: Dictionary = state.commit_battle_victory_rewards(config, rewards, 0, 0, false, 0)
	_expect(_emblem_shard_rows(_array_from(repeat_result.get("granted_rewards", []))).is_empty(), "Repeat emblem stage clear should not grant another emblem_shard.")
	_expect(_safe_int(state.get_player_profile_snapshot().get("emblem_shard", 0), 0) == 1, "Repeat clear should not increment emblem_shard.")


func _check_emblem_menu_shard_chest(state: Node) -> void:
	var profile: Dictionary = state.get_player_profile_snapshot()
	profile["emblem_shard"] = 10
	profile["gold_ticket"] = 3
	profile["platinum_ticket"] = 2
	profile["emblem_levels"] = [1, 1, 1, 1, 1, 1]
	profile["emblem_locked_slots"] = [true, false, false, false, false, false]
	state.set("player_profile", profile)
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	menu.call("_show_screen", "emblem", false)
	await process_frame
	_check_emblem_menu_visual_layout(menu)
	menu.call("_open_emblem_shard_chest")
	await process_frame
	var after: Dictionary = state.get_player_profile_snapshot()
	_expect(_safe_int(after.get("emblem_shard", 0), 0) == 0, "Shard chest should consume 10 emblem_shard.")
	_expect(_safe_int(after.get("gold_ticket", 0), 0) == 3, "Shard chest should not consume gold_ticket.")
	_expect(_safe_int(after.get("platinum_ticket", 0), 0) == 2, "Shard chest should not consume platinum_ticket.")
	var levels := _array_from(after.get("emblem_levels", []))
	_expect(_sum_ints(levels) == 7, "Shard chest should add one emblem level.")
	_expect(_safe_int(levels[0], 0) == 1, "Shard chest should respect locked emblem slots.")
	if is_instance_valid(menu):
		menu.queue_free()
	await process_frame


func _check_emblem_menu_visual_layout(menu: Node) -> void:
	var cell := menu.get_node_or_null("Canvas/ContentLayer/Screens/EmblemMenu/RecoveredLayout/Scroll/Content/GridPanel/EmblemCell0") as Control
	_expect(cell != null, "Emblem menu should render emblem cell 1.")
	if cell == null:
		return
	var icon := cell.get_node_or_null("Icon") as Control
	var level := cell.get_node_or_null("Level") as Control
	_expect(icon != null and level != null, "Emblem cell should render icon and level label.")
	if icon == null or level == null:
		return
	var icon_rect := icon.get_global_rect()
	var level_rect := level.get_global_rect()
	_expect(icon_rect.end.y <= level_rect.position.y + 2.0, "Emblem level label should not be hidden under emblem art.")


func _check_non_campaign_boundary() -> void:
	for path_variant: Variant in HIDDEN_SYSTEM_PATHS:
		var path := str(path_variant)
		var payload := _read_json(path)
		_expect(not _value_has_grant_kind(payload, "emblem_shard"), "%s should not grant emblem_shard." % path)


func _recovered_emblem_stage_ids() -> Array[String]:
	var payload := _read_json("res://data/quest/wiki_stage_overrides.json")
	var overrides := _dict_from(payload.get("overrides", {}))
	var stage_ids: Array[String] = []
	for key_variant: Variant in overrides.keys():
		var stage_id := str(key_variant)
		var row := _dict_from(overrides.get(stage_id, {}))
		var rewards_text := str(row.get("rewards_text", "")).to_lower()
		if rewards_text.contains("sky emblem") or rewards_text.contains("red emblem") or rewards_text.contains("violet emblem"):
			stage_ids.append(stage_id)
	return stage_ids


func _stage_parts_from_id(stage_id: String) -> Dictionary:
	var regex := RegEx.new()
	regex.compile("^(land\\d+)_loc(\\d+)_dun(\\d+)_stage(\\d+)$")
	var found := regex.search(stage_id)
	if found == null:
		return {}
	return {
		"land": found.get_string(1),
		"location": _safe_int(found.get_string(2), 0),
		"dungeon": _safe_int(found.get_string(3), 1) - 1,
		"stage": _safe_int(found.get_string(4), 0),
	}


func _emblem_shard_rows(rows: Array) -> Array[Dictionary]:
	var matches: Array[Dictionary] = []
	for row_variant: Variant in rows:
		var row := _dict_from(row_variant)
		if str(row.get("grant_kind", "")) == "emblem_shard":
			matches.append(row)
	return matches


func _value_has_grant_kind(value: Variant, grant_kind: String) -> bool:
	if value is Dictionary:
		var dict := value as Dictionary
		if str(dict.get("grant_kind", "")) == grant_kind:
			return true
		for key_variant: Variant in dict.keys():
			if _value_has_grant_kind(dict.get(key_variant), grant_kind):
				return true
	elif value is Array:
		for item: Variant in value:
			if _value_has_grant_kind(item, grant_kind):
				return true
	return false


func _read_json(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return (parsed as Dictionary) if parsed is Dictionary else {}


func _create_clean_state() -> Node:
	await _dispose_existing_game_state()
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta("codex_disable_persistence", true)
	root.add_child(state)
	await process_frame
	await process_frame
	if state.has_method("reset_session_from_seed"):
		state.reset_session_from_seed()
		await process_frame
		await process_frame
	state.set_meta("codex_disable_persistence", true)
	return state


func _dispose_existing_game_state() -> void:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.queue_free()
		await process_frame
		await process_frame


func _dispose_game_state(state: Node) -> void:
	if state != null and is_instance_valid(state):
		state.queue_free()
		await process_frame
		await process_frame


func _array_from(value: Variant) -> Array:
	return (value as Array) if value is Array else []


func _dict_from(value: Variant) -> Dictionary:
	return (value as Dictionary) if value is Dictionary else {}


func _sum_ints(values: Array) -> int:
	var total := 0
	for value: Variant in values:
		total += _safe_int(value, 0)
	return total


func _safe_int(value: Variant, fallback: int = 0) -> int:
	if value == null:
		return fallback
	match typeof(value):
		TYPE_INT:
			return int(value)
		TYPE_FLOAT:
			return int(value)
		TYPE_STRING, TYPE_STRING_NAME:
			var text := str(value).strip_edges()
			return int(text) if text.is_valid_int() else fallback
		_:
			return fallback


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_fail(message)


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)
