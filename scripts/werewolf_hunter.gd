class_name WerewolfHunter
extends CharacterBody2D

## Оборотень-преследователь: сразу при входе игрока в локацию берёт след по всей
## карте, никогда не засыпает и догоняет Антонио длинными прыжками по дуге.
## Полностью совместим с player.gd, main.gd, ZoneState, Steering и MonsterVisual.

const MonsterVisualScript := preload("res://claude/monster_visual_claude.gd")
const TEX_WEREWOLF_PATH: String = "res://assets/sprites_new/monsters/werewolf.png"
const TEX_FALLBACK: Texture2D = preload("res://assets/sprites_new/monsters/gloam_stalker.png")

enum HunterState {
	CHASE,
	LEAP_WINDUP,
	LEAP_AIR,
	LAND_RECOVER,
	STUNNED,
}

# Публичные поля, которые читают player.gd и main.gd
var monster_id: String = "shadow_hound"
var monster_name: String = "Оборотень-преследователь"
var level: int = 3
var max_hp: int = 220
var hp: int = 220
var damage: int = 22
var leap_damage: int = 30
var defense: int = 12 # защита вида shadow_hound (MonsterStats) — для Этапа 1
var xp_reward: int = 155
var speed: float = 138.0
var is_dead: bool = false
var is_elite: bool = false
var is_boss: bool = false
var spawn_id: String = ""

const LEAP_MIN_DIST: float = 70.0
const LEAP_MAX_DIST: float = 380.0
const LEAP_MAX_LENGTH: float = 230.0
const LEAP_WINDUP_SEC: float = 0.42
const LEAP_AIR_SEC: float = 0.38
const LEAP_RECOVER_SEC: float = 0.45
const LEAP_COOLDOWN_SEC: float = 2.65
const LEAP_ARC_HEIGHT: float = 48.0
const LEAP_IMPACT_RADIUS: float = 46.0
const MELEE_RANGE: float = 44.0
const MELEE_COOLDOWN: float = 0.95
# Масштаб спрайта (кадр 67×84 из gloam_stalker.png 268×336).
# Внедрение 2026-12-07: константа отсутствовала в файле Gemini —
# без неё скрипт не компилируется (_height_px ссылается на неё).
const MONSTER_SCALE: float = 1.22

var _game: Node
var _visual: MonsterVisual
var _hp_bar: ProgressBar
var _indicator: _LeapIndicator
var _steering: Steering = Steering.new()
# Этап 1 — боевое состояние (i-frames, статусы, цифры урона): тот же
# CombatDamage, что у живых монстров; выносливость монстра не используется.
var _combat: CombatDamage
# Визуальная высота спрайта (84 px кадра × масштаб 1.22) — для цифры урона
# и подписи (зеркально monster.gd:43/140).
var _height_px: float = 84.0 * MONSTER_SCALE

var _state: int = HunterState.CHASE
var _state_timer: float = 0.0
var _leap_cd: float = 1.15
var _melee_cd: float = 0.0
var _stun_left: float = 0.0
var _last_dir: Vector2 = Vector2.DOWN

var _leap_start: Vector2 = Vector2.ZERO
var _leap_target: Vector2 = Vector2.ZERO
var _leap_elapsed: float = 0.0
var _announced: bool = false


class _LeapIndicator extends Node2D:
	var active: bool = false
	var target_offset: Vector2 = Vector2.ZERO
	var radius: float = 46.0
	var progress: float = 0.0

	func _draw() -> void:
		if not active:
			return
		var fill := Color(0.95, 0.18, 0.24, 0.16 + 0.30 * progress)
		var ring := Color(1.00, 0.36, 0.36, 0.92)
		draw_circle(target_offset, radius * maxf(0.15, progress), fill)
		draw_arc(target_offset, radius, 0.0, TAU, 26, ring, 2.2)
		draw_line(Vector2.ZERO, target_offset, Color(1.0, 0.40, 0.32, 0.45), 1.8)


func setup(game: Node, p_spawn_id: String = "", zone_level_bonus: int = 0) -> void:
	_game = game
	spawn_id = p_spawn_id
	level = 3 + maxi(0, zone_level_bonus)
	max_hp = 220 + maxi(0, zone_level_bonus) * 45
	hp = max_hp
	damage = 22 + maxi(0, zone_level_bonus) * 4
	leap_damage = 30 + maxi(0, zone_level_bonus) * 6
	_update_overhead()


