extends Control
class_name SummonRevealOverlay

signal finished
signal summon_again_requested(tab_id: String, offer_index: int)

const VIEW_SIZE := Vector2(640.0, 1136.0)
const CARD_BACK_TEXTURE := preload("res://ref/sprites/card_back.png")

var card_renderer: Callable
var equipment_renderer: Callable

var _config: Dictionary = {}
var _entries: Array[Dictionary] = []
var _entry_hosts: Array[Control] = []
var _revealed_lookup := {}
var _selected_index := -1
var _skip_requested := false
var _final_grid_ready := false
var _playing := false
var _sequence_generation := 0
var _finish_emitted := false
var _summon_again_emitted := false
var _theme: Dictionary = {}

var _backdrop: ColorRect
var _stage_glow: ColorRect
var _spark_layer: Control
var _entry_layer: Control
var _flash: ColorRect
var _title_label: Label
var _subtitle_label: Label
var _pack_panel: Panel
var _pack_label: Label
var _pack_core: Panel
var _hero_panel: Panel
var _hero_content: Control
var _hero_badge: Label
var _inspect_panel: Panel
var _inspect_title: Label
var _inspect_meta: Label
var _inspect_stats: Label
var _inspect_body: Label
var _inspect_hint: Label
var _skip_button: Button
var _done_button: Button
var _again_button: Button


func _ready() -> void:
	_build_ui()
	visible = false


func play_summon_reveal(config: Dictionary) -> void:
	_build_ui()
	_sequence_generation += 1
	var sequence_generation := _sequence_generation
	_config = config.duplicate(true)
	_entries.clear()
	for entry_variant in config.get("entries", []):
		if entry_variant is Dictionary:
			_entries.append((entry_variant as Dictionary).duplicate(true))
	if _entries.is_empty():
		finish_now()
		return
	_theme = _theme_for_config(_config)
	_skip_requested = false
	_final_grid_ready = false
	_finish_emitted = false
	_summon_again_emitted = false
	_playing = true
	_selected_index = -1
	_revealed_lookup.clear()
	_clear_entry_hosts()
	_prepare_stage()
	visible = true
	call_deferred("_play_sequence_async", sequence_generation)


func show_pending(config: Dictionary = {}) -> void:
	_build_ui()
	_sequence_generation += 1
	_config = config.duplicate(true)
	_entries.clear()
	_playing = false
	_skip_requested = false
	_final_grid_ready = false
	_selected_index = -1
	_revealed_lookup.clear()
	_clear_entry_hosts()
	_clear_hero_content()
	_clear_sparks()
	_theme = _theme_for_config(_config)
	_apply_theme()
	visible = true
	_finish_emitted = false
	_summon_again_emitted = false
	move_to_front()
	_backdrop.modulate.a = 1.0
	_stage_glow.modulate.a = 1.0
	var flash_color: Color = _theme.get("flash", Color(1.0, 0.9, 0.48, 1.0))
	flash_color.a = 0.0
	_flash.color = flash_color
	_title_label.text = str(_config.get("title", "SUMMON REVEAL")).to_upper()
	_subtitle_label.text = "Preparing rewards..."
	_pack_label.text = "EQUIPMENT CRATE" if str(_config.get("tab_id", "")).strip_edges().to_lower() == "item" else "SUMMON PACK"
	_pack_panel.position = Vector2(150.0, 118.0)
	_pack_panel.scale = Vector2.ONE
	_pack_panel.pivot_offset = _pack_panel.size * 0.5
	_pack_panel.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_pack_core.scale = Vector2.ONE
	_pack_core.rotation_degrees = 0.0
	_pack_core.add_theme_stylebox_override("panel", _panel_style(Color(0.08, 0.035, 0.018, 0.96), _theme.get("accent", Color.ORANGE), 4, 16))
	_hero_panel.visible = false
	_inspect_panel.visible = false
	_skip_button.visible = false
	_done_button.visible = false
	_again_button.visible = false
	_done_button.disabled = false
	_again_button.disabled = false


func finish_now() -> void:
	if _finish_emitted:
		return
	_finish_emitted = true
	_sequence_generation += 1
	_playing = false
	_skip_requested = false
	_final_grid_ready = false
	_selected_index = -1
	_revealed_lookup.clear()
	visible = false
	if _done_button != null:
		_done_button.disabled = true
	if _again_button != null:
		_again_button.disabled = true
	_clear_entry_hosts()
	_clear_hero_content()
	_clear_sparks()
	finished.emit()


func debug_force_finish() -> void:
	_build_ui()
	_force_finish_sequence()


func debug_is_final_ready() -> bool:
	return _final_grid_ready


func debug_entry_count() -> int:
	return _entry_hosts.size()


func debug_revealed_count() -> int:
	return _revealed_lookup.size()


func debug_is_entry_revealed(index: int) -> bool:
	return _revealed_lookup.has(index)


