extends SceneTree

const MonsterCatalogScript := preload("res://scripts/monster_catalog.gd")

const FLAGGED_MONSTER_IDS := [
	192, 198, 203, 217, 221, 222, 226, 230,
	231, 236, 241, 242, 258, 264, 265, 272,
	278, 279, 285, 289, 290, 293, 298, 299,
	307, 311, 318, 319, 323, 324, 344, 345,
]


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var catalog := MonsterCatalogScript.new()
	var resolved: Array[int] = []
	var unresolved: Array[int] = []
	for monster_id in FLAGGED_MONSTER_IDS:
		var enemy := catalog.build_battle_enemy(monster_id)
		var texture_path := str(enemy.get("texture_path", ""))
		if texture_path != "" and ResourceLoader.exists(texture_path):
			resolved.append(monster_id)
		else:
			unresolved.append(monster_id)
	print("MONSTER_ART_RESOLVER_PROBE|ids=%d|resolved=%d|unresolved=%d|resolved_ids=%s|unresolved_ids=%s" % [
		FLAGGED_MONSTER_IDS.size(),
		resolved.size(),
		unresolved.size(),
		"|".join(PackedStringArray(resolved.map(func(id: int) -> String: return str(id)))),
		"|".join(PackedStringArray(unresolved.map(func(id: int) -> String: return str(id)))),
	])
	quit(1 if not unresolved.is_empty() else 0)
