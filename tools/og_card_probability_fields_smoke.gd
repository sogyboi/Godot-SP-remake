extends SceneTree

const CardCatalogScript := preload("res://scripts/card_catalog.gd")

const OVERLAY_PATH := "res://data/og_card_probability_fields.json"
const EXPECTED_RAW_COUNT := 724
const EXPECTED_JOINED_COUNT := 695
const EXPECTED_MISSING_IDS := [
	507, 508, 509, 510, 511, 512, 513, 514, 515,
	617, 618, 619, 620, 621, 622, 623, 624, 625, 626, 627, 628,
	717, 718, 719, 720, 721, 722, 723, 724,
]
const SAMPLE_FIELDS := {
	1: {"og_grade": 1, "og_c_proba": 1, "og_d_proba": 0},
	552: {"og_grade": 9, "og_c_proba": 36, "og_d_proba": 14},
	688: {"og_grade": 10, "og_c_proba": 0, "og_d_proba": 17},
}
const REQUIRED_FIELDS := ["og_grade", "og_c_proba", "og_d_proba"]


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures: Array[String] = []
	var overlay := _load_overlay(failures)
	_check_overlay(overlay, failures)

	var catalog := CardCatalogScript.new()
	var cards := catalog.get_all_cards()
	if cards.size() != EXPECTED_JOINED_COUNT:
		failures.append("Expected %d joined remake catalog cards, got %d." % [EXPECTED_JOINED_COUNT, cards.size()])

	var missing_field_cards: Array[String] = []
	var grade_values: Array[int] = []
	var c_proba_values: Array[int] = []
	var d_proba_values: Array[int] = []
	for card_variant in cards:
		if card_variant is not Dictionary:
			continue
		var card := card_variant as Dictionary
		var catalog_id := int(card.get("catalog_id", card.get("id", -1)))
		var missing_fields: Array[String] = []
		for field_name in REQUIRED_FIELDS:
			if not card.has(field_name):
				missing_fields.append(field_name)
		if not missing_fields.is_empty():
			missing_field_cards.append("%d:%s" % [catalog_id, ",".join(missing_fields)])
			continue
		grade_values.append(int(card.get("og_grade", -1)))
		c_proba_values.append(int(card.get("og_c_proba", -1)))
		d_proba_values.append(int(card.get("og_d_proba", -1)))

	if not missing_field_cards.is_empty():
		failures.append("Cards missing OG probability fields: %s" % ", ".join(missing_field_cards.slice(0, 20)))

	_check_exact_range("og_grade", grade_values, 0, 10, failures)
	_check_exact_range("og_c_proba", c_proba_values, 0, 36, failures)
	_check_exact_range("og_d_proba", d_proba_values, 0, 17, failures)
	_check_sample_cards(catalog, failures)
	_check_enriched_card(catalog, failures)

	if not failures.is_empty():
		for failure in failures:
			push_error("OG_CARD_PROBABILITY_FIELDS_SMOKE_FAILED: %s" % failure)
		print("OG_CARD_PROBABILITY_FIELDS_SMOKE_FAIL")
		quit(1)
		return

	print("OG_CARD_PROBABILITY_FIELDS_CARDS=%d" % cards.size())
	print("OG_CARD_PROBABILITY_FIELDS_RAW=%d" % int(overlay.get("raw_count", 0)))
	print("OG_CARD_PROBABILITY_FIELDS_SMOKE_OK")
	quit(0)


func _load_overlay(failures: Array[String]) -> Dictionary:
	if not FileAccess.file_exists(OVERLAY_PATH):
		failures.append("Overlay file is missing: %s" % OVERLAY_PATH)
		return {}
	var file := FileAccess.open(OVERLAY_PATH, FileAccess.READ)
	if file == null:
		failures.append("Overlay file could not be opened: %s" % OVERLAY_PATH)
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	if parsed is not Dictionary:
		failures.append("Overlay file did not parse as a dictionary.")
		return {}
	return parsed as Dictionary


func _check_overlay(overlay: Dictionary, failures: Array[String]) -> void:
	if overlay.is_empty():
		return
	if String(overlay.get("schema", "")) != "og_card_probability_fields.v1":
		failures.append("Unexpected overlay schema: %s" % String(overlay.get("schema", "")))
	if int(overlay.get("raw_count", 0)) != EXPECTED_RAW_COUNT:
		failures.append("Expected raw_count %d, got %d." % [EXPECTED_RAW_COUNT, int(overlay.get("raw_count", 0))])
	if int(overlay.get("joined_remake_count", 0)) != EXPECTED_JOINED_COUNT:
		failures.append("Expected joined_remake_count %d, got %d." % [EXPECTED_JOINED_COUNT, int(overlay.get("joined_remake_count", 0))])

	var cards_by_id: Variant = overlay.get("cards_by_id", {})
	if cards_by_id is not Dictionary:
		failures.append("Overlay cards_by_id is missing or not a dictionary.")
	else:
		if (cards_by_id as Dictionary).size() != EXPECTED_RAW_COUNT:
			failures.append("Expected %d raw cards in cards_by_id, got %d." % [EXPECTED_RAW_COUNT, (cards_by_id as Dictionary).size()])
		for missing_id in EXPECTED_MISSING_IDS:
			if not (cards_by_id as Dictionary).has(str(missing_id)):
				failures.append("Overlay does not preserve raw-only missing card ID %d." % missing_id)

	var missing_from_remake := _int_array(overlay.get("missing_from_remake", []))
	if missing_from_remake != EXPECTED_MISSING_IDS:
		failures.append("missing_from_remake does not match expected raw-only IDs.")


func _check_sample_cards(catalog: RefCounted, failures: Array[String]) -> void:
	for sample_id in SAMPLE_FIELDS.keys():
		var card: Dictionary = catalog.find_card_by_id(int(sample_id))
		if card.is_empty():
			failures.append("Sample card %d was not found in the catalog." % int(sample_id))
			continue
		var expected: Dictionary = SAMPLE_FIELDS[sample_id]
		for field_name in REQUIRED_FIELDS:
			var actual := int(card.get(field_name, -999))
			var expected_value := int(expected.get(field_name, -1))
			if actual != expected_value:
				failures.append(
					"Sample card %d expected %s=%d, got %d."
					% [int(sample_id), field_name, expected_value, actual]
				)


func _check_enriched_card(catalog: RefCounted, failures: Array[String]) -> void:
	var enriched: Dictionary = catalog.enrich_owned_card({
		"catalog_id": 1,
		"name": "Infantry",
	})
	for field_name in REQUIRED_FIELDS:
		if not enriched.has(field_name):
			failures.append("enrich_owned_card did not preserve %s." % field_name)
	if int(enriched.get("og_grade", -1)) != 1:
		failures.append("enrich_owned_card returned unexpected og_grade for Infantry.")


func _check_exact_range(field_name: String, values: Array[int], expected_min: int, expected_max: int, failures: Array[String]) -> void:
	if values.is_empty():
		failures.append("No values collected for %s." % field_name)
		return
	var actual_min: int = int(values.min())
	var actual_max: int = int(values.max())
	if actual_min != expected_min or actual_max != expected_max:
		failures.append(
			"Expected %s range %d-%d, got %d-%d."
			% [field_name, expected_min, expected_max, actual_min, actual_max]
		)


func _int_array(value: Variant) -> Array[int]:
	var result: Array[int] = []
	if value is not Array:
		return result
	for entry in value:
		result.append(int(entry))
	return result