func _ready() -> void:
	add_to_group("monsters")
	add_to_group("monster")
	if _game == null:
		_game = get_tree().get_first_node_in_group("game")

	_indicator = _LeapIndicator.new()
	_indicator.z_index = -6
	add_child(_indicator)

	_visual = MonsterVisualScript.new()
	_visual.name = "Visual"
	add_child(_visual)
	_visual.death_finished.connect(_on_death_finished)

	_setup_visual_and_body()
	_build_overhead()
	_announce_hunt.call_deferred()


func _announce_hunt() -> void:
	if _announced or is_dead:
		return
	_announced = true
	if _game and _game.has_method("show_message"):
		_game.show_message("В чаще раздался леденящий вой — Оборотень взял твой след!")


func _setup_visual_and_body() -> void:
	var tex: Texture2D = load(TEX_WEREWOLF_PATH) as Texture2D if ResourceLoader.exists(TEX_WEREWOLF_PATH) else TEX_FALLBACK
	var fw: int = int(tex.get_width() / 4)
	var fh: int = int(tex.get_height() / 4)
	var frames: SpriteFrames = GuildData.monster_frames_grid(tex, fw, fh, 9.0)
	_visual.scale = Vector2(1.22, 1.22)
	_visual.stride_px = 78.0
	_visual.shadow_scale = Vector2(0.72, 0.36)
	_visual.setup(frames, GuildData.shadow_texture())
	_visual.modulate = Color(1.12, 0.86, 0.88, 1.0)

	# Лунно-багровая аура под лапами
	var aura := Sprite2D.new()
	aura.texture = GuildData.shadow_texture()
	aura.modulate = Color(0.85, 0.16, 0.26, 0.50)
	aura.scale = Vector2(2.2, 1.2)
	aura.position = Vector2(0, 2)
	aura.z_index = -9
	add_child(aura)

	var light := PointLight2D.new()
	light.texture = GuildData.light_texture()
	light.color = Color(0.95, 0.28, 0.34)
	light.energy = 0.45
	light.texture_scale = 2.6
	light.position = Vector2(0, -24)
	add_child(light)

	var shape := CollisionShape2D.new()
	shape.name = "BodyShape"
	var circle := CircleShape2D.new()
	circle.radius = 14.0
	shape.shape = circle
	shape.position = Vector2(0, -5)
	add_child(shape)


func _build_overhead() -> void:
	var label := Label.new()
	label.name = "OverheadLabel"
	label.position = Vector2(-115, -134)
	label.size = Vector2(230, 24)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color(1.0, 0.42, 0.42))
	label.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.04, 0.95))
	label.add_theme_constant_override("outline_size", 3)
	add_child(label)

	_hp_bar = ProgressBar.new()
	_hp_bar.name = "OverheadHp"
	_hp_bar.position = Vector2(-62, -112)
	_hp_bar.size = Vector2(124, 12)
	_hp_bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.04, 0.04, 0.90)
	bg.set_corner_radius_all(3)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.90, 0.16, 0.22)
	fill.set_corner_radius_all(3)
	_hp_bar.add_theme_stylebox_override("background", bg)
	_hp_bar.add_theme_stylebox_override("fill", fill)
	add_child(_hp_bar)
	_update_overhead()


func _update_overhead() -> void:
	var label := get_node_or_null("OverheadLabel") as Label
	if label:
		label.text = "☠ %s • ур. %d" % [monster_name, level]
	if _hp_bar:
		_hp_bar.max_value = max_hp
		_hp_bar.value = maxi(hp, 0)


func apply_stun(duration: float) -> void:
	if is_dead or duration <= 0.0:
		return
	# Стан — через статус Этапа 1 (как у живых монстров: apply_stun ->
	# apply_status_effect -> _set_stunned; прямой вызов _set_stunned
	# обошёл бы тики/сигнал статуса).
	apply_status_effect(CombatStatusData.StatusEffect.STUN, duration, 0.0, "spell")


## Внутренняя часть стана: состояние машины охотника (без рекурсии
## в apply_status_effect).
func _set_stunned(duration: float) -> void:
	_stun_left = maxf(_stun_left, duration)
	_state = HunterState.STUNNED
	_hide_indicator()
	_reset_arc_visual()


## Этап 1 — боевое состояние оборотня (CombatDamage).
func _init_combat() -> void:
	if _combat != null:
		return
	_combat = CombatDamage.new(maxi(max_hp, 1), 0, CombatStatusData.STAMINA_BASE)
	_combat.set_hp(hp)


