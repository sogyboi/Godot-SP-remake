extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

const BASE_CARD_OFFER_IDS := ["card_gem_pack_1", "card_gem_pack_5", "card_gem_pack_10"]
const CHRISTMAS_OFFER_IDS := ["christmas_anxo_pack_1", "christmas_anxo_pack_5", "christmas_anxo_pack_10", "christmas_anxo_copy_pack"]
const CHRISTMAS_CARD_ID := 703

var _failures: Array[String] = []
var _state: Node = null
var _menu: Control = null


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_state = _get_or_create_game_state()
	await _settle_frames(2)
	_prepare_summon_state()

	_check_hidden_outside_december()
	_check_visible_inside_december()
	_check_featured_exact_override()
	_check_copy_pack_exact_grant()
	await _check_main_menu_december_offer_visibility()

	if is_instance_valid(_menu):
		root.remove_child(_menu)
		_menu.queue_free()
	await _settle_frames(1)
	_finish()


func _get_or_create_game_state() -> Node:
	var existing := root.get_node_or_null("/root/GameState")
	if existing != null:
		existing.set_meta("codex_disable_persistence", true)
		return existing
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta("codex_disable_persistence", true)
	root.add_child(state)
	return state


func _prepare_summon_state() -> void:
	if _state == null:
		_fail("GameState is not available.")
		return
	_state.set_meta("codex_disable_persistence", true)
	if _state.has_method("_sanitize_player_profile"):
		_state.set("player_profile", _state.call("_sanitize_player_profile", {}))
	var profile := _as_dictionary(_state.get("player_profile")).duplicate(true)
	profile["profile_setup_complete"] = true
	profile["username"] = "Summon Seasonal Tester"
	profile["gems"] = 999999
	profile["gold"] = 999999999
	profile["summon_banner_state"] = {}
	_state.set("player_profile", profile)
	if _state.get("owned_cards") is Array:
		_state.set("owned_cards", [])


func _check_hidden_outside_december() -> void:
	_state.set_meta("summon_date_override", {"year": 2026, "month": 6, "day": 9})
	var offers := _card_offers()
	var ids := _offer_ids(offers)
	for offer_id: String in BASE_CARD_OFFER_IDS:
		_expect(ids.has(offer_id), "Base card offer disappeared outside December: %s" % offer_id)
	for offer_id: String in CHRISTMAS_OFFER_IDS:
		_expect(not ids.has(offer_id), "Christmas offer should be hidden outside December: %s" % offer_id)


func _check_visible_inside_december() -> void:
	_state.set_meta("summon_date_override", {"year": 2027, "month": 12, "day": 15})
	var offers := _card_offers()
	var ids := _offer_ids(offers)
	for offer_id: String in CHRISTMAS_OFFER_IDS:
		_expect(ids.has(offer_id), "Christmas offer should be visible in December: %s" % offer_id)
	var christmas_count := 0
	for offer_variant: Variant in offers:
		var offer := _as_dictionary(offer_variant)
		if not _is_christmas_offer(offer):
			continue
		christmas_count += 1
		_expect(_safe_bool(offer.get("open", false)), "%s should be open during December." % str(offer.get("id", "")))
		_expect(_safe_bool(offer.get("can_purchase", false)), "%s should be purchasable with seeded gems." % str(offer.get("id", "")))
		_expect(str(offer.get("timer_text", "")) == "DECEMBER", "%s should expose the recurring December label." % str(offer.get("id", "")))
		var active_window := _as_dictionary(offer.get("active_window", {}))
		_expect(_safe_int(active_window.get("start_month", 0), 0) == 12, "%s active window should start in December." % str(offer.get("id", "")))
		_expect(_safe_bool(offer.get("hide_when_inactive", false)), "%s should be hidden while inactive." % str(offer.get("id", "")))
		_expect(_as_int_array(offer.get("obtainable_catalog_ids", [])).has(CHRISTMAS_CARD_ID), "%s should advertise Christmas ANXO." % str(offer.get("id", "")))
		if str(offer.get("id", "")) == "christmas_anxo_copy_pack":
			_expect(_safe_bool(offer.get("exact_reward_offer", false)), "Christmas copy pack should use exact reward entries.")
		else:
			_expect(_safe_bool(offer.get("featured_exact_override", false)), "%s should allow exact featured Christmas ANXO." % str(offer.get("id", "")))
	_expect(christmas_count == CHRISTMAS_OFFER_IDS.size(), "Expected %d Christmas offers in December, got %d." % [CHRISTMAS_OFFER_IDS.size(), christmas_count])


