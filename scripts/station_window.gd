class_name StationWindow
extends CanvasLayer
## Единое окно станций крафта, Книги заклинаний и панели жителя
## в стиле окна торговли Марты (адаптация Gemini-пака к живому коду, 2026-12-07).
##
## Дизайн Gemini сохранён: окно 460×640, тёмно-угольная панель, золотая рамка,
## шапка с названием и «Закрыть», две вкладки сверху, вертикальный список
## карточек с иконкой в рамке, «У вас: N» и золотой кнопкой действия;
## горизонтальный скролл и обрезка текста убраны.
##
## Адаптация к живому коду (всё, что Gemini написала неверно, исправлено здесь):
## - пауза — живой GamePause.push_window/pop_window, а не set_paused;
## - крафт — живой CraftingStations: recipes_for_station / RECIPES /
##   can_craft(recipe, station, Inventory) / craft(recipe, station, Inventory);
##   имя — item_name(result), эффект — rec["effect"], стоимость — ingredients;
## - заклинания — живой автолоад Spells: SPELLS {title, mp_cost, type},
##   unlocked_spells(), active_slots(); уровней и цены в золоте нет —
##   только открытие по сюжету и 3 слота (emit slot_index, spell_id);
## - золото — main.gold (через _game), а не Inventory.get_gold;
## - иконки — Data.icon_for() даёт ПУТЬ (String); в карточку идёт путь,
##   загрузкой занимается GuildCardUI.make_icon_frame;
## - кнопки — живой GuildCardUI (make_gold_button / make_dark_button /
##   build_card / build_card_from_action) — они уже на JellyUI;
## - тосты — main.show_message через _game;
## - RESIDENT: услуги и рецепты — только живые _resident_actions жителя
##   (торговля, скупка, лечение, заточка, фонд, доска + рецепты его станции);
##   заглушки [potion/bread/torch] нет; мёртвой кнопки «Попросить сделать» нет —
##   рецепты жителя живут второй вкладкой и крафтятся своими карточками.

const Data := preload("res://scripts/data.gd")
const GuildCardUI := preload("res://scripts/guild_card_ui.gd")

enum Mode { CRAFT, SPELLBOOK, RESIDENT }

const WINDOW_NAME := &"station_window"
const WIN_W := 460.0
const WIN_H := 640.0

const SPELL_TYPE_RU := {
	"combat": "Боевое",
	"utility": "Польза",
	"defense": "Защита",
}

var _game: Node
var _mode: int = Mode.CRAFT
var _title := ""
var _subtitle := ""
var _resident_id := ""
var _recipe_pairs: Array = []
var _actions_provider: Callable
var _active_tab := 0
var _open := false
var _gold_connected := false

var _root: Control
var _title_label: Label
var _sub_label: Label
var _gold_slot: HBoxContainer
var _tabs_row: HBoxContainer
var _tab_all: Button
var _tab_ready: Button
var _scroll: ScrollContainer
var _list_box: VBoxContainer


func _init() -> void:
	# Окно живёт на паузе GamePause (иначе кнопки не получат ввод).
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	layer = 10
	_build()
	hide()


func bind_game(game: Node) -> void:
	_game = game


# ---------------------------------------------------------------- открытие
func open_station(title: String, subtitle: String, recipe_pairs: Array) -> void:
	_mode = Mode.CRAFT
	_title = title
	_subtitle = subtitle
	_recipe_pairs = recipe_pairs.duplicate()
	_actions_provider = Callable()
	_active_tab = 0
	_open_window()


func open_spellbook(title: String, subtitle: String) -> void:
	_mode = Mode.SPELLBOOK
	_title = title
	_subtitle = subtitle
	_recipe_pairs = []
	_actions_provider = Callable()
	_active_tab = 0
	_open_window()


