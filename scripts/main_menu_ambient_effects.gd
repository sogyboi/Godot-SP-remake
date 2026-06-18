extends Node2D
class_name MainMenuAmbientEffects

const EFFECT_AURORA := "aurora"
const EFFECT_HELLFIRE := "hellfire"
const EFFECT_STORMGLASS := "stormglass"
const EFFECT_HEAVENBREAK := "heavenbreak"
const EFFECT_ECLIPSE := "eclipse"
const EFFECT_SHOOTING_STARS := "shooting_stars"
const EFFECT_MAGIC_MOTES := "magic_motes"
const EFFECT_FIREFLIES := "fireflies"
const EFFECT_FESTIVAL := "festival"
const EFFECT_REALM_TEAR := "realm_tear"
const EFFECT_RAIN_GLASS := "rain_glass"
const EFFECT_ORDER := [
	EFFECT_HELLFIRE,
	EFFECT_STORMGLASS,
	EFFECT_HEAVENBREAK,
	EFFECT_ECLIPSE,
	EFFECT_AURORA,
	EFFECT_SHOOTING_STARS,
	EFFECT_MAGIC_MOTES,
	EFFECT_FIREFLIES,
	EFFECT_FESTIVAL,
	EFFECT_REALM_TEAR,
	EFFECT_RAIN_GLASS,
]

const VIEW_SIZE := Vector2(640.0, 1136.0)
const HALF_VIEW := VIEW_SIZE * 0.5

var enabled_effects: Array[String] = []
var intensity := 0.65
var rng := RandomNumberGenerator.new()

var hellfire_root: Node2D
var stormglass_root: Node2D
var heavenbreak_root: Node2D
var eclipse_root: Node2D
var aurora_root: Node2D
var shooting_star_root: Node2D
var mote_root: Node2D
var firefly_root: Node2D
var festival_root: Node2D
var realm_tear_root: Node2D
var rain_glass_root: Node2D

var hellfire_overlays: Array[Dictionary] = []
var hellfire_rifts: Array[Dictionary] = []
var hellfire_streaks: Array[Dictionary] = []
var hellfire_cinders: Array[Dictionary] = []
var stormglass_overlays: Array[Dictionary] = []
var stormglass_lines: Array[Dictionary] = []
var heavenbreak_rays: Array[Dictionary] = []
var heavenbreak_prisms: Array[Dictionary] = []
var eclipse_corona: Array[Dictionary] = []
var eclipse_motes: Array[Dictionary] = []
var eclipse_overlay: Polygon2D
var aurora_ribbons: Array[Dictionary] = []
var shooting_stars: Array[Dictionary] = []
var magic_motes: Array[Dictionary] = []
var fireflies: Array[Dictionary] = []
var festival_lanterns: Array[Dictionary] = []
var festival_window_glows: Array[Dictionary] = []
var festival_overlay: Polygon2D
var realm_tears: Array[Dictionary] = []
var rain_glass_hits: Array[Dictionary] = []
var _last_rebuild_intensity_bucket := -1


func _ready() -> void:
	rng.randomize()
	_ensure_roots()
	configure([], intensity)


func configure(effects: Array, new_intensity: float) -> void:
	_ensure_roots()
	var next_effects := _normalized_effects(effects)
	var clamped_intensity := clampf(new_intensity, 0.0, 1.0)
	var intensity_bucket := roundi(clamped_intensity * 10.0)
	var should_rebuild := _effect_key(next_effects) != _effect_key(enabled_effects) or intensity_bucket != _last_rebuild_intensity_bucket
	enabled_effects = next_effects
	intensity = clamped_intensity
	visible = enabled_effects.size() > 0 and intensity > 0.0

	if should_rebuild:
		_last_rebuild_intensity_bucket = intensity_bucket
		_rebuild_effects()
	_update_root_visibility()
	set_process(visible)


func _process(delta: float) -> void:
	var tick_seconds := Time.get_ticks_msec() * 0.001
	if enabled_effects.has(EFFECT_HELLFIRE):
		_update_hellfire(delta, tick_seconds)
	if enabled_effects.has(EFFECT_STORMGLASS):
		_update_stormglass(delta, tick_seconds)
	if enabled_effects.has(EFFECT_HEAVENBREAK):
		_update_heavenbreak(tick_seconds)
	if enabled_effects.has(EFFECT_ECLIPSE):
		_update_eclipse(delta, tick_seconds)
	if enabled_effects.has(EFFECT_AURORA):
		_update_aurora(tick_seconds)
	if enabled_effects.has(EFFECT_SHOOTING_STARS):
		_update_shooting_stars(delta)
	if enabled_effects.has(EFFECT_MAGIC_MOTES):
		_update_magic_motes(tick_seconds)
	if enabled_effects.has(EFFECT_FIREFLIES):
		_update_fireflies(delta, tick_seconds)
	if enabled_effects.has(EFFECT_FESTIVAL):
		_update_festival(delta, tick_seconds)
	if enabled_effects.has(EFFECT_REALM_TEAR):
		_update_realm_tears(delta, tick_seconds)
	if enabled_effects.has(EFFECT_RAIN_GLASS):
		_update_rain_glass(delta)


func _ensure_roots() -> void:
	if aurora_root != null:
		return

	hellfire_root = Node2D.new()
	hellfire_root.name = "HellfireSky"
	hellfire_root.z_index = -5
	add_child(hellfire_root)

	stormglass_root = Node2D.new()
	stormglass_root.name = "StormglassSky"
	stormglass_root.z_index = -5
	add_child(stormglass_root)

	heavenbreak_root = Node2D.new()
	heavenbreak_root.name = "HeavenbreakDawn"
	heavenbreak_root.z_index = -5
	add_child(heavenbreak_root)

	eclipse_root = Node2D.new()
	eclipse_root.name = "EclipseOmen"
	eclipse_root.z_index = -5
	add_child(eclipse_root)

	aurora_root = Node2D.new()
	aurora_root.name = "AuroraNightSkyShimmer"
	aurora_root.z_index = -4
	add_child(aurora_root)

	shooting_star_root = Node2D.new()
	shooting_star_root.name = "ShootingStars"
	shooting_star_root.z_index = -3
	add_child(shooting_star_root)

	mote_root = Node2D.new()
	mote_root.name = "MagicMotes"
	mote_root.z_index = -2
	add_child(mote_root)

	firefly_root = Node2D.new()
	firefly_root.name = "NightGlowBugs"
	firefly_root.z_index = -1
	add_child(firefly_root)

	festival_root = Node2D.new()
	festival_root.name = "VillageFestival"
	festival_root.z_index = 0
	add_child(festival_root)

	realm_tear_root = Node2D.new()
	realm_tear_root.name = "DistantRealmTear"
	realm_tear_root.z_index = -3
	add_child(realm_tear_root)

	rain_glass_root = Node2D.new()
	rain_glass_root.name = "RainGlassHits"
	rain_glass_root.z_index = 8
	add_child(rain_glass_root)


func _rebuild_effects() -> void:
	_clear_root(hellfire_root)
	_clear_root(stormglass_root)
	_clear_root(heavenbreak_root)
	_clear_root(eclipse_root)
	_clear_root(aurora_root)
	_clear_root(shooting_star_root)
	_clear_root(mote_root)
	_clear_root(firefly_root)
	_clear_root(festival_root)
	_clear_root(realm_tear_root)
	_clear_root(rain_glass_root)
	hellfire_overlays.clear()
	hellfire_rifts.clear()
	hellfire_streaks.clear()
	hellfire_cinders.clear()
	stormglass_overlays.clear()
	stormglass_lines.clear()
	heavenbreak_rays.clear()
	heavenbreak_prisms.clear()
	eclipse_corona.clear()
	eclipse_motes.clear()
	eclipse_overlay = null
	aurora_ribbons.clear()
	shooting_stars.clear()
	magic_motes.clear()
	fireflies.clear()
	festival_lanterns.clear()
	festival_window_glows.clear()
	realm_tears.clear()
	rain_glass_hits.clear()
	festival_overlay = null

	if enabled_effects.has(EFFECT_HELLFIRE):
		_build_hellfire()
	if enabled_effects.has(EFFECT_STORMGLASS):
		_build_stormglass()
	if enabled_effects.has(EFFECT_HEAVENBREAK):
		_build_heavenbreak()
	if enabled_effects.has(EFFECT_ECLIPSE):
		_build_eclipse()
	if enabled_effects.has(EFFECT_AURORA):
		_build_aurora()
	if enabled_effects.has(EFFECT_SHOOTING_STARS):
		_build_shooting_stars()
	if enabled_effects.has(EFFECT_MAGIC_MOTES):
		_build_magic_motes()
	if enabled_effects.has(EFFECT_FIREFLIES):
		_build_fireflies()
	if enabled_effects.has(EFFECT_FESTIVAL):
		_build_festival()
	if enabled_effects.has(EFFECT_REALM_TEAR):
		_build_realm_tears()
	if enabled_effects.has(EFFECT_RAIN_GLASS):
		_build_rain_glass()


