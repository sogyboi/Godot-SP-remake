@tool
extends RefCounted

const MIN_NODE2D_PICK_SIZE := Vector2(12.0, 12.0)
const MIN_RESIZE_SIZE := Vector2(1.0, 1.0)
const PRIMARY_OVERRIDE_PATH := "res://data/layout_mover_overrides.json"
const FALLBACK_OVERRIDE_PATH := "user://layout_mover_overrides.json"
const LAYOUT_KEYWORDS := [
	"position",
	"size",
	"scale",
	"custom_minimum_size",
	"offset_left",
	"offset_top",
	"offset_right",
	"offset_bottom",
	"set_control_rect",
	"_set_control_rect",
]


static func step_for_modifiers(shift_pressed: bool, ctrl_pressed: bool) -> float:
	if shift_pressed and ctrl_pressed:
		return 50.0
	if shift_pressed:
		return 10.0
	return 1.0


static func vector_for_keycode(keycode: int, step: float) -> Vector2:
	match keycode:
		KEY_LEFT:
			return Vector2(-step, 0.0)
		KEY_RIGHT:
			return Vector2(step, 0.0)
		KEY_UP:
			return Vector2(0.0, -step)
		KEY_DOWN:
			return Vector2(0.0, step)
	return Vector2.ZERO


static func is_arrow_key(keycode: int) -> bool:
	return keycode == KEY_LEFT or keycode == KEY_RIGHT or keycode == KEY_UP or keycode == KEY_DOWN


static func is_supported_node(node: Node) -> bool:
	return node is Control or node is Node2D


static func is_resizable_node(node: Node) -> bool:
	return node is Control or node is Sprite2D


static func is_scene_owned(node: Node, scene_root: Node) -> bool:
	if node == null or scene_root == null:
		return false
	if node == scene_root:
		return false
	return node.owner == scene_root


static func is_runtime_generated(node: Node) -> bool:
	if node == null:
		return false
	var node_name := str(node.name).to_lower()
	return node.has_meta(&"_grid_dup") or node_name.begins_with("runtime") or node_name.contains("runtimegenerated")


static func is_pickable(node: Node, scene_root: Node) -> bool:
	if not is_supported_node(node):
		return false
	if not is_scene_owned(node, scene_root):
		return false
	if is_runtime_generated(node):
		return false
	if node is CanvasItem and not (node as CanvasItem).is_visible_in_tree():
		return false
	return true


static func is_runtime_pickable(node: Node, scene_root: Node, excluded_root: Node = null) -> bool:
	if not is_supported_node(node):
		return false
	if node == null or scene_root == null:
		return false
	if node == excluded_root or _is_ancestor_or_self(excluded_root, node):
		return false
	if not _is_ancestor_or_self(scene_root, node):
		return false
	if node is CanvasItem and not (node as CanvasItem).is_visible_in_tree():
		return false
	return true


static func collect_pick_candidates(scene_root: Node, canvas_point: Vector2, include_parents: bool = true) -> Dictionary:
	var result := {
		"candidates": [],
		"blocked": [],
	}
	if scene_root == null:
		return result

	var direct_candidates: Array = []
	_collect_direct_candidates(scene_root, scene_root, canvas_point, direct_candidates, result["blocked"], 0)
	direct_candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("score", 0)) > int(b.get("score", 0))
	)

	var seen := {}
	for candidate in direct_candidates:
		_append_unique_candidate(result["candidates"], seen, candidate)
		if include_parents:
			_append_parent_candidates(scene_root, candidate.get("node", null) as Node, seen, result["candidates"])

	return result


static func collect_runtime_pick_candidates(scene_root: Node, canvas_point: Vector2, include_parents: bool = true, excluded_root: Node = null) -> Dictionary:
	var result := {
		"candidates": [],
		"blocked": [],
	}
	if scene_root == null:
		return result

	var direct_candidates: Array = []
	_collect_runtime_direct_candidates(scene_root, scene_root, canvas_point, excluded_root, direct_candidates, result["blocked"], 0)
	direct_candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("score", 0)) > int(b.get("score", 0))
	)

	var seen := {}
	for candidate in direct_candidates:
		_append_unique_candidate(result["candidates"], seen, candidate)
		if include_parents:
			_append_runtime_parent_candidates(scene_root, candidate.get("node", null) as Node, excluded_root, seen, result["candidates"])

	return result