func open_resident(resident_id: String, title: String, subtitle: String, actions_provider: Callable) -> void:
	_mode = Mode.RESIDENT
	_resident_id = resident_id
	_title = title
	_subtitle = subtitle
	_recipe_pairs = []
	_actions_provider = actions_provider
	_active_tab = 0
	_open_window()


func close_window() -> void:
	if not _open:
		return
	_open = false
	hide()
	GamePause.pop_window(WINDOW_NAME)
	if _game != null and _game.has_method("set_ui_open"):
		_game.set_ui_open(false)


func is_open() -> bool:
	return _open


func is_resident_open_for(resident_id: String) -> bool:
	return _open and _mode == Mode.RESIDENT and _resident_id == resident_id


func _open_window() -> void:
	_rebuild_tabs()
	_rebuild_cards()
	_open = true
	show()
	if _game != null and _game.has_method("set_ui_open"):
		_game.set_ui_open(true)
	GamePause.push_window(WINDOW_NAME, self)


# ---------------------------------------------------------------- построение UI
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

	var panel := GuildCardUI.make_window_panel()
	panel.custom_minimum_size = Vector2(WIN_W, WIN_H)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	# --- Шапка: название + золото + Закрыть ---
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	vbox.add_child(header)

	_title_label = GuildCardUI.make_label("", 22, GuildCardUI.COL_GOLD, true)
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title_label)

	_gold_slot = HBoxContainer.new()
	_gold_slot.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_child(_gold_slot)

	var close_btn := GuildCardUI.make_dark_button("Закрыть", Vector2(86, 34), 15)
	close_btn.pressed.connect(close_window)
	header.add_child(close_btn)

	# --- Подзаголовок ---
	_sub_label = GuildCardUI.make_label("", 14, GuildCardUI.COL_MUTED, true)
	vbox.add_child(_sub_label)

	# --- Вкладки ---
	_tabs_row = HBoxContainer.new()
	_tabs_row.add_theme_constant_override("separation", 6)
	vbox.add_child(_tabs_row)

	_tab_all = GuildCardUI.make_dark_button("", Vector2(0, 40), 15)
	_tab_all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_all.pressed.connect(func() -> void: _set_tab(0))
	_tabs_row.add_child(_tab_all)

	_tab_ready = GuildCardUI.make_dark_button("", Vector2(0, 40), 15)
	_tab_ready.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_ready.pressed.connect(func() -> void: _set_tab(1))
	_tabs_row.add_child(_tab_ready)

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


func _gold_amount() -> int:
	if _game == null:
		return 0
	return int(_game.get("gold"))


func _refresh_gold_pill() -> void:
	if _gold_slot == null:
		return
	for c in _gold_slot.get_children():
		_gold_slot.remove_child(c)
		c.queue_free()
	_gold_slot.add_child(GuildCardUI.make_gold_pill(_gold_amount()))


func _set_tab(tab: int) -> void:
	_active_tab = tab
	_rebuild_tabs()
	_rebuild_cards()
	_scroll.scroll_vertical = 0


# ---------------------------------------------------------------- вкладки
func _tab_names() -> Array:
	match _mode:
		Mode.CRAFT:
			return ["Все рецепты", "Готовые к созданию"]
		Mode.SPELLBOOK:
			return ["Все заклинания", "Изученные"]
		_:
			return ["Услуги", "Рецепты"]


func _tab_counts() -> Array:
	var total := 0
	var ready := 0
	match _mode:
		Mode.CRAFT:
			total = _recipe_pairs.size()
			ready = _count_ready_recipes()
		Mode.SPELLBOOK:
			total = Spells.SPELLS.size()
			ready = Spells.unlocked_spells().size()
		Mode.RESIDENT:
			var split := _split_resident_actions()
			total = (split[0] as Array).size()
			ready = (split[1] as Array).size()
	return [total, ready]


