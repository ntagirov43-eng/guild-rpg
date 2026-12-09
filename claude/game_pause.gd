extends Node
## Autoload «GamePause» — единственное место, которое трогает get_tree().paused.
## Project Settings → Globals → Autoload: этот файл, Name = GamePause.
## pause_menu.gd должен лежать в той же папке.
##
##   GamePause.push_window(&"inventory", self)  # окно открылось
##   GamePause.pop_window(&"inventory")         # окно закрылось
##   GamePause.open_menu()                      # кнопка паузы в HUD
##   if GamePause.is_blocked(): return          # для кода, работающего на паузе (ALWAYS)

signal pause_save_requested   ## нажали «Сохранить» (меню остаётся открытым)
signal pause_title_requested  ## нажали «В титул» (пауза и стек окон к этому моменту уже сброшены)
signal window_close_requested(window_name: StringName)  ## «назад» при back_closes_top_window = true

const MENU_WINDOW := &"pause_menu"  # имя пауза-меню в стеке; оно всегда сверху
const MENU_SCRIPT := "pause_menu.gd"
const MENU_LAYER := 128  # выше любых игровых CanvasLayer
const BACK_DEBOUNCE_MSEC := 250  # Android может прислать и go-back, и KEY_BACK за один жест

## Необязательный колбэк «Сохранить»: вернул false → меню покажет ошибку; true/null → «Сохранено».
## Вместо него (или вместе с ним) можно слушать сигнал pause_save_requested.
var save_callback: Callable

## Пауза-меню разрешено (игровая сцена). На титуле/в загрузке ставь false: меню не откроется,
## а «назад» на Android снова закрывает приложение, как по умолчанию.
var menu_enabled := true:
	set(value):
		menu_enabled = value
		if is_inside_tree():
			get_tree().quit_on_go_back = not value
		if not value:
			reset()

## true: «назад» при открытом окне не открывает меню, а шлёт window_close_requested(верхнее окно).
var back_closes_top_window := false

## На телефоне сворачивание приложения / шторка уведомлений сами открывают пауза-меню.
var auto_menu_on_focus_loss := OS.has_feature("mobile")

var _stack: Array[StringName] = []  # открытые окна; последнее — верхнее
var _watched := {}  # имя окна → [node, callable] для авто-pop при удалении окна
var _menu: Control
var _last_back_msec := -BACK_DEBOUNCE_MSEC


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	get_tree().quit_on_go_back = not menu_enabled  # иначе «назад» на Android просто закрывает игру
	_build_menu()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:  # Android: кнопка / жест «назад»
			if menu_enabled:
				_back_pressed()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:  # свернули игру
			if auto_menu_on_focus_loss:
				open_menu()


func _unhandled_input(event: InputEvent) -> void:
	if not menu_enabled:
		return
	if event.is_action_pressed(&"ui_cancel") or _is_back_key(event):  # Esc / геймпад B / KEY_BACK
		_back_pressed()
		get_viewport().set_input_as_handled()


# ── стек окон ───────────────────────────────────────────────────────────────

## Окно открылось. node (необязательно) — само окно: если его удалят или выгрузят вместе
## со сценой, не вызвав pop_window, GamePause сам снимет его со стека
## (иначе игра навсегда зависла бы на паузе).
func push_window(window_name: StringName, node: Node = null) -> void:
	if window_name == &"":
		push_error("GamePause.push_window: пустое имя окна")
		return
	_stack.erase(window_name)  # без дублей: повторный push просто поднимает окно наверх
	if window_name != MENU_WINDOW and _stack.has(MENU_WINDOW):
		_stack.insert(_stack.find(MENU_WINDOW), window_name)  # пауза-меню всегда выше окон
	else:
		_stack.append(window_name)
	if node != null:
		_watch(window_name, node)
	_apply()
	if node != null and node.is_inside_tree() and OS.is_debug_build() and not node.can_process():
		push_error("GamePause: окно «%s» не обрабатывает ввод на паузе — поставь ему process_mode = ALWAYS." % [window_name])


## Окно закрылось. Повторный или лишний вызов безопасен.
func pop_window(window_name: StringName) -> void:
	if not _stack.has(window_name):
		return
	_stack.erase(window_name)
	_unwatch(window_name)
	_apply()


