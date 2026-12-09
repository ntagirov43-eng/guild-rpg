extends Node
## Progress — хранитель опыта, уровня и здоровья героя.
## Autoload «Progress», в списке ПОСЛЕ Events. class_name не добавлять (конфликт с именем автозагрузки).
## Общение только через Events:
##   слушает   — monster_killed, quest_completed, story_quest_completed (из reward берёт только "exp");
##   испускает — xp_gained(amount, source), hero_leveled_up(new_level),
##               hero_hp_changed(hp, max_hp), hero_died(killer_id) — эти 4 сигнала должны быть объявлены в Events.
## Урон и лечение героя — только apply_damage() / heal(). Файлы сейва модуль не трогает.

# ЗАГЛУШКА (40·n² + 60·n, n = уровень − 1) — подставь настоящие значения при встраивании.
# Формат: НАКОПИТЕЛЬНЫЙ опыт, с которого начинается уровень; индекс = уровень − 1.
# Ровно MAX_LEVEL значений, [0] = 0, строго по возрастанию (проверяется в _ready).
const XP_THRESHOLDS: Array[int] = [
	0,      # ур. 1
	100,    # ур. 2
	280,    # ур. 3
	540,    # ур. 4
	880,    # ур. 5
	1300,   # ур. 6
	1800,   # ур. 7
	2380,   # ур. 8
	3040,   # ур. 9
	3780,   # ур. 10
	4600,   # ур. 11
	5500,   # ур. 12
	6480,   # ур. 13
	7540,   # ур. 14
	8680,   # ур. 15
	9900,   # ур. 16
	11200,  # ур. 17
	12580,  # ур. 18
	14040,  # ур. 19
	15580,  # ур. 20
]

const MAX_LEVEL := 20
const BASE_HP := 100
const HP_PER_LEVEL := 20        # ур. 20 → 480
const BASE_DAMAGE := 10
const DAMAGE_PER_LEVEL := 2     # ур. 20 → 48

## Опыт за убийство по monster_id.
const MONSTER_XP: Dictionary = {
	"shadow_hound": 25,
	"ash_crawler": 30,
	"gloam_stalker": 55,
	"crystal_golem": 95,
	"dread_miner": 145,
	"abyss_reaver": 230,
}

var _level: int = 1
var _xp: int = 0                # всего набрано; уровень выводится из него
var _max_hp: int = BASE_HP
var _hp: int = BASE_HP
var _dead: bool = false


func _ready() -> void:
	if not _thresholds_valid():
		push_error("Progress: XP_THRESHOLDS — нужно %d значений, первое 0, строго по возрастанию." % MAX_LEVEL)
	Events.monster_killed.connect(_on_monster_killed)
	Events.quest_completed.connect(_on_quest_done)
	Events.story_quest_completed.connect(_on_quest_done)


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
	_xp = maxi(_to_int(d.get("xp"), 0), 0)
	_level = _level_for_xp(_xp)
	_max_hp = _max_hp_for(_level)
	_hp = clampi(_to_int(d.get("hp"), _max_hp), 1, _max_hp)
	_dead = false
	Events.hero_hp_changed.emit(_hp, _max_hp)


# ───── Обработчики Events ─────

func _on_monster_killed(monster_id: String, _zone_id) -> void:
	var amount: int = MONSTER_XP.get(monster_id, 0)
	if amount > 0:
		_add_xp(amount, monster_id)
	else:
		push_warning("Progress: для монстра '%s' нет опыта в MONSTER_XP." % monster_id)


## Общий обработчик quest_completed и story_quest_completed: берём только reward.exp.
func _on_quest_done(quest_id, reward) -> void:
	if not (reward is Dictionary):
		return
	var amount := _to_int(reward.get("exp"), 0)
	if amount > 0:
		_add_xp(amount, str(quest_id))


# ───── Внутренняя логика ─────

func _add_xp(amount: int, source: String) -> void:
	if _dead or amount <= 0:
		return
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


static func _max_hp_for(lvl: int) -> int:
	return BASE_HP + HP_PER_LEVEL * (lvl - 1)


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
