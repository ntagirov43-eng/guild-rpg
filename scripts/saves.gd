extends Node
## Saves — координатор сохранений. С остальными системами говорит только через автолоад Events.
##
## Слушает:  Events.save_requested, Events.load_requested, Events.game_loaded,
##           Events.new_game_started
## Шлёт:     Events.save_collect(data), Events.game_saved(ok), Events.load_apply(data), Events.game_loaded()
##
## Файл — один JSON-словарь: { "version": 6, "<ключ системы>": <её save_data()>, ... }
## Пишем только v6, читаем v4, v5 и v6. Версию проверяет координатор, содержимое разбирают сами системы.
## Пермасмерть ОТМЕНЕНА решением пользователя 2026-12-07: смерти больше нет
## блокировки записи и удаления сейва. Старый user://permadeath.lock, если
## остался от прежней версии, при старте удаляется (clear_legacy_lock) и
## нигде больше не создаётся.
##
## Подключение: Autoload "Saves" ПОСЛЕ Events и Progress. class_name не нужен (конфликтует с именем автолоада).

const SAVE_PATH := "user://guild_rpg_save.json"
const TMP_PATH := "user://guild_rpg_save.json.tmp"
const LOCK_PATH := "user://permadeath.lock"

const VERSION_KEY := "version"        # ASSUMED: поле версии лежит в корне файла под этим ключом
const SAVE_VERSION := 6               # в этом формате пишем
const LOADABLE_VERSIONS := [4, 5, 6]  # эти форматы принимаем при загрузке

var _busy := false          # идёт сбор или применение данных: вложенные запросы отбрасываем


func _ready() -> void:
	# Остаток отменённой пермасмерти: старый lock удаляем при старте,
	# новый нигде не создаётся.
	clear_legacy_lock()
	Events.save_requested.connect(_on_save_requested)
	Events.load_requested.connect(_on_load_requested)


## Удалить user://permadeath.lock от прежней версии, если он остался.
## Вызывается при старте; других мест создания lock в игре нет.
static func clear_legacy_lock() -> void:
	if FileAccess.file_exists(LOCK_PATH):
		DirAccess.remove_absolute(LOCK_PATH)


func _on_save_requested() -> void:
	if _busy:
		return  # идёт сбор/загрузка: файл не трогаем, game_saved не шлём
	_busy = true
	var ok := _write_save()
	_busy = false
	Events.game_saved.emit(ok)


func _on_load_requested() -> void:
	if _busy:
		return
	var data := _read_save()
	if data.is_empty():
		return  # причина в логе; ничего не применяем
	_busy = true
	Events.load_apply.emit(data)
	_busy = false
	Events.game_loaded.emit()


func _write_save() -> bool:
	var data := {}
	Events.save_collect.emit(data)  # каждая система кладёт свой кусок под своим ключом
	if data.is_empty():
		push_error("Saves: ни одна система не отдала данные, файл не тронут")
		return false
	if data.has(VERSION_KEY):
		push_warning("Saves: ключ '%s' занят под версию, данные системы перезаписаны" % VERSION_KEY)
	data[VERSION_KEY] = SAVE_VERSION

	# Сначала во временный файл, потом подмена: сбой посреди записи не портит прежний сейв.
	var file := FileAccess.open(TMP_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Saves: не открыть %s: %s" % [TMP_PATH, error_string(FileAccess.get_open_error())])
		return false
	file.store_string(JSON.stringify(data, "\t"))
	var write_err := file.get_error()
	file.close()
	if write_err != OK:
		push_error("Saves: ошибка записи: %s" % error_string(write_err))
		DirAccess.remove_absolute(TMP_PATH)
		return false

	var move_err := DirAccess.rename_absolute(TMP_PATH, SAVE_PATH)
	if move_err != OK:
		push_error("Saves: не удалось заменить сейв: %s" % error_string(move_err))
		DirAccess.remove_absolute(TMP_PATH)
		return false
	return true


func _read_save() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		push_warning("Saves: файла сейва нет: %s" % SAVE_PATH)
		return {}
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_error("Saves: не открыть %s: %s" % [SAVE_PATH, error_string(FileAccess.get_open_error())])
		return {}
	var text := file.get_as_text()
	file.close()

	var json := JSON.new()
	if json.parse(text) != OK:
		push_error("Saves: битый JSON, строка %d: %s" % [json.get_error_line(), json.get_error_message()])
		return {}
	if typeof(json.data) != TYPE_DICTIONARY:
		push_error("Saves: корень сейва не словарь")
		return {}

	var data: Dictionary = json.data
	var version = data.get(VERSION_KEY)  # JSON может вернуть число как float (6.0), поэтому int() ниже
	var version_type := typeof(version)
	if (version_type != TYPE_INT and version_type != TYPE_FLOAT) or not LOADABLE_VERSIONS.has(int(version)):
		push_error("Saves: версия сейва '%s' не поддерживается, умею %s" % [str(version), str(LOADABLE_VERSIONS)])
		return {}
	return data  # словарь целиком, вместе с версией: системам она может пригодиться
