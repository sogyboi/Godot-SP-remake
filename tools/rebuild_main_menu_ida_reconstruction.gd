extends SceneTree

const OUTPUT_PATH := "res://scenes/MainMenuIDAReconstruction.tscn"
const SCRIPT_PATH := "res://scripts/main_menu_ida_reconstruction.gd"
const VIEW_SIZE := Vector2(640.0, 1136.0)

const HUB_BUTTONS := [
	{
		"name": "HellButton",
		"center": Vector2(92.0, 976.0),
		"normal": "main_btn_hell.png",
		"pressed": "main_btn_hell_down.png",
		"label": "main_text_btn_hell.png",
		"overlays": [
			{"frame_set": "commonlabel", "frame_name": "main_btn_hell_boss.png", "alpha": 1.0},
			{"frame_set": "commonlabel", "frame_name": "main_btn_hell_in.png", "alpha": 0.72},
		],
	},
	{
		"name": "QuestButton",
		"center": Vector2(244.0, 976.0),
		"normal": "main_btn_quest.png",
		"pressed": "main_btn_quest_down.png",
		"label": "main_text_btn_quest.png",
		"overlays": [
			{"frame_set": "commonlabel", "frame_name": "main_btn_quest_new.png", "alpha": 1.0},
		],
	},
	{
		"name": "DevilButton",
		"center": Vector2(396.0, 976.0),
		"normal": "main_btn_guild.png",
		"pressed": "main_btn_guild_down.png",
		"label": "",
		"text_label": "GUILD",
		"overlays": [],
	},
	{
		"name": "BattleButton",
		"center": Vector2(548.0, 976.0),
		"normal": "main_btn_battle.png",
		"pressed": "main_btn_battle_down.png",
		"label": "main_text_btn_battle.png",
		"overlays": [],
	},
]

const SHORTCUTS := [
	{"name": "GiftShortcut", "center": Vector2(520.0, 292.0), "icon": "main_mail_icon_down.png", "label": "main_text_btn_mailbox.png", "badge": "12"},
	{"name": "NoticeShortcut", "center": Vector2(520.0, 368.0), "icon": "main_notice_icon.png", "label": "main_text_btn_notice.png", "badge": "3"},
	{"name": "SocialShortcut", "center": Vector2(520.0, 444.0), "icon": "main_social_icon.png", "label": "main_text_btn_social.png", "badge": ""},
	{"name": "MissionShortcut", "center": Vector2(520.0, 520.0), "icon": "main_mission_icon.png", "label": "main_text_btn_mission.png", "badge": "7"},
	{"name": "DailyShortcut", "center": Vector2(520.0, 596.0), "icon": "main_dailydungeon_icon.png", "label": "main_text_btn_dailydungeon.png", "badge": ""},
	{"name": "DevilShortcut", "center": Vector2(520.0, 672.0), "icon_set": "devil", "icon": "devil_envelope.png", "label": "", "text_label": "DEVIL CASTLE", "badge": ""},
]

const TABS := [
	{"name": "MainTab", "center": Vector2(108.0, 1076.0), "normal": "bottom_main_icon.png", "pressed": "bottom_main_icon_down.png", "label": "bottom_main.png", "action": "show:main", "tab_id": "main"},
	{"name": "CardsTab", "center": Vector2(214.0, 1076.0), "normal": "bottom_card_icon.png", "pressed": "bottom_card_icon_down.png", "label": "bottom_card.png", "action": "show:cards", "tab_id": "cards"},
	{"name": "SummonTab", "center": Vector2(320.0, 1076.0), "normal": "bottom_summon_icon.png", "pressed": "bottom_summon_icon_down.png", "label": "bottom_summon.png", "action": "show:summon", "tab_id": "summon"},
	{"name": "ShopTab", "center": Vector2(426.0, 1076.0), "normal": "bottom_shop_icon.png", "pressed": "bottom_shop_icon_down.png", "label": "bottom_shop.png", "action": "show:shop", "tab_id": "shop"},
	{"name": "MoreTab", "center": Vector2(532.0, 1076.0), "normal": "bottom_menu_icon.png", "pressed": "bottom_menu_icon_down.png", "label": "bottom_menu.png", "action": "show:more", "tab_id": "more"},
]

const MORE_BUTTONS := [
	{"name": "MoreRandomBox", "frame": "more_randombox.png", "pressed": "more_randombox_down.png", "label": "text_more_randombox.png", "offset": Vector2(-195.0, -120.0)},
	{"name": "MoreEmblem", "frame": "more_emblem.png", "pressed": "more_emblem_down.png", "label": "text_more_emblem.png", "offset": Vector2(-65.0, -120.0)},
	{"name": "MoreCollection", "frame": "more_collection.png", "pressed": "more_collection_down.png", "label": "text_more_collection.png", "offset": Vector2(65.0, -120.0), "action": "show:cards"},
	{"name": "MoreHelp", "frame": "more_help.png", "pressed": "more_help_down.png", "label": "text_more_help.png", "offset": Vector2(195.0, -120.0)},
	{"name": "MoreFuse", "frame": "more_fuse.png", "pressed": "more_fuse_down.png", "label": "text_more_fuse.png", "offset": Vector2(-195.0, 0.0), "action": "show:enchant"},
	{"name": "MoreSetItem", "frame": "more_setitem.png", "pressed": "more_setitem_down.png", "label": "text_more_set.png", "offset": Vector2(-65.0, 0.0)},
	{"name": "MoreLegendStone", "frame": "more_legendstone.png", "pressed": "more_legendstone_down.png", "label": "text_more_legendstone.png", "offset": Vector2(65.0, 0.0)},
	{"name": "MoreFaq", "frame": "more_faq.png", "pressed": "more_faq_down.png", "label": "text_more_faq.png", "offset": Vector2(195.0, 0.0)},
	{"name": "MoreHellgate", "frame": "more_hellgate.png", "pressed": "more_hellgate_down.png", "label": "text_more_hellgate.png", "offset": Vector2(-195.0, 120.0)},
	{"name": "MoreBattle", "frame": "more_battle.png", "pressed": "more_battle_down.png", "label": "text_more_battle.png", "offset": Vector2(-65.0, 120.0)},
	{"name": "MoreMyInfo", "frame": "more_myinfo.png", "pressed": "more_myinfo_down.png", "label": "text_more_myinfo.png", "offset": Vector2(65.0, 120.0), "action": "show:party"},
	{"name": "MoreOption", "frame": "more_option.png", "pressed": "more_option_down.png", "label": "text_more_option.png", "offset": Vector2(195.0, 120.0)},
]


func _init() -> void:
	var root := _make_root()
	_build_scene(root)
	var packed := PackedScene.new()
	var pack_result := packed.pack(root)
	if pack_result != OK:
		push_error("Failed to pack MainMenuIDAReconstruction scene: %s" % pack_result)
		quit(1)
		return
	var save_result := ResourceSaver.save(packed, OUTPUT_PATH)
	if save_result != OK:
		push_error("Failed to save MainMenuIDAReconstruction scene: %s" % save_result)
		root.free()
		quit(1)
		return
	root.free()
	quit(0)


func _make_root() -> Control:
	var root := Control.new()
	root.name = "MainMenuIDAReconstruction"
	root.layout_mode = 3
	root.anchors_preset = Control.PRESET_FULL_RECT
	root.anchor_right = 1.0
	root.anchor_bottom = 1.0
	root.grow_horizontal = Control.GROW_DIRECTION_BOTH
	root.grow_vertical = Control.GROW_DIRECTION_BOTH
	root.set_script(load(SCRIPT_PATH))
	return root


func _build_scene(root: Control) -> void:
	var audio := Node.new()
	audio.name = "Audio"
	_add_child(root, audio, root)
	_add_child(audio, AudioStreamPlayer.new(), root, "ClickPlayer")
	_add_child(audio, AudioStreamPlayer.new(), root, "TabPlayer")

	var canvas := _make_control("Canvas", Vector2.ZERO, VIEW_SIZE)
	_add_child(root, canvas, root)

	_add_texture_rect(canvas, root, "BackdropImage", Vector2.ZERO, VIEW_SIZE, {"raw_path": "res://ref/assets/main_bg.jpg"})
	var tint := ColorRect.new()
	tint.name = "BackdropTint"
	tint.position = Vector2.ZERO
	tint.size = VIEW_SIZE
	tint.color = Color(0.05, 0.05, 0.08, 0.28)
	_add_child(canvas, tint, root)

	_build_top_bar(canvas, root)
	_build_notice_strip(canvas, root)
	_build_hub(canvas, root)
	_build_bottom_bar(canvas, root)
	_build_content(canvas, root)
	_build_overlay_layer(canvas, root)


