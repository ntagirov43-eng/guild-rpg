## РЕФЕРЕНС Gemini (глянцевый HUD): class_name снят 2026-12-07 — дубль
## class_name GlossyHudTheme ломал проект (кэш глобальных классов брал этот
## файл вместо живого scripts/glossy_hud_theme.gd, как было с JellyUI).
## class_name GlossyHudTheme
extends CanvasLayer

## Заменяет угловатый тёмный HUD на компактный глянцевый «желейный» интерфейс
## и автоматически стилизует все кнопки, шкалы и ползунки во всей игре.
## Работает поверх scripts/jelly_ui.gd и шины Events, не ломая методы hud.gd.

const META_STYLED: StringName = &"glossy_theme_applied"
const LEGACY_TOP_BUTTONS: Array[String] = ["Меню", "Профиль", "Инвентарь", "Пауза"]

const GLASS_PANEL_SHADER: String = """
shader_type canvas_item;

uniform vec2 box_size = vec2(260.0, 96.0);
uniform float corner_radius = 18.0;
uniform vec4 col_top : source_color = vec4(0.14, 0.72, 0.98, 0.90);
uniform vec4 col_bottom : source_color = vec4(0.05, 0.40, 0.84, 0.92);
uniform vec4 col_rim : source_color = vec4(0.62, 0.93, 1.00, 0.95);

float sd_round_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 sz = max(box_size, vec2(24.0));
	vec2 p = (UV - vec2(0.5)) * sz;
	vec2 half_sz = sz * 0.5 - vec2(2.0);
	float r = clamp(corner_radius, 4.0, min(half_sz.x, half_sz.y));
	float d = sd_round_box(p, half_sz, r);
	float a = smoothstep(0.9, -0.9, d);

	vec3 col = mix(col_top.rgb, col_bottom.rgb, clamp(UV.y, 0.0, 1.0));
	// Верхний влажный купол
	float dome = smoothstep(0.42, 0.04, UV.y) * smoothstep(-1.5, -5.0, d);
	col = mix(col, vec3(1.0), dome * 0.24);
	// Нижний мягкий рефлекс
	float refl = smoothstep(0.65, 0.96, UV.y) * smoothstep(-1.0, -5.0, d);
	col = mix(col, col_rim.rgb, refl * 0.22);
	// Глянцевый кант
	float rim = smoothstep(-3.0, -0.6, d) * a;
	col = mix(col, col_rim.rgb, rim * 0.80);

	COLOR = vec4(col, a * mix(col_top.a, col_bottom.a, UV.y));
}
"""

static var _glass_shader: Shader = null

var _game: Node = null
var _hud: Node = null
var _root: Control
var _zone_lbl: Label
var _rank_lbl: Label
var _gold_lbl: Label
var _hp_bar: ProgressBar
var _hp_val_lbl: Label
var _stamina_bar: ProgressBar
var _story_pill: Control
var _story_lbl: Label
var _clock_lbl: Label
var _sync_accum: float = 0.0


func bind(game: Node) -> void:
	_game = game
	_hud = game.get("hud") as Node if game != null else null
	_hide_legacy_hud()
	_skin_existing_tree()
	_sync_hud_values()


func _ready() -> void:
	layer = 18
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_glossy_hud()
	_connect_events()
	get_tree().node_added.connect(_on_tree_node_added)
	call_deferred("_auto_bind_if_needed")


func _auto_bind_if_needed() -> void:
	if _game == null:
		var g := get_tree().get_first_node_in_group("game")
		if g != null:
			bind(g)


func _process(delta: float) -> void:
	if _game == null:
		return
	_sync_accum += delta
	if _sync_accum < 0.12:
		return
	_sync_accum = 0.0
	_hide_legacy_hud()
	_update_visibility()
	if _root.visible:
		_sync_hud_values()


