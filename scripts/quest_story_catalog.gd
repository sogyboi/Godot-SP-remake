class_name QuestStoryCatalog extends RefCounted

const QuestCampaignCatalogScript = preload("res://scripts/quest_campaign_catalog.gd")
const STORY_POPUPS_ENABLED := false

const DEFAULT_PORTRAIT_BY_LAND := {
	QuestCampaignCatalogScript.LAND_ID_BRIKEAZ: "res://ref/sprites/qb_t_006.png",
	QuestCampaignCatalogScript.LAND_ID_LYSIS: "res://ref/sprites/qb_t_216.png",
	QuestCampaignCatalogScript.LAND_ID_TRIALS: "res://ref/sprites/qb_t_175.png",
}

const LAND_INTRO_EVENTS := {
	QuestCampaignCatalogScript.LAND_ID_BRIKEAZ: {
		"title": "BRIKEAZ REPORT",
		"pages": [
			{
				"title": "Brikeaz in Danger",
				"speaker": "Princess",
				"body": "Brikeaz continent is in grave danger from the evil forces. Take the warrior card and push on with the quest.",
			},
			{
				"title": "Kras Returns",
				"speaker": "Princess",
				"body": "Kras broke free when the Hellgate cracked. The peace of Dulaz is in great danger again.",
			},
			{
				"title": "Origin of Brikeaz",
				"speaker": "Archivist",
				"body": "Brikeaz grew from the shattered fragments of Dulaz after Aegis and Jue tore the old world apart.",
			},
			{
				"title": "The Quest Ahead",
				"speaker": "Princess",
				"body": "Gather the heroes of Brikeaz, find the Spirit Stones, and defeat Kras before he claims them first.",
			},
		],
	},
	QuestCampaignCatalogScript.LAND_ID_LYSIS: {
		"title": "LYSIS DISTRESS",
		"pages": [
			{
				"title": "Urgent Plea",
				"speaker": "Messenger",
				"body": "We just received an urgent plea from the Lysis continent.",
			},
			{
				"title": "Merdin Isolated",
				"speaker": "Messenger",
				"body": "Merdin, the leader of Lysis, was attacked by unknown figures and cut off from his own land.",
			},
			{
				"title": "Next Fragment",
				"speaker": "Archivist",
				"body": "Lysis is another surviving fragment tied to Aegis. Reopen the route, stabilize the continent, and keep the Spirit Stone hunt moving.",
			},
		],
	},
	QuestCampaignCatalogScript.LAND_ID_TRIALS: {
		"title": "LAND OF TRIALS",
		"pages": [
			{
				"title": "Trial Requirements",
				"speaker": "Keeper",
				"body": "The Land of Trials has a level requirement for each region. Only trained parties survive the full route.",
			},
			{
				"title": "Final Test",
				"speaker": "Keeper",
				"body": "Push through every region, master each battlefield theme, and earn the right to face the Final Test.",
			},
		],
	},
}

