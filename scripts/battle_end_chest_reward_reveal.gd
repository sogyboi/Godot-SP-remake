extends Node2D

signal finished
signal advance_requested

const ITEM_MANIFEST_PATH := "res://data/equipment_manifest.json"
const RANDOM_BOX_REWARD_ICON_CENTER_OFFSET := Vector2(0.5, 0.5)
const SUPER_RANDOM_BOX_REWARD_ICON_CENTER_OFFSET := Vector2(2.0, 1.0)


class HoldProgressRing:
	extends Control

	var progress: float = 0.0

	func set_progress(value: float) -> void:
		progress = clampf(value, 0.0, 1.0)
		queue_redraw()

	func _draw() -> void:
		var center := size * 0.5
		var radius := minf(size.x, size.y) * 0.42
		draw_circle(center, radius, Color(0.08, 0.03, 0.0, 0.72))
		draw_arc(center, radius, -PI * 0.5, PI * 1.5, 48, Color(1.0, 0.68, 0.2, 0.34), 5.0, true)
		if progress > 0.0:
			draw_arc(center, radius, -PI * 0.5, -PI * 0.5 + PI * 2.0 * progress, 48, Color(1.0, 0.9, 0.38, 1.0), 6.0, true)
		draw_circle(center, radius * 0.48, Color(0.25, 0.08, 0.0, 0.92))


@export var auto_play: bool = false
@export var click_to_continue: bool = true
@export var hold_seconds: float = 1.15
@export var sequence_gap_seconds: float = 0.18
@export var show_summary_after_sequence: bool = true
@export var summary_hold_seconds: float = 1.4
@export var max_summary_lines: int = 6
@export var icon_fit_size: Vector2 = Vector2(164.0, 164.0)
@export_group("Reward Motion")
@export var reward_anchor_offset: Vector2 = Vector2.ZERO
@export var reward_icon_offset: Vector2 = Vector2.ZERO
@export var reward_spawn_offset: Vector2 = Vector2(0.0, 54.0)
@export_range(0.05, 2.0, 0.01) var reward_reveal_seconds: float = 0.34
@export_range(0.05, 1.0, 0.01) var reward_flash_seconds: float = 0.34
@export_range(0.05, 1.0, 0.01) var reward_start_scale: float = 0.45
@export_group("Open All")
@export var hold_to_open_all_enabled: bool = true
@export_range(0.1, 1.5, 0.01) var hold_to_open_all_seconds: float = 0.45
@export_range(0.2, 2.0, 0.01) var open_all_burst_seconds: float = 1.1
@export_range(1, 24, 1) var open_all_max_burst_icons: int = 12
@export_group("")
@export var test_reward: Dictionary = {
	"grant_kind": "profile_counter",
	"profile_key": "gold",
	"label": "Gold",
	"amount": 1500,
}

@onready var temple_bg: Sprite2D = $TempleBg
@onready var dark_overlay: ColorRect = $DarkOverlay
@onready var title_label: Label = $Header/TitleLabel
@onready var chest_group: Node2D = $ChestGroup
@onready var chest_closed: Sprite2D = $ChestGroup/ChestClosed
@onready var chest_open: Sprite2D = $ChestGroup/ChestOpen
@onready var chest_flash: Sprite2D = $ChestGroup/ChestClosed/ChestFlash
@onready var reward_icon_host: Node2D = $ChestGroup/RewardIconHost
@onready var panel: Control = $RewardPanel
@onready var kind_label: Label = $RewardPanel/KindLabel
@onready var name_label: Label = $RewardPanel/NameLabel
@onready var amount_label: Label = $RewardPanel/AmountLabel
@onready var description_label: Label = $RewardPanel/DescriptionLabel
@onready var detail_label: Label = $RewardPanel/DetailLabel
@onready var prompt_label: Label = $ContinuePrompt
@onready var chest_open_sfx: AudioStreamPlayer = $Audio/ChestOpen
@onready var chest_reward_sfx: AudioStreamPlayer = $Audio/ChestReward
@onready var coin_sfx: AudioStreamPlayer = $Audio/Coin

var summary_panel: Control
var summary_title_label: Label
var summary_lines_label: Label
var summary_reward_shelf: Control
var summary_reward_cards_host: Control
var summary_reward_shelf_title: Label
var summary_reward_more_label: Label
var _defaults: Dictionary = {}
var _texture_cache: Dictionary = {}
var _atlas_meta_cache: Dictionary = {}
var _equipment_manifest_cache: Dictionary = {}
var _reward_icons_by_key: Dictionary = {}
var reward_icon: Sprite2D
var _awaiting_advance := false
var _running := false
var hold_open_all_button: Button
var hold_open_all_progress_ring: HoldProgressRing
var _hold_open_all_active := false
var _hold_open_all_elapsed := 0.0
var _hold_open_all_remaining_rewards: Array[Dictionary] = []
var _open_all_requested := false
var _open_all_burst_icons: Array[Sprite2D] = []
var _open_all_burst_fx: Array[Node2D] = []
var _chest_light_ray_fx: Array[Node2D] = []


func _game_state() -> Node:
	return get_node_or_null("/root/GameState")


func _profile_bool(value: Variant, fallback: bool = true) -> bool:
	match typeof(value):
		TYPE_BOOL:
			return value
		TYPE_NIL:
			return fallback
		TYPE_INT, TYPE_FLOAT:
			return value != 0
		TYPE_STRING, TYPE_STRING_NAME:
			var lowered := str(value).strip_edges().to_lower()
			if lowered == "":
				return fallback
			return not (lowered == "0" or lowered == "false" or lowered == "no" or lowered == "off" or lowered == "null")
		_:
			return value != null


func _profile_volume_to_db(linear_volume: float, max_db: float = 0.0) -> float:
	var volume := clampf(linear_volume, 0.0, 1.0)
	if volume <= 0.001:
		return -80.0
	return max_db + linear_to_db(volume)


func _profiled_sfx_player_volume_db(player: AudioStreamPlayer) -> float:
	if player == null:
		return -80.0
	if not player.has_meta("profile_base_volume_db"):
		player.set_meta("profile_base_volume_db", player.volume_db)
	var base_volume_db := float(player.get_meta("profile_base_volume_db", player.volume_db))
	var state := _game_state()
	if state != null:
		if state.has_method("is_sound_enabled") and not _profile_bool(state.is_sound_enabled()):
			return -80.0
		if state.has_method("get_sound_volume_db"):
			var attenuation := float(state.get_sound_volume_db(0.0))
			if attenuation <= -79.9:
				return -80.0
			return base_volume_db + attenuation
		if state.has_method("get_player_profile_snapshot"):
			var profile_value: Variant = state.get_player_profile_snapshot()
			if profile_value is Dictionary:
				if not _profile_bool(profile_value.get("sound_enabled", true)):
					return -80.0
				var attenuation := _profile_volume_to_db(float(profile_value.get("sound_volume", 1.0)), 0.0)
				if attenuation <= -79.9:
					return -80.0
				return base_volume_db + attenuation
	return base_volume_db


func _play_profiled_sfx(player: AudioStreamPlayer) -> void:
	if player == null:
		return
	var profiled_volume := _profiled_sfx_player_volume_db(player)
	if profiled_volume <= -79.9:
		return
	player.volume_db = profiled_volume
	player.play()


func _ready() -> void:
	if chest_flash != null and chest_flash.get_parent() != chest_group:
		chest_flash.reparent(chest_group, true)
	_cache_reward_icon_sprites()
	_ensure_summary_nodes()
	_ensure_hold_open_all_button()
	_cache_defaults(self)
	_prepare_initial_state()
	if auto_play:
		call_deferred("play_reward", test_reward)


func _process(delta: float) -> void:
	if not _hold_open_all_active:
		return
	if not _awaiting_advance:
		_cancel_hold_open_all()
		return
	_hold_open_all_elapsed += delta
	var ratio := clampf(_hold_open_all_elapsed / maxf(hold_to_open_all_seconds, 0.05), 0.0, 1.0)
	_set_hold_open_all_progress(ratio)
	_apply_hold_open_all_feedback(ratio)
	if ratio >= 1.0:
		_complete_hold_open_all()


func release_cached_resources() -> void:
	_texture_cache.clear()
	_atlas_meta_cache.clear()
	_equipment_manifest_cache.clear()
	_reward_icons_by_key.clear()
	reward_icon = null


func debug_open_visual_target(target_id: String, options: Dictionary = {}) -> bool:
	var clean_target := target_id.strip_edges().to_lower()
	if clean_target != "battle_victory_legend_stone" and clean_target != "battle_victory_emblem_shard":
		return false
	var reward: Dictionary = options.get("reward", {}) if options.get("reward", {}) is Dictionary else {}
	if reward.is_empty():
		if clean_target == "battle_victory_emblem_shard":
			reward = {
				"grant_kind": "emblem_shard",
				"amount": 1,
				"label": "Emblem Shard",
				"source": "campaign_recovered_emblem",
				"source_label": "Sky Emblem",
				"icon_frame_set": "item_icon",
				"icon_frame_name": "rewardicon_emblem_0.png",
			}
		else:
			reward = {
				"grant_kind": "legend_stone",
				"stone_id": 1,
				"legend_stone_id": 1,
				"amount": 1,
				"label": "Spirit Stone 1",
				"source": "quest_milestone_boss",
				"unique": true,
			}
	_restore_defaults()
	_prepare_initial_state()
	visible = true
	chest_group.visible = true
	chest_closed.visible = false
	chest_open.visible = true
	chest_flash.visible = false
	_set_alpha(dark_overlay, 0.72)
	_apply_reward(reward)
	if reward_icon != null:
		reward_icon.visible = true
		_set_alpha(reward_icon, 1.0)
	panel.visible = true
	_set_alpha(panel, 1.0)
	prompt_label.visible = true
	prompt_label.text = "Tap to continue"
	_set_alpha(prompt_label, 1.0)
	return true


func debug_visual_target_ready(target_id: String) -> bool:
	var clean_target := target_id.strip_edges().to_lower()
	return (clean_target == "battle_victory_legend_stone" or clean_target == "battle_victory_emblem_shard") and visible and panel != null and panel.visible


