extends SceneTree

const CardCatalogScript := preload("res://scripts/card_catalog.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var catalog := CardCatalogScript.new()
	var meriope := catalog.find_card_by_id(655)
	_expect(_same_string_array(meriope.get("type_colors", []), ["red", "yellow"]), "Card 655 was not enriched with red+yellow colors.")
	_expect(str(meriope.get("color", "")) == "red", "Card 655 primary color was not preserved as red.")
	_expect(int(meriope.get("class_id", 0)) == 8, "Card 655 class_id was not class 8.")
	_expect(str(meriope.get("card_frame_name", "")) == "card_frame_hero_chaser_face.png", "Card 655 frame override missing.")

	var joanna := catalog.find_card_by_id(717)
	_expect(not joanna.is_empty(), "Collection-only stub 717 was not exposed through CardCatalog.")
	_expect(bool(joanna.get("collection_stub", false)), "Stub 717 missing collection_stub flag.")
	_expect(bool(joanna.get("collection_only", false)), "Stub 717 missing collection_only flag.")
	_expect(_same_string_array(joanna.get("type_colors", []), ["green", "blue"]), "Stub 717 color enrichment missing.")

	var raw_text := FileAccess.get_file_as_string("res://data/card_database.json")
	var parsed: Variant = JSON.parse_string(raw_text)
	var raw_has_717 := false
	var raw_655_colors := []
	if parsed is Dictionary:
		for entry_variant in (parsed as Dictionary).get("cards", []):
			if entry_variant is not Dictionary:
				continue
			var entry := entry_variant as Dictionary
			var catalog_id := int(entry.get("catalog_id", entry.get("id", -1)))
			if catalog_id == 717:
				raw_has_717 = true
			if catalog_id == 655 and entry.get("type_colors", []) is Array:
				raw_655_colors = (entry.get("type_colors", []) as Array).duplicate(true)
	_expect(not raw_has_717, "Generated card_database.json unexpectedly contains stub 717.")
	_expect(raw_655_colors.is_empty(), "Generated card_database.json should remain unedited for 655 type_colors.")
	_finish("MULTICOLOR_CARD_ENRICHMENT_SMOKE_OK", "MULTICOLOR_CARD_ENRICHMENT_SMOKE_FAIL")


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
