extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const BootFlowScene := preload("res://scenes/BootFlow.tscn")
const BattleScene := preload("res://scenes/battlescene.tscn")
const MapScene := preload("res://scenes/MapScene.tscn")
const LandMapScene := preload("res://scenes/LandMapScene.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")
const QuestCampaignCatalogScript := preload("res://scripts/quest_campaign_catalog.gd")

const WARN_MS := {
	"menu.instantiate_ready": 2500,
	"menu.boot_critical_warm": 700,
	"menu.post_boot_warm": 500,
	"boot.enter_to_loading_hidden": 5000,
	"boot.post_loading_frame_drain": 250,
	"screen": 450,
	"picker": 700,
	"map": 900,
	"battle": 1800,
}

var _failures: Array[String] = []
var _warnings: Array[String] = []
var _measurements: Array[Dictionary] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var state := await _create_disabled_state()
	await _measure_boot_flow_transition()
	var menu: Node = await _measure_main_menu()
	if menu != null and is_instance_valid(menu):
		await _measure_menu_screens(menu)
		await _dispose_node(menu)
	await _measure_map_scenes()
	await _measure_battle_entry(state)
	await _dispose_node(state)
	await _drain_frames(3)

	for entry: Dictionary in _measurements:
		print("LOAD_TIME|%s|ms=%d|status=%s|note=%s" % [
			str(entry.get("name", "")),
			int(entry.get("ms", 0)),
			str(entry.get("status", "pass")),
			str(entry.get("note", "")).replace("|", "/"),
		])
	for warning in _warnings:
		print("LOAD_TIME_WARN|%s" % warning)

	if _failures.is_empty():
		print("LOAD_TIME_PERFORMANCE_PROBE_OK")
		quit(0)
		return

	for failure in _failures:
		push_error(failure)
	print("LOAD_TIME_PERFORMANCE_PROBE_FAIL")
	quit(1)


func _measure_main_menu() -> Node:
	var start := Time.get_ticks_msec()
	var menu := MainMenuScene.instantiate()
	menu.set_meta("boot_flow_controls_secondary_warmup", true)
	root.add_child(menu)
	await _drain_frames(3)
	_record("menu.instantiate_ready", Time.get_ticks_msec() - start, WARN_MS["menu.instantiate_ready"], "MainMenuIDAReconstruction ready plus 3 frames")
	var screen_nodes: Dictionary = menu.get("_screen_nodes")
	_expect(not screen_nodes.is_empty(), "Main menu screen map should be populated.")

	start = Time.get_ticks_msec()
	menu.call("warm_menu_performance_caches_for_boot")
	await menu.card_browser_cache_warm_finished
	_record("menu.boot_critical_warm", Time.get_ticks_msec() - start, WARN_MS["menu.boot_critical_warm"], "boot-critical owned-card browser cache only")
	var boot_status: Dictionary = menu.call("debug_menu_cache_status")
	_expect(bool(boot_status.get("boot_critical_warm_complete", false)), "Boot-critical menu warmup should complete before loading hides.")
	_expect(not bool(boot_status.get("post_boot_warmup_complete", false)), "Post-boot warmup should not run during boot-critical warmup.")
	start = Time.get_ticks_msec()
	menu.call("begin_post_boot_warmup", 0.0)
	await _wait_until(Callable(self, "_menu_post_boot_warm_complete").bind(menu), 720)
	var post_status: Dictionary = menu.call("debug_menu_cache_status")
	_record("menu.post_boot_warm", Time.get_ticks_msec() - start, WARN_MS["menu.post_boot_warm"], "lightweight background caches only; visible screen layouts stay lazy")
	_expect(bool(post_status.get("post_boot_warmup_complete", false)), "Post-boot lightweight warmup should complete for direct measurement.")
	return menu