func _count_ready_recipes() -> int:
	var count := 0
	for pair_var: Variant in _recipe_pairs:
		var pair: Array = pair_var
		var chk: Dictionary = CraftingStations.can_craft(String(pair[0]), String(pair[1]), Inventory)
		if bool(chk.get("ok", false)):
			count += 1
	return count


func _rebuild_tabs() -> void:
	_title_label.text = _title
	_sub_label.text = _subtitle
	_sub_label.visible = _subtitle != ""
	var names := _tab_names()
	var counts := _tab_counts()
	# Активная вкладка — золотая кнопка, неактивная — тёмная.
	_restyle_tab(_tab_all, "%s (%d)" % [String(names[0]), int(counts[0])], _active_tab == 0)
	_restyle_tab(_tab_ready, "%s (%d)" % [String(names[1]), int(counts[1])], _active_tab == 1)
	# У жителя без станции вторая вкладка скрыта (рецептов нет).
	if _mode == Mode.RESIDENT:
		_tab_ready.visible = int(counts[1]) > 0
		if not _tab_ready.visible and _active_tab == 1:
			_active_tab = 0
			_restyle_tab(_tab_all, "%s (%d)" % [String(names[0]), int(counts[0])], true)
	else:
		_tab_ready.visible = true
	_refresh_gold_pill()
	if not _gold_connected:
		_gold_connected = true
		Events.gold_changed.connect(func(_total: int, _delta: int, _reason: StringName) -> void:
			if _open:
				_refresh_gold_pill()
		)


## Перекрасить вкладку: активная — как золотая кнопка, неактивная — тёмная.
## Кнопки GuildCardUI уже несут JellyUI, поэтому меняем только стиль/цвет —
## пересоздавать кнопки и рвать их сигналы не нужно.
func _restyle_tab(btn: Button, text: String, active: bool) -> void:
	btn.text = text
	var normal: StyleBoxFlat
	var hover: StyleBoxFlat
	var pressed: StyleBoxFlat
	if active:
		normal = GuildCardUI.make_panel_style(GuildCardUI.COL_BTN_GOLD, GuildCardUI.COL_BTN_GOLD_BORDER, 1, 8, 14, 6)
		hover = GuildCardUI.make_panel_style(GuildCardUI.COL_BTN_GOLD_HOVER, GuildCardUI.COL_GOLD, 1, 8, 14, 6)
		pressed = GuildCardUI.make_panel_style(GuildCardUI.COL_BTN_GOLD_PRESS, GuildCardUI.COL_BORDER_GOLD, 1, 8, 14, 6)
		btn.add_theme_color_override("font_color", GuildCardUI.COL_TEXT_DARK)
		btn.add_theme_color_override("font_hover_color", GuildCardUI.COL_TEXT_DARK)
		btn.add_theme_color_override("font_pressed_color", GuildCardUI.COL_TEXT_DARK)
	else:
		normal = GuildCardUI.make_panel_style(GuildCardUI.COL_BTN_DARK, GuildCardUI.COL_BORDER_SOFT, 1, 8, 14, 6)
		hover = GuildCardUI.make_panel_style(GuildCardUI.COL_BTN_DARK_HOVER, GuildCardUI.COL_BORDER_GOLD, 1, 8, 14, 6)
		pressed = GuildCardUI.make_panel_style(GuildCardUI.COL_ICON_BG, GuildCardUI.COL_BORDER_GOLD, 1, 8, 14, 6)
		btn.add_theme_color_override("font_color", GuildCardUI.COL_TEXT)
		btn.add_theme_color_override("font_hover_color", GuildCardUI.COL_GOLD)
		btn.add_theme_color_override("font_pressed_color", GuildCardUI.COL_TEXT)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("pressed", pressed)


# ---------------------------------------------------------------- карточки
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
			var split := _split_resident_actions()
			_fill_action_cards(split[0] if _active_tab == 0 else split[1])

	_rebuild_tabs_gold_only()


