class_name InventoryScreen
extends Control
## Экран инвентаря: слева кукла (5 слотов), справа рюкзак 6×4, снизу карточка предмета.
## Сцена не нужна, UI строится кодом:
##   var screen := InventoryScreen.new()
##   canvas_layer.add_child(screen)   # CanvasLayer с высоким layer
##   screen.open()
## Данные читаются только из автозагрузки Inventory. «Использовать» и «Продать»
## уходят наружу сигналами use_requested / sell_requested (в API Inventory для них нет методов).

signal closed
signal use_requested(item_id: String)
signal sell_requested(item_id: String)

# ── Что подстроить под ваши данные ────────────────────────────────────────────
const SLOTS: Array[String] = ["weapon", "tool", "helmet", "chest", "shield"]
## Расходники определяются по списку id (в базе InventorySystem у зелий
## type == "resource", отдельного типа "potion" нет) — интеграционная правка.
const USABLE_IDS: Array[String] = ["health_potion", "greater_potion", "battle_elixir",
	"herb", "berry",
	"potion_hp_greater", "torch_resin", "lantern_miner", "stew_hunter", "jelly_crawler",
	"elixir_deepsight", "elixir_abyss",
	"upgrade_handle", "upgrade_blade_fang", "upgrade_armor_golem", "upgrade_blade_abyss"]
## false: наш equip() забирает вещь из рюкзака, unequip() возвращает;
## get_count() считает только рюкзак (проверено на настоящем Inventory).
const EQUIPPED_STAYS_IN_BAG := false
## Интеграция с GamePause: если true, паузу ставит/снимает стек окон GamePause,
## а не сам экран. Ставит main.gd при создании экрана.
var use_game_pause := false
## Источник золота для строки в окне (золото живёт в main.gd, не в Inventory).
var gold_provider: Callable
## Иконка берётся из info["icon"] (Texture2D или путь), иначе из ICON_DIR + id + ".png".
const ICON_DIR := "res://assets/items/"

const SLOT_NAMES := {"weapon": "Оружие", "tool": "В руке", "helmet": "Шлем", "chest": "Броня", "shield": "Щит"}
const KIND_NAMES := {
	"weapon": "Оружие", "helmet": "Шлем", "chest": "Нагрудник", "armor": "Броня",
	"shield": "Щит", "potion": "Зелье", "resource": "Ресурс", "material": "Материал",
	"tool": "Инструмент",
}
const STAT_NAMES := {
	"damage": "Урон", "defense": "Защита", "hp": "Здоровье", "heal": "Лечение",
	"mana": "Мана", "speed": "Скорость", "crit": "Крит",
}

# ── Геометрия (под базовый вьюпорт 1152×648) ──────────────────────────────────
const ICON_PX := 48
const CELL_PX := 56
const SLOT_PX := 64
const CARD_ICON_PX := 64
const GRID_COLS := 6
const GRID_ROWS := 4
const GRID_GAP := 6
const WINDOW_W := 640
const CARD_H := 172
const BTN_W := 160
const BTN_H := 48
## Отпускание пальца сразу после открытия не должно закрывать окно.
const TAP_GUARD_MSEC := 250

# ── Цвета ─────────────────────────────────────────────────────────────────────
const C_DIM := Color(0, 0, 0, 0.65)
const C_PANEL := Color("14100d")
const C_CELL := Color("211c17")
const C_CELL_HI := Color("2e2619")
const C_CELL_PRESSED := Color("3a2f1c")
const C_BTN := Color("2b2214")
const C_BTN_PRESSED := Color("4a3a1b")
const C_GOLD := Color("d4af37")
const C_GOLD_DIM := Color("6f5d2a")
const C_WORN := Color("5fae5f")
const C_TEXT := Color("ece3d0")
const C_MUTED := Color("a39a86")

var _is_open := false
var _prev_paused := false
var _opened_msec := 0
var _refresh_queued := false
var _selected_id := ""
var _icon_cache := {}
var _cells: Array[Button] = []
var _slot_buttons := {}

