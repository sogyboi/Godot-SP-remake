extends SceneTree

const MainMenuScene := preload("res://scenes/MainMenuIDAReconstruction.tscn")
const MapScene := preload("res://scenes/MapScene.tscn")
const BattleScene := preload("res://scenes/battlescene.tscn")
const QuestStageRuntimeScene := preload("res://scenes/MissionMenuPrototype.tscn")
const ChestRewardRevealScene := preload("res://scenes/BattleEndChestRewardReveal.tscn")
const GameStateScript := preload("res://scripts/game_state.gd")
const QuestCampaignCatalogScript := preload("res://scripts/quest_campaign_catalog.gd")

const VIEWPORT_WIDTH := 640
const VIEWPORT_HEIGHT := 1136
const DEFAULT_PROFILE_MODE := "seeded"
const DEFAULT_PRESET := "core_menus"
const DEFAULT_INSPECT_PRESET := "all_visual"
const DEFAULT_OUTPUT_ROOT := "user://visual_captures"
const READY_TIMEOUT_FRAMES := 240
const INITIAL_SCENE_FRAMES := 3
const DIFF_THRESHOLD := 12

const SUPPORTED_MODES := ["capture", "inspect", "batch", "regress"]
const SUPPORTED_PROFILES := [
	"seeded",
	"early_game",
	"midgame",
	"endgame",
	"guild_reward_ready",
	"hellgate_reward_ready",
	"inventory_full",
	"low_currency"
]

