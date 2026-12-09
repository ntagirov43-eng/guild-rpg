class_name GlossyHudTheme
extends CanvasLayer
## Глянцевый HUD (Gemini, 2026-12-07; вариант А — глянец ВМЕСТО Марты).
## Стеклянные панели с шейдером из gemini/glossy_hud_theme_gemini.gd:
## карточка героя слева вверху, часы-капсула по центру, 3 глянцевые
## кнопки справа. Старый тёмный HUD прячется, значения — только из живых
## источников (main.gd, TimeSystem, сигналы Events).
## Исправлено по живому коду (BRIEF vad328c может отставать):
## - HUD берётся из main.hud (узла "HUD" и группы "hud" нет);
## - кнопки «Пауза» живьём нет — «Меню» через menu_toggle_requested
##   это же и вход в паузу; старые кнопки «Меню/Профиль/Инвентарь»
##   прячутся, их заменяют глянцевые;
## - _clock_panel не существует — подложка часов ищется по смещению
##   (-132, 8) среди детей hud; _hint (подсказки) НЕ прячется;
## - золото — «N з.», а не «● N» (символ ● может дать квадрат);
## - JellyUI.attach_button — только 2 аргумента, style_progress_bar —
##   живой метод jelly_ui.gd (простой StyleBoxFlat);
## - выносливость — сигнал Events.stamina_changed (2 аргумента);
##   hero_stamina_changed не существует; первичное значение — кэш
##   сигнала, иначе main.get_player_stamina();
## - день/уровень/золото/HP обновляются каждые 0.12 с, а не один раз;
## - баннер зоны и тосты НЕ прячутся (они не в _info_panel);
## - кнопки руки/спринта и джойстик — прямые дети hud, не в
##   _info_panel, и не попадают под скрытие.

const Data := preload("res://scripts/data.gd")
const META_STYLED: StringName = &"glossy_theme_applied"
const LEGACY_TOP_BUTTONS: Array[String] = ["Меню", "Профиль", "Инвентарь"]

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
var _mp_bar: ProgressBar
var _mp_val_lbl: Label
var _spell_row: HBoxContainer
var _spell_btns: Array[Button] = []
var _spell_icon_cache: Dictionary = {}
var _story_pill: Control
var _story_lbl: Label
var _status_pill: Control
var _status_lbl: Label
var _clock_lbl: Label
var _sync_accum: float = 0.0
var _last_stamina := -1.0
var _last_stamina_max := 100.0
var _hp_low_state: int = -1
var _stamina_low_state: int = -1
var _mp_low_state: int = -1
var _last_spell_refresh_msec := -100000
var _events: Node = null
var _event_conns: Array = []  # [signal_name, Callable] — для чистой отписки в _exit_tree


