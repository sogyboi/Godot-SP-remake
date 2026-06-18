extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

const VIEWPORT_SIZE := Vector2i(640, 1136)
const OUT_DIR := "res://artifacts/screenshots/social_friends"
const MANIFEST_PATH := "res://artifacts/screenshots/social_friends/manifest.json"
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
	if game_state.has_method("disable_social_online"):
		game_state.call("disable_social_online", true)
	await _settle_frames(6)

	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(24)
	if not bool(menu.call("debug_open_visual_target", "social")):
		_fail("Main menu did not accept the Social visual target.")
	await _settle_frames(12)

	var social_scene := _find_social_scene(menu)
	if social_scene == null:
		_fail("Embedded SocialFriendsScene is missing from MainMenuIDAReconstruction.")
	else:
		await _capture_default_online(social_scene)
		await _capture_bot_adventures(social_scene)
		await _capture_profile_popup(social_scene)
		await _capture_single_heart(social_scene)
		await _capture_send_all(social_scene)
		await _capture_online_consent(social_scene, game_state)
		await _capture_online_enabled(social_scene)
		await _capture_online_request(social_scene)
		await _capture_online_error(social_scene, game_state)
		await _capture_online_empty(social_scene, game_state)

	_write_manifest()
	if is_instance_valid(menu):
		menu.queue_free()
	if is_instance_valid(game_state):
		game_state.queue_free()
	await _settle_frames(4)

	if _failures.is_empty():
		print("SOCIAL_FRIENDS_VISUAL_CAPTURE_OK %s" % ProjectSettings.globalize_path(OUT_DIR))
		quit(0)
		return
	for failure: String in _failures:
		push_error(failure)
	print("SOCIAL_FRIENDS_VISUAL_CAPTURE_FAIL")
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


func _capture_default_online(social_scene: Node) -> void:
	await _settle_frames(10)
	var snapshot: Dictionary = social_scene.call("debug_social_friends_snapshot")
	_expect(str(snapshot.get("active_tab", "")) == "online", "Social opens directly on Online.")
	_expect(bool(snapshot.get("using_game_state_snapshot", false)), "Social menu is GameState-backed, not fixture-only.")
	_expect(_find_action(social_scene, "tab:online") != null, "Online tab is visible.")
	_expect(_find_action(social_scene, "tab:friends") != null, "Bot Adventures tab is visible.")
	_expect(_find_action(social_scene, "online_enable") != null, "Default Online screen exposes enable action.")
	_expect(_find_meta_value(social_scene, "social_friends_online_panel", "code_preview") != null, "Default Online screen previews friend-code panel.")
	_expect(_find_meta_value(social_scene, "social_friends_online_panel", "friends_preview") != null, "Default Online screen previews online friends.")
	_expect(_find_action(social_scene, "tab:board") == null, "Legacy Board tab is not visible.")
	_expect(_find_action(social_scene, "tab:invite") == null, "Legacy Invite tab is not visible.")
	_expect(_find_action(social_scene, "tab:code") == null, "Legacy Code tab is not visible.")
	_expect(_count_rows(social_scene, "friend") == 0, "Default Online screen hides local bot rows.")
	_expect(_count_social_tab_nodes(social_scene) >= 3, "Captured Online screen has the Online and Bot Adventures social tab controls.")
	_capture("social_friends_main_menu_online.png", "online_default", snapshot)


