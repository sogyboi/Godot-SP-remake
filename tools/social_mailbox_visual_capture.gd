extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

const VIEWPORT_SIZE := Vector2i(640, 1136)
const OUT_DIR := "res://artifacts/screenshots/social_mailbox"
const MANIFEST_PATH := "res://artifacts/screenshots/social_mailbox/manifest.json"
const TEST_DISABLE_SAVE_META := "codex_disable_persistence"
const TEST_ONLINE_SOCIAL_MOCK_META := "codex_mock_online_social"

var _failures: Array[String] = []
var _captures: Array[Dictionary] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(VIEWPORT_SIZE)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_size = VIEWPORT_SIZE
	root.size = VIEWPORT_SIZE

	var game_state := _create_game_state()
	if game_state.has_method("reset_session_from_seed"):
		game_state.call("reset_session_from_seed")
	if game_state.has_method("complete_profile_setup"):
		game_state.call("complete_profile_setup", "Player", "res://ref/sprites/qb_t_288.png")
	game_state.set_meta(TEST_ONLINE_SOCIAL_MOCK_META, true)
	if game_state.has_method("disable_social_online"):
		game_state.call("disable_social_online", true)
	await _settle_frames(4)
	if game_state.has_method("enable_social_online"):
		game_state.call("enable_social_online")
	await _settle_online_state(game_state)

	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(18)

	await _capture_mailbox(menu, game_state, "mailbox_rewards.png", "mailbox_rewards", _mailbox_rewards_cache(), true)
	await _capture_mailbox(menu, game_state, "mailbox_empty.png", "mailbox_empty", _mailbox_empty_cache(), false)
	await _capture_mailbox(menu, game_state, "mailbox_activity_heavy.png", "mailbox_activity_heavy", _mailbox_activity_cache(), true)
	await _capture_mailbox(menu, game_state, "mailbox_backend_error.png", "mailbox_backend_error", _mailbox_error_cache(), false)

	_write_manifest()
	if is_instance_valid(menu):
		menu.queue_free()
	if is_instance_valid(game_state):
		game_state.queue_free()
	await _settle_frames(4)

	if _failures.is_empty():
		print("SOCIAL_MAILBOX_VISUAL_CAPTURE_OK %s" % ProjectSettings.globalize_path(OUT_DIR))
		quit(0)
		return
	for failure: String in _failures:
		push_error(failure)
	print("SOCIAL_MAILBOX_VISUAL_CAPTURE_FAIL")
	quit(1)


func _create_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.set_meta(TEST_DISABLE_SAVE_META, true)
		return existing
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta(TEST_DISABLE_SAVE_META, true)
	root.add_child(game_state)
	return game_state


func _settle_online_state(game_state: Node) -> void:
	for _index in range(30):
		await _settle_frames(1)
		if game_state.has_method("get_social_online_snapshot"):
			var snapshot: Dictionary = game_state.call("get_social_online_snapshot")
			if not bool(snapshot.get("loading", false)):
				return


func _capture_mailbox(menu: Node, game_state: Node, file_name: String, label: String, cache: Dictionary, update_available: bool) -> void:
	_seed_mailbox_cache(game_state, cache)
	menu.set("_update_available", update_available)
	menu.call("_show_screen", "gift", false)
	await _settle_frames(14)
	_expect(str(menu.get("_current_screen")) == "gift", "%s opens the Mailbox screen." % label)
	_expect(_node_with_meta(menu, "mailbox_summary") != null, "%s renders the Mailbox summary." % label)
	if label == "mailbox_rewards":
		_expect(_node_with_action(menu, "ui:mailbox_claim_hearts") != null, "Reward capture renders heart claim action.")
		_expect(_node_with_meta_value(menu, "mailbox_icon_kind", "heart_gift") != null, "Reward capture uses OG heart reward icon.")
	if label == "mailbox_empty":
		_expect(_node_with_meta(menu, "mailbox_empty_panel") != null, "Empty capture renders a finished empty panel.")
		_expect(_node_with_action(menu, "ui:mailbox_refresh") != null, "Empty capture exposes a real refresh action.")
	if label == "mailbox_activity_heavy":
		_expect(_node_with_meta_value(menu, "mailbox_section_header", "new") != null, "Activity-heavy capture renders new activity.")
		_expect(_node_with_meta_value(menu, "mailbox_section_header", "history") != null, "Activity-heavy capture renders history header.")
	if label == "mailbox_backend_error":
		var status_label := _node_named(_node_with_meta(menu, "mailbox_summary"), "Status") as Label
		_expect(status_label != null and status_label.text == "ERROR", "Backend-error capture surfaces ERROR status.")
	_capture(file_name, label, menu)


