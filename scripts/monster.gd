extends CharacterBody2D
## Монстр боевого биома. Вид, имя, уровень, HP, урон, скорость и XP берутся
## из базы MonsterStats (Gemini); лут считает main.gd через roll_loot.
## Редо-проход 2: визуал — СКАЧАННЫЕ листы видов из assets/monsters (волк,
## жук, бес, голем, скелет, минотавр — источники в CREDITS.md) через
## MonsterVisual (якорь по нижнему непрозрачному пикселю — монстр стоит на
## земле, а не парит; атака — рывок, урон — вспышка, смерть — оседание:
## у листов только фронтальные циклы ходьбы). Навигация — Steering (A* по
## сетке зоны, анти-застревание); агро и атаки — только при прямой видимости
## (Steering.has_los тонким лучом — однотайловые проёмы не «простреливаются»
## толстым лучом). Поведение — MonsterAI (патруль/погоня/атака/возврат).

const MonsterVisualScene := preload("res://claude/monster_visual_claude.gd")

# Визуал по виду: лист-полоса фронтальных кадров ходьбы (fw×fh × count),
# масштаб узла визуала, шаг ходьбы MonsterVisual, радиус тела.
const VISUALS := {
	"shadow_hound": {"tex": preload("res://assets/sprites_new/monsters/shadow_hound.png"), "fw": 60, "fh": 61, "count": 4, "fps": 9.0, "scale": 1.0, "stride": 40.0, "col": 12.0, "grid": true},
	"ash_crawler": {"tex": preload("res://assets/sprites_new/monsters/ash_crawler.png"), "fw": 45, "fh": 36, "count": 4, "fps": 8.0, "scale": 1.0, "stride": 30.0, "col": 12.0, "grid": true},
	"gloam_stalker": {"tex": preload("res://assets/sprites_new/monsters/gloam_stalker.png"), "fw": 67, "fh": 84, "count": 4, "fps": 8.0, "scale": 1.0, "stride": 42.0, "col": 12.0, "grid": true},
	"crystal_golem": {"tex": preload("res://assets/sprites_new/monsters/crystal_golem.png"), "fw": 81, "fh": 96, "count": 4, "fps": 6.0, "scale": 1.0, "stride": 36.0, "col": 15.0, "grid": true},
	"dread_miner": {"tex": preload("res://assets/sprites_new/monsters/dread_miner.png"), "fw": 44, "fh": 66, "count": 4, "fps": 7.0, "scale": 1.0, "stride": 36.0, "col": 12.0, "grid": true},
	"abyss_reaver": {"tex": preload("res://assets/sprites_new/monsters/abyss_reaver.png"), "fw": 68, "fh": 91, "count": 4, "fps": 7.0, "scale": 1.0, "stride": 44.0, "col": 16.0, "grid": true},
}

var monster_id := ""
var monster_name := "Монстр"
var level := 1
var max_hp := 50
var hp := 50
var damage := 8
var defense := 0 # Этап 2: защита вида (MonsterHardcoreData), раньше её не было
var xp_reward := 30
var speed := 85.0
var is_dead := false
var spawn_id := "" # стабильный id спавна для ZoneState (main.gd)
var is_elite := false # Этап 2: элитка (детерминированный бросок по zone|spawn|day)
var is_boss := false # Этап 2: босс арены (abyss_reaver в BOSS_ARENA, 68,36)
var zone_id := "" # Этап 2: зона спавна (глубина яруса для dread_miner)

var _visual: MonsterVisual
var _hp_bar: ProgressBar
var _height_px := 32.0 # визуальная высота спрайта (для подписи и полосы HP)
var _home := Vector2.ZERO
var _game: Node
var _ai: MonsterAI
var _steering: Steering
var _last_dir := Vector2.DOWN
# Этап 2: спец-атака вида, контроллер босса, рывок, панцирь ползуна.
var _special_cfg: Dictionary = {}
var _boss_ctrl: BossAbyssController
var _boss_phase := 1
var _dash_vel := Vector2.ZERO
var _windup_shown := false
var _shell_active := false
var _shell_left := 0.0
var _shell_cd_left := 0.0
# Этап 1, боевая система: статусы, i-frames, отбрасывание (CombatDamage).
# HP монстра — hp/max_hp здесь; _combat держит только боевое состояние,
# его HP синхронизируется перед/после тиков. Защиты у монстров нет
# (живого def stat нет ни в MonsterStats, ни где-либо ещё): входящий урон
# проходит через сопротивление типу, формула — с defense=0.
var _combat: CombatDamage