func _build_top_bar(canvas: Control, owner: Node) -> void:
	var top_bar := _make_control("TopBar", Vector2(0.0, 0.0), Vector2(640.0, 132.0))
	_add_child(canvas, top_bar, owner)
	_add_texture_rect(top_bar, owner, "TopBarBg", Vector2(0.0, 0.0), Vector2(640.0, 116.0), {"frame_set": "main", "frame_name": "tabmenu_top_bg.png"})

	_add_texture_rect(top_bar, owner, "TopLvIcon", Vector2(40.0, 34.0), Vector2(38.0, 18.0), {"frame_set": "main", "frame_name": "top_lv.png"})
	_add_label(top_bar, owner, "TopLevelValue", "55", Vector2(24.0, 28.0), Vector2(96.0, 28.0), 18, HORIZONTAL_ALIGNMENT_LEFT)
	_add_label(top_bar, owner, "TopLevelExp", "12/40", Vector2(96.0, 28.0), Vector2(88.0, 28.0), 14, HORIZONTAL_ALIGNMENT_LEFT)

	var quest_gauge := _make_control("QuestGauge", Vector2(24.0, 62.0), Vector2(120.0, 12.0))
	quest_gauge.clip_contents = true
	_add_child(top_bar, quest_gauge, owner)
	_add_texture_rect(quest_gauge, owner, "Fill", Vector2.ZERO, Vector2(120.0, 12.0), {"frame_set": "card", "frame_name": "gauge_card.png"})
	_add_texture_rect(top_bar, owner, "QuestIcon", Vector2(184.0, 32.0), Vector2(28.0, 28.0), {"frame_set": "main", "frame_name": "top_quest_icon.png"})
	_add_label(top_bar, owner, "QuestValue", "23/40", Vector2(214.0, 28.0), Vector2(120.0, 28.0), 16, HORIZONTAL_ALIGNMENT_LEFT)

	var gem_button := _make_texture_button(
		"GemShopButton",
		Vector2(396.0, 24.0),
		Vector2(116.0, 42.0),
		{"frame_set_normal": "main", "frame_normal": "top_gem_icon.png", "action": "show:shop"}
	)
	gem_button.set_meta("sound", "click")
	_add_child(top_bar, gem_button, owner)
	_add_label(gem_button, owner, "GemValue", "12,345", Vector2(28.0, 4.0), Vector2(88.0, 28.0), 16, HORIZONTAL_ALIGNMENT_LEFT)

	var gold_button := _make_texture_button(
		"GoldShopButton",
		Vector2(538.0, 24.0),
		Vector2(116.0, 42.0),
		{"frame_set_normal": "main", "frame_normal": "top_gold_icon.png", "action": "show:shop"}
	)
	gold_button.set_meta("sound", "click")
	_add_child(top_bar, gold_button, owner)
	_add_label(gold_button, owner, "GoldValue", "1,234,567", Vector2(28.0, 4.0), Vector2(88.0, 28.0), 16, HORIZONTAL_ALIGNMENT_LEFT)


func _build_notice_strip(canvas: Control, owner: Node) -> void:
	var strip := _make_control("NoticeStrip", Vector2(123.0, 54.0), Vector2(394.0, 58.0))
	_add_child(canvas, strip, owner)
	_add_texture_rect(strip, owner, "Bar", Vector2.ZERO, strip.size, {"frame_set": "mainpage", "frame_name": "main_notice_bar.png"})
	_add_label(strip, owner, "NoticeText", "NOTICE", Vector2(40.0, 12.0), Vector2(320.0, 24.0), 13, HORIZONTAL_ALIGNMENT_LEFT)


func _build_hub(canvas: Control, owner: Node) -> void:
	var hub := _make_control("HubLayer", Vector2.ZERO, VIEW_SIZE)
	_add_child(canvas, hub, owner)

	for spec: Dictionary in HUB_BUTTONS:
		var button := _make_texture_button(
			spec["name"],
			spec["center"] - Vector2(64.0, 64.0),
			Vector2(128.0, 128.0),
			{
				"frame_set_normal": "mainpage",
				"frame_normal": spec["normal"],
				"frame_set_pressed": "mainpage",
				"frame_pressed": spec["pressed"],
			}
		)
		_add_child(hub, button, owner)
		if String(spec.get("label", "")) != "":
			_add_texture_rect(button, owner, "LabelArt", Vector2(0.0, 0.0), Vector2(128.0, 128.0), {"frame_set": "locallabel_en", "frame_name": spec["label"]})
		if String(spec.get("text_label", "")) != "":
			var text_label := _add_label(button, owner, "Text", String(spec["text_label"]), Vector2(0.0, 86.0), Vector2(128.0, 36.0), 25, HORIZONTAL_ALIGNMENT_CENTER)
			text_label.add_theme_color_override("font_outline_color", Color(0.18, 0.08, 0.01, 0.95))
			text_label.add_theme_constant_override("outline_size", 4)
			var display_font := load("res://ref/assets/russia.ttf") as Font
			if display_font != null:
				text_label.add_theme_font_override("font", display_font)
		for overlay_spec: Dictionary in spec["overlays"]:
			var overlay := _add_texture_rect(button, owner, "Overlay_%s" % overlay_spec["frame_name"], Vector2(0.0, 0.0), Vector2(128.0, 128.0), overlay_spec)
			overlay.modulate.a = float(overlay_spec.get("alpha", 1.0))

	for spec: Dictionary in SHORTCUTS:
		var button := _make_texture_button(
			spec["name"],
			spec["center"] - Vector2(110.0, 30.0),
			Vector2(220.0, 60.0),
			{
				"frame_set_normal": "mainpage",
				"frame_normal": "main_side_btn_bg_down.png",
				"frame_set_pressed": "mainpage",
				"frame_pressed": "main_side_btn_bg_down.png",
			}
		)
		_add_child(hub, button, owner)
		_add_texture_rect(button, owner, "Icon", Vector2(8.0, 10.0), Vector2(48.0, 40.0), {"frame_set": spec.get("icon_set", "main"), "frame_name": spec["icon"]})
		if String(spec.get("label", "")) != "":
			_add_texture_rect(button, owner, "LabelArt", Vector2(62.0, 14.0), Vector2(132.0, 32.0), {"frame_set": "locallabel_en", "frame_name": spec["label"]})
		if String(spec.get("text_label", "")) != "":
			var text_label := _add_label(button, owner, "Text", String(spec["text_label"]), Vector2(60.0, 12.0), Vector2(156.0, 36.0), 21, HORIZONTAL_ALIGNMENT_CENTER)
			text_label.add_theme_color_override("font_outline_color", Color(0.18, 0.08, 0.01, 0.95))
			text_label.add_theme_constant_override("outline_size", 3)
			var display_font := load("res://ref/assets/russia.ttf") as Font
			if display_font != null:
				text_label.add_theme_font_override("font", display_font)
		if String(spec["badge"]) != "":
			var badge := Label.new()
			badge.name = "Badge"
			badge.text = String(spec["badge"])
			badge.position = Vector2(174.0, 8.0)
			badge.size = Vector2(30.0, 22.0)
			badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			badge.add_theme_font_size_override("font_size", 12)
			badge.add_theme_color_override("font_color", Color(1.0, 0.96, 0.92))
			_add_child(button, badge, owner)
			var badge_bg := ColorRect.new()
			badge_bg.name = "BadgeBg"
			badge_bg.position = Vector2(170.0, 8.0)
			badge_bg.size = Vector2(34.0, 22.0)
			badge_bg.color = Color(0.83, 0.19, 0.18, 0.95)
			_add_child(button, badge_bg, owner)
			button.move_child(badge_bg, 0)


func _build_bottom_bar(canvas: Control, owner: Node) -> void:
	var bar := _make_control("BottomBar", Vector2(0.0, 1016.0), Vector2(640.0, 120.0))
	_add_child(canvas, bar, owner)
	_add_texture_rect(bar, owner, "BottomBarBg", Vector2(0.0, 0.0), bar.size, {"frame_set": "main", "frame_name": "tabmenu_bottom_bg.png"})

	var back_button := _make_texture_button(
		"BackButton",
		Vector2(7.0, 18.0),
		Vector2(94.0, 78.0),
		{
			"frame_set_normal": "main",
			"frame_normal": "bottom_back_icon.png",
			"frame_set_pressed": "main",
			"frame_pressed": "bottom_back_icon_down.png",
			"frame_set_disabled": "main",
			"frame_disabled": "bottom_back_icon_disable.png",
			"action": "show:main",
		}
	)
	back_button.set_meta("sound", "tab")
	_add_child(bar, back_button, owner)

	for spec: Dictionary in TABS:
		var tab := _make_texture_button(
			spec["name"],
			Vector2(spec["center"].x - 53.0, 18.0),
			Vector2(106.0, 92.0),
			{
				"frame_set_normal": "main",
				"frame_normal": spec["normal"],
				"frame_set_pressed": "main",
				"frame_pressed": spec["pressed"],
				"action": spec["action"],
				"tab_id": spec["tab_id"],
			}
		)
		tab.set_meta("sound", "tab")
		_add_child(bar, tab, owner)
		var selection := _add_texture_rect(tab, owner, "Selection", Vector2(12.0, 0.0), Vector2(82.0, 78.0), {"frame_set": "main", "frame_name": "tabmenu_bottom_bg_down.png"})
		selection.visible = false
		tab.move_child(selection, 0)
		_add_texture_rect(tab, owner, "LabelArt", Vector2(0.0, 54.0), Vector2(106.0, 28.0), {"frame_set": "locallabel_en", "frame_name": spec["label"]})


func _build_content(canvas: Control, owner: Node) -> void:
	var content := _make_control("ContentLayer", Vector2.ZERO, VIEW_SIZE)
	content.visible = false
	_add_child(canvas, content, owner)

	var collection_nav := _make_control("CollectionNav", Vector2(20.0, 126.0), Vector2(600.0, 48.0))
	collection_nav.visible = false
	_add_child(content, collection_nav, owner)
	_build_collection_nav(collection_nav, owner)

	var screens := _make_control("Screens", Vector2(0.0, 182.0), Vector2(640.0, 820.0))
	_add_child(content, screens, owner)

	_build_card_menu(screens, owner)
	_build_party_menu(screens, owner)
	_build_enchant_menu(screens, owner)
	_build_summon_menu(screens, owner)
	_build_shop_menu(screens, owner)
	_build_more_menu(screens, owner)
	_build_gift_menu(screens, owner)
	_build_notice_menu(screens, owner)
	_build_guild_menu(screens, owner)
	_build_daily_menu(screens, owner)
	_build_hellgate_menu(screens, owner)
	_build_devil_menu(screens, owner)
	_build_battle_mode_menu(screens, owner)
	_build_random_box_menu(screens, owner)
	_build_emblem_menu(screens, owner)
	_build_equipment_menu(screens, owner)
	_build_legend_stone_menu(screens, owner)
	_build_help_menu(screens, owner)
	_build_faq_menu(screens, owner)
	_build_option_menu(screens, owner)
	_build_myinfo_menu(screens, owner)


