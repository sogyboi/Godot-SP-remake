extends Control

const VIEW_SIZE := Vector2(640.0, 1136.0)
const MORNING_BG_PATH := "res://Spritebrokenup/mainBGmorning.png"
const REWARD_CARD_IDS := [329, 330, 331, 667, 668, 669, 670, 671, 672, 313]
const REWARD_CARD_NAMES := [
	"Smile of Princess",
	"Touch of Princess",
	"Blessing of Princess",
	"Prayer for Growth 1",
	"Prayer for Growth 2",
	"Prayer for Growth 3",
	"Blessings for Growth 1",
	"Blessings for Growth 2",
	"Blessings for Growth 3",
	"Marina",
]
const TOWER_TOP := Vector2(322.0, 244.0)
const SKY_ANCHOR := Vector2(348.0, -150.0)
const IMPACT_ORIGIN := Vector2(320.0, 808.0)

@export_range(1, 10) var reward_count := 10
@export var auto_play := true

var _bg: TextureRect
var _sky_tint: ColorRect
var _cloud_layer: Node2D
var _tower_glow_layer: Node2D
var _beam_layer: Node2D
var _shard_layer: Node2D
var _impact_layer: Node2D
var _card_layer: Control
var _flash: ColorRect
var _launch_beam_outer: Line2D
var _launch_beam_inner: Line2D
var _fall_beam_outer: Line2D
var _fall_beam_inner: Line2D
var _charge_ring: RingBurst
var _shards: Array = []
var _cards: Array[Control] = []
var _running := false


func _ready() -> void:
	anchor_left = 0.0
	anchor_top = 0.0
	anchor_right = 1.0
	anchor_bottom = 1.0
	offset_left = 0.0
	offset_top = 0.0
	offset_right = 0.0
	offset_bottom = 0.0
	custom_minimum_size = VIEW_SIZE
	_build_scene()
	_layout_scene()
	if auto_play:
		call_deferred("play_demo")


func set_reward_count(value: int) -> void:
	reward_count = clampi(value, 1, 10)
	_rebuild_rewards()
	_layout_rewards_final(false)


func play_demo() -> void:
	if _running:
		return
	_running = true
	await _play_sequence()
	_running = false


func _build_scene() -> void:
	_bg = TextureRect.new()
	_bg.name = "MorningBackground"
	_bg.texture = load(MORNING_BG_PATH)
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(_bg)

	_sky_tint = ColorRect.new()
	_sky_tint.name = "SkyPulseTint"
	_sky_tint.color = Color(0.1, 0.46, 1.0, 0.0)
	add_child(_sky_tint)

	_cloud_layer = Node2D.new()
	_cloud_layer.name = "GeneratedCloudOverlayLayer"
	add_child(_cloud_layer)
	_add_clouds()

	_tower_glow_layer = Node2D.new()
	_tower_glow_layer.name = "TowerGlowOverlay"
	add_child(_tower_glow_layer)
	_add_tower_glow()

	_beam_layer = Node2D.new()
	_beam_layer.name = "BeamLayer"
	add_child(_beam_layer)
	_add_beams()

	_shard_layer = Node2D.new()
	_shard_layer.name = "RewardShardLayer"
	add_child(_shard_layer)

	_impact_layer = Node2D.new()
	_impact_layer.name = "ImpactBurstLayer"
	add_child(_impact_layer)

	_card_layer = Control.new()
	_card_layer.name = "RewardRevealGrid"
	add_child(_card_layer)

	_flash = ColorRect.new()
	_flash.name = "ScreenFlash"
	_flash.color = Color(0.64, 0.95, 1.0, 0.0)
	add_child(_flash)

	_rebuild_rewards()