func debug_hero_rect() -> Rect2:
	if _hero_panel == null:
		return Rect2()
	return Rect2(_hero_panel.position, _hero_panel.size)


func debug_entry_rect(index: int) -> Rect2:
	if index < 0 or index >= _entry_hosts.size():
		return Rect2()
	var host := _entry_hosts[index]
	return Rect2(host.position, host.size) if host != null else Rect2()


func debug_selected_index() -> int:
	return _selected_index


func debug_select_entry(index: int) -> void:
	_select_entry(index)


func debug_info_text() -> String:
	return "%s\n%s\n%s\n%s" % [
		_inspect_title.text if _inspect_title != null else "",
		_inspect_meta.text if _inspect_meta != null else "",
		_inspect_stats.text if _inspect_stats != null else "",
		_inspect_body.text if _inspect_body != null else "",
	]


func debug_press_summon_again() -> void:
	_on_summon_again_pressed()


func debug_press_skip() -> void:
	_request_skip_reveal()


func debug_press_tap_to_skip() -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	_handle_tap_to_skip_input(event)


func _gui_input(event: InputEvent) -> void:
	_handle_tap_to_skip_input(event)


func _on_skip_surface_gui_input(event: InputEvent) -> void:
	_handle_tap_to_skip_input(event)


func _handle_tap_to_skip_input(event: InputEvent) -> bool:
	if not _playing or _final_grid_ready:
		return false
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if not mouse_event.pressed or mouse_event.button_index != MOUSE_BUTTON_LEFT:
			return false
	elif event is InputEventScreenTouch:
		var touch_event := event as InputEventScreenTouch
		if not touch_event.pressed or touch_event.index != 0:
			return false
	else:
		return false
	_request_skip_reveal()
	accept_event()
	return true


func _build_ui() -> void:
	if _backdrop != null and is_instance_valid(_backdrop):
		return
	mouse_filter = Control.MOUSE_FILTER_STOP
	position = Vector2.ZERO
	size = VIEW_SIZE
	custom_minimum_size = VIEW_SIZE
	z_as_relative = false
	z_index = 1200

	_backdrop = ColorRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.position = Vector2.ZERO
	_backdrop.size = VIEW_SIZE
	_backdrop.color = Color(0.015, 0.01, 0.018, 0.92)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.gui_input.connect(_on_skip_surface_gui_input)
	add_child(_backdrop)

	_stage_glow = ColorRect.new()
	_stage_glow.name = "StageGlow"
	_stage_glow.position = Vector2(24.0, 104.0)
	_stage_glow.size = Vector2(592.0, 884.0)
	_stage_glow.color = Color(0.2, 0.1, 0.04, 0.22)
	_stage_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage_glow)

	_spark_layer = Control.new()
	_spark_layer.name = "SparkLayer"
	_spark_layer.position = Vector2.ZERO
	_spark_layer.size = VIEW_SIZE
	_spark_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_spark_layer)

	_pack_panel = Panel.new()
	_pack_panel.name = "PackPanel"
	_pack_panel.position = Vector2(150.0, 118.0)
	_pack_panel.size = Vector2(340.0, 184.0)
	_pack_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pack_panel)

	_pack_core = Panel.new()
	_pack_core.name = "PackCore"
	_pack_core.position = Vector2(72.0, 34.0)
	_pack_core.size = Vector2(196.0, 108.0)
	_pack_core.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pack_panel.add_child(_pack_core)

	_pack_label = _make_label("PackLabel", Vector2(18.0, 144.0), Vector2(304.0, 30.0), "SUMMON PACK", 17, HORIZONTAL_ALIGNMENT_CENTER)
	_pack_panel.add_child(_pack_label)

	_hero_panel = Panel.new()
	_hero_panel.name = "HeroPanel"
	_hero_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_panel.visible = false
	add_child(_hero_panel)

	_hero_badge = _make_label("HeroBadge", Vector2.ZERO, Vector2(160.0, 28.0), "FOCUS", 15, HORIZONTAL_ALIGNMENT_CENTER)
	_hero_panel.add_child(_hero_badge)

	_hero_content = Control.new()
	_hero_content.name = "HeroContent"
	_hero_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_panel.add_child(_hero_content)

	_entry_layer = Control.new()
	_entry_layer.name = "EntryLayer"
	_entry_layer.position = Vector2.ZERO
	_entry_layer.size = VIEW_SIZE
	_entry_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_entry_layer)

	_flash = ColorRect.new()
	_flash.name = "RarityFlash"
	_flash.position = Vector2.ZERO
	_flash.size = VIEW_SIZE
	_flash.color = Color(1.0, 0.9, 0.5, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)

	_title_label = _make_label("TitleLabel", Vector2(42.0, 42.0), Vector2(556.0, 44.0), "SUMMON REVEAL", 34, HORIZONTAL_ALIGNMENT_CENTER)
	add_child(_title_label)
	_subtitle_label = _make_label("SubtitleLabel", Vector2(64.0, 86.0), Vector2(512.0, 28.0), "The pack is opening...", 16, HORIZONTAL_ALIGNMENT_CENTER)
	add_child(_subtitle_label)

	_inspect_panel = Panel.new()
	_inspect_panel.name = "InspectPanel"
	_inspect_panel.position = Vector2(42.0, 786.0)
	_inspect_panel.size = Vector2(556.0, 210.0)
	_inspect_panel.visible = false
	_inspect_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_inspect_panel)
	_inspect_title = _make_label("InspectTitle", Vector2(22.0, 18.0), Vector2(512.0, 30.0), "REWARD", 24, HORIZONTAL_ALIGNMENT_LEFT)
	_inspect_panel.add_child(_inspect_title)
	_inspect_meta = _make_label("InspectMeta", Vector2(22.0, 52.0), Vector2(512.0, 24.0), "", 15, HORIZONTAL_ALIGNMENT_LEFT)
	_inspect_panel.add_child(_inspect_meta)
	_inspect_stats = _make_label("InspectStats", Vector2(22.0, 84.0), Vector2(512.0, 34.0), "", 18, HORIZONTAL_ALIGNMENT_LEFT)
	_inspect_panel.add_child(_inspect_stats)
	_inspect_body = _make_label("InspectBody", Vector2(22.0, 122.0), Vector2(512.0, 52.0), "", 14, HORIZONTAL_ALIGNMENT_LEFT)
	_inspect_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inspect_panel.add_child(_inspect_body)
	_inspect_hint = _make_label("InspectHint", Vector2(22.0, 178.0), Vector2(512.0, 22.0), "Hover or tap another revealed reward to inspect it.", 13, HORIZONTAL_ALIGNMENT_CENTER)
	_inspect_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inspect_panel.add_child(_inspect_hint)

	_skip_button = _make_button("SkipButton", Vector2(496.0, 42.0), Vector2(104.0, 48.0), "SKIP")
	_skip_button.pressed.connect(_on_skip_pressed)
	add_child(_skip_button)
	_done_button = _make_button("DoneButton", Vector2(108.0, 1026.0), Vector2(190.0, 58.0), "DONE")
	_done_button.pressed.connect(_on_done_pressed)
	add_child(_done_button)
	_again_button = _make_button("AgainButton", Vector2(342.0, 1026.0), Vector2(190.0, 58.0), "SUMMON AGAIN")
	_again_button.pressed.connect(_on_summon_again_pressed)
	add_child(_again_button)


