extends CanvasLayer
## HUD: состояние героя (HP, выносливость, статусы, часы), верхние кнопки,
## джойстик, единая кнопка руки + переключатель, и карточные панели в стиле
## окна торговли Марты (Алхимический стол Антонио, Верстак, Книга заклинаний,
## панели NPC, Заточка у Олега и Профиль).

const JoystickScript := preload("res://scripts/joystick.gd")
const Data := preload("res://scripts/data.gd")
const DialogWindow2Script := preload("res://claude/dialog_window2_claude.gd")
const DialogWindowScript := preload("res://claude/dialog_window_claude.gd")

var _game: Node
var _info_panel: PanelContainer
var _btn_pause: Button
var _btn_profile: Button
var _btn_inv: Button
var _dim: ColorRect
var _joy: Control
var _btn_hand: Button
var _btn_hand_switch: Button
var _btn_sprint: Button
var _clock_panel: PanelContainer
var _clock_label: Label
var _clock_text := ""
var _hint: Label

var _hp_fill_ok: StyleBoxFlat
var _hp_fill_low: StyleBoxFlat
var _hp_label: Label
var _hp_bar: ProgressBar
var _stamina_bar: ProgressBar
var _stamina_fill_ok: StyleBoxFlat
var _stamina_fill_low: StyleBoxFlat
var _status_label: Label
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
var _panel_body: VBoxContainer
var _mode := ""

var _dlg2: CanvasLayer
var _dlg_window: Control
var _banner_panel: PanelContainer
var _banner_title: Label
var _banner_sub: Label
var _banner_left := 0.0
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_left := 0.0
var _toast_queue: Array[String] = []
var _npc_text := ""
var _npc_provider := Callable()

const SPEAKER_NAMES := {
	"hero": "Антонио", "tom": "Том", "edward": "Эдвард", "marta": "Марта",
	"elder": "Фёдор", "oleg": "Олег", "anna": "Анна", "boris": "Борис",
}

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
	refresh()


func _ready() -> void:
	_build_info_card()
	_build_top_bar()
	_build_controls()

	_dim = ColorRect.new()
	_dim.color = GuildCardUI.COL_DIM
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.visible = false
	add_child(_dim)

	_build_panel()
	_build_toast()
	_build_windows()
	_build_banner()
	refresh()


func _build_info_card() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(14, 14)
	panel.add_theme_stylebox_override("panel", GuildCardUI.make_panel_style(
		Color(0.075, 0.068, 0.055, 0.88), GuildCardUI.COL_BORDER_SOFT, 1, 10, 14, 10))
	add_child(panel)
	_info_panel = panel

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	panel.add_child(vbox)

	var title := GuildCardUI.make_label("ГИЛЬДИЯ АВАНТЮРИСТОВ", 18, GuildCardUI.COL_GOLD)
	vbox.add_child(title)

	_zone_label = GuildCardUI.make_label("Осколье", 15, GuildCardUI.COL_TEXT)
	vbox.add_child(_zone_label)

	_hp_label = GuildCardUI.make_label("Здоровье: 100 / 100", 14, GuildCardUI.COL_TEXT)
	vbox.add_child(_hp_label)

	_hp_bar = ProgressBar.new()
	_hp_bar.min_value = 0
	_hp_bar.max_value = 100
	_hp_bar.value = 100
	_hp_bar.show_percentage = false
	_hp_bar.custom_minimum_size = Vector2(236, 13)
	var hp_bg := StyleBoxFlat.new()
	hp_bg.bg_color = Color(0.06, 0.06, 0.05, 0.95)
	hp_bg.set_corner_radius_all(4)
	_hp_bar.add_theme_stylebox_override("background", hp_bg)
	_hp_fill_ok = StyleBoxFlat.new()
	_hp_fill_ok.bg_color = Color(0.32, 0.78, 0.36)
	_hp_fill_ok.set_corner_radius_all(4)
	_hp_fill_low = StyleBoxFlat.new()
	_hp_fill_low.bg_color = Color(0.88, 0.25, 0.22)
	_hp_fill_low.set_corner_radius_all(4)
	_hp_bar.add_theme_stylebox_override("fill", _hp_fill_ok)
	vbox.add_child(_hp_bar)

	_stamina_bar = ProgressBar.new()
	_stamina_bar.min_value = 0.0
	_stamina_bar.max_value = 100.0
	_stamina_bar.value = 100.0
	_stamina_bar.show_percentage = false
	_stamina_bar.custom_minimum_size = Vector2(236, 8)
	var st_bg := StyleBoxFlat.new()
	st_bg.bg_color = Color(0.06, 0.06, 0.05, 0.95)
	st_bg.set_corner_radius_all(3)
	_stamina_bar.add_theme_stylebox_override("background", st_bg)
	_stamina_fill_ok = StyleBoxFlat.new()
	_stamina_fill_ok.bg_color = Color(0.92, 0.75, 0.24)
	_stamina_fill_ok.set_corner_radius_all(3)
	_stamina_fill_low = StyleBoxFlat.new()
	_stamina_fill_low.bg_color = Color(0.58, 0.38, 0.16)
	_stamina_fill_low.set_corner_radius_all(3)
	_stamina_bar.add_theme_stylebox_override("fill", _stamina_fill_ok)
	vbox.add_child(_stamina_bar)

	_status_label = GuildCardUI.make_label("", 13, GuildCardUI.COL_WARN)
	_status_label.visible = false
	vbox.add_child(_status_label)

	_meta_label = GuildCardUI.make_label("", 14, GuildCardUI.COL_TEXT)
	vbox.add_child(_meta_label)

	_story_label = GuildCardUI.make_label("", 13, GuildCardUI.COL_GOLD, true)
	_story_label.custom_minimum_size = Vector2(236, 0)
	_story_label.visible = false
	vbox.add_child(_story_label)


