extends Node2D

const CardCatalogScript = preload("res://scripts/card_catalog.gd")
const CardFacePortraitScript = preload("res://scripts/card_face_portrait.gd")
const CardHoverGleamControllerScript = preload("res://scripts/card_hover_gleam_controller.gd")
const CARD_STANDARD_DECOR_SCENE = preload("res://scenes/CardStandardDecor.tscn")
const CARD_GLEAM_SHADER = preload("res://shaders/card_hover_gleam.gdshader")
const CHEST_REWARD_REVEAL_SCENE = preload("res://scenes/BattleEndChestRewardReveal.tscn")
const CARD_FRAME_TEXTURES := {
	"warrior": preload("res://ref/sprites/card_frame_hero_sword_m.png"),
	"mage": preload("res://ref/sprites/card_frame_hero_magic_m.png"),
	"archer": preload("res://ref/sprites/card_frame_hero_archer_m.png"),
	"thief": preload("res://ref/sprites/card_frame_hero_thief_m.png"),
}
const FALLBACK_CARD_ART := "res://ref/sprites/card_001.jpg"
const CARD_GRADE_BADGE_POSITION := Vector2(-12.0, 10.0)
const CARD_GRADE_BADGE_SIZE := Vector2(74.0, 54.0)
const MENU_BGM_PULL_DUCK_DB := -18.0
const MENU_BGM_PULL_DUCK_SECONDS := 0.18
const MENU_BGM_PULL_RESTORE_SECONDS := 0.22

@export var auto_play: bool = true
@export var click_to_advance_result: bool = true
@export var result_hold_seconds: float = 1.35
@export var test_reward_unlock_count: int = 1
@export var test_chest_reward_unlock_count: int = 3
@export var fallback_stage_exp_reward: int = 72
@export_group("Editor Tuning")
@export var marble_light_start_scale: Vector2 = Vector2(3.5, 1.0)
@export var marble_light_end_scale: Vector2 = Vector2(0.6, 0.6)
@export var shard_pop_distance: float = 24.0
@export var shard_fly_distance: float = 112.0
@export var card_name_overshoot: Vector2 = Vector2(-10.0, 0.0)

signal advance_requested
signal sequence_finished

@onready var result_layer: Node2D = $ResultLayer
@onready var reward_layer: Node2D = $RewardLayer
@onready var intro_group: Node2D = $RewardLayer/IntroOrbSequence
@onready var card_group: Node2D = $RewardLayer/CardOpenSequence
@onready var chest_open_sfx: AudioStreamPlayer = $Audio/ChestOpen
@onready var victory_sfx: AudioStreamPlayer = $Audio/UiVictory

var _card_catalog = CardCatalogScript.new()
var _texture_cache: Dictionary = {}
var _defaults: Dictionary = {}
var _running := false
var _awaiting_advance := false
var _leader_card: Dictionary = {}
var _reward_cards: Array[Dictionary] = []
var _reward_steps: Array[Dictionary] = []
var _active_reward_card: Dictionary = {}
var _stage_exp_reward := 0
var _chest_reward_reveal: Node = null
var _sequence_override: Dictionary = {}
var _sequence_result_text := ""
var _sequence_show_result_layer := true
var _sequence_click_to_advance_result := true
var _frame_texture_cache: Dictionary = {}
var _frame_lookup_cache: Dictionary = {}
var _atlas_image_cache: Dictionary = {}
var _menu_bgm_ducked := false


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
	_ensure_card_display_hosts()
	_ensure_chest_reward_reveal()
	_cache_defaults(self)
	_resolve_reward_sequence()
	_apply_result_card(_leader_card)
	if not _reward_cards.is_empty():
		_apply_reward_card(_reward_cards[0])
	_prepare_initial_state()
	if auto_play:
		call_deferred("play_sequence")


func _input(event: InputEvent) -> void:
	if not _is_advance_event(event):
		return
	if not is_visible_in_tree():
		return
	var viewport := get_viewport()
	if _awaiting_advance:
		_awaiting_advance = false
		advance_requested.emit()
		if viewport != null:
			viewport.set_input_as_handled()
		return
	if _running:
		if viewport != null:
			viewport.set_input_as_handled()


func play_reward_sequence(sequence: Dictionary = {}) -> void:
	_sequence_override = sequence.duplicate(true)
	await play_sequence()
	_sequence_override.clear()


func reset_sequence_state() -> void:
	_awaiting_advance = false
	_running = false
	_sequence_override.clear()
	_active_reward_card.clear()
	_restore_menu_bgm_after_sequence()
	if chest_open_sfx != null:
		chest_open_sfx.stop()
	if victory_sfx != null:
		victory_sfx.stop()
	if _chest_reward_reveal != null and is_instance_valid(_chest_reward_reveal):
		if _chest_reward_reveal.has_method("reset_sequence_state"):
			_chest_reward_reveal.call("reset_sequence_state")
		else:
			_chest_reward_reveal.visible = false
	if _defaults.size() > 0:
		_restore_defaults()
	if result_layer != null and reward_layer != null:
		_prepare_initial_state()
	visible = false


func play_sequence() -> void:
	if _running:
		return
	_running = true
	_awaiting_advance = false
	_duck_menu_bgm_for_sequence()
	_restore_defaults()
	_resolve_reward_sequence()
	if not _sequence_override.has("stage_exp_reward"):
		_stage_exp_reward = _resolve_stage_exp_reward()
	_apply_result_card(_leader_card)
	_prepare_initial_state()

	if _sequence_show_result_layer:
		result_layer.visible = true
		_play_result_glow_release()
		_refresh_result_text()
		_play_profiled_sfx(victory_sfx)

	if _reward_steps.is_empty():
		if _sequence_show_result_layer:
			if _sequence_click_to_advance_result:
				await _wait_for_advance()
			else:
				await get_tree().create_timer(result_hold_seconds).timeout
			result_layer.visible = false
		_awaiting_advance = false
		_running = false
		_restore_menu_bgm_after_sequence()
		sequence_finished.emit()
		return

	if _sequence_show_result_layer:
		if _sequence_click_to_advance_result:
			await _wait_for_advance()
		else:
			await get_tree().create_timer(result_hold_seconds).timeout

	result_layer.visible = false
	reward_layer.visible = true
	var reward_index := 0
	while reward_index < _reward_steps.size():
		var reward_step: Dictionary = _reward_steps[reward_index]
		if str(reward_step.get("reveal_kind", "")) == "card":
			_active_reward_card = _as_dictionary(reward_step.get("card", {})).duplicate(true)
			_apply_reward_card(_active_reward_card)
			await _play_intro_orb_sequence()
			await _play_card_open_sequence()
			await _wait_for_advance()
			reward_index += 1
		else:
			var chest_rewards: Array[Dictionary] = []
			while reward_index < _reward_steps.size():
				var chest_step: Dictionary = _reward_steps[reward_index]
				if str(chest_step.get("reveal_kind", "")) == "card":
					break
				var reward := _as_dictionary(chest_step.get("reward", {})).duplicate(true)
				if not reward.is_empty():
					chest_rewards.append(reward)
				reward_index += 1
			await _play_chest_reward_reveals(chest_rewards)
	_awaiting_advance = false
	_running = false
	_restore_menu_bgm_after_sequence()
	sequence_finished.emit()


