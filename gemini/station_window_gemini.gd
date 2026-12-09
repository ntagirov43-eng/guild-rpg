## РЕФЕРЕНС Gemini (окно станций): class_name снят 2026-12-07 — дубль
## class_name StationWindow мог увести кэш глобальных классов с живого
## scripts/station_window.gd на этот референсный файл.
extends CanvasLayer

## Единое окно станций крафта, Книги заклинаний и панели жителя.
## Стиль 1-в-1 как окно торговли Марты: тёмно-угольная панель,
## тонкая золотая рамка, шапка с названием, кнопка "Закрыть",
## две вкладки сверху, вертикальный список карточек.
## Горизонтальный скролл и обрезка текста убраны полностью:
## - список вертикальный (ScrollContainer без горизонтали);
## - длинные названия рецептов переносятся на 2 строки;
## - стоимость и количество — отдельными строками, не в одну линию;
## - кнопка действия — на всю ширину карточки.
## Поддерживает режимы:
## Mode.CRAFT — Алхимический стол / Верстак (рецепты CraftingStations)
## Mode.SPELLBOOK — Книга заклинаний (заклинания Spells)
## Mode.RESIDENT — панель жителя (услуги; вторая вкладка = готовые рецепты)

enum Mode { CRAFT, SPELLBOOK, RESIDENT }

const COL_BG := Color(0.09, 0.09, 0.10, 0.97)
const COL_PANEL := Color(0.13, 0.13, 0.14, 1.0)
const COL_CARD := Color(0.17, 0.17, 0.18, 1.0)
const COL_GOLD := Color(0.83, 0.65, 0.31, 1.0)
const COL_GOLD_DARK := Color(0.55, 0.42, 0.20, 1.0)
const COL_TEXT := Color(0.92, 0.92, 0.90, 1.0)
const COL_MUTED := Color(0.62, 0.62, 0.60, 1.0)
const COL_LOCKED := Color(0.45, 0.45, 0.44, 1.0)
const COL_GREEN := Color(0.45, 0.75, 0.45, 1.0)
const COL_RED := Color(0.85, 0.35, 0.30, 1.0)

const WIN_W := 460.0
const WIN_H := 640.0

var _mode: int = Mode.CRAFT
var _title := ""
var _station_id := ""
var _resident_id := ""
var _recipe_pairs: Array = []
var _spell_pairs: Array = []
var _service_pairs: Array = []
var _active_tab := 0
var _open := false

var _root: Control
var _title_label: Label
var _tab_all: Button
var _tab_ready: Button
var _tab_count_label: Label
var _scroll: ScrollContainer
var _list_box: VBoxContainer
var _close_btn: Button
var _gold_btn: Button

var _bounce_targets: Dictionary = {}

func _ready() -> void:
	layer = 10
	_build()
	hide()

func open_station(station_id: String, title: String) -> void:
	_mode = Mode.CRAFT
	_station_id = station_id
	_title = title
	_recipe_pairs = CraftingStations.get_station_recipes(station_id)
	_spell_pairs = []
	_service_pairs = []
	_active_tab = 0
	_setup_for_mode()
	_open_window()

func open_spellbook(title: String) -> void:
	_mode = Mode.SPELLBOOK
	_station_id = ""
	_title = title
	_recipe_pairs = []
	_service_pairs = []
	_spell_pairs = []
	for sp in Spells.ALL_SPELLS:
		var sid := String(sp.get("id", ""))
		var lvl: int = int(Spells.get_level(sid))
		_spell_pairs.append([sid, lvl])
	_active_tab = 0
	_setup_for_mode()
	_open_window()

func open_resident(resident_id: String, title: String) -> void:
	_mode = Mode.RESIDENT
	_resident_id = resident_id
	_title = title
	_station_id = ""
	_recipe_pairs = []
	_spell_pairs = []
	_service_pairs = _get_resident_services(resident_id)
	_active_tab = 0
	_setup_for_mode()
	_open_window()

func close_window() -> void:
	_open = false
	hide()

func is_open() -> bool:
	return _open

func is_resident_open_for(resident_id: String) -> bool:
	return _open and _mode == Mode.RESIDENT and _resident_id == resident_id