func bind(game: Node) -> void:
	_game = game
	if game != null:
		_hud = game.get("hud") as Node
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
	# Ширина 312: при 288 золото «350 з.» упиралось в скруглённый край
	# и точка обрезалась (скриншот 185).
	var hero_wrap := _make_glass_box(Vector2(312, 128), 18.0)
	hero_wrap.position = Vector2(14, 12)
	_root.add_child(hero_wrap)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	hero_wrap.get_node("Pad").add_child(vbox)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 6)
	vbox.add_child(top_row)

	_zone_lbl = _make_outlined_label("Осколье", 15, Color(1.0, 0.98, 0.92))
	_zone_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(_zone_lbl)

	_rank_lbl = _make_outlined_label("Ур.1 • F", 13, Color(0.76, 0.96, 1.0))
	top_row.add_child(_rank_lbl)

	_gold_lbl = _make_outlined_label("35 з.", 14, Color(1.0, 0.88, 0.36))
	top_row.add_child(_gold_lbl)
	# Отступ справа: фон-стекло — ребёнок панели и обрезан теми же
	# полями, что и текст, поэтому последняя метка всегда вплотную
	# к краю стекла и точка «350 з.» выглядит обрезанной.
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(10, 0)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(spacer)

	# Глянцевая полоса здоровья с цифрой поверх
	var hp_holder := Control.new()
	hp_holder.custom_minimum_size = Vector2(256, 20)
	vbox.add_child(hp_holder)

	_hp_bar = ProgressBar.new()
	_hp_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hp_bar.show_percentage = false
	_hp_bar.max_value = 100
	_hp_bar.value = 100
	JellyUI.style_progress_bar(_hp_bar, "green")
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
	JellyUI.style_progress_bar(_stamina_bar, "orange")
	vbox.add_child(_stamina_bar)

	# Глянцевая синяя полоса маны (MP) с цифрой поверх
	var mp_holder := Control.new()
	mp_holder.custom_minimum_size = Vector2(256, 16)
	vbox.add_child(mp_holder)

	_mp_bar = ProgressBar.new()
	_mp_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mp_bar.show_percentage = false
	_mp_bar.max_value = 30
	_mp_bar.value = 30
	JellyUI.style_progress_bar(_mp_bar, "blue")
	mp_holder.add_child(_mp_bar)

	_mp_val_lbl = _make_outlined_label("MP 30 / 30", 11, Color(0.86, 0.95, 1.0))
	_mp_val_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mp_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mp_val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mp_holder.add_child(_mp_val_lbl)

	# Компактная плашка активного сюжета под карточкой (прячется, если пуста)
	_story_pill = _make_glass_box(Vector2(312, 34), 14.0,
		Color(0.10, 0.44, 0.82, 0.84), Color(0.04, 0.24, 0.56, 0.88))
	_story_pill.position = Vector2(14, 146)
	_story_pill.visible = false
	_root.add_child(_story_pill)

	_story_lbl = _make_outlined_label("", 12, Color(1.0, 0.92, 0.62), true)
	_story_lbl.custom_minimum_size = Vector2(262, 0)
	_story_pill.get_node("Pad").add_child(_story_lbl)

	# Плашка активных статусов героя (яд/ожог/кровотечение/стан):
	# _status_label лежит в _info_panel старого HUD, который глянец
	# прячет, — статусы Этапа 1 были не видны на экране вообще.
	# Плашка живёт на том же месте, что и плашка сюжета (14,126);
	# сюжет при видимых статусах съезжает ниже (см. _sync_hud_values).
	_status_pill = _make_glass_box(Vector2(312, 30), 14.0,
		Color(0.66, 0.30, 0.08, 0.88), Color(0.42, 0.16, 0.04, 0.90))
	_status_pill.position = Vector2(14, 146)
	_status_pill.visible = false
	_root.add_child(_status_pill)

	_status_lbl = _make_outlined_label("", 13, Color(1.0, 0.85, 0.55))
	_status_lbl.custom_minimum_size = Vector2(262, 0)
	_status_lbl.clip_text = false
	_status_pill.get_node("Pad").add_child(_status_lbl)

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
	clock_pill.get_node("Pad").add_child(_clock_lbl)

	# --- Правый верх: 3 глянцевые желейные кнопки ---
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

	var b_menu := _make_jelly_top_btn("Меню", "blue", Vector2(106, 44))
	b_menu.pressed.connect(func() -> void: Events.menu_toggle_requested.emit())
	top_btns.add_child(b_menu)

	var b_prof := _make_jelly_top_btn("Профиль", "purple", Vector2(112, 44))
	b_prof.pressed.connect(func() -> void:
		if _hud != null and _hud.has_method("open_profile"):
			_hud.open_profile())
	top_btns.add_child(b_prof)

	var b_bag := _make_jelly_top_btn("Сумка", "orange", Vector2(106, 44))
	b_bag.pressed.connect(func() -> void:
		if _hud != null and _hud.has_method("open_inventory"):
			_hud.open_inventory())
	top_btns.add_child(b_bag)

	# --- Низ по центру: 3 сенсорные кнопки активных заклинаний (слоты 1–3) ---
	_spell_row = HBoxContainer.new()
	_spell_row.name = "SpellSlotButtons"
	_spell_row.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_spell_row.offset_left = -114
	_spell_row.offset_right = 114
	_spell_row.offset_top = -84
	_spell_row.offset_bottom = -20
	_spell_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_spell_row.add_theme_constant_override("separation", 12)
	_spell_row.visible = false
	_root.add_child(_spell_row)

	_spell_btns.clear()
	for i in 3:
		var sb := Button.new()
		sb.custom_minimum_size = Vector2(64, 64)
		sb.expand_icon = true
		sb.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sb.set_meta(META_STYLED, true)
		sb.pressed.connect(_on_spell_btn_pressed.bind(i))
		var cost_lbl := _make_outlined_label("", 11, Color(0.75, 0.92, 1.0))
		cost_lbl.name = "MpCost"
		cost_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		cost_lbl.offset_top = -18
		cost_lbl.offset_bottom = -2
		cost_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sb.add_child(cost_lbl)
		JellyUI.attach_button(sb, "purple")
		_spell_row.add_child(sb)
		_spell_btns.append(sb)