## Статы — готовый словарь из MonsterStats.get_stats(monster_id[, level]),
## переопределённый MonsterHardcoreData.build_spawn_stats (Этап 2: усиленные
## статы, элитка, босс, глубина яруса). Ключи defense/is_elite/is_boss/zone_id
## — только из build_spawn_stats; прямой вызов с голым get_stats даёт
## обычные (неэлитные) статы с defense=0.
func setup(game: Node, stats: Dictionary, roam_radius: float, p_spawn_id := "") -> void:
	_game = game
	spawn_id = p_spawn_id
	monster_id = String(stats.get("id", ""))
	monster_name = String(stats.get("name", "Монстр"))
	level = maxi(int(stats.get("level", 1)), 1)
	max_hp = maxi(int(stats.get("hp", 50)), 1)
	hp = max_hp
	damage = maxi(int(stats.get("damage", 8)), 1)
	defense = maxi(int(stats.get("defense", 0)), 0)
	xp_reward = maxi(int(stats.get("exp", 30)), 0)
	speed = float(stats.get("speed", 85.0))
	is_elite = bool(stats.get("is_elite", false))
	is_boss = bool(stats.get("is_boss", false))
	zone_id = String(stats.get("zone_id", ""))
	_home = global_position
	_ai = MonsterAI.new()
	_ai.setup(monster_id, global_position)
	# Этап 2: спец-атака вида + параметры ИИ из MonsterHardcoreData.
	# Боссу спец-атака вида не ставится: его способности — BossAbyssController.
	_special_cfg = MonsterHardcoreData.get_special_attack(monster_id)
	if not is_boss:
		_ai.set_special(_special_cfg, MonsterHardcoreData.get_ai_overrides(monster_id, is_elite))
	else:
		_ai.set_special({}, MonsterHardcoreData.get_ai_overrides(monster_id, false))
		_boss_ctrl = BossAbyssController.new()
		_boss_ctrl.reset()
		_boss_phase = 1
	_steering = Steering.new()
	_init_combat()
	_combat.set_max_hp(max_hp)
	_combat.set_hp(hp)
	_combat.set_defense(defense)
	_apply_visual()
	_update_overhead()


func _ready() -> void:
	add_to_group("monsters")
	add_to_group("monster") # совместимость со старым кодом поиска
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	if _game == null:
		_game = get_tree().get_first_node_in_group("game")
	_home = global_position
	_init_combat()
	_visual = MonsterVisualScene.new()
	_visual.name = "Visual"
	add_child(_visual)
	_visual.death_finished.connect(_on_death_finished)
	_build_overhead()
	if monster_id != "":
		_apply_visual()


## Спрайт через MonsterVisual: якорь по линии ног кадра, тень — градиент проекта.
func _apply_visual() -> void:
	if _visual == null:
		return
	var v: Dictionary = VISUALS.get(monster_id, VISUALS["shadow_hound"])
	_visual.scale = Vector2.ONE * float(v["scale"])
	_visual.stride_px = float(v["stride"])
	_visual.shadow_scale = Vector2(0.55, 0.3) * float(v["scale"])
	_visual.modulate = v.get("tint", Color.WHITE)
	var frames := GuildData.monster_frames_grid(v["tex"], int(v["fw"]), int(v["fh"]),
		float(v["fps"])) if bool(v.get("grid", false)) else GuildData.monster_frames(
		v["tex"], int(v["fw"]), int(v["fh"]), int(v["count"]), float(v["fps"]))
	_visual.setup(frames, GuildData.shadow_texture())
	# Этап 2: золотая аура + тинт элитки — ПОСЛЕ setup (ауре нужна текстура тени).
	if is_elite:
		_visual.set_elite_visual(true)
	_height_px = float(v["fh"]) * float(v["scale"])
	if monster_id == "abyss_reaver":
		_add_reaver_aura()
	# Коллизия тела (одна, не дублировать при повторном setup).
	if get_node_or_null("BodyShape") == null:
		var shape := CollisionShape2D.new()
		shape.name = "BodyShape"
		var circle := CircleShape2D.new()
		circle.radius = float(v["col"])
		shape.shape = circle
		shape.position = Vector2(0, -5)
		add_child(shape)
	var label := get_node_or_null("OverheadLabel") as Label
	if label:
		label.position = Vector2(-110, -_height_px - 34.0)
	if _hp_bar:
		_hp_bar.position = Vector2(-55, -_height_px - 16.0)


