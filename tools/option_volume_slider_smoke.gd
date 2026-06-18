extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")
const UI_BGM := preload("res://audio/ui_bgm.mp3")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := _get_or_create_game_state()
	_prepare_audio_profile(game_state)
	var scene := MainMenuScene.instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var layout := scene.get_node_or_null("Canvas/ContentLayer/Screens/OptionMenu/RecoveredLayout")
	if layout == null and scene.has_method("_ensure_option_menu_layout"):
		scene.call("_ensure_option_menu_layout")
		await process_frame
		await process_frame
		layout = scene.get_node_or_null("Canvas/ContentLayer/Screens/OptionMenu/RecoveredLayout")
	if layout == null:
		_fail("Option recovered layout is missing.")
		return

	var music_slider := layout.get_node_or_null("Scroll/Content/SoundPanel/SoundRow0/MusicVolumeSlider") as HSlider
	var sound_slider := layout.get_node_or_null("Scroll/Content/SoundPanel/SoundRow1/SoundVolumeSlider") as HSlider
	if music_slider == null:
		_fail("Music volume slider is missing.")
		return
	if sound_slider == null:
		_fail("Sound FX volume slider is missing.")
		return
	if music_slider.size.x < 220.0 or sound_slider.size.x < 220.0:
		_fail("Volume sliders are too small for touch use.")
		return
	if music_slider.get_meta("volume_key", "") != "music_volume":
		_fail("Music slider is not wired to music_volume.")
		return
	if sound_slider.get_meta("volume_key", "") != "sound_volume":
		_fail("Sound slider is not wired to sound_volume.")
		return
	if music_slider.value_changed.get_connections().is_empty():
		_fail("Music slider has no value_changed handler.")
		return
	if sound_slider.value_changed.get_connections().is_empty():
		_fail("Sound slider has no value_changed handler.")
		return

	await _check_music_slider_does_not_restart(game_state, music_slider)

	root.remove_child(scene)
	scene.queue_free()
	await process_frame
	await process_frame

	print("OPTION_VOLUME_SLIDER_SMOKE_OK")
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


func _prepare_audio_profile(game_state: Node) -> void:
	if game_state == null:
		return
	var profile: Dictionary = {}
	if game_state.has_method("get_player_profile_snapshot"):
		profile = game_state.get_player_profile_snapshot()
	else:
		var value: Variant = game_state.get("player_profile")
		if value is Dictionary:
			profile = value.duplicate(true)
	profile["music_enabled"] = true
	profile["sound_enabled"] = true
	profile["music_volume"] = 1.0
	profile["sound_volume"] = 1.0
	game_state.set("player_profile", profile)


func _check_music_slider_does_not_restart(game_state: Node, music_slider: HSlider) -> void:
	if game_state == null or not game_state.has_method("ensure_menu_bgm"):
		_fail("GameState menu BGM helper is missing.")
		return
	if not game_state.has_method("set_menu_bgm_volume"):
		_fail("GameState cannot update menu BGM volume without restart.")
		return
	game_state.ensure_menu_bgm(UI_BGM, -6.0, "Master")
	await process_frame
	var player := game_state.get("menu_bgm_player") as AudioStreamPlayer
	if player == null:
		_fail("GameState did not create the shared menu BGM player.")
		return
	if not player.playing:
		player.play()
	player.seek(12.0)
	await process_frame
	var original_stream := player.stream
	var original_position := player.get_playback_position()
	music_slider.value = 0.37
	await process_frame
	await process_frame
	var updated_player := game_state.get("menu_bgm_player") as AudioStreamPlayer
	if updated_player != player:
		_fail("Moving the music slider replaced the shared menu BGM player.")
		return
	if player.stream != original_stream:
		_fail("Moving the music slider replaced the active BGM stream.")
		return
	if not player.playing:
		_fail("Moving the music slider stopped the active BGM.")
		return
	var updated_position := player.get_playback_position()
	if original_position > 1.0 and updated_position < original_position - 1.0:
		_fail("Moving the music slider restarted the active BGM playback position.")
		return
	var expected_volume := float(game_state.get_music_volume_db(-6.0)) if game_state.has_method("get_music_volume_db") else -14.639
	if absf(player.volume_db - expected_volume) > 0.5:
		_fail("Moving the music slider did not apply the shared BGM volume.")


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