func _capture_bot_adventures(social_scene: Node) -> void:
	social_scene.call("debug_press_action", "tab:friends")
	await _settle_frames(10)
	var snapshot: Dictionary = social_scene.call("debug_social_friends_snapshot")
	_expect(str(snapshot.get("active_tab", "")) == "friends", "Bot Adventures tab can be selected.")
	_expect(_count_rows(social_scene, "friend") >= 3, "Bot Adventures menu renders active bot rows.")
	_expect(_count_rows(social_scene, "board") == 0, "Board rows are hidden.")
	_expect(_count_rows(social_scene, "incoming") == 0, "Invite rows are hidden.")
	_expect(_count_rows(social_scene, "code_reward") == 0, "Code reward rows are hidden.")
	_expect(_find_action(social_scene, "friend_like_all") != null, "Bot Adventures menu exposes send-all hearts.")
	_expect(_find_action(social_scene, "friend_info:FR-1001") != null, "Bot Adventures menu exposes profile info.")
	_expect(_find_meta(social_scene, "social_friends_card_face_portrait") != null, "Bot Adventures menu renders card-face portraits.")
	var bot_tab := _find_action(social_scene, "tab:friends")
	var bot_badge := _find_meta(bot_tab, "social_friends_tab_badge") as Label
	_expect(bot_badge != null and bot_badge.visible and bot_badge.text == str(_safe_int(snapshot.get("ready_hearts", 0), 0)), "Bot Adventures tab badge matches ready hearts.")
	var compact_row := _find_meta_value(social_scene, "social_friends_friend_code", "FR-1001") as Control
	_expect(compact_row != null and compact_row.custom_minimum_size.y <= 104.0, "Bot Adventures row uses compact online-style sizing.")
	_expect(_count_social_tab_nodes(social_scene) == 3, "Captured Bot Adventures screen only has Online and Bot Adventures social tab nodes.")
	_expect(_og_panel_frame_count(social_scene) >= 4, "Captured Bot Adventures screen uses OG texture-backed panels.")
	_expect(_is_og_button(_find_action(social_scene, "friend_like_all")), "Captured send-all uses an OG texture-backed button.")
	_expect(_is_og_button(_find_action(social_scene, "friend_info:FR-1001")), "Captured info button uses an OG texture-backed button.")
	_expect(_framed_card_face_count(social_scene) >= _count_rows(social_scene, "friend"), "Captured friend rows use framed card faces.")
	_expect(_fitted_portrait_count(social_scene) >= _count_rows(social_scene, "friend"), "Captured friend portraits stay contained and centered inside the OG frame.")
	_expect(_friend_list_portraits_match_popup_size(social_scene), "Friend list portraits match popup portrait frame size.")
	_expect(_friend_row_text_fits(social_scene), "Friend row text stays clear of action buttons.")
	_capture("social_friends_main_menu_bot_adventures.png", "bot_adventures", snapshot)


func _capture_profile_popup(social_scene: Node) -> void:
	social_scene.call("debug_press_action", "friend_info:FR-1001")
	await _settle_frames(10)
	var snapshot: Dictionary = social_scene.call("debug_social_friends_snapshot")
	_expect(bool(snapshot.get("profile_popup_visible", false)), "Friend profile popup is visible.")
	var popup := _find_meta(social_scene, "social_friends_profile_popup")
	_expect(popup != null and _find_action(popup, "friend_like:FR-1001") == null, "Profile popup is view-only.")
	_expect(_has_frame(popup, "common", "box_glass1.png"), "Captured popup uses OG glass body texture.")
	_expect(_has_frame(popup, "common", "topic_sub.png"), "Captured popup uses OG topic header texture.")
	_expect(_fitted_portrait_count(popup) >= 1, "Captured popup portrait stays contained and centered inside the OG frame.")
	_expect(_only_actions(popup, ["friend_popup_close"]), "Captured popup is view-only except close.")
	_capture("social_friends_profile_popup.png", "profile_popup", snapshot)
	social_scene.call("debug_press_action", "friend_popup_close")
	await _settle_frames(8)


func _capture_single_heart(social_scene: Node) -> void:
	var action := "friend_like:FR-1001"
	_expect(_find_action(social_scene, action) != null, "Single-heart action exists before pressing.")
	social_scene.call("debug_press_action", action)
	await _settle_frames(12)
	var snapshot: Dictionary = social_scene.call("debug_social_friends_snapshot")
	var button := _find_action(social_scene, action)
	_expect(button is Button and (button as Button).disabled, "Per-friend heart button becomes disabled after sending.")
	_capture("social_friends_action_single_heart.png", "single_heart_sent", snapshot)


