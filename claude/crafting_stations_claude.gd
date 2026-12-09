class_name CraftingStations
extends RefCounted
## Крафт по станциям. Пример вызова:
##   var r := CraftingStations.craft("lockpick_stalker", CraftingStations.FORGE, Inventory)
## `inventory` передаём явно (обычно это Autoload Inventory) — так модуль легко тестировать.
## Ожидаемый API: get_count(id) -> int, add_item(id, amount), remove_item(id, amount).

const WORKBENCH := "workbench"  # Том: дерево, свет, снаряжение
const ALCHEMY := "alchemy"      # Анна: зелья и еда
const FORGE := "forge"          # Олег: металл и улучшения

const STATION_NAMES := {
	WORKBENCH: "Верстак Тома",
	ALCHEMY: "Алхимия Анны",
	FORGE: "Кузня Олега",
}

# id рецепта, станция, ингредиенты, результат (+count), эффект
const RECIPES := {
	# ── ВЕРСТАК ТОМА ─────────────────────────────────────────
	"torch_resin": {
		"station": WORKBENCH,
		"ingredients": {"wood": 2, "crawler_gland": 1},
		"result": "torch_resin", "count": 3,
		"effect": "Горит 8 мин вместо 3, свет +25%",
	},
	"lantern_miner": {
		"station": WORKBENCH,
		"ingredients": {"wood": 3, "crystal": 1, "miner_lamp": 1},
		"result": "lantern_miner", "count": 1,
		"effect": "20 мин света, радиус ×2",
	},
	"upgrade_handle": {
		"station": WORKBENCH,
		"ingredients": {"wood": 2, "leather": 2, "stalker_claw": 1},
		"result": "upgrade_handle", "count": 1,
		"effect": "Оружие: +8% скорость атаки",
	},

	# ── АЛХИМИЯ АННЫ ─────────────────────────────────────────
	"potion_hp_greater": {
		"station": ALCHEMY,
		"ingredients": {"herb": 3, "berry": 1, "crawler_gland": 1},
		"result": "potion_hp_greater", "count": 1,
		"effect": "Лечит 120 HP",
	},
	"stew_hunter": {
		"station": ALCHEMY,
		"ingredients": {"hound_meat": 2, "herb": 1, "berry": 2},
		"result": "stew_hunter", "count": 1,
		"effect": "Лечит 40 HP, +30 макс. HP и +20% рег на 10 мин",
	},
	"jelly_crawler": {
		"station": ALCHEMY,
		"ingredients": {"berry": 3, "crawler_gland": 1},
		"result": "jelly_crawler", "count": 2,
		"effect": "+15% скорость добычи на 10 мин",
	},
	"elixir_deepsight": {
		"station": ALCHEMY,
		"ingredients": {"herb": 2, "crystal": 1, "miner_lamp": 1},
		"result": "elixir_deepsight", "count": 1,
		"effect": "Радиус света ×2 на 5 мин, подсветка руды и сундуков",
	},
	"elixir_abyss": {
		"station": ALCHEMY,
		"ingredients": {"herb": 3, "crystal": 2, "reaper_essence": 1},
		"result": "elixir_abyss", "count": 1,
		"effect": "+40% урона, 10% вампиризма на 3 мин",
	},

	# ── КУЗНЯ ОЛЕГА ──────────────────────────────────────────
	"lockpick_stalker": {
		"station": FORGE,
		"ingredients": {"ore": 1, "stalker_claw": 1},
		"result": "lockpick_stalker", "count": 2,
		"effect": "Вскрывает сундук глубин, одноразовая",
	},
	"upgrade_blade_fang": {
		"station": FORGE,
		"ingredients": {"ore": 3, "stone": 1, "hound_fang": 2},
		"result": "upgrade_blade_fang", "count": 1,
		"effect": "Оружие: +6 атаки",
	},
	"upgrade_armor_golem": {
		"station": FORGE,
		"ingredients": {"ore": 4, "stone": 3, "golem_core": 1},
		"result": "upgrade_armor_golem", "count": 1,
		"effect": "Броня: +8 защиты",
	},
	"upgrade_blade_abyss": {
		"station": FORGE,
		"ingredients": {"ore": 4, "gold_ore": 2, "crystal": 2, "reaper_essence": 1},
		"result": "upgrade_blade_abyss", "count": 1,
		"effect": "Оружие: +15 атаки и 8% вампиризма",
	},

	# ── СТАРЫЕ РЕЦЕПТЫ CraftingSystem (бывший крафт у Марты) ──
	"health_potion": {
		"station": ALCHEMY,
		"ingredients": {"herb": 2, "berry": 1},
		"result": "health_potion", "count": 1,
		"effect": "Восстанавливает 40 HP",
	},
	"greater_potion": {
		"station": ALCHEMY,
		"ingredients": {"herb": 3, "crystal": 1},
		"result": "greater_potion", "count": 1,
		"effect": "Восстанавливает 100 HP",
	},
	"battle_elixir": {
		"station": ALCHEMY,
		"ingredients": {"berry": 3, "crystal": 1},
		"result": "battle_elixir", "count": 1,
		"effect": "+5 к урону на 60 секунд",
	},
	"leather_vest": {
		"station": WORKBENCH,
		"ingredients": {"leather": 4},
		"result": "leather_vest", "count": 1,
		"effect": "Броня из кожи",
	},
}


