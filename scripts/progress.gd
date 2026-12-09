extends Node
## Progress — хранитель опыта, уровня и здоровья героя.
## Autoload «Progress», в списке ПОСЛЕ Events. class_name не добавлять (конфликт с именем автозагрузки).
## Общение только через Events (все сигналы уже объявлены в events.gd):
##   слушает   — monster_killed, quest_completed, story_quest_completed (из reward берёт "exp", у сюжета — "xp");
##   испускает — xp_gained(amount, source: StringName), hero_leveled_up(new_level),
##               hero_hp_changed(hp, max_hp), hero_died(killer_id).
## Урон и лечение героя — только apply_damage() / heal(). Файлы сейва модуль не трогает.
##
## ИНТЕГРАЦИЯ (Muse, 2026-12-06): пороги — настоящая кривая BalanceSystem
## (XP_TO_NEXT_LEVEL «до следующего» Gemini), здесь — её накопительные суммы
## (BalanceSystem.total_xp_for_level): уровень 20 достигается на 464840 XP.
## Формат: НАКОПИТЕЛЬНЫЙ опыт, с которого начинается уровень; индекс = уровень − 1.
## Ровно MAX_LEVEL значений, [0] = 0, строго по возрастанию (проверяется в _ready).
const XP_THRESHOLDS: Array[int] = [
	0,      # ур. 1
	100,    # ур. 2
	370,    # ур. 3
	900,    # ур. 4
	1790,   # ур. 5
	3200,   # ур. 6
	5320,   # ур. 7
	8400,   # ур. 8
	12780,  # ур. 9
	18900,  # ур. 10
	27360,  # ур. 11
	38940,  # ур. 12
	54660,  # ур. 13
	75860,  # ур. 14
	104300, # ур. 15
	142280, # ур. 16
	192800, # ур. 17
	259760, # ур. 18
	348240, # ур. 19
	464840, # ур. 20
]

const MAX_LEVEL := 20
const BASE_HP := 100
const HP_PER_LEVEL := 20        # ур. 20 → 480
const BASE_DAMAGE := 10
const DAMAGE_PER_LEVEL := 2     # ур. 20 → 48

## Опыт за убийство по monster_id (Этап 2: усиленные значения =
## MonsterHardcoreData.MONSTER_STATS[*].exp; элитка x2 и босс 950 —
## надбавкой из main.on_monster_killed, сигнал несёт только monster_id).
const MONSTER_XP: Dictionary = {
	"shadow_hound": 35,
	"ash_crawler": 42,
	"gloam_stalker": 75,
	"crystal_golem": 125,
	"dread_miner": 185,
	"abyss_reaver": 290,
}

var _level: int = 1
var _xp: int = 0                # всего набрано; уровень выводится из него
var _max_hp: int = BASE_HP
var _hp: int = BASE_HP
var _dead: bool = false
## Временный бонус к макс. HP от эффектов (рагу охотника и т.п.) — его величину
## считает main (баффы живут там) и сообщает сюда через set_max_hp_bonus().
var _bonus_max_hp: int = 0
## Бонусы древа навыков (кэш по skill_bonuses_changed): макс. HP — постоянный
## вклад в потолок, xp_bonus_pct — множитель всего входящего опыта.
var _skill_max_hp: int = 0
var _xp_bonus_pct: float = 0.0


func _ready() -> void:
	if not _thresholds_valid():
		push_error("Progress: XP_THRESHOLDS — нужно %d значений, первое 0, строго по возрастанию." % MAX_LEVEL)
	Events.monster_killed.connect(_on_monster_killed)
	Events.quest_completed.connect(_on_quest_done)
	Events.story_quest_completed.connect(_on_quest_done)
	Events.skill_bonuses_changed.connect(_on_skill_bonuses_changed)


# ───── Чтение состояния ─────

func get_level() -> int: return _level
func get_xp() -> int: return _xp
func get_hp() -> int: return _hp
func get_max_hp() -> int: return _max_hp
func is_alive() -> bool: return not _dead


## Базовый урон героя: 10 на 1-м уровне, +2 за уровень.
func get_base_damage() -> int:
	return BASE_DAMAGE + DAMAGE_PER_LEVEL * (_level - 1)


## Сколько опыта осталось до следующего уровня (0 на максимальном).
func xp_to_next_level() -> int:
	if _level >= MAX_LEVEL:
		return 0
	return XP_THRESHOLDS[_level] - _xp


## Заполнение полосы опыта текущего уровня, 0..1 (на максимальном уровне — 1).
func get_level_progress() -> float:
	if _level >= MAX_LEVEL:
		return 1.0
	var start: int = XP_THRESHOLDS[_level - 1]
	return clampf(float(_xp - start) / float(XP_THRESHOLDS[_level] - start), 0.0, 1.0)


# ───── Точки входа для main (событийного сигнала «дай опыт» в Events нет) ─────

## Прямое начисление опыта (адаптер main.add_xp и тесты).
func gain_xp(amount: int, source: StringName) -> void:
	_add_xp(amount, source)


