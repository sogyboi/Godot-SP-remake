extends Control

signal claim_requested
signal close_requested
signal card_info_requested(card: Dictionary)

const REFERENCE_SIZE := Vector2(600.0, 1000.0)
const FONT := preload("res://ref/assets/russia.ttf")

const COMMON_ATLAS_PATH := "res://ref/assets/medium/common.png"
const COMMON_FRAMES_PATH := "res://ref/assets/medium/common_parsed.json"
const CARD_ATLAS_PATH := "res://ref/assets/medium/card.png"
const CARD_FRAMES_PATH := "res://ref/assets/medium/card_parsed.json"
const EFFECT_ATLAS_PATH := "res://ref/assets/medium/effect.png"
const EFFECT_FRAMES_PATH := "res://ref/assets/medium/effect_parsed.json"
const ITEM_ATLAS_PATH := "res://ref/assets/medium/item_icon.png"
const ITEM_FRAMES_PATH := "res://ref/assets/medium/item_icon_parsed.json"
const GPH100_ATLAS_PATH := "res://ref/assets/medium/attendance_gph100.png"
const DEFAULT_CARD_ART_PATH := "res://ref/sprites/card_350.jpg"
const CARD_STANDARD_DECOR_SCENE := preload("res://scenes/CardStandardDecor.tscn")
const CARD_DECOR_ART_BASE_SIZE := Vector2(300.0, 390.0)
const CARD_GRADE_BADGE_POSITION := Vector2(-12.0, 10.0)
const CARD_GRADE_BADGE_SIZE := Vector2(74.0, 54.0)
const DEFAULT_CARD_STARS := 5
const REWARD_GRID_PATH := "res://ref/assets/og_attendance_calendar/attendance_calendar_reward_grid.png"
const CardHoverGleamControllerScript = preload("res://scripts/card_hover_gleam_controller.gd")
const CARD_GLEAM_SHADER = preload("res://shaders/card_hover_gleam.gdshader")

const IDA_ATTENDANCE_INFO_PARSE := "0x38cf38 AttendanceInfo::parse"
const IDA_ACTIVE_ATTENDANCE_SCENE := "0x21c50c TCG::SceneAttendance::drawPage"
const DEFAULT_COPY_LINES := [
	"If you miss a day, you can\nalways continue from your\ncurrent day.",
	"Your gift can be found under\nthe NEWS section.",
	"After receiving today's reward,\nyou can claim again after the\nnext daily reset.",
]
const DAY_REWARD_CENTERS := {
	1: Vector2(60.0, 653.0),
	2: Vector2(180.0, 653.0),
	3: Vector2(300.0, 653.0),
	4: Vector2(420.0, 653.0),
	5: Vector2(540.0, 653.0),
	6: Vector2(60.0, 823.0),
	7: Vector2(180.0, 823.0),
	8: Vector2(300.0, 823.0),
	9: Vector2(420.0, 823.0),
	10: Vector2(540.0, 812.0),
}
const CLAIM_BUTTON_RECT := Rect2(Vector2(137.0, 918.0), Vector2(154.0, 55.0))
const CLOSE_BUTTON_RECT := Rect2(Vector2(309.0, 918.0), Vector2(154.0, 55.0))
const ACTION_BUTTON_HOVER_SCALE := 1.045
const ACTION_BUTTON_HOVER_SECONDS := 0.08
const CARD_TYPE_FRAME_NODE_BY_KEY := {
	"warrior": "CardFrameHeroSwordM",
	"mage": "CardFrameHeroMagicM",
	"archer": "CardFrameHeroArcherM",
	"thief": "CardFrameHeroThiefM",
}
const CARD_GRADE_FRAME_BY_RARITY := {
	"N": "grade_n.png",
	"HN": "grade_n.png",
	"R": "grade_r.png",
	"SR": "grade_sr.png",
	"UR": "grade_ur.png",
	"T": "grade_t.png",
}

const GPH100_FRAMES := {
	"red_ring.png": {"rect": [641, 442, 116, 116], "rotated": false, "source_color_rect": [0, 0, 116, 116], "original_size": [116, 116]},
	"red_check.png": {"rect": [1000, 477, 23, 25], "rotated": false, "source_color_rect": [0, 0, 23, 25], "original_size": [23, 25]},
	"gray_bag.png": {"rect": [760, 440, 112, 88], "rotated": false, "source_color_rect": [0, 0, 112, 88], "original_size": [112, 88]},
	"gold_bag_clean.png": {"rect": [884, 500, 140, 60], "rotated": false, "source_color_rect": [0, 0, 140, 60], "original_size": [140, 60]},
	"color_wine.png": {"rect": [874, 557, 130, 103], "rotated": false, "source_color_rect": [0, 0, 130, 103], "original_size": [130, 103]},
}

var _canvas: Control
var _calendar_dynamic_root: Control
var _title_label: Label
var _date_label: Label
var _claim_button: TextureButton
var _claim_label: Label
var _close_button: TextureButton
var _close_label: Label
var _copy_labels: Array[Label] = []
var _snapshot: Dictionary = {}
var _blank_texture: Texture2D
var _atlas_images := {}
var _frame_sets := {}
var _texture_cache := {}
var _action_button_tweens := {}


func _ready() -> void:
	custom_minimum_size = REFERENCE_SIZE
	if _snapshot.is_empty():
		_snapshot = _default_snapshot()
	_blank_texture = _make_blank_texture()
	_load_frame_sets()
	_build_scene()
	_refresh_from_snapshot()
	_layout_to_viewport()
	get_viewport().size_changed.connect(_layout_to_viewport)


func configure(snapshot: Dictionary) -> void:
	refresh(snapshot)


func refresh(snapshot: Dictionary) -> void:
	_snapshot = snapshot.duplicate(true)
	if _canvas == null:
		return
	_refresh_from_snapshot()


func debug_claimable() -> bool:
	return _snapshot_can_claim()


func debug_current_claim_day() -> int:
	return _snapshot_current_claim_day()


func debug_claimed_days() -> Array:
	return _snapshot_claimed_days()


func debug_ok_label() -> String:
	return debug_claim_label()


func debug_claim_label() -> String:
	return _claim_label.text if _claim_label != null else ""


func debug_close_label() -> String:
	return _close_label.text if _close_label != null else ""


func debug_claim_button_enabled() -> bool:
	return _claim_button != null and not _claim_button.disabled


func debug_reference_size() -> Vector2:
	return REFERENCE_SIZE