## Есть ли открытые окна (включая пауза-меню) — мир стоит.
func is_blocked() -> bool:
	return not _stack.is_empty()


func top_window() -> StringName:
	return _stack[-1] if not _stack.is_empty() else &""


## Верхнее ли это окно. Окна под пауза-меню получают false — пусть игнорируют свой ввод.
func is_top_window(window_name: StringName) -> bool:
	return not _stack.is_empty() and _stack[-1] == window_name


func open_windows() -> Array:
	return _stack.duplicate()


## Закрыть всё и снять паузу. Зови при смене сцены / game over.
func reset() -> void:
	for window_name in _watched.keys():
		_unwatch(window_name)
	_stack.clear()
	_apply()


# ── пауза-меню ──────────────────────────────────────────────────────────────

func open_menu() -> void:
	if menu_enabled and _menu != null:
		push_window(MENU_WINDOW)


func close_menu() -> void:
	pop_window(MENU_WINDOW)


func toggle_menu() -> void:
	if is_menu_open():
		close_menu()
	else:
		open_menu()


func is_menu_open() -> bool:
	return _stack.has(MENU_WINDOW)


## Короткая надпись в меню. Для асинхронного сохранения: вызови из обработчика pause_save_requested.
func show_menu_status(text: String) -> void:
	if _menu != null:
		_menu.call(&"show_status", text)


# ── внутреннее ──────────────────────────────────────────────────────────────

func _apply() -> void:
	if not is_inside_tree():
		return
	if _menu != null:
		var want_open := _stack.has(MENU_WINDOW)
		if want_open and not _menu.visible:
			_menu.call(&"open")
		elif not want_open and _menu.visible:
			_menu.call(&"close")
	var should_pause := not _stack.is_empty()
	if get_tree().paused != should_pause:
		get_tree().paused = should_pause


func _back_pressed() -> void:
	var now := Time.get_ticks_msec()
	if now - _last_back_msec < BACK_DEBOUNCE_MSEC:
		return
	_last_back_msec = now
	if is_menu_open():
		close_menu()
	elif back_closes_top_window and not _stack.is_empty():
		window_close_requested.emit(_stack[-1])
	else:
		open_menu()


func _is_back_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	return key != null and key.pressed and not key.echo and key.keycode == KEY_BACK


func _watch(window_name: StringName, node: Node) -> void:
	_unwatch(window_name)
	var callback := pop_window.bind(window_name)
	node.tree_exiting.connect(callback)
	_watched[window_name] = [node, callback]


func _unwatch(window_name: StringName) -> void:
	var entry: Array = _watched.get(window_name, [])
	_watched.erase(window_name)
	if entry.size() == 2 and is_instance_valid(entry[0]):
		var node: Node = entry[0]
		if node.tree_exiting.is_connected(entry[1]):
			node.tree_exiting.disconnect(entry[1])


func _build_menu() -> void:
	var path: String = get_script().resource_path.get_base_dir().path_join(MENU_SCRIPT)
	if not ResourceLoader.exists(path):
		push_warning("GamePause: нет %s — пауза-меню отключено, стек окон работает." % [path])
		return
	var layer := CanvasLayer.new()
	layer.layer = MENU_LAYER
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var menu_script: GDScript = load(path)
	_menu = menu_script.new()
	layer.add_child(_menu)
	_menu.connect(&"resume_pressed", close_menu)
	_menu.connect(&"save_pressed", _on_menu_save)
	_menu.connect(&"title_pressed", _on_menu_title)


func _on_menu_save() -> void:
	var failed := false
	if save_callback.is_valid():
		var result: Variant = save_callback.call()
		failed = result is bool and not result
	show_menu_status("Не удалось сохранить" if failed else "Сохранено")
	pause_save_requested.emit()  # обработчик может перекрыть статус через show_menu_status()
	# Нажатие «Сохранить» на пульт отдельно НЕ шлём: save_callback (main)
	# сам запрашивает запись через Events.save_requested и ждёт game_saved —
	# иначе координатор Saves писал бы файл дважды за одно нажатие.


func _on_menu_title() -> void:
	reset()  # пауза снимается ДО смены сцены, иначе титул загрузится замороженным
	pause_title_requested.emit()