func _build_collection_nav(nav: Control, owner: Node) -> void:
	var buttons := [
		{"name": "CardsSwitch", "text": "MY CARDS", "screen": "cards"},
		{"name": "PartySwitch", "text": "PARTY", "screen": "party"},
		{"name": "EnchantSwitch", "text": "ENCHANT", "screen": "enchant"},
	]
	for i: int in buttons.size():
		var spec: Dictionary = buttons[i]
		var button := _make_texture_button(
			spec["name"],
			Vector2(14.0 + 192.0 * i, 0.0),
			Vector2(180.0, 44.0),
			{
				"frame_set_normal": "common",
				"frame_normal": "button_blue_small.png",
				"frame_set_pressed": "common",
				"frame_pressed": "button_blue_small_down.png",
				"action": "show:%s" % spec["screen"],
				"collection_id": spec["screen"],
			}
		)
		_add_child(nav, button, owner)
		_add_label(button, owner, "Text", spec["text"], Vector2(0.0, 6.0), Vector2(180.0, 32.0), 16, HORIZONTAL_ALIGNMENT_CENTER)


func _build_card_menu(parent: Control, owner: Node) -> void:
	var screen := _make_screen_shell("CardMenu", "CARD", parent, owner)
	_add_label(screen, owner, "CapacityLabel", "40 / 400", Vector2(42.0, 88.0), Vector2(120.0, 28.0), 18, HORIZONTAL_ALIGNMENT_LEFT)
	_add_small_select(screen, owner, "FilterAll", Vector2(360.0, 78.0), "ALL", false)
	_add_small_select(screen, owner, "FilterAtk", Vector2(476.0, 78.0), "ATK", true)
	var sell_button := _make_texture_button(
		"SellModeButton",
		Vector2(514.0, 124.0),
		Vector2(84.0, 34.0),
		{
			"frame_set_normal": "common",
			"frame_normal": "button_red.png",
			"frame_set_pressed": "common",
			"frame_pressed": "button_red_down.png",
		}
	)
	_add_child(screen, sell_button, owner)
	_add_label(sell_button, owner, "Text", "SELL", Vector2(0.0, 4.0), Vector2(84.0, 24.0), 14, HORIZONTAL_ALIGNMENT_CENTER)

	var grid := _make_control("CardGrid", Vector2(36.0, 180.0), Vector2(568.0, 468.0))
	_add_child(screen, grid, owner)
	for index: int in 8:
		var column := index % 4
		var row := index / 4
		var slot := _make_control("CardSlot%d" % index, Vector2(6.0 + 138.0 * column, 6.0 + 214.0 * row), Vector2(126.0, 202.0))
		_add_child(grid, slot, owner)
		_add_texture_rect(slot, owner, "CardBack", Vector2(0.0, 0.0), Vector2(126.0, 164.0), {"raw_path": "res://ref/sprites/card_back.png"})
		_add_label(slot, owner, "LevelLabel", "Lv 1", Vector2(68.0, 128.0), Vector2(48.0, 18.0), 11, HORIZONTAL_ALIGNMENT_RIGHT)
		_add_label(slot, owner, "AtkLabel", "ATK 50", Vector2(0.0, 170.0), Vector2(126.0, 18.0), 12, HORIZONTAL_ALIGNMENT_CENTER)
		_add_texture_rect(slot, owner, "ClassMark", Vector2(6.0, 134.0), Vector2(24.0, 24.0), {"frame_set": "card", "frame_name": "class_block_warrior.png"})
		var overlay := ColorRect.new()
		overlay.name = "SellOverlay"
		overlay.position = Vector2.ZERO
		overlay.size = slot.size
		overlay.color = Color(0.78, 0.18, 0.16, 0.28)
		overlay.visible = false
		_add_child(slot, overlay, owner)
		_add_label(slot, owner, "SellTag", "SELL", Vector2(0.0, 70.0), Vector2(126.0, 24.0), 18, HORIZONTAL_ALIGNMENT_CENTER)
		slot.get_node("SellTag").visible = false
		var hit := _make_texture_button("HitArea", Vector2.ZERO, slot.size, {})
		_add_child(slot, hit, owner)

	_add_page_controls(screen, owner, "1 / 3")


func _build_party_menu(parent: Control, owner: Node) -> void:
	var screen := _make_screen_shell("PartyMenu", "PARTY", parent, owner)
	_add_texture_rect(screen, owner, "ForceLimitArt", Vector2(44.0, 88.0), Vector2(128.0, 24.0), {"frame_set": "locallabel_en", "frame_name": "force_limit.png"})
	_add_label(screen, owner, "ForceLimitValue", "420 / 999", Vector2(176.0, 88.0), Vector2(120.0, 24.0), 16, HORIZONTAL_ALIGNMENT_LEFT)
	_add_texture_rect(screen, owner, "PartyAttArt", Vector2(344.0, 88.0), Vector2(82.0, 24.0), {"frame_set": "locallabel_en", "frame_name": "party_att.png"})
	_add_label(screen, owner, "PartyAttValue", "1132", Vector2(428.0, 88.0), Vector2(76.0, 24.0), 16, HORIZONTAL_ALIGNMENT_RIGHT)
	_add_texture_rect(screen, owner, "PartyHpArt", Vector2(512.0, 88.0), Vector2(62.0, 24.0), {"frame_set": "locallabel_en", "frame_name": "party_hp.png"})
	_add_label(screen, owner, "PartyHpValue", "4865", Vector2(572.0, 88.0), Vector2(48.0, 24.0), 16, HORIZONTAL_ALIGNMENT_RIGHT)

	var auto_button := _make_texture_button(
		"AutoSetButton",
		Vector2(446.0, 126.0),
		Vector2(152.0, 42.0),
		{
			"frame_set_normal": "common",
			"frame_normal": "button_blue.png",
			"frame_set_pressed": "common",
			"frame_pressed": "button_blue_down.png",
		}
	)
	_add_child(screen, auto_button, owner)
	_add_label(auto_button, owner, "Text", "AUTO SET", Vector2(0.0, 6.0), Vector2(152.0, 28.0), 16, HORIZONTAL_ALIGNMENT_CENTER)

	var slots := _make_control("PartySlots", Vector2(32.0, 196.0), Vector2(576.0, 184.0))
	_add_child(screen, slots, owner)
	var class_frames := [
		"class_block_warrior.png",
		"class_block_wizard.png",
		"class_block_archer.png",
		"class_block_thief.png",
	]
	for index: int in 4:
		var slot := _make_control("PartySlot%d" % index, Vector2(8.0 + 142.0 * index, 0.0), Vector2(132.0, 172.0))
		_add_child(slots, slot, owner)
		_add_texture_rect(slot, owner, "Box", Vector2(0.0, 0.0), Vector2(132.0, 172.0), {"frame_set": "party", "frame_name": "party_setting_box.png"})
		_add_texture_rect(slot, owner, "Ring", Vector2(44.0, 108.0), Vector2(44.0, 44.0), {"frame_set": "card", "frame_name": class_frames[index]})
		_add_texture_rect(slot, owner, "CardBack", Vector2(16.0, 18.0), Vector2(100.0, 120.0), {"raw_path": "res://ref/sprites/card_back.png"})
		if index == 0:
			_add_texture_rect(slot, owner, "TargetMarker", Vector2(86.0, 116.0), Vector2(36.0, 36.0), {"frame_set": "unit", "frame_name": "targeting_b.png"})
		var party_hit := _make_texture_button("HitArea", Vector2.ZERO, slot.size, {})
		_add_child(slot, party_hit, owner)

	var selected := _make_control("SelectedInfo", Vector2(24.0, 422.0), Vector2(592.0, 314.0))
	_add_child(screen, selected, owner)
	_add_texture_rect(selected, owner, "PanelBg", Vector2(0.0, 0.0), selected.size, {"frame_set": "party", "frame_name": "party_info_box.png"})
	_add_texture_rect(selected, owner, "SelectedCardBack", Vector2(28.0, 32.0), Vector2(170.0, 220.0), {"raw_path": "res://ref/sprites/card_back.png"})
	_add_texture_rect(selected, owner, "ClassText", Vector2(380.0, 42.0), Vector2(140.0, 32.0), {"frame_set": "locallabel_en", "frame_name": "class_text_warrior.png"})

	var stat_panel := _make_control("StatPanel", Vector2(236.0, 88.0), Vector2(300.0, 154.0))
	_add_child(selected, stat_panel, owner)
	_add_texture_rect(stat_panel, owner, "LvArt", Vector2(0.0, 0.0), Vector2(28.0, 18.0), {"frame_set": "locallabel_en", "frame_name": "lv_mi.png"})
	_add_label(stat_panel, owner, "LevelValue", "1", Vector2(32.0, -2.0), Vector2(42.0, 22.0), 15, HORIZONTAL_ALIGNMENT_LEFT)
	var gauge_clip := _make_control("GaugeClip", Vector2(74.0, 1.0), Vector2(128.0, 12.0))
	gauge_clip.clip_contents = true
	_add_child(stat_panel, gauge_clip, owner)
	_add_texture_rect(gauge_clip, owner, "Fill", Vector2.ZERO, Vector2(128.0, 12.0), {"frame_set": "card", "frame_name": "gauge_card.png"})
	_add_texture_rect(stat_panel, owner, "GaugeBg", Vector2(72.0, 0.0), Vector2(128.0, 12.0), {"frame_set": "card", "frame_name": "gauge_card_bg.png"})
	_add_texture_rect(stat_panel, owner, "AtkArt", Vector2(0.0, 42.0), Vector2(32.0, 18.0), {"frame_set": "locallabel_en", "frame_name": "att_mi.png"})
	_add_label(stat_panel, owner, "AtkValue", "283", Vector2(192.0, 38.0), Vector2(86.0, 22.0), 16, HORIZONTAL_ALIGNMENT_RIGHT)
	_add_texture_rect(stat_panel, owner, "HpArt", Vector2(0.0, 78.0), Vector2(28.0, 18.0), {"frame_set": "locallabel_en", "frame_name": "hp_mi.png"})
	_add_label(stat_panel, owner, "HpValue", "1216", Vector2(192.0, 74.0), Vector2(86.0, 22.0), 16, HORIZONTAL_ALIGNMENT_RIGHT)
	_add_texture_rect(stat_panel, owner, "SkillArt", Vector2(0.0, 114.0), Vector2(58.0, 18.0), {"frame_set": "locallabel_en", "frame_name": "skill_mi.png"})
	_add_label(stat_panel, owner, "SkillValue", "STRIKE", Vector2(104.0, 110.0), Vector2(176.0, 22.0), 16, HORIZONTAL_ALIGNMENT_RIGHT)