func debug_ida_layout_summary() -> Dictionary:
	return {
		"calendar_payload_model": IDA_ATTENDANCE_INFO_PARSE,
		"active_attendance_scene": IDA_ACTIVE_ATTENDANCE_SCENE,
		"note": "IDA exposes the calendar payload model and active card-pick scene; this screenshot test scene uses recovered gph100/common/card atlas art at screenshot coordinates. Monthly reward cards use the shared CardStandardDecor chrome/stars from the other card menus. The event copy is localized to English for the remake. The claim and close buttons are generated to match the supplied screenshot style because the recovered common atlas button_blue frame is orange.",
		"fixture": {
			"begin": "2014/4/1",
			"end": "2014/4/30",
			"reward_card_catalog_id": _snapshot_featured_card_id(),
			"claimed_days": [1, 2],
			"today_day": 3,
		},
	}


func _default_snapshot() -> Dictionary:
	var days: Array = []
	var rewards := {
		1: {"reward_text": "Gold x2000", "reward_rows": [{"grant_kind": "profile_counter", "profile_key": "gold", "amount": 2000, "label": "Gold"}]},
		2: {"reward_text": "Gold x3000", "reward_rows": [{"grant_kind": "profile_counter", "profile_key": "gold", "amount": 3000, "label": "Gold"}]},
		3: {"reward_text": "Gold x2000", "reward_rows": [{"grant_kind": "profile_counter", "profile_key": "gold", "amount": 2000, "label": "Gold"}]},
		4: {"reward_text": "Gold x3000", "reward_rows": [{"grant_kind": "profile_counter", "profile_key": "gold", "amount": 3000, "label": "Gold"}]},
		5: {"reward_text": "Wine x1", "reward_rows": [{"grant_kind": "profile_counter", "profile_key": "wine", "amount": 1, "label": "Wine"}]},
		6: {"reward_text": "Gold x2000", "reward_rows": [{"grant_kind": "profile_counter", "profile_key": "gold", "amount": 2000, "label": "Gold"}]},
		7: {"reward_text": "Gold x3000", "reward_rows": [{"grant_kind": "profile_counter", "profile_key": "gold", "amount": 3000, "label": "Gold"}]},
		8: {"reward_text": "Gold x5000", "reward_rows": [{"grant_kind": "profile_counter", "profile_key": "gold", "amount": 5000, "label": "Gold"}]},
		9: {"reward_text": "Random Box x1", "reward_rows": [{"grant_kind": "profile_counter", "profile_key": "random_box", "amount": 1, "label": "Random Box"}]},
		10: {"reward_text": "Seraz x1", "reward_rows": [{"grant_kind": "catalog_card", "catalog_id": 350, "amount": 1, "label": "Seraz"}]},
	}
	var featured_card := _fallback_card_summary(350)
	for day in range(1, 11):
		var visual := "gold_bag"
		var catalog_id := 0
		match day:
			5:
				visual = "wine"
			9:
				visual = "random_box"
			10:
				visual = "catalog_card"
				catalog_id = 350
		var reward_info: Dictionary = rewards.get(day, {})
		days.append({
			"day": day,
			"visual": visual,
			"catalog_id": catalog_id,
			"card": featured_card.duplicate(true) if catalog_id > 0 else {},
			"reward_rows": (reward_info.get("reward_rows", []) as Array).duplicate(true) if reward_info.get("reward_rows", []) is Array else [],
			"reward_text": str(reward_info.get("reward_text", "")),
		})
	return {
		"event_id": "daily_seraz_10_day",
		"title": "Daily Event",
		"date_text": "Date: 2014/4/1 - 4/30",
		"featured_card_id": 350,
		"featured_card": featured_card,
		"total_days": 10,
		"current_day": 3,
		"current_claim_day": 3,
		"cycle_claimed_days": [1, 2],
		"can_claim": true,
		"already_claimed": false,
		"copy_lines": DEFAULT_COPY_LINES.duplicate(true),
		"days": days,
	}


func debug_required_art_present() -> bool:
	return (
		_frame_texture("common", "topic.png") != _blank_texture
		and _frame_texture("card", "grade_r.png") != _blank_texture
		and _frame_texture("item", "rewardicon_randombox.png") != _blank_texture
		and _frame_texture("gph100", "red_ring.png") != _blank_texture
		and _texture_from_path(_card_art_path(_snapshot_featured_card())) != _blank_texture
		and _texture_from_path(REWARD_GRID_PATH) != _blank_texture
	)


func debug_uses_standard_card_decor() -> bool:
	for node_name in ["FeaturedSerazCard", "Day10SerazReward"]:
		var card := find_child(node_name, true, false) as Control
		if card == null:
			return false
		var decor := card.get_node_or_null("CardDecor") as Control
		if decor == null:
			return false
		var star_row := decor.get_node_or_null("StarRow") as Control
		if star_row == null or not star_row.visible:
			return false
		var first_star := star_row.get_node_or_null("Star1") as CanvasItem
		if first_star == null or not first_star.visible:
			return false
	return true


func debug_day_reward_texts() -> Dictionary:
	var texts := {}
	for day_variant: Variant in _snapshot_days():
		var day_entry: Dictionary = day_variant if day_variant is Dictionary else {}
		var day := int(day_entry.get("day", 0))
		if day > 0:
			texts[day] = _reward_text_for_day(day_entry)
	return texts


func debug_featured_card_id() -> int:
	return _snapshot_featured_card_id()


func debug_bottom_button_hover_summary() -> Dictionary:
	return {
		"claim": _action_button_hover_summary(_claim_button, _claim_label),
		"close": _action_button_hover_summary(_close_button, _close_label),
	}


func debug_card_interaction_summary() -> Dictionary:
	var summary := {}
	for node_name in ["FeaturedSerazCard", "Day10SerazReward"]:
		var card := find_child(node_name, true, false) as Control
		var entry := {
			"exists": card != null,
			"clickable": false,
			"gleam": false,
			"catalog_id": 0,
		}
		if card != null:
			var hit := card.get_node_or_null("CardHitArea") as TextureButton
			entry["clickable"] = hit != null and not hit.disabled and hit.mouse_filter == Control.MOUSE_FILTER_STOP
			entry["catalog_id"] = _variant_int(card.get_meta("catalog_id", 0), 0)
			var decor := card.get_node_or_null("CardDecor") as Control
			if decor != null:
				var gleam := decor.get_node_or_null("FrameGleam") as TextureRect
				var controller := decor.get_node_or_null("CardGleamController")
				entry["gleam"] = gleam != null and gleam.visible and gleam.material is ShaderMaterial and controller != null
		summary[node_name] = entry
	return summary


