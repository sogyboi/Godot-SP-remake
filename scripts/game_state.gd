extends Node

static func _safe_bool(value: Variant) -> bool:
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

signal player_profile_changed
signal party_changed
signal social_state_changed
signal social_online_state_changed
signal stamina_state_changed
signal quest_progress_changed
signal equipment_inventory_changed

const SEED_DATA_PATH := "res://data/menu_seed_data.json"
const SAVE_DATA_PATH := "user://player_state.json"
const SAVE_BACKUP_PATH := "user://player_state.backup.json"
const SAVE_EXPORT_DIR_PATH := "user://save_exports"
const SAVE_CORRUPT_EXPORT_DIR_PATH := "user://save_exports/corrupt_saves"
const SAVE_IMPORT_PATH := "user://player_state.import.json"
const SAVE_QUICK_EXPORT_PATH := "user://save_exports/spirit_stone_save_latest.json"
const DEBUG_TOOLS_SNAPSHOT_PATH := "user://save_exports/debug_tools_snapshot.json"
const TEST_DISABLE_SAVE_META := "codex_disable_persistence"
const TEST_ONLINE_SOCIAL_MOCK_META := "codex_mock_online_social"
const TEST_ALLOW_ONLINE_PERSISTENCE_META := "codex_allow_online_persistence"
const FRESH_ACCOUNT_EXPORT_FEATURE := "fresh_account_export"
const FRESH_ACCOUNT_EXPORT_MARKER_PATH := "user://fresh_account_export_v1.done"
const RECOVERED_BATTLE_SKILL_KEY_DATA_PATH := "res://data/recovered_battle_skill_keys.json"
const LOCAL_DOCU_PATH := "res://SDTs/localDocu.json"
const MASTER_GAME_DATA_PATH := "res://ref/master_game_data.json"
const BATTLE_SKILL_LEGACY_PATH := "res://ref/assets/battle_skill.json"
const BATTLE_SKILL_NEW_PATH := "res://ref/assets/battle_skill_new.json"
const BATTLE_SKILL_NEW_NORMALIZED_PATH := "res://data/battle_skill_new_normalized.json"
const SUMMON_SNAPSHOT_DATA_PATH := "res://data/summon_snapshot_data.json"
const CARD_DROP_POLICY_DATA_PATH := "res://data/card_drop_policies.json"
const BATTLE_MODE_CONFIG_PATH := "res://data/battle_mode_config.json"
const HELLBOSS_ENCOUNTER_CATALOG_PATH := "res://data/hellboss_encounter_catalog.json"
const SOCIAL_FRIENDS_CATALOG_PATH := "res://data/social_friends_ui_catalog.json"
const ONLINE_SOCIAL_BASE_URL := "https://spirit-stone-social-api.kylepersling.workers.dev"
const ONLINE_SOCIAL_AUTH_PATH := "user://online_social_auth.json"
const ONLINE_SOCIAL_AUTH_BACKUP_PATH := "user://online_social_auth.backup.json"
const ONLINE_SOCIAL_CACHE_PATH := "user://online_social_cache.json"
const ONLINE_SOCIAL_CONSENT_VERSION := 1
const ONLINE_SOCIAL_CACHE_SCHEMA_VERSION := 3
const ONLINE_SOCIAL_AUTO_REFRESH_STALE_SECONDS := 5 * 60
const ONLINE_SOCIAL_VISIBLE_REFRESH_SECONDS := 30
const ONLINE_SOCIAL_HTTP_TIMEOUT := 12.0
const ONLINE_SOCIAL_MAX_SLOT_IDS := 4
const SOCIAL_FRIEND_ROW_LIMIT := 1200
const ONLINE_SOCIAL_FRIEND_ROW_LIMIT := 1200
const ONLINE_SOCIAL_STARTER_FRIEND_CODE := "SS-SOGY01"
const ONLINE_SOCIAL_STARTER_FRIEND_NAME := "Sogy"
const ONLINE_SOCIAL_STARTER_AVATAR_KEY := "sogy"
const ATTENDANCE_CALENDAR_EVENTS_PATH := "res://data/attendance_calendar_events.json"
const EconomyBalanceScript = preload("res://scripts/economy_balance.gd")
const CardSetCatalogScript = preload("res://scripts/card_set_catalog.gd")
const CardDropPolicyScript = preload("res://scripts/card_drop_policy.gd")
const SAVE_VERSION := 14
const OWNED_CARD_SAVE_FORMAT := "compact_v1"
const OWNED_CARD_COMPACT_SAVE_SHAPE := "owned_card_compact_v1"
const OWNED_CARD_STACK_SAVE_SHAPE := "owned_card_stack_v1"
const OWNED_CARD_COMPACT_COMPARE_KEYS := ["id", "catalog_id", "asset_id", "level", "card_exp", "upgrade", "max_upgrade"]
const OWNED_CARD_COMPACT_ALLOWED_KEYS := ["save_shape", "id", "catalog_id", "asset_id", "level", "card_exp", "upgrade", "max_upgrade", "max_level"]
const MINIMUM_OWNED_CARD_COUNT := 4
const MAX_PROFILE_COUNTER_VALUE := 2000000000
const MAX_SUMMON_COUNTER_VALUE := 1000000
const HELLBOSS_ENCOUNTER_SCHEMA_VERSION := 1
const STAMINA_STATE_SCHEMA_VERSION := 2
const STAMINA_REGEN_SECONDS_PER_POINT := 60
const STAMINA_RESOURCE_ORDER := ["quest", "battle", "hell"]
const STAMINA_FALLBACK_MAX_BY_RESOURCE := {
	"quest": 30,
	"battle": 5,
	"hell": 5,
}
const STAMINA_LABEL_BY_RESOURCE := {
	"quest": "EN",
	"battle": "Battle Gauge",
	"hell": "Hell Gauge",
}
const STAMINA_REFILL_ITEM_BY_RESOURCE := {
	"quest": "wine",
	"battle": "battle_wine",
	"hell": "hell_wine",
}
const STAMINA_RESOURCE_BY_REFILL_ITEM := {
	"wine": "quest",
	"stamina_potion": "quest",
	"battle_wine": "battle",
	"hell_wine": "hell",
}
const OG_PROFILE_COUNTER_KEYS := [
	"heart",
	"stamina_potion",
	"devil_ticket",
	"devil_ticket_2",
	"devil_ticket_3",
	"devil_free_ticket",
	"silver_ticket",
	"hellgate_envelope",
	"ranking_envelope",
	"locker",
	"locker_1",
	"locker_2",
	"locker_3",
	"mix_stone_red",
	"mix_stone_blue",
	"mix_stone_green",
	"mix_stone_yellow",
	"item_increase_turn",
	"item_emergency_portion",
	"item_skill_block",
]
const OG_PROFILE_ALIAS_BRIDGE_KEYS := [
	"friend_point",
	"battle_coin",
	"gold_ticket",
	"platinum_ticket",
	"attendance_tickets",
	"item_ticket",
]
const OG_PROFILE_COUNTER_ALIASES := {
	"friendPoint": "friend_point",
	"friendpoint": "friend_point",
	"newbattleCoin": "battle_coin",
	"newbattlecoin": "battle_coin",
	"battleGauge": "battle_wine",
	"battlegauge": "battle_wine",
	"hellGauge": "hell_wine",
	"hellgauge": "hell_wine",
	"staminaPotion": "stamina_potion",
	"staminapotion": "stamina_potion",
	"devilTicket": "devil_ticket",
	"devilticket": "devil_ticket",
	"devilTicket2": "devil_ticket_2",
	"devilticket2": "devil_ticket_2",
	"devilTicket3": "devil_ticket_3",
	"devilticket3": "devil_ticket_3",
	"devilFreeTicket": "devil_free_ticket",
	"devilfreeticket": "devil_free_ticket",
	"goldTicket": "gold_ticket",
	"goldticket": "gold_ticket",
	"platinumTicket": "platinum_ticket",
	"platinumticket": "platinum_ticket",
	"silverTicket": "silver_ticket",
	"silverticket": "silver_ticket",
	"attendanceTicket": "attendance_tickets",
	"attendanceticket": "attendance_tickets",
	"itemTicket": "item_ticket",
	"itemticket": "item_ticket",
	"hellgateEnvelope": "hellgate_envelope",
	"hellgateenvelope": "hellgate_envelope",
	"rankingEnvelope": "ranking_envelope",
	"rankingenvelope": "ranking_envelope",
	"mixStone.red": "mix_stone_red",
	"mixstone.red": "mix_stone_red",
	"mixStone.blue": "mix_stone_blue",
	"mixstone.blue": "mix_stone_blue",
	"mixStone.green": "mix_stone_green",
	"mixstone.green": "mix_stone_green",
	"mixStone.yellow": "mix_stone_yellow",
	"mixstone.yellow": "mix_stone_yellow",
	"synthetic_red": "mix_stone_red",
	"synthetic_blue": "mix_stone_blue",
	"synthetic_green": "mix_stone_green",
	"synthetic_yellow": "mix_stone_yellow",
	"itemIncreaseTurn": "item_increase_turn",
	"itemincreaseturn": "item_increase_turn",
	"itemEmergencyPortion": "item_emergency_portion",
	"itememergencyportion": "item_emergency_portion",
	"itemSkillBlock": "item_skill_block",
	"itemskillblock": "item_skill_block",
}
const OG_MIX_STONE_TO_SYNTHETIC_KEYS := {
	"mix_stone_red": "synthetic_red",
	"mix_stone_blue": "synthetic_blue",
	"mix_stone_green": "synthetic_green",
	"mix_stone_yellow": "synthetic_yellow",
}
const OG_BATTLE_CONSUMABLE_KEYS := [
	"item_emergency_portion",
	"item_increase_turn",
	"item_skill_block",
]
const OG_BATTLE_CONSUMABLE_LABELS := {
	"item_emergency_portion": "Emergency Portion",
	"item_increase_turn": "Increase Turn",
	"item_skill_block": "Skill Block",
}
const DEVIL_CASTLE_TICKET_COSTS := [
	{"profile_key": "devil_ticket", "cost": 1, "label": "Devil Ticket"},
	{"profile_key": "devil_ticket_2", "cost": 2, "label": "Devil Ticket 2"},
	{"profile_key": "devil_ticket_3", "cost": 3, "label": "Devil Ticket 3"},
	{"profile_key": "devil_free_ticket", "cost": 1, "label": "Devil Free Ticket"},
]
const INVENTORY_ENVELOPE_KEYS := {
	"hellgate": "hellgate_envelope",
	"hellgate_envelope": "hellgate_envelope",
	"ranking": "ranking_envelope",
	"battle_ranking": "ranking_envelope",
	"ranking_envelope": "ranking_envelope",
}
const INVENTORY_ENVELOPE_REWARD_ROWS := {
	"hellgate_envelope": [
		{"label": "Battle Coin", "amount": 320, "grant_kind": "profile_counter", "profile_key": "battle_coin", "source": "hellgate_envelope"},
		{"label": "Hell Wine", "amount": 1, "grant_kind": "profile_counter", "profile_key": "hell_wine", "source": "hellgate_envelope"},
		{"label": "Mix Stone Red", "amount": 1, "grant_kind": "profile_counter", "profile_key": "mix_stone_red", "source": "hellgate_envelope"},
	],
	"ranking_envelope": [
		{"label": "Battle Coin", "amount": 500, "grant_kind": "profile_counter", "profile_key": "battle_coin", "source": "ranking_envelope"},
		{"label": "Silver Ticket", "amount": 1, "grant_kind": "profile_counter", "profile_key": "silver_ticket", "source": "ranking_envelope"},
		{"label": "Mix Stone Blue", "amount": 1, "grant_kind": "profile_counter", "profile_key": "mix_stone_blue", "source": "ranking_envelope"},
	],
}
const TESTING_UNLOCK_ALL_QUEST := false
const LOCAL_TIME_BUCKET_MORNING_START_HOUR := 5
const LOCAL_TIME_BUCKET_DAY_START_HOUR := 11
const LOCAL_TIME_BUCKET_EVENING_START_HOUR := 17
const LOCAL_TIME_BUCKET_NIGHT_START_HOUR := 21
const DEFAULT_DAILY_PROFILE_RESET_HOUR := 0
const DEFAULT_WEEKLY_PROFILE_RESET_ISO_WEEKDAY := 1
const DEFAULT_WEEKLY_PROFILE_RESET_HOUR := 0
const DEFAULT_DAILY_KEY_CAP := 3
const SUMMON_RARITY_ORDER := ["N", "HN", "R", "SR", "UR", "SS", "SSR", "LEGEND"]
const SUMMON_RECENT_CATALOG_HISTORY_LIMIT := 20
const STAGE_RECENT_CATALOG_HISTORY_LIMIT := 12
const SUMMON_RECENT_CATALOG_WEIGHT_SCALE := 0.2
const STAGE_RECENT_CATALOG_WEIGHT_SCALE := 0.35
const OG_DUPLICATE_WEIGHT_FLOOR := 0.2
const UTILITY_REWARD_CARD_CATALOG_IDS := [
	329, 330, 331,
	490,
	667, 668, 669,
	670, 671, 672,
]
const PARTY_ORDER := ["red", "blue", "green", "yellow"]
const HELLGATE_PARTY_SLOT_COUNT := 4
const HELLGATE_DIFFICULTY_LABELS := ["NORMAL", "HARD", "EXPERT", "WORLD BOSS"]
const HELLGATE_CHALLENGE_TIERS := ["GATE I", "GATE II", "GATE III", "BOSS"]
const HELLGATE_RECOMMENDED_FORCE := [1800, 2600, 3600, 5000]
const GUILD_WAR_TIER_ROWS := [
	{"id": "scout", "label": "SCOUT", "min_level": 1, "boss_hp": 4500, "boss_damage": 900, "scout_damage": 180, "recommended_force": 3800},
	{"id": "rising", "label": "RISING", "min_level": 5, "boss_hp": 8500, "boss_damage": 1600, "scout_damage": 260, "recommended_force": 7600},
	{"id": "veteran", "label": "VETERAN", "min_level": 10, "boss_hp": 18000, "boss_damage": 2600, "scout_damage": 420, "recommended_force": 14800},
	{"id": "elite", "label": "ELITE", "min_level": 15, "boss_hp": 34000, "boss_damage": 4200, "scout_damage": 640, "recommended_force": 26000},
	{"id": "mythic", "label": "MYTHIC", "min_level": 20, "boss_hp": 52000, "boss_damage": 6200, "scout_damage": 860, "recommended_force": 38000},
]
const BATTLE_MODE_PARTY_SLOT_COUNT := 4
const BATTLE_MODE_DEFAULT_RIVAL_COUNT := 48
const BATTLE_MODE_DEFAULT_LEGACY_LIMIT := 8
const BATTLE_MODE_DEFAULT_RECENT_LOG_LIMIT := 30
const BATTLE_MODE_DEFAULT_SIM_TICK_SECONDS := 10800
const BATTLE_MODE_DEFAULT_MAX_CATCHUP_TICKS := 56
const BATTLE_MODE_DEFAULT_WIN_SCORE := 120
const BATTLE_MODE_DEFAULT_LOSS_SCORE := 20
const BATTLE_MODE_DEFAULT_NEMESIS_BONUS := 20
const BATTLE_MODE_DEFAULT_BASE_RATING := 1000
const BATTLE_MODE_DEFAULT_WINE_COST := 1
const BATTLE_MODE_DEFAULT_MATCH_COIN_REWARD := 44
const BATTLE_MODE_DEFAULT_PENDING_FORFEIT_SECONDS := 1800
const MAIN_MENU_MUSIC_CLASSIC_ID := "classic"
const MAIN_MENU_MUSIC_SPLASH_PIANO_ID := "splash_piano"
const MAIN_MENU_MUSIC_DEFAULT_ID := MAIN_MENU_MUSIC_CLASSIC_ID
const MENU_BGM_CLASSIC_STREAM: AudioStream = preload("res://audio/ui_bgm.mp3")
const MENU_BGM_SPLASH_PIANO_STREAM: AudioStream = preload("res://Spritebrokenup/spirit_stones_menu_revival.mp3")
const MAIN_MENU_MUSIC_TRACK_DEFS := [
	{
		"id": MAIN_MENU_MUSIC_CLASSIC_ID,
		"label": "Classic Menu",
		"path": "res://audio/ui_bgm.mp3",
		"description": "Original main-menu loop.",
	},
	{
		"id": MAIN_MENU_MUSIC_SPLASH_PIANO_ID,
		"label": "Splash Piano",
		"path": "res://Spritebrokenup/spirit_stones_menu_revival.mp3",
		"description": "Gentler splash-screen piano theme.",
	},
]
const RAGE_PASSIVE_CATALOG_IDS := [166, 210, 446, 461, 602, 630, 686]
const CardCatalogScript = preload("res://scripts/card_catalog.gd")
const ItemsCatalogScript = preload("res://scripts/items_catalog.gd")
const QuestCampaignCatalogScript = preload("res://scripts/quest_campaign_catalog.gd")
const HellgateGateCatalogScript = preload("res://scripts/hellgate_gate_catalog.gd")
const WorldBossRaidCatalogScript = preload("res://scripts/world_boss_raid_catalog.gd")
const AndroidNotificationBridgeScript = preload("res://scripts/android_notification_bridge.gd")
const PUSH_NOTIFICATION_PROFILE_KEYS := [
	"push_guild_explorer",
	"push_shop_free",
	"push_summon_free",
	"push_guild_attendance",
	"push_daily_missions",
	"push_weekly_missions",
	"push_hellgate_daily",
	"push_hellgate_weekly",
	"push_battle_daily",
	"push_battle_weekly",
	"push_guild_war_weekly",
	"push_apk_update",
]
const PUSH_NOTIFICATION_ROW_DEFS := [
	{
		"id": "apk_update_available",
		"group_id": "system",
		"profile_key": "push_apk_update",
		"title": "APK Update Check",
		"description": "Notify me when the GitHub tester manifest has a newer build.",
		"channel": "system",
	},
	{
		"id": "guild_explorer_return",
		"group_id": "guild",
		"profile_key": "push_guild_explorer",
		"title": "Guild Explorer Return",
		"description": "Remind me when an explorer team comes back.",
		"channel": "guild",
	},
	{
		"id": "shop_free_gems_reset",
		"group_id": "daily",
		"profile_key": "push_shop_free",
		"title": "Shop Free Gems Reset",
		"description": "Remind me when the free gem claim refreshes.",
		"channel": "daily",
	},
	{
		"id": "free_summon_reset",
		"group_id": "daily",
		"profile_key": "push_summon_free",
		"title": "Free Summon Reset",
		"description": "Remind me when the free daily summon is back.",
		"channel": "daily",
	},
	{
		"id": "guild_attendance_reset",
		"group_id": "guild",
		"profile_key": "push_guild_attendance",
		"title": "Guild Attendance Reset",
		"description": "Remind me when guild attendance can be claimed again.",
		"channel": "guild",
	},
	{
		"id": "daily_missions_reset",
		"group_id": "daily",
		"profile_key": "push_daily_missions",
		"title": "Daily Missions Reset",
		"description": "Remind me when daily mission rewards refresh.",
		"channel": "daily",
	},
	{
		"id": "weekly_missions_reset",
		"group_id": "daily",
		"profile_key": "push_weekly_missions",
		"title": "Weekly Missions Reset",
		"description": "Remind me when weekly mission rewards refresh.",
		"channel": "daily",
	},
	{
		"id": "hellgate_daily_reward_reset",
		"group_id": "battle",
		"profile_key": "push_hellgate_daily",
		"title": "Hellgate Daily Reward Reset",
		"description": "Remind me when the Hellgate daily reward refreshes.",
		"channel": "battle",
	},
	{
		"id": "hellgate_weekly_reward_reset",
		"group_id": "battle",
		"profile_key": "push_hellgate_weekly",
		"title": "Hellgate Weekly Reward Reset",
		"description": "Remind me when the Hellgate weekly reward refreshes.",
		"channel": "battle",
	},
	{
		"id": "battle_mode_daily_reward_reset",
		"group_id": "battle",
		"profile_key": "push_battle_daily",
		"title": "Battle Mode Daily Reward Reset",
		"description": "Remind me when the Battle Mode daily reward refreshes.",
		"channel": "battle",
	},
	{
		"id": "battle_mode_weekly_reward_reset",
		"group_id": "battle",
		"profile_key": "push_battle_weekly",
		"title": "Battle Mode Weekly Reward Reset",
		"description": "Remind me when the Battle Mode weekly reward refreshes.",
		"channel": "battle",
	},
	{
		"id": "guild_war_weekly_reward_reset",
		"group_id": "guild",
		"profile_key": "push_guild_war_weekly",
		"title": "Guild War Weekly Reward Reset",
		"description": "Remind me when the Guild War weekly reward refreshes.",
		"channel": "guild",
	},
]
const DAILY_ROULETTE_REWARD_ROWS := [
	{"label": "Gems", "amount": 5, "grant_kind": "profile_counter", "profile_key": "gems", "source": "daily_roulette", "icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_gem.png"},
	{"label": "Gold", "amount": 2500, "grant_kind": "profile_counter", "profile_key": "gold", "source": "daily_roulette", "icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_gold.png"},
	{"label": "Daily Key", "amount": 1, "grant_kind": "profile_counter", "profile_key": "daily_key", "source": "daily_roulette", "icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_key_1.png"},
	{"label": "Battle Wine", "amount": 1, "grant_kind": "profile_counter", "profile_key": "battle_wine", "source": "daily_roulette", "icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_battlewine.png"},
	{"label": "Hell Wine", "amount": 1, "grant_kind": "profile_counter", "profile_key": "hell_wine", "source": "daily_roulette", "icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_hellwine.png"},
	{"label": "Random Box", "amount": 1, "grant_kind": "profile_counter", "profile_key": "random_box", "source": "daily_roulette", "icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_randombox.png"},
	{"label": "Attendance Ticket", "amount": 3, "grant_kind": "profile_counter", "profile_key": "attendance_tickets", "source": "daily_roulette", "icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_attendanceticket.png"},
]
const DAILY_ROULETTE_WIN_COUNT := 7
const DAILY_ROULETTE_RESULT_COUNT := 14
const DEBUG_TOOLS_RECENT_ACTION_LIMIT := 8
const DEBUG_TOOLS_COUNTER_KEYS := [
	"gold",
	"gems",
	"battle_coin",
	"friend_point",
	"wine",
	"daily_key",
	"battle_wine",
	"hell_wine",
	"random_box",
	"super_random_box",
	"heart",
	"stamina_potion",
	"gold_ticket",
	"platinum_ticket",
	"silver_ticket",
	"item_ticket",
	"attendance_tickets",
	"devil_ticket",
	"devil_ticket_2",
	"devil_ticket_3",
	"devil_free_ticket",
	"hellgate_envelope",
	"ranking_envelope",
	"locker",
	"locker_1",
	"locker_2",
	"locker_3",
	"mix_stone_red",
	"mix_stone_blue",
	"mix_stone_green",
	"mix_stone_yellow",
	"item_increase_turn",
	"item_emergency_portion",
	"item_skill_block",
]
const DEBUG_TOOLS_COUNTER_LABELS := {
	"gold": "Gold",
	"gems": "Gems",
	"battle_coin": "Battle Coin",
	"friend_point": "Friend Point",
	"wine": "Wine",
	"daily_key": "Daily Key",
	"battle_wine": "Battle Wine",
	"hell_wine": "Hell Wine",
	"random_box": "Random Box",
	"super_random_box": "Super Random Box",
	"heart": "Heart",
	"stamina_potion": "Stamina Potion",
	"gold_ticket": "Gold Ticket",
	"platinum_ticket": "Platinum Ticket",
	"silver_ticket": "Silver Ticket",
	"item_ticket": "Item Ticket",
	"attendance_tickets": "Attendance Tickets",
	"devil_ticket": "Devil Ticket",
	"devil_ticket_2": "Devil Ticket 2",
	"devil_ticket_3": "Devil Ticket 3",
	"devil_free_ticket": "Devil Free Ticket",
	"hellgate_envelope": "Hellgate Envelope",
	"ranking_envelope": "Ranking Envelope",
	"locker": "Locker",
	"locker_1": "Locker 1",
	"locker_2": "Locker 2",
	"locker_3": "Locker 3",
	"mix_stone_red": "Mix Stone Red",
	"mix_stone_blue": "Mix Stone Blue",
	"mix_stone_green": "Mix Stone Green",
	"mix_stone_yellow": "Mix Stone Yellow",
	"item_increase_turn": "Increase Turn",
	"item_emergency_portion": "Emergency Portion",
	"item_skill_block": "Skill Block",
	"daily_key_cap": "Daily Key Cap",
	"super_random_keys": "Super Random Keys",
}
const DEBUG_TOOLS_REFILL_DEFAULTS := {
	"wine": 10,
	"battle_wine": 10,
	"hell_wine": 10,
}
const DEFAULT_PLAYER_PROFILE := {
	"username": "Player",
	"level": 1,
	"exp": 0,
	"exp_to_next": 120,
	"account_levelup_seen_level": 1,
	"pending_account_levelup_notice": {},
	"gold": 0,
	"gems": 1,
	"wine": 3,
	"daily_key": DEFAULT_DAILY_KEY_CAP,
	"daily_key_cap": DEFAULT_DAILY_KEY_CAP,
	"daily_key_last_reset_stamp": "",
	"daily_dungeon_state": {
		"selected_route_id": "easy_gold",
		"selected_tier": 1,
		"boost_enabled": true,
		"daily_reset_stamp": "",
		"daily_clears": 0,
		"daily_boosts_used": 0,
		"routes": {},
	},
	"shop_free_claim_reset_stamp": "",
	"stamina_state": {
		"schema_version": STAMINA_STATE_SCHEMA_VERSION,
		"quest": {"current": 30, "max": 30, "baseline": 30, "last_update_unix": 0},
		"battle": {"current": 5, "max": 5, "baseline": 5, "last_update_unix": 0},
		"hell": {"current": 5, "max": 5, "baseline": 5, "last_update_unix": 0},
	},
	"battle_wine": 2,
	"hell_wine": 1,
	"heart": 3,
	"stamina_potion": 2,
	"spirit_stone": 0,
	"spirit_stone_counter_migrated": true,
	"spirit_stone_counter_migration_bundle": {},
	"emblem_shard": 0,
	"battle_coin": 84,
	"attendance_tickets": 24,
	"safe_count": 3,
	"random_box": 6,
	"super_random_box": 2,
	"super_random_keys": [1, 1, 0, 0, 0, 0],
	"devil_ticket": 3,
	"devil_ticket_2": 2,
	"devil_ticket_3": 1,
	"devil_free_ticket": 1,
	"gold_ticket": 4,
	"platinum_ticket": 2,
	"silver_ticket": 0,
	"item_ticket": 3,
	"hellgate_envelope": 0,
	"ranking_envelope": 0,
	"locker": 0,
	"locker_1": 0,
	"locker_2": 0,
	"locker_3": 0,
	"daily_mission_state": {
		"reset_stamp": "",
		"completion_claimed": false,
		"missions": {},
	},
	"weekly_mission_state": {
		"reset_stamp": "",
		"completion_claimed": false,
		"missions": {},
	},
	"achievement_state": {
		"claimed": {},
	},
	"attendance_state": {
		"event_id": "",
		"cycle_key": "",
		"last_claim_reset_stamp": "",
		"current_day": 0,
		"cycle_claimed_days": [],
		"last_claimed_day": 0,
		"total_claims": 0,
	},
	"daily_roulette_state": {
		"last_spin_reset_stamp": "",
		"pending_spin": {},
	},
	"monster_discovery_state": {
		"seen_ids": [],
		"tutorial_seen": false,
	},
	"activity_totals": {},
	"battle_reward_state": {
		"daily_reset_stamp": "",
		"daily_participation_count": 0,
		"daily_claimed": false,
		"weekly_reset_stamp": "",
		"weekly_matches": 0,
		"weekly_wins": 0,
		"weekly_claimed": false,
	},
	"battle_mode_state": {
		"season_id": "",
		"last_sim_unix": 0,
		"player_rating": BATTLE_MODE_DEFAULT_BASE_RATING,
		"player_weekly_score": 0,
		"player_streak": 0,
		"battle_party_ids": [-1, -1, -1, -1],
		"selected_rival_id": "",
		"rivals": [],
		"legacy_rivals": [],
		"recent_logs": [],
		"pending_match": {},
		"last_match_result": {},
		"shop_purchases": {},
	},
	"hellgate_reward_state": {
		"daily_reset_stamp": "",
		"daily_participation_count": 0,
		"daily_claimed": false,
		"weekly_reset_stamp": "",
		"weekly_clears": 0,
		"weekly_claimed": false,
		"weekly_claimed_chests": {},
		"max_gate_index": 0,
	},
	"worldboss_raid_state": {
		"daily_reset_stamp": "",
		"selected_mode": "worldboss",
		"selected_friend_code": "FR-1003",
		"worldboss_attempts": 1,
		"raid_attempts": 2,
		"bossraid_attempts": 1,
		"active_attempts": {},
		"last_results": {},
		"claim_version": 1,
		"participation_claims": {},
		"participation_boss_state": {},
		"reward_claims": {},
		"boss_state": {},
		"result_history": [],
		"friend_refresh_stamp": "",
		"active_attempt_recovery": "commit_as_quit_after_timeout",
		"totals": {},
	},
	"hellboss_state": {
		"schema_version": HELLBOSS_ENCOUNTER_SCHEMA_VERSION,
		"next_level": 1,
		"active": {},
		"defeated_count": 0,
		"history": [],
	},
	"summon_banner_state": {},
	"notice_latest_read_id": "",
	"event_banner_collapsed": false,
	"shop_free_claimed": false,
	"shop_purchase_counts": [0, 0, 0, 0, 0, 0],
	"friend_count": 12,
	"friend_code": "SP-100001",
	"friend_point": 125,
	"social_friends_state": {},
	"online_social_enabled": false,
	"online_social_consent_version": 0,
	"online_social_consent_at_unix": 0,
	"online_social_friend_code": "",
	"online_social_last_sync_unix": 0,
	"online_social_last_status": "offline",
	"online_social_cache_schema_version": ONLINE_SOCIAL_CACHE_SCHEMA_VERSION,
	"online_social_auto_refresh_enabled": false,
	"online_social_share_guild_name": false,
	"battle_wins": 18,
	"battle_losses": 11,
	"synthetic_red": 7,
	"synthetic_blue": 5,
	"synthetic_green": 4,
	"synthetic_yellow": 6,
	"mix_stone_red": 7,
	"mix_stone_blue": 5,
	"mix_stone_green": 4,
	"mix_stone_yellow": 6,
	"item_increase_turn": 1,
	"item_emergency_portion": 1,
	"item_skill_block": 1,
	"facebook_connected": false,
	"music_enabled": true,
	"sound_enabled": true,
	"main_menu_music_id": MAIN_MENU_MUSIC_DEFAULT_ID,
	"music_volume": 1.0,
	"sound_volume": 1.0,
	"push_all": true,
	"push_emblem": true,
	"push_trade": true,
	"push_hellboss": true,
	"push_guild_explorer": true,
	"push_shop_free": true,
	"push_summon_free": true,
	"push_guild_attendance": true,
	"push_daily_missions": true,
	"push_weekly_missions": true,
	"push_hellgate_daily": true,
	"push_hellgate_weekly": true,
	"push_battle_daily": true,
	"push_battle_weekly": true,
	"push_guild_war_weekly": true,
	"push_apk_update": true,
	"push_update_available_last_notified_key": "",
	"push_update_available_last_notified_at": 0,
	"push_update_available_pending": {},
	"language_index": 1,
	"selected_emblem": 0,
	"emblem_locks": 2,
	"emblem_levels": [1, 1, 1, 1, 1, 1],
	"emblem_locked_slots": [false, false, false, false, false, false],
	"legend_slots": [0, 0, 0, 0],
	"legend_selected_stone": 1,
	"legend_inventory": [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
	"equipment_current": 0,
	"equipment_max": 0,
	"profile_picture_path": "res://ref/sprites/qb_t_288.png",
	"profile_avatar_owned_id": -1,
	"profile_avatar_catalog_id": 0,
	"profile_setup_complete": false,
	"debug_tools_enabled": false,
}
const DEFAULT_BATTLE_ATTACKS := {
	"red": 18,
	"blue": 16,
	"green": 15,
	"yellow": 14,
}
const DEFAULT_PARTY_NAMES := {
	"red": "Warrior",
	"blue": "Mage",
	"green": "Archer",
	"yellow": "Thief",
}
const LEGEND_STONE_BASE_ATTRIBUTE_RATIO := 0.04
const DEFAULT_HELLGATE_STATE := {
	"selected_gate": 0,
	"selected_chest": 0,
	"tutorial_seen": false,
	"gates": [
		{
			"id": 0,
			"title": "DISCOVERY / HELLGATE",
			"subtitle": "Gate 1",
			"description": "Normal Hellgate entry with stage details, party setup, rewards, and ranking routes.",
			"mode": 4,
			"monster_name": "Infernal Behemoth",
			"monster_art_path": "res://ref/sprites/hell_boss_ill_001.png",
			"battle_background_path": "res://ref/sprites/puzzle_bg_14.png",
			"background_frame": "hell_monster_bg.png",
			"weak_point": "Weak Point: Water / Archer",
			"remaining_time_seconds": 7340,
			"rank_label": "My Rank #54",
			"participants": 1832,
			"stamina_cost": 1,
			"reward_rows": [
				{"icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_gold.png", "name": "Gold Reward", "amount": "18,000"},
				{"icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_hellwine.png", "name": "Hell Wine", "amount": "x1"},
				{"icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_battlecoin.png", "name": "Battle Coin", "amount": "240"},
			],
			"chest_reward": {"icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_randombox.png", "name": "Discovery Chest", "amount": "Tier A"},
			"battle_rewards": {"exp": 160, "gold": 2200},
			"battle_enemies": [
				{"name": "Hell Sentinel", "max_health": 1320, "damage": 156, "timer": 2, "texture_path": "res://ref/sprites/hellboss_unit_001.png", "visual_scale": 1.12},
				{"name": "Infernal Behemoth", "max_health": 3240, "damage": 264, "timer": 2, "texture_path": "res://ref/sprites/hellboss_unit_001.png", "visual_scale": 1.36},
			],
		},
		{
			"id": 1,
			"title": "CRIMSON / HELLGATE",
			"subtitle": "Gate 2",
			"description": "Advanced Hellgate entry with a stronger boss card, reward preview, and ranking route.",
			"mode": 4,
			"monster_name": "Crimson Chimera",
			"monster_art_path": "res://ref/sprites/hell_boss_ill_002.png",
			"battle_background_path": "res://ref/sprites/puzzle_bg_14.png",
			"background_frame": "hell_monster_bg.png",
			"weak_point": "Weak Point: Earth / Wizard",
			"remaining_time_seconds": 4215,
			"rank_label": "My Rank #39",
			"participants": 1496,
			"stamina_cost": 1,
			"reward_rows": [
				{"icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_battlecoin.png", "name": "Battle Coin", "amount": "x180"},
				{"icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_ticket_equip.png", "name": "Equip Ticket", "amount": "x1"},
				{"icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_gold.png", "name": "Gold Reward", "amount": "26,000"},
			],
			"chest_reward": {"icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_superrandombox.png", "name": "Crimson Chest", "amount": "Tier C"},
			"battle_rewards": {"exp": 220, "gold": 3600},
			"battle_enemies": [
				{"name": "Flame Warden", "max_health": 1560, "damage": 186, "timer": 2, "texture_path": "res://ref/sprites/hellboss_unit_003.png", "visual_scale": 1.12},
				{"name": "Crimson Chimera", "max_health": 4320, "damage": 336, "timer": 2, "texture_path": "res://ref/sprites/hellboss_unit_002.png", "visual_scale": 1.38},
			],
		},
		{
			"id": 2,
			"title": "ABYSS / HELLGATE",
			"subtitle": "Gate 3",
			"description": "Late Hellgate entry. This is the harsher gate before the world-boss branch.",
			"mode": 4,
			"monster_name": "Abyssal Tyrant",
			"monster_art_path": "res://ref/sprites/hell_boss_ill_004.png",
			"battle_background_path": "res://ref/sprites/puzzle_bg_14.png",
			"background_frame": "hell_monster_bg.png",
			"weak_point": "Weak Point: Fire / Warrior",
			"remaining_time_seconds": 2980,
			"rank_label": "My Rank #21",
			"participants": 1188,
			"stamina_cost": 1,
			"reward_rows": [
				{"icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_heart.png", "name": "Heart Reward", "amount": "x2"},
				{"icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_ticket_gold.png", "name": "Gold Ticket", "amount": "x1"},
				{"icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_battlecoin.png", "name": "Battle Coin", "amount": "420"},
			],
			"chest_reward": {"icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_ticket_platinum.png", "name": "Abyss Chest", "amount": "Tier D"},
			"battle_rewards": {"exp": 280, "gold": 4800},
			"battle_enemies": [
				{"name": "Abyss Guard", "max_health": 2040, "damage": 228, "timer": 2, "texture_path": "res://ref/sprites/hellboss_unit_005.png", "visual_scale": 1.14},
				{"name": "Abyssal Tyrant", "max_health": 5520, "damage": 408, "timer": 2, "texture_path": "res://ref/sprites/hellboss_unit_004.png", "visual_scale": 1.42},
			],
		},
		{
			"id": 3,
			"title": "WORLD BOSS / HELLGATE",
			"subtitle": "Boss",
			"description": "World-boss branch with boss HP, participation count, ranking, and reward controls.",
			"mode": 5,
			"monster_name": "World Seraph",
			"monster_art_path": "res://ref/sprites/hell_boss_ill_006.png",
			"battle_background_path": "res://ref/sprites/puzzle_bg_14.png",
			"background_frame": "hell_boss_bg.png",
			"weak_point": "Weak Point: Thunder / Thief",
			"remaining_time_seconds": 8620,
			"rank_label": "World Rank #9",
			"participants": 28414,
			"stamina_cost": 1,
			"reward_rows": [
				{"icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_ticket_gold.png", "name": "Gold Ticket", "amount": "x1"},
				{"icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_ticket_devil.png", "name": "Devil Ticket", "amount": "x2"},
				{"icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_hellwine.png", "name": "Hell Wine", "amount": "x2"},
			],
			"chest_reward": {"icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_superrandombox.png", "name": "World Chest", "amount": "Tier S"},
			"battle_rewards": {"exp": 360, "gold": 7200},
			"battle_enemies": [
				{"name": "World Seraph", "max_health": 8400, "damage": 516, "timer": 2, "texture_path": "res://ref/sprites/hellboss_unit_006.png", "visual_scale": 1.48},
			],
		},
	],
}
const DEFAULT_GUILD_STATE := {
	"joined": true,
	"selected_tab": 0,
	"selected_mode": "joined",
	"guild": {
		"name": "KNIGHTS OF SPIRIT",
		"level": 12,
		"exp": 12840,
		"exp_max": 20000,
		"contribution": 420,
		"member_count": 28,
		"max_members": 30,
		"master_name": "Aria",
		"intro": "Build your guild hall, send explorer teams, and prepare for the next guild battle.",
		"badge_bg": "guild_badge_bg_0.png",
		"badge_icon": "guild_badge_icon0.png",
		"badge_emblem_index": 0,
	},
	"members": [
		{"name": "Aria", "role": "MASTER", "level": 54, "force": 18640},
		{"name": "Soren", "role": "OFFICER", "level": 51, "force": 17120},
		{"name": "Nell", "role": "MEMBER", "level": 48, "force": 15990},
		{"name": "Dane", "role": "MEMBER", "level": 47, "force": 15480},
		{"name": "Mika", "role": "MEMBER", "level": 46, "force": 14920},
	],
	"recommended_guilds": [
		{"name": "Shadow Wolves", "level": 11, "member_count": 27, "max_members": 30},
		{"name": "Radiant Pact", "level": 10, "member_count": 24, "max_members": 30},
		{"name": "Silver Orchard", "level": 9, "member_count": 19, "max_members": 30},
	],
	"ranking_rows": [
		{"rank": 1, "name": "Kings of Dawn", "score": "48,220"},
		{"rank": 2, "name": "KNIGHTS OF SPIRIT", "score": "42,118"},
		{"rank": 3, "name": "Astral Choir", "score": "40,840"},
		{"rank": 4, "name": "Shadow Wolves", "score": "39,260"},
		{"rank": 5, "name": "Silver Orchard", "score": "37,510"},
	],
	"attendance_claimed": false,
	"attendance_reset_stamp": "",
	"discover_refresh_count": 0,
	"upgrades": {
		"expedition": 0,
		"war": 0,
		"logistics": 0,
		"guild_monster": 0,
	},
	"explorer": {
		"selected_mission": 0,
		"selected_slot": 0,
		"active": false,
		"mission_id": "",
		"started_at": 0,
		"ready_at": 0,
		"last_returned_at": 0,
		"resolved_reward_rows": [],
		"resolved_base_reward_rows": [],
		"resolved_bonus_reward_rows": [],
		"resolved_hours": 0.0,
		"resolved_duration_seconds": 0,
		"resolved_force_requirement": 0,
		"resolved_title": "",
		"resolved_tier": "",
		"resolved_tag": "",
		"resolved_description": "",
		"resolved_bonus_text": "",
		"effective_force_at_dispatch": 0,
		"resolved_bonus_haul": {},
		"mission_board_rotation": 0,
		"mission_board_refresh_count": 0,
		"mission_board_last_refresh_at": 0,
		"slots": [],
	},
	"war": {
		"state_label": "WAR_STATE_2 / MATCH LIVE",
		"timer_text": "02:14:28",
		"enemy_guild_name": "ASTRAL CHOIR",
		"enemy_guild_level": 12,
		"guildmon_name": "Guildmon Fenrir",
		"guildmon_level": 18,
		"boss_max_health": 6050,
		"guild_stone": 3,
		"max_guild_stone": 5,
		"reward_claimed": false,
		"reward_reset_week_stamp": "",
		"weekly_matches": 0,
		"weekly_wins": 0,
		"weekly_losses": 0,
		"weekly_total_damage": 0,
		"weekly_boss_damage": 0,
		"weekly_best_damage": 0,
		"active_match_id": "",
		"last_match_id": "",
		"last_battle_unix": 0,
		"last_result": {},
		"recent_logs": [],
		"result_checked": false,
		"reward_note": "Win reward, lose reward, damage reward, and attendance reward are separate guild-war routes in the client.",
		"result_note": "Guild war enters the shared puzzle engine with gameMode = 8.",
	},
}
const GUILD_UPGRADE_BRANCHES := {
	"expedition": {
		"id": "expedition",
		"title": "EXPEDITION",
		"max_level": 5,
		"base_cost": 80,
		"cost_step": 55,
		"required_guild_level": 1,
		"description": "Sharpen route planning and shorten dispatch times for the explorer team.",
		"effect_template": "Dispatch time -%d%%",
	},
	"war": {
		"id": "war",
		"title": "WAR",
		"max_level": 5,
		"base_cost": 90,
		"cost_step": 70,
		"required_guild_level": 2,
		"description": "Refine war drills and improve guild-war weekly resource payouts.",
		"effect_template": "Weekly battle coin +%d",
	},
	"logistics": {
		"id": "logistics",
		"title": "LOGISTICS",
		"max_level": 5,
		"base_cost": 70,
		"cost_step": 50,
		"required_guild_level": 1,
		"description": "Streamline supplies, donations, and dispatch hauls for the whole guild.",
		"effect_template": "Explorer haul +%d%%",
	},
	"guild_monster": {
		"id": "guild_monster",
		"title": "GUILD MONSTER",
		"max_level": 5,
		"base_cost": 110,
		"cost_step": 85,
		"required_guild_level": 3,
		"description": "Raise the guild relic beast to empower expeditions and your war presence.",
		"effect_template": "Explorer force +%d%%",
	},
}
const GUILD_EXPLORER_MISSIONS := [
	{
		"id": "scout_2h",
		"title": "SCOUT RUN",
		"tier": "BRONZE",
		"tag": "RECON",
		"description": "Sweep the nearest frontier paths and mark safe routes for the guild.",
		"bonus_text": "Fast turnaround. Expedition upgrades shorten the route and logistics boosts the payout.",
		"hours": 2,
		"force_requirement": 4500,
		"reward_rows": [
			{"label": "Gold", "amount": 1800, "grant_kind": "profile_counter", "profile_key": "gold", "source": "guild_explorer"},
			{"label": "Battle Coin", "amount": 28, "grant_kind": "profile_counter", "profile_key": "battle_coin", "source": "guild_explorer"},
			{"label": "Contribution", "amount": 20, "grant_kind": "guild_contribution", "source": "guild_explorer"},
		],
	},
	{
		"id": "escort_4h",
		"title": "SUPPLY ESCORT",
		"tier": "SILVER",
		"tag": "SUPPLY",
		"description": "Escort a merchant train through unstable roads and protect the cargo.",
		"bonus_text": "Stable reward lane. Logistics improves the bonus haul.",
		"hours": 4,
		"force_requirement": 7000,
		"reward_rows": [
			{"label": "Gold", "amount": 3600, "grant_kind": "profile_counter", "profile_key": "gold", "source": "guild_explorer"},
			{"label": "Wine", "amount": 1, "grant_kind": "profile_counter", "profile_key": "wine", "source": "guild_explorer"},
			{"label": "Battle Coin", "amount": 50, "grant_kind": "profile_counter", "profile_key": "battle_coin", "source": "guild_explorer"},
			{"label": "Contribution", "amount": 35, "grant_kind": "guild_contribution", "source": "guild_explorer"},
		],
	},
	{
		"id": "relic_8h",
		"title": "RELIC DIG",
		"tier": "GOLD",
		"tag": "RELIC",
		"description": "Search buried ruins for guild relics and vault fragments tied to the guild beast.",
		"bonus_text": "Longer trip with stronger returns. Expedition keeps the timer practical.",
		"hours": 8,
		"force_requirement": 10500,
		"reward_rows": [
			{"label": "Gold", "amount": 6400, "grant_kind": "profile_counter", "profile_key": "gold", "source": "guild_explorer"},
			{"label": "Daily Key", "amount": 1, "grant_kind": "profile_counter", "profile_key": "daily_key", "source": "guild_explorer"},
			{"label": "Battle Coin", "amount": 85, "grant_kind": "profile_counter", "profile_key": "battle_coin", "source": "guild_explorer"},
			{"label": "Contribution", "amount": 55, "grant_kind": "guild_contribution", "source": "guild_explorer"},
		],
	},
	{
		"id": "deep_12h",
		"title": "DEEP DELVE",
		"tier": "CRIMSON",
		"tag": "DELVE",
		"description": "Push deep into hostile territory where the relic beast can sense rare spoils.",
		"bonus_text": "Best long haul. High force required, but the guild monster helps your team break through.",
		"hours": 12,
		"force_requirement": 14500,
		"reward_rows": [
			{"label": "Gold", "amount": 9800, "grant_kind": "profile_counter", "profile_key": "gold", "source": "guild_explorer"},
			{"label": "Daily Key", "amount": 1, "grant_kind": "profile_counter", "profile_key": "daily_key", "source": "guild_explorer"},
			{"label": "Attendance Ticket", "amount": 2, "grant_kind": "profile_counter", "profile_key": "attendance_tickets", "source": "guild_explorer"},
			{"label": "Battle Coin", "amount": 140, "grant_kind": "profile_counter", "profile_key": "battle_coin", "source": "guild_explorer"},
			{"label": "Contribution", "amount": 90, "grant_kind": "guild_contribution", "source": "guild_explorer"},
		],
	},
]
const GUILD_EXPLORER_MAX_SLOTS := 2
const GUILD_EXPLORER_SECOND_SLOT_UNLOCK_LEVEL := 3
const GUILD_EXPLORER_BONUS_HAUL_THRESHOLD_RATIO := 1.25
const GUILD_EXPLORER_BONUS_HAUL_REWARD_PCT := 20
const DEFAULT_QUEST_PROGRESS := {
	"cleared_stage_ids": [],
	"perfect_stage_ids": [],
	"stage_reward_unlocks": {},
	"recent_stage_card_catalog_ids": [],
	"story_seen_event_ids": [],
	"boss_roulette_claimed_stage_ids": [],
	"pending_story_boss_roulette_spin": {},
	"pending_nav_context": {},
	"pending_return_context": {},
}

var player_profile: Dictionary = {}
var owned_cards: Array = []
var newly_acquired_card_ids: Array = []
var active_party: Array = []
var battle_party: Array = []
var hellgate_party: Array = []
var guild_party: Array = []
var guild_explorer_party: Array = []
var hellgate_state: Dictionary = {}
var guild_state: Dictionary = {}
var quest_progress: Dictionary = {}
var owned_equipment: Array = []
var equipped_items_by_card_id: Dictionary = {}
var save_guid: String = ""
var save_created_at: String = ""
var save_created_at_unix: int = 0
var save_last_loaded_version: int = 0
var _loaded_save_needs_resave := false
var pending_battle_config: Dictionary = {}
var pending_menu_return_context: Dictionary = {}
var pending_guild_return_context: Dictionary = {}
var _daily_roulette_scene_armed := false
var card_catalog = CardCatalogScript.new()
var items_catalog = ItemsCatalogScript.new()
var card_set_catalog = CardSetCatalogScript.new()
var recovered_card_battle_skill_keys: Dictionary = {}
var recovered_card_active_skill_defs: Dictionary = {}
var recovered_battle_skill_defs: Dictionary = {}
var summon_snapshot_data: Dictionary = {}
var card_drop_policy_data: Dictionary = {}
var battle_mode_config_cache: Dictionary = {}
var battle_mode_roster_pool_cache: Dictionary = {}
var hellgate_gate_catalog_cache: Dictionary = {}
var hellboss_encounter_catalog_cache: Dictionary = {}
var worldboss_raid_catalog_cache: Dictionary = {}
var social_friends_catalog_cache: Dictionary = {}
var attendance_calendar_config_cache: Dictionary = {}
var attendance_calendar_config_loaded := false
var _notification_bridge := AndroidNotificationBridgeScript.new()
var _push_notification_reschedule_queued := false
var debug_tools_recent_actions: Array[String] = []
var _summon_candidate_cache: Dictionary = {}
var _eligible_stage_family_root_ids_cache: Array = []
var _online_social_cache: Dictionary = {}
var _online_social_auth: Dictionary = {}
var _online_social_busy := false
var _online_social_request_generation := 0
var menu_bgm_player: AudioStreamPlayer
var menu_bgm_base_volume_db := -6.0
var menu_bgm_restore_volume_db := -6.0
var menu_bgm_duck_volume_db := -18.0
var menu_bgm_is_ducked := false
var menu_bgm_volume_tween: Tween


func _ready() -> void:
	_ensure_menu_bgm_player()
	_ensure_recovered_battle_skill_tables()
	_apply_fresh_account_export_reset_if_needed()
	load_persistent_state()
	_load_online_social_local_state()
	_setup_push_notification_scheduler()


func _exit_tree() -> void:
	_kill_menu_bgm_volume_tween()
	if menu_bgm_player != null and is_instance_valid(menu_bgm_player):
		menu_bgm_player.stop()
	if card_catalog != null and card_catalog.has_method("clear_runtime_caches"):
		card_catalog.call("clear_runtime_caches")


func _setup_push_notification_scheduler() -> void:
	var callback := Callable(self, "_queue_push_notification_reschedule")
	if not player_profile_changed.is_connected(callback):
		player_profile_changed.connect(callback)
	if not social_state_changed.is_connected(callback):
		social_state_changed.connect(callback)
	_queue_push_notification_reschedule()


func _queue_push_notification_reschedule() -> void:
	if _push_notification_reschedule_queued:
		return
	_push_notification_reschedule_queued = true
	call_deferred("_run_push_notification_reschedule")


func _run_push_notification_reschedule() -> void:
	_push_notification_reschedule_queued = false
	_reschedule_push_notifications()


func _push_profile_keys() -> Array:
	return PUSH_NOTIFICATION_PROFILE_KEYS.duplicate(true)


func _push_notification_permission_label(state: String) -> String:
	match state:
		"granted":
			return "ALLOWED"
		"not_required":
			return "AUTO-ALLOWED"
		"requested":
			return "REQUEST SENT"
		"denied":
			return "ALLOW NEEDED"
		"missing_activity":
			return "OPEN ON DEVICE"
		"android_only":
			return "ANDROID APK ONLY"
		_:
			return "CHECK DEVICE"


func _push_notification_next_unix(seconds_until: int) -> int:
	if seconds_until <= 0:
		return 0
	return int(Time.get_unix_time_from_system()) + seconds_until


func _push_notification_row(
	definition: Dictionary,
	enabled: bool,
	available_now: bool,
	status_text: String,
	next_unix: int,
	notification_ids: Array,
	schedule_entries: Array
) -> Dictionary:
	return {
		"id": str(definition.get("id", "")),
		"group_id": str(definition.get("group_id", "daily")),
		"profile_key": str(definition.get("profile_key", "")),
		"title": str(definition.get("title", "PUSH")),
		"description": str(definition.get("description", "")),
		"enabled": enabled,
		"available_now": available_now,
		"status_text": status_text,
		"next_unix": next_unix,
		"notification_ids": notification_ids.duplicate(true),
		"schedule_entries": schedule_entries.duplicate(true),
		"android_only": true,
		"channel": str(definition.get("channel", "daily")),
	}


func _push_notification_schedule_entry(id: String, title: String, body: String, unix_time: int, channel: String) -> Dictionary:
	return {
		"id": id,
		"title": title,
		"body": body,
		"unix_time": unix_time,
		"channel": channel,
	}


func _push_update_release_key(update_info: Dictionary) -> String:
	var latest_version := str(update_info.get("latest_version", update_info.get("version", ""))).strip_edges()
	var latest_code := _safe_int(update_info.get("latest_version_code", update_info.get("version_code", 0)), 0)
	var platform := str(update_info.get("platform", update_info.get("platform_key", "apk"))).strip_edges().to_lower()
	if platform == "":
		platform = "apk"
	if latest_code > 0 and latest_version != "":
		return "%s:%s:%d" % [platform, latest_version, latest_code]
	if latest_version != "":
		return "%s:%s" % [platform, latest_version]
	if latest_code > 0:
		return "%s:%d" % [platform, latest_code]
	return ""


func _push_update_notification_id(release_key: String) -> String:
	var clean_key := release_key.strip_edges().to_lower()
	for token in ["://", "/", "\\", " ", ".", ":", ";", "?", "&", "=", "#", "%", "@", "!", "$", "'", "\"", "(", ")", "[", "]", "{", "}"]:
		clean_key = clean_key.replace(str(token), "_")
	while clean_key.find("__") >= 0:
		clean_key = clean_key.replace("__", "_")
	while clean_key.begins_with("_"):
		clean_key = clean_key.substr(1)
	while clean_key.ends_with("_") and clean_key.length() > 0:
		clean_key = clean_key.substr(0, clean_key.length() - 1)
	if clean_key == "":
		clean_key = "release"
	if clean_key.length() > 80:
		clean_key = clean_key.substr(0, 80)
	return "push_apk_update_available_%s" % clean_key


func _sanitize_push_update_pending(value: Variant) -> Dictionary:
	var raw := _as_dictionary(value)
	if raw.is_empty():
		return {}
	var release_key := str(raw.get("release_key", "")).strip_edges()
	if release_key == "":
		return {}
	var notification_id := str(raw.get("notification_id", "")).strip_edges()
	if notification_id == "":
		notification_id = _push_update_notification_id(release_key)
	return {
		"release_key": release_key,
		"notification_id": notification_id,
		"title": str(raw.get("title", "Spirit Stones update available")).strip_edges(),
		"body": str(raw.get("body", "A newer tester build is ready on GitHub.")).strip_edges(),
		"unix_time": maxi(_safe_int(raw.get("unix_time", 0), 0), 0),
		"latest_version": str(raw.get("latest_version", "")).strip_edges(),
		"latest_version_code": maxi(_safe_int(raw.get("latest_version_code", 0), 0), 0),
		"platform": str(raw.get("platform", "apk")).strip_edges(),
		"release_page_url": str(raw.get("release_page_url", "")).strip_edges(),
		"required": _safe_bool(raw.get("required", false)),
	}


func _build_apk_update_push_row(definition: Dictionary, enabled: bool) -> Dictionary:
	var pending := _sanitize_push_update_pending(player_profile.get("push_update_available_pending", {}))
	var notification_ids: Array = []
	var schedule_entries: Array = []
	var next_unix := 0
	var status_text := "WAITING FOR GIT CHECK"
	if not pending.is_empty():
		var latest_version := str(pending.get("latest_version", "")).strip_edges()
		var release_label := latest_version if latest_version != "" else "UPDATE"
		var pending_unix := _safe_int(pending.get("unix_time", 0), 0)
		if pending_unix > int(Time.get_unix_time_from_system()):
			next_unix = pending_unix
			var notification_id := str(pending.get("notification_id", ""))
			notification_ids.append(notification_id)
			schedule_entries.append(_push_notification_schedule_entry(
				notification_id,
				str(pending.get("title", "Spirit Stones update available")),
				str(pending.get("body", "A newer tester build is ready on GitHub.")),
				pending_unix,
				"system"
			))
			status_text = "ALERT QUEUED %s" % release_label.to_upper()
		else:
			status_text = "LAST ALERT %s" % release_label.to_upper()
	elif str(player_profile.get("push_update_available_last_notified_key", "")).strip_edges() != "":
		status_text = "LAST ALERT SENT"
	return _push_notification_row(
		definition,
		enabled,
		false,
		status_text,
		next_unix,
		notification_ids,
		schedule_entries
	)


func _build_reset_push_row(definition: Dictionary, enabled: bool, available_now: bool, seconds_until_reset: int, body: String = "") -> Dictionary:
	var next_unix := _push_notification_next_unix(seconds_until_reset)
	var notification_ids: Array = []
	var schedule_entries: Array = []
	if not available_now and next_unix > 0:
		var notification_id := "push_%s" % str(definition.get("id", "row"))
		notification_ids.append(notification_id)
		schedule_entries.append(_push_notification_schedule_entry(
			notification_id,
			str(definition.get("title", "PUSH")),
			body if body != "" else "%s is ready again." % str(definition.get("title", "Reward")),
			next_unix,
			str(definition.get("channel", "daily"))
		))
	return _push_notification_row(
		definition,
		enabled,
		available_now,
		"AVAILABLE NOW" if available_now else "NEXT RESET %s" % _format_seconds_as_clock(seconds_until_reset),
		0 if available_now else next_unix,
		notification_ids,
		schedule_entries
	)


func request_push_notification_permission() -> String:
	return _notification_bridge.request_permission() if _notification_bridge != null else "android_only"


func get_push_notification_permission_state() -> String:
	return _notification_bridge.get_permission_state() if _notification_bridge != null else "android_only"


func show_push_notification_test() -> bool:
	return _notification_bridge.show_test_notification() if _notification_bridge != null else false


func debug_get_scheduled_push_notifications() -> Dictionary:
	return _notification_bridge.debug_get_scheduled_notifications() if _notification_bridge != null else {}


func schedule_apk_update_available_notification(update_info: Dictionary) -> Dictionary:
	var normalized := update_info.duplicate(true)
	if not _safe_bool(normalized.get("available", true)):
		return {
			"ok": false,
			"scheduled": false,
			"reason": "not_available",
		}
	var release_key := _push_update_release_key(normalized)
	if release_key == "":
		return {
			"ok": false,
			"scheduled": false,
			"reason": "missing_release_key",
		}
	if not _safe_bool(player_profile.get("push_all", true)) or not _safe_bool(player_profile.get("push_apk_update", true)):
		return {
			"ok": true,
			"scheduled": false,
			"reason": "disabled",
			"release_key": release_key,
		}
	var last_key := str(player_profile.get("push_update_available_last_notified_key", "")).strip_edges()
	if last_key == release_key:
		return {
			"ok": true,
			"scheduled": false,
			"already_sent": true,
			"release_key": release_key,
			"snapshot": get_push_notification_snapshot(),
		}
	var latest_version := str(normalized.get("latest_version", "new build")).strip_edges()
	if latest_version == "":
		latest_version = "new build"
	var latest_code := maxi(_safe_int(normalized.get("latest_version_code", 0), 0), 0)
	var required := _safe_bool(normalized.get("required", false))
	var platform_label := str(normalized.get("platform_label", "APK")).strip_edges()
	if platform_label == "":
		platform_label = "APK"
	var title := "Spirit Stones update available"
	var body := "%s %s is ready on GitHub. Open Notice > Game Updates to download." % [platform_label, latest_version]
	if latest_code > 0:
		body = "%s Build %d (%s) is ready on GitHub. Open Notice > Game Updates to download." % [platform_label, latest_code, latest_version]
	if required:
		body = "Required update: %s" % body
	var now_unix := int(Time.get_unix_time_from_system())
	var pending := {
		"release_key": release_key,
		"notification_id": _push_update_notification_id(release_key),
		"title": title,
		"body": body,
		"unix_time": now_unix + 1,
		"latest_version": latest_version,
		"latest_version_code": latest_code,
		"platform": str(normalized.get("platform", normalized.get("platform_key", "apk"))),
		"release_page_url": str(normalized.get("release_page_url", "")),
		"required": required,
	}
	if _notification_bridge == null:
		return {
			"ok": false,
			"scheduled": false,
			"reason": "missing_bridge",
			"release_key": release_key,
		}
	_notification_bridge.cancel_notifications_by_prefix("push_apk_update_available_")
	var scheduled := _notification_bridge.schedule_notification(
		str(pending.get("notification_id", "")),
		title,
		body,
		_safe_int(pending.get("unix_time", 0), 0),
		"system"
	)
	if not scheduled:
		return {
			"ok": false,
			"scheduled": false,
			"reason": "bridge_rejected",
			"release_key": release_key,
		}
	player_profile["push_update_available_last_notified_key"] = release_key
	player_profile["push_update_available_last_notified_at"] = now_unix
	player_profile["push_update_available_pending"] = pending
	save_game()
	player_profile_changed.emit()
	return {
		"ok": true,
		"scheduled": true,
		"already_sent": false,
		"release_key": release_key,
		"notification_id": str(pending.get("notification_id", "")),
		"snapshot": get_push_notification_snapshot(),
	}


func _audio_stream_has_property(stream: AudioStream, property_name: String) -> bool:
	if stream == null:
		return false
	for property_info: Dictionary in stream.get_property_list():
		if str(property_info.get("name", "")) == property_name:
			return true
	return false


func _set_audio_stream_looping(stream: AudioStream) -> void:
	if _audio_stream_has_property(stream, "loop"):
		stream.set("loop", true)


func _sanitize_main_menu_music_id(value: Variant) -> String:
	var track_id: String = str(value).strip_edges().to_lower()
	for definition_variant: Variant in MAIN_MENU_MUSIC_TRACK_DEFS:
		var definition := definition_variant as Dictionary
		if track_id == str(definition.get("id", "")):
			return track_id
	return MAIN_MENU_MUSIC_DEFAULT_ID


func _menu_bgm_stream_for_track_id(track_id: String) -> AudioStream:
	match _sanitize_main_menu_music_id(track_id):
		MAIN_MENU_MUSIC_SPLASH_PIANO_ID:
			return MENU_BGM_SPLASH_PIANO_STREAM
		_:
			return MENU_BGM_CLASSIC_STREAM


func _profile_volume_to_db(linear_volume: float, max_db: float = 0.0) -> float:
	var volume := clampf(linear_volume, 0.0, 1.0)
	if volume <= 0.001:
		return -80.0
	return max_db + linear_to_db(volume)


func is_music_enabled() -> bool:
	return _safe_bool(player_profile.get("music_enabled", true))


func is_sound_enabled() -> bool:
	return _safe_bool(player_profile.get("sound_enabled", true))


func get_music_volume_db(max_db: float = -6.0) -> float:
	if not is_music_enabled():
		return -80.0
	return _profile_volume_to_db(float(player_profile.get("music_volume", 1.0)), max_db)


func get_sound_volume_db(max_db: float = 0.0) -> float:
	if not is_sound_enabled():
		return -80.0
	return _profile_volume_to_db(float(player_profile.get("sound_volume", 1.0)), max_db)


func get_menu_bgm_track_defs() -> Array:
	var result: Array = []
	for definition_variant: Variant in MAIN_MENU_MUSIC_TRACK_DEFS:
		var definition := definition_variant as Dictionary
		result.append(definition.duplicate(true))
	return result


func get_main_menu_music_id() -> String:
	return _sanitize_main_menu_music_id(player_profile.get("main_menu_music_id", MAIN_MENU_MUSIC_DEFAULT_ID))


func set_main_menu_music_id(track_id: String) -> bool:
	var sanitized_id := _sanitize_main_menu_music_id(track_id)
	var previous_id := get_main_menu_music_id()
	player_profile["main_menu_music_id"] = sanitized_id
	if sanitized_id == previous_id:
		return true
	save_game()
	player_profile_changed.emit()
	return true


func get_menu_bgm_stream_for_track_id(track_id: String) -> AudioStream:
	return _menu_bgm_stream_for_track_id(track_id)


func get_selected_menu_bgm_stream() -> AudioStream:
	return _menu_bgm_stream_for_track_id(get_main_menu_music_id())


func ensure_selected_menu_bgm(volume_db: float = -6.0, bus_name: String = "Master") -> void:
	ensure_menu_bgm(get_selected_menu_bgm_stream(), volume_db, bus_name)


func adopt_menu_bgm_player(player: AudioStreamPlayer, volume_db: float = -6.0, bus_name: String = "Master") -> bool:
	if player == null or not is_instance_valid(player) or player.stream == null:
		return false
	var was_playing := player.playing
	var playback_position := player.get_playback_position()
	var existing_player := menu_bgm_player
	if existing_player != null and is_instance_valid(existing_player) and existing_player != player:
		existing_player.stop()
		existing_player.name = "OldMenuBgmPlayer"
		existing_player.queue_free()
	var parent := player.get_parent()
	if parent != self:
		if parent != null:
			parent.remove_child(player)
		add_child(player)
	player.name = "MenuBgmPlayer"
	menu_bgm_player = player
	_set_audio_stream_looping(player.stream)
	menu_bgm_base_volume_db = volume_db
	menu_bgm_restore_volume_db = volume_db
	menu_bgm_is_ducked = false
	menu_bgm_player.volume_db = volume_db
	menu_bgm_player.bus = bus_name
	if was_playing:
		if menu_bgm_player.playing:
			menu_bgm_player.seek(maxf(playback_position, 0.0))
		else:
			menu_bgm_player.play(maxf(playback_position, 0.0))
	return true


func _ensure_menu_bgm_player() -> void:
	if menu_bgm_player != null and is_instance_valid(menu_bgm_player):
		return
	menu_bgm_player = get_node_or_null("MenuBgmPlayer") as AudioStreamPlayer
	if menu_bgm_player == null:
		menu_bgm_player = AudioStreamPlayer.new()
		menu_bgm_player.name = "MenuBgmPlayer"
		add_child(menu_bgm_player)
	menu_bgm_player.bus = "Master"


func ensure_menu_bgm(stream: AudioStream, volume_db: float = -6.0, bus_name: String = "Master") -> void:
	if stream == null:
		return
	_ensure_menu_bgm_player()
	_set_audio_stream_looping(stream)
	menu_bgm_base_volume_db = volume_db
	if not menu_bgm_is_ducked:
		menu_bgm_restore_volume_db = volume_db
	menu_bgm_player.volume_db = menu_bgm_duck_volume_db if menu_bgm_is_ducked else volume_db
	menu_bgm_player.bus = bus_name
	var current_stream := menu_bgm_player.stream
	var same_stream := current_stream == stream
	if not same_stream and current_stream != null:
		var current_path := String(current_stream.resource_path)
		var next_path := String(stream.resource_path)
		same_stream = current_path != "" and current_path == next_path
	if same_stream and menu_bgm_player.playing:
		return
	menu_bgm_player.stream = stream
	menu_bgm_player.play()


func set_menu_bgm_volume(volume_db: float) -> bool:
	_ensure_menu_bgm_player()
	if menu_bgm_player == null or not is_instance_valid(menu_bgm_player) or not menu_bgm_player.playing:
		return false
	menu_bgm_base_volume_db = volume_db
	menu_bgm_restore_volume_db = volume_db
	if menu_bgm_is_ducked:
		menu_bgm_duck_volume_db = minf(menu_bgm_duck_volume_db, menu_bgm_restore_volume_db)
		return true
	_kill_menu_bgm_volume_tween()
	menu_bgm_player.volume_db = volume_db
	return true


func stop_menu_bgm() -> void:
	_kill_menu_bgm_volume_tween()
	menu_bgm_is_ducked = false
	menu_bgm_restore_volume_db = menu_bgm_base_volume_db
	if menu_bgm_player != null and is_instance_valid(menu_bgm_player) and menu_bgm_player.playing:
		menu_bgm_player.stop()


func duck_menu_bgm(target_volume_db: float = -18.0, tween_seconds: float = 0.2) -> bool:
	_ensure_menu_bgm_player()
	if menu_bgm_player == null or not is_instance_valid(menu_bgm_player) or not menu_bgm_player.playing:
		return false
	if not menu_bgm_is_ducked:
		menu_bgm_restore_volume_db = menu_bgm_player.volume_db
	menu_bgm_duck_volume_db = minf(target_volume_db, menu_bgm_restore_volume_db)
	menu_bgm_is_ducked = true
	_tween_menu_bgm_volume(menu_bgm_duck_volume_db, tween_seconds)
	return true


func restore_menu_bgm(tween_seconds: float = 0.2) -> bool:
	_ensure_menu_bgm_player()
	if menu_bgm_player == null or not is_instance_valid(menu_bgm_player):
		return false
	if not menu_bgm_is_ducked:
		return false
	menu_bgm_is_ducked = false
	_tween_menu_bgm_volume(menu_bgm_restore_volume_db, tween_seconds)
	return true


func _tween_menu_bgm_volume(target_volume_db: float, tween_seconds: float) -> void:
	if menu_bgm_player == null or not is_instance_valid(menu_bgm_player):
		return
	_kill_menu_bgm_volume_tween()
	if tween_seconds <= 0.0:
		menu_bgm_player.volume_db = target_volume_db
		return
	menu_bgm_volume_tween = create_tween()
	menu_bgm_volume_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	menu_bgm_volume_tween.tween_property(menu_bgm_player, "volume_db", target_volume_db, tween_seconds)


func _kill_menu_bgm_volume_tween() -> void:
	if menu_bgm_volume_tween != null and menu_bgm_volume_tween.is_valid():
		menu_bgm_volume_tween.kill()
	menu_bgm_volume_tween = null


func _safe_int(value: Variant, fallback: int = 0) -> int:
	match typeof(value):
		TYPE_INT:
			return value
		TYPE_FLOAT:
			return floori(value) if value >= 0.0 else ceili(value)
		TYPE_BOOL:
			return 1 if value else 0
		TYPE_STRING, TYPE_STRING_NAME:
			var text := str(value).strip_edges()
			return text.to_int() if text != "" else fallback
	return fallback


func _bounded_profile_counter_value(value: Variant, fallback: int = 0) -> int:
	return clampi(_safe_int(value, fallback), 0, MAX_PROFILE_COUNTER_VALUE)


func _set_profile_counter_bounded(profile_key: String, value: Variant) -> int:
	var clean_key := _canonical_profile_counter_key(profile_key)
	if clean_key == "":
		return 0
	var bounded := _bounded_profile_counter_value(value, 0)
	player_profile[clean_key] = bounded
	if OG_MIX_STONE_TO_SYNTHETIC_KEYS.has(clean_key):
		player_profile[str(OG_MIX_STONE_TO_SYNTHETIC_KEYS[clean_key])] = bounded
	return bounded


func _add_profile_counter_bounded(profile_key: String, amount: int) -> int:
	var clean_key := _canonical_profile_counter_key(profile_key)
	if clean_key == "":
		return 0
	var current := _bounded_profile_counter_value(player_profile.get(clean_key, 0), 0)
	return _set_profile_counter_bounded(clean_key, current + amount)


func _subtract_profile_counter_bounded(profile_key: String, amount: int) -> int:
	return _add_profile_counter_bounded(profile_key, -maxi(amount, 0))


func _canonical_profile_counter_key(raw_key: Variant) -> String:
	var key := str(raw_key).strip_edges()
	if key.is_empty():
		return ""
	if OG_PROFILE_COUNTER_ALIASES.has(key):
		return str(OG_PROFILE_COUNTER_ALIASES[key])
	var lower_key := key.to_lower()
	if OG_PROFILE_COUNTER_ALIASES.has(lower_key):
		return str(OG_PROFILE_COUNTER_ALIASES[lower_key])
	if lower_key.begins_with("superrandomkey"):
		var suffix := lower_key.substr("superrandomkey".length())
		var index := clampi(suffix.to_int(), 1, 6)
		return "super_random_key_%d" % index
	if lower_key.begins_with("super_random_key_"):
		var suffix := lower_key.substr("super_random_key_".length())
		var index := clampi(suffix.to_int(), 1, 6)
		return "super_random_key_%d" % index
	return key


func _super_random_key_index_for_profile_key(profile_key: String) -> int:
	if not profile_key.begins_with("super_random_key_"):
		return -1
	var suffix := profile_key.substr("super_random_key_".length())
	var index := suffix.to_int() - 1
	return index if index >= 0 and index < 6 else -1


func _profile_counter_value_with_alias(source: Dictionary, canonical_key: String, fallback: Variant) -> Variant:
	if source.has(canonical_key):
		return source.get(canonical_key)
	for alias_key_variant in OG_PROFILE_COUNTER_ALIASES.keys():
		var alias_key := str(alias_key_variant)
		if str(OG_PROFILE_COUNTER_ALIASES.get(alias_key_variant, "")) == canonical_key and source.has(alias_key):
			return source.get(alias_key)
	return fallback


func _sanitize_super_random_keys_with_aliases(source: Dictionary, fallback: Variant) -> Array:
	var keys := _sanitize_numeric_array(source.get("super_random_keys", fallback), 6, 0, 0)
	for index in range(6):
		var alias_keys := [
			"superRandomKey%d" % (index + 1),
			"superrandomkey%d" % (index + 1),
			"super_random_key_%d" % (index + 1),
		]
		for alias_key_variant in alias_keys:
			var alias_key := str(alias_key_variant)
			if source.has(alias_key):
				keys[index] = maxi(_safe_int(keys[index], 0), _safe_int(source.get(alias_key), 0))
	return keys


func _apply_og_inventory_profile_fields(profile: Dictionary, source: Dictionary, bridge_legacy: bool) -> Dictionary:
	for key_variant in OG_PROFILE_ALIAS_BRIDGE_KEYS:
		var key := str(key_variant)
		var fallback_value := _safe_int(profile.get(key, DEFAULT_PLAYER_PROFILE.get(key, 0)), 0)
		var raw_bridge_value: Variant = _profile_counter_value_with_alias(source, key, fallback_value)
		profile[key] = maxi(_safe_int(raw_bridge_value, fallback_value), 0)
	for key_variant in OG_PROFILE_COUNTER_KEYS:
		var key := str(key_variant)
		var default_value := _safe_int(DEFAULT_PLAYER_PROFILE.get(key, 0), 0)
		var raw_value: Variant = _profile_counter_value_with_alias(source, key, default_value)
		profile[key] = maxi(_safe_int(raw_value, default_value), 0)
	profile["super_random_keys"] = _sanitize_super_random_keys_with_aliases(source, profile.get("super_random_keys", DEFAULT_PLAYER_PROFILE.get("super_random_keys", [])))
	if bridge_legacy:
		profile["devil_free_ticket"] = maxi(_safe_int(profile.get("devil_free_ticket", 0), 0), _safe_int(source.get("safe_count", profile.get("safe_count", 0)), 0))
	for mix_key_variant in OG_MIX_STONE_TO_SYNTHETIC_KEYS.keys():
		var mix_key := str(mix_key_variant)
		var synthetic_key := str(OG_MIX_STONE_TO_SYNTHETIC_KEYS[mix_key_variant])
		var synthetic_value := _safe_int(source.get(synthetic_key, profile.get(synthetic_key, 0)), 0)
		if bridge_legacy or not source.has(mix_key):
			profile[mix_key] = maxi(_safe_int(profile.get(mix_key, 0), 0), synthetic_value)
		if bridge_legacy or not source.has(synthetic_key):
			profile[synthetic_key] = maxi(_safe_int(profile.get(synthetic_key, 0), 0), _safe_int(profile.get(mix_key, 0), 0))
	return profile


func get_local_datetime_dict() -> Dictionary:
	return Time.get_datetime_dict_from_system()


func get_local_date_stamp() -> String:
	return _date_stamp_from_datetime(get_local_datetime_dict())


func _daily_profile_reset_hour() -> int:
	return EconomyBalanceScript.daily_reset_hour() if EconomyBalanceScript != null else DEFAULT_DAILY_PROFILE_RESET_HOUR


func _weekly_profile_reset_iso_weekday() -> int:
	return EconomyBalanceScript.weekly_reset_iso_weekday() if EconomyBalanceScript != null else DEFAULT_WEEKLY_PROFILE_RESET_ISO_WEEKDAY


func _weekly_profile_reset_hour() -> int:
	return EconomyBalanceScript.weekly_reset_hour() if EconomyBalanceScript != null else DEFAULT_WEEKLY_PROFILE_RESET_HOUR


func get_local_daily_reset_stamp(reset_hour: int = 0) -> String:
	var normalized_reset_hour := clampi(reset_hour, 0, 23)
	var shifted_unix := int(Time.get_unix_time_from_system()) - normalized_reset_hour * 3600
	return _date_stamp_from_datetime(Time.get_datetime_dict_from_unix_time(shifted_unix))


func _is_leap_year(year: int) -> bool:
	return year % 4 == 0 and (year % 100 != 0 or year % 400 == 0)


func _days_in_month(year: int, month: int) -> int:
	match clampi(month, 1, 12):
		1, 3, 5, 7, 8, 10, 12:
			return 31
		4, 6, 9, 11:
			return 30
		2:
			return 29 if _is_leap_year(year) else 28
	return 30


func _shift_date_dict_by_days(datetime: Dictionary, day_offset: int) -> Dictionary:
	var year := _safe_int(datetime.get("year", 1970), 1970)
	var month := clampi(_safe_int(datetime.get("month", 1), 1), 1, 12)
	var day := clampi(_safe_int(datetime.get("day", 1), 1), 1, _days_in_month(year, month))
	var remaining := day_offset
	while remaining > 0:
		day += 1
		if day > _days_in_month(year, month):
			day = 1
			month += 1
			if month > 12:
				month = 1
				year += 1
		remaining -= 1
	while remaining < 0:
		day -= 1
		if day < 1:
			month -= 1
			if month < 1:
				month = 12
				year -= 1
			day = _days_in_month(year, month)
		remaining += 1
	return {
		"year": year,
		"month": month,
		"day": day,
	}


func get_local_weekly_reset_stamp(reset_iso_weekday: int = 1, reset_hour: int = 0) -> String:
	var datetime := get_local_datetime_dict()
	var normalized_reset_hour := clampi(reset_hour, 0, 23)
	var target_weekday := clampi(reset_iso_weekday, 1, 7)
	var current_seconds := (
		clampi(_safe_int(datetime.get("hour", 0), 0), 0, 23) * 3600
		+ clampi(_safe_int(datetime.get("minute", 0), 0), 0, 59) * 60
		+ clampi(_safe_int(datetime.get("second", 0), 0), 0, 59)
	)
	var effective_date := datetime
	if current_seconds < normalized_reset_hour * 3600:
		effective_date = _shift_date_dict_by_days(datetime, -1)
	var current_weekday := clampi(_safe_int(datetime.get("weekday", 0), 0), 0, 6)
	var iso_weekday := current_weekday if current_weekday > 0 else 7
	if current_seconds < normalized_reset_hour * 3600:
		iso_weekday -= 1
		if iso_weekday < 1:
			iso_weekday = 7
	var days_since_reset := posmod(iso_weekday - target_weekday, 7)
	return _date_stamp_from_datetime(_shift_date_dict_by_days(effective_date, -days_since_reset))


func get_local_time_bucket() -> String:
	var datetime := get_local_datetime_dict()
	var hour := _safe_int(datetime.get("hour", 12), 12)
	if hour < LOCAL_TIME_BUCKET_MORNING_START_HOUR:
		return "night"
	if hour < LOCAL_TIME_BUCKET_DAY_START_HOUR:
		return "morning"
	if hour < LOCAL_TIME_BUCKET_EVENING_START_HOUR:
		return "day"
	if hour < LOCAL_TIME_BUCKET_NIGHT_START_HOUR:
		return "evening"
	return "night"


func get_seconds_until_next_local_time_bucket() -> int:
	var datetime := get_local_datetime_dict()
	var hour := clampi(_safe_int(datetime.get("hour", 0), 0), 0, 23)
	var minute := clampi(_safe_int(datetime.get("minute", 0), 0), 0, 59)
	var second := clampi(_safe_int(datetime.get("second", 0), 0), 0, 59)
	var current_seconds := hour * 3600 + minute * 60 + second
	var boundaries := [
		LOCAL_TIME_BUCKET_MORNING_START_HOUR * 3600,
		LOCAL_TIME_BUCKET_DAY_START_HOUR * 3600,
		LOCAL_TIME_BUCKET_EVENING_START_HOUR * 3600,
		LOCAL_TIME_BUCKET_NIGHT_START_HOUR * 3600,
		24 * 3600 + LOCAL_TIME_BUCKET_MORNING_START_HOUR * 3600,
	]
	for boundary in boundaries:
		var boundary_seconds := int(boundary)
		if boundary_seconds > current_seconds:
			return maxi(boundary_seconds - current_seconds, 1)
	return 1


func get_seconds_until_next_local_reset(reset_hour: int) -> int:
	var datetime := get_local_datetime_dict()
	var current_seconds := (
		clampi(_safe_int(datetime.get("hour", 0), 0), 0, 23) * 3600
		+ clampi(_safe_int(datetime.get("minute", 0), 0), 0, 59) * 60
		+ clampi(_safe_int(datetime.get("second", 0), 0), 0, 59)
	)
	var reset_seconds := clampi(reset_hour, 0, 23) * 3600
	if current_seconds < reset_seconds:
		return maxi(reset_seconds - current_seconds, 1)
	return maxi((24 * 3600 - current_seconds) + reset_seconds, 1)


func get_seconds_until_next_local_weekly_reset(reset_weekday: int, reset_hour: int) -> int:
	var datetime := get_local_datetime_dict()
	var current_weekday := clampi(_safe_int(datetime.get("weekday", 0), 0), 0, 6)
	var iso_weekday := current_weekday if current_weekday > 0 else 7
	var target_weekday := clampi(reset_weekday, 1, 7)
	var days_until := target_weekday - iso_weekday
	var current_seconds := (
		clampi(_safe_int(datetime.get("hour", 0), 0), 0, 23) * 3600
		+ clampi(_safe_int(datetime.get("minute", 0), 0), 0, 59) * 60
		+ clampi(_safe_int(datetime.get("second", 0), 0), 0, 59)
	)
	var reset_seconds := clampi(reset_hour, 0, 23) * 3600
	if days_until < 0 or (days_until == 0 and current_seconds >= reset_seconds):
		days_until += 7
	var seconds_until := days_until * 24 * 3600 + reset_seconds - current_seconds
	return maxi(seconds_until, 1)


func _format_seconds_as_clock(total_seconds: int) -> String:
	var seconds := maxi(total_seconds, 0)
	var hours := floori(float(seconds) / 3600.0)
	var minutes := floori(float(seconds % 3600) / 60.0)
	var remain_seconds := int(seconds % 60)
	return "%02d:%02d:%02d" % [hours, minutes, remain_seconds]


func _find_free_daily_summon_offer() -> Dictionary:
	var summon_snapshot := get_summon_snapshot()
	var tabs := _as_dictionary(summon_snapshot.get("tabs", {}))
	for tab_key_variant in tabs.keys():
		var tab_id := str(tab_key_variant)
		var tab_snapshot := _as_dictionary(tabs.get(tab_id, {}))
		var offers_variant: Variant = tab_snapshot.get("offers", [])
		if offers_variant is not Array:
			continue
		for offer_variant in offers_variant:
			var offer := _as_dictionary(offer_variant)
			if _safe_bool(offer.get("free_daily", false)):
				offer["tab_id"] = tab_id
				return offer
	return {}


func _build_guild_explorer_push_row(definition: Dictionary, enabled: bool) -> Dictionary:
	var snapshot := get_guild_explorer_snapshot()
	var slots_variant: Variant = snapshot.get("slots", [])
	var notification_ids: Array = []
	var schedule_entries: Array = []
	var active_slot_count := 0
	var ready_now := false
	var earliest_ready_at := 0
	var earliest_remaining := 0
	if slots_variant is Array:
		for slot_variant in slots_variant:
			var slot := _as_dictionary(slot_variant)
			var slot_index := clampi(_safe_int(slot.get("slot_index", notification_ids.size()), 0), 0, 9)
			if not _safe_bool(slot.get("active", false)):
				continue
			active_slot_count += 1
			if _safe_bool(slot.get("ready", false)):
				ready_now = true
				continue
			var ready_at := _safe_int(slot.get("ready_at", 0), 0)
			if ready_at <= int(Time.get_unix_time_from_system()):
				ready_now = true
				continue
			var remaining := maxi(_safe_int(slot.get("remaining_seconds", 0), 0), 0)
			if earliest_ready_at <= 0 or ready_at < earliest_ready_at:
				earliest_ready_at = ready_at
				earliest_remaining = remaining
			var slot_label := str(slot.get("slot_label", "Explorer Team"))
			var mission := _as_dictionary(slot.get("active_mission", {}))
			var mission_title := str(mission.get("title", "mission"))
			var notification_id := "push_guild_explorer_slot_%d" % slot_index
			notification_ids.append(notification_id)
			schedule_entries.append(_push_notification_schedule_entry(
				notification_id,
				str(definition.get("title", "Guild Explorer Return")),
				"%s returned from %s." % [slot_label, mission_title],
				ready_at,
				str(definition.get("channel", "guild"))
			))
	if ready_now:
		return _push_notification_row(definition, enabled, true, "AVAILABLE NOW", 0, [], [])
	if active_slot_count <= 0:
		return _push_notification_row(definition, enabled, false, "NO ACTIVE TEAM", 0, [], [])
	return _push_notification_row(
		definition,
		enabled,
		false,
		"RETURNS IN %s" % _format_seconds_as_clock(earliest_remaining),
		earliest_ready_at,
		notification_ids,
		schedule_entries
	)


func _build_push_notification_rows() -> Array:
	refresh_time_gated_profile_state(false, false)
	var profile := player_profile.duplicate(true)
	var rows: Array = []
	for definition_variant in PUSH_NOTIFICATION_ROW_DEFS:
		var definition := _as_dictionary(definition_variant)
		var profile_key := str(definition.get("profile_key", ""))
		var enabled := _safe_bool(profile.get(profile_key, true))
		var row_id := str(definition.get("id", ""))
		match row_id:
			"apk_update_available":
				rows.append(_build_apk_update_push_row(definition, enabled))
			"guild_explorer_return":
				rows.append(_build_guild_explorer_push_row(definition, enabled))
			"shop_free_gems_reset":
				rows.append(_build_reset_push_row(
					definition,
					enabled,
					not has_claimed_shop_free_pack(),
					get_seconds_until_next_local_reset(_daily_profile_reset_hour()),
					"Your free shop gems are ready again."
				))
			"free_summon_reset":
				var offer := _find_free_daily_summon_offer()
				var free_available := _safe_bool(offer.get("free_available", false))
				if offer.is_empty():
					rows.append(_push_notification_row(definition, enabled, false, "NO FREE SUMMON", 0, [], []))
				else:
					rows.append(_build_reset_push_row(
						definition,
						enabled,
						free_available,
						get_seconds_until_next_local_reset(_daily_profile_reset_hour()),
						"Your free daily summon is ready again."
					))
			"guild_attendance_reset":
				rows.append(_build_reset_push_row(
					definition,
					enabled,
					not _safe_bool(guild_state.get("attendance_claimed", false)),
					get_seconds_until_next_local_reset(_daily_profile_reset_hour()),
					"Guild attendance can be claimed again."
				))
			"daily_missions_reset":
				var daily_snapshot := get_daily_mission_snapshot()
				var daily_available := _safe_int(daily_snapshot.get("claimable_count", 0), 0) > 0 or _safe_bool(daily_snapshot.get("completion_available", false))
				rows.append(_build_reset_push_row(
					definition,
					enabled,
					daily_available,
					_safe_int(daily_snapshot.get("seconds_until_reset", get_seconds_until_next_local_reset(_daily_profile_reset_hour())), get_seconds_until_next_local_reset(_daily_profile_reset_hour())),
					"Daily mission rewards refreshed."
				))
			"weekly_missions_reset":
				var weekly_snapshot := get_weekly_mission_snapshot()
				var weekly_available := _safe_int(weekly_snapshot.get("claimable_count", 0), 0) > 0 or _safe_bool(weekly_snapshot.get("completion_available", false))
				rows.append(_build_reset_push_row(
					definition,
					enabled,
					weekly_available,
					_safe_int(weekly_snapshot.get("seconds_until_reset", get_seconds_until_next_local_weekly_reset(_weekly_profile_reset_iso_weekday(), _weekly_profile_reset_hour())), get_seconds_until_next_local_weekly_reset(_weekly_profile_reset_iso_weekday(), _weekly_profile_reset_hour())),
					"Weekly mission rewards refreshed."
				))
			"hellgate_daily_reward_reset":
				var hellgate_snapshot := get_hellgate_reward_snapshot()
				rows.append(_build_reset_push_row(
					definition,
					enabled,
					_safe_bool(hellgate_snapshot.get("daily_available", false)),
					_safe_int(hellgate_snapshot.get("seconds_until_daily_reset", get_seconds_until_next_local_reset(_daily_profile_reset_hour())), get_seconds_until_next_local_reset(_daily_profile_reset_hour())),
					"Hellgate daily rewards refreshed."
				))
			"hellgate_weekly_reward_reset":
				var hellgate_snapshot_weekly := get_hellgate_reward_snapshot()
				rows.append(_build_reset_push_row(
					definition,
					enabled,
					_safe_bool(hellgate_snapshot_weekly.get("any_weekly_available", hellgate_snapshot_weekly.get("weekly_available", false))),
					_safe_int(hellgate_snapshot_weekly.get("seconds_until_weekly_reset", get_seconds_until_next_local_weekly_reset(_weekly_profile_reset_iso_weekday(), _weekly_profile_reset_hour())), get_seconds_until_next_local_weekly_reset(_weekly_profile_reset_iso_weekday(), _weekly_profile_reset_hour())),
					"Hellgate weekly rewards refreshed."
				))
			"battle_mode_daily_reward_reset":
				var battle_snapshot := get_battle_reward_snapshot()
				rows.append(_build_reset_push_row(
					definition,
					enabled,
					_safe_bool(battle_snapshot.get("daily_available", false)),
					_safe_int(battle_snapshot.get("seconds_until_daily_reset", get_seconds_until_next_local_reset(_daily_profile_reset_hour())), get_seconds_until_next_local_reset(_daily_profile_reset_hour())),
					"Battle Mode daily rewards refreshed."
				))
			"battle_mode_weekly_reward_reset":
				var battle_snapshot_weekly := get_battle_reward_snapshot()
				rows.append(_build_reset_push_row(
					definition,
					enabled,
					_safe_bool(battle_snapshot_weekly.get("weekly_available", false)),
					_safe_int(battle_snapshot_weekly.get("seconds_until_weekly_reset", get_seconds_until_next_local_weekly_reset(_weekly_profile_reset_iso_weekday(), _weekly_profile_reset_hour())), get_seconds_until_next_local_weekly_reset(_weekly_profile_reset_iso_weekday(), _weekly_profile_reset_hour())),
					"Battle Mode weekly rewards refreshed."
				))
			"guild_war_weekly_reward_reset":
				var war_snapshot := get_guild_state()
				var war_info := _as_dictionary(war_snapshot.get("war", {}))
				rows.append(_build_reset_push_row(
					definition,
					enabled,
					_safe_bool(war_info.get("reward_available", false)),
					_safe_int(war_info.get("seconds_until_reset", get_seconds_until_next_local_weekly_reset(_weekly_profile_reset_iso_weekday(), _weekly_profile_reset_hour())), get_seconds_until_next_local_weekly_reset(_weekly_profile_reset_iso_weekday(), _weekly_profile_reset_hour())),
					"Guild War weekly rewards refreshed."
				))
	return rows


func get_push_notification_snapshot() -> Dictionary:
	var rows := _build_push_notification_rows()
	var permission_state := get_push_notification_permission_state()
	return {
		"android_supported": OS.has_feature("android"),
		"permission_state": permission_state,
		"permission_label": _push_notification_permission_label(permission_state),
		"master_enabled": _safe_bool(player_profile.get("push_all", true)),
		"rows": rows,
	}


func _reschedule_push_notifications() -> void:
	if _notification_bridge == null:
		return
	var snapshot := get_push_notification_snapshot()
	var master_enabled := _safe_bool(snapshot.get("master_enabled", true))
	var rows_variant: Variant = snapshot.get("rows", [])
	if rows_variant is not Array:
		rows_variant = []
	for definition_variant in PUSH_NOTIFICATION_ROW_DEFS:
		var definition := _as_dictionary(definition_variant)
		_notification_bridge.cancel_notifications_by_prefix("push_%s" % str(definition.get("id", "")))
	for slot_index in range(4):
		_notification_bridge.cancel_notifications_by_prefix("push_guild_explorer_slot_%d" % slot_index)
	if not master_enabled:
		return
	if rows_variant is not Array:
		return
	for row_variant in rows_variant:
		var row := _as_dictionary(row_variant)
		if not _safe_bool(row.get("enabled", true)):
			continue
		if _safe_bool(row.get("available_now", false)):
			continue
		var schedule_entries_variant: Variant = row.get("schedule_entries", [])
		if schedule_entries_variant is not Array:
			continue
		for entry_variant in schedule_entries_variant:
			var entry := _as_dictionary(entry_variant)
			var unix_time := _safe_int(entry.get("unix_time", 0), 0)
			if unix_time <= int(Time.get_unix_time_from_system()):
				continue
			_notification_bridge.schedule_notification(
				str(entry.get("id", "")),
				str(entry.get("title", "Spirit Stones")),
				str(entry.get("body", "")),
				unix_time,
				str(entry.get("channel", "daily"))
			)


func _date_stamp_from_datetime(datetime: Dictionary) -> String:
	var year := _safe_int(datetime.get("year", 1970), 1970)
	var month := clampi(_safe_int(datetime.get("month", 1), 1), 1, 12)
	var day := clampi(_safe_int(datetime.get("day", 1), 1), 1, 31)
	return "%04d-%02d-%02d" % [year, month, day]


func _daily_mission_definitions() -> Array:
	var config: Dictionary = EconomyBalanceScript.daily_mission_config()
	var missions_variant: Variant = config.get("missions", [])
	return (missions_variant as Array).duplicate(true) if missions_variant is Array else []


func _weekly_mission_definitions() -> Array:
	var config: Dictionary = EconomyBalanceScript.weekly_mission_config()
	var missions_variant: Variant = config.get("missions", [])
	return (missions_variant as Array).duplicate(true) if missions_variant is Array else []


func _achievement_definitions() -> Array:
	var config: Dictionary = EconomyBalanceScript.achievement_config()
	var entries_variant: Variant = config.get("entries", [])
	return (entries_variant as Array).duplicate(true) if entries_variant is Array else []


func _format_mission_counter_text(template_variant: Variant, target: int, fallback: String = "") -> String:
	var template: String = fallback
	if template_variant != null:
		template = str(template_variant)
	if template.strip_edges() == "":
		template = fallback
	if template.find("%") == -1:
		return template
	return template % [target]


func _default_mission_entry_map(definitions: Array) -> Dictionary:
	var result: Dictionary = {}
	for mission_variant in definitions:
		var mission: Dictionary = _as_dictionary(mission_variant)
		var mission_id: String = str(mission.get("id", "")).strip_edges()
		if mission_id == "":
			continue
		result[mission_id] = {
			"progress": 0,
			"claimed": false,
		}
	return result


func _default_daily_mission_missions() -> Dictionary:
	return _default_mission_entry_map(_daily_mission_definitions())


func _default_weekly_mission_missions() -> Dictionary:
	return _default_mission_entry_map(_weekly_mission_definitions())


func _default_achievement_claims() -> Dictionary:
	var result: Dictionary = {}
	for achievement_variant in _achievement_definitions():
		var achievement: Dictionary = _as_dictionary(achievement_variant)
		var achievement_id: String = str(achievement.get("id", "")).strip_edges()
		if achievement_id == "":
			continue
		result[achievement_id] = {
			"claimed": false,
		}
	return result


func _default_activity_totals() -> Dictionary:
	return {
		"quest_battle_clear": 0,
		"enchant_card": 0,
		"evolve_card": 0,
		"devil_castle_enter": 0,
		"battle_mode_clear": 0,
		"battle_mode_win": 0,
		"guild_war_clear": 0,
		"guild_war_win": 0,
		"guild_war_damage": 0,
		"hellgate_clear": 0,
		"worldboss_attack": 0,
		"worldboss_damage": 0,
		"worldboss_block": 0,
		"raid_attack": 0,
		"raid_damage": 0,
		"bossraid_attack": 0,
		"bossraid_damage": 0,
		"daily_dungeon_clear": 0,
		"daily_dungeon_chaos_clear": 0,
		"daily_dungeon_mastery_xp": 0,
		"summon_card": 0,
		"summon_item": 0,
		"summon_special": 0,
		"attendance_check_in": 0,
	}


func _sanitize_mission_progress_state(state_variant: Variant, default_missions: Dictionary) -> Dictionary:
	var incoming: Dictionary = _as_dictionary(state_variant)
	var incoming_missions: Dictionary = _as_dictionary(incoming.get("missions", {}))
	var missions: Dictionary = {}
	for mission_id: String in default_missions.keys():
		var mission_state: Dictionary = _as_dictionary(incoming_missions.get(mission_id, {}))
		missions[mission_id] = {
			"progress": maxi(_safe_int(mission_state.get("progress", 0), 0), 0),
			"claimed": _safe_bool(mission_state.get("claimed", false)),
		}
	return {
		"reset_stamp": str(incoming.get("reset_stamp", "")).strip_edges(),
		"completion_claimed": _safe_bool(incoming.get("completion_claimed", false)),
		"missions": missions,
	}


func _sanitize_daily_mission_state(state_variant: Variant) -> Dictionary:
	return _sanitize_mission_progress_state(state_variant, _default_daily_mission_missions())


func _sanitize_weekly_mission_state(state_variant: Variant) -> Dictionary:
	return _sanitize_mission_progress_state(state_variant, _default_weekly_mission_missions())


func _sanitize_achievement_state(state_variant: Variant) -> Dictionary:
	var incoming: Dictionary = _as_dictionary(state_variant)
	var incoming_claimed: Dictionary = _as_dictionary(incoming.get("claimed", {}))
	var claimed: Dictionary = {}
	for achievement_id: String in _default_achievement_claims().keys():
		var claim_state: Dictionary = _as_dictionary(incoming_claimed.get(achievement_id, {}))
		claimed[achievement_id] = {
			"claimed": _safe_bool(claim_state.get("claimed", false)),
		}
	return {"claimed": claimed}


func _sanitize_attendance_state(state_variant: Variant) -> Dictionary:
	var incoming: Dictionary = _as_dictionary(state_variant)
	var claimed_days: Array = []
	var claimed_variant: Variant = incoming.get("cycle_claimed_days", [])
	if claimed_variant is Array:
		for day_variant: Variant in claimed_variant:
			var day := maxi(_safe_int(day_variant, 0), 0)
			if day <= 0 or claimed_days.has(day):
				continue
			claimed_days.append(day)
	return {
		"event_id": str(incoming.get("event_id", "")).strip_edges(),
		"cycle_key": str(incoming.get("cycle_key", "")).strip_edges(),
		"last_claim_reset_stamp": str(incoming.get("last_claim_reset_stamp", "")).strip_edges(),
		"current_day": maxi(_safe_int(incoming.get("current_day", 0), 0), 0),
		"cycle_claimed_days": claimed_days,
		"last_claimed_day": maxi(_safe_int(incoming.get("last_claimed_day", 0), 0), 0),
		"total_claims": maxi(_safe_int(incoming.get("total_claims", 0), 0), 0),
	}


func _new_daily_roulette_state() -> Dictionary:
	return {
		"last_spin_reset_stamp": "",
		"pending_spin": {},
	}


func _daily_roulette_reward_rows() -> Array:
	var rows: Array = []
	for row_variant: Variant in DAILY_ROULETTE_REWARD_ROWS:
		if row_variant is Dictionary:
			rows.append((row_variant as Dictionary).duplicate(true))
	return rows


func _daily_roulette_reward_row_for_number(reward_number: int) -> Dictionary:
	if reward_number < 1 or reward_number > DAILY_ROULETTE_REWARD_ROWS.size():
		return {}
	var row_variant: Variant = DAILY_ROULETTE_REWARD_ROWS[reward_number - 1]
	return (row_variant as Dictionary).duplicate(true) if row_variant is Dictionary else {}


func _daily_roulette_result_is_win(reward_number: int) -> bool:
	return reward_number >= 1 and reward_number <= mini(DAILY_ROULETTE_WIN_COUNT, DAILY_ROULETTE_REWARD_ROWS.size())


func _daily_roulette_reward_amounts() -> Array:
	var amounts: Array = []
	for row_variant: Variant in DAILY_ROULETTE_REWARD_ROWS:
		var row: Dictionary = _as_dictionary(row_variant)
		amounts.append(maxi(_safe_int(row.get("amount", 0), 0), 0))
	return amounts


func _sanitize_daily_roulette_reward_list(list_variant: Variant) -> Array:
	var defaults := _daily_roulette_reward_amounts()
	var source: Array = (list_variant as Array).duplicate(true) if list_variant is Array else []
	var result: Array = []
	for index in range(defaults.size()):
		var fallback_amount := _safe_int(defaults[index], 0)
		var raw_amount: Variant = source[index] if index < source.size() else fallback_amount
		result.append(maxi(_safe_int(raw_amount, fallback_amount), 0))
	return result


func _sanitize_daily_roulette_pending_spin(spin_variant: Variant, current_reset_stamp: String = "") -> Dictionary:
	var incoming: Dictionary = _as_dictionary(spin_variant)
	if incoming.is_empty():
		return {}
	var reset_stamp := str(incoming.get("reset_stamp", incoming.get("daily_reset_stamp", ""))).strip_edges()
	if reset_stamp == "" and current_reset_stamp != "":
		reset_stamp = current_reset_stamp
	if current_reset_stamp != "" and reset_stamp != current_reset_stamp:
		return {}
	var reward_number := _safe_int(incoming.get("reward_number", 0), 0)
	if reward_number < 1 or reward_number > DAILY_ROULETTE_RESULT_COUNT:
		return {}
	var is_win := _daily_roulette_result_is_win(reward_number)
	var reward_grant := _daily_roulette_reward_row_for_number(reward_number) if is_win else {}
	var reward_amount := maxi(_safe_int(reward_grant.get("amount", incoming.get("reward_amount", 0)), 0), 0) if is_win else 0
	return {
		"reset_stamp": reset_stamp,
		"started_unix": maxi(_safe_int(incoming.get("started_unix", 0), 0), 0),
		"reward_number": reward_number,
		"is_win": is_win,
		"reward_amount": reward_amount,
		"reward_list": _sanitize_daily_roulette_reward_list(incoming.get("reward_list", _daily_roulette_reward_amounts())),
		"reward_grant": reward_grant,
	}


func _sanitize_daily_roulette_state(state_variant: Variant, current_reset_stamp: String = "") -> Dictionary:
	var incoming: Dictionary = _as_dictionary(state_variant)
	var state := _new_daily_roulette_state()
	state["last_spin_reset_stamp"] = str(incoming.get("last_spin_reset_stamp", "")).strip_edges()
	var pending_spin := _sanitize_daily_roulette_pending_spin(incoming.get("pending_spin", {}), current_reset_stamp)
	if not pending_spin.is_empty() and str(state.get("last_spin_reset_stamp", "")) == str(pending_spin.get("reset_stamp", "")):
		pending_spin = {}
	state["pending_spin"] = pending_spin
	return state


func _sanitize_activity_totals(state_variant: Variant) -> Dictionary:
	var defaults: Dictionary = _default_activity_totals()
	var incoming: Dictionary = _as_dictionary(state_variant)
	var totals: Dictionary = {}
	for event_key: String in defaults.keys():
		totals[event_key] = maxi(_safe_int(incoming.get(event_key, defaults[event_key]), defaults[event_key]), 0)
	return totals


func _daily_dungeon_config() -> Dictionary:
	return EconomyBalanceScript.daily_dungeon_config()


func _daily_dungeon_fallback_routes() -> Array:
	return [
		{
			"id": "easy_gold",
			"title": "Gold Vein",
			"short_title": "EASY",
			"subtitle": "Stable gold route",
			"frame": "daily_easy_box.png",
			"base_exp": 110,
			"base_gold": 1800,
			"tier_exp_step": 20,
			"tier_gold_step": 260,
			"enemy_health_base": 96,
			"enemy_health_step": 28,
			"enemy_damage_base": 14,
			"enemy_damage_step": 3,
			"enemy_sprites": ["monster_001.png", "monster_010.png", "monster_018.png"],
			"reward_rows": [{"grant_kind": "profile_counter", "profile_key": "gold", "amount": 650, "label": "Route Gold", "source": "daily_dungeon"}],
			"boost_reward_rows": [{"grant_kind": "profile_counter", "profile_key": "gold", "amount": 1400, "label": "Boost Gold", "source": "daily_dungeon_boost"}],
			"reward_slots": ["base_gold", "boost_gold", "perfect_gold"],
		},
		{
			"id": "normal_material",
			"title": "Forge Path",
			"short_title": "NORMAL",
			"subtitle": "Materials and equipment route",
			"frame": "daily_normal_box.png",
			"base_exp": 150,
			"base_gold": 2100,
			"tier_exp_step": 24,
			"tier_gold_step": 220,
			"enemy_health_base": 118,
			"enemy_health_step": 36,
			"enemy_damage_base": 17,
			"enemy_damage_step": 4,
			"enemy_sprites": ["monster_021.png", "monster_030.png", "monster_038.png"],
			"reward_rows": [{"grant_kind": "profile_counter", "profile_key": "item_ticket", "amount": 1, "label": "Item Ticket", "source": "daily_dungeon"}],
			"boost_reward_rows": [{"grant_kind": "random_equipment", "amount": 1, "label": "Boost Equipment", "source": "daily_dungeon_boost"}],
			"reward_slots": ["item_ticket", "boost_equipment", "perfect_material"],
		},
		{
			"id": "expert_exp",
			"title": "Moon Ascent",
			"short_title": "EXPERT",
			"subtitle": "Player and card growth route",
			"frame": "daily_expert_box.png",
			"base_exp": 240,
			"base_gold": 2300,
			"tier_exp_step": 44,
			"tier_gold_step": 180,
			"enemy_health_base": 152,
			"enemy_health_step": 46,
			"enemy_damage_base": 22,
			"enemy_damage_step": 5,
			"enemy_sprites": ["monster_052.png", "monster_055.png", "monster_060.png"],
			"reward_rows": [{"grant_kind": "profile_counter", "profile_key": "random_box", "amount": 1, "label": "Random Box", "source": "daily_dungeon"}],
			"boost_reward_rows": [{"grant_kind": "profile_counter", "profile_key": "super_random_box", "amount": 1, "label": "Boost Super Box", "source": "daily_dungeon_boost"}],
			"reward_slots": ["random_box", "boost_super_box", "perfect_exp"],
		},
		{
			"id": "chaos_mixed",
			"title": "Chaos Spiral",
			"short_title": "CHAOS",
			"subtitle": "Hard mixed reward route",
			"frame": "daily_chaos_box.png",
			"base_exp": 300,
			"base_gold": 3200,
			"tier_exp_step": 52,
			"tier_gold_step": 300,
			"enemy_health_base": 190,
			"enemy_health_step": 58,
			"enemy_damage_base": 28,
			"enemy_damage_step": 6,
			"enemy_sprites": ["monster_068.png", "monster_072.png", "boss_ill_004.png"],
			"reward_rows": [{"grant_kind": "profile_counter", "profile_key": "battle_coin", "amount": 34, "label": "Battle Coin", "source": "daily_dungeon"}],
			"boost_reward_rows": [{"grant_kind": "profile_counter", "profile_key": "battle_coin", "amount": 90, "label": "Boost Coin", "source": "daily_dungeon_boost"}],
			"reward_slots": ["battle_coin", "boost_box", "chaos_tier"],
		},
	]


func _daily_dungeon_route_definitions() -> Array:
	var routes_variant: Variant = _daily_dungeon_config().get("routes", [])
	var routes: Array = []
	if routes_variant is Array:
		for route_variant: Variant in routes_variant:
			if route_variant is Dictionary:
				var route := (route_variant as Dictionary).duplicate(true)
				var route_id := str(route.get("id", "")).strip_edges()
				if route_id == "":
					continue
				route["id"] = route_id
				routes.append(route)
	if routes.is_empty():
		return _daily_dungeon_fallback_routes()
	return routes


func _daily_dungeon_default_route_id() -> String:
	var routes := _daily_dungeon_route_definitions()
	if routes.is_empty():
		return "easy_gold"
	return str(_as_dictionary(routes[0]).get("id", "easy_gold"))


func _daily_dungeon_route_definition(route_id: String) -> Dictionary:
	var target_id := route_id.strip_edges()
	for route_variant: Variant in _daily_dungeon_route_definitions():
		var route := _as_dictionary(route_variant)
		if str(route.get("id", "")).strip_edges() == target_id:
			return route.duplicate(true)
	return {}


func _daily_dungeon_mastery_xp_per_level() -> int:
	return maxi(_safe_int(_daily_dungeon_config().get("mastery_xp_per_level", 100), 100), 25)


func _daily_dungeon_mastery_level_for_xp(mastery_xp: int) -> int:
	return maxi(int(floor(float(maxi(mastery_xp, 0)) / float(_daily_dungeon_mastery_xp_per_level()))) + 1, 1)


func _daily_dungeon_mastery_next_xp(level: int) -> int:
	return maxi(level, 1) * _daily_dungeon_mastery_xp_per_level()


func _new_daily_dungeon_route_state() -> Dictionary:
	return {
		"best_tier": 0,
		"mastery_xp": 0,
		"mastery_level": 1,
		"total_clears": 0,
		"perfect_clears": 0,
		"current_streak": 0,
		"best_streak": 0,
		"daily_clears": 0,
		"daily_boosts_used": 0,
		"discovered_reward_slots": [],
	}


func _sanitize_daily_dungeon_reward_slots(slots_variant: Variant) -> Array:
	var slots: Array = []
	if slots_variant is not Array:
		return slots
	for slot_variant: Variant in slots_variant:
		var slot_id := str(slot_variant).strip_edges()
		if slot_id == "" or slots.has(slot_id):
			continue
		slots.append(slot_id)
	return slots


func _sanitize_daily_dungeon_route_state(state_variant: Variant, reset_daily: bool) -> Dictionary:
	var incoming := _as_dictionary(state_variant)
	var state := _new_daily_dungeon_route_state()
	state["best_tier"] = maxi(_safe_int(incoming.get("best_tier", state["best_tier"]), state["best_tier"]), 0)
	state["mastery_xp"] = maxi(_safe_int(incoming.get("mastery_xp", state["mastery_xp"]), state["mastery_xp"]), 0)
	state["mastery_level"] = _daily_dungeon_mastery_level_for_xp(_safe_int(state["mastery_xp"], 0))
	state["total_clears"] = maxi(_safe_int(incoming.get("total_clears", state["total_clears"]), state["total_clears"]), 0)
	state["perfect_clears"] = maxi(_safe_int(incoming.get("perfect_clears", state["perfect_clears"]), state["perfect_clears"]), 0)
	state["current_streak"] = maxi(_safe_int(incoming.get("current_streak", state["current_streak"]), state["current_streak"]), 0)
	state["best_streak"] = maxi(
		_safe_int(incoming.get("best_streak", state["best_streak"]), _safe_int(state["best_streak"], 0)),
		_safe_int(state["current_streak"], 0)
	)
	state["daily_clears"] = 0 if reset_daily else maxi(_safe_int(incoming.get("daily_clears", state["daily_clears"]), state["daily_clears"]), 0)
	state["daily_boosts_used"] = 0 if reset_daily else maxi(_safe_int(incoming.get("daily_boosts_used", state["daily_boosts_used"]), state["daily_boosts_used"]), 0)
	state["discovered_reward_slots"] = _sanitize_daily_dungeon_reward_slots(incoming.get("discovered_reward_slots", []))
	return state


func _sanitize_daily_dungeon_state(state_variant: Variant, reset_stamp: String = "") -> Dictionary:
	var stamp := reset_stamp.strip_edges()
	if stamp == "":
		stamp = get_local_daily_reset_stamp(_daily_profile_reset_hour())
	var incoming := _as_dictionary(state_variant)
	var stored_stamp := str(incoming.get("daily_reset_stamp", "")).strip_edges()
	var reset_daily := stored_stamp != "" and stored_stamp != stamp
	var routes_in := _as_dictionary(incoming.get("routes", {}))
	var routes: Dictionary = {}
	for route_variant: Variant in _daily_dungeon_route_definitions():
		var route := _as_dictionary(route_variant)
		var route_id := str(route.get("id", "")).strip_edges()
		if route_id == "":
			continue
		routes[route_id] = _sanitize_daily_dungeon_route_state(routes_in.get(route_id, {}), reset_daily)
	var selected_route_id := str(incoming.get("selected_route_id", _daily_dungeon_default_route_id())).strip_edges()
	if not routes.has(selected_route_id):
		selected_route_id = _daily_dungeon_default_route_id()
	var selected_route_state := _as_dictionary(routes.get(selected_route_id, _new_daily_dungeon_route_state()))
	var max_unlocked_tier := maxi(_safe_int(selected_route_state.get("best_tier", 0), 0) + 1, 1)
	return {
		"selected_route_id": selected_route_id,
		"selected_tier": clampi(_safe_int(incoming.get("selected_tier", 1), 1), 1, max_unlocked_tier),
		"boost_enabled": _safe_bool(incoming.get("boost_enabled", true)),
		"daily_reset_stamp": stamp,
		"daily_clears": 0 if reset_daily else maxi(_safe_int(incoming.get("daily_clears", 0), 0), 0),
		"daily_boosts_used": 0 if reset_daily else maxi(_safe_int(incoming.get("daily_boosts_used", 0), 0), 0),
		"routes": routes,
	}


func _sanitize_battle_reward_state(state_variant: Variant) -> Dictionary:
	var incoming: Dictionary = _as_dictionary(state_variant)
	return {
		"daily_reset_stamp": str(incoming.get("daily_reset_stamp", "")).strip_edges(),
		"daily_participation_count": maxi(_safe_int(incoming.get("daily_participation_count", 0), 0), 0),
		"daily_claimed": _safe_bool(incoming.get("daily_claimed", false)),
		"weekly_reset_stamp": str(incoming.get("weekly_reset_stamp", "")).strip_edges(),
		"weekly_matches": maxi(_safe_int(incoming.get("weekly_matches", 0), 0), 0),
		"weekly_wins": maxi(_safe_int(incoming.get("weekly_wins", 0), 0), 0),
		"weekly_claimed": _safe_bool(incoming.get("weekly_claimed", false)),
	}


func _new_battle_mode_state(season_id: String = "") -> Dictionary:
	return {
		"season_id": season_id.strip_edges(),
		"last_sim_unix": 0,
		"player_rating": BATTLE_MODE_DEFAULT_BASE_RATING,
		"player_weekly_score": 0,
		"player_streak": 0,
		"battle_party_ids": [-1, -1, -1, -1],
		"selected_rival_id": "",
		"rivals": [],
		"legacy_rivals": [],
		"recent_logs": [],
		"pending_match": {},
		"last_match_result": {},
		"shop_purchases": {},
	}


func _sanitize_battle_mode_state(state_variant: Variant) -> Dictionary:
	var incoming: Dictionary = _as_dictionary(state_variant)
	var state := _new_battle_mode_state(str(incoming.get("season_id", "")).strip_edges())
	state["last_sim_unix"] = maxi(_safe_int(incoming.get("last_sim_unix", 0), 0), 0)
	state["player_rating"] = maxi(_safe_int(incoming.get("player_rating", BATTLE_MODE_DEFAULT_BASE_RATING), BATTLE_MODE_DEFAULT_BASE_RATING), 1)
	state["player_weekly_score"] = maxi(_safe_int(incoming.get("player_weekly_score", 0), 0), 0)
	state["player_streak"] = _safe_int(incoming.get("player_streak", 0), 0)
	state["battle_party_ids"] = _sanitize_numeric_array(incoming.get("battle_party_ids", []), BATTLE_MODE_PARTY_SLOT_COUNT, -1, -1)
	state["selected_rival_id"] = str(incoming.get("selected_rival_id", "")).strip_edges()
	state["rivals"] = _sanitize_battle_mode_rivals(incoming.get("rivals", []), BATTLE_MODE_DEFAULT_RIVAL_COUNT)
	state["legacy_rivals"] = _sanitize_battle_mode_rivals(incoming.get("legacy_rivals", []), BATTLE_MODE_DEFAULT_LEGACY_LIMIT)
	state["recent_logs"] = _sanitize_battle_mode_logs(incoming.get("recent_logs", []), BATTLE_MODE_DEFAULT_RECENT_LOG_LIMIT)
	state["pending_match"] = _sanitize_battle_mode_pending_match(incoming.get("pending_match", {}))
	state["last_match_result"] = _as_dictionary(incoming.get("last_match_result", {})).duplicate(true)
	state["shop_purchases"] = _sanitize_battle_mode_shop_purchases(incoming.get("shop_purchases", {}))
	return state


func _sanitize_battle_mode_rivals(rivals_variant: Variant, limit: int) -> Array:
	var rivals: Array = []
	if rivals_variant is Array:
		for rival_variant: Variant in rivals_variant:
			if rival_variant is not Dictionary:
				continue
			var rival := _sanitize_battle_mode_rival(rival_variant as Dictionary)
			if rival.is_empty():
				continue
			rivals.append(rival)
			if rivals.size() >= maxi(limit, 0):
				break
	return rivals


func _sanitize_battle_mode_rival(raw_rival: Dictionary) -> Dictionary:
	var rival_id := str(raw_rival.get("id", "")).strip_edges()
	if rival_id == "":
		return {}
	var roster_ids := _sanitize_numeric_array(raw_rival.get("roster_catalog_ids", []), BATTLE_MODE_PARTY_SLOT_COUNT, 0, 0)
	var roster_levels := _sanitize_numeric_array(raw_rival.get("roster_levels", []), BATTLE_MODE_PARTY_SLOT_COUNT, 1, 1)
	return {
		"id": rival_id,
		"name": str(raw_rival.get("name", "Rival")).strip_edges(),
		"title": str(raw_rival.get("title", "Arena Rival")).strip_edges(),
		"archetype": str(raw_rival.get("archetype", "balanced")).strip_edges(),
		"mood": str(raw_rival.get("mood", "steady")).strip_edges(),
		"description": str(raw_rival.get("description", "")).strip_edges(),
		"rating": maxi(_safe_int(raw_rival.get("rating", BATTLE_MODE_DEFAULT_BASE_RATING), BATTLE_MODE_DEFAULT_BASE_RATING), 1),
		"weekly_score": maxi(_safe_int(raw_rival.get("weekly_score", 0), 0), 0),
		"streak": _safe_int(raw_rival.get("streak", 0), 0),
		"activity": clampi(_safe_int(raw_rival.get("activity", 5), 5), 1, 10),
		"skill": clampi(_safe_int(raw_rival.get("skill", 5), 5), 1, 10),
		"nemesis_level": clampi(_safe_int(raw_rival.get("nemesis_level", 0), 0), 0, 9),
		"times_fought": maxi(_safe_int(raw_rival.get("times_fought", 0), 0), 0),
		"times_beaten_player": maxi(_safe_int(raw_rival.get("times_beaten_player", 0), 0), 0),
		"times_lost_to_player": maxi(_safe_int(raw_rival.get("times_lost_to_player", 0), 0), 0),
		"last_result": str(raw_rival.get("last_result", "")).strip_edges(),
		"last_seen_unix": maxi(_safe_int(raw_rival.get("last_seen_unix", 0), 0), 0),
		"roster_catalog_ids": roster_ids,
		"roster_levels": roster_levels,
	}


func _sanitize_battle_mode_logs(logs_variant: Variant, limit: int) -> Array:
	var logs: Array = []
	if logs_variant is Array:
		for log_variant: Variant in logs_variant:
			if log_variant is not Dictionary:
				continue
			var sanitized_log := _sanitize_battle_mode_log(log_variant as Dictionary)
			if sanitized_log.is_empty():
				continue
			logs.append(sanitized_log)
	while logs.size() > maxi(limit, 0):
		logs.remove_at(0)
	return logs


func _sanitize_battle_mode_log(raw_log: Dictionary) -> Dictionary:
	var message := str(raw_log.get("message", "")).strip_edges()
	if message == "":
		return {}
	return {
		"unix": maxi(_safe_int(raw_log.get("unix", 0), 0), 0),
		"rival_id": str(raw_log.get("rival_id", "")).strip_edges(),
		"message": message,
		"kind": str(raw_log.get("kind", "info")).strip_edges(),
	}


func _sanitize_battle_mode_pending_match(match_variant: Variant) -> Dictionary:
	var incoming := _as_dictionary(match_variant)
	var match_id := str(incoming.get("match_id", "")).strip_edges()
	if match_id == "":
		return {}
	return {
		"match_id": match_id,
		"rival_id": str(incoming.get("rival_id", "")).strip_edges(),
		"started_unix": maxi(_safe_int(incoming.get("started_unix", 0), 0), 0),
		"player_rating_before": maxi(_safe_int(incoming.get("player_rating_before", BATTLE_MODE_DEFAULT_BASE_RATING), BATTLE_MODE_DEFAULT_BASE_RATING), 1),
		"rival_rating_before": maxi(_safe_int(incoming.get("rival_rating_before", BATTLE_MODE_DEFAULT_BASE_RATING), BATTLE_MODE_DEFAULT_BASE_RATING), 1),
		"wine_cost": maxi(_safe_int(incoming.get("wine_cost", BATTLE_MODE_DEFAULT_WINE_COST), BATTLE_MODE_DEFAULT_WINE_COST), 1),
	}


func _sanitize_battle_mode_shop_purchases(purchases_variant: Variant) -> Dictionary:
	var purchases := {}
	var incoming := _as_dictionary(purchases_variant)
	for raw_key in incoming.keys():
		var offer_id := str(raw_key).strip_edges()
		if offer_id == "":
			continue
		purchases[offer_id] = maxi(_safe_int(incoming.get(raw_key, 0), 0), 0)
	return purchases


func _sanitize_hellgate_reward_state(state_variant: Variant) -> Dictionary:
	var incoming: Dictionary = _as_dictionary(state_variant)
	var claimed_chests := _sanitize_hellgate_weekly_claimed_chests(incoming.get("weekly_claimed_chests", {}))
	if claimed_chests.is_empty() and _safe_bool(incoming.get("weekly_claimed", false)):
		for chest_index: int in range(4):
			claimed_chests[str(chest_index)] = true
	return {
		"daily_reset_stamp": str(incoming.get("daily_reset_stamp", "")).strip_edges(),
		"daily_participation_count": maxi(_safe_int(incoming.get("daily_participation_count", 0), 0), 0),
		"daily_claimed": _safe_bool(incoming.get("daily_claimed", false)),
		"weekly_reset_stamp": str(incoming.get("weekly_reset_stamp", "")).strip_edges(),
		"weekly_clears": maxi(_safe_int(incoming.get("weekly_clears", 0), 0), 0),
		"weekly_claimed": _hellgate_all_weekly_chests_claimed(claimed_chests),
		"weekly_claimed_chests": claimed_chests,
		"max_gate_index": clampi(_safe_int(incoming.get("max_gate_index", 0), 0), 0, 3),
	}


func _sanitize_hellgate_weekly_claimed_chests(value: Variant) -> Dictionary:
	var result: Dictionary = {}
	var incoming := _as_dictionary(value)
	for key_variant: Variant in incoming.keys():
		var chest_index := clampi(_safe_int(key_variant, -1), -1, 3)
		if chest_index < 0:
			continue
		if _safe_bool(incoming.get(key_variant, false)):
			result[str(chest_index)] = true
	return result


func _hellgate_all_weekly_chests_claimed(claimed_chests: Dictionary) -> bool:
	for chest_index: int in range(4):
		if not _safe_bool(claimed_chests.get(str(chest_index), false)):
			return false
	return true


func _sanitize_hellboss_history(rows_variant: Variant) -> Array:
	var rows: Array = []
	if rows_variant is Array:
		for row_variant: Variant in rows_variant:
			var row := _as_dictionary(row_variant)
			if row.is_empty():
				continue
			var instance_id := str(row.get("instance_id", "")).strip_edges()
			if instance_id == "":
				continue
			rows.append({
				"instance_id": instance_id,
				"boss_id": maxi(_safe_int(row.get("boss_id", 1), 1), 1),
				"name": str(row.get("name", "Hellboss")).strip_edges(),
				"level": maxi(_safe_int(row.get("level", 1), 1), 1),
				"defeated_unix": maxi(_safe_int(row.get("defeated_unix", 0), 0), 0),
				"owner_damage": maxi(_safe_int(row.get("owner_damage", 0), 0), 0),
				"helper_damage": maxi(_safe_int(row.get("helper_damage", 0), 0), 0),
				"helper_count": maxi(_safe_int(row.get("helper_count", 0), 0), 0),
				"spawned_after_stage_id": str(row.get("spawned_after_stage_id", "")).strip_edges(),
			})
	while rows.size() > 12:
		rows.remove_at(rows.size() - 1)
	return rows


func _sanitize_hellboss_helper_contributions(raw_contributions: Variant) -> Dictionary:
	var result := {}
	var incoming := _as_dictionary(raw_contributions)
	for raw_key: Variant in incoming.keys():
		var helper_key := str(raw_key).strip_edges()
		if helper_key == "":
			continue
		var row := _as_dictionary(incoming.get(raw_key, {}))
		result[helper_key] = {
			"friend_code": str(row.get("friend_code", helper_key)).strip_edges(),
			"helper_name": str(row.get("helper_name", row.get("name", helper_key))).strip_edges(),
			"damage": maxi(_safe_int(row.get("damage", 0), 0), 0),
			"attack_unix": maxi(_safe_int(row.get("attack_unix", 0), 0), 0),
		}
	return result


func _sanitize_hellboss_encounter(raw_encounter: Variant) -> Dictionary:
	var incoming := _as_dictionary(raw_encounter)
	var instance_id := str(incoming.get("instance_id", "")).strip_edges()
	if instance_id == "":
		return {}
	var level := maxi(_safe_int(incoming.get("level", 1), 1), 1)
	var boss_id := maxi(_safe_int(incoming.get("boss_id", 1), 1), 1)
	var stats := _hellboss_scaled_stats(level, boss_id)
	var max_hp := maxi(_safe_int(incoming.get("max_hp", stats.get("max_hp", 1)), _safe_int(stats.get("max_hp", 1), 1)), 1)
	var current_hp := clampi(_safe_int(incoming.get("current_hp", max_hp), max_hp), 0, max_hp)
	var defeated := _safe_bool(incoming.get("defeated", false)) or current_hp <= 0
	return {
		"instance_id": instance_id,
		"boss_id": boss_id,
		"name": str(incoming.get("name", stats.get("name", "Hellboss"))).strip_edges(),
		"level": level,
		"max_hp": max_hp,
		"current_hp": 0 if defeated else current_hp,
		"attack": maxi(_safe_int(incoming.get("attack", stats.get("attack", 1)), _safe_int(stats.get("attack", 1), 1)), 1),
		"texture_path": str(incoming.get("texture_path", stats.get("texture_path", ""))).strip_edges(),
		"owner_friend_code": str(incoming.get("owner_friend_code", player_profile.get("friend_code", ""))).strip_edges(),
		"spawned_after_stage_id": str(incoming.get("spawned_after_stage_id", "")).strip_edges(),
		"spawned_unix": maxi(_safe_int(incoming.get("spawned_unix", 0), 0), 0),
		"expires_unix": maxi(_safe_int(incoming.get("expires_unix", 0), 0), 0),
		"owner_damage": maxi(_safe_int(incoming.get("owner_damage", 0), 0), 0),
		"helper_contributions": _sanitize_hellboss_helper_contributions(incoming.get("helper_contributions", {})),
		"defeated": defeated,
		"defeated_unix": maxi(_safe_int(incoming.get("defeated_unix", 0), 0), 0),
	}


func _sanitize_hellboss_state(state_variant: Variant) -> Dictionary:
	var incoming := _as_dictionary(state_variant)
	var active := _sanitize_hellboss_encounter(incoming.get("active", {}))
	var next_level := maxi(_safe_int(incoming.get("next_level", 1), 1), 1)
	if not active.is_empty():
		next_level = maxi(next_level, _safe_int(active.get("level", 1), 1))
		if _safe_bool(active.get("defeated", false)):
			next_level = maxi(next_level, _safe_int(active.get("level", 1), 1) + 1)
	return {
		"schema_version": HELLBOSS_ENCOUNTER_SCHEMA_VERSION,
		"next_level": next_level,
		"active": active,
		"defeated_count": maxi(_safe_int(incoming.get("defeated_count", 0), 0), 0),
		"history": _sanitize_hellboss_history(incoming.get("history", [])),
	}


func _social_friends_catalog() -> Dictionary:
	if social_friends_catalog_cache.is_empty():
		var raw_text := FileAccess.get_file_as_string(SOCIAL_FRIENDS_CATALOG_PATH)
		var parsed: Variant = JSON.parse_string(raw_text)
		social_friends_catalog_cache = parsed if parsed is Dictionary else {}
	return social_friends_catalog_cache


func _social_friends_fixture_state() -> Dictionary:
	var fixture := _as_dictionary(_social_friends_catalog().get("fixture_state", {}))
	return fixture.duplicate(true) if not fixture.is_empty() else {}


func _social_key(value: Variant) -> String:
	return str(value).strip_edges()


func _social_ledger_from_variant(value: Variant) -> Dictionary:
	var ledger := {}
	if value is Array:
		for entry: Variant in value:
			var key := _social_key(entry)
			if key != "":
				ledger[key] = true
		return ledger
	var incoming := _as_dictionary(value)
	for raw_key: Variant in incoming.keys():
		var key := _social_key(raw_key)
		if key != "" and _safe_bool(incoming.get(raw_key, true)):
			ledger[key] = true
	return ledger


func _sanitize_social_player(player_variant: Variant, fallback_variant: Variant = {}) -> Dictionary:
	var fallback := _as_dictionary(fallback_variant)
	var incoming := fallback.duplicate(true)
	var player := _as_dictionary(player_variant)
	for key: Variant in player.keys():
		incoming[key] = player.get(key)
	incoming["nick"] = str(incoming.get("nick", "Rebuild Tester")).strip_edges()
	if str(incoming.get("nick", "")) == "":
		incoming["nick"] = "Rebuild Tester"
	incoming["friend_code"] = str(incoming.get("friend_code", incoming.get("frCode", "SS-REMAKE-640"))).strip_edges()
	if str(incoming.get("friend_code", "")) == "":
		incoming["friend_code"] = "SS-REMAKE-640"
	incoming["friend_point"] = maxi(_safe_int(incoming.get("friend_point", 0), 0), 0)
	incoming["friend_count"] = maxi(_safe_int(incoming.get("friend_count", 0), 0), 0)
	incoming["max_friend"] = maxi(_safe_int(incoming.get("max_friend", 50), 50), 1)
	incoming["code_friend_count"] = maxi(_safe_int(incoming.get("code_friend_count", 0), 0), 0)
	incoming["like_all_available_at"] = str(incoming.get("like_all_available_at", "Daily reset")).strip_edges()
	return incoming


func _sanitize_social_slot_array(slots_variant: Variant) -> Array:
	var slots: Array = []
	if slots_variant is not Array:
		return slots
	for slot_value: Variant in slots_variant:
		var slot_id := _safe_int(slot_value, 0)
		if slot_id > 0 and not slots.has(slot_id):
			slots.append(slot_id)
	return slots


func _catalog_card_id_exists(card_id: int) -> bool:
	if card_id <= 0:
		return false
	if card_catalog == null:
		return true
	return not card_catalog.find_card_by_id(card_id).is_empty()


func _sanitize_online_catalog_card_id(value: Variant) -> int:
	var card_id := maxi(_safe_int(value, 0), 0)
	return card_id if _catalog_card_id_exists(card_id) else 0


func _sanitize_social_item_list(items_variant: Variant) -> Array:
	var items: Array = []
	if items_variant is not Array:
		return items
	for item_value: Variant in items_variant:
		var item := _as_dictionary(item_value).duplicate(true)
		if item.is_empty():
			continue
		item["itemType"] = str(item.get("itemType", item.get("kind", ""))).strip_edges()
		item["itemId"] = maxi(_safe_int(item.get("itemId", item.get("id", 0)), 0), 0)
		item["amount"] = maxi(_safe_int(item.get("amount", 1), 1), 1)
		items.append(item)
	return items


func _sanitize_social_friend_rows(rows_variant: Variant) -> Array:
	var rows: Array = []
	var seen := {}
	if rows_variant is not Array:
		return rows
	for row_value: Variant in rows_variant:
		if rows.size() >= SOCIAL_FRIEND_ROW_LIMIT:
			break
		var raw := _as_dictionary(row_value)
		var friend_code := str(raw.get("frCode", raw.get("friend_code", raw.get("key", "")))).strip_edges()
		if friend_code == "" or seen.has(friend_code):
			continue
		seen[friend_code] = true
		var row := raw.duplicate(true)
		row["frCode"] = friend_code
		row["key"] = str(row.get("key", friend_code)).strip_edges()
		if str(row.get("key", "")) == "":
			row["key"] = friend_code
		row["nick"] = str(row.get("nick", row.get("name", "Friend"))).strip_edges()
		if str(row.get("nick", "")) == "":
			row["nick"] = "Friend"
		row["level"] = maxi(_safe_int(row.get("level", 1), 1), 1)
		row["didUseLike"] = _safe_bool(row.get("didUseLike", false))
		row["battleWin"] = maxi(_safe_int(row.get("battleWin", row.get("battle_win", 0)), 0), 0)
		row["battleLose"] = maxi(_safe_int(row.get("battleLose", row.get("battle_lose", 0)), 0), 0)
		row["battleForce"] = maxi(_safe_int(row.get("battleForce", row.get("force", 0)), 0), 0)
		row["didHelpQuest"] = _safe_bool(row.get("didHelpQuest", false))
		row["loginTime"] = str(row.get("loginTime", row.get("login_time", ""))).strip_edges()
		row["guildKey"] = str(row.get("guildKey", "")).strip_edges()
		row["guildName"] = str(row.get("guildName", "")).strip_edges()
		row["slot"] = _sanitize_social_slot_array(row.get("slot", []))
		var status := str(row.get("status", "active")).strip_edges().to_lower()
		row["status"] = status if status != "" else "active"
		rows.append(row)
	return rows


func _sanitize_social_board_messages(rows_variant: Variant) -> Array:
	var rows: Array = []
	var seen := {}
	if rows_variant is not Array:
		return rows
	for row_value: Variant in rows_variant:
		var raw := _as_dictionary(row_value)
		var msg_key := _social_key(raw.get("msgId", raw.get("msg_id", "")))
		if msg_key == "" or seen.has(msg_key):
			continue
		seen[msg_key] = true
		var row := raw.duplicate(true)
		var msg_id := _safe_int(row.get("msgId", row.get("msg_id", 0)), 0)
		row["msgId"] = msg_id
		row["event_key"] = str(row.get("event_key", row.get("eventKey", ""))).strip_edges()
		row["type"] = str(row.get("type", "")).strip_edges()
		row["title"] = str(row.get("title", "Board")).strip_edges()
		row["msg"] = str(row.get("msg", "")).strip_edges()
		row["read"] = _safe_bool(row.get("read", false))
		row["frCode"] = str(row.get("frCode", row.get("friend_code", ""))).strip_edges()
		row["nick"] = str(row.get("nick", "System")).strip_edges()
		row["leaderCard"] = maxi(_safe_int(row.get("leaderCard", row.get("leader_card", 0)), 0), 0)
		row["itemList"] = _sanitize_social_item_list(row.get("itemList", []))
		row["date"] = str(row.get("date", "")).strip_edges()
		row["gift_claimable"] = _safe_bool(row.get("gift_claimable", not row["itemList"].is_empty()))
		rows.append(row)
	return rows


func _sanitize_social_request_rows(rows_variant: Variant, default_status: String) -> Array:
	var rows: Array = []
	var seen := {}
	if rows_variant is not Array:
		return rows
	for row_value: Variant in rows_variant:
		var raw := _as_dictionary(row_value)
		var friend_code := str(raw.get("frCode", raw.get("friend_code", ""))).strip_edges()
		if friend_code == "" or seen.has(friend_code):
			continue
		seen[friend_code] = true
		var row := raw.duplicate(true)
		row["frCode"] = friend_code
		row["nick"] = str(row.get("nick", row.get("name", "Friend"))).strip_edges()
		if str(row.get("nick", "")) == "":
			row["nick"] = "Friend"
		row["level"] = maxi(_safe_int(row.get("level", 1), 1), 1)
		row["image"] = str(row.get("image", "")).strip_edges()
		row["leaderCard"] = maxi(_safe_int(row.get("leaderCard", row.get("leader_card", 0)), 0), 0)
		row["codeFriend"] = _safe_bool(row.get("codeFriend", row.get("code_friend", false)))
		var status := str(row.get("status", default_status)).strip_edges().to_lower()
		row["status"] = status if status != "" else default_status
		rows.append(row)
	return rows


func _sanitize_social_code_reward_rows(rows_variant: Variant) -> Array:
	var rows: Array = []
	var seen := {}
	if rows_variant is not Array:
		return rows
	for row_value: Variant in rows_variant:
		var raw := _as_dictionary(row_value)
		var reward_id := _safe_int(raw.get("rewardId", raw.get("reward_id", 0)), 0)
		if reward_id <= 0 or seen.has(str(reward_id)):
			continue
		seen[str(reward_id)] = true
		var row := raw.duplicate(true)
		row["rewardId"] = reward_id
		row["cardId"] = maxi(_safe_int(row.get("cardId", row.get("card_id", 0)), 0), 0)
		row["count"] = maxi(_safe_int(row.get("count", 0), 0), 0)
		row["received"] = _safe_bool(row.get("received", false))
		row["clear"] = _safe_bool(row.get("clear", false))
		row["label"] = str(row.get("label", "%d friends" % maxi(_safe_int(row.get("count", 0), 0), 0))).strip_edges()
		row["reward"] = str(row.get("reward", "Reward")).strip_edges()
		rows.append(row)
	return rows


func _sanitize_social_friends_state(state_variant: Variant, current_reset_stamp: String = "") -> Dictionary:
	var fixture: Dictionary = _social_friends_fixture_state()
	var incoming: Dictionary = _as_dictionary(state_variant)
	var player_fallback: Variant = fixture.get("player", {})
	var state: Dictionary = {
		"schema_version": maxi(_safe_int(incoming.get("schema_version", 1), 1), 1),
		"catalog_version": maxi(_safe_int(_social_friends_catalog().get("catalog_version", incoming.get("catalog_version", 1)), 1), 1),
		"daily_reset_stamp": str(incoming.get("daily_reset_stamp", "")).strip_edges(),
		"player": _sanitize_social_player(incoming.get("player", player_fallback), player_fallback),
		"friends": _sanitize_social_friend_rows(incoming.get("friends", fixture.get("friends", []))),
		"board_messages": _sanitize_social_board_messages(incoming.get("board_messages", fixture.get("board_messages", []))),
		"incoming_requests": _sanitize_social_request_rows(incoming.get("incoming_requests", fixture.get("incoming_requests", [])), "incoming"),
		"invite_candidates": _sanitize_social_request_rows(incoming.get("invite_candidates", fixture.get("invite_candidates", [])), "ready"),
		"code_rewards": _sanitize_social_code_reward_rows(incoming.get("code_rewards", fixture.get("code_rewards", []))),
		"heart_sent_ledger": _social_ledger_from_variant(incoming.get("heart_sent_ledger", {})),
		"board_read_ledger": _social_ledger_from_variant(incoming.get("board_read_ledger", {})),
		"gift_claim_ledger": _social_ledger_from_variant(incoming.get("gift_claim_ledger", incoming.get("claimed_gifts", []))),
		"board_event_ledger": _social_ledger_from_variant(incoming.get("board_event_ledger", {})),
		"code_reward_claim_ledger": _social_ledger_from_variant(incoming.get("code_reward_claim_ledger", {})),
		"invite_sent_ledger": _social_ledger_from_variant(incoming.get("invite_sent_ledger", {})),
		"accepted_request_ledger": _social_ledger_from_variant(incoming.get("accepted_request_ledger", {})),
		"denied_request_ledger": _social_ledger_from_variant(incoming.get("denied_request_ledger", {})),
		"removed_friend_ledger": _social_ledger_from_variant(incoming.get("removed_friend_ledger", {})),
		"debug_day_offset": maxi(_safe_int(incoming.get("debug_day_offset", 0), 0), 0),
		"invite_rotation_stamp": str(incoming.get("invite_rotation_stamp", "")).strip_edges(),
		"last_action": str(incoming.get("last_action", "Ready")).strip_edges(),
	}
	if str(state["last_action"]) == "":
		state["last_action"] = "Ready"
	var reset_stamp := current_reset_stamp.strip_edges()
	if reset_stamp != "" and str(state.get("daily_reset_stamp", "")) != reset_stamp:
		_reset_social_daily_state(state, reset_stamp)
	_derive_social_ledgers_from_rows(state)
	_sync_social_state_player_counts(state)
	return state


func _reset_social_daily_state(state: Dictionary, reset_stamp: String) -> void:
	state["daily_reset_stamp"] = reset_stamp
	state["heart_sent_ledger"] = {}
	state["invite_rotation_stamp"] = reset_stamp
	var friends: Array = state.get("friends", []) if state.get("friends", []) is Array else []
	for index in range(friends.size()):
		var friend := _as_dictionary(friends[index]).duplicate(true)
		if str(friend.get("status", "active")).to_lower() != "removed":
			friend["didUseLike"] = false
		friends[index] = friend
	state["friends"] = friends
	var player := _as_dictionary(state.get("player", {})).duplicate(true)
	player["like_all_available_at"] = "Daily reset"
	state["player"] = player
	_rotate_social_invite_candidates(state, reset_stamp)
	_append_social_board_message(state, "daily_reset:%s" % reset_stamp, {
		"type": "BOARD_MSG_TYPE_DAILY_RESET",
		"title": "Daily reset",
		"msg": "Hearts are available again and invite candidates rotated.",
		"read": false,
		"frCode": "",
		"nick": "System",
		"date": "reset %s" % reset_stamp,
		"gift_claimable": false,
	})


func _rotate_social_invite_candidates(state: Dictionary, reset_stamp: String) -> void:
	var candidates: Array = state.get("invite_candidates", []) if state.get("invite_candidates", []) is Array else []
	if candidates.size() <= 1:
		return
	var rotation_index := _social_rotation_index(reset_stamp, candidates.size())
	if rotation_index == 0 and reset_stamp.contains("+"):
		rotation_index = 1
	if rotation_index <= 0:
		return
	var rotated: Array = []
	for index in range(candidates.size()):
		var source_index := (index + rotation_index) % candidates.size()
		rotated.append(_as_dictionary(candidates[source_index]).duplicate(true))
	state["invite_candidates"] = rotated


func _social_rotation_index(seed_text: String, modulo: int) -> int:
	if modulo <= 1:
		return 0
	var accumulator := 0
	for index in range(seed_text.length()):
		accumulator = int((accumulator * 31 + seed_text.unicode_at(index)) % 2147483647)
	return accumulator % modulo


func _append_social_board_message(state: Dictionary, event_key: String, message_data: Dictionary) -> bool:
	var clean_event_key := event_key.strip_edges()
	var event_ledger := _social_ledger_from_variant(state.get("board_event_ledger", {}))
	if clean_event_key != "" and event_ledger.has(clean_event_key):
		return false
	var messages: Array = state.get("board_messages", []) if state.get("board_messages", []) is Array else []
	var message := message_data.duplicate(true)
	message["msgId"] = _safe_int(message.get("msgId", 0), 0)
	if _safe_int(message.get("msgId", 0), 0) <= 0:
		message["msgId"] = _next_social_board_message_id(messages)
	message["event_key"] = clean_event_key
	message["type"] = str(message.get("type", "BOARD_MSG_TYPE_ACTIVITY")).strip_edges()
	message["title"] = str(message.get("title", "Social activity")).strip_edges()
	message["msg"] = str(message.get("msg", "")).strip_edges()
	message["read"] = _safe_bool(message.get("read", false))
	message["frCode"] = str(message.get("frCode", "")).strip_edges()
	message["nick"] = str(message.get("nick", "System")).strip_edges()
	if str(message.get("nick", "")) == "":
		message["nick"] = "System"
	message["leaderCard"] = maxi(_safe_int(message.get("leaderCard", message.get("leader_card", 0)), 0), 0)
	message["itemList"] = _sanitize_social_item_list(message.get("itemList", []))
	message["date"] = str(message.get("date", "today")).strip_edges()
	if str(message.get("date", "")) == "":
		message["date"] = "today"
	message["gift_claimable"] = _safe_bool(message.get("gift_claimable", false))
	messages.push_front(message)
	while messages.size() > 40:
		messages.pop_back()
	state["board_messages"] = messages
	if clean_event_key != "":
		event_ledger[clean_event_key] = true
		state["board_event_ledger"] = event_ledger
	return true


func _next_social_board_message_id(messages: Array) -> int:
	var max_id := 1000
	for message_value: Variant in messages:
		var message := _as_dictionary(message_value)
		max_id = maxi(max_id, _safe_int(message.get("msgId", 0), 0))
	return max_id + 1


func _social_friend_display_name(row: Dictionary, fallback := "Friend") -> String:
	var display_name := str(row.get("nick", row.get("name", fallback))).strip_edges()
	return display_name if display_name != "" else fallback


func _social_leader_card_from_row(row: Dictionary) -> int:
	var leader_card := _safe_int(row.get("leaderCard", row.get("leader_card", 0)), 0)
	if leader_card > 0:
		return leader_card
	var slots: Array = row.get("slot", []) if row.get("slot", []) is Array else []
	for slot_value: Variant in slots:
		var card_id := _safe_int(slot_value, 0)
		if card_id > 0:
			return card_id
	return 0


func _social_current_reset_stamp(base_stamp: String = "") -> String:
	var base := base_stamp.strip_edges()
	if base == "":
		base = get_local_daily_reset_stamp(_daily_profile_reset_hour())
	var social_state := _as_dictionary(player_profile.get("social_friends_state", {}))
	var debug_offset := maxi(_safe_int(social_state.get("debug_day_offset", 0), 0), 0)
	return base if debug_offset <= 0 else "%s+%03d" % [base, debug_offset]


func _derive_social_ledgers_from_rows(state: Dictionary) -> void:
	var board_ledger := _social_ledger_from_variant(state.get("board_read_ledger", {}))
	var event_ledger := _social_ledger_from_variant(state.get("board_event_ledger", {}))
	for message_value: Variant in state.get("board_messages", []):
		var message := _as_dictionary(message_value)
		if _safe_bool(message.get("read", false)):
			board_ledger[_social_key(message.get("msgId", ""))] = true
		var event_key := str(message.get("event_key", "")).strip_edges()
		if event_key != "":
			event_ledger[event_key] = true
	state["board_read_ledger"] = board_ledger
	state["board_event_ledger"] = event_ledger
	var code_ledger := _social_ledger_from_variant(state.get("code_reward_claim_ledger", {}))
	for reward_value: Variant in state.get("code_rewards", []):
		var reward := _as_dictionary(reward_value)
		if _safe_bool(reward.get("received", false)):
			code_ledger[_social_key(reward.get("rewardId", ""))] = true
	state["code_reward_claim_ledger"] = code_ledger
	var heart_ledger := _social_ledger_from_variant(state.get("heart_sent_ledger", {}))
	var reset_stamp := str(state.get("daily_reset_stamp", "")).strip_edges()
	for friend_value: Variant in state.get("friends", []):
		var friend := _as_dictionary(friend_value)
		if _safe_bool(friend.get("didUseLike", false)):
			heart_ledger[_social_daily_ledger_key(reset_stamp, str(friend.get("frCode", "")))] = true
	state["heart_sent_ledger"] = heart_ledger


func _sync_social_state_player_counts(state: Dictionary) -> void:
	var player := _as_dictionary(state.get("player", {})).duplicate(true)
	player["friend_count"] = _social_active_friend_count(state)
	state["player"] = player


func _social_active_friend_count(state: Dictionary) -> int:
	var count := 0
	for friend_value: Variant in state.get("friends", []):
		var friend := _as_dictionary(friend_value)
		if str(friend.get("status", "active")).strip_edges().to_lower() != "removed":
			count += 1
	return count


func _social_unread_board_count(state: Dictionary) -> int:
	var count := 0
	for message_value: Variant in state.get("board_messages", []):
		if not _safe_bool(_as_dictionary(message_value).get("read", false)):
			count += 1
	return count


func _social_claimable_gift_count(state: Dictionary) -> int:
	var count := 0
	var ledger := _social_ledger_from_variant(state.get("gift_claim_ledger", {}))
	for message_value: Variant in state.get("board_messages", []):
		var message := _as_dictionary(message_value)
		var msg_key := _social_key(message.get("msgId", ""))
		if _safe_bool(message.get("gift_claimable", false)) and not ledger.has(msg_key):
			count += 1
	return count


func _social_available_heart_count(state: Dictionary) -> int:
	var count := 0
	var reset_stamp := str(state.get("daily_reset_stamp", "")).strip_edges()
	var ledger := _social_ledger_from_variant(state.get("heart_sent_ledger", {}))
	for friend_value: Variant in state.get("friends", []):
		var friend := _as_dictionary(friend_value)
		if str(friend.get("status", "active")).strip_edges().to_lower() == "removed":
			continue
		var friend_code := str(friend.get("frCode", "")).strip_edges()
		if not _safe_bool(friend.get("didUseLike", false)) and not ledger.has(_social_daily_ledger_key(reset_stamp, friend_code)):
			count += 1
	return count


func _social_daily_ledger_key(reset_stamp: String, row_key: String) -> String:
	var clean_key := row_key.strip_edges()
	return "%s:%s" % [reset_stamp.strip_edges(), clean_key] if reset_stamp.strip_edges() != "" else clean_key


func _find_social_row_index(rows: Array, field_name: String, value: Variant) -> int:
	var target := _social_key(value)
	for index in range(rows.size()):
		var row := _as_dictionary(rows[index])
		if _social_key(row.get(field_name, "")) == target:
			return index
	return -1


func _hellgate_gate_catalog() -> Dictionary:
	if hellgate_gate_catalog_cache.is_empty():
		hellgate_gate_catalog_cache = HellgateGateCatalogScript.load_catalog()
	return hellgate_gate_catalog_cache


func _hellboss_encounter_catalog() -> Dictionary:
	if hellboss_encounter_catalog_cache.is_empty():
		var raw_text := FileAccess.get_file_as_string(HELLBOSS_ENCOUNTER_CATALOG_PATH)
		var parsed: Variant = JSON.parse_string(raw_text)
		hellboss_encounter_catalog_cache = parsed if parsed is Dictionary else {}
	return hellboss_encounter_catalog_cache


func _hellboss_spawn_config() -> Dictionary:
	return _as_dictionary(_hellboss_encounter_catalog().get("spawn", {}))


func _hellboss_catalog_boss_rows() -> Array:
	var catalog := _hellboss_encounter_catalog()
	return catalog.get("bosses", []) if catalog.get("bosses", []) is Array else []


func _hellboss_catalog_boss_row(boss_id: int) -> Dictionary:
	for row_variant: Variant in _hellboss_catalog_boss_rows():
		var row := _as_dictionary(row_variant)
		if _safe_int(row.get("id", 0), 0) == boss_id:
			return row.duplicate(true)
	var rows := _hellboss_catalog_boss_rows()
	if not rows.is_empty():
		return _as_dictionary(rows[0]).duplicate(true)
	return {
		"id": 1,
		"name": "Hellboss",
		"texture_path": "res://ref/sprites/hellboss_unit_001.png",
		"base_hp": 1200,
		"base_attack": 120,
		"hp_growth": 0.34,
		"attack_growth": 0.18,
		"level_hp_bonus": 90,
		"level_attack_bonus": 12,
	}


func _hellboss_scaled_stats(level: int, boss_id: int = 1) -> Dictionary:
	var safe_level := maxi(level, 1)
	var row := _hellboss_catalog_boss_row(boss_id)
	var level_index := maxi(safe_level - 1, 0)
	var hp_growth := maxf(float(row.get("hp_growth", 0.34)), 0.0)
	var attack_growth := maxf(float(row.get("attack_growth", 0.18)), 0.0)
	var base_hp := maxi(_safe_int(row.get("base_hp", 1200), 1200), 1)
	var base_attack := maxi(_safe_int(row.get("base_attack", 120), 120), 1)
	var hp_bonus := maxi(_safe_int(row.get("level_hp_bonus", 90), 90), 0)
	var attack_bonus := maxi(_safe_int(row.get("level_attack_bonus", 12), 12), 0)
	return {
		"boss_id": maxi(_safe_int(row.get("id", boss_id), boss_id), 1),
		"name": str(row.get("name", "Hellboss")).strip_edges(),
		"level": safe_level,
		"max_hp": maxi(int(round(float(base_hp) * (1.0 + hp_growth * float(level_index)))) + hp_bonus * level_index, 1),
		"attack": maxi(int(round(float(base_attack) * (1.0 + attack_growth * float(level_index)))) + attack_bonus * level_index, 1),
		"texture_path": str(row.get("texture_path", "")).strip_edges(),
	}


func _hellgate_catalog_gate_rows(default_gates_variant: Variant) -> Array:
	var gate_rows: Array = []
	if default_gates_variant is Array:
		for gate_variant: Variant in default_gates_variant:
			if gate_variant is Dictionary:
				gate_rows.append((gate_variant as Dictionary).duplicate(true))
	var catalog := _hellgate_gate_catalog()
	var catalog_gates: Array = catalog.get("gates", []) if catalog.get("gates", []) is Array else []
	for catalog_gate_variant: Variant in catalog_gates:
		if catalog_gate_variant is not Dictionary:
			continue
		var catalog_gate := (catalog_gate_variant as Dictionary).duplicate(true)
		var gate_id := _safe_int(catalog_gate.get("id", -1), -1)
		if gate_id < 0 or gate_id >= gate_rows.size():
			continue
		var merged_gate := _as_dictionary(gate_rows[gate_id]).duplicate(true)
		for key: Variant in catalog_gate.keys():
			merged_gate[key] = catalog_gate.get(key)
		merged_gate["combat_catalog_id"] = str(catalog.get("catalog_id", "hellgate_gate_balance"))
		merged_gate["combat_truth_boundary"] = str(catalog.get("truth_boundary", "remake-authored combat balance"))
		gate_rows[gate_id] = merged_gate
	return gate_rows


func _worldboss_raid_catalog() -> Dictionary:
	if worldboss_raid_catalog_cache.is_empty():
		worldboss_raid_catalog_cache = WorldBossRaidCatalogScript.load_catalog()
	return worldboss_raid_catalog_cache


func _worldboss_raid_catalog_mode(mode_id: Variant) -> Dictionary:
	var catalog := _worldboss_raid_catalog()
	if catalog.is_empty():
		return {}
	return WorldBossRaidCatalogScript.get_mode(catalog, mode_id)


func _worldboss_raid_catalog_truth_note() -> String:
	var catalog := _worldboss_raid_catalog()
	var note := WorldBossRaidCatalogScript.truth_boundary_text(catalog)
	return note if note.strip_edges() != "" else _worldboss_raid_truth_note()


func _worldboss_raid_recommended_force(mode_id: String, fixture: Dictionary) -> int:
	match _normalize_worldboss_raid_mode_id(mode_id):
		"worldboss":
			return maxi(_safe_int(fixture.get("recommended_force", 24000), 24000), 1)
		"raid":
			return maxi(_safe_int(fixture.get("recommended_force", 8200), 8200), 1)
		"bossraid":
			return maxi(_safe_int(fixture.get("recommended_force", 7800), 7800), 1)
	return 1


func _worldboss_raid_icon_for_reward_kind(kind: String) -> Dictionary:
	match kind.strip_edges().to_lower():
		"gold":
			return {"icon_set": "item_icon", "icon_frame": "rewardicon_gold.png"}
		"gem":
			return {"icon_set": "item_icon", "icon_frame": "rewardicon_gem.png"}
		"exp":
			return {"icon_set": "result", "icon_frame": "effectcoin0.png"}
		"raid_medal", "friend_point":
			return {"icon_set": "item_icon", "icon_frame": "rewardicon_battlecoin.png"}
		"summon_ticket", "card_pack", "hell_boss_reward":
			return {"icon_set": "reward", "icon_frame": "icon_platinumticket.png"}
		"helper_refresh_token":
			return {"icon_set": "item_icon", "icon_frame": "rewardicon_key_1.png"}
		"count_reward_progress":
			return {"icon_set": "item_icon", "icon_frame": "rewardicon_randombox.png"}
	return {"icon_set": "item_icon", "icon_frame": "rewardicon_gold.png"}


func _worldboss_raid_reward_label(items_variant: Variant, fallback: String) -> String:
	var items: Array = items_variant if items_variant is Array else []
	if items.is_empty():
		return fallback
	var item := _as_dictionary(items[0])
	var label := str(item.get("label", item.get("kind", fallback))).strip_edges()
	var amount := _safe_int(item.get("amount", 0), 0)
	if amount > 0:
		return "%s x%d" % [label.capitalize(), amount]
	return label.capitalize()


func _worldboss_raid_compact_reward_rows(mode_data: Dictionary) -> Array:
	var preview := _as_dictionary(mode_data.get("reward_previews", {}))
	var rows: Array = []
	var preview_rows: Array = preview.get("preview_rows", []) if preview.get("preview_rows", []) is Array else []
	for row_variant: Variant in preview_rows:
		var row := _as_dictionary(row_variant)
		var items: Array = row.get("items", []) if row.get("items", []) is Array else []
		var item := _as_dictionary(items[0] if not items.is_empty() else {})
		var icon := _worldboss_raid_icon_for_reward_kind(str(item.get("kind", "")))
		rows.append({
			"kind": str(row.get("rank_band", row.get("label", "Reward"))),
			"label": _worldboss_raid_reward_label(items, str(row.get("label", "Reward"))),
			"state": "REWARD READY",
			"source": str(row.get("source", mode_data.get("source_label", "fixture_reconstruction"))),
			"icon_set": str(icon.get("icon_set", "item_icon")),
			"icon_frame": str(icon.get("icon_frame", "rewardicon_gold.png")),
		})
	var count_rows: Array = preview.get("count_reward_rows", []) if preview.get("count_reward_rows", []) is Array else []
	for row_variant: Variant in count_rows:
		var row := _as_dictionary(row_variant)
		var items: Array = row.get("items", []) if row.get("items", []) is Array else []
		var item := _as_dictionary(items[0] if not items.is_empty() else {})
		var icon := _worldboss_raid_icon_for_reward_kind(str(item.get("kind", "count_reward_progress")))
		rows.append({
			"kind": "Count",
			"label": _worldboss_raid_reward_label(items, str(row.get("label", "Count Reward"))),
			"state": "COOLDOWN",
			"threshold": _safe_int(row.get("threshold", 0), 0),
			"source": str(mode_data.get("source_label", "fixture_reconstruction")),
			"icon_set": str(icon.get("icon_set", "item_icon")),
			"icon_frame": str(icon.get("icon_frame", "rewardicon_randombox.png")),
		})
	while rows.size() < 4:
		var filler_icon := _worldboss_raid_icon_for_reward_kind("gold")
		rows.append({
			"kind": "Clear",
			"label": "Gold x1",
			"state": "OPEN",
			"source": str(mode_data.get("source_label", "fixture_reconstruction")),
			"icon_set": str(filler_icon.get("icon_set", "item_icon")),
			"icon_frame": str(filler_icon.get("icon_frame", "rewardicon_gold.png")),
		})
	return rows.slice(0, 4)


func _worldboss_raid_merge_catalog_fixture(base: Dictionary) -> Dictionary:
	var mode_id := _normalize_worldboss_raid_mode_id(base.get("mode", ""))
	var mode_data := _worldboss_raid_catalog_mode(mode_id)
	if mode_data.is_empty():
		return base
	var status := _as_dictionary(mode_data.get("status", {}))
	var rotation := _as_dictionary(mode_data.get("rotation", {}))
	var hp := _as_dictionary(mode_data.get("hp", {}))
	var season := _as_dictionary(mode_data.get("season", {}))
	var event := _as_dictionary(mode_data.get("event", {}))
	var reset := _as_dictionary(mode_data.get("reset", {}))
	base["source_label"] = str(mode_data.get("source_label", "fixture_reconstruction"))
	base["catalog_id"] = str(_worldboss_raid_catalog().get("catalog_id", "world_boss_raid_fixture"))
	base["season_id"] = str(season.get("season_id", ""))
	base["season_label"] = str(season.get("label", ""))
	base["event_id"] = str(event.get("event_id", ""))
	base["event_label"] = str(event.get("label", ""))
	base["rotation_id"] = str(rotation.get("rotation_id", ""))
	base["title"] = str(mode_data.get("title", base.get("title", "")))
	base["native_title"] = str(mode_data.get("native_title", base.get("native_title", "")))
	base["status"] = str(status.get("display_label", status.get("label", base.get("status", "OPEN"))))
	base["status_label"] = str(status.get("display_label", status.get("label", base.get("status", "OPEN"))))
	base["boss_id"] = _safe_int(rotation.get("boss_id", base.get("boss_id", 0)), _safe_int(base.get("boss_id", 0), 0))
	base["boss_name"] = str(rotation.get("boss_name", base.get("boss_name", "Boss")))
	base["boss_level"] = maxi(_safe_int(rotation.get("boss_level", base.get("boss_level", 1)), _safe_int(base.get("boss_level", 1), 1)), 1)
	base["boss_grade"] = str(rotation.get("boss_grade", base.get("boss_grade", "GRADE")))
	base["seq"] = _safe_int(rotation.get("seq", base.get("seq", 0)), _safe_int(base.get("seq", 0), 0))
	base["game_mode"] = _safe_int(rotation.get("game_mode", base.get("game_mode", 0)), _safe_int(base.get("game_mode", 0), 0))
	base["mode_tag"] = str(rotation.get("mode_tag", base.get("mode_tag", mode_id)))
	base["raid_key"] = str(rotation.get("raid_key", base.get("raid_key", "")))
	base["hp"] = maxi(_safe_int(hp.get("current", rotation.get("current_hp", base.get("hp", 0))), _safe_int(base.get("hp", 0), 0)), 0)
	base["max_hp"] = maxi(_safe_int(hp.get("max", rotation.get("max_hp", base.get("max_hp", 1))), _safe_int(base.get("max_hp", 1), 1)), 1)
	base["join_players"] = maxi(_safe_int(rotation.get("join_players", base.get("join_players", 0)), _safe_int(base.get("join_players", 0), 0)), 0)
	base["battle_hp"] = maxi(_safe_int(rotation.get("battle_hp", base.get("battle_hp", 1)), _safe_int(base.get("battle_hp", 1), 1)), 1)
	base["battle_damage"] = maxi(_safe_int(rotation.get("battle_damage", base.get("battle_damage", 1)), _safe_int(base.get("battle_damage", 1), 1)), 1)
	base["match_count_reset"] = maxi(_safe_int(rotation.get("match_count_reset", base.get("match_count_reset", 6)), _safe_int(base.get("match_count_reset", 6), 6)), 1)
	base["reward_previews"] = _worldboss_raid_compact_reward_rows(mode_data)
	base["ranking_rows"] = (mode_data.get("ranking_fallback_rows", []) as Array).duplicate(true) if mode_data.get("ranking_fallback_rows", []) is Array else []
	base["recent_attackers"] = (mode_data.get("result_history_sample_rows", []) as Array).duplicate(true) if mode_data.get("result_history_sample_rows", []) is Array else []
	base["result_history_rows"] = (mode_data.get("result_history_sample_rows", []) as Array).duplicate(true) if mode_data.get("result_history_sample_rows", []) is Array else []
	base["reset"] = reset.duplicate(true)
	base["failure_policy"] = _as_dictionary(reset.get("failure_policy", {})).duplicate(true)
	base["friend_helper_refresh"] = _as_dictionary(mode_data.get("friend_helper_refresh", {})).duplicate(true)
	base["atlas_frame_hints"] = (mode_data.get("atlas_frame_hints", []) as Array).duplicate(true) if mode_data.get("atlas_frame_hints", []) is Array else []
	base["truth_boundary"] = _worldboss_raid_catalog_truth_note()
	base["attempt_reset_hour"] = clampi(_safe_int(reset.get("local_reset_hour", _daily_profile_reset_hour()), _daily_profile_reset_hour()), 0, 23)
	base["attempts_per_reset"] = maxi(_safe_int(reset.get("attempts_per_reset", base.get("max_attempts", 1)), _safe_int(base.get("max_attempts", 1), 1)), 1)
	base["max_attempts"] = _safe_int(base.get("attempts_per_reset", base.get("max_attempts", 1)), 1)
	base["timer_source"] = "local_attempt_reset"
	base["time_left_seconds"] = maxi(_safe_int(base.get("time_left_seconds", 75600), 75600), 0)
	return base


func _worldboss_raid_apply_runtime_reset(row: Dictionary) -> Dictionary:
	var reset := _as_dictionary(row.get("reset", {}))
	var fallback_attempts := maxi(_safe_int(row.get("max_attempts", 1), 1), 1)
	var reset_hour := clampi(_safe_int(reset.get("local_reset_hour", row.get("attempt_reset_hour", _daily_profile_reset_hour())), _daily_profile_reset_hour()), 0, 23)
	var attempts_per_reset := maxi(_safe_int(reset.get("attempts_per_reset", row.get("attempts_per_reset", fallback_attempts)), fallback_attempts), 1)
	var seconds_until_reset := get_seconds_until_next_local_reset(reset_hour)
	row["attempt_reset_hour"] = reset_hour
	row["attempts_per_reset"] = attempts_per_reset
	row["max_attempts"] = attempts_per_reset
	row["seconds_until_attempt_reset"] = seconds_until_reset
	row["time_left_seconds"] = seconds_until_reset
	row["timer_source"] = "local_attempt_reset"
	return row


func _worldboss_raid_fixture(mode_id: String) -> Dictionary:
	match _normalize_worldboss_raid_mode_id(mode_id):
		"worldboss":
			return _worldboss_raid_merge_catalog_fixture({
				"mode": "worldboss",
				"title": "WORLD BOSS",
				"native_title": "WORLDBOSS",
				"status": "APPEAR",
				"boss_id": 100,
				"boss_name": "Ancient World Boss",
				"boss_level": 99,
				"boss_grade": "SPECIAL",
				"hp": 741250,
				"max_hp": 1000000,
				"damage": 184320,
				"block": 351,
				"rank": 42,
				"join_players": 8124,
				"battle_hp": 45000,
				"battle_damage": 780,
				"battle_unit": "res://ref/sprites/hellboss_unit_100.png",
				"illustration": "res://ref/sprites/hell_boss_ill_100.png",
				"thumbnail": "res://ref/sprites/hellboss_thum_100.png",
				"mode_tag": "world_boss",
				"game_mode": 3,
				"seq": 41,
				"time_limit_seconds": 180,
				"attempts_key": "worldboss_attempts",
				"max_attempts": 1,
				"stamina_cost": 1,
				"reward_exp": 1,
				"reward_gold": 1,
			})
		"raid":
			return _worldboss_raid_merge_catalog_fixture({
				"mode": "raid",
				"title": "RAID",
				"native_title": "RAID",
				"status": "OPEN",
				"boss_id": 6,
				"boss_name": "Infernal Raid Boss",
				"boss_level": 64,
				"boss_grade": "GRADE 3",
				"hp": 128300,
				"max_hp": 180000,
				"damage": 61420,
				"block": 129,
				"rank": 8,
				"join_players": 18,
				"battle_hp": 26000,
				"battle_damage": 520,
				"battle_unit": "res://ref/sprites/boss_006.png",
				"illustration": "res://ref/sprites/boss_ill_006.png",
				"thumbnail": "res://ref/sprites/boss_thum_006.png",
				"mode_tag": "raid",
				"game_mode": 1,
				"seq": 12,
				"raid_key": "sample_raid_key_006",
				"time_limit_seconds": 180,
				"attempts_key": "raid_attempts",
				"max_attempts": 2,
				"stamina_cost": 1,
				"reward_exp": 1,
				"reward_gold": 1,
			})
		"bossraid":
			return _worldboss_raid_merge_catalog_fixture({
				"mode": "bossraid",
				"title": "BOSS RAID",
				"native_title": "FRIEND CHAMPION",
				"status": "FRIEND SELECT",
				"boss_id": 6,
				"boss_name": "Friend Champion Raid",
				"boss_level": 58,
				"boss_grade": "HELPER",
				"hp": 92300,
				"max_hp": 130000,
				"damage": 38400,
				"block": 88,
				"rank": 3,
				"join_players": 4,
				"battle_hp": 22000,
				"battle_damage": 460,
				"battle_unit": "res://ref/sprites/hellboss_unit_006.png",
				"illustration": "res://ref/sprites/hell_boss_ill_006.png",
				"thumbnail": "res://ref/sprites/hellboss_thum_006.png",
				"mode_tag": "boss_raid",
				"game_mode": 7,
				"seq": 7,
				"friend_code": "FR-1003",
				"time_limit_seconds": 180,
				"attempts_key": "bossraid_attempts",
				"max_attempts": 1,
				"match_count_reset": 6,
				"reward_exp": 1,
				"reward_gold": 1,
			})
	return {}


func _normalize_worldboss_raid_mode_id(mode_id: Variant) -> String:
	var normalized := str(mode_id).strip_edges().to_lower().replace("-", "_")
	match normalized:
		"worldboss", "world_boss":
			return "worldboss"
		"raid":
			return "raid"
		"bossraid", "boss_raid":
			return "bossraid"
	return ""


func _worldboss_raid_truth_note() -> String:
	return "IDA proves the client endpoints, parser models, payload field names, and ScenePuzzle gameMode split; exact live rotations, rewards, ranks, current HP, and raid keys remain server-owned fixtures unless backed by payload captures."


func _default_worldboss_raid_totals() -> Dictionary:
	return {
		"worldboss_attacks": 0,
		"worldboss_wins": 0,
		"worldboss_damage": 0,
		"worldboss_block": 0,
		"raid_attacks": 0,
		"raid_wins": 0,
		"raid_damage": 0,
		"bossraid_attacks": 0,
		"bossraid_wins": 0,
		"bossraid_damage": 0,
	}


func _sanitize_worldboss_raid_totals(totals_variant: Variant) -> Dictionary:
	var defaults := _default_worldboss_raid_totals()
	var incoming := _as_dictionary(totals_variant)
	var totals := {}
	for key: String in defaults.keys():
		totals[key] = maxi(_safe_int(incoming.get(key, defaults[key]), defaults[key]), 0)
	return totals


func _default_worldboss_raid_friend_rows() -> Array:
	return [
		{"friend_code": "FR-1001", "name": "Mira", "level": 51, "helper_id": "ruby_vanguard", "helper_name": "Ruby Vanguard", "helper_card_id": 91, "leaderCard": 91, "slot": [91], "image": "leaderCard:91", "force": 8420, "portrait": "res://ref/sprites/unit_091.png", "helper_stale": false, "missing_helper_key": false},
		{"friend_code": "FR-1002", "name": "Coda", "level": 47, "helper_id": "azure_oracle", "helper_name": "Azure Oracle", "helper_card_id": 92, "leaderCard": 92, "slot": [92], "image": "leaderCard:92", "force": 7980, "portrait": "res://ref/sprites/unit_092.png", "helper_stale": false, "missing_helper_key": false},
		{"friend_code": "FR-1003", "name": "Lyra", "level": 58, "helper_id": "solar_knight", "helper_name": "Solar Knight", "helper_card_id": 94, "leaderCard": 94, "slot": [94], "image": "leaderCard:94", "force": 9360, "portrait": "res://ref/sprites/unit_094.png", "helper_stale": false, "missing_helper_key": false},
	]


func _worldboss_raid_slug(value: Variant, fallback: String = "helper") -> String:
	var text := str(value).strip_edges().to_lower()
	var slug := ""
	for index in range(text.length()):
		var code := text.unicode_at(index)
		var is_alnum := (code >= 48 and code <= 57) or (code >= 97 and code <= 122)
		if is_alnum:
			slug += char(code)
		elif slug != "" and not slug.ends_with("_"):
			slug += "_"
	slug = slug.strip_edges().trim_suffix("_")
	return slug if slug != "" else fallback


func _sanitize_worldboss_raid_helper_id(row: Dictionary, friend_code: String) -> String:
	var helper_id := str(row.get("helper_id", row.get("helper_code", ""))).strip_edges()
	if helper_id != "":
		return helper_id
	var helper_name := str(row.get("helper_name", row.get("helper_unit", ""))).strip_edges()
	if helper_name != "":
		return _worldboss_raid_slug(helper_name, friend_code)
	return _worldboss_raid_slug(friend_code, "friend_helper")


func _sanitize_worldboss_raid_friend_rows(rows_variant: Variant) -> Array:
	var incoming_rows: Array = rows_variant if rows_variant is Array else _default_worldboss_raid_friend_rows()
	var rows: Array = []
	for row_variant: Variant in incoming_rows:
		var row := _as_dictionary(row_variant)
		var friend_code := str(row.get("friend_code", row.get("code", ""))).strip_edges()
		if friend_code == "":
			continue
		var helper_name := str(row.get("helper_name", row.get("helper_unit", "Helper"))).strip_edges()
		if helper_name == "":
			helper_name = "Helper"
		var helper_id := _sanitize_worldboss_raid_helper_id(row, friend_code)
		var slot_values: Array = []
		var raw_slots: Variant = row.get("slot", [])
		if raw_slots is Array:
			for slot_variant: Variant in raw_slots:
				var slot_card_id := _safe_int(slot_variant, 0)
				if slot_card_id > 0:
					slot_values.append(slot_card_id)
		var helper_card_id := _safe_int(row.get("helper_card_id", row.get("leaderCard", row.get("leader_card", 0))), 0)
		if helper_card_id <= 0 and not slot_values.is_empty():
			helper_card_id = _safe_int(slot_values[0], 0)
		var leader_card_id := _safe_int(row.get("leaderCard", row.get("leader_card", helper_card_id)), helper_card_id)
		if leader_card_id <= 0:
			leader_card_id = helper_card_id
		if slot_values.is_empty() and leader_card_id > 0:
			slot_values.append(leader_card_id)
		var image_value := str(row.get("image", "")).strip_edges()
		if image_value == "" and leader_card_id > 0:
			image_value = "leaderCard:%d" % leader_card_id
		var stale_reason := str(row.get("stale_reason", "")).strip_edges()
		var missing_helper := _safe_bool(row.get("missing_helper_key", false)) or _safe_bool(row.get("missingHelperKey", false))
		missing_helper = missing_helper or (helper_card_id <= 0 and str(row.get("helper_id", row.get("helper_code", ""))).strip_edges() == "")
		rows.append({
			"friend_code": friend_code,
			"goanftlfgdj_frCode": str(row.get("goanftlfgdj_frCode", friend_code)).strip_edges(),
			"name": str(row.get("name", "Friend")).strip_edges(),
			"level": maxi(_safe_int(row.get("level", 1), 1), 1),
			"helper_id": helper_id,
			"helper_name": helper_name,
			"helper_code": str(row.get("helper_code", helper_id)).strip_edges(),
			"helper_card_id": helper_card_id,
			"leaderCard": leader_card_id,
			"slot": slot_values.duplicate(true),
			"image": image_value,
			"force": maxi(_safe_int(row.get("force", 0), 0), 0),
			"portrait": str(row.get("portrait", "res://ref/sprites/unit_091.png")).strip_edges(),
			"helper_stale": _safe_bool(row.get("helper_stale", row.get("stale_helper", row.get("stale", false)))),
			"missing_helper_key": missing_helper,
			"stale_reason": stale_reason,
			"last_refresh": str(row.get("last_refresh", row.get("refreshed_at", ""))).strip_edges(),
			"source": str(row.get("source", "")).strip_edges(),
		})
	if rows.is_empty():
		rows = _default_worldboss_raid_friend_rows()
	return rows


func _worldboss_raid_selected_friend_row(state_data: Dictionary, friend_code: String) -> Dictionary:
	var clean_code := friend_code.strip_edges()
	var rows := _sanitize_worldboss_raid_friend_rows(state_data.get("friend_rows", []))
	for row_variant: Variant in rows:
		var row := _as_dictionary(row_variant)
		if clean_code != "" and str(row.get("friend_code", "")) == clean_code:
			return row.duplicate(true)
	if clean_code != "":
		return {
			"friend_code": clean_code,
			"name": "Missing Friend",
			"level": 1,
			"helper_id": "",
			"helper_name": "Missing Helper",
			"helper_code": "",
			"helper_card_id": 0,
			"leaderCard": 0,
			"slot": [],
			"image": "",
			"force": 0,
			"portrait": "res://ref/sprites/unit_091.png",
			"helper_stale": true,
			"missing_helper_key": true,
			"stale_reason": "Selected Social friend is missing from the local friend list.",
			"last_refresh": "",
			"source": "local_social_sim",
		}
	if not rows.is_empty():
		return _as_dictionary(rows[0]).duplicate(true)
	return {}


func _sanitize_worldboss_raid_result_history(rows_variant: Variant) -> Array:
	var incoming_rows: Array = rows_variant if rows_variant is Array else []
	var rows: Array = []
	for row_variant: Variant in incoming_rows:
		var row := _as_dictionary(row_variant)
		if row.is_empty():
			continue
		rows.append(row.duplicate(true))
		if rows.size() >= 12:
			break
	return rows


func _sanitize_worldboss_raid_boss_state(state_variant: Variant) -> Dictionary:
	var incoming := _as_dictionary(state_variant)
	var state := {}
	for mode_id in ["worldboss", "raid", "bossraid"]:
		var row := _as_dictionary(incoming.get(mode_id, {}))
		if row.is_empty():
			continue
		state[mode_id] = {
			"current_hp": maxi(_safe_int(row.get("current_hp", row.get("hp", 0)), 0), 0),
			"max_hp": maxi(_safe_int(row.get("max_hp", 1), 1), 1),
			"participants": maxi(_safe_int(row.get("participants", row.get("join_players", 0)), 0), 0),
			"player_contribution": maxi(_safe_int(row.get("player_contribution", row.get("damage", 0)), 0), 0),
			"player_block": maxi(_safe_int(row.get("player_block", row.get("block", 0)), 0), 0),
			"last_attack_unix": maxi(_safe_int(row.get("last_attack_unix", 0), 0), 0),
		}
	return state


func _sanitize_worldboss_raid_participation_claims(claims_variant: Variant) -> Dictionary:
	var incoming := _as_dictionary(claims_variant)
	var claims := {}
	for key_variant: Variant in incoming.keys():
		var participation_key := str(key_variant).strip_edges()
		if participation_key == "":
			continue
		var row := _as_dictionary(incoming.get(key_variant, {}))
		claims[participation_key] = {
			"participation_key": participation_key,
			"mode": _normalize_worldboss_raid_mode_id(row.get("mode", "")),
			"ready": _safe_bool(row.get("ready", false)),
			"claimed": _safe_bool(row.get("claimed", false)),
			"claim_version": maxi(_safe_int(row.get("claim_version", 1), 1), 1),
			"updated_unix": maxi(_safe_int(row.get("updated_unix", 0), 0), 0),
			"claimed_unix": maxi(_safe_int(row.get("claimed_unix", 0), 0), 0),
			"reward_summary": str(row.get("reward_summary", "")).strip_edges(),
			"grant_count": maxi(_safe_int(row.get("grant_count", 0), 0), 0),
		}
	return claims


func _sanitize_worldboss_raid_participation_boss_state(state_variant: Variant) -> Dictionary:
	var incoming := _as_dictionary(state_variant)
	var state := {}
	for key_variant: Variant in incoming.keys():
		var participation_key := str(key_variant).strip_edges()
		if participation_key == "":
			continue
		var row := _as_dictionary(incoming.get(key_variant, {}))
		state[participation_key] = {
			"participation_key": participation_key,
			"mode": _normalize_worldboss_raid_mode_id(row.get("mode", "")),
			"current_hp": maxi(_safe_int(row.get("current_hp", row.get("hp", 0)), 0), 0),
			"max_hp": maxi(_safe_int(row.get("max_hp", 1), 1), 1),
			"participants": maxi(_safe_int(row.get("participants", row.get("join_players", 0)), 0), 0),
			"player_contribution": maxi(_safe_int(row.get("player_contribution", row.get("damage", 0)), 0), 0),
			"player_block": maxi(_safe_int(row.get("player_block", row.get("block", 0)), 0), 0),
			"last_attack_unix": maxi(_safe_int(row.get("last_attack_unix", 0), 0), 0),
			"boss_defeated": _safe_bool(row.get("boss_defeated", false)),
			"raid_key": str(row.get("raid_key", "")).strip_edges(),
			"friend_code": str(row.get("friend_code", "")).strip_edges(),
			"helper_id": str(row.get("helper_id", "")).strip_edges(),
			"season_id": str(row.get("season_id", "")).strip_edges(),
			"rotation_id": str(row.get("rotation_id", "")).strip_edges(),
		}
	return state


func _worldboss_raid_participation_key(mode_id: String, fixture: Dictionary = {}, friend_row: Dictionary = {}, raid_key_override: String = "", helper_id_override: String = "", friend_code_override: String = "") -> String:
	var normalized := _normalize_worldboss_raid_mode_id(mode_id)
	match normalized:
		"worldboss":
			var season_id := str(fixture.get("season_id", "")).strip_edges()
			var rotation_id := str(fixture.get("rotation_id", "")).strip_edges()
			return "worldboss:%s:%s" % [season_id, rotation_id]
		"raid":
			var raid_key := raid_key_override.strip_edges()
			if raid_key == "":
				raid_key = str(fixture.get("raid_key", "")).strip_edges()
			return "raid:%s" % raid_key
		"bossraid":
			var friend_code := friend_code_override.strip_edges()
			if friend_code == "":
				friend_code = str(friend_row.get("friend_code", fixture.get("friend_code", ""))).strip_edges()
			var helper_id := helper_id_override.strip_edges()
			if helper_id == "":
				helper_id = str(friend_row.get("helper_id", "")).strip_edges()
			if helper_id == "":
				helper_id = _sanitize_worldboss_raid_helper_id(friend_row, friend_code)
			return "bossraid:%s:%s" % [friend_code, helper_id]
	return ""


func _worldboss_raid_claim_state(state_data: Dictionary, mode_id: String, attempts_remaining: int, participation_key: String = "") -> String:
	var participation_claims := _sanitize_worldboss_raid_participation_claims(state_data.get("participation_claims", {}))
	var claim := _as_dictionary(participation_claims.get(participation_key, {})) if participation_key != "" else {}
	var reward_claims := _as_dictionary(state_data.get("reward_claims", {}))
	if claim.is_empty():
		claim = _as_dictionary(reward_claims.get(mode_id, {}))
	if _safe_bool(claim.get("claimed", false)):
		return "CLAIMED"
	if _safe_bool(claim.get("ready", false)):
		return "REWARD READY"
	var boss_state := _sanitize_worldboss_raid_participation_boss_state(state_data.get("participation_boss_state", {}))
	var boss_row := _as_dictionary(boss_state.get(participation_key, {})) if participation_key != "" else {}
	if _safe_int(boss_row.get("player_contribution", 0), 0) > 0 or _safe_int(boss_row.get("player_block", 0), 0) > 0:
		return "REWARD READY"
	if attempts_remaining <= 0:
		return "COOLDOWN"
	return "OPEN"


func _new_worldboss_raid_state(daily_reset_stamp: String = "") -> Dictionary:
	return {
		"daily_reset_stamp": daily_reset_stamp,
		"selected_mode": "worldboss",
		"selected_friend_code": "FR-1003",
		"worldboss_attempts": 1,
		"raid_attempts": 2,
		"bossraid_attempts": 1,
		"active_attempts": {},
		"last_results": {},
		"reward_claims": {},
		"boss_state": {},
		"result_history": [],
		"friend_refresh_stamp": daily_reset_stamp,
		"active_attempt_recovery": "commit_as_quit_after_timeout",
		"totals": _default_worldboss_raid_totals(),
		"friend_rows": _default_worldboss_raid_friend_rows(),
	}


func _sanitize_worldboss_raid_state(state_variant: Variant, daily_reset_stamp: String = "") -> Dictionary:
	var incoming := _as_dictionary(state_variant)
	var state := _new_worldboss_raid_state(str(incoming.get("daily_reset_stamp", daily_reset_stamp)).strip_edges())
	var selected_mode := _normalize_worldboss_raid_mode_id(incoming.get("selected_mode", state["selected_mode"]))
	state["selected_mode"] = selected_mode if selected_mode != "" else "worldboss"
	state["selected_friend_code"] = str(incoming.get("selected_friend_code", state["selected_friend_code"])).strip_edges()
	state["worldboss_attempts"] = clampi(_safe_int(incoming.get("worldboss_attempts", state["worldboss_attempts"]), state["worldboss_attempts"]), 0, 99)
	state["raid_attempts"] = clampi(_safe_int(incoming.get("raid_attempts", state["raid_attempts"]), state["raid_attempts"]), 0, 99)
	state["bossraid_attempts"] = clampi(_safe_int(incoming.get("bossraid_attempts", state["bossraid_attempts"]), state["bossraid_attempts"]), 0, 99)
	state["active_attempts"] = _as_dictionary(incoming.get("active_attempts", {})).duplicate(true)
	state["last_results"] = _as_dictionary(incoming.get("last_results", {})).duplicate(true)
	state["claim_version"] = 1
	state["participation_claims"] = _sanitize_worldboss_raid_participation_claims(incoming.get("participation_claims", {}))
	state["participation_boss_state"] = _sanitize_worldboss_raid_participation_boss_state(incoming.get("participation_boss_state", {}))
	state["reward_claims"] = _as_dictionary(incoming.get("reward_claims", {})).duplicate(true)
	state["boss_state"] = _sanitize_worldboss_raid_boss_state(incoming.get("boss_state", {}))
	state["result_history"] = _sanitize_worldboss_raid_result_history(incoming.get("result_history", []))
	state["friend_refresh_stamp"] = str(incoming.get("friend_refresh_stamp", state["friend_refresh_stamp"])).strip_edges()
	state["active_attempt_recovery"] = str(incoming.get("active_attempt_recovery", state["active_attempt_recovery"])).strip_edges()
	state["totals"] = _sanitize_worldboss_raid_totals(incoming.get("totals", {}))
	state["friend_rows"] = _sanitize_worldboss_raid_friend_rows(incoming.get("friend_rows", _default_worldboss_raid_friend_rows()))
	_migrate_worldboss_raid_legacy_keyed_state(state)
	if daily_reset_stamp != "" and str(state.get("daily_reset_stamp", "")).strip_edges() != daily_reset_stamp:
		var reset_state := _new_worldboss_raid_state(daily_reset_stamp)
		reset_state["selected_mode"] = state["selected_mode"]
		reset_state["selected_friend_code"] = state["selected_friend_code"]
		reset_state["last_results"] = state["last_results"]
		reset_state["participation_claims"] = state["participation_claims"]
		reset_state["participation_boss_state"] = state["participation_boss_state"]
		reset_state["boss_state"] = state["boss_state"]
		reset_state["result_history"] = state["result_history"]
		reset_state["totals"] = state["totals"]
		reset_state["friend_rows"] = state["friend_rows"]
		return reset_state
	return state


func _migrate_worldboss_raid_legacy_keyed_state(state: Dictionary) -> void:
	var participation_claims := _sanitize_worldboss_raid_participation_claims(state.get("participation_claims", {}))
	var participation_boss_state := _sanitize_worldboss_raid_participation_boss_state(state.get("participation_boss_state", {}))
	var legacy_claims := _as_dictionary(state.get("reward_claims", {}))
	var legacy_boss_state := _sanitize_worldboss_raid_boss_state(state.get("boss_state", {}))
	var friend_row := _worldboss_raid_selected_friend_row(state, str(state.get("selected_friend_code", "")))
	for mode_id in ["worldboss", "raid", "bossraid"]:
		var fixture := _worldboss_raid_fixture(mode_id)
		var participation_key := _worldboss_raid_participation_key(mode_id, fixture, friend_row)
		if participation_key == "":
			continue
		var legacy_claim := _as_dictionary(legacy_claims.get(mode_id, {}))
		if not legacy_claim.is_empty() and not participation_claims.has(participation_key):
			participation_claims[participation_key] = {
				"participation_key": participation_key,
				"mode": mode_id,
				"ready": _safe_bool(legacy_claim.get("ready", false)),
				"claimed": _safe_bool(legacy_claim.get("claimed", false)),
				"claim_version": 1,
				"updated_unix": maxi(_safe_int(legacy_claim.get("updated_unix", 0), 0), 0),
				"claimed_unix": maxi(_safe_int(legacy_claim.get("claimed_unix", 0), 0), 0),
				"reward_summary": str(legacy_claim.get("reward_summary", "")).strip_edges(),
				"grant_count": maxi(_safe_int(legacy_claim.get("grant_count", 0), 0), 0),
			}
		var legacy_boss := _as_dictionary(legacy_boss_state.get(mode_id, {}))
		if not legacy_boss.is_empty() and not participation_boss_state.has(participation_key):
			var migrated_boss := legacy_boss.duplicate(true)
			migrated_boss["participation_key"] = participation_key
			migrated_boss["mode"] = mode_id
			migrated_boss["boss_defeated"] = _safe_int(migrated_boss.get("current_hp", 0), 0) <= 0
			migrated_boss["raid_key"] = str(fixture.get("raid_key", "")).strip_edges()
			migrated_boss["friend_code"] = str(friend_row.get("friend_code", fixture.get("friend_code", ""))).strip_edges()
			migrated_boss["helper_id"] = str(friend_row.get("helper_id", "")).strip_edges()
			migrated_boss["season_id"] = str(fixture.get("season_id", "")).strip_edges()
			migrated_boss["rotation_id"] = str(fixture.get("rotation_id", "")).strip_edges()
			participation_boss_state[participation_key] = migrated_boss
	state["participation_claims"] = _sanitize_worldboss_raid_participation_claims(participation_claims)
	state["participation_boss_state"] = _sanitize_worldboss_raid_participation_boss_state(participation_boss_state)


func _new_daily_mission_state(reset_stamp: String) -> Dictionary:
	return {
		"reset_stamp": reset_stamp,
		"completion_claimed": false,
		"missions": _default_daily_mission_missions(),
	}


func _new_weekly_mission_state(reset_stamp: String) -> Dictionary:
	return {
		"reset_stamp": reset_stamp,
		"completion_claimed": false,
		"missions": _default_weekly_mission_missions(),
	}


func _new_battle_reward_state(daily_reset_stamp: String, weekly_reset_stamp: String) -> Dictionary:
	return {
		"daily_reset_stamp": daily_reset_stamp,
		"daily_participation_count": 0,
		"daily_claimed": false,
		"weekly_reset_stamp": weekly_reset_stamp,
		"weekly_matches": 0,
		"weekly_wins": 0,
		"weekly_claimed": false,
	}


func _new_hellgate_reward_state(daily_reset_stamp: String, weekly_reset_stamp: String) -> Dictionary:
	return {
		"daily_reset_stamp": daily_reset_stamp,
		"daily_participation_count": 0,
		"daily_claimed": false,
		"weekly_reset_stamp": weekly_reset_stamp,
		"weekly_clears": 0,
		"weekly_claimed": false,
		"weekly_claimed_chests": {},
		"max_gate_index": 0,
	}


func refresh_time_gated_profile_state(save_if_changed: bool = false, emit_profile_signal: bool = false) -> bool:
	var changed := false
	var social_changed := false
	var stamina_refresh := _refresh_stamina_state_internal(false, false)
	var stamina_changed := _safe_bool(stamina_refresh.get("changed", false))
	if stamina_changed:
		changed = true
	var current_cap: int = max(int(player_profile.get("daily_key_cap", DEFAULT_DAILY_KEY_CAP)), 1)
	if int(player_profile.get("daily_key_cap", 0)) != current_cap:
		player_profile["daily_key_cap"] = current_cap
		changed = true
	var current_keys: int = max(int(player_profile.get("daily_key", current_cap)), 0)
	var refreshed_keys: int = current_keys
	var reset_stamp: String = get_local_daily_reset_stamp(_daily_profile_reset_hour())
	var saved_stamp: String = str(player_profile.get("daily_key_last_reset_stamp", "")).strip_edges()
	if saved_stamp != reset_stamp:
		refreshed_keys = max(refreshed_keys, current_cap)
		player_profile["daily_key_last_reset_stamp"] = reset_stamp
		changed = true
	var shop_claim_reset_stamp := str(player_profile.get("shop_free_claim_reset_stamp", "")).strip_edges()
	if shop_claim_reset_stamp != reset_stamp:
		player_profile["shop_free_claim_reset_stamp"] = reset_stamp
		if _safe_bool(player_profile.get("shop_free_claimed", false)):
			player_profile["shop_free_claimed"] = false
		changed = true
	if int(player_profile.get("daily_key", -1)) != refreshed_keys:
		player_profile["daily_key"] = refreshed_keys
		changed = true
	var daily_mission_state := _sanitize_daily_mission_state(player_profile.get("daily_mission_state", {}))
	if str(daily_mission_state.get("reset_stamp", "")).strip_edges() != reset_stamp:
		daily_mission_state = _new_daily_mission_state(reset_stamp)
		player_profile["daily_mission_state"] = daily_mission_state
		changed = true
	else:
		player_profile["daily_mission_state"] = daily_mission_state
	var daily_dungeon_state := _sanitize_daily_dungeon_state(player_profile.get("daily_dungeon_state", {}), reset_stamp)
	if player_profile.get("daily_dungeon_state", {}) != daily_dungeon_state:
		player_profile["daily_dungeon_state"] = daily_dungeon_state
		changed = true
	else:
		player_profile["daily_dungeon_state"] = daily_dungeon_state
	var attendance_state := _sanitize_attendance_state(player_profile.get("attendance_state", {}))
	player_profile["attendance_state"] = attendance_state
	var daily_roulette_state := _sanitize_daily_roulette_state(player_profile.get("daily_roulette_state", {}), reset_stamp)
	if player_profile.get("daily_roulette_state", {}) != daily_roulette_state:
		player_profile["daily_roulette_state"] = daily_roulette_state
		changed = true
	else:
		player_profile["daily_roulette_state"] = daily_roulette_state
	var social_reset_stamp := _social_current_reset_stamp(reset_stamp)
	var social_state := _sanitize_social_friends_state(player_profile.get("social_friends_state", {}), social_reset_stamp)
	var social_player := _as_dictionary(social_state.get("player", {})).duplicate(true)
	social_player["friend_code"] = str(player_profile.get("friend_code", social_player.get("friend_code", DEFAULT_PLAYER_PROFILE.get("friend_code", "SP-100001")))).strip_edges()
	social_player["friend_point"] = maxi(_safe_int(player_profile.get("friend_point", social_player.get("friend_point", 0)), 0), 0)
	social_player["friend_count"] = _social_active_friend_count(social_state)
	social_state["player"] = social_player
	if player_profile.get("social_friends_state", {}) != social_state:
		player_profile["social_friends_state"] = social_state
		player_profile["friend_count"] = _safe_int(social_player.get("friend_count", player_profile.get("friend_count", 0)), 0)
		changed = true
		social_changed = true
	else:
		player_profile["social_friends_state"] = social_state
	var achievement_state := _sanitize_achievement_state(player_profile.get("achievement_state", {}))
	player_profile["achievement_state"] = achievement_state
	var activity_totals := _sanitize_activity_totals(player_profile.get("activity_totals", {}))
	player_profile["activity_totals"] = activity_totals
	var battle_reward_state := _sanitize_battle_reward_state(player_profile.get("battle_reward_state", {}))
	if str(battle_reward_state.get("daily_reset_stamp", "")).strip_edges() != reset_stamp:
		battle_reward_state["daily_reset_stamp"] = reset_stamp
		battle_reward_state["daily_participation_count"] = 0
		battle_reward_state["daily_claimed"] = false
		player_profile["battle_reward_state"] = battle_reward_state
		changed = true
	else:
		player_profile["battle_reward_state"] = battle_reward_state
	var hellgate_reward_state := _sanitize_hellgate_reward_state(player_profile.get("hellgate_reward_state", {}))
	if str(hellgate_reward_state.get("daily_reset_stamp", "")).strip_edges() != reset_stamp:
		hellgate_reward_state["daily_reset_stamp"] = reset_stamp
		hellgate_reward_state["daily_participation_count"] = 0
		hellgate_reward_state["daily_claimed"] = false
		player_profile["hellgate_reward_state"] = hellgate_reward_state
		changed = true
	else:
		player_profile["hellgate_reward_state"] = hellgate_reward_state
	var worldboss_raid_state := _sanitize_worldboss_raid_state(player_profile.get("worldboss_raid_state", {}), reset_stamp)
	if player_profile.get("worldboss_raid_state", {}) != worldboss_raid_state:
		player_profile["worldboss_raid_state"] = worldboss_raid_state
		changed = true
	else:
		player_profile["worldboss_raid_state"] = worldboss_raid_state
	var attendance_reset_stamp := str(guild_state.get("attendance_reset_stamp", "")).strip_edges()
	if attendance_reset_stamp != reset_stamp:
		guild_state["attendance_reset_stamp"] = reset_stamp
		if _safe_bool(guild_state.get("attendance_claimed", false)):
			guild_state["attendance_claimed"] = false
		changed = true
	var weekly_reset_stamp: String = get_local_weekly_reset_stamp(_weekly_profile_reset_iso_weekday(), _weekly_profile_reset_hour())
	var weekly_mission_state := _sanitize_weekly_mission_state(player_profile.get("weekly_mission_state", {}))
	if str(weekly_mission_state.get("reset_stamp", "")).strip_edges() != weekly_reset_stamp:
		weekly_mission_state = _new_weekly_mission_state(weekly_reset_stamp)
		player_profile["weekly_mission_state"] = weekly_mission_state
		changed = true
	else:
		player_profile["weekly_mission_state"] = weekly_mission_state
	var war_info: Dictionary = _as_dictionary(guild_state.get("war", {})).duplicate(true)
	var stored_week_stamp: String = str(war_info.get("reward_reset_week_stamp", "")).strip_edges()
	if stored_week_stamp != weekly_reset_stamp:
		war_info = _reset_guild_war_weekly_state(war_info, weekly_reset_stamp)
		guild_state["war"] = war_info
		changed = true
	if str(battle_reward_state.get("weekly_reset_stamp", "")).strip_edges() != weekly_reset_stamp:
		battle_reward_state["weekly_reset_stamp"] = weekly_reset_stamp
		battle_reward_state["weekly_matches"] = 0
		battle_reward_state["weekly_wins"] = 0
		battle_reward_state["weekly_claimed"] = false
		player_profile["battle_reward_state"] = battle_reward_state
		changed = true
	var battle_mode_state := _sanitize_battle_mode_state(player_profile.get("battle_mode_state", {}))
	if str(battle_mode_state.get("season_id", "")).strip_edges() != weekly_reset_stamp:
		battle_mode_state = _battle_mode_roll_season_state(battle_mode_state, weekly_reset_stamp)
		player_profile["battle_mode_state"] = battle_mode_state
		changed = true
	else:
		player_profile["battle_mode_state"] = battle_mode_state
	if str(hellgate_reward_state.get("weekly_reset_stamp", "")).strip_edges() != weekly_reset_stamp:
		hellgate_reward_state["weekly_reset_stamp"] = weekly_reset_stamp
		hellgate_reward_state["weekly_clears"] = 0
		hellgate_reward_state["weekly_claimed"] = false
		hellgate_reward_state["weekly_claimed_chests"] = {}
		hellgate_reward_state["max_gate_index"] = 0
		player_profile["hellgate_reward_state"] = hellgate_reward_state
		changed = true
	if changed:
		_queue_push_notification_reschedule()
	if changed and save_if_changed:
		save_game()
	if changed and emit_profile_signal:
		player_profile_changed.emit()
	if social_changed and emit_profile_signal:
		social_state_changed.emit()
	if stamina_changed and emit_profile_signal:
		stamina_state_changed.emit()
	return changed


func get_player_profile_snapshot() -> Dictionary:
	refresh_time_gated_profile_state(true, false)
	return player_profile.duplicate(true)


func get_monster_discovery_state_snapshot() -> Dictionary:
	var state := _sanitize_monster_discovery_state(player_profile.get("monster_discovery_state", {}))
	player_profile["monster_discovery_state"] = state
	return state.duplicate(true)


func is_monster_discovered(monster_id: int) -> bool:
	if not _monster_discovery_id_is_eligible(monster_id):
		return false
	var state := get_monster_discovery_state_snapshot()
	return (state.get("seen_ids", []) as Array).has(monster_id)


func pending_monster_discoveries(monster_ids: Array) -> Array[int]:
	var state := get_monster_discovery_state_snapshot()
	var seen_ids: Array = state.get("seen_ids", [])
	var pending: Array[int] = []
	for id_variant: Variant in monster_ids:
		var monster_id := _safe_int(id_variant, 0)
		if not _monster_discovery_id_is_eligible(monster_id):
			continue
		if seen_ids.has(monster_id) or pending.has(monster_id):
			continue
		pending.append(monster_id)
	return pending


func claim_monster_discovery(monster_id: int, gold_amount: int = 1000) -> Dictionary:
	var result := {
		"monster_id": monster_id,
		"eligible": _monster_discovery_id_is_eligible(monster_id),
		"already_seen": false,
		"claimed": false,
		"gold_reward": 0,
		"gold_before": maxi(_safe_int(player_profile.get("gold", 0), 0), 0),
		"gold_after": maxi(_safe_int(player_profile.get("gold", 0), 0), 0),
	}
	if not _safe_bool(result.get("eligible", false)):
		return result

	var state := get_monster_discovery_state_snapshot()
	var seen_ids: Array = state.get("seen_ids", [])
	if seen_ids.has(monster_id):
		result["already_seen"] = true
		return result

	var reward := maxi(gold_amount, 0)
	seen_ids.append(monster_id)
	state["seen_ids"] = _sanitize_monster_discovery_seen_ids(seen_ids)
	player_profile["monster_discovery_state"] = state
	var gold_after := _grant_currency_profile_key_internal("gold", reward)
	result["claimed"] = true
	result["gold_reward"] = reward
	result["gold_after"] = gold_after
	save_game()
	player_profile_changed.emit()
	return result


func get_social_friends_snapshot() -> Dictionary:
	refresh_time_gated_profile_state(true, false)
	var state := _mutable_social_friends_state()
	var snapshot := state.duplicate(true)
	var player := _as_dictionary(snapshot.get("player", {})).duplicate(true)
	player["friend_point"] = maxi(_safe_int(player_profile.get("friend_point", player.get("friend_point", 0)), 0), 0)
	player["friend_count"] = _social_active_friend_count(snapshot)
	snapshot["player"] = player
	snapshot["friend_point"] = player["friend_point"]
	snapshot["friend_count"] = player["friend_count"]
	var unread_board_count := _social_unread_board_count(snapshot)
	var claimable_gift_count := _social_claimable_gift_count(snapshot)
	var heart_available_count := _social_available_heart_count(snapshot)
	var incoming_count := (snapshot.get("incoming_requests", []) as Array).size() if snapshot.get("incoming_requests", []) is Array else 0
	var claimable_code_count := 0
	for reward_value: Variant in snapshot.get("code_rewards", []):
		var reward := _as_dictionary(reward_value)
		if _safe_bool(reward.get("clear", false)) and not _safe_bool(reward.get("received", false)):
			claimable_code_count += 1
	var friends_by_code := {}
	for friend_value: Variant in snapshot.get("friends", []):
		var friend := _as_dictionary(friend_value)
		var code := str(friend.get("frCode", "")).strip_edges()
		if code != "":
			friends_by_code[code] = friend.duplicate(true)
	snapshot["friends_by_frCode"] = friends_by_code
	snapshot["unread_board_count"] = unread_board_count
	snapshot["claimable_gift_count"] = claimable_gift_count
	snapshot["heart_available_count"] = heart_available_count
	snapshot["like_available_count"] = heart_available_count
	snapshot["incoming_request_count"] = incoming_count
	snapshot["claimable_code_reward_count"] = claimable_code_count
	snapshot["badge_count"] = unread_board_count + claimable_gift_count + incoming_count + claimable_code_count
	snapshot["fixture_labeled"] = true
	snapshot["truth_boundary"] = _social_friends_catalog().get("source", {}).get("fixture_boundary", "")
	snapshot["seconds_until_daily_reset"] = get_seconds_until_next_local_reset(_daily_profile_reset_hour())
	snapshot["reset_hour"] = _daily_profile_reset_hour()
	snapshot["debug_day_offset"] = maxi(_safe_int(snapshot.get("debug_day_offset", 0), 0), 0)
	snapshot["daily_reset_label"] = str(snapshot.get("daily_reset_stamp", ""))
	snapshot["invite_rotation_stamp"] = str(snapshot.get("invite_rotation_stamp", snapshot.get("daily_reset_stamp", "")))
	return snapshot


func send_social_friend_heart(friend_code: String) -> Dictionary:
	var clean_code := friend_code.strip_edges()
	if clean_code == "":
		return _social_result(false, "Friend code is required.", {}, [], false, "missing_friend_code")
	var state := _mutable_social_friends_state()
	var friends: Array = state.get("friends", []) if state.get("friends", []) is Array else []
	var index := _find_social_row_index(friends, "frCode", clean_code)
	if index < 0:
		return _social_result(false, "Friend %s was not found." % clean_code, state, [], false, "friend_not_found")
	var friend := _as_dictionary(friends[index]).duplicate(true)
	if str(friend.get("status", "active")).strip_edges().to_lower() == "removed":
		return _social_result(false, "Friend %s is removed." % clean_code, state, [], false, "friend_removed")
	var ledger := _social_ledger_from_variant(state.get("heart_sent_ledger", {}))
	var ledger_key := _social_daily_ledger_key(str(state.get("daily_reset_stamp", "")), clean_code)
	if _safe_bool(friend.get("didUseLike", false)) or ledger.has(ledger_key):
		return _social_result(false, "Friend %s already received today's heart." % clean_code, state, [], true, "duplicate_heart")
	friend["didUseLike"] = true
	friends[index] = friend
	state["friends"] = friends
	ledger[ledger_key] = true
	state["heart_sent_ledger"] = ledger
	var granted_rewards := _apply_reward_rows([_social_friend_point_reward_row(1, "Friend Point", "social_friend_heart")])
	_append_social_board_message(state, "heart_sent:%s:%s" % [str(state.get("daily_reset_stamp", "")), clean_code], {
		"type": "BOARD_MSG_TYPE_HEART_SENT",
		"title": "Heart sent",
		"msg": "You sent %s a heart." % _social_friend_display_name(friend),
		"read": false,
		"frCode": clean_code,
		"nick": _social_friend_display_name(friend),
		"leaderCard": _social_leader_card_from_row(friend),
		"date": "today",
		"gift_claimable": false,
	})
	state["last_action"] = "Friends::like simulated for %s; daily heart marked sent." % clean_code
	_commit_social_friends_state(state, true, _grants_include_party_change(granted_rewards), false)
	return _social_result(true, str(state["last_action"]), state, granted_rewards)


func send_all_social_friend_hearts() -> Dictionary:
	var state := _mutable_social_friends_state()
	var friends: Array = state.get("friends", []) if state.get("friends", []) is Array else []
	var ledger := _social_ledger_from_variant(state.get("heart_sent_ledger", {}))
	var reset_stamp := str(state.get("daily_reset_stamp", "")).strip_edges()
	var sent_count := 0
	for index in range(friends.size()):
		var friend := _as_dictionary(friends[index]).duplicate(true)
		if str(friend.get("status", "active")).strip_edges().to_lower() == "removed":
			continue
		var clean_code := str(friend.get("frCode", "")).strip_edges()
		var ledger_key := _social_daily_ledger_key(reset_stamp, clean_code)
		if clean_code == "" or _safe_bool(friend.get("didUseLike", false)) or ledger.has(ledger_key):
			continue
		friend["didUseLike"] = true
		friends[index] = friend
		ledger[ledger_key] = true
		sent_count += 1
	if sent_count <= 0:
		return _social_result(false, "No friends have hearts available today.", state, [], true, "no_hearts_available")
	state["friends"] = friends
	state["heart_sent_ledger"] = ledger
	var player := _as_dictionary(state.get("player", {})).duplicate(true)
	player["like_all_available_at"] = "Next daily reset"
	state["player"] = player
	var granted_rewards := _apply_reward_rows([_social_friend_point_reward_row(sent_count, "Friend Point", "social_friend_like_all")])
	_append_social_board_message(state, "heart_sent_all:%s" % reset_stamp, {
		"type": "BOARD_MSG_TYPE_HEART_SENT_ALL",
		"title": "Hearts sent",
		"msg": "You sent hearts to %d friends." % sent_count,
		"read": false,
		"frCode": "",
		"nick": "System",
		"date": "today",
		"gift_claimable": false,
	})
	state["last_action"] = "Friends::likeAll simulated: sent %d hearts." % sent_count
	_commit_social_friends_state(state, true, _grants_include_party_change(granted_rewards), false)
	return _social_result(true, str(state["last_action"]), state, granted_rewards)


func accept_social_friend_request(friend_code: String) -> Dictionary:
	var clean_code := friend_code.strip_edges()
	if clean_code == "":
		return _social_result(false, "Friend code is required.", {}, [], false, "missing_friend_code")
	var state := _mutable_social_friends_state()
	var requests: Array = state.get("incoming_requests", []) if state.get("incoming_requests", []) is Array else []
	var request_index := _find_social_row_index(requests, "frCode", clean_code)
	if request_index < 0:
		return _social_result(false, "Incoming request %s was not found." % clean_code, state, [], false, "request_not_found")
	var friends: Array = state.get("friends", []) if state.get("friends", []) is Array else []
	var existing_index := _find_social_row_index(friends, "frCode", clean_code)
	if existing_index >= 0 and str(_as_dictionary(friends[existing_index]).get("status", "active")).strip_edges().to_lower() != "removed":
		return _social_result(false, "Friend %s is already active." % clean_code, state, [], true, "duplicate_friend")
	var request := _as_dictionary(requests[request_index]).duplicate(true)
	requests.remove_at(request_index)
	state["incoming_requests"] = requests
	var friend := {
		"frCode": clean_code,
		"key": clean_code,
		"nick": str(request.get("nick", "Friend")).strip_edges(),
		"level": maxi(_safe_int(request.get("level", 1), 1), 1),
		"didUseLike": false,
		"battleWin": 0,
		"battleLose": 0,
		"battleForce": 1000 + maxi(_safe_int(request.get("level", 1), 1), 1) * 120,
		"didHelpQuest": false,
		"loginTime": "just now",
		"guildKey": "",
		"guildName": "",
		"slot": [_safe_int(request.get("leaderCard", 0), 0)] if _safe_int(request.get("leaderCard", 0), 0) > 0 else [],
		"status": "active",
		"codeFriend": _safe_bool(request.get("codeFriend", false)),
	}
	if str(friend["nick"]) == "":
		friend["nick"] = "Friend"
	if existing_index >= 0:
		friends[existing_index] = friend
	else:
		friends.append(friend)
	state["friends"] = friends
	var accepted_ledger := _social_ledger_from_variant(state.get("accepted_request_ledger", {}))
	accepted_ledger[clean_code] = true
	state["accepted_request_ledger"] = accepted_ledger
	if _safe_bool(request.get("codeFriend", false)):
		var player := _as_dictionary(state.get("player", {})).duplicate(true)
		player["code_friend_count"] = maxi(_safe_int(player.get("code_friend_count", 0), 0), 0) + 1
		state["player"] = player
	_append_social_board_message(state, "invite_accept:%s" % clean_code, {
		"type": "BOARD_MSG_TYPE_ADDFRIEND",
		"title": "Friend joined",
		"msg": "%s joined your local friend list." % _social_friend_display_name(friend),
		"read": false,
		"frCode": clean_code,
		"nick": _social_friend_display_name(friend),
		"leaderCard": _social_leader_card_from_row(friend),
		"date": "today",
		"gift_claimable": false,
	})
	state["last_action"] = "Accept::friend_ simulated: %s joined the local friend list." % clean_code
	_commit_social_friends_state(state, true, false, false)
	return _social_result(true, str(state["last_action"]), state)


func deny_social_friend_request(friend_code: String) -> Dictionary:
	var clean_code := friend_code.strip_edges()
	if clean_code == "":
		return _social_result(false, "Friend code is required.", {}, [], false, "missing_friend_code")
	var state := _mutable_social_friends_state()
	var requests: Array = state.get("incoming_requests", []) if state.get("incoming_requests", []) is Array else []
	var request_index := _find_social_row_index(requests, "frCode", clean_code)
	if request_index < 0:
		return _social_result(false, "Incoming request %s was not found." % clean_code, state, [], false, "request_not_found")
	requests.remove_at(request_index)
	state["incoming_requests"] = requests
	var denied_ledger := _social_ledger_from_variant(state.get("denied_request_ledger", {}))
	denied_ledger[clean_code] = true
	state["denied_request_ledger"] = denied_ledger
	state["last_action"] = "Accept::deny simulated for %s." % clean_code
	_commit_social_friends_state(state, false, false, false)
	return _social_result(true, str(state["last_action"]), state)


func invite_social_friend(friend_code: String, code_friend: bool = false) -> Dictionary:
	var clean_code := friend_code.strip_edges()
	if clean_code == "":
		return _social_result(false, "Friend code is required.", {}, [], false, "missing_friend_code")
	var state := _mutable_social_friends_state()
	var player := _as_dictionary(state.get("player", {}))
	if clean_code == str(player.get("friend_code", "")).strip_edges() or clean_code == str(player_profile.get("friend_code", "")).strip_edges():
		return _social_result(false, "Self invite is blocked.", state, [], false, "self_invite")
	var candidates: Array = state.get("invite_candidates", []) if state.get("invite_candidates", []) is Array else []
	var candidate_index := _find_social_row_index(candidates, "frCode", clean_code)
	if candidate_index < 0:
		return _social_result(false, "Invite candidate %s was not found." % clean_code, state, [], false, "candidate_not_found")
	var candidate := _as_dictionary(candidates[candidate_index]).duplicate(true)
	var sent_ledger := _social_ledger_from_variant(state.get("invite_sent_ledger", {}))
	if str(candidate.get("status", "")).strip_edges().to_lower() == "sent" or sent_ledger.has(clean_code):
		return _social_result(false, "Invite %s is already pending." % clean_code, state, [], true, "duplicate_invite")
	candidate["status"] = "sent"
	candidate["codeFriend"] = code_friend
	candidates[candidate_index] = candidate
	state["invite_candidates"] = candidates
	sent_ledger[clean_code] = true
	state["invite_sent_ledger"] = sent_ledger
	_append_social_board_message(state, "invite_sent:%s" % clean_code, {
		"type": "BOARD_MSG_TYPE_INVITE_SENT",
		"title": "Invite sent",
		"msg": "Friend invite sent to %s." % _social_friend_display_name(candidate),
		"read": false,
		"frCode": clean_code,
		"nick": _social_friend_display_name(candidate),
		"leaderCard": _safe_int(candidate.get("leaderCard", 0), 0),
		"date": "today",
		"gift_claimable": false,
	})
	state["last_action"] = "Invite::friend_ simulated for %s." % clean_code
	_commit_social_friends_state(state, false, false, false)
	return _social_result(true, str(state["last_action"]), state)


func remove_social_friend(friend_code: String) -> Dictionary:
	var clean_code := friend_code.strip_edges()
	if clean_code == "":
		return _social_result(false, "Friend code is required.", {}, [], false, "missing_friend_code")
	var state := _mutable_social_friends_state()
	var friends: Array = state.get("friends", []) if state.get("friends", []) is Array else []
	var index := _find_social_row_index(friends, "frCode", clean_code)
	if index < 0:
		return _social_result(false, "Friend %s was not found." % clean_code, state, [], false, "friend_not_found")
	var friend := _as_dictionary(friends[index]).duplicate(true)
	if str(friend.get("status", "active")).strip_edges().to_lower() == "removed":
		return _social_result(false, "Friend %s was already removed." % clean_code, state, [], true, "duplicate_remove")
	friend["status"] = "removed"
	friends[index] = friend
	state["friends"] = friends
	var removed_ledger := _social_ledger_from_variant(state.get("removed_friend_ledger", {}))
	removed_ledger[clean_code] = true
	state["removed_friend_ledger"] = removed_ledger
	state["last_action"] = "Friends::farewell simulated for %s." % clean_code
	_commit_social_friends_state(state, true, false, false)
	return _social_result(true, str(state["last_action"]), state)


func mark_social_board_read(msg_id: Variant) -> Dictionary:
	var state := _mutable_social_friends_state()
	var messages: Array = state.get("board_messages", []) if state.get("board_messages", []) is Array else []
	var msg_key := _social_key(msg_id)
	var index := _find_social_row_index(messages, "msgId", msg_key)
	if index < 0:
		return _social_result(false, "Board message %s was not found." % msg_key, state, [], false, "message_not_found")
	var message := _as_dictionary(messages[index]).duplicate(true)
	if _safe_bool(message.get("read", false)):
		return _social_result(false, "Board message %s is already read." % msg_key, state, [], true, "duplicate_read")
	message["read"] = true
	messages[index] = message
	state["board_messages"] = messages
	var read_ledger := _social_ledger_from_variant(state.get("board_read_ledger", {}))
	read_ledger[msg_key] = true
	state["board_read_ledger"] = read_ledger
	state["last_action"] = "Board::setRead simulated for message %s." % msg_key
	_commit_social_friends_state(state, false, false, false)
	return _social_result(true, str(state["last_action"]), state)


func claim_social_gift(msg_id: Variant) -> Dictionary:
	var state := _mutable_social_friends_state()
	var messages: Array = state.get("board_messages", []) if state.get("board_messages", []) is Array else []
	var msg_key := _social_key(msg_id)
	var index := _find_social_row_index(messages, "msgId", msg_key)
	if index < 0:
		return _social_result(false, "Gift message %s was not found." % msg_key, state, [], false, "message_not_found")
	var message := _as_dictionary(messages[index]).duplicate(true)
	var gift_ledger := _social_ledger_from_variant(state.get("gift_claim_ledger", {}))
	if gift_ledger.has(msg_key):
		return _social_result(false, "Gift message %s was already claimed." % msg_key, state, [], true, "duplicate_gift")
	if not _safe_bool(message.get("gift_claimable", false)):
		return _social_result(false, "Board message %s has no claimable gift." % msg_key, state, [], false, "gift_not_claimable")
	message["read"] = true
	messages[index] = message
	state["board_messages"] = messages
	gift_ledger[msg_key] = true
	state["gift_claim_ledger"] = gift_ledger
	var read_ledger := _social_ledger_from_variant(state.get("board_read_ledger", {}))
	read_ledger[msg_key] = true
	state["board_read_ledger"] = read_ledger
	var reward_rows := _social_reward_rows_for_item_list(message.get("itemList", []), "social_gift")
	var granted_rewards := _apply_reward_rows(reward_rows)
	_append_social_board_message(state, "gift_claim:%s" % msg_key, {
		"type": "BOARD_MSG_TYPE_GIFT_CLAIMED",
		"title": "Gift claimed",
		"msg": "You claimed %s's board gift." % str(message.get("nick", "a friend")),
		"read": false,
		"frCode": str(message.get("frCode", "")),
		"nick": str(message.get("nick", "System")),
		"leaderCard": _safe_int(message.get("leaderCard", 0), 0),
		"date": "today",
		"gift_claimable": false,
	})
	state["last_action"] = "Board::setRead + Gift move simulated for message %s." % msg_key
	_commit_social_friends_state(state, not granted_rewards.is_empty(), _grants_include_party_change(granted_rewards), false)
	return _social_result(true, str(state["last_action"]), state, granted_rewards)


func claim_social_code_reward(reward_id: Variant) -> Dictionary:
	var state := _mutable_social_friends_state()
	var rewards: Array = state.get("code_rewards", []) if state.get("code_rewards", []) is Array else []
	var reward_key := _social_key(reward_id)
	var index := _find_social_row_index(rewards, "rewardId", reward_key)
	if index < 0:
		return _social_result(false, "Code reward %s was not found." % reward_key, state, [], false, "reward_not_found")
	var reward := _as_dictionary(rewards[index]).duplicate(true)
	var claim_ledger := _social_ledger_from_variant(state.get("code_reward_claim_ledger", {}))
	if _safe_bool(reward.get("received", false)) or claim_ledger.has(reward_key):
		return _social_result(false, "Code reward %s was already claimed." % reward_key, state, [], true, "duplicate_code_reward")
	if not _safe_bool(reward.get("clear", false)):
		return _social_result(false, "Code reward %s is locked." % reward_key, state, [], false, "reward_locked")
	var reward_rows := _social_code_reward_rows(reward)
	if reward_rows.is_empty():
		return _social_result(false, "Code reward %s has no supported local grant." % reward_key, state, [], false, "unsupported_reward")
	var granted_rewards := _apply_reward_rows(reward_rows)
	if granted_rewards.is_empty():
		return _social_result(false, "Code reward %s could not be granted." % reward_key, state, [], false, "grant_failed")
	reward["received"] = true
	rewards[index] = reward
	state["code_rewards"] = rewards
	claim_ledger[reward_key] = true
	state["code_reward_claim_ledger"] = claim_ledger
	_append_social_board_message(state, "code_reward:%s" % reward_key, {
		"type": "BOARD_MSG_TYPE_CODE_REWARD",
		"title": "Code reward claimed",
		"msg": "Code reward %s was claimed: %s." % [reward_key, str(reward.get("reward", "Reward"))],
		"read": false,
		"frCode": "",
		"nick": "System",
		"date": "today",
		"gift_claimable": false,
	})
	state["last_action"] = "Friends::getCodeFriendReward simulated for rewardId %s." % reward_key
	_commit_social_friends_state(state, _grants_include_profile_change(granted_rewards), _grants_include_party_change(granted_rewards), _grants_include_equipment_change(granted_rewards))
	return _social_result(true, str(state["last_action"]), state, granted_rewards)


func debug_advance_social_day() -> Dictionary:
	var raw_state := _as_dictionary(player_profile.get("social_friends_state", {})).duplicate(true)
	raw_state["debug_day_offset"] = maxi(_safe_int(raw_state.get("debug_day_offset", 0), 0), 0) + 1
	player_profile["social_friends_state"] = raw_state
	var reset_stamp := _social_current_reset_stamp()
	var state := _sanitize_social_friends_state(raw_state, reset_stamp)
	state["last_action"] = "Social debug day advanced to %s." % reset_stamp
	_commit_social_friends_state(state, true, false, false)
	return _social_result(true, str(state["last_action"]), state)


func reset_social_debug_day() -> Dictionary:
	var raw_state := _as_dictionary(player_profile.get("social_friends_state", {})).duplicate(true)
	raw_state["debug_day_offset"] = 0
	player_profile["social_friends_state"] = raw_state
	var reset_stamp := _social_current_reset_stamp()
	var state := _sanitize_social_friends_state(raw_state, reset_stamp)
	state["last_action"] = "Social debug day returned to live reset stamp."
	_commit_social_friends_state(state, true, false, false)
	return _social_result(true, str(state["last_action"]), state)


func get_social_friend_helper_rows(context: String = "bossraid") -> Array:
	var snapshot := get_social_friends_snapshot()
	var normalized_context := context.strip_edges().to_lower()
	if normalized_context == "":
		normalized_context = "bossraid"
	var rows: Array = []
	var friends: Array = snapshot.get("friends", []) if snapshot.get("friends", []) is Array else []
	for friend_value: Variant in friends:
		var friend := _as_dictionary(friend_value)
		if str(friend.get("status", "active")).strip_edges().to_lower() == "removed":
			continue
		var slots: Array = friend.get("slot", []) if friend.get("slot", []) is Array else []
		var lead_card_id := _safe_int(slots[0], 0) if not slots.is_empty() else 0
		var helper_card := card_catalog.find_card_by_id(lead_card_id) if lead_card_id > 0 else {}
		var helper_name := str(helper_card.get("name", "")).strip_edges()
		if helper_name == "":
			helper_name = "%s Helper" % str(friend.get("nick", "Friend"))
		var portrait := ""
		if not helper_card.is_empty():
			portrait = card_catalog.get_best_unit_sprite_path(helper_card)
		if portrait == "":
			portrait = "res://ref/sprites/unit_%03d.png" % maxi(lead_card_id, 91)
		var friend_code := str(friend.get("frCode", "")).strip_edges()
		var helper_token := str(lead_card_id) if lead_card_id > 0 else _worldboss_raid_slug(friend.get("nick", "helper"), "helper")
		var helper_id := "social:%s:%s" % [friend_code, helper_token]
		rows.append({
			"context": normalized_context,
			"friend_code": friend_code,
			"goanftlfgdj_frCode": friend_code,
			"name": str(friend.get("nick", "Friend")),
			"level": maxi(_safe_int(friend.get("level", 1), 1), 1),
			"helper_id": helper_id,
			"helper_name": helper_name,
			"helper_card_id": lead_card_id,
			"leaderCard": lead_card_id,
			"image": "leaderCard:%d" % lead_card_id if lead_card_id > 0 else "",
			"force": maxi(_safe_int(friend.get("battleForce", 0), 0), 0),
			"portrait": portrait,
			"slot": slots.duplicate(true),
			"guild_name": str(friend.get("guildName", "")),
			"did_help_quest": _safe_bool(friend.get("didHelpQuest", false)),
			"helper_stale": normalized_context == "bossraid" and lead_card_id <= 0,
			"missing_helper_key": lead_card_id <= 0,
			"stale_reason": "Missing friend helper slot." if lead_card_id <= 0 else "",
			"source": "local_social_sim",
		})
	return rows


func _mutable_social_friends_state() -> Dictionary:
	var reset_stamp := _social_current_reset_stamp()
	var state := _sanitize_social_friends_state(player_profile.get("social_friends_state", {}), reset_stamp)
	var player := _as_dictionary(state.get("player", {})).duplicate(true)
	player["friend_code"] = str(player_profile.get("friend_code", player.get("friend_code", DEFAULT_PLAYER_PROFILE.get("friend_code", "SP-100001")))).strip_edges()
	player["friend_point"] = maxi(_safe_int(player_profile.get("friend_point", player.get("friend_point", 0)), 0), 0)
	player["friend_count"] = _social_active_friend_count(state)
	state["player"] = player
	return state


func _commit_social_friends_state(state: Dictionary, emit_profile_signal: bool, emit_party_signal: bool, emit_equipment_signal: bool) -> void:
	_sync_social_state_player_counts(state)
	var player := _as_dictionary(state.get("player", {})).duplicate(true)
	player["friend_code"] = str(player_profile.get("friend_code", player.get("friend_code", DEFAULT_PLAYER_PROFILE.get("friend_code", "SP-100001")))).strip_edges()
	player["friend_point"] = maxi(_safe_int(player_profile.get("friend_point", player.get("friend_point", 0)), 0), 0)
	player["friend_count"] = _social_active_friend_count(state)
	state["player"] = player
	player_profile["friend_count"] = _social_active_friend_count(state)
	player_profile["social_friends_state"] = _sanitize_social_friends_state(state, _social_current_reset_stamp())
	save_game()
	social_state_changed.emit()
	if emit_profile_signal:
		player_profile_changed.emit()
	if emit_party_signal:
		party_changed.emit()
	if emit_equipment_signal:
		equipment_inventory_changed.emit()


func _social_result(
	ok: bool,
	message: String,
	state: Dictionary = {},
	granted_rewards: Array = [],
	already_done: bool = false,
	error: String = ""
) -> Dictionary:
	var snapshot := get_social_friends_snapshot() if state.is_empty() else state.duplicate(true)
	return {
		"ok": ok,
		"duplicate": already_done,
		"already_claimed": already_done,
		"error": error,
		"status": message,
		"message": message,
		"body": message,
		"title": "SOCIAL",
		"grants": granted_rewards.duplicate(true),
		"granted_rewards": granted_rewards.duplicate(true),
		"snapshot": snapshot,
	}


func _social_friend_point_reward_row(amount: int, label: String, source: String) -> Dictionary:
	return {
		"grant_kind": "profile_counter",
		"profile_key": "friend_point",
		"amount": maxi(amount, 0),
		"label": label,
		"source": source,
	}


func get_social_online_snapshot() -> Dictionary:
	_ensure_online_social_cache_loaded()
	return _online_social_snapshot()


func get_online_mailbox_snapshot() -> Dictionary:
	_ensure_online_social_cache_loaded()
	var online_snapshot := _online_social_snapshot()
	var rows := _online_mailbox_rows_from_cache(_online_social_cache)
	var actionable_count := 0
	var unread_count := 0
	for row_value: Variant in rows:
		var row := _as_dictionary(row_value)
		if _safe_bool(row.get("actionable", false)):
			actionable_count += 1
		elif not _safe_bool(row.get("read", false)):
			unread_count += 1
	return {
		"enabled": _safe_bool(online_snapshot.get("enabled", false)),
		"configured": _safe_bool(online_snapshot.get("configured", false)),
		"needs_link": _safe_bool(online_snapshot.get("needs_link", false)),
		"loading": _safe_bool(online_snapshot.get("loading", false)),
		"auto_refresh_enabled": _safe_bool(online_snapshot.get("auto_refresh_enabled", false)),
		"last_status": str(online_snapshot.get("last_status", "offline")),
		"status_message": str(online_snapshot.get("status_message", "")),
		"last_sync_unix": maxi(_safe_int(online_snapshot.get("last_sync_unix", 0), 0), 0),
		"rows": rows,
		"actionable_count": actionable_count,
		"unread_count": unread_count,
		"total_count": rows.size(),
		"online_state": online_snapshot,
	}


func maybe_refresh_social_online_on_mailbox_open() -> Dictionary:
	return _maybe_refresh_social_online_read(ONLINE_SOCIAL_VISIBLE_REFRESH_SECONDS, "mailbox", "Refreshing mailbox...")


func mark_social_online_mailbox_read(item_id := "", read_all := false) -> Dictionary:
	_ensure_online_social_cache_loaded()
	var cache := _sanitize_online_social_cache(_online_social_cache)
	var read_ids := _sanitize_online_mailbox_read_ids(cache.get("mailbox_read_ids", {}))
	if read_all:
		for activity_value: Variant in _safe_array(cache.get("activity_feed", [])):
			var activity := _as_dictionary(activity_value)
			var key := _sanitize_online_text(activity.get("id", activity.get("key", "")), 64)
			if key != "":
				read_ids[key] = true
	else:
		var key := _sanitize_online_text(item_id, 64)
		if key != "":
			read_ids[key] = true
	cache["mailbox_read_ids"] = read_ids
	_online_social_cache = _sanitize_online_social_cache(cache)
	_persist_online_social_cache()
	social_online_state_changed.emit()
	return {
		"ok": true,
		"message": "Mailbox updated.",
		"snapshot": get_online_mailbox_snapshot(),
	}


func enable_social_online(add_starter_friend := true, auto_refresh_enabled := true) -> Dictionary:
	_ensure_online_social_cache_loaded()
	player_profile["online_social_enabled"] = true
	player_profile["online_social_auto_refresh_enabled"] = bool(auto_refresh_enabled)
	player_profile["online_social_consent_version"] = ONLINE_SOCIAL_CONSENT_VERSION
	player_profile["online_social_consent_at_unix"] = int(Time.get_unix_time_from_system())
	player_profile["online_social_cache_schema_version"] = ONLINE_SOCIAL_CACHE_SCHEMA_VERSION
	_set_online_social_profile_status("syncing")
	save_game()
	player_profile_changed.emit()
	var action := "refresh" if _online_social_has_auth() else "register"
	return _queue_online_social_request(action, {"add_starter_friend": bool(add_starter_friend)}, "Creating online friend code..." if action == "register" else "Refreshing online friends...")


func create_new_social_online_profile(add_starter_friend := true, auto_refresh_enabled := true) -> Dictionary:
	_ensure_online_social_cache_loaded()
	_online_social_auth = {}
	_online_social_cache = _default_online_social_cache()
	player_profile["online_social_friend_code"] = ""
	_remove_online_social_auth_files()
	_remove_persist_file_if_exists(ONLINE_SOCIAL_CACHE_PATH)
	return enable_social_online(add_starter_friend, auto_refresh_enabled)


func refresh_social_online_friends(force := false) -> Dictionary:
	_ensure_online_social_cache_loaded()
	if not _safe_bool(player_profile.get("online_social_enabled", false)):
		return _online_social_result(false, "Online Friends is not enabled.", "online_disabled")
	if not _online_social_has_auth():
		return _online_social_result(false, "Online authorization is missing. Enable Online Friends again.", "missing_auth")
	return _queue_online_social_request("refresh", {"force": force}, "Refreshing online friends...")


func set_social_online_auto_refresh_enabled(enabled: bool) -> Dictionary:
	_ensure_online_social_cache_loaded()
	player_profile["online_social_auto_refresh_enabled"] = bool(enabled)
	_online_social_cache["auto_refresh_enabled"] = bool(enabled)
	_persist_online_social_cache()
	save_game()
	player_profile_changed.emit()
	social_online_state_changed.emit()
	return _online_social_result(true, "Auto refresh %s." % ("enabled" if enabled else "disabled"))


func maybe_refresh_social_online_on_tab_open() -> Dictionary:
	return _maybe_refresh_social_online_read(ONLINE_SOCIAL_VISIBLE_REFRESH_SECONDS, "online_tab", "Refreshing online friends...")


func _maybe_refresh_social_online_read(stale_seconds: int, source: String, status_message: String) -> Dictionary:
	_ensure_online_social_cache_loaded()
	if not _safe_bool(player_profile.get("online_social_enabled", false)):
		return _online_social_result(true, "Online Friends is not enabled.")
	if not _safe_bool(player_profile.get("online_social_auto_refresh_enabled", false)):
		return _online_social_result(true, "Auto refresh is off.")
	if not _online_social_has_auth():
		if _online_social_known_friend_code_for_link(_online_social_cache) == "":
			return _online_social_result(true, "Online profile is not created yet.")
		return _online_social_result(false, "Online authorization is missing. Enable Online Friends again.", "missing_auth")
	if _online_social_busy or _safe_bool(_online_social_cache.get("loading", false)):
		return _online_social_result(true, "Online refresh already running.")
	var last_sync := maxi(_safe_int(player_profile.get("online_social_last_sync_unix", _online_social_cache.get("last_sync_unix", 0)), 0), 0)
	var age := int(Time.get_unix_time_from_system()) - last_sync
	if last_sync > 0 and age < maxi(stale_seconds, 1):
		return _online_social_result(true, "Online Friends is up to date.")
	return _queue_online_social_request("refresh", {"force": false, "auto": true, "source": source}, status_message)


func invite_social_online_friend(friend_code: String) -> Dictionary:
	var clean_code := _normalize_online_friend_code(friend_code)
	if clean_code == "":
		return _online_social_result(false, "Enter an online friend code.", "missing_friend_code")
	return _queue_online_social_request("invite", {"friend_code": clean_code}, "Sending online invite...")


func add_social_online_starter_friend() -> Dictionary:
	return _queue_online_social_request("add_starter_friend", {}, "Adding Sogy to online friends...")


func accept_social_online_invite(friend_code: String) -> Dictionary:
	var clean_code := _normalize_online_friend_code(friend_code)
	if clean_code == "":
		return _online_social_result(false, "Friend code is required.", "missing_friend_code")
	return _queue_online_social_request("accept", {"friend_code": clean_code}, "Accepting online invite...")


func deny_social_online_invite(friend_code: String) -> Dictionary:
	var clean_code := _normalize_online_friend_code(friend_code)
	if clean_code == "":
		return _online_social_result(false, "Friend code is required.", "missing_friend_code")
	return _queue_online_social_request("deny", {"friend_code": clean_code}, "Denying online invite...")


func remove_social_online_friend(friend_code: String) -> Dictionary:
	var clean_code := _normalize_online_friend_code(friend_code)
	if clean_code == "":
		return _online_social_result(false, "Friend code is required.", "missing_friend_code")
	return _queue_online_social_request("remove", {"friend_code": clean_code}, "Removing online friend...")


func send_social_online_heart(friend_code: String) -> Dictionary:
	var clean_code := _normalize_online_friend_code(friend_code)
	if clean_code == "":
		return _online_social_result(false, "Friend code is required.", "missing_friend_code")
	return _queue_online_social_request("heart", {"friend_code": clean_code}, "Sending online heart...")


func send_all_social_online_hearts() -> Dictionary:
	return _queue_online_social_request("heart_all", {}, "Sending all online hearts...")


func claim_social_online_heart_gifts() -> Dictionary:
	return _queue_online_social_request("claim_hearts", {}, "Claiming online heart gifts...")


func create_social_online_transfer_code() -> Dictionary:
	return _queue_online_social_request("transfer_create", {}, "Creating online transfer code...")


func link_social_online_transfer_code(code: String) -> Dictionary:
	var clean_code := _normalize_online_transfer_code(code)
	if clean_code == "":
		return _online_social_result(false, "Enter a transfer code.", "missing_transfer_code")
	player_profile["online_social_enabled"] = true
	player_profile["online_social_consent_version"] = ONLINE_SOCIAL_CONSENT_VERSION
	if _safe_int(player_profile.get("online_social_consent_at_unix", 0), 0) <= 0:
		player_profile["online_social_consent_at_unix"] = int(Time.get_unix_time_from_system())
	player_profile["online_social_cache_schema_version"] = ONLINE_SOCIAL_CACHE_SCHEMA_VERSION
	save_game()
	player_profile_changed.emit()
	return _queue_online_social_request("transfer_claim", {"transfer_code": clean_code}, "Linking online account...")


func delete_social_online_profile() -> Dictionary:
	return _queue_online_social_request("delete_profile", {}, "Deleting online profile...")


func sync_social_online_profile(force := false) -> Dictionary:
	return _queue_online_social_request("profile_sync", {"force": force}, "Syncing online profile...")


func disable_social_online(clear_cache := false) -> Dictionary:
	_ensure_online_social_cache_loaded()
	player_profile["online_social_enabled"] = false
	player_profile["online_social_auto_refresh_enabled"] = false
	if clear_cache or not _online_social_has_auth():
		player_profile["online_social_friend_code"] = ""
	_set_online_social_profile_status("disabled")
	if clear_cache:
		_online_social_auth = {}
		_online_social_cache = _default_online_social_cache()
		_remove_online_social_auth_files()
		_remove_persist_file_if_exists(ONLINE_SOCIAL_CACHE_PATH)
	else:
		_online_social_cache["enabled"] = false
		_online_social_cache["loading"] = false
		_online_social_cache["pending_action"] = ""
		_online_social_cache["last_status"] = "disabled"
		_online_social_cache["status_message"] = "Online Friends disabled on this device."
		_persist_online_social_cache()
	save_game()
	player_profile_changed.emit()
	social_online_state_changed.emit()
	return _online_social_result(true, "Online Friends disabled on this device.")


func _ensure_online_social_cache_loaded() -> void:
	if _online_social_cache.is_empty():
		_load_online_social_local_state()


func _load_online_social_local_state() -> void:
	_online_social_auth = _sanitize_online_social_auth(_read_json_dictionary_from_path(ONLINE_SOCIAL_AUTH_PATH))
	if _online_social_auth.is_empty():
		_online_social_auth = _sanitize_online_social_auth(_read_json_dictionary_from_path(ONLINE_SOCIAL_AUTH_BACKUP_PATH))
		if _online_social_has_auth() and not _online_sidecar_persistence_disabled():
			_write_json_dictionary_to_path(ONLINE_SOCIAL_AUTH_PATH, _online_social_auth)
	_online_social_cache = _sanitize_online_social_cache(_read_json_dictionary_from_path(ONLINE_SOCIAL_CACHE_PATH))


func _sanitize_online_social_auth(raw: Dictionary) -> Dictionary:
	var token := str(raw.get("auth_token", raw.get("authToken", ""))).strip_edges()
	if token == "":
		return {}
	return {"auth_token": token}


func _default_online_social_cache() -> Dictionary:
	return {
		"schema_version": ONLINE_SOCIAL_CACHE_SCHEMA_VERSION,
		"enabled": false,
		"configured": false,
		"loading": false,
		"pending_action": "",
		"last_status": "offline",
		"status_message": "Online Friends is optional and disabled.",
		"error_code": "",
		"last_sync_unix": 0,
		"auto_refresh_enabled": false,
		"player": {},
		"friends": [],
		"incoming_requests": [],
		"outgoing_invites": [],
		"board_messages": [],
		"activity_feed": [],
		"mailbox_read_ids": {},
		"hearts_v2": _default_online_hearts_v2(),
		"heart_claim_history": [],
		"profile_cards": {},
		"heart_available_count": 0,
		"claimable_gift_count": 0,
		"incoming_request_count": 0,
		"friend_count": 0,
		"max_friend": 50,
		"starter_friend": _online_social_starter_friend_row(),
		"starter_friend_available": false,
		"starter_friend_request_visible_at_unix": 0,
		"needs_link": false,
		"transfer_code": "",
		"transfer_expires_at_unix": 0,
	}


func _default_online_hearts_v2() -> Dictionary:
	return {
		"daily_cap_model": "per_friend_daily",
		"per_friend_daily_cap": 1,
		"ready_count": 0,
		"sent_today_count": 0,
		"remaining_send_count": 0,
		"send_all_ready": false,
		"send_all_cooldown_seconds": 0,
		"gift_count": 0,
		"claim_history": [],
		"current_claim_streak": 0,
		"best_claim_streak": 0,
		"event_config": {"active": false, "event_key": "", "label": "", "friend_point_multiplier": 1},
	}


func _sanitize_online_social_cache(raw: Dictionary) -> Dictionary:
	var cache := _default_online_social_cache()
	cache["enabled"] = _safe_bool(player_profile.get("online_social_enabled", raw.get("enabled", false)))
	cache["configured"] = _online_social_has_auth()
	cache["loading"] = _safe_bool(raw.get("loading", false))
	cache["pending_action"] = str(raw.get("pending_action", "")).strip_edges()
	cache["last_status"] = str(raw.get("last_status", player_profile.get("online_social_last_status", "offline"))).strip_edges()
	if str(cache["last_status"]) == "":
		cache["last_status"] = "offline"
	cache["status_message"] = str(raw.get("status_message", "Online Friends is optional and disabled.")).strip_edges()
	cache["error_code"] = _sanitize_online_error_code(raw.get("error_code", ""))
	cache["last_sync_unix"] = maxi(_safe_int(raw.get("last_sync_unix", player_profile.get("online_social_last_sync_unix", 0)), 0), 0)
	cache["auto_refresh_enabled"] = _safe_bool(player_profile.get("online_social_auto_refresh_enabled", raw.get("auto_refresh_enabled", false)))
	cache["player"] = _sanitize_online_social_player(_as_dictionary(raw.get("player", {})))
	cache["friends"] = _sanitize_online_social_friend_rows(raw.get("friends", []))
	cache["incoming_requests"] = _sanitize_online_social_request_rows(raw.get("incoming_requests", []), "incoming")
	cache["outgoing_invites"] = _sanitize_online_social_request_rows(raw.get("outgoing_invites", raw.get("invite_candidates", [])), "sent")
	cache["board_messages"] = _sanitize_online_social_board_messages(raw.get("board_messages", []))
	cache["activity_feed"] = _sanitize_online_activity_feed(raw.get("activity_feed", raw.get("activity_items", [])))
	cache["mailbox_read_ids"] = _sanitize_online_mailbox_read_ids(raw.get("mailbox_read_ids", {}))
	cache["hearts_v2"] = _sanitize_online_hearts_v2(raw.get("hearts_v2", raw.get("hearts", {})))
	cache["heart_claim_history"] = _safe_array(_as_dictionary(cache.get("hearts_v2", {})).get("claim_history", []))
	cache["profile_cards"] = _sanitize_online_profile_cards(raw.get("profile_cards", {}), cache)
	cache["heart_available_count"] = maxi(_safe_int(raw.get("heart_available_count", raw.get("like_available_count", -1)), -1), -1)
	if _safe_int(cache["heart_available_count"], -1) < 0:
		cache["heart_available_count"] = _online_available_heart_count(cache)
	cache["claimable_gift_count"] = maxi(_safe_int(raw.get("claimable_gift_count", -1), -1), -1)
	if _safe_int(cache["claimable_gift_count"], -1) < 0:
		cache["claimable_gift_count"] = _safe_array(cache.get("board_messages", [])).size()
	cache["incoming_request_count"] = maxi(_safe_int(raw.get("incoming_request_count", -1), -1), -1)
	if _safe_int(cache["incoming_request_count"], -1) < 0:
		cache["incoming_request_count"] = _safe_array(cache.get("incoming_requests", [])).size()
	cache["friend_count"] = _safe_array(cache.get("friends", [])).size()
	cache["max_friend"] = maxi(_safe_int(raw.get("max_friend", _as_dictionary(cache.get("player", {})).get("max_friend", 50)), 50), 1)
	cache["starter_friend"] = _sanitize_online_social_starter_friend(raw.get("starter_friend", _online_social_starter_friend_row()))
	cache["starter_friend_request_visible_at_unix"] = maxi(_safe_int(raw.get("starter_friend_request_visible_at_unix", 0), 0), 0)
	cache["starter_friend_available"] = _safe_bool(raw.get("starter_friend_available", _online_starter_friend_available(cache)))
	cache["transfer_code"] = _sanitize_online_transfer_code(raw.get("transfer_code", raw.get("transferCode", "")))
	cache["transfer_expires_at_unix"] = maxi(_safe_int(raw.get("transfer_expires_at_unix", raw.get("expiresAtUnix", 0)), 0), 0)
	cache["needs_link"] = _online_social_needs_link(cache)
	return cache


func _online_social_starter_friend_row() -> Dictionary:
	return {
		"frCode": ONLINE_SOCIAL_STARTER_FRIEND_CODE,
		"friend_code": ONLINE_SOCIAL_STARTER_FRIEND_CODE,
		"key": ONLINE_SOCIAL_STARTER_FRIEND_CODE,
		"nick": ONLINE_SOCIAL_STARTER_FRIEND_NAME,
		"name": ONLINE_SOCIAL_STARTER_FRIEND_NAME,
		"level": 1,
		"avatar_key": ONLINE_SOCIAL_STARTER_AVATAR_KEY,
		"profileAvatarKey": ONLINE_SOCIAL_STARTER_AVATAR_KEY,
		"battleForce": 900,
		"force": 900,
		"leaderCard": 0,
		"helper_card_id": 0,
		"slot": [],
		"helper_name": ONLINE_SOCIAL_STARTER_FRIEND_NAME,
		"loginTime": "recently",
		"source": "cloudflare_d1",
	}


func _sanitize_online_social_starter_friend(value: Variant) -> Dictionary:
	var row := _as_dictionary(value).duplicate(true)
	if row.is_empty():
		row = _online_social_starter_friend_row()
	row["frCode"] = _normalize_online_friend_code(row.get("frCode", row.get("friend_code", ONLINE_SOCIAL_STARTER_FRIEND_CODE)))
	if str(row.get("frCode", "")).strip_edges() == "":
		row["frCode"] = ONLINE_SOCIAL_STARTER_FRIEND_CODE
	row["friend_code"] = str(row.get("frCode", ONLINE_SOCIAL_STARTER_FRIEND_CODE))
	row["key"] = str(row.get("frCode", ONLINE_SOCIAL_STARTER_FRIEND_CODE))
	row["nick"] = _sanitize_online_text(row.get("nick", row.get("name", ONLINE_SOCIAL_STARTER_FRIEND_NAME)), 24)
	row["name"] = str(row.get("nick", ONLINE_SOCIAL_STARTER_FRIEND_NAME))
	row["avatar_key"] = _sanitize_online_avatar_key(row.get("avatar_key", row.get("profileAvatarKey", ONLINE_SOCIAL_STARTER_AVATAR_KEY)))
	row["profileAvatarKey"] = str(row.get("avatar_key", ONLINE_SOCIAL_STARTER_AVATAR_KEY))
	return row


func _online_starter_friend_available(cache: Dictionary) -> bool:
	var player_code := _normalize_online_friend_code(_as_dictionary(cache.get("player", {})).get("friend_code", player_profile.get("online_social_friend_code", "")))
	if player_code == ONLINE_SOCIAL_STARTER_FRIEND_CODE:
		return false
	for friend_value: Variant in _safe_array(cache.get("friends", [])):
		if _normalize_online_friend_code(_as_dictionary(friend_value).get("frCode", "")) == ONLINE_SOCIAL_STARTER_FRIEND_CODE:
			return false
	for request_value: Variant in _safe_array(cache.get("incoming_requests", [])):
		if _normalize_online_friend_code(_as_dictionary(request_value).get("frCode", "")) == ONLINE_SOCIAL_STARTER_FRIEND_CODE:
			return false
	for request_value: Variant in _safe_array(cache.get("outgoing_invites", [])):
		if _normalize_online_friend_code(_as_dictionary(request_value).get("frCode", "")) == ONLINE_SOCIAL_STARTER_FRIEND_CODE:
			return false
	if _safe_int(cache.get("starter_friend_request_visible_at_unix", 0), 0) > 0:
		return false
	return _safe_bool(cache.get("enabled", false)) and _online_social_has_auth()


func _sanitize_online_social_player(raw: Dictionary) -> Dictionary:
	var friend_code := _normalize_online_friend_code(raw.get("friend_code", raw.get("frCode", player_profile.get("online_social_friend_code", ""))))
	var profile_card := _sanitize_online_profile_card(raw.get("profile_card", raw), friend_code)
	return {
		"friend_code": friend_code,
		"frCode": friend_code,
		"nick": _sanitize_online_text(raw.get("nick", raw.get("display_name", player_profile.get("username", "Player"))), 24),
		"display_name": _sanitize_online_text(raw.get("display_name", raw.get("nick", player_profile.get("username", "Player"))), 24),
		"level": maxi(_safe_int(raw.get("level", player_profile.get("level", 1)), 1), 1),
		"friend_point": maxi(_safe_int(raw.get("friend_point", 0), 0), 0),
		"friend_count": maxi(_safe_int(raw.get("friend_count", 0), 0), 0),
		"max_friend": maxi(_safe_int(raw.get("max_friend", 50), 50), 1),
		"profile_avatar_catalog_id": _sanitize_online_catalog_card_id(raw.get("profile_avatar_catalog_id", raw.get("profileAvatarCatalogId", profile_card.get("profile_avatar_catalog_id", 0)))),
		"badges": profile_card.get("badges", []),
		"profile_card": profile_card,
	}


func _sanitize_online_social_friend_rows(rows_variant: Variant) -> Array:
	var rows: Array = []
	var seen := {}
	if rows_variant is not Array:
		return rows
	for row_value: Variant in rows_variant:
		if rows.size() >= ONLINE_SOCIAL_FRIEND_ROW_LIMIT:
			break
		var raw := _as_dictionary(row_value)
		var friend_code := _normalize_online_friend_code(raw.get("frCode", raw.get("friend_code", "")))
		if friend_code == "" or seen.has(friend_code):
			continue
		seen[friend_code] = true
		var row := raw.duplicate(true)
		row.erase("id")
		row["frCode"] = friend_code
		row["friend_code"] = friend_code
		row["key"] = friend_code
		row["nick"] = _sanitize_online_text(row.get("nick", row.get("name", "Online Friend")), 24)
		row["name"] = str(row["nick"])
		row["level"] = maxi(_safe_int(row.get("level", 1), 1), 1)
		row["didUseLike"] = _safe_bool(row.get("didUseLike", false))
		row["battleForce"] = maxi(_safe_int(row.get("battleForce", row.get("force", 0)), 0), 0)
		row["force"] = row["battleForce"]
		row["leaderCard"] = _sanitize_online_catalog_card_id(row.get("leaderCard", row.get("helper_card_id", 0)))
		row["helper_card_id"] = row["leaderCard"]
		row["profile_avatar_catalog_id"] = _sanitize_online_catalog_card_id(row.get("profile_avatar_catalog_id", row.get("profileAvatarCatalogId", 0)))
		row["profileAvatarCatalogId"] = row["profile_avatar_catalog_id"]
		var avatar_key := _sanitize_online_avatar_key(row.get("avatar_key", row.get("profileAvatarKey", "")))
		if avatar_key == "" and friend_code == ONLINE_SOCIAL_STARTER_FRIEND_CODE:
			avatar_key = ONLINE_SOCIAL_STARTER_AVATAR_KEY
		row["avatar_key"] = avatar_key
		row["profileAvatarKey"] = str(row.get("avatar_key", ""))
		row["slot"] = _sanitize_online_slot_ids(row.get("slot", []))
		row["loginTime"] = _sanitize_online_text(row.get("loginTime", "cached"), 16)
		row["guildName"] = _sanitize_online_text(row.get("guildName", row.get("guild_name", "")), 32)
		row["badges"] = _sanitize_online_badges(row.get("badges", []))
		row["profile_card"] = _sanitize_online_profile_card(row.get("profile_card", row), friend_code)
		row["status"] = "active"
		row["source"] = "cloudflare_d1"
		rows.append(row)
	return rows


func _sanitize_online_social_request_rows(rows_variant: Variant, default_status: String) -> Array:
	var rows: Array = []
	var seen := {}
	if rows_variant is not Array:
		return rows
	for row_value: Variant in rows_variant:
		var raw := _as_dictionary(row_value)
		var friend_code := _normalize_online_friend_code(raw.get("frCode", raw.get("friend_code", "")))
		if friend_code == "" or seen.has(friend_code):
			continue
		seen[friend_code] = true
		var row := raw.duplicate(true)
		row.erase("id")
		row["frCode"] = friend_code
		row["friend_code"] = friend_code
		row["key"] = friend_code
		row["nick"] = _sanitize_online_text(row.get("nick", row.get("name", "Online Friend")), 24)
		row["name"] = str(row["nick"])
		row["level"] = maxi(_safe_int(row.get("level", 1), 1), 1)
		row["leaderCard"] = maxi(_safe_int(row.get("leaderCard", 0), 0), 0)
		row["profile_avatar_catalog_id"] = maxi(_safe_int(row.get("profile_avatar_catalog_id", row.get("profileAvatarCatalogId", 0)), 0), 0)
		row["profileAvatarCatalogId"] = row["profile_avatar_catalog_id"]
		var avatar_key := _sanitize_online_avatar_key(row.get("avatar_key", row.get("profileAvatarKey", "")))
		if avatar_key == "" and friend_code == ONLINE_SOCIAL_STARTER_FRIEND_CODE:
			avatar_key = ONLINE_SOCIAL_STARTER_AVATAR_KEY
		row["avatar_key"] = avatar_key
		row["profileAvatarKey"] = str(row.get("avatar_key", ""))
		row["status"] = str(row.get("status", default_status)).strip_edges()
		if str(row["status"]) == "":
			row["status"] = default_status
		row["date"] = _sanitize_online_text(row.get("date", "recent"), 16)
		row["badges"] = _sanitize_online_badges(row.get("badges", []))
		row["source"] = "cloudflare_d1"
		rows.append(row)
	return rows


func _sanitize_online_social_board_messages(rows_variant: Variant) -> Array:
	var rows: Array = []
	if rows_variant is not Array:
		return rows
	for row_value: Variant in rows_variant:
		var raw := _as_dictionary(row_value)
		var key := str(raw.get("key", raw.get("msgId", ""))).strip_edges()
		if key == "":
			key = "online_gift:%d" % rows.size()
		var row := raw.duplicate(true)
		row.erase("id")
		row["key"] = key
		row["msgId"] = key
		row["title"] = _sanitize_online_text(row.get("title", "Heart received"), 32)
		row["msg"] = _sanitize_online_text(row.get("msg", "An online friend sent a heart."), 96)
		row["frCode"] = _normalize_online_friend_code(row.get("frCode", row.get("friend_code", "")))
		row["nick"] = _sanitize_online_text(row.get("nick", "Online Friend"), 24)
		row["leaderCard"] = _sanitize_online_catalog_card_id(row.get("leaderCard", 0))
		row["profile_avatar_catalog_id"] = _sanitize_online_catalog_card_id(row.get("profile_avatar_catalog_id", row.get("profileAvatarCatalogId", 0)))
		row["profileAvatarCatalogId"] = row["profile_avatar_catalog_id"]
		var avatar_key := _sanitize_online_avatar_key(row.get("avatar_key", row.get("profileAvatarKey", "")))
		if avatar_key == "" and _normalize_online_friend_code(row.get("frCode", row.get("friend_code", ""))) == ONLINE_SOCIAL_STARTER_FRIEND_CODE:
			avatar_key = ONLINE_SOCIAL_STARTER_AVATAR_KEY
		row["avatar_key"] = avatar_key
		row["profileAvatarKey"] = str(row.get("avatar_key", ""))
		row["date"] = _sanitize_online_text(row.get("date", "recent"), 16)
		row["gift_claimable"] = _safe_bool(row.get("gift_claimable", true))
		row["source"] = "cloudflare_d1"
		rows.append(row)
	return rows


func _sanitize_online_badges(rows_variant: Variant) -> Array:
	var rows: Array = []
	if rows_variant is not Array:
		return rows
	var seen := {}
	for row_value: Variant in rows_variant:
		var raw := _as_dictionary(row_value)
		var key := _sanitize_online_avatar_key(raw.get("key", raw.get("badge_key", "")))
		if key == "" or seen.has(key):
			continue
		seen[key] = true
		rows.append({
			"key": key,
			"title": _sanitize_online_text(raw.get("title", key.to_upper()), 32),
		})
	return rows


func _sanitize_online_profile_card(value: Variant, fallback_code := "") -> Dictionary:
	var raw := _as_dictionary(value)
	var friend_code := _normalize_online_friend_code(raw.get("friend_code", raw.get("frCode", fallback_code)))
	var avatar_key := _sanitize_online_avatar_key(raw.get("avatar_key", raw.get("profileAvatarKey", "")))
	if avatar_key == "" and friend_code == ONLINE_SOCIAL_STARTER_FRIEND_CODE:
		avatar_key = ONLINE_SOCIAL_STARTER_AVATAR_KEY
	var profile_avatar_catalog_id := maxi(_safe_int(raw.get("profile_avatar_catalog_id", raw.get("profileAvatarCatalogId", 0)), 0), 0)
	profile_avatar_catalog_id = _sanitize_online_catalog_card_id(profile_avatar_catalog_id)
	var leader_card := _sanitize_online_catalog_card_id(raw.get("leaderCard", raw.get("leader_card_catalog_id", raw.get("helper_card_id", 0))))
	var slot_ids := _sanitize_online_slot_ids(raw.get("slot", raw.get("slot_catalog_ids", [])))
	if slot_ids.is_empty() and leader_card > 0:
		slot_ids.append(leader_card)
	return {
		"friend_code": friend_code,
		"frCode": friend_code,
		"display_name": _sanitize_online_text(raw.get("display_name", raw.get("nick", raw.get("name", "Online Friend"))), 24),
		"nick": _sanitize_online_text(raw.get("nick", raw.get("display_name", raw.get("name", "Online Friend"))), 24),
		"avatar_key": avatar_key,
		"profileAvatarKey": avatar_key,
		"profile_avatar_catalog_id": profile_avatar_catalog_id,
		"profileAvatarCatalogId": profile_avatar_catalog_id,
		"level": maxi(_safe_int(raw.get("level", 1), 1), 1),
		"leaderCard": leader_card,
		"leader_card_catalog_id": leader_card,
		"slot": slot_ids,
		"slot_catalog_ids": slot_ids,
		"helper_force_bucket": maxi(_safe_int(raw.get("helper_force_bucket", raw.get("force", raw.get("battleForce", 0))), 0), 0),
		"force": maxi(_safe_int(raw.get("force", raw.get("battleForce", raw.get("helper_force_bucket", 0))), 0), 0),
		"helper_name": _sanitize_online_text(raw.get("helper_name", raw.get("helperName", "Helper")), 32),
		"guildName": _sanitize_online_text(raw.get("guildName", raw.get("guild_name", "")), 32),
		"guild_name": _sanitize_online_text(raw.get("guild_name", raw.get("guildName", "")), 32),
		"badges": _sanitize_online_badges(raw.get("badges", [])),
		"loginTime": _sanitize_online_text(raw.get("loginTime", raw.get("last_seen_label", "cached")), 16),
		"last_seen_label": _sanitize_online_text(raw.get("last_seen_label", raw.get("loginTime", "cached")), 16),
		"source": "cloudflare_d1",
	}


func _sanitize_online_profile_cards(value: Variant, cache: Dictionary) -> Dictionary:
	var result := {}
	if value is Dictionary:
		for key_value: Variant in (value as Dictionary).keys():
			var code := _normalize_online_friend_code(key_value)
			if code == "":
				continue
			result[code] = _sanitize_online_profile_card((value as Dictionary).get(key_value), code)
	for friend_value: Variant in _safe_array(cache.get("friends", [])):
		var row := _as_dictionary(friend_value)
		var code := _normalize_online_friend_code(row.get("frCode", row.get("friend_code", "")))
		if code != "":
			result[code] = _sanitize_online_profile_card(row.get("profile_card", row), code)
	return result


func _sanitize_online_activity_feed(rows_variant: Variant) -> Array:
	var rows: Array = []
	if rows_variant is Dictionary:
		rows_variant = _safe_array((rows_variant as Dictionary).get("items", []))
	if rows_variant is not Array:
		return rows
	for row_value: Variant in rows_variant:
		var raw := _as_dictionary(row_value)
		var item_id := _sanitize_online_text(raw.get("id", raw.get("key", "")), 64)
		if item_id == "":
			item_id = "activity:%d" % rows.size()
		var actor := _sanitize_online_profile_card(raw.get("actor", {}), _normalize_online_friend_code(_as_dictionary(raw.get("payload", {})).get("friend_code", "")))
		rows.append({
			"id": item_id,
			"key": item_id,
			"event_type": _sanitize_online_error_code(raw.get("event_type", raw.get("type", "activity"))),
			"title": _sanitize_online_text(raw.get("title", "Online activity"), 64),
			"body": _sanitize_online_text(raw.get("body", raw.get("msg", "")), 160),
			"action_key": _sanitize_online_text(raw.get("action_key", raw.get("action", "")), 48),
			"date": _sanitize_online_text(raw.get("date", "recent"), 16),
			"actor": actor,
			"payload": _as_dictionary(raw.get("payload", {})).duplicate(true),
			"source": "cloudflare_d1",
		})
	return rows


func _sanitize_online_mailbox_read_ids(value: Variant) -> Dictionary:
	var result := {}
	if value is Dictionary:
		for key_value: Variant in (value as Dictionary).keys():
			var key := _sanitize_online_text(key_value, 64)
			if key != "" and _safe_bool((value as Dictionary).get(key_value, false)):
				result[key] = true
	elif value is Array:
		for key_value: Variant in value:
			var key := _sanitize_online_text(key_value, 64)
			if key != "":
				result[key] = true
	return result


func _sanitize_online_hearts_v2(value: Variant) -> Dictionary:
	var raw := _as_dictionary(value)
	var result := _default_online_hearts_v2()
	result["daily_cap_model"] = _sanitize_online_text(raw.get("daily_cap_model", result["daily_cap_model"]), 32)
	result["per_friend_daily_cap"] = maxi(_safe_int(raw.get("per_friend_daily_cap", result["per_friend_daily_cap"]), 1), 1)
	result["ready_count"] = maxi(_safe_int(raw.get("ready_count", raw.get("heart_available_count", result["ready_count"])), 0), 0)
	result["sent_today_count"] = maxi(_safe_int(raw.get("sent_today_count", result["sent_today_count"]), 0), 0)
	result["remaining_send_count"] = maxi(_safe_int(raw.get("remaining_send_count", result["ready_count"]), 0), 0)
	result["send_all_ready"] = _safe_bool(raw.get("send_all_ready", _safe_int(result["remaining_send_count"], 0) > 0))
	result["send_all_cooldown_seconds"] = maxi(_safe_int(raw.get("send_all_cooldown_seconds", raw.get("seconds_until_daily_reset", 0)), 0), 0)
	result["gift_count"] = maxi(_safe_int(raw.get("gift_count", result["gift_count"]), 0), 0)
	result["claim_history"] = _sanitize_online_claim_history(raw.get("claim_history", []))
	result["current_claim_streak"] = maxi(_safe_int(raw.get("current_claim_streak", raw.get("current_streak", 0)), 0), 0)
	result["best_claim_streak"] = maxi(_safe_int(raw.get("best_claim_streak", raw.get("best_streak", 0)), 0), 0)
	result["event_config"] = _sanitize_online_heart_event_config(raw.get("event_config", {}))
	return result


func _sanitize_online_claim_history(rows_variant: Variant) -> Array:
	var rows: Array = []
	if rows_variant is not Array:
		return rows
	for row_value: Variant in rows_variant:
		var raw := _as_dictionary(row_value)
		var item_id := _sanitize_online_text(raw.get("id", raw.get("key", "")), 64)
		if item_id == "":
			item_id = "claim:%d" % rows.size()
		rows.append({
			"id": item_id,
			"claimed_count": maxi(_safe_int(raw.get("claimed_count", raw.get("claimedCount", 0)), 0), 0),
			"friend_points_granted": maxi(_safe_int(raw.get("friend_points_granted", raw.get("friendPointsGranted", 0)), 0), 0),
			"streak_day": maxi(_safe_int(raw.get("streak_day", raw.get("streakDay", 0)), 0), 0),
			"best_streak_day": maxi(_safe_int(raw.get("best_streak_day", raw.get("bestStreakDay", 0)), 0), 0),
			"event_key": _sanitize_online_avatar_key(raw.get("event_key", raw.get("eventKey", ""))),
			"date": _sanitize_online_text(raw.get("date", "recent"), 16),
		})
	return rows


func _sanitize_online_heart_event_config(value: Variant) -> Dictionary:
	var raw := _as_dictionary(value)
	return {
		"active": _safe_bool(raw.get("active", false)),
		"event_key": _sanitize_online_avatar_key(raw.get("event_key", raw.get("eventKey", ""))),
		"label": _sanitize_online_text(raw.get("label", ""), 48),
		"friend_point_multiplier": maxi(_safe_int(raw.get("friend_point_multiplier", raw.get("friendPointMultiplier", 1)), 1), 1),
	}


func _safe_array(value: Variant) -> Array:
	return value if value is Array else []


func _sanitize_online_slot_ids(value: Variant) -> Array:
	var result: Array = []
	if value is not Array:
		return result
	for entry: Variant in value:
		var card_id := _sanitize_online_catalog_card_id(entry)
		if card_id > 0 and not result.has(card_id):
			result.append(card_id)
		if result.size() >= ONLINE_SOCIAL_MAX_SLOT_IDS:
			break
	return result


func _sanitize_online_text(value: Variant, max_length: int) -> String:
	var clean := str(value).strip_edges().replace("\n", " ").replace("\r", " ")
	while clean.contains("  "):
		clean = clean.replace("  ", " ")
	if clean.length() > max_length:
		clean = clean.substr(0, max_length)
	return clean


func _sanitize_online_avatar_key(value: Variant) -> String:
	var clean := str(value).strip_edges().to_lower()
	var filtered := ""
	for index in range(clean.length()):
		var ch := clean.substr(index, 1)
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or ch == "_" or ch == "-":
			filtered += ch
	return filtered.substr(0, 32)


func _sanitize_online_error_code(value: Variant) -> String:
	var clean := str(value).strip_edges().to_lower()
	var filtered := ""
	for index in range(clean.length()):
		var ch := clean.substr(index, 1)
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or ch == "_":
			filtered += ch
	return filtered.substr(0, 48)


func _normalize_online_friend_code(value: Variant) -> String:
	var compact := str(value).strip_edges().to_upper()
	var filtered := ""
	for index in range(compact.length()):
		var ch := compact.substr(index, 1)
		if (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9"):
			filtered += ch
	if filtered.begins_with("SS") and filtered.length() > 2:
		return "SS-%s" % filtered.substr(2)
	return filtered


func _normalize_online_transfer_code(value: Variant) -> String:
	var compact := str(value).strip_edges().to_upper()
	var filtered := ""
	for index in range(compact.length()):
		var ch := compact.substr(index, 1)
		if (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9"):
			filtered += ch
	if filtered.begins_with("TR") and filtered.length() > 2:
		var body := filtered.substr(2)
		if body.length() >= 8:
			return "TR-%s-%s" % [body.substr(0, 4), body.substr(4, 4)]
	if filtered.length() == 8:
		return "TR-%s-%s" % [filtered.substr(0, 4), filtered.substr(4, 4)]
	return filtered


func _sanitize_online_transfer_code(value: Variant) -> String:
	var code := _normalize_online_transfer_code(value)
	return code if code.begins_with("TR-") and code.length() <= 12 else ""


func _online_social_has_auth() -> bool:
	return str(_online_social_auth.get("auth_token", "")).strip_edges() != ""


func _online_social_known_friend_code_for_link(cache: Dictionary) -> String:
	var player := _as_dictionary(cache.get("player", {}))
	return _normalize_online_friend_code(player_profile.get("online_social_friend_code", player.get("friend_code", player.get("frCode", ""))))


func _online_social_needs_link(cache: Dictionary) -> bool:
	return _online_social_known_friend_code_for_link(cache) != "" and not _online_social_has_auth()


func _online_social_snapshot() -> Dictionary:
	var cache := _sanitize_online_social_cache(_online_social_cache)
	cache["enabled"] = _safe_bool(player_profile.get("online_social_enabled", false))
	cache["configured"] = _online_social_has_auth()
	cache["online_friend_code"] = str(player_profile.get("online_social_friend_code", _as_dictionary(cache.get("player", {})).get("friend_code", ""))).strip_edges()
	cache["consent_version"] = maxi(_safe_int(player_profile.get("online_social_consent_version", 0), 0), 0)
	cache["last_sync_unix"] = maxi(_safe_int(player_profile.get("online_social_last_sync_unix", cache.get("last_sync_unix", 0)), 0), 0)
	cache["last_status"] = str(player_profile.get("online_social_last_status", cache.get("last_status", "offline"))).strip_edges()
	cache["auto_refresh_enabled"] = _safe_bool(player_profile.get("online_social_auto_refresh_enabled", cache.get("auto_refresh_enabled", false)))
	cache["needs_link"] = _online_social_needs_link(cache)
	return cache.duplicate(true)


func _online_available_heart_count(cache: Dictionary) -> int:
	var count := 0
	for row_value: Variant in _safe_array(cache.get("friends", [])):
		var row := _as_dictionary(row_value)
		if not _safe_bool(row.get("didUseLike", false)):
			count += 1
	return count


func _online_mailbox_rows_from_cache(cache: Dictionary) -> Array:
	var sanitized := _sanitize_online_social_cache(cache)
	var rows: Array = []
	var claimable_gifts := maxi(_safe_int(sanitized.get("claimable_gift_count", 0), 0), 0)
	if claimable_gifts > 0:
		rows.append({
			"id": "online:claim_hearts",
			"key": "online:claim_hearts",
			"type": "heart_gifts",
			"title": "Online Heart Gifts",
			"body": "%d heart gift%s ready. Claim for +%d Friend Point%s." % [claimable_gifts, "" if claimable_gifts == 1 else "s", claimable_gifts, "" if claimable_gifts == 1 else "s"],
			"date": "now",
			"action_key": "claim_online_hearts",
			"action_label": "CLAIM",
			"actionable": true,
			"read": false,
			"source": "online",
		})
	for request_value: Variant in _safe_array(sanitized.get("incoming_requests", [])):
		var request := _as_dictionary(request_value)
		var friend_code := _normalize_online_friend_code(request.get("frCode", request.get("friend_code", "")))
		if friend_code == "":
			continue
		rows.append({
			"id": "online:invite:%s" % friend_code,
			"key": "online:invite:%s" % friend_code,
			"type": "incoming_invite",
			"title": "%s sent an invite" % str(request.get("nick", request.get("name", "Online Friend"))),
			"body": "%s | %s" % [friend_code, str(request.get("date", "recent"))],
			"date": str(request.get("date", "recent")),
			"friend_code": friend_code,
			"actor": request.duplicate(true),
			"action_key": "respond_invite",
			"actionable": true,
			"read": false,
			"source": "online",
		})
	var read_ids := _sanitize_online_mailbox_read_ids(sanitized.get("mailbox_read_ids", {}))
	var unread_activity: Array = []
	var read_activity: Array = []
	for activity_value: Variant in _safe_array(sanitized.get("activity_feed", [])):
		var activity := _as_dictionary(activity_value).duplicate(true)
		var item_id := _sanitize_online_text(activity.get("id", activity.get("key", "")), 64)
		if item_id == "":
			continue
		activity["id"] = item_id
		activity["key"] = item_id
		activity["type"] = str(activity.get("event_type", "activity"))
		activity["read"] = _safe_bool(read_ids.get(item_id, false))
		activity["actionable"] = false
		if _safe_bool(activity.get("read", false)):
			read_activity.append(activity)
		else:
			unread_activity.append(activity)
	rows.append_array(unread_activity)
	rows.append_array(read_activity)
	return rows


func _online_social_confirm_friend_code() -> String:
	var cache_player := _as_dictionary(_online_social_cache.get("player", {}))
	var code := _normalize_online_friend_code(player_profile.get("online_social_friend_code", cache_player.get("friend_code", "")))
	if code == "":
		code = _normalize_online_friend_code(cache_player.get("frCode", ""))
	return code


func _online_social_result(ok: bool, message: String, error := "") -> Dictionary:
	if error != "":
		_set_online_social_cache_error(error, message)
	return {
		"ok": ok,
		"error": _sanitize_online_error_code(error),
		"status": message,
		"message": message,
		"body": message,
		"snapshot": get_social_online_snapshot(),
		"social_state": get_social_online_snapshot(),
	}


func _queue_online_social_request(action: String, payload: Dictionary, status_message: String) -> Dictionary:
	_ensure_online_social_cache_loaded()
	if _online_social_busy:
		return _online_social_result(false, "Online social request already running.", "busy")
	if not ["register", "transfer_claim"].has(action):
		if not _safe_bool(player_profile.get("online_social_enabled", false)):
			return _online_social_result(false, "Online Friends is not enabled.", "online_disabled")
		if not _online_social_has_auth():
			return _online_social_result(false, "Online authorization is missing. Enable Online Friends again.", "missing_auth")
	_online_social_busy = true
	_online_social_request_generation += 1
	_online_social_cache["enabled"] = _safe_bool(player_profile.get("online_social_enabled", false))
	_online_social_cache["configured"] = _online_social_has_auth()
	_online_social_cache["loading"] = true
	_online_social_cache["pending_action"] = action
	_online_social_cache["last_status"] = "syncing"
	_online_social_cache["status_message"] = status_message
	_online_social_cache["error_code"] = ""
	_set_online_social_profile_status("syncing")
	_persist_online_social_cache()
	save_game()
	social_online_state_changed.emit()
	call_deferred("_run_online_social_request", action, payload.duplicate(true), _online_social_request_generation)
	return _online_social_result(true, status_message)


func _run_online_social_request(action: String, payload: Dictionary, generation: int) -> void:
	var result := await _perform_online_social_action(action, payload)
	if generation != _online_social_request_generation:
		return
	_online_social_busy = false
	if _safe_bool(result.get("ok", false)):
		_apply_online_social_response(result, action)
	else:
		if _sanitize_online_error_code(result.get("error", "")) == "invalid_auth":
			_online_social_auth = {}
			_remove_online_social_auth_files()
		_set_online_social_cache_error(str(result.get("error", "network_error")), str(result.get("message", "Online social request failed.")))
		save_game()
	if action == "delete_profile":
		_remove_persist_file_if_exists(ONLINE_SOCIAL_CACHE_PATH)
	else:
		_persist_online_social_cache()
	social_online_state_changed.emit()
	player_profile_changed.emit()


func _perform_online_social_action(action: String, payload: Dictionary) -> Dictionary:
	if _safe_bool(get_meta(TEST_ONLINE_SOCIAL_MOCK_META, false)):
		return _mock_online_social_response(action, payload)
	var friend_code := str(payload.get("friend_code", "")).strip_edges()
	match action:
		"register":
			return await _online_social_http_request("POST", "/v1/register", {
				"displayName": str(player_profile.get("username", "Player")),
				"level": maxi(_safe_int(player_profile.get("level", 1), 1), 1),
				"addStarterFriend": _safe_bool(payload.get("add_starter_friend", true)),
				"helperSnapshot": _build_online_social_helper_snapshot(),
			}, false)
		"refresh":
			return await _online_social_http_request("GET", "/v1/social/snapshot", {}, true)
		"sync_refresh":
			var sync_result := await _online_social_http_request("PATCH", "/v1/me", {
				"displayName": str(player_profile.get("username", "Player")),
				"level": maxi(_safe_int(player_profile.get("level", 1), 1), 1),
				"helperSnapshot": _build_online_social_helper_snapshot(),
			}, true)
			if not _safe_bool(sync_result.get("ok", false)):
				return sync_result
			return await _online_social_http_request("GET", "/v1/social/snapshot", {}, true)
		"invite":
			return await _online_social_http_request("POST", "/v1/friends/invite", {"friendCode": friend_code}, true)
		"add_starter_friend":
			return await _online_social_http_request("POST", "/v1/friends/add-starter", {}, true)
		"accept":
			return await _online_social_http_request("POST", "/v1/friends/accept", {"friendCode": friend_code}, true)
		"deny":
			return await _online_social_http_request("POST", "/v1/friends/deny", {"friendCode": friend_code}, true)
		"remove":
			return await _online_social_http_request("POST", "/v1/friends/remove", {"friendCode": friend_code}, true)
		"heart":
			return await _online_social_http_request("POST", "/v1/hearts/send", {"friendCode": friend_code}, true)
		"heart_all":
			return await _online_social_http_request("POST", "/v1/hearts/send-all", {}, true)
		"claim_hearts":
			return await _online_social_http_request("POST", "/v1/hearts/claim", {}, true)
		"transfer_create":
			return await _online_social_http_request("POST", "/v1/account/transfer/create", {}, true)
		"transfer_claim":
			return await _online_social_http_request("POST", "/v1/account/transfer/claim", {"transferCode": str(payload.get("transfer_code", ""))}, false)
		"profile_sync":
			return await _online_social_http_request("PATCH", "/v1/me", {
				"displayName": str(player_profile.get("username", "Player")),
				"level": maxi(_safe_int(player_profile.get("level", 1), 1), 1),
				"helperSnapshot": _build_online_social_helper_snapshot(),
			}, true)
		"delete_profile":
			return await _online_social_http_request("POST", "/v1/account/delete", {"confirmFriendCode": _online_social_confirm_friend_code()}, true)
	return {"ok": false, "error": "unknown_action", "message": "Unknown online social action."}


func _mock_online_social_response(action: String, payload: Dictionary) -> Dictionary:
	var friend_code := _normalize_online_friend_code(payload.get("friend_code", "SS-MOCK02"))
	var now_unix := int(Time.get_unix_time_from_system())
	var base_player_code := str(player_profile.get("online_social_friend_code", "")).strip_edges()
	if base_player_code == "":
		base_player_code = "SS-MOCK01"
	var starter_request_visible_at := maxi(_safe_int(_online_social_cache.get("starter_friend_request_visible_at_unix", 0), 0), 0)
	var snapshot := {
		"player": {
			"friend_code": base_player_code,
			"nick": str(player_profile.get("username", "Player")),
			"display_name": str(player_profile.get("username", "Player")),
			"level": maxi(_safe_int(player_profile.get("level", 1), 1), 1),
			"friend_point": 0,
			"friend_count": 1,
			"max_friend": 50,
		},
		"friends": [
			{
				"frCode": "SS-MOCK02",
				"friend_code": "SS-MOCK02",
				"nick": "Online Mina",
				"level": 12,
				"didUseLike": action == "heart" or action == "heart_all",
				"battleForce": 1200,
				"leaderCard": 91,
				"slot": [91],
				"loginTime": "today",
				"helper_name": "Mina Helper",
				"source": "cloudflare_d1",
			},
		],
		"incoming_requests": [],
		"outgoing_invites": [],
		"board_messages": [],
		"heart_available_count": 1,
		"claimable_gift_count": 0,
		"incoming_request_count": 0,
		"last_action": "Mock online social updated.",
	}
	snapshot["starter_friend"] = _online_social_starter_friend_row()
	snapshot["starter_friend_available"] = true
	snapshot["starter_friend_request_visible_at_unix"] = starter_request_visible_at
	if action == "register" and _safe_bool(payload.get("add_starter_friend", true)):
		var starter_delay := maxi(_safe_int(payload.get("starter_friend_delay_seconds", 60), 60), 0)
		starter_request_visible_at = now_unix + starter_delay
		snapshot["starter_friend_available"] = false
		snapshot["starter_friend_request_visible_at_unix"] = starter_request_visible_at
		snapshot["last_action"] = "Sogy may send you a friend request soon."
	elif action == "add_starter_friend":
		var starter_friend := _online_social_starter_friend_row()
		starter_friend["didUseLike"] = action == "heart_all" or (action == "heart" and friend_code == ONLINE_SOCIAL_STARTER_FRIEND_CODE)
		snapshot["friends"].append(starter_friend)
		snapshot["player"]["friend_count"] = _safe_array(snapshot.get("friends", [])).size()
		snapshot["starter_friend_available"] = false
		snapshot["starter_friend_request_visible_at_unix"] = 0
		snapshot["last_action"] = "Sogy added to online friends."
	elif action != "remove":
		for cached_value: Variant in _safe_array(_online_social_cache.get("friends", [])):
			if _normalize_online_friend_code(_as_dictionary(cached_value).get("frCode", "")) == ONLINE_SOCIAL_STARTER_FRIEND_CODE:
				var cached_starter := _online_social_starter_friend_row()
				cached_starter["didUseLike"] = action == "heart_all" or (action == "heart" and friend_code == ONLINE_SOCIAL_STARTER_FRIEND_CODE)
				snapshot["friends"].append(cached_starter)
				snapshot["player"]["friend_count"] = _safe_array(snapshot.get("friends", [])).size()
				snapshot["starter_friend_available"] = false
				snapshot["starter_friend_request_visible_at_unix"] = 0
				break
	if _safe_int(snapshot.get("starter_friend_request_visible_at_unix", 0), 0) > 0:
		snapshot["starter_friend_available"] = false
		if now_unix >= _safe_int(snapshot.get("starter_friend_request_visible_at_unix", 0), 0):
			var starter_request := _online_social_starter_friend_row()
			starter_request["status"] = "incoming"
			starter_request["date"] = "now"
			snapshot["incoming_requests"] = [starter_request]
			snapshot["incoming_request_count"] = 1
			snapshot["starter_friend_request_visible_at_unix"] = 0
	snapshot["friend_count"] = _safe_array(snapshot.get("friends", [])).size()
	snapshot["heart_available_count"] = _online_available_heart_count(_sanitize_online_social_cache(snapshot))
	match action:
		"register":
			var register_status := "starter_friend_scheduled" if not _safe_bool(snapshot.get("starter_friend_available", true)) else "account_created"
			return {"ok": true, "authToken": "mock-token-for-local-smoke", "social_state": _mock_online_social_state_from_snapshot(snapshot, register_status)}
		"add_starter_friend":
			return {"ok": true, "social_state": _mock_online_social_state_from_snapshot(snapshot, "starter_friend_added")}
		"transfer_create":
			return {"ok": true, "transferCode": "TR-MOCK-0001", "expiresAtUnix": int(Time.get_unix_time_from_system()) + 900, "social_state": _mock_online_social_state_from_snapshot(snapshot, "transfer_code_created")}
		"transfer_claim":
			snapshot["player"]["friend_code"] = base_player_code
			snapshot["last_action"] = "Mock online account linked."
			return {"ok": true, "authToken": "mock-token-linked-for-local-smoke", "social_state": _mock_online_social_state_from_snapshot(snapshot, "account_linked")}
		"profile_sync":
			snapshot["last_action"] = "Mock online profile synced."
		"sync_refresh":
			snapshot["last_action"] = "Mock online mailbox refreshed."
		"delete_profile":
			return {"ok": true, "deleted": true}
		"invite":
			snapshot["outgoing_invites"] = [{
				"frCode": friend_code,
				"friend_code": friend_code,
				"nick": "Pending Online Friend",
				"level": 1,
				"status": "sent",
				"date": "today",
			}]
			snapshot["last_action"] = "Mock online invite sent."
		"accept":
			snapshot["last_action"] = "Mock online invite accepted."
		"deny":
			snapshot["last_action"] = "Mock online invite denied."
		"remove":
			snapshot["friends"] = []
			snapshot["friend_count"] = 0
			snapshot["last_action"] = "Mock online friend removed."
		"claim_hearts":
			snapshot["claimable_gift_count"] = 0
			snapshot["last_action"] = "Mock online heart gifts claimed."
			return {"ok": true, "claimedCount": 1, "friendPointsGranted": 1, "social_state": _mock_online_social_state_from_snapshot(snapshot, "gifts_claimed")}
		"heart", "heart_all":
			snapshot["heart_available_count"] = 0
			snapshot["last_action"] = "Mock online heart sent."
	return {"ok": true, "social_state": _mock_online_social_state_from_snapshot(snapshot, action)}


func _mock_online_social_state_from_snapshot(snapshot: Dictionary, status_code: String) -> Dictionary:
	var player := _as_dictionary(snapshot.get("player", {})).duplicate(true)
	var friends := _safe_array(snapshot.get("friends", []))
	var incoming := _safe_array(snapshot.get("incoming_requests", []))
	var outgoing := _safe_array(snapshot.get("outgoing_invites", []))
	var gifts := _safe_array(snapshot.get("board_messages", []))
	var heart_count := maxi(_safe_int(snapshot.get("heart_available_count", -1), -1), -1)
	if heart_count < 0:
		heart_count = _online_available_heart_count(_sanitize_online_social_cache(snapshot))
	var gift_count := maxi(_safe_int(snapshot.get("claimable_gift_count", gifts.size()), gifts.size()), 0)
	return {
		"schema_version": 3,
		"source": "mock",
		"generated_at_unix": int(Time.get_unix_time_from_system()),
		"daily_reset": {
			"stamp": str(snapshot.get("daily_reset_stamp", "mock")),
			"seconds_until": maxi(_safe_int(snapshot.get("seconds_until_daily_reset", 0), 0), 0),
			"reset_hour": 0,
		},
		"status": {
			"state": "online",
			"code": _sanitize_online_error_code(status_code),
			"message": str(snapshot.get("last_action", "Mock online social updated.")),
		},
		"player": player,
		"profile_card": _sanitize_online_profile_card(player, str(player.get("friend_code", ""))),
		"counts": {
			"friends": friends.size(),
			"max_friends": maxi(_safe_int(player.get("max_friend", 50), 50), 1),
			"incoming": incoming.size(),
			"outgoing": outgoing.size(),
			"hearts_ready": heart_count,
			"gifts_ready": gift_count,
			"badges": incoming.size() + gift_count,
		},
		"requests": {
			"incoming": incoming,
			"outgoing": outgoing,
		},
		"friends": friends,
		"hearts": {
			"ready_count": heart_count,
			"gift_count": gift_count,
			"gifts": gifts,
			"seconds_until_daily_reset": maxi(_safe_int(snapshot.get("seconds_until_daily_reset", 0), 0), 0),
		},
		"hearts_v2": {
			"daily_cap_model": "per_friend_daily",
			"per_friend_daily_cap": 1,
			"ready_count": heart_count,
			"sent_today_count": maxi(0, friends.size() - heart_count),
			"remaining_send_count": heart_count,
			"send_all_ready": heart_count > 0,
			"send_all_cooldown_seconds": maxi(_safe_int(snapshot.get("seconds_until_daily_reset", 0), 0), 0),
			"gift_count": gift_count,
			"claim_history": _safe_array(snapshot.get("claim_history", [])),
			"current_claim_streak": maxi(_safe_int(snapshot.get("current_claim_streak", 0), 0), 0),
			"best_claim_streak": maxi(_safe_int(snapshot.get("best_claim_streak", 0), 0), 0),
			"event_config": {"active": false, "event_key": "", "label": "", "friend_point_multiplier": 1},
		},
		"activity_feed": {
			"items": _safe_array(snapshot.get("activity_feed", [{
				"id": "mock_activity_1",
				"event_type": "account_created",
				"title": "Online profile created",
				"body": "Your online friend code is ready.",
				"date": "recent",
				"actor": {},
				"payload": {"friend_code": _as_dictionary(snapshot.get("player", {})).get("friend_code", "")},
			}]))
		},
		"starter_friend": {
			"available": _safe_bool(snapshot.get("starter_friend_available", false)),
			"request_visible_at_unix": maxi(_safe_int(snapshot.get("starter_friend_request_visible_at_unix", 0), 0), 0),
			"row": _as_dictionary(snapshot.get("starter_friend", _online_social_starter_friend_row())),
		},
	}


func _online_social_http_request(method: String, path: String, body: Dictionary, require_auth: bool) -> Dictionary:
	var headers := PackedStringArray([
		"Content-Type: application/json",
		"X-Spirit-Stone-Client-Version: %s" % str(ProjectSettings.get_setting("application/config/version", "0.0.0")),
		"X-Spirit-Stone-Client-Version-Code: %d" % maxi(_safe_int(ProjectSettings.get_setting("application/config/version_code", 0), 0), 0),
		"X-Spirit-Stone-Platform: %s" % OS.get_name(),
		"X-Spirit-Stone-Save-Schema: %d" % SAVE_VERSION,
	])
	if require_auth:
		var token := str(_online_social_auth.get("auth_token", "")).strip_edges()
		if token == "":
			return {"ok": false, "error": "missing_auth", "message": "Online authorization is missing."}
		headers.append("Authorization: Bearer %s" % token)
	var http_method := HTTPClient.METHOD_GET
	var request_body := ""
	match method:
		"POST":
			http_method = HTTPClient.METHOD_POST
			request_body = JSON.stringify(body)
		"PATCH":
			http_method = HTTPClient.METHOD_PATCH
			request_body = JSON.stringify(body)
		_:
			http_method = HTTPClient.METHOD_GET
	var request_node := HTTPRequest.new()
	request_node.timeout = ONLINE_SOCIAL_HTTP_TIMEOUT
	add_child(request_node)
	var err := request_node.request("%s%s" % [ONLINE_SOCIAL_BASE_URL, path], headers, http_method, request_body)
	if err != OK:
		request_node.queue_free()
		return {"ok": false, "error": "request_start_failed", "message": "Could not start online request."}
	var response: Array = await request_node.request_completed
	request_node.queue_free()
	var result_code := _safe_int(response[0] if response.size() > 0 else HTTPRequest.RESULT_CANT_CONNECT, HTTPRequest.RESULT_CANT_CONNECT)
	var response_code := _safe_int(response[1] if response.size() > 1 else 0, 0)
	var body_bytes: PackedByteArray = response[3] if response.size() > 3 and response[3] is PackedByteArray else PackedByteArray()
	if result_code != HTTPRequest.RESULT_SUCCESS:
		return {"ok": false, "error": "network_error", "message": "Online request could not reach the server."}
	var parsed := _json_dictionary_from_text(body_bytes.get_string_from_utf8())
	if parsed.is_empty():
		return {"ok": false, "error": "invalid_response", "message": "Online server response was invalid."}
	parsed["http_status"] = response_code
	if response_code < 200 or response_code >= 300 or not _safe_bool(parsed.get("ok", false)):
		return {
			"ok": false,
			"error": _sanitize_online_error_code(parsed.get("error", "server_error")),
			"message": _online_social_safe_error_message(_sanitize_online_error_code(parsed.get("error", "server_error"))),
			"http_status": response_code,
		}
	return parsed


func _online_social_safe_error_message(error_code: String) -> String:
	match error_code:
		"missing_auth", "invalid_auth":
			return "Online authorization expired. Enable Online Friends again."
		"player_not_found", "missing_friend_code":
			return "Invalid online friend code."
		"self_invite":
			return "You cannot add your own online friend code."
		"already_friends":
			return "That player is already your online friend."
		"not_friends":
			return "Online hearts require an active online friend."
		"busy":
			return "Online social request already running."
		"request_too_large":
			return "Online request was too large."
		"missing_transfer_code", "invalid_or_expired_transfer_code":
			return "Transfer code is invalid or expired."
		"delete_confirmation_mismatch":
			return "Online friend code confirmation is required."
		"friend_limit_reached":
			return "One of these online friend lists is full."
		"starter_friend_unavailable":
			return "Starter friend is unavailable."
		"rate_limited":
			return "Please wait before trying again."
	return "Online social request failed."


func _apply_online_social_response(response: Dictionary, action: String) -> void:
	if action == "delete_profile":
		_online_social_auth = {}
		_online_social_cache = _default_online_social_cache()
		player_profile["online_social_enabled"] = false
		player_profile["online_social_friend_code"] = ""
		player_profile["online_social_last_sync_unix"] = 0
		_set_online_social_profile_status("disabled")
		_remove_online_social_auth_files()
		_remove_persist_file_if_exists(ONLINE_SOCIAL_CACHE_PATH)
		save_game()
		return
	var auth_token := str(response.get("authToken", response.get("auth_token", ""))).strip_edges()
	if auth_token != "":
		_online_social_auth = {"auth_token": auth_token}
		_persist_online_social_auth()
	var social_state := _as_dictionary(response.get("social_state", response.get("snapshot", {})))
	if social_state.is_empty():
		social_state = _online_social_cache
	_online_social_cache = _online_social_cache_from_backend_snapshot(social_state)
	_online_social_cache["enabled"] = _safe_bool(player_profile.get("online_social_enabled", false))
	_online_social_cache["configured"] = _online_social_has_auth()
	_online_social_cache["loading"] = false
	_online_social_cache["pending_action"] = ""
	_online_social_cache["last_status"] = "online"
	_online_social_cache["status_message"] = _online_social_success_message(response, action)
	_online_social_cache["error_code"] = ""
	_online_social_cache["last_sync_unix"] = int(Time.get_unix_time_from_system())
	if action == "transfer_create":
		_online_social_cache["transfer_code"] = _sanitize_online_transfer_code(response.get("transferCode", response.get("transfer_code", "")))
		_online_social_cache["transfer_expires_at_unix"] = maxi(_safe_int(response.get("expiresAtUnix", response.get("transfer_expires_at_unix", 0)), 0), 0)
	else:
		_online_social_cache["transfer_code"] = ""
		_online_social_cache["transfer_expires_at_unix"] = 0
	var player := _as_dictionary(_online_social_cache.get("player", {}))
	var friend_code := _normalize_online_friend_code(player.get("friend_code", response.get("friend_code", "")))
	if friend_code != "":
		player_profile["online_social_friend_code"] = friend_code
	player_profile["online_social_last_sync_unix"] = _safe_int(_online_social_cache.get("last_sync_unix", 0), 0)
	_set_online_social_profile_status("online")
	if action == "claim_hearts":
		var granted_points := maxi(_safe_int(response.get("friendPointsGranted", response.get("friend_points_granted", response.get("claimedCount", response.get("claimed_count", 0)))), 0), 0)
		_apply_online_claimed_friend_points(granted_points)
	save_game()


func _online_social_success_message(response: Dictionary, action: String) -> String:
	var snapshot := _as_dictionary(response.get("social_state", response.get("snapshot", {})))
	var status := _as_dictionary(snapshot.get("status", {}))
	var last_action := str(status.get("message", status.get("body", snapshot.get("last_action", "")))).strip_edges()
	if last_action != "":
		return last_action
	match action:
		"register":
			return "Online friend code created."
		"refresh":
			return "Online friends refreshed."
		"sync_refresh":
			return "Online friends refreshed."
		"invite":
			return "Online invite sent."
		"add_starter_friend":
			return "Sogy added to online friends."
		"accept":
			return "Online invite accepted."
		"deny":
			return "Online invite denied."
		"remove":
			return "Online friend removed."
		"heart":
			return "Online heart sent."
		"heart_all":
			return "Online hearts sent."
		"claim_hearts":
			return "Online heart gifts claimed."
		"transfer_create":
			return "Online transfer code created."
		"transfer_claim":
			return "Online account linked to this device."
		"profile_sync":
			return "Online profile synced."
		"delete_profile":
			return "Online profile deleted."
	return "Online social updated."


func _apply_online_claimed_friend_points(amount: int) -> void:
	var grant_amount := maxi(amount, 0)
	if grant_amount <= 0:
		return
	player_profile["friend_point"] = maxi(_safe_int(player_profile.get("friend_point", 0), 0), 0) + grant_amount
	var social_state := _sanitize_social_friends_state(player_profile.get("social_friends_state", {}), _social_current_reset_stamp())
	var social_player := _as_dictionary(social_state.get("player", {})).duplicate(true)
	social_player["friend_point"] = maxi(_safe_int(player_profile.get("friend_point", 0), 0), 0)
	social_state["player"] = social_player
	player_profile["social_friends_state"] = social_state


func _online_social_cache_from_backend_snapshot(snapshot: Dictionary) -> Dictionary:
	if _safe_int(snapshot.get("schema_version", 1), 1) >= 2:
		var counts := _as_dictionary(snapshot.get("counts", {}))
		var requests := _as_dictionary(snapshot.get("requests", {}))
		var hearts := _as_dictionary(snapshot.get("hearts", {}))
		var status := _as_dictionary(snapshot.get("status", {}))
		var starter_info := _as_dictionary(snapshot.get("starter_friend", {}))
		var previous_read_ids := _sanitize_online_mailbox_read_ids(_online_social_cache.get("mailbox_read_ids", {}))
		var starter_row := _online_social_starter_friend_row()
		if starter_info.has("row"):
			starter_row = _as_dictionary(starter_info.get("row", starter_row))
		elif not starter_info.has("available"):
			starter_row = starter_info
		var profile_cards := {}
		var player_card := _sanitize_online_profile_card(snapshot.get("profile_card", _as_dictionary(snapshot.get("player", {}))), _normalize_online_friend_code(_as_dictionary(snapshot.get("player", {})).get("friend_code", "")))
		var player_code := _normalize_online_friend_code(player_card.get("friend_code", ""))
		if player_code != "":
			profile_cards[player_code] = player_card
		for friend_value: Variant in _safe_array(snapshot.get("friends", [])):
			var friend_row := _as_dictionary(friend_value)
			var friend_code := _normalize_online_friend_code(friend_row.get("frCode", friend_row.get("friend_code", "")))
			if friend_code != "":
				profile_cards[friend_code] = _sanitize_online_profile_card(friend_row.get("profile_card", friend_row), friend_code)
		var raw_v2 := {
			"schema_version": ONLINE_SOCIAL_CACHE_SCHEMA_VERSION,
			"player": _as_dictionary(snapshot.get("player", {})),
			"friends": snapshot.get("friends", []),
			"incoming_requests": requests.get("incoming", snapshot.get("incoming_requests", [])),
			"outgoing_invites": requests.get("outgoing", snapshot.get("outgoing_invites", snapshot.get("invite_candidates", []))),
			"board_messages": hearts.get("gifts", snapshot.get("board_messages", [])),
			"activity_feed": _as_dictionary(snapshot.get("activity_feed", {})).get("items", snapshot.get("activity_feed", [])),
			"mailbox_read_ids": previous_read_ids,
			"hearts_v2": snapshot.get("hearts_v2", hearts),
			"heart_claim_history": _as_dictionary(snapshot.get("hearts_v2", hearts)).get("claim_history", []),
			"profile_cards": profile_cards,
			"heart_available_count": counts.get("hearts_ready", hearts.get("ready_count", snapshot.get("heart_available_count", -1))),
			"claimable_gift_count": counts.get("gifts_ready", hearts.get("gift_count", snapshot.get("claimable_gift_count", -1))),
			"incoming_request_count": counts.get("incoming", -1),
			"max_friend": counts.get("max_friends", _as_dictionary(snapshot.get("player", {})).get("max_friend", 50)),
			"starter_friend": starter_row,
			"starter_friend_available": starter_info.get("available", snapshot.get("starter_friend_available", false)),
			"starter_friend_request_visible_at_unix": starter_info.get("request_visible_at_unix", snapshot.get("starter_friend_request_visible_at_unix", 0)),
			"last_status": status.get("state", status.get("code", "online")),
			"status_message": status.get("message", status.get("body", "")),
			"error_code": status.get("error_code", ""),
		}
		var player_v2 := _as_dictionary(raw_v2.get("player", {})).duplicate(true)
		player_v2.erase("id")
		if not player_card.is_empty():
			player_v2["profile_card"] = player_card
		raw_v2["player"] = player_v2
		return _sanitize_online_social_cache(raw_v2)
	var raw := {
		"schema_version": ONLINE_SOCIAL_CACHE_SCHEMA_VERSION,
		"player": _as_dictionary(snapshot.get("player", {})),
		"friends": snapshot.get("friends", []),
		"incoming_requests": snapshot.get("incoming_requests", []),
		"outgoing_invites": snapshot.get("outgoing_invites", snapshot.get("invite_candidates", [])),
		"board_messages": snapshot.get("board_messages", []),
		"activity_feed": _as_dictionary(snapshot.get("activity_feed", {})).get("items", snapshot.get("activity_feed", [])),
		"mailbox_read_ids": _sanitize_online_mailbox_read_ids(_online_social_cache.get("mailbox_read_ids", {})),
		"hearts_v2": snapshot.get("hearts_v2", snapshot.get("hearts", {})),
		"heart_available_count": snapshot.get("heart_available_count", snapshot.get("like_available_count", -1)),
		"claimable_gift_count": snapshot.get("claimable_gift_count", -1),
		"incoming_request_count": snapshot.get("incoming_request_count", -1),
		"starter_friend": snapshot.get("starter_friend", _online_social_starter_friend_row()),
		"starter_friend_available": snapshot.get("starter_friend_available", false),
		"starter_friend_request_visible_at_unix": snapshot.get("starter_friend_request_visible_at_unix", 0),
	}
	var player := _as_dictionary(raw.get("player", {})).duplicate(true)
	player.erase("id")
	raw["player"] = player
	return _sanitize_online_social_cache(raw)


func _set_online_social_cache_error(error_code: String, message: String) -> void:
	_online_social_busy = false
	_online_social_cache = _sanitize_online_social_cache(_online_social_cache)
	_online_social_cache["enabled"] = _safe_bool(player_profile.get("online_social_enabled", false))
	_online_social_cache["configured"] = _online_social_has_auth()
	_online_social_cache["loading"] = false
	_online_social_cache["pending_action"] = ""
	_online_social_cache["last_status"] = "error"
	_online_social_cache["status_message"] = message
	_online_social_cache["error_code"] = _sanitize_online_error_code(error_code)
	_set_online_social_profile_status("error")


func _set_online_social_profile_status(status: String) -> void:
	player_profile["online_social_last_status"] = status
	player_profile["online_social_cache_schema_version"] = ONLINE_SOCIAL_CACHE_SCHEMA_VERSION


func _persist_online_social_auth() -> void:
	if _online_social_has_auth() and not _online_sidecar_persistence_disabled():
		_write_json_dictionary_to_path(ONLINE_SOCIAL_AUTH_PATH, _online_social_auth)
		_write_json_dictionary_to_path(ONLINE_SOCIAL_AUTH_BACKUP_PATH, _online_social_auth)


func _persist_online_social_cache() -> void:
	if _online_sidecar_persistence_disabled():
		return
	_write_json_dictionary_to_path(ONLINE_SOCIAL_CACHE_PATH, _sanitize_online_social_cache(_online_social_cache))


func _build_online_social_helper_snapshot() -> Dictionary:
	var slot_ids: Array = []
	for card_value: Variant in active_party:
		if card_value is not Dictionary:
			continue
		var card := card_value as Dictionary
		var catalog_id := maxi(_safe_int(card.get("asset_id", card.get("catalog_id", card.get("card_id", card.get("id", 0)))), 0), 0)
		if catalog_id > 0 and not slot_ids.has(catalog_id):
			slot_ids.append(catalog_id)
		if slot_ids.size() >= ONLINE_SOCIAL_MAX_SLOT_IDS:
			break
	var leader_card_id := _safe_int(slot_ids[0], 0) if not slot_ids.is_empty() else 0
	var force_total := 0
	if has_method("get_party_totals"):
		var totals := _as_dictionary(call("get_party_totals"))
		force_total = maxi(_safe_int(totals.get("atk", 0), 0), 0) + maxi(_safe_int(totals.get("hp", 0), 0), 0)
	if force_total <= 0:
		force_total = maxi(_safe_int(player_profile.get("level", 1), 1), 1) * 100
	var guild_name := ""
	if _safe_bool(player_profile.get("online_social_share_guild_name", false)) and _safe_bool(guild_state.get("joined", false)):
		guild_name = _sanitize_online_text(_as_dictionary(guild_state.get("guild", {})).get("name", ""), 32)
	var snapshot := {
		"schema_version": 1,
		"leader_card_catalog_id": leader_card_id,
		"slot_catalog_ids": slot_ids,
		"profile_avatar_catalog_id": maxi(_safe_int(player_profile.get("profile_avatar_catalog_id", 0), 0), 0),
		"helper_force_bucket": maxi(int(force_total / 100.0) * 100, 0),
		"helper_name": "%s Helper" % _sanitize_online_text(player_profile.get("username", "Player"), 24),
		"updated_at_unix": int(Time.get_unix_time_from_system()),
	}
	if guild_name != "":
		snapshot["guild_name"] = guild_name
	return snapshot


func _social_reward_rows_for_item_list(items_variant: Variant, source: String) -> Array:
	var rows: Array = []
	var items: Array = _sanitize_social_item_list(items_variant)
	for item_value: Variant in items:
		var item := _as_dictionary(item_value)
		var item_type := str(item.get("itemType", "")).strip_edges().to_lower()
		var amount := maxi(_safe_int(item.get("amount", 1), 1), 1)
		var explicit_profile_key := _canonical_profile_counter_key(item.get("profile_key", item.get("profileKey", "")))
		if explicit_profile_key == "heart":
			rows.append({"grant_kind": "profile_counter", "profile_key": "heart", "amount": amount, "label": "Heart", "source": source})
			continue
		match item_type:
			"friend_point", "friend_points", "heart":
				rows.append(_social_friend_point_reward_row(amount, "Friend Point", source))
			"gold":
				rows.append({"grant_kind": "profile_counter", "profile_key": "gold", "amount": amount, "label": "Gold", "source": source})
			"gem", "gems":
				rows.append({"grant_kind": "profile_counter", "profile_key": "gems", "amount": amount, "label": "Gems", "source": source})
			"battle_coin":
				rows.append({"grant_kind": "profile_counter", "profile_key": "battle_coin", "amount": amount, "label": "Battle Coin", "source": source})
	return rows


func _social_code_reward_rows(reward: Dictionary) -> Array:
	var reward_text := str(reward.get("reward", "")).strip_edges()
	var lower := reward_text.to_lower()
	if lower.contains("friend point"):
		var amount := 10
		var parts := lower.split("x", false)
		if parts.size() > 1:
			amount = maxi(_safe_int(parts[parts.size() - 1], amount), 1)
		return [_social_friend_point_reward_row(amount, "Friend Point", "social_code_reward")]
	var card_id := maxi(_safe_int(reward.get("cardId", reward.get("card_id", 0)), 0), 0)
	if card_id > 0:
		return [{
			"grant_kind": "catalog_card",
			"catalog_id": card_id,
			"amount": 1,
			"label": reward_text if reward_text != "" else "Code Friend Reward",
			"source": "social_code_reward",
			"exact_reward_reason": "evidence_backed_payload",
			"exact_reward_note": "Social code payload supplied a fixed card id.",
		}]
	return []


func _grants_include_party_change(grants: Array) -> bool:
	for grant_value: Variant in grants:
		if _safe_bool(_as_dictionary(grant_value).get("party_changed", false)):
			return true
	return false


func _grants_include_profile_change(grants: Array) -> bool:
	for grant_value: Variant in grants:
		if str(_as_dictionary(grant_value).get("grant_kind", "")) == "profile_counter":
			return true
	return false


func _grants_include_equipment_change(grants: Array) -> bool:
	for grant_value: Variant in grants:
		var kind := str(_as_dictionary(grant_value).get("grant_kind", ""))
		if kind == "equipment_item" or kind == "random_equipment":
			return true
	return false


func peek_pending_account_levelup_notice() -> Dictionary:
	return _sanitize_account_levelup_notice(
		player_profile.get("pending_account_levelup_notice", {}),
		int(player_profile.get("level", 1)),
		int(player_profile.get("exp", 0)),
		int(player_profile.get("exp_to_next", _next_exp_requirement(int(player_profile.get("level", 1)))))
	).duplicate(true)


func consume_pending_account_levelup_notice() -> Dictionary:
	var notice := peek_pending_account_levelup_notice()
	if notice.is_empty():
		return {}
	var seen_level: int = maxi(int(player_profile.get("account_levelup_seen_level", 1)), int(notice.get("new_level", 1)))
	player_profile["account_levelup_seen_level"] = seen_level
	player_profile["pending_account_levelup_notice"] = {}
	save_game()
	player_profile_changed.emit()
	return notice.duplicate(true)


func get_save_state_snapshot() -> Dictionary:
	refresh_time_gated_profile_state(true, false)
	return _build_save_state_snapshot()


func get_save_coverage_summary() -> Dictionary:
	_ensure_save_metadata()
	var active_party_count := 0
	for card in active_party:
		if card is Dictionary and _safe_int((card as Dictionary).get("id", -1), -1) > 0:
			active_party_count += 1
	var cleared_stage_count := 0
	var cleared_stage_variant: Variant = quest_progress.get("cleared_stage_ids", [])
	if cleared_stage_variant is Array:
		cleared_stage_count = (cleared_stage_variant as Array).size()
	return {
		"save_guid": save_guid,
		"version": SAVE_VERSION,
		"owned_card_count": owned_cards.size(),
		"active_party_count": active_party_count,
		"guild_joined": _safe_bool(guild_state.get("joined", false)),
		"owned_equipment_count": owned_equipment.size(),
		"cleared_stage_count": cleared_stage_count,
	}


func get_owned_cards_snapshot() -> Array:
	return _duplicate_card_array(owned_cards)


func get_active_party_card_ids() -> Array:
	var party_ids: Array = []
	for card in active_party:
		party_ids.append(int(card.get("id", -1)) if card is Dictionary else -1)
	return party_ids


func get_save_metadata_snapshot() -> Dictionary:
	_ensure_save_metadata()
	return {
		"version": SAVE_VERSION,
		"save_guid": save_guid,
		"created_at": save_created_at,
		"created_at_unix": save_created_at_unix,
		"active_path": _resolve_persist_path(SAVE_DATA_PATH),
		"backup_path": _resolve_persist_path(SAVE_BACKUP_PATH),
		"default_export_path": _resolve_persist_path(_default_save_export_path()),
		"corrupt_export_dir": _resolve_persist_path(SAVE_CORRUPT_EXPORT_DIR_PATH),
		"default_import_path": _resolve_persist_path(SAVE_IMPORT_PATH),
		"quick_export_path": _resolve_persist_path(SAVE_QUICK_EXPORT_PATH),
		"last_loaded_version": save_last_loaded_version,
		"schema_features": _save_schema_features(),
	}


func export_save_to_path(export_path: String = "") -> Dictionary:
	var target_path := export_path.strip_edges()
	if target_path == "":
		target_path = _default_save_export_path()
	var payload := _build_save_state_snapshot()
	payload["exported_at"] = _current_save_timestamp()
	payload["exported_at_unix"] = int(Time.get_unix_time_from_system())
	var ok := _write_json_dictionary_to_path(target_path, payload)
	return {
		"ok": ok,
		"path": _resolve_persist_path(target_path),
		"version": SAVE_VERSION,
		"save_guid": save_guid,
		"error": "" if ok else "Unable to write export file.",
	}


func export_save_to_quick_path() -> Dictionary:
	return export_save_to_path(SAVE_QUICK_EXPORT_PATH)


func import_save_from_path(import_path: String) -> Dictionary:
	var source_path := import_path.strip_edges()
	if source_path == "":
		source_path = SAVE_IMPORT_PATH
	var imported := _read_json_dictionary_from_path(source_path)
	if imported.is_empty():
		return {
			"ok": false,
			"path": _resolve_persist_path(source_path),
			"error": "Save file could not be read or was not a dictionary.",
		}
	var imported_version := _extract_save_version(imported)
	_backup_current_save()
	var migrated := migrate_save_data(imported)
	_apply_save_metadata(migrated, imported_version)
	var time_state_changed := _apply_state_data(migrated)
	save_game()
	player_profile_changed.emit()
	party_changed.emit()
	social_state_changed.emit()
	quest_progress_changed.emit()
	equipment_inventory_changed.emit()
	return {
		"ok": true,
		"path": _resolve_persist_path(source_path),
		"imported_version": imported_version,
		"current_version": SAVE_VERSION,
		"time_state_changed": time_state_changed,
		"save_guid": save_guid,
	}


func import_save_from_default_path() -> Dictionary:
	return import_save_from_path(SAVE_IMPORT_PATH)


func get_save_health_snapshot() -> Dictionary:
	var profile := get_player_profile_snapshot()
	var quest_snapshot := _quest_progress_save_snapshot()
	var active_slots := 0
	for card in active_party:
		if card is Dictionary:
			active_slots += 1
	return {
		"version": SAVE_VERSION,
		"last_loaded_version": save_last_loaded_version,
		"save_guid": save_guid,
		"created_at": save_created_at,
		"active_path": _resolve_persist_path(SAVE_DATA_PATH),
		"backup_path": _resolve_persist_path(SAVE_BACKUP_PATH),
		"has_active_save": FileAccess.file_exists(SAVE_DATA_PATH),
		"has_backup_save": FileAccess.file_exists(SAVE_BACKUP_PATH),
		"corrupt_export_dir": _resolve_persist_path(SAVE_CORRUPT_EXPORT_DIR_PATH),
		"owned_card_count": owned_cards.size(),
		"owned_equipment_count": owned_equipment.size(),
		"active_party_slots": active_slots,
		"cleared_stage_count": (quest_snapshot.get("cleared_stage_ids", []) as Array).size() if quest_snapshot.get("cleared_stage_ids", []) is Array else 0,
		"profile_setup_complete": _safe_bool(profile.get("profile_setup_complete", false)),
		"debug_tools_enabled": _safe_bool(profile.get("debug_tools_enabled", false)),
		"og_inventory_counter_count": OG_PROFILE_COUNTER_KEYS.size(),
		"schema_features": _save_schema_features(),
	}


func _save_schema_features() -> Array:
	return [
		"atomic_write_with_backup_restore",
		"corrupt_save_quarantine",
		"profile_setup_state",
		"profile_card_avatar",
		"daily_weekly_reset_state",
		"offline_og_stamina_state",
		"battle_mode_state",
		"hellgate_state",
		"worldboss_raid_state",
		"social_friends_state",
		"online_social_opt_in_metadata",
		"online_profile_cards_activity_hearts_v2_cache",
		"level_scaled_stamina_caps",
		"push_notification_preferences",
		"bounded_debug_tools_flag",
		"og_inventory_counters_v12",
		"compact_owned_card_save_records",
	]


func _stamina_now_unix() -> int:
	return int(Time.get_unix_time_from_system())


func _normalize_stamina_resource_id(resource_id: Variant) -> String:
	var cleaned := str(resource_id).strip_edges().to_lower().replace("-", "_")
	match cleaned:
		"quest", "stamina", "energy", "en":
			return "quest"
		"battle", "battle_gauge", "battle_stamina":
			return "battle"
		"hell", "hell_gauge", "raid", "worldboss", "world_boss":
			return "hell"
	return ""


func _stamina_resource_label(resource_id: String) -> String:
	return str(STAMINA_LABEL_BY_RESOURCE.get(resource_id, resource_id.capitalize()))


func _fallback_stamina_caps() -> Dictionary:
	var caps := {}
	for resource_variant: Variant in STAMINA_RESOURCE_ORDER:
		var resource := str(resource_variant)
		caps[resource] = maxi(_safe_int(STAMINA_FALLBACK_MAX_BY_RESOURCE.get(resource, 1), 1), 1)
	return caps


func get_stamina_caps_for_level(level: int) -> Dictionary:
	return _stamina_caps_for_level(level)


func _stamina_caps_for_level(level: int) -> Dictionary:
	var fallback := _fallback_stamina_caps()
	var caps := EconomyBalanceScript.stamina_caps_for_level(maxi(level, 1), fallback)
	for resource_variant: Variant in STAMINA_RESOURCE_ORDER:
		var resource := str(resource_variant)
		caps[resource] = maxi(_safe_int(caps.get(resource, fallback.get(resource, 1)), _safe_int(fallback.get(resource, 1), 1)), 1)
	return caps


func _current_stamina_caps() -> Dictionary:
	return _stamina_caps_for_level(maxi(_safe_int(player_profile.get("level", 1), 1), 1))


func _stamina_level_up_fill_delta_enabled() -> bool:
	var progression := EconomyBalanceScript.account_progression_config()
	var config := _as_dictionary(progression.get("stamina_caps_by_level", {}))
	return _safe_bool(config.get("level_up_fill_delta", true))


func _stamina_level_up_restore_to_new_caps_enabled() -> bool:
	var progression := EconomyBalanceScript.account_progression_config()
	var config := _as_dictionary(progression.get("stamina_caps_by_level", {}))
	return _safe_bool(config.get("level_up_restore_to_new_caps", true))


func _stamina_cap_gains(old_caps: Dictionary, new_caps: Dictionary) -> Dictionary:
	var gains := {}
	for resource_variant: Variant in STAMINA_RESOURCE_ORDER:
		var resource := str(resource_variant)
		var delta := _safe_int(new_caps.get(resource, 0), 0) - _safe_int(old_caps.get(resource, 0), 0)
		if delta != 0:
			gains[resource] = delta
	return gains


func _sanitize_stamina_caps_payload(raw_caps: Variant, fallback_level: int) -> Dictionary:
	var fallback := _stamina_caps_for_level(fallback_level)
	var incoming := _as_dictionary(raw_caps)
	var caps := {}
	for resource_variant: Variant in STAMINA_RESOURCE_ORDER:
		var resource := str(resource_variant)
		var fallback_max := maxi(_safe_int(fallback.get(resource, 1), 1), 1)
		caps[resource] = maxi(_safe_int(incoming.get(resource, fallback_max), fallback_max), 1)
	return caps


func _stamina_cap_changes(old_caps: Dictionary, new_caps: Dictionary) -> Array:
	var changes: Array = []
	for resource_variant: Variant in STAMINA_RESOURCE_ORDER:
		var resource := str(resource_variant)
		var old_max := maxi(_safe_int(old_caps.get(resource, 1), 1), 1)
		var new_max := maxi(_safe_int(new_caps.get(resource, old_max), old_max), 1)
		if old_max == new_max:
			continue
		changes.append({
			"resource_id": resource,
			"label": _stamina_resource_label(resource),
			"old_max": old_max,
			"new_max": new_max,
			"delta": new_max - old_max,
		})
	return changes


func _default_stamina_resource(resource_id: String, now_unix: int = 0, caps_override: Dictionary = {}) -> Dictionary:
	var resource := _normalize_stamina_resource_id(resource_id)
	if resource == "":
		resource = "quest"
	var caps := caps_override if not caps_override.is_empty() else _current_stamina_caps()
	var max_value := maxi(_safe_int(caps.get(resource, _fallback_stamina_caps().get(resource, 1)), 1), 1)
	var stamp := now_unix if now_unix > 0 else _stamina_now_unix()
	return {
		"current": max_value,
		"max": max_value,
		"baseline": max_value,
		"last_update_unix": stamp,
	}


func _sanitize_stamina_resource(resource_id: String, value: Variant, now_unix: int = 0, caps_override: Dictionary = {}) -> Dictionary:
	var resource := _normalize_stamina_resource_id(resource_id)
	var stamp := now_unix if now_unix > 0 else _stamina_now_unix()
	var incoming := _as_dictionary(value)
	var caps := caps_override if not caps_override.is_empty() else _current_stamina_caps()
	var fallback := _default_stamina_resource(resource, stamp, caps)
	var fallback_max := maxi(_safe_int(fallback.get("max", 1), 1), 1)
	var stored_max := maxi(_safe_int(incoming.get("max", fallback_max), fallback_max), 1)
	var max_value := maxi(_safe_int(caps.get(resource, stored_max), stored_max), 1)
	var raw_current := _safe_int(incoming.get("current", incoming.get("value", fallback.get("current", max_value))), max_value)
	var raw_baseline := _safe_int(incoming.get("baseline", raw_current), raw_current)
	var current := clampi(raw_current, 0, max_value)
	var baseline := clampi(raw_baseline, 0, max_value)
	if incoming.has("max") and max_value > stored_max:
		var cap_delta := max_value - stored_max
		current = clampi(raw_current + cap_delta, 0, max_value)
		baseline = clampi(raw_baseline + cap_delta, 0, max_value)
	var last_update := maxi(_safe_int(incoming.get("last_update_unix", incoming.get("last_refill_unix", stamp)), stamp), 0)
	if last_update <= 0 or last_update > stamp:
		last_update = stamp
	return {
		"current": current,
		"max": max_value,
		"baseline": baseline,
		"last_update_unix": last_update,
	}


func _sanitize_stamina_state(value: Variant, now_unix: int = 0, caps_override: Dictionary = {}) -> Dictionary:
	var stamp := now_unix if now_unix > 0 else _stamina_now_unix()
	var incoming := _as_dictionary(value)
	var caps := caps_override if not caps_override.is_empty() else _current_stamina_caps()
	var state := {"schema_version": STAMINA_STATE_SCHEMA_VERSION}
	for resource_variant: Variant in STAMINA_RESOURCE_ORDER:
		var resource := str(resource_variant)
		state[resource] = _sanitize_stamina_resource(resource, incoming.get(resource, {}), stamp, caps)
	return state


func _stamina_resource_snapshot(resource_id: String, resource_state: Dictionary, now_unix: int = 0, caps_override: Dictionary = {}) -> Dictionary:
	var resource := _normalize_stamina_resource_id(resource_id)
	var stamp := now_unix if now_unix > 0 else _stamina_now_unix()
	var entry := _sanitize_stamina_resource(resource, resource_state, stamp, caps_override)
	var max_value := maxi(_safe_int(entry.get("max", 1), 1), 1)
	var baseline := clampi(_safe_int(entry.get("baseline", entry.get("current", max_value)), max_value), 0, max_value)
	var last_update := maxi(_safe_int(entry.get("last_update_unix", stamp), stamp), 0)
	var elapsed := maxi(stamp - last_update, 0)
	var gained := int(floor(float(elapsed) / float(STAMINA_REGEN_SECONDS_PER_POINT)))
	var current := clampi(baseline + gained, 0, max_value)
	var seconds_to_next := 0
	if current < max_value:
		seconds_to_next = maxi((STAMINA_REGEN_SECONDS_PER_POINT - 1) - int(elapsed % STAMINA_REGEN_SECONDS_PER_POINT), 0)
	return {
		"resource_id": resource,
		"label": _stamina_resource_label(resource),
		"current": current,
		"max": max_value,
		"baseline": baseline,
		"last_update_unix": last_update,
		"seconds_to_next": seconds_to_next,
		"seconds_to_full": 0 if current >= max_value else STAMINA_REGEN_SECONDS_PER_POINT * (max_value - current),
		"refill_item": str(STAMINA_REFILL_ITEM_BY_RESOURCE.get(resource, "")),
	}


func _materialize_stamina_resource(resource_id: String, resource_state: Dictionary, now_unix: int = 0, caps_override: Dictionary = {}) -> Dictionary:
	var resource := _normalize_stamina_resource_id(resource_id)
	var stamp := now_unix if now_unix > 0 else _stamina_now_unix()
	var entry := _sanitize_stamina_resource(resource, resource_state, stamp, caps_override)
	var max_value := maxi(_safe_int(entry.get("max", 1), 1), 1)
	var baseline := clampi(_safe_int(entry.get("baseline", entry.get("current", max_value)), max_value), 0, max_value)
	var last_update := maxi(_safe_int(entry.get("last_update_unix", stamp), stamp), 0)
	var elapsed := maxi(stamp - last_update, 0)
	var gained := int(floor(float(elapsed) / float(STAMINA_REGEN_SECONDS_PER_POINT)))
	var applied_gained := mini(gained, maxi(max_value - baseline, 0))
	var current := clampi(baseline + applied_gained, 0, max_value)
	var next_update := last_update + applied_gained * STAMINA_REGEN_SECONDS_PER_POINT
	return {
		"current": current,
		"max": max_value,
		"baseline": current,
		"last_update_unix": next_update,
	}


func _build_stamina_snapshot(state: Dictionary, now_unix: int = 0, caps_override: Dictionary = {}) -> Dictionary:
	var stamp := now_unix if now_unix > 0 else _stamina_now_unix()
	var caps := caps_override if not caps_override.is_empty() else _current_stamina_caps()
	var snapshot := {"schema_version": STAMINA_STATE_SCHEMA_VERSION, "caps": caps.duplicate(true)}
	for resource_variant: Variant in STAMINA_RESOURCE_ORDER:
		var resource := str(resource_variant)
		snapshot[resource] = _stamina_resource_snapshot(resource, _as_dictionary(state.get(resource, {})), stamp, caps)
	return snapshot


func _refresh_stamina_state_internal(save_if_changed: bool = false, emit_signals: bool = false, caps_override: Dictionary = {}) -> Dictionary:
	var stamp := _stamina_now_unix()
	var caps := caps_override if not caps_override.is_empty() else _current_stamina_caps()
	var before := _sanitize_stamina_state(player_profile.get("stamina_state", {}), stamp, caps)
	var materialized := {"schema_version": STAMINA_STATE_SCHEMA_VERSION}
	for resource_variant: Variant in STAMINA_RESOURCE_ORDER:
		var resource := str(resource_variant)
		materialized[resource] = _materialize_stamina_resource(resource, _as_dictionary(before.get(resource, {})), stamp, caps)
	var changed: bool = player_profile.get("stamina_state", {}) != materialized
	player_profile["stamina_state"] = materialized
	if changed and save_if_changed:
		save_game()
	if changed and emit_signals:
		stamina_state_changed.emit()
		player_profile_changed.emit()
	return {
		"changed": changed,
		"snapshot": _build_stamina_snapshot(materialized, stamp, caps),
	}


func _apply_level_based_stamina_caps(old_level: int, new_level: int) -> Dictionary:
	var stamp := _stamina_now_unix()
	var safe_old_level := maxi(old_level, 1)
	var safe_new_level := maxi(new_level, 1)
	var old_caps := _stamina_caps_for_level(safe_old_level)
	var new_caps := _stamina_caps_for_level(safe_new_level)
	_refresh_stamina_state_internal(false, false, old_caps)
	var existing_state := _sanitize_stamina_state(player_profile.get("stamina_state", {}), stamp, old_caps)
	var updated_state := {"schema_version": STAMINA_STATE_SCHEMA_VERSION}
	var fill_delta := _stamina_level_up_fill_delta_enabled()
	var restore_to_new_caps := _stamina_level_up_restore_to_new_caps_enabled()
	var changed := false
	for resource_variant: Variant in STAMINA_RESOURCE_ORDER:
		var resource := str(resource_variant)
		var entry := _sanitize_stamina_resource(resource, existing_state.get(resource, {}), stamp, old_caps)
		var old_max := maxi(_safe_int(old_caps.get(resource, entry.get("max", 1)), 1), 1)
		var new_max := maxi(_safe_int(new_caps.get(resource, old_max), old_max), 1)
		var current := clampi(_safe_int(entry.get("current", 0), 0), 0, old_max)
		var baseline := clampi(_safe_int(entry.get("baseline", current), current), 0, old_max)
		var cap_delta := new_max - old_max
		if restore_to_new_caps and cap_delta > 0:
			current = new_max
			baseline = new_max
		elif fill_delta and cap_delta > 0:
			current = clampi(current + cap_delta, 0, new_max)
			baseline = clampi(baseline + cap_delta, 0, new_max)
		else:
			current = clampi(current, 0, new_max)
			baseline = clampi(baseline, 0, new_max)
		var updated_entry := {
			"current": current,
			"max": new_max,
			"baseline": baseline,
			"last_update_unix": stamp,
		}
		updated_state[resource] = updated_entry
		if entry.get("max", old_max) != new_max or entry.get("current", current) != current or entry.get("baseline", baseline) != baseline:
			changed = true
	if player_profile.get("stamina_state", {}) != updated_state:
		changed = true
	player_profile["stamina_state"] = updated_state
	var gains := _stamina_cap_gains(old_caps, new_caps)
	return {
		"changed": changed,
		"old_level": safe_old_level,
		"new_level": safe_new_level,
		"old_caps": old_caps.duplicate(true),
		"new_caps": new_caps.duplicate(true),
		"gains": gains,
		"fill_delta": fill_delta,
		"restore_to_new_caps": restore_to_new_caps,
		"snapshot": _build_stamina_snapshot(updated_state, stamp, new_caps),
	}


func get_stamina_snapshot() -> Dictionary:
	var caps := _current_stamina_caps()
	var state := _sanitize_stamina_state(player_profile.get("stamina_state", {}), 0, caps)
	return _build_stamina_snapshot(state, 0, caps)


func refresh_stamina_state(force_save := false) -> Dictionary:
	var result := _refresh_stamina_state_internal(force_save, true)
	return _as_dictionary(result.get("snapshot", {})).duplicate(true)


func can_spend_stamina(resource_id: String, amount: int) -> Dictionary:
	var resource := _normalize_stamina_resource_id(resource_id)
	if resource == "":
		return {"ok": false, "error": "invalid_resource", "body": "Unknown stamina resource."}
	var cost := maxi(amount, 0)
	var snapshot := get_stamina_snapshot()
	var resource_snapshot := _as_dictionary(snapshot.get(resource, {}))
	var current := maxi(_safe_int(resource_snapshot.get("current", 0), 0), 0)
	var max_value := maxi(_safe_int(resource_snapshot.get("max", 1), 1), 1)
	var ok := cost <= 0 or current >= cost
	return {
		"ok": ok,
		"resource_id": resource,
		"amount": cost,
		"current": current,
		"max": max_value,
		"label": _stamina_resource_label(resource),
		"error": "" if ok else "not_enough_stamina",
		"body": "" if ok else "Need %s %d. Current %d/%d." % [_stamina_resource_label(resource), cost, current, max_value],
		"snapshot": resource_snapshot,
	}


func _write_stamina_resource(resource_id: String, current_value: int, now_unix: int) -> Dictionary:
	var resource := _normalize_stamina_resource_id(resource_id)
	var caps := _current_stamina_caps()
	var state := _sanitize_stamina_state(player_profile.get("stamina_state", {}), now_unix, caps)
	var entry := _sanitize_stamina_resource(resource, state.get(resource, {}), now_unix, caps)
	var max_value := maxi(_safe_int(entry.get("max", 1), 1), 1)
	var current := clampi(current_value, 0, max_value)
	entry["current"] = current
	entry["baseline"] = current
	entry["last_update_unix"] = now_unix
	state[resource] = entry
	player_profile["stamina_state"] = state
	return _stamina_resource_snapshot(resource, entry, now_unix, caps)


func spend_stamina(resource_id: String, amount: int, context := {}) -> Dictionary:
	var resource := _normalize_stamina_resource_id(resource_id)
	if resource == "":
		return {"ok": false, "error": "invalid_resource", "body": "Unknown stamina resource."}
	var cost := maxi(amount, 0)
	var check := can_spend_stamina(resource, cost)
	if not _safe_bool(check.get("ok", false)):
		return check
	if cost <= 0:
		check["spent"] = 0
		return check
	var now_unix := _stamina_now_unix()
	_refresh_stamina_state_internal(false, false)
	var refreshed_check := can_spend_stamina(resource, cost)
	if not _safe_bool(refreshed_check.get("ok", false)):
		return refreshed_check
	var current := maxi(_safe_int(refreshed_check.get("current", 0), 0), 0)
	var snapshot := _write_stamina_resource(resource, current - cost, now_unix)
	save_game()
	stamina_state_changed.emit()
	player_profile_changed.emit()
	return {
		"ok": true,
		"resource_id": resource,
		"amount": cost,
		"spent": cost,
		"context": _as_dictionary(context).duplicate(true),
		"current": _safe_int(snapshot.get("current", 0), 0),
		"max": _safe_int(snapshot.get("max", 1), 1),
		"label": _stamina_resource_label(resource),
		"snapshot": snapshot,
	}


func refund_stamina(resource_id: String, amount: int, context := {}) -> Dictionary:
	var resource := _normalize_stamina_resource_id(resource_id)
	if resource == "":
		return {"ok": false, "error": "invalid_resource", "body": "Unknown stamina resource."}
	var refund_amount := maxi(amount, 0)
	var now_unix := _stamina_now_unix()
	_refresh_stamina_state_internal(false, false)
	var snapshot := get_stamina_snapshot()
	var resource_snapshot := _as_dictionary(snapshot.get(resource, {}))
	var current := maxi(_safe_int(resource_snapshot.get("current", 0), 0), 0)
	var max_value := maxi(_safe_int(resource_snapshot.get("max", 1), 1), 1)
	var updated_snapshot := _write_stamina_resource(resource, mini(current + refund_amount, max_value), now_unix)
	save_game()
	stamina_state_changed.emit()
	player_profile_changed.emit()
	return {
		"ok": true,
		"resource_id": resource,
		"amount": refund_amount,
		"context": _as_dictionary(context).duplicate(true),
		"current": _safe_int(updated_snapshot.get("current", 0), 0),
		"max": _safe_int(updated_snapshot.get("max", 1), 1),
		"label": _stamina_resource_label(resource),
		"snapshot": updated_snapshot,
	}


func _stamina_refill_items_for_resource(resource_id: String) -> Array:
	var resource := _normalize_stamina_resource_id(resource_id)
	var items: Array = []
	var primary := str(STAMINA_REFILL_ITEM_BY_RESOURCE.get(resource, "")).strip_edges()
	if primary != "":
		items.append(primary)
	for item_key_variant in STAMINA_RESOURCE_BY_REFILL_ITEM.keys():
		var item_key := str(item_key_variant)
		if str(STAMINA_RESOURCE_BY_REFILL_ITEM.get(item_key_variant, "")) == resource and not items.has(item_key):
			items.append(item_key)
	return items


func refill_stamina(resource_id: String, item_key: String) -> Dictionary:
	var resource := _normalize_stamina_resource_id(resource_id)
	if resource == "":
		return {"ok": false, "error": "invalid_resource", "title": "STAMINA", "body": "Unknown stamina resource."}
	var key := item_key.strip_edges()
	var refill_items := _stamina_refill_items_for_resource(resource)
	var expected_key := str(refill_items.front()) if not refill_items.is_empty() else ""
	if key == "":
		key = expected_key
	if not refill_items.has(key):
		return {"ok": false, "error": "invalid_refill_item", "title": "STAMINA", "body": "%s cannot refill %s." % [key.replace("_", " ").capitalize(), _stamina_resource_label(resource)]}
	_refresh_stamina_state_internal(false, false)
	var snapshot := get_stamina_snapshot()
	var resource_snapshot := _as_dictionary(snapshot.get(resource, {}))
	var current := maxi(_safe_int(resource_snapshot.get("current", 0), 0), 0)
	var max_value := maxi(_safe_int(resource_snapshot.get("max", 1), 1), 1)
	var item_count := maxi(_safe_int(player_profile.get(key, 0), 0), 0)
	var label := _stamina_resource_label(resource)
	if current >= max_value:
		return {"ok": false, "error": "full", "title": "STAMINA", "body": "%s is already full." % label, "current": current, "max": max_value}
	if item_count <= 0:
		return {"ok": false, "error": "no_item", "title": "STAMINA", "body": "No %s available." % key.replace("_", " ").capitalize(), "current": current, "max": max_value}
	var now_unix := _stamina_now_unix()
	player_profile[key] = item_count - 1
	var updated_snapshot := _write_stamina_resource(resource, max_value, now_unix)
	save_game()
	stamina_state_changed.emit()
	player_profile_changed.emit()
	return {
		"ok": true,
		"title": "STAMINA",
		"flash_text": "%s FULL" % label.to_upper(),
		"body": "%s refilled to %d/%d. %s remaining x%d." % [label, max_value, max_value, key.replace("_", " ").capitalize(), int(player_profile.get(key, 0))],
		"resource_id": resource,
		"item_key": key,
		"remaining": int(player_profile.get(key, 0)),
		"current": _safe_int(updated_snapshot.get("current", max_value), max_value),
		"max": max_value,
		"snapshot": updated_snapshot,
	}


func _profile_counter_count(profile_key: String) -> int:
	return maxi(_safe_int(player_profile.get(profile_key, 0), 0), 0)


func _profile_counter_snapshot_entry(profile_key: String, label: String = "") -> Dictionary:
	var key := _canonical_profile_counter_key(profile_key)
	var title := label.strip_edges()
	if title == "":
		title = str(DEBUG_TOOLS_COUNTER_LABELS.get(key, key.replace("_", " ").capitalize()))
	return {
		"profile_key": key,
		"label": title,
		"count": _profile_counter_count(key),
	}


func get_battle_consumables_snapshot() -> Dictionary:
	var entries: Array = []
	var counts: Dictionary = {}
	for key_variant in OG_BATTLE_CONSUMABLE_KEYS:
		var key := str(key_variant)
		var count := _profile_counter_count(key)
		counts[key] = count
		entries.append({
			"profile_key": key,
			"label": str(OG_BATTLE_CONSUMABLE_LABELS.get(key, key.replace("_", " ").capitalize())),
			"count": count,
		})
	return {"entries": entries, "counts": counts}


func get_stone_model_snapshot() -> Dictionary:
	var inventory := _sanitize_numeric_array(player_profile.get("legend_inventory", []), 12, 0, 0)
	var slots := _sanitize_numeric_array(player_profile.get("legend_slots", []), 4, 0, 0)
	return {
		"spirit_stone": _profile_counter_count("spirit_stone"),
		"stone": inventory.duplicate(true),
		"inventory": inventory.duplicate(true),
		"slots": slots.duplicate(true),
		"selected_stone": clampi(_safe_int(player_profile.get("legend_selected_stone", 1), 1), 1, 12),
		"mix_stones": {
			"red": _profile_counter_count("mix_stone_red"),
			"blue": _profile_counter_count("mix_stone_blue"),
			"green": _profile_counter_count("mix_stone_green"),
			"yellow": _profile_counter_count("mix_stone_yellow"),
		},
	}


func get_inventory_snapshot() -> Dictionary:
	refresh_time_gated_profile_state(true, false)
	var groups: Array = []
	var group_defs := [
		{"id": "currencies", "title": "Currencies", "items": [["gold", "Gold"], ["gems", "Gems"], ["friend_point", "Friend Point"], ["battle_coin", "Battle Coin"], ["heart", "Heart"]]},
		{"id": "tickets", "title": "Tickets", "items": [["gold_ticket", "Gold Ticket"], ["platinum_ticket", "Platinum Ticket"], ["silver_ticket", "Silver Ticket"], ["attendance_tickets", "Attendance Ticket"], ["item_ticket", "Item Ticket"], ["devil_ticket", "Devil Ticket"], ["devil_ticket_2", "Devil Ticket 2"], ["devil_ticket_3", "Devil Ticket 3"], ["devil_free_ticket", "Devil Free Ticket"]]},
		{"id": "boxes_keys", "title": "Boxes / Keys", "items": [["random_box", "Random Box"], ["super_random_box", "Super Random Box"]]},
		{"id": "envelopes", "title": "Envelopes", "items": [["hellgate_envelope", "Hellgate Envelope"], ["ranking_envelope", "Ranking Envelope"]]},
		{"id": "stones", "title": "Mix Stones", "items": [["mix_stone_red", "Mix Stone Red"], ["mix_stone_blue", "Mix Stone Blue"], ["mix_stone_green", "Mix Stone Green"], ["mix_stone_yellow", "Mix Stone Yellow"]]},
		{"id": "lockers", "title": "Lockers", "items": [["locker", "Locker"], ["locker_1", "Locker 1"], ["locker_2", "Locker 2"], ["locker_3", "Locker 3"]]},
		{"id": "refills", "title": "Refill Items", "items": [["wine", "Wine"], ["stamina_potion", "Stamina Potion"], ["battle_wine", "Battle Wine"], ["hell_wine", "Hell Wine"]]},
		{"id": "battle_items", "title": "Battle Consumables", "items": [["item_emergency_portion", "Emergency Portion"], ["item_increase_turn", "Increase Turn"], ["item_skill_block", "Skill Block"]]},
	]
	var counters: Dictionary = {}
	for group_variant in group_defs:
		var group := _as_dictionary(group_variant)
		var entries: Array = []
		for item_variant in group.get("items", []):
			if item_variant is not Array:
				continue
			var item := item_variant as Array
			if item.size() < 2:
				continue
			var entry := _profile_counter_snapshot_entry(str(item[0]), str(item[1]))
			entries.append(entry)
			counters[str(entry.get("profile_key", ""))] = entry.get("count", 0)
		groups.append({
			"id": str(group.get("id", "")),
			"title": str(group.get("title", "")),
			"entries": entries,
		})
	var keys := _sanitize_numeric_array(player_profile.get("super_random_keys", []), 6, 0, 0)
	var key_entries: Array = []
	var total_super_keys := 0
	for index in range(keys.size()):
		var count := maxi(_safe_int(keys[index], 0), 0)
		total_super_keys += count
		key_entries.append({
			"profile_key": "super_random_keys",
			"key_index": index,
			"label": "Super Key %d" % (index + 1),
			"count": count,
		})
	counters["super_random_keys_total"] = total_super_keys
	return {
		"groups": groups,
		"counters": counters,
		"super_random_keys": key_entries,
		"battle_consumables": get_battle_consumables_snapshot(),
		"stone_model": get_stone_model_snapshot(),
		"stamina": get_stamina_snapshot(),
	}


func _collect_economy_profile_keys(value: Variant, path: String, found: Dictionary) -> void:
	if value is Dictionary:
		var dict := value as Dictionary
		if dict.has("profile_key"):
			var raw_key := str(dict.get("profile_key", "")).strip_edges()
			if raw_key != "":
				if not found.has(raw_key):
					found[raw_key] = []
				var paths := found[raw_key] as Array
				paths.append(path)
				found[raw_key] = paths
		for child_key_variant in dict.keys():
			_collect_economy_profile_keys(dict[child_key_variant], "%s.%s" % [path, str(child_key_variant)], found)
	elif value is Array:
		var array := value as Array
		for index in range(array.size()):
			_collect_economy_profile_keys(array[index], "%s[%d]" % [path, index], found)


func audit_economy_profile_keys() -> Dictionary:
	var found: Dictionary = {}
	_collect_economy_profile_keys(EconomyBalanceScript.get_data(), "economy_balance", found)
	var missing: Array = []
	var mapped: Dictionary = {}
	for raw_key_variant in found.keys():
		var raw_key := str(raw_key_variant)
		var canonical_key := _canonical_profile_counter_key(raw_key)
		mapped[raw_key] = canonical_key
		if _super_random_key_index_for_profile_key(canonical_key) >= 0:
			continue
		if DEFAULT_PLAYER_PROFILE.has(canonical_key) or player_profile.has(canonical_key):
			continue
		missing.append({"profile_key": raw_key, "canonical_key": canonical_key, "paths": (found[raw_key] as Array).duplicate(true)})
	return {
		"ok": missing.is_empty(),
		"found_count": found.size(),
		"mapped": mapped,
		"missing": missing,
	}


func charge_gauge_from_heart(resource_id: String) -> Dictionary:
	var resource := _normalize_stamina_resource_id(resource_id)
	if not ["battle", "hell"].has(resource):
		return {"ok": false, "error": "invalid_resource", "title": "HEART", "body": "Hearts can charge Battle Gauge or Hell Gauge."}
	_refresh_stamina_state_internal(false, false)
	var snapshot := get_stamina_snapshot()
	var resource_snapshot := _as_dictionary(snapshot.get(resource, {}))
	var current := maxi(_safe_int(resource_snapshot.get("current", 0), 0), 0)
	var max_value := maxi(_safe_int(resource_snapshot.get("max", 1), 1), 1)
	var label := _stamina_resource_label(resource)
	if current >= max_value:
		return {"ok": false, "error": "full", "title": "HEART", "body": "%s is already full." % label, "current": current, "max": max_value}
	var hearts := _profile_counter_count("heart")
	if hearts <= 0:
		return {"ok": false, "error": "no_item", "title": "HEART", "body": "No Hearts available.", "current": current, "max": max_value}
	player_profile["heart"] = hearts - 1
	var updated_snapshot := _write_stamina_resource(resource, current + 1, _stamina_now_unix())
	save_game()
	stamina_state_changed.emit()
	player_profile_changed.emit()
	return {
		"ok": true,
		"title": "HEART",
		"body": "%s charged to %d/%d. Hearts remaining x%d." % [label, _safe_int(updated_snapshot.get("current", current + 1), current + 1), max_value, _profile_counter_count("heart")],
		"resource_id": resource,
		"current": _safe_int(updated_snapshot.get("current", current + 1), current + 1),
		"max": max_value,
		"remaining": _profile_counter_count("heart"),
		"snapshot": updated_snapshot,
	}


func try_consume_battle_item(item_key: String, context: Dictionary = {}) -> Dictionary:
	var key := _canonical_profile_counter_key(item_key)
	if not OG_BATTLE_CONSUMABLE_KEYS.has(key):
		return {"ok": false, "error": "invalid_item", "title": "BATTLE ITEM", "body": "Unknown battle item."}
	var count := _profile_counter_count(key)
	if count <= 0:
		return {"ok": false, "error": "no_item", "title": "BATTLE ITEM", "body": "No %s available." % str(OG_BATTLE_CONSUMABLE_LABELS.get(key, key.replace("_", " ").capitalize()))}
	player_profile[key] = count - 1
	save_game()
	player_profile_changed.emit()
	return {
		"ok": true,
		"profile_key": key,
		"label": str(OG_BATTLE_CONSUMABLE_LABELS.get(key, key.replace("_", " ").capitalize())),
		"remaining": _profile_counter_count(key),
		"context": context.duplicate(true),
	}


func open_inventory_envelope(kind: String) -> Dictionary:
	var normalized := kind.strip_edges().to_lower()
	var envelope_key := str(INVENTORY_ENVELOPE_KEYS.get(normalized, ""))
	if envelope_key == "":
		envelope_key = _canonical_profile_counter_key(kind)
	if not ["hellgate_envelope", "ranking_envelope"].has(envelope_key):
		return {"ok": false, "error": "invalid_envelope", "title": "ENVELOPE", "body": "Unknown envelope."}
	var count := _profile_counter_count(envelope_key)
	var title := "HELLGATE ENVELOPE" if envelope_key == "hellgate_envelope" else "RANKING ENVELOPE"
	if count <= 0:
		return {"ok": false, "error": "no_item", "title": title, "body": "No %s available." % title.capitalize()}
	var reward_rows: Array = INVENTORY_ENVELOPE_REWARD_ROWS.get(envelope_key, [])
	if reward_rows.is_empty():
		return {"ok": false, "error": "missing_rewards", "title": title, "body": "No rewards configured for this envelope."}
	player_profile[envelope_key] = count - 1
	var grants := _apply_reward_rows(reward_rows)
	if grants.is_empty():
		player_profile[envelope_key] = count
		return {"ok": false, "error": "empty_rewards", "title": title, "body": "Could not open this envelope."}
	save_game()
	player_profile_changed.emit()
	_emit_reward_side_effects(grants)
	return {
		"ok": true,
		"title": title,
		"body": _reward_grant_summary_compact(grants),
		"profile_key": envelope_key,
		"remaining": _profile_counter_count(envelope_key),
		"grants": grants,
	}


func enter_devil_castle(diff_index: int) -> Dictionary:
	var index := clampi(diff_index, 0, DEVIL_CASTLE_TICKET_COSTS.size() - 1)
	var cost_def := _as_dictionary(DEVIL_CASTLE_TICKET_COSTS[index])
	var profile_key := str(cost_def.get("profile_key", ""))
	var cost := maxi(_safe_int(cost_def.get("cost", 1), 1), 1)
	var label := str(cost_def.get("label", profile_key.replace("_", " ").capitalize()))
	var owned := _profile_counter_count(profile_key)
	if owned < cost:
		return {
			"ok": false,
			"error": "not_enough_ticket",
			"title": "DEVIL CASTLE",
			"body": "Need %s x%d. Current x%d." % [label, cost, owned],
			"diff_index": index,
			"profile_key": profile_key,
			"cost": cost,
			"owned": owned,
		}
	player_profile[profile_key] = owned - cost
	save_game()
	player_profile_changed.emit()
	register_system_event("devil_castle_enter", 1, {"diff_index": index, "profile_key": profile_key, "cost": cost})
	return {
		"ok": true,
		"title": "DEVIL CASTLE",
		"body": "%s x%d spent. Remaining x%d." % [label, cost, _profile_counter_count(profile_key)],
		"diff_index": index,
		"profile_key": profile_key,
		"cost": cost,
		"remaining": _profile_counter_count(profile_key),
	}


func prepare_quest_battle_entry(context: Dictionary, stage_number: int) -> Dictionary:
	var land_id := str(context.get("land_id", "")).strip_edges()
	var location_number := _safe_int(context.get("location_number", 0), 0)
	var dungeon_index := _safe_int(context.get("dungeon_index", 0), 0)
	var battle_config := QuestCampaignCatalogScript.build_battle_config(land_id, location_number, dungeon_index, stage_number)
	if battle_config.is_empty():
		return {"ok": false, "error": "config", "title": "QUEST", "body": "Could not build battle config for that stage."}
	var entry_cost := _as_dictionary(battle_config.get("entry_cost", {}))
	var cost := maxi(_safe_int(entry_cost.get("amount", battle_config.get("stamina_cost", 0)), 0), 0)
	var spend_result := spend_stamina("quest", cost, {
		"mode": "quest",
		"land_id": land_id,
		"location_number": location_number,
		"dungeon_index": dungeon_index,
		"stage_number": stage_number,
	})
	if not _safe_bool(spend_result.get("ok", false)):
		var body := str(spend_result.get("body", "Not enough EN."))
		return {
			"ok": false,
			"error": str(spend_result.get("error", "not_enough_stamina")),
			"title": "QUEST",
			"body": body,
			"spend": spend_result,
		}
	battle_config["entry_cost_spent"] = true
	battle_config["entry_cost_result"] = spend_result.duplicate(true)
	return {
		"ok": true,
		"battle_config": battle_config,
		"spend": spend_result,
	}


func get_daily_key_cap() -> int:
	refresh_time_gated_profile_state(true, false)
	return max(int(player_profile.get("daily_key_cap", DEFAULT_DAILY_KEY_CAP)), 1)


func get_daily_key_count() -> int:
	refresh_time_gated_profile_state(true, false)
	return max(int(player_profile.get("daily_key", get_daily_key_cap())), 0)


func get_daily_key_state_snapshot() -> Dictionary:
	refresh_time_gated_profile_state(true, false)
	return {
		"count": get_daily_key_count(),
		"cap": get_daily_key_cap(),
		"reset_hour": _daily_profile_reset_hour(),
		"reset_stamp": str(player_profile.get("daily_key_last_reset_stamp", "")),
	}


func get_gem_budget_snapshot() -> Dictionary:
	refresh_time_gated_profile_state(true, false)
	var snapshot: Dictionary = EconomyBalanceScript.gem_budget_snapshot()
	snapshot["daily_reset_stamp"] = get_local_daily_reset_stamp(_daily_profile_reset_hour())
	snapshot["weekly_reset_stamp"] = get_local_weekly_reset_stamp(_weekly_profile_reset_iso_weekday(), _weekly_profile_reset_hour())
	snapshot["shop_daily_bonus_claimed"] = _safe_bool(player_profile.get("shop_free_claimed", false))
	snapshot["guild_weekly_reward_claimed"] = _safe_bool(_as_dictionary(guild_state.get("war", {})).get("reward_claimed", false))
	snapshot["daily_mission_claim_all_done"] = _safe_bool(_sanitize_daily_mission_state(player_profile.get("daily_mission_state", {})).get("completion_claimed", false))
	snapshot["battle_daily_reward_claimed"] = _safe_bool(_sanitize_battle_reward_state(player_profile.get("battle_reward_state", {})).get("daily_claimed", false))
	snapshot["battle_weekly_reward_claimed"] = _safe_bool(_sanitize_battle_reward_state(player_profile.get("battle_reward_state", {})).get("weekly_claimed", false))
	snapshot["hellgate_daily_reward_claimed"] = _safe_bool(_sanitize_hellgate_reward_state(player_profile.get("hellgate_reward_state", {})).get("daily_claimed", false))
	snapshot["hellgate_weekly_reward_claimed"] = _safe_bool(_sanitize_hellgate_reward_state(player_profile.get("hellgate_reward_state", {})).get("weekly_claimed", false))
	return snapshot


func grant_daily_keys(amount: int, clamp_to_cap: bool = false) -> int:
	var grant_amount: int = max(amount, 0)
	refresh_time_gated_profile_state(false, false)
	var current_keys: int = max(int(player_profile.get("daily_key", get_daily_key_cap())), 0)
	var updated_keys: int = current_keys + grant_amount
	if clamp_to_cap:
		updated_keys = min(updated_keys, get_daily_key_cap())
	if updated_keys == current_keys:
		return current_keys
	player_profile["daily_key"] = updated_keys
	save_game()
	player_profile_changed.emit()
	return updated_keys


func consume_daily_keys(amount: int = 1) -> bool:
	var cost: int = max(amount, 0)
	if cost <= 0:
		return true
	refresh_time_gated_profile_state(false, false)
	var current_keys: int = max(int(player_profile.get("daily_key", get_daily_key_cap())), 0)
	if current_keys < cost:
		return false
	player_profile["daily_key"] = current_keys - cost
	save_game()
	player_profile_changed.emit()
	return true


func get_daily_dungeon_snapshot() -> Dictionary:
	refresh_time_gated_profile_state(true, false)
	var dungeon_state := _sanitize_daily_dungeon_state(player_profile.get("daily_dungeon_state", {}))
	player_profile["daily_dungeon_state"] = dungeon_state
	var selected_route_id := str(dungeon_state.get("selected_route_id", _daily_dungeon_default_route_id()))
	var selected_tier := maxi(_safe_int(dungeon_state.get("selected_tier", 1), 1), 1)
	var routes_out: Array = []
	var selected_route: Dictionary = {}
	for route_variant: Variant in _daily_dungeon_route_definitions():
		var route := _as_dictionary(route_variant).duplicate(true)
		var route_id := str(route.get("id", "")).strip_edges()
		if route_id == "":
			continue
		var route_state := _as_dictionary(_as_dictionary(dungeon_state.get("routes", {})).get(route_id, _new_daily_dungeon_route_state()))
		var best_tier := maxi(_safe_int(route_state.get("best_tier", 0), 0), 0)
		var mastery_xp := maxi(_safe_int(route_state.get("mastery_xp", 0), 0), 0)
		var mastery_level := _daily_dungeon_mastery_level_for_xp(mastery_xp)
		route["state"] = route_state.duplicate(true)
		route["best_tier"] = best_tier
		route["max_unlocked_tier"] = best_tier + 1
		route["mastery_xp"] = mastery_xp
		route["mastery_level"] = mastery_level
		route["mastery_next_xp"] = _daily_dungeon_mastery_next_xp(mastery_level)
		route["reward_preview"] = _reward_rows_preview(route.get("reward_rows", []))
		route["boost_reward_preview"] = _reward_rows_preview(route.get("boost_reward_rows", []))
		route["selected"] = route_id == selected_route_id
		routes_out.append(route)
		if route_id == selected_route_id:
			selected_route = route.duplicate(true)
	if selected_route.is_empty() and not routes_out.is_empty():
		selected_route = _as_dictionary(routes_out[0]).duplicate(true)
		selected_route_id = str(selected_route.get("id", selected_route_id))
	var selected_route_state := _as_dictionary(selected_route.get("state", _new_daily_dungeon_route_state()))
	var selected_max_tier := maxi(_safe_int(selected_route.get("max_unlocked_tier", 1), 1), 1)
	selected_tier = clampi(selected_tier, 1, selected_max_tier)
	var keys := get_daily_key_count()
	var party_payload := get_active_party_battle_payload()
	return {
		"title": str(_daily_dungeon_config().get("title", "DAILY DUNGEON")),
		"reset_hint": str(_daily_dungeon_config().get("reset_hint", "Daily Keys refresh at reset. Route mastery never resets.")),
		"seconds_until_reset": get_seconds_until_next_local_reset(_daily_profile_reset_hour()),
		"daily_key_count": keys,
		"daily_key_cap": get_daily_key_cap(),
		"selected_route_id": selected_route_id,
		"selected_tier": selected_tier,
		"selected_route": selected_route,
		"selected_route_state": selected_route_state,
		"boost_enabled": _safe_bool(dungeon_state.get("boost_enabled", true)) and keys > 0,
		"boost_available": keys > 0,
		"daily_clears": maxi(_safe_int(dungeon_state.get("daily_clears", 0), 0), 0),
		"daily_boosts_used": maxi(_safe_int(dungeon_state.get("daily_boosts_used", 0), 0), 0),
		"routes": routes_out,
		"party_payload": party_payload.duplicate(true),
		"party_power": _party_power_from_battle_payload(party_payload),
	}


func set_daily_dungeon_selection(route_id: String, tier: int, boost_enabled: bool) -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	var dungeon_state := _sanitize_daily_dungeon_state(player_profile.get("daily_dungeon_state", {}))
	var target_route_id := route_id.strip_edges()
	if _daily_dungeon_route_definition(target_route_id).is_empty():
		target_route_id = str(dungeon_state.get("selected_route_id", _daily_dungeon_default_route_id()))
	var route_state := _as_dictionary(_as_dictionary(dungeon_state.get("routes", {})).get(target_route_id, _new_daily_dungeon_route_state()))
	var max_unlocked_tier := maxi(_safe_int(route_state.get("best_tier", 0), 0) + 1, 1)
	dungeon_state["selected_route_id"] = target_route_id
	dungeon_state["selected_tier"] = clampi(tier, 1, max_unlocked_tier)
	dungeon_state["boost_enabled"] = boost_enabled and get_daily_key_count() > 0
	player_profile["daily_dungeon_state"] = dungeon_state
	save_game()
	player_profile_changed.emit()
	return get_daily_dungeon_snapshot()


func start_daily_dungeon_run(route_id: String, tier: int, boost_enabled: bool) -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	var dungeon_state := _sanitize_daily_dungeon_state(player_profile.get("daily_dungeon_state", {}))
	var target_route_id := route_id.strip_edges()
	if _daily_dungeon_route_definition(target_route_id).is_empty():
		target_route_id = str(dungeon_state.get("selected_route_id", _daily_dungeon_default_route_id()))
	var route_state := _as_dictionary(_as_dictionary(dungeon_state.get("routes", {})).get(target_route_id, _new_daily_dungeon_route_state()))
	var max_unlocked_tier := maxi(_safe_int(route_state.get("best_tier", 0), 0) + 1, 1)
	var target_tier := clampi(tier, 1, max_unlocked_tier)
	var boost_active := false
	if boost_enabled and get_daily_key_count() > 0:
		boost_active = consume_daily_keys(1)
	dungeon_state = _sanitize_daily_dungeon_state(player_profile.get("daily_dungeon_state", {}))
	var routes := _as_dictionary(dungeon_state.get("routes", {}))
	route_state = _as_dictionary(routes.get(target_route_id, _new_daily_dungeon_route_state()))
	dungeon_state["selected_route_id"] = target_route_id
	dungeon_state["selected_tier"] = target_tier
	dungeon_state["boost_enabled"] = boost_active
	if boost_active:
		dungeon_state["daily_boosts_used"] = maxi(_safe_int(dungeon_state.get("daily_boosts_used", 0), 0), 0) + 1
		route_state["daily_boosts_used"] = maxi(_safe_int(route_state.get("daily_boosts_used", 0), 0), 0) + 1
		routes[target_route_id] = route_state
		dungeon_state["routes"] = routes
	player_profile["daily_dungeon_state"] = dungeon_state
	save_game()
	player_profile_changed.emit()
	return build_daily_dungeon_battle_config(target_route_id, target_tier, boost_active)


func build_daily_dungeon_battle_config(route_id: String, tier: int, boost_active: bool = false) -> Dictionary:
	var route := _daily_dungeon_route_definition(route_id)
	if route.is_empty():
		route = _daily_dungeon_route_definition(_daily_dungeon_default_route_id())
	if route.is_empty():
		return {}
	var safe_tier := maxi(tier, 1)
	var base_exp := maxi(_safe_int(route.get("base_exp", 100), 100), 0)
	var base_gold := maxi(_safe_int(route.get("base_gold", 1200), 1200), 0)
	var exp_step := maxi(_safe_int(route.get("tier_exp_step", 20), 20), 0)
	var gold_step := maxi(_safe_int(route.get("tier_gold_step", 200), 200), 0)
	var exp_reward := base_exp + (safe_tier - 1) * exp_step
	var gold_reward := base_gold + (safe_tier - 1) * gold_step
	if boost_active:
		var multiplier := maxf(float(_daily_dungeon_config().get("boost_reward_multiplier", 1.25)), 1.0)
		exp_reward = maxi(int(round(float(exp_reward) * multiplier)), exp_reward)
		gold_reward = maxi(int(round(float(gold_reward) * multiplier)), gold_reward)
	var route_id_clean := str(route.get("id", route_id)).strip_edges()
	return {
		"background_path": str(route.get("background_path", "res://ref/sprites/puzzle_bg_1.png")),
		"return_scene_path": "res://scenes/MainMenuIDAReconstruction.tscn",
		"return_context": {"screen": "daily"},
		"mode_tag": "daily_dungeon",
		"mode_route_id": route_id_clean,
		"mode_tier": safe_tier,
		"mode_boost_active": boost_active,
		"daily_dungeon": {
			"route_id": route_id_clean,
			"route_title": str(route.get("title", "Daily Route")),
			"short_title": str(route.get("short_title", route.get("title", "DAILY"))),
			"tier": safe_tier,
			"boost_active": boost_active,
			"mastery_xp_preview": _daily_dungeon_mastery_xp_for_clear(safe_tier, false, boost_active),
			"perfect_mastery_xp_preview": _daily_dungeon_mastery_xp_for_clear(safe_tier, true, boost_active),
		},
		"rewards": {
			"exp": exp_reward,
			"gold": gold_reward,
			"repeatable_rows": _sanitize_reward_row_array(route.get("reward_rows", [])),
		},
		"party_payload": get_active_party_battle_payload(),
		"boss_stage_index": 1 if _daily_dungeon_uses_boss_stage(route_id_clean, safe_tier) else 0,
		"stages": _daily_dungeon_scaled_stages(route, safe_tier),
		"stage_layouts": _daily_dungeon_stage_layouts(route_id_clean, safe_tier),
	}


func commit_daily_dungeon_victory(battle_config: Dictionary, perfect_clear: bool = false) -> Dictionary:
	if str(battle_config.get("mode_tag", "")).strip_edges().to_lower() != "daily_dungeon":
		return {}
	var metadata := _as_dictionary(battle_config.get("daily_dungeon", {}))
	var route_id := str(metadata.get("route_id", battle_config.get("mode_route_id", ""))).strip_edges()
	var route := _daily_dungeon_route_definition(route_id)
	if route.is_empty():
		return {}
	var tier := maxi(_safe_int(metadata.get("tier", battle_config.get("mode_tier", 1)), 1), 1)
	var boost_active := _safe_bool(metadata.get("boost_active", battle_config.get("mode_boost_active", false)))
	refresh_time_gated_profile_state(false, false)
	var dungeon_state := _sanitize_daily_dungeon_state(player_profile.get("daily_dungeon_state", {}))
	var routes := _as_dictionary(dungeon_state.get("routes", {}))
	var route_state := _as_dictionary(routes.get(route_id, _new_daily_dungeon_route_state()))
	var previous_mastery_level := _daily_dungeon_mastery_level_for_xp(_safe_int(route_state.get("mastery_xp", 0), 0))
	var mastery_xp_gain := _daily_dungeon_mastery_xp_for_clear(tier, perfect_clear, boost_active)
	route_state["best_tier"] = maxi(_safe_int(route_state.get("best_tier", 0), 0), tier)
	route_state["mastery_xp"] = maxi(_safe_int(route_state.get("mastery_xp", 0), 0), 0) + mastery_xp_gain
	route_state["mastery_level"] = _daily_dungeon_mastery_level_for_xp(_safe_int(route_state.get("mastery_xp", 0), 0))
	route_state["total_clears"] = maxi(_safe_int(route_state.get("total_clears", 0), 0), 0) + 1
	route_state["daily_clears"] = maxi(_safe_int(route_state.get("daily_clears", 0), 0), 0) + 1
	route_state["current_streak"] = maxi(_safe_int(route_state.get("current_streak", 0), 0), 0) + 1
	route_state["best_streak"] = maxi(_safe_int(route_state.get("best_streak", 0), 0), _safe_int(route_state.get("current_streak", 0), 0))
	if perfect_clear:
		route_state["perfect_clears"] = maxi(_safe_int(route_state.get("perfect_clears", 0), 0), 0) + 1
	var discovered := _sanitize_daily_dungeon_reward_slots(route_state.get("discovered_reward_slots", []))
	var new_slots := _daily_dungeon_slots_revealed(route, tier, perfect_clear, boost_active, discovered)
	for slot_id: String in new_slots:
		if not discovered.has(slot_id):
			discovered.append(slot_id)
	route_state["discovered_reward_slots"] = discovered
	routes[route_id] = route_state
	dungeon_state["routes"] = routes
	dungeon_state["selected_route_id"] = route_id
	dungeon_state["selected_tier"] = maxi(_safe_int(route_state.get("best_tier", tier), tier), tier) + 1
	dungeon_state["boost_enabled"] = get_daily_key_count() > 0
	dungeon_state["daily_clears"] = maxi(_safe_int(dungeon_state.get("daily_clears", 0), 0), 0) + 1
	player_profile["daily_dungeon_state"] = dungeon_state
	var granted_rewards: Array = []
	if boost_active:
		for grant_variant: Variant in _apply_reward_rows(route.get("boost_reward_rows", [])):
			if grant_variant is Dictionary:
				granted_rewards.append((grant_variant as Dictionary).duplicate(true))
	var event_metadata := {
		"route_id": route_id,
		"tier": tier,
		"boosted": boost_active,
		"perfect_clear": perfect_clear,
	}
	register_system_event("daily_dungeon_clear", 1, event_metadata)
	if route_id == "chaos_mixed":
		register_system_event("daily_dungeon_chaos_clear", 1, event_metadata)
	register_system_event("daily_dungeon_mastery_xp", mastery_xp_gain, event_metadata)
	save_game()
	player_profile_changed.emit()
	var mastery_level := _safe_int(route_state.get("mastery_level", previous_mastery_level), previous_mastery_level)
	return {
		"route_id": route_id,
		"route_title": str(route.get("title", "Daily Route")),
		"tier": tier,
		"boosted": boost_active,
		"perfect_clear": perfect_clear,
		"mastery_xp_gain": mastery_xp_gain,
		"mastery_level": mastery_level,
		"mastery_level_up": mastery_level > previous_mastery_level,
		"new_reward_slots": new_slots,
		"granted_rewards": granted_rewards.duplicate(true),
	}


func _party_power_from_battle_payload(party_payload: Dictionary) -> int:
	var cards: Array = party_payload.get("cards", []) if party_payload.get("cards", []) is Array else []
	var has_valid_card := false
	for card_variant: Variant in cards:
		if card_variant is Dictionary and not (card_variant as Dictionary).is_empty():
			has_valid_card = true
			break
	if not has_valid_card:
		return 0
	var attacks := _as_dictionary(party_payload.get("attacks", {}))
	return maxi(_safe_int(party_payload.get("max_health", 0), 0), 0) + maxi(_safe_int(attacks.get("red", 0), 0), 0) + maxi(_safe_int(attacks.get("blue", 0), 0), 0) + maxi(_safe_int(attacks.get("green", 0), 0), 0) + maxi(_safe_int(attacks.get("yellow", 0), 0), 0)


func _daily_dungeon_mastery_xp_for_clear(tier: int, perfect_clear: bool, boost_active: bool) -> int:
	var mastery_xp := 10 + maxi(tier, 1) * 2
	if perfect_clear:
		mastery_xp += 5
	if boost_active:
		mastery_xp *= maxi(_safe_int(_daily_dungeon_config().get("boost_mastery_multiplier", 2), 2), 1)
	return mastery_xp


func _daily_dungeon_uses_boss_stage(route_id: String, tier: int) -> bool:
	return route_id == "chaos_mixed" or tier >= 4


func _daily_dungeon_scaled_stages(route: Dictionary, tier: int) -> Array:
	var safe_tier := maxi(tier, 1)
	var sprite_names: Array = route.get("enemy_sprites", []) if route.get("enemy_sprites", []) is Array else []
	while sprite_names.size() < 3:
		sprite_names.append("monster_001.png")
	var route_id := str(route.get("id", "easy_gold"))
	var base_health := maxi(_safe_int(route.get("enemy_health_base", 96), 96), 1)
	var health_step := maxi(_safe_int(route.get("enemy_health_step", 28), 28), 0)
	var base_damage := maxi(_safe_int(route.get("enemy_damage_base", 14), 14), 0)
	var damage_step := maxi(_safe_int(route.get("enemy_damage_step", 3), 3), 0)
	var health := base_health + (safe_tier - 1) * health_step
	var damage := base_damage + (safe_tier - 1) * damage_step
	var stage_one := [
		_daily_dungeon_enemy("Route Guard", health, damage, 2, str(sprite_names[0]), 1.08),
		_daily_dungeon_enemy("Route Adept", int(round(float(health) * 0.92)), damage + 2, 3, str(sprite_names[1]), 1.02),
	]
	if not _daily_dungeon_uses_boss_stage(route_id, safe_tier):
		return [stage_one]
	var boss_health := int(round(float(health) * (2.0 if route_id == "chaos_mixed" else 1.65)))
	var boss_damage := int(round(float(damage) * (1.45 if route_id == "chaos_mixed" else 1.25)))
	return [
		stage_one,
		[
			_daily_dungeon_enemy("Route Warden", boss_health, boss_damage, 2, str(sprite_names[2]), 1.22),
		],
	]


func _daily_dungeon_enemy(enemy_name: String, health: int, damage: int, timer: int, sprite_name: String, visual_scale: float) -> Dictionary:
	var cleaned_sprite := sprite_name.strip_edges()
	if cleaned_sprite == "":
		cleaned_sprite = "monster_001.png"
	var texture_path := cleaned_sprite if cleaned_sprite.begins_with("res://") else "res://ref/sprites/%s" % cleaned_sprite
	return {
		"name": enemy_name,
		"max_health": maxi(health, 1),
		"raw_health": maxi(health, 1),
		"damage": maxi(damage, 0),
		"raw_damage": maxi(damage, 0),
		"timer": maxi(timer, 1),
		"timer_reset": maxi(timer, 1),
		"texture_path": texture_path,
		"visual_scale": maxf(visual_scale, 0.1),
	}


func _daily_dungeon_stage_layouts(route_id: String, tier: int) -> Array:
	var first_layout := {
		"random_special_spawns": false,
		"beneficial_specials": ["potion", "arrow", "sword", "bomb"],
		"scripted_orb_spawns": [
			{"kind": "potion", "row": 2, "col": 2, "phase": "stage_start"},
			{"kind": "arrow", "row": 4, "col": 5, "phase": "stage_start"},
			{"kind": "potion_advanced", "row": 3, "col": 4, "phase": "after_refill"},
		],
	}
	if route_id == "normal_material":
		first_layout["scripted_orb_spawns"] = [
			{"kind": "potion", "row": 2, "col": 2, "phase": "stage_start"},
			{"kind": "sword", "row": 4, "col": 4, "phase": "stage_start"},
			{"kind": "potion_advanced", "row": 3, "col": 5, "phase": "after_refill"},
		]
	elif route_id == "expert_exp":
		first_layout["scripted_orb_spawns"] = [
			{"kind": "potion", "row": 2, "col": 3, "phase": "stage_start"},
			{"kind": "sword", "row": 4, "col": 2, "phase": "stage_start"},
			{"kind": "arrow", "row": 4, "col": 5, "phase": "after_refill"},
			{"kind": "potion_advanced", "row": 3, "col": 4, "phase": "after_refill"},
		]
	elif route_id == "chaos_mixed":
		first_layout["scripted_orb_spawns"] = [
			{"kind": "potion", "row": 2, "col": 2, "phase": "stage_start"},
			{"kind": "bomb", "row": 4, "col": 4, "phase": "stage_start"},
			{"kind": "potion_advanced", "row": 3, "col": 5, "phase": "after_refill"},
		]
	var layouts := [first_layout]
	if _daily_dungeon_uses_boss_stage(route_id, tier):
		layouts.append({
			"random_special_spawns": false,
			"beneficial_specials": ["potion", "arrow", "sword", "bomb"],
			"scripted_orb_spawns": [
				{"kind": "potion_advanced", "row": 2, "col": 3, "phase": "stage_start"},
				{"kind": "arrow", "row": 4, "col": 2, "phase": "stage_start"},
				{"kind": "sword", "row": 4, "col": 5, "phase": "after_refill"},
				{"kind": "potion_advanced", "row": 3, "col": 4, "phase": "after_refill"},
			],
		})
	return layouts


func _daily_dungeon_slots_revealed(route: Dictionary, tier: int, perfect_clear: bool, boost_active: bool, discovered: Array) -> Array:
	var slots: Array = _sanitize_daily_dungeon_reward_slots(route.get("reward_slots", []))
	var revealed: Array = []
	if not slots.is_empty() and not discovered.has(str(slots[0])):
		revealed.append(str(slots[0]))
	if boost_active and slots.size() > 1 and not discovered.has(str(slots[1])):
		revealed.append(str(slots[1]))
	if perfect_clear and slots.size() > 2 and not discovered.has(str(slots[2])):
		revealed.append(str(slots[2]))
	if str(route.get("id", "")) == "chaos_mixed" and tier >= 10 and not discovered.has("chaos_tier_10"):
		revealed.append("chaos_tier_10")
	return revealed


func load_persistent_state() -> void:
	var state_data := _load_save_data()
	var recovered_from_invalid_save := false
	if state_data.is_empty():
		recovered_from_invalid_save = FileAccess.file_exists(SAVE_DATA_PATH) or FileAccess.file_exists(SAVE_BACKUP_PATH)
		state_data = _load_starter_state()
		_apply_save_metadata({}, 0)
	var time_state_changed := _apply_state_data(state_data)
	var has_active_save := FileAccess.file_exists(SAVE_DATA_PATH)
	if not has_active_save or recovered_from_invalid_save:
		save_game()
	elif _loaded_save_needs_resave:
		if not _safe_bool(get_meta(TEST_DISABLE_SAVE_META, false)):
			var repair_result := compact_and_repair_save()
			if not _safe_bool(repair_result.get("ok", false)):
				push_warning("Loaded save needed compact repair, but rewrite failed: %s." % str(repair_result.get("error", "unknown")))
	elif time_state_changed:
		save_game()
	player_profile_changed.emit()
	party_changed.emit()


func _apply_fresh_account_export_reset_if_needed() -> void:
	if not OS.has_feature(FRESH_ACCOUNT_EXPORT_FEATURE):
		return
	if FileAccess.file_exists(FRESH_ACCOUNT_EXPORT_MARKER_PATH):
		return
	for path in [SAVE_DATA_PATH, SAVE_BACKUP_PATH, SAVE_IMPORT_PATH, SAVE_QUICK_EXPORT_PATH, ONLINE_SOCIAL_AUTH_PATH, ONLINE_SOCIAL_AUTH_BACKUP_PATH, ONLINE_SOCIAL_CACHE_PATH]:
		_remove_persist_file_if_exists(path)
	_write_fresh_account_export_marker()


func _online_sidecar_persistence_disabled() -> bool:
	return _safe_bool(get_meta(TEST_DISABLE_SAVE_META, false)) and not _safe_bool(get_meta(TEST_ALLOW_ONLINE_PERSISTENCE_META, false))


func _remove_online_social_auth_files() -> void:
	_remove_persist_file_if_exists(ONLINE_SOCIAL_AUTH_PATH)
	_remove_persist_file_if_exists(ONLINE_SOCIAL_AUTH_BACKUP_PATH)


func _remove_persist_file_if_exists(path: String) -> bool:
	if _online_sidecar_persistence_disabled():
		return false
	var resolved_path := _resolve_persist_path(path)
	if not FileAccess.file_exists(resolved_path):
		return false
	return DirAccess.remove_absolute(resolved_path) == OK


func _write_fresh_account_export_marker() -> void:
	_ensure_parent_directory_for_path(FRESH_ACCOUNT_EXPORT_MARKER_PATH)
	var file := FileAccess.open(_resolve_persist_path(FRESH_ACCOUNT_EXPORT_MARKER_PATH), FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({
		"feature": FRESH_ACCOUNT_EXPORT_FEATURE,
		"created_at": _current_save_timestamp(),
	}))


func reset_session_from_seed() -> Dictionary:
	_ensure_online_social_cache_loaded()
	if _online_social_has_auth():
		return {
			"ok": false,
			"blocked": true,
			"error": "online_delete_required",
			"online_delete": {
				"attempted": false,
				"ok": false,
				"message": "Online Friends profile must be deleted before reset.",
			},
			"online_delete_message": "Online Friends profile must be deleted before reset.",
		}
	return _finish_session_seed_reset({
		"attempted": false,
		"ok": true,
		"message": "No Online Friends profile was linked on this device.",
	})


func reset_session_from_seed_and_delete_online() -> Dictionary:
	var online_delete_result := await _delete_online_social_profile_for_reset()
	if not _safe_bool(online_delete_result.get("ok", false)):
		return {
			"ok": false,
			"blocked": true,
			"error": str(online_delete_result.get("error", "online_delete_failed")),
			"online_delete": online_delete_result.duplicate(true),
			"online_delete_message": str(online_delete_result.get("message", "Online Friends profile delete could not be confirmed before reset.")),
		}
	return _finish_session_seed_reset(online_delete_result)


func _finish_session_seed_reset(online_delete_result: Dictionary) -> Dictionary:
	_apply_save_metadata({}, 0)
	_online_social_busy = false
	_online_social_request_generation += 1
	_online_social_auth = {}
	_online_social_cache = _default_online_social_cache()
	_remove_online_social_auth_files()
	_remove_persist_file_if_exists(ONLINE_SOCIAL_CACHE_PATH)
	_apply_state_data(_load_starter_state())
	save_game()
	player_profile_changed.emit()
	party_changed.emit()
	social_state_changed.emit()
	quest_progress_changed.emit()
	equipment_inventory_changed.emit()
	return {
		"ok": true,
		"online_delete": online_delete_result.duplicate(true),
		"online_delete_message": str(online_delete_result.get("message", "")),
	}


func _delete_online_social_profile_for_reset() -> Dictionary:
	_ensure_online_social_cache_loaded()
	if not _online_social_has_auth():
		return {
			"attempted": false,
			"ok": true,
			"message": "No Online Friends profile was linked on this device.",
		}
	if _safe_bool(get_meta(TEST_ONLINE_SOCIAL_MOCK_META, false)):
		return {
			"attempted": true,
			"ok": true,
			"message": "Mock Online Friends profile deleted before reset.",
		}
	var result := await _online_social_http_request("POST", "/v1/account/delete", {"confirmFriendCode": _online_social_confirm_friend_code()}, true)
	var ok := _safe_bool(result.get("ok", false))
	return {
		"attempted": true,
		"ok": ok,
		"message": "Online Friends profile deleted before reset." if ok else "Online Friends profile delete could not be confirmed before reset.",
		"error": _sanitize_online_error_code(result.get("error", "")),
	}


func _queue_online_social_profile_delete_for_reset() -> Dictionary:
	_ensure_online_social_cache_loaded()
	if not _online_social_has_auth():
		return {
			"attempted": false,
			"ok": true,
			"message": "No Online Friends profile was linked on this device.",
		}
	if _safe_bool(get_meta(TEST_ONLINE_SOCIAL_MOCK_META, false)):
		return {
			"attempted": true,
			"ok": true,
			"message": "Mock Online Friends profile deleted before reset.",
		}
	var token := str(_online_social_auth.get("auth_token", "")).strip_edges()
	if token == "":
		return {
			"attempted": false,
			"ok": true,
			"message": "No Online Friends profile was linked on this device.",
		}
	var request_node := HTTPRequest.new()
	request_node.timeout = ONLINE_SOCIAL_HTTP_TIMEOUT
	add_child(request_node)
	request_node.request_completed.connect(Callable(self, "_on_online_social_reset_delete_completed").bind(request_node))
	var headers := PackedStringArray([
		"Content-Type: application/json",
		"Authorization: Bearer %s" % token,
	])
	var err := request_node.request("%s/v1/account/delete" % ONLINE_SOCIAL_BASE_URL, headers, HTTPClient.METHOD_POST, JSON.stringify({"confirmFriendCode": _online_social_confirm_friend_code()}))
	if err != OK:
		request_node.queue_free()
		return {
			"attempted": true,
			"ok": false,
			"message": "Online Friends profile delete could not be started before reset.",
			"error": "request_start_failed",
		}
	return {
		"attempted": true,
		"ok": true,
		"queued": true,
		"message": "Online Friends profile delete requested before reset.",
	}


func _on_online_social_reset_delete_completed(_result: int, _response_code: int, _headers: PackedStringArray, _body: PackedByteArray, request_node: HTTPRequest) -> void:
	if is_instance_valid(request_node):
		request_node.queue_free()


func _load_starter_state() -> Dictionary:
	var state_data := _load_seed_data()
	state_data["player_profile"] = DEFAULT_PLAYER_PROFILE.duplicate(true)
	return state_data


func _apply_state_data(state_data: Dictionary) -> bool:
	var repaired_bad_section_types := false
	if state_data.has("player_profile") and state_data.get("player_profile") is not Dictionary:
		repaired_bad_section_types = true
	if state_data.has("quest_progress") and state_data.get("quest_progress") is not Dictionary:
		repaired_bad_section_types = true
	player_profile = _sanitize_player_profile(_as_dictionary(state_data.get("player_profile", {})))
	owned_cards.clear()
	var repaired_owned_card_assets := false
	var dropped_invalid_owned_cards := false
	var seen_owned_ids := {}
	var compact_load_cache := {}
	var saved_owned_cards_variant: Variant = state_data.get("owned_cards", [])
	var next_repaired_owned_id := _next_available_owned_id_from_save_entries(saved_owned_cards_variant)
	if saved_owned_cards_variant is Array:
		for entry_variant in saved_owned_cards_variant:
			if entry_variant is not Dictionary:
				dropped_invalid_owned_cards = true
				continue
			var raw_save_entry := entry_variant as Dictionary
			var raw_save_entry_is_stack := str(raw_save_entry.get("save_shape", "")).strip_edges() == OWNED_CARD_STACK_SAVE_SHAPE
			var stack_entry_needs_resave := _owned_card_stack_entry_needs_resave(raw_save_entry)
			var expanded_entries := _expand_owned_card_save_entry(raw_save_entry)
			if expanded_entries.is_empty():
				dropped_invalid_owned_cards = true
				continue
			for expanded_entry in expanded_entries:
				var raw_entry := (expanded_entry as Dictionary).duplicate(true)
				var raw_owned_id := _safe_int(raw_entry.get("id", -1), -1)
				var repaired_owned_id := false
				if raw_owned_id <= 0 or seen_owned_ids.has(raw_owned_id):
					while seen_owned_ids.has(next_repaired_owned_id):
						next_repaired_owned_id += 1
					raw_entry["id"] = next_repaired_owned_id
					seen_owned_ids[next_repaired_owned_id] = true
					next_repaired_owned_id += 1
					repaired_owned_id = true
				else:
					seen_owned_ids[raw_owned_id] = true
				var card := _sanitize_compact_owned_card_entry(raw_entry, compact_load_cache, raw_save_entry_is_stack) \
					if str(raw_entry.get("save_shape", "")).strip_edges() == OWNED_CARD_COMPACT_SAVE_SHAPE \
					else _sanitize_card(raw_entry)
				if card.is_empty() or not _is_valid_owned_card_inventory_entry(card):
					dropped_invalid_owned_cards = true
					continue
				var entry_needs_resave := false
				if repaired_owned_id or stack_entry_needs_resave:
					entry_needs_resave = true
				elif not raw_save_entry_is_stack:
					entry_needs_resave = _card_entry_needs_resave(raw_entry, card)
				if entry_needs_resave:
					repaired_owned_card_assets = true
				owned_cards.append(card)
	else:
		if saved_owned_cards_variant != null:
			dropped_invalid_owned_cards = true
	var repaired_empty_owned_cards := false
	if owned_cards.is_empty():
		repaired_empty_owned_cards = _restore_seed_owned_cards()
	var repaired_seed_roster_gap := false
	if not repaired_empty_owned_cards and dropped_invalid_owned_cards and not _owned_cards_cover_party_colors():
		repaired_seed_roster_gap = _append_missing_seed_owned_cards()
	newly_acquired_card_ids.clear()
	for raw_id in state_data.get("newly_acquired_card_ids", []):
		var new_card_id := int(raw_id)
		if new_card_id <= 0:
			continue
		if not _owned_card_id_exists(new_card_id):
			continue
		if not newly_acquired_card_ids.has(new_card_id):
			newly_acquired_card_ids.append(new_card_id)

	active_party = [null, null, null, null]
	var saved_party: Array = state_data.get("active_party", state_data.get("starting_party", []))
	if repaired_empty_owned_cards:
		var seed_data := _load_seed_data()
		var seed_party: Variant = seed_data.get("active_party", seed_data.get("starting_party", []))
		if seed_party is Array and not (seed_party as Array).is_empty():
			saved_party = (seed_party as Array).duplicate(true)
	for slot_index in min(saved_party.size(), PARTY_ORDER.size()):
		var party_entry = saved_party[slot_index]
		var party_id := int(party_entry.get("id", -1)) if party_entry is Dictionary else int(party_entry)
		if party_id <= 0:
			continue
		var saved_party_card := get_owned_card_by_id(party_id)
		if not saved_party_card.is_empty() and is_party_assignable_card(saved_party_card):
			active_party[slot_index] = saved_party_card.duplicate(true)

	var used_party_ids := _active_party_used_owned_ids()
	for slot_index in PARTY_ORDER.size():
		if active_party[slot_index] != null:
			continue
		var candidates := get_owned_cards_for_color(PARTY_ORDER[slot_index])
		var refill_card := _first_unused_party_candidate(candidates, used_party_ids)
		if not refill_card.is_empty():
			active_party[slot_index] = refill_card.duplicate(true)
			_mark_party_candidate_used(refill_card, used_party_ids)

	var battle_mode_state := _sanitize_battle_mode_state(player_profile.get("battle_mode_state", {}))
	battle_party = _sanitize_social_party(
		battle_mode_state.get("battle_party_ids", null),
		BATTLE_MODE_PARTY_SLOT_COUNT,
		Callable(self, "_get_default_battle_party_cards"),
		true
	)
	battle_mode_state["battle_party_ids"] = _social_party_ids(battle_party)
	player_profile["battle_mode_state"] = battle_mode_state

	hellgate_state = _sanitize_hellgate_state(state_data.get("hellgate_state", {}))
	hellgate_party = _sanitize_social_party(
		state_data.get("hellgate_party", null),
		HELLGATE_PARTY_SLOT_COUNT,
		Callable(self, "_top_owned_cards_by_force").bind(HELLGATE_PARTY_SLOT_COUNT),
		true
	)
	guild_state = _sanitize_guild_state(state_data.get("guild_state", {}))
	guild_party = _sanitize_social_party(
		state_data.get("guild_party", null),
		4,
		Callable(self, "_get_default_guild_party_cards"),
		true
	)
	guild_explorer_party = _sanitize_social_party(
		state_data.get("guild_explorer_party", null),
		4,
		Callable(self, "_get_default_guild_explorer_party_cards"),
		true
	)
	var time_state_changed := refresh_time_gated_profile_state(false, false)
	quest_progress = _sanitize_quest_progress(_as_dictionary(state_data.get("quest_progress", {})))
	owned_equipment = _sanitize_owned_equipment_inventory(state_data)
	var repaired_equipment_inventory := _owned_equipment_inventory_needs_resave(state_data, owned_equipment)
	equipped_items_by_card_id = _sanitize_equipped_items_map(state_data)
	var repaired_equipped_items_map := _equipped_items_map_needs_resave(state_data, equipped_items_by_card_id)
	_refresh_equipment_profile_counts()
	var repaired_profile_avatar := _repair_profile_avatar_state()
	if repaired_bad_section_types or repaired_owned_card_assets or repaired_equipment_inventory or repaired_equipped_items_map or repaired_profile_avatar or dropped_invalid_owned_cards or repaired_empty_owned_cards or repaired_seed_roster_gap:
		_loaded_save_needs_resave = true
	return time_state_changed or repaired_bad_section_types or repaired_empty_owned_cards or repaired_seed_roster_gap or dropped_invalid_owned_cards or repaired_owned_card_assets or repaired_equipment_inventory or repaired_equipped_items_map or repaired_profile_avatar


func _next_available_owned_id_from_save_entries(entries_variant: Variant) -> int:
	var next_id := 1
	if entries_variant is not Array:
		return next_id
	for entry_variant in entries_variant:
		if entry_variant is not Dictionary:
			continue
		for expanded_entry in _expand_owned_card_save_entry(entry_variant as Dictionary):
			var owned_id := _safe_int((expanded_entry as Dictionary).get("id", -1), -1)
			if owned_id > 0:
				next_id = maxi(next_id, owned_id + 1)
	return next_id


func _expand_owned_card_save_entry(entry: Dictionary) -> Array:
	if str(entry.get("save_shape", "")).strip_edges() != OWNED_CARD_STACK_SAVE_SHAPE:
		return [entry.duplicate(true)]
	var ids := _sanitize_owned_card_id_array(entry.get("ids", []))
	if ids.is_empty():
		return []
	var catalog_id := _safe_int(entry.get("catalog_id", entry.get("asset_id", -1)), -1)
	if catalog_id <= 0:
		return []
	var asset_id := _safe_int(entry.get("asset_id", catalog_id), catalog_id)
	var max_upgrade := clampi(_safe_int(entry.get("max_upgrade", 4), 4), 0, 4)
	var expanded: Array = []
	for owned_id_variant in ids:
		var owned_id := _safe_int(owned_id_variant, -1)
		if owned_id <= 0:
			continue
		var compact := {
			"save_shape": OWNED_CARD_COMPACT_SAVE_SHAPE,
			"id": owned_id,
			"catalog_id": catalog_id,
			"asset_id": asset_id,
			"level": 1,
			"card_exp": 0,
			"upgrade": 0,
			"max_upgrade": max_upgrade,
		}
		if entry.has("max_level"):
			compact["max_level"] = maxi(_safe_int(entry.get("max_level", 1), 1), 1)
		expanded.append(compact)
	return expanded


func _owned_card_stack_entry_needs_resave(entry: Dictionary) -> bool:
	if str(entry.get("save_shape", "")).strip_edges() != OWNED_CARD_STACK_SAVE_SHAPE:
		return false
	var raw_ids: Variant = entry.get("ids", [])
	if raw_ids is not Array:
		return true
	var raw_array := raw_ids as Array
	var sanitized_ids := _sanitize_owned_card_id_array(raw_array)
	if sanitized_ids.size() != raw_array.size():
		return true
	var declared_count := _safe_int(entry.get("count", sanitized_ids.size()), sanitized_ids.size())
	if declared_count != sanitized_ids.size():
		return true
	if _safe_int(entry.get("catalog_id", entry.get("asset_id", -1)), -1) <= 0:
		return true
	return false


func _restore_seed_owned_cards() -> bool:
	return _append_missing_seed_owned_cards()


func _append_missing_seed_owned_cards() -> bool:
	var seed_data := _load_seed_data()
	var seed_cards: Variant = seed_data.get("owned_cards", [])
	if seed_cards is not Array:
		return false
	var before_count := owned_cards.size()
	var seen_owned_ids := {}
	var seen_catalog_ids := {}
	for existing_variant in owned_cards:
		if existing_variant is not Dictionary:
			continue
		var existing := existing_variant as Dictionary
		var existing_owned_id := _safe_int(existing.get("id", -1), -1)
		var existing_catalog_id := _safe_int(existing.get("catalog_id", existing.get("asset_id", -1)), -1)
		if existing_owned_id > 0:
			seen_owned_ids[existing_owned_id] = true
		if existing_catalog_id > 0:
			seen_catalog_ids[existing_catalog_id] = true
	for entry in seed_cards:
		if entry is not Dictionary:
			continue
		var card := _sanitize_card(entry)
		if card.is_empty() or not _is_valid_owned_card_inventory_entry(card):
			continue
		var owned_id := _safe_int(card.get("id", -1), -1)
		var catalog_id := _safe_int(card.get("catalog_id", card.get("asset_id", -1)), -1)
		if owned_id > 0 and seen_owned_ids.has(owned_id):
			continue
		if catalog_id > 0 and seen_catalog_ids.has(catalog_id):
			continue
		owned_cards.append(card)
		if owned_id > 0:
			seen_owned_ids[owned_id] = true
		if catalog_id > 0:
			seen_catalog_ids[catalog_id] = true
	return owned_cards.size() > before_count


func _owned_cards_cover_party_colors() -> bool:
	for color in PARTY_ORDER:
		if get_owned_cards_for_color(color).is_empty():
			return false
	return true


func set_party_slot(slot_index: int, card_id: int, notify_change: bool = true) -> bool:
	if slot_index < 0 or slot_index >= PARTY_ORDER.size():
		return false

	var card := get_owned_card_by_id(card_id)
	if card.is_empty():
		return false
	if not is_party_assignable_card(card):
		return false
	if not _card_matches_color(card, PARTY_ORDER[slot_index]):
		return false

	var existing_slot := -1
	for index in range(active_party.size()):
		var existing = active_party[index]
		if existing is Dictionary and int(existing.get("id", -1)) == card_id:
			existing_slot = index
			break
	if existing_slot >= 0 and existing_slot != slot_index:
		var displaced = active_party[slot_index]
		active_party[slot_index] = card.duplicate(true)
		active_party[existing_slot] = displaced.duplicate(true) if displaced is Dictionary else null
	else:
		active_party[slot_index] = card.duplicate(true)
	if notify_change:
		save_game()
		party_changed.emit()
	return true


func set_party_slot_any(slot_index: int, card_id: int, notify_change: bool = true) -> bool:
	if slot_index < 0 or slot_index >= PARTY_ORDER.size():
		return false

	var card := get_owned_card_by_id(card_id)
	if card.is_empty():
		return false
	if not is_party_assignable_card(card):
		return false

	var existing_slot := -1
	for index in range(active_party.size()):
		var existing = active_party[index]
		if existing is Dictionary and int(existing.get("id", -1)) == card_id:
			existing_slot = index
			break
	if existing_slot >= 0 and existing_slot != slot_index:
		var displaced = active_party[slot_index]
		active_party[slot_index] = card.duplicate(true)
		active_party[existing_slot] = displaced.duplicate(true) if displaced is Dictionary else null
	else:
		active_party[slot_index] = card.duplicate(true)
	if notify_change:
		save_game()
		party_changed.emit()
	return true


func auto_fill_party() -> void:
	var used_ids := {}
	for slot_index in PARTY_ORDER.size():
		var candidates := get_owned_cards_for_color(PARTY_ORDER[slot_index])
		var selected := _first_unused_party_candidate(candidates, used_ids)
		if not selected.is_empty():
			active_party[slot_index] = selected.duplicate(true)
		else:
			active_party[slot_index] = null
		_mark_party_candidate_used(selected, used_ids)
	save_game()
	party_changed.emit()


func _active_party_used_owned_ids() -> Dictionary:
	var used_ids := {}
	for card_variant in active_party:
		if card_variant is Dictionary:
			_mark_party_candidate_used(card_variant as Dictionary, used_ids)
	return used_ids


func _first_unused_party_candidate(candidates: Array, used_ids: Dictionary) -> Dictionary:
	for candidate_variant in candidates:
		if candidate_variant is not Dictionary:
			continue
		var candidate := candidate_variant as Dictionary
		var owned_id := _safe_int(candidate.get("id", -1), -1)
		if owned_id > 0 and used_ids.has(owned_id):
			continue
		return candidate.duplicate(true)
	return {}


func _mark_party_candidate_used(card: Dictionary, used_ids: Dictionary) -> void:
	if card.is_empty():
		return
	var owned_id := _safe_int(card.get("id", -1), -1)
	if owned_id > 0:
		used_ids[owned_id] = true


func get_party_totals() -> Dictionary:
	var totals := {
		"atk": 0,
		"hp": 0,
		"cost": 0,
	}
	for card in active_party:
		if card == null:
			continue
		var resolved := _apply_card_level_state(card)
		var equipment_bonus := _card_equipment_bonus_totals(resolved)
		totals["atk"] += int(resolved.get("atk", 0)) + int(equipment_bonus.get("atk", 0))
		totals["hp"] += int(resolved.get("hp", 0)) + int(equipment_bonus.get("hp", 0))
		totals["cost"] += int(resolved.get("cost", 0))
	return totals


func get_active_party_cards() -> Array:
	var result: Array = []
	for card in active_party:
		var resolved_card: Variant = null
		if card != null:
			resolved_card = _apply_card_level_state(card)
		result.append(resolved_card)
	return result


func get_battle_party_cards() -> Array:
	return _duplicate_social_party(battle_party)


func set_battle_party_slot(slot_index: int, card_id: int, notify_change: bool = true) -> bool:
	if not _set_social_party_slot(battle_party, slot_index, card_id, BATTLE_MODE_PARTY_SLOT_COUNT, false):
		return false
	_persist_battle_party_ids_to_state()
	if notify_change:
		save_game()
		party_changed.emit()
		social_state_changed.emit()
	return true


func clear_battle_party_slot(slot_index: int, notify_change: bool = true) -> bool:
	if slot_index < 0 or slot_index >= battle_party.size():
		return false
	battle_party[slot_index] = null
	_persist_battle_party_ids_to_state()
	if notify_change:
		save_game()
		party_changed.emit()
		social_state_changed.emit()
	return true


func auto_fill_battle_party() -> void:
	var defaults := _get_default_battle_party_cards()
	battle_party = _sanitize_social_party(defaults, BATTLE_MODE_PARTY_SLOT_COUNT, defaults)
	_persist_battle_party_ids_to_state()
	save_game()
	party_changed.emit()
	social_state_changed.emit()


func get_battle_party_picker_candidates(reserved_slots: Array = []) -> Array:
	return _social_picker_candidates(battle_party, reserved_slots)


func get_battle_party_battle_payload() -> Dictionary:
	return build_party_payload_from_cards(battle_party, CardSetCatalogScript.CATEGORY_BATTLE)


func get_hellgate_party_cards() -> Array:
	return _duplicate_social_party(hellgate_party)


func get_guild_party_cards() -> Array:
	return _duplicate_social_party(guild_party)


func get_guild_explorer_party_cards() -> Array:
	return _duplicate_social_party(guild_explorer_party)


func get_hellgate_state() -> Dictionary:
	var snapshot := hellgate_state.duplicate(true)
	var daily_seconds := get_seconds_until_next_local_reset(_daily_profile_reset_hour())
	var gate_rows: Array = []
	var gate_variants: Variant = snapshot.get("gates", [])
	if gate_variants is Array:
		for gate_index in range((gate_variants as Array).size()):
			gate_rows.append(_hellgate_gate_runtime_snapshot(_as_dictionary((gate_variants as Array)[gate_index]), gate_index, daily_seconds))
	snapshot["gates"] = gate_rows
	snapshot["selected_gate"] = clampi(_safe_int(snapshot.get("selected_gate", 0), 0), 0, maxi(gate_rows.size() - 1, 0))
	snapshot["seconds_until_daily_reset"] = daily_seconds
	snapshot["timer_source"] = "local_daily_reset"
	snapshot["challenge_source"] = "remake_authored"
	var stamina_snapshot := get_stamina_snapshot()
	var hell_gauge := _as_dictionary(stamina_snapshot.get("hell", {}))
	snapshot["force"] = get_hellgate_force()
	snapshot["party_cards"] = get_hellgate_party_cards()
	snapshot["hell_wine"] = int(player_profile.get("hell_wine", 0))
	snapshot["hell_gauge"] = maxi(_safe_int(hell_gauge.get("current", 0), 0), 0)
	snapshot["hell_gauge_max"] = maxi(_safe_int(hell_gauge.get("max", 1), 1), 1)
	snapshot["stamina_snapshot"] = stamina_snapshot
	snapshot["reward_snapshot"] = get_hellgate_reward_snapshot()
	return snapshot


func _hellgate_gate_runtime_snapshot(gate: Dictionary, gate_index: int, remaining_seconds: int) -> Dictionary:
	var result := gate.duplicate(true)
	var enemy_variants: Array = []
	var enemy_source: Variant = result.get("battle_enemies", [])
	if enemy_source is Array:
		enemy_variants = enemy_source as Array
	var total_hp := 0
	var max_damage := 0
	for enemy_variant: Variant in enemy_variants:
		var enemy := _as_dictionary(enemy_variant)
		var enemy_hp := maxi(_safe_int(enemy.get("max_health", enemy.get("raw_health", 0)), 0), 0)
		var enemy_damage := maxi(_safe_int(enemy.get("damage", enemy.get("raw_damage", 0)), 0), 0)
		total_hp += enemy_hp
		max_damage = maxi(max_damage, enemy_damage)
	var label_index := clampi(gate_index, 0, HELLGATE_DIFFICULTY_LABELS.size() - 1)
	var configured_recommendation := _safe_int(result.get("recommended_force", HELLGATE_RECOMMENDED_FORCE[label_index]), HELLGATE_RECOMMENDED_FORCE[label_index])
	var derived_recommendation := int(round(float(total_hp) * 0.34 + float(max_damage) * 4.2))
	var challenge_score := total_hp + max_damage * 10 + gate_index * 500
	result["remaining_time_seconds"] = maxi(remaining_seconds, 1)
	result["seconds_until_reset"] = maxi(remaining_seconds, 1)
	result["timer_source"] = "local_daily_reset"
	result["server_truth"] = "remake_authored"
	result["difficulty_label"] = str(result.get("difficulty_label", HELLGATE_DIFFICULTY_LABELS[label_index]))
	result["challenge_tier"] = str(result.get("challenge_tier", HELLGATE_CHALLENGE_TIERS[label_index]))
	result["recommended_force"] = maxi(maxi(configured_recommendation, derived_recommendation), 1)
	result["boss_total_hp"] = total_hp
	result["boss_max_damage"] = max_damage
	result["enemy_wave_count"] = maxi(enemy_variants.size(), 1)
	result["challenge_score"] = maxi(_safe_int(result.get("challenge_score", 0), 0), challenge_score)
	return result


func get_guild_state() -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	var snapshot: Dictionary = guild_state.duplicate(true)
	var upgrade_snapshot := get_guild_upgrade_snapshot()
	var explorer_snapshot := get_guild_explorer_snapshot()
	var war_snapshot := _build_guild_war_snapshot(upgrade_snapshot)
	var resource_snapshot := _as_dictionary(upgrade_snapshot.get("resource_snapshot", {}))
	var guild_info: Dictionary = _as_dictionary(snapshot.get("guild", {}))
	if not guild_info.is_empty():
		var info_copy: Dictionary = guild_info.duplicate(true)
		info_copy["party_force"] = get_guild_force()
		info_copy["explorer_force"] = get_guild_explorer_force()
		info_copy["effective_explorer_force"] = _get_effective_guild_explorer_force()
		info_copy["upgrade_total_level"] = int(upgrade_snapshot.get("total_level", 0))
		info_copy["contribution"] = int(upgrade_snapshot.get("contribution", info_copy.get("contribution", 0)))
		info_copy["guild_exp"] = int(upgrade_snapshot.get("guild_exp", info_copy.get("exp", 0)))
		info_copy["guild_exp_max"] = int(upgrade_snapshot.get("guild_exp_max", info_copy.get("exp_max", 1)))
		info_copy["guild_exp_remaining"] = int(resource_snapshot.get("guild_exp_remaining", 0))
		info_copy["guild_exp_pct"] = float(resource_snapshot.get("guild_exp_pct", 0.0))
		snapshot["guild"] = info_copy
	snapshot["party_cards"] = get_guild_party_cards()
	snapshot["explorer_party_cards"] = get_guild_explorer_party_cards()
	snapshot["explorer_snapshot"] = explorer_snapshot
	snapshot["upgrade_snapshot"] = upgrade_snapshot
	snapshot["guild_monster"] = _as_dictionary(upgrade_snapshot.get("guild_monster", {})).duplicate(true)
	snapshot["war"] = war_snapshot
	snapshot["war_snapshot"] = war_snapshot.duplicate(true)
	snapshot["profile_limits"] = {
		"name_max_length": 24,
		"intro_max_length": 140,
		"badge_count": 20,
	}
	return snapshot


func get_hellgate_force() -> int:
	return _party_force_total(hellgate_party)


func get_guild_force() -> int:
	return _party_force_total(guild_party)


func get_guild_explorer_force() -> int:
	return _party_force_total(guild_explorer_party)


func get_guild_upgrade_snapshot() -> Dictionary:
	var guild_info: Dictionary = _as_dictionary(guild_state.get("guild", {})).duplicate(true)
	var upgrades := _new_guild_upgrade_state()
	var stored_upgrades: Dictionary = _as_dictionary(guild_state.get("upgrades", {}))
	for branch_id in ["expedition", "war", "logistics", "guild_monster"]:
		upgrades[branch_id] = clampi(_safe_int(stored_upgrades.get(branch_id, upgrades[branch_id]), 0), 0, int(_as_dictionary(GUILD_UPGRADE_BRANCHES.get(branch_id, {})).get("max_level", 0)))
	var effects := _guild_upgrade_effects(upgrades)
	var guild_level := maxi(_safe_int(guild_info.get("level", 1), 1), 1)
	var contribution := maxi(_safe_int(guild_info.get("contribution", 0), 0), 0)
	var guild_exp := maxi(_safe_int(guild_info.get("exp", 0), 0), 0)
	var guild_exp_max := maxi(_safe_int(guild_info.get("exp_max", 1), 1), 1)
	var branches: Array = []
	for branch_id in ["expedition", "war", "logistics", "guild_monster"]:
		var branch_def := _as_dictionary(GUILD_UPGRADE_BRANCHES.get(branch_id, {}))
		if branch_def.is_empty():
			continue
		var level := _safe_int(upgrades.get(branch_id, 0), 0)
		var max_level := maxi(_safe_int(branch_def.get("max_level", 0), 0), 0)
		var required_guild_level := _guild_upgrade_required_level(branch_id, level)
		var next_cost := _guild_upgrade_cost(branch_id, level)
		var at_max := level >= max_level
		var can_upgrade := not at_max and guild_level >= required_guild_level and contribution >= next_cost
		var current_effect_text := _guild_upgrade_effect_text(branch_id, effects, level)
		var next_level := mini(level + 1, max_level)
		var next_effects := _guild_upgrade_effects(_guild_upgrade_levels_with_override(upgrades, branch_id, next_level))
		var next_effect_text := _guild_upgrade_effect_text(branch_id, next_effects, next_level)
		var contribution_shortfall := maxi(next_cost - contribution, 0)
		var unlock_message := "Max level reached." if at_max else ("Ready to upgrade." if can_upgrade else ("Unlocks at Guild Lv %d." % required_guild_level if guild_level < required_guild_level else "Need %d more contribution." % contribution_shortfall))
		branches.append({
			"id": branch_id,
			"title": str(branch_def.get("title", branch_id.to_upper())),
			"description": str(branch_def.get("description", "")),
			"level": level,
			"next_level": next_level,
			"max_level": max_level,
			"next_cost": next_cost,
			"required_guild_level": required_guild_level,
			"at_max": at_max,
			"can_upgrade": can_upgrade,
			"current_effect_text": current_effect_text,
			"next_effect_text": next_effect_text,
			"current_effects": _as_dictionary(effects.get(branch_id, {})).duplicate(true),
			"next_effects": _as_dictionary(next_effects.get(branch_id, {})).duplicate(true),
			"current_effect_rows": _guild_upgrade_effect_rows(branch_id, effects, level),
			"next_effect_rows": _guild_upgrade_effect_rows(branch_id, next_effects, next_level),
			"unlock_message": unlock_message,
			"unlock_note": _guild_upgrade_branch_unlock_note(branch_id, level),
			"contribution_shortfall": contribution_shortfall,
			"guild_level_shortfall": maxi(required_guild_level - guild_level, 0),
			"status_text": "MAX" if at_max else ("READY" if can_upgrade else ("REQ GUILD LV %d" % required_guild_level if guild_level < required_guild_level else "NEED %d CONTRIBUTION" % next_cost)),
		})
	return {
		"levels": upgrades.duplicate(true),
		"effects": effects,
		"branches": branches,
		"total_level": _safe_int(upgrades.get("expedition", 0), 0) + _safe_int(upgrades.get("war", 0), 0) + _safe_int(upgrades.get("logistics", 0), 0) + _safe_int(upgrades.get("guild_monster", 0), 0),
		"contribution": contribution,
		"guild_level": guild_level,
		"guild_exp": guild_exp,
		"guild_exp_max": guild_exp_max,
		"resource_snapshot": {
			"contribution": contribution,
			"guild_level": guild_level,
			"guild_exp": guild_exp,
			"guild_exp_max": guild_exp_max,
			"guild_exp_remaining": maxi(guild_exp_max - guild_exp, 0),
			"guild_exp_pct": float(guild_exp) / float(guild_exp_max) if guild_exp_max > 0 else 0.0,
		},
		"expedition_slot_unlock": _guild_explorer_slot_unlock_snapshot(upgrades),
		"guild_monster": {
			"name": str(guild_info.get("guild_monster_name", _as_dictionary(guild_state.get("war", {})).get("guildmon_name", "Guildmon"))),
			"level": maxi(_safe_int(_as_dictionary(guild_state.get("war", {})).get("guildmon_level", 1), 1), 1) + _safe_int(upgrades.get("guild_monster", 0), 0),
			"bonus_text": _guild_upgrade_effect_text("guild_monster", effects, _safe_int(upgrades.get("guild_monster", 0), 0)),
		},
	}


func upgrade_guild_branch(branch_id: String) -> Dictionary:
	var target_branch := branch_id.strip_edges()
	var branch_def := _as_dictionary(GUILD_UPGRADE_BRANCHES.get(target_branch, {}))
	if branch_def.is_empty():
		return {
			"title": "GUILD UPGRADE",
			"body": "Unknown guild branch.",
			"error": "branch",
		}
	var guild_info: Dictionary = _as_dictionary(guild_state.get("guild", {})).duplicate(true)
	var upgrades := _new_guild_upgrade_state()
	var stored_upgrades: Dictionary = _as_dictionary(guild_state.get("upgrades", {}))
	for key in upgrades.keys():
		upgrades[key] = _safe_int(stored_upgrades.get(key, upgrades[key]), 0)
	var current_level := clampi(_safe_int(upgrades.get(target_branch, 0), 0), 0, _safe_int(branch_def.get("max_level", 0), 0))
	var max_level := maxi(_safe_int(branch_def.get("max_level", 0), 0), 0)
	if current_level >= max_level:
		return {
			"title": "GUILD UPGRADE",
			"body": "%s is already maxed." % str(branch_def.get("title", "BRANCH")),
			"error": "max",
		}
	var guild_level := maxi(_safe_int(guild_info.get("level", 1), 1), 1)
	var required_guild_level := _guild_upgrade_required_level(target_branch, current_level)
	if guild_level < required_guild_level:
		return {
			"title": "GUILD UPGRADE",
			"body": "Need guild level %d to upgrade %s." % [required_guild_level, str(branch_def.get("title", "BRANCH"))],
			"error": "guild_level",
		}
	var cost := _guild_upgrade_cost(target_branch, current_level)
	var contribution := maxi(_safe_int(guild_info.get("contribution", 0), 0), 0)
	if contribution < cost:
		return {
			"title": "GUILD UPGRADE",
			"body": "Need %d contribution to upgrade %s." % [cost, str(branch_def.get("title", "BRANCH"))],
			"error": "contribution",
		}
	guild_info["contribution"] = contribution - cost
	guild_state["guild"] = guild_info
	upgrades[target_branch] = current_level + 1
	guild_state["upgrades"] = upgrades
	save_game()
	social_state_changed.emit()
	var snapshot := get_guild_upgrade_snapshot()
	var branch_snapshot: Dictionary = {}
	for branch_variant in snapshot.get("branches", []):
		var branch := _as_dictionary(branch_variant)
		if str(branch.get("id", "")) == target_branch:
			branch_snapshot = branch.duplicate(true)
			break
	var unlock_note := str(branch_snapshot.get("unlock_note", "")).strip_edges()
	return {
		"title": "GUILD UPGRADE",
		"body": "%s advanced to Lv %d.\n%s%s" % [
			str(branch_def.get("title", "BRANCH")),
			int(upgrades[target_branch]),
			_guild_upgrade_effect_text(target_branch, _as_dictionary(snapshot.get("effects", {})), int(upgrades[target_branch])),
			"\n%s" % unlock_note if not unlock_note.is_empty() else "",
		],
		"branch_id": target_branch,
		"level": int(upgrades[target_branch]),
		"branch": branch_snapshot,
		"snapshot": snapshot,
	}


func set_hellgate_selected_gate(gate_index: int) -> void:
	var gates: Array = hellgate_state.get("gates", [])
	hellgate_state["selected_gate"] = clampi(gate_index, 0, maxi(gates.size() - 1, 0))
	save_game()
	social_state_changed.emit()


func set_hellgate_selected_chest(chest_index: int) -> void:
	hellgate_state["selected_chest"] = clampi(chest_index, 0, 3)
	save_game()
	social_state_changed.emit()


func mark_hellgate_tutorial_seen() -> void:
	hellgate_state["tutorial_seen"] = true
	save_game()
	social_state_changed.emit()


func set_hellgate_party_slot(slot_index: int, card_id: int, notify_change: bool = true) -> bool:
	return _set_social_party_slot(hellgate_party, slot_index, card_id, HELLGATE_PARTY_SLOT_COUNT, notify_change)


func clear_hellgate_party_slot(slot_index: int, notify_change: bool = true) -> bool:
	if slot_index < 0 or slot_index >= hellgate_party.size():
		return false
	hellgate_party[slot_index] = null
	if notify_change:
		save_game()
		social_state_changed.emit()
	return true


func auto_fill_hellgate_party() -> void:
	var top_cards := _top_owned_cards_by_force(HELLGATE_PARTY_SLOT_COUNT)
	hellgate_party = _sanitize_social_party(top_cards, HELLGATE_PARTY_SLOT_COUNT, top_cards)
	save_game()
	social_state_changed.emit()


func get_hellgate_picker_candidates(reserved_slots: Array = []) -> Array:
	return _social_picker_candidates(hellgate_party, reserved_slots)


func get_selected_hellgate_gate() -> Dictionary:
	var snapshot := get_hellgate_state()
	var gates: Array = snapshot.get("gates", [])
	if gates.is_empty():
		return {}
	var selected_index := clampi(_safe_int(snapshot.get("selected_gate", 0), 0), 0, gates.size() - 1)
	var gate = gates[selected_index]
	return gate.duplicate(true) if gate is Dictionary else {}


func claim_hellgate_envelope() -> Dictionary:
	var reward_snapshot: Dictionary = get_hellgate_reward_snapshot()
	if not _safe_bool(reward_snapshot.get("daily_available", false)):
		return {"ok": false, "error": "not_available", "title": "HELLGATE", "body": "No Hellgate envelope is ready."}
	var granted_rewards: Array = _apply_reward_rows([{
		"label": "Hellgate Envelope",
		"amount": 1,
		"grant_kind": "profile_counter",
		"profile_key": "hellgate_envelope",
		"source": "hellgate_daily_claim",
	}])
	if granted_rewards.is_empty():
		return {"ok": false, "error": "grant_failed", "title": "HELLGATE", "body": "Could not claim the Hellgate envelope."}
	var state: Dictionary = _sanitize_hellgate_reward_state(player_profile.get("hellgate_reward_state", {}))
	state["daily_claimed"] = true
	player_profile["hellgate_reward_state"] = state
	save_game()
	player_profile_changed.emit()
	social_state_changed.emit()
	_emit_reward_side_effects(granted_rewards)
	return {
		"ok": true,
		"title": str(reward_snapshot.get("daily_title", "Participation Reward")),
		"body": "Hellgate Envelope x1 added to Inventory.",
		"reward": {"icon_frame_set": "item_icon", "icon_frame_name": "rewardicon_randombox.png", "name": "Hellgate Envelope", "amount": "x1"},
		"grants": granted_rewards,
	}


func open_hellgate_chest() -> Dictionary:
	var reward_snapshot: Dictionary = get_hellgate_reward_snapshot()
	if not _safe_bool(reward_snapshot.get("weekly_available", false)):
		return {}
	var reward: Dictionary = _as_dictionary(reward_snapshot.get("selected_chest_reward", {}))
	var granted_rewards: Array = _apply_reward_rows(reward.get("reward_rows", []))
	if granted_rewards.is_empty():
		return {}
	var state: Dictionary = _sanitize_hellgate_reward_state(player_profile.get("hellgate_reward_state", {}))
	var chest_index := clampi(_safe_int(reward.get("index", reward_snapshot.get("selected_chest", 0)), 0), 0, 3)
	var claimed_chests := _sanitize_hellgate_weekly_claimed_chests(state.get("weekly_claimed_chests", {}))
	claimed_chests[str(chest_index)] = true
	state["weekly_claimed_chests"] = claimed_chests
	state["weekly_claimed"] = _hellgate_all_weekly_chests_claimed(claimed_chests)
	player_profile["hellgate_reward_state"] = state
	save_game()
	player_profile_changed.emit()
	social_state_changed.emit()
	_emit_reward_side_effects(granted_rewards)
	return {
		"name": str(reward.get("title", "Hellgate Rewards")),
		"amount": "",
		"body": _reward_grant_summary(granted_rewards),
		"grants": granted_rewards,
		"icon_frame_set": str(reward.get("icon_frame_set", "item_icon")),
		"icon_frame_name": str(reward.get("icon_frame_name", "rewardicon_randombox.png")),
	}


func consume_hellgate_entry_cost() -> Dictionary:
	var gate := get_selected_hellgate_gate()
	if gate.is_empty():
		return {"ok": false, "error": "gate", "title": "HELLGATE", "body": "Select a Hellgate first."}
	var cost := maxi(_safe_int(gate.get("stamina_cost", 1), 1), 1)
	var result := spend_stamina("hell", cost, {"mode": "hellgate", "gate_id": int(gate.get("id", 0))})
	if not _safe_bool(result.get("ok", false)):
		return {
			"ok": false,
			"error": str(result.get("error", "not_enough_stamina")),
			"title": "HELLGATE",
			"body": str(result.get("body", "Not enough Hell Gauge.")),
			"spend": result,
		}
	social_state_changed.emit()
	return {
		"ok": true,
		"title": "HELLGATE",
		"body": "Hell Gauge spent.",
		"spend": result,
	}


func consume_hellgate_wine() -> bool:
	return _safe_bool(consume_hellgate_entry_cost().get("ok", false))


func build_hellgate_battle_config() -> Dictionary:
	var gate := get_selected_hellgate_gate()
	if gate.is_empty():
		return {}
	var party_cards := get_hellgate_party_cards()
	var payload := build_party_payload_from_cards(party_cards, CardSetCatalogScript.CATEGORY_HELLGATE)
	var gate_enemies: Array = []
	var gate_enemies_variant: Variant = gate.get("battle_enemies", [])
	if gate_enemies_variant is Array:
		gate_enemies = (gate_enemies_variant as Array).duplicate(true)
	var battle_stages: Array = []
	if gate_enemies.size() > 1:
		var first_wave: Array = []
		for index in range(gate_enemies.size() - 1):
			first_wave.append(_normalized_manual_enemy_stats(_as_dictionary(gate_enemies[index])))
		battle_stages.append(first_wave)
		battle_stages.append([_normalized_manual_enemy_stats(_as_dictionary(gate_enemies[gate_enemies.size() - 1]))])
	elif gate_enemies.size() == 1:
		battle_stages.append([_normalized_manual_enemy_stats(_as_dictionary(gate_enemies[0]))])
	return {
		"background_path": str(gate.get("battle_background_path", "res://ref/sprites/puzzle_bg_14.png")),
		"return_scene_path": "res://scenes/MainMenuIDAReconstruction.tscn",
		"use_legacy_random_chests": false,
		"mode_tag": "hellgate",
		"mode_gate_index": int(gate.get("id", 0)),
		"stamina_cost": maxi(_safe_int(gate.get("stamina_cost", 1), 1), 1),
		"hellgate": {
			"gate_id": int(gate.get("id", 0)),
			"difficulty_label": str(gate.get("difficulty_label", "")),
			"challenge_tier": str(gate.get("challenge_tier", "")),
			"recommended_force": maxi(_safe_int(gate.get("recommended_force", 0), 0), 0),
			"challenge_score": maxi(_safe_int(gate.get("challenge_score", 0), 0), 0),
			"timer_source": str(gate.get("timer_source", "")),
			"server_truth": str(gate.get("server_truth", "remake_authored")),
		},
		"entry_cost": {
			"resource_id": "hell",
			"amount": maxi(_safe_int(gate.get("stamina_cost", 1), 1), 1),
			"label": "Hell Gauge %d" % maxi(_safe_int(gate.get("stamina_cost", 1), 1), 1),
		},
		"hellgate_layout": true,
		"board_scale": 0.995,
		"board_offset": {"x": 2.0, "y": -1.0},
		"party_offset": {"x": 24.0, "y": 0.0},
		"party_payload": payload,
		"rewards": gate.get("battle_rewards", {"exp": 120, "gold": 1800}),
		"boss_stage_index": maxi(battle_stages.size() - 1, 0),
		"stages": battle_stages,
	}


func _hellgate_visible_battle_party_cards(party_cards: Array) -> Array:
	var strongest_by_color := {}
	for color in PARTY_ORDER:
		strongest_by_color[color] = null
	for card_variant in party_cards:
		if card_variant is not Dictionary:
			continue
		var card := card_catalog.enrich_owned_card(card_variant as Dictionary)
		for color in _card_type_colors(card):
			if not strongest_by_color.has(color):
				continue
			var current = strongest_by_color[color]
			if current == null or _party_card_score(card) > _party_card_score(current as Dictionary):
				strongest_by_color[color] = card.duplicate(true)
	var visible_cards: Array = []
	for color in PARTY_ORDER:
		var card = strongest_by_color[color]
		visible_cards.append(card.duplicate(true) if card is Dictionary else null)
	return visible_cards


func _party_card_score(card: Dictionary) -> int:
	return int(card.get("atk", 0)) + int(card.get("hp", 0))


func _normalized_manual_enemy_stats(enemy_data: Dictionary) -> Dictionary:
	var enemy := enemy_data.duplicate(true)
	var raw_health := maxi(_safe_int(enemy.get("raw_health", enemy.get("max_health", 1)), 1), 1)
	var raw_damage := maxi(_safe_int(enemy.get("raw_damage", enemy.get("damage", 0)), 0), 0)
	enemy["raw_health"] = raw_health
	enemy["max_health"] = raw_health
	enemy["raw_damage"] = raw_damage
	enemy["damage"] = raw_damage
	var timer := maxi(_safe_int(enemy.get("timer", enemy.get("timer_reset", 2)), 2), 1)
	enemy["timer"] = timer
	enemy["timer_reset"] = maxi(_safe_int(enemy.get("timer_reset", timer), timer), 1)
	return enemy


func set_guild_joined(joined: bool) -> void:
	guild_state["joined"] = joined
	guild_state["selected_mode"] = "joined"
	save_game()
	social_state_changed.emit()


func set_guild_selected_tab(tab_index: int) -> void:
	guild_state["selected_tab"] = clampi(tab_index, 0, 3)
	save_game()
	social_state_changed.emit()


func set_guild_selected_mode(_mode: String) -> void:
	guild_state["selected_mode"] = "joined"
	save_game()
	social_state_changed.emit()


func set_guild_badge_emblem(index: int) -> bool:
	var guild_info: Dictionary = _as_dictionary(guild_state.get("guild", {})).duplicate(true)
	guild_info["badge_emblem_index"] = clampi(index, 0, 19)
	guild_state["guild"] = guild_info
	save_game()
	social_state_changed.emit()
	return true


func set_guild_party_slot(slot_index: int, card_id: int, notify_change: bool = true) -> bool:
	return _set_social_party_slot(guild_party, slot_index, card_id, 4, notify_change)


func set_guild_explorer_party_slot(slot_index: int, card_id: int, notify_change: bool = true) -> bool:
	if is_guild_explorer_party_locked():
		return false
	return _set_social_party_slot(guild_explorer_party, slot_index, card_id, 4, notify_change)


func clear_guild_party_slot(slot_index: int, notify_change: bool = true) -> bool:
	if slot_index < 0 or slot_index >= guild_party.size():
		return false
	guild_party[slot_index] = null
	if notify_change:
		save_game()
		social_state_changed.emit()
	return true


func clear_guild_explorer_party_slot(slot_index: int, notify_change: bool = true) -> bool:
	if is_guild_explorer_party_locked():
		return false
	if slot_index < 0 or slot_index >= guild_explorer_party.size():
		return false
	guild_explorer_party[slot_index] = null
	if notify_change:
		save_game()
		social_state_changed.emit()
	return true


func auto_fill_guild_party() -> void:
	var defaults := _get_default_guild_party_cards()
	guild_party = _sanitize_social_party(defaults, 4, defaults)
	save_game()
	social_state_changed.emit()


func auto_fill_guild_explorer_party() -> bool:
	if is_guild_explorer_party_locked():
		return false
	var defaults := _get_default_guild_explorer_party_cards()
	guild_explorer_party = _sanitize_social_party(defaults, 4, defaults)
	save_game()
	social_state_changed.emit()
	return true


func get_guild_picker_candidates(reserved_slots: Array = []) -> Array:
	return _social_picker_candidates(guild_party, reserved_slots)


func get_guild_explorer_picker_candidates(reserved_slots: Array = []) -> Array:
	if is_guild_explorer_party_locked():
		return []
	return _social_picker_candidates(guild_explorer_party, reserved_slots)


func is_guild_explorer_party_locked() -> bool:
	return not _guild_explorer_locked_party_ids().is_empty()


func get_guild_explorer_locked_party_ids() -> Array:
	return _guild_explorer_locked_party_ids()


func is_owned_card_in_any_party(card_id: int) -> bool:
	if card_id <= 0:
		return false
	return not get_owned_card_party_memberships(card_id).is_empty()


func is_owned_card_locked_for_destruction(card_id: int) -> bool:
	if card_id <= 0:
		return false
	return _destructive_action_locked_owned_id_lookup().has(int(card_id))


func get_owned_card_party_memberships(card_id: int) -> Array:
	var target_id := int(card_id)
	var memberships: Array = []
	if target_id <= 0:
		return memberships
	if _party_card_id_lookup(active_party).has(target_id):
		memberships.append("PARTY")
	if _party_card_id_lookup(battle_party).has(target_id):
		memberships.append("BATTLE")
	if _party_card_id_lookup(hellgate_party).has(target_id):
		memberships.append("HELLGATE")
	if _party_card_id_lookup(guild_party).has(target_id):
		memberships.append("GUILD")
	if _party_card_id_lookup(guild_explorer_party).has(target_id):
		memberships.append("EXPLORER")
	if _guild_explorer_locked_party_id_lookup().has(target_id):
		memberships.append("EXPLORER LOCK")
	return memberships


func set_leader_card(card_id: int) -> Dictionary:
	if not set_party_slot_any(0, card_id, false):
		return {}
	save_game()
	party_changed.emit()
	return get_owned_card_by_id(card_id)


func join_recommended_guild(guild_index: int) -> Dictionary:
	var recommendations: Array = guild_state.get("recommended_guilds", [])
	if guild_index < 0 or guild_index >= recommendations.size():
		return {}
	var joined_guild: Dictionary = (recommendations[guild_index] as Dictionary).duplicate(true)
	var current_info: Dictionary = guild_state.get("guild", {}).duplicate(true)
	current_info["name"] = str(joined_guild.get("name", current_info.get("name", "GUILD")))
	current_info["level"] = int(joined_guild.get("level", current_info.get("level", 1)))
	current_info["member_count"] = int(joined_guild.get("member_count", current_info.get("member_count", 1)))
	current_info["max_members"] = int(joined_guild.get("max_members", current_info.get("max_members", 30)))
	current_info["master_name"] = "Guild Master"
	guild_state["guild"] = current_info
	guild_state["joined"] = true
	guild_state["selected_mode"] = "joined"
	save_game()
	social_state_changed.emit()
	return current_info


func build_guild_members_report() -> Dictionary:
	var snapshot := get_guild_state()
	var guild_info: Dictionary = _as_dictionary(snapshot.get("guild", {}))
	var lines: PackedStringArray = []
	lines.append("Guild: %s / Lv %d" % [
		str(guild_info.get("name", "GUILD")),
		int(guild_info.get("level", 1)),
	])
	lines.append("Master: %s" % str(guild_info.get("master_name", "Master")))
	for member_variant in snapshot.get("members", []):
		if member_variant is not Dictionary:
			continue
		var member := member_variant as Dictionary
		lines.append("%s / %s / Lv %d / Force %d" % [
			str(member.get("role", "MEMBER")),
			str(member.get("name", "Guild Member")),
			int(member.get("level", 1)),
			int(member.get("force", 0)),
		])
	return {
		"title": "GUILD MEMBERS",
		"body": "\n".join(lines),
	}


func build_guild_ranking_report() -> Dictionary:
	var snapshot := get_guild_state()
	var guild_info: Dictionary = _as_dictionary(snapshot.get("guild", {}))
	var lines: PackedStringArray = []
	lines.append("Guild ranking route")
	for ranking_variant in snapshot.get("ranking_rows", []):
		if ranking_variant is not Dictionary:
			continue
		var ranking := ranking_variant as Dictionary
		lines.append("#%d  %s  %s" % [
			int(ranking.get("rank", 0)),
			str(ranking.get("name", "Guild")),
			str(ranking.get("score", "0")),
		])
	if not guild_info.is_empty():
		lines.append("My guild: %s / Force %d" % [
			str(guild_info.get("name", "GUILD")),
			int(guild_info.get("party_force", get_guild_force())),
		])
	return {
		"title": "GUILD RANKING",
		"body": "\n".join(lines),
	}


func search_guild_recommendations() -> Dictionary:
	var recommendations: Array = guild_state.get("recommended_guilds", [])
	if recommendations.is_empty():
		recommendations = refresh_guild_recommendations()
	var lines: PackedStringArray = []
	lines.append("Guild search bridge")
	for guild_variant in recommendations:
		if guild_variant is not Dictionary:
			continue
		var guild := guild_variant as Dictionary
		lines.append("%s / Lv %d / %d-%d members" % [
			str(guild.get("name", "Guild")),
			int(guild.get("level", 1)),
			int(guild.get("member_count", 0)),
			int(guild.get("max_members", 30)),
		])
	return {
		"title": "GUILD SEARCH",
		"body": "\n".join(lines),
	}


func refresh_guild_recommendations() -> Array:
	var recommendations := _generate_guild_recommendations(int(guild_state.get("discover_refresh_count", 0)) + 1)
	guild_state["recommended_guilds"] = recommendations.duplicate(true)
	guild_state["discover_refresh_count"] = int(guild_state.get("discover_refresh_count", 0)) + 1
	save_game()
	social_state_changed.emit()
	return recommendations.duplicate(true)


func create_local_guild(guild_name: String = "", guild_intro: String = "", badge_index: int = -1) -> Dictionary:
	var cleaned_name := guild_name.strip_edges()
	if cleaned_name == "":
		cleaned_name = "%s Guild" % str(player_profile.get("username", "Player")).substr(0, 16)
	var cleaned_intro := guild_intro.strip_edges()
	if cleaned_intro == "":
		cleaned_intro = "A new guild rises. Rally your teams, build your crest, and take the battlefield."
	var guild_info: Dictionary = _as_dictionary(guild_state.get("guild", {})).duplicate(true)
	guild_info["name"] = cleaned_name.substr(0, 24)
	guild_info["level"] = 1
	guild_info["exp"] = 0
	guild_info["exp_max"] = 2400
	guild_info["contribution"] = 0
	guild_info["member_count"] = 1
	guild_info["max_members"] = max(int(guild_info.get("max_members", 30)), 10)
	guild_info["master_name"] = str(player_profile.get("username", "Player"))
	guild_info["intro"] = cleaned_intro.substr(0, 140)
	guild_info["guild_monster_name"] = "Relic Hatchling"
	if badge_index >= 0:
		guild_info["badge_emblem_index"] = clampi(badge_index, 0, 19)
	guild_state["guild"] = guild_info
	guild_state["joined"] = true
	guild_state["selected_mode"] = "joined"
	guild_state["selected_tab"] = 0
	guild_state["upgrades"] = _new_guild_upgrade_state()
	guild_state["explorer"] = _new_guild_explorer_state()
	guild_state["members"] = [
		{
			"name": str(player_profile.get("username", "Player")),
			"role": "MASTER",
			"level": int(player_profile.get("level", 1)),
			"force": get_party_totals().get("atk", 0) + get_party_totals().get("hp", 0),
		}
	]
	save_game()
	social_state_changed.emit()
	return guild_info.duplicate(true)


func update_guild_profile(guild_name: String, guild_intro: String, badge_index: int = -1) -> Dictionary:
	var guild_info: Dictionary = _as_dictionary(guild_state.get("guild", {})).duplicate(true)
	if guild_info.is_empty():
		return {}
	var cleaned_name := guild_name.strip_edges()
	if cleaned_name == "":
		cleaned_name = str(guild_info.get("name", "GUILD"))
	var cleaned_intro := guild_intro.strip_edges()
	if cleaned_intro == "":
		cleaned_intro = str(guild_info.get("intro", "A new guild rises."))
	guild_info["name"] = cleaned_name.substr(0, 24)
	guild_info["intro"] = cleaned_intro.substr(0, 140)
	if badge_index >= 0:
		guild_info["badge_emblem_index"] = clampi(badge_index, 0, 19)
	guild_state["guild"] = guild_info
	save_game()
	social_state_changed.emit()
	return guild_info.duplicate(true)


func get_guild_explorer_snapshot() -> Dictionary:
	var explorer_state := _mirror_primary_guild_explorer_slot_state(_as_dictionary(guild_state.get("explorer", {})).duplicate(true))
	var upgrade_snapshot := get_guild_upgrade_snapshot()
	var effects: Dictionary = _as_dictionary(upgrade_snapshot.get("effects", {}))
	var levels := _as_dictionary(upgrade_snapshot.get("levels", {}))
	var unlocked_slot_count := _guild_explorer_unlocked_slot_count(levels)
	var now_unix: int = int(Time.get_unix_time_from_system())
	var effective_party_force := _get_effective_guild_explorer_force()
	var mission_rows: Array = []
	for mission_index in range(GUILD_EXPLORER_MISSIONS.size()):
		var mission := _resolve_guild_explorer_mission(_as_dictionary(GUILD_EXPLORER_MISSIONS[mission_index]), effects, effective_party_force)
		if mission.is_empty():
			continue
		mission_rows.append({
			"index": mission_index,
			"id": str(mission.get("id", "")),
			"title": str(mission.get("title", "MISSION")),
			"tier": str(mission.get("tier", "")),
			"tag": str(mission.get("tag", "")),
			"description": str(mission.get("description", "")),
			"bonus_text": str(mission.get("bonus_text", "")),
			"hours": float(mission.get("hours", 1.0)),
			"duration_seconds": _safe_int(mission.get("duration_seconds", 3600), 3600),
			"duration_text": str(mission.get("duration_text", "1h")),
			"force_requirement": _safe_int(mission.get("force_requirement", 0), 0),
			"base_reward_rows": (mission.get("base_reward_rows", []) as Array).duplicate(true) if mission.get("base_reward_rows", []) is Array else [],
			"base_reward_preview": (mission.get("base_reward_preview", []) as Array).duplicate(true) if mission.get("base_reward_preview", []) is Array else [],
			"base_reward_text": str(mission.get("base_reward_text", "")),
			"bonus_reward_rows": (mission.get("bonus_reward_rows", []) as Array).duplicate(true) if mission.get("bonus_reward_rows", []) is Array else [],
			"bonus_reward_preview": (mission.get("bonus_reward_preview", []) as Array).duplicate(true) if mission.get("bonus_reward_preview", []) is Array else [],
			"bonus_reward_text": str(mission.get("bonus_reward_text", "")),
			"bonus_haul": _as_dictionary(mission.get("bonus_haul", {})).duplicate(true),
			"perfect_expedition": _safe_bool(mission.get("perfect_expedition", false)),
			"reward_rows": (mission.get("reward_rows", []) as Array).duplicate(true) if mission.get("reward_rows", []) is Array else [],
			"reward_preview": (mission.get("reward_preview", []) as Array).duplicate(true) if mission.get("reward_preview", []) is Array else [],
			"reward_text": str(mission.get("reward_text", "")),
		})
	var board_rotation := _safe_int(explorer_state.get("mission_board_rotation", 0), 0)
	var board_entries: Array = []
	for mission_index in _guild_explorer_board_indices(board_rotation):
		if mission_index < 0 or mission_index >= mission_rows.size():
			continue
		var board_row := _as_dictionary(mission_rows[mission_index]).duplicate(true)
		board_row["board_position"] = board_entries.size()
		board_entries.append(board_row)
	var stored_slots: Array = explorer_state.get("slots", [])
	var slot_rows: Array = []
	for slot_index in range(GUILD_EXPLORER_MAX_SLOTS):
		var slot_state := _sanitize_guild_explorer_slot_state(stored_slots[slot_index] if slot_index < stored_slots.size() else {})
		slot_rows.append(_build_guild_explorer_slot_snapshot(slot_state, mission_rows, now_unix, effective_party_force, unlocked_slot_count, slot_index, board_rotation))
	var primary_slot := _as_dictionary(slot_rows[0] if not slot_rows.is_empty() else {})
	var selected_slot := clampi(_safe_int(explorer_state.get("selected_slot", 0), 0), 0, GUILD_EXPLORER_MAX_SLOTS - 1)
	if selected_slot >= unlocked_slot_count:
		selected_slot = 0
	return {
		"missions": mission_rows,
		"mission_board": {
			"rotation_index": board_rotation,
			"refresh_count": _safe_int(explorer_state.get("mission_board_refresh_count", 0), 0),
			"last_refresh_at": _safe_int(explorer_state.get("mission_board_last_refresh_at", 0), 0),
			"can_refresh": true,
			"method_name": "refresh_guild_explorer_mission_board",
			"entries": board_entries,
		},
		"mission_refresh_state": {
			"rotation_index": board_rotation,
			"refresh_count": _safe_int(explorer_state.get("mission_board_refresh_count", 0), 0),
			"last_refresh_at": _safe_int(explorer_state.get("mission_board_last_refresh_at", 0), 0),
			"can_refresh": true,
		},
		"selected_slot": selected_slot,
		"slot_count": GUILD_EXPLORER_MAX_SLOTS,
		"unlocked_slot_count": unlocked_slot_count,
		"slot_unlock": _guild_explorer_slot_unlock_snapshot(levels),
		"slots": slot_rows,
		"selected_mission": _safe_int(primary_slot.get("selected_mission", 0), 0),
		"selected_mission_data": _as_dictionary(primary_slot.get("selected_mission_data", {})).duplicate(true),
		"active": _safe_bool(primary_slot.get("active", false)),
		"ready": _safe_bool(primary_slot.get("ready", false)),
		"ready_at": _safe_int(primary_slot.get("ready_at", 0), 0),
		"remaining_seconds": _safe_int(primary_slot.get("remaining_seconds", 0), 0),
		"locked_party_ids": _sanitize_owned_card_id_array(primary_slot.get("locked_party_ids", [])),
		"locked_party_cards": _duplicate_card_array(primary_slot.get("locked_party_cards", [])),
		"party_locked": is_guild_explorer_party_locked(),
		"party_force": get_guild_explorer_force(),
		"effective_party_force": effective_party_force,
		"upgrade_effects": effects,
		"active_mission": _as_dictionary(primary_slot.get("active_mission", {})).duplicate(true),
		"can_dispatch": _safe_bool(primary_slot.get("can_dispatch", false)),
	}


func set_guild_explorer_selected_mission(mission_index: int, slot_index: int = 0) -> void:
	var explorer_state := _mirror_primary_guild_explorer_slot_state(_as_dictionary(guild_state.get("explorer", {})).duplicate(true))
	var target_slot := clampi(slot_index, 0, GUILD_EXPLORER_MAX_SLOTS - 1)
	if target_slot >= _guild_explorer_unlocked_slot_count(_as_dictionary(guild_state.get("upgrades", {}))):
		return
	var slots: Array = explorer_state.get("slots", [])
	var slot_state := _sanitize_guild_explorer_slot_state(slots[target_slot] if target_slot < slots.size() else {})
	if _safe_bool(slot_state.get("active", false)):
		return
	slot_state["selected_mission"] = clampi(mission_index, 0, max(GUILD_EXPLORER_MISSIONS.size() - 1, 0))
	while slots.size() < GUILD_EXPLORER_MAX_SLOTS:
		slots.append(_new_guild_explorer_slot_state())
	slots[target_slot] = slot_state
	explorer_state["slots"] = slots
	explorer_state["selected_slot"] = target_slot
	guild_state["explorer"] = _mirror_primary_guild_explorer_slot_state(explorer_state)
	save_game()
	social_state_changed.emit()


func set_guild_explorer_selected_slot(slot_index: int) -> Dictionary:
	var explorer_state := _mirror_primary_guild_explorer_slot_state(_as_dictionary(guild_state.get("explorer", {})).duplicate(true))
	var target_slot := clampi(slot_index, 0, GUILD_EXPLORER_MAX_SLOTS - 1)
	var unlocked_slot_count := _guild_explorer_unlocked_slot_count(_as_dictionary(guild_state.get("upgrades", {})))
	if target_slot >= unlocked_slot_count:
		return {
			"title": "EXPLORER TEAM",
			"body": "Unlock Expedition Lv %d to open the second explorer slot." % GUILD_EXPLORER_SECOND_SLOT_UNLOCK_LEVEL,
			"error": "slot_locked",
			"slot_unlock": _guild_explorer_slot_unlock_snapshot(),
		}
	explorer_state["selected_slot"] = target_slot
	guild_state["explorer"] = _mirror_primary_guild_explorer_slot_state(explorer_state)
	save_game()
	social_state_changed.emit()
	return {
		"title": "EXPLORER TEAM",
		"body": "%s selected." % _guild_explorer_slot_label(target_slot),
		"selected_slot": target_slot,
		"snapshot": get_guild_explorer_snapshot(),
	}


func refresh_guild_explorer_mission_board() -> Dictionary:
	var explorer_state := _mirror_primary_guild_explorer_slot_state(_as_dictionary(guild_state.get("explorer", {})).duplicate(true))
	explorer_state["mission_board_rotation"] = _safe_int(explorer_state.get("mission_board_rotation", 0), 0) + 1
	explorer_state["mission_board_refresh_count"] = _safe_int(explorer_state.get("mission_board_refresh_count", 0), 0) + 1
	explorer_state["mission_board_last_refresh_at"] = int(Time.get_unix_time_from_system())
	guild_state["explorer"] = _mirror_primary_guild_explorer_slot_state(explorer_state)
	save_game()
	social_state_changed.emit()
	var snapshot := get_guild_explorer_snapshot()
	return {
		"title": "EXPLORER BOARD",
		"body": "Mission board refreshed for the next expedition pick.",
		"snapshot": snapshot,
		"mission_board": _as_dictionary(snapshot.get("mission_board", {})).duplicate(true),
	}


func start_guild_explorer_dispatch(mission_index: int = -1, slot_index: int = 0) -> Dictionary:
	var snapshot := get_guild_explorer_snapshot()
	var target_slot := clampi(slot_index, 0, GUILD_EXPLORER_MAX_SLOTS - 1)
	if target_slot >= _safe_int(snapshot.get("unlocked_slot_count", 1), 1):
		return {
			"title": "EXPLORER TEAM",
			"body": "Unlock Expedition Lv %d to open the second explorer slot." % GUILD_EXPLORER_SECOND_SLOT_UNLOCK_LEVEL,
			"error": "slot_locked",
			"slot_unlock": _as_dictionary(snapshot.get("slot_unlock", {})).duplicate(true),
		}
	var slot_rows: Array = snapshot.get("slots", [])
	var slot_snapshot := _as_dictionary(slot_rows[target_slot] if target_slot < slot_rows.size() else {})
	if _safe_bool(slot_snapshot.get("active", false)):
		return {
			"title": "EXPLORER TEAM",
			"body": "%s is already out on a mission." % str(slot_snapshot.get("slot_label", _guild_explorer_slot_label(target_slot))),
			"error": "active",
		}
	var selected_index := clampi(mission_index if mission_index >= 0 else _safe_int(slot_snapshot.get("selected_mission", snapshot.get("selected_mission", 0)), 0), 0, max(GUILD_EXPLORER_MISSIONS.size() - 1, 0))
	var missions: Array = snapshot.get("missions", [])
	var mission := _as_dictionary(missions[selected_index] if selected_index < missions.size() else {})
	if mission.is_empty():
		return {}
	var required_force := _safe_int(mission.get("force_requirement", 0), 0)
	var party_force := _safe_int(snapshot.get("effective_party_force", _get_effective_guild_explorer_force()), _get_effective_guild_explorer_force())
	if party_force < required_force:
		return {
			"title": "EXPLORER TEAM",
			"body": "Need %d force to dispatch this mission." % required_force,
			"error": "force",
		}
	var locked_party_ids := _sanitize_owned_card_id_array(_social_party_ids(guild_explorer_party))
	if locked_party_ids.is_empty():
		return {
			"title": "EXPLORER TEAM",
			"body": "Assign at least one explorer card before dispatch.",
			"error": "party_empty",
		}
	var now_unix: int = int(Time.get_unix_time_from_system())
	var explorer_state := _mirror_primary_guild_explorer_slot_state(_as_dictionary(guild_state.get("explorer", {})).duplicate(true))
	var stored_slots: Array = explorer_state.get("slots", [])
	while stored_slots.size() < GUILD_EXPLORER_MAX_SLOTS:
		stored_slots.append(_new_guild_explorer_slot_state())
	var slot_state := _sanitize_guild_explorer_slot_state(stored_slots[target_slot])
	slot_state["selected_mission"] = selected_index
	slot_state["active"] = true
	slot_state["mission_id"] = str(mission.get("id", ""))
	slot_state["started_at"] = now_unix
	slot_state["ready_at"] = now_unix + _safe_int(mission.get("duration_seconds", 3600), 3600)
	slot_state["resolved_reward_rows"] = _sanitize_reward_row_array(mission.get("reward_rows", []))
	slot_state["resolved_base_reward_rows"] = _sanitize_reward_row_array(mission.get("base_reward_rows", []))
	slot_state["resolved_bonus_reward_rows"] = _sanitize_reward_row_array(mission.get("bonus_reward_rows", []))
	slot_state["resolved_hours"] = float(mission.get("hours", 1.0))
	slot_state["resolved_duration_seconds"] = _safe_int(mission.get("duration_seconds", 3600), 3600)
	slot_state["resolved_force_requirement"] = required_force
	slot_state["resolved_title"] = str(mission.get("title", "MISSION"))
	slot_state["resolved_tier"] = str(mission.get("tier", ""))
	slot_state["resolved_tag"] = str(mission.get("tag", ""))
	slot_state["resolved_description"] = str(mission.get("description", ""))
	slot_state["resolved_bonus_text"] = str(mission.get("bonus_text", ""))
	slot_state["effective_force_at_dispatch"] = party_force
	slot_state["locked_party_ids"] = locked_party_ids
	slot_state["resolved_bonus_haul"] = _sanitize_guild_explorer_bonus_haul(mission.get("bonus_haul", {}))
	stored_slots[target_slot] = slot_state
	explorer_state["slots"] = stored_slots
	explorer_state["selected_slot"] = target_slot
	guild_state["explorer"] = _mirror_primary_guild_explorer_slot_state(explorer_state)
	save_game()
	social_state_changed.emit()
	var updated_snapshot := get_guild_explorer_snapshot()
	var bonus_haul := _as_dictionary(mission.get("bonus_haul", {}))
	var body_lines: PackedStringArray = []
	body_lines.append("%s dispatched from %s for %s." % [
		str(mission.get("title", "MISSION")),
		_guild_explorer_slot_label(target_slot),
		str(mission.get("duration_text", "1h")),
	])
	body_lines.append(str(mission.get("bonus_text", "")))
	if _safe_bool(bonus_haul.get("eligible", false)):
		body_lines.append(str(bonus_haul.get("summary_text", "")))
	body_lines.append("Explorer cards are locked until you claim rewards or recall the team.")
	return {
		"title": "EXPLORER TEAM",
		"body": "\n".join(body_lines),
		"slot_index": target_slot,
		"slot_label": _guild_explorer_slot_label(target_slot),
		"mission_id": str(mission.get("id", "")),
		"mission_tier": str(mission.get("tier", "")),
		"mission_tag": str(mission.get("tag", "")),
		"mission_bonus_text": str(mission.get("bonus_text", "")),
		"reward_rows": _sanitize_reward_row_array(mission.get("reward_rows", [])),
		"reward_preview": _reward_rows_preview(mission.get("reward_rows", [])),
		"base_reward_rows": _sanitize_reward_row_array(mission.get("base_reward_rows", [])),
		"base_reward_preview": _reward_rows_preview(mission.get("base_reward_rows", [])),
		"bonus_reward_rows": _sanitize_reward_row_array(mission.get("bonus_reward_rows", [])),
		"bonus_reward_preview": _reward_rows_preview(mission.get("bonus_reward_rows", [])),
		"bonus_haul": bonus_haul.duplicate(true),
		"perfect_expedition": _safe_bool(mission.get("perfect_expedition", false)),
		"snapshot": updated_snapshot,
	}


func claim_guild_explorer_return(slot_index: int = 0) -> Dictionary:
	var snapshot := get_guild_explorer_snapshot()
	var target_slot := clampi(slot_index, 0, GUILD_EXPLORER_MAX_SLOTS - 1)
	var slot_rows: Array = snapshot.get("slots", [])
	var slot_snapshot := _as_dictionary(slot_rows[target_slot] if target_slot < slot_rows.size() else {})
	if not _safe_bool(slot_snapshot.get("ready", false)):
		return {}
	var mission: Dictionary = _as_dictionary(slot_snapshot.get("active_mission", {}))
	var reward_rows: Array = _sanitize_reward_row_array(mission.get("reward_rows", []))
	var granted_rewards: Array = _apply_reward_rows(reward_rows)
	var explorer_state := _mirror_primary_guild_explorer_slot_state(_as_dictionary(guild_state.get("explorer", {})).duplicate(true))
	var stored_slots: Array = explorer_state.get("slots", [])
	while stored_slots.size() < GUILD_EXPLORER_MAX_SLOTS:
		stored_slots.append(_new_guild_explorer_slot_state())
	var reset_slot := _new_guild_explorer_slot_state()
	reset_slot["selected_mission"] = _safe_int(slot_snapshot.get("selected_mission", 0), 0)
	reset_slot["last_returned_at"] = int(Time.get_unix_time_from_system())
	stored_slots[target_slot] = reset_slot
	explorer_state["slots"] = stored_slots
	explorer_state["selected_slot"] = target_slot
	guild_state["explorer"] = _mirror_primary_guild_explorer_slot_state(explorer_state)
	save_game()
	player_profile_changed.emit()
	social_state_changed.emit()
	_emit_reward_side_effects(granted_rewards)
	var updated_snapshot := get_guild_explorer_snapshot()
	var bonus_haul := _as_dictionary(mission.get("bonus_haul", {}))
	var body_lines: PackedStringArray = []
	body_lines.append("%s / %s / %s" % [
		str(mission.get("title", "MISSION")),
		str(mission.get("tier", "MISSION")),
		str(mission.get("tag", "")),
	])
	body_lines.append(str(mission.get("description", "")))
	if _safe_bool(bonus_haul.get("eligible", false)):
		body_lines.append(str(bonus_haul.get("summary_text", "")))
	body_lines.append("")
	body_lines.append(_reward_grant_summary(granted_rewards))
	return {
		"title": "EXPLORER TEAM",
		"body": "\n".join(body_lines),
		"slot_index": target_slot,
		"slot_label": str(slot_snapshot.get("slot_label", _guild_explorer_slot_label(target_slot))),
		"mission_id": str(mission.get("id", "")),
		"mission_tier": str(mission.get("tier", "")),
		"mission_tag": str(mission.get("tag", "")),
		"mission_bonus_text": str(mission.get("bonus_text", "")),
		"reward_rows": reward_rows,
		"reward_preview": _reward_rows_preview(reward_rows),
		"base_reward_rows": _sanitize_reward_row_array(mission.get("base_reward_rows", [])),
		"base_reward_preview": _reward_rows_preview(mission.get("base_reward_rows", [])),
		"bonus_reward_rows": _sanitize_reward_row_array(mission.get("bonus_reward_rows", [])),
		"bonus_reward_preview": _reward_rows_preview(mission.get("bonus_reward_rows", [])),
		"bonus_haul": bonus_haul.duplicate(true),
		"perfect_expedition": _safe_bool(mission.get("perfect_expedition", false)),
		"grants": granted_rewards,
		"snapshot": updated_snapshot,
	}


func recall_guild_explorer_team(slot_index: int = 0) -> Dictionary:
	var snapshot := get_guild_explorer_snapshot()
	var target_slot := clampi(slot_index, 0, GUILD_EXPLORER_MAX_SLOTS - 1)
	var slot_rows: Array = snapshot.get("slots", [])
	var slot_snapshot := _as_dictionary(slot_rows[target_slot] if target_slot < slot_rows.size() else {})
	if _safe_bool(slot_snapshot.get("ready", false)):
		return {
			"title": "EXPLORER TEAM",
			"body": "This team has returned. Claim rewards to unlock the explorer party.",
			"error": "ready",
		}
	if not _safe_bool(slot_snapshot.get("active", false)):
		return {
			"title": "EXPLORER TEAM",
			"body": "No explorer team is out from this bay.",
			"error": "inactive",
		}
	var mission := _as_dictionary(slot_snapshot.get("active_mission", {}))
	var explorer_state := _mirror_primary_guild_explorer_slot_state(_as_dictionary(guild_state.get("explorer", {})).duplicate(true))
	var stored_slots: Array = explorer_state.get("slots", [])
	while stored_slots.size() < GUILD_EXPLORER_MAX_SLOTS:
		stored_slots.append(_new_guild_explorer_slot_state())
	var reset_slot := _new_guild_explorer_slot_state()
	reset_slot["selected_mission"] = _safe_int(slot_snapshot.get("selected_mission", 0), 0)
	reset_slot["last_returned_at"] = int(Time.get_unix_time_from_system())
	stored_slots[target_slot] = reset_slot
	explorer_state["slots"] = stored_slots
	explorer_state["selected_slot"] = target_slot
	guild_state["explorer"] = _mirror_primary_guild_explorer_slot_state(explorer_state)
	save_game()
	social_state_changed.emit()
	return {
		"title": "EXPLORER TEAM",
		"body": "%s recalled from %s.\nNo expedition rewards were claimed." % [
			str(mission.get("title", "MISSION")),
			str(slot_snapshot.get("slot_label", _guild_explorer_slot_label(target_slot))),
		],
		"slot_index": target_slot,
		"slot_label": str(slot_snapshot.get("slot_label", _guild_explorer_slot_label(target_slot))),
		"mission_id": str(mission.get("id", "")),
		"snapshot": get_guild_explorer_snapshot(),
	}


func claim_guild_attendance_reward() -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	if _safe_bool(guild_state.get("attendance_claimed", false)):
		return {
			"title": "GUILD ATTENDANCE",
			"body": "Guild attendance reward already claimed for this daily reset.",
			"already_claimed": true,
		}
	var upgrade_effects := _as_dictionary(get_guild_upgrade_snapshot().get("effects", {}))
	var logistics_effects := _as_dictionary(upgrade_effects.get("logistics", {}))
	var bonus_battle_coin := _safe_int(logistics_effects.get("attendance_battle_coin_bonus", 0), 0)
	player_profile["battle_coin"] = int(player_profile.get("battle_coin", 0)) + 80 + bonus_battle_coin
	guild_state["attendance_claimed"] = true
	guild_state["attendance_reset_stamp"] = get_local_daily_reset_stamp(_daily_profile_reset_hour())
	save_game()
	player_profile_changed.emit()
	social_state_changed.emit()
	return {
		"title": "GUILD ATTENDANCE",
		"body": "Guild attendance granted battle coin and checked in your guild for the day.",
		"amount": 80 + bonus_battle_coin,
	}


func donate_to_guild() -> Dictionary:
	var donation_cost := 10000
	if int(player_profile.get("gold", 0)) < donation_cost:
		return {}
	player_profile["gold"] = int(player_profile.get("gold", 0)) - donation_cost
	var guild_info: Dictionary = _as_dictionary(guild_state.get("guild", {})).duplicate(true)
	var upgrade_effects := _as_dictionary(get_guild_upgrade_snapshot().get("effects", {}))
	var logistics_effects := _as_dictionary(upgrade_effects.get("logistics", {}))
	var logistics_bonus := _safe_int(logistics_effects.get("donation_contribution_bonus", 0), 0)
	var contribution_gain := 45 + logistics_bonus
	guild_info["contribution"] = maxi(_safe_int(guild_info.get("contribution", 0), 0), 0) + contribution_gain
	guild_info = _apply_guild_exp_gain(guild_info, 1200)
	guild_state["guild"] = guild_info
	save_game()
	player_profile_changed.emit()
	social_state_changed.emit()
	var upgrade_snapshot := get_guild_upgrade_snapshot()
	return {
		"title": "GUILD DONATION",
		"body": "Donation funded the guild and raised contribution for upgrades.",
		"cost": donation_cost,
		"contribution_gain": contribution_gain,
		"contribution": _safe_int(guild_info.get("contribution", 0), 0),
		"guild_exp": _safe_int(guild_info.get("exp", 0), 0),
		"guild_exp_max": _safe_int(guild_info.get("exp_max", 1), 1),
		"snapshot": upgrade_snapshot,
	}


func _guild_war_recent_log_limit() -> int:
	return 10


func _sanitize_guild_war_recent_logs(logs_variant: Variant, limit: int = -1) -> Array:
	var capped_limit := _guild_war_recent_log_limit() if limit <= 0 else limit
	var logs: Array = []
	if logs_variant is Array:
		for log_variant in logs_variant:
			var log_entry := _as_dictionary(log_variant)
			if log_entry.is_empty():
				continue
			logs.append({
				"unix": maxi(_safe_int(log_entry.get("unix", 0), 0), 0),
				"message": str(log_entry.get("message", "")).strip_edges(),
				"kind": str(log_entry.get("kind", "info")).strip_edges(),
				"match_id": str(log_entry.get("match_id", "")).strip_edges(),
			})
			if logs.size() >= capped_limit:
				break
	return logs


func _guild_war_append_log(logs_variant: Variant, message: String, kind: String = "info", match_id: String = "") -> Array:
	var logs := _sanitize_guild_war_recent_logs(logs_variant)
	var cleaned_message := message.strip_edges()
	if cleaned_message == "":
		return logs
	logs.append({
		"unix": int(Time.get_unix_time_from_system()),
		"message": cleaned_message,
		"kind": kind.strip_edges(),
		"match_id": match_id.strip_edges(),
	})
	while logs.size() > _guild_war_recent_log_limit():
		logs.remove_at(0)
	return logs


func _reset_guild_war_weekly_state(war_info: Dictionary, weekly_reset_stamp: String) -> Dictionary:
	var result := war_info.duplicate(true)
	result["reward_reset_week_stamp"] = weekly_reset_stamp
	result["reward_claimed"] = false
	result["weekly_matches"] = 0
	result["weekly_wins"] = 0
	result["weekly_losses"] = 0
	result["weekly_total_damage"] = 0
	result["weekly_boss_damage"] = 0
	result["weekly_best_damage"] = 0
	result["active_match_id"] = ""
	result["last_match_id"] = ""
	result["last_battle_unix"] = 0
	result["last_result"] = {}
	result["result_checked"] = false
	var max_stones := maxi(_safe_int(result.get("max_guild_stone", 0), 0), 0)
	if max_stones > 0:
		result["guild_stone"] = max_stones
	result["recent_logs"] = _guild_war_append_log([], "New guild-war week opened.", "season")
	return result


func _guild_war_tier_snapshot(war_info: Dictionary, upgrade_snapshot: Dictionary) -> Dictionary:
	var guild_level := maxi(_safe_int(upgrade_snapshot.get("guild_level", _as_dictionary(guild_state.get("guild", {})).get("level", 1)), 1), 1)
	var upgrade_levels := _as_dictionary(upgrade_snapshot.get("levels", {}))
	var war_upgrade_level := maxi(_safe_int(upgrade_levels.get("war", 0), 0), 0)
	var selected := _as_dictionary(GUILD_WAR_TIER_ROWS[0]).duplicate(true)
	for row_variant: Variant in GUILD_WAR_TIER_ROWS:
		var row := _as_dictionary(row_variant)
		if guild_level >= _safe_int(row.get("min_level", 1), 1):
			selected = row.duplicate(true)
	selected["guild_level"] = guild_level
	selected["war_upgrade_level"] = war_upgrade_level
	selected["boss_hp"] = maxi(_safe_int(selected.get("boss_hp", 1), 1) + (war_upgrade_level * 750), 1)
	selected["boss_damage"] = maxi(_safe_int(selected.get("boss_damage", 1), 1) + (war_upgrade_level * 110), 1)
	selected["recommended_force"] = maxi(_safe_int(selected.get("recommended_force", 1), 1) + (war_upgrade_level * 650), 1)
	selected["scout_damage"] = maxi(_safe_int(selected.get("scout_damage", 1), 1) + (war_upgrade_level * 35), 1)
	selected["source"] = "guild_tier_ladder"
	selected["enemy_level"] = maxi(_safe_int(war_info.get("guildmon_level", guild_level), guild_level), 1)
	return selected


func _guild_war_boss_max_health(war_info: Dictionary, upgrade_snapshot: Dictionary) -> int:
	var configured := maxi(_safe_int(war_info.get("boss_max_health", 6050), 6050), 1)
	var tier := _guild_war_tier_snapshot(war_info, upgrade_snapshot)
	return maxi(configured, _safe_int(tier.get("boss_hp", configured), configured))


func _risk_label_for_force(current_force: int, recommended_force: int) -> String:
	var safe_recommended := maxi(recommended_force, 1)
	var ratio := float(maxi(current_force, 0)) / float(safe_recommended)
	if ratio >= 1.35:
		return "LOW"
	if ratio >= 1.0:
		return "FAIR"
	if ratio >= 0.72:
		return "DANGER"
	return "SEVERE"


func _guild_war_boss_remaining_health(war_info: Dictionary, upgrade_snapshot: Dictionary) -> int:
	var max_health := _guild_war_boss_max_health(war_info, upgrade_snapshot)
	var damage := maxi(_safe_int(war_info.get("weekly_boss_damage", 0), 0), 0)
	return clampi(max_health - damage, 0, max_health)


func _guild_war_match_id() -> String:
	var guid_fragment := save_guid.substr(0, 8) if save_guid.length() >= 8 else "local"
	return "guild_%s_%d" % [guid_fragment, int(Time.get_unix_time_from_system())]


func claim_guild_war_reward() -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	var upgrade_snapshot := get_guild_upgrade_snapshot()
	var war_snapshot := _build_guild_war_snapshot(upgrade_snapshot)
	var war_info: Dictionary = _as_dictionary(guild_state.get("war", {})).duplicate(true)
	if _safe_bool(war_info.get("reward_claimed", false)):
		return {
			"title": "GUILD WAR",
			"body": "Guild war weekly reward already claimed for this reset.",
			"already_claimed": true,
			"war_snapshot": war_snapshot,
		}
	if not _safe_bool(war_snapshot.get("reward_available", false)):
		return {
			"title": "GUILD WAR",
			"body": "Fight in Guild War and deal damage before claiming the weekly reward.",
			"not_available": true,
			"war_snapshot": war_snapshot,
		}
	var reward_rows := _sanitize_reward_row_array(war_snapshot.get("reward_rows", []))
	var granted_rewards := _apply_reward_rows(reward_rows)
	if granted_rewards.is_empty():
		return {}
	war_info["reward_claimed"] = true
	war_info["reward_reset_week_stamp"] = get_local_weekly_reset_stamp(_weekly_profile_reset_iso_weekday(), _weekly_profile_reset_hour())
	war_info["recent_logs"] = _guild_war_append_log(war_info.get("recent_logs", []), "Claimed the weekly guild-war chest.", "reward")
	guild_state["war"] = war_info
	save_game()
	player_profile_changed.emit()
	social_state_changed.emit()
	var gem_amount := 0
	var battle_coin_amount := 0
	for grant_variant in granted_rewards:
		var grant := _as_dictionary(grant_variant)
		if str(grant.get("profile_key", "")) == "gems":
			gem_amount += _safe_int(grant.get("amount", 0), 0)
		elif str(grant.get("profile_key", "")) == "battle_coin":
			battle_coin_amount += _safe_int(grant.get("amount", 0), 0)
	var updated_war_snapshot := _build_guild_war_snapshot(get_guild_upgrade_snapshot())
	return {
		"title": "GUILD WAR",
		"body": "Weekly guild-war reward granted.\n%s" % _reward_grant_summary(granted_rewards),
		"reward_rows": reward_rows,
		"reward_preview": _reward_rows_preview(reward_rows),
		"reward_notes": war_snapshot.get("reward_notes", []).duplicate(true) if war_snapshot.get("reward_notes", []) is Array else [],
		"upgrade_benefits": war_snapshot.get("upgrade_benefits", []).duplicate(true) if war_snapshot.get("upgrade_benefits", []) is Array else [],
		"war_snapshot": updated_war_snapshot,
		"grants": granted_rewards,
		"gems": gem_amount,
		"battle_coin": battle_coin_amount,
	}


func build_guild_war_result_report() -> Dictionary:
	var snapshot := get_guild_state()
	var war_snapshot: Dictionary = _as_dictionary(snapshot.get("war_snapshot", snapshot.get("war", {}))).duplicate(true)
	var stored_war: Dictionary = _as_dictionary(guild_state.get("war", {})).duplicate(true)
	stored_war["result_checked"] = true
	guild_state["war"] = stored_war
	save_game()
	social_state_changed.emit()
	var body_lines: PackedStringArray = []
	body_lines.append(str(war_snapshot.get("result_note", "Guild result scene routes back through the guild war shell.")))
	body_lines.append("Enemy Guild: %s (Lv %d)" % [
		str(war_snapshot.get("enemy_guild_name", "Enemy Guild")),
		_safe_int(war_snapshot.get("enemy_guild_level", 1), 1),
	])
	body_lines.append("Guildmon: %s Lv %d" % [
		str(_as_dictionary(war_snapshot.get("guild_monster_snapshot", {})).get("name", war_snapshot.get("guildmon_name", "Guildmon"))),
		_safe_int(_as_dictionary(war_snapshot.get("guild_monster_snapshot", {})).get("empowered_level", war_snapshot.get("guildmon_level", 1)), 1),
	])
	body_lines.append(str(_as_dictionary(war_snapshot.get("stone_state", {})).get("status_text", "Stone 0 / 0")))
	var boss_state := _as_dictionary(war_snapshot.get("boss_state", {}))
	if not boss_state.is_empty():
		body_lines.append("Boss HP: %s / %s" % [
			_format_number(_safe_int(boss_state.get("remaining_health", 0), 0)),
			_format_number(_safe_int(boss_state.get("max_health", 0), 0)),
		])
	body_lines.append("Weekly: %d match(es), %d win(s), %s boss damage" % [
		_safe_int(war_snapshot.get("weekly_matches", 0), 0),
		_safe_int(war_snapshot.get("weekly_wins", 0), 0),
		_format_number(_safe_int(war_snapshot.get("weekly_boss_damage", 0), 0)),
	])
	var last_result := _as_dictionary(war_snapshot.get("last_result", {}))
	if not last_result.is_empty():
		body_lines.append("")
		body_lines.append("LAST BATTLE")
		body_lines.append("%s / Damage %s / Boss %s / Taken %s" % [
			str(last_result.get("result_label", "RESULT")),
			_format_number(_safe_int(last_result.get("damage_dealt", 0), 0)),
			_format_number(_safe_int(last_result.get("boss_damage_dealt", 0), 0)),
			_format_number(_safe_int(last_result.get("damage_taken", 0), 0)),
		])
		body_lines.append("Contribution +%d / Guild EXP +%d" % [
			_safe_int(last_result.get("contribution_gain", 0), 0),
			_safe_int(last_result.get("guild_exp_gain", 0), 0),
		])
	var all_recent_logs := _sanitize_guild_war_recent_logs(war_snapshot.get("recent_logs", []))
	var recent_logs: Array = []
	for log_index in range(maxi(all_recent_logs.size() - 4, 0), all_recent_logs.size()):
		recent_logs.append(_as_dictionary(all_recent_logs[log_index]).duplicate(true))
	if not recent_logs.is_empty():
		body_lines.append("")
		body_lines.append("WAR LOG")
		for log_variant in recent_logs:
			var log_entry := _as_dictionary(log_variant)
			var message := str(log_entry.get("message", "")).strip_edges()
			if message != "":
				body_lines.append(message)
	if not str(war_snapshot.get("reward_text", "")).is_empty():
		body_lines.append("")
		body_lines.append(str(war_snapshot.get("reward_text", "")))
	return {
		"title": "GUILD RESULT",
		"body": "\n".join(body_lines),
		"war_snapshot": war_snapshot,
		"reward_rows": _sanitize_reward_row_array(war_snapshot.get("reward_rows", [])),
		"reward_preview": _reward_rows_preview(war_snapshot.get("reward_rows", [])),
		"reward_notes": war_snapshot.get("reward_notes", []).duplicate(true) if war_snapshot.get("reward_notes", []) is Array else [],
		"result_notes": war_snapshot.get("result_notes", []).duplicate(true) if war_snapshot.get("result_notes", []) is Array else [],
		"upgrade_benefits": war_snapshot.get("upgrade_benefits", []).duplicate(true) if war_snapshot.get("upgrade_benefits", []) is Array else [],
		"guild_monster": _as_dictionary(war_snapshot.get("guild_monster_snapshot", {})).duplicate(true),
		"stone_state": _as_dictionary(war_snapshot.get("stone_state", {})).duplicate(true),
		"last_result": last_result.duplicate(true),
		"recent_logs": recent_logs.duplicate(true),
		"boss_state": boss_state.duplicate(true),
	}


func start_guild_battle() -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	var upgrade_snapshot := get_guild_upgrade_snapshot()
	var war_snapshot := _build_guild_war_snapshot(upgrade_snapshot)
	var stone_state := _as_dictionary(war_snapshot.get("stone_state", {}))
	if not _safe_bool(stone_state.get("available", false)):
		return {
			"title": "GUILD WAR",
			"error": str(stone_state.get("status_text", "No guild stones are ready.")),
			"war_snapshot": war_snapshot,
		}
	var war_info: Dictionary = _as_dictionary(guild_state.get("war", {})).duplicate(true)
	var current_stones := maxi(_safe_int(war_info.get("guild_stone", 0), 0), 0)
	var match_id := _guild_war_match_id()
	war_info["guild_stone"] = maxi(current_stones - 1, 0)
	war_info["active_match_id"] = match_id
	war_info["last_match_id"] = match_id
	war_info["result_checked"] = false
	war_info["recent_logs"] = _guild_war_append_log(war_info.get("recent_logs", []), "Guild war attack launched against %s." % str(war_info.get("guildmon_name", "Guildmon")), "match", match_id)
	guild_state["war"] = war_info
	save_game()
	social_state_changed.emit()
	var config := build_guild_battle_config()
	config["match_id"] = match_id
	var guild_meta := _as_dictionary(config.get("guild_war", {})).duplicate(true)
	guild_meta["match_id"] = match_id
	config["guild_war"] = guild_meta
	return config


func commit_guild_battle_result(battle_config: Dictionary, victory: bool, result_context: Dictionary = {}) -> Dictionary:
	if str(battle_config.get("mode_tag", "")).strip_edges().to_lower() != "guild":
		return {}
	refresh_time_gated_profile_state(false, false)
	var upgrade_snapshot := get_guild_upgrade_snapshot()
	var war_info: Dictionary = _as_dictionary(guild_state.get("war", {})).duplicate(true)
	var guild_meta := _as_dictionary(battle_config.get("guild_war", {}))
	var match_id := str(result_context.get("match_id", guild_meta.get("match_id", battle_config.get("match_id", war_info.get("active_match_id", ""))))).strip_edges()
	var previous_result := _as_dictionary(war_info.get("last_result", {}))
	if match_id != "" and str(previous_result.get("match_id", "")).strip_edges() == match_id and _safe_bool(previous_result.get("committed", false)):
		return previous_result.duplicate(true)
	var boss_max_health := _guild_war_boss_max_health(war_info, upgrade_snapshot)
	var boss_remaining_before := clampi(_safe_int(guild_meta.get("boss_start_health", _guild_war_boss_remaining_health(war_info, upgrade_snapshot)), _guild_war_boss_remaining_health(war_info, upgrade_snapshot)), 0, boss_max_health)
	var damage_dealt := maxi(_safe_int(result_context.get("damage_dealt", 0), 0), 0)
	var boss_damage_dealt := maxi(_safe_int(result_context.get("boss_damage_dealt", 0), 0), 0)
	if victory and boss_damage_dealt <= 0:
		boss_damage_dealt = boss_remaining_before if boss_remaining_before > 0 else boss_max_health
	if damage_dealt < boss_damage_dealt:
		damage_dealt = boss_damage_dealt
	var damage_taken := maxi(_safe_int(result_context.get("damage_taken", 0), 0), 0)
	var perfect_clear := _safe_bool(result_context.get("perfect_clear", false))
	var current_boss_damage := maxi(_safe_int(war_info.get("weekly_boss_damage", 0), 0), 0)
	var next_boss_damage := clampi(current_boss_damage + boss_damage_dealt, 0, boss_max_health)
	var boss_defeated := victory or next_boss_damage >= boss_max_health
	var contribution_gain := 12 + (10 if victory else 0) + mini(int(floor(float(boss_damage_dealt) / 250.0)), 40)
	var guild_exp_gain := 80 + (120 if victory else 0) + mini(int(floor(float(damage_dealt) / 10.0)), 260)
	var guild_info := _as_dictionary(guild_state.get("guild", {})).duplicate(true)
	guild_info["contribution"] = maxi(_safe_int(guild_info.get("contribution", 0), 0), 0) + contribution_gain
	guild_info = _apply_guild_exp_gain(guild_info, guild_exp_gain)
	guild_state["guild"] = guild_info
	war_info["weekly_matches"] = maxi(_safe_int(war_info.get("weekly_matches", 0), 0), 0) + 1
	if victory:
		war_info["weekly_wins"] = maxi(_safe_int(war_info.get("weekly_wins", 0), 0), 0) + 1
	else:
		war_info["weekly_losses"] = maxi(_safe_int(war_info.get("weekly_losses", 0), 0), 0) + 1
	war_info["weekly_total_damage"] = maxi(_safe_int(war_info.get("weekly_total_damage", 0), 0), 0) + damage_dealt
	war_info["weekly_boss_damage"] = next_boss_damage
	war_info["weekly_best_damage"] = maxi(_safe_int(war_info.get("weekly_best_damage", 0), 0), boss_damage_dealt)
	war_info["active_match_id"] = ""
	war_info["last_match_id"] = match_id
	war_info["last_battle_unix"] = int(Time.get_unix_time_from_system())
	war_info["result_checked"] = false
	var result := {
		"committed": true,
		"match_id": match_id,
		"victory": victory,
		"result_label": "VICTORY" if victory else "DEFEAT",
		"damage_dealt": damage_dealt,
		"boss_damage_dealt": boss_damage_dealt,
		"damage_taken": damage_taken,
		"perfect_clear": perfect_clear,
		"contribution_gain": contribution_gain,
		"guild_exp_gain": guild_exp_gain,
		"boss_max_health": boss_max_health,
		"boss_remaining_health": maxi(boss_max_health - next_boss_damage, 0),
		"boss_defeated": boss_defeated,
		"weekly_matches": _safe_int(war_info.get("weekly_matches", 0), 0),
		"weekly_wins": _safe_int(war_info.get("weekly_wins", 0), 0),
		"weekly_boss_damage": next_boss_damage,
	}
	war_info["last_result"] = result.duplicate(true)
	var log_message := "%s: %s boss damage, +%d contribution, +%d guild EXP." % [
		"Victory" if victory else "Defeat",
		_format_number(boss_damage_dealt),
		contribution_gain,
		guild_exp_gain,
	]
	war_info["recent_logs"] = _guild_war_append_log(war_info.get("recent_logs", []), log_message, "victory" if victory else "defeat", match_id)
	guild_state["war"] = war_info
	_increment_activity_total("guild_war_clear", 1)
	if victory:
		_increment_activity_total("guild_war_win", 1)
	if boss_damage_dealt > 0:
		_increment_activity_total("guild_war_damage", boss_damage_dealt)
	save_game()
	player_profile_changed.emit()
	social_state_changed.emit()
	return result


func build_guild_battle_config() -> Dictionary:
	var upgrade_snapshot := get_guild_upgrade_snapshot()
	var war_snapshot := _build_guild_war_snapshot(upgrade_snapshot)
	var war: Dictionary = guild_state.get("war", {}).duplicate(true)
	var party_cards := get_guild_party_cards()
	var payload := build_party_payload_from_cards(party_cards, CardSetCatalogScript.CATEGORY_GUILD)
	var boss_state := _as_dictionary(war_snapshot.get("boss_state", {}))
	var boss_health := maxi(_safe_int(boss_state.get("remaining_health", _guild_war_boss_remaining_health(war, upgrade_snapshot)), 1), 1)
	var tier_snapshot := _as_dictionary(war_snapshot.get("tier", _guild_war_tier_snapshot(war, upgrade_snapshot)))
	var scout_damage := maxi(_safe_int(tier_snapshot.get("scout_damage", 180), 180), 1)
	var boss_damage := maxi(_safe_int(tier_snapshot.get("boss_damage", 900), 900), 1)
	var recommended_force := maxi(_safe_int(war_snapshot.get("recommended_force", tier_snapshot.get("recommended_force", 3800)), 3800), 1)
	var party_force := _party_power_from_battle_payload(payload)
	var match_id := str(war.get("active_match_id", war.get("last_match_id", ""))).strip_edges()
	return {
		"background_path": "res://ref/sprites/puzzle_bg_14.png",
		"return_scene_path": "res://scenes/MainMenuIDAReconstruction.tscn",
		"return_context": {
			"screen": "guild",
			"selected_tab": 2,
			"selected_mode": "joined",
			"open_result_on_victory": true,
			"open_result_after_battle": true,
		},
		"mode_tag": "guild",
		"match_id": match_id,
		"guild_war": {
			"match_id": match_id,
			"enemy_guild_name": str(war_snapshot.get("enemy_guild_name", "Enemy Guild")),
			"guildmon_name": str(war_snapshot.get("guildmon_name", "Guildmon")),
			"boss_max_health": _safe_int(boss_state.get("max_health", boss_health), boss_health),
			"boss_start_health": boss_health,
			"weekly_boss_damage_before": _safe_int(war_snapshot.get("weekly_boss_damage", 0), 0),
			"tier_label": str(tier_snapshot.get("label", "SCOUT")),
			"tier_source": str(tier_snapshot.get("source", "guild_tier_ladder")),
			"recommended_force": recommended_force,
			"party_force": party_force,
			"risk_label": _risk_label_for_force(party_force, recommended_force),
		},
		"use_legacy_random_chests": false,
		"party_payload": payload,
		"rewards": {"exp": 240, "gold": 3200},
		"boss_stage_index": 1,
		"stages": [
			[
				{
					"name": "Guild Scout",
					"max_health": 300,
					"damage": scout_damage,
					"timer": 2,
					"texture_path": "res://ref/sprites/unit_022.png",
					"attack_animation_id": 1,
				}
			],
			[
				{
					"name": str(war.get("guildmon_name", "Guildmon")),
					"max_health": boss_health,
					"damage": boss_damage,
					"timer": 2,
					"texture_path": "res://ref/sprites/unit_041.png",
					"raw_health": boss_health,
					"raw_damage": boss_damage,
					"attack_animation_id": 7,
					"guild_boss": true,
				}
			],
		],
	}


func get_owned_cards_for_color(color: String) -> Array:
	var filtered: Array = []
	for card in owned_cards:
		var resolved := _apply_card_level_state(card)
		if _card_matches_color(resolved, color) and is_party_assignable_card(resolved):
			filtered.append(resolved)
	filtered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var score_a := int(a.get("atk", 0)) + int(a.get("hp", 0))
		var score_b := int(b.get("atk", 0)) + int(b.get("hp", 0))
		if score_a == score_b:
			return int(a.get("cost", 0)) > int(b.get("cost", 0))
		return score_a > score_b
	)
	return filtered


func get_owned_card_by_id(card_id: int) -> Dictionary:
	for card in owned_cards:
		if int(card.get("id", -1)) == card_id:
			return _apply_card_level_state(card)
	return {}


func _normalize_card_color_name(value: String) -> String:
	match value.strip_edges().to_lower():
		"red", "fire":
			return "red"
		"blue", "water":
			return "blue"
		"green", "earth", "wood":
			return "green"
		"yellow", "light", "thunder":
			return "yellow"
		_:
			return ""


func _card_type_colors(card: Dictionary) -> Array[String]:
	var result: Array[String] = []
	var raw_colors: Variant = card.get("type_colors", [])
	if raw_colors is Array:
		for color_variant in raw_colors:
			var normalized := _normalize_card_color_name(str(color_variant))
			if normalized != "" and not result.has(normalized):
				result.append(normalized)
	for key in ["primary_color", "secondary_color"]:
		var normalized := _normalize_card_color_name(str(card.get(key, "")))
		if normalized != "" and not result.has(normalized):
			result.append(normalized)
	var direct_color := _normalize_card_color_name(str(card.get("color", "")))
	if result.is_empty() and direct_color != "":
		result.append(direct_color)
	if result.is_empty() and card_catalog != null:
		var multicolor_variant: Variant = card_catalog.get("multicolor_catalog")
		if multicolor_variant != null and multicolor_variant.has_method("colors_for_card"):
			var catalog_colors: Array = multicolor_variant.call("colors_for_card", card)
			for color_variant in catalog_colors:
				var normalized := _normalize_card_color_name(str(color_variant))
				if normalized != "" and not result.has(normalized):
					result.append(normalized)
	if result.size() > 2:
		return [result[0], result[1]]
	return result


func _card_matches_color(card: Dictionary, color: String) -> bool:
	return _card_type_colors(card).has(_normalize_card_color_name(color))


func _is_multicolor_card(card: Dictionary) -> bool:
	return _card_type_colors(card).size() >= 2 or _safe_bool(card.get("is_multicolor", false))


func is_party_assignable_card(card: Dictionary) -> bool:
	if card.is_empty():
		return false
	var resolved := card_catalog.enrich_owned_card(card)
	if _safe_bool(resolved.get("collection_stub", false)) or _safe_bool(resolved.get("collection_only", false)) or _safe_bool(resolved.get("multicolor_collection_stub", false)):
		return false
	if _is_utility_reward_card(resolved):
		return false
	var atk := maxi(_safe_int(resolved.get("atk", 0), 0), 0)
	var hp := maxi(_safe_int(resolved.get("hp", 0), 0), 0)
	return atk > 0 or hp > 0


func get_enchant_target_cards() -> Array:
	var candidates: Array = []
	for card in owned_cards:
		candidates.append(card_catalog.enrich_owned_card(card))
	return candidates


func get_enchant_material_cards(target_owned_id: int = -1, reserved_owned_ids: Array = []) -> Array:
	var blocked_ids := _destructive_action_locked_owned_id_lookup()
	if target_owned_id > 0:
		blocked_ids[target_owned_id] = true
	for owned_id in reserved_owned_ids:
		var material_id := int(owned_id)
		if material_id > 0:
			blocked_ids[material_id] = true

	var candidates: Array = []
	for card in owned_cards:
		var owned_id := int(card.get("id", -1))
		if owned_id <= 0 or blocked_ids.has(owned_id):
			continue
		candidates.append(card_catalog.enrich_owned_card(card))
	return candidates


func get_enchant_preview(target_owned_id: int, material_owned_ids: Array = []) -> Dictionary:
	var target_owned := get_owned_card_by_id(target_owned_id)
	if target_owned.is_empty():
		return {}

	var target_card := card_catalog.enrich_owned_card(target_owned)
	var party_ids := _destructive_action_locked_owned_id_lookup()
	var selected_materials: Array = []
	var selected_ids := {}
	for material_entry in material_owned_ids:
		var material_id := int(material_entry)
		if material_id <= 0 or material_id == target_owned_id or selected_ids.has(material_id) or party_ids.has(material_id):
			continue
		var material_owned := get_owned_card_by_id(material_id)
		if material_owned.is_empty():
			continue
		selected_ids[material_id] = true
		selected_materials.append(card_catalog.enrich_owned_card(material_owned))

	var simulation := _simulate_card_enchant(target_card, selected_materials)
	if simulation.is_empty():
		return {}

	var cost := int(simulation.get("cost", 0))
	var exp_gain := int(simulation.get("exp_gain", 0))
	var result_card: Dictionary = simulation.get("result_card", {}).duplicate(true)
	var keeps_minimum_cards := owned_cards.size() - selected_materials.size() >= MINIMUM_OWNED_CARD_COUNT
	var can_enchant := not selected_materials.is_empty() \
		and exp_gain > 0 \
		and keeps_minimum_cards \
		and int(target_card.get("level", 1)) < int(target_card.get("max_level", 1))

	return {
		"target_card": target_card,
		"material_cards": _duplicate_card_array(selected_materials),
		"cost": cost,
		"exp_gain": exp_gain,
		"result_card": result_card,
		"can_enchant": can_enchant,
		"current_progress": _card_progress_data(target_card),
		"result_progress": _card_progress_data(result_card),
		"level_gain": int(result_card.get("level", 1)) - int(target_card.get("level", 1)),
		"atk_gain": int(result_card.get("atk", 0)) - int(target_card.get("atk", 0)),
		"hp_gain": int(result_card.get("hp", 0)) - int(target_card.get("hp", 0)),
		"keeps_minimum_cards": keeps_minimum_cards,
	}


func enchant_owned_cards(target_owned_id: int, material_owned_ids: Array) -> Dictionary:
	_repair_current_owned_card_inventory_ids()
	var preview := get_enchant_preview(target_owned_id, material_owned_ids)
	if preview.is_empty() or not _safe_bool(preview.get("can_enchant", false)):
		return {}

	var cost := int(preview.get("cost", 0))
	if int(player_profile.get("gold", 0)) < cost:
		return {}

	var result_card: Dictionary = preview.get("result_card", {}).duplicate(true)
	if result_card.is_empty():
		return {}

	var material_lookup := {}
	for material in preview.get("material_cards", []):
		if material is not Dictionary:
			continue
		var material_id := int(material.get("id", -1))
		if material_id > 0:
			material_lookup[material_id] = true

	var updated_cards: Array = []
	var target_found := false
	for card in owned_cards:
		var owned_id := int(card.get("id", -1))
		if material_lookup.has(owned_id):
			continue
		if owned_id == target_owned_id:
			updated_cards.append(result_card.duplicate(true))
			target_found = true
		else:
			updated_cards.append(card)
	if not target_found:
		return {}
	owned_cards = updated_cards

	for slot_index in active_party.size():
		var party_card = active_party[slot_index]
		if party_card == null:
			continue
		var party_id := int(party_card.get("id", -1))
		if party_id == target_owned_id:
			active_party[slot_index] = result_card.duplicate(true)
		elif material_lookup.has(party_id):
			active_party[slot_index] = null

	for slot_index in battle_party.size():
		var battle_card = battle_party[slot_index]
		if battle_card == null:
			continue
		var battle_id := int(battle_card.get("id", -1))
		if battle_id == target_owned_id:
			battle_party[slot_index] = result_card.duplicate(true)
		elif material_lookup.has(battle_id):
			battle_party[slot_index] = null
	_persist_battle_party_ids_to_state()
	var social_party_changed := _replace_or_clear_card_ids_in_secondary_parties(target_owned_id, result_card, material_lookup)

	var used_party_ids := _active_party_used_owned_ids()
	for slot_index in PARTY_ORDER.size():
		if active_party[slot_index] != null:
			continue
		var candidates := get_owned_cards_for_color(PARTY_ORDER[slot_index])
		var refill_card := _first_unused_party_candidate(candidates, used_party_ids)
		if not refill_card.is_empty():
			active_party[slot_index] = refill_card.duplicate(true)
			_mark_party_candidate_used(refill_card, used_party_ids)

	var removed_material_ids: Array = material_lookup.keys()
	var equipment_changed := _clear_equipment_assignments_for_card_ids(removed_material_ids)
	player_profile["gold"] = max(int(player_profile.get("gold", 0)) - cost, 0)
	_increment_daily_mission_progress("enchant_card", 1)
	save_game()
	player_profile_changed.emit()
	if equipment_changed:
		equipment_inventory_changed.emit()
	party_changed.emit()
	if social_party_changed:
		social_state_changed.emit()
	return {
		"target_card": preview.get("target_card", {}).duplicate(true),
		"material_cards": _duplicate_card_array(preview.get("material_cards", [])),
		"result_card": result_card.duplicate(true),
		"cost": cost,
		"exp_gain": int(preview.get("exp_gain", 0)),
		"level_gain": int(preview.get("level_gain", 0)),
		"atk_gain": int(preview.get("atk_gain", 0)),
		"hp_gain": int(preview.get("hp_gain", 0)),
		"current_progress": preview.get("current_progress", {}).duplicate(true),
		"result_progress": preview.get("result_progress", {}).duplicate(true),
	}


func get_evolve_source_cards() -> Array:
	if owned_cards.size() <= MINIMUM_OWNED_CARD_COUNT:
		return []
	var candidates: Array = []
	var blocked_ids := _destructive_action_locked_owned_id_lookup()
	for card in owned_cards:
		var owned_id := _safe_int(card.get("id", -1), -1)
		if owned_id <= 0 or blocked_ids.has(owned_id):
			continue
		if get_evolve_preview(owned_id).is_empty():
			continue
		if get_evolve_material_cards(owned_id).is_empty():
			continue
		candidates.append(card_catalog.enrich_owned_card(card))
	return candidates


func get_evolve_material_cards(source_owned_id: int) -> Array:
	if owned_cards.size() <= MINIMUM_OWNED_CARD_COUNT:
		return []
	var source_owned := get_owned_card_by_id(source_owned_id)
	if source_owned.is_empty():
		return []
	var source_card := card_catalog.enrich_owned_card(source_owned)
	var recipes := _normalized_evolution_recipes(source_card)
	if recipes.is_empty():
		return []
	var material_catalog_ids := _evolve_material_catalog_ids(source_card)
	if material_catalog_ids.is_empty():
		return []

	var blocked_ids := _destructive_action_locked_owned_id_lookup()
	var candidates: Array = []
	for card in owned_cards:
		var owned_id := _safe_int(card.get("id", -1), -1)
		if owned_id <= 0 or owned_id == source_owned_id or blocked_ids.has(owned_id):
			continue
		var enriched := card_catalog.enrich_owned_card(card)
		var catalog_id := _safe_int(enriched.get("catalog_id", enriched.get("asset_id", -1)), -1)
		if material_catalog_ids.has(catalog_id):
			candidates.append(enriched)
	return candidates


func get_evolve_preview(source_owned_id: int, material_owned_id: int = -1) -> Dictionary:
	var blocked_ids := _destructive_action_locked_owned_id_lookup()
	if blocked_ids.has(source_owned_id):
		return {}
	var source_owned := get_owned_card_by_id(source_owned_id)
	if source_owned.is_empty():
		return {}
	var source_card := card_catalog.enrich_owned_card(source_owned)
	var recipes := _normalized_evolution_recipes(source_card)
	if recipes.is_empty():
		return {}
	var selected_recipe := recipes[0] as Dictionary
	var target_card := _evolve_recipe_result_card(selected_recipe)
	if target_card.is_empty():
		return {}
	var material_catalog_ids := _evolve_material_catalog_ids(source_card)
	if material_catalog_ids.is_empty():
		return {}

	var preview := {
		"source_card": source_card,
		"result_card": target_card,
		"cost": 0,
		"evolution_recipes": recipes.duplicate(true),
		"material_catalog_ids": material_catalog_ids.duplicate(),
		"selected_recipe": selected_recipe.duplicate(true),
		"selected_recipe_index": 0,
	}
	if material_owned_id <= 0:
		return preview

	var material_owned := get_owned_card_by_id(material_owned_id)
	if material_owned.is_empty() or _safe_int(material_owned.get("id", -1), -1) == source_owned_id or blocked_ids.has(material_owned_id):
		return {}
	var material_card := card_catalog.enrich_owned_card(material_owned)
	var material_catalog_id := _safe_int(material_card.get("catalog_id", material_card.get("asset_id", -1)), -1)
	var recipe_index := -1
	for index in recipes.size():
		var recipe := recipes[index] as Dictionary
		var recipe_material_ids: Array = recipe.get("material_catalog_ids", [])
		if recipe_material_ids.has(material_catalog_id):
			selected_recipe = recipe
			recipe_index = index
			break
	if recipe_index < 0:
		return {}
	target_card = _evolve_recipe_result_card(selected_recipe)
	if target_card.is_empty():
		return {}
	preview["result_card"] = target_card
	preview["material_card"] = material_card
	preview["cost"] = _evolve_cost_for_cards(source_card, material_card)
	preview["selected_recipe"] = selected_recipe.duplicate(true)
	preview["selected_recipe_index"] = recipe_index
	return preview


func evolve_owned_cards(source_owned_id: int, material_owned_id: int) -> Dictionary:
	_repair_current_owned_card_inventory_ids()
	if owned_cards.size() <= MINIMUM_OWNED_CARD_COUNT:
		return {}
	var preview := get_evolve_preview(source_owned_id, material_owned_id)
	if preview.is_empty() or not preview.has("material_card"):
		return {}

	var cost := _safe_int(preview.get("cost", 0), 0)
	if _safe_int(player_profile.get("gold", 0), 0) < cost:
		return {}

	var result_card := _owned_card_from_catalog_card(preview.get("result_card", {}))
	if result_card.is_empty():
		return {}

	var selected_ids := {
		source_owned_id: true,
		material_owned_id: true,
	}
	var affected_slots: Array[int] = []
	for slot_index in active_party.size():
		var party_card = active_party[slot_index]
		if party_card == null:
			continue
		if selected_ids.has(_safe_int(party_card.get("id", -1), -1)):
			affected_slots.append(slot_index)

	var remaining_cards: Array = []
	for card in owned_cards:
		if not selected_ids.has(_safe_int(card.get("id", -1), -1)):
			remaining_cards.append(card)
	owned_cards = remaining_cards
	owned_cards.append(result_card)
	for selected_id in selected_ids.keys():
		clear_new_marker_for_owned_card(_safe_int(selected_id, -1))
	mark_owned_card_as_new(_safe_int(result_card.get("id", -1), -1))

	for slot_index in active_party.size():
		var party_card = active_party[slot_index]
		if party_card != null and selected_ids.has(_safe_int(party_card.get("id", -1), -1)):
			active_party[slot_index] = null
	if not affected_slots.is_empty():
		active_party[affected_slots[0]] = result_card.duplicate(true)
	var social_party_changed := _replace_or_clear_card_ids_in_secondary_parties(source_owned_id, result_card, selected_ids)

	var used_party_ids := _active_party_used_owned_ids()
	for slot_index in PARTY_ORDER.size():
		if active_party[slot_index] != null:
			continue
		var candidates := get_owned_cards_for_color(PARTY_ORDER[slot_index])
		var refill_card := _first_unused_party_candidate(candidates, used_party_ids)
		if not refill_card.is_empty():
			active_party[slot_index] = refill_card.duplicate(true)
			_mark_party_candidate_used(refill_card, used_party_ids)

	var equipment_changed := _clear_equipment_assignments_for_card_ids(selected_ids.keys())
	player_profile["gold"] = max(_safe_int(player_profile.get("gold", 0), 0) - cost, 0)
	_increment_daily_mission_progress("evolve_card", 1)
	save_game()
	player_profile_changed.emit()
	if equipment_changed:
		equipment_inventory_changed.emit()
	party_changed.emit()
	if social_party_changed:
		social_state_changed.emit()
	return {
		"source_card": preview.get("source_card", {}).duplicate(true),
		"material_card": preview.get("material_card", {}).duplicate(true),
		"result_card": result_card.duplicate(true),
		"cost": cost,
	}


func sell_owned_cards(card_ids: Array) -> int:
	_repair_current_owned_card_inventory_ids()
	var selected_ids := {}
	for card_id in card_ids:
		var selected_id := int(card_id)
		if selected_id <= 0 or is_owned_card_locked_for_destruction(selected_id):
			continue
		selected_ids[selected_id] = true
	if selected_ids.is_empty():
		return 0

	var remaining_cards: Array = []
	var sale_total := 0
	var sold_ids := {}
	for card in owned_cards:
		var card_id := int(card.get("id", -1))
		if selected_ids.has(card_id):
			sold_ids[card_id] = true
			sale_total += _sell_price_for_card(card)
		else:
			remaining_cards.append(card)
	if sold_ids.is_empty() or remaining_cards.size() < MINIMUM_OWNED_CARD_COUNT:
		return 0
	owned_cards = remaining_cards
	for card_id in sold_ids.keys():
		clear_new_marker_for_owned_card(int(card_id))

	for slot_index in active_party.size():
		var card = active_party[slot_index]
		if card != null and sold_ids.has(int(card.get("id", -1))):
			active_party[slot_index] = null
	var social_party_changed := _replace_or_clear_card_ids_in_secondary_parties(-1, {}, sold_ids)

	var used_party_ids := _active_party_used_owned_ids()
	for slot_index in PARTY_ORDER.size():
		if active_party[slot_index] != null:
			continue
		var candidates := get_owned_cards_for_color(PARTY_ORDER[slot_index])
		var refill_card := _first_unused_party_candidate(candidates, used_party_ids)
		if not refill_card.is_empty():
			active_party[slot_index] = refill_card.duplicate(true)
			_mark_party_candidate_used(refill_card, used_party_ids)

	var equipment_changed := _clear_equipment_assignments_for_card_ids(sold_ids.keys())
	_add_profile_counter_bounded("gold", sale_total)
	save_game()
	player_profile_changed.emit()
	if equipment_changed:
		equipment_inventory_changed.emit()
	party_changed.emit()
	if social_party_changed:
		social_state_changed.emit()
	return sale_total


func get_active_party_battle_payload() -> Dictionary:
	var attacks := {
		"red": 0,
		"blue": 0,
		"green": 0,
		"yellow": 0,
	}
	var names := DEFAULT_PARTY_NAMES.duplicate()
	var display_cards := {"red": null, "blue": null, "green": null, "yellow": null}
	var total_health := 0
	var valid_party_card_count := 0
	var slot_cards: Array = []

	for slot_index in active_party.size():
		var card = active_party[slot_index]
		if card == null:
			slot_cards.append(null)
			continue
		var battle_card := _battle_slot_payload_from_card(card)
		slot_cards.append(battle_card)
		var battle_health := int(battle_card.get("battle_health", _battle_health_for_card(battle_card)))
		if battle_health > 0:
			total_health += battle_health
			valid_party_card_count += 1
		_add_battle_card_to_payload_totals(attacks, names, display_cards, battle_card)

	var payload := {
		"max_health": total_health if valid_party_card_count > 0 else 140,
		"attacks": attacks,
		"names": names,
		"cards": slot_cards,
	}
	return _apply_card_set_bonuses_to_party_payload(payload, active_party, CardSetCatalogScript.CATEGORY_QUEST)


func apply_battle_rewards(exp_reward: int, gold_reward: int, reward_bundle: Dictionary = {}, context: Dictionary = {}) -> Array:
	var granted_rewards: Array = _apply_battle_rewards_internal(exp_reward, gold_reward, reward_bundle, context, false)
	var discovery_reward: Dictionary = _unlock_next_stage_discovery_reward(reward_bundle, context)
	if not discovery_reward.is_empty():
		granted_rewards.append(discovery_reward)
	save_game()
	player_profile_changed.emit()
	_emit_reward_side_effects(granted_rewards)
	return granted_rewards


func commit_battle_victory_rewards(
	battle_config: Dictionary,
	reward_bundle: Dictionary = {},
	exp_reward: int = 0,
	gold_reward: int = 0,
	perfect_clear: bool = false,
	reward_card_catalog_id: int = 0
) -> Dictionary:
	var stage_id := _quest_stage_id_from_config(battle_config)
	var first_clear := false
	var perfect_bonus_awarded := false
	var quest_state_changed := false
	if not stage_id.is_empty():
		first_clear = _record_quest_stage_clear_internal(stage_id)
		quest_state_changed = quest_state_changed or first_clear
		if perfect_clear:
			perfect_bonus_awarded = _record_quest_stage_perfect_internal(stage_id)
			quest_state_changed = perfect_bonus_awarded or quest_state_changed
	var story_boss_roulette := _maybe_queue_story_boss_roulette_spin(battle_config, stage_id, first_clear)
	quest_state_changed = quest_state_changed or not story_boss_roulette.is_empty()

	var context: Dictionary = {
		"first_clear": first_clear,
		"perfect_clear": perfect_clear,
		"perfect_clear_this_run": perfect_clear,
		"perfect_bonus_awarded": perfect_bonus_awarded,
	}
	if not stage_id.is_empty():
		context["stage_id"] = stage_id

	var resolved_reward_bundle := reward_bundle.duplicate(true)
	var resolved_exp_reward := _battle_reward_amount(resolved_reward_bundle, "exp", exp_reward, first_clear)
	var resolved_gold_reward := _battle_reward_amount(resolved_reward_bundle, "gold", gold_reward, first_clear)
	var set_bonus_summary := _battle_config_set_bonus_summary(battle_config)
	var quest_reward_bonus := clampf(float(set_bonus_summary.get("quest_reward_percent", 0.0)), 0.0, 2.0)
	if quest_reward_bonus > 0.0:
		resolved_exp_reward = maxi(int(round(float(resolved_exp_reward) * (1.0 + quest_reward_bonus))), resolved_exp_reward)
		resolved_gold_reward = maxi(int(round(float(resolved_gold_reward) * (1.0 + quest_reward_bonus))), resolved_gold_reward)
		context["set_reward_bonus_percent"] = quest_reward_bonus
	var reward_card := _grant_battle_reward_card_internal(battle_config, reward_card_catalog_id)
	var granted_rewards: Array = _apply_battle_rewards_internal(
		resolved_exp_reward,
		resolved_gold_reward,
		resolved_reward_bundle,
		context,
		false
	)
	var discovery_reward := _unlock_next_stage_discovery_reward(resolved_reward_bundle, context, false)
	if not discovery_reward.is_empty():
		granted_rewards.append(discovery_reward)
		quest_state_changed = true
	if quest_reward_bonus > 0.0:
		granted_rewards.append({
			"label": "Set Bonus",
			"amount": int(round(quest_reward_bonus * 100.0)),
			"source": "card_set",
			"grant_kind": "set_bonus",
			"effect": "quest_reward_percent",
		})
	var daily_dungeon_result := commit_daily_dungeon_victory(battle_config, perfect_clear)
	if not daily_dungeon_result.is_empty():
		for grant_variant: Variant in daily_dungeon_result.get("granted_rewards", []):
			if grant_variant is Dictionary:
				granted_rewards.append((grant_variant as Dictionary).duplicate(true))

	save_game()
	player_profile_changed.emit()
	if quest_state_changed:
		quest_progress_changed.emit()
	_emit_reward_side_effects(granted_rewards, not reward_card.is_empty())
	return {
		"first_clear": first_clear,
		"perfect_clear": perfect_clear,
		"perfect_clear_this_run": perfect_clear,
		"perfect_bonus_awarded": perfect_bonus_awarded,
		"reward_card": reward_card.duplicate(true),
		"granted_rewards": granted_rewards.duplicate(true),
		"exp_reward": resolved_exp_reward,
		"gold_reward": resolved_gold_reward,
		"set_bonus_summary": set_bonus_summary.duplicate(true),
		"daily_dungeon": daily_dungeon_result.duplicate(true),
		"story_boss_roulette": story_boss_roulette.duplicate(true),
	}


func _apply_battle_rewards_internal(
	exp_reward: int,
	gold_reward: int,
	reward_bundle: Dictionary = {},
	context: Dictionary = {},
	_emit_side_effects: bool = false
) -> Array:
	var granted_rewards: Array = []
	var old_level: int = maxi(int(player_profile.get("level", 1)), 1)
	var old_exp: int = maxi(int(player_profile.get("exp", 0)), 0)
	var old_exp_to_next: int = maxi(int(player_profile.get("exp_to_next", _next_exp_requirement(old_level))), 1)
	_refresh_stamina_state_internal(false, false, _stamina_caps_for_level(old_level))
	player_profile["gold"] = int(player_profile.get("gold", 0)) + max(gold_reward, 0)
	player_profile["exp"] = int(player_profile.get("exp", 0)) + max(exp_reward, 0)

	while int(player_profile.get("exp", 0)) >= int(player_profile.get("exp_to_next", _next_exp_requirement(int(player_profile.get("level", 1))))):
		player_profile["exp"] = int(player_profile.get("exp", 0)) - int(player_profile.get("exp_to_next", 0))
		player_profile["level"] = int(player_profile.get("level", 1)) + 1
		player_profile["exp_to_next"] = _next_exp_requirement(int(player_profile.get("level", 1)))
	var new_level: int = maxi(int(player_profile.get("level", old_level)), 1)
	if new_level > old_level:
		var stamina_cap_result := _apply_level_based_stamina_caps(old_level, new_level)
		if _safe_bool(stamina_cap_result.get("changed", false)):
			stamina_state_changed.emit()
		_queue_account_levelup_notice(
			old_level,
			new_level,
			old_exp,
			old_exp_to_next,
			max(exp_reward, 0),
			context,
			stamina_cap_result
		)

	for row_variant in _resolved_battle_reward_rows(reward_bundle, context):
		if row_variant is not Dictionary:
			continue
		var applied: Dictionary = _apply_reward_row(row_variant)
		if applied.is_empty():
			continue
		granted_rewards.append(applied)
	if _emit_side_effects:
		_emit_reward_side_effects(granted_rewards)
	return granted_rewards


func _queue_account_levelup_notice(
	old_level: int,
	new_level: int,
	old_exp: int,
	old_exp_to_next: int,
	exp_gained: int,
	context: Dictionary = {},
	stamina_cap_result: Dictionary = {}
) -> void:
	var previous_notice := peek_pending_account_levelup_notice()
	var seen_level: int = maxi(_safe_int(player_profile.get("account_levelup_seen_level", old_level), old_level), 1)
	if previous_notice.is_empty() and new_level <= seen_level:
		return
	var previous_old_stamina_caps := {}
	if not previous_notice.is_empty():
		previous_old_stamina_caps = _as_dictionary(previous_notice.get("old_stamina_caps", {}))
		old_level = min(old_level, _safe_int(previous_notice.get("old_level", old_level), old_level))
		old_exp = _safe_int(previous_notice.get("old_exp", old_exp), old_exp)
		old_exp_to_next = _safe_int(previous_notice.get("old_exp_to_next", old_exp_to_next), old_exp_to_next)
		exp_gained += max(_safe_int(previous_notice.get("exp_gained", 0), 0), 0)
	var old_stamina_caps := _sanitize_stamina_caps_payload(stamina_cap_result.get("old_caps", {}), old_level)
	if not previous_old_stamina_caps.is_empty():
		old_stamina_caps = _sanitize_stamina_caps_payload(previous_old_stamina_caps, old_level)
	var new_stamina_caps := _sanitize_stamina_caps_payload(stamina_cap_result.get("new_caps", {}), new_level)
	var stamina_cap_gains := _stamina_cap_gains(old_stamina_caps, new_stamina_caps)
	var source := str(context.get("source", "battle")).strip_edges()
	if source == "":
		source = "battle"
	var notice := {
		"source": source,
		"old_level": max(old_level, 1),
		"new_level": max(new_level, 1),
		"levels_gained": max(new_level - old_level, 1),
		"old_exp": max(old_exp, 0),
		"old_exp_to_next": max(old_exp_to_next, 1),
		"exp_gained": max(exp_gained, 0),
		"current_exp": max(int(player_profile.get("exp", 0)), 0),
		"exp_to_next": max(int(player_profile.get("exp_to_next", _next_exp_requirement(new_level))), 1),
		"old_stamina_caps": old_stamina_caps.duplicate(true),
		"new_stamina_caps": new_stamina_caps.duplicate(true),
		"stamina_cap_gains": stamina_cap_gains.duplicate(true),
		"stamina_cap_changes": _stamina_cap_changes(old_stamina_caps, new_stamina_caps),
		"stamina_fill_delta": _safe_bool(stamina_cap_result.get("fill_delta", _stamina_level_up_fill_delta_enabled())),
		"stamina_restore_to_new_caps": _safe_bool(stamina_cap_result.get("restore_to_new_caps", _stamina_level_up_restore_to_new_caps_enabled())),
	}
	var stage_id := str(context.get("stage_id", "")).strip_edges()
	if stage_id != "":
		notice["stage_id"] = stage_id
	player_profile["pending_account_levelup_notice"] = notice


func _battle_reward_amount(rewards: Dictionary, key: String, fallback: int, first_clear: bool) -> int:
	if rewards.is_empty():
		return fallback
	if first_clear:
		var first_clear_value := int(rewards.get("%s_first_clear" % key, -1))
		if first_clear_value >= 0:
			return first_clear_value
	var repeat_value := int(rewards.get("%s_repeat" % key, -1))
	if repeat_value >= 0:
		return repeat_value
	var base_value := int(rewards.get(key, -1))
	if base_value >= 0:
		return base_value
	return fallback


func _resolved_battle_reward_rows(reward_bundle: Dictionary, context: Dictionary) -> Array:
	var rows: Array = []
	if reward_bundle.is_empty():
		return rows
	_append_reward_rows(rows, reward_bundle.get("repeatable_rows", []))
	if _safe_bool(context.get("first_clear", false)):
		_append_reward_rows(rows, reward_bundle.get("clear_bonus_rows", []))
	if _safe_bool(context.get("perfect_bonus_awarded", false)):
		_append_reward_rows(rows, reward_bundle.get("perfect_bonus_rows", []))
	return rows


func _append_reward_rows(target: Array, rows_variant: Variant) -> void:
	if rows_variant is not Array:
		return
	for row_variant in rows_variant:
		if row_variant is Dictionary:
			target.append((row_variant as Dictionary).duplicate(true))


func _unlock_next_stage_discovery_reward(reward_bundle: Dictionary, context: Dictionary, should_emit_signal: bool = true) -> Dictionary:
	var slots_variant: Variant = reward_bundle.get("stage_reward_slots", [])
	if slots_variant is not Array:
		return {}
	var stage_id: String = str(context.get("stage_id", reward_bundle.get("stage_reward_stage_id", ""))).strip_edges()
	if stage_id.is_empty():
		return {}
	var revealed_slots: Dictionary = _quest_stage_reward_revealed_slots(stage_id)
	var hidden_slots: Array = []
	for slot_variant in slots_variant:
		if slot_variant is not Dictionary:
			continue
		var slot: Dictionary = (slot_variant as Dictionary).duplicate(true)
		var slot_id: String = str(slot.get("slot_id", "")).strip_edges()
		if slot_id.is_empty() or revealed_slots.has(slot_id):
			continue
		hidden_slots.append(slot)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	while not hidden_slots.is_empty():
		var hidden_index := rng.randi_range(0, hidden_slots.size() - 1)
		var slot: Dictionary = hidden_slots[hidden_index] as Dictionary
		hidden_slots.remove_at(hidden_index)
		var slot_id: String = str(slot.get("slot_id", "")).strip_edges()
		if slot_id.is_empty():
			continue
		var row: Dictionary = _as_dictionary(slot.get("reward_row", {})).duplicate(true)
		if row.is_empty():
			continue
		row["source"] = "stage_discovery"
		row["stage_reward_slot_id"] = slot_id
		row["stage_reward_slot_label"] = str(slot.get("label", slot_id))
		row["stage_reward_kind"] = str(slot.get("kind", ""))
		var applied: Dictionary = _apply_reward_row(row)
		if applied.is_empty():
			continue
		_stamp_stage_discovery_reward(applied, row, stage_id, slot)
		_store_stage_reward_unlock(stage_id, slot_id, _compact_stage_discovery_reward(applied))
		if should_emit_signal:
			quest_progress_changed.emit()
		return applied
	return {}


func _stamp_stage_discovery_reward(applied: Dictionary, row: Dictionary, stage_id: String, slot: Dictionary) -> void:
	applied["source"] = "stage_discovery"
	applied["stage_id"] = stage_id
	applied["stage_reward_slot_id"] = str(slot.get("slot_id", row.get("stage_reward_slot_id", "")))
	applied["stage_reward_slot_label"] = str(slot.get("label", row.get("stage_reward_slot_label", "")))
	applied["stage_reward_kind"] = str(slot.get("kind", row.get("stage_reward_kind", "")))
	for key in ["icon_frame_set", "icon_frame_name", "preview_type_id", "reward_type", "best_fit", "server_authoritative"]:
		if row.has(key) and (not applied.has(key) or str(applied.get(key, "")).strip_edges() == ""):
			applied[key] = row.get(key)


func _compact_stage_discovery_reward(grant: Dictionary) -> Dictionary:
	var compact: Dictionary = {}
	for key in [
		"label", "amount", "source", "grant_kind", "profile_key", "reward_type",
		"catalog_id", "item_id", "stage_id", "stage_reward_slot_id",
		"stage_reward_slot_label", "stage_reward_kind", "icon_frame_set",
		"icon_frame_name", "preview_type_id", "best_fit", "server_authoritative",
		"super_random_key_index", "weighted_reward_label", "weighted_reward_source",
		"stone_id", "legend_stone_id", "unique"
	]:
		if grant.has(key):
			compact[key] = grant.get(key)
	var card: Dictionary = _as_dictionary(grant.get("card", {}))
	if not card.is_empty():
		compact["card"] = _compact_reward_card(card)
	var item: Dictionary = _as_dictionary(grant.get("item", {}))
	if not item.is_empty():
		compact["item"] = _compact_reward_item(item)
	return compact


func _compact_reward_card(card: Dictionary) -> Dictionary:
	var compact: Dictionary = {}
	for key in ["catalog_id", "id", "asset_id", "name", "rarity", "grade", "stars", "class", "class_name", "color", "art_path", "card_art_path"]:
		if card.has(key):
			compact[key] = card.get(key)
	return compact


func _compact_reward_item(item: Dictionary) -> Dictionary:
	var compact: Dictionary = {}
	for key in ["item_id", "id", "name", "grade", "class", "type", "description", "icon_frame_set", "icon_frame_name"]:
		if item.has(key):
			compact[key] = item.get(key)
	return compact


func _apply_reward_rows(rows_variant: Variant) -> Array:
	var granted_rewards: Array = []
	if rows_variant is not Array:
		return granted_rewards
	for row_variant in rows_variant:
		if row_variant is not Dictionary:
			continue
		var granted: Dictionary = _apply_reward_row((row_variant as Dictionary).duplicate(true))
		if granted.is_empty():
			continue
		granted_rewards.append(granted)
	return granted_rewards


func _legend_stone_frame_name(stone_id: int) -> String:
	return "stone_%d.png" % clampi(stone_id - 1, 0, 11)


func _legend_stone_is_owned_or_slotted(stone_id: int) -> bool:
	var safe_stone_id := clampi(stone_id, 1, 12)
	var inventory := _sanitize_numeric_array(player_profile.get("legend_inventory", []), 12, 0, 0)
	var slots := _sanitize_numeric_array(player_profile.get("legend_slots", []), 4, 0, 0)
	return _safe_int(inventory[safe_stone_id - 1], 0) > 0 or slots.has(safe_stone_id)


func _apply_legend_stone_reward(row: Dictionary, amount: int, label: String, source: String) -> Dictionary:
	var raw_stone_id := _safe_int(row.get("stone_id", row.get("legend_stone_id", 0)), 0)
	if raw_stone_id < 1 or raw_stone_id > 12:
		return {}
	var stone_id := clampi(raw_stone_id, 1, 12)
	if _legend_stone_is_owned_or_slotted(stone_id):
		return {}
	var inventory := _sanitize_numeric_array(player_profile.get("legend_inventory", []), 12, 0, 0)
	inventory[stone_id - 1] = maxi(_safe_int(inventory[stone_id - 1], 0), 0) + maxi(amount, 1)
	player_profile["legend_inventory"] = inventory
	var grant_label := label if label.strip_edges() != "" else "Spirit Stone %d" % stone_id
	return {
		"label": grant_label,
		"amount": maxi(amount, 1),
		"source": source,
		"grant_kind": "legend_stone",
		"stone_id": stone_id,
		"legend_stone_id": stone_id,
		"reward_type": "legend_stone",
		"unique": true,
		"icon_frame_set": "stone",
		"icon_frame_name": _legend_stone_frame_name(stone_id),
	}


func _reward_row_generic_drop_chance(row: Dictionary) -> float:
	var raw_chance: Variant = null
	for key in ["drop_chance", "reward_chance", "grant_chance"]:
		if row.has(key):
			raw_chance = row.get(key)
			break
	if raw_chance == null:
		return 1.0
	var chance := clampf(float(raw_chance), 0.0, 100.0)
	if chance > 1.0:
		chance *= 0.01
	return chance


func _apply_reward_row(row: Dictionary) -> Dictionary:
	var amount: int = max(int(row.get("amount", row.get("value", 0))), 0)
	if amount <= 0:
		return {}
	var label: String = str(row.get("label", "Reward"))
	var source: String = str(row.get("source", "repeatable"))
	var generic_drop_chance := _reward_row_generic_drop_chance(row)
	if generic_drop_chance <= 0.0:
		return {}
	if generic_drop_chance < 1.0:
		var chance_rng := RandomNumberGenerator.new()
		chance_rng.randomize()
		if chance_rng.randf() > generic_drop_chance:
			return {}
	match str(row.get("grant_kind", "")):
		"legend_stone":
			return _apply_legend_stone_reward(row, amount, label, source)
		"emblem_shard":
			player_profile["emblem_shard"] = maxi(_safe_int(player_profile.get("emblem_shard", 0), 0), 0) + amount
			return {
				"label": label if label.strip_edges() != "" else "Emblem Shard",
				"amount": amount,
				"source": source,
				"grant_kind": "emblem_shard",
				"reward_type": "emblem_shard",
				"profile_key": "emblem_shard",
				"source_label": str(row.get("source_label", "")),
				"icon_frame_set": "item_icon",
				"icon_frame_name": "rewardicon_emblem_0.png",
			}
		"weighted_reward":
			var entries: Array = row.get("reward_entries", []) if row.get("reward_entries", []) is Array else []
			var picked_entry: Dictionary = _pick_weighted_reward_entry(entries)
			if picked_entry.is_empty():
				return {}
			var picked_rows: Array = picked_entry.get("reward_rows", []) if picked_entry.get("reward_rows", []) is Array else []
			if picked_rows.is_empty():
				return {}
			var picked_row: Dictionary = _as_dictionary(picked_rows[0]).duplicate(true)
			if picked_row.is_empty():
				return {}
			if not picked_row.has("source"):
				picked_row["source"] = source
			var granted := _apply_reward_row(picked_row)
			if not granted.is_empty():
				granted["weighted_reward_label"] = label
				granted["weighted_reward_source"] = source
			return granted
		"profile_counter":
			var profile_key: String = _canonical_profile_counter_key(row.get("profile_key", ""))
			if profile_key.is_empty():
				return {}
			var key_index := _super_random_key_index_for_profile_key(profile_key)
			if key_index >= 0:
				var keys := _sanitize_numeric_array(player_profile.get("super_random_keys", []), 6, 0, 0)
				keys[key_index] = clampi(_safe_int(keys[key_index], 0) + amount, 0, MAX_PROFILE_COUNTER_VALUE)
				player_profile["super_random_keys"] = keys
				return {
					"label": label,
					"amount": amount,
					"source": source,
					"grant_kind": "profile_counter",
					"profile_key": "super_random_keys",
					"reward_type": profile_key,
					"super_random_key_index": key_index,
					"icon_frame_set": "item_icon",
					"icon_frame_name": "rewardicon_key_%d.png" % (key_index + 1),
				}
			_add_profile_counter_bounded(profile_key, amount)
			var profile_grant := {
				"label": label,
				"amount": amount,
				"source": source,
				"grant_kind": "profile_counter",
				"profile_key": profile_key,
				"reward_type": str(row.get("reward_type", profile_key)),
			}
			var icon_name := _reward_icon_frame_name_for_row(row)
			if not icon_name.is_empty():
				profile_grant["icon_frame_set"] = _reward_icon_frame_set_for_row(row)
				profile_grant["icon_frame_name"] = icon_name
			return profile_grant
		"guild_contribution":
			var guild_info := _as_dictionary(guild_state.get("guild", {})).duplicate(true)
			guild_info["contribution"] = maxi(_safe_int(guild_info.get("contribution", 0), 0), 0) + amount
			guild_state["guild"] = guild_info
			return {
				"label": label,
				"amount": amount,
				"source": source,
				"grant_kind": "guild_contribution",
			}
		"catalog_card":
			var owned_card: Dictionary = _grant_card_from_catalog_id_internal(int(row.get("catalog_id", 0)))
			if owned_card.is_empty():
				return {}
			var exact_result := {
				"label": str(owned_card.get("name", label)),
				"amount": 1,
				"source": source,
				"grant_kind": "catalog_card",
				"catalog_id": int(row.get("catalog_id", 0)),
				"card": owned_card.duplicate(true),
				"party_changed": true,
			}
			for exact_key in ["exact_reward_reason", "exact_reward_note"]:
				if row.has(exact_key):
					exact_result[exact_key] = row.get(exact_key)
			return exact_result
		"random_card":
			var rarities: Array = ["N", "HN", "R"]
			var rarities_variant: Variant = row.get("rarities", rarities)
			if rarities_variant is Array:
				rarities = (rarities_variant as Array).duplicate()
			var drop_chance := clampf(float(row.get("card_drop_chance", 1.0)), 0.0, 100.0)
			if drop_chance > 1.0:
				drop_chance *= 0.01
			if drop_chance <= 0.0:
				return {}
			var reward_rng := RandomNumberGenerator.new()
			reward_rng.randomize()
			if drop_chance < 1.0:
				if reward_rng.randf() > drop_chance:
					return {}
			var selection_context := {
				"rarity_weights": _as_dictionary(row.get("rarity_weights", {})).duplicate(true),
				"allowed_rarities": rarities.duplicate(true),
			}
			var card_drop_policy := _card_drop_policy_for_reward_row(row)
			selection_context["card_drop_policy_id"] = str(card_drop_policy.get("id", ""))
			selection_context["card_drop_policy"] = card_drop_policy.duplicate(true)
			selection_context["target_form"] = _roll_card_drop_form_bucket(card_drop_policy, reward_rng)
			for context_key in ["stage_family_anchor_ids", "stage_family_count", "stage_family_seed", "stage_family_root_ids"]:
				if row.has(context_key):
					selection_context[context_key] = row.get(context_key)
			if _safe_bool(card_drop_policy.get("guaranteed_new", false)):
				selection_context["owned_catalog_counts"] = _owned_card_catalog_counts()
			if ["repeatable", "stage_discovery"].has(source):
				selection_context["recent_catalog_ids"] = _quest_recent_stage_card_catalog_ids()
				selection_context["recent_weight_scale"] = STAGE_RECENT_CATALOG_WEIGHT_SCALE
			var random_card: Dictionary = _grant_random_card_reward_internal(rarities, 0, selection_context)
			if random_card.is_empty():
				return {}
			if ["repeatable", "stage_discovery"].has(source):
				_record_recent_stage_card_catalog_id(int(random_card.get("catalog_id", random_card.get("id", 0))))
			return {
				"label": str(random_card.get("name", label)),
				"amount": 1,
				"source": source,
				"grant_kind": "random_card",
				"catalog_id": int(random_card.get("catalog_id", random_card.get("id", 0))),
				"card": random_card.duplicate(true),
				"party_changed": true,
			}
		"equipment_item":
			var granted_items := _grant_equipment_by_item_id_internal(int(row.get("item_id", 0)), amount)
			if granted_items.is_empty():
				return {}
			var item_manifest := items_catalog.get_item(int(row.get("item_id", 0)))
			return {
				"label": str(item_manifest.get("name", label)),
				"amount": granted_items.size(),
				"source": source,
				"grant_kind": "equipment_item",
				"item_id": int(row.get("item_id", 0)),
				"item": item_manifest.duplicate(true),
			}
		"random_equipment":
			var random_equipment := _grant_random_equipment_reward_internal({
				"class_id": int(row.get("class_id", 0)),
				"min_grade": int(row.get("min_grade", 1)),
				"max_grade": int(row.get("max_grade", 5)),
			})
			if random_equipment.is_empty():
				return {}
			var equipment_item := _as_dictionary(random_equipment.get("item", {}))
			return {
				"label": str(equipment_item.get("name", label)),
				"amount": 1,
				"source": source,
				"grant_kind": "random_equipment",
				"item_id": int(equipment_item.get("item_id", random_equipment.get("item_id", 0))),
				"item": equipment_item.duplicate(true),
			}
		_:
			return {}


func _reward_grant_summary(grants: Array) -> String:
	var lines: PackedStringArray = []
	for grant_variant in grants:
		var grant: Dictionary = _as_dictionary(grant_variant)
		if grant.is_empty():
			continue
		lines.append("%s x%d" % [
			str(grant.get("label", "Reward")),
			maxi(_safe_int(grant.get("amount", 1), 1), 1),
		])
	return "\n".join(lines)


func _format_number(value: int) -> String:
	var sign_text := "-" if value < 0 else ""
	var text := str(abs(value))
	var result := ""
	while text.length() > 3:
		result = ",%s%s" % [text.substr(text.length() - 3, 3), result]
		text = text.substr(0, text.length() - 3)
	return "%s%s%s" % [sign_text, text, result]


func _reward_grant_summary_compact(grants: Array, max_lines: int = 8) -> String:
	var totals := {}
	var order: Array[String] = []
	for grant_variant in grants:
		var grant: Dictionary = _as_dictionary(grant_variant)
		if grant.is_empty():
			continue
		var label := str(grant.get("label", "Reward")).strip_edges()
		if label == "":
			label = "Reward"
		var key_parts := [
			str(grant.get("grant_kind", "")),
			str(grant.get("profile_key", "")),
			str(grant.get("item_id", "")),
			label,
		]
		var key := "|".join(key_parts)
		if not totals.has(key):
			totals[key] = {
				"label": label,
				"amount": 0,
			}
			order.append(key)
		var total: Dictionary = totals[key]
		total["amount"] = maxi(_safe_int(total.get("amount", 0), 0), 0) + maxi(_safe_int(grant.get("amount", 1), 1), 1)
		totals[key] = total
	var lines: PackedStringArray = []
	for index in range(order.size()):
		if index >= maxi(max_lines, 1):
			lines.append("+%d more reward types" % (order.size() - index))
			break
		var total: Dictionary = totals[order[index]]
		lines.append("%s x%d" % [
			str(total.get("label", "Reward")),
			maxi(_safe_int(total.get("amount", 1), 1), 1),
		])
	return "\n".join(lines)


func _emit_reward_side_effects(grants: Array, extra_party_refresh: bool = false) -> void:
	var should_refresh_party := extra_party_refresh
	var should_refresh_equipment := false
	for grant_variant in grants:
		var grant: Dictionary = _as_dictionary(grant_variant)
		if grant.is_empty():
			continue
		should_refresh_party = should_refresh_party or _safe_bool(grant.get("party_changed", false))
		match str(grant.get("grant_kind", "")):
			"equipment_item", "random_equipment":
				should_refresh_equipment = true
	if should_refresh_party:
		party_changed.emit()
	if should_refresh_equipment:
		equipment_inventory_changed.emit()


func _mission_is_visible_for_level(mission: Dictionary, level: int) -> bool:
	return level >= maxi(_safe_int(mission.get("required_level", 1), 1), 1)


func _increment_mission_board_progress(event_key: String, amount: int, definitions: Array, state_key: String) -> bool:
	var increment: int = maxi(amount, 0)
	if increment <= 0:
		return false
	var level: int = get_player_level()
	var mission_state: Dictionary = _sanitize_mission_progress_state(player_profile.get(state_key, {}), _default_mission_entry_map(definitions))
	var missions: Dictionary = _as_dictionary(mission_state.get("missions", {}))
	var changed := false
	for mission_variant in definitions:
		var mission: Dictionary = _as_dictionary(mission_variant)
		if str(mission.get("event_key", "")).strip_edges() != event_key:
			continue
		if not _mission_is_visible_for_level(mission, level):
			continue
		var mission_id: String = str(mission.get("id", "")).strip_edges()
		if mission_id == "":
			continue
		var state_entry: Dictionary = _as_dictionary(missions.get(mission_id, {}))
		var target: int = maxi(_safe_int(mission.get("target", 1), 1), 1)
		var current_progress: int = maxi(_safe_int(state_entry.get("progress", 0), 0), 0)
		var next_progress: int = mini(current_progress + increment, target)
		if next_progress == current_progress:
			continue
		state_entry["progress"] = next_progress
		missions[mission_id] = state_entry
		changed = true
	if changed:
		mission_state["missions"] = missions
		player_profile[state_key] = mission_state
	return changed


func _increment_daily_mission_progress(event_key: String, amount: int = 1) -> bool:
	return _increment_mission_board_progress(event_key, amount, _daily_mission_definitions(), "daily_mission_state")


func _increment_weekly_mission_progress(event_key: String, amount: int = 1) -> bool:
	return _increment_mission_board_progress(event_key, amount, _weekly_mission_definitions(), "weekly_mission_state")


func _increment_activity_total(event_key: String, amount: int = 1) -> bool:
	var increment: int = maxi(amount, 0)
	if increment <= 0:
		return false
	var totals: Dictionary = _sanitize_activity_totals(player_profile.get("activity_totals", {}))
	var current_value: int = maxi(_safe_int(totals.get(event_key, 0), 0), 0)
	var next_value: int = current_value + increment
	if next_value == current_value:
		return false
	totals[event_key] = next_value
	player_profile["activity_totals"] = totals
	return true


func _record_battle_mode_clear_progress_internal(increment: int, metadata: Dictionary = {}, include_clear_activity: bool = false) -> bool:
	var changed := false
	var safe_increment := maxi(increment, 0)
	if safe_increment <= 0:
		return false
	if include_clear_activity:
		changed = _increment_activity_total("battle_mode_clear", safe_increment) or changed
	var battle_state: Dictionary = _sanitize_battle_reward_state(player_profile.get("battle_reward_state", {}))
	battle_state["daily_participation_count"] = maxi(_safe_int(battle_state.get("daily_participation_count", 0), 0), 0) + safe_increment
	battle_state["weekly_matches"] = maxi(_safe_int(battle_state.get("weekly_matches", 0), 0), 0) + safe_increment
	var victory := _safe_bool(metadata.get("victory", true))
	if victory:
		battle_state["weekly_wins"] = maxi(_safe_int(battle_state.get("weekly_wins", 0), 0), 0) + safe_increment
	player_profile["battle_reward_state"] = battle_state
	changed = true
	if victory:
		changed = _increment_activity_total("battle_mode_win", safe_increment) or changed
		changed = _increment_daily_mission_progress("battle_mode_win", safe_increment) or changed
		changed = _increment_weekly_mission_progress("battle_mode_win", safe_increment) or changed
	var match_id := str(metadata.get("match_id", "")).strip_edges()
	if match_id != "":
		changed = _complete_battle_mode_match_internal(match_id, victory) or changed
	return changed


func register_system_event(event_key: String, amount: int = 1, metadata: Dictionary = {}) -> bool:
	var key: String = event_key.strip_edges()
	var increment: int = maxi(amount, 0)
	if key == "" or increment <= 0:
		return false
	refresh_time_gated_profile_state(false, false)
	var changed := false
	changed = _increment_activity_total(key, increment) or changed
	match key:
		"quest_battle_clear":
			changed = _increment_daily_mission_progress("quest_battle_clear", increment) or changed
			changed = _increment_weekly_mission_progress("quest_battle_clear", increment) or changed
			var stage_id := str(metadata.get("stage_id", "")).strip_edges()
			if stage_id != "":
				var hellboss_result := _record_hellboss_mission_clear_internal(stage_id, _safe_bool(metadata.get("hellboss_force_spawn", false)))
				changed = _safe_bool(hellboss_result.get("state_changed", false)) or changed
		"enchant_card":
			changed = _increment_daily_mission_progress("enchant_card", increment) or changed
			changed = _increment_weekly_mission_progress("enchant_card", increment) or changed
		"evolve_card":
			changed = _increment_daily_mission_progress("evolve_card", increment) or changed
			changed = _increment_weekly_mission_progress("evolve_card", increment) or changed
		"devil_castle_enter":
			changed = _increment_daily_mission_progress("devil_castle_enter", increment) or changed
		"battle_mode_clear":
			changed = _record_battle_mode_clear_progress_internal(increment, metadata, false) or changed
		"battle_mode_win":
			changed = _increment_daily_mission_progress("battle_mode_win", increment) or changed
			changed = _increment_weekly_mission_progress("battle_mode_win", increment) or changed
		"hellgate_clear":
			var hellgate_reward_state: Dictionary = _sanitize_hellgate_reward_state(player_profile.get("hellgate_reward_state", {}))
			hellgate_reward_state["daily_participation_count"] = maxi(_safe_int(hellgate_reward_state.get("daily_participation_count", 0), 0), 0) + increment
			hellgate_reward_state["weekly_clears"] = maxi(_safe_int(hellgate_reward_state.get("weekly_clears", 0), 0), 0) + increment
			hellgate_reward_state["max_gate_index"] = maxi(
				_safe_int(hellgate_reward_state.get("max_gate_index", 0), 0),
				clampi(_safe_int(metadata.get("gate_index", 0), 0), 0, 3)
			)
			player_profile["hellgate_reward_state"] = hellgate_reward_state
			changed = true
			changed = _increment_daily_mission_progress("hellgate_clear", increment) or changed
			changed = _increment_weekly_mission_progress("hellgate_clear", increment) or changed
		"summon_card":
			changed = _increment_weekly_mission_progress("summon_card", increment) or changed
		_:
			changed = _increment_daily_mission_progress(key, increment) or changed
			changed = _increment_weekly_mission_progress(key, increment) or changed
	if changed:
		save_game()
		player_profile_changed.emit()
	return changed


func get_daily_mission_snapshot() -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	var config: Dictionary = EconomyBalanceScript.daily_mission_config()
	var state: Dictionary = _sanitize_daily_mission_state(player_profile.get("daily_mission_state", {}))
	var level: int = get_player_level()
	var rows: Array = []
	var complete_count := 0
	var claimable_count := 0
	for mission_variant in _daily_mission_definitions():
		var mission: Dictionary = _as_dictionary(mission_variant)
		if not _mission_is_visible_for_level(mission, level):
			continue
		var mission_id: String = str(mission.get("id", "")).strip_edges()
		var mission_state: Dictionary = _as_dictionary(_as_dictionary(state.get("missions", {})).get(mission_id, {}))
		var target: int = maxi(_safe_int(mission.get("target", 1), 1), 1)
		var progress: int = mini(maxi(_safe_int(mission_state.get("progress", 0), 0), 0), target)
		var claimed: bool = _safe_bool(mission_state.get("claimed", false))
		var complete: bool = progress >= target
		if complete:
			complete_count += 1
		if complete and not claimed:
			claimable_count += 1
		rows.append({
			"id": mission_id,
			"number": _safe_int(mission.get("number", 0), 0),
			"text": str(mission.get("template", "MISSION")) % [target],
			"target": target,
			"progress": progress,
			"claimed": claimed,
			"complete": complete,
			"claimable": complete and not claimed,
			"required_level": _safe_int(mission.get("required_level", 1), 1),
			"reward_rows": mission.get("reward_rows", []).duplicate(true) if mission.get("reward_rows", []) is Array else [],
			"reward_text": _reward_grant_summary(mission.get("reward_rows", [])),
		})
	var all_complete: bool = not rows.is_empty() and complete_count >= rows.size()
	var complete_all: Dictionary = _as_dictionary(config.get("complete_all", {}))
	return {
		"title": str(config.get("title", "DAILY MISSION")),
		"rows": rows,
		"claimable_count": claimable_count,
		"complete_count": complete_count,
		"total_count": rows.size(),
		"completion_claimed": _safe_bool(state.get("completion_claimed", false)),
		"completion_available": all_complete and not _safe_bool(state.get("completion_claimed", false)),
		"completion_text": str(complete_all.get("template", "Complete all missions for Day %d")) % [1],
		"completion_reward_text": _reward_grant_summary(complete_all.get("reward_rows", [])),
		"seconds_until_reset": get_seconds_until_next_local_reset(_daily_profile_reset_hour()),
	}


func claim_daily_mission(mission_id: String) -> Dictionary:
	var target_id: String = mission_id.strip_edges()
	if target_id == "":
		return {}
	refresh_time_gated_profile_state(false, false)
	var snapshot: Dictionary = get_daily_mission_snapshot()
	for row_variant in snapshot.get("rows", []):
		var row: Dictionary = _as_dictionary(row_variant)
		if str(row.get("id", "")) != target_id:
			continue
		if not _safe_bool(row.get("claimable", false)):
			return {}
		var granted_rewards: Array = _apply_reward_rows(row.get("reward_rows", []))
		if granted_rewards.is_empty():
			return {}
		var mission_state: Dictionary = _sanitize_daily_mission_state(player_profile.get("daily_mission_state", {}))
		var missions: Dictionary = _as_dictionary(mission_state.get("missions", {}))
		var state_entry: Dictionary = _as_dictionary(missions.get(target_id, {}))
		state_entry["claimed"] = true
		missions[target_id] = state_entry
		mission_state["missions"] = missions
		player_profile["daily_mission_state"] = mission_state
		save_game()
		player_profile_changed.emit()
		_emit_reward_side_effects(granted_rewards)
		return {
			"title": str(snapshot.get("title", "DAILY MISSION")),
			"body": "%s\n\n%s" % [str(row.get("text", "MISSION")), _reward_grant_summary(granted_rewards)],
			"grants": granted_rewards,
			"mission_id": target_id,
		}
	return {}


func claim_all_daily_mission_rewards() -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	var snapshot: Dictionary = get_daily_mission_snapshot()
	var state: Dictionary = _sanitize_daily_mission_state(player_profile.get("daily_mission_state", {}))
	var missions: Dictionary = _as_dictionary(state.get("missions", {}))
	var granted_rewards: Array = []
	var claimed_any := false
	for row_variant in snapshot.get("rows", []):
		var row: Dictionary = _as_dictionary(row_variant)
		if not _safe_bool(row.get("claimable", false)):
			continue
		for grant_variant in _apply_reward_rows(row.get("reward_rows", [])):
			if grant_variant is Dictionary:
				granted_rewards.append((grant_variant as Dictionary).duplicate(true))
		var state_entry: Dictionary = _as_dictionary(missions.get(str(row.get("id", "")), {}))
		state_entry["claimed"] = true
		missions[str(row.get("id", ""))] = state_entry
		claimed_any = true
	var refreshed_snapshot := get_daily_mission_snapshot()
	if _safe_bool(refreshed_snapshot.get("completion_available", false)):
		var complete_all: Dictionary = _as_dictionary(EconomyBalanceScript.daily_mission_config().get("complete_all", {}))
		for grant_variant in _apply_reward_rows(complete_all.get("reward_rows", [])):
			if grant_variant is Dictionary:
				granted_rewards.append((grant_variant as Dictionary).duplicate(true))
		state["completion_claimed"] = true
		claimed_any = true
	state["missions"] = missions
	if not claimed_any:
		return {}
	player_profile["daily_mission_state"] = state
	save_game()
	player_profile_changed.emit()
	_emit_reward_side_effects(granted_rewards)
	return {
		"title": str(snapshot.get("title", "DAILY MISSION")),
		"body": _reward_grant_summary(granted_rewards),
		"grants": granted_rewards,
	}


func get_weekly_mission_snapshot() -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	var config: Dictionary = EconomyBalanceScript.weekly_mission_config()
	var state: Dictionary = _sanitize_weekly_mission_state(player_profile.get("weekly_mission_state", {}))
	var level: int = get_player_level()
	var rows: Array = []
	var complete_count := 0
	var claimable_count := 0
	for mission_variant in _weekly_mission_definitions():
		var mission: Dictionary = _as_dictionary(mission_variant)
		if not _mission_is_visible_for_level(mission, level):
			continue
		var mission_id: String = str(mission.get("id", "")).strip_edges()
		var mission_state: Dictionary = _as_dictionary(_as_dictionary(state.get("missions", {})).get(mission_id, {}))
		var target: int = maxi(_safe_int(mission.get("target", 1), 1), 1)
		var progress: int = mini(maxi(_safe_int(mission_state.get("progress", 0), 0), 0), target)
		var claimed: bool = _safe_bool(mission_state.get("claimed", false))
		var complete: bool = progress >= target
		if complete:
			complete_count += 1
		if complete and not claimed:
			claimable_count += 1
		rows.append({
			"id": mission_id,
			"number": _safe_int(mission.get("number", rows.size() + 1), rows.size() + 1),
			"text": str(mission.get("template", "MISSION")) % [target],
			"target": target,
			"progress": progress,
			"claimed": claimed,
			"complete": complete,
			"claimable": complete and not claimed,
			"required_level": _safe_int(mission.get("required_level", 1), 1),
			"reward_rows": mission.get("reward_rows", []).duplicate(true) if mission.get("reward_rows", []) is Array else [],
			"reward_text": _reward_grant_summary(mission.get("reward_rows", [])),
		})
	var all_complete: bool = not rows.is_empty() and complete_count >= rows.size()
	var complete_all: Dictionary = _as_dictionary(config.get("complete_all", {}))
	return {
		"title": str(config.get("title", "WEEKLY MISSION")),
		"rows": rows,
		"claimable_count": claimable_count,
		"complete_count": complete_count,
		"total_count": rows.size(),
		"completion_claimed": _safe_bool(state.get("completion_claimed", false)),
		"completion_available": all_complete and not _safe_bool(state.get("completion_claimed", false)),
		"completion_text": str(complete_all.get("template", "Complete all weekly missions")),
		"completion_reward_text": _reward_grant_summary(complete_all.get("reward_rows", [])),
		"seconds_until_reset": get_seconds_until_next_local_weekly_reset(_weekly_profile_reset_iso_weekday(), _weekly_profile_reset_hour()),
		"timer_text": "MISSION CLOSE %s" % _format_seconds_as_clock(get_seconds_until_next_local_weekly_reset(_weekly_profile_reset_iso_weekday(), _weekly_profile_reset_hour())),
	}


func claim_weekly_mission(mission_id: String) -> Dictionary:
	var target_id: String = mission_id.strip_edges()
	if target_id == "":
		return {}
	refresh_time_gated_profile_state(false, false)
	var snapshot: Dictionary = get_weekly_mission_snapshot()
	for row_variant in snapshot.get("rows", []):
		var row: Dictionary = _as_dictionary(row_variant)
		if str(row.get("id", "")) != target_id:
			continue
		if not _safe_bool(row.get("claimable", false)):
			return {}
		var granted_rewards: Array = _apply_reward_rows(row.get("reward_rows", []))
		if granted_rewards.is_empty():
			return {}
		var mission_state: Dictionary = _sanitize_weekly_mission_state(player_profile.get("weekly_mission_state", {}))
		var missions: Dictionary = _as_dictionary(mission_state.get("missions", {}))
		var state_entry: Dictionary = _as_dictionary(missions.get(target_id, {}))
		state_entry["claimed"] = true
		missions[target_id] = state_entry
		mission_state["missions"] = missions
		player_profile["weekly_mission_state"] = mission_state
		save_game()
		player_profile_changed.emit()
		_emit_reward_side_effects(granted_rewards)
		return {
			"title": str(snapshot.get("title", "WEEKLY MISSION")),
			"body": "%s\n\n%s" % [str(row.get("text", "MISSION")), _reward_grant_summary(granted_rewards)],
			"grants": granted_rewards,
			"mission_id": target_id,
		}
	return {}


func claim_all_weekly_mission_rewards() -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	var snapshot: Dictionary = get_weekly_mission_snapshot()
	var state: Dictionary = _sanitize_weekly_mission_state(player_profile.get("weekly_mission_state", {}))
	var missions: Dictionary = _as_dictionary(state.get("missions", {}))
	var granted_rewards: Array = []
	var claimed_any := false
	for row_variant in snapshot.get("rows", []):
		var row: Dictionary = _as_dictionary(row_variant)
		if not _safe_bool(row.get("claimable", false)):
			continue
		for grant_variant in _apply_reward_rows(row.get("reward_rows", [])):
			if grant_variant is Dictionary:
				granted_rewards.append((grant_variant as Dictionary).duplicate(true))
		var state_entry: Dictionary = _as_dictionary(missions.get(str(row.get("id", "")), {}))
		state_entry["claimed"] = true
		missions[str(row.get("id", ""))] = state_entry
		claimed_any = true
	if _safe_bool(snapshot.get("completion_available", false)):
		var complete_all: Dictionary = _as_dictionary(EconomyBalanceScript.weekly_mission_config().get("complete_all", {}))
		for grant_variant in _apply_reward_rows(complete_all.get("reward_rows", [])):
			if grant_variant is Dictionary:
				granted_rewards.append((grant_variant as Dictionary).duplicate(true))
		state["completion_claimed"] = true
		claimed_any = true
	state["missions"] = missions
	if not claimed_any:
		return {}
	player_profile["weekly_mission_state"] = state
	save_game()
	player_profile_changed.emit()
	_emit_reward_side_effects(granted_rewards)
	return {
		"title": str(snapshot.get("title", "WEEKLY MISSION")),
		"body": _reward_grant_summary(granted_rewards),
		"grants": granted_rewards,
	}


func get_achievement_snapshot() -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	var config: Dictionary = EconomyBalanceScript.achievement_config()
	var state: Dictionary = _sanitize_achievement_state(player_profile.get("achievement_state", {}))
	var totals: Dictionary = _sanitize_activity_totals(player_profile.get("activity_totals", {}))
	var level: int = get_player_level()
	var rows: Array = []
	var complete_count := 0
	var claimable_count := 0
	for achievement_variant in _achievement_definitions():
		var achievement: Dictionary = _as_dictionary(achievement_variant)
		if not _mission_is_visible_for_level(achievement, level):
			continue
		var achievement_id: String = str(achievement.get("id", "")).strip_edges()
		var claim_state: Dictionary = _as_dictionary(_as_dictionary(state.get("claimed", {})).get(achievement_id, {}))
		var event_key: String = str(achievement.get("event_key", "")).strip_edges()
		var target: int = maxi(_safe_int(achievement.get("target", 1), 1), 1)
		var progress: int = mini(maxi(_safe_int(totals.get(event_key, 0), 0), 0), target)
		var claimed: bool = _safe_bool(claim_state.get("claimed", false))
		var complete: bool = progress >= target
		var objective_text := _format_mission_counter_text(achievement.get("template", "ACHIEVEMENT"), target, "ACHIEVEMENT")
		var description_text := _format_mission_counter_text(achievement.get("description", ""), target, "")
		if complete:
			complete_count += 1
		if complete and not claimed:
			claimable_count += 1
		rows.append({
			"id": achievement_id,
			"number": _safe_int(achievement.get("number", rows.size() + 1), rows.size() + 1),
			"title": str(achievement.get("title", objective_text)),
			"text": objective_text,
			"description": description_text,
			"target": target,
			"progress": progress,
			"claimed": claimed,
			"complete": complete,
			"claimable": complete and not claimed,
			"required_level": _safe_int(achievement.get("required_level", 1), 1),
			"reward_rows": achievement.get("reward_rows", []).duplicate(true) if achievement.get("reward_rows", []) is Array else [],
			"reward_text": _reward_grant_summary(achievement.get("reward_rows", [])),
		})
	return {
		"title": str(config.get("title", "ACHIEVEMENTS")),
		"rows": rows,
		"claimable_count": claimable_count,
		"complete_count": complete_count,
		"total_count": rows.size(),
		"completion_claimed": false,
		"completion_available": claimable_count > 0,
		"completion_text": "Claim all completed achievements",
		"completion_reward_text": "",
		"seconds_until_reset": -1,
		"timer_text": str(config.get("timer_text", "PROGRESS TRACKED PERMANENTLY")),
		"hint_text": str(config.get("hint_text", "Earn legacy titles and claim every reward you unlock.")),
	}


func claim_achievement(achievement_id: String) -> Dictionary:
	var target_id: String = achievement_id.strip_edges()
	if target_id == "":
		return {}
	refresh_time_gated_profile_state(false, false)
	var snapshot: Dictionary = get_achievement_snapshot()
	for row_variant in snapshot.get("rows", []):
		var row: Dictionary = _as_dictionary(row_variant)
		if str(row.get("id", "")) != target_id:
			continue
		if not _safe_bool(row.get("claimable", false)):
			return {}
		var granted_rewards: Array = _apply_reward_rows(row.get("reward_rows", []))
		if granted_rewards.is_empty():
			return {}
		var achievement_state: Dictionary = _sanitize_achievement_state(player_profile.get("achievement_state", {}))
		var claimed: Dictionary = _as_dictionary(achievement_state.get("claimed", {}))
		claimed[target_id] = {"claimed": true}
		achievement_state["claimed"] = claimed
		player_profile["achievement_state"] = achievement_state
		save_game()
		player_profile_changed.emit()
		_emit_reward_side_effects(granted_rewards)
		var body_lines: PackedStringArray = []
		var row_title: String = str(row.get("title", "")).strip_edges()
		var row_description: String = str(row.get("description", "")).strip_edges()
		var row_text: String = str(row.get("text", "ACHIEVEMENT")).strip_edges()
		if row_title != "":
			body_lines.append(row_title)
		if row_description != "":
			body_lines.append(row_description)
		elif row_text != "":
			body_lines.append(row_text)
		body_lines.append("")
		body_lines.append(_reward_grant_summary(granted_rewards))
		return {
			"title": str(snapshot.get("title", "ACHIEVEMENTS")),
			"body": "\n".join(body_lines),
			"grants": granted_rewards,
			"mission_id": target_id,
		}
	return {}


func claim_all_achievement_rewards() -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	var snapshot: Dictionary = get_achievement_snapshot()
	var achievement_state: Dictionary = _sanitize_achievement_state(player_profile.get("achievement_state", {}))
	var claimed: Dictionary = _as_dictionary(achievement_state.get("claimed", {}))
	var granted_rewards: Array = []
	var claimed_any := false
	for row_variant in snapshot.get("rows", []):
		var row: Dictionary = _as_dictionary(row_variant)
		if not _safe_bool(row.get("claimable", false)):
			continue
		for grant_variant in _apply_reward_rows(row.get("reward_rows", [])):
			if grant_variant is Dictionary:
				granted_rewards.append((grant_variant as Dictionary).duplicate(true))
		claimed[str(row.get("id", ""))] = {"claimed": true}
		claimed_any = true
	if not claimed_any:
		return {}
	achievement_state["claimed"] = claimed
	player_profile["achievement_state"] = achievement_state
	save_game()
	player_profile_changed.emit()
	_emit_reward_side_effects(granted_rewards)
	return {
		"title": str(snapshot.get("title", "ACHIEVEMENTS")),
		"body": _reward_grant_summary(granted_rewards),
		"grants": granted_rewards,
	}


func _battle_mode_config() -> Dictionary:
	if not battle_mode_config_cache.is_empty():
		return battle_mode_config_cache.duplicate(true)
	if FileAccess.file_exists(BATTLE_MODE_CONFIG_PATH):
		var file := FileAccess.open(BATTLE_MODE_CONFIG_PATH, FileAccess.READ)
		if file != null:
			var parsed: Variant = JSON.parse_string(file.get_as_text())
			if parsed is Dictionary:
				battle_mode_config_cache = (parsed as Dictionary).duplicate(true)
	if battle_mode_config_cache.is_empty():
		battle_mode_config_cache = _battle_mode_fallback_config()
	return battle_mode_config_cache.duplicate(true)


func _battle_mode_fallback_config() -> Dictionary:
	return {
		"season": {
			"rival_count": BATTLE_MODE_DEFAULT_RIVAL_COUNT,
			"legacy_rival_limit": BATTLE_MODE_DEFAULT_LEGACY_LIMIT,
			"recent_log_limit": BATTLE_MODE_DEFAULT_RECENT_LOG_LIMIT,
			"sim_tick_seconds": BATTLE_MODE_DEFAULT_SIM_TICK_SECONDS,
			"max_catchup_ticks": BATTLE_MODE_DEFAULT_MAX_CATCHUP_TICKS,
			"win_score": BATTLE_MODE_DEFAULT_WIN_SCORE,
			"loss_score": BATTLE_MODE_DEFAULT_LOSS_SCORE,
			"nemesis_bonus": BATTLE_MODE_DEFAULT_NEMESIS_BONUS,
			"base_rating": BATTLE_MODE_DEFAULT_BASE_RATING,
			"wine_cost": BATTLE_MODE_DEFAULT_WINE_COST,
			"match_coin_reward": BATTLE_MODE_DEFAULT_MATCH_COIN_REWARD,
			"pending_forfeit_seconds": BATTLE_MODE_DEFAULT_PENDING_FORFEIT_SECONDS,
		},
		"names": {
			"prefixes": ["bigboot", "Moon", "Crimson", "Ash", "Rook", "Noct"],
			"suffixes": ["5", "99", "cat", "rush", "vex", "owl"],
			"titles": ["Arena Menace", "Quiet Climber", "Combo Gremlin", "Rank Bully"],
		},
		"archetypes": [
			{"id": "balanced", "title": "Balanced Bruiser", "mood": "steady", "description": "A flexible ladder grinder.", "activity": 5, "skill": 5, "roster_colors": PARTY_ORDER.duplicate()},
		],
		"shop_offers": [],
	}


func _battle_mode_season_config() -> Dictionary:
	return _as_dictionary(_battle_mode_config().get("season", {}))


func _battle_mode_setting(key: String, fallback: int) -> int:
	return maxi(_safe_int(_battle_mode_season_config().get(key, fallback), fallback), 0)


func _battle_mode_wine_cost() -> int:
	return maxi(_battle_mode_setting("wine_cost", BATTLE_MODE_DEFAULT_WINE_COST), 1)


func _battle_mode_pending_forfeit_seconds() -> int:
	return maxi(_battle_mode_setting("pending_forfeit_seconds", BATTLE_MODE_DEFAULT_PENDING_FORFEIT_SECONDS), 60)


func _battle_mode_seed(text: String) -> int:
	return maxi(abs(hash(text)), 1)


func _battle_mode_roll_season_state(previous_state: Dictionary, season_id: String) -> Dictionary:
	var state := _new_battle_mode_state(season_id)
	state["player_rating"] = maxi(_safe_int(previous_state.get("player_rating", BATTLE_MODE_DEFAULT_BASE_RATING), BATTLE_MODE_DEFAULT_BASE_RATING), 1)
	state["battle_party_ids"] = _sanitize_numeric_array(previous_state.get("battle_party_ids", []), BATTLE_MODE_PARTY_SLOT_COUNT, -1, -1)
	state["legacy_rivals"] = _battle_mode_legacy_from_state(previous_state)
	state["last_sim_unix"] = int(Time.get_unix_time_from_system())
	state["recent_logs"] = _battle_mode_append_log([], "", "New ranked season opened. Rivals are moving again.", "season")
	return state


func _battle_mode_legacy_from_state(state: Dictionary) -> Array:
	var limit := _battle_mode_setting("legacy_rival_limit", BATTLE_MODE_DEFAULT_LEGACY_LIMIT)
	var candidates: Array = []
	for source_key in ["rivals", "legacy_rivals"]:
		var source: Array = state.get(source_key, []) if state.get(source_key, []) is Array else []
		for rival_variant: Variant in source:
			if rival_variant is not Dictionary:
				continue
			var rival := _sanitize_battle_mode_rival(rival_variant as Dictionary)
			if rival.is_empty():
				continue
			candidates.append(rival)
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var score_a := _safe_int(a.get("nemesis_level", 0), 0) * 100 + _safe_int(a.get("times_fought", 0), 0) * 8 + _safe_int(a.get("times_beaten_player", 0), 0) * 12
		var score_b := _safe_int(b.get("nemesis_level", 0), 0) * 100 + _safe_int(b.get("times_fought", 0), 0) * 8 + _safe_int(b.get("times_beaten_player", 0), 0) * 12
		if score_a == score_b:
			return str(a.get("id", "")) < str(b.get("id", ""))
		return score_a > score_b
	)
	var result: Array = []
	var seen := {}
	for rival_variant: Variant in candidates:
		var rival := _as_dictionary(rival_variant).duplicate(true)
		var rival_id := str(rival.get("id", "")).strip_edges()
		if rival_id == "" or seen.has(rival_id):
			continue
		seen[rival_id] = true
		rival["weekly_score"] = 0
		rival["streak"] = 0
		result.append(rival)
		if result.size() >= limit:
			break
	return result


func _ensure_battle_mode_state_ready(simulate: bool = false) -> bool:
	var current_season := get_local_weekly_reset_stamp(_weekly_profile_reset_iso_weekday(), _weekly_profile_reset_hour())
	var state := _sanitize_battle_mode_state(player_profile.get("battle_mode_state", {}))
	var changed := false
	if str(state.get("season_id", "")).strip_edges() != current_season:
		state = _battle_mode_roll_season_state(state, current_season)
		changed = true
	var target_count := maxi(_battle_mode_setting("rival_count", BATTLE_MODE_DEFAULT_RIVAL_COUNT), 8)
	var rivals: Array = state.get("rivals", []) if state.get("rivals", []) is Array else []
	if rivals.size() < target_count:
		state["rivals"] = _battle_mode_generate_rivals(state, target_count)
		changed = true
	if str(state.get("selected_rival_id", "")).strip_edges() == "" or _battle_mode_find_rival_index(state, str(state.get("selected_rival_id", ""))) < 0:
		var suggested := _battle_mode_suggested_rivals(state, 1)
		if not suggested.is_empty():
			state["selected_rival_id"] = str(_as_dictionary(suggested[0]).get("id", ""))
			changed = true
	if battle_party.is_empty():
		battle_party = _sanitize_social_party(state.get("battle_party_ids", null), BATTLE_MODE_PARTY_SLOT_COUNT, Callable(self, "_get_default_battle_party_cards"), true)
		state["battle_party_ids"] = _social_party_ids(battle_party)
		changed = true
	if simulate:
		changed = _battle_mode_simulate_until_now(state) or changed
	player_profile["battle_mode_state"] = state
	return changed


func _battle_mode_generate_rivals(state: Dictionary, target_count: int) -> Array:
	var result: Array = []
	var seen_ids := {}
	var legacy: Array = state.get("legacy_rivals", []) if state.get("legacy_rivals", []) is Array else []
	for legacy_variant: Variant in legacy:
		if legacy_variant is not Dictionary:
			continue
		var carried := _sanitize_battle_mode_rival(legacy_variant as Dictionary)
		if carried.is_empty():
			continue
		carried["weekly_score"] = 0
		carried["streak"] = 0
		result.append(carried)
		seen_ids[str(carried.get("id", ""))] = true
	var config := _battle_mode_config()
	var archetypes: Array = config.get("archetypes", []) if config.get("archetypes", []) is Array else []
	if archetypes.is_empty():
		archetypes = _battle_mode_fallback_config().get("archetypes", [])
	var names := _as_dictionary(config.get("names", {}))
	var prefixes: Array = names.get("prefixes", []) if names.get("prefixes", []) is Array else ["Rival"]
	var suffixes: Array = names.get("suffixes", []) if names.get("suffixes", []) is Array else ["5"]
	var titles: Array = names.get("titles", []) if names.get("titles", []) is Array else ["Arena Rival"]
	var season_id := str(state.get("season_id", get_local_weekly_reset_stamp(_weekly_profile_reset_iso_weekday(), _weekly_profile_reset_hour())))
	var guard := 0
	while result.size() < target_count and guard < target_count * 6:
		var index := result.size() + guard
		var rng := RandomNumberGenerator.new()
		rng.seed = _battle_mode_seed("%s|%s|rival|%d" % [save_guid, season_id, index])
		var archetype := _as_dictionary(archetypes[rng.randi_range(0, archetypes.size() - 1)])
		var prefix := str(prefixes[rng.randi_range(0, prefixes.size() - 1)])
		var suffix := str(suffixes[rng.randi_range(0, suffixes.size() - 1)])
		var rival_name := "%s%s" % [prefix, suffix]
		var rival_id := "rival_%s_%d" % [rival_name.to_lower().replace(" ", "_"), index]
		guard += 1
		if seen_ids.has(rival_id):
			continue
		seen_ids[rival_id] = true
		var rating := maxi(BATTLE_MODE_DEFAULT_BASE_RATING + rng.randi_range(-260, 420) + result.size() * 8, 650)
		var roster := _battle_mode_roster_for_archetype(archetype, rng, rating)
		var title := str(archetype.get("title", titles[rng.randi_range(0, titles.size() - 1)]))
		if rng.randi_range(0, 4) == 0:
			title = str(titles[rng.randi_range(0, titles.size() - 1)])
		result.append({
			"id": rival_id,
			"name": rival_name,
			"title": title,
			"archetype": str(archetype.get("id", "balanced")),
			"mood": str(archetype.get("mood", "steady")),
			"description": str(archetype.get("description", "")),
			"rating": rating,
			"weekly_score": rng.randi_range(0, 180),
			"streak": rng.randi_range(-1, 2),
			"activity": clampi(_safe_int(archetype.get("activity", 5), 5) + rng.randi_range(-1, 1), 1, 10),
			"skill": clampi(_safe_int(archetype.get("skill", 5), 5) + rng.randi_range(-1, 1), 1, 10),
			"nemesis_level": 0,
			"times_fought": 0,
			"times_beaten_player": 0,
			"times_lost_to_player": 0,
			"last_result": "",
			"last_seen_unix": 0,
			"roster_catalog_ids": roster.get("catalog_ids", []),
			"roster_levels": roster.get("levels", []),
		})
	return result


func _battle_mode_roster_for_archetype(archetype: Dictionary, rng: RandomNumberGenerator, rating: int) -> Dictionary:
	var colors: Array = archetype.get("roster_colors", []) if archetype.get("roster_colors", []) is Array else PARTY_ORDER.duplicate()
	while colors.size() < BATTLE_MODE_PARTY_SLOT_COUNT:
		colors.append(PARTY_ORDER[colors.size() % PARTY_ORDER.size()])
	var catalog_ids: Array = []
	var levels: Array = []
	for slot_index in range(BATTLE_MODE_PARTY_SLOT_COUNT):
		var color := str(colors[slot_index]).strip_edges().to_lower()
		var catalog_id := _battle_mode_catalog_id_for_color(color, rng)
		catalog_ids.append(catalog_id)
		var catalog_card := card_catalog.find_card_by_id(catalog_id)
		var max_level := _catalog_max_level_for_entry(catalog_card)
		var level_base := 1 + int(floor(float(maxi(rating - 650, 0)) / 95.0))
		levels.append(clampi(level_base + rng.randi_range(0, 4), 1, max_level))
	return {
		"catalog_ids": catalog_ids,
		"levels": levels,
	}


func _battle_mode_catalog_id_for_color(color: String, rng: RandomNumberGenerator) -> int:
	var pool := _battle_mode_roster_pool(color)
	if pool.is_empty():
		pool = _battle_mode_roster_pool("")
	if pool.is_empty():
		return 1
	return int(pool[rng.randi_range(0, pool.size() - 1)])


func _battle_mode_roster_pool(color: String) -> Array:
	var key := color.strip_edges().to_lower()
	if battle_mode_roster_pool_cache.has(key):
		return (battle_mode_roster_pool_cache[key] as Array).duplicate()
	var pool: Array = []
	for card_variant: Variant in card_catalog.get_all_cards():
		if card_variant is not Dictionary:
			continue
		var card := card_variant as Dictionary
		if _is_utility_reward_card(card):
			continue
		if key != "" and str(card.get("color", "")).strip_edges().to_lower() != key:
			continue
		if max(_safe_int(card.get("atk", 0), 0), _safe_int(card.get("hp", 0), 0)) <= 0:
			continue
		var catalog_id := _safe_int(card.get("catalog_id", card.get("id", -1)), -1)
		if catalog_id > 0:
			pool.append(catalog_id)
	if pool.is_empty() and key != "":
		return _battle_mode_roster_pool("")
	battle_mode_roster_pool_cache[key] = pool.duplicate()
	return pool


func _battle_mode_simulate_until_now(state: Dictionary) -> bool:
	var now_unix := int(Time.get_unix_time_from_system())
	var tick_seconds := maxi(_battle_mode_setting("sim_tick_seconds", BATTLE_MODE_DEFAULT_SIM_TICK_SECONDS), 900)
	var max_ticks := maxi(_battle_mode_setting("max_catchup_ticks", BATTLE_MODE_DEFAULT_MAX_CATCHUP_TICKS), 1)
	var last_sim := maxi(_safe_int(state.get("last_sim_unix", 0), 0), 0)
	if last_sim <= 0:
		state["last_sim_unix"] = now_unix
		return true
	var elapsed := maxi(now_unix - last_sim, 0)
	var ticks := mini(int(floor(float(elapsed) / float(tick_seconds))), max_ticks)
	if ticks <= 0:
		return false
	var rivals: Array = state.get("rivals", []) if state.get("rivals", []) is Array else []
	var win_score := _battle_mode_setting("win_score", BATTLE_MODE_DEFAULT_WIN_SCORE)
	var loss_score := _battle_mode_setting("loss_score", BATTLE_MODE_DEFAULT_LOSS_SCORE)
	for tick_index in range(ticks):
		var rng := RandomNumberGenerator.new()
		rng.seed = _battle_mode_seed("%s|%s|sim|%d|%d" % [save_guid, str(state.get("season_id", "")), last_sim, tick_index])
		for rival_index in range(rivals.size()):
			var rival := _as_dictionary(rivals[rival_index]).duplicate(true)
			if rival.is_empty():
				continue
			var activity := clampi(_safe_int(rival.get("activity", 5), 5), 1, 10)
			if rng.randi_range(1, 12) > activity:
				continue
			var skill := clampi(_safe_int(rival.get("skill", 5), 5), 1, 10)
			var rating := maxi(_safe_int(rival.get("rating", BATTLE_MODE_DEFAULT_BASE_RATING), BATTLE_MODE_DEFAULT_BASE_RATING), 1)
			var win_chance := clampi(38 + skill * 5 + int(float(rating - 1000) / 45.0), 22, 78)
			var won := rng.randi_range(1, 100) <= win_chance
			var nemesis_bonus := _battle_mode_setting("nemesis_bonus", BATTLE_MODE_DEFAULT_NEMESIS_BONUS) if _safe_int(rival.get("nemesis_level", 0), 0) > 0 and won else 0
			rival["weekly_score"] = maxi(_safe_int(rival.get("weekly_score", 0), 0), 0) + (win_score + nemesis_bonus if won else loss_score)
			rival["rating"] = maxi(rating + (rng.randi_range(8, 18) if won else -rng.randi_range(4, 12)), 500)
			rival["streak"] = maxi(_safe_int(rival.get("streak", 0), 0), 0) + 1 if won else mini(_safe_int(rival.get("streak", 0), 0), 0) - 1
			if won and rng.randi_range(1, 100) <= 6:
				state["recent_logs"] = _battle_mode_append_log(state.get("recent_logs", []), str(rival.get("id", "")), "%s climbed again while you were away." % str(rival.get("name", "A rival")), "movement")
			rivals[rival_index] = rival
	state["rivals"] = rivals
	state["last_sim_unix"] = last_sim + ticks * tick_seconds
	return true


func _battle_mode_append_log(logs_variant: Variant, rival_id: String, message: String, kind: String = "info") -> Array:
	var limit := _battle_mode_setting("recent_log_limit", BATTLE_MODE_DEFAULT_RECENT_LOG_LIMIT)
	var logs := _sanitize_battle_mode_logs(logs_variant, limit)
	logs.append({
		"unix": int(Time.get_unix_time_from_system()),
		"rival_id": rival_id.strip_edges(),
		"message": message.strip_edges(),
		"kind": kind.strip_edges(),
	})
	while logs.size() > limit:
		logs.remove_at(0)
	return logs


func _battle_mode_find_rival_index(state: Dictionary, rival_id: String) -> int:
	var rivals: Array = state.get("rivals", []) if state.get("rivals", []) is Array else []
	for index in range(rivals.size()):
		var rival := _as_dictionary(rivals[index])
		if str(rival.get("id", "")).strip_edges() == rival_id.strip_edges():
			return index
	return -1


func _battle_mode_selected_rival(state: Dictionary) -> Dictionary:
	var index := _battle_mode_find_rival_index(state, str(state.get("selected_rival_id", "")))
	if index < 0:
		return {}
	var rivals: Array = state.get("rivals", []) if state.get("rivals", []) is Array else []
	return _as_dictionary(rivals[index]).duplicate(true)


func _battle_mode_suggested_rivals(state: Dictionary, limit: int = 4) -> Array:
	var player_rating := maxi(_safe_int(state.get("player_rating", BATTLE_MODE_DEFAULT_BASE_RATING), BATTLE_MODE_DEFAULT_BASE_RATING), 1)
	var rivals: Array = state.get("rivals", []) if state.get("rivals", []) is Array else []
	var candidates: Array = []
	for rival_variant: Variant in rivals:
		var rival := _as_dictionary(rival_variant).duplicate(true)
		if rival.is_empty():
			continue
		rival["match_distance"] = abs(_safe_int(rival.get("rating", player_rating), player_rating) - player_rating) - _safe_int(rival.get("nemesis_level", 0), 0) * 35
		candidates.append(rival)
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var dist_a := _safe_int(a.get("match_distance", 0), 0)
		var dist_b := _safe_int(b.get("match_distance", 0), 0)
		if dist_a == dist_b:
			return _safe_int(a.get("weekly_score", 0), 0) > _safe_int(b.get("weekly_score", 0), 0)
		return dist_a < dist_b
	)
	return candidates.slice(0, mini(maxi(limit, 0), candidates.size()))


func _battle_mode_ranking_rows(state: Dictionary, limit: int = 8) -> Array:
	var rows: Array = []
	var player_name := str(player_profile.get("username", "PLAYER")).to_upper()
	rows.append({
		"rival_id": "player",
		"rank": "#-",
		"name": player_name,
		"title": "YOU",
		"score": _safe_int(state.get("player_weekly_score", 0), 0),
		"rating": _safe_int(state.get("player_rating", BATTLE_MODE_DEFAULT_BASE_RATING), BATTLE_MODE_DEFAULT_BASE_RATING),
		"is_player": true,
	})
	var rivals: Array = state.get("rivals", []) if state.get("rivals", []) is Array else []
	for rival_variant: Variant in rivals:
		var rival := _as_dictionary(rival_variant)
		rows.append({
			"rival_id": str(rival.get("id", "")),
			"rank": "#-",
			"name": str(rival.get("name", "RIVAL")).to_upper(),
			"title": str(rival.get("title", "RIVAL")),
			"score": _safe_int(rival.get("weekly_score", 0), 0),
			"rating": _safe_int(rival.get("rating", BATTLE_MODE_DEFAULT_BASE_RATING), BATTLE_MODE_DEFAULT_BASE_RATING),
			"is_player": false,
			"nemesis_level": _safe_int(rival.get("nemesis_level", 0), 0),
		})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var score_a := _safe_int(a.get("score", 0), 0)
		var score_b := _safe_int(b.get("score", 0), 0)
		if score_a == score_b:
			return _safe_int(a.get("rating", 0), 0) > _safe_int(b.get("rating", 0), 0)
		return score_a > score_b
	)
	var player_row: Dictionary = {}
	for index in range(rows.size()):
		var row := _as_dictionary(rows[index]).duplicate(true)
		row["rank"] = "#%d" % (index + 1)
		rows[index] = row
		if _safe_bool(row.get("is_player", false)):
			player_row = row
	var visible := rows.slice(0, mini(maxi(limit, 0), rows.size()))
	if not player_row.is_empty() and limit > 0:
		var player_visible := false
		for row_variant: Variant in visible:
			if _safe_bool(_as_dictionary(row_variant).get("is_player", false)):
				player_visible = true
				break
		if not player_visible:
			if visible.size() >= limit:
				visible[visible.size() - 1] = player_row
			else:
				visible.append(player_row)
	return visible


func _battle_mode_player_rank_label(state: Dictionary) -> String:
	for row_variant: Variant in _battle_mode_ranking_rows(state, BATTLE_MODE_DEFAULT_RIVAL_COUNT + 1):
		var row := _as_dictionary(row_variant)
		if _safe_bool(row.get("is_player", false)):
			return str(row.get("rank", "#-"))
	return "#-"


func _battle_weekly_rank_score() -> int:
	_ensure_battle_mode_state_ready(false)
	var state := _sanitize_battle_mode_state(player_profile.get("battle_mode_state", {}))
	return maxi(_safe_int(state.get("player_weekly_score", 0), 0), 0)


func _battle_mode_player_rating_delta(player_rating: int, rival_rating: int, victory: bool) -> int:
	if victory:
		return clampi(22 + int(float(rival_rating - player_rating) / 58.0), 10, 44)
	return -clampi(14 + int(float(player_rating - rival_rating) / 76.0), 6, 34)


func _battle_mode_rival_rating_delta(player_rating: int, rival_rating: int, player_victory: bool) -> int:
	if player_victory:
		return -clampi(14 + int(float(player_rating - rival_rating) / 96.0), 6, 30)
	return clampi(16 + int(float(player_rating - rival_rating) / 92.0), 8, 38)


func _battle_mode_match_coin_reward(rival: Dictionary, player_rating: int) -> int:
	var base_amount := _battle_mode_setting("match_coin_reward", BATTLE_MODE_DEFAULT_MATCH_COIN_REWARD)
	var rival_rating := _safe_int(rival.get("rating", BATTLE_MODE_DEFAULT_BASE_RATING), BATTLE_MODE_DEFAULT_BASE_RATING)
	var rating_bonus := clampi(int(float(rival_rating - player_rating) / 90.0), -8, 18)
	var skill_bonus := maxi(_safe_int(rival.get("skill", 5), 5) - 5, 0) * 2
	var nemesis_bonus := _safe_int(rival.get("nemesis_level", 0), 0) * 3
	return clampi(base_amount + rating_bonus + skill_bonus + nemesis_bonus, 30, 86)


func _battle_mode_pending_match_age_seconds(pending: Dictionary) -> int:
	var started := _safe_int(pending.get("started_unix", 0), 0)
	if started <= 0:
		return 0
	return maxi(int(Time.get_unix_time_from_system()) - started, 0)


func _battle_mode_pending_match_is_stale(pending: Dictionary) -> bool:
	if pending.is_empty():
		return false
	var started := _safe_int(pending.get("started_unix", 0), 0)
	return started > 0 and _battle_mode_pending_match_age_seconds(pending) >= _battle_mode_pending_forfeit_seconds()


func _battle_mode_selected_match_preview(state: Dictionary, selected_rival: Dictionary) -> Dictionary:
	if selected_rival.is_empty():
		return {}
	var player_rating := _safe_int(state.get("player_rating", BATTLE_MODE_DEFAULT_BASE_RATING), BATTLE_MODE_DEFAULT_BASE_RATING)
	var rival_rating := _safe_int(selected_rival.get("rating", BATTLE_MODE_DEFAULT_BASE_RATING), BATTLE_MODE_DEFAULT_BASE_RATING)
	var win_score := _battle_mode_setting("win_score", BATTLE_MODE_DEFAULT_WIN_SCORE)
	var loss_score := _battle_mode_setting("loss_score", BATTLE_MODE_DEFAULT_LOSS_SCORE)
	var nemesis_bonus := _battle_mode_setting("nemesis_bonus", BATTLE_MODE_DEFAULT_NEMESIS_BONUS) if _safe_int(selected_rival.get("nemesis_level", 0), 0) > 0 else 0
	return {
		"wine_cost": _battle_mode_wine_cost(),
		"win_score": win_score + nemesis_bonus,
		"loss_score": loss_score,
		"win_rating_delta": _battle_mode_player_rating_delta(player_rating, rival_rating, true),
		"loss_rating_delta": _battle_mode_player_rating_delta(player_rating, rival_rating, false),
		"win_coin_reward": _battle_mode_match_coin_reward(selected_rival, player_rating),
		"rival_win_rating_delta": _battle_mode_rival_rating_delta(player_rating, rival_rating, false),
	}


func get_battle_mode_snapshot() -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	var changed := _ensure_battle_mode_state_ready(true)
	if changed:
		save_game()
	var state := _sanitize_battle_mode_state(player_profile.get("battle_mode_state", {}))
	var reward_snapshot := get_battle_reward_snapshot()
	var selected_rival := _battle_mode_selected_rival(state)
	var suggested := _battle_mode_suggested_rivals(state, 4)
	var ranking_rows := _battle_mode_ranking_rows(state, 8)
	var party_payload := get_battle_party_battle_payload()
	var total_attack := _battle_party_attack_total(party_payload)
	var profile_level := get_player_level()
	var pending_match := _sanitize_battle_mode_pending_match(state.get("pending_match", {}))
	var stamina_snapshot := get_stamina_snapshot()
	var battle_gauge := _as_dictionary(stamina_snapshot.get("battle", {}))
	var battle_gauge_current := maxi(_safe_int(battle_gauge.get("current", 0), 0), 0)
	var battle_gauge_max := maxi(_safe_int(battle_gauge.get("max", 1), 1), 1)
	var can_attack := profile_level >= 10 and battle_gauge_current >= _battle_mode_wine_cost() and total_attack > 0 and not selected_rival.is_empty() and pending_match.is_empty()
	var lock_reason := ""
	if not pending_match.is_empty():
		lock_reason = "A Battle Mode duel is already in progress."
	elif profile_level < 10:
		lock_reason = "Reach level 10 to enter Battle Mode."
	elif battle_gauge_current < _battle_mode_wine_cost():
		lock_reason = "Not enough Battle Gauge."
	elif total_attack <= 0:
		lock_reason = "Set a Battle Party before entering."
	elif selected_rival.is_empty():
		lock_reason = "No rival selected."
	return {
		"title": "RIVAL WAR ROOM",
		"season_id": str(state.get("season_id", "")),
		"player_rating": _safe_int(state.get("player_rating", BATTLE_MODE_DEFAULT_BASE_RATING), BATTLE_MODE_DEFAULT_BASE_RATING),
		"player_weekly_score": _safe_int(state.get("player_weekly_score", 0), 0),
		"player_streak": _safe_int(state.get("player_streak", 0), 0),
		"player_rank_label": _battle_mode_player_rank_label(state),
		"battle_wine": int(player_profile.get("battle_wine", 0)),
		"battle_coin": int(player_profile.get("battle_coin", 0)),
		"record_text": "%dW / %dL" % [int(player_profile.get("battle_wins", 0)), int(player_profile.get("battle_losses", 0))],
		"battle_gauge": battle_gauge_current,
		"battle_gauge_max": battle_gauge_max,
		"stamina_snapshot": stamina_snapshot,
		"pending_match": pending_match,
		"pending_match_age_seconds": _battle_mode_pending_match_age_seconds(pending_match),
		"pending_match_forfeit_seconds": _battle_mode_pending_forfeit_seconds(),
		"match_preview": _battle_mode_selected_match_preview(state, selected_rival),
		"party_payload": party_payload,
		"party_power": _party_power_from_battle_payload(party_payload),
		"battle_party_cards": get_battle_party_cards(),
		"selected_rival": selected_rival,
		"suggested_rivals": suggested,
		"ranking_rows": ranking_rows,
		"recent_logs": _sanitize_battle_mode_logs(state.get("recent_logs", []), _battle_mode_setting("recent_log_limit", BATTLE_MODE_DEFAULT_RECENT_LOG_LIMIT)),
		"last_match_result": _as_dictionary(state.get("last_match_result", {})).duplicate(true),
		"reward_snapshot": reward_snapshot,
		"shop_offers": get_battle_mode_shop_offers(),
		"can_attack": can_attack,
		"lock_reason": lock_reason,
		"seconds_until_daily_reset": get_seconds_until_next_local_reset(_daily_profile_reset_hour()),
		"seconds_until_weekly_reset": get_seconds_until_next_local_weekly_reset(_weekly_profile_reset_iso_weekday(), _weekly_profile_reset_hour()),
	}


func _battle_party_attack_total(payload: Dictionary) -> int:
	var attacks := _as_dictionary(payload.get("attacks", {}))
	var total := 0
	for value in attacks.values():
		total += _safe_int(value, 0)
	return total


func select_battle_mode_rival(rival_id: String) -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	_ensure_battle_mode_state_ready(false)
	var state := _sanitize_battle_mode_state(player_profile.get("battle_mode_state", {}))
	var target_id := rival_id.strip_edges()
	if _battle_mode_find_rival_index(state, target_id) < 0:
		return {}
	state["selected_rival_id"] = target_id
	player_profile["battle_mode_state"] = state
	save_game()
	return get_battle_mode_snapshot()


func start_battle_mode_match(rival_id: String = "") -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	var changed := _ensure_battle_mode_state_ready(true)
	var state := _sanitize_battle_mode_state(player_profile.get("battle_mode_state", {}))
	var pending := _sanitize_battle_mode_pending_match(state.get("pending_match", {}))
	if not pending.is_empty():
		if _battle_mode_pending_match_is_stale(pending):
			changed = _complete_battle_mode_match_internal(str(pending.get("match_id", "")), false, "stale") or changed
			state = _sanitize_battle_mode_state(player_profile.get("battle_mode_state", {}))
		else:
			return {"error": "pending", "title": "BATTLE", "body": "Finish the current duel before starting another one."}
	var target_id := rival_id.strip_edges()
	if target_id == "":
		target_id = str(state.get("selected_rival_id", "")).strip_edges()
	var rival_index := _battle_mode_find_rival_index(state, target_id)
	if get_player_level() < 10:
		return {"error": "level", "title": "BATTLE", "body": "Reach level 10 to enter Battle Mode."}
	var wine_cost := _battle_mode_wine_cost()
	var stamina_check := can_spend_stamina("battle", wine_cost)
	if not _safe_bool(stamina_check.get("ok", false)):
		return {"error": "battle_gauge", "title": "BATTLE", "body": "Not enough Battle Gauge."}
	var payload := get_battle_party_battle_payload()
	if _battle_party_attack_total(payload) <= 0:
		return {"error": "party", "title": "BATTLE", "body": "Set a Battle Party before entering."}
	if rival_index < 0:
		return {"error": "rival", "title": "BATTLE", "body": "Choose a rival first."}
	var spend_result := spend_stamina("battle", wine_cost, {"mode": "battle_mode", "rival_id": target_id})
	if not _safe_bool(spend_result.get("ok", false)):
		return {"error": "battle_gauge", "title": "BATTLE", "body": str(spend_result.get("body", "Not enough Battle Gauge."))}
	var rivals: Array = state.get("rivals", []) if state.get("rivals", []) is Array else []
	var rival := _as_dictionary(rivals[rival_index]).duplicate(true)
	var now_unix := int(Time.get_unix_time_from_system())
	var match_id := "battle_%s_%d" % [str(rival.get("id", "rival")), now_unix]
	state["selected_rival_id"] = target_id
	state["pending_match"] = {
		"match_id": match_id,
		"rival_id": target_id,
		"started_unix": now_unix,
		"player_rating_before": _safe_int(state.get("player_rating", BATTLE_MODE_DEFAULT_BASE_RATING), BATTLE_MODE_DEFAULT_BASE_RATING),
		"rival_rating_before": _safe_int(rival.get("rating", BATTLE_MODE_DEFAULT_BASE_RATING), BATTLE_MODE_DEFAULT_BASE_RATING),
		"gauge_cost": wine_cost,
		"entry_cost": {
			"resource_id": "battle",
			"amount": wine_cost,
			"label": "Battle Gauge %d" % wine_cost,
		},
	}
	state["recent_logs"] = _battle_mode_append_log(state.get("recent_logs", []), target_id, "You challenged %s." % str(rival.get("name", "a rival")), "match")
	player_profile["battle_mode_state"] = state
	var config := _build_battle_mode_battle_config(rival, match_id, payload)
	config["entry_cost_spent"] = true
	config["entry_cost_result"] = spend_result.duplicate(true)
	save_game()
	player_profile_changed.emit()
	if changed:
		social_state_changed.emit()
	return config


func _build_battle_mode_battle_config(rival: Dictionary, match_id: String, payload: Dictionary) -> Dictionary:
	var rival_name := str(rival.get("name", "Rival"))
	var rival_party_payload := _battle_mode_rival_party_payload(rival)
	var rival_slot_healths := _battle_mode_slot_mirror_healths(payload)
	var rival_team_hp := 0
	for slot_hp in rival_slot_healths:
		rival_team_hp += maxi(_safe_int(slot_hp, 1), 1)
	var stages := _battle_mode_stages_for_rival(rival, payload, rival_party_payload, rival_slot_healths)
	var ai_policy := _battle_mode_ai_policy(rival, rival_party_payload)
	var player_rating := BATTLE_MODE_DEFAULT_BASE_RATING
	var state := _sanitize_battle_mode_state(player_profile.get("battle_mode_state", {}))
	player_rating = _safe_int(state.get("player_rating", BATTLE_MODE_DEFAULT_BASE_RATING), BATTLE_MODE_DEFAULT_BASE_RATING)
	var coin_reward := _battle_mode_match_coin_reward(rival, player_rating)
	return {
		"background_path": "res://ref/sprites/puzzle_bg_1.png",
		"return_scene_path": "res://scenes/MainMenuIDAReconstruction.tscn",
		"return_context": {"screen": "battlemode"},
		"mode_tag": "battle",
		"match_id": match_id,
		"rival_id": str(rival.get("id", "")),
		"battle_mode": {
			"combat_model": "pvp_duel",
			"match_id": match_id,
			"rival_id": str(rival.get("id", "")),
			"rival_name": rival_name,
			"rival_title": str(rival.get("title", "Arena Rival")),
			"rival_rating": _safe_int(rival.get("rating", BATTLE_MODE_DEFAULT_BASE_RATING), BATTLE_MODE_DEFAULT_BASE_RATING),
			"rival_archetype": str(rival.get("archetype", "balanced")),
			"player_party_payload": payload.duplicate(true),
			"rival_party_payload": rival_party_payload.duplicate(true),
			"hp_model": "slot_mirror",
			"rival_team_hp": rival_team_hp,
			"rival_slot_healths": rival_slot_healths.duplicate(),
			"ai_policy": ai_policy.duplicate(true),
			"match_preview": _battle_mode_selected_match_preview(state, rival),
		},
		"use_legacy_random_chests": false,
		"party_payload": payload,
		"rival_party_payload": rival_party_payload,
		"ai_policy": ai_policy,
		"rewards": {
			"exp": 140,
			"gold": 1800,
			"repeatable_rows": [
				{"grant_kind": "profile_counter", "profile_key": "battle_coin", "amount": coin_reward, "label": "Battle Coin", "source": "battle_mode_match"}
			],
		},
		"boss_stage_index": maxi(stages.size() - 1, 0),
		"stages": stages,
	}


func _battle_mode_slot_mirror_healths(player_payload: Dictionary) -> Array:
	var cards: Array = player_payload.get("cards", []) if player_payload.get("cards", []) is Array else []
	var target_total := maxi(_safe_int(player_payload.get("max_health", 0), 0), 1)
	var raw_healths: Array = []
	var raw_total := 0
	for slot_index in range(BATTLE_MODE_PARTY_SLOT_COUNT):
		var slot_hp := 0
		var card_variant: Variant = cards[slot_index] if slot_index < cards.size() else null
		if card_variant is Dictionary:
			var card := card_variant as Dictionary
			slot_hp = maxi(_safe_int(card.get("battle_health", card.get("hp", 0)), 0), 0)
		raw_healths.append(slot_hp)
		raw_total += slot_hp
	var result: Array = []
	if raw_total <= 0:
		var remaining := target_total
		for slot_index in range(BATTLE_MODE_PARTY_SLOT_COUNT):
			var slots_left := BATTLE_MODE_PARTY_SLOT_COUNT - slot_index
			var hp := maxi(int(floor(float(remaining) / float(maxi(slots_left, 1)))), 1)
			if slot_index == BATTLE_MODE_PARTY_SLOT_COUNT - 1:
				hp = maxi(remaining, 1)
			result.append(hp)
			remaining -= hp
		return result
	var assigned := 0
	for slot_index in range(BATTLE_MODE_PARTY_SLOT_COUNT):
		var raw_hp := maxi(_safe_int(raw_healths[slot_index], 0), 0)
		var mirrored_hp := maxi(int(round(float(raw_hp) / float(raw_total) * float(target_total))), 1)
		result.append(mirrored_hp)
		assigned += mirrored_hp
	var diff := target_total - assigned
	var guard := 0
	while diff != 0 and guard < 256:
		var slot_index := guard % BATTLE_MODE_PARTY_SLOT_COUNT
		var current_hp := maxi(_safe_int(result[slot_index], 1), 1)
		if diff > 0:
			result[slot_index] = current_hp + 1
			diff -= 1
		elif current_hp > 1:
			result[slot_index] = current_hp - 1
			diff += 1
		guard += 1
	return result


func _battle_mode_stages_for_rival(rival: Dictionary, _player_payload: Dictionary, rival_party_payload: Dictionary, mirrored_slot_healths: Array) -> Array:
	var rival_cards: Array = rival_party_payload.get("cards", []) if rival_party_payload.get("cards", []) is Array else []
	var rival_name := str(rival.get("name", "Rival"))
	var stage: Array = []
	for slot_index in range(BATTLE_MODE_PARTY_SLOT_COUNT):
		var card: Dictionary = {}
		var card_variant: Variant = rival_cards[slot_index] if slot_index < rival_cards.size() else null
		if card_variant is Dictionary:
			card = (card_variant as Dictionary).duplicate(true)
		var slot_health := maxi(_safe_int(mirrored_slot_healths[slot_index] if slot_index < mirrored_slot_healths.size() else 1, 1), 1)
		stage.append(_battle_mode_rival_stage_entry_from_card(card, rival, rival_name, slot_index, slot_health))
	return [stage]


func _battle_mode_rival_stage_entry_from_card(card: Dictionary, rival: Dictionary, rival_name: String, slot_index: int, slot_health: int) -> Dictionary:
	var battle_card := _battle_slot_payload_from_card(card) if not card.is_empty() else {}
	var colors := _card_type_colors(battle_card if not battle_card.is_empty() else card)
	var color := colors[0] if not colors.is_empty() else str(battle_card.get("color", card.get("color", PARTY_ORDER[slot_index % PARTY_ORDER.size()]))).strip_edges().to_lower()
	if not PARTY_ORDER.has(color):
		color = PARTY_ORDER[slot_index % PARTY_ORDER.size()]
	var texture_path := "res://ref/sprites/unit_028.png"
	if not card.is_empty():
		texture_path = card_catalog.get_best_unit_sprite_path(card)
		if texture_path == "":
			texture_path = "res://ref/sprites/unit_028.png"
	var battle_attack := maxi(_safe_int(battle_card.get("battle_attack", battle_card.get("atk", card.get("atk", DEFAULT_BATTLE_ATTACKS.get(color, 12)))), 12), 1)
	return {
		"name": str(battle_card.get("name", card.get("name", "%s Slot %d" % [rival_name, slot_index + 1]))),
		"max_health": slot_health,
		"raw_health": slot_health,
		"health": slot_health,
		"damage": battle_attack,
		"raw_damage": battle_attack,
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
		"mirrored_player_slot_health": slot_health,
		"level": maxi(_safe_int(battle_card.get("level", card.get("level", _battle_mode_average_roster_level(rival))), 1), 1),
		"category": str(rival.get("archetype", "pvp_duel")),
		"attack_animation_id": _safe_int(battle_card.get("attack_animation_id", 1), 1),
		"intro_quote": "%s sends %s into the duel." % [rival_name, str(battle_card.get("name", card.get("name", "a rival card")))],
	}


func _battle_mode_rival_party_payload(rival: Dictionary) -> Dictionary:
	var cards: Array = []
	var roster_ids: Array = rival.get("roster_catalog_ids", []) if rival.get("roster_catalog_ids", []) is Array else []
	var roster_levels: Array = rival.get("roster_levels", []) if rival.get("roster_levels", []) is Array else []
	for slot_index in range(BATTLE_MODE_PARTY_SLOT_COUNT):
		var catalog_id := _safe_int(roster_ids[slot_index] if slot_index < roster_ids.size() else 0, 0)
		var level := _safe_int(roster_levels[slot_index] if slot_index < roster_levels.size() else 1, 1)
		var catalog_card := card_catalog.find_card_by_id(catalog_id)
		if catalog_card.is_empty():
			cards.append(null)
			continue
		var card := catalog_card.duplicate(true)
		card["catalog_id"] = _safe_int(card.get("catalog_id", card.get("id", catalog_id)), catalog_id)
		card["level"] = clampi(level, 1, _catalog_max_level_for_entry(card))
		cards.append(card)
	return build_party_payload_from_cards(cards)


func _battle_mode_ai_policy(rival: Dictionary, rival_party_payload: Dictionary) -> Dictionary:
	var rating := maxi(_safe_int(rival.get("rating", BATTLE_MODE_DEFAULT_BASE_RATING), BATTLE_MODE_DEFAULT_BASE_RATING), 1)
	var skill := clampi(_safe_int(rival.get("skill", 5), 5), 1, 10)
	var archetype := str(rival.get("archetype", "balanced")).strip_edges().to_lower()
	var attacks := _as_dictionary(rival_party_payload.get("attacks", {})).duplicate(true)
	var pressure := clampf(0.68 + float(skill - 5) * 0.055 + float(rating - BATTLE_MODE_DEFAULT_BASE_RATING) / 1900.0, 0.52, 1.28)
	var preferred_color := _battle_mode_preferred_attack_color(attacks)
	var search_depth := 1
	if skill >= 7 or rating >= BATTLE_MODE_DEFAULT_BASE_RATING + 260:
		search_depth = 2
	if skill >= 9 or rating >= BATTLE_MODE_DEFAULT_BASE_RATING + 620:
		search_depth = 3
	var candidate_cap := clampi(10 + skill * 2 + int(floor(float(maxi(rating - BATTLE_MODE_DEFAULT_BASE_RATING, 0)) / 180.0)), 12, 34)
	return {
		"policy_id": "rival_war_room_board_duel",
		"rating": rating,
		"archetype": archetype,
		"skill": skill,
		"attacks": attacks,
		"preferred_color": preferred_color,
		"pressure": pressure,
		"combo_bias": clampf(0.28 + float(skill) * 0.045, 0.3, 0.82),
		"risk_bias": _battle_mode_risk_bias_for_archetype(archetype, rating, skill),
		"targeting_bias": "lowest_health" if archetype == "burst" else "balanced",
		"candidate_cap": candidate_cap,
		"search_depth": search_depth,
		"minimax_enabled": skill >= 6,
	}


func _battle_mode_preferred_attack_color(attacks: Dictionary) -> String:
	var best_color := PARTY_ORDER[0]
	var best_attack := -1
	for color in PARTY_ORDER:
		var attack := _safe_int(attacks.get(color, 0), 0)
		if attack > best_attack:
			best_attack = attack
			best_color = color
	return best_color


func _battle_mode_risk_bias_for_archetype(archetype: String, rating: int, skill: int) -> float:
	var base := 0.42 + float(skill) * 0.035 + clampf(float(rating - BATTLE_MODE_DEFAULT_BASE_RATING) / 1600.0, -0.16, 0.22)
	match archetype:
		"burst":
			base += 0.18
		"wall":
			base -= 0.16
		"tempo":
			base += 0.06
	return clampf(base, 0.18, 0.92)


func _battle_mode_average_roster_level(rival: Dictionary) -> int:
	var roster_levels: Array = rival.get("roster_levels", []) if rival.get("roster_levels", []) is Array else []
	if roster_levels.is_empty():
		return 1
	var total := 0
	var count := 0
	for level_variant: Variant in roster_levels:
		total += maxi(_safe_int(level_variant, 1), 1)
		count += 1
	return maxi(int(round(float(total) / float(maxi(count, 1)))), 1)


func _battle_mode_primary_attack_animation_id(party_payload: Dictionary) -> int:
	var cards: Array = party_payload.get("cards", []) if party_payload.get("cards", []) is Array else []
	for card_variant: Variant in cards:
		if card_variant is Dictionary:
			return _safe_int((card_variant as Dictionary).get("attack_animation_id", 1), 1)
	return 1


func _battle_mode_enemy_from_catalog(catalog_id: int, level: int, rival: Dictionary, slot_index: int) -> Dictionary:
	var catalog_card := card_catalog.find_card_by_id(catalog_id)
	if catalog_card.is_empty():
		return {"name": "Arena Echo", "max_health": 120 + slot_index * 40, "damage": 16 + slot_index * 3, "timer": 2, "texture_path": "res://ref/sprites/unit_028.png"}
	var card := catalog_card.duplicate(true)
	card["catalog_id"] = _safe_int(card.get("catalog_id", card.get("id", catalog_id)), catalog_id)
	card["level"] = clampi(level, 1, _catalog_max_level_for_entry(card))
	var battle_card := _battle_slot_payload_from_card(card)
	var rating_scale := clampf(float(_safe_int(rival.get("rating", BATTLE_MODE_DEFAULT_BASE_RATING), BATTLE_MODE_DEFAULT_BASE_RATING)) / 1000.0, 0.72, 1.85)
	var battle_health := maxi(_safe_int(battle_card.get("battle_health", card.get("hp", 0)), 0), 1)
	var battle_attack := maxi(_safe_int(battle_card.get("battle_attack", card.get("atk", 0)), 0), 1)
	var health := maxi(int(round(sqrt(float(battle_health)) * 24.0 * rating_scale)) + slot_index * 28, 90)
	var damage := maxi(int(round(sqrt(float(battle_attack)) * 2.3 * rating_scale)) + slot_index * 3, 10)
	var texture_path := card_catalog.get_best_unit_sprite_path(card)
	if texture_path == "":
		texture_path = "res://ref/sprites/unit_028.png"
	return {
		"name": str(card.get("name", "Arena Card")),
		"max_health": health,
		"raw_health": health,
		"damage": damage,
		"raw_damage": damage,
		"timer": 2 + (slot_index % 2),
		"texture_path": texture_path,
		"visual_scale": 1.02 + float(slot_index) * 0.04,
		"level": card["level"],
		"category": str(card.get("class", card.get("type", ""))),
		"attack_animation_id": _safe_int(battle_card.get("attack_animation_id", 1), 1),
		"intro_quote": "%s steps in for %s." % [str(card.get("name", "Rival card")), str(rival.get("name", "the rival"))],
	}


func complete_battle_mode_match(match_id: String, victory: bool) -> bool:
	refresh_time_gated_profile_state(false, false)
	var target_match_id := match_id.strip_edges()
	var state := _sanitize_battle_mode_state(player_profile.get("battle_mode_state", {}))
	var pending := _sanitize_battle_mode_pending_match(state.get("pending_match", {}))
	if target_match_id == "" or str(pending.get("match_id", "")).strip_edges() != target_match_id:
		return false
	var changed := _record_battle_mode_clear_progress_internal(1, {"victory": victory, "match_id": match_id}, true)
	if changed:
		save_game()
		player_profile_changed.emit()
		social_state_changed.emit()
	return changed


func abandon_battle_mode_match(match_id: String = "", reason: String = "abandon") -> bool:
	refresh_time_gated_profile_state(false, false)
	var state := _sanitize_battle_mode_state(player_profile.get("battle_mode_state", {}))
	var pending := _sanitize_battle_mode_pending_match(state.get("pending_match", {}))
	if pending.is_empty():
		return false
	var target_match_id := match_id.strip_edges()
	if target_match_id != "" and str(pending.get("match_id", "")).strip_edges() != target_match_id:
		return false
	var changed := _complete_battle_mode_match_internal(str(pending.get("match_id", "")), false, reason)
	if changed:
		save_game()
		player_profile_changed.emit()
		social_state_changed.emit()
	return changed


func _complete_battle_mode_match_internal(match_id: String, victory: bool, finish_reason: String = "result") -> bool:
	var target_match_id := match_id.strip_edges()
	if target_match_id == "":
		return false
	var state := _sanitize_battle_mode_state(player_profile.get("battle_mode_state", {}))
	var pending := _sanitize_battle_mode_pending_match(state.get("pending_match", {}))
	if str(pending.get("match_id", "")).strip_edges() != target_match_id:
		return false
	var rival_id := str(pending.get("rival_id", "")).strip_edges()
	var rival_index := _battle_mode_find_rival_index(state, rival_id)
	if rival_index < 0:
		state["pending_match"] = {}
		player_profile["battle_mode_state"] = state
		return true
	var rivals: Array = state.get("rivals", []) if state.get("rivals", []) is Array else []
	var rival := _as_dictionary(rivals[rival_index]).duplicate(true)
	var win_score := _battle_mode_setting("win_score", BATTLE_MODE_DEFAULT_WIN_SCORE)
	var loss_score := _battle_mode_setting("loss_score", BATTLE_MODE_DEFAULT_LOSS_SCORE)
	var nemesis_bonus := _battle_mode_setting("nemesis_bonus", BATTLE_MODE_DEFAULT_NEMESIS_BONUS) if _safe_int(rival.get("nemesis_level", 0), 0) > 0 else 0
	var player_rating := _safe_int(state.get("player_rating", BATTLE_MODE_DEFAULT_BASE_RATING), BATTLE_MODE_DEFAULT_BASE_RATING)
	var rival_rating := _safe_int(rival.get("rating", BATTLE_MODE_DEFAULT_BASE_RATING), BATTLE_MODE_DEFAULT_BASE_RATING)
	var player_rating_delta := _battle_mode_player_rating_delta(player_rating, rival_rating, victory)
	var rival_rating_delta := _battle_mode_rival_rating_delta(player_rating, rival_rating, victory)
	var reason_key := finish_reason.strip_edges().to_lower()
	rival["times_fought"] = maxi(_safe_int(rival.get("times_fought", 0), 0), 0) + 1
	rival["last_seen_unix"] = int(Time.get_unix_time_from_system())
	if victory:
		state["player_weekly_score"] = maxi(_safe_int(state.get("player_weekly_score", 0), 0), 0) + win_score + nemesis_bonus
		state["player_rating"] = maxi(player_rating + player_rating_delta, 1)
		state["player_streak"] = maxi(_safe_int(state.get("player_streak", 0), 0), 0) + 1
		rival["rating"] = maxi(rival_rating + rival_rating_delta, 500)
		rival["streak"] = mini(_safe_int(rival.get("streak", 0), 0), 0) - 1
		rival["times_lost_to_player"] = maxi(_safe_int(rival.get("times_lost_to_player", 0), 0), 0) + 1
		rival["last_result"] = "lost_to_player"
		if _safe_int(rival.get("nemesis_level", 0), 0) > 0:
			rival["nemesis_level"] = maxi(_safe_int(rival.get("nemesis_level", 0), 0) - 1, 0)
		player_profile["battle_wins"] = maxi(int(player_profile.get("battle_wins", 0)), 0) + 1
		state["recent_logs"] = _battle_mode_append_log(state.get("recent_logs", []), rival_id, "You beat %s. +%d rating / +%d score." % [str(rival.get("name", "the rival")), player_rating_delta, win_score + nemesis_bonus], "victory")
	else:
		state["player_weekly_score"] = maxi(_safe_int(state.get("player_weekly_score", 0), 0), 0) + loss_score
		state["player_rating"] = maxi(player_rating + player_rating_delta, 1)
		state["player_streak"] = mini(_safe_int(state.get("player_streak", 0), 0), 0) - 1
		rival["weekly_score"] = maxi(_safe_int(rival.get("weekly_score", 0), 0), 0) + win_score + nemesis_bonus
		rival["rating"] = maxi(rival_rating + rival_rating_delta, 500)
		rival["streak"] = maxi(_safe_int(rival.get("streak", 0), 0), 0) + 1
		rival["times_beaten_player"] = maxi(_safe_int(rival.get("times_beaten_player", 0), 0), 0) + 1
		rival["nemesis_level"] = clampi(_safe_int(rival.get("nemesis_level", 0), 0) + 1, 0, 9)
		rival["last_result"] = "beat_player"
		player_profile["battle_losses"] = maxi(int(player_profile.get("battle_losses", 0)), 0) + 1
		var defeat_message := "%s held the line. %d rating / +%d score." % [str(rival.get("name", "The rival")), player_rating_delta, loss_score]
		var defeat_kind := "defeat"
		if reason_key == "abandon" or reason_key == "battle_scene_exit" or reason_key == "menu_recover":
			defeat_message = "Duel abandoned against %s. %d rating." % [str(rival.get("name", "the rival")), player_rating_delta]
			defeat_kind = "abandon"
		elif reason_key == "stale":
			defeat_message = "Stale duel forfeited against %s. %d rating." % [str(rival.get("name", "the rival")), player_rating_delta]
			defeat_kind = "forfeit"
		state["recent_logs"] = _battle_mode_append_log(state.get("recent_logs", []), rival_id, defeat_message, defeat_kind)
	state["last_match_result"] = {
		"match_id": target_match_id,
		"rival_id": rival_id,
		"victory": victory,
		"finish_reason": reason_key,
		"player_rating_before": player_rating,
		"player_rating_after": _safe_int(state.get("player_rating", player_rating), player_rating),
		"player_rating_delta": player_rating_delta,
		"rival_rating_before": rival_rating,
		"rival_rating_after": _safe_int(rival.get("rating", rival_rating), rival_rating),
		"rival_rating_delta": rival_rating_delta,
	}
	rivals[rival_index] = rival
	state["rivals"] = rivals
	state["pending_match"] = {}
	state["selected_rival_id"] = rival_id
	player_profile["battle_mode_state"] = state
	return true


func get_battle_mode_shop_offers() -> Array:
	var state := _sanitize_battle_mode_state(player_profile.get("battle_mode_state", {}))
	var purchases := _as_dictionary(state.get("shop_purchases", {}))
	var offers_variant: Variant = _battle_mode_config().get("shop_offers", [])
	var offers: Array = []
	if offers_variant is Array:
		for offer_variant: Variant in offers_variant:
			if offer_variant is not Dictionary:
				continue
			var offer := (offer_variant as Dictionary).duplicate(true)
			var offer_id := str(offer.get("id", "")).strip_edges()
			if offer_id == "":
				continue
			var cost := maxi(_safe_int(offer.get("cost", 0), 0), 0)
			var purchased := maxi(_safe_int(purchases.get(offer_id, 0), 0), 0)
			offer["purchased"] = purchased
			offer["sold_out"] = purchased > 0
			offer["enabled"] = int(player_profile.get("battle_coin", 0)) >= cost and purchased <= 0
			offer["reward_text"] = _reward_grant_summary(offer.get("reward_rows", []))
			offers.append(offer)
	return offers


func buy_battle_mode_shop_offer(offer_id: String) -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	_ensure_battle_mode_state_ready(false)
	var target_id := offer_id.strip_edges()
	if target_id == "":
		return {}
	var selected_offer: Dictionary = {}
	for offer_variant: Variant in get_battle_mode_shop_offers():
		var offer := _as_dictionary(offer_variant)
		if str(offer.get("id", "")).strip_edges() == target_id:
			selected_offer = offer.duplicate(true)
			break
	if selected_offer.is_empty() or _safe_bool(selected_offer.get("sold_out", false)):
		return {}
	var cost := maxi(_safe_int(selected_offer.get("cost", 0), 0), 0)
	if int(player_profile.get("battle_coin", 0)) < cost:
		return {}
	var granted_rewards := _apply_reward_rows(selected_offer.get("reward_rows", []))
	if granted_rewards.is_empty():
		return {}
	player_profile["battle_coin"] = maxi(int(player_profile.get("battle_coin", 0)) - cost, 0)
	var state := _sanitize_battle_mode_state(player_profile.get("battle_mode_state", {}))
	var purchases := _as_dictionary(state.get("shop_purchases", {}))
	purchases[target_id] = maxi(_safe_int(purchases.get(target_id, 0), 0), 0) + 1
	state["shop_purchases"] = purchases
	state["recent_logs"] = _battle_mode_append_log(state.get("recent_logs", []), "", "Claimed %s from the Battle Coin shop." % str(selected_offer.get("title", "an offer")), "shop")
	player_profile["battle_mode_state"] = state
	save_game()
	player_profile_changed.emit()
	_emit_reward_side_effects(granted_rewards)
	return {
		"title": str(selected_offer.get("title", "BATTLE SHOP")),
		"body": _reward_grant_summary(granted_rewards),
		"grants": granted_rewards,
		"offer_id": target_id,
	}


func get_battle_reward_snapshot() -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	_ensure_battle_mode_state_ready(false)
	var config: Dictionary = EconomyBalanceScript.battle_mode_config()
	var state: Dictionary = _sanitize_battle_reward_state(player_profile.get("battle_reward_state", {}))
	var battle_state := _sanitize_battle_mode_state(player_profile.get("battle_mode_state", {}))
	var daily_reward: Dictionary = _as_dictionary(config.get("daily_reward", {}))
	var weekly_reward: Dictionary = _as_dictionary(config.get("weekly_reward", {}))
	var weekly_score: int = _battle_weekly_rank_score()
	var weekly_tier: Dictionary = {}
	var tiers_variant: Variant = weekly_reward.get("tiers", [])
	if tiers_variant is Array:
		for tier_variant in tiers_variant:
			var tier: Dictionary = _as_dictionary(tier_variant)
			if weekly_score >= maxi(_safe_int(tier.get("min_score", 0), 0), 0):
				weekly_tier = tier
	var leaderboard_rows: Array = []
	for row_variant: Variant in _battle_mode_ranking_rows(battle_state, 3):
		var row := _as_dictionary(row_variant)
		leaderboard_rows.append({
			"rank": str(row.get("rank", "#")),
			"name": str(row.get("name", "PLAYER")),
			"score": str(_safe_int(row.get("score", 0), 0)),
			"rating": str(_safe_int(row.get("rating", 0), 0)),
			"is_player": _safe_bool(row.get("is_player", false)),
			"rival_id": str(row.get("rival_id", "")),
		})
	var player_rank_label := _battle_mode_player_rank_label(battle_state) if weekly_score > 0 else "#-"
	return {
		"daily_title": str(daily_reward.get("title", "Daily Ranking Reward")),
		"daily_requirement": str(daily_reward.get("requirement", "")),
		"daily_reward_text": _reward_grant_summary(daily_reward.get("reward_rows", [])),
		"daily_available": _safe_int(state.get("daily_participation_count", 0), 0) > 0 and not _safe_bool(state.get("daily_claimed", false)),
		"daily_claimed": _safe_bool(state.get("daily_claimed", false)),
		"weekly_title": str(weekly_reward.get("title", "Weekly Ranking Reward")),
		"weekly_tier_label": str(weekly_tier.get("label", "PARTICIPANT")),
		"weekly_reward_text": _reward_grant_summary(weekly_tier.get("reward_rows", [])),
		"weekly_available": weekly_score > 0 and not _safe_bool(state.get("weekly_claimed", false)) and not weekly_tier.is_empty(),
		"weekly_claimed": _safe_bool(state.get("weekly_claimed", false)),
		"weekly_score": weekly_score,
		"player_rank_label": player_rank_label,
		"ranking_rows": leaderboard_rows,
		"seconds_until_daily_reset": get_seconds_until_next_local_reset(_daily_profile_reset_hour()),
		"seconds_until_weekly_reset": get_seconds_until_next_local_weekly_reset(_weekly_profile_reset_iso_weekday(), _weekly_profile_reset_hour()),
	}


func claim_battle_ranking_reward(period: String) -> Dictionary:
	var target_period: String = period.strip_edges().to_lower()
	if target_period != "daily" and target_period != "weekly":
		return {"ok": false, "error": "invalid_period", "title": "BATTLE RANKING", "body": "Unknown ranking reward."}
	refresh_time_gated_profile_state(false, false)
	var snapshot: Dictionary = get_battle_reward_snapshot()
	var state: Dictionary = _sanitize_battle_reward_state(player_profile.get("battle_reward_state", {}))
	var title := ""
	if target_period == "daily":
		if not _safe_bool(snapshot.get("daily_available", false)):
			return {"ok": false, "error": "not_available", "title": "BATTLE RANKING", "body": "No daily ranking envelope is ready."}
		title = str(snapshot.get("daily_title", "Daily Ranking Reward"))
		state["daily_claimed"] = true
	else:
		if not _safe_bool(snapshot.get("weekly_available", false)):
			return {"ok": false, "error": "not_available", "title": "BATTLE RANKING", "body": "No weekly ranking envelope is ready."}
		title = str(snapshot.get("weekly_title", "Weekly Ranking Reward"))
		state["weekly_claimed"] = true
	var granted_rewards: Array = _apply_reward_rows([{
		"label": "Ranking Envelope",
		"amount": 1,
		"grant_kind": "profile_counter",
		"profile_key": "ranking_envelope",
		"source": "battle_ranking_%s_claim" % target_period,
	}])
	if granted_rewards.is_empty():
		return {"ok": false, "error": "grant_failed", "title": "BATTLE RANKING", "body": "Could not claim the ranking envelope."}
	player_profile["battle_reward_state"] = state
	save_game()
	player_profile_changed.emit()
	_emit_reward_side_effects(granted_rewards)
	return {
		"ok": true,
		"title": title,
		"body": "Ranking Envelope x1 added to Inventory.",
		"grants": granted_rewards,
		"period": target_period,
	}


func get_hellgate_reward_snapshot() -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	var config: Dictionary = EconomyBalanceScript.hellgate_config()
	var state: Dictionary = _sanitize_hellgate_reward_state(player_profile.get("hellgate_reward_state", {}))
	var daily_reward: Dictionary = _as_dictionary(config.get("daily_reward", {}))
	var claimed_chests := _sanitize_hellgate_weekly_claimed_chests(state.get("weekly_claimed_chests", {}))
	var selected_chest: int = clampi(_safe_int(hellgate_state.get("selected_chest", 0), 0), 0, 3)
	var highest_unlocked: int = 0
	var selected_reward: Dictionary = {}
	var chests: Array = []
	var any_weekly_available := false
	for chest_variant in config.get("weekly_chests", []):
		var chest: Dictionary = _as_dictionary(chest_variant)
		var threshold: int = maxi(_safe_int(chest.get("threshold", 1), 1), 1)
		var chest_index := clampi(_safe_int(chest.get("index", chests.size()), chests.size()), 0, 3)
		var unlocked: bool = _safe_int(state.get("weekly_clears", 0), 0) >= threshold
		var claimed := _safe_bool(claimed_chests.get(str(chest_index), false))
		if unlocked:
			highest_unlocked = maxi(highest_unlocked, chest_index)
		if unlocked and not claimed:
			any_weekly_available = true
		chest["index"] = chest_index
		chest["unlocked"] = unlocked
		chest["claimed"] = claimed
		chest["available"] = unlocked and not claimed
		chests.append(chest)
	selected_chest = mini(selected_chest, highest_unlocked)
	for chest_variant in chests:
		var chest: Dictionary = _as_dictionary(chest_variant)
		if _safe_int(chest.get("index", -1), -1) == selected_chest:
			selected_reward = chest
			break
	if selected_reward.is_empty() and not chests.is_empty():
		selected_reward = _as_dictionary(chests[0])
	var selected_claimed := _safe_bool(selected_reward.get("claimed", false))
	var selected_available := _safe_int(state.get("weekly_clears", 0), 0) >= maxi(_safe_int(selected_reward.get("threshold", 1), 1), 1) and not selected_claimed
	return {
		"daily_title": str(daily_reward.get("title", "Participation Reward")),
		"daily_requirement": str(daily_reward.get("requirement", "")),
		"daily_reward_text": _reward_grant_summary(daily_reward.get("reward_rows", [])),
		"daily_available": _safe_int(state.get("daily_participation_count", 0), 0) > 0 and not _safe_bool(state.get("daily_claimed", false)),
		"daily_claimed": _safe_bool(state.get("daily_claimed", false)),
		"weekly_reward_title": "Hellgate Rewards",
		"weekly_reward_text": _reward_grant_summary(selected_reward.get("reward_rows", [])),
		"weekly_available": selected_available,
		"any_weekly_available": any_weekly_available,
		"weekly_claimed": _hellgate_all_weekly_chests_claimed(claimed_chests),
		"selected_chest_claimed": selected_claimed,
		"weekly_claimed_chests": claimed_chests.duplicate(true),
		"weekly_clears": _safe_int(state.get("weekly_clears", 0), 0),
		"max_gate_index": _safe_int(state.get("max_gate_index", 0), 0),
		"selected_chest": selected_chest,
		"selected_chest_reward": selected_reward,
		"weekly_chests": chests,
		"seconds_until_daily_reset": get_seconds_until_next_local_reset(_daily_profile_reset_hour()),
		"seconds_until_weekly_reset": get_seconds_until_next_local_weekly_reset(_weekly_profile_reset_iso_weekday(), _weekly_profile_reset_hour()),
	}


func get_player_level() -> int:
	return max(int(player_profile.get("level", 1)), 1)


func is_testing_unlock_all_quest_enabled() -> bool:
	return TESTING_UNLOCK_ALL_QUEST or is_debug_tools_enabled()


func is_debug_tools_enabled() -> bool:
	return _safe_bool(player_profile.get("debug_tools_enabled", DEFAULT_PLAYER_PROFILE.get("debug_tools_enabled", false)))


func set_debug_tools_enabled(enabled: bool) -> void:
	player_profile["debug_tools_enabled"] = enabled
	save_game()
	player_profile_changed.emit()
	quest_progress_changed.emit()


func get_debug_tools_snapshot() -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	var counters := {}
	for key_variant: Variant in DEBUG_TOOLS_COUNTER_KEYS:
		var key := str(key_variant)
		counters[key] = maxi(_safe_int(player_profile.get(key, 0), 0), 0)
	counters["daily_key_cap"] = maxi(_safe_int(player_profile.get("daily_key_cap", DEFAULT_DAILY_KEY_CAP), DEFAULT_DAILY_KEY_CAP), 1)
	counters["super_random_keys"] = _sanitize_numeric_array(player_profile.get("super_random_keys", []), 6, 0, 0)
	return {
		"enabled": is_debug_tools_enabled(),
		"counters": counters,
		"profile": get_player_profile_snapshot(),
		"recent_actions": debug_tools_recent_actions.duplicate(),
		"snapshot_path": _resolve_persist_path(DEBUG_TOOLS_SNAPSHOT_PATH),
	}


func debug_compact_and_repair_save() -> Dictionary:
	var guard := _debug_tools_guard()
	if not guard.is_empty():
		return guard
	var result := compact_and_repair_save()
	var ok := _safe_bool(result.get("ok", false))
	if ok:
		_debug_tools_append_action("Save compacted (%d cards)" % _safe_int(result.get("owned_card_count", 0), 0))
	return _debug_tools_result(
		ok,
		"DEBUG SAVE REPAIR",
		"Save compacted and repaired." if ok else "Save compact/repair failed: %s." % str(result.get("error", "unknown")),
		result
	)


func debug_apply_profile_counter(profile_key: String, mode: String, raw_amount: Variant) -> Dictionary:
	var guard := _debug_tools_guard()
	if not guard.is_empty():
		return guard
	var key := _canonical_profile_counter_key(profile_key)
	if not DEBUG_TOOLS_COUNTER_KEYS.has(key):
		return _debug_tools_result(false, "DEBUG COUNTER", "Unsupported counter %s." % key)
	var amount := maxi(_safe_int(raw_amount, 0), 0)
	var current := maxi(_safe_int(player_profile.get(key, 0), 0), 0)
	var normalized_mode := mode.strip_edges().to_lower()
	var next_value := amount if normalized_mode == "set" else current + amount
	player_profile[key] = maxi(next_value, 0)
	if OG_MIX_STONE_TO_SYNTHETIC_KEYS.has(key):
		player_profile[str(OG_MIX_STONE_TO_SYNTHETIC_KEYS[key])] = player_profile[key]
	save_game()
	player_profile_changed.emit()
	var label := _debug_tools_counter_label(key)
	var action := "%s = %s" % [label, _format_number(int(player_profile.get(key, 0)))] if normalized_mode == "set" else "%s +%s" % [label, _format_number(amount)]
	_debug_tools_append_action(action)
	return _debug_tools_result(true, "DEBUG %s" % label.to_upper(), "%s now %s." % [label, _format_number(int(player_profile.get(key, 0)))])


func debug_refill_entry_item(profile_key: String, raw_amount: Variant = 0) -> Dictionary:
	var guard := _debug_tools_guard()
	if not guard.is_empty():
		return guard
	var key := profile_key.strip_edges()
	if not ["wine", "daily_key", "battle_wine", "hell_wine"].has(key):
		return _debug_tools_result(false, "DEBUG REFILL", "Unsupported refill target %s." % key)
	var default_target := maxi(_safe_int(DEBUG_TOOLS_REFILL_DEFAULTS.get(key, 0), 0), 1)
	if key == "daily_key":
		default_target = maxi(_safe_int(player_profile.get("daily_key_cap", DEFAULT_DAILY_KEY_CAP), DEFAULT_DAILY_KEY_CAP), 1)
	var requested := maxi(_safe_int(raw_amount, 0), 0)
	var refill_to := requested if requested > 0 else default_target
	var current := maxi(_safe_int(player_profile.get(key, 0), 0), 0)
	player_profile[key] = maxi(current, refill_to)
	save_game()
	player_profile_changed.emit()
	var label := _debug_tools_counter_label(key)
	_debug_tools_append_action("%s refill -> %s" % [label, _format_number(int(player_profile.get(key, 0)))])
	return _debug_tools_result(true, "DEBUG REFILL", "%s refilled to %s." % [label, _format_number(int(player_profile.get(key, 0)))])


func debug_set_daily_key_cap(raw_amount: Variant) -> Dictionary:
	var guard := _debug_tools_guard()
	if not guard.is_empty():
		return guard
	var cap := maxi(_safe_int(raw_amount, DEFAULT_DAILY_KEY_CAP), 1)
	player_profile["daily_key_cap"] = cap
	player_profile["daily_key"] = mini(maxi(_safe_int(player_profile.get("daily_key", cap), cap), 0), cap)
	save_game()
	player_profile_changed.emit()
	_debug_tools_append_action("Daily Key Cap = %s" % _format_number(cap))
	return _debug_tools_result(true, "DEBUG DAILY KEY", "Daily Key cap set to %s." % _format_number(cap))


func debug_apply_super_random_keys(mode: String, raw_amount: Variant) -> Dictionary:
	var guard := _debug_tools_guard()
	if not guard.is_empty():
		return guard
	var amount := maxi(_safe_int(raw_amount, 0), 0)
	var keys := _sanitize_numeric_array(player_profile.get("super_random_keys", []), 6, 0, 0)
	var normalized_mode := mode.strip_edges().to_lower()
	for index in keys.size():
		keys[index] = amount if normalized_mode == "set" else maxi(_safe_int(keys[index], 0), 0) + amount
	player_profile["super_random_keys"] = keys
	save_game()
	player_profile_changed.emit()
	var action := "Super Keys = %s" % str(keys) if normalized_mode == "set" else "Super Keys +%s" % _format_number(amount)
	_debug_tools_append_action(action)
	return _debug_tools_result(true, "DEBUG SUPER KEYS", "Super Random Keys now %s." % str(keys))


func debug_add_account_exp(raw_amount: Variant) -> Dictionary:
	var guard := _debug_tools_guard()
	if not guard.is_empty():
		return guard
	var amount := maxi(_safe_int(raw_amount, 0), 0)
	if amount <= 0:
		return _debug_tools_result(false, "DEBUG EXP", "Enter an EXP amount above zero.")
	var old_level := get_player_level()
	var old_exp := maxi(_safe_int(player_profile.get("exp", 0), 0), 0)
	apply_battle_rewards(amount, 0, {}, {"source": "debug"})
	var new_level := get_player_level()
	_debug_tools_append_action("EXP +%s (Lv %d -> %d)" % [_format_number(amount), old_level, new_level])
	return _debug_tools_result(
		true,
		"DEBUG EXP",
		"Added %s EXP through the battle reward path.\nLevel %d -> %d, EXP %s -> %s." % [
			_format_number(amount),
			old_level,
			new_level,
			_format_number(old_exp),
			_format_number(maxi(_safe_int(player_profile.get("exp", 0), 0), 0)),
		]
	)


func debug_set_account_level(raw_level: Variant) -> Dictionary:
	var guard := _debug_tools_guard()
	if not guard.is_empty():
		return guard
	var old_level := get_player_level()
	var next_level := clampi(_safe_int(raw_level, 1), 1, 999)
	_refresh_stamina_state_internal(false, false, _stamina_caps_for_level(old_level))
	player_profile["level"] = next_level
	player_profile["exp"] = 0
	player_profile["exp_to_next"] = _next_exp_requirement(next_level)
	player_profile["account_levelup_seen_level"] = next_level
	player_profile["pending_account_levelup_notice"] = {}
	var stamina_cap_result := _apply_level_based_stamina_caps(old_level, next_level)
	save_game()
	if _safe_bool(stamina_cap_result.get("changed", false)):
		stamina_state_changed.emit()
	player_profile_changed.emit()
	_debug_tools_append_action("Level = %d" % next_level)
	var gains := _as_dictionary(stamina_cap_result.get("gains", {}))
	var gain_parts: Array[String] = []
	for resource_variant: Variant in STAMINA_RESOURCE_ORDER:
		var resource := str(resource_variant)
		var delta := _safe_int(gains.get(resource, 0), 0)
		if delta == 0:
			continue
		gain_parts.append("%s %s%d" % [_stamina_resource_label(resource), "+" if delta > 0 else "", delta])
	var stamina_text := ""
	if not gain_parts.is_empty():
		stamina_text = "\nStamina caps: %s." % ", ".join(gain_parts)
	return _debug_tools_result(true, "DEBUG LEVEL", "Account level set to %d with EXP reset to 0 / %s.%s" % [next_level, _format_number(_next_exp_requirement(next_level)), stamina_text])


func debug_fill_account_exp_to_next() -> Dictionary:
	var guard := _debug_tools_guard()
	if not guard.is_empty():
		return guard
	var exp_to_next := maxi(_safe_int(player_profile.get("exp_to_next", _next_exp_requirement(get_player_level())), 1), 1)
	var current_exp := maxi(_safe_int(player_profile.get("exp", 0), 0), 0)
	var needed := maxi(exp_to_next - current_exp, 1)
	return debug_add_account_exp(needed)


func debug_clear_account_levelup_notice() -> Dictionary:
	var guard := _debug_tools_guard()
	if not guard.is_empty():
		return guard
	player_profile["pending_account_levelup_notice"] = {}
	player_profile["account_levelup_seen_level"] = get_player_level()
	save_game()
	player_profile_changed.emit()
	_debug_tools_append_action("Level-up popup cleared")
	return _debug_tools_result(true, "DEBUG LEVEL", "Pending account level-up notice cleared.")


func debug_run_state_tool(tool_id: String, _raw_amount: Variant = 0) -> Dictionary:
	var guard := _debug_tools_guard()
	if not guard.is_empty():
		return guard
	var tool := tool_id.strip_edges().to_lower()
	match tool:
		"daily_dungeon_reset":
			return _debug_reset_daily_dungeon()
		"attendance_reset":
			return _debug_reset_attendance()
		"roulette_reset":
			return _debug_reset_daily_roulette()
		"shop_free_reset":
			return _debug_reset_shop_free()
		"battle_daily_reset":
			return _debug_reset_battle_daily()
		"hellgate_daily_reset":
			return _debug_reset_hellgate_daily()
		"worldboss_daily_reset":
			return _debug_reset_worldboss_daily()
		"social_advance_day":
			var social_result := debug_advance_social_day()
			_debug_tools_append_action("Social debug day advanced")
			return _debug_tools_result(true, "DEBUG SOCIAL", str(social_result.get("body", social_result.get("last_action", "Social debug day advanced."))))
		"social_reset_day":
			var reset_result := reset_social_debug_day()
			_debug_tools_append_action("Social debug day reset")
			return _debug_tools_result(true, "DEBUG SOCIAL", str(reset_result.get("body", reset_result.get("last_action", "Social debug day reset."))))
		"daily_mission_claimable":
			return _debug_force_mission_claimable("daily")
		"weekly_mission_claimable":
			return _debug_force_mission_claimable("weekly")
		"mission_clear_claims":
			return _debug_clear_mission_claims()
		"daily_mission_complete_all":
			return _debug_toggle_mission_complete_all("daily")
		"weekly_mission_complete_all":
			return _debug_toggle_mission_complete_all("weekly")
		"debug_snapshot_export":
			return debug_export_debug_tools_snapshot()
		"debug_snapshot_restore":
			return debug_restore_debug_tools_snapshot()
		"compact_repair_save":
			return debug_compact_and_repair_save()
		"fresh_account_reset":
			return debug_reset_fresh_account()
		_:
			return _debug_tools_result(false, "DEBUG TOOL", "Unknown debug tool %s." % tool)


func debug_export_debug_tools_snapshot() -> Dictionary:
	var guard := _debug_tools_guard()
	if not guard.is_empty():
		return guard
	var result := export_save_to_path(DEBUG_TOOLS_SNAPSHOT_PATH)
	if not _safe_bool(result.get("ok", false)):
		return _debug_tools_result(false, "DEBUG SNAPSHOT", str(result.get("error", "Unable to export debug snapshot.")))
	_debug_tools_append_action("Debug snapshot exported")
	return _debug_tools_result(true, "DEBUG SNAPSHOT", "Debug snapshot exported to %s." % str(result.get("path", DEBUG_TOOLS_SNAPSHOT_PATH)), {"path": result.get("path", DEBUG_TOOLS_SNAPSHOT_PATH)})


func debug_restore_debug_tools_snapshot() -> Dictionary:
	var guard := _debug_tools_guard()
	if not guard.is_empty():
		return guard
	var result := import_save_from_path(DEBUG_TOOLS_SNAPSHOT_PATH)
	if not _safe_bool(result.get("ok", false)):
		return _debug_tools_result(false, "DEBUG SNAPSHOT", str(result.get("error", "Unable to restore debug snapshot.")))
	_debug_tools_append_action("Debug snapshot restored")
	return _debug_tools_result(true, "DEBUG SNAPSHOT", "Debug snapshot restored from %s." % str(result.get("path", DEBUG_TOOLS_SNAPSHOT_PATH)), {"path": result.get("path", DEBUG_TOOLS_SNAPSHOT_PATH)})


func debug_reset_fresh_account() -> Dictionary:
	var guard := _debug_tools_guard()
	if not guard.is_empty():
		return guard
	var reset_result := reset_session_from_seed()
	player_profile["level"] = 1
	player_profile["exp"] = 0
	player_profile["exp_to_next"] = _next_exp_requirement(1)
	player_profile["account_levelup_seen_level"] = 1
	player_profile["pending_account_levelup_notice"] = {}
	player_profile["debug_tools_enabled"] = true
	save_game()
	player_profile_changed.emit()
	quest_progress_changed.emit()
	_debug_tools_append_action("Fresh debug account reset")
	var online_message := str(reset_result.get("online_delete_message", "")).strip_edges()
	var body := "Starter account restored. ALPHA DEBUG stayed on for continued testing."
	if online_message != "":
		body += "\n\n%s" % online_message
	return _debug_tools_result(true, "DEBUG RESET", body)


func _debug_reset_daily_dungeon() -> Dictionary:
	var state := _sanitize_daily_dungeon_state(player_profile.get("daily_dungeon_state", {}))
	state["daily_clears"] = 0
	state["daily_boosts_used"] = 0
	var routes := _as_dictionary(state.get("routes", {}))
	for route_id_variant: Variant in routes.keys():
		var route_state := _as_dictionary(routes.get(route_id_variant, {})).duplicate(true)
		route_state["daily_clears"] = 0
		route_state["daily_boosts_used"] = 0
		routes[route_id_variant] = route_state
	state["routes"] = routes
	player_profile["daily_dungeon_state"] = state
	save_game()
	player_profile_changed.emit()
	_debug_tools_append_action("Daily dungeon reset")
	return _debug_tools_result(true, "DEBUG DAILY", "Daily dungeon clears and boosts reset.")


func _debug_reset_attendance() -> Dictionary:
	var state := _sanitize_attendance_state(player_profile.get("attendance_state", {}))
	state["event_id"] = ""
	state["last_claim_reset_stamp"] = ""
	state["current_day"] = 0
	state["cycle_claimed_days"] = []
	state["last_claimed_day"] = 0
	state["total_claims"] = 0
	player_profile["attendance_state"] = state
	player_profile["shop_free_claimed"] = false
	player_profile["shop_free_claim_reset_stamp"] = ""
	save_game()
	player_profile_changed.emit()
	_debug_tools_append_action("Attendance reset")
	return _debug_tools_result(true, "DEBUG ATTENDANCE", "Attendance and shop-free daily claim reset.")


func _debug_reset_daily_roulette() -> Dictionary:
	player_profile["daily_roulette_state"] = _new_daily_roulette_state()
	save_game()
	player_profile_changed.emit()
	_debug_tools_append_action("Daily roulette reset")
	return _debug_tools_result(true, "DEBUG ROULETTE", "Daily roulette spin state reset.")


func _debug_reset_shop_free() -> Dictionary:
	player_profile["shop_free_claimed"] = false
	player_profile["shop_free_claim_reset_stamp"] = ""
	save_game()
	player_profile_changed.emit()
	_debug_tools_append_action("Shop free reset")
	return _debug_tools_result(true, "DEBUG SHOP", "Shop free claim reset.")


func _debug_reset_battle_daily() -> Dictionary:
	var state := _sanitize_battle_reward_state(player_profile.get("battle_reward_state", {}))
	state["daily_reset_stamp"] = get_local_daily_reset_stamp(_daily_profile_reset_hour())
	state["daily_participation_count"] = 0
	state["daily_claimed"] = false
	player_profile["battle_reward_state"] = state
	save_game()
	player_profile_changed.emit()
	_debug_tools_append_action("Battle daily reset")
	return _debug_tools_result(true, "DEBUG BATTLE", "Battle Mode daily participation reset.")


func _debug_reset_hellgate_daily() -> Dictionary:
	var state := _sanitize_hellgate_reward_state(player_profile.get("hellgate_reward_state", {}))
	state["daily_reset_stamp"] = get_local_daily_reset_stamp(_daily_profile_reset_hour())
	state["daily_participation_count"] = 0
	state["daily_claimed"] = false
	player_profile["hellgate_reward_state"] = state
	save_game()
	player_profile_changed.emit()
	_debug_tools_append_action("Hellgate daily reset")
	return _debug_tools_result(true, "DEBUG HELLGATE", "Hellgate daily participation reset.")


func _debug_reset_worldboss_daily() -> Dictionary:
	var current := _sanitize_worldboss_raid_state(player_profile.get("worldboss_raid_state", {}), get_local_daily_reset_stamp(_daily_profile_reset_hour()))
	var reset_state := _new_worldboss_raid_state(get_local_daily_reset_stamp(_daily_profile_reset_hour()))
	reset_state["selected_mode"] = str(current.get("selected_mode", reset_state.get("selected_mode", "worldboss")))
	reset_state["selected_friend_code"] = str(current.get("selected_friend_code", reset_state.get("selected_friend_code", "FR-1003")))
	player_profile["worldboss_raid_state"] = reset_state
	save_game()
	player_profile_changed.emit()
	_debug_tools_append_action("World boss daily reset")
	return _debug_tools_result(true, "DEBUG WORLD BOSS", "World boss / raid daily participation reset.")


func _debug_force_mission_claimable(board: String) -> Dictionary:
	var is_weekly: bool = board == "weekly"
	var definitions: Array = _weekly_mission_definitions() if is_weekly else _daily_mission_definitions()
	var state_key: String = "weekly_mission_state" if is_weekly else "daily_mission_state"
	var mission_state: Dictionary = _sanitize_weekly_mission_state(player_profile.get(state_key, {})) if is_weekly else _sanitize_daily_mission_state(player_profile.get(state_key, {}))
	var missions := _as_dictionary(mission_state.get("missions", {}))
	var level := get_player_level()
	for mission_variant: Variant in definitions:
		var mission := _as_dictionary(mission_variant)
		if mission.is_empty() or not _mission_is_visible_for_level(mission, level):
			continue
		var mission_id := str(mission.get("id", "")).strip_edges()
		if mission_id == "":
			continue
		var entry := _as_dictionary(missions.get(mission_id, {})).duplicate(true)
		entry["progress"] = maxi(_safe_int(mission.get("target", 1), 1), 1)
		entry["claimed"] = false
		missions[mission_id] = entry
		mission_state["missions"] = missions
		mission_state["completion_claimed"] = false
		player_profile[state_key] = mission_state
		save_game()
		player_profile_changed.emit()
		quest_progress_changed.emit()
		_debug_tools_append_action("%s mission claimable" % ("Weekly" if is_weekly else "Daily"))
		return _debug_tools_result(true, "DEBUG MISSION", "%s mission %s is now claimable." % ["Weekly" if is_weekly else "Daily", mission_id])
	return _debug_tools_result(false, "DEBUG MISSION", "No visible %s mission was available to force." % ("weekly" if is_weekly else "daily"))


func _debug_clear_mission_claims() -> Dictionary:
	for board: String in ["daily", "weekly"]:
		var is_weekly: bool = board == "weekly"
		var state_key: String = "weekly_mission_state" if is_weekly else "daily_mission_state"
		var mission_state: Dictionary = _sanitize_weekly_mission_state(player_profile.get(state_key, {})) if is_weekly else _sanitize_daily_mission_state(player_profile.get(state_key, {}))
		var missions := _as_dictionary(mission_state.get("missions", {}))
		for mission_id_variant: Variant in missions.keys():
			var entry := _as_dictionary(missions.get(mission_id_variant, {})).duplicate(true)
			entry["progress"] = 0
			entry["claimed"] = false
			missions[mission_id_variant] = entry
		mission_state["missions"] = missions
		mission_state["completion_claimed"] = false
		player_profile[state_key] = mission_state
	save_game()
	player_profile_changed.emit()
	quest_progress_changed.emit()
	_debug_tools_append_action("Mission claims cleared")
	return _debug_tools_result(true, "DEBUG MISSION", "Daily and weekly mission progress/claims reset.")


func _debug_toggle_mission_complete_all(board: String) -> Dictionary:
	var is_weekly: bool = board == "weekly"
	var snapshot := get_weekly_mission_snapshot() if is_weekly else get_daily_mission_snapshot()
	var make_available: bool = not _safe_bool(snapshot.get("completion_available", false))
	var definitions: Array = _weekly_mission_definitions() if is_weekly else _daily_mission_definitions()
	var state_key: String = "weekly_mission_state" if is_weekly else "daily_mission_state"
	var mission_state: Dictionary = _sanitize_weekly_mission_state(player_profile.get(state_key, {})) if is_weekly else _sanitize_daily_mission_state(player_profile.get(state_key, {}))
	var missions := _as_dictionary(mission_state.get("missions", {}))
	if make_available:
		var level := get_player_level()
		for mission_variant: Variant in definitions:
			var mission := _as_dictionary(mission_variant)
			if mission.is_empty() or not _mission_is_visible_for_level(mission, level):
				continue
			var mission_id := str(mission.get("id", "")).strip_edges()
			if mission_id == "":
				continue
			var entry := _as_dictionary(missions.get(mission_id, {})).duplicate(true)
			entry["progress"] = maxi(_safe_int(mission.get("target", 1), 1), 1)
			entry["claimed"] = true
			missions[mission_id] = entry
		mission_state["completion_claimed"] = false
	else:
		mission_state["completion_claimed"] = true
	mission_state["missions"] = missions
	player_profile[state_key] = mission_state
	save_game()
	player_profile_changed.emit()
	quest_progress_changed.emit()
	var board_label := "Weekly" if is_weekly else "Daily"
	_debug_tools_append_action("%s complete-all %s" % [board_label, "ready" if make_available else "claimed"])
	return _debug_tools_result(true, "DEBUG MISSION", "%s complete-all reward is now %s." % [board_label, "available" if make_available else "claimed/hidden"])


func _debug_tools_guard() -> Dictionary:
	if is_debug_tools_enabled():
		return {}
	return _debug_tools_result(false, "DEBUG LOCKED", "Turn on ALPHA DEBUG in My Info before using debug tools.")


func _debug_tools_result(ok: bool, label: String, body: String, extra: Dictionary = {}) -> Dictionary:
	var result := {
		"ok": ok,
		"label": label,
		"body": body,
		"snapshot": get_debug_tools_snapshot(),
	}
	for key_variant: Variant in extra.keys():
		result[key_variant] = extra[key_variant]
	return result


func _debug_tools_append_action(text: String) -> void:
	var clean_text := text.strip_edges()
	if clean_text == "":
		return
	var time_parts := Time.get_time_dict_from_system()
	var stamped := "%02d:%02d:%02d  %s" % [
		_safe_int(time_parts.get("hour", 0), 0),
		_safe_int(time_parts.get("minute", 0), 0),
		_safe_int(time_parts.get("second", 0), 0),
		clean_text,
	]
	debug_tools_recent_actions.push_front(stamped)
	while debug_tools_recent_actions.size() > DEBUG_TOOLS_RECENT_ACTION_LIMIT:
		debug_tools_recent_actions.pop_back()


func _debug_tools_counter_label(profile_key: String) -> String:
	return str(DEBUG_TOOLS_COUNTER_LABELS.get(profile_key, profile_key.replace("_", " ").capitalize()))


func _worldboss_raid_sync_social_friend_rows(state_data: Dictionary) -> Dictionary:
	var synced := state_data.duplicate(true)
	var social_rows := get_social_friend_helper_rows("bossraid")
	if not social_rows.is_empty():
		var existing_by_code := {}
		for existing_value: Variant in _sanitize_worldboss_raid_friend_rows(state_data.get("friend_rows", [])):
			var existing_row := _as_dictionary(existing_value)
			var existing_code := str(existing_row.get("friend_code", existing_row.get("frCode", ""))).strip_edges()
			if existing_code != "":
				existing_by_code[existing_code] = existing_row
		var merged_rows: Array = []
		for social_value: Variant in social_rows:
			var row := _as_dictionary(social_value).duplicate(true)
			var friend_code := str(row.get("friend_code", row.get("frCode", ""))).strip_edges()
			var existing := _as_dictionary(existing_by_code.get(friend_code, {}))
			if not existing.is_empty():
				if _safe_bool(existing.get("stale", false)):
					row["stale"] = true
				if _safe_bool(existing.get("helper_stale", existing.get("stale_helper", false))):
					row["helper_stale"] = true
					row["stale_helper"] = true
				if _safe_bool(existing.get("missing_helper_key", false)):
					row["missing_helper_key"] = true
				var stale_reason := str(existing.get("stale_reason", "")).strip_edges()
				if stale_reason != "":
					row["stale_reason"] = stale_reason
			merged_rows.append(row)
		synced["friend_rows"] = merged_rows
		if str(synced.get("selected_friend_code", "")).strip_edges() == "":
			synced["selected_friend_code"] = str(_as_dictionary(merged_rows[0]).get("friend_code", ""))
	return synced


func _worldboss_raid_bossraid_helper_error(selected_friend: Dictionary, friend_code: String) -> String:
	var clean_code := friend_code.strip_edges()
	if clean_code == "":
		return "Choose a Social friend helper before starting BossRaid."
	if selected_friend.is_empty() or str(selected_friend.get("friend_code", "")).strip_edges() != clean_code:
		return "Selected Social friend %s is missing. Refresh Social or choose another helper." % clean_code
	if _safe_bool(selected_friend.get("missing_helper_key", false)) or str(selected_friend.get("helper_id", "")).strip_edges() == "":
		return "Selected Social friend %s has no helper key yet." % clean_code
	if _safe_bool(selected_friend.get("helper_stale", selected_friend.get("stale_helper", false))):
		var stale_reason := str(selected_friend.get("stale_reason", "")).strip_edges()
		return stale_reason if stale_reason != "" else "Selected Social helper is stale. Refresh or choose another helper."
	return ""


func get_worldboss_raid_snapshot() -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	var state_data := _sanitize_worldboss_raid_state(player_profile.get("worldboss_raid_state", {}), get_local_daily_reset_stamp(_daily_profile_reset_hour()))
	state_data = _worldboss_raid_sync_social_friend_rows(state_data)
	player_profile["worldboss_raid_state"] = state_data
	var stamina_snapshot := get_stamina_snapshot()
	var hell_gauge := _as_dictionary(stamina_snapshot.get("hell", {}))
	var hell_gauge_current := maxi(_safe_int(hell_gauge.get("current", 0), 0), 0)
	var hell_gauge_max := maxi(_safe_int(hell_gauge.get("max", 1), 1), 1)
	var party_force := _party_power_from_battle_payload(get_active_party_battle_payload())
	var mode_rows: Array = []
	var participation_claims := _sanitize_worldboss_raid_participation_claims(state_data.get("participation_claims", {}))
	var participation_boss_state := _sanitize_worldboss_raid_participation_boss_state(state_data.get("participation_boss_state", {}))
	var selected_friend := _worldboss_raid_selected_friend_row(state_data, str(state_data.get("selected_friend_code", "")))
	for mode_id in ["worldboss", "raid", "bossraid"]:
		var fixture := _worldboss_raid_fixture(mode_id)
		var attempts_key := str(fixture.get("attempts_key", ""))
		var row := fixture.duplicate(true)
		var friend_for_key := selected_friend if mode_id == "bossraid" else {}
		var participation_key := _worldboss_raid_participation_key(mode_id, fixture, friend_for_key)
		var keyed_boss_state := _as_dictionary(participation_boss_state.get(participation_key, {}))
		var saved_boss_state := keyed_boss_state
		if saved_boss_state.is_empty():
			saved_boss_state = _as_dictionary(_as_dictionary(state_data.get("boss_state", {})).get(mode_id, {}))
		if not saved_boss_state.is_empty():
			row["hp"] = maxi(_safe_int(saved_boss_state.get("current_hp", row.get("hp", 0)), _safe_int(row.get("hp", 0), 0)), 0)
			row["max_hp"] = maxi(_safe_int(saved_boss_state.get("max_hp", row.get("max_hp", 1)), _safe_int(row.get("max_hp", 1), 1)), 1)
			row["join_players"] = maxi(_safe_int(saved_boss_state.get("participants", row.get("join_players", 0)), _safe_int(row.get("join_players", 0), 0)), 0)
			row["damage"] = maxi(_safe_int(saved_boss_state.get("player_contribution", row.get("damage", 0)), _safe_int(row.get("damage", 0), 0)), 0)
			row["block"] = maxi(_safe_int(saved_boss_state.get("player_block", row.get("block", 0)), _safe_int(row.get("block", 0), 0)), 0)
		row["attempts_remaining"] = maxi(_safe_int(state_data.get(attempts_key, 0), 0), 0)
		var claim_row := _as_dictionary(participation_claims.get(participation_key, {}))
		row["participation_key"] = participation_key
		row["claim_state"] = _worldboss_raid_claim_state(state_data, mode_id, _safe_int(row.get("attempts_remaining", 0), 0), participation_key)
		row["reward_ready"] = row["claim_state"] == "REWARD READY"
		row["boss_defeated"] = _safe_int(row.get("hp", 0), 0) <= 0 or _safe_bool(keyed_boss_state.get("boss_defeated", false))
		row["claim_version"] = _safe_int(claim_row.get("claim_version", state_data.get("claim_version", 1)), 1)
		row["claim_ready"] = _safe_bool(claim_row.get("ready", false))
		row["claimed"] = _safe_bool(claim_row.get("claimed", false))
		row["missing_participation_key"] = participation_key == "" or participation_key.ends_with(":")
		if mode_id == "bossraid":
			row["helper_id"] = str(selected_friend.get("helper_id", "")).strip_edges()
			row["helper_name"] = str(selected_friend.get("helper_name", "Helper")).strip_edges()
			row["helper_stale"] = _safe_bool(selected_friend.get("helper_stale", false))
			row["missing_helper_key"] = _safe_bool(selected_friend.get("missing_helper_key", false))
			row["stale_reason"] = str(selected_friend.get("stale_reason", "")).strip_edges()
		else:
			row["stamina_cost"] = maxi(_safe_int(row.get("stamina_cost", 1), 1), 1)
			row["hell_gauge_available"] = hell_gauge_current >= _safe_int(row.get("stamina_cost", 1), 1)
		row["hell_gauge"] = hell_gauge_current
		row["hell_gauge_max"] = hell_gauge_max
		var recommended_force := _worldboss_raid_recommended_force(mode_id, row)
		row["recommended_force"] = recommended_force
		row["party_force"] = party_force
		row["risk_label"] = _risk_label_for_force(party_force, recommended_force)
		row["risk_text"] = "REC %s / FORCE %s / %s" % [_format_number(recommended_force), _format_number(party_force), str(row.get("risk_label", "DANGER"))]
		row["server_truth"] = "fixture"
		row = _worldboss_raid_apply_runtime_reset(row)
		row["selected"] = str(state_data.get("selected_mode", "worldboss")) == mode_id
		mode_rows.append(row)
	return {
		"truth_boundary": _worldboss_raid_catalog_truth_note(),
		"selected_mode": str(state_data.get("selected_mode", "worldboss")),
		"selected_friend_code": str(state_data.get("selected_friend_code", "")),
		"modes": mode_rows,
		"friend_rows": _sanitize_worldboss_raid_friend_rows(state_data.get("friend_rows", [])),
		"totals": _sanitize_worldboss_raid_totals(state_data.get("totals", {})),
		"stamina_snapshot": stamina_snapshot,
		"hell_gauge": hell_gauge_current,
		"hell_gauge_max": hell_gauge_max,
		"active_attempts": _as_dictionary(state_data.get("active_attempts", {})).duplicate(true),
		"last_results": _as_dictionary(state_data.get("last_results", {})).duplicate(true),
		"claim_version": _safe_int(state_data.get("claim_version", 1), 1),
		"participation_claims": participation_claims.duplicate(true),
		"participation_boss_state": participation_boss_state.duplicate(true),
		"reward_claims": _as_dictionary(state_data.get("reward_claims", {})).duplicate(true),
		"boss_state": _sanitize_worldboss_raid_boss_state(state_data.get("boss_state", {})),
		"result_history": _sanitize_worldboss_raid_result_history(state_data.get("result_history", [])),
		"friend_refresh_stamp": str(state_data.get("friend_refresh_stamp", "")),
		"active_attempt_recovery": str(state_data.get("active_attempt_recovery", "commit_as_quit_after_timeout")),
	}


func get_worldboss_snapshot() -> Dictionary:
	var snapshot := get_worldboss_raid_snapshot()
	for row_variant: Variant in snapshot.get("modes", []):
		var row := _as_dictionary(row_variant)
		if str(row.get("mode", "")) == "worldboss":
			return row.duplicate(true)
	return {}


func get_raid_snapshot() -> Dictionary:
	var snapshot := get_worldboss_raid_snapshot()
	for row_variant: Variant in snapshot.get("modes", []):
		var row := _as_dictionary(row_variant)
		if str(row.get("mode", "")) == "raid":
			return row.duplicate(true)
	return {}


func get_bossraid_snapshot() -> Dictionary:
	var snapshot := get_worldboss_raid_snapshot()
	for row_variant: Variant in snapshot.get("modes", []):
		var row := _as_dictionary(row_variant)
		if str(row.get("mode", "")) == "bossraid":
			row["friend_rows"] = snapshot.get("friend_rows", [])
			row["selected_friend_code"] = str(snapshot.get("selected_friend_code", row.get("friend_code", "")))
			return row.duplicate(true)
	return {}


func set_worldboss_raid_selected_mode(mode_id: String) -> Dictionary:
	var normalized := _normalize_worldboss_raid_mode_id(mode_id)
	if normalized == "":
		return get_worldboss_raid_snapshot()
	var state_data := _sanitize_worldboss_raid_state(player_profile.get("worldboss_raid_state", {}), get_local_daily_reset_stamp(_daily_profile_reset_hour()))
	state_data["selected_mode"] = normalized
	player_profile["worldboss_raid_state"] = state_data
	save_game()
	player_profile_changed.emit()
	return get_worldboss_raid_snapshot()


func set_bossraid_selected_friend(friend_code: String) -> Dictionary:
	var clean_code := friend_code.strip_edges()
	var state_data := _sanitize_worldboss_raid_state(player_profile.get("worldboss_raid_state", {}), get_local_daily_reset_stamp(_daily_profile_reset_hour()))
	state_data = _worldboss_raid_sync_social_friend_rows(state_data)
	if clean_code != "":
		state_data["selected_friend_code"] = clean_code
	state_data["selected_mode"] = "bossraid"
	player_profile["worldboss_raid_state"] = state_data
	save_game()
	player_profile_changed.emit()
	return get_worldboss_raid_snapshot()


func build_worldboss_battle_config() -> Dictionary:
	return build_worldboss_raid_battle_config("worldboss")


func build_raid_battle_config() -> Dictionary:
	return build_worldboss_raid_battle_config("raid")


func build_bossraid_battle_config(friend_code: String = "") -> Dictionary:
	return build_worldboss_raid_battle_config("bossraid", "", friend_code)


func _worldboss_raid_has_keyed_participation(state_data: Dictionary, participation_key: String) -> bool:
	if participation_key == "":
		return false
	var participation_claims := _sanitize_worldboss_raid_participation_claims(state_data.get("participation_claims", {}))
	var claim := _as_dictionary(participation_claims.get(participation_key, {}))
	if _safe_bool(claim.get("ready", false)) or _safe_bool(claim.get("claimed", false)):
		return true
	var boss_state := _sanitize_worldboss_raid_participation_boss_state(state_data.get("participation_boss_state", {}))
	var boss_row := _as_dictionary(boss_state.get(participation_key, {}))
	if _safe_int(boss_row.get("player_contribution", 0), 0) > 0 or _safe_int(boss_row.get("participants", 0), 0) > 0:
		return true
	for result_variant: Variant in _as_dictionary(state_data.get("last_results", {})).values():
		var result := _as_dictionary(result_variant)
		if str(result.get("participation_key", "")).strip_edges() == participation_key and _safe_bool(result.get("committed", false)):
			return true
	return false


func build_worldboss_raid_battle_config(mode_id: String, attempt_id: String = "", friend_code: String = "") -> Dictionary:
	var normalized := _normalize_worldboss_raid_mode_id(mode_id)
	var fixture := _worldboss_raid_fixture(normalized)
	if fixture.is_empty():
		return {}
	fixture = _worldboss_raid_apply_runtime_reset(fixture)
	var state_data := _sanitize_worldboss_raid_state(player_profile.get("worldboss_raid_state", {}), get_local_daily_reset_stamp(_daily_profile_reset_hour()))
	if normalized == "bossraid":
		state_data = _worldboss_raid_sync_social_friend_rows(state_data)
	var resolved_attempt_id := attempt_id.strip_edges()
	if resolved_attempt_id == "":
		resolved_attempt_id = "%s_preview" % normalized
	var resolved_friend_code := friend_code.strip_edges()
	if resolved_friend_code == "":
		resolved_friend_code = str(state_data.get("selected_friend_code", fixture.get("friend_code", "FR-1003"))).strip_edges()
	var active_attempt := _as_dictionary(_as_dictionary(state_data.get("active_attempts", {})).get(resolved_attempt_id, {}))
	var selected_friend := _worldboss_raid_selected_friend_row(state_data, resolved_friend_code)
	var raid_key := str(active_attempt.get("raid_key", fixture.get("raid_key", "sample_raid_key_%03d" % _safe_int(fixture.get("seq", 0), 0)))).strip_edges()
	var helper_id := str(active_attempt.get("helper_id", selected_friend.get("helper_id", ""))).strip_edges()
	var participation_key := str(active_attempt.get("participation_key", "")).strip_edges()
	if participation_key == "":
		participation_key = _worldboss_raid_participation_key(normalized, fixture, selected_friend, raid_key, helper_id, resolved_friend_code)
	var raid_first_attack := normalized == "raid" and not _worldboss_raid_has_keyed_participation(state_data, participation_key)
	if normalized == "raid" and active_attempt.has("raid_first_attack"):
		raid_first_attack = _safe_bool(active_attempt.get("raid_first_attack", raid_first_attack))
	var battle_hp := maxi(_safe_int(fixture.get("battle_hp", 1), 1), 1)
	var battle_damage := maxi(_safe_int(fixture.get("battle_damage", 1), 1), 1)
	var party_payload := get_active_party_battle_payload()
	var party_force := _party_power_from_battle_payload(party_payload)
	var recommended_force := _worldboss_raid_recommended_force(normalized, fixture)
	var boss_enemy := {
		"name": str(fixture.get("boss_name", "Boss")),
		"max_health": battle_hp,
		"raw_health": battle_hp,
		"damage": battle_damage,
		"raw_damage": battle_damage,
		"timer": 2,
		"timer_reset": 2,
		"texture_path": str(fixture.get("battle_unit", "res://ref/sprites/hellboss_unit_006.png")),
		"visual_scale": 1.25 if normalized == "raid" else 1.1,
		"world_boss": normalized == "worldboss",
		"hellboss": normalized != "raid",
		"boss_attack_profile": "worldboss",
		"level": maxi(_safe_int(fixture.get("boss_level", 1), 1), 1),
		"size": 3,
		"weakness": 2,
		"attack_animation_id": 7 if normalized == "bossraid" else 3,
	}
	var meta := {
		"production": true,
		"mode": normalized,
		"game_mode": _safe_int(fixture.get("game_mode", 0), 0),
		"attempt_id": resolved_attempt_id,
		"participation_key": participation_key,
		"seq": _safe_int(fixture.get("seq", 0), 0),
		"raid_key": raid_key,
		"friend_code": resolved_friend_code,
		"helper_id": helper_id,
		"season_id": str(fixture.get("season_id", "")).strip_edges(),
		"rotation_id": str(fixture.get("rotation_id", "")).strip_edges(),
		"time_limit_seconds": maxi(_safe_int(fixture.get("time_limit_seconds", 0), 0), 0),
		"match_count_reset": maxi(_safe_int(fixture.get("match_count_reset", 6), 6), 1),
		"attempt_reset_hour": clampi(_safe_int(fixture.get("attempt_reset_hour", _daily_profile_reset_hour()), _daily_profile_reset_hour()), 0, 23),
		"attempts_per_reset": maxi(_safe_int(fixture.get("attempts_per_reset", fixture.get("max_attempts", 1)), 1), 1),
		"seconds_until_attempt_reset": maxi(_safe_int(fixture.get("seconds_until_attempt_reset", 0), 0), 0),
		"timer_source": str(fixture.get("timer_source", "local_attempt_reset")),
		"debug_hud": false,
		"source": "offline_fixture_ida_schema",
		"truth_boundary": _worldboss_raid_truth_note(),
		"battle_framework": _worldboss_raid_battle_framework_config(normalized),
		"recommended_force": recommended_force,
		"party_force": party_force,
		"risk_label": _risk_label_for_force(party_force, recommended_force),
	}
	if normalized == "raid":
		meta["raid_first_attack"] = raid_first_attack
	if normalized == "bossraid":
		meta["selected_friend"] = selected_friend
		meta["friend_name"] = str(selected_friend.get("name", "Friend"))
		meta["helper_id"] = helper_id
		meta["helper_name"] = str(selected_friend.get("helper_name", "Helper"))
		meta["friend_portrait"] = str(selected_friend.get("portrait", "res://ref/sprites/unit_091.png"))
		meta["friend_force"] = maxi(_safe_int(selected_friend.get("force", 0), 0), 0)
	return {
		"id": "%s_production" % normalized,
		"name": str(fixture.get("title", "WORLD BOSS")),
		"background_path": "res://ref/sprites/puzzle_bg_14.png",
		"return_scene_path": "res://scenes/MainMenuIDAReconstruction.tscn",
		"return_context": {"screen": "worldboss", "mode": normalized, "open_result": true},
		"use_legacy_random_chests": false,
		"mode_tag": str(fixture.get("mode_tag", normalized)),
		"boss_stage_index": 0,
		"board_scale": 0.995,
		"party_payload": party_payload,
		"rewards": {
			"exp": maxi(_safe_int(fixture.get("reward_exp", 1), 1), 0),
			"gold": maxi(_safe_int(fixture.get("reward_gold", 1), 1), 0),
			"exp_repeat": maxi(_safe_int(fixture.get("reward_exp", 1), 1), 0),
			"gold_repeat": maxi(_safe_int(fixture.get("reward_gold", 1), 1), 0),
			"repeatable_rows": [],
		},
		"treasure_entries": [{"type": 2, "amount": 1, "label": "Server reward fixture"}],
		"stage_layouts": [{"boss_stage": true, "source": "worldboss_raid_production"}],
		"stages": [[boss_enemy]],
		"worldboss_raid": meta,
	}


func start_worldboss_attack() -> Dictionary:
	return _start_worldboss_raid_attack("worldboss")


func start_raid_attack(raid_key: String = "") -> Dictionary:
	return _start_worldboss_raid_attack("raid", "", raid_key)


func start_bossraid_attack(friend_code: String = "") -> Dictionary:
	return _start_worldboss_raid_attack("bossraid", friend_code)


func start_worldboss_raid_attack(mode_id: String, friend_code: String = "", raid_key: String = "") -> Dictionary:
	return _start_worldboss_raid_attack(mode_id, friend_code, raid_key)


func _worldboss_raid_active_attempt_for_mode(state_data: Dictionary, mode_id: String) -> Dictionary:
	var active_attempts := _as_dictionary(state_data.get("active_attempts", {}))
	for attempt_key: Variant in active_attempts.keys():
		var attempt := _as_dictionary(active_attempts.get(attempt_key, {}))
		if _normalize_worldboss_raid_mode_id(attempt.get("mode", "")) != mode_id:
			continue
		if _safe_bool(attempt.get("committed", false)):
			continue
		return attempt.duplicate(true)
	return {}


func _start_worldboss_raid_attack(mode_id: String, friend_code: String = "", raid_key_override: String = "") -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	var normalized := _normalize_worldboss_raid_mode_id(mode_id)
	var fixture := _worldboss_raid_fixture(normalized)
	if fixture.is_empty():
		return {"title": "WORLD BOSS", "error": "Unknown mode."}
	var state_data := _sanitize_worldboss_raid_state(player_profile.get("worldboss_raid_state", {}), get_local_daily_reset_stamp(_daily_profile_reset_hour()))
	if normalized == "bossraid":
		state_data = _worldboss_raid_sync_social_friend_rows(state_data)
	var attempts_key := str(fixture.get("attempts_key", ""))
	var attempts_remaining := maxi(_safe_int(state_data.get(attempts_key, 0), 0), 0)
	if attempts_remaining <= 0:
		var resumable_attempt := _worldboss_raid_active_attempt_for_mode(state_data, normalized)
		if not resumable_attempt.is_empty():
			var resumed_friend_code := str(resumable_attempt.get("friend_code", friend_code)).strip_edges()
			var resumed_config := build_worldboss_raid_battle_config(normalized, str(resumable_attempt.get("attempt_id", "")), resumed_friend_code)
			resumed_config["party_payload"] = get_active_party_battle_payload()
			resumed_config["ok"] = true
			resumed_config["resumed_attempt"] = true
			resumed_config["battle_config"] = resumed_config.duplicate(true)
			return resumed_config
		return {
			"title": str(fixture.get("title", "WORLD BOSS")),
			"error": "No attacks remain for this reset.",
			"snapshot": get_worldboss_raid_snapshot(),
		}
	var party_payload := get_active_party_battle_payload()
	if _party_power_from_battle_payload(party_payload) <= 0:
		return {
			"title": str(fixture.get("title", "WORLD BOSS")),
			"error": "Set a party before attacking.",
			"snapshot": get_worldboss_raid_snapshot(),
		}
	state_data["selected_mode"] = normalized
	var resolved_friend_code := friend_code.strip_edges()
	if normalized == "bossraid":
		if resolved_friend_code == "":
			resolved_friend_code = str(state_data.get("selected_friend_code", fixture.get("friend_code", "FR-1003"))).strip_edges()
		state_data["selected_friend_code"] = resolved_friend_code
	var selected_friend := _worldboss_raid_selected_friend_row(state_data, resolved_friend_code)
	var resolved_raid_key := raid_key_override.strip_edges()
	if resolved_raid_key == "":
		resolved_raid_key = str(fixture.get("raid_key", "")).strip_edges()
	var helper_id := str(selected_friend.get("helper_id", "")).strip_edges()
	if normalized == "bossraid":
		var helper_error := _worldboss_raid_bossraid_helper_error(selected_friend, resolved_friend_code)
		if helper_error != "":
			resolved_friend_code = "SOLO"
			helper_id = "solo"
			state_data["selected_friend_code"] = resolved_friend_code
			selected_friend = {
				"friend_code": resolved_friend_code,
				"name": "Solo Raid",
				"helper_id": helper_id,
				"helper_name": "No Helper",
				"helper_force": 0,
				"helper_card_id": 0,
				"force": 0,
			}
	var participation_key := _worldboss_raid_participation_key(normalized, fixture, selected_friend, resolved_raid_key, helper_id, resolved_friend_code)
	var raid_first_attack := normalized == "raid" and not _worldboss_raid_has_keyed_participation(state_data, participation_key)
	var stamina_spend_result := {}
	var stamina_cost := maxi(_safe_int(fixture.get("stamina_cost", 1), 1), 1)
	if ["worldboss", "raid"].has(normalized):
		stamina_spend_result = spend_stamina("hell", stamina_cost, {"mode": normalized, "participation_key": participation_key})
		if not _safe_bool(stamina_spend_result.get("ok", false)):
			return {
				"title": str(fixture.get("title", "WORLD BOSS")),
				"error": str(stamina_spend_result.get("body", "Not enough Hell Gauge.")),
				"snapshot": get_worldboss_raid_snapshot(),
			}
	state_data[attempts_key] = attempts_remaining - 1
	var attempt_id := "%s_%d_%d" % [normalized, int(Time.get_unix_time_from_system()), Time.get_ticks_msec()]
	var active_attempts := _as_dictionary(state_data.get("active_attempts", {})).duplicate(true)
	active_attempts[attempt_id] = {
		"attempt_id": attempt_id,
		"mode": normalized,
		"started_unix": int(Time.get_unix_time_from_system()),
		"attempts_key": attempts_key,
		"friend_code": resolved_friend_code,
		"helper_id": helper_id,
		"raid_key": resolved_raid_key,
		"season_id": str(fixture.get("season_id", "")).strip_edges(),
		"rotation_id": str(fixture.get("rotation_id", "")).strip_edges(),
		"participation_key": participation_key,
		"raid_first_attack": raid_first_attack,
		"entry_cost": {
			"resource_id": "hell",
			"amount": stamina_cost,
			"label": "Hell Gauge %d" % stamina_cost,
			"spent": not stamina_spend_result.is_empty(),
		} if ["worldboss", "raid"].has(normalized) else {},
		"committed": false,
	}
	state_data["active_attempts"] = active_attempts
	player_profile["worldboss_raid_state"] = state_data
	save_game()
	player_profile_changed.emit()
	var config := build_worldboss_raid_battle_config(normalized, attempt_id, resolved_friend_code)
	config["party_payload"] = party_payload
	if not stamina_spend_result.is_empty():
		config["entry_cost"] = {
			"resource_id": "hell",
			"amount": stamina_cost,
			"label": "Hell Gauge %d" % stamina_cost,
		}
		config["entry_cost_spent"] = true
		config["entry_cost_result"] = stamina_spend_result.duplicate(true)
	config["ok"] = true
	config["battle_config"] = config.duplicate(true)
	return config


func commit_worldboss_result(battle_config: Dictionary, result_context: Dictionary = {}) -> Dictionary:
	return _commit_worldboss_raid_result_for_mode("worldboss", battle_config, _safe_bool(result_context.get("victory", true)), result_context)


func commit_raid_result(battle_config: Dictionary, result_context: Dictionary = {}) -> Dictionary:
	return _commit_worldboss_raid_result_for_mode("raid", battle_config, _safe_bool(result_context.get("victory", true)), result_context)


func commit_bossraid_result(battle_config: Dictionary, result_context: Dictionary = {}) -> Dictionary:
	return _commit_worldboss_raid_result_for_mode("bossraid", battle_config, _safe_bool(result_context.get("victory", true)), result_context)


func commit_worldboss_raid_result(battle_config: Dictionary, victory: bool, result_context: Dictionary = {}) -> Dictionary:
	var meta := _as_dictionary(battle_config.get("worldboss_raid", {}))
	var mode_id := _normalize_worldboss_raid_mode_id(meta.get("mode", battle_config.get("mode_tag", "")))
	return _commit_worldboss_raid_result_for_mode(mode_id, battle_config, victory, result_context)


func _commit_worldboss_raid_result_for_mode(mode_id: String, battle_config: Dictionary, victory: bool, result_context: Dictionary = {}) -> Dictionary:
	var normalized := _normalize_worldboss_raid_mode_id(mode_id)
	if normalized == "":
		return {}
	var meta := _as_dictionary(battle_config.get("worldboss_raid", {}))
	if meta.is_empty():
		return {}
	var meta_mode := _normalize_worldboss_raid_mode_id(meta.get("mode", normalized))
	if meta_mode != "" and meta_mode != normalized:
		return {}
	refresh_time_gated_profile_state(false, false)
	var state_data := _sanitize_worldboss_raid_state(player_profile.get("worldboss_raid_state", {}), get_local_daily_reset_stamp(_daily_profile_reset_hour()))
	if normalized == "bossraid":
		state_data = _worldboss_raid_sync_social_friend_rows(state_data)
	var attempt_id := str(result_context.get("attempt_id", meta.get("attempt_id", ""))).strip_edges()
	if attempt_id == "":
		attempt_id = "%s_untracked" % normalized
	var active_attempts := _as_dictionary(state_data.get("active_attempts", {})).duplicate(true)
	var active_attempt := _as_dictionary(active_attempts.get(attempt_id, {}))
	var fixture := _worldboss_raid_fixture(normalized)
	var friend_code := str(result_context.get("friend_code", meta.get("friend_code", active_attempt.get("friend_code", "")))).strip_edges()
	var selected_friend := _worldboss_raid_selected_friend_row(state_data, friend_code)
	var helper_id := str(result_context.get("helper_id", meta.get("helper_id", active_attempt.get("helper_id", selected_friend.get("helper_id", ""))))).strip_edges()
	var raid_key := str(result_context.get("raid_key", meta.get("raid_key", active_attempt.get("raid_key", fixture.get("raid_key", ""))))).strip_edges()
	var season_id := str(result_context.get("season_id", meta.get("season_id", active_attempt.get("season_id", fixture.get("season_id", ""))))).strip_edges()
	var rotation_id := str(result_context.get("rotation_id", meta.get("rotation_id", active_attempt.get("rotation_id", fixture.get("rotation_id", ""))))).strip_edges()
	var participation_key := str(result_context.get("participation_key", meta.get("participation_key", active_attempt.get("participation_key", "")))).strip_edges()
	if participation_key == "":
		participation_key = _worldboss_raid_participation_key(normalized, fixture, selected_friend, raid_key, helper_id, friend_code)
	var last_results := _as_dictionary(state_data.get("last_results", {})).duplicate(true)
	var existing := _as_dictionary(last_results.get(attempt_id, {}))
	if _safe_bool(existing.get("committed", false)):
		var duplicate_result := existing.duplicate(true)
		duplicate_result["already_committed"] = true
		duplicate_result["duplicate"] = true
		duplicate_result["status"] = "duplicate"
		return duplicate_result
	var total_damage := maxi(_safe_int(result_context.get("total_damage", 0), 0), 0)
	total_damage = maxi(total_damage, _safe_int(result_context.get("submitted_total_damage", 0), 0))
	total_damage = maxi(total_damage, _safe_int(result_context.get("visible_damage", 0), 0))
	total_damage = maxi(total_damage, _safe_int(result_context.get("damage_score", 0), 0))
	var total_block := maxi(_safe_int(result_context.get("total_block", 0), 0), 0)
	total_block = maxi(total_block, _safe_int(result_context.get("total_blockcount", 0), 0))
	total_block = maxi(total_block, _safe_int(result_context.get("submitted_total_block", 0), 0))
	total_block = maxi(total_block, _safe_int(result_context.get("visible_block", 0), 0))
	var reason := str(result_context.get("result_reason", "win" if victory else "defeat")).strip_edges().to_lower()
	if reason == "":
		reason = "win" if victory else "defeat"
	if total_damage <= 0:
		active_attempts.erase(attempt_id)
		state_data["active_attempts"] = active_attempts
		var attempts_key := str(active_attempt.get("attempts_key", fixture.get("attempts_key", ""))).strip_edges()
		var attempts_per_reset := maxi(_safe_int(fixture.get("attempts_per_reset", fixture.get("max_attempts", 1)), 1), 1)
		if attempts_key != "":
			state_data[attempts_key] = clampi(_safe_int(state_data.get(attempts_key, 0), 0) + 1, 0, attempts_per_reset)
		var entry_cost := _as_dictionary(active_attempt.get("entry_cost", {}))
		var refunded := false
		var refund_result := {}
		if _safe_bool(entry_cost.get("spent", false)):
			var refund_resource := str(entry_cost.get("resource_id", "")).strip_edges()
			var refund_amount := maxi(_safe_int(entry_cost.get("amount", 0), 0), 0)
			if refund_resource != "" and refund_amount > 0:
				refund_result = refund_stamina(refund_resource, refund_amount, {"mode": normalized, "participation_key": participation_key, "reason": "zero_damage"})
				refunded = _safe_bool(refund_result.get("ok", false))
		player_profile["worldboss_raid_state"] = state_data
		save_game()
		player_profile_changed.emit()
		return {
			"committed": false,
			"attempt_id": attempt_id,
			"mode": normalized,
			"victory": false,
			"result_reason": "zero_damage",
			"total_damage": 0,
			"total_block": total_block,
			"participation_key": participation_key,
			"attempt_refunded": attempts_key != "",
			"entry_cost_refunded": refunded,
			"refund_result": refund_result,
			"status": "zero_damage_refunded",
		}
	var result := {
		"committed": true,
		"attempt_id": attempt_id,
		"mode": normalized,
		"victory": victory,
		"result_reason": reason,
		"total_damage": total_damage,
		"total_block": total_block,
		"seq": _safe_int(result_context.get("seq", meta.get("seq", 0)), 0),
		"last_endpoint": str(result_context.get("last_endpoint", "")),
		"last_payload": _as_dictionary(result_context.get("last_payload", {})).duplicate(true),
		"friend_code": friend_code,
		"helper_id": helper_id,
		"raid_key": raid_key,
		"season_id": season_id,
		"rotation_id": rotation_id,
		"participation_key": participation_key,
		"hp_before": maxi(_safe_int(result_context.get("hp_before", result_context.get("boss_hp_before", 0)), 0), 0),
		"hp_after": maxi(_safe_int(result_context.get("hp_after", result_context.get("boss_hp_after", 0)), 0), 0),
		"rank_before": maxi(_safe_int(result_context.get("rank_before", 0), 0), 0),
		"rank_after": maxi(_safe_int(result_context.get("rank_after", 0), 0), 0),
		"rank_delta": _safe_int(result_context.get("rank_delta", 0), 0),
		"attempts_remaining": maxi(_safe_int(result_context.get("attempts_remaining", state_data.get(str(fixture.get("attempts_key", "")), 0)), 0), 0),
		"phase_summary": _as_dictionary(result_context.get("phase_summary", result_context.get("phase", {}))).duplicate(true),
		"shield_summary": _as_dictionary(result_context.get("shield_summary", result_context.get("shield", {}))).duplicate(true),
		"chunk_summary": _as_dictionary(result_context.get("chunk_summary", result_context.get("chunk", {}))).duplicate(true),
		"helper_summary": _as_dictionary(result_context.get("helper_summary", result_context.get("helper", {}))).duplicate(true),
		"committed_unix": int(Time.get_unix_time_from_system()),
	}
	active_attempts.erase(attempt_id)
	state_data["active_attempts"] = active_attempts
	last_results[attempt_id] = result.duplicate(true)
	state_data["last_results"] = last_results
	var boss_state := _sanitize_worldboss_raid_boss_state(state_data.get("boss_state", {}))
	var boss_row := _as_dictionary(boss_state.get(normalized, {}))
	if boss_row.is_empty():
		boss_row = {
			"current_hp": maxi(_safe_int(fixture.get("hp", 0), 0), 0),
			"max_hp": maxi(_safe_int(fixture.get("max_hp", 1), 1), 1),
			"participants": maxi(_safe_int(fixture.get("join_players", 0), 0), 0),
			"player_contribution": maxi(_safe_int(fixture.get("damage", 0), 0), 0),
			"player_block": maxi(_safe_int(fixture.get("block", 0), 0), 0),
			"last_attack_unix": 0,
		}
	boss_row["current_hp"] = maxi(_safe_int(boss_row.get("current_hp", fixture.get("hp", 0)), 0) - total_damage, 0)
	boss_row["max_hp"] = maxi(_safe_int(boss_row.get("max_hp", fixture.get("max_hp", 1)), 1), 1)
	boss_row["participants"] = maxi(_safe_int(boss_row.get("participants", fixture.get("join_players", 0)), 0), 0) + 1
	boss_row["player_contribution"] = maxi(_safe_int(boss_row.get("player_contribution", 0), 0), 0) + total_damage
	boss_row["player_block"] = maxi(_safe_int(boss_row.get("player_block", 0), 0), 0) + total_block
	boss_row["last_attack_unix"] = int(Time.get_unix_time_from_system())
	boss_state[normalized] = boss_row
	state_data["boss_state"] = boss_state
	var participation_boss_state := _sanitize_worldboss_raid_participation_boss_state(state_data.get("participation_boss_state", {}))
	var keyed_boss_row := boss_row.duplicate(true)
	keyed_boss_row["participation_key"] = participation_key
	keyed_boss_row["mode"] = normalized
	keyed_boss_row["boss_defeated"] = _safe_int(keyed_boss_row.get("current_hp", 0), 0) <= 0
	keyed_boss_row["raid_key"] = raid_key
	keyed_boss_row["friend_code"] = friend_code
	keyed_boss_row["helper_id"] = helper_id
	keyed_boss_row["season_id"] = season_id
	keyed_boss_row["rotation_id"] = rotation_id
	participation_boss_state[participation_key] = keyed_boss_row
	state_data["participation_boss_state"] = participation_boss_state
	var reward_claims := _as_dictionary(state_data.get("reward_claims", {})).duplicate(true)
	var claim_row := _as_dictionary(reward_claims.get(normalized, {}))
	claim_row["ready"] = true
	claim_row["claimed"] = _safe_bool(claim_row.get("claimed", false))
	claim_row["updated_unix"] = int(Time.get_unix_time_from_system())
	reward_claims[normalized] = claim_row
	state_data["reward_claims"] = reward_claims
	var participation_claims := _sanitize_worldboss_raid_participation_claims(state_data.get("participation_claims", {}))
	var keyed_claim_row := _as_dictionary(participation_claims.get(participation_key, {}))
	keyed_claim_row["participation_key"] = participation_key
	keyed_claim_row["mode"] = normalized
	keyed_claim_row["ready"] = true
	keyed_claim_row["claimed"] = _safe_bool(keyed_claim_row.get("claimed", false))
	keyed_claim_row["claim_version"] = 1
	keyed_claim_row["damage"] = total_damage
	keyed_claim_row["total_damage"] = maxi(_safe_int(keyed_boss_row.get("player_contribution", total_damage), total_damage), total_damage)
	keyed_claim_row["total_block"] = maxi(_safe_int(keyed_boss_row.get("player_block", total_block), total_block), total_block)
	keyed_claim_row["boss_defeated"] = _safe_bool(keyed_boss_row.get("boss_defeated", false))
	var result_rank := maxi(_safe_int(result.get("rank_after", 0), 0), _safe_int(result_context.get("rank", 0), 0))
	if result_rank > 0:
		var previous_rank := maxi(_safe_int(keyed_claim_row.get("best_rank", 0), 0), 0)
		keyed_claim_row["best_rank"] = result_rank if previous_rank <= 0 else mini(previous_rank, result_rank)
	keyed_claim_row["updated_unix"] = int(Time.get_unix_time_from_system())
	participation_claims[participation_key] = keyed_claim_row
	state_data["participation_claims"] = participation_claims
	var result_history := _sanitize_worldboss_raid_result_history(state_data.get("result_history", []))
	result_history.push_front({
		"result_id": attempt_id,
		"mode": normalized,
		"participation_key": participation_key,
		"label": "%s %s" % [normalized.capitalize(), reason.capitalize()],
		"damage": total_damage,
		"block": total_block,
		"outcome": reason,
		"friend_code": friend_code,
		"helper_id": helper_id,
		"raid_key": raid_key,
		"season_id": season_id,
		"rotation_id": rotation_id,
		"rank_delta": _safe_int(result.get("rank_delta", 0), 0),
		"committed_unix": int(Time.get_unix_time_from_system()),
	})
	state_data["result_history"] = _sanitize_worldboss_raid_result_history(result_history)
	var totals := _sanitize_worldboss_raid_totals(state_data.get("totals", {}))
	totals["%s_attacks" % normalized] = maxi(_safe_int(totals.get("%s_attacks" % normalized, 0), 0), 0) + 1
	if victory:
		totals["%s_wins" % normalized] = maxi(_safe_int(totals.get("%s_wins" % normalized, 0), 0), 0) + 1
	if total_damage > 0:
		totals["%s_damage" % normalized] = maxi(_safe_int(totals.get("%s_damage" % normalized, 0), 0), 0) + total_damage
	if normalized == "worldboss" and total_block > 0:
		totals["worldboss_block"] = maxi(_safe_int(totals.get("worldboss_block", 0), 0), 0) + total_block
	state_data["totals"] = totals
	player_profile["worldboss_raid_state"] = state_data
	_increment_activity_total("%s_attack" % normalized, 1)
	if total_damage > 0:
		_increment_activity_total("%s_damage" % normalized, total_damage)
	if normalized == "worldboss" and total_block > 0:
		_increment_activity_total("worldboss_block", total_block)
	save_game()
	player_profile_changed.emit()
	return result


func _worldboss_raid_reward_rows_for_claim(mode_id: String, state_data: Dictionary = {}, participation_key: String = "", claim_row: Dictionary = {}) -> Array:
	var mode_data := _worldboss_raid_catalog_mode(mode_id)
	var tier := _worldboss_raid_reward_tier_for_claim(mode_id, state_data, participation_key, claim_row)
	var preview := _as_dictionary(mode_data.get("reward_previews", {}))
	var rows: Array = []
	var source := "worldboss_raid_%s_%s_claim" % [mode_id, str(tier.get("id", "fixture")).strip_edges()]
	if not tier.is_empty():
		var tier_items: Array = tier.get("items", []) if tier.get("items", []) is Array else []
		for item_variant: Variant in tier_items:
			var item := _as_dictionary(item_variant)
			var reward_row := _worldboss_raid_reward_item_to_grant_row(item, source)
			if not reward_row.is_empty():
				rows.append(reward_row)
	if rows.is_empty():
		source = "worldboss_raid_%s_fixture_claim" % mode_id
		var preview_rows: Array = preview.get("preview_rows", []) if preview.get("preview_rows", []) is Array else []
		for row_variant: Variant in preview_rows:
			var row := _as_dictionary(row_variant)
			var items: Array = row.get("items", []) if row.get("items", []) is Array else []
			for item_variant: Variant in items:
				var item := _as_dictionary(item_variant)
				var reward_row := _worldboss_raid_reward_item_to_grant_row(item, source)
				if not reward_row.is_empty():
					rows.append(reward_row)
	if rows.is_empty():
		var fixture := _worldboss_raid_fixture(mode_id)
		rows.append({"grant_kind": "profile_counter", "profile_key": "gold", "amount": maxi(_safe_int(fixture.get("reward_gold", 1), 1), 1), "label": "Gold", "source": source})
	return rows


func _worldboss_raid_reward_tier_for_claim(mode_id: String, state_data: Dictionary, participation_key: String, claim_row: Dictionary) -> Dictionary:
	var mode_data := _worldboss_raid_catalog_mode(mode_id)
	var tiers: Array = mode_data.get("reward_tiers", []) if mode_data.get("reward_tiers", []) is Array else []
	if tiers.is_empty():
		return {}
	var context := _worldboss_raid_claim_reward_context(state_data, participation_key, claim_row)
	for tier_variant: Variant in tiers:
		var tier := _as_dictionary(tier_variant)
		if tier.is_empty():
			continue
		if _worldboss_raid_reward_tier_matches(tier, context):
			return tier.duplicate(true)
	return {}


func _worldboss_raid_claim_reward_context(state_data: Dictionary, participation_key: String, claim_row: Dictionary) -> Dictionary:
	var participation_boss_state := _sanitize_worldboss_raid_participation_boss_state(state_data.get("participation_boss_state", {}))
	var boss_row := _as_dictionary(participation_boss_state.get(participation_key, {}))
	var damage := maxi(_safe_int(claim_row.get("total_damage", claim_row.get("damage", 0)), 0), 0)
	damage = maxi(damage, _safe_int(boss_row.get("player_contribution", 0), 0))
	var best_rank := maxi(_safe_int(claim_row.get("best_rank", claim_row.get("rank_after", claim_row.get("rank", 0))), 0), 0)
	var boss_defeated := _safe_bool(claim_row.get("boss_defeated", false)) or _safe_bool(boss_row.get("boss_defeated", false)) or _safe_int(boss_row.get("current_hp", 1), 1) <= 0
	if best_rank <= 0 or damage <= 0:
		var last_results := _as_dictionary(state_data.get("last_results", {}))
		for result_variant: Variant in last_results.values():
			var result := _as_dictionary(result_variant)
			if str(result.get("participation_key", "")).strip_edges() != participation_key:
				continue
			if best_rank <= 0:
				best_rank = maxi(_safe_int(result.get("rank_after", result.get("rank", 0)), 0), 0)
			damage = maxi(damage, _safe_int(result.get("total_damage", 0), 0))
	return {
		"damage": damage,
		"best_rank": best_rank,
		"boss_defeated": boss_defeated,
	}


func _worldboss_raid_reward_tier_matches(tier: Dictionary, context: Dictionary) -> bool:
	var best_rank := maxi(_safe_int(context.get("best_rank", 0), 0), 0)
	var rank_min := maxi(_safe_int(tier.get("rank_min", 0), 0), 0)
	var rank_max := maxi(_safe_int(tier.get("rank_max", 0), 0), 0)
	if rank_min > 0 or rank_max > 0:
		if best_rank <= 0:
			return false
		if rank_min > 0 and best_rank < rank_min:
			return false
		if rank_max > 0 and best_rank > rank_max:
			return false
	var damage := maxi(_safe_int(context.get("damage", 0), 0), 0)
	var min_damage := maxi(_safe_int(tier.get("min_damage", 0), 0), 0)
	if min_damage > 0 and damage < min_damage:
		return false
	var max_damage := maxi(_safe_int(tier.get("max_damage", 0), 0), 0)
	if max_damage > 0 and damage > max_damage:
		return false
	if _safe_bool(tier.get("requires_boss_defeated", false)) and not _safe_bool(context.get("boss_defeated", false)):
		return false
	return true


func _worldboss_raid_reward_tier_summary(tier: Dictionary) -> Dictionary:
	if tier.is_empty():
		return {}
	return {
		"id": str(tier.get("id", "")).strip_edges(),
		"label": str(tier.get("label", "Reward Tier")).strip_edges(),
		"rank_min": maxi(_safe_int(tier.get("rank_min", 0), 0), 0),
		"rank_max": maxi(_safe_int(tier.get("rank_max", 0), 0), 0),
		"min_damage": maxi(_safe_int(tier.get("min_damage", 0), 0), 0),
		"requires_boss_defeated": _safe_bool(tier.get("requires_boss_defeated", false)),
	}


func _worldboss_raid_reward_item_to_grant_row(item: Dictionary, source: String) -> Dictionary:
	var amount := maxi(_safe_int(item.get("amount", 0), 0), 0)
	if amount <= 0:
		return {}
	var kind := str(item.get("kind", "")).strip_edges().to_lower()
	var profile_key := kind
	var label := str(item.get("label", kind.capitalize())).strip_edges()
	match kind:
		"gold":
			profile_key = "gold"
			label = "Gold"
		"gem", "gems":
			profile_key = "gems"
			label = "Gems"
		"exp":
			profile_key = "exp"
			label = "EXP"
		"raid_medal":
			profile_key = "raid_medal"
			label = "Raid Medal"
		"friend_point":
			profile_key = "friend_point"
			label = "Friend Point"
		"summon_ticket":
			profile_key = "summon_ticket"
			label = "Summon Ticket"
		"card_pack":
			profile_key = "card_pack"
			if label == "":
				label = "Card Pack"
		"helper_refresh_token":
			profile_key = "helper_refresh_token"
			label = "Helper Refresh Token"
		"count_reward_progress":
			profile_key = "worldboss_raid_count_progress"
		"random_card", "sr_card", "ur_card", "card":
			var rarities: Array = item.get("rarities", []) if item.get("rarities", []) is Array else []
			if rarities.is_empty():
				match kind:
					"sr_card":
						rarities = ["SR"]
					"ur_card":
						rarities = ["UR"]
					_:
						rarities = ["R", "SR"]
			return {
				"grant_kind": "random_card",
				"amount": amount,
				"label": label if label != "" else "Card",
				"rarities": rarities,
				"source": source,
			}
	if profile_key == "":
		return {}
	return {
		"grant_kind": "profile_counter",
		"profile_key": profile_key,
		"amount": amount,
		"label": label,
		"source": source,
	}


func claim_worldboss_raid_reward(mode_id: String, participation_key: String = "") -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	var normalized := _normalize_worldboss_raid_mode_id(mode_id)
	if normalized == "":
		return {"ok": false, "error": "unknown_mode", "body": "Unknown WorldBoss/Raid mode."}
	var state_data := _sanitize_worldboss_raid_state(player_profile.get("worldboss_raid_state", {}), get_local_daily_reset_stamp(_daily_profile_reset_hour()))
	var fixture := _worldboss_raid_fixture(normalized)
	var friend_row := _worldboss_raid_selected_friend_row(state_data, str(state_data.get("selected_friend_code", "")))
	var resolved_key := participation_key.strip_edges()
	if resolved_key == "":
		resolved_key = _worldboss_raid_participation_key(normalized, fixture, friend_row)
	var participation_claims := _sanitize_worldboss_raid_participation_claims(state_data.get("participation_claims", {}))
	var claim_row := _as_dictionary(participation_claims.get(resolved_key, {}))
	if _safe_bool(claim_row.get("claimed", false)):
		return {
			"ok": true,
			"duplicate": true,
			"already_claimed": true,
			"mode": normalized,
			"participation_key": resolved_key,
			"grants": [],
			"body": str(claim_row.get("reward_summary", "Already claimed.")),
		}
	var legacy_claim := _as_dictionary(_as_dictionary(state_data.get("reward_claims", {})).get(normalized, {}))
	var reward_ready := _safe_bool(claim_row.get("ready", false)) or _safe_bool(legacy_claim.get("ready", false)) or _worldboss_raid_has_keyed_participation(state_data, resolved_key)
	if not reward_ready:
		return {"ok": false, "error": "not_ready", "mode": normalized, "participation_key": resolved_key, "body": "No reward is ready for this participation key."}
	var selected_tier := _worldboss_raid_reward_tier_for_claim(normalized, state_data, resolved_key, claim_row)
	var selected_tier_summary := _worldboss_raid_reward_tier_summary(selected_tier)
	var granted_rewards := _apply_reward_rows(_worldboss_raid_reward_rows_for_claim(normalized, state_data, resolved_key, claim_row))
	var summary := _reward_grant_summary(granted_rewards)
	if summary == "":
		summary = "Reward claimed."
	var social_board_changed := false
	if normalized == "bossraid":
		var social_state := _mutable_social_friends_state()
		var helper_name := str(friend_row.get("name", friend_row.get("helper_name", "Social helper"))).strip_edges()
		if helper_name == "":
			helper_name = "Social helper"
		social_board_changed = _append_social_board_message(social_state, "bossraid_reward:%s" % resolved_key, {
			"type": "BOARD_MSG_TYPE_BOSSRAID_REWARD",
			"title": "BossRaid helper reward",
			"msg": "%s helped with BossRaid. Reward claimed: %s." % [helper_name, summary],
			"read": false,
			"frCode": str(friend_row.get("friend_code", "")),
			"nick": helper_name,
			"leaderCard": _safe_int(friend_row.get("helper_card_id", 0), 0),
			"date": "today",
			"gift_claimable": false,
		})
		if social_board_changed:
			player_profile["social_friends_state"] = _sanitize_social_friends_state(social_state, _social_current_reset_stamp())
	claim_row["participation_key"] = resolved_key
	claim_row["mode"] = normalized
	claim_row["ready"] = false
	claim_row["claimed"] = true
	claim_row["claim_version"] = 1
	claim_row["claimed_unix"] = int(Time.get_unix_time_from_system())
	claim_row["updated_unix"] = int(Time.get_unix_time_from_system())
	claim_row["reward_summary"] = summary
	claim_row["grant_count"] = granted_rewards.size()
	claim_row["reward_tier"] = selected_tier_summary
	participation_claims[resolved_key] = claim_row
	state_data["participation_claims"] = participation_claims
	var reward_claims := _as_dictionary(state_data.get("reward_claims", {})).duplicate(true)
	var mode_claim := _as_dictionary(reward_claims.get(normalized, {}))
	mode_claim["ready"] = false
	mode_claim["claimed"] = true
	mode_claim["claim_version"] = 1
	mode_claim["claimed_unix"] = int(Time.get_unix_time_from_system())
	mode_claim["updated_unix"] = int(Time.get_unix_time_from_system())
	mode_claim["reward_summary"] = summary
	mode_claim["grant_count"] = granted_rewards.size()
	mode_claim["reward_tier"] = selected_tier_summary
	reward_claims[normalized] = mode_claim
	state_data["reward_claims"] = reward_claims
	player_profile["worldboss_raid_state"] = state_data
	save_game()
	player_profile_changed.emit()
	if social_board_changed:
		social_state_changed.emit()
	return {
		"ok": true,
		"claimed": true,
		"mode": normalized,
		"participation_key": resolved_key,
		"grants": granted_rewards,
		"reward_tier": selected_tier_summary,
		"body": summary,
		"snapshot": get_worldboss_raid_snapshot(),
	}


func claim_worldboss_reward(participation_key: String = "") -> Dictionary:
	return claim_worldboss_raid_reward("worldboss", participation_key)


func claim_raid_reward(raid_key: String = "") -> Dictionary:
	var participation_key := "raid:%s" % raid_key.strip_edges() if raid_key.strip_edges() != "" else ""
	return claim_worldboss_raid_reward("raid", participation_key)


func claim_bossraid_reward(friend_code: String = "", helper_id: String = "") -> Dictionary:
	var participation_key := ""
	if friend_code.strip_edges() != "" or helper_id.strip_edges() != "":
		var clean_friend := friend_code.strip_edges()
		var clean_helper := helper_id.strip_edges()
		if clean_helper == "":
			clean_helper = _worldboss_raid_slug(clean_friend, "friend_helper")
		participation_key = "bossraid:%s:%s" % [clean_friend, clean_helper]
	return claim_worldboss_raid_reward("bossraid", participation_key)


func get_hellboss_snapshot() -> Dictionary:
	var state := _sanitize_hellboss_state(player_profile.get("hellboss_state", {}))
	player_profile["hellboss_state"] = state
	var active := _as_dictionary(state.get("active", {}))
	var now_unix := int(Time.get_unix_time_from_system())
	var active_available := not active.is_empty() and not _safe_bool(active.get("defeated", false)) and (_safe_int(active.get("expires_unix", 0), 0) <= 0 or _safe_int(active.get("expires_unix", 0), 0) > now_unix)
	state["active_available"] = active_available
	state["seconds_until_expire"] = maxi(_safe_int(active.get("expires_unix", 0), 0) - now_unix, 0) if active_available else 0
	state["catalog_truth_boundary"] = str(_hellboss_encounter_catalog().get("truth_boundary", "local Hellboss scaling"))
	return state.duplicate(true)


func debug_force_hellboss_spawn_after_mission(stage_id: String = "debug_stage", boss_id: int = 0) -> Dictionary:
	return record_hellboss_mission_clear(stage_id, true, boss_id)


func record_hellboss_mission_clear(stage_id: String = "", force_spawn: bool = false, boss_id: int = 0) -> Dictionary:
	var result := _record_hellboss_mission_clear_internal(stage_id, force_spawn, boss_id)
	if _safe_bool(result.get("state_changed", false)):
		save_game()
		player_profile_changed.emit()
	return result


func _record_hellboss_mission_clear_internal(stage_id: String = "", force_spawn: bool = false, boss_id: int = 0) -> Dictionary:
	var state := _sanitize_hellboss_state(player_profile.get("hellboss_state", {}))
	var active := _as_dictionary(state.get("active", {}))
	var now_unix := int(Time.get_unix_time_from_system())
	if not active.is_empty() and not _safe_bool(active.get("defeated", false)):
		var expires_unix := _safe_int(active.get("expires_unix", 0), 0)
		if expires_unix <= 0 or expires_unix > now_unix:
			player_profile["hellboss_state"] = state
			return {"ok": true, "spawned": false, "reason": "active_encounter_exists", "active": active.duplicate(true), "state_changed": false}
		active["expired"] = true
		state["active"] = {}
	var spawn_config := _hellboss_spawn_config()
	var chance := clampf(float(spawn_config.get("forced_chance" if force_spawn else "default_chance", 0.18)), 0.0, 1.0)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var roll := 0.0 if force_spawn else rng.randf()
	if roll > chance:
		player_profile["hellboss_state"] = state
		return {"ok": true, "spawned": false, "reason": "roll_missed", "roll": roll, "chance": chance, "state_changed": not active.is_empty()}
	var next_level := maxi(_safe_int(state.get("next_level", 1), 1), 1)
	var resolved_boss_id := _hellboss_resolve_boss_id(boss_id, next_level)
	var stats := _hellboss_scaled_stats(next_level, resolved_boss_id)
	var expires_seconds := maxi(_safe_int(spawn_config.get("expires_seconds", 86400), 86400), 60)
	var encounter := {
		"instance_id": _hellboss_new_instance_id(next_level),
		"boss_id": _safe_int(stats.get("boss_id", resolved_boss_id), resolved_boss_id),
		"name": str(stats.get("name", "Hellboss")).strip_edges(),
		"level": next_level,
		"max_hp": maxi(_safe_int(stats.get("max_hp", 1), 1), 1),
		"current_hp": maxi(_safe_int(stats.get("max_hp", 1), 1), 1),
		"attack": maxi(_safe_int(stats.get("attack", 1), 1), 1),
		"texture_path": str(stats.get("texture_path", "")).strip_edges(),
		"owner_friend_code": str(player_profile.get("friend_code", "")).strip_edges(),
		"spawned_after_stage_id": stage_id.strip_edges(),
		"spawned_unix": now_unix,
		"expires_unix": now_unix + expires_seconds,
		"owner_damage": 0,
		"helper_contributions": {},
		"defeated": false,
	}
	state["active"] = encounter
	player_profile["hellboss_state"] = state
	return {"ok": true, "spawned": true, "active": encounter.duplicate(true), "chance": chance, "roll": roll, "state_changed": true}


func _hellboss_resolve_boss_id(requested_boss_id: int, level: int) -> int:
	if requested_boss_id > 0:
		return requested_boss_id
	var rows := _hellboss_catalog_boss_rows()
	if rows.is_empty():
		return 1
	var index := wrapi(maxi(level, 1) - 1, 0, rows.size())
	return maxi(_safe_int(_as_dictionary(rows[index]).get("id", 1), 1), 1)


func _hellboss_new_instance_id(level: int) -> String:
	return "hellboss_%d_%d_%d" % [maxi(level, 1), int(Time.get_unix_time_from_system()), Time.get_ticks_msec()]


func _hellboss_reward_rows(row_key: String) -> Array:
	var rows: Array = _hellboss_encounter_catalog().get(row_key, []) if _hellboss_encounter_catalog().get(row_key, []) is Array else []
	return rows.duplicate(true)


func commit_hellboss_attack(instance_id: String, damage: int, attacker_label: String = "owner") -> Dictionary:
	var state := _sanitize_hellboss_state(player_profile.get("hellboss_state", {}))
	var active := _as_dictionary(state.get("active", {})).duplicate(true)
	var clean_instance := instance_id.strip_edges()
	if active.is_empty() or str(active.get("instance_id", "")).strip_edges() != clean_instance:
		return {"ok": false, "error": "missing_active_hellboss", "instance_id": clean_instance}
	if _safe_bool(active.get("defeated", false)):
		return {"ok": true, "duplicate": true, "already_defeated": true, "active": active.duplicate(true)}
	var dealt := maxi(damage, 0)
	if dealt <= 0:
		return {"ok": false, "error": "zero_damage", "instance_id": clean_instance}
	var before_hp := maxi(_safe_int(active.get("current_hp", 0), 0), 0)
	active["current_hp"] = maxi(before_hp - dealt, 0)
	active["owner_damage"] = maxi(_safe_int(active.get("owner_damage", 0), 0), 0) + dealt
	var owner_grants: Array = []
	if _safe_int(active.get("current_hp", 0), 0) <= 0:
		owner_grants = _finalize_hellboss_defeat(state, active)
	else:
		state["active"] = active
	player_profile["hellboss_state"] = state
	save_game()
	player_profile_changed.emit()
	return {
		"ok": true,
		"attacker": attacker_label,
		"instance_id": clean_instance,
		"damage": dealt,
		"hp_before": before_hp,
		"hp_after": _safe_int(active.get("current_hp", 0), 0),
		"defeated": _safe_bool(active.get("defeated", false)),
		"owner_grants": owner_grants,
		"snapshot": get_hellboss_snapshot(),
	}


func friend_help_hellboss(friend_code: String, damage: int, helper_name: String = "") -> Dictionary:
	var clean_friend := friend_code.strip_edges()
	if clean_friend == "":
		return {"ok": false, "error": "missing_friend_code"}
	var state := _sanitize_hellboss_state(player_profile.get("hellboss_state", {}))
	var active := _as_dictionary(state.get("active", {})).duplicate(true)
	if active.is_empty():
		return {"ok": false, "error": "missing_active_hellboss"}
	if _safe_bool(active.get("defeated", false)):
		return {"ok": true, "duplicate": true, "already_defeated": true, "active": active.duplicate(true)}
	var contributions := _sanitize_hellboss_helper_contributions(active.get("helper_contributions", {}))
	if contributions.has(clean_friend):
		return {"ok": true, "duplicate": true, "already_helped": true, "friend_code": clean_friend, "active": active.duplicate(true)}
	var dealt := maxi(damage, 0)
	if dealt <= 0:
		return {"ok": false, "error": "zero_damage", "friend_code": clean_friend}
	var before_hp := maxi(_safe_int(active.get("current_hp", 0), 0), 0)
	contributions[clean_friend] = {
		"friend_code": clean_friend,
		"helper_name": helper_name.strip_edges() if helper_name.strip_edges() != "" else clean_friend,
		"damage": dealt,
		"attack_unix": int(Time.get_unix_time_from_system()),
	}
	active["helper_contributions"] = contributions
	active["current_hp"] = maxi(before_hp - dealt, 0)
	var helper_grants := _apply_reward_rows(_hellboss_reward_rows("helper_reward_rows"))
	var owner_grants: Array = []
	if _safe_int(active.get("current_hp", 0), 0) <= 0:
		owner_grants = _finalize_hellboss_defeat(state, active)
	else:
		state["active"] = active
	player_profile["hellboss_state"] = state
	var social_state := _mutable_social_friends_state()
	var helper_row := _as_dictionary(contributions.get(clean_friend, {}))
	var social_changed := _append_social_board_message(social_state, "hellboss_help:%s:%s" % [str(active.get("instance_id", "")), clean_friend], {
		"type": "BOARD_MSG_TYPE_HELLBOSS_HELP",
		"title": "Hellboss help",
		"msg": "%s helped attack %s for %s damage." % [str(helper_row.get("helper_name", clean_friend)), str(active.get("name", "Hellboss")), _format_number(dealt)],
		"read": false,
		"frCode": clean_friend,
		"nick": str(helper_row.get("helper_name", clean_friend)),
		"date": "today",
		"gift_claimable": false,
	})
	if social_changed:
		player_profile["social_friends_state"] = _sanitize_social_friends_state(social_state, _social_current_reset_stamp())
	save_game()
	player_profile_changed.emit()
	if social_changed:
		social_state_changed.emit()
	return {
		"ok": true,
		"friend_code": clean_friend,
		"damage": dealt,
		"hp_before": before_hp,
		"hp_after": _safe_int(active.get("current_hp", 0), 0),
		"defeated": _safe_bool(active.get("defeated", false)),
		"helper_grants": helper_grants,
		"owner_grants": owner_grants,
		"snapshot": get_hellboss_snapshot(),
	}


func _finalize_hellboss_defeat(state: Dictionary, active: Dictionary) -> Array:
	active["current_hp"] = 0
	active["defeated"] = true
	active["defeated_unix"] = int(Time.get_unix_time_from_system())
	var contributions := _sanitize_hellboss_helper_contributions(active.get("helper_contributions", {}))
	var helper_damage := 0
	for contribution_variant: Variant in contributions.values():
		helper_damage += maxi(_safe_int(_as_dictionary(contribution_variant).get("damage", 0), 0), 0)
	var history := _sanitize_hellboss_history(state.get("history", []))
	history.push_front({
		"instance_id": str(active.get("instance_id", "")),
		"boss_id": maxi(_safe_int(active.get("boss_id", 1), 1), 1),
		"name": str(active.get("name", "Hellboss")),
		"level": maxi(_safe_int(active.get("level", 1), 1), 1),
		"defeated_unix": _safe_int(active.get("defeated_unix", 0), 0),
		"owner_damage": maxi(_safe_int(active.get("owner_damage", 0), 0), 0),
		"helper_damage": helper_damage,
		"helper_count": contributions.size(),
		"spawned_after_stage_id": str(active.get("spawned_after_stage_id", "")),
	})
	state["active"] = active
	state["history"] = _sanitize_hellboss_history(history)
	state["defeated_count"] = maxi(_safe_int(state.get("defeated_count", 0), 0), 0) + 1
	state["next_level"] = maxi(_safe_int(state.get("next_level", 1), 1), maxi(_safe_int(active.get("level", 1), 1) + 1, 1))
	return _apply_reward_rows(_hellboss_reward_rows("owner_reward_rows"))


func build_hellboss_battle_config() -> Dictionary:
	var snapshot := get_hellboss_snapshot()
	var active := _as_dictionary(snapshot.get("active", {}))
	if active.is_empty() or not _safe_bool(snapshot.get("active_available", false)):
		return {}
	var enemy := {
		"name": str(active.get("name", "Hellboss")),
		"max_health": maxi(_safe_int(active.get("current_hp", active.get("max_hp", 1)), 1), 1),
		"raw_health": maxi(_safe_int(active.get("current_hp", active.get("max_hp", 1)), 1), 1),
		"damage": maxi(_safe_int(active.get("attack", 1), 1), 1),
		"raw_damage": maxi(_safe_int(active.get("attack", 1), 1), 1),
		"timer": 2,
		"timer_reset": 2,
		"texture_path": str(active.get("texture_path", "res://ref/sprites/hellboss_unit_001.png")),
		"visual_scale": 1.28,
		"hellboss": true,
		"boss_attack_profile": "hellboss",
		"level": maxi(_safe_int(active.get("level", 1), 1), 1),
	}
	return {
		"mode_tag": "hellboss",
		"background_path": "res://ref/sprites/puzzle_bg_14.png",
		"return_scene_path": "res://scenes/MainMenuIDAReconstruction.tscn",
		"hellboss": active.duplicate(true),
		"stages": [[enemy]],
		"reward_exp": maxi(120 + _safe_int(active.get("level", 1), 1) * 18, 1),
		"reward_gold": maxi(900 + _safe_int(active.get("level", 1), 1) * 120, 1),
	}


func _worldboss_raid_battle_framework_config(mode_id: String) -> Dictionary:
	match _normalize_worldboss_raid_mode_id(mode_id):
		"worldboss":
			return {
				"client_mode": "ScenePuzzle::gameMode == 3",
				"damage_counter": "WorldBossResult+8 / dword_751928",
				"block_counter": "WorldBossResult+4",
				"turn_endpoint": "/tmxhswmm11/tmxhsworldboss/worldboss_turnover",
				"end_endpoint": "/tmxhswmm11/tmxhsworldboss/worldboss_attack_end",
			}
		"raid":
			return {
				"client_mode": "ScenePuzzle::gameMode == 1",
				"raid_first_attack": true,
				"turn_endpoint": "/tmxhswmm11/tmxhsraid/raid_turnover",
				"first_attack_endpoint": "/tmxhswmm11/tmxhsraid/raid_firstattack",
				"first_attack_end_endpoint": "/tmxhswmm11/tmxhsraid/raid_firstattackend",
				"damage_log_model": "RaidDamageListModel::parse",
			}
		"bossraid":
			return {
				"client_mode": "ScenePuzzle::gameMode == 7 after QuestInfoModel stage type 4",
				"entry_endpoint": "/tmxhswmm11/tmxhsquest/questNew_attack",
				"friend_param": "goanftlfgdj_frCode",
				"friend_dialog": "ScenePuzzle::friendDialog",
				"boss_attack": "ScenePuzzle::attackDemon",
			}
	return {}


func is_quest_stage_cleared(stage_id: String) -> bool:
	if stage_id.is_empty():
		return false
	return _quest_cleared_stage_ids().has(stage_id)


func is_quest_stage_perfect(stage_id: String) -> bool:
	if stage_id.is_empty():
		return false
	return _quest_perfect_stage_ids().has(stage_id)


func is_quest_land_unlocked(land_id: String) -> bool:
	if is_testing_unlock_all_quest_enabled():
		return true
	var land_ids := _quest_land_ids_in_order()
	if land_ids.is_empty():
		return true
	var land_index := land_ids.find(land_id)
	if land_index == -1:
		return true
	if land_index == 0:
		return true
	return is_quest_land_completed(str(land_ids[land_index - 1]))


func is_quest_location_unlocked(land_id: String, location_number: int) -> bool:
	if is_testing_unlock_all_quest_enabled():
		return true
	var locations := QuestCampaignCatalogScript.get_locations_for_land(land_id)
	if locations.is_empty():
		return true
	if location_number <= 1:
		return is_quest_land_unlocked(land_id)
	return is_quest_location_completed(land_id, location_number - 1)


func is_quest_dungeon_unlocked(land_id: String, location_number: int, dungeon_index: int) -> bool:
	if is_testing_unlock_all_quest_enabled():
		return true
	if dungeon_index <= 0:
		return is_quest_location_unlocked(land_id, location_number)
	return is_quest_dungeon_completed(land_id, location_number, dungeon_index - 1)


func is_quest_stage_unlocked(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> bool:
	if is_testing_unlock_all_quest_enabled():
		return true
	if stage_number <= 1:
		return is_quest_dungeon_unlocked(land_id, location_number, dungeon_index)
	return is_quest_stage_cleared(_quest_stage_id(land_id, location_number, dungeon_index, stage_number - 1))


func is_quest_dungeon_completed(land_id: String, location_number: int, dungeon_index: int) -> bool:
	return is_quest_stage_cleared(_quest_stage_id(land_id, location_number, dungeon_index, QuestCampaignCatalogScript.boss_stage_number()))


func is_quest_location_completed(land_id: String, location_number: int) -> bool:
	var location := QuestCampaignCatalogScript.get_location(land_id, location_number)
	if location.is_empty():
		return false
	var dungeons: Array = location.get("dungeons", [])
	if dungeons.is_empty():
		return false
	return is_quest_dungeon_completed(land_id, location_number, dungeons.size() - 1)


func is_quest_land_completed(land_id: String) -> bool:
	var locations := QuestCampaignCatalogScript.get_locations_for_land(land_id)
	if locations.is_empty():
		return false
	var last_location: Dictionary = locations[locations.size() - 1]
	return is_quest_location_completed(land_id, int(last_location.get("number", locations.size())))


func _quest_stage_id_from_config(config: Dictionary) -> String:
	if config.is_empty():
		return ""
	var progression: Dictionary = _as_dictionary(config.get("progression", {}))
	if progression.is_empty():
		return ""
	var stage_id := str(progression.get("stage_id", "")).strip_edges()
	if not stage_id.is_empty():
		return stage_id
	return _quest_stage_id(
		str(progression.get("land_id", "")),
		int(progression.get("location_number", 0)),
		int(progression.get("dungeon_index", -1)),
		int(progression.get("stage_number", 0))
	)


func _record_quest_stage_clear_internal(stage_id: String) -> bool:
	var resolved_stage_id := stage_id.strip_edges()
	if resolved_stage_id.is_empty():
		return false
	var cleared_stage_ids := _quest_cleared_stage_ids()
	if cleared_stage_ids.has(resolved_stage_id):
		return false
	cleared_stage_ids.append(resolved_stage_id)
	quest_progress["cleared_stage_ids"] = cleared_stage_ids
	return true


func _record_quest_stage_perfect_internal(stage_id: String) -> bool:
	var resolved_stage_id := stage_id.strip_edges()
	if resolved_stage_id.is_empty():
		return false
	var perfect_stage_ids := _quest_perfect_stage_ids()
	if perfect_stage_ids.has(resolved_stage_id):
		return false
	perfect_stage_ids.append(resolved_stage_id)
	quest_progress["perfect_stage_ids"] = perfect_stage_ids
	return true


func record_quest_stage_clear(land_id: String, location_number: int, dungeon_index: int, stage_number: int, stage_id: String = "") -> bool:
	var resolved_stage_id := stage_id if not stage_id.is_empty() else _quest_stage_id(land_id, location_number, dungeon_index, stage_number)
	if not _record_quest_stage_clear_internal(resolved_stage_id):
		return false
	_record_hellboss_mission_clear_internal(resolved_stage_id, false)
	save_game()
	quest_progress_changed.emit()
	return true


func record_quest_stage_clear_from_config(config: Dictionary) -> bool:
	return record_quest_stage_clear("", 0, -1, 0, _quest_stage_id_from_config(config))


func would_record_quest_stage_clear_from_config(config: Dictionary) -> bool:
	var stage_id := _quest_stage_id_from_config(config)
	return not stage_id.is_empty() and not is_quest_stage_cleared(stage_id)


func record_quest_stage_perfect(land_id: String, location_number: int, dungeon_index: int, stage_number: int, stage_id: String = "") -> bool:
	var resolved_stage_id := stage_id if not stage_id.is_empty() else _quest_stage_id(land_id, location_number, dungeon_index, stage_number)
	if not _record_quest_stage_perfect_internal(resolved_stage_id):
		return false
	save_game()
	quest_progress_changed.emit()
	return true


func record_quest_stage_perfect_from_config(config: Dictionary) -> bool:
	return record_quest_stage_perfect("", 0, -1, 0, _quest_stage_id_from_config(config))


func get_quest_stage_reward_unlocks(stage_id: String) -> Dictionary:
	var clean_stage_id: String = stage_id.strip_edges()
	if clean_stage_id.is_empty():
		return {"revealed_slots": {}}
	var unlocks_by_stage: Dictionary = _quest_stage_reward_unlocks_by_stage()
	return _as_dictionary(unlocks_by_stage.get(clean_stage_id, {"revealed_slots": {}})).duplicate(true)


func _quest_stage_reward_unlocks_by_stage() -> Dictionary:
	var stored: Dictionary = _as_dictionary(quest_progress.get("stage_reward_unlocks", {}))
	return stored.duplicate(true)


func _quest_stage_reward_revealed_slots(stage_id: String) -> Dictionary:
	var stage_unlocks: Dictionary = get_quest_stage_reward_unlocks(stage_id)
	return _as_dictionary(stage_unlocks.get("revealed_slots", {})).duplicate(true)


func _store_stage_reward_unlock(stage_id: String, slot_id: String, reward: Dictionary) -> void:
	var clean_stage_id: String = stage_id.strip_edges()
	var clean_slot_id: String = slot_id.strip_edges()
	if clean_stage_id.is_empty() or clean_slot_id.is_empty() or reward.is_empty():
		return
	var unlocks_by_stage: Dictionary = _quest_stage_reward_unlocks_by_stage()
	var stage_unlocks: Dictionary = _as_dictionary(unlocks_by_stage.get(clean_stage_id, {})).duplicate(true)
	var revealed_slots: Dictionary = _as_dictionary(stage_unlocks.get("revealed_slots", {})).duplicate(true)
	revealed_slots[clean_slot_id] = reward.duplicate(true)
	stage_unlocks["revealed_slots"] = revealed_slots
	stage_unlocks["unlocked_count"] = revealed_slots.size()
	stage_unlocks["updated_at_unix"] = int(Time.get_unix_time_from_system())
	unlocks_by_stage[clean_stage_id] = stage_unlocks
	quest_progress["stage_reward_unlocks"] = unlocks_by_stage


func _quest_recent_stage_card_catalog_ids() -> Array:
	return _sanitize_recent_catalog_history(quest_progress.get("recent_stage_card_catalog_ids", []), STAGE_RECENT_CATALOG_HISTORY_LIMIT)


func _record_recent_stage_card_catalog_id(catalog_id: int) -> void:
	if catalog_id <= 0:
		return
	quest_progress["recent_stage_card_catalog_ids"] = _append_recent_catalog_history(
		_quest_recent_stage_card_catalog_ids(),
		catalog_id,
		STAGE_RECENT_CATALOG_HISTORY_LIMIT
	)


func has_seen_quest_story_event(event_id: String) -> bool:
	if event_id.is_empty():
		return false
	return _quest_story_seen_event_ids().has(event_id)


func mark_quest_story_event_seen(event_id: String) -> bool:
	if event_id.is_empty():
		return false
	var story_event_ids := _quest_story_seen_event_ids()
	if story_event_ids.has(event_id):
		return false
	story_event_ids.append(event_id)
	quest_progress["story_seen_event_ids"] = story_event_ids
	save_game()
	quest_progress_changed.emit()
	return true


func set_pending_quest_return_context(context: Dictionary) -> void:
	quest_progress["pending_return_context"] = context.duplicate(true)


func set_pending_quest_nav_context(context: Dictionary) -> void:
	quest_progress["pending_nav_context"] = context.duplicate(true)


func peek_pending_quest_return_context() -> Dictionary:
	return _as_dictionary(quest_progress.get("pending_return_context", {})).duplicate(true)


func peek_pending_quest_nav_context() -> Dictionary:
	return _as_dictionary(quest_progress.get("pending_nav_context", {})).duplicate(true)


func consume_pending_quest_nav_context() -> Dictionary:
	var context := peek_pending_quest_nav_context()
	quest_progress["pending_nav_context"] = {}
	return context


func consume_pending_quest_return_context() -> Dictionary:
	var context := peek_pending_quest_return_context()
	quest_progress["pending_return_context"] = {}
	return context


func set_pending_guild_return_context(context: Dictionary) -> void:
	pending_guild_return_context = context.duplicate(true)


func peek_pending_guild_return_context() -> Dictionary:
	return pending_guild_return_context.duplicate(true)


func consume_pending_guild_return_context() -> Dictionary:
	var context := peek_pending_guild_return_context()
	pending_guild_return_context.clear()
	return context


func set_pending_battle_config(config: Dictionary) -> void:
	pending_battle_config = config.duplicate(true)


func get_pending_battle_config() -> Dictionary:
	return pending_battle_config.duplicate(true)


func consume_pending_battle_config() -> Dictionary:
	var config := pending_battle_config.duplicate(true)
	pending_battle_config.clear()
	return config


func set_pending_menu_return_context(context: Dictionary) -> void:
	pending_menu_return_context = context.duplicate(true)


func peek_pending_menu_return_context() -> Dictionary:
	return pending_menu_return_context.duplicate(true)


func consume_pending_menu_return_context() -> Dictionary:
	var context := peek_pending_menu_return_context()
	pending_menu_return_context.clear()
	return context


func get_summon_snapshot() -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	_ensure_summon_snapshot_loaded()
	_ensure_summon_profile_state()
	var snapshot := summon_snapshot_data.duplicate(true)
	var raw_tabs := _as_dictionary(snapshot.get("tabs", {}))
	var decorated_tabs := {}
	for tab_key_variant in raw_tabs.keys():
		var tab_id := str(tab_key_variant)
		decorated_tabs[tab_id] = get_summon_tab_snapshot(tab_id)
	snapshot["tabs"] = decorated_tabs
	return snapshot


func get_summon_tab_snapshot(tab_id: String) -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	_ensure_summon_snapshot_loaded()
	_ensure_summon_profile_state()
	var tabs := _as_dictionary(summon_snapshot_data.get("tabs", {}))
	var requested_tab := _as_dictionary(tabs.get(tab_id, {}))
	if requested_tab.is_empty():
		requested_tab = _as_dictionary(tabs.get("card", {}))
		tab_id = "card"
	if requested_tab.is_empty():
		return {}
	var tab_snapshot := requested_tab.duplicate(true)
	tab_snapshot["id"] = tab_id
	var banner := _as_dictionary(tab_snapshot.get("banner", {}))
	var offers_variant: Variant = requested_tab.get("offers", [])
	var decorated_offers: Array = []
	if offers_variant is Array:
		for offer_variant in offers_variant:
			if offer_variant is not Dictionary:
				continue
			var offer_with_window := _inherit_offer_window_defaults(offer_variant as Dictionary, banner)
			var decorated_offer := _decorate_summon_offer_runtime(tab_id, offer_with_window)
			if _safe_bool(decorated_offer.get("hide_when_inactive", decorated_offer.get("hidden_when_inactive", false))) and not _safe_bool(decorated_offer.get("open", true)):
				continue
			decorated_offers.append(decorated_offer)
	tab_snapshot["offers"] = decorated_offers
	if not banner.is_empty():
		banner["timer_text"] = _offer_countdown_label(banner)
		tab_snapshot["banner"] = banner
	return tab_snapshot


func get_summon_offer(tab_id: String, offer_ref: Variant) -> Dictionary:
	var tab_snapshot := get_summon_tab_snapshot(tab_id)
	if tab_snapshot.is_empty():
		return {}
	var offers_variant: Variant = tab_snapshot.get("offers", [])
	if offers_variant is not Array:
		return {}
	var offers := offers_variant as Array
	if typeof(offer_ref) == TYPE_INT:
		var offer_index := int(offer_ref)
		if offer_index >= 0 and offer_index < offers.size() and offers[offer_index] is Dictionary:
			return (offers[offer_index] as Dictionary).duplicate(true)
	var target_id := str(offer_ref).strip_edges()
	for offer_variant in offers:
		if offer_variant is not Dictionary:
			continue
		var offer := offer_variant as Dictionary
		if str(offer.get("id", "")).strip_edges() == target_id:
			return offer.duplicate(true)
	return {}


func _is_card_summon_tab(tab_id: String) -> bool:
	return ["card", "gold", "utility", "standard", "premium"].has(tab_id.strip_edges().to_lower())


func perform_summon(tab_id: String, offer_ref: Variant, persist_immediately: bool = true) -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	_ensure_summon_snapshot_loaded()
	_ensure_summon_profile_state()
	var offer := get_summon_offer(tab_id, offer_ref)
	if offer.is_empty():
		return {}
	if not _safe_bool(offer.get("can_purchase", true)):
		return {
			"title": "SUMMON",
			"body": str(offer.get("locked_reason", "This summon offer is not available right now.")),
			"error": "locked",
		}
	var result = {}
	if _is_card_summon_tab(tab_id):
		result = _perform_card_summon_offer(offer)
	else:
		match tab_id:
			"item":
				result = _perform_item_summon_offer(offer)
			"special":
				result = _perform_special_summon_offer(offer)
			_:
				result = {}
	if result.is_empty():
		return {}
	var cards = result.get("granted_cards", [])
	var equipment = result.get("granted_equipment", [])
	var currencies = _as_dictionary(result.get("granted_currencies", {}))
	if (cards is Array and (cards as Array).is_empty()) and (equipment is Array and (equipment as Array).is_empty()) and currencies.is_empty():
		return {}
	var currency_key = str(offer.get("currency", "gems")).strip_edges()
	var cost = max(int(offer.get("effective_price", offer.get("price", 0))), 0)
	var banner_state_key := str(offer.get("state_key", _summon_offer_lookup_key(offer)))
	var banner_state = _get_summon_banner_state(banner_state_key)
	var free_daily_claimed := _safe_bool(offer.get("free_daily", false)) and _safe_bool(offer.get("free_available", false))
	if free_daily_claimed:
		banner_state["last_free_reset_stamp"] = get_local_daily_reset_stamp(_daily_profile_reset_hour())
	elif currency_key != "" and cost > 0:
		_subtract_profile_counter_bounded(currency_key, cost)
	banner_state["purchase_count"] = clampi(_safe_int(banner_state.get("purchase_count", 0), 0) + 1, 0, MAX_SUMMON_COUNTER_VALUE)
	_set_summon_banner_state(banner_state_key, banner_state)
	var summon_event_amount := 1
	if cards is Array and not (cards as Array).is_empty():
		summon_event_amount = (cards as Array).size()
	register_system_event("summon_%s" % tab_id, summon_event_amount)
	var summary = _summon_summary_from_result(tab_id, offer, result)
	for key_variant in summary.keys():
		result[key_variant] = summary[key_variant]
	result["cost"] = cost
	result["currency"] = currency_key
	result["free_daily_used"] = free_daily_claimed
	result["deferred_persistence"] = not persist_immediately
	result["deferred_equipment_changed"] = equipment is Array and not (equipment as Array).is_empty()
	if persist_immediately:
		save_game()
		player_profile_changed.emit()
		party_changed.emit()
		if _safe_bool(result.get("deferred_equipment_changed", false)):
			equipment_inventory_changed.emit()
	return result


func _ensure_summon_snapshot_loaded() -> void:
	if not summon_snapshot_data.is_empty():
		return
	summon_snapshot_data = _sanitize_summon_snapshot(_load_json_dictionary(SUMMON_SNAPSHOT_DATA_PATH))


func _ensure_card_drop_policies_loaded() -> void:
	if not card_drop_policy_data.is_empty():
		return
	card_drop_policy_data = CardDropPolicyScript.load_policy_data(CARD_DROP_POLICY_DATA_PATH)


func _card_drop_policy(policy_id: String) -> Dictionary:
	_ensure_card_drop_policies_loaded()
	return CardDropPolicyScript.policy_for_id(card_drop_policy_data, policy_id)


func _card_drop_policy_for_summon_offer(offer: Dictionary, use_free_daily: bool = false) -> Dictionary:
	return _card_drop_policy(CardDropPolicyScript.policy_id_for_summon_offer(offer, use_free_daily))


func _card_drop_policy_for_reward_row(row: Dictionary) -> Dictionary:
	return _card_drop_policy(CardDropPolicyScript.policy_id_for_reward_row(row))


func _sanitize_summon_snapshot(raw_data: Dictionary) -> Dictionary:
	if raw_data.is_empty():
		return {"tabs": {}}
	var snapshot = raw_data.duplicate(true)
	if snapshot.get("tabs", null) is not Dictionary:
		snapshot["tabs"] = {}
	var tabs = _as_dictionary(snapshot.get("tabs", {}))
	for tab_key_variant in tabs.keys():
		var tab_id = str(tab_key_variant)
		var tab = _as_dictionary(tabs.get(tab_id, {})).duplicate(true)
		var offers_variant: Variant = tab.get("offers", [])
		var sanitized_offers: Array = []
		if offers_variant is Array:
			for offer_variant in offers_variant:
				if offer_variant is Dictionary:
					sanitized_offers.append((offer_variant as Dictionary).duplicate(true))
		tab["offers"] = sanitized_offers
		tabs[tab_id] = tab
	snapshot["tabs"] = tabs
	return snapshot


func _ensure_summon_profile_state() -> void:
	player_profile["summon_banner_state"] = _sanitize_summon_banner_state_map(player_profile.get("summon_banner_state", {}))


func _sanitize_summon_banner_state_map(raw_value: Variant) -> Dictionary:
	var sanitized = {}
	if raw_value is Dictionary:
		for key_variant in (raw_value as Dictionary).keys():
			var key = str(key_variant).strip_edges()
			if key == "":
				continue
			sanitized[key] = _sanitize_single_summon_banner_state(_as_dictionary((raw_value as Dictionary).get(key_variant, {})))
	return sanitized


func _sanitize_single_summon_banner_state(raw_state: Dictionary) -> Dictionary:
	return {
		"paid_pity": clampi(_safe_int(raw_state.get("paid_pity", 0), 0), 0, MAX_SUMMON_COUNTER_VALUE),
		"featured_pity": clampi(_safe_int(raw_state.get("featured_pity", 0), 0), 0, MAX_SUMMON_COUNTER_VALUE),
		"purchase_count": clampi(_safe_int(raw_state.get("purchase_count", 0), 0), 0, MAX_SUMMON_COUNTER_VALUE),
		"last_free_reset_stamp": str(raw_state.get("last_free_reset_stamp", "")).strip_edges(),
		"recent_catalog_ids": _sanitize_recent_catalog_history(raw_state.get("recent_catalog_ids", []), SUMMON_RECENT_CATALOG_HISTORY_LIMIT),
	}


func _get_summon_banner_state(state_key: String) -> Dictionary:
	_ensure_summon_profile_state()
	var banner_map = _as_dictionary(player_profile.get("summon_banner_state", {}))
	return _sanitize_single_summon_banner_state(_as_dictionary(banner_map.get(state_key, {})))


func _set_summon_banner_state(state_key: String, state: Dictionary) -> void:
	if state_key.strip_edges() == "":
		return
	_ensure_summon_profile_state()
	var banner_map = _as_dictionary(player_profile.get("summon_banner_state", {})).duplicate(true)
	banner_map[state_key] = _sanitize_single_summon_banner_state(state)
	player_profile["summon_banner_state"] = banner_map


func _inherit_offer_window_defaults(offer: Dictionary, banner: Dictionary) -> Dictionary:
	var merged := offer.duplicate(true)
	if not _as_dictionary(merged.get("active_window", {})).is_empty():
		if str(merged.get("sale_label", "")).strip_edges() == "" and banner.has("sale_label"):
			merged["sale_label"] = banner.get("sale_label")
		return merged
	for key in ["sale_start_date", "open_start_date", "sale_end_date", "open_end_date", "sale_label"]:
		if str(merged.get(key, "")).strip_edges() == "" and banner.has(key):
			merged[key] = banner.get(key)
	return merged


func _offer_datetime_to_unix(datetime_text: String) -> int:
	var normalized := datetime_text.strip_edges()
	if normalized == "":
		return 0
	return int(Time.get_unix_time_from_datetime_string(normalized))


func _offer_window_info(offer: Dictionary) -> Dictionary:
	var active_window := _as_dictionary(offer.get("active_window", {}))
	if not active_window.is_empty():
		return _offer_active_window_info(active_window, offer)
	var start_time := _offer_datetime_to_unix(str(offer.get("sale_start_date", offer.get("open_start_date", ""))))
	var end_time := _offer_datetime_to_unix(str(offer.get("sale_end_date", offer.get("open_end_date", ""))))
	var now_unix := int(Time.get_unix_time_from_system())
	var started := start_time <= 0 or now_unix >= start_time
	var ended := end_time > 0 and now_unix >= end_time
	return {
		"now_unix": now_unix,
		"start_unix": start_time,
		"end_unix": end_time,
		"started": started,
		"ended": ended,
	}


func _offer_active_window_info(active_window: Dictionary, offer: Dictionary) -> Dictionary:
	var mode := str(active_window.get("mode", "local_month_day")).strip_edges().to_lower()
	var now_unix := int(Time.get_unix_time_from_system())
	match mode:
		"always":
			return {
				"now_unix": now_unix,
				"start_unix": 0,
				"end_unix": 0,
				"started": true,
				"ended": false,
				"seasonal_window": true,
				"window_active": true,
				"window_label": str(active_window.get("label", offer.get("sale_label", ""))).strip_edges(),
			}
		"never", "disabled", "off":
			return {
				"now_unix": now_unix,
				"start_unix": 0,
				"end_unix": 0,
				"started": false,
				"ended": false,
				"seasonal_window": true,
				"window_active": false,
				"window_label": str(active_window.get("label", offer.get("sale_label", ""))).strip_edges(),
			}
	var date_context := _summon_date_context()
	var active := _summon_month_day_window_is_active(active_window, date_context)
	return {
		"now_unix": now_unix,
		"start_unix": 0,
		"end_unix": 0,
		"started": active,
		"ended": false,
		"seasonal_window": true,
		"window_active": active,
		"window_label": str(active_window.get("label", offer.get("sale_label", ""))).strip_edges(),
	}


func _summon_month_day_window_is_active(window: Dictionary, now: Dictionary) -> bool:
	var start_month := clampi(_safe_int(window.get("start_month", 1), 1), 1, 12)
	var start_day := clampi(_safe_int(window.get("start_day", 1), 1), 1, 31)
	var end_month := clampi(_safe_int(window.get("end_month", start_month), start_month), 1, 12)
	var end_day := clampi(_safe_int(window.get("end_day", start_day), start_day), 1, 31)
	var current_key := clampi(_safe_int(now.get("month", 1), 1), 1, 12) * 100 + clampi(_safe_int(now.get("day", 1), 1), 1, 31)
	var start_key := start_month * 100 + start_day
	var end_key := end_month * 100 + end_day
	if start_key <= end_key:
		return current_key >= start_key and current_key <= end_key
	return current_key >= start_key or current_key <= end_key


func _summon_date_context() -> Dictionary:
	var now := Time.get_datetime_dict_from_system()
	if not has_meta("summon_date_override"):
		return now
	return _summon_date_from_override(get_meta("summon_date_override"), now)


func _summon_date_from_override(override: Variant, fallback: Dictionary) -> Dictionary:
	var result := fallback.duplicate(true)
	if override is Dictionary:
		var data := override as Dictionary
		if data.has("year"):
			result["year"] = _safe_int(data.get("year", result.get("year", 1970)), _safe_int(result.get("year", 1970), 1970))
		if data.has("month"):
			result["month"] = clampi(_safe_int(data.get("month", result.get("month", 1)), _safe_int(result.get("month", 1), 1)), 1, 12)
		if data.has("day"):
			result["day"] = clampi(_safe_int(data.get("day", result.get("day", 1)), _safe_int(result.get("day", 1), 1)), 1, 31)
		return result
	if override is Vector2:
		var date_vec := override as Vector2
		result["month"] = clampi(int(date_vec.x), 1, 12)
		result["day"] = clampi(int(date_vec.y), 1, 31)
		return result
	if override is Vector2i:
		var date_vec_i := override as Vector2i
		result["month"] = clampi(date_vec_i.x, 1, 12)
		result["day"] = clampi(date_vec_i.y, 1, 31)
		return result
	if typeof(override) == TYPE_INT or typeof(override) == TYPE_FLOAT:
		var date_key := int(override)
		result["month"] = clampi(int(date_key / 100.0), 1, 12)
		result["day"] = clampi(date_key % 100, 1, 31)
		return result
	if override is String:
		return _summon_date_from_string(str(override), result)
	return result


func _summon_date_from_string(text: String, fallback: Dictionary) -> Dictionary:
	var result := fallback.duplicate(true)
	var normalized := text.strip_edges().replace("/", "-").replace(".", "-").replace("_", "-")
	if normalized == "":
		return result
	var parts := normalized.split("-", false)
	if parts.size() >= 3:
		if str(parts[0]).length() == 4:
			result["year"] = _safe_int(parts[0], _safe_int(result.get("year", 1970), 1970))
			result["month"] = clampi(_safe_int(parts[1], _safe_int(result.get("month", 1), 1)), 1, 12)
			result["day"] = clampi(_safe_int(parts[2], _safe_int(result.get("day", 1), 1)), 1, 31)
		else:
			result["month"] = clampi(_safe_int(parts[0], _safe_int(result.get("month", 1), 1)), 1, 12)
			result["day"] = clampi(_safe_int(parts[1], _safe_int(result.get("day", 1), 1)), 1, 31)
	elif parts.size() == 2:
		result["month"] = clampi(_safe_int(parts[0], _safe_int(result.get("month", 1), 1)), 1, 12)
		result["day"] = clampi(_safe_int(parts[1], _safe_int(result.get("day", 1), 1)), 1, 31)
	else:
		var date_key := _safe_int(normalized, 0)
		if date_key > 0:
			result["month"] = clampi(int(date_key / 100.0), 1, 12)
			result["day"] = clampi(date_key % 100, 1, 31)
	return result


func _decorate_summon_offer_runtime(tab_id: String, raw_offer: Dictionary) -> Dictionary:
	var offer = raw_offer.duplicate(true)
	var state_key = _summon_offer_lookup_key(offer)
	var banner_state = _get_summon_banner_state(state_key)
	var purchase_limit = max(int(offer.get("purchase_count_per_account", 0)), 0)
	var purchase_count = max(int(banner_state.get("purchase_count", 0)), 0)
	var free_daily = _safe_bool(offer.get("free_daily", false))
	var free_reset_stamp = str(banner_state.get("last_free_reset_stamp", "")).strip_edges()
	var current_reset_stamp = get_local_daily_reset_stamp(_daily_profile_reset_hour())
	var free_available: bool = free_daily and free_reset_stamp != current_reset_stamp
	var price = max(int(offer.get("price", 0)), 0)
	var effective_price: int = 0 if free_available else price
	var currency_key = str(offer.get("currency", "gems")).strip_edges()
	var owned_currency: int = int(player_profile.get(currency_key, 0)) if currency_key != "" else 0
	var under_limit: bool = purchase_limit <= 0 or purchase_count < purchase_limit
	var cost_ready: bool = free_available or owned_currency >= effective_price
	var window_info := _offer_window_info(offer)
	var started: bool = _safe_bool(window_info.get("started", true))
	var ended: bool = _safe_bool(window_info.get("ended", false))
	var open_now := _safe_bool(offer.get("open", true)) and started and not ended
	offer["tab_id"] = tab_id
	offer["state_key"] = state_key
	offer["purchase_count"] = purchase_count
	offer["remaining_count"] = max(purchase_limit - purchase_count, 0) if purchase_limit > 0 else -1
	offer["free_available"] = free_available
	offer["effective_price"] = effective_price
	offer["open"] = open_now
	offer["window_info"] = window_info.duplicate(true)
	offer["timer_text"] = _offer_countdown_label(offer)
	offer["can_purchase"] = open_now and under_limit and cost_ready
	offer["locked_reason"] = ""
	if _safe_bool(window_info.get("seasonal_window", false)) and not open_now:
		var window_label := str(window_info.get("window_label", "")).strip_edges()
		offer["locked_reason"] = "This summon offer is only available during %s." % window_label if window_label != "" else "This summon offer is not available right now."
	elif not started:
		offer["locked_reason"] = "This summon offer is not open yet."
	elif ended:
		offer["locked_reason"] = "This summon offer has ended."
	elif not under_limit:
		offer["locked_reason"] = "Purchase limit reached."
	elif not cost_ready:
		offer["locked_reason"] = "Not enough %s." % currency_key.replace("_", " ")
	elif free_available:
		offer["buy_text"] = "FREE"
	return offer


func _summon_offer_lookup_key(offer: Dictionary) -> String:
	var explicit = str(offer.get("state_key", offer.get("id", ""))).strip_edges()
	if explicit != "":
		return explicit
	var tab_id = str(offer.get("tab_id", "")).strip_edges()
	var title = str(offer.get("title", "offer")).strip_edges().to_lower().replace(" ", "_")
	return "%s:%s" % [tab_id, title]


func _perform_card_summon_offer(offer: Dictionary) -> Dictionary:
	if _safe_bool(offer.get("exact_reward_offer", false)) and offer.get("reward_entries", []) is Array:
		return _apply_summon_reward_entries(offer.get("reward_entries", []))
	var rng = RandomNumberGenerator.new()
	rng.randomize()
	var draw_count = max(int(offer.get("draw_count", 1)), 1)
	var min_stars = max(int(offer.get("min_stars", 0)), 0)
	var guaranteed_min = str(offer.get("guaranteed_min_rarity", "")).strip_edges().to_upper()
	var state_key = str(offer.get("state_key", _summon_offer_lookup_key(offer)))
	var banner_state = _get_summon_banner_state(state_key)
	var use_free_daily := _safe_bool(offer.get("free_daily", false)) and _safe_bool(offer.get("free_available", false))
	var paid_pity_threshold = _summon_paid_pity_threshold(offer, use_free_daily)
	var featured_pity_threshold = _summon_featured_pity_threshold(offer, use_free_daily)
	var featured_ids = _sanitize_numeric_array(offer.get("featured_catalog_ids", []), 12, 0, 0)
	var starting_recent_catalog_ids := _sanitize_recent_catalog_history(banner_state.get("recent_catalog_ids", []), SUMMON_RECENT_CATALOG_HISTORY_LIMIT)
	var post_pull_recent_catalog_ids := starting_recent_catalog_ids.duplicate(true)
	var owned_catalog_counts := _owned_card_catalog_counts()
	var card_drop_policy := _card_drop_policy_for_summon_offer(offer, use_free_daily)
	var active_featured_rate := _summon_featured_rate_for_offer(offer, use_free_daily)
	var granted_cards: Array = []
	for draw_index in range(draw_count):
		var forced_pool := _forced_summon_pool_for_draw(offer, draw_index, draw_count)
		var selected_pool := _summon_roll_pool_id(offer, rng, forced_pool, use_free_daily)
		var rarity_weights := _summon_rarity_weights_for_pool(offer, selected_pool, use_free_daily)
		var minimum_rarity := ""
		if guaranteed_min != "" and draw_index == draw_count - 1:
			minimum_rarity = guaranteed_min
		if paid_pity_threshold > 0 and int(banner_state.get("paid_pity", 0)) + 1 >= paid_pity_threshold and _rarity_rank(minimum_rarity) < _rarity_rank("UR"):
			minimum_rarity = "UR"
		var target_rarity := _roll_weighted_rarity_label_for_minimum(rarity_weights, minimum_rarity, rng)
		var force_featured: bool = featured_pity_threshold > 0 and int(banner_state.get("featured_pity", 0)) + 1 >= featured_pity_threshold and not featured_ids.is_empty()
		var target_form := _roll_card_drop_form_bucket(card_drop_policy, rng)
		var selection_context := {
			"allowed_rarities": _positive_rarity_labels_from_weights(rarity_weights),
			"rarity_weights": rarity_weights.duplicate(true),
			"card_drop_policy_id": str(card_drop_policy.get("id", "")),
			"card_drop_policy": card_drop_policy.duplicate(true),
			"target_form": target_form,
			"summon_pool": selected_pool,
			"recent_catalog_ids": starting_recent_catalog_ids.duplicate(true),
			"recent_weight_scale": SUMMON_RECENT_CATALOG_WEIGHT_SCALE,
			"owned_catalog_counts": owned_catalog_counts,
			"apply_owned_copy_damping": _safe_bool(card_drop_policy.get("apply_owned_copy_damping", true)),
			"use_free_daily": use_free_daily,
			"featured_exact_override": _safe_bool(offer.get("featured_exact_override", false)),
		}
		var selected_card = _select_card_for_summon_roll(
			offer,
			target_rarity,
			min_stars,
			featured_ids,
			active_featured_rate,
			force_featured,
			rng,
			selected_pool,
			selection_context
		)
		if selected_card.is_empty():
			return {}
		var selected_catalog_id := int(selected_card.get("catalog_id", selected_card.get("id", -1)))
		if selected_catalog_id <= 0:
			return {}
		var granted = _grant_card_from_catalog_id_internal(selected_catalog_id)
		if granted.is_empty():
			return {}
		granted_cards.append(granted.duplicate(true))
		var granted_rarity = _card_reward_rarity_label(granted)
		var granted_catalog_id = int(granted.get("catalog_id", granted.get("id", -1)))
		post_pull_recent_catalog_ids = _append_recent_catalog_history(post_pull_recent_catalog_ids, granted_catalog_id, SUMMON_RECENT_CATALOG_HISTORY_LIMIT)
		if paid_pity_threshold > 0:
			banner_state["paid_pity"] = 0 if _rarity_rank(granted_rarity) >= _rarity_rank("UR") else clampi(_safe_int(banner_state.get("paid_pity", 0), 0) + 1, 0, MAX_SUMMON_COUNTER_VALUE)
		else:
			banner_state["paid_pity"] = 0
		if featured_pity_threshold > 0 and not featured_ids.is_empty():
			banner_state["featured_pity"] = 0 if featured_ids.has(granted_catalog_id) else clampi(_safe_int(banner_state.get("featured_pity", 0), 0) + 1, 0, MAX_SUMMON_COUNTER_VALUE)
		else:
			banner_state["featured_pity"] = 0
	banner_state["recent_catalog_ids"] = post_pull_recent_catalog_ids.duplicate(true)
	_set_summon_banner_state(state_key, banner_state)
	return {
		"granted_cards": granted_cards,
		"display_card": granted_cards[granted_cards.size() - 1].duplicate(true) if not granted_cards.is_empty() else {},
	}


func _perform_item_summon_offer(offer: Dictionary) -> Dictionary:
	return _apply_summon_reward_entries(offer.get("reward_entries", []))


func _perform_special_summon_offer(offer: Dictionary) -> Dictionary:
	return _apply_summon_reward_entries(offer.get("reward_entries", []))


func warm_summon_candidate_cache_for_tab(tab_id: String) -> void:
	var tab_snapshot := get_summon_tab_snapshot(tab_id)
	var offers_variant: Variant = tab_snapshot.get("offers", [])
	if offers_variant is not Array:
		return
	for offer_variant: Variant in offers_variant:
		if offer_variant is not Dictionary:
			continue
		var offer := offer_variant as Dictionary
		if not _safe_bool(offer.get("open", true)):
			continue
		_warm_summon_candidate_cache_for_offer(offer)


func _warm_summon_candidate_cache_for_offer(offer: Dictionary) -> void:
	var pools: Array[String] = []
	for pool_weights in [_as_dictionary(offer.get("pool_weights", {})), _as_dictionary(offer.get("free_daily_pool_weights", {}))]:
		for pool_key_variant: Variant in pool_weights.keys():
			var pool_id := _normalize_summon_pool_id(str(pool_key_variant))
			if pool_id != "" and not pools.has(pool_id):
				pools.append(pool_id)
	var explicit_pool := _normalize_summon_pool_id(str(offer.get("card_pool", "")))
	if explicit_pool != "" and not pools.has(explicit_pool):
		pools.append(explicit_pool)
	if pools.is_empty():
		pools.append("")
	var min_stars: int = max(int(offer.get("min_stars", 0)), 0)
	for pool_id in pools:
		for rarity_weights in [_summon_rarity_weights_for_pool(offer, pool_id), _summon_rarity_weights_for_pool(offer, pool_id, true)]:
			for rarity_variant: Variant in rarity_weights.keys():
				var rarity := str(rarity_variant).strip_edges().to_upper()
				if rarity != "":
					_reward_card_candidates_for_pool([rarity], min_stars, pool_id)
		var guaranteed := str(offer.get("guaranteed_min_rarity", "")).strip_edges().to_upper()
		if guaranteed != "":
			_reward_card_candidates_for_pool([guaranteed], min_stars, pool_id)


func _apply_summon_reward_entries(entries_variant: Variant) -> Dictionary:
	if entries_variant is not Array:
		return {}
	var result = {
		"granted_cards": [],
		"granted_equipment": [],
		"granted_currencies": {},
		"reward_log": [],
		"display_card": {},
	}
	var rng = RandomNumberGenerator.new()
	rng.randomize()
	for entry_variant in entries_variant:
		if entry_variant is not Dictionary:
			continue
		var entry := entry_variant as Dictionary
		var kind: String = str(entry.get("kind", "currency")).strip_edges().to_lower()
		var count: int = max(int(entry.get("count", 1)), 1)
		match kind:
			"currency":
				var profile_key: String = str(entry.get("profile_key", "")).strip_edges()
				var amount: int = max(int(entry.get("amount", 0)), 0)
				var total_amount: int = amount * count
				if profile_key == "" or total_amount <= 0:
					continue
				_grant_currency_profile_key_internal(profile_key, total_amount)
				var currency_totals = _as_dictionary(result.get("granted_currencies", {}))
				currency_totals[profile_key] = int(currency_totals.get(profile_key, 0)) + total_amount
				result["granted_currencies"] = currency_totals
				(result["reward_log"] as Array).append("%s +%d" % [_summon_reward_profile_label(profile_key, entry), total_amount])
			"equipment_random":
				for _i in range(count):
					var granted_equipment = _grant_random_equipment_reward_internal(entry)
					if granted_equipment.is_empty():
						continue
					(result["granted_equipment"] as Array).append(granted_equipment.duplicate(true))
					var item_manifest = _as_dictionary(granted_equipment.get("item", {}))
					var item_name = str(item_manifest.get("name", entry.get("label", "Equipment"))).strip_edges()
					(result["reward_log"] as Array).append(item_name)
			"equipment_exact":
				var item_id = int(entry.get("item_id", 0))
				if item_id <= 0:
					continue
				var granted_items = _grant_equipment_by_item_id_internal(item_id, count)
				for equipment_entry_variant in granted_items:
					if equipment_entry_variant is not Dictionary:
						continue
					var equipment_entry = equipment_entry_variant as Dictionary
					(result["granted_equipment"] as Array).append(equipment_entry.duplicate(true))
					var item_manifest = _as_dictionary(equipment_entry.get("item", {}))
					var item_name = str(item_manifest.get("name", entry.get("label", "Equipment"))).strip_edges()
					(result["reward_log"] as Array).append(item_name)
			"card_exact":
				var catalog_id = int(entry.get("catalog_id", 0))
				if catalog_id <= 0:
					continue
				for _i in range(count):
					var exact_card = _grant_card_from_catalog_id_internal(catalog_id)
					if exact_card.is_empty():
						continue
					(result["granted_cards"] as Array).append(exact_card.duplicate(true))
					result["display_card"] = exact_card.duplicate(true)
					(result["reward_log"] as Array).append(str(exact_card.get("name", "CARD")))
			"card_random":
				var draw_count: int = max(int(entry.get("draw_count", count)), 1)
				var featured_ids: Array = _sanitize_numeric_array(entry.get("featured_catalog_ids", []), 12, 0, 0)
				var min_stars: int = max(int(entry.get("min_stars", 0)), 0)
				var guaranteed_min: String = str(entry.get("guaranteed_min_rarity", "")).strip_edges().to_upper()
				var card_drop_policy := _card_drop_policy(CardDropPolicyScript.policy_id_for_reward_row(entry))
				for draw_index in range(draw_count):
					var forced_pool := _forced_summon_pool_for_draw(entry, draw_index, draw_count)
					var selected_pool := _summon_roll_pool_id(entry, rng, forced_pool)
					var rarity_weights := _summon_rarity_weights_for_pool(entry, selected_pool)
					var allowed_rarities := _positive_rarity_labels_from_weights(rarity_weights)
					var entry_rarities_variant: Variant = entry.get("rarities", [])
					if allowed_rarities.is_empty() and entry_rarities_variant is Array:
						allowed_rarities = _normalized_rarity_labels(entry_rarities_variant as Array)
					var minimum_rarity := ""
					if guaranteed_min != "" and draw_index == draw_count - 1:
						minimum_rarity = guaranteed_min
					var target_rarity := _roll_weighted_rarity_label_for_minimum(rarity_weights, minimum_rarity, rng)
					var selection_context := {
						"allowed_rarities": allowed_rarities,
						"rarity_weights": rarity_weights.duplicate(true),
						"card_drop_policy_id": str(card_drop_policy.get("id", "")),
						"card_drop_policy": card_drop_policy.duplicate(true),
						"target_form": _roll_card_drop_form_bucket(card_drop_policy, rng),
						"summon_pool": selected_pool,
						"featured_exact_override": _safe_bool(entry.get("featured_exact_override", false)),
					}
					var random_card = _grant_card_for_summon_roll(
						target_rarity,
						min_stars,
						featured_ids,
						float(entry.get("featured_rate", 0.0)),
						_safe_bool(entry.get("force_featured", false)),
						rng,
						selected_pool,
						selection_context
					)
					if random_card.is_empty():
						continue
					(result["granted_cards"] as Array).append(random_card.duplicate(true))
					result["display_card"] = random_card.duplicate(true)
					(result["reward_log"] as Array).append(str(random_card.get("name", "CARD")))
		if _as_dictionary(result.get("display_card", {})).is_empty() and not (result["granted_cards"] as Array).is_empty():
			result["display_card"] = ((result["granted_cards"] as Array)[(result["granted_cards"] as Array).size() - 1] as Dictionary).duplicate(true)
	return result


func _grant_card_for_summon_roll(target_rarity: String, min_stars: int, featured_ids: Array, featured_rate: float, force_featured: bool, rng: RandomNumberGenerator, card_pool: String = "", selection_context: Dictionary = {}) -> Dictionary:
	var offer := {}
	if card_pool.strip_edges() != "":
		offer["card_pool"] = card_pool
	var catalog_card := _select_card_for_summon_roll(offer, target_rarity, min_stars, featured_ids, featured_rate, force_featured, rng, card_pool, selection_context)
	if catalog_card.is_empty():
		return {}
	var catalog_id := int(catalog_card.get("catalog_id", catalog_card.get("id", -1)))
	if catalog_id <= 0:
		return {}
	return _grant_card_from_catalog_id_internal(catalog_id)


func _select_card_for_summon_roll(offer: Dictionary, target_rarity: String, min_stars: int, featured_ids: Array, featured_rate: float, force_featured: bool, rng: RandomNumberGenerator, selected_pool: String = "", selection_context: Dictionary = {}) -> Dictionary:
	var pool_id := selected_pool.strip_edges().to_lower()
	if pool_id == "":
		pool_id = _summon_roll_pool_id(offer, rng, "", _safe_bool(selection_context.get("use_free_daily", false)))
	var effective_context := _prepare_card_drop_selection_context(selection_context, pool_id)
	var allowed_rarities := _random_card_allowed_rarities(effective_context)
	allowed_rarities = _filter_rarities_at_or_above(allowed_rarities, target_rarity)
	if force_featured and not featured_ids.is_empty():
		var forced_context := effective_context.duplicate(true)
		forced_context["allow_featured_rarity_fallback"] = true
		var forced_featured = _select_featured_catalog_card_from_ids(featured_ids, target_rarity, min_stars, rng, pool_id, forced_context)
		if not forced_featured.is_empty():
			return forced_featured
	if not featured_ids.is_empty() and featured_rate > 0.0 and rng.randf() <= featured_rate:
		var random_featured = _select_featured_catalog_card_from_ids(featured_ids, target_rarity, min_stars, rng, pool_id, effective_context)
		if not random_featured.is_empty():
			return random_featured
	if target_rarity.strip_edges() != "":
		return _select_weighted_reward_card_candidate_for_rarity(target_rarity, min_stars, pool_id, rng, effective_context)
	return _select_weighted_reward_card_candidate_for_allowed_rarities(allowed_rarities, min_stars, pool_id, rng, effective_context)


func _grant_featured_card_from_ids(featured_ids: Array, minimum_rarity: String, min_stars: int, rng: RandomNumberGenerator, card_pool: String = "") -> Dictionary:
	var catalog_card := _select_featured_catalog_card_from_ids(featured_ids, minimum_rarity, min_stars, rng, card_pool)
	if catalog_card.is_empty():
		return {}
	var selected_catalog_id := int(catalog_card.get("catalog_id", catalog_card.get("id", -1)))
	if selected_catalog_id <= 0:
		return {}
	return _grant_card_from_catalog_id_internal(selected_catalog_id)


func _select_featured_catalog_card_from_ids(featured_ids: Array, minimum_rarity: String, min_stars: int, rng: RandomNumberGenerator, card_pool: String = "", selection_context: Dictionary = {}) -> Dictionary:
	var eligible_cards: Array = []
	var minimum_rank = _rarity_rank(minimum_rarity)
	var exact_target_rarity := minimum_rarity.strip_edges().to_upper()
	var allow_rarity_fallback := _safe_bool(selection_context.get("allow_featured_rarity_fallback", false))
	var exact_override := _safe_bool(selection_context.get("featured_exact_override", false))
	var allowed_rarities := _random_card_allowed_rarities(selection_context)
	allowed_rarities = _filter_rarities_at_or_above(allowed_rarities, minimum_rarity)
	var allowed_lookup := {}
	for rarity_variant in allowed_rarities:
		allowed_lookup[str(rarity_variant).strip_edges().to_upper()] = true
	for featured_id_variant in featured_ids:
		var catalog_id = int(featured_id_variant)
		if catalog_id <= 0:
			continue
		var catalog_card = card_catalog.find_card_by_id(catalog_id)
		if catalog_card.is_empty():
			continue
		if card_catalog.get_best_card_art_path(catalog_card) == "":
			continue
		if not exact_override and not _card_matches_summon_pool(catalog_card, card_pool):
			continue
		if min_stars > 0 and int(catalog_card.get("stars", 0)) < min_stars:
			continue
		var rarity := _card_reward_rarity_label(catalog_card)
		if not exact_override and exact_target_rarity != "" and not allow_rarity_fallback and rarity != exact_target_rarity:
			continue
		if not exact_override and not allowed_lookup.is_empty() and not allowed_lookup.has(rarity):
			continue
		if not exact_override and minimum_rank > 0 and _rarity_rank(rarity) < minimum_rank:
			continue
		eligible_cards.append(catalog_card.duplicate(true))
	if exact_override and not eligible_cards.is_empty():
		return (eligible_cards[rng.randi_range(0, eligible_cards.size() - 1)] as Dictionary).duplicate(true)
	return _pick_weighted_card_candidate(eligible_cards, rng, selection_context)


func _forced_summon_pool_for_draw(offer: Dictionary, draw_index: int, draw_count: int) -> String:
	var guaranteed_pool := _normalize_summon_pool_id(str(offer.get("guaranteed_pool", "")))
	if guaranteed_pool != "" and draw_index == draw_count - 1:
		return guaranteed_pool
	var guaranteed_utility_every: int = maxi(int(offer.get("guaranteed_utility_every", 0)), 0)
	if guaranteed_utility_every > 0 and (draw_index + 1) % guaranteed_utility_every == 0:
		return "utility"
	return ""


func _summon_roll_pool_id(offer: Dictionary, rng: RandomNumberGenerator, forced_pool: String = "", use_free_daily: bool = false) -> String:
	var forced := _normalize_summon_pool_id(forced_pool)
	if forced != "":
		return forced
	var fallback := _normalize_summon_pool_id(str(offer.get("card_pool", "")))
	var raw_weights := _summon_pool_weights_for_offer(offer, use_free_daily)
	if raw_weights.is_empty():
		return fallback
	var normalized_weights: Dictionary = {}
	for key_variant in raw_weights.keys():
		var key := _normalize_summon_pool_id(str(key_variant))
		if key == "":
			continue
		normalized_weights[key] = float(normalized_weights.get(key, 0.0)) + max(float(raw_weights.get(key_variant, 0.0)), 0.0)
	var total_weight: float = 0.0
	for weight_variant in normalized_weights.values():
		total_weight += max(float(weight_variant), 0.0)
	if total_weight <= 0.0:
		return fallback
	var ordered_keys: Array = ["utility", "standard", "premium"]
	for key_variant in normalized_weights.keys():
		var key := str(key_variant)
		if not ordered_keys.has(key):
			ordered_keys.append(key)
	var roll: float = rng.randf() * total_weight
	var cursor: float = 0.0
	for key_variant in ordered_keys:
		var key := str(key_variant)
		cursor += max(float(normalized_weights.get(key, 0.0)), 0.0)
		if roll <= cursor:
			return key
	return fallback


func _summon_rarity_weights_for_pool(offer: Dictionary, pool_id: String, use_free_daily: bool = false) -> Dictionary:
	var normalized_pool := _normalize_summon_pool_id(pool_id)
	if use_free_daily:
		if normalized_pool != "":
			var free_specific_weights := _as_dictionary(offer.get("free_daily_%s_rarity_weights" % normalized_pool, {}))
			if not free_specific_weights.is_empty():
				return free_specific_weights
		var free_weights := _as_dictionary(offer.get("free_daily_rarity_weights", {}))
		if not free_weights.is_empty():
			return free_weights
	if normalized_pool != "":
		var specific_weights := _as_dictionary(offer.get("%s_rarity_weights" % normalized_pool, {}))
		if not specific_weights.is_empty():
			return specific_weights
	return _as_dictionary(offer.get("rarity_weights", {}))


func _summon_pool_weights_for_offer(offer: Dictionary, use_free_daily: bool = false) -> Dictionary:
	if use_free_daily:
		var free_pool_weights := _as_dictionary(offer.get("free_daily_pool_weights", {}))
		if not free_pool_weights.is_empty():
			return free_pool_weights
	return _as_dictionary(offer.get("pool_weights", {}))


func _summon_featured_rate_for_offer(offer: Dictionary, use_free_daily: bool = false) -> float:
	if use_free_daily and offer.has("free_daily_featured_rate"):
		return maxf(float(offer.get("free_daily_featured_rate", 0.0)), 0.0)
	return maxf(float(offer.get("featured_rate", 0.0)), 0.0)


func _roll_card_drop_form_bucket(policy: Dictionary, rng: RandomNumberGenerator) -> String:
	var weights: Dictionary = policy.get("form_weights", {}) if policy.get("form_weights", {}) is Dictionary else {}
	if weights.is_empty():
		return ""
	var total_weight := 0.0
	for key_variant in weights.keys():
		total_weight += maxf(float(weights.get(key_variant, 0.0)), 0.0)
	if total_weight <= 0.0:
		return ""
	var roll := rng.randf() * total_weight
	var cursor := 0.0
	for key_variant in weights.keys():
		var form_id := CardDropPolicyScript.normalized_form_bucket(str(key_variant))
		cursor += maxf(float(weights.get(key_variant, 0.0)), 0.0)
		if roll <= cursor:
			return form_id
	return CardDropPolicyScript.normalized_form_bucket(str(weights.keys()[0])) if not weights.is_empty() else ""


func _summon_paid_pity_threshold(offer: Dictionary, use_free_daily: bool = false) -> int:
	if use_free_daily:
		return max(int(offer.get("free_daily_guaranteed_ur_plus_every", 0)), 0)
	return max(int(offer.get("guaranteed_ur_plus_every", 0)), 0)


func _summon_featured_pity_threshold(offer: Dictionary, use_free_daily: bool = false) -> int:
	if use_free_daily:
		return max(int(offer.get("free_daily_guaranteed_featured_ur_plus_every", offer.get("free_daily_guaranteed_featured_ssr_plus_every", 0))), 0)
	return max(int(offer.get("guaranteed_featured_ur_plus_every", offer.get("guaranteed_featured_ssr_plus_every", 0))), 0)


func _select_weighted_reward_card_candidate_for_rarity(target_rarity: String, min_stars: int, summon_pool: String, rng: RandomNumberGenerator, selection_context: Dictionary = {}) -> Dictionary:
	var allowed_rarities := _random_card_allowed_rarities(selection_context)
	for rarity_label in _filtered_rarity_search_order(target_rarity, allowed_rarities):
		var candidates := _reward_card_candidates_for_pool([rarity_label], min_stars, summon_pool, false)
		if candidates.is_empty():
			continue
		var picked := _pick_weighted_card_candidate(candidates, rng, selection_context)
		if not picked.is_empty():
			return picked
	return {}


func _select_weighted_reward_card_candidate_for_allowed_rarities(allowed_rarities: Array, min_stars: int, summon_pool: String, rng: RandomNumberGenerator, selection_context: Dictionary = {}) -> Dictionary:
	var normalized_rarities := _normalized_rarity_labels(allowed_rarities)
	if normalized_rarities.is_empty():
		return {}
	var candidates := _reward_card_candidates_for_pool(normalized_rarities, min_stars, summon_pool, false)
	if candidates.is_empty():
		return {}
	return _pick_weighted_card_candidate(candidates, rng, selection_context)


func _prepare_card_drop_selection_context(selection_context: Dictionary, summon_pool: String = "") -> Dictionary:
	var effective_context := selection_context.duplicate(true)
	var policy: Dictionary = effective_context.get("card_drop_policy", {}) if effective_context.get("card_drop_policy", {}) is Dictionary else {}
	var policy_id := str(effective_context.get("card_drop_policy_id", policy.get("id", ""))).strip_edges()
	if policy.is_empty() and policy_id != "":
		policy = _card_drop_policy(policy_id)
	if not policy.is_empty():
		policy_id = str(policy.get("id", policy_id)).strip_edges()
		effective_context["card_drop_policy"] = policy.duplicate(true)
		effective_context["card_drop_policy_id"] = policy_id
	if str(effective_context.get("summon_pool", "")).strip_edges() == "" and summon_pool.strip_edges() != "":
		effective_context["summon_pool"] = summon_pool.strip_edges().to_lower()
	if not _safe_bool(policy.get("apply_recent_damping", true)):
		effective_context.erase("recent_catalog_ids")
	if _safe_bool(policy.get("use_stage_family_pool", false)) or effective_context.has("stage_family_anchor_ids") or effective_context.has("stage_family_root_ids"):
		var family_roots := _resolve_stage_family_root_ids(effective_context, policy)
		if not family_roots.is_empty():
			effective_context["stage_family_root_ids"] = family_roots
	return effective_context


func _card_drop_policy_candidate_pool(candidates: Array, selection_context: Dictionary) -> Array:
	var pool: Array = _filter_candidates_by_stage_family(candidates, selection_context)
	if pool.is_empty():
		return []
	var policy: Dictionary = selection_context.get("card_drop_policy", {}) if selection_context.get("card_drop_policy", {}) is Dictionary else {}
	if _safe_bool(policy.get("guaranteed_new", false)):
		var new_pool := _filter_candidates_by_owned_state(pool, selection_context, false)
		if not new_pool.is_empty():
			pool = new_pool
	var target_form := CardDropPolicyScript.normalized_form_bucket(str(selection_context.get("target_form", "")))
	if target_form == "":
		return pool
	var summon_pool := _normalize_summon_pool_id(str(selection_context.get("summon_pool", "")))
	if summon_pool == "utility" and not _safe_bool(policy.get("apply_form_bucket_to_utility", false)):
		return pool
	var form_pool := _filter_candidates_by_drop_form(pool, target_form)
	if not form_pool.is_empty():
		return form_pool
	var fallback_form := CardDropPolicyScript.normalized_form_bucket(str(policy.get("fallback_form", "")))
	if fallback_form != "" and fallback_form != target_form:
		var fallback_pool := _filter_candidates_by_drop_form(pool, fallback_form)
		if not fallback_pool.is_empty():
			return fallback_pool
	return []


func _filter_candidates_by_stage_family(candidates: Array, selection_context: Dictionary) -> Array:
	var family_variant: Variant = selection_context.get("stage_family_root_ids", [])
	if family_variant is not Array or (family_variant as Array).is_empty():
		return candidates.duplicate(true)
	var family_lookup := {}
	for root_variant in family_variant:
		var root_id := int(root_variant)
		if root_id > 0:
			family_lookup[root_id] = true
	if family_lookup.is_empty():
		return candidates.duplicate(true)
	var result: Array = []
	for candidate_variant in candidates:
		if candidate_variant is not Dictionary:
			continue
		var candidate := candidate_variant as Dictionary
		var metadata := _card_drop_metadata_for_card(candidate)
		var root_id := int(metadata.get("family_root_id", 0))
		if root_id > 0 and family_lookup.has(root_id):
			result.append(candidate)
	return result


func _filter_candidates_by_owned_state(candidates: Array, selection_context: Dictionary, require_owned: bool) -> Array:
	var owned_catalog_counts := _as_dictionary(selection_context.get("owned_catalog_counts", {}))
	var result: Array = []
	for candidate_variant in candidates:
		if candidate_variant is not Dictionary:
			continue
		var candidate := candidate_variant as Dictionary
		var catalog_id := int(candidate.get("catalog_id", candidate.get("id", -1)))
		var is_owned := catalog_id > 0 and int(owned_catalog_counts.get(catalog_id, 0)) > 0
		if is_owned == require_owned:
			result.append(candidate)
	return result


func _filter_candidates_by_drop_form(candidates: Array, target_form: String) -> Array:
	var normalized_form := CardDropPolicyScript.normalized_form_bucket(target_form)
	if normalized_form == "":
		return candidates.duplicate(true)
	var result: Array = []
	for candidate_variant in candidates:
		if candidate_variant is not Dictionary:
			continue
		var candidate := candidate_variant as Dictionary
		var metadata := _card_drop_metadata_for_card(candidate)
		var candidate_form := str(metadata.get("drop_form", "evolved"))
		if normalized_form == "base":
			if _safe_bool(metadata.get("is_strict_base", false)):
				result.append(candidate)
		elif normalized_form == "evolved":
			if candidate_form == "evolved" or _safe_bool(metadata.get("is_evolved", false)):
				result.append(candidate)
	return result


func _resolve_stage_family_root_ids(selection_context: Dictionary, policy: Dictionary) -> Array:
	var explicit_roots := _positive_int_array(selection_context.get("stage_family_root_ids", []), 64)
	if not explicit_roots.is_empty():
		return explicit_roots
	var all_roots := _eligible_stage_family_root_ids()
	if all_roots.is_empty():
		return []
	var requested_count := maxi(int(selection_context.get("stage_family_count", policy.get("default_stage_family_count", 8))), 1)
	requested_count = mini(requested_count, all_roots.size())
	var selected_roots: Array = []
	for anchor_id in _positive_int_array(selection_context.get("stage_family_anchor_ids", []), 32):
		var metadata := card_catalog.get_card_drop_metadata(anchor_id)
		var root_id := int(metadata.get("family_root_id", anchor_id))
		if root_id > 0 and not selected_roots.has(root_id):
			selected_roots.append(root_id)
	var seed_text := str(selection_context.get("stage_family_seed", "")).strip_edges()
	if seed_text == "":
		seed_text = "%s|%s|%s" % [
			str(selection_context.get("card_drop_policy_id", "")),
			str(selection_context.get("summon_pool", "")),
			JSON.stringify(selection_context.get("stage_family_anchor_ids", [])),
		]
	var start_index := posmod(seed_text.hash(), all_roots.size())
	for offset in range(all_roots.size()):
		if selected_roots.size() >= requested_count:
			break
		var root_id := int(all_roots[(start_index + offset) % all_roots.size()])
		if root_id > 0 and not selected_roots.has(root_id):
			selected_roots.append(root_id)
	return selected_roots


func _eligible_stage_family_root_ids() -> Array:
	if not _eligible_stage_family_root_ids_cache.is_empty():
		return _eligible_stage_family_root_ids_cache.duplicate(true)
	var roots: Array = []
	for root_variant in card_catalog.get_all_family_root_ids():
		var root_id := int(root_variant)
		if root_id <= 0:
			continue
		var family_ids := card_catalog.get_family_catalog_ids(root_id)
		var has_spawn_ready_base := false
		for catalog_id_variant in family_ids:
			var catalog_id := int(catalog_id_variant)
			var card := card_catalog.find_card_by_id(catalog_id)
			if card.is_empty():
				continue
			var metadata := card_catalog.get_card_drop_metadata(catalog_id)
			if _safe_bool(metadata.get("is_strict_base", false)) and _is_reward_card_spawn_ready(card) and _og_random_card_base_weight(card) > 0.0:
				has_spawn_ready_base = true
				break
		if has_spawn_ready_base:
			roots.append(root_id)
	roots.sort()
	_eligible_stage_family_root_ids_cache = roots.duplicate(true)
	return roots


func _card_drop_metadata_for_card(card: Dictionary) -> Dictionary:
	var catalog_id := int(card.get("catalog_id", card.get("id", -1)))
	var metadata := card_catalog.get_card_drop_metadata(catalog_id)
	if not metadata.is_empty():
		return metadata
	var card_name := str(card.get("name", "")).strip_edges()
	var base_name := card_name.rstrip("+")
	var has_plus_suffix := card_name != "" and base_name != card_name
	return {
		"catalog_id": catalog_id,
		"family_root_id": catalog_id,
		"evolution_stage": 0,
		"is_strict_base": not has_plus_suffix,
		"is_evolved": has_plus_suffix,
		"drop_form": "evolved" if has_plus_suffix else "base",
	}


func _positive_int_array(raw_value: Variant, limit: int = 64) -> Array:
	var result: Array = []
	if raw_value is Array:
		for entry_variant in raw_value:
			var value := int(entry_variant)
			if value <= 0 or result.has(value):
				continue
			result.append(value)
			if result.size() >= limit:
				break
	return result


func _pick_weighted_card_candidate(candidates: Array, rng: RandomNumberGenerator, selection_context: Dictionary = {}) -> Dictionary:
	if candidates.is_empty():
		return {}
	var blocked_catalog_ids: Array = []
	var blocked_variant: Variant = selection_context.get("block_catalog_ids", [])
	if blocked_variant is Array:
		blocked_catalog_ids = (blocked_variant as Array).duplicate(true)
	var filtered_candidates: Array = []
	for candidate_variant in candidates:
		if candidate_variant is not Dictionary:
			continue
		var candidate := candidate_variant as Dictionary
		var catalog_id := int(candidate.get("catalog_id", candidate.get("id", -1)))
		if catalog_id <= 0:
			continue
		if blocked_catalog_ids.has(catalog_id):
			continue
		filtered_candidates.append(candidate)
	var candidate_base: Array = filtered_candidates if not filtered_candidates.is_empty() else candidates
	var selection_pool: Array = _card_drop_policy_candidate_pool(candidate_base, selection_context)
	if selection_pool.is_empty() and not candidate_base.is_empty():
		return {}
	var weighted_candidates: Array = []
	var total_weight := 0.0
	for candidate_variant in selection_pool:
		if candidate_variant is not Dictionary:
			continue
		var candidate := candidate_variant as Dictionary
		var weight := _reward_card_selection_weight(candidate, selection_context)
		if weight <= 0.0:
			continue
		weighted_candidates.append({"card": candidate, "weight": weight})
		total_weight += weight
	if weighted_candidates.is_empty():
		return {}
	var roll := rng.randf() * total_weight
	var cursor := 0.0
	for weighted_variant in weighted_candidates:
		var entry := weighted_variant as Dictionary
		cursor += float(entry.get("weight", 0.0))
		if roll <= cursor:
			return _as_dictionary(entry.get("card", {})).duplicate(true)
	return _as_dictionary((weighted_candidates.back() as Dictionary).get("card", {})).duplicate(true)


func _reward_card_selection_weight(catalog_card: Dictionary, selection_context: Dictionary = {}) -> float:
	var catalog_id := int(catalog_card.get("catalog_id", catalog_card.get("id", -1)))
	if catalog_id <= 0:
		return 0.0
	var weight := _og_random_card_base_weight(catalog_card)
	if weight <= 0.0:
		return 0.0
	var policy: Dictionary = selection_context.get("card_drop_policy", {}) if selection_context.get("card_drop_policy", {}) is Dictionary else {}
	weight *= maxf(float(selection_context.get("source_bias", policy.get("source_bias", 1.0))), 0.0)
	var recent_variant: Variant = selection_context.get("recent_catalog_ids", [])
	if _safe_bool(policy.get("apply_recent_damping", true)) and recent_variant is Array and (recent_variant as Array).has(catalog_id):
		weight *= clampf(float(selection_context.get("recent_weight_scale", 1.0)), 0.0, 1.0)
	if _safe_bool(selection_context.get("apply_owned_copy_damping", false)):
		var owned_catalog_counts := _as_dictionary(selection_context.get("owned_catalog_counts", {}))
		var owned_count := int(owned_catalog_counts.get(catalog_id, 0))
		var duplicate_proba := maxf(float(catalog_card.get("og_d_proba", 0.0)), 0.0)
		if owned_count > 0 and duplicate_proba > 0.0:
			weight *= maxf(OG_DUPLICATE_WEIGHT_FLOOR, 1.0 - (float(owned_count) * duplicate_proba / 100.0))
	return maxf(weight, 0.0)


func _og_random_card_base_weight(catalog_card: Dictionary) -> float:
	return maxf(float(catalog_card.get("og_c_proba", 0.0)), 0.0)


func _random_card_allowed_rarities(selection_context: Dictionary, fallback_rarities: Array = []) -> Array:
	var allowed_rarities := _normalized_rarity_labels(fallback_rarities)
	var allowed_variant: Variant = selection_context.get("allowed_rarities", [])
	if allowed_variant is Array:
		var context_allowed := _normalized_rarity_labels(allowed_variant as Array)
		if not context_allowed.is_empty():
			allowed_rarities = context_allowed
	var rarity_weights := _as_dictionary(selection_context.get("rarity_weights", {}))
	if not rarity_weights.is_empty():
		var positive_rarities := _positive_rarity_labels_from_weights(rarity_weights)
		if allowed_rarities.is_empty():
			allowed_rarities = positive_rarities
		else:
			allowed_rarities = _intersect_rarity_labels(allowed_rarities, positive_rarities)
	if allowed_rarities.is_empty() and rarity_weights.is_empty():
		return SUMMON_RARITY_ORDER.duplicate(true)
	return allowed_rarities


func _positive_rarity_labels_from_weights(rarity_weights: Dictionary) -> Array:
	var normalized_weights := {}
	for rarity_variant in rarity_weights.keys():
		var rarity_label := str(rarity_variant).strip_edges().to_upper()
		if rarity_label == "":
			continue
		normalized_weights[rarity_label] = float(normalized_weights.get(rarity_label, 0.0)) + maxf(float(rarity_weights.get(rarity_variant, 0.0)), 0.0)
	var labels: Array = []
	for rarity_label in SUMMON_RARITY_ORDER:
		if float(normalized_weights.get(rarity_label, 0.0)) > 0.0:
			labels.append(rarity_label)
	return labels


func _normalized_rarity_labels(rarities: Array) -> Array:
	var lookup := {}
	var labels: Array = []
	for rarity_variant in rarities:
		var rarity_label := str(rarity_variant).strip_edges().to_upper()
		if rarity_label == "" or lookup.has(rarity_label):
			continue
		lookup[rarity_label] = true
	for rarity_label in SUMMON_RARITY_ORDER:
		if lookup.has(rarity_label):
			labels.append(rarity_label)
	return labels


func _intersect_rarity_labels(primary_rarities: Array, filter_rarities: Array) -> Array:
	var filter_lookup := {}
	for rarity_variant in filter_rarities:
		filter_lookup[str(rarity_variant).strip_edges().to_upper()] = true
	var labels: Array = []
	for rarity_variant in _normalized_rarity_labels(primary_rarities):
		var rarity_label := str(rarity_variant).strip_edges().to_upper()
		if filter_lookup.has(rarity_label):
			labels.append(rarity_label)
	return labels


func _filter_rarities_at_or_above(rarities: Array, minimum_rarity: String) -> Array:
	var minimum_rank := _rarity_rank(minimum_rarity)
	var normalized_rarities := _normalized_rarity_labels(rarities)
	if minimum_rank < 0:
		return normalized_rarities
	var labels: Array = []
	for rarity_variant in normalized_rarities:
		var rarity_label := str(rarity_variant).strip_edges().to_upper()
		if _rarity_rank(rarity_label) >= minimum_rank:
			labels.append(rarity_label)
	return labels


func _normalize_summon_pool_id(pool_id: String) -> String:
	var normalized := pool_id.strip_edges().to_lower()
	match normalized:
		"coin", "coins", "normal", "combat":
			return "standard"
		"growth", "princess":
			return "utility"
		_:
			return normalized


func _roll_weighted_rarity_label(weights: Dictionary, rng: RandomNumberGenerator) -> String:
	var total_weight: float = 0.0
	for rarity_label in SUMMON_RARITY_ORDER:
		total_weight += max(float(weights.get(rarity_label, 0.0)), 0.0)
	if total_weight <= 0.0:
		return "R"
	var roll: float = rng.randf() * total_weight
	var cursor: float = 0.0
	for rarity_label in SUMMON_RARITY_ORDER:
		cursor += max(float(weights.get(rarity_label, 0.0)), 0.0)
		if roll <= cursor:
			return rarity_label
	return "R"


func _roll_weighted_rarity_label_for_minimum(weights: Dictionary, minimum_rarity: String, rng: RandomNumberGenerator) -> String:
	var minimum_rank := _rarity_rank(minimum_rarity)
	var filtered_weights := {}
	for rarity_label in SUMMON_RARITY_ORDER:
		if minimum_rank >= 0 and _rarity_rank(rarity_label) < minimum_rank:
			continue
		var weight := maxf(float(weights.get(rarity_label, 0.0)), 0.0)
		if weight > 0.0:
			filtered_weights[rarity_label] = weight
	if filtered_weights.is_empty():
		if minimum_rank >= 0:
			return minimum_rarity.strip_edges().to_upper()
		return _roll_weighted_rarity_label(weights, rng)
	return _roll_weighted_rarity_label(filtered_weights, rng)


func _rarity_search_order(target_rarity: String) -> Array:
	var normalized = target_rarity.strip_edges().to_upper()
	var target_index = SUMMON_RARITY_ORDER.find(normalized)
	if target_index == -1:
		return SUMMON_RARITY_ORDER.duplicate(true)
	var labels: Array = []
	labels.append(SUMMON_RARITY_ORDER[target_index])
	for upward_index in range(target_index + 1, SUMMON_RARITY_ORDER.size()):
		labels.append(SUMMON_RARITY_ORDER[upward_index])
	for downward_index in range(target_index - 1, -1, -1):
		labels.append(SUMMON_RARITY_ORDER[downward_index])
	return labels


func _filtered_rarity_search_order(target_rarity: String, allowed_rarities: Array = []) -> Array:
	var search_order: Array = _rarity_search_order(target_rarity)
	if allowed_rarities.is_empty():
		return search_order
	var allowed_lookup: Dictionary = {}
	var normalized_allowed: Array = []
	for rarity_variant in allowed_rarities:
		var normalized := str(rarity_variant).strip_edges().to_upper()
		if normalized == "" or allowed_lookup.has(normalized):
			continue
		allowed_lookup[normalized] = true
		normalized_allowed.append(normalized)
	var filtered: Array = []
	for rarity_variant in search_order:
		var rarity_label := str(rarity_variant).strip_edges().to_upper()
		if allowed_lookup.has(rarity_label):
			filtered.append(rarity_label)
	if filtered.is_empty():
		return normalized_allowed
	return filtered


func _rarity_rank(label: String) -> int:
	return SUMMON_RARITY_ORDER.find(label.strip_edges().to_upper())


func _card_reward_rarity_label(card: Dictionary) -> String:
	var explicit_rarity = str(card.get("rarity", "")).strip_edges().to_upper()
	if explicit_rarity != "" and explicit_rarity != "NULL":
		return explicit_rarity
	var source_text = str(card.get("name_csv", "")).strip_edges().to_upper()
	for rarity_label in ["LEGEND", "SSR", "SS", "UR", "SR", "R", "HN", "N"]:
		if source_text.begins_with("%s -" % rarity_label) or source_text.begins_with("%s " % rarity_label):
			return rarity_label
	return ""


func _offer_countdown_label(offer: Dictionary) -> String:
	var window_info := _offer_window_info(offer)
	var start_unix := int(window_info.get("start_unix", 0))
	var end_unix := int(window_info.get("end_unix", 0))
	var now_unix := int(window_info.get("now_unix", 0))
	var started := _safe_bool(window_info.get("started", true))
	var ended := _safe_bool(window_info.get("ended", false))
	if _safe_bool(window_info.get("seasonal_window", false)):
		var window_label := str(window_info.get("window_label", "")).strip_edges()
		return window_label if window_label != "" else str(offer.get("sale_label", ""))
	if end_unix <= 0 and start_unix <= 0:
		return str(offer.get("sale_label", ""))
	if ended:
		return "ENDED"
	var seconds_left: int = 0
	var prefix := "TIME"
	if not started and start_unix > 0:
		seconds_left = maxi(start_unix - now_unix, 0)
		prefix = "STARTS"
	else:
		seconds_left = maxi(end_unix - now_unix, 0)
	var days: int = int(seconds_left / 86400.0)
	var hours: int = int((seconds_left % 86400) / 3600.0)
	var minutes: int = int((seconds_left % 3600) / 60.0)
	var seconds := seconds_left % 60
	return "%s %dd:%02d:%02d:%02d" % [prefix, days, hours, minutes, seconds]


func _summon_reward_profile_label(profile_key: String, entry: Dictionary) -> String:
	var explicit_label = str(entry.get("label", "")).strip_edges()
	if explicit_label != "":
		return explicit_label
	return profile_key.replace("_", " ").to_upper()


func _grant_currency_profile_key_internal(profile_key: String, amount: int) -> int:
	if profile_key.strip_edges() == "" or amount == 0:
		return int(player_profile.get(profile_key, 0))
	player_profile[profile_key] = max(int(player_profile.get(profile_key, 0)) + amount, 0)
	return int(player_profile.get(profile_key, 0))


func _summon_summary_from_result(_tab_id: String, offer: Dictionary, result: Dictionary) -> Dictionary:
	var granted_cards: Array = result.get("granted_cards", []) if result.get("granted_cards", []) is Array else []
	var reward_log: Array = result.get("reward_log", []) if result.get("reward_log", []) is Array else []
	var title := str(offer.get("result_title", offer.get("title", "SUMMON"))).strip_edges()
	if title == "":
		title = "SUMMON"
	var body := ""
	if not granted_cards.is_empty():
		var latest_card := granted_cards[granted_cards.size() - 1] as Dictionary
		body = "%d card%s added to your collection.\nLatest: %s  Lv %d  ATK %d" % [
			granted_cards.size(),
			"" if granted_cards.size() == 1 else "s",
			str(latest_card.get("name", "CARD")),
			int(latest_card.get("level", 1)),
			int(latest_card.get("atk", 0)),
		]
	else:
		body = "\n".join(reward_log)
	return {
		"title": title,
		"body": body.strip_edges(),
	}


func _grant_owned_card_from_catalog_card(catalog_card: Dictionary) -> Dictionary:
	if catalog_card.is_empty():
		return {}
	var owned_card := _owned_card_from_catalog_card(catalog_card)
	if owned_card.is_empty():
		return {}
	owned_cards.append(owned_card)
	mark_owned_card_as_new(int(owned_card.get("id", -1)))
	return owned_card.duplicate(true)


func _select_reward_catalog_card(allowed_rarities: Array = ["N", "HN", "R"], min_stars: int = 0, selection_context: Dictionary = {}) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var effective_context := _prepare_card_drop_selection_context(selection_context, str(selection_context.get("summon_pool", "")))
	var effective_allowed_rarities := _random_card_allowed_rarities(effective_context, allowed_rarities)
	effective_context["allowed_rarities"] = effective_allowed_rarities.duplicate(true)
	var target_rarity := str(selection_context.get("target_rarity", "")).strip_edges().to_upper()
	var rarity_weights := _as_dictionary(effective_context.get("rarity_weights", {}))
	if target_rarity == "" and not rarity_weights.is_empty():
		target_rarity = _roll_weighted_rarity_label_for_minimum(rarity_weights, "", rng)
	var catalog_card: Dictionary = {}
	if target_rarity != "":
		catalog_card = _select_weighted_reward_card_candidate_for_rarity(
			target_rarity,
			min_stars,
			str(effective_context.get("summon_pool", "")),
			rng,
			effective_context
		)
	else:
		var candidates := _reward_card_candidates(effective_allowed_rarities, min_stars, str(effective_context.get("summon_pool", "")), false)
		if candidates.is_empty():
			return {}
		catalog_card = _pick_weighted_card_candidate(candidates, rng, effective_context)
	return catalog_card.duplicate(true)


func _grant_random_card_reward_internal(allowed_rarities: Array = ["N", "HN", "R"], min_stars: int = 0, selection_context: Dictionary = {}) -> Dictionary:
	var catalog_card := _select_reward_catalog_card(allowed_rarities, min_stars, selection_context)
	if catalog_card.is_empty():
		return {}
	return _grant_owned_card_from_catalog_card(catalog_card)


func preview_random_card_reward(allowed_rarities: Array = ["N", "HN", "R"], min_stars: int = 0, selection_context: Dictionary = {}) -> Dictionary:
	var catalog_card := _select_reward_catalog_card(allowed_rarities, min_stars, selection_context)
	if catalog_card.is_empty():
		return {}
	return _owned_card_from_catalog_card(catalog_card)


func _grant_battle_reward_card_internal(battle_config: Dictionary, reward_card_catalog_id: int = 0) -> Dictionary:
	if reward_card_catalog_id > 0:
		return _grant_card_from_catalog_id_internal(reward_card_catalog_id)
	var card_reward_config := _as_dictionary(battle_config.get("card_reward", {}))
	if card_reward_config.is_empty():
		return {}
	var allowed_rarities: Array = ["N", "HN", "R"]
	var rarities_variant: Variant = card_reward_config.get("rarities", allowed_rarities)
	if rarities_variant is Array:
		allowed_rarities = (rarities_variant as Array).duplicate(true)
	var selection_context: Dictionary = _as_dictionary(card_reward_config.get("selection_context", {})).duplicate(true)
	var rarity_weights := _as_dictionary(card_reward_config.get("rarity_weights", {}))
	if not rarity_weights.is_empty():
		selection_context["rarity_weights"] = rarity_weights
	var summon_pool := str(card_reward_config.get("summon_pool", "")).strip_edges()
	if summon_pool != "":
		selection_context["summon_pool"] = summon_pool
	return _grant_random_card_reward_internal(
		allowed_rarities,
		max(int(card_reward_config.get("min_stars", 0)), 0),
		selection_context
	)


func _grant_card_from_catalog_id_internal(catalog_id: int) -> Dictionary:
	var catalog_card := card_catalog.find_card_by_id(catalog_id)
	if catalog_card.is_empty():
		return {}
	return _grant_owned_card_from_catalog_card(catalog_card)


func grant_random_card_reward(allowed_rarities: Array = ["N", "HN", "R"], min_stars: int = 0) -> Dictionary:
	var owned_card := _grant_random_card_reward_internal(allowed_rarities, min_stars)
	if owned_card.is_empty():
		return {}
	save_game()
	player_profile_changed.emit()
	party_changed.emit()
	return owned_card.duplicate(true)


func add_owned_card_from_catalog_id(catalog_id: int) -> Dictionary:
	var owned_card := _grant_card_from_catalog_id_internal(catalog_id)
	if owned_card.is_empty():
		return {}
	save_game()
	player_profile_changed.emit()
	party_changed.emit()
	return owned_card.duplicate(true)


func _owned_card_catalog_counts() -> Dictionary:
	var counts: Dictionary = {}
	for card_variant in owned_cards:
		if card_variant is not Dictionary:
			continue
		var card := card_variant as Dictionary
		var catalog_id := int(card.get("catalog_id", card.get("id", -1)))
		if catalog_id <= 0:
			continue
		counts[catalog_id] = int(counts.get(catalog_id, 0)) + 1
	return counts


func _pick_weighted_reward_entry(entries: Array) -> Dictionary:
	var total_weight := 0
	for entry_variant in entries:
		var entry: Dictionary = _as_dictionary(entry_variant)
		total_weight += maxi(_safe_int(entry.get("weight", 1), 1), 1)
	if total_weight <= 0:
		return {}
	var roll := randi() % total_weight
	var cursor := 0
	for entry_variant in entries:
		var entry: Dictionary = _as_dictionary(entry_variant)
		var weight := maxi(_safe_int(entry.get("weight", 1), 1), 1)
		cursor += weight
		if roll < cursor:
			return entry.duplicate(true)
	return _as_dictionary(entries.back()).duplicate(true) if not entries.is_empty() else {}


func open_inventory_box(profile_key: String) -> Dictionary:
	return open_inventory_boxes(profile_key, 1)


func open_inventory_boxes(profile_key: String, requested_count: int = -1) -> Dictionary:
	var target_key: String = _canonical_profile_counter_key(profile_key)
	if target_key == "":
		return {"ok": false, "error": "invalid_box", "title": "RANDOM BOX", "body": "Unknown box."}
	var count: int = maxi(_safe_int(player_profile.get(target_key, 0), 0), 0)
	var title := "SUPER RANDOM BOX" if target_key == "super_random_box" else "RANDOM BOX"
	if count <= 0:
		return {"ok": false, "error": "no_box", "title": title, "body": "No %s available." % title.capitalize()}
	var box_tables: Dictionary = _as_dictionary(EconomyBalanceScript.random_box_config().get("boxes", {}))
	var table_entries: Array = box_tables.get(target_key, [])
	if table_entries.is_empty():
		return {"ok": false, "error": "missing_table", "title": title, "body": "No rewards configured for this box."}
	var open_count := count if requested_count <= 0 else mini(maxi(requested_count, 1), count)
	var total_super_keys := 0
	if target_key == "super_random_box":
		var initial_keys := _sanitize_numeric_array(player_profile.get("super_random_keys", []), 6, 0, 0)
		for key_count_variant in initial_keys:
			total_super_keys += maxi(_safe_int(key_count_variant, 0), 0)
		if total_super_keys <= 0:
			return {"ok": false, "error": "missing_super_random_key", "title": title, "body": "Need a Super Random Key to open this box."}
		open_count = mini(open_count, total_super_keys)
	var all_granted_rewards: Array = []
	var consumed_key_indices: Array = []
	var opened_count := 0
	for _open_index: int in range(open_count):
		if int(player_profile.get(target_key, 0)) <= 0:
			break
		var consumed_key_index := -1
		var keys := _sanitize_numeric_array(player_profile.get("super_random_keys", []), 6, 0, 0)
		if target_key == "super_random_box":
			for key_index: int in range(keys.size()):
				if int(keys[key_index]) > 0:
					keys[key_index] = int(keys[key_index]) - 1
					consumed_key_index = key_index
					break
			if consumed_key_index < 0:
				break
			player_profile["super_random_keys"] = keys
		player_profile[target_key] = int(player_profile.get(target_key, 0)) - 1
		var reward_entry: Dictionary = _pick_weighted_reward_entry(table_entries)
		var granted_rewards: Array = _apply_reward_rows(reward_entry.get("reward_rows", []))
		if granted_rewards.is_empty():
			player_profile[target_key] = int(player_profile.get(target_key, 0)) + 1
			if consumed_key_index >= 0:
				keys[consumed_key_index] = int(keys[consumed_key_index]) + 1
				player_profile["super_random_keys"] = keys
			continue
		if consumed_key_index >= 0:
			consumed_key_indices.append(consumed_key_index)
		opened_count += 1
		for grant_variant: Variant in granted_rewards:
			if grant_variant is Dictionary:
				all_granted_rewards.append((grant_variant as Dictionary).duplicate(true))
	if opened_count <= 0 or all_granted_rewards.is_empty():
		return {"ok": false, "error": "empty_rewards", "title": title, "body": "Could not open this box."}
	save_game()
	player_profile_changed.emit()
	_emit_reward_side_effects(all_granted_rewards)
	if opened_count > 1:
		title = "%s x%d" % [title, opened_count]
	var compact_summary := _reward_grant_summary_compact(all_granted_rewards)
	return {
		"ok": true,
		"title": title,
		"body": compact_summary,
		"grants": all_granted_rewards,
		"profile_key": target_key,
		"opened_count": opened_count,
		"consumed_key_indices": consumed_key_indices,
	}


func get_attendance_exchange_offers() -> Array:
	var config: Dictionary = EconomyBalanceScript.attendance_exchange_config()
	var offers: Array = []
	var owned_tickets: int = int(player_profile.get("attendance_tickets", 0))
	for offer_variant in config.get("offers", []):
		var offer: Dictionary = _as_dictionary(offer_variant)
		if offer.is_empty():
			continue
		var cost: int = maxi(_safe_int(offer.get("cost", 0), 0), 0)
		offer["enabled"] = owned_tickets >= cost
		offers.append(offer)
	return offers


func exchange_myinfo_tickets(exchange_index: int) -> Dictionary:
	var exchange_defs: Array = get_attendance_exchange_offers()
	if exchange_index < 0 or exchange_index >= exchange_defs.size():
		return {}
	var exchange_def: Dictionary = exchange_defs[exchange_index]
	var cost := int(exchange_def.get("cost", 0))
	if int(player_profile.get("attendance_tickets", 0)) < cost:
		return {}
	player_profile["attendance_tickets"] = max(int(player_profile.get("attendance_tickets", 0)) - cost, 0)
	var granted_rewards: Array = _apply_reward_rows(exchange_def.get("reward_rows", []))
	if granted_rewards.is_empty():
		player_profile["attendance_tickets"] = int(player_profile.get("attendance_tickets", 0)) + cost
		return {}
	save_game()
	player_profile_changed.emit()
	_emit_reward_side_effects(granted_rewards)
	return {
		"title": str(exchange_def.get("title", "MY INFO")),
		"body": "%s\n\n%s" % [str(exchange_def.get("description", "")), _reward_grant_summary(granted_rewards)],
		"reward_card": {},
		"cost": cost,
		"grants": granted_rewards,
	}


func use_myinfo_consumable(kind: String) -> Dictionary:
	var key := kind.strip_edges()
	if key == "":
		return {}
	var labels := {
		"wine": "WINE",
		"stamina_potion": "STAMINA POTION",
		"battle_wine": "BATTLE WINE",
		"hell_wine": "HELL WINE",
	}
	if not labels.has(key):
		return {}
	var resource := str(STAMINA_RESOURCE_BY_REFILL_ITEM.get(key, ""))
	if resource == "":
		return {}
	var result := refill_stamina(resource, key)
	result["title"] = "MY INFO"
	if _safe_bool(result.get("ok", false)):
		result["flash_text"] = "%s USED" % str(labels.get(key, key))
	return result


func connect_facebook_account() -> Dictionary:
	if _safe_bool(player_profile.get("facebook_connected", false)):
		return {
			"title": "FACEBOOK",
			"body": "Facebook account is already marked as connected.",
			"already_connected": true,
	}
	player_profile["facebook_connected"] = true
	player_profile["attendance_tickets"] = int(player_profile.get("attendance_tickets", 0)) + 5
	player_profile["friend_count"] = int(player_profile.get("friend_count", 0)) + 5
	save_game()
	player_profile_changed.emit()
	return {
		"title": "FACEBOOK",
		"body": "Facebook connected locally. Offline gem rewards stay disabled here, but 5 attendance tickets were granted.",
	}


func _attendance_calendar_config() -> Dictionary:
	if attendance_calendar_config_loaded:
		return attendance_calendar_config_cache
	attendance_calendar_config_loaded = true
	attendance_calendar_config_cache = _read_json_dictionary_from_path(ATTENDANCE_CALENDAR_EVENTS_PATH)
	return attendance_calendar_config_cache


func _attendance_calendar_month_index() -> int:
	var datetime := get_local_datetime_dict()
	var fallback_month := clampi(_safe_int(datetime.get("month", 1), 1), 1, 12)
	if has_meta("attendance_month_override"):
		return clampi(_safe_int(get_meta("attendance_month_override"), fallback_month), 1, 12)
	return fallback_month


func _attendance_calendar_year() -> int:
	var datetime := get_local_datetime_dict()
	var fallback_year := maxi(_safe_int(datetime.get("year", 1970), 1970), 1)
	if has_meta("attendance_year_override"):
		return maxi(_safe_int(get_meta("attendance_year_override"), fallback_year), 1)
	return fallback_year


func _attendance_calendar_cycle_key() -> String:
	return "%04d-%02d" % [_attendance_calendar_year(), _attendance_calendar_month_index()]


func _attendance_calendar_event_by_id(events: Array, event_id: String) -> Dictionary:
	var clean_id := event_id.strip_edges()
	if clean_id == "":
		return {}
	for event_variant: Variant in events:
		var event := _as_dictionary(event_variant)
		if event.is_empty():
			continue
		if str(event.get("id", "")).strip_edges() == clean_id:
			return event.duplicate(true)
	return {}


func _attendance_calendar_event_for_month(events: Array, month_index: int) -> Dictionary:
	var target_month := clampi(month_index, 1, 12)
	for event_variant: Variant in events:
		var event := _as_dictionary(event_variant)
		if event.is_empty():
			continue
		if clampi(_safe_int(event.get("month_index", 0), 0), 0, 12) == target_month:
			return event.duplicate(true)
	return {}


func _active_attendance_calendar_event() -> Dictionary:
	var config := _attendance_calendar_config()
	var active_event_id := str(config.get("active_event_id", "")).strip_edges()
	var events_variant: Variant = config.get("events", [])
	if events_variant is not Array:
		return {}
	var events: Array = events_variant
	var rotation_mode := str(config.get("rotation_mode", "")).strip_edges().to_lower()
	if rotation_mode == "real_month":
		var month_event := _attendance_calendar_event_for_month(events, _attendance_calendar_month_index())
		if not month_event.is_empty():
			return month_event
	var fallback_event := _attendance_calendar_event_by_id(events, active_event_id)
	if not fallback_event.is_empty():
		return fallback_event
	for event_variant: Variant in events:
		var event := _as_dictionary(event_variant)
		if event.is_empty():
			continue
		return event.duplicate(true)
	return {}


func _attendance_calendar_total_days(event: Dictionary) -> int:
	return maxi(_safe_int(event.get("total_days", 10), 10), 1)


func _attendance_calendar_reward_entries(event: Dictionary) -> Array:
	var rewards_variant: Variant = event.get("rewards", [])
	return (rewards_variant as Array).duplicate(true) if rewards_variant is Array else []


func _attendance_calendar_reward_for_day(event: Dictionary, day: int) -> Dictionary:
	for entry_variant: Variant in _attendance_calendar_reward_entries(event):
		var entry := _as_dictionary(entry_variant)
		if _safe_int(entry.get("day", 0), 0) == day:
			return entry.duplicate(true)
	return {}


func _attendance_calendar_reward_rows(entry: Dictionary) -> Array:
	var rows_variant: Variant = entry.get("reward_rows", [])
	return (rows_variant as Array).duplicate(true) if rows_variant is Array else []


func _attendance_calendar_card_id_for_entry(event: Dictionary, entry: Dictionary) -> int:
	var catalog_id := _safe_int(entry.get("catalog_id", 0), 0)
	if catalog_id > 0:
		return catalog_id
	for row_variant: Variant in _attendance_calendar_reward_rows(entry):
		var row := _as_dictionary(row_variant)
		if str(row.get("grant_kind", "")) == "catalog_card":
			return _safe_int(row.get("catalog_id", catalog_id), catalog_id)
	if str(entry.get("visual", "")).strip_edges().to_lower() == "catalog_card":
		return _safe_int(event.get("featured_card_id", 0), 0)
	return catalog_id


func _attendance_calendar_card_summary(catalog_id: int) -> Dictionary:
	if catalog_id <= 0 or card_catalog == null:
		return {}
	var catalog_card := card_catalog.find_card_by_id(catalog_id)
	if catalog_card.is_empty():
		return {}
	var summary := _compact_reward_card(catalog_card)
	for key in ["name_csv", "type", "type_colors", "class", "class_name", "role_name", "card_art_path", "art_path"]:
		if catalog_card.has(key):
			summary[key] = catalog_card.get(key)
	var best_art := card_catalog.get_best_card_art_path(catalog_card)
	if best_art != "":
		summary["card_art_path"] = best_art
		summary["art_path"] = best_art
	if not summary.has("catalog_id"):
		summary["catalog_id"] = catalog_id
	return summary


func _attendance_calendar_entry_visual(entry: Dictionary) -> String:
	var visual := str(entry.get("visual", "")).strip_edges().to_lower()
	if visual != "":
		return visual
	var rows := _attendance_calendar_reward_rows(entry)
	if rows.is_empty():
		return "gold_bag"
	var row := _as_dictionary(rows[0])
	if str(row.get("grant_kind", "")) == "catalog_card":
		return "catalog_card"
	match str(row.get("profile_key", "")).strip_edges():
		"wine", "battle_wine", "hell_wine":
			return "wine"
		"random_box", "super_random_box":
			return "random_box"
		_:
			return "gold_bag"


func _attendance_calendar_days(event: Dictionary) -> Array:
	var days: Array = []
	var total_days := _attendance_calendar_total_days(event)
	for day in range(1, total_days + 1):
		var entry := _attendance_calendar_reward_for_day(event, day)
		var rows := _attendance_calendar_reward_rows(entry)
		var catalog_id := _attendance_calendar_card_id_for_entry(event, entry)
		var day_summary := {
			"day": day,
			"visual": _attendance_calendar_entry_visual(entry),
			"catalog_id": catalog_id,
			"reward_rows": rows,
			"reward_text": _reward_grant_summary(rows),
		}
		if catalog_id > 0:
			var card_summary := _attendance_calendar_card_summary(catalog_id)
			if not card_summary.is_empty():
				day_summary["card"] = card_summary
		days.append(day_summary)
	return days


func _attendance_calendar_normalize_state(event: Dictionary, current_reset_stamp: String) -> Dictionary:
	var state := _sanitize_attendance_state(player_profile.get("attendance_state", {}))
	var event_id := str(event.get("id", "")).strip_edges()
	var cycle_key := _attendance_calendar_cycle_key()
	var total_days := _attendance_calendar_total_days(event)
	if str(state.get("event_id", "")).strip_edges() != event_id or str(state.get("cycle_key", "")).strip_edges() != cycle_key:
		state["event_id"] = event_id
		state["cycle_key"] = cycle_key
		state["last_claim_reset_stamp"] = ""
		state["current_day"] = 0
		state["cycle_claimed_days"] = []
		state["last_claimed_day"] = 0
	else:
		state["cycle_key"] = cycle_key
	var claimed_days: Array = []
	for day_variant: Variant in state.get("cycle_claimed_days", []):
		var day := clampi(_safe_int(day_variant, 0), 1, total_days)
		if day > 0 and not claimed_days.has(day):
			claimed_days.append(day)
	claimed_days.sort()
	var already_claimed := str(state.get("last_claim_reset_stamp", "")).strip_edges() == current_reset_stamp
	if not already_claimed and claimed_days.size() >= total_days and _safe_int(state.get("current_day", 0), 0) <= 0:
		claimed_days.clear()
		state["last_claimed_day"] = 0
	state["cycle_claimed_days"] = claimed_days
	state["current_day"] = clampi(_safe_int(state.get("current_day", 0), 0), 0, total_days - 1)
	player_profile["attendance_state"] = state
	return state


func _attendance_calendar_snapshot_from_state(event: Dictionary, state: Dictionary, current_reset_stamp: String) -> Dictionary:
	var total_days := _attendance_calendar_total_days(event)
	var claimed_days: Array = (state.get("cycle_claimed_days", []) as Array).duplicate(true) if state.get("cycle_claimed_days", []) is Array else []
	var already_claimed := str(state.get("last_claim_reset_stamp", "")).strip_edges() == current_reset_stamp
	var current_day_index := clampi(_safe_int(state.get("current_day", 0), 0), 0, total_days - 1)
	var current_claim_day := current_day_index + 1
	if already_claimed:
		var last_claimed_day := clampi(_safe_int(state.get("last_claimed_day", current_claim_day), current_claim_day), 1, total_days)
		if last_claimed_day > 0:
			current_claim_day = last_claimed_day
	var current_entry := _attendance_calendar_reward_for_day(event, current_claim_day)
	var reward_rows := _attendance_calendar_reward_rows(current_entry)
	var days := _attendance_calendar_days(event)
	var featured_card_id := _safe_int(event.get("featured_card_id", 350), 350)
	return {
		"event_id": str(event.get("id", "")),
		"title": str(event.get("title", "Daily Event")),
		"claim_label": "OK",
		"claimed_label": "CLOSE",
		"date_text": str(event.get("date_text", "")),
		"month_index": _safe_int(event.get("month_index", _attendance_calendar_month_index()), _attendance_calendar_month_index()),
		"month_name": str(event.get("month_name", "")),
		"cycle_key": str(state.get("cycle_key", _attendance_calendar_cycle_key())),
		"copy_lines": event.get("copy_lines", []).duplicate(true) if event.get("copy_lines", []) is Array else [],
		"featured_card_id": featured_card_id,
		"featured_card": _attendance_calendar_card_summary(featured_card_id),
		"total_days": total_days,
		"cycle_size": total_days,
		"current_day": current_claim_day,
		"current_claim_day": current_claim_day,
		"next_day": current_day_index + 1,
		"cycle_claimed_days": claimed_days,
		"last_claimed_day": _safe_int(state.get("last_claimed_day", 0), 0),
		"total_claims": _safe_int(state.get("total_claims", 0), 0),
		"can_claim": not already_claimed,
		"claimed": already_claimed,
		"already_claimed": already_claimed,
		"claimed_today": already_claimed,
		"daily_reset_stamp": current_reset_stamp,
		"seconds_until_reset": get_seconds_until_next_local_reset(_daily_profile_reset_hour()),
		"reward_rows": reward_rows,
		"reward_text": _reward_grant_summary(reward_rows),
		"days": days,
	}


func has_claimed_shop_free_pack() -> bool:
	refresh_time_gated_profile_state(false, false)
	return _safe_bool(player_profile.get("shop_free_claimed", false))


func _shop_free_gems_source(amount_fallback: int = 150) -> Dictionary:
	var source := _as_dictionary(EconomyBalanceScript.gem_source("shop_daily_bonus"))
	var gem_amount := maxi(_safe_int(source.get("gems", amount_fallback), amount_fallback), 0)
	if gem_amount <= 0:
		gem_amount = maxi(amount_fallback, 0)
	var label := str(source.get("label", "Shop Daily Bonus")).strip_edges()
	if label == "":
		label = "Shop Daily Bonus"
	return {
		"label": label,
		"gems": gem_amount,
	}


func _shop_free_gems_reward_row(amount_fallback: int = 150) -> Dictionary:
	var source := _shop_free_gems_source(amount_fallback)
	var gem_amount := maxi(_safe_int(source.get("gems", amount_fallback), amount_fallback), 0)
	return {
		"grant_kind": "profile_counter",
		"profile_key": "gems",
		"amount": gem_amount,
		"label": "Gem" if gem_amount == 1 else "Gems",
		"source": "shop_free",
	}


func get_shop_free_gems_snapshot() -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	var reset_stamp := get_local_daily_reset_stamp(_daily_profile_reset_hour())
	var source := _shop_free_gems_source()
	var reward_rows := [_shop_free_gems_reward_row()]
	var claimed := has_claimed_shop_free_pack()
	return {
		"title": str(source.get("label", "Shop Daily Bonus")),
		"gems": maxi(_safe_int(source.get("gems", 0), 0), 0),
		"can_claim": not claimed,
		"claimed": claimed,
		"already_claimed": claimed,
		"daily_reset_stamp": reset_stamp,
		"seconds_until_reset": get_seconds_until_next_local_reset(_daily_profile_reset_hour()),
		"reward_rows": reward_rows,
		"reward_text": _reward_grant_summary(reward_rows),
	}


func get_attendance_calendar_snapshot() -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	var event := _active_attendance_calendar_event()
	if event.is_empty():
		return {}
	var reset_stamp := get_local_daily_reset_stamp(_daily_profile_reset_hour())
	var state := _attendance_calendar_normalize_state(event, reset_stamp)
	return _attendance_calendar_snapshot_from_state(event, state, reset_stamp)


func get_attendance_snapshot() -> Dictionary:
	var snapshot := get_attendance_calendar_snapshot()
	if snapshot.is_empty():
		return {}
	return {
		"title": str(snapshot.get("title", "CHECK-IN DAILY REWARD")),
		"claim_label": str(snapshot.get("claim_label", "OK")),
		"claimed_label": str(snapshot.get("claimed_label", "CLOSE")),
		"current_day": _safe_int(snapshot.get("current_day", 1), 1),
		"cycle_size": _safe_int(snapshot.get("cycle_size", snapshot.get("total_days", 10)), 10),
		"total_claims": _safe_int(snapshot.get("total_claims", 0), 0),
		"can_claim": _safe_bool(snapshot.get("can_claim", false)),
		"reward_rows": snapshot.get("reward_rows", []).duplicate(true) if snapshot.get("reward_rows", []) is Array else [],
		"reward_text": str(snapshot.get("reward_text", "")),
	}


func _daily_roulette_snapshot_from_state(state: Dictionary, current_reset_stamp: String) -> Dictionary:
	var pending_spin := _sanitize_daily_roulette_pending_spin(state.get("pending_spin", {}), current_reset_stamp)
	var already_claimed := str(state.get("last_spin_reset_stamp", "")).strip_edges() == current_reset_stamp and pending_spin.is_empty()
	var reward_rows := _daily_roulette_reward_rows()
	var reward_preview := _reward_rows_preview(reward_rows)
	return {
		"title": "DAILY ROULETTE",
		"daily_reset_stamp": current_reset_stamp,
		"last_spin_reset_stamp": str(state.get("last_spin_reset_stamp", "")).strip_edges(),
		"pending_spin": pending_spin,
		"has_pending_spin": not pending_spin.is_empty(),
		"can_spin": not already_claimed,
		"claimed": already_claimed,
		"already_claimed": already_claimed,
		"reward_list": _daily_roulette_reward_amounts(),
		"reward_rows": reward_rows,
		"reward_preview": reward_preview,
		"reward_text": _reward_grant_summary(reward_preview),
		"result_count": DAILY_ROULETTE_RESULT_COUNT,
		"win_count": DAILY_ROULETTE_REWARD_ROWS.size(),
		"seconds_until_reset": get_seconds_until_next_local_reset(_daily_profile_reset_hour()),
	}


func get_daily_roulette_snapshot() -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	var current_reset_stamp := get_local_daily_reset_stamp(_daily_profile_reset_hour())
	var state := _sanitize_daily_roulette_state(player_profile.get("daily_roulette_state", {}), current_reset_stamp)
	player_profile["daily_roulette_state"] = state
	return _daily_roulette_snapshot_from_state(state, current_reset_stamp)


func get_pending_daily_roulette_spin() -> Dictionary:
	var snapshot := get_daily_roulette_snapshot()
	var pending_spin := _sanitize_daily_roulette_pending_spin(snapshot.get("pending_spin", {}), str(snapshot.get("daily_reset_stamp", "")))
	if pending_spin.is_empty():
		return {}
	return _daily_roulette_pending_response(pending_spin, true)


func get_pending_daily_roulette_payload() -> Dictionary:
	return get_pending_daily_roulette_spin()


func _daily_roulette_pending_response(pending_spin: Dictionary, resumed: bool) -> Dictionary:
	var response := pending_spin.duplicate(true)
	response["ok"] = true
	response["title"] = "DAILY ROULETTE"
	response["body"] = "Daily roulette spin ready."
	response["pending_spin"] = pending_spin.duplicate(true)
	response["resumed_pending_spin"] = resumed
	response["is_win"] = _safe_bool(pending_spin.get("is_win", false))
	response["claimed"] = false
	response["already_claimed"] = false
	response["seconds_until_reset"] = get_seconds_until_next_local_reset(_daily_profile_reset_hour())
	return response


func _daily_roulette_claimed_response(current_reset_stamp: String) -> Dictionary:
	return {
		"ok": false,
		"title": "DAILY ROULETTE",
		"body": "Daily roulette reward already claimed for this daily reset.",
		"daily_reset_stamp": current_reset_stamp,
		"claimed": true,
		"already_claimed": true,
		"is_win": false,
		"reward_number": 0,
		"reward_amount": 0,
		"reward_list": _daily_roulette_reward_amounts(),
		"reward_grant": {},
		"pending_spin": {},
		"grants": [],
		"seconds_until_reset": get_seconds_until_next_local_reset(_daily_profile_reset_hour()),
	}


func _story_boss_roulette_claimed_stage_ids() -> Array:
	var claimed: Array = []
	var stored: Variant = quest_progress.get("boss_roulette_claimed_stage_ids", [])
	if stored is Array:
		for entry: Variant in stored:
			var stage_id := str(entry).strip_edges()
			if stage_id.is_empty() or claimed.has(stage_id):
				continue
			claimed.append(stage_id)
	return claimed


func _quest_config_is_story_boss_stage(battle_config: Dictionary) -> bool:
	if str(battle_config.get("mode_tag", "")).strip_edges().to_lower() != "quest":
		return false
	var progression := _as_dictionary(battle_config.get("progression", {}))
	var stage_number := _safe_int(progression.get("stage_number", battle_config.get("stage_number", 0)), 0)
	return stage_number == QuestCampaignCatalogScript.boss_stage_number()


func _sanitize_story_boss_roulette_pending_spin(value: Variant) -> Dictionary:
	var incoming := _as_dictionary(value)
	if incoming.is_empty():
		return {}
	var stage_id := str(incoming.get("stage_id", "")).strip_edges()
	if stage_id.is_empty():
		return {}
	var reward_number := _safe_int(incoming.get("reward_number", incoming.get("number", 0)), 0)
	if reward_number < 1 or reward_number > DAILY_ROULETTE_RESULT_COUNT:
		return {}
	var is_win := _daily_roulette_result_is_win(reward_number)
	var reward_grant := _daily_roulette_reward_row_for_number(reward_number) if is_win else {}
	if not reward_grant.is_empty():
		reward_grant["source"] = "story_boss_roulette"
	var reward_amount := maxi(_safe_int(reward_grant.get("amount", incoming.get("reward_amount", 0)), 0), 0) if is_win else 0
	var return_scene_path := str(incoming.get("return_scene_path", incoming.get("returnScenePath", "res://scenes/QuestStageScene.tscn"))).strip_edges()
	if return_scene_path == "":
		return_scene_path = "res://scenes/QuestStageScene.tscn"
	return {
		"reset_stamp": "",
		"started_unix": maxi(_safe_int(incoming.get("started_unix", 0), 0), 0),
		"reward_number": reward_number,
		"is_win": is_win,
		"reward_amount": reward_amount,
		"reward_list": _sanitize_daily_roulette_reward_list(incoming.get("reward_list", _daily_roulette_reward_amounts())),
		"reward_grant": reward_grant,
		"roulette_source": "story_boss",
		"stage_id": stage_id,
		"stage_name": str(incoming.get("stage_name", "")),
		"return_scene_path": return_scene_path,
		"allow_back": false,
	}


func _build_story_boss_roulette_pending_spin_for_number(battle_config: Dictionary, stage_id: String, reward_number: int) -> Dictionary:
	var pending := _build_daily_roulette_pending_spin_for_number("", reward_number)
	pending["roulette_source"] = "story_boss"
	pending["stage_id"] = stage_id
	pending["stage_name"] = str(battle_config.get("name", "Boss Stage"))
	pending["return_scene_path"] = str(battle_config.get("return_scene_path", "res://scenes/QuestStageScene.tscn"))
	pending["allow_back"] = false
	var reward_grant := _as_dictionary(pending.get("reward_grant", {})).duplicate(true)
	if not reward_grant.is_empty():
		reward_grant["source"] = "story_boss_roulette"
		pending["reward_grant"] = reward_grant
	return _sanitize_story_boss_roulette_pending_spin(pending)


func _build_story_boss_roulette_pending_spin(battle_config: Dictionary, stage_id: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return _build_story_boss_roulette_pending_spin_for_number(battle_config, stage_id, rng.randi_range(1, DAILY_ROULETTE_RESULT_COUNT))


func _maybe_queue_story_boss_roulette_spin(battle_config: Dictionary, stage_id: String, first_clear: bool) -> Dictionary:
	if not first_clear or stage_id.is_empty() or not _quest_config_is_story_boss_stage(battle_config):
		return {}
	var claimed := _story_boss_roulette_claimed_stage_ids()
	if claimed.has(stage_id):
		return {}
	var pending := _sanitize_story_boss_roulette_pending_spin(quest_progress.get("pending_story_boss_roulette_spin", {}))
	if not pending.is_empty():
		return pending
	pending = _build_story_boss_roulette_pending_spin(battle_config, stage_id)
	if pending.is_empty():
		return {}
	quest_progress["pending_story_boss_roulette_spin"] = pending
	return pending.duplicate(true)


func get_pending_story_boss_roulette_spin() -> Dictionary:
	var pending := _sanitize_story_boss_roulette_pending_spin(quest_progress.get("pending_story_boss_roulette_spin", {}))
	if pending.is_empty():
		quest_progress["pending_story_boss_roulette_spin"] = {}
		return {}
	quest_progress["pending_story_boss_roulette_spin"] = pending
	return pending.duplicate(true)


func get_pending_roulette_spin() -> Dictionary:
	var story_pending := get_pending_story_boss_roulette_spin()
	if not story_pending.is_empty():
		return story_pending
	return get_pending_daily_roulette_spin()


func has_pending_story_boss_roulette_spin() -> bool:
	return not get_pending_story_boss_roulette_spin().is_empty()


func complete_story_boss_roulette_spin() -> Dictionary:
	var pending_spin := get_pending_story_boss_roulette_spin()
	if pending_spin.is_empty():
		return {
			"ok": false,
			"title": "BOSS ROULETTE",
			"body": "No boss roulette spin is pending.",
			"not_started": true,
			"pending_spin": {},
			"grants": [],
		}
	var is_win := _safe_bool(pending_spin.get("is_win", false))
	var reward_grant := _as_dictionary(pending_spin.get("reward_grant", {})).duplicate(true)
	var granted_rewards := _apply_reward_rows([reward_grant]) if is_win else []
	if is_win and granted_rewards.is_empty():
		return {
			"ok": false,
			"title": "BOSS ROULETTE",
			"body": "Boss roulette reward could not be applied.",
			"error": "invalid_reward",
			"pending_spin": pending_spin.duplicate(true),
			"grants": [],
		}
	var stage_id := str(pending_spin.get("stage_id", "")).strip_edges()
	var claimed := _story_boss_roulette_claimed_stage_ids()
	if stage_id != "" and not claimed.has(stage_id):
		claimed.append(stage_id)
	quest_progress["boss_roulette_claimed_stage_ids"] = claimed
	quest_progress["pending_story_boss_roulette_spin"] = {}
	save_game()
	player_profile_changed.emit()
	quest_progress_changed.emit()
	if not granted_rewards.is_empty():
		_emit_reward_side_effects(granted_rewards)
	var reward_list: Array = pending_spin.get("reward_list", []).duplicate(true) if pending_spin.get("reward_list", []) is Array else _daily_roulette_reward_amounts()
	return {
		"ok": true,
		"title": "BOSS ROULETTE",
		"body": _reward_grant_summary(granted_rewards) if is_win else "No prize this time.",
		"reward_number": _safe_int(pending_spin.get("reward_number", 0), 0),
		"is_win": is_win,
		"reward_amount": _safe_int(pending_spin.get("reward_amount", 0), 0),
		"reward_list": reward_list,
		"reward_grant": reward_grant,
		"stage_id": stage_id,
		"roulette_source": "story_boss",
		"return_scene_path": str(pending_spin.get("return_scene_path", "res://scenes/QuestStageScene.tscn")),
		"pending_spin": {},
		"grants": granted_rewards,
	}


func _build_daily_roulette_pending_spin_for_number(current_reset_stamp: String, reward_number: int) -> Dictionary:
	var clamped_number := clampi(reward_number, 1, DAILY_ROULETTE_RESULT_COUNT)
	var is_win := _daily_roulette_result_is_win(clamped_number)
	var reward_grant := _daily_roulette_reward_row_for_number(clamped_number) if is_win else {}
	var reward_amount := maxi(_safe_int(reward_grant.get("amount", 0), 0), 0) if is_win else 0
	return {
		"reset_stamp": current_reset_stamp,
		"started_unix": int(Time.get_unix_time_from_system()),
		"reward_number": clamped_number,
		"is_win": is_win,
		"reward_amount": reward_amount,
		"reward_list": _daily_roulette_reward_amounts(),
		"reward_grant": reward_grant,
	}


func _build_daily_roulette_pending_spin(current_reset_stamp: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return _build_daily_roulette_pending_spin_for_number(current_reset_stamp, rng.randi_range(1, DAILY_ROULETTE_RESULT_COUNT))


func arm_daily_roulette_scene() -> Dictionary:
	_daily_roulette_scene_armed = true
	return get_daily_roulette_snapshot()


func consume_daily_roulette_scene_arm() -> bool:
	var was_armed := _daily_roulette_scene_armed
	_daily_roulette_scene_armed = false
	return was_armed


func start_daily_roulette_spin() -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	var current_reset_stamp := get_local_daily_reset_stamp(_daily_profile_reset_hour())
	var state := _sanitize_daily_roulette_state(player_profile.get("daily_roulette_state", {}), current_reset_stamp)
	var pending_spin := _sanitize_daily_roulette_pending_spin(state.get("pending_spin", {}), current_reset_stamp)
	if not pending_spin.is_empty():
		player_profile["daily_roulette_state"] = state
		return _daily_roulette_pending_response(pending_spin, true)
	if str(state.get("last_spin_reset_stamp", "")).strip_edges() == current_reset_stamp:
		state["pending_spin"] = {}
		player_profile["daily_roulette_state"] = state
		return _daily_roulette_claimed_response(current_reset_stamp)
	pending_spin = _build_daily_roulette_pending_spin(current_reset_stamp)
	state["pending_spin"] = pending_spin
	player_profile["daily_roulette_state"] = state
	save_game()
	player_profile_changed.emit()
	return _daily_roulette_pending_response(pending_spin, false)


func complete_daily_roulette_spin() -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	var current_reset_stamp := get_local_daily_reset_stamp(_daily_profile_reset_hour())
	var state := _sanitize_daily_roulette_state(player_profile.get("daily_roulette_state", {}), current_reset_stamp)
	var pending_spin := _sanitize_daily_roulette_pending_spin(state.get("pending_spin", {}), current_reset_stamp)
	if pending_spin.is_empty():
		if str(state.get("last_spin_reset_stamp", "")).strip_edges() == current_reset_stamp:
			player_profile["daily_roulette_state"] = state
			return _daily_roulette_claimed_response(current_reset_stamp)
		player_profile["daily_roulette_state"] = state
		return {
			"ok": false,
			"title": "DAILY ROULETTE",
			"body": "Start a daily roulette spin before claiming the reward.",
			"not_started": true,
			"daily_reset_stamp": current_reset_stamp,
			"reward_list": _daily_roulette_reward_amounts(),
			"pending_spin": {},
			"grants": [],
		}
	var is_win := _safe_bool(pending_spin.get("is_win", false))
	var reward_grant := _as_dictionary(pending_spin.get("reward_grant", {})).duplicate(true)
	var granted_rewards := _apply_reward_rows([reward_grant]) if is_win else []
	if is_win and granted_rewards.is_empty():
		return {
			"ok": false,
			"title": "DAILY ROULETTE",
			"body": "Daily roulette reward could not be applied.",
			"error": "invalid_reward",
			"pending_spin": pending_spin.duplicate(true),
			"grants": [],
		}
	state["last_spin_reset_stamp"] = current_reset_stamp
	state["pending_spin"] = {}
	player_profile["daily_roulette_state"] = state
	save_game()
	player_profile_changed.emit()
	if not granted_rewards.is_empty():
		_emit_reward_side_effects(granted_rewards)
	var reward_list: Array = pending_spin.get("reward_list", []).duplicate(true) if pending_spin.get("reward_list", []) is Array else _daily_roulette_reward_amounts()
	return {
		"ok": true,
		"title": "DAILY ROULETTE",
		"body": _reward_grant_summary(granted_rewards) if is_win else "No prize this time.",
		"daily_reset_stamp": current_reset_stamp,
		"reward_number": _safe_int(pending_spin.get("reward_number", 0), 0),
		"is_win": is_win,
		"reward_amount": _safe_int(pending_spin.get("reward_amount", 0), 0),
		"reward_list": reward_list,
		"reward_grant": reward_grant,
		"grants": granted_rewards,
		"snapshot": _daily_roulette_snapshot_from_state(state, current_reset_stamp),
	}


func get_shop_purchase_counts() -> Array:
	return _sanitize_numeric_array(player_profile.get("shop_purchase_counts", []), 6, 0, 0)


func claim_attendance_calendar_reward() -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	var event := _active_attendance_calendar_event()
	if event.is_empty():
		return {
			"ok": false,
			"title": "DAILY EVENT",
			"body": "Attendance calendar data is unavailable.",
			"error": "missing_event",
			"grants": [],
		}
	var reset_stamp := get_local_daily_reset_stamp(_daily_profile_reset_hour())
	var attendance_state := _attendance_calendar_normalize_state(event, reset_stamp)
	var snapshot := _attendance_calendar_snapshot_from_state(event, attendance_state, reset_stamp)
	if not _safe_bool(snapshot.get("can_claim", false)):
		return {
			"ok": false,
			"title": str(snapshot.get("title", "Daily Event")).to_upper(),
			"body": "Daily event reward already claimed for this daily reset.",
			"already_claimed": true,
			"claimed": true,
			"grants": [],
			"snapshot": snapshot,
			"seconds_until_reset": _safe_int(snapshot.get("seconds_until_reset", 0), 0),
		}
	var current_day := clampi(_safe_int(snapshot.get("current_claim_day", 1), 1), 1, _attendance_calendar_total_days(event))
	var reward_rows: Array = snapshot.get("reward_rows", []).duplicate(true) if snapshot.get("reward_rows", []) is Array else []
	var granted_rewards: Array = _apply_reward_rows(reward_rows)
	if granted_rewards.is_empty():
		return {
			"ok": false,
			"title": str(snapshot.get("title", "Daily Event")).to_upper(),
			"body": "Attendance reward could not be applied.",
			"error": "invalid_reward",
			"grants": [],
			"snapshot": snapshot,
		}
	var total_days := _attendance_calendar_total_days(event)
	var claimed_days: Array = (attendance_state.get("cycle_claimed_days", []) as Array).duplicate(true) if attendance_state.get("cycle_claimed_days", []) is Array else []
	if not claimed_days.has(current_day):
		claimed_days.append(current_day)
	claimed_days.sort()
	attendance_state["event_id"] = str(event.get("id", ""))
	attendance_state["cycle_key"] = _attendance_calendar_cycle_key()
	attendance_state["current_day"] = 0 if current_day >= total_days else current_day
	attendance_state["cycle_claimed_days"] = claimed_days
	attendance_state["last_claimed_day"] = current_day
	attendance_state["last_claim_reset_stamp"] = reset_stamp
	attendance_state["total_claims"] = _safe_int(attendance_state.get("total_claims", 0), 0) + 1
	player_profile["attendance_state"] = attendance_state
	register_system_event("attendance_check_in", 1)
	save_game()
	player_profile_changed.emit()
	_emit_reward_side_effects(granted_rewards)
	var updated_snapshot := _attendance_calendar_snapshot_from_state(event, attendance_state, reset_stamp)
	var gem_total := 0
	for grant_variant in granted_rewards:
		var grant: Dictionary = _as_dictionary(grant_variant)
		if str(grant.get("profile_key", "")) == "gems":
			gem_total += _safe_int(grant.get("amount", 0), 0)
	return {
		"ok": true,
		"title": str(snapshot.get("title", "Daily Event")).to_upper(),
		"body": "Day %d / %d\n\n%s" % [
			current_day,
			total_days,
			_reward_grant_summary(granted_rewards)
		],
		"claimed_day": current_day,
		"cycle_size": total_days,
		"gems": gem_total,
		"grants": granted_rewards,
		"reward_rows": reward_rows,
		"snapshot": updated_snapshot,
	}


func claim_shop_free_gems(_amount: int = 150) -> Dictionary:
	refresh_time_gated_profile_state(false, false)
	var reset_stamp := get_local_daily_reset_stamp(_daily_profile_reset_hour())
	var source := _shop_free_gems_source(_amount)
	if has_claimed_shop_free_pack():
		return {
			"ok": false,
			"title": str(source.get("label", "Shop Daily Bonus")).to_upper(),
			"body": "Daily shop bonus already claimed for this daily reset.",
			"already_claimed": true,
			"claimed": true,
			"gems": 0,
			"grants": [],
			"snapshot": get_shop_free_gems_snapshot(),
			"seconds_until_reset": get_seconds_until_next_local_reset(_daily_profile_reset_hour()),
		}
	var reward_rows := [_shop_free_gems_reward_row(_amount)]
	var granted_rewards: Array = _apply_reward_rows(reward_rows)
	if granted_rewards.is_empty():
		return {
			"ok": false,
			"title": str(source.get("label", "Shop Daily Bonus")).to_upper(),
			"body": "Daily shop bonus could not be applied.",
			"error": "invalid_reward",
			"gems": 0,
			"grants": [],
			"snapshot": get_shop_free_gems_snapshot(),
		}
	player_profile["shop_free_claimed"] = true
	player_profile["shop_free_claim_reset_stamp"] = reset_stamp
	register_system_event("shop_free_claim", 1)
	save_game()
	player_profile_changed.emit()
	_emit_reward_side_effects(granted_rewards)
	var gem_total := 0
	for grant_variant in granted_rewards:
		var grant: Dictionary = _as_dictionary(grant_variant)
		if str(grant.get("profile_key", "")) == "gems":
			gem_total += _safe_int(grant.get("amount", 0), 0)
	return {
		"ok": true,
		"title": str(source.get("label", "Shop Daily Bonus")).to_upper(),
		"body": _reward_grant_summary(granted_rewards),
		"gems": gem_total,
		"grants": granted_rewards,
		"reward_rows": reward_rows,
		"snapshot": get_shop_free_gems_snapshot(),
		"daily_reset_stamp": reset_stamp,
		"seconds_until_reset": get_seconds_until_next_local_reset(_daily_profile_reset_hour()),
	}


func purchase_shop_gem_pack(_pack_index: int, _gem_amount: int) -> Dictionary:
	return {
		"title": "SHOP",
		"body": "Direct gem purchases are disabled in the offline build. Premium gems come from quests and timed reward lanes instead.",
		"disabled_offline": true,
	}


func set_username(username: String) -> void:
	var previous_username := str(player_profile.get("username", "Player")).strip_edges()
	var clean_username := username.strip_edges()
	if clean_username == "":
		clean_username = "Player"
	player_profile["username"] = clean_username.substr(0, 24)
	_sync_player_name_to_social_state(previous_username, str(player_profile.get("username", "Player")))
	save_game()
	player_profile_changed.emit()
	social_state_changed.emit()


func set_profile_picture_path(path: String) -> void:
	var normalized_path := str(path).replace("\\", "/")
	if normalized_path == "":
		normalized_path = str(DEFAULT_PLAYER_PROFILE.get("profile_picture_path", ""))
	if normalized_path != "" and not ResourceLoader.exists(normalized_path):
		normalized_path = str(DEFAULT_PLAYER_PROFILE.get("profile_picture_path", ""))
	player_profile["profile_picture_path"] = normalized_path
	save_game()
	player_profile_changed.emit()


func set_profile_avatar_card(owned_id: int, catalog_id: int = 0) -> bool:
	var owned_card := get_owned_card_by_id(owned_id)
	if owned_card.is_empty():
		return set_profile_avatar_catalog(catalog_id)
	var resolved_catalog_id := _profile_avatar_catalog_id_from_card(owned_card)
	if resolved_catalog_id <= 0:
		resolved_catalog_id = catalog_id
	if resolved_catalog_id <= 0:
		return false
	player_profile["profile_avatar_owned_id"] = owned_id
	player_profile["profile_avatar_catalog_id"] = resolved_catalog_id
	save_game()
	player_profile_changed.emit()
	return true


func set_profile_avatar_catalog(catalog_id: int) -> bool:
	var resolved_catalog_id := maxi(catalog_id, 0)
	if resolved_catalog_id <= 0:
		return false
	var catalog_card := card_catalog.find_card_by_id(resolved_catalog_id)
	if catalog_card.is_empty():
		return false
	player_profile["profile_avatar_owned_id"] = -1
	player_profile["profile_avatar_catalog_id"] = resolved_catalog_id
	save_game()
	player_profile_changed.emit()
	return true


func _profile_avatar_catalog_id_from_card(card: Dictionary) -> int:
	if card.is_empty():
		return 0
	var enriched := card_catalog.enrich_owned_card(card)
	return maxi(_safe_int(enriched.get("catalog_id", enriched.get("asset_id", enriched.get("id", 0))), 0), 0)


func _find_owned_card_by_catalog_id(catalog_id: int) -> Dictionary:
	if catalog_id <= 0:
		return {}
	for card in owned_cards:
		var card_dict := _as_dictionary(card)
		if _profile_avatar_catalog_id_from_card(card_dict) == catalog_id:
			return card_dict.duplicate(true)
	return {}


func _profile_avatar_fallback_card() -> Dictionary:
	for party_card in active_party:
		if party_card is Dictionary:
			var resolved_party_card := get_owned_card_by_id(_safe_int((party_card as Dictionary).get("id", -1), -1))
			if not resolved_party_card.is_empty():
				return resolved_party_card
	for card in owned_cards:
		var card_dict := _as_dictionary(card)
		if not card_dict.is_empty():
			return card_dict.duplicate(true)
	return {}


func _repair_profile_avatar_state() -> bool:
	var original_owned_id := _safe_int(player_profile.get("profile_avatar_owned_id", -1), -1)
	var original_catalog_id := _safe_int(player_profile.get("profile_avatar_catalog_id", 0), 0)
	var owned_id := original_owned_id
	var catalog_id := original_catalog_id
	if owned_id > 0:
		var owned_card := get_owned_card_by_id(owned_id)
		if not owned_card.is_empty():
			var actual_catalog_id := _profile_avatar_catalog_id_from_card(owned_card)
			if actual_catalog_id > 0:
				catalog_id = actual_catalog_id
				player_profile["profile_avatar_owned_id"] = owned_id
				player_profile["profile_avatar_catalog_id"] = catalog_id
				return owned_id != original_owned_id or catalog_id != original_catalog_id
	if catalog_id > 0:
		var matching_card := _find_owned_card_by_catalog_id(catalog_id)
		if not matching_card.is_empty():
			owned_id = _safe_int(matching_card.get("id", -1), -1)
			player_profile["profile_avatar_owned_id"] = owned_id
			player_profile["profile_avatar_catalog_id"] = catalog_id
			return owned_id != original_owned_id or catalog_id != original_catalog_id
		if not card_catalog.find_card_by_id(catalog_id).is_empty():
			player_profile["profile_avatar_owned_id"] = -1
			player_profile["profile_avatar_catalog_id"] = catalog_id
			return original_owned_id != -1 or catalog_id != original_catalog_id
	var fallback_card := _profile_avatar_fallback_card()
	if not fallback_card.is_empty():
		owned_id = _safe_int(fallback_card.get("id", -1), -1)
		catalog_id = _profile_avatar_catalog_id_from_card(fallback_card)
		if owned_id > 0 and catalog_id > 0:
			player_profile["profile_avatar_owned_id"] = owned_id
			player_profile["profile_avatar_catalog_id"] = catalog_id
			return owned_id != original_owned_id or catalog_id != original_catalog_id
	player_profile["profile_avatar_owned_id"] = -1
	player_profile["profile_avatar_catalog_id"] = 0
	return original_owned_id != -1 or original_catalog_id != 0


func complete_profile_setup(
	username: String,
	profile_picture_path: String,
	profile_avatar_owned_id: int = -1,
	profile_avatar_catalog_id: int = 0
) -> void:
	var previous_username := str(player_profile.get("username", "Player")).strip_edges()
	var clean_username := username.strip_edges()
	if clean_username == "":
		clean_username = str(DEFAULT_PLAYER_PROFILE.get("username", "Player"))
	var normalized_path := str(profile_picture_path).replace("\\", "/")
	if normalized_path == "":
		normalized_path = str(DEFAULT_PLAYER_PROFILE.get("profile_picture_path", ""))
	if normalized_path != "" and not ResourceLoader.exists(normalized_path):
		normalized_path = str(DEFAULT_PLAYER_PROFILE.get("profile_picture_path", ""))
	player_profile["username"] = clean_username.substr(0, 24)
	player_profile["profile_picture_path"] = normalized_path
	if profile_avatar_owned_id > 0:
		var avatar_card := get_owned_card_by_id(profile_avatar_owned_id)
		if not avatar_card.is_empty():
			player_profile["profile_avatar_owned_id"] = profile_avatar_owned_id
			player_profile["profile_avatar_catalog_id"] = _profile_avatar_catalog_id_from_card(avatar_card)
		elif profile_avatar_catalog_id > 0 and not card_catalog.find_card_by_id(profile_avatar_catalog_id).is_empty():
			player_profile["profile_avatar_owned_id"] = -1
			player_profile["profile_avatar_catalog_id"] = profile_avatar_catalog_id
	elif profile_avatar_catalog_id > 0:
		player_profile["profile_avatar_owned_id"] = -1
		player_profile["profile_avatar_catalog_id"] = profile_avatar_catalog_id
	_repair_profile_avatar_state()
	player_profile["profile_setup_complete"] = true
	_sync_player_name_to_social_state(previous_username, str(player_profile.get("username", "Player")))
	save_game()
	player_profile_changed.emit()
	social_state_changed.emit()


func _sync_player_name_to_social_state(previous_name: String, updated_name: String) -> void:
	var old_name := previous_name.strip_edges()
	var new_name := updated_name.strip_edges()
	if new_name == "":
		return
	var guild_changed := false
	var guild_info := _as_dictionary(guild_state.get("guild", {})).duplicate(true)
	if not guild_info.is_empty():
		var master_name := str(guild_info.get("master_name", "")).strip_edges()
		if master_name == "" or (old_name != "" and master_name == old_name):
			guild_info["master_name"] = new_name
			guild_changed = true
		var founder_name := str(guild_info.get("founder_name", "")).strip_edges()
		if founder_name == "" or (old_name != "" and founder_name == old_name):
			guild_info["founder_name"] = new_name
			guild_changed = true
		if guild_changed:
			guild_state["guild"] = guild_info
	var members_variant: Variant = guild_state.get("members", [])
	if members_variant is Array:
		var updated_members: Array = (members_variant as Array).duplicate(true)
		var member_changed := false
		for index: int in range(updated_members.size()):
			var member := _as_dictionary(updated_members[index]).duplicate(true)
			if member.is_empty():
				continue
			var member_name := str(member.get("name", "")).strip_edges()
			var member_role := str(member.get("role", "")).to_upper()
			if member_name == new_name:
				continue
			if old_name != "" and member_name == old_name:
				member["name"] = new_name
				updated_members[index] = member
				member_changed = true
				continue
			if member_role == "MASTER" and member_name == "":
				member["name"] = new_name
				updated_members[index] = member
				member_changed = true
		if member_changed:
			guild_state["members"] = updated_members


func _load_seed_data() -> Dictionary:
	if not FileAccess.file_exists(SEED_DATA_PATH):
		return {}
	var file := FileAccess.open(SEED_DATA_PATH, FileAccess.READ)
	if file == null:
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	return parsed if parsed is Dictionary else {}


func _load_save_data() -> Dictionary:
	_loaded_save_needs_resave = false
	var live_exists := FileAccess.file_exists(SAVE_DATA_PATH)
	var live_raw_text := FileAccess.get_file_as_string(SAVE_DATA_PATH) if live_exists else ""
	var live_state := _json_dictionary_from_text(live_raw_text)
	var loaded_state: Dictionary = {}
	var loaded_raw_text := ""
	if not live_state.is_empty():
		loaded_state = live_state
		loaded_raw_text = live_raw_text
	else:
		if live_exists:
			_quarantine_invalid_save_text("live", live_raw_text)
		var backup_exists := FileAccess.file_exists(SAVE_BACKUP_PATH)
		var backup_raw_text := FileAccess.get_file_as_string(SAVE_BACKUP_PATH) if backup_exists else ""
		var backup_state := _json_dictionary_from_text(backup_raw_text)
		if backup_state.is_empty():
			if backup_exists:
				_quarantine_invalid_save_text("backup", backup_raw_text)
			if live_exists or backup_exists:
				push_warning("Unable to recover a valid save from %s or %s." % [_resolve_persist_path(SAVE_DATA_PATH), _resolve_persist_path(SAVE_BACKUP_PATH)])
			return {}
		push_warning("Active save was missing or invalid. Restoring from backup.")
		if not _write_text_to_path_atomically(SAVE_DATA_PATH, backup_raw_text):
			push_warning("Backup save loaded, but the live save could not be rewritten.")
			_loaded_save_needs_resave = true
		loaded_state = backup_state
		loaded_raw_text = backup_raw_text
	var loaded_version := _extract_save_version(loaded_state)
	var migrated_state := migrate_save_data(loaded_state)
	var loaded_json := JSON.stringify(loaded_state, "\t")
	var migrated_json := JSON.stringify(migrated_state, "\t")
	if loaded_json != migrated_json:
		_backup_save_text(loaded_raw_text)
		_loaded_save_needs_resave = true
	_apply_save_metadata(migrated_state, loaded_version)
	return migrated_state


func save_game() -> void:
	if _safe_bool(get_meta(TEST_DISABLE_SAVE_META, false)):
		return
	_backup_current_save()
	var state := _build_save_state_snapshot()
	if not _write_json_dictionary_to_path(SAVE_DATA_PATH, state):
		push_warning("Unable to save player state to %s." % SAVE_DATA_PATH)
		return
	_loaded_save_needs_resave = false


func compact_and_repair_save() -> Dictionary:
	return _compact_and_repair_save()


func _compact_and_repair_save() -> Dictionary:
	if _safe_bool(get_meta(TEST_DISABLE_SAVE_META, false)):
		return {
			"ok": false,
			"error": "persistence_disabled",
			"active_path": _resolve_persist_path(SAVE_DATA_PATH),
			"backup_path": _resolve_persist_path(SAVE_BACKUP_PATH),
		}
	var owned_id_repairs := _repair_current_owned_card_inventory_ids()
	var had_active_save := FileAccess.file_exists(SAVE_DATA_PATH)
	var before_text := FileAccess.get_file_as_string(SAVE_DATA_PATH) if had_active_save else ""
	var backup_written := false
	if had_active_save:
		backup_written = _backup_current_save()
		if not backup_written:
			return {
				"ok": false,
				"error": "backup_failed",
				"active_path": _resolve_persist_path(SAVE_DATA_PATH),
				"backup_path": _resolve_persist_path(SAVE_BACKUP_PATH),
			}
	var state := _build_save_state_snapshot()
	var save_text := JSON.stringify(state, "\t")
	if not _write_text_to_path_atomically(SAVE_DATA_PATH, save_text):
		push_warning("Unable to compact and repair player state at %s." % SAVE_DATA_PATH)
		return {
			"ok": false,
			"error": "write_failed",
			"active_path": _resolve_persist_path(SAVE_DATA_PATH),
			"backup_path": _resolve_persist_path(SAVE_BACKUP_PATH),
			"backup_written": backup_written,
		}
	_loaded_save_needs_resave = false
	var saved_owned_cards: Array = state.get("owned_cards", []) if state.get("owned_cards", []) is Array else []
	return {
		"ok": true,
		"active_path": _resolve_persist_path(SAVE_DATA_PATH),
		"backup_path": _resolve_persist_path(SAVE_BACKUP_PATH),
		"backup_written": backup_written,
		"had_active_save": had_active_save,
		"owned_card_count": saved_owned_cards.size(),
		"owned_id_repairs": owned_id_repairs,
		"before_bytes": before_text.to_utf8_buffer().size(),
		"after_bytes": save_text.to_utf8_buffer().size(),
	}


func migrate_save_data(save: Dictionary) -> Dictionary:
	var migrated: Dictionary = save.duplicate(true)
	var loaded_version := _extract_save_version(migrated)
	var working_version := loaded_version
	var guard := 0
	while working_version < SAVE_VERSION and guard < 16:
		match working_version:
			0:
				migrated = _migrate_save_v0_to_v1(migrated)
				working_version = 1
			1:
				migrated = _migrate_save_v1_to_v2(migrated)
				working_version = 2
			2:
				migrated = _migrate_save_v2_to_v3(migrated)
				working_version = 3
			3:
				migrated = _migrate_save_v3_to_v4(migrated)
				working_version = 4
			4:
				migrated = _migrate_save_v4_to_v5(migrated)
				working_version = 5
			5:
				migrated = _migrate_save_v5_to_v6(migrated)
				working_version = 6
			6:
				migrated = _migrate_save_v6_to_v7(migrated)
				working_version = 7
			7:
				migrated = _migrate_save_v7_to_v8(migrated)
				working_version = 8
			8:
				migrated = _migrate_save_v8_to_v9(migrated)
				working_version = 9
			9:
				migrated = _migrate_save_v9_to_v10(migrated)
				working_version = 10
			10:
				migrated = _migrate_save_v10_to_v11(migrated)
				working_version = 11
			11:
				migrated = _migrate_save_v11_to_v12(migrated)
				working_version = 12
			12:
				migrated = _migrate_save_v12_to_v13(migrated)
				working_version = 13
			13:
				migrated = _migrate_save_v13_to_v14(migrated)
				working_version = 14
			_:
				working_version = SAVE_VERSION
		guard += 1
	migrated["version"] = SAVE_VERSION
	_finalize_migrated_save_metadata(migrated, loaded_version)
	return migrated


func _build_save_state_snapshot() -> Dictionary:
	_repair_current_owned_card_inventory_ids()
	refresh_time_gated_profile_state(false, false)
	_refresh_equipment_profile_counts()
	_repair_profile_avatar_state()
	_ensure_save_metadata()
	var updated_at_unix := int(Time.get_unix_time_from_system())
	var active_party_ids: Array = []
	for card in active_party:
		active_party_ids.append(int(card.get("id", -1)) if card is Dictionary else -1)
	if not battle_party.is_empty():
		_persist_battle_party_ids_to_state()
	var persisted_new_card_ids: Array = []
	for new_id in newly_acquired_card_ids:
		var card_id := int(new_id)
		if card_id <= 0:
			continue
		if _owned_card_id_exists(card_id) and not persisted_new_card_ids.has(card_id):
			persisted_new_card_ids.append(card_id)
	newly_acquired_card_ids = persisted_new_card_ids
	var state := {
		"version": SAVE_VERSION,
		"save_guid": save_guid,
		"created_at": save_created_at,
		"created_at_unix": save_created_at_unix,
		"updated_at": _current_save_timestamp(),
		"updated_at_unix": updated_at_unix,
		"owned_card_save_format": OWNED_CARD_SAVE_FORMAT,
		"player_profile": player_profile.duplicate(true),
		"owned_cards": _owned_cards_save_snapshot(),
		"newly_acquired_card_ids": persisted_new_card_ids,
		"active_party": active_party_ids,
		"hellgate_party": _social_party_ids(hellgate_party),
		"guild_party": _social_party_ids(guild_party),
		"guild_explorer_party": _social_party_ids(guild_explorer_party),
		"hellgate_state": hellgate_state.duplicate(true),
		"guild_state": guild_state.duplicate(true),
		"quest_progress": _quest_progress_save_snapshot(),
		"owned_equipment": _duplicate_equipment_inventory(owned_equipment),
		"equipped_items": equipped_items_by_card_id.duplicate(true),
	}
	if save_last_loaded_version >= 0 and save_last_loaded_version < SAVE_VERSION:
		state["last_migrated_from_version"] = save_last_loaded_version
	return state


func _quest_progress_save_snapshot() -> Dictionary:
	var snapshot := quest_progress.duplicate(true)
	snapshot["pending_nav_context"] = {}
	snapshot["pending_return_context"] = {}
	return snapshot


func _extract_save_version(state_data: Dictionary) -> int:
	return maxi(_safe_int(state_data.get("version", state_data.get("save_version", 0)), 0), 0)


func _migrate_save_v0_to_v1(state_data: Dictionary) -> Dictionary:
	var migrated := state_data.duplicate(true)
	migrated["version"] = 1
	return migrated


func _migrate_save_v1_to_v2(state_data: Dictionary) -> Dictionary:
	var migrated := state_data.duplicate(true)
	if not migrated.has("active_party") and migrated.has("starting_party"):
		migrated["active_party"] = migrated.get("starting_party", []).duplicate(true) if migrated.get("starting_party", []) is Array else []
	if not migrated.has("owned_equipment"):
		for key in ["owned_items", "equipment_inventory"]:
			var inventory_value: Variant = migrated.get(key, [])
			if inventory_value is Array:
				migrated["owned_equipment"] = (inventory_value as Array).duplicate(true)
				break
	if not migrated.has("equipped_items"):
		for key in ["equipment_by_card_id", "card_equipment"]:
			var mapping_value: Variant = migrated.get(key, {})
			if mapping_value is Dictionary:
				migrated["equipped_items"] = (mapping_value as Dictionary).duplicate(true)
				break
	return migrated


func _migrate_save_v2_to_v3(state_data: Dictionary) -> Dictionary:
	var migrated := state_data.duplicate(true)
	var profile: Variant = migrated.get("player_profile", {})
	if profile is Dictionary:
		var profile_dict := (profile as Dictionary).duplicate(true)
		if not profile_dict.has("debug_tools_enabled"):
			profile_dict["debug_tools_enabled"] = false
		migrated["player_profile"] = profile_dict
	migrated["version"] = 3
	return migrated


func _migrate_save_v3_to_v4(state_data: Dictionary) -> Dictionary:
	var migrated := state_data.duplicate(true)
	var profile := _as_dictionary(migrated.get("player_profile", {})).duplicate(true)
	for key in [
		"account_levelup_seen_level",
		"pending_account_levelup_notice",
		"daily_key",
		"daily_key_cap",
		"daily_key_last_reset_stamp",
		"daily_dungeon_state",
		"shop_free_claim_reset_stamp",
		"daily_mission_state",
		"weekly_mission_state",
		"achievement_state",
		"attendance_state",
		"activity_totals",
		"battle_reward_state",
		"battle_mode_state",
		"hellgate_reward_state",
		"worldboss_raid_state",
		"summon_banner_state",
		"notice_latest_read_id",
		"event_banner_collapsed",
		"main_menu_music_id",
		"music_volume",
		"sound_volume",
		"profile_picture_path",
		"profile_setup_complete",
	]:
		if not profile.has(key):
			var default_value: Variant = DEFAULT_PLAYER_PROFILE.get(key)
			profile[key] = default_value.duplicate(true) if default_value is Array or default_value is Dictionary else default_value
	for push_key_variant in PUSH_NOTIFICATION_PROFILE_KEYS:
		var push_key := str(push_key_variant)
		if not profile.has(push_key):
			profile[push_key] = _safe_bool(profile.get("push_all", DEFAULT_PLAYER_PROFILE.get(push_key, true)))
	profile["daily_dungeon_state"] = _sanitize_daily_dungeon_state(profile.get("daily_dungeon_state", {}))
	profile["daily_mission_state"] = _sanitize_daily_mission_state(profile.get("daily_mission_state", {}))
	profile["weekly_mission_state"] = _sanitize_weekly_mission_state(profile.get("weekly_mission_state", {}))
	profile["achievement_state"] = _sanitize_achievement_state(profile.get("achievement_state", {}))
	profile["attendance_state"] = _sanitize_attendance_state(profile.get("attendance_state", {}))
	profile["activity_totals"] = _sanitize_activity_totals(profile.get("activity_totals", {}))
	profile["battle_reward_state"] = _sanitize_battle_reward_state(profile.get("battle_reward_state", {}))
	profile["battle_mode_state"] = _sanitize_battle_mode_state(profile.get("battle_mode_state", {}))
	profile["hellgate_reward_state"] = _sanitize_hellgate_reward_state(profile.get("hellgate_reward_state", {}))
	profile["worldboss_raid_state"] = _sanitize_worldboss_raid_state(profile.get("worldboss_raid_state", {}))
	profile["summon_banner_state"] = _sanitize_summon_banner_state_map(profile.get("summon_banner_state", {}))
	migrated["player_profile"] = profile
	migrated["version"] = 4
	return migrated


func _migrate_save_v4_to_v5(state_data: Dictionary) -> Dictionary:
	var migrated := state_data.duplicate(true)
	var profile := _as_dictionary(migrated.get("player_profile", {})).duplicate(true)
	if not profile.has("daily_roulette_state"):
		profile["daily_roulette_state"] = DEFAULT_PLAYER_PROFILE["daily_roulette_state"].duplicate(true)
	profile["daily_roulette_state"] = _sanitize_daily_roulette_state(profile.get("daily_roulette_state", {}))
	migrated["player_profile"] = profile
	migrated["version"] = 5
	return migrated


func _migrate_save_v5_to_v6(state_data: Dictionary) -> Dictionary:
	var migrated := state_data.duplicate(true)
	var profile := _as_dictionary(migrated.get("player_profile", {})).duplicate(true)
	if not profile.has("friend_point"):
		var seeded_state := _sanitize_social_friends_state(profile.get("social_friends_state", {}))
		var seeded_player := _as_dictionary(seeded_state.get("player", {}))
		profile["friend_point"] = maxi(_safe_int(seeded_player.get("friend_point", DEFAULT_PLAYER_PROFILE.get("friend_point", 0)), 0), 0)
	if not profile.has("social_friends_state"):
		profile["social_friends_state"] = {}
	profile["social_friends_state"] = _sanitize_social_friends_state(profile.get("social_friends_state", {}))
	var social_player := _as_dictionary(profile["social_friends_state"].get("player", {})).duplicate(true)
	social_player["friend_point"] = maxi(_safe_int(profile.get("friend_point", 0), 0), 0)
	profile["social_friends_state"]["player"] = social_player
	migrated["player_profile"] = profile
	migrated["version"] = 6
	return migrated


func _migrate_save_v6_to_v7(state_data: Dictionary) -> Dictionary:
	var migrated := state_data.duplicate(true)
	var profile := _as_dictionary(migrated.get("player_profile", {})).duplicate(true)
	profile["monster_discovery_state"] = _sanitize_monster_discovery_state(profile.get("monster_discovery_state", {}))
	migrated["player_profile"] = profile
	migrated["version"] = 7
	return migrated


func _migrate_save_v7_to_v8(state_data: Dictionary) -> Dictionary:
	var migrated := state_data.duplicate(true)
	var profile := _as_dictionary(migrated.get("player_profile", {})).duplicate(true)
	if not profile.has("profile_avatar_owned_id"):
		profile["profile_avatar_owned_id"] = DEFAULT_PLAYER_PROFILE["profile_avatar_owned_id"]
	if not profile.has("profile_avatar_catalog_id"):
		profile["profile_avatar_catalog_id"] = DEFAULT_PLAYER_PROFILE["profile_avatar_catalog_id"]
	migrated["player_profile"] = profile
	migrated["version"] = 8
	return migrated


func _migrate_save_v8_to_v9(state_data: Dictionary) -> Dictionary:
	var migrated := state_data.duplicate(true)
	var profile := _as_dictionary(migrated.get("player_profile", {})).duplicate(true)
	for key in [
		"online_social_enabled",
		"online_social_consent_version",
		"online_social_consent_at_unix",
		"online_social_friend_code",
		"online_social_last_sync_unix",
		"online_social_last_status",
		"online_social_cache_schema_version",
		"online_social_auto_refresh_enabled",
	]:
		if not profile.has(key):
			var default_value: Variant = DEFAULT_PLAYER_PROFILE.get(key)
			profile[key] = default_value
	migrated["player_profile"] = profile
	migrated["version"] = 9
	return migrated


func _migrate_save_v9_to_v10(state_data: Dictionary) -> Dictionary:
	var migrated := state_data.duplicate(true)
	var profile := _as_dictionary(migrated.get("player_profile", {})).duplicate(true)
	var profile_level := maxi(_safe_int(profile.get("level", 1), 1), 1)
	profile["stamina_state"] = _sanitize_stamina_state(profile.get("stamina_state", {}), 0, _stamina_caps_for_level(profile_level))
	migrated["player_profile"] = profile
	migrated["version"] = 10
	return migrated


func _migrate_save_v10_to_v11(state_data: Dictionary) -> Dictionary:
	var migrated := state_data.duplicate(true)
	var profile := _as_dictionary(migrated.get("player_profile", {})).duplicate(true)
	var profile_level := maxi(_safe_int(profile.get("level", 1), 1), 1)
	profile["stamina_state"] = _sanitize_stamina_state(profile.get("stamina_state", {}), 0, _stamina_caps_for_level(profile_level))
	migrated["player_profile"] = profile
	migrated["version"] = 11
	return migrated


func _migrate_save_v11_to_v12(state_data: Dictionary) -> Dictionary:
	var migrated := state_data.duplicate(true)
	var profile := _as_dictionary(migrated.get("player_profile", {})).duplicate(true)
	profile = _apply_og_inventory_profile_fields(profile, profile, true)
	migrated["player_profile"] = profile
	migrated["version"] = 12
	return migrated


func _migrate_save_v12_to_v13(state_data: Dictionary) -> Dictionary:
	var migrated := state_data.duplicate(true)
	var profile := _as_dictionary(migrated.get("player_profile", {})).duplicate(true)
	if not profile.has("online_social_share_guild_name"):
		profile["online_social_share_guild_name"] = DEFAULT_PLAYER_PROFILE["online_social_share_guild_name"]
	profile["online_social_cache_schema_version"] = ONLINE_SOCIAL_CACHE_SCHEMA_VERSION
	migrated["player_profile"] = profile
	migrated["version"] = 13
	return migrated


func _legacy_spirit_stone_growth_bundle(old_amount: int) -> Dictionary:
	var capped := clampi(maxi(old_amount, 0), 0, 300)
	if capped <= 0:
		return {}
	if capped < 100:
		return {"random_box": 1, "gold": 10000}
	if capped < 200:
		return {"random_box": 2, "daily_key": 1, "gold": 20000}
	return {"random_box": 3, "daily_key": 2, "gold": 30000}


func _apply_legacy_spirit_stone_counter_migration(profile: Dictionary, old_amount: int) -> Dictionary:
	var migrated_profile := profile.duplicate(true)
	if _safe_bool(migrated_profile.get("spirit_stone_counter_migrated", false)):
		migrated_profile["spirit_stone"] = 0
		return migrated_profile
	var bundle := _legacy_spirit_stone_growth_bundle(old_amount)
	for key_variant: Variant in bundle.keys():
		var key := str(key_variant)
		migrated_profile[key] = maxi(_safe_int(migrated_profile.get(key, 0), 0), 0) + maxi(_safe_int(bundle.get(key, 0), 0), 0)
	migrated_profile["spirit_stone"] = 0
	migrated_profile["spirit_stone_counter_migrated"] = true
	migrated_profile["spirit_stone_counter_migration_bundle"] = bundle.duplicate(true)
	return migrated_profile


func _migrate_save_v13_to_v14(state_data: Dictionary) -> Dictionary:
	var migrated := state_data.duplicate(true)
	var profile := _as_dictionary(migrated.get("player_profile", {})).duplicate(true)
	var old_amount := maxi(_safe_int(profile.get("spirit_stone", 0), 0), 0)
	profile["spirit_stone_counter_migrated"] = _safe_bool(profile.get("spirit_stone_counter_migrated", false))
	profile = _apply_legacy_spirit_stone_counter_migration(profile, old_amount)
	migrated["player_profile"] = profile
	migrated["version"] = 14
	return migrated


func _finalize_migrated_save_metadata(state_data: Dictionary, loaded_version: int) -> void:
	var now_unix := int(Time.get_unix_time_from_system())
	state_data["version"] = SAVE_VERSION
	state_data["save_guid"] = _resolve_save_guid(str(state_data.get("save_guid", "")).strip_edges())
	var created_at_unix := maxi(_safe_int(state_data.get("created_at_unix", 0), 0), 0)
	if created_at_unix <= 0:
		created_at_unix = now_unix
	state_data["created_at_unix"] = created_at_unix
	var created_at := str(state_data.get("created_at", "")).strip_edges()
	if created_at == "":
		created_at = _current_save_timestamp()
	state_data["created_at"] = created_at
	state_data["updated_at_unix"] = now_unix
	state_data["updated_at"] = _current_save_timestamp()
	if loaded_version < SAVE_VERSION:
		state_data["last_migrated_from_version"] = loaded_version


func _apply_save_metadata(state_data: Dictionary, loaded_version: int = SAVE_VERSION) -> void:
	save_last_loaded_version = loaded_version
	save_guid = _resolve_save_guid(str(state_data.get("save_guid", "")).strip_edges())
	save_created_at_unix = maxi(_safe_int(state_data.get("created_at_unix", 0), 0), 0)
	if save_created_at_unix <= 0:
		save_created_at_unix = int(Time.get_unix_time_from_system())
	save_created_at = str(state_data.get("created_at", "")).strip_edges()
	if save_created_at == "":
		save_created_at = _current_save_timestamp()


func _ensure_save_metadata() -> void:
	if save_guid == "":
		save_guid = _resolve_save_guid("")
	if save_created_at_unix <= 0:
		save_created_at_unix = int(Time.get_unix_time_from_system())
	if save_created_at == "":
		save_created_at = _current_save_timestamp()


func _resolve_save_guid(existing_guid: String) -> String:
	if existing_guid != "":
		return existing_guid
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return "save_%d_%06d" % [int(Time.get_unix_time_from_system()), rng.randi_range(0, 999999)]


func _current_save_timestamp() -> String:
	return Time.get_datetime_string_from_system(false, true)


func _default_save_export_path() -> String:
	var stamp := _current_save_timestamp().replace(":", "-")
	return "%s/player_state_export_%s.json" % [SAVE_EXPORT_DIR_PATH, stamp]


func _corrupt_save_export_path(label: String) -> String:
	var clean_label := label.strip_edges().to_lower().replace(" ", "_").replace("/", "_").replace("\\", "_")
	if clean_label == "":
		clean_label = "unknown"
	var stamp := _current_save_timestamp().replace(":", "-")
	return "%s/player_state_corrupt_%s_%s.txt" % [SAVE_CORRUPT_EXPORT_DIR_PATH, clean_label, stamp]


func _resolve_persist_path(path: String) -> String:
	if path.begins_with("user://") or path.begins_with("res://"):
		return ProjectSettings.globalize_path(path)
	return path


func _ensure_parent_directory_for_path(path: String) -> void:
	var resolved_path := _resolve_persist_path(path)
	var dir_path := resolved_path.get_base_dir()
	if dir_path != "":
		DirAccess.make_dir_recursive_absolute(dir_path)


func _json_dictionary_from_text(raw_text: String) -> Dictionary:
	if raw_text == "":
		return {}
	var parser := JSON.new()
	if parser.parse(raw_text) != OK:
		return {}
	var parsed: Variant = parser.data
	return parsed if parsed is Dictionary else {}


func _read_json_dictionary_from_path(path: String) -> Dictionary:
	var resolved_path := _resolve_persist_path(path)
	if not FileAccess.file_exists(resolved_path):
		return {}
	var raw_text := FileAccess.get_file_as_string(resolved_path)
	return _json_dictionary_from_text(raw_text)


func _write_json_dictionary_to_path(path: String, data: Dictionary) -> bool:
	return _write_text_to_path_atomically(path, JSON.stringify(data, "\t"))


func _quarantine_invalid_save_text(label: String, raw_text: String) -> bool:
	if raw_text == "":
		return false
	var quarantine_path := _corrupt_save_export_path(label)
	if not _write_text_to_path_atomically(quarantine_path, raw_text):
		push_warning("Invalid %s save could not be copied to %s." % [label, _resolve_persist_path(quarantine_path)])
		return false
	return true


func _write_text_to_path_atomically(path: String, text: String) -> bool:
	_ensure_parent_directory_for_path(path)
	var resolved_path := _resolve_persist_path(path)
	var temp_path := "%s.write.tmp" % resolved_path
	var previous_path := "%s.previous.tmp" % resolved_path
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.flush()
	file = null
	if FileAccess.file_exists(previous_path):
		DirAccess.remove_absolute(previous_path)
	var previous_exists := FileAccess.file_exists(resolved_path)
	if previous_exists and DirAccess.rename_absolute(resolved_path, previous_path) != OK:
		DirAccess.remove_absolute(temp_path)
		return false
	if DirAccess.rename_absolute(temp_path, resolved_path) != OK:
		if previous_exists and FileAccess.file_exists(previous_path):
			DirAccess.rename_absolute(previous_path, resolved_path)
		DirAccess.remove_absolute(temp_path)
		return false
	if FileAccess.file_exists(previous_path):
		DirAccess.remove_absolute(previous_path)
	return true


func _backup_current_save() -> bool:
	if not FileAccess.file_exists(SAVE_DATA_PATH):
		return false
	return _backup_save_text(FileAccess.get_file_as_string(SAVE_DATA_PATH))


func _backup_save_text(raw_text: String) -> bool:
	if raw_text == "":
		return false
	return _write_text_to_path_atomically(SAVE_BACKUP_PATH, raw_text)


func _repair_current_owned_card_inventory_ids() -> int:
	var next_id := 1
	for card_variant in owned_cards:
		if card_variant is not Dictionary:
			continue
		var owned_id := _safe_int((card_variant as Dictionary).get("id", -1), -1)
		if owned_id > 0:
			next_id = maxi(next_id, owned_id + 1)

	var seen := {}
	var repaired_count := 0
	for index in range(owned_cards.size()):
		var card_variant = owned_cards[index]
		if card_variant is not Dictionary:
			continue
		var card := card_variant as Dictionary
		var owned_id := _safe_int(card.get("id", -1), -1)
		if owned_id > 0 and not seen.has(owned_id):
			seen[owned_id] = true
			continue
		while seen.has(next_id):
			next_id += 1
		var repaired := card.duplicate(true)
		repaired["id"] = next_id
		owned_cards[index] = repaired
		seen[next_id] = true
		next_id += 1
		repaired_count += 1
	return repaired_count


func _duplicate_card_array(cards: Array) -> Array:
	var result: Array = []
	for card in cards:
		if card is Dictionary:
			result.append(card.duplicate(true))
	return result


func _owned_cards_save_snapshot() -> Array:
	var compact_entries: Array = []
	for card in owned_cards:
		if card is Dictionary:
			compact_entries.append(_compact_owned_card_save_entry(card as Dictionary))
	var reference_ids := _owned_card_save_reference_id_lookup()
	var grouped_entries := {}
	var result: Array = []
	for entry_variant in compact_entries:
		if entry_variant is not Dictionary:
			continue
		var entry := entry_variant as Dictionary
		var stack_key := _owned_card_stack_key_for_entry(entry, reference_ids)
		if stack_key == "":
			result.append(entry)
			continue
		if not grouped_entries.has(stack_key):
			grouped_entries[stack_key] = []
			result.append({"_stack_group_key": stack_key})
		(grouped_entries[stack_key] as Array).append(entry)
	for index in range(result.size()):
		var row_variant = result[index]
		if row_variant is not Dictionary:
			continue
		var row := row_variant as Dictionary
		var stack_key := str(row.get("_stack_group_key", ""))
		if stack_key == "":
			continue
		var group_rows: Array = grouped_entries.get(stack_key, [])
		result[index] = _stacked_owned_card_save_entry(group_rows) if group_rows.size() >= 2 else group_rows[0]
	return result


func _compact_owned_card_save_entry(card: Dictionary) -> Dictionary:
	var owned_id := _safe_int(card.get("id", -1), -1)
	var catalog_id := _safe_int(card.get("catalog_id", card.get("asset_id", -1)), -1)
	if owned_id <= 0 or catalog_id <= 0:
		return card.duplicate(true)
	var catalog_card: Dictionary = {}
	if card_catalog != null:
		catalog_card = card_catalog.find_card_by_id(catalog_id)
	if catalog_card.is_empty():
		return card.duplicate(true)
	var asset_id := _safe_int(card.get("asset_id", catalog_card.get("asset_id", catalog_id)), catalog_id)
	var compact: Dictionary = {
		"save_shape": OWNED_CARD_COMPACT_SAVE_SHAPE,
		"id": owned_id,
		"catalog_id": catalog_id,
		"asset_id": asset_id,
		"level": clampi(_safe_int(card.get("level", 1), 1), 1, maxi(_safe_int(card.get("max_level", catalog_card.get("max_level", 10)), 10), 1)),
		"card_exp": maxi(_safe_int(card.get("card_exp", card.get("exp", 0)), 0), 0),
		"upgrade": clampi(_safe_int(card.get("upgrade", 0), 0), 0, 4),
		"max_upgrade": clampi(_safe_int(card.get("max_upgrade", 4), 4), 0, 4),
	}
	var catalog_max_level := maxi(_safe_int(catalog_card.get("max_level", 10), 10), 1)
	var card_max_level := maxi(_safe_int(card.get("max_level", catalog_max_level), catalog_max_level), 1)
	if card_max_level != catalog_max_level:
		compact["max_level"] = card_max_level
	return compact


func _owned_card_save_reference_id_lookup() -> Dictionary:
	var lookup := _all_party_owned_id_lookup()
	for owned_id_variant in _guild_explorer_locked_party_id_lookup().keys():
		lookup[_safe_int(owned_id_variant, -1)] = true
	for owned_id_variant in _equipped_owned_card_id_lookup().keys():
		lookup[_safe_int(owned_id_variant, -1)] = true
	for raw_new_id in newly_acquired_card_ids:
		var new_id := _safe_int(raw_new_id, -1)
		if new_id > 0:
			lookup[new_id] = true
	var avatar_owned_id := _safe_int(player_profile.get("profile_avatar_owned_id", -1), -1)
	if avatar_owned_id > 0:
		lookup[avatar_owned_id] = true
	return lookup


func _equipped_owned_card_id_lookup() -> Dictionary:
	var lookup := {}
	for raw_card_id in equipped_items_by_card_id.keys():
		var card_id := _safe_int(raw_card_id, -1)
		if card_id <= 0:
			continue
		var slots := _sanitize_equipped_slot_array(equipped_items_by_card_id.get(raw_card_id, []))
		for uid_variant in slots:
			if _safe_int(uid_variant, -1) > 0:
				lookup[card_id] = true
				break
	return lookup


func _owned_card_stack_key_for_entry(compact_entry: Dictionary, reference_ids: Dictionary) -> String:
	if str(compact_entry.get("save_shape", "")).strip_edges() != OWNED_CARD_COMPACT_SAVE_SHAPE:
		return ""
	var owned_id := _safe_int(compact_entry.get("id", -1), -1)
	if owned_id <= 0 or reference_ids.has(owned_id):
		return ""
	if _safe_int(compact_entry.get("level", 1), 1) != 1:
		return ""
	if _safe_int(compact_entry.get("card_exp", 0), 0) != 0:
		return ""
	if _safe_int(compact_entry.get("upgrade", 0), 0) != 0:
		return ""
	if compact_entry.has("max_level"):
		return ""
	var catalog_id := _safe_int(compact_entry.get("catalog_id", -1), -1)
	var asset_id := _safe_int(compact_entry.get("asset_id", catalog_id), catalog_id)
	if catalog_id <= 0 or asset_id <= 0:
		return ""
	var max_upgrade := clampi(_safe_int(compact_entry.get("max_upgrade", 4), 4), 0, 4)
	return "%d:%d:%d" % [catalog_id, asset_id, max_upgrade]


func _stacked_owned_card_save_entry(compact_entries: Array) -> Dictionary:
	if compact_entries.is_empty():
		return {}
	var first := compact_entries[0] as Dictionary
	var ids: Array = []
	for entry_variant in compact_entries:
		var entry := entry_variant as Dictionary
		var owned_id := _safe_int(entry.get("id", -1), -1)
		if owned_id > 0:
			ids.append(owned_id)
	var stack := {
		"save_shape": OWNED_CARD_STACK_SAVE_SHAPE,
		"catalog_id": _safe_int(first.get("catalog_id", -1), -1),
		"asset_id": _safe_int(first.get("asset_id", first.get("catalog_id", -1)), -1),
		"count": ids.size(),
		"ids": ids,
	}
	var max_upgrade := clampi(_safe_int(first.get("max_upgrade", 4), 4), 0, 4)
	if max_upgrade != 4:
		stack["max_upgrade"] = max_upgrade
	return stack


func _duplicate_social_party(party_cards: Array) -> Array:
	var result: Array = []
	for card in party_cards:
		result.append(card.duplicate(true) if card is Dictionary else null)
	return result


func _social_party_ids(party_cards: Array) -> Array:
	var ids: Array = []
	for card in party_cards:
		ids.append(int(card.get("id", -1)) if card is Dictionary else -1)
	return ids


func _sanitize_owned_card_id_array(ids_variant: Variant) -> Array:
	var result: Array = []
	var seen := {}
	if ids_variant is not Array:
		return result
	for id_variant in ids_variant:
		var owned_id := _safe_int(id_variant, -1)
		if owned_id <= 0 or seen.has(owned_id):
			continue
		seen[owned_id] = true
		result.append(owned_id)
	return result


func _cards_for_owned_card_ids(ids_variant: Variant) -> Array:
	var cards: Array = []
	for owned_id_variant in _sanitize_owned_card_id_array(ids_variant):
		var card := get_owned_card_by_id(int(owned_id_variant))
		cards.append(card.duplicate(true) if not card.is_empty() else {})
	return cards


func _guild_explorer_locked_party_ids() -> Array:
	var explorer_state := _mirror_primary_guild_explorer_slot_state(_as_dictionary(guild_state.get("explorer", {})).duplicate(true))
	var locked_ids: Array = []
	var seen := {}
	for slot_variant in explorer_state.get("slots", []):
		var slot_state := _sanitize_guild_explorer_slot_state(slot_variant)
		if not _safe_bool(slot_state.get("active", false)):
			continue
		var slot_locked_ids := _sanitize_owned_card_id_array(slot_state.get("locked_party_ids", []))
		if slot_locked_ids.is_empty():
			slot_locked_ids = _sanitize_owned_card_id_array(_social_party_ids(guild_explorer_party))
		for owned_id_variant in slot_locked_ids:
			var owned_id := int(owned_id_variant)
			if owned_id <= 0 or seen.has(owned_id):
				continue
			seen[owned_id] = true
			locked_ids.append(owned_id)
	return locked_ids


func _guild_explorer_locked_party_id_lookup() -> Dictionary:
	var lookup := {}
	for owned_id_variant in _guild_explorer_locked_party_ids():
		lookup[int(owned_id_variant)] = true
	return lookup


func _ensure_recovered_battle_skill_tables() -> void:
	if not recovered_card_battle_skill_keys.is_empty() and not recovered_battle_skill_defs.is_empty() and not recovered_card_active_skill_defs.is_empty():
		return

	var local_docu: Dictionary = {}
	if recovered_card_battle_skill_keys.is_empty():
		var compact_skill_data := _load_json_dictionary(RECOVERED_BATTLE_SKILL_KEY_DATA_PATH)
		var key_map: Dictionary = _as_dictionary(compact_skill_data.get("card_battle_skill_keys", {}))
		for raw_catalog_id in key_map.keys():
			var catalog_id := int(str(raw_catalog_id))
			var skill_key := int(key_map.get(raw_catalog_id, 0))
			if catalog_id <= 0 or skill_key <= 0:
				continue
			recovered_card_battle_skill_keys[catalog_id] = skill_key

	if recovered_card_battle_skill_keys.is_empty() or recovered_card_active_skill_defs.is_empty():
		local_docu = _load_json_dictionary(LOCAL_DOCU_PATH)
		var card_rows: Variant = local_docu.get("card_list", [])
		if card_rows is Array:
			for row_variant in card_rows:
				if row_variant is not Dictionary:
					continue
				var row := row_variant as Dictionary
				var catalog_id := int(row.get("CARD_ID", 0))
				var skill_key := int(row.get("B_SK", 0))
				if catalog_id <= 0:
					continue
				if skill_key > 0 and not recovered_card_battle_skill_keys.has(catalog_id):
					recovered_card_battle_skill_keys[catalog_id] = skill_key
				var active_skill_id := int(row.get("SK", 0))
				var active_skill_turns := int(row.get("SK_TURN", 0))
				if active_skill_id > 0 or active_skill_turns > 0:
					recovered_card_active_skill_defs[catalog_id] = {
						"active_skill_id": active_skill_id,
						"active_skill_turns": active_skill_turns,
					}

	var master_data := _load_json_dictionary(MASTER_GAME_DATA_PATH)
	var skills_root: Dictionary = _as_dictionary(master_data.get("skills", {}))
	_merge_recovered_battle_skill_rows(skills_root.get("BATTLE_SKILL", []), true)
	var legacy_battle_skills: Variant = _load_json_dictionary(BATTLE_SKILL_LEGACY_PATH).get("BATTLE_SKILL", [])
	_merge_recovered_battle_skill_rows(legacy_battle_skills, true)
	var normalized_root := _load_json_dictionary(BATTLE_SKILL_NEW_NORMALIZED_PATH)
	var normalized_battle_skills: Variant = normalized_root.get("battle_skill_new", normalized_root.get("BATTLE_SKILL", []))
	if normalized_battle_skills is Array and not (normalized_battle_skills as Array).is_empty():
		_merge_recovered_battle_skill_rows(normalized_battle_skills, false)
	else:
		var new_battle_skills: Variant = _load_json_dictionary(BATTLE_SKILL_NEW_PATH).get("BATTLE_SKILL", [])
		_merge_recovered_battle_skill_rows(new_battle_skills, false)
	_add_high_id_passive_definition_fallbacks()


func _merge_recovered_battle_skill_rows(battle_skills: Variant, typed_source: bool) -> void:
	if battle_skills is Array:
		var row_index := 0
		for row_variant in battle_skills:
			row_index += 1
			if row_variant is not Dictionary:
				continue
			var row := row_variant as Dictionary
			var key := int(row.get("key", row.get("KEY", row_index)))
			if key <= 0:
				continue
			var existing: Dictionary = _as_dictionary(recovered_battle_skill_defs.get(key, {})).duplicate(true)
			existing["key"] = key
			if typed_source or (not existing.has("type") and row.has("TYPE")):
				existing["type"] = int(row.get("TYPE", existing.get("type", 0)))
			if typed_source:
				if row.has("PARA"):
					existing["legacy_para"] = int(row.get("PARA", existing.get("legacy_para", 0)))
					if not existing.has("para"):
						existing["para"] = int(existing["legacy_para"])
				if row.has("POS"):
					existing["legacy_pos"] = int(row.get("POS", existing.get("legacy_pos", 0)))
					if not existing.has("pos"):
						existing["pos"] = int(existing["legacy_pos"])
			else:
				var raw_para: Variant = row.get("para", row.get("PARA", existing.get("para", 0)))
				existing["para"] = int(raw_para)
				existing["new_para"] = int(raw_para)
				var raw_pos: Variant = row.get("pos", row.get("POS", existing.get("pos", 0)))
				existing["pos"] = int(raw_pos)
				existing["new_pos"] = int(raw_pos)
				existing["condition"] = int(row.get("condition", row.get("CON", existing.get("condition", 0))))
				existing["para_2"] = int(row.get("para2", row.get("PARA_2", existing.get("para_2", 0))))
				existing["battle_skill_turns"] = int(row.get("turns", row.get("BSK_TURN", existing.get("battle_skill_turns", 0))))
				existing["static_values_source"] = "battle_skill_new_normalized"
			var name_value := str(row.get("name_key", row.get("NAME", ""))).strip_edges()
			var desc_value := str(row.get("desc_key", row.get("SK_DSC", ""))).strip_edges()
			var popup_value := str(row.get("popup_desc_key", row.get("SK_DSC_POPUP", ""))).strip_edges()
			if name_value != "":
				existing["name"] = name_value
			if desc_value != "":
				existing["desc"] = desc_value
			if popup_value != "":
				existing["desc_popup"] = popup_value
			recovered_battle_skill_defs[key] = existing


func _add_high_id_passive_definition_fallbacks() -> void:
	var fallback_defs := {
		64: {"type": 25, "para": 10, "pos": 0, "name": "Tribal Hatred", "desc": "Enemy ATK down"},
		65: {"type": 25, "para": 12, "pos": 0, "name": "Tribal Hatred 2", "desc": "Enemy ATK down"},
		66: {"type": 25, "para": 15, "pos": 0, "name": "Tribal Hatred 3", "desc": "Enemy ATK down"},
		67: {"type": 26, "para": 3, "pos": 0, "name": "Tribal Curse", "desc": "Enemy HP down"},
		68: {"type": 26, "para": 4, "pos": 0, "name": "Tribal Curse 2", "desc": "Enemy HP down"},
		69: {"type": 26, "para": 5, "pos": 0, "name": "Tribal Curse 3", "desc": "Enemy HP down"},
		70: {"type": 27, "para": 1, "pos": 0, "name": "Untouchable", "desc": "Ignore enemy attack once"},
		71: {"type": 27, "para": 2, "pos": 0, "name": "Untouchable 2", "desc": "Ignore enemy attacks"},
		72: {"type": 28, "para": 20, "pos": 0, "name": "Proof Protection", "desc": "Damage reduction"},
		73: {"type": 28, "para": 30, "pos": 0, "name": "Proof Protection 2", "desc": "Damage reduction"},
		74: {"type": 29, "para": 1000, "pos": 0, "name": "Proof Authority", "desc": "Fixed damage once"},
		75: {"type": 29, "para": 1500, "pos": 0, "name": "Proof Authority 2", "desc": "Fixed damage once"},
		76: {"type": 30, "para": 15, "pos": 0, "name": "Last Stand", "desc": "Revive once"},
		77: {"type": 30, "para": 20, "pos": 0, "name": "Last Stand 2", "desc": "Revive once"},
		78: {"type": 31, "para": 1, "pos": 0, "name": "Skill Steal", "desc": "Board steal effect"},
		79: {"type": 31, "para": 2, "pos": 0, "name": "Skill Steal 2", "desc": "Board steal effect"},
		80: {"type": 32, "para": 1, "pos": 0, "name": "Bomb Blast", "desc": "Time bomb effect"},
		81: {"type": 32, "para": 2, "pos": 0, "name": "Bomb Blast 2", "desc": "Time bomb effect"},
	}
	for key in fallback_defs.keys():
		var row := fallback_defs[key] as Dictionary
		var existing: Dictionary = _as_dictionary(recovered_battle_skill_defs.get(key, {})).duplicate(true)
		if existing.is_empty():
			recovered_battle_skill_defs[key] = {
				"key": key,
				"type": int(row.get("type", 0)),
				"type_approximate": true,
				"para": int(row.get("para", 0)),
				"pos": int(row.get("pos", 0)),
				"name": str(row.get("name", "")),
				"desc": str(row.get("desc", "")),
				"desc_popup": str(row.get("desc_popup", "")),
			}
			continue
		if int(existing.get("type", 0)) <= 0:
			existing["type"] = int(row.get("type", 0))
			existing["type_approximate"] = true
		if str(existing.get("name", "")).strip_edges() == "":
			existing["name"] = str(row.get("name", ""))
		if str(existing.get("desc", "")).strip_edges() == "":
			existing["desc"] = str(row.get("desc", ""))
		if str(existing.get("desc_popup", "")).strip_edges() == "":
			existing["desc_popup"] = str(row.get("desc_popup", ""))
		recovered_battle_skill_defs[key] = existing


func _load_json_dictionary(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return parsed if parsed is Dictionary else {}


func _battle_skill_key_for_catalog_id(catalog_id: int) -> int:
	_ensure_recovered_battle_skill_tables()
	return int(recovered_card_battle_skill_keys.get(catalog_id, 0))


func _battle_skill_definition_for_key(skill_key: int) -> Dictionary:
	_ensure_recovered_battle_skill_tables()
	var definition: Variant = recovered_battle_skill_defs.get(skill_key, {})
	return definition.duplicate(true) if definition is Dictionary else {}


func get_battle_skill_definition(skill_key: int) -> Dictionary:
	return _battle_skill_definition_for_key(skill_key)


func _active_skill_definition_for_catalog_id(catalog_id: int) -> Dictionary:
	_ensure_recovered_battle_skill_tables()
	var definition: Variant = recovered_card_active_skill_defs.get(catalog_id, {})
	return definition.duplicate(true) if definition is Dictionary else {}


func _make_passive_effect(family: String, label: String, value: float, source_key: int, deferred: bool = false, chance: float = 1.0, limit: int = 0, metadata: Dictionary = {}) -> Dictionary:
	var effect := {
		"family": family,
		"label": label,
		"value": value,
		"chance": clampf(chance, 0.0, 1.0),
		"limit": limit,
		"source_key": source_key,
		"deferred": deferred,
	}
	for key in metadata.keys():
		effect[key] = metadata[key]
	return effect


func _passive_metadata_from_definition(definition: Dictionary, skill_type: int, skill_para: float) -> Dictionary:
	var pos := maxi(int(definition.get("pos", definition.get("new_pos", 0))), 0)
	var chance := 1.0 if pos <= 0 else clampf(float(pos) / 100.0, 0.0, 1.0)
	return {
		"battle_skill_type": skill_type,
		"battle_skill_para": skill_para,
		"condition": maxi(int(definition.get("condition", 0)), 0),
		"para_2": maxi(int(definition.get("para_2", 0)), 0),
		"turns": maxi(int(definition.get("battle_skill_turns", definition.get("turns", 0))), 0),
		"pos": pos,
		"chance": chance,
		"ap_type": maxi(int(definition.get("ap_type", 0)), 0),
		"over": maxi(int(definition.get("over", 0)), 0),
		"loop": _safe_bool(definition.get("loop", false)),
		"approximate": _safe_bool(definition.get("type_approximate", false)),
	}


func _passive_label_from_definition(definition: Dictionary, fallback: String) -> String:
	var label := str(definition.get("name", "")).strip_edges()
	if label.begins_with("BA_SK_") or label == "":
		label = fallback
	return label


func _remake_passive_effects_for_key(skill_key: int, definition: Dictionary) -> Array:
	var effects: Array = []
	if skill_key <= 0:
		return effects
	var skill_type := int(definition.get("type", 0))
	var skill_para := float(definition.get("para", definition.get("new_para", 0)))
	var metadata := _passive_metadata_from_definition(definition, skill_type, skill_para)
	var chance := float(metadata.get("chance", 1.0))
	var label := _passive_label_from_definition(definition, "Recovered Passive #%d" % skill_key)
	match skill_type:
		1:
			effects.append(_make_passive_effect("party_atk_percent", label, skill_para / 100.0, skill_key, false, chance, 0, metadata))
		2:
			effects.append(_make_passive_effect("party_hp_percent", label, skill_para / 100.0, skill_key, false, chance, 0, metadata))
		3:
			effects.append(_make_passive_effect("enemy_atk_down_percent", label, skill_para / 100.0, skill_key, false, chance, 0, metadata))
		4:
			effects.append(_make_passive_effect("conditional_heal_percent", label, skill_para / 100.0, skill_key, false, chance, 1, metadata))
		5:
			effects.append(_make_passive_effect("skill_block_summon", label, skill_para, skill_key, true, chance, 0, metadata))
		6:
			effects.append(_make_passive_effect("same_class_atk_percent", label, skill_para / 100.0, skill_key, false, chance, 0, metadata))
		7:
			effects.append(_make_passive_effect("same_class_hp_percent", label, skill_para / 100.0, skill_key, false, chance, 0, metadata))
		8:
			effects.append(_make_passive_effect("party_atk_percent", label, skill_para / 100.0, skill_key, false, chance, 0, metadata))
		9:
			effects.append(_make_passive_effect("fixed_damage_once", label, skill_para, skill_key, false, chance, 1, metadata))
		10:
			effects.append(_make_passive_effect("hp_drain_percent", label, skill_para / 100.0, skill_key, false, chance, 0, metadata))
		25:
			effects.append(_make_passive_effect("enemy_atk_down_percent", label, skill_para / 100.0, skill_key, false, chance, 0, metadata))
		26:
			effects.append(_make_passive_effect("enemy_hp_down_percent", label, skill_para / 100.0, skill_key, false, chance, 0, metadata))
		27:
			effects.append(_make_passive_effect("ignore_enemy_attacks", label, maxf(skill_para, 1.0), skill_key, false, chance, int(maxf(skill_para, 1.0)), metadata))
		28:
			effects.append(_make_passive_effect("damage_reduction_percent", label, skill_para / 100.0, skill_key, false, chance, 0, metadata))
		29:
			effects.append(_make_passive_effect("fixed_damage_once", label, skill_para, skill_key, false, chance, 1, metadata))
		30:
			effects.append(_make_passive_effect("revive_once", label, maxf(skill_para / 100.0, 0.01), skill_key, false, chance, 1, metadata))
		31:
			metadata["approximate"] = true
			effects.append(_make_passive_effect("skill_steal_board", label, skill_para, skill_key, true, chance, 0, metadata))
		32:
			metadata["approximate"] = true
			effects.append(_make_passive_effect("time_bomb_board", label, skill_para, skill_key, true, chance, 0, metadata))
		_:
			if skill_key >= 41 and skill_key <= 63:
				metadata["approximate"] = true
				effects.append(_make_passive_effect("board_manipulation", label, skill_para, skill_key, true, chance, 0, metadata))
	return effects


func _append_rage_passive_if_eligible(effects: Array, catalog_id: int, skill_key: int) -> void:
	if skill_key <= 0 or not RAGE_PASSIVE_CATALOG_IDS.has(catalog_id):
		return
	effects.append(_make_passive_effect("rage_proc", "Rage", 0.5, skill_key, false, 0.2, 0))


func _append_drowsy_passive_if_eligible(effects: Array, catalog_id: int, skill_key: int) -> void:
	if skill_key <= 0:
		return
	var active_skill := _active_skill_definition_for_catalog_id(catalog_id)
	if int(active_skill.get("active_skill_id", 0)) != 33:
		return
	effects.append(_make_passive_effect("enemy_turn_delay_all", "Drowsy", 1.0, skill_key))


func _apply_recovered_battle_skill_fields(card: Dictionary) -> Dictionary:
	if card.is_empty():
		return {}
	var updated := card.duplicate(true)
	var catalog_id := int(updated.get("catalog_id", updated.get("asset_id", updated.get("id", 0))))
	var active_skill := _active_skill_definition_for_catalog_id(catalog_id)
	if not active_skill.is_empty():
		updated["active_skill_id"] = int(active_skill.get("active_skill_id", 0))
		updated["active_skill_turns"] = int(active_skill.get("active_skill_turns", 0))
	var skill_key := int(updated.get("battle_skill_key", updated.get("b_skill", updated.get("B_SK", 0))))
	if skill_key <= 0:
		skill_key = _battle_skill_key_for_catalog_id(catalog_id)
	if skill_key <= 0:
		return updated
	var definition := _battle_skill_definition_for_key(skill_key)
	updated["battle_skill_key"] = skill_key
	updated["b_skill"] = skill_key
	if not definition.is_empty():
		updated["battle_skill_type"] = int(definition.get("type", updated.get("battle_skill_type", 0)))
		updated["battle_skill_para"] = int(definition.get("para", updated.get("battle_skill_para", 0)))
		updated["battle_skill_pos"] = int(definition.get("pos", updated.get("battle_skill_pos", 0)))
		updated["battle_skill_condition"] = int(definition.get("condition", updated.get("battle_skill_condition", 0)))
		updated["battle_skill_para2"] = int(definition.get("para_2", updated.get("battle_skill_para2", 0)))
		updated["battle_skill_turns"] = int(definition.get("battle_skill_turns", updated.get("battle_skill_turns", 0)))
		updated["battle_skill_approximate"] = _safe_bool(definition.get("type_approximate", false))
		updated["battle_skill_name"] = str(definition.get("name", updated.get("battle_skill_name", "")))
	var passive_effects := _remake_passive_effects_for_key(skill_key, definition)
	_append_rage_passive_if_eligible(passive_effects, catalog_id, skill_key)
	_append_drowsy_passive_if_eligible(passive_effects, catalog_id, skill_key)
	if not passive_effects.is_empty():
		updated["passive_effects"] = passive_effects
		updated["passive_skill_key"] = skill_key
		updated["passive_effect_label"] = str((passive_effects[0] as Dictionary).get("label", "Recovered Passive"))
	return updated


func _sanitize_owned_equipment_inventory(state_data: Dictionary) -> Array:
	var entries: Array = []
	var next_uid := 1
	var seen_uids := {}
	var saw_inventory_array := false
	for key in ["owned_equipment", "owned_items", "equipment_inventory"]:
		var value: Variant = state_data.get(key, [])
		if value is not Array:
			continue
		saw_inventory_array = true
		for entry_variant in value:
			if entry_variant is not Dictionary:
				continue
			var entry := entry_variant as Dictionary
			var item_id := int(entry.get("item_id", entry.get("id", entry.get("catalog_id", 0))))
			if items_catalog.get_item(item_id).is_empty():
				continue
			var uid := int(entry.get("uid", entry.get("owned_id", next_uid)))
			if uid <= 0 or seen_uids.has(uid):
				while seen_uids.has(next_uid):
					next_uid += 1
				uid = next_uid
			seen_uids[uid] = true
			entries.append({
				"uid": uid,
				"item_id": item_id,
			})
			next_uid = maxi(next_uid, uid + 1)
		if not entries.is_empty():
			break
	if entries.is_empty() and not saw_inventory_array:
		entries = _seed_owned_equipment_inventory()
	return entries


func _owned_equipment_inventory_needs_resave(state_data: Dictionary, sanitized_entries: Array) -> bool:
	for key in ["owned_equipment", "owned_items", "equipment_inventory"]:
		var value: Variant = state_data.get(key, [])
		if state_data.has(key) and value is not Array:
			return true
		if value is not Array:
			continue
		var raw_entries := value as Array
		var raw_valid_count := 0
		var seen_uids := {}
		for entry_variant in raw_entries:
			if entry_variant is not Dictionary:
				return true
			var entry := entry_variant as Dictionary
			var item_id := _safe_int(entry.get("item_id", entry.get("id", entry.get("catalog_id", 0))), 0)
			if items_catalog.get_item(item_id).is_empty():
				return true
			raw_valid_count += 1
			var uid := _safe_int(entry.get("uid", entry.get("owned_id", -1)), -1)
			if uid <= 0 or seen_uids.has(uid):
				return true
			seen_uids[uid] = true
		if raw_valid_count != sanitized_entries.size():
			return true
		for index in range(sanitized_entries.size()):
			var sanitized := sanitized_entries[index] as Dictionary if sanitized_entries[index] is Dictionary else {}
			var raw := raw_entries[index] as Dictionary if raw_entries[index] is Dictionary else {}
			var raw_uid := _safe_int(raw.get("uid", raw.get("owned_id", -1)), -1)
			var raw_item_id := _safe_int(raw.get("item_id", raw.get("id", raw.get("catalog_id", 0))), 0)
			if _safe_int(sanitized.get("uid", -1), -1) != raw_uid or _safe_int(sanitized.get("item_id", 0), 0) != raw_item_id:
				return true
		return key != "owned_equipment"
	return sanitized_entries.is_empty()


func _equipped_items_map_needs_resave(state_data: Dictionary, sanitized_mapping: Dictionary) -> bool:
	for key in ["equipped_items", "equipment_by_card_id", "card_equipment"]:
		if not state_data.has(key):
			continue
		var value: Variant = state_data.get(key, {})
		if value is not Dictionary:
			return true
		if key != "equipped_items":
			return true
		var raw_mapping := value as Dictionary
		if raw_mapping.size() != sanitized_mapping.size():
			return true
		for raw_card_id in raw_mapping.keys():
			var card_id := _safe_int(raw_card_id, -1)
			if card_id <= 0:
				return true
			var sanitized_slots = sanitized_mapping.get(card_id, sanitized_mapping.get(str(card_id), []))
			if sanitized_slots is not Array:
				return true
			var raw_slots := _sanitize_equipped_slot_array(raw_mapping.get(raw_card_id, []))
			if raw_slots.size() != sanitized_slots.size():
				return true
			for slot_index in range(raw_slots.size()):
				if _safe_int(raw_slots[slot_index], -1) != _safe_int(sanitized_slots[slot_index], -1):
					return true
		return false
	return false


func _sanitize_equipped_items_map(state_data: Dictionary) -> Dictionary:
	var mapping := {}
	for key in ["equipped_items", "equipment_by_card_id", "card_equipment"]:
		var value: Variant = state_data.get(key, {})
		if value is not Dictionary:
			continue
		for raw_card_id in (value as Dictionary).keys():
			var card_id := int(raw_card_id)
			if card_id <= 0:
				continue
			mapping[card_id] = _sanitize_equipped_slot_array((value as Dictionary).get(raw_card_id, []))
		if not mapping.is_empty():
			break
	return _prune_equipped_items_mapping(mapping)


func _sanitize_equipped_slot_array(raw_slots: Variant) -> Array:
	var slots := [-1, -1]
	if raw_slots is Array:
		var array_value := raw_slots as Array
		if array_value.size() > 0:
			slots[0] = int(array_value[0])
		if array_value.size() > 1:
			slots[1] = int(array_value[1])
	elif raw_slots is Dictionary:
		var slot_dict := raw_slots as Dictionary
		slots[0] = int(slot_dict.get("slot1", slot_dict.get("0", -1)))
		slots[1] = int(slot_dict.get("slot2", slot_dict.get("1", -1)))
	return slots


func _owned_card_id_lookup() -> Dictionary:
	var lookup := {}
	for card_variant in owned_cards:
		if card_variant is not Dictionary:
			continue
		var card := card_variant as Dictionary
		var card_id := int(card.get("id", -1))
		if card_id > 0:
			lookup[card_id] = true
	return lookup


func _owned_equipment_uid_lookup() -> Dictionary:
	var lookup := {}
	for entry_variant in owned_equipment:
		if entry_variant is not Dictionary:
			continue
		var entry := entry_variant as Dictionary
		var uid := int(entry.get("uid", -1))
		if uid > 0:
			lookup[uid] = true
	return lookup


func _prune_equipped_items_mapping(mapping: Dictionary) -> Dictionary:
	var valid_card_ids := _owned_card_id_lookup()
	var valid_uids := _owned_equipment_uid_lookup()
	var cleaned := {}
	for raw_card_id in mapping.keys():
		var card_id := int(raw_card_id)
		if card_id <= 0 or not valid_card_ids.has(card_id):
			continue
		var slots := _sanitize_equipped_slot_array(mapping.get(raw_card_id, []))
		for slot_index in range(slots.size()):
			var uid := int(slots[slot_index])
			slots[slot_index] = uid if uid > 0 and valid_uids.has(uid) else -1
		if int(slots[0]) >= 0 or int(slots[1]) >= 0:
			cleaned[card_id] = slots
	return cleaned


func _clear_equipment_assignments_for_card_ids(card_ids: Array) -> bool:
	var changed := false
	for card_id_variant in card_ids:
		var card_id := int(card_id_variant)
		if card_id <= 0:
			continue
		if equipped_items_by_card_id.has(card_id):
			equipped_items_by_card_id.erase(card_id)
			changed = true
		var card_key := str(card_id)
		if equipped_items_by_card_id.has(card_key):
			equipped_items_by_card_id.erase(card_key)
			changed = true
	return changed


func _seed_owned_equipment_inventory() -> Array:
	var result: Array = []
	var picked_per_class := {0: 0, 1: 0, 2: 0, 3: 0, 4: 0}
	var next_uid := 1
	for item_variant in items_catalog.get_all_items():
		if item_variant is not Dictionary:
			continue
		var item := item_variant as Dictionary
		var class_id := int(item.get("class", 0))
		var current_count := int(picked_per_class.get(class_id, 0))
		if class_id == 0 and current_count >= 2:
			continue
		if class_id != 0 and current_count >= 4:
			continue
		result.append({
			"uid": next_uid,
			"item_id": int(item.get("item_id", 0)),
		})
		picked_per_class[class_id] = current_count + 1
		next_uid += 1
		if result.size() >= 18:
			break
	return result


func _duplicate_equipment_inventory(entries: Array) -> Array:
	var result: Array = []
	for entry_variant in entries:
		if entry_variant is Dictionary:
			result.append((entry_variant as Dictionary).duplicate(true))
	return result


func _refresh_equipment_profile_counts() -> void:
	player_profile["equipment_current"] = owned_equipment.size()
	var current_cap := maxi(int(player_profile.get("equipment_max", 0)), 0)
	if owned_equipment.is_empty():
		player_profile["equipment_max"] = current_cap
	else:
		player_profile["equipment_max"] = maxi(current_cap, maxi(owned_equipment.size(), 120))


func get_owned_equipment_entries() -> Array:
	return _duplicate_equipment_inventory(owned_equipment)


func get_card_equipped_uids(card_id: int) -> Array:
	var slots_variant: Variant = equipped_items_by_card_id.get(card_id, equipped_items_by_card_id.get(str(card_id), [-1, -1]))
	if slots_variant is not Array:
		return [-1, -1]
	var slots := (slots_variant as Array).duplicate()
	while slots.size() < 2:
		slots.append(-1)
	return [int(slots[0]), int(slots[1])]


func get_item_manifest_for_uid(uid: int) -> Dictionary:
	var entry := _equipment_entry_for_uid(uid)
	if entry.is_empty():
		return {}
	return items_catalog.get_item(int(entry.get("item_id", 0)))


func get_equipped_items_map() -> Dictionary:
	return equipped_items_by_card_id.duplicate(true)


func get_card_equipment_bonus_totals(card: Dictionary) -> Dictionary:
	var resolved := _apply_card_level_state(card)
	return _card_equipment_bonus_totals(resolved)


func get_card_total_attack(card: Dictionary) -> int:
	var resolved := _apply_card_level_state(card)
	if resolved.is_empty():
		return 0
	var equipment_bonus := _card_equipment_bonus_totals(resolved)
	return int(resolved.get("atk", 0)) + int(equipment_bonus.get("atk", 0))


func get_card_total_hp(card: Dictionary) -> int:
	var resolved := _apply_card_level_state(card)
	if resolved.is_empty():
		return 0
	var equipment_bonus := _card_equipment_bonus_totals(resolved)
	return int(resolved.get("hp", 0)) + int(equipment_bonus.get("hp", 0))


func _equipment_entry_for_uid(uid: int) -> Dictionary:
	for entry_variant in owned_equipment:
		if entry_variant is not Dictionary:
			continue
		var entry := entry_variant as Dictionary
		if int(entry.get("uid", -1)) == uid:
			return entry
	return {}


func _find_equipment_assignment(uid: int) -> Dictionary:
	for card_key in equipped_items_by_card_id.keys():
		var card_id := int(card_key)
		var slots := get_card_equipped_uids(card_id)
		for slot_index in range(2):
			if int(slots[slot_index]) == uid:
				return {
					"card_id": card_id,
					"slot_index": slot_index,
				}
	return {
		"card_id": -1,
		"slot_index": -1,
	}


func _next_equipment_uid() -> int:
	var next_uid := 1
	for entry_variant in owned_equipment:
		if entry_variant is not Dictionary:
			continue
		next_uid = maxi(next_uid, int((entry_variant as Dictionary).get("uid", 0)) + 1)
	return next_uid


func set_card_equipment_slot(card_id: int, slot_index: int, uid: int, notify_change: bool = true) -> bool:
	if card_id <= 0 or slot_index < 0 or slot_index >= 2:
		return false
	if get_owned_card_by_id(card_id).is_empty():
		return false
	if _equipment_entry_for_uid(uid).is_empty():
		return false
	for other_card_key in equipped_items_by_card_id.keys():
		var other_card_id := int(other_card_key)
		var other_slots := get_card_equipped_uids(other_card_id)
		var changed := false
		for other_slot in range(2):
			if int(other_slots[other_slot]) == uid:
				other_slots[other_slot] = -1
				changed = true
		if changed:
			equipped_items_by_card_id[other_card_id] = other_slots
	var slots := get_card_equipped_uids(card_id)
	slots[slot_index] = uid
	equipped_items_by_card_id[card_id] = slots
	if notify_change:
		save_game()
		_refresh_equipment_profile_counts()
		equipment_inventory_changed.emit()
		party_changed.emit()
	return true


func unequip_card_equipment_slot(card_id: int, slot_index: int, notify_change: bool = true) -> bool:
	if card_id <= 0 or slot_index < 0 or slot_index >= 2:
		return false
	var slots := get_card_equipped_uids(card_id)
	if int(slots[slot_index]) < 0:
		return false
	slots[slot_index] = -1
	equipped_items_by_card_id[card_id] = slots
	if notify_change:
		save_game()
		_refresh_equipment_profile_counts()
		equipment_inventory_changed.emit()
		party_changed.emit()
	return true


func _sell_price_for_equipment_uid(uid: int) -> int:
	var item := get_item_manifest_for_uid(uid)
	if item.is_empty():
		return 0
	var stats := _as_dictionary(item.get("stats", {}))
	var price := maxi(int(stats.get("price", 0)), 0)
	return maxi(int(round(float(price) * 0.5)), 1)


func sell_owned_equipment_uids(uids: Array) -> int:
	var selected := {}
	for uid_variant in uids:
		var uid := int(uid_variant)
		if uid > 0:
			selected[uid] = true
	if selected.is_empty():
		return 0
	var gold_total := 0
	var remaining: Array = []
	for entry_variant in owned_equipment:
		if entry_variant is not Dictionary:
			continue
		var entry := entry_variant as Dictionary
		var uid := int(entry.get("uid", -1))
		if not selected.has(uid):
			remaining.append(entry.duplicate(true))
			continue
		if int(_find_equipment_assignment(uid).get("card_id", -1)) >= 0:
			remaining.append(entry.duplicate(true))
			continue
		gold_total += _sell_price_for_equipment_uid(uid)
		selected.erase(uid)
	owned_equipment = remaining
	_refresh_equipment_profile_counts()
	player_profile["gold"] = int(player_profile.get("gold", 0)) + gold_total
	save_game()
	player_profile_changed.emit()
	equipment_inventory_changed.emit()
	return gold_total


func grant_equipment_by_item_id(item_id: int, count: int = 1) -> Array:
	var granted := _grant_equipment_by_item_id_internal(item_id, count)
	if granted.is_empty():
		return []
	save_game()
	equipment_inventory_changed.emit()
	player_profile_changed.emit()
	return granted


func _grant_equipment_by_item_id_internal(item_id: int, count: int = 1) -> Array:
	var manifest := items_catalog.get_item(item_id)
	if manifest.is_empty() or count <= 0:
		return []
	var granted: Array = []
	var next_uid := _next_equipment_uid()
	for _i in range(count):
		var entry := {
			"uid": next_uid,
			"item_id": item_id,
		}
		owned_equipment.append(entry)
		var granted_entry := entry.duplicate(true)
		granted_entry["item"] = manifest.duplicate(true)
		granted.append(granted_entry)
		next_uid += 1
	_refresh_equipment_profile_counts()
	return granted


func grant_random_equipment_reward(filters: Dictionary = {}) -> Dictionary:
	var result := _grant_random_equipment_reward_internal(filters)
	if result.is_empty():
		return {}
	save_game()
	equipment_inventory_changed.emit()
	player_profile_changed.emit()
	return result


func _grant_random_equipment_reward_internal(filters: Dictionary = {}) -> Dictionary:
	var pool: Array = []
	var class_id := int(filters.get("class_id", 0))
	var min_grade := maxi(int(filters.get("min_grade", 1)), 1)
	var max_grade := maxi(int(filters.get("max_grade", 5)), min_grade)
	for item_variant in items_catalog.get_all_items():
		if item_variant is not Dictionary:
			continue
		var item := item_variant as Dictionary
		var item_grade := int(item.get("grade", 1))
		var item_class := int(item.get("class", 0))
		if item_grade < min_grade or item_grade > max_grade:
			continue
		if class_id > 0 and item_class != 0 and item_class != class_id:
			continue
		pool.append(item)
	if pool.is_empty():
		return {}
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var picked := pool[rng.randi_range(0, pool.size() - 1)] as Dictionary
	var granted := _grant_equipment_by_item_id_internal(int(picked.get("item_id", 0)))
	if granted.is_empty():
		return {}
	var result := granted[0] as Dictionary
	result["item"] = picked.duplicate(true)
	return result


func _card_equipment_bonus_totals(card: Dictionary) -> Dictionary:
	if card.is_empty():
		return {
			"atk": 0,
			"hp": 0,
		}
	var total_atk := 0
	var total_hp := 0
	var card_class_value := int(card.get("class_id", card.get("class", 0)))
	if card_class_value == 0:
		card_class_value = _class_id_for_card_entry(card)
	for uid_variant in get_card_equipped_uids(int(card.get("id", 0))):
		var item := get_item_manifest_for_uid(int(uid_variant))
		if item.is_empty():
			continue
		var stats := _as_dictionary(item.get("stats", {}))
		var atk_bonus := int(stats.get("atk", 0))
		var hp_bonus := int(stats.get("hp", 0))
		var item_class := int(item.get("class", 0))
		var compatible := item_class == 0 or item_class == card_class_value
		if not compatible:
			atk_bonus = int(floor(float(atk_bonus) * 0.5))
			hp_bonus = int(floor(float(hp_bonus) * 0.5))
		total_atk += atk_bonus
		total_hp += hp_bonus
	return {
		"atk": total_atk,
		"hp": total_hp,
	}


func _class_id_for_card_entry(card: Dictionary) -> int:
	for key in ["class_id", "og_class_id"]:
		if card.has(key):
			var explicit_value := _safe_int(card.get(key, 0), 0)
			if explicit_value > 0:
				return explicit_value
	var class_value: Variant = card.get("class")
	if class_value is int or class_value is float:
		return int(class_value)
	var card_class_name: String = str(card.get("class", card.get("type", ""))).to_lower()
	if card_class_name.contains("war"):
		return 1
	if card_class_name.contains("wiz") or card_class_name.contains("mage"):
		return 2
	if card_class_name.contains("arch"):
		return 3
	if card_class_name.contains("thief") or card_class_name.contains("rogue"):
		return 4
	return 0


func _as_dictionary(value: Variant) -> Dictionary:
	if value is Dictionary:
		return value
	return {}


func _sanitize_numeric_array(raw_value: Variant, expected_size: int, fallback_value: int = 0, min_value: int = 0) -> Array:
	var result: Array = []
	if raw_value is Array:
		for entry in raw_value:
			result.append(max(int(entry), min_value))
			if result.size() >= expected_size:
				break
	while result.size() < expected_size:
		result.append(fallback_value)
	return result


func _sanitize_recent_catalog_history(raw_value: Variant, limit: int) -> Array:
	var result: Array = []
	if raw_value is Array:
		for entry in raw_value:
			var catalog_id := int(entry)
			if catalog_id <= 0:
				continue
			result.append(catalog_id)
	while result.size() > max(limit, 0):
		result.remove_at(0)
	return result


func _append_recent_catalog_history(history: Array, catalog_id: int, limit: int) -> Array:
	var result: Array = _sanitize_recent_catalog_history(history, max(limit, 0))
	if catalog_id > 0:
		result.append(catalog_id)
	while result.size() > max(limit, 0):
		result.remove_at(0)
	return result


func _sanitize_boolean_array(raw_value: Variant, expected_size: int, fallback_value: bool = false) -> Array:
	var result: Array = []
	if raw_value is Array:
		for entry in raw_value:
			result.append(_safe_bool(entry))
			if result.size() >= expected_size:
				break
	while result.size() < expected_size:
		result.append(fallback_value)
	return result


func _new_guild_explorer_bonus_haul_state() -> Dictionary:
	return {
		"eligible": false,
		"perfect_expedition": false,
		"threshold_force": 0,
		"effective_force": 0,
		"required_force": 0,
		"force_ratio": 0.0,
		"bonus_reward_pct": GUILD_EXPLORER_BONUS_HAUL_REWARD_PCT,
		"label": "BONUS HAUL",
		"summary_text": "",
	}


func _sanitize_guild_explorer_bonus_haul(bonus_variant: Variant) -> Dictionary:
	var incoming := _as_dictionary(bonus_variant)
	var bonus := _new_guild_explorer_bonus_haul_state()
	for key in incoming.keys():
		bonus[key] = incoming.get(key)
	bonus["eligible"] = _safe_bool(bonus.get("eligible", false))
	bonus["perfect_expedition"] = _safe_bool(bonus.get("perfect_expedition", bonus["eligible"]))
	bonus["threshold_force"] = maxi(_safe_int(bonus.get("threshold_force", 0), 0), 0)
	bonus["effective_force"] = maxi(_safe_int(bonus.get("effective_force", 0), 0), 0)
	bonus["required_force"] = maxi(_safe_int(bonus.get("required_force", 0), 0), 0)
	bonus["force_ratio"] = maxf(float(bonus.get("force_ratio", 0.0)), 0.0)
	bonus["bonus_reward_pct"] = maxi(_safe_int(bonus.get("bonus_reward_pct", GUILD_EXPLORER_BONUS_HAUL_REWARD_PCT), GUILD_EXPLORER_BONUS_HAUL_REWARD_PCT), 0)
	bonus["label"] = str(bonus.get("label", "BONUS HAUL"))
	bonus["summary_text"] = str(bonus.get("summary_text", ""))
	return bonus


func _new_guild_explorer_slot_state() -> Dictionary:
	return {
		"selected_mission": 0,
		"active": false,
		"mission_id": "",
		"started_at": 0,
		"ready_at": 0,
		"last_returned_at": 0,
		"resolved_reward_rows": [],
		"resolved_base_reward_rows": [],
		"resolved_bonus_reward_rows": [],
		"resolved_hours": 0.0,
		"resolved_duration_seconds": 0,
		"resolved_force_requirement": 0,
		"resolved_title": "",
		"resolved_tier": "",
		"resolved_tag": "",
		"resolved_description": "",
		"resolved_bonus_text": "",
		"effective_force_at_dispatch": 0,
		"locked_party_ids": [],
		"resolved_bonus_haul": _new_guild_explorer_bonus_haul_state(),
	}


func _sanitize_reward_row_array(rows_variant: Variant) -> Array:
	var result: Array = []
	if rows_variant is not Array:
		return result
	for row_variant in rows_variant:
		var row := _as_dictionary(row_variant)
		if row.is_empty():
			continue
		result.append(row.duplicate(true))
	return result


func _sanitize_guild_explorer_slot_state(slot_variant: Variant) -> Dictionary:
	var incoming := _as_dictionary(slot_variant)
	var slot := _new_guild_explorer_slot_state()
	for key in incoming.keys():
		slot[key] = incoming.get(key)
	slot["selected_mission"] = clampi(_safe_int(slot.get("selected_mission", 0), 0), 0, maxi(GUILD_EXPLORER_MISSIONS.size() - 1, 0))
	slot["active"] = _safe_bool(slot.get("active", false))
	slot["mission_id"] = str(slot.get("mission_id", "")).strip_edges()
	slot["started_at"] = maxi(_safe_int(slot.get("started_at", 0), 0), 0)
	slot["ready_at"] = maxi(_safe_int(slot.get("ready_at", 0), 0), 0)
	slot["last_returned_at"] = maxi(_safe_int(slot.get("last_returned_at", 0), 0), 0)
	slot["resolved_reward_rows"] = _sanitize_reward_row_array(slot.get("resolved_reward_rows", []))
	slot["resolved_base_reward_rows"] = _sanitize_reward_row_array(slot.get("resolved_base_reward_rows", []))
	slot["resolved_bonus_reward_rows"] = _sanitize_reward_row_array(slot.get("resolved_bonus_reward_rows", []))
	slot["resolved_hours"] = maxf(float(slot.get("resolved_hours", 0.0)), 0.0)
	slot["resolved_duration_seconds"] = maxi(_safe_int(slot.get("resolved_duration_seconds", 0), 0), 0)
	slot["resolved_force_requirement"] = maxi(_safe_int(slot.get("resolved_force_requirement", 0), 0), 0)
	slot["resolved_title"] = str(slot.get("resolved_title", ""))
	slot["resolved_tier"] = str(slot.get("resolved_tier", ""))
	slot["resolved_tag"] = str(slot.get("resolved_tag", ""))
	slot["resolved_description"] = str(slot.get("resolved_description", ""))
	slot["resolved_bonus_text"] = str(slot.get("resolved_bonus_text", ""))
	slot["effective_force_at_dispatch"] = maxi(_safe_int(slot.get("effective_force_at_dispatch", 0), 0), 0)
	slot["locked_party_ids"] = _sanitize_owned_card_id_array(slot.get("locked_party_ids", []))
	slot["resolved_bonus_haul"] = _sanitize_guild_explorer_bonus_haul(slot.get("resolved_bonus_haul", {}))
	return slot


func _mirror_primary_guild_explorer_slot_state(explorer_state: Dictionary) -> Dictionary:
	var result := explorer_state.duplicate(true)
	var slots: Array = []
	var incoming_slots: Variant = result.get("slots", [])
	if incoming_slots is Array:
		for slot_variant in incoming_slots:
			slots.append(_sanitize_guild_explorer_slot_state(slot_variant))
			if slots.size() >= GUILD_EXPLORER_MAX_SLOTS:
				break
	if slots.is_empty():
		slots.append(_sanitize_guild_explorer_slot_state(result))
	while slots.size() < GUILD_EXPLORER_MAX_SLOTS:
		slots.append(_new_guild_explorer_slot_state())
	result["slots"] = slots
	result["selected_slot"] = clampi(_safe_int(result.get("selected_slot", 0), 0), 0, GUILD_EXPLORER_MAX_SLOTS - 1)
	result["mission_board_rotation"] = maxi(_safe_int(result.get("mission_board_rotation", 0), 0), 0)
	result["mission_board_refresh_count"] = maxi(_safe_int(result.get("mission_board_refresh_count", 0), 0), 0)
	result["mission_board_last_refresh_at"] = maxi(_safe_int(result.get("mission_board_last_refresh_at", 0), 0), 0)
	var primary: Dictionary = _sanitize_guild_explorer_slot_state(slots[0])
	result["selected_mission"] = _safe_int(primary.get("selected_mission", 0), 0)
	result["active"] = _safe_bool(primary.get("active", false))
	result["mission_id"] = str(primary.get("mission_id", ""))
	result["started_at"] = _safe_int(primary.get("started_at", 0), 0)
	result["ready_at"] = _safe_int(primary.get("ready_at", 0), 0)
	result["last_returned_at"] = _safe_int(primary.get("last_returned_at", 0), 0)
	result["resolved_reward_rows"] = _sanitize_reward_row_array(primary.get("resolved_reward_rows", []))
	result["resolved_base_reward_rows"] = _sanitize_reward_row_array(primary.get("resolved_base_reward_rows", []))
	result["resolved_bonus_reward_rows"] = _sanitize_reward_row_array(primary.get("resolved_bonus_reward_rows", []))
	result["resolved_hours"] = float(primary.get("resolved_hours", 0.0))
	result["resolved_duration_seconds"] = _safe_int(primary.get("resolved_duration_seconds", 0), 0)
	result["resolved_force_requirement"] = _safe_int(primary.get("resolved_force_requirement", 0), 0)
	result["resolved_title"] = str(primary.get("resolved_title", ""))
	result["resolved_tier"] = str(primary.get("resolved_tier", ""))
	result["resolved_tag"] = str(primary.get("resolved_tag", ""))
	result["resolved_description"] = str(primary.get("resolved_description", ""))
	result["resolved_bonus_text"] = str(primary.get("resolved_bonus_text", ""))
	result["effective_force_at_dispatch"] = _safe_int(primary.get("effective_force_at_dispatch", 0), 0)
	result["locked_party_ids"] = _sanitize_owned_card_id_array(primary.get("locked_party_ids", []))
	result["resolved_bonus_haul"] = _sanitize_guild_explorer_bonus_haul(primary.get("resolved_bonus_haul", {}))
	return result


func _new_guild_explorer_state() -> Dictionary:
	var state := _as_dictionary(DEFAULT_GUILD_STATE.get("explorer", {})).duplicate(true)
	state["slots"] = [
		_new_guild_explorer_slot_state(),
		_new_guild_explorer_slot_state(),
	]
	return _mirror_primary_guild_explorer_slot_state(state)


func _new_guild_upgrade_state() -> Dictionary:
	return _as_dictionary(DEFAULT_GUILD_STATE.get("upgrades", {})).duplicate(true)


func _guild_upgrade_levels_with_override(base_levels: Dictionary, branch_id: String, level: int) -> Dictionary:
	var result := _new_guild_upgrade_state()
	for key in result.keys():
		result[key] = clampi(_safe_int(base_levels.get(key, result[key]), 0), 0, _safe_int(_as_dictionary(GUILD_UPGRADE_BRANCHES.get(key, {})).get("max_level", 0), 0))
	if result.has(branch_id):
		result[branch_id] = clampi(level, 0, _safe_int(_as_dictionary(GUILD_UPGRADE_BRANCHES.get(branch_id, {})).get("max_level", 0), 0))
	return result


func _guild_upgrade_cost(branch_id: String, current_level: int) -> int:
	var branch_def := _as_dictionary(GUILD_UPGRADE_BRANCHES.get(branch_id, {}))
	if branch_def.is_empty():
		return 0
	return maxi(_safe_int(branch_def.get("base_cost", 0), 0) + _safe_int(branch_def.get("cost_step", 0), 0) * maxi(current_level, 0), 0)


func _guild_upgrade_required_level(branch_id: String, current_level: int) -> int:
	var branch_def := _as_dictionary(GUILD_UPGRADE_BRANCHES.get(branch_id, {}))
	if branch_def.is_empty():
		return 1
	return maxi(_safe_int(branch_def.get("required_guild_level", 1), 1) + maxi(current_level, 0), 1)


func _guild_upgrade_effects(levels: Dictionary) -> Dictionary:
	var expedition_level := _safe_int(levels.get("expedition", 0), 0)
	var war_level := _safe_int(levels.get("war", 0), 0)
	var logistics_level := _safe_int(levels.get("logistics", 0), 0)
	var guild_monster_level := _safe_int(levels.get("guild_monster", 0), 0)
	return {
		"expedition": {
			"duration_multiplier": maxf(0.70, 1.0 - float(expedition_level) * 0.06),
			"duration_reduction_pct": expedition_level * 6,
			"slot_count": 2 if expedition_level >= GUILD_EXPLORER_SECOND_SLOT_UNLOCK_LEVEL else 1,
		},
		"war": {
			"battle_coin_bonus": war_level * 30,
			"stone_capacity_bonus": int(floor(float(war_level) / 2.0)),
		},
		"logistics": {
			"reward_multiplier": 1.0 + float(logistics_level) * 0.05,
			"reward_bonus_pct": logistics_level * 5,
			"donation_contribution_bonus": logistics_level * 8,
			"attendance_battle_coin_bonus": logistics_level * 12,
		},
		"guild_monster": {
			"explorer_force_bonus_pct": guild_monster_level * 5,
			"explorer_force_multiplier": 1.0 + float(guild_monster_level) * 0.05,
			"guild_monster_bonus_level": guild_monster_level,
		},
	}


func _guild_upgrade_effect_rows(branch_id: String, effects: Dictionary, level: int) -> Array:
	var rows: Array = []
	var branch_effects := _as_dictionary(effects.get(branch_id, {}))
	match branch_id:
		"expedition":
			var duration_reduction := _safe_int(branch_effects.get("duration_reduction_pct", level * 6), level * 6)
			var slot_count := _safe_int(branch_effects.get("slot_count", 1), 1)
			rows.append({
				"label": "Dispatch Time",
				"value": duration_reduction,
				"value_text": "-%d%%" % duration_reduction,
			})
			rows.append({
				"label": "Explorer Slots",
				"value": slot_count,
				"value_text": "%d" % slot_count,
				"unlock_text": "Second slot unlocks at Expedition Lv %d" % GUILD_EXPLORER_SECOND_SLOT_UNLOCK_LEVEL,
				"unlocked": level >= GUILD_EXPLORER_SECOND_SLOT_UNLOCK_LEVEL,
			})
		"war":
			var battle_coin_bonus := _safe_int(branch_effects.get("battle_coin_bonus", level * 30), level * 30)
			var stone_capacity_bonus := _safe_int(branch_effects.get("stone_capacity_bonus", int(floor(float(level) / 2.0))), int(floor(float(level) / 2.0)))
			rows.append({
				"label": "Weekly Battle Coin",
				"value": battle_coin_bonus,
				"value_text": "+%d" % battle_coin_bonus,
			})
			rows.append({
				"label": "Guild Stone Capacity",
				"value": stone_capacity_bonus,
				"value_text": "+%d" % stone_capacity_bonus,
			})
		"logistics":
			var reward_bonus_pct := _safe_int(branch_effects.get("reward_bonus_pct", level * 5), level * 5)
			var donation_bonus := _safe_int(branch_effects.get("donation_contribution_bonus", level * 8), level * 8)
			var attendance_bonus := _safe_int(branch_effects.get("attendance_battle_coin_bonus", level * 12), level * 12)
			rows.append({
				"label": "Explorer Haul",
				"value": reward_bonus_pct,
				"value_text": "+%d%%" % reward_bonus_pct,
			})
			rows.append({
				"label": "Donation Contribution",
				"value": donation_bonus,
				"value_text": "+%d" % donation_bonus,
			})
			rows.append({
				"label": "Attendance Battle Coin",
				"value": attendance_bonus,
				"value_text": "+%d" % attendance_bonus,
			})
		"guild_monster":
			var explorer_force_bonus := _safe_int(branch_effects.get("explorer_force_bonus_pct", level * 5), level * 5)
			var guild_monster_bonus_level := _safe_int(branch_effects.get("guild_monster_bonus_level", level), level)
			rows.append({
				"label": "Explorer Force",
				"value": explorer_force_bonus,
				"value_text": "+%d%%" % explorer_force_bonus,
			})
			rows.append({
				"label": "Guild Monster Bonus Lv",
				"value": guild_monster_bonus_level,
				"value_text": "+%d" % guild_monster_bonus_level,
			})
	return rows


func _guild_upgrade_branch_unlock_note(branch_id: String, level: int) -> String:
	match branch_id:
		"expedition":
			if level >= GUILD_EXPLORER_SECOND_SLOT_UNLOCK_LEVEL:
				return "Second explorer slot unlocked."
			return "Expedition Lv %d unlocks the second explorer slot." % GUILD_EXPLORER_SECOND_SLOT_UNLOCK_LEVEL
		"war":
			return "War upgrades increase weekly battle coin and expand guild stone capacity."
		"logistics":
			return "Logistics improves explorer haul, attendance payout, and donation efficiency."
		"guild_monster":
			return "Guild Monster upgrades boost explorer force and the displayed guild monster level."
	return ""


func _guild_upgrade_effect_text(branch_id: String, effects: Dictionary, level: int) -> String:
	var branch_effects := _as_dictionary(effects.get(branch_id, {}))
	match branch_id:
		"expedition":
			return "Dispatch time -%d%%" % _safe_int(branch_effects.get("duration_reduction_pct", level * 6), level * 6)
		"war":
			return "Weekly battle coin +%d" % _safe_int(branch_effects.get("battle_coin_bonus", level * 30), level * 30)
		"logistics":
			return "Explorer haul +%d%%" % _safe_int(branch_effects.get("reward_bonus_pct", level * 5), level * 5)
		"guild_monster":
			return "Explorer force +%d%%" % _safe_int(branch_effects.get("explorer_force_bonus_pct", level * 5), level * 5)
	return ""


func _apply_guild_exp_gain(guild_info: Dictionary, exp_gain: int) -> Dictionary:
	var result := guild_info.duplicate(true)
	var total_exp := maxi(_safe_int(result.get("exp", 0), 0), 0) + maxi(exp_gain, 0)
	var current_level := maxi(_safe_int(result.get("level", 1), 1), 1)
	var current_cap := maxi(_safe_int(result.get("exp_max", 2000), 2000), 2000)
	while total_exp >= current_cap:
		total_exp -= current_cap
		current_level += 1
		current_cap = 2000 + current_level * 500
	result["level"] = current_level
	result["exp"] = total_exp
	result["exp_max"] = current_cap
	result["max_members"] = 10 + mini(current_level, 20)
	return result


func _format_guild_explorer_duration(duration_seconds: int) -> String:
	var total_seconds := maxi(duration_seconds, 60)
	var hours := int(total_seconds / 3600.0)
	var minutes := int((total_seconds % 3600) / 60.0)
	if minutes <= 0:
		return "%dh" % hours
	return "%dh %dm" % [hours, minutes]


func _guild_explorer_unlocked_slot_count(levels_variant: Variant = {}) -> int:
	var levels := _as_dictionary(levels_variant)
	if levels.is_empty():
		levels = _as_dictionary(guild_state.get("upgrades", {}))
	var expedition_level := _safe_int(levels.get("expedition", 0), 0)
	return 2 if expedition_level >= GUILD_EXPLORER_SECOND_SLOT_UNLOCK_LEVEL else 1


func _guild_explorer_slot_unlock_snapshot(levels_variant: Variant = {}) -> Dictionary:
	var levels := _as_dictionary(levels_variant)
	if levels.is_empty():
		levels = _as_dictionary(guild_state.get("upgrades", {}))
	var expedition_level := _safe_int(levels.get("expedition", 0), 0)
	var unlocked := expedition_level >= GUILD_EXPLORER_SECOND_SLOT_UNLOCK_LEVEL
	var missing_levels := maxi(GUILD_EXPLORER_SECOND_SLOT_UNLOCK_LEVEL - expedition_level, 0)
	return {
		"branch_id": "expedition",
		"required_level": GUILD_EXPLORER_SECOND_SLOT_UNLOCK_LEVEL,
		"current_level": expedition_level,
		"unlocked": unlocked,
		"slot_count": 2 if unlocked else 1,
		"status_text": "SECOND SLOT UNLOCKED" if unlocked else ("Unlocks at Expedition Lv %d (%d more)" % [GUILD_EXPLORER_SECOND_SLOT_UNLOCK_LEVEL, missing_levels]),
		"description": "Expedition Lv %d unlocks the second explorer slot." % GUILD_EXPLORER_SECOND_SLOT_UNLOCK_LEVEL,
	}


func _guild_explorer_slot_label(slot_index: int) -> String:
	return "EXPLORER SLOT %d" % (slot_index + 1)


func _guild_explorer_board_indices(rotation: int) -> Array:
	var indices: Array = []
	var mission_count := GUILD_EXPLORER_MISSIONS.size()
	if mission_count <= 0:
		return indices
	var start_index := posmod(rotation, mission_count)
	for offset in range(mission_count):
		indices.append(posmod(start_index + offset, mission_count))
	return indices


func _resolve_guild_explorer_reward_rows(base_rows: Array, effects: Dictionary) -> Array:
	var result: Array = []
	var logistics_effects := _as_dictionary(effects.get("logistics", {}))
	var reward_multiplier := maxf(float(logistics_effects.get("reward_multiplier", 1.0)), 1.0)
	for row_variant in base_rows:
		var row := _as_dictionary(row_variant).duplicate(true)
		if row.is_empty():
			continue
		var amount := maxi(_safe_int(row.get("amount", row.get("value", 0)), 0), 0)
		match str(row.get("grant_kind", "")):
			"profile_counter":
				var profile_key := str(row.get("profile_key", ""))
				if profile_key == "gold" or profile_key == "battle_coin":
					amount = maxi(int(round(float(amount) * reward_multiplier)), 1)
			"guild_contribution":
				amount = maxi(int(round(float(amount) * reward_multiplier)), 1)
		row["amount"] = amount
		result.append(row)
	return result


func _combine_reward_rows(base_rows: Array, bonus_rows: Array) -> Array:
	var combined := _sanitize_reward_row_array(base_rows)
	for row_variant in _sanitize_reward_row_array(bonus_rows):
		combined.append(_as_dictionary(row_variant).duplicate(true))
	return combined


func _build_guild_explorer_bonus_haul(base_reward_rows: Array, effective_force: int, required_force: int) -> Dictionary:
	var bonus_rows: Array = []
	var safe_required_force := maxi(required_force, 0)
	var safe_effective_force := maxi(effective_force, 0)
	var threshold_force := int(ceil(float(safe_required_force) * GUILD_EXPLORER_BONUS_HAUL_THRESHOLD_RATIO)) if safe_required_force > 0 else 0
	var force_ratio := float(safe_effective_force) / float(safe_required_force) if safe_required_force > 0 else 0.0
	var eligible := safe_required_force > 0 and safe_effective_force >= threshold_force
	if eligible:
		for row_variant in base_reward_rows:
			var row := _as_dictionary(row_variant)
			if row.is_empty():
				continue
			var bonus_amount := 0
			match str(row.get("grant_kind", "")):
				"profile_counter":
					var profile_key := str(row.get("profile_key", ""))
					if profile_key == "gold" or profile_key == "battle_coin":
						bonus_amount = maxi(int(floor(float(_safe_int(row.get("amount", row.get("value", 0)), 0)) * float(GUILD_EXPLORER_BONUS_HAUL_REWARD_PCT) / 100.0)), 1)
				"guild_contribution":
					bonus_amount = maxi(int(floor(float(_safe_int(row.get("amount", row.get("value", 0)), 0)) * float(GUILD_EXPLORER_BONUS_HAUL_REWARD_PCT) / 100.0)), 1)
			if bonus_amount <= 0:
				continue
			var bonus_row := row.duplicate(true)
			bonus_row["amount"] = bonus_amount
			bonus_row["source"] = "guild_explorer_bonus_haul"
			bonus_row["is_bonus_haul"] = true
			bonus_rows.append(bonus_row)
	var bonus_haul := _new_guild_explorer_bonus_haul_state()
	bonus_haul["eligible"] = eligible
	bonus_haul["perfect_expedition"] = eligible
	bonus_haul["threshold_force"] = threshold_force
	bonus_haul["effective_force"] = safe_effective_force
	bonus_haul["required_force"] = safe_required_force
	bonus_haul["force_ratio"] = force_ratio
	bonus_haul["bonus_reward_pct"] = GUILD_EXPLORER_BONUS_HAUL_REWARD_PCT
	bonus_haul["label"] = "PERFECT EXPEDITION" if eligible else "BONUS HAUL"
	if eligible:
		bonus_haul["summary_text"] = "Perfect expedition: force %d met the bonus-haul threshold of %d for +%d%% extra gold, battle coin, and contribution." % [
			safe_effective_force,
			threshold_force,
			GUILD_EXPLORER_BONUS_HAUL_REWARD_PCT,
		]
	else:
		bonus_haul["summary_text"] = "Bonus haul unlocks at %d effective force (%d%% of requirement)." % [
			threshold_force,
			int(round(GUILD_EXPLORER_BONUS_HAUL_THRESHOLD_RATIO * 100.0)),
		] if threshold_force > 0 else ""
	bonus_haul["reward_rows"] = bonus_rows
	bonus_haul["reward_preview"] = _reward_rows_preview(bonus_rows)
	return bonus_haul


func _resolve_guild_explorer_mission(mission: Dictionary, effects: Dictionary, effective_force: int = 0) -> Dictionary:
	if mission.is_empty():
		return {}
	var resolved := mission.duplicate(true)
	var expedition_effects := _as_dictionary(effects.get("expedition", {}))
	var duration_multiplier := maxf(float(expedition_effects.get("duration_multiplier", 1.0)), 0.70)
	var base_duration_seconds := maxi(_safe_int(mission.get("hours", 1), 1) * 3600, 3600)
	var resolved_duration_seconds := maxi(int(round(float(base_duration_seconds) * duration_multiplier)), 3600)
	var reward_rows: Array = mission.get("reward_rows", []).duplicate(true) if mission.get("reward_rows", []) is Array else []
	var resolved_base_reward_rows := _resolve_guild_explorer_reward_rows(reward_rows, effects)
	var bonus_haul := _build_guild_explorer_bonus_haul(resolved_base_reward_rows, effective_force, _safe_int(mission.get("force_requirement", 0), 0))
	var resolved_bonus_reward_rows := _sanitize_reward_row_array(bonus_haul.get("reward_rows", []))
	var resolved_reward_rows := _combine_reward_rows(resolved_base_reward_rows, resolved_bonus_reward_rows)
	resolved["hours"] = float(resolved_duration_seconds) / 3600.0
	resolved["duration_seconds"] = resolved_duration_seconds
	resolved["duration_text"] = _format_guild_explorer_duration(resolved_duration_seconds)
	resolved["base_reward_rows"] = resolved_base_reward_rows
	resolved["base_reward_preview"] = _reward_rows_preview(resolved_base_reward_rows)
	resolved["base_reward_text"] = _reward_grant_summary(resolved["base_reward_preview"])
	resolved["bonus_reward_rows"] = resolved_bonus_reward_rows
	resolved["bonus_reward_preview"] = _reward_rows_preview(resolved_bonus_reward_rows)
	resolved["bonus_reward_text"] = _reward_grant_summary(resolved["bonus_reward_preview"])
	resolved["bonus_haul"] = bonus_haul.duplicate(true)
	resolved["perfect_expedition"] = _safe_bool(bonus_haul.get("perfect_expedition", false))
	resolved["reward_rows"] = resolved_reward_rows
	resolved["reward_preview"] = _reward_rows_preview(resolved_reward_rows)
	resolved["reward_text"] = _reward_grant_summary(resolved["reward_preview"])
	return resolved


func _get_effective_guild_explorer_force() -> int:
	var base_force := get_guild_explorer_force()
	var effects := _as_dictionary(get_guild_upgrade_snapshot().get("effects", {}))
	var guild_monster_effects := _as_dictionary(effects.get("guild_monster", {}))
	var multiplier := maxf(float(guild_monster_effects.get("explorer_force_multiplier", 1.0)), 1.0)
	return maxi(int(round(float(base_force) * multiplier)), base_force)


func _reward_icon_frame_set_for_row(row: Dictionary) -> String:
	match str(row.get("grant_kind", "")):
		"guild_contribution":
			return "guild"
		"legend_stone":
			return "stone"
	return str(row.get("icon_frame_set", "item_icon"))


func _reward_icon_frame_name_for_row(row: Dictionary) -> String:
	if row.has("icon_frame_name"):
		return str(row.get("icon_frame_name", ""))
	var profile_key := _canonical_profile_counter_key(row.get("profile_key", ""))
	if profile_key.begins_with("super_random_key_"):
		var key_index := _super_random_key_index_for_profile_key(profile_key)
		if key_index >= 0:
			return "rewardicon_key_%d.png" % (key_index + 1)
	match str(row.get("grant_kind", "")):
		"legend_stone":
			return _legend_stone_frame_name(_safe_int(row.get("stone_id", row.get("legend_stone_id", 1)), 1))
		"profile_counter":
			match profile_key:
				"gold":
					return "rewardicon_gold.png"
				"battle_coin":
					return "rewardicon_battlecoin.png"
				"wine":
					return "rewardicon_wine.png"
				"stamina_potion":
					return "rewardicon_wine.png"
				"battle_wine":
					return "rewardicon_battlewine.png"
				"hell_wine":
					return "rewardicon_hellwine.png"
				"heart":
					return "rewardicon_heart.png"
				"daily_key":
					return "rewardicon_key_1.png"
				"attendance_tickets":
					return "rewardicon_attendanceticket.png"
				"gold_ticket":
					return "rewardicon_ticket_gold.png"
				"platinum_ticket":
					return "rewardicon_ticket_platinum.png"
				"silver_ticket":
					return "rewardicon_attendanceticket.png"
				"item_ticket":
					return "rewardicon_ticket_equip.png"
				"devil_ticket", "devil_ticket_2", "devil_ticket_3", "devil_free_ticket":
					return "rewardicon_ticket_devil.png"
				"random_box", "hellgate_envelope", "ranking_envelope", "locker", "locker_1", "locker_2", "locker_3":
					return "rewardicon_randombox.png"
				"super_random_box":
					return "rewardicon_superrandombox.png"
				"mix_stone_red", "mix_stone_blue", "mix_stone_green", "mix_stone_yellow":
					return "rewardicon_mixstone.png"
				"item_increase_turn", "item_emergency_portion", "item_skill_block":
					return "rewardicon_heart.png"
				"gems":
					return "rewardicon_gem.png"
		"guild_contribution":
			return "guild_battle_icon.png"
		"equipment_item":
			return "rewardicon_ticket_equip.png"
	return ""


func _reward_source_label(source: String) -> String:
	match source:
		"guild_explorer_bonus_haul":
			return "Bonus Haul"
		"guild_war_weekly":
			return "Guild War Weekly"
		"guild_explorer":
			return "Explorer Return"
	return source.replace("_", " ").to_upper()


func _reward_rows_preview(rows_variant: Variant) -> Array:
	var preview: Array = []
	if rows_variant is not Array:
		return preview
	for row_variant in rows_variant:
		var row: Dictionary = _as_dictionary(row_variant)
		if row.is_empty():
			continue
		var amount: int = max(int(row.get("amount", row.get("value", 0))), 0)
		preview.append({
			"label": str(row.get("label", "Reward")),
			"amount": amount,
			"amount_text": "x%d" % amount,
			"grant_kind": str(row.get("grant_kind", "")),
			"profile_key": str(row.get("profile_key", "")),
			"stone_id": _safe_int(row.get("stone_id", row.get("legend_stone_id", 0)), 0),
			"source": str(row.get("source", "")),
			"source_label": _reward_source_label(str(row.get("source", ""))),
			"icon_frame_set": _reward_icon_frame_set_for_row(row),
			"icon_frame_name": _reward_icon_frame_name_for_row(row),
			"is_bonus_haul": _safe_bool(row.get("is_bonus_haul", false)),
		})
	return preview


func _guild_explorer_visual_seed(parts: Array) -> int:
	var seed_text := PackedStringArray()
	for part_variant in parts:
		seed_text.append(str(part_variant))
	return "|".join(seed_text).hash()


func _guild_explorer_visual_event_kind(visual_seed: int, mode: String) -> String:
	if mode == "locked" or mode == "idle":
		return "none"
	var event_kinds := ["fight", "camp", "map", "weather"]
	return str(event_kinds[posmod(visual_seed, event_kinds.size())])


func _guild_explorer_visual_phase(progress: float) -> String:
	if progress < 0.10:
		return "depart"
	if progress < 0.45:
		return "travel"
	if progress < 0.70:
		return "event"
	return "return"


func _guild_explorer_visual_phase_progress(progress: float, phase: String) -> float:
	match phase:
		"depart":
			return clampf(progress / 0.10, 0.0, 1.0)
		"travel":
			return clampf((progress - 0.10) / 0.35, 0.0, 1.0)
		"event":
			return clampf((progress - 0.45) / 0.25, 0.0, 1.0)
		"return":
			return clampf((progress - 0.70) / 0.30, 0.0, 1.0)
	return 0.0


func _build_guild_explorer_visual_state(
	slot_state: Dictionary,
	active_mission: Dictionary,
	now_unix: int,
	locked: bool,
	active: bool,
	is_ready: bool,
	slot_index: int,
	selected_mission: int,
	board_rotation: int
) -> Dictionary:
	var mode := "idle"
	var phase := "idle"
	var started_at := 0
	var elapsed_seconds := 0
	var progress := 0.0
	var phase_progress := 0.0
	var ready_at := _safe_int(slot_state.get("ready_at", 0), 0)
	var duration := maxi(_safe_int(active_mission.get("duration_seconds", slot_state.get("resolved_duration_seconds", 0)), _safe_int(slot_state.get("resolved_duration_seconds", 0), 0)), 1)
	var visual_seed := 0
	if locked:
		mode = "locked"
		phase = "locked"
		visual_seed = _guild_explorer_visual_seed(["locked", slot_index, selected_mission, board_rotation])
	elif active:
		mode = "ready" if is_ready else "journey"
		started_at = _safe_int(slot_state.get("started_at", 0), 0)
		if started_at <= 0 and ready_at > 0:
			started_at = maxi(ready_at - duration, 0)
		elapsed_seconds = clampi(now_unix - started_at, 0, duration)
		progress = clampf(float(elapsed_seconds) / float(duration), 0.0, 1.0)
		if is_ready:
			progress = 1.0
			elapsed_seconds = duration
			phase = "ready"
			phase_progress = 1.0
		else:
			phase = _guild_explorer_visual_phase(progress)
			phase_progress = _guild_explorer_visual_phase_progress(progress, phase)
		visual_seed = _guild_explorer_visual_seed([str(active_mission.get("id", slot_state.get("mission_id", ""))), slot_index, started_at, ready_at])
	else:
		visual_seed = _guild_explorer_visual_seed(["preview", slot_index, selected_mission, board_rotation])
	return {
		"version": 1,
		"mode": mode,
		"seed": visual_seed,
		"started_at": started_at,
		"elapsed_seconds": elapsed_seconds,
		"journey_progress": progress,
		"phase": phase,
		"phase_progress": phase_progress,
		"event_kind": _guild_explorer_visual_event_kind(visual_seed, mode),
	}


func _build_guild_explorer_slot_snapshot(slot_state: Dictionary, mission_rows: Array, now_unix: int, effective_party_force: int, unlocked_slot_count: int, slot_index: int, board_rotation: int = 0) -> Dictionary:
	var selected_mission := clampi(_safe_int(slot_state.get("selected_mission", 0), 0), 0, maxi(mission_rows.size() - 1, 0))
	var selected_mission_data := _as_dictionary(mission_rows[selected_mission] if not mission_rows.is_empty() else {}).duplicate(true)
	var active: bool = _safe_bool(slot_state.get("active", false))
	var ready_at: int = _safe_int(slot_state.get("ready_at", 0), 0)
	var is_ready: bool = active and ready_at > 0 and now_unix >= ready_at
	var remaining_seconds := maxi(ready_at - now_unix, 0) if active and not is_ready else 0
	var active_mission := selected_mission_data.duplicate(true)
	if active:
		var active_id := str(slot_state.get("mission_id", ""))
		for mission_variant in mission_rows:
			var mission_data := _as_dictionary(mission_variant)
			if str(mission_data.get("id", "")) == active_id:
				active_mission = mission_data.duplicate(true)
				break
		active_mission["reward_rows"] = _sanitize_reward_row_array(slot_state.get("resolved_reward_rows", active_mission.get("reward_rows", [])))
		active_mission["base_reward_rows"] = _sanitize_reward_row_array(slot_state.get("resolved_base_reward_rows", active_mission.get("base_reward_rows", [])))
		active_mission["bonus_reward_rows"] = _sanitize_reward_row_array(slot_state.get("resolved_bonus_reward_rows", active_mission.get("bonus_reward_rows", [])))
		active_mission["reward_preview"] = _reward_rows_preview(active_mission["reward_rows"])
		active_mission["base_reward_preview"] = _reward_rows_preview(active_mission["base_reward_rows"])
		active_mission["bonus_reward_preview"] = _reward_rows_preview(active_mission["bonus_reward_rows"])
		active_mission["reward_text"] = _reward_grant_summary(active_mission["reward_preview"])
		active_mission["base_reward_text"] = _reward_grant_summary(active_mission["base_reward_preview"])
		active_mission["bonus_reward_text"] = _reward_grant_summary(active_mission["bonus_reward_preview"])
		active_mission["hours"] = float(slot_state.get("resolved_hours", active_mission.get("hours", 1.0)))
		active_mission["duration_seconds"] = _safe_int(slot_state.get("resolved_duration_seconds", active_mission.get("duration_seconds", 3600)), 3600)
		active_mission["duration_text"] = _format_guild_explorer_duration(active_mission["duration_seconds"])
		active_mission["force_requirement"] = _safe_int(slot_state.get("resolved_force_requirement", active_mission.get("force_requirement", 0)), 0)
		active_mission["title"] = str(slot_state.get("resolved_title", active_mission.get("title", "MISSION")))
		active_mission["tier"] = str(slot_state.get("resolved_tier", active_mission.get("tier", "")))
		active_mission["tag"] = str(slot_state.get("resolved_tag", active_mission.get("tag", "")))
		active_mission["description"] = str(slot_state.get("resolved_description", active_mission.get("description", "")))
		active_mission["bonus_text"] = str(slot_state.get("resolved_bonus_text", active_mission.get("bonus_text", "")))
		active_mission["bonus_haul"] = _sanitize_guild_explorer_bonus_haul(slot_state.get("resolved_bonus_haul", active_mission.get("bonus_haul", {})))
		active_mission["perfect_expedition"] = _safe_bool(_as_dictionary(active_mission.get("bonus_haul", {})).get("perfect_expedition", false))
	var locked := slot_index >= unlocked_slot_count
	var required_force := _safe_int(active_mission.get("force_requirement", selected_mission_data.get("force_requirement", 0)), 0)
	var visual_state := _build_guild_explorer_visual_state(slot_state, active_mission, now_unix, locked, active, is_ready, slot_index, selected_mission, board_rotation)
	var locked_party_ids := _sanitize_owned_card_id_array(slot_state.get("locked_party_ids", []))
	if active and locked_party_ids.is_empty():
		locked_party_ids = _sanitize_owned_card_id_array(_social_party_ids(guild_explorer_party))
	var status_text := "STANDBY"
	if locked:
		status_text = "LOCKED"
	elif is_ready:
		status_text = "READY TO CLAIM"
	elif active:
		status_text = "EXPEDITION AWAY"
	var timer_text := "READY" if is_ready else (_format_seconds_as_clock(remaining_seconds) if active else str(active_mission.get("duration_text", selected_mission_data.get("duration_text", ""))))
	var force_gap := maxi(required_force - effective_party_force, 0)
	var force_status_text := "Force %s / need %s" % [_format_number(effective_party_force), _format_number(required_force)]
	if locked:
		force_status_text = "Unlock Expedition Lv %d first" % GUILD_EXPLORER_SECOND_SLOT_UNLOCK_LEVEL
	elif force_gap > 0:
		force_status_text = "%s more force needed" % _format_number(force_gap)
	elif required_force > 0:
		force_status_text = "Force ready for this expedition"
	var reward_hint_text := str(active_mission.get("reward_text", selected_mission_data.get("reward_text", ""))).strip_edges()
	if reward_hint_text == "":
		var hint_rows_variant: Variant = active_mission.get("reward_rows", selected_mission_data.get("reward_rows", []))
		var hint_rows: Array = hint_rows_variant if hint_rows_variant is Array else []
		reward_hint_text = _reward_grant_summary(_reward_rows_preview(hint_rows))
	var bonus_haul := _as_dictionary(active_mission.get("bonus_haul", selected_mission_data.get("bonus_haul", {})))
	var dispatch_hint_text := "Dispatch locks these cards until return."
	if locked:
		dispatch_hint_text = "Upgrade Expedition to open this slot."
	elif is_ready:
		dispatch_hint_text = "Claim rewards to unlock this party."
	elif active:
		dispatch_hint_text = "Recall returns cards now with no rewards."
	elif force_gap > 0:
		dispatch_hint_text = "Raise explorer force or select an easier mission."
	elif _safe_bool(bonus_haul.get("eligible", false)):
		dispatch_hint_text = "Perfect expedition bonus is active."
	return {
		"slot_index": slot_index,
		"slot_label": _guild_explorer_slot_label(slot_index),
		"locked": locked,
		"unlock_rule": _guild_explorer_slot_unlock_snapshot(),
		"selected_mission": selected_mission,
		"selected_mission_data": selected_mission_data,
		"active": active,
		"ready": is_ready,
		"ready_at": ready_at,
		"remaining_seconds": remaining_seconds,
		"last_returned_at": _safe_int(slot_state.get("last_returned_at", 0), 0),
		"effective_force_at_dispatch": _safe_int(slot_state.get("effective_force_at_dispatch", 0), 0),
		"locked_party_ids": locked_party_ids,
		"locked_party_cards": _cards_for_owned_card_ids(locked_party_ids),
		"party_locked": active and not locked_party_ids.is_empty(),
		"active_mission": active_mission,
		"can_dispatch": not locked and not active and effective_party_force >= required_force,
		"locked_message": "" if not locked else ("Unlock Expedition Lv %d for this slot." % GUILD_EXPLORER_SECOND_SLOT_UNLOCK_LEVEL),
		"status_text": status_text,
		"timer_text": timer_text,
		"force_status_text": force_status_text,
		"reward_hint_text": reward_hint_text,
		"dispatch_hint_text": dispatch_hint_text,
		"visual_state": visual_state,
	}


func _guild_note_lines(note_text: String) -> Array:
	var lines: Array = []
	var cleaned := note_text.strip_edges()
	if cleaned.is_empty():
		return lines
	for segment in cleaned.split(",", false):
		var line := str(segment).strip_edges()
		if line.is_empty():
			continue
		lines.append(line)
	return lines


func _build_guild_war_reward_rows(upgrade_snapshot: Dictionary, war_info: Dictionary = {}) -> Array:
	var reward_rows: Array = []
	var gem_source := _as_dictionary(EconomyBalanceScript.gem_source("guild_weekly_reward"))
	var gem_amount := maxi(_safe_int(gem_source.get("gems", 10), 10), 0)
	var war_effects := _as_dictionary(_as_dictionary(upgrade_snapshot.get("effects", {})).get("war", {}))
	var weekly_boss_damage := maxi(_safe_int(war_info.get("weekly_boss_damage", 0), 0), 0)
	var damage_bonus := clampi(int(floor(float(weekly_boss_damage) / 500.0)) * 18, 0, 180)
	var battle_coin_amount := 180 + _safe_int(war_effects.get("battle_coin_bonus", 0), 0) + damage_bonus
	if gem_amount > 0:
		reward_rows.append({
			"label": "Gems",
			"amount": gem_amount,
			"grant_kind": "profile_counter",
			"profile_key": "gems",
			"source": "guild_war_weekly",
		})
	reward_rows.append({
		"label": "Battle Coin",
		"amount": battle_coin_amount,
		"grant_kind": "profile_counter",
		"profile_key": "battle_coin",
		"source": "guild_war_weekly",
	})
	if weekly_boss_damage > 0:
		reward_rows.append({
			"label": "Mix Stone",
			"amount": 1,
			"grant_kind": "profile_counter",
			"profile_key": "mix_stone_blue" if weekly_boss_damage >= 9000 else "mix_stone_red",
			"source": "guild_war_weekly",
		})
	return reward_rows


func _build_guild_war_snapshot(upgrade_snapshot: Dictionary) -> Dictionary:
	var war_info: Dictionary = _as_dictionary(guild_state.get("war", {})).duplicate(true)
	var effects := _as_dictionary(upgrade_snapshot.get("effects", {}))
	var war_effects := _as_dictionary(effects.get("war", {}))
	var guild_monster_snapshot := _as_dictionary(upgrade_snapshot.get("guild_monster", {})).duplicate(true)
	var base_max_stone := maxi(_safe_int(war_info.get("max_guild_stone", 0), 0), 0)
	var stone_capacity_bonus := maxi(_safe_int(war_effects.get("stone_capacity_bonus", 0), 0), 0)
	var effective_max_stone := base_max_stone + stone_capacity_bonus
	var guild_stone := clampi(_safe_int(war_info.get("guild_stone", 0), 0), 0, maxi(effective_max_stone, 0))
	var tier_snapshot := _guild_war_tier_snapshot(war_info, upgrade_snapshot)
	var boss_max_health := _guild_war_boss_max_health(war_info, upgrade_snapshot)
	var party_force := get_guild_force()
	var recommended_force := maxi(_safe_int(tier_snapshot.get("recommended_force", 1), 1), 1)
	var risk_label := _risk_label_for_force(party_force, recommended_force)
	var weekly_matches := maxi(_safe_int(war_info.get("weekly_matches", 0), 0), 0)
	var weekly_wins := maxi(_safe_int(war_info.get("weekly_wins", 0), 0), 0)
	var weekly_losses := maxi(_safe_int(war_info.get("weekly_losses", 0), 0), 0)
	var weekly_total_damage := maxi(_safe_int(war_info.get("weekly_total_damage", 0), 0), 0)
	var weekly_boss_damage := clampi(_safe_int(war_info.get("weekly_boss_damage", 0), 0), 0, boss_max_health)
	var weekly_best_damage := maxi(_safe_int(war_info.get("weekly_best_damage", 0), 0), 0)
	war_info["weekly_boss_damage"] = weekly_boss_damage
	var reward_rows := _build_guild_war_reward_rows(upgrade_snapshot, war_info)
	var reward_preview := _reward_rows_preview(reward_rows)
	var boss_remaining_health := maxi(boss_max_health - weekly_boss_damage, 0)
	var boss_defeated := boss_remaining_health <= 0
	var boss_progress_pct := clampf(float(weekly_boss_damage) / float(maxi(boss_max_health, 1)), 0.0, 1.0)
	var last_result := _as_dictionary(war_info.get("last_result", {})).duplicate(true)
	var last_result_text := "No guild-war battle recorded this week."
	if not last_result.is_empty():
		last_result_text = "%s / %s boss damage / +%d contribution" % [
			str(last_result.get("result_label", "RESULT")),
			_format_number(_safe_int(last_result.get("boss_damage_dealt", 0), 0)),
			_safe_int(last_result.get("contribution_gain", 0), 0),
		]
	var seconds_until_weekly_reset := get_seconds_until_next_local_weekly_reset(_weekly_profile_reset_iso_weekday(), _weekly_profile_reset_hour())
	war_info["seconds_until_reset"] = seconds_until_weekly_reset
	war_info["timer_text"] = _format_seconds_as_clock(seconds_until_weekly_reset)
	if str(war_info.get("state_label", "")).strip_edges().is_empty():
		war_info["state_label"] = "MATCH LIVE"
	war_info["reward_rows"] = reward_rows
	war_info["reward_preview"] = reward_preview
	war_info["reward_text"] = _reward_grant_summary(reward_preview)
	war_info["reward_notes"] = _guild_note_lines(str(war_info.get("reward_note", "")))
	war_info["result_notes"] = _guild_note_lines(str(war_info.get("result_note", "")))
	war_info["weekly_matches"] = weekly_matches
	war_info["weekly_wins"] = weekly_wins
	war_info["weekly_losses"] = weekly_losses
	war_info["weekly_total_damage"] = weekly_total_damage
	war_info["weekly_boss_damage"] = weekly_boss_damage
	war_info["weekly_best_damage"] = weekly_best_damage
	war_info["tier"] = tier_snapshot.duplicate(true)
	war_info["tier_label"] = str(tier_snapshot.get("label", "SCOUT"))
	war_info["recommended_force"] = recommended_force
	war_info["party_force"] = party_force
	war_info["risk_label"] = risk_label
	war_info["risk_text"] = "REC %s / FORCE %s / %s" % [_format_number(recommended_force), _format_number(party_force), risk_label]
	war_info["weekly_summary_text"] = "%d match(es) / %d win(s) / %s boss damage" % [
		weekly_matches,
		weekly_wins,
		_format_number(weekly_boss_damage),
	]
	war_info["boss_state"] = {
		"max_health": boss_max_health,
		"remaining_health": boss_remaining_health,
		"damage": weekly_boss_damage,
		"defeated": boss_defeated,
		"progress_pct": boss_progress_pct,
		"hp_text": "%s / %s HP" % [_format_number(boss_remaining_health), _format_number(boss_max_health)],
		"progress_text": "%s dealt (%d%%)" % [_format_number(weekly_boss_damage), int(round(boss_progress_pct * 100.0))],
		"tier_label": str(tier_snapshot.get("label", "SCOUT")),
		"recommended_force": recommended_force,
		"party_force": party_force,
		"risk_label": risk_label,
	}
	war_info["last_result"] = last_result
	war_info["last_result_text"] = last_result_text
	war_info["recent_logs"] = _sanitize_guild_war_recent_logs(war_info.get("recent_logs", []))
	war_info["reward_available"] = weekly_matches > 0 and weekly_boss_damage > 0 and not _safe_bool(war_info.get("reward_claimed", false))
	war_info["reward_progress_text"] = "Weekly chest ready: %s" % str(war_info.get("reward_text", "")) if _safe_bool(war_info["reward_available"]) else ("Weekly chest claimed." if _safe_bool(war_info.get("reward_claimed", false)) else "Deal damage this week to unlock chest.")
	war_info["attack_hint_text"] = "Spend 1 Guild Stone to attack the boss." if guild_stone > 0 and not boss_defeated else ("Boss defeated for this week." if boss_defeated else "Wait for Guild Stones before attacking.")
	war_info["stone_state"] = {
		"current": guild_stone,
		"base_max": base_max_stone,
		"effective_max": effective_max_stone,
		"capacity_bonus": stone_capacity_bonus,
		"available": guild_stone > 0 and not boss_defeated,
		"missing": maxi(effective_max_stone - guild_stone, 0),
		"status_text": "Guild monster defeated" if boss_defeated else "%d / %d stones ready" % [guild_stone, effective_max_stone],
	}
	war_info["upgrade_benefits"] = [
		{
			"label": "Weekly Battle Coin Bonus",
			"value": _safe_int(war_effects.get("battle_coin_bonus", 0), 0),
			"value_text": "+%d" % _safe_int(war_effects.get("battle_coin_bonus", 0), 0),
		},
		{
			"label": "Guild Stone Capacity",
			"value": stone_capacity_bonus,
			"value_text": "+%d" % stone_capacity_bonus,
		},
		{
			"label": "Guild Monster Support",
			"value": _safe_int(guild_monster_snapshot.get("level", 1), 1),
			"value_text": str(guild_monster_snapshot.get("bonus_text", "")),
		},
	]
	war_info["guild_monster_snapshot"] = {
		"name": str(war_info.get("guildmon_name", guild_monster_snapshot.get("name", "Guildmon"))),
		"base_level": maxi(_safe_int(war_info.get("guildmon_level", 1), 1), 1),
		"empowered_level": maxi(_safe_int(guild_monster_snapshot.get("level", 1), 1), 1),
		"bonus_text": str(guild_monster_snapshot.get("bonus_text", "")),
	}
	return war_info


func _sanitize_hellgate_state(state_data: Dictionary) -> Dictionary:
	var state := DEFAULT_HELLGATE_STATE.duplicate(true)
	state["gates"] = _hellgate_catalog_gate_rows(state.get("gates", []))
	state["tutorial_seen"] = _safe_bool(state_data.get("tutorial_seen", state["tutorial_seen"]))
	state["selected_gate"] = clampi(int(state_data.get("selected_gate", state["selected_gate"])), 0, maxi((state.get("gates", []) as Array).size() - 1, 0))
	state["selected_chest"] = clampi(int(state_data.get("selected_chest", state["selected_chest"])), 0, 3)
	return state


func _sanitize_guild_state(state_data: Dictionary) -> Dictionary:
	var state := DEFAULT_GUILD_STATE.duplicate(true)
	state["joined"] = _safe_bool(state_data.get("joined", state["joined"]))
	state["selected_tab"] = clampi(int(state_data.get("selected_tab", state["selected_tab"])), 0, 3)
	state["selected_mode"] = "joined"
	state["attendance_claimed"] = _safe_bool(state_data.get("attendance_claimed", state["attendance_claimed"]))
	state["attendance_reset_stamp"] = str(state_data.get("attendance_reset_stamp", state["attendance_reset_stamp"])).strip_edges()
	state["discover_refresh_count"] = max(int(state_data.get("discover_refresh_count", state["discover_refresh_count"])), 0)
	if state_data.get("guild", {}) is Dictionary:
		var guild_info: Dictionary = _as_dictionary(state.get("guild", {})).duplicate(true)
		var incoming_guild: Dictionary = _as_dictionary(state_data.get("guild", {}))
		for key in incoming_guild.keys():
			guild_info[key] = incoming_guild.get(key)
		guild_info["name"] = str(guild_info.get("name", "GUILD")).substr(0, 24)
		guild_info["intro"] = str(guild_info.get("intro", "")).substr(0, 140)
		guild_info["level"] = maxi(_safe_int(guild_info.get("level", 1), 1), 1)
		guild_info["exp"] = maxi(_safe_int(guild_info.get("exp", 0), 0), 0)
		guild_info["exp_max"] = maxi(_safe_int(guild_info.get("exp_max", 2000), 2000), 2000)
		guild_info["contribution"] = maxi(_safe_int(guild_info.get("contribution", 0), 0), 0)
		guild_info["member_count"] = maxi(_safe_int(guild_info.get("member_count", 1), 1), 1)
		guild_info["max_members"] = maxi(_safe_int(guild_info.get("max_members", 10), 10), 10)
		guild_info["badge_emblem_index"] = clampi(_safe_int(guild_info.get("badge_emblem_index", 0), 0), 0, 19)
		state["guild"] = guild_info
	if state_data.get("members", []) is Array and not (state_data.get("members", []) as Array).is_empty():
		state["members"] = (state_data.get("members", []) as Array).duplicate(true)
	if state_data.get("recommended_guilds", []) is Array and not (state_data.get("recommended_guilds", []) as Array).is_empty():
		state["recommended_guilds"] = (state_data.get("recommended_guilds", []) as Array).duplicate(true)
	if state_data.get("ranking_rows", []) is Array and not (state_data.get("ranking_rows", []) as Array).is_empty():
		state["ranking_rows"] = (state_data.get("ranking_rows", []) as Array).duplicate(true)
	if state_data.get("war", {}) is Dictionary:
		var war_info: Dictionary = _as_dictionary(state.get("war", {})).duplicate(true)
		var incoming_war: Dictionary = _as_dictionary(state_data.get("war", {}))
		for key in incoming_war.keys():
			war_info[key] = incoming_war.get(key)
		war_info["state_label"] = str(war_info.get("state_label", ""))
		war_info["timer_text"] = str(war_info.get("timer_text", ""))
		war_info["enemy_guild_name"] = str(war_info.get("enemy_guild_name", "Enemy Guild"))
		war_info["enemy_guild_level"] = maxi(_safe_int(war_info.get("enemy_guild_level", 1), 1), 1)
		war_info["guildmon_name"] = str(war_info.get("guildmon_name", "Guildmon"))
		war_info["guildmon_level"] = maxi(_safe_int(war_info.get("guildmon_level", 1), 1), 1)
		war_info["boss_max_health"] = maxi(_safe_int(war_info.get("boss_max_health", 6050), 6050), 1)
		war_info["guild_stone"] = maxi(_safe_int(war_info.get("guild_stone", 0), 0), 0)
		war_info["max_guild_stone"] = maxi(_safe_int(war_info.get("max_guild_stone", 0), 0), 0)
		war_info["reward_claimed"] = _safe_bool(war_info.get("reward_claimed", false))
		war_info["reward_reset_week_stamp"] = str(war_info.get("reward_reset_week_stamp", "")).strip_edges()
		war_info["weekly_matches"] = maxi(_safe_int(war_info.get("weekly_matches", 0), 0), 0)
		war_info["weekly_wins"] = maxi(_safe_int(war_info.get("weekly_wins", 0), 0), 0)
		war_info["weekly_losses"] = maxi(_safe_int(war_info.get("weekly_losses", 0), 0), 0)
		war_info["weekly_total_damage"] = maxi(_safe_int(war_info.get("weekly_total_damage", 0), 0), 0)
		war_info["weekly_boss_damage"] = maxi(_safe_int(war_info.get("weekly_boss_damage", 0), 0), 0)
		war_info["weekly_best_damage"] = maxi(_safe_int(war_info.get("weekly_best_damage", 0), 0), 0)
		war_info["active_match_id"] = str(war_info.get("active_match_id", "")).strip_edges()
		war_info["last_match_id"] = str(war_info.get("last_match_id", "")).strip_edges()
		war_info["last_battle_unix"] = maxi(_safe_int(war_info.get("last_battle_unix", 0), 0), 0)
		war_info["last_result"] = _as_dictionary(war_info.get("last_result", {})).duplicate(true)
		war_info["recent_logs"] = _sanitize_guild_war_recent_logs(war_info.get("recent_logs", []))
		war_info["result_checked"] = _safe_bool(war_info.get("result_checked", false))
		war_info["reward_note"] = str(war_info.get("reward_note", ""))
		war_info["result_note"] = str(war_info.get("result_note", ""))
		state["war"] = war_info
	if state_data.get("upgrades", {}) is Dictionary:
		var upgrade_info := _new_guild_upgrade_state()
		var incoming_upgrades := _as_dictionary(state_data.get("upgrades", {}))
		for branch_id in ["expedition", "war", "logistics", "guild_monster"]:
			var branch_def := _as_dictionary(GUILD_UPGRADE_BRANCHES.get(branch_id, {}))
			upgrade_info[branch_id] = clampi(_safe_int(incoming_upgrades.get(branch_id, upgrade_info[branch_id]), 0), 0, _safe_int(branch_def.get("max_level", 0), 0))
		state["upgrades"] = upgrade_info
	if state_data.get("explorer", {}) is Dictionary:
		var explorer_info: Dictionary = _new_guild_explorer_state()
		var incoming_explorer: Dictionary = _as_dictionary(state_data.get("explorer", {}))
		for key in incoming_explorer.keys():
			explorer_info[key] = incoming_explorer.get(key)
		var slots: Array = []
		if incoming_explorer.get("slots", []) is Array:
			for slot_variant in incoming_explorer.get("slots", []):
				slots.append(_sanitize_guild_explorer_slot_state(slot_variant))
				if slots.size() >= GUILD_EXPLORER_MAX_SLOTS:
					break
		if slots.is_empty():
			slots.append(_sanitize_guild_explorer_slot_state(explorer_info))
		while slots.size() < GUILD_EXPLORER_MAX_SLOTS:
			slots.append(_new_guild_explorer_slot_state())
		explorer_info["slots"] = slots
		explorer_info["selected_slot"] = clampi(_safe_int(explorer_info.get("selected_slot", 0), 0), 0, GUILD_EXPLORER_MAX_SLOTS - 1)
		explorer_info["mission_board_rotation"] = maxi(_safe_int(explorer_info.get("mission_board_rotation", 0), 0), 0)
		explorer_info["mission_board_refresh_count"] = maxi(_safe_int(explorer_info.get("mission_board_refresh_count", 0), 0), 0)
		explorer_info["mission_board_last_refresh_at"] = maxi(_safe_int(explorer_info.get("mission_board_last_refresh_at", 0), 0), 0)
		state["explorer"] = _mirror_primary_guild_explorer_slot_state(explorer_info)
	state["explorer"] = _mirror_primary_guild_explorer_slot_state(_as_dictionary(state.get("explorer", {})).duplicate(true))
	return state


func _sanitize_quest_progress(progress_data: Dictionary) -> Dictionary:
	var result := DEFAULT_QUEST_PROGRESS.duplicate(true)
	var cleared_stage_ids: Array = []
	if progress_data.get("cleared_stage_ids", []) is Array:
		for entry in progress_data.get("cleared_stage_ids", []):
			var stage_id := str(entry)
			if stage_id.is_empty() or cleared_stage_ids.has(stage_id):
				continue
			cleared_stage_ids.append(stage_id)
	result["cleared_stage_ids"] = cleared_stage_ids
	var perfect_stage_ids: Array = []
	if progress_data.get("perfect_stage_ids", []) is Array:
		for entry in progress_data.get("perfect_stage_ids", []):
			var stage_id := str(entry)
			if stage_id.is_empty() or perfect_stage_ids.has(stage_id):
				continue
			perfect_stage_ids.append(stage_id)
	result["perfect_stage_ids"] = perfect_stage_ids
	result["stage_reward_unlocks"] = _sanitize_stage_reward_unlocks(progress_data.get("stage_reward_unlocks", {}))
	result["recent_stage_card_catalog_ids"] = _sanitize_recent_catalog_history(progress_data.get("recent_stage_card_catalog_ids", []), STAGE_RECENT_CATALOG_HISTORY_LIMIT)
	var boss_roulette_claimed_stage_ids: Array = []
	if progress_data.get("boss_roulette_claimed_stage_ids", []) is Array:
		for entry in progress_data.get("boss_roulette_claimed_stage_ids", []):
			var stage_id := str(entry).strip_edges()
			if stage_id.is_empty() or boss_roulette_claimed_stage_ids.has(stage_id):
				continue
			boss_roulette_claimed_stage_ids.append(stage_id)
	result["boss_roulette_claimed_stage_ids"] = boss_roulette_claimed_stage_ids
	result["pending_story_boss_roulette_spin"] = _sanitize_story_boss_roulette_pending_spin(progress_data.get("pending_story_boss_roulette_spin", {}))
	var story_seen_event_ids: Array = []
	if progress_data.get("story_seen_event_ids", []) is Array:
		for entry in progress_data.get("story_seen_event_ids", []):
			var event_id := str(entry)
			if event_id.is_empty() or story_seen_event_ids.has(event_id):
				continue
			story_seen_event_ids.append(event_id)
	result["story_seen_event_ids"] = story_seen_event_ids
	if not _as_dictionary(progress_data.get("pending_nav_context", {})).is_empty() or not _as_dictionary(progress_data.get("pending_return_context", {})).is_empty():
		_loaded_save_needs_resave = true
	result["pending_nav_context"] = {}
	result["pending_return_context"] = {}
	return result


func _sanitize_stage_reward_unlocks(unlocks_variant: Variant) -> Dictionary:
	var result: Dictionary = {}
	var unlocks: Dictionary = _as_dictionary(unlocks_variant)
	for stage_key_variant in unlocks.keys():
		var stage_id: String = str(stage_key_variant).strip_edges()
		if stage_id.is_empty():
			continue
		var stage_data: Dictionary = _as_dictionary(unlocks.get(stage_key_variant, {}))
		var raw_revealed: Dictionary = _as_dictionary(stage_data.get("revealed_slots", stage_data))
		var revealed_slots: Dictionary = {}
		for slot_key_variant in raw_revealed.keys():
			var slot_id: String = str(slot_key_variant).strip_edges()
			if slot_id.is_empty():
				continue
			var reward: Dictionary = _as_dictionary(raw_revealed.get(slot_key_variant, {})).duplicate(true)
			if reward.is_empty():
				continue
			reward["stage_id"] = str(reward.get("stage_id", stage_id))
			reward["stage_reward_slot_id"] = str(reward.get("stage_reward_slot_id", slot_id))
			revealed_slots[slot_id] = reward
		if revealed_slots.is_empty():
			continue
		result[stage_id] = {
			"revealed_slots": revealed_slots,
			"unlocked_count": revealed_slots.size(),
			"updated_at_unix": maxi(_safe_int(stage_data.get("updated_at_unix", 0), 0), 0),
		}
	return result


func _quest_cleared_stage_ids() -> Array:
	var result: Array = []
	var stored: Variant = quest_progress.get("cleared_stage_ids", [])
	if stored is Array:
		for entry in stored:
			var stage_id := str(entry)
			if stage_id.is_empty() or result.has(stage_id):
				continue
			result.append(stage_id)
	return result


func _quest_perfect_stage_ids() -> Array:
	var result: Array = []
	var stored: Variant = quest_progress.get("perfect_stage_ids", [])
	if stored is Array:
		for entry in stored:
			var stage_id := str(entry)
			if stage_id.is_empty() or result.has(stage_id):
				continue
			result.append(stage_id)
	return result


func _quest_story_seen_event_ids() -> Array:
	var result: Array = []
	var stored: Variant = quest_progress.get("story_seen_event_ids", [])
	if stored is Array:
		for entry in stored:
			var event_id := str(entry)
			if event_id.is_empty() or result.has(event_id):
				continue
			result.append(event_id)
	return result


func _quest_stage_id(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> String:
	if land_id.is_empty() or location_number <= 0 or dungeon_index < 0 or stage_number <= 0:
		return ""
	return "%s_loc%d_dun%d_stage%d" % [land_id, location_number, dungeon_index + 1, stage_number]


func _quest_land_ids_in_order() -> Array:
	var result: Array = []
	for land in QuestCampaignCatalogScript.LANDS:
		if land is not Dictionary:
			continue
		var land_id := str((land as Dictionary).get("id", ""))
		if land_id.is_empty():
			continue
		result.append(land_id)
	return result


func _sanitize_social_party(saved_entries: Variant, slot_count: int, fallback_cards_or_provider: Variant, allow_empty_saved_slots: bool = false) -> Array:
	var result: Array = []
	for _slot in range(maxi(slot_count, 0)):
		result.append(null)
	var has_saved_entries := saved_entries is Array
	if has_saved_entries:
		var saved_ids := saved_entries as Array
		for slot_index in range(min(saved_ids.size(), result.size())):
			var saved_entry: Variant = saved_ids[slot_index]
			if saved_entry is Dictionary:
				var saved_card: Dictionary = saved_entry as Dictionary
				if is_party_assignable_card(saved_card):
					result[slot_index] = saved_card.duplicate(true)
				continue
			var saved_id := _safe_int(saved_entry, -1)
			if saved_id <= 0:
				continue
			var card := get_owned_card_by_id(saved_id)
			if card.is_empty() or not is_party_assignable_card(card):
				continue
			result[slot_index] = card.duplicate(true)
	if allow_empty_saved_slots and has_saved_entries:
		return result
	var fallback_cards: Array = []
	if fallback_cards_or_provider is Callable:
		var provided: Variant = (fallback_cards_or_provider as Callable).call()
		fallback_cards = provided if provided is Array else []
	elif fallback_cards_or_provider is Array:
		fallback_cards = fallback_cards_or_provider
	var fallback_index := 0
	for slot_index in range(result.size()):
		if result[slot_index] != null:
			continue
		while fallback_index < fallback_cards.size():
			var fallback = fallback_cards[fallback_index]
			fallback_index += 1
			if fallback is Dictionary and is_party_assignable_card(fallback as Dictionary):
				result[slot_index] = (fallback as Dictionary).duplicate(true)
				break
	return result


func _top_owned_cards_by_force(count: int) -> Array:
	var ranked: Array = []
	for card in owned_cards:
		if card is not Dictionary:
			continue
		var resolved := _apply_card_level_state(card)
		if not is_party_assignable_card(resolved):
			continue
		ranked.append(resolved)
	ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var force_a := int(a.get("atk", 0)) + int(a.get("hp", 0))
		var force_b := int(b.get("atk", 0)) + int(b.get("hp", 0))
		if force_a == force_b:
			return int(a.get("id", 0)) < int(b.get("id", 0))
		return force_a > force_b
	)
	return ranked.slice(0, mini(count, ranked.size()))


func _get_default_battle_party_cards() -> Array:
	var selected: Array = []
	var seen_ids := {}
	for card in active_party:
		if card is not Dictionary:
			continue
		var card_id := int(card.get("id", -1))
		if card_id <= 0 or seen_ids.has(card_id):
			continue
		seen_ids[card_id] = true
		selected.append(card.duplicate(true))
	for card in _top_owned_cards_by_force(BATTLE_MODE_PARTY_SLOT_COUNT * 2):
		if card is not Dictionary:
			continue
		var card_id := int(card.get("id", -1))
		if card_id <= 0 or seen_ids.has(card_id):
			continue
		seen_ids[card_id] = true
		selected.append(card.duplicate(true))
		if selected.size() >= BATTLE_MODE_PARTY_SLOT_COUNT:
			break
	return selected


func _persist_battle_party_ids_to_state() -> void:
	var state := _sanitize_battle_mode_state(player_profile.get("battle_mode_state", {}))
	state["battle_party_ids"] = _social_party_ids(battle_party)
	player_profile["battle_mode_state"] = state


func _get_default_guild_party_cards() -> Array:
	var selected: Array = []
	var seen_ids := {}
	for card in active_party:
		if card is not Dictionary:
			continue
		var card_id := int(card.get("id", -1))
		if card_id <= 0 or seen_ids.has(card_id):
			continue
		seen_ids[card_id] = true
		selected.append(card.duplicate(true))
	for card in _top_owned_cards_by_force(8):
		if card is not Dictionary:
			continue
		var card_id := int(card.get("id", -1))
		if card_id <= 0 or seen_ids.has(card_id):
			continue
		seen_ids[card_id] = true
		selected.append(card.duplicate(true))
		if selected.size() >= 4:
			break
	return selected


func _get_default_guild_explorer_party_cards() -> Array:
	var selected: Array = []
	var seen_ids := {}
	for card in _top_owned_cards_by_force(8):
		if card is not Dictionary:
			continue
		var card_id := int(card.get("id", -1))
		if card_id <= 0 or seen_ids.has(card_id):
			continue
		seen_ids[card_id] = true
		selected.append(card.duplicate(true))
		if selected.size() >= 4:
			break
	return selected


func _set_social_party_slot(target_party: Array, slot_index: int, card_id: int, slot_count: int, notify_change: bool) -> bool:
	if slot_index < 0 or slot_index >= slot_count:
		return false
	var card := get_owned_card_by_id(card_id)
	if card.is_empty():
		return false
	if not is_party_assignable_card(card):
		return false
	while target_party.size() < slot_count:
		target_party.append(null)
	var existing_slot := -1
	for index in range(target_party.size()):
		var existing = target_party[index]
		if existing is Dictionary and int(existing.get("id", -1)) == card_id:
			existing_slot = index
			break
	if existing_slot >= 0 and existing_slot != slot_index:
		var displaced = target_party[slot_index]
		target_party[slot_index] = card.duplicate(true)
		target_party[existing_slot] = displaced.duplicate(true) if displaced is Dictionary else null
	else:
		target_party[slot_index] = card.duplicate(true)
	if notify_change:
		save_game()
		social_state_changed.emit()
	return true


func _social_picker_candidates(target_party: Array, reserved_slots: Array = []) -> Array:
	var blocked_ids := {}
	for slot_index in range(target_party.size()):
		if reserved_slots.has(slot_index):
			continue
		var card = target_party[slot_index]
		if card is not Dictionary:
			continue
		var card_id := int(card.get("id", -1))
		if card_id > 0:
			blocked_ids[card_id] = true
	var candidates: Array = []
	for card in owned_cards:
		var card_id := int(card.get("id", -1))
		if card_id <= 0 or blocked_ids.has(card_id):
			continue
		var resolved := card_catalog.enrich_owned_card(card)
		if not is_party_assignable_card(resolved):
			continue
		candidates.append(resolved)
	return candidates


func _party_force_total(party_cards: Array) -> int:
	var total := 0
	for card in party_cards:
		if card is not Dictionary:
			continue
		total += int(card.get("atk", 0)) + int(card.get("hp", 0))
	return total


func get_active_card_set_rows_for_cards(cards: Array, category_hash: int = CardSetCatalogScript.CATEGORY_ALL) -> Array:
	return card_set_catalog.query_active_party_sets(cards, category_hash)


func get_card_set_bonus_summary_for_active_party(category_hash: int = CardSetCatalogScript.CATEGORY_ALL) -> Dictionary:
	var rows := card_set_catalog.query_active_party_sets(get_active_party_cards(), category_hash)
	return card_set_catalog.bonus_summary_for_rows(rows)


func _battle_config_set_bonus_summary(battle_config: Dictionary) -> Dictionary:
	var party_payload := _as_dictionary(battle_config.get("party_payload", {}))
	var summary := _as_dictionary(party_payload.get("set_bonus_summary", {})).duplicate(true)
	if not summary.is_empty():
		return summary
	var rows := card_set_catalog.query_active_party_sets(get_active_party_cards(), CardSetCatalogScript.CATEGORY_QUEST)
	return card_set_catalog.bonus_summary_for_rows(rows)


func _attack_contributions_for_card(card: Dictionary, attack_value: int) -> Dictionary:
	var colors := _card_type_colors(card)
	var result := {}
	var attack := maxi(attack_value, 0)
	if colors.is_empty() or attack <= 0:
		return result
	if colors.size() < 2:
		result[colors[0]] = attack
		return result
	var primary_attack := int(ceil(float(attack) * 0.5))
	result[colors[0]] = primary_attack
	result[colors[1]] = attack - primary_attack
	return result


func _refresh_battle_card_attack_contributions(battle_card: Dictionary) -> void:
	var colors := _card_type_colors(battle_card)
	var primary_color := colors[0] if not colors.is_empty() else _normalize_card_color_name(str(battle_card.get("color", "")))
	if primary_color != "":
		battle_card["color"] = primary_color
		battle_card["primary_color"] = primary_color
	if colors.size() > 1:
		battle_card["secondary_color"] = colors[1]
	battle_card["type_colors"] = colors
	battle_card["is_multicolor"] = colors.size() >= 2
	battle_card["attack_contributions"] = _attack_contributions_for_card(battle_card, _safe_int(battle_card.get("battle_attack", 0), 0))


func _add_battle_card_to_payload_totals(attacks: Dictionary, names: Dictionary, display_cards: Dictionary, battle_card: Dictionary) -> void:
	var contributions := _as_dictionary(battle_card.get("attack_contributions", {}))
	if contributions.is_empty():
		contributions = _attack_contributions_for_card(battle_card, _battle_attack_for_card(battle_card))
	for color_variant in contributions.keys():
		var color := _normalize_card_color_name(str(color_variant))
		if color == "" or not attacks.has(color):
			continue
		var amount := maxi(_safe_int(contributions.get(color_variant, 0), 0), 0)
		if amount <= 0:
			continue
		attacks[color] = _safe_int(attacks.get(color, 0), 0) + amount
		var current_display = display_cards.get(color, null)
		if current_display == null or _party_card_score(battle_card) > _party_card_score(current_display as Dictionary):
			display_cards[color] = battle_card.duplicate(true)
			names[color] = str(battle_card.get("name", DEFAULT_PARTY_NAMES[color]))


func _apply_card_set_bonuses_to_party_payload(payload: Dictionary, cards: Array, category_hash: int) -> Dictionary:
	var updated := payload.duplicate(true)
	if category_hash <= 0:
		return updated
	var active_rows := card_set_catalog.query_active_party_sets(cards, category_hash)
	var summary := card_set_catalog.bonus_summary_for_rows(active_rows)
	var set_effects := card_set_catalog.runtime_effects_for_rows(active_rows)
	var legend_stone_summary := _legend_stone_attribute_bonus_summary(float(summary.get("legend_stone_percent", 0.0)))
	updated["active_card_sets"] = active_rows.duplicate(true)
	updated["set_effects"] = set_effects.duplicate(true)
	updated["set_bonus_summary"] = summary.duplicate(true)
	updated["quest_reward_bonus_percent"] = float(summary.get("quest_reward_percent", 0.0))
	updated["legend_stone_set_bonus_percent"] = float(summary.get("legend_stone_percent", 0.0))
	updated["legend_stone_bonus_summary"] = legend_stone_summary.duplicate(true)
	updated["legend_stone_attribute_bonus_percent"] = float(legend_stone_summary.get("set_extra_attribute_percent", 0.0))
	if active_rows.is_empty():
		return updated

	var card_payload: Array = updated.get("cards", []) if updated.get("cards", []) is Array else []
	var legend_stone_ratio := float(legend_stone_summary.get("set_extra_attribute_percent", 0.0))
	var party_atk_ratio := float(summary.get("party_atk_percent", 0.0)) + legend_stone_ratio
	var party_hp_ratio := float(summary.get("party_hp_percent", 0.0)) + legend_stone_ratio
	var class_atk := _as_dictionary(summary.get("class_atk_percent", {}))
	var class_hp := _as_dictionary(summary.get("class_hp_percent", {}))
	var any_card_changed := false
	for index in range(card_payload.size()):
		if card_payload[index] is not Dictionary:
			continue
		var battle_card := (card_payload[index] as Dictionary).duplicate(true)
		var class_id := _class_id_for_card_entry(battle_card)
		var attack_ratio := party_atk_ratio + float(class_atk.get(class_id, class_atk.get(str(class_id), 0.0)))
		var health_ratio := party_hp_ratio + float(class_hp.get(class_id, class_hp.get(str(class_id), 0.0)))
		if attack_ratio > 0.0:
			battle_card["battle_attack"] = maxi(int(round(float(battle_card.get("battle_attack", _battle_attack_for_card(battle_card))) * (1.0 + attack_ratio))), 1)
			any_card_changed = true
		if health_ratio > 0.0:
			battle_card["battle_health"] = maxi(int(round(float(battle_card.get("battle_health", _battle_health_for_card(battle_card))) * (1.0 + health_ratio))), 1)
			any_card_changed = true
		_refresh_battle_card_attack_contributions(battle_card)
		card_payload[index] = battle_card
	if any_card_changed:
		_rebuild_party_payload_totals_from_cards(updated, card_payload)
	return updated


func _legend_stone_attribute_bonus_summary(set_boost_ratio: float) -> Dictionary:
	var slots := _sanitize_numeric_array(player_profile.get("legend_slots", []), 4, 0, 0)
	var equipped_count := 0
	for slot_value in slots:
		if int(slot_value) > 0:
			equipped_count += 1
	var base_ratio := float(equipped_count) * LEGEND_STONE_BASE_ATTRIBUTE_RATIO
	var boost_ratio := clampf(set_boost_ratio, 0.0, 2.0)
	var effective_ratio := base_ratio * (1.0 + boost_ratio)
	return {
		"equipped_count": equipped_count,
		"base_attribute_percent": base_ratio,
		"set_boost_percent": boost_ratio,
		"effective_attribute_percent": effective_ratio,
		"set_extra_attribute_percent": maxf(effective_ratio - base_ratio, 0.0),
	}


func _rebuild_party_payload_totals_from_cards(payload: Dictionary, card_payload: Array) -> void:
	var attacks := DEFAULT_BATTLE_ATTACKS.duplicate(true)
	for color_key in attacks.keys():
		attacks[color_key] = 0
	var names := DEFAULT_PARTY_NAMES.duplicate(true)
	var display_cards := {"red": null, "blue": null, "green": null, "yellow": null}
	var total_health := 0
	var valid_party_card_count := 0
	for card_variant in card_payload:
		if card_variant is not Dictionary:
			continue
		var battle_card := card_variant as Dictionary
		var battle_health := maxi(_safe_int(battle_card.get("battle_health", 0), 0), 0)
		if battle_health > 0:
			total_health += battle_health
			valid_party_card_count += 1
		_add_battle_card_to_payload_totals(attacks, names, display_cards, battle_card)
	payload["cards"] = card_payload
	payload["attacks"] = attacks
	payload["names"] = names
	if valid_party_card_count > 0:
		payload["max_health"] = total_health


func build_party_payload_from_cards(cards: Array, set_category_hash: int = 0) -> Dictionary:
	var attacks := DEFAULT_BATTLE_ATTACKS.duplicate(true)
	for color_key in attacks.keys():
		attacks[color_key] = 0
	var names := DEFAULT_PARTY_NAMES.duplicate(true)
	var display_cards := {"red": null, "blue": null, "green": null, "yellow": null}
	var slot_cards: Array = []
	var max_health := 0
	var valid_party_card_count := 0
	var preserve_order := cards.size() <= PARTY_ORDER.size()
	for card_variant in cards:
		if card_variant is not Dictionary:
			if preserve_order and slot_cards.size() < PARTY_ORDER.size():
				slot_cards.append(null)
			continue
		var card := card_catalog.enrich_owned_card(card_variant as Dictionary)
		var battle_card := _battle_slot_payload_from_card(card)
		var battle_health := int(battle_card.get("battle_health", _battle_health_for_card(battle_card)))
		if battle_health > 0:
			max_health += battle_health
			valid_party_card_count += 1
		if preserve_order and slot_cards.size() < PARTY_ORDER.size():
			slot_cards.append(battle_card)
		_add_battle_card_to_payload_totals(attacks, names, display_cards, battle_card)
	while preserve_order and slot_cards.size() < PARTY_ORDER.size():
		slot_cards.append(null)
	var card_payload: Array = slot_cards if preserve_order else []
	if not preserve_order:
		for color in PARTY_ORDER:
			var display_card = display_cards[color]
			card_payload.append(display_card.duplicate(true) if display_card is Dictionary else null)
	var payload := {
		"max_health": max_health if valid_party_card_count > 0 else 220,
		"attacks": attacks,
		"names": names,
		"cards": card_payload,
	}
	return _apply_card_set_bonuses_to_party_payload(payload, cards, set_category_hash)


func _battle_slot_payload_from_card(card: Dictionary) -> Dictionary:
	var battle_card := _apply_recovered_battle_skill_fields(card_catalog.enrich_owned_card(card)).duplicate(true)
	battle_card["battle_attack"] = _battle_attack_for_card(battle_card)
	battle_card["battle_health"] = _battle_health_for_card(battle_card)
	battle_card["attack_animation_id"] = _attack_animation_id_for_card(battle_card)
	_refresh_battle_card_attack_contributions(battle_card)
	return battle_card


func _attack_animation_id_for_card(card: Dictionary) -> int:
	for key in ["attack_animation_id", "attack_id", "attack_profile_id", "a_type", "aType"]:
		if card.has(key) and _safe_int(card.get(key, 0), 0) > 0:
			return _normalize_attack_animation_id(_safe_int(card.get(key, 0), 0), 1)
	var class_text := "%s %s %s %s %s" % [
		str(card.get("class", "")),
		str(card.get("type", "")),
		str(card.get("class_name", "")),
		str(card.get("role_name", "")),
		str(card.get("name", "")),
	]
	var from_text := _attack_animation_id_from_text(class_text, 0)
	if from_text > 0:
		return from_text
	var color := str(card.get("color", "")).strip_edges().to_lower()
	match color:
		"red":
			return 1
		"blue":
			return 2
		"green":
			return 3
		"yellow":
			return 4
	var element_code := _safe_int(card.get("element_code", 0), 0)
	match element_code:
		1:
			return 1
		2:
			return 2
		3:
			return 3
		4:
			return 4
	return 1


func _normalize_attack_animation_id(value: int, fallback: int = 1) -> int:
	match value:
		1, 2, 3, 4, 5, 6, 7:
			return value
		8:
			return 2
		_:
			return fallback


func _attack_animation_id_from_text(text: String, fallback: int) -> int:
	var normalized := text.strip_edges().to_lower()
	if normalized == "":
		return fallback
	if normalized.contains("gun") or normalized.contains("rifle") or normalized.contains("cannon"):
		return 5
	if normalized.contains("fire") or normalized.contains("flame") or normalized.contains("burn"):
		return 6
	if normalized.contains("beast") or normalized.contains("guardian") or normalized.contains("claw") or normalized.contains("fang"):
		return 7
	if normalized.contains("arch") or normalized.contains("bow") or normalized.contains("arrow") or normalized.contains("ranger"):
		return 3
	if normalized.contains("wiz") or normalized.contains("mage") or normalized.contains("magic") or normalized.contains("sorc") or normalized.contains("shaman"):
		return 2
	if normalized.contains("thief") or normalized.contains("rogue") or normalized.contains("scout") or normalized.contains("dagger") or normalized.contains("assassin"):
		return 4
	if normalized.contains("war") or normalized.contains("sword") or normalized.contains("knight") or normalized.contains("infantry"):
		return 1
	return fallback


func _sanitize_account_levelup_notice(
	notice_variant: Variant,
	current_level: int,
	current_exp: int,
	current_exp_to_next: int
) -> Dictionary:
	if notice_variant is not Dictionary:
		return {}
	var raw_notice := notice_variant as Dictionary
	if raw_notice.is_empty():
		return {}
	var old_level: int = maxi(_safe_int(raw_notice.get("old_level", current_level - 1), current_level - 1), 1)
	var new_level: int = maxi(_safe_int(raw_notice.get("new_level", current_level), current_level), 1)
	if new_level <= old_level:
		return {}
	var notice := {
		"source": str(raw_notice.get("source", "battle")).strip_edges(),
		"old_level": old_level,
		"new_level": new_level,
		"levels_gained": max(_safe_int(raw_notice.get("levels_gained", new_level - old_level), new_level - old_level), 1),
		"old_exp": max(_safe_int(raw_notice.get("old_exp", 0), 0), 0),
		"old_exp_to_next": max(_safe_int(raw_notice.get("old_exp_to_next", _next_exp_requirement(old_level)), _next_exp_requirement(old_level)), 1),
		"exp_gained": max(_safe_int(raw_notice.get("exp_gained", 0), 0), 0),
		"current_exp": max(_safe_int(raw_notice.get("current_exp", current_exp), current_exp), 0),
		"exp_to_next": max(_safe_int(raw_notice.get("exp_to_next", current_exp_to_next), current_exp_to_next), 1),
	}
	var old_stamina_caps := _sanitize_stamina_caps_payload(raw_notice.get("old_stamina_caps", {}), old_level)
	var new_stamina_caps := _sanitize_stamina_caps_payload(raw_notice.get("new_stamina_caps", {}), new_level)
	var stamina_cap_gains := _stamina_cap_gains(old_stamina_caps, new_stamina_caps)
	notice["old_stamina_caps"] = old_stamina_caps
	notice["new_stamina_caps"] = new_stamina_caps
	notice["stamina_cap_gains"] = stamina_cap_gains
	notice["stamina_cap_changes"] = _stamina_cap_changes(old_stamina_caps, new_stamina_caps)
	notice["stamina_fill_delta"] = _safe_bool(raw_notice.get("stamina_fill_delta", _stamina_level_up_fill_delta_enabled()))
	notice["stamina_restore_to_new_caps"] = _safe_bool(raw_notice.get("stamina_restore_to_new_caps", _stamina_level_up_restore_to_new_caps_enabled()))
	if str(notice.get("source", "")).strip_edges() == "":
		notice["source"] = "battle"
	var stage_id := str(raw_notice.get("stage_id", "")).strip_edges()
	if stage_id != "":
		notice["stage_id"] = stage_id
	return notice


func _monster_discovery_id_is_eligible(monster_id: int) -> bool:
	return monster_id > 0 and monster_id <= 9999


func _sanitize_monster_discovery_seen_ids(raw_seen_ids: Variant) -> Array[int]:
	var result: Array[int] = []
	if raw_seen_ids is not Array:
		return result
	for id_variant: Variant in raw_seen_ids:
		var monster_id := _safe_int(id_variant, 0)
		if not _monster_discovery_id_is_eligible(monster_id):
			continue
		if result.has(monster_id):
			continue
		result.append(monster_id)
	result.sort()
	return result


func _sanitize_monster_discovery_state(raw_state: Variant) -> Dictionary:
	var source := raw_state as Dictionary if raw_state is Dictionary else {}
	return {
		"seen_ids": _sanitize_monster_discovery_seen_ids(source.get("seen_ids", [])),
		"tutorial_seen": _safe_bool(source.get("tutorial_seen", false)),
	}


func _sanitize_player_profile(profile_data: Dictionary) -> Dictionary:
	var profile := DEFAULT_PLAYER_PROFILE.duplicate(true)
	profile["username"] = str(profile_data.get("username", profile["username"])).strip_edges()
	if str(profile["username"]) == "":
		profile["username"] = DEFAULT_PLAYER_PROFILE["username"]
	profile["level"] = max(int(profile_data.get("level", profile["level"])), 1)
	profile["exp"] = max(int(profile_data.get("exp", profile["exp"])), 0)
	profile["exp_to_next"] = max(int(profile_data.get("exp_to_next", _next_exp_requirement(profile["level"]))), 1)
	var has_levelup_seen_level := profile_data.has("account_levelup_seen_level")
	profile["account_levelup_seen_level"] = max(int(profile_data.get("account_levelup_seen_level", profile["level"])), 1) if has_levelup_seen_level else profile["level"]
	profile["pending_account_levelup_notice"] = _sanitize_account_levelup_notice(
		profile_data.get("pending_account_levelup_notice", {}),
		int(profile["level"]),
		int(profile["exp"]),
		int(profile["exp_to_next"])
	)
	if not has_levelup_seen_level or int(profile["pending_account_levelup_notice"].get("new_level", 0)) <= int(profile["account_levelup_seen_level"]):
		profile["pending_account_levelup_notice"] = {}
	profile["gold"] = _bounded_profile_counter_value(profile_data.get("gold", profile["gold"]), profile["gold"])
	profile["gems"] = _bounded_profile_counter_value(profile_data.get("gems", profile["gems"]), profile["gems"])
	profile["wine"] = _bounded_profile_counter_value(profile_data.get("wine", profile["wine"]), profile["wine"])
	profile["daily_key"] = _bounded_profile_counter_value(profile_data.get("daily_key", profile["daily_key"]), profile["daily_key"])
	profile["daily_key_cap"] = max(int(profile_data.get("daily_key_cap", profile["daily_key_cap"])), 1)
	profile["daily_key_last_reset_stamp"] = str(profile_data.get("daily_key_last_reset_stamp", profile["daily_key_last_reset_stamp"])).strip_edges()
	profile["daily_dungeon_state"] = _sanitize_daily_dungeon_state(profile_data.get("daily_dungeon_state", profile["daily_dungeon_state"]))
	profile["shop_free_claim_reset_stamp"] = str(profile_data.get("shop_free_claim_reset_stamp", profile["shop_free_claim_reset_stamp"])).strip_edges()
	profile["stamina_state"] = _sanitize_stamina_state(profile_data.get("stamina_state", profile["stamina_state"]), 0, _stamina_caps_for_level(int(profile["level"])))
	profile["battle_wine"] = _bounded_profile_counter_value(profile_data.get("battle_wine", profile["battle_wine"]), profile["battle_wine"])
	profile["hell_wine"] = _bounded_profile_counter_value(profile_data.get("hell_wine", profile["hell_wine"]), profile["hell_wine"])
	var legacy_spirit_stone_amount: int = max(int(profile_data.get("spirit_stone", 0)), 0)
	profile["spirit_stone"] = legacy_spirit_stone_amount
	profile["spirit_stone_counter_migrated"] = _safe_bool(profile_data.get("spirit_stone_counter_migrated", false))
	profile["spirit_stone_counter_migration_bundle"] = _as_dictionary(profile_data.get("spirit_stone_counter_migration_bundle", profile["spirit_stone_counter_migration_bundle"])).duplicate(true)
	profile["emblem_shard"] = _bounded_profile_counter_value(profile_data.get("emblem_shard", profile["emblem_shard"]), profile["emblem_shard"])
	profile["battle_coin"] = _bounded_profile_counter_value(_profile_counter_value_with_alias(profile_data, "battle_coin", profile["battle_coin"]), profile["battle_coin"])
	profile["friend_point"] = _bounded_profile_counter_value(_profile_counter_value_with_alias(profile_data, "friend_point", profile["friend_point"]), profile["friend_point"])
	profile["attendance_tickets"] = _bounded_profile_counter_value(_profile_counter_value_with_alias(profile_data, "attendance_tickets", profile["attendance_tickets"]), profile["attendance_tickets"])
	profile["safe_count"] = _bounded_profile_counter_value(profile_data.get("safe_count", profile["safe_count"]), profile["safe_count"])
	profile["random_box"] = _bounded_profile_counter_value(profile_data.get("random_box", profile["random_box"]), profile["random_box"])
	profile["super_random_box"] = _bounded_profile_counter_value(profile_data.get("super_random_box", profile["super_random_box"]), profile["super_random_box"])
	profile = _apply_legacy_spirit_stone_counter_migration(profile, legacy_spirit_stone_amount)
	profile["super_random_keys"] = _sanitize_super_random_keys_with_aliases(profile_data, profile["super_random_keys"])
	profile["gold_ticket"] = _bounded_profile_counter_value(_profile_counter_value_with_alias(profile_data, "gold_ticket", profile["gold_ticket"]), profile["gold_ticket"])
	profile["platinum_ticket"] = _bounded_profile_counter_value(_profile_counter_value_with_alias(profile_data, "platinum_ticket", profile["platinum_ticket"]), profile["platinum_ticket"])
	profile["item_ticket"] = _bounded_profile_counter_value(_profile_counter_value_with_alias(profile_data, "item_ticket", profile["item_ticket"]), profile["item_ticket"])
	profile["daily_mission_state"] = _sanitize_daily_mission_state(profile_data.get("daily_mission_state", profile["daily_mission_state"]))
	profile["weekly_mission_state"] = _sanitize_weekly_mission_state(profile_data.get("weekly_mission_state", profile["weekly_mission_state"]))
	profile["achievement_state"] = _sanitize_achievement_state(profile_data.get("achievement_state", profile["achievement_state"]))
	profile["attendance_state"] = _sanitize_attendance_state(profile_data.get("attendance_state", profile["attendance_state"]))
	profile["daily_roulette_state"] = _sanitize_daily_roulette_state(profile_data.get("daily_roulette_state", profile["daily_roulette_state"]))
	profile["monster_discovery_state"] = _sanitize_monster_discovery_state(profile_data.get("monster_discovery_state", profile["monster_discovery_state"]))
	profile["activity_totals"] = _sanitize_activity_totals(profile_data.get("activity_totals", profile["activity_totals"]))
	profile["battle_reward_state"] = _sanitize_battle_reward_state(profile_data.get("battle_reward_state", profile["battle_reward_state"]))
	profile["battle_mode_state"] = _sanitize_battle_mode_state(profile_data.get("battle_mode_state", profile["battle_mode_state"]))
	profile["hellgate_reward_state"] = _sanitize_hellgate_reward_state(profile_data.get("hellgate_reward_state", profile["hellgate_reward_state"]))
	profile["worldboss_raid_state"] = _sanitize_worldboss_raid_state(profile_data.get("worldboss_raid_state", profile["worldboss_raid_state"]))
	profile["hellboss_state"] = _sanitize_hellboss_state(profile_data.get("hellboss_state", profile["hellboss_state"]))
	profile["summon_banner_state"] = _sanitize_summon_banner_state_map(profile_data.get("summon_banner_state", profile["summon_banner_state"]))
	profile["notice_latest_read_id"] = str(profile_data.get("notice_latest_read_id", profile["notice_latest_read_id"])).strip_edges()
	profile["event_banner_collapsed"] = _safe_bool(profile_data.get("event_banner_collapsed", profile["event_banner_collapsed"]))
	profile["shop_free_claimed"] = _safe_bool(profile_data.get("shop_free_claimed", profile["shop_free_claimed"]))
	profile["shop_purchase_counts"] = _sanitize_numeric_array(profile_data.get("shop_purchase_counts", profile["shop_purchase_counts"]), 6, 0, 0)
	profile["friend_count"] = max(int(profile_data.get("friend_count", profile["friend_count"])), 0)
	profile["friend_code"] = str(profile_data.get("friend_code", profile["friend_code"])).strip_edges()
	if str(profile["friend_code"]) == "":
		profile["friend_code"] = str(DEFAULT_PLAYER_PROFILE["friend_code"])
	var social_state_was_missing := not profile_data.has("social_friends_state") or _as_dictionary(profile_data.get("social_friends_state", {})).is_empty()
	var social_state := _sanitize_social_friends_state(profile_data.get("social_friends_state", profile["social_friends_state"]))
	var social_player := _as_dictionary(social_state.get("player", {})).duplicate(true)
	if not profile_data.has("friend_point") or (social_state_was_missing and _safe_int(profile_data.get("friend_point", 0), 0) == _safe_int(DEFAULT_PLAYER_PROFILE.get("friend_point", 0), 0)):
		profile["friend_point"] = maxi(_safe_int(social_player.get("friend_point", profile["friend_point"]), profile["friend_point"]), 0)
	social_player["friend_code"] = str(profile["friend_code"])
	social_player["friend_point"] = maxi(_safe_int(profile.get("friend_point", 0), 0), 0)
	social_player["friend_count"] = _social_active_friend_count(social_state)
	social_state["player"] = social_player
	profile["social_friends_state"] = social_state
	profile["friend_count"] = maxi(_safe_int(social_player.get("friend_count", profile["friend_count"]), profile["friend_count"]), 0)
	profile["online_social_enabled"] = _safe_bool(profile_data.get("online_social_enabled", profile["online_social_enabled"]))
	profile["online_social_consent_version"] = clampi(_safe_int(profile_data.get("online_social_consent_version", profile["online_social_consent_version"]), 0), 0, ONLINE_SOCIAL_CONSENT_VERSION)
	profile["online_social_consent_at_unix"] = maxi(_safe_int(profile_data.get("online_social_consent_at_unix", profile["online_social_consent_at_unix"]), 0), 0)
	profile["online_social_friend_code"] = _normalize_online_friend_code(profile_data.get("online_social_friend_code", profile["online_social_friend_code"]))
	profile["online_social_last_sync_unix"] = maxi(_safe_int(profile_data.get("online_social_last_sync_unix", profile["online_social_last_sync_unix"]), 0), 0)
	var online_status := str(profile_data.get("online_social_last_status", profile["online_social_last_status"])).strip_edges().to_lower()
	if not ["offline", "disabled", "syncing", "online", "error"].has(online_status):
		online_status = "offline"
	profile["online_social_last_status"] = online_status
	profile["online_social_cache_schema_version"] = ONLINE_SOCIAL_CACHE_SCHEMA_VERSION
	profile["online_social_auto_refresh_enabled"] = _safe_bool(profile_data.get("online_social_auto_refresh_enabled", profile.get("online_social_auto_refresh_enabled", false)))
	profile["online_social_share_guild_name"] = _safe_bool(profile_data.get("online_social_share_guild_name", profile.get("online_social_share_guild_name", false)))
	profile["battle_wins"] = max(int(profile_data.get("battle_wins", profile["battle_wins"])), 0)
	profile["battle_losses"] = max(int(profile_data.get("battle_losses", profile["battle_losses"])), 0)
	profile["synthetic_red"] = max(int(profile_data.get("synthetic_red", profile["synthetic_red"])), 0)
	profile["synthetic_blue"] = max(int(profile_data.get("synthetic_blue", profile["synthetic_blue"])), 0)
	profile["synthetic_green"] = max(int(profile_data.get("synthetic_green", profile["synthetic_green"])), 0)
	profile["synthetic_yellow"] = max(int(profile_data.get("synthetic_yellow", profile["synthetic_yellow"])), 0)
	profile = _apply_og_inventory_profile_fields(profile, profile_data, false)
	profile["facebook_connected"] = _safe_bool(profile_data.get("facebook_connected", profile["facebook_connected"]))
	profile["music_enabled"] = _safe_bool(profile_data.get("music_enabled", profile["music_enabled"]))
	profile["sound_enabled"] = _safe_bool(profile_data.get("sound_enabled", profile["sound_enabled"]))
	profile["main_menu_music_id"] = _sanitize_main_menu_music_id(profile_data.get("main_menu_music_id", profile["main_menu_music_id"]))
	profile["music_volume"] = clampf(float(profile_data.get("music_volume", profile["music_volume"])), 0.0, 1.0)
	profile["sound_volume"] = clampf(float(profile_data.get("sound_volume", profile["sound_volume"])), 0.0, 1.0)
	var push_all_default := _safe_bool(profile_data.get("push_all", profile["push_all"]))
	profile["push_all"] = push_all_default
	profile["push_emblem"] = _safe_bool(profile_data.get("push_emblem", push_all_default))
	profile["push_trade"] = _safe_bool(profile_data.get("push_trade", push_all_default))
	profile["push_hellboss"] = _safe_bool(profile_data.get("push_hellboss", push_all_default))
	for profile_key_variant in PUSH_NOTIFICATION_PROFILE_KEYS:
		var profile_key := str(profile_key_variant)
		profile[profile_key] = _safe_bool(profile_data.get(profile_key, push_all_default))
	profile["push_update_available_last_notified_key"] = str(profile_data.get("push_update_available_last_notified_key", profile["push_update_available_last_notified_key"])).strip_edges()
	profile["push_update_available_last_notified_at"] = maxi(_safe_int(profile_data.get("push_update_available_last_notified_at", profile["push_update_available_last_notified_at"]), 0), 0)
	profile["push_update_available_pending"] = _sanitize_push_update_pending(profile_data.get("push_update_available_pending", profile["push_update_available_pending"]))
	profile["language_index"] = clampi(int(profile_data.get("language_index", profile["language_index"])), 0, 12)
	profile["selected_emblem"] = clampi(int(profile_data.get("selected_emblem", profile["selected_emblem"])), 0, 5)
	profile["emblem_locks"] = max(int(profile_data.get("emblem_locks", profile["emblem_locks"])), 0)
	profile["emblem_levels"] = _sanitize_numeric_array(profile_data.get("emblem_levels", profile["emblem_levels"]), 6, 0, 0)
	profile["emblem_locked_slots"] = _sanitize_boolean_array(profile_data.get("emblem_locked_slots", profile["emblem_locked_slots"]), 6, false)
	profile["legend_slots"] = _sanitize_numeric_array(profile_data.get("legend_slots", profile["legend_slots"]), 4, 0, 0)
	profile["legend_selected_stone"] = clampi(int(profile_data.get("legend_selected_stone", profile["legend_selected_stone"])), 1, 12)
	profile["legend_inventory"] = _sanitize_numeric_array(profile_data.get("legend_inventory", profile["legend_inventory"]), 12, 0, 0)
	profile["equipment_current"] = max(int(profile_data.get("equipment_current", profile["equipment_current"])), 0)
	profile["equipment_max"] = max(int(profile_data.get("equipment_max", profile["equipment_max"])), 0)
	profile["profile_picture_path"] = str(profile_data.get("profile_picture_path", profile["profile_picture_path"])).replace("\\", "/")
	if str(profile["profile_picture_path"]) == "" or not ResourceLoader.exists(str(profile["profile_picture_path"])):
		profile["profile_picture_path"] = DEFAULT_PLAYER_PROFILE["profile_picture_path"]
	profile["profile_avatar_owned_id"] = maxi(_safe_int(profile_data.get("profile_avatar_owned_id", profile["profile_avatar_owned_id"]), profile["profile_avatar_owned_id"]), -1)
	profile["profile_avatar_catalog_id"] = maxi(_safe_int(profile_data.get("profile_avatar_catalog_id", profile["profile_avatar_catalog_id"]), profile["profile_avatar_catalog_id"]), 0)
	var has_setup_flag := profile_data.has("profile_setup_complete")
	profile["profile_setup_complete"] = _safe_bool(profile_data.get("profile_setup_complete", profile["profile_setup_complete"]))
	if not has_setup_flag and str(profile["username"]).strip_edges() != str(DEFAULT_PLAYER_PROFILE["username"]):
		profile["profile_setup_complete"] = true
	profile["debug_tools_enabled"] = _safe_bool(profile_data.get("debug_tools_enabled", profile["debug_tools_enabled"]))
	return profile


func _sanitize_card(entry: Dictionary) -> Dictionary:
	if entry.is_empty():
		return {}

	var is_compact_save_entry := str(entry.get("save_shape", "")).strip_edges() == OWNED_CARD_COMPACT_SAVE_SHAPE
	var fallback_name := "" if is_compact_save_entry else "Unknown Card"
	var catalog_max_level := _catalog_max_level_for_entry(entry)
	var max_level := catalog_max_level if catalog_max_level > 0 else maxi(_safe_int(entry.get("max_level", 10), 10), 1)
	var level := clampi(_safe_int(entry.get("level", 1), 1), 1, max_level)
	var sanitized := {
		"id": _safe_int(entry.get("id", -1), -1),
		"catalog_id": _safe_int(entry.get("catalog_id", entry.get("asset_id", entry.get("id", -1))), -1),
		"asset_id": _safe_int(entry.get("asset_id", entry.get("sprite_id", entry.get("cid", -1))), -1),
		"name": str(entry.get("name", fallback_name)),
		"color": str(entry.get("color", "")),
		"class": str(entry.get("class", "")),
		"type": str(entry.get("type", entry.get("class", ""))),
		"type_colors": entry.get("type_colors", []).duplicate(true) if entry.get("type_colors", []) is Array else [],
		"unit_path": str(entry.get("unit_path", "")),
		"card_art_path": str(entry.get("card_art_path", "")),
		"art_path": str(entry.get("art_path", "")),
		"atk": max(_safe_int(entry.get("atk", 0), 0), 0),
		"hp": max(_safe_int(entry.get("hp", 0), 0), 0),
		"cost": max(_safe_int(entry.get("cost", 0), 0), 0),
		"rarity": str(entry.get("rarity", "N")),
		"level": level,
		"max_level": max_level,
		"card_exp": max(_safe_int(entry.get("card_exp", entry.get("exp", 0)), 0), 0),
		"upgrade": _derived_upgrade_value(entry),
		"max_upgrade": clampi(_safe_int(entry.get("max_upgrade", 4), 4), 0, 4),
		"upgrade_to_id": _safe_int(entry.get("upgrade_to_id", -1), -1),
		"fusion_material_ids": entry.get("fusion_material_ids", []).duplicate(true) if entry.get("fusion_material_ids", []) is Array else [],
		"stars": max(_safe_int(entry.get("stars", 1), 1), 1),
		"price": max(_safe_int(entry.get("price", 0), 0), 0),
		"sell_price": max(_safe_int(entry.get("sell_price", entry.get("price", 0)), 0), 0),
		"enhance_price": max(_safe_int(entry.get("enhance_price", 0), 0), 0),
		"ex_ingredient": max(_safe_int(entry.get("ex_ingredient", 0), 0), 0),
		"skill": str(entry.get("skill", entry.get("new_skill", ""))),
		"battle_skill_key": max(_safe_int(entry.get("battle_skill_key", entry.get("b_skill", entry.get("B_SK", 0))), 0), 0),
		"battle_skill_type": max(_safe_int(entry.get("battle_skill_type", 0), 0), 0),
		"battle_skill_para": max(_safe_int(entry.get("battle_skill_para", 0), 0), 0),
		"battle_skill_pos": max(_safe_int(entry.get("battle_skill_pos", 0), 0), 0),
		"battle_skill_name": str(entry.get("battle_skill_name", "")),
	}
	if entry.has("evolution_recipes"):
		var recipe_source: Variant = entry.get("evolution_recipes", [])
		sanitized["evolution_recipes"] = recipe_source.duplicate(true) if recipe_source is Array else []
	var enriched := card_catalog.enrich_owned_card(sanitized)
	_repair_placeholder_card_name_from_catalog(enriched)
	if String(enriched.get("color", "")).strip_edges() == "":
		var type_colors: Array = enriched.get("type_colors", [])
		if not type_colors.is_empty():
			enriched["color"] = String(type_colors[0]).strip_edges().to_lower()
	if String(enriched.get("class", "")).strip_edges() == "":
		var resolved_class := String(enriched.get("class_name", enriched.get("role_name", enriched.get("type", "")))).strip_edges()
		if resolved_class != "":
			enriched["class"] = resolved_class
	if String(enriched.get("type", "")).strip_edges() == "":
		enriched["type"] = String(enriched.get("class", "")).strip_edges()
	_resolve_card_asset_paths(enriched)
	return _apply_card_level_state(_apply_recovered_battle_skill_fields(enriched))


func _sanitize_compact_owned_card_entry(entry: Dictionary, compact_load_cache: Dictionary, from_stack: bool = false) -> Dictionary:
	if str(entry.get("save_shape", "")).strip_edges() != OWNED_CARD_COMPACT_SAVE_SHAPE:
		return _sanitize_card(entry)
	var owned_id := _safe_int(entry.get("id", -1), -1)
	var catalog_id := _safe_int(entry.get("catalog_id", entry.get("asset_id", -1)), -1)
	if owned_id <= 0 or catalog_id <= 0:
		return {}
	var asset_id := _safe_int(entry.get("asset_id", catalog_id), catalog_id)
	var max_upgrade := clampi(_safe_int(entry.get("max_upgrade", 4), 4), 0, 4)
	var cache_key := "%d:%d:%d" % [catalog_id, asset_id, max_upgrade]
	var base: Dictionary = compact_load_cache.get(cache_key, {}) if compact_load_cache.get(cache_key, {}) is Dictionary else {}
	if base.is_empty():
		var catalog_card := card_catalog.find_card_by_id(catalog_id)
		if catalog_card.is_empty() and asset_id != catalog_id:
			catalog_card = card_catalog.find_card_by_id(asset_id)
		if catalog_card.is_empty():
			return _retired_compact_owned_card_placeholder(entry, owned_id, catalog_id, asset_id, max_upgrade)
		var seed := catalog_card.duplicate(true)
		seed["id"] = owned_id
		seed["catalog_id"] = catalog_id
		seed["asset_id"] = asset_id
		seed["level"] = 1
		seed["card_exp"] = 0
		seed["upgrade"] = 0
		seed["max_upgrade"] = max_upgrade
		base = _sanitize_card(seed)
		if base.is_empty():
			return {}
		compact_load_cache[cache_key] = base.duplicate(false)
	var card := base.duplicate(false)
	card["id"] = owned_id
	card["catalog_id"] = catalog_id
	card["asset_id"] = asset_id
	card["max_upgrade"] = max_upgrade
	var fallback_max_level := maxi(_safe_int(card.get("max_level", 10), 10), 1)
	var max_level := maxi(_safe_int(entry.get("max_level", fallback_max_level), fallback_max_level), 1)
	var level := clampi(_safe_int(entry.get("level", 1), 1), 1, max_level)
	card["max_level"] = max_level
	card["level"] = level
	card["card_exp"] = maxi(_safe_int(entry.get("card_exp", entry.get("exp", 0)), 0), 0)
	card["upgrade"] = clampi(_safe_int(entry.get("upgrade", 0), 0), 0, max_upgrade)
	if from_stack or (level == 1 and _safe_int(card.get("card_exp", 0), 0) == 0 and _safe_int(card.get("upgrade", 0), 0) == 0 and not entry.has("max_level")):
		return card
	return _apply_card_level_state(card)


func _retired_compact_owned_card_placeholder(entry: Dictionary, owned_id: int, catalog_id: int, asset_id: int, max_upgrade: int) -> Dictionary:
	var color := _normalize_card_color_name(str(entry.get("color", "")))
	if color == "":
		color = PARTY_ORDER[(owned_id - 1) % PARTY_ORDER.size()]
	var level := maxi(_safe_int(entry.get("level", 1), 1), 1)
	var max_level := maxi(_safe_int(entry.get("max_level", level), level), 1)
	level = clampi(level, 1, max_level)
	var upgrade := clampi(_safe_int(entry.get("upgrade", 0), 0), 0, max_upgrade)
	var attack := maxi(_safe_int(entry.get("atk", 0), 0), 1)
	var health := maxi(_safe_int(entry.get("hp", 0), 0), 1)
	return {
		"id": owned_id,
		"catalog_id": catalog_id,
		"asset_id": asset_id,
		"name": "Retired Card #%d" % catalog_id,
		"color": color,
		"class": str(entry.get("class", "Retired")),
		"type": str(entry.get("type", "Retired")),
		"type_colors": [color],
		"unit_path": "",
		"card_art_path": "",
		"art_path": "",
		"atk": attack,
		"hp": health,
		"cost": 0,
		"rarity": str(entry.get("rarity", "N")),
		"level": level,
		"max_level": max_level,
		"card_exp": maxi(_safe_int(entry.get("card_exp", entry.get("exp", 0)), 0), 0),
		"upgrade": upgrade,
		"max_upgrade": max_upgrade,
		"upgrade_to_id": -1,
		"fusion_material_ids": [],
		"stars": 1,
		"price": 0,
		"sell_price": 0,
		"enhance_price": 0,
		"ex_ingredient": 0,
		"skill": "",
		"battle_skill_key": 0,
		"battle_skill_type": 0,
		"battle_skill_para": 0,
		"battle_skill_pos": 0,
		"battle_skill_name": "",
		"catalog_missing": true,
		"retired_catalog_id": catalog_id,
	}


func _repair_placeholder_card_name_from_catalog(card: Dictionary) -> void:
	var card_name := String(card.get("name", "")).strip_edges()
	if card_name != "" and card_name.to_lower() != "unknown card":
		return
	var catalog_id := _safe_int(card.get("catalog_id", card.get("asset_id", -1)), -1)
	if catalog_id <= 0:
		catalog_id = _safe_int(card.get("asset_id", -1), -1)
	if catalog_id <= 0:
		return
	var catalog_card := card_catalog.find_card_by_id(catalog_id)
	if catalog_card.is_empty():
		return
	var catalog_name := String(catalog_card.get("name", "")).strip_edges()
	if catalog_name != "":
		card["name"] = catalog_name
	var catalog_name_csv := String(catalog_card.get("name_csv", "")).strip_edges()
	if catalog_name_csv != "":
		card["name_csv"] = catalog_name_csv


func _is_valid_owned_card_inventory_entry(card: Dictionary) -> bool:
	if card.is_empty():
		return false
	if _safe_int(card.get("id", -1), -1) <= 0:
		return false
	if _safe_bool(card.get("collection_stub", false)) or _safe_bool(card.get("collection_only", false)) or _safe_bool(card.get("multicolor_collection_stub", false)):
		return false
	var catalog_id := _safe_int(card.get("catalog_id", card.get("asset_id", -1)), -1)
	var asset_id := _safe_int(card.get("asset_id", -1), -1)
	if catalog_id <= 0 and asset_id <= 0:
		return false
	if _is_utility_reward_card(card):
		return true
	return max(_safe_int(card.get("atk", 0), 0), 0) > 0 or max(_safe_int(card.get("hp", 0), 0), 0) > 0


func _resolve_card_asset_paths(card: Dictionary) -> void:
	var card_art_path := str(card.get("card_art_path", "")).strip_edges()
	var art_path := str(card.get("art_path", "")).strip_edges()
	var resolved_art_path := card_art_path if card_art_path != "" else art_path
	var best_art_path := card_catalog.get_best_card_art_path(card)
	if best_art_path != "":
		resolved_art_path = best_art_path
	elif resolved_art_path == "" or not _resource_path_exists(resolved_art_path):
		resolved_art_path = card_catalog.get_card_art_path(card)
	if resolved_art_path != "":
		card["card_art_path"] = resolved_art_path
		card["art_path"] = resolved_art_path

	var unit_path := str(card.get("unit_path", "")).strip_edges()
	if unit_path == "" or not _resource_path_exists(unit_path):
		var resolved_unit_path := card_catalog.get_best_unit_sprite_path(card)
		if resolved_unit_path != "":
			card["unit_path"] = resolved_unit_path


func _card_entry_needs_resave(raw_entry: Dictionary, sanitized_card: Dictionary) -> bool:
	if str(raw_entry.get("save_shape", "")).strip_edges() == OWNED_CARD_COMPACT_SAVE_SHAPE:
		if _compact_owned_card_entry_has_extra_keys(raw_entry):
			return true
		var normalized_entry := _compact_owned_card_save_entry(sanitized_card)
		if normalized_entry.is_empty() or str(normalized_entry.get("save_shape", "")).strip_edges() != OWNED_CARD_COMPACT_SAVE_SHAPE:
			return true
		for key in OWNED_CARD_COMPACT_COMPARE_KEYS:
			if raw_entry.has(key) and int(raw_entry.get(key, -1)) != int(normalized_entry.get(key, -1)):
				return true
		if raw_entry.has("max_level") and int(raw_entry.get("max_level", -1)) != int(normalized_entry.get("max_level", -1)):
			return true
		if not raw_entry.has("max_level") and normalized_entry.has("max_level"):
				return true
		return false
	return true


func _compact_owned_card_entry_has_extra_keys(entry: Dictionary) -> bool:
	for key_variant in entry.keys():
		if not OWNED_CARD_COMPACT_ALLOWED_KEYS.has(str(key_variant)):
			return true
	return false


func _resource_path_exists(path: String) -> bool:
	var normalized_path := path.replace("\\", "/").strip_edges()
	if normalized_path == "":
		return false
	if normalized_path.begins_with("res://"):
		if ResourceLoader.exists(normalized_path):
			return true
		return FileAccess.file_exists(ProjectSettings.globalize_path(normalized_path))
	return FileAccess.file_exists(normalized_path)


func is_owned_card_marked_new(card_id: int) -> bool:
	var target_id := int(card_id)
	if target_id <= 0:
		return false
	return newly_acquired_card_ids.has(target_id)


func mark_owned_card_as_new(card_id: int) -> void:
	var target_id := int(card_id)
	if target_id <= 0:
		return
	if not newly_acquired_card_ids.has(target_id):
		newly_acquired_card_ids.append(target_id)


func clear_new_marker_for_owned_card(card_id: int) -> bool:
	var target_id := int(card_id)
	if target_id <= 0:
		return false
	var marker_index := newly_acquired_card_ids.find(target_id)
	if marker_index == -1:
		return false
	newly_acquired_card_ids.remove_at(marker_index)
	return true


func _owned_card_id_exists(card_id: int) -> bool:
	var target_id := int(card_id)
	for card in owned_cards:
		if int(card.get("id", -1)) == target_id:
			return true
	return false


func _reward_card_candidates(allowed_rarities: Array, min_stars: int = 0, summon_pool: String = "", allow_rarity_fallback: bool = true) -> Array:
	var rarity_lookup := {}
	for rarity in allowed_rarities:
		rarity_lookup[str(rarity).to_upper()] = true

	var candidates: Array = []
	var fallback_candidates: Array = []
	var star_filtered_candidates: Array = []
	for card in card_catalog.get_all_cards():
		if card is not Dictionary:
			continue
		if card_catalog.get_best_card_art_path(card) == "":
			continue
		if not _is_reward_card_spawn_ready(card):
			continue
		if _og_random_card_base_weight(card) <= 0.0:
			continue
		if not _card_matches_summon_pool(card, summon_pool):
			continue
		var card_stars := int(card.get("stars", 0))
		if min_stars <= 0 or card_stars >= min_stars:
			fallback_candidates.append(card)
		var rarity := _card_reward_rarity_label(card)
		if min_stars > 0 and card_stars >= min_stars:
			star_filtered_candidates.append(card)
		if not rarity_lookup.has(rarity) or (min_stars > 0 and card_stars < min_stars):
			continue
		candidates.append(card)
	if not candidates.is_empty():
		return candidates
	if allow_rarity_fallback:
		if not star_filtered_candidates.is_empty():
			return star_filtered_candidates
		return fallback_candidates
	return []


func _reward_card_candidates_for_pool(allowed_rarities: Array, min_stars: int = 0, summon_pool: String = "", allow_rarity_fallback: bool = true) -> Array:
	var rarity_parts: PackedStringArray = []
	for rarity_variant: Variant in allowed_rarities:
		rarity_parts.append(str(rarity_variant).strip_edges().to_upper())
	rarity_parts.sort()
	var cache_key := "%s|%d|%d|%s" % [_normalize_summon_pool_id(summon_pool), min_stars, int(allow_rarity_fallback), ",".join(rarity_parts)]
	if _summon_candidate_cache.has(cache_key):
		return _summon_candidate_cache[cache_key] as Array
	var candidates := _reward_card_candidates(allowed_rarities, min_stars, summon_pool, allow_rarity_fallback)
	_summon_candidate_cache[cache_key] = candidates
	return candidates


func _card_matches_summon_pool(card: Dictionary, summon_pool: String) -> bool:
	var normalized_pool := _normalize_summon_pool_id(summon_pool)
	match normalized_pool:
		"", "any", "all":
			return true
		"utility":
			return _is_utility_reward_card(card)
		"standard":
			return not _is_utility_reward_card(card) and (_is_reward_card_stat_ready(card) or _is_early_roster_reward_card(card))
		"premium":
			return not _is_utility_reward_card(card) and _is_reward_card_stat_ready(card) and _rarity_rank(_card_reward_rarity_label(card)) >= _rarity_rank("R")
		_:
			return true


func _is_reward_card_spawn_ready(card: Dictionary) -> bool:
	return _is_reward_card_stat_ready(card) or _is_early_roster_reward_card(card) or _is_utility_reward_card(card)


func _is_reward_card_stat_ready(card: Dictionary) -> bool:
	if max(_safe_int(card.get("atk", 0), 0), 0) <= 0 or max(_safe_int(card.get("hp", 0), 0), 0) <= 0:
		return false
	var max_level := maxi(_safe_int(card.get("max_level", 1), 1), 1)
	var level_stats = card.get("level_stats", {})
	if level_stats is Dictionary and not (level_stats as Dictionary).is_empty():
		for level in range(1, max_level + 1):
			var stats = (level_stats as Dictionary).get(str(level), {})
			if stats is not Dictionary:
				return false
			if _safe_int((stats as Dictionary).get("atk", 0), 0) <= 0:
				return false
			if _safe_int((stats as Dictionary).get("hp", 0), 0) <= 0:
				return false
	return true


func _is_early_roster_reward_card(card: Dictionary) -> bool:
	if _is_utility_reward_card(card):
		return false
	var rarity := _card_reward_rarity_label(card)
	if _rarity_rank(rarity) > _rarity_rank("HN"):
		return false
	return max(_safe_int(card.get("atk", 0), 0), 0) > 0 and max(_safe_int(card.get("hp", 0), 0), 0) > 0


func _is_utility_reward_card(card: Dictionary) -> bool:
	var catalog_id := int(card.get("catalog_id", card.get("id", 0)))
	return UTILITY_REWARD_CARD_CATALOG_IDS.has(catalog_id)


func _owned_card_from_catalog_card(catalog_card: Dictionary) -> Dictionary:
	var asset_id := int(catalog_card.get("asset_id", catalog_card.get("id", -1)))
	if asset_id <= 0:
		return {}

	var entry := catalog_card.duplicate(true)
	entry["id"] = _next_owned_card_id()
	entry["catalog_id"] = int(catalog_card.get("catalog_id", catalog_card.get("id", asset_id)))
	entry["asset_id"] = asset_id
	entry["level"] = clampi(int(entry.get("level", 1)), 1, maxi(int(entry.get("max_level", 10)), 1))
	entry["max_level"] = maxi(int(entry.get("max_level", 10)), 1)
	entry["card_exp"] = max(int(entry.get("card_exp", 0)), 0)
	entry["upgrade"] = _derived_upgrade_value(entry)
	entry["max_upgrade"] = clampi(int(entry.get("max_upgrade", 4)), 0, 4)
	entry["card_art_path"] = card_catalog.get_best_card_art_path(entry)
	if str(entry.get("card_art_path", "")).strip_edges() == "":
		entry["card_art_path"] = card_catalog.get_card_art_path(entry)
	entry["art_path"] = str(entry.get("card_art_path", ""))
	entry["unit_path"] = card_catalog.get_best_unit_sprite_path(entry)
	if str(entry.get("class", "")) == "":
		entry["class"] = str(entry.get("type", ""))
	if str(entry.get("type", "")) == "":
		entry["type"] = str(entry.get("class", ""))
	return _sanitize_card(_apply_recovered_battle_skill_fields(entry))


func _next_owned_card_id() -> int:
	var next_id := 1
	for card in owned_cards:
		next_id = maxi(next_id, int(card.get("id", 0)) + 1)
	return next_id


func _evolve_material_catalog_ids(card: Dictionary) -> Array:
	var material_ids: Array = []
	for recipe_variant in _normalized_evolution_recipes(card):
		if recipe_variant is not Dictionary:
			continue
		var recipe := recipe_variant as Dictionary
		var recipe_material_ids: Array = recipe.get("material_catalog_ids", [])
		for material_id_variant in recipe_material_ids:
			var material_id := _safe_int(material_id_variant, -1)
			if material_id > 0 and not material_ids.has(material_id):
				material_ids.append(material_id)
	return material_ids


func _normalized_evolution_recipes(card: Dictionary) -> Array:
	if _card_evolution_disabled(card):
		return []
	var recipes: Array = []
	var used_material_ids := {}
	if card.has("evolution_recipes"):
		var raw_recipes: Variant = card.get("evolution_recipes", [])
		if raw_recipes is Array:
			for recipe_variant in raw_recipes:
				if recipe_variant is not Dictionary:
					continue
				var recipe_entry := recipe_variant as Dictionary
				var result_catalog_id := _safe_int(recipe_entry.get("result_catalog_id", recipe_entry.get("upgrade_to_id", 0)), 0)
				if result_catalog_id <= 0 or card_catalog.find_card_by_id(result_catalog_id).is_empty():
					continue
				var normalized_material_ids: Array = []
				var raw_material_ids: Variant = recipe_entry.get("material_catalog_ids", recipe_entry.get("fusion_material_ids", []))
				if raw_material_ids is Array:
					for material_id_variant in raw_material_ids:
						var material_id := _safe_int(material_id_variant, -1)
						if material_id <= 0 or normalized_material_ids.has(material_id):
							continue
						if used_material_ids.has(material_id):
							continue
						normalized_material_ids.append(material_id)
				if normalized_material_ids.is_empty():
					continue
				for material_id in normalized_material_ids:
					used_material_ids[material_id] = true
				recipes.append({
					"material_catalog_ids": normalized_material_ids,
					"result_catalog_id": result_catalog_id,
				})
			if not recipes.is_empty():
				return recipes
	return _legacy_evolution_recipes(card)


func _legacy_evolution_recipes(card: Dictionary) -> Array:
	if _card_evolution_disabled(card):
		return []
	var target_catalog_id := _safe_int(card.get("upgrade_to_id", -1), -1)
	if target_catalog_id <= 0 or card_catalog.find_card_by_id(target_catalog_id).is_empty():
		return []
	var material_ids: Array = []
	var fusion_material_ids = card.get("fusion_material_ids", [])
	if fusion_material_ids is Array:
		for entry in fusion_material_ids:
			var catalog_id := _safe_int(entry, -1)
			if catalog_id > 0 and not material_ids.has(catalog_id):
				material_ids.append(catalog_id)
	if material_ids.is_empty():
		var source_catalog_id := _safe_int(card.get("catalog_id", card.get("asset_id", -1)), -1)
		if source_catalog_id > 0:
			material_ids.append(source_catalog_id)
	if material_ids.is_empty():
		return []
	return [{
		"material_catalog_ids": material_ids,
		"result_catalog_id": target_catalog_id,
	}]


func _card_evolution_disabled(card: Dictionary) -> bool:
	if card.is_empty():
		return true
	if card.has("evolution_enabled"):
		return not _safe_bool(card.get("evolution_enabled", false))
	if _safe_bool(card.get("collection_only", false)) or _safe_bool(card.get("collection_stub", false)):
		return true
	var status := str(card.get("status", card.get("status_raw", ""))).strip_edges().to_lower()
	return status in ["unknown", "coming soon", "unreleased", "hidden", "disabled", "collection_only", "collection-only"]


func _evolve_recipe_result_card(recipe: Dictionary) -> Dictionary:
	if recipe.is_empty():
		return {}
	return card_catalog.find_card_by_id(_safe_int(recipe.get("result_catalog_id", 0), 0))


func _evolve_cost_for_cards(source_card: Dictionary, material_card: Dictionary) -> int:
	if source_card.is_empty() or material_card.is_empty():
		return 0
	return maxi(_safe_int(source_card.get("price", 0), 0), 0) + maxi(_safe_int(material_card.get("price", 0), 0), 0)


func _derived_upgrade_value(entry: Dictionary) -> int:
	if entry.has("upgrade") or entry.has("evolved"):
		var explicit_upgrade := clampi(int(entry.get("upgrade", entry.get("evolved", 0))), 0, 4)
		if explicit_upgrade > 0:
			return explicit_upgrade
	return clampi(_upgrade_count_from_name(str(entry.get("name", ""))), 0, 4)


func _upgrade_count_from_name(card_name: String) -> int:
	var upgrade_count := 0
	for character in card_name:
		if character == "+":
			upgrade_count += 1
	return upgrade_count


func _sell_price_for_card(card: Dictionary) -> int:
	var base_price: int = maxi(int(card.get("sell_price", card.get("price", 0))), 1)
	var enhance_price: int = maxi(int(card.get("enhance_price", 0)), 0)
	var level_cap := maxi(int(card.get("max_level", _catalog_max_level_for_entry(card))), 1)
	var level := clampi(int(card.get("level", 1)), 1, level_cap)
	var upgrade := clampi(int(card.get("upgrade", 0)), 0, 4)
	return maxi(int(round(float(base_price) * (1.0 + float(upgrade) * 0.45) + float(level - 1) * float(enhance_price) * 0.08)), 1)


func _battle_attack_for_card(card: Dictionary) -> int:
	var atk_value: int = max(int(card.get("atk", 0)), 0)
	var equipment_bonus: Dictionary = _card_equipment_bonus_totals(card)
	atk_value += int(equipment_bonus.get("atk", 0))
	var skill_type: int = int(card.get("battle_skill_type", 0))
	var skill_para: int = max(int(card.get("battle_skill_para", 0)), 0)
	if skill_para > 0 and [1, 6, 8].has(skill_type):
		atk_value += int(round(float(atk_value) * float(skill_para) / 100.0))
	return maxi(atk_value, 0)


func _battle_health_for_card(card: Dictionary) -> int:
	var hp_value: int = max(int(card.get("hp", 0)), 0)
	var equipment_bonus: Dictionary = _card_equipment_bonus_totals(card)
	hp_value += int(equipment_bonus.get("hp", 0))
	var skill_type: int = int(card.get("battle_skill_type", 0))
	var skill_para: int = max(int(card.get("battle_skill_para", 0)), 0)
	if skill_para > 0 and [2, 4, 7, 9].has(skill_type):
		hp_value += int(round(float(hp_value) * float(skill_para) / 100.0))
	return maxi(hp_value, 0)


func _next_exp_requirement(level: int) -> int:
	return 120 + max(level - 1, 0) * 40


func _party_card_id_lookup(party_cards: Array) -> Dictionary:
	var lookup := {}
	for party_card in party_cards:
		if party_card is not Dictionary:
			continue
		var owned_id := int(party_card.get("id", -1))
		if owned_id > 0:
			lookup[owned_id] = true
	return lookup


func _party_owned_id_lookup() -> Dictionary:
	return _party_card_id_lookup(active_party)


func _all_party_owned_id_lookup() -> Dictionary:
	var lookup := _party_card_id_lookup(active_party)
	for source_lookup in [_party_card_id_lookup(battle_party), _party_card_id_lookup(hellgate_party), _party_card_id_lookup(guild_party), _party_card_id_lookup(guild_explorer_party)]:
		for owned_id_variant in source_lookup.keys():
			lookup[int(owned_id_variant)] = true
	return lookup


func _destructive_action_locked_owned_id_lookup() -> Dictionary:
	var lookup := _party_card_id_lookup(active_party)
	for owned_id_variant in _guild_explorer_locked_party_id_lookup().keys():
		lookup[int(owned_id_variant)] = true
	return lookup


func _replace_or_clear_card_ids_in_secondary_parties(replacement_target_id: int, replacement_card: Dictionary, clear_ids: Dictionary) -> bool:
	var battle_changed := _replace_or_clear_card_ids_in_party(battle_party, replacement_target_id, replacement_card, clear_ids)
	var changed := battle_changed
	changed = _replace_or_clear_card_ids_in_party(hellgate_party, replacement_target_id, replacement_card, clear_ids) or changed
	changed = _replace_or_clear_card_ids_in_party(guild_party, replacement_target_id, replacement_card, clear_ids) or changed
	changed = _replace_or_clear_card_ids_in_party(guild_explorer_party, replacement_target_id, replacement_card, clear_ids) or changed
	if battle_changed:
		_persist_battle_party_ids_to_state()
	return changed


func _replace_or_clear_card_ids_in_party(target_party: Array, replacement_target_id: int, replacement_card: Dictionary, clear_ids: Dictionary) -> bool:
	var changed := false
	for slot_index in range(target_party.size()):
		var party_card = target_party[slot_index]
		if party_card is not Dictionary:
			continue
		var party_id := _safe_int(party_card.get("id", -1), -1)
		if party_id <= 0:
			continue
		if replacement_target_id > 0 and party_id == replacement_target_id and not replacement_card.is_empty():
			target_party[slot_index] = replacement_card.duplicate(true)
			changed = true
		elif clear_ids.has(party_id):
			target_party[slot_index] = null
			changed = true
	return changed


func _generate_guild_recommendations(seed_offset: int = 0) -> Array:
	var name_pool := [
		"Shadow Wolves",
		"Radiant Pact",
		"Silver Orchard",
		"Crimson Arc",
		"Astral Choir",
		"Twilight Keep",
		"Golden Horn",
		"Stone Crown",
	]
	var result: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Time.get_unix_time_from_system()) + seed_offset * 97
	while result.size() < 3 and name_pool.size() > 0:
		var name_index := rng.randi_range(0, name_pool.size() - 1)
		var guild_name: String = str(name_pool[name_index])
		name_pool.remove_at(name_index)
		result.append({
			"name": guild_name,
			"level": rng.randi_range(8, 14),
			"member_count": rng.randi_range(16, 29),
			"max_members": 30,
		})
	return result


func _catalog_card_for_entry(entry: Dictionary) -> Dictionary:
	if entry.is_empty():
		return {}
	var catalog_id := int(entry.get("catalog_id", entry.get("asset_id", entry.get("id", -1))))
	var catalog_card := card_catalog.find_card_by_id(catalog_id)
	if not catalog_card.is_empty():
		return catalog_card
	return card_catalog.find_card_by_name(str(entry.get("name", "")))


func _catalog_max_level_for_entry(entry: Dictionary) -> int:
	var catalog_card := _catalog_card_for_entry(entry)
	if catalog_card.is_empty():
		return 10
	return maxi(int(catalog_card.get("max_level", 10)), 1)


func _level_stats_for_level(card: Dictionary, level: int) -> Dictionary:
	var enriched := card_catalog.enrich_owned_card(card)
	var stats_by_level = enriched.get("level_stats", {})
	if stats_by_level is not Dictionary:
		return {}
	var key := str(level)
	if not stats_by_level.has(key):
		return {}
	var stats = stats_by_level[key]
	return stats.duplicate(true) if stats is Dictionary else {}


func _card_exp_requirement_for_level(card: Dictionary, level: int) -> int:
	var max_level := maxi(int(card.get("max_level", _catalog_max_level_for_entry(card))), 1)
	if level >= max_level:
		return 0
	var level_stats := _level_stats_for_level(card, level)
	var requirement_value: Variant = level_stats.get("exp", 0)
	var requirement := 0
	if typeof(requirement_value) == TYPE_STRING:
		requirement = str(requirement_value).to_int()
	elif typeof(requirement_value) == TYPE_INT or typeof(requirement_value) == TYPE_FLOAT:
		requirement = int(requirement_value)
	return requirement if requirement > 0 else _next_exp_requirement(level)


func _card_progress_data(card: Dictionary) -> Dictionary:
	var max_level := maxi(int(card.get("max_level", _catalog_max_level_for_entry(card))), 1)
	var level := clampi(int(card.get("level", 1)), 1, max_level)
	var exp_to_next := _card_exp_requirement_for_level(card, level)
	var current_exp := 0 if level >= max_level else clampi(int(card.get("card_exp", 0)), 0, maxi(exp_to_next - 1, 0))
	var ratio := 1.0 if level >= max_level else clampf(float(current_exp) / float(maxi(exp_to_next, 1)), 0.0, 1.0)
	return {
		"level": level,
		"max_level": max_level,
		"current_exp": current_exp,
		"exp_to_next": exp_to_next,
		"ratio": ratio,
		"is_max_level": level >= max_level,
	}


func _apply_card_level_state(card: Dictionary) -> Dictionary:
	if card.is_empty():
		return {}
	var updated := card.duplicate(true)
	var catalog_card := _catalog_card_for_entry(updated)
	var max_level := maxi(int(catalog_card.get("max_level", updated.get("max_level", 10)) if not catalog_card.is_empty() else updated.get("max_level", 10)), 1)
	var level := clampi(int(updated.get("level", 1)), 1, max_level)
	updated["max_level"] = max_level
	updated["level"] = level
	var exp_to_next := _card_exp_requirement_for_level(updated, level)
	updated["card_exp"] = 0 if level >= max_level else clampi(int(updated.get("card_exp", 0)), 0, maxi(exp_to_next - 1, 0))

	var level_stats := _level_stats_for_level(updated, level)
	if not level_stats.is_empty():
		var atk_value: Variant = level_stats.get("atk", updated.get("atk", 0))
		var hp_value: Variant = level_stats.get("hp", updated.get("hp", 0))
		var atk_int: int = updated.get("atk", 0)
		var hp_int: int = updated.get("hp", 0)
		if typeof(atk_value) == TYPE_STRING:
			atk_int = str(atk_value).to_int()
		elif typeof(atk_value) == TYPE_INT or typeof(atk_value) == TYPE_FLOAT:
			atk_int = int(atk_value)
		if typeof(hp_value) == TYPE_STRING:
			hp_int = str(hp_value).to_int()
		elif typeof(hp_value) == TYPE_INT or typeof(hp_value) == TYPE_FLOAT:
			hp_int = int(hp_value)
		updated["atk"] = maxi(atk_int, 0)
		updated["hp"] = maxi(hp_int, 0)

	if not catalog_card.is_empty():
		if str(updated.get("skill", "")) == "":
			updated["skill"] = str(catalog_card.get("skill", catalog_card.get("new_skill", "")))
		if int(updated.get("ex_ingredient", 0)) <= 0:
			updated["ex_ingredient"] = maxi(int(catalog_card.get("ex_ingredient", 0)), 0)
		if int(updated.get("enhance_price", 0)) <= 0:
			updated["enhance_price"] = maxi(int(catalog_card.get("enhance_price", 0)), 0)
		if int(updated.get("price", 0)) <= 0:
			updated["price"] = maxi(int(catalog_card.get("price", 0)), 0)
		if int(updated.get("sell_price", 0)) <= 0:
			updated["sell_price"] = maxi(int(catalog_card.get("sell_price", catalog_card.get("price", 0))), 0)
	return updated


func _simulate_card_enchant(target_card: Dictionary, material_cards: Array) -> Dictionary:
	if target_card.is_empty():
		return {}

	var simulated := _apply_card_level_state(card_catalog.enrich_owned_card(target_card))
	var total_cost := 0
	var total_exp_gain := 0
	for material in material_cards:
		if material is not Dictionary:
			continue
		total_cost += maxi(int(material.get("enhance_price", 0)), 0)
		total_exp_gain += maxi(int(material.get("ex_ingredient", 0)), 0)

	var max_level := maxi(int(simulated.get("max_level", 1)), 1)
	var current_level := clampi(int(simulated.get("level", 1)), 1, max_level)
	var current_exp := int(simulated.get("card_exp", 0))
	var remaining_exp := total_exp_gain
	var levels_gained := 0

	while remaining_exp > 0 and current_level < max_level:
		var exp_to_next := maxi(_card_exp_requirement_for_level(simulated, current_level), 1)
		var needed := exp_to_next - current_exp
		if remaining_exp < needed:
			current_exp += remaining_exp
			remaining_exp = 0
			break
		remaining_exp -= needed
		current_level += 1
		levels_gained += 1
		current_exp = 0

	if current_level >= max_level:
		current_level = max_level
		current_exp = 0

	simulated["level"] = current_level
	simulated["card_exp"] = current_exp
	simulated = _apply_card_level_state(simulated)
	return {
		"result_card": simulated,
		"cost": total_cost,
		"exp_gain": total_exp_gain,
		"levels_gained": levels_gained,
	}
