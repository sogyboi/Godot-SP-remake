extends RefCounted

const LayoutMoverCore := preload("res://addons/layout_mover/layout_mover_core.gd")

const VERSION := 1
const PROBE_CROSS_SIZE := 8
const MAX_OVERLAY_CANDIDATES := 9
const MIN_TOUCH_TARGET_SIZE := Vector2(44.0, 44.0)
const MAX_DRAWN_CONTROL_RECTS := 220


static func build_report(scene_root: Node, viewport: Viewport, point: Vector2, options: Dictionary = {}) -> Dictionary:
	var excluded_root := options.get("excluded_root", null) as Node
	var target_id := str(options.get("target_id", "")).strip_edges()
	var screen_id := str(options.get("screen_id", "")).strip_edges()
	var event_mode := str(options.get("event_mode", "none")).strip_edges()
	var pick_result := LayoutMoverCore.collect_runtime_pick_candidates(scene_root, point, true, excluded_root)
	var candidates := _summarize_candidates(scene_root, point, pick_result.get("candidates", []), "candidate")
	var blockers := _summarize_candidates(scene_root, point, pick_result.get("blocked", []), "blocked")
	var controls := _controls_at_point(scene_root, point, excluded_root)
	var likely_receiver := _likely_receiver_from_controls(controls)
	var hovered := _hovered_control_summary(scene_root, viewport, point)
	var top_candidate: Dictionary = candidates[0] if not candidates.is_empty() else {}
	var report := {
		"version": VERSION,
		"created_unix": int(Time.get_unix_time_from_system()),
		"target_id": target_id,
		"screen_id": screen_id,
		"event_mode": event_mode,
		"scene_root": _node_summary(scene_root, scene_root, point, "scene_root", 0),
		"viewport_size": _viewport_size_to_json(viewport),
		"point": _vector_to_json(point),
		"top_candidate": top_candidate,
		"likely_receiver": likely_receiver,
		"hovered_control": hovered,
		"candidate_count": candidates.size(),
		"control_hit_count": controls.size(),
		"blocker_count": blockers.size(),
		"candidates": candidates,
		"controls_at_point": controls,
		"blockers": blockers,
		"ancestors_of_top_candidate": _ancestor_summaries(scene_root, top_candidate),
		"notes": [],
	}
	if likely_receiver.is_empty():
		report["notes"].append("No visible Control with mouse_filter STOP or PASS was found under the probe point.")
	elif int(likely_receiver.get("mouse_filter", -1)) == Control.MOUSE_FILTER_PASS:
		report["notes"].append("Likely receiver uses MOUSE_FILTER_PASS, so input may continue to controls behind it.")
	if not hovered.is_empty() and not likely_receiver.is_empty():
		if str(hovered.get("node_path", "")) != str(likely_receiver.get("node_path", "")):
			report["notes"].append("Viewport hovered control differs from the recorder's likely receiver; inspect z-order and mouse_filter details.")
	return report


static func capture_viewport_image(viewport: Viewport) -> Image:
	if viewport == null:
		return null
	if DisplayServer.get_name().to_lower() == "headless":
		return null
	var texture := viewport.get_texture()
	if texture == null:
		return null
	var image := texture.get_image()
	if image == null or image.get_width() <= 0 or image.get_height() <= 0:
		return null
	return image


static func draw_overlay(base_image: Image, report: Dictionary) -> Image:
	if base_image == null:
		return null
	var image := base_image.duplicate()
	if image.get_format() != Image.FORMAT_RGBA8:
		image.convert(Image.FORMAT_RGBA8)

	var candidates: Array = report.get("candidates", [])
	for index in range(mini(candidates.size(), MAX_OVERLAY_CANDIDATES)):
		var candidate := candidates[index] as Dictionary
		var color := Color(0.15, 0.75, 1.0, 0.95)
		if index == 0:
			color = Color(1.0, 0.35, 0.15, 0.95)
		elif str(candidate.get("kind", "")) == "parent":
			color = Color(0.45, 1.0, 0.35, 0.95)
		_draw_rect_border(image, _rect_from_json(candidate.get("rect", {})), color, 3 if index == 0 else 2)

	var likely := report.get("likely_receiver", {}) as Dictionary
	if not likely.is_empty():
		_draw_rect_border(image, _rect_from_json(likely.get("rect", {})), Color(1.0, 0.92, 0.2, 0.95), 2)

	var point := _vector_from_json(report.get("point", {}))
	_draw_cross(image, Vector2i(roundi(point.x), roundi(point.y)), Color(1.0, 0.05, 0.05, 1.0))
	return image