func _prepare_initial_state() -> void:
	result_layer.visible = false
	reward_layer.visible = false
	intro_group.visible = false
	card_group.visible = false
	if _chest_reward_reveal != null and is_instance_valid(_chest_reward_reveal):
		_chest_reward_reveal.visible = false
	_set_alpha($RewardLayer/IntroOrbSequence/DarkOverlay, 0.0)
	_set_alpha($RewardLayer/CardOpenSequence/DarkOverlay, 0.66)
	_hide_many([
		$RewardLayer/IntroOrbSequence/MagicUi0,
		$RewardLayer/IntroOrbSequence/CardDropParticleApprox,
		$RewardLayer/IntroOrbSequence/MarbleOrb,
		$RewardLayer/IntroOrbSequence/MarbleLight,
		$RewardLayer/IntroOrbSequence/MarbleLight1CallbackFlash,
		$RewardLayer/IntroOrbSequence/MarbleLight2A,
		$RewardLayer/IntroOrbSequence/MarbleLight2B,
		$RewardLayer/IntroOrbSequence/TopBurstEffectImg1,
		$RewardLayer/IntroOrbSequence/RewardTitleLabel,
		$RewardLayer/CardOpenSequence/LightningA0,
		$RewardLayer/CardOpenSequence/LightningA1,
		$RewardLayer/CardOpenSequence/CardGlowSkilleffectui1,
		$RewardLayer/CardOpenSequence/RewardCardGroup,
		$RewardLayer/CardOpenSequence/FireworksApprox,
		$RewardLayer/CardOpenSequence/TopBurstEffectImg1,
		$RewardLayer/CardOpenSequence/TopMarbleLight,
		$RewardLayer/CardOpenSequence/RarityBannerUltraRare,
		$RewardLayer/CardOpenSequence/RarityBannerUltraRareWhiteFlash,
		$RewardLayer/CardOpenSequence/CardNameLabel,
		$RewardLayer/CardOpenSequence/AtkPanel,
		$RewardLayer/CardOpenSequence/HpForPanel,
	])
	for shard in $RewardLayer/IntroOrbSequence/MarblePieces.get_children():
		if shard is CanvasItem:
			shard.visible = false
	for particle_node in [
		$RewardLayer/IntroOrbSequence/CardDropParticleApprox,
		$RewardLayer/CardOpenSequence/FireworksApprox,
	]:
		if particle_node is CPUParticles2D:
			particle_node.emitting = false


