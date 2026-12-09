class_name TradeWindow
extends CanvasLayer
## Окно торговли: вкладки «Купить» / «Продать», товары карточками.
##
## Из главной сцены:
##     var w := TradeWindow.new()
##     add_child(w)
##     w.buy_requested.connect(_on_buy)             # (id)
##     w.sell_requested.connect(_on_sell)           # (id)
##     w.sell_all_requested.connect(_on_sell_all)
##     w.setup(items, gold, rank_index, "Торговец Марта")  # откроет окно и поставит паузу
##     # после каждой операции:
##     w.refresh(gold)              # если вы меняете словари items «на месте»
##     w.refresh(gold, new_items)   # или передайте обновлённый массив
##
## Товар — Dictionary, обязателен только id:
##     id         — любой тип, вернётся в сигналах
##     name, price (цена покупки за шт.), desc (описание)
##     stats      — {"Урон": 5, "Броня": 2} или готовая строка
##     icon       — Texture2D или путь "res://..."
##     rank       — индекс требуемого ранга (0 = F); нет ключа — без ограничения
##     for_sale   — false: в «Купить» не показывать (по умолчанию true)
##     stock_max, stock_left — дневной лимит
##     owned      — сколько у игрока (по нему строится «Продать»)
##     equipped   — true: один экземпляр надет, его не продать
##     quest      — true: квестовый предмет, не продаётся
##
## Для «Продать всё лишнее» используйте те же правила, что и окно:
## TradeWindow.sellable_count(item) и TradeWindow.sell_price(item).

signal buy_requested(id)
signal sell_requested(id)
signal sell_all_requested
signal closed

const WINDOW_ID := &"trade"
const LAYER := 50
const SELL_RATIO := 0.5
## true — перед продажей показывается панель подтверждения.
const CONFIRM_SELL_ALL := true
const RANK_NAMES: Array[String] = ["F", "E", "D", "C", "B", "A", "S"] # индексы рангов проекта: F=0 … S=6

const BACK_DEBOUNCE_MS := 250 # «назад» может прийти по двум путям сразу (уведомление ОС + сигнал GamePause)

## Характеристики словами; порядок = порядок показа.
## Ключ вне списка, похожий на id (латиница_с_подчёркиванием), игроку НЕ показывается.
const STAT_LABELS := {
	"damage": "Урон",
	"defense": "Защита",
	"hp": "Здоровье",
	"attack_speed_pct": "Скорость атаки",
	"lifesteal_pct": "Вампиризм",
	"tool_tier": "Уровень инструмента",
	"yield_bonus": "Бонус к добыче",
}

# --- Стиль: значения подобраны по скриншотам, при желании замените на цвета GuildUI ---
const C_DIM := Color(0, 0, 0, 0.62)
const C_PANEL := Color("14110e")
const C_CARD := Color("1d1914")
const C_CARD_LOCKED := Color("15120e")
const C_GOLD := Color("d2a94b")
const C_GOLD_DIM := Color("6f5a2c")
const C_TEXT := Color("f2ede4")
const C_TEXT_DIM := Color("a39b8c")
const C_GOOD := Color("93d36b")
const C_BAD := Color("e2705a")
const C_QUEST := Color("c79bff")
const C_ON_GOLD := Color("1a1409")

var _items: Array = []
var _gold := 0
var _rank := 0
var _tab := 0 # 0 — купить, 1 — продать
var _built := false
var _pause_active := false
var _sell_all_armed := false
var _arm_token := 0
var _sb: Dictionary = {}

var _root: Control
var _title_label: Label
var _gold_label: Label
var _tab_buttons: Array[Button] = []
var _scroll: ScrollContainer
var _list: VBoxContainer
var _footer: Control
var _sell_all_btn: Button
var _confirm: Control
var _confirm_info: Label
var _confirm_gain: Label
var _last_back_ms := -1000


# ───────────────────────── Публичный API ─────────────────────────

