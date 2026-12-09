class_name MonsterAI
extends RefCounted
## Чистый логический ИИ-компонент для монстров зоны «Тёмные земли» (Godot 4).
## Не привязан к узлам и не двигает монстра сам — возвращает решение на текущий кадр.

signal healed

# Этап 2: WINDUP — замах спец-атаки (телеграф виден, монстр стоит).
# Стан прерывает WINDUP (apply_stun); обычный удар — нет.
enum State {
	IDLE,
	PATROL,
	CHASE,
	ATTACK,
	RETREAT,
	RETURN,
	FLEE,
	STUNNED,
	WINDUP,
}

# Дистанции рассчитаны под тайл 32 px и скорости монстров: быстрые покрывают больше тайлов в погоне,
# у голема минимальный обзор и короткая привязка, у сталкера максимальный обзор, у босса снят поводок.
const MONSTER_PRESETS: Dictionary = {
	"shadow_hound": {
		"aggro_range": 220.0,
		"lose_range": 340.0,
		"leash_range": 480.0,
		"attack_range": 36.0,
		"attack_cooldown": 0.9,
		"patrol_radius": 140.0,
		"retreat_duration": 0.0,
		"can_flee": false,
		"flee_hp_threshold": 0.25,
		"flee_duration": 2.0,
	},
	"ash_crawler": {
		"aggro_range": 160.0,
		"lose_range": 260.0,
		"leash_range": 320.0,
		"attack_range": 34.0,
		"attack_cooldown": 1.3,
		"patrol_radius": 96.0,
		"retreat_duration": 0.0,
		"can_flee": false,
		"flee_hp_threshold": 0.25,
		"flee_duration": 2.0,
	},
	"gloam_stalker": {
		"aggro_range": 320.0,
		"lose_range": 460.0,
		"leash_range": 560.0,
		"attack_range": 40.0,
		"attack_cooldown": 0.85,
		"patrol_radius": 180.0,
		"retreat_duration": 0.5,
		"can_flee": true,
		"flee_hp_threshold": 0.25,
		"flee_duration": 2.0,
	},
	"crystal_golem": {
		"aggro_range": 128.0,
		"lose_range": 220.0,
		"leash_range": 240.0,
		"attack_range": 44.0,
		"attack_cooldown": 1.8,
		"patrol_radius": 64.0,
		"retreat_duration": 0.0,
		"can_flee": false,
		"flee_hp_threshold": 0.25,
		"flee_duration": 2.0,
	},
	"dread_miner": {
		"aggro_range": 192.0,
		"lose_range": 300.0,
		"leash_range": 384.0,
		"attack_range": 42.0,
		"attack_cooldown": 1.2,
		"patrol_radius": 112.0,
		"retreat_duration": 0.0,
		"can_flee": false,
		"flee_hp_threshold": 0.25,
		"flee_duration": 2.0,
	},
	"abyss_reaver": {
		"aggro_range": 288.0,
		"lose_range": 640.0,
		"leash_range": INF,
		"attack_range": 52.0,
		"attack_cooldown": 1.0,
		"patrol_radius": 128.0,
		"retreat_duration": 0.0,
		"can_flee": false,
		"flee_hp_threshold": 0.25,
		"flee_duration": 2.0,
	},
}

const PATROL_SPEED_MULT: float = 0.45
const RETURN_SPEED_MULT: float = 0.80
const FULL_SPEED_MULT: float = 1.0
const ARRIVAL_EPSILON: float = 8.0
const IDLE_PAUSE_MIN: float = 0.6
const IDLE_PAUSE_MAX: float = 1.5

var _monster_id: String = "dread_miner"
var _spawn_pos: Vector2 = Vector2.ZERO
var _params: Dictionary = {}

var _state: int = State.PATROL
var _state_before_stun: int = State.PATROL
var _patrol_target: Vector2 = Vector2.ZERO

var _attack_timer: float = 0.0
var _state_timer: float = 0.0
var _stun_timer: float = 0.0
var _has_fled: bool = false