func _seed_mailbox_cache(game_state: Node, cache: Dictionary) -> void:
	var existing: Dictionary = {}
	var existing_variant: Variant = game_state.get("_online_social_cache")
	if existing_variant is Dictionary:
		existing = (existing_variant as Dictionary).duplicate(true)
	for key: String in cache.keys():
		existing[key] = cache[key]
	existing["last_sync_unix"] = int(Time.get_unix_time_from_system())
	game_state.set("_online_social_cache", existing)
	var profile_variant: Variant = game_state.get("player_profile")
	if profile_variant is Dictionary:
		var profile := profile_variant as Dictionary
		profile["online_social_last_status"] = str(existing.get("last_status", "online"))
		profile["online_social_last_sync_unix"] = _safe_int(existing.get("last_sync_unix", 0), 0)
		game_state.set("player_profile", profile)
	if game_state.has_signal("social_online_state_changed"):
		game_state.emit_signal("social_online_state_changed")


func _base_cache() -> Dictionary:
	return {
		"claimable_gift_count": 0,
		"incoming_requests": [],
		"activity_feed": [],
		"mailbox_read_ids": {},
		"last_status": "online",
		"status_message": "Online mailbox ready.",
	}


func _mailbox_rewards_cache() -> Dictionary:
	var cache := _base_cache()
	cache["claimable_gift_count"] = 3
	cache["activity_feed"] = [_activity("reward_heart_1", "heart_received", "Sogy sent a heart", "A heart gift is waiting in your mailbox.", "now", "SS-SOGY01", 128)]
	return cache


func _mailbox_empty_cache() -> Dictionary:
	var cache := _base_cache()
	cache["status_message"] = "No online inbox items yet."
	return cache


func _mailbox_activity_cache() -> Dictionary:
	var cache := _base_cache()
	cache["claimable_gift_count"] = 1
	cache["incoming_requests"] = [_request("FR-MAIL-7", "Mailbox Friend", 128)]
	cache["activity_feed"] = [
		_activity("activity_heart", "heart_received", "Mailbox Friend sent a heart", "A heart is waiting in social gifts.", "recent", "FR-MAIL-7", 128),
		_activity("activity_profile", "profile_synced", "Profile synced", "Your online helper card was updated.", "today", "", 0),
		_activity("activity_accept", "friend_added", "Sogy joined Online", "Online helper is ready for adventures.", "today", "SS-SOGY01", 0),
		_activity("activity_read_1", "account_created", "Online profile created", "Your online friend code is ready.", "old", "", 0),
		_activity("activity_read_2", "heart_claimed", "Heart gifts claimed", "Friend Points were added to your profile.", "old", "", 0),
	]
	cache["mailbox_read_ids"] = {"activity_read_1": true, "activity_read_2": true}
	return cache


func _mailbox_error_cache() -> Dictionary:
	var cache := _base_cache()
	cache["last_status"] = "error"
	cache["status_message"] = "Sync failed. Cached mail is still shown."
	cache["activity_feed"] = [_activity("cached_error_activity", "heart_received", "Cached heart gift", "This cached activity remains available while offline.", "cached", "FR-CACHE-1", 128)]
	return cache


func _request(friend_code: String, name: String, leader_card: int) -> Dictionary:
	return {
		"frCode": friend_code,
		"friend_code": friend_code,
		"nick": name,
		"name": name,
		"level": 27,
		"leaderCard": leader_card,
		"profile_avatar_catalog_id": leader_card,
		"status": "incoming",
		"date": "today",
	}


func _activity(item_id: String, event_type: String, title: String, body: String, date: String, friend_code: String, leader_card: int) -> Dictionary:
	var actor := {}
	if friend_code != "":
		actor = {
			"frCode": friend_code,
			"friend_code": friend_code,
			"nick": "Online Helper",
			"leaderCard": leader_card,
			"profile_avatar_catalog_id": leader_card,
		}
	return {
		"id": item_id,
		"event_type": event_type,
		"title": title,
		"body": body,
		"date": date,
		"actor": actor,
		"payload": {"friend_code": friend_code} if friend_code != "" else {},
	}


