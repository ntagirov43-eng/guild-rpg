extends CanvasLayer
## HUD: состояние героя, ОТДЕЛЬНЫЕ кнопки «Профиль» и «Инвентарь»,
## панели профиля (статы, экипировка, активные задания и история),
## инвентаря (ресурсы и вещи с иконками, статами и назначением),
## доски заданий гильдии и торговли. Плюс джойстик и кнопки действий.

const JoystickScript := preload("res://scripts/joystick.gd")
const Data := preload("res://scripts/data.gd")
const GuildCardUI := preload("res://scripts/guild_card_ui.gd")
const DialogWindow2Script := preload("res://claude/dialog_window2_claude.gd")
const DialogWindowScript := preload("res://claude/dialog_window_claude.gd")

var _game: Node
var _info_panel: PanelContainer
var _btn_profile: Button
var _btn_inv: Button
var _btn_pause: Button # «Меню» (пауза) — поле, чтобы _set_chrome мог её прятать
var _dim: ColorRect
var _joy: Control
# Единая кнопка действия руки (меч/топор/кирка/нож/серп — по предмету в руке)
# + переключатель предмета в руке. Отдельных кнопок топора и меча нет.
var _btn_hand: Button
var _btn_hand_switch: Button
var _hand_icon_cache: Dictionary = {} # путь иконки -> Texture2D (не грузить заново при каждой смене)
var _btn_sprint: Button
var _btn_dodge: Button # «Рывок» (выносливость v2): 26 ед., неуязвимость 0.24 с
# Часы сверху по центру: день, время суток, фаза.
var _clock_panel: PanelContainer # подложка часов — поле, чтобы _set_chrome мог её прятать
var _clock_label: Label
var _clock_text := ""
var _hint: Label
var _hp_fill_ok: StyleBoxFlat
var _hp_fill_low: StyleBoxFlat
var _hp_label: Label
var _hp_bar: ProgressBar
# Этап 1: полоса выносливости и строка активных статусов героя.
var _stamina_label: Label
var _stamina_bar: ProgressBar
var _stamina_fill: StyleBoxFlat
var _status_label: Label
var _last_stamina_text := ""
var _last_status_text := "\n"
var _meta_label: Label
var _story_label: Label
var _zone_label: Label
var _msg_label: Label
var _msg_left := 0.0
var _panel: PanelContainer
var _panel_box: VBoxContainer
var _panel_title: Label
var _panel_sub: Label
var _panel_gold_slot: HBoxContainer
var _panel_fade: Tween
var _panel_body: VBoxContainer
var _mode := ""
var _selected_type := ""
var _selected_id := ""
# Сюжетный диалог: окно DialogWindow2 (Claude) — нижняя полоса, печатный
# эффект, callback ровно один раз при любом закрытии (окно ведёт его само).
var _dlg2: CanvasLayer
# Простое окно сообщения: DialogWindow (Claude, GuildUI) в своём слое.
var _dlg_window: Control
# Плашка зоны при входе: название + строка описания биома, тапы сквозь неё.
var _banner_panel: PanelContainer
var _banner_title: Label
var _banner_sub: Label
var _banner_left := 0.0
# Тост достижений (финальный проход): золотая плашка сверху по центру + очередь.
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_left := 0.0
var _toast_queue: Array[String] = []
# Панель жителя (скупка/услуги): текст + провайдер кнопок-действий из main.gd.
var _npc_text := ""
var _npc_provider := Callable()

const SPEAKER_NAMES := {
	"hero": "Антонио", "tom": "Том", "edward": "Эдвард", "marta": "Марта",
	"elder": "Фёдор", "oleg": "Олег", "anna": "Анна", "boris": "Борис",
	# Новые NPC сценария (части 1–3) и лесные девы.
	"mira": "Мира", "torin": "Торин", "elara": "Элара", "kain": "Каин",
	"garrick": "Гаррик", "lyra": "Лира", "veyra": "Вейра",
	"sylvia": "Сильвия", "luna": "Луна", "aurelia": "Аурелия",
}

# Портреты говорящих (комплект Gemini, лист 2) для сюжетных диалогов.
const SPEAKER_PORTRAITS := {
	"hero": preload("res://assets/sprites_new/portraits/hero.png"),
	"tom": preload("res://assets/sprites_new/portraits/tom.png"),
	"edward": preload("res://assets/sprites_new/portraits/edward.png"),
	"marta": preload("res://assets/sprites_new/portraits/marta.png"),
	"elder": preload("res://assets/sprites_new/portraits/elder.png"),
	"oleg": preload("res://assets/sprites_new/portraits/oleg.png"),
	"anna": preload("res://assets/sprites_new/portraits/anna.png"),
	"boris": preload("res://assets/sprites_new/portraits/boris.png"),
}


func bind_game(game: Node) -> void:
	_game = game
	# Этап 1: живое обновление выносливости и статусов через EventBus.
	Events.stamina_changed.connect(_on_stamina_changed)
	Events.status_applied.connect(_on_status_applied)
	refresh()