func _update_root_visibility() -> void:
	hellfire_root.visible = enabled_effects.has(EFFECT_HELLFIRE)
	stormglass_root.visible = enabled_effects.has(EFFECT_STORMGLASS)
	heavenbreak_root.visible = enabled_effects.has(EFFECT_HEAVENBREAK)
	eclipse_root.visible = enabled_effects.has(EFFECT_ECLIPSE)
	aurora_root.visible = enabled_effects.has(EFFECT_AURORA)
	shooting_star_root.visible = enabled_effects.has(EFFECT_SHOOTING_STARS)
	mote_root.visible = enabled_effects.has(EFFECT_MAGIC_MOTES)
	firefly_root.visible = enabled_effects.has(EFFECT_FIREFLIES)
	festival_root.visible = enabled_effects.has(EFFECT_FESTIVAL)
	realm_tear_root.visible = enabled_effects.has(EFFECT_REALM_TEAR)
	rain_glass_root.visible = enabled_effects.has(EFFECT_RAIN_GLASS)


func _build_hellfire() -> void:
	var burn_overlay := Polygon2D.new()
	burn_overlay.name = "HellfireBurningSkyWash"
	burn_overlay.polygon = _screen_polygon()
	burn_overlay.color = Color(1.0, 0.25, 0.04, 0.05 * lerpf(0.7, 1.35, intensity))
	burn_overlay.material = _additive_material()
	hellfire_root.add_child(burn_overlay)
	hellfire_overlays.append({
		"node": burn_overlay,
		"base_alpha": burn_overlay.color.a,
		"phase": rng.randf_range(0.0, TAU),
		"speed": rng.randf_range(0.18, 0.34),
	})

	var smoke_overlay := Polygon2D.new()
	smoke_overlay.name = "HellfireSmokePressure"
	smoke_overlay.polygon = _screen_polygon()
	smoke_overlay.color = Color(0.12, 0.02, 0.02, 0.035 * lerpf(0.7, 1.2, intensity))
	hellfire_root.add_child(smoke_overlay)
	hellfire_overlays.append({
		"node": smoke_overlay,
		"base_alpha": smoke_overlay.color.a,
		"phase": rng.randf_range(0.0, TAU),
		"speed": rng.randf_range(0.09, 0.18),
	})

	var rift_count := roundi(lerpf(4.0, 8.0, intensity))
	for index in rift_count:
		var line := Line2D.new()
		line.name = "HellfireSkyRift%d" % index
		line.antialiased = true
		line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		line.end_cap_mode = Line2D.LINE_CAP_ROUND
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		line.width = rng.randf_range(2.4, 6.2)
		line.default_color = Color(1.0, rng.randf_range(0.34, 0.58), 0.08, rng.randf_range(0.12, 0.26))
		line.material = _additive_material()
		var cursor := Vector2(rng.randf_range(-300.0, 315.0), rng.randf_range(-540.0, -290.0))
		line.add_point(cursor)
		for segment in rng.randi_range(3, 6):
			cursor += Vector2(rng.randf_range(-44.0, 58.0), rng.randf_range(18.0, 56.0))
			line.add_point(cursor)
		hellfire_root.add_child(line)
		hellfire_rifts.append({
			"node": line,
			"base_alpha": line.default_color.a,
			"base_width": line.width,
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.6, 1.5),
		})

	var streak_count := roundi(lerpf(6.0, 14.0, intensity))
	for index in streak_count:
		var streak := _make_hellfire_streak(index)
		hellfire_streaks.append(streak)
		_reset_hellfire_streak(streak, float(index) / maxf(float(streak_count - 1), 1.0))

	var cinder_count := roundi(lerpf(18.0, 48.0, intensity))
	for index in cinder_count:
		var dot := _make_glow_dot(
			rng.randf_range(0.9, 2.4),
			Color(1.0, rng.randf_range(0.48, 0.76), 0.18, rng.randf_range(0.22, 0.58)),
			Color(1.0, 0.18, 0.02, rng.randf_range(0.025, 0.11))
		)
		var node := dot["node"] as Node2D
		node.name = "HellfireCinder%d" % index
		node.position = Vector2(rng.randf_range(-316.0, 316.0), rng.randf_range(-520.0, 530.0))
		hellfire_root.add_child(node)
		hellfire_cinders.append({
			"node": node,
			"velocity": Vector2(rng.randf_range(-8.0, 10.0), rng.randf_range(10.0, 38.0)),
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.8, 2.4),
			"base_alpha": rng.randf_range(0.35, 0.85),
			"base_scale": rng.randf_range(0.65, 1.35),
		})


func _make_hellfire_streak(index: int) -> Dictionary:
	var line := Line2D.new()
	line.name = "HellfireFallingBrand%d" % index
	line.antialiased = true
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	line.width = rng.randf_range(1.5, 3.6)
	line.default_color = Color(1.0, 0.45, 0.08, rng.randf_range(0.22, 0.48))
	line.material = _additive_material()
	line.add_point(Vector2.ZERO)
	line.add_point(Vector2(rng.randf_range(-10.0, 8.0), rng.randf_range(-54.0, -118.0)))
	hellfire_root.add_child(line)
	return {
		"node": line,
		"velocity": Vector2(rng.randf_range(-16.0, 22.0), rng.randf_range(82.0, 168.0)),
		"phase": rng.randf_range(0.0, TAU),
		"base_alpha": line.default_color.a,
		"base_width": line.width,
	}


func _reset_hellfire_streak(streak_data: Dictionary, progress: float = -1.0) -> void:
	var line := streak_data.get("node") as Line2D
	if line == null:
		return
	var normalized_progress := progress if progress >= 0.0 else rng.randf()
	line.position = Vector2(
		rng.randf_range(-300.0, 330.0),
		lerp(-HALF_VIEW.y - 140.0, HALF_VIEW.y + 60.0, normalized_progress)
	)
	streak_data["velocity"] = Vector2(rng.randf_range(-18.0, 24.0), rng.randf_range(78.0, 170.0) * lerpf(0.82, 1.25, intensity))
	streak_data["phase"] = rng.randf_range(0.0, TAU)
	line.modulate.a = 0.0


