extends SceneTree

const BattleScene := preload("res://scenes/battlescene.tscn")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var battle := BattleScene.instantiate()
	var dual_card := {
		"id": 900657,
		"catalog_id": 657,
		"name": "Dual Color Change Test",
		"color": "red",
		"type_colors": ["red", "blue"],
		"primary_color": "red",
		"secondary_color": "blue",
		"is_multicolor": true,
	}
	var definition: Dictionary = battle.call("_active_skill_definition_for_id", 1, dual_card)
	_expect(str(definition.get("family", "")) == "color_change_disabled", "Dual Color Change did not return disabled family.")
	_expect(bool(definition.get("disabled", false)), "Dual Color Change definition was not disabled.")
	_expect(str(battle.call("_active_skill_detail_text", definition)).contains("unavailable"), "Disabled Color Change detail text was not clear.")
	var used := bool(battle.call("_use_active_skill_color_change", dual_card, 3))
	_expect(not used, "Dual Color Change use path did not fail gracefully.")
	battle.queue_free()
	await process_frame
	_finish("MULTICOLOR_COLOR_CHANGE_IMMUNITY_SMOKE_OK", "MULTICOLOR_COLOR_CHANGE_IMMUNITY_SMOKE_FAIL")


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