func _layout_scene() -> void:
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sky_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _add_clouds() -> void:
	var cloud_specs := [
		{"position": Vector2(108.0, 150.0), "scale": Vector2(1.9, 1.0), "alpha": 0.46},
		{"position": Vector2(470.0, 124.0), "scale": Vector2(2.1, 1.05), "alpha": 0.42},
		{"position": Vector2(230.0, 324.0), "scale": Vector2(1.65, 0.85), "alpha": 0.28},
		{"position": Vector2(530.0, 366.0), "scale": Vector2(1.55, 0.75), "alpha": 0.24},
	]
	for spec in cloud_specs:
		var cloud := CloudPuff.new()
		cloud.position = spec["position"]
		cloud.scale = spec["scale"]
		cloud.base_alpha = float(spec["alpha"])
		cloud.modulate = Color(1.0, 1.0, 1.0, cloud.base_alpha)
		_cloud_layer.add_child(cloud)


func _add_tower_glow() -> void:
	for radius in [18.0, 34.0, 58.0]:
		var glow := RingBurst.new()
		glow.name = "TowerChargeRing"
		glow.position = TOWER_TOP
		glow.radius = radius
		glow.color = Color(0.26, 0.92, 1.0, 0.45)
		glow.progress = 0.0
		_tower_glow_layer.add_child(glow)

	_charge_ring = RingBurst.new()
	_charge_ring.name = "TowerChargeFocus"
	_charge_ring.position = TOWER_TOP
	_charge_ring.radius = 74.0
	_charge_ring.color = Color(0.9, 0.98, 1.0, 0.9)
	_charge_ring.progress = 0.0
	_tower_glow_layer.add_child(_charge_ring)

	for index in range(26):
		var mote := MagicMote.new()
		mote.name = "TowerMote%d" % index
		mote.position = TOWER_TOP + Vector2(randf_range(-46.0, 46.0), randf_range(-78.0, 76.0))
		mote.phase_offset = randf() * TAU
		mote.orbit_radius = randf_range(18.0, 62.0)
		_tower_glow_layer.add_child(mote)


func _add_beams() -> void:
	_launch_beam_outer = _make_beam_line("LaunchBeamOuter", 34.0, Color(0.17, 0.82, 1.0, 0.0))
	_launch_beam_inner = _make_beam_line("LaunchBeamInner", 10.0, Color(0.92, 1.0, 1.0, 0.0))
	_fall_beam_outer = _make_beam_line("FallingBeamOuter", 42.0, Color(0.2, 0.86, 1.0, 0.0))
	_fall_beam_inner = _make_beam_line("FallingBeamInner", 13.0, Color(0.96, 1.0, 1.0, 0.0))
	_launch_beam_outer.points = PackedVector2Array([TOWER_TOP, SKY_ANCHOR])
	_launch_beam_inner.points = PackedVector2Array([TOWER_TOP, SKY_ANCHOR])
	_fall_beam_outer.points = PackedVector2Array([SKY_ANCHOR, SKY_ANCHOR])
	_fall_beam_inner.points = PackedVector2Array([SKY_ANCHOR, SKY_ANCHOR])


func _make_beam_line(node_name: String, width: float, color: Color) -> Line2D:
	var line := Line2D.new()
	line.name = node_name
	line.width = width
	line.default_color = color
	line.antialiased = true
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	var add_material := CanvasItemMaterial.new()
	add_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	line.material = add_material
	_beam_layer.add_child(line)
	return line


func _rebuild_rewards() -> void:
	for shard in _shards:
		shard.queue_free()
	for card in _cards:
		card.queue_free()
	_shards.clear()
	_cards.clear()

	var clamped_count := clampi(reward_count, 1, 10)
	for index in range(clamped_count):
		var shard := ShardNode.new()
		shard.name = "RewardShard%d" % index
		shard.position = SKY_ANCHOR
		shard.rotation = randf_range(-0.35, 0.35)
		shard.scale = Vector2.ZERO
		shard.visible = false
		_shard_layer.add_child(shard)
		_shards.append(shard)

		var card := _make_reward_card(index)
		card.visible = false
		_card_layer.add_child(card)
		_cards.append(card)