const LOCATION_SUMMARY_BY_KEY := {
	"%s:1" % QuestCampaignCatalogScript.LAND_ID_BRIKEAZ: "Normal Forest is the opening frontier of Brikeaz. Drive the first corrupted beasts out and secure the road ahead.",
	"%s:2" % QuestCampaignCatalogScript.LAND_ID_BRIKEAZ: "Rebels' Base hides camps, ruins, and prisons. Break their line before the uprising spreads deeper inland.",
	"%s:3" % QuestCampaignCatalogScript.LAND_ID_BRIKEAZ: "Human City, once prosperous, has become a graveyard. Find the cause and reclaim the streets.",
	"%s:4" % QuestCampaignCatalogScript.LAND_ID_BRIKEAZ: "Ancient Aegis ruins lie across Central Mountain. Protect the remains and clear the monster surge around them.",
	"%s:5" % QuestCampaignCatalogScript.LAND_ID_BRIKEAZ: "Frozen Land is wrapped in blizzard and evil presence. Break through the storm and restore peace.",
	"%s:6" % QuestCampaignCatalogScript.LAND_ID_BRIKEAZ: "Volcanic Island burns without rest. Crush the possessed monsters and calm the island's core.",
	"%s:7" % QuestCampaignCatalogScript.LAND_ID_BRIKEAZ: "Jungle Island was once one of Brikeaz's jewels. Now it breeds vicious monsters in every ruin and grove.",
	"%s:8" % QuestCampaignCatalogScript.LAND_ID_BRIKEAZ: "Even the barren desert breeds new evil. Stop the raiders and monsters before their army hardens.",
	"%s:9" % QuestCampaignCatalogScript.LAND_ID_BRIKEAZ: "The old Judah Kingdom now sleeps underwater. Search the ruins of Underwater City for a Spirit Stone of Aegis.",
	"%s:10" % QuestCampaignCatalogScript.LAND_ID_BRIKEAZ: "The elves sent a desperate request for help. Reach the emperor's castle and learn what happened to your allies.",
	"%s:11" % QuestCampaignCatalogScript.LAND_ID_BRIKEAZ: "Elf Forest is where the corruption first took root. Defeat the fallen elves and cut out the source.",
	"%s:12" % QuestCampaignCatalogScript.LAND_ID_BRIKEAZ: "Orcs now bend to Kras. March into Orc City and shatter one of his core troop lines.",
	"%s:13" % QuestCampaignCatalogScript.LAND_ID_BRIKEAZ: "The late Brikeaz warpath leads into magma and labyrinth ruins. This is where Kras's campaign starts to look unstoppable.",
	"%s:1" % QuestCampaignCatalogScript.LAND_ID_LYSIS: "Silent Harbor has gone quiet under pirate pressure. Reclaim the waterfront and reopen Lysis's first safe route.",
	"%s:2" % QuestCampaignCatalogScript.LAND_ID_LYSIS: "Empty City feels abandoned, but the silence hides patrols, traps, and surviving resistance pockets.",
	"%s:3" % QuestCampaignCatalogScript.LAND_ID_LYSIS: "Echo Forest twists paths and perception. Push through illusions before the route folds in on itself.",
	"%s:4" % QuestCampaignCatalogScript.LAND_ID_LYSIS: "Endless Bridge is a war corridor stretched across the void. Every span is another checkpoint against collapse.",
	"%s:5" % QuestCampaignCatalogScript.LAND_ID_LYSIS: "Steel Graveyard is a machine-choked ruin. Expect armored enemies and brutal attrition.",
	"%s:6" % QuestCampaignCatalogScript.LAND_ID_LYSIS: "Quiet Forest hides shrine routes, corrupted waters, and ambush lanes behind the calm facade.",
	"%s:7" % QuestCampaignCatalogScript.LAND_ID_LYSIS: "Black Pier marks a darker coast where dragon traces and broken sanctuaries collide.",
	"%s:8" % QuestCampaignCatalogScript.LAND_ID_LYSIS: "Resistance is where scattered fighters try to hold the line. Secure their rally points and give them room to breathe.",
	"%s:9" % QuestCampaignCatalogScript.LAND_ID_LYSIS: "The Sewer route is infiltration work. Follow the pollution source and find the path back into the castle walls.",
	"%s:10" % QuestCampaignCatalogScript.LAND_ID_LYSIS: "White Island feels refined on the surface, but every hall and garden is under pressure.",
	"%s:11" % QuestCampaignCatalogScript.LAND_ID_LYSIS: "Dragon Breath pushes directly into the body of the beast-shaped land. Expect harsher resistance with every chamber.",
	"%s:12" % QuestCampaignCatalogScript.LAND_ID_LYSIS: "The Cliff of Icarus is a broken ascent. One bad step and the whole route gives way beneath the party.",
	"%s:13" % QuestCampaignCatalogScript.LAND_ID_LYSIS: "The final Lysis volcanic route mirrors the late Brikeaz endgame: heat, ruin, and no margin for error.",
	"%s:1" % QuestCampaignCatalogScript.LAND_ID_TRIALS: "Central Base is where the trials begin and heroes gather before the real tests start.",
	"%s:2" % QuestCampaignCatalogScript.LAND_ID_TRIALS: "Land of Ice is a control check. Endure the cold route and keep your party stable through long fights.",
	"%s:3" % QuestCampaignCatalogScript.LAND_ID_TRIALS: "Land of Lava is pure pressure. Short mistakes become lethal once the board starts turning hostile.",
	"%s:4" % QuestCampaignCatalogScript.LAND_ID_TRIALS: "Land of Heat punishes weak pacing and weak sustain. Push through the desert and keep the party alive.",
	"%s:5" % QuestCampaignCatalogScript.LAND_ID_TRIALS: "Land of Miracles is the final climb toward the last test. Only finished parties should reach this far.",
}


