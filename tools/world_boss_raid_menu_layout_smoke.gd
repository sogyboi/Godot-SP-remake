extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")

const VIEWPORT_SIZE := Vector2i(640, 1136)
const TEST_DISABLE_SAVE_META := "codex_disable_persistence"
const TEST_ONLINE_SOCIAL_MOCK_META := "codex_mock_online_social"
const MODES := ["worldboss", "raid", "bossraid"]

const ROOT_NAMES := [
	"WorldBossRaidProductionRoot",
	"WorldBossRaidRoot",
	"WorldbossRaidRoot",
	"RecoveredLayout",
]

const ROLE_NAMES := {
	"hero_panel": [
		"BossHeroPanel",
		"HeroPanel",
		"WorldBossHeroPanel",
		"WorldBossRaidHeroPanel",
		"NativeWorldBossHero",
	],
	"claim_panel": [
		"WorldBossClaimPanel",
		"ClaimPanel",
		"RewardClaimPanel",
		"RewardPanel",
	],
	"ranking_strip": [
		"RankingStrip",
		"RankStrip",
		"RankingPanel",
		"RankingPreviewPanel",
		"LiveRankingStrip",
	],
	"state_label": [
		"StateLabel",
		"StatusLabel",
		"Status",
		"TimerLabel",
		"AttemptLabel",
		"AttemptsLabel",
		"HpLabel",
		"Hp",
		"RankLabel",
		"Rank",
	],
}

const MODE_PANEL_NAMES := {
	"worldboss": [
		"WorldBossPanel",
		"WorldbossPanel",
		"WorldBossModePanel",
		"WorldBossDetailPanel",
	],
	"raid": [
		"RaidPanel",
		"RaidModePanel",
		"RaidDetailPanel",
		"RaidKeyPanel",
	],
	"bossraid": [
		"BossRaidPanel",
		"BossraidPanel",
		"BossRaidModePanel",
		"BossRaidDetailPanel",
		"BossRaidFriendPanel",
		"FriendList",
	],
}