func _layout_focus_surfaces() -> void:
	var single_pull := _entries.size() <= 1
	if single_pull:
		_hero_panel.position = Vector2(170.0, 146.0)
		_hero_panel.size = Vector2(300.0, 430.0)
		_inspect_panel.position = Vector2(56.0, 602.0)
		_inspect_panel.size = Vector2(528.0, 246.0)
	else:
		_hero_panel.position = Vector2(38.0, 146.0)
		_hero_panel.size = Vector2(264.0, 396.0)
		_inspect_panel.position = Vector2(322.0, 146.0)
		_inspect_panel.size = Vector2(280.0, 396.0)

	_hero_panel.pivot_offset = _hero_panel.size * 0.5
	_hero_badge.position = Vector2(18.0, 12.0)
	_hero_badge.size = Vector2(_hero_panel.size.x - 36.0, 28.0)
	_hero_content.position = Vector2(16.0, 48.0)
	_hero_content.size = _hero_panel.size - Vector2(32.0, 66.0)
	_layout_inspect_text(single_pull)


func _layout_inspect_text(single_pull: bool) -> void:
	var pad := 18.0
	var width := _inspect_panel.size.x - pad * 2.0
	var title_size := 24 if single_pull else 21
	var meta_size := 15 if single_pull else 13
	var stats_size := 17 if single_pull else 14
	var body_size := 14 if single_pull else 13
	_inspect_title.position = Vector2(pad, 18.0)
	_inspect_title.size = Vector2(width, 34.0)
	_inspect_title.add_theme_font_size_override("font_size", title_size)
	_inspect_meta.position = Vector2(pad, 58.0)
	_inspect_meta.size = Vector2(width, 42.0 if not single_pull else 28.0)
	_inspect_meta.add_theme_font_size_override("font_size", meta_size)
	_inspect_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inspect_stats.position = Vector2(pad, 102.0 if not single_pull else 92.0)
	_inspect_stats.size = Vector2(width, 54.0 if not single_pull else 34.0)
	_inspect_stats.add_theme_font_size_override("font_size", stats_size)
	_inspect_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inspect_body.position = Vector2(pad, 164.0 if not single_pull else 132.0)
	var hint_height := 34.0 if not single_pull else 24.0
	var body_bottom_gap := hint_height + 18.0
	_inspect_body.size = Vector2(width, _inspect_panel.size.y - _inspect_body.position.y - body_bottom_gap)
	_inspect_body.add_theme_font_size_override("font_size", body_size)
	_inspect_hint.position = Vector2(pad, _inspect_panel.size.y - hint_height - 10.0)
	_inspect_hint.size = Vector2(width, hint_height)
	_inspect_hint.add_theme_font_size_override("font_size", 12 if not single_pull else 13)


