class_name CatalogTradeIntegration
extends RefCounted

## Интеграция новых предметов (Части 2..4 + 12 улучшений) в торговлю и панели мастеров:
## - Олег: продажа кирок/оружия/брони по рангу + оптовая скупка всех 100 новых руд + новые рецепты ковки;
## - Том: продажа новых топоров + рецепты верстака;
## - Анна: продажа противоядной брони + алхимические улучшения;
## - Марта: продажа расширенного каталога и приём любых новых предметов на продажу (50%).

## Ассортимент мастеров по рангу (индекс ранга: F=0, E=1, D=2, C=3, B=4, A=5, S=6).
const MASTER_SHOPS: Dictionary = {
	"oleg": [
		{"id": "pick_flint", "rank": 0}, {"id": "wpn_oak_club", "rank": 0},
		{"id": "pick_copper", "rank": 1}, {"id": "wpn_copper_spear", "rank": 1},
		{"id": "arm_bronze_sallet", "rank": 1}, {"id": "arm_copper_brigandine", "rank": 1},
		{"id": "pick_tempered_iron", "rank": 2}, {"id": "wpn_steel_rapier", "rank": 2},
		{"id": "arm_steel_heater", "rank": 2}, {"id": "pick_cobalt", "rank": 3},
		{"id": "wpn_cobalt_broadsword", "rank": 3}, {"id": "arm_cobalt_cuirass", "rank": 3},
		{"id": "pick_mithril", "rank": 4}, {"id": "wpn_mithril_claymore", "rank": 4},
		{"id": "pick_obsidian", "rank": 5}, {"id": "wpn_obsidian_greatsword", "rank": 5},
		{"id": "pick_sovereign_pick", "rank": 6}, {"id": "wpn_seal_sovereign", "rank": 6},
		{"id": "pick_deep_lantern_pro", "rank": 6}, {"id": "axe_deep_root_cleaver", "rank": 6},
	],
	"tom": [
		{"id": "axe_stone_hatchet", "rank": 0}, {"id": "axe_pine_splitter", "rank": 0},
		{"id": "axe_copper_broad", "rank": 1}, {"id": "axe_bronze_feller", "rank": 1},
		{"id": "axe_iron_double", "rank": 2}, {"id": "axe_tom_master", "rank": 2},
		{"id": "axe_cobalt_feller", "rank": 3}, {"id": "axe_deepwood_maul", "rank": 3},
		{"id": "axe_mithril_feller", "rank": 4}, {"id": "axe_obsidian_feller", "rank": 5},
		{"id": "axe_sovereign_axe", "rank": 6},
	],
	"anna": [
		{"id": "arm_linen_hood", "rank": 0}, {"id": "wpn_thorn_knife", "rank": 0},
		{"id": "arm_herb_mask", "rank": 1}, {"id": "arm_scout_cloak", "rank": 1},
		{"id": "arm_swamp_visor", "rank": 2}, {"id": "arm_crawler_shell_shield", "rank": 2},
		{"id": "arm_plague_doctor_mask", "rank": 4}, {"id": "arm_alchemist_coat", "rank": 4},
		{"id": "arm_venomguard_shield", "rank": 5},
	],
}


