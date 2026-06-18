extends Node2D

static func _safe_bool(value: Variant) -> bool:
	match typeof(value):
		TYPE_BOOL:
			return value
		TYPE_NIL:
			return false
		TYPE_INT, TYPE_FLOAT:
			return value != 0
		TYPE_STRING, TYPE_STRING_NAME:
			var lowered := str(value).strip_edges().to_lower()
			return not (lowered == "" or lowered == "0" or lowered == "false" or lowered == "no" or lowered == "off" or lowered == "null")
		_:
			return value != null

const QuestCampaignCatalogScript = preload("res://scripts/quest_campaign_catalog.gd")
const QuestStoryCatalogScript = preload("res://scripts/quest_story_catalog.gd")
const UI_BGM := preload("res://audio/ui_bgm.mp3")

const BATTLE_SCENE_PATH := "res://scenes/battlescene.tscn"
const LAND_MAP_SCENE_PATH := "res://scenes/LandMapScene.tscn"
const MAP_SCENE_PATH := "res://scenes/MapScene.tscn"

@onready var quest_runtime: Node = $QuestStageRuntime

var _quest_context: Dictionary = {}
var _returned_from_battle := false


func _ready() -> void:
	_wire_runtime()
	_start_menu_bgm()
	if not _restore_context():
		_fallback_to_map()
		return
	_configure_runtime()
	if _returned_from_battle:
		_maybe_show_completion_story_event()


func _wire_runtime() -> void:
	var exit_callable := Callable(self, "_on_exit_requested")
	if quest_runtime.has_signal("exit_requested") and not quest_runtime.is_connected("exit_requested", exit_callable):
		quest_runtime.connect("exit_requested", exit_callable)
	var battle_callable := Callable(self, "_on_battle_requested")
	if quest_runtime.has_signal("battle_requested") and not quest_runtime.is_connected("battle_requested", battle_callable):
		quest_runtime.connect("battle_requested", battle_callable)


func _restore_context() -> bool:
	var state := _game_state()
	if state == null:
		return false
	var return_context: Dictionary = state.peek_pending_quest_return_context() if state.has_method("peek_pending_quest_return_context") else {}
	var prepared_return := _prepare_runtime_context(return_context)
	if not prepared_return.is_empty():
		if state.has_method("consume_pending_quest_return_context"):
			state.consume_pending_quest_return_context()
		_quest_context = prepared_return.duplicate(true)
		_returned_from_battle = true
		return true
	if not return_context.is_empty():
		if state.has_method("consume_pending_quest_return_context"):
			state.consume_pending_quest_return_context()

	var nav_context: Dictionary = state.peek_pending_quest_nav_context() if state.has_method("peek_pending_quest_nav_context") else {}
	var prepared_nav := _prepare_runtime_context(nav_context)
	if not prepared_nav.is_empty():
		if state.has_method("consume_pending_quest_nav_context"):
			state.consume_pending_quest_nav_context()
		_quest_context = prepared_nav.duplicate(true)
		_returned_from_battle = false
		return true
	var fallback_context := _best_effort_nav_context(nav_context)
	if fallback_context.is_empty():
		fallback_context = _best_effort_nav_context(return_context)
	_preserve_nav_context_for_fallback(fallback_context)
	return false


