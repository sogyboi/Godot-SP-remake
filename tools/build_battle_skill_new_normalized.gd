extends SceneTree

const OUTPUT_PATH := "res://data/battle_skill_new_normalized.json"
const EXPECTED_ROW_COUNT := 81
const EXPECTED_FIELDS := {
	"CON": true,
	"PARA": true,
	"PARA_2": true,
	"BSK_TURN": true,
	"POS": true,
	"NAME": true,
	"SK_DSC": true,
	"SK_DSC_POPUP": true,
}


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var source_path := _source_arg()
	if source_path == "":
		_fail("Pass --source <path-to-battle_skill_new.json>.")
		return
	if not FileAccess.file_exists(source_path):
		_fail("Source file not found: %s" % source_path)
		return

	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(source_path))
	if parsed is not Dictionary:
		_fail("Source root must be a JSON dictionary.")
		return
	var rows: Variant = (parsed as Dictionary).get("BATTLE_SKILL", [])
	if rows is not Array:
		_fail("Source must contain a BATTLE_SKILL array.")
		return
	var source_rows := rows as Array
	if source_rows.size() != EXPECTED_ROW_COUNT:
		_fail("Expected %d BATTLE_SKILL rows, got %d." % [EXPECTED_ROW_COUNT, source_rows.size()])
		return

	var normalized_rows: Array[Dictionary] = []
	for index in source_rows.size():
		var key := index + 1
		var row_variant: Variant = source_rows[index]
		if row_variant is not Dictionary:
			_fail("Row %d is not a dictionary." % key)
			return
		var row := row_variant as Dictionary
		for field in row.keys():
			if not EXPECTED_FIELDS.has(str(field)):
				_fail("Row %d has unexpected field '%s'." % [key, str(field)])
				return
		for field in EXPECTED_FIELDS.keys():
			if not row.has(field):
				_fail("Row %d is missing field '%s'." % [key, field])
				return
		var name_key := str(row.get("NAME", "")).strip_edges()
		var desc_key := str(row.get("SK_DSC", "")).strip_edges()
		var popup_desc_key := str(row.get("SK_DSC_POPUP", "")).strip_edges()
		if name_key != "BA_SK_%d" % key:
			_fail("Row %d NAME mismatch: %s" % [key, name_key])
			return
		if desc_key != "BA_SK_DSC_%d" % key:
			_fail("Row %d SK_DSC mismatch: %s" % [key, desc_key])
			return
		if popup_desc_key != "BA_SK_DSC_POPUP_%d" % key:
			_fail("Row %d SK_DSC_POPUP mismatch: %s" % [key, popup_desc_key])
			return

		var condition := _non_negative_int(row.get("CON", 0), "CON", key)
		var para := _non_negative_int(row.get("PARA", 0), "PARA", key)
		var para2 := _non_negative_int(row.get("PARA_2", 0), "PARA_2", key)
		var turns := _non_negative_int(row.get("BSK_TURN", 0), "BSK_TURN", key)
		var pos := _non_negative_int(row.get("POS", 0), "POS", key)
		if pos > 100:
			_fail("Row %d POS outside 0..100: %d" % [key, pos])
			return

		normalized_rows.append({
			"key": key,
			"source_index": key,
			"condition": condition,
			"para": para,
			"para2": para2,
			"turns": turns,
			"pos": pos,
			"name_key": name_key,
			"desc_key": desc_key,
			"popup_desc_key": popup_desc_key,
		})

	if normalized_rows.size() < 81:
		_fail("Rows 64-81 are missing.")
		return
	if int(normalized_rows[79].get("para2", 0)) != 3 or int(normalized_rows[80].get("para2", 0)) != 3:
		_fail("Rows 80/81 lost PARA_2 = 3.")
		return

	var output := {
		"schema_version": 1,
		"source": {
			"table": "BATTLE_SKILL",
			"source_name": source_path.get_file(),
			"source_sha256": FileAccess.get_sha256(source_path),
			"row_count": normalized_rows.size(),
		},
		"battle_skill_new": normalized_rows,
	}
	var output_file := FileAccess.open(OUTPUT_PATH, FileAccess.WRITE)
	if output_file == null:
		_fail("Could not open output path: %s" % OUTPUT_PATH)
		return
	output_file.store_string(JSON.stringify(output, "\t"))
	print("BATTLE_SKILL_NEW_NORMALIZED_OK %d rows -> %s" % [normalized_rows.size(), OUTPUT_PATH])
	quit(0)


func _source_arg() -> String:
	var args := OS.get_cmdline_user_args()
	for index in args.size():
		if str(args[index]) == "--source" and index + 1 < args.size():
			return str(args[index + 1]).strip_edges()
	return ""


func _non_negative_int(value: Variant, field: String, key: int) -> int:
	var result := int(value)
	if result < 0:
		_fail("Row %d field %s is negative." % [key, field])
	return maxi(result, 0)


func _fail(message: String) -> void:
	push_error(message)
	print("BATTLE_SKILL_NEW_NORMALIZED_FAIL")
	quit(1)