func _make_reward_card(index: int) -> Control:
	var root := Control.new()
	root.name = "RewardCard%d" % index
	root.custom_minimum_size = Vector2(96.0, 132.0)
	root.pivot_offset = Vector2(48.0, 66.0)

	var backing := Panel.new()
	backing.name = "CardBack"
	backing.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(backing)

	var art := TextureRect.new()
	art.name = "CardArt"
	art.offset_left = 5.0
	art.offset_top = 5.0
	art.offset_right = 91.0
	art.offset_bottom = 114.0
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var card_id: int = REWARD_CARD_IDS[index % REWARD_CARD_IDS.size()]
	art.texture = load("res://ref/sprites/card_%03d.jpg" % card_id)
	root.add_child(art)

	var label := Label.new()
	label.name = "RewardLabel"
	label.offset_left = -8.0
	label.offset_top = 116.0
	label.offset_right = 104.0
	label.offset_bottom = 142.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 9)
	label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72, 1.0))
	label.text = REWARD_CARD_NAMES[index % REWARD_CARD_NAMES.size()]
	root.add_child(label)

	return root


func _play_sequence() -> void:
	_reset_animation_state()
	_rebuild_rewards()
	await _play_charge()
	await _play_beam_launch()
	await _play_beam_return()
	await _play_shard_fall()
	await _play_card_reveal()


func _reset_animation_state() -> void:
	_sky_tint.color.a = 0.0
	_flash.color.a = 0.0
	_launch_beam_outer.default_color.a = 0.0
	_launch_beam_inner.default_color.a = 0.0
	_fall_beam_outer.default_color.a = 0.0
	_fall_beam_inner.default_color.a = 0.0
	_fall_beam_outer.points = PackedVector2Array([SKY_ANCHOR, SKY_ANCHOR])
	_fall_beam_inner.points = PackedVector2Array([SKY_ANCHOR, SKY_ANCHOR])
	_charge_ring.progress = 0.0
	for child in _tower_glow_layer.get_children():
		if child is CanvasItem:
			(child as CanvasItem).modulate.a = 0.0
	for child in _impact_layer.get_children():
		child.queue_free()
	for shard in _shards:
		shard.visible = false
		shard.position = SKY_ANCHOR
		shard.scale = Vector2.ZERO
		shard.rotation = randf_range(-0.35, 0.35)
	for card in _cards:
		card.visible = false
		card.modulate.a = 0.0
		card.scale = Vector2(0.84, 0.84)


func _play_charge() -> void:
	var charge := create_tween()
	charge.set_parallel(true)
	charge.tween_property(_sky_tint, "color:a", 0.16, 1.0)
	charge.tween_method(_set_charge_progress, 0.0, 1.0, 1.2).set_trans(Tween.TRANS_SINE)
	for child in _tower_glow_layer.get_children():
		if child is CanvasItem:
			charge.tween_property(child, "modulate:a", 1.0, 0.9)
	for cloud in _cloud_layer.get_children():
		var dir: Vector2 = (cloud.position - TOWER_TOP).normalized()
		if dir == Vector2.ZERO:
			dir = Vector2.RIGHT
		charge.tween_property(cloud, "position", cloud.position + dir * 34.0, 1.2).set_trans(Tween.TRANS_SINE)
	await charge.finished
	await get_tree().create_timer(0.12).timeout


func _set_charge_progress(value: float) -> void:
	_charge_ring.progress = value
	for child in _tower_glow_layer.get_children():
		if child is RingBurst:
			(child as RingBurst).progress = value


func _play_beam_launch() -> void:
	var launch := create_tween()
	launch.set_parallel(true)
	launch.tween_property(_launch_beam_outer, "default_color:a", 0.78, 0.18)
	launch.tween_property(_launch_beam_inner, "default_color:a", 1.0, 0.16)
	launch.tween_property(_launch_beam_outer, "width", 54.0, 0.26).set_trans(Tween.TRANS_BACK)
	launch.tween_property(_launch_beam_inner, "width", 16.0, 0.22).set_trans(Tween.TRANS_BACK)
	launch.tween_property(_flash, "color:a", 0.5, 0.08)
	await launch.finished
	var settle := create_tween()
	settle.set_parallel(true)
	settle.tween_property(_flash, "color:a", 0.0, 0.38)
	settle.tween_property(_launch_beam_outer, "default_color:a", 0.34, 0.42)
	settle.tween_property(_launch_beam_inner, "default_color:a", 0.68, 0.42)
	await settle.finished


