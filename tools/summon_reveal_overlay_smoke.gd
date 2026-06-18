extends SceneTree

const SummonRevealOverlayScript = preload("res://scripts/summon_reveal_overlay.gd")
const MainMenuScene = preload("res://scenes/MainMenuIDAReconstruction.tscn")

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var host := Control.new()
	host.name = "SummonRevealSmokeHost"
	host.size = Vector2(640.0, 1136.0)
	root.add_child(host)

	var overlay := SummonRevealOverlayScript.new() as SummonRevealOverlay
	host.add_child(overlay)
	overlay.card_renderer = Callable(self, "_render_dummy_card")
	overlay.equipment_renderer = Callable(self, "_render_dummy_equipment")
	var summon_again_state := {"count": 0, "seen": false}
	overlay.summon_again_requested.connect(func(tab_id: String, offer_index: int) -> void:
		summon_again_state["count"] = int(summon_again_state.get("count", 0)) + 1
		summon_again_state["seen"] = tab_id == "gold" and offer_index == 2
	)

	var previous_time_scale := Engine.time_scale
	Engine.time_scale = 4.0
	overlay.play_summon_reveal(_card_reveal_config())
	if not await _wait_for_sequential_reveal(overlay, 240):
		_expect(false, "10-pull exposes a visible one-by-one reveal state before final grid")
		overlay.debug_force_finish()
	else:
		var revealed_during_sequence := overlay.debug_revealed_count()
		_expect(not overlay.debug_is_final_ready(), "10-pull sequential reveal is not already final")
		_expect(revealed_during_sequence > 0 and revealed_during_sequence < 10, "10-pull reveals only part of the grid during sequence")
		_expect(overlay.debug_selected_index() == revealed_during_sequence - 1, "10-pull selects the latest sequential reward")
		_expect(not overlay.debug_is_entry_revealed(revealed_during_sequence), "10-pull keeps the next reward face-down during sequence")
		overlay.debug_press_tap_to_skip()
		_expect(overlay.debug_is_final_ready(), "10-pull Windows tap-to-skip immediately reaches the final grid")
		_expect(overlay.debug_revealed_count() == 10, "10-pull skip reveals every remaining entry")
	Engine.time_scale = previous_time_scale
	_expect(overlay.debug_is_final_ready(), "10-pull reaches final grid")
	_expect(overlay.debug_entry_count() == 10, "10-pull creates ten reveal entries")
	var ten_hero := overlay.debug_hero_rect()
	_expect(ten_hero.size.x >= 250.0 and ten_hero.size.y >= 380.0, "10-pull uses a large focus hero")
	_expect(_rect_inside_view(ten_hero), "10-pull focus hero stays inside the portrait viewport")
	var ten_first_thumb := overlay.debug_entry_rect(0)
	var ten_last_thumb := overlay.debug_entry_rect(9)
	_expect(ten_first_thumb.size.x < ten_hero.size.x and ten_first_thumb.size.y < ten_hero.size.y, "10-pull thumbnails are smaller than the focus hero")
	_expect(ten_last_thumb.position.y > ten_first_thumb.position.y, "10-pull thumbnails use two rows")
	overlay.debug_select_entry(1)
	_expect(overlay.debug_selected_index() == 1, "10-pull thumbnail selection updates selected index")
	_expect(overlay.debug_info_text().contains("Normal+"), "HN rarity displays as Normal+ in inspect panel")
	overlay.debug_select_entry(9)
	_expect(overlay.debug_info_text().contains("UR"), "UR card is inspectable after reveal")
	_expect(not overlay.debug_info_text().contains("{") and not overlay.debug_info_text().contains("PARAMETERS"), "card inspect panel hides raw skill dictionaries")
	overlay.debug_press_summon_again()
	_expect(bool(summon_again_state.get("seen", false)), "Summon Again emits the same tab and offer index")
	overlay.debug_press_summon_again()
	_expect(int(summon_again_state.get("count", 0)) == 1, "Summon Again is a one-shot action during rapid repeat presses")
	_expect(not overlay.visible, "Summon Again hides the reveal overlay after requesting another pull")
	overlay.play_summon_reveal(_one_card_reveal_config())
	overlay.debug_force_finish()
	_expect(overlay.debug_is_final_ready(), "summon reveal overlay can be reused after Summon Again")
	overlay.finish_now()
	_expect(not overlay.visible, "Done/finish hides the reveal overlay after reuse")

	var one_overlay := SummonRevealOverlayScript.new() as SummonRevealOverlay
	host.add_child(one_overlay)
	one_overlay.card_renderer = Callable(self, "_render_dummy_card")
	one_overlay.equipment_renderer = Callable(self, "_render_dummy_equipment")
	one_overlay.play_summon_reveal(_one_card_reveal_config())
	one_overlay.debug_force_finish()
	var one_hero := one_overlay.debug_hero_rect()
	_expect(one_overlay.debug_entry_count() == 1, "1-pull creates one reveal entry")
	_expect(one_hero.size.x >= 290.0 and one_hero.size.y >= 420.0, "1-pull uses an oversized centered focus hero")
	_expect(one_hero.position.x > 120.0, "1-pull focus hero is centered rather than side-paneled")
	one_overlay.debug_select_entry(0)
	_expect(one_overlay.debug_info_text().contains("Smoke Solo"), "1-pull focus result is inspectable")
	one_overlay.finish_now()

	var five_overlay := SummonRevealOverlayScript.new() as SummonRevealOverlay
	host.add_child(five_overlay)
	five_overlay.card_renderer = Callable(self, "_render_dummy_card")
	five_overlay.equipment_renderer = Callable(self, "_render_dummy_equipment")
	five_overlay.play_summon_reveal(_five_card_reveal_config())
	five_overlay.debug_force_finish()
	_expect(five_overlay.debug_entry_count() == 5, "5-pull creates five reveal entries")
	var five_thumb := five_overlay.debug_entry_rect(0)
	_expect(five_thumb.size.x >= 90.0 and five_thumb.size.y >= 128.0, "5-pull thumbnails stay readable")
	five_overlay.debug_select_entry(4)
	_expect(five_overlay.debug_info_text().contains("Smoke Five 5"), "5-pull thumbnail selection updates inspect panel")
	five_overlay.finish_now()

	var equipment_overlay := SummonRevealOverlayScript.new() as SummonRevealOverlay
	host.add_child(equipment_overlay)
	equipment_overlay.card_renderer = Callable(self, "_render_dummy_card")
	equipment_overlay.equipment_renderer = Callable(self, "_render_dummy_equipment")
	equipment_overlay.play_summon_reveal(_equipment_reveal_config())
	equipment_overlay.debug_force_finish()
	_expect(equipment_overlay.debug_is_final_ready(), "equipment reveal reaches final grid")
	_expect(equipment_overlay.debug_entry_count() == 5, "equipment reveal creates five item entries")
	equipment_overlay.debug_select_entry(0)
	_expect(equipment_overlay.debug_info_text().contains("EQUIPMENT"), "equipment inspect panel shows item details")
	equipment_overlay.finish_now()

	var stale_overlay := SummonRevealOverlayScript.new() as SummonRevealOverlay
	host.add_child(stale_overlay)
	stale_overlay.card_renderer = Callable(self, "_render_dummy_card")
	stale_overlay.equipment_renderer = Callable(self, "_render_dummy_equipment")
	previous_time_scale = Engine.time_scale
	Engine.time_scale = 8.0
	stale_overlay.play_summon_reveal(_card_reveal_config())
	await process_frame
	await process_frame
	stale_overlay.finish_now()
	await _wait_frames(120)
	Engine.time_scale = previous_time_scale
	_expect(not stale_overlay.visible, "finished summon reveal remains hidden after stale timers resume")
	_expect(stale_overlay.debug_entry_count() == 0, "finished summon reveal does not recreate stale entries")
	_expect(stale_overlay.debug_revealed_count() == 0, "finished summon reveal clears stale revealed state")
	stale_overlay.play_summon_reveal(_one_card_reveal_config())
	stale_overlay.debug_force_finish()
	_expect(stale_overlay.debug_entry_count() == 1, "summon reveal can be reused after stale timer cleanup")
	stale_overlay.finish_now()
	root.remove_child(host)
	host.free()

	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	await process_frame
	_check_main_menu_bridge(menu)
	root.remove_child(menu)
	menu.free()
	await process_frame
	await process_frame

	if _failures.is_empty():
		print("SUMMON_REVEAL_OVERLAY_SMOKE_OK")
		quit(0)
	else:
		for failure in _failures:
			push_error("FAIL: %s" % failure)
		print("SUMMON_REVEAL_OVERLAY_SMOKE_FAIL")
		quit(1)