func _make_jelly_top_btn(title: String, preset: String, min_sz: Vector2) -> Button:
	var b := Button.new()
	b.text = title
	b.custom_minimum_size = min_sz
	b.add_theme_font_size_override("font_size", 15)
	b.set_meta(META_STYLED, true)
	# Глянец — из JellyUI.attach_button (шейдерный фон + белый текст
	# с обводкой); плоская StyleBoxFlat-заглушка убрана — attach
	# заменяет стайлбоксы пустыми, и плоская заливка перебила бы шейдер.
	JellyUI.attach_button(b, preset)
	return b


func _make_glass_box(
	min_sz: Vector2,
	radius: float,
	col_top: Color = Color(0.16, 0.74, 0.98, 0.88),
	col_bottom: Color = Color(0.05, 0.42, 0.86, 0.90)
) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = min_sz
	# Явный размер: custom_minimum_size один не даёт 312 — панель
	# вставала по минимуму контента (~294), а шейдер рисовал коробку
	# 312, и золото «350 з.» упиралось в край (скриншот 185, 2-й прогон).
	panel.size = min_sz
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# StyleBoxEmpty без полей: отступы теперь несёт Pad (иначе двойной отступ 28/16).
	# Override СОХРАНЁН: без него PanelContainer рисует дефолтный стайлбокс темы
	# поверх шейдерного стекла.
	var empty := StyleBoxEmpty.new()
	empty.content_margin_left = 0
	empty.content_margin_right = 0
	empty.content_margin_top = 0
	empty.content_margin_bottom = 0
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

	var pad := MarginContainer.new()
	pad.name = "Pad"
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", 14)
	pad.add_theme_constant_override("margin_right", 14)
	pad.add_theme_constant_override("margin_top", 8)
	pad.add_theme_constant_override("margin_bottom", 8)
	panel.add_child(pad)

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
	# Подложка часов — поле _clock_panel (добавлено пакетом 6, 264×34, (-132, 8)):
	# прямой lookup, запасной поиск — по смещению или размеру.
	var old_clock_panel := _hud.get("_clock_panel") as Control
	if old_clock_panel != null and old_clock_panel.visible:
		old_clock_panel.visible = false
	for child: Node in _hud.get_children():
		if child is PanelContainer:
			var pc := child as PanelContainer
			var is_clock_bg := (pc.offset_left == -132 and pc.offset_top == 8) or (is_equal_approx(pc.size.x, 264.0) and is_equal_approx(pc.size.y, 34.0))
			if is_clock_bg and pc.visible:
				pc.visible = false

	# Прячем все старые плоские верхние кнопки (кнопки руки/спринта
	# и джойстик — не в этом списке и не дети _info_panel, их не трогаем).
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
		# Только id, не сам узел: к моменту отложенного вызова узел может
		# быть уже freed (перестройка панелей) — передача freed-объекта
		# в отложенный вызов падала с "Cannot convert argument 1
		# from Object to Object" (90 ERROR в glossy-пробе). По id
		# instance_from_id вернёт null для freed-узла — тихий выход.
		call_deferred("_skin_control_by_id", node.get_instance_id())


func _skin_control_by_id(id: int) -> void:
	var obj: Object = instance_from_id(id)
	if obj == null or not (obj is Control):
		return
	_skin_control(obj)