func _ready() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 16)
	# Стиль Марты: тёмный обсидиан + тонкая золотая рамка (отступы — 0,
	# их даёт MarginContainer внутри, как раньше).
	panel.add_theme_stylebox_override("panel", GuildCardUI.make_panel_style(
		GuildCardUI.COL_WIN_BG, GuildCardUI.COL_BORDER_SOFT, 1, 10, 0, 0))
	add_child(panel)
	_info_panel = panel
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	panel.add_child(margin)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	margin.add_child(vbox)
	var title := Label.new()
	title.text = "ГИЛЬДИЯ АВАНТЮРИСТОВ"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", GuildCardUI.COL_GOLD)
	vbox.add_child(title)
	_zone_label = Label.new()
	_zone_label.text = "Осколье"
	_zone_label.add_theme_font_size_override("font_size", 16)
	vbox.add_child(_zone_label)
	_hp_label = Label.new()
	_hp_label.text = "Здоровье: 100 / 100"
	vbox.add_child(_hp_label)
	_hp_bar = ProgressBar.new()
	_hp_bar.min_value = 0
	_hp_bar.max_value = 100
	_hp_bar.value = 100
	_hp_bar.show_percentage = false
	_hp_bar.custom_minimum_size = Vector2(230, 14)
	var hp_bg := StyleBoxFlat.new()
	hp_bg.bg_color = Color(0.08, 0.08, 0.08, 0.92)
	hp_bg.set_corner_radius_all(4)
	_hp_bar.add_theme_stylebox_override("background", hp_bg)
	_hp_fill_ok = StyleBoxFlat.new()
	_hp_fill_ok.bg_color = Color(0.30, 0.78, 0.32) # читаемый зелёный
	_hp_fill_ok.set_corner_radius_all(4)
	_hp_fill_low = StyleBoxFlat.new()
	_hp_fill_low.bg_color = Color(0.88, 0.24, 0.20) # красный при низком HP
	_hp_fill_low.set_corner_radius_all(4)
	_hp_bar.add_theme_stylebox_override("fill", _hp_fill_ok)
	vbox.add_child(_hp_bar)
	# Этап 1: выносливость героя (спринт/удар/реген) и активные статусы.
	_stamina_label = Label.new()
	_stamina_label.text = "Выносливость: 100 / 100"
	vbox.add_child(_stamina_label)
	_stamina_bar = ProgressBar.new()
	_stamina_bar.min_value = 0
	_stamina_bar.max_value = 100
	_stamina_bar.value = 100
	_stamina_bar.show_percentage = false
	_stamina_bar.custom_minimum_size = Vector2(230, 10)
	var stamina_bg := StyleBoxFlat.new()
	stamina_bg.bg_color = Color(0.08, 0.08, 0.08, 0.92)
	stamina_bg.set_corner_radius_all(4)
	_stamina_bar.add_theme_stylebox_override("background", stamina_bg)
	_stamina_fill = StyleBoxFlat.new()
	_stamina_fill.bg_color = Color(0.95, 0.8, 0.2) # жёлтая полоса выносливости
	_stamina_fill.set_corner_radius_all(4)
	_stamina_bar.add_theme_stylebox_override("fill", _stamina_fill)
	vbox.add_child(_stamina_bar)
	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 15)
	_status_label.add_theme_color_override("font_color", Color(1.0, 0.75, 0.4))
	_status_label.visible = false
	vbox.add_child(_status_label)
	_meta_label = Label.new()
	_meta_label.add_theme_font_size_override("font_size", 16)
	vbox.add_child(_meta_label)
	# Трекер сюжетного задания: всегда на виду в панели состояния.
	_story_label = Label.new()
	_story_label.add_theme_font_size_override("font_size", 15)
	_story_label.add_theme_color_override("font_color", Color(1.0, 0.87, 0.55))
	_story_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story_label.custom_minimum_size = Vector2(230, 0)
	_story_label.visible = false
	vbox.add_child(_story_label)

	var btn_profile := _make_top_button("Профиль", -286)
	btn_profile.pressed.connect(func() -> void: open_profile())
	_btn_profile = btn_profile
	var btn_inv := _make_top_button("Инвентарь", -146)
	btn_inv.pressed.connect(func() -> void: open_inventory())
	_btn_inv = btn_inv
	var btn_pause := _make_top_button("Меню", -426)
	btn_pause.pressed.connect(func() -> void: Events.menu_toggle_requested.emit())
	_btn_pause = btn_pause

	# Часы сверху по центру: «День N • HH:MM • фаза». Баннер зоны — на y=84,
	# тост — на y=118, кнопки Меню/Сумка — справа: часы с ними не пересекаются.
	# Подложка часов — плашка в стиле Марты (панель рисуется до метки).
	_clock_panel = PanelContainer.new()
	_clock_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_clock_panel.position = Vector2(-132, 8)
	_clock_panel.size = Vector2(264, 34)
	_clock_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clock_panel.add_theme_stylebox_override("panel", GuildCardUI.make_panel_style(
		GuildCardUI.COL_WIN_BG, GuildCardUI.COL_BORDER_SOFT, 1, 16, 12, 4))
	add_child(_clock_panel)
	_clock_label = Label.new()
	_clock_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_clock_label.position = Vector2(-130, 10)
	_clock_label.size = Vector2(260, 30)
	_clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clock_label.add_theme_font_size_override("font_size", 18)
	_clock_label.add_theme_color_override("font_color", Color(1.0, 0.87, 0.55))
	_clock_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_clock_label.add_theme_constant_override("shadow_offset_x", 1)
	_clock_label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_clock_label)

	_msg_label = Label.new()
	_msg_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_msg_label.position = Vector2(-550, 172)
	_msg_label.size = Vector2(1100, 64)
	_msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_msg_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_msg_label.add_theme_font_size_override("font_size", 20)
	_msg_label.add_theme_color_override("font_color", GuildCardUI.COL_GOLD)
	_msg_label.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.03, 0.95))
	_msg_label.add_theme_constant_override("outline_size", 4)
	_msg_label.modulate.a = 0.0
	add_child(_msg_label)

	# ПК-подсказки показываем только без сенсорного экрана: на телефоне они мусор.
	if not DisplayServer.is_touchscreen_available():
		_hint = Label.new()
		_hint.text = "WASD / стрелки — движение • E — действие • F — атака • Shift — спринт"
		_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		_hint.position = Vector2(-400, -34)
		_hint.size = Vector2(800, 24)
		_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
		add_child(_hint)

	_joy = JoystickScript.new()
	_joy.anchor_top = 1.0
	_joy.anchor_bottom = 1.0
	_joy.offset_left = 36
	_joy.offset_top = -206
	_joy.offset_right = 206
	_joy.offset_bottom = -36
	add_child(_joy)

	# Единая круглая кнопка действия руки: иконка — текущий предмет в руке
	# (меч/топор/кирка/нож/серп), нажатие — действие руки, а если рядом
	# нечего делать — удар по ближайшему монстру. Рядом — переключатель руки.
	_btn_hand = _make_round_button("res://assets/icons/simple_sword.png", "Действие руки", 104.0, Vector2(-122, -122))
	_btn_hand.button_down.connect(func() -> void:
		var p := get_tree().get_first_node_in_group("player")
		if p:
			if not p.try_action():
				p.try_attack())
	_btn_hand_switch = Button.new()
	_btn_hand_switch.text = "Рука"
	_btn_hand_switch.tooltip_text = "Сменить предмет в руке"
	_btn_hand_switch.add_theme_font_size_override("font_size", 16)
	_btn_hand_switch.anchor_left = 1.0
	_btn_hand_switch.anchor_top = 1.0
	_btn_hand_switch.anchor_right = 1.0
	_btn_hand_switch.anchor_bottom = 1.0
	_btn_hand_switch.offset_left = -218
	_btn_hand_switch.offset_top = -112
	_btn_hand_switch.offset_right = -134
	_btn_hand_switch.offset_bottom = -28
	for state in ["normal", "hover", "pressed"]:
		var sw_sb := StyleBoxFlat.new()
		sw_sb.bg_color = Color(0.10, 0.08, 0.06, 0.78) if state == "normal" else Color(0.22, 0.17, 0.10, 0.88)
		sw_sb.border_color = Color(0.80, 0.64, 0.32)
		sw_sb.set_border_width_all(2)
		sw_sb.set_corner_radius_all(42)
		_btn_hand_switch.add_theme_stylebox_override(state, sw_sb)
	add_child(_btn_hand_switch)
	_btn_hand_switch.button_down.connect(func() -> void:
		if _game and _game.has_method("cycle_hand_tool"):
			_game.cycle_hand_tool())
	Inventory.equipment_changed.connect(_refresh_hand_button)
	_refresh_hand_button()

	# Спринт (тач): удержание — бег ×1.6 без выносливости; отпускание —
	# обычная скорость. Десктопный аналог — Shift (действие "sprint").
	_btn_sprint = Button.new()
	_btn_sprint.text = "Спринт"
	_btn_sprint.tooltip_text = "Спринт"
	_btn_sprint.add_theme_font_size_override("font_size", 18)
	_btn_sprint.anchor_left = 1.0
	_btn_sprint.anchor_top = 1.0
	_btn_sprint.anchor_right = 1.0
	_btn_sprint.anchor_bottom = 1.0
	_btn_sprint.offset_left = -238
	_btn_sprint.offset_top = -196
	_btn_sprint.offset_right = -118
	_btn_sprint.offset_bottom = -152
	for state in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.10, 0.08, 0.06, 0.78) if state == "normal" else Color(0.22, 0.17, 0.10, 0.88)
		sb.border_color = Color(0.80, 0.64, 0.32)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(22)
		_btn_sprint.add_theme_stylebox_override(state, sb)
	_btn_sprint.button_down.connect(func() -> void:
		var p := get_tree().get_first_node_in_group("player")
		if p:
			p.set("sprint_held", true))
	_btn_sprint.button_up.connect(func() -> void:
		var p := get_tree().get_first_node_in_group("player")
		if p:
			p.set("sprint_held", false))
	add_child(_btn_sprint)

	# Рывок (выносливость v2): справа от «Спринта», выше кнопки меча —
	# offsets (-110,-194)..(-14,-150): не пересекается ни со спринтом
	# (-238..-118), ни с мечом (-122..-18 по x, -122..-18 по y),
	# ни с «Рукой» (-218..-134, -112..-28).
	_btn_dodge = GuildCardUI.make_dark_button("Рывок", Vector2(96, 44), 16)
	_btn_dodge.tooltip_text = "Рывок (пробел): 26 выносливости, неуязвимость 0.24 с"
	_btn_dodge.anchor_left = 1.0
	_btn_dodge.anchor_top = 1.0
	_btn_dodge.anchor_right = 1.0
	_btn_dodge.anchor_bottom = 1.0
	_btn_dodge.offset_left = -110
	_btn_dodge.offset_top = -194
	_btn_dodge.offset_right = -14
	_btn_dodge.offset_bottom = -150
	_btn_dodge.button_down.connect(func() -> void:
		var p := get_tree().get_first_node_in_group("player")
		if p and p.has_method("try_dodge"):
			p.try_dodge())
	add_child(_btn_dodge)

	# Затемнение под окнами: добавляется до панели, чтобы панель была поверх.
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0.55)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.visible = false
	add_child(_dim)

	_build_panel()
	_build_toast()
	_build_windows()
	_build_banner()
	refresh()
	# Часть 1: желейная физика кнопок HUD (идемпотентно; кнопки панелей,
	# создаваемые позже при открытии, подключаются в _open/_fill_*).
	JellyUI.attach_recursive(self, "hud_action")
	# Глянцевые кнопки (Gemini, 2026-12-07): явные пресеты тач-кнопок
	# поверх рекурсивного attach — attach идемпотентен, стиль
	# переприменяется, дыхание на кнопке руки включается.
	# _build_controls() живьём нет (контролы строятся инлайн выше).
	JellyUI.attach_button(_btn_hand, "orange", true, true)
	JellyUI.attach_button(_btn_hand_switch, "purple")
	JellyUI.attach_button(_btn_sprint, "blue")
	JellyUI.attach_button(_btn_dodge, "green")
	JellyUI.style_progress_bar(_hp_bar, "green")
	JellyUI.style_progress_bar(_stamina_bar, "orange")