func setup(shop_items: Array, gold: int, rank_index: int, merchant: String = "") -> void:
	if not is_node_ready():
		await ready
	_items = shop_items
	_gold = gold
	_rank = rank_index
	if merchant != "":
		_title_label.text = merchant
	_tab = 0
	_sell_all_armed = false
	_arm_token += 1
	_scroll.scroll_vertical = 0
	_update_gold()
	_select_tab(0)
	open()


## Обновить золото (и, если нужно, список товаров). items = null — оставить как есть.
func refresh(gold: int, items: Variant = null) -> void:
	_gold = gold
	if items is Array:
		_items = items
	if not _built:
		return
	_update_gold()
	_rebuild_list()


func open() -> void:
	if visible and _pause_active:
		return
	visible = true
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.12)
	_pause_push()


func close() -> void:
	if not visible:
		return
	visible = false
	_sell_all_armed = false
	if _confirm != null:
		_confirm.visible = false
	_pause_pop()
	closed.emit()


static func sell_price(item: Dictionary) -> int:
	# Реальная цена выкупа — та, что платит Merchants (с бонусами древа
	# и инвариантом sell < buy). Её передаёт main в поле "sell_price";
	# 50% от цены — только запасной вариант для старых вызовов.
	if item.has("sell_price"):
		return maxi(1, int(item["sell_price"]))
	var p := int(item.get("price", 0))
	if p <= 0:
		return 0
	return maxi(1, int(floor(p * SELL_RATIO)))


## Сколько штук можно продать: квестовые — 0, надетый экземпляр не считается.
static func sellable_count(item: Dictionary) -> int:
	if item.get("quest", false):
		return 0
	var n := int(item.get("owned", 0))
	if item.get("equipped", false):
		n -= 1
	return maxi(n, 0)


# ───────────────────────── Жизненный цикл ─────────────────────────

func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_make_styles()
	_build_ui()
	_build_confirm()
	GamePause.window_close_requested.connect(_on_pause_close_requested)
	_built = true
	visible = false


func _exit_tree() -> void:
	_pause_pop()


func _input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("ui_cancel"):
		return
	if not _is_top_window():
		return
	get_viewport().set_input_as_handled()
	_on_back()


func _notification(what: int) -> void:
	# Кнопка/жест «назад» на Android (нужен application/config/quit_on_go_back = false)
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and visible and _is_top_window():
		_on_back()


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


# ───────────────────────── Построение интерфейса ─────────────────────────

func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = C_DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)

	var panel := PanelContainer.new()
	_root.add_child(panel)
	_anchor_rect(panel, 0.06, 0.05, 0.94, 0.95)
	panel.add_theme_stylebox_override("panel", _box(C_PANEL, C_GOLD, 2, 8, Vector2i(14, 12)))

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	# Шапка: заголовок, золото, «Закрыть»
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	vbox.add_child(header)

	_title_label = Label.new()
	_title_label.text = "Торговля"
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.add_theme_font_size_override("font_size", 26)
	_title_label.add_theme_color_override("font_color", C_TEXT)
	header.add_child(_title_label)

	var gold_box := PanelContainer.new()
	gold_box.add_theme_stylebox_override("panel", _box(Color("0d0b09"), C_GOLD_DIM, 1, 16, Vector2i(12, 5)))
	gold_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(gold_box)
	var gold_row := HBoxContainer.new()
	gold_row.add_theme_constant_override("separation", 7)
	gold_box.add_child(gold_row)
	gold_row.add_child(_CoinIcon.new(20))
	_gold_label = Label.new()
	_gold_label.add_theme_font_size_override("font_size", 22)
	_gold_label.add_theme_color_override("font_color", C_GOLD)
	gold_row.add_child(_gold_label)

	var close_btn := Button.new()
	close_btn.text = "Закрыть"
	close_btn.custom_minimum_size = Vector2(120, 46)
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.add_theme_font_size_override("font_size", 18)
	_apply_button(close_btn, false)
	close_btn.pressed.connect(close)
	header.add_child(close_btn)

	# Вкладки
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	vbox.add_child(tabs)
	var group := ButtonGroup.new()
	var tab_names := ["Купить", "Продать"]
	for i in tab_names.size():
		var b := Button.new()
		b.text = tab_names[i]
		b.toggle_mode = true
		b.button_group = group
		b.custom_minimum_size = Vector2(0, 48)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 20)
		_apply_tab(b)
		b.pressed.connect(_select_tab.bind(i))
		tabs.add_child(b)
		_tab_buttons.append(b)

	# Список
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_deadzone = 12
	vbox.add_child(_scroll)

	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	_scroll.add_child(_list)

	# Низ вкладки «Продать»
	_footer = HBoxContainer.new()
	_footer.visible = false
	vbox.add_child(_footer)
	_sell_all_btn = Button.new()
	_sell_all_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sell_all_btn.custom_minimum_size = Vector2(0, 52)
	_sell_all_btn.focus_mode = Control.FOCUS_NONE
	_sell_all_btn.add_theme_font_size_override("font_size", 20)
	_apply_button(_sell_all_btn, true)
	_sell_all_btn.pressed.connect(_on_sell_all_pressed)
	_footer.add_child(_sell_all_btn)

	_update_gold()