static func build_control_overlay_report(scene_root: Node, viewport: Viewport, options: Dictionary = {}) -> Dictionary:
	var excluded_root := options.get("excluded_root", null) as Node
	var target_id := str(options.get("target_id", "")).strip_edges()
	var screen_id := str(options.get("screen_id", "")).strip_edges()
	var max_controls := int(options.get("max_controls", 650))
	var viewport_rect := Rect2(Vector2.ZERO, viewport.get_visible_rect().size if viewport != null else Vector2.ZERO)
	var entries: Array = []
	_collect_control_overlay_entries(scene_root, scene_root, excluded_root, viewport_rect, entries, 0)
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if bool(a.get("has_issue", false)) != bool(b.get("has_issue", false)):
			return bool(a.get("has_issue", false))
		return int(a.get("draw_priority", 0)) > int(b.get("draw_priority", 0))
	)
	if entries.size() > max_controls:
		entries = entries.slice(0, max_controls)
	var issue_entries: Array = []
	var touch_failures: Array = []
	var scroll_entries: Array = []
	var input_receivers: Array = []
	var label_clips: Array = []
	for entry in entries:
		if bool(entry.get("has_issue", false)):
			issue_entries.append(entry)
		var entry_issues: Array = entry.get("issues", [])
		if entry_issues.has("touch_too_small"):
			touch_failures.append(entry)
		if str(entry.get("role", "")) == "scroll":
			scroll_entries.append(entry)
		if bool(entry.get("receives_gui_input", false)):
			input_receivers.append(entry)
		if entry_issues.has("label_may_clip"):
			label_clips.append(entry)
	return {
		"version": VERSION,
		"created_unix": int(Time.get_unix_time_from_system()),
		"target_id": target_id,
		"screen_id": screen_id,
		"scene_root": _node_summary(scene_root, scene_root, Vector2.INF, "scene_root", 0),
		"viewport_size": _viewport_size_to_json(viewport),
		"control_count": entries.size(),
		"issue_count": issue_entries.size(),
		"touch_failure_count": touch_failures.size(),
		"scroll_region_count": scroll_entries.size(),
		"input_receiver_count": input_receivers.size(),
		"label_clip_count": label_clips.size(),
		"controls": entries,
		"issues": issue_entries,
		"legend": {
			"red": "issue or failed touch/label/scroll check",
			"yellow": "button/input action",
			"cyan": "ScrollContainer",
			"orange": "STOP/PASS input surface",
			"gray": "label or non-interactive reference",
		},
	}


static func draw_control_overlay(base_image: Image, report: Dictionary) -> Image:
	if base_image == null:
		return null
	var image := base_image.duplicate()
	if image.get_format() != Image.FORMAT_RGBA8:
		image.convert(Image.FORMAT_RGBA8)
	var controls: Array = report.get("controls", [])
	var drawn := 0
	for entry_variant in controls:
		if drawn >= MAX_DRAWN_CONTROL_RECTS:
			break
		if not (entry_variant is Dictionary):
			continue
		var entry := entry_variant as Dictionary
		var rect := _rect_from_json(entry.get("rect", {}))
		if rect.size.x <= 0 or rect.size.y <= 0:
			continue
		var color := _overlay_color_for_entry(entry)
		var thickness := 3 if bool(entry.get("has_issue", false)) else 1
		_draw_rect_border(image, rect, color, thickness)
		drawn += 1
	return image


static func mouse_filter_name(value: int) -> String:
	match value:
		Control.MOUSE_FILTER_STOP:
			return "stop"
		Control.MOUSE_FILTER_PASS:
			return "pass"
		Control.MOUSE_FILTER_IGNORE:
			return "ignore"
	return "unknown"


