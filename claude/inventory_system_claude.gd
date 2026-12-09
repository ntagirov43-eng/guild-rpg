## Система инвентаря и экипировки для изометрической RPG (Godot 4.x).
##
## Подключение:
##  - Autoload: Project Settings -> Globals -> Autoload, имя узла `Inventory`
##    (НЕ `InventorySystem`: имя автозагрузки не должно совпадать с class_name).
##  - Либо обычный узел: add_child(InventorySystem.new()).
##
## Модель данных:
##  - Сумка (_bag): id -> количество. Ресурсы стакаются, вещи считаются штуками.
##  - Надетая вещь уходит из сумки в слот; get_count() считает только сумку.
##  - Бонусы урона и защиты считаются по тому, что реально надето.
class_name InventorySystem
extends Node

# Сумка изменилась: предмет добавлен, убран, надет или снят.
signal inventory_changed
# Изменилась надетая экипировка.
signal equipment_changed

const SAVE_VERSION := 1

# Типы предметов.
const TYPE_RESOURCE := "resource"
const TYPE_WEAPON := "weapon"
const TYPE_ARMOR := "armor"

# Слоты экипировки. «tool» — рука героя: топор, кирка, нож или серп.
# Инструменты надеваются/снимаются как экипировка (equip/unequip);
# GatheringRules ищет их и в сумке, и в слотах tool/weapon.
const SLOT_WEAPON := "weapon"
const SLOT_TOOL := "tool"
const SLOT_HELMET := "helmet"
const SLOT_CHEST := "chest"
const SLOT_SHIELD := "shield"
const SLOTS: Array[String] = [SLOT_WEAPON, SLOT_TOOL, SLOT_HELMET, SLOT_CHEST, SLOT_SHIELD]

var _items: Dictionary = {}     # база: id -> {id, name, type, stats, price, desc[, slot]}
var _bag: Dictionary = {}       # сумка: id -> количество (надетое сюда не входит)
var _equipped: Dictionary = {}  # надето: слот -> id ("" - слот пуст)


func _init() -> void:
	_build_db()
	for slot in SLOTS:
		_equipped[slot] = ""


# Метка источника/причины для фактов пульта (item_added/item_removed):
# обработчики запросов ставят её из сигнала, прямые вызовы дают &"direct".
var _bus_tag: StringName = &"direct"


func _ready() -> void:
	# Пульт событий Events: запросы исполняет владелец (Inventory).
	Events.item_gain_requested.connect(_on_item_gain_requested)
	Events.item_remove_requested.connect(_on_item_remove_requested)
	Events.equip_requested.connect(_on_equip_requested)
	Events.unequip_requested.connect(_on_unequip_requested)
	# Пульт событий Events: свой кусок сейва кладём по запросу координатора Saves.
	Events.save_collect.connect(_on_save_collect)
	# item_use_requested здесь НЕ исполняется: эффекты расходников и их
	# списание принадлежат main.use_consumable (иначе — двойное списание);
	# факт item_used объявляет main после успешного применения.


func _on_item_gain_requested(item_id: String, count: int, source: StringName) -> void:
	_bus_tag = source
	add_item(item_id, count)
	_bus_tag = &"direct"


func _on_item_remove_requested(item_id: String, count: int, reason: StringName) -> void:
	_bus_tag = reason
	remove_item(item_id, count)
	_bus_tag = &"direct"


func _on_equip_requested(item_id: String) -> void:
	# Инструменты (kind=tool) надеваются в слот "tool" — в т.ч. нож и серп,
	# у которых в базе нет ключа slot (слот выводится из kind).
	var info: Dictionary = _items.get(item_id, {})
	var slot := String(info.get("slot", ""))
	if String(info.get("type", "")) == "tool":
		slot = SLOT_TOOL
	if not SLOTS.has(slot):
		return
	equip(item_id)


func _on_unequip_requested(slot: String) -> void:
	unequip(slot)


# ----------------------------------------------------------------------------
# Публичный API
# ----------------------------------------------------------------------------

# Добавляет предметы в сумку. false - неизвестный id или count <= 0.
func add_item(id: String, count: int = 1) -> bool:
	if count <= 0 or not _items.has(id):
		push_warning("InventorySystem.add_item: неверные аргументы (%s, %d)" % [id, count])
		return false
	_put(id, count)
	inventory_changed.emit()
	Events.item_added.emit(id, count, _bus_tag)
	return true