static func story_popups_enabled() -> bool:
	return STORY_POPUPS_ENABLED


static func build_land_intro_event(land_id: String) -> Dictionary:
	var event_data: Dictionary = LAND_INTRO_EVENTS.get(land_id, {}).duplicate(true)
	if event_data.is_empty():
		return {}
	event_data["event_id"] = "quest_land_intro_%s" % land_id
	event_data["primary_text"] = "OK"
	event_data["secondary_text"] = ""
	_apply_default_portraits(land_id, event_data)
	return event_data


static func build_location_intro_event(land_id: String, location_number: int, dungeon_name: String = "") -> Dictionary:
	var location: Dictionary = QuestCampaignCatalogScript.get_location(land_id, location_number)
	if location.is_empty():
		return {}
	var location_name := str(location.get("name", ""))
	var dungeons: Array = location.get("dungeons", [])
	var route_preview := ""
	if dungeon_name != "":
		route_preview = "Current route: %s." % dungeon_name
	elif not dungeons.is_empty():
		route_preview = "Current route opens with %s." % str(dungeons[0])
	var pages := [
		{
			"title": location_name,
			"speaker": _speaker_for_land(land_id),
			"body": location_summary(land_id, location_number),
		},
		{
			"title": "Objective",
			"speaker": _speaker_for_land(land_id),
			"body": "Advance through %d dungeons in %s. %s" % [dungeons.size(), _short_location_name(location_name), route_preview],
		},
	]
	return {
		"event_id": "quest_location_intro_%s_%d" % [land_id, location_number],
		"title": "STORY",
		"pages": _apply_portraits_to_pages(land_id, pages),
		"primary_text": "START",
		"secondary_text": "BACK",
	}


static func build_location_clear_event(land_id: String, location_number: int) -> Dictionary:
	var location: Dictionary = QuestCampaignCatalogScript.get_location(land_id, location_number)
	if location.is_empty():
		return {}
	return {
		"event_id": "quest_location_clear_%s_%d" % [land_id, location_number],
		"title": "CHAPTER CLEAR",
		"pages": _apply_portraits_to_pages(land_id, [
			{
				"title": "Chapter Cleared",
				"speaker": _speaker_for_land(land_id),
				"body": "You cleared %s. The campaign path is moving again." % str(location.get("name", "")),
			},
			{
				"title": "Next Route",
				"speaker": _speaker_for_land(land_id),
				"body": "Recover, review your rewards, and push deeper into the continent before Kras's forces regroup.",
			},
		]),
		"primary_text": "OK",
		"secondary_text": "",
	}


