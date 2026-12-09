class_name ItemCatalogCore
extends RefCounted

## Центральный реестр расширенных предметов (Части 2..9: 950 предметов).
## Обеспечивает:
##  - безопасную регистрацию в Inventory без нарушения контракта kind/slot/save;
##  - хранение расширенных метаданных (категория, тир F..S, яд, резисты, цвет иконки);
##  - кэширование базовых иконок + цветовых тинтов для Android (минимальный расход RAM).

const VALID_KINDS: Array[String] = ["resource", "weapon", "armor", "tool"]
const VALID_SLOTS: Array[String] = ["weapon", "tool", "helmet", "chest", "shield"]
const RANK_TITLES: Array[String] = ["F", "E", "D", "C", "B", "A", "S"]

## Базовые существующие иконки категорий (берутся из ресурсов проекта).
const BASE_ICONS: Dictionary = {
	"weapon": "res://assets/icons/simple_sword.png",
	"armor_helmet": "res://assets/icons/shield.png",
	"armor_chest": "res://assets/icons/shield.png",
	"armor_shield": "res://assets/icons/shield.png",
	"pickaxe": "res://assets/icons/gold.png",
	"axe": "res://assets/icons/gold.png",
	"ore": "res://assets/icons/gold.png",
	"mineral": "res://assets/icons/gold.png",
	"herb": "res://assets/icons/gold.png",
	"potion": "res://assets/icons/gold.png",
	"misc": "res://assets/icons/gold.png",
}

## Цвета тинтов по редкости / тиру (0..6 = F..S).
const TIER_TINTS: Array[Color] = [
	Color(0.86, 0.84, 0.78, 1.0), # F — обычное
	Color(0.68, 0.92, 0.64, 1.0), # E — крепкое
	Color(0.56, 0.82, 1.00, 1.0), # D — редкое
	Color(0.76, 0.58, 1.00, 1.0), # C — эпическое
	Color(1.00, 0.78, 0.34, 1.0), # B — мастерское
	Color(1.00, 0.46, 0.34, 1.0), # A — легендарное
	Color(0.95, 0.35, 0.88, 1.0), # S — мифическое
]

## Хранилища зарегистрированных пакетов.
static var _meta: Dictionary = {}             # item_id -> расширенная карточка
static var _by_category: Dictionary = {}      # category (String) -> Array[String]
static var _registered_packs: Dictionary = {} # pack_name -> int (количество)
static var _icon_cache: Dictionary = {}       # "path|hex" -> Texture2D


## Сброс реестра (удобно для автотестов).
static func clear_registry() -> void:
	_meta.clear()
	_by_category.clear()
	_registered_packs.clear()


## Регистрирует массив описаний предметов в Inventory и локальный индекс метаданных.
## Формат записи: {id, name, kind, stats, price, desc, slot, category, tier, tint, icon_key, ...}
static func register_pack(pack_name: String, items: Array, inventory: Node) -> Dictionary:
	var added: int = 0
	var skipped: int = 0
	var errors: Array[String] = []

	for raw_var: Variant in items:
		if not (raw_var is Dictionary):
			errors.append("[%s] Элемент не является Dictionary" % pack_name)
			skipped += 1
			continue
		var item: Dictionary = raw_var
		var err: String = _validate_entry(item)
		if err != "":
			errors.append("[%s] %s" % [pack_name, err])
			skipped += 1
			continue

		var id: String = String(item["id"])
		var kind: String = String(item["kind"])
		var slot: String = String(item.get("slot", ""))
		# По правилам InventorySystem инструменты (kind=tool) кладутся без обязательного slot либо с "tool"
		var def_slot: String = "" if kind == "resource" else ("" if kind == "tool" and slot == "" else slot)

		if inventory != null:
			var existing: Dictionary = inventory.get_item_info(id)
			if not existing.is_empty():
				errors.append("[%s] Дубликат ID '%s' уже есть в Inventory" % [pack_name, id])
				skipped += 1
				continue
			inventory.call(
				"_def",
				id,
				String(item["name"]),
				kind,
				Dictionary(item.get("stats", {})).duplicate(true),
				int(item["price"]),
				String(item["desc"]),
				def_slot
			)

		var cat: String = String(item.get("category", kind))
		var tier: int = clampi(int(item.get("tier", 0)), 0, TIER_TINTS.size() - 1)
		var tint: Color = Color(item.get("tint", TIER_TINTS[tier]))
		var icon_key: String = String(item.get("icon_key", cat))

		var meta_rec: Dictionary = item.duplicate(true)
		meta_rec["category"] = cat
		meta_rec["tier"] = tier
		meta_rec["rank_name"] = RANK_TITLES[tier]
		meta_rec["tint"] = tint
		meta_rec["icon_key"] = icon_key
		meta_rec["pack"] = pack_name

		_meta[id] = meta_rec
		if not _by_category.has(cat):
			_by_category[cat] = []
		(_by_category[cat] as Array).append(id)
		added += 1

	_registered_packs[pack_name] = int(_registered_packs.get(pack_name, 0)) + added
	return {"added": added, "skipped": skipped, "errors": errors}