static func describe_node(node: Node, scene_root: Node) -> String:
	if node == null:
		return "<none>"
	var type_name := node.get_class()
	var path_text := str(node.get_path())
	if scene_root != null and node != scene_root and scene_root.is_ancestor_of(node):
		path_text = str(scene_root.get_path_to(node))
	return "%s (%s)" % [path_text, type_name]


static func rect_for_node(node: Node) -> Rect2:
	if node is Control:
		return (node as Control).get_global_rect()
	if node is Sprite2D:
		return _sprite_global_rect(node as Sprite2D)
	if node is Node2D:
		var union_rect := _children_global_rect(node as Node2D, 0)
		if union_rect.has_area():
			return union_rect
		var point := (node as Node2D).global_position
		return Rect2(point - MIN_NODE2D_PICK_SIZE * 0.5, MIN_NODE2D_PICK_SIZE)
	return Rect2()


static func current_position(node: Node) -> Vector2:
	if node is Control:
		return (node as Control).position
	if node is Node2D:
		return (node as Node2D).position
	return Vector2.ZERO


static func current_size(node: Node) -> Vector2:
	if node is Control:
		return (node as Control).size
	if node is Sprite2D:
		return sprite_display_size(node as Sprite2D)
	return Vector2.ZERO


static func moved_position(node: Node, delta: Vector2) -> Vector2:
	return current_position(node) + delta


static func resized_control_size(control: Control, delta: Vector2) -> Vector2:
	if control == null:
		return Vector2.ZERO
	return Vector2(
		maxf(MIN_RESIZE_SIZE.x, control.size.x + delta.x),
		maxf(MIN_RESIZE_SIZE.y, control.size.y + delta.y)
	)


static func sprite_display_size(sprite: Sprite2D) -> Vector2:
	if sprite == null:
		return Vector2.ZERO
	var base_size := sprite_base_size(sprite)
	return Vector2(absf(base_size.x * sprite.scale.x), absf(base_size.y * sprite.scale.y))


static func sprite_base_size(sprite: Sprite2D) -> Vector2:
	if sprite == null:
		return Vector2.ZERO
	if sprite.region_enabled and sprite.region_rect.size.x > 0.0 and sprite.region_rect.size.y > 0.0:
		return sprite.region_rect.size
	if sprite.texture != null:
		return sprite.texture.get_size()
	return Vector2.ZERO


static func resized_sprite_scale(sprite: Sprite2D, delta: Vector2) -> Vector2:
	if sprite == null:
		return Vector2.ZERO
	var base_size := sprite_base_size(sprite)
	if base_size.x <= 0.0 or base_size.y <= 0.0:
		return sprite.scale
	var display_size := sprite_display_size(sprite)
	var target_size := Vector2(
		maxf(MIN_RESIZE_SIZE.x, display_size.x + delta.x),
		maxf(MIN_RESIZE_SIZE.y, display_size.y + delta.y)
	)
	var sign_x := -1.0 if sprite.scale.x < 0.0 else 1.0
	var sign_y := -1.0 if sprite.scale.y < 0.0 else 1.0
	return Vector2(sign_x * target_size.x / base_size.x, sign_y * target_size.y / base_size.y)


static func custom_minimum_size_should_follow(control: Control) -> bool:
	if control == null:
		return false
	if control.custom_minimum_size == Vector2.ZERO:
		return false
	return control.custom_minimum_size.is_equal_approx(control.size)