func _input(event: InputEvent) -> void:
	if not _awaiting_advance:
		return
	if _handle_hold_open_all_input(event):
		return
	if not _is_advance_event(event):
		return
	_awaiting_advance = false
	_hide_hold_open_all_button()
	advance_requested.emit()
	var viewport := get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()


func play_reward(reward: Dictionary = {}) -> void:
	var display_reward := reward.duplicate(true) if not reward.is_empty() else test_reward.duplicate(true)
	await _play_reward_collection([display_reward], false)


func play_rewards(rewards: Array = []) -> void:
	var reward_queue: Array[Dictionary] = []
	for reward_variant: Variant in rewards:
		if reward_variant is Dictionary and not (reward_variant as Dictionary).is_empty():
			reward_queue.append((reward_variant as Dictionary).duplicate(true))
	if reward_queue.is_empty():
		reward_queue.append(test_reward.duplicate(true))
	await _play_reward_collection(reward_queue, show_summary_after_sequence)


func _play_reward_collection(reward_queue: Array[Dictionary], show_summary: bool) -> void:
	if _running:
		return
	_running = true
	_awaiting_advance = false
	_open_all_requested = false
	_hold_open_all_remaining_rewards.clear()
	_clear_open_all_burst_icons()
	_clear_open_all_burst_fx()
	_clear_chest_light_rays()
	var opened_rewards: Array[Dictionary] = []
	visible = true

	if click_to_continue:
		_restore_defaults()
		_prepare_initial_state()
		_prepare_closed_chest_prompt(reward_queue)
		await _wait_for_advance(reward_queue)
		if _open_all_requested:
			for opened_reward in _hold_open_all_remaining_rewards:
				opened_rewards.append(opened_reward.duplicate(true))
			await _play_open_all_burst(_hold_open_all_remaining_rewards)

	if not _open_all_requested:
		for reward_index: int in range(reward_queue.size()):
			_restore_defaults()
			_prepare_initial_state()
			var display_reward := reward_queue[reward_index].duplicate(true)
			if display_reward.is_empty():
				display_reward = test_reward.duplicate(true)
			opened_rewards.append(display_reward.duplicate(true))
			_apply_reward(display_reward)
			visible = true

			await _play_chest_open(false if click_to_continue and reward_index == 0 else true)
			if click_to_continue:
				await _wait_for_advance(_remaining_rewards_after_index(reward_queue, reward_index))
				if _open_all_requested:
					for remaining_reward in _hold_open_all_remaining_rewards:
						opened_rewards.append(remaining_reward.duplicate(true))
					await _play_open_all_burst(_hold_open_all_remaining_rewards)
					break
			else:
				await get_tree().create_timer(hold_seconds).timeout
			if not _open_all_requested and reward_index < reward_queue.size() - 1 and sequence_gap_seconds > 0.0:
				await get_tree().create_timer(sequence_gap_seconds).timeout

	if show_summary and not opened_rewards.is_empty():
		await _play_reward_summary(opened_rewards)

	visible = false
	_awaiting_advance = false
	_open_all_requested = false
	_hold_open_all_remaining_rewards.clear()
	_hide_hold_open_all_button()
	_clear_open_all_burst_icons()
	_clear_open_all_burst_fx()
	_clear_chest_light_rays()
	_running = false
	finished.emit()


func reset_sequence_state() -> void:
	_awaiting_advance = false
	_running = false
	_open_all_requested = false
	_hold_open_all_remaining_rewards.clear()
	_hide_hold_open_all_button()
	_clear_open_all_burst_icons()
	_clear_open_all_burst_fx()
	_clear_chest_light_rays()
	if chest_open_sfx != null:
		chest_open_sfx.stop()
	if chest_reward_sfx != null:
		chest_reward_sfx.stop()
	if coin_sfx != null:
		coin_sfx.stop()
	if _defaults.size() > 0:
		_restore_defaults()
	_prepare_initial_state()


func _prepare_initial_state() -> void:
	visible = false
	chest_group.visible = true
	chest_closed.visible = true
	chest_open.visible = false
	chest_flash.visible = false
	_apply_reward_motion_defaults()
	_hide_reward_icons()
	panel.visible = false
	prompt_label.visible = false
	_hide_hold_open_all_button()
	_clear_open_all_burst_icons()
	_clear_open_all_burst_fx()
	_clear_chest_light_rays()
	if summary_panel != null:
		summary_panel.visible = false
	if summary_reward_shelf != null:
		summary_reward_shelf.visible = false
	_set_alpha(dark_overlay, 0.0)
	_set_alpha(panel, 0.0)
	_set_alpha(prompt_label, 0.0)
	_set_alpha(chest_flash, 0.0)
	_set_reward_icons_alpha(0.0)
	if summary_panel != null:
		_set_alpha(summary_panel, 0.0)
	if summary_reward_shelf != null:
		_set_alpha(summary_reward_shelf, 0.0)


func _apply_reward(reward: Dictionary) -> void:
	var display := _reward_display_data(reward)
	title_label.text = str(display.get("title", "REWARD"))
	kind_label.text = str(display.get("kind", "REWARD"))
	name_label.text = str(display.get("name", "Reward"))
	amount_label.text = str(display.get("amount_text", "x1"))
	description_label.text = str(display.get("description", "Added to your account."))
	detail_label.text = str(display.get("details", ""))

	if _reward_prefers_atlas_icon(reward, display):
		reward_icon = _ensure_atlas_fallback_reward_icon()
	else:
		reward_icon = _scene_reward_icon_for_key(_reward_icon_key(reward, display))
	if reward_icon == null:
		reward_icon = _fallback_reward_icon()
	if reward_icon == null:
		return
	if _is_atlas_fallback_reward_icon(reward_icon):
		var icon_info: Dictionary = _reward_icon_info(reward, display)
		var texture := icon_info.get("texture", null) as Texture2D
		if texture == null:
			texture = _atlas_texture("puzzle", "treasurebox.png").get("texture", null) as Texture2D
		reward_icon.texture = texture
		reward_icon.rotation_degrees = -90.0 if bool(icon_info.get("rotated", false)) else 0.0
		reward_icon.scale = _fit_scale(texture, icon_fit_size)
	else:
		reward_icon.rotation_degrees = _default_rotation(reward_icon)
		reward_icon.scale = _default_scale(reward_icon)
	reward_icon.position = _reward_icon_target_position()
	reward_icon.modulate = Color(1, 1, 1, 1)


func _reward_prefers_atlas_icon(reward: Dictionary, _display: Dictionary) -> bool:
	var grant_kind := str(reward.get("grant_kind", "")).strip_edges().to_lower()
	if grant_kind == "equipment_item" or grant_kind == "random_equipment":
		return true
	if grant_kind == "legend_stone":
		return true
	if grant_kind == "emblem_shard":
		return true
	var profile_key := str(reward.get("profile_key", reward.get("type", ""))).strip_edges().to_lower()
	return [
		"random_box", "randombox", "super_random_box", "superrandombox",
		"gold_ticket", "silver_ticket", "platinum_ticket", "devil_ticket",
		"equip_ticket", "equipment_ticket", "attendance_ticket",
		"mix_stone", "mixstone", "synthetic_stone", "emblem_shard",
	].has(profile_key)


func _reward_display_data(reward: Dictionary) -> Dictionary:
	var grant_kind := str(reward.get("grant_kind", "")).strip_edges().to_lower()
	var profile_key := str(reward.get("profile_key", "")).strip_edges().to_lower()
	var label := str(reward.get("label", "")).strip_edges()
	var amount := maxi(_as_int(reward.get("amount", reward.get("value", 1)), 1), 1)

	if grant_kind == "equipment_item" or grant_kind == "random_equipment":
		var item_id := _as_int(reward.get("item_id", reward.get("preview_type_id", 0)), 0)
		var item := _equipment_item(item_id)
		var item_name := str(item.get("name", label if label != "" else "Equipment"))
		var stats: Dictionary = _as_dictionary(item.get("stats", {}))
		var detail_parts: PackedStringArray = []
		if _as_int(stats.get("atk", 0), 0) > 0:
			detail_parts.append("ATK +%d" % _as_int(stats.get("atk", 0), 0))
		if _as_int(stats.get("hp", 0), 0) > 0:
			detail_parts.append("HP +%d" % _as_int(stats.get("hp", 0), 0))
		if _as_int(item.get("grade", 0), 0) > 0:
			detail_parts.append("GRADE %d" % _as_int(item.get("grade", 0), 0))
		return {
			"title": "TREASURE OPEN",
			"kind": "EQUIPMENT",
			"name": item_name,
			"amount_text": "x%d" % amount,
			"description": str(item.get("description", "Equipment added to your inventory.")),
			"details": " / ".join(detail_parts),
		}

	if grant_kind == "guild_contribution":
		return {
			"title": "GUILD REWARD",
			"kind": "GUILD",
			"name": label if label != "" else "Guild Contribution",
			"amount_text": "+%d" % amount,
			"description": "Contribution added to your guild progress.",
			"details": "Contribution +%d" % amount,
		}

	if grant_kind == "legend_stone":
		var stone_id := clampi(_as_int(reward.get("stone_id", reward.get("legend_stone_id", 1)), 1), 1, 12)
		var stone_label := label if label != "" else "Spirit Stone %d" % stone_id
		return {
			"title": "SPIRIT STONE FOUND",
			"kind": "LEGEND",
			"name": stone_label,
			"amount_text": "UNIQUE",
			"description": "%s acquired." % stone_label,
			"details": "Milestone boss reward - unlocked in Legend Stone menu.",
		}

	if grant_kind == "emblem_shard":
		var source_label := str(reward.get("source_label", "")).strip_edges()
		return {
			"title": "EMBLEM SHARD FOUND",
			"kind": "EMBLEM",
			"name": label if label != "" else "Emblem Shard",
			"amount_text": "x%d" % amount,
			"description": "Emblem shard added to your account.",
			"details": "Spend 10 shards in the Emblem menu." if source_label.is_empty() else "%s source - spend 10 shards in the Emblem menu." % source_label,
		}

	if profile_key != "":
		return _profile_reward_display(profile_key, label, amount)

	var type_name := str(reward.get("type", reward.get("reward_type", ""))).strip_edges().to_lower()
	if type_name != "":
		return _profile_reward_display(type_name, label, amount)

	return {
		"title": "TREASURE OPEN",
		"kind": "ITEM",
		"name": label if label != "" else "Reward Item",
		"amount_text": "x%d" % amount,
		"description": "Item added to your inventory.",
		"details": "",
	}