func _build_enchant_menu(parent: Control, owner: Node) -> void:
	var screen := _make_screen_shell("EnchantMenu", "ENCHANT", parent, owner)
	var main_row := _make_control("MainCardRow", Vector2(24.0, 84.0), Vector2(592.0, 332.0))
	_add_child(screen, main_row, owner)
	_add_texture_rect(main_row, owner, "MainCardBack", Vector2(14.0, 28.0), Vector2(172.0, 244.0), {"raw_path": "res://ref/sprites/card_back.png"})

	var stat_panel := _make_control("StatPanel", Vector2(206.0, 20.0), Vector2(356.0, 248.0))
	_add_child(main_row, stat_panel, owner)
	_add_texture_rect(stat_panel, owner, "EnhanceBox", Vector2(0.0, 0.0), stat_panel.size, {"frame_set": "card", "frame_name": "enhance_box.png"})
	_add_texture_rect(stat_panel, owner, "ClassText", Vector2(204.0, 18.0), Vector2(132.0, 28.0), {"frame_set": "locallabel_en", "frame_name": "class_text_common.png"})
	_add_texture_rect(stat_panel, owner, "LvArt", Vector2(22.0, 56.0), Vector2(26.0, 18.0), {"frame_set": "locallabel_en", "frame_name": "lv_mi.png"})
	_add_label(stat_panel, owner, "LevelValue", "1", Vector2(52.0, 52.0), Vector2(34.0, 24.0), 16, HORIZONTAL_ALIGNMENT_LEFT)
	_add_texture_rect(stat_panel, owner, "GaugeBg", Vector2(92.0, 58.0), Vector2(128.0, 12.0), {"frame_set": "card", "frame_name": "gauge_card_bg.png"})
	_add_texture_rect(stat_panel, owner, "MaxArt", Vector2(238.0, 54.0), Vector2(92.0, 18.0), {"frame_set": "locallabel_en", "frame_name": "max_img.png"})
	_add_label(stat_panel, owner, "MaxValue", "10", Vector2(332.0, 52.0), Vector2(18.0, 24.0), 16, HORIZONTAL_ALIGNMENT_RIGHT)
	_add_texture_rect(stat_panel, owner, "AtkArt", Vector2(22.0, 96.0), Vector2(28.0, 18.0), {"frame_set": "locallabel_en", "frame_name": "att_mi.png"})
	_add_label(stat_panel, owner, "AtkValue", "70", Vector2(270.0, 92.0), Vector2(64.0, 24.0), 18, HORIZONTAL_ALIGNMENT_RIGHT)
	_add_texture_rect(stat_panel, owner, "HpArt", Vector2(22.0, 132.0), Vector2(22.0, 18.0), {"frame_set": "locallabel_en", "frame_name": "hp_mi.png"})
	_add_label(stat_panel, owner, "HpValue", "890", Vector2(258.0, 128.0), Vector2(76.0, 24.0), 18, HORIZONTAL_ALIGNMENT_RIGHT)
	_add_texture_rect(stat_panel, owner, "SkillArt", Vector2(22.0, 168.0), Vector2(50.0, 18.0), {"frame_set": "locallabel_en", "frame_name": "skill_mi.png"})
	_add_label(stat_panel, owner, "SkillValue", "STRIKE", Vector2(164.0, 164.0), Vector2(170.0, 24.0), 18, HORIZONTAL_ALIGNMENT_RIGHT)

	var gauge_clip := _make_control("GaugeClip", Vector2(94.0, 58.0), Vector2(128.0, 12.0))
	gauge_clip.clip_contents = true
	_add_child(stat_panel, gauge_clip, owner)
	_add_texture_rect(gauge_clip, owner, "Fill", Vector2.ZERO, Vector2(128.0, 12.0), {"frame_set": "card", "frame_name": "gauge_card.png"})

	var change_button := _make_texture_button(
		"ChangeButton",
		Vector2(386.0, 246.0),
		Vector2(148.0, 44.0),
		{
			"frame_set_normal": "common",
			"frame_normal": "button_blue.png",
			"frame_set_pressed": "common",
			"frame_pressed": "button_blue_down.png",
		}
	)
	_add_child(main_row, change_button, owner)
	_add_label(change_button, owner, "Text", "CHANGE", Vector2(0.0, 8.0), Vector2(148.0, 28.0), 17, HORIZONTAL_ALIGNMENT_CENTER)
	var pick_button := _make_texture_button(
		"MainCardPickButton",
		Vector2(14.0, 28.0),
		Vector2(172.0, 244.0),
		{}
	)
	_add_child(main_row, pick_button, owner)

	_add_label(screen, owner, "TipText", "Enchant selected card with the material cards below.\nHN+ cards need to reach the MAX level to evolve.", Vector2(66.0, 396.0), Vector2(508.0, 52.0), 15, HORIZONTAL_ALIGNMENT_CENTER, true)
	_add_label(screen, owner, "CostTitle", "ENCHANT COST", Vector2(36.0, 456.0), Vector2(170.0, 28.0), 18, HORIZONTAL_ALIGNMENT_LEFT)
	_add_texture_rect(screen, owner, "CostBox", Vector2(210.0, 450.0), Vector2(154.0, 36.0), {"frame_set": "common", "frame_name": "box_money_cost.png"})
	_add_label(screen, owner, "CostValue", "0", Vector2(260.0, 454.0), Vector2(80.0, 24.0), 18, HORIZONTAL_ALIGNMENT_CENTER)

	var enchant_button := _make_texture_button(
		"EnchantButton",
		Vector2(396.0, 446.0),
		Vector2(180.0, 42.0),
		{
			"frame_set_normal": "common",
			"frame_normal": "button_blue.png",
			"frame_set_pressed": "common",
			"frame_pressed": "button_blue_down.png",
		}
	)
	_add_child(screen, enchant_button, owner)
	_add_label(enchant_button, owner, "Text", "ENCHANT", Vector2(0.0, 7.0), Vector2(180.0, 28.0), 18, HORIZONTAL_ALIGNMENT_CENTER)

	var slot_positions := [
		Vector2(40.0, 536.0), Vector2(182.0, 536.0), Vector2(324.0, 536.0), Vector2(466.0, 536.0),
		Vector2(40.0, 684.0), Vector2(182.0, 684.0), Vector2(324.0, 684.0), Vector2(466.0, 684.0),
	]
	for i: int in slot_positions.size():
		var slot := _make_texture_button(
			"MaterialSlot%d" % i,
			slot_positions[i],
			Vector2(118.0, 144.0),
			{"raw_normal": "res://ref/sprites/card_t_back.png", "raw_pressed": "res://ref/sprites/card_t_back.png"}
		)
		_add_child(screen, slot, owner)
		_add_texture_rect(slot, owner, "AddBadge", Vector2(0.0, 0.0), slot.size, {"frame_set": "locallabel_en", "frame_name": "addimg.png"})


