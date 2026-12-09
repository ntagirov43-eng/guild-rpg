class_name Prayer
extends Node
## Молитва — компонент для игрока.
## Вешается ДОЧЕРНИМ узлом на игрока (Node2D). Игрок жмёт действие "pray" или экранную
## кнопку «Молитва» и стоит на месте prayer_time секунд. Когда молитва закончилась,
## игроку выпадает случайная вещь, а сам он телепортируется в случайное место текущей карты.
## Скрипт ничего не вызывает из твоих файлов: наружу всё уходит только сигналами.
## Таймеры идут в обычном режиме, поэтому на паузе (get_tree().paused) молитва и откат замирают.

# === Сигналы (подключай их к своим скриптам) ===

## Молитва началась (сюда можно повесить анимацию или звук).
signal prayer_started
## Ход молитвы: ratio от 0.0 до 1.0 (для полоски прогресса в HUD).
signal prayer_progress(ratio: float)
## Молитва завершена; blessing_id — метка из настройки Blessing Id.
signal prayer_completed(blessing_id: StringName)
## Молитва прервана. reason: &"moved" — игрок пошёл, &"manual" — отменили из кода.
signal prayer_cancelled(reason: StringName)
## Нажали молитву во время отката. seconds_left — сколько секунд ещё ждать.
signal prayer_unavailable(seconds_left: float)
## Выпала случайная вещь. Подключи к своему инвентарю: item_id — одна из строк Item Pool.
signal prayer_item_rolled(item_id: String)
## Игрока перенесло. from_pos и to_pos — глобальные координаты (для эффекта или звука).
signal prayer_teleported(from_pos: Vector2, to_pos: Vector2)
## Подходящего места не нашлось — игрок остался где был.
signal prayer_teleport_failed

# === Настройки (меняются в инспекторе справа) ===

## Имя действия из «Проект → Настройки проекта → Карта ввода».
## Если такого действия нет, скрипт сам создаст его на клавишу P (чтобы проверить на ПК).
@export var pray_action: StringName = &"pray"
## Сколько секунд длится молитва.
@export var prayer_time: float = 3.0
## Откат: через сколько секунд после молитвы можно молиться снова.
@export var cooldown: float = 60.0
## Метка молитвы. Придёт в сигнале prayer_completed.
@export var blessing_id: StringName = &"blessing"
## Прерывать молитву, если игрок сдвинулся с места.
@export var cancel_on_move: bool = true
## Насколько можно сдвинуться, не прерывая молитву (в пикселях; тайл = 32).
@export var move_tolerance: float = 4.0

@export_group("Награда")
## Выдавать случайную вещь после молитвы.
@export var give_item: bool = true
## Id вещей — пиши так, как они называются в твоей игре. Выпадет одна случайная;
## если id повторить, шанс на неё вырастет.
## Живой пул (main задаёт его же при спавне игрока): базовые и новые id.
@export var item_pool: PackedStringArray = PackedStringArray([
	"health_potion", "herb", "berry", "torch_resin",
	"crystal", "gift_moon_tea", "potion_mana_small", "antidote_herb",
])

@export_group("Телепорт")
## Телепортировать игрока в случайное место после молитвы.
@export var teleport_player: bool = true
## Сколько случайных мест пробовать, прежде чем сдаться.
@export var teleport_attempts: int = 40
## Радиус свободного места вокруг точки (в пикселях): чтобы не попасть в стену или дерево.
@export var safe_radius: float = 12.0

@export_group("Экран")
## Показывать готовую кнопку «Молитва» (нужна на телефоне).
@export var show_button: bool = true
## Показывать надпись «Молитва услышана…» с тем, что выпало.
@export var show_toast: bool = true

# === Внутреннее состояние ===

## Гейт от игры (main): Callable -> bool. false — молитва запрещена
## (открыто окно, герой мёртв, титульный экран). Пустой Callable — без запрета.
var gate: Callable = Callable()
## Границы текущей зоны в клетках (main.current_bounds): телепорт ищет
## только клетки внутри них — фартук земли вокруг карты исключён.
## Пустой Rect2i (размер 0) — без фильтра (запасной путь).
var teleport_bounds: Rect2i = Rect2i(0, 0, 0, 0)

var _target: Node2D             # за кем следим (родитель, если это Node2D)
var _praying := false           # идёт ли молитва прямо сейчас
var _elapsed := 0.0             # сколько секунд уже молимся
var _cooldown_left := 0.0       # сколько секунд осталось до следующей молитвы
var _start_pos := Vector2.ZERO  # где стоял игрок в начале молитвы
var _button: Button             # экранная кнопка (если show_button включён)
var _toast: Label               # надпись с результатом (если show_toast включён)
var _toast_tween: Tween         # плавное исчезновение надписи


