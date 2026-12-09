class_name MonsterHardcoreData
extends RefCounted

## Данные хардкор-монстров (Этап 2): усиленные статы 6 видов, тактики
## с замахами >= 0.5 с, модификаторы элиток, 3 фазы босса BOSS_ARENA
## и таблицы добычи с шансами 0..1. Только данные и чистые функции.
##
## АДАПТАЦИИ К ЖИВОМУ КОДУ (Muse, 2026-12-07):
##  • Алиас `const CData := CombatStatusData` из файла Gemini убран —
##    везде CombatStatusData напрямую (глобальный class_name Этапа 1).
##  • LOOT_TABLES — слияние живых таблиц: ресурсный лут MonsterStats +
##    трофеи TROPHY_LOOT (main.gd). Живой ролл — ТОЛЬКО roll_loot() здесь;
##    отдельный ролл TROPHY_LOOT в on_monster_killed убран на Этапе 2,
##    чтобы шанс трофея не дублировался (флаг 5 сверки).
##  • abyss_reaver: reaper_essence chance 0.45 -> 1.00 — в живом коде
##    TROPHY_LOOT давал эссенцию гарантированно с КАЖДОГО жнеца
##    (story_09/10 и рецепт elixir_abyss); потеря гарантии сломала бы
##    сюжет. Босс дополнительно даёт 1-2 эссенции из BOSS_LOOT_TABLE.
##  • dread_miner: добавлена кожа leather 1-2 chance 0.50 — в живом
##    MonsterStats она была в луте рудокопа, а Skinning даёт кожу только
##    с туш гончей/ползуна/сталкера (у рудокопа туши нет); без этого
##    кожа для заданий e_leather/c_leather и крафта leather_vest
##    пропадала бы из шахты.
##  • Шкуры/мясо/железы/когти животных — по-прежнему ТОЛЬКО через
##    Skinning.gd (туши), в kill-луте их нет, двойного дропа нет.
##  • defense — НОВОЕ поле Этапа 2: у монстров раньше не было защиты
##    (Этап 1: формула работала с defense=0). Входящий урон теперь
##    проходит BalanceSystem.damage_taken(amount, defense), затем
##    сопротивление типу (monster.gd apply_combat_hit).
##  • build_spawn_stats опирается на MonsterStats.get_stats как базу
##    (hp/damage/speed/exp/золото переопределены здесь) и на живые
##    current_zone/cell/spawn_id/game_day из main._spawn_monster.

# Координаты арены босса из BRIEF v9944db: abyss_rift, rect (56,24) 25x25, центр (68,36).
const BOSS_ZONE: String = "abyss_rift"
const BOSS_ARENA_RECT: Rect2i = Rect2i(56, 24, 25, 25)
const BOSS_SPAWN_CELL: Vector2i = Vector2i(68, 36)

# Параметры элитных особей на существующих точках спавна.
const ELITE_CHANCE: float = 0.20
const ELITE_HP_MULT: float = 1.65
const ELITE_DAMAGE_MULT: float = 1.35
const ELITE_DEFENSE_ADD: int = 20
const ELITE_SPEED_MULT: float = 1.08
const ELITE_XP_MULT: float = 2.0
const ELITE_GOLD_MULT: float = 2.0
const ELITE_COOLDOWN_MULT: float = 0.85
const ELITE_TINT: Color = Color(1.18, 0.94, 0.72, 1.0)
const ELITE_AURA_COLOR: Color = Color(0.98, 0.74, 0.22, 0.52)

# Усиление dread_miner по глубине яруса шахты.
const DEPTH_TIER_SCALE: Dictionary = {
	"mine_depths": 1.00,
	"mine_depth_3": 1.10,
	"mine_depth_4": 1.20,
	"mine_depth_5": 1.30,
}