## Тёмная аура Жнеца Бездны: большое фиолетово-чёрное пятно + фиолетовый свет.
func _add_reaver_aura() -> void:
	if get_node_or_null("Aura") != null:
		return
	# Фиолетовая аура Жнеца — рисованный эллипс (MonsterVisual._AuraDraw):
	# тонированная тень чёрная и золотым/фиолетовым не тонируется.
	var aura := MonsterVisual._AuraDraw.new()
	aura.name = "Aura"
	aura.fill_color = Color(0.55, 0.25, 0.85, 0.35)
	aura.edge_color = Color(0.65, 0.35, 0.95, 0.80)
	aura.radii = Vector2(52, 24)
	aura.position = Vector2(0, 2)
	# Этап 2: z 0 и первым ребёнком — под спрайтом, но НАД землёй
	# (старый z_index -9 прятал ауру под непрозрачные тайлы).
	aura.z_index = 0
	add_child(aura)
	move_child(aura, 0)
	var light := PointLight2D.new()
	light.name = "AuraLight"
	light.texture = GuildData.light_texture()
	light.color = Color(0.55, 0.3, 0.95)
	light.energy = 0.55
	light.texture_scale = 3.2
	light.position = Vector2(0, -22)
	add_child(light)


func _build_overhead() -> void:
	var label := Label.new()
	label.name = "OverheadLabel"
	label.position = Vector2(-110, -66)
	label.size = Vector2(220, 24)
	label.z_index = 20
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color(1, 0.85, 0.6))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(label)
	_hp_bar = ProgressBar.new()
	_hp_bar.name = "OverheadHp"
	_hp_bar.position = Vector2(-55, -48)
	_hp_bar.z_index = 20
	_hp_bar.min_value = 0
	_hp_bar.max_value = max_hp
	_hp_bar.value = hp
	_hp_bar.custom_minimum_size = Vector2(110, 12)
	_hp_bar.size = Vector2(110, 12)
	_hp_bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.05, 0.05, 0.85)
	bg.set_corner_radius_all(3)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.85, 0.2, 0.15)
	fill.set_corner_radius_all(3)
	_hp_bar.add_theme_stylebox_override("background", bg)
	_hp_bar.add_theme_stylebox_override("fill", fill)
	add_child(_hp_bar)
	_update_overhead()


func _update_overhead() -> void:
	var label := get_node_or_null("OverheadLabel") as Label
	if label:
		var text := "%s • ур. %d" % [monster_name, level]
		var labels := get_active_status_labels()
		if not labels.is_empty():
			text += " • " + ", ".join(labels)
		label.text = text
	if _hp_bar:
		_hp_bar.max_value = max_hp
		_hp_bar.value = maxi(hp, 0)


## Текущее состояние MonsterAI (MonsterAI.State) — для тестов и отладки.
func get_ai_state() -> int:
	return _ai.get_state() if _ai else -1


## Прямая видимость игрока: тонкий луч (half_width=0) с исключением обоих тел.
func _sees_player(p: Node2D) -> bool:
	if p == null:
		return false
	var space := get_world_2d().direct_space_state
	var from := global_position + Vector2(0, -8)
	var to := p.global_position + Vector2(0, -8)
	var exclude: Array[RID] = [get_rid(), p.get_rid()]
	return Steering.has_los(space, from, to, 1, 0.0, exclude)