func _build_summon_menu(parent: Control, owner: Node) -> void:
	var screen := _make_screen_shell("SummonMenu", "SUMMON", parent, owner)
	var banner := _make_control("BannerBox", Vector2(40.0, 86.0), Vector2(560.0, 226.0))
	_add_child(screen, banner, owner)
	_add_texture_rect(banner, owner, "Frame", Vector2(0.0, 0.0), banner.size, {"frame_set": "common", "frame_name": "box_common.png"})
	_add_label(banner, owner, "TopLine", "PLATINUM PACK", Vector2(24.0, 18.0), Vector2(300.0, 28.0), 22, HORIZONTAL_ALIGNMENT_LEFT)
	_add_label(banner, owner, "SubLine", "CARD SR6 ~ UR9", Vector2(24.0, 52.0), Vector2(260.0, 24.0), 16, HORIZONTAL_ALIGNMENT_LEFT)
	_add_label(banner, owner, "Body", "Featured card summon packs.\nLimited-time special offers are available below.", Vector2(24.0, 98.0), Vector2(512.0, 72.0), 15, HORIZONTAL_ALIGNMENT_LEFT, true)

	var sale_bar := _make_control("SaleBar", Vector2(40.0, 330.0), Vector2(560.0, 48.0))
	_add_child(screen, sale_bar, owner)
	_add_texture_rect(sale_bar, owner, "Bg", Vector2(0.0, 0.0), sale_bar.size, {"frame_set": "shop", "frame_name": "sale_img2.png"})
	_add_label(sale_bar, owner, "Text", "LIMITED SUMMON EVENT", Vector2(24.0, 8.0), Vector2(320.0, 28.0), 18, HORIZONTAL_ALIGNMENT_LEFT)

	var offer_titles := ["1 CARD", "5 CARD", "11 CARD UR"]
	var offer_prices := [30, 150, 300]
	for i: int in 3:
		var row := _make_control("OfferRow%d" % i, Vector2(40.0, 404.0 + 108.0 * i), Vector2(560.0, 94.0))
		_add_child(screen, row, owner)
		_add_texture_rect(row, owner, "Bg", Vector2(0.0, 0.0), row.size, {"frame_set": "common", "frame_name": "box_glass1.png"})
		_add_texture_rect(row, owner, "Split", Vector2(0.0, 40.0), Vector2(560.0, 16.0), {"frame_set": "common", "frame_name": "spliter.png"})
		_add_label(row, owner, "Title", offer_titles[i], Vector2(20.0, 10.0), Vector2(180.0, 24.0), 18, HORIZONTAL_ALIGNMENT_LEFT)
		_add_texture_rect(row, owner, "GemIcon", Vector2(372.0, 32.0), Vector2(24.0, 24.0), {"frame_set": "common", "frame_name": "icon_gem.png"})
		_add_label(row, owner, "Price", str(offer_prices[i]), Vector2(402.0, 28.0), Vector2(52.0, 24.0), 18, HORIZONTAL_ALIGNMENT_LEFT)
		var buy := _make_texture_button(
			"BuyButton",
			Vector2(442.0, 20.0),
			Vector2(98.0, 42.0),
			{"frame_set_normal": "common", "frame_normal": "button_blue_small.png", "frame_set_pressed": "common", "frame_pressed": "button_blue_small_down.png"}
		)
		_add_child(row, buy, owner)
		_add_label(buy, owner, "Text", "BUY", Vector2(0.0, 6.0), Vector2(98.0, 28.0), 16, HORIZONTAL_ALIGNMENT_CENTER)


func _build_shop_menu(parent: Control, owner: Node) -> void:
	var screen := _make_screen_shell("ShopMenu", "SHOP", parent, owner)
	var offer_wall := _make_control("OfferWallRow", Vector2(40.0, 88.0), Vector2(560.0, 74.0))
	_add_child(screen, offer_wall, owner)
	_add_texture_rect(offer_wall, owner, "Bg", Vector2(0.0, 0.0), offer_wall.size, {"frame_set": "common", "frame_name": "box_common.png"})
	_add_label(offer_wall, owner, "Title", "GEM FREE GET", Vector2(18.0, 22.0), Vector2(220.0, 28.0), 18, HORIZONTAL_ALIGNMENT_LEFT)
	var get_free := _make_texture_button(
		"GetFreeButton",
		Vector2(408.0, 16.0),
		Vector2(128.0, 42.0),
		{"frame_set_normal": "common", "frame_normal": "button_blue.png", "frame_set_pressed": "common", "frame_pressed": "button_blue_down.png"}
	)
	_add_child(offer_wall, get_free, owner)
	_add_label(get_free, owner, "Text", "GET FREE", Vector2(0.0, 6.0), Vector2(128.0, 28.0), 16, HORIZONTAL_ALIGNMENT_CENTER)

	var bonus_bar := _make_control("BonusBar", Vector2(40.0, 178.0), Vector2(560.0, 40.0))
	_add_child(screen, bonus_bar, owner)
	_add_texture_rect(bonus_bar, owner, "Bg", Vector2(0.0, 0.0), bonus_bar.size, {"frame_set": "shop", "frame_name": "top_sale_bar.png"})
	_add_label(bonus_bar, owner, "BonusTitle", "GEM BONUS", Vector2(344.0, 6.0), Vector2(180.0, 28.0), 18, HORIZONTAL_ALIGNMENT_RIGHT)
	_add_label(bonus_bar, owner, "BonusRange", "30/60 ~ 50/80", Vector2(28.0, 6.0), Vector2(220.0, 28.0), 16, HORIZONTAL_ALIGNMENT_LEFT)

	for i: int in 6:
		var row := _make_control("GemPackRow%d" % i, Vector2(40.0, 236.0 + 92.0 * i), Vector2(560.0, 82.0))
		_add_child(screen, row, owner)
		_add_texture_rect(row, owner, "Bg", Vector2(0.0, 0.0), row.size, {"frame_set": "quest", "frame_name": "box_dungeon_clear.png"})
		_add_texture_rect(row, owner, "Split", Vector2(0.0, 33.0), Vector2(560.0, 16.0), {"frame_set": "shop", "frame_name": "shop_spliter.png"})
		_add_label(row, owner, "Title", "GEM%d" % (i + 1), Vector2(22.0, 12.0), Vector2(120.0, 24.0), 17, HORIZONTAL_ALIGNMENT_LEFT)
		_add_texture_rect(row, owner, "GemIcon", Vector2(142.0, 28.0), Vector2(24.0, 24.0), {"frame_set": "common", "frame_name": "icon_gem.png"})
		_add_label(row, owner, "GemValue", str((i + 1) * 100), Vector2(172.0, 24.0), Vector2(86.0, 24.0), 17, HORIZONTAL_ALIGNMENT_LEFT)
		if i >= 2:
			_add_texture_rect(row, owner, "BonusBadge", Vector2(250.0, 18.0), Vector2(72.0, 32.0), {"frame_set": "commonlabel", "frame_name": "shop_bonus.png"})
			_add_label(row, owner, "BonusValue", "+%d" % ((i + 1) * 10), Vector2(270.0, 20.0), Vector2(46.0, 20.0), 13, HORIZONTAL_ALIGNMENT_CENTER)
		_add_label(row, owner, "Price", "$%0.2f" % (0.99 + i), Vector2(382.0, 14.0), Vector2(90.0, 24.0), 18, HORIZONTAL_ALIGNMENT_RIGHT)
		var buy := _make_texture_button(
			"BuyButton",
			Vector2(452.0, 20.0),
			Vector2(88.0, 38.0),
			{"frame_set_normal": "common", "frame_normal": "button_blue_small.png", "frame_set_pressed": "common", "frame_pressed": "button_blue_small_down.png"}
		)
		_add_child(row, buy, owner)
		_add_label(buy, owner, "Text", "BUY", Vector2(0.0, 4.0), Vector2(88.0, 26.0), 15, HORIZONTAL_ALIGNMENT_CENTER)


func _build_more_menu(parent: Control, owner: Node) -> void:
	var screen := _make_screen_shell("MoreMenu", "", parent, owner)
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.position = Vector2.ZERO
	dim.size = screen.size
	dim.color = Color(0.03, 0.04, 0.08, 0.72)
	_add_child(screen, dim, owner)
	var title := _add_label(screen, owner, "TitleLabel", "MORE", Vector2(0.0, 24.0), Vector2(640.0, 32.0), 28, HORIZONTAL_ALIGNMENT_CENTER)
	title.modulate = Color(1.0, 0.97, 0.92)
	_add_texture_rect(screen, owner, "Effect", Vector2(256.0, 212.0), Vector2(128.0, 128.0), {"frame_set": "tabmenu", "frame_name": "tabmenu_effect.png"})

	var center := Vector2(320.0, 408.0)
	for spec: Dictionary in MORE_BUTTONS:
		var button := _make_texture_button(
			spec["name"],
			center + spec["offset"] - Vector2(54.0, 54.0),
			Vector2(108.0, 108.0),
			{
				"frame_set_normal": "tabmenu",
				"frame_normal": spec["frame"],
				"frame_set_pressed": "tabmenu",
				"frame_pressed": spec["pressed"],
			}
		)
		if spec.has("action"):
			button.set_meta("action", spec["action"])
		_add_child(screen, button, owner)
		_add_texture_rect(button, owner, "LabelArt", Vector2(0.0, 66.0), Vector2(108.0, 30.0), {"frame_set": "locallabel_en", "frame_name": spec["label"]})


func _build_gift_menu(parent: Control, owner: Node) -> void:
	var screen := _make_screen_shell("GiftMenu", "MAILBOX", parent, owner)
	_add_texture_rect(screen, owner, "EnvelopeIcon", Vector2(66.0, 100.0), Vector2(72.0, 54.0), {"frame_set": "devil", "frame_name": "devil_envelope.png"})
	_add_label(screen, owner, "Intro", "Inbox rewards, envelopes, and delivery storage.", Vector2(156.0, 108.0), Vector2(380.0, 40.0), 18, HORIZONTAL_ALIGNMENT_LEFT, true)
	for i: int in 3:
		var row := _make_control("GiftRow%d" % i, Vector2(44.0, 204.0 + 112.0 * i), Vector2(552.0, 92.0))
		_add_child(screen, row, owner)
		_add_texture_rect(row, owner, "Bg", Vector2.ZERO, row.size, {"frame_set": "common", "frame_name": "box_common.png"})
		_add_texture_rect(row, owner, "Icon", Vector2(20.0, 18.0), Vector2(44.0, 44.0), {"frame_set": "common", "frame_name": "envelope_battle.png" if i % 2 == 0 else "envelope_hellgate.png"})
		_add_label(row, owner, "Title", ["BATTLE REWARD", "HELLGATE REWARD", "RANKING MAIL"][i], Vector2(82.0, 16.0), Vector2(250.0, 24.0), 18, HORIZONTAL_ALIGNMENT_LEFT)
		_add_label(row, owner, "Body", "Pending claim reward package.", Vector2(82.0, 44.0), Vector2(260.0, 20.0), 14, HORIZONTAL_ALIGNMENT_LEFT)
		var claim := _make_texture_button("ClaimButton", Vector2(418.0, 26.0), Vector2(108.0, 40.0), {"frame_set_normal": "common", "frame_normal": "button_blue_small.png", "frame_set_pressed": "common", "frame_pressed": "button_blue_small_down.png"})
		_add_child(row, claim, owner)
		_add_label(claim, owner, "Text", "CLAIM", Vector2.ZERO, Vector2(108.0, 28.0), 16, HORIZONTAL_ALIGNMENT_CENTER)


