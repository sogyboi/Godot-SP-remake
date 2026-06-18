extends Node2D
class_name MainMenuWeatherParticles

const KIND_RAIN := "rain"
const KIND_SNOW := "snow"
const VIEW_SIZE := Vector2(640.0, 1136.0)
const HALF_VIEW := VIEW_SIZE * 0.5

var weather_kind := KIND_RAIN
var intensity := 0.65
var particles: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var _last_particle_target := -1


func _ready() -> void:
	rng.randomize()
	_rebuild_particles()
	set_process(visible)


func configure(kind: String, new_intensity: float) -> void:
	var normalized := KIND_SNOW if kind.strip_edges().to_lower() == KIND_SNOW else KIND_RAIN
	var clamped_intensity := clampf(new_intensity, 0.0, 1.0)
	var target := _target_particle_count(normalized, clamped_intensity)
	var should_rebuild := normalized != weather_kind or target != _last_particle_target

	weather_kind = normalized
	intensity = clamped_intensity
	if should_rebuild:
		_rebuild_particles()
	else:
		_retune_particles()
	set_process(visible)


func _process(delta: float) -> void:
	var tick_seconds := Time.get_ticks_msec() * 0.001
	for particle_data in particles:
		var node := particle_data.get("node") as Node2D
		if node == null:
			continue

		var velocity := particle_data.get("velocity", Vector2.ZERO) as Vector2
		node.position += velocity * delta
		if weather_kind == KIND_SNOW:
			var sway_speed := float(particle_data.get("sway_speed", 1.0))
			var sway_amount := float(particle_data.get("sway_amount", 8.0))
			var phase := float(particle_data.get("phase", 0.0))
			node.position.x += sin(tick_seconds * sway_speed + phase) * sway_amount * delta
			node.rotation += float(particle_data.get("rotation_speed", 0.0)) * delta

		if node.position.y > HALF_VIEW.y + 120.0 or node.position.x > HALF_VIEW.x + 160.0:
			_reset_particle(particle_data, true)
		elif node.position.x < -HALF_VIEW.x - 160.0:
			node.position.x = HALF_VIEW.x + rng.randf_range(12.0, 90.0)


func _rebuild_particles() -> void:
	for child in get_children():
		child.queue_free()
	particles.clear()

	_last_particle_target = _target_particle_count(weather_kind, intensity)
	for index in _last_particle_target:
		var particle_data := _make_rain_particle() if weather_kind == KIND_RAIN else _make_snow_particle()
		particles.append(particle_data)
		_reset_particle(particle_data, false, float(index) / maxf(float(_last_particle_target - 1), 1.0))


func _retune_particles() -> void:
	for particle_data in particles:
		_configure_particle_motion(particle_data)


func _make_rain_particle() -> Dictionary:
	var line := Line2D.new()
	line.antialiased = true
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	line.width = rng.randf_range(0.45, 1.15) * lerpf(0.82, 1.18, intensity)
	line.default_color = Color(0.62, 0.82, 1.0, rng.randf_range(0.07, 0.19) * lerpf(0.8, 1.35, intensity))
	line.add_point(Vector2.ZERO)
	line.add_point(Vector2(rng.randf_range(4.0, 9.0), rng.randf_range(13.0, 27.0)))
	line.rotation = rng.randf_range(-0.08, 0.05)
	add_child(line)
	var particle_data := {
		"node": line,
		"velocity": Vector2.ZERO,
	}
	_configure_particle_motion(particle_data)
	return particle_data


func _make_snow_particle() -> Dictionary:
	var flake := Polygon2D.new()
	var radius := rng.randf_range(1.5, 3.6) * lerpf(0.85, 1.3, intensity)
	flake.polygon = _circle_polygon(radius, 8)
	flake.color = Color(0.88, 0.95, 1.0, rng.randf_range(0.34, 0.68) * lerpf(0.75, 1.25, intensity))
	add_child(flake)
	var particle_data := {
		"node": flake,
		"velocity": Vector2.ZERO,
		"sway_speed": 0.0,
		"sway_amount": 0.0,
		"rotation_speed": 0.0,
		"phase": 0.0,
	}
	_configure_particle_motion(particle_data)
	return particle_data


func _configure_particle_motion(particle_data: Dictionary) -> void:
	if weather_kind == KIND_RAIN:
		particle_data["velocity"] = Vector2(
			rng.randf_range(46.0, 116.0) * lerpf(0.75, 1.2, intensity),
			rng.randf_range(430.0, 760.0) * lerpf(0.78, 1.18, intensity)
		)
		return

	particle_data["velocity"] = Vector2(
		rng.randf_range(-18.0, 32.0) * lerpf(0.75, 1.2, intensity),
		rng.randf_range(42.0, 118.0) * lerpf(0.7, 1.35, intensity)
	)
	particle_data["sway_speed"] = rng.randf_range(0.7, 1.7)
	particle_data["sway_amount"] = rng.randf_range(7.0, 22.0)
	particle_data["rotation_speed"] = rng.randf_range(-0.55, 0.55)
	particle_data["phase"] = rng.randf_range(0.0, TAU)


func _reset_particle(particle_data: Dictionary, from_top: bool, progress: float = -1.0) -> void:
	var node := particle_data.get("node") as Node2D
	if node == null:
		return

	var normalized_progress := progress
	if normalized_progress < 0.0:
		normalized_progress = rng.randf()

	node.position.x = rng.randf_range(-HALF_VIEW.x - 80.0, HALF_VIEW.x + 80.0)
	if from_top:
		node.position.y = -HALF_VIEW.y - rng.randf_range(20.0, 130.0)
	else:
		node.position.y = lerp(-HALF_VIEW.y - 80.0, HALF_VIEW.y + 80.0, normalized_progress)
	node.rotation = rng.randf_range(-0.2, 0.2) if weather_kind == KIND_RAIN else rng.randf_range(-PI, PI)
	_configure_particle_motion(particle_data)


func _target_particle_count(kind: String, particle_intensity: float) -> int:
	if kind == KIND_SNOW:
		return roundi(lerpf(22.0, 88.0, particle_intensity))
	return roundi(lerpf(58.0, 178.0, particle_intensity))


func _circle_polygon(radius: float, points: int) -> PackedVector2Array:
	var polygon := PackedVector2Array()
	var safe_points := maxi(points, 3)
	for index in safe_points:
		var angle := TAU * float(index) / float(safe_points)
		polygon.append(Vector2(cos(angle), sin(angle)) * radius)
	return polygon
