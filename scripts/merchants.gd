extends Node

## Система специализированных торговцев и дневных лимитов для «Гильдии авантюристов».
## Вся торговля проходит через шину Events:
##   Вход:  trade_buy_requested(merchant_id: StringName, item_id: StringName)
##          trade_sell_requested(merchant_id: StringName, item_id: StringName)
##          trade_sell_all_requested(merchant_id: StringName)
##          day_started (0 или 1 аргумент)
##   Выход: item_bought(merchant_id, item_id, price) — 3 аргумента, как в настоящей шине
##          item_sold(merchant_id, item_id, price) — цена за единицу
##          trade_rejected(merchant_id, item_id, reason: StringName)
## (Интеграционная адаптация Muse: в исходном файле Gemini эмитты были
## 4-аргументными, а trade_rejected — одноаргументным; шина Events — 3 аргумента.)

const RANK_NAMES: Array[String] = ["F", "E", "D", "C", "B", "A", "S"]
const RANK_INDEX: Dictionary = {
	"F": 0,
	"E": 1,
	"D": 2,
	"C": 3,
	"B": 4,
	"A": 5,
	"S": 6,
}

## Реестр торговцев и жителей деревни (у старосты can_trade = false).
## stock: Array[Dictionary] -> {"id": StringName, "rank": String, "daily_limit": int (0 = без лимита)}
## buyback_items: Array[StringName] -> какие предметы житель готов выкупать
## daily_buyback_limit: int -> максимум штук, которые житель выкупит у игрока за один день
const MERCHANTS: Dictionary = {
	&"oleg": {
		"id": &"oleg",
		"name": "Олег",
		"title": "Кузнец — Оружие",
		"category": &"weapon",
		"can_trade": true,
		"post": Vector2i(59, 21),
		"house": &"oleg_house",
		"daily_buyback_limit": 8,
		"stock": [
			{"id": &"wooden_sword", "rank": "F", "daily_limit": 0},
			{"id": &"hunter_bow", "rank": "E", "daily_limit": 0},
			{"id": &"iron_sword", "rank": "E", "daily_limit": 0},
			{"id": &"steel_axe", "rank": "D", "daily_limit": 0},
			{"id": &"mithril_sword", "rank": "B", "daily_limit": 0},
			{"id": &"obsidian_blade", "rank": "A", "daily_limit": 0},
		],
		"buyback_items": [
			&"wooden_sword", &"hunter_bow", &"iron_sword", &"steel_axe",
			&"mithril_sword", &"obsidian_blade",
			&"ore", &"crystal", &"hound_fang", &"stalker_claw",
			&"upgrade_handle", &"upgrade_blade_fang", &"upgrade_blade_abyss",
		],
	},
	&"boris": {
		"id": &"boris",
		"name": "Борис",
		"title": "Сторож — Броня и щиты",
		"category": &"armor",
		"can_trade": true,
		"post": Vector2i(44, 24),
		"house": &"boris_house",
		"daily_buyback_limit": 8,
		"stock": [
			{"id": &"leather_cap", "rank": "F", "daily_limit": 0},
			{"id": &"wooden_shield", "rank": "F", "daily_limit": 0},
			{"id": &"leather_vest", "rank": "F", "daily_limit": 0},
			{"id": &"iron_helmet", "rank": "E", "daily_limit": 0},
			{"id": &"iron_shield", "rank": "E", "daily_limit": 0},
			{"id": &"chainmail", "rank": "E", "daily_limit": 0},
			{"id": &"steel_helmet", "rank": "D", "daily_limit": 0},
			{"id": &"tower_shield", "rank": "D", "daily_limit": 0},
			{"id": &"steel_plate", "rank": "D", "daily_limit": 0},
			{"id": &"mithril_helmet", "rank": "B", "daily_limit": 0},
			{"id": &"mithril_chainmail", "rank": "B", "daily_limit": 0},
			{"id": &"obsidian_shield", "rank": "A", "daily_limit": 0},
			{"id": &"obsidian_plate", "rank": "A", "daily_limit": 0},
		],
		"buyback_items": [
			&"leather_cap", &"wooden_shield", &"leather_vest",
			&"iron_helmet", &"iron_shield", &"chainmail",
			&"steel_helmet", &"tower_shield", &"steel_plate",
			&"mithril_helmet", &"mithril_chainmail",
			&"obsidian_shield", &"obsidian_plate",
			&"leather", &"golem_core", &"upgrade_armor_golem",
		],
	},
	&"tom": {
		"id": &"tom",
		"name": "Том",
		"title": "Плотник — Инструменты",
		"category": &"tool",
		"can_trade": true,
		"post": Vector2i(74, 46),
		"house": &"tom_house",
		"daily_buyback_limit": 15,
		"stock": [
			{"id": &"torch_resin", "rank": "F", "daily_limit": 0},
			{"id": &"pickaxe_wood", "rank": "F", "daily_limit": 0},
			{"id": &"skinning_knife", "rank": "F", "daily_limit": 0},
			{"id": &"tool_axe", "rank": "F", "daily_limit": 0},
			{"id": &"sickle", "rank": "E", "daily_limit": 0},
			{"id": &"pickaxe_iron", "rank": "E", "daily_limit": 0},
			{"id": &"lantern_miner", "rank": "D", "daily_limit": 0},
			{"id": &"pickaxe_steel", "rank": "D", "daily_limit": 0},
		],
		"buyback_items": [
			&"pickaxe_wood", &"tool_axe", &"sickle", &"pickaxe_iron", &"pickaxe_steel",
			&"wood", &"stone", &"torch_resin", &"lantern_miner",
			&"lockpick_stalker", &"miner_lamp", &"upgrade_handle",
		],
	},
	&"marta": {
		"id": &"marta",
		"name": "Марта",
		"title": "Торговка — Ресурсы",
		"category": &"resource",
		"can_trade": true,
		"post": Vector2i(45, 33),
		"house": &"marta_house",
		"daily_buyback_limit": 40,
		"stock": [
			{"id": &"wood", "rank": "F", "daily_limit": 0},
			{"id": &"berry", "rank": "F", "daily_limit": 0},
			{"id": &"herb", "rank": "F", "daily_limit": 0},
			{"id": &"stone", "rank": "E", "daily_limit": 0},
			{"id": &"ore", "rank": "E", "daily_limit": 0},
			{"id": &"leather", "rank": "E", "daily_limit": 0},
			{"id": &"crystal", "rank": "C", "daily_limit": 3},
			{"id": &"gold_ore", "rank": "C", "daily_limit": 2},
		],
		"buyback_items": [
			&"wood", &"stone", &"ore", &"herb",
			&"berry", &"leather", &"crystal", &"gold_ore",
		],
	},
	&"anna": {
		"id": &"anna",
		"name": "Анна",
		"title": "Травница — Расходники",
		"category": &"consumable",
		"can_trade": true,
		"post": Vector2i(61, 49),
		"house": &"anna_house",
		"daily_buyback_limit": 25,
		"stock": [
			{"id": &"health_potion", "rank": "F", "daily_limit": 0},
			{"id": &"stew_hunter", "rank": "F", "daily_limit": 0},
			{"id": &"jelly_crawler", "rank": "E", "daily_limit": 0},
			{"id": &"battle_elixir", "rank": "E", "daily_limit": 0},
			{"id": &"greater_potion", "rank": "D", "daily_limit": 0},
			{"id": &"elixir_deepsight", "rank": "D", "daily_limit": 0},
			{"id": &"elixir_abyss", "rank": "A", "daily_limit": 0},
		],
		"buyback_items": [
			&"health_potion", &"greater_potion", &"potion_hp_greater",
			&"battle_elixir", &"stew_hunter", &"jelly_crawler",
			&"elixir_deepsight", &"elixir_abyss",
			&"herb", &"berry", &"hound_meat", &"crawler_gland",
		],
	},
	&"edward": {
		"id": &"edward",
		"name": "Эдвард",
		"title": "Глава гильдии — Скупка добычи",
		"category": &"guild_buyback",
		"can_trade": true,
		"post": Vector2i(10, 3),
		"house": &"guild_interior",
		"daily_buyback_limit": 6,
		"stock": [],
		"buyback_items": [
			&"gold_ore", &"hound_fang", &"stalker_claw",
			&"golem_core", &"miner_lamp", &"reaper_essence",
		],
	},
	&"elder": {
		"id": &"elder",
		"name": "Фёдор",
		"title": "Староста Осколья",
		"category": &"none",
		"can_trade": false,
		"post": Vector2i(42, 50),
		"house": &"elder_house",
		"daily_buyback_limit": 0,
		"stock": [],
		"buyback_items": [],
	},
}