var _grid: GridContainer
var _gold_label: Label
var _stats_label: Label
var _card_content: Control
var _card_hint: Label
var _card_icon: TextureRect
var _card_title: Label
var _card_meta: Label
var _card_stats: Label
var _card_price: Label
var _card_desc: Label
var _btn_equip: Button
var _btn_use: Button
var _btn_sell: Button

var _sb_cell: StyleBoxFlat
var _sb_cell_worn: StyleBoxFlat
var _sb_cell_sel: StyleBoxFlat
var _sb_cell_pressed: StyleBoxFlat
var _sb_btn: StyleBoxFlat
var _sb_btn_pressed: StyleBoxFlat


# ══ Жизненный цикл ════════════════════════════════════════════════════════════

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # работает, пока дерево на паузе
	visible = false
	_make_styles()
	_build_ui()
	Inventory.inventory_changed.connect(_request_refresh)
	Inventory.equipment_changed.connect(_request_refresh)


func _exit_tree() -> void:
	if _is_open and not use_game_pause:  # экран удалили открытым: вернуть паузу как была
		_is_open = false
		get_tree().paused = _prev_paused
	# При use_game_pause окно со стека GamePause снимает сам GamePause по tree_exiting.


func _notification(what: int) -> void:
	# Кнопка «Назад» на Android (нужен quit_on_go_back = false в настройках проекта).
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and _is_open:
		close()


# ══ Публичный API ═════════════════════════════════════════════════════════════

func open() -> void:
	if _is_open:
		return
	_is_open = true
	_opened_msec = Time.get_ticks_msec()
	if use_game_pause:
		GamePause.push_window(&"inventory", self)
	else:
		_prev_paused = get_tree().paused
		get_tree().paused = true
	_selected_id = ""
	visible = true
	_do_refresh()


func close() -> void:
	if not _is_open:
		return
	_is_open = false
	visible = false
	if use_game_pause:
		GamePause.pop_window(&"inventory")
	else:
		get_tree().paused = _prev_paused
	closed.emit()


# ══ Построение UI ═════════════════════════════════════════════════════════════

func _make_styles() -> void:
	_sb_cell = _box(C_CELL, C_GOLD_DIM, 1, 4)
	_sb_cell_worn = _box(C_CELL, C_WORN, 2, 4)
	_sb_cell_sel = _box(C_CELL_HI, C_GOLD, 3, 4)
	_sb_cell_pressed = _box(C_CELL_PRESSED, C_GOLD, 2, 4)
	_sb_btn = _box(C_BTN, C_GOLD, 1, 6)
	_sb_btn_pressed = _box(C_BTN_PRESSED, C_GOLD, 2, 6)


func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.color = C_DIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(_on_dim_input)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var window := PanelContainer.new()
	window.custom_minimum_size = Vector2(WINDOW_W, 0)
	window.mouse_filter = Control.MOUSE_FILTER_STOP  # тап внутри окна не доходит до dim
	window.add_theme_stylebox_override("panel", _box(C_PANEL, C_GOLD, 2, 8, 16))
	center.add_child(window)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	window.add_child(column)
	column.add_child(_build_header())
	column.add_child(_build_body())
	column.add_child(_build_card())


func _build_header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)

	var title := _label("Инвентарь", 28, C_TEXT)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(title)

	_gold_label = _label("", 18, C_GOLD)
	_gold_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_gold_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_gold_label)

	var close_btn := _make_action_button("Закрыть")
	close_btn.custom_minimum_size = Vector2(120, BTN_H)
	close_btn.pressed.connect(close)
	row.add_child(close_btn)
	return row


func _build_body() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.add_child(_build_doll())
	row.add_child(_build_grid())
	return row