func _physics_process(delta: float) -> void:
	if is_dead:
		velocity = Vector2.ZERO
		return
	if _game and bool(_game.get("ui_open")):
		velocity = Vector2.ZERO
		return

	_leap_cd = maxf(0.0, _leap_cd - delta)
	_melee_cd = maxf(0.0, _melee_cd - delta)
	# Этап 1: тики статусов (ожог/яд/кровотечение) — до ранних возвратов,
	# чтобы DoT мог добить оборотня, даже когда игрока рядом нет.
	# tick_invuln — обязательно каждый кадр, иначе i-frames после первого
	# удара не спадут никогда (как у живого монстра, monster.gd:259).
	if _combat != null:
		_combat.tick_invuln(delta)
	_tick_statuses(delta)
	if is_dead:
		velocity = Vector2.ZERO
		return
	var p := get_tree().get_first_node_in_group("player") as CharacterBody2D
	if p == null or bool(p.get("is_dead")):
		_hide_indicator()
		_reset_arc_visual()
		velocity = _visual.apply_move(Vector2.ZERO, 0.0, speed, delta)
		move_and_slide()
		return

	if _state == HunterState.STUNNED:
		_stun_left -= delta
		if _stun_left <= 0.0:
			_state = HunterState.CHASE
		velocity = _visual.apply_move(Vector2.ZERO, 0.0, speed, delta)
		move_and_slide()
		return

	match _state:
		HunterState.CHASE:
			_step_chase(delta, p)
		HunterState.LEAP_WINDUP:
			_step_leap_windup(delta, p)
		HunterState.LEAP_AIR:
			_step_leap_air(delta, p)
		HunterState.LAND_RECOVER:
			_step_recover(delta)


func _step_chase(delta: float, p: CharacterBody2D) -> void:
	var to_p: Vector2 = p.global_position - global_position
	var dist: float = to_p.length()

	# Сразу прыгаем, когда цель в диапазоне прыжка и КД готов
	if _leap_cd <= 0.0 and dist >= LEAP_MIN_DIST and dist <= LEAP_MAX_DIST:
		_start_leap_windup(p)
		return

	# Вплотную — быстрый укус когтями
	if dist <= MELEE_RANGE:
		velocity = _visual.apply_move(Vector2.ZERO, 0.0, speed, delta)
		move_and_slide()
		if _melee_cd <= 0.0:
			_melee_cd = MELEE_COOLDOWN
			_visual.play_attack(to_p)
			_hit_player(p, damage)
		return

	# Преследование по всей локации по сетке Steering (никогда не теряет след!)
	var dir: Vector2 = to_p.normalized()
	var my_cell: Vector2i = Steering.world_to_cell(global_position)
	var goal_cell: Vector2i = Steering.world_to_cell(p.global_position)
	if my_cell != goal_cell:
		var nd: Vector2 = _steering.next_dir(my_cell, goal_cell, _last_dir, global_position)
		if nd.length_squared() > 0.01:
			dir = nd
	_last_dir = dir

	# Ускоряется, если цель далеко, чтобы реально догонять по лесу
	var chase_mult: float = 1.18 if dist > 220.0 else 1.0
	velocity = _visual.apply_move(dir, chase_mult, speed, delta)
	move_and_slide()
	_steering.report_motion(global_position, delta, speed * chase_mult)
	if _game and _game.has_method("clamp_actor"):
		_game.clamp_actor(self)


func _start_leap_windup(p: CharacterBody2D) -> void:
	_state = HunterState.LEAP_WINDUP
	_state_timer = LEAP_WINDUP_SEC
	_leap_start = global_position

	# Лёгкое упреждение по скорости игрока + ограничение максимальной длины прыжка
	var lead_pos: Vector2 = p.global_position + p.velocity * 0.22
	var delta_vec: Vector2 = lead_pos - global_position
	if delta_vec.length() > LEAP_MAX_LENGTH:
		delta_vec = delta_vec.normalized() * LEAP_MAX_LENGTH
	_leap_target = global_position + delta_vec

	_visual.play_attack(delta_vec)
	_indicator.active = true
	_indicator.radius = LEAP_IMPACT_RADIUS
	_indicator.target_offset = _leap_target - global_position
	_indicator.progress = 0.0
	_indicator.queue_redraw()


func _step_leap_windup(delta: float, _p: CharacterBody2D) -> void:
	_state_timer -= delta
	var prog: float = clampf(1.0 - _state_timer / LEAP_WINDUP_SEC, 0.0, 1.0)
	_visual.scale = Vector2(1.22 * (1.0 + 0.14 * prog), 1.22 * (1.0 - 0.16 * prog))
	_indicator.target_offset = _leap_target - global_position
	_indicator.progress = prog
	_indicator.queue_redraw()
	velocity = Vector2.ZERO
	move_and_slide()

	if _state_timer <= 0.0:
		_state = HunterState.LEAP_AIR
		_leap_elapsed = 0.0
		_leap_start = global_position
		_visual.scale = Vector2(1.22, 1.22)


