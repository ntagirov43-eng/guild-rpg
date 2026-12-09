extends Node
## Окно станций StationWindow (2026-12-07): единое окно алхимии, верстака,
## книги заклинаний и панелей жителей в стиле торговли Марты.
## Запуск: godot --headless --path . res://tests/station_probe.tscn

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


func _cards(win: CanvasLayer) -> Array:
	var body: VBoxContainer = win.get("_list_box")
	var out: Array = []
	for c in body.get_children():
		if c is PanelContainer:
			out.append(c)
	return out


func _card_with_title(win: CanvasLayer, needle: String) -> PanelContainer:
	for card in _cards(win):
		if _label_with_text(card, needle) != null:
			return card
	return null


func _close_station(win: CanvasLayer) -> void:
	var close_btn := _button_with_text(win, "Закрыть")
	check(close_btn != null, "window: кнопка «Закрыть» есть")
	if close_btn != null:
		close_btn.pressed.emit()
	await _wait(2)


func _run() -> void:
	TimeSystem.frozen = true
	var main = await _spawn_main()
	await _wait(5)
	main.start_new_game()
	await _wait(3)
	check(main.player != null, "boot: игрок создан")
	var hud: CanvasLayer = main.hud
	check(hud != null, "boot: hud создан")
	check(main.get("_station_window") == null, "boot: окно станций ленивое (до открытия null)")

	# ---------- Верстак Антонио ----------
	Inventory.add_item("wood", 2)
	Inventory.add_item("crawler_gland", 1)
	main._open_station_window("home_workbench")
	await _wait(3)
	var win: CanvasLayer = main.get("_station_window")
	check(win != null, "workbench: окно создано")
	check(win.is_open() and win.visible, "workbench: окно открыто и видимо")
	check(int(win.get("layer")) == 10, "window: слой 10 (над HUD, под торговлей/диалогами)")
	check(win.process_mode == Node.PROCESS_MODE_ALWAYS, "window: process_mode ALWAYS (работает на паузе)")
	check(get_tree().paused, "window: игра на паузе, пока окно открыто")
	check(GamePause.is_blocked() and GamePause.top_window() == &"station_window", "window: GamePause push_window station_window")
	check(main._any_window_open(), "window: _any_window_open видит окно станций")
	check(String(win.get("_title_label").text) == "Верстак Антонио", "workbench: заголовок «Верстак Антонио»")
	var scroll: ScrollContainer = win.get("_scroll")
	check(scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED, "window: горизонтальный скролл отключён")
	check(_label_with_text(win, str(int(main.get("gold")))) != null, "window: золотая пилюля показывает золото")
	check(_cards(win).size() == 4, "workbench: 4 карточки рецептов, стало %d" % _cards(win).size())
	var torch_card := _card_with_title(win, "Смоляной факел")
	check(torch_card != null, "workbench: карточка «Смоляной факел» найдена")
	var torch_btn := _button_with_text(torch_card, "Сделать")
	check(torch_btn != null and not torch_btn.disabled, "workbench: кнопка «Сделать» активна при сырье")
	check(_label_with_text(torch_card, "Готово к крафту") != null, "workbench: бейдж «Готово к крафту»")
	check(_label_with_text(torch_card, "Древесина: 2/2") != null, "workbench: чип сырья с именем, не id")
	var locked_btn := _button_with_text(win, "Не хватает")
	check(locked_btn != null and locked_btn.disabled, "workbench: без сырья кнопка «Не хватает» неактивна")
	torch_btn.pressed.emit()
	await _wait(3)
	check(Inventory.get_count("torch_resin") == 3, "workbench: крафт дал 3 факела (стало %d)" % Inventory.get_count("torch_resin"))
	check(Inventory.get_count("wood") == 0, "workbench: дерево списано")
	# Вкладка «Готовые к созданию»: после крафта готовых нет.
	var ready_tab := _button_with_text(win, "Готовые к созданию")
	check(ready_tab != null and String(ready_tab.text).contains("(0)"), "workbench: вкладка готовых показывает (0)")
	ready_tab.pressed.emit()
	await _wait(2)
	check(_cards(win).size() == 0 and _label_with_text(win, "Здесь пока пусто.") != null, "workbench: вкладка готовых пуста после крафта")
	var all_tab := _button_with_text(win, "Все рецепты")
	all_tab.pressed.emit()
	await _wait(2)
	check(_cards(win).size() == 4, "workbench: возврат на вкладку «Все рецепты»")
	await _close_station(win)
	check(not win.is_open(), "window: окно закрылось кнопкой «Закрыть»")
	check(not get_tree().paused, "window: пауза снята после закрытия")
	check(not main._any_window_open(), "window: _any_window_open после закрытия — false")

	# ---------- Алхимический стол ----------
	Inventory.add_item("herb", 2)
	Inventory.add_item("berry", 1)
	main._open_station_window("home_alchemy")
	await _wait(3)
	check(String(win.get("_title_label").text) == "Алхимический стол Антонио", "alchemy: заголовок «Алхимический стол Антонио»")
	var potion_card := _card_with_title(win, "Зелье лечения")
	check(potion_card != null, "alchemy: карточка «Зелье лечения» найдена")
	var potion_btn := _button_with_text(potion_card, "Сделать")
	check(potion_btn != null and not potion_btn.disabled, "alchemy: кнопка «Сделать» активна")
	potion_btn.pressed.emit()
	await _wait(3)
	check(Inventory.get_count("health_potion") == 1, "alchemy: зелье скрафчено (стало %d)" % Inventory.get_count("health_potion"))
	await _close_station(win)

	# ---------- Книга заклинаний ----------
	Events.spell_unlock_requested.emit("spark_bolt")
	Events.spell_unlock_requested.emit("seal_light")
	await _wait(2)
	check(Spells.unlocked_spells().has("spark_bolt"), "spellbook: «Искра Печати» открыта")
	main._open_station_window("spellbook")
	await _wait(3)
	check(String(win.get("_title_label").text) == "Книга заклинаний", "spellbook: заголовок «Книга заклинаний»")
	check(_cards(win).size() == 6, "spellbook: 6 карточек заклинаний, стало %d" % _cards(win).size())
	check(_label_with_text(win, "8 маны") != null, "spellbook: чип маны, а не цены в золоте")
	var locked_spell := _card_with_title(win, "Каменный оберег")
	check(locked_spell != null, "spellbook: карточка «Каменный оберег» найдена")
	var locked_spell_btn := _button_with_text(locked_spell, "Не изучено")
	check(locked_spell_btn != null and locked_spell_btn.disabled, "spellbook: неизученное заклинание неактивно")
	var spark_card := _card_with_title(win, "Искра Печати")
	var slot_btn := _button_with_text(spark_card, "В слот")
	check(slot_btn != null and not slot_btn.disabled, "spellbook: кнопка «В слот» активна")
	slot_btn.pressed.emit()
	await _wait(3)
	check(Spells.active_slots().has("spark_bolt"), "spellbook: заклинание встало в слот")
	spark_card = _card_with_title(win, "Искра Печати")
	check(_button_with_text(spark_card, "Убрать") != null, "spellbook: после слота карточка стала «Убрать»")
	check(_label_with_text(spark_card, "В слоте 1") != null, "spellbook: бейдж «В слоте 1»")
	var known_tab := _button_with_text(win, "Изученные")
	check(known_tab != null and String(known_tab.text).contains("(2)"), "spellbook: вкладка изученных показывает (2)")
	known_tab.pressed.emit()
	await _wait(2)
	check(_cards(win).size() == 2, "spellbook: вкладка изученных — 2 карточки, стало %d" % _cards(win).size())
	spark_card = _card_with_title(win, "Искра Печати")
	var remove_btn := _button_with_text(spark_card, "Убрать")
	remove_btn.pressed.emit()
	await _wait(3)
	check(not Spells.active_slots().has("spark_bolt"), "spellbook: заклинание убрано из слота")
	await _close_station(win)

	# ---------- Панель жителя: Том (услуги + рецепты) ----------
	Inventory.add_item("wood", 5)
	var gold_before := int(main.get("gold"))
	main._open_resident_window("tom")
	await _wait(3)
	check(String(win.get("_title_label").text).contains("Том"), "resident: заголовок панели Тома")
	check(_button_with_text(win, "Торговать") != null, "resident: услуга торговли на месте")
	check(_button_with_text(win, "Продать") != null, "resident: скупка дерева на месте")
	var sell_btn := _button_with_text(win, "Продать")
	sell_btn.pressed.emit()
	await _wait(3)
	check(Inventory.get_count("wood") == 0, "resident: скупка забрала дерево (стало %d)" % Inventory.get_count("wood"))
	# Цена скупки — get_buyback_price: mini(2, цена_магазина − 1) = 1 з./шт → 5 × 1 = 5.
	check(int(main.get("gold")) == gold_before + 5, "resident: скупка дала 5 золота (стало %d)" % int(main.get("gold")))
	check(_label_with_text(win, str(int(main.get("gold")))) != null, "resident: золотая пилюля обновилась после скупки")
	var recipes_tab := _button_with_text(win, "Рецепты")
	check(recipes_tab != null and bool(win.get("_tab_ready").visible), "resident: у Тома вкладка рецептов видима")
	recipes_tab.pressed.emit()
	await _wait(2)
	check(_cards(win).size() == 15, "resident: вкладка рецептов — 15 карточек верстака (4 базовых + 8 улучшений + 3 зелья), стало %d" % _cards(win).size())
	Inventory.add_item("wood", 2)
	Inventory.add_item("crawler_gland", 1)
	await _wait(1)
	# Карточки не перестраиваются сами от добавления в сумку — переключить вкладку.
	var services_tab := _button_with_text(win, "Услуги")
	services_tab.pressed.emit()
	await _wait(2)
	recipes_tab = _button_with_text(win, "Рецепты")
	recipes_tab.pressed.emit()
	await _wait(2)
	var torch2 := _card_with_title(win, "Смоляной факел")
	var torch2_btn := _button_with_text(torch2, "Сделать")
	check(torch2_btn != null and not torch2_btn.disabled, "resident: крафт у Тома активен при сырье")
	var resin_before := Inventory.get_count("torch_resin")
	torch2_btn.pressed.emit()
	await _wait(3)
	check(Inventory.get_count("torch_resin") == resin_before + 3, "resident: крафт у Тома дал 3 факела")
	await _close_station(win)

	# ---------- Панель жителя: Марта (без станции — вкладки рецептов нет) ----------
	main._open_resident_window("marta")
	await _wait(3)
	check(String(win.get("_title_label").text).contains("Марта"), "resident: заголовок панели Марты")
	check(not bool(win.get("_tab_ready").visible), "resident: у Марты вкладка рецептов скрыта")
	check(_button_with_text(win, "Торговать") != null, "resident: у Марты торговля на месте")
	await _close_station(win)

	# ---------- Торговля из панели жителя: окно станций остаётся под торговлей ----------
	main._open_resident_window("tom")
	await _wait(3)
	var trade_btn := _button_with_text(win, "Торговать")
	trade_btn.pressed.emit()
	await _wait(3)
	var trade_win = main.get("_trade_window")
	check(trade_win != null and bool(trade_win.visible), "resident-trade: окно торговли открылось")
	check(win.is_open(), "resident-trade: окно станций осталось открытым под торговлей")
	trade_win.close()
	await _wait(2)
	check(win.is_open(), "resident-trade: после закрытия торговли панель жителя на месте")
	await _close_station(win)

	# ---------- Заточка из панели Олега: панель HUD открывается, окно станций закрывается ----------
	main._open_resident_window("oleg")
	await _wait(3)
	var enchant_btn := _button_with_text(win, "Заточить")
	check(enchant_btn != null, "resident: у Олега кнопка «Заточить» на месте")
	enchant_btn.pressed.emit()
	await _wait(3)
	check(hud.is_panel_open(), "resident-enchant: панель заточки HUD открылась")
	check(not win.is_open(), "resident-enchant: окно станций закрылось (панель HUD под ним не видна)")
	check(not get_tree().paused or GamePause.top_window() == &"enchant", "resident-enchant: пауза держится панелью заточки")
	hud.close_panels()
	await _wait(2)
	check(not get_tree().paused, "resident-enchant: после закрытия заточки пауза снята")

	# ---------- Старые открыватели живы (пробы stage2/gui их используют) ----------
	main._open_home_station("home_workbench")
	await _wait(2)
	check(hud.is_panel_open(), "legacy: старый _open_home_station всё ещё открывает панель HUD")
	hud.close_panels()
	await _wait(1)
	check(not get_tree().paused, "final: пауза снята в конце пробы")