# Убирает предметы из сумки. false - если их не хватает (тогда ничего не меняется).
func remove_item(id: String, count: int = 1) -> bool:
	if count <= 0 or get_count(id) < count:
		return false
	_take(id, count)
	inventory_changed.emit()
	Events.item_removed.emit(id, count, _bus_tag)
	return true


# Сколько штук лежит в сумке (надетое не считается).
func get_count(id: String) -> int:
	return int(_bag.get(id, 0))


# Надевает вещь из сумки в её слот. Прежняя вещь из этого слота возвращается в сумку.
# Инструменты (kind=tool) идут в слот "tool", даже если в базе у них нет ключа slot.
func equip(id: String) -> bool:
	var info: Dictionary = _items.get(id, {})
	var slot := String(info.get("slot", ""))
	if slot == "" and String(info.get("type", "")) == "tool":
		slot = SLOT_TOOL
	if slot == "":
		push_warning("InventorySystem.equip: '%s' нельзя надеть" % id)
		return false
	if get_count(id) < 1:
		return false
	var old: String = _equipped[slot]
	_take(id, 1)
	if old != "":
		_put(old, 1)
	_equipped[slot] = id
	inventory_changed.emit()
	equipment_changed.emit()
	Events.item_equipped.emit(slot, id)
	return true


# Снимает вещь из слота обратно в сумку. false - слот пуст или такого слота нет.
func unequip(slot: String) -> bool:
	var id := get_equipped(slot)
	if id == "":
		return false
	_equipped[slot] = ""
	_put(id, 1)
	inventory_changed.emit()
	equipment_changed.emit()
	Events.item_unequipped.emit(slot, id)
	return true


# id вещи, надетой в слот ("" - слот пуст).
func get_equipped(slot: String) -> String:
	return _equipped.get(slot, "")


# Суммарный бонус урона от всей надетой экипировки.
func total_damage_bonus() -> int:
	return _sum_stat("damage")


# Суммарная защита от всей надетой экипировки.
func total_defense() -> int:
	return _sum_stat("defense")


# Данные предмета (копия): id, name, type, stats, price, desc[, slot]. Пусто, если id неизвестен.
func get_item_info(id: String) -> Dictionary:
	var info: Dictionary = _items.get(id, {})
	return info.duplicate(true)


# Копия сумки: id -> количество (для отрисовки UI).
func get_bag() -> Dictionary:
	return _bag.duplicate()


# ----------------------------------------------------------------------------
# Сохранение / загрузка (JSON-совместимый Dictionary)
# ----------------------------------------------------------------------------

## Подписка на пульт: секция «inventory» в общем сейве (собирает Saves).
func _on_save_collect(data: Dictionary) -> void:
	data["inventory"] = save_data()


func save_data() -> Dictionary:
	var resources := {}
	var gear: Array = []  # каждая вещь - отдельная запись (дубли допустимы)
	for id in _bag:
		var n: int = _bag[id]
		if _items[id]["type"] == TYPE_RESOURCE:
			resources[id] = n
		else:
			for _i in n:
				gear.append(id)
	return {
		"version": SAVE_VERSION,
		"resources": resources,
		"gear": gear,
		"equipped": _equipped.duplicate(),
	}


func load_data(d: Dictionary) -> void:
	_bag.clear()
	for slot in SLOTS:
		_equipped[slot] = ""

	# Ресурсы. JSON отдаёт числа как float - приводим к int.
	var res = d.get("resources", {})
	if res is Dictionary:
		for rid in res:
			var n := int(res[rid])
			if _items.has(rid) and n > 0:
				_put(rid, n)

	# Вещи (список id).
	var gear = d.get("gear", [])
	if gear is Array:
		for gid in gear:
			if _items.has(gid):
				_put(gid, 1)

	# Надетое: вещь должна существовать и подходить к своему слоту.
	# У инструментов без ключа slot слот выводится из kind (как в equip()).
	var eq = d.get("equipped", {})
	if eq is Dictionary:
		for slot in SLOTS:
			var eid := str(eq.get(slot, ""))
			if _items.has(eid):
				var eid_slot := str(_items[eid].get("slot", ""))
				if eid_slot == "" and str(_items[eid].get("type", "")) == "tool":
					eid_slot = SLOT_TOOL
				if eid_slot == slot:
					_equipped[slot] = eid

	inventory_changed.emit()
	equipment_changed.emit()


# ----------------------------------------------------------------------------
# Внутреннее
# ----------------------------------------------------------------------------

# Кладёт в сумку без сигналов.
func _put(id: String, count: int) -> void:
	_bag[id] = get_count(id) + count