const TARGET_REGISTRY := {
	"main": {"scene": "main_menu", "settle_frames": 2},
	"more": {"scene": "main_menu", "settle_frames": 3},
	"party": {
		"scene": "main_menu",
		"settle_frames": 2,
		"focus_crops": [
			{"name": "selected_card_panel", "node_path": "Canvas/ContentLayer/Screens/PartyMenu/SelectedInfo", "padding": 8}
		]
	},
	"setinfo": {"scene": "main_menu", "settle_frames": 3},
	"party_set_info": {"scene": "main_menu", "settle_frames": 3},
	"card_popup_set_info": {"scene": "main_menu", "settle_frames": 4},
	"cards_owned": {"scene": "main_menu", "settle_frames": 3},
	"cards_evolve_pip_counts": {
		"scene": "main_menu",
		"scene_target": "cards_owned",
		"settle_frames": 3,
		"warnings": ["Curated card roster proves 4-stage, 3-stage, 2-stage, and no-evolve pip counts."]
	},
	"cards_owned_page2": {
		"scene": "main_menu",
		"scene_target": "cards_owned",
		"settle_frames": 3,
		"options": {"ensure_owned_cards": 25, "cards_page": 1}
	},
	"cards_collection": {"scene": "main_menu", "settle_frames": 3},
	"cards_collection_page2": {
		"scene": "main_menu",
		"scene_target": "cards_collection",
		"settle_frames": 3,
		"options": {"cards_page": 1}
	},
	"cards_enchant_picker": {
		"scene": "main_menu",
		"scene_target": "cards_owned",
		"settle_frames": 4,
		"options": {"ensure_owned_cards": 25, "enchant_picker_mode": "material", "enchant_picker_slot": 0}
	},
	"enchant": {"scene": "main_menu", "settle_frames": 3},
	"inventory": {"scene": "main_menu", "settle_frames": 3},
	"equipment": {"scene": "main_menu", "settle_frames": 2},
	"evolve": {
		"scene": "main_menu",
		"settle_frames": 3,
		"warnings": ["Uses the seeded duplicate starter cards to keep evolve states visible."]
	},
	"summon": {"scene": "main_menu", "settle_frames": 3},
	"shop": {"scene": "main_menu", "settle_frames": 2},
	"guild": {
		"scene": "main_menu",
		"settle_frames": 3,
		"focus_crops": [
			{"name": "guild_progress", "node_path": "Canvas/ContentLayer/Screens/GuildMenu/ExpBarBg", "padding": 8}
		]
	},
	"guild_upgrade_popup": {
		"scene": "main_menu",
		"settle_frames": 4,
		"focus_crops": [
			{"name": "guild_upgrade_popup", "node_path": "Canvas/ContentLayer/Screens/GuildMenu/GuildContent/GuildUpgradePopup/Window", "padding": 12}
		]
	},
	"guild_war": {
		"scene": "main_menu",
		"scene_target": "guild",
		"settle_frames": 3,
		"options": {"selected_tab": 2},
		"focus_crops": [
			{"name": "guild_progress", "node_path": "Canvas/ContentLayer/Screens/GuildMenu/ExpBarBg", "padding": 8}
		]
	},
	"guild_explorer": {
		"scene": "main_menu",
		"scene_target": "guild",
		"settle_frames": 3,
		"options": {"selected_tab": 3},
		"focus_crops": [
			{"name": "expedition_diorama", "node_path": "Canvas/ContentLayer/Screens/GuildMenu/GuildContent/ExplorerDioramaHost", "padding": 8}
		]
	},
	"guild_explorer_idle": {
		"scene": "main_menu",
		"scene_target": "guild",
		"settle_frames": 4,
		"options": {"selected_tab": 3},
		"focus_crops": [
			{"name": "expedition_diorama", "node_path": "Canvas/ContentLayer/Screens/GuildMenu/GuildContent/ExplorerDioramaHost", "padding": 8}
		]
	},
	"guild_explorer_active_recon": {
		"scene": "main_menu",
		"scene_target": "guild",
		"settle_frames": 4,
		"options": {"selected_tab": 3},
		"focus_crops": [
			{"name": "expedition_diorama", "node_path": "Canvas/ContentLayer/Screens/GuildMenu/GuildContent/ExplorerDioramaHost", "padding": 8}
		]
	},
	"guild_explorer_active_rain": {
		"scene": "main_menu",
		"scene_target": "guild",
		"settle_frames": 4,
		"options": {"selected_tab": 3},
		"focus_crops": [
			{"name": "expedition_diorama", "node_path": "Canvas/ContentLayer/Screens/GuildMenu/GuildContent/ExplorerDioramaHost", "padding": 8}
		]
	},
	"guild_explorer_ready": {
		"scene": "main_menu",
		"scene_target": "guild",
		"settle_frames": 4,
		"options": {"selected_tab": 3},
		"focus_crops": [
			{"name": "expedition_diorama", "node_path": "Canvas/ContentLayer/Screens/GuildMenu/GuildContent/ExplorerDioramaHost", "padding": 8}
		]
	},
	"guild_explorer_depart_map": {
		"scene": "main_menu",
		"scene_target": "guild",
		"settle_frames": 8,
		"options": {"selected_tab": 3},
		"focus_crops": [
			{"name": "expedition_diorama", "node_path": "Canvas/ContentLayer/Screens/GuildMenu/GuildContent/ExplorerDioramaHost", "padding": 8}
		]
	},
	"guild_explorer_travel": {
		"scene": "main_menu",
		"scene_target": "guild",
		"settle_frames": 8,
		"options": {"selected_tab": 3},
		"focus_crops": [
			{"name": "expedition_diorama", "node_path": "Canvas/ContentLayer/Screens/GuildMenu/GuildContent/ExplorerDioramaHost", "padding": 8}
		]
	},
	"guild_explorer_event_water": {
		"scene": "main_menu",
		"scene_target": "guild",
		"settle_frames": 8,
		"options": {"selected_tab": 3},
		"focus_crops": [
			{"name": "expedition_diorama", "node_path": "Canvas/ContentLayer/Screens/GuildMenu/GuildContent/ExplorerDioramaHost", "padding": 8}
		]
	},
	"guild_explorer_event_fight": {
		"scene": "main_menu",
		"scene_target": "guild",
		"settle_frames": 8,
		"options": {"selected_tab": 3},
		"focus_crops": [
			{"name": "expedition_diorama", "node_path": "Canvas/ContentLayer/Screens/GuildMenu/GuildContent/ExplorerDioramaHost", "padding": 8}
		]
	},
	"guild_explorer_event_camp": {
		"scene": "main_menu",
		"scene_target": "guild",
		"settle_frames": 8,
		"options": {"selected_tab": 3},
		"focus_crops": [
			{"name": "expedition_diorama", "node_path": "Canvas/ContentLayer/Screens/GuildMenu/GuildContent/ExplorerDioramaHost", "padding": 8}
		]
	},
	"guild_explorer_weather_rain": {
		"scene": "main_menu",
		"scene_target": "guild",
		"settle_frames": 8,
		"options": {"selected_tab": 3},
		"focus_crops": [
			{"name": "expedition_diorama", "node_path": "Canvas/ContentLayer/Screens/GuildMenu/GuildContent/ExplorerDioramaHost", "padding": 8}
		]
	},
	"hellgate": {
		"scene": "main_menu",
		"settle_frames": 3,
		"focus_crops": [
			{"name": "hellgate_root", "node_path": "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot", "padding": 8},
			{"name": "detail_panel", "node_path": "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot/DetailPanel", "padding": 8}
		]
	},
	"hellgate_reward_panel": {
		"scene": "main_menu",
		"scene_target": "hellgate",
		"settle_frames": 3,
		"options": {"panel": "reward"},
		"focus_crops": [
			{"name": "hellgate_root", "node_path": "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot", "padding": 8},
			{"name": "detail_panel", "node_path": "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot/DetailPanel", "padding": 8}
		]
	},
	"hellgate_chest_panel": {
		"scene": "main_menu",
		"scene_target": "hellgate",
		"settle_frames": 3,
		"options": {"panel": "chest"},
		"focus_crops": [
			{"name": "hellgate_root", "node_path": "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot", "padding": 8},
			{"name": "chest_panel", "node_path": "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot/DetailPanel", "padding": 8}
		]
	},
	"hellgate_weekly_chests_ready": {
		"scene": "main_menu",
		"scene_target": "hellgate",
		"settle_frames": 4,
		"options": {"panel": "chest"},
		"focus_crops": [
			{"name": "hellgate_root", "node_path": "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot", "padding": 8},
			{"name": "chest_panel", "node_path": "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot/DetailPanel", "padding": 8}
		]
	},
	"hellgate_weekly_chests_after_one_claim": {
		"scene": "main_menu",
		"scene_target": "hellgate",
		"settle_frames": 4,
		"options": {"panel": "chest"},
		"focus_crops": [
			{"name": "hellgate_root", "node_path": "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot", "padding": 8},
			{"name": "chest_panel", "node_path": "Canvas/ContentLayer/Screens/HellgateMenu/InfernalRaidRoot/DetailPanel", "padding": 8}
		]
	},
	"devil": {
		"scene": "main_menu",
		"settle_frames": 3,
		"focus_crops": [
			{"name": "devil_menu", "node_path": "Canvas/ContentLayer/Screens/DevilMenu/RecoveredLayout", "padding": 6}
		]
	},
	"mission_daily": {"scene": "main_menu", "settle_frames": 2},
	"mission_weekly": {"scene": "main_menu", "settle_frames": 2},
	"mission_achievement": {"scene": "main_menu", "settle_frames": 2},
	"notice": {"scene": "main_menu", "settle_frames": 2},
	"myinfo": {"scene": "main_menu", "settle_frames": 2},
	"option": {"scene": "main_menu", "settle_frames": 2},
	"help": {"scene": "main_menu", "settle_frames": 2},
	"faq": {"scene": "main_menu", "settle_frames": 2},
	"randombox": {"scene": "main_menu", "settle_frames": 2},
	"emblem": {"scene": "main_menu", "settle_frames": 2},
	"emblem_menu_fresh": {
		"scene": "main_menu",
		"scene_target": "emblem",
		"settle_frames": 2,
		"focus_crops": [
			{"name": "emblem_menu", "node_path": "Canvas/ContentLayer/Screens/EmblemMenu/RecoveredLayout", "padding": 6}
		]
	},
	"emblem_menu_shards_9": {
		"scene": "main_menu",
		"scene_target": "emblem",
		"settle_frames": 2,
		"focus_crops": [
			{"name": "emblem_menu", "node_path": "Canvas/ContentLayer/Screens/EmblemMenu/RecoveredLayout", "padding": 6}
		]
	},
	"emblem_menu_shards_ready": {
		"scene": "main_menu",
		"scene_target": "emblem",
		"settle_frames": 2,
		"focus_crops": [
			{"name": "emblem_menu", "node_path": "Canvas/ContentLayer/Screens/EmblemMenu/RecoveredLayout", "padding": 6}
		]
	},
	"legendstone": {"scene": "main_menu", "settle_frames": 2},
	"legendstone_fresh": {
		"scene": "main_menu",
		"scene_target": "legendstone",
		"settle_frames": 2,
		"focus_crops": [
			{"name": "legendstone_menu", "node_path": "Canvas/ContentLayer/Screens/LegendstoneMenu/RecoveredLayout", "padding": 6}
		]
	},
	"legendstone_owned_partial": {
		"scene": "main_menu",
		"scene_target": "legendstone",
		"settle_frames": 2,
		"focus_crops": [
			{"name": "legendstone_menu", "node_path": "Canvas/ContentLayer/Screens/LegendstoneMenu/RecoveredLayout", "padding": 6}
		]
	},
	"battlemode": {"scene": "main_menu", "settle_frames": 2},
	"battle_pvp_duel_player": {
		"scene": "battle_scene",
		"scene_target": "battle_pvp_duel",
		"settle_frames": 6,
		"use_pvp_duel_preview": true,
		"options": {"duel_capture_state": "player_turn"},
		"focus_crops": [
			{"name": "duel_board", "rect": {"x": 28, "y": 328, "w": 584, "h": 600}},
			{"name": "duel_status", "rect": {"x": 20, "y": 72, "w": 600, "h": 240}}
		]
	},
	"battle_pvp_duel_ai_draw": {
		"scene": "battle_scene",
		"scene_target": "battle_pvp_duel",
		"settle_frames": 24,
		"use_pvp_duel_preview": true,
		"options": {"duel_capture_state": "ai_draw"},
		"warnings": ["Waits for the debug AI draw readiness hook, then holds the rival-turn path long enough for visual inspection."],
		"focus_crops": [
			{"name": "duel_board", "rect": {"x": 28, "y": 328, "w": 584, "h": 600}},
			{"name": "duel_status", "rect": {"x": 20, "y": 72, "w": 600, "h": 240}}
		]
	},
	"battle_pvp_duel_turn_transition": {
		"scene": "battle_scene",
		"scene_target": "battle_pvp_duel",
		"settle_frames": 10,
		"use_pvp_duel_preview": true,
		"options": {"duel_capture_state": "turn_transition"},
		"warnings": ["Holds the turn-change banner/tint and locked input state for visual inspection."],
		"focus_crops": [
			{"name": "duel_transition", "rect": {"x": 20, "y": 72, "w": 600, "h": 280}},
			{"name": "duel_board", "rect": {"x": 28, "y": 328, "w": 584, "h": 600}}
		]
	},
	"battle_pvp_duel_post_ai": {
		"scene": "battle_scene",
		"scene_target": "battle_pvp_duel",
		"settle_frames": 8,
		"use_pvp_duel_preview": true,
		"options": {"duel_capture_state": "post_ai_attack"},
		"focus_crops": [
			{"name": "duel_board", "rect": {"x": 28, "y": 328, "w": 584, "h": 600}},
			{"name": "duel_status", "rect": {"x": 20, "y": 72, "w": 600, "h": 240}}
		]
	},
	"battle_pvp_duel_rival_down": {
		"scene": "battle_scene",
		"scene_target": "battle_pvp_duel",
		"settle_frames": 12,
		"use_pvp_duel_preview": true,
		"options": {"duel_capture_state": "rival_down"},
		"warnings": ["Shows PvP-only rival slot death with team HP still available."],
		"focus_crops": [
			{"name": "rival_slots", "rect": {"x": 24, "y": 106, "w": 592, "h": 250}},
			{"name": "duel_status", "rect": {"x": 20, "y": 72, "w": 600, "h": 240}}
		]
	},
	"battle_pvp_duel_minimax": {
		"scene": "battle_scene",
		"scene_target": "battle_pvp_duel",
		"settle_frames": 24,
		"use_pvp_duel_preview": true,
		"options": {"duel_capture_state": "minimax"},
		"warnings": ["Shows the high-skill rival AI choosing a deeper special/cascade line instead of a weaker immediate match."],
		"focus_crops": [
			{"name": "duel_board", "rect": {"x": 28, "y": 328, "w": 584, "h": 600}},
			{"name": "duel_status", "rect": {"x": 20, "y": 72, "w": 600, "h": 240}}
		]
	},
	"battle_pvp_duel_victory": {
		"scene": "battle_scene",
		"scene_target": "battle_pvp_duel",
		"settle_frames": 6,
		"use_pvp_duel_preview": true,
		"options": {"duel_capture_state": "victory"},
		"focus_crops": [
			{"name": "duel_result", "rect": {"x": 72, "y": 96, "w": 496, "h": 260}}
		]
	},
	"battle_pvp_duel_defeat": {
		"scene": "battle_scene",
		"scene_target": "battle_pvp_duel",
		"settle_frames": 6,
		"use_pvp_duel_preview": true,
		"options": {"duel_capture_state": "defeat"},
		"focus_crops": [
			{"name": "duel_result", "rect": {"x": 72, "y": 96, "w": 496, "h": 260}}
		]
	},
	"daily": {
		"scene": "main_menu",
		"settle_frames": 3,
		"focus_crops": [
			{"name": "daily_root", "node_path": "Canvas/ContentLayer/Screens/DailyMenu/RecoveredLayout/Scroll/Content/DailyRoot", "padding": 8}
		]
	},
	"card_popup": {
		"scene": "main_menu",
		"settle_frames": 2,
		"focus_crops": [
			{"name": "card_popup", "node_path": "Canvas/OverlayLayer/CardInfoPopup", "padding": 10}
		]
	},
	"notice_detail": {
		"scene": "main_menu",
		"settle_frames": 2,
		"focus_crops": [
			{"name": "detail_view", "node_path": "Canvas/ContentLayer/Screens/NoticeMenu/RecoveredLayout/DetailView", "padding": 10}
		]
	},
	"summon_reveal": {
		"scene": "main_menu",
		"settle_frames": 4,
		"warnings": ["Uses a deterministic debug reward preview instead of a live summon purchase."],
		"focus_crops": [
			{"name": "summon_reveal", "node_path": "Canvas/OverlayLayer/SummonRevealOverlay", "padding": 10}
		]
	},
	"map_land": {
		"scene": "map_scene",
		"settle_frames": 2,
		"focus_crops": [
			{"name": "info_panel", "node_path": "InfoPanel", "padding": 8}
		]
	},
	"map_location_panel": {
		"scene": "map_scene",
		"settle_frames": 2,
		"warnings": ["Uses the first multi-location marker on the seeded land route."],
		"focus_crops": [
			{"name": "location_panel", "node_path": "Screen/AreaMissionPanel", "padding": 10}
		]
	},
	"map_dungeon_panel": {
		"scene": "map_scene",
		"settle_frames": 2,
		"warnings": ["Uses the first single-location marker on the seeded land route."],
		"focus_crops": [
			{"name": "dungeon_panel", "node_path": "Screen/AreaMissionPanel", "padding": 10}
		]
	},
	"map_land_brikeaz": {"scene": "map_scene", "scene_target": "map_land", "settle_frames": 2, "options": {"land_index": 0}, "focus_crops": [{"name": "info_panel", "node_path": "InfoPanel", "padding": 8}]},
	"map_land_lysis": {"scene": "map_scene", "scene_target": "map_land", "settle_frames": 2, "options": {"land_index": 1}, "focus_crops": [{"name": "info_panel", "node_path": "InfoPanel", "padding": 8}]},
	"map_land_trials": {"scene": "map_scene", "scene_target": "map_land", "settle_frames": 2, "options": {"land_index": 2}, "focus_crops": [{"name": "info_panel", "node_path": "InfoPanel", "padding": 8}]},
	"map_location_panel_brikeaz": {"scene": "map_scene", "scene_target": "map_location_panel", "settle_frames": 2, "options": {"land_index": 0}, "focus_crops": [{"name": "location_panel", "node_path": "Screen/AreaMissionPanel", "padding": 10}]},
	"map_location_panel_lysis": {"scene": "map_scene", "scene_target": "map_location_panel", "settle_frames": 2, "options": {"land_index": 1}, "focus_crops": [{"name": "location_panel", "node_path": "Screen/AreaMissionPanel", "padding": 10}]},
	"map_location_panel_trials": {"scene": "map_scene", "scene_target": "map_location_panel", "settle_frames": 2, "options": {"land_index": 2}, "focus_crops": [{"name": "location_panel", "node_path": "Screen/AreaMissionPanel", "padding": 10}]},
	"map_dungeon_panel_brikeaz": {"scene": "map_scene", "scene_target": "map_dungeon_panel", "settle_frames": 2, "options": {"land_index": 0}, "focus_crops": [{"name": "dungeon_panel", "node_path": "Screen/AreaMissionPanel", "padding": 10}]},
	"map_dungeon_panel_lysis": {"scene": "map_scene", "scene_target": "map_dungeon_panel", "settle_frames": 2, "options": {"land_index": 1}, "focus_crops": [{"name": "dungeon_panel", "node_path": "Screen/AreaMissionPanel", "padding": 10}]},
	"map_dungeon_panel_trials": {"scene": "map_scene", "scene_target": "map_dungeon_panel", "settle_frames": 2, "options": {"land_index": 2}, "focus_crops": [{"name": "dungeon_panel", "node_path": "Screen/AreaMissionPanel", "padding": 10}]},
	"quest_stage_legend_stone_preview": {
		"scene": "quest_stage",
		"settle_frames": 3,
		"options": {"land_id": "land1", "location_number": 3, "dungeon_index": 5, "stage_number": 6},
		"focus_crops": [
			{"name": "dungeon_card", "node_path": "Screen/DungeonCard", "padding": 10},
			{"name": "stage_rows", "node_path": "Screen/StageRows", "padding": 8}
		]
	},
	"quest_stage_legend_stone_claimed": {
		"scene": "quest_stage",
		"settle_frames": 3,
		"options": {"land_id": "land1", "location_number": 3, "dungeon_index": 5, "stage_number": 6},
		"focus_crops": [
			{"name": "dungeon_card", "node_path": "Screen/DungeonCard", "padding": 10},
			{"name": "stage_rows", "node_path": "Screen/StageRows", "padding": 8}
		]
	},
	"quest_stage_emblem_shard_preview": {
		"scene": "quest_stage",
		"settle_frames": 3,
		"options": {"land_id": "land1", "location_number": 2, "dungeon_index": 0, "stage_number": 6},
		"focus_crops": [
			{"name": "dungeon_card", "node_path": "Screen/DungeonCard", "padding": 10},
			{"name": "stage_rows", "node_path": "Screen/StageRows", "padding": 8}
		]
	},
	"quest_stage_emblem_shard_claimed": {
		"scene": "quest_stage",
		"settle_frames": 3,
		"options": {"land_id": "land1", "location_number": 2, "dungeon_index": 0, "stage_number": 6},
		"focus_crops": [
			{"name": "dungeon_card", "node_path": "Screen/DungeonCard", "padding": 10},
			{"name": "stage_rows", "node_path": "Screen/StageRows", "padding": 8}
		]
	},
	"battle_victory_legend_stone": {
		"scene": "chest_reward_reveal",
		"settle_frames": 2,
		"options": {
			"reward": {
				"grant_kind": "legend_stone",
				"stone_id": 1,
				"legend_stone_id": 1,
				"amount": 1,
				"label": "Spirit Stone 1",
				"source": "quest_milestone_boss",
				"unique": true,
				"icon_frame_set": "stone",
				"icon_frame_name": "stone_0.png"
			}
		},
		"focus_crops": [
			{"name": "reward_panel", "node_path": "RewardPanel", "padding": 16},
			{"name": "stone_reward", "rect": {"x": 142, "y": 242, "w": 356, "h": 456}}
		]
	},
	"battle_victory_emblem_shard": {
		"scene": "chest_reward_reveal",
		"settle_frames": 2,
		"options": {
			"reward": {
				"grant_kind": "emblem_shard",
				"amount": 1,
				"label": "Emblem Shard",
				"source": "campaign_recovered_emblem",
				"source_label": "Red Emblem",
				"icon_frame_set": "item_icon",
				"icon_frame_name": "rewardicon_emblem_0.png"
			}
		},
		"focus_crops": [
			{"name": "reward_panel", "node_path": "RewardPanel", "padding": 16},
			{"name": "emblem_reward", "rect": {"x": 142, "y": 242, "w": 356, "h": 456}}
		]
	},
	"battle_victory": {
		"scene": "battle_scene",
		"settle_frames": 2,
		"options": {"show_reward_card": true, "reward_card_catalog_id": 285, "variant": "full", "granted_reward_count": 3},
		"focus_crops": [
			{"name": "reward_summary", "rect": {"x": 116, "y": 356, "w": 408, "h": 232}},
			{"name": "reward_card", "rect": {"x": 182, "y": 112, "w": 276, "h": 292}}
		]
	},
	"battle_victory_repeat": {
		"scene": "battle_scene",
		"scene_target": "battle_victory",
		"settle_frames": 2,
		"options": {"exp": 240, "gold": 3600, "first_clear": false, "perfect_clear": false, "show_reward_card": false, "granted_reward_count": 2},
		"focus_crops": [
			{"name": "reward_summary", "rect": {"x": 116, "y": 356, "w": 408, "h": 232}}
		]
	},
	"battle_victory_treasure": {
		"scene": "battle_scene",
		"scene_target": "battle_victory",
		"settle_frames": 2,
		"options": {"exp": 760, "gold": 11800, "first_clear": false, "perfect_clear": true, "show_reward_card": true, "reward_card_catalog_id": 309, "variant": "card", "pending_treasure_count": 3, "opened_treasure_count": 1, "granted_reward_count": 4},
		"focus_crops": [
			{"name": "reward_summary", "rect": {"x": 116, "y": 356, "w": 408, "h": 232}},
			{"name": "reward_card", "rect": {"x": 182, "y": 112, "w": 276, "h": 292}}
		]
	},
	"battle_defeat": {
		"scene": "battle_scene",
		"settle_frames": 2,
		"focus_crops": [
			{"name": "result_banner", "rect": {"x": 108, "y": 108, "w": 424, "h": 190}}
		]
	},
	"battle_defeat_boss": {
		"scene": "battle_scene",
		"scene_target": "battle_defeat",
		"settle_frames": 2,
		"options": {"gold": 0, "exp": 0, "first_clear": false, "perfect_clear": false},
		"focus_crops": [
			{"name": "result_banner", "rect": {"x": 108, "y": 108, "w": 424, "h": 190}}
		]
	},
	"party_skill_popup": {
		"scene": "battle_scene",
		"settle_frames": 2,
		"use_party_skill_preview": true,
		"focus_crops": [
			{"name": "skill_popup", "node_path": "HudLayer/PartySkillPopupRoot/PartySkillPopupPanel", "padding": 10}
		]
	}
}