func _build_notice_menu(parent: Control, owner: Node) -> void:
	var screen := _make_screen_shell("NoticeMenu", "NOTICE", parent, owner)
	for i: int in 3:
		var row := _make_control("NoticeRow%d" % i, Vector2(40.0, 110.0 + 182.0 * i), Vector2(560.0, 154.0))
		_add_child(screen, row, owner)
		_add_texture_rect(row, owner, "Bg", Vector2.ZERO, row.size, {"frame_set": "common", "frame_name": "box_glass1.png"})
		_add_label(row, owner, "Title", ["PATCH NOTES", "EVENT NOTICE", "MAINTENANCE"][i], Vector2(20.0, 18.0), Vector2(320.0, 28.0), 20, HORIZONTAL_ALIGNMENT_LEFT)
		_add_label(row, owner, "Body", "Recovered layout placeholder for the notice feed. Position and box sizing are scene-authored.", Vector2(20.0, 56.0), Vector2(500.0, 58.0), 15, HORIZONTAL_ALIGNMENT_LEFT, true)
		_add_label(row, owner, "Date", "2026.04.%02d" % (16 - i), Vector2(20.0, 122.0), Vector2(140.0, 20.0), 14, HORIZONTAL_ALIGNMENT_LEFT)


func _build_guild_menu(parent: Control, owner: Node) -> void:
	var screen := _make_screen_shell("GuildMenu", "GUILD", parent, owner)
	_add_texture_rect(screen, owner, "Banner", Vector2(38.0, 92.0), Vector2(566.0, 118.0), {"frame_set": "guild", "frame_name": "guild_main_banner.png"})
	_add_texture_rect(screen, owner, "BadgeBg", Vector2(58.0, 112.0), Vector2(84.0, 84.0), {"frame_set": "guild", "frame_name": "guild_badge_bg_0.png"})
	_add_texture_rect(screen, owner, "BadgeIcon", Vector2(74.0, 128.0), Vector2(52.0, 52.0), {"frame_set": "guild", "frame_name": "guild_badge_icon0.png"})
	_add_label(screen, owner, "GuildName", "KNIGHTS OF SPIRIT", Vector2(166.0, 116.0), Vector2(300.0, 28.0), 22, HORIZONTAL_ALIGNMENT_LEFT)
	_add_label(screen, owner, "GuildMeta", "Lv 12   28 / 30 members", Vector2(166.0, 150.0), Vector2(260.0, 22.0), 16, HORIZONTAL_ALIGNMENT_LEFT)
	_add_texture_rect(screen, owner, "GuildBox", Vector2(40.0, 242.0), Vector2(560.0, 194.0), {"frame_set": "guild", "frame_name": "guild_big_box.png"})
	_add_texture_rect(screen, owner, "WarTopBox", Vector2(60.0, 264.0), Vector2(520.0, 42.0), {"frame_set": "guild", "frame_name": "guild_battle_top_box.png"})
	_add_label(screen, owner, "WarTitle", "GUILD WAR / GUILD MON", Vector2(78.0, 272.0), Vector2(260.0, 24.0), 18, HORIZONTAL_ALIGNMENT_LEFT)
	_add_texture_rect(screen, owner, "MonsterBox", Vector2(66.0, 326.0), Vector2(230.0, 88.0), {"frame_set": "guild", "frame_name": "guild_guildmon_box.png"})
	_add_texture_rect(screen, owner, "WarBox", Vector2(320.0, 326.0), Vector2(230.0, 88.0), {"frame_set": "guild", "frame_name": "guild_battle_middle_box.png"})
	for i: int in 3:
		var button := _make_texture_button("GuildButton%d" % i, Vector2(60.0 + 178.0 * i, 474.0), Vector2(160.0, 46.0), {"frame_set_normal": "guild", "frame_normal": "guild_button_green.png", "frame_set_pressed": "guild", "frame_pressed": "guild_button_green_down.png"})
		_add_child(screen, button, owner)
		_add_label(button, owner, "Text", ["INFO", "RANKING", "WAR"][i], Vector2.ZERO, Vector2(160.0, 32.0), 17, HORIZONTAL_ALIGNMENT_CENTER)
	_add_texture_rect(screen, owner, "ExpBarBg", Vector2(62.0, 564.0), Vector2(516.0, 18.0), {"frame_set": "guild", "frame_name": "guild_exp_bar.png"})
	_add_texture_rect(screen, owner, "ExpBarFill", Vector2(62.0, 564.0), Vector2(344.0, 18.0), {"frame_set": "guild", "frame_name": "guild_exp_bar_yellow.png"})
	_add_label(screen, owner, "ExpText", "GUILD EXP 12840 / 20000", Vector2(0.0, 590.0), Vector2(640.0, 24.0), 16, HORIZONTAL_ALIGNMENT_CENTER)


func _build_daily_menu(parent: Control, owner: Node) -> void:
	var screen := _make_screen_shell("DailyMenu", "DAILY DUNGEON", parent, owner)
	_add_texture_rect(screen, owner, "Icon", Vector2(238.0, 96.0), Vector2(164.0, 136.0), {"frame_set": "devil", "frame_name": "daily_dungeon.png"})
	_add_label(screen, owner, "Intro", "Recovered daily-dungeon launcher shell. The visual placement is editor-owned.", Vector2(80.0, 254.0), Vector2(480.0, 40.0), 18, HORIZONTAL_ALIGNMENT_CENTER, true)
	for i: int in 3:
		var row := _make_control("DailyRow%d" % i, Vector2(64.0, 340.0 + 118.0 * i), Vector2(512.0, 86.0))
		_add_child(screen, row, owner)
		_add_texture_rect(row, owner, "Bg", Vector2.ZERO, row.size, {"frame_set": "devil", "frame_name": "daily_dungeon_over.png"})
		_add_label(row, owner, "Title", ["GOLD", "MATERIAL", "EXP"][i], Vector2(26.0, 28.0), Vector2(180.0, 24.0), 18, HORIZONTAL_ALIGNMENT_LEFT)
		var enter := _make_texture_button("EnterButton", Vector2(372.0, 22.0), Vector2(108.0, 40.0), {"frame_set_normal": "common", "frame_normal": "button_blue_small.png", "frame_set_pressed": "common", "frame_pressed": "button_blue_small_down.png"})
		_add_child(row, enter, owner)
		_add_label(enter, owner, "Text", "ENTER", Vector2.ZERO, Vector2(108.0, 28.0), 16, HORIZONTAL_ALIGNMENT_CENTER)


func _build_hellgate_menu(parent: Control, owner: Node) -> void:
	var screen := _make_screen_shell("HellgateMenu", "HELLGATE", parent, owner)
	_add_texture_rect(screen, owner, "BottomPlate", Vector2(66.0, 92.0), Vector2(508.0, 104.0), {"frame_set": "hellgate", "frame_name": "hellgatebox_bottom.png"})
	_add_label(screen, owner, "IntroTitle", "DISCOVERY / HELLGATE", Vector2(104.0, 108.0), Vector2(280.0, 28.0), 22, HORIZONTAL_ALIGNMENT_LEFT)
	_add_label(screen, owner, "IntroBody", "Recovered Hellgate hub shell with countdown, boss card, and rank reward panels.", Vector2(104.0, 142.0), Vector2(360.0, 34.0), 16, HORIZONTAL_ALIGNMENT_LEFT, true)
	_add_texture_rect(screen, owner, "MonsterBg", Vector2(108.0, 224.0), Vector2(424.0, 240.0), {"frame_set": "hellgate", "frame_name": "hell_monster_bg.png"})
	_add_texture_rect(screen, owner, "TimerBox", Vector2(68.0, 492.0), Vector2(160.0, 48.0), {"frame_set": "hellgate", "frame_name": "hell_time.png"})
	_add_label(screen, owner, "TimerValue", "01 : 22 : 35", Vector2(84.0, 504.0), Vector2(128.0, 24.0), 18, HORIZONTAL_ALIGNMENT_CENTER)
	_add_texture_rect(screen, owner, "RankBox", Vector2(256.0, 492.0), Vector2(140.0, 48.0), {"frame_set": "hellgate", "frame_name": "box_rank_1.png"})
	_add_texture_rect(screen, owner, "RewardBox", Vector2(418.0, 492.0), Vector2(140.0, 48.0), {"frame_set": "hellgate", "frame_name": "box_Discovery.png"})
	for i: int in 4:
		var gate := _make_texture_button("GateRow%d" % i, Vector2(76.0 + 122.0 * i, 612.0), Vector2(92.0, 100.0), {"frame_set_normal": "hellgate_new", "frame_normal": "hellgate_box_a_up.png" if i % 2 == 0 else "hellgate_box_c_up.png", "frame_set_pressed": "hellgate_new", "frame_pressed": "hellgate_box_a_down.png" if i % 2 == 0 else "hellgate_box_c_down.png"})
		_add_child(screen, gate, owner)