func _prepare_stage() -> void:
	_apply_theme()
	_backdrop.modulate.a = 0.0
	_stage_glow.modulate.a = 0.0
	var flash_color: Color = _theme.get("flash", Color(1.0, 0.9, 0.48, 1.0))
	flash_color.a = 0.0
	_flash.color = flash_color
	_layout_focus_surfaces()
	_title_label.text = str(_config.get("title", "SUMMON REVEAL")).to_upper()
	_subtitle_label.text = str(_config.get("offer_title", "Rewards are opening..."))
	_pack_label.text = "EQUIPMENT CRATE" if _contains_equipment_only() else "SUMMON PACK"
	_pack_panel.position = Vector2(150.0, 118.0)
	_pack_panel.scale = Vector2(0.76, 0.76)
	_pack_panel.pivot_offset = _pack_panel.size * 0.5
	_pack_panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_pack_core.scale = Vector2.ONE
	_pack_core.rotation_degrees = 0.0
	_pack_core.add_theme_stylebox_override("panel", _panel_style(Color(0.08, 0.035, 0.018, 0.96), _theme.get("accent", Color.ORANGE), 4, 16))
	_hero_panel.visible = false
	_hero_panel.scale = Vector2.ONE
	_clear_hero_content()
	_inspect_panel.visible = false
	_skip_button.visible = true
	_done_button.visible = false
	_again_button.visible = false
	_done_button.disabled = false
	_again_button.disabled = not bool(_config.get("can_summon_again", false))
	_clear_sparks()
	_make_sparks()


func _is_current_sequence(sequence_generation: int) -> bool:
	return sequence_generation == _sequence_generation and _playing


func _play_sequence_async(sequence_generation: int) -> void:
	await _play_intro(sequence_generation)
	if not _is_current_sequence(sequence_generation) or _final_grid_ready:
		return
	_create_entry_hosts()
	await _deal_entries(sequence_generation)
	if not _is_current_sequence(sequence_generation) or _final_grid_ready:
		return
	for index in range(_entry_hosts.size()):
		if not _is_current_sequence(sequence_generation) or _skip_requested or _final_grid_ready:
			return
		await _reveal_entry(sequence_generation, index)
	if _is_current_sequence(sequence_generation) and not _final_grid_ready:
		_force_finish_sequence(sequence_generation)


func _play_intro(sequence_generation: int) -> void:
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(_backdrop, "modulate:a", 1.0, 0.16)
	tween.tween_property(_stage_glow, "modulate:a", 1.0, 0.28)
	tween.tween_property(_pack_panel, "modulate:a", 1.0, 0.18)
	tween.tween_property(_pack_panel, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_pack_core, "rotation_degrees", -2.5, 0.16)
	await tween.finished
	if not _is_current_sequence(sequence_generation) or _skip_requested:
		return
	var pulse := create_tween()
	pulse.set_parallel(true)
	pulse.tween_property(_pack_core, "scale", Vector2(1.08, 1.08), 0.16).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(_pack_core, "rotation_degrees", 2.5, 0.16)
	pulse.chain().tween_property(_pack_core, "scale", Vector2.ONE, 0.16)
	pulse.parallel().tween_property(_pack_core, "rotation_degrees", 0.0, 0.16)
	await pulse.finished


func _create_entry_hosts() -> void:
	_clear_entry_hosts()
	for index in range(_entries.size()):
		var entry := _entries[index]
		var slot := _slot_rect(index, _entries.size())
		var host := Control.new()
		host.name = "RevealEntry%d" % index
		host.position = _pack_panel.position + _pack_panel.size * 0.5 - slot.size * 0.5
		host.size = slot.size
		host.scale = Vector2(0.18, 0.18)
		host.rotation_degrees = -18.0 + float(index % 5) * 9.0
		host.pivot_offset = slot.size * 0.5
		host.mouse_filter = Control.MOUSE_FILTER_STOP
		host.set_meta("entry_index", index)
		host.mouse_entered.connect(func() -> void:
			_select_entry(index)
		)
		host.gui_input.connect(func(event: InputEvent) -> void:
			if _handle_tap_to_skip_input(event):
				return
			if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
				_select_entry(index)
			elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
				_select_entry(index)
		)
		_entry_layer.add_child(host)
		_entry_hosts.append(host)
		_build_entry_faces(host, entry, index)