func _update_hellfire(delta: float, tick_seconds: float) -> void:
	for overlay_data in hellfire_overlays:
		var polygon := overlay_data.get("node") as Polygon2D
		if polygon == null:
			continue
		var color := polygon.color
		var pulse := 0.74 + sin(tick_seconds * float(overlay_data.get("speed", 0.2)) + float(overlay_data.get("phase", 0.0))) * 0.24
		color.a = float(overlay_data.get("base_alpha", 0.04)) * pulse
		polygon.color = color

	for rift_data in hellfire_rifts:
		var line := rift_data.get("node") as Line2D
		if line == null:
			continue
		var phase := float(rift_data.get("phase", 0.0))
		var speed := float(rift_data.get("speed", 1.0))
		var flicker := 0.58 + sin(tick_seconds * speed + phase) * 0.24 + sin(tick_seconds * speed * 4.1 + phase) * 0.12
		line.default_color.a = clampf(float(rift_data.get("base_alpha", 0.18)) * flicker * lerpf(0.8, 1.35, intensity), 0.02, 0.5)
		line.width = float(rift_data.get("base_width", 3.0)) * (0.85 + flicker * 0.26)

	for streak_data in hellfire_streaks:
		var line := streak_data.get("node") as Line2D
		if line == null:
			continue
		var velocity := streak_data.get("velocity", Vector2.ZERO) as Vector2
		line.position += velocity * delta
		line.position.x += sin(tick_seconds * 1.2 + float(streak_data.get("phase", 0.0))) * 6.0 * delta
		var edge_fade := 1.0
		if line.position.y < -HALF_VIEW.y + 20.0:
			edge_fade = clampf((line.position.y + HALF_VIEW.y + 140.0) / 160.0, 0.0, 1.0)
		elif line.position.y > HALF_VIEW.y - 120.0:
			edge_fade = clampf((HALF_VIEW.y + 40.0 - line.position.y) / 160.0, 0.0, 1.0)
		line.modulate.a = clampf(edge_fade * lerpf(0.55, 1.1, intensity), 0.0, 1.0)
		line.width = float(streak_data.get("base_width", 2.0)) * (0.82 + sin(tick_seconds * 5.0 + float(streak_data.get("phase", 0.0))) * 0.12)
		if line.position.y > HALF_VIEW.y + 80.0 or line.position.x < -HALF_VIEW.x - 80.0 or line.position.x > HALF_VIEW.x + 80.0:
			_reset_hellfire_streak(streak_data)

	for cinder_data in hellfire_cinders:
		var node := cinder_data.get("node") as Node2D
		if node == null:
			continue
		var phase := float(cinder_data.get("phase", 0.0))
		var speed := float(cinder_data.get("speed", 1.0))
		var velocity := cinder_data.get("velocity", Vector2.ZERO) as Vector2
		node.position += velocity * delta
		node.position.x += sin(tick_seconds * speed + phase) * 5.0 * delta
		if node.position.y > HALF_VIEW.y + 32.0:
			node.position.y = -HALF_VIEW.y - rng.randf_range(16.0, 80.0)
			node.position.x = rng.randf_range(-316.0, 316.0)
		var pulse := 0.48 + sin(tick_seconds * speed * 2.2 + phase) * 0.34
		node.modulate.a = clampf(float(cinder_data.get("base_alpha", 0.55)) * pulse * lerpf(0.75, 1.35, intensity), 0.03, 1.0)
		node.scale = Vector2.ONE * float(cinder_data.get("base_scale", 1.0)) * (0.82 + pulse * 0.24)


func _build_stormglass() -> void:
	var pressure_overlay := Polygon2D.new()
	pressure_overlay.name = "StormglassColdPressure"
	pressure_overlay.polygon = _screen_polygon()
	pressure_overlay.color = Color(0.3, 0.52, 0.72, 0.045 * lerpf(0.7, 1.25, intensity))
	stormglass_root.add_child(pressure_overlay)
	stormglass_overlays.append({
		"node": pressure_overlay,
		"base_alpha": pressure_overlay.color.a,
		"phase": rng.randf_range(0.0, TAU),
		"speed": rng.randf_range(0.11, 0.2),
		"flash": false,
	})

	for index in 3:
		var flash := Polygon2D.new()
		flash.name = "StormglassCloudFlash%d" % index
		flash.polygon = _screen_polygon()
		flash.color = Color(0.52, 0.82, 1.0, 0.0)
		flash.material = _additive_material()
		stormglass_root.add_child(flash)
		stormglass_overlays.append({
			"node": flash,
			"base_alpha": rng.randf_range(0.035, 0.075) * lerpf(0.75, 1.35, intensity),
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.18, 0.32),
			"flash": true,
		})

	var vein_count := roundi(lerpf(5.0, 10.0, intensity))
	for index in vein_count:
		var line := Line2D.new()
		line.name = "StormglassLightningVein%d" % index
		line.antialiased = true
		line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		line.end_cap_mode = Line2D.LINE_CAP_ROUND
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		line.width = rng.randf_range(1.1, 2.7)
		line.default_color = Color(0.58, 0.82, 1.0, 0.0)
		line.material = _additive_material()
		line.visible = false
		var cursor := Vector2(rng.randf_range(-300.0, 330.0), rng.randf_range(-530.0, -360.0))
		line.add_point(cursor)
		for segment in rng.randi_range(2, 5):
			cursor += Vector2(rng.randf_range(-42.0, 58.0), rng.randf_range(18.0, 54.0))
			line.add_point(cursor)
		stormglass_root.add_child(line)
		stormglass_lines.append({
			"node": line,
			"base_width": line.width,
			"active": false,
			"age": 0.0,
			"life": rng.randf_range(0.14, 0.28),
			"delay": rng.randf_range(0.8, 7.5),
		})


func _update_stormglass(delta: float, tick_seconds: float) -> void:
	var strongest_flash := 0.0
	for line_data in stormglass_lines:
		var line := line_data.get("node") as Line2D
		if line == null:
			continue

		if not bool(line_data.get("active", false)):
			line_data["delay"] = float(line_data.get("delay", 0.0)) - delta
			if float(line_data["delay"]) <= 0.0:
				line.visible = true
				line_data["active"] = true
				line_data["age"] = 0.0
				line_data["life"] = rng.randf_range(0.12, 0.32)
			continue

		var age := float(line_data.get("age", 0.0)) + delta
		var life := float(line_data.get("life", 0.2))
		line_data["age"] = age
		var progress := clampf(age / life, 0.0, 1.0)
		var fade := sin(progress * PI)
		strongest_flash = maxf(strongest_flash, fade)
		line.default_color = Color(0.58, 0.82, 1.0, 0.44 * fade * lerpf(0.8, 1.35, intensity))
		line.width = float(line_data.get("base_width", 1.8)) * (0.75 + fade * 0.55)

		if progress >= 1.0:
			line.visible = false
			line_data["active"] = false
			line_data["age"] = 0.0
			line_data["delay"] = rng.randf_range(6.0, 22.0) * lerpf(1.18, 0.62, intensity)

	for overlay_data in stormglass_overlays:
		var polygon := overlay_data.get("node") as Polygon2D
		if polygon == null:
			continue
		var base_alpha := float(overlay_data.get("base_alpha", 0.03))
		var phase := float(overlay_data.get("phase", 0.0))
		var speed := float(overlay_data.get("speed", 0.16))
		var color := polygon.color
		if bool(overlay_data.get("flash", false)):
			var soft_flash := pow(maxf(0.0, sin(tick_seconds * speed + phase)), 12.0)
			color.a = base_alpha * maxf(strongest_flash, soft_flash * 0.55)
		else:
			color.a = base_alpha * (0.78 + sin(tick_seconds * speed + phase) * 0.18)
		polygon.color = color


func _build_heavenbreak() -> void:
	var warmth_overlay := Polygon2D.new()
	warmth_overlay.name = "HeavenbreakWarmBloom"
	warmth_overlay.polygon = _screen_polygon()
	warmth_overlay.color = Color(1.0, 0.82, 0.38, 0.026 * lerpf(0.65, 1.25, intensity))
	warmth_overlay.material = _additive_material()
	heavenbreak_root.add_child(warmth_overlay)
	heavenbreak_rays.append({
		"node": warmth_overlay,
		"base_alpha": warmth_overlay.color.a,
		"phase": rng.randf_range(0.0, TAU),
		"speed": 0.16,
		"type": "overlay",
	})

	var ray_count := roundi(lerpf(7.0, 13.0, intensity))
	for index in ray_count:
		var top_x := rng.randf_range(-80.0, 360.0)
		var bottom_x := top_x + rng.randf_range(-250.0, 80.0)
		var top_width := rng.randf_range(10.0, 32.0)
		var bottom_width := rng.randf_range(48.0, 150.0)
		var ray := Polygon2D.new()
		ray.name = "HeavenbreakLightShaft%d" % index
		ray.polygon = PackedVector2Array([
			Vector2(top_x - top_width, -HALF_VIEW.y - 24.0),
			Vector2(top_x + top_width, -HALF_VIEW.y - 24.0),
			Vector2(bottom_x + bottom_width, rng.randf_range(-120.0, 510.0)),
			Vector2(bottom_x - bottom_width, rng.randf_range(-120.0, 510.0)),
		])
		ray.color = Color(1.0, rng.randf_range(0.82, 0.94), 0.46, rng.randf_range(0.025, 0.075) * lerpf(0.72, 1.35, intensity))
		ray.material = _additive_material()
		heavenbreak_root.add_child(ray)
		heavenbreak_rays.append({
			"node": ray,
			"base_alpha": ray.color.a,
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.08, 0.22),
			"base_x": ray.position.x,
			"type": "ray",
		})

	var prism_count := roundi(lerpf(10.0, 24.0, intensity))
	for index in prism_count:
		var dot := _make_glow_dot(
			rng.randf_range(1.0, 2.5),
			Color(1.0, 0.94, 0.56, rng.randf_range(0.28, 0.7)),
			Color(0.58, 0.92, 1.0, rng.randf_range(0.035, 0.13))
		)
		var node := dot["node"] as Node2D
		node.name = "HeavenbreakPrism%d" % index
		node.position = Vector2(rng.randf_range(-260.0, 300.0), rng.randf_range(-420.0, 180.0))
		heavenbreak_root.add_child(node)
		heavenbreak_prisms.append({
			"node": node,
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.45, 1.35),
			"base_alpha": rng.randf_range(0.35, 0.9),
			"base_scale": rng.randf_range(0.75, 1.35),
		})


