extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")
const CLASSIC_ID := "classic"
const SPLASH_ID := "splash_piano"
const CLASSIC_PATH := "res://audio/ui_bgm.mp3"
const SPLASH_PATH := "res://Spritebrokenup/spirit_stones_menu_revival.mp3"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := _get_or_create_game_state()
	_prepare_old_profile(game_state)
	if str(game_state.get_main_menu_music_id()) != CLASSIC_ID:
		_fail("Old profiles should default main_menu_music_id to classic.")
		return

	var scene := MainMenuScene.instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	scene.set_meta("option_music_sample_seconds", 0.12)

	var layout := await _get_option_layout(scene)
	if layout == null:
		_fail("Option recovered layout is missing.")
		return
	if not _check_picker_layout(layout):
		return

	game_state.ensure_selected_menu_bgm(-6.0, "Master")
	await process_frame
	var menu_player := game_state.get("menu_bgm_player") as AudioStreamPlayer
	if menu_player == null or not menu_player.playing:
		_fail("Shared menu BGM player did not start.")
		return
	if _stream_path(menu_player.stream) != CLASSIC_PATH:
		_fail("Default shared menu BGM stream is not Classic Menu.")
		return

	scene.call("_toggle_option_music_picker")
	await process_frame
	var dropdown := layout.get_node_or_null("Scroll/Content/SoundPanel/MenuMusicPanel/DropdownPanel") as Control
	if dropdown == null or not dropdown.visible:
		_fail("Music picker dropdown did not open.")
		return

	scene.call("_select_option_menu_music", SPLASH_ID)
	await process_frame
	if dropdown.visible:
		_fail("Music picker dropdown did not close after selecting a track.")
		return

	scene.call("_start_option_music_sample")
	await process_frame
	await process_frame
	var preview_player := scene.get_node_or_null("Audio/MenuMusicPreviewPlayer") as AudioStreamPlayer
	if preview_player == null or not preview_player.playing:
		_fail("Sample preview player did not start.")
		return
	if preview_player == menu_player:
		_fail("Sample preview reused the shared menu BGM player.")
		return
	if _stream_path(preview_player.stream) != SPLASH_PATH:
		_fail("Sample preview did not use Splash Piano.")
		return
	if _stream_path(menu_player.stream) != CLASSIC_PATH:
		_fail("Sample preview swapped the saved shared menu BGM stream.")
		return
	await create_timer(0.22).timeout
	if preview_player.playing:
		_fail("Sample preview did not stop after the preview window.")
		return
	if absf(menu_player.volume_db - -6.0) > 0.75:
		_fail("Shared menu BGM volume did not restore after sample preview.")
		return

	scene.call("_select_option_menu_music", SPLASH_ID)
	await process_frame
	var use_button := layout.get_node_or_null("Scroll/Content/SoundPanel/MenuMusicPanel/UseButton") as TextureButton
	if use_button == null or use_button.disabled:
		_fail("USE button is missing or disabled for a changed track.")
		return
	use_button.emit_signal("pressed")
	await process_frame
	await process_frame
	if str(game_state.get_main_menu_music_id()) != SPLASH_ID:
		_fail("USE did not save the selected main_menu_music_id.")
		return
	menu_player = game_state.get("menu_bgm_player") as AudioStreamPlayer
	if menu_player == null or _stream_path(menu_player.stream) != SPLASH_PATH:
		_fail("USE did not swap the shared menu BGM stream to Splash Piano.")
		return
	if absf(menu_player.volume_db - -6.0) > 0.75:
		_fail("USE changed the shared menu BGM volume unexpectedly.")
		return

	scene.call("_start_option_music_sample")
	await process_frame
	scene.call("_show_screen", "main", false)
	await process_frame
	if preview_player.playing:
		_fail("Leaving Options did not stop the sample preview.")
		return

	root.remove_child(scene)
	scene.queue_free()
	await process_frame
	print("OPTION_MUSIC_PICKER_SMOKE_OK")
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


func _prepare_old_profile(game_state: Node) -> void:
	var profile: Dictionary = game_state.get_player_profile_snapshot()
	profile.erase("main_menu_music_id")
	profile["music_enabled"] = true
	profile["sound_enabled"] = true
	profile["music_volume"] = 1.0
	profile["sound_volume"] = 1.0
	game_state.set("player_profile", profile)


func _get_option_layout(scene: Node) -> Control:
	var layout := scene.get_node_or_null("Canvas/ContentLayer/Screens/OptionMenu/RecoveredLayout") as Control
	if layout == null and scene.has_method("_ensure_option_menu_layout"):
		scene.call("_ensure_option_menu_layout")
		await process_frame
		await process_frame
		layout = scene.get_node_or_null("Canvas/ContentLayer/Screens/OptionMenu/RecoveredLayout") as Control
	if scene.has_method("_refresh_option_menu"):
		scene.call("_refresh_option_menu")
		await process_frame
	return layout


func _check_picker_layout(layout: Control) -> bool:
	var panel := layout.get_node_or_null("Scroll/Content/SoundPanel/MenuMusicPanel") as Control
	var selector := layout.get_node_or_null("Scroll/Content/SoundPanel/MenuMusicPanel/SelectorButton") as TextureButton
	var sample := layout.get_node_or_null("Scroll/Content/SoundPanel/MenuMusicPanel/SampleButton") as TextureButton
	var use := layout.get_node_or_null("Scroll/Content/SoundPanel/MenuMusicPanel/UseButton") as TextureButton
	var dropdown := layout.get_node_or_null("Scroll/Content/SoundPanel/MenuMusicPanel/DropdownPanel") as Control
	var sound_row := layout.get_node_or_null("Scroll/Content/SoundPanel/SoundRow1") as Control
	if panel == null or selector == null or sample == null or use == null or dropdown == null or sound_row == null:
		_fail("Music picker controls are missing.")
		return false
	var buttons: Array[TextureButton] = [selector, sample, use]
	for button: TextureButton in buttons:
		if button.size.y < 52.0 or button.size.x < 96.0:
			_fail("Music picker control is below touch target size.")
			return false
	if panel.position.y + panel.size.y > sound_row.position.y:
		_fail("Music picker overlaps the Sound FX row.")
		return false
	var track_ids: Array[String] = [CLASSIC_ID, SPLASH_ID]
	for track_id: String in track_ids:
		var row := dropdown.get_node_or_null("TrackButton_%s" % track_id) as TextureButton
		if row == null:
			_fail("Music picker row is missing: %s" % track_id)
			return false
		if row.size.y < 52.0:
			_fail("Music picker row is below touch target size: %s" % track_id)
			return false
	return true


func _stream_path(stream: AudioStream) -> String:
	if stream == null:
		return ""
	return String(stream.resource_path).replace("\\", "/")


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