## Золото в шапке могло измениться действием (взнос, лечение, скупка) —
## обновить пилюлю после перестройки карточек.
func _rebuild_tabs_gold_only() -> void:
	_refresh_gold_pill()


func _fill_recipe_cards(only_ready: bool) -> void:
	var shown := 0
	for pair_var: Variant in _recipe_pairs:
		var pair: Array = pair_var
		var recipe_id := String(pair[0])
		var station_id := String(pair[1])
		var chk: Dictionary = CraftingStations.can_craft(recipe_id, station_id, Inventory)
		var ok := bool(chk.get("ok", false))
		if only_ready and not ok:
			continue
		shown += 1
		_list_box.add_child(_craft_card(recipe_id, station_id, ok))
	if shown == 0:
		_list_box.add_child(_make_empty("Здесь пока пусто."))


## Карточка рецепта — напрямую из живых данных, без разбора строк-лейблов.
func _craft_card(recipe_id: String, station_id: String, can_make: bool) -> PanelContainer:
	var rec: Dictionary = CraftingStations.RECIPES[recipe_id]
	var result_id := String(rec.get("result", recipe_id))
	var out_count := int(rec.get("count", 1))
	var info := Inventory.get_item_info(result_id)
	var owned := Inventory.get_count(result_id)
	var ingredients: Dictionary = rec.get("ingredients", {})
	var chips: Array = []
	for ing_var: Variant in ingredients.keys():
		var ing_id := String(ing_var)
		var need := int(ingredients[ing_var])
		var have := Inventory.get_count(ing_id)
		var ok := have >= need
		var ing_name := String(Inventory.get_item_info(ing_id).get("name", ing_id))
		chips.append({
			"text": "%s: %d/%d" % [ing_name, have, need],
			"color": GuildCardUI.COL_STAT if ok else GuildCardUI.COL_WARN,
			"border": GuildCardUI.COL_BORDER_GOLD if ok else Color(0.62, 0.24, 0.22, 0.9),
		})
	chips.append({"text": "У вас: %d" % owned, "color": GuildCardUI.COL_MUTED, "border": GuildCardUI.COL_BORDER_SOFT})
	var title_txt := String(info.get("name", result_id))
	if out_count > 1:
		title_txt += " ×%d" % out_count
	var desc_txt := String(info.get("desc", ""))
	var effect_txt := String(rec.get("effect", ""))
	return GuildCardUI.build_card({
		"title": title_txt,
		"stat": effect_txt,
		"desc": desc_txt if desc_txt != "" and desc_txt != effect_txt else "",
		"icon_path": Data.icon_for(result_id),
		"chips": chips,
		"badge_text": "Готово к крафту" if can_make else "Нет сырья",
		"btn_text": "Сделать" if can_make else "Не хватает",
		"disabled": not can_make,
		"highlight": can_make,
		"on_press": func() -> void: _on_craft_pressed(recipe_id, station_id),
	})


func _on_craft_pressed(recipe_id: String, station_id: String) -> void:
	# Крафт исполняет main (навык craft_save_chance, сообщение, hud.refresh).
	if _game != null and _game.has_method("craft_at_station"):
		_game.craft_at_station(recipe_id, station_id)
	_rebuild_tabs()
	_rebuild_cards()


func _fill_spell_cards(only_known: bool) -> void:
	var shown := 0
	var unlocked: Array = Spells.unlocked_spells()
	var slots: Array = Spells.active_slots()
	for sid_var: Variant in Spells.SPELLS.keys():
		var sid := String(sid_var)
		var known := unlocked.has(sid)
		if only_known and not known:
			continue
		shown += 1
		_list_box.add_child(_spell_card(sid, known, slots))
	if shown == 0:
		_list_box.add_child(_make_empty("Здесь пока пусто."))


