# [Референс Gemini, часть 1 — НЕ ПОДКЛЮЧЁН. Решение пользователя 2026-12-07 11:55:
# смерть — классический GAME OVER, а не мягкое восстановление. Этот файл
# оставлен как архивная копия отменённой реализации; живого кода здесь нет.
# class_name RecoverySystem — НЕ объявлять: живой класс с тем же именем удалён.]
extends Node
## RecoverySystem — мягкое восстановление после поражения (Gemini, часть 1).
## Пермасмерть ОТМЕНЕНА решением пользователя 2026-12-07: экрана «ВЫ ПОГИБЛИ»,
## permadeath.lock и удаления сейва больше нет.
##
## При HP=0: затемнение в тёмно-синий 0.45 с + строка спасения по зоне,
## пробуждение дома (house_interior, клетка (8,11) — дом 18×14, часть 2)
## с полным HP/MP, всё снаряжение/золото/предметы/сохранение на месте,
## время +4 ч (или до 06:00, если оно наступит раньше), сброс агро монстров
## (перестройка зоны через load_zone).
##
## Работает только через Events: шлёт player_defeated, player_recovery_started,
## player_recovery_teleport_requested, player_stats_restore_requested,
## time_advance_requested, player_recovery_finished, combat_state_changed —
## исполняет main.gd. Узел — ребёнок main (не мира зоны), поэтому переживает
## load_zone. Точка пробуждения — одна константа RECOVERY_CELL (+ API
## set_recovery_target для тестов и будущих домов).

const RECOVERY_ZONE := "house_interior"
## Клетка пробуждения в доме 18×14 (часть 2) — она же спавн входа из деревни.
## ЕДИНСТВЕННОЕ место, где живёт (8,11): менять — только здесь (или через
## set_recovery_target), не правкой значения врассыпную.
const RECOVERY_CELL := Vector2i(8, 11)
const TIME_PENALTY_MINUTES := 240
const FADE_TIME := 0.45
const FADE_HOLD := 0.35

const RESCUE_LINES := {
	"gloam_grove": "Тебя вытащили из Глумовой рощи… Ты очнулся дома.",
	"abyss_rift": "Тебя вытащили из Разлома Бездны… Ты очнулся дома.",
	"ash_wastes": "Тебя нашли в Пепельных пустошах… Ты очнулся дома.",
	"ash_approach": "Тебя нашли на Пепельном перевале… Ты очнулся дома.",
	"gloam_approach": "Тебя нашли на Сумеречном перевале… Ты очнулся дома.",
	"abyss_approach": "Тебя нашли на Перевале Бездны… Ты очнулся дома.",
	"hound_forest": "Тебя нашли в Охотничьих угодьях… Ты очнулся дома.",
	"mine": "Тебя вытащили из шахты… Ты очнулся дома.",
	"mine_depths": "Тебя вытащили из Глубин шахты… Ты очнулся дома.",
	"mine_depth_3": "Тебя вытащили из Заброшенных штреков… Ты очнулся дома.",
	"mine_depth_4": "Тебя вытащили из Базальтовых разломов… Ты очнулся дома.",
	"mine_depth_5": "Тебя вытащили с Золотого дна… Ты очнулся дома.",
	"forest": "Тебя нашли в лесу… Ты очнулся дома.",
	"forest_2": "Тебя нашли в Тихой дубраве… Ты очнулся дома.",
	"forest_3": "Тебя нашли в Дальнем бору… Ты очнулся дома.",
	"north_forest_1": "Тебя нашли в Северной роще… Ты очнулся дома.",
	"north_forest_2": "Тебя нашли в Предгорьях шахты… Ты очнулся дома.",
	"village": "Тебя нашли без сознания у домов… Ты очнулся дома.",
}
const RESCUE_LINE_DEFAULT := "Тебя нашли без сознания и отнесли домой… Ты очнулся дома."

var _game: Node
var _recovering := false
var _recovery_zone: String = RECOVERY_ZONE
var _recovery_cell: Vector2i = RECOVERY_CELL
var _fade_layer: CanvasLayer
var _fade_root: Control
var _fade_rect: ColorRect
var _fade_label: Label


func setup(game: Node) -> void:
	_game = game
	# Fade живёт и на паузе: иначе затемнение зависло бы, если смерть
	# случилась при открытом окне/паузе (часть 2).
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fade_layer = CanvasLayer.new()
	_fade_layer.name = "RecoveryFade"
	_fade_layer.layer = 190
	_fade_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	_fade_layer.visible = false
	add_child(_fade_layer)
	# CanvasLayer не имеет modulate — затемнение крутим на корневом Control.
	_fade_root = Control.new()
	_fade_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_root.modulate.a = 0.0
	_fade_layer.add_child(_fade_root)
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0.02, 0.05, 0.16, 1.0)
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_root.add_child(_fade_rect)
	_fade_label = Label.new()
	_fade_label.set_anchors_preset(Control.PRESET_CENTER)
	_fade_label.position = Vector2(-420, -30)
	_fade_label.size = Vector2(840, 60)
	_fade_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fade_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fade_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fade_label.add_theme_font_size_override("font_size", 24)
	_fade_label.add_theme_color_override("font_color", Color(0.85, 0.90, 1.0))
	_fade_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_fade_label.add_theme_constant_override("shadow_offset_x", 2)
	_fade_label.add_theme_constant_override("shadow_offset_y", 2)
	_fade_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_root.add_child(_fade_label)


