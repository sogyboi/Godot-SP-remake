extends SceneTree

const BattleSceneScript = preload("res://scripts/battle_scene.gd")

var _failures: Array[String] = []


func _init() -> void:
	_run()


func _run() -> void:
	var battle := BattleSceneScript.new()
	_check_number_text_detection(battle)
	_check_digit_textures(battle)
	_check_popup_composition(battle)
	_check_combat_text_lanes(battle)
	_check_party_damage_preview_labels(battle)
	battle.free()

	if _failures.is_empty():
		print("COMBAT_NUMBER_POPUP_SMOKE_OK")
		quit(0)
		return

	for failure in _failures:
		push_error(failure)
	quit(1)


func _check_number_text_detection(battle: Node) -> void:
	_expect(battle._combat_number_text_is_supported("-1234"), "negative damage text should use combat number overlay")
	_expect(battle._combat_number_text_is_supported("+88"), "positive heal text should use combat number overlay")
	_expect(battle._combat_number_text_is_supported("0"), "zero text should use combat number overlay")
	_expect(not battle._combat_number_text_is_supported("BOMB 2"), "mixed callout text should stay on the label path")


func _check_digit_textures(battle: Node) -> void:
	var frame_defs: Dictionary = battle._combat_number_frame_defs()
	for character in ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "+", "-"]:
		var frame_name: String = battle._combat_number_frame_name_for_character(character)
		var texture: Texture2D = battle._combat_number_texture(frame_name)
		if texture == null:
			_fail("%s did not resolve to a combat number texture" % frame_name)
			continue
		var frame_data: Dictionary = frame_defs.get(frame_name, {})
		var original_size: Dictionary = frame_data.get("original_size", {})
		var texture_size: Vector2 = texture.get_size()
		_expect(int(texture_size.x) == int(original_size.get("w", 0)), "%s width was %s, expected %s" % [frame_name, texture_size.x, original_size.get("w", 0)])
		_expect(int(texture_size.y) == int(original_size.get("h", 0)), "%s height was %s, expected %s" % [frame_name, texture_size.y, original_size.get("h", 0)])


func _check_popup_composition(battle: Node) -> void:
	var popup := battle._build_combat_number_popup("-1234", Color(1.0, 0.35, 0.2, 1.0), 44) as Node2D
	if popup == null:
		_fail("combat number popup did not build")
		return
	_expect(popup.get_child_count() == 5, "damage popup should create one sprite per sign/digit")
	var popup_size: Vector2 = popup.get_meta("combat_number_size", Vector2.ZERO)
	_expect(popup_size.x > 0.0 and popup_size.y > 0.0, "damage popup did not publish a usable layout size")
	popup.free()


func _check_combat_text_lanes(battle: Node) -> void:
	_expect(battle._combat_text_lane_for_position(Vector2.ZERO, "party") == "party", "explicit party lane should be preserved")
	_expect(battle._combat_text_lane_for_position(Vector2.ZERO, "enemy") == "enemy", "explicit enemy lane should be preserved")
	_expect(battle._combat_text_z_index("party") > battle._combat_text_z_index("enemy"), "party combat text should render above enemy text")
	_expect(battle._combat_text_z_index("enemy") > battle._combat_text_z_index("board"), "enemy combat text should render above board callouts")


func _check_party_damage_preview_labels(battle: Node) -> void:
	_configure_preview_fixture(battle)
	battle._update_party_damage_preview_labels()
	var labels: Array = battle.party_member_labels
	var red_label := labels[0] as Label
	var blue_label := labels[1] as Label
	_expect(red_label.visible, "red party damage preview label should be visible for a red link")
	_expect(red_label.text == "30", "red party damage preview should match formula damage 30, got %s" % red_label.text)
	_expect(int(red_label.get_meta("predicted_damage", 0)) == 30, "red preview label should publish predicted_damage metadata")
	_expect(not blue_label.visible, "non-matching party damage preview label should stay hidden")
	_expect(battle._party_damage_anchor().y < _party_top_y(battle), "party floating damage anchor should sit above party sprites")
	for label_variant: Variant in labels:
		if label_variant is Label:
			(label_variant as Label).free()
	for sprite_variant: Variant in battle.party_slot_nodes:
		if sprite_variant is Sprite2D:
			(sprite_variant as Sprite2D).free()
	var empty_labels: Array[Label] = []
	var empty_party_nodes: Array[Sprite2D] = []
	battle.party_member_labels = empty_labels
	battle.party_slot_nodes = empty_party_nodes


func _configure_preview_fixture(battle: Node) -> void:
	battle.battle_state = 0
	var selected_path: Array[int] = [0, 1, 2]
	var board_slots: Array[Vector2] = [Vector2(100, 100), Vector2(140, 100), Vector2(180, 100)]
	var slot_tiles: Array = [
		_tile("red", 0),
		_tile("red", 1),
		_tile("red", 2),
	]
	var columns: Array[Array] = [[0], [1], [2]]
	var party_slot_nodes: Array[Sprite2D] = [_party_sprite(Vector2(120, 700)), _party_sprite(Vector2(220, 700))]
	var party_member_labels: Array[Label] = [Label.new(), Label.new()]
	var enemy_nodes: Array[Sprite2D] = []
	var enemies: Array[Dictionary] = []
	battle.selected_path = selected_path
	battle.board_slots = board_slots
	battle.slot_tiles = slot_tiles
	battle.slot_to_column = {0: 0, 1: 1, 2: 2}
	battle.slot_to_row = {0: 0, 1: 0, 2: 0}
	battle.columns = columns
	battle.party_slot_cards = [
		{"name": "Red Tester", "atk": 10, "type_colors": ["red"], "primary_color": "red"},
		{"name": "Blue Tester", "atk": 10, "type_colors": ["blue"], "primary_color": "blue"},
	]
	battle.party_slot_nodes = party_slot_nodes
	battle.party_member_labels = party_member_labels
	battle.enemy_nodes = enemy_nodes
	battle.enemies = enemies


func _tile(kind: String, slot_index: int) -> Dictionary:
	return {
		"kind": kind,
		"slot_index": slot_index,
		"sprite": null,
		"gimmick_type": 0,
		"gimmick_hits_remaining": 0,
		"gimmick_timer": 0,
		"gimmick_blocks_link": false,
		"gimmick_sprite": null,
		"gimmick_label": null,
		"armed": false,
		"source_color": "",
		"special_powered": false,
		"prepared_targets": [],
	}


func _party_sprite(global_position: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.centered = true
	sprite.region_enabled = true
	sprite.region_rect = Rect2(Vector2.ZERO, Vector2(72, 96))
	sprite.global_position = global_position
	sprite.visible = true
	return sprite


func _party_top_y(battle: Node) -> float:
	var top_y := INF
	for sprite_variant: Variant in battle.party_slot_nodes:
		if sprite_variant is not Sprite2D:
			continue
		var rect: Rect2 = battle._sprite_visual_rect(sprite_variant)
		top_y = minf(top_y, rect.position.y)
	return top_y


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	_failures.append(message)
