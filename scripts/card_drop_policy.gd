extends RefCounted


static func load_policy_data(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"schema": "card_drop_policies.v1", "policies": {}}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"schema": "card_drop_policies.v1", "policies": {}}
	var parsed = JSON.parse_string(file.get_as_text())
	if parsed is not Dictionary:
		return {"schema": "card_drop_policies.v1", "policies": {}}
	var data := (parsed as Dictionary).duplicate(true)
	if data.get("policies", {}) is not Dictionary:
		data["policies"] = {}
	return data


static func policy_for_id(policy_data: Dictionary, policy_id: String) -> Dictionary:
	var clean_id := policy_id.strip_edges()
	var policies: Dictionary = policy_data.get("policies", {}) if policy_data.get("policies", {}) is Dictionary else {}
	var policy: Dictionary = policies.get(clean_id, {}) if policies.get(clean_id, {}) is Dictionary else {}
	if policy.is_empty():
		return {}
	var result := policy.duplicate(true)
	result["id"] = clean_id
	return result


static func policy_id_for_summon_offer(offer: Dictionary, use_free_daily: bool = false) -> String:
	var explicit := str(offer.get("card_drop_policy_id", "")).strip_edges()
	if explicit != "":
		return explicit
	if use_free_daily:
		return "summon_free_daily_sampler"
	var tab_id := str(offer.get("tab_id", "")).strip_edges().to_lower()
	var currency := str(offer.get("currency", "")).strip_edges().to_lower()
	if tab_id == "gold" or currency == "gold":
		return "summon_gold_base_farm"
	return "summon_paid_gem_premium"


static func policy_id_for_reward_row(row: Dictionary) -> String:
	var explicit := str(row.get("card_drop_policy_id", "")).strip_edges()
	if explicit != "":
		return explicit
	var source := str(row.get("source", "")).strip_edges().to_lower()
	match source:
		"stage_discovery":
			return "quest_stage_discovery"
		"boss", "boss_reward", "stage_boss":
			return "quest_boss_boosted"
		_:
			return "quest_repeat_stage_family"


static func normalized_form_bucket(form_id: String) -> String:
	var clean := form_id.strip_edges().to_lower()
	match clean:
		"strict_base", "base", "unevolved":
			return "base"
		"high", "high_form", "plus", "evolved":
			return "evolved"
		_:
			return clean
