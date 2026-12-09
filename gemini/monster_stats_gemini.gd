class_name MonsterStats
extends Node

## Коэффициенты масштабирования характеристик за каждый уровень разницы от базового.
const HP_SCALE_PER_LEVEL: float = 1.22
const DAMAGE_SCALE_PER_LEVEL: float = 1.18
const SPEED_SCALE_PER_LEVEL: float = 1.03
const EXP_SCALE_PER_LEVEL: float = 1.25

## Внутренний генератор случайных чисел для расчёта лута.
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

## База монстров локации «Тёмные земли».
## Этап 2: статы/опыт/лут — усиленные (MonsterHardcoreData.MONSTER_STATS);
## живые спавны идут через build_spawn_stats, эта база — источник для
## паспорта (BRIEF) и запасной путь get_stats. Лут здесь — только ресурсы
## (трофеи — в main.TROPHY_LOOT, живой ролл — MonsterHardcoreData.roll_loot).
var monsters_db: Dictionary = {
	"shadow_hound": {
		"name": "Теневая гончая",
		"base_level": 1,
		"hp": 75,
		"damage": 15,
		"speed": 128.0,
		"exp": 35,
		"loot": [
			{ "item": "crystal", "chance": 0.12, "min": 1, "max": 1 },
			{ "item": "health_potion", "chance": 0.08, "min": 1, "max": 1 },
		],
	},
	"ash_crawler": {
		"name": "Пепельный ползун",
		"base_level": 1,
		"hp": 95,
		"damage": 18,
		"speed": 82.0,
		"exp": 42,
		"loot": [
			{ "item": "ore", "chance": 0.45, "min": 1, "max": 1 },
			{ "item": "gold_ore", "chance": 0.30, "min": 1, "max": 1 },
			{ "item": "torch_resin", "chance": 0.15, "min": 1, "max": 1 },
		],
	},
	"gloam_stalker": {
		"name": "Сумеречный сталкер",
		"base_level": 2,
		"hp": 150,
		"damage": 26,
		"speed": 136.0,
		"exp": 75,
		"loot": [
			{ "item": "crystal", "chance": 0.42, "min": 1, "max": 1 },
			{ "item": "health_potion", "chance": 0.12, "min": 1, "max": 1 },
		],
	},
	"crystal_golem": {
		"name": "Кристальный голем",
		"base_level": 3,
		"hp": 260,
		"damage": 36,
		"speed": 64.0,
		"exp": 125,
		"loot": [
			{ "item": "crystal", "chance": 0.85, "min": 1, "max": 3 },
			{ "item": "stone", "chance": 0.60, "min": 2, "max": 3 },
			{ "item": "gold_ore", "chance": 0.45, "min": 1, "max": 2 },
		],
	},
	"dread_miner": {
		"name": "Проклятый рудокоп",
		"base_level": 4,
		"hp": 340,
		"damage": 44,
		"speed": 92.0,
		"exp": 185,
		"loot": [
			{ "item": "gold_ore", "chance": 0.85, "min": 1, "max": 3 },
			{ "item": "ore", "chance": 0.50, "min": 1, "max": 2 },
			{ "item": "crystal", "chance": 0.35, "min": 1, "max": 1 },
			{ "item": "leather", "chance": 0.50, "min": 1, "max": 2 },
		],
	},
	"abyss_reaver": {
		"name": "Жнец Бездны",
		"base_level": 5,
		"hp": 460,
		"damage": 56,
		"speed": 112.0,
		"exp": 290,
		"loot": [
			{ "item": "crystal", "chance": 0.90, "min": 2, "max": 4 },
			{ "item": "gold_ore", "chance": 0.75, "min": 2, "max": 3 },
			{ "item": "leather", "chance": 0.60, "min": 2, "max": 2 },
		],
	},
}


func _init() -> void:
	_rng.randomize()


## Возвращает словарь характеристик монстра с масштабированием под указанный уровень.
## Если level <= 0, используется базовый уровень монстра из базы.
func get_stats(monster_id: String, level: int = 0) -> Dictionary:
	if not monsters_db.has(monster_id):
		push_warning("MonsterStats: неизвестный monster_id '%s'" % monster_id)
		return {}

	var data: Dictionary = monsters_db[monster_id]
	var base_level: int = int(data["base_level"])
	var target_level: int = base_level if level <= 0 else maxi(1, level)
	var level_diff: int = target_level - base_level

	var scaled_hp: int = maxi(1, roundi(float(data["hp"]) * pow(HP_SCALE_PER_LEVEL, level_diff)))
	var scaled_damage: int = maxi(1, roundi(float(data["damage"]) * pow(DAMAGE_SCALE_PER_LEVEL, level_diff)))
	var scaled_speed: float = maxf(20.0, snappedf(float(data["speed"]) * pow(SPEED_SCALE_PER_LEVEL, level_diff), 0.5))
	var scaled_exp: int = maxi(1, roundi(float(data["exp"]) * pow(EXP_SCALE_PER_LEVEL, level_diff)))

	return {
		"id": monster_id,
		"name": String(data["name"]),
		"level": target_level,
		"base_level": base_level,
		"hp": scaled_hp,
		"max_hp": scaled_hp,
		"damage": scaled_damage,
		"speed": scaled_speed,
		"exp": scaled_exp,
	}


## Рассчитывает выпавший лут с монстра.
## Возвращает словарь формата { "resource_id": количество } только для выпавших предметов.
func roll_loot(monster_id: String) -> Dictionary:
	if not monsters_db.has(monster_id):
		push_warning("MonsterStats: неизвестный monster_id '%s'" % monster_id)
		return {}

	var drops: Dictionary = {}
	var loot_table: Array = monsters_db[monster_id].get("loot", [])

	for entry: Variant in loot_table:
		if not (entry is Dictionary):
			continue
		var chance: float = float(entry.get("chance", 0.0))
		if _rng.randf() <= chance:
			var item_id: String = String(entry.get("item", ""))
			if item_id.is_empty():
				continue
			var min_qty: int = int(entry.get("min", 1))
			var max_qty: int = int(entry.get("max", min_qty))
			var qty: int = _rng.randi_range(min_qty, maxi(min_qty, max_qty))
			drops[item_id] = int(drops.get(item_id, 0)) + qty

	return drops


## Проверяет наличие монстра в базе.
func has_monster(monster_id: String) -> bool:
	return monsters_db.has(monster_id)


## Возвращает список всех ID монстров.
func get_monster_ids() -> Array[String]:
	var ids: Array[String] = []
	for key: Variant in monsters_db.keys():
		ids.append(String(key))
	return ids