func _prepare_runtime_context(raw_context: Dictionary) -> Dictionary:
	if raw_context.is_empty():
		return {}
	var context := raw_context.duplicate(true)
	var land_id := str(context.get("land_id", "")).strip_edges()
	if land_id.is_empty():
		return {}
	var location_number := int(context.get("location_number", 0))
	var marker_name := str(context.get("selected_marker_name", "")).strip_edges()
	if location_number <= 0 and not marker_name.is_empty():
		var marker_location := QuestCampaignCatalogScript.get_location_for_marker(land_id, marker_name)
		if not marker_location.is_empty():
			location_number = int(marker_location.get("number", 0))
	var location := QuestCampaignCatalogScript.get_location(land_id, location_number)
	if location.is_empty():
		return {}
	if marker_name.is_empty():
		marker_name = QuestCampaignCatalogScript.get_marker_for_location(land_id, location_number)
	var dungeons: Array = location.get("dungeons", [])
	if dungeons.is_empty():
		return {}
	var dungeon_index := clampi(int(context.get("dungeon_index", 0)), 0, max(dungeons.size() - 1, 0))
	var dungeon_variant: Variant = dungeons[dungeon_index]
	var dungeon := dungeon_variant as Dictionary if dungeon_variant is Dictionary else {}
	var mission := QuestCampaignCatalogScript.build_mission(land_id, location_number, dungeon_index)
	if mission == null:
		return {}
	context["land_id"] = land_id
	context["location_number"] = location_number
	context["location_name"] = str(location.get("name", context.get("location_name", "")))
	context["selected_marker_name"] = marker_name
	context["dungeon_index"] = dungeon_index
	context["dungeon_name"] = str(dungeon.get("name", context.get("dungeon_name", "")))
	return context


func _best_effort_nav_context(raw_context: Dictionary) -> Dictionary:
	if raw_context.is_empty():
		return {}
	var context := {}
	var land_id := str(raw_context.get("land_id", "")).strip_edges()
	if not land_id.is_empty():
		context["land_id"] = land_id
	var location_number := int(raw_context.get("location_number", 0))
	var marker_name := str(raw_context.get("selected_marker_name", "")).strip_edges()
	if marker_name.is_empty() and not land_id.is_empty() and location_number > 0:
		marker_name = QuestCampaignCatalogScript.get_marker_for_location(land_id, location_number)
	if location_number > 0:
		context["location_number"] = location_number
		context["location_name"] = str(raw_context.get("location_name", ""))
	if not marker_name.is_empty():
		context["selected_marker_name"] = marker_name
	return context


func _preserve_nav_context_for_fallback(raw_context: Dictionary) -> void:
	var state := _game_state()
	if state == null or not state.has_method("set_pending_quest_nav_context"):
		return
	var context := _best_effort_nav_context(raw_context)
	if context.is_empty():
		return
	state.set_pending_quest_nav_context(context)


func _configure_runtime() -> void:
	var mission := QuestCampaignCatalogScript.build_mission(
		str(_quest_context.get("land_id", "")),
		int(_quest_context.get("location_number", 0)),
		int(_quest_context.get("dungeon_index", 0))
	)
	if mission == null:
		_preserve_nav_context_for_fallback(_quest_context)
		_fallback_to_map()
		return
	var land := QuestCampaignCatalogScript.get_land(str(_quest_context.get("land_id", "")))
	var location := QuestCampaignCatalogScript.get_location(
		str(_quest_context.get("land_id", "")),
		int(_quest_context.get("location_number", 0))
	)
	var subtitle := "%s / %s" % [
		str(land.get("name", "")),
		str(location.get("name", _quest_context.get("location_name", ""))),
	]
	if quest_runtime.has_method("configure_from_mission"):
		quest_runtime.call("configure_from_mission", mission, subtitle)


func _on_exit_requested() -> void:
	var state := _game_state()
	if state != null and state.has_method("set_pending_quest_nav_context"):
		state.set_pending_quest_nav_context(_quest_context)
	if ResourceLoader.exists(LAND_MAP_SCENE_PATH):
		get_tree().change_scene_to_file(LAND_MAP_SCENE_PATH)
	else:
		_fallback_to_map()