func _build_top_bar() -> void:
	_btn_pause = _make_top_button("Меню", -412)
	_btn_pause.pressed.connect(func() -> void: Events.menu_toggle_requested.emit())
	_btn_profile = _make_top_button("Профиль", -278)
	_btn_profile.pressed.connect(func() -> void: open_profile())
	_btn_inv = _make_top_button("Инвентарь", -144)
	_btn_inv.pressed.connect(func() -> void: open_inventory())

	_clock_panel = PanelContainer.new()
	_clock_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_clock_panel.position = Vector2(-132, 12)
	_clock_panel.size = Vector2(264, 36)
	_clock_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clock_panel.add_theme_stylebox_override("panel", GuildCardUI.make_panel_style(
		Color(0.075, 0.068, 0.055, 0.88), GuildCardUI.COL_BORDER_SOFT, 1, 16, 12, 4))
	add_child(_clock_panel)

	_clock_label = GuildCardUI.make_label("День 1 • 06:00 • Рассвет", 15, GuildCardUI.COL_GOLD)
	_clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clock_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_clock_panel.add_child(_clock_label)

	_msg_label = Label.new()
	_msg_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_msg_label.position = Vector2(-500, 166)
	_msg_label.size = Vector2(1000, 64)
	_msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_msg_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_msg_label.add_theme_font_size_override("font_size", 19)
	_msg_label.add_theme_color_override("font_color", GuildCardUI.COL_GOLD)
	_msg_label.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.03, 0.95))
	_msg_label.add_theme_constant_override("outline_size", 4)
	_msg_label.modulate.a = 0.0
	add_child(_msg_label)


