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
## Бонусы древа навыков (кэш по skill_bonuses_changed).
var _skinning_bonus_pct: float = 0.0
var _trophy_bonus_chance: float = 0.0
## Трофейные позиции освежевания: их шанс усиливает trophy_bonus_chance.
const TROPHY_ITEMS: Array[String] = ["hound_fang", "crawler_gland", "stalker_claw",
	"golem_core", "miner_lamp", "reaper_essence"]

func _ready() -> void:
	Events.monster_killed.connect(_on_monster_killed)
	Events.skin_corpse_requested.connect(_on_skin_corpse_requested)
	# Адаптация к живой шине: отдельного inventory_synced нет — сумка шлёт
	# Inventory.inventory_changed, состав читаем из Inventory.get_bag().
	Inventory.inventory_changed.connect(_on_inventory_changed)
	Events.day_started.connect(_on_day_started)
	Events.time_minute_passed.connect(_on_time_minute_passed)
	Events.save_collect.connect(_on_save_collect)
	Events.load_apply.connect(_on_load_apply)
	Events.skill_bonuses_changed.connect(_on_skill_bonuses_changed)
	_on_inventory_changed()


func _on_skill_bonuses_changed(bonuses: Dictionary) -> void:
	_skinning_bonus_pct = float(bonuses.get(&"skinning_bonus_pct", 0.0))
	_trophy_bonus_chance = float(bonuses.get(&"trophy_bonus_chance", 0.0))

func _on_monster_killed(monster_id: String, zone_id: String, world_pos: Vector2) -> void:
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
		# Трофейные позиции: шанс усилен бонусом древа trophy_bonus_chance.
		var chance := float(entry["chance"])
		if TROPHY_ITEMS.has(String(entry["item"])):
			chance = minf(1.0, chance + _trophy_bonus_chance)
		if randf() > chance:
			continue
		var count: int = randi_range(int(entry["min"]), int(entry["max"]))
		# Выход освежевания: каждая единица с шансом skinning_bonus_pct даёт +1.
		if _skinning_bonus_pct > 0.0:
			for i in count:
				if randf() < _skinning_bonus_pct:
					count += 1
		loot[entry["item"]] = loot.get(entry["item"], 0) + count
	if loot.is_empty():
		loot["leather"] = 1
	for item_id in loot.keys():
		Events.item_gain_requested.emit(item_id, loot[item_id], &"skinning")
	_corpses.erase(corpse_id)
	Events.corpse_skinned.emit(corpse_id, monster_id, loot)
	Events.corpse_removed.emit(corpse_id, "skinned")

func _on_inventory_changed() -> void:
	# Нож считается и из сумки, и из руки: надетый нож уходит из сумки,
	# но освежевать им должно быть можно.
	_has_knife = Inventory.get_count(KNIFE_ID) > 0 or Inventory.get_equipped("tool") == KNIFE_ID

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

## Туши зоны для main: [{corpse_id, monster_id, world_pos}] — main рисует узлы.
func get_corpses_for_zone(zone_id: String) -> Array:
	var out: Array = []
	for corpse_id in _corpses.keys():
		var c: Dictionary = _corpses[corpse_id]
		if String(c.get("zone_id", "")) == zone_id:
			out.append({"corpse_id": corpse_id, "monster_id": String(c["monster_id"]),
				"world_pos": c["world_pos"]})
	return out


func _on_save_collect(data: Dictionary) -> void:
	data["skinning"] = save_data()


func _on_load_apply(data: Dictionary) -> void:
	load_data(data.get("skinning", {}))


func save_data() -> Dictionary:
	# world_pos в JSON не умеет: храним как [x, y].
	var corpses: Dictionary = {}
	for corpse_id in _corpses.keys():
		var c: Dictionary = (_corpses[corpse_id] as Dictionary).duplicate(true)
		var pos: Vector2 = c["world_pos"]
		c["world_pos"] = [pos.x, pos.y]
		corpses[corpse_id] = c
	return {
		"corpses": corpses,
		"next_corpse_id": _next_corpse_id,
	}

func load_data(data: Dictionary) -> void:
	_corpses = {}
	for corpse_id in (data.get("corpses", {}) as Dictionary).keys():
		var c: Dictionary = ((data["corpses"] as Dictionary)[corpse_id] as Dictionary).duplicate(true)
		var raw = c.get("world_pos", [0.0, 0.0])
		if raw is Array and (raw as Array).size() == 2:
			c["world_pos"] = Vector2(float(raw[0]), float(raw[1]))
		_corpses[corpse_id] = c
	_next_corpse_id = int(data.get("next_corpse_id", 1))
	_on_inventory_changed()