## Карточка заклинания — живые данные: название, мана, тип; состояние —
## слот N / свободный слот / слоты заняты / не изучено. Цены в золоте нет.
func _spell_card(sid: String, known: bool, slots: Array) -> PanelContainer:
	var sdata: Dictionary = Spells.SPELLS[sid]
	var title := String(sdata.get("title", sid))
	var mp := int(sdata.get("mp_cost", 0))
	var slot_idx := slots.find(sid)
	var in_slot := slot_idx >= 0
	var free_slot := -1
	for i in slots.size():
		if String(slots[i]) == "":
			free_slot = i
			break
	var chips: Array = [
		{"text": "%d маны" % mp, "color": GuildCardUI.COL_GOLD, "border": GuildCardUI.COL_BORDER_GOLD},
	]
	var type_ru := String(SPELL_TYPE_RU.get(String(sdata.get("type", "")), ""))
	if type_ru != "":
		chips.append({"text": type_ru, "color": GuildCardUI.COL_MUTED, "border": GuildCardUI.COL_BORDER_SOFT})
	var badge := ""
	var btn_text := ""
	var disabled := false
	if in_slot:
		badge = "В слоте %d" % (slot_idx + 1)
		btn_text = "Убрать"
	elif not known:
		badge = "Не изучено"
		btn_text = "Не изучено"
		disabled = true
	elif free_slot >= 0:
		badge = "Изучено"
		btn_text = "В слот"
	else:
		badge = "Слоты заняты"
		btn_text = "Занято"
		disabled = true
	return GuildCardUI.build_card({
		"title": title,
		"stat": "Активно в быстром слоте" if in_slot else "Подготовить для боя и похода",
		"desc": "",
		"icon_path": Data.icon_for(sid),
		"chips": chips,
		"badge_text": badge,
		"btn_text": btn_text,
		"disabled": disabled,
		"highlight": known and not in_slot and free_slot >= 0,
		"on_press": func() -> void: _on_spell_pressed(sid, in_slot, slot_idx, free_slot),
	})


func _on_spell_pressed(sid: String, in_slot: bool, slot_idx: int, free_slot: int) -> void:
	if in_slot:
		Events.spell_equip_requested.emit(slot_idx, "")
	elif free_slot >= 0:
		Events.spell_equip_requested.emit(free_slot, sid)
	# Сигнал обрабатывается автолоадом Spells синхронно — слоты уже обновлены.
	_rebuild_tabs()
	_rebuild_cards()


# ---------------------------------------------------------------- житель
## Живые действия жителя: [0] услуги, [1] рецепты станции.
## Разделение — по живому лейблу «Сделать: ...» из _resident_actions.
func _split_resident_actions() -> Array:
	var services: Array = []
	var recipes: Array = []
	if not _actions_provider.is_valid():
		return [services, recipes]
	var actions: Array = _actions_provider.call()
	for a_var: Variant in actions:
		var a: Dictionary = a_var
		if String(a.get("label", "")).begins_with("Сделать: "):
			recipes.append(a)
		else:
			services.append(a)
	return [services, recipes]


func _fill_action_cards(actions: Array) -> void:
	if actions.is_empty():
		_list_box.add_child(_make_empty("Здесь пока пусто."))
		return
	for a_var: Variant in actions:
		var a: Dictionary = a_var
		_list_box.add_child(GuildCardUI.build_card_from_action(a, _on_resident_action_done))


## После действия жителя: обновить карточки; если действие открыло панель
## HUD (заточка Олега) — закрыть окно станций, иначе панель заточки
## оказалась бы под нашим слоем и её не было бы видно.
func _on_resident_action_done() -> void:
	_rebuild_tabs()
	_rebuild_cards()
	if _game == null:
		return
	var hud = _game.get("hud")
	if hud != null and hud.has_method("is_panel_open") and bool(hud.is_panel_open()):
		close_window()


func _make_empty(text: String) -> Label:
	var lbl := GuildCardUI.make_label(text, 14, GuildCardUI.COL_MUTED, true)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return lbl
