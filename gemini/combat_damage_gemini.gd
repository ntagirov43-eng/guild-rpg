class_name CombatDamageGemini
extends RefCounted

## Единый боевой модуль для героя и монстров (Этап 1).
## Хранит выносливость, статусы, i-frames и отбрасывание одной сущности.
## Расчёт урона, тики статусов и цифры урона — общие для обеих сторон.

const Data := CombatStatusDataGemini

## Результат одного расчёта урона.
class HitResult:
	var damage: int = 0
	var is_crit: bool = false
	var damage_type: int = Data.DamageType.PHYSICAL
	var blocked_by_invuln: bool = false
	var applied_status: int = Data.StatusEffect.NONE

	func _init(d: int = 0, crit: bool = false, dtype: int = Data.DamageType.PHYSICAL) -> void:
		damage = d
		is_crit = crit
		damage_type = dtype

var _max_hp: int = 1
var _hp: int = 1
var _defense: int = 0
var _stamina_max: float = Data.STAMINA_BASE
var _stamina: float = Data.STAMINA_BASE
var _stamina_since_use: float = 99.0
var _statuses: Dictionary = {}
var _status_tick_accum: float = 0.0
var _invuln_left: float = 0.0
var _knockback_vel: Vector2 = Vector2.ZERO
var _rng := RandomNumberGenerator.new()
var _rng_ready: bool = false


func _init(max_hp: int = 1, defense: int = 0, stamina_max: float = Data.STAMINA_BASE) -> void:
	_max_hp = maxi(1, max_hp)
	_hp = _max_hp
	_defense = maxi(0, defense)
	_stamina_max = maxf(1.0, stamina_max)
	_stamina = _stamina_max


## Базовая формула Этапа 1: атака × 100 / (100 + защита), минимум 1.
static func calc_damage(attack: float, defense: float, crit_mult: float = 2.0, force_crit: bool = false, rng: RandomNumberGenerator = null) -> HitResult:
	var atk := maxf(0.0, attack)
	var def := maxf(0.0, defense)
	var base := atk * 100.0 / (100.0 + def)
	var crit := force_crit
	if not crit:
		var r: RandomNumberGenerator = rng
		if r == null:
			r = RandomNumberGenerator.new()
			r.randomize()
		crit = r.randf() < 0.10
	var mult := crit_mult if crit else 1.0
	var dmg := maxi(1, int(round(base * mult)))
	return HitResult.new(dmg, crit, Data.DamageType.PHYSICAL)


## Применить сопротивление типу урона (0.0..1.0), минимум 1.
static func apply_resistance(damage: int, damage_type: int, resistances: Dictionary) -> int:
	if resistances.is_empty() or not resistances.has(damage_type):
		return maxi(1, damage)
	var res := clampf(float(resistances[damage_type]), 0.0, 0.95)
	return maxi(1, int(round(float(damage) * (1.0 - res))))


## Полный расчёт входящего удара: формула + сопротивление + крит.
func calc_incoming(attack: float, damage_type: int, resistances: Dictionary, crit_chance: float = 0.10, crit_mult: float = 2.0) -> HitResult:
	_ensure_rng()
	var res := calc_damage(attack, float(_defense), crit_mult, false, _rng)
	# Перебросить крит по заданному шансу (calc_damage уже кинул 10%).
	if crit_chance != 0.10:
		res.is_crit = _rng.randf() < crit_chance
		if res.is_crit:
			var base := maxf(0.0, attack) * 100.0 / (100.0 + maxf(0.0, float(_defense)))
			res.damage = maxi(1, int(round(base * crit_mult)))
	res.damage_type = damage_type
	res.damage = apply_resistance(res.damage, damage_type, resistances)
	return res


func get_hp() -> int:
	return _hp


func get_max_hp() -> int:
	return _max_hp


func set_hp(value: int) -> void:
	_hp = clampi(value, 0, _max_hp)


