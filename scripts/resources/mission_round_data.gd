class_name MissionRoundData extends Resource

@export_category("Round Settings")
@export var is_boss_round: bool = false
@export_multiline var pre_round_dialogue: String = ""

@export_category("Enemies")
## This could be a Texture2D, a PackedScene of the enemy unit, 
## or simply a String/Int ID that references your master_card_database.json
@export var enemy_1_id: String = ""
@export var enemy_1_texture: Texture2D

@export var enemy_2_id: String = ""
@export var enemy_2_texture: Texture2D

@export var enemy_3_id: String = ""
@export var enemy_3_texture: Texture2D

@export_category("Overrides (Optional)")
## Use these if you want specific stats for this round, 
## overriding the base stats of the enemy from the database.
@export var enemy_1_health_override: int = 0
@export var enemy_2_health_override: int = 0
@export var enemy_3_health_override: int = 0
