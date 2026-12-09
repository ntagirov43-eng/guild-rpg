extends Node
## GUI «как у Марты» (2026-12-07): GuildCardUI + перенос стиля в живой hud.gd.
## Стиль — точная палитра живого TradeWindow; hud.gd целиком НЕ заменялся.
## Запуск: godot --headless --path . res://tests/gui_probe.tscn

var _passes := 0
var _failures: Array[String] = []


func check(cond: bool, test_name: String) -> void:
	if cond:
		_passes += 1
		print("PASS: ", test_name)
	else:
		_failures.append(test_name)
		print("FAIL: ", test_name)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("RESULT: %d passed, %d failed" % [_passes, _failures.size()])
	if _failures.is_empty():
		print("ALL TESTS PASSED")
		get_tree().quit(0)
	else:
		print("FAILED TESTS: ", _failures)
		get_tree().quit(1)


func _wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _wait_sec(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _spawn_main() -> Node:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var m = packed.instantiate()
	add_child(m)
	return m


func _buttons_under(root: Node) -> Array[Button]:
	var out: Array[Button] = []
	if root is Button:
		out.append(root as Button)
	for c in root.get_children():
		out.append_array(_buttons_under(c))
	return out


func _button_with_text(root: Node, needle: String) -> Button:
	for b in _buttons_under(root):
		if String(b.text).contains(needle):
			return b
	return null


func _label_with_text(root: Node, needle: String) -> Label:
	if root is Label and String((root as Label).text).contains(needle):
		return root as Label
	for c in root.get_children():
		var found := _label_with_text(c, needle)
		if found != null:
			return found
	return null


func _cards(hud: CanvasLayer) -> Array:
	var body: VBoxContainer = hud.get("_panel_body")
	var out: Array = []
	for c in body.get_children():
		if c is PanelContainer:
			out.append(c)
	return out


func _card_with_title(hud: CanvasLayer, needle: String) -> PanelContainer:
	for card in _cards(hud):
		if _label_with_text(card, needle) != null:
			return card
	return null


func _run() -> void:
	TimeSystem.frozen = true

	# ---------- GuildCardUI: палитра = живой TradeWindow ----------
	check(GuildCardUI.COL_WIN_BG == Color("14110e"), "style: фон окна #14110e как у Марты")
	check(GuildCardUI.COL_CARD_BG == Color("1d1914"), "style: фон карточки #1d1914 как у Марты")
	check(GuildCardUI.COL_BORDER_GOLD == Color("d2a94b"), "style: золотая рамка #d2a94b как у Марты")
	check(GuildCardUI.COL_TEXT == Color("f2ede4"), "style: текст #f2ede4 как у Марты")
	check(GuildCardUI.COL_STAT == Color("93d36b"), "style: зелёные статы #93d36b как у Марты")
	check(GuildCardUI.COL_WARN == Color("e2705a"), "style: предупреждение #e2705a как у Марты")
	var gb := GuildCardUI.make_gold_button("Тест")
	check(bool(gb.get_meta("jelly_attached", false)), "style: золотая кнопка с желейной физикой (2 аргумента)")
	# Глянец 2026-12-07: белый текст с тёмной обводкой по шейдеру
	# (тёмный текст #1a1409 был до глянца).
	check(gb.get_theme_color("font_color") == Color(1, 1, 1, 1), "style: золотая кнопка — белый текст по глянцу")
	var db := GuildCardUI.make_dark_button("Тест")
	check(bool(db.get_meta("jelly_attached", false)), "style: тёмная кнопка с желейной физикой")
	var pill := GuildCardUI.make_gold_pill(123)
	check(_label_with_text(pill, "123") != null, "style: золотая пилюля показывает сумму")

	# ---------- Карточки из плоских действий (без main) ----------
	Inventory.add_item("wood", 2)
	Inventory.add_item("crawler_gland", 1)
	var craft_label := "Сделать: %s (Дерево ×2, Железа ползуна ×1)" % CraftingStations.item_name("torch_resin")
	var craft_card := GuildCardUI.build_card_from_action(
		{"label": craft_label, "action": func() -> void: pass},
		Callable())
	var craft_btn := _button_with_text(craft_card, "Сделать")
	check(craft_btn != null and not craft_btn.disabled, "card: крафт с сырьём — кнопка «Сделать» активна")
	check(_label_with_text(craft_card, "Готово к крафту") != null, "card: крафт с сырьём — бейдж «Готово к крафту»")
	Inventory.remove_item("wood", 2)
	Inventory.remove_item("crawler_gland", 1)
	var craft_card2 := GuildCardUI.build_card_from_action(
		{"label": craft_label, "action": func() -> void: pass},
		Callable())
	var craft_btn2 := _button_with_text(craft_card2, "Не хватает")
	check(craft_btn2 != null and craft_btn2.disabled, "card: крафт без сырья — кнопка «Не хватает» неактивна")
	check(_label_with_text(craft_card2, "Нет сырья") != null, "card: крафт без сырья — бейдж «Нет сырья»")

	var sell_card := GuildCardUI.build_card_from_action(
		{"label": "Продать: Дерево ×3 за 6 з. (сегодня ещё приму: 5)", "action": func() -> void: pass},
		Callable())
	check(_button_with_text(sell_card, "Продать") != null, "card: скупка — кнопка «Продать»")
	var heal_card := GuildCardUI.build_card_from_action(
		{"label": "Лечение у Анны: полностью восстановить здоровье за 25 з.", "action": func() -> void: pass},
		Callable())
	check(_button_with_text(heal_card, "Лечиться") != null, "card: лечение — кнопка «Лечиться»")
	check(_label_with_text(heal_card, "Цена: 25 з.") != null, "card: лечение — чип с ценой")
	var trade_card := GuildCardUI.build_card_from_action(
		{"label": "Торговля: Лавка Марты", "action": func() -> void: pass},
		Callable())
	check(_button_with_text(trade_card, "Торговать") != null, "card: торговля — кнопка «Торговать»")
	check(_label_with_text(trade_card, "Лавка Марты") != null, "card: торговля — заголовок без префикса")
	var spell_card := GuildCardUI.build_card_from_action(
		{"label": "В слот 1: «Искра Печати» (8 маны)", "action": func() -> void: pass},
		Callable())
	check(_button_with_text(spell_card, "В слот") != null, "card: заклинание — кнопка «В слот»")
	check(_label_with_text(spell_card, "8 маны") != null, "card: заклинание — чип с маной")
	var spell_full := GuildCardUI.build_card_from_action(
		{"label": "«Искра Печати» (8 маны) — слоты заняты", "action": func() -> void: pass},
		Callable())
	var full_btn := _button_with_text(spell_full, "Занято")
	check(full_btn != null and full_btn.disabled, "card: слоты заняты — кнопка «Занято» неактивна")
	var other_card := GuildCardUI.build_card_from_action(
		{"label": "Неизвестное действие — что-то там", "action": func() -> void: pass},
		Callable())
	check(_button_with_text(other_card, "Открыть") != null, "card: неизвестное действие — карточка по умолчанию, без падения")

	# ---------- Живой HUD ----------
	var main = await _spawn_main()
	await _wait(5)
	main.start_new_game()
	await _wait(3)
	check(main.player != null, "boot: игрок создан")
	var hud: CanvasLayer = main.hud
	check(hud != null, "boot: hud создан")
	var panel_sb: StyleBoxFlat = hud.get("_panel").get_theme_stylebox("panel")
	check(panel_sb.bg_color == GuildCardUI.COL_WIN_BG, "hud: фон окна — обсидиан Марты")
	check(panel_sb.border_color == GuildCardUI.COL_BORDER_GOLD, "hud: рамка окна — золото Марты")
	var scroll: ScrollContainer = null
	for c in hud.get("_panel_box").get_children():
		if c is ScrollContainer:
			scroll = c
	check(scroll != null and scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED, "hud: горизонтальный скролл панелей отключён")
	# Глянец 2026-12-07: верхние кнопки больше не плоские тёмные —
	# у них шейдерный фон JellyUI, а стайлбокс — пустой (каст
	# в StyleBoxFlat ронял пробу с ошибкой типов).
	var top_btn := hud.get("_btn_profile") as Button
	check(top_btn.get_theme_stylebox("normal") is StyleBoxEmpty, "hud: верхние кнопки — глянцевые, без плоской заливки")
	check(top_btn.get_node_or_null("JellyGlossBg") != null, "hud: верхние кнопки — с шейдерным фоном")
	var clock_panel_found := false
	for c in hud.get_children():
		if c is PanelContainer and (c as PanelContainer).offset_left == -132 and (c as PanelContainer).offset_top == 8:
			clock_panel_found = true
	check(clock_panel_found, "hud: подложка часов в стиле Марты на месте")

	# ---------- Выносливость и статусы (живые обработчики сохранены) ----------
	var poison_labels: Array[String] = ["Яд"]
	hud.update_status_labels(poison_labels)
	# Проверка сразу, без ожидания кадра: живой опрос _refresh_combat
	# в _process перезатирает ручной вызов реальными статусами игрока.
	check((hud.get("_status_label") as Label).visible, "combat: update_status_labels показывает строку статусов")
	check(String((hud.get("_status_label") as Label).text).contains("Яд"), "combat: строка статусов содержит «Яд»")
	var empty_labels: Array[String] = []
	hud.update_status_labels(empty_labels)
	check(not (hud.get("_status_label") as Label).visible, "combat: пустые статусы скрывают строку")
	var player = main.player
	player.set_stamina(30.0)
	await _wait(3)
	# Регенерация живая: за 3 кадра выносливость уже чуть подросла.
	var stxt := String((hud.get("_stamina_label") as Label).text)
	var snum := int(stxt.split(": ")[1].split(" /")[0])
	check(snum >= 30 and snum <= 40 and stxt.contains(" / 100"), "combat: выносливость ~30/100 дошла до HUD опросом (стало «%s»)" % stxt)
	Events.stamina_changed.emit(55.0, 100.0)
	check(String((hud.get("_stamina_label") as Label).text).contains("55 / 100"), "combat: сигнал stamina_changed обновляет HUD")
	player.apply_status(CombatStatusData.StatusEffect.POISON, 6.0, 3.0)
	Events.status_applied.emit("hero", 1, 6.0)
	await _wait(2)
	check((hud.get("_status_label") as Label).visible, "combat: сигнал status_applied + яд — строка статусов видима")

	# ---------- Профиль ----------
	hud.open_profile()
	await _wait(2)
	check(hud.is_panel_open() and hud.get("_mode") == "profile", "profile: окно открыто в режиме profile")
	check((hud.get("_panel_sub") as Label).visible, "profile: подзаголовок окна виден")
	check((hud.get("_panel_gold_slot") as HBoxContainer).get_child_count() == 1, "profile: золотая пилюля в шапке окна")
	check(_cards(hud).size() == 5, "profile: 5 карточек (герой, экипировка, задания, история, достижения), стало %d" % _cards(hud).size())
	var rank_lbl := _label_with_text(hud.get("_panel_body"), "Ранг гильдии")
	check(rank_lbl != null and rank_lbl.autowrap_mode == TextServer.AUTOWRAP_WORD_SMART, "profile: строка ранга с переносом, без обрезки")
	check(_label_with_text(hud.get("_panel_body"), "История заданий") != null, "profile: история заданий на месте (живой контент сохранён)")
	check(_label_with_text(hud.get("_panel_body"), "Достижения: открыто") != null, "profile: достижения на месте")
	hud.close_panels()
	await _wait(1)
	check(not hud.is_panel_open(), "profile: окно закрывается")

	# ---------- Верстак Антонио (живой путь) ----------
	Inventory.add_item("wood", 2)
	Inventory.add_item("crawler_gland", 1)
	main._open_home_station("home_workbench")
	await _wait(2)
	check(hud.get("_mode") == "npc" and hud.get("_panel_title").text == "Верстак Антонио", "workbench: окно верстака открыто")
	check(_cards(hud).size() == 4, "workbench: 4 карточки рецептов, стало %d" % _cards(hud).size())
	var torch_card := _card_with_title(hud, "Смоляной факел")
	check(torch_card != null, "workbench: карточка «Смоляной факел» найдена")
	var torch_btn := _button_with_text(torch_card, "Сделать")
	check(torch_btn != null and not torch_btn.disabled, "workbench: кнопка «Сделать» активна при сырье")
	torch_btn.pressed.emit()
	await _wait(2)
	check(Inventory.get_count("torch_resin") == 3, "workbench: крафт дал 3 факела (стало %d)" % Inventory.get_count("torch_resin"))
	check(Inventory.get_count("wood") == 0, "workbench: дерево списано")
	hud.close_panels()
	await _wait(1)

	# ---------- Алхимический стол ----------
	Inventory.add_item("herb", 2)
	Inventory.add_item("berry", 1)
	main._open_home_station("home_alchemy")
	await _wait(2)
	check(hud.get("_panel_title").text == "Алхимический стол Антонио", "alchemy: окно стола открыто")
	var potion_card := _card_with_title(hud, "Зелье лечения")
	check(potion_card != null, "alchemy: карточка «Зелье лечения» найдена")
	var potion_btn := _button_with_text(potion_card, "Сделать")
	check(potion_btn != null and not potion_btn.disabled, "alchemy: кнопка «Сделать» активна")
	potion_btn.pressed.emit()
	await _wait(2)
	check(Inventory.get_count("health_potion") == 1, "alchemy: зелье скрафчено (стало %d)" % Inventory.get_count("health_potion"))
	hud.close_panels()
	await _wait(1)

	# ---------- Книга заклинаний ----------
	Events.spell_unlock_requested.emit("spark_bolt")
	await _wait(2)
	check(Spells.unlocked_spells().has("spark_bolt"), "spellbook: «Искра Печати» открыта")
	main._open_spellbook()
	await _wait(2)
	check(hud.get("_panel_title").text == "Книга заклинаний", "spellbook: окно книги открыто")
	var slot_btn := _button_with_text(hud.get("_panel_body"), "В слот")
	check(slot_btn != null and not slot_btn.disabled, "spellbook: кнопка «В слот» активна")
	slot_btn.pressed.emit()
	await _wait(2)
	check(Spells.active_slots().has("spark_bolt"), "spellbook: заклинание встало в слот")
	var remove_btn := _button_with_text(hud.get("_panel_body"), "Убрать")
	check(remove_btn != null, "spellbook: после слота карточка стала «Убрать из слота»")
	remove_btn.pressed.emit()
	await _wait(2)
	check(not Spells.active_slots().has("spark_bolt"), "spellbook: заклинание убрано из слота")
	hud.close_panels()
	await _wait(1)

	# ---------- Панель NPC: Том, скупка (Марта не скупает — только торгует) ----------
	Inventory.add_item("wood", 5)
	var gold_before := int(main.get("gold"))
	var wood_before := Inventory.get_count("wood")
	hud.open_npc_panel("Том", "Тестовая строка жителя", func() -> Array: return main._resident_actions("tom"))
	await _wait(2)
	check((hud.get("_panel_sub") as Label).text == "Тестовая строка жителя", "npc: текст жителя — в подзаголовке окна")
	check(_cards(hud).size() > 0, "npc: карточки действий построены (%d)" % _cards(hud).size())
	var sell_btn := _button_with_text(hud.get("_panel_body"), "Продать")
	check(sell_btn != null and not sell_btn.disabled, "npc: кнопка скупки «Продать» активна при товаре")
	sell_btn.pressed.emit()
	await _wait(2)
	check(int(main.get("gold")) > gold_before, "npc: скупка дала золото (%d → %d)" % [gold_before, int(main.get("gold"))])
	check(Inventory.get_count("wood") < wood_before, "npc: скупка списала дерево (%d → %d)" % [wood_before, Inventory.get_count("wood")])
	hud.close_panels()
	await _wait(1)

	# ---------- Заточка у Олега ----------
	Inventory.add_item("iron_sword", 1)
	main.set("gold", 5000)
	Inventory.add_item("ore", 10)
	Inventory.add_item("crystal", 10)
	Inventory.add_item("gold_ore", 10)
	hud.open_enchant()
	await _wait(2)
	check(hud.get("_mode") == "enchant", "enchant: окно заточки открыто")
	check(_cards(hud).size() > 0, "enchant: карточки снаряжения построены (%d)" % _cards(hud).size())
	var sword_card := _card_with_title(hud, "Железный меч")
	check(sword_card != null, "enchant: карточка «Железный меч» найдена")
	var ench_btn := _button_with_text(sword_card, "Улучшить")
	check(ench_btn != null and not ench_btn.disabled, "enchant: кнопка заточки активна при золоте и ресурсах")
	ench_btn.pressed.emit()
	await _wait(2)
	check(main.get_enchant_level("iron_sword") == 1, "enchant: меч заточен до +1 (стало %d)" % main.get_enchant_level("iron_sword"))
	hud.close_panels()
	await _wait(1)

	# ---------- Экран инвентаря: детали предмета ----------
	main.open_inventory_screen()
	await _wait(3)
	var scr: Node = main.get("_inv_screen")
	check(scr != null and scr.visible, "inventory: экран инвентаря открыт")
	var picked := false
	for cell in Array(scr.get("_cells")):
		if picked:
			break
		(cell as Button).pressed.emit()
		await _wait(1)
		if String((scr.get("_card_title") as Label).text) != "":
			picked = true
	check(picked, "inventory: выбор ячейки показывает карточку с названием")
	scr.close()
	await _wait(2)
	check(not GamePause.is_blocked(), "inventory: после закрытия экрана пауза снята")