func _check_featured_exact_override() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1225
	var picked: Dictionary = _state.call(
		"_select_featured_catalog_card_from_ids",
		[CHRISTMAS_CARD_ID],
		"R",
		0,
		rng,
		"premium",
		{
			"allowed_rarities": ["R"],
			"rarity_weights": {"R": 1.0},
			"featured_exact_override": true,
		}
	)
	_expect(_safe_int(picked.get("catalog_id", picked.get("id", 0)), 0) == CHRISTMAS_CARD_ID, "Featured exact override did not select Christmas ANXO.")
	_expect(float(picked.get("og_c_proba", 1.0)) <= 0.0, "Christmas ANXO should still be a C0 card outside the explicit override.")


func _check_copy_pack_exact_grant() -> void:
	_state.set_meta("summon_date_override", {"year": 2027, "month": 12, "day": 15})
	var result := _as_dictionary(_state.call("perform_summon", "card", "christmas_anxo_copy_pack", false))
	var cards := _as_array(result.get("granted_cards", []))
	_expect(cards.size() == 1, "Christmas copy pack should grant exactly one card.")
	if cards.size() > 0:
		var card := _as_dictionary(cards[0])
		_expect(_safe_int(card.get("catalog_id", card.get("id", 0)), 0) == CHRISTMAS_CARD_ID, "Christmas copy pack did not grant card 703.")


func _check_main_menu_december_offer_visibility() -> void:
	_state.set_meta("summon_date_override", {"year": 2027, "month": 12, "day": 15})
	_menu = MainMenuScene.instantiate()
	root.add_child(_menu)
	await _settle_frames(4)
	_menu.set("_gems", 999999)
	_menu.call("_show_screen", "summon")
	_menu.call("_refresh_summon_menu")
	await _settle_frames(2)

	var snapshot := _as_dictionary(_state.call("get_summon_tab_snapshot", "card"))
	var offers := _as_array(snapshot.get("offers", []))
	var offer_count := _menu.get_node_or_null("Canvas/ContentLayer/Screens/SummonMenu/PolishedLayout/HeroPanel/OfferCount") as Label
	_expect(offer_count != null and str(offer_count.text) == "%d OFFERS" % offers.size(), "Summon UI offer count should match December snapshot.")
	for offer_index: int in range(offers.size()):
		var offer := _as_dictionary(offers[offer_index])
		var card := _menu.get_node_or_null("Canvas/ContentLayer/Screens/SummonMenu/PolishedLayout/OfferCard%d" % offer_index) as Control
		_expect(card != null and card.visible, "Summon UI did not render offer card %d (%s)." % [offer_index, str(offer.get("id", ""))])


func _card_offers() -> Array:
	if _state == null or not _state.has_method("get_summon_tab_snapshot"):
		_fail("GameState summon snapshot API is unavailable.")
		return []
	var tab := _as_dictionary(_state.call("get_summon_tab_snapshot", "card"))
	return _as_array(tab.get("offers", []))


func _offer_ids(offers: Array) -> Array:
	var ids: Array = []
	for offer_variant: Variant in offers:
		ids.append(str(_as_dictionary(offer_variant).get("id", "")))
	return ids


func _is_christmas_offer(offer: Dictionary) -> bool:
	return str(offer.get("event_id", "")) == "christmas_cards_december" or str(offer.get("id", "")).begins_with("christmas_anxo")


func _as_int_array(value: Variant) -> Array:
	var result: Array = []
	if value is Array:
		for item: Variant in value:
			result.append(_safe_int(item, 0))
	return result


func _as_array(value: Variant) -> Array:
	return value if value is Array else []


func _as_dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


func _safe_bool(value: Variant) -> bool:
	match typeof(value):
		TYPE_BOOL:
			return value
		TYPE_NIL:
			return false
		TYPE_INT, TYPE_FLOAT:
			return value != 0
		TYPE_STRING, TYPE_STRING_NAME:
			var lowered := str(value).strip_edges().to_lower()
			return not (lowered == "" or lowered == "0" or lowered == "false" or lowered == "no" or lowered == "off" or lowered == "null")
		_:
			return value != null


func _safe_int(value: Variant, fallback: int = 0) -> int:
	match typeof(value):
		TYPE_INT:
			return value
		TYPE_FLOAT:
			return floori(value) if value >= 0.0 else ceili(value)
		TYPE_BOOL:
			return 1 if value else 0
		TYPE_STRING, TYPE_STRING_NAME:
			var text := str(value).strip_edges()
			return text.to_int() if text != "" else fallback
	return fallback


func _settle_frames(count: int) -> void:
	for _index in range(count):
		await process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)


func _finish() -> void:
	if _failures.is_empty():
		print("SEASONAL_SUMMON_OFFER_VISIBILITY_SMOKE_OK")
		quit(0)
		return
	for failure: String in _failures:
		push_error(failure)
	print("SEASONAL_SUMMON_OFFER_VISIBILITY_SMOKE_FAIL")
	quit(1)
