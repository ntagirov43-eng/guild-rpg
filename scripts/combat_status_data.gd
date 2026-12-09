class_name CombatStatusData
extends RefCounted

## Таблицы данных боевой системы (Этап 1: типы урона, статусы, выносливость).
## Только данные и чистые функции — без узлов, сигналов и состояния боя.
##
## АДАПТАЦИИ К ЖИВОМУ КОДУ (Muse, 2026-12-07):
##  • DamageType — ровно 4 типа из чистого Этапа 0 (физический, огонь, яд,
##    тьма). ICE/LIGHTNING/HOLY из файла Gemini убраны.
##  • MONSTER_PROFILES — только 6 живых видов из MonsterStats/BRIEF
##    (shadow_hound, ash_crawler, gloam_stalker, crystal_golem, dread_miner,
##    abyss_reaver). Фантомы wisp и bone_warrior из файла Gemini удалены.
##  • У монстров НЕТ живого def stat (MonsterStats: hp/damage/speed/exp —
##    поля defense нет ни там, ни в main, ни в аудите), поэтому профили
##    НЕ содержат defense: формула урона работает с defense=0 для монстров.
##    Значения defense 8/6/45/18 из файла Gemini — фантомные, удалены.
##  • Сопротивления и on_hit-статусы — новые данные Этапа 1 (в живом коде
##    их не было); значения для gloam_stalker и abyss_reaver — новые,
##    для остальных четырёх сохранены из файла Gemini.
##  • WEAPON_DAMAGE_TYPE — только живое оружие из data.gd (stone_sword и
##    steel_sword из файла Gemini не существуют); obsidian_blade — DARK
##    (подтверждено флагом 6 сверки).

enum DamageType {
	PHYSICAL,
	FIRE,
	POISON,
	DARK,
}

enum StatusEffect {
	NONE,
	BLEED,
	POISON,
	BURN,
	STUN,
}

## Порядок отображения статусов в HUD.
const STATUS_ORDER: Array[int] = [
	StatusEffect.BLEED,
	StatusEffect.POISON,
	StatusEffect.BURN,
	StatusEffect.STUN,
]

## Метаданные статусов: длительность по умолчанию, урон в секунду,
## цвет тика и подпись для HUD.
const STATUS_META: Dictionary = {
	StatusEffect.BLEED: {
		"label": "Кров.",
		"default_duration": 4.0,
		"default_dps": 4.0,
		"tick_color": Color(0.85, 0.15, 0.2),
	},
	StatusEffect.POISON: {
		"label": "Яд",
		"default_duration": 6.0,
		"default_dps": 3.0,
		"tick_color": Color(0.35, 0.8, 0.25),
	},
	StatusEffect.BURN: {
		"label": "Огонь",
		"default_duration": 3.0,
		"default_dps": 5.0,
		"tick_color": Color(1.0, 0.5, 0.1),
	},
	StatusEffect.STUN: {
		"label": "Стан",
		"default_duration": 1.2,
		"default_dps": 0.0,
		"tick_color": Color(0.95, 0.85, 0.3),
	},
}

## Тип урона -> статус при попадании (если есть).
const DAMAGE_TO_STATUS: Dictionary = {
	DamageType.PHYSICAL: StatusEffect.BLEED,
	DamageType.FIRE: StatusEffect.BURN,
	DamageType.POISON: StatusEffect.POISON,
}

## Тип урона -> цвет всплывающей цифры.
const DAMAGE_COLORS: Dictionary = {
	DamageType.PHYSICAL: Color(1, 1, 1),
	DamageType.FIRE: Color(1.0, 0.55, 0.15),
	DamageType.POISON: Color(0.45, 0.85, 0.3),
	DamageType.DARK: Color(0.65, 0.45, 0.95),
}

## Базовые параметры выносливости (Этап 1).
const STAMINA_BASE := 100.0
const STAMINA_PER_LEVEL := 5.0
const STAMINA_SPRINT_PER_SEC := 22.0
const STAMINA_ATTACK_COST := 14.0
const STAMINA_REGEN_PER_SEC := 20.0
const STAMINA_REGEN_DELAY := 0.8

## Неуязвимость после получения урона (i-frames), секунды.
const HERO_INVULN_SEC := 0.45
const MONSTER_INVULN_SEC := 0.14

## Отбрасывание: сила, затухание и максимальная скорость.
const KNOCKBACK_FORCE := 260.0
const KNOCKBACK_DECAY := 6.0
const KNOCKBACK_MAX_SPEED := 520.0

## Период тика статусов (DoT / оглушение), секунды.
const STATUS_TICK_SEC := 0.5

