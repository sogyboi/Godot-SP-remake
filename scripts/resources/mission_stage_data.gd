class_name MissionStageData extends Resource

@export_category("Stage Identity")
@export var stage_number: int = 1
@export var stage_id: String = ""
@export var is_boss_stage: bool = false
@export var boss_id: int = 0
@export var wave_count: int = 0
@export var recommended_power: int = 0

@export_category("Stage Row UI")
@export var clear_check_count: int = 1
@export var stamina_cost_override: int = 0

@export_category("Encounter Preview")
@export var enemy_1_id: int = 0
@export var enemy_1_texture: Texture2D
@export var enemy_2_id: int = 0
@export var enemy_2_texture: Texture2D
@export var enemy_3_id: int = 0
@export var enemy_3_texture: Texture2D
@export var boss_preview_portrait: Texture2D

@export_category("Notes")
@export_multiline var reward_summary: String = ""
@export var reward_slots: Array = []
@export var xp_first_clear_reward: int = 0
@export var xp_repeat_reward: int = 0
@export_multiline var source_note: String = ""
@export_multiline var gimmick_summary: String = ""
@export_multiline var encounter_note: String = ""
