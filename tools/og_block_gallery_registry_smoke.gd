extends SceneTree

const EDITABLE_SCENE_PATH := "res://scenes/OGBlockGalleryEditableScene.tscn"
const FALLBACK_SCENE_PATH := "res://scenes/OGBlockGalleryScene.tscn"
const REGISTRY_PATH := "res://data/og_special_block_registry.json"

const REQUIRED_SECTIONS := [
	"Base / Wildcard Tiles",
	"Player-Generated Specials",
	"Stage Overlay Gimmicks",
	"Stage Handlers / Modifiers",
	"Timer / Countdown Hazards",
	"Fixed / Floor Hazards",
	"Unresolved Concepts",
	"Rejected False Positives",
]

const REQUIRED_CARDS := [
	"Rainbow (Wildcard)",
	"Bomb Power / Dynamite Alias",
	"Chain / Lock",
	"Shift / Moveable",
	"Ice Enhanced",
	"Skull Timer",
	"Holy Water Timer",
	"Smog / Fog",
	"X Block",
	"Fixed Red Floor",
	"Fixed Blue Floor",
	"Fixed Green Floor",
	"Fixed Yellow Floor",
	"Lightning / Blackhole",
	"Dark Holy Water",
	"Buff / Power-Up Fire",
	"Anchor / Weight / Iron",
]

const FORBIDDEN_EXACT_CARDS := [
	"Skull",
	"Moveable",
	"Shift",
	"Holly Timer",
	"Blackhole",
	"Devil Potion",
	"Smoke",
	"Buff Red",
	"Buff Blue",
	"Buff Green",
	"Buff Yellow",
	"Iron / X",
	"Dynamite",
]

var _failures: Array[String] = []
var _node: Node = null


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_check_registry_data()
	var scene_path := FALLBACK_SCENE_PATH
	var scene := load(scene_path) as PackedScene
	if scene == null:
		_fail("Gallery scene failed to load: %s" % scene_path)
		_finish()
		return
	_node = scene.instantiate()
	root.add_child(_node)
	await process_frame
	await process_frame
	_check_gallery_debug_contract()
	if is_instance_valid(_node):
		root.remove_child(_node)
		_node.queue_free()
	await process_frame
	_finish()


func _check_registry_data() -> void:
	var registry := _read_json_dictionary(REGISTRY_PATH)
	var sections := _as_array(registry.get("sections", []))
	var blocks := _as_array(registry.get("blocks", []))
	_expect(sections.size() == REQUIRED_SECTIONS.size(), "Registry should expose exactly the corrected section set.")
	_expect(blocks.size() >= 49, "Registry should include corrected visible rows plus fixed floor rows.")
	var section_ids := {}
	for section_variant in sections:
		var section := _as_dictionary(section_variant)
		var section_id := String(section.get("section_id", ""))
		_expect(section_id != "", "Every registry section needs section_id.")
		_expect(not section_ids.has(section_id), "Duplicate section_id: %s" % section_id)
		section_ids[section_id] = true
	var block_ids := {}
	for block_variant in blocks:
		var block := _as_dictionary(block_variant)
		var registry_id := String(block.get("registry_id", ""))
		_expect(registry_id != "", "Every block needs registry_id.")
		_expect(not block_ids.has(registry_id), "Duplicate registry_id: %s" % registry_id)
		block_ids[registry_id] = true
		_expect(section_ids.has(String(block.get("section_id", ""))), "Unknown section on block: %s" % registry_id)
		_expect(String(block.get("art_key", "")) != "", "Missing art_key on block: %s" % registry_id)
	_expect(block_ids.has("fixed_floor_red"), "Fixed red floor block should be registered.")
	_expect(block_ids.has("fixed_x_block"), "X Block should be split from Iron / X.")
	_expect(block_ids.has("timer_skull"), "Skull Timer should be a timer row.")


func _check_gallery_debug_contract() -> void:
	if _node == null:
		_fail("Gallery node missing.")
		return
	if _node.has_method("debug_registry_error"):
		var error := String(_node.debug_registry_error())
		_expect(error == "", "Gallery registry error: %s" % error)
	else:
		_fail("Gallery missing debug_registry_error.")
	if _node.has_method("debug_missing_assets"):
		var missing: Array = _node.debug_missing_assets()
		_expect(missing.is_empty(), "Gallery missing assets: %s" % JSON.stringify(missing))
	else:
		_fail("Gallery missing debug_missing_assets.")
	var titles: Array = []
	var cards: Array = []
	if _node.has_method("debug_group_titles"):
		titles = _node.debug_group_titles()
	else:
		_fail("Gallery missing debug_group_titles.")
	if _node.has_method("debug_card_names"):
		cards = _node.debug_card_names()
	else:
		_fail("Gallery missing debug_card_names.")
	_expect(titles == REQUIRED_SECTIONS, "Gallery section order mismatch: %s" % JSON.stringify(titles))
	for card_name in REQUIRED_CARDS:
		_expect(cards.has(card_name), "Required corrected card missing: %s" % card_name)
	for card_name in FORBIDDEN_EXACT_CARDS:
		_expect(not cards.has(card_name), "Old misleading card still visible: %s" % card_name)
	if _node.has_method("debug_card_count"):
		_expect(int(_node.debug_card_count()) == cards.size(), "Debug card count should match card-name list.")


func _read_json_dictionary(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		_fail("Missing JSON file: %s" % path)
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		_fail("Could not read JSON file: %s" % path)
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		return parsed as Dictionary
	_fail("JSON file root should be a dictionary: %s" % path)
	return {}


func _as_array(value: Variant) -> Array:
	if value is Array:
		return value as Array
	return []


func _as_dictionary(value: Variant) -> Dictionary:
	if value is Dictionary:
		return value as Dictionary
	return {}


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	if not _failures.has(message):
		_failures.append(message)


func _finish() -> void:
	if _failures.is_empty():
		print("OG_BLOCK_GALLERY_REGISTRY_SMOKE_OK")
		quit(0)
		return
	print("OG_BLOCK_GALLERY_REGISTRY_SMOKE_FAIL")
	for failure in _failures:
		push_error(failure)
	quit(1)
