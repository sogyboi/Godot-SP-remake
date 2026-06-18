extends SceneTree

const POPUP_SCENE := preload("res://scenes/CombatFirstMonsterDiscoveryPopup.tscn")


func _init() -> void:
	var popup := POPUP_SCENE.instantiate() as Control
	root.add_child(popup)
	await process_frame
	await process_frame
	popup.call("show_discovery", {"id": 1})

	var popup_row := popup.get_node("Canvas/PopupRow") as Control
	var row_background := popup.get_node("Canvas/PopupRow/RowBackground") as TextureRect
	var monster_frame := popup.get_node("Canvas/PopupRow/MonsterFrame") as TextureRect
	var coin := popup.get_node("Canvas/PopupRow/Coin") as TextureRect
	var monster_icon := popup.get_node("Canvas/PopupRow/MonsterIcon") as TextureRect
	var title_label := popup.get_node("Canvas/PopupRow/TitleLabel") as Label

	assert(row_background.texture != null)
	assert(row_background.texture.get_size() == Vector2(590, 117))
	assert(monster_frame.texture != null)
	assert(coin.texture != null)
	assert(monster_icon.texture != null)
	assert(title_label.text == "First time meeting this monster!")
	assert(popup_row.position.y > 1000.0)
	await create_timer(0.24).timeout
	assert(popup_row.position.y < 954.0)
	await create_timer(0.32).timeout
	assert(absf(popup_row.position.y - 954.0) < 2.0)

	popup.call("claim_current_discovery")
	await process_frame
	await create_timer(0.12).timeout
	assert(popup_row.position.x < 0.0)
	var runtime_flyout := popup.get_node_or_null("Canvas/RewardFlyoutRuntime") as Control
	assert(runtime_flyout != null)
	if runtime_flyout != null:
		var runtime_strip := runtime_flyout.get_node("NumberStrip") as Control
		assert(runtime_strip.get_child_count() == 5)
	var number_strip := popup.get_node("Canvas/RewardFlyout/NumberStrip") as Control
	assert(number_strip.get_child_count() == 5)
	await create_timer(0.55).timeout
	assert(popup.visible)
	assert(not popup_row.visible)
	assert(is_instance_valid(runtime_flyout))
	popup.call("show_discovery", {"id": 2})
	assert(is_instance_valid(runtime_flyout))
	assert(popup_row.position.y > 1000.0)
	print("COMBAT_FIRST_MONSTER_DISCOVERY_POPUP_SMOKE_OK")
	quit(0)