func _select_tab(i: int) -> void:
	if i != _tab:
		_sell_all_armed = false
		_arm_token += 1
		_scroll.scroll_vertical = 0
	_tab = i
	for k in _tab_buttons.size():
		_tab_buttons[k].set_pressed_no_signal(k == i)
	_rebuild_list()


func _rebuild_list() -> void:
	var keep := _scroll.scroll_vertical
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()

	var entries := _entries_for_tab()
	if entries.is_empty():
		var empty := Label.new()
		empty.text = "Здесь пока ничего нет." if _tab == 0 else "Нечего продавать."
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_theme_color_override("font_color", C_TEXT_DIM)
		empty.add_theme_font_size_override("font_size", 20)
		empty.custom_minimum_size = Vector2(0, 90)
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_list.add_child(empty)
	else:
		for it: Dictionary in entries:
			_list.add_child(_make_card(it))

	_update_footer()
	_restore_scroll(keep)


func _restore_scroll(v: int) -> void:
	if v <= 0:
		return
	await get_tree().process_frame
	if is_inside_tree():
		_scroll.scroll_vertical = v


func _entries_for_tab() -> Array:
	var out: Array = []
	if _tab == 0:
		for it: Dictionary in _items:
			if it.get("for_sale", true):
				out.append(it)
	else:
		var rest: Array = []
		var seen_ids := {}
		for it: Dictionary in _items:
			if int(it.get("owned", 0)) <= 0:
				continue
			var key := String(it.get("id", ""))
			if seen_ids.has(key):
				continue # один предмет — одна строка, даже если в _items он дважды
			seen_ids[key] = true
			if sellable_count(it) > 0:
				out.append(it)
			else:
				rest.append(it) # квестовые и надетое — внизу, затемнены
		out.append_array(rest)
	return out


# ───────────────────────── Карточка товара ─────────────────────────

