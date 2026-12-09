extends Node
## Проба «гонка HTTP / баланс паузы / ошибки LLM» (хук удара, Задача Б):
## (a) поздний ответ/ошибка LLM после закрытия окна чата — без краша;
## (b) баланс GamePause при открытии/закрытии чата и кнопка «Назад» Android;
## (c) матрица ошибок LLM (пустой ключ, таймаут, 429/500, битый JSON, 401/404)
##      + повторная отправка после ошибки (кнопка «Отправить» не зависает);
## (d) хук удара из try_attack(): try_attack рядом с девой без монстров
##      эмитит maiden_hit_requested, доверие −1, обида на день.
## Сети НЕТ: ответы симулируются прямым вызовом _on_request_completed,
## реальный HTTPRequest настроен на закрытый порт 127.0.0.1:9 и его поздние
## завершения — no-op (callback уже потреблён симуляцией).
## Тестовый ключ — ТОЛЬКО "test-key-123".
## Тестовые ai_memory.json / ai_llm_config.json удаляются в начале и в конце.
## Запуск: godot --headless --path . res://tests/maidens_llm_race_probe.tscn

const TEST_KEY: String = "test-key-123"
const TEST_MODEL: String = "test-model"
const TEST_URL: String = "http://127.0.0.1:9"
const MEMORY_PATH: String = "user://ai_memory.json"
const LLM_CONFIG_PATH: String = "user://ai_llm_config.json"

var _passes := 0
var _failures: Array[String] = []
var _cb_result: Dictionary = {}
var _hit_maiden_id: String = ""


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


func _protect(main: Node) -> void:
	main.set_player_hp(int(main.get("player_max_hp")))
	var player: Node = main.get("player") as Node
	if player != null:
		var combat: Variant = player.get("_combat")
		if combat != null and combat.has_method("grant_invuln"):
			combat.grant_invuln(300.0)


func _delete_test_files() -> void:
	if FileAccess.file_exists(MEMORY_PATH):
		DirAccess.remove_absolute(MEMORY_PATH)
	if FileAccess.file_exists(LLM_CONFIG_PATH):
		DirAccess.remove_absolute(LLM_CONFIG_PATH)


func _finish_dialogue(dlg2: Node) -> bool:
	var guard := 0
	while dlg2 != null and dlg2.is_active() and guard < 80:
		guard += 1
		if bool(dlg2.get("_typing")):
			dlg2.call("_complete_line")
		else:
			dlg2.call("_next_line")
		await _wait(1)
	return dlg2 == null or not dlg2.is_active()


func _on_llm_test_reply(res: Dictionary) -> void:
	_cb_result = res


func _on_test_hit(maiden_id: String, _from_pos: Vector2) -> void:
	_hit_maiden_id = maiden_id


func _chat_has(mem, maiden_id: String, needle: String) -> bool:
	# mem — MaidenMemory (RefCounted, НЕ Node): типизировать как Node нельзя.
	for e_var: Variant in (mem.call("get_chat", maiden_id) as Array):
		if String((e_var as Dictionary).get("text", "")).contains(needle):
			return true
	return false


func _success_body(text: String) -> PackedByteArray:
	var inner: String = JSON.stringify({
		"text": text, "mood": "happy", "action": "stay",
		"waypoint": 0, "suggestion": null,
	})
	var outer: String = JSON.stringify({"choices": [{"message": {"content": inner}}]})
	return outer.to_utf8_buffer()


