class_name MissionRewardPreviewData extends Resource

enum RewardKind {
	UNKNOWN,
	CARD,
	ITEM,
	GOLD,
	EMBLEM,
	GEM,
	WINE,
	TICKET,
	FRIEND_POINT,
	KEY,
	CARD_CATEGORY,
	ITEM_CATEGORY,
	GOLD_TICKET,
	BATTLE_WINE,
	EQUIP_TICKET,
	SYNTHETIC_RED,
	SYNTHETIC_BLUE,
	SYNTHETIC_GREEN,
	SYNTHETIC_YELLOW,
	CLEAR_BONUS,
	PERFECT_BONUS,
	SPIRIT_STONE,
}

enum RewardSource {
	REPEATABLE,
	CLEAR,
	PERFECT,
}

@export_category("Reward")
@export var reward_kind: RewardKind = RewardKind.UNKNOWN
@export var reward_label: String = ""
@export var quantity: int = 0
@export var icon_texture: Texture2D
@export var reward_type_id: int = 0
@export var reward_value: int = 0
@export var reward_source: RewardSource = RewardSource.REPEATABLE
@export var server_authoritative: bool = false

@export_category("Notes")
@export_multiline var description: String = ""