# Усиленные характеристики и тактики всех 6 видов монстров.
# Все windup строго >= 0.50 с (честность хардкора).
const MONSTER_STATS: Dictionary = {
	"shadow_hound": {
		"name": "Теневая гончая",
		"level": 1,
		"hp": 75,
		"damage": 15,
		"defense": 12,
		"speed": 128.0,
		"exp": 35,
		"gold_min": 5,
		"gold_max": 9,
		"ai": {
			"aggro_range": 240.0,
			"lose_range": 380.0,
			"leash_range": 520.0,
			"attack_range": 38.0,
			"attack_cooldown": 0.95,
			"retreat_duration": 0.25,
			"special_id": &"pounce",
			"special_windup": 0.55,
			"special_cooldown": 5.0,
			"special_min_range": 52.0,
			"special_max_range": 155.0,
		},
		"special": {
			"id": &"pounce",
			"shape": &"line",
			"damage_mult": 1.45,
			"damage_type": CombatStatusData.DamageType.PHYSICAL,
			"range_px": 145.0,
			"radius_px": 30.0,
			"dash_px": 125.0,
			"status": CombatStatusData.StatusEffect.BLEED,
			"status_chance": 0.75,
			"status_duration": 4.5,
			"status_dps": 4.0,
			"knockback": 180.0,
			"color": Color(0.95, 0.30, 0.35, 0.85),
		},
	},
	"ash_crawler": {
		"name": "Пепельный ползун",
		"level": 1,
		"hp": 95,
		"damage": 18,
		"defense": 28,
		"speed": 82.0,
		"exp": 42,
		"gold_min": 7,
		"gold_max": 12,
		"shell_hp_threshold": 0.45,
		"shell_defense_bonus": 45,
		"shell_duration": 3.5,
		"shell_cooldown": 12.0,
		"ai": {
			"aggro_range": 180.0,
			"lose_range": 300.0,
			"leash_range": 360.0,
			"attack_range": 36.0,
			"attack_cooldown": 1.35,
			"retreat_duration": 0.0,
			"special_id": &"acid_spit",
			"special_windup": 0.65,
			"special_cooldown": 5.8,
			"special_min_range": 42.0,
			"special_max_range": 135.0,
		},
		"special": {
			"id": &"acid_spit",
			"shape": &"cone",
			"damage_mult": 1.35,
			"damage_type": CombatStatusData.DamageType.POISON,
			"range_px": 125.0,
			"radius_px": 56.0,
			"cone_deg": 65.0,
			"dash_px": 0.0,
			"status": CombatStatusData.StatusEffect.POISON,
			"status_chance": 0.85,
			"status_duration": 5.5,
			"status_dps": 5.0,
			"knockback": 130.0,
			"color": Color(0.42, 0.94, 0.36, 0.85),
		},
	},
	"gloam_stalker": {
		"name": "Сумеречный сталкер",
		"level": 2,
		"hp": 150,
		"damage": 26,
		"defense": 22,
		"speed": 136.0,
		"exp": 75,
		"gold_min": 12,
		"gold_max": 20,
		"ai": {
			"aggro_range": 320.0,
			"lose_range": 470.0,
			"leash_range": 580.0,
			"attack_range": 42.0,
			"attack_cooldown": 0.90,
			"retreat_duration": 0.55,
			"can_flee": true,
			"special_id": &"shadow_flurry",
			"special_windup": 0.60,
			"special_cooldown": 5.2,
			"special_min_range": 40.0,
			"special_max_range": 130.0,
		},
		"special": {
			"id": &"shadow_flurry",
			"shape": &"line",
			"damage_mult": 1.55,
			"damage_type": CombatStatusData.DamageType.DARK,
			"range_px": 120.0,
			"radius_px": 34.0,
			"dash_px": 105.0,
			"status": CombatStatusData.StatusEffect.BLEED,
			"status_chance": 0.80,
			"status_duration": 5.0,
			"status_dps": 6.0,
			"knockback": 195.0,
			"color": Color(0.76, 0.44, 1.00, 0.85),
		},
	},
	"crystal_golem": {
		"name": "Кристальный голем",
		"level": 3,
		"hp": 260,
		"damage": 36,
		"defense": 55,
		"speed": 64.0,
		"exp": 125,
		"gold_min": 20,
		"gold_max": 32,
		"ai": {
			"aggro_range": 156.0,
			"lose_range": 260.0,
			"leash_range": 290.0,
			"attack_range": 46.0,
			"attack_cooldown": 1.75,
			"retreat_duration": 0.0,
			"special_id": &"crystal_slam",
			"special_windup": 0.85,
			"special_cooldown": 6.5,
			"special_min_range": 0.0,
			"special_max_range": 92.0,
		},
		"special": {
			"id": &"crystal_slam",
			"shape": &"circle",
			"damage_mult": 1.65,
			"damage_type": CombatStatusData.DamageType.PHYSICAL,
			"range_px": 0.0,
			"radius_px": 88.0,
			"dash_px": 0.0,
			"status": CombatStatusData.StatusEffect.STUN,
			"status_chance": 0.80,
			"status_duration": 1.0,
			"status_dps": 0.0,
			"knockback": 270.0,
			"color": Color(0.45, 0.88, 1.00, 0.85),
		},
	},
	"dread_miner": {
		"name": "Проклятый рудокоп",
		"level": 4,
		"hp": 340,
		"damage": 44,
		"defense": 42,
		"speed": 92.0,
		"exp": 185,
		"gold_min": 30,
		"gold_max": 46,
		"ai": {
			"aggro_range": 210.0,
			"lose_range": 330.0,
			"leash_range": 420.0,
			"attack_range": 44.0,
			"attack_cooldown": 1.25,
			"retreat_duration": 0.0,
			"special_id": &"lantern_toss",
			"special_windup": 0.70,
			"special_cooldown": 6.0,
			"special_min_range": 48.0,
			"special_max_range": 165.0,
		},
		"special": {
			"id": &"lantern_toss",
			"shape": &"target_circle",
			"damage_mult": 1.50,
			"damage_type": CombatStatusData.DamageType.FIRE,
			"range_px": 165.0,
			"radius_px": 68.0,
			"dash_px": 0.0,
			"status": CombatStatusData.StatusEffect.BURN,
			"status_chance": 0.85,
			"status_duration": 4.5,
			"status_dps": 7.0,
			"knockback": 200.0,
			"color": Color(1.00, 0.56, 0.20, 0.85),
		},
	},
	"abyss_reaver": {
		"name": "Жнец Бездны",
		"level": 5,
		"hp": 460,
		"damage": 56,
		"defense": 58,
		"speed": 112.0,
		"exp": 290,
		"gold_min": 50,
		"gold_max": 75,
		"ai": {
			"aggro_range": 290.0,
			"lose_range": 520.0,
			"leash_range": 560.0,
			"attack_range": 52.0,
			"attack_cooldown": 1.05,
			"retreat_duration": 0.0,
			"special_id": &"rift_cleave",
			"special_windup": 0.65,
			"special_cooldown": 5.2,
			"special_min_range": 0.0,
			"special_max_range": 108.0,
		},
		"special": {
			"id": &"rift_cleave",
			"shape": &"cone",
			"damage_mult": 1.60,
			"damage_type": CombatStatusData.DamageType.DARK,
			"range_px": 105.0,
			"radius_px": 64.0,
			"cone_deg": 95.0,
			"dash_px": 24.0,
			"status": CombatStatusData.StatusEffect.BLEED,
			"status_chance": 0.80,
			"status_duration": 5.0,
			"status_dps": 8.0,
			"knockback": 245.0,
			"color": Color(0.76, 0.36, 1.00, 0.90),
		},
	},
}

