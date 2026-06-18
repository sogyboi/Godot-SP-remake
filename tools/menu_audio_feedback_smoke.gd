extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")
const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const ProfileSetupOverlayScene := preload("res://scenes/ProfileSetupOverlay.tscn")
const SocialFriendsScene := preload("res://scenes/SocialFriendsScene.tscn")
const AttendanceScene := preload("res://scenes/OGAttendanceReconstructionScene.tscn")
const RouletteScene := preload("res://scenes/RouletteSpinScene.tscn")

const TEST_DISABLE_SAVE_META := "codex_disable_persistence"

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await _dispose_existing_game_state()
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta(TEST_DISABLE_SAVE_META, true)
	root.add_child(game_state)
	await _settle_frames(3)
	_set_audio_profile(game_state, true, 0.25)

	await _check_main_menu_audio(game_state)
	await _check_profile_setup_audio(game_state)
	await _check_social_friends_audio(game_state)
	await _check_attendance_audio(game_state)
	await _check_roulette_audio(game_state)

	if _failures.is_empty():
		print("MENU_AUDIO_FEEDBACK_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("MENU_AUDIO_FEEDBACK_SMOKE_FAIL")
	quit(1)


func _check_main_menu_audio(game_state: Node) -> void:
	_set_audio_profile(game_state, true, 0.25)
	var scene := MainMenuScene.instantiate()
	root.add_child(scene)
	await _settle_frames(8)
	_expect(scene.has_method("debug_sound_kind_for_action"), "Main menu exposes debug sound classification.")
	if scene.has_method("debug_sound_kind_for_action"):
		_expect(str(scene.call("debug_sound_kind_for_action", "ui:worldboss_tab:worldboss")) == "tab", "World boss tabs resolve to tab SFX.")
		_expect(str(scene.call("debug_sound_kind_for_action", "ui:worldboss_claim:worldboss:daily")) == "reward", "World boss claims resolve to reward SFX.")
		_expect(str(scene.call("debug_sound_kind_for_action", "ui:option_sound_toggle")) == "toggle", "Option toggles resolve to toggle SFX.")
		_expect(str(scene.call("debug_sound_kind_for_action", "ui:overlay_close:InfoPopup")) == "back", "Close actions resolve to back SFX.")
	if scene.has_method("debug_play_named_sound"):
		scene.call("debug_play_named_sound", "ok")
		await _settle_frames(1)
		_expect(_player_stream_path(scene.get_node_or_null("Audio/FxPlayer") as AudioStreamPlayer) == "res://ref/sfx/ok_btn.mp3", "Main menu ok SFX uses ok_btn.")
	_set_audio_profile(game_state, false, 0.25)
	if scene.has_method("debug_play_named_sound"):
		scene.call("debug_play_named_sound", "confirm")
		await _settle_frames(1)
		var fx_player := scene.get_node_or_null("Audio/FxPlayer") as AudioStreamPlayer
		_expect(fx_player != null and not fx_player.playing, "Main menu sound disabled prevents playback.")
	_dispose_node(scene)
	await _settle_frames(3)


func _check_profile_setup_audio(game_state: Node) -> void:
	_set_audio_profile(game_state, true, 0.25)
	var overlay := ProfileSetupOverlayScene.instantiate()
	root.add_child(overlay)
	await _settle_frames(3)
	var profile := _profile_snapshot(game_state)
	var avatars := [{
		"profile_avatar_owned_id": 101,
		"profile_avatar_catalog_id": 101,
		"name": "Audio Hero",
		"level": 1,
	}]
	overlay.call("configure", game_state, avatars, profile)
	await _settle_frames(2)
	overlay.call("debug_play_sfx_kind", "avatar")
	await _settle_frames(1)
	_expect(str(overlay.call("debug_sfx_stream_path")) == "res://ref/sfx/unit_tap.mp3", "Profile avatar select uses unit_tap.")
	_expect(_volume_matches(float(overlay.call("debug_sfx_volume_db")), float(game_state.call("get_sound_volume_db", 0.0))), "Profile setup SFX volume follows GameState.")
	_set_audio_profile(game_state, false, 0.25)
	overlay.call("debug_play_sfx_kind", "begin")
	await _settle_frames(1)
	var player := overlay.get_node_or_null("ProfileSetupSfx") as AudioStreamPlayer
	_expect(player != null and not player.playing, "Profile setup sound disabled prevents playback.")
	_dispose_node(overlay)
	await _settle_frames(2)


func _check_social_friends_audio(game_state: Node) -> void:
	_set_audio_profile(game_state, true, 0.25)
	var scene := SocialFriendsScene.instantiate()
	root.add_child(scene)
	await _settle_frames(3)
	scene.call("configure", game_state, true)
	await _settle_frames(3)
	_expect(str(scene.call("debug_social_sound_stream_path", "tab:online")) == "res://audio/ss_btn_04.mp3", "Social tabs use ss_btn_04.")
	_expect(str(scene.call("debug_social_sound_stream_path", "online_copy_code")) == "res://audio/ss_btn_02.mp3", "Social copy/info actions use ss_btn_02.")
	_expect(str(scene.call("debug_social_sound_stream_path", "online_like_all")) == "res://ref/sfx/go_btn.mp3", "Social heart actions use go_btn.")
	_expect(str(scene.call("debug_social_sound_stream_path", "online_claim_gifts")) == "res://ref/sfx/popup_on.mp3", "Social claim actions use popup_on.")
	_expect(str(scene.call("debug_social_sound_stream_path", "friend_remove:FR-1")) == "res://ref/sfx/back_btn.mp3", "Social remove actions use back_btn.")
	scene.call("debug_play_social_action_sound", "online_like_all")
	await _settle_frames(1)
	_expect(str(scene.call("debug_sfx_stream_path")) == "res://ref/sfx/go_btn.mp3", "Social action playback uses mapped stream.")
	_expect(_volume_matches(float(scene.call("debug_sfx_volume_db")), float(game_state.call("get_sound_volume_db", 0.0))), "Social SFX volume follows GameState.")
	_set_audio_profile(game_state, false, 0.25)
	scene.call("debug_play_social_action_sound", "online_refresh")
	await _settle_frames(1)
	var player := scene.get_node_or_null("SocialFriendsSfx") as AudioStreamPlayer
	_expect(player != null and not player.playing, "Social sound disabled prevents playback.")
	_dispose_node(scene)
	await _settle_frames(2)


func _check_attendance_audio(game_state: Node) -> void:
	_set_audio_profile(game_state, true, 0.25)
	var scene := AttendanceScene.instantiate()
	root.add_child(scene)
	await _settle_frames(3)
	scene.call("debug_play_sfx_kind", "popup")
	await _settle_frames(1)
	_expect(str(scene.call("debug_sfx_stream_path")) == "res://ref/sfx/popup_on.mp3", "Attendance popup uses popup_on.")
	_expect(_volume_matches(float(scene.call("debug_sfx_volume_db")), float(game_state.call("get_sound_volume_db", 0.0))), "Attendance SFX volume follows GameState.")
	_set_audio_profile(game_state, false, 0.25)
	scene.call("debug_play_sfx_kind", "ok")
	await _settle_frames(1)
	var player := scene.get_node_or_null("AttendanceSelectSound") as AudioStreamPlayer
	_expect(player != null and not player.playing, "Attendance sound disabled prevents playback.")
	_dispose_node(scene)
	await _settle_frames(2)


func _check_roulette_audio(game_state: Node) -> void:
	_set_audio_profile(game_state, true, 0.25)
	var scene := RouletteScene.instantiate()
	root.add_child(scene)
	await _settle_frames(3)
	scene.call("debug_play_sfx_kind", "start")
	await _settle_frames(1)
	_expect(str(scene.call("debug_sfx_stream_path")) == "res://ref/sfx/roulette_start.mp3", "Roulette start uses roulette_start.")
	_expect(_volume_matches(float(scene.call("debug_sfx_volume_db")), float(game_state.call("get_sound_volume_db", 0.0))), "Roulette SFX volume follows GameState.")
	scene.call("debug_play_sfx_kind", "roll")
	await _settle_frames(1)
	_expect(str(scene.call("debug_roll_stream_path")) == "res://ref/sfx/roulette_roll.mp3", "Roulette roll loop uses roulette_roll.")
	_set_audio_profile(game_state, false, 0.25)
	scene.call("debug_play_sfx_kind", "stop")
	await _settle_frames(1)
	var player := scene.get_node_or_null("RouletteSfx") as AudioStreamPlayer
	_expect(player != null and not player.playing, "Roulette sound disabled prevents playback.")
	_dispose_node(scene)
	await _settle_frames(2)


func _set_audio_profile(game_state: Node, enabled: bool, volume: float) -> void:
	if game_state == null:
		return
	var profile := _profile_snapshot(game_state)
	profile["profile_setup_complete"] = true
	profile["username"] = "Audio Tester"
	profile["sound_enabled"] = enabled
	profile["sound_volume"] = clampf(volume, 0.0, 1.0)
	profile["music_enabled"] = true
	profile["music_volume"] = 1.0
	game_state.set("player_profile", profile)


func _profile_snapshot(game_state: Node) -> Dictionary:
	if game_state != null and game_state.has_method("get_player_profile_snapshot"):
		var snapshot: Variant = game_state.call("get_player_profile_snapshot")
		if snapshot is Dictionary:
			return (snapshot as Dictionary).duplicate(true)
	if game_state != null:
		var profile: Variant = game_state.get("player_profile")
		if profile is Dictionary:
			return (profile as Dictionary).duplicate(true)
	return {}


func _player_stream_path(player: AudioStreamPlayer) -> String:
	if player == null or player.stream == null:
		return ""
	return str(player.stream.resource_path).replace("\\", "/")


func _volume_matches(actual: float, expected: float) -> bool:
	return absf(actual - expected) <= 0.05


func _dispose_node(node: Node) -> void:
	if node != null and is_instance_valid(node):
		root.remove_child(node)
		node.queue_free()


func _dispose_existing_game_state() -> void:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.queue_free()
		await _settle_frames(2)


func _settle_frames(count: int) -> void:
	for _index in range(count):
		await process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition and not _failures.has(message):
		_failures.append(message)