# Этап 2: спец-атака вида (MonsterHardcoreData.get_special_attack) и её
# параметры ИИ (get_ai_overrides: дистанции, кулдауны). Замах — State.WINDUP.
var _special: Dictionary = {}
var _special_ai: Dictionary = {}
var _special_cd: float = 0.0
var _windup_left: float = 0.0
var _windup_total: float = 0.0
var _windup_skill: Dictionary = {}
var _windup_dir: Vector2 = Vector2.DOWN
var _windup_target: Vector2 = Vector2.ZERO


func _init() -> void:
	_params = MONSTER_PRESETS["dread_miner"].duplicate()


## Инициализирует монстра по id из таблицы и запоминает точку спавна.
func setup(monster_id: String, spawn_position: Vector2) -> void:
	_spawn_pos = spawn_position
	if MONSTER_PRESETS.has(monster_id):
		_monster_id = monster_id
		_params = MONSTER_PRESETS[monster_id].duplicate()
	else:
		push_warning("MonsterAI: неизвестный monster_id '%s', применены параметры dread_miner." % monster_id)
		_monster_id = "dread_miner"
		_params = MONSTER_PRESETS["dread_miner"].duplicate()
	reset()


## Переопределяет любой параметр поведения (aggro_range, attack_cooldown и т.д.).
func set_param(name: String, value: Variant) -> void:
	if not _params.has(name):
		push_warning("MonsterAI: параметр '%s' отсутствует в пресете, добавлен вручную." % name)
	_params[name] = value


## Этап 2: спец-атака вида и её параметры ИИ (MonsterHardcoreData).
## Из ai_cfg применяются только ключи, уже есть в пресете (aggro_range,
## attack_cooldown и т.д.); special_* (windup/cooldown/min/max_range)
## хранятся отдельно и пресета не касаются.
func set_special(special: Dictionary, ai_cfg: Dictionary) -> void:
	_special = special.duplicate(true)
	_special_ai = ai_cfg.duplicate(true)
	for key in ai_cfg.keys():
		if _params.has(String(key)):
			_params[String(key)] = ai_cfg[key]
	_special_cd = 0.0
	_clear_windup()


## Накладывает оглушение извне; более короткий стан не перебивает текущий.
## Этап 2: стан прерывает замах спец-атаки (WINDUP сбрасывается, после
## стана монстр возвращается в CHASE, а не в прерванный замах).
func apply_stun(duration: float) -> void:
	if duration <= 0.0:
		return
	if _state == State.WINDUP:
		_clear_windup()
		_state_before_stun = State.CHASE
		_state = State.STUNNED
	elif _state != State.STUNNED:
		_state_before_stun = _state
		_state = State.STUNNED
	_stun_timer = maxf(_stun_timer, duration)


## Возвращает текущее состояние (значение из enum State).
func get_state() -> int:
	return _state


## Полный сброс состояния к патрулированию от точки спавна.
func reset() -> void:
	_state = State.PATROL
	_state_before_stun = State.PATROL
	_attack_timer = 0.0
	_state_timer = 0.0
	_stun_timer = 0.0
	_has_fled = false
	_special_cd = 0.0
	_clear_windup()
	_pick_patrol_target()


## Главный тик ИИ. Вызывается каждый физический кадр.
func update(
	delta: float,
	self_pos: Vector2,
	self_hp_fraction: float,
	target_pos: Vector2,
	target_alive: bool
) -> Dictionary:
	var dt: float = maxf(delta, 0.0)
	_attack_timer = maxf(0.0, _attack_timer - dt)
	_special_cd = maxf(0.0, _special_cd - dt)

	# Обработка оглушения имеет высший приоритет.
	if _state == State.STUNNED:
		_stun_timer -= dt
		if _stun_timer > 0.0:
			return _decision(State.STUNNED, Vector2.ZERO, false, 0.0)
		_stun_timer = 0.0
		_recover_from_stun(self_pos, target_pos, target_alive)

	match _state:
		State.IDLE:
			return _step_idle(dt, self_pos, target_pos, target_alive)
		State.PATROL:
			return _step_patrol(self_pos, target_pos, target_alive)
		State.CHASE:
			return _step_chase(self_pos, self_hp_fraction, target_pos, target_alive)
		State.ATTACK:
			return _step_attack(self_pos, self_hp_fraction, target_pos, target_alive)
		State.WINDUP:
			return _step_windup(dt, self_pos, target_pos, target_alive)
		State.RETREAT:
			return _step_retreat(dt, self_pos, self_hp_fraction, target_pos, target_alive)
		State.FLEE:
			return _step_flee(dt, self_pos, target_pos, target_alive)
		State.RETURN:
			return _step_return(self_pos)
		_:
			_state = State.PATROL
			return _decision(State.PATROL, Vector2.ZERO, false, 0.0)


