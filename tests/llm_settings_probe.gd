extends Node
## Проба настроек живого ИИ дев (Этап Б, фазы 4–5): блок «Живой ИИ» в RpgMenu,
## предзаполнение URL/модели без конфига, сохранение тестового ключа,
## повторное открытие, пустой ключ не затирает старый, удаление конфига,
## сброс настроек не трогает llm-конфиг, чистота settings.cfg.
## Фаза 5: модель по умолчанию — "" (пустое поле с плейсхолдером), а не "Gemini":
## для сохранения рабочего конфига проба вводит тестовую модель "test-model".
## Тестовый ключ — ТОЛЬКО "test-key-123"; созданный конфиг удаляется
## в начале и в конце пробы, чтобы не оставлять мусор в user://.
## Запуск: godot --headless --path . res://tests/llm_settings_probe.tscn

const TEST_KEY: String = "test-key-123"
const TEST_MODEL: String = "test-model"
const LLM_CONFIG_PATH: String = "user://ai_llm_config.json"
const SETTINGS_PATH: String = "user://settings.cfg"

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


func _delete_llm_config() -> void:
	if FileAccess.file_exists(LLM_CONFIG_PATH):
		DirAccess.remove_absolute(LLM_CONFIG_PATH)


func _read_llm_config() -> Dictionary:
	if not FileAccess.file_exists(LLM_CONFIG_PATH):
		return {}
	var f := FileAccess.open(LLM_CONFIG_PATH, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	return parsed if parsed is Dictionary else {}


func _read_settings_cfg_text() -> String:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return ""
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f == null:
		return ""
	var t: String = f.get_as_text()
	f.close()
	return t


func _label_with_text(root: Node, needle: String) -> Label:
	if root is Label and String((root as Label).text).contains(needle):
		return root as Label
	for c in root.get_children():
		var found := _label_with_text(c, needle)
		if found != null:
			return found
	return null


func _button_with_text(root: Node, needle: String) -> Button:
	if root is Button and String((root as Button).text).contains(needle):
		return root as Button
	for c in root.get_children():
		var found := _button_with_text(c, needle)
		if found != null:
			return found
	return null


func _line_edit_in_row(root: Node, label_text: String) -> LineEdit:
	var lbl := _label_with_text(root, label_text)
	if lbl == null:
		return null
	var row: Node = lbl.get_parent()
	if row == null:
		return null
	for c in row.get_children():
		if c is LineEdit:
			return c as LineEdit
	return null


func _checkbutton_in_row(root: Node, label_text: String) -> CheckButton:
	var lbl := _label_with_text(root, label_text)
	if lbl == null:
		return null
	var row: Node = lbl.get_parent()
	if row == null:
		return null
	for c in row.get_children():
		if c is CheckButton:
			return c as CheckButton
	return null


func _open_settings(menu: Node) -> void:
	menu.open_menu(&"settings")
	await _wait(6)


func _close_menu(menu: Node) -> void:
	menu.close_menu()
	await _wait(3)


func _run() -> void:
	TimeSystem.frozen = true
	# Чистое начало: никакого конфига до спавна main (иначе _llm прочитает его в _ready).
	_delete_llm_config()
	check(not FileAccess.file_exists(LLM_CONFIG_PATH), "llm setup: конфиг удалён перед стартом")

	var main = _spawn_main()
	await _wait(5)
	main.start_new_game()
	await _wait_sec(0.5)

	var menu: Node = main.get("_rpg_menu") as Node
	check(menu != null, "llm menu: RpgMenu создан в main._ready")
	var maidens: Node = main.get("forest_maidens") as Node
	check(maidens != null, "llm menu: ForestMaidensSystem создан в main._ready")
	if menu == null or maidens == null:
		_delete_llm_config()
		return
	var llm: Node = maidens.get("_llm") as Node
	check(llm != null, "llm menu: MaidenLLM создан как дочерний узел дев")
	if llm == null:
		_delete_llm_config()
		return

	# ---------- 1. настройки без конфига: блок, статус, предзаполнение ----------
	_open_settings(menu)
	var content: Node = menu.get("_content_box") as Node
	check(_label_with_text(content, "Живой ИИ лесных дев (Этап Б)") != null,
		"llm block: заголовок «Живой ИИ лесных дев (Этап Б)» на месте")
	var status_lbl: Label = menu.get("_llm_status_lbl") as Label
	check(status_lbl != null and String(status_lbl.text).contains("ключ не введён"),
		"llm status: без конфига — «ключ не введён» (стало «%s»)" % ("" if status_lbl == null else String(status_lbl.text)))
	var key_edit := _line_edit_in_row(content, "Ключ API")
	check(key_edit != null, "llm fields: поле ключа найдено")
	if key_edit != null:
		check(key_edit.secret, "llm fields: поле ключа маскировано (secret)")
		check(String(key_edit.placeholder_text) == "введите ключ API",
			"llm fields: плейсхолдер ключа «введите ключ API» (стало «%s»)" % String(key_edit.placeholder_text))
		check(String(key_edit.text) == "", "llm fields: поле ключа пустое без конфига")
	var url_edit := _line_edit_in_row(content, "Адрес API (base_url)")
	check(url_edit != null and String(url_edit.text) == "https://api.freepay.space/v1",
		"llm fields: URL предзаполнен https://api.freepay.space/v1 (стало «%s»)" % ("" if url_edit == null else String(url_edit.text)))
	var model_edit := _line_edit_in_row(content, "Модель")
	check(model_edit != null and String(model_edit.text) == "",
		"llm fields: модель пустая по умолчанию (фаза 5, стало «%s»)" % ("" if model_edit == null else String(model_edit.text)))
	check(model_edit != null and String(model_edit.placeholder_text) == "id модели из /v1/models (уточните в кабинете Freepay)",
		"llm fields: плейсхолдер модели (стало «%s»)" % ("" if model_edit == null else String(model_edit.placeholder_text)))
	var en_cb := _checkbutton_in_row(content, "Включить живой ИИ")
	check(en_cb != null and not en_cb.button_pressed,
		"llm fields: тумблер «Включить живой ИИ» выключен без конфига")
	check(not bool(llm.call("is_available")),
		"llm avail: без конфига is_available() == false")

	# ---------- 2. ввод тестового ключа + модели + включение + сохранение ----------
	key_edit.text = TEST_KEY
	key_edit.text_changed.emit(TEST_KEY)
	model_edit.text = TEST_MODEL
	model_edit.text_changed.emit(TEST_MODEL)
	en_cb.button_pressed = true
	en_cb.toggled.emit(true)
	check(String(menu.get("_llm_key_draft")) == TEST_KEY, "llm draft: черновик ключа принял ввод")
	check(String(menu.get("_llm_model_draft")) == TEST_MODEL, "llm draft: черновик модели принял ввод")
	check(bool(menu.get("_llm_enabled_draft")), "llm draft: черновик тумблера включён")
	var save_btn := _button_with_text(content, "Сохранить ключ ИИ")
	check(save_btn != null, "llm save: кнопка «Сохранить ключ ИИ» найдена")
	save_btn.pressed.emit()
	await _wait(6)
	var cfg: Dictionary = _read_llm_config()
	check(FileAccess.file_exists(LLM_CONFIG_PATH), "llm save: файл ai_llm_config.json создан")
	var keys: Array = cfg.keys()
	keys.sort()
	check(keys == ["api_key", "base_url", "enabled", "model"],
		"llm save: в конфиге ровно 4 ключа (стало %s)" % str(keys))
	check(String(cfg.get("api_key", "")) == TEST_KEY, "llm save: api_key сохранён")
	check(String(cfg.get("base_url", "")) == "https://api.freepay.space/v1", "llm save: base_url сохранён")
	check(String(cfg.get("model", "")) == TEST_MODEL, "llm save: model сохранён")
	check(bool(cfg.get("enabled", false)), "llm save: enabled == true сохранён")
	check(bool(llm.call("is_available")), "llm avail: после сохранения is_available() == true")
	var toast: Label = menu.get("_status_toast") as Label
	check(toast != null and String(toast.text).contains("Ключ ИИ сохранён"),
		"llm save: тост «Ключ ИИ сохранён.» (стало «%s»)" % ("" if toast == null else String(toast.text)))

	# ---------- 3. повторное открытие: статус «включён», поле ключа пустое ----------
	_close_menu(menu)
	_open_settings(menu)
	content = menu.get("_content_box") as Node
	status_lbl = menu.get("_llm_status_lbl") as Label
	check(status_lbl != null and String(status_lbl.text).contains("Этап Б включён"),
		"llm reopen: статус «Этап Б включён» (стало «%s»)" % ("" if status_lbl == null else String(status_lbl.text)))
	key_edit = _line_edit_in_row(content, "Ключ API")
	check(key_edit != null and String(key_edit.text) == "",
		"llm reopen: поле ключа пустое после переоткрытия")
	check(key_edit != null and String(key_edit.placeholder_text).contains("уже сохранён"),
		"llm reopen: плейсхолдер «ключ уже сохранён…» (стало «%s»)" % ("" if key_edit == null else String(key_edit.placeholder_text)))
	url_edit = _line_edit_in_row(content, "Адрес API (base_url)")
	check(url_edit != null and String(url_edit.text) == "https://api.freepay.space/v1",
		"llm reopen: URL подтянут из конфига")
	model_edit = _line_edit_in_row(content, "Модель")
	check(model_edit != null and String(model_edit.text) == TEST_MODEL,
		"llm reopen: модель подтянута из конфига")

	# ---------- 4. сохранение с пустым полем ключа: старый ключ жив ----------
	save_btn = _button_with_text(content, "Сохранить ключ ИИ")
	check(save_btn != null, "llm empty-key: кнопка сохранения найдена при повторе")
	save_btn.pressed.emit()
	await _wait(6)
	cfg = _read_llm_config()
	check(String(cfg.get("api_key", "")) == TEST_KEY,
		"llm empty-key: пустое поле не затёрло старый ключ")
	check(bool(llm.call("is_available")),
		"llm empty-key: is_available() == true после сохранения с пустым ключом")

	# ---------- 5. «Сбросить настройки по умолчанию» не трогает llm-конфиг ----------
	var cfg_before: String = JSON.stringify(_read_llm_config())
	var reset_btn := _button_with_text(content, "Сбросить настройки по умолчанию")
	check(reset_btn != null, "llm reset: кнопка сброса найдена")
	reset_btn.pressed.emit()
	await _wait(6)
	cfg = _read_llm_config()
	check(JSON.stringify(cfg) == cfg_before,
		"llm reset: сброс настроек не изменил ai_llm_config.json")
	var cfg_text: String = _read_settings_cfg_text().to_lower()
	check(not cfg_text.contains("api_key") and not cfg_text.contains("llm")
		and not cfg_text.contains("freepay") and not cfg_text.contains("test-key"),
		"llm reset: в settings.cfg нет LLM-ключей (файл %s)" % ("отсутствует" if cfg_text == "" else "прочитан"))

	# ---------- 6. удаление конфига: статус «ключ не введён», is_available() false ----------
	_delete_llm_config()
	check(not FileAccess.file_exists(LLM_CONFIG_PATH), "llm delete: конфиг удалён")
	_close_menu(menu)
	_open_settings(menu)
	status_lbl = menu.get("_llm_status_lbl") as Label
	check(status_lbl != null and String(status_lbl.text).contains("ключ не введён"),
		"llm delete: после удаления статус «ключ не введён» (стало «%s»)" % ("" if status_lbl == null else String(status_lbl.text)))
	check(not bool(llm.call("is_available")),
		"llm delete: после удаления is_available() == false")
	content = menu.get("_content_box") as Node
	url_edit = _line_edit_in_row(content, "Адрес API (base_url)")
	check(url_edit != null and String(url_edit.text) == "https://api.freepay.space/v1",
		"llm delete: URL снова по умолчанию после удаления конфига")
	model_edit = _line_edit_in_row(content, "Модель")
	check(model_edit != null and String(model_edit.text) == "",
		"llm delete: модель снова пустая по умолчанию после удаления конфига")

	# ---------- 7. уборка: тестовый конфиг не остаётся в user:// ----------
	_close_menu(menu)
	_delete_llm_config()
	check(not FileAccess.file_exists(LLM_CONFIG_PATH),
		"llm cleanup: тестовый ai_llm_config.json удалён в конце пробы")
	cfg_text = _read_settings_cfg_text().to_lower()
	check(not cfg_text.contains("api_key") and not cfg_text.contains("test-key"),
		"llm cleanup: в settings.cfg нет следов тестового ключа")