func _build_entry_faces(host: Control, entry: Dictionary, index: int) -> void:
	var shadow := Panel.new()
	shadow.name = "Shadow"
	shadow.position = Vector2(5.0, 7.0)
	shadow.size = host.size
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shadow.modulate = Color(0.0, 0.0, 0.0, 0.28)
	shadow.add_theme_stylebox_override("panel", _panel_style(Color(0.0, 0.0, 0.0, 0.5), Color(0.0, 0.0, 0.0, 0.0), 0, 12))
	host.add_child(shadow)

	var content := Control.new()
	content.name = "Content"
	content.position = Vector2.ZERO
	content.size = host.size
	content.visible = false
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(content)

	if str(entry.get("kind", "card")) == "equipment":
		if equipment_renderer.is_valid():
			equipment_renderer.call(content, entry, {"size": host.size, "index": index})
	else:
		if card_renderer.is_valid():
			card_renderer.call(content, _as_dictionary(entry.get("card", {})), {"size": host.size, "index": index, "is_new": bool(entry.get("is_new", false))})

	var back := Panel.new()
	back.name = "BackFace"
	back.position = Vector2.ZERO
	back.size = host.size
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_theme_stylebox_override("panel", _panel_style(Color(0.045, 0.035, 0.045, 0.98), _theme.get("accent", Color.ORANGE), 3, 12))
	host.add_child(back)

	var back_art := TextureRect.new()
	back_art.name = "BackArt"
	back_art.position = Vector2(8.0, 8.0)
	back_art.size = host.size - Vector2(16.0, 16.0)
	back_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	back_art.texture = CARD_BACK_TEXTURE
	back_art.modulate = Color(0.72, 0.94, 1.0, 1.0) if str(_config.get("tab_id", "")) == "card" else Color(1.0, 0.78, 0.44, 1.0)
	back.add_child(back_art)

	if str(entry.get("kind", "card")) == "equipment":
		var crate := _make_label("CrateLabel", Vector2(8.0, host.size.y * 0.32), Vector2(host.size.x - 16.0, 36.0), "ITEM", 19, HORIZONTAL_ALIGNMENT_CENTER)
		crate.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44, 1.0))
		back.add_child(crate)

	var status_text := "NEW" if bool(entry.get("is_new", false)) else "DUP"
	var status := _make_label("StatusBadge", Vector2(5.0, 4.0), Vector2(minf(76.0, host.size.x - 10.0), 24.0), status_text, 14, HORIZONTAL_ALIGNMENT_CENTER)
	status.add_theme_color_override("font_color", Color(1.0, 0.93, 0.28, 1.0) if status_text == "NEW" else Color(0.75, 0.9, 1.0, 1.0))
	status.visible = false
	host.add_child(status)