func _build_controls() -> void:
	if not DisplayServer.is_touchscreen_available() and not OS.has_feature("android"):
		_hint = Label.new()
		_hint.text = "WASD — движение • E — действие • F — атака • Shift — спринт"
		_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		_hint.position = Vector2(-360, -30)
		_hint.size = Vector2(720, 22)
		_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_hint.add_theme_color_override("font_color", Color(0.95, 0.92, 0.85, 0.65))
		add_child(_hint)

	_joy = JoystickScript.new()
	_joy.anchor_top = 1.0
	_joy.anchor_bottom = 1.0
	_joy.offset_left = 34
	_joy.offset_top = -204
	_joy.offset_right = 204
	_joy.offset_bottom = -34
	add_child(_joy)

	_btn_hand = _make_round_button("res://assets/icons/simple_sword.png", "Действие руки", 104.0, Vector2(-122, -122))
	_btn_hand.button_down.connect(func() -> void:
		var p := get_tree().get_first_node_in_group("player")
		if p:
			if not p.try_action():
				p.try_attack())
	JellyUI.attach_button(_btn_hand, &"hud_action", false, true)

	_btn_hand_switch = GuildCardUI.make_dark_button("Рука", Vector2(84, 84), 15)
	_btn_hand_switch.tooltip_text = "Сменить предмет в руке"
	_btn_hand_switch.anchor_left = 1.0
	_btn_hand_switch.anchor_top = 1.0
	_btn_hand_switch.anchor_right = 1.0
	_btn_hand_switch.anchor_bottom = 1.0
	_btn_hand_switch.offset_left = -218
	_btn_hand_switch.offset_top = -112
	_btn_hand_switch.offset_right = -134
	_btn_hand_switch.offset_bottom = -28
	for st: String in ["normal", "hover", "pressed"]:
		var sw_sb := GuildCardUI.make_panel_style(
			Color(0.09, 0.08, 0.06, 0.84) if st == "normal" else Color(0.18, 0.15, 0.10, 0.92),
			GuildCardUI.COL_BORDER_GOLD, 2, 42, 4, 4)
		_btn_hand_switch.add_theme_stylebox_override(st, sw_sb)
	add_child(_btn_hand_switch)
	_btn_hand_switch.button_down.connect(func() -> void:
		if _game and _game.has_method("cycle_hand_tool"):
			_game.cycle_hand_tool())
	Inventory.equipment_changed.connect(_refresh_hand_button)
	_refresh_hand_button()

	_btn_sprint = GuildCardUI.make_dark_button("Спринт", Vector2(120, 44), 16)
	_btn_sprint.anchor_left = 1.0
	_btn_sprint.anchor_top = 1.0
	_btn_sprint.anchor_right = 1.0
	_btn_sprint.anchor_bottom = 1.0
	_btn_sprint.offset_left = -238
	_btn_sprint.offset_top = -194
	_btn_sprint.offset_right = -118
	_btn_sprint.offset_bottom = -150
	for st: String in ["normal", "hover", "pressed"]:
		var sb := GuildCardUI.make_panel_style(
			Color(0.09, 0.08, 0.06, 0.84) if st == "normal" else Color(0.20, 0.16, 0.10, 0.92),
			GuildCardUI.COL_BORDER_GOLD, 2, 22, 8, 4)
		_btn_sprint.add_theme_stylebox_override(st, sb)
	_btn_sprint.button_down.connect(func() -> void:
		var p := get_tree().get_first_node_in_group("player")
		if p:
			p.set("sprint_held", true))
	_btn_sprint.button_up.connect(func() -> void:
		var p := get_tree().get_first_node_in_group("player")
		if p:
			p.set("sprint_held", false))
	add_child(_btn_sprint)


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
			_game.set_ui_open(false))


func _build_banner() -> void:
	_banner_panel = PanelContainer.new()
	_banner_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner_panel.position = Vector2(-330, 62)
	_banner_panel.size = Vector2(660, 74)
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_panel.visible = false
	_banner_panel.add_theme_stylebox_override("panel", GuildCardUI.make_panel_style(
		Color(0.065, 0.060, 0.048, 0.86), GuildCardUI.COL_BORDER_GOLD, 2, 10, 14, 8))
	add_child(_banner_panel)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 2)
	_banner_panel.add_child(vb)

	_banner_title = GuildCardUI.make_label("", 24, GuildCardUI.COL_GOLD)
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_banner_title)

	_banner_sub = GuildCardUI.make_label("", 15, GuildCardUI.COL_TEXT)
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_banner_sub)


func show_zone_banner(title: String, subtitle: String) -> void:
	if _banner_panel == null:
		return
	_banner_title.text = title
	_banner_sub.text = subtitle
	_banner_panel.visible = true
	_banner_panel.modulate.a = 1.0
	_banner_left = 2.0


func _build_toast() -> void:
	_toast_panel = PanelContainer.new()
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.position = Vector2(-290, 114)
	_toast_panel.size = Vector2(580, 50)
	_toast_panel.visible = false
	_toast_panel.add_theme_stylebox_override("panel", GuildCardUI.make_panel_style(
		Color(0.14, 0.11, 0.04, 0.96), GuildCardUI.COL_GOLD, 2, 10, 12, 6))
	add_child(_toast_panel)
	_toast_label = GuildCardUI.make_label("", 18, GuildCardUI.COL_GOLD)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_panel.add_child(_toast_label)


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
	var b := GuildCardUI.make_dark_button(text, Vector2(126, 40), 16)
	b.anchor_left = 1.0
	b.anchor_right = 1.0
	b.offset_left = left
	b.offset_right = left + 126
	b.offset_top = 14
	b.offset_bottom = 54
	add_child(b)
	return b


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
	for state: String in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.09, 0.08, 0.06, 0.84) if state == "normal" else Color(0.20, 0.16, 0.10, 0.92)
		sb.border_color = GuildCardUI.COL_BORDER_GOLD
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(int(size / 2.0))
		sb.content_margin_left = size * 0.20
		sb.content_margin_right = size * 0.20
		sb.content_margin_top = size * 0.20
		sb.content_margin_bottom = size * 0.20
		b.add_theme_stylebox_override(state, sb)
	add_child(b)
	return b


