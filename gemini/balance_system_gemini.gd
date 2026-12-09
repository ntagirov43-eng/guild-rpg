class_name BalanceSystem
extends Node

## Модуль расчёта игрового баланса (прогрессия, бой, лут золота, торговля, смерть).
## Содержит только константы и static-функции без внешних зависимостей.

# --- Прогрессия героя ---

const MIN_LEVEL: int = 1
const MAX_LEVEL: int = 20

const HERO_BASE_HP: int = 100
const HP_PER_LEVEL: int = 20

const HERO_BASE_DAMAGE: int = 10
const DAMAGE_PER_LEVEL: int = 2

## Опыт, необходимый для перехода с уровня L на L + 1 (индекс 0 = с 1 на 2, индекс 18 = с 19 на 20).
## Кривая построена по модели ~100 * L^1.15 * 1.22^(L-1), чтобы сохранять темп при росте опыта монстров x1.25.
const XP_TO_NEXT_LEVEL: Array[int] = [
	100,    # 1 -> 2
	270,    # 2 -> 3
	530,    # 3 -> 4
	890,    # 4 -> 5
	1410,   # 5 -> 6
	2120,   # 6 -> 7
	3080,   # 7 -> 8
	4380,   # 8 -> 9
	6120,   # 9 -> 10
	8460,   # 10 -> 11
	11580,  # 11 -> 12
	15720,  # 12 -> 13
	21200,  # 13 -> 14
	28440,  # 14 -> 15
	37980,  # 15 -> 16
	50520,  # 16 -> 17
	66960,  # 17 -> 18
	88480,  # 18 -> 19
	116600, # 19 -> 20
]

# --- Боевая математика ---

const DAMAGE_SPREAD: float = 0.10         # Разброс урона героя ±10%
const CRIT_CHANCE: float = 0.10           # Шанс критического удара (10%)
const CRIT_MULTIPLIER: float = 1.5        # Множитель критического удара (x1.5)
const MIN_DAMAGE: int = 1                 # Минимальный итоговый урон при попадании
const MIN_DAMAGE_FRACTION: float = 0.25   # Минимум 25% базового урона проходит сквозь любую броню (кап снижения 75%)

# --- Золото с монстров ---

## Множитель золота за каждый уровень монстра выше его базового уровня.
## Растёт медленнее опыта (1.15 против 1.25), чтобы сдерживать инфляцию на высоких уровнях.
const MONSTER_GOLD_LEVEL_SCALE: float = 1.15

## Базовые уровни и диапазоны выпадения золота по id монстров.
## Этап 2: диапазоны усилены (MonsterHardcoreData.MONSTER_STATS);
## живой ролл золота — MonsterHardcoreData.roll_gold, эта таблица —
## источник для паспорта (BRIEF) и запасной путь monster_gold.
const MONSTER_GOLD_DATA: Dictionary = {
	"shadow_hound":  { "base_level": 1, "min": 5,  "max": 9  },
	"ash_crawler":   { "base_level": 1, "min": 7,  "max": 12 },
	"gloam_stalker": { "base_level": 2, "min": 12, "max": 20 },
	"crystal_golem": { "base_level": 3, "min": 20, "max": 32 },
	"dread_miner":   { "base_level": 4, "min": 30, "max": 46 },
	"abyss_reaver":  { "base_level": 5, "min": 50, "max": 75 },
}

# --- Экономика и штраф за смерть ---

const SELL_PRICE_RATIO: float = 0.50      # Торговец покупает предметы за 50% от базовой цены
const DEATH_PENALTY_RATE: float = 0.10    # Потеря 10% золота при смерти
const DEATH_PENALTY_MAX: int = 250        # Максимальная потеря золота за одну смерть


## Возвращает количество опыта для перехода с указанного уровня на следующий.
## Для максимального уровня (20) и некорректных значений возвращает 0.
static func xp_to_next(level: int) -> int:
	if level < MIN_LEVEL or level >= MAX_LEVEL:
		return 0
	return XP_TO_NEXT_LEVEL[level - 1]


## Возвращает суммарный опыт, необходимый для достижения указанного уровня (1..20).
## Для уровня 1 и ниже возвращает 0.
static func total_xp_for_level(level: int) -> int:
	if level <= MIN_LEVEL:
		return 0
	var target_level: int = mini(level, MAX_LEVEL)
	var total: int = 0
	for i in range(target_level - 1):
		total += XP_TO_NEXT_LEVEL[i]
	return total