## Счётчики за текущие игровые сутки (сбрасываются по Events.day_started).
var _daily_buyback_used: Dictionary = {}  # StringName(merchant_id) -> int
var _daily_stock_bought: Dictionary = {}  # StringName(merchant_id) -> {StringName(item_id): int}

var _gold_getter: Callable = Callable()
var _gold_setter: Callable = Callable()
var _rank_getter: Callable = Callable()


func _ready() -> void:
	_connect_events()


## Позволяет main.gd явно передать доступ к золоту и рангу гильдии.
## Если не вызывать, система попробует найти свойства gold / guild_system на current_scene.
func setup(gold_getter: Callable, gold_setter: Callable, rank_getter: Callable) -> void:
	_gold_getter = gold_getter
	_gold_setter = gold_setter
	_rank_getter = rank_getter


## Бонусы древа навыков (кэш по skill_bonuses_changed): цены и лимит выкупа.
var _sell_bonus_pct: float = 0.0
var _buy_discount_pct: float = 0.0
var _buyback_limit_add: int = 0


func _on_skill_bonuses_changed(bonuses: Dictionary) -> void:
	_sell_bonus_pct = float(bonuses.get(&"sell_bonus_pct", 0.0))
	_buy_discount_pct = float(bonuses.get(&"buy_discount_pct", 0.0))
	_buyback_limit_add = int(float(bonuses.get(&"buyback_limit_add", 0.0)))