# ---------------------------------------------------------------- Построение UI
func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)
	dim.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			close_window()
	)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(WIN_W, WIN_H)
	var ps := StyleBoxFlat.new()
	ps.bg_color = COL_BG
	ps.border_color = COL_GOLD
	ps.set_border_width_all(2)
	ps.set_corner_radius_all(6)
	ps.content_margin_left = 16
	ps.content_margin_right = 16
	ps.content_margin_top = 14
	ps.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", ps)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	# --- Шапка: название + Закрыть ---
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	vbox.add_child(header)

	_title_label = Label.new()
	_title_label.text = _title
	_title_label.add_theme_font_size_override("font_size", 22)
	_title_label.add_theme_color_override("font_color", COL_GOLD)
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header.add_child(_title_label)

	_close_btn = Button.new()
	_close_btn.text = "Закрыть"
	_close_btn.custom_minimum_size = Vector2(86, 34)
	_close_btn.add_theme_font_size_override("font_size", 15)
	_make_gold_button(_close_btn, false)
	_close_btn.pressed.connect(close_window)
	header.add_child(_close_btn)

	# --- Вкладки ---
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	vbox.add_child(tabs)

	_tab_all = Button.new()
	_tab_all.toggle_mode = true
	_tab_all.button_pressed = true
	_tab_all.add_theme_font_size_override("font_size", 15)
	_tab_all.pressed.connect(func() -> void: _set_tab(0))
	tabs.add_child(_tab_all)

	_tab_ready = Button.new()
	_tab_ready.toggle_mode = true
	_tab_ready.add_theme_font_size_override("font_size", 15)
	_tab_ready.pressed.connect(func() -> void: _set_tab(1))
	tabs.add_child(_tab_ready)

	_tab_count_label = Label.new()
	_tab_count_label.add_theme_font_size_override("font_size", 13)
	_tab_count_label.add_theme_color_override("font_color", COL_MUTED)
	_tab_count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tab_count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tabs.add_child(_tab_count_label)

	# --- Список карточек (только вертикальный скролл) ---
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.follow_focus = true
	vbox.add_child(_scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 8)
	_scroll.add_child(_list_box)

	# --- Кнопка действия ---
	_gold_btn = Button.new()
	_gold_btn.text = ""
	_gold_btn.custom_minimum_size = Vector2(0, 44)
	_gold_btn.add_theme_font_size_override("font_size", 17)
	_make_gold_button(_gold_btn, true)
	_gold_btn.pressed.connect(_on_gold_pressed)
	vbox.add_child(_gold_btn)

func _make_gold_button(btn: Button, primary: bool) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = COL_GOLD if primary else Color(0.20, 0.20, 0.21, 1.0)
	normal.border_color = COL_GOLD
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(4)
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	normal.content_margin_top = 6
	normal.content_margin_bottom = 6

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.92, 0.76, 0.42, 1.0) if primary else Color(0.26, 0.26, 0.27, 1.0)

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = COL_GOLD_DARK if primary else Color(0.16, 0.16, 0.17, 1.0)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_stylebox_override("disabled", normal)
	btn.add_theme_color_override("font_color", Color(0.10, 0.08, 0.04, 1.0) if primary else COL_GOLD)
	btn.add_theme_color_override("font_hover_color", Color(0.10, 0.08, 0.04, 1.0) if primary else COL_GOLD)
	btn.add_theme_color_override("font_pressed_color", Color(0.95, 0.90, 0.75, 1.0) if primary else COL_GOLD)
	btn.add_theme_color_override("font_disabled_color", COL_MUTED)
	_attach_bounce(btn)

