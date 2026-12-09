extends Node
## TimeSystem — игровой хронометр «Гильдии авантюристов».
## Autoload: Project Settings → Globals → Autoload → res://time_system.gd, имя TimeSystem.
## (class_name не задаём — он конфликтует с именем автозагрузки.)
##
## МОДЕЛЬ ВРЕМЕНИ
##   • Игровые сутки идут с 06:00 до 05:59 следующего календарного дня.
##     Часы 00:00–05:59 ещё принадлежат «вчерашнему» дню; номер дня растёт ровно в 06:00.
##   • Скорость: REAL_SECONDS_PER_GAME_MINUTE реальных секунд = 1 игровая минута.
##   • get_tree().paused → время стоит (process_mode = INHERIT).
##     advance()/time_to() — явные команды, они работают и на паузе.
##   • frozen = true — остановка без паузы дерева (диалоги, катсцены).
##
## СИГНАЛЫ
##   В одну минуту порядок такой: new_day → hour_changed → phase_changed.
##   При перемотке (сон, advance(1000)) сигналы приходят по каждому пересечённому
##   часу/дню по порядку, а now() внутри обработчика уже показывает момент события.
##   advance()/time_to() из обработчика сигнала откладывается до конца текущей рассылки.
##
## ИНТЕГРАЦИЯ БЕЗ ЗАВИСИМОСТЕЙ ОТ СЦЕНЫ
##   TimeSystem ничего не знает о сценах. Главная сцена подписывается на new_day и сама
##   обновляет доску заданий и дневные лимиты (в 06:00).
##   new_day НЕ эмитится при старте и в load_data() — стартовое состояние сцена читает через now().
##   CanvasModulate: в _process сцены  $CanvasModulate.color = TimeSystem.get_ambient_color()

enum Phase { DAWN, DAY, DUSK, NIGHT }

signal new_day(day: int)
signal hour_changed(hour: int)
signal phase_changed(phase: Phase)

# ───────────────────────────── НАСТРОЙКИ ─────────────────────────────
const REAL_SECONDS_PER_GAME_MINUTE := 1.0   # 1 реальная секунда = 1 игровая минута
const DAY_START_HOUR := 6                   # с этого часа начинается новый день
const DEATH_PENALTY_MINUTES := 4 * 60       # штраф смерти: +4 часа
const MAX_FRAME_DELTA := 2.0                # защита от «прыжка» времени после лага/сворачивания

# Час начала каждой фазы суток.
const DAWN_START_HOUR := 5
const DAY_PHASE_START_HOUR := 8
const DUSK_START_HOUR := 18
const NIGHT_START_HOUR := 21

# Цвета для CanvasModulate (он умножает цвет сцены, белый = без изменений).
const COLOR_NIGHT := Color(0.16, 0.19, 0.35)
const COLOR_DAWN := Color(1.00, 0.78, 0.66)
const COLOR_DAY := Color(1.00, 1.00, 1.00)
const COLOR_DUSK := Color(1.00, 0.62, 0.48)

# Ключевые точки [час, цвет], по возрастанию часа. Первый ключ строго 0.0:
# после последнего ключа цвет плавно возвращается к первому (24:00 = 00:00).
const AMBIENT_KEYS: Array = [
	[0.0, COLOR_NIGHT],
	[4.5, COLOR_NIGHT],
	[6.0, COLOR_DAWN],
	[8.0, COLOR_DAY],
	[17.0, COLOR_DAY],
	[19.0, COLOR_DUSK],
	[21.0, COLOR_NIGHT],
]

# ───────────────────────────── СОСТОЯНИЕ ─────────────────────────────
const MINUTES_PER_HOUR := 60
const HOURS_PER_DAY := 24
const MINUTES_PER_DAY := 1440

var frozen: bool = false         # ручная заморозка (не сохраняется)

var _minutes: int = 0            # игровых минут, прошедших с 06:00 дня 1
var _acc: float = 0.0            # накопленные реальные секунды (< 1 игровой минуты)
var _pending: int = 0            # минуты, отложенные до конца текущей рассылки сигналов
var _dispatching: bool = false
var _phase: Phase = Phase.DAWN


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_INHERIT
	_phase = get_phase()
	# Пульт событий Events: свой кусок сейва кладём по запросу координатора Saves.
	Events.save_collect.connect(_on_save_collect)


## Подписка на пульт: секция «time» в общем сейве (собирает Saves).
func _on_save_collect(data: Dictionary) -> void:
	data["time"] = save_data()


func _process(delta: float) -> void:
	if frozen:
		return
	_acc += minf(delta, MAX_FRAME_DELTA)
	var steps := int(_acc / REAL_SECONDS_PER_GAME_MINUTE)
	if steps > 0:
		_acc -= steps * REAL_SECONDS_PER_GAME_MINUTE
		_run_minutes(steps)


# ─────────────────────────────── API ────────────────────────────────

## Текущее время: {day, hour, minute}. Часы 00–05 относятся к предыдущему дню.
@warning_ignore("integer_division")
func now() -> Dictionary:
	var clock := _clock_of(_minutes)
	return {
		"day": get_day(),
		"hour": clock / MINUTES_PER_HOUR,
		"minute": clock % MINUTES_PER_HOUR,
	}


@warning_ignore("integer_division")
func get_day() -> int:
	return _minutes / MINUTES_PER_DAY + 1


## "HH:MM" для UI.
func format_time() -> String:
	var t := now()
	return "%02d:%02d" % [t.hour, t.minute]