func _profile_reward_display(profile_key: String, label: String, amount: int) -> Dictionary:
	var clean_label := label if label != "" else _pretty_key(profile_key)
	match profile_key:
		"gold", "coin", "coins":
			return {
				"title": "GOLD FOUND",
				"kind": "GOLD",
				"name": clean_label,
				"amount_text": "+%s" % _format_number(amount),
				"description": "Gold added to your account.",
				"details": "Spend this on upgrades, equipment, and card growth.",
			}
		"gem", "gems", "kinggem":
			return {
				"title": "GEMS FOUND",
				"kind": "GEMS",
				"name": clean_label,
				"amount_text": "+%d" % amount,
				"description": "Gems added to your account.",
				"details": "Premium currency reward.",
			}
		"battle_coin", "battlecoin":
			return {
				"title": "BATTLE COIN",
				"kind": "COIN",
				"name": clean_label,
				"amount_text": "+%d" % amount,
				"description": "Battle coins added to your account.",
				"details": "Battle shop currency.",
			}
		"wine", "battle_wine", "battlewine", "hell_wine", "hellwine":
			return {
				"title": "WINE FOUND",
				"kind": "ITEM",
				"name": clean_label,
				"amount_text": "x%d" % amount,
				"description": "Wine item added to your inventory.",
				"details": _pretty_key(profile_key),
			}
		"ticket", "gold_ticket", "silver_ticket", "platinum_ticket", "devil_ticket", "equip_ticket", "equipment_ticket", "attendance_ticket":
			return {
				"title": "TICKET FOUND",
				"kind": "TICKET",
				"name": clean_label,
				"amount_text": "x%d" % amount,
				"description": "Ticket added to your inventory.",
				"details": _pretty_key(profile_key),
			}
		"mix_stone", "mixstone", "synthetic_stone":
			return {
				"title": "STONE FOUND",
				"kind": "MATERIAL",
				"name": clean_label,
				"amount_text": "x%d" % amount,
				"description": "Material added to your inventory.",
				"details": "Used for growth or crafting systems.",
			}
		_:
			return {
				"title": "TREASURE OPEN",
				"kind": "ITEM",
				"name": clean_label,
				"amount_text": "x%d" % amount,
				"description": "Reward added to your account.",
				"details": _pretty_key(profile_key),
			}


func _cache_reward_icon_sprites() -> void:
	_reward_icons_by_key.clear()
	if reward_icon_host == null:
		return
	for icon in _reward_icon_nodes():
		var icon_name := str(icon.name).to_lower()
		if icon_name == "rewardicon":
			_remember_reward_icon_key("fallback", icon)
			icon.set_meta("atlas_fallback", true)
		elif icon_name.contains("coin") or icon_name.contains("gold"):
			_remember_reward_icon_key("coin", icon)
		elif icon_name.contains("gem"):
			_remember_reward_icon_key("gem", icon)
		elif icon_name.contains("box") or icon_name.contains("chest"):
			_remember_reward_icon_key("box", icon)
		elif icon_name.contains("wine") and icon_name.contains("red"):
			_remember_reward_icon_key("red_wine", icon)
		elif icon_name.contains("wine") and icon_name.contains("purple"):
			_remember_reward_icon_key("purple_wine", icon)
		elif icon_name.contains("wine") and icon_name.contains("green"):
			_remember_reward_icon_key("green_wine", icon)
		elif icon_name.contains("wine"):
			_remember_reward_icon_key("purple_wine", icon)
	reward_icon = _fallback_reward_icon()


func _remember_reward_icon_key(icon_key: String, icon: Sprite2D) -> void:
	if icon_key == "" or icon == null or _reward_icons_by_key.has(icon_key):
		return
	_reward_icons_by_key[icon_key] = icon
	icon.set_meta("reward_icon_key", icon_key)


func _reward_icon_nodes() -> Array[Sprite2D]:
	var icons: Array[Sprite2D] = []
	if reward_icon_host == null:
		return icons
	for child in reward_icon_host.get_children():
		if child is Sprite2D:
			icons.append(child as Sprite2D)
	return icons


func _reward_icon_key(reward: Dictionary, display: Dictionary) -> String:
	var grant_kind := str(reward.get("grant_kind", "")).strip_edges().to_lower()
	var profile_key := str(reward.get("profile_key", reward.get("type", ""))).strip_edges().to_lower()
	if grant_kind == "equipment_item" or grant_kind == "random_equipment":
		return "box"
	if grant_kind == "legend_stone":
		return "box"
	match profile_key:
		"gold", "coin", "coins", "battle_coin", "battlecoin":
			return "coin"
		"gem", "gems", "kinggem":
			return "gem"
		"battle_wine", "battlewine":
			return "green_wine"
		"hell_wine", "hellwine":
			return "red_wine"
		"wine":
			return "purple_wine"
	if [
		"random_box", "randombox", "super_random_box", "superrandombox",
		"gold_ticket", "silver_ticket", "platinum_ticket", "devil_ticket",
		"equip_ticket", "equipment_ticket", "attendance_ticket",
		"mix_stone", "mixstone", "synthetic_stone", "emblem_shard",
	].has(profile_key):
		return "box"

	var kind := str(display.get("kind", "")).strip_edges().to_lower()
	var item_name := str(display.get("name", "")).strip_edges().to_lower()
	if kind == "gold":
		return "coin"
	if kind == "gems":
		return "gem"
	if item_name.contains("battle") and item_name.contains("wine"):
		return "green_wine"
	if item_name.contains("hell") and item_name.contains("wine"):
		return "red_wine"
	if item_name.contains("wine"):
		return "purple_wine"
	return "box"


func _scene_reward_icon_for_key(icon_key: String) -> Sprite2D:
	if _reward_icons_by_key.is_empty():
		_cache_reward_icon_sprites()
	if _reward_icons_by_key.has(icon_key):
		return _reward_icons_by_key[icon_key] as Sprite2D
	match icon_key:
		"red_wine", "purple_wine", "green_wine":
			for fallback_key in ["purple_wine", "red_wine", "green_wine", "box"]:
				if _reward_icons_by_key.has(fallback_key):
					return _reward_icons_by_key[fallback_key] as Sprite2D
		"coin", "gem":
			if _reward_icons_by_key.has("box"):
				return _reward_icons_by_key["box"] as Sprite2D
	if _reward_icons_by_key.has("fallback"):
		return _reward_icons_by_key["fallback"] as Sprite2D
	return _fallback_reward_icon()


func _fallback_reward_icon() -> Sprite2D:
	for fallback_key in ["box", "coin", "gem", "purple_wine", "red_wine", "green_wine", "fallback"]:
		if _reward_icons_by_key.has(fallback_key):
			return _reward_icons_by_key[fallback_key] as Sprite2D
	var icons := _reward_icon_nodes()
	if not icons.is_empty():
		return icons[0]
	return _ensure_atlas_fallback_reward_icon()


func _ensure_atlas_fallback_reward_icon() -> Sprite2D:
	if reward_icon_host == null:
		return null
	var icon := Sprite2D.new()
	icon.name = "RewardIcon"
	icon.set_meta("atlas_fallback", true)
	reward_icon_host.add_child(icon)
	_reward_icons_by_key["fallback"] = icon
	return icon


func _is_atlas_fallback_reward_icon(icon: Sprite2D) -> bool:
	if icon == null:
		return false
	return bool(icon.get_meta("atlas_fallback", false))


func _reward_icon_info(reward: Dictionary, display: Dictionary) -> Dictionary:
	var grant_kind := str(reward.get("grant_kind", "")).strip_edges().to_lower()
	var profile_key := str(reward.get("profile_key", reward.get("type", ""))).strip_edges().to_lower()
	if grant_kind == "equipment_item" or grant_kind == "random_equipment":
		return _atlas_texture_with_center_offset("item_icon", "rewardicon_randombox.png", RANDOM_BOX_REWARD_ICON_CENTER_OFFSET)
	if grant_kind == "legend_stone":
		var stone_id := clampi(_as_int(reward.get("stone_id", reward.get("legend_stone_id", 1)), 1), 1, 12)
		return _atlas_texture("stone", "stone_%d.png" % (stone_id - 1))
	if grant_kind == "emblem_shard":
		return _atlas_texture("item_icon", "rewardicon_emblem_0.png")

	match profile_key:
		"gold", "coin", "coins":
			return _atlas_texture("result", "moneybag.png")
		"gem", "gems", "kinggem":
			return _atlas_texture("reward", "icon_kinggem.png")
		"battle_coin", "battlecoin":
			return _atlas_texture("item_icon", "rewardicon_battlecoin.png")
		"battle_wine", "battlewine":
			return _atlas_texture("item_icon", "rewardicon_battlewine.png")
		"hell_wine", "hellwine":
			return _atlas_texture("item_icon", "rewardicon_hellwine.png")
		"wine", "stamina_potion", "staminapotion":
			return _atlas_texture("item_icon", "rewardicon_wine.png")
		"heart":
			return _atlas_texture("item_icon", "rewardicon_heart.png")
		"gold_ticket":
			return _atlas_texture("item_icon", "rewardicon_ticket_gold.png")
		"platinum_ticket":
			return _atlas_texture("item_icon", "rewardicon_ticket_platinum.png")
		"silver_ticket", "item_ticket", "attendance_tickets", "attendance_ticket":
			return _atlas_texture("item_icon", "rewardicon_attendanceticket.png")
		"devil_ticket", "devil_ticket_2", "devil_ticket_3", "devil_free_ticket":
			return _atlas_texture("item_icon", "rewardicon_ticket_devil.png")
		"equip_ticket", "equipment_ticket":
			return _atlas_texture("reward", "icon_equipmentticket.png")
		"mix_stone", "mixstone", "synthetic_stone", "mix_stone_red", "mix_stone_blue", "mix_stone_green", "mix_stone_yellow":
			return _atlas_texture("item_icon", "rewardicon_mixstone.png")
		"emblem_shard":
			return _atlas_texture("item_icon", "rewardicon_emblem_0.png")
		"random_box", "randombox":
			return _atlas_texture_with_center_offset("item_icon", "rewardicon_randombox.png", RANDOM_BOX_REWARD_ICON_CENTER_OFFSET)
		"hellgate_envelope", "ranking_envelope", "locker", "locker_1", "locker_2", "locker_3":
			return _atlas_texture("item_icon", "rewardicon_randombox.png")
		"super_random_box", "superrandombox":
			return _atlas_texture_with_center_offset("item_icon", "rewardicon_superrandombox.png", SUPER_RANDOM_BOX_REWARD_ICON_CENTER_OFFSET)
		"item_emergency_portion", "item_increase_turn", "item_skill_block":
			return _atlas_texture("item_icon", "rewardicon_heart.png")

	var kind := str(display.get("kind", "")).strip_edges().to_lower()
	if kind == "gems":
		return _atlas_texture("reward", "icon_kinggem.png")
	if kind == "gold":
		return _atlas_texture("result", "moneybag.png")
	return _atlas_texture("item_icon", "rewardicon_randombox.png")


