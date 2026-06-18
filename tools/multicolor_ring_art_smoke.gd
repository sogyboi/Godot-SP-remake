extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := _create_isolated_game_state()
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(6)
	_check_card_art(menu, 655, "res://ref/sprites/card_frame_hero_chaser_m.png", "class_text_chaser.png", "uicard_chaser.png")
	_check_card_art(menu, 657, "res://ref/sprites/card_frame_hero_fighter_m.png", "class_text_fighter.png", "uicard_fighter.png")
	_check_card_art(menu, 681, "res://ref/sprites/card_frame_hero_guardian_m.png", "class_text_guardian.png", "uicard_guardian.png")
	_check_card_art(menu, 683, "res://ref/sprites/card_frame_hero_bishop_m.png", "class_text_bishop.png", "uicard_bishop.png")
	_check_card_art(menu, 697, "res://ref/sprites/card_frame_hero_hermit_m.png", "class_text_hermit.png", "uicard_hermit.png")
	_check_card_art(menu, 699, "res://ref/sprites/card_frame_troop_m.png", "class_text_common.png", "uicard_knight.png")
	_check_party_ring_art(menu, 657, "red_blue", Rect2(4, 168, 55, 155), -PI * 0.5, "shadow_glow_fighter.png")
	_check_party_ring_art(menu, 681, "green_red", Rect2(223, 264, 55, 155), -PI * 0.5, "shadow_glow_guardian.png")
	_check_party_ring_art(menu, 709, "red_yellow", Rect2(440, 322, 55, 154), -PI * 0.5, "shadow_glow_chaser.png")
	_check_party_ring_art(menu, 683, "green_blue", Rect2(440, 481, 55, 155), -PI * 0.5, "shadow_glow_bishop.png")
	_check_party_ring_art(menu, 697, "blue_yellow", Rect2(439, 640, 56, 155), -PI * 0.5, "shadow_glow_hermit.png")
	_check_party_ring_art(menu, 699, "green_yellow", Rect2(63, 264, 155, 55), 0.0, "shadow_glow_knight.png")
	var dual_card: Dictionary = menu.call("_find_catalog_card_by_id", 657)
	var keys: Array = menu.call("_card_filter_type_keys", dual_card)
	_expect(keys.has("dual") and keys.has("warrior") and keys.has("mage"), "Dual filter keys missing for red+blue card.")
	if is_instance_valid(menu):
		menu.queue_free()
	if is_instance_valid(game_state):
		game_state.queue_free()
	await _settle_frames(2)
	_finish("MULTICOLOR_RING_ART_SMOKE_OK", "MULTICOLOR_RING_ART_SMOKE_FAIL")


func _check_card_art(menu: Node, catalog_id: int, frame_path: String, text_frame: String, mark_frame: String) -> void:
	var card: Dictionary = menu.call("_find_catalog_card_by_id", catalog_id)
	_expect(not card.is_empty(), "Missing catalog card %d." % catalog_id)
	_expect(str(menu.call("_card_type_frame_texture_path", card)) == frame_path, "Frame path mismatch for %d." % catalog_id)
	_expect(str(menu.call("_popup_role_frame_name", card)) == text_frame, "Class text mismatch for %d." % catalog_id)
	_expect(str(menu.call("_card_class_mark_frame", card)) == mark_frame, "Class mark mismatch for %d." % catalog_id)
	_check_rendered_card_badge(menu, catalog_id, frame_path, mark_frame)


