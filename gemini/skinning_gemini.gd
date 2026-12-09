class_name SkinningSystem
extends Node

## Система освежевания животных монстров.
## Работает строго через шину Events; прямых вызовов Inventory нет.
## Сохраняет: corpses (туши по id), has_knife_cache (наличие ножа в сумке).

const CORPSE_TTL_MINUTES: int = 120
const KNIFE_ID: String = "skinning_knife"
const SKINNABLE: Dictionary = {
	"shadow_hound": [
		{"item": "leather", "min": 1, "max": 2, "chance": 0.85},
		{"item": "hound_meat", "min": 1, "max": 2, "chance": 0.75},
	],
	"ash_crawler": [
		{"item": "leather", "min": 1, "max": 2, "chance": 0.75},
		{"item": "crawler_gland", "min": 1, "max": 2, "chance": 0.65},
	],
	"gloam_stalker": [
		{"item": "leather", "min": 1, "max": 2, "chance": 0.90},
		{"item": "stalker_claw", "min": 1, "max": 1, "chance": 0.45},
	],
}

var _corpses: Dictionary = {}
var _next_corpse_id: int = 1
var _has_knife: bool = false

func _ready() -> void:
	Events.monster_killed.connect(_on_monster_killed)
	Events.skin_corpse_requested.connect(_on_skin_corpse_requested)
	Events.inventory_synced.connect(_on_inventory_synced)
	Events.day_started.connect(_on_day_started)
	Events.time_minute_passed.connect(_on_time_minute_passed)

func _on_monster_killed(monster_id: String, world_pos: Vector2, zone_id: String) -> void:
	if not SKINNABLE.has(monster_id):
		return
	var corpse_id: String = "corpse_%d" % _next_corpse_id
	_next_corpse_id += 1
	_corpses[corpse_id] = {
		"monster_id": monster_id,
		"world_pos": world_pos,
		"zone_id": zone_id,
		"age_minutes": 0,
	}
	Events.corpse_spawned.emit(corpse_id, monster_id, world_pos, zone_id)

func _on_skin_corpse_requested(corpse_id: String) -> void:
	if not _corpses.has(corpse_id):
		return
	if not _has_knife:
		Events.skinning_knife_required.emit(
			corpse_id,
			"Для освежевания нужен охотничий нож. Его можно купить у Тома"
		)
		return
	var corpse: Dictionary = _corpses[corpse_id]
	var monster_id: String = corpse["monster_id"]
	var loot: Dictionary = {}
	for entry in SKINNABLE[monster_id]:
		if randf() > float(entry["chance"]):
			continue
		var count: int = randi_range(int(entry["min"]), int(entry["max"]))
		loot[entry["item"]] = loot.get(entry["item"], 0) + count
	if loot.is_empty():
		loot["leather"] = 1
	for item_id in loot.keys():
		Events.inventory_add_requested.emit(item_id, loot[item_id], "skinning")
	_corpses.erase(corpse_id)
	Events.corpse_skinned.emit(corpse_id, monster_id, loot)
	Events.corpse_removed.emit(corpse_id, "skinned")

func _on_inventory_synced(bag: Dictionary) -> void:
	_has_knife = bag.has(KNIFE_ID) and int(bag[KNIFE_ID]) > 0

func _on_day_started(_day: int) -> void:
	_clear_corpses("day_changed")

func _on_time_minute_passed(minutes: int) -> void:
	var expired: Array[String] = []
	for corpse_id in _corpses.keys():
		_corpses[corpse_id]["age_minutes"] = int(_corpses[corpse_id]["age_minutes"]) + minutes
		if int(_corpses[corpse_id]["age_minutes"]) >= CORPSE_TTL_MINUTES:
			expired.append(corpse_id)
	for corpse_id in expired:
		_corpses.erase(corpse_id)
		Events.corpse_removed.emit(corpse_id, "expired")

func _clear_corpses(reason: String) -> void:
	for corpse_id in _corpses.keys():
		Events.corpse_removed.emit(corpse_id, reason)
	_corpses.clear()

func save_data() -> Dictionary:
	return {
		"corpses": _corpses.duplicate(true),
		"next_corpse_id": _next_corpse_id,
	}

func load_data(data: Dictionary) -> void:
	_corpses = (data.get("corpses", {}) as Dictionary).duplicate(true)
	_next_corpse_id = int(data.get("next_corpse_id", 1))