func _check_main_menu_bridge(menu: Node) -> void:
	var sample_cards: Array = menu.get("_sample_cards")
	if sample_cards.is_empty() or sample_cards[0] is not Dictionary:
		_failures.append("main menu has no sample card for reveal bridge")
		return
	var card := (sample_cards[0] as Dictionary).duplicate(true)
	var entries: Array = menu.call("_build_summon_reveal_entries", {"granted_cards": [card]}, {})
	_expect(entries.size() == 1, "main menu builds summon reveal card entries")
	if entries.is_empty():
		return
	var overlay := menu.call("_ensure_summon_reveal_overlay") as SummonRevealOverlay
	_expect(overlay != null, "main menu creates summon reveal overlay")
	if overlay == null:
		return
	overlay.play_summon_reveal({
		"title": "Bridge Smoke",
		"tab_id": "card",
		"offer_index": 0,
		"offer_title": "1 Card",
		"entries": entries,
		"best_rarity": "R",
		"can_summon_again": false,
	})
	overlay.debug_force_finish()
	_expect(overlay.debug_is_final_ready(), "main menu renderer reaches reveal final grid")
	overlay.debug_select_entry(0)
	_expect(overlay.debug_info_text().contains(str(card.get("name", ""))), "main menu reveal inspect shows rendered card")
	_expect(bool(menu.call("_trigger_back_navigation")), "main menu back navigation dismisses active summon reveal overlay")
	_expect(not overlay.visible, "summon reveal overlay is hidden after back navigation")
	var render_host := Control.new()
	render_host.size = Vector2(88.0, 122.0)
	menu.add_child(render_host)
	menu.call("_render_summon_reveal_card", render_host, card, {"size": Vector2(88.0, 122.0), "index": 4})
	var reveal_art := render_host.get_node_or_null("CardArt") as TextureRect
	var reveal_decor := render_host.get_node_or_null("SummonRevealCardDecor") as Control
	var reveal_guard := render_host.get_node_or_null("SummonRevealFrameGuard") as Panel
	_expect(reveal_art != null and reveal_art.stretch_mode == TextureRect.STRETCH_SCALE, "main menu reveal thumbnail art fits the card box without covered overflow")
	_expect(reveal_decor != null and reveal_decor.visible, "main menu reveal thumbnail creates visible card decor")
	_expect(reveal_guard != null and reveal_guard.visible, "main menu reveal thumbnail has a fallback border guard")
	menu.call("_render_summon_reveal_card", render_host, card, {"size": Vector2(88.0, 122.0), "index": 5})
	var rerender_decor := render_host.get_node_or_null("SummonRevealCardDecor") as Control
	var rerender_guard := render_host.get_node_or_null("SummonRevealFrameGuard") as Panel
	_expect(rerender_decor != null and rerender_decor.visible and not rerender_decor.is_queued_for_deletion(), "main menu reveal rerender keeps live card decor")
	_expect(rerender_guard != null and rerender_guard.visible and not rerender_guard.is_queued_for_deletion(), "main menu reveal rerender keeps live border guard")
	var missing_texture := menu.call("_card_texture", "res://missing/not_real_card_art.png") as Texture2D
	_expect(missing_texture != null and missing_texture.get_size().x >= 200.0 and missing_texture.get_size().y >= 300.0, "missing card art uses a visible template texture")
	menu.set("_summon_purchase_in_flight", true)
	menu.call("_refresh_store_buttons")
	var busy_row := menu.call("_summon_offer_row", 0) as Control
	var busy_buy := busy_row.get_node_or_null("BuyButton") as TextureButton if busy_row != null else null
	_expect(busy_buy != null and busy_buy.disabled, "main menu disables summon buy buttons while a summon purchase is in flight")
	menu.set("_summon_purchase_in_flight", false)
	menu.call("_refresh_store_buttons")
	render_host.queue_free()