func _connect_events() -> void:
	var events := _get_events()
	if events == null:
		return
	if events.has_signal(&"trade_buy_requested") and not events.is_connected(&"trade_buy_requested", _on_trade_buy_requested):
		events.connect(&"trade_buy_requested", _on_trade_buy_requested)
	if events.has_signal(&"trade_sell_requested") and not events.is_connected(&"trade_sell_requested", _on_trade_sell_requested):
		events.connect(&"trade_sell_requested", _on_trade_sell_requested)
	if events.has_signal(&"trade_sell_all_requested") and not events.is_connected(&"trade_sell_all_requested", _on_trade_sell_all_requested):
		events.connect(&"trade_sell_all_requested", _on_trade_sell_all_requested)
	if events.has_signal(&"day_started") and not events.is_connected(&"day_started", _on_day_started):
		events.connect(&"day_started", _on_day_started)
	if events.has_signal(&"skill_bonuses_changed") and not events.is_connected(&"skill_bonuses_changed", _on_skill_bonuses_changed):
		events.connect(&"skill_bonuses_changed", _on_skill_bonuses_changed)


func reset_daily_limits() -> void:
	_daily_buyback_used.clear()
	_daily_stock_bought.clear()


func has_merchant(merchant_id: StringName) -> bool:
	return MERCHANTS.has(merchant_id)


func get_merchant_info(merchant_id: StringName) -> Dictionary:
	if not MERCHANTS.has(merchant_id):
		return {}
	return MERCHANTS[merchant_id].duplicate(true)


func get_all_merchants() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for merchant_id: StringName in MERCHANTS.keys():
		result.append(MERCHANTS[merchant_id].duplicate(true))
	return result


## Полная цена покупки у торговца (с учётом скидки древа buy_discount_pct).
## Потолок скидки 0.25 (аудит part 2): суммарно древо даёт до 0.37, а без
## потолка связка «скидка 37% + выкуп 47%» печатала золото (мифрил: 756 -> 882).
func get_buy_price(item_id: StringName) -> int:
	var info := _get_item_info(item_id)
	if info.is_empty():
		return 0
	var base := int(info.get("price", 0))
	var disc := minf(_buy_discount_pct, 0.25)
	if disc > 0.0:
		return maxi(1, roundi(float(base) * (1.0 - disc)))
	return maxi(1, base)


