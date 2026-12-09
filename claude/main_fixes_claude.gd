extends Node2D
# Исправления для scripts/main.gd (пункты аудита 1, 2, 3, 4, 6, 7).
#
# Допущения — сверь с реальным кодом (места помечены "# ←"):
#  - у автолоадов есть симметричные save_data() / load_data(data)
#  - player: hp, max_hp, signal died, revive(hp); hud: close_panels(force)
#  - current_zone — текущая зона; _enter_zone(zone_id, spawn) — МГНОВЕННАЯ смена зоны
#    (без таймера/затемнения); _apply_death_penalty() — штраф за смерть
#  - GuildSystem.current_rank — строка "F".."S"
#  - если константы/сигналы ниже у тебя уже есть — не дублируй

# ============================================================ общее состояние

signal purchase_denied(item_id: String, reason: String)
signal save_corrupted

enum SaveStatus { NONE, OK, CORRUPT }

const SAVE_PATH: String = "user://savegame.json"
const SAVE_VERSION: int = 1

const ZONE_FADE_TIME: float = 0.4
const RESPAWN_DELAY: float = 1.5
const RESPAWN_ZONE: String = "village"   # ← твоя зона респавна
const RESPAWN_SPAWN: String = "guild"    # ← твоя точка респавна

var _transition_token: int = 0       # смерть/загрузка «обнуляют» все отложенные переходы
var _zone_change_pending: bool = false
var _respawn_pending: bool = false
var _player_dead: bool = false


# В _ready() добавь:
#   player.died.connect(_on_player_died)
#   save_corrupted.connect(_show_corrupt_save_dialog)
#   Inventory.equipment_changed.connect(_sync_enchants)


# ============================================================ 1. buy_item: гейт по рангу

const RANK_ORDER: Array[String] = ["F", "E", "D", "C", "B", "A", "S"]
const RANK_GATE: Dictionary = {
	"mithril_": "B",
	"obsidian_": "A",
	"steel_": "D",
	"iron_": "E",
}
const RANK_GATE_DEFAULT: String = "F"


func _required_rank(id: String) -> String:
	for prefix: String in RANK_GATE:
		if id.begins_with(prefix):
			return RANK_GATE[prefix]
	return RANK_GATE_DEFAULT


func buy_item(id: String) -> bool:
	var info: Dictionary = Inventory.get_item_info(id)
	if info.is_empty():
		purchase_denied.emit(id, "Неизвестный предмет")
		return false

	# Гейт по рангу — fail closed: неизвестный ранг = отказ.
	var need: String = _required_rank(id)
	var have: String = str(GuildSystem.current_rank)
	if RANK_ORDER.find(have) < RANK_ORDER.find(need):
		purchase_denied.emit(id, "Нужен ранг гильдии %s (ваш ранг: %s)" % [need, have])
		return false

	# ← дальше твоя прежняя логика цены/оплаты/выдачи; здесь пример
	var price: int = int(info.get("price", 0))
	if Inventory.get_count("gold") < price:
		purchase_denied.emit(id, "Не хватает золота")
		return false
	Inventory.remove_item("gold", price)
	Inventory.add_item(id, 1)
	return true


# ============================================================ 2. смерть vs портал

func _cancel_pending_transitions() -> void:
	_transition_token += 1
	_zone_change_pending = false
	_respawn_pending = false


func request_zone_change(zone_id: String, spawn_point: String = "") -> void:
	if _player_dead or _zone_change_pending or _respawn_pending:
		return
	_zone_change_pending = true
	var token: int = _transition_token
	await get_tree().create_timer(ZONE_FADE_TIME).timeout
	# Пока ждали, герой мог умереть или загрузиться сейв — тогда переход отменён.
	# Флаги уже сброшены в _cancel_pending_transitions, чужое состояние не трогаем.
	if token != _transition_token or _player_dead:
		return
	_zone_change_pending = false
	_enter_zone(zone_id, spawn_point)


func _on_player_died() -> void:
	_cancel_pending_transitions()   # смерть отменяет ВСЕ отложенные переходы
	_player_dead = true
	hud.close_panels(true)
	respawn_player()


