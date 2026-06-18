extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

const COLLECTION_SCREENS := ["cards", "party", "enchant", "evolve"]
const TAB_NAMES := ["CardsSwitch", "PartySwitch", "EnchantSwitch", "EvolveSwitch"]
const MIN_TAB_SIZE := Vector2(132.0, 52.0)

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(640, 1136))
	root.size = Vector2i(640, 1136)
	var game_state := _create_game_state()
	_prepare_profile(game_state)
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(5)

	for screen_id: String in COLLECTION_SCREENS:
		menu.call("_show_screen", screen_id, false)
		await _settle_frames(3)
		_check_collection_nav(menu, screen_id)

	if is_instance_valid(menu):
		menu.queue_free()
	if is_instance_valid(game_state):
		game_state.queue_free()
	await process_frame

	if _failures.is_empty():
		print("CARD_FAMILY_NAV_TOUCHBOX_SMOKE_OK")
		quit(0)
		return
	for failure: String in _failures:
		push_error("FAIL: %s" % failure)
	print("CARD_FAMILY_NAV_TOUCHBOX_SMOKE_FAIL")
	quit(1)


func _create_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.set_meta("codex_disable_persistence", true)
		return existing
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta("codex_disable_persistence", true)
	root.add_child(game_state)
	return game_state


func _prepare_profile(game_state: Node) -> void:
	var profile: Variant = game_state.get("player_profile")
	if profile is Dictionary:
		profile["username"] = "Codex"
		profile["profile_setup_complete"] = true
		game_state.set("player_profile", profile)


func _check_collection_nav(menu: Node, screen_id: String) -> void:
	var nav := menu.get_node_or_null("Canvas/ContentLayer/CollectionNav") as Control
	var screens := menu.get_node_or_null("Canvas/ContentLayer/Screens") as Control
	_expect(nav != null, "%s collection nav exists" % screen_id)
	if nav == null:
		return
	_expect(nav.visible, "%s collection nav is visible" % screen_id)
	_expect(nav.mouse_filter == Control.MOUSE_FILTER_IGNORE, "%s collection nav container does not steal touches" % screen_id)
	if screens != null:
		_expect(nav.get_parent() == screens.get_parent(), "%s collection nav and Screens share the content layer" % screen_id)
		_expect(nav.get_index() > screens.get_index(), "%s collection nav is ordered above Screens" % screen_id)
		if nav.get_global_rect().intersects(screens.get_global_rect()):
			_expect(screens.mouse_filter == Control.MOUSE_FILTER_IGNORE, "%s overlapping Screens container ignores nav touches" % screen_id)

	for tab_name: String in TAB_NAMES:
		var tab := nav.get_node_or_null(tab_name) as TextureButton
		_expect(tab != null, "%s %s exists" % [screen_id, tab_name])
		if tab == null:
			continue
		_expect(tab.visible, "%s %s is visible" % [screen_id, tab_name])
		_expect(tab.mouse_filter == Control.MOUSE_FILTER_STOP, "%s %s owns its pressbox" % [screen_id, tab_name])
		_expect(tab.size.x >= MIN_TAB_SIZE.x and tab.size.y >= MIN_TAB_SIZE.y, "%s %s keeps full touch size %.1fx%.1f" % [screen_id, tab_name, tab.size.x, tab.size.y])
		var label := tab.get_node_or_null("Text") as Label
		_expect(label != null, "%s %s has text label" % [screen_id, tab_name])
		if label != null:
			_expect(label.mouse_filter == Control.MOUSE_FILTER_IGNORE, "%s %s text label passes touch through" % [screen_id, tab_name])
			_expect(label.size.x >= tab.size.x and label.size.y >= tab.size.y, "%s %s label covers full button without owning input" % [screen_id, tab_name])


func _settle_frames(count: int) -> void:
	for _index: int in range(count):
		await process_frame


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	if not _failures.has(message):
		_failures.append(message)