func _make_card(item: Dictionary) -> Control:
	var selling := _tab == 1
	var has_rank := item.has("rank")
	var req_rank := int(item.get("rank", 0))
	var locked := (not selling) and has_rank and _rank < req_rank
	var price := int(item.get("price", 0))
	var owned := int(item.get("owned", 0))
	var has_stock := item.has("stock_max")
	var stock_max := int(item.get("stock_max", 0))
	var stock_left := int(item.get("stock_left", stock_max))
	var dead_sell := selling and sellable_count(item) <= 0

	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var card_bg := C_CARD_LOCKED if (locked or dead_sell) else C_CARD
	var card_border := Color("2e2819") if (locked or dead_sell) else C_GOLD_DIM
	card.add_theme_stylebox_override("panel", _box(card_bg, card_border, 1, 8, Vector2i(10, 8)))

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)

	row.add_child(_make_icon(item, locked or dead_sell, locked))

	# Название, статы, описание, плашки
	var info := VBoxContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_PASS
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 3)
	if locked or dead_sell:
		info.modulate = Color(1, 1, 1, 0.6)
	row.add_child(info)

	var name_l := Label.new()
	name_l.text = str(item.get("name", "???"))
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_l.add_theme_font_size_override("font_size", 20)
	name_l.add_theme_color_override("font_color", C_TEXT)
	info.add_child(name_l)

	var stats := _stats_text(item)
	if stats != "":
		info.add_child(_small_label(stats, C_GOOD))
	var desc := str(item.get("desc", ""))
	if desc != "":
		info.add_child(_small_label(desc, C_TEXT_DIM))

	var chips := HFlowContainer.new()
	chips.mouse_filter = Control.MOUSE_FILTER_PASS
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 4)
	if selling:
		chips.add_child(_chip("У вас: %d" % owned, C_TEXT_DIM))
		if item.get("quest", false):
			chips.add_child(_chip("Квестовый", C_QUEST))
		if item.get("equipped", false):
			chips.add_child(_chip("Надето", C_GOOD))
	else:
		if has_rank:
			chips.add_child(_chip("Ранг %s" % _rank_name(req_rank), C_BAD if locked else C_GOLD))
		if owned > 0:
			chips.add_child(_chip("У вас: %d" % owned, C_TEXT_DIM))
		if has_stock:
			chips.add_child(_chip("Сегодня: %d из %d" % [stock_left, stock_max], C_BAD if stock_left <= 0 else C_TEXT_DIM))
	if chips.get_child_count() > 0:
		info.add_child(chips)

	# Правая колонка: цена и кнопка действия
	var right := VBoxContainer.new()
	right.mouse_filter = Control.MOUSE_FILTER_PASS
	right.custom_minimum_size = Vector2(130, 0)
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 6)
	row.add_child(right)

	var unit := sell_price(item) if selling else price
	var price_col := C_GOLD
	if selling:
		price_col = C_GOOD
	elif locked:
		price_col = C_TEXT_DIM
	elif _gold < price:
		price_col = C_BAD

	var price_row := HBoxContainer.new()
	price_row.mouse_filter = Control.MOUSE_FILTER_PASS
	price_row.alignment = BoxContainer.ALIGNMENT_CENTER
	price_row.add_theme_constant_override("separation", 5)
	price_row.add_child(_CoinIcon.new(18))
	var price_l := Label.new()
	price_l.text = ("+" if selling else "") + str(unit)
	price_l.add_theme_font_size_override("font_size", 20)
	price_l.add_theme_color_override("font_color", price_col)
	price_row.add_child(price_l)
	right.add_child(price_row)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, 46)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 18)
	_apply_button(btn, true)
	right.add_child(btn)

	var id: Variant = item.get("id", "")
	if selling:
		if dead_sell:
			btn.disabled = true
			btn.text = "Квест" if item.get("quest", false) else "Надето"
		else:
			btn.text = "Продать"
			btn.pressed.connect(func(): sell_requested.emit(id))
	else:
		btn.text = "Купить"
		if locked:
			btn.disabled = true
			btn.text = "Закрыто"
		elif has_stock and stock_left <= 0:
			btn.disabled = true
			btn.text = "Распродано"
		elif _gold < price:
			btn.disabled = true
		else:
			btn.pressed.connect(func(): buy_requested.emit(id))
	return card