func _skin_control(ctrl: Node) -> void:
	if ctrl == null or not is_instance_valid(ctrl) or not (ctrl is Control):
		return
	if ctrl.has_meta(META_STYLED):
		return
	if is_ancestor_of(ctrl):
		return

	if ctrl is Button:
		var btn := ctrl as Button
		# Не трогаем скрытые старые кнопки
		if btn.get_parent() == _hud and LEGACY_TOP_BUTTONS.has(btn.text):
			btn.visible = false
			return
		# Не перекрашиваем уже подключённые JellyUI-кнопки, ячейки InventoryScreen / RpgMenu
		if btn.has_meta(JellyUI.META_ATTACHED) or btn.has_meta("id") or _inside_class(btn, "InventoryScreen") or _inside_class(btn, "RpgMenu"):
			btn.set_meta(META_STYLED, true)
			return
		btn.set_meta(META_STYLED, true)
		var preset: String = _pick_button_preset(btn)
		# Живой attach_button — только scale-физика, 2 аргумента;
		# идемпотентен через jelly_attached, карточки не ломает.
		JellyUI.attach_button(btn, preset)
	elif ctrl is ProgressBar:
		var bar := ctrl as ProgressBar
		# Не трогаем мини-полосы HP над головами монстров в мире
		if bar.name == "OverheadHp":
			return
		bar.set_meta(META_STYLED, true)
		var bar_preset: String = "orange" if bar.name.to_lower().contains("stamina") else "green"
		JellyUI.style_progress_bar(bar, bar_preset)
	elif ctrl is HSlider:
		_style_glossy_slider(ctrl as HSlider)


static func _inside_class(node: Node, target_script_class: String) -> bool:
	var cur := node.get_parent()
	while cur != null:
		var scr: Script = cur.get_script() as Script
		if scr != null and scr.get_global_name() == StringName(target_script_class):
			return true
		cur = cur.get_parent()
	return false


func _pick_button_preset(btn: Button) -> String:
	var t: String = (btn.text + " " + btn.tooltip_text).to_lower()
	if t.contains("закрыт") or t.contains("отмен") or t.contains("выход") or t.contains("титульн") or t.contains("сброс"):
		return "red"
	if t.contains("купить") or t.contains("сделать") or t.contains("лечит") or t.contains("принят") \
			or t.contains("изучить") or t.contains("сохранить") or t.contains("продолжить") or t.contains("новая игра"):
		return "green"
	if t.contains("продать") or t.contains("заточ") or t.contains("действие руки") or t.contains("внести") or t.contains("обновить"):
		return "orange"
	if t.contains("рука") or t.contains("профиль") or t.contains("заклинан") or t.contains("навык") or t.contains("рывок"):
		return "purple"
	return "blue"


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
func _exit_tree() -> void:
	var tree := get_tree()
	if tree != null and tree.node_added.is_connected(_on_tree_node_added):
		tree.node_added.disconnect(_on_tree_node_added)
	if _events != null and is_instance_valid(_events):
		for pair: Array in _event_conns:
			if _events.is_connected(pair[0], pair[1]):
				_events.disconnect(pair[0], pair[1])
	_event_conns.clear()


func _safe_connect(sig: StringName, cb: Callable) -> void:
	if _events != null and _events.has_signal(sig) and not _events.is_connected(sig, cb):
		_events.connect(sig, cb)
		_event_conns.append([sig, cb])


func _connect_events() -> void:
	_events = get_node_or_null("/root/Events")
	if _events == null:
		return
	_safe_connect(&"hero_hp_changed", _on_hero_hp_changed)
	_safe_connect(&"gold_changed", _on_gold_changed)
	_safe_connect(&"stamina_changed", _on_stamina_changed)
	_safe_connect(&"mana_changed", _on_mana_changed)
	_safe_connect(&"spell_slots_changed", _on_spell_slots_changed)


func _on_hero_hp_changed(hp: int, mhp: int) -> void:
	_set_hp(hp, mhp)


func _on_gold_changed(total: int, _d: int, _r: StringName) -> void:
	if _gold_lbl != null:
		_gold_lbl.text = "%d з." % total


func _on_stamina_changed(cur: float, mx: float) -> void:
	_last_stamina = cur
	_last_stamina_max = mx
	_set_stamina(cur, mx)


func _on_mana_changed(current_mp: int, max_mp: int) -> void:
	_set_mp(current_mp, max_mp)


func _on_spell_slots_changed(_slots: Array) -> void:
	_refresh_spell_buttons(true)


func _on_spell_btn_pressed(slot_idx: int) -> void:
	if _game != null and _game.has_method("cast_spell_slot"):
		_game.cast_spell_slot(slot_idx)