func _ready() -> void:
	# Следим за родителем (игроком), если он Node2D.
	_target = get_parent() as Node2D

	# Если действия нет в Карте ввода — создаём его сами (клавиша P, для проверки на ПК).
	if not InputMap.has_action(pray_action):
		InputMap.add_action(pray_action)
		var key := InputEventKey.new()
		key.physical_keycode = KEY_P
		InputMap.action_add_event(pray_action, key)

	if show_button or show_toast:
		_make_ui()


func _physics_process(delta: float) -> void:
	# Откат тикает всегда.
	if _cooldown_left > 0.0:
		_cooldown_left = maxf(_cooldown_left - delta, 0.0)

	# Нажали клавишу действия (экранная кнопка вызывает start_prayer сама).
	if Input.is_action_just_pressed(pray_action):
		start_prayer()

	if _praying:
		var moved := _target != null and _target.global_position.distance_to(_start_pos) > move_tolerance
		if cancel_on_move and moved:
			cancel_prayer(&"moved")
		else:
			_elapsed += delta
			var ratio := clampf(_elapsed / maxf(prayer_time, 0.01), 0.0, 1.0)
			prayer_progress.emit(ratio)
			if ratio >= 1.0:
				_finish_prayer()

	_update_button()


## Начать молитву. Можно вызвать из кода или с любой своей кнопки.
func start_prayer() -> void:
	if _praying:
		return
	if gate.is_valid() and not bool(gate.call()):
		return
	if _cooldown_left > 0.0:
		prayer_unavailable.emit(_cooldown_left)
		return
	_praying = true
	_elapsed = 0.0
	if _target != null:
		_start_pos = _target.global_position
	prayer_started.emit()


## Прервать молитву (например, когда игрока ударили: вызови cancel_prayer(&"hit")).
func cancel_prayer(reason: StringName = &"manual") -> void:
	if not _praying:
		return
	_praying = false
	prayer_cancelled.emit(reason)


## Сбросить откат (например, на рассвете нового игрового дня — вызови из своего кода).
func reset_cooldown() -> void:
	_cooldown_left = 0.0


## Сколько секунд осталось до следующей молитвы (для переноса отката
## при смене зоны: игрок пересоздаётся, main сохраняет и возвращает откат).
func get_cooldown_left() -> float:
	return _cooldown_left


func set_cooldown_left(v: float) -> void:
	_cooldown_left = maxf(v, 0.0)


# Молитва закончилась: даём вещь, телепортируем, показываем результат.
func _finish_prayer() -> void:
	_praying = false
	_cooldown_left = maxf(cooldown, 0.0)
	prayer_completed.emit(blessing_id)

	var lines := PackedStringArray(["Молитва услышана!"])
	if give_item:
		lines.append(_roll_item())
	if teleport_player:
		lines.append(_teleport())
	_show_toast("\n".join(lines))


# Выбираем случайную вещь и сообщаем сигналом. Саму выдачу делает твой инвентарь.
func _roll_item() -> String:
	if item_pool.is_empty():
		return "Список вещей пуст (заполни Item Pool)"
	var item_id: String = item_pool[randi() % item_pool.size()]
	prayer_item_rolled.emit(item_id)
	var iname := item_id
	var inv := get_node_or_null("/root/Inventory")
	if inv != null and inv.has_method("get_item_info"):
		iname = String(Dictionary(inv.get_item_info(item_id)).get("name", item_id))
	return "Вещь: " + iname


# Переносим игрока в случайное свободное место.
func _teleport() -> String:
	if _target == null:
		return "Телепорт: узел Prayer должен быть дочерним узлом игрока"
	var from_pos := _target.global_position
	var to_pos := _find_teleport_point()
	if not to_pos.is_finite():
		prayer_teleport_failed.emit()
		return "Телепорт не сработал: не нашёл места (см. группу prayer_teleport)"

	_target.global_position = to_pos
	# Гасим инерцию и сразу ставим камеру на новое место (без «полёта»).
	if _target is CharacterBody2D:
		(_target as CharacterBody2D).velocity = Vector2.ZERO
	for child in _target.get_children():
		if child is Camera2D:
			(child as Camera2D).reset_smoothing()
	prayer_teleported.emit(from_pos, to_pos)
	return "Тебя перенесло в другое место"


