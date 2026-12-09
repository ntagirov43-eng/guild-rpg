class_name DialogWindow2
extends CanvasLayer
## Диалог: нижняя полоса на всю ширину, портрет в золотой рамке, табличка с именем,
## печатный эффект и мигающий «▼», когда фраза допечатана.
##
##     var d := DialogWindow2.new()
##     add_child(d)          # один раз; окно можно использовать повторно
##     d.show_dialogue([
##         {"speaker": "Том", "text": "Эй, ты ведь новый авантюрист?", "portrait": preload("res://...png")},
##         {"speaker": "", "text": "Том кивает в сторону частокола."},
##     ], _on_dialog_done)
##
## Строка: speaker (пусто — таблички нет), text (BBCode разрешён),
## portrait (Texture2D или путь "res://...", необязательно).
##
## Тап: пока печатается — допечатать, иначе — следующая реплика.
## on_done вызывается ровно один раз при ЛЮБОМ закрытии: после последней реплики,
## по «назад»/Esc, через close(), а также если узел удалили из дерева посреди диалога.

signal closed

const WINDOW_ID := &"dialog"
const LAYER := 60
const CHARS_PER_SEC := 45.0
const PAUSE_STRONG := 0.18 # после . ! ? …
const PAUSE_WEAK := 0.08 # после , ; : —
const TAP_DEBOUNCE_MS := 140 # защита от двойного события (касание + эмуляция мыши)
const OPEN_GUARD_MS := 150 # тап, открывший диалог, не должен его же и листать
const BAR_PAD := 20
const GAP := 16

## true — если у реплики нет portrait, рамка рисуется с первой буквой имени (раскладка не прыгает).
const PORTRAIT_PLACEHOLDER := true

# --- Стиль: значения подобраны по скриншотам, при желании замените на цвета GuildUI ---
const C_BAR := Color(0.075, 0.063, 0.055, 0.97)
const C_GOLD := Color("d2a94b")
const C_NAME := Color("f0cf6a")
const C_TEXT := Color("f5f0e6")

var _lines: Array = []
var _index := -1
var _on_done: Callable = Callable()
var _finished := true # true — диалог сейчас не идёт
var _pause_active := false
var _typing := false
var _char_timer := 0.0
var _plain := ""
var _total := 0
var _last_tap_ms := 0
var _opened_ms := 0
var _arrow_tween: Tween

var _root: Control
var _plate_margin: MarginContainer
var _plate: PanelContainer
var _name_label: Label
var _bar: PanelContainer
var _portrait_frame: PanelContainer
var _portrait_rect: TextureRect
var _text: RichTextLabel
var _arrow: Control
var _portrait_letter: Label


# ───────────────────────── Публичный API ─────────────────────────

func show_dialogue(lines: Array, on_done: Callable = Callable()) -> void:
	if not is_node_ready():
		await ready
	if not _finished:
		_finish() # предыдущий диалог закрываем штатно: его callback вызовется один раз
	if lines.is_empty():
		_call_safely(on_done)
		return
	_lines = lines.duplicate()
	_on_done = on_done
	_index = -1
	_finished = false
	_opened_ms = Time.get_ticks_msec()
	visible = true
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.1)
	_pause_push()
	_next_line()


func close() -> void:
	_finish()


func is_active() -> bool:
	return not _finished


# ───────────────────────── Жизненный цикл ─────────────────────────

func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_build_portrait_letter()
	get_viewport().size_changed.connect(_apply_layout)
	GamePause.window_close_requested.connect(_on_pause_close_requested)
	_apply_layout()
	visible = false
	set_process(false)


func _exit_tree() -> void:
	# Узел убрали посреди диалога — всё равно честно закрываем и зовём callback один раз.
	if _finished:
		return
	_finished = true
	var cb := _on_done
	_on_done = Callable()
	_pause_pop()
	if cb.is_valid():
		cb.call_deferred()


func _input(event: InputEvent) -> void:
	if _finished or not visible or not _is_top_window():
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_finish()
	elif event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_tap()


func _notification(what: int) -> void:
	# Кнопка/жест «назад» на Android (нужен application/config/quit_on_go_back = false)
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and not _finished and _is_top_window():
		_finish()


func _pause_push() -> void:
	if _pause_active:
		return
	_pause_active = true
	GamePause.push_window(WINDOW_ID, self)


func _pause_pop() -> void:
	if not _pause_active:
		return
	_pause_active = false
	GamePause.pop_window(WINDOW_ID)


# ───────────────────────── Ход диалога ─────────────────────────

func _next_line() -> void:
	_index += 1
	if _index >= _lines.size():
		_finish()
		return
	_show_line(_lines[_index])