func _action_button_hover_summary(button: TextureButton, label: Label) -> Dictionary:
	if button == null or label == null:
		return {"exists": false}
	return {
		"exists": true,
		"mouse_entered_connected": button.mouse_entered.get_connections().size() > 0,
		"mouse_exited_connected": button.mouse_exited.get_connections().size() > 0,
		"button_pivot": button.pivot_offset,
		"label_pivot": label.pivot_offset,
		"hover_scale": ACTION_BUTTON_HOVER_SCALE,
	}


func debug_node_rects() -> Dictionary:
	var rects := {}
	for node_name in [
		"AttendanceEventTitle",
		"FeaturedSerazCard",
		"AttendanceRewardGrid",
		"AttendanceClaimDayButton",
		"AttendanceCloseButton",
		"Day10SerazReward",
	]:
		var node := find_child(node_name, true, false) as Control
		if node != null:
			rects[node_name] = Rect2(node.position, node.size)
	return rects


func _build_scene() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP

	_canvas = Control.new()
	_canvas.name = "OGAttendanceCalendarExactCanvas"
	_canvas.size = REFERENCE_SIZE
	_canvas.custom_minimum_size = REFERENCE_SIZE
	add_child(_canvas)

	var black := ColorRect.new()
	black.name = "BlackBackdrop"
	black.color = Color.BLACK
	black.size = REFERENCE_SIZE
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(black)

	_build_title()
	_build_featured_card()
	_build_description()
	_build_calendar_grid()
	_build_action_buttons()


func _build_title() -> void:
	var topic := _add_texture(_canvas, "AttendanceEventTitleFrame", _frame_texture("common", "topic.png"), Vector2(21.0, 118.0), Vector2(558.0, 55.0))
	topic.stretch_mode = TextureRect.STRETCH_SCALE
	_title_label = _add_label(_canvas, "AttendanceEventTitle", _snapshot_title(), Vector2(105.0, 123.0), Vector2(390.0, 44.0), 31, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)


func _build_featured_card() -> void:
	_rebuild_featured_card()


func _rebuild_featured_card() -> void:
	if _canvas == null:
		return
	var existing := _canvas.get_node_or_null("FeaturedSerazCard")
	if existing != null:
		existing.free()
	_add_card(_canvas, "FeaturedSerazCard", Vector2(18.0, 203.0), Vector2(228.0, 303.0), true, _snapshot_featured_card(), true, "premium")


func _build_description() -> void:
	_date_label = _add_label(_canvas, "AttendanceDate", _snapshot_date_text(), Vector2(312.0, 240.0), Vector2(250.0, 30.0), 21, Color(0.86, 0.73, 0.55), HORIZONTAL_ALIGNMENT_LEFT)

	var copy := _snapshot_copy_lines()
	_copy_labels.clear()
	_copy_labels.append(_add_bullet(1, Vector2(265.0, 308.0), Vector2(292.0, 302.0), str(copy[0])))
	_copy_labels.append(_add_bullet(2, Vector2(265.0, 386.0), Vector2(292.0, 379.0), str(copy[1])))
	_copy_labels.append(_add_bullet(3, Vector2(265.0, 442.0), Vector2(292.0, 435.0), str(copy[2])))


func _build_calendar_grid() -> void:
	_add_texture(_canvas, "AttendanceRewardGrid", _texture_from_path(REWARD_GRID_PATH), Vector2(0.0, 533.0), Vector2(600.0, 367.5))
	_calendar_dynamic_root = Control.new()
	_calendar_dynamic_root.name = "AttendanceRewardDynamicRoot"
	_calendar_dynamic_root.position = Vector2.ZERO
	_calendar_dynamic_root.size = REFERENCE_SIZE
	_calendar_dynamic_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_calendar_dynamic_root)
	_rebuild_calendar_rewards()


