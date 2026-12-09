class_name BossAbyssController
extends RefCounted

## Контроллер 3-фазного босса abyss_reaver в BOSS_ARENA (abyss_rift).
## Работает поверх MonsterAI и MonsterVisual: управляет сменой фаз (100% / 65% / 30%),
## очередью способностей с замахами >= 0.55 с, тройным рывком и честной паузой передышки.
##
## АДАПТАЦИЯ К ЖИВОМУ КОДУ (Muse, 2026-12-07): алиас
## `const Data := MonsterHardcoreData` из файла Gemini убран — везде
## MonsterHardcoreData напрямую (глобальный class_name). Логика фаз,
## ротаций и передышки — как в файле Gemini; сигнал о смене фазы
## monster.gd шлёт сам через Events.boss_phase_changed.

var phase: int = 1
var _skill_cd: float = 1.6
var _exhaust_left: float = 0.0
var _rush_remaining: int = 0
var _windup_left: float = 0.0
var _windup_total: float = 0.0
var _active_skill_id: StringName = &""
var _locked_dir: Vector2 = Vector2.DOWN
var _locked_target: Vector2 = Vector2.ZERO
var _cycle_index: int = 0

const PHASE_ROTATIONS: Dictionary = {
	1: [&"boss_cleave", &"boss_thrust"],
	2: [&"boss_ring", &"boss_nova", &"boss_cleave"],
	3: [&"boss_triple_rush", &"boss_cataclysm", &"boss_nova"],
}

func reset() -> void:
	phase = 1
	_skill_cd = 1.6
	_exhaust_left = 0.0
	_rush_remaining = 0
	_windup_left = 0.0
	_windup_total = 0.0
	_active_skill_id = &""
	_cycle_index = 0

func is_busy() -> bool:
	return _windup_left > 0.0 or _exhaust_left > 0.0

func is_exhausted() -> bool:
	return _exhaust_left > 0.0

func get_phase() -> int:
	return phase

func interrupt_windup() -> void:
	_windup_left = 0.0
	_windup_total = 0.0
	_active_skill_id = &""
	_rush_remaining = 0

func get_speed_multiplier() -> float:
	if _exhaust_left > 0.0:
		return 0.0
	if phase >= 3:
		return float(MonsterHardcoreData.BOSS_STATS["phase3_speed_mult"])
	return 1.10 if phase == 2 else 1.0

## Обновляет фазы, таймеры и замахи босса. Возвращает словарь команды на текущий кадр.
func update(
	delta: float,
	hp_fraction: float,
	self_pos: Vector2,
	target_pos: Vector2,
	target_visible: bool,
	is_stunned: bool
) -> Dictionary:
	var out: Dictionary = {
		"phase_changed": false,
		"phase": phase,
		"exhausted": false,
		"windup_active": false,
		"windup_progress": 0.0,
		"windup_skill": {},
		"windup_dir": _locked_dir,
		"windup_target": _locked_target,
		"execute_skill": {},
		"execute_dir": _locked_dir,
		"execute_target": _locked_target,
		"speed_mult": get_speed_multiplier(),
	}

	if is_stunned:
		interrupt_windup()
		return out

	# Проверка перехода фазы (срабатывает один раз при пересечении порога).
	var target_phase: int = 1
	if hp_fraction <= float(MonsterHardcoreData.BOSS_STATS["phase3_hp_ratio"]):
		target_phase = 3
	elif hp_fraction <= float(MonsterHardcoreData.BOSS_STATS["phase2_hp_ratio"]):
		target_phase = 2

	if target_phase > phase:
		phase = target_phase
		_cycle_index = 0
		_skill_cd = 0.8
		interrupt_windup()
		out["phase_changed"] = true
		out["phase"] = phase
		out["speed_mult"] = get_speed_multiplier()
		# На переходе фазы сразу запускаем телеграфируемую вспышку кольца/катаклизма.
		var intro_skill: StringName = &"boss_ring" if phase == 2 else &"boss_cataclysm"
		_begin_skill(intro_skill, self_pos, target_pos)
		out["windup_active"] = true
		out["windup_progress"] = 0.0
		out["windup_skill"] = MonsterHardcoreData.BOSS_SKILLS[intro_skill]
		out["windup_dir"] = _locked_dir
		out["windup_target"] = _locked_target
		return out

	# Окно передышки после тройного рывка в фазе 3 (честное окно для контратаки).
	if _exhaust_left > 0.0:
		_exhaust_left = maxf(0.0, _exhaust_left - delta)
		out["exhausted"] = true
		out["speed_mult"] = 0.0
		return out

	# Активный замах (>= 0.55 с).
	if _windup_left > 0.0 and _active_skill_id != &"":
		_windup_left -= delta
		var skill_data: Dictionary = MonsterHardcoreData.BOSS_SKILLS[_active_skill_id]
		if _windup_left > 0.0:
			out["windup_active"] = true
			out["windup_progress"] = clampf(1.0 - _windup_left / maxf(0.01, _windup_total), 0.0, 1.0)
			out["windup_skill"] = skill_data
			out["windup_dir"] = _locked_dir
			out["windup_target"] = _locked_target
			out["speed_mult"] = 0.0
			return out

		# Замах завершён — выполняем способность!
		out["execute_skill"] = skill_data
		out["execute_dir"] = _locked_dir
		out["execute_target"] = _locked_target
		var finished_id: StringName = _active_skill_id
		_active_skill_id = &""
		_windup_left = 0.0
		_windup_total = 0.0

		if _rush_remaining > 1 and target_visible:
			_rush_remaining -= 1
			_begin_skill(finished_id, self_pos, target_pos, true)
		else:
			if finished_id == &"boss_triple_rush":
				_exhaust_left = float(MonsterHardcoreData.BOSS_STATS["phase3_exhaust_sec"])
			_rush_remaining = 0
			var base_cd: float = float(skill_data.get("cooldown", 4.5))
			_skill_cd = base_cd * (0.78 if phase == 3 else (0.90 if phase == 2 else 1.0))
		return out

	if not target_visible:
		return out

	_skill_cd = maxf(0.0, _skill_cd - delta)
	if _skill_cd > 0.0:
		return out

	var dist: float = self_pos.distance_to(target_pos)
	if dist > 260.0:
		return out

	var rotation: Array = PHASE_ROTATIONS.get(phase, PHASE_ROTATIONS[1])
	var next_id: StringName = rotation[_cycle_index % rotation.size()]
	_cycle_index += 1
	_begin_skill(next_id, self_pos, target_pos)
	out["windup_active"] = true
	out["windup_progress"] = 0.0
	out["windup_skill"] = MonsterHardcoreData.BOSS_SKILLS[next_id]
	out["windup_dir"] = _locked_dir
	out["windup_target"] = _locked_target
	out["speed_mult"] = 0.0
	return out

func _begin_skill(skill_id: StringName, self_pos: Vector2, target_pos: Vector2, keep_chain: bool = false) -> void:
	if not MonsterHardcoreData.BOSS_SKILLS.has(skill_id):
		return
	var cfg: Dictionary = MonsterHardcoreData.BOSS_SKILLS[skill_id]
	_active_skill_id = skill_id
	_windup_total = maxf(0.50, float(cfg.get("windup", 0.65)))
	_windup_left = _windup_total
	if not keep_chain:
		_rush_remaining = int(cfg.get("repeat_count", 1))
	var diff: Vector2 = target_pos - self_pos
	_locked_dir = diff.normalized() if diff.length_squared() > 0.001 else Vector2.DOWN
	_locked_target = target_pos