func _step_leap_air(delta: float, p: CharacterBody2D) -> void:
	_leap_elapsed += delta
	var t: float = clampf(_leap_elapsed / LEAP_AIR_SEC, 0.0, 1.0)

	# Перемещение к точке приземления (через move_and_collide, чтобы не провалиться в стены)
	var desired_pos: Vector2 = _leap_start.lerp(_leap_target, t)
	var step: Vector2 = desired_pos - global_position
	var col := move_and_collide(step)
	if col != null:
		# Упёрлись в дом/скалу — приземляемся перед преградой
		t = 1.0

	if _game and _game.has_method("clamp_actor"):
		_game.clamp_actor(self)

	# Параболическая дуга прыжка: спрайт взлетает вверх, тень остаётся на земле
	var arc_y: float = -sin(t * PI) * LEAP_ARC_HEIGHT
	_visual.position.y = arc_y
	_visual.scale = Vector2(1.16, 1.30) if t < 0.85 else Vector2(1.30, 1.12)

	_indicator.target_offset = _leap_target - global_position
	_indicator.progress = 1.0
	_indicator.queue_redraw()

	if t >= 1.0:
		_on_leap_landed(p)


func _on_leap_landed(p: CharacterBody2D) -> void:
	_hide_indicator()
	_reset_arc_visual()
	_spawn_landing_ring()
	_state = HunterState.LAND_RECOVER
	_state_timer = LEAP_RECOVER_SEC
	_leap_cd = LEAP_COOLDOWN_SEC

	if p != null and not bool(p.get("is_dead")):
		if global_position.distance_to(p.global_position) <= LEAP_IMPACT_RADIUS:
			_hit_player(p, leap_damage)


func _step_recover(delta: float) -> void:
	_state_timer -= delta
	velocity = _visual.apply_move(Vector2.ZERO, 0.0, speed, delta)
	move_and_slide()
	if _state_timer <= 0.0:
		_state = HunterState.CHASE


func _hit_player(p: Node2D, dmg: int) -> void:
	if _game and _game.has_method("note_attacker"):
		_game.note_attacker(monster_name)
	# Универсальный вызов: работает и с базовым player.take_damage(amount), и с расширенным
	p.call("take_damage", dmg)


func _spawn_landing_ring() -> void:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	var ring := Sprite2D.new()
	ring.texture = GuildData.shadow_texture()
	ring.modulate = Color(1.0, 0.30, 0.26, 0.72)
	ring.global_position = global_position + Vector2(0, 2)
	ring.scale = Vector2(0.8, 0.45)
	ring.z_index = -4
	parent_node.add_child(ring)
	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector2(2.6, 1.45), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "modulate:a", 0.0, 0.26)
	tw.chain().tween_callback(ring.queue_free)


func _hide_indicator() -> void:
	if _indicator != null and _indicator.active:
		_indicator.active = false
		_indicator.queue_redraw()


func _reset_arc_visual() -> void:
	if _visual != null:
		_visual.position = Vector2.ZERO
		_visual.scale = Vector2(1.22, 1.22)


## Пайплайн урона Этапа 1 (зеркально scripts/monster.gd:394/432/607):
## take_damage — сырой урон сквозь защиту/статусы НЕ проходит;
## apply_combat_hit — единственный вход для заклинаний и атак игрока.
## Возвращает нанесённый урон (0 — заблокирован i-frames или мёртв).
func apply_combat_hit(amount: int, damage_type: int, from_pos: Vector2,
		is_crit: bool = false,
		status: int = CombatStatusData.StatusEffect.NONE,
		status_chance: float = 0.0,
		status_duration: float = -1.0,
		status_dps: float = -1.0) -> int:
	if is_dead:
		return 0
	_init_combat()
	if _combat.is_invulnerable():
		return 0
	var dealt := BalanceSystem.damage_taken(amount, get_effective_defense())
	dealt = CombatDamage.apply_resistance(dealt, damage_type,
		CombatStatusData.monster_resistances(monster_id))
	_combat.set_hp(hp)
	hp = maxi(0, hp - dealt)
	_combat.set_hp(hp)
	_combat.grant_invuln(CombatStatusData.MONSTER_INVULN_SEC)
	# Отбрасывание при любом попадании (в полёте — нет: прыжок не сбивается).
	# У охотника нет стока knockback-скорости CombatDamage в _physics_process,
	# поэтому — прямое смещение Steering (как было у Gemini).
	var dir: Vector2 = global_position - from_pos
	if dir.length() > 0.01 and _state != HunterState.LEAP_AIR:
		Steering.knockback(self, dir, 7.0)
		if _game and _game.has_method("clamp_actor"):
			_game.clamp_actor(self)
	CombatDamage.spawn_damage_number(self, Vector2(-14, -_height_px - 28.0),
		dealt, damage_type, is_crit)
	if status != CombatStatusData.StatusEffect.NONE and randf() < status_chance:
		apply_status_effect(status, status_duration, status_dps, "hero")
	if _visual:
		_visual.play_hurt()
	_update_overhead()
	Events.monster_damaged.emit(monster_id, dealt, damage_type, is_crit)
	if hp <= 0:
		_die()
	return dealt