func is_recovering() -> bool:
	return _recovering


## Настроить точку пробуждения (зона + клетка). Часть 2: main зовёт это с
## ("house_interior", (8,11)) под расширенный дом 18×14 (константа
## RECOVERY_CELL уже (8,11) — вызов страхует от рассинхрона).
func set_recovery_target(zone_id: String, cell: Vector2i) -> void:
	_recovery_zone = zone_id
	_recovery_cell = cell


## Та же настройка из словаря {"zone": String, "cell": Vector2i} (часть 2).
func set_recovery_target_from_config(config: Dictionary) -> void:
	var zone := String(config.get("zone", RECOVERY_ZONE))
	var cell: Variant = config.get("cell", RECOVERY_CELL)
	if cell is Vector2i:
		set_recovery_target(zone, cell)
	elif cell is Array and (cell as Array).size() >= 2:
		set_recovery_target(zone, Vector2i(int((cell as Array)[0]), int((cell as Array)[1])))


func get_recovery_zone() -> String:
	return _recovery_zone


func get_recovery_cell() -> Vector2i:
	return _recovery_cell


## Строка спасения по зоне падения (для экрана затемнения и сообщений).
static func rescue_line(zone_id: String) -> String:
	return String(RESCUE_LINES.get(zone_id, RESCUE_LINE_DEFAULT))


## Сколько минут продвинуть время: +4 ч, но не дальше ближайших 06:00.
## time_to(6) здесь НЕ зовём — он сам двигает часы; считаем дельту вручную.
static func penalty_minutes(now: Dictionary) -> int:
	var clock_min := int(now.get("hour", 6)) * 60 + int(now.get("minute", 0))
	var delta := posmod(360 - clock_min, 1440)
	if delta == 0:
		delta = 1440
	return mini(TIME_PENALTY_MINUTES, delta)


## Главная точка входа: вызывается из main.on_player_death (пульт hero_died
## и вызов из player.gd). Повторный вызов во время восстановления — no-op.
## Защиты (часть 2): ложное срабатывание при старте/загрузке/паузе отсекается —
## max_hp <= 0 (герой ещё не инициализирован), флаг загрузки игры, открытое
## окно паузы (ждём его закрытия до 5 с, иначе — отмена без зависания).
func trigger_recovery(killer_id: String, zone_id: String) -> void:
	if _recovering:
		return
	if not _max_hp_ok():
		push_warning("RecoverySystem: max_hp<=0 — восстановление отменено (ложное срабатывание при старте).")
		return
	if _game != null and _game.get("_is_loading") == true:
		push_warning("RecoverySystem: идёт загрузка — восстановление отменено.")
		return
	_recovering = true
	if not await _wait_unblocked():
		_recovering = false
		push_warning("RecoverySystem: пауза/окно не закрылось за 5 с — восстановление отменено.")
		return
	Events.player_recovery_started.emit(killer_id, zone_id)
	Events.player_defeated.emit(killer_id, zone_id)
	Events.combat_state_changed.emit(false)
	_fade_label.text = rescue_line(zone_id)
	_fade_layer.visible = true
	_fade_root.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_fade_root, "modulate:a", 1.0, FADE_TIME)
	await tw.finished
	await get_tree().create_timer(FADE_HOLD).timeout
	# Телепорт домой (сброс агро: зона перестраивается), полное HP/MP, +время.
	Events.player_recovery_teleport_requested.emit(_recovery_zone, _recovery_cell)
	Events.player_stats_restore_requested.emit()
	Events.time_advance_requested.emit(penalty_minutes(TimeSystem.now()))
	await get_tree().create_timer(0.15).timeout
	var tw2 := create_tween()
	tw2.tween_property(_fade_root, "modulate:a", 0.0, FADE_TIME)
	await tw2.finished
	_fade_layer.visible = false
	_recovering = false
	Events.player_recovery_finished.emit(_recovery_zone, _recovery_cell)
	if _game and _game.has_method("show_message"):
		_game.show_message("Ты очнулся дома. Здоровье и мана полностью восстановлены, вещи и золото на месте.")


## max_hp героя > 0? Зеркало main.player_max_hp, иначе Progress.
func _max_hp_ok() -> bool:
	if _game != null and _game.get("player_max_hp") != null:
		return int(_game.get("player_max_hp")) > 0
	var prog: Node = Engine.get_main_loop().root.get_node_or_null("/root/Progress") if Engine.get_main_loop() else null
	if prog != null and prog.has_method("get_max_hp"):
		return int(prog.get_max_hp()) > 0
	return true # источника нет — не блокируем восстановление наугад


## Ждать, пока GamePause не разблокируется (окно/пауза). true — свободно.
func _wait_unblocked() -> bool:
	var gp: Node = Engine.get_main_loop().root.get_node_or_null("/root/GamePause") if Engine.get_main_loop() else null
	if gp == null or not gp.has_method("is_blocked"):
		return true
	var waited := 0.0
	while gp.is_blocked() and waited < 5.0:
		await get_tree().create_timer(0.1, true, false, true).timeout
		waited += 0.1
	return not gp.is_blocked()