# --- Параметры 3-фазного босса abyss_reaver в BOSS_ARENA ---
const BOSS_STATS: Dictionary = {
	"name": "Владыка Разлома — Жнец Бездны",
	"level": 6,
	"hp": 1200,
	"damage": 64,
	"defense": 65,
	"speed": 118.0,
	"exp": 950,
	"gold_min": 180,
	"gold_max": 240,
	"phase2_hp_ratio": 0.65,
	"phase3_hp_ratio": 0.30,
	"phase3_speed_mult": 1.25,
	"phase3_exhaust_sec": 1.40,
}

# Способности босса по фазам (все замахи строго >= 0.55 с).
const BOSS_SKILLS: Dictionary = {
	&"boss_cleave": {
		"id": &"boss_cleave",
		"shape": &"cone",
		"windup": 0.65,
		"cooldown": 3.8,
		"damage_mult": 1.50,
		"damage_type": CombatStatusData.DamageType.DARK,
		"range_px": 115.0,
		"radius_px": 70.0,
		"cone_deg": 105.0,
		"dash_px": 28.0,
		"status": CombatStatusData.StatusEffect.BLEED,
		"status_chance": 0.85,
		"status_duration": 5.0,
		"status_dps": 8.0,
		"knockback": 250.0,
		"color": Color(0.78, 0.35, 1.00, 0.90),
	},
	&"boss_thrust": {
		"id": &"boss_thrust",
		"shape": &"line",
		"windup": 0.55,
		"cooldown": 4.4,
		"damage_mult": 1.45,
		"damage_type": CombatStatusData.DamageType.PHYSICAL,
		"range_px": 160.0,
		"radius_px": 34.0,
		"dash_px": 145.0,
		"status": CombatStatusData.StatusEffect.BLEED,
		"status_chance": 0.75,
		"status_duration": 4.5,
		"status_dps": 7.0,
		"knockback": 220.0,
		"color": Color(0.95, 0.32, 0.45, 0.90),
	},
	&"boss_ring": {
		"id": &"boss_ring",
		"shape": &"circle",
		"windup": 0.80,
		"cooldown": 5.5,
		"damage_mult": 1.75,
		"damage_type": CombatStatusData.DamageType.FIRE,
		"range_px": 0.0,
		"radius_px": 124.0,
		"dash_px": 0.0,
		"status": CombatStatusData.StatusEffect.BURN,
		"status_chance": 0.90,
		"status_duration": 5.0,
		"status_dps": 9.0,
		"knockback": 290.0,
		"color": Color(1.00, 0.46, 0.22, 0.90),
	},
	&"boss_nova": {
		"id": &"boss_nova",
		"shape": &"target_circle",
		"windup": 0.75,
		"cooldown": 4.8,
		"damage_mult": 1.65,
		"damage_type": CombatStatusData.DamageType.DARK,
		"range_px": 240.0,
		"radius_px": 78.0,
		"dash_px": 0.0,
		"status": CombatStatusData.StatusEffect.STUN,
		"status_chance": 0.70,
		"status_duration": 0.9,
		"status_dps": 0.0,
		"knockback": 230.0,
		"color": Color(0.62, 0.30, 1.00, 0.92),
	},
	&"boss_triple_rush": {
		"id": &"boss_triple_rush",
		"shape": &"line",
		"windup": 0.55,
		"cooldown": 6.2,
		"damage_mult": 1.40,
		"damage_type": CombatStatusData.DamageType.DARK,
		"range_px": 180.0,
		"radius_px": 36.0,
		"dash_px": 160.0,
		"repeat_count": 3,
		"status": CombatStatusData.StatusEffect.BLEED,
		"status_chance": 0.80,
		"status_duration": 5.0,
		"status_dps": 9.0,
		"knockback": 240.0,
		"color": Color(1.00, 0.24, 0.58, 0.92),
	},
	&"boss_cataclysm": {
		"id": &"boss_cataclysm",
		"shape": &"circle",
		"windup": 0.85,
		"cooldown": 7.0,
		"damage_mult": 2.00,
		"damage_type": CombatStatusData.DamageType.DARK,
		"range_px": 0.0,
		"radius_px": 138.0,
		"dash_px": 0.0,
		"status": CombatStatusData.StatusEffect.BURN,
		"status_chance": 1.00,
		"status_duration": 5.0,
		"status_dps": 10.0,
		"knockback": 320.0,
		"color": Color(0.95, 0.22, 0.88, 0.95),
	},
}