func _update_heavenbreak(tick_seconds: float) -> void:
	for ray_data in heavenbreak_rays:
		var polygon := ray_data.get("node") as Polygon2D
		if polygon == null:
			continue
		var phase := float(ray_data.get("phase", 0.0))
		var speed := float(ray_data.get("speed", 0.14))
		var pulse := 0.72 + sin(tick_seconds * speed + phase) * 0.22
		var color := polygon.color
		color.a = float(ray_data.get("base_alpha", 0.04)) * pulse
		polygon.color = color
		if str(ray_data.get("type", "ray")) == "ray":
			polygon.position.x = float(ray_data.get("base_x", 0.0)) + sin(tick_seconds * speed * 0.75 + phase) * 8.0

	for prism_data in heavenbreak_prisms:
		var node := prism_data.get("node") as Node2D
		if node == null:
			continue
		var phase := float(prism_data.get("phase", 0.0))
		var speed := float(prism_data.get("speed", 0.8))
		var pulse := 0.54 + sin(tick_seconds * speed + phase) * 0.34
		node.modulate.a = clampf(float(prism_data.get("base_alpha", 0.6)) * pulse * lerpf(0.75, 1.3, intensity), 0.05, 1.0)
		node.scale = Vector2.ONE * float(prism_data.get("base_scale", 1.0)) * (0.82 + pulse * 0.26)


func _build_eclipse() -> void:
	var eclipse_center := Vector2(206.0, -410.0)
	eclipse_overlay = Polygon2D.new()
	eclipse_overlay.name = "EclipseShadowWash"
	eclipse_overlay.polygon = _screen_polygon()
	eclipse_overlay.color = Color(0.02, 0.04, 0.09, 0.13 * lerpf(0.75, 1.25, intensity))
	eclipse_root.add_child(eclipse_overlay)

	for index in 3:
		var ring := Line2D.new()
		ring.name = "EclipseCoronaRing%d" % index
		ring.antialiased = true
		ring.closed = true
		ring.width = rng.randf_range(3.5, 7.5)
		ring.default_color = Color(0.76, 0.9, 1.0, rng.randf_range(0.12, 0.28) * lerpf(0.75, 1.25, intensity))
		ring.material = _additive_material()
		_add_circle_points(ring, 46.0 + float(index) * 18.0, 44)
		ring.position = eclipse_center
		eclipse_root.add_child(ring)
		eclipse_corona.append({
			"node": ring,
			"base_alpha": ring.default_color.a,
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.16, 0.34),
			"type": "ring",
		})

	var ray_count := 28
	for index in ray_count:
		var angle := TAU * float(index) / float(ray_count) + rng.randf_range(-0.035, 0.035)
		var inner_radius := rng.randf_range(48.0, 62.0)
		var outer_radius := rng.randf_range(86.0, 146.0)
		var ray := Line2D.new()
		ray.name = "EclipseCoronaRay%d" % index
		ray.antialiased = true
		ray.width = rng.randf_range(0.9, 2.2)
		ray.default_color = Color(0.82, 0.94, 1.0, rng.randf_range(0.08, 0.22) * lerpf(0.7, 1.25, intensity))
		ray.material = _additive_material()
		ray.add_point(Vector2(cos(angle), sin(angle)) * inner_radius)
		ray.add_point(Vector2(cos(angle), sin(angle)) * outer_radius)
		ray.position = eclipse_center
		eclipse_root.add_child(ray)
		eclipse_corona.append({
			"node": ray,
			"base_alpha": ray.default_color.a,
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.22, 0.48),
			"type": "ray",
		})

	var mote_count := roundi(lerpf(12.0, 28.0, intensity))
	for index in mote_count:
		var dot := _make_glow_dot(
			rng.randf_range(0.9, 2.2),
			Color(0.62, 0.84, 1.0, rng.randf_range(0.22, 0.56)),
			Color(0.32, 0.46, 1.0, rng.randf_range(0.025, 0.11))
		)
		var node := dot["node"] as Node2D
		node.name = "EclipseOmenMote%d" % index
		node.position = Vector2(rng.randf_range(-300.0, 300.0), rng.randf_range(-510.0, 140.0))
		eclipse_root.add_child(node)
		eclipse_motes.append({
			"node": node,
			"velocity": Vector2(rng.randf_range(-4.0, 5.0), rng.randf_range(-3.0, 4.0)),
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.42, 1.2),
			"base_alpha": rng.randf_range(0.35, 0.85),
			"base_scale": rng.randf_range(0.7, 1.22),
		})


func _update_eclipse(delta: float, tick_seconds: float) -> void:
	if eclipse_overlay != null:
		var overlay_color := eclipse_overlay.color
		overlay_color.a = 0.11 * lerpf(0.75, 1.3, intensity) + sin(tick_seconds * 0.12) * 0.012
		eclipse_overlay.color = overlay_color

	for corona_data in eclipse_corona:
		var item := corona_data.get("node") as CanvasItem
		if item == null:
			continue
		var phase := float(corona_data.get("phase", 0.0))
		var speed := float(corona_data.get("speed", 0.24))
		var pulse := 0.74 + sin(tick_seconds * speed + phase) * 0.22
		item.modulate.a = clampf(pulse, 0.28, 1.0)
		if str(corona_data.get("type", "ring")) == "ring":
			item.scale = Vector2.ONE * (0.98 + sin(tick_seconds * speed * 0.65 + phase) * 0.025)
		else:
			item.scale = Vector2.ONE * (0.92 + pulse * 0.14)

	for mote_data in eclipse_motes:
		var node := mote_data.get("node") as Node2D
		if node == null:
			continue
		var phase := float(mote_data.get("phase", 0.0))
		var speed := float(mote_data.get("speed", 0.75))
		var velocity := mote_data.get("velocity", Vector2.ZERO) as Vector2
		node.position += velocity * delta
		node.position.x += sin(tick_seconds * speed + phase) * 3.0 * delta
		node.position.y += cos(tick_seconds * speed * 0.8 + phase) * 2.0 * delta
		if node.position.x < -HALF_VIEW.x - 24.0:
			node.position.x = HALF_VIEW.x + 24.0
		elif node.position.x > HALF_VIEW.x + 24.0:
			node.position.x = -HALF_VIEW.x - 24.0
		var pulse := 0.5 + sin(tick_seconds * speed + phase) * 0.34
		node.modulate.a = clampf(float(mote_data.get("base_alpha", 0.6)) * pulse * lerpf(0.7, 1.25, intensity), 0.04, 1.0)
		node.scale = Vector2.ONE * float(mote_data.get("base_scale", 1.0)) * (0.86 + pulse * 0.2)


func _build_aurora() -> void:
	var layer_count := roundi(lerpf(2.0, 3.0, intensity))
	for index in layer_count:
		var holder := Node2D.new()
		holder.name = "AuroraCurtainLayer%d" % index
		holder.position = Vector2(rng.randf_range(-16.0, 16.0), -424.0 + float(index) * 54.0)
		aurora_root.add_child(holder)

		var ribbon_color := _aurora_layer_color(index, layer_count)
		_populate_aurora_curtain(holder, index, ribbon_color)
		var edge_line := _make_aurora_edge_line(index, ribbon_color)
		holder.add_child(edge_line)
		aurora_ribbons.append({
			"type": "curtain_layer",
			"node": holder,
			"edge": edge_line,
			"color": ribbon_color,
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.06, 0.14),
			"base_y": holder.position.y,
			"base_x": holder.position.x,
			"base_alpha": rng.randf_range(0.68, 0.96),
		})

	var shimmer_count := roundi(lerpf(8.0, 18.0, intensity))
	for index in shimmer_count:
		var dot := _make_glow_dot(
			rng.randf_range(1.0, 2.2),
			Color(0.52, 0.92, 1.0, rng.randf_range(0.05, 0.12)),
			Color(0.38, 0.86, 1.0, rng.randf_range(0.01, 0.04))
		)
		dot["node"].name = "SkyShimmer%d" % index
		dot["node"].position = Vector2(
			rng.randf_range(-300.0, 300.0),
			rng.randf_range(-500.0, -210.0)
		)
		aurora_root.add_child(dot["node"])
		aurora_ribbons.append({
			"type": "shimmer",
			"node": dot["node"],
			"inner": dot["inner"],
			"outer": dot["outer"],
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.55, 1.4),
		})


