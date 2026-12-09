class_name GatheringRules
extends RefCounted
## Правила добычи: инструмент, время, выход, анимация.
##
## Пример:
##   var r := GatheringRules.check("stone_node", Inventory)
##   if not r.ok:
##       print(r.reason)
##       return
##   var seconds := GatheringRules.gather_time("stone_node", r.tool_id)

const HAND := ""  # tool_id при сборе руками
const TOOL_SLOTS: Array[String] = ["tool", "weapon"]  # где искать надетый инструмент

# type - вид инструмента, tier - уровень, speed - множитель скорости
const TOOLS := {
	"tool_axe": {"type": "axe", "tier": 1, "speed": 1.0},
	"steel_axe": {"type": "axe", "tier": 3, "speed": 1.6},
	"pickaxe_wood": {"type": "pickaxe", "tier": 1, "speed": 1.0},
	"pickaxe_iron": {"type": "pickaxe", "tier": 2, "speed": 1.35},
	"pickaxe_steel": {"type": "pickaxe", "tier": 3, "speed": 1.7},
	"sickle": {"type": "sickle", "tier": 1, "speed": 1.0},
}

# item - ресурс, tool - вид инструмента, tier - минимальный уровень,
# hand - можно руками, time - базовое время (сек), min/max - выход
const NODES := {
	"wood_node": {"item": "wood", "tool": "axe", "tier": 1, "hand": false, "time": 2.4, "min": 1, "max": 3},
	"stone_node": {"item": "stone", "tool": "pickaxe", "tier": 1, "hand": false, "time": 2.8, "min": 1, "max": 3},
	"ore_rock": {"item": "ore", "tool": "pickaxe", "tier": 1, "hand": false, "time": 3.2, "min": 1, "max": 2},
	"crystal_node": {"item": "crystal", "tool": "pickaxe", "tier": 1, "hand": false, "time": 3.6, "min": 1, "max": 2},
	"gold_ore_node": {"item": "gold_ore", "tool": "pickaxe", "tier": 2, "hand": false, "time": 4.0, "min": 1, "max": 2},
	"herb_node": {"item": "herb", "tool": "sickle", "tier": 1, "hand": true, "time": 1.2, "min": 1, "max": 2},
	"berry_node": {"item": "berry", "tool": "sickle", "tier": 1, "hand": true, "time": 1.0, "min": 1, "max": 3},
}


## Можно ли добывать узел. Возвращает {ok, tool_id, reason}.
## Выбирает самый быстрый подходящий инструмент (надетый или из сумки).
static func check(node_type: String, inventory: Object) -> Dictionary:
	if not NODES.has(node_type):
		return _result(false, HAND, "Это нельзя добыть.")

	var rule: Dictionary = NODES[node_type]
	var best := HAND
	var best_speed := 0.0
	for tool_id: String in TOOLS:
		var speed: float = TOOLS[tool_id]["speed"]
		if speed > best_speed and _fits(rule, tool_id) and _has(inventory, tool_id):
			best = tool_id
			best_speed = speed
	# Фолбэк каталога (ч.3): инструменты из сумки/слотов по meta category.
	for tool_id in _catalog_tool_ids(inventory):
		var info: Dictionary = _tool_info(tool_id)
		if info.is_empty():
			continue
		var cspeed: float = float(info["speed"])
		if cspeed > best_speed and String(info["type"]) == rule["tool"] and int(info["tier"]) >= rule["tier"]:
			best = tool_id
			best_speed = cspeed

	if best != HAND or rule["hand"]:
		return _result(true, best, "")
	return _result(false, HAND, _need_text(rule))


## id инструментов каталога у игрока (сумка + слоты tool/weapon).
static func _catalog_tool_ids(inventory: Object) -> Array[String]:
	var out: Array[String] = []
	if inventory == null:
		return out
	if inventory.has_method("get_bag"):
		for cid in Dictionary(inventory.get_bag()).keys():
			var cs := String(cid)
			if int(inventory.get_count(cs)) > 0 and not out.has(cs):
				out.append(cs)
	for slot in TOOL_SLOTS:
		var eq := String(inventory.get_equipped(slot))
		if eq != "" and not out.has(eq):
			out.append(eq)
	return out