## Мета одного предмета (пусто — нет в реестре).
## Имя get_item_meta, а не get_meta: нативный Object.get_meta занят движком,
## своё переопределение с другой сигнатурой парсер отклоняет.
static func get_item_meta(item_id: String) -> Dictionary:
	return Dictionary(_meta.get(item_id, {}))


static func get_ids_by_category(category: String) -> Array:
	return Array(_by_category.get(category, [])).duplicate()


static func get_all_categories() -> Array[String]:
	var out: Array[String] = []
	for k: Variant in _by_category.keys():
		out.append(String(k))
	out.sort()
	return out


static func get_total_registered() -> int:
	return _meta.size()


## Возвращает путь к базовой иконке и цвет тинта для UI (без создания 950 PNG).
## Сначала — точная иконка предмета из GuildData.ICONS (каталог 410, assets/icons_new/),
## затем старая заглушка по icon_key (BASE_ICONS).
static func get_visual(item_id: String) -> Dictionary:
	var rec: Dictionary = _meta.get(item_id, {})
	var tint: Color = Color(rec.get("tint", Color.WHITE)) if not rec.is_empty() else Color.WHITE
	var gpath: String = GuildData.icon_for(item_id)
	if gpath != "" and ResourceLoader.exists(gpath):
		return {"path": gpath, "tint": tint}
	if rec.is_empty():
		return {"path": "res://assets/icons/gold.png", "tint": Color.WHITE}
	var key: String = String(rec.get("icon_key", "misc"))
	var path: String = String(BASE_ICONS.get(key, BASE_ICONS["misc"]))
	if not ResourceLoader.exists(path):
		path = "res://assets/icons/gold.png"
	return {"path": path, "tint": tint}


## Считает суммарное сопротивление яду со всей надетой брони героя (0.0..0.85).
static func get_equipped_poison_resist(inventory: Node) -> float:
	if inventory == null:
		return 0.0
	var total: float = 0.0
	for slot: String in ["helmet", "chest", "shield"]:
		var item_id: String = String(inventory.get_equipped(slot))
		if item_id != "" and _meta.has(item_id):
			total += float(_meta[item_id].get("poison_resist", 0.0))
	return clampf(total, 0.0, PoisonSystem.MAX_RESIST)


## Возвращает параметры яда надетого оружия (для вызова PoisonSystem.apply_poison_to_monster).
static func get_equipped_weapon_poison(inventory: Node) -> Dictionary:
	if inventory == null:
		return {}
	var wid: String = String(inventory.get_equipped("weapon"))
	if wid == "" or not _meta.has(wid):
		return {}
	var rec: Dictionary = _meta[wid]
	var chance: float = float(rec.get("poison_chance", 0.0))
	if chance <= 0.0:
		return {}
	return {
		"chance": chance,
		"dps": float(rec.get("poison_dps", 3.0)),
		"duration": float(rec.get("poison_duration", 4.0)),
		"stacks": int(rec.get("poison_stacks", 1)),
	}


static func _validate_entry(item: Dictionary) -> String:
	var id: String = String(item.get("id", "")).strip_edges()
	if id == "":
		return "Пустой id предмета"
	var title: String = String(item.get("name", "")).strip_edges()
	if title == "":
		return "У '%s' пустое русское название" % id
	var kind: String = String(item.get("kind", ""))
	if not VALID_KINDS.has(kind):
		return "У '%s' недопустимый kind='%s' (разрешены %s)" % [id, kind, ", ".join(VALID_KINDS)]
	var price: int = int(item.get("price", 0))
	if price <= 0:
		return "У '%s' цена должна быть >= 1 (сейчас %d)" % [id, price]
	var slot: String = String(item.get("slot", ""))
	if kind == "weapon" and slot != "weapon":
		return "У оружия '%s' должен быть slot='weapon'" % id
	if kind == "armor" and not ["helmet", "chest", "shield"].has(slot):
		return "У брони '%s' недопустимый slot='%s'" % [id, slot]
	if slot != "" and not VALID_SLOTS.has(slot):
		return "У '%s' неизвестный slot='%s'" % [id, slot]
	var desc: String = String(item.get("desc", "")).strip_edges()
	if desc == "":
		return "У '%s' пустое описание" % id
	return ""