# ---------------------------------------------------------------- Глянцевый HUD
func _build_glossy_hud() -> void:
	_root = Control.new()
	_root.name = "GlossyHudRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# --- Левый верх: компактная глянцевая карточка героя ---
	var hero_wrap := _make_glass_box(Vector2(288, 108), 18.0)
	hero_wrap.position = Vector2(14, 12)
	_root.add_child(hero_wrap)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	hero_wrap.add_child(vbox)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	vbox.add_child(top_row)

	_zone_lbl = _make_outlined_label("Осколье", 16, Color(1.0, 0.98, 0.92))
	_zone_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(_zone_lbl)

	_rank_lbl = _make_outlined_label("Ур.1 • F", 14, Color(0.76, 0.96, 1.0))
	top_row.add_child(_rank_lbl)

	_gold_lbl = _make_outlined_label("● 35", 15, Color(1.0, 0.88, 0.36))
	top_row.add_child(_gold_lbl)

	# Глянцевая полоса здоровья с цифрой поверх
	var hp_holder := Control.new()
	hp_holder.custom_minimum_size = Vector2(256, 20)
	vbox.add_child(hp_holder)

	_hp_bar = ProgressBar.new()
	_hp_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hp_bar.show_percentage = false
	_hp_bar.max_value = 100
	_hp_bar.value = 100
	JellyUI.style_progress_bar(_hp_bar, &"green")
	hp_holder.add_child(_hp_bar)

	_hp_val_lbl = _make_outlined_label("100 / 100", 12, Color.WHITE)
	_hp_val_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hp_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp_val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_holder.add_child(_hp_val_lbl)

	# Глянцевая оранжевая полоса выносливости
	_stamina_bar = ProgressBar.new()
	_stamina_bar.custom_minimum_size = Vector2(256, 11)
	_stamina_bar.show_percentage = false
	_stamina_bar.max_value = 100
	_stamina_bar.value = 100
	JellyUI.style_progress_bar(_stamina_bar, &"orange")
	vbox.add_child(_stamina_bar)

	# Компактная плашка активного сюжета под карточкой (прячется, если пуста)
	_story_pill = _make_glass_box(Vector2(288, 34), 14.0,
		Color(0.10, 0.44, 0.82, 0.84), Color(0.04, 0.24, 0.56, 0.88))
	_story_pill.position = Vector2(14, 126)
	_story_pill.visible = false
	_root.add_child(_story_pill)

	_story_lbl = _make_outlined_label("", 12, Color(1.0, 0.92, 0.62), true)
	_story_lbl.custom_minimum_size = Vector2(262, 0)
	_story_pill.add_child(_story_lbl)

	# --- Центр сверху: глянцевые часы-капсула ---
	var clock_pill := _make_glass_box(Vector2(238, 38), 19.0)
	clock_pill.anchor_left = 0.5
	clock_pill.anchor_right = 0.5
	clock_pill.offset_left = -119
	clock_pill.offset_right = 119
	clock_pill.offset_top = 12
	clock_pill.offset_bottom = 50
	_root.add_child(clock_pill)

	_clock_lbl = _make_outlined_label("День 1 • 08:00 • День", 14, Color(1.0, 0.96, 0.82))
	_clock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clock_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	clock_pill.add_child(_clock_lbl)

	# --- Правый верх: 3 глянцевые желейные кнопки (как на референсах) ---
	var top_btns := HBoxContainer.new()
	top_btns.anchor_left = 1.0
	top_btns.anchor_right = 1.0
	top_btns.offset_left = -356
	top_btns.offset_right = -14
	top_btns.offset_top = 12
	top_btns.offset_bottom = 56
	top_btns.alignment = BoxContainer.ALIGNMENT_END
	top_btns.add_theme_constant_override("separation", 8)
	_root.add_child(top_btns)

	var b_menu := _make_jelly_top_btn("Меню", &"blue", Vector2(106, 44))
	b_menu.pressed.connect(func() -> void: Events.menu_toggle_requested.emit())
	top_btns.add_child(b_menu)

	var b_prof := _make_jelly_top_btn("Профиль", &"purple", Vector2(112, 44))
	b_prof.pressed.connect(func() -> void:
		if _hud != null and _hud.has_method("open_profile"):
			_hud.open_profile())
	top_btns.add_child(b_prof)

	var b_bag := _make_jelly_top_btn("Сумка", &"orange", Vector2(106, 44))
	b_bag.pressed.connect(func() -> void:
		if _hud != null and _hud.has_method("open_inventory"):
			_hud.open_inventory())
	top_btns.add_child(b_bag)


func _make_jelly_top_btn(title: String, preset: StringName, min_sz: Vector2) -> Button:
	var b := Button.new()
	b.text = title
	b.custom_minimum_size = min_sz
	b.add_theme_font_size_override("font_size", 15)
	b.set_meta(META_STYLED, true)
	JellyUI.attach_button(b, preset, true, false)
	return b