func _measure_boot_flow_transition() -> void:
	var boot := BootFlowScene.instantiate()
	root.add_child(boot)
	await _drain_frames(3)
	var start := Time.get_ticks_msec()
	boot.call("begin_main_menu_transition")
	await _wait_until(Callable(self, "_boot_flow_loading_hidden").bind(boot), 1200)
	var elapsed := Time.get_ticks_msec() - start
	var loading_hidden := _boot_flow_loading_hidden(boot)
	_record("boot.enter_to_loading_hidden", elapsed, WARN_MS["boot.enter_to_loading_hidden"], "BootFlow enter accepted through loading hidden; hidden=%s" % str(loading_hidden))
	if not loading_hidden:
		_fail("BootFlow loading layer did not hide within timing probe frame budget.")
	await process_frame
	var boot_menu := boot.get("_main_menu") as Node
	if boot_menu != null and is_instance_valid(boot_menu) and boot_menu.has_method("debug_menu_cache_status"):
		var warm_status: Dictionary = boot_menu.call("debug_menu_cache_status")
		_expect(bool(warm_status.get("post_boot_warmup_started", false)), "BootFlow should schedule post-boot warmup after loading hides.")
		_expect(not bool(warm_status.get("post_boot_warmup_complete", false)), "BootFlow should not wait for post-boot warmup before hiding loading.")
	var frame_start := Time.get_ticks_msec()
	await _drain_frames(10)
	_record("boot.post_loading_frame_drain", Time.get_ticks_msec() - frame_start, WARN_MS["boot.post_loading_frame_drain"], "first 10 frames after loading hides should stay responsive")
	await _dispose_node(boot)


func _boot_flow_loading_hidden(boot: Node) -> bool:
	if boot == null or not is_instance_valid(boot):
		return false
	return boot.get("_loading_layer") == null and boot.get("_main_menu") != null


func _menu_post_boot_warm_complete(menu: Node) -> bool:
	if menu == null or not is_instance_valid(menu):
		return false
	if not menu.has_method("debug_menu_cache_status"):
		return false
	var status: Dictionary = menu.call("debug_menu_cache_status")
	return bool(status.get("post_boot_warmup_complete", false))


func _measure_menu_screens(menu: Node) -> void:
	var targets := [
		"main",
		"party",
		"equipment",
		"cards_owned",
		"cards_collection",
		"card_popup",
		"evolve",
		"summon",
		"summon_reveal",
		"shop",
		"guild",
		"guild_upgrade_popup",
		"option",
		"notice",
		"notice_detail",
		"mission_daily",
		"mission_weekly",
		"mission_achievement",
		"hellgate",
		"myinfo",
	]
	for target in targets:
		await _measure_visual_target(menu, target)

	await _measure_direct_screen(menu, "enchant")
	await _measure_picker(menu, "picker.enchant.material", Callable(menu, "_open_enchant_picker").bind("material"))
	await _measure_picker(menu, "picker.evolve.source", Callable(menu, "_open_evolve_picker").bind("source"))
	var cache_status: Dictionary = menu.call("debug_menu_cache_status")
	var perf: Dictionary = cache_status.get("perf", {}) if cache_status.get("perf", {}) is Dictionary else {}
	var samples: Array = perf.get("samples", []) if perf.get("samples", []) is Array else []
	_record("menu.perf_sample_count", samples.size(), 0, "debug menu performance samples retained")


func _measure_visual_target(menu: Node, target: String) -> void:
	var start := Time.get_ticks_msec()
	var opened := bool(menu.call("debug_open_visual_target", target, {}))
	await _wait_until(Callable(menu, "debug_visual_target_ready").bind(target), 90)
	var ready := bool(menu.call("debug_visual_target_ready", target))
	var elapsed := Time.get_ticks_msec() - start
	_record("screen.%s" % target, elapsed, WARN_MS["screen"], "debug target opened=%s ready=%s" % [str(opened), str(ready)])
	if not opened or not ready:
		_fail("Screen target %s did not become ready." % target)


