class_name QuestCampaignCatalog extends RefCounted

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

static func _as_dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


const MonsterCatalogScript = preload("res://scripts/monster_catalog.gd")
const QuestStoryCatalogScript = preload("res://scripts/quest_story_catalog.gd")
const EconomyBalanceScript = preload("res://scripts/economy_balance.gd")
const MISSION_FORGE_STORE_SCRIPT_PATH := "res://scripts/mission_forge_store.gd"
const LAND_ID_BRIKEAZ := "land1"
const LAND_ID_LYSIS := "land2"
const LAND_ID_TRIALS := "land3"
const MAP_SCENE_PATH := "res://scenes/MapScene.tscn"
const LAND_MAP_SCENE_PATH := "res://scenes/LandMapScene.tscn"
const QUEST_STAGE_SCENE_PATH := "res://scenes/QuestStageScene.tscn"
const DEFAULT_TEMPLATE_PATH := "res://data/levels/forest_outskirts_01.tres"
const WIKI_STAGE_OVERRIDES_PATH := "res://data/quest/wiki_stage_overrides.json"
const STAGES_PER_DUNGEON := 6
const BOSS_STAGE_NUMBER := STAGES_PER_DUNGEON
const LEGEND_STONE_MILESTONE_DUNGEON_INDEX := 5
const EMBLEM_SHARD_PREVIEW_TYPE_ID := 31
const EMBLEM_SHARD_ICON_FRAME := "rewardicon_emblem_0.png"
const RECOVERED_EMBLEM_SOURCE_LABELS := ["Sky Emblem", "Red Emblem", "Violet Emblem"]
const NORMAL_FOREST_RECOMMENDED_MIN := 1200
const NORMAL_FOREST_RECOMMENDED_MAX := 5400
const NORMAL_FOREST_STARTER_POWER_BASELINE := 4058
const NORMAL_FOREST_MAX_WAVE_BURST_RATIO := 0.96
const GENERATED_CAMPAIGN_SOURCE := "generated_campaign_not_og_confirmed"
const GENERATED_CAMPAIGN_BALANCE_SOURCE := "generated_campaign_normalized"
const RECOVERED_CAMPAIGN_BALANCE_SOURCE := "recovered_vision_runtime_normalized"
const CORE_PLAYER_SPECIAL_KINDS: Array[String] = [
	"potion",
	"bomb",
	"arrow",
	"triple_arrow",
	"sword",
	"double_sword",
	"rainbow",
]

const LEGEND_STONE_SOURCE_HINTS := {
	1: "Found in Human City final boss",
	2: "Found in Volcanic Island final boss",
	3: "Found in Underwater City final boss",
	4: "Found in Brikeaz Volcanic Zone final boss",
	5: "Found in Echo Forest final boss",
	6: "Found in Quiet Forest final boss",
	7: "Found in Sewer final boss",
	8: "Found in Lysis Volcanic Zone final boss",
	9: "Found in Land of Ice final boss",
	10: "Found in Land of Lava final boss",
	11: "Found in Land of Heat final boss",
	12: "Found in Land of Miracles final boss",
}

const RECOVERED_ENCOUNTER_SOURCE := "wiki_stage_overrides"
const RECOVERED_ENEMY_NAME_TO_ID := {
	"archer": 21,
	"archer enemies": 21,
	"archer goblin": 3,
	"archers": 21,
	"black bat": 9,
	"black bats": 9,
	"black wolf": 15,
	"black wolfs": 15,
	"black wolves": 15,
	"blue goblin": 2,
	"blue goblins": 2,
	"blue spider": 18,
	"blue spiders": 18,
	"brown bear": 72,
	"brown bears": 72,
	"brown wolf": 14,
	"brown wolfs": 14,
	"brown wolves": 14,
	"eskimo zombie": 66,
	"eskimo zombies": 66,
	"etty": 71,
	"ghost": 23,
	"ghosts": 23,
	"ghoul": 41,
	"ghouls": 41,
	"goblin": 1,
	"goblin archer": 3,
	"goblin archers": 3,
	"goblin mage": 4,
	"goblin mages": 4,
	"goblin magician": 4,
	"goblin magicians": 4,
	"goblin warrior": 2,
	"goblin warriors": 2,
	"gray goblin": 1,
	"gray goblins": 1,
	"green goblin": 1,
	"green goblins": 1,
	"grim reaper": 67,
	"grim reapers": 67,
	"griffin": 56,
	"griffins": 56,
	"gryphon": 56,
	"gryphons": 56,
	"half human": 11,
	"half human+": 12,
	"half human++": 13,
	"half human+++": 184,
	"harpie": 5,
	"harpies": 5,
	"harpy": 5,
	"harpys": 5,
	"hobgoblin": 26,
	"hobgoblin+": 27,
	"hobgoblin++": 28,
	"hobgoblin+++": 185,
	"incubus": 29,
	"infantries": 19,
	"infantry": 19,
	"lich king": 44,
	"lich king+": 45,
	"lich king++": 46,
	"lich king+++": 188,
	"magician": 22,
	"magicians": 22,
	"ogre": 30,
	"ogre+": 31,
	"ogre++": 32,
	"ogre+++": 186,
	"rebel general": 25,
	"rebel generals": 25,
	"rebel knight": 24,
	"rebel knights": 24,
	"red bat": 10,
	"red bats": 10,
	"red spider": 17,
	"red spiders": 17,
	"skeleton": 33,
	"skeleton general": 34,
	"skeleton generals": 34,
	"skeletons": 33,
	"spearman": 20,
	"spearmans": 20,
	"succubus": 16,
	"snake": 94,
	"snakes": 94,
	"wolfman": 6,
	"wolfman+": 7,
	"wolfman++": 8,
	"wolfman+++": 183,
}

static var _wiki_stage_overrides_cache: Dictionary = {}
static var _monster_catalog_cache = null

const LANDS := [
	{
		"id": LAND_ID_BRIKEAZ,
		"key": "LAND1",
		"name": "Brikeaz Continent",
		"locations": [
			{"number": 1, "name": "1. Normal Forest", "dungeons": ["Windy Forest", "Echoing Cave", "Windy Plain", "Forest of Silence", "Deep in Echoing Cave", "End of Echoing Cave"]},
			{"number": 2, "name": "2. Rebels' Base", "dungeons": ["Ruins of the War", "Rebels' Camp", "Shadow Forest", "Rebels' Castle", "Deep Underground Prison", "Rebels' Final Camp"]},
			{"number": 3, "name": "3. Human City", "dungeons": ["Golden Plain", "Warriors' Graveyard", "Deep in Warriors' Graveyard", "Underground Slave Prison", "Knight Castle", "Deep in Knight Castle"]},
			{"number": 4, "name": "4. Central Mountain", "dungeons": ["Ancient Shrine Site", "Ancient Abbey", "Ancient City Remains", "Pilgrim's Red Cliff", "Pilgrim's Cave", "End of Pilgrim's Cave"]},
			{"number": 5, "name": "5. Frozen Land", "dungeons": ["Cold Ice Wall", "Ice Castle", "Iceberg of Despair", "Sharp Ice Cave", "High on Iceberg of Despair", "End of Ice Castle"]},
			{"number": 6, "name": "6. Volcanic Island", "dungeons": ["Everlasting Volcano", "Fire Cave", "Crystal Cave", "Fiery Underground Prison", "Melted Historic Site", "Deep in Historic Site"]},
			{"number": 7, "name": "7. Jungle Island", "dungeons": ["Beast Cave", "Jungle Forest of Chaos", "Beast Graveyard", "Historic Site of Time", "Spirit Forest", "Deep in Jungle Forest of Chaos"]},
			{"number": 8, "name": "8. Desert", "dungeons": ["Sand Mirage", "End of Sand Mirage", "Dried Oasis", "White Salt Forest", "Red Desert", "Sand Castle"]},
			{"number": 9, "name": "9. Underwater City", "dungeons": ["Underwater Cave", "Poseidon Castle", "Coral Forest", "Deep in Poseidon Castle", "Endless Blue Hole", "Deep in Underwater Cave"]},
			{"number": 10, "name": "10. Elf City", "dungeons": ["Elf Site", "Lermian Castle", "Inside Lermian Castle", "Shrine of War Gods", "Ancient Arena", "End of Elf Site"]},
			{"number": 11, "name": "11. Elf Forest", "dungeons": ["Firefly Cave", "Spirit Cave", "Transparent Pond", "Inside Spirit Cave", "Mountain of Enlightenment", "Hidden Elf Site"]},
			{"number": 12, "name": "12. Orc City", "dungeons": ["Taran Castle", "Inside Taran Castle", "Unnamed Shrine", "Horse Plain", "Gladiator Arena", "End of Horse Plain"]},
			{"number": 13, "name": "13. Volcanic Zone", "dungeons": ["Labyrinth", "Remains of Volcano", "Magma Cave", "Burning Volcano", "Inside Magma Cave", "End of Labyrinth"]},
		],
	},
	{
		"id": LAND_ID_LYSIS,
		"key": "LAND2",
		"name": "Lysis Continent",
		"locations": [
			{"number": 1, "name": "1. Silent Harbor", "dungeons": ["Wharf #1", "Storage", "Pirates' Den", "Fish Market", "Wharf #2", "Pirates' Hideout"]},
			{"number": 2, "name": "2. Empty City", "dungeons": ["Town Entrance", "Empty Square", "Spire", "Slum", "Dark Street", "Crumbled City"]},
			{"number": 3, "name": "3. Echo Forest", "dungeons": ["Forest Road", "Forest Maze", "Trap", "Illusion Forest", "Snare", "Forest Queen"]},
			{"number": 4, "name": "4. Endless Bridge", "dungeons": ["Dancing Bridge", "Raid 1", "Inevitable Fight", "Cloud Bridge", "Raid 2", "Endless Bridge"]},
			{"number": 5, "name": "5. Steel Graveyard", "dungeons": ["Iron Wall", "Iron Cutter", "Iron Horse's Grave", "Gear", "Infinite Sword Border", "Ultimate Weapon"]},
			{"number": 6, "name": "6. Quiet Forest", "dungeons": ["Shadow Forest", "Quiet Lake", "Loud Soul", "Bloody Forest", "Quiet Shrine", "Crumbled Border"]},
			{"number": 7, "name": "7. Black Pier", "dungeons": ["Dragon Falls", "Stone Bridge", "Fallen Angel", "Black Rain", "Scapegoat", "Sanctuary"]},
			{"number": 8, "name": "8. Resistance", "dungeons": ["Futile Resistance", "Loser", "Rally", "Counterattack", "The Lead", "Small Hope"]},
			{"number": 9, "name": "9. Sewer", "dungeons": ["Infiltrate", "Black Blood", "Root of Pollution", "Labyrinth", "Exit", "Inside the Castle"]},
			{"number": 10, "name": "10. White Island", "dungeons": ["Kitchen", "Diner", "Center Garden", "Grand Ballroom", "Center Isle", "Palace"]},
			{"number": 11, "name": "11. Dragon Breath", "dungeons": ["Dragon's Nostril", "Dragon's Nasal Cavity", "Dragon's Bronchus", "Dragon's Airway", "Dragon's Lung 1", "Dragon's Lung 2"]},
			{"number": 12, "name": "12. The Cliff of Icarus", "dungeons": ["Cliff of Desire", "Crack", "Crumble", "Fall", "Awakening", "Piece of Icarus"]},
			{"number": 13, "name": "13. Volcanic Zone", "dungeons": ["Labyrinth", "Remains of Volcano", "Magma Cave", "Burning Volcano", "Inside Magma Cave", "End of Labyrinth"]},
		],
	},
	{
		"id": LAND_ID_TRIALS,
		"key": "LAND3",
		"name": "Land of Trials",
		"locations": [
			{"number": 1, "name": "1. Central Base", "dungeons": ["Land of Trials", "Assembly of Heroes", "Central Square", "Desolate Plains 1", "Desolate Plains 2", "Bridge of Trials"]},
			{"number": 2, "name": "2. Land of Ice", "dungeons": ["Wintry Bridge", "Frozen Land", "Clear Lake", "Spike Canyon", "Deep in Spike Canyon", "Great Iceberg"]},
			{"number": 3, "name": "3. Land of Lava", "dungeons": ["Simmering Land", "Volcanic Explosion", "Dangerous Crater", "Deep Red Land", "Lava Lake", "Overflowing Land"]},
			{"number": 4, "name": "4. Land of Heat", "dungeons": ["Glaring Sun", "Simmering Heat", "Oasis of Hallucinations", "Sand Swamp", "Underground Desert Cave", "Deep in the Underground Desert Cave"]},
			{"number": 5, "name": "5. Land of Miracles", "dungeons": ["Fresh Air", "Green Forest", "Red Roof Castle", "White Citadel", "Castle Hall", "Final Test"]},
		],
	},
]

const BRIKEAZ_MARKER_TO_LOCATION_NUMBER := {
	"Shrubland": 1,
	"HillLand": 2,
	"BlueLands": 3,
	"CenterMountain": 4,
	"Glacier": 5,
	"Volcanic": 6,
	"Island": 7,
	"Desert": 8,
	"Underwater": 9,
	"Ice": 10,
	"PineForest": 11,
	"Savanna": 12,
	"Barren": 13,
}

const MARKER_LOCATION_GROUPS_BY_LAND := {
	LAND_ID_BRIKEAZ: {
		"Shrubland": [1],
		"HillLand": [2],
		"BlueLands": [3],
		"CenterMountain": [4],
		"Glacier": [5],
		"Volcanic": [6],
		"Island": [7],
		"Desert": [8],
		"Underwater": [9],
		"Ice": [10],
		"PineForest": [11],
		"Savanna": [12],
		"Barren": [13],
	},
	LAND_ID_LYSIS: {
		"VillagePlains": [1, 2],
		"GreenTerrace": [3, 4],
		"StoneLocks": [5],
		"BridgeGate": [6, 7],
		"FirePit": [8],
		"DragonRoost": [9, 10],
		"RoyalSpire": [11, 12],
		"WhirlpoolCrag": [13],
	},
	LAND_ID_TRIALS: {
		"BonePlateau": [1],
		"FrostShelf": [2],
		"TrialVolcano": [3],
		"DesertBasin": [4],
		"CastleHeights": [5],
	},
}

const THEME_PROFILES := {
	"forest_wolf": {
		"class_name": "Warrior",
		"class_key": "warrior",
		"background_path": "res://ref/sprites/puzzle_bg_1.png",
		"pool_ids": [1, 2, 3, 4, 9, 10, 14, 15, 17, 18],
		"elite_ids": [6, 7],
		"boss_family": [6, 7, 8, 183],
		"reward_rarities": ["N", "HN", "R"],
	},
	"rebel_war": {
		"class_name": "Archer",
		"class_key": "archer",
		"background_path": "res://ref/sprites/puzzle_bg_28.png",
		"pool_ids": [19, 20, 21, 22, 23, 24, 25],
		"elite_ids": [11, 12, 13],
		"boss_family": [26, 27, 28, 185],
		"reward_rarities": ["N", "HN", "R"],
	},
	"undead_city": {
		"class_name": "Wizard",
		"class_key": "wizard",
		"background_path": "res://ref/sprites/puzzle_bg_29.png",
		"pool_ids": [33, 34, 35, 36, 37, 41, 42, 43, 47],
		"elite_ids": [38, 39, 40],
		"boss_family": [44, 45, 46, 188],
		"reward_rarities": ["HN", "R", "SR"],
	},
	"mountain_beast": {
		"class_name": "Warrior",
		"class_key": "warrior",
		"background_path": "res://ref/sprites/puzzle_bg_30.png",
		"pool_ids": [47, 48, 49, 50, 54, 55, 56, 57],
		"elite_ids": [51, 52],
		"boss_family": [58, 59, 60, 190],
		"reward_rarities": ["HN", "R", "SR"],
	},
	"ice_dragon": {
		"class_name": "Wizard",
		"class_key": "wizard",
		"background_path": "res://ref/sprites/puzzle_bg_23.png",
		"pool_ids": [61, 62, 63, 64, 65, 66, 67, 71, 72, 73, 74],
		"elite_ids": [68, 69, 70],
		"boss_family": [75, 76, 77, 192],
		"reward_rarities": ["HN", "R", "SR"],
	},
	"volcano_fire": {
		"class_name": "Thief",
		"class_key": "thief",
		"background_path": "res://ref/sprites/puzzle_bg_24.png",
		"pool_ids": [78, 79, 80, 81, 88, 89, 90, 92, 93, 94, 95],
		"elite_ids": [82, 83, 84],
		"boss_family": [150, 151, 152, 203],
		"reward_rarities": ["R", "SR"],
	},
	"jungle_beast": {
		"class_name": "Archer",
		"class_key": "archer",
		"background_path": "res://ref/sprites/puzzle_bg_25.png",
		"pool_ids": [79, 91, 92, 93, 94, 95, 102, 103, 116],
		"elite_ids": [85, 86, 87],
		"boss_family": [96, 97, 98, 195],
		"reward_rarities": ["R", "SR"],
	},
	"desert_scorpion": {
		"class_name": "Thief",
		"class_key": "thief",
		"background_path": "res://ref/sprites/puzzle_bg_22.png",
		"pool_ids": [104, 105, 106, 107, 108, 115, 179, 181],
		"elite_ids": [109, 110],
		"boss_family": [112, 113, 114, 198],
		"reward_rarities": ["R", "SR"],
	},
	"sea_dragon": {
		"class_name": "Wizard",
		"class_key": "wizard",
		"background_path": "res://ref/sprites/puzzle_bg_21.png",
		"pool_ids": [117, 118, 119, 120, 121, 128, 129],
		"elite_ids": [122, 123],
		"boss_family": [125, 126, 127, 200],
		"reward_rarities": ["R", "SR"],
	},
	"elf_dark": {
		"class_name": "Archer",
		"class_key": "archer",
		"background_path": "res://ref/sprites/puzzle_bg_18.png",
		"pool_ids": [130, 131, 132, 133, 134, 142, 143, 144, 145, 146, 147, 148, 149],
		"elite_ids": [135, 136],
		"boss_family": [138, 139, 140, 202],
		"reward_rarities": ["R", "SR", "SSR"],
	},
	"orc_tauren": {
		"class_name": "Warrior",
		"class_key": "warrior",
		"background_path": "res://ref/sprites/puzzle_bg_31.png",
		"pool_ids": [153, 156, 157, 158, 159, 160, 161, 168],
		"elite_ids": [162, 163],
		"boss_family": [165, 166, 167, 206],
		"reward_rarities": ["R", "SR", "SSR"],
	},
	"kras_endgame": {
		"class_name": "Wizard",
		"class_key": "wizard",
		"background_path": "res://ref/sprites/puzzle_bg_32.png",
		"pool_ids": [168, 169, 170, 171, 178, 180],
		"elite_ids": [172, 173, 174],
		"boss_family": [175, 176, 177, 208],
		"reward_rarities": ["SR", "SSR"],
	},
	"pirate_harbor": {
		"class_name": "Archer",
		"class_key": "archer",
		"background_path": "res://ref/sprites/puzzle_bg_10.png",
		"pool_ids": [117, 211, 212, 213, 214, 215, 219],
		"elite_ids": [216, 217],
		"boss_family": [220, 221, 222],
		"reward_rarities": ["R", "SR"],
	},
	"ruined_city": {
		"class_name": "Warrior",
		"class_key": "warrior",
		"background_path": "res://ref/sprites/puzzle_bg_11.png",
		"pool_ids": [223, 224, 228, 232, 233, 234],
		"elite_ids": [225, 226],
		"boss_family": [229, 230, 231],
		"reward_rarities": ["R", "SR"],
	},
	"insect_forest": {
		"class_name": "Archer",
		"class_key": "archer",
		"background_path": "res://ref/sprites/puzzle_bg_12.png",
		"pool_ids": [232, 233, 234, 238, 239, 243, 244, 245, 249],
		"elite_ids": [235, 236],
		"boss_family": [240, 241, 242],
		"reward_rarities": ["R", "SR", "SSR"],
	},
	"bridge_war": {
		"class_name": "Wizard",
		"class_key": "wizard",
		"background_path": "res://ref/sprites/puzzle_bg_13.png",
		"pool_ids": [291, 295, 296, 297, 302],
		"elite_ids": [292, 293],
		"boss_family": [297, 298, 299],
		"reward_rarities": ["R", "SR", "SSR"],
	},
	"machine_realm": {
		"class_name": "Wizard",
		"class_key": "wizard",
		"background_path": "res://ref/sprites/puzzle_bg_14.png",
		"pool_ids": [253, 254, 255, 256, 260, 261, 262],
		"elite_ids": [257, 258],
		"boss_family": [263, 264, 265],
		"reward_rarities": ["SR", "SSR"],
	},
	"shaman_shrine": {
		"class_name": "Thief",
		"class_key": "thief",
		"background_path": "res://ref/sprites/puzzle_bg_15.png",
		"pool_ids": [266, 267, 268, 269, 270, 274, 275, 276],
		"elite_ids": [271, 272],
		"boss_family": [277, 278, 279],
		"reward_rarities": ["R", "SR", "SSR"],
	},
	"angel_palace": {
		"class_name": "Thief",
		"class_key": "thief",
		"background_path": "res://ref/sprites/puzzle_bg_16.png",
		"pool_ids": [280, 281, 282, 283, 287, 300, 301],
		"elite_ids": [284, 285],
		"boss_family": [288, 289, 290],
		"reward_rarities": ["SR", "SSR"],
	},
	"dragon_body": {
		"class_name": "Warrior",
		"class_key": "warrior",
		"background_path": "res://ref/sprites/puzzle_bg_17.png",
		"pool_ids": [168, 171, 309, 339, 340, 346],
		"elite_ids": [310, 311],
		"boss_family": [317, 318, 319],
		"reward_rarities": ["SR", "SSR"],
	},
	"cliff_sky": {
		"class_name": "Archer",
		"class_key": "archer",
		"background_path": "res://ref/sprites/puzzle_bg_19.png",
		"pool_ids": [339, 343, 346, 291],
		"elite_ids": [292, 293],
		"boss_family": [343, 344, 345],
		"reward_rarities": ["SR", "SSR"],
	},
	"resistance_war": {
		"class_name": "Warrior",
		"class_key": "warrior",
		"background_path": "res://ref/sprites/puzzle_bg_9.png",
		"pool_ids": [291, 295, 296, 320, 321],
		"elite_ids": [292, 293],
		"boss_family": [297, 298, 299],
		"reward_rarities": ["R", "SR", "SSR"],
	},
	"sewer_horror": {
		"class_name": "Wizard",
		"class_key": "wizard",
		"background_path": "res://ref/sprites/puzzle_bg_20.png",
		"pool_ids": [303, 304, 305, 309, 313, 314, 315, 316, 320, 321],
		"elite_ids": [306, 307],
		"boss_family": [322, 323, 324],
		"reward_rarities": ["SR", "SSR"],
	},
	"central_trial": {
		"class_name": "Warrior",
		"class_key": "warrior",
		"background_path": "res://ref/sprites/puzzle_bg_1.png",
		"pool_ids": [19, 21, 24, 25, 158, 161],
		"elite_ids": [165, 166],
		"boss_family": [172, 173, 174],
		"reward_rarities": ["R", "SR"],
	},
	"ice_trial": {
		"class_name": "Wizard",
		"class_key": "wizard",
		"background_path": "res://ref/sprites/puzzle_bg_2.png",
		"pool_ids": [63, 64, 65, 66, 67, 72, 73, 74],
		"elite_ids": [68, 69],
		"boss_family": [75, 76, 77, 192],
		"reward_rarities": ["R", "SR"],
	},
	"lava_trial": {
		"class_name": "Thief",
		"class_key": "thief",
		"background_path": "res://ref/sprites/puzzle_bg_3.png",
		"pool_ids": [78, 80, 81, 88, 89, 90],
		"elite_ids": [82, 83],
		"boss_family": [150, 151, 152, 203],
		"reward_rarities": ["R", "SR", "SSR"],
	},
	"heat_trial": {
		"class_name": "Thief",
		"class_key": "thief",
		"background_path": "res://ref/sprites/puzzle_bg_4.png",
		"pool_ids": [104, 105, 106, 108, 115, 179, 181],
		"elite_ids": [109, 110],
		"boss_family": [112, 113, 114, 198],
		"reward_rarities": ["R", "SR", "SSR"],
	},
	"miracle_trial": {
		"class_name": "Archer",
		"class_key": "archer",
		"background_path": "res://ref/sprites/puzzle_bg_5.png",
		"pool_ids": [130, 131, 132, 133, 144, 145, 146, 147, 148],
		"elite_ids": [135, 136],
		"boss_family": [150, 151, 152, 203],
		"reward_rarities": ["SR", "SSR"],
	},
}