func _capture_send_all(social_scene: Node) -> void:
	_expect(_find_action(social_scene, "friend_like_all") != null, "Send-all action exists before pressing.")
	social_scene.call("debug_press_action", "friend_like_all")
	await _settle_frames(12)
	var snapshot: Dictionary = social_scene.call("debug_social_friends_snapshot")
	var like_all := _find_action(social_scene, "friend_like_all")
	_expect(like_all is Button and (like_all as Button).disabled, "Send-all hearts button becomes disabled after all available hearts are sent.")
	_expect(_safe_int(snapshot.get("ready_hearts", -1), -1) == 0, "Ready-heart count drops to zero after send-all.")
	_capture("social_friends_action_send_all_hearts.png", "send_all_hearts", snapshot)


func _capture_online_consent(social_scene: Node, game_state: Node) -> void:
	game_state.set_meta(TEST_ONLINE_SOCIAL_MOCK_META, true)
	social_scene.call("debug_press_action", "tab:online")
	await _settle_frames(12)
	var snapshot: Dictionary = social_scene.call("debug_social_friends_snapshot")
	_expect(str(snapshot.get("active_tab", "")) == "online", "Online capture switches to Online tab.")
	_expect(_find_action(social_scene, "online_enable") != null, "Online consent capture exposes enable action.")
	_expect(_find_meta(social_scene, "social_friends_online_auto_refresh_toggle") != null, "Online consent capture exposes auto-refresh toggle.")
	_expect(_find_meta_value(social_scene, "social_friends_online_panel", "code_preview") != null, "Online consent capture keeps friend code as a preview.")
	_capture("social_friends_online_consent.png", "online_consent", snapshot)


func _capture_online_enabled(social_scene: Node) -> void:
	social_scene.call("debug_press_action", "online_enable")
	await _settle_frames(30)
	var snapshot: Dictionary = social_scene.call("debug_social_friends_snapshot")
	_expect(bool(snapshot.get("online_enabled", false)), "Online enabled capture has Online enabled.")
	_expect(bool(snapshot.get("online_configured", false)), "Online enabled capture has server mock auth configured.")
	_expect(_find_meta_value(social_scene, "social_friends_online_panel", "connection") != null, "Online enabled capture has connection card.")
	_expect(_find_meta_value(social_scene, "social_friends_online_panel", "code") != null, "Online enabled capture has one Your Code panel.")
	_expect(_find_meta_value(social_scene, "social_friends_online_panel", "add_friend") != null, "Online enabled capture has add-friend panel.")
	_expect(_find_meta_value(social_scene, "social_friends_online_panel", "hearts") != null, "Online enabled capture has useful hearts card.")
	_expect(_count_rows(social_scene, "online_friend") > 0, "Online enabled capture renders online friend rows when present.")
	_expect(_find_action(social_scene, "online_transfer_create") == null, "Online enabled capture keeps advanced actions collapsed.")
	_capture("social_friends_online_enabled.png", "online_enabled", snapshot)


func _capture_online_request(social_scene: Node) -> void:
	social_scene.call("debug_press_action", "online_add_friend_toggle")
	await _settle_frames(10)
	var input := _find_meta(social_scene, "social_friends_online_friend_code_input") as LineEdit
	_expect(input != null, "Online request capture exposes friend-code input.")
	if input != null:
		input.text = "SS-VIS001"
		input.emit_signal("text_changed", "SS-VIS001")
	social_scene.call("debug_press_action", "online_invite_send")
	await _settle_frames(30)
	var snapshot: Dictionary = social_scene.call("debug_social_friends_snapshot")
	_expect(_count_rows(social_scene, "online_outgoing") > 0, "Online request capture renders outgoing request rows.")
	_expect(_find_meta_value(social_scene, "social_friends_online_panel", "requests") != null, "Online request capture has compact request panel.")
	_capture("social_friends_online_request.png", "online_request", snapshot)