## Новые окна Claude: диалог нижней полосой (DialogWindow2) и простое
## окно сообщений (DialogWindow) — вместо панельных диалогов HUD.
func _build_windows() -> void:
	_dlg2 = DialogWindow2Script.new()
	add_child(_dlg2)
	var dlg_layer := CanvasLayer.new()
	dlg_layer.layer = 65
	dlg_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(dlg_layer)
	_dlg_window = DialogWindowScript.new()
	dlg_layer.add_child(_dlg_window)
	_dlg_window.closed.connect(func() -> void:
		if _game and _game.has_method("set_ui_open"):
			_game.set_ui_open(false)
		if not is_panel_open():
			_set_chrome(true))


## Плашка зоны: по центру сверху, полупрозрачная, клики проходят сквозь.
func _build_banner() -> void:
	_banner_panel = PanelContainer.new()
	_banner_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner_panel.position = Vector2(-330, 84)
	_banner_panel.size = Vector2(660, 76)
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_panel.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.045, 0.04, 0.82)
	sb.border_color = Color(0.85, 0.68, 0.32, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	_banner_panel.add_theme_stylebox_override("panel", sb)
	add_child(_banner_panel)
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 2)
	_banner_panel.add_child(vb)
	_banner_title = Label.new()
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_title.add_theme_font_size_override("font_size", 26)
	_banner_title.add_theme_color_override("font_color", Color(1.0, 0.87, 0.55))
	_banner_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_banner_title)
	_banner_sub = Label.new()
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_sub.add_theme_font_size_override("font_size", 16)
	_banner_sub.add_theme_color_override("font_color", Color(0.92, 0.89, 0.82))
	_banner_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_banner_sub)


## Показать плашку зоны на ~2 секунды (вызывает main при входе в зону).
func show_zone_banner(title: String, subtitle: String) -> void:
	if _banner_panel == null:
		return
	_banner_title.text = title
	_banner_sub.text = subtitle
	_banner_panel.visible = true
	_banner_panel.modulate.a = 1.0
	_banner_left = 2.0


## Золотая плашка тоста достижений — поверх мира и HUD, но под окнами.
func _build_toast() -> void:
	_toast_panel = PanelContainer.new()
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.position = Vector2(-290, 118)
	_toast_panel.size = Vector2(580, 54)
	_toast_panel.visible = false
	# Тост — только информация: клики проходят сквозь (аудит 5.2).
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.12, 0.04, 0.95)
	sb.border_color = Color(0.95, 0.78, 0.35)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	_toast_panel.add_theme_stylebox_override("panel", sb)
	add_child(_toast_panel)
	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_label.add_theme_font_size_override("font_size", 19)
	_toast_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.5))
	_toast_panel.add_child(_toast_label)