## Строит готовые кнопки для вставки в main._resident_actions(npc_id):
## 1) оптовая скупка всех 100 новых руд у Олега;
## 2) покупка профильного нового снаряжения по рангу;
## 3) крафт всех новых рецептов и улучшений станции.
static func build_master_actions(game: Node, npc_id: String) -> Array:
	var out: Array = []
	var rank_idx: int = int(game.get("guild_rank_index"))
	var gold: int = int(game.get("gold"))

	# 1) У Олега — оптовая скупка всех новых руд из сумки по 55% базовой цены (строго < 100%, без эксплойта)
	if npc_id == "oleg":
		var ore_summary: Dictionary = _count_bag_new_ores()
		var total_qty: int = int(ore_summary["count"])
		var total_gold: int = int(ore_summary["payout"])
		out.append({
			"label": "Продать всю новую руду Олегу (%d шт. за %d з.) — скупка редких жил" % [total_qty, total_gold]
				if total_qty > 0 else "Скупка редких руд — в сумке нет новых руд из шахты",
			"disabled": total_qty <= 0,
			"action": func() -> void: sell_all_new_ores(game),
		})

	# 2) Витрина новых предметов у профильных мастеров (Олег / Том / Анна)
	for entry_var: Variant in MASTER_SHOPS.get(npc_id, []):
		var entry: Dictionary = entry_var
		var item_id: String = String(entry["id"])
		var need_rank: int = int(entry["rank"])
		var info: Dictionary = Inventory.get_item_info(item_id)
		if info.is_empty():
			continue
		var price: int = int(info["price"])
		var owned: bool = game.has_method("is_item_owned") and bool(game.is_item_owned(item_id))
		var locked: bool = rank_idx < need_rank
		var can_buy: bool = (not locked) and (not owned) and gold >= price
		var tail: String = "Уже есть" if owned else (
			"Нужен ранг %s" % ItemCatalogCore.RANK_TITLES[need_rank] if locked else (
				"%d з." % price if gold >= price else "Нужно %d з." % price
			)
		)
		out.append({
			"label": "Купить: %s (%d з.) — %s" % [String(info["name"]), price, tail],
			"disabled": not can_buy,
			"action": func() -> void: buy_extended_item(game, item_id, need_rank),
		})

	# 3) Все новые рецепты крафта и постоянных улучшений на станции этого мастера
	var station: String = ""
	match npc_id:
		"oleg": station = "forge"
		"tom": station = "workbench"
		"anna": station = "alchemy"
	if station != "":
		for rid: String in CatalogCraftUpgradesPack.recipes_for_station(station):
			var rec: Dictionary = CatalogCraftUpgradesPack.RECIPES[rid]
			var res_id: String = String(rec["result"])
			var res_name: String = String(Inventory.get_item_info(res_id).get("name", res_id))
			var chk: Dictionary = CatalogCraftUpgradesPack.can_craft(rid, Inventory)
			var cost_txt: String = _ingredients_text(rec["ingredients"])
			var label: String = "Сделать: %s (%s)" % [res_name, cost_txt]
			if not bool(chk["ok"]):
				label += " — " + String(chk["reason"])
			out.append({
				"label": label,
				"disabled": not bool(chk["ok"]),
				"action": func() -> void:
					var res: Dictionary = CatalogCraftUpgradesPack.craft(rid, Inventory)
					if bool(res["ok"]):
						var note := ""
						if game.has_method("_apply_craft_save_bonus"):
							note = String(game._apply_craft_save_bonus(Dictionary(CatalogCraftUpgradesPack.RECIPES[rid]["ingredients"])))
						if game.has_method("show_message"):
							game.show_message("Создано: %s ×%d!%s" % [res_name, int(res["count"]), note])
					elif game.has_method("show_message"):
						game.show_message(String(res.get("reason", "Не удалось скрафтить."))),
			})
		# Зелья/масла/свитки каталога на той же станции (аудит 4.5).
		for rid: String in CatalogPotionsMagicPack.recipes_for_station(station):
			var rec: Dictionary = CatalogPotionsMagicPack.RECIPES[rid]
			var res_id: String = String(rec["result"])
			var res_name: String = String(Inventory.get_item_info(res_id).get("name", res_id))
			var chk: Dictionary = CatalogPotionsMagicPack.can_craft(rid, Inventory)
			var cost_txt: String = _ingredients_text(rec["ingredients"])
			var label: String = "Сделать: %s (%s)" % [res_name, cost_txt]
			if not bool(chk["ok"]):
				label += " — " + String(chk["reason"])
			out.append({
				"label": label,
				"disabled": not bool(chk["ok"]),
				"action": func() -> void:
					var res: Dictionary = CatalogPotionsMagicPack.craft(rid, Inventory)
					if bool(res["ok"]):
						var note := ""
						if game.has_method("_apply_craft_save_bonus"):
							note = String(game._apply_craft_save_bonus(Dictionary(CatalogPotionsMagicPack.RECIPES[rid]["ingredients"])))
						if game.has_method("show_message"):
							game.show_message("Создано: %s ×%d!%s" % [res_name, int(res["count"]), note])
					elif game.has_method("show_message"):
						game.show_message(String(res.get("reason", "Не удалось скрафтить."))),
			})
	return out


