extends SceneTree

const BattleScene := preload("res://scenes/battlescene.tscn")

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var battle := BattleScene.instantiate()
	root.add_child(battle)
	await process_frame
	await process_frame

	var card := {
		"id": 9001,
		"catalog_id": 237,
		"asset_id": 237,
		"name": "Smoke Leona",
		"rarity": "R",
		"atk": 88,
		"hp": 420,
	}
	var card_grant := {
		"grant_kind": "random_card",
		"label": "Smoke Leona",
		"amount": 1,
		"source": "repeatable",
		"catalog_id": 237,
		"card": card.duplicate(true),
	}
	var card_drop_placeholder := {
		"grant_kind": "random_card",
		"label": "Possible Card Drop (35%)",
		"amount": 1,
		"source": "repeatable",
		"preview_type_id": 12,
	}
	var gold_reward := {
		"grant_kind": "profile_counter",
		"profile_key": "gold",
		"label": "Gold",
		"amount": 188,
		"source": "repeatable",
	}
	var wine_reward := {
		"grant_kind": "profile_counter",
		"profile_key": "wine",
		"label": "Wine",
		"amount": 1,
		"source": "perfect_bonus",
	}

	battle.set("battle_state", 3)
	battle.set("end_reward_exp", 7)
	battle.set("end_reward_gold", 9)
	battle.set("reward_card_data", {})
	var granted_rewards: Array[Dictionary] = [card_grant, gold_reward, wine_reward]
	var treasure_placeholders: Array[Dictionary] = [card_drop_placeholder]
	battle.set("end_granted_rewards", granted_rewards)
	battle.set("pending_treasures", treasure_placeholders)
	battle.set("opened_treasures", treasure_placeholders.duplicate(true))
	var granted_debug: Array = battle.get("end_granted_rewards")
	var pending_debug: Array = battle.get("pending_treasures")
	_expect(granted_debug.size() == 3, "Smoke setup failed to seed granted rewards: %s" % str(granted_debug))
	_expect(pending_debug.size() == 1, "Smoke setup failed to seed pending treasures: %s" % str(pending_debug))

	var steps: Array = battle.call("_battle_reward_sequence_steps")
	_expect(_steps_include_card(steps, "Smoke Leona"), "Concrete random-card grant did not stay in the card reveal steps: %s" % str(steps))
	_expect(not _steps_include_chest_label(steps, "Possible Card Drop"), "Chance-gated card placeholder leaked into chest reward steps: %s" % str(steps))
	_expect(_steps_include_chest_label(steps, "Gold"), "Gold reward was incorrectly removed from chest reward steps: %s" % str(steps))
	_expect(_steps_include_chest_label(steps, "Wine"), "Wine reward was incorrectly removed from chest reward steps: %s" % str(steps))

	battle.call("_refresh_end_reward_text", true)
	var reward_list := battle.get("end_screen_reward_list_label") as Label
	if reward_list == null:
		_fail("Battle reward list label was not created.")
	else:
		_expect(not reward_list.text.contains("Possible Card Drop"), "End-screen reward text still showed chance-gated card placeholder.")
		_expect(reward_list.text.contains("Gold"), "End-screen reward text lost Gold: %s" % reward_list.text)
		_expect(reward_list.text.contains("Wine"), "End-screen reward text lost Wine: %s" % reward_list.text)

	battle.queue_free()
	await process_frame

	if _failures.is_empty():
		print("BATTLE_CARD_DROP_PLACEHOLDER_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	quit(1)


func _steps_include_card(steps: Array, card_name: String) -> bool:
	for step_variant in steps:
		if step_variant is not Dictionary:
			continue
		var step := step_variant as Dictionary
		if str(step.get("reveal_kind", "")) != "card":
			continue
		var card := step.get("card", {}) as Dictionary
		if str(card.get("name", "")) == card_name:
			return true
	return false


func _steps_include_chest_label(steps: Array, label: String) -> bool:
	for step_variant in steps:
		if step_variant is not Dictionary:
			continue
		var step := step_variant as Dictionary
		if str(step.get("reveal_kind", "")) != "chest":
			continue
		var reward := step.get("reward", {}) as Dictionary
		if str(reward.get("label", "")) == label:
			return true
	return false


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_fail(message)


func _fail(message: String) -> void:
	if _failures.has(message):
		return
	_failures.append(message)
