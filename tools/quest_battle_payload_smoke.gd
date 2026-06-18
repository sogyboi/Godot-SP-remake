extends SceneTree

const BattleSceneScript := preload("res://scripts/battle_scene.gd")
const MonsterCatalogScript := preload("res://scripts/monster_catalog.gd")
const QuestCampaignCatalogScript := preload("res://scripts/quest_campaign_catalog.gd")

const EXPECTED_BACKGROUND := "res://ref/sprites/puzzle_bg_1.png"
const EXPECTED_MONSTER_ID := 1
const EXPECTED_HP := 560
const EXPECTED_DAMAGE := 800
const EXPECTED_STAGE_WAVES := 3
const EXPECTED_FIRST_WAVE_SIZE := 1
const EXPECTED_GOBLIN_INTRO_QUOTE_COUNT := 6

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_check_monster_catalog()
	var config := _check_quest_config()
	await _check_battle_handoff(config)

	if _failures.is_empty():
		print("QUEST_BATTLE_PAYLOAD_SMOKE_OK")
		quit(0)
		return

	for failure in _failures:
		push_error(failure)
	quit(1)


func _check_monster_catalog() -> void:
	var catalog := MonsterCatalogScript.new()
	var goblin := catalog.build_battle_enemy(EXPECTED_MONSTER_ID)
	if goblin.is_empty():
		_failures.append("MonsterCatalog could not load monster id %d." % EXPECTED_MONSTER_ID)
		return
	_expect_int(goblin, "max_health", EXPECTED_HP, "MonsterCatalog goblin max_health")
	_expect_int(goblin, "damage", EXPECTED_DAMAGE, "MonsterCatalog goblin damage")
	_expect_quote_count(goblin, "intro_quotes", EXPECTED_GOBLIN_INTRO_QUOTE_COUNT, "MonsterCatalog goblin intro quote variants")


func _check_quest_config() -> Dictionary:
	var config := QuestCampaignCatalogScript.build_battle_config("land1", 1, 0, 1, true)
	if config.is_empty():
		_failures.append("QuestCampaignCatalog returned an empty config for Windy Forest stage 1.")
		return {}
	_expect_string(config, "background_path", EXPECTED_BACKGROUND, "Windy Forest stage 1 background")
	_expect_int(config, "boss_stage_index", -1, "Windy Forest stage 1 boss_stage_index")
	var expected_stamina := QuestCampaignCatalogScript.stage_stamina_cost("land1", 1, 0, 1)
	_expect_int(config, "stamina_cost", expected_stamina, "Windy Forest stage 1 stamina_cost")
	var entry_cost := _as_dictionary(config.get("entry_cost", {}))
	_expect_string(entry_cost, "resource_id", "quest", "Windy Forest stage 1 entry resource")
	_expect_int(entry_cost, "amount", expected_stamina, "Windy Forest stage 1 entry amount")
	_expect_string(entry_cost, "label", "EN %d" % expected_stamina, "Windy Forest stage 1 entry label")
	_check_stage_payloads(config.get("stages", []), "QuestCampaignCatalog")
	var boss_config := QuestCampaignCatalogScript.build_battle_config("land1", 1, 0, QuestCampaignCatalogScript.boss_stage_number(), true)
	_expect_int(boss_config, "boss_stage_index", 4, "Windy Forest boss stage boss_stage_index")
	return config


func _check_battle_handoff(config: Dictionary) -> void:
	if config.is_empty():
		return

	var battle := BattleSceneScript.new()
	battle.set("battle_background_path", str(config.get("background_path", "")))
	battle.set("boss_stage_index", int(config.get("boss_stage_index", -1)))
	battle.set("battle_stages", config.get("stages", []).duplicate(true) if config.get("stages", []) is Array else [])

	_expect_string(battle.get("battle_background_path"), "", EXPECTED_BACKGROUND, "BattleScene background handoff")
	_expect_int({"boss_stage_index": battle.get("boss_stage_index")}, "boss_stage_index", -1, "BattleScene non-boss stage index")
	_check_stage_payloads(battle.get("battle_stages"), "BattleScene")
	_check_battle_quote_helpers(battle)

	battle.free()
	await _drain_frames(2)