func respawn_player() -> void:
	# Единственное перемещение после смерти.
	if not _player_dead or _respawn_pending:
		return
	_respawn_pending = true
	var token: int = _transition_token
	await get_tree().create_timer(RESPAWN_DELAY).timeout
	if token != _transition_token:
		return   # загрузка сейва отменила респавн: штраф не применяется
	_respawn_pending = false
	_apply_death_penalty()
	_enter_zone(RESPAWN_ZONE, RESPAWN_SPAWN)
	player.revive(player.max_hp)
	_player_dead = false


# ============================================================ 3 + 6. save_game / apply_save_data

func save_game() -> bool:
	# Сейв в кадр смерти писал player_hp = 0 — теперь в этом состоянии не сохраняем.
	if _player_dead or _respawn_pending:
		return false
	var data: Dictionary = {
		"version": SAVE_VERSION,
		"zone": current_zone,
		"player_hp": player.hp,
		"player_pos": [player.global_position.x, player.global_position.y],
		"inventory": Inventory.save_data(),
		"guild": GuildSystem.save_data(),
		"story": StoryQuests.save_data(),
		"achievements": Achievements.save_data(),
		"enchants": enchant_levels.duplicate(true),
		# ← остальные поля твоего сейва
	}
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	return true


func apply_save_data(data: Dictionary) -> void:
	# 1) Сначала гасим всё отложенное, чтобы ничто не наложилось на загруженное состояние.
	_cancel_pending_transitions()
	_player_dead = false
	hud.close_panels(true)

	# 2) Состояние строго из файла.
	Inventory.load_data(data.get("inventory", {}))
	GuildSystem.load_data(data.get("guild", {}))
	StoryQuests.load_data(data.get("story", {}))
	Achievements.load_data(data.get("achievements", {}))
	# п.6: вызов Achievements.notify_level_changed(...) отсюда УДАЛЁН —
	# достижения открываются только живыми событиями.
	_load_enchants(data.get("enchants", {}))   # после Inventory.load_data (нужна экипировка)

	_enter_zone(str(data.get("zone", RESPAWN_ZONE)), "")
	var pos: Array = data.get("player_pos", [])
	if pos.size() == 2:
		player.global_position = Vector2(float(pos[0]), float(pos[1]))

	var hp: int = int(data.get("player_hp", player.max_hp))
	if hp <= 0:
		hp = player.max_hp   # старые сейвы «кадра смерти»: иначе загрузишь мёртвого героя
	player.revive(clampi(hp, 1, player.max_hp))


# ============================================================ 4. load_game + титульный экран

func _save_result(status: int, data: Dictionary = {}) -> Dictionary:
	return {"status": status, "data": data}


func inspect_save() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return _save_result(SaveStatus.NONE)
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return _save_result(SaveStatus.CORRUPT)
	var text: String = f.get_as_text()
	f.close()

	var json: JSON = JSON.new()
	if json.parse(text) != OK:
		return _save_result(SaveStatus.CORRUPT)
	if not (json.data is Dictionary):
		return _save_result(SaveStatus.CORRUPT)

	var dict: Dictionary = json.data
	var version: Variant = dict.get("version")
	if not (version is int or version is float):
		return _save_result(SaveStatus.CORRUPT)
	if int(version) < 1 or int(version) > SAVE_VERSION:
		return _save_result(SaveStatus.CORRUPT)
	return _save_result(SaveStatus.OK, dict)


func load_game() -> bool:
	var res: Dictionary = inspect_save()
	match res.status:
		SaveStatus.OK:
			apply_save_data(res.data)
			return true
		SaveStatus.CORRUPT:
			save_corrupted.emit()
	return false


func refresh_title_buttons() -> void:
	# Вызывай при показе титульного экрана и после удаления файла.
	var status: int = inspect_save().status
	continue_button.disabled = status != SaveStatus.OK   # ← твоя кнопка «Продолжить»
	if status == SaveStatus.CORRUPT:
		_show_corrupt_save_dialog()


func _show_corrupt_save_dialog() -> void:
	var dlg: ConfirmationDialog = ConfirmationDialog.new()
	dlg.title = "Сохранение повреждено"
	dlg.dialog_text = "Файл сохранения повреждён и не может быть загружен.\nУдалить его?"
	dlg.ok_button_text = "Удалить"
	dlg.cancel_button_text = "Оставить"
	dlg.confirmed.connect(func() -> void:
		_delete_corrupt_save()
		dlg.queue_free())
	dlg.canceled.connect(dlg.queue_free)
	add_child(dlg)
	dlg.popup_centered()