## Цена выкупа у игрока: половина базовой цены (+ бонус древа sell_bonus_pct), минимум 1.
## Потолок бонуса 0.40 + инвариант: при цене покупки > 1 выкуп всегда <= buy - 1,
## иначе покупка и тут же продажа тому же торговцу даёт прибыль (аудит part 2).
func get_sell_price(item_id: StringName) -> int:
	var info := _get_item_info(item_id)
	if info.is_empty():
		return 0
	var base_price := int(info.get("price", 0))
	var bonus := minf(_sell_bonus_pct, 0.40)
	var raw := int(floor(float(base_price) * 0.5 * (1.0 + bonus)))
	var buy_p := get_buy_price(item_id)
	if buy_p > 1:
		raw = mini(raw, buy_p - 1)
	return maxi(1, raw)


func can_merchant_buy_item(merchant_id: StringName, item_id: StringName) -> bool:
	if not MERCHANTS.has(merchant_id):
		return false
	var merchant: Dictionary = MERCHANTS[merchant_id]
	if not bool(merchant.get("can_trade", false)):
		return false
	var accepted: Array = merchant.get("buyback_items", [])
	return accepted.has(item_id)


func get_remaining_buyback(merchant_id: StringName) -> int:
	if not MERCHANTS.has(merchant_id):
		return 0
	# Лимит жителя + бонус древа buyback_limit_add (персональные лимиты стока
	# по товарам — daily_limit в stock — бонус НЕ трогает).
	var limit := int(MERCHANTS[merchant_id].get("daily_buyback_limit", 0)) + _buyback_limit_add
	var used := int(_daily_buyback_used.get(merchant_id, 0))
	return maxi(0, limit - used)


## Возвращает остаток дневного запаса товара; -1 означает «без лимита».
func get_remaining_stock(merchant_id: StringName, item_id: StringName) -> int:
	var entry := _find_stock_entry(merchant_id, item_id)
	if entry.is_empty():
		return 0
	var daily_limit := int(entry.get("daily_limit", 0))
	if daily_limit <= 0:
		return -1
	var bought_map: Dictionary = _daily_stock_bought.get(merchant_id, {})
	var bought := int(bought_map.get(item_id, 0))
	return maxi(0, daily_limit - bought)


## Подготовленный список ассортимента для окна торговли (TradeWindow).
func get_shop_items(merchant_id: StringName, player_rank: int = -1) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not MERCHANTS.has(merchant_id):
		return result
	var effective_rank := player_rank if player_rank >= 0 else _get_player_rank()
	var merchant: Dictionary = MERCHANTS[merchant_id]
	var stock: Array = merchant.get("stock", [])

	for entry_var: Variant in stock:
		var entry: Dictionary = entry_var
		var item_id: StringName = entry["id"]
		var info := _get_item_info(item_id)
		if info.is_empty():
			continue
		var rank_str: String = String(entry.get("rank", "F"))
		var req_rank: int = int(RANK_INDEX.get(rank_str, 0))
		result.append({
			"id": String(item_id),
			"name": String(info.get("name", "")),
			"type": String(info.get("type", "")),
			"desc": String(info.get("desc", "")),
			"stats": info.get("stats", {}),
			"price": get_buy_price(item_id),
			"required_rank": req_rank,
			"rank_name": rank_str,
			"locked": effective_rank < req_rank,
			"daily_limit": int(entry.get("daily_limit", 0)),
			"stock_left": get_remaining_stock(merchant_id, item_id),
		})
	return result


func save_data() -> Dictionary:
	var buyback_serialized: Dictionary = {}
	for m_id: StringName in _daily_buyback_used.keys():
		buyback_serialized[String(m_id)] = int(_daily_buyback_used[m_id])

	var stock_serialized: Dictionary = {}
	for m_id: StringName in _daily_stock_bought.keys():
		var item_map: Dictionary = {}
		var inner: Dictionary = _daily_stock_bought[m_id]
		for item_id: StringName in inner.keys():
			item_map[String(item_id)] = int(inner[item_id])
		stock_serialized[String(m_id)] = item_map

	return {
		"daily_buyback_used": buyback_serialized,
		"daily_stock_bought": stock_serialized,
	}