## Всплывающее уведомление об открытом достижении (очередь — по одному).
func show_achievement_toast(ach_name: String) -> void:
	_toast_queue.append(ach_name)
	if _toast_left <= 0.0:
		_show_next_toast()


func _show_next_toast() -> void:
	if _toast_queue.is_empty():
		_toast_left = 0.0
		if _toast_panel:
			_toast_panel.visible = false
		return
	var ach_name: String = _toast_queue.pop_front()
	_toast_label.text = "Достижение открыто: «%s»" % ach_name
	_toast_panel.visible = true
	_toast_left = 3.5


func _make_top_button(text: String, left: float) -> Button:
	# Верхние кнопки — тёмные с золотой рамкой, как у Марты.
	var b := GuildCardUI.make_dark_button(text, Vector2(130, 42), 16)
	b.anchor_left = 1.0
	b.anchor_right = 1.0
	b.offset_left = left
	b.offset_right = left + 130
	b.offset_top = 16
	b.offset_bottom = 58
	add_child(b)
	return b


## Круглая сенсорная кнопка с иконкой из скачанного набора иконок.
func _make_round_button(icon_path: String, tip: String, size: float, left_top: Vector2) -> Button:
	var b := Button.new()
	b.tooltip_text = tip
	b.icon = load(icon_path)
	b.expand_icon = true
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.anchor_left = 1.0
	b.anchor_top = 1.0
	b.anchor_right = 1.0
	b.anchor_bottom = 1.0
	b.offset_left = left_top.x
	b.offset_top = left_top.y
	b.offset_right = left_top.x + size
	b.offset_bottom = left_top.y + size
	for state in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.10, 0.08, 0.06, 0.78) if state == "normal" else Color(0.22, 0.17, 0.10, 0.88)
		sb.border_color = Color(0.80, 0.64, 0.32)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(int(size / 2.0))
		sb.content_margin_left = size * 0.20
		sb.content_margin_right = size * 0.20
		sb.content_margin_top = size * 0.20
		sb.content_margin_bottom = size * 0.20
		b.add_theme_stylebox_override(state, sb)
	add_child(b)
	return b


