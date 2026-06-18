extends Control

const VIEW_SIZE := Vector2(640.0, 1136.0)
const CATALOG_PATH := "res://data/social_friends_ui_catalog.json"
const DISPLAY_FONT := preload("res://ref/assets/russia.ttf")
const CardCatalogScript := preload("res://scripts/card_catalog.gd")
const CardFacePortraitScript := preload("res://scripts/card_face_portrait.gd")
const SOCIAL_TAB_SFX: AudioStream = preload("res://audio/ss_btn_04.mp3")
const SOCIAL_CLICK_SFX: AudioStream = preload("res://audio/ss_btn_02.mp3")
const SOCIAL_BACK_SFX: AudioStream = preload("res://ref/sfx/back_btn.mp3")
const SOCIAL_CONFIRM_SFX: AudioStream = preload("res://ref/sfx/go_btn.mp3")
const SOCIAL_REWARD_SFX: AudioStream = preload("res://ref/sfx/popup_on.mp3")

const FRAME_JSON_PATHS := {
	"card": "res://ref/assets/medium/card_parsed.json",
	"common": "res://ref/assets/medium/common_parsed.json",
	"item_icon": "res://ref/assets/medium/item_icon_parsed.json",
	"main": "res://ref/assets/medium/main_parsed.json",
	"myinfo": "res://ref/assets/medium/myinfo_parsed.json",
	"puzzle": "res://ref/assets/medium/puzzle_parsed.json",
}

const ATLAS_PATHS := {
	"card": "res://ref/assets/medium/card.png",
	"common": "res://ref/assets/medium/common.png",
	"item_icon": "res://ref/assets/medium/item_icon.png",
	"main": "res://ref/assets/medium/main.png",
	"myinfo": "res://ref/assets/medium/myinfo.png",
	"puzzle": "res://ref/assets/medium/puzzle.png",
}

const TAB_ORDER := ["online", "friends"]
const TAB_NAMES := {
	"board": "BOARD",
	"friends": "(BOT) ADVENTURES",
	"online": "ONLINE",
	"invite": "INVITE",
	"code": "CODE",
}

const COLOR_BG := Color(0.045, 0.052, 0.072)
const COLOR_PANEL := Color(0.16, 0.105, 0.06, 0.96)
const COLOR_PANEL_ALT := Color(0.085, 0.105, 0.14, 0.97)
const COLOR_STROKE := Color(0.58, 0.42, 0.19, 0.82)
const COLOR_GOLD := Color(0.95, 0.72, 0.28)
const COLOR_TEXT := Color(0.94, 0.91, 0.82)
const COLOR_MUTED := Color(0.67, 0.68, 0.66)
const COLOR_GREEN := Color(0.34, 0.72, 0.44)
const COLOR_RED := Color(0.84, 0.32, 0.27)
const COLOR_BLUE := Color(0.26, 0.47, 0.72)
const COLOR_WARN := Color(0.86, 0.52, 0.22)
const COLOR_DARK := Color(0.045, 0.048, 0.055, 0.96)
const TOUCH_SCROLL_DEADZONE := 14
const ONLINE_STARTER_FRIEND_CODE := "SS-SOGY01"
const ONLINE_STARTER_FRIEND_NAME := "Sogy"
const ONLINE_STARTER_AVATAR_KEY := "sogy"
const ONLINE_SOGY_AVATAR_PATH := "res://ref/assets/online/sogy_profile.png"
const ONLINE_AUTO_REFRESH_VISIBLE_SECONDS := 30.0

const OG_PANEL_FRAMES := {
	"Header": {"set": "common", "frame": "topic_sub.png", "margin": Vector4(28, 26, 28, 20), "content": Vector4(14, 12, 14, 10)},
	"StatusPanel": {"set": "common", "frame": "codebox.png", "margin": Vector4(14, 14, 12, 12), "content": Vector4(12, 8, 12, 8)},
	"FriendsSummary": {"set": "myinfo", "frame": "myinfo_resource_box.png", "margin": Vector4(28, 24, 18, 18), "content": Vector4(12, 8, 12, 8)},
	"Bot AdventuresSummary": {"set": "myinfo", "frame": "myinfo_resource_box.png", "margin": Vector4(28, 24, 18, 18), "content": Vector4(12, 8, 12, 8)},
	"Online FriendsSummary": {"set": "myinfo", "frame": "myinfo_resource_box.png", "margin": Vector4(28, 24, 18, 18), "content": Vector4(12, 8, 12, 8)},
	"DailySocialPanel": {"set": "common", "frame": "box_glass1.png", "margin": Vector4(28, 26, 28, 28), "content": Vector4(10, 10, 10, 10)},
	"FriendHeartDailyPanel": {"set": "common", "frame": "box_glass1.png", "margin": Vector4(28, 26, 28, 28), "content": Vector4(10, 10, 10, 10)},
	"FriendToolsPanel": {"set": "myinfo", "frame": "myinfo_resource_box.png", "margin": Vector4(28, 24, 18, 18), "content": Vector4(8, 6, 8, 6)},
	"FriendRow": {"set": "common", "frame": "box_glass1.png", "margin": Vector4(30, 30, 28, 28), "content": Vector4(10, 10, 10, 10)},
	"OnlineConsentPanel": {"set": "common", "frame": "box_glass1.png", "margin": Vector4(30, 30, 28, 28), "content": Vector4(12, 10, 12, 10)},
	"OnlineNeedsLinkPanel": {"set": "common", "frame": "box_glass1.png", "margin": Vector4(30, 30, 28, 28), "content": Vector4(12, 10, 12, 10)},
	"OnlineSetupPendingPanel": {"set": "common", "frame": "box_glass1.png", "margin": Vector4(30, 30, 28, 28), "content": Vector4(12, 10, 12, 10)},
	"OnlineStarterFriendPanel": {"set": "common", "frame": "list_selectbox.png", "margin": Vector4(12, 12, 8, 8), "content": Vector4(8, 6, 8, 6)},
	"OnlineAutoRefreshPanel": {"set": "common", "frame": "list_selectbox.png", "margin": Vector4(12, 12, 8, 8), "content": Vector4(8, 6, 8, 6)},
	"OnlinePreviewPanel": {"set": "common", "frame": "box_glass1.png", "margin": Vector4(28, 26, 28, 28), "content": Vector4(10, 8, 10, 8)},
	"OnlineConnectionPanel": {"set": "common", "frame": "box_glass1.png", "margin": Vector4(30, 30, 28, 28), "content": Vector4(12, 10, 12, 10)},
	"OnlineCodePanel": {"set": "common", "frame": "box_glass1.png", "margin": Vector4(30, 30, 28, 28), "content": Vector4(12, 10, 12, 10)},
	"OnlineAddFriendPanel": {"set": "common", "frame": "box_glass1.png", "margin": Vector4(30, 30, 28, 28), "content": Vector4(12, 10, 12, 10)},
	"OnlineRequestsPanel": {"set": "common", "frame": "box_glass1.png", "margin": Vector4(30, 30, 28, 28), "content": Vector4(12, 10, 12, 10)},
	"OnlineHeartToolsPanel": {"set": "common", "frame": "box_glass1.png", "margin": Vector4(30, 30, 28, 28), "content": Vector4(12, 10, 12, 10)},
	"OnlineAdvancedPanel": {"set": "common", "frame": "box_glass1.png", "margin": Vector4(30, 30, 28, 28), "content": Vector4(12, 10, 12, 10)},
	"OnlineEmptyPanel": {"set": "common", "frame": "box_glass1.png", "margin": Vector4(30, 30, 28, 28), "content": Vector4(12, 10, 12, 10)},
	"FriendProfileCard": {"set": "common", "frame": "box_glass1.png", "margin": Vector4(36, 36, 36, 36), "content": Vector4(16, 16, 16, 16)},
	"FriendProfileHeader": {"set": "common", "frame": "topic_sub.png", "margin": Vector4(28, 26, 28, 20), "content": Vector4(10, 10, 10, 10)},
	"ProfileDivider": {"set": "common", "frame": "list_selectbox.png", "margin": Vector4(12, 12, 8, 8), "content": Vector4(4, 3, 4, 3)},
	"FilledFriendCodeBox": {"set": "common", "frame": "codebox.png", "margin": Vector4(16, 16, 12, 12), "content": Vector4(6, 4, 6, 4)},
	"StateChip": {"set": "common", "frame": "list_selectbox.png", "margin": Vector4(12, 12, 8, 8), "content": Vector4(4, 3, 4, 3)},
	"Chip": {"set": "common", "frame": "codebox.png", "margin": Vector4(14, 14, 10, 10), "content": Vector4(6, 4, 6, 4)},
	"EmptyPanel": {"set": "common", "frame": "box_glass1.png", "margin": Vector4(28, 26, 28, 28), "content": Vector4(10, 10, 10, 10)},
}

const HERO_FACE_FRAME_BY_CLASS := {
	"warrior": "card_frame_hero_sword_face.png",
	"sword": "card_frame_hero_sword_face.png",
	"swordsman": "card_frame_hero_sword_face.png",
	"fighter": "card_frame_hero_fighter_face.png",
	"destroyer": "card_frame_hero_fighter_face.png",
	"mage": "card_frame_hero_magic_face.png",
	"wizard": "card_frame_hero_magic_face.png",
	"magic": "card_frame_hero_magic_face.png",
	"archer": "card_frame_hero_archer_face.png",
	"thief": "card_frame_hero_thief_face.png",
	"assassin": "card_frame_hero_thief_face.png",
	"rogue": "card_frame_hero_thief_face.png",
	"knight": "card_frame_hero_knight_face.png",
	"monk": "card_frame_hero_knight_face.png",
	"guardian": "card_frame_hero_guardian_face.png",
	"chaser": "card_frame_hero_chaser_face.png",
	"bishop": "card_frame_hero_bishop_face.png",
	"princess": "card_frame_hero_bishop_face.png",
	"hermit": "card_frame_hero_hermit_face.png",
}

var _catalog: Dictionary = {}
var _state: Dictionary = {}
var _atlas_images: Dictionary = {}
var _frame_sets: Dictionary = {}
var _texture_cache: Dictionary = {}
var _blank_texture: Texture2D
var _card_catalog = CardCatalogScript.new()
var _game_state: Node
var _embedded := false
var _using_game_state_snapshot := false
var _active_tab := "online"
var _last_action := "Ready"
var _toast_kind := "info"
var _selected_friend_code := ""
var _online_state: Dictionary = {}
var _online_invite_code := ""
var _online_transfer_code := ""
var _online_delete_confirm_pending := false
var _online_add_starter_friend := true
var _online_auto_refresh_enabled := true
var _online_advanced_expanded := false
var _online_code_panel_open := false
var _online_add_friend_panel_open := false
var _online_text_input_active := false
var _online_deferred_rerender_after_text_input := false
var _online_auto_refresh_timer: Timer
var _sfx_player: AudioStreamPlayer

var _shell: VBoxContainer
var _tab_buttons: Dictionary = {}
var _content_box: VBoxContainer
var _content_scroll: ScrollContainer
var _status_panel: PanelContainer
var _status_label: Label
var _title_label: Label
var _header_code_box: Control
var _profile_popup: Control
var _online_code_input: LineEdit
var _online_transfer_input: LineEdit
var _online_invite_send_button: Button
var _online_invite_hint_label: Label


func _ready() -> void:
	_apply_root_layout()
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_meta("social_friends_root", true)
	set_meta("social_friends_embedded", _embedded)
	_ensure_online_auto_refresh_timer()
	_blank_texture = _make_blank_texture()
	_load_frame_sets()
	_load_catalog()
	_reset_fixture_state()
	refresh_from_game_state()
	_build_shell()
	_ensure_sfx_player()
	_render_active_tab()


func configure(game_state: Node = null, embedded := false) -> void:
	_game_state = game_state
	_embedded = embedded
	set_meta("social_friends_embedded", _embedded)
	_apply_root_layout()
	if _catalog.is_empty():
		return
	refresh_from_game_state()
	if _shell != null:
		_build_shell()
		_ensure_sfx_player()
		_render_active_tab()


func refresh_from_game_state() -> void:
	_connect_online_state_signal()
	if _load_snapshot_from_game_state():
		_using_game_state_snapshot = true
	else:
		_using_game_state_snapshot = false
		if _state.is_empty():
			_reset_fixture_state()
		if _selected_friend_code == "":
			_selected_friend_code = _first_active_friend_code()
	_load_online_snapshot_from_game_state()
	if _content_box != null:
		if _active_tab == "online" and _online_text_entry_has_focus():
			_online_deferred_rerender_after_text_input = true
			return
		_render_active_tab()


func debug_social_friends_snapshot() -> Dictionary:
	return {
		"active_tab": _active_tab,
		"last_action": _last_action,
		"embedded": _embedded,
		"using_game_state_snapshot": _using_game_state_snapshot,
		"friend_count": _count_active_friends(),
		"ready_hearts": _count_like_available(),
		"unread_board": _count_unread_board(),
		"claimable_gifts": _count_claimable_gifts(),
		"daily_reset_stamp": str(_state.get("daily_reset_stamp", "")),
		"debug_day_offset": _safe_int(_state.get("debug_day_offset", 0), 0),
		"code_friend_count": _safe_int(_state.get("player", {}).get("code_friend_count", 0)),
		"selected_friend_code": _selected_friend_code,
		"online_enabled": _online_enabled(),
		"online_configured": _online_configured(),
		"online_needs_link": _online_needs_link(),
		"online_friend_count": _online_array("friends").size(),
		"online_invite_code": _online_invite_code,
		"online_transfer_code": _online_transfer_code,
		"online_add_starter_friend": _online_add_starter_friend,
		"online_code_panel_open": _online_code_panel_open,
		"online_add_friend_panel_open": _online_add_friend_panel_open,
		"online_state": _online_state.duplicate(true),
		"profile_popup_visible": _profile_popup != null and is_instance_valid(_profile_popup) and _profile_popup.visible,
		"state": _state.duplicate(true),
		"catalog_tabs": (_catalog.get("native_hub", {}).get("tabs", []) as Array).size() if _catalog.get("native_hub", {}).get("tabs", []) is Array else 0,
	}


func debug_social_sound_stream_path(action: String) -> String:
	return _sfx_stream_path(_social_action_sfx_stream(action))


func debug_play_social_action_sound(action: String) -> void:
	_play_social_action_sound(action)


func debug_sfx_stream_path() -> String:
	if _sfx_player == null or _sfx_player.stream == null:
		return ""
	return str(_sfx_player.stream.resource_path).replace("\\", "/")


func debug_sfx_volume_db() -> float:
	return _sfx_player.volume_db if _sfx_player != null else -80.0


func is_online_text_entry_active() -> bool:
	return _online_text_entry_has_focus()


func debug_select_tab(tab_id: String) -> void:
	_select_tab(tab_id)


func debug_press_action(action: String) -> void:
	_handle_action(action)


func _load_catalog() -> void:
	var raw_text := FileAccess.get_file_as_string(CATALOG_PATH)
	var parsed: Variant = JSON.parse_string(raw_text)
	if typeof(parsed) == TYPE_DICTIONARY:
		_catalog = parsed as Dictionary
	else:
		_catalog = {"fixture_state": {}}


func _reset_fixture_state() -> void:
	var fixture: Dictionary = _catalog.get("fixture_state", {})
	_state = {
		"player": (fixture.get("player", {}) as Dictionary).duplicate(true) if fixture.get("player", {}) is Dictionary else {},
		"friends": (fixture.get("friends", []) as Array).duplicate(true) if fixture.get("friends", []) is Array else [],
		"board_messages": (fixture.get("board_messages", []) as Array).duplicate(true) if fixture.get("board_messages", []) is Array else [],
		"incoming_requests": (fixture.get("incoming_requests", []) as Array).duplicate(true) if fixture.get("incoming_requests", []) is Array else [],
		"invite_candidates": (fixture.get("invite_candidates", []) as Array).duplicate(true) if fixture.get("invite_candidates", []) is Array else [],
		"code_rewards": (fixture.get("code_rewards", []) as Array).duplicate(true) if fixture.get("code_rewards", []) is Array else [],
		"claimed_gifts": [],
		"daily_reset_stamp": "fixture",
		"seconds_until_daily_reset": -1,
		"reset_hour": 0,
		"debug_day_offset": 0,
		"invite_rotation_stamp": "fixture",
	}
	_selected_friend_code = _first_active_friend_code()


func _apply_root_layout() -> void:
	if _embedded:
		custom_minimum_size = Vector2.ZERO
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		set_anchors_preset(Control.PRESET_TOP_LEFT)
		offset_left = 0.0
		offset_top = 0.0
		offset_right = 0.0
		offset_bottom = 0.0
	else:
		custom_minimum_size = VIEW_SIZE
		set_anchors_preset(Control.PRESET_TOP_LEFT)
		offset_left = 0.0
		offset_top = 0.0
		offset_right = VIEW_SIZE.x
		offset_bottom = VIEW_SIZE.y
		size = VIEW_SIZE


func _build_shell() -> void:
	for child: Node in get_children():
		if child == _sfx_player:
			continue
		child.queue_free()

	if not _embedded:
		var background := ColorRect.new()
		background.name = "Background"
		background.color = COLOR_BG
		background.set_anchors_preset(Control.PRESET_FULL_RECT)
		background.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(background)

		var bg_texture := load("res://ref/assets/main_bg.jpg") as Texture2D
		if bg_texture != null:
			var bg_image := TextureRect.new()
			bg_image.name = "RecoveredMainBackground"
			bg_image.texture = bg_texture
			bg_image.set_anchors_preset(Control.PRESET_FULL_RECT)
			bg_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			bg_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			bg_image.modulate = Color(0.22, 0.22, 0.22, 0.48)
			bg_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(bg_image)

	_shell = VBoxContainer.new()
	_shell.name = "SocialFriendsShell"
	_shell.set_anchors_preset(Control.PRESET_FULL_RECT)
	var margin := 4.0 if _embedded else 18.0
	_shell.offset_left = margin
	_shell.offset_top = 0.0 if _embedded else margin
	_shell.offset_right = -margin
	_shell.offset_bottom = 0.0 if _embedded else -margin
	_shell.add_theme_constant_override("separation", 10)
	_shell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shell)

	_build_header()
	_build_tab_bar()
	_build_status_bar()
	_build_content_area()
	_apply_fonts_recursive(self)


