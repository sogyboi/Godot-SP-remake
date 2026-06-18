extends SceneTree

const CardCatalogScript := preload("res://scripts/card_catalog.gd")
const SAVE_DATA_PATH := "user://player_state.json"

func _initialize() -> void:
	var catalog := CardCatalogScript.new()
	var save_data := _read_json(SAVE_DATA_PATH)
	var party_ids: Array = save_data.get("active_party", []) if save_data.get("active_party", []) is Array else []
	var owned_cards: Array = save_data.get("owned_cards", []) if save_data.get("owned_cards", []) is Array else []
	var owned_by_id := {}
	for card_variant in owned_cards:
		if card_variant is Dictionary:
			var card := card_variant as Dictionary
			owned_by_id[int(card.get("id", -1))] = card

	var failures: Array[String] = []
	for party_id_variant in party_ids:
		var party_id := int(party_id_variant)
		var card: Dictionary = (owned_by_id.get(party_id, {}) as Dictionary).duplicate(true)
		if card.is_empty():
			failures.append("missing owned party card id %d" % party_id)
			continue
		card = catalog.enrich_owned_card(card)
		var unit_path := catalog.get_best_unit_sprite_path(card)
		var texture := load(unit_path) as Texture2D if unit_path != "" else null
		print("PARTY_UNIT id=%d catalog=%d name=%s unit=%s exists=%s loaded=%s" % [
			party_id,
			int(card.get("catalog_id", card.get("asset_id", -1))),
			str(card.get("name", "CARD")),
			unit_path,
			str(unit_path != "" and ResourceLoader.exists(unit_path)),
			str(texture != null),
		])
		if unit_path == "" or texture == null:
			failures.append("party card %d has no loadable unit sprite" % party_id)

	if failures.is_empty():
		print("PARTY_UNIT_SPRITE_SMOKE_OK")
		quit(0)
		return

	for failure in failures:
		push_error(failure)
	quit(1)


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return parsed if parsed is Dictionary else {}