const PRESET_TARGETS := {
	"core_menus": [
		"main",
		"party",
		"cards_owned",
		"cards_owned_page2",
		"cards_collection",
		"cards_collection_page2",
		"cards_enchant_picker",
		"enchant",
		"equipment",
		"setinfo",
		"party_set_info",
		"card_popup_set_info",
		"evolve",
		"summon",
		"shop",
		"guild",
		"guild_upgrade_popup",
		"guild_war",
		"hellgate",
		"hellgate_reward_panel",
		"devil",
		"mission_daily",
		"mission_weekly",
		"mission_achievement",
		"notice",
		"myinfo",
		"option",
		"help",
		"faq",
		"randombox",
		"emblem",
		"legendstone",
		"more",
		"battlemode"
	],
	"menu_overlays": [
		"card_popup",
		"notice_detail",
		"summon_reveal",
		"guild_upgrade_popup"
	],
	"map_regions": [
		"map_land_brikeaz",
		"map_location_panel_brikeaz",
		"map_dungeon_panel_brikeaz",
		"map_land_lysis",
		"map_location_panel_lysis",
		"map_dungeon_panel_lysis",
		"map_land_trials",
		"map_location_panel_trials",
		"map_dungeon_panel_trials"
	],
	"battle_variants": [
		"battle_victory",
		"battle_victory_repeat",
		"battle_victory_treasure",
		"battle_defeat",
		"battle_defeat_boss",
		"party_skill_popup",
		"battle_pvp_duel_player",
		"battle_pvp_duel_turn_transition",
		"battle_pvp_duel_ai_draw",
		"battle_pvp_duel_post_ai",
		"battle_pvp_duel_rival_down",
		"battle_pvp_duel_minimax",
		"battle_pvp_duel_victory",
		"battle_pvp_duel_defeat"
	],
	"legend_stone_visual_qa": [
		"quest_stage_legend_stone_preview",
		"quest_stage_legend_stone_claimed",
		"battle_victory_legend_stone",
		"legendstone_fresh",
		"legendstone_owned_partial"
	],
	"emblem_reward_readiness": [
		"emblem_menu_fresh",
		"emblem_menu_shards_9",
		"emblem_menu_shards_ready",
		"quest_stage_emblem_shard_preview",
		"quest_stage_emblem_shard_claimed",
		"battle_victory_emblem_shard"
	],
	"hellgate_weekly_chest_claim": [
		"hellgate_weekly_chests_ready",
		"hellgate_weekly_chests_after_one_claim"
	],
	"timer_menus": [
		"guild",
		"guild_war",
		"guild_explorer",
		"guild_explorer_active_recon",
		"guild_explorer_active_rain",
		"guild_explorer_ready",
		"guild_explorer_depart_map",
		"guild_explorer_travel",
		"guild_explorer_event_water",
		"guild_explorer_event_fight",
		"guild_explorer_event_camp",
		"guild_explorer_weather_rain",
		"hellgate",
		"hellgate_reward_panel",
		"hellgate_chest_panel",
		"devil",
		"mission_daily",
		"mission_weekly",
		"mission_achievement",
		"battlemode"
	],
	"all_visual": [
		"main",
		"party",
		"cards_owned",
		"cards_owned_page2",
		"cards_collection",
		"cards_collection_page2",
		"cards_enchant_picker",
		"equipment",
		"setinfo",
		"party_set_info",
		"card_popup_set_info",
		"evolve",
		"summon",
		"shop",
		"guild",
		"guild_upgrade_popup",
		"guild_war",
		"guild_explorer",
		"guild_explorer_idle",
		"guild_explorer_active_recon",
		"guild_explorer_active_rain",
		"guild_explorer_ready",
		"guild_explorer_depart_map",
		"guild_explorer_travel",
		"guild_explorer_event_water",
		"guild_explorer_event_fight",
		"guild_explorer_event_camp",
		"guild_explorer_weather_rain",
		"hellgate",
		"hellgate_reward_panel",
		"hellgate_chest_panel",
		"mission_daily",
		"mission_weekly",
		"mission_achievement",
		"notice",
		"myinfo",
		"option",
		"help",
		"faq",
		"randombox",
		"emblem",
		"legendstone",
		"more",
		"battlemode",
		"card_popup",
		"notice_detail",
		"summon_reveal",
		"map_land_brikeaz",
		"map_location_panel_brikeaz",
		"map_dungeon_panel_brikeaz",
		"map_land_lysis",
		"map_location_panel_lysis",
		"map_dungeon_panel_lysis",
		"map_land_trials",
		"map_location_panel_trials",
		"map_dungeon_panel_trials",
		"battle_victory",
		"battle_victory_repeat",
		"battle_victory_treasure",
		"battle_defeat",
		"battle_defeat_boss",
		"party_skill_popup",
		"battle_pvp_duel_player",
		"battle_pvp_duel_turn_transition",
		"battle_pvp_duel_ai_draw",
		"battle_pvp_duel_post_ai",
		"battle_pvp_duel_rival_down",
		"battle_pvp_duel_minimax",
		"battle_pvp_duel_victory",
		"battle_pvp_duel_defeat"
	]
}

var _mode := "capture"
var _target := ""
var _preset := DEFAULT_PRESET
var _profile := DEFAULT_PROFILE_MODE
var _out_override := ""
var _baseline_path := ""
var _run_id := ""
var _output_root := ""
var _entries: Array = []
var _captured_images: Array = []
var _errors: Array[String] = []
var _regression_entries: Array = []
var _baseline_lookup: Dictionary = {}
var _state: Node = null
var _active_scene: Node = null
var _current_target_id := ""
var _current_scene_target_id := ""
var _capture_counts: Dictionary = {}
var _preset_explicit := false
var _inspect_targets: Array = []
var _inspect_target_index := 0
var _inspect_active := false
var _inspect_action_queue: Array = []
var _inspect_overlay: CanvasLayer = null
var _inspect_label: Label = null


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if not _parse_args():
		_fail("Invalid capture arguments.")
		await _finish(1)
		return
	_configure_window()
	_state = _get_or_create_game_state()
	await _wait_frames(2)
	if not await _prepare_profile(_state):
		_fail("Unable to prepare the requested capture profile.")
		await _finish(1)
		return
	_output_root = _resolve_output_root()
	if not _ensure_directory(_output_root):
		_fail("Unable to create output directory: %s" % _output_root)
		await _finish(1)
		return
	if _mode == "regress" and not _load_baseline_lookup():
		_fail("Unable to resolve the requested regression baseline.")
		await _finish(1)
		return
	var targets := _resolved_targets()
	if targets.is_empty():
		_fail("No capture targets were resolved.")
		await _finish(1)
		return
	if _mode == "inspect":
		_inspect_targets = targets.duplicate(true)
		_inspect_target_index = _resolve_inspect_start_index(_inspect_targets)
		if not await _open_target_scene(str(_inspect_targets[_inspect_target_index])):
			await _finish(1)
			return
		if not await _capture_active_target("initial"):
			await _finish(1)
			return
		_setup_inspect_overlay()
		_update_inspect_overlay("Initial capture saved.")
		root.title = "Menu Capture Inspect - %s" % _current_target_id
		await _inspect_loop()
	else:
		for target_id_variant in targets:
			if not await _capture_target_once(str(target_id_variant)):
				await _finish(1)
				return
	if _mode == "batch":
		var contact_sheet_path := _path_join(_output_root, "contact_sheet.png")
		if not _write_contact_sheet(contact_sheet_path):
			_fail("Unable to write batch contact sheet.")
			await _finish(1)
			return
	if _mode == "regress":
		var regression_report_path := _path_join(_output_root, "regression_report.json")
		if not _write_json_file(regression_report_path, _build_regression_report()):
			_fail("Unable to write regression report.")
			await _finish(1)
			return
	var index_path := _path_join(_output_root, "index.json")
	var index_payload := _build_index_payload()
	if not _write_json_file(index_path, index_payload):
		_fail("Unable to write index manifest.")
		await _finish(1)
		return
	print(JSON.stringify({
		"ok": true,
		"mode": _mode,
		"targets": targets,
		"index_path": index_path,
		"output_root": _output_root
	}, "\t"))
	await _finish(0)


func _parse_args() -> bool:
	_run_id = "capture_%d_%d" % [int(Time.get_unix_time_from_system()), Time.get_ticks_msec()]
	var args := OS.get_cmdline_user_args()
	var index := 0
	while index < args.size():
		var arg := str(args[index]).strip_edges()
		match arg:
			"--mode":
				index += 1
				if index >= args.size():
					return false
				_mode = str(args[index]).strip_edges().to_lower()
			"--target":
				index += 1
				if index >= args.size():
					return false
				_target = str(args[index]).strip_edges().to_lower()
			"--preset":
				index += 1
				if index >= args.size():
					return false
				_preset = str(args[index]).strip_edges().to_lower()
				_preset_explicit = true
			"--out":
				index += 1
				if index >= args.size():
					return false
				_out_override = str(args[index]).strip_edges()
			"--profile":
				index += 1
				if index >= args.size():
					return false
				_profile = str(args[index]).strip_edges().to_lower()
			"--baseline":
				index += 1
				if index >= args.size():
					return false
				_baseline_path = str(args[index]).strip_edges()
			_:
				return false
		index += 1
	if not SUPPORTED_MODES.has(_mode):
		return false
	if not SUPPORTED_PROFILES.has(_profile):
		return false
	if _target != "" and not TARGET_REGISTRY.has(_target):
		return false
	if _preset_explicit and not PRESET_TARGETS.has(_preset):
		return false
	match _mode:
		"capture":
			return _target != ""
		"inspect":
			if _target == "" and not _preset_explicit:
				_preset = DEFAULT_INSPECT_PRESET
				_preset_explicit = true
			return _target != "" or (_preset_explicit and PRESET_TARGETS.has(_preset))
		"batch":
			if not _preset_explicit:
				_preset = DEFAULT_PRESET
			return PRESET_TARGETS.has(_preset)
		"regress":
			if _baseline_path == "":
				return false
			if _preset_explicit:
				return PRESET_TARGETS.has(_preset)
			return _target != ""
	return false


func _resolved_targets() -> Array:
	match _mode:
		"batch":
			return (PRESET_TARGETS.get(_preset, []) as Array).duplicate(true)
		"inspect":
			var inspect_preset := _preset if _preset_explicit else DEFAULT_INSPECT_PRESET
			var targets: Array = (PRESET_TARGETS.get(inspect_preset, PRESET_TARGETS.get(DEFAULT_INSPECT_PRESET, [])) as Array).duplicate(true)
			if _target != "" and not targets.has(_target):
				targets.insert(0, _target)
			return targets
		"regress":
			if _preset_explicit:
				return (PRESET_TARGETS.get(_preset, []) as Array).duplicate(true)
			return [_target]
		_:
			return [_target]