func _build_header() -> void:
	var header := _panel("Header", COLOR_PANEL_ALT)
	header.custom_minimum_size = Vector2(0.0, 88.0)
	header.set_meta("social_friends_header", true)
	_shell.add_child(header)

	var row := HBoxContainer.new()
	row.name = "HeaderRow"
	row.add_theme_constant_override("separation", 12)
	header.add_child(row)

	var icon := TextureRect.new()
	icon.name = "SocialIcon"
	icon.texture = _frame_texture("main", "main_social_icon.png")
	icon.custom_minimum_size = Vector2(58.0, 58.0)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)

	var title_box := VBoxContainer.new()
	title_box.name = "TitleBox"
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 2)
	row.add_child(title_box)

	_title_label = _label("SOCIAL", 26, COLOR_TEXT)
	_title_label.name = "Title"
	title_box.add_child(_title_label)

	var code_box := VBoxContainer.new()
	code_box.name = "FriendCodeBox"
	code_box.custom_minimum_size = Vector2(190.0, 0.0)
	code_box.add_theme_constant_override("separation", 2)
	_header_code_box = code_box
	row.add_child(code_box)

	code_box.add_child(_label("FRIEND CODE", 14, COLOR_MUTED, HORIZONTAL_ALIGNMENT_RIGHT))
	var player: Dictionary = _state.get("player", {})
	var code := _code_box_panel(str(player.get("friend_code", "UNKNOWN")), true)
	code.name = "FriendCode"
	code.set_meta("social_friends_friend_code", true)
	code_box.add_child(code)


func _build_tab_bar() -> void:
	_tab_buttons.clear()
	var tab_bar := HBoxContainer.new()
	tab_bar.name = "TabBar"
	tab_bar.custom_minimum_size = Vector2(0.0, 54.0)
	tab_bar.add_theme_constant_override("separation", 4)
	tab_bar.set_meta("social_friends_tab_bar", true)
	_shell.add_child(tab_bar)
	for tab_id: String in TAB_ORDER:
		var button := _tab_button(tab_id)
		_tab_buttons[tab_id] = button
		tab_bar.add_child(button)


func _build_status_bar() -> void:
	var status_panel := _panel("StatusPanel", COLOR_PANEL)
	status_panel.custom_minimum_size = Vector2(0.0, 42.0)
	status_panel.set_meta("social_friends_toast", true)
	_status_panel = status_panel
	_shell.add_child(status_panel)

	_status_label = _label("", 16, COLOR_MUTED)
	_status_label.name = "StatusLabel"
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.set_meta("social_friends_status", true)
	status_panel.add_child(_status_label)


func _build_content_area() -> void:
	var scroll := ScrollContainer.new()
	scroll.name = "ContentScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	scroll.scroll_deadzone = max(scroll.scroll_deadzone, TOUCH_SCROLL_DEADZONE)
	scroll.set_meta("social_friends_content_scroll", true)
	var scroll_callable := Callable(self, "_on_content_scroll_gui_input").bind(scroll)
	if not scroll.gui_input.is_connected(scroll_callable):
		scroll.gui_input.connect(scroll_callable)
	_shell.add_child(scroll)
	_content_scroll = scroll

	_content_box = VBoxContainer.new()
	_content_box.name = "Content"
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 10)
	scroll.add_child(_content_box)


func _render_active_tab() -> void:
	if _content_box == null:
		return
	if not TAB_ORDER.has(_active_tab):
		_active_tab = "online"
	for child: Node in _content_box.get_children():
		child.queue_free()
	_update_tab_buttons()
	_status_label.text = _last_action
	if _status_panel != null:
		_status_panel.visible = _active_tab != "online"
		_apply_status_panel_style()
	_title_label.text = "SOCIAL / %s" % str(TAB_NAMES.get(_active_tab, _active_tab.to_upper()))
	if _header_code_box != null and is_instance_valid(_header_code_box):
		_header_code_box.visible = _active_tab != "online"
	match _active_tab:
		"friends":
			_render_friends()
		"online":
			_render_online()
		_:
			_render_friends()
	_update_online_auto_refresh_timer()
	call_deferred("_prepare_content_touch_scrolling")


func _prepare_content_touch_scrolling() -> void:
	if _content_scroll == null or not is_instance_valid(_content_scroll):
		return
	_content_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	_content_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content_scroll.scroll_horizontal = 0
	_content_scroll.follow_focus = true
	_content_scroll.scroll_deadzone = max(_content_scroll.scroll_deadzone, TOUCH_SCROLL_DEADZONE)
	_prepare_touch_scroll_forwarding(_content_scroll, _content_scroll)


func _prepare_touch_scroll_forwarding(node: Node, scroll: ScrollContainer) -> void:
	if node == null or scroll == null:
		return
	for child: Node in node.get_children():
		if child is ScrollContainer and child != scroll:
			continue
		var control := child as Control
		if control != null:
			if control is LineEdit or control is TextEdit:
				continue
			var drag_callable := Callable(self, "_on_forwarded_content_scroll_gui_input").bind(scroll)
			if not control.gui_input.is_connected(drag_callable):
				control.gui_input.connect(drag_callable)
		_prepare_touch_scroll_forwarding(child, scroll)


func _on_forwarded_content_scroll_gui_input(event: InputEvent, scroll: ScrollContainer) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouseButton or event is InputEventMouseMotion:
		_on_content_scroll_gui_input(event, scroll)


func _on_content_scroll_gui_input(event: InputEvent, scroll: ScrollContainer) -> void:
	if scroll == null or not is_instance_valid(scroll):
		return
	if _online_text_entry_has_focus() and (event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouseButton or event is InputEventMouseMotion):
		scroll.set_meta("touch_scroll_dragging", false)
		scroll.accept_event()
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.index != 0:
			return
		scroll.set_meta("touch_scroll_dragging", touch.pressed)
		scroll.set_meta("touch_scroll_last_position", touch.position)
		return
	if event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index != 0:
			return
		_apply_touch_scroll_drag(scroll, drag.position, drag.relative)
		scroll.accept_event()
		return
	if event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_LEFT:
			scroll.set_meta("touch_scroll_dragging", mouse_button.pressed)
			scroll.set_meta("touch_scroll_last_position", mouse_button.position)
		return
	if event is InputEventMouseMotion and bool(scroll.get_meta("touch_scroll_dragging", false)):
		var mouse_motion := event as InputEventMouseMotion
		_apply_touch_scroll_drag(scroll, mouse_motion.position, mouse_motion.relative)
		scroll.accept_event()


func _apply_touch_scroll_drag(scroll: ScrollContainer, position: Vector2, relative: Vector2) -> void:
	var delta := relative
	if delta == Vector2.ZERO:
		var last_position_variant: Variant = scroll.get_meta("touch_scroll_last_position", position)
		if last_position_variant is Vector2:
			delta = position - (last_position_variant as Vector2)
	scroll.set_meta("touch_scroll_last_position", position)
	if scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
		scroll.scroll_vertical = maxi(0, scroll.scroll_vertical - roundi(delta.y))
	scroll.scroll_horizontal = 0


func _render_board() -> void:
	_add_summary_row("Board", [
		"Unread %d" % _count_unread_board(),
		"Gift moves %d" % _count_claimable_gifts(),
		"Old gifts stay",
		"Local board"
	])
	_content_box.add_child(_daily_reset_panel())
	_add_section_title("Board messages")
	for message_value: Variant in _state_array("board_messages"):
		if message_value is Dictionary:
			_content_box.add_child(_board_row(message_value as Dictionary))


func _render_friends() -> void:
	var player: Dictionary = _state.get("player", {})
	_add_summary_row("Bot Adventures", [
		"Bots %d/%d" % [_count_active_friends(), _safe_int(player.get("max_friend", 0))],
		"Ready %d" % _count_like_available(),
		"Reset %s" % _daily_reset_text(),
		"FP %d" % _safe_int(player.get("friend_point", 0))
	])

	var daily := _daily_reset_panel()
	daily.name = "FriendHeartDailyPanel"
	_apply_og_panel_frame(daily, "FriendHeartDailyPanel")
	_content_box.add_child(daily)

	var tools_panel := _panel("FriendToolsPanel", COLOR_PANEL_ALT)
	_content_box.add_child(tools_panel)
	var tools := VBoxContainer.new()
	tools.name = "FriendTools"
	tools.add_theme_constant_override("separation", 7)
	tools_panel.add_child(tools)
	var like_all := _button("SEND ALL HEARTS", "friend_like_all", _count_like_available() == 0)
	like_all.custom_minimum_size = Vector2(0.0, 58.0)
	like_all.add_theme_font_size_override("font_size", 19)
	like_all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tools.add_child(like_all)

	_add_section_title("Bot adventure list")
	var rows := _sorted_active_friend_rows()
	if rows.is_empty():
		_content_box.add_child(_empty_panel("No bot adventures yet."))
	for friend_value: Variant in rows:
		_content_box.add_child(_friend_row(_as_dictionary(friend_value)))


func _render_online() -> void:
	if _online_state.is_empty():
		_load_online_snapshot_from_game_state()
	if _online_needs_link():
		_render_online_needs_link()
		return
	if _online_enabled() and not _online_configured():
		_render_online_setup_pending()
		return
	if not _online_enabled():
		_render_online_consent()
		return
	_render_online_enabled()


func _render_online_consent() -> void:
	_add_summary_row("Online Friends", ["Offline Mode", "No account", "No network"])
	var panel := _panel("OnlineConsentPanel", COLOR_PANEL_ALT)
	panel.set_meta("social_friends_online_panel", "consent")
	_content_box.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	box.add_child(_label("Online Friends is optional", 19, COLOR_GOLD))
	box.add_child(_label("Create an online friend code so other players can add you.", 15, COLOR_TEXT))
	box.add_child(_label("Shared: display name, level, helper card, friend relationships, invites, and hearts.", 14, COLOR_MUTED))
	_online_auto_refresh_enabled = true
	box.add_child(_online_auto_refresh_toggle())
	box.add_child(_online_starter_friend_toggle())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var enable := _button("ENABLE ONLINE", "online_enable")
	enable.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(enable)
	var not_now := _button("NOT NOW", "tab:friends")
	not_now.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(not_now)
	_add_section_title("Online preview")
	_content_box.add_child(_online_preview_panel("ONLINE FRIEND CODE", "Created only after you enable Online Friends.", "code_preview"))
	_content_box.add_child(_online_preview_panel("ADD FRIEND", "Friend-code entry stays locked in offline mode.", "add_friend_preview"))
	_content_box.add_child(_online_preview_panel("INVITES", "Incoming and outgoing online invites appear here after opt-in.", "invites_preview"))
	_content_box.add_child(_online_preview_panel("ONLINE FRIENDS", "Server-backed friend rows stay separate from local Bot Adventures.", "friends_preview"))
	_content_box.add_child(_online_preview_panel("HEART GIFTS", "Online hearts and gifts are claimed only from the Online tab.", "hearts_preview"))


func _render_online_needs_link() -> void:
	var code := _online_public_friend_code()
	_add_summary_row("Online Friends", [
		"Needs Link",
		code if code != "" else "No auth",
		"No auth",
	])
	var panel := _panel("OnlineNeedsLinkPanel", COLOR_PANEL_ALT)
	panel.set_meta("social_friends_online_panel", "needs_link")
	_content_box.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	box.add_child(_label("Link Online Friends", 19, COLOR_GOLD))
	box.add_child(_label("This save knows an online friend code, but this device does not have the account token.", 14, COLOR_TEXT))
	if code != "":
		box.add_child(_label("Known code: %s" % code, 14, COLOR_MUTED))
	var input_row := HBoxContainer.new()
	input_row.add_theme_constant_override("separation", 8)
	box.add_child(input_row)
	_online_transfer_input = LineEdit.new()
	_online_transfer_input.name = "OnlineTransferCodeInput"
	_online_transfer_input.text = _online_transfer_code
	_online_transfer_input.placeholder_text = "TR-ABCD-1234"
	_online_transfer_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_online_transfer_input.custom_minimum_size = Vector2(0.0, 44.0)
	_online_transfer_input.max_length = 16
	_online_transfer_input.set_meta("social_friends_online_transfer_code_input", true)
	_online_transfer_input.text_changed.connect(_on_online_transfer_input_changed)
	_connect_online_text_input(_online_transfer_input, "transfer")
	input_row.add_child(_online_transfer_input)
	var link := _button("LINK ACCOUNT", "online_transfer_claim", _online_transfer_input.text.strip_edges() == "" or _online_loading())
	link.size_flags_horizontal = Control.SIZE_SHRINK_END
	input_row.add_child(link)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var create_new := _button("CREATE NEW ONLINE PROFILE", "online_create_new_profile", _online_loading())
	create_new.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(create_new)
	var disable := _button("DISABLE ONLINE", "online_disable", _online_loading())
	disable.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(disable)
	box.add_child(_label("A transfer code is created from the old linked device. Creating a new profile abandons the known online code on this device.", 13, COLOR_MUTED))


func _render_online_setup_pending() -> void:
	var is_loading := _online_loading()
	var failed := str(_online_state.get("last_status", "")).strip_edges().to_lower() == "error"
	_add_summary_row("Online Friends", [
		"Creating" if is_loading else ("Setup failed" if failed else "Not linked"),
		"No account",
		"No code",
	])
	var panel := _panel("OnlineSetupPendingPanel", COLOR_PANEL_ALT)
	panel.set_meta("social_friends_online_panel", "setup_pending" if is_loading else "setup_failed")
	_content_box.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	box.add_child(_label("Creating Online Profile" if is_loading else "Online Setup Failed", 19, COLOR_BLUE if is_loading else COLOR_WARN))
	var detail := str(_online_state.get("status_message", "")).strip_edges()
	if detail == "":
		detail = "Creating your online friend code..." if is_loading else "Online profile creation did not finish."
	box.add_child(_label(detail, 14, COLOR_TEXT))
	box.add_child(_online_auto_refresh_toggle())
	box.add_child(_online_starter_friend_toggle())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var retry := _button("CREATING..." if is_loading else "TRY AGAIN", "online_enable", is_loading)
	retry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(retry)
	var not_now := _button("NOT NOW", "online_disable", is_loading)
	not_now.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(not_now)
	_add_section_title("Online preview")
	_content_box.add_child(_online_preview_panel("ONLINE FRIEND CODE", "Created only after Online Friends successfully registers.", "code_preview"))
	_content_box.add_child(_online_preview_panel("ADD FRIEND", "Friend-code entry stays locked until your online profile exists.", "add_friend_preview"))
	_content_box.add_child(_online_preview_panel("INVITES", "Incoming and outgoing online invites appear after setup finishes.", "invites_preview"))


func _online_starter_friend_toggle() -> Control:
	var panel := _panel("OnlineStarterFriendPanel", Color(0.10, 0.105, 0.09, 0.96))
	panel.set_meta("social_friends_online_panel", "starter_friend")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	row.add_child(_avatar_rect(_online_starter_friend_row(), Vector2(54.0, 54.0), "myinfo", "icon_small_friend.png"))
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 3)
	row.add_child(copy)
	var toggle := CheckBox.new()
	toggle.name = "OnlineStarterFriendToggle"
	toggle.text = "Let Sogy send a friend request"
	toggle.button_pressed = _online_add_starter_friend
	toggle.custom_minimum_size = Vector2(0.0, 36.0)
	toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toggle.mouse_filter = Control.MOUSE_FILTER_STOP
	toggle.add_theme_color_override("font_color", COLOR_TEXT)
	toggle.add_theme_color_override("font_pressed_color", COLOR_TEXT)
	toggle.add_theme_color_override("font_hover_color", COLOR_GOLD)
	toggle.add_theme_color_override("font_disabled_color", COLOR_MUTED)
	toggle.set_meta("social_friends_online_starter_friend_toggle", true)
	toggle.set_meta("social_friends_online_starter_friend_code", ONLINE_STARTER_FRIEND_CODE)
	toggle.toggled.connect(_on_online_starter_friend_toggled)
	copy.add_child(toggle)
	copy.add_child(_label("Sogy may send an online request shortly after account creation.", 13, COLOR_MUTED))
	return panel


func _online_auto_refresh_toggle() -> Control:
	var panel := _panel("OnlineAutoRefreshPanel", Color(0.065, 0.078, 0.10, 0.94))
	panel.set_meta("social_friends_online_panel", "auto_refresh")
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	var toggle := CheckBox.new()
	toggle.name = "OnlineAutoRefreshToggle"
	toggle.text = "Auto refresh when Online opens"
	toggle.button_pressed = _online_auto_refresh_enabled
	toggle.custom_minimum_size = Vector2(0.0, 36.0)
	toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toggle.mouse_filter = Control.MOUSE_FILTER_STOP
	toggle.add_theme_color_override("font_color", COLOR_TEXT)
	toggle.add_theme_color_override("font_pressed_color", COLOR_TEXT)
	toggle.add_theme_color_override("font_hover_color", COLOR_GOLD)
	toggle.add_theme_color_override("font_disabled_color", COLOR_MUTED)
	toggle.set_meta("social_friends_online_auto_refresh_toggle", true)
	toggle.toggled.connect(_on_online_auto_refresh_toggled)
	box.add_child(toggle)
	box.add_child(_label("Only checks server status, requests, friends, and hearts. It never sends or claims anything.", 13, COLOR_MUTED))
	return panel


func _online_starter_friend_row() -> Dictionary:
	return {
		"frCode": ONLINE_STARTER_FRIEND_CODE,
		"friend_code": ONLINE_STARTER_FRIEND_CODE,
		"nick": ONLINE_STARTER_FRIEND_NAME,
		"name": ONLINE_STARTER_FRIEND_NAME,
		"level": 1,
		"avatar_key": ONLINE_STARTER_AVATAR_KEY,
		"profileAvatarKey": ONLINE_STARTER_AVATAR_KEY,
		"portrait": ONLINE_SOGY_AVATAR_PATH,
		"leaderCard": 0,
		"slot": [],
		"battleForce": 900,
		"helper_name": ONLINE_STARTER_FRIEND_NAME,
		"loginTime": "recently",
	}


func _on_online_starter_friend_toggled(pressed: bool) -> void:
	_online_add_starter_friend = pressed


func _on_online_auto_refresh_toggled(pressed: bool) -> void:
	_online_auto_refresh_enabled = pressed
	if _online_enabled() and _online_configured():
		_dispatch_online_game_state_action("auto_refresh", "1" if pressed else "0")


func _online_preview_panel(title: String, detail: String, panel_kind: String) -> Control:
	var panel := _panel("OnlinePreview%s" % panel_kind.capitalize().replace(" ", ""), Color(0.065, 0.072, 0.085, 0.92), "OnlinePreviewPanel")
	panel.set_meta("social_friends_online_panel", panel_kind)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	panel.add_child(box)
	box.add_child(_label(title, 15, COLOR_MUTED))
	box.add_child(_label(detail, 13, Color(0.66, 0.70, 0.75, 0.92)))
	return panel