func _physics_process(delta: float) -> void:
	if is_dead or (_game and bool(_game.get("ui_open"))):
		velocity = Vector2.ZERO
		return
	if _ai == null:
		_ai = MonsterAI.new()
		_ai.setup(monster_id, global_position)
	if _steering == null:
		_steering = Steering.new()
	# Этап 1: i-frames и DoT-тики (смерть от DoT — через _die() ниже).
	_init_combat()
	_combat.tick_invuln(delta)
	_tick_statuses(delta)
	# Этап 2: таймеры панциря ползуна.
	_tick_shell(delta)
	if is_dead:
		velocity = Vector2.ZERO
		return
	if _visual == null:
		return
	var p := get_tree().get_first_node_in_group("player") as Node2D
	var dist := INF
	if p:
		dist = global_position.distance_to(p.global_position)
	if not Steering.should_tick(dist):
		# Далеко от игрока: спим (ИИ, пути и лучи не считаются). Но засыпать
		# в боевом состоянии нельзя: update() не тикает, и монстр навсегда
		# замер бы в ATTACK/CHASE без возврата и лечения. Вне кадра монстр
		# «возвращается» по правилам MonsterAI: сброс в патруль + полное
		# лечение, как после завершённого RETURN.
		if _ai:
			var st := _ai.get_state()
			if st != MonsterAI.State.IDLE and st != MonsterAI.State.PATROL:
				_ai.reset()
				if hp < max_hp:
					hp = max_hp
					_update_overhead()
		velocity = _visual.apply_move(Vector2.ZERO, 0.0, speed, delta)
		move_and_slide()
		return
	var sees := false
	var target_pos := global_position
	var target_alive := false
	if p:
		target_pos = p.global_position
		sees = not bool(p.get("is_dead")) and _sees_player(p)
		# Видимость — ворота агро: без прямой видимости MonsterAI не уходит
		# в погоню и не атакует (аудит: агро сквозь стены запрещено).
		target_alive = sees
	var hp_fraction := 1.0
	if max_hp > 0:
		hp_fraction = clampf(float(hp) / float(max_hp), 0.0, 1.0)
	var decision := _ai.update(delta, global_position, hp_fraction, target_pos, target_alive)
	if bool(decision.get("healed", false)):
		hp = max_hp
		_update_overhead()
	var state := int(decision.get("state", MonsterAI.State.IDLE))
	# Этап 2: босс — фазы и способности из BossAbyssController (поверх MonsterAI).
	var boss_speed_mult := 1.0
	var boss_busy := false
	if is_boss and _boss_ctrl != null:
		var boss_dec := _boss_ctrl.update(delta, hp_fraction, global_position, target_pos, sees, is_stunned())
		boss_speed_mult = float(boss_dec.get("speed_mult", 1.0))
		if bool(boss_dec.get("phase_changed", false)):
			_boss_phase = int(boss_dec.get("phase", _boss_phase))
			Events.boss_phase_changed.emit(monster_id, _boss_phase)
			if _game and _game.has_method("show_message"):
				_game.show_message("Жнец Бездны впал в ярость! Фаза %d!" % _boss_phase)
		var boss_skill: Dictionary = boss_dec.get("execute_skill", {})
		if not boss_skill.is_empty():
			_hide_skill_telegraph()
			_execute_special_skill(boss_skill, boss_dec.get("execute_dir", Vector2.DOWN),
				boss_dec.get("execute_target", global_position))
		elif bool(boss_dec.get("windup_active", false)):
			_draw_skill_telegraph(boss_dec.get("windup_skill", {}),
				boss_dec.get("windup_dir", Vector2.DOWN),
				boss_dec.get("windup_target", global_position))
		elif bool(boss_dec.get("exhausted", false)):
			_hide_skill_telegraph()
		elif _windup_shown:
			_hide_skill_telegraph()
		boss_busy = bool(boss_dec.get("windup_active", false)) or bool(boss_dec.get("exhausted", false))
	# Этап 2: замах/исполнение спец-атаки вида (у босса — только контроллер выше).
	if not is_boss:
		if bool(decision.get("windup_active", false)):
			_draw_skill_telegraph(decision.get("windup_skill", {}),
				decision.get("windup_dir", Vector2.DOWN),
				decision.get("windup_target", global_position))
		else:
			var exec_skill: Dictionary = decision.get("execute_special", {})
			if not exec_skill.is_empty():
				_hide_skill_telegraph()
				_execute_special_skill(exec_skill, decision.get("execute_dir", Vector2.DOWN),
					decision.get("execute_target", global_position))
			elif _windup_shown:
				_hide_skill_telegraph()
	if boss_busy:
		state = MonsterAI.State.WINDUP if _windup_shown else state
		decision["move_dir"] = Vector2.ZERO
		decision["speed_mult"] = 0.0
		decision["want_attack"] = false
	if bool(decision.get("want_attack", false)) and sees and p:
		_visual.play_attack(p.global_position - global_position)
		if _game and _game.has_method("note_attacker"):
			_game.note_attacker(monster_name) # имя убийцы для экрана GAME OVER
		# Этап 1: тип урона и on-hit статус — из профиля вида (CombatStatusData).
		var dtype := CombatStatusData.monster_attack_type(monster_id)
		var on_hit := CombatStatusData.monster_on_hit(monster_id)
		p.take_damage(damage, global_position, dtype,
			int(on_hit["status"]), float(on_hit["chance"]))
	var dir: Vector2 = decision.get("move_dir", Vector2.ZERO)
	if dir.length() > 0.01:
		# Цель руления: погоня — клетка игрока; возврат/отступление — дом.
		var goal := Vector2i(-1, -1)
		if state == MonsterAI.State.CHASE or state == MonsterAI.State.ATTACK:
			goal = Steering.world_to_cell(target_pos)
		elif state == MonsterAI.State.RETURN or state == MonsterAI.State.RETREAT:
			goal = Steering.world_to_cell(_home)
		if goal.x >= 0:
			var my_cell := Steering.world_to_cell(global_position)
			if my_cell != goal:
				var nd := _steering.next_dir(my_cell, goal, _last_dir, global_position)
				if nd.length() > 0.01:
					dir = nd
		_last_dir = dir
	# Этап 2: скорость босса — множитель фазы (Ф3 x1.25, передышка 0);
	# плюс рывок спец-атаки (_dash_vel затухает сам).
	var move_speed_mult := float(decision.get("speed_mult", 0.0)) * boss_speed_mult
	velocity = _visual.apply_move(dir, move_speed_mult, speed, delta) + _dash_vel
	# Этап 1: плавное отбрасывание после удара (затухание в CombatDamage) —
	# как скорость в velocity ДО move_and_slide, чтобы стены его держали (аудит 3.2).
	if delta > 0.0:
		velocity += _combat.update_knockback(delta) / delta
	_dash_vel = _dash_vel.move_toward(Vector2.ZERO, 1400.0 * delta)
	move_and_slide()
	_steering.report_motion(global_position, delta, speed * float(decision.get("speed_mult", 0.0)))
	if _game and _game.has_method("clamp_actor"):
		_game.clamp_actor(self)