## Главное окно (профиль, NPC/станции, книга заклинаний, заточка) — в стиле
## окна торговли Марты: тёмный обсидиан, золотая рамка, подзаголовок,
## золотая пилюля с золотом героя, разделитель; скролл только вертикальный.
func _build_panel() -> void:
	_panel = GuildCardUI.make_window_panel()
	_panel.anchor_left = 0.05
	_panel.anchor_right = 0.95
	_panel.anchor_top = 0.06
	_panel.anchor_bottom = 0.94
	_panel.visible = false
	add_child(_panel)
	_panel_box = VBoxContainer.new()
	_panel_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_panel_box.add_theme_constant_override("separation", 10)
	_panel.add_child(_panel_box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	_panel_box.add_child(head)
	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_theme_constant_override("separation", 2)
	head.add_child(title_col)
	_panel_title = Label.new()
	_panel_title.add_theme_font_size_override("font_size", 24)
	_panel_title.add_theme_color_override("font_color", GuildCardUI.COL_TEXT)
	_panel_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_col.add_child(_panel_title)
	_panel_sub = Label.new()
	_panel_sub.add_theme_font_size_override("font_size", 14)
	_panel_sub.add_theme_color_override("font_color", GuildCardUI.COL_MUTED)
	_panel_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel_sub.visible = false
	title_col.add_child(_panel_sub)
	_panel_gold_slot = HBoxContainer.new()
	_panel_gold_slot.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(_panel_gold_slot)
	var close_btn := GuildCardUI.make_dark_button("Закрыть", Vector2(114, 42), 16)
	close_btn.pressed.connect(func() -> void: close_panels())
	head.add_child(close_btn)
	var sep := ColorRect.new()
	sep.color = GuildCardUI.COL_BORDER_SOFT
	sep.custom_minimum_size = Vector2(0, 1)
	_panel_box.add_child(sep)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel_box.add_child(scroll)
	_panel_body = VBoxContainer.new()
	_panel_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel_body.add_theme_constant_override("separation", 10)
	scroll.add_child(_panel_body)


## Золотая пилюля с золотом героя в шапке окна (обновляется при открытии
## и после каждого действия в панели).
func _refresh_panel_gold() -> void:
	if _panel_gold_slot == null:
		return
	for c in _panel_gold_slot.get_children():
		_panel_gold_slot.remove_child(c)
		c.queue_free()
	if _game != null:
		_panel_gold_slot.add_child(GuildCardUI.make_gold_pill(int(_game.get("gold"))))


func _clear_body() -> void:
	for c in _panel_body.get_children():
		_panel_body.remove_child(c)
		c.queue_free()


## Весь игровой HUD (панель состояния, кнопки, джойстик, подсказка) разом.
func _set_chrome(v: bool) -> void:
	if not v:
		# Панель открылась, пока палец держал «Спринт», — не дать спринту
		# залипнуть: button_up у скрытой кнопки может не прийти.
		var p := get_tree().get_first_node_in_group("player")
		if p:
			p.set("sprint_held", false)
	for c in [_info_panel, _btn_profile, _btn_inv, _btn_pause, _clock_panel, _joy, _btn_hand, _btn_hand_switch, _btn_sprint, _btn_dodge, _clock_label, _hint]:
		if c:
			c.visible = v


func _open(mode: String, title: String, subtitle: String = "") -> void:
	_mode = mode
	_panel_title.text = title
	_panel_sub.text = subtitle
	_panel_sub.visible = subtitle != ""
	_refresh_panel_gold()
	_panel.visible = true
	# Короткое появление (0.14 с); твин живёт на паузе и гасится при
	# повторном открытии, чтобы не драться со следующим.
	if _panel_fade != null and _panel_fade.is_valid():
		_panel_fade.kill()
	_panel.modulate.a = 0.0
	_panel_fade = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_panel_fade.tween_property(_panel, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_CUBIC)
	if _dim:
		_dim.visible = true # полупрозрачное затемнение мира под окном
	_set_chrome(false) # HUD не просвечивает за окном
	if _msg_label:
		_msg_label.modulate.a = 0.0
		_msg_left = 0.0
	if _game and _game.has_method("set_ui_open"):
		_game.set_ui_open(true)
	# Окно на стеке GamePause: игра ставится на паузу (tree.paused).
	GamePause.push_window(StringName(mode))
	_clear_body()


## force=true — только из main (смерть/загрузка): обычный close НЕ должен
## отменять сюжетный диалог (его callback ведёт квест), force — осознанно
## может (DialogWindow2 при этом честно вызовет callback ровно один раз).
func close_panels(force := false) -> void:
	if not force and _dlg2 != null and _dlg2.is_active():
		return
	if force:
		if _dlg2 != null and _dlg2.is_active():
			_dlg2.close()
		if _dlg_window != null and _dlg_window.is_open():
			_dlg_window.call("_finish")
	if _mode != "":
		GamePause.pop_window(StringName(_mode))
	_panel.visible = false
	_mode = ""
	if _dim:
		_dim.visible = false
	_set_chrome(true)
	if _game and _game.has_method("set_ui_open"):
		_game.set_ui_open(false)


func is_panel_open() -> bool:
	return _panel.visible


func _label(text: String, size := 16) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	return l


func _process(delta: float) -> void:
	# Часы: обновлять только при смене строки (раз в игровую минуту).
	if _clock_label != null:
		var clock_text := "День %d • %s • %s" % [TimeSystem.get_day(), TimeSystem.format_time(), _phase_name_ru()]
		if clock_text != _clock_text:
			_clock_text = clock_text
			_clock_label.text = clock_text
	# Этап 1: выносливость и статусы — опросом (защита от смены текста
	# только при изменении значений — внутри update_stamina/update_status_labels).
	_refresh_combat()
	if _msg_left > 0.0:
		_msg_left -= delta
		_msg_label.modulate.a = clampf(_msg_left / 0.6, 0.0, 1.0)
	if _toast_left > 0.0:
		_toast_left -= delta
		if _toast_left <= 0.0:
			_show_next_toast()
	if _banner_left > 0.0:
		_banner_left -= delta
		if _banner_panel:
			_banner_panel.modulate.a = clampf(_banner_left / 0.5, 0.0, 1.0)
			if _banner_left <= 0.0:
				_banner_panel.visible = false


func refresh() -> void:
	if _game == null:
		return
	update_hp(int(_game.get("player_hp")), int(_game.get("player_max_hp")))
	_refresh_combat()
	if _zone_label:
		_zone_label.text = String(_game.get("current_zone_title"))
	if _meta_label:
		_meta_label.text = "Уровень %d • Ранг гильдии %s • Золото: %d" % [
			int(_game.get("player_level")), String(_game.get("guild_rank_name")), int(_game.get("gold"))]
	if _story_label and _game.has_method("get_story_tracker_text"):
		var tracker := String(_game.get_story_tracker_text())
		_story_label.text = tracker
		_story_label.visible = tracker != ""
	_refresh_hand_button()
	if _panel.visible:
		_refresh_panel_gold()
		match _mode:
			"profile":
				_fill_profile()
			"inventory":
				_fill_inventory()
			"npc":
				_fill_npc()
			"enchant":
				_fill_enchant()


## Русское имя фазы суток для часов HUD.
func _phase_name_ru() -> String:
	match TimeSystem.get_phase_name():
		&"dawn":
			return "Рассвет"
		&"day":
			return "День"
		&"dusk":
			return "Сумерки"
		_:
			return "Ночь"


## Иконка единой кнопки руки — по предмету в руке (меч/топор/кирка/нож/серп),
## пустая рука — меч как знак атаки.
func _refresh_hand_button() -> void:
	if _btn_hand == null:
		return
	var item := ""
	if _game and _game.has_method("get_active_hand_item"):
		item = String(_game.get_active_hand_item())
	elif Inventory.get_equipped("tool") != "":
		item = Inventory.get_equipped("tool")
	else:
		item = Inventory.get_equipped("weapon")
	var icon_path := Data.icon_for(item)
	if icon_path == "":
		icon_path = "res://assets/icons/simple_sword.png"
	var tex: Texture2D = _hand_icon_cache.get(icon_path, null)
	if tex == null:
		tex = load(icon_path)
		_hand_icon_cache[icon_path] = tex
	_btn_hand.icon = tex
	var info := Inventory.get_item_info(item)
	_btn_hand.tooltip_text = "Действие руки: %s" % String(info.get("name", "Рука")) if item != "" else "Действие руки"


func update_hp(hp: int, max_hp: int) -> void:
	if _hp_label:
		_hp_label.text = "Здоровье: %d / %d" % [maxi(hp, 0), max_hp]
	if _hp_bar:
		_hp_bar.max_value = max_hp
		_hp_bar.value = maxi(hp, 0)
		# Зелёная полоса при нормальном HP, красная — когда здоровья мало.
		var ratio := 1.0
		if max_hp > 0:
			ratio = float(maxi(hp, 0)) / float(max_hp)
		_hp_bar.add_theme_stylebox_override("fill", _hp_fill_low if ratio <= 0.30 else _hp_fill_ok)


## Этап 1: полоса выносливости героя.
func update_stamina(current: float, max_value: float) -> void:
	var text := "Выносливость: %d / %d" % [int(ceil(current)), int(max_value)]
	if text == _last_stamina_text:
		return
	_last_stamina_text = text
	if _stamina_label:
		_stamina_label.text = text
	if _stamina_bar:
		_stamina_bar.max_value = maxf(max_value, 1.0)
		_stamina_bar.value = clampf(current, 0.0, max_value)


## Этап 1: строка активных статусов героя (пусто — строка скрыта).
func update_status_labels(labels: Array[String]) -> void:
	var text := ""
	if not labels.is_empty():
		text = "Статусы: " + ", ".join(labels)
	if text == _last_status_text:
		return
	_last_status_text = text
	if _status_label:
		_status_label.text = text
		_status_label.visible = text != ""


## Этап 1: опрос боевого состояния героя (сигналы + refresh + каждый кадр).
func _refresh_combat() -> void:
	var player: Node = _game.get("player") if _game else null
	if player == null or not is_instance_valid(player):
		return
	if player.has_method("get_stamina") and player.has_method("get_stamina_max"):
		update_stamina(float(player.get_stamina()), float(player.get_stamina_max()))
	if player.has_method("get_active_status_labels"):
		update_status_labels(player.get_active_status_labels())


func _on_stamina_changed(current: float, max_value: float) -> void:
	update_stamina(current, max_value)


func _on_status_applied(target_id: String, _status_id: int, _duration: float) -> void:
	if target_id == "hero":
		_refresh_combat()


func update_resources(_res: Dictionary) -> void:
	refresh()


func show_message(text: String) -> void:
	if _msg_label:
		_msg_label.text = text
		_msg_left = 3.0
		_msg_label.modulate.a = 1.0


## Простое окно сообщения — DialogWindow (Claude): заголовок + текст,
## закрытие крестиком/«Далее»; мир на паузе GamePause (ставит само окно).
func show_dialog(title: String, body: String) -> void:
	if _game and _game.has_method("set_ui_open"):
		_game.set_ui_open(true)
	_set_chrome(false)
	_dlg_window.open(title, null, [body])


## Сюжетный диалог StoryQuestSystem окном DialogWindow2: нижняя полоса,
## табличка с именем, печатный эффект; on_done вызывается окном ровно один
## раз при любом закрытии (игра в этот момент берёт/сдаёт задание).
func show_story_dialogue(lines: Array, on_done: Callable) -> void:
	var dlg_lines: Array = []
	for line in lines:
		var speaker := String(line.get("speaker", ""))
		var mood := String(line.get("mood", "neutral"))
		var entry := {
			"speaker": String(SPEAKER_NAMES.get(speaker, speaker)),
			"text": String(line.get("text", "")),
		}
		# Порядок резолва портрета (сценарий, части 1–3):
		# 1) NpcSocialData — листы 3x2 всех 14 NPC (жители + новые);
		# 2) SPEAKER_PORTRAITS — одиночные PNG (hero и legacy);
		# 3) ForestMaidensData — портреты лесных дев.
		var portrait: Texture2D = NpcSocialData.get_portrait(speaker, mood)
		if portrait == null and SPEAKER_PORTRAITS.has(speaker):
			portrait = SPEAKER_PORTRAITS[speaker]
		if portrait == null and speaker in ["sylvia", "luna", "aurelia"]:
			portrait = ForestMaidensData.get_portrait(speaker, mood)
		if portrait != null:
			entry["portrait"] = portrait
		dlg_lines.append(entry)
	if _game and _game.has_method("set_ui_open"):
		_game.set_ui_open(true)
	_set_chrome(false)
	_dlg2.show_dialogue(dlg_lines, func() -> void:
		if _game and _game.has_method("set_ui_open"):
			_game.set_ui_open(false)
		if not is_panel_open():
			_set_chrome(true)
		if on_done.is_valid():
			on_done.call())


## Идёт ли сейчас сюжетный диалог (для тестов и скриншотов).
func is_dialogue_active() -> bool:
	return _dlg2 != null and _dlg2.is_active()


## Шаг диалога вперёд (автотесты/скриншоты): допечатать или дальше.
func advance_dialogue() -> void:
	if _dlg2 == null or not _dlg2.is_active():
		return
	if bool(_dlg2.get("_typing")):
		_dlg2.call("_complete_line")
	else:
		_dlg2.call("_next_line")


## Строка с иконкой из скачанного набора и подписью (профиль).
func _icon_row(icon_path: String, text: String, size := 16) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var tr := TextureRect.new()
	tr.texture = load(icon_path)
	tr.custom_minimum_size = Vector2(26, 26)
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(tr)
	var lab := _label(text, size)
	lab.autowrap_mode = TextServer.AUTOWRAP_OFF # иначе HBox сжимает подпись до одной буквы
	lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lab)
	return row