func _build_action_buttons() -> void:
	_claim_button = _add_action_button("AttendanceClaimDayButton", CLAIM_BUTTON_RECT)
	_claim_button.pressed.connect(_on_claim_pressed)
	_claim_label = _add_label(_canvas, "AttendanceClaimDayText", _claim_button_label(), CLAIM_BUTTON_RECT.position, CLAIM_BUTTON_RECT.size, 22, Color(0.9, 0.95, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	_close_button = _add_action_button("AttendanceCloseButton", CLOSE_BUTTON_RECT)
	_close_button.pressed.connect(_on_close_pressed)
	_close_label = _add_label(_canvas, "AttendanceCloseText", _close_button_label(), CLOSE_BUTTON_RECT.position, CLOSE_BUTTON_RECT.size, 24, Color(0.9, 0.95, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	_prepare_action_button_hover(_claim_button, _claim_label)
	_prepare_action_button_hover(_close_button, _close_label)


func _add_action_button(node_name: String, button_rect: Rect2) -> TextureButton:
	var button := TextureButton.new()
	button.name = node_name
	button.position = button_rect.position
	button.size = button_rect.size
	button.texture_normal = _make_action_button_texture(false, roundi(button_rect.size.x), roundi(button_rect.size.y))
	button.texture_pressed = _make_action_button_texture(true, roundi(button_rect.size.x), roundi(button_rect.size.y))
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_canvas.add_child(button)
	return button


func _prepare_action_button_hover(button: TextureButton, label: Label) -> void:
	if button == null or label == null:
		return
	button.pivot_offset = button.size * 0.5
	label.pivot_offset = label.size * 0.5
	button.set_meta("hover_label_path", button.get_path_to(label))
	label.set_meta("hover_base_modulate", label.modulate)
	var entered := Callable(self, "_on_action_button_hover_changed").bind(button, true)
	if not button.mouse_entered.is_connected(entered):
		button.mouse_entered.connect(entered)
	var exited := Callable(self, "_on_action_button_hover_changed").bind(button, false)
	if not button.mouse_exited.is_connected(exited):
		button.mouse_exited.connect(exited)


func _on_action_button_hover_changed(button: TextureButton, hovered: bool) -> void:
	if button == null:
		return
	if button.disabled:
		hovered = false
	var label := _action_button_label_for(button)
	_set_action_button_hovered(button, label, hovered)


func _action_button_label_for(button: TextureButton) -> Label:
	if button == null or not button.has_meta("hover_label_path"):
		return null
	return button.get_node_or_null(button.get_meta("hover_label_path")) as Label


func _set_action_button_hovered(button: TextureButton, label: Label, hovered: bool) -> void:
	if button == null:
		return
	var target_scale := Vector2.ONE * (ACTION_BUTTON_HOVER_SCALE if hovered else 1.0)
	var button_target_modulate := Color(1.08, 1.08, 1.08, 1.0) if hovered else (Color.WHITE if not button.disabled else Color(0.62, 0.62, 0.62, 0.82))
	var label_base_modulate := Color.WHITE
	if label != null:
		label_base_modulate = label.get_meta("hover_base_modulate", Color.WHITE) as Color
	var label_target_modulate := Color(1.0, 0.98, 0.78, 1.0) if hovered else label_base_modulate
	var previous: Variant = _action_button_tweens.get(button)
	if previous is Tween:
		(previous as Tween).kill()
	var tween := create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", target_scale, ACTION_BUTTON_HOVER_SECONDS)
	tween.tween_property(button, "modulate", button_target_modulate, ACTION_BUTTON_HOVER_SECONDS)
	if label != null:
		tween.tween_property(label, "scale", target_scale, ACTION_BUTTON_HOVER_SECONDS)
		tween.tween_property(label, "modulate", label_target_modulate, ACTION_BUTTON_HOVER_SECONDS)
	_action_button_tweens[button] = tween


func _add_bullet(index: int, check_position: Vector2, text_position: Vector2, text: String) -> Label:
	_add_texture(_canvas, "BulletCheck%d" % index, _frame_texture("gph100", "red_check.png"), check_position, Vector2(26.0, 28.0))
	var label := _add_label(_canvas, "BulletCopy%d" % index, text, text_position, Vector2(286.0, 82.0), 19, Color(0.93, 0.91, 0.86), HORIZONTAL_ALIGNMENT_LEFT)
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.add_theme_constant_override("line_spacing", -3)
	return label


func _refresh_from_snapshot() -> void:
	if _snapshot.is_empty():
		_snapshot = _default_snapshot()
	if _title_label != null:
		_title_label.text = _snapshot_title()
	if _date_label != null:
		_date_label.text = _snapshot_date_text()
	_rebuild_featured_card()
	var copy := _snapshot_copy_lines()
	for index in range(mini(_copy_labels.size(), copy.size())):
		if _copy_labels[index] != null:
			_copy_labels[index].text = str(copy[index])
	if _claim_label != null:
		_claim_label.text = _claim_button_label()
	if _close_label != null:
		_close_label.text = _close_button_label()
	if _claim_button != null:
		_claim_button.disabled = not _snapshot_can_claim()
		_claim_button.modulate = Color.WHITE if _snapshot_can_claim() else Color(0.62, 0.62, 0.62, 0.82)
		if _claim_button.disabled:
			_set_action_button_hovered(_claim_button, _claim_label, false)
	if _close_button != null:
		_close_button.disabled = false
		_close_button.modulate = Color.WHITE
	_rebuild_calendar_rewards()


func _snapshot_title() -> String:
	return str(_snapshot.get("title", "Daily Event"))


func _snapshot_date_text() -> String:
	var text := str(_snapshot.get("date_text", "")).strip_edges()
	return text if text != "" else "Date: 2014/4/1 - 4/30"


func _snapshot_copy_lines() -> Array:
	var source: Array = _snapshot.get("copy_lines", []).duplicate(true) if _snapshot.get("copy_lines", []) is Array else []
	var result: Array = []
	for index in range(3):
		var text := str(source[index]) if index < source.size() else str(DEFAULT_COPY_LINES[index])
		result.append(text)
	return result


func _snapshot_claimed_days() -> Array:
	var source: Array = _snapshot.get("cycle_claimed_days", []).duplicate(true) if _snapshot.get("cycle_claimed_days", []) is Array else []
	var result: Array = []
	for day_variant: Variant in source:
		var day := int(day_variant)
		if day > 0 and not result.has(day):
			result.append(day)
	result.sort()
	return result


func _snapshot_current_claim_day() -> int:
	return clampi(int(_snapshot.get("current_claim_day", _snapshot.get("current_day", 1))), 1, 10)


func _snapshot_can_claim() -> bool:
	return bool(_snapshot.get("can_claim", false)) and not bool(_snapshot.get("already_claimed", false))


func _claim_button_label() -> String:
	return "CLAIM DAY"


func _close_button_label() -> String:
	return "CLOSE"


func _snapshot_days() -> Array:
	var days: Array = _snapshot.get("days", []).duplicate(true) if _snapshot.get("days", []) is Array else []
	if days.size() >= 10:
		return days
	return _default_snapshot().get("days", [])


func _rebuild_calendar_rewards() -> void:
	if _calendar_dynamic_root == null:
		return
	for child: Node in _calendar_dynamic_root.get_children():
		child.free()
	var claimed_days := _snapshot_claimed_days()
	var current_day := _snapshot_current_claim_day()
	var can_claim := _snapshot_can_claim()
	for day_variant: Variant in _snapshot_days():
		var day_entry: Dictionary = day_variant if day_variant is Dictionary else {}
		if day_entry.is_empty():
			continue
		var day := clampi(int(day_entry.get("day", 0)), 1, 10)
		var center: Vector2 = DAY_REWARD_CENTERS.get(day, Vector2.ZERO)
		if center == Vector2.ZERO:
			continue
		var claimed := claimed_days.has(day)
		_add_day_reward_visual(day, center, day_entry, claimed)
		if claimed:
			_add_claimed_day(center, true)
		elif can_claim and day == current_day:
			_add_texture_centered(_calendar_dynamic_root, "CurrentDayRedRing", _frame_texture("gph100", "red_ring.png"), center, Vector2(102.0, 102.0))
		_add_day_reward_label(day, center, day_entry)


func _add_day_reward_visual(day: int, center: Vector2, day_entry: Dictionary, claimed: bool) -> void:
	var visual := str(day_entry.get("visual", "gold_bag")).strip_edges().to_lower()
	match visual:
		"wine":
			_add_texture_centered(_calendar_dynamic_root, "Day%dWineReward" % day, _frame_texture("gph100", "color_wine.png"), center, Vector2(74.0, 74.0))
		"random_box":
			_add_texture_centered(_calendar_dynamic_root, "Day%dRandomBoxReward" % day, _frame_texture("item", "rewardicon_randombox.png"), center, Vector2(76.0, 70.0))
		"catalog_card":
			var card_position := center - Vector2(27.0, 36.0)
			if day == 10:
				card_position = Vector2(513.0, 776.0)
			_add_card(_calendar_dynamic_root, "Day%dSerazReward" % day, card_position, Vector2(54.0, 72.0), false, _card_data_for_day(day_entry), true, "muted")
		_:
			if claimed:
				_add_texture_centered(_calendar_dynamic_root, "Day%dClaimedGrayBag" % day, _frame_texture("gph100", "gray_bag.png"), center + Vector2(1.0, 1.0), Vector2(82.0, 64.0))
			else:
				_add_gold_bag(center, "Day%dGoldBagReward" % day)


func _add_day_reward_label(day: int, center: Vector2, day_entry: Dictionary) -> void:
	var text := _compact_reward_text(_reward_text_for_day(day_entry))
	if text == "":
		return
	var label_width := 110.0
	var label_height := 34.0
	var label_y := center.y + 42.0
	if day >= 6:
		label_y = center.y + 38.0
	if day == 10:
		label_y = center.y + 38.0
	var label := _add_label(
		_calendar_dynamic_root,
		"Day%dRewardText" % day,
		text,
		Vector2(center.x - label_width * 0.5, label_y),
		Vector2(label_width, label_height),
		10 if text.length() > 12 else 12,
		Color(1.0, 0.93, 0.62, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER
	)
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.clip_text = true
	label.add_theme_constant_override("line_spacing", -2)


func _on_claim_pressed() -> void:
	if _snapshot_can_claim():
		claim_requested.emit()


func _on_close_pressed() -> void:
	close_requested.emit()


func _add_claimed_day(center: Vector2, with_check: bool) -> void:
	_add_texture_centered(_calendar_dynamic_root, "ClaimedGrayBag", _frame_texture("gph100", "gray_bag.png"), center + Vector2(1.0, 1.0), Vector2(82.0, 64.0))
	_add_texture_centered(_calendar_dynamic_root, "ClaimedRedRing", _frame_texture("gph100", "red_ring.png"), center, Vector2(102.0, 102.0))
	if with_check:
		var check := _add_texture_centered(_calendar_dynamic_root, "ClaimedRedCheck", _frame_texture("gph100", "red_check.png"), center + Vector2(14.0, 0.0), Vector2(55.0, 60.0))
		check.rotation = -0.05


func _add_gold_bag(center: Vector2, node_name: String = "GoldBagReward") -> void:
	_add_texture_centered(_calendar_dynamic_root, node_name, _frame_texture("gph100", "gold_bag_clean.png"), center, Vector2(91.0, 60.0))


func _add_card(parent: Control, node_name: String, card_position: Vector2, card_size: Vector2, _large: bool, card_data: Dictionary = {}, interactive: bool = false, gleam_mode: String = "none") -> Control:
	var card := Control.new()
	card.name = node_name
	card.position = card_position
	card.size = card_size
	card.clip_contents = false
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.set_meta("catalog_id", _variant_int(card_data.get("catalog_id", card_data.get("id", 0)), 0))
	parent.add_child(card)

	var art_texture := _texture_from_path(_card_art_path(card_data))
	if art_texture == _blank_texture:
		art_texture = _texture_from_path(DEFAULT_CARD_ART_PATH)
	var art := _add_texture(card, "CardBack", art_texture, Vector2.ZERO, card_size)
	_add_standard_card_decor(card, art, card_data)
	var hit := _add_card_hit_area(card, card_data) if interactive else null
	if hit != null:
		_apply_card_gleam(card.get_node_or_null("CardDecor") as Control, card, art, card_data, hit, gleam_mode)
	return card


func _add_standard_card_decor(card: Control, art_node: Control, card_data: Dictionary) -> void:
	var decor := CARD_STANDARD_DECOR_SCENE.instantiate() as Control
	decor.name = "CardDecor"
	card.add_child(decor)
	_fit_standard_card_decor_to_art(decor, art_node)
	_apply_card_standard_card_decor(decor, card_data)


func _add_card_hit_area(card: Control, card_data: Dictionary) -> TextureButton:
	var hit := TextureButton.new()
	hit.name = "CardHitArea"
	hit.position = Vector2.ZERO
	hit.size = card.size
	hit.custom_minimum_size = card.size
	hit.texture_normal = _blank_texture
	hit.texture_pressed = _blank_texture
	hit.texture_hover = _blank_texture
	hit.ignore_texture_size = true
	hit.stretch_mode = TextureButton.STRETCH_SCALE
	hit.mouse_filter = Control.MOUSE_FILTER_STOP
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hit.focus_mode = Control.FOCUS_NONE
	hit.set_meta("catalog_id", _variant_int(card_data.get("catalog_id", card_data.get("id", 0)), 0))
	hit.pressed.connect(_on_card_pressed.bind(card_data.duplicate(true)))
	card.add_child(hit)
	hit.move_to_front()
	return hit


func _on_card_pressed(card_data: Dictionary) -> void:
	if card_data.is_empty():
		return
	card_info_requested.emit(card_data.duplicate(true))


func _fit_standard_card_decor_to_art(decor: Control, art_node: Control) -> void:
	decor.pivot_offset = Vector2.ZERO
	decor.rotation_degrees = 0.0
	decor.position = art_node.position
	decor.scale = Vector2(
		art_node.size.x / CARD_DECOR_ART_BASE_SIZE.x,
		art_node.size.y / CARD_DECOR_ART_BASE_SIZE.y
	)


func _apply_card_standard_card_decor(decor: Control, card_data: Dictionary) -> void:
	var frame := decor.get_node_or_null("CardtypeFrame") as TextureRect
	var type_frame_name := str(CARD_TYPE_FRAME_NODE_BY_KEY.get(_card_type_key(card_data), "CardFrameHeroMagicM"))
	var type_frame := decor.get_node_or_null("CardtypeFrame/%s" % type_frame_name) as Sprite2D
	if frame != null and type_frame != null and type_frame.texture != null:
		frame.texture = type_frame.texture
		frame.visible = true

	var grade_badge := decor.get_node_or_null("GradeBadge") as TextureRect
	if grade_badge != null:
		grade_badge.texture = _frame_texture("card", _card_grade_frame_name(card_data))
		grade_badge.scale = Vector2.ONE
		grade_badge.pivot_offset = Vector2.ZERO
		grade_badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		grade_badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		grade_badge.position = CARD_GRADE_BADGE_POSITION
		grade_badge.size = CARD_GRADE_BADGE_SIZE
		grade_badge.custom_minimum_size = CARD_GRADE_BADGE_SIZE
		grade_badge.visible = true

	var star_row := decor.get_node_or_null("StarRow") as Control
	if star_row != null:
		star_row.visible = true
		_set_standard_star_row(star_row, _card_stars(card_data))

	for hidden_name in ["EvolveBadge", "LevelArt", "LevelValue"]:
		var hidden_node := decor.get_node_or_null(hidden_name) as CanvasItem
		if hidden_node != null:
			hidden_node.visible = false


func _apply_card_gleam(decor: Control, card_root: Control, art_node: Control, card_data: Dictionary, input_root: Control, gleam_mode: String) -> void:
	if decor == null or card_root == null or art_node == null or input_root == null:
		return
	var clean_mode := gleam_mode.strip_edges().to_lower()
	if clean_mode == "" or clean_mode == "none" or clean_mode == "off":
		return
	var frame := decor.get_node_or_null("CardtypeFrame") as TextureRect
	if frame == null:
		return
	var gleam := decor.get_node_or_null("FrameGleam") as TextureRect
	if gleam == null:
		gleam = TextureRect.new()
		gleam.name = "FrameGleam"
		gleam.mouse_filter = Control.MOUSE_FILTER_IGNORE
		decor.add_child(gleam)
	gleam.texture = frame.texture
	gleam.position = frame.position
	gleam.size = frame.size
	gleam.scale = frame.scale
	gleam.pivot_offset = frame.pivot_offset
	gleam.stretch_mode = frame.stretch_mode
	gleam.expand_mode = frame.expand_mode
	gleam.visible = frame.visible
	gleam.z_index = frame.z_index + 5
	gleam.z_as_relative = frame.z_as_relative
	var material := gleam.material as ShaderMaterial
	if material == null or material.shader != CARD_GLEAM_SHADER:
		material = ShaderMaterial.new()
		material.shader = CARD_GLEAM_SHADER
		gleam.material = material
	var config := _card_gleam_config(_card_rarity(card_data))
	var mode_multiplier := 0.42 if clean_mode == "muted" else 1.0
	material.set_shader_parameter("gleam_color", config.get("accent", Color(1.0, 0.72, 0.22, 1.0)))
	material.set_shader_parameter("core_color", config.get("core", Color(1.0, 0.98, 0.78, 1.0)))
	material.set_shader_parameter("prism_strength", float(config.get("prism", 0.0)) * (0.35 if clean_mode == "muted" else 1.0))
	material.set_shader_parameter("edge_width", lerpf(0.042, 0.064, mode_multiplier))
	material.set_shader_parameter("hotspot_size", lerpf(0.1, 0.16, mode_multiplier))
	material.set_shader_parameter("sweep_width", lerpf(0.032, 0.052, mode_multiplier))
	material.set_shader_parameter("opacity", 0.52 if clean_mode == "muted" else 0.92)
	var controller := decor.get_node_or_null("CardGleamController")
	if controller == null:
		controller = CardHoverGleamControllerScript.new()
		controller.name = "CardGleamController"
		decor.add_child(controller)
	if controller.has_method("bind"):
		var premium_motion := clean_mode == "premium"
		controller.call("bind", art_node, material, {
			"input_root": input_root,
			"motion_enabled": premium_motion,
			"motion_targets": [art_node, decor] if premium_motion else [],
			"intensity": float(config.get("intensity", 1.0)) * mode_multiplier,
			"tilt_degrees": 4.2,
			"hover_scale": 1.025,
			"lift_pixels": 5.0,
			"parallax_pixels": 0.0,
		})
	input_root.move_to_front()


func _card_gleam_config(rarity: String) -> Dictionary:
	match rarity.strip_edges().to_upper():
		"R":
			return {"accent": Color(0.25, 0.66, 1.0, 1.0), "core": Color(0.88, 0.97, 1.0, 1.0), "prism": 0.0, "intensity": 0.86}
		"SR":
			return {"accent": Color(0.75, 0.32, 1.0, 1.0), "core": Color(1.0, 0.9, 1.0, 1.0), "prism": 0.1, "intensity": 0.98}
		"UR":
			return {"accent": Color(1.0, 0.34, 0.08, 1.0), "core": Color(1.0, 0.9, 0.34, 1.0), "prism": 0.0, "intensity": 1.1}
		_:
			return {"accent": Color(1.0, 0.72, 0.28, 1.0), "core": Color(1.0, 0.97, 0.72, 1.0), "prism": 0.0, "intensity": 0.64}


func _snapshot_featured_card_id() -> int:
	return _variant_int(_snapshot.get("featured_card_id", 350), 350)


func _snapshot_featured_card() -> Dictionary:
	var card_variant: Variant = _snapshot.get("featured_card", {})
	if card_variant is Dictionary:
		var card := (card_variant as Dictionary).duplicate(true)
		if not card.is_empty():
			return card
	return _fallback_card_summary(_snapshot_featured_card_id())


func _card_data_for_day(day_entry: Dictionary) -> Dictionary:
	var card_variant: Variant = day_entry.get("card", {})
	if card_variant is Dictionary:
		var card := (card_variant as Dictionary).duplicate(true)
		if not card.is_empty():
			return card
	var catalog_id := _variant_int(day_entry.get("catalog_id", _snapshot_featured_card_id()), _snapshot_featured_card_id())
	if catalog_id == _snapshot_featured_card_id():
		return _snapshot_featured_card()
	return _fallback_card_summary(catalog_id)


func _fallback_card_summary(catalog_id: int) -> Dictionary:
	var clean_id := maxi(catalog_id, 1)
	var name := "Seraz" if clean_id == 350 else "Card %d" % clean_id
	var art_path := "res://ref/sprites/card_%03d.jpg" % clean_id
	return {
		"catalog_id": clean_id,
		"id": clean_id,
		"name": name,
		"name_csv": "R - %ds %s" % [DEFAULT_CARD_STARS, name],
		"rarity": "R",
		"grade": "R",
		"stars": DEFAULT_CARD_STARS,
		"class": "mage",
		"class_name": "Mage",
		"card_art_path": art_path,
		"art_path": art_path,
	}


func _card_art_path(card_data: Dictionary) -> String:
	for key in ["card_art_path", "art_path"]:
		var path := str(card_data.get(key, "")).strip_edges()
		if path != "":
			return path
	var catalog_id := _variant_int(card_data.get("catalog_id", card_data.get("id", 350)), 350)
	if catalog_id > 0:
		return "res://ref/sprites/card_%03d.jpg" % catalog_id
	return DEFAULT_CARD_ART_PATH


func _card_rarity(card_data: Dictionary) -> String:
	for key in ["rarity", "grade"]:
		var rarity := str(card_data.get(key, "")).strip_edges().to_upper()
		if rarity != "":
			return rarity
	var name_csv := str(card_data.get("name_csv", "")).strip_edges()
	if name_csv != "":
		return name_csv.split(" ")[0].strip_edges().to_upper()
	return "R"


func _card_stars(card_data: Dictionary) -> int:
	var explicit := _variant_int(card_data.get("stars", 0), 0)
	if explicit > 0:
		return explicit
	var name_csv := str(card_data.get("name_csv", "")).strip_edges()
	for token_variant: Variant in name_csv.split(" "):
		var token := str(token_variant).strip_edges().to_lower()
		if token.ends_with("s"):
			var number_text := token.substr(0, token.length() - 1)
			if number_text.is_valid_int():
				return number_text.to_int()
	return DEFAULT_CARD_STARS


func _card_type_key(card_data: Dictionary) -> String:
	var haystack := "%s %s %s %s" % [
		str(card_data.get("type", "")),
		str(card_data.get("class", "")),
		str(card_data.get("class_name", "")),
		str(card_data.get("role_name", "")),
	]
	haystack = haystack.to_lower()
	if haystack.contains("archer") or haystack.contains("arrow") or haystack.contains("gunner"):
		return "archer"
	if haystack.contains("thief") or haystack.contains("rogue") or haystack.contains("assassin"):
		return "thief"
	if haystack.contains("warrior") or haystack.contains("sword") or haystack.contains("knight") or haystack.contains("fighter"):
		return "warrior"
	return "mage"


func _card_grade_frame_name(card_data: Dictionary) -> String:
	var frame_name := str(CARD_GRADE_FRAME_BY_RARITY.get(_card_rarity(card_data), "grade_r.png"))
	if _frame_texture("card", frame_name) == _blank_texture:
		return "grade_r.png"
	return frame_name


func _reward_text_for_day(day_entry: Dictionary) -> String:
	var explicit := str(day_entry.get("reward_text", "")).strip_edges()
	if explicit != "":
		return explicit
	var rows_variant: Variant = day_entry.get("reward_rows", [])
	if rows_variant is Array:
		var rows_text := _reward_text_from_rows(rows_variant as Array)
		if rows_text != "":
			return rows_text
	if str(day_entry.get("visual", "")).strip_edges().to_lower() == "catalog_card":
		return "%s x1" % _card_display_name(_card_data_for_day(day_entry))
	return ""


func _reward_text_from_rows(rows: Array) -> String:
	var lines: PackedStringArray = []
	for row_variant: Variant in rows:
		var row: Dictionary = row_variant if row_variant is Dictionary else {}
		if row.is_empty():
			continue
		var label := str(row.get("label", "Reward")).strip_edges()
		if label == "":
			label = "Reward"
		lines.append("%s x%d" % [label, maxi(_variant_int(row.get("amount", 1), 1), 1)])
	return "\n".join(lines)


func _compact_reward_text(text: String) -> String:
	return text.strip_edges().replace("\n", " / ")


func _card_display_name(card_data: Dictionary) -> String:
	var name := str(card_data.get("name", "")).strip_edges()
	if name != "":
		return name
	var name_csv := str(card_data.get("name_csv", "")).strip_edges()
	if name_csv != "":
		var marker_index := name_csv.find("s ")
		if marker_index >= 0 and marker_index + 2 < name_csv.length():
			return name_csv.substr(marker_index + 2).strip_edges()
		if name_csv.contains(" - "):
			return name_csv.split(" - ", false, 1)[0].strip_edges()
	return "Card %d" % _variant_int(card_data.get("catalog_id", card_data.get("id", 0)), 0)


func _variant_int(value: Variant, fallback: int = 0) -> int:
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


func _set_standard_star_row(star_row: Control, star_count: int) -> void:
	var clamped_count := clampi(star_count, 0, 5)
	for index in range(1, 6):
		var star := star_row.get_node_or_null("Star%d" % index) as CanvasItem
		if star != null:
			star.visible = index <= clamped_count
	for index in range(1, 3):
		var red_star := star_row.get_node_or_null("RedStar%d" % index) as CanvasItem
		if red_star != null:
			red_star.visible = false


func _make_action_button_texture(pressed: bool, width: int = 132, height: int = 55) -> Texture2D:
	var radius := 6.0
	var image := Image.create(width, height, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	var top := Color(0.0, 0.67, 1.0)
	var mid := Color(0.0, 0.42, 0.92)
	var bottom := Color(0.0, 0.20, 0.66)
	if pressed:
		top = Color(0.0, 0.34, 0.78)
		mid = Color(0.0, 0.48, 0.95)
		bottom = Color(0.0, 0.16, 0.52)
	for y in range(height):
		var y_ratio := float(y) / float(height - 1)
		var fill := top.lerp(mid, minf(y_ratio * 1.7, 1.0)) if y_ratio < 0.58 else mid.lerp(bottom, (y_ratio - 0.58) / 0.42)
		for x in range(width):
			var distance_to_edge := _rounded_rect_distance(Vector2(float(x), float(y)), Vector2(float(width), float(height)), radius)
			if distance_to_edge > 0.0:
				continue
			var edge := distance_to_edge > -2.0
			var inner_edge := distance_to_edge > -5.0
			if edge:
				image.set_pixel(x, y, Color(0.06, 0.02, 0.0, 1.0))
			elif inner_edge:
				image.set_pixel(x, y, Color(1.0, 0.74, 0.08, 1.0))
			else:
				image.set_pixel(x, y, fill)
	for y in range(8, 17):
		for x in range(9, width - 9):
			var current := image.get_pixel(x, y)
			image.set_pixel(x, y, current.lerp(Color.WHITE, 0.18))
	return ImageTexture.create_from_image(image)


func _rounded_rect_distance(point: Vector2, button_size: Vector2, radius: float) -> float:
	var half_size := button_size * 0.5
	var centered := point - half_size + Vector2(0.5, 0.5)
	var q := centered.abs() - (half_size - Vector2(radius, radius))
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - radius


func _load_frame_sets() -> void:
	_atlas_images["common"] = _load_atlas_image(COMMON_ATLAS_PATH)
	_atlas_images["card"] = _load_atlas_image(CARD_ATLAS_PATH)
	_atlas_images["effect"] = _load_atlas_image(EFFECT_ATLAS_PATH)
	_atlas_images["item"] = _load_atlas_image(ITEM_ATLAS_PATH)
	_atlas_images["gph100"] = _load_atlas_image(GPH100_ATLAS_PATH)
	_frame_sets["common"] = _read_frame_set(COMMON_FRAMES_PATH)
	_frame_sets["card"] = _read_frame_set(CARD_FRAMES_PATH)
	_frame_sets["effect"] = _read_frame_set(EFFECT_FRAMES_PATH)
	_frame_sets["item"] = _read_frame_set(ITEM_FRAMES_PATH)
	_frame_sets["gph100"] = GPH100_FRAMES


func _read_frame_set(path: String) -> Dictionary:
	var raw_text := FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(raw_text)
	var result := {}
	if typeof(data) != TYPE_DICTIONARY:
		return result
	for entry: Variant in data.get("sprites", []):
		if entry is Dictionary:
			var sprite_name := str((entry as Dictionary).get("sprite_name", ""))
			if sprite_name != "":
				result[sprite_name] = entry
	return result


func _load_atlas_image(path: String) -> Image:
	var image := Image.new()
	if image.load(ProjectSettings.globalize_path(path)) == OK:
		return image
	var texture := load(path) as Texture2D
	if texture != null:
		return texture.get_image()
	return Image.create(2, 2, false, Image.FORMAT_RGBA8)


func _texture_from_path(path: String) -> Texture2D:
	var cache_key := "file:%s" % path
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key]
	var image := _load_atlas_image(path)
	if image.get_width() <= 2 and image.get_height() <= 2:
		_texture_cache[cache_key] = _blank_texture
		return _blank_texture
	var texture := ImageTexture.create_from_image(image)
	_texture_cache[cache_key] = texture
	return texture


func _frame_texture(frame_set: String, sprite_name: String) -> Texture2D:
	var cache_key := "%s:%s" % [frame_set, sprite_name]
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key]
	var frame_data: Dictionary = _frame_sets.get(frame_set, {}).get(sprite_name, {})
	if frame_data.is_empty():
		_texture_cache[cache_key] = _blank_texture
		return _blank_texture
	var texture := _texture_from_frame_data(frame_set, frame_data)
	_texture_cache[cache_key] = texture
	return texture


func _texture_from_frame_data(frame_set: String, frame_data: Dictionary) -> Texture2D:
	var rect_values := _rect_values(frame_data)
	var source_values := _source_values(frame_data)
	var original_values := _original_values(frame_data)
	var rotated := bool(frame_data.get("rotated", false))
	var crop_width := rect_values[2]
	var crop_height := rect_values[3]
	if rotated:
		crop_width = source_values[3]
		crop_height = source_values[2]
	var atlas_image: Image = _atlas_images.get(frame_set)
	if atlas_image == null:
		return _blank_texture
	var cropped := atlas_image.get_region(Rect2i(rect_values[0], rect_values[1], crop_width, crop_height))
	var final_image := _rotate_image_ccw(cropped) if rotated else cropped
	if original_values[0] != final_image.get_width() or original_values[1] != final_image.get_height() or source_values[0] != 0 or source_values[1] != 0:
		var padded := Image.create(original_values[0], original_values[1], false, Image.FORMAT_RGBA8)
		padded.fill(Color(0.0, 0.0, 0.0, 0.0))
		padded.blit_rect(final_image, Rect2i(0, 0, final_image.get_width(), final_image.get_height()), Vector2i(source_values[0], source_values[1]))
		final_image = padded
	return ImageTexture.create_from_image(final_image)


func _rect_values(frame_data: Dictionary) -> Array[int]:
	if frame_data.has("rect") and frame_data["rect"] is Array:
		var values: Array = frame_data["rect"]
		return [int(values[0]), int(values[1]), int(values[2]), int(values[3])]
	var rect: Dictionary = frame_data.get("rect", {})
	return [int(rect.get("x", 0)), int(rect.get("y", 0)), int(rect.get("w", 0)), int(rect.get("h", 0))]


func _source_values(frame_data: Dictionary) -> Array[int]:
	if frame_data.has("source_color_rect") and frame_data["source_color_rect"] is Array:
		var values: Array = frame_data["source_color_rect"]
		return [int(values[0]), int(values[1]), int(values[2]), int(values[3])]
	var rect: Dictionary = frame_data.get("source_color_rect", {})
	return [int(rect.get("x", 0)), int(rect.get("y", 0)), int(rect.get("w", 0)), int(rect.get("h", 0))]


func _original_values(frame_data: Dictionary) -> Array[int]:
	if frame_data.has("original_size") and frame_data["original_size"] is Array:
		var values: Array = frame_data["original_size"]
		return [int(values[0]), int(values[1])]
	var size_data: Dictionary = frame_data.get("original_size", {})
	return [int(size_data.get("w", 0)), int(size_data.get("h", 0))]


func _rotate_image_ccw(image: Image) -> Image:
	var rotated := Image.create(image.get_height(), image.get_width(), false, Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			rotated.set_pixel(y, image.get_width() - 1 - x, image.get_pixel(x, y))
	return rotated


func _make_blank_texture() -> Texture2D:
	var image := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	return ImageTexture.create_from_image(image)


func _add_texture(parent: Control, node_name: String, texture: Texture2D, top_left: Vector2, node_size: Vector2) -> TextureRect:
	var rect := TextureRect.new()
	rect.name = node_name
	rect.position = top_left
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.texture = texture
	rect.size = node_size
	rect.custom_minimum_size = node_size
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	return rect


func _add_texture_centered(parent: Control, node_name: String, texture: Texture2D, center: Vector2, node_size: Vector2) -> TextureRect:
	return _add_texture(parent, node_name, texture, center - node_size * 0.5, node_size)


func _add_label(parent: Control, node_name: String, text: String, top_left: Vector2, node_size: Vector2, font_size: int, color: Color, horizontal_alignment: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.name = node_name
	label.text = text
	label.position = top_left
	label.size = node_size
	label.horizontal_alignment = horizontal_alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _layout_to_viewport() -> void:
	if _canvas == null:
		return
	var viewport_size := get_viewport_rect().size
	if viewport_size.x <= 1.0 or viewport_size.y <= 1.0:
		return
	var fit := minf(viewport_size.x / REFERENCE_SIZE.x, viewport_size.y / REFERENCE_SIZE.y)
	_canvas.scale = Vector2(fit, fit)
	_canvas.position = (viewport_size - REFERENCE_SIZE * fit) * 0.5