func _build_devil_menu(parent: Control, owner: Node) -> void:
	var screen := _make_screen_shell("DevilMenu", "DEVIL CASTLE", parent, owner)
	_add_texture_rect(screen, owner, "Banner", Vector2(66.0, 90.0), Vector2(508.0, 78.0), {"frame_set": "devil", "frame_name": "devil_banner.png"})
	_add_texture_rect(screen, owner, "MainStage", Vector2(118.0, 206.0), Vector2(404.0, 150.0), {"frame_set": "devil", "frame_name": "devil_stage.png"})
	_add_texture_rect(screen, owner, "Warning", Vector2(172.0, 372.0), Vector2(296.0, 52.0), {"frame_set": "devil", "frame_name": "devil_warning.png"})
	_add_label(screen, owner, "DiffTitle", "EASY / NORMAL / EXPERT / FREE ENTER", Vector2(0.0, 446.0), Vector2(640.0, 28.0), 18, HORIZONTAL_ALIGNMENT_CENTER)
	for i: int in 4:
		var diff := _make_texture_button("DiffButton%d" % i, Vector2(84.0 + 118.0 * i, 514.0), Vector2(100.0, 110.0), {"frame_set_normal": "devil", "frame_normal": "devil_b.png", "frame_set_pressed": "devil", "frame_pressed": "devil_b_over.png"})
		_add_child(screen, diff, owner)
		_add_label(diff, owner, "Text", ["EASY", "NORMAL", "EXPERT", "FREE"][i], Vector2(0.0, 72.0), Vector2(100.0, 24.0), 15, HORIZONTAL_ALIGNMENT_CENTER)
	_add_label(screen, owner, "TicketText", "DEVIL TICKET  12", Vector2(0.0, 664.0), Vector2(640.0, 24.0), 18, HORIZONTAL_ALIGNMENT_CENTER)


func _build_battle_mode_menu(parent: Control, owner: Node) -> void:
	var screen := _make_screen_shell("BattlemodeMenu", "BATTLE", parent, owner)
	_add_label(screen, owner, "Intro", "Recovered ranked battle-mode lobby shell. Separate battle party, gauge, ranking, and rewards.", Vector2(72.0, 96.0), Vector2(496.0, 44.0), 18, HORIZONTAL_ALIGNMENT_CENTER, true)
	_add_texture_rect(screen, owner, "Mark", Vector2(254.0, 164.0), Vector2(132.0, 132.0), {"frame_set": "card", "frame_name": "party_battle_mark.png"})
	_add_texture_rect(screen, owner, "AttArt", Vector2(124.0, 334.0), Vector2(110.0, 28.0), {"frame_set": "commonlabel", "frame_name": "battle_att.png"})
	_add_label(screen, owner, "AttValue", "1642", Vector2(244.0, 332.0), Vector2(72.0, 24.0), 18, HORIZONTAL_ALIGNMENT_LEFT)
	_add_texture_rect(screen, owner, "HpArt", Vector2(340.0, 334.0), Vector2(96.0, 28.0), {"frame_set": "commonlabel", "frame_name": "battle_hp.png"})
	_add_label(screen, owner, "HpValue", "6834", Vector2(446.0, 332.0), Vector2(72.0, 24.0), 18, HORIZONTAL_ALIGNMENT_LEFT)
	_add_texture_rect(screen, owner, "CoinIcon", Vector2(128.0, 392.0), Vector2(36.0, 36.0), {"frame_set": "common", "frame_name": "icon_battlecoin.png"})
	_add_label(screen, owner, "CoinValue", "3420", Vector2(172.0, 396.0), Vector2(80.0, 24.0), 18, HORIZONTAL_ALIGNMENT_LEFT)
	for i: int in 3:
		var row := _make_control("BattleRow%d" % i, Vector2(64.0, 486.0 + 92.0 * i), Vector2(512.0, 74.0))
		_add_child(screen, row, owner)
		_add_texture_rect(row, owner, "Bg", Vector2.ZERO, row.size, {"frame_set": "common", "frame_name": "box_common.png"})
		_add_label(row, owner, "Title", ["MAIN", "RANKING", "REWARD"][i], Vector2(22.0, 22.0), Vector2(180.0, 24.0), 18, HORIZONTAL_ALIGNMENT_LEFT)
		var go := _make_texture_button("GoButton", Vector2(392.0, 18.0), Vector2(96.0, 38.0), {"frame_set_normal": "common", "frame_normal": "button_blue_small.png", "frame_set_pressed": "common", "frame_pressed": "button_blue_small_down.png"})
		_add_child(row, go, owner)
		_add_label(go, owner, "Text", "OPEN", Vector2.ZERO, Vector2(96.0, 26.0), 15, HORIZONTAL_ALIGNMENT_CENTER)


func _build_random_box_menu(parent: Control, owner: Node) -> void:
	var screen := _make_screen_shell("RandomboxMenu", "RANDOM BOX", parent, owner)
	_add_label(screen, owner, "Intro", "Account-side random-box inventory and premium box claims.", Vector2(72.0, 96.0), Vector2(496.0, 34.0), 18, HORIZONTAL_ALIGNMENT_CENTER)
	for i: int in 3:
		var row := _make_control("BoxRow%d" % i, Vector2(72.0, 194.0 + 134.0 * i), Vector2(496.0, 100.0))
		_add_child(screen, row, owner)
		_add_texture_rect(row, owner, "Bg", Vector2.ZERO, row.size, {"frame_set": "common", "frame_name": "box_glass1.png"})
		_add_label(row, owner, "Title", ["RANDOM BOX", "SUPER RANDOM BOX", "PLATINUM BOX"][i], Vector2(24.0, 18.0), Vector2(260.0, 24.0), 19, HORIZONTAL_ALIGNMENT_LEFT)
		_add_label(row, owner, "Body", "Scene-authored shell for reward-box management.", Vector2(24.0, 48.0), Vector2(280.0, 22.0), 14, HORIZONTAL_ALIGNMENT_LEFT)
		var open := _make_texture_button("OpenButton", Vector2(364.0, 28.0), Vector2(104.0, 40.0), {"frame_set_normal": "common", "frame_normal": "button_blue_small.png", "frame_set_pressed": "common", "frame_pressed": "button_blue_small_down.png"})
		_add_child(row, open, owner)
		_add_label(open, owner, "Text", "OPEN", Vector2.ZERO, Vector2(104.0, 28.0), 16, HORIZONTAL_ALIGNMENT_CENTER)


func _build_emblem_menu(parent: Control, owner: Node) -> void:
	var screen := _make_screen_shell("EmblemMenu", "EMBLEM", parent, owner)
	_add_texture_rect(screen, owner, "Box", Vector2(84.0, 96.0), Vector2(472.0, 120.0), {"frame_set": "emblem", "frame_name": "normal_emblem_box.png"})
	for i: int in 6:
		_add_texture_rect(screen, owner, "Emblem%d" % i, Vector2(98.0 + 66.0 * i, 114.0), Vector2(56.0, 56.0), {"frame_set": "emblem", "frame_name": "normal_emblem_%d.png" % i})
	_add_texture_rect(screen, owner, "Select", Vector2(98.0, 170.0), Vector2(56.0, 16.0), {"frame_set": "emblem", "frame_name": "emblem_select.png"})
	_add_texture_rect(screen, owner, "ValueBox", Vector2(142.0, 272.0), Vector2(356.0, 64.0), {"frame_set": "emblem", "frame_name": "emblem_value_box.png"})
	_add_label(screen, owner, "Value", "EMBLEM BONUS +24%", Vector2(0.0, 290.0), Vector2(640.0, 24.0), 20, HORIZONTAL_ALIGNMENT_CENTER)


func _build_equipment_menu(parent: Control, owner: Node) -> void:
	var screen := _make_screen_shell("EquipmentMenu", "EQUIPMENT", parent, owner)
	_add_label(screen, owner, "Intro", "Recovered equipment shell: server-authoritative equip/unequip with two runtime item slots.", Vector2(74.0, 96.0), Vector2(492.0, 44.0), 17, HORIZONTAL_ALIGNMENT_CENTER, true)
	for i: int in 2:
		var slot := _make_control("EquipSlot%d" % i, Vector2(118.0 + 224.0 * i, 196.0), Vector2(180.0, 214.0))
		_add_child(screen, slot, owner)
		_add_texture_rect(slot, owner, "Bg", Vector2.ZERO, slot.size, {"frame_set": "common", "frame_name": "box_glass1.png"})
		_add_label(slot, owner, "Title", "SLOT %d" % (i + 1), Vector2(0.0, 18.0), Vector2(180.0, 24.0), 18, HORIZONTAL_ALIGNMENT_CENTER)
		_add_label(slot, owner, "Body", "ATK / HP item\nClass mismatch halves stats.", Vector2(22.0, 88.0), Vector2(136.0, 50.0), 15, HORIZONTAL_ALIGNMENT_CENTER, true)


func _build_legend_stone_menu(parent: Control, owner: Node) -> void:
	var screen := _make_screen_shell("LegendstoneMenu", "LEGEND STONE", parent, owner)
	_add_label(screen, owner, "Intro", "Legend stone and high-tier material storage shell.", Vector2(88.0, 108.0), Vector2(464.0, 34.0), 18, HORIZONTAL_ALIGNMENT_CENTER)
	for i: int in 4:
		var cell := _make_control("StoneCell%d" % i, Vector2(94.0 + 114.0 * (i % 2), 212.0 + 150.0 * (i / 2)), Vector2(168.0, 122.0))
		_add_child(screen, cell, owner)
		_add_texture_rect(cell, owner, "Bg", Vector2.ZERO, cell.size, {"frame_set": "common", "frame_name": "box_common.png"})
		_add_label(cell, owner, "Text", "STONE %d" % (i + 1), Vector2(0.0, 48.0), Vector2(168.0, 24.0), 18, HORIZONTAL_ALIGNMENT_CENTER)


func _build_help_menu(parent: Control, owner: Node) -> void:
	var screen := _make_screen_shell("HelpMenu", "HELP", parent, owner)
	_add_texture_rect(screen, owner, "HelpButtonArt", Vector2(278.0, 96.0), Vector2(84.0, 84.0), {"frame_set": "common", "frame_name": "button_help.png"})
	_add_label(screen, owner, "Body", "Scene-authored help screen shell for the main menu reconstruction.", Vector2(84.0, 214.0), Vector2(472.0, 40.0), 18, HORIZONTAL_ALIGNMENT_CENTER, true)


