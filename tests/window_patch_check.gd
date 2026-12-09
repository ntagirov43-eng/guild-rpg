extends Node
## Поведенческая проверка патчей окон (dialog_window2_patch + trade_window_patch, BRIEF v93d660).
## Запуск: godot --headless --path . res://tests/window_patch_check.tscn
## Проверяет: диалог — закрытие только сверху стека GamePause, callback ровно 1 раз,
## портрет-плейсхолдер с буквой; торговля — статы словами, панель подтверждения
## «Продать всё», дебаунс «назад» 250 мс, закрытие только сверху стека.

var _p := 0
var _f: Array[String] = []
var _dlg_done := 0
var _dlg_closed := 0
var _sell_all_count := 0
var _trade_closed := 0


func check(cond: bool, name: String) -> void:
	if cond:
		_p += 1
		print("PASS: ", name)
	else:
		_f.append(name)
		print("FAIL: ", name)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("RESULT: %d passed, %d failed" % [_p, _f.size()])
	if not _f.is_empty():
		print("FAILED: ", _f)
	get_tree().quit(1 if not _f.is_empty() else 0)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _cancel_event() -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = &"ui_cancel"
	ev.pressed = true
	return ev


func _run() -> void:
	GamePause.reset()
	await _wait(0.1)
	await _dialog_checks()
	GamePause.reset()
	await _trade_checks()
	GamePause.reset()


# ───────────────────────── ДИАЛОГ ─────────────────────────

func _dialog_checks() -> void:
	var d := DialogWindow2.new()
	add_child(d)
	await _wait(0.1)
	check(not d.is_active(), "dlg01: initially inactive")
	check(d._is_top_window(), "dlg02: empty stack counts as top")

	_dlg_done = 0
	_dlg_closed = 0
	d.closed.connect(func() -> void: _dlg_closed += 1)
	var tex := ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	d.show_dialogue([
		{"speaker": "Том", "text": "Привет."},
		{"speaker": "", "text": "Том кивает."},
		{"speaker": "Анна", "text": "Смотри.", "portrait": tex},
	], func() -> void: _dlg_done += 1)
	await _wait(0.1)
	check(d.is_active(), "dlg03: active after show_dialogue")
	check(GamePause.top_window() == &"dialog", "dlg04: dialog pushed on GamePause stack")
	check(d._name_label.text == "Том", "dlg05: speaker name shown")
	check(d._plate.visible, "dlg06: name plate visible")
	check(d._portrait_frame.visible, "dlg07: portrait placeholder frame visible without texture")
	check(d._portrait_letter.text == "Т", "dlg08: placeholder letter = first letter of name")
	check(d._typing, "dlg09: typing in progress")
	await _wait(0.6)
	check(not d._typing, "dlg10: typing finished")
	d._tap()
	await _wait(0.25)
	check(not d._plate.visible, "dlg11: no plate for empty speaker")
	check(not d._portrait_frame.visible, "dlg12: no placeholder without speaker")
	await _wait(0.6)
	d._tap()
	await _wait(0.25)
	check(d._portrait_rect.texture == tex, "dlg13: real portrait texture shown")
	check(d._portrait_letter.text == "", "dlg14: placeholder letter hidden with real portrait")
	await _wait(0.6)
	d._tap()
	await _wait(0.1)
	check(not d.is_active(), "dlg15: finished after last line")
	check(_dlg_done == 1, "dlg16: on_done called exactly once")
	check(_dlg_closed == 1, "dlg17: closed signal emitted once")
	check(GamePause.top_window() == &"", "dlg18: dialog popped from stack")

	# «Назад» не закрывает, пока поверх другое окно
	_dlg_done = 0
	d.show_dialogue([{"speaker": "Олег", "text": "Стой."}], func() -> void: _dlg_done += 1)
	await _wait(0.3)
	GamePause.push_window(&"fake", self)
	d._input(_cancel_event())
	check(d.is_active(), "dlg19: ui_cancel ignored while not top window")
	GamePause.window_close_requested.emit(&"other")
	check(d.is_active(), "dlg20: close request for other window ignored")
	GamePause.pop_window(&"fake")
	d._input(_cancel_event())
	await _wait(0.05)
	check(not d.is_active() and _dlg_done == 1, "dlg21: ui_cancel closes when top, callback once")

	# GamePause просит закрыть верхнее окно
	_dlg_done = 0
	d.show_dialogue([{"speaker": "Борис", "text": "Пост."}], func() -> void: _dlg_done += 1)
	await _wait(0.3)
	GamePause.window_close_requested.emit(&"dialog")
	await _wait(0.05)
	check(not d.is_active() and _dlg_done == 1, "dlg22: window_close_requested(dialog) closes, callback once")

	# close() дважды — callback всё равно один раз; пустые строки — callback сразу
	_dlg_done = 0
	d.show_dialogue([{"speaker": "Марта", "text": "Заходи."}], func() -> void: _dlg_done += 1)
	await _wait(0.3)
	d.close()
	d.close()
	check(_dlg_done == 1, "dlg23: double close() -> callback once")
	_dlg_done = 0
	d.show_dialogue([], func() -> void: _dlg_done += 1)
	check(_dlg_done == 1 and not d.is_active(), "dlg24: empty lines -> callback immediately")

	# Удаление узла посреди диалога — callback один раз (deferred)
	_dlg_done = 0
	var d2 := DialogWindow2.new()
	add_child(d2)
	await _wait(0.1)
	d2.show_dialogue([{"speaker": "Том", "text": "Эй."}], func() -> void: _dlg_done += 1)
	await _wait(0.3)
	remove_child(d2)
	await _wait(0.2)
	check(_dlg_done == 1, "dlg25: removal mid-dialogue -> callback once")
	d2.free()
	d.queue_free()
	await _wait(0.1)


