extends SceneTree

const BattleScene := preload("res://scenes/battlescene.tscn")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var battle := BattleScene.instantiate()
	var card := {
		"id": 900655,
		"catalog_id": 655,
		"name": "Dual Test",
		"battle_attack": 101,
		"type_colors": ["red", "yellow"],
		"primary_color": "red",
		"secondary_color": "yellow",
		"is_multicolor": true,
	}
	var both_counts := {"red": 3, "blue": 0, "green": 0, "yellow": 4}
	var matched: Array = battle.call("_matched_colors_for_card", card, both_counts)
	_expect(matched.size() == 2 and matched.has("red") and matched.has("yellow"), "Dual card did not match both colors.")
	_expect(int(battle.call("_card_attack_for_matched_colors", card, matched)) == 101, "Both-color match did not use full ATK once.")
	var yellow_enemy := {"weakness": 4}
	_expect(str(battle.call("_feedback_color_for_card", card, matched, both_counts, yellow_enemy)) == "yellow", "Weakness-effective feedback color was not selected.")
	var red_counts := {"red": 3, "blue": 0, "green": 0, "yellow": 0}
	var red_matched: Array = battle.call("_matched_colors_for_card", card, red_counts)
	_expect(red_matched.size() == 1 and red_matched.has("red"), "Single-color match did not isolate red.")
	_expect(int(battle.call("_card_attack_for_matched_colors", card, red_matched)) == 51, "Single-color match did not use half ATK contribution.")
	var party_node := Sprite2D.new()
	party_node.visible = true
	var slot_nodes: Array[Sprite2D] = [party_node]
	battle.set("party_slot_cards", [card])
	battle.set("party_slot_nodes", slot_nodes)
	var red_slots: Array = battle.call("_party_slots_for_color", "red")
	var yellow_slots: Array = battle.call("_party_slots_for_color", "yellow")
	_expect(red_slots.has(0) and yellow_slots.has(0), "Party slot lookup did not accept either dual color.")
	party_node.queue_free()
	battle.queue_free()
	await process_frame
	_finish("MULTICOLOR_BATTLE_RESOLUTION_SMOKE_OK", "MULTICOLOR_BATTLE_RESOLUTION_SMOKE_FAIL")


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _finish(ok_marker: String, fail_marker: String) -> void:
	if _failures.is_empty():
		print(ok_marker)
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print(fail_marker)
	quit(1)