func _sync_hud_values() -> void:
	if _game == null:
		return
	_zone_lbl.text = String(_game.get("current_zone_title"))
	_rank_lbl.text = "Ур.%d • %s" % [int(_game.get("player_level")), String(_game.get("guild_rank_name"))]
	_gold_lbl.text = "%d з." % int(_game.get("gold"))
	_set_hp(int(_game.get("player_hp")), int(_game.get("player_max_hp")))
	if _last_stamina >= 0.0:
		_set_stamina(_last_stamina, _last_stamina_max)
	elif _game.has_method("get_player_stamina"):
		var smax := 100.0
		if _game.has_method("get_player_stamina_max"):
			smax = float(_game.get_player_stamina_max())
		_set_stamina(float(_game.get_player_stamina()), smax)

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

	# Активные статусы героя — из того же источника, что и hud
	# (player.get_active_status_labels: статусы Этапа 1 + яд
	# PoisonSystem отдельной строкой). Плашка прячется, если пусто;
	# плашка сюжета при этом съезжает ниже, чтобы не пересекаться.
	var status_txt := ""
	var p: Node = _game.get("player") as Node
	if p != null and is_instance_valid(p) and p.has_method("get_active_status_labels"):
		var labels: Array[String] = p.get_active_status_labels()
		if not labels.is_empty():
			status_txt = ", ".join(labels)
	_status_lbl.text = status_txt
	_status_pill.visible = status_txt != ""
	_story_pill.position = Vector2(14, 182) if status_txt != "" else Vector2(14, 146)
	_set_mp(Spells.get_current_mp(), Spells.get_max_mp())
	_refresh_spell_buttons()


func _set_hp(hp: int, max_hp: int) -> void:
	_hp_bar.max_value = maxi(1, max_hp)
	_hp_bar.value = clampi(hp, 0, max_hp)
	_hp_val_lbl.text = "%d / %d" % [maxi(0, hp), max_hp]
	var low_i: int = 1 if (max_hp > 0 and float(hp) / float(max_hp) <= 0.30) else 0
	if low_i != _hp_low_state:
		_hp_low_state = low_i
		JellyUI.style_progress_bar(_hp_bar, "red" if low_i == 1 else "green")


func _set_stamina(cur: float, mx: float) -> void:
	_stamina_bar.max_value = maxf(1.0, mx)
	_stamina_bar.value = clampf(cur, 0.0, mx)
	var low_i: int = 1 if (mx > 0.0 and cur / mx <= 0.25) else 0
	if low_i != _stamina_low_state:
		_stamina_low_state = low_i
		JellyUI.style_progress_bar(_stamina_bar, "red" if low_i == 1 else "orange")


func _set_mp(cur: int, mx: int) -> void:
	if _mp_bar == null:
		return
	var safe_mx: int = maxi(1, mx)
	_mp_bar.max_value = safe_mx
	_mp_bar.value = clampi(cur, 0, safe_mx)
	_mp_val_lbl.text = "MP %d / %d" % [maxi(0, cur), safe_mx]
	var low_i: int = 1 if (float(cur) / float(safe_mx) <= 0.20) else 0
	if low_i != _mp_low_state:
		_mp_low_state = low_i
		JellyUI.style_progress_bar(_mp_bar, "purple" if low_i == 1 else "blue")


func _refresh_spell_buttons(force: bool = false) -> void:
	if _spell_row == null:
		return
	if not force:
		var now := Time.get_ticks_msec()
		if now - _last_spell_refresh_msec < 500:
			return
		_last_spell_refresh_msec = now
	var slots: Array = Spells.active_slots()
	var cur_mp: int = Spells.get_current_mp()
	var any_equipped := false
	for i in _spell_btns.size():
		var btn: Button = _spell_btns[i]
		var sid: String = String(slots[i]) if i < slots.size() else ""
		if sid == "" or not Spells.SPELLS.has(sid):
			btn.visible = false
			continue
		any_equipped = true
		btn.visible = true
		var sdata: Dictionary = Spells.SPELLS[sid]
		var mp_cost: int = int(sdata.get("mp_cost", 0))
		btn.tooltip_text = "%s (%d MP)" % [String(sdata.get("title", sid)), mp_cost]
		btn.disabled = cur_mp < mp_cost
		var cost_lbl := btn.get_node_or_null("MpCost") as Label
		if cost_lbl != null:
			cost_lbl.text = "%d MP" % mp_cost
		var icon_path: String = Data.icon_for(sid)
		if icon_path == "":
			icon_path = Data.icon_for("crystal")
		if icon_path != "" and ResourceLoader.exists(icon_path):
			if not _spell_icon_cache.has(icon_path):
				_spell_icon_cache[icon_path] = load(icon_path) as Texture2D
			btn.icon = _spell_icon_cache[icon_path]
	_spell_row.visible = any_equipped