func _render_online_enabled() -> void:
	_content_box.add_child(_online_connection_panel())
	_content_box.add_child(_online_code_panel())
	_content_box.add_child(_online_add_friend_panel())
	_content_box.add_child(_online_requests_panel())
	if _online_hearts_should_show():
		_content_box.add_child(_online_heart_tools_panel())
	var friends := _sorted_online_friends()
	if not friends.is_empty():
		_add_section_title("Online friends")
	for friend_value: Variant in friends:
		_content_box.add_child(_online_friend_row(_as_dictionary(friend_value)))
	if friends.is_empty():
		_content_box.add_child(_online_empty_friends_panel())
	_content_box.add_child(_online_advanced_panel())


func _online_connection_panel() -> Control:
	var panel := _panel("OnlineConnectionPanel", Color(0.055, 0.065, 0.078, 0.94))
	panel.set_meta("social_friends_online_panel", "connection")
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	box.add_child(top)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 2)
	top.add_child(copy)
	copy.add_child(_label(_online_status_title(), 17, _online_status_color()))
	copy.add_child(_label("Last sync %s" % _online_last_sync_text(), 13, COLOR_MUTED))
	var refresh_label := "RETRY" if str(_online_state.get("last_status", "")).strip_edges().to_lower() == "error" else "REFRESH"
	var refresh := _button(refresh_label, "online_retry" if refresh_label == "RETRY" else "online_refresh", _online_loading())
	refresh.custom_minimum_size = Vector2(92.0, 40.0)
	top.add_child(refresh)
	var counts := HBoxContainer.new()
	counts.add_theme_constant_override("separation", 6)
	box.add_child(counts)
	for text in _online_status_count_labels():
		counts.add_child(_chip(text))
	box.add_child(_online_auto_refresh_toggle())
	if str(_online_state.get("last_status", "")).strip_edges().to_lower() == "error":
		var detail := str(_online_state.get("status_message", "Sync failed. Cached data is still shown.")).strip_edges()
		if detail == "":
			detail = "Sync failed. Cached data is still shown."
		box.add_child(_label(detail, 13, COLOR_WARN))
	return panel


func _online_status_count_labels() -> Array[String]:
	var player := _as_dictionary(_online_state.get("player", {}))
	return [
		"Friends %d/%d" % [_online_array("friends").size(), _safe_int(_online_state.get("max_friend", player.get("max_friend", 50)), 50)],
		"Requests %d" % _online_array("incoming_requests").size(),
		"Sent %d" % _online_array("outgoing_invites").size(),
		"Hearts %d" % _safe_int(_online_state.get("heart_available_count", 0), 0),
	]


func _online_status_title() -> String:
	if _online_loading():
		return "Syncing"
	if _online_needs_link():
		return "Needs link"
	var status := str(_online_state.get("last_status", "")).strip_edges().to_lower()
	if status == "error":
		return "Sync failed"
	if status == "disabled":
		return "Disabled"
	if _online_enabled() and _online_configured():
		return "Online"
	return "Offline"


func _online_status_color() -> Color:
	var title := _online_status_title().to_lower()
	if title.contains("failed") or title == "needs link":
		return COLOR_WARN
	if title == "online":
		return COLOR_GREEN
	if title == "syncing":
		return COLOR_BLUE
	return COLOR_MUTED


func _online_collapsible_header(title: String, action: String, expanded: bool, summary: String) -> Control:
	var row := HBoxContainer.new()
	row.name = "%sHeader" % title.replace(" ", "")
	row.add_theme_constant_override("separation", 8)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 2)
	row.add_child(copy)
	copy.add_child(_label(title, 17, COLOR_GOLD))
	if summary.strip_edges() != "":
		copy.add_child(_label(summary, 12, COLOR_MUTED))
	var toggle := _button("CLOSE" if expanded else "OPEN", action)
	toggle.custom_minimum_size = Vector2(88.0, 36.0)
	toggle.size_flags_horizontal = Control.SIZE_SHRINK_END
	toggle.set_meta("social_friends_collapsible_toggle", action)
	toggle.set_meta("social_friends_collapsible_open", expanded)
	row.add_child(toggle)
	return row


func _online_code_panel() -> Control:
	var panel := _panel("OnlineCodePanel", COLOR_PANEL_ALT)
	panel.set_meta("social_friends_online_panel", "code")
	panel.set_meta("social_friends_online_collapsible", "code")
	panel.set_meta("social_friends_online_collapsed", not _online_code_panel_open)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var player := _as_dictionary(_online_state.get("player", {}))
	var code := str(_online_state.get("online_friend_code", player.get("friend_code", "UNKNOWN"))).strip_edges()
	var display_code := code if code != "" else "UNKNOWN"
	panel.set_meta("social_friends_online_friend_code", display_code)
	box.add_child(_online_collapsible_header(
		"ONLINE FRIEND CODE",
		"online_code_toggle",
		_online_code_panel_open,
		"Tap OPEN to show and copy your share code." if not _online_code_panel_open else "Share this code to receive online invites."
	))
	if not _online_code_panel_open:
		return panel
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var code_box := _code_box_panel(display_code, false)
	code_box.set_meta("social_friends_online_friend_code", true)
	code_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(code_box)
	row.add_child(_button("COPY", "online_copy_code", code == "" or code == "UNKNOWN"))
	return panel


func _online_add_friend_panel() -> Control:
	var panel := _panel("OnlineAddFriendPanel", COLOR_PANEL_ALT)
	panel.set_meta("social_friends_online_panel", "add_friend")
	panel.set_meta("social_friends_online_collapsible", "add_friend")
	panel.set_meta("social_friends_online_collapsed", not _online_add_friend_panel_open)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	box.add_child(_online_collapsible_header(
		"ADD ONLINE FRIEND",
		"online_add_friend_toggle",
		_online_add_friend_panel_open,
		"Tap OPEN to send an invite." if not _online_add_friend_panel_open else _online_input_hint_text()
	))
	if not _online_add_friend_panel_open:
		_online_code_input = null
		_online_invite_send_button = null
		_online_invite_hint_label = null
		return panel
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	_online_code_input = LineEdit.new()
	_online_code_input.name = "OnlineFriendCodeInput"
	_online_code_input.text = _online_invite_code
	_online_code_input.placeholder_text = "SS-ABC123"
	_online_code_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_online_code_input.custom_minimum_size = Vector2(0.0, 44.0)
	_online_code_input.max_length = 16
	_online_code_input.set_meta("social_friends_online_friend_code_input", true)
	_online_code_input.text_changed.connect(_on_online_code_input_changed)
	_connect_online_text_input(_online_code_input, "invite")
	row.add_child(_online_code_input)
	var send := _button("SEND INVITE", "online_invite_send", _online_invite_code.strip_edges() == "" or _online_loading())
	send.size_flags_horizontal = Control.SIZE_SHRINK_END
	_online_invite_send_button = send
	row.add_child(send)
	_online_invite_hint_label = _label(_online_input_hint_text(), 13, COLOR_MUTED)
	box.add_child(_online_invite_hint_label)
	return panel


func _online_requests_panel() -> Control:
	var incoming := _online_array("incoming_requests")
	var outgoing := _online_array("outgoing_invites")
	var panel := _panel("OnlineRequestsPanel", Color(0.075, 0.085, 0.10, 0.94))
	panel.set_meta("social_friends_online_panel", "requests")
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var title := "Requests %d | Sent %d" % [incoming.size(), outgoing.size()]
	box.add_child(_label(title, 16, COLOR_GOLD if incoming.size() + outgoing.size() > 0 else COLOR_MUTED))
	if incoming.is_empty() and outgoing.is_empty():
		box.add_child(_label("No pending online requests.", 13, COLOR_MUTED))
		return panel
	for request_value: Variant in incoming:
		box.add_child(_online_request_row(_as_dictionary(request_value), true))
	for request_value: Variant in outgoing:
		box.add_child(_online_request_row(_as_dictionary(request_value), false))
	return panel


func _online_heart_tools_panel() -> Control:
	var panel := _panel("OnlineHeartToolsPanel", Color(0.10, 0.075, 0.04, 0.94))
	panel.set_meta("social_friends_online_panel", "hearts")
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	box.add_child(_label("Online Hearts", 17, COLOR_GOLD))
	var hearts_v2 := _as_dictionary(_online_state.get("hearts_v2", {}))
	var ready_count := _safe_int(hearts_v2.get("ready_count", _online_state.get("heart_available_count", 0)), 0)
	var sent_count := _safe_int(hearts_v2.get("sent_today_count", 0), 0)
	var gift_count := _safe_int(hearts_v2.get("gift_count", _online_state.get("claimable_gift_count", 0)), 0)
	var cooldown_seconds := _safe_int(hearts_v2.get("send_all_cooldown_seconds", 0), 0)
	var current_streak := _safe_int(hearts_v2.get("current_claim_streak", 0), 0)
	var best_streak := _safe_int(hearts_v2.get("best_claim_streak", 0), 0)
	box.add_child(_label("Ready %d | Sent today %d | Gifts %d" % [ready_count, sent_count, gift_count], 14, COLOR_MUTED))
	box.add_child(_label("Reset %s | Claim streak %d | Best %d" % [_online_duration_text(cooldown_seconds), current_streak, best_streak], 13, Color(0.83, 0.78, 0.68, 1.0)))
	var event_config := _as_dictionary(hearts_v2.get("event_config", {}))
	if bool(event_config.get("active", false)):
		var event_label := str(event_config.get("label", "Heart event")).strip_edges()
		box.add_child(_label(event_label if event_label != "" else "Heart event active", 13, COLOR_GREEN))
	var claim_history := _safe_array(hearts_v2.get("claim_history", []))
	if not claim_history.is_empty():
		var recent := _as_dictionary(claim_history[0])
		box.add_child(_label("Last claim +%d FP | Streak %d | %s" % [
			_safe_int(recent.get("friend_points_granted", recent.get("friendPointsGranted", 0)), 0),
			_safe_int(recent.get("streak_day", recent.get("streakDay", 0)), 0),
			str(recent.get("date", "recent")),
		], 12, COLOR_MUTED))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var like_all := _button("SEND ALL HEARTS", "online_like_all", _online_loading() or ready_count <= 0 or not bool(hearts_v2.get("send_all_ready", ready_count > 0)))
	like_all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(like_all)
	var claim := _button("CLAIM GIFTS", "online_claim_gifts", _online_loading() or gift_count <= 0)
	claim.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(claim)
	return panel


func _online_hearts_should_show() -> bool:
	var hearts_v2 := _as_dictionary(_online_state.get("hearts_v2", {}))
	return _online_array("friends").size() > 0 or _safe_int(_online_state.get("claimable_gift_count", hearts_v2.get("gift_count", 0)), 0) > 0 or _safe_int(_online_state.get("heart_available_count", hearts_v2.get("ready_count", 0)), 0) > 0


func _online_empty_friends_panel() -> Control:
	var panel := _panel("OnlineEmptyFriendsPanel", Color(0.065, 0.072, 0.085, 0.94), "OnlineEmptyPanel")
	panel.set_meta("social_friends_online_panel", "empty_friends")
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	box.add_child(_label("No online friends yet", 17, COLOR_GOLD))
	var status := str(_online_state.get("last_status", "")).strip_edges().to_lower()
	var detail := "Open Add Online Friend to send a code invite."
	if status == "error":
		detail = "Cached inbox is still safe. Retry sync, then send an invite."
	elif bool(_online_state.get("starter_friend_available", false)):
		detail = "Invite by code or add Sogy as the first online helper."
	box.add_child(_label(detail, 13, COLOR_MUTED))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var add_code := _button("ADD CODE", "online_add_friend_toggle", _online_loading())
	add_code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(add_code)
	var second_action := "online_retry" if status == "error" else ("online_add_starter_friend" if bool(_online_state.get("starter_friend_available", false)) else "online_refresh")
	var second_label := "RETRY" if status == "error" else ("ADD SOGY" if bool(_online_state.get("starter_friend_available", false)) else "REFRESH")
	var second := _button(second_label, second_action, _online_loading())
	second.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(second)
	return panel


func _sorted_online_friends() -> Array:
	var rows := _online_array("friends").duplicate(true)
	rows.sort_custom(Callable(self, "_sort_online_friend_rows"))
	return rows


func _sort_online_friend_rows(a: Variant, b: Variant) -> bool:
	var left := _as_dictionary(a)
	var right := _as_dictionary(b)
	var left_ready := not bool(left.get("didUseLike", false))
	var right_ready := not bool(right.get("didUseLike", false))
	if left_ready != right_ready:
		return left_ready
	var left_force := _safe_int(left.get("battleForce", left.get("force", 0)), 0)
	var right_force := _safe_int(right.get("battleForce", right.get("force", 0)), 0)
	if left_force != right_force:
		return left_force > right_force
	return str(left.get("nick", left.get("name", ""))).to_lower() < str(right.get("nick", right.get("name", ""))).to_lower()


func _online_friend_row(friend: Dictionary) -> Control:
	var panel := _panel("OnlineFriendRow%s" % str(friend.get("frCode", "")), COLOR_PANEL, "FriendRow")
	panel.set_meta("social_friends_row", "online_friend")
	panel.set_meta("social_friends_online_friend_code", str(friend.get("frCode", "")))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	row.add_child(_avatar_rect(friend, Vector2(82.0, 82.0), "common", "icon_heart.png"))
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 3)
	copy.set_meta("social_friends_row_text", true)
	row.add_child(copy)
	copy.add_child(_label("%s  Lv.%d" % [str(friend.get("nick", "Online Friend")), _safe_int(friend.get("level", 1), 1)], 17, COLOR_TEXT))
	copy.add_child(_label("%s | Helper %s" % [str(friend.get("frCode", "")), str(friend.get("helper_name", "Helper"))], 14, COLOR_GOLD))
	copy.add_child(_label("Force %d | %s" % [_safe_int(friend.get("battleForce", friend.get("force", 0)), 0), str(friend.get("loginTime", "cached"))], 14, COLOR_MUTED))
	var actions := VBoxContainer.new()
	actions.custom_minimum_size = Vector2(126.0, 0.0)
	actions.add_theme_constant_override("separation", 6)
	row.add_child(actions)
	var sent := bool(friend.get("didUseLike", false))
	actions.add_child(_state_chip("SENT" if sent else "READY", COLOR_BLUE if sent else COLOR_GREEN))
	actions.add_child(_button("SENT" if sent else "HEART", "online_like:%s" % str(friend.get("frCode", "")), sent or _online_loading()))
	actions.add_child(_button("INFO", "online_info:%s" % str(friend.get("frCode", ""))))
	return panel


func _online_request_row(request: Dictionary, incoming: bool) -> Control:
	var panel := _panel("OnlineRequest%s" % str(request.get("frCode", "")), COLOR_PANEL, "FriendRow")
	panel.set_meta("social_friends_row", "online_incoming" if incoming else "online_outgoing")
	panel.set_meta("social_friends_online_friend_code", str(request.get("frCode", "")))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	row.add_child(_avatar_rect(request, Vector2(52.0, 52.0), "myinfo", "icon_small_friend.png"))
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 2)
	row.add_child(copy)
	copy.add_child(_label("%s  Lv.%d" % [str(request.get("nick", "Online Friend")), _safe_int(request.get("level", 1), 1)], 16, COLOR_TEXT))
	copy.add_child(_label("%s | %s" % [str(request.get("frCode", "")), str(request.get("date", "recent"))], 13, COLOR_MUTED))
	var actions := VBoxContainer.new()
	actions.custom_minimum_size = Vector2(126.0, 0.0)
	actions.add_theme_constant_override("separation", 6)
	row.add_child(actions)
	if incoming:
		actions.add_child(_button("ACCEPT", "online_accept:%s" % str(request.get("frCode", "")), _online_loading()))
		actions.add_child(_button("DENY", "online_deny:%s" % str(request.get("frCode", "")), _online_loading()))
	else:
		actions.add_child(_state_chip("PENDING", COLOR_BLUE))
	return panel


func _online_advanced_panel() -> Control:
	var panel := _panel("OnlineAdvancedPanel", Color(0.07, 0.055, 0.055, 0.92))
	panel.set_meta("social_friends_online_panel", "advanced")
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var toggle := _button("HIDE ADVANCED" if _online_advanced_expanded else "ADVANCED", "online_advanced_toggle")
	toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(toggle)
	if not _online_advanced_expanded:
		box.add_child(_label("Transfer, profile sync, Sogy, disable, and delete live here.", 13, COLOR_MUTED))
		return panel
	box.add_child(_label("Manage Online Friends", 16, COLOR_GOLD))
	box.add_child(_label("Disable stops future requests on this device. Delete removes the server profile after confirming your online code.", 13, COLOR_MUTED))
	var transfer_code := str(_online_state.get("transfer_code", "")).strip_edges()
	var transfer_expires := _safe_int(_online_state.get("transfer_expires_at_unix", 0), 0)
	if transfer_code != "":
		var expires_text := "expires soon"
		var remaining := transfer_expires - int(Time.get_unix_time_from_system())
		if remaining > 0:
			expires_text = "%dm left" % maxi(int(ceil(float(remaining) / 60.0)), 1)
		box.add_child(_label("Transfer code: %s (%s)" % [transfer_code, expires_text], 14, COLOR_TEXT))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var transfer := _button("CREATE TRANSFER CODE", "online_transfer_create", _online_loading())
	transfer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(transfer)
	var sync := _button("SYNC PROFILE", "online_sync_profile", _online_loading())
	sync.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sync)
	if bool(_online_state.get("starter_friend_available", false)):
		var starter := _button("ADD SOGY NOW", "online_add_starter_friend", _online_loading())
		starter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(starter)
	var delete_action := "online_delete_profile_confirm" if _online_delete_confirm_pending else "online_delete_profile"
	var delete_label := "CONFIRM DELETE" if _online_delete_confirm_pending else "DELETE ONLINE PROFILE"
	var delete_button := _button(delete_label, delete_action, _online_loading())
	delete_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(delete_button)
	var disable := _button("DISABLE ONLINE", "online_disable", _online_loading())
	disable.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(disable)
	return panel


func _render_invite() -> void:
	_add_summary_row("Invite", [
		"Incoming %d" % _state_array("incoming_requests").size(),
		"Candidates %d" % _state_array("invite_candidates").size(),
		"Rotates %s" % _daily_reset_text(),
		"NPC pool"
	])
	_add_section_title("Incoming requests")
	if _state_array("incoming_requests").is_empty():
		_content_box.add_child(_empty_panel("No incoming requests."))
	for request_value: Variant in _state_array("incoming_requests"):
		if request_value is Dictionary:
			_content_box.add_child(_request_row(request_value as Dictionary, true))

	_add_section_title("Invite candidates")
	for candidate_value: Variant in _state_array("invite_candidates"):
		if candidate_value is Dictionary:
			_content_box.add_child(_request_row(candidate_value as Dictionary, false))