func _populate_aurora_curtain(holder: Node2D, layer_index: int, color: Color) -> void:
	var band_count := roundi(lerpf(12.0, 24.0, intensity)) + layer_index * 3
	var full_width := 780.0
	var left := -full_width * 0.5
	for band_index in band_count:
		var t0 := float(band_index) / float(band_count)
		var t1 := float(band_index + 1) / float(band_count)
		var gap := rng.randf_range(2.5, 8.5)
		var x0 := left + full_width * t0 + gap
		var x1 := left + full_width * t1 - gap
		if x1 <= x0:
			continue

		var mid := (t0 + t1) * 0.5
		var lower_wave := (
			sin(mid * TAU * 1.15 + float(layer_index) * 0.72) * 38.0
			+ sin(mid * TAU * 2.45 + float(layer_index) * 1.31) * 12.0
			+ rng.randf_range(-8.0, 10.0)
		)
		var height := rng.randf_range(92.0, 238.0) * lerpf(0.78, 1.22, intensity)
		var top0 := lower_wave - height * rng.randf_range(0.82, 1.18)
		var top1 := lower_wave - height * rng.randf_range(0.78, 1.12)
		var bottom0 := lower_wave + rng.randf_range(-7.0, 15.0)
		var bottom1 := lower_wave + rng.randf_range(-8.0, 14.0)
		var band_color := Color(
			clampf(color.r + rng.randf_range(-0.04, 0.05), 0.0, 1.0),
			clampf(color.g + rng.randf_range(-0.05, 0.06), 0.0, 1.0),
			clampf(color.b + rng.randf_range(-0.04, 0.08), 0.0, 1.0),
			rng.randf_range(0.045, 0.13) * lerpf(0.7, 1.24, intensity)
		)

		var band := Polygon2D.new()
		band.name = "AuroraCutBand%d" % band_index
		band.material = _additive_material()
		band.color = band_color
		band.polygon = PackedVector2Array([
			Vector2(x0, bottom0),
			Vector2(x0 + rng.randf_range(-3.0, 7.0), top0),
			Vector2(x1 + rng.randf_range(-7.0, 4.0), top1),
			Vector2(x1, bottom1),
		])
		holder.add_child(band)

		if rng.randf() < 0.7:
			var rib := Line2D.new()
			rib.name = "AuroraRib%d" % band_index
			rib.antialiased = true
			rib.width = rng.randf_range(0.8, 2.2) * lerpf(0.8, 1.25, intensity)
			rib.default_color = Color(band_color.r, band_color.g, band_color.b, band_color.a * rng.randf_range(0.9, 1.8))
			rib.material = _additive_material()
			var rib_x := lerpf(x0, x1, rng.randf_range(0.35, 0.65))
			rib.add_point(Vector2(rib_x, lower_wave + rng.randf_range(0.0, 18.0)))
			rib.add_point(Vector2(rib_x + rng.randf_range(-8.0, 10.0), lower_wave - height * rng.randf_range(0.45, 0.96)))
			holder.add_child(rib)


func _make_aurora_edge_line(index: int, color: Color) -> Line2D:
	var line := Line2D.new()
	line.name = "AuroraCutEdge%d" % index
	line.width = lerpf(3.0, 6.5, intensity)
	line.default_color = Color(color.r, color.g, color.b, 0.12 * lerpf(0.65, 1.2, intensity))
	line.antialiased = true
	line.begin_cap_mode = Line2D.LINE_CAP_NONE
	line.end_cap_mode = Line2D.LINE_CAP_NONE
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.material = _additive_material()

	var point_count := 20
	for point_index in point_count:
		var t := float(point_index) / float(point_count - 1)
		var x := lerpf(-390.0, 390.0, t)
		var y := (
			sin(t * TAU * 1.15 + float(index) * 0.72) * 38.0
			+ sin(t * TAU * 2.45 + float(index) * 1.31) * 12.0
		)
		line.add_point(Vector2(x, y))
	return line


func _aurora_layer_color(index: int, layer_count: int) -> Color:
	var t := float(index) / maxf(float(layer_count - 1), 1.0)
	if index % 3 == 1:
		return Color(0.46, 0.2, 0.92, 1.0).lerp(Color(0.78, 0.22, 0.86, 1.0), t)
	if index % 3 == 2:
		return Color(0.26, 0.55, 1.0, 1.0).lerp(Color(0.18, 0.9, 0.95, 1.0), t)
	return Color(0.15, 0.95, 0.74, 1.0).lerp(Color(0.56, 1.0, 0.68, 1.0), t)


func _update_aurora(tick_seconds: float) -> void:
	for ribbon_data in aurora_ribbons:
		var node := ribbon_data.get("node") as Node2D
		if node == null:
			continue

		var phase := float(ribbon_data.get("phase", 0.0))
		var speed := float(ribbon_data.get("speed", 0.1))
		var pulse := 0.62 + sin(tick_seconds * speed + phase) * 0.22
		var alpha_scale := pulse * lerpf(0.65, 1.25, intensity)

		if str(ribbon_data.get("type", "curtain_layer")) == "shimmer":
			node.modulate.a = clampf(alpha_scale, 0.08, 0.46)
			node.scale = Vector2.ONE * (0.78 + alpha_scale * 0.34)
			continue

		var base_y := float(ribbon_data.get("base_y", node.position.y))
		var base_x := float(ribbon_data.get("base_x", node.position.x))
		node.position.x = base_x + sin(tick_seconds * speed * 0.5 + phase) * 24.0
		node.position.y = base_y + sin(tick_seconds * speed * 0.8 + phase) * 12.0
		node.modulate.a = clampf(float(ribbon_data.get("base_alpha", 0.8)) * alpha_scale, 0.22, 1.0)
		node.scale.y = 0.95 + sin(tick_seconds * speed * 0.75 + phase) * 0.035

		var color := ribbon_data.get("color") as Color
		var edge := ribbon_data.get("edge") as Line2D
		if edge != null:
			edge.default_color = Color(color.r, color.g, color.b, 0.11 * alpha_scale)


func _build_shooting_stars() -> void:
	var star_count := roundi(lerpf(1.0, 3.0, intensity))
	for index in star_count:
		var line := Line2D.new()
		line.name = "ShootingStar%d" % index
		line.width = rng.randf_range(1.4, 2.6)
		line.antialiased = true
		line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		line.end_cap_mode = Line2D.LINE_CAP_ROUND
		line.material = _additive_material()
		shooting_star_root.add_child(line)
		shooting_stars.append({
			"node": line,
			"age": 0.0,
			"life": 1.0,
			"delay": rng.randf_range(1.2, 12.0),
			"velocity": Vector2.ZERO,
			"active": false,
		})
		_set_shooting_star_idle(shooting_stars.back())


func _update_shooting_stars(delta: float) -> void:
	for star_data in shooting_stars:
		var line := star_data.get("node") as Line2D
		if line == null:
			continue

		if not bool(star_data.get("active", false)):
			star_data["delay"] = float(star_data.get("delay", 0.0)) - delta
			if float(star_data["delay"]) <= 0.0:
				_spawn_shooting_star(star_data)
			continue

		var age := float(star_data.get("age", 0.0)) + delta
		var life := float(star_data.get("life", 1.0))
		star_data["age"] = age
		line.position += (star_data.get("velocity", Vector2.ZERO) as Vector2) * delta
		var progress := clampf(age / life, 0.0, 1.0)
		var fade := sin(progress * PI)
		line.default_color = Color(0.66, 0.88, 1.0, 0.58 * fade * lerpf(0.75, 1.35, intensity))

		if progress >= 1.0:
			_set_shooting_star_idle(star_data)