var _failures: Array[String] = []
var _created_game_state := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(VIEWPORT_SIZE)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_size = VIEWPORT_SIZE
	root.size = VIEWPORT_SIZE

	var game_state := _get_or_create_game_state()
	_prepare_profile(game_state)
	var menu := MainMenuScene.instantiate()
	root.add_child(menu)
	await _settle_frames(16)
	_open_worldboss_menu(menu)
	await _settle_frames(6)
	if menu.has_method("_refresh_worldboss_raid_menu"):
		menu.call("_refresh_worldboss_raid_menu")
	await _settle_frames(3)

	var production_root := _production_root(menu)
	_expect(production_root != null and _is_visible(production_root), "WorldBoss/Raid production root exists and is visible")
	if production_root != null:
		_check_shared_layout(production_root, menu)
		for mode_id in MODES:
			await _select_mode(menu, game_state, str(mode_id))
			production_root = _production_root(menu)
			if production_root != null:
				_check_mode_layout(production_root, str(mode_id))
		await _check_result_claim_and_disabled_states(menu, game_state)
		_check_no_obvious_dead_space(production_root, menu)

	if is_instance_valid(menu):
		menu.queue_free()
	if _created_game_state and is_instance_valid(game_state):
		game_state.queue_free()
	await _settle_frames(4)

	if _failures.is_empty():
		print("WORLD_BOSS_RAID_MENU_LAYOUT_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error("FAIL: %s" % failure)
	print("WORLD_BOSS_RAID_MENU_LAYOUT_SMOKE_FAIL")
	quit(1)


func _get_or_create_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.set_meta(TEST_DISABLE_SAVE_META, true)
		existing.set_meta(TEST_ONLINE_SOCIAL_MOCK_META, true)
		_reset_to_starter_state(existing)
		return existing
	var game_state := GameStateScript.new()
	game_state.name = "GameState"
	game_state.set_meta(TEST_DISABLE_SAVE_META, true)
	game_state.set_meta(TEST_ONLINE_SOCIAL_MOCK_META, true)
	root.add_child(game_state)
	_reset_to_starter_state(game_state)
	_created_game_state = true
	return game_state


func _prepare_profile(game_state: Node) -> void:
	if game_state.has_method("complete_profile_setup"):
		game_state.call("complete_profile_setup", "Player", "res://ref/sprites/qb_t_288.png")
	if game_state.has_method("auto_fill_party"):
		game_state.call("auto_fill_party")
	if game_state.has_method("set_bossraid_selected_friend"):
		game_state.call("set_bossraid_selected_friend", "FR-1003")


func _reset_to_starter_state(game_state: Node) -> void:
	if not game_state.has_method("_load_starter_state") or not game_state.has_method("_apply_state_data"):
		return
	var starter: Variant = game_state.call("_load_starter_state")
	if starter is Dictionary:
		game_state.call("_apply_state_data", starter)


func _open_worldboss_menu(menu: Node) -> void:
	if menu.has_method("debug_open_visual_target"):
		menu.call("debug_open_visual_target", "worldboss")
	elif menu.has_method("_show_screen"):
		menu.call("_show_screen", "worldboss", false)
	if menu.has_method("_refresh_worldboss_raid_menu"):
		menu.call("_refresh_worldboss_raid_menu")


func _select_mode(menu: Node, game_state: Node, mode_id: String) -> void:
	if game_state.has_method("set_worldboss_raid_selected_mode"):
		game_state.call("set_worldboss_raid_selected_mode", mode_id)
	if mode_id == "bossraid" and game_state.has_method("set_bossraid_selected_friend"):
		game_state.call("set_bossraid_selected_friend", "FR-1003")
	if menu.has_method("_refresh_worldboss_raid_menu"):
		menu.call("_refresh_worldboss_raid_menu")
	await _settle_frames(3)


func _production_root(menu: Node) -> Control:
	var screen := menu.get_node_or_null("Canvas/ContentLayer/Screens/WorldbossMenu")
	if screen == null:
		screen = menu.find_child("WorldbossMenu", true, false)
	if screen == null:
		screen = menu
	for node_name in ROOT_NAMES:
		var named := screen.find_child(str(node_name), true, false) as Control
		if named != null:
			return named
	var semantic := _find_semantic_node(screen, "production_root", ["WorldBossRaidProductionRoot", "WorldBossRaidRoot", "WorldbossRaidRoot"])
	return semantic as Control


func _check_shared_layout(production_root: Control, menu: Node) -> void:
	var hero := _find_semantic_node(production_root, "hero_panel", ROLE_NAMES["hero_panel"])
	_expect(hero != null and _is_visible(hero), "hero panel exists via node name/group/meta")
	if hero is Control:
		var hero_rect := (hero as Control).get_global_rect()
		_expect(hero_rect.size.x >= 180.0 and hero_rect.size.y >= 96.0, "hero panel is large enough to carry the boss production visual")

	var debug_badge := _find_semantic_node(production_root, "debug_info_badge", ["WorldBossDebugBadge", "DebugInfoBadge", "InfoBadge", "CompactInfoBadge", "StateBadge", "TruthBadge"])
	_expect(debug_badge == null or not _is_visible(debug_badge), "debug/fixture info badge stays hidden from production menu")

	var claim_panel := _find_semantic_node(production_root, "claim_panel", ROLE_NAMES["claim_panel"])
	_expect(claim_panel != null and _is_visible(claim_panel), "reward claim panel exists via node name/group/meta")
	var claim_action := _find_action_prefix_node(production_root, "ui:worldboss_claim:")
	_expect(claim_action != null, "reward claim control exposes ui:worldboss_claim action metadata")

	var ranking_strip := _find_semantic_node(production_root, "ranking_strip", ROLE_NAMES["ranking_strip"])
	_expect(ranking_strip != null and _is_visible(ranking_strip), "ranking strip exists via node name/group/meta")
	var timing_strip := production_root.find_child("WorldBossTimingStrip", true, false) as Control
	if timing_strip == null:
		timing_strip = menu.find_child("WorldBossTimingStrip", true, false) as Control
	_expect(timing_strip != null and _is_visible(timing_strip), "timing/challenge strip fills the lower production area (%s)" % _debug_matching_node_names(menu, "Timing"))
	if timing_strip != null:
		_expect(str(timing_strip.get_meta("truth_boundary", "")).strip_edges() != "", "timing strip carries internal fixture truth-boundary metadata")
		_expect(timing_strip.get_node_or_null("Challenge") != null and timing_strip.get_node_or_null("Window") != null, "timing strip exposes challenge and reset/window labels")
		var challenge := timing_strip.get_node_or_null("Challenge") as Label
		_expect(challenge != null and challenge.text.contains("REC") and challenge.text.contains("FORCE"), "timing strip exposes compact recommended/current force")
		_expect(challenge == null or (not challenge.text.contains("HP") and not challenge.text.contains("ATK")), "timing strip hides raw HP/ATK debug numbers")
	_check_claim_buttons_fit(production_root)

	var state_labels := _state_label_nodes(production_root)
	_expect(state_labels.size() >= 3, "state labels expose at least three live values")
	for mode_id in MODES:
		var tab := _find_action_node(production_root, "ui:worldboss_tab:%s" % str(mode_id))
		_expect(tab != null, "%s tab keeps ui:worldboss_tab action metadata" % str(mode_id))

	var bottom_bar := menu.get_node_or_null("Canvas/BottomBar") as Control
	if bottom_bar != null:
		var max_bottom := _max_interesting_control_bottom(production_root)
		var bottom_top := bottom_bar.get_global_rect().position.y
		_expect(max_bottom <= bottom_top - 4.0, "WorldBoss/Raid layout stays above bottom nav (max %.1f / nav %.1f)" % [max_bottom, bottom_top])


func _check_mode_layout(production_root: Control, mode_id: String) -> void:
	var panel := _find_mode_panel(production_root, mode_id)
	_expect(panel != null and _is_visible(panel), "%s exposes a mode-specific panel via node name/group/meta" % mode_id)
	var action_node := _find_action_node(production_root, "ui:worldboss_attack:%s" % mode_id)
	_expect(action_node != null, "%s panel exposes an attack action node" % mode_id)


func _check_result_claim_and_disabled_states(menu: Node, game_state: Node) -> void:
	_force_worldboss_state(game_state, "worldboss", {
		"attempts": 0,
		"reward_ready": true,
		"result": {
			"mode": "worldboss",
			"label": "Worldboss Win",
			"damage": 12345,
			"block": 44,
			"boss_hp_before": 50000,
			"boss_hp_after": 37655,
			"rank_delta": 3,
			"last_endpoint": "worldboss_attack_end",
			"status": "committed",
		},
	})
	await _select_mode(menu, game_state, "worldboss")
	var production_root := _production_root(menu)
	_expect(production_root != null, "production root remains available after forced result state")
	if production_root == null:
		return
	var result_drawer := _find_semantic_node(production_root, "result_drawer", ["WorldBossResultDrawer", "ResultDrawer", "PostFightResultDrawer"])
	_expect(result_drawer != null and _is_visible(result_drawer), "post-fight result drawer is visible with committed result")
	var claim_node := _find_action_prefix_node(production_root, "ui:worldboss_claim:worldboss")
	_expect(claim_node != null, "claim button exposes ui:worldboss_claim action metadata")
	var attack_node := _find_action_node(production_root, "ui:worldboss_attack:worldboss")
	_expect(attack_node is BaseButton and (attack_node as BaseButton).disabled, "worldboss attack disables when no attempts remain")

	_force_worldboss_state(game_state, "bossraid", {
		"attempts": 1,
		"selected_friend_code": "FR-1003",
		"stale_friend": true,
	})
	await _select_mode(menu, game_state, "bossraid")
	production_root = _production_root(menu)
	if production_root == null:
		return
	var boss_attack := _find_action_node(production_root, "ui:worldboss_attack:bossraid")
	_expect(boss_attack is BaseButton and not (boss_attack as BaseButton).disabled, "bossraid attack stays available when selected helper row is stale")
	var helper_panel := production_root.find_child("BossRaidFriendSelectPanel", true, false)
	_expect(helper_panel != null and _is_visible(helper_panel), "bossraid exposes the Social helper selection panel")
	if helper_panel != null:
		var selected_portrait := helper_panel.find_child("SelectedFriendPortrait", true, false)
		_expect(selected_portrait != null, "bossraid selected Social helper portrait is visible")
		_expect(selected_portrait != null and selected_portrait.has_method("debug_crop_set") and str(selected_portrait.call("debug_crop_set")) == "face", "bossraid selected Social helper portrait uses card face crop")
		var list_portrait := helper_panel.find_child("FriendPortrait0", true, false)
		_expect(list_portrait != null and list_portrait.has_method("debug_crop_set") and str(list_portrait.call("debug_crop_set")) == "face", "bossraid helper picker rows use card face crops")
		_expect(helper_panel.find_child("SelectedSource", true, false) == null, "bossraid selected helper source label is hidden")
		var force_label := helper_panel.find_child("SelectedForce", true, false) as Label
		_expect(force_label != null and force_label.text.to_upper().contains("STALE"), "bossraid selected helper shows stale state before attack")
		var reason_label := helper_panel.find_child("SelectedReason", true, false) as Label
		_expect(reason_label != null and reason_label.text.strip_edges() != "", "bossraid selected helper shows stale/missing reason")


func _check_claim_buttons_fit(production_root: Control) -> void:
	var claim_panel := _find_semantic_node(production_root, "claim_panel", ROLE_NAMES["claim_panel"]) as Control
	_expect(claim_panel != null, "claim panel exists for button fit checks")
	if claim_panel == null:
		return
	for node in _all_nodes(claim_panel):
		if node is not Control or not str(node.name).begins_with("RewardClaim"):
			continue
		var card := node as Control
		var button := card.get_node_or_null("ClaimButton") as TextureButton
		_expect(button != null, "%s has a claim button" % str(card.name))
		if button == null:
			continue
		var card_rect := card.get_global_rect()
		var button_rect := button.get_global_rect()
		_expect(button.ignore_texture_size, "%s claim button scales to its assigned compact rect" % str(card.name))
		_expect(
			button_rect.position.x >= card_rect.position.x - 1.0
			and button_rect.position.y >= card_rect.position.y - 1.0
			and button_rect.end.x <= card_rect.end.x + 1.0
			and button_rect.end.y <= card_rect.end.y + 1.0,
			"%s claim button stays inside reward card" % str(card.name)
		)


func _force_worldboss_state(game_state: Node, mode_id: String, patch: Dictionary) -> void:
	var profile: Dictionary = game_state.get("player_profile") if game_state.get("player_profile") is Dictionary else {}
	var state: Dictionary = profile.get("worldboss_raid_state", {}) if profile.get("worldboss_raid_state", {}) is Dictionary else {}
	state["selected_mode"] = mode_id
	if patch.has("selected_friend_code"):
		state["selected_friend_code"] = str(patch.get("selected_friend_code", ""))
	var attempts_key := "%s_attempts" % mode_id
	if mode_id == "worldboss":
		attempts_key = "worldboss_attempts"
	elif mode_id == "bossraid":
		attempts_key = "bossraid_attempts"
	if patch.has("attempts"):
		state[attempts_key] = int(patch.get("attempts", 0))
	if patch.has("reward_ready"):
		var claims: Dictionary = state.get("reward_claims", {}) if state.get("reward_claims", {}) is Dictionary else {}
		var claim_row: Dictionary = claims.get(mode_id, {}) if claims.get(mode_id, {}) is Dictionary else {}
		claim_row["ready"] = bool(patch.get("reward_ready", false))
		claim_row["claimed"] = false
		claims[mode_id] = claim_row
		state["reward_claims"] = claims
	if patch.has("result"):
		state["result_history"] = [patch.get("result", {})]
	if bool(patch.get("stale_friend", false)):
		var friends: Array = state.get("friend_rows", []) if state.get("friend_rows", []) is Array else []
		for index in range(friends.size()):
			var friend: Dictionary = friends[index] if friends[index] is Dictionary else {}
			if str(friend.get("friend_code", "")) == str(state.get("selected_friend_code", "")):
				friend["stale"] = true
				friend["helper_stale"] = true
				friends[index] = friend
		state["friend_rows"] = friends
	profile["worldboss_raid_state"] = state
	game_state.set("player_profile", profile)


func _check_no_obvious_dead_space(production_root: Control, menu: Node) -> void:
	var root_rect := production_root.get_global_rect()
	var bands := [false, false, false]
	var intervals: Array[Vector2] = []
	for node in _all_nodes(production_root):
		if node is not Control or not _is_visible(node):
			continue
		var control := node as Control
		if control == production_root or _is_background_control(control):
			continue
		var rect := control.get_global_rect()
		if rect.size.x < 36.0 or rect.size.y < 14.0:
			continue
		var local_center_y := rect.get_center().y - root_rect.position.y
		var band_index := clampi(int(floor(local_center_y / maxf(root_rect.size.y, 1.0) * 3.0)), 0, 2)
		bands[band_index] = true
		intervals.append(Vector2(rect.position.y, rect.end.y))

	_expect(bands[0] and bands[1] and bands[2], "layout has visible production content in top, middle, and lower bands")
	intervals.sort_custom(func(first: Vector2, second: Vector2) -> bool: return first.x < second.x)
	var max_gap := 0.0
	var previous_end := root_rect.position.y
	for interval in intervals:
		if interval.x > previous_end:
			max_gap = maxf(max_gap, interval.x - previous_end)
		previous_end = maxf(previous_end, interval.y)
	var lower_target := root_rect.position.y + minf(root_rect.size.y - 110.0, 690.0)
	var bottom_bar := menu.get_node_or_null("Canvas/BottomBar") as Control
	if bottom_bar != null:
		lower_target = minf(lower_target, bottom_bar.get_global_rect().position.y - 130.0)
	_expect(previous_end >= lower_target, "layout uses the lower menu area instead of leaving obvious dead space (bottom %.1f / target %.1f)" % [previous_end, lower_target])
	_expect(max_gap <= 210.0, "layout does not contain an obvious vertical dead-space gap (max %.1f)" % max_gap)


func _find_mode_panel(root_node: Node, mode_id: String) -> Node:
	var names: Array = MODE_PANEL_NAMES.get(mode_id, [])
	for node_name in names:
		var named := root_node.find_child(str(node_name), true, false)
		if named != null:
			return named
	for node in _all_nodes(root_node):
		if not _node_matches_role(node, "mode_panel", ["mode_panel", "modepanel"]):
			continue
		if _node_matches_mode(node, mode_id):
			return node
	for node in _all_nodes(root_node):
		if _node_matches_mode(node, mode_id) and _looks_like_panel(node):
			return node
	return null


func _debug_matching_node_names(root_node: Node, needle: String) -> String:
	var names: Array[String] = []
	var lowered := needle.to_lower()
	for node in _all_nodes(root_node):
		var node_name := str(node.name)
		if node_name.to_lower().contains(lowered):
			names.append(node_name)
	return ", ".join(names)


func _state_label_nodes(root_node: Node) -> Array[Node]:
	var nodes := _find_semantic_nodes(root_node, "state_label", ROLE_NAMES["state_label"])
	for node in _all_nodes(root_node):
		if node is not Label or not _is_visible(node):
			continue
		var label := node as Label
		if label.text.strip_edges() == "":
			continue
		var normalized_name := _normalize(str(node.name))
		if normalized_name in ["status", "hp", "rank", "statelabel", "timerlabel", "attemptlabel", "attemptslabel", "hplabel", "ranklabel"]:
			if not nodes.has(node):
				nodes.append(node)
	return nodes


func _find_semantic_node(root_node: Node, role: String, names: Array) -> Node:
	var nodes := _find_semantic_nodes(root_node, role, names)
	return nodes[0] if not nodes.is_empty() else null


func _find_semantic_nodes(root_node: Node, role: String, names: Array) -> Array[Node]:
	var matches: Array[Node] = []
	for node_name in names:
		var named := root_node.find_child(str(node_name), true, false)
		if named != null and _is_visible(named) and not matches.has(named):
			matches.append(named)
	for node in _all_nodes(root_node):
		if _is_visible(node) and _node_matches_role(node, role, names) and not matches.has(node):
			matches.append(node)
	return matches


func _find_action_node(root_node: Node, action: String) -> Node:
	for node in _all_nodes(root_node):
		if str(node.get_meta("action", "")) == action:
			return node
	return null


func _find_action_prefix_node(root_node: Node, action_prefix: String) -> Node:
	for node in _all_nodes(root_node):
		if str(node.get_meta("action", "")).begins_with(action_prefix):
			return node
	return null


func _node_matches_role(node: Node, role: String, names: Array) -> bool:
	var wanted := _normalize(role)
	var wanted_group := "worldbossraid%s" % wanted
	for group in node.get_groups():
		var normalized_group := _normalize(str(group))
		if normalized_group == wanted_group or normalized_group == wanted or normalized_group.ends_with(wanted):
			return true
	for meta_key in node.get_meta_list():
		var normalized_key := _normalize(str(meta_key))
		if normalized_key in ["worldbossraidrole", "layoutrole", "uirole", "codexrole", "role"]:
			var normalized_value := _normalize(str(node.get_meta(str(meta_key), "")))
			if normalized_value == wanted or normalized_value.ends_with(wanted):
				return true
	var normalized_name := _normalize(str(node.name))
	if normalized_name == wanted or normalized_name.ends_with(wanted):
		return true
	for node_name in names:
		if normalized_name == _normalize(str(node_name)):
			return true
	return false


func _node_matches_mode(node: Node, mode_id: String) -> bool:
	var wanted := _normalize(mode_id)
	for meta_key in ["worldboss_raid_mode", "worldboss_mode", "mode_id", "mode"]:
		if _normalize(str(node.get_meta(meta_key, ""))) == wanted:
			return true
	for group in node.get_groups():
		var normalized_group := _normalize(str(group))
		if normalized_group == "worldbossraid%s" % wanted or normalized_group.ends_with(wanted):
			return true
	var normalized_name := _normalize(str(node.name))
	return normalized_name.contains(wanted)


func _looks_like_panel(node: Node) -> bool:
	if node is not Control:
		return false
	var control := node as Control
	return control.size.x >= 120.0 and control.size.y >= 60.0


func _all_nodes(node: Node) -> Array[Node]:
	var nodes: Array[Node] = [node]
	for child in node.get_children():
		nodes.append_array(_all_nodes(child))
	return nodes


func _is_visible(node: Node) -> bool:
	if node is CanvasItem:
		return (node as CanvasItem).is_visible_in_tree()
	return true


func _is_background_control(control: Control) -> bool:
	var normalized_name := _normalize(str(control.name))
	return normalized_name in ["background", "bg", "topline", "bottomline", "leftline", "rightline", "headerglow"]


func _max_interesting_control_bottom(node: Node) -> float:
	var max_bottom := -INF
	for child in _all_nodes(node):
		if child is not Control or not _is_visible(child):
			continue
		var control := child as Control
		if control == node or _is_background_control(control):
			continue
		var rect := control.get_global_rect()
		if rect.size.x < 36.0 or rect.size.y < 14.0:
			continue
		max_bottom = maxf(max_bottom, rect.end.y)
	return max_bottom


func _normalize(value: String) -> String:
	return value.strip_edges().to_lower().replace("_", "").replace("-", "").replace(" ", "").replace(":", "")


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_fail(message)


func _fail(message: String) -> void:
	if _failures.has(message):
		return
	_failures.append(message)


func _settle_frames(count: int) -> void:
	for _i in range(count):
		await process_frame