func _render_code() -> void:
	var player: Dictionary = _state.get("player", {})
	_add_summary_row("Code", [
		"codeFriendCount %d" % _safe_int(player.get("code_friend_count", 0)),
		"Ready rewards %d" % _count_claimable_code_rewards(),
		"Local claims"
	])

	var share_panel := _panel("CodeSharePanel", COLOR_PANEL_ALT)
	share_panel.set_meta("social_friends_code_panel", true)
	_content_box.add_child(share_panel)
	var share := VBoxContainer.new()
	share.add_theme_constant_override("separation", 8)
	share_panel.add_child(share)

	share.add_child(_label("CODE SHARE", 19, COLOR_GOLD))
	var code_row := HBoxContainer.new()
	code_row.add_theme_constant_override("separation", 10)
	share.add_child(code_row)
	var codebox := _code_box_panel(str(player.get("friend_code", "UNKNOWN")), false)
	codebox.name = "CodeBoxArt"
	codebox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_row.add_child(codebox)
	code_row.add_child(_button("COPY", "code_copy"))

	var input_row := HBoxContainer.new()
	input_row.add_theme_constant_override("separation", 10)
	share.add_child(input_row)
	var input_label := _label("Enter friend code", 16, COLOR_MUTED)
	input_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input_row.add_child(input_label)
	input_row.add_child(_button("INPUT", "code_input"))

	_add_section_title("Code friend rewards")
	for reward_value: Variant in _state_array("code_rewards"):
		if reward_value is Dictionary:
			_content_box.add_child(_code_reward_row(reward_value as Dictionary))


func _render_empty(text: String) -> void:
	_content_box.add_child(_empty_panel(text))


func _board_row(message: Dictionary) -> Control:
	var read := bool(message.get("read", false))
	var panel := _panel("BoardMessage%s" % str(message.get("msgId", "")), Color(0.095, 0.10, 0.105, 0.92) if read else COLOR_PANEL)
	panel.custom_minimum_size = Vector2(0.0, 92.0)
	panel.set_meta("social_friends_row", "board")
	panel.set_meta("social_friends_msg_id", _safe_int(message.get("msgId", 0)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)

	var identity := _identity_for_friend_code(str(message.get("frCode", "")))
	row.add_child(_avatar_rect(identity if not identity.is_empty() else message, Vector2(52.0, 52.0), "common", "icon_heart.png"))

	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 2)
	row.add_child(copy)
	var read_prefix := "NEW  " if not read else "OLD  "
	copy.add_child(_label("%s%s" % [read_prefix, str(message.get("title", "Board"))], 18, COLOR_TEXT))
	copy.add_child(_label(str(message.get("msg", "")), 15, COLOR_MUTED))
	copy.add_child(_label("%s | %s | %s" % [_board_type_label(str(message.get("type", ""))), str(message.get("nick", "")), str(message.get("date", ""))], 13, COLOR_MUTED))

	var action_box := VBoxContainer.new()
	action_box.custom_minimum_size = Vector2(112.0, 0.0)
	action_box.add_theme_constant_override("separation", 6)
	row.add_child(action_box)
	if bool(message.get("gift_claimable", false)):
		action_box.add_child(_state_chip("GIFT READY" if not read else "MOVED", COLOR_GREEN if not read else COLOR_BLUE))
		action_box.add_child(_button("MOVE" if not read else "MOVED", "board_gift:%s" % str(message.get("msgId", "")), read))
	else:
		action_box.add_child(_state_chip("UNREAD" if not read else "READ", COLOR_GOLD if not read else COLOR_BLUE))
		action_box.add_child(_button("READ", "board_read:%s" % str(message.get("msgId", "")), read))
	return panel


func _friend_row(friend: Dictionary) -> Control:
	var panel := _panel("Friend%s" % str(friend.get("frCode", "")), COLOR_PANEL, "FriendRow")
	panel.custom_minimum_size = Vector2(0.0, 104.0)
	panel.set_meta("social_friends_row", "friend")
	panel.set_meta("social_friends_friend_code", str(friend.get("frCode", "")))
	panel.set_meta("social_friends_ready_heart", not bool(friend.get("didUseLike", false)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)

	var avatar := _avatar_rect(friend, Vector2(82.0, 82.0), "common", "icon_heart.png")
	avatar.modulate = Color(1.0, 1.0, 1.0, 0.58) if bool(friend.get("didUseLike", false)) else Color.WHITE
	row.add_child(avatar)

	var copy := VBoxContainer.new()
	copy.name = "FriendCopy"
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 2)
	copy.set_meta("social_friends_row_text", true)
	row.add_child(copy)
	var title := "%s  Lv.%d" % [str(friend.get("nick", "Friend")), _safe_int(friend.get("level", 0))]
	copy.add_child(_label(title, 17, COLOR_TEXT))
	var leader_label := _friend_leader_card_name(friend)
	copy.add_child(_label("%s | %s" % [str(friend.get("frCode", "")), leader_label], 14, COLOR_GOLD))
	var guild := str(friend.get("guildName", ""))
	var help := "Quest helper used" if bool(friend.get("didHelpQuest", false)) else "Quest helper ready"
	copy.add_child(_label("Force %d | %s | %s" % [
		_safe_int(friend.get("battleForce", 0)),
		help,
		str(friend.get("loginTime", ""))
	], 14, COLOR_MUTED))
	if guild != "":
		copy.tooltip_text = guild

	var actions := VBoxContainer.new()
	actions.name = "FriendActions"
	actions.custom_minimum_size = Vector2(126.0, 0.0)
	actions.add_theme_constant_override("separation", 5)
	actions.set_meta("social_friends_row_actions", true)
	row.add_child(actions)
	actions.add_child(_state_chip("SENT" if bool(friend.get("didUseLike", false)) else "READY", COLOR_BLUE if bool(friend.get("didUseLike", false)) else COLOR_GREEN))
	actions.add_child(_button("SENT" if bool(friend.get("didUseLike", false)) else "HEART", "friend_like:%s" % str(friend.get("frCode", "")), bool(friend.get("didUseLike", false))))
	actions.add_child(_button("INFO", "friend_info:%s" % str(friend.get("frCode", ""))))
	return panel


func _friend_detail_panel(friend: Dictionary) -> Control:
	var panel := _panel("FriendDetail", Color(0.12, 0.16, 0.19, 0.96))
	panel.set_meta("social_friends_detail", true)
	var row_host := HBoxContainer.new()
	row_host.add_theme_constant_override("separation", 12)
	panel.add_child(row_host)
	row_host.add_child(_avatar_rect(friend, Vector2(68.0, 68.0), "myinfo", "icon_small_friend.png"))
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	row_host.add_child(box)
	box.add_child(_label("BOT HELPER PROFILE", 18, COLOR_GOLD))
	box.add_child(_label("%s | %s | Login %s" % [str(friend.get("nick", "")), str(friend.get("frCode", "")), str(friend.get("loginTime", ""))], 16, COLOR_TEXT))
	box.add_child(_label("Slots: %s" % _array_to_csv(friend.get("slot", [])), 15, COLOR_MUTED))
	box.add_child(_label("Guild: %s" % (str(friend.get("guildName", "")) if str(friend.get("guildName", "")) != "" else "none"), 15, COLOR_MUTED))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	row.add_child(_button("SEND HEART", "friend_like:%s" % str(friend.get("frCode", "")), bool(friend.get("didUseLike", false))))
	row.add_child(_button("REMOVE", "friend_remove:%s" % str(friend.get("frCode", ""))))
	return panel


func _request_row(request: Dictionary, incoming: bool) -> Control:
	var code := str(request.get("frCode", ""))
	var panel := _panel(("Incoming" if incoming else "Candidate") + code, COLOR_PANEL)
	panel.custom_minimum_size = Vector2(0.0, 82.0)
	panel.set_meta("social_friends_row", "incoming" if incoming else "candidate")
	panel.set_meta("social_friends_friend_code", code)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)

	row.add_child(_avatar_rect(request, Vector2(52.0, 52.0), "myinfo", "icon_small_friend.png"))

	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 2)
	row.add_child(copy)
	copy.add_child(_label("%s  Lv.%d" % [str(request.get("nick", "Friend")), _safe_int(request.get("level", 0))], 18, COLOR_TEXT))
	var source := "Code friend request" if bool(request.get("codeFriend", false)) else "Friend request"
	copy.add_child(_label("%s | %s | %s" % [code, source, str(request.get("status", ""))], 14, COLOR_MUTED))

	var actions := VBoxContainer.new()
	actions.custom_minimum_size = Vector2(190.0, 0.0)
	actions.add_theme_constant_override("separation", 6)
	row.add_child(actions)
	if incoming:
		actions.add_child(_state_chip("INCOMING", COLOR_GOLD))
		var button_row := HBoxContainer.new()
		button_row.add_theme_constant_override("separation", 6)
		actions.add_child(button_row)
		button_row.add_child(_button("ACCEPT", "invite_accept:%s" % code))
		button_row.add_child(_button("DENY", "invite_deny:%s" % code))
	else:
		var sent := str(request.get("status", "")) == "sent"
		actions.add_child(_state_chip("SENT" if sent else "READY", COLOR_BLUE if sent else COLOR_GREEN))
		actions.add_child(_button("SENT" if sent else "INVITE", "invite_send:%s" % code, sent))
	return panel


func _code_reward_row(reward: Dictionary) -> Control:
	var claimed := bool(reward.get("received", false))
	var clear := bool(reward.get("clear", false))
	var panel := _panel("CodeReward%s" % str(reward.get("rewardId", "")), Color(0.09, 0.105, 0.11, 0.94) if claimed else COLOR_PANEL)
	panel.custom_minimum_size = Vector2(0.0, 82.0)
	panel.set_meta("social_friends_row", "code_reward")
	panel.set_meta("social_friends_reward_id", _safe_int(reward.get("rewardId", 0)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)

	var people := TextureRect.new()
	people.texture = _frame_texture("common", "people_icon.png")
	people.custom_minimum_size = Vector2(50.0, 37.0)
	people.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	people.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	people.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	people.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	people.mouse_filter = Control.MOUSE_FILTER_IGNORE
	people.set_meta("social_friends_fixed_icon", true)
	row.add_child(people)

	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 2)
	row.add_child(copy)
	copy.add_child(_label("Invite %d people" % _safe_int(reward.get("count", 0)), 18, COLOR_TEXT))
	var reward_copy := str(reward.get("reward", "Code friend milestone reward")).strip_edges()
	copy.add_child(_label(reward_copy if reward_copy != "" else "Code friend milestone reward", 14, COLOR_MUTED))

	var text := "CLAIMED" if claimed else ("CLAIM" if clear else "LOCKED")
	var actions := VBoxContainer.new()
	actions.custom_minimum_size = Vector2(126.0, 0.0)
	actions.add_theme_constant_override("separation", 6)
	row.add_child(actions)
	actions.add_child(_state_chip(text, COLOR_BLUE if claimed else (COLOR_GREEN if clear else COLOR_RED)))
	actions.add_child(_button(text, "code_claim:%s" % str(reward.get("rewardId", "")), claimed or not clear))
	return panel


func _add_summary_row(title: String, chips: Array) -> void:
	var panel := _panel("%sSummary" % title, Color(0.16, 0.15, 0.13, 0.96))
	panel.set_meta("social_friends_summary", title.to_lower())
	_content_box.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	panel.add_child(box)
	box.add_child(_label(title, 19, COLOR_GOLD))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	for chip_value: Variant in chips:
		var chip := _chip(str(chip_value))
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(chip)


func _add_section_title(text: String) -> void:
	var label := _label(text, 17, COLOR_TEXT)
	label.name = "%sTitle" % text.replace(" ", "")
	label.set_meta("social_friends_section", text)
	_content_box.add_child(label)


func _empty_panel(text: String) -> Control:
	var panel := _panel("EmptyPanel", COLOR_PANEL)
	panel.add_child(_label(text, 16, COLOR_MUTED))
	return panel


func _daily_reset_panel() -> Control:
	var panel := _panel("DailySocialPanel", Color(0.10, 0.12, 0.135, 0.94))
	panel.set_meta("social_friends_daily_panel", true)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	panel.add_child(box)
	box.add_child(_label("Daily Bot Hearts", 17, COLOR_GOLD))
	var player: Dictionary = _state.get("player", {})
	var detail := "Hearts %d ready | reset %s | friend points %d" % [
		_count_like_available(),
		_daily_reset_text(),
		_safe_int(player.get("friend_point", 0)),
	]
	box.add_child(_label(detail, 14, COLOR_MUTED))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var info := _button("RESET INFO", "social_daily_info")
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	if _social_debug_tools_enabled():
		var advance := _button("DEBUG +1 DAY", "social_debug_day", not _using_game_state_snapshot and _state.get("daily_reset_stamp", "") == "fixture")
		advance.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		advance.set_meta("social_friends_debug_daily", true)
		row.add_child(advance)
	return panel