func _spawn_shooting_star(star_data: Dictionary) -> void:
	var line := star_data.get("node") as Line2D
	if line == null:
		return

	var velocity := Vector2(rng.randf_range(430.0, 620.0), rng.randf_range(125.0, 245.0))
	var tail_length := rng.randf_range(86.0, 148.0) * lerpf(0.7, 1.25, intensity)
	line.clear_points()
	line.add_point(Vector2.ZERO)
	line.add_point(-velocity.normalized() * tail_length)
	line.position = Vector2(rng.randf_range(-310.0, 145.0), rng.randf_range(-520.0, -332.0))
	line.default_color = Color(0.66, 0.88, 1.0, 0.0)
	line.visible = true

	star_data["velocity"] = velocity
	star_data["age"] = 0.0
	star_data["life"] = rng.randf_range(0.72, 1.08)
	star_data["active"] = true


func _set_shooting_star_idle(star_data: Dictionary) -> void:
	var line := star_data.get("node") as Line2D
	if line != null:
		line.visible = false
	star_data["active"] = false
	star_data["age"] = 0.0
	star_data["delay"] = rng.randf_range(
		lerpf(18.0, 8.0, intensity),
		lerpf(44.0, 18.0, intensity)
	)


func _build_magic_motes() -> void:
	var anchors: Array[Vector2] = [
		Vector2(-222.0, -124.0),
		Vector2(-110.0, 12.0),
		Vector2(76.0, -36.0),
		Vector2(194.0, -206.0),
		Vector2(-28.0, 214.0),
	]
	var mote_count := roundi(lerpf(18.0, 58.0, intensity))
	for index in mote_count:
		var dot := _make_glow_dot(
			rng.randf_range(1.4, 3.2),
			Color(0.56, 0.86, 1.0, rng.randf_range(0.28, 0.64)),
			Color(0.26, 0.68, 1.0, rng.randf_range(0.05, 0.16))
		)
		var anchor: Vector2 = anchors[index % anchors.size()]
		dot["node"].name = "MagicMote%d" % index
		mote_root.add_child(dot["node"])
		magic_motes.append({
			"node": dot["node"],
			"anchor": anchor + Vector2(rng.randf_range(-18.0, 18.0), rng.randf_range(-14.0, 14.0)),
			"radius_x": rng.randf_range(18.0, 72.0),
			"radius_y": rng.randf_range(8.0, 34.0),
			"speed": rng.randf_range(0.18, 0.62),
			"phase": rng.randf_range(0.0, TAU),
			"base_scale": rng.randf_range(0.7, 1.25),
			"base_alpha": rng.randf_range(0.45, 0.92),
		})


func _update_magic_motes(tick_seconds: float) -> void:
	for mote_data in magic_motes:
		var node := mote_data.get("node") as Node2D
		if node == null:
			continue

		var anchor := mote_data.get("anchor", Vector2.ZERO) as Vector2
		var phase := float(mote_data.get("phase", 0.0))
		var speed := float(mote_data.get("speed", 0.35))
		var radius_x := float(mote_data.get("radius_x", 36.0))
		var radius_y := float(mote_data.get("radius_y", 18.0))
		var orbit := Vector2(
			cos(tick_seconds * speed + phase) * radius_x,
			sin(tick_seconds * speed * 1.35 + phase) * radius_y
		)
		var drift := Vector2(
			sin(tick_seconds * speed * 0.42 + phase) * 8.0,
			cos(tick_seconds * speed * 0.36 + phase) * 5.0
		)
		var pulse := 0.55 + sin(tick_seconds * speed * 3.2 + phase) * 0.28
		node.position = anchor + orbit + drift
		node.modulate.a = clampf(float(mote_data.get("base_alpha", 0.7)) * pulse * lerpf(0.7, 1.3, intensity), 0.05, 1.0)
		node.scale = Vector2.ONE * float(mote_data.get("base_scale", 1.0)) * (0.82 + pulse * 0.22)


func _build_fireflies() -> void:
	var firefly_count := roundi(lerpf(16.0, 54.0, intensity))
	for index in firefly_count:
		var yellow_shift := rng.randf()
		var inner := Color(
			lerpf(0.78, 1.0, yellow_shift),
			lerpf(1.0, 0.86, yellow_shift),
			lerpf(0.42, 0.22, yellow_shift),
			rng.randf_range(0.34, 0.76)
		)
		var outer := Color(inner.r, inner.g, inner.b, rng.randf_range(0.04, 0.14))
		var dot := _make_glow_dot(rng.randf_range(1.2, 2.8), inner, outer)
		dot["node"].name = "NightGlowBug%d" % index
		dot["node"].position = Vector2(
			rng.randf_range(-314.0, 314.0),
			rng.randf_range(250.0, 540.0)
		)
		firefly_root.add_child(dot["node"])
		fireflies.append({
			"node": dot["node"],
			"velocity": Vector2(rng.randf_range(-9.0, 12.0), rng.randf_range(-5.0, 6.0)),
			"phase": rng.randf_range(0.0, TAU),
			"pulse_speed": rng.randf_range(1.0, 2.4),
			"base_scale": rng.randf_range(0.65, 1.3),
			"base_alpha": rng.randf_range(0.5, 1.0),
		})


func _update_fireflies(delta: float, tick_seconds: float) -> void:
	for firefly_data in fireflies:
		var node := firefly_data.get("node") as Node2D
		if node == null:
			continue

		var phase := float(firefly_data.get("phase", 0.0))
		var velocity := firefly_data.get("velocity", Vector2.ZERO) as Vector2
		var bob := Vector2(
			sin(tick_seconds * 0.8 + phase) * 5.0,
			cos(tick_seconds * 0.7 + phase) * 3.0
		)
		node.position += (velocity + bob) * delta

		if node.position.x < -HALF_VIEW.x - 28.0:
			node.position.x = HALF_VIEW.x + 28.0
		elif node.position.x > HALF_VIEW.x + 28.0:
			node.position.x = -HALF_VIEW.x - 28.0
		if node.position.y < 218.0:
			node.position.y = 540.0
		elif node.position.y > 556.0:
			node.position.y = 232.0

		var pulse := 0.45 + sin(tick_seconds * float(firefly_data.get("pulse_speed", 1.0)) + phase) * 0.36
		node.modulate.a = clampf(float(firefly_data.get("base_alpha", 0.8)) * pulse * lerpf(0.7, 1.35, intensity), 0.06, 1.0)
		node.scale = Vector2.ONE * float(firefly_data.get("base_scale", 1.0)) * (0.85 + pulse * 0.3)


func _build_festival() -> void:
	festival_overlay = Polygon2D.new()
	festival_overlay.name = "FestivalWarmOverlay"
	festival_overlay.z_index = -8
	festival_overlay.color = Color(1.0, 0.52, 0.18, 0.035 * lerpf(0.75, 1.4, intensity))
	festival_overlay.polygon = PackedVector2Array([
		Vector2(-HALF_VIEW.x, -HALF_VIEW.y),
		Vector2(HALF_VIEW.x, -HALF_VIEW.y),
		Vector2(HALF_VIEW.x, HALF_VIEW.y),
		Vector2(-HALF_VIEW.x, HALF_VIEW.y),
	])
	festival_root.add_child(festival_overlay)

	var window_positions: Array[Vector2] = [
		Vector2(-214.0, -82.0),
		Vector2(-180.0, -6.0),
		Vector2(-132.0, -156.0),
		Vector2(-72.0, -62.0),
		Vector2(-28.0, 42.0),
		Vector2(22.0, -122.0),
		Vector2(-294.0, 422.0),
		Vector2(-240.0, 478.0),
		Vector2(-176.0, 444.0),
		Vector2(-96.0, 500.0),
		Vector2(-16.0, 458.0),
		Vector2(58.0, 492.0),
		Vector2(132.0, 462.0),
		Vector2(206.0, 504.0),
		Vector2(274.0, 438.0),
	]
	for index in window_positions.size():
		var dot := _make_glow_dot(
			rng.randf_range(1.6, 3.2),
			Color(1.0, 0.77, 0.34, rng.randf_range(0.45, 0.88)),
			Color(1.0, 0.43, 0.16, rng.randf_range(0.06, 0.18))
		)
		var node := dot["node"] as Node2D
		node.name = "FestivalWindowGlow%d" % index
		node.position = window_positions[index] + Vector2(rng.randf_range(-4.0, 4.0), rng.randf_range(-3.0, 3.0))
		festival_root.add_child(node)
		festival_window_glows.append({
			"node": node,
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.7, 1.8),
			"base_alpha": rng.randf_range(0.5, 1.0),
			"base_scale": rng.randf_range(0.8, 1.45),
		})

	var lantern_count := roundi(lerpf(5.0, 12.0, intensity))
	for index in lantern_count:
		var lantern_data := _make_festival_lantern(index)
		festival_lanterns.append(lantern_data)
		_reset_festival_lantern(lantern_data, false, float(index) / maxf(float(lantern_count - 1), 1.0))

	var mote_count := roundi(lerpf(10.0, 28.0, intensity))
	for index in mote_count:
		var dot := _make_glow_dot(
			rng.randf_range(0.9, 2.0),
			Color(1.0, 0.88, 0.45, rng.randf_range(0.18, 0.44)),
			Color(1.0, 0.5, 0.12, rng.randf_range(0.02, 0.08))
		)
		var node := dot["node"] as Node2D
		node.name = "FestivalVillageMote%d" % index
		node.position = Vector2(rng.randf_range(-295.0, 305.0), rng.randf_range(350.0, 534.0))
		festival_root.add_child(node)
		festival_window_glows.append({
			"node": node,
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.45, 1.15),
			"base_alpha": rng.randf_range(0.2, 0.55),
			"base_scale": rng.randf_range(0.65, 1.15),
			"floaty": true,
		})