func set_max_hp(value: int, keep_ratio: bool = true) -> void:
	var old_max := _max_hp
	_max_hp = maxi(1, value)
	if keep_ratio and old_max > 0:
		_hp = int(round(float(_hp) / float(old_max) * float(_max_hp)))
	_hp = clampi(_hp, 0, _max_hp)


func set_defense(value: int) -> void:
	_defense = maxi(0, value)


func get_defense() -> int:
	return _defense


func is_dead() -> bool:
	return _hp <= 0


func get_stamina() -> float:
	return _stamina


func get_stamina_max() -> float:
	return _stamina_max


func set_stamina_max(value: float) -> void:
	_stamina_max = maxf(1.0, value)
	_stamina = minf(_stamina, _stamina_max)


func set_stamina(value: float) -> void:
	_stamina = clampf(value, 0.0, _stamina_max)


func has_stamina(cost: float) -> bool:
	return _stamina >= cost


func try_spend_stamina(cost: float) -> bool:
	if _stamina < cost:
		return false
	_stamina -= cost
	_stamina_since_use = 0.0
	return true


func regen_stamina(delta: float, sprinting: bool) -> void:
	_stamina_since_use += delta
	if sprinting:
		return
	if _stamina_since_use < Data.STAMINA_REGEN_DELAY:
		return
	_stamina = minf(_stamina_max, _stamina + Data.STAMINA_REGEN_PER_SEC * delta)


func get_invuln_left() -> float:
	return _invuln_left


func is_invulnerable() -> bool:
	return _invuln_left > 0.0


func grant_invuln(seconds: float) -> void:
	_invuln_left = maxf(_invuln_left, seconds)


func tick_invuln(delta: float) -> void:
	if _invuln_left > 0.0:
		_invuln_left = maxf(0.0, _invuln_left - delta)


## Тик статусов раз в STATUS_TICK_SEC. Возвращает суммарный урон тика.
## on_tick(status_id, damage, is_stun_tick) вызывается для каждого тика.
func tick_statuses(delta: float, on_tick: Callable = Callable()) -> int:
	if _statuses.is_empty():
		return 0
	_status_tick_accum += delta
	if _status_tick_accum < Data.STATUS_TICK_SEC:
		return 0
	_status_tick_accum = 0.0
	var total := 0
	var expired: Array[int] = []
	for status_id in _statuses.keys():
		var st: Dictionary = _statuses[status_id]
		var remaining := float(st["remaining"]) - Data.STATUS_TICK_SEC
		st["remaining"] = remaining
		var dps := float(st["dps"])
		var tick_dmg := 0
		if dps > 0.0:
			tick_dmg = maxi(1, int(round(dps * Data.STATUS_TICK_SEC)))
			total += tick_dmg
			_hp = maxi(0, _hp - tick_dmg)
		if on_tick.is_valid():
			on_tick.call(status_id, tick_dmg, status_id == Data.StatusEffect.STUN)
		if remaining <= 0.0:
			expired.append(status_id)
	for status_id in expired:
		_statuses.erase(status_id)
	return total


func apply_status(status_id: int, duration: float = -1.0, dps: float = -1.0, source_name: String = "") -> bool:
	if status_id == Data.StatusEffect.NONE or not Data.STATUS_META.has(status_id):
		return false
	var meta: Dictionary = Data.STATUS_META[status_id]
	var dur: float = duration if duration > 0.0 else float(meta["default_duration"])
	var eff_dps: float = dps if dps >= 0.0 else float(meta["default_dps"])
	if _statuses.has(status_id):
		var cur: Dictionary = _statuses[status_id]
		cur["remaining"] = maxf(float(cur["remaining"]), dur)
		cur["dps"] = maxf(float(cur["dps"]), eff_dps)
		if source_name != "":
			cur["source_name"] = source_name
	else:
		_statuses[status_id] = {
			"remaining": dur,
			"dps": eff_dps,
			"source_name": source_name,
		}
	return true