static func _summarize_candidates(scene_root: Node, point: Vector2, candidates: Array, reason: String) -> Array:
	var summaries: Array = []
	for candidate in candidates:
		if not (candidate is Dictionary):
			continue
		var node := (candidate as Dictionary).get("node", null) as Node
		if node == null:
			continue
		var summary := _node_summary(node, scene_root, point, reason, int((candidate as Dictionary).get("score", 0)))
		summary["kind"] = str((candidate as Dictionary).get("kind", reason))
		if (candidate as Dictionary).has("reason"):
			summary["reason"] = str((candidate as Dictionary).get("reason", ""))
		summaries.append(summary)
	return summaries


static func _controls_at_point(scene_root: Node, point: Vector2, excluded_root: Node) -> Array:
	var controls: Array = []
	_collect_controls_at_point(scene_root, scene_root, point, excluded_root, controls, 0)
	controls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("input_score", 0)) > int(b.get("input_score", 0))
	)
	return controls


static func _collect_controls_at_point(node: Node, scene_root: Node, point: Vector2, excluded_root: Node, controls: Array, depth: int) -> void:
	if node == null:
		return
	if excluded_root != null and (node == excluded_root or excluded_root.is_ancestor_of(node)):
		return
	for child in node.get_children():
		_collect_controls_at_point(child, scene_root, point, excluded_root, controls, depth + 1)
	if node == scene_root or not (node is Control):
		return
	var control := node as Control
	if not control.is_visible_in_tree():
		return
	var rect := control.get_global_rect()
	if not rect.has_area() or not rect.has_point(point):
		return
	var summary := _node_summary(node, scene_root, point, "control_at_point", _control_input_score(control, depth))
	summary["input_score"] = _control_input_score(control, depth)
	summary["receives_gui_input"] = _receives_gui_input(control)
	summary["stops_gui_input"] = _stops_gui_input(control)
	controls.append(summary)


static func _collect_control_overlay_entries(node: Node, scene_root: Node, excluded_root: Node, viewport_rect: Rect2, entries: Array, depth: int) -> void:
	if node == null:
		return
	if excluded_root != null and (node == excluded_root or excluded_root.is_ancestor_of(node)):
		return
	if node is Control:
		var control := node as Control
		if not control.is_visible_in_tree():
			return
		var entry := _control_overlay_entry(control, scene_root, viewport_rect, depth)
		if not entry.is_empty() and _should_include_overlay_entry(entry):
			entries.append(entry)
	for child in node.get_children():
		_collect_control_overlay_entries(child, scene_root, excluded_root, viewport_rect, entries, depth + 1)


static func _control_overlay_entry(control: Control, scene_root: Node, viewport_rect: Rect2, depth: int) -> Dictionary:
	var rect := control.get_global_rect()
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return {}
	var role := _control_overlay_role(control)
	var issues: Array[String] = []
	if _touch_target_too_small(control):
		issues.append("touch_too_small")
	if control is ScrollContainer:
		var scroll := control as ScrollContainer
		if scroll.mouse_filter != Control.MOUSE_FILTER_STOP:
			issues.append("scroll_mouse_filter_not_stop")
		if not scroll.follow_focus:
			issues.append("scroll_follow_focus_false")
		if scroll.scroll_deadzone < 4:
			issues.append("scroll_deadzone_too_small")
	if _label_may_clip(control):
		issues.append("label_may_clip")
	if _viewport_clip_issue(control, viewport_rect):
		issues.append("leaves_viewport")
	var entry := _node_summary(control, scene_root, Vector2.INF, "overlay_control", _control_input_score(control, depth))
	entry["role"] = role
	entry["issues"] = issues
	entry["has_issue"] = not issues.is_empty()
	entry["draw_priority"] = _overlay_draw_priority(control, role, issues, depth)
	entry["receives_gui_input"] = _receives_gui_input(control)
	entry["touch_size_ok"] = not _touch_target_too_small(control)
	return entry


static func _should_include_overlay_entry(entry: Dictionary) -> bool:
	if bool(entry.get("has_issue", false)):
		return true
	var role := str(entry.get("role", ""))
	if role == "button" or role == "scroll":
		return true
	if bool(entry.get("receives_gui_input", false)) and role != "label":
		return true
	return false