## Тот же порядок аргументов, что у живого монстра (monster.gd:634):
## (amount, from_pos, damage_type, is_crit, status, status_chance).
## Яд/масла зовут с 2 арг., удар игрока — с 6.
func take_damage(amount: int, from_pos: Vector2 = Vector2.ZERO,
		damage_type: int = CombatStatusData.DamageType.PHYSICAL,
		is_crit: bool = false,
		status: int = CombatStatusData.StatusEffect.NONE,
		status_chance: float = 0.0) -> void:
	apply_combat_hit(amount, damage_type, from_pos, is_crit, status, status_chance)


## Действующая защита: базовая защита вида shadow_hound (12).
func get_effective_defense() -> int:
	return defense


## Статус Этапа 1 (STUN/BURN/POISON/BLEED — зеркально monster.gd:432).
func apply_status_effect(status_id: int, duration: float = -1.0,
		dps: float = -1.0, source_name: String = "") -> bool:
	_init_combat()
	if not _combat.apply_status(status_id, duration, dps, source_name):
		return false
	var dur := duration
	if dur <= 0.0:
		dur = float(CombatStatusData.STATUS_META[status_id]["default_duration"])
	Events.status_applied.emit(monster_id, status_id, dur)
	if status_id == CombatStatusData.StatusEffect.STUN:
		_set_stunned(dur)
	_update_overhead()
	return true


## Тик статусов: урон DoT — в реальное HP; смерть от DoT — обычная _die().
## Зеркально monster.gd:607; вызывается каждый кадр из _physics_process.
func _tick_statuses(delta: float) -> void:
	if _combat == null or is_dead:
		return
	_combat.set_hp(hp)
	var total := _combat.tick_statuses(delta, Callable(self, "_on_status_tick"))
	if total <= 0:
		return
	hp = _combat.get_hp()
	_update_overhead()
	if hp <= 0:
		_die()


## Один тик статуса: цифра урона над оборотнем цветом статуса
## (зеркально monster.gd:624).
func _on_status_tick(status_id: int, tick_damage: int, _is_stun_tick: bool) -> void:
	if tick_damage <= 0:
		return
	var dtype := CombatStatusData.DamageType.PHYSICAL
	match status_id:
		CombatStatusData.StatusEffect.BURN:
			dtype = CombatStatusData.DamageType.FIRE
		CombatStatusData.StatusEffect.POISON:
			dtype = CombatStatusData.DamageType.POISON
	CombatDamage.spawn_damage_number(self, Vector2(-14, -_height_px - 28.0),
		tick_damage, dtype, false)

func _die() -> void:
	is_dead = true
	_hide_indicator()
	_reset_arc_visual()
	_update_overhead()
	# Особая добыча Оборотня сверх базового лута волка
	Inventory.add_item("stalker_claw", 1)
	Inventory.add_item("hound_fang", 2)
	Inventory.add_item("leather", 2)
	Events.gold_change_requested.emit(45, &"werewolf_hunt")
	# Внедрение 2026-12-07: прямой gain_xp(120) убран — иначе опыт считался
	# дважды: on_monster_killed ниже даёт базовые 35 по monster_id, а
	# xp_reward = 155 даёт остаток (155-35 = 120) через add_xp. Итого 155.
	if _game and _game.has_method("on_monster_killed"):
		_game.on_monster_killed(self)
	for child in get_children():
		if child is CollisionShape2D:
			child.set_deferred("disabled", true)
	if _visual:
		_visual.play_death()
	else:
		queue_free()


func _on_death_finished() -> void:
	queue_free()
