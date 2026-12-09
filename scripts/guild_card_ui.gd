class_name GuildCardUI
extends RefCounted
## Единый стиль карточных окон в духе TradeWindow (Марты):
## глубокий тёмный фон, тонкая античная золотая рамка, карточки с иконкой,
## зелёной строкой пользы, пилюлями-чипами и яркой золотой кнопкой действия.
##
## Адаптация Gemini-пака «GUI как у Марты» к живому коду (2026-12-07):
## - палитра — ТОЧНЫЕ значения живого TradeWindow (claude/trade_window_claude.gd),
##   а не приблизительные цвета Gemini;
## - JellyUI.attach_button — живая сигнатура с ДВУМЯ аргументами
##   (Gemini звала с тремя — проект бы не запустился);
## - готовность крафта — через живой CraftingStations.can_craft
##   (Gemini пересчитывала только ингредиенты);
## - заклинания разбираются из строк-лейблов main.gd (класса Spells нет —
##   это автолоад scripts/spells.gd, иконок у заклинаний нет, берём кристалл).

const Data := preload("res://scripts/data.gd")

# Палитра живого TradeWindow (C_PANEL/C_CARD/C_GOLD/C_GOLD_DIM/C_TEXT/
# C_TEXT_DIM/C_GOOD/C_BAD/C_ON_GOLD/C_DIM из claude/trade_window_claude.gd).
const COL_DIM: Color = Color(0.0, 0.0, 0.0, 0.62)
const COL_WIN_BG: Color = Color("14110e")
const COL_CARD_BG: Color = Color("1d1914")
const COL_CARD_LOCKED: Color = Color("15120e")
const COL_ICON_BG: Color = Color("0b0a08")
const COL_CHIP_BG: Color = Color("1d1914")
const COL_BORDER_GOLD: Color = Color("d2a94b")
const COL_BORDER_SOFT: Color = Color("6f5a2c")

const COL_BTN_GOLD: Color = Color("d2a94b")
const COL_BTN_GOLD_HOVER: Color = Color("e0bc5e")
const COL_BTN_GOLD_PRESS: Color = Color("b08a35")
const COL_BTN_GOLD_BORDER: Color = Color("8f6f26")
const COL_BTN_DARK: Color = Color("15120e")
const COL_BTN_DARK_HOVER: Color = Color("241f16")
const COL_BTN_DISABLED: Color = Color("15120e")

const COL_TEXT: Color = Color("f2ede4")
const COL_TEXT_DARK: Color = Color("1a1409")
const COL_MUTED: Color = Color("a39b8c")
const COL_GOLD: Color = Color("d2a94b")
const COL_STAT: Color = Color("93d36b")
const COL_WARN: Color = Color("e2705a")