static func _control_overlay_role(control: Control) -> String:
	if control is ScrollContainer:
		return "scroll"
	if control is BaseButton:
		return "button"
	if control is Label or control is RichTextLabel:
		return "label"
	if _receives_gui_input(control):
		return "input_surface"
	return "reference"


static func _touch_target_too_small(control: Control) -> bool:
	if not (control is BaseButton):
		return false
	var button := control as BaseButton
	if button.disabled:
		return false
	var action := str(button.get_meta("action", "")).strip_edges()
	if action == "":
		return false
	return control.size.x < MIN_TOUCH_TARGET_SIZE.x or control.size.y < MIN_TOUCH_TARGET_SIZE.y


static func _label_may_clip(control: Control) -> bool:
	if control is Label:
		var label := control as Label
		if label.text.strip_edges() == "":
			return false
		if label.autowrap_mode != TextServer.AUTOWRAP_OFF:
			return false
		var minimum := label.get_minimum_size()
		var combined := label.get_combined_minimum_size()
		var required := Vector2(maxf(minimum.x, combined.x), maxf(minimum.y, combined.y))
		var font := label.get_theme_font("font")
		if font != null:
			var font_size := label.get_theme_font_size("font_size")
			var text_size := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
			required.x = maxf(required.x, text_size.x)
			required.y = maxf(required.y, text_size.y)
		if required.x <= label.size.x + 2.0 and label.text.length() * 7.0 > label.size.x + 2.0:
			required.x = label.text.length() * 7.0
		if required.x > label.size.x + 2.0 or required.y > label.size.y + 2.0:
			return true
		return _control_exceeds_clip_ancestor(label)
	if control is RichTextLabel:
		var rich := control as RichTextLabel
		return rich.text.strip_edges() != "" and (rich.get_content_height() > rich.size.y + 2.0 or _control_exceeds_clip_ancestor(rich))
	return false


static func _viewport_clip_issue(control: Control, viewport_rect: Rect2) -> bool:
	if viewport_rect.size.x <= 0.0 or viewport_rect.size.y <= 0.0:
		return false
	if not (control is Label or control is BaseButton or control is ScrollContainer or control is Panel or control is TextureRect):
		return false
	if _has_scroll_ancestor(control):
		return false
	var rect := control.get_global_rect()
	var clipped := rect.intersection(viewport_rect)
	return clipped.size.x < rect.size.x - 14.0 or clipped.size.y < rect.size.y - 14.0


static func _has_scroll_ancestor(control: Control) -> bool:
	var parent := control.get_parent()
	while parent != null:
		if parent is ScrollContainer:
			return true
		parent = parent.get_parent()
	return false


static func _control_exceeds_clip_ancestor(control: Control) -> bool:
	var rect := control.get_global_rect()
	var parent := control.get_parent()
	while parent != null:
		if parent is Control:
			var parent_control := parent as Control
			if parent_control.clip_contents:
				var parent_rect := parent_control.get_global_rect()
				var clipped := rect.intersection(parent_rect)
				return clipped.size.x < rect.size.x - 2.0 or clipped.size.y < rect.size.y - 2.0
		parent = parent.get_parent()
	return false


static func _overlay_draw_priority(control: Control, role: String, issues: Array, depth: int) -> int:
	var score := depth
	if not issues.is_empty():
		score += 10000
	if role == "button":
		score += 1500
	elif role == "scroll":
		score += 1200
	elif role == "input_surface":
		score += 800
	if control is CanvasItem:
		score += (control as CanvasItem).z_index * 10
	return score


static func _overlay_color_for_entry(entry: Dictionary) -> Color:
	if bool(entry.get("has_issue", false)):
		return Color(1.0, 0.08, 0.06, 0.96)
	var role := str(entry.get("role", ""))
	match role:
		"button":
			return Color(1.0, 0.85, 0.15, 0.9)
		"scroll":
			return Color(0.0, 0.9, 1.0, 0.9)
		"input_surface":
			return Color(1.0, 0.45, 0.08, 0.82)
		"label":
			return Color(0.75, 0.75, 0.75, 0.65)
	return Color(0.45, 0.75, 1.0, 0.6)