## Этап 1 — входящий удар: i-frames 0.14 с, сопротивление типу из профиля
## вида, цифра урона, отбрасывание, опциональный статус, сигнал monster_damaged.
## amount уже посчитан вызывающим (roll_player_hit_damage: разброс + крит
## x1.5, бонусы древа); здесь НЕ пересчитывается формула и НЕ бросается
## крит заново — только защита и сопротивление. Этап 2: защита вида
## (defense; у элитки +20, у ползуна в панцире +45) — через единую
## BalanceSystem.damage_taken (пол 25%), затем сопротивление типу.
## Возвращает нанесённый урон (0 — заблокирован i-frames или монстр мёртв).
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
	if from_pos != global_position:
		_combat.apply_knockback(global_position - from_pos, CombatStatusData.KNOCKBACK_FORCE)
	CombatDamage.spawn_damage_number(self, Vector2(-14, -_height_px - 28.0),
		dealt, damage_type, is_crit)
	if status != CombatStatusData.StatusEffect.NONE and randf() < status_chance:
		apply_status_effect(status, status_duration, status_dps, "hero")
	if _visual:
		_visual.play_hurt()
	_update_overhead()
	Events.monster_damaged.emit(monster_id, dealt, damage_type, is_crit)
	# Этап 2: ползун ниже 45% HP втягивается в панцирь (+45 защиты).
	_maybe_trigger_shell()
	if hp <= 0:
		_die()
	return dealt