func _code_box_panel(code_text: String, compact := false) -> PanelContainer:
	var box := _panel("FilledFriendCodeBox", Color(0.035, 0.025, 0.018, 0.98))
	box.custom_minimum_size = Vector2(168.0 if compact else 282.0, 34.0 if compact else 50.0)
	box.set_meta("social_friends_code_value", true)
	var center := CenterContainer.new()
	center.name = "CodeValueCenter"
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.custom_minimum_size = Vector2(148.0 if compact else 250.0, 28.0 if compact else 38.0)
	box.add_child(center)
	var code := _label(code_text, 16 if compact else 21, COLOR_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	code.name = "CodeValue"
	code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code.size_flags_vertical = Control.SIZE_EXPAND_FILL
	code.custom_minimum_size = center.custom_minimum_size
	code.set_meta("social_friends_code_value", true)
	center.add_child(code)
	return box


func _state_chip(text: String, color: Color) -> PanelContainer:
	var chip := _panel("StateChip", Color(color.r * 0.18, color.g * 0.18, color.b * 0.18, 0.92))
	chip.custom_minimum_size = Vector2(0.0, 28.0)
	var label := _label(text, 11, Color(1.0, 0.96, 0.82), HORIZONTAL_ALIGNMENT_CENTER)
	label.clip_text = true
	chip.add_child(label)
	return chip


func _avatar_rect(row: Dictionary, portrait_size: Vector2, fallback_set: String, fallback_frame: String) -> PanelContainer:
	var frame := _panel("LeaderPortrait", Color(0.04, 0.042, 0.046, 0.96), "")
	frame.custom_minimum_size = portrait_size
	frame.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.clip_contents = true
	var frame_style := _style(Color(0.04, 0.042, 0.046, 0.96), Color(0.55, 0.46, 0.28, 0.86), 1)
	frame_style.content_margin_left = 0.0
	frame_style.content_margin_right = 0.0
	frame_style.content_margin_top = 0.0
	frame_style.content_margin_bottom = 0.0
	frame.add_theme_stylebox_override("panel", frame_style)
	frame.set_meta("social_friends_portrait", true)
	frame.set_meta("social_friends_fixed_icon", true)
	var stack := Control.new()
	stack.name = "PortraitStack"
	stack.custom_minimum_size = portrait_size
	stack.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.add_child(stack)
	var profile_avatar_card_id := _profile_avatar_card_id(row)
	var leader_card_id := profile_avatar_card_id if profile_avatar_card_id > 0 else _leader_card_id(row)
	var texture: TextureRect
	if leader_card_id > 0:
		texture = CardFacePortraitScript.new()
		texture.call("set_card_id", leader_card_id, "face")
		texture.set_meta("social_friends_card_face_portrait", true)
		texture.set_meta("social_friends_leader_card_id", leader_card_id)
		if profile_avatar_card_id > 0:
			texture.set_meta("social_friends_profile_avatar_catalog_id", profile_avatar_card_id)
	else:
		texture = TextureRect.new()
		texture.texture = _portrait_texture_for_row(row, fallback_set, fallback_frame)
	texture.name = "PortraitTexture"
	texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var image_inset := clampf(minf(portrait_size.x, portrait_size.y) * 0.065, 4.0, 6.0)
	var texture_position := Vector2(image_inset, image_inset)
	var texture_size := Vector2(maxf(portrait_size.x - image_inset * 2.0, 32.0), maxf(portrait_size.y - image_inset * 2.0, 32.0))
	texture.position = texture_position
	texture.size = texture_size
	texture.custom_minimum_size = texture.size
	texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture.clip_contents = true
	texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture.set_meta("social_friends_fixed_icon", true)
	stack.add_child(texture)
	call_deferred("_apply_avatar_texture_fit", texture, texture_position, texture_size)
	var portrait_frame := TextureRect.new()
	var frame_name := _portrait_frame_name_for_row(row)
	portrait_frame.name = "PortraitFrame"
	portrait_frame.position = Vector2.ZERO
	portrait_frame.size = portrait_size
	portrait_frame.custom_minimum_size = portrait_size
	portrait_frame.texture = _frame_texture("card", frame_name)
	portrait_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_frame.stretch_mode = TextureRect.STRETCH_SCALE
	portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_frame.set_meta("social_friends_portrait_frame", true)
	portrait_frame.set_meta("frame_set", "card")
	portrait_frame.set_meta("frame_name", frame_name)
	stack.add_child(portrait_frame)
	return frame


func _apply_avatar_texture_fit(texture: TextureRect, texture_position: Vector2, texture_size: Vector2) -> void:
	if texture == null or not is_instance_valid(texture):
		return
	texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture.position = texture_position
	texture.size = texture_size
	texture.custom_minimum_size = texture_size
	texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture.clip_contents = true


func _portrait_texture_for_row(row: Dictionary, fallback_set: String, fallback_frame: String) -> Texture2D:
	var direct_path := _portrait_path_for_row(row)
	if direct_path.begins_with("res://") and ResourceLoader.exists(direct_path):
		var direct_texture := load(direct_path) as Texture2D
		if direct_texture != null:
			return direct_texture
	var profile_avatar_card_id := _profile_avatar_card_id(row)
	if profile_avatar_card_id > 0 and _card_catalog != null:
		var avatar_card: Dictionary = _card_catalog.find_card_by_id(profile_avatar_card_id)
		if not avatar_card.is_empty():
			for avatar_path_value in [
				_card_catalog.get_best_card_art_path(avatar_card),
				_card_catalog.get_best_unit_sprite_path(avatar_card),
			]:
				var avatar_path := str(avatar_path_value).strip_edges()
				if avatar_path.begins_with("res://") and ResourceLoader.exists(avatar_path):
					var avatar_texture := load(avatar_path) as Texture2D
					if avatar_texture != null:
						return avatar_texture
	var leader_card_id := _leader_card_id(row)
	if leader_card_id > 0 and _card_catalog != null:
		var card: Dictionary = _card_catalog.find_card_by_id(leader_card_id)
		if not card.is_empty():
			for path_value in [
				_card_catalog.get_best_unit_sprite_path(card),
				_card_catalog.get_best_card_art_path(card),
			]:
				var card_path := str(path_value).strip_edges()
				if card_path.begins_with("res://") and ResourceLoader.exists(card_path):
					var card_texture := load(card_path) as Texture2D
					if card_texture != null:
						return card_texture
	var fallback := _frame_texture(fallback_set, fallback_frame)
	return fallback if fallback != null else _blank_texture


func _portrait_path_for_row(row: Dictionary) -> String:
	var direct_path := str(row.get("portrait", row.get("image", ""))).strip_edges()
	if direct_path.begins_with("leaderCard:"):
		direct_path = ""
	if direct_path != "":
		return direct_path
	return _online_avatar_path_for_row(row)


func _online_avatar_path_for_row(row: Dictionary) -> String:
	var code := _normalize_friend_code_text(str(row.get("frCode", row.get("friend_code", row.get("key", "")))))
	if code == ONLINE_STARTER_FRIEND_CODE:
		return ONLINE_SOGY_AVATAR_PATH
	var key := str(row.get("avatar_key", row.get("profileAvatarKey", ""))).strip_edges().to_lower()
	match key:
		ONLINE_STARTER_AVATAR_KEY:
			return ONLINE_SOGY_AVATAR_PATH
	return ""


func _profile_avatar_card_id(row: Dictionary) -> int:
	return maxi(_safe_int(row.get("profile_avatar_catalog_id", row.get("profileAvatarCatalogId", _as_dictionary(row.get("profile_card", {})).get("profile_avatar_catalog_id", 0))), 0), 0)


func _leader_card_id(row: Dictionary) -> int:
	var leader_card := _safe_int(row.get("leaderCard", row.get("leader_card", row.get("helper_card_id", 0))), 0)
	if leader_card > 0:
		return leader_card
	var image := str(row.get("image", "")).strip_edges()
	if image.begins_with("leaderCard:"):
		var id_text := image.get_slice(":", 1)
		if id_text.is_valid_int():
			return id_text.to_int()
	var slot_value: Variant = row.get("slot", [])
	if slot_value is Array:
		for card_value: Variant in slot_value:
			var card_id := _safe_int(card_value, 0)
			if card_id > 0:
				return card_id
	return 0


func _friend_leader_card_name(row: Dictionary) -> String:
	var leader_card_id := _leader_card_id(row)
	if leader_card_id <= 0 or _card_catalog == null:
		return "No leader card"
	var card: Dictionary = _card_catalog.find_card_by_id(leader_card_id)
	var card_name := str(card.get("name", "")).strip_edges()
	return card_name if card_name != "" else "Card %03d" % leader_card_id


func _portrait_frame_name_for_row(row: Dictionary) -> String:
	var portrait_card_id := _profile_avatar_card_id(row)
	if portrait_card_id <= 0:
		portrait_card_id = _leader_card_id(row)
	if portrait_card_id <= 0 or _card_catalog == null:
		return "card_frame_troop_face.png"
	var card: Dictionary = _card_catalog.find_card_by_id(portrait_card_id)
	if card.is_empty():
		return "card_frame_troop_face.png"
	return _hero_frame_for_card(card)


func _hero_frame_for_card(card: Dictionary) -> String:
	for key in ["class_name", "role_name", "class", "role", "type", "name"]:
		var value := str(card.get(key, "")).strip_edges().to_lower()
		if value == "":
			continue
		if HERO_FACE_FRAME_BY_CLASS.has(value):
			return str(HERO_FACE_FRAME_BY_CLASS[value])
	return "card_frame_troop_face.png"


func _identity_for_friend_code(friend_code: String) -> Dictionary:
	for collection_key in ["friends", "incoming_requests", "invite_candidates"]:
		for row_value: Variant in _state_array(collection_key):
			var row := _as_dictionary(row_value)
			if str(row.get("frCode", "")) == friend_code:
				return row
	return {}


func _show_friend_profile_popup(friend_code: String) -> void:
	var friend := _find_row("friends", "frCode", friend_code)
	if friend.is_empty():
		_set_action_message("Friend profile %s is not available." % friend_code, "warn")
		_render_active_tab()
		return
	_selected_friend_code = friend_code
	var popup := _ensure_friend_profile_popup()
	_populate_friend_profile_popup(friend)
	popup.visible = true
	popup.move_to_front()
	_set_action_message("Viewing %s." % str(friend.get("nick", "Friend")), "info")


func _online_profile_card_for_code(friend_code: String) -> Dictionary:
	var code := _normalize_friend_code_text(friend_code)
	var live_row := _online_friend_row_for_code(code)
	var cards := _as_dictionary(_online_state.get("profile_cards", {}))
	var profile_card := {}
	if cards.has(code):
		profile_card = _as_dictionary(cards.get(code)).duplicate(true)
	elif not live_row.is_empty():
		profile_card = _as_dictionary(live_row.get("profile_card", live_row)).duplicate(true)
	if profile_card.is_empty():
		return {}
	if not live_row.is_empty():
		profile_card["frCode"] = str(live_row.get("frCode", live_row.get("friend_code", code)))
		profile_card["friend_code"] = str(live_row.get("friend_code", live_row.get("frCode", code)))
		for key in ["didUseLike", "status", "loginTime", "last_seen_label"]:
			if live_row.has(key):
				profile_card[key] = live_row.get(key)
	return profile_card


func _online_friend_row_for_code(friend_code: String) -> Dictionary:
	var code := _normalize_friend_code_text(friend_code)
	for row_value: Variant in _online_array("friends"):
		var row := _as_dictionary(row_value)
		if _normalize_friend_code_text(str(row.get("frCode", row.get("friend_code", "")))) == code:
			return row
	return {}


func _show_online_profile_popup(friend_code: String) -> void:
	var profile_card := _online_profile_card_for_code(friend_code)
	if profile_card.is_empty():
		_set_action_message("Online profile %s is not cached yet." % friend_code, "warn")
		_render_active_tab()
		return
	_selected_friend_code = _normalize_friend_code_text(friend_code)
	var popup := _ensure_friend_profile_popup()
	_populate_friend_profile_popup(profile_card, true)
	popup.visible = true
	popup.move_to_front()
	_set_action_message("Viewing %s." % str(profile_card.get("nick", profile_card.get("display_name", "Online Friend"))), "info")


func _hide_friend_profile_popup() -> void:
	if _profile_popup != null and is_instance_valid(_profile_popup):
		_profile_popup.visible = false


func _ensure_friend_profile_popup() -> Control:
	if _profile_popup != null and is_instance_valid(_profile_popup):
		return _profile_popup
	var overlay := Control.new()
	overlay.name = "FriendProfilePopup"
	overlay.visible = false
	overlay.z_index = 80
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.set_meta("social_friends_profile_popup", true)
	add_child(overlay)

	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.0, 0.0, 0.0, 0.58)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(dim)

	var center := CenterContainer.new()
	center.name = "ProfileCenter"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)

	var panel := _panel("FriendProfileCard", Color(0.07, 0.083, 0.105, 0.98))
	panel.custom_minimum_size = Vector2(558.0, 520.0)
	panel.set_meta("social_friends_profile_card", true)
	center.add_child(panel)

	var stack := VBoxContainer.new()
	stack.name = "ProfileContent"
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", 9)
	panel.add_child(stack)
	_profile_popup = overlay
	_apply_fonts_recursive(overlay)
	return overlay


func _populate_friend_profile_popup(friend: Dictionary, online := false) -> void:
	var popup := _ensure_friend_profile_popup()
	var content := popup.find_child("ProfileContent", true, false) as VBoxContainer
	if content == null:
		return
	for child: Node in content.get_children():
		child.queue_free()

	var header_panel := _panel("FriendProfileHeader", COLOR_PANEL_ALT)
	header_panel.custom_minimum_size = Vector2(0.0, 118.0)
	content.add_child(header_panel)
	var header := HBoxContainer.new()
	header.name = "ProfileHeader"
	header.add_theme_constant_override("separation", 12)
	header_panel.add_child(header)
	var avatar := _avatar_rect(friend, Vector2(82.0, 82.0), "myinfo", "icon_small_friend.png")
	header.add_child(avatar)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 3)
	header.add_child(title_box)
	title_box.add_child(_label("%s  Lv.%d" % [str(friend.get("nick", friend.get("display_name", "Friend"))), _safe_int(friend.get("level", 0))], 23, COLOR_TEXT))
	title_box.add_child(_label(str(friend.get("frCode", friend.get("friend_code", ""))), 15, COLOR_GOLD))
	var badge_text := _badges_to_text(friend.get("badges", []))
	title_box.add_child(_label(badge_text if online and badge_text != "" else "Leader: %s" % _friend_leader_card_name(friend), 15, COLOR_MUTED))

	var close_button := _button("OK", "friend_popup_close")
	close_button.custom_minimum_size = Vector2(78.0, 44.0)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	close_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(close_button)

	var divider := _panel("ProfileDivider", Color(0.16, 0.10, 0.05, 0.9))
	divider.custom_minimum_size = Vector2(0.0, 4.0)
	content.add_child(divider)

	var stats := VBoxContainer.new()
	stats.name = "ProfileStats"
	stats.add_theme_constant_override("separation", 5)
	content.add_child(stats)
	var guild := str(friend.get("guildName", "")).strip_edges()
	if guild == "":
		guild = str(friend.get("guild_name", "")).strip_edges()
	var helper_status := "Sent today" if online and bool(friend.get("didUseLike", false)) else ("Ready today" if online else ("Used today" if bool(friend.get("didHelpQuest", false)) else "Ready today"))
	stats.add_child(_profile_stat_row("Guild", guild if guild != "" else "None"))
	stats.add_child(_profile_stat_row("Force", str(_safe_int(friend.get("battleForce", friend.get("force", friend.get("helper_force_bucket", 0)))))))
	if not online:
		stats.add_child(_profile_stat_row("Win / Loss", "%d / %d" % [_safe_int(friend.get("battleWin", 0)), _safe_int(friend.get("battleLose", 0))]))
	stats.add_child(_profile_stat_row("Last Seen" if online else "Last Login", str(friend.get("last_seen_label", friend.get("loginTime", "")))))
	stats.add_child(_profile_stat_row("Helper", helper_status))
	stats.add_child(_profile_stat_row("Leader Card", _friend_leader_card_name(friend)))
	stats.add_child(_profile_stat_row("Slot IDs", _array_to_csv(friend.get("slot", friend.get("slot_catalog_ids", [])))))

	var footer := HBoxContainer.new()
	footer.name = "ProfileFooter"
	footer.add_theme_constant_override("separation", 8)
	content.add_child(footer)
	if online:
		var code := str(friend.get("frCode", friend.get("friend_code", "")))
		var sent := bool(friend.get("didUseLike", false))
		footer.add_child(_button("SENT" if sent else "HEART", "online_like:%s" % code, sent or _online_loading()))
		footer.add_child(_button("REMOVE", "online_remove:%s" % code, _online_loading()))
		footer.add_child(_button("CLOSE", "friend_popup_close"))
	else:
		var heart := TextureRect.new()
		heart.name = "HeartIcon"
		heart.texture = _frame_texture("item_icon", "rewardicon_heart.png")
		heart.custom_minimum_size = Vector2(38.0, 38.0)
		heart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		heart.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		heart.mouse_filter = Control.MOUSE_FILTER_IGNORE
		footer.add_child(heart)
		footer.add_child(_label("Heart status: %s" % ("sent" if bool(friend.get("didUseLike", false)) else "ready"), 15, COLOR_MUTED))
	_apply_fonts_recursive(popup)


func _profile_stat_row(title: String, value: String) -> Control:
	var row := HBoxContainer.new()
	row.name = "ProfileStat%s" % title.replace(" ", "")
	row.add_theme_constant_override("separation", 8)
	var title_label := _label(title, 15, COLOR_GOLD)
	title_label.custom_minimum_size = Vector2(132.0, 28.0)
	title_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	row.add_child(title_label)
	var value_label := _label(value if value.strip_edges() != "" else "-", 15, COLOR_TEXT)
	value_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(value_label)
	return row


func _badges_to_text(value: Variant) -> String:
	var badges := _safe_array(value)
	var titles: Array[String] = []
	for badge_value: Variant in badges:
		var badge := _as_dictionary(badge_value)
		var title := str(badge.get("title", badge.get("key", ""))).strip_edges()
		if title != "":
			titles.append(title)
	return ", ".join(titles)


func _board_type_label(type_id: String) -> String:
	var normalized := type_id.strip_edges().to_upper()
	match normalized:
		"BOARD_MSG_TYPE_HEART":
			return "Heart"
		"BOARD_MSG_TYPE_ADDFRIEND":
			return "Friend"
		"BOARD_MSG_TYPE_TRADESUCCESS":
			return "Trade"
		"BOARD_MSG_TYPE_DAILY_RESET":
			return "Daily"
		"BOARD_MSG_TYPE_HEART_SENT", "BOARD_MSG_TYPE_HEART_SENT_ALL":
			return "Hearts"
		"BOARD_MSG_TYPE_INVITE_SENT":
			return "Invite"
		"BOARD_MSG_TYPE_GIFT_CLAIMED":
			return "Gift"
		"BOARD_MSG_TYPE_CODE_REWARD":
			return "Code reward"
		"BOARD_MSG_TYPE_BOSSRAID_REWARD":
			return "BossRaid"
		_:
			return normalized.replace("BOARD_MSG_TYPE_", "").capitalize() if normalized != "" else "Activity"


func _daily_reset_text() -> String:
	var seconds := _safe_int(_state.get("seconds_until_daily_reset", -1), -1)
	if seconds < 0:
		return str((_state.get("player", {}) as Dictionary).get("like_all_available_at", "daily"))
	var hours := int(float(seconds) / 3600.0)
	var minutes := int(float(seconds % 3600) / 60.0)
	if hours > 0:
		return "%dh %02dm" % [hours, minutes]
	return "%dm" % minutes


func _online_duration_text(seconds: int) -> String:
	var safe_seconds := maxi(seconds, 0)
	if safe_seconds <= 0:
		return "daily"
	var hours := int(float(safe_seconds) / 3600.0)
	var minutes := int(float(safe_seconds % 3600) / 60.0)
	if hours > 0:
		return "%dh %02dm" % [hours, minutes]
	if minutes > 0:
		return "%dm" % minutes
	return "%ds" % safe_seconds


func _daily_rotation_label() -> String:
	var offset := _safe_int(_state.get("debug_day_offset", 0), 0)
	if offset > 0:
		return "Day +%d" % offset
	var stamp := str(_state.get("invite_rotation_stamp", _state.get("daily_reset_stamp", ""))).strip_edges()
	if stamp == "":
		return "today"
	return stamp


func _fixture_advance_social_day() -> void:
	_state["debug_day_offset"] = _safe_int(_state.get("debug_day_offset", 0), 0) + 1
	for friend_value: Variant in _state_array("friends"):
		var friend := _as_dictionary(friend_value)
		if str(friend.get("status", "active")) != "removed":
			friend["didUseLike"] = false
	var candidates := _state_array("invite_candidates")
	if candidates.size() > 1:
		var first: Variant = candidates.pop_front()
		candidates.append(first)
	_state["invite_rotation_stamp"] = "Day +%d" % _safe_int(_state.get("debug_day_offset", 0), 0)
	var messages := _state_array("board_messages")
	messages.push_front({
		"msgId": 900000 + _safe_int(_state.get("debug_day_offset", 0), 0),
		"type": "BOARD_MSG_TYPE_DAILY_RESET",
		"title": "Daily reset",
		"msg": "Hearts are available again and invite candidates rotated.",
		"read": false,
		"frCode": "",
		"nick": "System",
		"date": "Day +%d" % _safe_int(_state.get("debug_day_offset", 0), 0),
		"gift_claimable": false,
	})
	_set_action_message("Social debug day advanced. Hearts are available again.", "success")


func _count_claimable_code_rewards() -> int:
	var count := 0
	for reward_value: Variant in _state_array("code_rewards"):
		var reward := _as_dictionary(reward_value)
		if bool(reward.get("clear", false)) and not bool(reward.get("received", false)):
			count += 1
	return count


func _select_tab(tab_id: String) -> void:
	if not TAB_ORDER.has(tab_id):
		return
	_active_tab = tab_id
	if _active_tab == "online":
		_load_online_snapshot_from_game_state()
		_maybe_auto_refresh_online_tab()
	_render_active_tab()