func _show_line(line: Variant) -> void:
	var d: Dictionary = {}
	if line is Dictionary:
		d = line
	else:
		d = {"text": str(line)}
	var speaker := str(d.get("speaker", ""))
	var tex := _to_texture(d.get("portrait", null))
	var placeholder := tex == null and PORTRAIT_PLACEHOLDER and speaker != ""

	_name_label.text = speaker
	_plate.visible = speaker != ""
	_portrait_rect.texture = tex
	_portrait_letter.text = speaker.substr(0, 1).to_upper() if placeholder else ""
	_portrait_frame.visible = tex != null or placeholder
	_apply_layout()

	_text.text = str(d.get("text", ""))
	_plain = _text.get_parsed_text()
	_total = _text.get_total_character_count()
	_char_timer = 0.0
	if _total > 0:
		_typing = true
		_text.visible_characters = 0
		_set_arrow(false)
		set_process(true)
	else:
		_complete_line()


func _process(delta: float) -> void:
	if not _typing:
		return
	_char_timer -= delta
	var shown := _text.visible_characters
	while _char_timer <= 0.0 and shown < _total:
		shown += 1
		_char_timer += 1.0 / CHARS_PER_SEC + _pause_after(shown - 1)
	_text.visible_characters = shown
	if shown >= _total:
		_complete_line()


func _pause_after(i: int) -> float:
	if i < 0 or i >= _plain.length():
		return 0.0
	match _plain[i]:
		".", "!", "?", "…":
			return PAUSE_STRONG
		",", ";", ":", "—":
			return PAUSE_WEAK
	return 0.0


func _complete_line() -> void:
	_typing = false
	set_process(false)
	_text.visible_characters = -1
	_set_arrow(true)


func _tap() -> void:
	var now := Time.get_ticks_msec()
	if now - _last_tap_ms < TAP_DEBOUNCE_MS or now - _opened_ms < OPEN_GUARD_MS:
		return
	_last_tap_ms = now
	if _finished:
		return
	if _typing:
		_complete_line()
	else:
		_next_line()


func _on_root_gui_input(event: InputEvent) -> void:
	var tapped := false
	if event is InputEventScreenTouch:
		tapped = (event as InputEventScreenTouch).pressed
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		tapped = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	if tapped:
		_root.accept_event()
		_tap()


## Единственная точка закрытия: callback вызывается ровно один раз.
func _finish() -> void:
	if _finished:
		return
	_finished = true
	_typing = false
	set_process(false)
	var cb := _on_done
	_on_done = Callable()
	_set_arrow(false)
	visible = false
	_pause_pop() # сначала снимаем паузу — callback может сразу запустить следующий диалог
	_call_safely(cb)
	closed.emit()


func _call_safely(cb: Callable) -> void:
	if cb.is_valid():
		cb.call()


func _set_arrow(on: bool) -> void:
	if _arrow_tween and _arrow_tween.is_valid():
		_arrow_tween.kill()
	_arrow_tween = null
	_arrow.visible = on
	if on:
		_arrow.modulate.a = 1.0
		_arrow_tween = create_tween().set_loops()
		_arrow_tween.tween_property(_arrow, "modulate:a", 0.2, 0.5)
		_arrow_tween.tween_property(_arrow, "modulate:a", 1.0, 0.5)


# ───────────────────────── Построение интерфейса ─────────────────────────