func _resolve_inspect_start_index(targets: Array) -> int:
	if _target == "":
		return 0
	var found_index := targets.find(_target)
	return maxi(found_index, 0)


func _configure_window() -> void:
	var size := Vector2i(VIEWPORT_WIDTH, VIEWPORT_HEIGHT)
	DisplayServer.window_set_size(size)
	root.size = size
	root.title = "Menu Capture Runner"


func _get_or_create_game_state() -> Node:
	var existing := root.get_node_or_null("GameState")
	if existing != null:
		existing.set_meta("codex_disable_persistence", true)
		return existing
	var state := GameStateScript.new()
	state.name = "GameState"
	state.set_meta("codex_disable_persistence", true)
	root.add_child(state)
	return state


func _prepare_profile(state: Node) -> bool:
	if state == null:
		return false
	state.set_meta("codex_disable_persistence", true)
	if state.has_method("reset_session_from_seed"):
		state.call("reset_session_from_seed")
	await _wait_frames(1)
	if state.has_method("complete_profile_setup"):
		state.call("complete_profile_setup", "Codex QA", "res://ref/sprites/qb_t_288.png")
	if state.has_method("set_debug_tools_enabled"):
		state.call("set_debug_tools_enabled", true)
	if state.has_method("refresh_time_gated_profile_state"):
		state.call("refresh_time_gated_profile_state", false, false)
	_apply_midgame_profile(state)
	match _profile:
		"seeded", "midgame":
			pass
		"early_game":
			_apply_early_game_profile(state)
		"endgame":
			_apply_endgame_profile(state)
		"guild_reward_ready":
			_apply_guild_reward_ready_profile(state)
		"hellgate_reward_ready":
			_apply_hellgate_reward_ready_profile(state)
		"inventory_full":
			_apply_inventory_full_profile(state)
		"low_currency":
			_apply_low_currency_profile(state)
		_:
			return false
	_finalize_profile_state(state)
	return true


func _apply_midgame_profile(state: Node) -> void:
	var profile := _player_profile_copy(state)
	profile["username"] = "Codex QA"
	profile["level"] = 8
	profile["exp"] = 1840
	profile["exp_to_next"] = 2600
	profile["gold"] = 888888
	profile["gems"] = 6666
	profile["wine"] = 24
	profile["daily_key_cap"] = maxi(int(profile.get("daily_key_cap", 3)), 6)
	profile["daily_key"] = maxi(int(profile.get("daily_key", 0)), int(profile["daily_key_cap"]))
	profile["battle_wine"] = 14
	profile["hell_wine"] = 12
	profile["spirit_stone"] = 260
	profile["battle_coin"] = 4200
	profile["attendance_tickets"] = 36
	profile["safe_count"] = 7
	profile["random_box"] = 18
	profile["super_random_box"] = 6
	profile["gold_ticket"] = 8
	profile["platinum_ticket"] = 5
	profile["item_ticket"] = 6
	profile["battle_wins"] = 62
	profile["battle_losses"] = 18
	profile["shop_free_claimed"] = false
	profile["profile_setup_complete"] = true
	profile["debug_tools_enabled"] = true
	state.set("player_profile", profile)
	_add_catalog_cards(state, [117, 117, 285, 285, 17, 17, 309, 309, 85, 89, 81, 101])
	_trim_owned_equipment(state, 18)
	if state.has_method("auto_fill_battle_party"):
		state.call("auto_fill_battle_party")
	if state.has_method("auto_fill_hellgate_party"):
		state.call("auto_fill_hellgate_party")
	if state.has_method("auto_fill_guild_party"):
		state.call("auto_fill_guild_party")
	if state.has_method("auto_fill_guild_explorer_party"):
		state.call("auto_fill_guild_explorer_party")
	_register_events(state, [
		{"key": "quest_battle_clear", "amount": 6},
		{"key": "battle_mode_clear", "amount": 4, "metadata": {"victory": true}},
		{"key": "hellgate_clear", "amount": 3, "metadata": {"gate_index": 1}},
		{"key": "enchant_card", "amount": 8},
		{"key": "evolve_card", "amount": 2},
		{"key": "summon_card", "amount": 14}
	])


func _apply_early_game_profile(state: Node) -> void:
	var profile := _player_profile_copy(state)
	profile["level"] = 4
	profile["exp"] = 36
	profile["exp_to_next"] = 180
	profile["gold"] = 12500
	profile["gems"] = 40
	profile["wine"] = 4
	profile["daily_key_cap"] = 3
	profile["daily_key"] = 2
	profile["battle_wine"] = 2
	profile["hell_wine"] = 1
	profile["spirit_stone"] = 124
	profile["battle_coin"] = 96
	profile["attendance_tickets"] = 4
	profile["safe_count"] = 1
	profile["random_box"] = 2
	profile["super_random_box"] = 0
	profile["gold_ticket"] = 1
	profile["platinum_ticket"] = 0
	profile["item_ticket"] = 1
	profile["battle_wins"] = 3
	profile["battle_losses"] = 1
	state.set("player_profile", profile)
	_trim_owned_equipment(state, 6)
	_apply_hellgate_profile_state(state, {"selected_gate": 0, "selected_chest": 0})
	_apply_hellgate_reward_state(state, {"daily_participation_count": 0, "daily_claimed": false, "weekly_clears": 0, "weekly_claimed": false, "max_gate_index": 0})
	_apply_guild_profile_state(state, {
		"guild": {"level": 2, "contribution": 60, "exp": 1600, "exp_max": 6000},
		"upgrades": {"expedition": 0, "war": 0, "logistics": 0, "guild_monster": 0},
		"war": {"reward_claimed": false},
		"attendance_claimed": false
	})


func _apply_endgame_profile(state: Node) -> void:
	var profile := _player_profile_copy(state)
	profile["level"] = 20
	profile["exp"] = 128000
	profile["exp_to_next"] = 152000
	profile["gold"] = 9876543
	profile["gems"] = 22222
	profile["wine"] = 64
	profile["daily_key_cap"] = 9
	profile["daily_key"] = 9
	profile["battle_wine"] = 28
	profile["hell_wine"] = 18
	profile["spirit_stone"] = 920
	profile["battle_coin"] = 18800
	profile["attendance_tickets"] = 72
	profile["safe_count"] = 18
	profile["random_box"] = 42
	profile["super_random_box"] = 14
	profile["gold_ticket"] = 19
	profile["platinum_ticket"] = 12
	profile["item_ticket"] = 16
	profile["battle_wins"] = 612
	profile["battle_losses"] = 94
	state.set("player_profile", profile)
	_add_catalog_cards(state, [117, 117, 285, 285, 17, 17, 309, 309, 85, 89, 81, 101, 117, 285, 309, 85, 89, 81, 101, 17])
	_fill_owned_equipment_to(state, 120)
	if state.has_method("auto_fill_battle_party"):
		state.call("auto_fill_battle_party")
	_apply_hellgate_profile_state(state, {"selected_gate": 3, "selected_chest": 3})
	_apply_hellgate_reward_state(state, {"daily_participation_count": 2, "daily_claimed": false, "weekly_clears": 26, "weekly_claimed": false, "max_gate_index": 3})
	_apply_guild_profile_state(state, {
		"guild": {"level": 14, "contribution": 1680, "exp": 18200, "exp_max": 22000},
		"upgrades": {"expedition": 3, "war": 3, "logistics": 3, "guild_monster": 2},
		"war": {"reward_claimed": false},
		"attendance_claimed": false
	})
	_register_events(state, [
		{"key": "quest_battle_clear", "amount": 140},
		{"key": "battle_mode_clear", "amount": 72, "metadata": {"victory": true}},
		{"key": "hellgate_clear", "amount": 28, "metadata": {"gate_index": 3}},
		{"key": "enchant_card", "amount": 64},
		{"key": "evolve_card", "amount": 18},
		{"key": "summon_card", "amount": 180}
	])


func _apply_guild_reward_ready_profile(state: Node) -> void:
	var profile := _player_profile_copy(state)
	profile["gold"] = 640000
	profile["battle_coin"] = 9800
	state.set("player_profile", profile)
	_apply_guild_profile_state(state, {
		"guild": {"level": 12, "contribution": 1280, "exp": 14600, "exp_max": 20000},
		"upgrades": {"expedition": 2, "war": 3, "logistics": 2, "guild_monster": 1},
		"war": {"reward_claimed": false},
		"selected_tab": 2,
		"attendance_claimed": false
	})


func _apply_hellgate_reward_ready_profile(state: Node) -> void:
	var profile := _player_profile_copy(state)
	profile["hell_wine"] = 14
	state.set("player_profile", profile)
	_apply_hellgate_profile_state(state, {"selected_gate": 3, "selected_chest": 3})
	_apply_hellgate_reward_state(state, {"daily_participation_count": 2, "daily_claimed": false, "weekly_clears": 24, "weekly_claimed": false, "weekly_claimed_chests": {}, "max_gate_index": 3})


func _apply_inventory_full_profile(state: Node) -> void:
	var profile := _player_profile_copy(state)
	profile["gold"] = 154000
	profile["gems"] = 220
	state.set("player_profile", profile)
	_fill_owned_equipment_to(state, 120)


func _apply_low_currency_profile(state: Node) -> void:
	var profile := _player_profile_copy(state)
	profile["gold"] = 11800
	profile["gems"] = 12
	profile["wine"] = 1
	profile["daily_key"] = 0
	profile["battle_wine"] = 1
	profile["hell_wine"] = 0
	profile["spirit_stone"] = 122
	profile["battle_coin"] = 28
	profile["attendance_tickets"] = 1
	profile["safe_count"] = 0
	profile["random_box"] = 0
	profile["super_random_box"] = 0
	profile["gold_ticket"] = 0
	profile["platinum_ticket"] = 0
	profile["item_ticket"] = 0
	state.set("player_profile", profile)
	_trim_owned_equipment(state, 8)


func _finalize_profile_state(state: Node) -> void:
	if state.has_method("_refresh_equipment_profile_counts"):
		state.call("_refresh_equipment_profile_counts")
	var profile := _player_profile_copy(state)
	profile["profile_setup_complete"] = true
	profile["debug_tools_enabled"] = true
	state.set("player_profile", profile)


func _add_catalog_cards(state: Node, catalog_ids: Array) -> void:
	if not state.has_method("add_owned_card_from_catalog_id"):
		return
	for catalog_id_variant in catalog_ids:
		state.call("add_owned_card_from_catalog_id", int(catalog_id_variant))


func _register_events(state: Node, events: Array) -> void:
	if not state.has_method("register_system_event"):
		return
	for event_spec_variant in events:
		if not (event_spec_variant is Dictionary):
			continue
		var event_spec := event_spec_variant as Dictionary
		state.call(
			"register_system_event",
			str(event_spec.get("key", "")),
			int(event_spec.get("amount", 1)),
			event_spec.get("metadata", {})
		)


func _player_profile_copy(state: Node) -> Dictionary:
	var profile_value: Variant = state.get("player_profile")
	return (profile_value as Dictionary).duplicate(true) if profile_value is Dictionary else {}


func _guild_state_copy(state: Node) -> Dictionary:
	var guild_value: Variant = state.get("guild_state")
	return (guild_value as Dictionary).duplicate(true) if guild_value is Dictionary else {}


func _hellgate_state_copy(state: Node) -> Dictionary:
	var hellgate_value: Variant = state.get("hellgate_state")
	return (hellgate_value as Dictionary).duplicate(true) if hellgate_value is Dictionary else {}


func _trim_owned_equipment(state: Node, desired_count: int) -> void:
	var inventory_value: Variant = state.get("owned_equipment")
	if not (inventory_value is Array):
		return
	var inventory: Array = (inventory_value as Array).duplicate(true)
	var trimmed: Array = []
	for index in range(mini(desired_count, inventory.size())):
		var entry_variant = inventory[index]
		if not (entry_variant is Dictionary):
			continue
		var entry := (entry_variant as Dictionary).duplicate(true)
		entry["uid"] = trimmed.size() + 1
		trimmed.append(entry)
	state.set("owned_equipment", trimmed)


