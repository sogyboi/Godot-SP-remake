extends Control

const DISPLAY_FONT_PATH := "res://ref/assets/russia.ttf"
const DEFAULT_HEADER_TEXT := "REWARD"
const DEFAULT_FOOTER_TEXT := "When a Boss Raid is cleared,\nrewards drop at a set rate."
const EMPTY_REWARD_TEXT := "No preview rewards"

@export var row_spacing: float = 42.0
@export_multiline var footer_text: String = DEFAULT_FOOTER_TEXT

var _display_font: FontFile
var _preview_rewards: Array = []


func _ready() -> void:
	_display_font = load(DISPLAY_FONT_PATH) as FontFile
	_apply_fonts()
	$Panel/HeaderLabel.text = DEFAULT_HEADER_TEXT
	$Panel/FooterLabel.text = footer_text
	_set_button_label($Panel/CloseButton, "OK")
	$Panel/CloseButton.pressed.connect(hide_popup)
	_refresh_rows()
	visible = false


func show_rewards(rewards: Array) -> void:
	_preview_rewards.clear()
	for reward in rewards:
		if reward is Resource:
			_preview_rewards.append(reward)
	_refresh_rows()
	visible = true


func hide_popup() -> void:
	visible = false


func _refresh_rows() -> void:
	var template := $Panel/RowsRoot/RewardRowTemplate
	for child in $Panel/RowsRoot.get_children():
		if child == template:
			continue
		child.queue_free()

	template.visible = false
	var display_rewards: Array = _preview_rewards if not _preview_rewards.is_empty() else [null]
	for index in display_rewards.size():
		var row := template.duplicate() as Control
		row.name = "RewardRow%d" % (index + 1)
		row.position = Vector2(0, row_spacing * index)
		row.visible = true
		_apply_row_content(row, display_rewards[index])
		$Panel/RowsRoot.add_child(row)


func _apply_row_content(row: Control, reward: Variant) -> void:
	var label := row.get_node("RewardLabel") as Label
	var quantity := row.get_node("QuantityLabel") as Label
	var icon := row.get_node("Icon") as TextureRect

	if reward == null:
		label.text = EMPTY_REWARD_TEXT
		quantity.visible = false
		icon.visible = false
		return

	label.text = reward.reward_label
	quantity.visible = reward.quantity > 0
	quantity.text = "x%d" % reward.quantity if reward.quantity > 0 else ""
	icon.visible = reward.icon_texture != null
	if reward.icon_texture:
		icon.texture = reward.icon_texture


func _apply_fonts() -> void:
	if _display_font == null:
		return
	for node in _labels():
		if node is Label:
			node.add_theme_font_override("font", _display_font)


func _labels() -> Array:
	return [
		$Panel/HeaderLabel,
		$Panel/FooterLabel,
		$Panel/RowsRoot/RewardRowTemplate/RewardLabel,
		$Panel/RowsRoot/RewardRowTemplate/QuantityLabel,
		$Panel/CloseButton/Label,
	]


func _set_button_label(button: BaseButton, text: String) -> void:
	if button.has_node("Label"):
		var label := button.get_node("Label") as Label
		if label:
			label.text = text