func _make_festival_lantern(index: int) -> Dictionary:
	var holder := Node2D.new()
	holder.name = "FestivalLantern%d" % index
	holder.material = _additive_material()
	festival_root.add_child(holder)

	var glow := Polygon2D.new()
	glow.name = "LanternGlow"
	glow.polygon = _circle_polygon(rng.randf_range(9.0, 15.0), 16)
	glow.color = Color(1.0, 0.48, 0.12, rng.randf_range(0.06, 0.16))
	holder.add_child(glow)

	var body := Polygon2D.new()
	body.name = "LanternBody"
	body.polygon = PackedVector2Array([
		Vector2(-3.4, -5.8),
		Vector2(3.4, -5.8),
		Vector2(4.6, 2.0),
		Vector2(0.0, 7.0),
		Vector2(-4.6, 2.0),
	])
	body.color = Color(1.0, 0.72, 0.28, rng.randf_range(0.65, 0.95))
	holder.add_child(body)

	var wick := Polygon2D.new()
	wick.name = "LanternCore"
	wick.polygon = _circle_polygon(1.5, 8)
	wick.color = Color(1.0, 0.94, 0.52, 0.95)
	holder.add_child(wick)

	return {
		"node": holder,
		"velocity": Vector2.ZERO,
		"phase": rng.randf_range(0.0, TAU),
		"speed": rng.randf_range(0.9, 1.8),
		"base_scale": rng.randf_range(0.72, 1.12),
	}


func _update_festival(delta: float, tick_seconds: float) -> void:
	if festival_overlay != null:
		festival_overlay.color.a = (0.028 + sin(tick_seconds * 0.28) * 0.007) * lerpf(0.75, 1.4, intensity)

	for glow_data in festival_window_glows:
		var node := glow_data.get("node") as Node2D
		if node == null:
			continue

		var phase := float(glow_data.get("phase", 0.0))
		var speed := float(glow_data.get("speed", 1.0))
		var pulse := 0.62 + sin(tick_seconds * speed + phase) * 0.26 + sin(tick_seconds * speed * 2.7 + phase) * 0.08
		node.modulate.a = clampf(float(glow_data.get("base_alpha", 0.5)) * pulse * lerpf(0.85, 1.35, intensity), 0.04, 1.0)
		node.scale = Vector2.ONE * float(glow_data.get("base_scale", 1.0)) * (0.85 + pulse * 0.2)
		if bool(glow_data.get("floaty", false)):
			node.position.y += sin(tick_seconds * speed + phase) * 2.5 * delta
			node.position.x += cos(tick_seconds * speed * 0.7 + phase) * 3.0 * delta

	for lantern_data in festival_lanterns:
		var node := lantern_data.get("node") as Node2D
		if node == null:
			continue

		var phase := float(lantern_data.get("phase", 0.0))
		var speed := float(lantern_data.get("speed", 1.0))
		var velocity := lantern_data.get("velocity", Vector2.ZERO) as Vector2
		node.position += velocity * delta
		node.position.x += sin(tick_seconds * speed + phase) * 8.0 * delta
		node.rotation = sin(tick_seconds * speed * 0.65 + phase) * 0.08
		var pulse := 0.68 + sin(tick_seconds * speed * 2.1 + phase) * 0.24
		node.modulate.a = clampf(pulse * lerpf(0.75, 1.2, intensity), 0.25, 1.0)
		node.scale = Vector2.ONE * float(lantern_data.get("base_scale", 1.0)) * (0.92 + pulse * 0.1)

		if node.position.y < -HALF_VIEW.y - 60.0 or node.position.x < -HALF_VIEW.x - 80.0 or node.position.x > HALF_VIEW.x + 80.0:
			_reset_festival_lantern(lantern_data, true)


func _reset_festival_lantern(lantern_data: Dictionary, from_bottom: bool, progress: float = -1.0) -> void:
	var node := lantern_data.get("node") as Node2D
	if node == null:
		return

	var normalized_progress := progress if progress >= 0.0 else rng.randf()
	node.position.x = rng.randf_range(-270.0, 285.0)
	node.position.y = rng.randf_range(420.0, 560.0) if from_bottom else lerp(560.0, 250.0, normalized_progress)
	node.scale = Vector2.ONE * float(lantern_data.get("base_scale", 1.0))
	lantern_data["velocity"] = Vector2(
		rng.randf_range(-5.0, 7.0),
		-rng.randf_range(10.0, 28.0) * lerpf(0.8, 1.25, intensity)
	)
	lantern_data["phase"] = rng.randf_range(0.0, TAU)


func _build_realm_tears() -> void:
	var tear := Node2D.new()
	tear.name = "RealmTear"
	tear.visible = false
	tear.material = _additive_material()
	realm_tear_root.add_child(tear)

	var segments: Array[Line2D] = []
	var points: Array[Vector2] = [
		Vector2(-4.0, -54.0),
		Vector2(11.0, -33.0),
		Vector2(-3.0, -12.0),
		Vector2(8.0, 10.0),
		Vector2(-7.0, 36.0),
		Vector2(5.0, 62.0),
	]
	for index in points.size() - 1:
		var glow := _make_realm_tear_line(points[index], points[index + 1], 7.0, Color(0.38, 0.05, 1.0, 0.18))
		var core := _make_realm_tear_line(points[index], points[index + 1], 2.2, Color(0.35, 0.96, 1.0, 0.72))
		tear.add_child(glow)
		tear.add_child(core)
		segments.append(glow)
		segments.append(core)

	var branches := [
		[Vector2(9.0, -30.0), Vector2(38.0, -44.0)],
		[Vector2(-2.0, -11.0), Vector2(-31.0, -2.0)],
		[Vector2(8.0, 10.0), Vector2(34.0, 25.0)],
		[Vector2(-7.0, 36.0), Vector2(-34.0, 54.0)],
	]
	for branch in branches:
		var branch_points := branch as Array
		var branch_glow := _make_realm_tear_line(branch_points[0], branch_points[1], 4.2, Color(0.82, 0.12, 1.0, 0.14))
		var branch_core := _make_realm_tear_line(branch_points[0], branch_points[1], 1.3, Color(0.46, 0.92, 1.0, 0.52))
		tear.add_child(branch_glow)
		tear.add_child(branch_core)
		segments.append(branch_glow)
		segments.append(branch_core)

	realm_tears.append({
		"node": tear,
		"segments": segments,
		"active": false,
		"age": 0.0,
		"life": 3.8,
		"delay": rng.randf_range(1.0, 4.0),
	})


func _make_realm_tear_line(start: Vector2, end: Vector2, width: float, color: Color) -> Line2D:
	var line := Line2D.new()
	line.antialiased = true
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	line.width = width
	line.default_color = color
	line.material = _additive_material()
	line.add_point(start)
	line.add_point(end)
	return line