# Достаёт из сумки без сигналов (проверка наличия - на вызывающем).
func _take(id: String, count: int) -> void:
	var left := get_count(id) - count
	if left > 0:
		_bag[id] = left
	else:
		_bag.erase(id)


func _sum_stat(stat: String) -> int:
	var total := 0
	for slot in SLOTS:
		var id: String = _equipped[slot]
		if id != "":
			total += int(_items[id]["stats"].get(stat, 0))
	return total


# Регистрирует предмет в базе. slot заполняется только у экипировки.
func _def(id: String, title: String, kind: String, stats: Dictionary, price: int,
		desc: String, slot: String = "") -> void:
	var info := {
		"id": id,
		"name": title,
		"type": kind,
		"stats": stats,
		"price": price,
		"desc": desc,
	}
	if slot != "":
		info["slot"] = slot
	_items[id] = info


# База предметов. Цена - в золоте за 1 шт.
func _build_db() -> void:
	# --- Ресурсы (стакаются) ---
	_def("wood", "Древесина", TYPE_RESOURCE, {}, 2,
		"Нужна для крафта оружия и построек, топливо для кузни.")
	_def("stone", "Камень", TYPE_RESOURCE, {}, 3,
		"Нужен для строительства, улучшения гильдии и ковки щитов.")
	_def("ore", "Железная руда", TYPE_RESOURCE, {}, 8,
		"Переплавляется в слитки для железного оружия и брони.")
	_def("herb", "Целебная трава", TYPE_RESOURCE, {}, 5,
		"Основа зелий лечения и противоядий. Можно съесть сырой: +8 HP.")
	_def("berry", "Ягоды", TYPE_RESOURCE, {}, 2,
		"Ингредиент для крафта и еда для заданий. Съесть: +5 HP.")
	_def("crystal", "Кристалл", TYPE_RESOURCE, {}, 25,
		"Магический материал для зачарования снаряжения.")
	_def("gold_ore", "Золотая руда", TYPE_RESOURCE, {}, 40,
		"Дорого стоит; нужна для украшений и редких улучшений.")
	_def("leather", "Кожа", TYPE_RESOURCE, {}, 10,
		"Идёт на кожаную броню, тетиву и ремни.")

	# --- Расходники крафта (CraftingSystem, добавлено в финальном проходе) ---
	_def("health_potion", "Зелье лечения", TYPE_RESOURCE, {}, 30,
		"Восстанавливает 40 HP.", "")
	_def("greater_potion", "Большое зелье", TYPE_RESOURCE, {}, 80,
		"Восстанавливает 100 HP.", "")
	_def("battle_elixir", "Боевой эликсир", TYPE_RESOURCE, {}, 60,
		"+5 к урону на 60 секунд.", "")

	# --- Оружие (слот weapon, стат damage) ---
	_def("wooden_sword", "Деревянный меч", TYPE_WEAPON, {"damage": 3}, 25,
		"Учебный меч новичка: слабый, но лучше кулаков.", SLOT_WEAPON)
	_def("iron_sword", "Железный меч", TYPE_WEAPON, {"damage": 7}, 120,
		"Надёжный клинок для волков, бандитов и заданий гильдии.", SLOT_WEAPON)
	_def("hunter_bow", "Охотничий лук", TYPE_WEAPON, {"damage": 6}, 100,
		"Оружие: +6 к урону. Дальнего боя нет, бьёт как обычное оружие.", SLOT_WEAPON)
	_def("steel_axe", "Стальной топор", TYPE_WEAPON, {"damage": 11}, 260,
		"Тяжёлое оружие против сильных монстров и боссов.", SLOT_WEAPON)
	_def("mithril_sword", "Мифриловый меч", TYPE_WEAPON, {"damage": 16}, 1200,
		"Лёгкий и острый клинок из мифрила — оружие ранга B и выше.", SLOT_WEAPON)
	_def("obsidian_blade", "Обсидиановый клинок", TYPE_WEAPON, {"damage": 22}, 2400,
		"Клинок из вулканического стекла Тёмных земель. Вершина кузнечного дела.", SLOT_WEAPON)

	# --- Шлемы (слот helmet, стат defense) ---
	_def("leather_cap", "Кожаная шапка", TYPE_ARMOR, {"defense": 1}, 20,
		"Лёгкая защита головы для начинающих искателей.", SLOT_HELMET)
	_def("iron_helmet", "Железный шлем", TYPE_ARMOR, {"defense": 3}, 90,
		"Спасает от ударов по голове в стычках с бандитами.", SLOT_HELMET)
	_def("steel_helmet", "Стальной шлем", TYPE_ARMOR, {"defense": 5}, 220,
		"Надёжная защита головы в подземельях и на боссах.", SLOT_HELMET)
	_def("mithril_helmet", "Мифриловый шлем", TYPE_ARMOR, {"defense": 8}, 800,
		"Шлем из мифрила: лёгкий, но держит удар лучше стали.", SLOT_HELMET)

	# --- Нагрудники (слот chest, стат defense) ---
	_def("leather_vest", "Кожаная куртка", TYPE_ARMOR, {"defense": 2}, 35,
		"Базовая защита корпуса, не стесняет движений.", SLOT_CHEST)
	_def("chainmail", "Кольчуга", TYPE_ARMOR, {"defense": 5}, 150,
		"Хорошо держит рубящие и колющие удары.", SLOT_CHEST)
	_def("steel_plate", "Стальной доспех", TYPE_ARMOR, {"defense": 9}, 400,
		"Тяжёлая броня для самых опасных схваток.", SLOT_CHEST)
	_def("mithril_chainmail", "Мифриловая кольчуга", TYPE_ARMOR, {"defense": 12}, 1100,
		"Кольчуга из мифриловых колец — защита ранга B.", SLOT_CHEST)
	_def("obsidian_plate", "Обсидиановый доспех", TYPE_ARMOR, {"defense": 16}, 2200,
		"Доспех с пластинами из обсидиана: почти не пробиваем.", SLOT_CHEST)

	# --- Щиты (слот shield, стат defense) ---
	_def("wooden_shield", "Деревянный щит", TYPE_ARMOR, {"defense": 2}, 30,
		"Простой щит: гасит часть урона в ближнем бою.", SLOT_SHIELD)
	_def("iron_shield", "Железный щит", TYPE_ARMOR, {"defense": 4}, 110,
		"Прочный щит для долгих боёв в реальном времени.", SLOT_SHIELD)
	_def("tower_shield", "Башенный щит", TYPE_ARMOR, {"defense": 7}, 300,
		"Огромный щит, почти полностью закрывает от ударов.", SLOT_SHIELD)
	_def("obsidian_shield", "Обсидиановый щит", TYPE_ARMOR, {"defense": 11}, 1600,
		"Щит из цельного куска обсидиана — стена, а не щит.", SLOT_SHIELD)

	# --- Инструменты добычи (GatheringRules, интеграционный проход) ---
	# Тип "tool", слот "tool" (рука героя): надеваются в слот tool через
	# equip() — GatheringRules засчитывает их и из сумки, и из слота;
	# steel_axe работает топором и из слота weapon.
	_def("tool_axe", "Топор лесоруба", "tool", {"tool_tier": 1}, 40,
		"Инструмент: рубит деревья (узлы древесины). Как оружие не используется.", "tool")
	_def("pickaxe_wood", "Деревянная кирка", "tool", {"tool_tier": 1}, 30,
		"Инструмент: добывает камень, руду и кристаллы.", "tool")
	_def("pickaxe_iron", "Железная кирка", "tool", {"tool_tier": 2}, 120,
		"Инструмент: добывает камень, руды, золото и кристаллы.", "tool")
	_def("pickaxe_steel", "Стальная кирка", "tool", {"tool_tier": 3}, 300,
		"Инструмент: самая быстрая кирка.", "tool")
	_def("skinning_knife", "Охотничий нож", "tool", {"tool_tier": 1}, 35,
		"Нож для освежевания туш животных: гончих, ползунов и сталкеров.")
	_def("sickle", "Серп", "tool", {"yield_bonus": 1}, 60,
		"Инструмент: +1 к сбору трав и ягод.", "tool")

	# --- Трофеи монстров и крафт станций (CraftingStations, редо-проход 2) ---
	# items_additions_claude.gd переписан под настоящую сигнатуру _def:
	# все новые предметы — TYPE_RESOURCE (стакаются, продаются), бонусы
	# улучшений upgrade_* лежат в stats словарём и применяются игрой.
	_def("hound_meat", "Окорок гончей", TYPE_RESOURCE, {}, 8,
		"Жилистое, но сытное мясо. Анна варит из него рагу.")
	_def("hound_fang", "Клык гончей", TYPE_RESOURCE, {}, 14,
		"Острый и крепкий. Кузнец делает из него зубчатые лезвия.")
	_def("crawler_gland", "Едкая железа ползуна", TYPE_RESOURCE, {}, 10,
		"Липкая горючая смола. Идёт в факелы, зелья и желе.")
	_def("stalker_claw", "Коготь сталкера", TYPE_RESOURCE, {}, 20,
		"Тонкий, жёсткий, бесшумный. Из такого выходят отмычки.")
	_def("golem_core", "Ядро голема", TYPE_RESOURCE, {}, 40,
		"Тёплый каменный сердечник. Олег вставляет его в броню.")
	_def("miner_lamp", "Лампа рудокопа", TYPE_RESOURCE, {}, 28,
		"Горит сама по себе: внутри тлеет кристалл.")
	_def("reaper_essence", "Эссенция Жнеца", TYPE_RESOURCE, {}, 180,
		"Холодная капля Бездны. Редчайший ингредиент.")
	# Результаты крафта: верстак Тома.
	_def("torch_resin", "Смоляной факел", TYPE_RESOURCE, {}, 6,
		"Горит 8 мин, свет шире на 25%. Применить из сумки.")
	_def("lantern_miner", "Шахтёрский фонарь", TYPE_RESOURCE, {}, 45,
		"20 мин света, радиус ×2. Не гаснет от сквозняков. Применить из сумки.")
	_def("upgrade_handle", "Усиленная рукоять", TYPE_RESOURCE, {"attack_speed_pct": 8}, 60,
		"Улучшение: +8% к скорости атаки навсегда. Применить из сумки.")
	# Результаты крафта: алхимия Анны.
	_def("potion_hp_greater", "Большое зелье лечения", TYPE_RESOURCE, {}, 55,
		"Мгновенно восстанавливает 120 HP.")
	_def("stew_hunter", "Рагу охотника", TYPE_RESOURCE, {}, 40,
		"Лечит 40 HP и даёт +30 к макс. HP на 10 мин.")
	_def("jelly_crawler", "Ягодное желе", TYPE_RESOURCE, {}, 30,
		"+15% к скорости добычи на 10 мин.")
	_def("elixir_deepsight", "Эликсир глубинного зрения", TYPE_RESOURCE, {}, 70,
		"Радиус света ×2 на 5 мин.")
	_def("elixir_abyss", "Эликсир Бездны", TYPE_RESOURCE, {}, 300,
		"+40% урона и 10% вампиризма на 3 мин.")
	# Результаты крафта: кузня Олега.
	_def("lockpick_stalker", "Отмычка сталкера", TYPE_RESOURCE, {}, 25,
		"Вскрывает сундук глубин без ключа. Одноразовая. (Сундуков глубин в игре пока нет.)")
	_def("upgrade_blade_fang", "Клыкастое лезвие", TYPE_RESOURCE, {"damage": 6}, 120,
		"Улучшение: +6 к урону навсегда. Применить из сумки.")
	_def("upgrade_armor_golem", "Големовая вставка", TYPE_RESOURCE, {"defense": 8}, 150,
		"Улучшение: +8 к защите навсегда. Применить из сумки.")
	_def("upgrade_blade_abyss", "Лезвие Бездны", TYPE_RESOURCE, {"damage": 15, "lifesteal_pct": 8}, 600,
		"Улучшение: +15 к урону и 8% вампиризма навсегда. Применить из сумки.")