func _build_doll() -> Control:
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(SLOT_PX * 3 + 16, 0)
	column.add_theme_constant_override("separation", 10)

	var caption := _label("Экипировка", 16, C_MUTED)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(caption)

	for slot in SLOTS:
		_slot_buttons[slot] = _make_slot(slot)

	# Раскладка куклы:      [шлем]
	#               [оружие][броня][щит]
	#                      [рука]
	var doll := GridContainer.new()
	doll.columns = 3
	doll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	doll.add_theme_constant_override("h_separation", 8)
	doll.add_theme_constant_override("v_separation", 8)
	doll.add_child(_spacer(SLOT_PX))
	doll.add_child(_slot_buttons["helmet"])
	doll.add_child(_spacer(SLOT_PX))
	doll.add_child(_slot_buttons["weapon"])
	doll.add_child(_slot_buttons["chest"])
	doll.add_child(_slot_buttons["shield"])
	doll.add_child(_spacer(SLOT_PX))
	doll.add_child(_slot_buttons["tool"])
	doll.add_child(_spacer(SLOT_PX))
	column.add_child(doll)

	_stats_label = _label("", 16, C_TEXT)
	_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_stats_label)
	return column


func _build_grid() -> Control:
	var grid_w := GRID_COLS * CELL_PX + (GRID_COLS - 1) * GRID_GAP
	var grid_h := GRID_ROWS * CELL_PX + (GRID_ROWS - 1) * GRID_GAP

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(grid_w + 12, grid_h)  # +12 под полосу прокрутки
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 12

	_grid = GridContainer.new()
	_grid.columns = GRID_COLS
	_grid.add_theme_constant_override("h_separation", GRID_GAP)
	_grid.add_theme_constant_override("v_separation", GRID_GAP)
	scroll.add_child(_grid)

	for i in GRID_COLS * GRID_ROWS:
		_add_cell()
	return scroll


func _build_card() -> Control:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(0, CARD_H)
	card.add_theme_stylebox_override("panel", _box(C_CELL, C_GOLD_DIM, 1, 6, 12))

	_card_hint = _label("Выберите предмет в рюкзаке или на кукле.", 16, C_MUTED)
	_card_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	card.add_child(_card_hint)

	var content := HBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	_card_content = content
	card.add_child(content)

	_card_icon = _make_icon_rect(CARD_ICON_PX)
	_card_icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	content.add_child(_card_icon)

	var info := VBoxContainer.new()
	info.custom_minimum_size = Vector2(200, 0)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 3)
	content.add_child(info)

	_card_title = _label("", 22, C_GOLD)
	_card_meta = _label("", 14, C_MUTED)
	_card_stats = _label("", 16, C_TEXT)
	_card_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_price = _label("", 16, C_TEXT)
	_card_desc = _label("", 15, C_MUTED)
	_card_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_desc.max_lines_visible = 3
	_card_desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for l in [_card_title, _card_meta, _card_stats, _card_price, _card_desc]:
		info.add_child(l)

	var buttons := VBoxContainer.new()
	buttons.custom_minimum_size = Vector2(BTN_W, 0)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 8)
	content.add_child(buttons)

	_btn_equip = _make_action_button("Надеть")
	_btn_equip.pressed.connect(_on_equip_pressed)
	_btn_use = _make_action_button("Использовать")
	_btn_use.pressed.connect(_on_use_pressed)
	_btn_sell = _make_action_button("Продать дубль")
	_btn_sell.pressed.connect(_on_sell_pressed)
	for b in [_btn_equip, _btn_use, _btn_sell]:
		buttons.add_child(b)
	return card


# ── Фабрики виджетов ─────────────────────────────────────────────────────────

func _box(bg: Color, border: Color, border_w: int = 1, radius: int = 4, margin: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	if margin > 0:
		sb.set_content_margin_all(margin)
	return sb


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


func _spacer(px: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(px, px)
	return c


func _make_action_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(BTN_W, BTN_H)
	b.add_theme_font_size_override("font_size", 18)
	# hover = normal: на тач-экране «залипший» hover после тапа выглядит как баг.
	for state in ["normal", "hover", "disabled"]:
		b.add_theme_stylebox_override(state, _sb_btn)
	for state in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, _sb_btn_pressed)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, C_TEXT)
	return b