func _play_intro_orb_sequence() -> void:
	intro_group.visible = true
	_play_profiled_sfx(chest_open_sfx)

	var bg := $RewardLayer/IntroOrbSequence/TempleBg
	var bg_tween := create_tween()
	bg_tween.tween_interval(1.8)
	bg_tween.tween_property(bg, "scale", _default_scale(bg) * 1.7, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	var dark := $RewardLayer/IntroOrbSequence/DarkOverlay
	var dark_tween := create_tween()
	dark_tween.tween_interval(1.2)
	dark_tween.tween_property(dark, "modulate:a", 1.0, 0.6)

	var magic := $RewardLayer/IntroOrbSequence/MagicUi0
	magic.visible = false
	_set_alpha(magic, 0.0)
	var magic_tween := create_tween()
	magic_tween.tween_interval(0.2)
	magic_tween.tween_callback(func() -> void: magic.visible = true)
	magic_tween.tween_property(magic, "modulate:a", 1.0, 0.1)
	magic_tween.parallel().tween_property(magic, "rotation", magic.rotation + TAU, 2.4)

	var drop := $RewardLayer/IntroOrbSequence/CardDropParticleApprox
	var drop_tween := create_tween()
	drop_tween.tween_interval(1.2)
	drop_tween.tween_callback(func() -> void: drop.visible = true)
	drop_tween.tween_interval(1.45)
	drop_tween.tween_callback(func() -> void: drop.visible = false)

	var orb := $RewardLayer/IntroOrbSequence/MarbleOrb
	orb.visible = false
	orb.scale = _default_scale(orb) * 0.6
	var orb_tween := create_tween()
	orb_tween.tween_interval(1.9)
	orb_tween.tween_callback(func() -> void:
		orb.visible = true
		if orb is AnimatedSprite2D:
			orb.play("default")
	)
	orb_tween.tween_property(orb, "scale", _default_scale(orb), 0.1)
	orb_tween.tween_interval(0.6)
	orb_tween.tween_callback(func() -> void: orb.visible = false)

	var light := $RewardLayer/IntroOrbSequence/MarbleLight
	var light_tween := create_tween()
	light.scale = marble_light_start_scale
	_set_alpha(light, 1.0)
	var light_end := _local_anchor_position(
		"RewardLayer/IntroOrbSequence/EditableAnimationAnchors/MarbleLightEnd",
		light.get_parent(),
		_default_position(light) + Vector2(0, -120)
	)
	light_tween.tween_interval(1.2)
	light_tween.tween_callback(func() -> void: light.visible = true)
	light_tween.tween_property(light, "position", light_end, 0.4)
	light_tween.parallel().tween_property(light, "scale", marble_light_end_scale, 0.4)
	light_tween.tween_property(light, "modulate:a", 0.0, 0.1)
	light_tween.tween_callback(func() -> void: light.visible = false)

	for flare in [$RewardLayer/IntroOrbSequence/MarbleLight2A, $RewardLayer/IntroOrbSequence/MarbleLight2B]:
		_play_flare_strip(flare)

	var pieces_root := $RewardLayer/IntroOrbSequence/MarblePieces
	for shard in pieces_root.get_children():
		if shard is Node2D:
			_play_orb_shard(shard)

	var callback_flash := $RewardLayer/IntroOrbSequence/MarbleLight1CallbackFlash
	var callback_tween := create_tween()
	callback_flash.scale = _default_scale(callback_flash) * 0.25
	_set_alpha(callback_flash, 0.0)
	callback_tween.tween_interval(2.5)
	callback_tween.tween_callback(func() -> void: callback_flash.visible = true)
	callback_tween.tween_property(callback_flash, "modulate:a", 1.0, 0.1)
	callback_tween.parallel().tween_property(callback_flash, "scale", _default_scale(callback_flash) * 1.8, 0.1)
	callback_tween.tween_property(callback_flash, "modulate:a", 0.0, 0.4)

	var title := $RewardLayer/IntroOrbSequence/RewardTitleLabel
	var top_burst := $RewardLayer/IntroOrbSequence/TopBurstEffectImg1
	var title_tween := create_tween()
	title_tween.tween_interval(0.7)
	title_tween.tween_callback(func() -> void:
		top_burst.visible = true
		title.visible = true
	)
	title_tween.tween_property(top_burst, "scale", _default_scale(top_burst), 0.3).from(Vector2.ZERO)

	await get_tree().create_timer(3.15).timeout
	intro_group.visible = false


func _play_card_open_sequence() -> void:
	card_group.visible = true

	_flash_lightning($RewardLayer/CardOpenSequence/LightningA0, 0.1)
	_flash_lightning($RewardLayer/CardOpenSequence/LightningA1, 0.2)

	var glow := $RewardLayer/CardOpenSequence/CardGlowSkilleffectui1
	glow.visible = true
	glow.scale = _default_scale(glow) * 0.3
	_set_alpha(glow, 1.0)
	var glow_tween := create_tween()
	glow_tween.tween_property(glow, "scale", _default_scale(glow) * 2.8, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	glow_tween.tween_property(glow, "scale", _default_scale(glow) * 1.4, 0.1)

	var reward_card := $RewardLayer/CardOpenSequence/RewardCardGroup
	reward_card.visible = false
	reward_card.scale = _default_scale(reward_card) * 1.34
	_set_alpha(reward_card, 0.0)
	var card_tween := create_tween()
	card_tween.tween_interval(1.0)
	card_tween.tween_callback(func() -> void: reward_card.visible = true)
	card_tween.tween_property(reward_card, "scale", _default_scale(reward_card), 0.1)
	card_tween.parallel().tween_property(reward_card, "modulate:a", 1.0, 0.1)
	card_tween.parallel().tween_property(glow, "modulate:a", 0.0, 0.18)
	card_tween.tween_callback(func() -> void: glow.visible = false)

	var fireworks := $RewardLayer/CardOpenSequence/FireworksApprox as CPUParticles2D
	fireworks.visible = false
	fireworks.emitting = false
	var fireworks_tween := create_tween()
	fireworks_tween.tween_interval(0.6)
	fireworks_tween.tween_callback(func() -> void: _spray_fireworks_burst(fireworks))
	fireworks_tween.tween_interval(0.32)
	fireworks_tween.tween_callback(func() -> void: _spray_fireworks_burst(fireworks))
	fireworks_tween.tween_interval(1.25)
	fireworks_tween.tween_callback(func() -> void:
		fireworks.emitting = false
		fireworks.visible = false
	)

	var top_burst := $RewardLayer/CardOpenSequence/TopBurstEffectImg1
	var top_light := $RewardLayer/CardOpenSequence/TopMarbleLight
	var top_tween := create_tween()
	top_tween.tween_interval(0.7)
	top_tween.tween_callback(func() -> void: top_burst.visible = true)
	top_tween.tween_property(top_burst, "scale", _default_scale(top_burst) * 1.5, 0.3).from(Vector2.ZERO)
	top_tween.tween_property(top_burst, "scale", _default_scale(top_burst), 0.1)

	var top_light_tween := create_tween()
	top_light_tween.tween_interval(1.0)
	top_light_tween.tween_callback(func() -> void: top_light.visible = true)
	top_light_tween.tween_property(top_light, "scale", Vector2(17.4, 0.07), 0.1)
	top_light_tween.parallel().tween_property(top_light, "modulate:a", 0.0, 0.1)
	top_light_tween.tween_callback(func() -> void: top_light.visible = false)

	_show_rarity_and_stats()
	await get_tree().create_timer(2.25).timeout


func _spray_fireworks_burst(fireworks: CPUParticles2D) -> void:
	if fireworks == null:
		return
	fireworks.visible = true
	fireworks.emitting = false
	fireworks.restart()
	fireworks.emitting = true


func _show_rarity_and_stats() -> void:
	var rarity := $RewardLayer/CardOpenSequence/RarityBannerUltraRare
	var rarity_w := $RewardLayer/CardOpenSequence/RarityBannerUltraRareWhiteFlash
	var name_label := $RewardLayer/CardOpenSequence/CardNameLabel
	var atk_panel := $RewardLayer/CardOpenSequence/AtkPanel
	var hp_panel := $RewardLayer/CardOpenSequence/HpForPanel
	var card := _active_reward_card if not _active_reward_card.is_empty() else _leader_card
	var rarity_texture := _rarity_banner_texture(card)
	if rarity_texture != null:
		rarity.texture = rarity_texture
		rarity_w.texture = rarity_texture
	name_label.text = str(card.get("name", "CARD"))
	($RewardLayer/CardOpenSequence/AtkPanel/AtkValue as Label).text = str(_as_int(card.get("atk", card.get("attack", 0)), 0))
	($RewardLayer/CardOpenSequence/HpForPanel/HpValue as Label).text = str(_as_int(card.get("hp", 0), 0))
	($RewardLayer/CardOpenSequence/HpForPanel/ForValue as Label).text = str(_card_force(card))

	var rarity_tween := create_tween()
	var banner_scale := _rarity_banner_scale(rarity_texture)
	for item in [rarity, rarity_w]:
		item.visible = false
		item.rotation = _default_rotation(item)
		item.scale = _default_scale(item) * banner_scale * 1.15
		_set_alpha(item, 1.0)
	rarity_tween.tween_interval(0.9)
	rarity_tween.tween_callback(func() -> void:
		rarity.visible = true
		rarity_w.visible = true
	)
	rarity_tween.tween_property(rarity, "scale", _default_scale(rarity) * banner_scale * 0.95, 0.1)
	rarity_tween.parallel().tween_property(rarity_w, "scale", _default_scale(rarity_w) * banner_scale * 0.95, 0.1)
	rarity_tween.tween_property(rarity, "scale", _default_scale(rarity) * banner_scale, 0.1)
	rarity_tween.parallel().tween_property(rarity_w, "modulate:a", 0.0, 0.1)

	var name_start: Vector2 = _local_anchor_position(
		"RewardLayer/CardOpenSequence/EditableAnimationAnchors/CardNameSlideStart",
		name_label.get_parent(),
		_default_position(name_label) + Vector2(180, 0)
	)
	name_label.position = name_start
	name_label.visible = false
	var name_tween := create_tween()
	name_tween.tween_interval(1.1)
	name_tween.tween_callback(func() -> void: name_label.visible = true)
	name_tween.tween_property(name_label, "position", _default_position(name_label) + card_name_overshoot, 0.1)
	name_tween.tween_property(name_label, "position", _default_position(name_label), 0.1)

	for panel in [atk_panel, hp_panel]:
		panel.visible = false
	atk_panel.position = _local_anchor_position(
		"RewardLayer/CardOpenSequence/EditableAnimationAnchors/AtkPanelSlideStart",
		atk_panel.get_parent(),
		_default_position(atk_panel) + Vector2(320, 0)
	)
	hp_panel.position = _local_anchor_position(
		"RewardLayer/CardOpenSequence/EditableAnimationAnchors/HpForPanelSlideStart",
		hp_panel.get_parent(),
		_default_position(hp_panel) + Vector2(320, 0)
	)
	var panel_tween := create_tween()
	panel_tween.tween_interval(1.1)
	panel_tween.tween_callback(func() -> void: atk_panel.visible = true)
	panel_tween.tween_property(atk_panel, "position", _default_position(atk_panel), 0.1)
	panel_tween.tween_interval(0.1)
	panel_tween.tween_callback(func() -> void: hp_panel.visible = true)
	panel_tween.tween_property(hp_panel, "position", _default_position(hp_panel), 0.1)


func _is_advance_event(event: InputEvent) -> bool:
	if event.is_action_pressed("ui_accept"):
		return true
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		return mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed
	if event is InputEventScreenTouch:
		return (event as InputEventScreenTouch).pressed
	return false


func _wait_for_advance() -> void:
	_awaiting_advance = true
	await advance_requested


func _refresh_result_text() -> void:
	var label := $ResultLayer/ResultInfoPanel/ResultInfoText as Label
	if _sequence_result_text.strip_edges() != "":
		label.text = _sequence_result_text
		return
	var exp_gain := _stage_exp_reward if _stage_exp_reward > 0 else fallback_stage_exp_reward
	var reward_count := _reward_steps.size()
	if reward_count <= 0:
		label.text = "YOU WON\nPlayer EXP +%d\nNo sealed rewards found." % exp_gain
		return
	label.text = "YOU WON\nPlayer EXP +%d\nClick to open %d sealed reward%s." % [
		exp_gain,
		reward_count,
		"" if reward_count == 1 else "s",
	]


func _play_result_glow_release() -> void:
	var glow := $ResultLayer/ResultCardGlow as CanvasItem
	if glow == null:
		return
	glow.visible = true
	_set_alpha(glow, 1.0)
	var tween := create_tween()
	tween.tween_interval(0.22)
	tween.tween_property(glow, "modulate:a", 0.0, 0.28)
	tween.tween_callback(func() -> void: glow.visible = false)


func _resolve_stage_exp_reward() -> int:
	var reward_bundle := _current_battle_reward_bundle()
	if reward_bundle.is_empty():
		return maxi(fallback_stage_exp_reward, 0)
	return _configured_reward_amount(reward_bundle, "exp", maxi(fallback_stage_exp_reward, 0), _current_battle_first_clear())


func _current_battle_reward_bundle() -> Dictionary:
	var config := _current_battle_config_snapshot()
	var rewards_variant: Variant = config.get("rewards", {})
	if rewards_variant is Dictionary:
		return (rewards_variant as Dictionary).duplicate(true)
	return {}


func _current_battle_config_snapshot() -> Dictionary:
	var state := get_node_or_null("/root/GameState")
	if state != null and state.has_method("get_pending_battle_config"):
		var config_variant: Variant = state.call("get_pending_battle_config")
		if config_variant is Dictionary:
			return (config_variant as Dictionary).duplicate(true)
	return {}


func _current_battle_first_clear() -> bool:
	var config := _current_battle_config_snapshot()
	for key in ["first_clear", "is_first_clear", "first_clear_bonus"]:
		if config.has(key):
			return _safe_bool(config.get(key, false))
	return false


func _configured_reward_amount(rewards: Dictionary, key: String, fallback: int, first_clear: bool) -> int:
	if rewards.is_empty():
		return fallback
	if first_clear:
		var first_clear_value := _as_int(rewards.get("%s_first_clear" % key, -1), -1)
		if first_clear_value >= 0:
			return first_clear_value
	var repeat_value := _as_int(rewards.get("%s_repeat" % key, -1), -1)
	if repeat_value >= 0:
		return repeat_value
	var base_value := _as_int(rewards.get(key, -1), -1)
	if base_value >= 0:
		return base_value
	return fallback


func _resolve_reward_sequence() -> void:
	_sequence_result_text = ""
	_sequence_show_result_layer = true
	_sequence_click_to_advance_result = click_to_advance_result
	if not _sequence_override.is_empty():
		_resolve_override_reward_sequence(_sequence_override)
		return
	_resolve_reward_cards()


func _resolve_override_reward_sequence(sequence: Dictionary) -> void:
	_leader_card = _as_dictionary(sequence.get("leader_card", {})).duplicate(true)
	if _leader_card.is_empty():
		_leader_card = _as_dictionary(sequence.get("display_card", {})).duplicate(true)
	_stage_exp_reward = maxi(_as_int(sequence.get("stage_exp_reward", fallback_stage_exp_reward), fallback_stage_exp_reward), 0)
	_sequence_result_text = str(sequence.get("result_text", "")).strip_edges()
	_sequence_show_result_layer = _safe_bool(sequence.get("show_result_layer", true))
	_sequence_click_to_advance_result = _safe_bool(sequence.get("click_to_advance_result", click_to_advance_result))
	_reward_cards.clear()
	_reward_steps.clear()

	var steps_variant: Variant = sequence.get("reward_steps", [])
	if steps_variant is Array:
		for step_variant: Variant in steps_variant:
			if step_variant is not Dictionary:
				continue
			var step := _normalize_reward_step(step_variant as Dictionary)
			if step.is_empty():
				continue
			_reward_steps.append(step)
			if str(step.get("reveal_kind", "")) == "card":
				var card := _as_dictionary(step.get("card", {}))
				if not card.is_empty():
					_reward_cards.append(card.duplicate(true))
					if _leader_card.is_empty():
						_leader_card = card.duplicate(true)

	if _safe_bool(sequence.get("prefer_reward_card_as_leader", false)) and not _reward_cards.is_empty():
		_leader_card = (_reward_cards[0] as Dictionary).duplicate(true)
	if _leader_card.is_empty():
		_leader_card = _fallback_catalog_card()


func _normalize_reward_step(step: Dictionary) -> Dictionary:
	var reveal_kind := str(step.get("reveal_kind", step.get("kind", ""))).strip_edges().to_lower()
	if reveal_kind == "card":
		var card := _as_dictionary(step.get("card", step.get("reward_card", {}))).duplicate(true)
		if card.is_empty():
			return {}
		return {
			"reveal_kind": "card",
			"card": card,
		}
	var reward := _as_dictionary(step.get("reward", step)).duplicate(true)
	if reward.is_empty():
		return {}
	return {
		"reveal_kind": "chest",
		"reward": reward,
	}


func _resolve_reward_cards() -> void:
	var party_cards := _live_party_cards()
	_leader_card = {}
	for party_card: Dictionary in party_cards:
		if not party_card.is_empty():
			_leader_card = party_card.duplicate(true)
			break
	if _leader_card.is_empty():
		_leader_card = _fallback_catalog_card()

	_reward_cards.clear()
	_reward_steps.clear()
	var reward_count := maxi(test_reward_unlock_count, 0)
	if reward_count > 0:
		for party_card: Dictionary in party_cards:
			if _reward_cards.size() >= reward_count:
				break
			if party_card.is_empty():
				continue
			_reward_cards.append(party_card.duplicate(true))
		while _reward_cards.size() < reward_count:
			_reward_cards.append(_fallback_catalog_card())
		for reward_card: Dictionary in _reward_cards:
			_reward_steps.append({
				"reveal_kind": "card",
				"card": reward_card.duplicate(true),
			})

	for chest_reward: Dictionary in _resolve_chest_reward_steps():
		_reward_steps.append({
			"reveal_kind": "chest",
			"reward": chest_reward.duplicate(true),
		})


func _resolve_chest_reward_steps() -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	for row: Dictionary in _current_battle_reward_rows():
		if _is_card_reward_row(row):
			continue
		steps.append(row.duplicate(true))
	if steps.is_empty():
		var fallback_steps := _fallback_chest_reward_steps()
		var fallback_count := mini(maxi(test_chest_reward_unlock_count, 0), fallback_steps.size())
		for index: int in range(fallback_count):
			steps.append((fallback_steps[index] as Dictionary).duplicate(true))
	return steps


func _current_battle_reward_rows() -> Array[Dictionary]:
	var reward_bundle := _current_battle_reward_bundle()
	var rows: Array[Dictionary] = []
	if reward_bundle.is_empty():
		return rows
	_append_reward_step_rows(rows, reward_bundle.get("repeatable_rows", []))
	if _current_battle_first_clear():
		_append_reward_step_rows(rows, reward_bundle.get("clear_bonus_rows", []))
	_append_reward_step_rows(rows, reward_bundle.get("perfect_bonus_rows", []))
	return rows


func _append_reward_step_rows(target: Array[Dictionary], rows_variant: Variant) -> void:
	if rows_variant is not Array:
		return
	for row_variant: Variant in rows_variant:
		if row_variant is Dictionary:
			target.append((row_variant as Dictionary).duplicate(true))


func _is_card_reward_row(row: Dictionary) -> bool:
	var grant_kind := str(row.get("grant_kind", "")).strip_edges().to_lower()
	return grant_kind in ["catalog_card", "random_card"]


func _fallback_chest_reward_steps() -> Array[Dictionary]:
	return [
		{
			"grant_kind": "profile_counter",
			"profile_key": "gold",
			"label": "Gold",
			"amount": 1500,
			"source": "test",
		},
		{
			"grant_kind": "profile_counter",
			"profile_key": "gems",
			"label": "Gems",
			"amount": 3,
			"source": "test",
		},
		{
			"grant_kind": "equipment_item",
			"item_id": 1,
			"label": "Wooden Sword",
			"amount": 1,
			"source": "test",
		},
		{
			"grant_kind": "profile_counter",
			"profile_key": "battle_coin",
			"label": "Battle Coin",
			"amount": 25,
			"source": "test",
		},
		{
			"grant_kind": "profile_counter",
			"profile_key": "battle_wine",
			"label": "Battle Wine",
			"amount": 1,
			"source": "test",
		},
	]


func _live_party_cards() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var state := get_node_or_null("/root/GameState")
	if state != null and state.has_method("get_active_party_cards"):
		var party_variant: Variant = state.call("get_active_party_cards")
		if party_variant is Array:
			for card_variant: Variant in party_variant:
				if card_variant is Dictionary:
					result.append(_enrich_card(card_variant as Dictionary))
	if result.is_empty() and state != null and state.has_method("get_owned_cards_snapshot"):
		var owned_variant: Variant = state.call("get_owned_cards_snapshot")
		if owned_variant is Array:
			for card_variant: Variant in owned_variant:
				if card_variant is Dictionary:
					result.append(_enrich_card(card_variant as Dictionary))
					if result.size() >= 4:
						break
	return result


func _fallback_catalog_card() -> Dictionary:
	var fallback := _card_catalog.find_card_by_id(13)
	if fallback.is_empty():
		fallback = _card_catalog.find_card_by_id(1)
	if fallback.is_empty():
		var all_cards := _card_catalog.get_all_cards()
		if not all_cards.is_empty() and all_cards[0] is Dictionary:
			fallback = all_cards[0] as Dictionary
	if fallback.is_empty():
		fallback = {
			"id": 1,
			"name": "Temple Knight",
			"rarity": "R",
			"class_name": "warrior",
			"role_name": "warrior",
			"class_index": 0,
			"stars": 3,
			"level": 1,
			"atk": 44,
			"hp": 180,
			"art_path": FALLBACK_CARD_ART,
		}
	return _enrich_card(fallback)


func _enrich_card(card: Dictionary) -> Dictionary:
	if card.is_empty():
		return {}
	var enriched := card.duplicate(true)
	if _card_catalog != null:
		enriched = _card_catalog.enrich_owned_card(enriched)
	if str(enriched.get("rarity", "")).strip_edges() == "":
		enriched["rarity"] = "N"
	if not enriched.has("stars"):
		enriched["stars"] = _stars_from_rarity(str(enriched.get("rarity", "N")))
	if not enriched.has("level"):
		enriched["level"] = 1
	return enriched


func _apply_result_card(card: Dictionary) -> void:
	_apply_leader_exp_face_banner(card)
	var leader_host := ($ResultLayer/ResultCardGroup as Node).get_node_or_null("LeaderCardHoverHost") as Control
	if leader_host != null:
		leader_host.visible = false
	for old_name in ["currecnt party leader card art", "current party leader card boarder_", "CardArt", "CardFrame"]:
		var old_node := ($ResultLayer/ResultCardGroup as Node).get_node_or_null(old_name) as CanvasItem
		if old_node != null:
			old_node.visible = false


func _apply_reward_card(card: Dictionary) -> void:
	_apply_card_to_hover_host($RewardLayer/CardOpenSequence/RewardCardGroup, "RewardCardHoverHost", card, true)
	for old_name in ["CardArt", "CardFrame"]:
		var old_node := ($RewardLayer/CardOpenSequence/RewardCardGroup as Node).get_node_or_null(old_name) as CanvasItem
		if old_node != null:
			old_node.visible = false


func _ensure_card_display_hosts() -> void:
	_ensure_host_decor($ResultLayer/ResultCardGroup/LeaderCardHoverHost)
	_ensure_host_decor($RewardLayer/CardOpenSequence/RewardCardGroup/RewardCardHoverHost)


func _apply_leader_exp_face_banner(card: Dictionary) -> void:
	var group := $ResultLayer/ResultCardGroup as Node2D
	if group == null or card.is_empty():
		return
	var banner := group.get_node_or_null("LeaderFaceBattleBanner") as Control
	if banner == null:
		banner = Control.new()
		banner.name = "LeaderFaceBattleBanner"
		banner.position = Vector2(-230.0, -86.0)
		banner.size = Vector2(460.0, 172.0)
		banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		group.add_child(banner)
		var bg := ColorRect.new()
		bg.name = "Bg"
		bg.position = Vector2.ZERO
		bg.size = banner.size
		bg.color = Color(0.03, 0.025, 0.018, 0.86)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		banner.add_child(bg)
		var portrait: TextureRect = CardFacePortraitScript.new()
		portrait.name = "LeaderFaceBattlePortrait"
		portrait.position = Vector2(20.0, 20.0)
		portrait.size = Vector2(420.0, 140.0)
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		banner.add_child(portrait)
		var label := Label.new()
		label.name = "LeaderExpLabel"
		label.position = Vector2(18.0, 124.0)
		label.size = Vector2(424.0, 34.0)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 20)
		label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.48, 1.0))
		label.text = "LEADER EXP"
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		banner.add_child(label)
	banner.visible = true
	var portrait := banner.get_node_or_null("LeaderFaceBattlePortrait") as TextureRect
	if portrait != null:
		_set_card_face_portrait_texture(portrait, _card_catalog_id_for_face_crop(card), "face_battle", _card_art_path(card))
	var label := banner.get_node_or_null("LeaderExpLabel") as Label
	if label != null:
		label.text = "LEADER EXP  %s" % str(card.get("name", "PARTY LEADER")).to_upper()