func _deal_entries(sequence_generation: int) -> void:
	var longest := 0.0
	for index in range(_entry_hosts.size()):
		if not _is_current_sequence(sequence_generation):
			return
		var host := _entry_hosts[index]
		if host == null or not is_instance_valid(host) or host.is_queued_for_deletion():
			continue
		var slot := _slot_rect(index, _entry_hosts.size())
		var delay := 0.035 * float(index)
		longest = maxf(longest, delay + 0.36)
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_interval(delay)
		tween.tween_property(host, "position", slot.position, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(host, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(host, "rotation_degrees", 0.0, 0.32).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(longest).timeout


func _reveal_entry(sequence_generation: int, index: int) -> void:
	if not _is_current_sequence(sequence_generation) or index < 0 or index >= _entry_hosts.size():
		return
	var entry := _entries[index]
	var host := _entry_hosts[index]
	if host == null or not is_instance_valid(host) or host.is_queued_for_deletion():
		return
	_subtitle_label.text = "Opening reward %d / %d" % [index + 1, _entry_hosts.size()]
	_reveal_host_now(host, index)
	_select_entry(index)
	_play_reveal_flash(entry, host)
	var wait_seconds := _reveal_wait_seconds(entry)
	await get_tree().create_timer(wait_seconds).timeout


func _force_finish_sequence(sequence_generation: int = -1) -> void:
	if sequence_generation >= 0 and sequence_generation != _sequence_generation:
		return
	if _final_grid_ready:
		return
	if _entry_hosts.is_empty():
		_create_entry_hosts()
	for index in range(_entry_hosts.size()):
		var host := _entry_hosts[index]
		var slot := _slot_rect(index, _entry_hosts.size())
		host.position = slot.position
		host.size = slot.size
		host.scale = Vector2.ONE
		host.rotation_degrees = 0.0
		_reveal_host_now(host, index)
	_final_grid_ready = true
	_playing = false
	_skip_requested = true
	_skip_button.visible = false
	_done_button.visible = true
	_again_button.visible = true
	_done_button.disabled = false
	_again_button.disabled = not bool(_config.get("can_summon_again", false))
	_inspect_panel.visible = true
	_subtitle_label.text = "%d reward%s revealed" % [_entries.size(), "" if _entries.size() == 1 else "s"]
	_select_entry(_best_entry_index())


func _reveal_host_now(host: Control, index: int) -> void:
	if host == null:
		return
	_revealed_lookup[index] = true
	var back := host.get_node_or_null("BackFace") as Control
	var content := host.get_node_or_null("Content") as Control
	var status := host.get_node_or_null("StatusBadge") as Label
	if back != null:
		back.visible = false
	if content != null:
		content.visible = true
	if status != null:
		status.visible = true
	host.set_meta("revealed", true)
	host.modulate = Color.WHITE


func _play_reveal_flash(entry: Dictionary, host: Control) -> void:
	var rarity := str(entry.get("rarity", "N")).strip_edges().to_upper()
	var accent: Color = _rarity_color(rarity)
	var pop := create_tween()
	pop.set_parallel(true)
	pop.tween_property(host, "scale", Vector2(1.08, 1.08), 0.08)
	pop.chain().tween_property(host, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _hero_panel != null and _hero_panel.visible:
		var hero_pop := create_tween()
		hero_pop.tween_property(_hero_panel, "scale", Vector2(1.035, 1.035), 0.08)
		hero_pop.tween_property(_hero_panel, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _rarity_rank(rarity) >= _rarity_rank("SR"):
		accent.a = 0.0
		_flash.color = accent
		var flash_tween := create_tween()
		flash_tween.tween_property(_flash, "color:a", 0.42 if _rarity_rank(rarity) >= _rarity_rank("UR") else 0.24, 0.06)
		flash_tween.tween_property(_flash, "color:a", 0.0, 0.24)


func _select_entry(index: int) -> void:
	if index < 0 or index >= _entries.size():
		return
	if not _revealed_lookup.has(index):
		return
	_selected_index = index
	for host_index in range(_entry_hosts.size()):
		var host := _entry_hosts[host_index]
		if host == null:
			continue
		var selected := host_index == index
		host.z_index = 20 if selected else 0
		if _final_grid_ready:
			host.scale = Vector2(1.045, 1.045) if selected else Vector2.ONE
	_show_hero_entry(_entries[index])
	_show_entry_info(_entries[index])


func _show_hero_entry(entry: Dictionary) -> void:
	if _hero_panel == null or _hero_content == null:
		return
	_hero_panel.visible = true
	_clear_hero_content()
	var rarity := str(entry.get("rarity", "N")).strip_edges().to_upper()
	var accent := _rarity_color(rarity)
	var soft: Color = _theme.get("soft", Color(0.08, 0.04, 0.02, 0.92))
	_hero_panel.add_theme_stylebox_override("panel", _panel_style(Color(soft.r * 0.7, soft.g * 0.7, soft.b * 0.7, 0.98), accent, 4, 20))
	var kind := str(entry.get("kind", "card"))
	if kind == "equipment":
		_hero_badge.text = "NEW EQUIPMENT"
		_hero_badge.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42, 1.0))
		if equipment_renderer.is_valid():
			equipment_renderer.call(_hero_content, entry, {"size": _hero_content.size, "hero": true})
	else:
		_hero_badge.text = ("NEW CARD" if bool(entry.get("is_new", false)) else "DUPLICATE") + "  /  " + _player_rarity(rarity)
		_hero_badge.add_theme_color_override("font_color", accent.lightened(0.28))
		if card_renderer.is_valid():
			card_renderer.call(_hero_content, _as_dictionary(entry.get("card", {})), {"size": _hero_content.size, "hero": true, "is_new": bool(entry.get("is_new", false))})


func _show_entry_info(entry: Dictionary) -> void:
	_inspect_panel.visible = true
	var kind := str(entry.get("kind", "card"))
	if kind == "equipment":
		var item := _as_dictionary(entry.get("item", {}))
		var stats := _as_dictionary(item.get("stats", {}))
		var stat_parts: PackedStringArray = []
		if int(stats.get("atk", 0)) > 0:
			stat_parts.append("ATK +%d" % int(stats.get("atk", 0)))
		if int(stats.get("hp", 0)) > 0:
			stat_parts.append("HP +%d" % int(stats.get("hp", 0)))
		if stat_parts.is_empty():
			stat_parts.append("Utility equipment")
		_inspect_title.text = str(entry.get("name", item.get("name", "Equipment")))
		_inspect_meta.text = "EQUIPMENT  /  %s" % str(entry.get("class_label", "ANY CLASS"))
		_inspect_stats.text = "   ".join(stat_parts)
		_inspect_body.text = str(item.get("description", "Equipment added to your inventory."))
		_inspect_hint.text = "Tap another item to inspect."
		return

	var card := _as_dictionary(entry.get("card", {}))
	var rarity := _player_rarity(str(entry.get("rarity", card.get("rarity", "N"))))
	var status := "NEW" if bool(entry.get("is_new", false)) else "Duplicate"
	var evolution := str(entry.get("evolution_name", "")).strip_edges()
	_inspect_title.text = str(card.get("name", entry.get("name", "Card")))
	_inspect_meta.text = "%s  /  %s  /  %s" % [
		rarity,
		str(card.get("class_name", card.get("role_name", "CLASS"))).to_upper(),
		status,
	]
	_inspect_stats.text = "ATK %d    HP %d    COST %d" % [
		int(card.get("atk", 0)),
		int(card.get("hp", 0)),
		int(card.get("cost", 0)),
	]
	var body_parts: PackedStringArray = []
	var skill_name := _clean_card_skill_name(card)
	if skill_name != "":
		body_parts.append("Skill: %s" % skill_name)
	if evolution != "":
		body_parts.append("Evolves into: %s" % evolution)
	if body_parts.is_empty():
		body_parts.append("Added to your collection.")
	_inspect_body.text = "\n".join(body_parts)
	_inspect_hint.text = "Tap another card to inspect."


func _on_skip_pressed() -> void:
	_request_skip_reveal()


func _request_skip_reveal() -> void:
	if _final_grid_ready:
		return
	_skip_requested = true
	_force_finish_sequence()


func _on_done_pressed() -> void:
	finish_now()


func _on_summon_again_pressed() -> void:
	if _summon_again_emitted or _again_button.disabled:
		return
	_summon_again_emitted = true
	_again_button.disabled = true
	_done_button.disabled = true
	summon_again_requested.emit(str(_config.get("tab_id", "")), int(_config.get("offer_index", -1)))
	finish_now()


func _clear_entry_hosts() -> void:
	if _entry_layer == null:
		return
	for child in _entry_layer.get_children():
		child.queue_free()
	_entry_hosts.clear()


func _clear_hero_content() -> void:
	if _hero_content == null:
		return
	for child in _hero_content.get_children():
		child.queue_free()


func _clear_sparks() -> void:
	if _spark_layer == null:
		return
	for child in _spark_layer.get_children():
		var active_tween: Variant = child.get_meta("summon_reveal_spark_tween") if child.has_meta("summon_reveal_spark_tween") else null
		if active_tween is Tween and is_instance_valid(active_tween):
			(active_tween as Tween).kill()
		child.queue_free()


func _make_sparks() -> void:
	var accent: Color = _theme.get("accent", Color.ORANGE)
	for index in range(22):
		var spark := ColorRect.new()
		spark.name = "Spark%d" % index
		spark.size = Vector2(4.0 + float(index % 3) * 2.0, 4.0 + float(index % 2) * 2.0)
		spark.position = Vector2(58.0 + float((index * 83) % 520), 128.0 + float((index * 47) % 690))
		spark.color = Color(accent.r, accent.g, accent.b, 0.16 + float(index % 5) * 0.035)
		spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_spark_layer.add_child(spark)
		var tween := create_tween()
		tween.set_loops()
		tween.tween_property(spark, "modulate:a", 0.18, 0.8 + float(index % 4) * 0.1)
		tween.tween_property(spark, "modulate:a", 0.62, 0.8 + float(index % 4) * 0.1)
		spark.set_meta("summon_reveal_spark_tween", tween)


func _slot_rect(index: int, count: int) -> Rect2:
	if count <= 1:
		return Rect2(Vector2(266.0, 870.0), Vector2(108.0, 150.0))
	if count <= 5:
		var slot_size := Vector2(96.0, 134.0)
		var gap := 16.0
		var total_width := slot_size.x * float(count) + gap * float(count - 1)
		var start_x := (VIEW_SIZE.x - total_width) * 0.5
		var center := (float(count) - 1.0) * 0.5
		var y: float = 632.0 + abs(float(index) - center) * 12.0
		return Rect2(Vector2(start_x + float(index) * (slot_size.x + gap), y), slot_size)
	var size10 := Vector2(88.0, 122.0)
	var gap_x := 12.0
	var gap_y := 16.0
	var col: int = index % 5
	var row: int = int(floor(float(index) / 5.0))
	var total_width10 := size10.x * 5.0 + gap_x * 4.0
	var start_x10 := (VIEW_SIZE.x - total_width10) * 0.5
	return Rect2(Vector2(start_x10 + float(col) * (size10.x + gap_x), 596.0 + float(row) * (size10.y + gap_y)), size10)


func _best_entry_index() -> int:
	var best_index := 0
	var best_rank := -1
	for index in range(_entries.size()):
		var rank := _rarity_rank(str(_entries[index].get("rarity", "N")))
		if rank >= best_rank:
			best_rank = rank
			best_index = index
	return best_index


func _reveal_wait_seconds(entry: Dictionary) -> float:
	var rank := _rarity_rank(str(entry.get("rarity", "N")))
	if rank >= _rarity_rank("UR"):
		return 0.46
	if rank >= _rarity_rank("SR"):
		return 0.34
	return 0.2


func _contains_equipment_only() -> bool:
	if _entries.is_empty():
		return false
	for entry in _entries:
		if str(entry.get("kind", "")) != "equipment":
			return false
	return true


func _theme_for_config(config: Dictionary) -> Dictionary:
	var tab_id := str(config.get("tab_id", "")).strip_edges().to_lower()
	var best_rarity := str(config.get("best_rarity", "N")).strip_edges().to_upper()
	var rarity_accent := _rarity_color(best_rarity)
	if tab_id == "item":
		return {
			"accent": Color(0.82, 0.46, 1.0, 1.0),
			"soft": Color(0.22, 0.08, 0.32, 0.86),
			"flash": Color(0.9, 0.62, 1.0, 1.0),
		}
	if tab_id == "gold":
		return {
			"accent": Color(1.0, 0.58, 0.16, 1.0),
			"soft": Color(0.22, 0.09, 0.018, 0.88),
			"flash": rarity_accent,
		}
	return {
		"accent": Color(0.38, 0.88, 1.0, 1.0),
		"soft": Color(0.028, 0.1, 0.18, 0.88),
		"flash": rarity_accent,
	}


func _apply_theme() -> void:
	var accent: Color = _theme.get("accent", Color.ORANGE)
	var soft: Color = _theme.get("soft", Color(0.1, 0.04, 0.02, 0.9))
	_stage_glow.color = Color(soft.r, soft.g, soft.b, 0.54)
	_pack_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.035, 0.02, 0.02, 0.96), accent, 3, 18))
	_inspect_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.04, 0.025, 0.018, 0.98), accent, 3, 14))
	_style_button(_skip_button, Color(0.16, 0.08, 0.025, 0.96), accent)
	_style_button(_done_button, Color(0.08, 0.16, 0.08, 0.96), Color(0.48, 1.0, 0.56, 1.0))
	_style_button(_again_button, Color(0.18, 0.08, 0.025, 0.96), accent)