## Возвращает максимальный запас здоровья героя на указанном уровне.
static func hp_for_level(level: int) -> int:
	var safe_level: int = maxi(MIN_LEVEL, level)
	return HERO_BASE_HP + (safe_level - 1) * HP_PER_LEVEL


## Возвращает базовый урон героя без оружия на указанном уровне.
static func base_damage_for_level(level: int) -> int:
	var safe_level: int = maxi(MIN_LEVEL, level)
	return HERO_BASE_DAMAGE + (safe_level - 1) * DAMAGE_PER_LEVEL


## Рассчитывает итоговый урон удара героя с учётом оружия, разброса ±10% и крита (10% / x1.5).
## crit_chance / crit_mult — необязательные (древо навыков): по умолчанию прежние константы,
## поведение всех существующих вызовов не меняется.
static func player_hit_damage(level: int, weapon_bonus: int, rng: RandomNumberGenerator, crit_chance: float = CRIT_CHANCE, crit_mult: float = CRIT_MULTIPLIER) -> int:
	var generator: RandomNumberGenerator = _ensure_rng(rng)
	var base: float = float(base_damage_for_level(level) + maxi(0, weapon_bonus))
	var spread: float = generator.randf_range(1.0 - DAMAGE_SPREAD, 1.0 + DAMAGE_SPREAD)
	var dmg: float = base * spread
	if generator.randf() < crit_chance:
		dmg *= crit_mult
	return maxi(MIN_DAMAGE, roundi(dmg))


## Рассчитывает итоговый входящий урон после защиты (Этап 1: формула
## атака x 100 / (100 + защита), та же, что в CombatDamage.calc_damage).
## Броня не может снизить урон более чем на 75%: минимум 25% базового
## урона проходит всегда (пол MIN_DAMAGE_FRACTION); минимум урона 1.
static func damage_taken(raw_damage: int, defense: int) -> int:
	if raw_damage <= 0:
		return 0
	var effective_defense: int = maxi(0, defense)
	var reduced: int = roundi(float(raw_damage) * 100.0 / (100.0 + float(effective_defense)))
	var penetration_floor: int = roundi(float(raw_damage) * MIN_DAMAGE_FRACTION)
	return maxi(MIN_DAMAGE, maxi(reduced, penetration_floor))


## Генерирует количество золота, выпадающего с монстра заданного id и уровня.
## При неизвестном monster_id выводит предупреждение и возвращает 0.
static func monster_gold(monster_id: String, level: int, rng: RandomNumberGenerator) -> int:
	if not MONSTER_GOLD_DATA.has(monster_id):
		push_warning("BalanceSystem.monster_gold: неизвестный monster_id '%s'" % monster_id)
		return 0

	var generator: RandomNumberGenerator = _ensure_rng(rng)
	var data: Dictionary = MONSTER_GOLD_DATA[monster_id]
	var base_level: int = int(data["base_level"])
	var levels_above: int = maxi(0, level - base_level)
	var scale: float = pow(MONSTER_GOLD_LEVEL_SCALE, float(levels_above))

	var min_gold: int = maxi(1, roundi(float(data["min"]) * scale))
	var max_gold: int = maxi(min_gold, roundi(float(data["max"]) * scale))
	return generator.randi_range(min_gold, max_gold)


## Возвращает долю базовой цены, которую торговец платит при покупке предмета у героя.
static func sell_ratio() -> float:
	return SELL_PRICE_RATIO


## Вспомогательный расчёт цены продажи предмета торговцу (минимум 1 золото при цене > 0).
static func sell_price(base_price: int) -> int:
	if base_price <= 0:
		return 0
	return maxi(1, floori(float(base_price) * SELL_PRICE_RATIO))


## Рассчитывает мягкий штраф золотом при смерти героя: 10% от текущего золота, но не более 250.
static func death_gold_penalty(gold: int) -> int:
	if gold <= 0:
		return 0
	var penalty: int = floori(float(gold) * DEATH_PENALTY_RATE)
	return mini(DEATH_PENALTY_MAX, maxi(0, penalty))


## Внутренняя страховка на случай передачи null вместо экземпляра RandomNumberGenerator.
static func _ensure_rng(rng: RandomNumberGenerator) -> RandomNumberGenerator:
	if rng != null:
		return rng
	var fallback := RandomNumberGenerator.new()
	fallback.randomize()
	return fallback