# --- Таблицы добычи при убийстве (только существующие ID из BRIEF) ---
# Слияние живых таблиц: ресурсный лут MonsterStats + трофеи TROPHY_LOOT.
# Шкуры/мясо/железы/когти животных добываются через Skinning.gd.
const LOOT_TABLES: Dictionary = {
	"shadow_hound": [
		{"id": "hound_fang", "min": 1, "max": 1, "chance": 0.28, "trophy": true},
		{"id": "crystal", "min": 1, "max": 1, "chance": 0.12, "trophy": false},
		{"id": "health_potion", "min": 1, "max": 1, "chance": 0.08, "trophy": false},
	],
	"ash_crawler": [
		{"id": "ore", "min": 1, "max": 1, "chance": 0.45, "trophy": false},
		{"id": "gold_ore", "min": 1, "max": 1, "chance": 0.30, "trophy": false},
		{"id": "torch_resin", "min": 1, "max": 1, "chance": 0.15, "trophy": false},
	],
	"gloam_stalker": [
		{"id": "crystal", "min": 1, "max": 1, "chance": 0.42, "trophy": false},
		{"id": "health_potion", "min": 1, "max": 1, "chance": 0.12, "trophy": false},
	],
	"crystal_golem": [
		{"id": "crystal", "min": 1, "max": 3, "chance": 0.85, "trophy": false},
		{"id": "stone", "min": 2, "max": 3, "chance": 0.60, "trophy": false},
		{"id": "gold_ore", "min": 1, "max": 2, "chance": 0.45, "trophy": false},
		{"id": "golem_core", "min": 1, "max": 1, "chance": 0.25, "trophy": true},
	],
	"dread_miner": [
		{"id": "gold_ore", "min": 1, "max": 3, "chance": 0.85, "trophy": false},
		{"id": "ore", "min": 1, "max": 2, "chance": 0.50, "trophy": false},
		{"id": "crystal", "min": 1, "max": 1, "chance": 0.35, "trophy": false},
		{"id": "leather", "min": 1, "max": 2, "chance": 0.50, "trophy": false},
		{"id": "miner_lamp", "min": 1, "max": 1, "chance": 0.35, "trophy": true},
	],
	"abyss_reaver": [
		{"id": "crystal", "min": 2, "max": 4, "chance": 0.90, "trophy": false},
		{"id": "gold_ore", "min": 2, "max": 3, "chance": 0.75, "trophy": false},
		{"id": "leather", "min": 2, "max": 2, "chance": 0.60, "trophy": false},
		{"id": "reaper_essence", "min": 1, "max": 1, "chance": 1.00, "trophy": true},
	],
}

