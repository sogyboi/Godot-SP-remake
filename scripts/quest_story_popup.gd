extends Control

signal confirmed(event_id: String)
signal cancelled(event_id: String)

const DISPLAY_FONT_PATH := "res://ref/assets/russia.ttf"
const DEFAULT_PRIMARY_TEXT := "OK"
const BASE_PANEL_SIZE := Vector2(340.0, 320.0)
const PANEL_MARGIN_X := 32.0
const PANEL_MARGIN_Y := 108.0
const PANEL_TOP_BIAS := -64.0
const PANEL_MIN_SCALE := 1.0
const PANEL_MAX_SCALE := 1.85

var _display_font: FontFile
var _event_data: Dictionary = {}
var _pages: Array = []
var _page_index := 0
var _layout_in_progress := false


func _ready() -> void:
	_display_font = load(DISPLAY_FONT_PATH) as FontFile
	_apply_fonts()
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_apply_layout()
	$Panel/PrimaryButton.pressed.connect(_on_primary_pressed)
	$Panel/SecondaryButton.pressed.connect(_on_secondary_pressed)
	visible = false


func show_event(event_data: Dictionary) -> void:
	_event_data = event_data.duplicate(true)
	var pages_variant: Variant = _event_data.get("pages", [])
	_pages = (pages_variant as Array).duplicate(true) if pages_variant is Array else []
	_page_index = 0
	_refresh_content()
	_apply_layout()
	move_to_front()
	visible = true


func hide_popup() -> void:
	visible = false
	_event_data.clear()
	_pages.clear()
	_page_index = 0


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_apply_layout()


func _refresh_content() -> void:
	var title_text := str(_event_data.get("title", "STORY"))
	var page: Dictionary = {}
	if not _pages.is_empty():
		page = _pages[clampi(_page_index, 0, _pages.size() - 1)]
	$Panel/HeaderLabel.text = title_text
	$Panel/StoryTitleLabel.text = str(page.get("title", title_text))
	$Panel/SpeakerLabel.text = str(page.get("speaker", ""))
	$Panel/BodyLabel.text = str(page.get("body", ""))
	var page_count := maxi(_pages.size(), 1)
	$Panel/PageLabel.text = "%d / %d" % [_page_index + 1, page_count]
	$Panel/PageLabel.visible = page_count > 1
	_apply_portrait(str(page.get("portrait_path", "")))

	var primary_label := DEFAULT_PRIMARY_TEXT
	if _page_index < page_count - 1:
		primary_label = "NEXT"
	else:
		primary_label = str(_event_data.get("primary_text", DEFAULT_PRIMARY_TEXT))
	_set_button_label($Panel/PrimaryButton, primary_label)

	var secondary_text := ""
	if _page_index >= page_count - 1:
		secondary_text = str(_event_data.get("secondary_text", ""))
	$Panel/SecondaryButton.visible = secondary_text != ""
	_set_button_label($Panel/SecondaryButton, secondary_text)
	_layout_action_buttons()


func _apply_portrait(path: String) -> void:
	var portrait := $Panel/Portrait as TextureRect
	if path == "" or not ResourceLoader.exists(path):
		portrait.visible = false
		return
	portrait.texture = load(path) as Texture2D
	portrait.visible = portrait.texture != null


func _on_primary_pressed() -> void:
	var page_count := maxi(_pages.size(), 1)
	if _page_index < page_count - 1:
		_page_index += 1
		_refresh_content()
		return
	var event_id := str(_event_data.get("event_id", ""))
	hide_popup()
	confirmed.emit(event_id)


func _on_secondary_pressed() -> void:
	var event_id := str(_event_data.get("event_id", ""))
	hide_popup()
	cancelled.emit(event_id)


func _apply_fonts() -> void:
	if _display_font == null:
		return
	for node in _labels():
		if node is Label:
			node.add_theme_font_override("font", _display_font)