func _step_idle(dt: float, self_pos: Vector2, target_pos: Vector2, target_alive: bool) -> Dictionary:
	if _can_aggro(self_pos, target_pos, target_alive):
		_state = State.CHASE
		return _decision(State.CHASE, _dir_to(self_pos, target_pos), false, FULL_SPEED_MULT)

	_state_timer -= dt
	if _state_timer <= 0.0 and float(_params["patrol_radius"]) > ARRIVAL_EPSILON:
		_pick_patrol_target()
		_state = State.PATROL
		return _decision(State.PATROL, _dir_to(self_pos, _patrol_target), false, PATROL_SPEED_MULT)

	return _decision(State.IDLE, Vector2.ZERO, false, 0.0)


func _step_patrol(self_pos: Vector2, target_pos: Vector2, target_alive: bool) -> Dictionary:
	if _can_aggro(self_pos, target_pos, target_alive):
		_state = State.CHASE
		return _decision(State.CHASE, _dir_to(self_pos, target_pos), false, FULL_SPEED_MULT)

	if float(_params["patrol_radius"]) <= ARRIVAL_EPSILON:
		_state = State.IDLE
		return _decision(State.IDLE, Vector2.ZERO, false, 0.0)

	# При достижении точки патруля — короткая пауза в IDLE перед выбором следующей.
	if self_pos.distance_to(_patrol_target) <= ARRIVAL_EPSILON:
		_state = State.IDLE
		_state_timer = randf_range(IDLE_PAUSE_MIN, IDLE_PAUSE_MAX)
		return _decision(State.IDLE, Vector2.ZERO, false, 0.0)

	return _decision(State.PATROL, _dir_to(self_pos, _patrol_target), false, PATROL_SPEED_MULT)


func _step_chase(
	self_pos: Vector2,
	self_hp_fraction: float,
	target_pos: Vector2,
	target_alive: bool
) -> Dictionary:
	if not target_alive or _should_leash_or_lose(self_pos, target_pos):
		_state = State.RETURN
		return _decision(State.RETURN, _dir_to(self_pos, _spawn_pos), false, RETURN_SPEED_MULT)

	if _try_start_flee(self_hp_fraction):
		return _decision(State.FLEE, _dir_away(self_pos, target_pos), false, FULL_SPEED_MULT)

	if self_pos.distance_to(target_pos) < float(_params["attack_range"]):
		_state = State.ATTACK
		return _step_attack(self_pos, self_hp_fraction, target_pos, target_alive)

	# Этап 2: в окне спец-атаки — начать замах вместо сближения.
	if _try_start_special_windup(self_pos, target_pos, target_alive):
		return _windup_decision()

	return _decision(State.CHASE, _dir_to(self_pos, target_pos), false, FULL_SPEED_MULT)


func _step_attack(
	self_pos: Vector2,
	self_hp_fraction: float,
	target_pos: Vector2,
	target_alive: bool
) -> Dictionary:
	if not target_alive or _should_leash_or_lose(self_pos, target_pos):
		_state = State.RETURN
		return _decision(State.RETURN, _dir_to(self_pos, _spawn_pos), false, RETURN_SPEED_MULT)

	if _try_start_flee(self_hp_fraction):
		return _decision(State.FLEE, _dir_away(self_pos, target_pos), false, FULL_SPEED_MULT)

	if self_pos.distance_to(target_pos) >= float(_params["attack_range"]):
		_state = State.CHASE
		return _decision(State.CHASE, _dir_to(self_pos, target_pos), false, FULL_SPEED_MULT)

	# Этап 2: спец-атака важнее обычного удара, если её окно открыто.
	if _try_start_special_windup(self_pos, target_pos, target_alive):
		return _windup_decision()

	var want_attack: bool = false
	if _attack_timer <= 0.0:
		want_attack = true
		_attack_timer = float(_params["attack_cooldown"])
		# У gloam_stalker (или при заданном retreat_duration) — отскок сразу после удара.
		var retreat_time: float = float(_params["retreat_duration"])
		if retreat_time > 0.0:
			_state = State.RETREAT
			_state_timer = retreat_time

	return _decision(State.ATTACK, Vector2.ZERO, want_attack, 0.0)


