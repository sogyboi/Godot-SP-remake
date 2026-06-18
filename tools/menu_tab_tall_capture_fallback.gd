extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

const VIEWPORT_SIZE := Vector2i(640, 1136)
const OUTPUT_DIR := "res://artifacts/menu_tab_tall_fallback_captures"
const TARGETS := [
	"option",
	"randombox",
	"emblem",
	"myinfo",
	"faq",
	"legendstone",
	"help",
	"equipment",
]

var _failures: Array[String] = []
var _capture_paths: Array[String] = []


func _initialize() -> void:
	create_timer(45.0).timeout.connect(_watchdog_timeout)
	call_deferred("_run")


func _watchdog_timeout() -> void:
	_fail("watchdog timed out")
	_finish()


func _run() -> void:
	DisplayServer.window_set_size(VIEWPORT_SIZE)
	root.size = VIEWPORT_SIZE
	var output_dir := ProjectSettings.globalize_path(OUTPUT_DIR)
	if DirAccess.make_dir_recursive_absolute(output_dir) != OK:
		_fail("Unable to create capture directory: %s" % output_dir)
		_finish()
		return

	var game_state := _get_or_create_game_state()
	await _settle_frames(2)
	_prepare_profile(game_state)
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(8)

	for target_id in TARGETS:
		await _capture_target(menu, str(target_id), output_dir)

	if is_instance_valid(menu):
		menu.queue_free()
	await _settle_frames(2)
	_finish()


func _get_or_create_game_state() -> Node:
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
	if game_state == null:
		return
	game_state.set_meta("codex_disable_persistence", true)
	if game_state.has_method("reset_session_from_seed"):
		game_state.call("reset_session_from_seed")
	if game_state.has_method("complete_profile_setup"):
		game_state.call("complete_profile_setup", "Codex QA", "res://ref/sprites/qb_t_288.png")
	if game_state.has_method("set_debug_tools_enabled"):
		game_state.call("set_debug_tools_enabled", true)
	_seed_state_equipment(game_state)


func _seed_state_equipment(game_state: Node) -> void:
	if game_state == null or not game_state.has_method("_seed_owned_equipment_inventory"):
		return
	var entries: Variant = game_state.call("_seed_owned_equipment_inventory")
	if entries is not Array or (entries as Array).is_empty():
		return
	game_state.set("owned_equipment", (entries as Array).duplicate(true))
	var profile: Variant = game_state.get("player_profile")
	if profile is Dictionary:
		var profile_dict := (profile as Dictionary).duplicate(true)
		profile_dict["equipment_current"] = (entries as Array).size()
		profile_dict["equipment_max"] = maxi(int(profile_dict.get("equipment_max", 0)), maxi((entries as Array).size(), 120))
		game_state.set("player_profile", profile_dict)


func _capture_target(menu: Node, target_id: String, output_dir: String) -> void:
	if menu == null or not menu.has_method("debug_open_visual_target"):
		_fail("Menu scene does not expose debug capture helpers.")
		return
	if not bool(menu.call("debug_open_visual_target", target_id, {})):
		_fail("Unable to open target: %s" % target_id)
		return
	await _wait_until_ready(menu, target_id)
	await _settle_frames(4)
	var image := root.get_texture().get_image()
	if image == null:
		_fail("Unable to read viewport image for %s" % target_id)
		return
	var path := output_dir.path_join("%s.png" % target_id)
	var err := image.save_png(path)
	if err != OK:
		_fail("Unable to save %s capture: %s" % [target_id, error_string(err)])
		return
	_capture_paths.append(path)
	print("CAPTURED %s %s" % [target_id, path])


func _wait_until_ready(menu: Node, target_id: String) -> void:
	for _index in range(90):
		if not menu.has_method("debug_visual_target_ready") or bool(menu.call("debug_visual_target_ready", target_id)):
			return
		await process_frame
	_fail("Timed out waiting for %s" % target_id)


func _settle_frames(count: int) -> void:
	for _index in range(count):
		await process_frame


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)
	push_error("FAIL: %s" % message)


func _finish() -> void:
	if _failures.is_empty():
		print("MENU_TAB_TALL_CAPTURE_FALLBACK_OK")
		for path in _capture_paths:
			print(path)
		quit(0)
		return
	print("MENU_TAB_TALL_CAPTURE_FALLBACK_FAIL")
	quit(1)
