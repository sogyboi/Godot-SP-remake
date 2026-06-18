extends SceneTree

const GameStateScript := preload("res://scripts/game_state.gd")
const MAIN_MENU_SCENE := preload("res://scenes/MainMenuIDAReconstruction.tscn")

const SAVE_PATH := "user://player_state.json"
const SAVE_BACKUP_PATH := "user://player_state.backup.json"

var _save_bytes := PackedByteArray()
var _backup_bytes := PackedByteArray()
var _had_save := false
var _had_backup := false


func _initialize() -> void:
	_capture_save_files()
	_remove_save_files()

	var state := GameStateScript.new()
	state.name = "GameState"
	root.add_child(state)
	await process_frame
	await process_frame

	var profile: Dictionary = state.get_player_profile_snapshot()
	var setup_complete := false
	if profile.has("profile_setup_complete"):
		setup_complete = bool(profile.get("profile_setup_complete", false))

	var menu := MAIN_MENU_SCENE.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	if menu.has_method("_maybe_show_profile_setup_overlay"):
		menu.call("_maybe_show_profile_setup_overlay")
	await process_frame

	var overlay := menu.get_node_or_null("Canvas/OverlayLayer/ProfileSetupOverlay") as Control
	var title := menu.get_node_or_null("Canvas/OverlayLayer/ProfileSetupOverlay/Panel/Title") as Label
	var preview := menu.get_node_or_null("Canvas/OverlayLayer/ProfileSetupOverlay/Panel/PreviewPanel") as Control
	var name_input := menu.get_node_or_null("Canvas/OverlayLayer/ProfileSetupOverlay/Panel/NameInput") as LineEdit
	var avatar_scroll := menu.get_node_or_null("Canvas/OverlayLayer/ProfileSetupOverlay/Panel/AvatarOptions") as ScrollContainer
	var avatar_grid := menu.get_node_or_null("Canvas/OverlayLayer/ProfileSetupOverlay/Panel/AvatarOptions/AvatarGrid") as GridContainer
	var avatar_count := avatar_grid.get_child_count() if avatar_grid != null else 0
	var visible := overlay != null and overlay.visible
	var title_text := title.text if title != null else ""
	var selected_owned_id := -1
	if overlay != null and overlay.has_method("debug_selected_owned_id"):
		selected_owned_id = int(overlay.call("debug_selected_owned_id"))
	var expected_leader_owned_id := -1
	if state.has_method("get_active_party_card_ids"):
		var active_ids: Array = state.call("get_active_party_card_ids")
		if not active_ids.is_empty():
			expected_leader_owned_id = _safe_int(active_ids[0], -1)

	root.remove_child(menu)
	menu.queue_free()
	root.remove_child(state)
	state.queue_free()
	_restore_save_files()

	print("FRESH_PROFILE_SETUP complete=%s visible=%s title=%s avatars=%d" % [
		str(setup_complete),
		str(visible),
		title_text,
		avatar_count,
	])

	if setup_complete:
		push_error("Fresh profile default should not be marked complete.")
		quit(1)
		return
	if not visible or title_text != "CREATE PROFILE" or preview == null or name_input == null or avatar_scroll == null or avatar_count <= 0:
		push_error("Fresh profile setup overlay did not appear correctly.")
		quit(1)
		return
	if expected_leader_owned_id > 0 and selected_owned_id != expected_leader_owned_id:
		push_error("Fresh profile setup did not default to the active leader avatar. expected=%d actual=%d" % [expected_leader_owned_id, selected_owned_id])
		quit(1)
		return

	print("FRESH_PROFILE_SETUP_SMOKE_OK")
	quit(0)


func _capture_save_files() -> void:
	_had_save = FileAccess.file_exists(SAVE_PATH)
	_had_backup = FileAccess.file_exists(SAVE_BACKUP_PATH)
	if _had_save:
		_save_bytes = FileAccess.get_file_as_bytes(SAVE_PATH)
	if _had_backup:
		_backup_bytes = FileAccess.get_file_as_bytes(SAVE_BACKUP_PATH)


func _remove_save_files() -> void:
	if _had_save:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	if _had_backup:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BACKUP_PATH))


func _restore_save_files() -> void:
	if _had_save:
		var save_file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if save_file != null:
			save_file.store_buffer(_save_bytes)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	if _had_backup:
		var backup_file := FileAccess.open(SAVE_BACKUP_PATH, FileAccess.WRITE)
		if backup_file != null:
			backup_file.store_buffer(_backup_bytes)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BACKUP_PATH))


func _safe_int(value: Variant, fallback: int = 0) -> int:
	if value is int:
		return value
	if value is float:
		return int(value)
	if value is bool:
		return 1 if value else 0
	var text := str(value).strip_edges()
	return text.to_int() if text.is_valid_int() else fallback
