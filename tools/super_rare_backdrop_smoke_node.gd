extends Node

const MainMenuAmbientEffectsScript := preload("res://scripts/main_menu_ambient_effects.gd")
const MainMenuBackdropDirectorScript := preload("res://scripts/main_menu_backdrop_director.gd")
const SplashScreenScript := preload("res://scripts/splash_screen.gd")

const RESULT_PATH := "res://tools/super_rare_backdrop_smoke.result"
const EXPECTED_SIZE := Vector2i(941, 1672)
const BACKDROPS := {
	"stormglass": "res://Spritebrokenup/mainBGstormglass.png",
	"heavenbreak": "res://Spritebrokenup/mainBGheavenbreak.png",
	"eclipse": "res://Spritebrokenup/mainBGeclipse.png",
	"lovers_date": "res://Spritebrokenup/mainBGlovers_date.png",
	"hellfire": "res://Spritebrokenup/mainBGhellfire.png",
}
const EFFECT_ROOTS := {
	"hellfire": "HellfireSky",
	"stormglass": "StormglassSky",
	"heavenbreak": "HeavenbreakDawn",
	"eclipse": "EclipseOmen",
}


func _ready() -> void:
	for key in BACKDROPS:
		var path := str(BACKDROPS[key])
		var texture := load(path) as Texture2D
		if texture == null:
			_fail("Missing generated backdrop %s at %s." % [key, path])
			return
		if texture.get_width() != EXPECTED_SIZE.x or texture.get_height() != EXPECTED_SIZE.y:
			_fail("%s size was %dx%d, expected %dx%d." % [
				key,
				texture.get_width(),
				texture.get_height(),
				EXPECTED_SIZE.x,
				EXPECTED_SIZE.y,
			])
			return

		if not _verify_forced_decision(key):
			return

	var ambient := Node2D.new()
	ambient.set_script(MainMenuAmbientEffectsScript)
	add_child(ambient)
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
	for index in 45:
		ambient.call("_process", 1.0 / 60.0)

	for effect in EFFECT_ROOTS:
		var root_name := str(EFFECT_ROOTS[effect])
		var effect_root := ambient.get_node_or_null(root_name)
		if effect_root == null:
			_fail("Ambient root missing for %s." % effect)
			return
		if effect_root.get_child_count() <= 0:
			_fail("Ambient root %s has no generated children." % root_name)
			return

	_write_result("SUPER_RARE_BACKDROP_SMOKE_OK")
	print("SUPER_RARE_BACKDROP_SMOKE_OK")
	get_tree().quit(0)


func _verify_forced_decision(effect: String) -> bool:
	var bucket := "morning" if effect == "heavenbreak" else "night"
	var decision := MainMenuBackdropDirectorScript.current_decision(
		6,
		0,
		false,
		"super-rare-smoke",
		bucket,
		"clear",
		effect,
		0.85
	)
	if str(decision.get("background_key", "")) != effect:
		_fail("Forced %s decision picked background %s." % [effect, str(decision.get("background_key", ""))])
		return false
	var effects := decision.get("ambient_effects", []) as Array
	if not effects.has(effect):
		_fail("Forced %s decision did not include matching ambient effect." % effect)
		return false
	if bool(decision.get("show_petals", true)):
		_fail("Forced %s decision should hide petals." % effect)
		return false
	return true


func _fail(message: String) -> void:
	push_error(message)
	_write_result("FAIL: %s" % message)
	get_tree().quit(1)


func _write_result(message: String) -> void:
	var file := FileAccess.open(RESULT_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(message)