## Покупка предмета из расширенного каталога (через main.gold и Inventory).
static func buy_extended_item(game: Node, item_id: String, need_rank: int) -> bool:
	var info: Dictionary = Inventory.get_item_info(item_id)
	if info.is_empty():
		return false
	if int(game.get("guild_rank_index")) < need_rank:
		if game.has_method("show_message"):
			game.show_message("Нужен ранг гильдии %s." % ItemCatalogCore.RANK_TITLES[need_rank])
		return false
	var price: int = int(info["price"])
	if game.has_method("is_item_owned") and bool(game.is_item_owned(item_id)):
		if game.has_method("show_message"):
			game.show_message("Уже есть: %s." % String(info["name"]))
		return false
	if int(game.get("gold")) < price:
		if game.has_method("show_message"):
			game.show_message("Не хватает золота: нужно %d." % price)
		return false
	Events.gold_change_requested.emit(-price, &"trade_buy_extended")
	Inventory.add_item(item_id, 1)
	if game.has_method("show_message"):
		game.show_message("Куплено: %s!" % String(info["name"]))
	return true


## Оптовая продажа всех новых руд из сумки кузнецу Олегу (55% от базовой цены, минимум 1 з.).
static func sell_all_new_ores(game: Node) -> int:
	var total_gold: int = 0
	var total_cnt: int = 0
	for ore_id_var: Variant in ItemCatalogCore.get_ids_by_category("ore"):
		var oid: String = String(ore_id_var)
		var cnt: int = Inventory.get_count(oid)
		if cnt <= 0:
			continue
		var base_p: int = int(Inventory.get_item_info(oid).get("price", 2))
		var unit_p: int = maxi(1, mini(base_p - 1, floori(float(base_p) * 0.55)))
		if Inventory.remove_item(oid, cnt):
			total_gold += unit_p * cnt
			total_cnt += cnt
	if total_gold > 0:
		Achievements.notify_gold_earned(total_gold)
		Events.gold_change_requested.emit(total_gold, &"sell_ores_oleg")
		if game.has_method("show_message"):
			game.show_message("Олег выкупил %d ед. редкой руды за %d золота!" % [total_cnt, total_gold])
	return total_gold


static func _count_bag_new_ores() -> Dictionary:
	var count: int = 0
	var payout: int = 0
	for ore_id_var: Variant in ItemCatalogCore.get_ids_by_category("ore"):
		var oid: String = String(ore_id_var)
		var cnt: int = Inventory.get_count(oid)
		if cnt <= 0:
			continue
		var base_p: int = int(Inventory.get_item_info(oid).get("price", 2))
		var unit_p: int = maxi(1, mini(base_p - 1, floori(float(base_p) * 0.55)))
		count += cnt
		payout += unit_p * cnt
	return {"count": count, "payout": payout}


static func _ingredients_text(ingredients: Dictionary) -> String:
	var parts: Array[String] = []
	for ing_var: Variant in ingredients.keys():
		var ing_id: String = String(ing_var)
		var iname: String = String(Inventory.get_item_info(ing_id).get("name", ing_id))
		parts.append("%s ×%d" % [iname, int(ingredients[ing_var])])
	return ", ".join(parts)
