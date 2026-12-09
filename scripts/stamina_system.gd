class_name StaminaSystem
extends RefCounted

## Новая плавная система выносливости для Антонио.
## Обычные удары не блокируются; выносливость тратится на спринт, уворот-рывок
## и усиление ударов (+15% урона при наличии запаса). За убийство монстра +25 ед.

const BASE_MAX_STAMINA: float = 100.0
# Внедрение 2026-12-07: оставлен живой +5/ур. Этапа 1 (у Gemini 8.0);
# get_player_stamina_max() в main.gd считает так же: 100 + 5*(level-1).
const STAMINA_PER_LEVEL: float = 5.0

const SPRINT_COST_PER_SEC: float = 11.0
const SPRINT_RESUME_MIN: float = 8.0

const POWER_HIT_COST: float = 10.0
const POWER_HIT_DAMAGE_MULT: float = 1.15

const DODGE_COST: float = 26.0
const DODGE_SPEED: float = 380.0
const DODGE_DURATION: float = 0.22
const DODGE_INVULN_SEC: float = 0.24
const DODGE_COOLDOWN: float = 0.55

const REGEN_IDLE_PER_SEC: float = 36.0
const REGEN_WALK_PER_SEC: float = 22.0
const REGEN_DELAY_SEC: float = 0.35
const KILL_ADRENALINE_REFUND: float = 25.0

var max_stamina: float = BASE_MAX_STAMINA
var stamina: float = BASE_MAX_STAMINA

var _regen_delay: float = 0.0
var _sprint_locked: bool = false
var _dodge_left: float = 0.0
var _dodge_cd: float = 0.0
var _dodge_dir: Vector2 = Vector2.DOWN
var _invuln_left: float = 0.0


func sync_level(level: int, fill_full: bool = false) -> void:
	var new_max: float = BASE_MAX_STAMINA + float(maxi(0, level - 1)) * STAMINA_PER_LEVEL
	if fill_full:
		max_stamina = new_max
		stamina = max_stamina
		_sprint_locked = false
		return
	var diff: float = new_max - max_stamina
	max_stamina = new_max
	if diff > 0.0:
		stamina = minf(max_stamina, stamina + diff)
	else:
		stamina = clampf(stamina, 0.0, max_stamina)


func restore_full() -> void:
	stamina = max_stamina
	_regen_delay = 0.0
	_sprint_locked = false
	_dodge_left = 0.0
	_dodge_cd = 0.0
	_invuln_left = 0.0


func on_monster_killed() -> void:
	stamina = minf(max_stamina, stamina + KILL_ADRENALINE_REFUND)
	if stamina >= SPRINT_RESUME_MIN:
		_sprint_locked = false


func is_dodging() -> bool:
	return _dodge_left > 0.0


func is_invulnerable() -> bool:
	return _invuln_left > 0.0


func is_low() -> bool:
	return _sprint_locked or stamina < DODGE_COST


func can_sprint() -> bool:
	if _dodge_left > 0.0:
		return false
	if _sprint_locked:
		return false
	return stamina > 0.5


## Если хватает выносливости — тратит 10 ед. и даёт множитель 1.15 к урону.
## Если выносливости нет — возвращает 1.0, но НИКОГДА не запрещает бить.
func consume_attack_boost() -> float:
	if stamina >= POWER_HIT_COST:
		stamina = maxf(0.0, stamina - POWER_HIT_COST)
		_regen_delay = REGEN_DELAY_SEC
		return POWER_HIT_DAMAGE_MULT
	return 1.0


## Запускает рывок-уворот с короткой неуязвимостью.
func try_dodge(move_dir: Vector2, fallback_dir: Vector2) -> bool:
	if _dodge_left > 0.0 or _dodge_cd > 0.0 or stamina < DODGE_COST:
		return false
	var dir: Vector2 = move_dir if move_dir.length_squared() > 0.04 else fallback_dir
	_dodge_dir = dir.normalized() if dir.length_squared() > 0.001 else Vector2.DOWN
	stamina = maxf(0.0, stamina - DODGE_COST)
	_regen_delay = REGEN_DELAY_SEC
	_dodge_left = DODGE_DURATION
	_dodge_cd = DODGE_COOLDOWN
	_invuln_left = maxf(_invuln_left, DODGE_INVULN_SEC)
	if stamina <= 0.5:
		_sprint_locked = true
	return true


## Основной тик в _physics_process игрока. Возвращает вектор рывка и флаг обновления HUD.
func tick(delta: float, is_moving: bool, is_sprinting: bool) -> Dictionary:
	var prev: float = stamina
	var prev_low: bool = is_low()

	_dodge_cd = maxf(0.0, _dodge_cd - delta)
	_invuln_left = maxf(0.0, _invuln_left - delta)

	var dodge_vel: Vector2 = Vector2.ZERO
	if _dodge_left > 0.0:
		_dodge_left = maxf(0.0, _dodge_left - delta)
		dodge_vel = _dodge_dir * DODGE_SPEED
	elif is_sprinting:
		stamina = maxf(0.0, stamina - SPRINT_COST_PER_SEC * delta)
		_regen_delay = REGEN_DELAY_SEC
		if stamina <= 0.5:
			_sprint_locked = true
	else:
		if _regen_delay > 0.0:
			_regen_delay = maxf(0.0, _regen_delay - delta)
		elif stamina < max_stamina:
			var rate: float = REGEN_WALK_PER_SEC if is_moving else REGEN_IDLE_PER_SEC
			stamina = minf(max_stamina, stamina + rate * delta)
		if _sprint_locked and stamina >= SPRINT_RESUME_MIN:
			_sprint_locked = false

	return {
		"changed": absf(stamina - prev) > 0.05 or is_low() != prev_low,
		"dodging": _dodge_left > 0.0,
		"dodge_vel": dodge_vel,
	}