func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP # мир под диалогом тапы не получает
	_root.gui_input.connect(_on_root_gui_input)
	add_child(_root)

	# Стопка у нижнего края: [табличка с именем] поверх [полосы]; растёт вверх.
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation", 0)
	_root.add_child(stack)
	stack.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	stack.grow_vertical = Control.GROW_DIRECTION_BEGIN
	stack.offset_left = 0
	stack.offset_right = 0
	stack.offset_top = 0
	stack.offset_bottom = 0

	_plate_margin = MarginContainer.new()
	_plate_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(_plate_margin)

	_plate = PanelContainer.new()
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var plate_sb := StyleBoxFlat.new()
	plate_sb.bg_color = C_BAR
	plate_sb.border_color = C_GOLD
	plate_sb.border_width_left = 2
	plate_sb.border_width_top = 2
	plate_sb.border_width_right = 2
	plate_sb.corner_radius_top_left = 8
	plate_sb.corner_radius_top_right = 8
	plate_sb.content_margin_left = 20
	plate_sb.content_margin_right = 20
	plate_sb.content_margin_top = 6
	plate_sb.content_margin_bottom = 5
	_plate.add_theme_stylebox_override("panel", plate_sb)
	_plate_margin.add_child(_plate)

	_name_label = Label.new()
	_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_label.add_theme_color_override("font_color", C_NAME)
	_plate.add_child(_name_label)

	_bar = PanelContainer.new()
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar_sb := StyleBoxFlat.new()
	bar_sb.bg_color = C_BAR
	bar_sb.border_color = C_GOLD
	bar_sb.border_width_top = 3
	_bar.add_theme_stylebox_override("panel", bar_sb)
	stack.add_child(_bar)

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", BAR_PAD)
	margin.add_theme_constant_override("margin_right", BAR_PAD)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	_bar.add_child(margin)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", GAP)
	margin.add_child(row)

	_portrait_frame = PanelContainer.new()
	_portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pf_sb := StyleBoxFlat.new()
	pf_sb.bg_color = Color("0b0a08")
	pf_sb.border_color = C_GOLD
	pf_sb.set_border_width_all(3)
	pf_sb.set_corner_radius_all(6)
	pf_sb.set_content_margin_all(3)
	_portrait_frame.add_theme_stylebox_override("panel", pf_sb)
	row.add_child(_portrait_frame)

	_portrait_rect = TextureRect.new()
	_portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_frame.add_child(_portrait_rect)

	var text_area := Control.new()
	text_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(text_area)

	_text = RichTextLabel.new()
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.bbcode_enabled = true
	_text.scroll_active = false
	_text.fit_content = false
	_text.add_theme_color_override("default_color", C_TEXT)
	_text.add_theme_constant_override("line_separation", 4)
	text_area.add_child(_text)
	_text.set_anchors_preset(Control.PRESET_FULL_RECT)
	_text.offset_left = 0
	_text.offset_top = 0
	_text.offset_right = -36 # место под «▼», чтобы текст не заезжал под индикатор
	_text.offset_bottom = 0

	# «▼» рисуется кодом, а не глифом шрифта
	_arrow = _Triangle.new()
	_arrow.visible = false
	text_area.add_child(_arrow)
	_arrow.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_arrow.offset_left = -26
	_arrow.offset_top = -22
	_arrow.offset_right = -6
	_arrow.offset_bottom = -6


## Размеры подстраиваются под высоту экрана (и при повороте/смене размера окна).
func _apply_layout() -> void:
	if _bar == null:
		return
	var vp := get_viewport().get_visible_rect().size
	var p := clampi(int(vp.y * 0.22), 96, 176)
	var fs := clampi(int(vp.y * 0.04), 18, 30)
	_portrait_frame.custom_minimum_size = Vector2(p, p)
	_bar.custom_minimum_size = Vector2(0, p + 36)
	_text.add_theme_font_size_override("normal_font_size", fs)
	_text.add_theme_font_size_override("bold_font_size", fs)
	_text.add_theme_font_size_override("italics_font_size", fs)
	_name_label.add_theme_font_size_override("font_size", maxi(fs - 2, 16))
	if _portrait_letter != null:
		_portrait_letter.add_theme_font_size_override("font_size", int(p * 0.5))
	var left := BAR_PAD
	if _portrait_frame.visible:
		left += p + GAP
	_plate_margin.add_theme_constant_override("margin_left", left)


## Буква для рамки портрета, когда картинки нет. Рамка — дочерний узел _portrait_frame.
func _build_portrait_letter() -> void:
	_portrait_letter = Label.new()
	_portrait_letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_portrait_letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_portrait_letter.add_theme_color_override("font_color", C_GOLD)
	_portrait_frame.add_child(_portrait_letter)


## «Назад» закрывает диалог, только если он сверху стека GamePause.
## Пустой стек тоже считаем «можно» — чтобы диалог не залип после GamePause.reset().
func _is_top_window() -> bool:
	var top: StringName = GamePause.top_window()
	return top == WINDOW_ID or top == &""


## GamePause сам просит закрыть верхнее окно (back_closes_top_window = true).
func _on_pause_close_requested(window_name: StringName) -> void:
	if window_name == WINDOW_ID:
		_finish() # no-op, если уже закрыт: callback всё равно ровно один раз


static func _to_texture(v: Variant) -> Texture2D:
	if v is Texture2D:
		return v
	if (v is String or v is StringName) and str(v) != "" and ResourceLoader.exists(str(v)):
		var res: Resource = load(str(v))
		if res is Texture2D:
			return res
	return null


class _Triangle extends Control:
	var color := Color("f0cf6a")

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_colored_polygon(PackedVector2Array([
			Vector2(0, 0), Vector2(size.x, 0), Vector2(size.x * 0.5, size.y),
		]), color)