# ---------------------------------------------------------------- profile
func open_profile() -> void:
	_open("profile", "Профиль: Антонио", "Характеристики, экипировка, задания и достижения")
	_fill_profile()


func _fill_profile() -> void:
	_clear_body()
	if _game == null:
		return
	var rank := String(_game.get("guild_rank_name"))
	var gxp := int(_game.get("guild_xp"))
	var next_text := "максимальный ранг"
	var ridx := int(_game.get("guild_rank_index"))
	var rank_pct := 100.0
	if ridx < Data.RANK_THRESHOLDS.size() - 1:
		next_text = "до ранга %s: %d гильд. опыта" % [Data.RANK_NAMES[ridx + 1], Data.RANK_THRESHOLDS[ridx + 1] - gxp]
		var span := float(Data.RANK_THRESHOLDS[ridx + 1] - Data.RANK_THRESHOLDS[ridx])
		if span > 0.0:
			rank_pct = clampf(float(gxp - Data.RANK_THRESHOLDS[ridx]) / span * 100.0, 0.0, 100.0)
	# Карточка героя и ранга.
	var hero_card := GuildCardUI.make_card_panel(true)
	_panel_body.add_child(hero_card)
	var hbox := VBoxContainer.new()
	hbox.add_theme_constant_override("separation", 6)
	hero_card.add_child(hbox)
	hbox.add_child(GuildCardUI.make_label(
		"Член «Гильдии авантюристов» • Ранг гильдии: %s (гильд. опыт: %d, %s)" % [rank, gxp, next_text], 17, GuildCardUI.COL_GOLD, true))
	# Полоса прогресса до следующего ранга гильдии.
	var rank_bar := ProgressBar.new()
	rank_bar.min_value = 0
	rank_bar.max_value = 100
	rank_bar.value = rank_pct
	rank_bar.show_percentage = false
	rank_bar.custom_minimum_size = Vector2(230, 12)
	var rb_bg := StyleBoxFlat.new()
	rb_bg.bg_color = Color(0.08, 0.08, 0.08, 0.92)
	rb_bg.set_corner_radius_all(4)
	rank_bar.add_theme_stylebox_override("background", rb_bg)
	var rb_fill := StyleBoxFlat.new()
	rb_fill.bg_color = Color(0.85, 0.65, 0.25) # золотая — как цвет гильдии
	rb_fill.set_corner_radius_all(4)
	rank_bar.add_theme_stylebox_override("fill", rb_fill)
	hbox.add_child(rank_bar)
	var stat_chips := HFlowContainer.new()
	stat_chips.add_theme_constant_override("h_separation", 8)
	stat_chips.add_theme_constant_override("v_separation", 6)
	hbox.add_child(stat_chips)
	stat_chips.add_child(GuildCardUI.make_chip("Уровень: %d (%d/%d XP)" % [
		int(_game.get("player_level")), int(_game.get("player_xp")), int(_game.get("player_xp_next"))], GuildCardUI.COL_TEXT))
	stat_chips.add_child(GuildCardUI.make_chip("Здоровье: %d/%d" % [
		int(_game.get("player_hp")), int(_game.get("player_max_hp"))], GuildCardUI.COL_STAT))
	stat_chips.add_child(GuildCardUI.make_chip("Урон: %d (база %d + снаряжение, заточка и эффекты)" % [
		_game.get_player_damage(), int(_game.get("base_damage"))], GuildCardUI.COL_GOLD))
	stat_chips.add_child(GuildCardUI.make_chip("Защита: %d (надетая броня, щит и заточка)" % _game.get_player_defense(), GuildCardUI.COL_STAT))
	stat_chips.add_child(GuildCardUI.make_chip("Золото: %d" % int(_game.get("gold")), GuildCardUI.COL_GOLD))
	# Карточка экипировки.
	var eq_card := GuildCardUI.make_card_panel()
	_panel_body.add_child(eq_card)
	var eq_box := VBoxContainer.new()
	eq_box.add_theme_constant_override("separation", 5)
	eq_card.add_child(eq_box)
	eq_box.add_child(GuildCardUI.make_label("Надето:", 18, GuildCardUI.COL_GOLD))
	for slot in Data.SLOT_ORDER:
		var item_id := Inventory.get_equipped(slot)
		var line := "%s: —" % Data.SLOT_NAMES[slot]
		if item_id != "":
			var info := Inventory.get_item_info(item_id)
			var stats: Dictionary = info.get("stats", {})
			var bonus := ""
			if int(stats.get("damage", 0)) > 0:
				bonus = " (+%d урона)" % int(stats["damage"])
			if int(stats.get("defense", 0)) > 0:
				bonus = " (+%d защиты)" % int(stats["defense"])
			if _game.has_method("get_enchant_level"):
				var elvl := int(_game.get_enchant_level(item_id))
				if elvl > 0:
					bonus += " (заточка +%d)" % elvl
			line = "%s: %s%s" % [Data.SLOT_NAMES[slot], String(info["name"]), bonus]
		eq_box.add_child(GuildCardUI.make_label(line, 15, GuildCardUI.COL_TEXT if item_id != "" else GuildCardUI.COL_MUTED))
	# Карточка активных заданий и сюжета.
	var q_card := GuildCardUI.make_card_panel()
	_panel_body.add_child(q_card)
	var q_box := VBoxContainer.new()
	q_box.add_theme_constant_override("separation", 5)
	q_card.add_child(q_box)
	q_box.add_child(GuildCardUI.make_label("Активные задания", 18, GuildCardUI.COL_GOLD))
	var active: Array = _game.get_active_quests()
	if active.is_empty():
		q_box.add_child(GuildCardUI.make_label("Нет активных заданий. Загляните на доску в гильдии.", 15, GuildCardUI.COL_MUTED))
	for q in active:
		q_box.add_child(GuildCardUI.make_label("• %s — %s" % [String(q["title"]), String(q["progress_text"])], 15, GuildCardUI.COL_TEXT, true))
	if _game.has_method("get_story_tracker_text"):
		var tracker := String(_game.get_story_tracker_text())
		if tracker != "":
			q_box.add_child(HSeparator.new())
			q_box.add_child(GuildCardUI.make_label("Сюжетное задание", 18, GuildCardUI.COL_GOLD))
			q_box.add_child(GuildCardUI.make_label(tracker, 15, GuildCardUI.COL_STAT, true))
	# Карточка истории заданий.
	var h_card := GuildCardUI.make_card_panel()
	_panel_body.add_child(h_card)
	var h_box := VBoxContainer.new()
	h_box.add_theme_constant_override("separation", 5)
	h_card.add_child(h_box)
	h_box.add_child(GuildCardUI.make_label("История заданий", 18, GuildCardUI.COL_GOLD))
	var history: Array = _game.get("quest_history")
	if history.is_empty():
		h_box.add_child(GuildCardUI.make_label("Выполненных заданий пока нет.", 15, GuildCardUI.COL_MUTED))
	for h in history:
		h_box.add_child(GuildCardUI.make_label("День %d — %s. Награда: %s" % [
			int(h["day"]), String(h["title"]), String(h["reward_text"])], 15, GuildCardUI.COL_TEXT, true))
	# Карточка достижений (AchievementSystem, Claude): открыто X из 16, прогресс по каждому.
	var ach_card := GuildCardUI.make_card_panel()
	_panel_body.add_child(ach_card)
	var ach_box := VBoxContainer.new()
	ach_box.add_theme_constant_override("separation", 4)
	ach_card.add_child(ach_box)
	ach_box.add_child(GuildCardUI.make_label("Достижения: открыто %d из %d" % [
		Achievements.get_unlocked_count(), Achievements.get_all().size()], 18, GuildCardUI.COL_GOLD))
	for a in Achievements.get_all():
		var aline := ""
		if bool(a["unlocked"]):
			aline = "✓ %s — %s" % [String(a["name"]), String(a["description"])]
		else:
			aline = "• %s — %s (прогресс: %d/%d)" % [String(a["name"]), String(a["description"]),
				int(a["current"]), int(a["target"])]
		ach_box.add_child(GuildCardUI.make_label(aline, 15,
			GuildCardUI.COL_GOLD if bool(a["unlocked"]) else GuildCardUI.COL_MUTED, true))