# ----------------------------------------------------------------------------
# Пример использования (Autoload `Inventory`)
# ----------------------------------------------------------------------------
#   Inventory.inventory_changed.connect(_refresh_bag_ui)
#   Inventory.equipment_changed.connect(_refresh_stats_ui)
#
#   Inventory.add_item("wood", 5)            # добыли дерево
#   Inventory.add_item("iron_sword")         # лут или покупка
#   Inventory.add_item("leather_cap")
#   Inventory.equip("iron_sword")
#   Inventory.equip("leather_cap")
#
#   print(Inventory.get_count("wood"))       # 5
#   print(Inventory.get_equipped("weapon"))  # iron_sword
#   print(Inventory.total_damage_bonus())    # 7
#   print(Inventory.total_defense())         # 1
#
#   Inventory.remove_item("wood", 2)         # потратили на крафт
#   Inventory.unequip("weapon")              # меч вернулся в сумку
#
#   # Сохранение:
#   var f := FileAccess.open("user://save.json", FileAccess.WRITE)
#   f.store_string(JSON.stringify(Inventory.save_data()))
#   f.close()
#
#   # Загрузка (при старте игры):
#   if FileAccess.file_exists("user://save.json"):
#       var d = JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
#       if d is Dictionary:
#           Inventory.load_data(d)