func _attach_bounce(btn: Button) -> void:
	# Самодостаточный пружинный отклик: кнопка чуть уменьшается при нажатии
	# и плавно возвращается. Без внешних зависимостей.
	if _bounce_targets.has(btn):
		return
	_bounce_targets[btn] = true
	btn.pivot_offset = btn.size / 2.0
	btn.resized.connect(func() -> void:
		btn.pivot_offset = btn.size / 2.0
	)
	btn.button_down.connect(func() -> void:
		var tw := btn.create_tween()
		tw.tween_property(btn, "scale", Vector2(0.96, 0.96), 0.06)
	)
	btn.button_up.connect(func() -> void:
		var tw := btn.create_tween()
		tw.tween_property(btn, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)

func _setup_for_mode() -> void:
	match _mode:
		Mode.CRAFT:
			_tab_all.text = "Все рецепты"
			_tab_ready.text = "Готовые к созданию"
			_gold_btn.visible = false
		Mode.SPELLBOOK:
			_tab_all.text = "Все заклинания"
			_tab_ready.text = "Изученные"
			_gold_btn.visible = false
		Mode.RESIDENT:
			_tab_all.text = "Услуги"
			_tab_ready.text = "Готовые рецепты"
			_gold_btn.visible = true
			_gold_btn.text = "Попросить сделать"
	_title_label.text = _title
	_tab_all.button_pressed = true
	_tab_ready.button_pressed = false

func _open_window() -> void:
	_rebuild_tabs()
	_rebuild_cards()
	_open = true
	show()
	GamePause.set_paused(true)

func _set_tab(tab: int) -> void:
	_active_tab = tab
	_tab_all.button_pressed = tab == 0
	_tab_ready.button_pressed = tab == 1
	_rebuild_tabs()
	_rebuild_cards()
	_scroll.scroll_vertical = 0

func _rebuild_tabs() -> void:
	var total := 0
	var ready := 0
	match _mode:
		Mode.CRAFT:
			total = _recipe_pairs.size()
			ready = _count_ready_recipes()
		Mode.SPELLBOOK:
			total = _spell_pairs.size()
			ready = _count_known_spells()
		Mode.RESIDENT:
			total = _service_pairs.size()
			ready = _count_ready_recipes()
	_tab_all.text = _tab_text_base(_tab_all.text) + " (%d)" % total
	_tab_ready.text = _tab_text_base(_tab_ready.text) + " (%d)" % ready
	_tab_count_label.text = "У вас: %d" % Inventory.get_gold()

func _tab_text_base(t: String) -> String:
	var idx := t.find(" (")
	if idx >= 0:
		return t.substr(0, idx)
	return t

func _count_known_spells() -> int:
	var count := 0
	for pair_var: Variant in _spell_pairs:
		var pair: Array = pair_var
		if int(pair[1]) > 0:
			count += 1
	return count

func _count_ready_recipes() -> int:
	var count := 0
	for pair_var: Variant in _recipe_pairs:
		var pair: Array = pair_var
		var chk: Dictionary = CraftingStations.can_craft(String(pair[0]), String(pair[1]))
		if bool(chk.get("ok", false)):
			count += 1
	return count

# ---------------------------------------------------------------- Рендер карточек
func _rebuild_cards() -> void:
	for c in _list_box.get_children():
		_list_box.remove_child(c)
		c.queue_free()

	match _mode:
		Mode.CRAFT:
			_fill_recipe_cards(_active_tab == 1)
		Mode.SPELLBOOK:
			_fill_spell_cards(_active_tab == 1)
		Mode.RESIDENT:
			if not _recipe_pairs.is_empty() and _active_tab == 1:
				_fill_recipe_cards(false)
			else:
				_fill_service_cards(_recipe_pairs.is_empty() and _active_tab == 1)

func _fill_recipe_cards(only_ready: bool) -> void:
	var shown := 0
	for pair_var: Variant in _recipe_pairs:
		var pair: Array = pair_var
		var recipe_id := String(pair[0])
		var station_id := String(pair[1])
		var chk: Dictionary = CraftingStations.can_craft(recipe_id, station_id)
		var ok := bool(chk.get("ok", false))
		if only_ready and not ok:
			continue
		shown += 1
		var rec: Dictionary = CraftingStations.get_recipe(recipe_id)
		var rname: String = String(rec.get("name", recipe_id))
		var rdesc: String = String(rec.get("desc", ""))
		var icon_id: String = String(rec.get("icon", recipe_id))
		var cost: Dictionary = chk.get("cost", {}) as Dictionary
		var result_id: String = String(rec.get("result", recipe_id))

		var card := _make_card()
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 10)
		card.add_child(top)

		var icon := _make_icon(Data.icon_for(icon_id))
		top.add_child(icon)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 2)
		top.add_child(info)

		var name_lbl := _make_label(rname, 16, COL_TEXT)
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(name_lbl)

		if rdesc != "":
			var desc_lbl := _make_label(rdesc, 13, COL_MUTED)
			desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info.add_child(desc_lbl)

		var cost_lbl := _make_label(_cost_text(cost), 13, COL_GOLD if ok else COL_MUTED)
		cost_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(cost_lbl)

		var have_lbl := _make_label("У вас: %d" % _count_have(result_id), 13, COL_MUTED)
		info.add_child(have_lbl)

		if not ok:
			var lock := Label.new()
			lock.text = "🔒"
			lock.add_theme_font_size_override("font_size", 20)
			lock.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			top.add_child(lock)

		var act := Button.new()
		act.text = "Создать" if ok else "Не хватает"
		act.disabled = not ok
		act.custom_minimum_size = Vector2(0, 38)
		act.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		act.add_theme_font_size_override("font_size", 15)
		_make_gold_button(act, ok)
		act.pressed.connect(func() -> void: _on_craft_pressed(recipe_id, station_id))
		card.add_child(act)

		_list_box.add_child(card)

	if shown == 0:
		_list_box.add_child(_make_empty("Здесь пока пусто."))