func load_data(data: Dictionary) -> void:
	reset_daily_limits()
	var buyback_raw: Variant = data.get("daily_buyback_used", {})
	if buyback_raw is Dictionary:
		for m_key: Variant in buyback_raw.keys():
			_daily_buyback_used[StringName(String(m_key))] = int(buyback_raw[m_key])

	var stock_raw: Variant = data.get("daily_stock_bought", {})
	if stock_raw is Dictionary:
		for m_key: Variant in stock_raw.keys():
			var m_id := StringName(String(m_key))
			var inner_raw: Variant = stock_raw[m_key]
			if inner_raw is Dictionary:
				var item_map: Dictionary = {}
				for i_key: Variant in inner_raw.keys():
					item_map[StringName(String(i_key))] = int(inner_raw[i_key])
				_daily_stock_bought[m_id] = item_map


# --- Обработчики шины Events ---

func _on_day_started(_day: int = 0) -> void:
	reset_daily_limits()


func _on_trade_buy_requested(merchant_id: StringName, item_id: StringName) -> void:
	if not MERCHANTS.has(merchant_id):
		_reject(merchant_id, item_id, &"not_accepted")
		return
	var merchant: Dictionary = MERCHANTS[merchant_id]
	if not bool(merchant.get("can_trade", false)):
		_reject(merchant_id, item_id, &"not_accepted")
		return

	var stock_entry := _find_stock_entry(merchant_id, item_id)
	if stock_entry.is_empty():
		_reject(merchant_id, item_id, &"not_accepted")
		return

	var req_rank_name: String = String(stock_entry.get("rank", "F"))
	var req_rank: int = int(RANK_INDEX.get(req_rank_name, 0))
	if _get_player_rank() < req_rank:
		_reject(merchant_id, item_id, &"rank")
		return

	var remaining_stock := get_remaining_stock(merchant_id, item_id)
	if remaining_stock == 0:
		_reject(merchant_id, item_id, &"daily_limit")
		return

	var inv := _get_inventory()
	if inv == null:
		_reject(merchant_id, item_id, &"not_accepted")
		return

	var price := get_buy_price(item_id)
	if price <= 0:
		_reject(merchant_id, item_id, &"not_accepted")
		return

	var current_gold := _get_player_gold()
	if current_gold < price:
		_reject(merchant_id, item_id, &"gold")
		return

	if not inv.add_item(String(item_id), 1):
		_reject(merchant_id, item_id, &"not_accepted")
		return

	_set_player_gold(current_gold - price)
	if int(stock_entry.get("daily_limit", 0)) > 0:
		var bought_map: Dictionary = _daily_stock_bought.get(merchant_id, {})
		bought_map[item_id] = int(bought_map.get(item_id, 0)) + 1
		_daily_stock_bought[merchant_id] = bought_map

	_emit_event(&"item_bought", [merchant_id, item_id, price])


func _on_trade_sell_requested(merchant_id: StringName, item_id: StringName) -> void:
	if not MERCHANTS.has(merchant_id):
		_reject(merchant_id, item_id, &"not_accepted")
		return
	var merchant: Dictionary = MERCHANTS[merchant_id]
	if not bool(merchant.get("can_trade", false)) or int(merchant.get("daily_buyback_limit", 0)) <= 0:
		_reject(merchant_id, item_id, &"not_accepted")
		return

	if not can_merchant_buy_item(merchant_id, item_id):
		_reject(merchant_id, item_id, &"not_accepted")
		return

	if get_remaining_buyback(merchant_id) <= 0:
		_reject(merchant_id, item_id, &"daily_limit")
		return

	var inv := _get_inventory()
	if inv == null:
		_reject(merchant_id, item_id, &"not_accepted")
		return

	if int(inv.get_count(String(item_id))) < 1:
		_reject(merchant_id, item_id, &"not_accepted")
		return

	var payout := get_sell_price(item_id)
	if payout <= 0:
		_reject(merchant_id, item_id, &"not_accepted")
		return

	if not inv.remove_item(String(item_id), 1):
		_reject(merchant_id, item_id, &"not_accepted")
		return

	_daily_buyback_used[merchant_id] = int(_daily_buyback_used.get(merchant_id, 0)) + 1
	_set_player_gold(_get_player_gold() + payout)
	_emit_event(&"item_sold", [merchant_id, item_id, payout])


