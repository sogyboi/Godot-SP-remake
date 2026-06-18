extends SceneTree

const BootFlowScene := preload("res://scenes/BootFlow.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")
const SPLASH_ID := "splash_piano"
const SPLASH_PATH := "res://Spritebrokenup/spirit_stones_menu_revival.mp3"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := _get_or_create_game_state()
	_prepare_profile(game_state)

	var boot := BootFlowScene.instantiate()
	root.add_child(boot)
	await _drain_frames(3)

	var splash_player := boot.find_child("SpiritStonesMenuRevival", true, false) as AudioStreamPlayer
	if splash_player == null:
		_fail("Splash piano player is missing or is not a reusable AudioStreamPlayer.")
		return
	if _stream_path(splash_player.stream) != SPLASH_PATH:
		_fail("Splash piano player is not using the splash piano stream.")
		return
	if not splash_player.playing:
		_fail("Splash piano player did not start from the saved profile music setting.")
		return
	var expected_volume := float(game_state.get_music_volume_db(-6.0)) if game_state.has_method("get_music_volume_db") else -6.0
	if absf(splash_player.volume_db - expected_volume) > 0.5:
		_fail("Splash piano player did not apply saved profile music volume before handoff.")
		return
	splash_player.seek(5.0)
	await process_frame
	var before_handoff := splash_player.get_playback_position()

	boot.call("begin_main_menu_transition")
	await process_frame

	var handed_player := game_state.get("menu_bgm_player") as AudioStreamPlayer
	if handed_player == null:
		_fail("Splash piano did not hand off to the shared menu BGM player.")
		return
	if handed_player != splash_player:
		_fail("Splash piano handoff did not preserve the existing player instance.")
		return
	if not handed_player.playing:
		_fail("Handed-off splash piano player stopped during the splash-to-loading transition.")
		return
	if handed_player.get_parent() != game_state:
		_fail("Handed-off splash piano player was not reparented to GameState.")
		return
	if handed_player.get_playback_position() < before_handoff - 0.25:
		_fail("Splash piano playback position jumped backward during handoff.")
		return

	await _wait_until(Callable(self, "_boot_flow_loading_hidden").bind(boot), 720)
	var main_menu := boot.get("_main_menu") as Node
	if main_menu == null or not is_instance_valid(main_menu):
		_fail("BootFlow did not reach the main menu.")
		return
	if game_state.get("menu_bgm_player") != handed_player:
		_fail("Main menu replaced the handed-off splash piano BGM player.")
		return
	if not handed_player.playing:
		_fail("Handed-off splash piano player stopped after the main menu appeared.")
		return
	if handed_player.get_playback_position() < before_handoff:
		_fail("Main menu restarted splash piano playback instead of continuing it.")
		return

	game_state.stop_menu_bgm()
	root.remove_child(boot)
	boot.queue_free()
	await _drain_frames(2)
	print("SPLASH_PIANO_HANDOFF_SMOKE_OK")
	quit(0)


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
	var profile: Dictionary = game_state.get_player_profile_snapshot()
	profile["main_menu_music_id"] = SPLASH_ID
	profile["music_enabled"] = true
	profile["music_volume"] = 0.07
	profile["profile_setup_complete"] = true
	game_state.set("player_profile", profile)


func _boot_flow_loading_hidden(boot: Node) -> bool:
	if boot == null or not is_instance_valid(boot):
		return false
	return boot.get("_loading_layer") == null and boot.get("_main_menu") != null


func _wait_until(predicate: Callable, max_frames: int) -> bool:
	for _index: int in range(max_frames):
		if bool(predicate.call()):
			return true
		await process_frame
	return bool(predicate.call())


func _drain_frames(count: int) -> void:
	for _index: int in range(count):
		await process_frame


func _stream_path(stream: AudioStream) -> String:
	if stream == null:
		return ""
	return String(stream.resource_path).replace("\\", "/")


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