## Временный бонус к макс. HP от эффектов: пересчёт потолка и зажим текущего HP.
func set_max_hp_bonus(bonus: int) -> void:
	var b: int = maxi(bonus, 0)
	if b == _bonus_max_hp:
		return
	_bonus_max_hp = b
	_max_hp = _max_hp_for(_level)
	if _hp > _max_hp:
		_hp = _max_hp
	Events.hero_hp_changed.emit(_hp, _max_hp)


# ───── Урон и лечение (единственная точка изменения HP) ─────

func apply_damage(amount: int, killer_id: String) -> void:
	if amount < 0:
		push_warning("Progress.apply_damage: отрицательный урон игнорируется (для лечения — heal).")
	if _dead or amount <= 0:
		return
	_hp = maxi(_hp - amount, 0)
	Events.hero_hp_changed.emit(_hp, _max_hp)
	if _hp == 0:
		_dead = true
		Events.hero_died.emit(killer_id)


func heal(amount: int) -> void:
	if amount < 0:
		push_warning("Progress.heal: отрицательное лечение игнорируется (для урона — apply_damage).")
	if _dead or amount <= 0 or _hp >= _max_hp:
		return
	_hp = mini(_hp + amount, _max_hp)
	Events.hero_hp_changed.emit(_hp, _max_hp)


# ───── Сейв ─────

func save_data() -> Dictionary:
	if _dead:
		push_warning("Progress.save_data() при мёртвом герое — сейв при смерти трогать нельзя.")
	# level справочный (например, для слотов сейва); при загрузке уровень выводится из xp.
	return {"level": _level, "xp": _xp, "hp": _hp}


## load_data({}) = новая игра (уровень 1, 0 опыта, полное здоровье).
func load_data(d: Dictionary) -> void:
	_bonus_max_hp = 0
	if d.is_empty():
		_skill_max_hp = 0
		_xp_bonus_pct = 0.0
	_xp = maxi(_to_int(d.get("xp"), 0), 0)
	_level = _level_for_xp(_xp)
	_max_hp = _max_hp_for(_level)
	_hp = clampi(_to_int(d.get("hp"), _max_hp), 1, _max_hp)
	_dead = false
	Events.hero_hp_changed.emit(_hp, _max_hp)


# ───── Обработчики Events ─────

func _on_monster_killed(monster_id: String, _zone_id: String, _world_pos: Vector2) -> void:
	var amount: int = MONSTER_XP.get(monster_id, 0)
	if amount > 0:
		_add_xp(amount, StringName(monster_id))
	else:
		push_warning("Progress: для монстра '%s' нет опыта в MONSTER_XP." % monster_id)


## Общий обработчик quest_completed и story_quest_completed: берём опыт из reward.
## Доска (GuildSystem) пишет ключ "exp", сюжет (StoryQuests) — ключ "xp".
func _on_quest_done(quest_id, reward) -> void:
	if not (reward is Dictionary):
		return
	var amount := _to_int(reward.get("exp", reward.get("xp", 0)), 0)
	if amount > 0:
		_add_xp(amount, StringName(str(quest_id)))


# ───── Внутренняя логика ─────

func _on_skill_bonuses_changed(bonuses: Dictionary) -> void:
	_xp_bonus_pct = float(bonuses.get(&"xp_bonus_pct", 0.0))
	var new_skill_hp := int(float(bonuses.get(&"max_hp", 0.0)))
	if new_skill_hp != _skill_max_hp:
		_skill_max_hp = new_skill_hp
		_max_hp = _max_hp_for(_level)
		if _hp > _max_hp:
			_hp = _max_hp
		Events.hero_hp_changed.emit(_hp, _max_hp)


func _add_xp(amount: int, source: StringName) -> void:
	if _dead or amount <= 0:
		return
	if _xp_bonus_pct > 0.0:
		amount = maxi(1, roundi(float(amount) * (1.0 + _xp_bonus_pct)))
	_xp += amount
	Events.xp_gained.emit(amount, source)
	while _level < MAX_LEVEL and _xp >= XP_THRESHOLDS[_level]:
		_level_up()


func _level_up() -> void:
	_level += 1
	_max_hp = _max_hp_for(_level)
	_hp = mini(_hp + HP_PER_LEVEL, _max_hp)  # текущее HP растёт на ту же величину, без полного лечения
	Events.hero_leveled_up.emit(_level)
	Events.hero_hp_changed.emit(_hp, _max_hp)


func _max_hp_for(lvl: int) -> int:
	return BASE_HP + HP_PER_LEVEL * (lvl - 1) + _bonus_max_hp + _skill_max_hp


static func _level_for_xp(total_xp: int) -> int:
	var lvl := 1
	while lvl < MAX_LEVEL and total_xp >= XP_THRESHOLDS[lvl]:
		lvl += 1
	return lvl


static func _to_int(v: Variant, fallback: int) -> int:
	return int(v) if (typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT) else fallback


static func _thresholds_valid() -> bool:
	if XP_THRESHOLDS.size() != MAX_LEVEL or XP_THRESHOLDS[0] != 0:
		return false
	for i in range(1, XP_THRESHOLDS.size()):
		if XP_THRESHOLDS[i] <= XP_THRESHOLDS[i - 1]:
			return false
	return true
