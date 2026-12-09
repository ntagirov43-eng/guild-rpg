class_name ResidentLife
extends RefCounted
## Жизнь жителя по расписанию: улица ↔ дом через дверь.
## Один экземпляр на жителя. Сам ничего не двигает: update() говорит, куда идти
## и что делать, а применяет ответ npc.gd (см. apply_life в npc_life_snippet.gd).
##
## Ответ update() / snap():
##   target     Vector2 — куда идти (глобальные координаты)
##   activity   String  — sleep / код работы профиля / eat / sit / read / post /
##                        patrol / go_home / go_out / interrupted
##   anim       String  — walk / work / sit / sleep / idle
##   show_zzz   bool    — рисовать «Zzz» над головой
##   label      String  — подпись занятия для UI ("" пока житель в пути)
##   inside     bool    — житель сейчас в доме
##   arrived    bool    — дошёл до target
##   door_event String  — "enter" / "exit" в тот тик, когда прошёл дверь, иначе ""
##   teleport   Vector2 — ключ есть только если NPC надо сразу поставить в эту точку

enum Plan { SLEEP, WORK, EAT, SIT, READ, STREET }

# Границы фаз как в TimeSystem. Нужны только как запасной расчёт,
# если get_phase() вернёт не "dawn" / "day" / "dusk" / "night".
const T_DAWN := 5.0
const T_DAY := 8.0
const T_DUSK := 18.0
const T_NIGHT := 21.0

const STUCK_TICKS := 48     # ~12 с при вызове раз в 0.25 с
const ROUTE_POST_MIN := 40  # игровых минут стоит на посту
const ROUTE_STOP_MIN := 10  # игровых минут стоит на других точках маршрута

# Расписание: фаза -> [[час_начала, план], ...]. Внутри фазы действует последний
# начавшийся блок. Ночь идёт через полночь: часы 0–5 считаются как 24–29.
# Чтобы все не выходили из дома секунда в секунду, у каждого свои границы.
const PROFILES := {
	"tom": {
		"work": "carpentry", "work_label": "Мастерит у верстака",
		"schedule": {
			"dawn": [[5.0, Plan.EAT], [5.5, Plan.WORK]],
			"day": [[8.0, Plan.STREET], [12.0, Plan.EAT], [12.75, Plan.STREET]],
			"dusk": [[18.0, Plan.EAT], [18.75, Plan.WORK], [20.0, Plan.SIT]],
			"night": [[21.0, Plan.READ], [21.5, Plan.SLEEP]],
		},
	},
	"anna": {
		"work": "herbs", "work_label": "Перебирает травы",
		"schedule": {
			"dawn": [[5.0, Plan.WORK], [6.5, Plan.EAT], [7.0, Plan.WORK]],
			"day": [[8.0, Plan.STREET], [11.0, Plan.WORK], [13.0, Plan.EAT],
					[14.0, Plan.STREET], [17.0, Plan.WORK]],
			"dusk": [[18.0, Plan.WORK], [19.0, Plan.EAT], [19.75, Plan.READ]],
			"night": [[21.0, Plan.READ], [22.0, Plan.SLEEP]],
		},
	},
	"oleg": {
		"work": "forge", "work_label": "Работает у кузни",
		"schedule": {
			"dawn": [[5.0, Plan.EAT], [5.5, Plan.WORK]],
			"day": [[8.0, Plan.WORK], [12.0, Plan.EAT], [13.0, Plan.WORK],
					[16.0, Plan.STREET]],
			"dusk": [[18.0, Plan.STREET], [19.0, Plan.EAT], [19.75, Plan.SIT]],
			"night": [[21.0, Plan.SIT], [21.75, Plan.SLEEP]],
		},
	},
	"marta": {
		"work": "count_goods", "work_label": "Считает товар",
		"schedule": {
			"dawn": [[5.0, Plan.SLEEP], [6.0, Plan.EAT], [6.5, Plan.WORK]],
			"day": [[8.0, Plan.STREET], [12.5, Plan.EAT], [13.25, Plan.STREET]],
			"dusk": [[18.0, Plan.STREET], [19.0, Plan.WORK], [20.0, Plan.EAT]],
			"night": [[21.0, Plan.READ], [22.0, Plan.SLEEP]],
		},
	},
	# Всё, чего нет в таблице (Борис и будущие жители).
	"default": {
		"work": "chores", "work_label": "Хлопочет по дому",
		"schedule": {
			"dawn": [[5.0, Plan.SLEEP], [6.0, Plan.EAT], [6.5, Plan.STREET]],
			"day": [[8.0, Plan.STREET], [12.0, Plan.EAT], [13.0, Plan.STREET]],
			"dusk": [[18.0, Plan.STREET], [19.0, Plan.EAT], [20.0, Plan.READ]],
			"night": [[21.0, Plan.READ], [22.0, Plan.SLEEP]],
		},
	},
}

var resident_id := ""
var profile: Dictionary
## Считаем «дошёл», если ближе этого радиуса. Должен быть не меньше,
## чем дистанция остановки в npc.gd, иначе житель застрянет в паре пикселей от цели.
var arrive_radius := 10.0
var door_radius := 14.0

