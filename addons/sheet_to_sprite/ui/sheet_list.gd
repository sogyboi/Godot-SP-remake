@tool
extends ItemList

signal sheet_file_dropped(file_path: String)

const VALID_EXTENSIONS := ["png", "jpg", "jpeg", "webp", "svg"]


func can_drop_data(_position: Vector2, data: Variant) -> bool:
	if data is Dictionary and data.get("type", "") == "files":
		for file_path in data.get("files", []):
			if _is_valid_image_path(str(file_path)):
				return true
	return false


func drop_data(_position: Vector2, data: Variant) -> void:
	if not data is Dictionary or data.get("type", "") != "files":
		return

	for file_path in data.get("files", []):
		var path := str(file_path)
		if _is_valid_image_path(path):
			sheet_file_dropped.emit(path)


func _is_valid_image_path(file_path: String) -> bool:
	return VALID_EXTENSIONS.has(file_path.get_extension().to_lower())