func _handle_action(action: String) -> void:
	_play_social_action_sound(action)
	if action.begins_with("tab:"):
		_select_tab(action.get_slice(":", 1))
		return
	if action == "friend_popup_close":
		_hide_friend_profile_popup()
		return
	if action == "friends_refresh":
		if _using_game_state_snapshot:
			if not _dispatch_game_state_action(action):
				_set_action_message("GameState social snapshot refreshed.", "info")
			refresh_from_game_state()
		else:
			_set_action_message("Bot helper rows reloaded.", "info")
			_reset_fixture_state()
		_active_tab = "friends"
		_render_active_tab()
		return
	if action == "friend_like_all":
		if _using_game_state_snapshot:
			if _dispatch_game_state_action(action):
				refresh_from_game_state()
			else:
				_set_action_message("GameState social API missing for friend_like_all.", "warn")
				_render_active_tab()
			return
		var count := 0
		for friend_value: Variant in _state_array("friends"):
			if friend_value is Dictionary:
				var friend := friend_value as Dictionary
				if str(friend.get("status", "active")) != "removed" and not bool(friend.get("didUseLike", false)):
					friend["didUseLike"] = true
					count += 1
		var player: Dictionary = _state.get("player", {})
		player["friend_point"] = _safe_int(player.get("friend_point", 0)) + count
		player["like_all_available_at"] = "Next daily reset"
		_set_action_message("Sent hearts to %d bot helpers. Already-sent rows were skipped." % count, "success" if count > 0 else "warn")
		_render_active_tab()
		return
	if action == "social_daily_info":
		_set_action_message("Daily reset in %s. Hearts ready: %d." % [_daily_reset_text(), _count_like_available()], "info")
		_render_active_tab()
		return
	if action == "online_enable":
		_dispatch_online_game_state_action("enable", "")
		return
	if action == "online_refresh" or action == "online_retry":
		_dispatch_online_game_state_action("refresh", "")
		return
	if action == "online_copy_code":
		var player := _as_dictionary(_online_state.get("player", {}))
		var online_code := str(_online_state.get("online_friend_code", player.get("friend_code", ""))).strip_edges()
		if online_code != "" and DisplayServer.get_name() != "headless":
			DisplayServer.clipboard_set(online_code)
		_set_action_message("Copied online friend code %s." % online_code if online_code != "" else "Online friend code is not ready.", "success" if online_code != "" else "warn")
		_render_active_tab()
		return
	if action == "online_code_toggle":
		_online_code_panel_open = not _online_code_panel_open
		_render_active_tab()
		return
	if action == "online_add_friend_toggle":
		_online_add_friend_panel_open = not _online_add_friend_panel_open
		_render_active_tab()
		return
	if action == "online_invite_send":
		_dispatch_online_game_state_action("invite_send", _online_invite_code)
		return
	if action == "online_add_starter_friend":
		_dispatch_online_game_state_action("add_starter_friend", "")
		return
	if action == "online_advanced_toggle":
		_online_advanced_expanded = not _online_advanced_expanded
		_render_active_tab()
		return
	if action == "online_like_all":
		_dispatch_online_game_state_action("like_all", "")
		return
	if action == "online_claim_gifts":
		_dispatch_online_game_state_action("claim_gifts", "")
		return
	if action == "online_transfer_create":
		_online_delete_confirm_pending = false
		_dispatch_online_game_state_action("transfer_create", "")
		return
	if action == "online_transfer_claim":
		_online_delete_confirm_pending = false
		_dispatch_online_game_state_action("transfer_claim", _online_transfer_code)
		return
	if action == "online_create_new_profile":
		_online_delete_confirm_pending = false
		_dispatch_online_game_state_action("create_new_profile", "")
		return
	if action == "online_sync_profile":
		_online_delete_confirm_pending = false
		_dispatch_online_game_state_action("sync_profile", "")
		return
	if action == "online_delete_profile":
		_online_delete_confirm_pending = true
		_set_action_message("Press CONFIRM DELETE to remove your Online Friends profile.", "warn")
		_render_active_tab()
		return
	if action == "online_delete_profile_confirm":
		_online_delete_confirm_pending = false
		_dispatch_online_game_state_action("delete_profile", "")
		return
	if action == "online_disable":
		_online_delete_confirm_pending = false
		_dispatch_online_game_state_action("disable", "")
		return
	if action == "social_debug_day":
		if _using_game_state_snapshot:
			if _dispatch_game_state_action(action):
				refresh_from_game_state()
			else:
				_set_action_message("GameState social API missing for debug daily advance.", "warn")
				_render_active_tab()
			return
		_fixture_advance_social_day()
		_render_active_tab()
		return
	if action == "code_copy":
		var player_code := str((_state.get("player", {}) as Dictionary).get("friend_code", ""))
		if DisplayServer.get_name() != "headless":
			DisplayServer.clipboard_set(player_code)
		_set_action_message("Copied friend code %s." % player_code, "success")
		_render_active_tab()
		return
	if action == "code_input":
		_set_action_message("Friend code entry opened.", "info")
		_render_active_tab()
		return

	var parts := action.split(":", false, 1)
	if parts.size() != 2:
		_set_action_message("Unhandled action %s." % action, "warn")
		_render_active_tab()
		return
	var verb := str(parts[0])
	var key := str(parts[1])
	if verb.begins_with("online_"):
		_dispatch_online_game_state_action(verb.trim_prefix("online_"), key)
		return
	if verb == "friend_info" or verb == "friend_view":
		_show_friend_profile_popup(key)
		return
	if _using_game_state_snapshot:
		if _dispatch_game_state_action(action):
			refresh_from_game_state()
		else:
			_set_action_message("GameState social API missing for %s." % verb, "warn")
			_render_active_tab()
		return
	match verb:
		"board_read":
			_mark_board_read(key, false)
		"board_gift":
			_mark_board_read(key, true)
		"friend_like":
			_like_friend(key)
		"friend_remove":
			_remove_friend(key)
		"invite_accept":
			_accept_invite(key)
		"invite_deny":
			_deny_invite(key)
		"invite_send":
			_send_invite(key)
		"code_claim":
			_claim_code_reward(key)
		_:
			_set_action_message("Unhandled action %s." % action, "warn")
	_render_active_tab()


func _ensure_sfx_player() -> void:
	if _sfx_player != null and is_instance_valid(_sfx_player):
		return
	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.name = "SocialFriendsSfx"
	_sfx_player.bus = "Master"
	add_child(_sfx_player)


func _play_social_action_sound(action: String) -> void:
	_play_profiled_sfx(_social_action_sfx_stream(action))


func _play_profiled_sfx(stream: AudioStream, max_db: float = 0.0) -> void:
	_ensure_sfx_player()
	if _sfx_player == null:
		return
	_sfx_player.stop()
	if stream == null or not _sound_enabled():
		return
	_sfx_player.stream = stream
	_sfx_player.volume_db = _sound_volume_db(max_db)
	_sfx_player.pitch_scale = 1.0
	_sfx_player.bus = "Master"
	_sfx_player.play()


func _social_action_sfx_stream(action: String) -> AudioStream:
	var normalized := action.strip_edges().to_lower()
	if normalized.begins_with("tab:"):
		return SOCIAL_TAB_SFX
	var action_name := normalized.get_slice(":", 0)
	if _social_action_matches(action_name, ["close", "back", "cancel", "remove", "deny", "delete", "disable", "warn"]):
		return SOCIAL_BACK_SFX
	if _social_action_matches(action_name, ["claim", "reward", "gift", "board_gift", "code_claim"]):
		return SOCIAL_REWARD_SFX
	if _social_action_matches(action_name, ["accept", "invite", "heart", "refresh", "retry", "like", "enable", "send", "sync", "create", "transfer", "add_starter"]):
		return SOCIAL_CONFIRM_SFX
	return SOCIAL_CLICK_SFX


func _social_action_matches(action_name: String, needles: Array) -> bool:
	for needle_variant: Variant in needles:
		var needle := str(needle_variant)
		if action_name == needle or action_name.begins_with("%s_" % needle) or action_name.ends_with("_%s" % needle) or action_name.find("_%s_" % needle) >= 0:
			return true
	return false


func _sfx_stream_path(stream: AudioStream) -> String:
	if stream == null:
		return ""
	return str(stream.resource_path).replace("\\", "/")


func _sound_enabled() -> bool:
	var state := _root_game_state()
	if state != null and state.has_method("is_sound_enabled"):
		return bool(state.call("is_sound_enabled"))
	var profile := _profile_snapshot_from_state()
	return _safe_bool(profile.get("sound_enabled", true))


func _sound_volume_db(max_db: float = 0.0) -> float:
	if not _sound_enabled():
		return -80.0
	var state := _root_game_state()
	if state != null and state.has_method("get_sound_volume_db"):
		return float(state.call("get_sound_volume_db", max_db))
	var profile := _profile_snapshot_from_state()
	return _profile_volume_to_db(float(profile.get("sound_volume", 1.0)), max_db)


func _profile_snapshot_from_state() -> Dictionary:
	var state := _root_game_state()
	if state == null:
		return {}
	if state.has_method("get_player_profile_snapshot"):
		return _as_dictionary(state.call("get_player_profile_snapshot"))
	var value: Variant = state.get("player_profile")
	return _as_dictionary(value)


func _profile_volume_to_db(linear_volume: float, max_db: float = 0.0) -> float:
	var volume := clampf(linear_volume, 0.0, 1.0)
	if volume <= 0.001:
		return -80.0
	return max_db + linear_to_db(volume)


func _root_game_state() -> Node:
	if _game_state != null and is_instance_valid(_game_state):
		return _game_state
	_game_state = get_node_or_null("/root/GameState")
	return _game_state


func _social_debug_tools_enabled() -> bool:
	var state := _root_game_state()
	if state != null and state.has_method("is_debug_tools_enabled"):
		return bool(state.call("is_debug_tools_enabled"))
	return false


func _load_snapshot_from_game_state() -> bool:
	var state := _root_game_state()
	if state == null:
		return false
	for method_name: String in ["get_social_friends_snapshot", "get_social_snapshot", "get_friends_snapshot"]:
		if not state.has_method(method_name):
			continue
		var snapshot_variant: Variant = state.call(method_name)
		if typeof(snapshot_variant) != TYPE_DICTIONARY:
			continue
		_state = _normalize_snapshot(snapshot_variant as Dictionary)
		if _find_row("friends", "frCode", _selected_friend_code).is_empty():
			_selected_friend_code = _first_active_friend_code()
		return true
	return false


func _connect_online_state_signal() -> void:
	var state := _root_game_state()
	if state == null or not state.has_signal("social_online_state_changed"):
		return
	var callback := Callable(self, "_on_social_online_state_changed")
	if not state.is_connected("social_online_state_changed", callback):
		state.connect("social_online_state_changed", callback)


func _on_social_online_state_changed() -> void:
	_load_online_snapshot_from_game_state()
	if _content_box != null:
		if _active_tab == "online" and _online_text_entry_has_focus():
			_online_deferred_rerender_after_text_input = true
			return
		_render_active_tab()


func _load_online_snapshot_from_game_state() -> bool:
	var state := _root_game_state()
	if state == null:
		_online_state = _default_online_scene_state()
		return false
	for method_name: String in ["get_social_online_snapshot", "get_online_social_snapshot"]:
		if not state.has_method(method_name):
			continue
		var snapshot_variant: Variant = state.call(method_name)
		if typeof(snapshot_variant) != TYPE_DICTIONARY:
			continue
		_online_state = _normalize_online_snapshot(snapshot_variant as Dictionary)
		return true
	_online_state = _default_online_scene_state()
	return false


func _default_online_scene_state() -> Dictionary:
	return {
		"enabled": false,
		"configured": false,
		"loading": false,
		"last_status": "offline",
		"status_message": "Online Friends is optional and disabled.",
		"error_code": "",
		"online_friend_code": "",
		"auto_refresh_enabled": false,
		"player": {},
		"friends": [],
		"incoming_requests": [],
		"outgoing_invites": [],
		"board_messages": [],
		"activity_feed": [],
		"hearts_v2": {},
		"profile_cards": {},
		"heart_available_count": 0,
		"claimable_gift_count": 0,
		"last_sync_unix": 0,
		"max_friend": 50,
		"starter_friend": _online_starter_friend_row(),
		"starter_friend_available": false,
		"needs_link": false,
		"transfer_code": "",
		"transfer_expires_at_unix": 0,
	}


func _normalize_online_snapshot(snapshot: Dictionary) -> Dictionary:
	var normalized := _default_online_scene_state()
	for key: String in normalized.keys():
		if snapshot.has(key):
			normalized[key] = snapshot.get(key)
	var player := _as_dictionary(snapshot.get("player", {})).duplicate(true)
	normalized["player"] = player
	var code := str(snapshot.get("online_friend_code", player.get("friend_code", player.get("frCode", "")))).strip_edges()
	normalized["online_friend_code"] = code
	normalized["friends"] = _array_snapshot(snapshot, ["friends", "friend_rows"], [])
	normalized["incoming_requests"] = _array_snapshot(snapshot, ["incoming_requests", "requests"], [])
	normalized["outgoing_invites"] = _array_snapshot(snapshot, ["outgoing_invites", "invite_candidates"], [])
	normalized["board_messages"] = _array_snapshot(snapshot, ["board_messages", "messages"], [])
	normalized["activity_feed"] = _array_snapshot(snapshot, ["activity_feed", "activity_items"], [])
	normalized["hearts_v2"] = _as_dictionary(snapshot.get("hearts_v2", snapshot.get("hearts", {}))).duplicate(true)
	normalized["profile_cards"] = _as_dictionary(snapshot.get("profile_cards", {})).duplicate(true)
	normalized["enabled"] = bool(snapshot.get("enabled", false))
	normalized["configured"] = bool(snapshot.get("configured", false))
	normalized["loading"] = bool(snapshot.get("loading", false))
	normalized["needs_link"] = bool(snapshot.get("needs_link", code != "" and not normalized["configured"]))
	normalized["heart_available_count"] = _safe_int(snapshot.get("heart_available_count", -1), -1)
	if _safe_int(normalized.get("heart_available_count", -1), -1) < 0:
		normalized["heart_available_count"] = _online_ready_heart_count(normalized)
	normalized["claimable_gift_count"] = _safe_int(snapshot.get("claimable_gift_count", normalized["board_messages"].size()), normalized["board_messages"].size())
	normalized["last_sync_unix"] = _safe_int(snapshot.get("last_sync_unix", 0), 0)
	normalized["max_friend"] = _safe_int(snapshot.get("max_friend", player.get("max_friend", 50)), 50)
	normalized["auto_refresh_enabled"] = bool(snapshot.get("auto_refresh_enabled", false))
	_online_auto_refresh_enabled = bool(normalized.get("auto_refresh_enabled", _online_auto_refresh_enabled))
	normalized["transfer_code"] = _normalize_transfer_code_text(str(snapshot.get("transfer_code", snapshot.get("transferCode", ""))))
	normalized["transfer_expires_at_unix"] = _safe_int(snapshot.get("transfer_expires_at_unix", snapshot.get("expiresAtUnix", 0)), 0)
	return normalized


func _normalize_snapshot(snapshot: Dictionary) -> Dictionary:
	var fixture: Dictionary = _catalog.get("fixture_state", {})
	var player := _as_dictionary(snapshot.get("player", snapshot.get("profile", fixture.get("player", {})))).duplicate(true)
	var profile := _player_profile_snapshot()
	if str(player.get("friend_code", "")).strip_edges() == "":
		player["friend_code"] = str(snapshot.get("friend_code", profile.get("friend_code", player.get("friend_code", "UNKNOWN"))))
	if str(player.get("nick", "")).strip_edges() == "":
		player["nick"] = str(profile.get("username", player.get("nick", "Player")))
	if not player.has("friend_point") and profile.has("friend_point"):
		player["friend_point"] = _safe_int(profile.get("friend_point", 0))
	if not player.has("friend_count") and snapshot.has("friend_count"):
		player["friend_count"] = _safe_int(snapshot.get("friend_count", 0))
	var friends := _array_snapshot(snapshot, ["friends", "friend_rows"], fixture.get("friends", []))
	var board_messages := _array_snapshot(snapshot, ["board_messages", "board", "messages"], fixture.get("board_messages", []))
	var incoming_requests := _array_snapshot(snapshot, ["incoming_requests", "requests", "friend_requests"], fixture.get("incoming_requests", []))
	var invite_candidates := _array_snapshot(snapshot, ["invite_candidates", "candidates", "recommended_friends"], fixture.get("invite_candidates", []))
	var code_rewards := _array_snapshot(snapshot, ["code_rewards", "friend_code_rewards", "rewards"], fixture.get("code_rewards", []))
	if not player.has("max_friend"):
		player["max_friend"] = max(friends.size(), _safe_int(player.get("friend_count", 0)))
	if not player.has("code_friend_count"):
		player["code_friend_count"] = _safe_int(snapshot.get("code_friend_count", code_rewards.size()))
	return {
		"player": player,
		"friends": friends,
		"board_messages": board_messages,
		"incoming_requests": incoming_requests,
		"invite_candidates": invite_candidates,
		"code_rewards": code_rewards,
		"claimed_gifts": _array_snapshot(snapshot, ["claimed_gifts"], _state.get("claimed_gifts", [])),
		"daily_reset_stamp": str(snapshot.get("daily_reset_stamp", "")),
		"seconds_until_daily_reset": _safe_int(snapshot.get("seconds_until_daily_reset", -1), -1),
		"reset_hour": _safe_int(snapshot.get("reset_hour", 0), 0),
		"debug_day_offset": _safe_int(snapshot.get("debug_day_offset", 0), 0),
		"invite_rotation_stamp": str(snapshot.get("invite_rotation_stamp", snapshot.get("daily_reset_stamp", ""))),
		"heart_available_count": _safe_int(snapshot.get("heart_available_count", snapshot.get("like_available_count", -1)), -1),
		"unread_board_count": _safe_int(snapshot.get("unread_board_count", -1), -1),
		"claimable_gift_count": _safe_int(snapshot.get("claimable_gift_count", -1), -1),
		"incoming_request_count": _safe_int(snapshot.get("incoming_request_count", -1), -1),
		"claimable_code_reward_count": _safe_int(snapshot.get("claimable_code_reward_count", -1), -1),
	}


func _player_profile_snapshot() -> Dictionary:
	var state := _root_game_state()
	if state != null and state.has_method("get_player_profile_snapshot"):
		var profile_variant: Variant = state.call("get_player_profile_snapshot")
		if typeof(profile_variant) == TYPE_DICTIONARY:
			return profile_variant as Dictionary
	return {}


func _array_snapshot(snapshot: Dictionary, keys: Array, fallback: Variant) -> Array:
	for key_value: Variant in keys:
		var key := str(key_value)
		if snapshot.get(key, null) is Array:
			return (snapshot.get(key, []) as Array).duplicate(true)
	if fallback is Array:
		return (fallback as Array).duplicate(true)
	return []


func _as_dictionary(value: Variant) -> Dictionary:
	if typeof(value) == TYPE_DICTIONARY:
		return value as Dictionary
	return {}


func _safe_array(value: Variant) -> Array:
	if typeof(value) == TYPE_ARRAY:
		return value as Array
	return []


func _dispatch_game_state_action(action: String) -> bool:
	var state := _root_game_state()
	if state == null:
		return false
	var parts := action.split(":", false, 1)
	var verb := str(parts[0])
	var key := str(parts[1]) if parts.size() > 1 else ""
	match verb:
		"friends_refresh":
			return _call_game_state_api([
				"social_refresh_friends",
				"refresh_social_friends",
				"refresh_social_friends_snapshot",
			], [])
		"social_debug_day":
			return _call_game_state_api([
				"debug_advance_social_day",
				"advance_social_debug_day",
			], [])
		"board_read":
			return _call_game_state_api([
				"social_mark_board_read",
				"mark_social_board_read",
				"set_social_board_read",
			], [key, false]) or _call_game_state_api([
				"mark_social_board_read",
			], [key])
		"board_gift":
			return _call_game_state_api([
				"social_claim_board_gift",
				"claim_social_board_gift",
				"claim_social_gift",
			], [key]) or _call_game_state_api([
				"social_mark_board_read",
				"mark_social_board_read",
				"set_social_board_read",
			], [key, true]) or _call_game_state_api([
				"mark_social_board_read",
			], [key])
		"friend_like":
			return _call_game_state_api([
				"social_like_friend",
				"like_social_friend",
				"send_social_friend_heart",
				"send_friend_heart",
			], [key])
		"friend_like_all":
			return _call_game_state_api([
				"social_like_all_friends",
				"like_all_social_friends",
				"send_all_social_friend_hearts",
				"send_all_friend_hearts",
			], [])
		"friend_remove":
			return _call_game_state_api([
				"social_remove_friend",
				"remove_social_friend",
			], [key])
		"invite_accept":
			return _call_game_state_api([
				"social_accept_invite",
				"accept_social_friend_request",
				"accept_social_invite",
			], [key])
		"invite_deny":
			return _call_game_state_api([
				"social_deny_invite",
				"deny_social_friend_request",
				"deny_social_invite",
			], [key])
		"invite_send":
			return _call_game_state_api([
				"social_send_invite",
				"invite_social_friend",
				"send_social_invite",
			], [key])
		"code_claim":
			return _call_game_state_api([
				"social_claim_code_reward",
				"claim_social_code_reward",
				"claim_friend_code_reward",
			], [key])
	return false