static func layout_warnings_for_node(node: Node, scene_root: Node) -> Array[String]:
	var warnings: Array[String] = []
	if node == null:
		return warnings
	if node is Control:
		var control := node as Control
		if control.get_parent() is Container:
			warnings.append("Parent is a Container; Godot may reflow this control at edit time or runtime.")
		if not is_zero_approx(control.anchor_left) or not is_zero_approx(control.anchor_top) or not is_zero_approx(control.anchor_right) or not is_zero_approx(control.anchor_bottom):
			warnings.append("Control uses anchors; saved position/size may resolve as offsets relative to its anchors.")
	if not is_scene_owned(node, scene_root):
		warnings.append("Node is not owned by this scene. It may be instanced or generated, so baking may require the source scene or runtime override.")
	if is_runtime_generated(node) or (node != scene_root and node.owner == null):
		warnings.append("Node name/metadata looks runtime-generated; scene edits may not survive refresh.")
	return warnings


static func scan_script_text(script_path: String, script_text: String, needles: Array[String], max_hits: int = 8) -> Array[Dictionary]:
	var hits: Array[Dictionary] = []
	if script_text.is_empty() or needles.is_empty():
		return hits

	var normalized_needles: Array[String] = []
	for needle in needles:
		var normalized := str(needle).strip_edges().to_lower()
		if normalized != "" and not normalized_needles.has(normalized):
			normalized_needles.append(normalized)

	var lines := script_text.split("\n")
	for index in range(lines.size()):
		var line := str(lines[index])
		var lower := line.to_lower()
		if not _line_contains_layout_keyword(lower):
			continue
		if not _line_contains_any(lower, normalized_needles):
			continue
		hits.append({
			"path": script_path,
			"line": index + 1,
			"text": line.strip_edges(),
			"suggestion": "Runtime layout code may overwrite this scene edit; consider preserving the scene-authored rect or moving this constant into scene data.",
		})
		if hits.size() >= max_hits:
			break
	return hits


static func script_scan_needles_for_node(node: Node, scene_root: Node) -> Array[String]:
	var needles: Array[String] = []
	if node == null:
		return needles
	_append_unique_string(needles, str(node.name))
	if scene_root != null and scene_root.is_ancestor_of(node):
		_append_unique_string(needles, str(scene_root.get_path_to(node)))
	var parent := node.get_parent()
	if parent != null and parent != scene_root:
		_append_unique_string(needles, str(parent.name))
	if node is BaseButton:
		var action := str((node as BaseButton).get_meta("action", ""))
		if action != "":
			_append_unique_string(needles, action)
	return needles


static func node_path_key(scene_root: Node, node: Node) -> String:
	if scene_root == null or node == null:
		return ""
	if node == scene_root:
		return "."
	if scene_root.is_ancestor_of(node):
		return str(scene_root.get_path_to(node))
	return str(node.get_path())


static func scene_path_for_root(scene_root: Node) -> String:
	if scene_root == null:
		return ""
	var scene_path := str(scene_root.scene_file_path)
	if scene_path != "":
		return scene_path
	return str(scene_root.name)


static func vector_to_json(value: Vector2) -> Array:
	return [value.x, value.y]


static func vector_from_json(value: Variant, fallback: Vector2 = Vector2.ZERO) -> Vector2:
	if value is Array:
		var array_value := value as Array
		if array_value.size() >= 2:
			return Vector2(float(array_value[0]), float(array_value[1]))
	if value is Dictionary:
		var dictionary_value := value as Dictionary
		return Vector2(float(dictionary_value.get("x", fallback.x)), float(dictionary_value.get("y", fallback.y)))
	return fallback


static func make_override_entry(node: Node, scene_root: Node) -> Dictionary:
	var entry := {
		"class": node.get_class() if node != null else "",
		"node_name": str(node.name) if node != null else "",
		"node_path": node_path_key(scene_root, node),
		"scene_path": scene_path_for_root(scene_root),
		"scene_owned": is_scene_owned(node, scene_root),
		"runtime_generated": is_runtime_generated(node) or (node != scene_root and node.owner == null),
		"position": vector_to_json(current_position(node)),
		"size": vector_to_json(current_size(node)),
	}
	if node is CanvasItem:
		entry["z_index"] = (node as CanvasItem).z_index
	if node is Control:
		var control := node as Control
		entry["custom_minimum_size"] = vector_to_json(control.custom_minimum_size)
		entry["anchors"] = [control.anchor_left, control.anchor_top, control.anchor_right, control.anchor_bottom]
		entry["mouse_filter"] = control.mouse_filter
		entry["action"] = str(control.get_meta("action", ""))
	if node is Node2D:
		entry["scale"] = vector_to_json((node as Node2D).scale)
	elif node is Control:
		entry["scale"] = vector_to_json((node as Control).scale)
	return entry