# Ищем случайную свободную точку. Если не нашли — возвращаем Vector2.INF.
func _find_teleport_point() -> Vector2:
	# Свои точки: любые Node2D (например, Marker2D) в группе "prayer_teleport".
	var markers := get_tree().get_nodes_in_group("prayer_teleport")
	# Иначе — клетки самого большого видимого слоя карты (TileMapLayer).
	var layer: TileMapLayer = null
	var cells: Array[Vector2i] = []
	if markers.is_empty():
		layer = _biggest_tile_layer()
		if layer != null:
			cells = layer.get_used_cells()
			# Фартук земли вокруг карты — не живые клетки: только внутри границ зоны.
			if teleport_bounds.size.x > 0 and teleport_bounds.size.y > 0:
				var inside: Array[Vector2i] = []
				for c in cells:
					if teleport_bounds.has_point(c):
						inside.append(c)
				cells = inside
	if markers.is_empty() and cells.is_empty():
		return Vector2.INF

	for _i in teleport_attempts:
		var point := Vector2.ZERO
		if not markers.is_empty():
			var marker := markers.pick_random() as Node2D
			if marker == null:
				continue
			point = marker.global_position
		else:
			point = layer.to_global(layer.map_to_local(cells.pick_random()))
		# Не ближе двух тайлов (64 px) от текущего места и без преград.
		if point.distance_to(_target.global_position) > 64.0 and _is_free(point):
			return point
	return Vector2.INF


# Самый большой видимый слой карты — обычно это земля.
func _biggest_tile_layer() -> TileMapLayer:
	var best: TileMapLayer = null
	var best_count := 0
	for node in get_tree().root.find_children("*", "TileMapLayer", true, false):
		var tile_layer := node as TileMapLayer
		if tile_layer == null or not tile_layer.is_visible_in_tree():
			continue
		var count := tile_layer.get_used_cells().size()
		if count > best_count:
			best = tile_layer
			best_count = count
	return best


# Проверяем, что в точке нет стены, дерева, моба: преградой считаем то,
# с чем сталкивается сам игрок (его маска столкновений).
func _is_free(point: Vector2) -> bool:
	var shape := CircleShape2D.new()
	shape.radius = safe_radius
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, point)
	if _target is CollisionObject2D:
		query.collision_mask = (_target as CollisionObject2D).collision_mask
	var space := _target.get_world_2d().direct_space_state
	return space.intersect_shape(query, 1).is_empty()


# Готовая кнопка (по центру снизу) и надпись с результатом — на своём слое поверх игры.
func _make_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 1  # если интерфейс закрывает твой HUD — увеличь число
	add_child(layer)

	if show_button:
		_button = Button.new()
		_button.text = "Молитва"
		_button.focus_mode = Control.FOCUS_NONE  # чтобы пробел/Enter не нажимали её случайно
		# Положение: по центру экрана, над нижним краем. Подгони числа под свой HUD.
		_button.anchor_left = 0.5
		_button.anchor_right = 0.5
		_button.anchor_top = 1.0
		_button.anchor_bottom = 1.0
		_button.offset_left = -80.0
		_button.offset_right = 80.0
		_button.offset_top = -130.0
		_button.offset_bottom = -76.0
		_button.pressed.connect(start_prayer)
		layer.add_child(_button)

	if show_toast:
		_toast = Label.new()
		_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE  # не мешает нажатиям
		_toast.add_theme_font_size_override("font_size", 22)
		_toast.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55))
		_toast.add_theme_color_override("font_outline_color", Color.BLACK)
		_toast.add_theme_constant_override("outline_size", 8)
		# Положение: на всю ширину экрана, на пятой части высоты сверху.
		_toast.anchor_left = 0.0
		_toast.anchor_right = 1.0
		_toast.anchor_top = 0.2
		_toast.anchor_bottom = 0.2
		_toast.offset_left = 0.0
		_toast.offset_right = 0.0
		_toast.offset_top = 0.0
		_toast.offset_bottom = 90.0
		_toast.modulate.a = 0.0
		layer.add_child(_toast)


# Подпись и доступность кнопки: «Молитва» / «Молитва 40%» / «Через 12 с».
func _update_button() -> void:
	if _button == null:
		return
	if _praying:
		var pct := int(_elapsed / maxf(prayer_time, 0.01) * 100.0)
		_button.text = "Молитва %d%%" % pct
		_button.disabled = true
	elif _cooldown_left > 0.0:
		_button.text = "Через %d с" % ceili(_cooldown_left)
		_button.disabled = true
	else:
		_button.text = "Молитва"
		_button.disabled = false


# Показать надпись на 2,5 секунды, потом плавно скрыть.
func _show_toast(text: String) -> void:
	if _toast == null:
		return
	_toast.text = text
	_toast.modulate.a = 1.0
	if _toast_tween != null:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.5)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.6)