static func _node_summary(node: Node, scene_root: Node, point: Vector2, hit_reason: String, score: int) -> Dictionary:
	if node == null:
		return {}
	var summary := {
		"name": str(node.name),
		"class": node.get_class(),
		"node_path": LayoutMoverCore.node_path_key(scene_root, node),
		"absolute_path": str(node.get_path()),
		"parent_path": str(node.get_parent().get_path()) if node.get_parent() != null else "",
		"script_path": _script_path(node),
		"hit_reason": hit_reason,
		"score": score,
		"scene_owned": node == scene_root or node.owner == scene_root,
		"runtime_generated": LayoutMoverCore.is_runtime_generated(node) or (node != scene_root and node.owner == null),
		"owner_path": str(node.owner.get_path()) if node.owner != null else "",
		"contains_probe_point": false,
		"groups": node.get_groups(),
	}
	if node is CanvasItem:
		var item := node as CanvasItem
		summary["visible_in_tree"] = item.is_visible_in_tree()
		summary["z_index"] = item.z_index
		summary["z_as_relative"] = item.z_as_relative
	if node is Control:
		var control := node as Control
		var rect := control.get_global_rect()
		summary["rect"] = _rect_to_json(rect)
		summary["position"] = _vector_to_json(control.position)
		summary["size"] = _vector_to_json(control.size)
		summary["global_position"] = _vector_to_json(rect.position)
		summary["custom_minimum_size"] = _vector_to_json(control.custom_minimum_size)
		summary["mouse_filter"] = control.mouse_filter
		summary["mouse_filter_name"] = mouse_filter_name(control.mouse_filter)
		summary["focus_mode"] = control.focus_mode
		summary["clip_contents"] = control.clip_contents
		summary["action"] = str(control.get_meta("action", ""))
		summary["sound_kind"] = str(control.get_meta("sound_kind", ""))
		summary["disabled"] = bool((node as BaseButton).disabled) if node is BaseButton else false
		summary["receives_gui_input"] = _receives_gui_input(control)
		summary["stops_gui_input"] = _stops_gui_input(control)
		summary["contains_probe_point"] = rect.has_point(point)
		var text_preview := _text_preview(node)
		if text_preview != "":
			summary["text_preview"] = text_preview
	elif node is Node2D:
		var node2d := node as Node2D
		var rect2d := LayoutMoverCore.rect_for_node(node)
		summary["rect"] = _rect_to_json(rect2d)
		summary["position"] = _vector_to_json(node2d.position)
		summary["global_position"] = _vector_to_json(node2d.global_position)
		summary["scale"] = _vector_to_json(node2d.scale)
		summary["contains_probe_point"] = rect2d.has_point(point)
	return summary


static func _likely_receiver_from_controls(controls: Array) -> Dictionary:
	for entry in controls:
		if not (entry is Dictionary):
			continue
		var dictionary := entry as Dictionary
		if bool(dictionary.get("receives_gui_input", false)):
			return dictionary
	return {}


static func _hovered_control_summary(scene_root: Node, viewport: Viewport, point: Vector2) -> Dictionary:
	if viewport == null or not viewport.has_method("gui_get_hovered_control"):
		return {}
	var hovered := viewport.call("gui_get_hovered_control") as Node
	if hovered == null:
		return {}
	return _node_summary(hovered, scene_root, point, "viewport_hovered_control", 0)


static func _ancestor_summaries(scene_root: Node, top_candidate: Dictionary) -> Array:
	var node_path := str(top_candidate.get("absolute_path", ""))
	if node_path == "" or scene_root == null:
		return []
	var node := scene_root.get_node_or_null(NodePath(str(top_candidate.get("node_path", ""))))
	if node == null:
		return []
	var ancestors: Array = []
	var current := node.get_parent()
	while current != null and current != scene_root:
		ancestors.append(_node_summary(current, scene_root, Vector2.INF, "ancestor", 0))
		current = current.get_parent()
	return ancestors


static func _receives_gui_input(control: Control) -> bool:
	if control == null:
		return false
	if not control.is_visible_in_tree():
		return false
	if control.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		return false
	if control is BaseButton and (control as BaseButton).disabled:
		return false
	return true


static func _stops_gui_input(control: Control) -> bool:
	return _receives_gui_input(control) and control.mouse_filter == Control.MOUSE_FILTER_STOP