# ---------------------------------------------------------------- inventory
## Сумка — новый отдельный экран InventoryScreen в main (кукла, сетка,
## карточка); HUD только делегирует. Старый _fill_inventory не используется.
func open_inventory() -> void:
	if _mode != "":
		close_panels()
	if _game and _game.has_method("open_inventory_screen"):
		_game.open_inventory_screen()


func _fill_inventory() -> void:
	_clear_body()
	if _game == null:
		return
	_panel_body.add_child(_label("Ресурсы и вещи героя. Выберите предмет, чтобы увидеть статы и назначение. Золото: %d" % int(_game.get("gold"))))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	_panel_body.add_child(grid)
	for kind in Data.RESOURCE_ORDER:
		var info := Inventory.get_item_info(kind)
		var b := Button.new()
		b.custom_minimum_size = Vector2(218, 64)
		b.icon = load(Data.icon_for(kind))
		b.expand_icon = true
		b.text = "%s ×%d" % [String(info["name"]), Inventory.get_count(kind)]
		b.pressed.connect(_on_select.bind("resource", kind))
		grid.add_child(b)
	for item_id in Data.GEAR_ORDER:
		if not _game.is_item_owned(item_id):
			continue
		var info := Inventory.get_item_info(item_id)
		var b := Button.new()
		b.custom_minimum_size = Vector2(218, 64)
		b.icon = load(Data.icon_for(item_id))
		b.expand_icon = true
		var tag := ""
		if Inventory.get_equipped(String(info["slot"])) == item_id:
			tag = " [надето]"
		if _game.has_method("get_enchant_level") and int(_game.get_enchant_level(item_id)) > 0:
			tag += " +%d" % int(_game.get_enchant_level(item_id))
		b.text = "%s%s" % [String(info["name"]), tag]
		b.pressed.connect(_on_select.bind("item", item_id))
		grid.add_child(b)
	# Расходники крафта: применяются прямо из инвентаря.
	var cons: Array[String] = []
	for cid in Data.CONSUMABLE_ORDER:
		if Inventory.get_count(cid) > 0:
			cons.append(cid)
	if not cons.is_empty():
		_panel_body.add_child(HSeparator.new())
		_panel_body.add_child(_label("Расходники (крафт у Марты):", 18))
		for cid in cons:
			var cinfo := Inventory.get_item_info(cid)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			_panel_body.add_child(row)
			var cl := _label("%s ×%d — %s" % [String(cinfo["name"]), Inventory.get_count(cid), String(cinfo["desc"])])
			cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(cl)
			var use_btn := Button.new()
			use_btn.text = "Использовать"
			var use_id := cid
			use_btn.pressed.connect(func() -> void:
				_game.use_consumable(use_id)
				_fill_inventory())
			row.add_child(use_btn)
	var detail := _label("Выберите вещь выше.", 17)
	detail.name = "DetailLabel"
	_panel_body.add_child(detail)
	if _selected_id != "":
		_update_detail()


