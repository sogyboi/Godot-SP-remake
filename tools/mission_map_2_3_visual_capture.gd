extends SceneTree

const BattleScene := preload("res://scenes/battlescene.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")
const LandMapScene := preload("res://scenes/LandMapScene.tscn")
const MapScene := preload("res://scenes/MapScene.tscn")
const MissionMenuScene := preload("res://scenes/MissionMenuPrototype.tscn")
const QuestCampaignCatalogScript := preload("res://scripts/quest_campaign_catalog.gd")

const OUTPUT_DIR := "res://artifacts/mission_map_review/screenshots"
const MANIFEST_PATH := "res://artifacts/mission_map_review/visual_capture_manifest.json"
const VIEWPORT_SIZE := Vector2i(640, 1136)

var _captures: Array[Dictionary] = []
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_configure_window()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR))
	var state := await _create_clean_state()
	_preclear_land(state, QuestCampaignCatalogScript.LAND_ID_BRIKEAZ)
	_preclear_land(state, QuestCampaignCatalogScript.LAND_ID_LYSIS)

	await _capture_map_targets()
	await _capture_land_map_targets()
	await _capture_stage_menu_targets()
	await _capture_battle_targets(state)
	await _write_manifest()
	await _dispose_game_state(state)

	print("MISSION_MAP_2_3_VISUAL_CAPTURE_SUMMARY|captures=%d|failures=%d|manifest=%s" % [
		_captures.size(),
		_failures.size(),
		ProjectSettings.globalize_path(MANIFEST_PATH),
	])
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("MISSION_MAP_2_3_VISUAL_CAPTURE_OK")
		quit(0)
	else:
		quit(1)


func _capture_map_targets() -> void:
	var map := MapScene.instantiate()
	root.add_child(map)
	await _wait_frames(4)
	var targets := [
		{"name": "map_land_lysis", "target": "map_land", "options": {"land_id": "land2"}},
		{"name": "map_land_trials", "target": "map_land", "options": {"land_id": "land3"}},
		{"name": "map_lysis_stonelocks_panel", "target": "map_dungeon_panel", "options": {"land_id": "land2", "marker_name": "StoneLocks"}},
		{"name": "map_lysis_dragonroost_panel", "target": "map_dungeon_panel", "options": {"land_id": "land2", "marker_name": "DragonRoost"}},
		{"name": "map_trials_desertbasin_panel", "target": "map_dungeon_panel", "options": {"land_id": "land3", "marker_name": "DesertBasin"}},
		{"name": "map_trials_castleheights_panel", "target": "map_dungeon_panel", "options": {"land_id": "land3", "marker_name": "CastleHeights"}},
	]
	for target in targets:
		var ok := bool(map.call("debug_open_visual_target", str(target.get("target", "")), target.get("options", {})))
		await _wait_frames(4)
		if not ok:
			_failures.append("Map debug target failed: %s" % str(target.get("name", "")))
			continue
		await _capture("%s.png" % str(target.get("name", "")), str(target.get("name", "")))
	root.remove_child(map)
	map.free()
	await _wait_frames(2)


func _capture_land_map_targets() -> void:
	var targets := [
		{"land_id": "land2", "location_number": 1},
		{"land_id": "land2", "location_number": 5},
		{"land_id": "land2", "location_number": 9},
		{"land_id": "land2", "location_number": 13},
		{"land_id": "land3", "location_number": 1},
		{"land_id": "land3", "location_number": 4},
		{"land_id": "land3", "location_number": 5},
	]
	for target in targets:
		var land_id := str(target.get("land_id", ""))
		var location_number := int(target.get("location_number", 0))
		var scene := LandMapScene.instantiate()
		root.add_child(scene)
		await _wait_frames(2)
		var ok := bool(scene.call("configure_from_context", {
			"land_id": land_id,
			"location_number": location_number,
			"selected_marker_name": QuestCampaignCatalogScript.get_marker_for_location(land_id, location_number),
		}))
		await _wait_frames(4)
		if ok:
			await _capture("%s_loc%d_land_map.png" % [land_id, location_number], "%s_loc%d_land_map" % [land_id, location_number])
		else:
			_failures.append("LandMap configure failed for %s loc %d." % [land_id, location_number])
		root.remove_child(scene)
		scene.free()
		await _wait_frames(2)


func _capture_stage_menu_targets() -> void:
	var targets := [
		{"land_id": "land2", "location_number": 5, "dungeon_index": 4},
		{"land_id": "land2", "location_number": 12, "dungeon_index": 5},
		{"land_id": "land3", "location_number": 4, "dungeon_index": 5},
		{"land_id": "land3", "location_number": 5, "dungeon_index": 5},
	]
	for target in targets:
		var land_id := str(target.get("land_id", ""))
		var location_number := int(target.get("location_number", 0))
		var dungeon_index := int(target.get("dungeon_index", 0))
		var mission = QuestCampaignCatalogScript.build_mission(land_id, location_number, dungeon_index, true)
		if mission == null:
			_failures.append("Mission build failed for %s loc %d dungeon %d." % [land_id, location_number, dungeon_index + 1])
			continue
		var scene := MissionMenuScene.instantiate()
		root.add_child(scene)
		await _wait_frames(2)
		var subtitle := "%s / %s" % [
			str(QuestCampaignCatalogScript.get_land(land_id).get("name", "")),
			str(QuestCampaignCatalogScript.get_location(land_id, location_number).get("name", "")),
		]
		scene.call("configure_from_mission", mission, subtitle)
		await _wait_frames(5)
		await _capture("%s_loc%d_dun%d_stage_menu.png" % [land_id, location_number, dungeon_index + 1], "%s_loc%d_dun%d_stage_menu" % [land_id, location_number, dungeon_index + 1])
		root.remove_child(scene)
		scene.free()
		await _wait_frames(2)