static func _control_input_score(control: Control, depth: int) -> int:
	var score := depth * 1000 + control.z_index * 100 + control.get_index()
	if control.mouse_filter == Control.MOUSE_FILTER_STOP:
		score += 700
	elif control.mouse_filter == Control.MOUSE_FILTER_PASS:
		score += 250
	else:
		score -= 1000
	if control is BaseButton:
		score += 500
		if (control as BaseButton).disabled:
			score -= 2000
	return score


static func _script_path(node: Node) -> String:
	var script_resource: Variant = node.get_script()
	if script_resource is Resource:
		return (script_resource as Resource).resource_path
	return ""


static func _text_preview(node: Node) -> String:
	var value := ""
	if node is Button:
		value = (node as Button).text
	elif node is Label:
		value = (node as Label).text
	elif node is RichTextLabel:
		value = (node as RichTextLabel).text
	elif node is LineEdit:
		value = "<line-edit text redacted>"
	value = value.replace("\n", " ").replace("\r", " ").strip_edges()
	if value.length() > 80:
		value = value.substr(0, 77) + "..."
	return value


static func _viewport_size_to_json(viewport: Viewport) -> Dictionary:
	if viewport == null:
		return {"x": 0, "y": 0}
	var size := viewport.get_visible_rect().size
	return {"x": size.x, "y": size.y}


static func _vector_to_json(value: Vector2) -> Dictionary:
	return {"x": value.x, "y": value.y}


static func _vector_from_json(value: Variant) -> Vector2:
	if value is Dictionary:
		var dictionary := value as Dictionary
		return Vector2(float(dictionary.get("x", 0.0)), float(dictionary.get("y", 0.0)))
	if value is Array:
		var array := value as Array
		if array.size() >= 2:
			return Vector2(float(array[0]), float(array[1]))
	return Vector2.ZERO


static func _rect_to_json(rect: Rect2) -> Dictionary:
	return {
		"x": rect.position.x,
		"y": rect.position.y,
		"w": rect.size.x,
		"h": rect.size.y,
	}


static func _rect_from_json(value: Variant) -> Rect2i:
	if not (value is Dictionary):
		return Rect2i()
	var dictionary := value as Dictionary
	return Rect2i(
		roundi(float(dictionary.get("x", 0.0))),
		roundi(float(dictionary.get("y", 0.0))),
		roundi(float(dictionary.get("w", 0.0))),
		roundi(float(dictionary.get("h", 0.0)))
	)


static func _draw_rect_border(image: Image, rect: Rect2i, color: Color, thickness: int) -> void:
	if image == null or rect.size.x <= 0 or rect.size.y <= 0:
		return
	var clipped := rect.intersection(Rect2i(Vector2i.ZERO, Vector2i(image.get_width(), image.get_height())))
	if clipped.size.x <= 0 or clipped.size.y <= 0:
		return
	for offset in range(maxi(thickness, 1)):
		var left := clipped.position.x + offset
		var right := clipped.position.x + clipped.size.x - 1 - offset
		var top := clipped.position.y + offset
		var bottom := clipped.position.y + clipped.size.y - 1 - offset
		if left > right or top > bottom:
			continue
		for x in range(left, right + 1):
			_blend_pixel(image, x, top, color)
			_blend_pixel(image, x, bottom, color)
		for y in range(top, bottom + 1):
			_blend_pixel(image, left, y, color)
			_blend_pixel(image, right, y, color)


static func _draw_cross(image: Image, point: Vector2i, color: Color) -> void:
	for offset in range(-PROBE_CROSS_SIZE, PROBE_CROSS_SIZE + 1):
		_blend_pixel(image, point.x + offset, point.y, color)
		_blend_pixel(image, point.x, point.y + offset, color)


static func _blend_pixel(image: Image, x: int, y: int, color: Color) -> void:
	if x < 0 or y < 0 or x >= image.get_width() or y >= image.get_height():
		return
	var current := image.get_pixel(x, y)
	var target := Color(color.r, color.g, color.b, 1.0)
	var blended := current.lerp(target, clampf(color.a, 0.0, 1.0))
	blended.a = 1.0
	image.set_pixel(x, y, blended)
