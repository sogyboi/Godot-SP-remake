extends SceneTree

const MainMenuBackdropDirectorScript := preload("res://scripts/main_menu_backdrop_director.gd")


func _initialize() -> void:
	var first := MainMenuBackdropDirectorScript.current_decision(6, 0, false, "smoke", "night")
	var second := MainMenuBackdropDirectorScript.current_decision(6, 0, false, "smoke", "night")
	if not _same_slot_decision(first, second):
		push_error("Backdrop director changed decision within the same slot.")
		quit(1)
		return

	var rain := MainMenuBackdropDirectorScript.current_decision(6, 0, false, "smoke", "night", "rain", "rain_glass", 0.8)
	if str(rain.get("background_key", "")) != "rain" or not (rain.get("ambient_effects", []) as Array).has("rain_glass"):
		push_error("Rain glass forced decision failed.")
		quit(1)
		return

	var festival := MainMenuBackdropDirectorScript.current_decision(6, 0, false, "smoke", "night", "clear", "festival", 0.8)
	if str(festival.get("background_key", "")) != "night_festival" or not (festival.get("ambient_effects", []) as Array).has("festival"):
		push_error("Festival forced decision failed.")
		quit(1)
		return
	if bool(festival.get("show_petals", true)):
		push_error("Festival decision should hide petals.")
		quit(1)
		return

	var stormglass := MainMenuBackdropDirectorScript.current_decision(6, 0, false, "smoke", "night", "clear", "stormglass", 0.8)
	if str(stormglass.get("background_key", "")) != "stormglass" or not (stormglass.get("ambient_effects", []) as Array).has("stormglass"):
		push_error("Stormglass forced decision failed.")
		quit(1)
		return
	if bool(stormglass.get("show_petals", true)):
		push_error("Stormglass decision should hide petals.")
		quit(1)
		return

	var heavenbreak := MainMenuBackdropDirectorScript.current_decision(6, 0, false, "smoke", "morning", "clear", "heavenbreak", 0.8)
	if str(heavenbreak.get("background_key", "")) != "heavenbreak" or not (heavenbreak.get("ambient_effects", []) as Array).has("heavenbreak"):
		push_error("Heavenbreak forced decision failed.")
		quit(1)
		return
	if bool(heavenbreak.get("show_petals", true)):
		push_error("Heavenbreak decision should hide petals.")
		quit(1)
		return

	var eclipse := MainMenuBackdropDirectorScript.current_decision(6, 0, false, "smoke", "night", "clear", "eclipse", 0.8)
	if str(eclipse.get("background_key", "")) != "eclipse" or not (eclipse.get("ambient_effects", []) as Array).has("eclipse"):
		push_error("Eclipse forced decision failed.")
		quit(1)
		return
	if bool(eclipse.get("show_petals", true)):
		push_error("Eclipse decision should hide petals.")
		quit(1)
		return

	var lovers_date := MainMenuBackdropDirectorScript.current_decision(6, 0, false, "smoke", "evening", "clear", "lovers_date", 0.8)
	if str(lovers_date.get("background_key", "")) != "lovers_date" or not (lovers_date.get("ambient_effects", []) as Array).has("lovers_date"):
		push_error("Lovers date forced decision failed.")
		quit(1)
		return
	if bool(lovers_date.get("show_petals", true)):
		push_error("Lovers date decision should hide petals.")
		quit(1)
		return

	var hellfire := MainMenuBackdropDirectorScript.current_decision(6, 0, false, "smoke", "night", "clear", "hellfire", 0.8)
	if str(hellfire.get("background_key", "")) != "hellfire" or not (hellfire.get("ambient_effects", []) as Array).has("hellfire"):
		push_error("Hellfire forced decision failed.")
		quit(1)
		return
	if bool(hellfire.get("show_petals", true)):
		push_error("Hellfire decision should hide petals.")
		quit(1)
		return

	print("BACKDROP_DIRECTOR_SMOKE_OK")
	quit()


func _same_slot_decision(first: Dictionary, second: Dictionary) -> bool:
	if str(first.get("background_key", "")) != str(second.get("background_key", "")):
		return false
	if str(first.get("weather_kind", "")) != str(second.get("weather_kind", "")):
		return false
	if bool(first.get("show_petals", false)) != bool(second.get("show_petals", false)):
		return false
	var first_effects := first.get("ambient_effects", []) as Array
	var second_effects := second.get("ambient_effects", []) as Array
	if first_effects.size() != second_effects.size():
		return false
	for index in first_effects.size():
		if str(first_effects[index]) != str(second_effects[index]):
			return false
	return true
