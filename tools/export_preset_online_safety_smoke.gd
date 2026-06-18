extends SceneTree

var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var text := FileAccess.get_file_as_string("res://export_presets.cfg")
	_expect(text != "", "export_presets.cfg is readable")
	_expect(not _normal_preset_has_fresh_account_export(text, "Android"), "normal Android preset does not use fresh_account_export")
	_expect(not _normal_preset_has_fresh_account_export(text, "Windows Desktop"), "normal Windows preset does not use fresh_account_export")
	if _failures.is_empty():
		print("EXPORT_PRESET_ONLINE_SAFETY_SMOKE_OK")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("EXPORT_PRESET_ONLINE_SAFETY_SMOKE_FAIL")
	quit(1)


func _normal_preset_has_fresh_account_export(text: String, preset_name: String) -> bool:
	var lines := text.split("\n")
	var in_preset := false
	for line in lines:
		var stripped := line.strip_edges()
		if stripped.begins_with("[preset."):
			in_preset = false
		if stripped == 'name="%s"' % preset_name:
			in_preset = true
		if in_preset and stripped.begins_with("custom_features=") and stripped.contains("fresh_account_export"):
			return true
	return false


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("[OK] ", message)
	else:
		_failures.append(message)