func _play_beam_return() -> void:
	var clear_launch := create_tween()
	clear_launch.set_parallel(true)
	clear_launch.tween_property(_launch_beam_outer, "default_color:a", 0.0, 0.22)
	clear_launch.tween_property(_launch_beam_inner, "default_color:a", 0.0, 0.22)
	await clear_launch.finished

	_fall_beam_outer.default_color.a = 0.72
	_fall_beam_inner.default_color.a = 1.0
	var fall := create_tween()
	fall.set_parallel(true)
	fall.tween_method(_set_fall_beam_progress, 0.0, 1.0, 0.82).set_trans(Tween.TRANS_CUBIC)
	fall.tween_property(_sky_tint, "color:a", 0.3, 0.82)
	await fall.finished


func _set_fall_beam_progress(value: float) -> void:
	var end_point := SKY_ANCHOR.lerp(IMPACT_ORIGIN, value)
	_fall_beam_outer.points = PackedVector2Array([SKY_ANCHOR, end_point])
	_fall_beam_inner.points = PackedVector2Array([SKY_ANCHOR, end_point])


func _play_shard_fall() -> void:
	var hide_beam := create_tween()
	hide_beam.set_parallel(true)
	hide_beam.tween_property(_fall_beam_outer, "default_color:a", 0.0, 0.24)
	hide_beam.tween_property(_fall_beam_inner, "default_color:a", 0.0, 0.24)
	hide_beam.tween_property(_flash, "color:a", 0.34, 0.08)
	hide_beam.tween_property(_flash, "color:a", 0.0, 0.34).set_delay(0.08)

	var landing_points := _reward_landing_points(_shards.size())
	var fall := create_tween()
	fall.set_parallel(true)
	for index in range(_shards.size()):
		var shard: ShardNode = _shards[index] as ShardNode
		var start_offset := Vector2(randf_range(-70.0, 70.0), randf_range(0.0, 70.0))
		shard.position = SKY_ANCHOR + start_offset
		shard.visible = true
		var travel_time := 0.72 + float(index % 4) * 0.08
		var delay := float(index) * 0.045
		fall.tween_property(shard, "scale", Vector2.ONE, 0.2).set_delay(delay)
		fall.tween_property(shard, "position", landing_points[index], travel_time).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		fall.tween_property(shard, "rotation", shard.rotation + randf_range(2.8, 5.8), travel_time).set_delay(delay)
		fall.tween_callback(_spawn_impact.bind(landing_points[index])).set_delay(delay + travel_time)
	await fall.finished
	await get_tree().create_timer(0.22).timeout


func _reward_landing_points(count: int) -> Array[Vector2]:
	var points: Array[Vector2] = []
	if count <= 0:
		return points
	var columns := mini(count, 5)
	var rows := int(ceil(float(count) / float(columns)))
	var spacing_x := 112.0
	var spacing_y := 156.0
	var start_x := VIEW_SIZE.x * 0.5 - float(columns - 1) * spacing_x * 0.5
	var start_y := 720.0 if rows == 1 else 646.0
	for index in range(count):
		var row := int(index / columns)
		var column := index % columns
		var row_count := columns if row < rows - 1 else count - row * columns
		var row_start_x := VIEW_SIZE.x * 0.5 - float(row_count - 1) * spacing_x * 0.5
		points.append(Vector2(row_start_x + float(column) * spacing_x, start_y + float(row) * spacing_y))
	return points


func _spawn_impact(point: Vector2) -> void:
	var burst := RingBurst.new()
	burst.name = "ShardImpact"
	burst.position = point
	burst.radius = 42.0
	burst.color = Color(0.5, 0.95, 1.0, 0.75)
	burst.progress = 0.0
	_impact_layer.add_child(burst)
	var tween := create_tween()
	tween.tween_property(burst, "progress", 1.0, 0.34)
	tween.parallel().tween_property(burst, "modulate:a", 0.0, 0.34)
	tween.tween_callback(burst.queue_free)