func _card_reveal_config() -> Dictionary:
	var entries: Array[Dictionary] = []
	var rarities := ["N", "HN", "R", "SR", "R", "N", "HN", "R", "SR", "UR"]
	for index in range(10):
		entries.append({
			"kind": "card",
			"name": "Smoke Card %d" % (index + 1),
			"rarity": rarities[index],
			"is_new": index == 0,
			"evolution_name": "Smoke Card +" if index == 0 else "",
			"card": {
				"id": 9000 + index,
				"catalog_id": 8000 + index,
				"name": "Smoke Card %d" % (index + 1),
				"rarity": rarities[index],
				"class_name": "Warrior",
				"atk": 100 + index,
				"hp": 700 + index * 12,
				"cost": 2,
				"skill": {"name": "BA_SK_9", "type": "3", "parameters": "4", "description": "Combat soon."} if index == 9 else "Strike",
				"description": "Smoke-test card.",
			},
		})
	return {
		"title": "GOLD 10",
		"tab_id": "gold",
		"offer_index": 2,
		"offer_title": "Gold Normal 10",
		"entries": entries,
		"best_rarity": "UR",
		"can_summon_again": true,
	}


func _wait_for_sequential_reveal(overlay: SummonRevealOverlay, max_frames: int) -> bool:
	for _frame in range(max_frames):
		await process_frame
		var entry_count := overlay.debug_entry_count()
		var revealed_count := overlay.debug_revealed_count()
		if entry_count > 1 and revealed_count > 0 and revealed_count < entry_count and not overlay.debug_is_final_ready():
			return true
	return false