func _fill_owned_equipment_to(state: Node, desired_count: int) -> void:
	var inventory_value: Variant = state.get("owned_equipment")
	if not (inventory_value is Array):
		return
	var inventory: Array = (inventory_value as Array).duplicate(true)
	if inventory.is_empty():
		if state.has_method("_seed_owned_equipment_inventory"):
			var seeded_value: Variant = state.call("_seed_owned_equipment_inventory")
			if seeded_value is Array:
				inventory = (seeded_value as Array).duplicate(true)
	if inventory.is_empty():
		return
	var filled: Array = []
	for entry_variant in inventory:
		if entry_variant is Dictionary:
			filled.append((entry_variant as Dictionary).duplicate(true))
	while filled.size() < desired_count:
		var source_entry := filled[filled.size() % max(filled.size(), 1)] as Dictionary
		filled.append({
			"uid": filled.size() + 1,
			"item_id": int(source_entry.get("item_id", 0))
		})
	for index in range(filled.size()):
		if filled[index] is Dictionary:
			(filled[index] as Dictionary)["uid"] = index + 1
	state.set("owned_equipment", filled)


func _apply_hellgate_profile_state(state: Node, patch: Dictionary) -> void:
	var hellgate_state := _hellgate_state_copy(state)
	for key_variant in patch.keys():
		hellgate_state[str(key_variant)] = patch[key_variant]
	state.set("hellgate_state", hellgate_state)


func _apply_hellgate_reward_state(state: Node, patch: Dictionary) -> void:
	var profile := _player_profile_copy(state)
	var reward_state: Dictionary = (profile.get("hellgate_reward_state", {}) as Dictionary).duplicate(true) if profile.get("hellgate_reward_state", {}) is Dictionary else {}
	for key_variant in patch.keys():
		reward_state[str(key_variant)] = patch[key_variant]
	profile["hellgate_reward_state"] = reward_state
	state.set("player_profile", profile)


func _apply_guild_profile_state(state: Node, patch: Dictionary) -> void:
	var guild_state := _guild_state_copy(state)
	var guild_patch: Variant = patch.get("guild", {})
	if guild_patch is Dictionary:
		var guild_info := (guild_state.get("guild", {}) as Dictionary).duplicate(true) if guild_state.get("guild", {}) is Dictionary else {}
		for key_variant in (guild_patch as Dictionary).keys():
			guild_info[str(key_variant)] = (guild_patch as Dictionary)[key_variant]
		guild_state["guild"] = guild_info
	var upgrades_patch: Variant = patch.get("upgrades", {})
	if upgrades_patch is Dictionary:
		var upgrades := (guild_state.get("upgrades", {}) as Dictionary).duplicate(true) if guild_state.get("upgrades", {}) is Dictionary else {}
		for key_variant in (upgrades_patch as Dictionary).keys():
			upgrades[str(key_variant)] = (upgrades_patch as Dictionary)[key_variant]
		guild_state["upgrades"] = upgrades
	var war_patch: Variant = patch.get("war", {})
	if war_patch is Dictionary:
		var war_info := (guild_state.get("war", {}) as Dictionary).duplicate(true) if guild_state.get("war", {}) is Dictionary else {}
		for key_variant in (war_patch as Dictionary).keys():
			war_info[str(key_variant)] = (war_patch as Dictionary)[key_variant]
		guild_state["war"] = war_info
	if patch.has("attendance_claimed"):
		guild_state["attendance_claimed"] = _as_bool(patch.get("attendance_claimed", false))
	if patch.has("selected_tab"):
		guild_state["selected_tab"] = int(patch.get("selected_tab", 0))
	state.set("guild_state", guild_state)


func _capture_array_copy(value: Variant) -> Array:
	return (value as Array).duplicate(true) if value is Array else []


func _capture_dictionary_copy(value: Variant) -> Dictionary:
	return (value as Dictionary).duplicate(true) if value is Dictionary else {}


func _prepare_target_specific_state(target_id: String) -> void:
	if _state == null:
		return
	match target_id:
		"emblem_menu_fresh":
			_prepare_emblem_shard_capture_profile(_state, 0)
		"emblem_menu_shards_9":
			_prepare_emblem_shard_capture_profile(_state, 9)
		"emblem_menu_shards_ready":
			_prepare_emblem_shard_capture_profile(_state, 10)
		"quest_stage_emblem_shard_preview":
			_prepare_emblem_shard_capture_profile(_state, 0)
		"quest_stage_emblem_shard_claimed":
			_prepare_emblem_shard_capture_profile(_state, 1)
			_mark_capture_stage_cleared(_state, "land1_loc2_dun1_stage6")
		"cards_evolve_pip_counts":
			_prepare_evolve_pip_count_capture_profile(_state)
		"legendstone_fresh", "quest_stage_legend_stone_preview":
			_prepare_legend_stone_capture_profile(_state, false)
		"legendstone_owned_partial":
			_prepare_legend_stone_capture_profile(_state, true)
		"quest_stage_legend_stone_claimed":
			_prepare_legend_stone_claimed_capture_profile(_state)
		"hellgate_weekly_chests_ready":
			_prepare_hellgate_weekly_chest_capture_state(_state, {}, 0)
		"hellgate_weekly_chests_after_one_claim":
			_prepare_hellgate_weekly_chest_capture_state(_state, {"0": true}, 1)
		"guild_explorer", "guild_explorer_idle":
			_prepare_guild_explorer_idle_capture_state(_state, 0)
		"guild_explorer_active_recon":
			_prepare_guild_explorer_active_capture_state(_state, 0, 0.28, false)
		"guild_explorer_active_rain":
			_prepare_guild_explorer_active_capture_state(_state, 3, 0.56, false)
		"guild_explorer_ready":
			_prepare_guild_explorer_active_capture_state(_state, 2, 1.0, true)
		"guild_explorer_depart_map":
			_prepare_guild_explorer_active_capture_state(_state, 0, 0.05, false)
		"guild_explorer_travel":
			_prepare_guild_explorer_active_capture_state(_state, 0, 0.28, false)
		"guild_explorer_event_water":
			_prepare_guild_explorer_active_capture_state(_state, 1, 0.56, false)
		"guild_explorer_event_fight":
			_prepare_guild_explorer_active_capture_state(_state, 3, 0.56, false)
		"guild_explorer_event_camp":
			_prepare_guild_explorer_active_capture_state(_state, 2, 0.56, false)
		"guild_explorer_weather_rain":
			_prepare_guild_explorer_active_capture_state(_state, 3, 0.60, false)
		_:
			return


func _prepare_legend_stone_capture_profile(state: Node, partial_owned: bool) -> void:
	var profile := _player_profile_copy(state)
	profile["spirit_stone"] = 0
	profile["legend_selected_stone"] = 1
	if partial_owned:
		profile["legend_inventory"] = [2, 1, 1, 0, 2, 1, 0, 1, 1, 0, 1, 0]
		profile["legend_slots"] = [1, 5, 9, 0]
	else:
		profile["legend_inventory"] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
		profile["legend_slots"] = [0, 0, 0, 0]
	state.set("player_profile", profile)


func _prepare_emblem_shard_capture_profile(state: Node, shard_count: int) -> void:
	var profile := _player_profile_copy(state)
	profile["emblem_shard"] = maxi(shard_count, 0)
	profile["gold_ticket"] = 1
	profile["platinum_ticket"] = 1
	profile["emblem_locks"] = 2
	profile["selected_emblem"] = 0
	profile["emblem_levels"] = [1, 1, 1, 1, 1, 1]
	profile["emblem_locked_slots"] = [false, true, false, false, false, false]
	state.set("player_profile", profile)


func _prepare_evolve_pip_count_capture_profile(state: Node) -> void:
	if state == null or not is_instance_valid(state):
		return
	state.set("owned_cards", [])
	state.set("active_party", [null, null, null, null])
	state.set("hellgate_party", [null, null, null, null])
	state.set("guild_party", [null, null, null, null])
	state.set("guild_explorer_party", [null, null, null, null])
	_add_catalog_cards(state, [237, 238, 239, 240, 605, 606, 607, 378, 379, 380, 381, 113])


func _mark_capture_stage_cleared(state: Node, stage_id: String) -> void:
	var clean_stage_id := stage_id.strip_edges()
	if clean_stage_id.is_empty():
		return
	var quest_progress: Dictionary = _capture_dictionary_copy(state.get("quest_progress"))
	var cleared: Array = _capture_array_copy(quest_progress.get("cleared_stage_ids", []))
	if not cleared.has(clean_stage_id):
		cleared.append(clean_stage_id)
	quest_progress["cleared_stage_ids"] = cleared
	state.set("quest_progress", quest_progress)


