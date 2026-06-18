extends SceneTree

const StateFixtureForge := preload("res://scripts/state_fixture_forge.gd")
const GameStateScript := preload("res://scripts/game_state.gd")

const DEFAULT_OUT_ROOT := "res://artifacts/state_fixtures"

var _fixture_id := "midgame"
var _out_root := DEFAULT_OUT_ROOT
var _reset := true


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if not _parse_args():
		_fail("Invalid state fixture arguments.")
		return
	var state := _get_or_create_game_state()
	await process_frame
	var result := StateFixtureForge.apply_fixture(state, _fixture_id, {"reset": _reset})
	var output_dir := _path_join(_normalize_path(_out_root), _sanitize_file_part(_fixture_id))
	if not _ensure_directory(output_dir):
		_fail("Unable to create output directory.")
		return
	var report_path := _path_join(output_dir, "fixture_report.json")
	result["artifacts"] = {"report": ProjectSettings.globalize_path(report_path)}
	if not _write_json_file(report_path, result):
		_fail("Unable to write fixture report.")
		return
	if not bool(result.get("ok", false)):
		_fail(str(result.get("error", "Fixture failed.")))
		return
	print("STATE_FIXTURE_FORGE_OK %s" % ProjectSettings.globalize_path(report_path))
	quit(0)


func _parse_args() -> bool:
	var args := OS.get_cmdline_user_args()
	var index := 0
	while index < args.size():
		var arg := str(args[index]).strip_edges()
		match arg:
			"--fixture":
				index += 1
				if index >= args.size():
					return false
				_fixture_id = str(args[index]).strip_edges().to_lower()
			"--out":
				index += 1
				if index >= args.size():
					return false
				_out_root = str(args[index]).strip_edges()
			"--no-reset":
				_reset = false
			"--list":
				print(JSON.stringify({"fixtures": StateFixtureForge.fixture_ids()}))
				quit(0)
				return true
			_:
				return false
		index += 1
	return true


func _get_or_create_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		return existing
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta("codex_disable_persistence", true)
	state.set_meta("codex_allow_online_persistence", false)
	root.add_child(state)
	return state


func _normalize_path(path: String) -> String:
	if path.begins_with("res://") or path.begins_with("user://"):
		return path
	return ProjectSettings.localize_path(path)


func _path_join(base: String, child: String) -> String:
	if base.ends_with("/") or base.ends_with("\\"):
		return "%s%s" % [base, child]
	return "%s/%s" % [base, child]


func _ensure_directory(path: String) -> bool:
	var error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	return error == OK or error == ERR_ALREADY_EXISTS


func _write_json_file(path: String, payload: Dictionary) -> bool:
	if not _ensure_directory(path.get_base_dir()):
		return false
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true


func _sanitize_file_part(value: String) -> String:
	var safe := value.strip_edges().to_lower()
	for character in [":", "\\", "/", " ", "\t", "\r", "\n"]:
		safe = safe.replace(character, "_")
	return safe if safe != "" else "fixture"


func _fail(message: String) -> void:
	push_error(message)
	print("STATE_FIXTURE_FORGE_FAIL %s" % message)
	quit(1)
