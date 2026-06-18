extends SceneTree

const MainMenuAmbientEffectsScript := preload("res://scripts/main_menu_ambient_effects.gd")
const MainMenuWeatherParticlesScript := preload("res://scripts/main_menu_weather_particles.gd")


func _initialize() -> void:
	var root_node := Node2D.new()
	root.add_child(root_node)

	var ambient := Node2D.new()
	ambient.set_script(MainMenuAmbientEffectsScript)
	root_node.add_child(ambient)
	ambient.call("configure", [
		"hellfire",
		"stormglass",
		"heavenbreak",
		"eclipse",
		"aurora",
		"shooting_stars",
		"magic_motes",
		"fireflies",
		"festival",
		"realm_tear",
		"rain_glass",
	], 0.85)

	var weather := Node2D.new()
	weather.set_script(MainMenuWeatherParticlesScript)
	root_node.add_child(weather)
	weather.call("configure", "rain", 0.85)

	for index in 90:
		ambient.call("_process", 1.0 / 60.0)
		weather.call("_process", 1.0 / 60.0)

	print("AMBIENT_EFFECTS_SMOKE_OK")
	quit()
