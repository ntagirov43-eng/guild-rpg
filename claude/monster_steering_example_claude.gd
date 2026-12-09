extends CharacterBody2D
## Пример: как вызывать Steering из monster.gd каждый физ-кадр.
## Имена state / can_see / goal подгони под свой MonsterAI.

const WALL_MASK := 1 << 0     # слой 1: стены и статичные объекты. НЕ включай слои игрока/монстров
const BODY_R := 10.0          # радиус тела (для «толстого» LOS); коллайдер держи <= ~12 px
const LOS_INTERVAL := 0.1     # лучи не каждый кадр

@export var base_speed := 70.0

var player: Node2D
var home_pos := Vector2.ZERO

var _ai: MonsterAI
var _steer := Steering.new()  # свой экземпляр на каждого монстра/жителя
var _dir := Vector2.ZERO
var _los_t := 0.0
var _sees_player := false
var _goal_clear := false
var _kb_dir := Vector2.ZERO
var _kb_speed := 0.0


# Вызывай при получении удара.
func apply_hit(from_pos: Vector2, power: float) -> void:
	_kb_dir = (global_position - from_pos).normalized()
	_kb_speed = power


func _physics_process(delta: float) -> void:
	var dist := global_position.distance_to(player.global_position)

	# 1. Сон: дальше 700 px — ничего не считаем.
	if not Steering.should_tick(dist):
		velocity = Vector2.ZERO
		_steer.reset()
		return

	# 2. Нокбэк: каждый кадр маленький шаг через move_and_slide, скорость затухает.
	if _kb_speed > 5.0:
		Steering.knockback(self, _kb_dir, _kb_speed * delta)
		_kb_speed = move_toward(_kb_speed, 0.0, 700.0 * delta)
		_steer.report_motion(global_position, delta, 0.0)
		return

	# 3. ИИ. Агро только при видимости (добавь поле can_see в MonsterAI;
	#    лучше ещё держать «память» 2–3 с после потери игрока из виду).
	_ai.can_see = _sees_player
	var out := _ai.update()   # {state, move_dir, want_attack, speed_mult, healed}
	var goal: Vector2 = player.global_position if out.state == &"chase" else home_pos

	# 4. LOS раз в 0.1 с: на игрока (агро/атака) и на цель движения.
	_los_t -= delta
	if _los_t <= 0.0:
		_los_t = LOS_INTERVAL
		var ss := get_world_2d().direct_space_state
		_sees_player = Steering.has_los(ss, global_position, player.global_position, WALL_MASK, BODY_R)
		_goal_clear = Steering.has_los(ss, global_position, goal, WALL_MASK, BODY_R)

	# 5. Направление: прямая свободна — идём напрямую, иначе A*.
	var speed: float = base_speed * out.speed_mult
	var want: Vector2 = out.move_dir
	var following := false
	if want == Vector2.ZERO:
		_dir = Vector2.ZERO
	elif _goal_clear:
		_dir = want
	else:
		var d := _steer.next_dir(
			Steering.world_to_cell(global_position),
			Steering.world_to_cell(goal),
			_dir,
			global_position)
		if d == Vector2.ZERO and not _steer.path_failed:
			d = want          # та же клетка / ждём бюджет A* — подойти напрямую
		_dir = d              # ZERO + path_failed -> цель недостижима, стоим
		following = d != Vector2.ZERO

	velocity = _dir * speed
	move_and_slide()

	# 6. Анти-застревание: после move_and_slide, с реальной позицией и скоростью.
	_steer.report_motion(global_position, delta, speed if following else 0.0)

	# 7. Атака — только при видимости цели. В момент нанесения урона проверь LOS ещё раз:
	#    Steering.has_los(ss, global_position, victim.global_position, WALL_MASK)
	if out.want_attack and _sees_player:
		_start_attack()


func _start_attack() -> void:
	pass


# ---------------------------------------------------------------------
# Загрузка уровня (один раз), например в level.gd:
#
#   var walls: Array[Vector2i] = []
#   for c in tile_layer.get_used_cells():
#       var td := tile_layer.get_cell_tile_data(c)
#       if td and td.get_collision_polygons_count(0) > 0:
#           walls.append(c)
#   var r := tile_layer.get_used_rect().grow(1)
#   Steering.set_grid(walls, r.size, r.position)
#
#   # объекты, сквозь которые ходили жители (дома, бочки...):
#   for o in get_tree().get_nodes_in_group("blockers"):
#       Steering.set_blocked(Steering.world_to_cell(o.global_position), true)
#
# У объектов должна быть коллизия на слое WALL_MASK — иначе has_los их не увидит.
# Жители (NPC) — тот же вызов: свой Steering.new(), goal = текущая точка маршрута.
# ---------------------------------------------------------------------