func _build_faq_menu(parent: Control, owner: Node) -> void:
	var screen := _make_screen_shell("FaqMenu", "FAQ", parent, owner)
	for i: int in 3:
		var row := _make_control("FaqRow%d" % i, Vector2(52.0, 138.0 + 176.0 * i), Vector2(536.0, 138.0))
		_add_child(screen, row, owner)
		_add_texture_rect(row, owner, "Bg", Vector2.ZERO, row.size, {"frame_set": "common", "frame_name": "box_glass1.png"})
		_add_label(row, owner, "Q", "Q%d. RECOVERED FAQ ENTRY" % (i + 1), Vector2(20.0, 18.0), Vector2(320.0, 24.0), 19, HORIZONTAL_ALIGNMENT_LEFT)
		_add_label(row, owner, "A", "This area is scene-authored so you can move and resize it in the editor.", Vector2(20.0, 56.0), Vector2(480.0, 44.0), 15, HORIZONTAL_ALIGNMENT_LEFT, true)


func _build_option_menu(parent: Control, owner: Node) -> void:
	var screen := _make_screen_shell("OptionMenu", "OPTION", parent, owner)
	_add_texture_rect(screen, owner, "Bg", Vector2(72.0, 96.0), Vector2(496.0, 620.0), {"frame_set": "option", "frame_name": "option_bg.png"})
	var labels := ["BGM", "FX", "EMBLEM", "HELLBOSS", "TRADE"]
	var frames_on := ["option_bgm_on.png", "option_fx_on.png", "option_emblem_on.png", "option_hellboss_on.png", "option_trade_on.png"]
	for i: int in range(labels.size()):
		_add_texture_rect(screen, owner, "Box%d" % i, Vector2(118.0, 140.0 + 98.0 * i), Vector2(404.0, 68.0), {"frame_set": "option", "frame_name": "option_box.png"})
		_add_label(screen, owner, "Label%d" % i, labels[i], Vector2(146.0, 160.0 + 98.0 * i), Vector2(160.0, 24.0), 18, HORIZONTAL_ALIGNMENT_LEFT)
		var toggle := _make_texture_button(
			"Toggle%d" % i,
			Vector2(394.0, 150.0 + 98.0 * i),
			Vector2(90.0, 34.0),
			{
				"frame_set_normal": "option",
				"frame_normal": frames_on[i],
				"frame_set_pressed": "option",
				"frame_pressed": frames_on[i],
			}
		)
		toggle.set_meta("on", true)
		_add_child(screen, toggle, owner)


func _build_myinfo_menu(parent: Control, owner: Node) -> void:
	var screen := _make_screen_shell("MyinfoMenu", "MY INFO", parent, owner)
	_add_label(screen, owner, "Nick", "PLAYER", Vector2(0.0, 112.0), Vector2(640.0, 28.0), 24, HORIZONTAL_ALIGNMENT_CENTER)
	var stats := [
		["LEVEL", "55"],
		["EXP", "12 / 40"],
		["GEMS", "12,345"],
		["GOLD", "1,234,567"],
		["BATTLE FORCE", "1642"],
		["HELLGATE FORCE", "1320"],
	]
	for i: int in range(stats.size()):
		var row := _make_control("InfoRow%d" % i, Vector2(120.0, 194.0 + 78.0 * i), Vector2(400.0, 58.0))
		_add_child(screen, row, owner)
		_add_texture_rect(row, owner, "Bg", Vector2.ZERO, row.size, {"frame_set": "common", "frame_name": "box_common.png"})
		_add_label(row, owner, "Key", stats[i][0], Vector2(24.0, 16.0), Vector2(160.0, 24.0), 18, HORIZONTAL_ALIGNMENT_LEFT)
		_add_label(row, owner, "Value", stats[i][1], Vector2(220.0, 16.0), Vector2(150.0, 24.0), 18, HORIZONTAL_ALIGNMENT_RIGHT)


func _build_overlay_layer(canvas: Control, owner: Node) -> void:
	var overlay := _make_control("OverlayLayer", Vector2.ZERO, VIEW_SIZE)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_child(canvas, overlay, owner)
	_build_overlay_popup(overlay, owner, "InfoPopup", "INFO")
	_build_overlay_popup(overlay, owner, "RewardPopup", "REWARD")
	_build_overlay_popup(overlay, owner, "SummonResultPopup", "SUMMON")


func _build_overlay_popup(parent: Control, owner: Node, name: String, title: String) -> void:
	var popup := _make_control(name, Vector2.ZERO, VIEW_SIZE)
	popup.visible = false
	popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_child(parent, popup, owner)
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.position = Vector2.ZERO
	dim.size = popup.size
	dim.color = Color(0.02, 0.03, 0.06, 0.72)
	_add_child(popup, dim, owner)
	_add_texture_rect(popup, owner, "Panel", Vector2(84.0, 236.0), Vector2(472.0, 340.0), {"frame_set": "common", "frame_name": "box_glass1.png"})
	_add_label(popup, owner, "Title", title, Vector2(0.0, 268.0), Vector2(640.0, 32.0), 28, HORIZONTAL_ALIGNMENT_CENTER)
	_add_texture_rect(popup, owner, "Card", Vector2(224.0, 320.0), Vector2(192.0, 248.0), {"raw_path": "res://ref/sprites/card_back.png"})
	_add_label(popup, owner, "Body", "POPUP BODY", Vector2(96.0, 518.0), Vector2(448.0, 28.0), 18, HORIZONTAL_ALIGNMENT_CENTER)


func _make_screen_shell(name: String, title: String, parent: Control, owner: Node) -> Control:
	var screen := _make_control(name, Vector2.ZERO, Vector2(640.0, 820.0))
	screen.visible = false
	_add_child(parent, screen, owner)
	_add_texture_rect(screen, owner, "ShellBg", Vector2(20.0, 8.0), Vector2(600.0, 792.0), {"frame_set": "common", "frame_name": "box_glass1.png"})
	if title != "":
		_add_texture_rect(screen, owner, "HeaderBar", Vector2(42.0, 20.0), Vector2(556.0, 56.0), {"frame_set": "common", "frame_name": "topic_sub.png"})
		_add_label(screen, owner, "Title", title, Vector2(0.0, 24.0), Vector2(640.0, 32.0), 28, HORIZONTAL_ALIGNMENT_CENTER)
	return screen


func _add_page_controls(screen: Control, owner: Node, page_text: String) -> void:
	var left := _make_texture_button(
		"PageLeft",
		Vector2(74.0, 676.0),
		Vector2(64.0, 40.0),
		{"frame_set_normal": "common", "frame_normal": "button_back.png", "frame_set_pressed": "common", "frame_pressed": "button_back_down.png"}
	)
	_add_child(screen, left, owner)
	var right := _make_texture_button(
		"PageRight",
		Vector2(502.0, 676.0),
		Vector2(64.0, 40.0),
		{"frame_set_normal": "common", "frame_normal": "button_back1.png", "frame_set_pressed": "common", "frame_pressed": "button_back1_down.png"}
	)
	_add_child(screen, right, owner)
	_add_label(screen, owner, "PageLabel", page_text, Vector2(0.0, 682.0), Vector2(640.0, 28.0), 18, HORIZONTAL_ALIGNMENT_CENTER)


func _add_small_select(parent: Control, owner: Node, name: String, position: Vector2, text: String, down: bool) -> void:
	var button := _make_texture_button(
		name,
		position,
		Vector2(102.0, 34.0),
		{
			"frame_set_normal": "common",
			"frame_normal": "list_selectbox_down.png" if down else "list_selectbox_up.png",
			"frame_set_pressed": "common",
			"frame_pressed": "list_selectbox_down.png",
		}
	)
	_add_child(parent, button, owner)
	_add_label(button, owner, "Text", text, Vector2(0.0, 4.0), Vector2(102.0, 24.0), 15, HORIZONTAL_ALIGNMENT_CENTER)


func _make_control(name: String, position: Vector2, size: Vector2) -> Control:
	var control := Control.new()
	control.name = name
	control.position = position
	control.size = size
	control.custom_minimum_size = size
	return control


func _make_texture_button(name: String, position: Vector2, size: Vector2, meta: Dictionary) -> TextureButton:
	var button := TextureButton.new()
	button.name = name
	button.position = position
	button.size = size
	button.custom_minimum_size = size
	for key: Variant in meta.keys():
		button.set_meta(String(key), meta[key])
	return button


func _add_texture_rect(parent: Node, owner: Node, name: String, position: Vector2, size: Vector2, meta: Dictionary) -> TextureRect:
	var rect := TextureRect.new()
	rect.name = name
	rect.position = position
	rect.size = size
	rect.custom_minimum_size = size
	for key: Variant in meta.keys():
		rect.set_meta(String(key), meta[key])
	_add_child(parent, rect, owner)
	return rect


func _add_label(
	parent: Node,
	owner: Node,
	name: String,
	text: String,
	position: Vector2,
	size: Vector2,
	font_size: int,
	alignment: HorizontalAlignment,
	wrap: bool = false
) -> Label:
	var label := Label.new()
	label.name = name
	label.text = text
	label.position = position
	label.size = size
	label.custom_minimum_size = size
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(0.97, 0.96, 0.92))
	_add_child(parent, label, owner)
	return label


func _add_child(parent: Node, child: Node, owner: Node, force_name: String = "") -> void:
	if force_name != "":
		child.name = force_name
	parent.add_child(child)
	child.owner = owner