func _dispatch_online_game_state_action(verb: String, key: String) -> bool:
	var state := _root_game_state()
	if state == null:
		_set_action_message("GameState online social API is unavailable.", "warn")
		_render_active_tab()
		return false
	var dispatched := false
	match verb:
		"enable":
			dispatched = _call_game_state_api(["enable_social_online"], [_online_add_starter_friend, _online_auto_refresh_enabled]) or _call_game_state_api(["enable_social_online"], [_online_add_starter_friend]) or _call_game_state_api(["enable_social_online"], [])
		"refresh", "retry":
			dispatched = _call_game_state_api(["refresh_social_online_friends"], [true]) or _call_game_state_api(["refresh_social_online_friends"], [])
		"invite_send", "invite":
			var code := _normalize_friend_code_text(key)
			dispatched = _call_game_state_api(["invite_social_online_friend"], [code])
		"add_starter_friend":
			dispatched = _call_game_state_api(["add_social_online_starter_friend"], [])
		"accept":
			dispatched = _call_game_state_api(["accept_social_online_invite"], [key])
		"deny":
			dispatched = _call_game_state_api(["deny_social_online_invite"], [key])
		"remove":
			dispatched = _call_game_state_api(["remove_social_online_friend"], [key])
		"like":
			dispatched = _call_game_state_api(["send_social_online_heart"], [key])
		"like_all":
			dispatched = _call_game_state_api(["send_all_social_online_hearts"], [])
		"claim_gifts":
			dispatched = _call_game_state_api(["claim_social_online_heart_gifts"], [])
		"transfer_create":
			dispatched = _call_game_state_api(["create_social_online_transfer_code"], [])
		"transfer_claim":
			dispatched = _call_game_state_api(["link_social_online_transfer_code"], [_normalize_transfer_code_text(key)])
		"create_new_profile":
			dispatched = _call_game_state_api(["create_new_social_online_profile"], [_online_add_starter_friend, _online_auto_refresh_enabled]) or _call_game_state_api(["create_new_social_online_profile"], [_online_add_starter_friend]) or _call_game_state_api(["create_new_social_online_profile", "enable_social_online"], [])
		"auto_refresh":
			dispatched = _call_game_state_api(["set_social_online_auto_refresh_enabled"], [key == "1" or key.to_lower() == "true"])
		"sync_profile":
			dispatched = _call_game_state_api(["sync_social_online_profile"], [true]) or _call_game_state_api(["sync_social_online_profile"], [])
		"delete_profile":
			dispatched = _call_game_state_api(["delete_social_online_profile"], [])
		"disable":
			dispatched = _call_game_state_api(["disable_social_online"], [])
		"info":
			_show_online_profile_popup(key)
			return true
		_:
			dispatched = false
	if dispatched:
		_load_online_snapshot_from_game_state()
		var status := str(_online_state.get("status_message", _online_state.get("last_status", "Online social updated."))).strip_edges()
		if status != "":
			_set_action_message(status, "info")
	else:
		_set_action_message("GameState online social API missing for %s." % verb, "warn")
	_render_active_tab()
	return dispatched


func _maybe_auto_refresh_online_tab() -> void:
	if _online_text_entry_has_focus():
		return
	var state := _root_game_state()
	if state == null or not state.has_method("maybe_refresh_social_online_on_tab_open"):
		return
	var result_variant: Variant = state.call("maybe_refresh_social_online_on_tab_open")
	if typeof(result_variant) != TYPE_DICTIONARY:
		return
	var result := result_variant as Dictionary
	_load_online_snapshot_from_game_state()
	if not bool(result.get("ok", true)):
		_apply_action_result(result, "maybe_refresh_social_online_on_tab_open")
		return
	var message := str(result.get("message", result.get("status", ""))).strip_edges()
	if message.begins_with("Refreshing"):
		_set_action_message(message, "info")


func _ensure_online_auto_refresh_timer() -> void:
	if _online_auto_refresh_timer != null and is_instance_valid(_online_auto_refresh_timer):
		return
	_online_auto_refresh_timer = Timer.new()
	_online_auto_refresh_timer.name = "OnlineAutoRefreshTimer"
	_online_auto_refresh_timer.wait_time = ONLINE_AUTO_REFRESH_VISIBLE_SECONDS
	_online_auto_refresh_timer.one_shot = false
	_online_auto_refresh_timer.autostart = false
	add_child(_online_auto_refresh_timer)
	_online_auto_refresh_timer.timeout.connect(_on_online_auto_refresh_timer_timeout)


func _update_online_auto_refresh_timer() -> void:
	_ensure_online_auto_refresh_timer()
	var should_run := _active_tab == "online" and _online_enabled() and _online_configured() and _online_auto_refresh_enabled and not _online_text_entry_has_focus()
	if should_run:
		if _online_auto_refresh_timer.is_stopped():
			_online_auto_refresh_timer.start()
	else:
		_online_auto_refresh_timer.stop()


func _on_online_auto_refresh_timer_timeout() -> void:
	if _online_text_entry_has_focus():
		return
	if _active_tab != "online" or not _online_enabled() or not _online_configured() or not _online_auto_refresh_enabled:
		_update_online_auto_refresh_timer()
		return
	_maybe_auto_refresh_online_tab()


func _call_game_state_api(method_names: Array, args: Array) -> bool:
	var state := _root_game_state()
	if state == null:
		return false
	for method_value: Variant in method_names:
		var method_name := str(method_value)
		if not state.has_method(method_name):
			continue
		if not _method_accepts_arg_count(state, method_name, args.size()):
			continue
		var result: Variant = state.callv(method_name, args)
		_apply_action_result(result, method_name)
		return true
	return false


func _method_accepts_arg_count(target: Object, method_name: String, arg_count: int) -> bool:
	for method_info: Dictionary in target.get_method_list():
		if str(method_info.get("name", "")) != method_name:
			continue
		var args_variant: Variant = method_info.get("args", [])
		if args_variant is Array:
			var total_args := (args_variant as Array).size()
			var default_args_variant: Variant = method_info.get("default_args", [])
			var default_args := (default_args_variant as Array).size() if default_args_variant is Array else 0
			var required_args := maxi(total_args - default_args, 0)
			return arg_count >= required_args and arg_count <= total_args
		return true
	return true


func _apply_action_result(result: Variant, method_name: String) -> void:
	if typeof(result) == TYPE_DICTIONARY:
		var result_dict := result as Dictionary
		for key in ["last_action", "message", "body", "status"]:
			if str(result_dict.get(key, "")).strip_edges() != "":
				var ok := bool(result_dict.get("ok", true))
				var already := bool(result_dict.get("already_claimed", result_dict.get("already_sent", false)))
				_set_action_message(_friendly_action_message(str(result_dict.get(key, ""))), "warn" if already or not ok else "success")
				return
	_set_action_message("GameState API %s applied." % method_name, "success")


func _friendly_action_message(raw_message: String) -> String:
	var text := raw_message.strip_edges()
	if text.contains("Friends::likeAll"):
		return _sentence_case(text.replace("Friends::likeAll simulated:", "").strip_edges())
	if text.contains("Friends::like simulated"):
		return text.replace("Friends::like simulated", "Heart sent")
	if text.contains("Board::setRead + Gift"):
		return "Board gift claimed. Friend point added."
	if text.contains("Board::setRead"):
		return "Board message marked read."
	if text.contains("Accept::friend_"):
		return text.replace("Accept::friend_ simulated:", "Invite accepted:")
	if text.contains("Accept::deny"):
		return text.replace("Accept::deny simulated", "Invite denied")
	if text.contains("Invite::friend_ skipped"):
		return text.replace("Invite::friend_ skipped:", "Invite already sent:")
	if text.contains("Invite::friend_ simulated"):
		return text.replace("Invite::friend_ simulated", "Invite sent")
	if text.contains("Friends::getCodeFriendReward"):
		return "Code reward claimed. Duplicate-safe grant applied."
	return text


func _sentence_case(text: String) -> String:
	if text == "":
		return text
	return text.substr(0, 1).to_upper() + text.substr(1)


func _set_action_message(message: String, kind := "info") -> void:
	_last_action = message
	_toast_kind = kind


func _toast_style() -> StyleBoxFlat:
	var border := COLOR_BLUE
	var fill := Color(0.08, 0.095, 0.12, 0.98)
	match _toast_kind:
		"success":
			border = COLOR_GREEN
			fill = Color(0.06, 0.12, 0.08, 0.98)
		"warn":
			border = COLOR_WARN
			fill = Color(0.13, 0.09, 0.045, 0.98)
		"error":
			border = COLOR_RED
			fill = Color(0.14, 0.055, 0.05, 0.98)
		_:
			border = COLOR_BLUE
	return _style(fill, border, 2)


func _mark_board_read(msg_id: String, claim_gift: bool) -> void:
	var row := _find_row("board_messages", "msgId", msg_id)
	if row.is_empty():
		_set_action_message("Board message %s is missing." % msg_id, "warn")
		return
	row["read"] = true
	if claim_gift and not (_state.get("claimed_gifts", []) as Array).has(msg_id):
		(_state.get("claimed_gifts", []) as Array).append(msg_id)
		var player: Dictionary = _state.get("player", {})
		player["friend_point"] = _safe_int(player.get("friend_point", 0)) + 1
		_set_action_message("Board gift claimed. Friend point added.", "success")
	else:
		_set_action_message("Board message marked read.", "success")


func _like_friend(friend_code: String) -> void:
	var row := _find_row("friends", "frCode", friend_code)
	if row.is_empty() or str(row.get("status", "active")) == "removed":
		_set_action_message("Friend %s is missing or removed." % friend_code, "warn")
		return
	if bool(row.get("didUseLike", false)):
		_set_action_message("Friends::like skipped: %s already received today's heart." % friend_code, "warn")
		return
	row["didUseLike"] = true
	var player: Dictionary = _state.get("player", {})
	player["friend_point"] = _safe_int(player.get("friend_point", 0)) + 1
	_set_action_message("Heart sent to %s." % friend_code, "success")


func _remove_friend(friend_code: String) -> void:
	var row := _find_row("friends", "frCode", friend_code)
	if row.is_empty():
		_set_action_message("Friend %s not found." % friend_code, "warn")
		return
	row["status"] = "removed"
	if _selected_friend_code == friend_code:
		_selected_friend_code = _first_active_friend_code()
	_set_action_message("Removed %s from the local friend list." % friend_code, "success")


func _accept_invite(friend_code: String) -> void:
	var row := _pop_row("incoming_requests", "frCode", friend_code)
	if row.is_empty():
		_set_action_message("Incoming request %s not found." % friend_code, "warn")
		return
	var friend := {
		"frCode": str(row.get("frCode", "")),
		"key": str(row.get("frCode", "")),
		"nick": str(row.get("nick", "Friend")),
		"level": _safe_int(row.get("level", 1)),
		"didUseLike": false,
		"battleWin": 0,
		"battleLose": 0,
		"battleForce": 1000 + _safe_int(row.get("level", 1)) * 120,
		"didHelpQuest": false,
		"loginTime": "just now",
		"guildKey": "",
		"guildName": "",
		"slot": [_safe_int(row.get("leaderCard", 0))],
		"status": "active",
	}
	(_state.get("friends", []) as Array).append(friend)
	_selected_friend_code = str(friend.get("frCode", ""))
	_set_action_message("Invite accepted: %s joined the local friend list." % friend_code, "success")


func _deny_invite(friend_code: String) -> void:
	var row := _pop_row("incoming_requests", "frCode", friend_code)
	_set_action_message("Invite denied for %s." % friend_code if not row.is_empty() else "Incoming request %s not found." % friend_code, "success" if not row.is_empty() else "warn")


func _send_invite(friend_code: String) -> void:
	var row := _find_row("invite_candidates", "frCode", friend_code)
	if row.is_empty():
		_set_action_message("Invite candidate %s not found." % friend_code, "warn")
		return
	if str(row.get("status", "")) == "sent":
		_set_action_message("Invite already sent to %s." % friend_code, "warn")
		return
	row["status"] = "sent"
	_set_action_message("Invite sent to %s." % friend_code, "success")


func _claim_code_reward(reward_id: String) -> void:
	var row := _find_row("code_rewards", "rewardId", reward_id)
	if row.is_empty():
		_set_action_message("Code reward %s not found." % reward_id, "warn")
		return
	if bool(row.get("received", false)):
		_set_action_message("Reward %s already claimed; no duplicate grant." % reward_id, "warn")
		return
	if not bool(row.get("clear", false)):
		_set_action_message("Reward %s locked until more code friends are counted." % reward_id, "warn")
		return
	row["received"] = true
	var player: Dictionary = _state.get("player", {})
	player["friend_point"] = _safe_int(player.get("friend_point", 0)) + 10
	_set_action_message("Code reward claimed. Duplicate-safe grant applied.", "success")


