extends Node
## ZoneState: помнит убитых монстров и собранные ресурсы между пересборками зон.
## Project Settings -> Globals -> Autoload, имя ZoneState.
## class_name не добавлять: он конфликтует с именем автозагрузки.

const MONSTER_RESPAWN_DAYS := 7
const NODE_RESPAWN_DAYS := 1
const NODE_DEFAULT_CHARGES := 1  # если у спавна нет ключа "charges"
const KIND_MONSTER := "monster"  # любой другой kind — ресурсный узел
const KIND_NODE := "node"

# zone_id -> { spawn_id -> запись }
# монстр: {kind, alive, death_day}
# узел:   {kind, charges_left, max_charges, gather_day}
var _zones: Dictionary = {}


func _ready() -> void:
	# Пульт событий Events: свой кусок сейва кладём по запросу координатора Saves.
	Events.save_collect.connect(_on_save_collect)


## Подписка на пульт: секция «zone_state» в общем сейве (собирает Saves).
func _on_save_collect(data: Dictionary) -> void:
	data["zone_state"] = save_data()


## Вызывать при каждой загрузке зоны: состояние не сбрасывается.
## spawns: {id, kind, charges (необязательно)}. Обычный Array (из JSON)
## сначала переложить в Array[Dictionary] через assign().
func register_zone(zone_id: String, spawns: Array[Dictionary]) -> void:
	var zone: Dictionary = _zones.get_or_add(zone_id, {})
	for spawn: Dictionary in spawns:
		var spawn_id := str(spawn.get("id", ""))
		if spawn_id.is_empty():
			push_warning("ZoneState: спавн без id в зоне %s" % zone_id)
			continue
		var kind: String = KIND_MONSTER if str(spawn.get("kind", "")) == KIND_MONSTER else KIND_NODE
		var max_charges := maxi(int(spawn.get("charges", NODE_DEFAULT_CHARGES)), 1)
		if not zone.has(spawn_id):
			zone[spawn_id] = _new_record(kind, max_charges)
		elif zone[spawn_id]["kind"] == KIND_NODE:
			# максимум мог измениться: сохраняем число потраченных зарядов
			var rec: Dictionary = zone[spawn_id]
			var used: int = rec["max_charges"] - rec["charges_left"]
			rec["max_charges"] = max_charges
			rec["charges_left"] = maxi(max_charges - used, 0)


## false — монстр мёртв или узел пуст. Нет записи — доступен.
func is_available(zone_id: String, spawn_id: String) -> bool:
	var rec: Dictionary = _zones.get(zone_id, {}).get(spawn_id, {})
	if rec.is_empty():
		return true
	if rec["kind"] == KIND_MONSTER:
		return rec["alive"]
	return rec["charges_left"] > 0


func mark_dead(zone_id: String, spawn_id: String, day: int) -> void:
	var rec := _record(zone_id, spawn_id, KIND_MONSTER)
	rec["alive"] = false
	rec["death_day"] = day


## Один вызов тратит один заряд.
func mark_gathered(zone_id: String, spawn_id: String, day: int) -> void:
	var rec := _record(zone_id, spawn_id, KIND_NODE)
	rec["charges_left"] = maxi(rec["charges_left"] - 1, 0)
	rec["gather_day"] = day


func on_new_day(day: int) -> void:
	for zone: Dictionary in _zones.values():
		for rec: Dictionary in zone.values():
			if rec["kind"] == KIND_MONSTER:
				if not rec["alive"] and day - rec["death_day"] >= MONSTER_RESPAWN_DAYS:
					rec["alive"] = true
					rec["death_day"] = -1
			elif rec["charges_left"] < rec["max_charges"] and day - rec["gather_day"] >= NODE_RESPAWN_DAYS:
				rec["charges_left"] = rec["max_charges"]
				rec["gather_day"] = -1


## Секция общего сейва, безопасна для JSON.
func save_data() -> Dictionary:
	return {"zones": _zones.duplicate(true)}


## Полностью заменяет состояние. load_data({}) — сброс для новой игры.
func load_data(d: Dictionary) -> void:
	_zones.clear()
	var zones: Dictionary = d.get("zones", {})
	for zone_id: String in zones:
		var zone := {}
		for spawn_id: String in zones[zone_id]:
			var src: Dictionary = zones[zone_id][spawn_id]
			# JSON отдаёт числа как float, поэтому int()
			var max_charges := maxi(int(src.get("max_charges", NODE_DEFAULT_CHARGES)), 1)
			var rec := _new_record(str(src.get("kind", KIND_NODE)), max_charges)
			if rec["kind"] == KIND_MONSTER:
				rec["alive"] = bool(src.get("alive", true))
				rec["death_day"] = int(src.get("death_day", -1))
			else:
				rec["charges_left"] = clampi(int(src.get("charges_left", max_charges)), 0, max_charges)
				rec["gather_day"] = int(src.get("gather_day", -1))
			zone[spawn_id] = rec
		_zones[zone_id] = zone


func _new_record(kind: String, max_charges: int = NODE_DEFAULT_CHARGES) -> Dictionary:
	if kind == KIND_MONSTER:
		return {"kind": KIND_MONSTER, "alive": true, "death_day": -1}
	return {"kind": KIND_NODE, "charges_left": max_charges, "max_charges": max_charges, "gather_day": -1}


# Запись нужного типа; создаётся и для незарегистрированного спавна.
func _record(zone_id: String, spawn_id: String, kind: String) -> Dictionary:
	var zone: Dictionary = _zones.get_or_add(zone_id, {})
	var rec: Dictionary = zone.get(spawn_id, {})
	if rec.get("kind", "") != kind:
		rec = _new_record(kind)
		zone[spawn_id] = rec
	return rec