## Этап 2 — замах спец-атаки: монстр стоит (скорость 0), виден телеграф.
## Завершение замаха — решение с execute_special (исполняет monster.gd).
func _step_windup(dt: float, self_pos: Vector2, target_pos: Vector2, target_alive: bool) -> Dictionary:
	if not target_alive:
		_clear_windup()
		_state = State.RETURN
		return _decision(State.RETURN, _dir_to(self_pos, _spawn_pos), false, RETURN_SPEED_MULT)
	_windup_left -= dt
	if _windup_left > 0.0:
		return _windup_decision()
	var skill: Dictionary = _windup_skill.duplicate(true)
	var dir: Vector2 = _windup_dir
	var target: Vector2 = _windup_target
	_clear_windup()
	_special_cd = maxf(2.5, float(_special_ai.get("special_cooldown", 5.0)))
	_state = State.CHASE
	return _decision(State.CHASE, Vector2.ZERO, false, 0.0, false, {
		"execute_special": skill,
		"execute_dir": dir,
		"execute_target": target,
	})


## Этап 2 — решение кадра активного замаха (ключи читает monster.gd).
func _windup_decision() -> Dictionary:
	var progress := 0.0
	if _windup_total > 0.01:
		progress = clampf(1.0 - _windup_left / _windup_total, 0.0, 1.0)
	return _decision(State.WINDUP, Vector2.ZERO, false, 0.0, false, {
		"windup_active": true,
		"windup_progress": progress,
		"windup_skill": _windup_skill.duplicate(true),
		"windup_dir": _windup_dir,
		"windup_target": _windup_target,
	})


## Этап 2 — начать замах, если спец-атака задана, кулдаун готов и цель
## в окне [special_min_range, special_max_range]. Замах всегда >= 0.5 с.
func _try_start_special_windup(self_pos: Vector2, target_pos: Vector2, target_alive: bool) -> bool:
	if _special.is_empty() or _special_cd > 0.0 or not target_alive:
		return false
	var dist := self_pos.distance_to(target_pos)
	var min_r := float(_special_ai.get("special_min_range", 0.0))
	var max_r := float(_special_ai.get("special_max_range", 0.0))
	if max_r <= 0.0 or dist < min_r or dist > max_r:
		return false
	_windup_skill = _special.duplicate(true)
	_windup_total = maxf(0.50, float(_special_ai.get("special_windup", 0.60)))
	_windup_left = _windup_total
	var diff: Vector2 = target_pos - self_pos
	_windup_dir = diff.normalized() if diff.length_squared() > 0.001 else Vector2.DOWN
	_windup_target = target_pos
	_state = State.WINDUP
	return true


func _clear_windup() -> void:
	_windup_left = 0.0
	_windup_total = 0.0
	_windup_skill = {}


func _step_retreat(
	dt: float,
	self_pos: Vector2,
	self_hp_fraction: float,
	target_pos: Vector2,
	target_alive: bool
) -> Dictionary:
	if not target_alive:
		_state = State.RETURN
		return _decision(State.RETURN, _dir_to(self_pos, _spawn_pos), false, RETURN_SPEED_MULT)

	if _try_start_flee(self_hp_fraction):
		return _decision(State.FLEE, _dir_away(self_pos, target_pos), false, FULL_SPEED_MULT)

	_state_timer -= dt
	if _state_timer <= 0.0:
		_state = State.CHASE
		return _decision(State.CHASE, _dir_to(self_pos, target_pos), false, FULL_SPEED_MULT)

	return _decision(State.RETREAT, _dir_away(self_pos, target_pos), false, FULL_SPEED_MULT)


