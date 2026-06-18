@tool
class_name GridDuplicator
extends Node2D
## A tool that duplicates its first child node into a grid pattern.
## Perfect for creating repeated elements like card slots, inventory grids,
## or any repeating layout in the editor.
##
## [b]How to use:[/b][br]
## 1. Add a [b]GridDuplicator[/b] node to your scene.[br]
## 2. Add your template as a child (a Sprite, or even a whole node tree with children).[br]
## 3. Set [b]columns[/b] and [b]rows[/b] (e.g. 4×2 for your enchant card grid).[br]
## 4. Adjust [b]spacing[/b] until everything lines up.[br]
## 5. When you're happy, click [b]Bake Grid[/b] to make all copies permanent![br]


# ─── Grid Size ───────────────────────────────────────────────────────────────
@export_category("Grid Size")

## Number of columns in the grid.
@export_range(1, 100) var columns: int = 1:
	set(value):
		columns = max(1, value)
		_rebuild_grid()

## Number of rows in the grid.
@export_range(1, 100) var rows: int = 1:
	set(value):
		rows = max(1, value)
		_rebuild_grid()


# ─── Spacing ─────────────────────────────────────────────────────────────────
@export_category("Spacing")

## Distance between each cell (X = horizontal, Y = vertical) in pixels.
@export var spacing: Vector2 = Vector2(100, 100):
	set(value):
		spacing = value
		_rebuild_grid()

## Offset applied to every other row. Great for staggered / brick patterns.
## Leave at (0, 0) for a normal grid.
@export var stagger_offset: Vector2 = Vector2.ZERO:
	set(value):
		stagger_offset = value
		_rebuild_grid()


# ─── Direction & Alignment ───────────────────────────────────────────────────
@export_category("Direction & Alignment")

## Reverse the horizontal fill direction (right to left instead of left to right).
@export var reverse_horizontal: bool = false:
	set(value):
		reverse_horizontal = value
		_rebuild_grid()

## Reverse the vertical fill direction (bottom to top instead of top to bottom).
@export var reverse_vertical: bool = false:
	set(value):
		reverse_vertical = value
		_rebuild_grid()

## Where the grid anchors relative to this node's position.
## "Top Left" means the first cell starts at this node's origin.
## "Center" means the grid is centered on this node's origin, etc.
@export_enum("Top Left", "Top Center", "Top Right", "Center Left", "Center", "Center Right", "Bottom Left", "Bottom Center", "Bottom Right")
var grid_alignment: int = 0:
	set(value):
		grid_alignment = value
		_rebuild_grid()

## Extra pixel offset applied to the entire grid.
@export var grid_offset: Vector2 = Vector2.ZERO:
	set(value):
		grid_offset = value
		_rebuild_grid()


# ─── Editor Controls ────────────────────────────────────────────────────────
@export_category("Editor Controls")

## Show or hide the template (first child) node.
## Useful to toggle on when you need to edit the template, then hide it again.
@export var show_template: bool = true:
	set(value):
		show_template = value
		_update_template_visibility()

## Click to regenerate the grid after editing the template's look.
@export_tool_button("Refresh Grid", "Reload")
var refresh_btn := _on_refresh

## Click to make all grid copies into permanent scene nodes.
## After baking, each copy becomes a real node you can edit individually.
## The template will be hidden. This cannot be undone!
@export_tool_button("Bake Grid (Permanent!)", "StatusSuccess")
var bake_btn := _on_bake


# ─── Internals ───────────────────────────────────────────────────────────────
const _META := &"_grid_dup"
var _is_rebuilding := false


func _ready() -> void:
	_rebuild_grid()


func _notification(what: int) -> void:
	# Auto-rebuild when the user adds or removes a child in the editor.
	if what == NOTIFICATION_CHILD_ORDER_CHANGED:
		if not _is_rebuilding and is_inside_tree():
			call_deferred(&"_rebuild_grid")


# ─── Button callbacks ───────────────────────────────────────────────────────

func _on_refresh() -> void:
	_rebuild_grid()


func _on_bake() -> void:
	_bake_grid()


# ─── Template helpers ───────────────────────────────────────────────────────

## Returns the first child that is NOT a generated grid copy (i.e., the template).
func _get_template() -> Node:
	for child in get_children():
		if not child.has_meta(_META):
			return child
	return null


## Removes all generated grid copies.
func _clear_generated() -> void:
	var to_remove: Array[Node] = []
	for child in get_children():
		if child.has_meta(_META):
			to_remove.append(child)
	for node in to_remove:
		remove_child(node)
		node.free()


# ─── Alignment math ─────────────────────────────────────────────────────────

func _get_alignment_offset() -> Vector2:
	var total := Vector2(
		(columns - 1) * abs(spacing.x),
		(rows - 1) * abs(spacing.y)
	)
	var offset := Vector2.ZERO

	# Horizontal: column index mod 3 → 0 = Left, 1 = Center, 2 = Right
	match grid_alignment % 3:
		0: offset.x = 0.0
		1: offset.x = -total.x / 2.0
		2: offset.x = -total.x

	# Vertical: row index div 3 → 0 = Top, 1 = Center, 2 = Bottom
	@warning_ignore("integer_division")
	match grid_alignment / 3:
		0: offset.y = 0.0
		1: offset.y = -total.y / 2.0
		2: offset.y = -total.y

	return offset


# ─── Core grid builder ──────────────────────────────────────────────────────

func _rebuild_grid() -> void:
	if _is_rebuilding or not is_inside_tree():
		return

	_is_rebuilding = true
	_clear_generated()

	var template := _get_template()
	if template == null:
		_is_rebuilding = false
		return

	template.visible = show_template

	var align := _get_alignment_offset()
	var h_sign := -1.0 if reverse_horizontal else 1.0
	var v_sign := -1.0 if reverse_vertical else 1.0

	for row in range(rows):
		for col in range(columns):
			var dupe := template.duplicate()
			dupe.set_meta(_META, true)
			dupe.name = "%s_%d_%d" % [template.name, col, row]
			dupe.visible = true

			# Apply stagger to odd rows
			var stagger := stagger_offset if (row % 2 == 1) else Vector2.ZERO

			var cell_pos := Vector2(
				col * spacing.x * h_sign,
				row * spacing.y * v_sign
			) + align + grid_offset + stagger

			add_child(dupe)

			if dupe is Node2D:
				(dupe as Node2D).position = cell_pos
			elif dupe is Control:
				(dupe as Control).position = cell_pos

	_is_rebuilding = false


func _update_template_visibility() -> void:
	var template := _get_template()
	if template:
		template.visible = show_template


# ─── Bake (make permanent) ──────────────────────────────────────────────────

func _bake_grid() -> void:
	if not Engine.is_editor_hint():
		push_warning("GridDuplicator: Bake only works in the editor.")
		return

	var scene_root := get_tree().edited_scene_root
	if scene_root == null:
		push_warning("GridDuplicator: No edited scene root found.")
		return

	var count := 0
	for child in get_children():
		if child.has_meta(_META):
			child.remove_meta(_META)
			child.owner = scene_root
			_set_owner_recursive(child, scene_root)
			count += 1

	# Hide the template after baking
	var template := _get_template()
	if template:
		template.visible = false

	print("GridDuplicator: Baked %d nodes into the scene. You can now edit each one individually!" % count)


func _set_owner_recursive(node: Node, new_owner: Node) -> void:
	for child in node.get_children():
		child.owner = new_owner
		_set_owner_recursive(child, new_owner)
