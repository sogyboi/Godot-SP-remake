extends RefCounted

const WEAKNESS_DAMAGE_MULTIPLIER := 1.5
const COMBO_DAMAGE_MULTIPLIERS: Array[float] = [
	1.00,
	1.10,
	1.20,
	1.25,
	1.30,
	1.35,
	1.40,
	1.42,
	1.44,
	1.46,
]


static func combo_damage_multiplier(combo_count: int) -> float:
	var safe_combo: int = maxi(combo_count, 0)
	if safe_combo >= COMBO_DAMAGE_MULTIPLIERS.size():
		return 1.48
	return COMBO_DAMAGE_MULTIPLIERS[safe_combo]


static func calculate_party_match_damage(base_attack: int, attack_count: int, combo_count: int, damage_multiplier: float = 1.0, weakness_hit: bool = false) -> int:
	var safe_base: int = maxi(base_attack, 0)
	var safe_count: int = maxi(attack_count, 0)
	if safe_base <= 0 or safe_count <= 0:
		return 0
	var scaled: float = floor(float(safe_base * safe_count) * combo_damage_multiplier(combo_count))
	scaled = floor(scaled * maxf(damage_multiplier, 0.0))
	if weakness_hit:
		scaled = floor(scaled * WEAKNESS_DAMAGE_MULTIPLIER)
	return maxi(int(scaled), 1)