func _atlas_texture_with_center_offset(atlas_set_name: String, frame_name: String, center_offset: Vector2) -> Dictionary:
	var icon_info := _atlas_texture(atlas_set_name, frame_name)
	if icon_info.is_empty():
		return icon_info
	var adjusted := icon_info.duplicate()
	adjusted["center_offset"] = center_offset
	return adjusted


func _reward_icon_center_offset(icon_info: Dictionary) -> Vector2:
	var offset_variant: Variant = icon_info.get("center_offset", Vector2.ZERO)
	if offset_variant is Vector2:
		return offset_variant
	return Vector2.ZERO


func _play_chest_open(play_intro: bool = true) -> void:
	var start_position := chest_group.position
	if play_intro:
		chest_group.position = start_position + Vector2(0, -92)
		chest_group.scale = _default_scale(chest_group) * 0.84
		_set_alpha(chest_group, 0.0)

		var intro := create_tween()
		intro.tween_property(dark_overlay, "modulate:a", 0.72, 0.18)
		intro.parallel().tween_property(chest_group, "modulate:a", 1.0, 0.18)
		intro.parallel().tween_property(chest_group, "position", start_position, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		intro.parallel().tween_property(chest_group, "scale", _default_scale(chest_group), 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await intro.finished
	else:
		chest_group.position = start_position
		chest_group.scale = _default_scale(chest_group)
		_set_alpha(chest_group, 1.0)
		_set_alpha(dark_overlay, 0.72)

	var shake := create_tween()
	shake.tween_property(chest_group, "rotation_degrees", -5.5, 0.06)
	shake.tween_property(chest_group, "rotation_degrees", 5.5, 0.08)
	shake.tween_property(chest_group, "rotation_degrees", -3.0, 0.06)
	shake.tween_property(chest_group, "rotation_degrees", 0.0, 0.08)
	await shake.finished

	_play_profiled_sfx(chest_open_sfx)
	chest_closed.visible = false
	chest_open.visible = true
	chest_flash.visible = true
	_set_alpha(chest_flash, 1.0)
	chest_flash.scale = _default_scale(chest_flash) * 0.25
	_spawn_chest_light_rays(1.45, false)
	_apply_reward_motion_defaults()
	_hide_reward_icons()
	if reward_icon == null:
		reward_icon = _fallback_reward_icon()
	if reward_icon == null:
		return
	var reward_target_position := _reward_icon_target_position()
	var reward_target_scale := _reward_icon_target_scale()
	var reveal_seconds := maxf(reward_reveal_seconds, 0.05)
	var flash_seconds := maxf(reward_flash_seconds, 0.05)
	var start_scale_multiplier := maxf(reward_start_scale, 0.05)
	reward_icon.visible = true
	reward_icon.position = reward_target_position + reward_spawn_offset
	reward_icon.scale = reward_target_scale * start_scale_multiplier
	_set_alpha(reward_icon, 0.0)

	var reveal := create_tween()
	reveal.tween_property(chest_flash, "scale", _default_scale(chest_flash) * 1.25, 0.18)
	reveal.parallel().tween_property(chest_flash, "modulate:a", 0.0, flash_seconds)
	reveal.parallel().tween_property(reward_icon, "position", reward_target_position, reveal_seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	reveal.parallel().tween_property(reward_icon, "scale", reward_target_scale, reveal_seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	reveal.parallel().tween_property(reward_icon, "modulate:a", 1.0, 0.2)
	await reveal.finished
	chest_flash.visible = false
	_play_profiled_sfx(chest_reward_sfx)

	panel.visible = true
	panel.position = _default_position(panel) + Vector2(0, 34)
	_set_alpha(panel, 0.0)
	var panel_tween := create_tween()
	panel_tween.tween_property(panel, "position", _default_position(panel), 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	panel_tween.parallel().tween_property(panel, "modulate:a", 1.0, 0.24)
	await panel_tween.finished

	prompt_label.visible = true
	prompt_label.text = "Tap to continue"
	var prompt_tween := create_tween()
	prompt_tween.set_loops()
	prompt_tween.tween_property(prompt_label, "modulate:a", 1.0, 0.45)
	prompt_tween.tween_property(prompt_label, "modulate:a", 0.42, 0.45)


func _play_reward_summary(rewards: Array[Dictionary]) -> void:
	_restore_defaults()
	_prepare_initial_state()
	visible = true
	chest_group.visible = false
	panel.visible = false
	title_label.text = "TREASURE SUMMARY"
	if summary_panel == null:
		_ensure_summary_nodes()
	if summary_panel == null:
		return
	_build_summary_reward_shelf(rewards)
	summary_title_label.text = "%d CHEST%s OPENED" % [
		rewards.size(),
		"" if rewards.size() == 1 else "S",
	]
	summary_lines_label.text = _reward_summary_text(rewards)
	summary_panel.visible = true
	if summary_reward_shelf != null:
		summary_reward_shelf.visible = true
	_set_alpha(dark_overlay, 0.72)
	_set_alpha(summary_panel, 0.0)
	_set_alpha(summary_reward_shelf, 0.0)
	var summary_target := _default_position(summary_panel)
	if summary_target == Vector2.ZERO:
		summary_target = Vector2(64.0, 372.0)
	summary_panel.position = summary_target + Vector2(0.0, 28.0)
	var shelf_target := _default_position(summary_reward_shelf)
	if shelf_target == Vector2.ZERO:
		shelf_target = Vector2(34.0, 756.0)
	summary_reward_shelf.position = shelf_target + Vector2(0.0, 36.0)
	var summary_tween := create_tween()
	summary_tween.tween_property(summary_panel, "position", summary_target, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	summary_tween.parallel().tween_property(summary_panel, "modulate:a", 1.0, 0.24)
	summary_tween.parallel().tween_property(summary_reward_shelf, "position", shelf_target, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	summary_tween.parallel().tween_property(summary_reward_shelf, "modulate:a", 1.0, 0.24)
	await summary_tween.finished

	prompt_label.visible = true
	prompt_label.text = "Tap to continue"
	var prompt_tween := create_tween()
	prompt_tween.set_loops()
	prompt_tween.tween_property(prompt_label, "modulate:a", 1.0, 0.45)
	prompt_tween.tween_property(prompt_label, "modulate:a", 0.42, 0.45)
	if click_to_continue:
		await _wait_for_advance()
	else:
		await get_tree().create_timer(summary_hold_seconds).timeout


func _ensure_summary_nodes() -> void:
	if summary_panel != null and is_instance_valid(summary_panel):
		return
	summary_panel = Control.new()
	summary_panel.name = "OpenedRewardsSummary"
	summary_panel.position = Vector2(64.0, 372.0)
	summary_panel.size = Vector2(512.0, 364.0)
	summary_panel.z_index = 80
	summary_panel.visible = false
	add_child(summary_panel)

	var back := ColorRect.new()
	back.name = "PanelBack"
	back.position = Vector2.ZERO
	back.size = summary_panel.size
	back.color = Color(0.08, 0.04, 0.025, 0.94)
	summary_panel.add_child(back)

	var top_line := ColorRect.new()
	top_line.name = "PanelTopLine"
	top_line.position = Vector2.ZERO
	top_line.size = Vector2(summary_panel.size.x, 4.0)
	top_line.color = Color(1.0, 0.69, 0.2, 1.0)
	summary_panel.add_child(top_line)

	var bottom_line := ColorRect.new()
	bottom_line.name = "PanelBottomLine"
	bottom_line.position = Vector2(0.0, summary_panel.size.y - 4.0)
	bottom_line.size = Vector2(summary_panel.size.x, 4.0)
	bottom_line.color = Color(0.76, 0.43, 0.14, 1.0)
	summary_panel.add_child(bottom_line)

	summary_title_label = Label.new()
	summary_title_label.name = "SummaryTitleLabel"
	summary_title_label.position = Vector2(24.0, 26.0)
	summary_title_label.size = Vector2(summary_panel.size.x - 48.0, 46.0)
	summary_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	summary_title_label.add_theme_font_size_override("font_size", 30)
	summary_title_label.add_theme_color_override("font_color", Color(1.0, 0.91, 0.58, 1.0))
	summary_title_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.95))
	summary_title_label.add_theme_constant_override("shadow_offset_x", 2)
	summary_title_label.add_theme_constant_override("shadow_offset_y", 2)
	summary_panel.add_child(summary_title_label)

	summary_lines_label = Label.new()
	summary_lines_label.name = "SummaryLinesLabel"
	summary_lines_label.position = Vector2(36.0, 92.0)
	summary_lines_label.size = Vector2(summary_panel.size.x - 72.0, summary_panel.size.y - 126.0)
	summary_lines_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary_lines_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	summary_lines_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_lines_label.add_theme_font_size_override("font_size", 25)
	summary_lines_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.78, 1.0))
	summary_lines_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.96))
	summary_lines_label.add_theme_constant_override("shadow_offset_x", 2)
	summary_lines_label.add_theme_constant_override("shadow_offset_y", 2)
	summary_panel.add_child(summary_lines_label)

	summary_reward_shelf = Control.new()
	summary_reward_shelf.name = "OpenedRewardsShelf"
	summary_reward_shelf.position = Vector2(34.0, 756.0)
	summary_reward_shelf.size = Vector2(572.0, 168.0)
	summary_reward_shelf.z_index = 82
	summary_reward_shelf.visible = false
	add_child(summary_reward_shelf)

	var shelf_back := Panel.new()
	shelf_back.name = "ShelfBack"
	shelf_back.position = Vector2.ZERO
	shelf_back.size = summary_reward_shelf.size
	shelf_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shelf_back.add_theme_stylebox_override("panel", _summary_shelf_style())
	summary_reward_shelf.add_child(shelf_back)

	var shelf_glow := ColorRect.new()
	shelf_glow.name = "ShelfGlow"
	shelf_glow.position = Vector2(12.0, 12.0)
	shelf_glow.size = summary_reward_shelf.size - Vector2(24.0, 24.0)
	shelf_glow.color = Color(0.95, 0.16, 0.04, 0.08)
	summary_reward_shelf.add_child(shelf_glow)

	var shelf_top_line := ColorRect.new()
	shelf_top_line.name = "ShelfTopLine"
	shelf_top_line.position = Vector2(10.0, 8.0)
	shelf_top_line.size = Vector2(summary_reward_shelf.size.x - 20.0, 3.0)
	shelf_top_line.color = Color(1.0, 0.69, 0.2, 1.0)
	summary_reward_shelf.add_child(shelf_top_line)

	summary_reward_shelf_title = Label.new()
	summary_reward_shelf_title.name = "ShelfTitleLabel"
	summary_reward_shelf_title.position = Vector2(20.0, 12.0)
	summary_reward_shelf_title.size = Vector2(summary_reward_shelf.size.x - 40.0, 24.0)
	summary_reward_shelf_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary_reward_shelf_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	summary_reward_shelf_title.text = "REWARDS CLAIMED"
	summary_reward_shelf_title.add_theme_font_size_override("font_size", 18)
	summary_reward_shelf_title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42, 1.0))
	summary_reward_shelf_title.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
	summary_reward_shelf_title.add_theme_constant_override("shadow_offset_x", 2)
	summary_reward_shelf_title.add_theme_constant_override("shadow_offset_y", 2)
	summary_reward_shelf.add_child(summary_reward_shelf_title)

	summary_reward_cards_host = Control.new()
	summary_reward_cards_host.name = "ShelfCardsHost"
	summary_reward_cards_host.position = Vector2(18.0, 42.0)
	summary_reward_cards_host.size = Vector2(summary_reward_shelf.size.x - 36.0, 104.0)
	summary_reward_shelf.add_child(summary_reward_cards_host)

	summary_reward_more_label = Label.new()
	summary_reward_more_label.name = "ShelfMoreLabel"
	summary_reward_more_label.position = Vector2(18.0, 142.0)
	summary_reward_more_label.size = Vector2(summary_reward_shelf.size.x - 36.0, 22.0)
	summary_reward_more_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary_reward_more_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	summary_reward_more_label.add_theme_font_size_override("font_size", 16)
	summary_reward_more_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.48, 0.95))
	summary_reward_more_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	summary_reward_more_label.add_theme_constant_override("shadow_offset_x", 2)
	summary_reward_more_label.add_theme_constant_override("shadow_offset_y", 2)
	summary_reward_shelf.add_child(summary_reward_more_label)