## Время идёт вперёд на N игровых минут (с сигналами по пути). Назад — нельзя.
func advance(minutes: int) -> void:
	if minutes < 0:
		push_warning("TimeSystem.advance: отрицательное значение (%d) проигнорировано" % minutes)
		return
	if minutes > 0:
		_run_minutes(minutes)


## Перемотка до ближайшего target_hour:target_minute СТРОГО в будущем
## (если время уже ровно такое — до следующих суток).
## Сон: time_to(6) → 06:00 следующего дня. Возвращает, сколько минут пропущено.
func time_to(target_hour: int, target_minute: int = 0) -> int:
	var target := posmod(target_hour, HOURS_PER_DAY) * MINUTES_PER_HOUR + clampi(target_minute, 0, MINUTES_PER_HOUR - 1)
	var current := _clock_of(_minutes + _pending)
	var delta := posmod(target - current, MINUTES_PER_DAY)
	if delta == 0:
		delta = MINUTES_PER_DAY
	advance(delta)
	return delta


## Текущая фаза суток.
func get_phase() -> Phase:
	var h := _hour_of(_clock_of(_minutes))
	if h >= NIGHT_START_HOUR or h < DAWN_START_HOUR:
		return Phase.NIGHT
	if h < DAY_PHASE_START_HOUR:
		return Phase.DAWN
	if h < DUSK_START_HOUR:
		return Phase.DAY
	return Phase.DUSK


func get_phase_name() -> StringName:
	var p := get_phase()
	if p == Phase.DAWN:
		return &"dawn"
	if p == Phase.DAY:
		return &"day"
	if p == Phase.DUSK:
		return &"dusk"
	return &"night"


## Цвет освещения для CanvasModulate. Интерполяция плавная — учитывает долю текущей минуты,
## поэтому цвет меняется каждый кадр, а не раз в секунду.
func get_ambient_color() -> Color:
	var hour_f := (float(_clock_of(_minutes)) + _minute_fraction()) / float(MINUTES_PER_HOUR)
	var count := AMBIENT_KEYS.size()
	for i in count:
		var a: Array = AMBIENT_KEYS[i]
		var b: Array = AMBIENT_KEYS[(i + 1) % count]
		var t0: float = a[0]
		var t1: float = float(HOURS_PER_DAY)
		if i < count - 1:
			t1 = b[0]
		if hour_f >= t0 and hour_f < t1:
			var c0: Color = a[1]
			var c1: Color = b[1]
			return c0.lerp(c1, smoothstep(t0, t1, hour_f))
	return COLOR_NIGHT


# ───────────────────────────── СОХРАНЕНИЕ ────────────────────────────

## Формат: {day, hour, minute}. Старый сейв только со счётчиком дней ({"day": n})
## загрузится корректно: день n, 06:00.
func save_data() -> Dictionary:
	var t := now()
	return {"day": t.day, "hour": t.hour, "minute": t.minute}


## Не эмитит сигналы. Новая игра: load_data({}) → день 1, 06:00.
func load_data(d: Dictionary) -> void:
	var day := maxi(int(d.get("day", 1)), 1)
	var hour := posmod(int(d.get("hour", DAY_START_HOUR)), HOURS_PER_DAY)
	var minute := clampi(int(d.get("minute", 0)), 0, MINUTES_PER_HOUR - 1)
	var offset := posmod(hour * MINUTES_PER_HOUR + minute - DAY_START_HOUR * MINUTES_PER_HOUR, MINUTES_PER_DAY)
	_minutes = (day - 1) * MINUTES_PER_DAY + offset
	_acc = 0.0
	_pending = 0
	_phase = get_phase()


# ───────────────────────────── ВНУТРЕННЕЕ ────────────────────────────

func _clock_of(total_minutes: int) -> int:
	return (DAY_START_HOUR * MINUTES_PER_HOUR + total_minutes) % MINUTES_PER_DAY


@warning_ignore("integer_division")
func _hour_of(clock: int) -> int:
	return clock / MINUTES_PER_HOUR


func _minute_fraction() -> float:
	return clampf(_acc / REAL_SECONDS_PER_GAME_MINUTE, 0.0, 0.999)


func _run_minutes(count: int) -> void:
	_pending += count
	if _dispatching:
		return
	_dispatching = true
	while _pending > 0:
		_pending -= 1
		_tick_minute()
	_dispatching = false


func _tick_minute() -> void:
	_minutes += 1
	Events.time_minute_passed.emit(1) # зеркало на общий пульт (туши Skinning стареют)
	var clock := _clock_of(_minutes)
	if clock == DAY_START_HOUR * MINUTES_PER_HOUR:
		new_day.emit(get_day())
		Events.day_started.emit(get_day()) # зеркало на общий пульт
	if clock % MINUTES_PER_HOUR == 0:
		hour_changed.emit(_hour_of(clock))
		Events.hour_changed.emit(_hour_of(clock)) # зеркало на общий пульт
	var p := get_phase()
	if p != _phase:
		_phase = p
		phase_changed.emit(p)
		Events.phase_changed.emit(int(p)) # зеркало на общий пульт (int: DAWN=0..NIGHT=3)


# ─────────────────────────── ПРИМЕР (3 строки) ───────────────────────
#   TimeSystem.new_day.connect(_on_new_day)                # main.gd: доска заданий + дневные лимиты
#   TimeSystem.time_to(6)                                  # сон → 06:00 следующего дня
#   TimeSystem.advance(TimeSystem.DEATH_PENALTY_MINUTES)   # смерть: +4 часа
