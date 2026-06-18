extends Node2D

const PETAL_TEXTURE := preload("res://ref/sprites/cherry_petal.svg")
const PETAL_COUNT := 24
const VIEW_SIZE := Vector2(640.0, 1136.0)
const HALF_VIEW := VIEW_SIZE * 0.5

var petals: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	_build_petals()


func _process(delta: float) -> void:
	for petal_data in petals:
		var sprite := petal_data["sprite"] as Sprite2D
		if sprite == null:
			continue
		var velocity := petal_data["velocity"] as Vector2
		var sway_speed := float(petal_data["sway_speed"])
		var sway_amount := float(petal_data["sway_amount"])
		var rotation_speed := float(petal_data["rotation_speed"])
		var phase := float(petal_data["phase"])

		sprite.position += velocity * delta
		sprite.position.x += sin(Time.get_ticks_msec() * 0.001 * sway_speed + phase) * sway_amount * delta
		sprite.rotation += rotation_speed * delta

		if sprite.position.y > HALF_VIEW.y + 90.0:
			_reset_petal(petal_data, true)
		elif sprite.position.x < -HALF_VIEW.x - 120.0:
			sprite.position.x = HALF_VIEW.x + rng.randf_range(12.0, 90.0)
		elif sprite.position.x > HALF_VIEW.x + 120.0:
			sprite.position.x = -HALF_VIEW.x - rng.randf_range(12.0, 90.0)


func _build_petals() -> void:
	for child in get_children():
		child.queue_free()
	petals.clear()

	for index in PETAL_COUNT:
		var sprite := Sprite2D.new()
		sprite.texture = PETAL_TEXTURE
		sprite.centered = true
		sprite.modulate = Color(1.0, 0.94 + rng.randf_range(-0.04, 0.03), 0.97, rng.randf_range(0.42, 0.75))
		add_child(sprite)

		var petal_data := {
			"sprite": sprite,
			"velocity": Vector2.ZERO,
			"sway_speed": 0.0,
			"sway_amount": 0.0,
			"rotation_speed": 0.0,
			"phase": 0.0,
		}
		petals.append(petal_data)
		_reset_petal(petal_data, false, float(index) / max(1.0, float(PETAL_COUNT - 1)))


func _reset_petal(petal_data: Dictionary, from_top: bool, progress: float = -1.0) -> void:
	var sprite := petal_data["sprite"] as Sprite2D
	if sprite == null:
		return

	var normalized_progress := progress
	if normalized_progress < 0.0:
		normalized_progress = rng.randf()

	var scale_value := rng.randf_range(0.11, 0.22)
	sprite.scale = Vector2.ONE * scale_value
	sprite.rotation = rng.randf_range(-PI, PI)
	sprite.position.x = rng.randf_range(-HALF_VIEW.x - 40.0, HALF_VIEW.x + 40.0)
	if from_top:
		sprite.position.y = -HALF_VIEW.y - rng.randf_range(20.0, 120.0)
	else:
		sprite.position.y = lerp(-HALF_VIEW.y - 60.0, HALF_VIEW.y + 60.0, normalized_progress)

	var downward_speed := rng.randf_range(36.0, 78.0)
	var horizontal_drift := rng.randf_range(-10.0, 16.0)
	petal_data["velocity"] = Vector2(horizontal_drift, downward_speed)
	petal_data["sway_speed"] = rng.randf_range(0.9, 1.8)
	petal_data["sway_amount"] = rng.randf_range(10.0, 28.0)
	petal_data["rotation_speed"] = rng.randf_range(-0.95, 0.95)
	petal_data["phase"] = rng.randf_range(0.0, TAU)
