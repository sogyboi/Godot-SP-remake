class_name BrikeazCampaignCatalog extends RefCounted

const LAND_NAME := "Brikeaz Continent"
const DEFAULT_TEMPLATE_PATH := "res://data/levels/forest_outskirts_01.tres"
const DEFAULT_STAGE_COUNT := 4
const DEFAULT_REWARD_SPECS := [
	{
		"kind": MissionRewardPreviewData.RewardKind.GOLD,
		"label": "Gold",
		"quantity": 150,
		"description": "Quest clear rewards include gold.",
	},
	{
		"kind": MissionRewardPreviewData.RewardKind.CARD,
		"label": "Card Drop",
		"quantity": 0,
		"description": "Quest clear preview supports card drops as one of the possible reward rows.",
	},
	{
		"kind": MissionRewardPreviewData.RewardKind.ITEM,
		"label": "Item Drop",
		"quantity": 0,
		"description": "Quest clear preview supports item drops as one of the possible reward rows.",
	},
]
const CLASS_ROTATION := [
	{"name": "Warrior", "key": "warrior"},
	{"name": "Wizard", "key": "wizard"},
	{"name": "Archer", "key": "archer"},
	{"name": "Thief", "key": "thief"},
]
const PORTRAIT_PATHS := [
	"res://ref/sprites/qb_t_006.png",
	"res://ref/sprites/qb_t_011.png",
	"res://ref/sprites/qb_t_026.png",
	"res://ref/sprites/qb_t_030.png",
	"res://ref/sprites/qb_t_038.png",
	"res://ref/sprites/qb_t_044.png",
	"res://ref/sprites/qb_t_051.png",
	"res://ref/sprites/qb_t_058.png",
	"res://ref/sprites/qb_t_068.png",
	"res://ref/sprites/qb_t_075.png",
	"res://ref/sprites/qb_t_082.png",
	"res://ref/sprites/qb_t_085.png",
]
const BRIKEAZ_LOCATIONS := [
	{
		"marker_name": "Shrubland",
		"display_name": "Shrubland",
		"location_number": 1,
		"location_name": "1. Normal Forest",
		"dungeons": [
			"Windy Forest",
			"Echoing Cave",
			"Windy Plain",
			"Forest of Silence",
			"Deep in Echoing Cave",
			"End of Echoing Cave",
		],
			"mapping_note": "Brikeaz opening route bridge for the first story location.",
	},
	{
		"marker_name": "HillLand",
		"display_name": "Hill Land",
		"location_number": 2,
		"location_name": "2. Rebels' Base",
		"dungeons": [
			"Ruins of the War",
			"Rebels' Camp",
			"Shadow Forest",
			"Rebels' Castle",
			"Deep Underground Prison",
			"Rebels' Final Camp",
		],
			"mapping_note": "Best-fit bridge that keeps the Brikeaz campaign path playable in the map flow.",
	},
	{
		"marker_name": "BlueLands",
		"display_name": "Blue Lands",
		"location_number": 3,
		"location_name": "3. Human City",
		"dungeons": [
			"Golden Plain",
			"Warriors' Graveyard",
			"Deep in Warriors' Graveyard",
			"Underground Slave Prison",
			"Knight Castle",
			"Deep in Knight Castle",
		],
		"mapping_note": "Best-fit bridge: this is currently used as the Human City route until a tighter IDA pass confirms the exact world-map pairing.",
	},
	{
		"marker_name": "CenterMountain",
		"display_name": "Center Mountain",
		"location_number": 4,
		"location_name": "4. Central Mountain",
		"dungeons": [
			"Ancient Shrine Site",
			"Ancient Abbey",
			"Ancient City Remains",
			"Pilgrim's Red Cliff",
			"Pilgrim's Cave",
			"End of Pilgrim's Cave",
		],
			"mapping_note": "Direct campaign match for Central Mountain.",
	},
	{
		"marker_name": "Glacier",
		"display_name": "Glacier",
		"location_number": 5,
		"location_name": "5. Frozen Land",
		"dungeons": [
			"Cold Ice Wall",
			"Ice Castle",
			"Iceberg of Despair",
			"Sharp Ice Cave",
			"High on Iceberg of Despair",
			"End of Ice Castle",
		],
			"mapping_note": "Best-fit bridge for the Frozen Land campaign block.",
	},
	{
		"marker_name": "Volcanic",
		"display_name": "Volcanic",
		"location_number": 6,
		"location_name": "6. Volcanic Island",
		"dungeons": [
			"Everlasting Volcano",
			"Fire Cave",
			"Crystal Cave",
			"Fiery Underground Prison",
			"Melted Historic Site",
			"Deep in Historic Site",
		],
			"mapping_note": "Best-fit bridge for the Volcanic Island location set.",
	},
	{
		"marker_name": "Island",
		"display_name": "Island",
		"location_number": 7,
		"location_name": "7. Jungle Island",
		"dungeons": [
			"Beast Cave",
			"Jungle Forest of Chaos",
			"Beast Graveyard",
			"Historic Site of Time",
			"Spirit Forest",
			"Deep in Jungle Forest of Chaos",
		],
		"mapping_note": "Best-fit bridge: Island is currently used for the Jungle Island campaign branch.",
	},
	{
		"marker_name": "Desert",
		"display_name": "Desert",
		"location_number": 8,
		"location_name": "8. Desert",
		"dungeons": [
			"Sand Mirage",
			"End of Sand Mirage",
			"Dried Oasis",
			"White Salt Forest",
			"Red Desert",
			"Sand Castle",
		],
			"mapping_note": "Direct map-to-location match for this Brikeaz route.",
	},
	{
		"marker_name": "Underwater",
		"display_name": "Underwater",
		"location_number": 9,
		"location_name": "9. Underwater City",
		"dungeons": [
			"Underwater Cave",
			"Poseidon Castle",
			"Coral Forest",
			"Deep in Poseidon Castle",
			"Endless Blue Hole",
			"Deep in Underwater Cave",
		],
			"mapping_note": "Strong direct match for this campaign route.",
	},
	{
		"marker_name": "Ice",
		"display_name": "Ice",
		"location_number": 10,
		"location_name": "10. Elf City",
		"dungeons": [
			"Elf Site",
			"Lermian Castle",
			"Inside Lermian Castle",
			"Shrine of War Gods",
			"Ancient Arena",
			"End of Elf Site",
		],
		"mapping_note": "Best-fit bridge: the exact Elf City overlay pairing still needs a tighter pass, so this remains provisional.",
	},
	{
		"marker_name": "PineForest",
		"display_name": "Pine Forest",
		"location_number": 11,
		"location_name": "11. Elf Forest",
		"dungeons": [
			"Firefly Cave",
			"Spirit Cave",
			"Transparent Pond",
			"Inside Spirit Cave",
			"Mountain of Enlightenment",
			"Hidden Elf Site",
		],
			"mapping_note": "Best-fit bridge for the Elf Forest location block.",
	},
	{
		"marker_name": "Savanna",
		"display_name": "Savanna",
		"location_number": 12,
		"location_name": "12. Orc City",
		"dungeons": [
			"Taran Castle",
			"Inside Taran Castle",
			"Unnamed Shrine",
			"Horse Plain",
			"Gladiator Arena",
			"End of Horse Plain",
		],
			"mapping_note": "Best-fit bridge for the Orc City region.",
	},
	{
		"marker_name": "Barren",
		"display_name": "Barren",
		"location_number": 13,
		"location_name": "13. Volcanic Zone",
		"dungeons": [
			"Labyrinth",
			"Remains of Volcano",
			"Magma Cave",
			"Burning Volcano",
			"Inside Magma Cave",
			"End of Labyrinth",
		],
		"mapping_note": "Best-fit bridge: Volcanic Zone is currently routed through Barren until we prove the exact one-to-one client pairing.",
	},
]