const PROFILE_KEY_BY_LOCATION := {
	"%s:1" % LAND_ID_BRIKEAZ: "forest_wolf",
	"%s:2" % LAND_ID_BRIKEAZ: "rebel_war",
	"%s:3" % LAND_ID_BRIKEAZ: "undead_city",
	"%s:4" % LAND_ID_BRIKEAZ: "mountain_beast",
	"%s:5" % LAND_ID_BRIKEAZ: "ice_dragon",
	"%s:6" % LAND_ID_BRIKEAZ: "volcano_fire",
	"%s:7" % LAND_ID_BRIKEAZ: "jungle_beast",
	"%s:8" % LAND_ID_BRIKEAZ: "desert_scorpion",
	"%s:9" % LAND_ID_BRIKEAZ: "sea_dragon",
	"%s:10" % LAND_ID_BRIKEAZ: "elf_dark",
	"%s:11" % LAND_ID_BRIKEAZ: "elf_dark",
	"%s:12" % LAND_ID_BRIKEAZ: "orc_tauren",
	"%s:13" % LAND_ID_BRIKEAZ: "kras_endgame",
	"%s:1" % LAND_ID_LYSIS: "pirate_harbor",
	"%s:2" % LAND_ID_LYSIS: "ruined_city",
	"%s:3" % LAND_ID_LYSIS: "insect_forest",
	"%s:4" % LAND_ID_LYSIS: "bridge_war",
	"%s:5" % LAND_ID_LYSIS: "machine_realm",
	"%s:6" % LAND_ID_LYSIS: "shaman_shrine",
	"%s:7" % LAND_ID_LYSIS: "shaman_shrine",
	"%s:8" % LAND_ID_LYSIS: "resistance_war",
	"%s:9" % LAND_ID_LYSIS: "sewer_horror",
	"%s:10" % LAND_ID_LYSIS: "angel_palace",
	"%s:11" % LAND_ID_LYSIS: "dragon_body",
	"%s:12" % LAND_ID_LYSIS: "cliff_sky",
	"%s:13" % LAND_ID_LYSIS: "volcano_fire",
	"%s:1" % LAND_ID_TRIALS: "central_trial",
	"%s:2" % LAND_ID_TRIALS: "ice_trial",
	"%s:3" % LAND_ID_TRIALS: "lava_trial",
	"%s:4" % LAND_ID_TRIALS: "heat_trial",
	"%s:5" % LAND_ID_TRIALS: "miracle_trial",
}

const BATTLE_BACKGROUND_PATH_BY_DUNGEON := {
	"%s:1:0" % LAND_ID_BRIKEAZ: "res://ref/sprites/puzzle_bg_1.png",
	"%s:1:1" % LAND_ID_BRIKEAZ: "res://ref/sprites/puzzle_bg_2.png",
	"%s:1:2" % LAND_ID_BRIKEAZ: "res://ref/sprites/puzzle_bg_3.png",
	"%s:1:3" % LAND_ID_BRIKEAZ: "res://ref/sprites/puzzle_bg_1.png",
	"%s:1:4" % LAND_ID_BRIKEAZ: "res://ref/sprites/puzzle_bg_2.png",
	"%s:1:5" % LAND_ID_BRIKEAZ: "res://ref/sprites/puzzle_bg_2.png",
}


static func get_lands() -> Array:
	var result: Array = []
	for land in LANDS:
		result.append(land.duplicate(true))
	return result


static func get_land(land_id: String) -> Dictionary:
	for land in LANDS:
		if str(land.get("id", "")) == land_id:
			return land.duplicate(true)
	return {}


static func get_locations_for_land(land_id: String) -> Array:
	var land := get_land(land_id)
	if land.is_empty():
		return []
	return land.get("locations", []).duplicate(true)


static func get_location(land_id: String, location_number: int) -> Dictionary:
	for location in get_locations_for_land(land_id):
		if int(location.get("number", -1)) == location_number:
			return location.duplicate(true)
	return {}


static func get_location_for_marker(land_id: String, marker_name: String) -> Dictionary:
	var location_numbers := get_marker_location_numbers(land_id, marker_name)
	if location_numbers.is_empty():
		return {}
	return get_location(land_id, int(location_numbers[0]))


static func get_marker_location_numbers(land_id: String, marker_name: String) -> Array:
	var groups_variant: Variant = MARKER_LOCATION_GROUPS_BY_LAND.get(land_id, {})
	if groups_variant is not Dictionary:
		return []
	var groups := groups_variant as Dictionary
	if not groups.has(marker_name):
		return []
	var numbers: Array = []
	var raw_numbers: Variant = groups.get(marker_name, [])
	if raw_numbers is Array:
		for raw_number in raw_numbers:
			numbers.append(int(raw_number))
	return numbers


static func get_location_group_for_marker(land_id: String, marker_name: String) -> Array:
	var result: Array = []
	for location_number in get_marker_location_numbers(land_id, marker_name):
		var location := get_location(land_id, int(location_number))
		if not location.is_empty():
			result.append(location)
	return result


static func get_marker_for_location(land_id: String, location_number: int) -> String:
	var groups_variant: Variant = MARKER_LOCATION_GROUPS_BY_LAND.get(land_id, {})
	if groups_variant is not Dictionary:
		return ""
	var groups := groups_variant as Dictionary
	for marker_name in groups.keys():
		var raw_numbers: Variant = groups.get(marker_name, [])
		if raw_numbers is Array and (raw_numbers as Array).has(location_number):
			return str(marker_name)
	return ""


static func stages_per_dungeon() -> int:
	return STAGES_PER_DUNGEON


static func boss_stage_number() -> int:
	return BOSS_STAGE_NUMBER


static func stage_range_label() -> String:
	return "STAGE 1-%d" % STAGES_PER_DUNGEON


static func stage_count_label() -> String:
	return "%d STAGES" % STAGES_PER_DUNGEON