static func property_changes_for_override_entry(node: Node, entry: Dictionary) -> Array[Dictionary]:
	var changes: Array[Dictionary] = []
	if node == null:
		return changes
	if entry.has("position") and (node is Control or node is Node2D):
		changes.append({
			"property": "position",
			"value": vector_from_json(entry.get("position", []), current_position(node)),
		})
	if node is Control:
		var control := node as Control
		if entry.has("size"):
			changes.append({
				"property": "size",
				"value": vector_from_json(entry.get("size", []), control.size),
			})
		if entry.has("custom_minimum_size"):
			changes.append({
				"property": "custom_minimum_size",
				"value": vector_from_json(entry.get("custom_minimum_size", []), control.custom_minimum_size),
			})
	elif node is Node2D and entry.has("scale"):
		changes.append({
			"property": "scale",
			"value": vector_from_json(entry.get("scale", []), (node as Node2D).scale),
		})
	return changes


static func apply_override_entry(node: Node, entry: Dictionary) -> bool:
	var applied := false
	for change in property_changes_for_override_entry(node, entry):
		var property_name := StringName(str(change.get("property", "")))
		if property_name == &"":
			continue
		node.set(property_name, change.get("value"))
		applied = true
	return applied


static func _collect_direct_candidates(node: Node, scene_root: Node, canvas_point: Vector2, direct_candidates: Array, blocked: Array, depth: int) -> void:
	for child in node.get_children():
		_collect_direct_candidates(child, scene_root, canvas_point, direct_candidates, blocked, depth + 1)

	if node == scene_root or not is_supported_node(node):
		return

	var candidate_rect := rect_for_node(node)
	if not candidate_rect.has_area() or not candidate_rect.has_point(canvas_point):
		return

	if not is_pickable(node, scene_root):
		if node is CanvasItem and (node as CanvasItem).is_visible_in_tree():
			blocked.append({
				"node": node,
				"reason": "open source scene" if node.owner != scene_root else "runtime/generated",
			})
		return

	direct_candidates.append({
		"node": node,
		"rect": candidate_rect,
		"kind": "direct",
		"score": _candidate_score(node, depth),
	})


static func _collect_runtime_direct_candidates(node: Node, scene_root: Node, canvas_point: Vector2, excluded_root: Node, direct_candidates: Array, blocked: Array, depth: int) -> void:
	for child in node.get_children():
		_collect_runtime_direct_candidates(child, scene_root, canvas_point, excluded_root, direct_candidates, blocked, depth + 1)

	if node == scene_root or not is_supported_node(node):
		return
	if node == excluded_root or _is_ancestor_or_self(excluded_root, node):
		return

	var candidate_rect := rect_for_node(node)
	if not candidate_rect.has_area() or not candidate_rect.has_point(canvas_point):
		return

	if not is_runtime_pickable(node, scene_root, excluded_root):
		if node is CanvasItem and (node as CanvasItem).is_visible_in_tree():
			blocked.append({
				"node": node,
				"reason": "not runtime-pickable",
			})
		return

	direct_candidates.append({
		"node": node,
		"rect": candidate_rect,
		"kind": "direct",
		"score": _candidate_score(node, depth),
	})


static func _append_parent_candidates(scene_root: Node, node: Node, seen: Dictionary, candidates: Array) -> void:
	var current := node.get_parent()
	var depth_bonus := 0
	while current != null and current != scene_root:
		if is_pickable(current, scene_root):
			var parent_rect := rect_for_node(current)
			if parent_rect.has_area():
				_append_unique_candidate(candidates, seen, {
					"node": current,
					"rect": parent_rect,
					"kind": "parent",
					"score": _candidate_score(current, depth_bonus),
				})
		current = current.get_parent()
		depth_bonus -= 1