static func has_marker(marker_name: String) -> bool:
	return not get_location_for_marker(marker_name).is_empty()


static func get_location_for_marker(marker_name: String) -> Dictionary:
	for location in BRIKEAZ_LOCATIONS:
		if str(location["marker_name"]) == marker_name:
			return location.duplicate(true)
	return {}


static func build_mission_for_marker(marker_name: String, dungeon_index: int) -> MissionLevelData:
	var location := get_location_for_marker(marker_name)
	if location.is_empty():
		return null
	var safe_dungeon_index := clampi(dungeon_index, 0, location["dungeons"].size() - 1)
	if int(location["location_number"]) == 1 and safe_dungeon_index == 0 and ResourceLoader.exists(DEFAULT_TEMPLATE_PATH):
		return (load(DEFAULT_TEMPLATE_PATH) as MissionLevelData).duplicate(true)

	var mission := MissionLevelData.new()
	var location_number: int = int(location["location_number"])
	var dungeon_number := safe_dungeon_index + 1
	mission.mission_id = "land1_location%d_dungeon%d" % [location_number, dungeon_number]
	mission.mission_name = str(location["dungeons"][safe_dungeon_index])
	mission.mission_description = "%s / %s" % [LAND_NAME, str(location["location_name"])]
	mission.land_name = LAND_NAME
	mission.location_name = str(location["location_name"])
	var class_info: Dictionary = CLASS_ROTATION[(location_number + safe_dungeon_index) % CLASS_ROTATION.size()]
	mission.boss_class_name = str(class_info["name"])
	mission.boss_class_key = str(class_info["key"])
	mission.summary_boss_portrait = _load_portrait(location_number, safe_dungeon_index)
	mission.stage_entries = _build_stage_entries(location_number, safe_dungeon_index, mission.summary_boss_portrait)
	mission.preview_rewards = _build_preview_rewards(location_number, safe_dungeon_index)
	mission.allowed_special_tiles = [
		MissionLevelData.SpecialTile.NONE,
		MissionLevelData.SpecialTile.BOMB,
		MissionLevelData.SpecialTile.ARROW_HORIZONTAL,
		MissionLevelData.SpecialTile.ARROW_VERTICAL,
		MissionLevelData.SpecialTile.HEALTH_POTION,
	]
	mission.stamina_cost = 5 + mini(safe_dungeon_index, 3)
	mission.base_gold_reward = 150 + (location_number * 12) + (safe_dungeon_index * 25)
	mission.base_xp_reward = 50 + (location_number * 8) + (safe_dungeon_index * 12)
	return mission