func _on_trade_sell_all_requested(merchant_id: StringName) -> void:
	if not MERCHANTS.has(merchant_id):
		_reject(merchant_id, &"", &"not_accepted")
		return
	var merchant: Dictionary = MERCHANTS[merchant_id]
	if not bool(merchant.get("can_trade", false)) or int(merchant.get("daily_buyback_limit", 0)) <= 0:
		_reject(merchant_id, &"", &"not_accepted")
		return

	var remaining := get_remaining_buyback(merchant_id)
	if remaining <= 0:
		_reject(merchant_id, &"", &"daily_limit")
		return

	var inv := _get_inventory()
	if inv == null:
		_reject(merchant_id, &"", &"not_accepted")
		return

	var bag: Dictionary = inv.get_bag()
	var keys: Array = bag.keys()
	keys.sort()

	var sold_any := false
	for raw_key: Variant in keys:
		if remaining <= 0:
			break
		var item_str := String(raw_key)
		var item_id := StringName(item_str)
		if not can_merchant_buy_item(merchant_id, item_id):
			continue
		var owned := int(bag[raw_key])
		if owned <= 0:
			continue
		var count_to_sell := mini(owned, remaining)
		var unit_price := get_sell_price(item_id)
		if count_to_sell <= 0 or unit_price <= 0:
			continue
		if not inv.remove_item(item_str, count_to_sell):
			continue

		var payout := unit_price * count_to_sell
		_daily_buyback_used[merchant_id] = int(_daily_buyback_used.get(merchant_id, 0)) + count_to_sell
		remaining -= count_to_sell
		_set_player_gold(_get_player_gold() + payout)
		_emit_event(&"item_sold", [merchant_id, item_id, unit_price])
		sold_any = true

	if not sold_any:
		_reject(merchant_id, &"", &"not_accepted")


# --- Внутренние хелперы ---

func _find_stock_entry(merchant_id: StringName, item_id: StringName) -> Dictionary:
	if not MERCHANTS.has(merchant_id):
		return {}
	var stock: Array = MERCHANTS[merchant_id].get("stock", [])
	for entry_var: Variant in stock:
		var entry: Dictionary = entry_var
		if entry.get("id", &"") == item_id:
			return entry
	return {}


func _get_events() -> Node:
	return get_node_or_null("/root/Events")


func _get_inventory() -> Node:
	return get_node_or_null("/root/Inventory")


func _get_item_info(item_id: StringName) -> Dictionary:
	var inv := _get_inventory()
	if inv == null:
		return {}
	return inv.get_item_info(String(item_id))


func _get_player_gold() -> int:
	if _gold_getter.is_valid():
		return int(_gold_getter.call())
	var scene := get_tree().current_scene
	if scene != null and "gold" in scene:
		return int(scene.get("gold"))
	return 0


func _set_player_gold(value: int) -> void:
	var clamped := maxi(0, value)
	if _gold_setter.is_valid():
		_gold_setter.call(clamped)
		return
	var scene := get_tree().current_scene
	if scene != null and "gold" in scene:
		scene.set("gold", clamped)


func _get_player_rank() -> int:
	if _rank_getter.is_valid():
		return int(_rank_getter.call())
	var scene := get_tree().current_scene
	if scene != null and "guild_system" in scene:
		var gs: Variant = scene.get("guild_system")
		if gs != null and "current_rank" in gs:
			return int(gs.get("current_rank"))
	return 0


func _reject(merchant_id: StringName, item_id: StringName, reason: StringName) -> void:
	_emit_event(&"trade_rejected", [merchant_id, item_id, reason])


func _emit_event(signal_name: StringName, args: Array) -> void:
	var events := _get_events()
	if events == null or not events.has_signal(signal_name):
		return
	match args.size():
		1:
			events.emit_signal(signal_name, args[0])
		3:
			events.emit_signal(signal_name, args[0], args[1], args[2])
		4:
			events.emit_signal(signal_name, args[0], args[1], args[2], args[3])
		_:
			events.callv(&"emit_signal", [signal_name] + args)