func _make_glass_box(
	min_sz: Vector2,
	radius: float,
	col_top: Color = Color(0.16, 0.74, 0.98, 0.88),
	col_bottom: Color = Color(0.05, 0.42, 0.86, 0.90)
) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = min_sz
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var empty := StyleBoxEmpty.new()
	empty.content_margin_left = 14
	empty.content_margin_right = 14
	empty.content_margin_top = 8
	empty.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", empty)

	if _glass_shader == null:
		_glass_shader = Shader.new()
		_glass_shader.code = GLASS_PANEL_SHADER

	var bg := ColorRect.new()
	bg.show_behind_parent = true
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = _glass_shader
	mat.set_shader_parameter("box_size", min_sz)
	mat.set_shader_parameter("corner_radius", radius)
	mat.set_shader_parameter("col_top", col_top)
	mat.set_shader_parameter("col_bottom", col_bottom)
	bg.material = mat
	panel.add_child(bg)

	panel.resized.connect(func() -> void:
		if is_instance_valid(bg) and bg.material is ShaderMaterial:
			(bg.material as ShaderMaterial).set_shader_parameter("box_size", panel.size))
	return panel


func _make_outlined_label(text: String, font_sz: int, col: Color, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_sz)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.06, 0.14, 0.92))
	l.add_theme_constant_override("outline_size", 3)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


# ---------------------------------------------------------------- Скрытие старого HUD и авто-скин всего GUI
func _hide_legacy_hud() -> void:
	if _hud == null or not is_instance_valid(_hud):
		return
	var old_info := _hud.get("_info_panel") as Control
	if old_info != null and old_info.visible:
		old_info.visible = false
	var old_clock := _hud.get("_clock_label") as Control
	if old_clock != null and old_clock.visible:
		old_clock.visible = false
	var old_clock_p := _hud.get("_clock_panel") as Control
	if old_clock_p != null and old_clock_p.visible:
		old_clock_p.visible = false
	var old_hint := _hud.get("_hint") as Control
	if old_hint != null and old_hint.visible:
		old_hint.visible = false

	# Прячем все старые плоские верхние кнопки (включая локальный btn_pause)
	for child: Node in _hud.get_children():
		if child is Button:
			var b := child as Button
			if LEGACY_TOP_BUTTONS.has(b.text) and b.visible:
				b.visible = false
			elif not b.has_meta(META_STYLED):
				_skin_control(b)


func _update_visibility() -> void:
	if _game == null:
		return
	var title_open: bool = _game.has_method("is_title_open") and bool(_game.is_title_open())
	var hud_vis: bool = _hud != null and bool(_hud.visible)
	var panel_open: bool = _hud != null and _hud.has_method("is_panel_open") and bool(_hud.is_panel_open())
	var ui_blocked: bool = bool(_game.get("ui_open")) or GamePause.is_blocked()
	_root.visible = hud_vis and not title_open and not panel_open and not ui_blocked


func _skin_existing_tree() -> void:
	var scene_root := get_tree().root
	if scene_root != null:
		_walk_and_skin(scene_root)


func _walk_and_skin(node: Node) -> void:
	if node == self:
		return
	if node is Control:
		_skin_control(node as Control)
	for child: Node in node.get_children():
		_walk_and_skin(child)


func _on_tree_node_added(node: Node) -> void:
	if node == self or is_ancestor_of(node):
		return
	if node is Control:
		call_deferred("_skin_control", node as Control)


func _skin_control(ctrl: Control) -> void:
	if ctrl == null or not is_instance_valid(ctrl) or ctrl.has_meta(META_STYLED):
		return
	if is_ancestor_of(ctrl):
		return

	if ctrl is Button:
		var btn := ctrl as Button
		# Не трогаем скрытые старые кнопки
		if btn.get_parent() == _hud and LEGACY_TOP_BUTTONS.has(btn.text):
			btn.visible = false
			return
		btn.set_meta(META_STYLED, true)
		var preset: StringName = _pick_button_preset(btn)
		var breathe: bool = (btn.tooltip_text.contains("Действие руки") or btn.text == "Новая игра")
		JellyUI.attach_button(btn, preset, true, breathe)
	elif ctrl is ProgressBar:
		var bar := ctrl as ProgressBar
		# Не трогаем мини-полосы HP над головами монстров в мире
		if bar.name == "OverheadHp":
			return
		bar.set_meta(META_STYLED, true)
		var bar_preset: StringName = &"orange" if bar.name.to_lower().contains("stamina") else &"green"
		JellyUI.style_progress_bar(bar, bar_preset)
	elif ctrl is HSlider:
		_style_glossy_slider(ctrl as HSlider)