func _card_catalog_id_for_face_crop(card: Dictionary) -> int:
	return maxi(_as_int(card.get("catalog_id", card.get("asset_id", card.get("id", 0))), 0), 0)


func _set_card_face_portrait_texture(rect: TextureRect, catalog_id: int, crop_set: String, fallback_path: String = "") -> void:
	if rect == null:
		return
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	rect.clip_contents = true
	if not rect.has_method("set_card_id"):
		rect.set_script(CardFacePortraitScript)
	rect.set("fallback_texture_path", fallback_path)
	if rect.has_method("set_card_id") and catalog_id > 0:
		rect.call("set_card_id", catalog_id, crop_set)
	elif fallback_path.strip_edges() != "" and ResourceLoader.exists(fallback_path):
		rect.texture = load(fallback_path) as Texture2D
	else:
		rect.texture = null


func _ensure_chest_reward_reveal() -> Node:
	if _chest_reward_reveal != null and is_instance_valid(_chest_reward_reveal):
		return _chest_reward_reveal
	_chest_reward_reveal = CHEST_REWARD_REVEAL_SCENE.instantiate()
	_chest_reward_reveal.name = "ChestItemRewardReveal"
	add_child(_chest_reward_reveal)
	_chest_reward_reveal.visible = false
	if _chest_reward_reveal.has_method("set"):
		_chest_reward_reveal.set("auto_play", false)
		_chest_reward_reveal.set("click_to_continue", true)
		_chest_reward_reveal.set("show_summary_after_sequence", true)
	return _chest_reward_reveal