func _make_icon(item: Dictionary, dim: bool, show_lock: bool) -> Control:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(68, 68)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_PASS
	frame.add_theme_stylebox_override("panel", _box(Color("0b0a08"), C_GOLD_DIM, 2, 6, Vector2i(3, 3)))

	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(holder)

	var tex := _to_texture(item.get("icon", null))
	if tex != null:
		var img := TextureRect.new()
		img.texture = tex
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		img.set_anchors_preset(Control.PRESET_FULL_RECT)
		if dim:
			img.modulate = Color(0.4, 0.4, 0.4, 1.0)
		holder.add_child(img)
	else:
		var letter := Label.new()
		letter.text = str(item.get("name", "?")).substr(0, 1).to_upper()
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		letter.add_theme_font_size_override("font_size", 30)
		letter.add_theme_color_override("font_color", C_GOLD_DIM if dim else C_GOLD)
		letter.set_anchors_preset(Control.PRESET_FULL_RECT)
		holder.add_child(letter)

	if show_lock:
		var lock := _LockIcon.new(22, 26)
		holder.add_child(lock)
		lock.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	return frame


func _small_label(text: String, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", col)
	return l


func _chip(text: String, col: Color) -> Control:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.add_theme_stylebox_override("panel", _box(Color(col.r, col.g, col.b, 0.14), Color(col.r, col.g, col.b, 0.55), 1, 10, Vector2i(8, 1)))
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", col)
	p.add_child(l)
	return p


# ───────────────────────── Золото и «Продать всё» ─────────────────────────

func _update_gold() -> void:
	if _gold_label:
		_gold_label.text = str(_gold)


func _sell_all_total() -> int:
	var total := 0
	for it: Dictionary in _items:
		total += sell_price(it) * sellable_count(it)
	return total


func _update_footer() -> void:
	_footer.visible = _tab == 1
	var total := _sell_all_total() if _tab == 1 else 0
	if total <= 0:
		_sell_all_armed = false
	if _tab == 1:
		_sell_all_btn.disabled = total <= 0
		_sell_all_btn.text = "Продать всё лишнее  (+%d)" % total if total > 0 else "Продать всё лишнее"
	_sync_confirm(total)


func _on_sell_all_pressed() -> void:
	if _sell_all_total() <= 0:
		return
	if CONFIRM_SELL_ALL:
		_sell_all_armed = true # «armed» теперь = открыта панель подтверждения
		_update_footer()
	else:
		sell_all_requested.emit()


static func _stat_part(key: String, v: Variant) -> String:
	var label: String = STAT_LABELS.get(key, key)
	if not (v is int or v is float):
		return "%s %s" % [label, v]
	var f := float(v)
	var num := str(int(f)) if is_equal_approx(f, floorf(f)) else str(snappedf(f, 0.1))
	var sign_s := "" if key == "tool_tier" or f < 0.0 else "+"
	var unit := "%" if key.ends_with("_pct") else ""
	return "%s %s%s%s" % [label, sign_s, num, unit]


## «Назад»: сперва закрывает панель подтверждения, потом само окно.
func _on_back() -> void:
	var now := Time.get_ticks_msec()
	if now - _last_back_ms < BACK_DEBOUNCE_MS:
		return
	_last_back_ms = now
	if _sell_all_armed:
		_sell_all_armed = false
		_update_footer()
	else:
		close()


## «Назад» только когда окно сверху стека GamePause (пустой стек — тоже можно, чтобы не залипнуть).
func _is_top_window() -> bool:
	var top: StringName = GamePause.top_window()
	return top == WINDOW_ID or top == &""


func _on_pause_close_requested(window_name: StringName) -> void:
	if window_name == WINDOW_ID and visible:
		_on_back()


## Панель «Продать всё лишнее?» — поверх окна, перехватывает тапы.
func _build_confirm() -> void:
	_confirm = Control.new()
	_confirm.visible = false
	_confirm.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_confirm)
	_confirm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_confirm.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_confirm.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(440, 0)
	box.add_theme_stylebox_override("panel", _box(C_PANEL, C_GOLD, 2, 10, Vector2i(22, 18)))
	center.add_child(box)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	box.add_child(v)

	var title := Label.new()
	title.text = "Продать всё лишнее?"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", C_TEXT)
	v.add_child(title)

	_confirm_info = Label.new()
	_confirm_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm_info.add_theme_font_size_override("font_size", 18)
	_confirm_info.add_theme_color_override("font_color", C_TEXT_DIM)
	v.add_child(_confirm_info)

	var gain := HBoxContainer.new()
	gain.alignment = BoxContainer.ALIGNMENT_CENTER
	gain.add_theme_constant_override("separation", 7)
	v.add_child(gain)
	gain.add_child(_CoinIcon.new(22))
	_confirm_gain = Label.new()
	_confirm_gain.add_theme_font_size_override("font_size", 26)
	_confirm_gain.add_theme_color_override("font_color", C_GOOD)
	gain.add_child(_confirm_gain)

	var note := Label.new()
	note.text = "Надетое и квестовые предметы останутся у вас."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 15)
	note.add_theme_color_override("font_color", C_TEXT_DIM)
	v.add_child(note)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)

	var no_btn := Button.new()
	no_btn.text = "Отмена"
	no_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	no_btn.custom_minimum_size = Vector2(0, 52)
	no_btn.focus_mode = Control.FOCUS_NONE
	no_btn.add_theme_font_size_override("font_size", 20)
	_apply_button(no_btn, false)
	no_btn.pressed.connect(_on_confirm_no)
	row.add_child(no_btn)

	var yes_btn := Button.new()
	yes_btn.text = "Продать всё"
	yes_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	yes_btn.custom_minimum_size = Vector2(0, 52)
	yes_btn.focus_mode = Control.FOCUS_NONE
	yes_btn.add_theme_font_size_override("font_size", 20)
	_apply_button(yes_btn, true)
	yes_btn.pressed.connect(_on_confirm_yes)
	row.add_child(yes_btn)