func _run() -> void:
	TimeSystem.frozen = true
	_delete_test_files()
	check(not FileAccess.file_exists(MEMORY_PATH) and not FileAccess.file_exists(LLM_CONFIG_PATH),
		"race setup: тестовые ai_memory.json / ai_llm_config.json удалены перед стартом")

	var main = _spawn_main()
	await _wait(5)
	main.start_new_game()
	await _wait_sec(0.5)
	TimeSystem.load_data({"day": 1, "hour": 10, "minute": 0})
	main.load_zone("forest_2", Vector2i(2, 35))
	await _wait_sec(0.8)
	_protect(main)

	var maidens: Node = main.get("forest_maidens") as Node
	check(maidens != null, "race setup: узел forest_maidens создан в main._ready")
	if maidens == null:
		_delete_test_files()
		return
	var llm: Node = maidens.get("_llm") as Node
	var mem = maidens.get("_memory")
	var ai = maidens.get("_ai")
	var win: Node = maidens.get("_chat_window") as Node
	var hud: Node = main.get("hud") as Node
	var dlg2: Node = hud.get("_dlg2") as Node if hud != null else null
	check(llm != null and mem != null and ai != null, "race setup: _llm/_memory/_ai созданы")
	check(win != null and win is MaidenChatWindow, "race setup: _chat_window — MaidenChatWindow")
	if llm == null or mem == null or win == null:
		_delete_test_files()
		return
	var input_edit: LineEdit = win.get("_input_edit") as LineEdit
	var status_lbl: Label = win.get("_status_lbl") as Label
	var send_btn: Button = win.get("_send_btn") as Button
	var history_box: VBoxContainer = win.get("_history_box") as VBoxContainer
	check(input_edit != null and status_lbl != null and send_btn != null and history_box != null,
		"race setup: у окна есть поле ввода, статус, кнопка и история")
	llm.call("save_config", TEST_KEY, TEST_URL, TEST_MODEL, true)
	check(bool(llm.call("is_available")), "race setup: тестовый конфиг (127.0.0.1:9) — is_available() == true")

	# ---------- (a) Гонка: поздняя ОШИБКА после закрытия окна ----------
	maidens.call("_open_chat_window", main, "sylvia")
	await _wait(3)
	check(bool(win.call("is_chat_open")), "race err: окно открылось перед отправкой")
	input_edit.text = "Привет!"
	win.call("_submit_input")
	# Тот же кадр, без await: запрос ушёл (_busy == true), окно сразу закрыто.
	check(bool(llm.get("_busy")), "race err: после отправки _busy == true (запрос в полёте)")
	win.call("close")
	check(not bool(win.call("is_chat_open")), "race err: окно закрылось сразу после отправки")
	# Поздний ответ сервера (таймаут) — симуляция, сети нет.
	llm.call("_on_request_completed", HTTPRequest.RESULT_TIMEOUT, 0, PackedStringArray(), PackedByteArray())
	check(not bool(llm.get("_busy")), "race err: после поздней ошибки _busy == false")
	check(is_instance_valid(win), "race err: узел окна валиден после поздней ошибки")
	check(not bool(win.call("is_chat_open")), "race err: окно осталось закрытым после поздней ошибки")
	check(not bool(win.get("_sending")), "race err: _sending == false после закрытия окна")
	check(_chat_has(mem, "sylvia", "Привет!"),
		"race err: реплика игрока записалась в память до закрытия окна")
	# Дать время реальному HTTPRequest (127.0.0.1:9) завершить отказ: его
	# _finish_pending с уже пустым callback — no-op, состояние не меняется.
	await _wait(10)
	check(not bool(llm.get("_busy")), "race err: после реального отказа HTTP _busy всё ещё false")
	check(not bool(win.call("is_chat_open")), "race err: окно всё ещё закрыто после реального отказа HTTP")
	check(is_instance_valid(win), "race err: узел окна валиден после реального отказа HTTP")

	# ---------- (a2) Гонка: поздний УСПЕХ после закрытия окна ----------
	maidens.call("_open_chat_window", main, "sylvia")
	await _wait(3)
	check(bool(win.call("is_chat_open")), "race ok: окно открылось перед второй отправкой")
	input_edit.text = "Ещё привет!"
	win.call("_submit_input")
	check(bool(llm.get("_busy")), "race ok: после отправки _busy == true")
	var hist_before: int = history_box.get_child_count()
	win.call("close")
	llm.call("_on_request_completed", HTTPRequest.RESULT_SUCCESS, 200,
		PackedStringArray(), _success_body("Привет, путник!"))
	check(not bool(llm.get("_busy")), "race ok: после позднего успеха _busy == false")
	check(is_instance_valid(win), "race ok: узел окна валиден после позднего успеха")
	check(not bool(win.call("is_chat_open")), "race ok: окно осталось закрытым после позднего успеха")
	check(_chat_has(mem, "sylvia", "Привет, путник!"),
		"race ok: поздний успех записал реплику девы в память")
	check(history_box.get_child_count() == hist_before,
		"race ok: в закрытое окно реплика НЕ добавлена (детей истории %d, было %d)"
		% [history_box.get_child_count(), hist_before])
	await _wait(10)
	check(not bool(llm.get("_busy")), "race ok: после реального отказа HTTP _busy всё ещё false")
	check(not bool(win.call("is_chat_open")), "race ok: окно всё ещё закрыто после реального отказа HTTP")

	# ---------- (b) Баланс паузы: открыть/закрыть/открыть снова ----------
	# Нюанс потока: закрытие чата вызывает on_closed -> _open_maiden_panel,
	# поэтому после win.close() в стеке появляется панель NPC ("npc") — это
	# штатный поток игры, а не утечка паузы. Для проверки баланса стека
	# после каждого закрытия чата закрываем и панели HUD.
	if bool(win.call("is_chat_open")):
		win.call("close")
	hud.call("close_panels", true)
	await _wait(3)
	check(GamePause.open_windows().is_empty() and not get_tree().paused,
		"pause: перед тестом стек окон пуст, паузы нет")
	maidens.call("_open_chat_window", main, "sylvia")
	await _wait(3)
	check(bool(win.call("is_chat_open")), "pause: окно открылось (1)")
	check(GamePause.is_blocked() and String(GamePause.top_window()) == "maiden_chat",
		"pause: чат наверху стека GamePause (top=%s)" % String(GamePause.top_window()))
	check(get_tree().paused, "pause: дерево на паузе, пока чат открыт")
	win.call("close")
	hud.call("close_panels", true)
	await _wait(3)
	check(GamePause.open_windows().is_empty() and not get_tree().paused,
		"pause: после закрытия чата и панели стек пуст, паузы нет")
	maidens.call("_open_chat_window", main, "sylvia")
	await _wait(3)
	win.call("close")
	hud.call("close_panels", true)
	await _wait(2)
	maidens.call("_open_chat_window", main, "sylvia")
	await _wait(3)
	win.call("close")
	hud.call("close_panels", true)
	await _wait(3)
	check(GamePause.open_windows().is_empty() and not get_tree().paused,
		"pause: открыть/закрыть/открыть/закрыть — стек пуст, паузы нет (счётчик в 0)")

	# ---------- (b2) Кнопка «Назад» Android ----------
	# KNOWN BUG (зафиксирован, не чинится молча): back_closes_top_window
	# по умолчанию false, и никто не ставит его в true. «Назад» при открытом
	# чате НЕ шлёт window_close_requested. Хуже того, порядок доставки
	# NOTIFICATION_WM_GO_BACK_REQUEST такой, что GamePause получает его
	# раньше окна чата и открывает пауза-меню ПОВЕРХ чата — а обработчик
	# самого окна после этого видит top == pause_menu и не закрывается.
	# Проверка ниже фиксирует текущее поведение как есть; когда баг починят,
	# её надо инвертировать: после «Назад» чат закрыт, стек пуст, меню нет.
	check(not bool(GamePause.get("back_closes_top_window")),
		"back: back_closes_top_window == false (известное состояние флага)")
	maidens.call("_open_chat_window", main, "sylvia")
	await _wait(3)
	check(bool(win.call("is_chat_open")), "back: окно открылось перед «Назад»")
	check(GamePause.open_windows() == [&"maiden_chat"],
		"back: перед «Назад» в стеке только чат (стек=%s)" % str(GamePause.open_windows()))
	get_tree().root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(3)
	check(bool(win.call("is_chat_open")),
		"back known-bug: после «Назад» чат НЕ закрылся (стек=%s)" % str(GamePause.open_windows()))
	check(GamePause.is_menu_open(),
		"back known-bug: после «Назад» открылось пауза-меню поверх чата")
	# Уборка после известного бага: меню -> чат -> панель NPC.
	GamePause.close_menu()
	await _wait(2)
	win.call("close")
	hud.call("close_panels", true)
	await _wait(3)
	check(GamePause.open_windows().is_empty() and not get_tree().paused,
		"back: после уборки (меню, чат, панель) стек пуст, паузы нет")

	# ---------- (c) Матрица ошибок LLM: прямой _on_request_completed ----------
	var cases: Array = [
		[HTTPRequest.RESULT_TIMEOUT, 0, PackedByteArray(), "timeout", "таймаут"],
		[HTTPRequest.RESULT_SUCCESS, 429, PackedByteArray(), "http_429", "429"],
		[HTTPRequest.RESULT_SUCCESS, 500, PackedByteArray(), "http_500", "500"],
		[HTTPRequest.RESULT_SUCCESS, 200, "not json at all".to_utf8_buffer(), "bad_json", "не распознан"],
		[HTTPRequest.RESULT_SUCCESS, 401, PackedByteArray(), "bad_key", "401"],
		[HTTPRequest.RESULT_SUCCESS, 404, PackedByteArray(), "bad_model", "404"],
	]
	for c_var: Variant in cases:
		var c: Array = c_var
		_cb_result = {}
		llm.call("request_reply", main, "sylvia", mem, ai, 0, false,
			Callable(self, "_on_llm_test_reply"), "тест", false)
		check(bool(llm.get("_busy")), "llm err %s: запрос принят (_busy == true)" % String(c[3]))
		llm.call("_on_request_completed", int(c[0]), int(c[1]), PackedStringArray(), c[2])
		check(not bool(_cb_result.get("ok", true)) and String(_cb_result.get("reason", "")) == String(c[3]),
			"llm err %s: callback {ok:false, reason:%s} (стало %s)" % [String(c[3]), String(c[3]), str(_cb_result)])
		check(not bool(llm.get("_busy")), "llm err %s: после ошибки _busy == false" % String(c[3]))
		check(bool(llm.call("is_available")), "llm err %s: после ошибки is_available() == true (можно слать снова)" % String(c[3]))
		var fmt: String = MaidenLLM.format_error(String(c[3]), int(_cb_result.get("code", 0)))
		check(fmt.contains(String(c[4])),
			"llm err %s: format_error содержит «%s» (стало «%s»)" % [String(c[3]), String(c[4]), fmt])
		await _wait(2)

	# Пустой ключ: отказ локально, без сети.
	llm.call("save_config", "", TEST_URL, TEST_MODEL, true)
	_cb_result = {}
	llm.call("request_reply", main, "sylvia", mem, ai, 0, false,
		Callable(self, "_on_llm_test_reply"), "тест", false)
	check(not bool(_cb_result.get("ok", true)) and String(_cb_result.get("reason", "")) == "no_key",
		"llm err no_key: пустой ключ — {ok:false, reason:no_key} без сети (стало %s)" % str(_cb_result))
	check(not bool(llm.get("_busy")), "llm err no_key: после отказа _busy == false")
	llm.call("save_config", TEST_KEY, TEST_URL, TEST_MODEL, true)

	# Повторная отправка после ошибки: окно открыто, ошибка в окне, снова слать.
	maidens.call("_open_chat_window", main, "sylvia")
	await _wait(3)
	input_edit.text = "после ошибки"
	win.call("_submit_input")
	check(bool(llm.get("_busy")), "llm resend: после ошибки отправка снова ушла (_busy == true)")
	llm.call("_on_request_completed", HTTPRequest.RESULT_SUCCESS, 200,
		PackedStringArray(), _success_body("Я снова здесь!"))
	await _wait(2)
	check(not bool(win.get("_sending")), "llm resend: после успеха _sending == false")
	check(_chat_has(mem, "sylvia", "Я снова здесь!"),
		"llm resend: ответ после ошибки добавился в чат")
	input_edit.text = "ещё одно"
	win.call("_update_send_state")
	check(not send_btn.disabled,
		"llm resend: кнопка «Отправить» снова активна (не зависла)")
	# show_error напрямую: статус с кодом, _sending сброшен.
	win.call("show_error", "код 429: слишком много запросов")
	check(String(status_lbl.text).contains("429"),
		"llm resend: show_error показал код в статусе («%s»)" % String(status_lbl.text))
	check(not bool(win.get("_sending")), "llm resend: после show_error _sending == false")
	win.call("close")
	await _wait(3)

	# ---------- (d) Хук удара: try_attack рядом с девой, без монстров ----------
	Events.maiden_hit_requested.connect(_on_test_hit)
	var player: Node = main.get("player") as Node
	check(player != null, "hook setup: игрок есть в main")
	var body: Node = get_tree().get_first_node_in_group("forest_maidens") as Node
	check(body != null, "hook setup: тело девы есть в группе forest_maidens")
	if player != null and body != null:
		check(String(body.get_meta("maiden_id", "")) == "sylvia",
			"hook setup: ближайшая дева в forest_2 — sylvia (мета maiden_id)")
		var trust_before: int = maidens.call("get_trust", "sylvia")
		_hit_maiden_id = ""
		player.set("global_position", (body as Node2D).global_position + Vector2(40, 0))
		player.set("_attack_cooldown", 0.0)
		await _wait(2)
		var hit_ok: bool = bool(player.call("try_attack"))
		check(hit_ok, "hook: try_attack рядом с девой вернул true")
		check(_hit_maiden_id == "sylvia",
			"hook: maiden_hit_requested эмитнут с sylvia (стало «%s»)" % _hit_maiden_id)
		var trust_after: int = maidens.call("get_trust", "sylvia")
		check(trust_after == maxi(0, trust_before - 1),
			"hook: доверие −1 после удара (было %d, стало %d)" % [trust_before, trust_after])
		check(int(mem.call("get_offended_day", "sylvia")) == TimeSystem.get_day(),
			"hook: offended_day == сегодня после удара")
		check(dlg2.is_active(), "hook: после удара открылся диалог-обида")
		check(await _finish_dialogue(dlg2), "hook: диалог-обида докрутился до конца")
		# Далеко от девы: удара по ней нет, try_attack — промах.
		player.set("global_position", Vector2(2 * 32 + 16, 35 * 32 + 16))
		player.set("_attack_cooldown", 0.0)
		await _wait(2)
		_hit_maiden_id = ""
		var far_ok: bool = bool(player.call("try_attack"))
		check(not far_ok, "hook: вдалеке от девы try_attack вернул false (промах)")
		check(_hit_maiden_id == "", "hook: вдалеке от девы сигнал не эмитнут")
	Events.maiden_hit_requested.disconnect(_on_test_hit)

	# ---------- уборка ----------
	if bool(win.call("is_chat_open")):
		win.call("close")
	hud.call("close_panels", true)
	await _wait(2)
	_delete_test_files()
	check(not FileAccess.file_exists(MEMORY_PATH) and not FileAccess.file_exists(LLM_CONFIG_PATH),
		"race cleanup: тестовые ai_memory.json / ai_llm_config.json удалены в конце пробы")
