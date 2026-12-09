class_name Steering
extends RefCounted
## Навигация по тайловой сетке 32 px + анти-застревание + LOS + knockback + сон вдали.
##
## Архитектура:
##  - Сетка проходимости ОБЩАЯ (static) — один AStarGrid2D на уровень.
##    Заполняется один раз: Steering.set_grid(walls, size, origin).
##  - У каждого монстра/жителя СВОЙ экземпляр `Steering.new()`:
##    в нём кэш пути и окно анти-застревания.
##  - Нужен Godot 4.3+ (get_id_path с allow_partial_path).
##
## Координаты клеток — абсолютные тайловые: Steering.world_to_cell(global_position).

# ---------------- настройки ----------------
const TILE := 32
const HALF := Vector2(TILE, TILE) * 0.5
const SLEEP_DIST := 700.0                 # дальше — ИИ не тикает

const STUCK_WINDOW := 0.25                # с: окно измерения смещения
const STUCK_RATIO := 0.10                 # смещение < 10% от ожидаемого -> застрял
const TEMP_CLOSE_MS := 3000               # на сколько клетка закрывается

const MIN_REPATH_MS := 200                # не чаще раза в 0.2 с (+ джиттер)
const FAIL_COOLDOWN_MS := 500             # пауза после неудачного поиска
const GOAL_DRIFT_CELLS := 2               # цель сместилась больше чем на N клеток -> перестроить
const LOOKAHEAD_CELLS := 4                # сколько клеток вперёд проверять на закрытость
const MAX_REPATHS_PER_FRAME := 4          # общий бюджет A* на физ-кадр
const SMOOTHING := 0.25                   # сглаживание поворота (доля к новому направлению за вызов)

const NO_CELL := Vector2i(0x7fffffff, 0x7fffffff)

# ---------------- общее состояние (static) ----------------
static var _astar: AStarGrid2D
static var _walls: Dictionary = {}         # Vector2i -> true, постоянные препятствия
static var _temp_closed: Dictionary = {}   # Vector2i -> время (мс), когда снова открыть
static var _generation := 0                # растёт при set_grid — сбрасывает все кэши путей
static var _last_expire_ms := 0
static var _budget_frame := -1
static var _budget_used := 0

# ---------------- состояние агента ----------------
## true, если цель недостижима (нет свободной клетки рядом / пути нет). Тогда лучше стоять.
var path_failed := false
## Сколько окон подряд агент был «застрявшим». Можно использовать для доп. манёвра.
var stuck_streak := 0

var _path: Array[Vector2i] = []
var _idx := 0
var _goal := NO_CELL
var _gen := -1
var _next_repath_ms := 0
var _last_next := NO_CELL          # клетка, в которую агент сейчас идёт по пути
var _follow_until_ms := 0          # до какого момента считаем, что агент идёт по пути
var _win_t := 0.0
var _win_pos := Vector2.INF


# =====================================================================
#  СЕТКА
# =====================================================================

## walls — Array[Vector2i] клеток-препятствий (или Dictionary с ключами Vector2i).
## size — размер сетки в клетках, origin — клетка левого верхнего угла.
## Вызывать один раз при загрузке уровня (Steering.set_grid(...)).
static func set_grid(walls: Variant, size: Vector2i, origin: Vector2i = Vector2i.ZERO) -> void:
	_astar = AStarGrid2D.new()
	_astar.region = Rect2i(origin, size)
	_astar.cell_size = Vector2(TILE, TILE)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES  # без срезания углов
	_astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_astar.update()
	_walls.clear()
	_temp_closed.clear()
	var cells: Array = walls.keys() if walls is Dictionary else walls
	for c in cells:
		set_blocked(c, true)
	_generation += 1


## Динамическое препятствие: дверь, сундук, постройка. Постоянное (не истекает).
static func set_blocked(cell: Vector2i, blocked: bool) -> void:
	if _astar == null or not _astar.is_in_boundsv(cell):
		return
	if blocked:
		_walls[cell] = true
	else:
		_walls.erase(cell)
	_astar.set_point_solid(cell, blocked or _temp_closed.has(cell))


static func world_to_cell(pos: Vector2) -> Vector2i:
	return Vector2i((pos / TILE).floor())


static func cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell) * TILE + HALF


# =====================================================================
#  ПОИСК ПУТИ
# =====================================================================