## Тип оружия / заклинания -> тип урона. Только живое оружие и заклинания.
const WEAPON_DAMAGE_TYPE: Dictionary = {
	"wooden_sword": DamageType.PHYSICAL,
	"iron_sword": DamageType.PHYSICAL,
	"mithril_sword": DamageType.PHYSICAL,
	"steel_axe": DamageType.PHYSICAL,
	"hunter_bow": DamageType.PHYSICAL,
	"obsidian_blade": DamageType.DARK,
	"spark_bolt": DamageType.FIRE,
	"flame_arc": DamageType.FIRE,
}

## Профили монстров: сопротивление типу урона (0.0..1.0), шанс наложить
## статус при ударе и тип урона атаки. Сопротивление 0.20 = урон этого типа
## снижен на 20%. Ключа defense НЕТ: у монстров нет живого def stat.
const MONSTER_PROFILES: Dictionary = {
	"shadow_hound": {
		"resistances": {DamageType.DARK: 0.25},
		"on_hit_status": StatusEffect.BLEED,
		"on_hit_chance": 0.25,
		"attack_damage_type": DamageType.PHYSICAL,
	},
	"ash_crawler": {
		"resistances": {DamageType.FIRE: 0.5, DamageType.POISON: 0.5},
		"on_hit_status": StatusEffect.POISON,
		"on_hit_chance": 0.35,
		"attack_damage_type": DamageType.POISON,
	},
	"gloam_stalker": {
		"resistances": {DamageType.DARK: 0.25},
		"on_hit_status": StatusEffect.BLEED,
		"on_hit_chance": 0.25,
		"attack_damage_type": DamageType.PHYSICAL,
	},
	"crystal_golem": {
		"resistances": {DamageType.PHYSICAL: 0.20, DamageType.FIRE: 0.20},
		"on_hit_status": StatusEffect.STUN,
		"on_hit_chance": 0.15,
		"attack_damage_type": DamageType.PHYSICAL,
	},
	"dread_miner": {
		"resistances": {DamageType.POISON: 0.30},
		"on_hit_status": StatusEffect.BLEED,
		"on_hit_chance": 0.20,
		"attack_damage_type": DamageType.PHYSICAL,
	},
	"abyss_reaver": {
		"resistances": {DamageType.DARK: 0.50, DamageType.FIRE: 0.25},
		"on_hit_status": StatusEffect.BLEED,
		"on_hit_chance": 0.30,
		"attack_damage_type": DamageType.DARK,
	},
}


static func damage_type_of(weapon_id: String) -> int:
	return int(WEAPON_DAMAGE_TYPE.get(weapon_id, DamageType.PHYSICAL))


static func status_for_damage(damage_type: int) -> int:
	return int(DAMAGE_TO_STATUS.get(damage_type, StatusEffect.NONE))


static func status_label(status_id: int) -> String:
	if not STATUS_META.has(status_id):
		return ""
	return String(STATUS_META[status_id]["label"])


static func status_tick_color(status_id: int) -> Color:
	if not STATUS_META.has(status_id):
		return Color.WHITE
	return STATUS_META[status_id]["tick_color"] as Color


static func get_damage_color(damage_type: int, is_crit: bool) -> Color:
	if is_crit:
		return Color(1.0, 0.84, 0.0)
	if DAMAGE_COLORS.has(damage_type):
		return DAMAGE_COLORS[damage_type] as Color
	return Color.WHITE


## Профиль монстра Этапа 1 (пустой словарь для неизвестного id).
static func get_monster_profile(monster_id: String) -> Dictionary:
	return (MONSTER_PROFILES.get(monster_id, {}) as Dictionary).duplicate(true)


## Сопротивления монстра типу урона ({DamageType: 0.0..1.0}).
static func monster_resistances(monster_id: String) -> Dictionary:
	return (MONSTER_PROFILES.get(monster_id, {}).get("resistances", {}) as Dictionary).duplicate()


## Тип урона атаки монстра (по умолчанию физический).
static func monster_attack_type(monster_id: String) -> int:
	return int(MONSTER_PROFILES.get(monster_id, {}).get("attack_damage_type", DamageType.PHYSICAL))


## Статус, который монстр накладывает при ударе, и его шанс.
static func monster_on_hit(monster_id: String) -> Dictionary:
	var p: Dictionary = MONSTER_PROFILES.get(monster_id, {})
	return {
		"status": int(p.get("on_hit_status", StatusEffect.NONE)),
		"chance": float(p.get("on_hit_chance", 0.0)),
	}