func _check_stage_payloads(stages_variant: Variant, label: String) -> void:
	if stages_variant is not Array:
		_failures.append("%s stages payload is not an Array." % label)
		return
	var stages := stages_variant as Array
	if stages.size() != EXPECTED_STAGE_WAVES:
		_failures.append("%s expected %d recovered encounter waves but got %d." % [label, EXPECTED_STAGE_WAVES, stages.size()])
		return
	var first_wave: Variant = stages[0]
	if first_wave is not Array:
		_failures.append("%s first wave is not an Array." % label)
		return
	var enemies := first_wave as Array
	if enemies.size() != EXPECTED_FIRST_WAVE_SIZE:
		_failures.append("%s first wave expected %d goblin but got %d." % [label, EXPECTED_FIRST_WAVE_SIZE, enemies.size()])
		return
	for index in enemies.size():
		var enemy: Variant = enemies[index]
		if enemy is not Dictionary:
			_failures.append("%s first wave enemy %d is not a Dictionary." % [label, index])
			continue
		var enemy_dict := enemy as Dictionary
		_expect_int(enemy_dict, "monster_id", EXPECTED_MONSTER_ID, "%s enemy %d monster_id" % [label, index])
		_expect_int(enemy_dict, "max_health", EXPECTED_HP, "%s enemy %d max_health" % [label, index])
		_expect_int(enemy_dict, "raw_health", EXPECTED_HP, "%s enemy %d raw_health" % [label, index])
		_expect_int(enemy_dict, "damage", EXPECTED_DAMAGE, "%s enemy %d damage" % [label, index])
		_expect_int(enemy_dict, "raw_damage", EXPECTED_DAMAGE, "%s enemy %d raw_damage" % [label, index])
		_expect_quote_count(enemy_dict, "intro_quotes", EXPECTED_GOBLIN_INTRO_QUOTE_COUNT, "%s enemy %d intro quote variants" % [label, index])


func _drain_frames(count: int) -> void:
	for _frame_index in range(count):
		await process_frame


func _check_battle_quote_helpers(battle: Node) -> void:
	var goblin := {
		"name": "Goblin",
		"alive": true,
		"intro_quote": "A",
		"intro_quotes": ["A", "B"],
	}
	var no_quote := {
		"name": "Goblin Warrior",
		"alive": true,
		"intro_quote": "",
	}
	var boss := {
		"name": "Wolfman",
		"alive": true,
		"is_boss": true,
		"intro_quote": "Boss bark",
	}
	var quotes_variant: Variant = battle.call("_enemy_intro_quotes", goblin)
	if quotes_variant is not Array:
		_failures.append("BattleScene _enemy_intro_quotes did not return an Array.")
		return
	var quotes := quotes_variant as Array
	if quotes.size() != 2:
		_failures.append("BattleScene _enemy_intro_quotes expected 2 deduped quotes but got %d." % quotes.size())
	var random_quote := String(battle.call("_random_enemy_intro_quote", goblin))
	if not ["A", "B"].has(random_quote):
		_failures.append("BattleScene random intro quote returned unexpected value '%s'." % random_quote)
	var test_enemies: Array[Dictionary] = [goblin, no_quote, boss]
	battle.set("enemies", test_enemies)
	var chosen_index := int(battle.call("_stage_quote_enemy_index", false, true))
	if chosen_index == 1 or chosen_index < 0:
		_failures.append("BattleScene quote picker chose a non-speaking enemy index %d." % chosen_index)
	var boss_index := int(battle.call("_stage_quote_enemy_index", true, true))
	if boss_index != 2:
		_failures.append("BattleScene boss-preferred quote picker expected index 2 but got %d." % boss_index)


func _expect_int(source: Dictionary, key: String, expected: int, label: String) -> void:
	var actual := int(source.get(key, -999999))
	if actual != expected:
		_failures.append("%s expected %d but got %d." % [label, expected, actual])


func _expect_string(source: Variant, key: String, expected: String, label: String) -> void:
	var actual := ""
	if source is Dictionary:
		actual = str((source as Dictionary).get(key, ""))
	else:
		actual = str(source)
	if actual != expected:
		_failures.append("%s expected %s but got %s." % [label, expected, actual])


func _expect_quote_count(source: Dictionary, key: String, expected: int, label: String) -> void:
	var quotes_variant: Variant = source.get(key, [])
	if quotes_variant is not Array:
		_failures.append("%s expected an Array but got %s." % [label, typeof(quotes_variant)])
		return
	var quotes := quotes_variant as Array
	if quotes.size() != expected:
		_failures.append("%s expected %d entries but got %d." % [label, expected, quotes.size()])


func _as_dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}