## Список id рецептов станции — для меню у NPC.
static func recipes_for_station(station: String) -> Array[String]:
	var out: Array[String] = []
	for id in RECIPES:
		if RECIPES[id]["station"] == station:
			out.append(id)
	return out


## Для сообщений игроку: имя — из базы Inventory (autoload проекта).
static func item_name(item_id: String) -> String:
	var info := Inventory.get_item_info(item_id)
	if info.is_empty():
		return item_id
	return String(info.get("name", item_id))


## Можно ли скрафтить. Возвращает {ok, reason}; при нехватке ещё {missing: {id: сколько не хватает}}.
static func can_craft(recipe_id: String, station: String, inventory) -> Dictionary:
	var recipe: Dictionary = RECIPES.get(recipe_id, {})
	if recipe.is_empty():
		return {"ok": false, "reason": "Неизвестный рецепт."}
	if recipe["station"] != station:
		return {"ok": false, "reason": "Это делают не здесь: ищите «%s»." % STATION_NAMES[recipe["station"]]}

	var missing := {}
	for item_id in recipe["ingredients"]:
		var lack: int = int(recipe["ingredients"][item_id]) - int(inventory.get_count(item_id))
		if lack > 0:
			missing[item_id] = lack
	if not missing.is_empty():
		var parts: PackedStringArray = []
		for item_id in missing:
			parts.append("%s ×%d" % [item_name(item_id), missing[item_id]])
		return {"ok": false, "reason": "Не хватает: " + ", ".join(parts), "missing": missing}

	return {"ok": true, "reason": ""}


## Атомарный крафт: либо ингредиенты списаны и результат выдан, либо инвентарь как был.
static func craft(recipe_id: String, station: String, inventory) -> Dictionary:
	var check := can_craft(recipe_id, station, inventory)
	if not check["ok"]:
		return {"ok": false, "result_id": "", "reason": check["reason"]}

	var recipe: Dictionary = RECIPES[recipe_id]
	var need: Dictionary = recipe["ingredients"]
	var result_id: String = recipe["result"]
	var count: int = recipe["count"]

	# Снимок «до»
	var snapshot := {}
	for item_id in need:
		snapshot[item_id] = int(inventory.get_count(item_id))
	var result_before: int = int(inventory.get_count(result_id))

	# Сначала списываем (освобождаем места в сумке), потом выдаём результат
	var failed := false
	for item_id in need:
		if not _not_false(inventory.remove_item(item_id, need[item_id])):
			failed = true
			break
	if not failed:
		failed = not _not_false(inventory.add_item(result_id, count))

	# Проверка по факту, не по возвращаемым значениям
	if not failed:
		for item_id in need:
			if int(inventory.get_count(item_id)) != snapshot[item_id] - int(need[item_id]):
				failed = true
		if int(inventory.get_count(result_id)) != result_before + count:
			failed = true

	if failed:
		_rollback(inventory, recipe, snapshot, result_before)
		return {"ok": false, "result_id": "", "reason": "Не удалось скрафтить (сумка полна?). Ничего не потрачено."}

	return {"ok": true, "result_id": result_id, "count": count, "reason": ""}


# add_item/remove_item могут возвращать bool или ничего: ошибкой считаем только явный false.
static func _not_false(r) -> bool:
	return not (r is bool and r == false)


static func _rollback(inventory, recipe: Dictionary, snapshot: Dictionary, result_before: int) -> void:
	# 1) убрать лишний результат (освобождает место)
	var extra: int = int(inventory.get_count(recipe["result"])) - result_before
	if extra > 0:
		inventory.remove_item(recipe["result"], extra)
	# 2) вернуть списанные ингредиенты
	for item_id in snapshot:
		var lost: int = snapshot[item_id] - int(inventory.get_count(item_id))
		if lost > 0:
			inventory.add_item(item_id, lost)
