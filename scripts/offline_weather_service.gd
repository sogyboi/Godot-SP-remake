extends RefCounted
class_name OfflineWeatherService

const WEATHER_CLEAR := "clear"
const WEATHER_CLOUDY := "cloudy"
const WEATHER_RAIN := "rain"
const WEATHER_SNOW := "snow"
const WEATHER_TYPES := [WEATHER_CLEAR, WEATHER_CLOUDY, WEATHER_RAIN, WEATHER_SNOW]

const DEFAULT_CADENCE_HOURS := 6
const MIN_CADENCE_HOURS := 1
const MAX_CADENCE_HOURS := 24
const DEFAULT_SEED_SALT := "spirit-stones-main-menu-weather"
const WEATHER_STATE_PATH := "user://offline_main_menu_weather.json"


static func current_weather(
		cadence_hours: int = DEFAULT_CADENCE_HOURS,
		slot_offset: int = 0,
		persist: bool = true,
		seed_salt: String = DEFAULT_SEED_SALT) -> Dictionary:
	var normalized_cadence := _normalized_cadence(cadence_hours)
	var slot_seconds := normalized_cadence * 3600
	var now_unix := int(Time.get_unix_time_from_system())
	var slot_index := floori(float(now_unix) / float(slot_seconds)) + slot_offset
	var cache_key := "%d:%d:%s" % [normalized_cadence, slot_index, seed_salt]

	if persist and slot_offset == 0:
		var cached := _read_cached_state()
		if str(cached.get("cache_key", "")) == cache_key:
			return cached

	var datetime := Time.get_datetime_dict_from_system()
	var month := clampi(_safe_int(datetime.get("month", 1), 1), 1, 12)
	var hour := clampi(_safe_int(datetime.get("hour", 12), 12), 0, 23)
	var state := _roll_weather(month, hour, slot_index, normalized_cadence, seed_salt)
	var slot_started_unix := slot_index * slot_seconds
	var slot_ends_unix := (slot_index + 1) * slot_seconds

	state["cache_key"] = cache_key
	state["cadence_hours"] = normalized_cadence
	state["slot_index"] = slot_index
	state["slot_offset"] = slot_offset
	state["slot_started_unix"] = slot_started_unix
	state["slot_ends_unix"] = slot_ends_unix
	state["seconds_until_next_slot"] = maxi(slot_ends_unix - now_unix, 1) if slot_offset == 0 else 0
	state["source"] = "offline_simulated"

	if persist and slot_offset == 0:
		_write_cached_state(state)

	return state


static func seconds_until_next_slot(cadence_hours: int = DEFAULT_CADENCE_HOURS) -> int:
	var normalized_cadence := _normalized_cadence(cadence_hours)
	var slot_seconds := normalized_cadence * 3600
	var now_unix := int(Time.get_unix_time_from_system())
	var slot_index := floori(float(now_unix) / float(slot_seconds))
	return maxi(((slot_index + 1) * slot_seconds) - now_unix, 1)


static func is_precipitation_weather(weather_kind: String) -> bool:
	var normalized := normalize_weather_kind(weather_kind)
	return normalized == WEATHER_RAIN or normalized == WEATHER_SNOW


static func normalize_weather_kind(weather_kind: String) -> String:
	var normalized := weather_kind.strip_edges().to_lower()
	return normalized if WEATHER_TYPES.has(normalized) else WEATHER_CLEAR


static func background_key_for(weather_kind: String, time_bucket: String) -> String:
	var normalized := normalize_weather_kind(weather_kind)
	if normalized == WEATHER_RAIN:
		return WEATHER_RAIN
	if normalized == WEATHER_SNOW:
		return WEATHER_SNOW
	return time_bucket


static func season_for_month(month: int) -> String:
	if [12, 1, 2].has(month):
		return "winter"
	if [3, 4, 5].has(month):
		return "spring"
	if [6, 7, 8].has(month):
		return "summer"
	return "fall"