func _summary_shelf_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.18, 0.035, 0.012, 0.88)
	style.border_color = Color(1.0, 0.55, 0.12, 0.95)
	style.set_border_width_all(3)
	style.corner_radius_top_left = 14
	style.corner_radius_top_right = 14
	style.corner_radius_bottom_left = 14
	style.corner_radius_bottom_right = 14
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.58)
	style.shadow_size = 12
	return style


func _summary_reward_card_style(index: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	var warm := 0.02 * float(index % 3)
	style.bg_color = Color(0.11 + warm, 0.035, 0.018, 0.95)
	style.border_color = Color(0.98, 0.66, 0.2, 0.95)
	style.set_border_width_all(2)
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	style.shadow_size = 5
	return style


func _build_summary_reward_shelf(rewards: Array[Dictionary]) -> void:
	if summary_reward_shelf == null or not is_instance_valid(summary_reward_shelf):
		_ensure_summary_nodes()
	if summary_reward_cards_host == null:
		return
	for child in summary_reward_cards_host.get_children():
		child.queue_free()
	summary_reward_more_label.text = ""
	if rewards.is_empty():
		return

	var visible_count := mini(rewards.size(), 6)
	var card_width := 96.0
	var card_gap := 12.0
	if visible_count >= 6:
		card_width = 82.0
		card_gap = 8.0
	elif visible_count <= 3:
		card_width = 110.0
		card_gap = 18.0
	var card_size := Vector2(card_width, 104.0)
	var total_width := card_width * float(visible_count) + card_gap * float(maxi(visible_count - 1, 0))
	var start_x := maxf((summary_reward_cards_host.size.x - total_width) * 0.5, 0.0)
	for reward_index: int in range(visible_count):
		var card := _make_summary_reward_card(rewards[reward_index], reward_index, card_size)
		card.position = Vector2(start_x + float(reward_index) * (card_width + card_gap), 0.0)
		summary_reward_cards_host.add_child(card)
	if rewards.size() > visible_count:
		summary_reward_more_label.text = "+%d more rewards listed above" % (rewards.size() - visible_count)


func _make_summary_reward_card(reward: Dictionary, reward_index: int, card_size: Vector2) -> Control:
	var display := _reward_display_data(reward)
	var card := Panel.new()
	card.name = "RewardTile%d" % reward_index
	card.size = card_size
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", _summary_reward_card_style(reward_index))

	var top_glow := ColorRect.new()
	top_glow.name = "TopGlow"
	top_glow.position = Vector2(5.0, 5.0)
	top_glow.size = Vector2(card_size.x - 10.0, 28.0)
	top_glow.color = Color(1.0, 0.35, 0.08, 0.16)
	card.add_child(top_glow)

	var icon_info := _reward_icon_info(reward, display)
	var texture := icon_info.get("texture", null) as Texture2D
	if texture == null:
		var scene_icon := _scene_reward_icon_for_key(_reward_icon_key(reward, display))
		if scene_icon != null:
			texture = scene_icon.texture
	if texture != null:
		var center_offset := _reward_icon_center_offset(icon_info)
		var icon_center := Vector2(card_size.x * 0.5, 39.0) + center_offset
		var icon_glow := Sprite2D.new()
		icon_glow.name = "IconGlow"
		icon_glow.texture = texture
		icon_glow.position = icon_center
		icon_glow.rotation_degrees = -90.0 if bool(icon_info.get("rotated", false)) else 0.0
		icon_glow.scale = _fit_scale(texture, Vector2(70.0, 70.0)) * 1.45
		icon_glow.modulate = Color(1.0, 0.42, 0.08, 0.18)
		card.add_child(icon_glow)

		var icon := Sprite2D.new()
		icon.name = "RewardIcon"
		icon.texture = texture
		icon.position = icon_center
		icon.rotation_degrees = -90.0 if bool(icon_info.get("rotated", false)) else 0.0
		icon.scale = _fit_scale(texture, Vector2(54.0, 54.0))
		card.add_child(icon)

	var source := str(reward.get("source", "")).strip_edges().to_upper()
	if source != "":
		var source_label := Label.new()
		source_label.name = "SourceLabel"
		source_label.position = Vector2(6.0, 5.0)
		source_label.size = Vector2(card_size.x - 12.0, 16.0)
		source_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		source_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		source_label.text = _ellipsize_reward_text(source, 10 if card_size.x < 90.0 else 12)
		source_label.add_theme_font_size_override("font_size", 10)
		source_label.add_theme_color_override("font_color", Color(1.0, 0.76, 0.34, 0.96))
		source_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
		source_label.add_theme_constant_override("shadow_offset_x", 1)
		source_label.add_theme_constant_override("shadow_offset_y", 1)
		card.add_child(source_label)

	var summary_amount_label := Label.new()
	summary_amount_label.name = "AmountLabel"
	summary_amount_label.position = Vector2(6.0, 61.0)
	summary_amount_label.size = Vector2(card_size.x - 12.0, 19.0)
	summary_amount_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary_amount_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	summary_amount_label.text = str(display.get("amount_text", "x1"))
	summary_amount_label.add_theme_font_size_override("font_size", 17)
	summary_amount_label.add_theme_color_override("font_color", Color(1.0, 0.91, 0.45, 1.0))
	summary_amount_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.95))
	summary_amount_label.add_theme_constant_override("shadow_offset_x", 2)
	summary_amount_label.add_theme_constant_override("shadow_offset_y", 2)
	card.add_child(summary_amount_label)

	var summary_name_label := Label.new()
	summary_name_label.name = "NameLabel"
	summary_name_label.position = Vector2(7.0, 80.0)
	summary_name_label.size = Vector2(card_size.x - 14.0, 22.0)
	summary_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	summary_name_label.text = _ellipsize_reward_text(str(display.get("name", "Reward")), 12 if card_size.x < 90.0 else 15)
	summary_name_label.add_theme_font_size_override("font_size", 12)
	summary_name_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.78, 1.0))
	summary_name_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
	summary_name_label.add_theme_constant_override("shadow_offset_x", 1)
	summary_name_label.add_theme_constant_override("shadow_offset_y", 1)
	card.add_child(summary_name_label)
	return card