func _play_card_reveal() -> void:
	_layout_rewards_final(false)
	var reveal := create_tween()
	reveal.set_parallel(true)
	for index in range(_cards.size()):
		var card := _cards[index]
		card.visible = true
		card.scale = Vector2(0.42, 0.42)
		card.modulate.a = 0.0
		var delay := 0.06 * float(index)
		reveal.tween_property(card, "modulate:a", 1.0, 0.28).set_delay(delay)
		reveal.tween_property(card, "scale", Vector2.ONE, 0.42).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for shard in _shards:
		reveal.tween_property(shard, "modulate:a", 0.0, 0.22)
	await reveal.finished
	await get_tree().create_timer(0.4).timeout


func _layout_rewards_final(animated: bool) -> void:
	var points := _reward_landing_points(_cards.size())
	for index in range(_cards.size()):
		var card := _cards[index]
		card.pivot_offset = Vector2(48.0, 66.0)
		var target := points[index] - Vector2(48.0, 66.0)
		if animated:
			create_tween().tween_property(card, "position", target, 0.25)
		else:
			card.position = target


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and not _running:
		play_demo()
	elif event is InputEventScreenTouch and event.pressed and not _running:
		play_demo()


class CloudPuff:
	extends Node2D

	var base_alpha := 0.35

	func _draw() -> void:
		var color := Color(0.88, 0.96, 1.0, base_alpha)
		draw_circle(Vector2(-44.0, 8.0), 38.0, color)
		draw_circle(Vector2(-6.0, -8.0), 54.0, color)
		draw_circle(Vector2(42.0, 4.0), 42.0, color)
		draw_circle(Vector2(74.0, 16.0), 24.0, color)


class RingBurst:
	extends Node2D

	var radius := 48.0
	var color := Color(0.4, 0.95, 1.0, 0.7)
	var progress := 0.0:
		set(value):
			progress = clampf(value, 0.0, 1.0)
			queue_redraw()

	func _draw() -> void:
		var eased := sin(progress * PI * 0.5)
		var alpha := color.a * (1.0 - progress)
		var draw_color := Color(color.r, color.g, color.b, alpha)
		draw_arc(Vector2.ZERO, radius * (0.45 + eased * 0.75), 0.0, TAU, 64, draw_color, 3.0)
		for index in range(8):
			var angle := TAU * float(index) / 8.0 + progress * 1.2
			var inner := Vector2.from_angle(angle) * radius * 0.34
			var outer := Vector2.from_angle(angle) * radius * (0.54 + eased * 0.54)
			draw_line(inner, outer, draw_color, 2.0)


class MagicMote:
	extends Node2D

	var phase_offset := 0.0
	var orbit_radius := 40.0

	func _process(_delta: float) -> void:
		var t := Time.get_ticks_msec() / 1000.0 + phase_offset
		position += Vector2(cos(t * 1.7), sin(t * 2.1)) * 0.12
		queue_redraw()

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 3.0, Color(0.55, 0.95, 1.0, 0.75))
		draw_circle(Vector2.ZERO, 1.2, Color.WHITE)


class ShardNode:
	extends Node2D

	func _draw() -> void:
		var glow := Color(0.2, 0.9, 1.0, 0.35)
		var core := Color(0.74, 0.98, 1.0, 0.95)
		var edge := Color(0.05, 0.46, 1.0, 0.88)
		var points := PackedVector2Array([
			Vector2(0.0, -34.0),
			Vector2(22.0, -6.0),
			Vector2(10.0, 32.0),
			Vector2(-18.0, 14.0),
			Vector2(-10.0, -18.0),
		])
		draw_circle(Vector2.ZERO, 36.0, glow)
		draw_colored_polygon(points, core)
		var outline := PackedVector2Array(points)
		outline.append(points[0])
		draw_polyline(outline, edge, 2.0, true)