static func _roll_weather(month: int, hour: int, slot_index: int, cadence_hours: int, seed_salt: String) -> Dictionary:
	var season := season_for_month(month)
	var rng := RandomNumberGenerator.new()
	rng.seed = _stable_hash("%s:%s:%d:%d:%d" % [seed_salt, season, month, cadence_hours, slot_index])

	var weather_kind := _weighted_pick(_weights_for_season(season), rng)
	var intensity := _rolled_intensity(weather_kind, season, hour, rng)

	return {
		"weather": weather_kind,
		"intensity": intensity,
		"season": season,
		"month": month,
		"hour": hour,
	}


static func _weights_for_season(season: String) -> Dictionary:
	match season:
		"winter":
			return {
				WEATHER_CLEAR: 26.0,
				WEATHER_CLOUDY: 17.0,
				WEATHER_RAIN: 12.0,
				WEATHER_SNOW: 45.0,
			}
		"spring":
			return {
				WEATHER_CLEAR: 42.0,
				WEATHER_CLOUDY: 20.0,
				WEATHER_RAIN: 33.0,
				WEATHER_SNOW: 5.0,
			}
		"summer":
			return {
				WEATHER_CLEAR: 70.0,
				WEATHER_CLOUDY: 12.0,
				WEATHER_RAIN: 18.0,
				WEATHER_SNOW: 0.0,
			}
		_:
			return {
				WEATHER_CLEAR: 40.0,
				WEATHER_CLOUDY: 22.0,
				WEATHER_RAIN: 30.0,
				WEATHER_SNOW: 8.0,
			}


static func _weighted_pick(weights: Dictionary, rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for weather_kind in WEATHER_TYPES:
		total += maxf(float(weights.get(weather_kind, 0.0)), 0.0)

	if total <= 0.0:
		return WEATHER_CLEAR

	var roll := rng.randf_range(0.0, total)
	var running := 0.0
	for weather_kind in WEATHER_TYPES:
		running += maxf(float(weights.get(weather_kind, 0.0)), 0.0)
		if roll <= running:
			return weather_kind
	return WEATHER_CLEAR


static func _rolled_intensity(weather_kind: String, season: String, hour: int, rng: RandomNumberGenerator) -> float:
	var intensity := 0.0
	match weather_kind:
		WEATHER_RAIN:
			intensity = rng.randf_range(0.35, 0.95)
		WEATHER_SNOW:
			intensity = rng.randf_range(0.32, 0.9)
		WEATHER_CLOUDY:
			intensity = rng.randf_range(0.12, 0.42)
		_:
			intensity = rng.randf_range(0.0, 0.16)

	if season == "winter" and weather_kind == WEATHER_SNOW:
		intensity += 0.08
	elif season == "summer" and weather_kind == WEATHER_RAIN:
		intensity += 0.06

	if hour >= 21 or hour < 5:
		intensity *= 0.92

	return clampf(snappedf(intensity, 0.01), 0.0, 1.0)


static func _normalized_cadence(cadence_hours: int) -> int:
	return clampi(cadence_hours, MIN_CADENCE_HOURS, MAX_CADENCE_HOURS)


static func _safe_int(value: Variant, fallback: int = 0) -> int:
	match typeof(value):
		TYPE_INT:
			return value
		TYPE_FLOAT:
			return floori(value) if value >= 0.0 else ceili(value)
		TYPE_BOOL:
			return 1 if value else 0
		TYPE_STRING, TYPE_STRING_NAME:
			var text := str(value).strip_edges()
			return text.to_int() if text != "" else fallback
	return fallback


static func _stable_hash(text: String) -> int:
	var hash_value := 2166136261
	for index in text.length():
		hash_value = int((hash_value ^ text.unicode_at(index)) * 16777619) & 0x7fffffff
	return maxi(hash_value, 1)


static func _read_cached_state() -> Dictionary:
	if not FileAccess.file_exists(WEATHER_STATE_PATH):
		return {}
	var file := FileAccess.open(WEATHER_STATE_PATH, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


static func _write_cached_state(state: Dictionary) -> void:
	var file := FileAccess.open(WEATHER_STATE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(state, "\t"))
