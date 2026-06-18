extends SceneTree

const CardSetCatalogScript := preload("res://scripts/card_set_catalog.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var catalog := CardSetCatalogScript.new()
	var rows := catalog.get_set_rows()
	_expect(rows.size() == 100, "Expected 100 recovered set rows, got %d." % rows.size())
	_expect(CardSetCatalogScript.category_hash_for_index(1) == 1, "Hellboss category bit mismatch.")
	_expect(CardSetCatalogScript.category_hash_for_index(2) == 2, "Hellgate category bit mismatch.")
	_expect(CardSetCatalogScript.category_hash_for_index(3) == 4, "Quest category bit mismatch.")
	_expect(CardSetCatalogScript.category_hash_for_index(4) == 8, "Battle category bit mismatch.")
	_expect(CardSetCatalogScript.category_hash_for_index(5) == 16, "Guild category bit mismatch.")
	_expect(CardSetCatalogScript.category_hash_for_index(31) == 31, "All category bit mismatch.")

	var first := _as_dictionary(rows[0] if not rows.is_empty() else {})
	var slots: Array = first.get("slots", []) if first.get("slots", []) is Array else []
	_expect(slots.size() == 4, "First set should have four slots.")
	_expect(int(first.get("primary_slot_count", 0)) > 0, "First set missing required slot count.")
	var first_slot := _as_dictionary(slots[0] if not slots.is_empty() else {})
	var owned_lookup := CardSetCatalogScript.build_catalog_lookup([{"id": 999001, "catalog_id": int(first_slot.get("primary_id", 0))}])
	var view := catalog.build_row_view(first, owned_lookup, int(first_slot.get("primary_id", 0)))
	_expect(int(view.get("complete_count", 0)) == 1, "Catalog ID matching did not satisfy the first slot.")
	_expect(not bool(view.get("is_complete", false)), "Single owned card should not complete the first set.")
	_expect(bool(view.get("matches_selected", false)), "Selected-card matching did not mark the row.")
	_expect(str(view.get("display_name", "")).strip_edges() != "", "Display name fallback is empty.")
	_expect(str(view.get("effect_text", "")).strip_edges() != "", "Effect text fallback is empty.")

	var missing_fallback_ok := false
	for row_variant in rows:
		var row := _as_dictionary(row_variant)
		if str(row.get("name_status", "")).contains("missing"):
			var missing_view := catalog.build_row_view(row, {}, -1)
			missing_fallback_ok = str(missing_view.get("display_name", "")).strip_edges() != "" and str(missing_view.get("effect_text", "")).strip_edges() != ""
			break
	_expect(missing_fallback_ok, "Missing localization fallback did not produce readable text.")

	if _failures.is_empty():
		print("CARD_SET_CATALOG_CONTRACT_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("CARD_SET_CATALOG_CONTRACT_SMOKE_FAIL")
	quit(1)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _as_dictionary(value: Variant) -> Dictionary:
	return value as Dictionary if value is Dictionary else {}