static func _append_runtime_parent_candidates(scene_root: Node, node: Node, excluded_root: Node, seen: Dictionary, candidates: Array) -> void:
	var current := node.get_parent()
	var depth_bonus := 0
	while current != null and current != scene_root:
		if is_runtime_pickable(current, scene_root, excluded_root):
			var parent_rect := rect_for_node(current)
			if parent_rect.has_area():
				_append_unique_candidate(candidates, seen, {
					"node": current,
					"rect": parent_rect,
					"kind": "parent",
					"score": _candidate_score(current, depth_bonus),
				})
		current = current.get_parent()
		depth_bonus -= 1


static func _append_unique_candidate(candidates: Array, seen: Dictionary, candidate: Dictionary) -> void:
	var node := candidate.get("node", null) as Node
	if node == null:
		return
	var id := node.get_instance_id()
	if seen.has(id):
		return
	seen[id] = true
	candidates.append(candidate)


static func _candidate_score(node: Node, depth: int) -> int:
	var z := 0
	if node is CanvasItem:
		z = (node as CanvasItem).z_index
	var score := depth * 1000 + z * 100 + node.get_index()
	if node is BaseButton:
		score += 3000
	elif _has_base_button_ancestor(node):
		score -= 3000
	return score


static func _sprite_global_rect(sprite: Sprite2D) -> Rect2:
	if sprite == null:
		return Rect2()
	var local_rect := sprite.get_rect()
	if not local_rect.has_area():
		return Rect2()
	var transform := sprite.get_global_transform()
	var points := [
		transform * local_rect.position,
		transform * Vector2(local_rect.end.x, local_rect.position.y),
		transform * local_rect.end,
		transform * Vector2(local_rect.position.x, local_rect.end.y),
	]
	return _rect_from_points(points)


static func _children_global_rect(node: Node2D, depth: int) -> Rect2:
	if node == null or depth > 6:
		return Rect2()
	var union_rect := Rect2()
	var has_rect := false
	for child in node.get_children():
		if child is Control:
			var child_rect := (child as Control).get_global_rect()
			if child_rect.has_area():
				union_rect = child_rect if not has_rect else union_rect.merge(child_rect)
				has_rect = true
		elif child is Sprite2D:
			var sprite_rect := _sprite_global_rect(child as Sprite2D)
			if sprite_rect.has_area():
				union_rect = sprite_rect if not has_rect else union_rect.merge(sprite_rect)
				has_rect = true
		elif child is Node2D:
			var nested_rect := _children_global_rect(child as Node2D, depth + 1)
			if nested_rect.has_area():
				union_rect = nested_rect if not has_rect else union_rect.merge(nested_rect)
				has_rect = true
	return union_rect


static func _rect_from_points(points: Array) -> Rect2:
	if points.is_empty():
		return Rect2()
	var min_point: Vector2 = points[0]
	var max_point: Vector2 = points[0]
	for point_variant in points:
		var point := point_variant as Vector2
		min_point.x = minf(min_point.x, point.x)
		min_point.y = minf(min_point.y, point.y)
		max_point.x = maxf(max_point.x, point.x)
		max_point.y = maxf(max_point.y, point.y)
	return Rect2(min_point, max_point - min_point)


static func _line_contains_layout_keyword(lower_line: String) -> bool:
	for keyword in LAYOUT_KEYWORDS:
		if lower_line.contains(str(keyword).to_lower()):
			return true
	return false


static func _line_contains_any(lower_line: String, normalized_needles: Array[String]) -> bool:
	for needle in normalized_needles:
		if lower_line.contains(needle):
			return true
	return false


static func _append_unique_string(values: Array[String], value: String) -> void:
	var normalized := value.strip_edges()
	if normalized == "":
		return
	if not values.has(normalized):
		values.append(normalized)


static func _is_ancestor_or_self(ancestor: Node, node: Node) -> bool:
	if ancestor == null or node == null:
		return false
	return ancestor == node or ancestor.is_ancestor_of(node)


static func _has_base_button_ancestor(node: Node) -> bool:
	var current := node.get_parent() if node != null else null
	while current != null:
		if current is BaseButton:
			return true
		current = current.get_parent()
	return false