func _capture_online_error(social_scene: Node, game_state: Node) -> void:
	if game_state.has_method("_set_online_social_cache_error"):
		game_state.call("_set_online_social_cache_error", "network_error", "Server unavailable. Cached data is still shown.")
	social_scene.call("refresh_from_game_state")
	await _settle_frames(12)
	var snapshot: Dictionary = social_scene.call("debug_social_friends_snapshot")
	var online_state := _as_dictionary(snapshot.get("online_state", {}))
	_expect(str(online_state.get("last_status", "")).to_lower() == "error", "Online error capture keeps cached state with an error status.")
	_expect(_find_meta_value(social_scene, "social_friends_online_panel", "connection") != null, "Online error capture keeps the connection card visible.")
	_capture("social_friends_online_error_cached.png", "online_error_cached", snapshot)


func _capture_online_empty(social_scene: Node, game_state: Node) -> void:
	if game_state.has_method("remove_social_online_friend"):
		game_state.call("remove_social_online_friend", "SS-MOCK02")
	await _settle_frames(30)
	var snapshot: Dictionary = social_scene.call("debug_social_friends_snapshot")
	_expect(_count_rows(social_scene, "online_friend") == 0, "Online empty capture has no friend rows.")
	_expect(_find_meta_value(social_scene, "social_friends_online_panel", "connection") != null, "Online empty capture still shows connection status.")
	_expect(_find_meta_value(social_scene, "social_friends_online_panel", "code") != null, "Online empty capture still shows Your Code.")
	_expect(_find_meta_value(social_scene, "social_friends_online_panel", "empty_friends") != null, "Online empty capture shows a finished empty-friends panel.")
	_capture("social_friends_online_empty.png", "online_empty", snapshot)


func _capture(file_name: String, label: String, snapshot: Dictionary) -> void:
	var full_path := ProjectSettings.globalize_path(OUT_DIR.path_join(file_name))
	var make_dir_error := DirAccess.make_dir_recursive_absolute(full_path.get_base_dir())
	if make_dir_error != OK:
		_fail("Could not create screenshot directory: %s" % error_string(make_dir_error))
		return
	var viewport := root.get_viewport()
	if viewport == null:
		_fail("Viewport unavailable for %s capture." % label)
		return
	var image := viewport.get_texture().get_image()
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
	_captures.append({
		"label": label,
		"path": full_path,
		"active_tab": str(snapshot.get("active_tab", "")),
		"friend_count": _safe_int(snapshot.get("friend_count", 0), 0),
		"ready_hearts": _safe_int(snapshot.get("ready_hearts", 0), 0),
		"profile_popup_visible": bool(snapshot.get("profile_popup_visible", false)),
		"validation": validation,
	})


func _validate_image(image: Image) -> String:
	if image.get_width() < 100 or image.get_height() < 100:
		return "too_small"
	var sample_count := 0
	var bright_count := 0
	var dark_count := 0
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
			var luminance := (pixel.r + pixel.g + pixel.b) / 3.0
			if luminance > 0.08:
				bright_count += 1
			else:
				dark_count += 1
			sample_count += 1
	if sample_count <= 0:
		return "no_samples"
	if not varied:
		return "flat_image"
	if bright_count <= 4:
		return "mostly_black"
	if dark_count <= 4:
		return "mostly_white"
	return "ok"


func _write_manifest() -> void:
	var full_path := ProjectSettings.globalize_path(MANIFEST_PATH)
	var make_dir_error := DirAccess.make_dir_recursive_absolute(full_path.get_base_dir())
	if make_dir_error != OK:
		_fail("Could not create manifest directory: %s" % error_string(make_dir_error))
		return
	var file := FileAccess.open(full_path, FileAccess.WRITE)
	if file == null:
		_fail("Could not write Social capture manifest.")
		return
	file.store_string(JSON.stringify({
		"captures": _captures,
		"failures": _failures,
	}, "\t"))


func _find_social_scene(root_node: Node) -> Node:
	if root_node != null and root_node.has_method("debug_social_friends_snapshot"):
		return root_node
	for child: Node in root_node.get_children():
		var found := _find_social_scene(child)
		if found != null:
			return found
	return null


func _count_rows(root_node: Node, row_kind: String) -> int:
	var count := 0
	if str(root_node.get_meta("social_friends_row", "")) == row_kind:
		count += 1
	for child: Node in root_node.get_children():
		count += _count_rows(child, row_kind)
	return count