## Куда идти из from_cell к to_cell. Возвращает нормализованный вектор.
## Vector2.ZERO = «ведите прямо сами» (та же клетка / ждём бюджет A*)
## или, если path_failed == true, «цель недостижима».
## from_pos (необязательно) — реальная позиция агента: направление считается от неё
## к центру следующей клетки, а не от центра текущей (ровнее, меньше цепляний).
## current_dir — прошлое направление; используется для сглаживания поворотов.
func next_dir(from_cell: Vector2i, to_cell: Vector2i, current_dir: Vector2, from_pos: Vector2 = Vector2.INF) -> Vector2:
	if _astar == null or from_cell == to_cell:
		_follow_until_ms = 0
		return Vector2.ZERO

	var now := Time.get_ticks_msec()
	_expire_temp(now)

	# Стоим в закрытой клетке (вытолкнули / закрыли под ногами) — выходим в ближайшую свободную.
	if not _astar.is_in_boundsv(from_cell) or _astar.is_point_solid(from_cell):
		var out_cell := _snap_free(from_cell, 3)
		if out_cell == NO_CELL:
			return Vector2.ZERO
		_path.clear()
		return _steer_to(out_cell, from_pos, from_cell, current_dir)

	# Цель в стене/объекте — берём ближайшую свободную клетку.
	var goal := _snap_free(to_cell, 2)
	if goal == NO_CELL:
		path_failed = true
		return Vector2.ZERO

	var usable := _path_usable(from_cell)
	var stale := not usable or _idx >= _path.size() - 1 or _goal_drifted(goal)
	if stale:
		if now >= _next_repath_ms:
			if not _repath(from_cell, goal, now) and not usable:
				return Vector2.ZERO
		elif not usable:
			return Vector2.ZERO          # пауза после неудачи
	if _idx + 1 >= _path.size():
		return Vector2.ZERO

	var nxt := _path[_idx + 1]
	_last_next = nxt
	_follow_until_ms = now + 250
	return _steer_to(nxt, from_pos, from_cell, current_dir)


func reset() -> void:
	_path.clear()
	_idx = 0
	_goal = NO_CELL
	_last_next = NO_CELL
	_follow_until_ms = 0
	_next_repath_ms = 0
	_win_t = 0.0
	_win_pos = Vector2.INF
	stuck_streak = 0
	path_failed = false


# =====================================================================
#  АНТИ-ЗАСТРЕВАНИЕ
# =====================================================================

## Вызывать КАЖДЫЙ физ-кадр ПОСЛЕ move_and_slide().
## speed — скорость, с которой агент СЕЙЧАС пытается идти (base * speed_mult).
## Если агент стоит/атакует/в нокбэке — передавай speed = 0 (окно сбрасывается).
## Если за 0.25 с смещение < 10% от ожидаемого (speed * 0.25) — клетка, в которую
## он шёл, закрывается на ~3 с, путь сбрасывается и строится заново. Возвращает true в этот кадр.
func report_motion(pos: Vector2, delta: float, speed: float) -> bool:
	var now := Time.get_ticks_msec()
	if speed <= 0.0 or now > _follow_until_ms:
		_win_pos = Vector2.INF
		_win_t = 0.0
		return false
	if _win_pos == Vector2.INF:
		_win_pos = pos
		_win_t = 0.0
		return false

	_win_t += delta
	if _win_t < STUCK_WINDOW:
		return false

	var moved := pos.distance_to(_win_pos)
	var expected := speed * _win_t
	_win_pos = pos
	_win_t = 0.0
	if moved >= expected * STUCK_RATIO:
		stuck_streak = 0
		return false
	return _on_stuck(now)


func _on_stuck(now: int) -> bool:
	stuck_streak += 1
	# Клетку цели (где стоит игрок) не закрываем — упираемся в тело, а не в стену.
	if _last_next != NO_CELL and _last_next != _goal:
		_close_temp(_last_next, now)
	_path.clear()
	_idx = 0
	_next_repath_ms = 0          # перестроить сразу
	return true


# =====================================================================
#  LOS / KNOCKBACK / СОН
# =====================================================================

## Прямая видимость. mask — ТОЛЬКО слои стен и статичных объектов
## (слои игрока/монстров не включать: луч упрётся в цель и вернёт false).
## half_width > 0 — проверка «толстым» лучом (3 параллельных луча), чтобы не
## пролезать/бить в щели уже тела. Вызывать из _physics_process
## (space_state = get_world_2d().direct_space_state).
static func has_los(space_state: PhysicsDirectSpaceState2D, from: Vector2, to: Vector2, mask: int, half_width: float = 0.0, exclude: Array[RID] = []) -> bool:
	if not _ray_clear(space_state, from, to, mask, exclude):
		return false
	if half_width <= 0.0:
		return true
	var side := (to - from).orthogonal().normalized() * half_width
	return _ray_clear(space_state, from + side, to + side, mask, exclude) \
		and _ray_clear(space_state, from - side, to - side, mask, exclude)


static func _ray_clear(space_state: PhysicsDirectSpaceState2D, from: Vector2, to: Vector2, mask: int, exclude: Array[RID]) -> bool:
	var q := PhysicsRayQueryParameters2D.create(from, to, mask)
	q.exclude = exclude
	q.collide_with_areas = false
	q.hit_from_inside = false
	return space_state.intersect_ray(q).is_empty()