func _fill_spell_cards(only_known: bool) -> void:
	var shown := 0
	for pair_var: Variant in _spell_pairs:
		var pair: Array = pair_var
		var sid := String(pair[0])
		var lvl := int(pair[1])
		var known := lvl > 0
		if only_known and not known:
			continue
		shown += 1
		var sdata: Dictionary = Spells.get_spell(sid)
		var sname: String = String(sdata.get("name", sid))
		var sdesc: String = String(sdata.get("desc", ""))
		var icon_id: String = String(sdata.get("icon", sid))
		var scost: int = int(sdata.get("cost", 0))

		var card := _make_card()
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 10)
		card.add_child(top)

		var icon := _make_icon(Data.icon_for(icon_id))
		top.add_child(icon)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 2)
		top.add_child(info)

		var name_lbl := _make_label("%s  •  Ур. %d" % [sname, lvl], 16, COL_TEXT)
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(name_lbl)

		if sdesc != "":
			var desc_lbl := _make_label(sdesc, 13, COL_MUTED)
			desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info.add_child(desc_lbl)

		var cost_lbl := _make_label("Стоимость: %d золота" % scost, 13, COL_GOLD if known else COL_MUTED)
		info.add_child(cost_lbl)

		var have_lbl := _make_label("Изучено" if known else "Не изучено", 13, COL_GREEN if known else COL_MUTED)
		info.add_child(have_lbl)

		if not known:
			var lock := Label.new()
			lock.text = "🔒"
			lock.add_theme_font_size_override("font_size", 20)
			lock.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			top.add_child(lock)

		var act := Button.new()
		act.text = "Экипировать" if known else "Не изучено"
		act.disabled = not known
		act.custom_minimum_size = Vector2(0, 38)
		act.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		act.add_theme_font_size_override("font_size", 15)
		_make_gold_button(act, known)
		act.pressed.connect(func() -> void: _on_spell_pressed(sid))
		card.add_child(act)

		_list_box.add_child(card)

	if shown == 0:
		_list_box.add_child(_make_empty("Здесь пока пусто."))

