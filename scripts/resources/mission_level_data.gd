class_name MissionLevelData extends Resource

enum SpecialTile {
	NONE,
	BOMB,
	ARROW_HORIZONTAL,
	ARROW_VERTICAL,
	HEALTH_POTION,
	POISON
}

@export_category("General Mission Settings")
@export var mission_id: String = "mission_01"
@export var mission_name: String = "Forest Outskirts"
@export_multiline var mission_description: String = ""

@export_category("Quest Menu Metadata")
@export var land_name: String = "Brikeaz Continent"
@export var location_name: String = "1. Normal Forest"
@export var boss_class_name: String = ""
@export var boss_class_key: String = ""
@export var summary_boss_id: int = 0
@export var recommended_party_power: int = 0
@export var summary_boss_portrait: Texture2D
@export var stage_entries: Array[Resource]
@export var preview_rewards: Array[Resource]
@export var repeatable_reward_rows: Array = []
@export var clear_bonus_reward_rows: Array = []
@export var perfect_bonus_reward_rows: Array = []
@export_multiline var clear_bonus_summary: String = ""
@export_multiline var perfect_bonus_summary: String = ""
@export_multiline var reward_flow_notes: String = ""

@export_category("Art & Environment")
@export var background_art: Texture2D
@export var battle_music: AudioStream
@export var boss_music: AudioStream

@export_category("Puzzle Board Dynamics")
## Which special tiles have a chance of appearing or dropping in this level?
@export var allowed_special_tiles: Array[SpecialTile] = [SpecialTile.NONE]
@export var drop_rate_multiplier: float = 1.0

@export_category("Encounters")
## Add a new array element for each round in this mission.
## The final round is typically your boss round.
@export var rounds: Array[MissionRoundData]

@export_category("Rewards")
@export var stamina_cost: int = 5
@export var base_gold_reward: int = 150
@export var base_xp_reward: int = 50
@export var guaranteed_drops: Array[String] = []  # IDs of items/cards guaranteed to drop