func _capture(file_name: String, label: String, menu: Node) -> void:
	var full_path := ProjectSettings.globalize_path(OUT_DIR.path_join(file_name))
	var make_dir_error := DirAccess.make_dir_recursive_absolute(full_path.get_base_dir())
	if make_dir_error != OK:
		_fail("Could not create screenshot directory: %s" % error_string(make_dir_error))
		return
	var image := root.get_viewport().get_texture().get_image()
	if image == null:
		_fail("Viewport image unavailable for %s capture." % label)
		return
	var validation := _validate_image(image)
	if validation != "ok":
		_fail("%s screenshot failed validation: %s." % [label, validation])
	var save_error := image.save_png(full_path)
	if save_error != OK:
		_fail("Could not save %s capture: %s" % [label, error_string(save_error)])
		return
	var counts_label := _node_named(_node_with_meta(menu, "mailbox_summary"), "Counts") as Label
	_captures.append({
		"label": label,
		"path": full_path,
		"counts": counts_label.text if counts_label != null else "",
		"validation": validation,
	})


func _validate_image(image: Image) -> String:
	if image.get_width() < 100 or image.get_height() < 100:
		return "too_small"
	var sample_count := 0
	var bright_count := 0
	var first := image.get_pixel(0, 0)
	var varied := false
	var step_x := maxi(image.get_width() / 16, 1)
	var step_y := maxi(image.get_height() / 16, 1)
	for y in range(0, image.get_height(), step_y):
		for x in range(0, image.get_width(), step_x):
			var pixel := image.get_pixel(x, y)
			var delta := absf(pixel.r - first.r) + absf(pixel.g - first.g) + absf(pixel.b - first.b) + absf(pixel.a - first.a)
			if delta > 0.05:
				varied = true
			if (pixel.r + pixel.g + pixel.b) / 3.0 > 0.08:
				bright_count += 1
			sample_count += 1
	if sample_count <= 0:
		return "no_samples"
	if not varied:
		return "flat_image"
	if bright_count <= 4:
		return "mostly_black"
	return "ok"


func _write_manifest() -> void:
	var full_path := ProjectSettings.globalize_path(MANIFEST_PATH)
	var make_dir_error := DirAccess.make_dir_recursive_absolute(full_path.get_base_dir())
	if make_dir_error != OK:
		_fail("Could not create manifest directory: %s" % error_string(make_dir_error))
		return
	var file := FileAccess.open(full_path, FileAccess.WRITE)
	if file == null:
		_fail("Could not write Mailbox capture manifest.")
		return
	file.store_string(JSON.stringify({"captures": _captures, "failures": _failures}, "\t"))


func _node_with_action(root_node: Node, action: String) -> Node:
	if root_node == null:
		return null
	if str(root_node.get_meta("action", "")) == action:
		return root_node
	for child: Node in root_node.get_children():
		var found := _node_with_action(child, action)
		if found != null:
			return found
	return null


func _node_with_meta(root_node: Node, key: String) -> Node:
	if root_node == null:
		return null
	if root_node.has_meta(key):
		return root_node
	for child: Node in root_node.get_children():
		var found := _node_with_meta(child, key)
		if found != null:
			return found
	return null


func _node_with_meta_value(root_node: Node, key: String, value: String) -> Node:
	if root_node == null:
		return null
	if root_node.has_meta(key) and str(root_node.get_meta(key)) == value:
		return root_node
	for child: Node in root_node.get_children():
		var found := _node_with_meta_value(child, key, value)
		if found != null:
			return found
	return null


func _node_named(root_node: Node, node_name: String) -> Node:
	if root_node == null:
		return null
	if str(root_node.name) == node_name:
		return root_node
	for child: Node in root_node.get_children():
		var found := _node_named(child, node_name)
		if found != null:
			return found
	return null


func _settle_frames(count: int) -> void:
	for _index in range(maxi(count, 1)):
		await process_frame


func _safe_int(value: Variant, fallback := 0) -> int:
	if typeof(value) == TYPE_INT:
		return int(value)
	if typeof(value) == TYPE_FLOAT:
		return int(value)
	if typeof(value) == TYPE_STRING and str(value).is_valid_int():
		return int(str(value))
	return fallback


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("[OK] ", message)
	else:
		_fail(message)


func _fail(message: String) -> void:
	push_error("[FAIL] %s" % message)
	_failures.append(message)