func _update_realm_tears(delta: float, tick_seconds: float) -> void:
	for tear_data in realm_tears:
		var node := tear_data.get("node") as Node2D
		if node == null:
			continue

		if not bool(tear_data.get("active", false)):
			tear_data["delay"] = float(tear_data.get("delay", 0.0)) - delta
			if float(tear_data["delay"]) <= 0.0:
				_spawn_realm_tear(tear_data)
			continue

		var age := float(tear_data.get("age", 0.0)) + delta
		var life := float(tear_data.get("life", 3.8))
		tear_data["age"] = age
		var progress := clampf(age / life, 0.0, 1.0)
		var open_amount := sin(progress * PI)
		var shimmer := 0.75 + sin(tick_seconds * 8.0) * 0.18
		node.modulate.a = clampf(open_amount * shimmer * lerpf(0.78, 1.35, intensity), 0.0, 1.0)
		node.scale = Vector2(
			0.55 + open_amount * 0.55,
			0.12 + open_amount * 0.96
		)
		node.rotation += sin(tick_seconds * 2.2) * delta * 0.018

		if progress >= 1.0:
			node.visible = false
			tear_data["active"] = false
			tear_data["age"] = 0.0
			tear_data["delay"] = rng.randf_range(18.0, 44.0) * lerpf(1.2, 0.55, intensity)


func _spawn_realm_tear(tear_data: Dictionary) -> void:
	var node := tear_data.get("node") as Node2D
	if node == null:
		return

	var anchors: Array[Vector2] = [
		Vector2(236.0, -356.0),
		Vector2(-236.0, -318.0),
		Vector2(124.0, -438.0),
		Vector2(292.0, -214.0),
	]
	node.position = anchors[rng.randi_range(0, anchors.size() - 1)] + Vector2(rng.randf_range(-24.0, 24.0), rng.randf_range(-18.0, 18.0))
	node.rotation = rng.randf_range(-0.42, 0.34)
	node.scale = Vector2(0.4, 0.08)
	node.modulate.a = 0.0
	node.visible = true
	tear_data["active"] = true
	tear_data["age"] = 0.0
	tear_data["life"] = rng.randf_range(3.0, 5.0)


func _build_rain_glass() -> void:
	var hit_count := roundi(lerpf(2.0, 5.0, intensity))
	for index in hit_count:
		var hit := Node2D.new()
		hit.name = "RainGlassHit%d" % index
		hit.visible = false
		rain_glass_root.add_child(hit)

		var lens_blob := Polygon2D.new()
		lens_blob.name = "GlassLensBlob"
		lens_blob.polygon = _circle_polygon(rng.randf_range(20.0, 42.0), 22)
		lens_blob.color = Color(0.58, 0.78, 1.0, rng.randf_range(0.025, 0.07))
		lens_blob.material = _additive_material()
		lens_blob.scale = Vector2(rng.randf_range(0.82, 1.45), rng.randf_range(0.55, 1.1))
		hit.add_child(lens_blob)

		var ring := Line2D.new()
		ring.name = "GlassRipple"
		ring.antialiased = true
		ring.width = rng.randf_range(1.4, 2.8)
		ring.default_color = Color(0.78, 0.92, 1.0, rng.randf_range(0.18, 0.32))
		ring.material = _additive_material()
		_add_circle_points(ring, rng.randf_range(16.0, 34.0), 22)
		hit.add_child(ring)

		var highlight := Line2D.new()
		highlight.name = "GlassHighlight"
		highlight.antialiased = true
		highlight.width = rng.randf_range(0.9, 1.8)
		highlight.default_color = Color(0.92, 0.98, 1.0, rng.randf_range(0.18, 0.34))
		highlight.material = _additive_material()
		highlight.add_point(Vector2(rng.randf_range(-18.0, -8.0), rng.randf_range(-16.0, -7.0)))
		highlight.add_point(Vector2(rng.randf_range(4.0, 18.0), rng.randf_range(-20.0, -10.0)))
		hit.add_child(highlight)

		var streak := Line2D.new()
		streak.name = "GlassDrip"
		streak.antialiased = true
		streak.width = rng.randf_range(1.1, 2.4)
		streak.default_color = Color(0.82, 0.94, 1.0, rng.randf_range(0.14, 0.28))
		streak.material = _additive_material()
		streak.add_point(Vector2.ZERO)
		streak.add_point(Vector2(rng.randf_range(-4.0, 4.0), rng.randf_range(42.0, 108.0)))
		hit.add_child(streak)

		rain_glass_hits.append({
			"node": hit,
			"blob": lens_blob,
			"ring": ring,
			"highlight": highlight,
			"streak": streak,
			"active": false,
			"age": 0.0,
			"life": 1.8,
			"delay": rng.randf_range(0.35, 5.5),
			"drip_speed": rng.randf_range(10.0, 34.0),
		})


func _update_rain_glass(delta: float) -> void:
	for hit_data in rain_glass_hits:
		var node := hit_data.get("node") as Node2D
		if node == null:
			continue

		if not bool(hit_data.get("active", false)):
			hit_data["delay"] = float(hit_data.get("delay", 0.0)) - delta
			if float(hit_data["delay"]) <= 0.0:
				_spawn_rain_glass_hit(hit_data)
			continue

		var age := float(hit_data.get("age", 0.0)) + delta
		var life := float(hit_data.get("life", 1.2))
		hit_data["age"] = age
		var progress := clampf(age / life, 0.0, 1.0)
		var fade := 1.0 - progress
		node.modulate.a = fade * fade * lerpf(0.55, 1.18, intensity)
		node.scale = Vector2.ONE * lerpf(0.82, 2.45, progress)
		node.position.y += float(hit_data.get("drip_speed", 12.0)) * delta * progress

		if progress >= 1.0:
			node.visible = false
			hit_data["active"] = false
			hit_data["age"] = 0.0
			hit_data["delay"] = rng.randf_range(4.5, 16.0) * lerpf(1.15, 0.58, intensity)


func _spawn_rain_glass_hit(hit_data: Dictionary) -> void:
	var node := hit_data.get("node") as Node2D
	if node == null:
		return

	node.position = Vector2(
		rng.randf_range(-HALF_VIEW.x + 64.0, HALF_VIEW.x - 64.0),
		rng.randf_range(-HALF_VIEW.y + 98.0, HALF_VIEW.y - 170.0)
	)
	node.rotation = rng.randf_range(-0.18, 0.18)
	node.scale = Vector2.ONE * rng.randf_range(0.9, 1.55)
	node.modulate.a = 0.0
	node.visible = true
	hit_data["active"] = true
	hit_data["age"] = 0.0
	hit_data["life"] = rng.randf_range(1.35, 2.45)
	hit_data["drip_speed"] = rng.randf_range(10.0, 38.0)


func _make_glow_dot(radius: float, inner_color: Color, outer_color: Color) -> Dictionary:
	var holder := Node2D.new()
	holder.material = _additive_material()

	var outer := Polygon2D.new()
	outer.polygon = _circle_polygon(radius * 4.2, 14)
	outer.color = outer_color
	holder.add_child(outer)

	var inner := Polygon2D.new()
	inner.polygon = _circle_polygon(radius, 10)
	inner.color = inner_color
	holder.add_child(inner)

	return {
		"node": holder,
		"inner": inner,
		"outer": outer,
	}


func _circle_polygon(radius: float, points: int) -> PackedVector2Array:
	var polygon := PackedVector2Array()
	var safe_points := maxi(points, 3)
	for index in safe_points:
		var angle := TAU * float(index) / float(safe_points)
		polygon.append(Vector2(cos(angle), sin(angle)) * radius)
	return polygon


func _screen_polygon() -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(-HALF_VIEW.x, -HALF_VIEW.y),
		Vector2(HALF_VIEW.x, -HALF_VIEW.y),
		Vector2(HALF_VIEW.x, HALF_VIEW.y),
		Vector2(-HALF_VIEW.x, HALF_VIEW.y),
	])


func _add_circle_points(line: Line2D, radius: float, points: int) -> void:
	var safe_points := maxi(points, 6)
	for index in safe_points + 1:
		var angle := TAU * float(index) / float(safe_points)
		line.add_point(Vector2(cos(angle), sin(angle)) * radius)


func _normalized_effects(effects: Array) -> Array[String]:
	var normalized: Array[String] = []
	for effect in EFFECT_ORDER:
		if effects.has(effect):
			normalized.append(effect)
	return normalized


func _effect_key(effects: Array[String]) -> String:
	var parts := PackedStringArray()
	for effect in effects:
		parts.append(effect)
	return "|".join(parts)


func _clear_root(root: Node) -> void:
	for child in root.get_children():
		root.remove_child(child)
		child.queue_free()


func _additive_material() -> CanvasItemMaterial:
	var canvas_material := CanvasItemMaterial.new()
	canvas_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return canvas_material