func _delete_corrupt_save() -> void:
	DirAccess.remove_absolute(SAVE_PATH)
	refresh_title_buttons()   # файла нет → «Продолжить» неактивна, диалог не повторится


# ============================================================ 7. заточка за слотом экипировки

const ENCHANT_SLOTS: Array[String] = ["weapon", "helmet", "chest", "shield"]
const ENCHANT_MAX: int = 5                 # ← твой кап
const ENCHANT_BONUS_PER_LEVEL: int = 1     # ← твой бонус за уровень

# slot -> {"id": item_id, "level": int}. Уровень живёт за слотом и привязан к надетому предмету:
# снял/сменил предмет — запись удаляется, дубли в сумке заточку не наследуют.
var enchant_levels: Dictionary = {}


func _equipped_id(slot: String) -> String:
	var v: Variant = Inventory.get_equipped(slot)
	return "" if v == null else String(v)


func get_enchant_level(slot: String) -> int:
	var rec: Dictionary = enchant_levels.get(slot, {})
	if rec.is_empty() or rec.get("id", "") != _equipped_id(slot):
		return 0
	return int(rec.get("level", 0))


func get_enchant_bonus(slot: String) -> int:
	# weapon → добавка к урону; helmet/chest/shield → добавка к защите.
	return get_enchant_level(slot) * ENCHANT_BONUS_PER_LEVEL


func get_enchant_defense_bonus() -> int:
	var total: int = 0
	for slot: String in ["helmet", "chest", "shield"]:
		total += get_enchant_bonus(slot)
	return total


func _sync_enchants(_arg: Variant = null) -> void:
	# Подписка на Inventory.equipment_changed: чистим записи, чей предмет больше не надет.
	for slot: String in enchant_levels.keys():
		if enchant_levels[slot].get("id", "") != _equipped_id(slot):
			enchant_levels.erase(slot)


func _enchant_cost(next_level: int) -> Dictionary:
	return {"ore": next_level * 2}   # ← твоя формула стоимости


func _can_pay(cost: Dictionary) -> bool:
	for res: String in cost:
		if Inventory.get_count(res) < int(cost[res]):
			return false
	return true


func _on_enchant_pressed(slot: String) -> void:
	var item_id: String = _equipped_id(slot)
	if item_id == "":
		return
	var level: int = get_enchant_level(slot)
	if level >= ENCHANT_MAX:
		return
	var cost: Dictionary = _enchant_cost(level + 1)
	if not _can_pay(cost):
		return
	for res: String in cost:
		Inventory.remove_item(res, int(cost[res]))
	enchant_levels[slot] = {"id": item_id, "level": level + 1}
	open_enchant_window()   # перерисовать


func open_enchant_window() -> void:
	# ← enchant_list (VBoxContainer), enchant_hint (Label), enchant_panel — твои ноды
	for child in enchant_list.get_children():
		child.queue_free()
	for slot: String in ENCHANT_SLOTS:
		var item_id: String = _equipped_id(slot)
		if item_id == "":
			continue   # точить можно только надетое
		var level: int = get_enchant_level(slot)
		var info: Dictionary = Inventory.get_item_info(item_id)
		var btn: Button = Button.new()
		btn.text = "%s +%d" % [info.get("name", item_id), level]
		btn.disabled = level >= ENCHANT_MAX or not _can_pay(_enchant_cost(level + 1))
		btn.pressed.connect(_on_enchant_pressed.bind(slot))
		enchant_list.add_child(btn)
	enchant_hint.text = "Точить можно только надетые предметы. Снимешь — заточка пропадёт."
	enchant_panel.visible = true


func _load_enchants(raw: Dictionary) -> void:
	# Принимает новый формат {slot: {id, level}} и старый {item_id: level}.
	enchant_levels.clear()
	for slot: String in ENCHANT_SLOTS:
		var equipped: String = _equipped_id(slot)
		if equipped == "":
			continue
		if raw.get(slot) is Dictionary:
			var rec: Dictionary = raw[slot]
			if rec.get("id", "") == equipped:
				enchant_levels[slot] = {"id": equipped, "level": int(rec.get("level", 0))}
		elif raw.has(equipped):   # миграция старого сейва
			enchant_levels[slot] = {"id": equipped, "level": int(raw[equipped])}