func _ellipsize_reward_text(value: String, max_length: int) -> String:
	var text := value.strip_edges()
	if text.length() <= max_length:
		return text
	if max_length <= 3:
		return text.substr(0, max_length)
	return text.substr(0, max_length - 3) + "..."


func _reward_summary_text(rewards: Array[Dictionary]) -> String:
	var lines: Array[String] = []
	var line_limit := maxi(max_summary_lines, 1)
	for reward_index: int in range(rewards.size()):
		if reward_index >= line_limit:
			lines.append("+%d more" % (rewards.size() - reward_index))
			break
		var reward := rewards[reward_index]
		var display := _reward_display_data(reward)
		var source := str(reward.get("source", "")).strip_edges().to_upper()
		var reward_name := str(display.get("name", "Reward")).strip_edges()
		if reward_name == "":
			reward_name = "Reward"
		var amount_text := str(display.get("amount_text", "x1")).strip_edges()
		var line := "%s %s" % [reward_name, amount_text]
		if source != "":
			line = "%s  %s" % [source, line]
		lines.append(line)
	if lines.is_empty():
		lines.append("No treasure rewards.")
	return "\n".join(lines)


func _wait_for_advance(remaining_rewards: Array = []) -> void:
	_awaiting_advance = true
	_configure_hold_open_all_button(remaining_rewards)
	await advance_requested
	_hide_hold_open_all_button()


func _prepare_closed_chest_prompt(_reward_queue: Array[Dictionary]) -> void:
	visible = true
	title_label.text = "TREASURE FOUND"
	chest_group.visible = true
	chest_closed.visible = true
	chest_open.visible = false
	chest_flash.visible = false
	chest_group.position = _default_position(chest_group)
	chest_group.scale = _default_scale(chest_group)
	chest_group.rotation_degrees = _default_rotation(chest_group)
	_set_alpha(dark_overlay, 0.72)
	_set_alpha(chest_group, 1.0)
	_set_alpha(chest_flash, 0.0)
	_hide_reward_icons()
	panel.visible = false
	prompt_label.visible = true
	prompt_label.text = "Tap to open"
	_set_alpha(prompt_label, 1.0)


func _remaining_rewards_after_index(reward_queue: Array[Dictionary], reward_index: int) -> Array[Dictionary]:
	var remaining: Array[Dictionary] = []
	for next_index: int in range(reward_index + 1, reward_queue.size()):
		remaining.append(reward_queue[next_index].duplicate(true))
	return remaining


func _ensure_hold_open_all_button() -> void:
	if hold_open_all_button != null and is_instance_valid(hold_open_all_button):
		return
	hold_open_all_button = Button.new()
	hold_open_all_button.name = "HoldToOpenAllButton"
	hold_open_all_button.position = Vector2(148.0, 1042.0)
	hold_open_all_button.size = Vector2(344.0, 62.0)
	hold_open_all_button.pivot_offset = hold_open_all_button.size * 0.5
	hold_open_all_button.z_index = 95
	hold_open_all_button.text = "HOLD TO OPEN ALL"
	hold_open_all_button.visible = false
	hold_open_all_button.disabled = true
	hold_open_all_button.focus_mode = Control.FOCUS_NONE
	hold_open_all_button.mouse_filter = Control.MOUSE_FILTER_STOP
	hold_open_all_button.add_theme_font_size_override("font_size", 21)
	hold_open_all_button.add_theme_color_override("font_color", Color(1.0, 0.92, 0.48, 1.0))
	hold_open_all_button.add_theme_color_override("font_pressed_color", Color(1.0, 1.0, 0.72, 1.0))
	hold_open_all_button.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.68, 1.0))
	hold_open_all_button.add_theme_color_override("font_disabled_color", Color(0.6, 0.48, 0.26, 0.7))
	hold_open_all_button.add_theme_stylebox_override("normal", _hold_open_all_style(Color(0.23, 0.08, 0.02, 0.92), Color(0.92, 0.54, 0.13, 1.0), 3))
	hold_open_all_button.add_theme_stylebox_override("hover", _hold_open_all_style(Color(0.35, 0.12, 0.02, 0.96), Color(1.0, 0.7, 0.2, 1.0), 3))
	hold_open_all_button.add_theme_stylebox_override("pressed", _hold_open_all_style(Color(0.49, 0.18, 0.02, 0.98), Color(1.0, 0.88, 0.34, 1.0), 4))
	hold_open_all_button.add_theme_stylebox_override("disabled", _hold_open_all_style(Color(0.13, 0.06, 0.03, 0.6), Color(0.5, 0.32, 0.12, 0.7), 2))
	hold_open_all_button.button_down.connect(_begin_hold_open_all)
	hold_open_all_button.button_up.connect(_cancel_hold_open_all)
	hold_open_all_button.mouse_exited.connect(_cancel_hold_open_all)
	add_child(hold_open_all_button)

	hold_open_all_progress_ring = HoldProgressRing.new()
	hold_open_all_progress_ring.name = "HoldProgressRing"
	hold_open_all_progress_ring.position = Vector2(16.0, 9.0)
	hold_open_all_progress_ring.size = Vector2(44.0, 44.0)
	hold_open_all_progress_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hold_open_all_button.add_child(hold_open_all_progress_ring)


func _hold_open_all_style(fill: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width)
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	style.shadow_size = 8
	style.set_content_margin(SIDE_LEFT, 58.0)
	return style


func _configure_hold_open_all_button(remaining_rewards: Array) -> void:
	if not hold_to_open_all_enabled or not click_to_continue or remaining_rewards.size() < 2:
		_hide_hold_open_all_button()
		return
	_ensure_hold_open_all_button()
	_hold_open_all_remaining_rewards.clear()
	for reward in remaining_rewards:
		if reward is Dictionary:
			_hold_open_all_remaining_rewards.append((reward as Dictionary).duplicate(true))
	if _hold_open_all_remaining_rewards.size() < 2:
		_hide_hold_open_all_button()
		return
	hold_open_all_button.disabled = false
	hold_open_all_button.visible = true
	hold_open_all_button.modulate = Color(1.0, 1.0, 1.0, 0.94)
	hold_open_all_button.scale = Vector2.ONE
	_set_hold_open_all_progress(0.0)


func _hide_hold_open_all_button() -> void:
	_hold_open_all_active = false
	_hold_open_all_elapsed = 0.0
	_set_hold_open_all_progress(0.0)
	_reset_hold_open_all_feedback()
	if hold_open_all_button == null or not is_instance_valid(hold_open_all_button):
		return
	hold_open_all_button.visible = false
	hold_open_all_button.disabled = true
	hold_open_all_button.scale = Vector2.ONE


func _set_hold_open_all_progress(progress: float) -> void:
	if hold_open_all_progress_ring != null and is_instance_valid(hold_open_all_progress_ring):
		hold_open_all_progress_ring.set_progress(progress)
	if hold_open_all_button != null and is_instance_valid(hold_open_all_button):
		var brightness := 0.94 + progress * 0.16
		hold_open_all_button.modulate = Color(brightness, brightness, brightness, 0.94)


func _begin_hold_open_all() -> void:
	if not _awaiting_advance or _hold_open_all_remaining_rewards.size() < 2:
		return
	_hold_open_all_active = true
	_hold_open_all_elapsed = 0.0
	_set_hold_open_all_progress(0.0)


func _cancel_hold_open_all() -> void:
	if not _hold_open_all_active:
		return
	_hold_open_all_active = false
	_hold_open_all_elapsed = 0.0
	_set_hold_open_all_progress(0.0)
	_reset_hold_open_all_feedback()


func _complete_hold_open_all() -> void:
	if not _awaiting_advance or _hold_open_all_remaining_rewards.size() < 2:
		_cancel_hold_open_all()
		return
	_hold_open_all_active = false
	_hold_open_all_elapsed = 0.0
	_open_all_requested = true
	_awaiting_advance = false
	_hide_hold_open_all_button()
	advance_requested.emit()


func _event_over_hold_open_all_button(event: InputEvent) -> bool:
	if hold_open_all_button == null or not is_instance_valid(hold_open_all_button):
		return false
	if not hold_open_all_button.visible or hold_open_all_button.disabled:
		return false
	var event_position: Vector2
	if event is InputEventMouseButton:
		event_position = (event as InputEventMouseButton).position
	elif event is InputEventScreenTouch:
		event_position = (event as InputEventScreenTouch).position
	else:
		return false
	return Rect2(hold_open_all_button.global_position, hold_open_all_button.size).has_point(event_position)


func _handle_hold_open_all_input(event: InputEvent) -> bool:
	if hold_open_all_button == null or not is_instance_valid(hold_open_all_button):
		return false
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.pressed and _event_over_hold_open_all_button(event):
			_begin_hold_open_all()
			_mark_input_handled()
			return true
		if not mouse_event.pressed and _hold_open_all_active:
			_cancel_hold_open_all()
			_mark_input_handled()
			return true
	if event is InputEventScreenTouch:
		var touch_event := event as InputEventScreenTouch
		if touch_event.pressed and _event_over_hold_open_all_button(event):
			_begin_hold_open_all()
			_mark_input_handled()
			return true
		if not touch_event.pressed and _hold_open_all_active:
			_cancel_hold_open_all()
			_mark_input_handled()
			return true
	if event is InputEventScreenDrag and _hold_open_all_active:
		var drag_event := event as InputEventScreenDrag
		if not Rect2(hold_open_all_button.global_position, hold_open_all_button.size).has_point(drag_event.position):
			_cancel_hold_open_all()
		_mark_input_handled()
		return true
	return false


func _mark_input_handled() -> void:
	var viewport := get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()


func _apply_hold_open_all_feedback(progress: float) -> void:
	if chest_group != null:
		var base_scale := _default_scale(chest_group)
		chest_group.scale = base_scale * (1.0 + progress * 0.025)
		chest_group.rotation_degrees = sin(float(Time.get_ticks_msec()) * 0.032) * 2.1 * progress
	if chest_flash != null:
		chest_flash.visible = true
		_set_alpha(chest_flash, 0.12 + progress * 0.36)