func _prepare_legend_stone_claimed_capture_profile(state: Node) -> void:
	_prepare_legend_stone_capture_profile(state, false)
	var profile := _player_profile_copy(state)
	profile["legend_inventory"] = [1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	profile["legend_slots"] = [0, 0, 0, 0]
	state.set("player_profile", profile)


func _prepare_hellgate_weekly_chest_capture_state(state: Node, claimed_chests: Dictionary, selected_chest: int) -> void:
	if state.has_method("refresh_time_gated_profile_state"):
		state.call("refresh_time_gated_profile_state", false, false)
	_apply_hellgate_profile_state(state, {"selected_gate": 3, "selected_chest": clampi(selected_chest, 0, 3)})
	var profile := _player_profile_copy(state)
	profile["hell_wine"] = maxi(int(profile.get("hell_wine", 0)), 14)
	var reward_state: Dictionary = _capture_dictionary_copy(profile.get("hellgate_reward_state", {}))
	reward_state["daily_participation_count"] = 2
	reward_state["daily_claimed"] = false
	reward_state["weekly_clears"] = 9
	reward_state["weekly_claimed_chests"] = claimed_chests.duplicate(true)
	reward_state["weekly_claimed"] = claimed_chests.size() >= 4
	reward_state["max_gate_index"] = 3
	profile["hellgate_reward_state"] = reward_state
	state.set("player_profile", profile)


func _prepare_guild_explorer_idle_capture_state(state: Node, selected_mission: int) -> void:
	if state.has_method("auto_fill_guild_explorer_party"):
		state.call("auto_fill_guild_explorer_party")
	var guild_state := _guild_state_copy(state)
	guild_state["selected_tab"] = 3
	var upgrades := _capture_dictionary_copy(guild_state.get("upgrades", {}))
	upgrades["expedition"] = maxi(int(upgrades.get("expedition", 0)), 3)
	guild_state["upgrades"] = upgrades
	var explorer := _capture_dictionary_copy(guild_state.get("explorer", {}))
	explorer["selected_slot"] = 0
	explorer["selected_mission"] = selected_mission
	explorer["slots"] = [
		{"selected_mission": selected_mission, "active": false},
		{"selected_mission": 1, "active": false},
	]
	guild_state["explorer"] = explorer
	state.set("guild_state", guild_state)


func _prepare_guild_explorer_active_capture_state(state: Node, mission_index: int, progress: float, ready: bool) -> void:
	_prepare_guild_explorer_idle_capture_state(state, mission_index)
	if state.has_method("set_guild_explorer_selected_mission"):
		state.call("set_guild_explorer_selected_mission", mission_index, 0)
	var snapshot_value: Variant = state.call("get_guild_explorer_snapshot") if state.has_method("get_guild_explorer_snapshot") else {}
	var snapshot := _capture_dictionary_copy(snapshot_value)
	var missions := _capture_array_copy(snapshot.get("missions", []))
	if missions.is_empty():
		return
	var clamped_mission := clampi(mission_index, 0, missions.size() - 1)
	var mission := _capture_dictionary_copy(missions[clamped_mission])
	var now_unix := int(Time.get_unix_time_from_system())
	var duration := maxi(int(mission.get("duration_seconds", 3600)), 60)
	var elapsed := duration if ready else clampi(int(round(float(duration) * clampf(progress, 0.0, 0.98))), 0, duration - 1)
	var started_at := maxi(now_unix - elapsed, 0)
	var ready_at := now_unix - 1 if ready else started_at + duration
	var guild_state := _guild_state_copy(state)
	guild_state["selected_tab"] = 3
	var explorer := _capture_dictionary_copy(guild_state.get("explorer", {}))
	var slots := _capture_array_copy(explorer.get("slots", []))
	while slots.size() < 2:
		slots.append({})
	var slot := _capture_dictionary_copy(slots[0])
	slot["selected_mission"] = clamped_mission
	slot["active"] = true
	slot["mission_id"] = str(mission.get("id", ""))
	slot["started_at"] = started_at
	slot["ready_at"] = ready_at
	slot["resolved_reward_rows"] = _capture_array_copy(mission.get("reward_rows", []))
	slot["resolved_base_reward_rows"] = _capture_array_copy(mission.get("base_reward_rows", []))
	slot["resolved_bonus_reward_rows"] = _capture_array_copy(mission.get("bonus_reward_rows", []))
	slot["resolved_hours"] = float(mission.get("hours", 1.0))
	slot["resolved_duration_seconds"] = duration
	slot["resolved_force_requirement"] = int(mission.get("force_requirement", 0))
	slot["resolved_title"] = str(mission.get("title", "MISSION"))
	slot["resolved_tier"] = str(mission.get("tier", ""))
	slot["resolved_tag"] = str(mission.get("tag", ""))
	slot["resolved_description"] = str(mission.get("description", ""))
	slot["resolved_bonus_text"] = str(mission.get("bonus_text", ""))
	slot["effective_force_at_dispatch"] = int(snapshot.get("effective_party_force", snapshot.get("party_force", 0)))
	slot["locked_party_ids"] = _capture_array_copy(state.call("_social_party_ids", state.get("guild_explorer_party")) if state.has_method("_social_party_ids") else [])
	slot["resolved_bonus_haul"] = _capture_dictionary_copy(mission.get("bonus_haul", {}))
	slots[0] = slot
	explorer["slots"] = slots
	explorer["selected_slot"] = 0
	explorer["selected_mission"] = clamped_mission
	guild_state["explorer"] = explorer
	state.set("guild_state", guild_state)


func _capture_target_once(target_id: String) -> bool:
	if not await _open_target_scene(target_id):
		return false
	if not await _capture_active_target("primary"):
		await _release_active_scene()
		return false
	await _release_active_scene()
	return true


func _open_target_scene(target_id: String) -> bool:
	var route: Dictionary = TARGET_REGISTRY.get(target_id, {})
	if route.is_empty():
		_fail("Unknown visual target: %s" % target_id)
		return false
	await _release_active_scene()
	_prepare_target_specific_state(target_id)
	var scene := _instantiate_scene_for_target(target_id, route)
	if scene == null:
		_fail("Unable to instantiate scene for %s." % target_id)
		return false
	root.add_child(scene)
	_active_scene = scene
	_current_target_id = target_id
	_current_scene_target_id = str(route.get("scene_target", target_id)).strip_edges()
	if _current_scene_target_id.is_empty():
		_current_scene_target_id = target_id
	await _wait_frames(INITIAL_SCENE_FRAMES)
	if not scene.has_method("debug_open_visual_target"):
		_fail("Scene for %s does not expose debug_open_visual_target." % target_id)
		return false
	if not _as_bool(scene.call("debug_open_visual_target", _current_scene_target_id, route.get("options", {}))):
		_fail("Scene rejected target open request: %s." % target_id)
		return false
	await _apply_main_menu_capture_options(scene, route)
	if not _opened_expected_debug_state(scene, route):
		return false
	var settle_frames := int(route.get("settle_frames", 2))
	if not await _wait_for_target_ready(scene, _current_scene_target_id, settle_frames):
		_fail("Timed out waiting for target readiness: %s." % target_id)
		return false
	return true


func _opened_expected_debug_state(scene: Node, route: Dictionary) -> bool:
	var options: Dictionary = route.get("options", {}) if route.get("options", {}) is Dictionary else {}
	var expected_duel_state := str(options.get("duel_capture_state", "")).strip_edges().to_lower()
	if expected_duel_state == "":
		return true
	var actual_variant: Variant = scene.get("pvp_duel_debug_capture_state")
	if not (actual_variant is String):
		_fail("Scene does not expose pvp_duel_debug_capture_state for %s." % _current_target_id)
		return false
	var actual_duel_state := str(actual_variant).strip_edges().to_lower()
	if actual_duel_state != expected_duel_state:
		_fail("Scene opened %s as PvP duel state %s instead of %s." % [_current_target_id, actual_duel_state, expected_duel_state])
		return false
	return true


func _apply_main_menu_capture_options(scene: Node, route: Dictionary) -> void:
	if scene == null or not is_instance_valid(scene):
		return
	if str(route.get("scene", "")).strip_edges() != "main_menu":
		return
	var options: Dictionary = route.get("options", {}) if route.get("options", {}) is Dictionary else {}
	if options.has("ensure_owned_cards"):
		_ensure_scene_owned_cards(scene, int(options.get("ensure_owned_cards", 0)))
	var enchant_mode := str(options.get("enchant_picker_mode", "")).strip_edges().to_lower()
	if enchant_mode != "":
		_prepare_scene_picker_lock_state(scene)
		var slot_index := int(options.get("enchant_picker_slot", -1))
		scene.call("_open_enchant_picker", enchant_mode, slot_index)
		await _wait_frames(2)
	if options.has("cards_page"):
		scene.set("_cards_page", int(options.get("cards_page", 0)))
		if scene.has_method("_refresh_card_menu"):
			scene.call("_refresh_card_menu", false)
		await _wait_frames(2)


func _ensure_scene_owned_cards(scene: Node, target_count: int) -> void:
	if target_count <= 0:
		return
	var cards: Array = scene.get("_sample_cards")
	if cards.is_empty():
		return
	var source_cards := cards.duplicate(true)
	var next_id := 1
	for card_variant: Variant in cards:
		if card_variant is Dictionary:
			next_id = maxi(next_id, int((card_variant as Dictionary).get("id", 0)) + 1)
	var source_index := 0
	while cards.size() < target_count:
		var clone := (source_cards[source_index % source_cards.size()] as Dictionary).duplicate(true)
		clone["id"] = next_id
		clone["owned_id"] = next_id
		cards.append(clone)
		next_id += 1
		source_index += 1
	var index_by_id := {}
	for index: int in range(cards.size()):
		var card := cards[index] as Dictionary
		index_by_id[int(card.get("id", index))] = index
	scene.set("_sample_cards", cards)
	scene.set("_card_index_by_id", index_by_id)
	if scene.has_method("_rebuild_owned_collection_flags"):
		scene.call("_rebuild_owned_collection_flags")
	if scene.has_method("_mark_card_browser_cache_dirty"):
		scene.call("_mark_card_browser_cache_dirty")


func _prepare_scene_picker_lock_state(scene: Node) -> void:
	var state := _state
	if state == null or not is_instance_valid(state):
		return
	var cards: Array = scene.get("_sample_cards")
	if cards.is_empty() or not (cards[0] is Dictionary):
		return
	state.set("active_party", [(cards[0] as Dictionary).duplicate(true), null, null, null])


func _capture_active_target(reason: String = "primary") -> bool:
	if _active_scene == null or not is_instance_valid(_active_scene):
		_fail("No active scene was ready to capture.")
		return false
	var route: Dictionary = TARGET_REGISTRY.get(_current_target_id, {})
	var image := await _capture_viewport_image()
	if image == null:
		_fail("Viewport image capture failed for %s." % _current_target_id)
		return false
	var validation_error := _validate_image(image)
	if validation_error != "":
		_fail("%s for %s." % [validation_error, _current_target_id])
		return false
	var capture_suffix := _next_capture_suffix(_current_target_id)
	var capture_stem := "%s%s" % [_current_target_id, capture_suffix]
	var capture_path := _path_join(_output_root, "%s.png" % capture_stem)
	if image.save_png(capture_path) != OK:
		_fail("Unable to write PNG for %s." % _current_target_id)
		return false
	var crop_entries := _write_focus_crops(_active_scene, _current_target_id, image, capture_stem, route)
	var metadata_path := _path_join(_output_root, "%s.json" % capture_stem)
	var metadata := {
		"target_id": _current_target_id,
		"scene_target_id": _current_scene_target_id,
		"capture_reason": reason,
		"capture_stem": capture_stem,
		"mode": _mode,
		"profile": _profile,
		"timestamp": _timestamp_string(),
		"viewport_size": {"x": image.get_width(), "y": image.get_height()},
		"scene_key": str(route.get("scene", "")),
		"scene_path": str(_active_scene.scene_file_path),
		"route_options": (route.get("options", {}) as Dictionary).duplicate(true) if route.get("options", {}) is Dictionary else {},
		"warnings": (route.get("warnings", []) as Array).duplicate(true) if route.get("warnings", []) is Array else [],
		"capture_path": capture_path,
		"metadata_path": metadata_path,
		"focus_crops": crop_entries,
		"profile_notes": _profile_notes()
	}
	if _mode == "regress":
		var regression := await _build_regression_entry(_current_target_id, image, capture_stem)
		if regression.is_empty():
			return false
		metadata["regression"] = regression
		_regression_entries.append(regression.duplicate(true))
	if not _write_json_file(metadata_path, metadata):
		_fail("Unable to write metadata for %s." % _current_target_id)
		return false
	_entries.append(metadata.duplicate(true))
	_captured_images.append(image)
	return true


func _instantiate_scene_for_target(_target_id: String, route: Dictionary) -> Node:
	var scene_key := str(route.get("scene", "")).strip_edges()
	match scene_key:
		"main_menu":
			return MainMenuScene.instantiate()
		"map_scene":
			return MapScene.instantiate()
		"quest_stage":
			return QuestStageRuntimeScene.instantiate()
		"chest_reward_reveal":
			return ChestRewardRevealScene.instantiate()
		"battle_scene":
			var battle := BattleScene.instantiate()
			if battle.has_method("configure_visual_capture_mode"):
				battle.call("configure_visual_capture_mode", true)
			if _as_bool(route.get("use_pvp_duel_preview", false)):
				battle.configure_embedded_preview(_pvp_duel_preview_config())
			if _as_bool(route.get("use_party_skill_preview", false)):
				battle.configure_embedded_preview(_party_skill_preview_config())
			return battle
		_:
			return null


func _party_skill_preview_config() -> Dictionary:
	var config := QuestCampaignCatalogScript.build_battle_config("land1", 1, 0, 1, true)
	config["party_payload"] = {
		"max_health": 4200,
		"attacks": {
			"red": 188,
			"blue": 132,
			"green": 124,
			"yellow": 116
		},
		"names": {
			"red": "Lancer",
			"blue": "Conjurer",
			"green": "Ranger",
			"yellow": "Assassin"
		},
		"cards": [
			_debug_party_skill_card(85, "Lancer", "red", 188, 2200, 14, 3),
			_debug_party_skill_card(89, "Conjurer", "blue", 132, 2400, 3, 3),
			_debug_party_skill_card(81, "Ranger", "green", 124, 1900, 18, 5),
			_debug_party_skill_card(101, "Assassin", "yellow", 116, 1800, 17, 3)
		]
	}
	config["preview_overlay"] = {"enabled": false}
	return config


func _pvp_duel_preview_config() -> Dictionary:
	var player_slot_healths := [1800, 1250, 1100, 1050]
	var rival_attacks := {"red": 260, "blue": 118, "green": 142, "yellow": 196}
	var rival_cards := [
		_debug_duel_card(117, "Crimson Ace", "red", 260, 1750),
		_debug_duel_card(285, "Glass Choir", "blue", 118, 1160),
		_debug_duel_card(17, "Thorn Guard", "green", 142, 1180),
		_debug_duel_card(309, "Sun Knife", "yellow", 196, 910)
	]
	var rival_payload := {
		"max_health": 5000,
		"attacks": rival_attacks,
		"names": {"red": "Crimson Ace", "blue": "Glass Choir", "green": "Thorn Guard", "yellow": "Sun Knife"},
		"cards": rival_cards,
	}
	var ai_policy := {
		"policy_id": "capture_rival_board_duel",
		"rating": 1240,
		"archetype": "tempo",
		"skill": 7,
		"attacks": rival_attacks.duplicate(true),
		"preferred_color": "red",
		"pressure": 0.98,
		"combo_bias": 0.6,
		"risk_bias": 0.48,
		"targeting_bias": "balanced",
	}
	return {
		"background_path": "res://ref/sprites/puzzle_bg_1.png",
		"return_scene_path": "res://scenes/MainMenuIDAReconstruction.tscn",
		"return_context": {"screen": "battlemode"},
		"mode_tag": "battle",
		"match_id": "capture_duel",
		"rival_id": "capture_rival",
		"use_legacy_random_chests": false,
		"party_payload": {
			"max_health": 5200,
			"attacks": {"red": 220, "blue": 132, "green": 148, "yellow": 176},
			"names": {"red": "Lancer", "blue": "Conjurer", "green": "Ranger", "yellow": "Assassin"},
			"cards": [
				_debug_duel_card(85, "Lancer", "red", 220, 1800),
				_debug_duel_card(89, "Conjurer", "blue", 132, 1250),
				_debug_duel_card(81, "Ranger", "green", 148, 1100),
				_debug_duel_card(101, "Assassin", "yellow", 176, 1050)
			]
		},
		"battle_mode": {
			"combat_model": "pvp_duel",
			"match_id": "capture_duel",
			"rival_id": "capture_rival",
			"rival_name": "Mirror Bishop",
			"rival_title": "Tempo Trickster",
			"rival_rating": 1240,
			"rival_archetype": "tempo",
			"rival_party_payload": rival_payload.duplicate(true),
			"hp_model": "slot_mirror",
			"rival_team_hp": 5200,
			"rival_slot_healths": player_slot_healths.duplicate(),
			"ai_policy": ai_policy.duplicate(true),
		},
		"rival_party_payload": rival_payload,
		"ai_policy": ai_policy,
		"rewards": {"exp": 140, "gold": 1800},
		"preview_overlay": {"enabled": false},
		"stages": [[
			_debug_duel_enemy("Crimson Ace", "red", 260, player_slot_healths[0], 0, "res://ref/sprites/unit_028.png"),
			_debug_duel_enemy("Glass Choir", "blue", 118, player_slot_healths[1], 1, "res://ref/sprites/unit_030.png"),
			_debug_duel_enemy("Thorn Guard", "green", 142, player_slot_healths[2], 2, "res://ref/sprites/unit_031.png"),
			_debug_duel_enemy("Sun Knife", "yellow", 196, player_slot_healths[3], 3, "res://ref/sprites/unit_032.png"),
		]]
	}


func _debug_party_skill_card(catalog_id: int, card_name: String, color: String, atk: int, hp: int, active_skill_id: int, active_skill_turns: int) -> Dictionary:
	return {
		"id": catalog_id,
		"catalog_id": catalog_id,
		"asset_id": catalog_id,
		"name": card_name,
		"rarity": "R",
		"class": "warrior",
		"color": color,
		"atk": atk,
		"hp": hp,
		"cost": 1,
		"battle_attack": atk,
		"battle_health": hp,
		"active_skill_id": active_skill_id,
		"active_skill_turns": active_skill_turns
	}


func _debug_duel_card(catalog_id: int, card_name: String, color: String, atk: int, hp: int) -> Dictionary:
	return {
		"id": catalog_id,
		"catalog_id": catalog_id,
		"asset_id": catalog_id,
		"name": card_name,
		"rarity": "R",
		"class": "warrior",
		"color": color,
		"atk": atk,
		"hp": hp,
		"cost": 1,
		"battle_attack": atk,
		"battle_health": hp,
		"attack_animation_id": 1
	}


func _debug_duel_enemy(unit_name: String, color: String, damage: int, hp: int, slot_index: int, texture_path: String) -> Dictionary:
	return {
		"name": unit_name,
		"max_health": hp,
		"raw_health": hp,
		"health": hp,
		"damage": damage,
		"raw_damage": damage,
		"timer": 9,
		"timer_reset": 9,
		"texture_path": texture_path,
		"visual_scale": 0.84 + float(slot_index % 2) * 0.04,
		"visual_offset": Vector2(0.0, -6.0),
		"flip_h": true,
		"face_player": true,
		"color": color,
		"slot_index": slot_index,
		"hp_model": "slot_mirror",
		"mirrored_player_slot_health": hp,
		"attack_animation_id": 1,
	}


func _wait_for_target_ready(scene: Node, target_id: String, settle_frames: int) -> bool:
	for _frame in range(READY_TIMEOUT_FRAMES):
		if scene != null and scene.has_method("debug_visual_target_ready") and _as_bool(scene.call("debug_visual_target_ready", target_id)):
			await RenderingServer.frame_post_draw
			await process_frame
			await _wait_frames(settle_frames)
			return true
		await process_frame
	return false


func _capture_viewport_image() -> Image:
	var overlay_was_visible := _inspect_overlay != null and is_instance_valid(_inspect_overlay) and _inspect_overlay.visible
	if overlay_was_visible:
		_inspect_overlay.visible = false
		await RenderingServer.frame_post_draw
		await process_frame
	await RenderingServer.frame_post_draw
	await process_frame
	var viewport := root as Viewport
	if viewport == null:
		return null
	var texture := viewport.get_texture()
	if texture == null:
		return null
	var image := texture.get_image()
	if overlay_was_visible and _inspect_overlay != null and is_instance_valid(_inspect_overlay):
		_inspect_overlay.visible = true
		await process_frame
	return image


func _validate_image(image: Image) -> String:
	if image == null:
		return "Captured image is null"
	if image.get_width() != VIEWPORT_WIDTH or image.get_height() != VIEWPORT_HEIGHT:
		return "Captured image size was %dx%d instead of %dx%d" % [image.get_width(), image.get_height(), VIEWPORT_WIDTH, VIEWPORT_HEIGHT]
	if not _image_has_visual_variation(image):
		return "Captured image appears blank"
	return ""


func _image_has_visual_variation(image: Image) -> bool:
	var reference := image.get_pixel(0, 0)
	var step_x: int = maxi(1, image.get_width() / 16)
	var step_y: int = maxi(1, image.get_height() / 16)
	for y in range(0, image.get_height(), step_y):
		for x in range(0, image.get_width(), step_x):
			if image.get_pixel(x, y) != reference:
				return true
	return false


func _write_focus_crops(scene: Node, target_id: String, image: Image, capture_stem: String, route: Dictionary) -> Array:
	var specs := _focus_crop_specs_for(target_id, route)
	if specs.is_empty():
		return []
	var crops_root := _path_join(_output_root, "crops")
	if not _ensure_directory(crops_root):
		return []
	var entries: Array = []
	for spec_variant in specs:
		if not (spec_variant is Dictionary):
			continue
		var spec := spec_variant as Dictionary
		var rect := _resolve_focus_crop_rect(scene, spec)
		if rect.size.x <= 0 or rect.size.y <= 0:
			continue
		var crop := image.get_region(rect)
		var crop_path := _path_join(crops_root, "%s__%s.png" % [capture_stem, str(spec.get("name", "crop")).strip_edges().to_lower()])
		if crop.save_png(crop_path) != OK:
			continue
		entries.append({
			"name": str(spec.get("name", "crop")),
			"path": crop_path,
			"rect": {
				"x": rect.position.x,
				"y": rect.position.y,
				"w": rect.size.x,
				"h": rect.size.y
			}
		})
	return entries


func _focus_crop_specs_for(target_id: String, route: Dictionary) -> Array:
	var specs: Array = []
	var scene_key := str(route.get("scene", "")).strip_edges()
	if scene_key == "main_menu":
		specs.append({"name": "top_bar", "node_path": "Canvas/TopBar", "padding": 6})
	if route.get("focus_crops", []) is Array:
		for spec_variant in route.get("focus_crops", []):
			if spec_variant is Dictionary:
				specs.append((spec_variant as Dictionary).duplicate(true))
	if scene_key == "main_menu" and target_id == "notice":
		specs.append({"name": "notice_strip", "node_path": "Canvas/NoticeStrip", "padding": 6})
	return specs


func _resolve_focus_crop_rect(scene: Node, spec: Dictionary) -> Rect2i:
	var padding := maxi(int(spec.get("padding", 0)), 0)
	if spec.has("node_path"):
		var node_path := NodePath(str(spec.get("node_path", "")))
		var node := scene.get_node_or_null(node_path)
		if node is Control:
			return _clip_rect_to_viewport(_inflate_control_rect((node as Control).get_global_rect(), padding))
	if spec.has("rect") and spec.get("rect", {}) is Dictionary:
		var rect_dict := spec.get("rect", {}) as Dictionary
		var raw_rect := Rect2(
			float(rect_dict.get("x", 0.0)),
			float(rect_dict.get("y", 0.0)),
			float(rect_dict.get("w", 0.0)),
			float(rect_dict.get("h", 0.0))
		)
		return _clip_rect_to_viewport(_inflate_control_rect(raw_rect, padding))
	return Rect2i()


func _inflate_control_rect(source_rect: Rect2, padding: int) -> Rect2i:
	var x := int(floor(source_rect.position.x)) - padding
	var y := int(floor(source_rect.position.y)) - padding
	var width := int(ceil(source_rect.size.x)) + padding * 2
	var height := int(ceil(source_rect.size.y)) + padding * 2
	return Rect2i(x, y, width, height)


func _clip_rect_to_viewport(source_rect: Rect2i) -> Rect2i:
	var clipped_position := Vector2i(
		clampi(source_rect.position.x, 0, VIEWPORT_WIDTH),
		clampi(source_rect.position.y, 0, VIEWPORT_HEIGHT)
	)
	var max_x := clampi(source_rect.position.x + source_rect.size.x, 0, VIEWPORT_WIDTH)
	var max_y := clampi(source_rect.position.y + source_rect.size.y, 0, VIEWPORT_HEIGHT)
	return Rect2i(clipped_position, Vector2i(maxi(max_x - clipped_position.x, 0), maxi(max_y - clipped_position.y, 0)))


func _load_baseline_lookup() -> bool:
	_baseline_lookup.clear()
	var normalized := _normalize_output_path(_baseline_path)
	if normalized.to_lower().ends_with(".png"):
		if _target == "":
			return false
		if not FileAccess.file_exists(normalized):
			return false
		_baseline_lookup[_target] = normalized
		return true
	var manifest_path := normalized
	if not manifest_path.to_lower().ends_with(".json"):
		manifest_path = _path_join(normalized, "index.json")
	if not FileAccess.file_exists(manifest_path):
		return false
	var manifest := _read_json_dictionary(manifest_path)
	if manifest.is_empty():
		return false
	var captures_variant: Variant = manifest.get("captures", [])
	if not (captures_variant is Array):
		return false
	for capture_variant in captures_variant:
		if not (capture_variant is Dictionary):
			continue
		var capture := capture_variant as Dictionary
		var target_id := str(capture.get("target_id", "")).strip_edges().to_lower()
		var capture_path := str(capture.get("capture_path", "")).strip_edges()
		if target_id == "" or capture_path == "":
			continue
		_baseline_lookup[target_id] = _normalize_output_path(capture_path)
	return not _baseline_lookup.is_empty()


func _build_regression_entry(target_id: String, image: Image, capture_stem: String) -> Dictionary:
	var baseline_path := str(_baseline_lookup.get(target_id, "")).strip_edges()
	if baseline_path == "":
		_fail("Missing baseline capture for %s." % target_id)
		return {}
	if not FileAccess.file_exists(baseline_path):
		_fail("Baseline image does not exist for %s: %s" % [target_id, baseline_path])
		return {}
	var baseline_image := Image.load_from_file(baseline_path)
	if baseline_image == null:
		_fail("Unable to load baseline image for %s." % target_id)
		return {}
	if baseline_image.get_width() != image.get_width() or baseline_image.get_height() != image.get_height():
		_fail("Baseline size mismatch for %s." % target_id)
		return {}
	var compare := _compare_images(baseline_image, image)
	var diff_path := _path_join(_path_join(_output_root, "diffs"), "%s__diff.png" % capture_stem)
	if not _ensure_directory(diff_path.get_base_dir()):
		_fail("Unable to create diff directory for %s." % target_id)
		return {}
	if compare.get("diff_image", null) is Image:
		var diff_image := compare.get("diff_image", null) as Image
		if diff_image.save_png(diff_path) != OK:
			_fail("Unable to write diff image for %s." % target_id)
			return {}
	return {
		"target_id": target_id,
		"baseline_path": baseline_path,
		"diff_path": diff_path,
		"changed_pixels": int(compare.get("changed_pixels", 0)),
		"total_pixels": int(compare.get("total_pixels", image.get_width() * image.get_height())),
		"changed_ratio": float(compare.get("changed_ratio", 0.0)),
		"max_channel_delta": int(compare.get("max_channel_delta", 0)),
		"avg_channel_delta": float(compare.get("avg_channel_delta", 0.0)),
		"bounds": compare.get("bounds", {})
	}


func _compare_images(baseline_image: Image, current_image: Image) -> Dictionary:
	var width := baseline_image.get_width()
	var height := baseline_image.get_height()
	var diff_image := Image.create(width, height, false, Image.FORMAT_RGBA8)
	diff_image.fill(Color(0.0, 0.0, 0.0, 0.0))
	var changed_pixels := 0
	var total_delta := 0.0
	var max_channel_delta := 0
	var min_x := width
	var min_y := height
	var max_x := -1
	var max_y := -1
	for y in range(height):
		for x in range(width):
			var before := baseline_image.get_pixel(x, y)
			var after := current_image.get_pixel(x, y)
			var channel_delta := maxi(
				maxi(abs(int(round(before.r * 255.0)) - int(round(after.r * 255.0))), abs(int(round(before.g * 255.0)) - int(round(after.g * 255.0)))),
				maxi(abs(int(round(before.b * 255.0)) - int(round(after.b * 255.0))), abs(int(round(before.a * 255.0)) - int(round(after.a * 255.0))))
			)
			max_channel_delta = maxi(max_channel_delta, channel_delta)
			if channel_delta < DIFF_THRESHOLD:
				continue
			changed_pixels += 1
			total_delta += float(channel_delta)
			min_x = mini(min_x, x)
			min_y = mini(min_y, y)
			max_x = maxi(max_x, x)
			max_y = maxi(max_y, y)
			var intensity := clampf(float(channel_delta) / 255.0, 0.2, 1.0)
			diff_image.set_pixel(x, y, Color(1.0, 0.32 + intensity * 0.45, 0.0, 1.0))
	var bounds := {}
	if changed_pixels > 0:
		bounds = {
			"x": min_x,
			"y": min_y,
			"w": max_x - min_x + 1,
			"h": max_y - min_y + 1
		}
	return {
		"diff_image": diff_image,
		"changed_pixels": changed_pixels,
		"total_pixels": width * height,
		"changed_ratio": float(changed_pixels) / float(width * height) if width > 0 and height > 0 else 0.0,
		"max_channel_delta": max_channel_delta,
		"avg_channel_delta": total_delta / float(changed_pixels) if changed_pixels > 0 else 0.0,
		"bounds": bounds
	}


func _build_regression_report() -> Dictionary:
	var changed_targets := 0
	var highest_ratio := 0.0
	for entry_variant in _regression_entries:
		if not (entry_variant is Dictionary):
			continue
		var entry := entry_variant as Dictionary
		if int(entry.get("changed_pixels", 0)) > 0:
			changed_targets += 1
		highest_ratio = max(highest_ratio, float(entry.get("changed_ratio", 0.0)))
	return {
		"run_id": _run_id,
		"mode": _mode,
		"profile": _profile,
		"baseline": _normalize_output_path(_baseline_path),
		"entry_count": _regression_entries.size(),
		"changed_target_count": changed_targets,
		"highest_changed_ratio": highest_ratio,
		"entries": _regression_entries.duplicate(true)
	}


func _write_contact_sheet(contact_sheet_path: String) -> bool:
	if _captured_images.is_empty():
		return false
	var count := _captured_images.size()
	var columns := maxi(1, ceili(sqrt(float(count))))
	var rows := maxi(1, ceili(float(count) / float(columns)))
	var spacing := 8
	var sheet_width := columns * VIEWPORT_WIDTH + (columns + 1) * spacing
	var sheet_height := rows * VIEWPORT_HEIGHT + (rows + 1) * spacing
	var sheet := Image.create(sheet_width, sheet_height, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.05, 0.05, 0.06, 1.0))
	for index in range(count):
		var image := _captured_images[index] as Image
		if image == null:
			continue
		var source := image.duplicate()
		if source.get_format() != Image.FORMAT_RGBA8:
			source.convert(Image.FORMAT_RGBA8)
		var column := index % columns
		var row := index / columns
		var dest := Vector2i(spacing + column * (VIEWPORT_WIDTH + spacing), spacing + row * (VIEWPORT_HEIGHT + spacing))
		sheet.blit_rect(source, Rect2i(Vector2i.ZERO, Vector2i(source.get_width(), source.get_height())), dest)
	return sheet.save_png(contact_sheet_path) == OK


