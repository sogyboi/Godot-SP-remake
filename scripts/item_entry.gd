extends Button

@onready var icon_rect: TextureRect = $HBoxContainer/IconRect
@onready var name_label: Label = $HBoxContainer/VBoxContainer/NameLabel
@onready var stats_label: Label = $HBoxContainer/VBoxContainer/StatsLabel

var item_data: Dictionary

func _ready() -> void:
	# Add a small preview if we just run this scene alone
	if item_data.is_empty():
		var catalog = ItemsCatalog.new()
		var all_items = catalog.get_all_items()
		if not all_items.is_empty():
			setup(all_items.pick_random())

func _pressed() -> void:
	# This is what happens when we click! 
	print("Clicked: ", item_data.get("name", "Unknown Item"))
	# You can add logic here to open a pop-up window later

func setup(data: Dictionary) -> void:
	item_data = data
	
	# If we are in the editor or just running manually, data might be empty
	if item_data.is_empty():
		return
		
	name_label.text = item_data.get("name", "Unknown Item")
	
	var stats = item_data.get("stats", {})
	var atk = stats.get("atk", 0)
	var hp = stats.get("hp", 0)
	var price = stats.get("price", 0)
	
	var stats_text = ""
	if atk > 0: stats_text += "ATK: %d  " % atk
	if hp > 0: stats_text += "HP: %d  " % hp
	if price > 0: stats_text += "$: %d" % price
	stats_label.text = stats_text
	
	# Handle Sprite/Icon
	var sprite_info = item_data.get("sprite")
	if sprite_info:
		var atlas := AtlasTexture.new()
		var texture_path = "res://ref/sprites/" + sprite_info.texture_name
		
		# Check if file exists to avoid crashes
		if FileAccess.file_exists(texture_path):
			atlas.atlas = load(texture_path)
			atlas.region = Rect2(sprite_info.x, sprite_info.y, sprite_info.w, sprite_info.h)
			icon_rect.texture = atlas
		else:
			push_warning("ItemEntry: Sprite sheet not found: " + texture_path)