func _wait_frames(frame_count: int) -> void:
	for _frame in range(frame_count):
		await process_frame


func _one_card_reveal_config() -> Dictionary:
	return {
		"title": "GEM 1",
		"tab_id": "card",
		"offer_index": 0,
		"offer_title": "Card Gem 1",
		"entries": [{
			"kind": "card",
			"name": "Smoke Solo",
			"rarity": "SR",
			"is_new": true,
			"card": {
				"id": 9100,
				"catalog_id": 8100,
				"name": "Smoke Solo",
				"rarity": "SR",
				"class_name": "Mage",
				"atk": 333,
				"hp": 1200,
				"cost": 4,
				"skill": "Focus",
				"description": "Single-pull focus card.",
			},
		}],
		"best_rarity": "SR",
		"can_summon_again": false,
	}


func _five_card_reveal_config() -> Dictionary:
	var entries: Array[Dictionary] = []
	var rarities := ["N", "R", "HN", "SR", "R"]
	for index in range(5):
		entries.append({
			"kind": "card",
			"name": "Smoke Five %d" % (index + 1),
			"rarity": rarities[index],
			"is_new": index == 2,
			"card": {
				"id": 9200 + index,
				"catalog_id": 8200 + index,
				"name": "Smoke Five %d" % (index + 1),
				"rarity": rarities[index],
				"class_name": "Ranger",
				"atk": 80 + index,
				"hp": 640 + index * 10,
				"cost": 2,
				"skill": "Aim",
				"description": "Five-pull focus card.",
			},
		})
	return {
		"title": "GEM 5",
		"tab_id": "card",
		"offer_index": 1,
		"offer_title": "Card Gem 5",
		"entries": entries,
		"best_rarity": "SR",
		"can_summon_again": false,
	}


func _equipment_reveal_config() -> Dictionary:
	var entries: Array[Dictionary] = []
	for index in range(5):
		entries.append({
			"kind": "equipment",
			"name": "Smoke Sword %d" % (index + 1),
			"rarity": "R",
			"is_new": true,
			"class_label": "WARRIOR",
			"item": {
				"item_id": index + 1,
				"name": "Smoke Sword %d" % (index + 1),
				"description": "Smoke-test equipment.",
				"grade": 2,
				"class": 1,
				"stats": {"atk": 5 + index, "hp": index},
			},
		})
	return {
		"title": "EQUIP GEM 5",
		"tab_id": "item",
		"offer_index": 1,
		"offer_title": "Equipment Gem 5",
		"entries": entries,
		"best_rarity": "R",
		"can_summon_again": false,
	}


func _render_dummy_card(host: Control, card: Dictionary, options: Dictionary = {}) -> void:
	var size: Vector2 = options.get("size", Vector2(104.0, 146.0))
	host.size = size
	var panel := Panel.new()
	panel.name = "DummyCardPanel"
	panel.position = Vector2.ZERO
	panel.size = size
	panel.add_theme_stylebox_override("panel", _style(Color(0.06, 0.045, 0.04, 1.0), Color(0.98, 0.66, 0.2, 1.0)))
	host.add_child(panel)
	var label := Label.new()
	label.name = "Name"
	label.position = Vector2(6.0, 18.0)
	label.size = size - Vector2(12.0, 36.0)
	label.text = str(card.get("name", "Card"))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72, 1.0))
	panel.add_child(label)


func _render_dummy_equipment(host: Control, entry: Dictionary, options: Dictionary = {}) -> void:
	var size: Vector2 = options.get("size", Vector2(104.0, 146.0))
	host.size = size
	var panel := Panel.new()
	panel.name = "DummyEquipmentPanel"
	panel.position = Vector2.ZERO
	panel.size = size
	panel.add_theme_stylebox_override("panel", _style(Color(0.055, 0.025, 0.02, 1.0), Color(0.9, 0.5, 0.14, 1.0)))
	host.add_child(panel)
	var label := Label.new()
	label.name = "Name"
	label.position = Vector2(6.0, 18.0)
	label.size = size - Vector2(12.0, 36.0)
	label.text = str(entry.get("name", "Equipment"))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.62, 1.0))
	panel.add_child(label)


func _style(bg: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	return style


func _rect_inside_view(rect: Rect2) -> bool:
	return rect.position.x >= 0.0 and rect.position.y >= 0.0 and rect.position.x + rect.size.x <= 640.0 and rect.position.y + rect.size.y <= 1136.0


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
