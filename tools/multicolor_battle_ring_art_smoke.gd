extends SceneTree

const BattleScript := preload("res://scripts/battle_scene.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var battle := BattleScript.new()
	var party_unit := Sprite2D.new()
	party_unit.visible = true
	party_unit.texture = load("res://ref/sprites/unit_657.png") as Texture2D
	var ring := Sprite2D.new()
	var slot_nodes: Array[Sprite2D] = [party_unit]
	var slot_rings: Array[Sprite2D] = [ring]
	battle.set("party_slot_nodes", slot_nodes)
	battle.set("party_slot_rings", slot_rings)
	battle.set("party_slot_cards", [])
	battle.set("party_ring_texture_by_color", _single_ring_texture_cache())
	battle.set("party_ring_rotation_by_color", {
		"red": -PI * 0.5,
		"blue": 0.0,
		"green": -PI * 0.5,
		"yellow": -PI * 0.5,
	})

	var specs := [
		{"catalog_id": 657, "colors": ["red", "blue"], "key": "red_blue", "region": Rect2(4, 168, 55, 155), "rotation": -PI * 0.5},
		{"catalog_id": 681, "colors": ["green", "red"], "key": "green_red", "region": Rect2(223, 264, 55, 155), "rotation": -PI * 0.5},
		{"catalog_id": 709, "colors": ["red", "yellow"], "key": "red_yellow", "region": Rect2(440, 322, 55, 154), "rotation": -PI * 0.5},
		{"catalog_id": 683, "colors": ["green", "blue"], "key": "green_blue", "region": Rect2(440, 481, 55, 155), "rotation": -PI * 0.5},
		{"catalog_id": 697, "colors": ["blue", "yellow"], "key": "blue_yellow", "region": Rect2(439, 640, 56, 155), "rotation": -PI * 0.5},
		{"catalog_id": 699, "colors": ["green", "yellow"], "key": "green_yellow", "region": Rect2(63, 264, 155, 55), "rotation": 0.0},
	]
	for spec in specs:
		_check_dual_ring_spec(battle, party_unit, ring, spec as Dictionary)

	_check_color_rectangles_stay_hidden(battle, party_unit)
	_finish("MULTICOLOR_BATTLE_RING_ART_SMOKE_OK", "MULTICOLOR_BATTLE_RING_ART_SMOKE_FAIL")


func _check_dual_ring_spec(battle: Node, party_unit: Sprite2D, ring: Sprite2D, spec: Dictionary) -> void:
	var catalog_id := int(spec.get("catalog_id", 0))
	var colors: Array = spec.get("colors", [])
	var card := {
		"id": 990000 + catalog_id,
		"catalog_id": catalog_id,
		"asset_id": catalog_id,
		"name": "Battle Ring %d" % catalog_id,
		"color": str(colors[0]),
		"primary_color": str(colors[0]),
		"secondary_color": str(colors[1]),
		"type_colors": colors.duplicate(),
		"is_multicolor": true,
		"battle_attack": 100,
		"battle_health": 100,
	}
	battle.set("party_slot_cards", [card])
	party_unit.visible = true
	battle.call("_apply_party_ring_visual_for_card", 0, card, str(colors[0]))

	var expected_key := str(spec.get("key", ""))
	var ring_key := str(battle.call("_battle_party_ring_key_for_card", card, str(colors[0])))
	_expect(ring_key == expected_key, "Battle ring key mismatch for %d: expected %s got %s." % [catalog_id, expected_key, ring_key])

	var expected_region: Rect2 = spec.get("region", Rect2())
	var expected_rotation := float(spec.get("rotation", 0.0))
	var texture: Texture2D = battle.call("_battle_party_ring_texture_for_key", expected_key, null)
	_expect(texture is AtlasTexture, "Battle dual ring texture for %s should be AtlasTexture." % expected_key)
	if texture is AtlasTexture:
		var atlas := texture as AtlasTexture
		_expect(_rect_close(atlas.region, expected_region), "Battle dual ring crop mismatch for %s." % expected_key)
		_expect(_ring_display_size(atlas.region, expected_rotation).x > _ring_display_size(atlas.region, expected_rotation).y, "Battle dual ring %s should display horizontally." % expected_key)
	_expect(_float_close(float(battle.call("_battle_party_ring_rotation_for_key", expected_key, 99.0)), expected_rotation), "Battle dual ring rotation mismatch for %s." % expected_key)

	_expect(ring.visible, "Rendered battle ring missing for %d." % catalog_id)
	_expect(ring.texture is AtlasTexture, "Rendered battle ring should use atlas dual texture for %d." % catalog_id)
	if ring.texture is AtlasTexture:
		var rendered_atlas := ring.texture as AtlasTexture
		_expect(_rect_close(rendered_atlas.region, expected_region), "Rendered battle ring crop mismatch for %d." % catalog_id)
		_expect(_ring_display_size(rendered_atlas.region, float(ring.rotation)).x > _ring_display_size(rendered_atlas.region, float(ring.rotation)).y, "Rendered battle ring should be horizontal for %d." % catalog_id)
	_expect(_float_close(float(ring.rotation), expected_rotation), "Rendered battle ring rotation mismatch for %d." % catalog_id)


func _check_color_rectangles_stay_hidden(battle: Node, party_unit: Sprite2D) -> void:
	var holder := Node2D.new()
	holder.name = "DualColorBadges"
	holder.visible = true
	party_unit.add_child(holder)
	var dot := Polygon2D.new()
	dot.name = "Color0"
	dot.visible = true
	holder.add_child(dot)
	var card := {"type_colors": ["red", "blue"], "is_multicolor": true}
	battle.call("_sync_party_unit_color_badges", 0, card)
	_expect(not holder.visible, "Battle dual color rectangle holder should stay hidden.")
	_expect(not dot.visible, "Battle dual color rectangle child should stay hidden.")


func _single_ring_texture_cache() -> Dictionary:
	var atlas := load("res://ref/assets/medium/unit.png") as Texture2D
	return {
		"red": _atlas_texture(atlas, Rect2(463, 194, 33, 124)),
		"blue": _atlas_texture(atlas, Rect2(146, 423, 124, 33)),
		"green": _atlas_texture(atlas, Rect2(40, 327, 33, 124)),
		"yellow": _atlas_texture(atlas, Rect2(3, 327, 33, 124)),
	}


func _atlas_texture(atlas: Texture2D, region: Rect2) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = atlas
	texture.region = region
	texture.filter_clip = true
	return texture


func _ring_display_size(region: Rect2, rotation: float) -> Vector2:
	if absf(absf(rotation) - PI * 0.5) < 0.01:
		return Vector2(region.size.y, region.size.x)
	return region.size


func _rect_close(a: Rect2, b: Rect2) -> bool:
	return _float_close(a.position.x, b.position.x) \
		and _float_close(a.position.y, b.position.y) \
		and _float_close(a.size.x, b.size.x) \
		and _float_close(a.size.y, b.size.y)


func _float_close(a: float, b: float) -> bool:
	return absf(a - b) <= 0.01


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
