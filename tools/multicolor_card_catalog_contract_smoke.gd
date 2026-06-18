extends SceneTree

const MulticolorCatalogScript := preload("res://scripts/card_multicolor_catalog.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var catalog := MulticolorCatalogScript.new()
	var expected := {
		655: [8, ["red", "yellow"], "card_frame_hero_chaser_face.png"],
		656: [8, ["red", "yellow"], "card_frame_hero_chaser_face.png"],
		657: [6, ["red", "blue"], "card_frame_hero_fighter_face.png"],
		658: [6, ["red", "blue"], "card_frame_hero_fighter_face.png"],
		681: [7, ["green", "red"], "card_frame_hero_guardian_face.png"],
		682: [7, ["green", "red"], "card_frame_hero_guardian_face.png"],
		683: [9, ["green", "blue"], "card_frame_hero_bishop_face.png"],
		684: [9, ["green", "blue"], "card_frame_hero_bishop_face.png"],
		685: [8, ["red", "yellow"], "card_frame_hero_chaser_face.png"],
		686: [8, ["red", "yellow"], "card_frame_hero_chaser_face.png"],
		687: [9, ["green", "blue"], "card_frame_hero_bishop_face.png"],
		688: [9, ["green", "blue"], "card_frame_hero_bishop_face.png"],
		697: [10, ["blue", "yellow"], "card_frame_hero_hermit_face.png"],
		698: [10, ["blue", "yellow"], "card_frame_hero_hermit_face.png"],
		699: [11, ["green", "yellow"], "card_frame_troop_face.png"],
		700: [11, ["green", "yellow"], "card_frame_troop_face.png"],
		707: [6, ["red", "blue"], "card_frame_hero_fighter_face.png"],
		708: [6, ["red", "blue"], "card_frame_hero_fighter_face.png"],
		709: [8, ["red", "yellow"], "card_frame_hero_chaser_face.png"],
		710: [8, ["red", "yellow"], "card_frame_hero_chaser_face.png"],
		713: [7, ["green", "red"], "card_frame_hero_guardian_face.png"],
		714: [7, ["green", "red"], "card_frame_hero_guardian_face.png"],
		717: [9, ["green", "blue"], "card_frame_hero_bishop_face.png"],
		718: [9, ["green", "blue"], "card_frame_hero_bishop_face.png"],
		723: [10, ["blue", "yellow"], "card_frame_hero_hermit_face.png"],
		724: [10, ["blue", "yellow"], "card_frame_hero_hermit_face.png"],
	}
	_expect(catalog.get_profiles().size() == expected.size(), "Expected %d multicolor profiles." % expected.size())
	for id in expected.keys():
		var profile := catalog.get_profile_for_id(id)
		var row: Array = expected[id]
		_expect(not profile.is_empty(), "Missing multicolor profile %d." % id)
		_expect(int(profile.get("class_id", 0)) == int(row[0]), "Class mismatch for %d." % id)
		_expect(_same_string_array(profile.get("type_colors", []), row[1]), "Color mismatch for %d." % id)
		_expect(str(profile.get("frame_name", "")) == str(row[2]), "Frame mismatch for %d." % id)
		_expect(str(profile.get("class_text_frame", "")).begins_with("class_text_"), "Class text missing for %d." % id)
	for stub_id in [717, 718, 723, 724]:
		var stub := catalog.get_profile_for_id(stub_id)
		_expect(bool(stub.get("collection_stub", false)), "Stub flag missing for %d." % stub_id)
		_expect(FileAccess.file_exists("res://ref/sprites/card_%03d.jpg" % stub_id), "Card art missing for stub %d." % stub_id)
		_expect(FileAccess.file_exists("res://ref/sprites/unit_%03d.png" % stub_id), "Unit art missing for stub %d." % stub_id)
	_expect(str(catalog.get_profile_for_id(699).get("class_text_frame", "")) == "class_text_common.png", "Class 11 common text missing.")
	_expect(str(catalog.get_profile_for_id(699).get("class_mark_frame", "")) == "", "Class 11 should not fake a standard class mark.")
	_finish("MULTICOLOR_CARD_CATALOG_CONTRACT_SMOKE_OK", "MULTICOLOR_CARD_CATALOG_CONTRACT_SMOKE_FAIL")


func _same_string_array(value: Variant, expected: Array) -> bool:
	if value is not Array or (value as Array).size() != expected.size():
		return false
	for index in range(expected.size()):
		if str((value as Array)[index]) != str(expected[index]):
			return false
	return true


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