## Сдвигает тело на dist px вдоль dir через move_and_slide (с коллизиями, сквозь стены не пройдёт).
## Возвращает реально пройденное расстояние.
## Для плавного отбрасывания вызывай каждый кадр с dist = скорость * delta (см. пример).
static func knockback(body: CharacterBody2D, dir: Vector2, dist: float) -> float:
	if dist <= 0.0 or dir.length_squared() < 0.0001:
		return 0.0
	var dt := body.get_physics_process_delta_time() if Engine.is_in_physics_frame() else body.get_process_delta_time()
	if dt <= 0.0:
		return 0.0
	var old_vel := body.velocity
	var old_mode := body.motion_mode
	var start := body.global_position
	body.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING     # top-down: без «пола»
	body.velocity = dir.normalized() * (dist / dt)
	body.move_and_slide()
	body.velocity = old_vel
	body.motion_mode = old_mode
	return start.distance_to(body.global_position)


## false -> монстр спит (дальше 700 px от игрока): не считать ИИ/пути/лучи.
static func should_tick(dist: float) -> bool:
	return dist <= SLEEP_DIST


# =====================================================================
#  ВНУТРЕННЕЕ
# =====================================================================

func _path_usable(from_cell: Vector2i) -> bool:
	return _gen == _generation and not _path.is_empty() \
		and _sync_index(from_cell) and not _blocked_ahead()


func _sync_index(cell: Vector2i) -> bool:
	for i in range(maxi(_idx - 1, 0), _path.size()):
		if _path[i] == cell:
			_idx = i
			return true
	return false      # сошли с пути (нокбэк, толчок) -> перестроить


func _blocked_ahead() -> bool:
	var last := mini(_idx + LOOKAHEAD_CELLS, _path.size() - 1)
	for i in range(_idx + 1, last + 1):
		if _astar.is_point_solid(_path[i]):
			return true
	return false


func _goal_drifted(goal: Vector2i) -> bool:
	var d := (goal - _goal).abs()
	return maxi(d.x, d.y) > GOAL_DRIFT_CELLS


func _repath(from_cell: Vector2i, goal: Vector2i, now: int) -> bool:
	if not _take_budget():
		return false          # бюджет кадра исчерпан — повторим в следующем
	var p: Array[Vector2i] = _astar.get_id_path(from_cell, goal, true)
	if p.size() < 2:
		_path.clear()
		_idx = 0
		path_failed = true
		_next_repath_ms = now + FAIL_COOLDOWN_MS
		return false
	_path = p
	_idx = 0
	_goal = goal
	_gen = _generation
	path_failed = false
	_next_repath_ms = now + MIN_REPATH_MS + randi() % 80     # джиттер, чтобы толпа не считала синхронно
	return true


func _steer_to(cell: Vector2i, from_pos: Vector2, from_cell: Vector2i, current_dir: Vector2) -> Vector2:
	var origin := from_pos if from_pos != Vector2.INF else cell_center(from_cell)
	var d := cell_center(cell) - origin
	if d.length_squared() < 1.0:
		return current_dir
	d = d.normalized()
	# Мягко доворачиваем; на резкий разворот (>90°) не сглаживаем, чтобы не скользить по стене.
	if current_dir.length_squared() > 0.01 and current_dir.dot(d) > 0.0:
		d = current_dir.normalized().lerp(d, SMOOTHING).normalized()
	return d


## Ближайшая свободная клетка к cell (по сетке set_grid): саму cell, если
## она свободна, иначе первую свободную на кольцах радиуса 1..max_r.
## NO_CELL — если свободной не нашлось. Публичная обёртка над _snap_free
## для load_zone: сейв со старой раскладки может хранить клетку-стену.
static func snap_free(cell: Vector2i, max_r: int) -> Vector2i:
	return _snap_free(cell, max_r)


static func _snap_free(cell: Vector2i, max_r: int) -> Vector2i:
	if _astar.is_in_boundsv(cell) and not _astar.is_point_solid(cell):
		return cell
	for r in range(1, max_r + 1):
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var c := cell + Vector2i(dx, dy)
				if _astar.is_in_boundsv(c) and not _astar.is_point_solid(c):
					return c
	return NO_CELL


static func _take_budget() -> bool:
	var f := Engine.get_physics_frames()
	if f != _budget_frame:
		_budget_frame = f
		_budget_used = 0
	if _budget_used >= MAX_REPATHS_PER_FRAME:
		return false
	_budget_used += 1
	return true


static func _close_temp(cell: Vector2i, now_ms: int) -> void:
	if _astar == null or not _astar.is_in_boundsv(cell) or _walls.has(cell):
		return
	_temp_closed[cell] = now_ms + TEMP_CLOSE_MS
	_astar.set_point_solid(cell, true)


static func _expire_temp(now_ms: int) -> void:
	if _temp_closed.is_empty() or now_ms - _last_expire_ms < 100:
		return
	_last_expire_ms = now_ms
	for cell in _temp_closed.keys():
		if _temp_closed[cell] <= now_ms:
			_temp_closed.erase(cell)
			if not _walls.has(cell):
				_astar.set_point_solid(cell, false)