func _find_action(root_node: Node, action: String) -> Node:
	if root_node == null:
		return null
	if str(root_node.get_meta("social_friends_action", root_node.get_meta("action", ""))) == action:
		return root_node
	for child: Node in root_node.get_children():
		var found := _find_action(child, action)
		if found != null:
			return found
	return null


func _find_meta(root_node: Node, meta_key: String) -> Node:
	if root_node == null:
		return null
	if root_node.has_meta(meta_key):
		return root_node
	for child: Node in root_node.get_children():
		var found := _find_meta(child, meta_key)
		if found != null:
			return found
	return null


func _find_meta_value(root_node: Node, meta_key: String, meta_value: Variant) -> Node:
	if root_node == null:
		return null
	if root_node.has_meta(meta_key) and str(root_node.get_meta(meta_key)) == str(meta_value):
		return root_node
	for child: Node in root_node.get_children():
		var found := _find_meta_value(child, meta_key, meta_value)
		if found != null:
			return found
	return null


func _is_og_button(node: Node) -> bool:
	var button := node as Button
	return button != null and bool(button.get_meta("social_friends_og_button", false)) and str(button.get_meta("frame_normal", "")).begins_with("button_")


func _has_frame(root_node: Node, frame_set: String, frame_name: String) -> bool:
	if root_node == null:
		return false
	if str(root_node.get_meta("frame_set", "")) == frame_set and str(root_node.get_meta("frame_name", "")) == frame_name:
		return true
	for child: Node in root_node.get_children():
		if _has_frame(child, frame_set, frame_name):
			return true
	return false


func _has_frame_prefix(root_node: Node, frame_set: String, prefix: String, suffix: String) -> bool:
	if root_node == null:
		return false
	var frame_name := str(root_node.get_meta("frame_name", ""))
	if str(root_node.get_meta("frame_set", "")) == frame_set and frame_name.begins_with(prefix) and frame_name.ends_with(suffix):
		return true
	for child: Node in root_node.get_children():
		if _has_frame_prefix(child, frame_set, prefix, suffix):
			return true
	return false


func _count_social_tab_nodes(root_node: Node) -> int:
	if root_node == null:
		return 0
	var action := str(root_node.get_meta("action", root_node.get_meta("social_friends_action", "")))
	var count := 1 if root_node.has_meta("social_friends_tab") or str(root_node.name) == "TabBar" or action.begins_with("tab:") else 0
	for child: Node in root_node.get_children():
		count += _count_social_tab_nodes(child)
	return count


func _framed_card_face_count(root_node: Node) -> int:
	if root_node == null:
		return 0
	var count := 1 if root_node.has_meta("social_friends_portrait") and _find_meta(root_node, "social_friends_card_face_portrait") != null and _has_frame_prefix(root_node, "card", "card_frame_", "_face.png") else 0
	for child: Node in root_node.get_children():
		count += _framed_card_face_count(child)
	return count


func _friend_list_portraits_match_popup_size(root_node: Node) -> bool:
	if root_node == null:
		return false
	for row in _nodes_with_row_kind(root_node, "friend"):
		var frame := _find_meta(row, "social_friends_portrait_frame") as TextureRect
		if frame == null:
			return false
		var size := frame.get_global_rect().size
		if absf(size.x - 82.0) > 1.0 or absf(size.y - 82.0) > 1.0:
			return false
	return true


func _friend_row_text_fits(root_node: Node) -> bool:
	if root_node == null:
		return false
	for row in _nodes_with_row_kind(root_node, "friend"):
		var text_box := _find_meta(row, "social_friends_row_text") as Control
		var actions := _find_meta(row, "social_friends_row_actions") as Control
		if text_box == null or actions == null:
			return false
		var text_rect := text_box.get_global_rect()
		var action_rect := actions.get_global_rect()
		var row_rect := (row as Control).get_global_rect() if row is Control else Rect2()
		if text_rect.size.x <= 120.0:
			return false
		if text_rect.end.x > action_rect.position.x - 6.0:
			return false
		if row_rect.size.x > 0.0 and text_rect.end.x > row_rect.end.x:
			return false
	return true