## Иконка с запасной буквой (если текстуры нет).
func _make_icon_rect(px: int) -> TextureRect:
	var r := TextureRect.new()
	r.name = "Icon"
	r.custom_minimum_size = Vector2(px, px)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # пиксель-арт без размытия
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var letter := _label("", int(px * 0.5), C_GOLD_DIM)
	letter.name = "Letter"
	letter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	letter.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	letter.visible = false
	r.add_child(letter)
	return r


## Квадратная кнопка с иконкой по центру и счётчиком в правом нижнем углу.
func _make_item_button(side: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(side, side)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("pressed", _sb_cell_pressed)
	b.add_theme_stylebox_override("hover_pressed", _sb_cell_pressed)
	_set_cell_look(b, false, false)

	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(center)
	center.add_child(_make_icon_rect(ICON_PX))

	var counter := _label("", 13, C_TEXT)
	counter.name = "Count"
	counter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	counter.offset_right = -4
	counter.offset_bottom = -1
	counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	counter.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	counter.add_theme_constant_override("outline_size", 4)
	counter.add_theme_color_override("font_outline_color", Color.BLACK)
	counter.visible = false
	b.add_child(counter)
	return b


func _make_slot(slot: String) -> Button:
	var b := _make_item_button(SLOT_PX)
	var hint := _label(SLOT_NAMES[slot], 12, C_MUTED)
	hint.name = "Hint"
	hint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(hint)
	b.pressed.connect(_on_slot_pressed.bind(slot))
	return b


func _add_cell() -> void:
	var cell := _make_item_button(CELL_PX)
	cell.pressed.connect(_on_cell_pressed.bind(cell))
	_grid.add_child(cell)
	_cells.append(cell)


func _set_cell_look(btn: Button, selected: bool, worn: bool) -> void:
	var style := _sb_cell
	if selected:
		style = _sb_cell_sel
	elif worn:
		style = _sb_cell_worn
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", style)


# ══ Обновление ════════════════════════════════════════════════════════════════

## Сигналы Inventory могут прийти пачкой (equip → equipment_changed + inventory_changed):
## перерисовываем один раз в конце кадра. Аргументы сигнала не важны (до 3 штук).
func _request_refresh(_a: Variant = null, _b: Variant = null, _c: Variant = null) -> void:
	if _refresh_queued or not _is_open:
		return
	_refresh_queued = true
	_do_refresh.call_deferred()


func _do_refresh() -> void:
	_refresh_queued = false
	if not _is_open:
		return
	if _selected_id != "" and not _owns(_selected_id):
		_selected_id = ""
	_refresh_gold()
	_refresh_doll()
	_refresh_grid()
	_refresh_card()


func _refresh_gold() -> void:
	var gold := _gold()
	_gold_label.visible = gold >= 0
	_gold_label.text = "Золото: %d" % gold


func _refresh_doll() -> void:
	for slot in SLOTS:
		var btn: Button = _slot_buttons[slot]
		var id := _equipped_id(slot)
		_paint(btn, id, 0)
		btn.get_node("Hint").visible = id == ""
		_set_cell_look(btn, id != "" and id == _selected_id, false)
	_stats_label.text = "Бонус к урону: %s\nЗащита: %s" % [
		_fmt_signed(Inventory.total_damage_bonus()),
		_fmt_num(Inventory.total_defense()),
	]


func _refresh_grid() -> void:
	var items: Array[Dictionary] = []
	for id in _bag_ids():
		var n: int = Inventory.get_count(id)
		if n > 0:
			items.append({"id": id, "count": n})

	# Минимум 6×4 пустых клеток; если предметов больше — добавляются строки (будет прокрутка).
	var rows := maxi(GRID_ROWS, ceili(items.size() / float(GRID_COLS)))
	var needed := rows * GRID_COLS
	while _cells.size() < needed:
		_add_cell()

	for i in _cells.size():
		var cell := _cells[i]
		cell.visible = i < needed
		var cell_id := ""
		var cell_count := 0
		if i < items.size():
			cell_id = items[i]["id"]
			cell_count = items[i]["count"]
		_paint(cell, cell_id, cell_count)
		var worn := EQUIPPED_STAYS_IN_BAG and cell_id != "" and _is_worn(cell_id)
		_set_cell_look(cell, cell_id != "" and cell_id == _selected_id, worn)


func _slot_for(id: String) -> String:
	# Слот экипировки предмета: из базы, а у инструментов без ключа slot —
	# слот "tool" (рука героя).
	var info := _info(id)
	var slot := _str(info, "slot")
	if slot == "" and _str(info, "type") == "tool":
		slot = "tool"
	return slot


func _refresh_card() -> void:
	var has := _selected_id != ""
	_card_content.visible = has
	_card_hint.visible = not has
	if not has:
		return

	var id := _selected_id
	var info := _info(id)
	var slot := _slot_for(id)
	var kind := _str(info, "type")
	var count: int = Inventory.get_count(id)
	var price := _int(info, "price")
	var is_equip := SLOTS.has(slot)
	var worn := is_equip and _equipped_id(slot) == id

	_paint_icon(_card_icon, id, info)
	_card_title.text = _str(info, "name", id)

	var meta := PackedStringArray()
	meta.append(str(KIND_NAMES.get(kind, kind if kind != "" else "Предмет")))
	if count > 0:
		meta.append("Количество: %d" % count)
	if worn:
		meta.append("Надето")
	_card_meta.text = "  ·  ".join(meta)

	var stats_text := _format_stats(info.get("stats", {}))
	_card_stats.text = stats_text
	_card_stats.visible = stats_text != ""
	_card_price.text = ("Цена: %d зол." % price) if price > 0 else "Цена: —"
	var desc := _str(info, "desc")
	_card_desc.text = desc
	_card_desc.visible = desc != ""

	_btn_equip.visible = is_equip
	_btn_equip.text = "Снять" if worn else "Надеть"
	_btn_use.visible = USABLE_IDS.has(id) and count > 0
	_btn_sell.visible = price > 0 and _spare_copies(id, slot) > 0


func _paint(btn: Button, id: String, count: int) -> void:
	btn.set_meta("id", id)
	var icon: TextureRect = btn.get_node("Center/Icon")
	var counter: Label = btn.get_node("Count")
	if id == "":
		icon.texture = null
		icon.get_node("Letter").visible = false
		counter.visible = false
		return
	_paint_icon(icon, id, _info(id))
	counter.visible = count > 1
	counter.text = "×%d" % count


func _paint_icon(icon: TextureRect, id: String, info: Dictionary) -> void:
	var tex := _icon_for(id, info)
	icon.texture = tex
	var letter: Label = icon.get_node("Letter")
	letter.visible = tex == null
	letter.text = _str(info, "name", id).left(1).to_upper()


# ══ Обработчики ═══════════════════════════════════════════════════════════════

func _select(id: String) -> void:
	_selected_id = id
	_do_refresh()


func _on_cell_pressed(btn: Button) -> void:
	_select(str(btn.get_meta("id", "")))


func _on_slot_pressed(slot: String) -> void:
	_select(_equipped_id(slot))


func _on_equip_pressed() -> void:
	if _selected_id == "":
		return
	var slot := _slot_for(_selected_id)
	if not SLOTS.has(slot):
		return
	if _equipped_id(slot) == _selected_id:
		Events.unequip_requested.emit(slot) # объявление на пульт (исполнит Inventory)
		Inventory.unequip(slot)
	else:
		Events.equip_requested.emit(_selected_id) # объявление на пульт (исполнит Inventory)
		Inventory.equip(_selected_id)
	_request_refresh()


func _on_use_pressed() -> void:
	if _selected_id == "":
		return
	use_requested.emit(_selected_id)
	_request_refresh()


func _on_sell_pressed() -> void:
	if _selected_id == "":
		return
	sell_requested.emit(_selected_id)
	_request_refresh()


## Тап вне окна. Срабатывает на отпускание, а за первые TAP_GUARD_MSEC после
## открытия игнорируется (хвост от нажатия на кнопку инвентаря в HUD).
func _on_dim_input(event: InputEvent) -> void:
	var released := false
	if event is InputEventScreenTouch:
		released = not (event as InputEventScreenTouch).pressed
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		released = not mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	if released and Time.get_ticks_msec() - _opened_msec > TAP_GUARD_MSEC:
		close()  # повторный вызов от эмулированной мыши безвреден


# ══ Данные (только через Inventory) ═══════════════════════════════════════════

func _bag_ids() -> Array[String]:
	var ids: Array[String] = []
	var raw: Variant = Inventory.get_bag()
	var entries: Array = []
	if raw is Dictionary:
		entries = (raw as Dictionary).keys()
	elif raw is Array:
		entries = raw
	for e in entries:
		var id := ""
		if e is Dictionary:
			id = str((e as Dictionary).get("id", ""))
		else:
			id = str(e)
		if id != "" and not ids.has(id):
			ids.append(id)
	return ids


func _info(id: String) -> Dictionary:
	var v: Variant = Inventory.get_item_info(id)
	return v if v is Dictionary else {}


func _equipped_id(slot: String) -> String:
	var v: Variant = Inventory.get_equipped(slot)
	if v == null:
		return ""
	if v is Dictionary:
		return str((v as Dictionary).get("id", ""))
	return str(v)


func _is_worn(id: String) -> bool:
	var slot := _slot_for(id)
	return SLOTS.has(slot) and _equipped_id(slot) == id


func _owns(id: String) -> bool:
	return Inventory.get_count(id) > 0 or _is_worn(id)


## Сколько копий можно продать: одна копия снаряжения всегда остаётся.
func _spare_copies(id: String, slot: String) -> int:
	if not SLOTS.has(slot):
		return 0
	var n: int = Inventory.get_count(id)
	if EQUIPPED_STAYS_IN_BAG or _equipped_id(slot) != id:
		return maxi(n - 1, 0)
	return n  # надетая вещь уже вне рюкзака, все копии в рюкзаке — лишние


## Золото живёт в main.gd: main ставит gold_provider при создании экрана.
## Без провайдера строка с золотом скрывается (-1).
func _gold() -> int:
	if gold_provider.is_valid():
		return int(gold_provider.call())
	return -1


func _icon_for(id: String, info: Dictionary) -> Texture2D:
	if _icon_cache.has(id):
		return _icon_cache[id]
	var tex: Texture2D = null
	var raw: Variant = info.get("icon", null)
	if raw is Texture2D:
		tex = raw
	elif raw is String and ResourceLoader.exists(raw):
		tex = load(raw) as Texture2D
	else:
		for ext in ["png", "webp"]:
			var path := "%s%s.%s" % [ICON_DIR, id, ext]
			if ResourceLoader.exists(path):
				tex = load(path) as Texture2D
				break
		if tex == null:
			# Интеграционная правка: иконки проекта лежат в GuildData.ICONS.
			var gpath := GuildData.icon_for(id)
			if gpath != "" and ResourceLoader.exists(gpath):
				tex = load(gpath) as Texture2D
	_icon_cache[id] = tex  # null тоже кэшируем, чтобы не искать файл каждый кадр
	return tex


# ── Форматирование ───────────────────────────────────────────────────────────

func _str(d: Dictionary, key: String, fallback: String = "") -> String:
	var v: Variant = d.get(key, null)
	return fallback if v == null else str(v)


func _int(d: Dictionary, key: String) -> int:
	var v: Variant = d.get(key, 0)
	return int(v) if (v is int or v is float) else 0


func _fmt_num(v: Variant) -> String:
	if v is int or v is float:
		var f := float(v)
		return str(int(f)) if is_equal_approx(f, roundf(f)) else "%.1f" % f
	return str(v)


func _fmt_signed(v: Variant) -> String:
	var s := _fmt_num(v)
	if (v is int or v is float) and not s.begins_with("-"):
		return "+" + s
	return s


func _format_stats(stats: Variant) -> String:
	if not (stats is Dictionary):
		return ""
	var d: Dictionary = stats
	var parts := PackedStringArray()
	for key in d:
		var label: String = STAT_NAMES.get(key, str(key).capitalize())
		parts.append("%s %s" % [label, _fmt_signed(d[key])])
	return "  ·  ".join(parts)