func _fill_service_cards(only_ready: bool) -> void:
	var shown := 0
	for pair_var: Variant in _service_pairs:
		var pair: Array = pair_var
		var service_id := String(pair[0])
		var price := int(pair[1])
		var owned := _count_have(service_id) > 0
		var can_afford := Inventory.get_gold() >= price
		if only_ready and not can_afford:
			continue
		shown += 1
		var sname := service_id.capitalize()
		var icon_id := service_id

		var card := _make_card()
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 10)
		card.add_child(top)

		var icon := _make_icon(Data.icon_for(icon_id))
		top.add_child(icon)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 2)
		top.add_child(info)

		var name_lbl := _make_label(sname, 16, COL_TEXT)
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(name_lbl)

		var price_lbl := _make_label("Цена: %d золота" % price, 13, COL_GOLD if can_afford else COL_MUTED)
		info.add_child(price_lbl)

		var have_lbl := _make_label("У вас: %d" % _count_have(service_id), 13, COL_MUTED)
		info.add_child(have_lbl)

		if owned:
			var own_lbl := _make_label("Уже куплено", 13, COL_GREEN)
			info.add_child(own_lbl)

		var act := Button.new()
		act.text = "Купить" if can_afford else "Не хватает золота"
		act.disabled = not can_afford
		act.custom_minimum_size = Vector2(0, 38)
		act.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		act.add_theme_font_size_override("font_size", 15)
		_make_gold_button(act, can_afford)
		act.pressed.connect(func() -> void: _on_service_pressed(service_id, price))
		card.add_child(act)

		_list_box.add_child(card)

	if shown == 0:
		_list_box.add_child(_make_empty("Здесь пока пусто."))

# ---------------------------------------------------------------- Карточки / иконки / тексты
func _make_card() -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = COL_CARD
	sb.border_color = Color(0.30, 0.30, 0.31, 1.0)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	card.add_theme_stylebox_override("panel", sb)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	card.add_child(vb)
	return card

func _make_icon(tex: Texture2D) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(52, 52)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.10, 0.11, 1.0)
	sb.border_color = COL_GOLD
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	frame.add_theme_stylebox_override("panel", sb)
	var tr := TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(44, 44)
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.add_child(tr)
	return frame

func _make_label(text: String, size: int, col: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", col)
	return lbl

# ---------------------------------------------------------------- Действия
func _on_craft_pressed(recipe_id: String, station_id: String) -> void:
	var res: Dictionary = CraftingStations.craft(recipe_id, station_id)
	if bool(res.get("ok", false)):
		_rebuild_tabs()
		_rebuild_cards()
	else:
		_show_toast(String(res.get("msg", "Не удалось создать предмет.")))

func _on_spell_pressed(sid: String) -> void:
	Events.spell_equip_requested.emit(sid)
	close_window()

func _on_service_pressed(service_id: String, price: int) -> void:
	if Inventory.get_gold() < price:
		_show_toast("Не хватает золота.")
		return
	Inventory.add_gold(-price)
	Inventory.add_item(service_id, 1)
	_rebuild_tabs()
	_rebuild_cards()

func _on_gold_pressed() -> void:
	if _mode != Mode.RESIDENT:
		return
	# Житель крафтит за игрока: берём первый готовый рецепт из его списка.
	var ready_list: Array = []
	for pair_var: Variant in _recipe_pairs:
		var pair: Array = pair_var
		var chk: Dictionary = CraftingStations.can_craft(String(pair[0]), String(pair[1]))
		if bool(chk.get("ok", false)):
			ready_list.append(pair)
	if ready_list.is_empty():
		_show_toast("Нет готовых рецептов.")
		return
	var pair: Array = ready_list[0]
	CraftingStations.craft(String(pair[0]), String(pair[1]))
	_rebuild_tabs()
	_rebuild_cards()

# ---------------------------------------------------------------- Вспомогательное
func _get_resident_services(resident_id: String) -> Array:
	# TODO: заменить на реальные данные жителя, когда они появятся в Data.
	# Пока — заглушка: услуги по умолчанию.
	return [
		["potion", 50],
		["bread", 20],
		["torch", 15],
	]

func _cost_text(cost: Dictionary) -> String:
	var parts: Array[String] = []
	for item_id in cost.keys():
		var need: int = int(cost[item_id])
		var have: int = _count_have(String(item_id))
		var state := "✓" if have >= need else "✗"
		parts.append("%s %d/%d %s" % [String(item_id), have, need, state])
	return "Стоимость: " + ", ".join(parts) if not parts.is_empty() else "Стоимость: —"

func _count_have(item_id: String) -> int:
	return Inventory.get_item_count(item_id)

func _show_toast(msg: String) -> void:
	# TODO: подключить к существующему тосту, если он есть в проекте.
	print("[StationWindow] ", msg)

func _make_empty(text: String) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", COL_MUTED)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return lbl

func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE:
		if _open:
			GamePause.set_paused(false)