## Информация об инструменте: из жёсткой таблицы TOOLS или из мета каталога
## (ч.3: 40 кирок + 60 топоров). Пусто — неизвестный инструмент.
static func _tool_info(tool_id: String) -> Dictionary:
	if TOOLS.has(tool_id):
		var info: Dictionary = TOOLS[tool_id]
		return {"type": String(info["type"]), "tier": int(info["tier"]), "speed": float(info["speed"])}
	var meta: Dictionary = ItemCatalogCore.get_item_meta(tool_id)
	var cat := String(meta.get("category", ""))
	if cat != "pickaxe" and cat != "axe":
		return {}
	var st: Dictionary = meta.get("stats", {})
	var tier := int(st.get("tool_tier", 0))
	if tier <= 0:
		return {}
	var speed := 1.0
	if cat == "pickaxe":
		speed = 1.0 + float(meta.get("mining_speed_pct", 0.0)) / 100.0
	else:
		speed = 1.0 + float(meta.get("chop_speed_pct", 0.0)) / 100.0
	return {"type": cat, "tier": tier, "speed": speed}


## ID ресурса, который даёт узел ("" для неизвестного узла).
static func resource_id(node_type: String) -> String:
	if not NODES.has(node_type):
		return ""
	return NODES[node_type]["item"]


## Время добычи в секундах. -1.0, если инструмент не подходит.
static func gather_time(node_type: String, tool_id: String) -> float:
	if not _can_use(node_type, tool_id):
		return -1.0
	var speed := 1.0
	if tool_id != HAND:
		speed = float(_tool_info(tool_id).get("speed", 1.0))
	return NODES[node_type]["time"] / speed


## Количество ресурса. 0, если инструмент не подходит.
static func yield_count(node_type: String, tool_id: String, rng: RandomNumberGenerator) -> int:
	if not _can_use(node_type, tool_id):
		return 0
	var rule: Dictionary = NODES[node_type]
	var count := rng.randi_range(rule["min"], rule["max"])
	if tool_id == "sickle":  # серп проходит проверку только на травах и ягодах
		count += 1
	return count


## Имя анимации для инструмента.
static func swing_anim(tool_id: String) -> String:
	var info: Dictionary = _tool_info(tool_id)
	if info.is_empty():
		return "gather_hand"
	return "swing_" + String(info["type"])


# Подходит ли инструмент по виду и уровню
static func _fits(rule: Dictionary, tool_id: String) -> bool:
	var info: Dictionary = _tool_info(tool_id)
	if info.is_empty():
		return false
	return String(info["type"]) == rule["tool"] and int(info["tier"]) >= rule["tier"]


# Подходит ли tool_id (или руки) для узла
static func _can_use(node_type: String, tool_id: String) -> bool:
	if not NODES.has(node_type):
		return false
	var rule: Dictionary = NODES[node_type]
	if tool_id == HAND:
		return rule["hand"]
	return _fits(rule, tool_id)


# Есть ли инструмент у игрока
static func _has(inventory: Object, tool_id: String) -> bool:
	if inventory == null:
		return false
	if inventory.get_count(tool_id) > 0:
		return true
	for slot in TOOL_SLOTS:
		if str(inventory.get_equipped(slot)) == tool_id:
			return true
	return false


# Фраза игроку, когда инструмента нет
static func _need_text(rule: Dictionary) -> String:
	match rule["tool"]:
		"axe":
			return "Нужен топор."
		"pickaxe":
			if rule["tier"] >= 2:
				return "Нужна железная или стальная кирка."
			return "Нужна кирка."
	return "Нет подходящего инструмента."


static func _result(ok: bool, tool_id: String, reason: String) -> Dictionary:
	return {"ok": ok, "tool_id": tool_id, "reason": reason}