func _step_flee(dt: float, self_pos: Vector2, target_pos: Vector2, target_alive: bool) -> Dictionary:
	if not target_alive:
		_state = State.RETURN
		return _decision(State.RETURN, _dir_to(self_pos, _spawn_pos), false, RETURN_SPEED_MULT)

	_state_timer -= dt
	if _state_timer <= 0.0:
		_state = State.CHASE
		return _decision(State.CHASE, _dir_to(self_pos, target_pos), false, FULL_SPEED_MULT)

	return _decision(State.FLEE, _dir_away(self_pos, target_pos), false, FULL_SPEED_MULT)


func _step_return(self_pos: Vector2) -> Dictionary:
	# При возвращении монстр игнорирует героя до прибытия на спавн.
	if self_pos.distance_to(_spawn_pos) <= ARRIVAL_EPSILON:
		_has_fled = false
		_state = State.PATROL
		_pick_patrol_target()
		healed.emit()
		return _decision(State.PATROL, Vector2.ZERO, false, 0.0, true)

	return _decision(State.RETURN, _dir_to(self_pos, _spawn_pos), false, RETURN_SPEED_MULT)


func _recover_from_stun(self_pos: Vector2, target_pos: Vector2, target_alive: bool) -> void:
	if _state_before_stun == State.RETURN:
		_state = State.RETURN
	elif _state_before_stun == State.WINDUP:
		# Замах прерван станом и не возобновляется.
		_state = State.CHASE
	elif _state_before_stun in [State.IDLE, State.PATROL]:
		_state = State.CHASE if _can_aggro(self_pos, target_pos, target_alive) else State.PATROL
	elif target_alive and not _should_leash_or_lose(self_pos, target_pos):
		_state = State.CHASE
	else:
		_state = State.RETURN


func _can_aggro(self_pos: Vector2, target_pos: Vector2, target_alive: bool) -> bool:
	if not target_alive:
		return false
	if target_pos.distance_to(_spawn_pos) > float(_params["leash_range"]):
		return false
	return self_pos.distance_to(target_pos) < float(_params["aggro_range"])


func _should_leash_or_lose(self_pos: Vector2, target_pos: Vector2) -> bool:
	var dist_target_from_spawn: float = target_pos.distance_to(_spawn_pos)
	if dist_target_from_spawn > float(_params["leash_range"]):
		return true
	return self_pos.distance_to(target_pos) > float(_params["lose_range"])


func _try_start_flee(self_hp_fraction: float) -> bool:
	if not bool(_params["can_flee"]) or _has_fled:
		return false
	if self_hp_fraction < float(_params["flee_hp_threshold"]):
		_has_fled = true
		_state = State.FLEE
		_state_timer = float(_params["flee_duration"])
		return true
	return false


func _pick_patrol_target() -> void:
	var radius: float = float(_params["patrol_radius"])
	if radius <= 0.0:
		_patrol_target = _spawn_pos
		return
	var angle: float = randf() * TAU
	var dist: float = sqrt(randf()) * radius
	_patrol_target = _spawn_pos + Vector2(cos(angle), sin(angle)) * dist


func _dir_to(from_pos: Vector2, to_pos: Vector2) -> Vector2:
	var diff: Vector2 = to_pos - from_pos
	return diff.normalized() if diff.length_squared() > 0.0001 else Vector2.ZERO


func _dir_away(from_pos: Vector2, threat_pos: Vector2) -> Vector2:
	var diff: Vector2 = from_pos - threat_pos
	if diff.length_squared() > 0.0001:
		return diff.normalized()
	# Защита от нулевого вектора при совпадении координат.
	return Vector2.from_angle(randf() * TAU)


func _decision(
	state: int,
	move_dir: Vector2,
	want_attack: bool,
	speed_mult: float,
	was_healed: bool = false,
	extra: Dictionary = {}
) -> Dictionary:
	var out := {
		"state": state,
		"move_dir": move_dir,
		"want_attack": want_attack,
		"speed_mult": speed_mult,
		"healed": was_healed,
	}
	for key in extra.keys():
		out[key] = extra[key]
	return out
