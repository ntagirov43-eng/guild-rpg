extends Control
## Пауза-меню: «Продолжить» / «Сохранить» / «В титул».
## Его создаёт и показывает автолоад GamePause. О главной сцене и стеке окон меню
## ничего не знает — только три сигнала. UI строится кодом и берёт стиль из темы проекта.

signal resume_pressed
signal save_pressed
signal title_pressed

const PANEL_MAX_WIDTH := 560.0
const BUTTON_HEIGHT := 112.0
const BUTTON_FONT_SIZE := 40
const TITLE_FONT_SIZE := 56
const STATUS_FONT_SIZE := 30

var _btn_resume: Button
var _status: Label
var _status_token := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP  # съедает ВСЕ касания: окна под меню ввода не получают
	_build_ui()
	visible = false
	get_viewport().gui_focus_changed.connect(_on_focus_changed)


## Показать меню. Вызывает GamePause.
func open() -> void:
	_set_status("")
	visible = true
	# Фокус клавиатуры/геймпада не должен оставаться в окне под меню.
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null and not is_ancestor_of(focused):
		focused.release_focus()


## Скрыть меню. Вызывает GamePause.
func close() -> void:
	visible = false


## Короткая надпись под кнопками («Сохранено»), через пару секунд гаснет.
func show_status(text: String, seconds := 1.5) -> void:
	_set_status(text)
	var token := _status_token
	await get_tree().create_timer(seconds, true).timeout  # process_always = true: тикает и на паузе
	if token == _status_token:
		_set_status("")


func _set_status(text: String) -> void:
	_status_token += 1
	_status.text = text


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.65)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE  # касания ест корень
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	center.add_child(panel)

	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 36)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.custom_minimum_size.x = minf(PANEL_MAX_WIDTH, get_viewport_rect().size.x * 0.8)
	box.add_theme_constant_override("separation", 24)
	margin.add_child(box)

	var title := Label.new()
	title.text = "Пауза"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", TITLE_FONT_SIZE)
	box.add_child(title)

	_btn_resume = _add_button(box, "Продолжить", resume_pressed)
	_add_button(box, "Сохранить", save_pressed)
	_add_button(box, "В титул", title_pressed)

	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.custom_minimum_size.y = 44.0  # чтобы раскладка не прыгала, когда появляется надпись
	_status.add_theme_font_size_override("font_size", STATUS_FONT_SIZE)
	box.add_child(_status)


func _add_button(parent: Control, text: String, action: Signal) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = BUTTON_HEIGHT
	button.add_theme_font_size_override("font_size", BUTTON_FONT_SIZE)
	button.pressed.connect(func() -> void: action.emit())
	parent.add_child(button)
	return button


func _on_focus_changed(control: Control) -> void:
	# Пока меню открыто, фокус (стрелки / Tab / геймпад) не может уйти в окна под ним.
	if visible and not is_ancestor_of(control):
		_btn_resume.grab_focus.call_deferred()