## Этап 1 — наложить статус (DoT/стан). Стан дополнительно уходит в
## MonsterAI.apply_stun — реальное оглушение ИИ (комментарий в main.gd
## «у MonsterAI нет оглушения» был устаревшим и убран на Этапе 1).
func apply_status_effect(status_id: int, duration: float = -1.0,
		dps: float = -1.0, source_name: String = "") -> bool:
	_init_combat()
	if not _combat.apply_status(status_id, duration, dps, source_name):
		return false
	var dur := duration
	if dur <= 0.0:
		dur = float(CombatStatusData.STATUS_META[status_id]["default_duration"])
	Events.status_applied.emit(monster_id, status_id, dur)
	if status_id == CombatStatusData.StatusEffect.STUN and _ai != null:
		_ai.apply_stun(dur)
		# Этап 2: стан прерывает замах — телеграф гаснет сразу.
		_hide_skill_telegraph()
		if _boss_ctrl != null:
			_boss_ctrl.interrupt_windup()
	_update_overhead()
	return true


## Этап 1 — оглушить монстра на duration секунд (Дуга жара и др.).
func apply_stun(duration: float) -> void:
	if is_dead or duration <= 0.0:
		return
	apply_status_effect(CombatStatusData.StatusEffect.STUN, duration, 0.0, "spell")


## Этап 2 — действующая защита: базовая +45, пока активен панцирь ползуна.
func get_effective_defense() -> int:
	return defense + (int(MonsterHardcoreData.MONSTER_STATS["ash_crawler"].get("shell_defense_bonus", 45)) if _shell_active else 0)


func get_defense() -> int:
	return get_effective_defense()


func get_boss_phase() -> int:
	return _boss_phase


func is_shell_active() -> bool:
	return _shell_active


## Этап 2 — панцирь ползуна: ниже 45% HP, раз в 12 с, на 3.5 с (+45 защиты).
func _maybe_trigger_shell() -> void:
	if is_dead or monster_id != "ash_crawler" or _shell_active or _shell_cd_left > 0.0:
		return
	if max_hp <= 0 or float(hp) / float(max_hp) >= float(MonsterHardcoreData.MONSTER_STATS["ash_crawler"].get("shell_hp_threshold", 0.45)):
		return
	var cfg: Dictionary = MonsterHardcoreData.MONSTER_STATS["ash_crawler"]
	_shell_active = true
	_shell_left = float(cfg.get("shell_duration", 3.5))
	_shell_cd_left = float(cfg.get("shell_cooldown", 12.0))
	_init_combat()
	_combat.set_defense(get_effective_defense())
	if _visual:
		_visual.set_state_tint(Color(0.62, 0.68, 0.78, 1.0))
	if _game and _game.has_method("show_message"):
		_game.show_message("Пепельный ползун втянулся в панцирь!")


func _tick_shell(delta: float) -> void:
	if _shell_cd_left > 0.0:
		_shell_cd_left = maxf(0.0, _shell_cd_left - delta)
	if not _shell_active:
		return
	_shell_left -= delta
	if _shell_left <= 0.0:
		_shell_active = false
		_shell_left = 0.0
		_init_combat()
		_combat.set_defense(get_effective_defense())
		if _visual:
			_visual.set_state_tint(Color.WHITE)


## Этап 2 — показать телеграф спец-атаки (линия/конус/круг/круг в точку)
## и красноватый тинт замаха. target — мировая позиция цели.
func _draw_skill_telegraph(skill: Dictionary, dir: Vector2, target: Vector2) -> void:
	if _visual == null or skill.is_empty():
		return
	_visual.show_telegraph(skill, dir, target - global_position)
	_visual.set_state_tint(Color(1.25, 0.55, 0.55, 1.0))
	_windup_shown = true


func _hide_skill_telegraph() -> void:
	if not _windup_shown:
		return
	_windup_shown = false
	if _visual == null:
		return
	_visual.hide_telegraph()
	# Тинт замаха снят; панцирь ползуна держит свой тинт, элитка — золотой.
	if _shell_active:
		_visual.set_state_tint(Color(0.62, 0.68, 0.78, 1.0))
	else:
		_visual.set_state_tint(Color.WHITE)