func _reset_hold_open_all_feedback() -> void:
	if chest_group != null:
		chest_group.scale = _default_scale(chest_group)
		chest_group.rotation_degrees = _default_rotation(chest_group)
	if chest_flash != null:
		chest_flash.visible = false
		_set_alpha(chest_flash, 0.0)


func _play_open_all_burst(rewards: Array[Dictionary]) -> void:
	if rewards.is_empty():
		return
	_clear_open_all_burst_icons()
	_clear_open_all_burst_fx()
	title_label.text = "TREASURE RAIN"
	prompt_label.visible = false
	panel.visible = false
	_hide_reward_icons()
	chest_group.visible = true
	chest_closed.visible = false
	chest_open.visible = true
	chest_flash.visible = true
	_set_alpha(chest_flash, 0.95)
	chest_flash.scale = _default_scale(chest_flash) * 0.35
	_play_profiled_sfx(chest_open_sfx)
	_play_profiled_sfx(chest_reward_sfx)

	_spawn_chest_light_rays(1.15, true)
	_spawn_open_all_chest_glow()

	var flash := create_tween()
	flash.tween_property(chest_flash, "scale", _default_scale(chest_flash) * 1.5, 0.18)
	flash.parallel().tween_property(chest_flash, "modulate:a", 0.0, 0.42)

	var visible_count := mini(rewards.size(), maxi(open_all_max_burst_icons, 1))
	var burst_seconds := clampf(open_all_burst_seconds, 0.2, 1.1)
	var rise_seconds := minf(0.22, burst_seconds * 0.22)
	var fall_seconds := minf(0.34, burst_seconds * 0.31)
	var bounce_up_seconds := minf(0.09, burst_seconds * 0.1)
	var bounce_down_seconds := minf(0.11, burst_seconds * 0.12)
	var fade_seconds := minf(0.08, burst_seconds * 0.1)
	var icon_motion_seconds := rise_seconds + fall_seconds + bounce_up_seconds + bounce_down_seconds + fade_seconds
	var stagger_seconds := 0.0
	if visible_count > 1:
		stagger_seconds = minf(0.04, maxf((burst_seconds - icon_motion_seconds) / float(visible_count - 1), 0.0))

	for reward_index: int in range(visible_count):
		var icon := _make_open_all_burst_icon(rewards[reward_index])
		if icon == null:
			continue
		_open_all_burst_icons.append(icon)
		add_child(icon)
		var launch := chest_group.position + Vector2(0.0, -34.0)
		var slot_ratio := 0.5
		if visible_count > 1:
			slot_ratio = float(reward_index) / float(visible_count - 1)
		var fan_x := lerpf(-230.0, 230.0, slot_ratio)
		var lane_wave := float((reward_index % 5) - 2)
		var peak := launch + Vector2(fan_x * 0.42, -190.0 - 20.0 * lane_wave)
		var land := Vector2(320.0 + fan_x, 780.0 + float(reward_index % 4) * 28.0)
		var bounce := land + Vector2(0.0, -30.0 - float(reward_index % 3) * 7.0)
		var target_scale := icon.scale
		icon.position = launch
		icon.scale = target_scale * 0.42
		icon.z_index = 86
		var spin := float((reward_index % 7) - 3) * 13.0
		_spawn_open_all_sparkles(launch, peak, land, reward_index, stagger_seconds)
		var icon_tween := create_tween()
		if stagger_seconds > 0.0:
			icon_tween.tween_interval(stagger_seconds * float(reward_index))
		icon_tween.tween_callback(Callable(icon, "show"))
		icon_tween.tween_property(icon, "position", peak, rise_seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		icon_tween.parallel().tween_property(icon, "scale", target_scale * 1.18, rise_seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		icon_tween.parallel().tween_property(icon, "modulate:a", 1.0, 0.08)
		icon_tween.tween_property(icon, "position", land, fall_seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		icon_tween.parallel().tween_property(icon, "scale", target_scale * 0.96, fall_seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		icon_tween.parallel().tween_property(icon, "rotation_degrees", icon.rotation_degrees + spin, fall_seconds)
		icon_tween.tween_property(icon, "position", bounce, bounce_up_seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		icon_tween.parallel().tween_property(icon, "scale", target_scale * 1.04, bounce_up_seconds)
		icon_tween.tween_property(icon, "position", land, bounce_down_seconds).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		icon_tween.tween_property(icon, "modulate:a", 0.0, fade_seconds)

	await get_tree().create_timer(burst_seconds).timeout
	chest_flash.visible = false
	_clear_open_all_burst_icons()
	_clear_open_all_burst_fx()


func _make_open_all_burst_icon(reward: Dictionary) -> Sprite2D:
	var display := _reward_display_data(reward)
	var icon_info := _reward_icon_info(reward, display)
	var texture := icon_info.get("texture", null) as Texture2D
	var rotated := bool(icon_info.get("rotated", false))
	if texture == null:
		var scene_icon := _scene_reward_icon_for_key(_reward_icon_key(reward, display))
		if scene_icon != null:
			texture = scene_icon.texture
			rotated = absf(scene_icon.rotation_degrees) > 45.0
	if texture == null:
		return null
	var icon := Sprite2D.new()
	icon.name = "OpenAllBurstIcon"
	icon.texture = texture
	icon.rotation_degrees = -90.0 if rotated else 0.0
	icon.scale = _fit_scale(texture, Vector2(94.0, 94.0))
	icon.modulate = Color(1.0, 1.0, 1.0, 0.0)
	icon.visible = false
	var glow := Sprite2D.new()
	glow.name = "RewardGlow"
	glow.texture = texture
	glow.scale = Vector2(1.45, 1.45)
	glow.modulate = Color(1.0, 0.68, 0.16, 0.34)
	glow.z_index = -1
	icon.add_child(glow)
	return icon


func _clear_open_all_burst_icons() -> void:
	for icon in _open_all_burst_icons:
		if icon != null and is_instance_valid(icon):
			icon.queue_free()
	_open_all_burst_icons.clear()


func _spawn_open_all_chest_glow() -> void:
	if chest_flash == null or chest_flash.texture == null:
		return
	var glow := Sprite2D.new()
	glow.name = "OpenAllChestGlow"
	glow.texture = chest_flash.texture
	glow.position = chest_group.position + Vector2(0.0, -18.0)
	glow.scale = Vector2(0.35, 0.35)
	glow.modulate = Color(1.0, 0.72, 0.22, 0.0)
	glow.z_index = 84
	add_child(glow)
	_open_all_burst_fx.append(glow)
	var tween := create_tween()
	tween.tween_property(glow, "modulate:a", 0.72, 0.08)
	tween.parallel().tween_property(glow, "scale", Vector2(2.15, 2.15), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(glow, "modulate:a", 0.0, 0.32)


func _spawn_open_all_sparkles(launch: Vector2, peak: Vector2, land: Vector2, reward_index: int, stagger_seconds: float) -> void:
	if chest_flash == null or chest_flash.texture == null:
		return
	var sparkle_count := 2
	for sparkle_index: int in range(sparkle_count):
		var sparkle := Sprite2D.new()
		sparkle.name = "OpenAllSparkle"
		sparkle.texture = chest_flash.texture
		sparkle.position = launch
		sparkle.scale = Vector2.ONE * (0.055 + 0.018 * float((reward_index + sparkle_index) % 3))
		sparkle.modulate = Color(1.0, 0.92, 0.48, 0.0)
		sparkle.z_index = 88
		add_child(sparkle)
		_open_all_burst_fx.append(sparkle)
		var drift := Vector2(float(((reward_index * 23 + sparkle_index * 41) % 90) - 45), float(-24 - ((reward_index + sparkle_index) % 3) * 16))
		var sparkle_peak := peak + drift
		var sparkle_end := land + Vector2(float(((reward_index * 31 + sparkle_index * 29) % 120) - 60), float(-70 - sparkle_index * 30))
		var sparkle_tween := create_tween()
		var delay := stagger_seconds * float(reward_index) + 0.025 * float(sparkle_index)
		if delay > 0.0:
			sparkle_tween.tween_interval(delay)
		sparkle_tween.tween_property(sparkle, "modulate:a", 0.92, 0.06)
		sparkle_tween.parallel().tween_property(sparkle, "position", sparkle_peak, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		sparkle_tween.parallel().tween_property(sparkle, "scale", sparkle.scale * 1.8, 0.18)
		sparkle_tween.tween_property(sparkle, "position", sparkle_end, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		sparkle_tween.parallel().tween_property(sparkle, "rotation_degrees", 80.0 + 20.0 * float(sparkle_index), 0.38)
		sparkle_tween.tween_property(sparkle, "modulate:a", 0.0, 0.16)


func _clear_open_all_burst_fx() -> void:
	for fx in _open_all_burst_fx:
		if fx != null and is_instance_valid(fx):
			fx.queue_free()
	_open_all_burst_fx.clear()


func _spawn_chest_light_rays(duration: float = 1.35, strong: bool = false) -> void:
	if chest_group == null:
		return
	_clear_chest_light_rays()
	var rays_root := Node2D.new()
	rays_root.name = "ChestLightRays"
	rays_root.position = Vector2(0.0, -38.0)
	rays_root.z_index = -1
	rays_root.z_as_relative = true
	chest_group.add_child(rays_root)
	_chest_light_ray_fx.append(rays_root)

	var ray_material := CanvasItemMaterial.new()
	ray_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var ray_count := 9 if strong else 7
	var alpha_base := 0.44 if strong else 0.32
	var height_base := 420.0 if strong else 340.0
	for ray_index: int in range(ray_count):
		var slot_ratio := 0.5
		if ray_count > 1:
			slot_ratio = float(ray_index) / float(ray_count - 1)
		var angle := lerpf(-33.0, 33.0, slot_ratio)
		var width := 22.0 + float((ray_index * 13) % 18)
		var height := height_base + float((ray_index * 37) % 90)
		var ray := Polygon2D.new()
		ray.name = "LightRay%d" % ray_index
		ray.material = ray_material
		ray.polygon = PackedVector2Array([
			Vector2(-width * 0.5, 6.0),
			Vector2(width * 0.5, 6.0),
			Vector2(0.0, -height),
		])
		ray.color = Color(1.0, 0.86, 0.34, 0.82)
		ray.rotation_degrees = angle
		ray.scale = Vector2(0.18, 0.18)
		ray.modulate = Color(1.0, 1.0, 1.0, 0.0)
		ray.z_index = -1
		ray.z_as_relative = true
		rays_root.add_child(ray)

		var ray_tween := create_tween()
		var delay := float(ray_index % 3) * 0.025
		if delay > 0.0:
			ray_tween.tween_interval(delay)
		ray_tween.tween_property(ray, "modulate:a", alpha_base + 0.06 * float(ray_index % 2), 0.14)
		ray_tween.parallel().tween_property(ray, "scale", Vector2(1.0 + 0.1 * float(ray_index % 2), 1.0), 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		ray_tween.parallel().tween_property(ray, "rotation_degrees", angle + lerpf(-4.0, 4.0, 1.0 - slot_ratio), duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		ray_tween.tween_interval(maxf(duration - 0.62, 0.12))
		ray_tween.tween_property(ray, "modulate:a", 0.0, 0.32)

	var core := Polygon2D.new()
	core.name = "LightCore"
	core.material = ray_material
	core.polygon = PackedVector2Array([
		Vector2(-92.0, 14.0),
		Vector2(92.0, 14.0),
		Vector2(34.0, -250.0),
		Vector2(-34.0, -250.0),
	])
	core.color = Color(1.0, 0.93, 0.54, 0.58 if strong else 0.44)
	core.scale = Vector2(0.2, 0.22)
	core.modulate = Color(1.0, 1.0, 1.0, 0.0)
	core.z_index = -2
	rays_root.add_child(core)
	var core_tween := create_tween()
	core_tween.tween_property(core, "modulate:a", 0.78 if strong else 0.55, 0.12)
	core_tween.parallel().tween_property(core, "scale", Vector2(1.0, 1.0), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	core_tween.tween_interval(maxf(duration - 0.5, 0.1))
	core_tween.tween_property(core, "modulate:a", 0.0, 0.3)


func _clear_chest_light_rays() -> void:
	for fx in _chest_light_ray_fx:
		if fx != null and is_instance_valid(fx):
			fx.queue_free()
	_chest_light_ray_fx.clear()


func _equipment_item(item_id: int) -> Dictionary:
	if item_id <= 0:
		return {}
	var manifest := _equipment_manifest()
	var items: Array = manifest.get("items", [])
	for item_variant in items:
		var item := _as_dictionary(item_variant)
		if _as_int(item.get("item_id", 0), 0) == item_id:
			return item
	return {}


func _equipment_manifest() -> Dictionary:
	if not _equipment_manifest_cache.is_empty():
		return _equipment_manifest_cache
	var file := FileAccess.open(ITEM_MANIFEST_PATH, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		_equipment_manifest_cache = (parsed as Dictionary).duplicate(true)
	return _equipment_manifest_cache


func _atlas_texture(atlas_set_name: String, frame_name: String) -> Dictionary:
	var key := "%s:%s" % [atlas_set_name, frame_name]
	if _texture_cache.has(key):
		return _texture_cache[key]
	var texture_path := ""
	var json_path := ""
	match atlas_set_name:
		"puzzle":
			texture_path = "res://ref/assets/medium/puzzle.png"
			json_path = "res://ref/assets/medium/puzzle_parsed.json"
		"reward":
			texture_path = "res://ref/assets/medium/reward.png"
			json_path = "res://ref/assets/medium/reward_parsed.json"
		"item_icon":
			texture_path = "res://ref/assets/medium/item_icon.png"
			json_path = "res://ref/assets/medium/item_icon_parsed.json"
		"result":
			texture_path = "res://ref/assets/medium/result.png"
			json_path = "res://ref/assets/medium/result_parsed.json"
		"stone":
			texture_path = "res://ref/sprites/stone.png"
			json_path = "res://ref/sprites/stone_parsed.json"
		_:
			return {}
	var base_texture := load(texture_path) as Texture2D
	if base_texture == null:
		return {}
	var frame := _atlas_frame(json_path, frame_name)
	if frame.is_empty():
		return {}
	var atlas := AtlasTexture.new()
	atlas.atlas = base_texture
	atlas.region = Rect2(
		float(frame.get("x", 0)),
		float(frame.get("y", 0)),
		float(frame.get("w", 0)),
		float(frame.get("h", 0))
	)
	atlas.filter_clip = true
	var result := {
		"texture": atlas,
		"rotated": bool(frame.get("rotated", false)),
	}
	_texture_cache[key] = result
	return result


func _atlas_frame(json_path: String, frame_name: String) -> Dictionary:
	if _atlas_meta_cache.has(json_path):
		var cached: Dictionary = _atlas_meta_cache[json_path]
		return _as_dictionary(cached.get(frame_name, {}))
	var file := FileAccess.open(json_path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	var lookup: Dictionary = {}
	if parsed is Dictionary:
		for sprite_variant in (parsed as Dictionary).get("sprites", []):
			var sprite := _as_dictionary(sprite_variant)
			var sprite_name := str(sprite.get("sprite_name", ""))
			if sprite_name != "":
				lookup[sprite_name] = sprite
	_atlas_meta_cache[json_path] = lookup
	return _as_dictionary(lookup.get(frame_name, {}))


func _fit_scale(texture: Texture2D, max_size: Vector2) -> Vector2:
	if texture == null:
		return Vector2.ONE
	var texture_size := texture.get_size()
	if texture_size.x <= 0.0 or texture_size.y <= 0.0:
		return Vector2.ONE
	var ratio := minf(max_size.x / texture_size.x, max_size.y / texture_size.y)
	return Vector2.ONE * ratio


func _apply_reward_motion_defaults() -> void:
	if reward_icon_host != null:
		reward_icon_host.position = _reward_host_target_position()
	for icon in _reward_icon_nodes():
		icon.position = _default_position(icon) + reward_icon_offset


func _hide_reward_icons() -> void:
	for icon in _reward_icon_nodes():
		icon.visible = false


func _set_reward_icons_alpha(alpha: float) -> void:
	for icon in _reward_icon_nodes():
		_set_alpha(icon, alpha)


func _reward_host_target_position() -> Vector2:
	if reward_icon_host == null:
		return Vector2.ZERO
	return _default_position(reward_icon_host) + reward_anchor_offset


func _reward_icon_target_position() -> Vector2:
	if reward_icon == null:
		return Vector2.ZERO
	return _default_position(reward_icon) + reward_icon_offset


func _reward_icon_target_scale() -> Vector2:
	if reward_icon == null:
		return Vector2.ONE
	if _is_atlas_fallback_reward_icon(reward_icon):
		return _fit_scale(reward_icon.texture, icon_fit_size)
	return _default_scale(reward_icon)


func _cache_defaults(node: Node) -> void:
	if node is CanvasItem:
		var item := node as CanvasItem
		_defaults[item] = {
			"position": item.position if item is Node2D or item is Control else Vector2.ZERO,
			"scale": item.scale if item is Node2D or item is Control else Vector2.ONE,
			"rotation_degrees": item.rotation_degrees if item is Node2D or item is Control else 0.0,
			"modulate": item.modulate,
			"visible": item.visible,
		}
	for child in node.get_children():
		_cache_defaults(child)


func _restore_defaults() -> void:
	for item_variant in _defaults.keys():
		var item := item_variant as CanvasItem
		if item == null or not is_instance_valid(item):
			continue
		var data: Dictionary = _defaults[item]
		if item is Node2D:
			(item as Node2D).position = data.get("position", Vector2.ZERO)
			(item as Node2D).scale = data.get("scale", Vector2.ONE)
			(item as Node2D).rotation_degrees = data.get("rotation_degrees", 0.0)
		elif item is Control:
			(item as Control).position = data.get("position", Vector2.ZERO)
			(item as Control).scale = data.get("scale", Vector2.ONE)
			(item as Control).rotation_degrees = data.get("rotation_degrees", 0.0)
		item.modulate = data.get("modulate", Color.WHITE)
		item.visible = bool(data.get("visible", true))


func _default_position(item: CanvasItem) -> Vector2:
	var data: Dictionary = _as_dictionary(_defaults.get(item, {}))
	return data.get("position", Vector2.ZERO)


func _default_scale(item: CanvasItem) -> Vector2:
	var data: Dictionary = _as_dictionary(_defaults.get(item, {}))
	return data.get("scale", Vector2.ONE)


func _default_rotation(item: CanvasItem) -> float:
	var data: Dictionary = _as_dictionary(_defaults.get(item, {}))
	return float(data.get("rotation_degrees", 0.0))


func _set_alpha(item: CanvasItem, alpha: float) -> void:
	if item == null:
		return
	var color := item.modulate
	color.a = alpha
	item.modulate = color


func _is_advance_event(event: InputEvent) -> bool:
	if event is InputEventMouseButton and event.pressed:
		return true
	if event is InputEventScreenTouch and event.pressed:
		return true
	if event.is_action_pressed("ui_accept"):
		return true
	return false


func _pretty_key(value: String) -> String:
	var words := value.replace("_", " ").replace("-", " ").strip_edges().split(" ", false)
	var output: PackedStringArray = []
	for word in words:
		if word.length() <= 0:
			continue
		output.append(word.substr(0, 1).to_upper() + word.substr(1).to_lower())
	return " ".join(output)


func _format_number(value: int) -> String:
	var text := str(value)
	var output := ""
	var count := 0
	for i in range(text.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			output = "," + output
		output = text[i] + output
		count += 1
	return output


func _as_int(value: Variant, fallback: int = 0) -> int:
	match typeof(value):
		TYPE_INT:
			return value
		TYPE_FLOAT:
			return int(value)
		TYPE_STRING:
			var text := (value as String).strip_edges()
			return int(text) if text.is_valid_int() else fallback
		_:
			return fallback


func _as_dictionary(value: Variant) -> Dictionary:
	return value.duplicate(true) if value is Dictionary else {}