func _pick_button_preset(btn: Button) -> StringName:
	var t: String = (btn.text + " " + btn.tooltip_text).to_lower()
	if t.contains("закрыт") or t.contains("отмен") or t.contains("выход") or t.contains("титульн") or t.contains("сброс"):
		return &"red"
	if t.contains("купить") or t.contains("сделать") or t.contains("лечит") or t.contains("принят") \
			or t.contains("изучить") or t.contains("сохранить") or t.contains("продолжить") or t.contains("новая игра"):
		return &"green"
	if t.contains("продать") or t.contains("заточ") or t.contains("действие руки") or t.contains("внести") or t.contains("обновить"):
		return &"orange"
	if t.contains("рука") or t.contains("профиль") or t.contains("заклинан") or t.contains("навык") or t.contains("рывок"):
		return &"purple"
	return &"blue"


func _style_glossy_slider(sl: HSlider) -> void:
	sl.set_meta(META_STYLED, true)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.06, 0.20, 0.44, 0.94)
	track.border_color = Color(0.28, 0.80, 1.00, 0.95)
	track.set_border_width_all(2)
	track.set_corner_radius_all(6)
	track.content_margin_top = 5
	track.content_margin_bottom = 5

	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(1.00, 0.66, 0.12, 1.0)
	fill.border_color = Color(1.00, 0.90, 0.46, 1.0)
	fill.border_width_top = 1
	fill.set_corner_radius_all(5)

	sl.add_theme_stylebox_override("slider", track)
	sl.add_theme_stylebox_override("grabber_area", fill)
	sl.add_theme_stylebox_override("grabber_area_highlight", fill)


# ---------------------------------------------------------------- Синхронизация данных
func _connect_events() -> void:
	var events := get_node_or_null("/root/Events")
	if events == null:
		return
	if events.has_signal(&"hero_hp_changed"):
		events.connect(&"hero_hp_changed", func(hp: int, mhp: int) -> void: _set_hp(hp, mhp))
	if events.has_signal(&"gold_changed"):
		events.connect(&"gold_changed", func(total: int, _d: int, _r: StringName) -> void:
			_gold_lbl.text = "● %d" % total)
	if events.has_signal(&"hero_stamina_changed"):
		events.connect(&"hero_stamina_changed", func(cur: float, mx: float, low: bool) -> void:
			_stamina_bar.max_value = maxf(1.0, mx)
			_stamina_bar.value = clampf(cur, 0.0, mx)
			JellyUI.style_progress_bar(_stamina_bar, &"red" if low else &"orange"))


func _sync_hud_values() -> void:
	if _game == null:
		return
	_zone_lbl.text = String(_game.get("current_zone_title"))
	_rank_lbl.text = "Ур.%d • %s" % [int(_game.get("player_level")), String(_game.get("guild_rank_name"))]
	_gold_lbl.text = "● %d" % int(_game.get("gold"))
	_set_hp(int(_game.get("player_hp")), int(_game.get("player_max_hp")))

	var phase_ru := "Ночь"
	match TimeSystem.get_phase_name():
		&"dawn": phase_ru = "Рассвет"
		&"day": phase_ru = "День"
		&"dusk": phase_ru = "Сумерки"
	_clock_lbl.text = "День %d • %s • %s" % [TimeSystem.get_day(), TimeSystem.format_time(), phase_ru]

	if _game.has_method("get_story_tracker_text"):
		var tr: String = String(_game.get_story_tracker_text())
		_story_lbl.text = tr
		_story_pill.visible = tr != ""


func _set_hp(hp: int, max_hp: int) -> void:
	_hp_bar.max_value = maxi(1, max_hp)
	_hp_bar.value = clampi(hp, 0, max_hp)
	_hp_val_lbl.text = "%d / %d" % [maxi(0, hp), max_hp]
	var low: bool = max_hp > 0 and float(hp) / float(max_hp) <= 0.30
	JellyUI.style_progress_bar(_hp_bar, &"red" if low else &"green")