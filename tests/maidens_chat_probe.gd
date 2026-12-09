extends Node
## Проба пакета «чат с девами» (фаза 5), часть 1 — свободный чат и ошибки ИИ:
## кнопка «Свободный чат», фокус поля ввода, сохранение текста при обновлении
## истории, record_chat/get_chat (лимит 30, обрезка 260, старый ai_memory.json
## без ключа chat), get_unavailable_reason / format_error, тост ошибки,
## предложения ИИ (accept/decline + сигналы), офлайн-темы без ИИ.
## LLM-вызовы в сеть НЕ делаются: проверяется только локальная логика,
## сигналы и тексты ошибок. Тестовый ключ — ТОЛЬКО "test-key-123".
## Тестовые ai_memory.json / ai_llm_config.json удаляются в начале и в конце.
## Запуск: godot --headless --path . res://tests/maidens_chat_probe.tscn

const TEST_KEY: String = "test-key-123"
const TEST_MODEL: String = "test-model"
const TEST_URL: String = "https://api.freepay.space/v1"
const MEMORY_PATH: String = "user://ai_memory.json"
const LLM_CONFIG_PATH: String = "user://ai_llm_config.json"

var _passes := 0
var _failures: Array[String] = []
var _got_accepted: bool = false
var _got_declined: bool = false
var _cb_result: Dictionary = {}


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


func _find_action(actions: Array, needle: String) -> Dictionary:
	for a_var: Variant in actions:
		var a: Dictionary = a_var
		if String(a.get("label", "")).contains(needle):
			return a
	return {}


func _button_with_text(root: Node, needle: String) -> Button:
	if root is Button and String((root as Button).text).contains(needle):
		return root as Button
	for c in root.get_children():
		var found := _button_with_text(c, needle)
		if found != null:
			return found
	return null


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


func _on_test_accepted(_maiden_id: String, _kind: String, _text: String) -> void:
	_got_accepted = true


func _on_test_declined(_maiden_id: String, _kind: String) -> void:
	_got_declined = true


func _on_llm_test_reply(res: Dictionary) -> void:
	_cb_result = res