static func make_panel_style(
	bg: Color,
	border: Color,
	border_w: int = 2,
	radius: int = 10,
	pad_x: int = 14,
	pad_y: int = 12
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func make_window_panel() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := make_panel_style(COL_WIN_BG, COL_BORDER_GOLD, 2, 12, 20, 16)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	sb.shadow_size = 12
	p.add_theme_stylebox_override("panel", sb)
	return p


static func make_card_panel(highlighted: bool = false) -> PanelContainer:
	var p := PanelContainer.new()
	var border := COL_BORDER_GOLD if highlighted else COL_BORDER_SOFT
	p.add_theme_stylebox_override("panel", make_panel_style(COL_CARD_BG, border, 1, 9, 12, 10))
	return p


static func make_gold_button(text: String, min_sz: Vector2 = Vector2(132, 46), font_sz: int = 16) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = min_sz
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_stylebox_override("normal", make_panel_style(COL_BTN_GOLD, COL_BTN_GOLD_BORDER, 1, 8, 14, 6))
	btn.add_theme_stylebox_override("hover", make_panel_style(COL_BTN_GOLD_HOVER, COL_GOLD, 1, 8, 14, 6))
	btn.add_theme_stylebox_override("focus", make_panel_style(COL_BTN_GOLD_HOVER, COL_GOLD, 1, 8, 14, 6))
	btn.add_theme_stylebox_override("pressed", make_panel_style(COL_BTN_GOLD_PRESS, COL_BORDER_GOLD, 1, 8, 14, 6))
	btn.add_theme_stylebox_override("disabled", make_panel_style(COL_BTN_DISABLED, COL_BORDER_SOFT, 1, 8, 14, 6))
	btn.add_theme_color_override("font_color", COL_TEXT_DARK)
	btn.add_theme_color_override("font_hover_color", COL_TEXT_DARK)
	btn.add_theme_color_override("font_pressed_color", COL_TEXT_DARK)
	btn.add_theme_color_override("font_focus_color", COL_TEXT_DARK)
	btn.add_theme_color_override("font_disabled_color", COL_MUTED)
	JellyUI.attach_button(btn, "gold")
	return btn


static func make_dark_button(text: String, min_sz: Vector2 = Vector2(108, 40), font_sz: int = 15) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = min_sz
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_stylebox_override("normal", make_panel_style(COL_BTN_DARK, COL_BORDER_SOFT, 1, 8, 14, 6))
	btn.add_theme_stylebox_override("hover", make_panel_style(COL_BTN_DARK_HOVER, COL_BORDER_GOLD, 1, 8, 14, 6))
	btn.add_theme_stylebox_override("focus", make_panel_style(COL_BTN_DARK_HOVER, COL_BORDER_GOLD, 1, 8, 14, 6))
	btn.add_theme_stylebox_override("pressed", make_panel_style(COL_ICON_BG, COL_BORDER_GOLD, 1, 8, 14, 6))
	btn.add_theme_stylebox_override("disabled", make_panel_style(COL_BTN_DISABLED, COL_BORDER_SOFT, 1, 8, 14, 6))
	btn.add_theme_color_override("font_color", COL_TEXT)
	btn.add_theme_color_override("font_hover_color", COL_GOLD)
	btn.add_theme_color_override("font_disabled_color", COL_MUTED)
	JellyUI.attach_button(btn, "hud_pill")
	return btn


static func make_gold_pill(gold_amount: int) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", make_panel_style(COL_ICON_BG, COL_BORDER_GOLD, 1, 18, 14, 5))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(row)
	var icon := TextureRect.new()
	icon.texture = load("res://assets/icons/gold.png")
	icon.custom_minimum_size = Vector2(20, 20)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(icon)
	var lbl := make_label(str(gold_amount), 17, COL_GOLD)
	row.add_child(lbl)
	return p


static func make_chip(text: String, text_col: Color = COL_MUTED, border_col: Color = COL_BORDER_SOFT) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", make_panel_style(COL_CHIP_BG, border_col, 1, 12, 9, 2))
	p.add_child(make_label(text, 12, text_col))
	return p


static func make_label(text: String, font_sz: int = 15, col: Color = COL_TEXT, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_sz)
	l.add_theme_color_override("font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func make_icon_frame(icon_path: String, box_px: int = 56) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(box_px, box_px)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.add_theme_stylebox_override("panel", make_panel_style(COL_ICON_BG, COL_BORDER_SOFT, 1, 8, 6, 6))
	var tr := TextureRect.new()
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if icon_path != "" and ResourceLoader.exists(icon_path):
		tr.texture = load(icon_path)
	else:
		tr.texture = load("res://assets/icons/gold.png")
	frame.add_child(tr)
	return frame


## Универсальная карточка (как строка товара у Марты).
## card = {title, stat, desc, icon_path, chips: [{text, color, border}], badge_text,
##         btn_text, disabled, on_press: Callable}
static func build_card(card: Dictionary) -> PanelContainer:
	var disabled: bool = bool(card.get("disabled", false))
	var panel := make_card_panel(not disabled and bool(card.get("highlight", false)))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var hbox := HBoxContainer.new()
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_theme_constant_override("separation", 14)
	panel.add_child(hbox)

	var icon_path: String = String(card.get("icon_path", ""))
	if icon_path != "":
		hbox.add_child(make_icon_frame(icon_path, 58))

	var info_col := VBoxContainer.new()
	info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info_col.add_theme_constant_override("separation", 3)
	hbox.add_child(info_col)

	info_col.add_child(make_label(String(card.get("title", "")), 17, COL_TEXT, true))

	var stat_text: String = String(card.get("stat", ""))
	if stat_text != "":
		info_col.add_child(make_label(stat_text, 14, COL_STAT, true))

	var desc_text: String = String(card.get("desc", ""))
	if desc_text != "":
		info_col.add_child(make_label(desc_text, 13, COL_MUTED, true))

	var chips: Array = card.get("chips", [])
	if not chips.is_empty():
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 6)
		flow.add_theme_constant_override("v_separation", 4)
		info_col.add_child(flow)
		for ch_var: Variant in chips:
			var ch: Dictionary = ch_var
			flow.add_child(make_chip(
				String(ch.get("text", "")),
				Color(ch.get("color", COL_MUTED)),
				Color(ch.get("border", COL_BORDER_SOFT))
			))

	var right_col := VBoxContainer.new()
	right_col.alignment = BoxContainer.ALIGNMENT_CENTER
	right_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right_col.add_theme_constant_override("separation", 6)
	hbox.add_child(right_col)

	var badge_text: String = String(card.get("badge_text", ""))
	if badge_text != "":
		var b_lbl := make_label(badge_text, 15, COL_GOLD)
		b_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		right_col.add_child(b_lbl)

	var btn_text: String = String(card.get("btn_text", "Выбрать"))
	var btn := make_gold_button(btn_text, Vector2(138, 44), 15)
	btn.disabled = disabled
	var cb: Callable = card.get("on_press", Callable())
	if cb.is_valid():
		btn.pressed.connect(cb)
	right_col.add_child(btn)

	return panel


## Преобразует плоский словарь действия из main.gd ({label, action, disabled})
## в богатую карточку стиля Марты (крафт, заклинания, скупка, услуги NPC).
static func build_card_from_action(action_dict: Dictionary, on_after: Callable) -> PanelContainer:
	var raw_label: String = String(action_dict.get("label", ""))
	var is_disabled: bool = bool(action_dict.get("disabled", false))
	var act: Callable = action_dict.get("action", Callable())
	var run_cb := func() -> void:
		if act.is_valid():
			act.call()
		if on_after.is_valid():
			on_after.call()

	# 1) Рецепт крафта (Алхимический стол Антонио, Верстак, станции Тома/Анны/Олега)
	if raw_label.begins_with("Сделать: "):
		var card := _parse_craft_card(raw_label, run_cb)
		if not card.is_empty():
			return build_card(card)

	# 2) Книга заклинаний Антонио
	if raw_label.begins_with("В слот ") or raw_label.begins_with("Убрать из слота ") or raw_label.contains(" — слоты заняты"):
		return build_card(_parse_spell_card(raw_label, is_disabled, run_cb))

	# 3а) Оптовая скупка новых руд у Олега (CatalogTradeIntegration).
	if raw_label.begins_with("Продать всю новую руду") or raw_label.begins_with("Скупка редких руд"):
		return build_card({
			"title": "Продать всю новую руду Олегу",
			"stat": "Скупка редких руд из шахты по 55% базовой цены",
			"desc": raw_label,
			"icon_path": "res://assets/icons/gold.png",
			"chips": [],
			"btn_text": "Продать" if not is_disabled else "Недоступно",
			"disabled": is_disabled,
			"highlight": not is_disabled,
			"on_press": run_cb,
		})

	# 3) Скупка / продажа жителю
	if raw_label.begins_with("Продать: ") or raw_label.begins_with("Скупка: "):
		return build_card(_parse_sell_card(raw_label, is_disabled, run_cb))

	# 4) Торговля / Лечение / Заточка / Взнос / Обновление доски
	var icon_path := "res://assets/icons/gold.png"
	var btn_text := "Открыть"
	var title := raw_label
	var stat := ""
	var desc := ""
	var chips: Array = []

	if raw_label.begins_with("Торговля: "):
		title = raw_label.trim_prefix("Торговля: ")
		stat = "Покупка и продажа товаров"
		desc = "Открыть прилавок торговца"
		btn_text = "Торговать"
	elif raw_label.begins_with("Лечение"):
		icon_path = Data.icon_for("health_potion")
		title = "Лечение у травницы Анны"
		stat = "Восстанавливает 100% здоровья"
		var parts := raw_label.split(" за ")
		if parts.size() > 1:
			chips.append({"text": "Цена: " + parts[1], "color": COL_GOLD, "border": COL_BORDER_GOLD})
		btn_text = "Лечиться"
	elif raw_label.begins_with("Улучшить снаряжение"):
		icon_path = Data.icon_for("iron_sword")
		title = "Заточка снаряжения (+1..+5)"
		stat = "+1 к атаке или защите за каждый уровень"
		desc = "Без риска поломки у кузнеца Олега"
		btn_text = "Заточить"
	elif raw_label.begins_with("Внести в фонд"):
		title = "Взнос в фонд гильдии"
		stat = "+50 очков гильдии (GP)"
		desc = raw_label
		chips.append({"text": "250 золота", "color": COL_GOLD, "border": COL_BORDER_GOLD})
		btn_text = "Внести"
	elif raw_label.begins_with("Обновить доску"):
		title = "Обновить доску заданий"
		stat = "Сбросить отметки выполненных контрактов"
		desc = raw_label
		btn_text = "Обновить"
	elif raw_label.begins_with("Купить: "):
		var buy_name := raw_label.trim_prefix("Купить: ").split(" (")[0].strip_edges()
		var buy_tail := ""
		var buy_dash := raw_label.split(" — ")
		if buy_dash.size() > 1:
			buy_tail = buy_dash[1]
		title = buy_name
		stat = "Покупка у мастера"
		desc = buy_tail
		if buy_tail != "":
			chips.append({"text": buy_tail, "color": COL_GOLD, "border": COL_BORDER_GOLD})
		btn_text = "Купить"
	else:
		var split_dash := raw_label.split(" — ")
		if split_dash.size() >= 2:
			title = split_dash[0]
			desc = split_dash[1]

	return build_card({
		"title": title,
		"stat": stat,
		"desc": desc,
		"icon_path": icon_path,
		"chips": chips,
		"btn_text": "Закрыто" if is_disabled else btn_text,
		"disabled": is_disabled,
		"on_press": run_cb,
	})


static func _parse_craft_card(raw_label: String, run_cb: Callable) -> Dictionary:
	var body: String = raw_label.trim_prefix("Сделать: ")
	var name_part: String = body.split(" (")[0].strip_edges()
	# Строка ингредиентов в скобках — различитель парных рецептов переплавки
	# (smelt_bog_to_ore / smelt_copper_to_ore и т.п. дают один результат).
	var ing_text: String = ""
	var paren_open := body.find(" (")
	if paren_open >= 0:
		var paren_close := body.rfind(")")
		if paren_close > paren_open:
			ing_text = body.substr(paren_open + 2, paren_close - paren_open - 2)
	# Ищем по трём реестрам: базовые станции, улучшения каталога, зелья/масла.
	var matched_id := ""
	var matched_recipe: Dictionary = {}
	var matched_kind := 0  # 0 — CraftingStations, 1 — CatalogCraftUpgradesPack, 2 — CatalogPotionsMagicPack
	for kind in 3:
		var reg: Dictionary = CraftingStations.RECIPES
		if kind == 1:
			reg = CatalogCraftUpgradesPack.RECIPES
		elif kind == 2:
			reg = CatalogPotionsMagicPack.RECIPES
		for rid: Variant in reg.keys():
			var rec: Dictionary = reg[rid]
			var res_id: String = String(rec.get("result", ""))
			if String(CraftingStations.item_name(res_id)) == name_part:
				if ing_text != "" and _format_ing_list(Dictionary(rec.get("ingredients", {}))) != ing_text:
					continue
				matched_id = String(rid)
				matched_recipe = rec
				matched_kind = kind
				break
		if not matched_recipe.is_empty():
			break
	if matched_recipe.is_empty():
		return {}

	var result_id: String = String(matched_recipe.get("result", ""))
	var out_count: int = int(matched_recipe.get("count", 1))
	var info: Dictionary = Inventory.get_item_info(result_id)
	var owned: int = Inventory.get_count(result_id)
	var ingredients: Dictionary = matched_recipe.get("ingredients", {})
	# Готовность — живым can_craft своего пака (станция + ингредиенты), а не пересчётом.
	var chk: Dictionary = {}
	if matched_kind == 0:
		chk = CraftingStations.can_craft(matched_id, String(matched_recipe.get("station", "")), Inventory)
	elif matched_kind == 1:
		chk = CatalogCraftUpgradesPack.can_craft(matched_id, Inventory)
	else:
		chk = CatalogPotionsMagicPack.can_craft(matched_id, Inventory)
	var can_make: bool = bool(chk.get("ok", false))
	var chips: Array = []

	for ing_var: Variant in ingredients.keys():
		var ing_id: String = String(ing_var)
		var need: int = int(ingredients[ing_var])
		var have: int = Inventory.get_count(ing_id)
		var ok: bool = have >= need
		var ing_name: String = String(Inventory.get_item_info(ing_id).get("name", ing_id))
		chips.append({
			"text": "%s: %d/%d" % [ing_name, have, need],
			"color": COL_STAT if ok else COL_WARN,
			"border": COL_BORDER_GOLD if ok else Color(0.62, 0.24, 0.22, 0.9),
		})
	chips.append({"text": "У вас: %d" % owned, "color": COL_MUTED, "border": COL_BORDER_SOFT})

	var title_txt: String = String(info.get("name", name_part))
	if out_count > 1:
		title_txt += " ×%d" % out_count

	return {
		"title": title_txt,
		"stat": String(info.get("desc", "")),
		"desc": "",
		"icon_path": Data.icon_for(result_id),
		"chips": chips,
		"badge_text": "Готово к крафту" if can_make else "Нет сырья",
		"btn_text": "Сделать" if can_make else "Не хватает",
		"disabled": not can_make,
		"highlight": can_make,
		"on_press": run_cb,
	}


## Строка ингредиентов «Имя ×N, …» — тот же формат, что у main._craft_cost_text
## и CatalogTradeIntegration._ingredients_text (имена везде из Inventory).
static func _format_ing_list(ingredients: Dictionary) -> String:
	var parts: Array[String] = []
	for ing_var: Variant in ingredients.keys():
		var ing_id: String = String(ing_var)
		var iname: String = String(Inventory.get_item_info(ing_id).get("name", ing_id))
		parts.append("%s ×%d" % [iname, int(ingredients[ing_var])])
	return ", ".join(parts)


static func _parse_spell_card(raw_label: String, is_disabled: bool, run_cb: Callable) -> Dictionary:
	var is_remove := raw_label.begins_with("Убрать из слота ")
	var is_full := raw_label.contains(" — слоты заняты")
	var spell_title := raw_label
	var q1 := raw_label.find("«")
	var q2 := raw_label.find("»")
	if q1 >= 0 and q2 > q1:
		spell_title = raw_label.substr(q1 + 1, q2 - q1 - 1)

	var stat := "Активно в быстром слоте" if is_remove else "Подготовить для боя и похода"
	var chips: Array = []
	var mana_open := raw_label.find("(")
	var mana_close := raw_label.find(")")
	if mana_open >= 0 and mana_close > mana_open:
		chips.append({"text": raw_label.substr(mana_open + 1, mana_close - mana_open - 1), "color": COL_GOLD, "border": COL_BORDER_GOLD})

	return {
		"title": spell_title,
		"stat": stat,
		"desc": raw_label,
		"icon_path": Data.icon_for("crystal"),
		"chips": chips,
		"btn_text": "Убрать" if is_remove else ("Занято" if is_full else "В слот"),
		"disabled": is_disabled or is_full,
		"highlight": not is_remove and not is_full,
		"on_press": run_cb,
	}


static func _parse_sell_card(raw_label: String, is_disabled: bool, run_cb: Callable) -> Dictionary:
	var split_dash := raw_label.split(" — ")
	var left: String = split_dash[0]
	var right: String = split_dash[1] if split_dash.size() > 1 else ""
	var item_hint: String = left.trim_prefix("Продать: ").trim_prefix("Скупка: ")
	var item_name: String = item_hint.split(" ×")[0].split(" (")[0].split(" по ")[0].strip_edges()

	var matched_id := ""
	for rid: String in Data.RESOURCE_ORDER:
		if String(Inventory.get_item_info(rid).get("name", "")) == item_name:
			matched_id = rid
			break

	var chips: Array = []
	if matched_id != "":
		chips.append({"text": "У вас: %d" % Inventory.get_count(matched_id), "color": COL_MUTED, "border": COL_BORDER_SOFT})
	if right != "":
		chips.append({"text": right, "color": COL_WARN if is_disabled else COL_GOLD, "border": COL_BORDER_SOFT})

	return {
		"title": left,
		"stat": "Быстрая скупка жителя" if not is_disabled else "",
		"desc": right if chips.is_empty() else "",
		"icon_path": Data.icon_for(matched_id) if matched_id != "" else "res://assets/icons/gold.png",
		"chips": chips,
		"btn_text": "Продать" if not is_disabled else "Недоступно",
		"disabled": is_disabled,
		"highlight": not is_disabled,
		"on_press": run_cb,
	}
