extends Control

@onready var header = $Header
@onready var footer = $Footer/FooterHBox
@onready var sidebar = $SideBar

# HUD Labels
var gold_label: Label
var gem_label: Label
var level_label: Label

func _ready():
	_setup_hud()
	_setup_button_signals()
	
	# Initial entry animation
	modulate.a = 0
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.5).set_trans(Tween.TRANS_SINE)

func _setup_hud():
	# Create labels for HUD (demo values)
	level_label = _create_label("LV: 99", Vector2(100, 20), header)
	gold_label = _create_label("Gold: 1,234,567", Vector2(300, 20), header)
	gem_label = _create_label("Gems: 12,345", Vector2(500, 20), header)

func _create_label(text: String, pos: Vector2, parent: Node) -> Label:
	var label = Label.new()
	label.text = text
	label.position = pos
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", Color.GOLDENROD)
	parent.add_child(label)
	return label

func _setup_button_signals():
	# Connect all TextureRects in sidebar and footer
	for child in sidebar.get_children():
		if child is TextureRect:
			_make_interactive(child)
			
	for child in footer.get_children():
		if child is TextureRect:
			_make_interactive(child)

func _make_interactive(node: TextureRect):
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	node.gui_input.connect(_on_node_gui_input.bind(node))
	node.mouse_entered.connect(_on_node_mouse_entered.bind(node))
	node.mouse_exited.connect(_on_node_mouse_exited.bind(node))

func _on_node_mouse_entered(node: TextureRect):
	var tween = create_tween()
	tween.tween_property(node, "scale", Vector2(1.1, 1.1), 0.1).set_trans(Tween.TRANS_BACK)
	node.modulate = Color(1.2, 1.2, 1.2) # Sparkle effect

func _on_node_mouse_exited(node: TextureRect):
	var tween = create_tween()
	tween.tween_property(node, "scale", Vector2(1.0, 1.0), 0.1).set_trans(Tween.TRANS_BACK)
	node.modulate = Color.WHITE

func _on_node_gui_input(event: InputEvent, node: TextureRect):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		print("Clicked: ", node.name)
		# Add a click squash effect
		var tween = create_tween()
		tween.tween_property(node, "scale", Vector2(0.9, 0.9), 0.05)
		tween.tween_property(node, "scale", Vector2(1.1, 1.1), 0.05)
		
		_handle_navigation(node.name)

func _handle_navigation(node_name: String):
	match node_name:
		"BtnBattle":
			print("Navigating to Battle Scene...")
		"BtnQuest":
			print("Navigating to Quest Selection...")
		"BtnCard":
			print("Navigating to Deck Building...")
		_:
			print("Navigation for ", node_name, " not yet implemented.")