func _run() -> void:
	TimeSystem.frozen = true
	_delete_test_files()
	check(not FileAccess.file_exists(MEMORY_PATH) and not FileAccess.file_exists(LLM_CONFIG_PATH),
		"chat setup: тестовые ai_memory.json / ai_llm_config.json удалены перед стартом")

	var main = _spawn_main()
	await _wait(5)
	main.start_new_game()
	await _wait_sec(0.5)
	TimeSystem.load_data({"day": 1, "hour": 10, "minute": 0})
	main.load_zone("forest_2", Vector2i(2, 35))
	await _wait_sec(0.8)
	_protect(main)

	var maidens: Node = main.get("forest_maidens") as Node
	check(maidens != null, "chat setup: узел forest_maidens создан в main._ready")
	if maidens == null:
		_delete_test_files()
		return
	var llm: Node = maidens.get("_llm") as Node
	var mem = maidens.get("_memory")
	var ai = maidens.get("_ai")
	var win: Node = maidens.get("_chat_window") as Node
	var hud: Node = main.get("hud") as Node
	var dlg2: Node = hud.get("_dlg2") as Node if hud != null else null
	check(llm != null and mem != null and ai != null, "chat setup: _llm/_memory/_ai созданы")
	check(win != null and win is MaidenChatWindow, "chat setup: _chat_window — MaidenChatWindow")
	if llm == null or mem == null or win == null:
		_delete_test_files()
		return
	var input_edit: LineEdit = win.get("_input_edit") as LineEdit
	var status_lbl: Label = win.get("_status_lbl") as Label
	var sugg_panel: PanelContainer = win.get("_sugg_panel") as PanelContainer
	var sugg_lbl: Label = win.get("_sugg_lbl") as Label
	var title_lbl: Label = win.get("_title_lbl") as Label
	check(input_edit != null and status_lbl != null and sugg_panel != null,
		"chat setup: у окна есть поле ввода, статус и панель совета")

	# ---------- 1. get_unavailable_reason: матрица состояний ----------
	# Без конфига: выключен -> "disabled".
	check(String(llm.call("get_unavailable_reason")) == "disabled",
		"llm reason: без конфига — disabled (стало «%s»)" % String(llm.call("get_unavailable_reason")))
	check(not bool(llm.call("is_available")), "llm reason: без конфига is_available() == false")
	# Включён, но без ключа -> "no_key".
	llm.call("save_config", "", TEST_URL, TEST_MODEL, true)
	check(String(llm.call("get_unavailable_reason")) == "no_key",
		"llm reason: включён без ключа — no_key (стало «%s»)" % String(llm.call("get_unavailable_reason")))
	# Ключ есть, нет URL -> "no_url".
	llm.call("save_config", TEST_KEY, "", TEST_MODEL, true)
	check(String(llm.call("get_unavailable_reason")) == "no_url",
		"llm reason: без URL — no_url (стало «%s»)" % String(llm.call("get_unavailable_reason")))
	# Ключ и URL есть, нет модели -> "no_model".
	llm.call("save_config", TEST_KEY, TEST_URL, "", true)
	check(String(llm.call("get_unavailable_reason")) == "no_model",
		"llm reason: без модели — no_model (стало «%s»)" % String(llm.call("get_unavailable_reason")))
	# Полный тестовый конфиг -> доступен (без единого запроса в сеть).
	llm.call("save_config", TEST_KEY, TEST_URL, TEST_MODEL, true)
	check(bool(llm.call("is_available")), "llm reason: полный тестовый конфиг — is_available() == true")
	check(String(llm.call("get_unavailable_reason")) == "unavailable",
		"llm reason: при полном конфиге причина — unavailable (не disabled/no_key/no_model)")
	# Снова выключен — для тестов окна и офлайна ниже.
	llm.call("save_config", TEST_KEY, TEST_URL, TEST_MODEL, false)
	check(String(llm.call("get_unavailable_reason")) == "disabled",
		"llm reason: тумблер выключен — disabled")

	# ---------- 2. format_error: коды HTTP в тексте ----------
	check(String(MaidenLLM.format_error("bad_model")).contains("404"),
		"llm format: bad_model содержит 404 («%s»)" % MaidenLLM.format_error("bad_model"))
	check(String(MaidenLLM.format_error("bad_key")).contains("401"),
		"llm format: bad_key содержит 401 («%s»)" % MaidenLLM.format_error("bad_key"))
	check(String(MaidenLLM.format_error("disabled")) == "живой ИИ выключен в настройках",
		"llm format: disabled — «живой ИИ выключен в настройках»")
	check(String(MaidenLLM.format_error("no_model")) == "модель не указана в настройках",
		"llm format: no_model — «модель не указана в настройках»")
	check(String(MaidenLLM.format_error("no_key")) == "ключ API не введён",
		"llm format: no_key — «ключ API не введён»")

	# ---------- 3. request_reply при недоступном ИИ: локальный отказ, без сети ----------
	_cb_result = {}
	llm.call("request_reply", main, "sylvia", mem, ai, 0, false, Callable(self, "_on_llm_test_reply"), "Привет", false)
	await _wait(2)
	check(not bool(_cb_result.get("ok", true)) and String(_cb_result.get("reason", "")) == "disabled",
		"llm request: при выключенном ИИ callback {ok:false, reason:disabled} без сети (стало %s)" % str(_cb_result))
	check(not bool(llm.get("_busy")), "llm request: после отказа _busy == false")

	# ---------- 4. кнопка «Свободный чат» открывает окно (ИИ выключен) ----------
	var acts: Array = maidens.call("_build_panel_actions", main, "sylvia")
	var chat_act: Dictionary = _find_action(acts, "Свободный чат")
	check(not chat_act.is_empty(), "chat open: кнопка «Свободный чат» есть в панели девы")
	check(not bool(chat_act.get("disabled", true)), "chat open: кнопка «Свободный чат» не disabled")
	(chat_act.get("action", Callable()) as Callable).call()
	await _wait(3)
	check(bool(win.call("is_chat_open")), "chat open: окно MaidenChatWindow открылось")
	check(title_lbl != null and String(title_lbl.text).contains("Сильвия"),
		"chat open: заголовок окна — про Сильвию («%s»)" % ("" if title_lbl == null else String(title_lbl.text)))
	check(status_lbl != null and String(status_lbl.text).contains("ИИ недоступен"),
		"chat open: при выключенном ИИ статус «ИИ недоступен…» («%s»)" % ("" if status_lbl == null else String(status_lbl.text)))
	check(input_edit != null and not input_edit.editable,
		"chat open: при выключенном ИИ поле ввода не редактируется")
	var send_btn: Button = win.get("_send_btn") as Button
	check(send_btn != null and send_btn.disabled,
		"chat open: при выключенном ИИ кнопка «Отправить» disabled")

	# ---------- 5. поле ввода НЕ очищается при обновлении истории ----------
	input_edit.text = "черновик сообщения"
	win.call("append_message", "maiden", "Тестовая реплика девы", "neutral")
	await _wait(2)
	check(String(input_edit.text) == "черновик сообщения",
		"chat input: текст в поле сохранился после append_message (стало «%s»)" % String(input_edit.text))
	win.call("append_message", "player", "Ещё одна реплика", "neutral")
	await _wait(2)
	check(String(input_edit.text) == "черновик сообщения",
		"chat input: текст в поле сохранился после второй реплики")

	# ---------- 6. _send_chat_message при выключенном ИИ: запись + ошибка в окне ----------
	mem.call("record_chat", "sylvia", "player", "маркер-до-отправки", 1)
	var chat_before: int = (mem.call("get_chat", "sylvia") as Array).size()
	maidens.call("_send_chat_message", main, "sylvia", "Привет, Сильвия!")
	await _wait(2)
	var chat_after: Array = mem.call("get_chat", "sylvia")
	check(chat_after.size() == chat_before + 1,
		"chat send: реплика игрока записалась в память (было %d, стало %d)" % [chat_before, chat_after.size()])
	check(String((chat_after[chat_after.size() - 1] as Dictionary).get("text", "")) == "Привет, Сильвия!",
		"chat send: последняя реплика — текст игрока")
	check(status_lbl != null and String(status_lbl.text).contains("ИИ не ответил"),
		"chat send: при выключенном ИИ в окне ошибка «ИИ не ответил…» («%s»)" % ("" if status_lbl == null else String(status_lbl.text)))
	check(status_lbl != null and String(status_lbl.text).contains("выключен"),
		"chat send: текст ошибки называет причину disabled («%s»)" % ("" if status_lbl == null else String(status_lbl.text)))
	win.call("close")
	await _wait(3)
	hud.call("close_panels", true)
	await _wait(2)

	# ---------- 7. record_chat/get_chat: лимит 30 и обрезка 260 ----------
	var mem2 := MaidenMemory.new()
	mem2.call("record_chat", "sylvia", "player", "один", 1)
	mem2.call("record_chat", "sylvia", "maiden", "два", 1)
	var two: Array = mem2.call("get_chat", "sylvia")
	check(two.size() == 2 and String((two[0] as Dictionary).get("role", "")) == "player"
		and String((two[1] as Dictionary).get("role", "")) == "maiden",
		"chat memory: record/get хранит реплики игрока и девы по порядку")
	for i in 35:
		mem2.call("record_chat", "sylvia", "player", "заполнение %d" % i, 1)
	var capped: Array = mem2.call("get_chat", "sylvia")
	check(capped.size() == 30, "chat memory: лимит 30 записей (стало %d)" % capped.size())
	check(String((capped[0] as Dictionary).get("text", "")) == "заполнение 5",
		"chat memory: при переполнении самые старые вытеснены (первая «%s»)" % String((capped[0] as Dictionary).get("text", "")))
	var long_text: String = "x".repeat(300)
	mem2.call("record_chat", "sylvia", "player", long_text, 1)
	var trimmed: Array = mem2.call("get_chat", "sylvia", 1)
	check(String((trimmed[0] as Dictionary).get("text", "")).length() == 260,
		"chat memory: реплика обрезана до 260 символов (стало %d)" % String((trimmed[0] as Dictionary).get("text", "")).length())

	# ---------- 8. старый ai_memory.json без ключа chat грузится ----------
	var legacy := {
		"player": {"name": "Антонио", "level": 2, "rank": "E", "story_step": "", "last_prayer_day": 0, "boss_kills": []},
		"maidens": {"sylvia": {"trust": 2, "met_day": 1, "last_talk_day": 1,
			"facts": [{"day": 1, "text": "старый факт без чата"}],
			"pending_suggestion": {}, "offended_day": 0, "last_mood": "happy",
			"gifts_received": {}, "shared_day": 0}},
	}
	var lf := FileAccess.open(MEMORY_PATH, FileAccess.WRITE)
	lf.store_string(JSON.stringify(legacy, "\t"))
	lf.close()
	var mem3 := MaidenMemory.new()
	mem3.call("load_memory")
	check((mem3.call("get_chat", "sylvia") as Array).is_empty(),
		"chat legacy: старый файл без ключа chat — get_chat пустой, без падения")
	check((mem3.call("get_facts", "sylvia") as Array).size() == 1,
		"chat legacy: факты из старого файла сохранились")
	check(int((mem3.call("get", "_data") as Dictionary)["maidens"]["sylvia"]["trust"]) == 2,
		"chat legacy: доверие 2 из старого файла прочитано")
	# Вернуть живой файл памяти дев (перезапись при следующем save_memory).
	mem.call("save_memory")

	# ---------- 9. чат + pending + offended переживают save/load памяти ----------
	mem.call("record_chat", "sylvia", "player", "маркер-сохранения-123", 1)
	mem.call("set_pending_suggestion", "sylvia", "chop_wood", "Сходи наруби дров", 1)
	mem.call("set_offended_day", "sylvia", 0)
	mem.call("save_memory")
	var mem4 := MaidenMemory.new()
	mem4.call("load_memory")
	var reloaded_chat: Array = mem4.call("get_chat", "sylvia")
	var has_marker := false
	for e_var: Variant in reloaded_chat:
		if String((e_var as Dictionary).get("text", "")) == "маркер-сохранения-123":
			has_marker = true
	check(has_marker, "chat save: реплика пережила save_memory/load_memory из файла")
	var reloaded_sugg: Dictionary = mem4.call("get_pending_suggestion", "sylvia")
	check(String(reloaded_sugg.get("kind", "")) == "chop_wood"
		and String(reloaded_sugg.get("text", "")) == "Сходи наруби дров",
		"chat save: pending_suggestion пережил save/load памяти")
	mem.call("set_offended_day", "sylvia", 1)
	mem.call("save_memory")
	var mem5 := MaidenMemory.new()
	mem5.call("load_memory")
	check(int(mem5.call("get_offended_day", "sylvia")) == 1,
		"chat save: offended_day пережил save/load памяти")
	mem.call("set_offended_day", "sylvia", 0)
	mem.call("clear_pending_suggestion", "sylvia")
	mem.call("save_memory")

	# ---------- 10. окно при включённом ИИ: поле редактируется, фокус ----------
	llm.call("save_config", TEST_KEY, TEST_URL, TEST_MODEL, true)
	acts = maidens.call("_build_panel_actions", main, "sylvia")
	chat_act = _find_action(acts, "Свободный чат")
	(chat_act.get("action", Callable()) as Callable).call()
	await _wait(3)
	check(bool(win.call("is_chat_open")), "chat ready: окно открылось при включённом ИИ")
	check(input_edit != null and input_edit.editable,
		"chat ready: при включённом ИИ поле ввода редактируется")
	check(status_lbl != null and String(status_lbl.text).contains("Напишите сообщение"),
		"chat ready: статус «Напишите сообщение…» («%s»)" % ("" if status_lbl == null else String(status_lbl.text)))
	check(String(input_edit.text) == "", "chat ready: поле ввода пустое при открытии окна")
	# Строгая проверка: open() сам должен дать фокус полю ввода.
	check(input_edit.has_focus(),
		"chat focus: после открытия окна фокус в поле ввода (LineEdit.has_focus())")
	# Контроль: поле в принципе способно взять фокус.
	input_edit.grab_focus()
	await _wait(2)
	check(input_edit.has_focus(),
		"chat focus: после grab_focus() поле ввода в фокусе (контроль headless-фокуса)")

	# ---------- 11. предложение ИИ: показ, Принять, Не сейчас ----------
	Events.maiden_suggestion_accepted.connect(_on_test_accepted)
	Events.maiden_suggestion_declined.connect(_on_test_declined)
	mem.call("set_pending_suggestion", "sylvia", "chop_wood", "Сходи наруби дров", 1)
	# Окно уже открыто; показать совет напрямую, как делает колбэк LLM.
	win.call("show_suggestion", {"kind": "chop_wood", "text": "Сходи наруби дров"})
	await _wait(2)
	check(sugg_panel != null and sugg_panel.visible,
		"chat sugg: панель совета видима при pending_suggestion")
	check(sugg_lbl != null and String(sugg_lbl.text).contains("Сходи наруби дров"),
		"chat sugg: текст совета показан («%s»)" % ("" if sugg_lbl == null else String(sugg_lbl.text)))
	var acc_btn := _button_with_text(win, "Принять")
	var dec_btn := _button_with_text(win, "Не сейчас")
	check(acc_btn != null, "chat sugg: кнопка «Принять» есть")
	check(dec_btn != null, "chat sugg: кнопка «Не сейчас» есть")
	_got_accepted = false
	acc_btn.pressed.emit()
	await _wait(3)
	check(_got_accepted, "chat sugg: «Принять» эмитит maiden_suggestion_accepted")
	check((mem.call("get_pending_suggestion", "sylvia") as Dictionary).is_empty(),
		"chat sugg: accept очистил pending_suggestion")
	check(String((mem.call("get_last_fact", "sylvia") as Dictionary).get("text", "")).contains("принял совет"),
		"chat sugg: accept записал факт «принял совет…»")
	check(sugg_panel != null and not sugg_panel.visible,
		"chat sugg: после accept панель совета скрыта")
	# Отклонение: новый совет, кнопка «Не сейчас».
	mem.call("set_pending_suggestion", "sylvia", "pray", "Сходи помолиться", 1)
	win.call("show_suggestion", {"kind": "pray", "text": "Сходи помолиться"})
	await _wait(2)
	dec_btn = _button_with_text(win, "Не сейчас")
	check(dec_btn != null and sugg_panel.visible, "chat sugg: второй совет показан перед decline")
	_got_declined = false
	dec_btn.pressed.emit()
	await _wait(3)
	check(_got_declined, "chat sugg: «Не сейчас» эмитит maiden_suggestion_declined")
	check((mem.call("get_pending_suggestion", "sylvia") as Dictionary).is_empty(),
		"chat sugg: decline очистил pending_suggestion")
	# Сигнал offered существует и эмитится без падения (подписчиков в игре нет:
	# окно показывает совет прямым вызовом show_suggestion).
	check(Events.has_signal(&"maiden_suggestion_offered"),
		"chat sugg: сигнал maiden_suggestion_offered существует в Events")
	Events.maiden_suggestion_offered.emit("sylvia", "rest", "Отдохни у костра")
	await _wait(2)
	win.call("close")
	await _wait(3)
	hud.call("close_panels", true)
	await _wait(2)

	# ---------- 12. простые офлайн-темы: без ИИ, факт + реплика ----------
	llm.call("save_config", TEST_KEY, TEST_URL, TEST_MODEL, false)
	acts = maidens.call("_build_panel_actions", main, "sylvia")
	var topic_act: Dictionary = _find_action(acts, "Как дела в дубраве?")
	check(not topic_act.is_empty(), "chat topic: действие «Сказать: Как дела в дубраве?» есть в панели")
	check(not bool(topic_act.get("disabled", true)), "chat topic: офлайн-тема не disabled")
	var facts_before: int = (mem.call("get_facts", "sylvia") as Array).size()
	(topic_act.get("action", Callable()) as Callable).call()
	await _wait_sec(0.4)
	check(dlg2.is_active(), "chat topic: диалог-ответ на тему открылся без ИИ")
	var facts_after: Array = mem.call("get_facts", "sylvia")
	check(facts_after.size() == facts_before + 1
		and String((facts_after[facts_after.size() - 1] as Dictionary).get("text", "")).contains("сказал: Как дела в дубраве?"),
		"chat topic: тема записала факт «сказал: Как дела в дубраве?» в память")
	check(not bool(llm.get("_busy")), "chat topic: LLM не вызывался (_busy == false)")
	check(await _finish_dialogue(dlg2), "chat topic: диалог темы докрутился до конца")

	# ---------- 13. _start_smart_talk при выключенном ИИ: офлайн, без тоста ----------
	var msg_label: Label = hud.get("_msg_label") as Label
	check(msg_label != null, "chat toast: у HUD есть _msg_label для тостов")
	if msg_label != null:
		msg_label.text = ""
	maidens.call("_start_smart_talk", main, "sylvia")
	await _wait_sec(0.5)
	check(dlg2.is_active(), "chat toast: при выключенном ИИ _start_smart_talk открыл офлайн-диалог")
	check(msg_label == null or String(msg_label.text) == "",
		"chat toast: при выключенном ИИ тоста об ошибке НЕТ (офлайн-разговор вместо него)")
	check(await _finish_dialogue(dlg2), "chat toast: офлайн-диалог докрутился")
	await _wait(3)
	hud.call("close_panels", true)
	await _wait(2)

	# ---------- 14. _show_llm_error_toast: текст с кодом ошибки ----------
	maidens.call("_show_llm_error_toast", main, "bad_model", 404)
	await _wait(2)
	check(msg_label != null and String(msg_label.text).contains("404"),
		"chat toast: _show_llm_error_toast(bad_model) показывает 404 («%s»)" % ("" if msg_label == null else String(msg_label.text)))
	check(msg_label != null and String(msg_label.text).contains("ИИ не ответил"),
		"chat toast: текст тоста «ИИ не ответил (…) — говорю как обычно»")
	maidens.call("_show_llm_error_toast", main, "bad_key", 401)
	await _wait(2)
	check(msg_label != null and String(msg_label.text).contains("401"),
		"chat toast: _show_llm_error_toast(bad_key) показывает 401")
	maidens.call("_show_llm_error_toast", main, "bad_json", 0)
	await _wait(2)
	check(msg_label != null and String(msg_label.text).contains("непонятно"),
		"chat toast: _show_llm_error_toast(bad_json) — «ИИ ответил непонятно…»")

	# ---------- 15. уборка ----------
	if bool(win.call("is_chat_open")):
		win.call("close")
	hud.call("close_panels", true)
	_delete_test_files()
	check(not FileAccess.file_exists(MEMORY_PATH) and not FileAccess.file_exists(LLM_CONFIG_PATH),
		"chat cleanup: тестовые ai_memory.json / ai_llm_config.json удалены в конце пробы")