func _apply_layout() -> void:
	if _layout_in_progress:
		return
	var view_size := _view_size()
	if view_size.x <= 0.0 or view_size.y <= 0.0:
		return
	_layout_in_progress = true

	if size != view_size:
		size = view_size
	if custom_minimum_size != view_size:
		custom_minimum_size = view_size

	var shade := $Shade as ColorRect
	if shade != null:
		if shade.position != Vector2.ZERO:
			shade.position = Vector2.ZERO
		if shade.size != view_size:
			shade.size = view_size
		shade.mouse_filter = Control.MOUSE_FILTER_STOP

	var panel := $Panel as Control
	if panel == null:
		_layout_in_progress = false
		return
	if panel.size != BASE_PANEL_SIZE:
		panel.size = BASE_PANEL_SIZE
	if panel.custom_minimum_size != BASE_PANEL_SIZE:
		panel.custom_minimum_size = BASE_PANEL_SIZE
	panel.pivot_offset = Vector2.ZERO

	var available_width := maxf(view_size.x - PANEL_MARGIN_X * 2.0, BASE_PANEL_SIZE.x)
	var available_height := maxf(view_size.y - PANEL_MARGIN_Y * 2.0, BASE_PANEL_SIZE.y)
	var scale_factor := minf(available_width / BASE_PANEL_SIZE.x, available_height / BASE_PANEL_SIZE.y)
	scale_factor = clampf(scale_factor, PANEL_MIN_SCALE, PANEL_MAX_SCALE)
	panel.scale = Vector2.ONE * scale_factor

	var scaled_size: Vector2 = BASE_PANEL_SIZE * scale_factor
	var target_x: float = round((view_size.x - scaled_size.x) * 0.5)
	var centered_y: float = (view_size.y - scaled_size.y) * 0.5 + PANEL_TOP_BIAS
	var target_y: float = round(clampf(centered_y, 52.0, view_size.y - scaled_size.y - 52.0))
	panel.position = Vector2(target_x, target_y)

	_layout_action_buttons()
	_layout_in_progress = false


func _layout_action_buttons() -> void:
	var panel := $Panel as Control
	var primary := $Panel/PrimaryButton as TextureButton
	var secondary := $Panel/SecondaryButton as TextureButton
	var page_label := $Panel/PageLabel as Label
	if panel == null or primary == null or secondary == null or page_label == null:
		return

	var panel_width: float = BASE_PANEL_SIZE.x
	var primary_size: Vector2 = primary.size
	var secondary_size: Vector2 = secondary.size
	var gap := 20.0
	var total_width: float = primary_size.x if not secondary.visible else primary_size.x + gap + secondary_size.x
	var start_x: float = round((panel_width - total_width) * 0.5)
	primary.position.x = start_x
	if secondary.visible:
		secondary.position.x = primary.position.x + primary_size.x + gap
		page_label.position.x = round((panel_width - page_label.size.x) * 0.5)
	else:
		page_label.position.x = round((panel_width - page_label.size.x) * 0.5)


func _labels() -> Array:
	return [
		$Panel/HeaderLabel,
		$Panel/StoryTitleLabel,
		$Panel/SpeakerLabel,
		$Panel/BodyLabel,
		$Panel/PageLabel,
		$Panel/PrimaryButton/Label,
		$Panel/SecondaryButton/Label,
	]


func _set_button_label(button: BaseButton, text: String) -> void:
	if not button.has_node("Label"):
		return
	var label := button.get_node("Label") as Label
	if label != null:
		label.text = text


func _view_size() -> Vector2:
	var parent_control := get_parent() as Control
	if parent_control != null and parent_control.size.x > 0.0 and parent_control.size.y > 0.0:
		return parent_control.size
	var viewport_rect := get_viewport_rect()
	return viewport_rect.size if viewport_rect.size.x > 0.0 and viewport_rect.size.y > 0.0 else BASE_PANEL_SIZE