# Гарантированные бонусы элитных особей сверх базовой таблицы.
const ELITE_BONUS_LOOT: Dictionary = {
	"shadow_hound": [{"id": "hound_fang", "min": 1, "max": 1, "chance": 1.00}, {"id": "crystal", "min": 1, "max": 1, "chance": 0.50}],
	"ash_crawler": [{"id": "gold_ore", "min": 1, "max": 1, "chance": 1.00}, {"id": "ore", "min": 1, "max": 2, "chance": 1.00}],
	"gloam_stalker": [{"id": "crystal", "min": 1, "max": 2, "chance": 1.00}, {"id": "greater_potion", "min": 1, "max": 1, "chance": 0.35}],
	"crystal_golem": [{"id": "golem_core", "min": 1, "max": 1, "chance": 1.00}, {"id": "crystal", "min": 2, "max": 3, "chance": 1.00}],
	"dread_miner": [{"id": "miner_lamp", "min": 1, "max": 1, "chance": 1.00}, {"id": "gold_ore", "min": 2, "max": 3, "chance": 1.00}],
	"abyss_reaver": [{"id": "reaper_essence", "min": 1, "max": 1, "chance": 1.00}, {"id": "crystal", "min": 2, "max": 3, "chance": 1.00}],
}

# Гарантированная добыча 3-фазного босса BOSS_ARENA.
const BOSS_LOOT_TABLE: Array = [
	{"id": "reaper_essence", "min": 1, "max": 2, "chance": 1.00},
	{"id": "crystal", "min": 4, "max": 6, "chance": 1.00},
	{"id": "gold_ore", "min": 3, "max": 5, "chance": 1.00},
	{"id": "greater_potion", "min": 1, "max": 2, "chance": 0.80},
]

static func is_boss_spawn(zone_id: String, cell: Vector2i, monster_id: String) -> bool:
	return zone_id == BOSS_ZONE and monster_id == "abyss_reaver" and BOSS_ARENA_RECT.has_point(cell)

## Детерминированный бросок элитности на игровой день: перезаход в зону
## не позволяет бесконечно «перекручивать» элитку на одной точке спавна.
static func roll_is_elite(zone_id: String, spawn_id: String, game_day: int, is_boss: bool) -> bool:
	if is_boss or spawn_id == "":
		return false
	var h: int = absi(hash("%s|%s|%d" % [zone_id, spawn_id, game_day]))
	return (float(h % 10000) / 10000.0) < ELITE_CHANCE

