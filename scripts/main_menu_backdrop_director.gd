extends RefCounted
class_name MainMenuBackdropDirector

const OfflineWeatherServiceScript := preload("res://scripts/offline_weather_service.gd")

const BACKDROP_PATHS := {
	"morning": "res://Spritebrokenup/mainBGmorning.png",
	"day": "res://ref/assets/main_bg.jpg",
	"evening": "res://Spritebrokenup/mainBGevening.png",
	"night": "res://Spritebrokenup/Mainbgnight.png",
	"night_clear": "res://Spritebrokenup/mainBGnight_clear.png",
	"night_festival": "res://Spritebrokenup/mainBGnight_festival.png",
	"rain": "res://Spritebrokenup/mainBGrainy.png",
	"snow": "res://Spritebrokenup/mainBGsnowy.png",
	"stormglass": "res://Spritebrokenup/mainBGstormglass.png",
	"heavenbreak": "res://Spritebrokenup/mainBGheavenbreak.png",
	"eclipse": "res://Spritebrokenup/mainBGeclipse.png",
	"lovers_date": "res://Spritebrokenup/mainBGlovers_date.png",
	"hellfire": "res://Spritebrokenup/mainBGhellfire.png",
}

const EFFECT_LOVERS_DATE := "lovers_date"
const EFFECT_HELLFIRE := "hellfire"
const EFFECT_STORMGLASS := "stormglass"
const EFFECT_HEAVENBREAK := "heavenbreak"
const EFFECT_ECLIPSE := "eclipse"
const EFFECT_AURORA := "aurora"
const EFFECT_SHOOTING_STARS := "shooting_stars"
const EFFECT_MAGIC_MOTES := "magic_motes"
const EFFECT_FIREFLIES := "fireflies"
const EFFECT_FESTIVAL := "festival"
const EFFECT_REALM_TEAR := "realm_tear"
const EFFECT_RAIN_GLASS := "rain_glass"
const EFFECT_ALL := [
	EFFECT_LOVERS_DATE,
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

const DEFAULT_CADENCE_HOURS := 6
const DEFAULT_WEATHER_SEED_SALT := "main-menu-backdrop"
const LOCAL_TIME_BUCKET_MORNING_START_HOUR := 5
const LOCAL_TIME_BUCKET_DAY_START_HOUR := 11
const LOCAL_TIME_BUCKET_EVENING_START_HOUR := 17
const LOCAL_TIME_BUCKET_NIGHT_START_HOUR := 21


static func current_decision(
		cadence_hours: int = DEFAULT_CADENCE_HOURS,
		slot_offset: int = 0,
		persist_weather: bool = true,
		weather_seed_salt: String = DEFAULT_WEATHER_SEED_SALT,
		time_bucket: String = "",
		forced_weather: String = "auto",
		forced_effect_mode: String = "auto",
		intensity_override: float = -1.0) -> Dictionary:
	var normalized_time_bucket := _normalize_time_bucket(time_bucket)
	if normalized_time_bucket == "":
		normalized_time_bucket = _local_time_bucket()

	var weather_state := OfflineWeatherServiceScript.current_weather(
		cadence_hours,
		slot_offset,
		persist_weather,
		weather_seed_salt
	)
	var rolled_weather := OfflineWeatherServiceScript.normalize_weather_kind(str(weather_state.get("weather", "clear")))
	var weather_kind := rolled_weather
	if forced_weather != "auto":
		weather_kind = OfflineWeatherServiceScript.normalize_weather_kind(forced_weather)

	var rolled_intensity := float(weather_state.get("intensity", 0.0))
	var weather_intensity := _effective_weather_intensity(weather_kind, rolled_intensity, intensity_override)
	var effects := _effects_for_slot(
		weather_kind,
		normalized_time_bucket,
		weather_state,
		cadence_hours,
		forced_effect_mode
	)
	var background_key := _background_key_for(weather_kind, normalized_time_bucket, effects)
	var ambient_intensity := _ambient_intensity_for(effects, weather_intensity, intensity_override)
	var show_petals := _should_show_petals(weather_kind, normalized_time_bucket, effects)

	return {
		"background_key": background_key,
		"background_path": str(BACKDROP_PATHS.get(background_key, BACKDROP_PATHS["day"])),
		"time_bucket": normalized_time_bucket,
		"weather_kind": weather_kind,
		"rolled_weather": rolled_weather,
		"weather_intensity": weather_intensity,
		"rolled_intensity": rolled_intensity,
		"ambient_effects": effects,
		"ambient_intensity": ambient_intensity,
		"show_petals": show_petals,
		"weather_state": weather_state,
		"seconds_until_next_slot": int(weather_state.get("seconds_until_next_slot", 0)),
	}


static func background_path_for(background_key: String) -> String:
	return str(BACKDROP_PATHS.get(background_key, BACKDROP_PATHS["day"]))


static func seconds_until_next_local_time_bucket() -> int:
	var datetime := Time.get_datetime_dict_from_system()
	var hour := clampi(int(datetime.get("hour", 0)), 0, 23)
	var minute := clampi(int(datetime.get("minute", 0)), 0, 59)
	var second := clampi(int(datetime.get("second", 0)), 0, 59)
	var current_seconds := hour * 3600 + minute * 60 + second
	var boundaries := [
		LOCAL_TIME_BUCKET_MORNING_START_HOUR * 3600,
		LOCAL_TIME_BUCKET_DAY_START_HOUR * 3600,
		LOCAL_TIME_BUCKET_EVENING_START_HOUR * 3600,
		LOCAL_TIME_BUCKET_NIGHT_START_HOUR * 3600,
		24 * 3600 + LOCAL_TIME_BUCKET_MORNING_START_HOUR * 3600,
	]

	for boundary in boundaries:
		var boundary_seconds := int(boundary)
		if boundary_seconds > current_seconds:
			return maxi(boundary_seconds - current_seconds, 1)
	return 1


static func effect_label(effects: Array) -> String:
	if effects.is_empty():
		return "none"
	var labels := PackedStringArray()
	for effect in effects:
		labels.append(str(effect).capitalize())
	return ", ".join(labels)


static func _effects_for_slot(
		weather_kind: String,
		time_bucket: String,
		weather_state: Dictionary,
		cadence_hours: int,
		forced_effect_mode: String) -> Array[String]:
	var forced := forced_effect_mode.strip_edges().to_lower()
	if forced == "none":
		var no_effects: Array[String] = []
		return no_effects
	if forced == "all":
		return _all_effects()
	if forced != "auto":
		var forced_effects: Array[String] = []
		if EFFECT_ALL.has(forced):
			forced_effects.append(forced)
		return forced_effects

	var effects: Array[String] = []
	var is_precipitation := OfflineWeatherServiceScript.is_precipitation_weather(weather_kind)
	var is_night := _is_night_bucket(time_bucket)
	var is_evening_or_night := time_bucket == "evening" or is_night
	var is_morning_or_day := time_bucket == "morning" or time_bucket == "day"
	var season := str(weather_state.get("season", "season"))

	if weather_kind == "rain":
		if _slot_roll(weather_state, cadence_hours, EFFECT_RAIN_GLASS) < 0.28:
			effects.append(EFFECT_RAIN_GLASS)
		return effects
	if weather_kind == "snow":
		return effects

	if is_evening_or_night and _slot_roll(weather_state, cadence_hours, EFFECT_HELLFIRE) < 0.003:
		effects.append(EFFECT_HELLFIRE)
		return effects

	if is_evening_or_night and _slot_roll(weather_state, cadence_hours, EFFECT_LOVERS_DATE) < 0.006:
		effects.append(EFFECT_LOVERS_DATE)
		return effects

	if is_evening_or_night and _slot_roll(weather_state, cadence_hours, EFFECT_STORMGLASS) < 0.007:
		effects.append(EFFECT_STORMGLASS)
		return effects

	if is_morning_or_day and _slot_roll(weather_state, cadence_hours, EFFECT_HEAVENBREAK) < 0.006:
		effects.append(EFFECT_HEAVENBREAK)
		return effects

	if is_night and _slot_roll(weather_state, cadence_hours, EFFECT_ECLIPSE) < 0.004:
		effects.append(EFFECT_ECLIPSE)
		return effects

	if is_evening_or_night and _slot_roll(weather_state, cadence_hours, EFFECT_FESTIVAL) < 0.08:
		effects.append(EFFECT_FESTIVAL)
		return effects

	if is_night and _slot_roll(weather_state, cadence_hours, EFFECT_REALM_TEAR) < 0.05:
		effects.append(EFFECT_REALM_TEAR)
		_append_unique(effects, EFFECT_MAGIC_MOTES)
		if _slot_roll(weather_state, cadence_hours, EFFECT_SHOOTING_STARS) < 0.35:
			_append_unique(effects, EFFECT_SHOOTING_STARS)
		return effects

	if is_night:
		if _slot_roll(weather_state, cadence_hours, EFFECT_MAGIC_MOTES) < 0.85:
			_append_unique(effects, EFFECT_MAGIC_MOTES)
		if _slot_roll(weather_state, cadence_hours, EFFECT_FIREFLIES) < 0.55:
			_append_unique(effects, EFFECT_FIREFLIES)
		var aurora_chance := 0.18 if season == "winter" else 0.08
		if _slot_roll(weather_state, cadence_hours, EFFECT_AURORA) < aurora_chance:
			_append_unique(effects, EFFECT_AURORA)
		if _slot_roll(weather_state, cadence_hours, EFFECT_SHOOTING_STARS) < 0.35:
			_append_unique(effects, EFFECT_SHOOTING_STARS)
		return effects

	if time_bucket == "evening" and not is_precipitation:
		if _slot_roll(weather_state, cadence_hours, EFFECT_MAGIC_MOTES) < 0.55:
			_append_unique(effects, EFFECT_MAGIC_MOTES)
		if _slot_roll(weather_state, cadence_hours, EFFECT_FIREFLIES) < 0.45:
			_append_unique(effects, EFFECT_FIREFLIES)
	return effects


static func _background_key_for(weather_kind: String, time_bucket: String, effects: Array[String]) -> String:
	if effects.has(EFFECT_HELLFIRE):
		return "hellfire"
	if effects.has(EFFECT_LOVERS_DATE):
		return "lovers_date"
	if effects.has(EFFECT_STORMGLASS):
		return "stormglass"
	if effects.has(EFFECT_HEAVENBREAK):
		return "heavenbreak"
	if effects.has(EFFECT_ECLIPSE):
		return "eclipse"
	if weather_kind == "rain":
		return "rain"
	if weather_kind == "snow":
		return "snow"
	if effects.has(EFFECT_FESTIVAL) or time_bucket == "night_festival":
		return "night_festival"
	if _is_night_bucket(time_bucket) and _wants_clear_night_sky(effects):
		return "night_clear"
	if time_bucket == "night_clear":
		return "night_clear"
	return time_bucket if BACKDROP_PATHS.has(time_bucket) else "day"


static func _wants_clear_night_sky(effects: Array[String]) -> bool:
	return (
		effects.has(EFFECT_AURORA)
		or effects.has(EFFECT_REALM_TEAR)
		or effects.has(EFFECT_SHOOTING_STARS)
	)


static func _effective_weather_intensity(weather_kind: String, rolled_intensity: float, intensity_override: float) -> float:
	if intensity_override >= 0.0:
		return clampf(intensity_override, 0.0, 1.0)
	if weather_kind == "rain" or weather_kind == "snow":
		return clampf(rolled_intensity, 0.0, 1.0)
	return 0.0


static func _ambient_intensity_for(
		effects: Array[String],
		weather_intensity: float,
		intensity_override: float) -> float:
	if intensity_override >= 0.0:
		return clampf(intensity_override, 0.0, 1.0)
	if effects.is_empty():
		return 0.0
	if effects.has(EFFECT_RAIN_GLASS):
		return clampf(maxf(weather_intensity, 0.68), 0.0, 1.0)
	if effects.has(EFFECT_HELLFIRE):
		return 0.9
	if effects.has(EFFECT_LOVERS_DATE):
		return 0.0
	if effects.has(EFFECT_HEAVENBREAK):
		return 0.88
	if effects.has(EFFECT_STORMGLASS):
		return 0.84
	if effects.has(EFFECT_ECLIPSE):
		return 0.82
	if effects.has(EFFECT_FESTIVAL):
		return 0.86
	if effects.has(EFFECT_REALM_TEAR):
		return 0.78
	if effects.has(EFFECT_AURORA):
		return 0.72
	if effects.has(EFFECT_FIREFLIES):
		return 0.62
	if effects.has(EFFECT_MAGIC_MOTES):
		return 0.56
	return 0.6


static func _should_show_petals(weather_kind: String, time_bucket: String, effects: Array[String]) -> bool:
	if OfflineWeatherServiceScript.is_precipitation_weather(weather_kind):
		return false
	if effects.has(EFFECT_HELLFIRE) or effects.has(EFFECT_LOVERS_DATE):
		return false
	if effects.has(EFFECT_STORMGLASS) or effects.has(EFFECT_HEAVENBREAK) or effects.has(EFFECT_ECLIPSE):
		return false
	if effects.has(EFFECT_FESTIVAL) or effects.has(EFFECT_REALM_TEAR) or effects.has(EFFECT_AURORA):
		return false
	if _is_night_bucket(time_bucket):
		return false
	return effects.is_empty()


static func _slot_roll(weather_state: Dictionary, cadence_hours: int, effect_name: String) -> float:
	var slot_index := int(weather_state.get("slot_index", 0))
	var season := str(weather_state.get("season", "season"))
	var weather_kind := str(weather_state.get("weather", "clear"))
	var key := "%s:%s:%s:%d:%d" % [effect_name, weather_kind, season, cadence_hours, slot_index]
	var hash_value := _stable_hash(key)
	return float(hash_value % 10000) / 10000.0


static func _stable_hash(text: String) -> int:
	var hash_value := 2166136261
	for index in text.length():
		hash_value = int((hash_value ^ text.unicode_at(index)) * 16777619) & 0x7fffffff
	return maxi(hash_value, 1)


static func _all_effects() -> Array[String]:
	var effects: Array[String] = []
	for effect in EFFECT_ALL:
		effects.append(effect)
	return effects


static func _append_unique(items: Array[String], item: String) -> void:
	if not items.has(item):
		items.append(item)


static func _is_night_bucket(time_bucket: String) -> bool:
	return time_bucket == "night" or time_bucket == "night_clear" or time_bucket == "night_festival"


static func _normalize_time_bucket(time_bucket: String) -> String:
	var normalized := time_bucket.strip_edges().to_lower()
	if normalized == "auto":
		return ""
	return normalized if BACKDROP_PATHS.has(normalized) else ""


static func _local_time_bucket() -> String:
	var datetime := Time.get_datetime_dict_from_system()
	var hour := int(datetime.get("hour", 12))
	if hour < LOCAL_TIME_BUCKET_MORNING_START_HOUR:
		return "night"
	if hour < LOCAL_TIME_BUCKET_DAY_START_HOUR:
		return "morning"
	if hour < LOCAL_TIME_BUCKET_EVENING_START_HOUR:
		return "day"
	if hour < LOCAL_TIME_BUCKET_NIGHT_START_HOUR:
		return "evening"
	return "night"
