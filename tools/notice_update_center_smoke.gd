extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")

var _state: Node = null


class FakeGameState:
	extends Node

	signal player_profile_changed

	var player_profile := {
		"username": "Tester",
		"gems": 100,
		"gold": 1000,
		"wine": 3,
		"level": 6,
		"profile_setup_complete": true,
		"profile_picture_path": "res://ref/sprites/qb_t_288.png",
		"music_enabled": false,
		"sound_enabled": false,
	}
	var _scheduled_push := {}
	var _last_update_push_key := ""

	func get_player_profile_snapshot() -> Dictionary:
		return player_profile.duplicate(true)

	func save_game() -> void:
		pass

	func schedule_apk_update_available_notification(update_info: Dictionary) -> Dictionary:
		var release_key := "%s:%s:%d" % [
			str(update_info.get("platform", "android")),
			str(update_info.get("latest_version", "")),
			int(update_info.get("latest_version_code", 0)),
		]
		if _last_update_push_key == release_key:
			return {"ok": true, "scheduled": false, "already_sent": true, "release_key": release_key}
		_last_update_push_key = release_key
		var notification_id := "push_apk_update_available_smoke"
		_scheduled_push[notification_id] = {
			"id": notification_id,
			"title": "Spirit Stones update available",
			"body": "Smoke update notification.",
			"unix_time": int(Time.get_unix_time_from_system()) + 1,
			"channel": "system",
		}
		return {"ok": true, "scheduled": true, "release_key": release_key, "notification_id": notification_id}

	func debug_get_scheduled_push_notifications() -> Dictionary:
		return _scheduled_push.duplicate(true)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_state = root.get_node_or_null("GameState")
	if _state == null:
		_state = FakeGameState.new()
		_state.name = "GameState"
		root.add_child(_state)
	_state.set_meta("codex_disable_persistence", true)
	var profile_variant: Variant = _state.get("player_profile")
	if profile_variant is Dictionary:
		var profile := (profile_variant as Dictionary).duplicate(true)
		profile["push_all"] = true
		profile["push_apk_update"] = true
		profile["push_update_available_last_notified_key"] = ""
		profile["push_update_available_pending"] = {}
		_state.set("player_profile", profile)

	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	menu.set("_update_config_loaded", true)
	menu.set("_update_config_cache", {
		"schema": 1,
		"enabled": true,
		"current_version": "0.4.1-alpha",
		"current_version_code": 5,
		"manifest_url": "",
		"release_page_url": "",
	})
	await process_frame
	await process_frame

	menu.call("_show_screen", "notice")
	await process_frame
	menu.call("_refresh_notice_menu")
	await process_frame

	var shortcut_label := menu.get_node_or_null("Canvas/HubLayer/NoticeShortcut/PatchNotesLabel") as Label
	if shortcut_label == null or shortcut_label.text != "PATCH NOTES":
		_fail("Notice shortcut did not expose the PATCH NOTES runtime label.")
		return
	var shortcut_badge := menu.get_node_or_null("Canvas/HubLayer/NoticeShortcut/Badge") as Label
	var shortcut_badge_bg := menu.get_node_or_null("Canvas/HubLayer/NoticeShortcut/BadgeBg") as CanvasItem
	if shortcut_badge == null or shortcut_badge_bg == null:
		_fail("Notice shortcut update badge nodes are missing.")
		return
	if shortcut_badge.visible or shortcut_badge_bg.visible:
		_fail("Notice shortcut update badge should be hidden before a newer manifest is checked.")
		return

	var update_center := menu.get_node_or_null("Canvas/ContentLayer/Screens/NoticeMenu/RecoveredLayout/Scroll/Content/UpdateCenter") as Control
	if update_center == null:
		_fail("Notice Update Center panel was not created.")
		return
	var status := update_center.get_node_or_null("Status") as Label
	var meta := update_center.get_node_or_null("Meta") as Label
	var check_button := update_center.get_node_or_null("CheckButton") as TextureButton
	var download_button := update_center.get_node_or_null("DownloadButton") as TextureButton
	var release_button := update_center.get_node_or_null("ReleaseButton") as TextureButton
	if status == null or meta == null or check_button == null or download_button == null or release_button == null:
		_fail("Notice Update Center controls are incomplete.")
		return
	if not status.text.contains("Updater is ready"):
		_fail("Update Center did not show the setup-ready state.")
		return
	if check_button.disabled:
		_fail("Check button should remain tappable so it can explain missing setup.")
		return

	menu.call("_request_update_check")
	await process_frame
	if not status.text.contains("GitHub release manifest URL"):
		_fail("Missing manifest URL state did not explain the setup step.")
		return
	menu.set("_quiet_update_check_started", false)
	menu.call("_request_quiet_update_check_if_configured")
	await process_frame
	if bool(menu.get("_quiet_update_check_started")):
		_fail("Quiet update check should not start when no manifest URL is configured.")
		return

	var fake_manifest := {
		"schema": 1,
		"latest_version": "9.9.9-test",
		"latest_version_code": 999,
		"required": true,
		"release_page_url": "https://github.com/example/godot-spirit-stone-remake/releases/tag/v9.9.9-test",
		"notes": ["Smoke-test update available."],
		"platforms": {
			"android": {
				"artifact": "SpiritStone-android-v9.9.9-test.apk",
				"url": "https://github.com/example/godot-spirit-stone-remake/releases/download/v9.9.9-test/SpiritStone-android-v9.9.9-test.apk",
				"sha256": "test"
			},
			"windows": {
				"artifact": "SpiritStone-windows-v9.9.9-test.zip",
				"url": "https://github.com/example/godot-spirit-stone-remake/releases/download/v9.9.9-test/SpiritStone-windows-v9.9.9-test.zip",
				"sha256": "test"
			}
		}
	}
	menu.call("_apply_update_manifest", fake_manifest)
	await process_frame
	if _state.has_method("debug_get_scheduled_push_notifications"):
		var scheduled_push: Dictionary = _state.call("debug_get_scheduled_push_notifications")
		if not _has_prefix(scheduled_push, "push_apk_update_available"):
			_fail("Newer GitHub manifest did not schedule an APK update notification.")
			return
	if not status.text.contains("9.9.9-test") or not status.text.contains("available"):
		_fail("Update Center did not render the available-update state.")
		return
	if not meta.text.contains("Latest 9.9.9-test"):
		_fail("Update Center meta line did not show the checked latest version.")
		return
	if not download_button.visible or download_button.disabled:
		_fail("Download button did not become available for a newer platform package.")
		return
	var download_label := download_button.get_node_or_null("Text") as Label
	if download_label == null or download_label.text != "REQUIRED":
		_fail("Required update did not relabel the download button.")
		return
	if release_button.disabled:
		_fail("Release page button did not become available after manifest load.")
		return
	if not shortcut_badge.visible or not shortcut_badge_bg.visible or shortcut_badge.text != "NEW UPDATE":
		_fail("Newer GitHub manifest did not show the Notice shortcut NEW UPDATE badge.")
		return
	var shortcut := menu.get_node_or_null("Canvas/HubLayer/NoticeShortcut") as Control
	if shortcut == null or not shortcut.get_global_rect().encloses(shortcut_badge.get_global_rect()):
		_fail("Notice shortcut NEW UPDATE badge does not stay inside the shortcut button.")
		return
	if shortcut_badge.get_minimum_size().x > shortcut_badge.size.x + 2.0 or shortcut_badge.get_minimum_size().y > shortcut_badge.size.y + 2.0:
		_fail("Notice shortcut NEW UPDATE badge text does not fit in its resized badge.")
		return
	var android_download_target := str(menu.call(
		"_update_resolve_download_url_for_platform",
		"android",
		fake_manifest["platforms"]["android"]["url"],
		fake_manifest["platforms"]["android"]["artifact"],
		fake_manifest["release_page_url"]
	))
	if android_download_target != fake_manifest["release_page_url"]:
		_fail("Android APK download should open the release page instead of the direct GitHub asset URL.")
		return
	var windows_download_target := str(menu.call(
		"_update_resolve_download_url_for_platform",
		"windows",
		fake_manifest["platforms"]["windows"]["url"],
		fake_manifest["platforms"]["windows"]["artifact"],
		fake_manifest["release_page_url"]
	))
	if windows_download_target != fake_manifest["platforms"]["windows"]["url"]:
		_fail("Windows update packages should keep using the direct artifact URL.")
		return
	var current_manifest := fake_manifest.duplicate(true)
	current_manifest["latest_version"] = "0.4.1-alpha"
	current_manifest["latest_version_code"] = 5
	current_manifest["required"] = false
	menu.call("_apply_update_manifest", current_manifest)
	await process_frame
	if shortcut_badge.visible or shortcut_badge_bg.visible:
		_fail("Current GitHub manifest should hide the Notice shortcut update badge.")
		return

	print("NOTICE_UPDATE_CENTER_SMOKE_OK")
	quit()


func _has_prefix(entries: Dictionary, prefix: String) -> bool:
	for key_variant: Variant in entries.keys():
		if str(key_variant).begins_with(prefix):
			return true
	return false


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