func _play_chest_reward_reveal(reward: Dictionary) -> void:
	var rewards: Array[Dictionary] = []
	if not reward.is_empty():
		rewards.append(reward.duplicate(true))
	await _play_chest_reward_reveals(rewards)


func _play_chest_reward_reveals(rewards: Array[Dictionary]) -> void:
	reward_layer.visible = false
	var reveal := _ensure_chest_reward_reveal()
	if reveal == null or rewards.is_empty():
		reward_layer.visible = true
		return
	if reveal.has_method("play_rewards"):
		reveal.call("play_rewards", rewards)
		if reveal.has_signal("finished"):
			await reveal.finished
	elif reveal.has_method("play_reward"):
		for reward in rewards:
			reveal.call("play_reward", reward)
			if reveal.has_signal("finished"):
				await reveal.finished
	reward_layer.visible = true


func _ensure_host_decor(host: Control) -> Control:
	var decor := host.get_node_or_null("CardDecor") as Control
	if decor == null:
		decor = CARD_STANDARD_DECOR_SCENE.instantiate() as Control
		decor.name = "CardDecor"
		host.add_child(decor)
	decor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return decor


func _apply_card_to_hover_host(group: Node2D, host_name: String, card: Dictionary, show_level: bool) -> void:
	if group == null or card.is_empty():
		return
	var host := group.get_node_or_null(host_name) as Control
	if host == null:
		return
	host.visible = true
	host.mouse_filter = Control.MOUSE_FILTER_STOP
	var art := host.get_node_or_null("CardBack") as TextureRect
	if art == null:
		return
	art.texture = _load_texture(_card_art_path(card))
	art.visible = true
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var decor := _ensure_host_decor(host)
	decor.position = Vector2.ZERO
	decor.size = art.size
	decor.scale = Vector2.ONE
	decor.visible = true
	_apply_card_type_frame_texture(decor, card)
	_apply_grade_badge(decor, card)
	var star_row := decor.get_node_or_null("StarRow") as Control
	if star_row != null:
		star_row.visible = true
		_set_star_row(star_row, _as_int(card.get("stars", _stars_from_rarity(str(card.get("rarity", "N")))), 1))
	var level_art := decor.get_node_or_null("LevelArt") as CanvasItem
	if level_art != null:
		level_art.visible = show_level
	var level_value := decor.get_node_or_null("LevelValue") as Label
	if level_value != null:
		level_value.visible = show_level
		level_value.text = str(_as_int(card.get("level", 1), 1))
	_apply_premium_card_gleam(host, art, decor, card)