## Главное карточное окно (Алхимический стол Антонио, Верстак, Книга заклинаний,
## панели NPC, Заточка у Олега, Профиль) — полностью в стиле TradeWindow Марты.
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

	_panel_title = GuildCardUI.make_label("", 24, GuildCardUI.COL_TEXT)
	title_col.add_child(_panel_title)

	_panel_sub = GuildCardUI.make_label("", 14, GuildCardUI.COL_MUTED, true)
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


func _refresh_panel_gold() -> void:
	for c in _panel_gold_slot.get_children():
		c.queue_free()
	if _game != null:
		_panel_gold_slot.add_child(GuildCardUI.make_gold_pill(int(_game.get("gold"))))


func _clear_body() -> void:
	for c in _panel_body.get_children():
		_panel_body.remove_child(c)
		c.queue_free()


func _set_chrome(v: bool) -> void:
	if not v:
		var p := get_tree().get_first_node_in_group("player")
		if p:
			p.set("sprint_held", false)
	for c in [_info_panel, _btn_pause, _btn_profile, _btn_inv, _joy, _btn_hand, _btn_hand_switch, _btn_sprint, _clock_panel, _hint]:
		if c:
			c.visible = v


func _open(mode: String, title: String, subtitle: String = "") -> void:
	_mode = mode
	_panel_title.text = title
	_panel_sub.text = subtitle
	_panel_sub.visible = subtitle != ""
	_refresh_panel_gold()
	_panel.visible = true
	_panel.modulate.a = 0.0
	var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_panel, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_CUBIC)
	if _dim:
		_dim.visible = true
	_set_chrome(false)
	if _msg_label:
		_msg_label.modulate.a = 0.0
		_msg_left = 0.0
	if _game and _game.has_method("set_ui_open"):
		_game.set_ui_open(true)
	GamePause.push_window(StringName(mode))
	_clear_body()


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


func _process(delta: float) -> void:
	if _clock_label != null:
		var clock_text := "День %d • %s • %s" % [TimeSystem.get_day(), TimeSystem.format_time(), _phase_name_ru()]
		if clock_text != _clock_text:
			_clock_text = clock_text
			_clock_label.text = clock_text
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
			"npc":
				_fill_npc()
			"enchant":
				_fill_enchant()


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
	_btn_hand.icon = load(icon_path)
	var info := Inventory.get_item_info(item)
	_btn_hand.tooltip_text = "Действие руки: %s" % String(info.get("name", "Рука")) if item != "" else "Действие руки"


func update_hp(hp: int, max_hp: int) -> void:
	if _hp_label:
		_hp_label.text = "Здоровье: %d / %d" % [maxi(hp, 0), max_hp]
	if _hp_bar:
		_hp_bar.max_value = max_hp
		_hp_bar.value = maxi(hp, 0)
		var ratio := float(maxi(hp, 0)) / float(max_hp) if max_hp > 0 else 1.0
		_hp_bar.add_theme_stylebox_override("fill", _hp_fill_low if ratio <= 0.30 else _hp_fill_ok)


func update_stamina(current: float, maximum: float, exhausted: bool = false) -> void:
	if _stamina_bar == null:
		return
	_stamina_bar.max_value = maxf(1.0, maximum)
	_stamina_bar.value = clampf(current, 0.0, _stamina_bar.max_value)
	_stamina_bar.add_theme_stylebox_override("fill", _stamina_fill_low if exhausted else _stamina_fill_ok)


func update_statuses(text: String) -> void:
	if _status_label == null:
		return
	_status_label.text = text
	_status_label.visible = text != ""


func update_resources(_res: Dictionary) -> void:
	refresh()


func show_message(text: String) -> void:
	if _msg_label:
		_msg_label.text = text
		_msg_left = 3.0
		_msg_label.modulate.a = 1.0


