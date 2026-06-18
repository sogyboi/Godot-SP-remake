extends SceneTree

const POPUP_SCENE := preload("res://scenes/QuestStoryPopup.tscn")
const VIEW_SIZE := Vector2(640.0, 1136.0)
const WATCHDOG_SECONDS := 3.0

var _failures: Array[String] = []
var _finished := false


func _init() -> void:
	call_deferred("_run")
	call_deferred("_watchdog")


func _run() -> void:
	print("QUEST_STORY_POPUP_LAYOUT_START")
	var host := Control.new()
	host.name = "QuestStoryPopupProbeHost"
	host.anchors_preset = 0
	host.anchor_right = 0.0
	host.anchor_bottom = 0.0
	host.size = VIEW_SIZE
	host.custom_minimum_size = VIEW_SIZE
	root.add_child(host)

	var popup := POPUP_SCENE.instantiate() as Control
	if popup == null:
		push_error("QuestStoryPopup scene failed to instantiate.")
		quit(1)
		return
	host.add_child(popup)

	await process_frame
	await process_frame
	print("QUEST_STORY_POPUP_LAYOUT_READY")

	popup.call("show_event", {
		"title": "STORY",
		"primary_text": "START",
		"secondary_text": "BACK",
		"pages": [
			{
				"title": "1. Normal Forest",
				"speaker": "Princess",
				"body": "Normal Forest is the opening frontier of Brikeaz. Drive the first corrupted beasts out and secure the road ahead.",
				"portrait_path": "res://ref/sprites/qb_t_006.png",
			},
			{
				"title": "1. Normal Forest",
				"speaker": "Princess",
				"body": "Stay alert. The deeper route opens after you clear the early stages in order.",
				"portrait_path": "res://ref/sprites/qb_t_006.png",
			},
		],
	})

	await process_frame
	await process_frame
	print("QUEST_STORY_POPUP_LAYOUT_SHOWN")

	_expect_fit("initial", popup)

	var primary := popup.get_node("Panel/PrimaryButton") as TextureButton
	if primary != null:
		primary.emit_signal("pressed")
		await process_frame
		await process_frame
		print("QUEST_STORY_POPUP_LAYOUT_FINAL_PAGE")
		_expect_fit("final_page", popup)

	_finished = true
	if _failures.is_empty():
		host.queue_free()
		await process_frame
		print("QUEST_STORY_POPUP_LAYOUT_OK")
		quit(0)
		return

	host.queue_free()
	await process_frame
	for failure in _failures:
		push_error(failure)
	quit(1)


func _expect_fit(label: String, popup: Control) -> void:
	var panel := popup.get_node("Panel") as Control
	var shade := popup.get_node("Shade") as ColorRect
	var body := popup.get_node("Panel/BodyLabel") as Label
	var primary := popup.get_node("Panel/PrimaryButton") as TextureButton
	var secondary := popup.get_node("Panel/SecondaryButton") as TextureButton
	var popup_rect := Rect2(popup.global_position, popup.size)
	var panel_rect := Rect2(panel.global_position, panel.size * panel.scale)
	var shade_rect := Rect2(shade.global_position, shade.size)

	if popup_rect.size.x < VIEW_SIZE.x or popup_rect.size.y < VIEW_SIZE.y:
		_fail("%s popup root did not fill the viewport: %s" % [label, str(popup_rect.size)])
	if shade_rect.size != VIEW_SIZE:
		_fail("%s shade size was %s instead of %s" % [label, str(shade_rect.size), str(VIEW_SIZE)])
	if panel_rect.position.x < 0.0 or panel_rect.position.y < 0.0:
		_fail("%s panel started outside the viewport: %s" % [label, str(panel_rect.position)])
	if panel_rect.end.x > VIEW_SIZE.x or panel_rect.end.y > VIEW_SIZE.y:
		_fail("%s panel exceeded the viewport: %s" % [label, str(panel_rect.end)])
	if body.size.x * panel.scale.x < 420.0:
		_fail("%s body width stayed too narrow: %.2f" % [label, body.size.x * panel.scale.x])
	if primary.visible and Rect2(primary.global_position, primary.size * primary.scale).end.x > VIEW_SIZE.x:
		_fail("%s primary button overflowed the viewport" % label)
	if secondary.visible and Rect2(secondary.global_position, secondary.size * secondary.scale).end.x > VIEW_SIZE.x:
		_fail("%s secondary button overflowed the viewport" % label)


func _fail(message: String) -> void:
	_failures.append(message)


func _watchdog() -> void:
	await create_timer(WATCHDOG_SECONDS).timeout
	if _finished:
		return
	push_error("Quest story popup layout probe watchdog expired.")
	quit(1)