static func stage_id_key(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> String:
	return _stage_id_key(land_id, location_number, dungeon_index, stage_number)


static func stage_stamina_cost(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> int:
	return _stage_stamina_cost(land_id, location_number, dungeon_index, clampi(stage_number, 1, STAGES_PER_DUNGEON))


static func dungeon_stamina_range_label(land_id: String, location_number: int, dungeon_index: int) -> String:
	var min_cost := 999999
	var max_cost := 0
	for stage_number in range(1, STAGES_PER_DUNGEON + 1):
		var cost := _stage_stamina_cost(land_id, location_number, dungeon_index, stage_number)
		min_cost = mini(min_cost, cost)
		max_cost = maxi(max_cost, cost)
	if min_cost == 999999:
		min_cost = 0
	if min_cost == max_cost:
		return "EN %d" % min_cost
	return "EN %d-%d" % [min_cost, max_cost]


static func required_player_level_for_land(land_id: String) -> int:
	return _land_account_level_base(land_id)


static func required_player_level_for_location(land_id: String, location_number: int) -> int:
	return _land_account_level_base(land_id) + (max(location_number, 1) - 1) * 2


static func required_player_level_for_dungeon(land_id: String, location_number: int, dungeon_index: int) -> int:
	return required_player_level_for_location(land_id, location_number) + max(dungeon_index, 0)


static func required_player_level_for_stage(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> int:
	return required_player_level_for_dungeon(land_id, location_number, dungeon_index) + max(stage_number - 1, 0)


static func _wiki_stage_overrides() -> Dictionary:
	if not _wiki_stage_overrides_cache.is_empty():
		return _wiki_stage_overrides_cache
	if not FileAccess.file_exists(WIKI_STAGE_OVERRIDES_PATH):
		return {}
	var raw_text := FileAccess.get_file_as_string(WIKI_STAGE_OVERRIDES_PATH)
	if raw_text.is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(raw_text)
	if parsed is not Dictionary:
		return {}
	var payload := parsed as Dictionary
	var overrides_variant: Variant = payload.get("overrides", {})
	if overrides_variant is Dictionary:
		_wiki_stage_overrides_cache = (overrides_variant as Dictionary).duplicate(true)
	return _wiki_stage_overrides_cache


static func _stage_id_key(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> String:
	return "%s_loc%d_dun%d_stage%d" % [land_id, location_number, dungeon_index + 1, stage_number]


static func _wiki_stage_override_for(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> Dictionary:
	return _wiki_stage_overrides().get(_stage_id_key(land_id, location_number, dungeon_index, stage_number), {}).duplicate(true)


static func _int_or_default(value: Variant, default_value: int = 0) -> int:
	return int(value) if value != null else default_value


static func _stage_stamina_cost(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> int:
	var wiki_override := _wiki_stage_override_for(land_id, location_number, dungeon_index, stage_number)
	var wiki_energy := _int_or_default(wiki_override.get("energy_required", 0), 0)
	if wiki_energy > 0:
		return wiki_energy
	var base_cost := _stamina_cost(land_id, location_number, dungeon_index)
	return base_cost + int(stage_number >= 3) + int(stage_number >= 5)


static func _is_normal_forest_stage(land_id: String, location_number: int) -> bool:
	return land_id == LAND_ID_BRIKEAZ and location_number == 1


static func _generated_stage_exp_values(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> Dictionary:
	var generated_repeat := _exp_reward(land_id, location_number, dungeon_index) + ((stage_number - 1) * 12)
	var generated_first_clear := generated_repeat + maxi(18 + (stage_number * 6), 0)
	return {
		"repeat": generated_repeat,
		"first_clear": generated_first_clear,
		"source": "generated",
	}


static func _wiki_exp_is_normal_forest_placeholder(repeat_xp: int, first_clear_xp: int, generated_values: Dictionary) -> bool:
	if repeat_xp <= 0 and first_clear_xp <= 0:
		return false
	var generated_repeat := int(generated_values.get("repeat", 0))
	if repeat_xp <= 0 or first_clear_xp <= 0:
		return true
	return mini(repeat_xp, first_clear_xp) < maxi(20, int(round(float(generated_repeat) * 0.35)))


static func _stage_exp_values(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> Dictionary:
	var wiki_override := _wiki_stage_override_for(land_id, location_number, dungeon_index, stage_number)
	var repeat_xp := _int_or_default(wiki_override.get("xp_after_first_playthrough", 0), 0)
	var first_clear_xp := _int_or_default(wiki_override.get("xp_first_playthrough", 0), 0)
	var generated_values := _generated_stage_exp_values(land_id, location_number, dungeon_index, stage_number)
	if _is_normal_forest_stage(land_id, location_number) and _wiki_exp_is_normal_forest_placeholder(repeat_xp, first_clear_xp, generated_values):
		var placeholder_values := generated_values.duplicate(true)
		placeholder_values["source"] = "generated_placeholder_wiki"
		placeholder_values["wiki_repeat"] = repeat_xp
		placeholder_values["wiki_first_clear"] = first_clear_xp
		return placeholder_values
	if repeat_xp > 0 or first_clear_xp > 0:
		if repeat_xp <= 0:
			repeat_xp = first_clear_xp
		if first_clear_xp <= 0:
			first_clear_xp = repeat_xp
		return {
			"repeat": repeat_xp,
			"first_clear": first_clear_xp,
			"source": "wiki",
		}
	return generated_values


static func _wiki_stage_note(wiki_override: Dictionary) -> String:
	if wiki_override.is_empty():
		return ""
	var lines: Array[String] = []
	var encounters_text := str(wiki_override.get("encounters_text", "")).strip_edges()
	var rewards_text := str(wiki_override.get("rewards_text", "")).strip_edges()
	if encounters_text != "":
		lines.append("Wiki encounters: %s" % encounters_text)
	if rewards_text != "":
		lines.append("Wiki rewards: %s" % rewards_text)
	var first_clear_xp := _int_or_default(wiki_override.get("xp_first_playthrough", 0), 0)
	var repeat_xp := _int_or_default(wiki_override.get("xp_after_first_playthrough", 0), 0)
	if first_clear_xp > 0 or repeat_xp > 0:
		if first_clear_xp > 0 and repeat_xp > 0 and first_clear_xp != repeat_xp:
			lines.append("Wiki XP: %d first clear / %d repeat." % [first_clear_xp, repeat_xp])
		elif repeat_xp > 0:
			lines.append("Wiki XP: %d repeat." % repeat_xp)
		else:
			lines.append("Wiki XP: %d first clear." % first_clear_xp)
	if lines.is_empty():
		return ""
	return "\n".join(lines)


static func _stage_gold_reward(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> int:
	return _gold_reward(land_id, location_number, dungeon_index) + ((maxi(stage_number, 1) - 1) * 18)


static func _stage_reward_summary(wiki_override: Dictionary, exp_values: Dictionary) -> String:
	var rewards_text := str(wiki_override.get("rewards_text", "")).strip_edges()
	if rewards_text != "":
		return rewards_text
	var first_clear_xp := int(exp_values.get("first_clear", 0))
	var repeat_xp := int(exp_values.get("repeat", 0))
	if first_clear_xp > 0 and repeat_xp > 0 and first_clear_xp != repeat_xp:
		return "EXP %d first clear / %d repeat" % [first_clear_xp, repeat_xp]
	var xp_value := repeat_xp if repeat_xp > 0 else first_clear_xp
	if xp_value > 0:
		return "EXP %d" % xp_value
	return ""


static func _emblem_shard_source_label_from_rewards_text(rewards_text: String) -> String:
	var clean_text := rewards_text.strip_edges()
	if clean_text.is_empty():
		return ""
	var lowered := clean_text.to_lower()
	for label_variant: String in RECOVERED_EMBLEM_SOURCE_LABELS:
		if lowered.contains(label_variant.to_lower()):
			return label_variant
	return ""


static func _emblem_shard_source_label_for_stage(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> String:
	var wiki_override := _wiki_stage_override_for(land_id, location_number, dungeon_index, stage_number)
	return _emblem_shard_source_label_from_rewards_text(str(wiki_override.get("rewards_text", "")))


static func _emblem_shard_reward_row(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> Dictionary:
	var source_label := _emblem_shard_source_label_for_stage(land_id, location_number, dungeon_index, stage_number)
	if source_label.is_empty():
		return {}
	return {
		"source": "campaign_recovered_emblem",
		"grant_kind": "emblem_shard",
		"reward_type": "emblem_shard",
		"preview_type_id": EMBLEM_SHARD_PREVIEW_TYPE_ID,
		"label": "Emblem Shard",
		"amount": 1,
		"source_label": source_label,
		"source_hint": "%s recovered reward. Spend 10 shards in the Emblem menu." % source_label,
		"first_clear_only": true,
		"icon_frame_set": "item_icon",
		"icon_frame_name": EMBLEM_SHARD_ICON_FRAME,
		"server_authoritative": false,
		"best_fit": true,
	}


static func _recovered_encounter_waves_for(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> Array:
	return _recovered_encounter_waves_from_override(_wiki_stage_override_for(land_id, location_number, dungeon_index, stage_number))


static func _recovered_encounter_waves_from_override(wiki_override: Dictionary) -> Array:
	if wiki_override.is_empty():
		return []
	var encounters_text := str(wiki_override.get("encounters_text", "")).strip_edges()
	if encounters_text == "":
		return []
	return _parse_recovered_encounter_waves(encounters_text, wiki_override)


static func _parse_recovered_encounter_waves(encounters_text: String, wiki_override: Dictionary) -> Array:
	var waves: Array = []
	var unresolved_names: Array[String] = []
	var has_incomplete_area := false
	var source_stage_id := str(wiki_override.get("land_id", ""))
	if source_stage_id != "":
		source_stage_id = "%s_loc%d_dun%d_stage%d" % [
			source_stage_id,
			int(wiki_override.get("location_number", 0)),
			int(wiki_override.get("dungeon_number", 0)),
			int(wiki_override.get("stage_number", 0)),
		]
	for segment in encounters_text.split("|", false):
		var area_body := str(segment).strip_edges()
		var colon_index := area_body.find(":")
		if colon_index >= 0:
			area_body = area_body.substr(colon_index + 1).strip_edges()
		if area_body == "":
			has_incomplete_area = true
			continue
		var wave: Array = []
		for piece in _split_recovered_enemy_pieces(area_body):
			var parsed := _parse_recovered_enemy_piece(piece, source_stage_id)
			if parsed.is_empty():
				var unresolved := _strip_recovered_annotations(str(piece)).strip_edges().trim_suffix(".")
				if unresolved != "":
					unresolved_names.append(unresolved)
				continue
			for _copy_index in range(maxi(int(parsed.get("count", 1)), 1)):
				var enemy_entry := parsed.duplicate(true)
				enemy_entry.erase("count")
				wave.append(enemy_entry)
		if wave.is_empty():
			has_incomplete_area = true
			continue
		waves.append(wave)
	if not unresolved_names.is_empty() or has_incomplete_area or waves.is_empty():
		return []
	return waves


static func _split_recovered_enemy_pieces(area_body: String) -> Array[String]:
	var normalized := area_body.replace(" & ", ",")
	normalized = normalized.replace("&", ",")
	normalized = normalized.replace(" and ", ",")
	var pieces: Array[String] = []
	for piece in normalized.split(",", false):
		var clean_piece := str(piece).strip_edges()
		if clean_piece != "":
			pieces.append(clean_piece)
	return pieces


static func _parse_recovered_enemy_piece(piece: String, source_stage_id: String) -> Dictionary:
	var clean_piece := str(piece).strip_edges().trim_suffix(".")
	if clean_piece == "":
		return {}
	var boss_hint := clean_piece.to_lower().contains("boss")
	clean_piece = _strip_recovered_annotations(clean_piece).strip_edges().trim_suffix(".")
	if clean_piece == "":
		return {}
	var count := 1
	var first_space := clean_piece.find(" ")
	if first_space > 0:
		var count_text := clean_piece.substr(0, first_space).strip_edges()
		if count_text.is_valid_int():
			count = maxi(int(count_text), 1)
			clean_piece = clean_piece.substr(first_space + 1).strip_edges()
	var normalized_name := _normalize_recovered_enemy_name(clean_piece)
	if not RECOVERED_ENEMY_NAME_TO_ID.has(normalized_name):
		return {}
	return {
		"monster_id": int(RECOVERED_ENEMY_NAME_TO_ID[normalized_name]),
		"count": count,
		"source_label": clean_piece,
		"source_name": normalized_name,
		"source_stage_id": source_stage_id,
		"is_boss": boss_hint,
	}


static func _strip_recovered_annotations(value: String) -> String:
	var result := value
	while true:
		var open_index := result.find("(")
		if open_index < 0:
			break
		var close_index := result.find(")", open_index)
		if close_index < 0:
			result = result.substr(0, open_index)
			break
		result = "%s%s" % [
			result.substr(0, open_index),
			result.substr(close_index + 1),
		]
	return result.strip_edges()


static func _normalize_recovered_enemy_name(value: String) -> String:
	var result := value.strip_edges().trim_suffix(".").to_lower()
	result = result.replace("\t", " ")
	while result.contains("  "):
		result = result.replace("  ", " ")
	return result


static func _preview_enemy_ids_from_recovered_waves(waves: Array) -> Array:
	var preview_ids: Array = []
	for wave in waves:
		if wave is not Array:
			continue
		for enemy in wave:
			if enemy is not Dictionary:
				continue
			var monster_id := int((enemy as Dictionary).get("monster_id", 0))
			if monster_id > 0 and not preview_ids.has(monster_id):
				preview_ids.append(monster_id)
			if preview_ids.size() >= 3:
				return preview_ids
	return preview_ids


static func _boss_id_from_recovered_waves(waves: Array, fallback_id: int) -> int:
	for wave_index in range(waves.size() - 1, -1, -1):
		var wave: Variant = waves[wave_index]
		if wave is not Array:
			continue
		for enemy_index in range((wave as Array).size() - 1, -1, -1):
			var enemy: Variant = (wave as Array)[enemy_index]
			if enemy is not Dictionary:
				continue
			if _safe_bool((enemy as Dictionary).get("is_boss", false)):
				return int((enemy as Dictionary).get("monster_id", fallback_id))
	for wave_index in range(waves.size() - 1, -1, -1):
		var wave: Variant = waves[wave_index]
		if wave is not Array:
			continue
		for enemy_index in range((wave as Array).size() - 1, -1, -1):
			var enemy: Variant = (wave as Array)[enemy_index]
			if enemy is Dictionary:
				return int((enemy as Dictionary).get("monster_id", fallback_id))
	return fallback_id


static func _boss_stage_index_for_stage(stage_number: int, wave_count: int) -> int:
	if stage_number != BOSS_STAGE_NUMBER or wave_count <= 0:
		return -1
	return wave_count - 1


static func _stage_source_note(wiki_override: Dictionary, exp_values: Dictionary) -> String:
	var lines: Array[String] = []
	var exp_source := str(exp_values.get("source", "generated"))
	if exp_source == "wiki":
		lines.append("Stage stamina and XP use the available progression data where present.")
	elif exp_source == "generated_placeholder_wiki":
		lines.append("Wiki XP looked placeholder or incomplete; rewards use the smooth first-map EXP curve while source notes preserve the recovered wiki text.")
	else:
		lines.append("Missing stage specifics fall back to local best-fit generation while land, location, and dungeon names stay stable.")
	if not _recovered_encounter_waves_from_override(wiki_override).is_empty():
		lines.append("Recovered encounter rows drive the playable waves, stage previews, and boss ids for this stage.")
	var source_page := str(wiki_override.get("source_page", "")).strip_edges()
	var source_url := str(wiki_override.get("source_url", "")).strip_edges()
	if source_page != "":
		var source_line := "Wiki source: %s" % source_page
		if source_url != "":
			source_line += " (%s)" % source_url
		lines.append(source_line)
	return "\n".join(lines)


static func _stage_encounter_note(wiki_override: Dictionary) -> String:
	var encounters_text := str(wiki_override.get("encounters_text", "")).strip_edges()
	if encounters_text != "":
		if not _recovered_encounter_waves_from_override(wiki_override).is_empty():
			return "Recovered encounters are active in battle: %s\nExact reward rows still use local best-fit data where original server reward payloads are missing." % encounters_text
		return "Known encounters: %s\nThis row is not fully resolved into playable waves yet, so enemy ids still use local best-fit data." % encounters_text
	return "Land, location, and dungeon naming is wired. Enemy ids and reward rows use local best-fit data where original server payloads are missing."


static func _apply_stage_metadata(stage: MissionStageData, land_id: String, location_number: int, dungeon_index: int, profile: Dictionary, stage_number: int) -> void:
	if stage == null:
		return
	var safe_stage_number := clampi(stage_number, 1, STAGES_PER_DUNGEON)
	var wiki_override := _wiki_stage_override_for(land_id, location_number, dungeon_index, safe_stage_number)
	var exp_values := _stage_exp_values(land_id, location_number, dungeon_index, safe_stage_number)
	var recovered_waves := _recovered_encounter_waves_from_override(wiki_override)
	var preview_ids := _preview_enemy_ids_from_recovered_waves(recovered_waves) if not recovered_waves.is_empty() else _preview_enemy_ids(profile, dungeon_index, safe_stage_number)
	var generated_boss_id := _boss_for_dungeon(profile, dungeon_index) if safe_stage_number == BOSS_STAGE_NUMBER else _mini_boss_for_stage(profile, dungeon_index, safe_stage_number)
	stage.stage_number = safe_stage_number
	stage.stage_id = _stage_id_key(land_id, location_number, dungeon_index, safe_stage_number)
	stage.is_boss_stage = safe_stage_number == BOSS_STAGE_NUMBER
	stage.clear_check_count = 2 if stage.is_boss_stage else 1
	stage.stamina_cost_override = _stage_stamina_cost(land_id, location_number, dungeon_index, safe_stage_number)
	stage.boss_id = _boss_id_from_recovered_waves(recovered_waves, generated_boss_id) if not recovered_waves.is_empty() else generated_boss_id
	stage.wave_count = recovered_waves.size() if not recovered_waves.is_empty() else _wave_count_for_stage(safe_stage_number)
	stage.recommended_power = _stage_recommended_party_power(land_id, location_number, dungeon_index, safe_stage_number)
	stage.enemy_1_id = 0
	stage.enemy_1_texture = null
	stage.enemy_2_id = 0
	stage.enemy_2_texture = null
	stage.enemy_3_id = 0
	stage.enemy_3_texture = null
	if preview_ids.size() > 0:
		stage.enemy_1_id = int(preview_ids[0])
		stage.enemy_1_texture = _monster_texture_for_id(stage.enemy_1_id)
	if preview_ids.size() > 1:
		stage.enemy_2_id = int(preview_ids[1])
		stage.enemy_2_texture = _monster_texture_for_id(stage.enemy_2_id)
	if preview_ids.size() > 2:
		stage.enemy_3_id = int(preview_ids[2])
		stage.enemy_3_texture = _monster_texture_for_id(stage.enemy_3_id)
	stage.boss_preview_portrait = _portrait_for_monster_id(stage.boss_id) if stage.is_boss_stage else null
	stage.reward_summary = _stage_reward_summary(wiki_override, exp_values)
	stage.reward_slots = _build_stage_reward_discovery_slots(land_id, location_number, dungeon_index, safe_stage_number, profile)
	stage.xp_first_clear_reward = int(exp_values.get("first_clear", 0))
	stage.xp_repeat_reward = int(exp_values.get("repeat", 0))
	stage.source_note = _stage_source_note(wiki_override, exp_values)
	stage.gimmick_summary = _gimmick_summary_from_groups(_gimmick_groups(land_id, location_number, dungeon_index, safe_stage_number))
	stage.encounter_note = _stage_encounter_note(wiki_override)


static func _apply_recovered_stage_metadata_overrides(stage: MissionStageData, land_id: String, location_number: int, dungeon_index: int, profile: Dictionary, stage_number: int) -> void:
	if stage == null:
		return
	var safe_stage_number := clampi(stage_number, 1, STAGES_PER_DUNGEON)
	var wiki_override := _wiki_stage_override_for(land_id, location_number, dungeon_index, safe_stage_number)
	var recovered_waves := _recovered_encounter_waves_from_override(wiki_override)
	if recovered_waves.is_empty():
		return
	var preview_ids := _preview_enemy_ids_from_recovered_waves(recovered_waves)
	var generated_boss_id := _boss_for_dungeon(profile, dungeon_index) if safe_stage_number == BOSS_STAGE_NUMBER else _mini_boss_for_stage(profile, dungeon_index, safe_stage_number)
	stage.stage_number = safe_stage_number
	stage.stage_id = _stage_id_key(land_id, location_number, dungeon_index, safe_stage_number)
	stage.boss_id = _boss_id_from_recovered_waves(recovered_waves, generated_boss_id)
	stage.wave_count = recovered_waves.size()
	stage.enemy_1_id = 0
	stage.enemy_1_texture = null
	stage.enemy_2_id = 0
	stage.enemy_2_texture = null
	stage.enemy_3_id = 0
	stage.enemy_3_texture = null
	if preview_ids.size() > 0:
		stage.enemy_1_id = int(preview_ids[0])
		stage.enemy_1_texture = _monster_texture_for_id(stage.enemy_1_id)
	if preview_ids.size() > 1:
		stage.enemy_2_id = int(preview_ids[1])
		stage.enemy_2_texture = _monster_texture_for_id(stage.enemy_2_id)
	if preview_ids.size() > 2:
		stage.enemy_3_id = int(preview_ids[2])
		stage.enemy_3_texture = _monster_texture_for_id(stage.enemy_3_id)
	stage.boss_preview_portrait = _portrait_for_monster_id(stage.boss_id) if stage.is_boss_stage else null
	stage.source_note = _stage_source_note(wiki_override, _stage_exp_values(land_id, location_number, dungeon_index, safe_stage_number))
	var preserved_notes: PackedStringArray = []
	for line in stage.encounter_note.split("\n"):
		if line.begins_with("[Mission Forge] "):
			preserved_notes.append(line)
	stage.encounter_note = _stage_encounter_note(wiki_override)
	if not preserved_notes.is_empty():
		stage.encounter_note += "\n" + "\n".join(preserved_notes)


static func _apply_recovered_stage_metadata_to_mission(mission: MissionLevelData, land_id: String, location_number: int, dungeon_index: int, profile: Dictionary) -> void:
	if mission == null:
		return
	for stage_index in mission.stage_entries.size():
		var stage := mission.stage_entries[stage_index] as MissionStageData
		if stage == null:
			continue
		var stage_number := clampi(maxi(stage.stage_number, stage_index + 1), 1, STAGES_PER_DUNGEON)
		_apply_recovered_stage_metadata_overrides(stage, land_id, location_number, dungeon_index, profile, stage_number)


static func build_mission(land_id: String, location_number: int, dungeon_index: int, apply_mission_forge_overrides: bool = true) -> MissionLevelData:
	var land := get_land(land_id)
	var location := get_location(land_id, location_number)
	if land.is_empty() or location.is_empty():
		return null

	var dungeons: Array = location.get("dungeons", [])
	var safe_dungeon_index := clampi(dungeon_index, 0, max(dungeons.size() - 1, 0))
	var profile := _theme_profile(land_id, location_number)
	var mission: MissionLevelData = null
	if land_id == LAND_ID_BRIKEAZ and location_number == 1 and safe_dungeon_index == 0 and ResourceLoader.exists(DEFAULT_TEMPLATE_PATH):
		mission = (load(DEFAULT_TEMPLATE_PATH) as MissionLevelData).duplicate(true)
	else:
		mission = MissionLevelData.new()
		mission.stage_entries = _build_stage_entries(land_id, location_number, safe_dungeon_index, profile)
		mission.preview_rewards = _build_preview_rewards(land_id, location_number, safe_dungeon_index)
		mission.repeatable_reward_rows = _build_repeatable_reward_rows(land_id, location_number, safe_dungeon_index, BOSS_STAGE_NUMBER)
		mission.clear_bonus_reward_rows = _build_clear_bonus_reward_rows(land_id, location_number, safe_dungeon_index)
		mission.perfect_bonus_reward_rows = _build_bonus_reward_rows(_perfect_bonus_data(land_id, location_number, safe_dungeon_index), "perfect_bonus")
		mission.reward_flow_notes = _quest_reward_flow_note()
		mission.stamina_cost = _stamina_cost(land_id, location_number, safe_dungeon_index)
		mission.base_gold_reward = _gold_reward(land_id, location_number, safe_dungeon_index)
		mission.base_xp_reward = _exp_reward(land_id, location_number, safe_dungeon_index)
		_apply_allowed_special_tiles(mission, _allowed_special_tiles_for_mission(land_id, location_number, safe_dungeon_index))
	_apply_generated_metadata_to_mission(mission, land_id, location_number, safe_dungeon_index, land, location, profile)
	if apply_mission_forge_overrides:
		var mission_forge_store: Variant = _mission_forge_store_script()
		if mission_forge_store != null:
			var mission_forge_bundle: Dictionary = mission_forge_store.load_bundle_for_parts(land_id, location_number, safe_dungeon_index)
			if not mission_forge_bundle.is_empty():
				mission_forge_store.apply_bundle_to_mission(mission, mission_forge_bundle)
	_apply_recovered_stage_metadata_to_mission(mission, land_id, location_number, safe_dungeon_index, profile)
	return mission


static func build_battle_config(land_id: String, location_number: int, dungeon_index: int, stage_number: int, apply_mission_forge_overrides: bool = true) -> Dictionary:
	var land := get_land(land_id)
	var location := get_location(land_id, location_number)
	if land.is_empty() or location.is_empty():
		return {}

	var dungeons: Array = location.get("dungeons", [])
	var safe_dungeon_index := clampi(dungeon_index, 0, max(dungeons.size() - 1, 0))
	var safe_stage_number := clampi(stage_number, 1, STAGES_PER_DUNGEON)
	var dungeon_name := str(dungeons[safe_dungeon_index])
	var profile := _theme_profile(land_id, location_number)
	var wiki_override := _wiki_stage_override_for(land_id, location_number, safe_dungeon_index, safe_stage_number)
	var recovered_waves := _recovered_encounter_waves_from_override(wiki_override)
	var boss_id := _boss_for_dungeon(profile, safe_dungeon_index)
	if not recovered_waves.is_empty():
		boss_id = _boss_id_from_recovered_waves(recovered_waves, boss_id)
	var waves := _build_battle_waves(profile, safe_dungeon_index, safe_stage_number)
	var wave_count_for_layouts := recovered_waves.size() if not recovered_waves.is_empty() else waves.size()
	var stage_layouts := _build_battle_stage_layouts(land_id, location_number, safe_dungeon_index, safe_stage_number, wave_count_for_layouts)
	var stage_exp_values := _stage_exp_values(land_id, location_number, safe_dungeon_index, safe_stage_number)
	var stage_gold_reward := _stage_gold_reward(land_id, location_number, safe_dungeon_index, safe_stage_number)
	var stage_stamina_amount := _stage_stamina_cost(land_id, location_number, safe_dungeon_index, safe_stage_number)
	var stage_note := _wiki_stage_note(wiki_override)
	var recovered_balance_source := RECOVERED_CAMPAIGN_BALANCE_SOURCE if not recovered_waves.is_empty() and _is_recovered_campaign_balance_candidate(land_id, location_number, safe_dungeon_index, safe_stage_number, wiki_override) else ""
	var generated_balance_source := GENERATED_CAMPAIGN_BALANCE_SOURCE if recovered_waves.is_empty() and _uses_generated_campaign_balance(land_id, location_number) else ""
	var encounter_balance_source := recovered_balance_source if recovered_balance_source != "" else generated_balance_source
	var scaled_waves: Array = []
	if not recovered_waves.is_empty():
		scaled_waves = _build_recovered_stage_wave_payloads(land_id, location_number, safe_dungeon_index, safe_stage_number, recovered_waves)
	else:
		for wave_index in waves.size():
			var monster_ids: Array = []
			for entry in waves[wave_index]:
				if entry is Dictionary:
					monster_ids.append(int(entry.get("monster_id", -1)))
			scaled_waves.append(_build_stage_wave_payload_for_wave(land_id, location_number, safe_dungeon_index, safe_stage_number, wave_index, monster_ids, waves.size()))
	scaled_waves = _apply_campaign_battle_balance(land_id, location_number, safe_dungeon_index, safe_stage_number, scaled_waves, recovered_waves.is_empty())
	var recommended_party_power := _recommended_party_power_for_waves(land_id, location_number, safe_dungeon_index, safe_stage_number, scaled_waves)
	var repeatable_reward := _repeatable_reward_data(land_id, location_number, safe_dungeon_index)
	var repeatable_reward_rows := _build_repeatable_reward_rows(land_id, location_number, safe_dungeon_index, safe_stage_number)
	var stage_reward_slots: Array = _build_stage_reward_discovery_slots(land_id, location_number, safe_dungeon_index, safe_stage_number, profile)
	var clear_bonus := _clear_bonus_data(land_id, location_number, safe_dungeon_index)
	var clear_bonus_rows := _build_clear_bonus_reward_rows(land_id, location_number, safe_dungeon_index, safe_stage_number)
	var perfect_bonus := _perfect_bonus_data(land_id, location_number, safe_dungeon_index)
	var perfect_bonus_rows := _build_bonus_reward_rows(perfect_bonus, "perfect_bonus")
	var treasure_entries := _build_stage_treasure_entries(
		land_id,
		location_number,
		safe_dungeon_index,
		safe_stage_number,
		scaled_waves.size(),
		repeatable_reward_rows
	)
	var treasure_reward: Dictionary = {}
	if not treasure_entries.is_empty():
		var last_treasure: Variant = treasure_entries[treasure_entries.size() - 1]
		if last_treasure is Dictionary:
			treasure_reward = (last_treasure as Dictionary).duplicate(true)
	var gimmicks := _gimmick_groups(land_id, location_number, safe_dungeon_index, safe_stage_number)
	var reward_flow_note := _quest_reward_flow_note()
	if stage_note != "":
		reward_flow_note += "\n" + stage_note
	var config := {
		"id": _stage_id_key(land_id, location_number, safe_dungeon_index, safe_stage_number),
		"name": "%s - Stage %d" % [dungeon_name, safe_stage_number],
		"background_path": _battle_background_path(land_id, location_number, safe_dungeon_index, safe_stage_number, profile),
		"use_legacy_random_chests": false,
		"mode_tag": "quest",
		"stamina_cost": stage_stamina_amount,
		"entry_cost": {
			"resource_id": "quest",
			"amount": stage_stamina_amount,
			"label": "EN %d" % stage_stamina_amount,
		},
		"recommended_party_power": recommended_party_power,
		"progression": {
			"land_id": land_id,
			"location_number": location_number,
			"dungeon_index": safe_dungeon_index,
			"stage_number": safe_stage_number,
			"stage_id": _stage_id_key(land_id, location_number, safe_dungeon_index, safe_stage_number),
			"stamina_cost": stage_stamina_amount,
			"location_name": str(location.get("name", "")),
			"dungeon_name": dungeon_name,
			"encounter_source": GENERATED_CAMPAIGN_SOURCE if recovered_waves.is_empty() else RECOVERED_ENCOUNTER_SOURCE,
			"encounter_balance_source": encounter_balance_source,
		},
		"quest_info": {
			"stage_id": _stage_id_key(land_id, location_number, safe_dungeon_index, safe_stage_number),
			"stageType": 0,
			"missionType": 0,
			"scene": scaled_waves.size(),
			"boss_id": boss_id,
			"stamina_cost": stage_stamina_amount,
			"encounter_source": GENERATED_CAMPAIGN_SOURCE if recovered_waves.is_empty() else RECOVERED_ENCOUNTER_SOURCE,
			"encounter_balance_source": encounter_balance_source,
			"reward": treasure_reward.duplicate(true),
			"reward_rows": repeatable_reward_rows.duplicate(true),
			"clear_bonus": clear_bonus.duplicate(true),
			"clear_bonus_rows": clear_bonus_rows.duplicate(true),
			"perfect_bonus": perfect_bonus.duplicate(true),
			"perfect_bonus_rows": perfect_bonus_rows.duplicate(true),
			"gimmicks": gimmicks.duplicate(true),
			"stage_note": stage_note,
		},
		"rewards": {
			"exp": int(stage_exp_values.get("repeat", 0)),
			"exp_repeat": int(stage_exp_values.get("repeat", 0)),
			"exp_first_clear": int(stage_exp_values.get("first_clear", 0)),
			"gold": stage_gold_reward,
			"gold_repeat": stage_gold_reward,
			"gold_first_clear": stage_gold_reward,
			"repeatable": repeatable_reward.duplicate(true),
			"repeatable_rows": repeatable_reward_rows.duplicate(true),
			"stage_reward_stage_id": _stage_id_key(land_id, location_number, safe_dungeon_index, safe_stage_number),
			"stage_reward_slots": stage_reward_slots.duplicate(true),
			"clear_bonus": clear_bonus.duplicate(true),
			"clear_bonus_rows": clear_bonus_rows.duplicate(true),
			"perfect_bonus": perfect_bonus.duplicate(true),
			"perfect_bonus_rows": perfect_bonus_rows.duplicate(true),
			"reward_flow_note": reward_flow_note,
			"stage_note": stage_note,
			"encounter_source": GENERATED_CAMPAIGN_SOURCE if recovered_waves.is_empty() else RECOVERED_ENCOUNTER_SOURCE,
			"encounter_balance_source": encounter_balance_source,
		},
		"boss_stage_index": _boss_stage_index_for_stage(safe_stage_number, scaled_waves.size()),
		"return_scene_path": QUEST_STAGE_SCENE_PATH,
		"stage_layouts": stage_layouts.duplicate(true),
		"treasure_entries": treasure_entries.duplicate(true),
		"stages": scaled_waves,
	}
	if not recovered_waves.is_empty():
		config = _apply_recovered_encounter_waves_to_config(config, land_id, location_number, safe_dungeon_index, safe_stage_number, recovered_waves, wiki_override)
	if apply_mission_forge_overrides:
		var mission_forge_store: Variant = _mission_forge_store_script()
		if mission_forge_store != null:
			var mission_forge_bundle: Dictionary = mission_forge_store.load_bundle_for_parts(land_id, location_number, safe_dungeon_index)
			config = mission_forge_store.apply_bundle_to_battle_config(config, mission_forge_bundle)
			if not recovered_waves.is_empty():
				config = _apply_recovered_encounter_waves_to_config(config, land_id, location_number, safe_dungeon_index, safe_stage_number, recovered_waves, wiki_override)
	config = _apply_campaign_balance_to_config(config, land_id, location_number, safe_dungeon_index, safe_stage_number, recovered_waves.is_empty())
	return _ensure_core_player_specials_in_battle_config(config)


static func _mission_forge_store_script() -> Variant:
	if not ResourceLoader.exists(MISSION_FORGE_STORE_SCRIPT_PATH):
		return null
	return load(MISSION_FORGE_STORE_SCRIPT_PATH)


static func _theme_profile(land_id: String, location_number: int) -> Dictionary:
	var key: String = str(PROFILE_KEY_BY_LOCATION.get("%s:%d" % [land_id, location_number], "forest_wolf"))
	return THEME_PROFILES.get(key, THEME_PROFILES["forest_wolf"]).duplicate(true)


static func _battle_background_path(land_id: String, location_number: int, dungeon_index: int, _stage_number: int, profile: Dictionary) -> String:
	var dungeon_key := "%s:%d:%d" % [land_id, location_number, dungeon_index]
	if BATTLE_BACKGROUND_PATH_BY_DUNGEON.has(dungeon_key):
		return str(BATTLE_BACKGROUND_PATH_BY_DUNGEON.get(dungeon_key, ""))
	return str(profile.get("background_path", ""))


static func _stamina_cost(land_id: String, location_number: int, dungeon_index: int) -> int:
	var land_tier := 0
	match land_id:
		LAND_ID_LYSIS:
			land_tier = 4
		LAND_ID_TRIALS:
			land_tier = 7
	return 5 + land_tier + int(floor(float(location_number - 1) / 2.0)) + mini(dungeon_index, 3)


static func _gold_reward(land_id: String, location_number: int, dungeon_index: int) -> int:
	var land_bonus := 0
	match land_id:
		LAND_ID_LYSIS:
			land_bonus = 120
		LAND_ID_TRIALS:
			land_bonus = 220
	return 150 + land_bonus + (location_number * 18) + (dungeon_index * 24)


static func _exp_reward(land_id: String, location_number: int, dungeon_index: int) -> int:
	var land_bonus := 0
	match land_id:
		LAND_ID_LYSIS:
			land_bonus = 60
		LAND_ID_TRIALS:
			land_bonus = 120
	return 55 + land_bonus + (location_number * 9) + (dungeon_index * 11)


static func _apply_generated_metadata_to_mission(mission: MissionLevelData, land_id: String, location_number: int, dungeon_index: int, land: Dictionary, location: Dictionary, profile: Dictionary) -> void:
	if mission == null:
		return
	var dungeons: Array = location.get("dungeons", [])
	var dungeon_name := str(dungeons[clampi(dungeon_index, 0, max(dungeons.size() - 1, 0))])
	var boss_id := _boss_for_dungeon(profile, dungeon_index)
	mission.mission_id = "%s_loc%d_dun%d" % [land_id, location_number, dungeon_index + 1]
	mission.mission_name = dungeon_name
	mission.mission_description = QuestStoryCatalogScript.location_summary(land_id, location_number)
	mission.land_name = str(land.get("name", ""))
	mission.location_name = str(location.get("name", ""))
	mission.boss_class_name = str(profile.get("class_name", "Warrior"))
	mission.boss_class_key = str(profile.get("class_key", "warrior"))
	mission.summary_boss_id = boss_id
	mission.summary_boss_portrait = _portrait_for_monster_id(boss_id)
	mission.recommended_party_power = _stage_recommended_party_power(land_id, location_number, dungeon_index, BOSS_STAGE_NUMBER)
	mission.clear_bonus_summary = _reward_bonus_summary("First clear", _clear_bonus_data(land_id, location_number, dungeon_index))
	mission.perfect_bonus_summary = _reward_bonus_summary("Perfect clear", _perfect_bonus_data(land_id, location_number, dungeon_index))
	mission.reward_flow_notes = _quest_reward_flow_note()
	mission.stamina_cost = _stamina_cost(land_id, location_number, dungeon_index)
	mission.base_gold_reward = _gold_reward(land_id, location_number, dungeon_index)
	mission.base_xp_reward = _exp_reward(land_id, location_number, dungeon_index)
	if mission.stage_entries.size() != STAGES_PER_DUNGEON:
		mission.stage_entries = _build_stage_entries(land_id, location_number, dungeon_index, profile)
	mission.preview_rewards = _build_preview_rewards(land_id, location_number, dungeon_index)
	mission.repeatable_reward_rows = _build_repeatable_reward_rows(land_id, location_number, dungeon_index, BOSS_STAGE_NUMBER)
	mission.clear_bonus_reward_rows = _build_clear_bonus_reward_rows(land_id, location_number, dungeon_index)
	mission.perfect_bonus_reward_rows = _build_bonus_reward_rows(_perfect_bonus_data(land_id, location_number, dungeon_index), "perfect_bonus")
	if mission.allowed_special_tiles.is_empty():
		_apply_allowed_special_tiles(mission, _allowed_special_tiles_for_mission(land_id, location_number, dungeon_index))
	for stage_index in mission.stage_entries.size():
		var stage := mission.stage_entries[stage_index] as MissionStageData
		if stage == null:
			continue
		var stage_number := clampi(maxi(stage.stage_number, stage_index + 1), 1, STAGES_PER_DUNGEON)
		_apply_stage_metadata(stage, land_id, location_number, dungeon_index, profile, stage_number)


static func _allowed_special_tiles_for_mission(land_id: String, location_number: int, _dungeon_index: int) -> Array:
	var allowed := [
		MissionLevelData.SpecialTile.NONE,
		MissionLevelData.SpecialTile.BOMB,
		MissionLevelData.SpecialTile.ARROW_HORIZONTAL,
		MissionLevelData.SpecialTile.ARROW_VERTICAL,
		MissionLevelData.SpecialTile.HEALTH_POTION,
	]
	if land_id != LAND_ID_BRIKEAZ or location_number >= 8:
		allowed.append(MissionLevelData.SpecialTile.POISON)
	return allowed


static func _apply_allowed_special_tiles(mission: MissionLevelData, values: Array) -> void:
	if mission == null:
		return
	mission.allowed_special_tiles.clear()
	for value in values:
		mission.allowed_special_tiles.append(int(value))


static func _build_stage_entries(land_id: String, location_number: int, dungeon_index: int, profile: Dictionary) -> Array[Resource]:
	var stages: Array[Resource] = []
	for stage_index in STAGES_PER_DUNGEON:
		var stage := MissionStageData.new()
		_apply_stage_metadata(stage, land_id, location_number, dungeon_index, profile, stage_index + 1)
		stages.append(stage)
	return stages


static func _build_preview_rewards(land_id: String, location_number: int, dungeon_index: int) -> Array[Resource]:
	var rewards: Array[Resource] = []
	var repeatable_rows := _build_repeatable_reward_rows(land_id, location_number, dungeon_index, BOSS_STAGE_NUMBER)
	var preview_gold := _gold_reward(land_id, location_number, dungeon_index)
	rewards.append(_make_preview_reward(
		MissionRewardPreviewData.RewardKind.GOLD,
		3,
		preview_gold,
		MissionRewardPreviewData.RewardSource.REPEATABLE,
		"Gold",
		preview_gold,
		"Best-fit summary row from questInfo.getGold and gainedGold. The OG reward popup itself is a separate server-authored TYPE/NUM list."
	))
	if repeatable_rows.is_empty():
		rewards.append(_make_preview_reward(
			MissionRewardPreviewData.RewardKind.CARD_CATEGORY,
			12,
			1,
			MissionRewardPreviewData.RewardSource.REPEATABLE,
			"Card Reward",
			0,
			"Quest preview includes card-category rows, while exact per-stage repeatable rewards use local alpha pacing.",
			true
		))
		rewards.append(_make_preview_reward(
			MissionRewardPreviewData.RewardKind.ITEM_CATEGORY,
			13,
			1,
			MissionRewardPreviewData.RewardSource.REPEATABLE,
			"Item Reward",
			0,
			"Quest preview includes item-category rows, while exact per-stage repeatable rewards use local alpha pacing.",
			true
		))
	else:
		for row_variant in _repeatable_preview_rows(repeatable_rows):
			var row := row_variant as Dictionary
			rewards.append(_preview_reward_from_repeatable_row(row))
	rewards.append(_preview_reward_from_bonus_row(
		_build_clear_bonus_reward_rows(land_id, location_number, dungeon_index),
		MissionRewardPreviewData.RewardKind.CLEAR_BONUS,
		MissionRewardPreviewData.RewardSource.CLEAR,
		"First Clear"
	))
	var milestone_stone_row := _legend_stone_milestone_reward_row(land_id, location_number, dungeon_index, BOSS_STAGE_NUMBER)
	if not milestone_stone_row.is_empty():
		rewards.append(_preview_reward_from_legend_stone_row(milestone_stone_row))
	rewards.append(_preview_reward_from_bonus_row(
		_build_bonus_reward_rows(_perfect_bonus_data(land_id, location_number, dungeon_index), "perfect_bonus"),
		MissionRewardPreviewData.RewardKind.PERFECT_BONUS,
		MissionRewardPreviewData.RewardSource.PERFECT,
		"Perfect Clear"
	))
	return rewards


static func _repeatable_preview_rows(repeatable_rows: Array) -> Array:
	var preview_rows: Array = []
	for row_variant in repeatable_rows:
		if row_variant is not Dictionary:
			continue
		if preview_rows.size() >= 3:
			break
		preview_rows.append((row_variant as Dictionary).duplicate(true))
	for row_variant in repeatable_rows:
		if row_variant is not Dictionary:
			continue
		var row := row_variant as Dictionary
		var grant_kind := str(row.get("grant_kind", ""))
		if grant_kind != "weighted_reward" and grant_kind != "random_card":
			continue
		if _repeatable_preview_rows_has_kind(preview_rows, grant_kind):
			continue
		preview_rows.append(row.duplicate(true))
	return preview_rows


static func _repeatable_preview_rows_has_kind(rows: Array, grant_kind: String) -> bool:
	for row_variant in rows:
		if row_variant is Dictionary and str((row_variant as Dictionary).get("grant_kind", "")) == grant_kind:
			return true
	return false


static func _preview_enemy_ids(profile: Dictionary, dungeon_index: int, stage_number: int) -> Array:
	var pool: Array = profile.get("pool_ids", [])
	var elites: Array = profile.get("elite_ids", [])
	if stage_number == BOSS_STAGE_NUMBER:
		return [_boss_for_dungeon(profile, dungeon_index)]
	if stage_number >= BOSS_STAGE_NUMBER - 1 and not elites.is_empty():
		return [
			int(elites[(dungeon_index + stage_number - 2) % elites.size()]),
			int(elites[(dungeon_index + stage_number - 1) % elites.size()]),
			int(pool[(dungeon_index + stage_number + 1) % pool.size()]),
		]
	if stage_number >= 3 and not elites.is_empty():
		return [
			int(elites[(dungeon_index + stage_number - 3) % elites.size()]),
			int(pool[(dungeon_index + 1) % pool.size()]),
			int(pool[(dungeon_index + 2) % pool.size()]),
		]
	return [
		int(pool[(dungeon_index + stage_number - 1) % pool.size()]),
		int(pool[(dungeon_index + stage_number + 1) % pool.size()]),
		int(pool[(dungeon_index + stage_number + 3) % pool.size()]),
	]


static func _boss_for_dungeon(profile: Dictionary, dungeon_index: int) -> int:
	var family: Array = profile.get("boss_family", [6])
	var family_size: int = maxi(family.size(), 1)
	var scaled_index := int(floor((float(dungeon_index) / 5.0) * float(family_size - 1)))
	return int(family[clampi(scaled_index, 0, family_size - 1)])


static func _mini_boss_for_stage(profile: Dictionary, dungeon_index: int, stage_number: int) -> int:
	var elites: Array = profile.get("elite_ids", [])
	if elites.is_empty():
		return _boss_for_dungeon(profile, dungeon_index)
	return int(elites[(dungeon_index + stage_number - 1) % elites.size()])


static func _build_battle_waves(profile: Dictionary, dungeon_index: int, stage_number: int) -> Array:
	var waves: Array = []
	var pool: Array = profile.get("pool_ids", [])
	var wave_count := _wave_count_for_stage(stage_number)
	for wave_index in wave_count:
		var monster_ids: Array = []
		if wave_index == wave_count - 1:
			if stage_number == BOSS_STAGE_NUMBER:
				monster_ids = [_boss_for_dungeon(profile, dungeon_index)]
			elif stage_number >= BOSS_STAGE_NUMBER - 1:
				var late_mini_boss := _mini_boss_for_stage(profile, dungeon_index, stage_number)
				monster_ids = [
					late_mini_boss,
					int(pool[(dungeon_index + wave_index + 1) % pool.size()]),
					int(pool[(dungeon_index + wave_index + 3) % pool.size()]),
				]
			elif stage_number >= 2:
				var mini_boss := _mini_boss_for_stage(profile, dungeon_index, stage_number)
				monster_ids = [mini_boss, int(pool[(dungeon_index + wave_index + 1) % pool.size()])]
			else:
				monster_ids = [
					int(pool[(dungeon_index + wave_index + 0) % pool.size()]),
					int(pool[(dungeon_index + wave_index + 2) % pool.size()]),
					int(pool[(dungeon_index + wave_index + 4) % pool.size()]),
				]
		else:
			var count := 3 if wave_index % 2 == 0 else 2
			for enemy_slot in count:
				monster_ids.append(int(pool[(dungeon_index + stage_number + (wave_index * 3) + enemy_slot) % pool.size()]))
		waves.append(_make_stage_wave(monster_ids))
	return waves


static func _make_stage_wave(monster_ids: Array) -> Array:
	var stage_wave: Array = []
	for monster_id in monster_ids:
		stage_wave.append({"monster_id": int(monster_id)})
	return stage_wave


static func _build_stage_wave_payload_for_wave(land_id: String, location_number: int, dungeon_index: int, stage_number: int, wave_index: int, monster_ids: Array, wave_count: int = -1) -> Array:
	var stage_wave: Array = []
	var is_boss := stage_number == BOSS_STAGE_NUMBER and monster_ids.size() == 1
	for enemy_slot in monster_ids.size():
		var monster_id := int(monster_ids[enemy_slot])
		stage_wave.append(_scaled_enemy_entry(monster_id, land_id, location_number, dungeon_index, stage_number, wave_index, enemy_slot, is_boss, wave_count))
	return stage_wave


static func _build_recovered_stage_wave_payloads(land_id: String, location_number: int, dungeon_index: int, stage_number: int, recovered_waves: Array) -> Array:
	var scaled_waves: Array = []
	for wave_index in recovered_waves.size():
		var wave_variant: Variant = recovered_waves[wave_index]
		if wave_variant is not Array:
			continue
		var source_wave := wave_variant as Array
		var scaled_wave: Array = []
		var final_single_boss_wave := stage_number == BOSS_STAGE_NUMBER and wave_index == recovered_waves.size() - 1 and source_wave.size() == 1
		var enemy_slot := 0
		for enemy_variant in source_wave:
			if enemy_variant is not Dictionary:
				continue
			var recovered_enemy := enemy_variant as Dictionary
			var monster_id := int(recovered_enemy.get("monster_id", 0))
			if monster_id <= 0:
				continue
			var is_boss := _safe_bool(recovered_enemy.get("is_boss", false)) or final_single_boss_wave
			var scaled_enemy := _scaled_enemy_entry(monster_id, land_id, location_number, dungeon_index, stage_number, wave_index, enemy_slot, is_boss, recovered_waves.size())
			scaled_enemy["source_mode"] = RECOVERED_ENCOUNTER_SOURCE
			scaled_enemy["source"] = {
				"source": RECOVERED_ENCOUNTER_SOURCE,
				"source_stage_id": str(recovered_enemy.get("source_stage_id", "")),
				"source_label": str(recovered_enemy.get("source_label", "")),
				"source_name": str(recovered_enemy.get("source_name", "")),
			}
			scaled_enemy["recovered_encounter"] = true
			scaled_enemy["is_boss"] = is_boss
			scaled_wave.append(scaled_enemy)
			enemy_slot += 1
		if not scaled_wave.is_empty():
			scaled_waves.append(scaled_wave)
	return scaled_waves


static func _apply_campaign_battle_balance(land_id: String, location_number: int, dungeon_index: int, stage_number: int, waves: Array, allow_generated_balance: bool) -> Array:
	var balanced_waves := _apply_normal_forest_battle_balance(land_id, location_number, dungeon_index, stage_number, waves)
	if allow_generated_balance:
		balanced_waves = _apply_generated_campaign_battle_balance(land_id, location_number, dungeon_index, stage_number, balanced_waves)
	elif _is_recovered_campaign_balance_candidate(land_id, location_number, dungeon_index, stage_number):
		balanced_waves = _apply_recovered_campaign_battle_balance(land_id, location_number, dungeon_index, stage_number, balanced_waves)
	return balanced_waves


static func _apply_normal_forest_battle_balance(land_id: String, location_number: int, dungeon_index: int, stage_number: int, waves: Array) -> Array:
	if not _is_normal_forest_stage(land_id, location_number):
		return waves
	var max_wave_damage := _normal_forest_wave_damage_cap(dungeon_index, stage_number)
	var balanced_waves: Array = []
	for wave_variant in waves:
		if wave_variant is not Array:
			balanced_waves.append(wave_variant)
			continue
		var source_wave := wave_variant as Array
		var wave_damage := _wave_damage_total(source_wave)
		var damage_scale := 1.0
		if wave_damage > max_wave_damage and max_wave_damage > 0:
			damage_scale = float(max_wave_damage) / float(wave_damage)
		var balanced_wave: Array = []
		var running_wave_damage := 0
		for enemy_variant in source_wave:
			if enemy_variant is not Dictionary:
				balanced_wave.append(enemy_variant)
				continue
			var enemy := (enemy_variant as Dictionary).duplicate(true)
			var original_damage := maxi(int(enemy.get("damage", 0)), 0)
			if damage_scale < 1.0 and original_damage > 0:
				var adjusted_damage := maxi(int(round(float(original_damage) * damage_scale)), 1)
				var remaining_damage := maxi(max_wave_damage - running_wave_damage, 0)
				adjusted_damage = mini(adjusted_damage, remaining_damage)
				enemy["damage"] = adjusted_damage
				enemy["normal_forest_damage_cap"] = max_wave_damage
				enemy["normal_forest_damage_scale"] = damage_scale
			running_wave_damage += maxi(int(enemy.get("damage", 0)), 0)
			balanced_wave.append(enemy)
		balanced_waves.append(balanced_wave)
	return balanced_waves


static func _apply_generated_campaign_battle_balance(land_id: String, location_number: int, dungeon_index: int, stage_number: int, waves: Array) -> Array:
	if not _uses_generated_campaign_balance(land_id, location_number):
		return waves
	var anchor := _generated_campaign_power_anchor(land_id, location_number, dungeon_index, stage_number)
	var max_wave_damage := _generated_campaign_wave_damage_cap(land_id, location_number, dungeon_index, stage_number)
	var balanced_waves: Array = []
	for wave_index in waves.size():
		var wave_variant: Variant = waves[wave_index]
		if wave_variant is not Array:
			balanced_waves.append(wave_variant)
			continue
		var source_wave := wave_variant as Array
		var balanced_wave: Array = []
		var is_final_boss_wave := stage_number == BOSS_STAGE_NUMBER and wave_index == waves.size() - 1 and source_wave.size() == 1
		for enemy_variant in source_wave:
			if enemy_variant is not Dictionary:
				balanced_wave.append(enemy_variant)
				continue
			var enemy := (enemy_variant as Dictionary).duplicate(true)
			var hp_cap := _generated_campaign_enemy_hp_cap(land_id, location_number, dungeon_index, stage_number, is_final_boss_wave, enemy)
			var damage_cap := _generated_campaign_enemy_damage_cap(land_id, location_number, dungeon_index, stage_number, is_final_boss_wave, enemy)
			var original_hp := maxi(int(enemy.get("max_health", 0)), 1)
			var original_damage := maxi(int(enemy.get("damage", 0)), 0)
			var balanced_hp := mini(original_hp, hp_cap)
			if is_final_boss_wave:
				balanced_hp = maxi(balanced_hp, _generated_campaign_boss_hp_floor(land_id, location_number, dungeon_index, stage_number))
			enemy["max_health"] = maxi(balanced_hp, 1)
			enemy["damage"] = mini(original_damage, damage_cap) if original_damage > 0 else 0
			enemy["generated_campaign_source"] = GENERATED_CAMPAIGN_SOURCE
			enemy["generated_campaign_balance_source"] = GENERATED_CAMPAIGN_BALANCE_SOURCE
			enemy["generated_campaign_power_anchor"] = anchor
			enemy["generated_campaign_hp_cap"] = hp_cap
			enemy["generated_campaign_damage_cap"] = damage_cap
			if int(enemy.get("max_health", 0)) != original_hp:
				enemy["generated_campaign_original_max_health"] = original_hp
			if int(enemy.get("damage", 0)) != original_damage:
				enemy["generated_campaign_original_damage"] = original_damage
			balanced_wave.append(enemy)
		balanced_wave = _cap_wave_damage(balanced_wave, max_wave_damage, "generated_campaign")
		balanced_waves.append(balanced_wave)
	return balanced_waves


static func _is_recovered_campaign_balance_candidate(land_id: String, location_number: int, dungeon_index: int, stage_number: int, wiki_override: Dictionary = {}) -> bool:
	if _is_normal_forest_stage(land_id, location_number):
		return false
	var override := wiki_override if not wiki_override.is_empty() else _wiki_stage_override_for(land_id, location_number, dungeon_index, stage_number)
	if override.is_empty():
		return false
	if _uses_generated_campaign_balance(land_id, location_number) and str(override.get("encounters_text", "")).strip_edges() != "":
		return true
	var authoring_patch := _as_dictionary(override.get("authoring_patch", {}))
	if authoring_patch.is_empty():
		return false
	var review_text := "%s %s %s" % [
		str(authoring_patch.get("review_notes", "")),
		str(authoring_patch.get("vision_evidence_summary", "")),
		str(authoring_patch.get("applied_from", "")),
	]
	var lowered := review_text.to_lower()
	return lowered.contains("vision") or lowered.contains("draft approximation") or lowered.contains("current candidate")


static func _apply_recovered_campaign_battle_balance(land_id: String, location_number: int, dungeon_index: int, stage_number: int, waves: Array) -> Array:
	var wiki_override := _wiki_stage_override_for(land_id, location_number, dungeon_index, stage_number)
	if not _is_recovered_campaign_balance_candidate(land_id, location_number, dungeon_index, stage_number, wiki_override):
		return waves
	var anchor := _recovered_campaign_power_anchor(land_id, location_number, dungeon_index, stage_number)
	var max_wave_damage := _recovered_campaign_wave_damage_cap(land_id, location_number, dungeon_index, stage_number)
	var balanced_waves: Array = []
	for wave_index in waves.size():
		var wave_variant: Variant = waves[wave_index]
		if wave_variant is not Array:
			balanced_waves.append(wave_variant)
			continue
		var source_wave := wave_variant as Array
		var balanced_wave: Array = []
		var is_final_boss_wave := stage_number == BOSS_STAGE_NUMBER and wave_index == waves.size() - 1 and source_wave.size() == 1
		for enemy_variant in source_wave:
			if enemy_variant is not Dictionary:
				balanced_wave.append(enemy_variant)
				continue
			var enemy := (enemy_variant as Dictionary).duplicate(true)
			var hp_cap := _recovered_campaign_enemy_hp_cap(land_id, location_number, dungeon_index, stage_number, is_final_boss_wave, enemy)
			var damage_cap := _recovered_campaign_enemy_damage_cap(land_id, location_number, dungeon_index, stage_number, is_final_boss_wave, enemy)
			var original_hp := maxi(int(enemy.get("max_health", 0)), 1)
			var original_damage := maxi(int(enemy.get("damage", 0)), 0)
			var balanced_hp := mini(original_hp, hp_cap)
			if is_final_boss_wave:
				balanced_hp = maxi(balanced_hp, _recovered_campaign_boss_hp_floor(land_id, location_number, dungeon_index, stage_number))
			enemy["max_health"] = maxi(balanced_hp, 1)
			enemy["damage"] = mini(original_damage, damage_cap) if original_damage > 0 else 0
			enemy["recovered_campaign_source"] = RECOVERED_ENCOUNTER_SOURCE
			enemy["recovered_campaign_balance_source"] = RECOVERED_CAMPAIGN_BALANCE_SOURCE
			enemy["recovered_campaign_power_anchor"] = anchor
			enemy["recovered_campaign_hp_cap"] = hp_cap
			enemy["recovered_campaign_damage_cap"] = damage_cap
			if int(enemy.get("max_health", 0)) != original_hp:
				enemy["recovered_campaign_original_max_health"] = original_hp
			if int(enemy.get("damage", 0)) != original_damage:
				enemy["recovered_campaign_original_damage"] = original_damage
			balanced_wave.append(enemy)
		balanced_wave = _cap_wave_damage(balanced_wave, max_wave_damage, "recovered_campaign")
		balanced_waves.append(balanced_wave)
	return balanced_waves


static func _cap_wave_damage(wave: Array, max_wave_damage: int, source_prefix: String) -> Array:
	if max_wave_damage <= 0:
		return wave
	var wave_damage := _wave_damage_total(wave)
	if wave_damage <= max_wave_damage:
		return wave
	var damage_scale := float(max_wave_damage) / float(wave_damage)
	var balanced_wave: Array = []
	var running_wave_damage := 0
	for enemy_variant in wave:
		if enemy_variant is not Dictionary:
			balanced_wave.append(enemy_variant)
			continue
		var enemy := (enemy_variant as Dictionary).duplicate(true)
		var original_damage := maxi(int(enemy.get("damage", 0)), 0)
		if original_damage > 0:
			var adjusted_damage := maxi(int(round(float(original_damage) * damage_scale)), 1)
			var remaining_damage := maxi(max_wave_damage - running_wave_damage, 0)
			adjusted_damage = mini(adjusted_damage, remaining_damage)
			enemy["damage"] = adjusted_damage
			enemy["%s_wave_damage_cap" % source_prefix] = max_wave_damage
			enemy["%s_wave_damage_scale" % source_prefix] = damage_scale
		running_wave_damage += maxi(int(enemy.get("damage", 0)), 0)
		balanced_wave.append(enemy)
	return balanced_wave


static func _normal_forest_wave_damage_cap(dungeon_index: int, stage_number: int) -> int:
	var ramp_cap := 2500 + (maxi(dungeon_index, 0) * 260) + ((maxi(stage_number, 1) - 1) * 130)
	if stage_number == BOSS_STAGE_NUMBER:
		ramp_cap += 250
	var hard_cap := int(round(float(NORMAL_FOREST_STARTER_POWER_BASELINE) * NORMAL_FOREST_MAX_WAVE_BURST_RATIO))
	return clampi(ramp_cap, 2400, hard_cap)


static func _is_generated_campaign_balance_land(land_id: String) -> bool:
	return land_id == LAND_ID_LYSIS or land_id == LAND_ID_TRIALS


static func _uses_generated_campaign_balance(land_id: String, location_number: int) -> bool:
	if land_id == LAND_ID_BRIKEAZ:
		return location_number > 1
	return _is_generated_campaign_balance_land(land_id)


static func _generated_campaign_progress01(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> float:
	var location_count := maxi(get_locations_for_land(land_id).size(), 1)
	var dungeon_count := location_count * 6
	var safe_location := clampi(location_number, 1, location_count)
	var safe_dungeon := clampi(dungeon_index, 0, 5)
	var safe_stage := clampi(stage_number, 1, STAGES_PER_DUNGEON)
	var linear_stage := ((safe_location - 1) * 6 * STAGES_PER_DUNGEON) + (safe_dungeon * STAGES_PER_DUNGEON) + (safe_stage - 1)
	var max_stage := maxi((dungeon_count * STAGES_PER_DUNGEON) - 1, 1)
	return clampf(float(linear_stage) / float(max_stage), 0.0, 1.0)


static func _generated_campaign_power_anchor(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> int:
	var progress := _generated_campaign_progress01(land_id, location_number, dungeon_index, stage_number)
	match land_id:
		LAND_ID_BRIKEAZ:
			return int(round(lerpf(1800.0, 4200.0, progress)))
		LAND_ID_LYSIS:
			return int(round(lerpf(1400.0, 4600.0, progress)))
		LAND_ID_TRIALS:
			return int(round(lerpf(4400.0, 9000.0, progress)))
		_:
			return _recommended_party_power(land_id, location_number, dungeon_index, stage_number)


static func _recovered_campaign_power_anchor(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> int:
	var progress := _generated_campaign_progress01(land_id, location_number, dungeon_index, stage_number)
	match land_id:
		LAND_ID_BRIKEAZ:
			return int(round(lerpf(5200.0, 28500.0, progress)))
		LAND_ID_LYSIS:
			return int(round(lerpf(11800.0, 42000.0, progress)))
		LAND_ID_TRIALS:
			return int(round(lerpf(22000.0, 62000.0, progress)))
		_:
			return maxi(_recommended_party_power(land_id, location_number, dungeon_index, stage_number), 1200)


static func _generated_campaign_enemy_hp_cap(land_id: String, location_number: int, dungeon_index: int, stage_number: int, is_final_boss_wave: bool, enemy: Dictionary) -> int:
	var anchor := _generated_campaign_power_anchor(land_id, location_number, dungeon_index, stage_number)
	if is_final_boss_wave:
		var boss_multiplier := 5.5 if land_id == LAND_ID_LYSIS else 6.0
		return maxi(int(round(float(anchor) * boss_multiplier)), 1)
	var size := maxi(int(enemy.get("size", 1)), 1)
	var level := maxi(int(enemy.get("level", 1)), 1)
	var elite_multiplier := 2.15 if size >= 3 or level >= 3 else 1.35
	if stage_number >= 4:
		elite_multiplier += 0.12
	return maxi(int(round(float(anchor) * elite_multiplier)), 1)


static func _recovered_campaign_enemy_hp_cap(land_id: String, location_number: int, dungeon_index: int, stage_number: int, is_final_boss_wave: bool, enemy: Dictionary) -> int:
	var anchor := _recovered_campaign_power_anchor(land_id, location_number, dungeon_index, stage_number)
	if is_final_boss_wave:
		var boss_multiplier := 2.65 if land_id == LAND_ID_BRIKEAZ else (5.7 if land_id == LAND_ID_LYSIS else 6.1)
		return maxi(int(round(float(anchor) * boss_multiplier)), 1)
	var size := maxi(int(enemy.get("size", 1)), 1)
	var level := maxi(int(enemy.get("level", 1)), 1)
	var elite_multiplier := 1.55 if land_id == LAND_ID_BRIKEAZ and (size >= 3 or level >= 3) else (2.05 if size >= 3 or level >= 3 else 1.32)
	if stage_number >= 4:
		elite_multiplier += 0.12
	return maxi(int(round(float(anchor) * elite_multiplier)), 1)


static func _generated_campaign_boss_hp_floor(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> int:
	var anchor := _generated_campaign_power_anchor(land_id, location_number, dungeon_index, stage_number)
	var floor_multiplier := 3.2 if land_id == LAND_ID_LYSIS else 3.7
	return maxi(int(round(float(anchor) * floor_multiplier)), 1)


static func _recovered_campaign_boss_hp_floor(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> int:
	var anchor := _recovered_campaign_power_anchor(land_id, location_number, dungeon_index, stage_number)
	var floor_multiplier := 2.2 if land_id == LAND_ID_BRIKEAZ else (3.3 if land_id == LAND_ID_LYSIS else 3.7)
	return maxi(int(round(float(anchor) * floor_multiplier)), 1)


static func _generated_campaign_enemy_damage_cap(land_id: String, location_number: int, dungeon_index: int, stage_number: int, is_final_boss_wave: bool, enemy: Dictionary) -> int:
	var anchor := _generated_campaign_power_anchor(land_id, location_number, dungeon_index, stage_number)
	if is_final_boss_wave:
		return maxi(int(round(float(anchor) * (0.46 if land_id == LAND_ID_LYSIS else 0.50))), 1)
	var size := maxi(int(enemy.get("size", 1)), 1)
	var level := maxi(int(enemy.get("level", 1)), 1)
	var elite_multiplier := 0.30 if size >= 3 or level >= 3 else 0.18
	if stage_number >= 4:
		elite_multiplier += 0.04
	return maxi(int(round(float(anchor) * elite_multiplier)), 1)


static func _recovered_campaign_enemy_damage_cap(land_id: String, location_number: int, dungeon_index: int, stage_number: int, is_final_boss_wave: bool, enemy: Dictionary) -> int:
	var anchor := _recovered_campaign_power_anchor(land_id, location_number, dungeon_index, stage_number)
	if is_final_boss_wave:
		var boss_multiplier := 0.42 if land_id == LAND_ID_BRIKEAZ else (0.54 if land_id == LAND_ID_LYSIS else 0.56)
		return maxi(int(round(float(anchor) * boss_multiplier)), 1)
	var size := maxi(int(enemy.get("size", 1)), 1)
	var level := maxi(int(enemy.get("level", 1)), 1)
	var elite_multiplier := 0.24 if land_id == LAND_ID_BRIKEAZ and (size >= 3 or level >= 3) else (0.32 if size >= 3 or level >= 3 else 0.20)
	if stage_number >= 4:
		elite_multiplier += 0.04
	return maxi(int(round(float(anchor) * elite_multiplier)), 1)


static func _generated_campaign_wave_damage_cap(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> int:
	var anchor := _generated_campaign_power_anchor(land_id, location_number, dungeon_index, stage_number)
	var multiplier := 0.74 if land_id == LAND_ID_LYSIS else 0.90
	if stage_number == BOSS_STAGE_NUMBER:
		multiplier += 0.08
	return maxi(int(round(float(anchor) * multiplier)), 1)


static func _recovered_campaign_wave_damage_cap(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> int:
	var anchor := _recovered_campaign_power_anchor(land_id, location_number, dungeon_index, stage_number)
	var multiplier := 0.55 if land_id == LAND_ID_BRIKEAZ else (0.76 if land_id == LAND_ID_LYSIS else 0.82)
	if stage_number == BOSS_STAGE_NUMBER:
		multiplier += 0.06
	return maxi(int(round(float(anchor) * multiplier)), 1)


static func _wave_damage_total(wave: Array) -> int:
	var total := 0
	for enemy_variant in wave:
		if enemy_variant is Dictionary:
			total += maxi(int((enemy_variant as Dictionary).get("damage", 0)), 0)
	return total


static func _resized_stage_layouts_for_count(layouts_variant: Variant, land_id: String, location_number: int, dungeon_index: int, stage_number: int, wave_count: int) -> Array:
	var safe_wave_count := maxi(wave_count, 1)
	var layouts: Array = []
	if layouts_variant is Array:
		for layout_variant in layouts_variant:
			if layout_variant is Dictionary:
				layouts.append((layout_variant as Dictionary).duplicate(true))
	if layouts.is_empty():
		return _build_battle_stage_layouts(land_id, location_number, dungeon_index, stage_number, safe_wave_count)
	while layouts.size() < safe_wave_count:
		var last_layout: Variant = layouts[layouts.size() - 1]
		if last_layout is Dictionary:
			layouts.append((last_layout as Dictionary).duplicate(true))
		else:
			layouts.append({"beneficial_specials": [], "gimmicks": [], "refill_injection": {}})
	while layouts.size() > safe_wave_count:
		layouts.remove_at(layouts.size() - 1)
	return layouts


static func _resized_treasure_entries_for_count(treasure_entries_variant: Variant, wave_count: int) -> Array:
	var safe_wave_count := maxi(wave_count, 1)
	var existing_entries: Array = []
	if treasure_entries_variant is Array:
		for entry_variant in treasure_entries_variant:
			if entry_variant is Dictionary:
				existing_entries.append((entry_variant as Dictionary).duplicate(true))
			else:
				existing_entries.append({})
	var final_entry: Dictionary = {}
	if not existing_entries.is_empty() and existing_entries[existing_entries.size() - 1] is Dictionary:
		final_entry = (existing_entries[existing_entries.size() - 1] as Dictionary).duplicate(true)
	var resized_entries: Array = []
	for _index in range(safe_wave_count):
		resized_entries.append({})
	if not final_entry.is_empty():
		resized_entries[resized_entries.size() - 1] = final_entry
	return resized_entries


static func _apply_recovered_encounter_waves_to_config(config: Dictionary, land_id: String, location_number: int, dungeon_index: int, stage_number: int, recovered_waves: Array, wiki_override: Dictionary) -> Dictionary:
	var result := config.duplicate(true)
	if recovered_waves.is_empty():
		return result
	var scaled_waves := _build_recovered_stage_wave_payloads(land_id, location_number, dungeon_index, stage_number, recovered_waves)
	if scaled_waves.is_empty():
		return result
	scaled_waves = _apply_campaign_battle_balance(land_id, location_number, dungeon_index, stage_number, scaled_waves, false)
	result["stages"] = scaled_waves
	result["stage_layouts"] = _resized_stage_layouts_for_count(result.get("stage_layouts", []), land_id, location_number, dungeon_index, stage_number, scaled_waves.size())
	result["treasure_entries"] = _resized_treasure_entries_for_count(result.get("treasure_entries", []), scaled_waves.size())
	result["boss_stage_index"] = _boss_stage_index_for_stage(stage_number, scaled_waves.size())
	result["recommended_party_power"] = _recommended_party_power_for_waves(land_id, location_number, dungeon_index, stage_number, scaled_waves)

	var quest_info: Dictionary = {}
	if result.get("quest_info", {}) is Dictionary:
		quest_info = (result.get("quest_info", {}) as Dictionary).duplicate(true)
	var boss_id := _boss_id_from_recovered_waves(recovered_waves, int(quest_info.get("boss_id", _boss_for_dungeon(_theme_profile(land_id, location_number), dungeon_index))))
	quest_info["scene"] = scaled_waves.size()
	quest_info["boss_id"] = boss_id
	quest_info["encounter_source"] = RECOVERED_ENCOUNTER_SOURCE
	quest_info["encounter_text"] = str(wiki_override.get("encounters_text", ""))
	if _is_recovered_campaign_balance_candidate(land_id, location_number, dungeon_index, stage_number, wiki_override):
		quest_info["encounter_balance_source"] = RECOVERED_CAMPAIGN_BALANCE_SOURCE
	quest_info["recovered_source_page"] = str(wiki_override.get("source_page", ""))
	quest_info["recovered_source_url"] = str(wiki_override.get("source_url", ""))
	var treasure_entries := result.get("treasure_entries", []) as Array
	if not treasure_entries.is_empty() and treasure_entries[treasure_entries.size() - 1] is Dictionary:
		quest_info["reward"] = (treasure_entries[treasure_entries.size() - 1] as Dictionary).duplicate(true)
	result["quest_info"] = quest_info

	var progression: Dictionary = {}
	if result.get("progression", {}) is Dictionary:
		progression = (result.get("progression", {}) as Dictionary).duplicate(true)
	progression["encounter_source"] = RECOVERED_ENCOUNTER_SOURCE
	progression["encounter_text"] = str(wiki_override.get("encounters_text", ""))
	if _is_recovered_campaign_balance_candidate(land_id, location_number, dungeon_index, stage_number, wiki_override):
		progression["encounter_balance_source"] = RECOVERED_CAMPAIGN_BALANCE_SOURCE
	result["progression"] = progression

	var rewards: Dictionary = {}
	if result.get("rewards", {}) is Dictionary:
		rewards = (result.get("rewards", {}) as Dictionary).duplicate(true)
	rewards["encounter_source"] = RECOVERED_ENCOUNTER_SOURCE
	rewards["encounter_text"] = str(wiki_override.get("encounters_text", ""))
	if _is_recovered_campaign_balance_candidate(land_id, location_number, dungeon_index, stage_number, wiki_override):
		rewards["encounter_balance_source"] = RECOVERED_CAMPAIGN_BALANCE_SOURCE
	result["rewards"] = rewards
	return result


static func _apply_campaign_balance_to_config(config: Dictionary, land_id: String, location_number: int, dungeon_index: int, stage_number: int, allow_generated_balance: bool) -> Dictionary:
	var wiki_override := _wiki_stage_override_for(land_id, location_number, dungeon_index, stage_number)
	var uses_generated_balance := allow_generated_balance and _uses_generated_campaign_balance(land_id, location_number)
	var uses_recovered_balance := not allow_generated_balance and _is_recovered_campaign_balance_candidate(land_id, location_number, dungeon_index, stage_number, wiki_override)
	if not _is_normal_forest_stage(land_id, location_number) and not uses_generated_balance and not uses_recovered_balance:
		return config
	var stages_variant: Variant = config.get("stages", [])
	if stages_variant is not Array:
		return config
	var stages := stages_variant as Array
	if stages.is_empty():
		return config
	var result := config.duplicate(true)
	var balanced_waves := _apply_campaign_battle_balance(land_id, location_number, dungeon_index, stage_number, stages, allow_generated_balance)
	result["stages"] = balanced_waves
	result["recommended_party_power"] = _recommended_party_power_for_waves(land_id, location_number, dungeon_index, stage_number, balanced_waves)
	if uses_generated_balance or uses_recovered_balance:
		var source := GENERATED_CAMPAIGN_BALANCE_SOURCE if uses_generated_balance else RECOVERED_CAMPAIGN_BALANCE_SOURCE
		var encounter_source := GENERATED_CAMPAIGN_SOURCE if uses_generated_balance else RECOVERED_ENCOUNTER_SOURCE
		var quest_info: Dictionary = {}
		if result.get("quest_info", {}) is Dictionary:
			quest_info = (result.get("quest_info", {}) as Dictionary).duplicate(true)
		quest_info["encounter_source"] = encounter_source
		quest_info["encounter_balance_source"] = source
		result["quest_info"] = quest_info
		var progression: Dictionary = {}
		if result.get("progression", {}) is Dictionary:
			progression = (result.get("progression", {}) as Dictionary).duplicate(true)
		progression["encounter_source"] = encounter_source
		progression["encounter_balance_source"] = source
		result["progression"] = progression
		var rewards: Dictionary = {}
		if result.get("rewards", {}) is Dictionary:
			rewards = (result.get("rewards", {}) as Dictionary).duplicate(true)
		rewards["encounter_source"] = encounter_source
		rewards["encounter_balance_source"] = source
		result["rewards"] = rewards
	return result


static func _land_difficulty_base(land_id: String) -> float:
	match land_id:
		LAND_ID_LYSIS:
			return 12.5
		LAND_ID_TRIALS:
			return 26.0
		_:
			return 0.0


static func _land_account_level_base(land_id: String) -> int:
	match land_id:
		LAND_ID_LYSIS:
			return 29
		LAND_ID_TRIALS:
			return 57
		_:
			return 1


static func _difficulty_score(land_id: String, location_number: int, dungeon_index: int, stage_number: int, wave_index: int, enemy_slot: int, is_boss: bool) -> float:
	var score := _land_difficulty_base(land_id)
	score += float(max(location_number - 1, 0)) * 1.42
	score += float(max(dungeon_index, 0)) * 0.68
	score += float(max(stage_number - 1, 0)) * 0.55
	score += float(max(wave_index, 0)) * 0.26
	score += float(max(enemy_slot, 0)) * 0.1
	if is_boss:
		score += 2.05
	return score


static func _campaign_sub_area_index(land_id: String, location_number: int, dungeon_index: int) -> int:
	var index := 0
	for land_variant in LANDS:
		if land_variant is not Dictionary:
			continue
		var land := land_variant as Dictionary
		var current_land_id := str(land.get("id", ""))
		var locations: Array = land.get("locations", []) if land.get("locations", []) is Array else []
		if current_land_id == land_id:
			for location_variant in locations:
				if location_variant is not Dictionary:
					continue
				var location := location_variant as Dictionary
				var current_location_number := int(location.get("number", 0))
				var dungeons: Array = location.get("dungeons", []) if location.get("dungeons", []) is Array else []
				if current_location_number == location_number:
					return index + clampi(dungeon_index, 0, max(dungeons.size() - 1, 0))
				index += dungeons.size()
			return index
		for location_variant in locations:
			if location_variant is Dictionary:
				var location := location_variant as Dictionary
				var dungeons: Array = location.get("dungeons", []) if location.get("dungeons", []) is Array else []
				index += dungeons.size()
	return index


static func _land_hp_multiplier(land_id: String) -> float:
	match land_id:
		LAND_ID_LYSIS:
			return 1.10
		LAND_ID_TRIALS:
			return 1.25
		_:
			return 1.0


static func _land_damage_multiplier(land_id: String) -> float:
	match land_id:
		LAND_ID_LYSIS:
			return 1.08
		LAND_ID_TRIALS:
			return 1.18
		_:
			return 1.0


static func _enemy_difficulty_multipliers(land_id: String, location_number: int, dungeon_index: int, stage_number: int, wave_index: int, wave_count: int, is_boss: bool) -> Dictionary:
	var sub_area_index := _campaign_sub_area_index(land_id, location_number, dungeon_index)
	var stage_progress := 0.0
	if STAGES_PER_DUNGEON > 1:
		stage_progress = clampf(float(clampi(stage_number, 1, STAGES_PER_DUNGEON) - 1) / float(STAGES_PER_DUNGEON - 1), 0.0, 1.0)
	var safe_wave_count := maxi(maxi(wave_count, _wave_count_for_stage(stage_number)), 1)
	var wave_progress := 0.0
	if safe_wave_count > 1:
		wave_progress = clampf(float(maxi(wave_index, 0)) / float(safe_wave_count - 1), 0.0, 1.0)
	var hp_multiplier := _land_hp_multiplier(land_id) * (
		1.0
		+ float(sub_area_index) * 0.006
		+ stage_progress * 0.15
		+ wave_progress * 0.04
		+ (0.18 if is_boss else 0.0)
	)
	var damage_multiplier := _land_damage_multiplier(land_id) * (
		1.0
		+ float(sub_area_index) * 0.0045
		+ stage_progress * 0.10
		+ wave_progress * 0.03
		+ (0.10 if is_boss else 0.0)
	)
	return {
		"sub_area_index": sub_area_index,
		"stage_progress": stage_progress,
		"wave_progress": wave_progress,
		"hp": maxf(hp_multiplier, 1.0),
		"damage": maxf(damage_multiplier, 1.0),
	}


static func _scaled_enemy_entry(monster_id: int, land_id: String, location_number: int, dungeon_index: int, stage_number: int, wave_index: int, enemy_slot: int, is_boss: bool, wave_count: int = -1) -> Dictionary:
	var catalog = _monster_catalog()
	var base_enemy: Dictionary = catalog.build_battle_enemy(monster_id)
	if base_enemy.is_empty():
		return {"monster_id": monster_id}

	var raw_health := maxi(int(base_enemy.get("raw_health", base_enemy.get("max_health", 1))), 1)
	var raw_damage := maxi(int(base_enemy.get("raw_damage", base_enemy.get("damage", 0))), 0)
	var turn_value := maxi(int(base_enemy.get("timer", base_enemy.get("turns_speed", 2))), 1)
	var difficulty := _enemy_difficulty_multipliers(land_id, location_number, dungeon_index, stage_number, wave_index, wave_count, is_boss)
	var hp_multiplier := float(difficulty.get("hp", 1.0))
	var damage_multiplier := float(difficulty.get("damage", 1.0))
	var scaled_health := maxi(int(round(float(raw_health) * hp_multiplier)), raw_health)
	var scaled_damage := maxi(int(round(float(raw_damage) * damage_multiplier)), raw_damage)
	var intro_quote := String(base_enemy.get("intro_quote", "")).strip_edges()
	var intro_quotes := _normalized_intro_quote_list(base_enemy.get("intro_quotes", []), intro_quote)
	return {
		"monster_id": monster_id,
		"name": String(base_enemy.get("name", "Enemy")),
		"level": maxi(int(base_enemy.get("level", 1)), 1),
		"size": maxi(int(base_enemy.get("size", 1)), 1),
		"weakness": maxi(int(base_enemy.get("weakness", 0)), 0),
		"ability": String(base_enemy.get("ability", "")),
		"raw_damage": raw_damage,
		"raw_health": raw_health,
		"damage": scaled_damage,
		"max_health": scaled_health,
		"difficulty_score": _difficulty_score(land_id, location_number, dungeon_index, stage_number, wave_index, enemy_slot, is_boss),
		"difficulty_sub_area_index": int(difficulty.get("sub_area_index", 0)),
		"difficulty_hp_multiplier": hp_multiplier,
		"difficulty_damage_multiplier": damage_multiplier,
		"timer": turn_value,
		"timer_reset": turn_value,
		"texture_path": String(base_enemy.get("texture_path", "")),
		"intro_quote": intro_quote,
		"intro_quotes": intro_quotes,
		"defeat_quote": String(base_enemy.get("defeat_quote", "")),
		"attack_animation_id": maxi(int(base_enemy.get("attack_animation_id", 1)), 1),
		"aType": String(base_enemy.get("category", "")),
	}


static func _monster_catalog():
	if _monster_catalog_cache == null:
		_monster_catalog_cache = MonsterCatalogScript.new()
	return _monster_catalog_cache


static func _normalized_intro_quote_list(value: Variant, single_quote: String = "") -> Array[String]:
	var result: Array[String] = []
	if value is Array:
		for item: Variant in value:
			var text := String(item).strip_edges()
			if text != "" and not result.has(text):
				result.append(text)
	else:
		var text := String(value).strip_edges()
		if text != "":
			result.append(text)
	var fallback := single_quote.strip_edges()
	if fallback != "" and not result.has(fallback):
		result.insert(0, fallback)
	return result


static func _wave_count_for_stage(stage_number: int) -> int:
	return 2 + int(stage_number >= 2) + int(stage_number >= 4) + int(stage_number >= BOSS_STAGE_NUMBER)


static func _stage_recommended_party_power(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> int:
	var wiki_override := _wiki_stage_override_for(land_id, location_number, dungeon_index, stage_number)
	var uses_recovered_balance := _is_recovered_campaign_balance_candidate(land_id, location_number, dungeon_index, stage_number, wiki_override)
	if not _is_normal_forest_stage(land_id, location_number) and not _uses_generated_campaign_balance(land_id, location_number) and not uses_recovered_balance:
		return _recommended_party_power(land_id, location_number, dungeon_index, stage_number)
	var recovered_waves := _recovered_encounter_waves_from_override(wiki_override)
	var waves: Array = []
	if not recovered_waves.is_empty():
		waves = _build_recovered_stage_wave_payloads(land_id, location_number, dungeon_index, stage_number, recovered_waves)
	else:
		var profile := _theme_profile(land_id, location_number)
		var source_waves := _build_battle_waves(profile, dungeon_index, stage_number)
		for wave_index in source_waves.size():
			var monster_ids: Array = []
			for entry in source_waves[wave_index]:
				if entry is Dictionary:
					monster_ids.append(int(entry.get("monster_id", -1)))
			waves.append(_build_stage_wave_payload_for_wave(land_id, location_number, dungeon_index, stage_number, wave_index, monster_ids, source_waves.size()))
	waves = _apply_campaign_battle_balance(land_id, location_number, dungeon_index, stage_number, waves, recovered_waves.is_empty())
	return _recommended_party_power_for_waves(land_id, location_number, dungeon_index, stage_number, waves)


static func _recommended_party_power_for_waves(land_id: String, location_number: int, dungeon_index: int, stage_number: int, waves: Array) -> int:
	var uses_recovered_balance := _is_recovered_campaign_balance_candidate(land_id, location_number, dungeon_index, stage_number)
	if not _is_normal_forest_stage(land_id, location_number) and not _uses_generated_campaign_balance(land_id, location_number) and not uses_recovered_balance:
		return _recommended_party_power(land_id, location_number, dungeon_index, stage_number)
	var max_wave_damage := 0
	var max_wave_hp := 0
	var max_enemy_hp := 0
	for wave_variant in waves:
		if wave_variant is not Array:
			continue
		var wave := wave_variant as Array
		var wave_damage := 0
		var wave_hp := 0
		for enemy_variant in wave:
			if enemy_variant is not Dictionary:
				continue
			var enemy := enemy_variant as Dictionary
			var enemy_hp := maxi(int(enemy.get("max_health", 0)), 0)
			wave_damage += maxi(int(enemy.get("damage", 0)), 0)
			wave_hp += enemy_hp
			max_enemy_hp = maxi(max_enemy_hp, enemy_hp)
		max_wave_damage = maxi(max_wave_damage, wave_damage)
		max_wave_hp = maxi(max_wave_hp, wave_hp)
	if uses_recovered_balance:
		var anchor := _recovered_campaign_power_anchor(land_id, location_number, dungeon_index, stage_number)
		var recovered_pressure_power := int(round((float(max_wave_damage) * 0.82) + (float(max_enemy_hp) * 0.16) + (float(max_wave_hp) * 0.045)))
		var floor_multiplier := 1.02 + float(clampi(stage_number, 1, STAGES_PER_DUNGEON) - 1) * 0.07
		var ceiling_multiplier := floor_multiplier + 0.16
		if stage_number == BOSS_STAGE_NUMBER:
			floor_multiplier = 1.42
			ceiling_multiplier = 1.68
		var recovered_ramp_floor := maxi(int(round(float(anchor) * floor_multiplier)), 1)
		var recovered_ramp_ceiling := maxi(int(round(float(anchor) * ceiling_multiplier)), recovered_ramp_floor)
		return clampi(maxi(recovered_pressure_power, recovered_ramp_floor), recovered_ramp_floor, recovered_ramp_ceiling)
	if _uses_generated_campaign_balance(land_id, location_number):
		var anchor := _generated_campaign_power_anchor(land_id, location_number, dungeon_index, stage_number)
		var generated_pressure_power := int(round((float(max_wave_damage) * 0.72) + (float(max_enemy_hp) * 0.14) + (float(max_wave_hp) * 0.035)))
		var floor_multiplier := 0.96 + float(clampi(stage_number, 1, STAGES_PER_DUNGEON) - 1) * 0.08
		var ceiling_multiplier := floor_multiplier + 0.08
		if stage_number == BOSS_STAGE_NUMBER:
			floor_multiplier = 1.48
			ceiling_multiplier = 1.68
		var generated_ramp_floor := maxi(int(round(float(anchor) * floor_multiplier)), 1)
		var generated_ramp_ceiling := maxi(int(round(float(anchor) * ceiling_multiplier)), generated_ramp_floor)
		return clampi(maxi(generated_pressure_power, generated_ramp_floor), generated_ramp_floor, generated_ramp_ceiling)
	var pressure_power := int(round((float(max_wave_damage) * 0.78) + (float(max_enemy_hp) * 0.18) + (float(max_wave_hp) * 0.05)))
	var ramp_floor := NORMAL_FOREST_RECOMMENDED_MIN + (maxi(dungeon_index, 0) * 650) + ((maxi(stage_number, 1) - 1) * 120)
	if stage_number == BOSS_STAGE_NUMBER:
		ramp_floor += 150
	return clampi(maxi(pressure_power, ramp_floor), NORMAL_FOREST_RECOMMENDED_MIN, NORMAL_FOREST_RECOMMENDED_MAX)


static func _recommended_party_power(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> int:
	var land_bonus := 0
	match land_id:
		LAND_ID_LYSIS:
			land_bonus = 180
		LAND_ID_TRIALS:
			land_bonus = 360
	var base_power := 160 + land_bonus + ((location_number - 1) * 36) + (dungeon_index * 22) + ((stage_number - 1) * 28)
	var wave_count := _wave_count_for_stage(stage_number)
	var final_wave_index := maxi(wave_count - 1, 0)
	var is_boss := stage_number == BOSS_STAGE_NUMBER
	var difficulty := _enemy_difficulty_multipliers(land_id, location_number, dungeon_index, stage_number, final_wave_index, wave_count, is_boss)
	var combined_multiplier := (float(difficulty.get("hp", 1.0)) + float(difficulty.get("damage", 1.0))) * 0.5
	return maxi(int(round(float(base_power) * combined_multiplier)), base_power)


static func _repeatable_reward_data(land_id: String, location_number: int, dungeon_index: int) -> Dictionary:
	return {
		"type": "repeatable",
		"gold": _gold_reward(land_id, location_number, dungeon_index),
		"exp": _exp_reward(land_id, location_number, dungeon_index),
		"note": "Preview rows and granted rewards are separate in the client; exact winning drops still appear to be server-authoritative.",
	}


static func _clear_bonus_data(land_id: String, location_number: int, dungeon_index: int) -> Dictionary:
	return EconomyBalanceScript.quest_first_clear_reward(land_id, location_number, dungeon_index)


static func _perfect_bonus_data(land_id: String, location_number: int, dungeon_index: int) -> Dictionary:
	return EconomyBalanceScript.quest_perfect_clear_reward(land_id, location_number, dungeon_index)


static func _reward_bonus_summary(prefix: String, reward_data: Dictionary) -> String:
	if reward_data.is_empty():
		return "%s bonus: unresolved." % prefix
	var label := str(reward_data.get("label", "Reward"))
	var value := int(reward_data.get("value", 0))
	var summary := "%s bonus: %s" % [prefix, label]
	if value > 0:
		summary += " x%d" % value
	if _safe_bool(reward_data.get("best_fit", false)):
		summary += " (best-fit local tuning from separate clear/perfect bonus rules)."
	return summary


static func _quest_reward_flow_note() -> String:
	return "OG quest rewards split into three channels: a server-authored preview TYPE/NUM list, a server-authored clear reward payload applied through getRewards/getReward, and separate clear/perfect bonus records from QuestLocationReward."


static func _stage_card_reward_profile(land_id: String, location_number: int, stage_number: int) -> Dictionary:
	var repeat_drop_chance := 0.35
	var repeat_rarity_weights := {"N": 72.0, "HN": 22.0, "R": 6.0}
	var discovery_rarity_weights := {"N": 60.0, "HN": 27.0, "R": 11.0, "SR": 2.0}
	if land_id == LAND_ID_TRIALS or (land_id == LAND_ID_LYSIS and location_number >= 8):
		repeat_drop_chance = 0.55
		repeat_rarity_weights = {"N": 44.0, "HN": 30.0, "R": 22.0, "SR": 4.0}
		discovery_rarity_weights = {"N": 35.0, "HN": 30.0, "R": 28.0, "SR": 7.0}
	elif land_id == LAND_ID_LYSIS or location_number >= 7:
		repeat_drop_chance = 0.45
		repeat_rarity_weights = {"N": 58.0, "HN": 27.0, "R": 13.0, "SR": 2.0}
		discovery_rarity_weights = {"N": 48.0, "HN": 28.0, "R": 20.0, "SR": 4.0}
	if stage_number >= BOSS_STAGE_NUMBER:
		repeat_drop_chance = minf(repeat_drop_chance + 0.10, 0.65)
	return {
		"repeat_card_drop_chance": repeat_drop_chance,
		"repeat_rarity_weights": repeat_rarity_weights,
		"discovery_rarity_weights": discovery_rarity_weights,
	}


static func _weighted_rarity_labels(weights: Dictionary) -> Array:
	var labels: Array = []
	for rarity_label in ["N", "HN", "R", "SR", "UR", "SS", "SSR", "LEGEND"]:
		if maxf(float(weights.get(rarity_label, 0.0)), 0.0) > 0.0:
			labels.append(rarity_label)
	return labels


static func _stage_family_count_for_reward_pool(land_id: String, location_number: int, stage_number: int) -> int:
	var count := 6 + int(location_number >= 3) + int(location_number >= 6) + int(stage_number >= 4)
	if land_id == LAND_ID_LYSIS:
		count += 2
	elif land_id == LAND_ID_TRIALS:
		count += 4
	return clampi(count, 6, 14)


static func _possible_card_drop_label(drop_chance: float) -> String:
	var chance_percent := int(round(clampf(drop_chance, 0.0, 1.0) * 100.0))
	return "Possible Card Drop (%d%%)" % chance_percent


static func _possible_reward_drop_label(label: String, drop_chance: float) -> String:
	var chance_percent := int(round(clampf(drop_chance, 0.0, 1.0) * 100.0))
	return "Possible %s (%d%%)" % [label, chance_percent]


static func _build_repeatable_reward_rows(land_id: String, location_number: int, dungeon_index: int, stage_number: int = BOSS_STAGE_NUMBER) -> Array:
	var rows: Array = []
	var profile := _theme_profile(land_id, location_number)
	var class_id := _class_id_for_profile(profile)
	var stage_tier := maxi(stage_number, 1)
	var card_reward_profile := _stage_card_reward_profile(land_id, location_number, stage_tier)
	var repeat_rarity_weights: Dictionary = _as_dictionary(card_reward_profile.get("repeat_rarity_weights", {})).duplicate(true)
	var land_gold_bonus := 0
	match land_id:
		LAND_ID_LYSIS:
			land_gold_bonus = 120
		LAND_ID_TRIALS:
			land_gold_bonus = 240
	if not _is_normal_forest_stage(land_id, location_number):
		rows.append({
			"source": "repeatable",
			"grant_kind": "profile_counter",
			"profile_key": "gold",
			"reward_type": "gold",
			"preview_type_id": 3,
			"label": "Gold",
			"amount": 120 + land_gold_bonus + (location_number * 36) + (dungeon_index * 24) + (stage_tier * 32),
			"server_authoritative": false,
			"best_fit": true,
		})

	var min_grade := 1
	var max_grade := 2 + int(location_number >= 6) + int(stage_tier >= 4)
	match land_id:
		LAND_ID_LYSIS:
			min_grade = 2
			max_grade = 3 + int(location_number >= 8) + int(stage_tier >= 4)
		LAND_ID_TRIALS:
			min_grade = 3
			max_grade = 4 + int(location_number >= 4) + int(stage_tier >= 4)
	if stage_tier >= 2:
		rows.append({
			"source": "repeatable",
			"grant_kind": "random_equipment",
			"class_id": class_id,
			"min_grade": min_grade,
			"max_grade": clampi(max_grade, min_grade, 5),
			"preview_type_id": 13,
			"label": "Equipment Drop",
			"amount": 1,
			"server_authoritative": false,
			"best_fit": true,
		})

	if stage_tier >= 3 and (land_id != LAND_ID_BRIKEAZ or location_number >= 5):
		rows.append({
			"source": "repeatable",
			"grant_kind": "profile_counter",
			"profile_key": "wine",
			"reward_type": "wine",
			"preview_type_id": 6,
			"label": "Wine",
			"amount": 1 + int(location_number >= 9 and land_id != LAND_ID_BRIKEAZ),
			"server_authoritative": false,
			"best_fit": true,
		})

	if stage_tier >= BOSS_STAGE_NUMBER:
		rows.append(_boss_consumable_reward_row(land_id, location_number, dungeon_index, stage_tier))

	if not repeat_rarity_weights.is_empty():
		var repeat_card_drop_chance := float(card_reward_profile.get("repeat_card_drop_chance", 0.0))
		var card_policy_id := "quest_boss_boosted" if stage_tier >= BOSS_STAGE_NUMBER else "quest_repeat_stage_family"
		rows.append({
			"source": "repeatable",
			"grant_kind": "random_card",
			"card_drop_policy_id": card_policy_id,
			"preview_type_id": 12,
			"label": _possible_card_drop_label(repeat_card_drop_chance),
			"amount": 1,
			"card_drop_chance": repeat_card_drop_chance,
			"rarity_weights": repeat_rarity_weights.duplicate(true),
			"rarities": _weighted_rarity_labels(repeat_rarity_weights),
			"stage_family_anchor_ids": profile.get("boss_family", []).duplicate(true) if profile.get("boss_family", []) is Array else [],
			"stage_family_count": _stage_family_count_for_reward_pool(land_id, location_number, stage_tier),
			"stage_family_seed": "%s:%d:%d:%d:repeat" % [land_id, location_number, dungeon_index, stage_tier],
			"server_authoritative": false,
			"best_fit": true,
		})
	return rows


static func _boss_consumable_reward_row(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> Dictionary:
	var drop_chance := 0.03 + (0.01 * int(location_number >= 5)) + (0.01 * int(location_number >= 9))
	if land_id == LAND_ID_LYSIS:
		drop_chance += 0.01
	elif land_id == LAND_ID_TRIALS:
		drop_chance += 0.02
	drop_chance = clampf(drop_chance, 0.03, 0.06)
	return {
		"source": "repeatable",
		"grant_kind": "weighted_reward",
		"preview_type_id": 6,
		"label": _possible_reward_drop_label("Battle Item", drop_chance),
		"amount": 1,
		"drop_chance": drop_chance,
		"reward_entries": _boss_consumable_reward_entries(land_id, location_number, dungeon_index, stage_number),
		"icon_frame_set": "item_icon",
		"icon_frame_name": "rewardicon_wine.png",
		"server_authoritative": false,
		"best_fit": true,
	}


static func _boss_consumable_reward_entries(land_id: String, location_number: int, _dungeon_index: int, _stage_number: int) -> Array:
	if land_id == LAND_ID_TRIALS or location_number >= 9:
		return [
			_weighted_profile_reward(45, "item_emergency_portion", "Emergency Portion", "repeatable_boss_consumable"),
			_weighted_profile_reward(30, "item_increase_turn", "Increase Turn", "repeatable_boss_consumable"),
			_weighted_profile_reward(25, "item_skill_block", "Skill Block", "repeatable_boss_consumable"),
		]
	if land_id == LAND_ID_LYSIS or location_number >= 5:
		return [
			_weighted_profile_reward(60, "item_emergency_portion", "Emergency Portion", "repeatable_boss_consumable"),
			_weighted_profile_reward(40, "item_increase_turn", "Increase Turn", "repeatable_boss_consumable"),
		]
	return [
		_weighted_profile_reward(100, "item_emergency_portion", "Emergency Portion", "repeatable_boss_consumable"),
	]


static func _build_stage_reward_discovery_slots(land_id: String, location_number: int, _dungeon_index: int, stage_number: int, profile: Dictionary) -> Array:
	var stage_tier: int = maxi(stage_number, 1)
	var class_id: int = _class_id_for_profile(profile)
	var min_grade: int = 1
	var max_grade: int = 2 + int(location_number >= 6) + int(stage_tier >= 4)
	match land_id:
		LAND_ID_LYSIS:
			min_grade = 2
			max_grade = 3 + int(location_number >= 8) + int(stage_tier >= 4)
		LAND_ID_TRIALS:
			min_grade = 3
			max_grade = 4 + int(location_number >= 4) + int(stage_tier >= 4)
	var card_reward_profile := _stage_card_reward_profile(land_id, location_number, stage_tier)
	var discovery_rarity_weights: Dictionary = _as_dictionary(card_reward_profile.get("discovery_rarity_weights", {})).duplicate(true)
	var card_rarities: Array = _weighted_rarity_labels(discovery_rarity_weights)
	return [
		_stage_reward_slot("card", "Card", "card", {
			"source": "stage_discovery",
			"grant_kind": "random_card",
			"card_drop_policy_id": "quest_stage_discovery",
			"preview_type_id": 12,
			"label": "Card Drop",
			"amount": 1,
			"rarity_weights": discovery_rarity_weights.duplicate(true),
			"rarities": card_rarities.duplicate(true),
			"stage_family_anchor_ids": profile.get("boss_family", []).duplicate(true) if profile.get("boss_family", []) is Array else [],
			"stage_family_count": _stage_family_count_for_reward_pool(land_id, location_number, stage_tier) + 2,
			"stage_family_seed": "%s:%d:%d:discovery" % [land_id, location_number, stage_tier],
			"icon_frame_set": "quest",
			"icon_frame_name": "icon_reward_card.png",
			"server_authoritative": false,
			"best_fit": true,
		}),
		_stage_reward_slot("item", "Item", "item", _stage_reward_item_row(land_id, location_number, stage_tier)),
		_stage_reward_slot("equipment", "Equipment", "equipment", {
			"source": "stage_discovery",
			"grant_kind": "random_equipment",
			"class_id": class_id,
			"min_grade": min_grade,
			"max_grade": clampi(max_grade, min_grade, 5),
			"preview_type_id": 13,
			"label": "Equipment Drop",
			"amount": 1,
			"icon_frame_set": "item_icon",
			"icon_frame_name": "rewardicon_randombox.png",
			"server_authoritative": false,
			"best_fit": true,
		}),
		_stage_reward_slot("rare_bonus", "Rare", "rare_bonus", _stage_reward_bonus_row(land_id, location_number, stage_tier)),
	]


static func _stage_reward_slot(slot_id: String, label: String, kind: String, reward_row: Dictionary) -> Dictionary:
	var row: Dictionary = reward_row.duplicate(true)
	row["source"] = "stage_discovery"
	row["stage_reward_slot_id"] = slot_id
	row["stage_reward_slot_label"] = label
	row["stage_reward_kind"] = kind
	return {
		"slot_id": slot_id,
		"label": label,
		"kind": kind,
		"reward_row": row,
		"icon_frame_set": str(row.get("icon_frame_set", "")),
		"icon_frame_name": str(row.get("icon_frame_name", "")),
	}


static func _stage_reward_item_row(land_id: String, location_number: int, stage_number: int) -> Dictionary:
	var profile_key := "wine"
	var label := "Wine"
	var icon_frame_name := "rewardicon_wine.png"
	if land_id == LAND_ID_TRIALS:
		profile_key = "hell_wine"
		label = "Hell Wine"
		icon_frame_name = "rewardicon_hellwine.png"
	elif land_id == LAND_ID_LYSIS:
		profile_key = "battle_wine"
		label = "Battle Wine"
		icon_frame_name = "rewardicon_battlewine.png"
	elif location_number >= 7 or stage_number >= 4:
		profile_key = "item_ticket"
		label = "Item Ticket"
		icon_frame_name = "rewardicon_ticket_equip.png"
	return {
		"source": "stage_discovery",
		"grant_kind": "profile_counter",
		"profile_key": profile_key,
		"reward_type": profile_key,
		"preview_type_id": 6,
		"label": label,
		"amount": 1 + int(profile_key == "wine" and location_number >= 10),
		"icon_frame_set": "item_icon",
		"icon_frame_name": icon_frame_name,
		"server_authoritative": false,
		"best_fit": true,
	}


static func _stage_reward_bonus_row(land_id: String, location_number: int, stage_number: int) -> Dictionary:
	var super_box_lane := land_id != LAND_ID_BRIKEAZ or location_number >= 8 or stage_number >= BOSS_STAGE_NUMBER
	var icon_frame_name := "rewardicon_superrandombox.png" if super_box_lane else "rewardicon_randombox.png"
	return {
		"source": "stage_discovery",
		"grant_kind": "weighted_reward",
		"preview_type_id": 13,
		"label": "Rare Reward",
		"amount": 1,
		"reward_entries": _stage_reward_bonus_entries(land_id, location_number, stage_number, super_box_lane),
		"icon_frame_set": "item_icon",
		"icon_frame_name": icon_frame_name,
		"server_authoritative": false,
		"best_fit": true,
	}


static func _stage_reward_bonus_entries(land_id: String, location_number: int, stage_number: int, super_box_lane: bool) -> Array:
	var key_profile := _stage_super_random_key_profile_key(land_id, location_number, stage_number)
	var key_label := "Super Random Key %d" % int(key_profile.get_slice("_", 3))
	if super_box_lane:
		return [
			_weighted_profile_reward(45, "super_random_box", "Super Random Box", "stage_discovery_rare_bonus"),
			_weighted_profile_reward(35, key_profile, key_label, "stage_discovery_rare_bonus"),
			_weighted_profile_reward(20, "item_ticket", "Item Ticket", "stage_discovery_rare_bonus"),
		]
	return [
		_weighted_profile_reward(65, "random_box", "Random Box", "stage_discovery_rare_bonus"),
		_weighted_profile_reward(20, "item_ticket", "Item Ticket", "stage_discovery_rare_bonus"),
		_weighted_profile_reward(15, key_profile, key_label, "stage_discovery_rare_bonus"),
	]


static func _stage_super_random_key_profile_key(land_id: String, location_number: int, stage_number: int) -> String:
	var land_offset := 0
	if land_id == LAND_ID_LYSIS:
		land_offset = 2
	elif land_id == LAND_ID_TRIALS:
		land_offset = 4
	var index := ((maxi(location_number, 1) + maxi(stage_number, 1) + land_offset - 1) % 6) + 1
	return "super_random_key_%d" % index


static func _weighted_profile_reward(weight: float, profile_key: String, label: String, source: String) -> Dictionary:
	return {
		"weight": weight,
		"reward_rows": [{
			"source": source,
			"grant_kind": "profile_counter",
			"profile_key": profile_key,
			"reward_type": profile_key,
			"preview_type_id": 13,
			"label": label,
			"amount": 1,
			"server_authoritative": false,
			"best_fit": true,
		}],
	}


static func _build_bonus_reward_rows(reward_data: Dictionary, source: String) -> Array:
	if reward_data.is_empty():
		return []
	var amount: int = max(int(reward_data.get("value", 0)), 0)
	if amount <= 0:
		return []
	var reward_type: String = str(reward_data.get("type", ""))
	var preview_type_id: int = _preview_type_id_for_reward_type(reward_type)
	var profile_key: String = _profile_key_for_reward_type(reward_type)
	return [{
		"source": source,
		"grant_kind": "profile_counter" if not profile_key.is_empty() else "untracked",
		"profile_key": profile_key,
		"reward_type": reward_type,
		"preview_type_id": preview_type_id,
		"label": str(reward_data.get("label", "Reward")),
		"amount": amount,
		"server_authoritative": false,
		"best_fit": _safe_bool(reward_data.get("best_fit", false)),
	}]


static func _legend_stone_id_for_stage(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> int:
	if dungeon_index != LEGEND_STONE_MILESTONE_DUNGEON_INDEX or stage_number != BOSS_STAGE_NUMBER:
		return 0
	match land_id:
		LAND_ID_BRIKEAZ:
			match location_number:
				3:
					return 1
				6:
					return 2
				9:
					return 3
				13:
					return 4
		LAND_ID_LYSIS:
			match location_number:
				3:
					return 5
				6:
					return 6
				9:
					return 7
				13:
					return 8
		LAND_ID_TRIALS:
			match location_number:
				2:
					return 9
				3:
					return 10
				4:
					return 11
				5:
					return 12
	return 0


static func _legend_stone_frame_name(stone_id: int) -> String:
	return "stone_%d.png" % clampi(stone_id - 1, 0, 11)


static func _legend_stone_source_hint(stone_id: int) -> String:
	return str(LEGEND_STONE_SOURCE_HINTS.get(stone_id, "Found by clearing a Spirit Stone boss."))


static func _legend_stone_milestone_reward_row(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> Dictionary:
	var stone_id := _legend_stone_id_for_stage(land_id, location_number, dungeon_index, stage_number)
	if stone_id <= 0:
		return {}
	return {
		"source": "quest_milestone_boss",
		"grant_kind": "legend_stone",
		"stone_id": stone_id,
		"legend_stone_id": stone_id,
		"reward_type": "legend_stone",
		"preview_type_id": 30,
		"label": "Spirit Stone %d" % stone_id,
		"amount": 1,
		"unique": true,
		"icon_frame_set": "stone",
		"icon_frame_name": _legend_stone_frame_name(stone_id),
		"source_hint": _legend_stone_source_hint(stone_id),
		"server_authoritative": false,
		"best_fit": true,
	}


static func _build_clear_bonus_reward_rows(land_id: String, location_number: int, dungeon_index: int, stage_number: int = BOSS_STAGE_NUMBER) -> Array:
	var rows := _build_bonus_reward_rows(_clear_bonus_data(land_id, location_number, dungeon_index), "clear_bonus")
	var emblem_shard_row := _emblem_shard_reward_row(land_id, location_number, dungeon_index, stage_number)
	if not emblem_shard_row.is_empty():
		rows.append(emblem_shard_row)
	var milestone_row := _legend_stone_milestone_reward_row(land_id, location_number, dungeon_index, stage_number)
	if not milestone_row.is_empty():
		rows.append(milestone_row)
	return rows


static func _build_stage_treasure_entries(
	land_id: String,
	location_number: int,
	dungeon_index: int,
	stage_number: int,
	battle_stage_count: int,
	repeatable_reward_rows: Array
) -> Array:
	var entries: Array = []
	for _index in range(maxi(battle_stage_count, 0)):
		entries.append({})
	if entries.is_empty():
		return entries
	var treasure_entry := _build_stage_treasure_entry(
		land_id,
		location_number,
		dungeon_index,
		stage_number,
		repeatable_reward_rows
	)
	if treasure_entry.is_empty():
		return entries
	entries[entries.size() - 1] = treasure_entry
	return entries


static func _build_stage_treasure_entry(
	land_id: String,
	location_number: int,
	dungeon_index: int,
	stage_number: int,
	repeatable_reward_rows: Array
) -> Dictionary:
	var chosen_row := _pick_treasure_reward_row(repeatable_reward_rows)
	if chosen_row.is_empty() and _is_normal_forest_stage(land_id, location_number):
		chosen_row = _normal_forest_base_gold_treasure_row(land_id, location_number, dungeon_index, stage_number)
	if chosen_row.is_empty():
		return {}
	var treasure_type := _og_treasure_type_for_reward_row(chosen_row)
	if treasure_type <= 0:
		return {}
	var amount: int = max(int(chosen_row.get("amount", chosen_row.get("value", 1))), 1)
	return {
		"type": treasure_type,
		"value": amount,
		"amount": amount,
		"label": str(chosen_row.get("label", "Treasure")),
		"source": str(chosen_row.get("source", "repeatable")),
		"grant_kind": str(chosen_row.get("grant_kind", "")),
		"profile_key": str(chosen_row.get("profile_key", "")),
		"catalog_id": int(chosen_row.get("catalog_id", 0)),
		"item_id": int(chosen_row.get("item_id", 0)),
		"preview_type_id": int(chosen_row.get("preview_type_id", 0)),
		"land_id": land_id,
		"location_number": location_number,
		"dungeon_index": dungeon_index,
		"stage_number": stage_number,
		"best_fit": true,
		"note": "Best-fit OG battle treasure presentation reconstructed from questInfo.reward.type/value handoff.",
	}


static func _normal_forest_base_gold_treasure_row(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> Dictionary:
	return {
		"source": "base_reward",
		"grant_kind": "profile_counter",
		"profile_key": "gold",
		"reward_type": "gold",
		"preview_type_id": 3,
		"label": "Gold",
		"amount": _stage_gold_reward(land_id, location_number, dungeon_index, stage_number),
		"server_authoritative": false,
		"best_fit": true,
	}


static func _pick_treasure_reward_row(rows: Array) -> Dictionary:
	var item_row := _first_reward_row_with_grant_kind(rows, ["equipment_item", "random_equipment"])
	if not item_row.is_empty():
		return item_row
	for row_variant in rows:
		if row_variant is not Dictionary:
			continue
		var row := row_variant as Dictionary
		if str(row.get("grant_kind", "")) != "profile_counter":
			continue
		var profile_key := str(row.get("profile_key", ""))
		match profile_key:
			"gold", "battle_coin", "wine", "battle_wine", "hell_wine", "gold_ticket", "platinum_ticket", "item_ticket", "attendance_tickets":
				return row.duplicate(true)
	var guaranteed_card_row := _first_guaranteed_card_reward_row(rows)
	if not guaranteed_card_row.is_empty():
		return guaranteed_card_row
	return {}


static func _first_guaranteed_card_reward_row(rows: Array) -> Dictionary:
	for row_variant in rows:
		if row_variant is not Dictionary:
			continue
		var row := row_variant as Dictionary
		var grant_kind := str(row.get("grant_kind", ""))
		if grant_kind == "catalog_card":
			return row.duplicate(true)
		if grant_kind == "random_card" and float(row.get("card_drop_chance", 0.0)) >= 1.0:
			return row.duplicate(true)
	return {}


static func _first_reward_row_with_grant_kind(rows: Array, grant_kinds: Array[String]) -> Dictionary:
	for row_variant in rows:
		if row_variant is not Dictionary:
			continue
		var row := row_variant as Dictionary
		if grant_kinds.has(str(row.get("grant_kind", ""))):
			return row.duplicate(true)
	return {}


static func _og_treasure_type_for_reward_row(row: Dictionary) -> int:
	match str(row.get("grant_kind", "")):
		"catalog_card", "random_card":
			return 1
		"equipment_item", "random_equipment":
			return 2
		"profile_counter":
			match str(row.get("profile_key", "")):
				"wine", "battle_wine", "hell_wine":
					return 6
				"gold_ticket", "platinum_ticket", "item_ticket", "attendance_tickets":
					return 100
				_:
					return 3
		_:
			return 0


static func _preview_reward_from_repeatable_row(row: Dictionary) -> MissionRewardPreviewData:
	var reward_kind := MissionRewardPreviewData.RewardKind.UNKNOWN
	match str(row.get("grant_kind", "")):
		"catalog_card", "random_card":
			reward_kind = MissionRewardPreviewData.RewardKind.CARD_CATEGORY
		"equipment_item", "random_equipment":
			reward_kind = MissionRewardPreviewData.RewardKind.ITEM_CATEGORY
		"weighted_reward":
			reward_kind = MissionRewardPreviewData.RewardKind.ITEM_CATEGORY
		"profile_counter":
			match str(row.get("profile_key", "")):
				"gold":
					reward_kind = MissionRewardPreviewData.RewardKind.GOLD
				"gems":
					reward_kind = MissionRewardPreviewData.RewardKind.GEM
				"wine":
					reward_kind = MissionRewardPreviewData.RewardKind.WINE
				"battle_wine":
					reward_kind = MissionRewardPreviewData.RewardKind.BATTLE_WINE
				"friend_points":
					reward_kind = MissionRewardPreviewData.RewardKind.FRIEND_POINT
				_:
					reward_kind = MissionRewardPreviewData.RewardKind.ITEM_CATEGORY
	var amount: int = max(int(row.get("amount", 0)), 0)
	return _make_preview_reward(
		reward_kind,
		int(row.get("preview_type_id", 0)),
		amount,
		MissionRewardPreviewData.RewardSource.REPEATABLE,
		str(row.get("label", "Reward")),
		amount,
		"Best-fit repeat-farm reward row based on quest clear flow and local drop pacing.",
		_safe_bool(row.get("server_authoritative", false))
	)


static func _preview_reward_from_legend_stone_row(row: Dictionary) -> MissionRewardPreviewData:
	var stone_id := maxi(int(row.get("stone_id", row.get("legend_stone_id", 0))), 0)
	return _make_preview_reward(
		MissionRewardPreviewData.RewardKind.SPIRIT_STONE,
		int(row.get("preview_type_id", 30)),
		stone_id,
		MissionRewardPreviewData.RewardSource.CLEAR,
		str(row.get("label", "Spirit Stone")),
		1,
		str(row.get("source_hint", "Found by clearing a Spirit Stone boss.")),
		_safe_bool(row.get("server_authoritative", false))
	)


static func _preview_reward_from_emblem_shard_row(row: Dictionary) -> MissionRewardPreviewData:
	return _make_preview_reward(
		MissionRewardPreviewData.RewardKind.EMBLEM,
		int(row.get("preview_type_id", EMBLEM_SHARD_PREVIEW_TYPE_ID)),
		int(row.get("amount", 1)),
		MissionRewardPreviewData.RewardSource.CLEAR,
		str(row.get("label", "Emblem Shard")),
		int(row.get("amount", 1)),
		str(row.get("source_hint", "Campaign first-clear emblem shard.")),
		_safe_bool(row.get("server_authoritative", false))
	)


static func _preview_type_id_for_reward_type(reward_type: String) -> int:
	match reward_type:
		"gold":
			return 3
		"gem":
			return 5
		"wine":
			return 6
		"ticket":
			return 8
		"friend_point":
			return 9
		"key":
			return 11
		"battle_wine":
			return 18
		"equip_ticket":
			return 21
		"synthetic_red":
			return 26
		"synthetic_blue":
			return 27
		"synthetic_green":
			return 28
		"synthetic_yellow":
			return 29
		_:
			return 0


static func _profile_key_for_reward_type(reward_type: String) -> String:
	match reward_type:
		"gold":
			return "gold"
		"gem":
			return "gems"
		"wine":
			return "wine"
		"ticket":
			return "attendance_tickets"
		"battle_wine":
			return "battle_wine"
		"battle_coin":
			return "battle_coin"
		"hell_wine":
			return "hell_wine"
		"synthetic_red":
			return "synthetic_red"
		"synthetic_blue":
			return "synthetic_blue"
		"synthetic_green":
			return "synthetic_green"
		"synthetic_yellow":
			return "synthetic_yellow"
		_:
			return ""


static func _make_preview_reward(
	reward_kind: MissionRewardPreviewData.RewardKind,
	reward_type_id: int,
	reward_value: int,
	reward_source: MissionRewardPreviewData.RewardSource,
	label: String,
	quantity: int,
	description: String,
	server_authoritative: bool = false
) -> MissionRewardPreviewData:
	var reward := MissionRewardPreviewData.new()
	reward.reward_kind = reward_kind
	reward.reward_type_id = reward_type_id
	reward.reward_value = reward_value
	reward.reward_source = reward_source
	reward.reward_label = label
	reward.quantity = quantity
	reward.description = description
	reward.server_authoritative = server_authoritative
	return reward


static func _preview_reward_from_bonus_row(
	rows: Array,
	reward_kind: MissionRewardPreviewData.RewardKind,
	reward_source: MissionRewardPreviewData.RewardSource,
	label_prefix: String
) -> MissionRewardPreviewData:
	if rows.is_empty():
		return _make_preview_reward(
			reward_kind,
			0,
			0,
			reward_source,
			label_prefix,
			0,
			"%s reward is still unresolved." % label_prefix
		)
	var row: Dictionary = rows[0]
	return _make_preview_reward(
		reward_kind,
		int(row.get("preview_type_id", 0)),
		int(row.get("amount", 0)),
		reward_source,
		"%s %s" % [label_prefix, str(row.get("label", "Reward"))],
		int(row.get("amount", 0)),
		_reward_bonus_summary(label_prefix, {
			"label": row.get("label", "Reward"),
			"value": row.get("amount", 0),
			"best_fit": row.get("best_fit", false),
		})
	)


static func _gimmick_groups(land_id: String, location_number: int, _dungeon_index: int, stage_number: int) -> Array:
	var groups: Array = []
	if land_id == LAND_ID_BRIKEAZ:
		if location_number >= 2 and stage_number >= 2:
			groups.append({"type": 1, "label": "Lock blocks"})
		if location_number >= 4 and stage_number >= 3:
			groups.append({"type": 8, "label": "Ivy spread"})
		if location_number >= 5 and stage_number >= 3:
			groups.append({"type": 9, "label": "Ice shells"})
		if location_number >= 8 and stage_number >= 4:
			groups.append({"type": 25, "label": "Shift blocks"})
		if location_number >= 10 and stage_number >= 4:
			groups.append({"type": 17, "label": "Eye blocks"})
	elif land_id == LAND_ID_LYSIS:
		if stage_number >= 2:
			groups.append({"type": 22, "label": "Bone shells"})
		if location_number >= 3 and stage_number >= 3:
			groups.append({"type": 21, "label": "Double-damage markers"})
		if location_number >= 5 and stage_number >= 3:
			groups.append({"type": 26, "label": "Pipe/trance markers"})
		if location_number >= 9 and stage_number >= 4:
			groups.append({"type": 32, "label": "Door blocks"})
	else:
		if stage_number >= 2:
			groups.append({"type": 1, "label": "Lock blocks"})
		if stage_number >= 3:
			groups.append({"type": 9, "label": "Ice shells"})
		if location_number >= 3 and stage_number >= 3:
			groups.append({"type": 22, "label": "Bone shells"})
		if stage_number >= 4:
			groups.append({"type": 17, "label": "Eye blocks"})
			groups.append({"type": 32, "label": "Door blocks"})
	return groups


static func _gimmick_summary_from_groups(groups: Array) -> String:
	if groups.is_empty():
		return "No traced stage gimmicks for this row yet."
	var labels: PackedStringArray = []
	for group in groups:
		if group is Dictionary:
			labels.append(str(group.get("label", "Gimmick")))
	return ", ".join(labels)


static func _build_stage_layouts(land_id: String, location_number: int, dungeon_index: int) -> Array:
	var layouts: Array = []
	for stage_number in range(1, STAGES_PER_DUNGEON + 1):
		layouts.append({
			"beneficial_specials": _beneficial_special_kinds_for_stage(land_id, location_number, dungeon_index, stage_number),
			"gimmicks": _build_stage_gimmicks(land_id, location_number, dungeon_index, stage_number),
			"refill_injection": _build_refill_injection(land_id, location_number, dungeon_index, stage_number),
		})
	return layouts


static func _build_battle_stage_layouts(land_id: String, location_number: int, dungeon_index: int, stage_number: int, wave_count: int) -> Array:
	var selected_layout := {
		"beneficial_specials": _beneficial_special_kinds_for_stage(land_id, location_number, dungeon_index, stage_number),
		"gimmicks": _build_stage_gimmicks(land_id, location_number, dungeon_index, stage_number),
		"refill_injection": _build_refill_injection(land_id, location_number, dungeon_index, stage_number),
	}
	var layouts: Array = []
	for wave_index in range(maxi(wave_count, 1)):
		layouts.append(_scaled_wave_stage_layout(selected_layout, wave_index, maxi(wave_count, 1), stage_number))
	return layouts


static func _scaled_wave_stage_layout(base_layout: Dictionary, wave_index: int, wave_count: int, _stage_number: int) -> Dictionary:
	var layout := base_layout.duplicate(true)
	var progress := float(wave_index + 1) / float(maxi(wave_count, 1))
	var scaled_gimmicks: Array = []
	for gimmick_variant in base_layout.get("gimmicks", []):
		if gimmick_variant is not Dictionary:
			continue
		var gimmick := (gimmick_variant as Dictionary).duplicate(true)
		var type_id := int(gimmick.get("type", 0))
		var base_num := maxi(int(gimmick.get("num", 0)), 0)
		if base_num <= 0:
			continue
		var heavy_type := [17, 21, 25, 26, 32].has(type_id)
		if heavy_type and wave_count > 1 and wave_index == 0 and progress < 0.45:
			continue
		var scaled_num := clampi(int(ceil(float(base_num) * progress)), 1, base_num)
		if heavy_type and wave_index < wave_count - 1:
			scaled_num = mini(scaled_num, max(1, base_num - 1))
		gimmick["num"] = scaled_num
		scaled_gimmicks.append(gimmick)
	layout["gimmicks"] = scaled_gimmicks

	var beneficial: Array[String] = []
	for kind_variant in base_layout.get("beneficial_specials", []):
		var kind := String(kind_variant)
		beneficial.append(kind)
	if beneficial.is_empty():
		var fallback_specials: Array = base_layout.get("beneficial_specials", [])
		for index in range(min(2, fallback_specials.size())):
			beneficial.append(String(fallback_specials[index]))
	layout["beneficial_specials"] = beneficial

	var refill := (base_layout.get("refill_injection", {}) as Dictionary).duplicate(true)
	if not refill.is_empty():
		var refill_type := int(refill.get("type", 0))
		if [17, 25, 26, 32].has(refill_type) and wave_count > 1 and wave_index == 0:
			layout["refill_injection"] = {}
		else:
			refill["interval"] = maxi(int(refill.get("interval", 0)) + max(wave_count - wave_index - 1, 0), 1)
			refill["count"] = maxi(int(ceil(float(maxi(int(refill.get("count", 1)), 1)) * progress)), 1)
			layout["refill_injection"] = refill
	return layout


static func _class_id_for_profile(profile: Dictionary) -> int:
	match str(profile.get("class_key", profile.get("class_name", ""))).to_lower():
		"warrior":
			return 1
		"wizard", "mage":
			return 2
		"archer":
			return 3
		"thief":
			return 4
		_:
			return 0


static func _reward_rarities_for_stage(land_id: String, location_number: int, _dungeon_index: int, stage_number: int) -> Array:
	return _weighted_rarity_labels(_as_dictionary(_stage_card_reward_profile(land_id, location_number, stage_number).get("discovery_rarity_weights", {})))


static func _beneficial_special_kinds_for_stage(land_id: String, location_number: int, _dungeon_index: int, stage_number: int) -> Array[String]:
	var kinds: Array[String] = CORE_PLAYER_SPECIAL_KINDS.duplicate()
	if land_id == LAND_ID_LYSIS or land_id == LAND_ID_TRIALS or location_number >= 8:
		kinds.append("ignite")
	if land_id == LAND_ID_LYSIS and location_number >= 10:
		kinds.append("holywater")
	if land_id == LAND_ID_TRIALS and (location_number >= 4 or stage_number >= 4):
		kinds.append("holywater")
	if land_id == LAND_ID_TRIALS and (location_number >= 6 or stage_number >= 5):
		kinds.append("skull")
	return _merge_special_kind_arrays([], kinds)


static func _canonical_special_kind_name(kind_variant: Variant) -> String:
	var kind := str(kind_variant).strip_edges().to_lower().replace("-", "_").replace(" ", "_")
	match kind:
		"doublebow", "double_bow", "triplebow", "12shot_bow", "12shotbow":
			return "triple_arrow"
		"doublesword":
			return "double_sword"
		"rainbow_tile":
			return "rainbow"
	return kind


static func _merge_special_kind_arrays(base: Array, extra: Array) -> Array[String]:
	var result: Array[String] = []
	for source in [base, extra]:
		for kind_variant in source:
			var kind := _canonical_special_kind_name(kind_variant)
			if kind != "" and not result.has(kind):
				result.append(kind)
	return result


static func _ensure_core_player_specials_in_battle_config(config: Dictionary) -> Dictionary:
	var result := config.duplicate(true)
	var layouts_variant: Variant = result.get("stage_layouts", [])
	if layouts_variant is not Array:
		return result
	var fixed_layouts: Array = []
	for layout_variant in layouts_variant:
		if layout_variant is not Dictionary:
			fixed_layouts.append(layout_variant)
			continue
		var layout := (layout_variant as Dictionary).duplicate(true)
		var existing: Array = []
		if layout.get("beneficial_specials", []) is Array:
			existing = (layout.get("beneficial_specials", []) as Array).duplicate(true)
		layout["beneficial_specials"] = _merge_special_kind_arrays(existing, CORE_PLAYER_SPECIAL_KINDS)
		fixed_layouts.append(layout)
	result["stage_layouts"] = fixed_layouts
	return result


static func _build_stage_gimmicks(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> Array:
	var result: Array = []
	for group in _gimmick_groups(land_id, location_number, dungeon_index, stage_number):
		if group is not Dictionary:
			continue
		var type_id := int(group.get("type", 0))
		var count := _gimmick_count_for_type(type_id, location_number, stage_number)
		result.append({
			"type": type_id,
			"label": str(group.get("label", "Gimmick")),
			"num": count,
			"cells": _gimmick_cells_for_type(type_id, location_number, dungeon_index, stage_number, count),
			"timer_turns": _default_gimmick_timer(type_id),
		})
	return result


static func _build_refill_injection(land_id: String, location_number: int, dungeon_index: int, stage_number: int) -> Dictionary:
	if stage_number < 3:
		return {}
	var groups := _gimmick_groups(land_id, location_number, dungeon_index, stage_number)
	if groups.is_empty():
		return {}
	var injection_group: Dictionary = groups[groups.size() - 1]
	var injection_type := int(injection_group.get("type", 0))
	if injection_type == 21 or injection_type == 26:
		if groups.size() >= 2:
			injection_group = groups[groups.size() - 2]
			injection_type = int(injection_group.get("type", injection_type))
		else:
			return {}
	var interval := clampi(6 - stage_number - int(floor(float(max(location_number - 1, 0)) / 4.0)), 2, 5)
	return {
		"type": injection_type,
		"label": str(injection_group.get("label", "Gimmick")),
		"interval": interval,
		"count": 1 + int(stage_number >= 4 and location_number >= 8),
		"timer_turns": _default_gimmick_timer(injection_type),
	}


static func _gimmick_count_for_type(type_id: int, location_number: int, stage_number: int) -> int:
	match type_id:
		21, 25, 26:
			return 1 + int(stage_number >= 4 and location_number >= 7)
		17:
			return 1 + int(location_number >= 11)
		32:
			return 2 + int(location_number >= 10)
		22:
			return 2 + int(stage_number >= 3) + int(location_number >= 8)
		_:
			return 2 + int(stage_number >= 3) + int(location_number >= 5)


static func _default_gimmick_timer(type_id: int) -> int:
	match type_id:
		9:
			return 2
		17:
			return 2
		25:
			return 1
		26:
			return 0
		_:
			return 0


static func _gimmick_cells_for_type(type_id: int, location_number: int, dungeon_index: int, stage_number: int, count: int) -> Array:
	var patterns := [
		[Vector2i(2, 2), Vector2i(2, 4), Vector2i(4, 2), Vector2i(4, 4), Vector2i(3, 3)],
		[Vector2i(1, 2), Vector2i(1, 4), Vector2i(5, 2), Vector2i(5, 4), Vector2i(3, 3)],
		[Vector2i(2, 1), Vector2i(2, 5), Vector2i(4, 1), Vector2i(4, 5), Vector2i(3, 3)],
		[Vector2i(1, 3), Vector2i(3, 1), Vector2i(3, 5), Vector2i(5, 3), Vector2i(3, 3)],
		[Vector2i(2, 3), Vector2i(3, 2), Vector2i(3, 4), Vector2i(4, 3), Vector2i(3, 3)],
	]
	var pattern_index := posmod((type_id * 7) + (location_number * 5) + (dungeon_index * 3) + stage_number, patterns.size())
	var chosen_pattern: Array = patterns[pattern_index]
	var cells: Array = []
	for index in range(min(count, chosen_pattern.size())):
		var cell: Vector2i = chosen_pattern[index]
		cells.append({
			"row": cell.x,
			"col": cell.y,
		})
	return cells


static func _monster_texture_for_id(monster_id: int) -> Texture2D:
	for width in [3, 5]:
		var path := "res://ref/sprites/monster_%0*d.png" % [width, monster_id]
		if ResourceLoader.exists(path):
			return load(path) as Texture2D
	return null


static func _portrait_for_monster_id(monster_id: int) -> Texture2D:
	for width in [3, 5]:
		var portrait_path := "res://ref/sprites/qb_t_%0*d.png" % [width, monster_id]
		if ResourceLoader.exists(portrait_path):
			return load(portrait_path) as Texture2D
	var monster_texture := _monster_texture_for_id(monster_id)
	return monster_texture