var _configured := false
var _placed := false
var _inside := false
var _door_out := Vector2.ZERO
var _door_in := Vector2.ZERO
var _bed := Vector2.ZERO
var _table := Vector2.ZERO
var _seat := Vector2.ZERO
var _work := Vector2.ZERO
var _post := Vector2.ZERO
var _route: Array[Vector2] = []
var _route_i := 0
var _route_until := -1
var _holds := {}
var _last_target := Vector2.INF
var _last_dist := INF
var _stuck := 0


func _init(id: String = "") -> void:
	resident_id = id.to_lower()
	profile = PROFILES.get(resident_id, PROFILES["default"])


## doors — двери домов. Элемент: Vector2 (дверь, через которую идут «насквозь»)
## либо {"out": Vector2, "in": Vector2} (снаружи / внутри, если интерьер — отдельная
## зона; тогда при проходе двери в ответе придёт teleport). Домашняя дверь — та,
## у которой внутренняя точка ближе всего к home_point.
## home_point — у кровати. post_point — пост на улице. work_point — верстак /
## стол с травами / кузня / прилавок (внутри дома; INF — работать у home_point).
## spots (необязательно): "table" — где едят, "seat" — где сидят и читают.
func setup(doors: Array, home_point: Vector2, post_point: Vector2,
		work_point: Vector2 = Vector2.INF, spots: Dictionary = {}) -> void:
	_bed = home_point
	_table = spots.get("table", home_point)
	_seat = spots.get("seat", home_point)
	_work = work_point if work_point.is_finite() else home_point
	_post = post_point
	_pick_door(doors, home_point)
	_configured = true


## Дополнительные точки уличного маршрута (после поста). Пусто — стоит на посту.
func set_route(points: Array) -> void:
	_route.clear()
	for p in points:
		_route.append(p)
	_route_i = 0
	_route_until = -1


## Подменить профиль целиком (формат — как в PROFILES).
func set_profile(p: Dictionary) -> void:
	profile = p


## Прервать расписание: житель стоит на месте (диалог, сюжет). Причин может быть
## несколько — расписание вернётся, когда сняты все.
func interrupt(reason: StringName = &"talk") -> void:
	_holds[reason] = true


## Снять прерывание. Без аргумента снимает все причины сразу.
func resume(reason: StringName = &"") -> void:
	if reason == &"":
		_holds.clear()
	else:
		_holds.erase(reason)


func is_interrupted() -> bool:
	return not _holds.is_empty()


func is_inside() -> bool:
	return _inside


## Мгновенно поставить жителя туда, где он должен быть по времени (старт игры,
## загрузка, возврат на карту, пропуск времени). В ответе всегда есть teleport.
func snap(time: Variant) -> Dictionary:
	assert(_configured, "ResidentLife.setup() не вызван")
	var t := _read_time(time)
	var plan := _plan_now(time, t)
	_inside = plan != Plan.STREET
	_placed = true
	_route_i = 0
	_route_until = -1
	_reset_track()
	return _do_plan(plan, Vector2.INF, _abs_min(t), true)


## time — TimeSystem (или уже готовый словарь now()), npc_pos — глобальная позиция NPC.
## Первый вызов без snap() сам расставляет жителя по расписанию.
func update(time: Variant, npc_pos: Vector2) -> Dictionary:
	if is_interrupted():
		_placed = true
		_reset_track()
		var hold := _reply(npc_pos, "interrupted", "idle", "")
		hold["arrived"] = true
		return hold
	if not _configured:
		push_warning("ResidentLife(%s): setup() не вызван" % resident_id)
		return _reply(npc_pos, "idle", "idle", "")
	if not _placed:
		return snap(time)
	var t := _read_time(time)
	var plan := _plan_now(time, t)
	var want_inside := plan != Plan.STREET
	if want_inside != _inside:
		return _pass_door(npc_pos, want_inside)
	return _do_plan(plan, npc_pos, _abs_min(t))


# ---------------------------------------------------------------- внутреннее

func _pick_door(doors: Array, home_point: Vector2) -> void:
	if doors.is_empty():
		push_warning("ResidentLife(%s): нет дверей" % resident_id)
		_door_out = home_point
		_door_in = home_point
		return
	var best := INF
	for d in doors:
		var door_out: Vector2
		var door_in: Vector2
		if d is Dictionary:
			door_out = d.get("out", Vector2.ZERO)
			door_in = d.get("in", door_out)
		else:
			door_out = d
			door_in = d
		var dist := door_in.distance_to(home_point)
		if dist < best:
			best = dist
			_door_out = door_out
			_door_in = door_in


static func _read_time(time: Variant) -> Dictionary:
	if time is Dictionary:
		return time
	if time is Object and time.has_method("now"):
		return time.now()
	return {"day": 0, "hour": 12, "minute": 0}


static func _abs_min(t: Dictionary) -> int:
	return int(t.get("day", 0)) * 1440 + int(t.get("hour", 0)) * 60 + int(t.get("minute", 0))