func _nodes_with_row_kind(root_node: Node, row_kind: String) -> Array:
	var nodes := []
	_collect_nodes_with_row_kind(root_node, row_kind, nodes)
	return nodes


func _collect_nodes_with_row_kind(root_node: Node, row_kind: String, nodes: Array) -> void:
	if root_node == null:
		return
	if str(root_node.get_meta("social_friends_row", "")) == row_kind:
		nodes.append(root_node)
	for child: Node in root_node.get_children():
		_collect_nodes_with_row_kind(child, row_kind, nodes)


func _fitted_portrait_count(root_node: Node) -> int:
	if root_node == null:
		return 0
	var count := 0
	if root_node.has_meta("social_friends_portrait"):
		var face := _find_meta(root_node, "social_friends_card_face_portrait") as TextureRect
		var frame := _find_meta(root_node, "social_friends_portrait_frame") as TextureRect
		if _portrait_is_contained_and_centered(face, frame):
			count += 1
	for child: Node in root_node.get_children():
		count += _fitted_portrait_count(child)
	return count


func _portrait_is_contained_and_centered(face: TextureRect, frame: TextureRect) -> bool:
	if face == null or frame == null or face.texture == null:
		return false
	if face.expand_mode != TextureRect.EXPAND_IGNORE_SIZE:
		return false
	if face.stretch_mode != TextureRect.STRETCH_KEEP_ASPECT_CENTERED:
		return false
	var face_rect := face.get_global_rect()
	var frame_rect := frame.get_global_rect()
	if face_rect.size.x <= 0.0 or face_rect.size.y <= 0.0 or frame_rect.size.x <= 0.0 or frame_rect.size.y <= 0.0:
		return false
	var tolerance := 1.5
	if face_rect.position.x < frame_rect.position.x - tolerance or face_rect.position.y < frame_rect.position.y - tolerance:
		return false
	if face_rect.end.x > frame_rect.end.x + tolerance or face_rect.end.y > frame_rect.end.y + tolerance:
		return false
	var center_delta := face_rect.get_center() - frame_rect.get_center()
	if absf(center_delta.x) > tolerance or absf(center_delta.y) > tolerance:
		return false
	var width_ratio := face_rect.size.x / frame_rect.size.x
	var height_ratio := face_rect.size.y / frame_rect.size.y
	return width_ratio >= 0.78 and width_ratio <= 0.95 and height_ratio >= 0.78 and height_ratio <= 0.95


func _og_panel_frame_count(root_node: Node) -> int:
	if root_node == null:
		return 0
	var panel_frames := ["box_glass1.png", "myinfo_box.png", "myinfo_resource_box.png", "list_selectbox.png", "codebox.png", "friend_pop_1.png", "friend_pop_2.png"]
	var count := 1 if bool(root_node.get_meta("social_friends_og_panel", false)) and panel_frames.has(str(root_node.get_meta("frame_name", ""))) else 0
	for child: Node in root_node.get_children():
		count += _og_panel_frame_count(child)
	return count


func _only_actions(root_node: Node, allowed: Array[String]) -> bool:
	if root_node == null:
		return true
	var action := str(root_node.get_meta("social_friends_action", root_node.get_meta("action", "")))
	if action != "" and not allowed.has(action):
		return false
	for child: Node in root_node.get_children():
		if not _only_actions(child, allowed):
			return false
	return true


func _settle_frames(count: int) -> void:
	for _i: int in range(count):
		await process_frame


func _safe_int(value: Variant, fallback := 0) -> int:
	if value is int:
		return value
	if value is float:
		return int(value)
	if value is bool:
		return 1 if value else 0
	var text := str(value)
	return text.to_int() if text.is_valid_int() else fallback


func _as_dictionary(value: Variant) -> Dictionary:
	if value is Dictionary:
		return value as Dictionary
	return {}


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("[OK] ", message)
	else:
		_fail(message)


func _fail(message: String) -> void:
	if _failures.has(message):
		return
	_failures.append(message)