func _on_battle_requested(stage_number: int, _stage_id: String) -> void:
	var state := _game_state()
	var battle_config := {}
	if state != null and state.has_method("prepare_quest_battle_entry"):
		var result: Dictionary = state.prepare_quest_battle_entry(_quest_context, stage_number)
		if result.is_empty() or not _safe_bool(result.get("ok", false)):
			push_warning(str(result.get("body", "Quest entry could not start.")))
			return
		battle_config = result.get("battle_config", {}) if result.get("battle_config", {}) is Dictionary else {}
	else:
		battle_config = QuestCampaignCatalogScript.build_battle_config(
			str(_quest_context.get("land_id", "")),
			int(_quest_context.get("location_number", 0)),
			int(_quest_context.get("dungeon_index", 0)),
			stage_number
		)
	if battle_config.is_empty():
		return
	if state != null and state.has_method("set_pending_battle_config"):
		state.set_pending_battle_config(battle_config)
		if state.has_method("set_pending_quest_return_context"):
			state.set_pending_quest_return_context(_quest_context)
		if state.has_method("stop_menu_bgm"):
			state.stop_menu_bgm()
	if ResourceLoader.exists(BATTLE_SCENE_PATH):
		get_tree().change_scene_to_file(BATTLE_SCENE_PATH)


func _maybe_show_completion_story_event() -> void:
	if not QuestStoryCatalogScript.story_popups_enabled():
		return
	var state := _game_state()
	if state == null:
		return
	var land_id := str(_quest_context.get("land_id", ""))
	var location_number := int(_quest_context.get("location_number", 0))
	if land_id.is_empty() or location_number <= 0:
		return
	if state.has_method("is_quest_land_completed") and _safe_bool(state.is_quest_land_completed(land_id)):
		_show_story_event_once(QuestStoryCatalogScript.build_land_clear_event(land_id))
		return
	if state.has_method("is_quest_location_completed") and _safe_bool(state.is_quest_location_completed(land_id, location_number)):
		_show_story_event_once(QuestStoryCatalogScript.build_location_clear_event(land_id, location_number))


func _show_story_event_once(event_data: Dictionary) -> void:
	if not QuestStoryCatalogScript.story_popups_enabled():
		return
	if event_data.is_empty():
		return
	var event_id := str(event_data.get("event_id", ""))
	if event_id.is_empty():
		return
	var state := _game_state()
	if state != null and state.has_method("has_seen_quest_story_event") and _safe_bool(state.has_seen_quest_story_event(event_id)):
		return
	if state != null and state.has_method("mark_quest_story_event_seen"):
		state.mark_quest_story_event_seen(event_id)
	if quest_runtime.has_method("show_story_event"):
		quest_runtime.call("show_story_event", event_data)


func _start_menu_bgm() -> void:
	var state := _game_state()
	if state != null and (state.has_method("ensure_selected_menu_bgm") or state.has_method("ensure_menu_bgm")):
		if state.has_method("get_player_profile_snapshot"):
			var profile: Dictionary = state.get_player_profile_snapshot()
			if not _safe_bool(profile.get("music_enabled", true)):
				if state.has_method("stop_menu_bgm"):
					state.stop_menu_bgm()
				return
		if state.has_method("ensure_selected_menu_bgm"):
			state.ensure_selected_menu_bgm(_music_volume_db(), "Master")
		else:
			state.ensure_menu_bgm(UI_BGM, _music_volume_db(), "Master")


func _fallback_to_map() -> void:
	if ResourceLoader.exists(LAND_MAP_SCENE_PATH):
		get_tree().call_deferred("change_scene_to_file", LAND_MAP_SCENE_PATH)
		return
	if ResourceLoader.exists(MAP_SCENE_PATH):
		get_tree().call_deferred("change_scene_to_file", MAP_SCENE_PATH)


func _game_state() -> Node:
	return get_node_or_null("/root/GameState")


func _music_volume_db() -> float:
	var state := _game_state()
	if state != null and state.has_method("get_player_profile_snapshot"):
		var profile: Dictionary = state.get_player_profile_snapshot()
		return _volume_to_db(float(profile.get("music_volume", 1.0)), -6.0)
	return -6.0


func _volume_to_db(linear_volume: float, max_db: float = 0.0) -> float:
	var volume := clampf(linear_volume, 0.0, 1.0)
	if volume <= 0.001:
		return -80.0
	return max_db + linear_to_db(volume)