func _on_select(sel_type: String, sel_id: String) -> void:
	_selected_type = sel_type
	_selected_id = sel_id
	_update_detail()


func _update_detail() -> void:
	var detail := _panel_body.get_node_or_null("DetailLabel") as Label
	if detail == null:
		return
	# удалить старую кнопку действия, если была
	var old := _panel_body.get_node_or_null("DetailAction")
	if old:
		_panel_body.remove_child(old)
		old.queue_free()
	if _selected_type == "resource":
		var info := Inventory.get_item_info(_selected_id)
		detail.text = "%s — в наличии: %d. Цена продажи торговцу: %d золота (50%% от цены). %s" % [
			String(info["name"]), Inventory.get_count(_selected_id),
			BalanceSystem.sell_price(int(info["price"])), String(info["desc"])]
	elif _selected_type == "item":
		var info := Inventory.get_item_info(_selected_id)
		var istats: Dictionary = info.get("stats", {})
		var stats := ""
		if int(istats.get("damage", 0)) > 0:
			stats = "Урон +%d. " % int(istats["damage"])
		if int(istats.get("defense", 0)) > 0:
			stats = "Защита +%d. " % int(istats["defense"])
		if _game.has_method("get_enchant_level"):
			var elvl := int(_game.get_enchant_level(_selected_id))
			if elvl > 0:
				var eff := int(istats.get("damage", 0)) + int(istats.get("defense", 0)) + elvl
				stats += "Заточка +%d (итоговый стат: %d). " % [elvl, eff]
		var is_eq := Inventory.get_equipped(String(info["slot"])) == _selected_id
		detail.text = "%s (%s). %s%s Сейчас: %s." % [
			String(info["name"]), Data.SLOT_NAMES[String(info["slot"])], stats,
			String(info["desc"]), "надето" if is_eq else "в сумке"]
		var btn := Button.new()
		btn.name = "DetailAction"
		btn.text = "Снять" if is_eq else "Надеть"
		btn.pressed.connect(func() -> void:
			_game.toggle_equip(_selected_id)
			_fill_inventory())
		_panel_body.add_child(btn)


# ---------------------------------------------------------------- guild board
## Доска заданий — окно QuestBoard (Claude) в main.gd; HUD только делегирует.
func open_board() -> void:
	if _mode != "":
		close_panels()
	if _game and _game.has_method("open_quest_board"):
		_game.open_quest_board()


# ---------------------------------------------------------------- trade
## Торговля — окно TradeWindow (Claude) в main.gd; HUD только делегирует.
func open_trade() -> void:
	if _mode != "":
		close_panels()
	if _game and _game.has_method("open_trade_window"):
		_game.open_trade_window()


# ---------------------------------------------------------------- npc panel & enchant
## Панель жителя: заголовок и текст задаёт main.gd, кнопки-действия строит
## провайдер (вызывается при каждом обновлении — лимиты и цены всегда свежие).
## Текст жителя — подзаголовок окна, действия — карточки в стиле Марты.
func open_npc_panel(title: String, text: String, provider: Callable) -> void:
	_npc_text = text
	_npc_provider = provider
	_open("npc", title, text)
	_fill_npc()


func _fill_npc() -> void:
	_clear_body()
	if _game == null or not _npc_provider.is_valid():
		return
	var actions: Array = _npc_provider.call()
	if actions.is_empty():
		_panel_body.add_child(GuildCardUI.make_label("Сейчас доступных действий нет.", 15, GuildCardUI.COL_MUTED))
		return
	for a_var: Variant in actions:
		var a: Dictionary = a_var
		var card := GuildCardUI.build_card_from_action(a, func() -> void:
			if _mode == "npc":
				_refresh_panel_gold()
				_fill_npc())
		_panel_body.add_child(card)


## Заточка у Олега: список своего снаряжения, уровни +0..+5, цены из main.gd.
func open_enchant() -> void:
	_open("enchant", "Заточка снаряжения — Олег", "Каждый уровень даёт +1 к урону или защите без риска поломки.")
	_fill_enchant()


func _fill_enchant() -> void:
	_clear_body()
	if _game == null:
		return
	var list: Array = _game.get_enchant_list()
	if list.is_empty():
		_panel_body.add_child(GuildCardUI.make_label("Нет снаряжения для заточки.", 15, GuildCardUI.COL_MUTED))
		return
	for entry_var: Variant in list:
		var entry: Dictionary = entry_var
		var eid: String = String(entry["id"])
		var info := Inventory.get_item_info(eid)
		var lvl := int(_game.get_enchant_level(eid))
		var can := bool(entry["can"])
		var cost: Dictionary = _game.enchant_cost(eid)
		var chips: Array = []
		var badge := "Макс. уровень"
		if not cost.is_empty():
			badge = "%d G" % int(cost.get("gold", 0))
			for rid_var: Variant in Dictionary(cost.get("res", {})).keys():
				var rid := String(rid_var)
				var need := int(cost["res"][rid_var])
				var have := Inventory.get_count(rid)
				var ok := have >= need
				var rname := String(Inventory.get_item_info(rid).get("name", rid))
				chips.append({
					"text": "%s: %d/%d" % [rname, have, need],
					"color": GuildCardUI.COL_STAT if ok else GuildCardUI.COL_WARN,
					"border": GuildCardUI.COL_BORDER_GOLD if ok else Color(0.62, 0.24, 0.22, 0.9),
				})
		var card := GuildCardUI.build_card({
			"title": "%s +%d" % [String(info.get("name", eid)), lvl],
			"stat": String(entry["text"]),
			"desc": String(info.get("desc", "")),
			"icon_path": Data.icon_for(eid),
			"chips": chips,
			"badge_text": badge,
			"btn_text": String(entry["button"]),
			"disabled": not can,
			"highlight": can,
			"on_press": func() -> void:
				_game.enchant_item(eid)
				_refresh_panel_gold()
				_fill_enchant(),
		})
		_panel_body.add_child(card)