func _tab_button(tab_id: String) -> TextureButton:
	var action := "tab:%s" % tab_id
	var button := TextureButton.new()
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(0.0, 54.0)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.texture_normal = _frame_texture("common", "topic_tab1d4.png")
	button.texture_hover = _frame_texture("common", "topic_tab1d4_selected.png")
	button.texture_pressed = _frame_texture("common", "topic_tab1d4_selected.png")
	button.set_meta("action", action)
	button.set_meta("social_friends_action", action)
	button.set_meta("social_friends_tab", tab_id)
	button.set_meta("social_friends_no_zoom_tab", true)
	button.pressed.connect(Callable(self, "_handle_action").bind(action))

	var label := _label(str(TAB_NAMES.get(tab_id, tab_id.to_upper())), 15, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	label.name = "Text"
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.offset_left = 2.0
	label.offset_top = 6.0
	label.offset_right = -2.0
	label.offset_bottom = -4.0
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_outline_color", Color(0.13, 0.065, 0.02, 0.95))
	label.add_theme_constant_override("outline_size", 2)
	button.add_child(label)
	_ensure_tab_heart_badge_nodes(button)
	return button


func _ensure_tab_heart_badge_nodes(button: TextureButton) -> void:
	if button == null:
		return
	var badge_bg := button.get_node_or_null("HeartBadgeBg") as ColorRect
	if badge_bg == null:
		badge_bg = ColorRect.new()
		badge_bg.name = "HeartBadgeBg"
		button.add_child(badge_bg)
	badge_bg.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	badge_bg.offset_left = -44.0
	badge_bg.offset_top = 4.0
	badge_bg.offset_right = -8.0
	badge_bg.offset_bottom = 26.0
	badge_bg.color = Color(0.83, 0.19, 0.18, 0.95)
	badge_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_bg.z_index = 8
	badge_bg.set_meta("social_friends_tab_badge_bg", true)

	var badge := button.get_node_or_null("HeartBadge") as Label
	if badge == null:
		badge = Label.new()
		badge.name = "HeartBadge"
		button.add_child(badge)
	badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	badge.offset_left = -42.0
	badge.offset_top = 3.0
	badge.offset_right = -10.0
	badge.offset_bottom = 27.0
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.clip_text = true
	badge.autowrap_mode = TextServer.AUTOWRAP_OFF
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_theme_font_override("font", DISPLAY_FONT)
	badge.add_theme_font_size_override("font_size", 12)
	badge.add_theme_color_override("font_color", Color(1.0, 0.96, 0.92, 1.0))
	badge.add_theme_color_override("font_outline_color", Color(0.18, 0.03, 0.025, 0.95))
	badge.add_theme_constant_override("outline_size", 1)
	badge.z_index = 9
	badge.set_meta("social_friends_tab_badge", true)


func _refresh_tab_heart_badge(button: TextureButton, tab_id: String) -> void:
	if button == null:
		return
	_ensure_tab_heart_badge_nodes(button)
	var count := _count_like_available() if tab_id == "friends" else 0
	var visible := count > 0
	var badge_bg := button.get_node_or_null("HeartBadgeBg") as CanvasItem
	if badge_bg != null:
		badge_bg.visible = visible
	var badge := button.get_node_or_null("HeartBadge") as Label
	if badge != null:
		badge.visible = visible
		badge.text = "99+" if count > 99 else str(count)
		badge.set_meta("social_friends_tab_badge_count", count)
	button.tooltip_text = "Hearts ready %d" % count if tab_id == "friends" else ""


func _button(text: String, action: String, disabled := false) -> Button:
	var button := Button.new()
	button.text = text
	button.disabled = disabled
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(84.0, 44.0)
	button.set_meta("action", action)
	button.set_meta("social_friends_action", action)
	_apply_og_button_frame(button, _button_color_for_action(text, action))
	button.add_theme_color_override("font_color", COLOR_TEXT)
	button.add_theme_color_override("font_disabled_color", COLOR_MUTED)
	button.add_theme_color_override("font_outline_color", Color(0.12, 0.07, 0.02, 0.92))
	button.add_theme_constant_override("outline_size", 2)
	button.add_theme_font_size_override("font_size", 14)
	button.pressed.connect(Callable(self, "_handle_action").bind(action))
	return button


func _label(text: String, size_value: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.custom_minimum_size = Vector2(0.0, maxf(float(size_value) + 8.0, 22.0))
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", size_value)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.clip_text = true
	return label


func _chip(text: String) -> PanelContainer:
	var chip := _panel("Chip", Color(0.065, 0.078, 0.10, 0.98))
	chip.custom_minimum_size = Vector2(0.0, 34.0)
	var label := _label(text, 13, COLOR_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	chip.add_child(label)
	return chip


func _panel(node_name: String, color: Color, frame_key := "") -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = node_name
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var key := frame_key if frame_key.strip_edges() != "" else node_name
	if not _apply_og_panel_frame(panel, key):
		panel.add_theme_stylebox_override("panel", _style(color, COLOR_STROKE, 1))
	return panel


func _style(color: Color, border: Color, width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.border_width_left = width
	style.border_width_right = width
	style.border_width_top = width
	style.border_width_bottom = width
	style.corner_radius_top_left = 4
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_left = 4
	style.corner_radius_bottom_right = 4
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style


func _apply_og_panel_frame(panel: PanelContainer, frame_key: String) -> bool:
	var config := _as_dictionary(OG_PANEL_FRAMES.get(frame_key, OG_PANEL_FRAMES.get(panel.name, {})))
	if config.is_empty():
		return false
	var style := _og_stylebox(str(config.get("set", "common")), str(config.get("frame", "box_glass1.png")), config.get("margin", Vector4(24, 24, 24, 24)), config.get("content", Vector4(10, 8, 10, 8)))
	if style == null:
		return false
	panel.add_theme_stylebox_override("panel", style)
	panel.set_meta("social_friends_og_panel", true)
	panel.set_meta("frame_set", str(config.get("set", "")))
	panel.set_meta("frame_name", str(config.get("frame", "")))
	return true


func _apply_status_panel_style() -> void:
	if _status_panel == null:
		return
	if _toast_kind == "info":
		_apply_og_panel_frame(_status_panel, "StatusPanel")
		return
	_status_panel.add_theme_stylebox_override("panel", _toast_style())


func _apply_og_button_frame(button: Button, color_name: String) -> void:
	var normal := "button_%s.png" % color_name
	var pressed := "button_%s_down.png" % color_name
	button.add_theme_stylebox_override("normal", _og_stylebox("common", normal, Vector4(22, 20, 22, 20), Vector4(8, 6, 8, 6)))
	button.add_theme_stylebox_override("hover", _og_stylebox("common", pressed, Vector4(22, 20, 22, 20), Vector4(8, 6, 8, 6)))
	button.add_theme_stylebox_override("pressed", _og_stylebox("common", pressed, Vector4(22, 20, 22, 20), Vector4(8, 6, 8, 6)))
	button.add_theme_stylebox_override("disabled", _og_stylebox("common", "button_disable.png", Vector4(22, 20, 22, 20), Vector4(8, 6, 8, 6)))
	button.set_meta("social_friends_og_button", true)
	button.set_meta("frame_set_normal", "common")
	button.set_meta("frame_normal", normal)
	button.set_meta("frame_set_pressed", "common")
	button.set_meta("frame_pressed", pressed)
	button.set_meta("frame_set_disabled", "common")
	button.set_meta("frame_disabled", "button_disable.png")


func _button_color_for_action(text: String, action: String) -> String:
	var upper_text := text.strip_edges().to_upper()
	if action.begins_with("online_disable") or upper_text == "DISABLE ONLINE" or action.begins_with("online_remove") or action.begins_with("online_delete"):
		return "red"
	if action.begins_with("online_like") or upper_text == "ENABLE ONLINE" or upper_text == "SEND INVITE" or upper_text == "LINK ACCOUNT":
		return "green"
	if action.begins_with("online_"):
		return "blue"
	if action == "friend_like_all" or action == "friend_popup_close":
		return "red"
	if upper_text == "HEART" or upper_text == "READY" or action.begins_with("friend_like:"):
		return "green"
	if upper_text == "INFO" or upper_text == "RESET INFO" or action == "social_daily_info":
		return "blue"
	if upper_text == "SENT" or upper_text == "OK":
		return "blue"
	return "blue"


func _og_frame_marker(node_name: String, frame_set: String, frame_name: String) -> TextureRect:
	var rect := TextureRect.new()
	rect.name = node_name
	rect.texture = _frame_texture(frame_set, frame_name)
	rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_meta("social_friends_og_art", true)
	rect.set_meta("frame_set", frame_set)
	rect.set_meta("frame_name", frame_name)
	return rect


func _og_stylebox(frame_set: String, frame_name: String, margins: Variant, content_margins: Variant) -> StyleBoxTexture:
	var texture := _frame_texture(frame_set, frame_name)
	if texture == null:
		return null
	var style := StyleBoxTexture.new()
	style.texture = texture
	var patch := _vector4_value(margins, Vector4(20, 20, 20, 20))
	style.texture_margin_left = patch.x
	style.texture_margin_top = patch.y
	style.texture_margin_right = patch.z
	style.texture_margin_bottom = patch.w
	var content := _vector4_value(content_margins, Vector4(8, 8, 8, 8))
	style.content_margin_left = content.x
	style.content_margin_top = content.y
	style.content_margin_right = content.z
	style.content_margin_bottom = content.w
	style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	return style


func _vector4_value(value: Variant, fallback: Vector4) -> Vector4:
	return value if value is Vector4 else fallback


func _update_tab_buttons() -> void:
	for tab_id: String in _tab_buttons.keys():
		var button := _tab_buttons.get(tab_id) as TextureButton
		if button == null:
			continue
		button.scale = Vector2.ONE
		button.pivot_offset = Vector2.ZERO
		var label := button.get_node_or_null("Text") as Label
		if tab_id == _active_tab:
			button.texture_normal = _frame_texture("common", "topic_tab1d4_selected.png")
			button.texture_hover = button.texture_normal
			button.texture_pressed = button.texture_normal
			button.modulate = Color.WHITE
			if label != null:
				label.add_theme_color_override("font_color", COLOR_GOLD)
		else:
			button.texture_normal = _frame_texture("common", "topic_tab1d4.png")
			button.texture_hover = _frame_texture("common", "topic_tab1d4_selected.png")
			button.texture_pressed = _frame_texture("common", "topic_tab1d4_selected.png")
			button.modulate = Color(0.96, 0.96, 0.96, 1.0)
			if label != null:
				label.add_theme_color_override("font_color", COLOR_TEXT)
		_refresh_tab_heart_badge(button, tab_id)


func _load_frame_sets() -> void:
	for frame_set: String in ATLAS_PATHS.keys():
		var texture := load(str(ATLAS_PATHS[frame_set])) as Texture2D
		if texture != null:
			_atlas_images[frame_set] = texture.get_image()
	for frame_set: String in FRAME_JSON_PATHS.keys():
		_frame_sets[frame_set] = _read_frame_set(str(FRAME_JSON_PATHS[frame_set]))


func _read_frame_set(path: String) -> Dictionary:
	var raw_text := FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(raw_text)
	var result := {}
	if typeof(data) != TYPE_DICTIONARY:
		return result
	for entry: Variant in data.get("sprites", []):
		if typeof(entry) == TYPE_DICTIONARY:
			var sprite_name := str((entry as Dictionary).get("sprite_name", ""))
			if sprite_name != "":
				result[sprite_name] = entry
	return result


func _frame_texture(frame_set: String, sprite_name: String) -> Texture2D:
	var cache_key := "%s:%s" % [frame_set, sprite_name]
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key]
	var frame_data: Dictionary = _frame_sets.get(frame_set, {}).get(sprite_name, {})
	if frame_data.is_empty():
		_texture_cache[cache_key] = _blank_texture
		return _blank_texture
	var texture := _texture_from_frame_data(frame_set, frame_data)
	_texture_cache[cache_key] = texture
	return texture


func _texture_from_frame_data(frame_set: String, frame_data: Dictionary) -> Texture2D:
	var rect: Dictionary = frame_data.get("rect", {})
	var source_color_rect: Dictionary = frame_data.get("source_color_rect", {})
	var crop_width := _safe_int(rect.get("w", 0))
	var crop_height := _safe_int(rect.get("h", 0))
	var rotated := bool(frame_data.get("rotated", false))
	if rotated:
		if source_color_rect.is_empty():
			crop_width = _safe_int(rect.get("h", 0))
			crop_height = _safe_int(rect.get("w", 0))
		else:
			crop_width = _safe_int(source_color_rect.get("h", 0))
			crop_height = _safe_int(source_color_rect.get("w", 0))
	var atlas_image: Image = _atlas_images.get(frame_set)
	if atlas_image == null or crop_width <= 0 or crop_height <= 0:
		return _blank_texture
	var cropped := atlas_image.get_region(Rect2i(_safe_int(rect.get("x", 0)), _safe_int(rect.get("y", 0)), crop_width, crop_height))
	var final_image: Image = _rotate_image_ccw(cropped) if rotated else cropped
	var original_size: Dictionary = frame_data.get("original_size", {})
	if not original_size.is_empty():
		var target_width := _safe_int(original_size.get("w", final_image.get_width()))
		var target_height := _safe_int(original_size.get("h", final_image.get_height()))
		var paste_x := _safe_int(source_color_rect.get("x", 0))
		var paste_y := _safe_int(source_color_rect.get("y", 0))
		if target_width != final_image.get_width() or target_height != final_image.get_height() or paste_x != 0 or paste_y != 0:
			var padded := Image.create(target_width, target_height, false, Image.FORMAT_RGBA8)
			padded.fill(Color(0.0, 0.0, 0.0, 0.0))
			padded.blit_rect(final_image, Rect2i(0, 0, final_image.get_width(), final_image.get_height()), Vector2i(paste_x, paste_y))
			final_image = padded
	return ImageTexture.create_from_image(final_image)


func _rotate_image_ccw(image: Image) -> Image:
	var rotated := Image.create(image.get_height(), image.get_width(), false, Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			rotated.set_pixel(y, image.get_width() - 1 - x, image.get_pixel(x, y))
	return rotated


func _make_blank_texture() -> Texture2D:
	var image := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	return ImageTexture.create_from_image(image)


func _apply_fonts_recursive(node: Node) -> void:
	if node is Control:
		(node as Control).add_theme_font_override("font", DISPLAY_FONT)
	for child: Node in node.get_children():
		_apply_fonts_recursive(child)


func _state_array(key: String) -> Array:
	var value: Variant = _state.get(key, [])
	return value as Array if value is Array else []


func _find_row(array_key: String, id_key: String, id_value: String) -> Dictionary:
	for row_value: Variant in _state_array(array_key):
		if row_value is Dictionary:
			var row := row_value as Dictionary
			if str(row.get(id_key, "")) == id_value:
				return row
			if _safe_int(row.get(id_key, -999999)) == _safe_int(id_value):
				return row
	return {}


func _pop_row(array_key: String, id_key: String, id_value: String) -> Dictionary:
	var rows := _state_array(array_key)
	for index in range(rows.size()):
		var row_value: Variant = rows[index]
		if row_value is Dictionary:
			var row := row_value as Dictionary
			if str(row.get(id_key, "")) == id_value:
				rows.remove_at(index)
				return row
	return {}


func _first_active_friend_code() -> String:
	for friend_value: Variant in _state_array("friends"):
		if friend_value is Dictionary:
			var friend := friend_value as Dictionary
			if str(friend.get("status", "active")) == "active":
				return str(friend.get("frCode", ""))
	return ""


func _sorted_active_friend_rows() -> Array:
	var rows: Array = []
	for friend_value: Variant in _state_array("friends"):
		var friend := _as_dictionary(friend_value)
		if friend.is_empty() or str(friend.get("status", "active")) != "active":
			continue
		rows.append(friend)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var a_ready := not bool(a.get("didUseLike", false))
		var b_ready := not bool(b.get("didUseLike", false))
		if a_ready != b_ready:
			return a_ready
		var a_force := _safe_int(a.get("battleForce", 0), 0)
		var b_force := _safe_int(b.get("battleForce", 0), 0)
		if a_force != b_force:
			return a_force > b_force
		return str(a.get("nick", "")).nocasecmp_to(str(b.get("nick", ""))) < 0
	)
	return rows


func _count_active_friends() -> int:
	var count := 0
	for friend_value: Variant in _state_array("friends"):
		if friend_value is Dictionary and str((friend_value as Dictionary).get("status", "active")) == "active":
			count += 1
	return count


func _count_like_available() -> int:
	var count := 0
	for friend_value: Variant in _state_array("friends"):
		if friend_value is Dictionary:
			var friend := friend_value as Dictionary
			if str(friend.get("status", "active")) == "active" and not bool(friend.get("didUseLike", false)):
				count += 1
	return count


func _count_unread_board() -> int:
	var count := 0
	for message_value: Variant in _state_array("board_messages"):
		if message_value is Dictionary and not bool((message_value as Dictionary).get("read", false)):
			count += 1
	return count


func _count_claimable_gifts() -> int:
	var count := 0
	for message_value: Variant in _state_array("board_messages"):
		if message_value is Dictionary:
			var message := message_value as Dictionary
			if bool(message.get("gift_claimable", false)) and not bool(message.get("read", false)):
				count += 1
	return count


func _safe_int(value: Variant, fallback := 0) -> int:
	if value is int:
		return value
	if value is float:
		return int(value)
	if value is bool:
		return 1 if value else 0
	var text := str(value)
	return text.to_int() if text.is_valid_int() else fallback


func _safe_bool(value: Variant, fallback := false) -> bool:
	if value is bool:
		return value
	if value is int or value is float:
		return float(value) != 0.0
	if value is String or value is StringName:
		var lowered := str(value).strip_edges().to_lower()
		if lowered in ["1", "true", "yes", "on"]:
			return true
		if lowered in ["0", "false", "no", "off", ""]:
			return false
	return fallback


func _online_enabled() -> bool:
	return bool(_online_state.get("enabled", false))


func _online_configured() -> bool:
	return bool(_online_state.get("configured", false))


func _online_needs_link() -> bool:
	return bool(_online_state.get("needs_link", false))


func _online_loading() -> bool:
	return bool(_online_state.get("loading", false))


func _online_array(key: String) -> Array:
	var value: Variant = _online_state.get(key, [])
	return value if value is Array else []


func _online_ready_heart_count(state: Dictionary) -> int:
	var count := 0
	var rows: Array = state.get("friends", []) if state.get("friends", []) is Array else []
	for row_value: Variant in rows:
		var row := _as_dictionary(row_value)
		if not bool(row.get("didUseLike", false)):
			count += 1
	return count


func _online_status_chip_text() -> String:
	if _online_loading():
		return "Syncing"
	if _online_needs_link():
		return "Needs Link"
	var status := str(_online_state.get("last_status", "")).strip_edges().to_lower()
	match status:
		"online":
			return "Online Enabled"
		"error":
			return "Cached"
		"disabled":
			return "Disabled"
	return "Online Enabled" if _online_enabled() else "Offline Mode"


func _online_last_sync_text() -> String:
	var sync_unix := _safe_int(_online_state.get("last_sync_unix", 0), 0)
	if sync_unix <= 0:
		return "never"
	var age := maxi(int(Time.get_unix_time_from_system()) - sync_unix, 0)
	if age < 60:
		return "now"
	if age < 3600:
		return "%dm" % int(age / 60)
	if age < 86400:
		return "%dh" % int(age / 3600)
	return "%dd" % int(age / 86400)


func _online_input_hint_text() -> String:
	var code := _online_invite_code.strip_edges()
	if code == "":
		return "Enter another player's online friend code."
	var player := _as_dictionary(_online_state.get("player", {}))
	var self_code := str(_online_state.get("online_friend_code", player.get("friend_code", ""))).strip_edges()
	if code.to_upper() == self_code.to_upper() and self_code != "":
		return "You cannot invite your own online friend code."
	return "Ready to send invite to %s." % code


func _online_public_friend_code() -> String:
	var player := _as_dictionary(_online_state.get("player", {}))
	return str(_online_state.get("online_friend_code", player.get("friend_code", player.get("frCode", "")))).strip_edges()


func _on_online_code_input_changed(text: String) -> void:
	_online_invite_code = _normalize_friend_code_text(text)
	_update_online_invite_entry_state()


func _on_online_transfer_input_changed(text: String) -> void:
	_online_transfer_code = _normalize_transfer_code_text(text)


func _connect_online_text_input(input: LineEdit, input_kind: String) -> void:
	if input == null:
		return
	input.mouse_filter = Control.MOUSE_FILTER_STOP
	input.focus_mode = Control.FOCUS_CLICK
	var focus_in := Callable(self, "_on_online_text_input_focus_entered").bind(input_kind)
	if not input.focus_entered.is_connected(focus_in):
		input.focus_entered.connect(focus_in)
	var focus_out := Callable(self, "_on_online_text_input_focus_exited").bind(input_kind)
	if not input.focus_exited.is_connected(focus_out):
		input.focus_exited.connect(focus_out)


func _on_online_text_input_focus_entered(_input_kind: String) -> void:
	_online_text_input_active = true
	_update_online_auto_refresh_timer()


func _on_online_text_input_focus_exited(_input_kind: String) -> void:
	call_deferred("_finish_online_text_input_focus")


func _finish_online_text_input_focus() -> void:
	if _online_code_input != null and is_instance_valid(_online_code_input) and _online_code_input.has_focus():
		return
	if _online_transfer_input != null and is_instance_valid(_online_transfer_input) and _online_transfer_input.has_focus():
		return
	_online_text_input_active = false
	_update_online_auto_refresh_timer()
	if _online_deferred_rerender_after_text_input and _active_tab == "online":
		_online_deferred_rerender_after_text_input = false
		_render_active_tab()


func _online_text_entry_has_focus() -> bool:
	if _online_text_input_active:
		return true
	if _online_code_input != null and is_instance_valid(_online_code_input) and _online_code_input.has_focus():
		return true
	if _online_transfer_input != null and is_instance_valid(_online_transfer_input) and _online_transfer_input.has_focus():
		return true
	return false


func _update_online_invite_entry_state() -> void:
	if _online_invite_send_button != null and is_instance_valid(_online_invite_send_button):
		_online_invite_send_button.disabled = _online_invite_code.strip_edges() == "" or _online_loading()
	if _online_invite_hint_label != null and is_instance_valid(_online_invite_hint_label):
		_online_invite_hint_label.text = _online_input_hint_text()


func _normalize_friend_code_text(text: String) -> String:
	var compact := text.strip_edges().to_upper()
	var filtered := ""
	for index in range(compact.length()):
		var ch := compact.substr(index, 1)
		if (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9"):
			filtered += ch
	if filtered.begins_with("SS") and filtered.length() > 2:
		return "SS-%s" % filtered.substr(2)
	return filtered


func _normalize_transfer_code_text(text: String) -> String:
	var compact := text.strip_edges().to_upper()
	var filtered := ""
	for index in range(compact.length()):
		var ch := compact.substr(index, 1)
		if (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9"):
			filtered += ch
	if filtered.begins_with("TR") and filtered.length() > 2:
		var body := filtered.substr(2)
		if body.length() >= 8:
			return "TR-%s-%s" % [body.substr(0, 4), body.substr(4, 4)]
	if filtered.length() == 8:
		return "TR-%s-%s" % [filtered.substr(0, 4), filtered.substr(4, 4)]
	return filtered


func _array_to_csv(value: Variant) -> String:
	if not (value is Array):
		return ""
	var pieces: Array[String] = []
	for entry: Variant in value:
		pieces.append(str(entry))
	return ", ".join(pieces)
