class_name DialogWindow
extends Control
## Диалоговое окно: портрет слева, имя, текст с печатным эффектом, кнопка «Далее».
## Окно в стеке GamePause (мир на паузе). Callback закрытия вызывается ровно один раз.
##
## dialog.open("Эдвард", portrait_texture, ["Строка 1", "Строка 2"], func(): ...)
## Тап по тексту/рамке — домотать текущую строку; «Далее» — следующая строка / закрыть.

signal closed

## Имя окна в стеке GamePause (push/pop — по имени, не по узлу).
const WINDOW_NAME := &"dialog_window"
const CHARS_PER_SEC := 45.0
const BTN_TEXT := "Далее"
const PORTRAIT_PX := 96  # 32×3, 48×2, 96×1 — пиксель-арт масштабируется ровно
const PANEL_MAX_W := 1000.0

var _is_open := false
var _lines: Array[String] = []
var _idx := 0
var _typing := false
var _t := 0.0
var _on_closed: Callable = Callable()

var _panel: GuildUI.GoldPanel
var _portrait_frame: GuildUI.GoldPanel
var _portrait: TextureRect
var _name_label: Label
var _text_label: Label
var _next_btn: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	set_process(false)
	_build_ui()
	get_viewport().size_changed.connect(_fit_panel)
	# «Назад» в режиме back_closes_top_window: GamePause шлёт имя верхнего окна.
	GamePause.window_close_requested.connect(_on_window_close_requested)


func _on_window_close_requested(window_name: StringName) -> void:
	if window_name == WINDOW_NAME and _is_open:
		_finish()


# ------------------------------------------------------------ API

## lines — String или Array строк. on_closed вызывается один раз при закрытии.
## Если окно уже открыто, старый диалог закрывается штатно (его callback тоже один раз).
func open(speaker: String, portrait: Texture2D, lines, on_closed: Callable = Callable()) -> void:
	var displaced := Callable()
	if _is_open:
		displaced = _on_closed
		_on_closed = Callable()
		GamePause.pop_window(WINDOW_NAME)
		_is_open = false

	_is_open = true
	_on_closed = on_closed
	_lines.clear()
	if lines is Array:
		for l in lines:
			_lines.append(str(l))
	else:
		_lines.append(str(lines))
	if _lines.is_empty():
		_lines.append("")

	_name_label.text = speaker
	_portrait.texture = portrait
	_portrait_frame.visible = portrait != null

	get_parent().move_child(self, -1)  # поверх других окон
	_fit_panel()
	show()
	GamePause.push_window(WINDOW_NAME, self)
	_show_line(0)

	if displaced.is_valid():
		displaced.call()


func is_open() -> bool:
	return _is_open


# ------------------------------------------------------------ каркас

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.3)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(_on_tap)
	add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	add_child(margin)

	var bottom := VBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_END  # панель прижата к низу экрана
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(bottom)

	_panel = GuildUI.GoldPanel.new()
	_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_panel.gui_input.connect(_on_tap)
	bottom.add_child(_panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	_panel.add_child(row)

	# портрет
	_portrait_frame = GuildUI.GoldPanel.new(Color(0.04, 0.035, 0.05), GuildUI.GOLD, 2, false)
	_portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(_portrait_frame)
	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(PORTRAIT_PX, PORTRAIT_PX)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_frame.add_child(_portrait)

	# имя + текст
	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.add_theme_constant_override("separation", 6)
	row.add_child(text_col)

	_name_label = GuildUI.make_label("", 24, GuildUI.GOLD)
	text_col.add_child(_name_label)
	text_col.add_child(GuildUI.make_separator())

	_text_label = GuildUI.make_label("", 20, GuildUI.TEXT, true)
	_text_label.custom_minimum_size = Vector2(0, 84)  # 3 строки — панель не прыгает между репликами
	_text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text_col.add_child(_text_label)

	# кнопки справа: крестик закрытия сверху, «Далее» — внизу
	var btn_col := VBoxContainer.new()
	row.add_child(btn_col)
	var close_btn := GuildUI.make_button("✕", false, Vector2(52, 52))
	close_btn.tooltip_text = "Закрыть"
	close_btn.pressed.connect(_finish)
	btn_col.add_child(close_btn)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn_col.add_child(spacer)
	_next_btn = GuildUI.make_button(BTN_TEXT, true)
	_next_btn.pressed.connect(_on_next)
	btn_col.add_child(_next_btn)


func _fit_panel() -> void:
	var vp := get_viewport_rect().size
	_panel.custom_minimum_size = Vector2(minf(PANEL_MAX_W, vp.x - 28.0), 0)


# ------------------------------------------------------------ печатный эффект

func _show_line(i: int) -> void:
	_idx = i
	_text_label.text = _lines[i]
	_text_label.visible_characters = 0
	_t = 0.0
	_typing = true
	set_process(true)
	if _lines[i].is_empty():
		_finish_typing()


func _process(delta: float) -> void:
	if not _typing:
		set_process(false)
		return
	_t += delta * CHARS_PER_SEC
	var n := int(_t)
	if n >= _text_label.get_total_character_count():
		_finish_typing()
	else:
		_text_label.visible_characters = n


func _finish_typing() -> void:
	_typing = false
	_text_label.visible_characters = -1  # показать всё
	set_process(false)


# ------------------------------------------------------------ ввод

func _on_tap(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton  # тач эмулируется в мышь
	if mb and not mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and _typing:
		_finish_typing()


func _input(event: InputEvent) -> void:  # Enter/Space — для проверки на ПК
	if _is_open and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_on_next()


func _on_next() -> void:
	if not _is_open:
		return
	if _typing:
		_finish_typing()
		return
	if _idx + 1 >= _lines.size():
		_finish()
	else:
		_show_line(_idx + 1)


## Единственная точка закрытия. Состояние сбрасывается ДО вызова callback,
## поэтому callback может сразу открыть следующий диалог/окно.
func _finish() -> void:
	if not _is_open:
		return
	_is_open = false
	_typing = false
	set_process(false)
	hide()
	GamePause.pop_window(WINDOW_NAME)
	var cb := _on_closed
	_on_closed = Callable()  # второй раз не вызовется
	closed.emit()
	if cb.is_valid():
		cb.call()