## Этап 2 — исполнение спец-атаки после замаха: проверка фигуры
## (линия/конус/круг/круг в точку), урон герою с типом и статусом,
## рывок по dash_px. Герой в i-frames или вне фигуры — промах.
func _execute_special_skill(skill: Dictionary, dir: Vector2, target: Vector2) -> void:
	if is_dead or skill.is_empty():
		return
	var p := get_tree().get_first_node_in_group("player") as Node2D
	# Спец-атака бьёт только при прямой видимости (аудит 4.3): без _sees_player
	# монстр бил сквозь стены по той же геометрии, что и телеграф.
	if p != null and _sees_player(p) and _special_hits_player(skill, dir, target, p.global_position):
		var raw := maxi(1, roundi(float(damage) * float(skill.get("damage_mult", 1.0))))
		var dtype := int(skill.get("damage_type", CombatStatusData.DamageType.PHYSICAL))
		var status := int(skill.get("status", CombatStatusData.StatusEffect.NONE))
		var chance := float(skill.get("status_chance", 0.0))
		if _game and _game.has_method("note_attacker"):
			_game.note_attacker(monster_name)
		p.take_damage(raw, global_position, dtype, status, chance)
	var dash := float(skill.get("dash_px", 0.0))
	if dash > 0.0:
		var d := dir.normalized() if dir.length_squared() > 0.001 else Vector2.DOWN
		_dash_vel = d * (dash / 0.18)
		if _visual:
			_visual.play_attack(d)


## Этап 2 — герой внутри фигуры спец-атаки? (та же геометрия, что у телеграфа).
func _special_hits_player(skill: Dictionary, dir: Vector2, target: Vector2, player_pos: Vector2) -> bool:
	var shape := StringName(skill.get("shape", &"circle"))
	var radius := float(skill.get("radius_px", 40.0))
	var range_px := float(skill.get("range_px", 0.0))
	var to: Vector2 = player_pos - global_position
	match shape:
		&"line":
			var d := dir.normalized() if dir.length_squared() > 0.001 else Vector2.DOWN
			var along := to.dot(d)
			if along < -radius or along > range_px + radius:
				return false
			var perp := absf(to.dot(Vector2(-d.y, d.x)))
			return perp <= radius
		&"cone":
			var d2 := dir.normalized() if dir.length_squared() > 0.001 else Vector2.DOWN
			if to.length() > range_px + radius * 0.5:
				return false
			if to.length_squared() < 0.001:
				return true
			var half := deg_to_rad(float(skill.get("cone_deg", 60.0)) * 0.5)
			return absf(d2.angle_to(to.normalized())) <= half
		&"target_circle":
			return target.distance_to(player_pos) <= radius
		_:
			return to.length() <= radius


func get_active_status_labels() -> Array[String]:
	if _combat == null:
		return []
	return _combat.get_active_status_labels()


func has_status(status_id: int) -> bool:
	_init_combat()
	return _combat.has_status(status_id)


func is_stunned() -> bool:
	_init_combat()
	return _combat.is_stunned()


func _init_combat() -> void:
	if _combat != null:
		return
	_combat = CombatDamage.new(maxi(max_hp, 1), 0, CombatStatusData.STAMINA_BASE)
	_combat.set_hp(hp)


## Тик статусов: урон DoT — в реальное HP; смерть от DoT — обычная _die().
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


## Один тик статуса: цифра урона над монстром цветом статуса.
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


func take_damage(amount: int, from_pos: Vector2,
		damage_type: int = CombatStatusData.DamageType.PHYSICAL,
		is_crit: bool = false,
		status: int = CombatStatusData.StatusEffect.NONE,
		status_chance: float = 0.0) -> void:
	apply_combat_hit(amount, damage_type, from_pos, is_crit, status, status_chance)


func _die() -> void:
	is_dead = true
	_hide_skill_telegraph()
	_update_overhead()
	if _game and _game.has_method("on_monster_killed"):
		_game.on_monster_killed(self)
	for child in get_children():
		if child is CollisionShape2D:
			child.set_deferred("disabled", true)
	if _visual:
		_visual.play_death() # оседание + затухание; death_finished -> queue_free
	else:
		queue_free()


func _on_death_finished() -> void:
	queue_free()
