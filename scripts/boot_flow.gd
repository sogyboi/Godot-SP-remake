extends Node

const SPLASH_SCENE_PATH := "res://splash_screen.tscn"
const LOADING_SCENE_PATH := "res://loading screen.tscn"
const MAIN_MENU_SCENE_PATH := "res://scenes/MainMenuIDAReconstruction.tscn"
const LOADING_PRELOAD_ANIMATION_SECONDS := 0.20
const MIN_LOADING_SECONDS := 0.45
const LOADING_HANDOFF_SETTLE_SECONDS := 0.06
const MAIN_MENU_READY_FRAMES := 2
const LOADING_FADE_SECONDS := 0.12
const SPLASH_PIANO_MUSIC_ID := "splash_piano"
const SPLASH_PIANO_PLAYER_NAME := "SpiritStonesMenuRevival"

var _boot_started_msec := 0
var _transition_started := false
var _splash_screen: Node
var _loading_layer: CanvasLayer
var _loading_screen: CanvasItem
var _main_menu: Node


func _ready() -> void:
	_boot_started_msec = Time.get_ticks_msec()
	_log_boot_mark("boot scene ready")
	_show_splash()


func _show_splash() -> void:
	_splash_screen = _instantiate_scene(SPLASH_SCENE_PATH)
	if _splash_screen == null:
		push_error("[BootFlow] Unable to load splash scene: %s" % SPLASH_SCENE_PATH)
		begin_main_menu_transition()
		return

	add_child(_splash_screen)
	_log_boot_mark("splash shown")
	if _splash_screen.has_signal("enter_requested"):
		_splash_screen.connect("enter_requested", _on_splash_enter_requested, CONNECT_ONE_SHOT)
		return

	var enter_button := _splash_screen.find_child("EnterButton", true, false) as BaseButton
	if enter_button != null:
		enter_button.pressed.connect(_on_splash_enter_requested, CONNECT_ONE_SHOT)


func _on_splash_enter_requested() -> void:
	begin_main_menu_transition()


func begin_main_menu_transition() -> void:
	if _transition_started:
		return

	_transition_started = true
	_log_boot_mark("enter accepted")
	_handoff_splash_music_if_selected()
	_clear_splash()
	_show_loading()
	_load_main_menu_after_loading_frame()


func _load_main_menu_after_loading_frame() -> void:
	await get_tree().process_frame
	await get_tree().create_timer(LOADING_PRELOAD_ANIMATION_SECONDS).timeout

	var loading_started_msec := Time.get_ticks_msec()
	var packed_scene := await _load_main_menu_scene()
	if packed_scene == null:
		push_error("[BootFlow] Unable to load main menu scene: %s" % MAIN_MENU_SCENE_PATH)
		return

	var load_elapsed_seconds := float(Time.get_ticks_msec() - loading_started_msec) / 1000.0
	if load_elapsed_seconds < MIN_LOADING_SECONDS:
		await get_tree().create_timer(MIN_LOADING_SECONDS - load_elapsed_seconds).timeout

	_log_boot_mark("main menu scene resource ready")
	await _prepare_loading_for_handoff()
	_log_boot_mark("main menu instantiate start")
	_main_menu = packed_scene.instantiate()
	_main_menu.set_meta("boot_flow_controls_secondary_warmup", true)
	add_child(_main_menu)
	move_child(_main_menu, 0)
	_log_boot_mark("main menu instantiated")

	for _frame_index in MAIN_MENU_READY_FRAMES:
		await get_tree().process_frame

	_log_boot_mark("main menu ready frames elapsed")
	await _fade_out_loading()
	_log_boot_mark("loading hidden")
	_begin_main_menu_post_boot_warmup()


func _load_main_menu_scene() -> PackedScene:
	var request_error := ResourceLoader.load_threaded_request(MAIN_MENU_SCENE_PATH)
	if request_error == OK or request_error == ERR_BUSY:
		while true:
			var status := ResourceLoader.load_threaded_get_status(MAIN_MENU_SCENE_PATH)
			match status:
				ResourceLoader.THREAD_LOAD_LOADED:
					return ResourceLoader.load_threaded_get(MAIN_MENU_SCENE_PATH) as PackedScene
				ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
					break
				_:
					await get_tree().process_frame

	return load(MAIN_MENU_SCENE_PATH) as PackedScene