func has_status(status_id: int) -> bool:
	return _statuses.has(status_id)


func is_stunned() -> bool:
	return _statuses.has(Data.StatusEffect.STUN)


func clear_statuses() -> void:
	_statuses.clear()
	_status_tick_accum = 0.0


func reset_combat_state() -> void:
	clear_statuses()
	_invuln_left = 0.0
	_knockback_vel = Vector2.ZERO
	_stamina = _stamina_max
	_stamina_since_use = 99.0


func get_active_status_labels() -> Array[String]:
	var labels: Array[String] = []
	for status_id in Data.STATUS_ORDER:
		if _statuses.has(status_id):
			labels.append(Data.status_label(status_id))
	return labels


## Нанести входящий удар с учётом i-frames. Возвращает HitResult.
## knockback_dir — направление от источника удара (нормализованное).
func take_hit(attack: float, damage_type: int, resistances: Dictionary, knockback_dir: Vector2, knockback_force: float = -1.0, crit_chance: float = 0.10, crit_mult: float = 2.0) -> HitResult:
	var res := HitResult.new(0, false, damage_type)
	if _invuln_left > 0.0:
		res.blocked_by_invuln = true
		return res
	var hit := calc_incoming(attack, damage_type, resistances, crit_chance, crit_mult)
	res.damage = hit.damage
	res.is_crit = hit.is_crit
	res.damage_type = damage_type
	_hp = maxi(0, _hp - hit.damage)
	var force := knockback_force if knockback_force >= 0.0 else Data.KNOCKBACK_FORCE
	apply_knockback(knockback_dir, force)
	return res


func apply_knockback(dir: Vector2, force: float) -> void:
	if dir == Vector2.ZERO:
		return
	_knockback_vel += dir.normalized() * force
	if _knockback_vel.length() > Data.KNOCKBACK_MAX_SPEED:
		_knockback_vel = _knockback_vel.normalized() * Data.KNOCKBACK_MAX_SPEED


## Плавное затухание отбрасывания. Возвращает смещение за кадр.
func update_knockback(delta: float) -> Vector2:
	if _knockback_vel == Vector2.ZERO:
		return Vector2.ZERO
	var offset := _knockback_vel * delta
	_knockback_vel = _knockback_vel.move_toward(Vector2.ZERO, Data.KNOCKBACK_DECAY * _knockback_vel.length() * delta)
	if _knockback_vel.length() < 1.0:
		_knockback_vel = Vector2.ZERO
	return offset


## Всплывающая цифра урона над сущностью (если включено в настройках).
static func spawn_damage_number(parent: Node, world_pos: Vector2, amount: int, damage_type: int, is_crit: bool) -> void:
	if parent == null:
		return
	var settings := parent.get_tree().root.get_node_or_null("/root/Settings")
	if settings != null and settings.has_method("get_setting"):
		if not bool(settings.get_setting(&"show_damage_numbers", true)):
			return
	var label := Label.new()
	label.text = ("-%d!" % amount) if is_crit else ("-%d" % amount)
	label.add_theme_font_size_override("font_size", 22 if is_crit else 16)
	label.add_theme_color_override("font_color", Data.get_damage_color(damage_type, is_crit))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("outline_size", 6)
	label.position = world_pos + Vector2(-14, -28)
	parent.add_child(label)
	var tween := parent.create_tween()
	tween.tween_property(label, "position:y", label.position.y - 34.0, 0.7)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.7)
	tween.tween_callback(label.queue_free)


func _ensure_rng() -> void:
	if not _rng_ready:
		_rng.randomize()
		_rng_ready = true

## ПРИМЕЧАНИЕ (Muse, Этап 1, 2026-12-07): референсный файл Gemini. class_name
## переименован в *Gemini, чтобы не конфликтовать с живыми scripts/combat_status_data.gd
## и scripts/combat_damage.gd (адаптированные версии этих же модулей).