func _capture_battle_targets(state: Node) -> void:
	var targets := [
		{"land_id": "land2", "location_number": 1, "dungeon_index": 5, "stage_number": 6, "monster_id": 222},
		{"land_id": "land2", "location_number": 5, "dungeon_index": 5, "stage_number": 6, "monster_id": 265},
		{"land_id": "land2", "location_number": 10, "dungeon_index": 5, "stage_number": 6, "monster_id": 290},
		{"land_id": "land2", "location_number": 12, "dungeon_index": 5, "stage_number": 6, "monster_id": 345},
		{"land_id": "land3", "location_number": 2, "dungeon_index": 5, "stage_number": 6, "monster_id": 192},
		{"land_id": "land3", "location_number": 4, "dungeon_index": 5, "stage_number": 6, "monster_id": 198},
		{"land_id": "land3", "location_number": 5, "dungeon_index": 5, "stage_number": 6, "monster_id": 203},
	]
	for target in targets:
		var land_id := str(target.get("land_id", ""))
		var location_number := int(target.get("location_number", 0))
		var dungeon_index := int(target.get("dungeon_index", 0))
		var stage_number := int(target.get("stage_number", 0))
		var stage_id := QuestCampaignCatalogScript.stage_id_key(land_id, location_number, dungeon_index, stage_number)
		var config := QuestCampaignCatalogScript.build_battle_config(land_id, location_number, dungeon_index, stage_number, true)
		if config.is_empty():
			_failures.append("Battle config failed for %s." % stage_id)
			continue
		var boss_stage_index := int(config.get("boss_stage_index", -1))
		if boss_stage_index >= 0:
			config["start_stage_index"] = boss_stage_index
		state.set_pending_battle_config(config)
		var battle := BattleScene.instantiate()
		if battle.has_method("configure_visual_capture_mode"):
			battle.call("configure_visual_capture_mode", true)
		root.add_child(battle)
		await _wait_frames(20)
		await _capture("%s_missing_monster_%d_battle.png" % [stage_id, int(target.get("monster_id", 0))], stage_id)
		root.remove_child(battle)
		battle.free()
		await _wait_frames(3)


func _capture(file_name: String, label: String) -> void:
	if DisplayServer.get_name().to_lower() == "headless":
		_failures.append("Cannot capture %s while using the headless display driver." % label)
		return
	await RenderingServer.frame_post_draw
	await process_frame
	var texture := root.get_texture()
	if texture == null:
		_failures.append("Viewport texture unavailable for %s." % label)
		return
	var image := texture.get_image()
	if image == null:
		_failures.append("Viewport image unavailable for %s." % label)
		return
	var absolute := ProjectSettings.globalize_path("%s/%s" % [OUTPUT_DIR, file_name])
	var err := image.save_png(absolute)
	if err != OK:
		_failures.append("Unable to save %s (err=%d)." % [absolute, err])
		return
	_captures.append({"label": label, "path": absolute, "size": {"x": image.get_width(), "y": image.get_height()}})


func _write_manifest() -> void:
	var absolute := ProjectSettings.globalize_path(MANIFEST_PATH)
	var file := FileAccess.open(absolute, FileAccess.WRITE)
	if file == null:
		_failures.append("Unable to write visual capture manifest.")
		return
	file.store_string(JSON.stringify({
		"captures": _captures,
		"failures": _failures,
		"viewport": {"x": VIEWPORT_SIZE.x, "y": VIEWPORT_SIZE.y},
	}, "\t"))
	file.close()


func _create_clean_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.queue_free()
		await _wait_frames(2)
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta("codex_disable_persistence", true)
	root.add_child(state)
	await _wait_frames(2)
	if state.has_method("reset_session_from_seed"):
		state.reset_session_from_seed()
		await _wait_frames(2)
	state.set_meta("codex_disable_persistence", true)
	state.player_profile["debug_tools_enabled"] = true
	return state


func _dispose_game_state(state: Node) -> void:
	if state != null and is_instance_valid(state):
		state.queue_free()
		await _wait_frames(2)


func _preclear_land(state: Node, land_id: String) -> void:
	var locations := QuestCampaignCatalogScript.get_locations_for_land(land_id)
	for location_variant in locations:
		if location_variant is not Dictionary:
			continue
		var location := location_variant as Dictionary
		var dungeons: Array = location.get("dungeons", [])
		for dungeon_index in range(dungeons.size()):
			for stage_number in range(1, QuestCampaignCatalogScript.stages_per_dungeon() + 1):
				state.record_quest_stage_clear(land_id, int(location.get("number", 0)), dungeon_index, stage_number)


func _configure_window() -> void:
	DisplayServer.window_set_size(VIEWPORT_SIZE)
	root.size = VIEWPORT_SIZE
	root.title = "Mission Map 2/3 Visual Capture"


func _wait_frames(count: int) -> void:
	for _index in range(maxi(count, 0)):
		await process_frame