func _check_rendered_card_badge(menu: Node, catalog_id: int, _expected_frame_path: String, _expected_mark_frame: String) -> void:
	var card: Dictionary = menu.call("_find_catalog_card_by_id", catalog_id)
	_expect(not card.is_empty(), "Missing render card %d." % catalog_id)
	card["id"] = 990000 + catalog_id
	var slot := menu.get_node_or_null("Canvas/ContentLayer/Screens/CardMenu/CardGrid/CardSlot0") as Control
	_expect(slot != null, "Card slot unavailable for rendered badge check.")
	if slot == null:
		return
	menu.call("_render_card_slot", slot, card)
	var decor := slot.get_node_or_null("Decor") as Control
	var frame: TextureRect = null
	var badge: TextureRect = null
	if decor != null:
		frame = decor.get_node_or_null("CardtypeFrame") as TextureRect
		badge = decor.get_node_or_null("ClassMarkBadge") as TextureRect
	_expect(decor != null and frame != null and frame.visible, "Card type frame was not rendered inside card decor for %d." % catalog_id)
	if frame != null:
		_expect(frame.texture != null, "Card type frame texture missing for %d." % catalog_id)
		_expect(_float_close(float(frame.rotation), 0.0), "Card type frame should not be rotated for %d." % catalog_id)
		_expect(frame.texture != null and frame.texture.get_width() == 312 and frame.texture.get_height() == 412, "Card type frame should use portrait medium OG art for %d." % catalog_id)
	_expect(decor != null and (badge == null or not badge.visible), "Class mark overlay badge should stay hidden because the OG frame already includes it for %d." % catalog_id)
	if badge != null:
		_expect(not badge.visible, "Class mark overlay badge should be invisible for %d." % catalog_id)
	var legacy_mark := slot.get_node_or_null("ClassMark") as CanvasItem
	_expect(legacy_mark == null or not legacy_mark.visible, "Legacy class mark sibling should stay hidden for fitted cards.")
	var color_rects: Control = null
	if decor != null:
		color_rects = decor.get_node_or_null("DualColorBadges") as Control
		_expect(color_rects == null or not color_rects.visible, "Dual rectangle color badges should not be visible on card decor.")


func _check_party_ring_art(menu: Node, catalog_id: int, expected_key: String, expected_region: Rect2, expected_rotation: float, expected_shadow_frame: String) -> void:
	var card: Dictionary = menu.call("_find_catalog_card_by_id", catalog_id)
	_expect(not card.is_empty(), "Missing party ring card %d." % catalog_id)
	if card.is_empty():
		return
	card["id"] = 880000 + catalog_id
	var ring_key := str(menu.call("_party_ring_key_for_card", card, 0))
	_expect(ring_key == expected_key, "Party ring key mismatch for %d: expected %s got %s." % [catalog_id, expected_key, ring_key])
	var texture: Texture2D = menu.call("_party_ring_texture", expected_key)
	_expect(texture is AtlasTexture, "Party ring texture for %s should be an AtlasTexture." % expected_key)
	if texture is AtlasTexture:
		var atlas := texture as AtlasTexture
		_expect(_rect_close(atlas.region, expected_region), "Party ring crop mismatch for %s: expected %s got %s." % [expected_key, str(expected_region), str(atlas.region)])
	var rotation := float(menu.call("_party_ring_rotation_for_key", expected_key))
	_expect(_float_close(rotation, expected_rotation), "Party ring rotation mismatch for %s." % expected_key)
	_expect(_ring_display_size(expected_region, rotation).x > _ring_display_size(expected_region, rotation).y, "Party ring %s should render horizontally." % expected_key)

	var slot := menu.get_node_or_null("Canvas/ContentLayer/Screens/PartyMenu/PartySlots/PartySlot0") as Control
	_expect(slot != null, "Party slot unavailable for ring check.")
	if slot == null:
		return
	menu.call("_update_party_slot_visual", slot, 0, card, true)
	var ring := slot.get_node_or_null("VisualRoot/RingSprite") as Sprite2D
	_expect(ring != null and ring.visible, "RingSprite was not visible for %d." % catalog_id)
	if ring != null:
		_expect(_float_close(float(ring.rotation), expected_rotation), "Rendered RingSprite rotation mismatch for %d." % catalog_id)
		_expect(ring.texture is AtlasTexture, "Rendered RingSprite should use the dual atlas texture for %d." % catalog_id)
		if ring.texture is AtlasTexture:
			var rendered_atlas := ring.texture as AtlasTexture
			_expect(_rect_close(rendered_atlas.region, expected_region), "Rendered RingSprite crop mismatch for %d." % catalog_id)
			_expect(_ring_display_size(rendered_atlas.region, float(ring.rotation)).x > _ring_display_size(rendered_atlas.region, float(ring.rotation)).y, "Rendered RingSprite should be horizontal for %d." % catalog_id)
	var shadow := slot.get_node_or_null("VisualRoot/ShadowSprite") as Sprite2D
	_expect(shadow != null and shadow.visible, "Selected ShadowSprite was not visible for %d." % catalog_id)
	if shadow != null:
		var expected_shadow: Texture2D = menu.call("_frame_texture", "unit", expected_shadow_frame)
		_expect(shadow.texture == expected_shadow, "Selected dual shadow mismatch for %d." % catalog_id)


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


func _create_isolated_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.queue_free()
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta("codex_disable_persistence", true)
	root.add_child(game_state)
	return game_state


func _settle_frames(count: int) -> void:
	for _i in range(count):
		await process_frame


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