func _measure_direct_screen(menu: Node, screen_id: String) -> void:
	var start := Time.get_ticks_msec()
	menu.call("_show_screen", screen_id, false)
	await _drain_frames(2)
	_record("screen.%s" % screen_id, Time.get_ticks_msec() - start, WARN_MS["screen"], "direct _show_screen")


func _measure_picker(menu: Node, label: String, action: Callable) -> void:
	var start := Time.get_ticks_msec()
	action.call()
	await _drain_frames(4)
	_record(label, Time.get_ticks_msec() - start, WARN_MS["picker"], "picker open plus 4 frames")


func _measure_map_scenes() -> void:
	var start := Time.get_ticks_msec()
	var map_scene := MapScene.instantiate()
	root.add_child(map_scene)
	await _drain_frames(3)
	_record("map.world.instantiate_ready", Time.get_ticks_msec() - start, WARN_MS["map"], "MapScene ready plus 3 frames")
	await _dispose_node(map_scene)

	start = Time.get_ticks_msec()
	var land_scene := LandMapScene.instantiate()
	root.add_child(land_scene)
	await _drain_frames(3)
	_record("map.land.instantiate_ready", Time.get_ticks_msec() - start, WARN_MS["map"], "LandMapScene ready plus 3 frames")
	await _dispose_node(land_scene)


func _measure_battle_entry(state: Node) -> void:
	var config_start := Time.get_ticks_msec()
	var config: Dictionary = QuestCampaignCatalogScript.build_battle_config("land1", 1, 5, 6, true)
	_record("battle.config.normal_forest_d6s6", Time.get_ticks_msec() - config_start, 400, "QuestCampaignCatalog build_battle_config")
	_expect(not config.is_empty(), "Normal Forest D6S6 battle config should build.")
	if state != null and state.has_method("set_pending_battle_config"):
		state.set_pending_battle_config(config)
	var start := Time.get_ticks_msec()
	var battle := BattleScene.instantiate()
	root.add_child(battle)
	await _drain_frames(4)
	var stages: Array = battle.get("battle_stages")
	_record("battle.instantiate_ready", Time.get_ticks_msec() - start, WARN_MS["battle"], "BattleScene ready plus 4 frames; waves=%d" % stages.size())
	_expect(not stages.is_empty(), "BattleScene should consume pending battle stages.")
	start = Time.get_ticks_msec()
	battle.call("_debug_prepare_visual_end_screen", true, {"granted_reward_count": 4, "pending_treasure_count": 2, "opened_treasure_count": 2})
	await _drain_frames(4)
	_record("battle.reward_end_visual", Time.get_ticks_msec() - start, WARN_MS["screen"], "victory reward/end visual target")
	await _dispose_node(battle)


func _create_disabled_state() -> Node:
	await _dispose_existing_game_state()
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta("codex_disable_persistence", true)
	root.add_child(state)
	await _drain_frames(2)
	state.set_meta("codex_disable_persistence", true)
	return state


func _dispose_existing_game_state() -> void:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		await _dispose_node(existing)


func _dispose_node(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	node.queue_free()
	await _drain_frames(3)


func _wait_until(predicate: Callable, max_frames: int) -> void:
	for _index in range(maxi(max_frames, 1)):
		if bool(predicate.call()):
			return
		await process_frame


func _drain_frames(count: int) -> void:
	for _index in range(maxi(count, 0)):
		await process_frame


func _record(name: String, elapsed_ms: int, warn_ms: int, note: String) -> void:
	var status := "pass"
	if warn_ms > 0 and elapsed_ms > warn_ms:
		status = "warn"
		_warnings.append("%s took %d ms over %d ms" % [name, elapsed_ms, warn_ms])
	_measurements.append({
		"name": name,
		"ms": elapsed_ms,
		"status": status,
		"note": note,
	})


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_fail(message)


func _fail(message: String) -> void:
	if _failures.has(message):
		return
	_failures.append(message)
