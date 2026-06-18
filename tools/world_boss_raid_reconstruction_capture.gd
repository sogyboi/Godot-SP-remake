extends SceneTree

const ReconstructionScene := preload("res://scenes/WorldBossRaidReconstructionScene.tscn")

const VIEWPORT_SIZE := Vector2i(640, 1136)
const OUT_DIR := "res://artifacts/screenshots/world_boss_raid_reconstruction"
const CAPTURES := {
	"worldboss": "world_boss_raid_reconstruction_worldboss.png",
	"raid": "world_boss_raid_reconstruction_raid.png",
	"bossraid": "world_boss_raid_reconstruction_bossraid.png",
}

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(VIEWPORT_SIZE)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_size = VIEWPORT_SIZE
	root.size = VIEWPORT_SIZE

	var scene := ReconstructionScene.instantiate() as Control
	root.add_child(scene)
	await _settle_frames(16)
	_assert_scene_shell(scene)
	for mode_id in ["worldboss", "raid", "bossraid"]:
		scene.call("debug_select_mode", mode_id)
		await _settle_frames(6)
		_assert_mode(scene, mode_id)
		_capture(CAPTURES[mode_id])
	if is_instance_valid(scene):
		scene.queue_free()
	await _settle_frames(2)
	if _failures.is_empty():
		print("WORLD_BOSS_RAID_RECONSTRUCTION_CAPTURE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("WORLD_BOSS_RAID_RECONSTRUCTION_CAPTURE_FAIL")
	quit(1)


func _assert_scene_shell(scene: Control) -> void:
	if scene == null:
		_fail("WorldBossRaid reconstruction scene failed to instantiate.")
		return
	if not scene.has_method("debug_mode_count") or int(scene.call("debug_mode_count")) != 3:
		_fail("WorldBossRaid reconstruction did not expose all three modes.")
	if not scene.has_method("debug_ida_summary"):
		_fail("WorldBossRaid reconstruction did not expose debug_ida_summary.")
		return
	var summary: Dictionary = scene.call("debug_ida_summary")
	var endpoints: Dictionary = summary.get("endpoints", {})
	if not endpoints.has("worldboss") or not endpoints.has("raid") or not endpoints.has("bossraid"):
		_fail("IDA summary endpoint groups are incomplete.")
	var assets: Dictionary = summary.get("assets", {})
	if not assets.has("hellboss") or not assets.has("bossraid") or not assets.has("bossclear"):
		_fail("IDA summary asset groups are incomplete.")
	if scene.has_method("debug_asset_probe"):
		var probe: Dictionary = scene.call("debug_asset_probe")
		for key in ["hell_boss_bg", "hell_monster_bg", "boss_stat_box", "hp_top0", "party_att"]:
			if not bool(probe.get(key, false)):
				_fail("Recovered asset frame missing from reconstruction: %s" % key)


func _assert_mode(scene: Control, mode_id: String) -> void:
	if str(scene.call("debug_current_mode")) != mode_id:
		_fail("Expected current mode %s, got %s" % [mode_id, str(scene.call("debug_current_mode"))])
	if scene.find_child("NativeWorldBossHero", true, false) == null:
		_fail("%s mode is missing NativeWorldBossHero." % mode_id)
	if scene.find_child("BossMetaPanel", true, false) == null:
		_fail("%s mode is missing BossMetaPanel." % mode_id)
	if scene.find_child("HellBossHpBack", true, false) == null:
		_fail("%s mode is missing HellBossHpBack." % mode_id)
	if scene.find_child("BattleFrameworkPanel", true, false) == null:
		_fail("%s mode is missing embedded BattleFrameworkPanel." % mode_id)
	for button_name in ["PrimaryBattleActionButton", "SecondaryBattleActionButton", "TurnOverBattleActionButton", "EndBattleActionButton"]:
		if scene.find_child(button_name, true, false) == null:
			_fail("%s mode is missing %s." % [mode_id, button_name])
	if mode_id == "bossraid" and scene.find_child("BossStatBox", true, false) == null:
		_fail("BossRaid mode is missing recovered boss_stat_box art.")
	if scene.has_method("debug_battle_state"):
		var state: Dictionary = scene.call("debug_battle_state")
		if str(state.get("mode", "")) != mode_id:
			_fail("%s embedded battle state mode mismatch." % mode_id)
		if int(state.get("game_mode", 0)) <= 0:
			_fail("%s embedded battle state did not expose native game mode." % mode_id)
	if scene.has_method("debug_battle_config_for_mode"):
		var config: Dictionary = scene.call("debug_battle_config_for_mode", mode_id)
		var stages: Array = config.get("stages", [])
		if stages.is_empty():
			_fail("%s battle config has no stage wave." % mode_id)
		if int(config.get("boss_stage_index", -1)) != 0:
			_fail("%s battle config should use boss_stage_index 0." % mode_id)
		if str(config.get("mode_tag", "")).strip_edges().is_empty():
			_fail("%s battle config has empty mode_tag." % mode_id)
		var meta: Dictionary = config.get("worldboss_raid_reconstruction", {})
		if not meta.has("battle_framework"):
			_fail("%s battle config lacks battle framework metadata." % mode_id)


func _capture(file_name: String) -> void:
	var output_dir := ProjectSettings.globalize_path(OUT_DIR)
	var make_dir_error := DirAccess.make_dir_recursive_absolute(output_dir)
	if make_dir_error != OK:
		_fail("Could not create screenshot directory: %s" % error_string(make_dir_error))
		return
	var viewport_texture := root.get_texture()
	if viewport_texture == null:
		_fail("Viewport texture was unavailable; run this capture without --headless.")
		return
	var viewport_image := viewport_texture.get_image()
	if viewport_image == null:
		_fail("Viewport image was unavailable; run this capture without --headless.")
		return
	var full_path := output_dir.path_join(file_name)
	var save_error := viewport_image.save_png(full_path)
	if save_error != OK:
		_fail("Could not save WorldBoss/Raid capture %s: %s" % [file_name, error_string(save_error)])
	else:
		print("CAPTURE=%s" % full_path)


func _settle_frames(count: int) -> void:
	for _i in range(count):
		await process_frame


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)