func _apply_card_type_frame_texture(decor: Control, card: Dictionary) -> void:
	var frame := decor.get_node_or_null("CardtypeFrame") as TextureRect
	if frame == null:
		return
	var key := _card_type_frame_key(card)
	frame.texture = CARD_FRAME_TEXTURES.get(key, CARD_FRAME_TEXTURES["warrior"]) as Texture2D
	frame.visible = true


func _apply_grade_badge(decor: Control, card: Dictionary) -> void:
	var badge := decor.get_node_or_null("GradeBadge") as TextureRect
	if badge == null:
		return
	var texture := _grade_badge_texture(card)
	if texture != null:
		badge.texture = texture
	_fit_card_grade_badge(badge)
	badge.visible = true


func _fit_card_grade_badge(badge: TextureRect) -> void:
	if badge == null:
		return
	badge.scale = Vector2.ONE
	badge.pivot_offset = Vector2.ZERO
	badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge.position = CARD_GRADE_BADGE_POSITION
	badge.size = CARD_GRADE_BADGE_SIZE
	badge.custom_minimum_size = CARD_GRADE_BADGE_SIZE


func _grade_badge_texture(card: Dictionary) -> Texture2D:
	var frame_info := _grade_frame_info(str(card.get("rarity", "N")), false)
	return _frame_texture(
		str(frame_info.get("frame_set", "card")),
		str(frame_info.get("frame_name", "grade_n.png"))
	)


func _rarity_banner_texture(card: Dictionary) -> Texture2D:
	var frame_info := _grade_frame_info(str(card.get("rarity", "N")), true)
	return _frame_texture(
		str(frame_info.get("frame_set", "card")),
		str(frame_info.get("frame_name", "grade_n_big.png"))
	)


func _rarity_banner_scale(texture: Texture2D) -> float:
	var texture_size := _texture_size(texture)
	if texture_size.x <= 0.0:
		return 1.0
	return clampf(150.0 / texture_size.x, 1.0, 1.75)


func _grade_frame_info(rarity: String, big: bool) -> Dictionary:
	var normalized := rarity.strip_edges().to_upper()
	if big:
		var suffix := "_big.png"
		match normalized:
			"HN":
				return {"frame_set": "locallabel_en", "frame_name": "grade_hn%s" % suffix}
			"R":
				return {"frame_set": "card", "frame_name": "grade_r%s" % suffix}
			"SR":
				return {"frame_set": "card", "frame_name": "grade_sr%s" % suffix}
			"UR":
				return {"frame_set": "card", "frame_name": "grade_ur%s" % suffix}
			"SS", "SSR":
				return {"frame_set": "card", "frame_name": "grade_small_t%s" % suffix}
			"LEGEND":
				return {"frame_set": "card", "frame_name": "grade_t%s" % suffix}
			_:
				return {"frame_set": "card", "frame_name": "grade_n%s" % suffix}
	match normalized:
		"HN":
			return {"frame_set": "locallabel_en", "frame_name": "grade_hn.png"}
		"R":
			return {"frame_set": "card", "frame_name": "grade_r.png"}
		"SR":
			return {"frame_set": "card", "frame_name": "grade_sr.png"}
		"UR":
			return {"frame_set": "card", "frame_name": "grade_ur.png"}
		"SS", "SSR":
			return {"frame_set": "card", "frame_name": "grade_small_t.png"}
		"LEGEND":
			return {"frame_set": "card", "frame_name": "grade_t.png"}
		_:
			return {"frame_set": "card", "frame_name": "grade_n.png"}


func _apply_premium_card_gleam(host: Control, art: TextureRect, decor: Control, card: Dictionary) -> void:
	var frame := decor.get_node_or_null("CardtypeFrame") as TextureRect
	if frame == null:
		return
	var gleam := decor.get_node_or_null("FrameGleam") as TextureRect
	if gleam == null:
		gleam = TextureRect.new()
		gleam.name = "FrameGleam"
		gleam.mouse_filter = Control.MOUSE_FILTER_IGNORE
		decor.add_child(gleam)
	gleam.texture = frame.texture
	gleam.position = frame.position
	gleam.size = frame.size
	gleam.scale = frame.scale
	gleam.pivot_offset = frame.pivot_offset
	gleam.stretch_mode = frame.stretch_mode
	gleam.expand_mode = frame.expand_mode
	gleam.visible = true
	gleam.z_index = frame.z_index + 5
	var gleam_material := gleam.material as ShaderMaterial
	if gleam_material == null or gleam_material.shader != CARD_GLEAM_SHADER:
		gleam_material = ShaderMaterial.new()
		gleam_material.shader = CARD_GLEAM_SHADER
		gleam.material = gleam_material
	var intensity := _configure_card_gleam_material(gleam_material, card)
	var controller := decor.get_node_or_null("CardGleamController") as CardHoverGleamController
	if controller == null:
		controller = CardHoverGleamControllerScript.new() as CardHoverGleamController
		controller.name = "CardGleamController"
		decor.add_child(controller)
	controller.bind(art, gleam_material, {
		"input_root": host,
		"motion_enabled": true,
		"motion_targets": [art, decor],
		"intensity": intensity,
		"tilt_degrees": 4.2,
		"hover_scale": 1.025,
		"lift_pixels": 5.0,
		"parallax_pixels": 0.0,
	})


func _configure_card_gleam_material(gleam_material: ShaderMaterial, card: Dictionary) -> float:
	var config := _card_gleam_config(str(card.get("rarity", "N")))
	gleam_material.set_shader_parameter("gleam_color", config.get("accent", Color(1.0, 0.72, 0.22, 1.0)))
	gleam_material.set_shader_parameter("core_color", config.get("core", Color(1.0, 0.98, 0.78, 1.0)))
	gleam_material.set_shader_parameter("prism_strength", float(config.get("prism", 0.0)))
	gleam_material.set_shader_parameter("edge_width", 0.064)
	gleam_material.set_shader_parameter("hotspot_size", 0.16)
	gleam_material.set_shader_parameter("sweep_width", 0.052)
	gleam_material.set_shader_parameter("opacity", 0.92)
	return float(config.get("intensity", 1.0))