func _resolve_output_root() -> String:
	if _out_override != "":
		return _normalize_output_path(_out_override)
	return _normalize_output_path(_path_join(DEFAULT_OUTPUT_ROOT, _run_id))


func _normalize_output_path(path: String) -> String:
	var raw := path.strip_edges().replace("\\", "/")
	if raw.begins_with("user://") or raw.begins_with("res://"):
		return ProjectSettings.globalize_path(raw)
	if raw.contains(":/") or raw.begins_with("/"):
		return raw
	return ProjectSettings.globalize_path(_path_join(DEFAULT_OUTPUT_ROOT, raw))


func _ensure_directory(path: String) -> bool:
	return DirAccess.make_dir_recursive_absolute(path) == OK


func _read_json_dictionary(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return parsed as Dictionary if parsed is Dictionary else {}


func _write_json_file(path: String, payload: Dictionary) -> bool:
	var parent := path.get_base_dir()
	if not _ensure_directory(parent):
		return false
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	return true


func _build_index_payload() -> Dictionary:
	var payload := {
		"run_id": _run_id,
		"mode": _mode,
		"target": _target,
		"preset": _preset if _preset_explicit or _mode == "batch" else "",
		"profile": _profile,
		"profile_notes": _profile_notes(),
		"timestamp": _timestamp_string(),
		"viewport_size": {"x": VIEWPORT_WIDTH, "y": VIEWPORT_HEIGHT},
		"output_root": _output_root,
		"captures": _entries.duplicate(true)
	}
	if _mode == "batch":
		payload["contact_sheet_path"] = _path_join(_output_root, "contact_sheet.png")
	if _mode == "regress":
		payload["baseline"] = _normalize_output_path(_baseline_path)
		payload["regression_report_path"] = _path_join(_output_root, "regression_report.json")
	return payload


func _profile_notes() -> Array:
	match _profile:
		"seeded", "midgame":
			return ["Balanced midgame capture profile with stocked menus and representative progression."]
		"early_game":
			return ["Early roster and low-resource profile for cramped or locked-state QA."]
		"endgame":
			return ["Large inventory, high progression, and late-mode rewards for max-density UI checks."]
		"guild_reward_ready":
			return ["Guild attendance and weekly war rewards are left ready to claim."]
		"hellgate_reward_ready":
			return ["Hellgate daily and weekly reward states are primed for claim-ready captures."]
		"inventory_full":
			return ["Equipment inventory is filled to capacity for overflow and list-density checks."]
		"low_currency":
			return ["Low-resource profile for disabled buttons, shortage states, and cost warning QA."]
		_:
			return []


func _next_capture_suffix(target_id: String) -> String:
	var next_count := int(_capture_counts.get(target_id, 0)) + 1
	_capture_counts[target_id] = next_count
	if next_count <= 1:
		return ""
	return "__shot%d" % next_count


func _path_join(base: String, leaf: String) -> String:
	if base.ends_with("/"):
		return "%s%s" % [base, leaf]
	return "%s/%s" % [base, leaf]


func _timestamp_string() -> String:
	var stamp := Time.get_datetime_dict_from_system()
	return "%04d-%02d-%02dT%02d:%02d:%02d" % [
		int(stamp.get("year", 1970)),
		int(stamp.get("month", 1)),
		int(stamp.get("day", 1)),
		int(stamp.get("hour", 0)),
		int(stamp.get("minute", 0)),
		int(stamp.get("second", 0))
	]


func _wait_frames(count: int) -> void:
	for _index in range(max(count, 0)):
		await process_frame


func _as_bool(value: Variant) -> bool:
	match typeof(value):
		TYPE_BOOL:
			return value
		TYPE_NIL:
			return false
		TYPE_INT, TYPE_FLOAT:
			return value != 0
		TYPE_STRING, TYPE_STRING_NAME:
			var lowered := str(value).strip_edges().to_lower()
			return not (lowered == "" or lowered == "0" or lowered == "false" or lowered == "no" or lowered == "off" or lowered == "null")
		_:
			return value != null


func _fail(message: String) -> void:
	if _errors.has(message):
		return
	_errors.append(message)
	push_error(message)


func _setup_inspect_overlay() -> void:
	if _inspect_overlay != null and is_instance_valid(_inspect_overlay):
		return
	_inspect_overlay = CanvasLayer.new()
	_inspect_overlay.name = "InspectOverlay"
	root.add_child(_inspect_overlay)
	var panel := PanelContainer.new()
	panel.name = "InspectPanel"
	panel.position = Vector2(14.0, 14.0)
	panel.size = Vector2(612.0, 88.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inspect_overlay.add_child(panel)
	_inspect_label = Label.new()
	_inspect_label.name = "InspectLabel"
	_inspect_label.position = Vector2(10.0, 10.0)
	_inspect_label.size = Vector2(592.0, 68.0)
	_inspect_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inspect_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(_inspect_label)


func _update_inspect_overlay(status_text: String) -> void:
	if _inspect_label == null or not is_instance_valid(_inspect_label):
		return
	_inspect_label.text = "Inspect  %d / %d  %s\nProfile: %s\nLeft/Right switch target   S save another shot   Esc exit\n%s" % [
		_inspect_target_index + 1,
		maxi(_inspect_targets.size(), 1),
		_current_target_id.to_upper(),
		_profile,
		status_text
	]


func _input_event(event: InputEvent) -> void:
	if not _inspect_active:
		return
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if not key_event.pressed or key_event.echo:
			return
		match key_event.keycode:
			KEY_ESCAPE:
				_inspect_action_queue.append("exit")
			KEY_LEFT:
				_inspect_action_queue.append("prev")
			KEY_RIGHT:
				_inspect_action_queue.append("next")
			KEY_S:
				_inspect_action_queue.append("save")


func _inspect_loop() -> void:
	_inspect_active = true
	while _inspect_active:
		await process_frame
		if _inspect_action_queue.is_empty():
			continue
		var action := str(_inspect_action_queue.pop_front())
		match action:
			"prev":
				await _inspect_switch_target(-1)
			"next":
				await _inspect_switch_target(1)
			"save":
				if await _capture_active_target("inspect_resave"):
					_update_inspect_overlay("Saved another shot for %s." % _current_target_id)
				else:
					_update_inspect_overlay("Save failed for %s." % _current_target_id)
			"exit":
				_inspect_active = false
	await _release_active_scene()
	if _inspect_overlay != null and is_instance_valid(_inspect_overlay):
		_inspect_overlay.queue_free()
		await _wait_frames(1)


func _inspect_switch_target(delta: int) -> void:
	if _inspect_targets.is_empty():
		return
	_inspect_target_index = posmod(_inspect_target_index + delta, _inspect_targets.size())
	var target_id := str(_inspect_targets[_inspect_target_index])
	if not await _open_target_scene(target_id):
		_update_inspect_overlay("Unable to open %s." % target_id)
		return
	if not await _capture_active_target("inspect_switch"):
		_update_inspect_overlay("Unable to capture %s." % target_id)
		return
	root.title = "Menu Capture Inspect - %s" % _current_target_id
	_update_inspect_overlay("Captured %s." % _current_target_id)


func _release_active_scene() -> void:
	if _active_scene == null or not is_instance_valid(_active_scene):
		_active_scene = null
		_current_target_id = ""
		_current_scene_target_id = ""
		return
	var node := _active_scene
	var released_target_id := _current_target_id
	var released_scene_name := str(node.name)
	_active_scene = null
	_current_target_id = ""
	_current_scene_target_id = ""
	_kill_processed_tweens()
	var tree_exited := false
	node.tree_exited.connect(func(): tree_exited = true, CONNECT_ONE_SHOT)
	node.queue_free()
	for _frame in range(90):
		if tree_exited:
			break
		await process_frame
	if is_instance_valid(node):
		var parent := node.get_parent()
		if parent != null:
			parent.remove_child(node)
		node.free()
	await RenderingServer.frame_post_draw
	await _wait_frames(2)
	if released_scene_name.to_lower().begins_with("battle") or released_target_id.begins_with("battle_") or released_target_id == "summon_reveal":
		await create_timer(0.8).timeout


func _kill_processed_tweens() -> void:
	for tween_variant in get_processed_tweens():
		if tween_variant is Tween and is_instance_valid(tween_variant):
			(tween_variant as Tween).kill()


func _finish(exit_code: int) -> void:
	await _release_active_scene()
	var children := root.get_children()
	for child in children:
		if child == null or not is_instance_valid(child):
			continue
		_kill_processed_tweens()
		child.queue_free()
	for _frame in range(120):
		if root.get_child_count() == 0:
			break
		await process_frame
	for child in children:
		if child != null and is_instance_valid(child):
			var parent := child.get_parent()
			if parent != null:
				parent.remove_child(child)
			child.free()
	await RenderingServer.frame_post_draw
	await _wait_frames(3)
	_entries.clear()
	_captured_images.clear()
	_regression_entries.clear()
	_baseline_lookup.clear()
	_inspect_action_queue.clear()
	_state = null
	_active_scene = null
	_current_target_id = ""
	_current_scene_target_id = ""
	_inspect_overlay = null
	_inspect_label = null
	if not _errors.is_empty():
		print(JSON.stringify({
			"ok": false,
			"errors": _errors,
			"output_root": _output_root
		}, "\t"))
	quit(exit_code)