## Собирает итоговый словарь статов для monster.setup().
static func build_spawn_stats(
	monster_id: String,
	base_stats: Dictionary,
	zone_id: String,
	cell: Vector2i,
	spawn_id: String,
	game_day: int
) -> Dictionary:
	var out: Dictionary = base_stats.duplicate(true)
	var is_boss: bool = is_boss_spawn(zone_id, cell, monster_id)
	var is_elite: bool = roll_is_elite(zone_id, spawn_id, game_day, is_boss)
	var cfg: Dictionary = BOSS_STATS if is_boss else MONSTER_STATS.get(monster_id, {})

	if not cfg.is_empty():
		var depth_mult: float = float(DEPTH_TIER_SCALE.get(zone_id, 1.0)) if (monster_id == "dread_miner" and not is_boss) else 1.0
		out["id"] = monster_id
		out["name"] = String(cfg["name"])
		out["level"] = int(cfg["level"])
		out["hp"] = roundi(float(cfg["hp"]) * depth_mult)
		out["damage"] = roundi(float(cfg["damage"]) * depth_mult)
		out["defense"] = roundi(float(cfg["defense"]) * depth_mult)
		out["speed"] = float(cfg["speed"])
		out["exp"] = roundi(float(cfg["exp"]) * depth_mult)
		out["gold_min"] = roundi(float(cfg["gold_min"]) * depth_mult)
		out["gold_max"] = roundi(float(cfg["gold_max"]) * depth_mult)

	out["is_boss"] = is_boss
	out["is_elite"] = is_elite
	out["zone_id"] = zone_id

	if is_elite:
		out["name"] = "★ Элитный: " + String(out.get("name", monster_id))
		out["level"] = int(out.get("level", 1)) + 1
		out["hp"] = roundi(float(out.get("hp", 50)) * ELITE_HP_MULT)
		out["damage"] = roundi(float(out.get("damage", 10)) * ELITE_DAMAGE_MULT)
		out["defense"] = int(out.get("defense", 0)) + ELITE_DEFENSE_ADD
		out["speed"] = float(out.get("speed", 85.0)) * ELITE_SPEED_MULT
		out["exp"] = roundi(float(out.get("exp", 30)) * ELITE_XP_MULT)
		out["gold_min"] = roundi(float(out.get("gold_min", 5)) * ELITE_GOLD_MULT)
		out["gold_max"] = roundi(float(out.get("gold_max", 10)) * ELITE_GOLD_MULT)

	return out

static func get_ai_overrides(monster_id: String, is_elite: bool) -> Dictionary:
	var cfg: Dictionary = MONSTER_STATS.get(monster_id, {})
	var ai_cfg: Dictionary = Dictionary(cfg.get("ai", {})).duplicate(true)
	if is_elite and ai_cfg.has("special_cooldown"):
		ai_cfg["special_cooldown"] = maxf(2.5, float(ai_cfg["special_cooldown"]) * ELITE_COOLDOWN_MULT)
	return ai_cfg

static func get_special_attack(monster_id: String) -> Dictionary:
	var cfg: Dictionary = MONSTER_STATS.get(monster_id, {})
	return Dictionary(cfg.get("special", {})).duplicate(true)

static func roll_loot(
	monster_id: String,
	is_elite: bool,
	is_boss: bool,
	rng: RandomNumberGenerator,
	trophy_bonus: float = 0.0
) -> Dictionary:
	var gen: RandomNumberGenerator = rng if rng != null else RandomNumberGenerator.new()
	var drops: Dictionary = {}
	if is_boss:
		_roll_entries(BOSS_LOOT_TABLE, gen, 0.0, drops)
		return drops
	_roll_entries(LOOT_TABLES.get(monster_id, []), gen, trophy_bonus, drops)
	if is_elite:
		_roll_entries(ELITE_BONUS_LOOT.get(monster_id, []), gen, 0.0, drops)
	return drops

static func roll_gold(monster_id: String, is_elite: bool, is_boss: bool, zone_id: String, rng: RandomNumberGenerator) -> int:
	var gen: RandomNumberGenerator = rng if rng != null else RandomNumberGenerator.new()
	var cfg: Dictionary = BOSS_STATS if is_boss else MONSTER_STATS.get(monster_id, {})
	if cfg.is_empty():
		return 0
	var depth_mult: float = float(DEPTH_TIER_SCALE.get(zone_id, 1.0)) if (monster_id == "dread_miner" and not is_boss) else 1.0
	var mult: float = (ELITE_GOLD_MULT if is_elite else 1.0) * depth_mult
	var lo: int = maxi(1, roundi(float(cfg["gold_min"]) * mult))
	var hi: int = maxi(lo, roundi(float(cfg["gold_max"]) * mult))
	return gen.randi_range(lo, hi)

static func _roll_entries(entries: Array, rng: RandomNumberGenerator, trophy_bonus: float, out: Dictionary) -> void:
	for entry_var: Variant in entries:
		var entry: Dictionary = entry_var
		var chance: float = float(entry["chance"])
		if bool(entry.get("trophy", false)):
			chance = minf(1.0, chance + trophy_bonus)
		if rng.randf() <= chance:
			var qty: int = rng.randi_range(int(entry["min"]), int(entry["max"]))
			var item_id: String = String(entry["id"])
			out[item_id] = int(out.get(item_id, 0)) + qty