func _card_gleam_config(rarity: String) -> Dictionary:
	match rarity.strip_edges().to_upper():
		"HN":
			return {"accent": Color(1.0, 0.82, 0.36, 1.0), "core": Color(1.0, 0.99, 0.8, 1.0), "prism": 0.0, "intensity": 0.74}
		"R":
			return {"accent": Color(0.25, 0.66, 1.0, 1.0), "core": Color(0.88, 0.97, 1.0, 1.0), "prism": 0.0, "intensity": 0.86}
		"SR":
			return {"accent": Color(0.75, 0.32, 1.0, 1.0), "core": Color(1.0, 0.9, 1.0, 1.0), "prism": 0.1, "intensity": 0.98}
		"UR":
			return {"accent": Color(1.0, 0.34, 0.08, 1.0), "core": Color(1.0, 0.9, 0.34, 1.0), "prism": 0.0, "intensity": 1.1}
		"SSR":
			return {"accent": Color(0.42, 0.92, 1.0, 1.0), "core": Color(1.0, 1.0, 0.96, 1.0), "prism": 0.88, "intensity": 1.14}
		"LEGEND":
			return {"accent": Color(1.0, 0.86, 0.28, 1.0), "core": Color(1.0, 1.0, 0.92, 1.0), "prism": 0.42, "intensity": 1.22}
		_:
			return {"accent": Color(1.0, 0.72, 0.28, 1.0), "core": Color(1.0, 0.97, 0.72, 1.0), "prism": 0.0, "intensity": 0.64}


func _set_star_row(star_row: Control, count: int) -> void:
	var normal_stars: Array[TextureRect] = []
	for i: int in range(1, 6):
		var star := star_row.get_node_or_null("Star%d" % i) as TextureRect
		if star != null:
			normal_stars.append(star)
	var red_stars: Array[TextureRect] = []
	for i: int in range(1, 3):
		var star := star_row.get_node_or_null("RedStar%d" % i) as TextureRect
		if star != null:
			red_stars.append(star)
	var clamped_count := clampi(count, 0, 10)
	var red_count := mini(int(floor(float(clamped_count) / 5.0)), red_stars.size())
	var normal_count := mini(clamped_count % 5, maxi(normal_stars.size() - red_count, 0))
	for star in normal_stars:
		star.visible = false
	for i: int in range(red_stars.size()):
		red_stars[i].visible = i < red_count
	for i: int in range(normal_count):
		var normal_index := red_count + i
		if normal_index >= 0 and normal_index < normal_stars.size():
			normal_stars[normal_index].visible = true


func _card_art_path(card: Dictionary) -> String:
	if _card_catalog != null:
		var catalog_path := _card_catalog.get_best_card_art_path(card)
		if catalog_path != "":
			return catalog_path
	for key in ["card_art_path", "art_path", "texture_path"]:
		var raw_path := str(card.get(key, "")).strip_edges()
		if raw_path != "":
			return raw_path
	return FALLBACK_CARD_ART


func _load_texture(path: String) -> Texture2D:
	var normalized := path.replace("\\", "/").strip_edges()
	if normalized == "":
		normalized = FALLBACK_CARD_ART
	if _texture_cache.has(normalized):
		return _texture_cache[normalized] as Texture2D
	var texture := load(normalized) as Texture2D
	if texture == null and normalized != FALLBACK_CARD_ART:
		texture = load(FALLBACK_CARD_ART) as Texture2D
	_texture_cache[normalized] = texture
	return texture


func _frame_texture(frame_set: String, frame_name: String) -> Texture2D:
	var cache_key := "%s::%s" % [frame_set, frame_name]
	if _frame_texture_cache.has(cache_key):
		return _frame_texture_cache[cache_key] as Texture2D
	var frame_data := _atlas_frame_data(frame_set, frame_name)
	if frame_data.is_empty():
		return null
	var atlas_image := _atlas_image(frame_set)
	if atlas_image == null:
		return null
	var rect := _as_dictionary(frame_data.get("rect", frame_data))
	var source_color_rect := _as_dictionary(frame_data.get("source_color_rect", {}))
	var crop_width := int(rect.get("w", 0))
	var crop_height := int(rect.get("h", 0))
	if _safe_bool(frame_data.get("rotated", false)):
		if source_color_rect.is_empty():
			crop_width = int(rect.get("h", 0))
			crop_height = int(rect.get("w", 0))
		else:
			crop_width = int(source_color_rect.get("h", 0))
			crop_height = int(source_color_rect.get("w", 0))
	var cropped := atlas_image.get_region(Rect2i(
		int(rect.get("x", 0)),
		int(rect.get("y", 0)),
		crop_width,
		crop_height
	))
	var final_image := _rotate_image_ccw(cropped) if _safe_bool(frame_data.get("rotated", false)) else cropped
	var original_size := _as_dictionary(frame_data.get("original_size", {}))
	if not original_size.is_empty():
		var target_width := int(original_size.get("w", final_image.get_width()))
		var target_height := int(original_size.get("h", final_image.get_height()))
		var paste_x := int(source_color_rect.get("x", 0))
		var paste_y := int(source_color_rect.get("y", 0))
		var needs_padding := target_width != final_image.get_width() \
			or target_height != final_image.get_height() \
			or paste_x != 0 \
			or paste_y != 0
		if needs_padding:
			var padded := Image.create(target_width, target_height, false, Image.FORMAT_RGBA8)
			padded.fill(Color(0.0, 0.0, 0.0, 0.0))
			padded.blit_rect(
				final_image,
				Rect2i(0, 0, final_image.get_width(), final_image.get_height()),
				Vector2i(paste_x, paste_y)
			)
			final_image = padded
	var texture := ImageTexture.create_from_image(final_image)
	_frame_texture_cache[cache_key] = texture
	return texture


func _atlas_base_texture(frame_set: String) -> Texture2D:
	match frame_set:
		"locallabel_en":
			return load("res://ref/assets/medium/locallabel_en.png") as Texture2D
		_:
			return load("res://ref/assets/medium/card.png") as Texture2D


func _atlas_image(frame_set: String) -> Image:
	if _atlas_image_cache.has(frame_set):
		return _atlas_image_cache[frame_set] as Image
	var texture := _atlas_base_texture(frame_set)
	if texture == null:
		return null
	var image := texture.get_image()
	_atlas_image_cache[frame_set] = image
	return image


func _atlas_frame_data(frame_set: String, frame_name: String) -> Dictionary:
	var lookup := _atlas_frame_lookup(frame_set)
	return _as_dictionary(lookup.get(frame_name, {}))