static func _phase_of(time: Variant, hour: float) -> String:
	if time is Object and time.has_method("get_phase"):
		var p := str(time.get_phase()).to_lower()
		if p in ["dawn", "day", "dusk", "night"]:
			return p
	if hour >= T_NIGHT or hour < T_DAWN:
		return "night"
	if hour >= T_DUSK:
		return "dusk"
	if hour >= T_DAY:
		return "day"
	return "dawn"


func _plan_now(time: Variant, t: Dictionary) -> int:
	var h := float(t.get("hour", 12)) + float(t.get("minute", 0)) / 60.0
	var phase := _phase_of(time, h)
	if phase == "night" and h < T_DAWN:
		h += 24.0
	var schedule: Dictionary = profile["schedule"]
	var blocks: Array = schedule[phase]
	var plan: int = blocks[0][1]
	for b: Array in blocks:
		if h >= float(b[0]):
			plan = b[1]
	return plan


func _reply(target: Vector2, activity: String, anim: String, label: String) -> Dictionary:
	return {
		"target": target, "activity": activity, "anim": anim, "label": label,
		"show_zzz": false, "inside": _inside, "arrived": false, "door_event": "",
	}


## Житель на «не той» стороне двери: идёт к двери со своей стороны и проходит её.
func _pass_door(npc_pos: Vector2, entering: bool) -> Dictionary:
	var here := _door_out if entering else _door_in
	var there := _door_in if entering else _door_out
	var reply := _reply(here, "go_home" if entering else "go_out", "walk", "")
	if npc_pos.distance_to(here) <= door_radius or _track(npc_pos, here):
		_inside = entering
		_reset_track()
		reply["inside"] = _inside
		reply["door_event"] = "enter" if entering else "exit"
		if not there.is_equal_approx(here):
			reply["teleport"] = there
			reply["target"] = there
	return reply


## Житель на нужной стороне двери: идёт к месту занятия и занимается им.
func _do_plan(plan: int, npc_pos: Vector2, now_min: int, snap_to := false) -> Dictionary:
	var pos := _post
	var activity := "idle"
	var anim := "idle"
	var label := ""
	match plan:
		Plan.SLEEP:
			pos = _bed
			activity = "sleep"
			anim = "sleep"
			label = "Спит"
		Plan.WORK:
			pos = _work
			activity = str(profile["work"])
			anim = "work"
			label = str(profile["work_label"])
		Plan.EAT:
			pos = _table
			activity = "eat"
			anim = "sit"
			label = "Ест"
		Plan.SIT:
			pos = _seat
			activity = "sit"
			anim = "sit"
			label = "Отдыхает"
		Plan.READ:
			pos = _seat
			activity = "read"
			anim = "sit"
			label = "Читает"
		_:
			pos = _street_stop(now_min, npc_pos)
			var on_post := _route.is_empty() or _route_i == 0
			activity = "post" if on_post else "patrol"
			label = "На посту" if on_post else "Обходит улицу"
	var reply := _reply(pos, activity, anim, label)
	var arrived := snap_to or npc_pos.distance_to(pos) <= arrive_radius
	reply["arrived"] = arrived
	if snap_to:
		reply["teleport"] = pos
	if arrived:
		_reset_track()
		reply["show_zzz"] = plan == Plan.SLEEP
	else:
		reply["anim"] = "walk"
		reply["label"] = ""
		if _track(npc_pos, pos):
			_on_stuck(reply, pos, plan)
	return reply


## Текущая точка уличного маршрута: пост, потом остальные точки по кругу.
func _street_stop(now_min: int, npc_pos: Vector2) -> Vector2:
	if _route.is_empty():
		return _post
	var stops: Array = [_post] + _route
	_route_i = _route_i % stops.size()
	var target: Vector2 = stops[_route_i]
	if npc_pos.distance_to(target) <= arrive_radius:
		if _route_until < 0:
			_route_until = now_min + (ROUTE_POST_MIN if _route_i == 0 else ROUTE_STOP_MIN)
		elif now_min >= _route_until:
			_route_i = (_route_i + 1) % stops.size()
			_route_until = -1
			target = stops[_route_i]
	return target


## true — к цели нет прогресса уже STUCK_TICKS тиков подряд.
func _track(npc_pos: Vector2, target: Vector2) -> bool:
	var d := npc_pos.distance_to(target)
	if not target.is_equal_approx(_last_target):
		_last_target = target
		_last_dist = d
		_stuck = 0
		return false
	if d < _last_dist - 1.0:
		_stuck = 0
	else:
		_stuck += 1
	_last_dist = d
	return _stuck >= STUCK_TICKS


func _reset_track() -> void:
	_stuck = 0
	_last_target = Vector2.INF
	_last_dist = INF


## Застрял: на улице с маршрутом пропускаем точку, иначе переставляем к цели.
func _on_stuck(reply: Dictionary, pos: Vector2, plan: int) -> void:
	_reset_track()
	if plan == Plan.STREET and not _route.is_empty():
		_route_i += 1
		_route_until = -1
	else:
		reply["teleport"] = pos