func _make_label(node_name: String, pos: Vector2, label_size: Vector2, text: String, font_size: int, align: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.name = node_name
	label.position = pos
	label.size = label_size
	label.text = text
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72, 1.0))
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.95))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _make_button(node_name: String, pos: Vector2, button_size: Vector2, text: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.position = pos
	button.size = button_size
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Color(1.0, 0.96, 0.78, 1.0))
	return button


func _style_button(button: Button, bg: Color, border: Color) -> void:
	if button == null:
		return
	button.add_theme_stylebox_override("normal", _panel_style(bg, border, 2, 10))
	button.add_theme_stylebox_override("hover", _panel_style(bg.lightened(0.08), border.lightened(0.16), 2, 10))
	button.add_theme_stylebox_override("pressed", _panel_style(bg.darkened(0.12), border, 2, 10))
	button.add_theme_stylebox_override("disabled", _panel_style(Color(bg.r, bg.g, bg.b, 0.42), Color(border.r, border.g, border.b, 0.35), 2, 10))


func _panel_style(bg: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(width)
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style


func _player_rarity(rarity: String) -> String:
	var normalized := rarity.strip_edges().to_upper()
	return "Normal+" if normalized == "HN" else normalized


func _clean_card_skill_name(card: Dictionary) -> String:
	var candidates: Array[Variant] = []
	for key in ["skill", "new_skill"]:
		var value: Variant = card.get(key, null)
		if value is Dictionary:
			var skill_dict := value as Dictionary
			for dict_key in ["display_name", "skill_name", "name", "description", "popup_description"]:
				candidates.append(skill_dict.get(dict_key, ""))
		else:
			candidates.append(value)
	for key in ["battle_skill_name", "skill_name"]:
		candidates.append(card.get(key, ""))
	for value in candidates:
		var text := str(value).strip_edges()
		if text == "":
			continue
		var lower := text.to_lower()
		if text.begins_with("{") or text.contains('"') or lower == "none" or lower == "null":
			continue
		text = text.replace("_", " ").strip_edges()
		if text.to_upper().begins_with("BA SK") or text.to_lower().contains("soon"):
			continue
		return text.to_upper()
	return ""


func _rarity_rank(rarity: String) -> int:
	var order := ["N", "HN", "R", "SR", "UR", "SS", "SSR", "LEGEND"]
	var index := order.find(rarity.strip_edges().to_upper())
	return index if index >= 0 else 0


func _rarity_color(rarity: String) -> Color:
	match rarity.strip_edges().to_upper():
		"HN":
			return Color(1.0, 0.82, 0.34, 1.0)
		"R":
			return Color(0.28, 0.68, 1.0, 1.0)
		"SR":
			return Color(0.82, 0.42, 1.0, 1.0)
		"UR", "SS", "SSR", "LEGEND":
			return Color(1.0, 0.58, 0.14, 1.0)
		_:
			return Color(1.0, 0.74, 0.34, 1.0)


func _as_dictionary(value: Variant) -> Dictionary:
	return value as Dictionary if value is Dictionary else {}