func _atlas_frame_lookup(frame_set: String) -> Dictionary:
	if _frame_lookup_cache.has(frame_set):
		return _frame_lookup_cache[frame_set] as Dictionary
	var json_path := "res://ref/assets/medium/card_parsed.json"
	if frame_set == "locallabel_en":
		json_path = "res://ref/assets/medium/locallabel_en_parsed.json"
	var file := FileAccess.open(json_path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is not Dictionary:
		return {}
	var lookup := {}
	for sprite_variant: Variant in (parsed as Dictionary).get("sprites", []):
		if sprite_variant is not Dictionary:
			continue
		var sprite := sprite_variant as Dictionary
		lookup[str(sprite.get("sprite_name", ""))] = sprite.duplicate(true)
	_frame_lookup_cache[frame_set] = lookup
	return lookup


func _card_type_frame_key(card: Dictionary) -> String:
	var role_text := str(card.get("class_name", card.get("role_name", card.get("class", card.get("type", ""))))).strip_edges().to_lower()
	if role_text.find("mage") >= 0 or role_text.find("wizard") >= 0:
		return "mage"
	if role_text.find("archer") >= 0:
		return "archer"
	if role_text.find("thief") >= 0 or role_text.find("rogue") >= 0:
		return "thief"
	if role_text.find("warrior") >= 0:
		return "warrior"
	var color := str(card.get("color", "")).strip_edges().to_lower()
	match color:
		"blue":
			return "mage"
		"green":
			return "archer"
		"yellow":
			return "thief"
		_:
			return "warrior"


func _stars_from_rarity(rarity: String) -> int:
	match rarity.strip_edges().to_upper():
		"HN", "N":
			return 1
		"R":
			return 3
		"SR":
			return 4
		"UR":
			return 5
		"SSR":
			return 6
		"LEGEND":
			return 7
		_:
			return 1


func _card_force(card: Dictionary) -> int:
	return _as_int(card.get("atk", card.get("attack", 0)), 0) + _as_int(card.get("hp", 0), 0)


func _texture_size(texture: Texture2D) -> Vector2:
	if texture == null:
		return Vector2.ZERO
	if texture is AtlasTexture:
		return (texture as AtlasTexture).region.size
	return texture.get_size()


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


func _safe_bool(value: Variant) -> bool:
	match typeof(value):
		TYPE_BOOL:
			return value
		TYPE_INT:
			return int(value) != 0
		TYPE_FLOAT:
			return not is_zero_approx(float(value))
		TYPE_STRING:
			var text := (value as String).strip_edges().to_lower()
			return text in ["1", "true", "yes", "y", "on"]
		_:
			return bool(value)


func _as_dictionary(value: Variant) -> Dictionary:
	return value.duplicate(true) if value is Dictionary else {}


func _rotate_image_ccw(image: Image) -> Image:
	if image == null:
		return Image.create(1, 1, false, Image.FORMAT_RGBA8)
	var rotated := Image.create(image.get_height(), image.get_width(), false, Image.FORMAT_RGBA8)
	for y: int in range(image.get_height()):
		for x: int in range(image.get_width()):
			rotated.set_pixel(y, image.get_width() - 1 - x, image.get_pixel(x, y))
	return rotated


func _duck_menu_bgm_for_sequence() -> void:
	var state := get_node_or_null("/root/GameState")
	if state == null or not state.has_method("duck_menu_bgm"):
		return
	_sync_menu_bgm_profile_volume(state)
	var ducked_result: Variant = state.call("duck_menu_bgm", MENU_BGM_PULL_DUCK_DB, MENU_BGM_PULL_DUCK_SECONDS)
	_menu_bgm_ducked = _safe_bool(ducked_result)


func _restore_menu_bgm_after_sequence() -> void:
	if not _menu_bgm_ducked:
		return
	_menu_bgm_ducked = false
	var state := get_node_or_null("/root/GameState")
	if state != null and state.has_method("restore_menu_bgm"):
		_sync_menu_bgm_profile_volume(state)
		state.call("restore_menu_bgm", MENU_BGM_PULL_RESTORE_SECONDS)


func _sync_menu_bgm_profile_volume(state: Node) -> void:
	if state == null or not state.has_method("set_menu_bgm_volume"):
		return
	var target_volume_db := -6.0
	if state.has_method("get_music_volume_db"):
		target_volume_db = float(state.call("get_music_volume_db", -6.0))
	state.call("set_menu_bgm_volume", target_volume_db)


func _flash_lightning(node: CanvasItem, delay: float) -> void:
	node.visible = false
	node.scale = _default_scale(node) * 2.0
	_set_alpha(node, 1.0)
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_callback(func() -> void: node.visible = true)
	tween.tween_interval(0.03)
	tween.tween_callback(func() -> void: node.visible = false)


func _play_flare_strip(flare: Node2D) -> void:
	flare.visible = false
	flare.scale = _default_scale(flare) * 0.45
	_set_alpha(flare, 1.0)
	var tween := create_tween()
	tween.tween_interval(2.6)
	tween.tween_callback(func() -> void: flare.visible = true)
	tween.parallel().tween_property(flare, "rotation", flare.rotation + deg_to_rad(40.0), 0.8)
	tween.parallel().tween_property(flare, "modulate:a", 0.0, 0.8)
	tween.tween_callback(func() -> void: flare.visible = false)


func _play_orb_shard(shard: Node2D) -> void:
	shard.visible = false
	var start_position: Vector2 = _default_position(shard)
	var shard_parent := shard.get_parent()
	var start_global := shard.global_position
	if shard_parent is Node2D:
		start_global = (shard_parent as Node2D).to_global(start_position)
	var center_global := _global_anchor_position(
		"RewardLayer/IntroOrbSequence/EditableAnimationAnchors/OrbBurstCenter",
		start_global - Vector2.UP
	)
	var direction := start_global - center_global
	if direction.length() < 1.0:
		direction = Vector2.UP
	var pop_position := start_position + direction.normalized() * shard_pop_distance
	var fly_position := start_position + direction.normalized() * shard_fly_distance
	if shard_parent is Node2D:
		pop_position = (shard_parent as Node2D).to_local(start_global + direction.normalized() * shard_pop_distance)
		fly_position = (shard_parent as Node2D).to_local(start_global + direction.normalized() * shard_fly_distance)
	var tween := create_tween()
	tween.tween_interval(2.5)
	tween.tween_callback(func() -> void:
		shard.visible = true
		shard.position = start_position
	)
	tween.tween_property(shard, "position", pop_position, 0.1)
	tween.tween_property(shard, "position", fly_position, 0.7)
	tween.tween_callback(func() -> void: shard.visible = false)


func _pulse_alpha(node: CanvasItem, duration: float) -> void:
	if node == null:
		return
	var tween := create_tween()
	tween.set_loops()
	tween.tween_property(node, "modulate:a", 0.45, duration)
	tween.tween_property(node, "modulate:a", 1.0, duration)


func _hide_many(items: Array) -> void:
	for item in items:
		if item is CanvasItem:
			item.visible = false


func _set_alpha(item: CanvasItem, alpha: float) -> void:
	if item == null:
		return
	item.modulate.a = alpha


func _default_position(item: Node) -> Vector2:
	return _defaults.get(item, {}).get("position", Vector2.ZERO) as Vector2


func _default_scale(item: Node) -> Vector2:
	return _defaults.get(item, {}).get("scale", Vector2.ONE) as Vector2


func _default_rotation(item: Node) -> float:
	return float(_defaults.get(item, {}).get("rotation", 0.0))


func _global_anchor_position(path: NodePath, fallback_global: Vector2) -> Vector2:
	var node := get_node_or_null(path)
	if node is Node2D:
		return (node as Node2D).global_position
	return fallback_global


func _local_anchor_position(path: NodePath, local_parent: Node, fallback: Vector2) -> Vector2:
	var node := get_node_or_null(path)
	if not node is Node2D:
		return fallback
	if local_parent is Node2D:
		return (local_parent as Node2D).to_local((node as Node2D).global_position)
	return (node as Node2D).position


func _cache_defaults(node: Node) -> void:
	for child in node.get_children():
		if child is CanvasItem:
			var item := child as CanvasItem
			var data := {
				"visible": item.visible,
				"modulate": item.modulate,
			}
			if item is Node2D:
				data["position"] = (item as Node2D).position
				data["scale"] = (item as Node2D).scale
				data["rotation"] = (item as Node2D).rotation
			elif item is Control:
				data["position"] = (item as Control).position
				data["scale"] = (item as Control).scale
				data["rotation"] = (item as Control).rotation
			_defaults[item] = data
		_cache_defaults(child)


func _restore_defaults() -> void:
	for key in _defaults.keys():
		if not is_instance_valid(key):
			continue
		var item := key as CanvasItem
		var data: Dictionary = _defaults[key]
		item.visible = bool(data["visible"])
		item.modulate = data["modulate"]
		if item is Node2D:
			(item as Node2D).position = data.get("position", (item as Node2D).position)
			(item as Node2D).scale = data.get("scale", (item as Node2D).scale)
			(item as Node2D).rotation = data.get("rotation", (item as Node2D).rotation)
		elif item is Control:
			(item as Control).position = data.get("position", (item as Control).position)
			(item as Control).scale = data.get("scale", (item as Control).scale)
			(item as Control).rotation = data.get("rotation", (item as Control).rotation)
