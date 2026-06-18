extends SceneTree

const CardFaceCropCatalogScript := preload("res://scripts/card_face_crop_catalog.gd")
const CardFacePortraitScript := preload("res://scripts/card_face_portrait.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var catalog := CardFaceCropCatalogScript.new()
	_expect(catalog.has_crop(1, "face"), "face crop exists for card 001")
	_expect(catalog.has_crop(76, "facecut"), "facecut crop exists for card 076")
	_expect(catalog.has_crop(401, "face_battle"), "face_battle crop exists for card 401")
	for helper_id in [81, 101, 308]:
		_expect(catalog.has_crop(helper_id, "face"), "BossRaid/profile helper card %03d has face crop" % helper_id)
		_expect(catalog.get_crop_texture(helper_id, "face") != null, "BossRaid/profile helper card %03d face crop renders" % helper_id)
		_expect(catalog.get_crop_texture(helper_id, "face_battle") != null, "BossRaid/profile helper card %03d face_battle crop renders" % helper_id)

	_expect_spec(catalog.get_crop_spec(1, "face"), "card_001.jpg", [73, 2, 90, 90], "face card 001")
	_expect_spec(catalog.get_crop_spec(76, "face"), "card_076.jpg", [49, 8, 90, 90], "face card 076")
	_expect_spec(catalog.get_crop_spec(329, "face"), "card_329.jpg", [80, 13, 90, 90], "face card 329")
	_expect_spec(catalog.get_crop_spec(401, "face"), "card_401.jpg", [49, 5, 90, 90], "face card 401")
	_expect_spec(catalog.get_crop_spec(1, "facecut"), "card_001.jpg", [80, 1, 80, 240], "facecut card 001")
	_expect_spec(catalog.get_crop_spec(1, "face_battle"), "card_001.jpg", [16, 14, 210, 70], "face_battle card 001")

	_expect_texture(catalog.get_crop_texture(1, "face"), Vector2i(180, 180), "face card 001 texture")
	_expect_texture(catalog.get_crop_texture(1, "facecut"), Vector2i(160, 480), "facecut card 001 texture")
	_expect_texture(catalog.get_crop_texture(1, "face_battle"), Vector2i(420, 140), "face_battle card 001 texture")

	var missing_info: Dictionary = catalog.get_crop_debug_info(9999, "face")
	_expect(bool(missing_info.get("used_fallback", false)), "missing card uses fallback")
	_expect(int(missing_info.get("resolved_card_id", 0)) == 329, "missing card falls back to card 329")
	_expect(catalog.get_crop_texture(9999, "face") != null, "missing card fallback returns a texture")

	var portrait := CardFacePortraitScript.new() as TextureRect
	portrait.name = "MiniPortraitFitSmoke"
	portrait.size = Vector2(62.0, 48.0)
	portrait.custom_minimum_size = portrait.size
	portrait.call("set_card_id", 1, "face")
	root.add_child(portrait)
	await process_frame
	_expect(portrait.texture != null, "mini CardFacePortrait resolves a face crop texture")
	_expect(portrait.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED, "mini CardFacePortrait keeps the full face crop centered instead of covered")
	portrait.queue_free()
	await process_frame

	if _failures.is_empty():
		print("CARD_FACE_CROP_CATALOG_SMOKE_OK")
		quit(0)
		return
	for failure: String in _failures:
		push_error("FAIL: %s" % failure)
	print("CARD_FACE_CROP_CATALOG_SMOKE_FAIL")
	quit(1)


func _expect_spec(spec: Dictionary, source: String, rect: Array, label: String) -> void:
	_expect(String(spec.get("source", "")) == source, "%s source is %s" % [label, source])
	_expect(_arrays_equal(spec.get("rect", []), rect), "%s raw rect is %s" % [label, str(rect)])


func _expect_texture(texture: Texture2D, expected_size: Vector2i, label: String) -> void:
	_expect(texture != null, "%s is not null" % label)
	if texture == null:
		return
	_expect(texture.get_width() == expected_size.x and texture.get_height() == expected_size.y, "%s size is %s" % [label, str(expected_size)])


func _arrays_equal(left: Variant, right: Array) -> bool:
	if left is not Array or left.size() != right.size():
		return false
	for index: int in range(right.size()):
		if int(left[index]) != int(right[index]):
			return false
	return true


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)