static func _build_stage_entries(location_number: int, dungeon_index: int, summary_portrait: Texture2D) -> Array[Resource]:
	var stage_entries: Array[Resource] = []
	var base_stamina := 5 + mini(dungeon_index, 3)
	for stage_index in DEFAULT_STAGE_COUNT:
		var stage := MissionStageData.new()
		stage.stage_number = stage_index + 1
		stage.stage_id = "L1_LOC%d_D%d_S%d" % [location_number, dungeon_index + 1, stage_index + 1]
		stage.stamina_cost_override = base_stamina if stage_index < DEFAULT_STAGE_COUNT - 1 else base_stamina + 1
		stage.clear_check_count = 2 if stage_index == DEFAULT_STAGE_COUNT - 1 else 1
		stage.is_boss_stage = stage_index == DEFAULT_STAGE_COUNT - 1
		if stage.is_boss_stage:
			stage.boss_preview_portrait = summary_portrait
		stage.encounter_note = "Generated from Brikeaz dungeon naming while full per-stage wave payloads continue to use local encounter templates."
		stage_entries.append(stage)
	return stage_entries


static func _build_preview_rewards(location_number: int, dungeon_index: int) -> Array[Resource]:
	var rewards: Array[Resource] = []
	for reward_spec in DEFAULT_REWARD_SPECS:
		var reward := MissionRewardPreviewData.new()
		reward.reward_kind = int(reward_spec["kind"]) as MissionRewardPreviewData.RewardKind
		reward.reward_label = str(reward_spec["label"])
		reward.description = str(reward_spec["description"])
		reward.quantity = int(reward_spec["quantity"])
		if reward.reward_kind == MissionRewardPreviewData.RewardKind.GOLD:
			reward.quantity += (location_number * 15) + (dungeon_index * 20)
		rewards.append(reward)
	return rewards


static func _load_portrait(location_number: int, dungeon_index: int) -> Texture2D:
	var portrait_index := posmod((location_number * 3) + dungeon_index, PORTRAIT_PATHS.size())
	return load(PORTRAIT_PATHS[portrait_index]) as Texture2D