func show_dialog(title: String, body: String) -> void:
	if _game and _game.has_method("set_ui_open"):
		_game.set_ui_open(true)
	_dlg_window.open(title, null, [body])


func show_story_dialogue(lines: Array, on_done: Callable) -> void:
	var dlg_lines: Array = []
	for line in lines:
		var speaker := String(line.get("speaker", ""))
		var entry := {
			"speaker": String(SPEAKER_NAMES.get(speaker, speaker)),
			"text": String(line.get("text", "")),
		}
		if SPEAKER_PORTRAITS.has(speaker):
			entry["portrait"] = SPEAKER_PORTRAITS[speaker]
		dlg_lines.append(entry)
	if _game and _game.has_method("set_ui_open"):
		_game.set_ui_open(true)
	_dlg2.show_dialogue(dlg_lines, func() -> void:
		if _game and _game.has_method("set_ui_open"):
			_game.set_ui_open(false)
		if on_done.is_valid():
			on_done.call())


func is_dialogue_active() -> bool:
	return _dlg2 != null and _dlg2.is_active()


func advance_dialogue() -> void:
	if _dlg2 == null or not _dlg2.is_active():
		return
	if bool(_dlg2.get("_typing")):
		_dlg2.call("_complete_line")
	else:
		_dlg2.call("_next_line")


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
	var ridx := int(_game.get("guild_rank_index"))
	var next_text := "максимальный ранг"
	var rank_pct := 100.0
	if ridx < Data.RANK_THRESHOLDS.size() - 1:
		next_text = "до ранга %s: %d GP" % [Data.RANK_NAMES[ridx + 1], Data.RANK_THRESHOLDS[ridx + 1] - gxp]
		var span := float(Data.RANK_THRESHOLDS[ridx + 1] - Data.RANK_THRESHOLDS[ridx])
		if span > 0.0:
			rank_pct = clampf(float(gxp - Data.RANK_THRESHOLDS[ridx]) / span * 100.0, 0.0, 100.0)

	# Карточка героя и ранга
	var hero_card := GuildCardUI.make_card_panel(true)
	_panel_body.add_child(hero_card)
	var hbox := VBoxContainer.new()
	hbox.add_theme_constant_override("separation", 6)
	hero_card.add_child(hbox)
	hbox.add_child(GuildCardUI.make_label("Ранг гильдии: %s  (%d GP • %s)" % [rank, gxp, next_text], 17, GuildCardUI.COL_GOLD, true))

	var rank_bar := ProgressBar.new()
	rank_bar.max_value = 100.0
	rank_bar.value = rank_pct
	rank_bar.show_percentage = false
	rank_bar.custom_minimum_size = Vector2(0, 10)
	rank_bar.add_theme_stylebox_override("background", GuildCardUI.make_panel_style(GuildCardUI.COL_ICON_BG, GuildCardUI.COL_BORDER_SOFT, 1, 4, 0, 0))
	rank_bar.add_theme_stylebox_override("fill", GuildCardUI.make_panel_style(GuildCardUI.COL_BTN_GOLD, GuildCardUI.COL_GOLD, 0, 4, 0, 0))
	hbox.add_child(rank_bar)

	var stat_chips := HFlowContainer.new()
	stat_chips.add_theme_constant_override("h_separation", 8)
	stat_chips.add_theme_constant_override("v_separation", 6)
	hbox.add_child(stat_chips)
	stat_chips.add_child(GuildCardUI.make_chip("Уровень: %d (%d/%d XP)" % [int(_game.get("player_level")), int(_game.get("player_xp")), int(_game.get("player_xp_next"))], GuildCardUI.COL_TEXT))
	stat_chips.add_child(GuildCardUI.make_chip("Здоровье: %d/%d" % [int(_game.get("player_hp")), int(_game.get("player_max_hp"))], GuildCardUI.COL_STAT))
	stat_chips.add_child(GuildCardUI.make_chip("Урон: %d" % _game.get_player_damage(), GuildCardUI.COL_GOLD))
	stat_chips.add_child(GuildCardUI.make_chip("Защита: %d" % _game.get_player_defense(), GuildCardUI.COL_STAT))

	# Карточка экипировки (включая слот руки tool)
	var eq_card := GuildCardUI.make_card_panel()
	_panel_body.add_child(eq_card)
	var eq_box := VBoxContainer.new()
	eq_box.add_theme_constant_override("separation", 5)
	eq_card.add_child(eq_box)
	eq_box.add_child(GuildCardUI.make_label("Экипировка Антонио", 16, GuildCardUI.COL_GOLD))
	var slot_labels := {"weapon": "Оружие", "tool": "Инструмент (рука)", "helmet": "Шлем", "chest": "Броня", "shield": "Щит"}
	for slot: String in Inventory.SLOTS:
		var item_id := Inventory.get_equipped(slot)
		var slot_title: String = String(slot_labels.get(slot, slot))
		var line := "%s: — пусто —" % slot_title
		if item_id != "":
			var info := Inventory.get_item_info(item_id)
			var stats: Dictionary = info.get("stats", {})
			var bonus := ""
			if int(stats.get("damage", 0)) > 0:
				bonus = " (+%d урона)" % int(stats["damage"])
			if int(stats.get("defense", 0)) > 0:
				bonus = " (+%d защиты)" % int(stats["defense"])
			if _game.has_method("get_enchant_level") and int(_game.get_enchant_level(item_id)) > 0:
				bonus += " [+%d]" % int(_game.get_enchant_level(item_id))
			line = "%s: %s%s" % [slot_title, String(info.get("name", item_id)), bonus]
		eq_box.add_child(GuildCardUI.make_label(line, 14, GuildCardUI.COL_TEXT if item_id != "" else GuildCardUI.COL_MUTED))

	# Карточка активных заданий и сюжета
	var q_card := GuildCardUI.make_card_panel()
	_panel_body.add_child(q_card)
	var q_box := VBoxContainer.new()
	q_box.add_theme_constant_override("separation", 5)
	q_card.add_child(q_box)
	q_box.add_child(GuildCardUI.make_label("Активные задания", 16, GuildCardUI.COL_GOLD))
	if _game.has_method("get_story_tracker_text"):
		var tracker := String(_game.get_story_tracker_text())
		if tracker != "":
			q_box.add_child(GuildCardUI.make_label(tracker, 14, GuildCardUI.COL_STAT, true))
	var active: Array = _game.get_active_quests()
	if active.is_empty():
		q_box.add_child(GuildCardUI.make_label("Нет активных контрактов доски.", 14, GuildCardUI.COL_MUTED))
	for q in active:
		q_box.add_child(GuildCardUI.make_label("• %s — %s" % [String(q["title"]), String(q["progress_text"])], 14, GuildCardUI.COL_TEXT, true))

	# Достижения
	var ach_card := GuildCardUI.make_card_panel()
	_panel_body.add_child(ach_card)
	var ach_box := VBoxContainer.new()
	ach_box.add_theme_constant_override("separation", 4)
	ach_card.add_child(ach_box)
	ach_box.add_child(GuildCardUI.make_label("Достижения: %d / %d" % [
		Achievements.get_unlocked_count(), Achievements.get_all().size()], 16, GuildCardUI.COL_GOLD))
	for a in Achievements.get_all():
		var unlocked := bool(a["unlocked"])
		var txt := ("✓ %s — %s" % [String(a["name"]), String(a["description"])]) if unlocked else \
			("• %s — %s (%d/%d)" % [String(a["name"]), String(a["description"]), int(a["current"]), int(a["target"])])
		ach_box.add_child(GuildCardUI.make_label(txt, 13, GuildCardUI.COL_GOLD if unlocked else GuildCardUI.COL_MUTED, true))


# ---------------------------------------------------------------- inventory / board / trade
func open_inventory() -> void:
	if _mode != "":
		close_panels()
	if _game and _game.has_method("open_inventory_screen"):
		_game.open_inventory_screen()


func open_board() -> void:
	if _mode != "":
		close_panels()
	if _game and _game.has_method("open_quest_board"):
		_game.open_quest_board()


func open_trade() -> void:
	if _mode != "":
		close_panels()
	if _game and _game.has_method("open_trade_window"):
		_game.open_trade_window()


# ---------------------------------------------------------------- npc / craft stations / spellbook / enchant
## Панель станций Антонио (Алхимический стол, Верстак, Книга заклинаний) и всех NPC:
## рендерит каждую запись карточкой в стиле окна торговли Марты.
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


func open_enchant() -> void:
	_open("enchant", "Кузнец Олег — Заточка", "Каждый уровень даёт +1 к урону или защите без риска поломки.")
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