static func build_land_clear_event(land_id: String) -> Dictionary:
	var land: Dictionary = QuestCampaignCatalogScript.get_land(land_id)
	if land.is_empty():
		return {}
	return {
		"event_id": "quest_land_clear_%s" % land_id,
		"title": "SPIRIT STONE",
		"pages": _apply_portraits_to_pages(land_id, [
			{
				"title": "Land Cleared",
				"speaker": _speaker_for_land(land_id),
				"body": "%s is clear. You've found a Spirit Stone after clearing the chapter." % str(land.get("name", "")),
			},
			{
				"title": "Party Growth",
				"speaker": _speaker_for_land(land_id),
				"body": "Equip a Spirit Stone and build a stronger party before the next continent opens.",
			},
		]),
		"primary_text": "OK",
		"secondary_text": "",
	}


static func build_mission_help_event(mission_data: Resource) -> Dictionary:
	if mission_data == null:
		return {}
	var land_name := str(mission_data.get("land_name"))
	var location_name := str(mission_data.get("location_name"))
	var body_summary := str(mission_data.get("mission_description"))
	var reward_flow_notes := str(mission_data.get("reward_flow_notes"))
	var clear_bonus := str(mission_data.get("clear_bonus_summary"))
	var perfect_bonus := str(mission_data.get("perfect_bonus_summary"))
	var pages: Array = [
		{
			"title": "Quest Briefing",
			"speaker": "Guide",
			"body": "%s / %s\n\n%s" % [land_name, location_name, body_summary],
		},
		{
			"title": "Reward Flow",
			"speaker": "Guide",
			"body": reward_flow_notes if reward_flow_notes != "" else "Boss stages can drop preview rewards at a fixed rate once cleared.",
		},
		{
			"title": "Clear Bonuses",
			"speaker": "Guide",
			"body": "%s\n%s" % [clear_bonus if clear_bonus != "" else "First clear rewards are tracked separately.", perfect_bonus if perfect_bonus != "" else "Perfect clear rewards require a clean run."],
		},
	]
	return {
		"event_id": "",
		"title": "QUEST HELP",
		"pages": _apply_portraits_to_pages(_land_id_for_name(land_name), pages),
		"primary_text": "OK",
		"secondary_text": "",
	}


static func location_summary(land_id: String, location_number: int) -> String:
	var key := "%s:%d" % [land_id, location_number]
	return str(LOCATION_SUMMARY_BY_KEY.get(key, "Advance the quest route and secure the next chapter."))


static func short_location_name(location_name: String) -> String:
	return _short_location_name(location_name)


static func _apply_default_portraits(land_id: String, event_data: Dictionary) -> void:
	var pages_variant: Variant = event_data.get("pages", [])
	if pages_variant is not Array:
		return
	event_data["pages"] = _apply_portraits_to_pages(land_id, pages_variant as Array)


static func _apply_portraits_to_pages(land_id: String, pages: Array) -> Array:
	var result: Array = []
	var portrait_path := str(DEFAULT_PORTRAIT_BY_LAND.get(land_id, ""))
	for page_variant in pages:
		if page_variant is not Dictionary:
			continue
		var page := (page_variant as Dictionary).duplicate(true)
		if str(page.get("portrait_path", "")) == "":
			page["portrait_path"] = portrait_path
		result.append(page)
	return result


static func _speaker_for_land(land_id: String) -> String:
	match land_id:
		QuestCampaignCatalogScript.LAND_ID_LYSIS:
			return "Messenger"
		QuestCampaignCatalogScript.LAND_ID_TRIALS:
			return "Keeper"
		_:
			return "Princess"


static func _short_location_name(location_name: String) -> String:
	var trimmed := location_name.strip_edges()
	if trimmed.length() >= 3 and trimmed[1] == ".":
		return trimmed.substr(3).strip_edges()
	return trimmed


static func _land_id_for_name(land_name: String) -> String:
	for land in QuestCampaignCatalogScript.LANDS:
		if land is not Dictionary:
			continue
		var land_dict := land as Dictionary
		if str(land_dict.get("name", "")) == land_name:
			return str(land_dict.get("id", ""))
	return QuestCampaignCatalogScript.LAND_ID_BRIKEAZ