# ───────────────────────── ТОРГОВЛЯ ─────────────────────────

func _trade_items() -> Array:
	return [
		{"id": "sword", "name": "Меч", "price": 100, "stats": {"damage": 3}, "owned": 0},
		{"id": "wood", "name": "Дерево", "price": 4, "owned": 5},
		{"id": "gem", "name": "Самоцвет", "price": 40, "owned": 3, "equipped": true},
		{"id": "relic", "name": "Реликвия", "price": 10, "owned": 2, "quest": true},
	]


func _find_label(root: Node, text: String) -> Label:
	if root is Label and (root as Label).text == text:
		return root
	for c in root.get_children():
		var r := _find_label(c, text)
		if r != null:
			return r
	return null


func _find_button(root: Node, text: String) -> Button:
	if root is Button and (root as Button).text == text:
		return root
	for c in root.get_children():
		var r := _find_button(c, text)
		if r != null:
			return r
	return null


func _trade_checks() -> void:
	# --- статы словами (static) ---
	check(TradeWindow._stats_text({"stats": {"damage": 3}}) == "Урон +3", "trd01: damage -> Урон +3")
	check(TradeWindow._stats_text({"stats": {"tool_tier": 2}}) == "Уровень инструмента 2", "trd02: tool_tier without plus")
	check(TradeWindow._stats_text({"stats": {"lifesteal_pct": 8}}) == "Вампиризм +8%", "trd03: lifesteal_pct with %")
	check(TradeWindow._stats_text({"stats": {"attack_speed_pct": 15}}) == "Скорость атаки +15%", "trd04: attack_speed_pct with %")
	check(TradeWindow._stats_text({"stats": {"attack_speed_pct": 15, "damage": 1}}) == "Урон +1 · Скорость атаки +15%", "trd05: fixed label order")
	check(TradeWindow._stats_text({"stats": {"mystery_stat": 5}}) == "", "trd06: raw id key hidden")
	check(TradeWindow._stats_text({"stats": {"Урон": 4}}) == "Урон +4", "trd07: pre-labeled key shown")
	check(TradeWindow._stats_text({"stats": "Готовая строка"}) == "Готовая строка", "trd08: string stats passthrough")
	check(TradeWindow._stats_text({}) == "", "trd09: no stats -> empty")
	check(TradeWindow._stats_text({"stats": {"defense": 2}}) == "Защита +2", "trd10: defense label")
	check(TradeWindow._stats_text({"stats": {"hp": 10}}) == "Здоровье +10", "trd11: hp label")
	check(TradeWindow._stats_text({"stats": {"yield_bonus": 1}}) == "Бонус к добыче +1", "trd12: yield_bonus label")
	check(TradeWindow._stats_text({"stats": {"damage": 2.5}}) == "Урон +2.5", "trd13: float stat")
	check(TradeWindow._stats_text({"stats": {"damage": -1}}) == "Урон -1", "trd14: negative stat")
	# --- цены и продаваемое (static) ---
	check(TradeWindow.sell_price({"price": 100}) == 50, "trd15: sell_price 50%")
	check(TradeWindow.sell_price({"price": 3}) == 1, "trd16: sell_price min 1")
	check(TradeWindow.sell_price({"price": 0}) == 0, "trd17: sell_price 0")
	check(TradeWindow.sellable_count({"owned": 5}) == 5, "trd18: sellable plain")
	check(TradeWindow.sellable_count({"owned": 2, "quest": true}) == 0, "trd19: quest not sellable")
	check(TradeWindow.sellable_count({"owned": 1, "equipped": true}) == 0, "trd20: equipped copy kept")
	check(TradeWindow.sellable_count({"owned": 3, "equipped": true}) == 2, "trd21: spare copies sellable")

	# --- окно ---
	var w := TradeWindow.new()
	add_child(w)
	await _wait(0.1)
	_sell_all_count = 0
	_trade_closed = 0
	w.sell_all_requested.connect(func() -> void: _sell_all_count += 1)
	w.closed.connect(func() -> void: _trade_closed += 1)
	w.setup(_trade_items(), 200, 0, "Торговец Марта")
	await _wait(0.2)
	check(w.visible, "trd22: window visible after setup")
	check(GamePause.top_window() == &"trade", "trd23: trade pushed on stack")
	check(not w._footer.visible, "trd24: footer hidden on buy tab")
	check(_find_label(w, "Урон +3") != null, "trd25: card shows stats as words")
	w._select_tab(1)
	await _wait(0.1)
	check(w._footer.visible, "trd26: footer visible on sell tab")
	check(w._sell_all_total() == 50, "trd27: sell-all total = 50")
	check(not w._sell_all_btn.disabled, "trd28: sell-all button enabled")
	check(w._sell_all_btn.text == "Продать всё лишнее  (+50)", "trd29: sell-all button text")

	# Панель подтверждения
	w._on_sell_all_pressed()
	await _wait(0.05)
	check(w._confirm.visible, "trd30: confirm panel opens instead of instant sell")
	check(_sell_all_count == 0, "trd31: no sell signal before confirm")
	check(w._confirm_info.text == "Видов: 2  ·  Всего: 7 шт.", "trd32: confirm panel counts")
	check(w._confirm_gain.text == "+50", "trd33: confirm panel gain")
	w._on_confirm_no()
	check(not w._confirm.visible and _sell_all_count == 0, "trd34: cancel hides panel, no signal")
	w._on_sell_all_pressed()
	w._on_confirm_yes()
	check(_sell_all_count == 1, "trd35: confirm yes emits sell_all once")
	check(not w._confirm.visible, "trd36: panel hidden after yes")
	w._on_confirm_yes()
	check(_sell_all_count == 1, "trd37: second yes without re-arm does nothing")

	# «Назад»: панель -> окно; дебаунс 250 мс не даёт закрыть оба одним жестом
	w._on_sell_all_pressed()
	w._last_back_ms = -100000
	w._on_back()
	check(w.visible and not w._confirm.visible, "trd38: back closes panel first, window stays")
	w._on_back()
	check(w.visible, "trd39: immediate second back swallowed by debounce")
	w._last_back_ms = -100000
	w._on_back()
	await _wait(0.05)
	check(not w.visible and _trade_closed == 1, "trd40: back after debounce closes window")
	check(GamePause.top_window() == &"", "trd41: trade popped from stack")

	# Не сверху стека — «назад» игнорируется
	w.setup(_trade_items(), 200, 0, "Торговец Марта")
	await _wait(0.2)
	GamePause.push_window(&"fake", self)
	w._input(_cancel_event())
	check(w.visible, "trd42: ui_cancel ignored while not top")
	w._last_back_ms = -100000
	w.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	check(w.visible, "trd43: go-back notification ignored while not top")
	GamePause.window_close_requested.emit(&"other")
	check(w.visible, "trd44: close request for other window ignored")
	GamePause.pop_window(&"fake")
	w._last_back_ms = -100000
	GamePause.window_close_requested.emit(&"trade")
	await _wait(0.05)
	check(not w.visible, "trd45: close request for trade closes window")

	# close() гасит панель подтверждения
	w.setup(_trade_items(), 200, 0, "Торговец Марта")
	await _wait(0.2)
	w._select_tab(1)
	w._on_sell_all_pressed()
	check(w._confirm.visible, "trd46: panel armed before close")
	w.close()
	check(not w._confirm.visible and not w.visible, "trd47: close() hides confirm panel")
	w.queue_free()
	await _wait(0.1)