## Показ/скрытие панели и пересчёт цифр; зовётся из _update_footer.
func _sync_confirm(total: int) -> void:
	if _confirm == null:
		return
	_confirm.visible = _sell_all_armed
	if not _sell_all_armed:
		return
	var kinds := 0
	var pieces := 0
	for it: Dictionary in _items:
		var n := sellable_count(it)
		if n > 0:
			kinds += 1
			pieces += n
	_confirm_info.text = "Видов: %d  ·  Всего: %d шт." % [kinds, pieces]
	_confirm_gain.text = "+%d" % total


func _on_confirm_yes() -> void:
	if not _sell_all_armed:
		return
	_sell_all_armed = false
	_update_footer() # панель гасим до сигнала: повторный тап не пройдёт
	sell_all_requested.emit()


func _on_confirm_no() -> void:
	_sell_all_armed = false
	_update_footer()


# ───────────────────────── Стили и утилиты ─────────────────────────

func _make_styles() -> void:
	var pad := Vector2i(14, 8)
	_sb = {
		"p_normal": _box(C_GOLD, Color("8f6f26"), 1, 6, pad),
		"p_hover": _box(Color("e3be62"), Color("8f6f26"), 1, 6, pad),
		"p_pressed": _box(Color("b88f33"), Color("8f6f26"), 1, 6, pad),
		"p_disabled": _box(Color("26221c"), Color("352f25"), 1, 6, pad),
		"s_normal": _box(Color("1d1914"), C_GOLD_DIM, 1, 6, pad),
		"s_hover": _box(Color("2a241a"), C_GOLD, 1, 6, pad),
		"s_pressed": _box(Color("15120e"), C_GOLD, 1, 6, pad),
		"s_disabled": _box(Color("15120e"), Color("2a251c"), 1, 6, pad),
		"t_off": _box(Color("17140f"), C_GOLD_DIM, 1, 6, pad),
		"t_on": _box(Color("33291a"), C_GOLD, 2, 6, pad),
	}


func _apply_button(btn: Button, primary: bool) -> void:
	var k := "p_" if primary else "s_"
	btn.add_theme_stylebox_override("normal", _sb[k + "normal"])
	btn.add_theme_stylebox_override("hover", _sb[k + "hover"])
	btn.add_theme_stylebox_override("pressed", _sb[k + "pressed"])
	btn.add_theme_stylebox_override("disabled", _sb[k + "disabled"])
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var fc := C_ON_GOLD if primary else C_TEXT
	for n in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		btn.add_theme_color_override(n, fc)
	btn.add_theme_color_override("font_disabled_color", Color("7d7568"))