func _prepare_loading_for_handoff() -> void:
	if _loading_screen != null and is_instance_valid(_loading_screen) and _loading_screen.has_method("begin_boot_handoff_hold"):
		_loading_screen.call("begin_boot_handoff_hold")
		_log_boot_mark("loading handoff hold")
		await get_tree().create_timer(LOADING_HANDOFF_SETTLE_SECONDS).timeout
	else:
		await get_tree().process_frame


func _warm_main_menu_runtime_caches() -> void:
	if _main_menu == null or not is_instance_valid(_main_menu):
		return
	if _main_menu.has_method("warm_menu_performance_caches_for_boot"):
		_log_boot_mark("menu cache warm start")
		_main_menu.call("warm_menu_performance_caches_for_boot")
		if _main_menu.has_signal("card_browser_cache_warm_finished"):
			await _main_menu.card_browser_cache_warm_finished
		else:
			await get_tree().process_frame
		_log_boot_mark("menu cache warm complete")
		return
	if not _main_menu.has_method("warm_card_browser_cache_for_boot"):
		return
	_log_boot_mark("card cache warm start")
	_main_menu.call("warm_card_browser_cache_for_boot")
	if _main_menu.has_signal("card_browser_cache_warm_finished"):
		await _main_menu.card_browser_cache_warm_finished
	else:
		await get_tree().process_frame
	_log_boot_mark("card cache warm complete")


func _begin_main_menu_post_boot_warmup() -> void:
	if _main_menu == null or not is_instance_valid(_main_menu):
		return
	call_deferred("_warm_main_menu_runtime_caches_after_hub_visible")
	if not _main_menu.has_method("begin_post_boot_warmup"):
		return
	_log_boot_mark("post boot menu warmup scheduled")
	_main_menu.call_deferred("begin_post_boot_warmup", 1.25)


func _warm_main_menu_runtime_caches_after_hub_visible() -> void:
	await get_tree().process_frame
	await _warm_main_menu_runtime_caches()


func _show_loading() -> void:
	_loading_layer = CanvasLayer.new()
	_loading_layer.name = "BootLoadingLayer"
	_loading_layer.layer = 100
	add_child(_loading_layer)

	var loading_node := _instantiate_scene(LOADING_SCENE_PATH)
	if loading_node == null:
		push_error("[BootFlow] Unable to load loading scene: %s" % LOADING_SCENE_PATH)
		return

	_loading_layer.add_child(loading_node)
	_loading_screen = loading_node as CanvasItem
	if _loading_screen != null:
		_loading_screen.modulate.a = 1.0
	_log_boot_mark("loading shown")


func _fade_out_loading() -> void:
	if _loading_screen != null and is_instance_valid(_loading_screen):
		var tween := create_tween()
		tween.tween_property(_loading_screen, "modulate:a", 0.0, LOADING_FADE_SECONDS)
		await tween.finished

	if _loading_layer != null and is_instance_valid(_loading_layer):
		_loading_layer.queue_free()
	_loading_layer = null
	_loading_screen = null


func _clear_splash() -> void:
	if _splash_screen != null and is_instance_valid(_splash_screen):
		_splash_screen.queue_free()
	_splash_screen = null


func _handoff_splash_music_if_selected() -> void:
	if _splash_screen == null or not is_instance_valid(_splash_screen):
		return
	var state := get_node_or_null("/root/GameState")
	if state == null or not state.has_method("adopt_menu_bgm_player"):
		return
	if state.has_method("is_music_enabled") and not bool(state.call("is_music_enabled")):
		return
	if state.has_method("get_main_menu_music_id") and str(state.call("get_main_menu_music_id")) != SPLASH_PIANO_MUSIC_ID:
		return
	var player := _splash_screen.find_child(SPLASH_PIANO_PLAYER_NAME, true, false) as AudioStreamPlayer
	if player == null or player.stream == null or not player.playing:
		return
	var volume_db := -6.0
	if state.has_method("get_music_volume_db"):
		volume_db = float(state.call("get_music_volume_db", -6.0))
	if bool(state.call("adopt_menu_bgm_player", player, volume_db, "Master")):
		_log_boot_mark("splash piano bgm handed off")


func _instantiate_scene(scene_path: String) -> Node:
	var packed_scene := load(scene_path) as PackedScene
	if packed_scene == null:
		return null
	return packed_scene.instantiate()


func _log_boot_mark(label: String) -> void:
	var elapsed_msec := Time.get_ticks_msec() - _boot_started_msec
	print("[BootFlow] %s at %d ms" % [label, elapsed_msec])