func _apply_tab(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", _sb["t_off"])
	btn.add_theme_stylebox_override("hover", _sb["t_off"])
	btn.add_theme_stylebox_override("pressed", _sb["t_on"])
	btn.add_theme_stylebox_override("hover_pressed", _sb["t_on"])
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_color_override("font_color", C_TEXT_DIM)
	btn.add_theme_color_override("font_hover_color", C_TEXT)
	btn.add_theme_color_override("font_pressed_color", C_GOLD)
	btn.add_theme_color_override("font_hover_pressed_color", C_GOLD)


static func _box(bg: Color, border := Color(0, 0, 0, 0), bw := 0, radius := 6, pad := Vector2i.ZERO) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad.x
	sb.content_margin_right = pad.x
	sb.content_margin_top = pad.y
	sb.content_margin_bottom = pad.y
	return sb


static func _anchor_rect(c: Control, l: float, t: float, r: float, b: float) -> void:
	c.anchor_left = l
	c.anchor_top = t
	c.anchor_right = r
	c.anchor_bottom = b
	c.offset_left = 0
	c.offset_top = 0
	c.offset_right = 0
	c.offset_bottom = 0


static func _rank_name(i: int) -> String:
	return RANK_NAMES[clampi(i, 0, RANK_NAMES.size() - 1)]


static func _stats_text(item: Dictionary) -> String:
	var s: Variant = item.get("stats", null)
	if s is String:
		return s
	if not (s is Dictionary):
		return ""
	var d: Dictionary = s
	var parts: PackedStringArray = []
	# 1) известные ключи — словами, в фиксированном порядке
	for key: String in STAT_LABELS:
		if d.has(key):
			parts.append(_stat_part(key, d[key]))
	# 2) прочие: готовые подписи («Урон») показываем, сырые id (tool_tier и т.п.) — нет
	for k: Variant in d:
		var ks := str(k)
		if STAT_LABELS.has(ks) or ks.is_valid_identifier():
			continue
		parts.append(_stat_part(ks, d[k]))
	return " · ".join(parts)


static func _to_texture(v: Variant) -> Texture2D:
	if v is Texture2D:
		return v
	if (v is String or v is StringName) and str(v) != "" and ResourceLoader.exists(str(v)):
		var res: Resource = load(str(v))
		if res is Texture2D:
			return res
	return null


# Иконки рисуются кодом, чтобы не зависеть от глифов шрифта.

class _CoinIcon extends Control:
	func _init(px: int = 20) -> void:
		custom_minimum_size = Vector2(px, px)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5 - 1.0
		draw_circle(c, r, Color("a8791f"))
		draw_circle(c, r - 1.5, Color("f0c94f"))
		draw_arc(c, r * 0.55, 0.0, TAU, 20, Color("a8791f"), 1.5, true)


class _LockIcon extends Control:
	var color := Color("eee5d2")

	func _init(w: int = 22, h: int = 26) -> void:
		custom_minimum_size = Vector2(w, h)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var body_top := h * 0.42
		var cx := w * 0.5
		var rad := w * 0.28
		var lw := maxf(2.0, w * 0.14)
		var arc_cy := h * 0.30
		draw_arc(Vector2(cx, arc_cy), rad, PI, TAU, 16, color, lw, true)
		draw_line(Vector2(cx - rad, arc_cy), Vector2(cx - rad, body_top + 1.0), color, lw)
		draw_line(Vector2(cx + rad, arc_cy), Vector2(cx + rad, body_top + 1.0), color, lw)
		draw_rect(Rect2(w * 0.08, body_top, w * 0.84, h - body_top), color)
		draw_circle(Vector2(cx, body_top + (h - body_top) * 0.45), w * 0.09, Color("2a2418"))
